% wideBottomOutlierWTh4.m
% 進捗報告用。issue #35 の12/08 のスライド用の図（幅の上限 4 の結果だけを描く）。
% 溝底区間の幅の上限を 4 にした後も、幅が 4 以下の溝底点から求めた点で、局所的なずれが 0.9 px 程度になる
% 「不連続な変化」が残る。その部分を、次の2枚の図にして results/figures/progress/grooveBottomDetection/ に保存する。
%   (a) その部分の音声の波形
%   (b) その部分の溝底点と溝底区間（各列で溝底とみなした区間の始めと終わり）を写真に重ねた切り出し
%       （上の段は写真だけ。描き方は docs/groove-on-image.md と、scripts/progress/wideBottomOutlier.m の M2）
% 幅の上限 4 の結果は保存していないので、wideBottomOutlierWidthThresh.m と同じく、保存したクリック位置と
% パラメータで、溝の選択をやり直す。幅の上限 8 の結果が、保存した溝底点・デトレンド前の y・点を採れた列・
% 振幅に一致することを確かめてから、幅の上限 4 の結果を使う。ginput は使わない。
% 局所的なずれ：選んだ点のデトレンド前の y から、前後10列（合わせて21列）で点を採れた列の y の
% 中央値を引いた値（wideBottomOutlierWidthThresh.m と同じ）。溝底区間の始め・終わりも、同じ窓の中央値を引いて、
% 前後の列と比べる。
% TARGET が空のときは、幅が 4 以下で局所的なずれの絶対値が大きい点の一覧を表示して止まる（図は作らない）。
% 要るローカル関数は、wideBottomOutlierWidthThresh.m と wideBottomOutlier.m から写した（既存のスクリプトは
% 変えていない）。experiments/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
% 2026/12/02作成

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATA_KEYS  = ["t1014", "h1104"];
DATA_DATES = ["2026-1014", "2026-1104"];
DATA_MMDD = extractAfter(DATA_DATES, "-");   % 図の名前とタイトルに書くデータの日付（MMDD。docs/rules/figures.md）
DATA_FILES = ["cycleResult_origD_track_2026-1014.mat", "cycleResult_origD_hist5_2026-1104.mat"];
DATA_KIND  = ["track", "hist"];  % 溝の選び方（図の名前の語にもなる）
UPSAMPLING = "origD";   % 高解像度化（自動追跡は origD だけ）
BOUND = "inclBound";    % 溝底の判定。2つのデータは ad46b44 以降のコードで作った
METHOD = "centroid";    % 溝底の抽出法（重心法だけ）
W_BEFORE = 8;           % 保存した結果の溝底区間の幅の上限 [px]（求め直しの確かめに使う）
W_AFTER = 4;            % 図に描く幅の上限 [px]
DEV_WINDOW = 21;        % 局所的なずれの移動中央値の窓 [列]
DEV_TH = 1;             % 外れ値とする局所的なずれの絶対値 [px]
AMP_TH = [0.8 1];       % 数える |振幅| のしきい値
EXACT = 1e-9;           % 一致とみなす誤差
NUM_SEGMENTS = 10;      % 写真1枚あたりの区間の数
CAND_MIN_DEV = 0.5;     % 候補の一覧に載せる、局所的なずれの絶対値の下限 [px]
NUM_CAND = 15;          % 一覧に載せる候補の数

% 図にする場所（データ・溝の番号・写真の番号・列 x）。空のときは候補の一覧だけ表示する
TARGET = struct("data", "t1014", "groove", 1, "photo", 1, "x", 2433);

% 評価の結果（wideBottomOutlierWidthThresh.m と同じ。eval-report-1.md 2.3 の P1〜P3）
EXPECT.outliers = struct("t1014", [1 0], "h1104", [26 0]);
EXPECT.amp08    = struct("t1014", [2 1], "h1104", [56 9]);
EXPECT.amp1     = struct("t1014", [1 0], "h1104", [32 0]);

