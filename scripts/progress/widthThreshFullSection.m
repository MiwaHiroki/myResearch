% widthThreshFullSection.m
% 進捗報告用。issue #35 の素材 M11・M12。
% 溝底区間の幅の上限を 8（直す前）と 4（直した後）にした音声の、全区間の波形とスペクトログラムを、
% 1周分（1014、自動追跡）と5周分（1104、ヒストグラム）のそれぞれで作り、
% results/figures/progress/grooveBottomDetection/ に保存する。
%   M11 波形：直す前（鮮やかな青）の上に、直した後（溝の選び方の色）を重ねる（直した後が上）。
%       違いが少ないことが見えるように、全区間を1枚に描く。
%   M12 スペクトログラム：直す前（上の段）と直した後（下の段）を、同じ色の範囲（CLIM）で、1枚に縦に並べる。
% 直した後の結果は保存していないので、wideBottomOutlierWidthThresh.m（M6・M8・M9）と同じく、保存したクリック位置と
% パラメータで、溝の選択をやり直す。幅の上限 8 の結果が、保存した溝底点・デトレンド前の y・点を採れた列・
% 振幅に一致すること、外れ値と |振幅| の数が評価の結果と合うことを確かめてから、図を作る。ginput は使わない。
% 要るローカル関数は、wideBottomOutlierWidthThresh.m の末尾から写した（既存のスクリプトは変えていない）。
% experiments/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
% 2026/12/08作成（issue #35）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ（wideBottomOutlierWidthThresh.m と同じ値）
DATA_KEYS  = ["t1014", "h1104"];
DATA_DATES = ["2026-1014", "2026-1104"];
DATA_MMDD = extractAfter(DATA_DATES, "-");   % 図の名前とタイトルに書くデータの日付（MMDD。docs/rules/figures.md）
DATA_FILES = ["cycleResult_origD_track_2026-1014.mat", "cycleResult_origD_hist5_2026-1104.mat"];
DATA_KIND  = ["track", "hist"];  % 溝の選び方（図の名前の語にもなる）
UPSAMPLING = "origD";   % 高解像度化（自動追跡は origD だけ）
BOUND = "inclBound";    % 溝底の判定。2つのデータは ad46b44 以降のコードで作った
METHOD = "centroid";    % 溝底の抽出法（この素材は重心法だけ）

W_BEFORE = 8;           % 直す前の溝底区間の幅の上限 [px]
W_AFTER = 4;            % 直した後の値
DEV_WINDOW = 21;        % 局所的なずれの移動中央値の窓 [列]
DEV_TH = 1;             % 外れ値とする局所的なずれの絶対値 [px]（これを超えたら外れ値）
AMP_TH = [0.8 1];       % 数える |振幅| のしきい値
EXACT = 1e-9;           % 一致とみなす誤差
NUM_SEGMENTS = 10;      % 写真1枚あたりの区間の数

% 評価の結果（直す前・直した後）。eval-report-1.md 2.3 の P1〜P3
EXPECT.outliers = struct("t1014", [1 0], "h1104", [26 0]);
EXPECT.amp08    = struct("t1014", [2 1], "h1104", [56 9]);
EXPECT.amp1     = struct("t1014", [1 0], "h1104", [32 0]);

% 色（docs/rules/figures.md の「色」の、白い背景の表。直す前は #35 の素材の色で、同じ issue の素材どうしでそろえる）
COLOR_BEFORE_WAVE = [0 0.5 1];   % 直す前（幅の上限 8）の波形の線（鮮やかな青。M6・M8 の波形と同じ）
COLOR_AFTER_WAVE = struct("track", [0 0.65 0], "hist", [0.95 0.45 0]);   % 直した後の波形の線（溝の選び方の色）

% 図
LINE_WIDTH = 1;         % 波形の線の太さ [pt]（データの線）
AMP_LIM_STEP = 0.1;     % 振幅の軸の切り上げの刻み
LEGEND_ROOM = 1.8;      % 振幅の軸は ±(直す前と後の |振幅| の最大 × この値を AMP_LIM_STEP で切り上げた値)。0 を中心に対称にする。
                        % 右上の凡例（図の高さの約15%）が、最も高い外れ値に重ならないように、軸を広げる