% 図（wideBottomOutlier.m・wideBottomOutlierWidthThresh.m の体裁にそろえる）
X_HALF = 35;            % 切り出す幅の半分 [px]（対象の列から、溝に平行な方向）
Y_HALF = 14;            % 切り出す高さの半分 [px]（溝を横切る方向。隣の溝の手前まで）
WAVE_MARGIN_MS = 1;     % 波形の、切り出しの時間の範囲から外への時間 [ms]
AMP_LIM_STEP = 0.1;     % 振幅の軸は ±(|振幅| の最大をこの刻みで切り上げた値。1 より小さければ 1)
STYLE = struct("figSizeCrop", [16 13], "figSizeWave", [16 8], "markerSize", 18, "fontSize", 9, ...
    "legendLocation", "northeast", "lineWidthData", 1, "lineWidthAux", 0.5, "ampLimStep", AMP_LIM_STEP, ...
    "colorAll", "cyan", "colorRange", struct("start", "red", "end", "yellow"), "colorSel", "magenta", ...
    "colorWave", [0 0.45 0.74]);
OVERWRITE = false;      % 同じ名前の図を上書きするか（作り直すときだけ true にする）
COPY_DIR = "slides/progress/2026-1208/figures";   % スライドの図の置き場所（rootFolder から）

% タイトル・凡例の表記（docs/rules/figures.md の語彙表の「表記」の列）
LABEL = struct("origD", "original", "inclBound", "inclusive bounds", "centroid", "centroid", ...
    "track", "tracking", "hist", "histogram", "wTh", "width threshold " + W_AFTER + " px");

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);

%% 読み込み
R = struct();
for d = 1:numel(DATA_KEYS)
    path = fullfile(experimentDir(rootFolder, DATA_DATES(d), Create=false), DATA_FILES(d));
    R.(DATA_KEYS(d)) = loadCycleResult(path);
    meta = R.(DATA_KEYS(d)).meta;
    fprintf("%s：%s\n       commit %s、gitDirty %d、スクリプト %s\n", DATA_KEYS(d), path, ...
        meta.gitCommit, meta.gitDirty, meta.scriptName);
end
cond = R.h1104.conditions;
for d = 1:numel(DATA_KEYS)
    c = R.(DATA_KEYS(d)).conditions;
    if c.dThresh ~= cond.dThresh || c.lMask ~= cond.lMask || c.wTh ~= W_BEFORE || ...
            ~isequal(c.filenames, cond.filenames) || c.numImages ~= cond.numImages || ...
            c.numSegments ~= NUM_SEGMENTS || c.upsampling.kind ~= UPSAMPLING
        error("wideBottomOutlierWTh4:conditionsMismatch", ...
            "データの検出の条件（dThresh・lMask・wTh・写真・区間の数・高解像度化）が同じではありません。");
    end
end
numImages = cond.numImages;
queryStep = R.h1104.grooveSelection.tracking.queryStep;
fs = R.h1104.(METHOD).audio.fs;

%% 1. 溝底点・溝底区間の検出（幅の上限 8 と 4）
DET = struct("before", {cell(numImages,1)}, "after", {cell(numImages,1)});
photos = cell(numImages,1);
for i = 1:numImages
    imgs = reconstructImage(cond, i);
    photos{i} = [imgs.img];
    DET.before{i} = detectPhoto(imgs, cond.dThresh, W_BEFORE, queryStep);
    DET.after{i} = detectPhoto(imgs, cond.dThresh, W_AFTER, queryStep);
end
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
    error("wideBottomOutlierWTh4:pointsMismatch", "求め直した溝底点が、保存した溝底点と違います。");
end

%% 2. 溝の選択とデトレンド
SEL = struct(); T = struct();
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
        yc = vertcat(shapes{:});
        amp = (yc - mean(yc)) / trk.ampDivisor;
        SEL.(key).(p) = sel;
        T.(key).(p) = columnTable(sel, DET.(p), shapes, amp, fs, DEV_WINDOW);
        fprintf("%s・%s：溝の選択の警告 %d 件\n", key, p, numel(sel.warnings));
    end
end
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
fprintf("R3：y %.1e、found の不一致 %d、山の中心 %.1e。R4：振幅 %.1e\n", errY, errF, errC, errA);
if errY > EXACT || errF ~= 0 || errC > EXACT || errA > EXACT
    error("wideBottomOutlierWTh4:selectionMismatch", "幅の上限 8 の溝の選択か振幅が、保存した結果と違います。");
end
for d = 1:numel(DATA_KEYS)
    key = DATA_KEYS(d);
    B = T.(key).before; A = T.(key).after;
    got.outliers = [nnz(abs(B.dev) > DEV_TH), nnz(abs(A.dev) > DEV_TH)];
    got.amp08 = [nnz(abs(B.amp) > AMP_TH(1)), nnz(abs(A.amp) > AMP_TH(1))];
    got.amp1 = [nnz(abs(B.amp) > AMP_TH(2)), nnz(abs(A.amp) > AMP_TH(2))];
    fprintf("%s：外れ値 %d → %d、|振幅| > %g が %d → %d、|振幅| > %g が %d → %d\n", key, ...
        got.outliers, AMP_TH(1), got.amp08, AMP_TH(2), got.amp1);
    for f = ["outliers", "amp08", "amp1"]
        if ~isequal(got.(f), EXPECT.(f).(key))
            error("wideBottomOutlierWTh4:countMismatch", "%s の %s が、評価の結果と違います。", key, f);
        end
    end
end

%% 3. 幅の上限 4 の結果で、局所的なずれが大きい点（幅は 4 以下）を探す
fprintf("\n幅の上限 %d の結果で、局所的なずれの絶対値が %.1f px 以上の点（上位 %d 点。幅はすべて %d 以下）\n", ...
    W_AFTER, CAND_MIN_DEV, NUM_CAND, W_AFTER);
for d = 1:numel(DATA_KEYS)
    A = T.(DATA_KEYS(d)).after;
    idx = find(A.found & abs(A.dev) >= CAND_MIN_DEV);
    [~, ord] = sort(abs(A.dev(idx)), "descend");
    idx = idx(ord(1:min(NUM_CAND, numel(ord))));
    fprintf("%s\n", DATA_KEYS(d));
    disp(A(idx, ["groove","photo","x","y","width","dev","dStart","dEnd","amp","timeMs"]));
end
if isempty(fieldnames(TARGET))
    return
end

%% 4. 図にする場所の数値
key = TARGET.data;
d = find(DATA_KEYS == key);
A = T.(key).after;
i = TARGET.photo; j = TARGET.groove;
k = find(A.groove == j & A.photo == i);
xQ = A.x(k);
kc = k(find(xQ == TARGET.x, 1));
fprintf("\n対象：%s・%d本目・写真%d・x=%d：幅 %d、局所的なずれ %.3f px、始めのずれ %.3f、終わりのずれ %.3f、振幅 %.4f、%.3f ms\n", ...
    key, j, i, TARGET.x, A.width(kc), A.dev(kc), A.dStart(kc), A.dEnd(kc), A.amp(kc), A.timeMs(kc));
cols = (TARGET.x-4):(TARGET.x+4);
kk = k(ismember(xQ, cols));
fprintf("前後の列（点を採れた列の溝底区間。始め・終わりは y [px]）\n");
disp(A(kk, ["x","found","y","width","rangeStart","rangeEnd","dev","dStart","dEnd"]));
if A.width(kc) > W_AFTER || ~A.found(kc)
    error("wideBottomOutlierWTh4:notNarrow", "対象の点は、幅が %d 以下の点ではありません。", W_AFTER);
end

%% 5. 図
nG = size(SEL.(key).after.yAbs, 2);
if nG > 1
    cycName = "_" + nG + "cyc"; cycTitle = ", " + nG + " cycles";
    partName = "_img" + i + "_groove" + j; partTitle = "photo " + i + ", groove " + j;