WIN_SIZE = 1024;        % スペクトログラムの窓の長さ
CLIM = [-120 0];        % スペクトログラムの色の範囲 [dB]（AudioData.plotSpectrogram と同じ。直す前と後でそろえる）
FIG_SIZE_WAVE = [16 7];     % 波形の図の大きさ [cm]
FIG_SIZE_SPEC = [16 11];    % スペクトログラムの図の大きさ [cm]（2段）
LEGEND_LOCATION = "northeast"; % 凡例の位置（docs/rules/figures.md「進捗報告用」）
OVERWRITE = true;       % 同じ名前の図を上書きするか（この issue の素材 M11・M12 の図だけを書く）

% タイトル・凡例の表記（docs/rules/figures.md の語彙表の「表記」の列）
LABEL = struct("origD", "original", "inclBound", "inclusive bounds", "centroid", "centroid", ...
    "track", "tracking", "hist", "histogram", ...
    "before", "width threshold " + W_BEFORE + " px", "after", "width threshold " + W_AFTER + " px");

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);

%% 読み込み
if METHOD ~= "centroid"   % 溝底点の検出（detectPhoto）は重心法だけを求める
    error("widthThreshFullSection:method", "このスクリプトは重心法だけを扱います。");
end
R = struct();
for d = 1:numel(DATA_KEYS)
    path = fullfile(experimentDir(rootFolder, DATA_DATES(d), Create=false), DATA_FILES(d));
    R.(DATA_KEYS(d)) = loadCycleResult(path);
    meta = R.(DATA_KEYS(d)).meta;
    fprintf("%s：%s\n       commit %s、gitDirty %d、スクリプト %s\n", DATA_KEYS(d), path, ...
        meta.gitCommit, meta.gitDirty, meta.scriptName);
end

% 2つのデータは、同じ写真・同じ検出のパラメータで作ったことを確かめる（写真は1度だけ読む）
cond = R.h1104.conditions;
for d = 1:numel(DATA_KEYS)
    c = R.(DATA_KEYS(d)).conditions;
    if c.dThresh ~= cond.dThresh || c.lMask ~= cond.lMask || c.wTh ~= W_BEFORE || ...
            ~isequal(c.filenames, cond.filenames) || c.numImages ~= cond.numImages || ...
            c.numSegments ~= NUM_SEGMENTS || c.upsampling.kind ~= UPSAMPLING
        error("widthThreshFullSection:conditionsMismatch", ...
            "データの検出の条件（dThresh・lMask・wTh・写真・区間の数・高解像度化）が同じではありません。");
    end
end
numImages = cond.numImages;
queryStep = R.h1104.grooveSelection.tracking.queryStep;
fs = R.h1104.(METHOD).audio.fs;
if R.t1014.(METHOD).audio.fs ~= fs
    error("widthThreshFullSection:fsMismatch", "2つのデータでサンプリング周波数が違います。");
end

%% 1. 溝底点の検出（幅の上限 8 と 4）
DET = struct("before", {cell(numImages,1)}, "after", {cell(numImages,1)});
for i = 1:numImages
    imgs = reconstructImage(cond, i);
    DET.before{i} = detectPhoto(imgs, cond.dThresh, W_BEFORE, queryStep);
    DET.after{i} = detectPhoto(imgs, cond.dThresh, W_AFTER, queryStep);
end

% 幅の上限 8 の点が、保存した溝底点と一致するか（評価の R1）
errR1 = 0;
for d = 1:numel(DATA_KEYS)
    for i = 1:numImages
        ks = (i-1)*NUM_SEGMENTS + (1:NUM_SEGMENTS);
        saved = mergeSegmentPoints(R.(DATA_KEYS(d)).(METHOD).pts(ks), QueryStep=queryStep);
        errR1 = max(errR1, pointsError(saved, DET.before{i}.pks));
    end