else
    cycName = ""; cycTitle = "";
    partName = "_img" + i; partTitle = "photo " + i;
end
condName = UPSAMPLING + "_" + BOUND + "_wTh" + W_AFTER + "_" + METHOD + "_" + DATA_KIND(d) + cycName + "_" + DATA_MMDD(d);
condTitle = LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.wTh + ", " + LABEL.(METHOD) + ", " + ...
    LABEL.(DATA_KIND(d)) + cycTitle + ", data " + DATA_MMDD(d);

xr = max(1, TARGET.x - X_HALF) : min(numel(xQ), TARGET.x + X_HALF);
yMid = round(median(A.y(k(xr))));
yr = max(1, yMid - Y_HALF) : min(size(photos{i},1), yMid + Y_HALF);
tFirst = A.timeMs(k(xr(1))); tLast = A.timeMs(k(xr(end)));
msRange = [floor(tFirst), max(ceil(tLast), floor(tFirst) + 1)];
tr = [msRange(1) - WAVE_MARGIN_MS, msRange(2) + WAVE_MARGIN_MS];
det = DET.after{i};
fprintf("切り出し：x=%d〜%d、y=%d〜%d、%.3f〜%.3f ms → %d-%d ms、波形 %d-%d ms\n", ...
    xr(1), xr(end), yr(1), yr(end), tFirst, tLast, msRange, tr);
selPts = [A.x(k(A.found(k))), A.y(k(A.found(k)))];

fig = plotCrop(photos{i}, xr, yr, det, selPts, STYLE, ...
    ["all groove-bottom points", "groove-bottom range: start", "groove-bottom range: end", ...
    LABEL.(DATA_KIND(d)) + ", width $\leq$ " + W_AFTER], ...
    ["Groove on image", "(" + condTitle + ",", partTitle + sprintf(", %d-%d ms)", msRange)]);
nameCrop = "grooveOnImage_" + condName + partName + sprintf("_%d-%dms", msRange) + "_grooveBtmRange";
saveFigure(fig, saveDir, nameCrop, Overwrite=OVERWRITE);
close(fig);

fig = plotWave(A, k, tr, STYLE, ["Waveform", "(" + condTitle + ",", partTitle + sprintf(", %d-%d ms)", tr)]);
nameWave = "waveform_" + condName + partName + sprintf("_%d-%dms", tr);
saveFigure(fig, saveDir, nameWave, Overwrite=OVERWRITE);
close(fig);

% スライドの図の置き場所にも写す（png と fig。同じ名前のファイルがあれば上書きしない）
copyDir = fullfile(rootFolder, COPY_DIR);
for nm = [nameCrop, nameWave]
    for ext = [".png", ".fig"]
        dst = fullfile(copyDir, nm + ext);
        if isfile(dst) && ~OVERWRITE
            error("wideBottomOutlierWTh4:copyExists", "写し先に同じ名前のファイルがあります：%s", dst);
        end
        copyfile(fullfile(saveDir, nm + ext), dst);
    end
end
fprintf("\n図の出力先：%s\n写した先：%s\n", saveDir, copyDir);