end
fprintf("\nR1：幅の上限 %d で求め直した溝底点と、保存した溝底点の差の最大 %.1e\n", W_BEFORE, errR1);
if errR1 > EXACT
    error("widthThreshFullSection:pointsMismatch", "求め直した溝底点が、保存した溝底点と違います。");
end

%% 2. 溝の選択とデトレンド（直す前と後）
SEL = struct();   % SEL.(データ).(before/after)：選択の結果
T = struct();     % T.(データ).(before/after)：列ごとの表（再生順）
for d = 1:numel(DATA_KEYS)
    key = DATA_KEYS(d);
    trk = R.(key).grooveSelection.tracking;
    for p = ["before", "after"]
        sel = selectGrooves(R.(key), DATA_KIND(d), DET.(p), NUM_SEGMENTS);
        shapes = cell(size(sel.yAbs));
        for k = 1:numel(sel.yAbs)
            [i, ~] = ind2sub(size(sel.yAbs), k);
            dt = detrendTrackedShape([DET.(p){i}.xQuery, sel.yAbs{k}], PolyDegree=trk.polyDegree);
            shapes{k} = dt(:,2);
        end
        yc = vertcat(shapes{:});   % 再生順（1本目の写真1〜8、2本目の写真1〜8、…）
        amp = (yc - mean(yc)) / trk.ampDivisor;
        SEL.(key).(p) = sel;
        T.(key).(p) = columnTable(sel, DET.(p), shapes, amp, fs, DEV_WINDOW);
        fprintf("%s・%s：溝の選択の警告 %d 件\n", key, p, numel(sel.warnings));
        if ~isempty(sel.warnings)
            fprintf("    %s\n", sel.warnings);
        end
    end
end

% 直す前が、保存した結果を再現するか（評価の R3・R4）
errY = 0; errF = 0; errC = 0; errA = 0;
sfx = suffixOf(METHOD);
for d = 1:numel(DATA_KEYS)
    key = DATA_KEYS(d);
    gs = R.(key).grooveSelection;
    if isfield(gs, "multiGroove")
        yS = gs.multiGroove.("yAbs" + sfx); fS = gs.multiGroove.("found" + sfx);
    else
        yS = gs.tracking.("yAbs" + sfx); fS = gs.tracking.("found" + sfx);
    end
    sel = SEL.(key).before;
    for k = 1:numel(yS)
        errY = max(errY, max(abs(sel.yAbs{k} - yS{k})));
        errF = errF + nnz(sel.found{k} ~= fS{k});
    end
    if DATA_KIND(d) == "hist"
        errC = max(errC, max(abs(sel.centers - gs.multiGroove.("centers" + sfx)), [], "all"));
    end
    errA = max(errA, max(abs(T.(key).before.amp - R.(key).(METHOD).audio.signal)));
end
fprintf("R3：直す前の溝の選択と保存した結果の差 y %.1e、found の不一致 %d、山の中心 %.1e\n", errY, errF, errC);
fprintf("R4：直す前の振幅と、保存した音声の差の最大 %.1e\n", errA);
if errY > EXACT || errF ~= 0 || errC > EXACT || errA > EXACT
    error("widthThreshFullSection:selectionMismatch", "直す前の溝の選択か振幅が、保存した結果と違います。");
end

%% 3. 評価の結果と合うか
for d = 1:numel(DATA_KEYS)
    key = DATA_KEYS(d);
    B = T.(key).before;
    A = T.(key).after;
    got.outliers = [nnz(abs(B.dev) > DEV_TH), nnz(abs(A.dev) > DEV_TH)];
    got.amp08 = [nnz(abs(B.amp) > AMP_TH(1)), nnz(abs(A.amp) > AMP_TH(1))];
    got.amp1 = [nnz(abs(B.amp) > AMP_TH(2)), nnz(abs(A.amp) > AMP_TH(2))];
    fprintf("%s：外れ値 %d → %d、|振幅| > %g が %d → %d、|振幅| > %g が %d → %d\n", key, ...
        got.outliers, AMP_TH(1), got.amp08, AMP_TH(2), got.amp1);
    for f = ["outliers", "amp08", "amp1"]
        if ~isequal(got.(f), EXPECT.(f).(key))
            error("widthThreshFullSection:countMismatch", "%s の %s が、評価の結果と違います。", key, f);
        end
    end
end

%% 4. 図
vsName = "wTh" + W_BEFORE + "VsWTh" + W_AFTER;
vsTitle = LABEL.before + " vs " + LABEL.after;
for d = 1:numel(DATA_KEYS)
    key = DATA_KEYS(d);
    B = T.(key).before;
    A = T.(key).after;
    nG = size(SEL.(key).before.yAbs, 2);
    if nG > 1
        cycName = "_" + nG + "cyc"; cycTitle = ", " + nG + " cycles";
    else
        cycName = ""; cycTitle = "";
    end
    condName = UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + DATA_KIND(d) + cycName + "_" + DATA_MMDD(d);
    condTitle = LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ", " + ...
        LABEL.(DATA_KIND(d)) + cycTitle + ", data " + DATA_MMDD(d);
    t = B.timeMs / 1e3;   % [s]
    tEnd = t(end);
    fprintf("\n%s：%d サンプル（%.2f 秒）、|振幅| の最大 %.4f → %.4f、2つの波形が違うサンプル %d\n", key, numel(t), tEnd, ...
        max(abs(B.amp)), max(abs(A.amp)), nnz(abs(B.amp - A.amp) > EXACT));

    % M11 波形
    ampLim = ceil(LEGEND_ROOM * max(abs([B.amp; A.amp])) / AMP_LIM_STEP) * AMP_LIM_STEP;
    fig = createFigure([0 0 FIG_SIZE_WAVE]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, 1, Padding="compact");
    ax = nexttile(tl);
    hold(ax, "on");
    hb = plot(ax, t, B.amp, "-", Color=COLOR_BEFORE_WAVE, LineWidth=LINE_WIDTH);
    ha = plot(ax, t, A.amp, "-", Color=COLOR_AFTER_WAVE.(DATA_KIND(d)), LineWidth=LINE_WIDTH);   % 直した後を上に描く
    hold(ax, "off");
    xlim(ax, [t(1) tEnd]);
    ylim(ax, [-ampLim ampLim]);
    xlabel(ax, "Time [s]");
    ylabel(ax, "Amplitude");
    % タイトルは図の幅に収まらないので2行に分ける
    title(ax, ["Waveform: " + vsTitle, "(" + condTitle + ")"]);
    lgd = legend(ax, [hb ha], [LABEL.before, LABEL.after], Location=LEGEND_LOCATION);
    lgd.ItemHitFcn = @togglevisibility;
    ax.Toolbar.Visible = "off";
    saveAndClose(fig, saveDir, "waveform_" + vsName + "_" + condName, OVERWRITE);

    % M12 スペクトログラム
    fig = createFigure([0 0 FIG_SIZE_SPEC]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 2, 1, Padding="compact", TileSpacing="compact");
    parts = ["before", "after"];
    for q = 1:2
        amp = T.(key).(parts(q)).amp;
        audio = AudioData(key + " " + parts(q), amp, fs);
        ax = nexttile(tl);   % plotSpectrogram は gca に描くので、先に nexttile を呼ぶ
        audio.plotSpectrogram(WIN_SIZE, ShowTitle=false, ShowColorbar=false);
        clim(ax, CLIM);
        hSurf = findobj(ax, "Type", "Surface");   % mesh の線が見えにくいように、面を色で塗り、線を消す
        hSurf.FaceColor = "flat"; hSurf.EdgeColor = "none";
        xlabel(ax, "");
        ylabel(ax, "");
        title(ax, LABEL.(parts(q)));
        ax.Toolbar.Visible = "off";
    end
    c = colorbar(ax);
    c.Layout.Tile = "east";
    c.Label.String = "Magnitude [dB]";
    xlabel(tl, "Time [s]");
    ylabel(tl, "Frequency [Hz]");
    title(tl, ["Spectrogram: " + vsTitle, "(" + condTitle + ")"]);
    saveAndClose(fig, saveDir, "spectrogram_" + vsName + "_" + condName, OVERWRITE);