%% ローカル関数（wideBottomOutlierWidthThresh.m・wideBottomOutlier.m から写した。重心法だけにし、
%% 溝底区間の始め・終わりの列ごとの表と、幅の上限 4 だけを描く図に変えた）
function fig = plotCrop(photo, xr, yr, det, selPts, style, labels, titleLines)
% 上の段に写真だけ、下の段に写真と、すべての溝底点・溝底区間の始めと終わり・選んだ溝底点を、この順に重ねる
% （docs/groove-on-image.md の順）。写真の表示範囲は [0 255] に固定する。強調の図形は描かない
    fig = createFigure([0 0 style.figSizeCrop]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 2, 1, Padding="compact", TileSpacing="compact");
    for t = 1:2
        ax = nexttile(tl);
        imagesc(ax, photo(yr, xr), XData=xr([1 end]), YData=yr([1 end]));
        colormap(ax, gray); clim(ax, [0 255]);
        axis(ax, "image");
        ax.FontSize = style.fontSize;
        ylabel(ax, "$y$ [px]");
        ax.Toolbar.Visible = "off";
    end
    title(tl, titleLines, Interpreter="latex", FontSize=style.fontSize*1.1);
    hold(ax, "on");
    h = gobjects(4,1);
    pts = pointsInView(det.pks, xr, yr);
    h(1) = scatter(ax, pts(:,1), pts(:,2), style.markerSize, style.colorAll, "filled", "o");
    pts = pointsInView(det.rangeStart, xr, yr);
    h(2) = scatter(ax, pts(:,1), pts(:,2), style.markerSize, style.colorRange.start, "filled", "o");
    pts = pointsInView(det.rangeEnd, xr, yr);
    h(3) = scatter(ax, pts(:,1), pts(:,2), style.markerSize, style.colorRange.end, "filled", "o");
    pts = pointsInView(selPts, xr, yr);
    h(4) = scatter(ax, pts(:,1), pts(:,2), style.markerSize, style.colorSel, "filled", "o");
    hold(ax, "off");
    xlabel(ax, "$x$ [px]");
    lgd = legend(ax, h, labels, Location=style.legendLocation, NumColumns=2, FontSize=style.fontSize*0.9);
    lgd.ItemHitFcn = @togglevisibility;
end

function fig = plotWave(A, k, tr, style, titleLines)
% 時間 tr [ms] の範囲の振幅を描き、写真の境目に縦の細い実線を引く。振幅の軸は 0 を中心に上下対称にする。
% y が変わった列の点は描かない（docs/rules/figures.md「凡例」）
    kk = k(A.timeMs(k) >= tr(1) & A.timeMs(k) <= tr(2));
    fig = createFigure([0 0 style.figSizeWave]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, 1, Padding="compact");
    ax = nexttile(tl);
    ax.FontSize = style.fontSize;
    hold(ax, "on");
    h = plot(ax, A.timeMs(kk), A.amp(kk), "-", Color=style.colorWave, LineWidth=style.lineWidthData);
    names = "width threshold 4 px";
    edges = kk(diff([A.photo(kk); NaN]) ~= 0);
    edges = edges(edges < kk(end));
    hb = gobjects(0,1);
    for e = edges'
        hb(end+1) = xline(ax, (A.timeMs(e) + A.timeMs(e+1))/2, "k-", LineWidth=style.lineWidthAux); %#ok<AGROW>
    end
    if ~isempty(hb)
        h(end+1) = hb(1);
        names(end+1) = "photo boundary";
    end
    hold(ax, "off");
    grid(ax, "on");
    xlim(ax, tr);
    ampLim = max(1, ceil(max(abs(A.amp(kk))) / style.ampLimStep) * style.ampLimStep);
    ylim(ax, [-ampLim ampLim]);
    xlabel(ax, "Time [ms]");
    ylabel(ax, "Amplitude");
    title(ax, titleLines);
    legend(ax, h, names, Location=style.legendLocation, FontSize=style.fontSize*0.9);
    ax.Toolbar.Visible = "off";
end

function pks = pointsInView(pks, xRange, yRange)
% 描く範囲（xRange・yRange の端を含む）にある点だけを残す
    inView = pks(:,1) >= xRange(1) & pks(:,1) <= xRange(end) & ...
        pks(:,2) >= yRange(1) & pks(:,2) <= yRange(end);
    pks = pks(inView,:);
end