end
fprintf("\n図の出力先：%s\n", saveDir);


%% ローカル関数（scripts/progress/wideBottomOutlierWidthThresh.m から写した。
%% 図のための関数（wideRuns・plotCrop・plotWave など）は写さず、saveAndClose だけが違う）
function det = detectPhoto(imgs, dThresh, widthThresh, queryStep)
% 写真1枚分（区間の ImageData の配列 imgs）の溝底点（重心法）を、自動追跡の3つのスクリプトの検出の
% ループと同じ処理で求め、mergeSegmentPoints で写真1枚分の [x y] にする。点ごとの溝底区間の幅
% （最後の行 − 最初の行 [px]。origD なので行の数のまま）も、同じ並びで返す。
% 出力 det のフィールド：pks、width、xQuery
    numSeg = numel(imgs);
    allPts(numSeg,1) = GroovePointCloud();
    widthCells = cell(numSeg,1);
    for jSegment = 1:numSeg
        origImg = imgs(jSegment);
        origD = DarknessMap(origImg);
        origD = origD.setDiffTF(dThresh);
        pts = GroovePointCloud(origD);
        colWidths = cell(origImg.width,1);
        extractor = GrooveExtractor(origD);
        for x = 1:origImg.width
            [firstIdx, lastIdx] = extractor.findThresholdIntervals(origD, x);
            [extractor, btmFirstIdx, btmLastIdx, numPeaks] = ...
                extractor.findGrooveBottomIntervals(origD, x, firstIdx, lastIdx, widthThresh);
            pts.peakCells{x} = [x*ones(numPeaks,1), extractor.extractByCentroid(origD, x)];
            colWidths{x} = reshape(btmLastIdx - btmFirstIdx, [], 1);
        end
        allPts(jSegment) = pts;
        widthCells{jSegment} = vertcat(zeros(0,1), colWidths{:});
    end
    [pks, xQuery] = mergeSegmentPoints(allPts, QueryStep=queryStep);
    det = struct("pks", pks, "width", vertcat(widthCells{:}), "xQuery", xQuery);
    if numel(det.width) ~= size(pks,1)
        error("widthThreshFullSection:widthCount", "幅の数（%d）が点の数（%d）と違います。", ...
            numel(det.width), size(pks,1));
    end
end

function sel = selectGrooves(result, kind, det, numSegments)
% 保存したクリック位置とパラメータで、データを作ったスクリプトと同じ溝の選択をやり直す。
%   kind "hist"：extractMultiGroove（grooveHist_Ncycle.m）。始点は trackingSeeds の y
%   kind "track"：trackGroove。1周分は trackingSeeds の y で（grooveTrack_1cycle.m）
% 始点の x は、スクリプトと同じく写真の1列目にする。溝の選択の警告（trackGroove:longGap など）は、
% 呼び出しごとに lastwarn で拾って sel.warnings に書く。
    gs = result.grooveSelection;
    trk = gs.tracking;
    numImages = numel(det);
    trackArgs = {"Tolerance", trk.tolerance, "FitLength", trk.fitLength, "SnapRadius", trk.snapRadius, ...
        "InitLength", trk.initLength, "MaxGapLength", trk.maxGapLength};
    if kind == "hist"
        mg = gs.multiGroove;
        nG = mg.numGrooves;
        seeds = trackingSeeds(gs, numSegments);
        seedsY = seeds(:,2);
    elseif isfield(gs, "multiGroove")
        nG = gs.multiGroove.numGrooves;
        seedsY = gs.multiGroove.seedsY;
    else
        nG = 1;
        seeds = trackingSeeds(gs, numSegments);
        seedsY = seeds(:,2);
    end
    sel = struct();
    sel.yAbs = cell(numImages, nG);
    sel.found = cell(numImages, nG);
    sel.centers = NaN(numImages, nG);
    sel.warnings = strings(0,1);
    for i = 1:numImages
        pks = det{i}.pks;
        xQ = det{i}.xQuery;
        if kind == "hist"
            lastwarn("");
            [~, info] = extractMultiGroove(pks, [xQ(1) seedsY(i)], xQ, nG, "TrackTolerance", trk.tolerance, ...
                "FitLength", trk.fitLength, "SnapRadius", trk.snapRadius, "InitLength", trk.initLength, ...
                "MaxGapLength", trk.maxGapLength, "PolyDegree", mg.polyDegree, "BinWidth", mg.binWidth, ...
                "MinPeakRatio", mg.thHistRatio, "BandTolerance", mg.bandTol);
            sel.warnings = [sel.warnings; warningText(i, 1)];
            for j = 1:nG
                sel.yAbs{i,j} = info.yAbs(:,j);
                sel.found{i,j} = info.found(:,j);
            end
            sel.centers(i,:) = info.centers';
        else
            for j = 1:nG
                lastwarn("");
                [points, found] = trackGroove(pks, [xQ(1) seedsY(i,j)], xQ, trackArgs{:});
                sel.warnings = [sel.warnings; warningText(i, j)];
                sel.yAbs{i,j} = points(:,2);
                sel.found{i,j} = found;
            end
        end
    end