function det = detectPhoto(imgs, dThresh, widthThresh, queryStep)
% 写真1枚分（区間の ImageData の配列 imgs）の溝底点（重心法）と、点ごとの溝底区間の始め・終わりを求め、
% mergeSegmentPoints で写真1枚分の座標にする（origD なので、行はそのまま y）。
% 出力 det のフィールド（pks・rangeStart・rangeEnd・width は同じ並び）：pks [x y]、rangeStart・rangeEnd
% [x y]（溝底区間の最初・最後の行）、width（最後の行 − 最初の行 [px]）、xQuery（写真1枚分の列）
    numSeg = numel(imgs);
    allPts(numSeg,1) = GroovePointCloud();
    startCells = cell(numSeg,1);
    endCells = cell(numSeg,1);
    for jSegment = 1:numSeg
        map = DarknessMap(imgs(jSegment));
        map = map.setDiffTF(dThresh);
        pts = GroovePointCloud(map);
        extractor = GrooveExtractor(map);
        for x = 1:imgs(jSegment).width
            [firstIdx, lastIdx] = extractor.findThresholdIntervals(map, x);
            [extractor, ~, ~, numPeaks] = extractor.findGrooveBottomIntervals(map, x, firstIdx, lastIdx, widthThresh);
            pts.peakCells{x} = [x*ones(numPeaks,1), extractor.extractByCentroid(map, x)];
        end
        allPts(jSegment) = pts;
        toY = @(c) [c(:,1), (c(:,2) - 1)/map.scaleFactor.row + 1];
        startCells{jSegment} = toY(vertcat(zeros(0,2), extractor.startIdxCells{:}));
        endCells{jSegment} = toY(vertcat(zeros(0,2), extractor.endIdxCells{:}));
    end
    [pks, xQuery, ~, xOffsets] = mergeSegmentPoints(allPts, QueryStep=queryStep);
    for jSegment = 1:numSeg
        startCells{jSegment}(:,1) = startCells{jSegment}(:,1) + xOffsets(jSegment);
        endCells{jSegment}(:,1) = endCells{jSegment}(:,1) + xOffsets(jSegment);
    end
    det = struct("pks", pks, "rangeStart", vertcat(startCells{:}), "rangeEnd", vertcat(endCells{:}), ...
        "xQuery", xQuery);
    det.width = det.rangeEnd(:,2) - det.rangeStart(:,2);
    if ~isequal(size(det.rangeStart), size(pks)) || ~isequal(det.rangeStart(:,1), pks(:,1))
        error("wideBottomOutlierWTh4:rangeCount", "溝底区間の並びが、溝底点の並びと合いません。");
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
% width・rangeStart・rangeEnd（採った点の溝底区間の幅と、最初・最後の行。採れなかった列は NaN）、
% dev・dStart・dEnd（y・始め・終わりから、前後の列（窓 devWindow）の中央値を引いた値。採れなかった列は NaN）、
% shape（デトレンド後）、amp（正規化した振幅）、sample、timeMs（sample/fs [ms]）
    [numImages, nG] = size(sel.yAbs);
    parts = cell(numImages, nG);
    for j = 1:nG
        for i = 1:numImages
            xQ = det{i}.xQuery;
            n = numel(xQ);
            y = sel.yAbs{i,j};
            f = sel.found{i,j};
            w = NaN(n,1); rs = NaN(n,1); re = NaN(n,1);
            [tf, loc] = ismember([xQ(f) y(f)], det{i}.pks, "rows");
            if ~all(tf)
                error("wideBottomOutlierWTh4:pointNotDetected", ...
                    "写真%d・%d本目：選んだ点の中に、検出した溝底点に無い点があります。", i, j);
            end
            w(f) = det{i}.width(loc);
            rs(f) = det{i}.rangeStart(loc,2);
            re(f) = det{i}.rangeEnd(loc,2);
            yf = y;
            yf(~f) = NaN;
            dev = yf - movmedian(yf, devWindow, "omitnan");
            dStart = rs - movmedian(rs, devWindow, "omitnan");
            dEnd = re - movmedian(re, devWindow, "omitnan");
            parts{i,j} = table(repmat(j,n,1), repmat(i,n,1), xQ, y, f, w, rs, re, dev, dStart, dEnd, shapes{i,j}, ...
                'VariableNames', ["groove","photo","x","y","found","width","rangeStart","rangeEnd", ...
                "dev","dStart","dEnd","shape"]);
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