end

function s = warningText(iImg, jGroove)
% 直前の呼び出しで警告が出ていれば、その識別子と文を返す（無ければ空）
    [msg, id] = lastwarn;
    if isempty(msg)
        s = strings(0,1);
    else
        s = sprintf("写真%d・%d本目：%s（%s）", iImg, jGroove, id, msg);
    end
end

function T = columnTable(sel, det, shapes, amp, fs, devWindow)
% 列ごとの表を、再生順（1本目の写真1〜8、2本目の写真1〜8、…）に作る。
% 列：groove・photo・x（写真の中の列）、y（デトレンド前、補間済み）、found（点を採れたか）、
% width（採った点の溝底区間の幅。採れなかった列は NaN）、dev（局所的なずれ。採れなかった列は NaN）、
% shape（デトレンド後）、amp（正規化した振幅）、sample（サンプルの番号）、timeMs（sample/fs [ms]）
    [numImages, nG] = size(sel.yAbs);
    parts = cell(numImages, nG);
    for j = 1:nG
        for i = 1:numImages
            xQ = det{i}.xQuery;
            n = numel(xQ);
            y = sel.yAbs{i,j};
            f = sel.found{i,j};
            w = NaN(n,1);
            [tf, loc] = ismember([xQ(f) y(f)], det{i}.pks, "rows");
            if ~all(tf)
                error("widthThreshFullSection:pointNotDetected", ...
                    "写真%d・%d本目：選んだ点の中に、検出した溝底点に無い点があります。", i, j);
            end
            w(f) = det{i}.width(loc);
            yf = y;
            yf(~f) = NaN;
            dev = yf - movmedian(yf, devWindow, "omitnan");
            parts{i,j} = table(repmat(j,n,1), repmat(i,n,1), xQ, y, f, w, dev, shapes{i,j}, ...
                'VariableNames', ["groove","photo","x","y","found","width","dev","shape"]);
        end
    end
    T = vertcat(parts{:});
    T.amp = amp;
    T.sample = (1:height(T))';
    T.timeMs = T.sample / fs * 1e3;
end

function e = pointsError(a, b)
% 2つの点群 [x y] の差の最大（点の数が違えば Inf）
    if ~isequal(size(a), size(b))
        e = Inf;
    else
        e = max([abs(a - b); 0 0], [], "all");
    end
end
function s = suffixOf(method)
% grooveSelection の tracking・multiGroove のフィールド名の終わり（重心法 Cnt、局所的最大値法 Max）
    if method == "centroid"
        s = "Cnt";
    else
        s = "Max";
    end
end

function saveAndClose(fig, saveDir, name, overwrite)
% saveFigure で png と fig を保存して閉じる。見えない図のまま fig を保存すると、開いたときにも
% 見えないので、開いたときに見えるようにしておく
    fig.CreateFcn = "set(gcbo,'Visible','on')";
    saveFigure(fig, saveDir, name, Overwrite=overwrite);
    close(fig);
    fprintf("保存：%s\n", name);
end
