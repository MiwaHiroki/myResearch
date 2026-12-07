% wideBottomOutlierManualVsTrack.m
% 進捗報告用（12/08 のスライドの p5）。issue #35 の素材 M2 の作り直し。
% 溝底区間の幅の上限を直す前（8 px）の1周分のデータ（1014）で、音声の 715 ms に振幅1付近の外れ値が出た所
% （写真8、x=1862〜1865）の付近を、写真の切り出しにして results/figures/progress/grooveBottomDetection/ に
% 保存する。上の段は写真だけ、下の段は写真に、次の5種類の点を、この順に重ねる（描き方は docs/groove-on-image.md）。
%   すべての溝底点（cyan）、溝底範囲の始め（red）・終わり（yellow）、自動追跡（track）で選んだ溝の溝底点（green。
%   幅で色を分けない）、手動選択（manual）で選んだ溝の溝底点（magenta）。自動追跡を先、手動選択を後に描く。
%   2つが同じ点を選んだ列は magenta だけが見え、手動選択の点が無い列だけ、green の点が見える。
% 見せたいこと：外れ値は、溝の選び方（手動選択・自動追跡）によらず、溝底点そのもの（溝底範囲が下へ広がった点）
%   から来ている。手動選択はこの3列の点がヒストグラムの帯の外にあって採らなかった（前後の列から補間した）ので
%   音声に外れ値が出なかった、という説明を、写真の上で見せる。
% 補間した列（点を採れなかった列）は、手動選択と自動追跡のどちらも描かない（線でもつながない）。
%   docs/groove-on-image.md の決まり（実際に選んだ点だけを描く）と、2つの溝の選び方で同じ扱いにするため。
%   点が無い列が、そのまま見える。
% 溝底点と溝底範囲は cycleResult に保存していないので、写真を reconstructImage で読み直し、保存した conditions
% （幅の上限 wTh、暗さのしきい値 dThresh）で求め直し、保存した溝底点（pts）と一致することを確かめる。
% 手動選択の点は、保存したクリック位置（grooveSelection.p1・p2）で fitGroove を ginput なしで呼び直し、
% extractGrooveShape と同じ範囲の点を選んで求める。その点から作り直した y が、保存した ycoords と一致する
% ことを確かめる（grooveOnImageManualAndTrack.m と同じ手順）。
% 手動選択と自動追跡の2つのファイルの溝底点が同じことも確かめる。
% experiments/ は読むだけで、何も保存しない。ginput は使わない。
% 検出と手動選択のローカル関数は wideBottomOutlier.m の detectPhoto と grooveOnImageManualAndTrack.m から写した。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること。reconstructImage で読み直す）。
% 2026/12/06作成

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATE = "2026-1014";     % 読み込む結果の日付（experiments/<DATE>/）
DATE_MMDD = extractAfter(DATE, "-");   % 図の名前とタイトルに書くデータの日付（MMDD。docs/rules/figures.md）
UPSAMPLING = "origD";   % 高解像度化（自動追跡は origD だけ）
BOUND = "inclBound";    % 溝底の判定。1014 のデータは ad46b44 以降のコード（3261e62）で作ったので、境界値を含める判定
METHOD = "centroid";    % 溝底の抽出法（この素材は重心法だけ）
W_BEFORE = 8;           % 読み込む結果の溝底区間の幅の上限 [px]（直す前の値。conditions.wTh と照らす）
I_IMG = 8;              % 写真の番号
TARGET_X = [1862 1865]; % 外れ値の列の範囲（写真の中の px）。切り出しの中心と、名前の時間の範囲を決める
X_HALF = 35;            % 切り出す幅の半分 [px]（M2 と同じ）
Y_HALF = 14;            % 切り出す高さの半分 [px]（M2 と同じ）
FIG_SIZE = [16 13];     % 図の大きさ [cm]（M2 と同じ）
MARKER_SIZE = 18;       % 点の大きさ（scatter の SizeData。すべての種類で同じ）
FONT_SIZE = 9;          % 目盛りの文字 [pt]（MATLAB の既定。軸ラベル・タイトルは 1.1 倍、凡例は 0.9 倍）
LEGEND_LOCATION = "northeast";
% 色（docs/rules/figures.md の「色」の、写真の上の表）
COLOR_ALL = "cyan";                                   % すべての溝底点
COLOR_RANGE = struct("start","red","end","yellow");   % 溝底範囲の始め・終わり
COLOR_SEL = struct("manual","magenta","track","green"); % 溝の選び方ごとの、選んだ溝底点
OVERWRITE = false;      % 同じ名前の図を上書きするか（作り直すときだけ true にする）

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("origD","original","inclBound","inclusive bounds","centroid","centroid", ...
    "manual","manual","track","tracking");

%% 読み込み
expDir = experimentDir(rootFolder, DATE, Create=false);
manual = loadCycleResult(fullfile(expDir, "cycleResult_" + UPSAMPLING + "_" + DATE + ".mat"));
track = loadCycleResult(fullfile(expDir, "cycleResult_" + UPSAMPLING + "_track_" + DATE + ".mat"));
for sel = ["manual", "track"]
    r = struct("manual", manual, "track", track).(sel);
    fprintf("%s：commit %s、gitDirty %d、スクリプト %s、wTh %g\n", sel, r.meta.gitCommit, r.meta.gitDirty, ...
        r.meta.scriptName, r.conditions.wTh);
    if r.conditions.wTh ~= W_BEFORE || r.conditions.upsampling.kind ~= UPSAMPLING
        error("wideBottomOutlierManualVsTrack:conditionsMismatch", ...
            "%s の幅の上限（%g）か高解像度化が、パラメータと違います。", sel, r.conditions.wTh);
    end
end
condManual = manual.conditions;
condTrack = track.conditions;
selManual = manual.grooveSelection;
trk = track.grooveSelection.tracking;
numSegments = condManual.numSegments;
suffix = "Cnt";   % 重心法（grooveSelection.tracking のフィールド名の終わり）
yAbs = trk.("yAbs" + suffix){I_IMG};
found = trk.("found" + suffix){I_IMG};

% 時刻（名前とタイトルの範囲）
counts = cellfun(@numel, trk.("yAbs" + suffix));
fs = track.(METHOD).audio.fs;
if sum(counts) ~= numel(track.(METHOD).audio.signal)
    error("wideBottomOutlierManualVsTrack:sampleCount", "列の数の合計が、音声のサンプルの数と違います。");
end
toMs = @(x) (sum(counts(1:I_IMG-1)) + x)/fs*1e3;
msRange = [floor(toMs(TARGET_X(1))), max(ceil(toMs(TARGET_X(2))), floor(toMs(TARGET_X(1))) + 1)];

%% 溝底点と溝底範囲（写真 I_IMG の1枚分）
imgs = reconstructImage(condTrack, I_IMG);
photoImg = [imgs.img];
det = detectPhoto(imgs, condTrack.dThresh, condTrack.wTh, trk.queryStep);
ks = (I_IMG-1)*numSegments + (1:numSegments);
savedTrack = mergeSegmentPoints(track.(METHOD).pts(ks), QueryStep=trk.queryStep);
[savedManual, ~, ~, xOffsets] = mergeSegmentPoints(manual.(METHOD).pts(ks), QueryStep=trk.queryStep);
if ~isequal(size(savedTrack), size(det.pks)) || max(abs(savedTrack - det.pks), [], "all") > 1e-9
    error("wideBottomOutlierManualVsTrack:pointsMismatch", "求め直した溝底点が、保存した溝底点（自動追跡）と違います。");
end
if ~isequal(savedManual, savedTrack)
    error("wideBottomOutlierManualVsTrack:filesMismatch", "手動選択と自動追跡のファイルで、溝底点が違います。");
end
if size(photoImg,2) ~= numel(det.xQuery) || numel(yAbs) ~= numel(det.xQuery)
    error("wideBottomOutlierManualVsTrack:widthMismatch", "写真の幅、列の数、追跡した y の数が合いません。");
end
fprintf("写真%d：求め直した溝底点 %d 点が、保存した溝底点と一致した（手動選択のファイルとも同じ）。\n", I_IMG, size(det.pks,1));

%% 自動追跡で選んだ溝底点（点を採れた列だけ）
pksTrack = [det.xQuery(found), yAbs(found)];
if ~all(ismember(pksTrack, det.pks, "rows"))
    error("wideBottomOutlierManualVsTrack:trackNotDetected", "選んだ点の中に、求め直した溝底点に無い点があります。");
end

%% 手動選択で選んだ溝底点（保存したクリック位置で、ginput なしで溝の選択をやり直す）
pksManualCells = cell(numSegments,1);
for jSegment = 1:numSegments
    k = ks(jSegment);
    segPts = manual.(METHOD).pts(k);
    segPks = vertcat(segPts.peakCells{:});
    [p1, ~, pksCorCell] = fitGroove(jSegment, [], zeros(1,2), segPts.width, condManual.hPrl, {segPks}, ...
        P1=selManual.p1(k,:), P2=selManual.p2(k,:));
    pksCor = pksCorCell{1};
    grooveCenter = findGrooveCenter(pksCor, p1(2), BinWidth=condManual.binWidth, MinPeakHeight=condManual.thHist);
    inGroove = (pksCor(:,2) >= grooveCenter - condManual.tol) & (pksCor(:,2) <= grooveCenter + condManual.tol);
    % 選んだ点から音声の y を作り直し、保存した ycoords と一致するかを確かめる
    shape = extractGrooveShape(pksCor, grooveCenter, (1:segPts.width)', Tolerance=condManual.tol);
    shape = detrendGrooveShape(shape, PolyDegree=condManual.polyDegree);
    if max(abs(shape(:,2) - manual.(METHOD).ycoords{k})) > 1e-9
        error("wideBottomOutlierManualVsTrack:manualMismatch", ...
            "区間%d：作り直した y が、保存した ycoords と違います。", jSegment);
    end
    pksManualCells{jSegment} = [segPks(inGroove,1) + xOffsets(jSegment), segPks(inGroove,2)];
end
pksManual = vertcat(pksManualCells{:});
if ~all(ismember(pksManual, det.pks, "rows"))
    error("wideBottomOutlierManualVsTrack:manualNotDetected", "手動選択の点の中に、溝底点に無い点があります。");
end

%% 切り出す範囲と、点の無い列の確認
xc = round(mean(TARGET_X));
xRange = max(1, xc-X_HALF) : min(size(photoImg,2), xc+X_HALF);
yc = round(yAbs(xc));
yRange = max(1, yc-Y_HALF) : min(size(photoImg,1), yc+Y_HALF);
colsTrack = unique(pksTrack(:,1));
colsManual = unique(pksManual(:,1));
fprintf("切り出し x=%d〜%d、y=%d〜%d。\n", xRange(1), xRange(end), yRange(1), yRange(end));
fprintf("切り出しの中で、自動追跡の点が無い列（補間した列）：%s\n", mat2str(setdiff(xRange, colsTrack)));
fprintf("切り出しの中で、手動選択の点が無い列（補間した列）：%s\n", mat2str(setdiff(xRange, colsManual)));
for x = TARGET_X(1)-1 : TARGET_X(2)+1
    fprintf("x=%d：自動追跡 %s、手動選択 %s\n", x, mat2str(pksTrack(pksTrack(:,1) == x, 2)'), ...
        mat2str(pksManual(pksManual(:,1) == x, 2)'));
end

%% 図
fig = plotCrop(photoImg, xRange, yRange, det, pksManual, pksTrack, FIG_SIZE, MARKER_SIZE, FONT_SIZE, ...
    LEGEND_LOCATION, COLOR_ALL, COLOR_RANGE, COLOR_SEL, LABEL, ...
    ["Groove on image: " + LABEL.manual + " vs " + LABEL.track, ...
    "(" + LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ", data " + DATE_MMDD + ...
    ", photo " + I_IMG + sprintf(", %d-%d ms)", msRange)]);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, "grooveOnImage_manualVsTrack_" + UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + ...
    DATE_MMDD + "_img" + I_IMG + sprintf("_%d-%dms", msRange) + "_grooveBtmRange", Overwrite=OVERWRITE);
close(fig);


%% ローカル関数
function det = detectPhoto(imgs, dThresh, widthThresh, queryStep)
% 写真1枚分の溝底点（重心法）と溝底範囲の始め・終わりを求める（wideBottomOutlier.m の detectPhoto と同じ処理）。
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
    det = struct("pks", pks, "rangeStart", vertcat(startCells{:}), "rangeEnd", vertcat(endCells{:}), "xQuery", xQuery);
    if ~isequal(size(det.rangeStart), size(pks)) || ~isequal(det.rangeStart(:,1), pks(:,1))
        error("wideBottomOutlierManualVsTrack:rangeCount", "溝底範囲の並びが、溝底点の並びと合いません。");
    end
end

function fig = plotCrop(photoImg, xRange, yRange, det, pksManual, pksTrack, figSize, markerSize, fontSize, ...
        legendLocation, colorAll, colorRange, colorSel, label, titleLines)
% 上の段に写真だけ、下の段に写真と、すべての溝底点・溝底範囲の始めと終わり・手動選択の点・自動追跡の点を、
% この順に重ねる（docs/groove-on-image.md の順。ただし自動追跡を先、手動選択を後に描く）。同じ位置の点は、後に描く
% 手動選択の色が見えるので、手動選択の点が無い列（補間した列）だけ、自動追跡の点が見える。
% 凡例のクリックで表示を切り替えられる。写真の表示範囲は [0 255] に固定する（docs/rules/figures.md）
    fig = createFigure([0 0 figSize]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 2, 1, Padding="compact", TileSpacing="compact");
    for t = 1:2
        ax = nexttile(tl);
        imagesc(ax, photoImg(yRange,xRange), XData=xRange([1 end]), YData=yRange([1 end]));
        colormap(ax, gray); clim(ax, [0 255]);
        axis(ax, "image");
        ax.FontSize = fontSize;
        ylabel(ax, "$y$ [px]");
        ax.Toolbar.Visible = "off";
    end
    title(tl, titleLines, Interpreter="latex", FontSize=fontSize*1.1);
    inView = @(p) p(p(:,1) >= xRange(1) & p(:,1) <= xRange(end) & p(:,2) >= yRange(1) & p(:,2) <= yRange(end), :);
    hold(ax, "on");
    h = gobjects(5,1);
    p = inView(det.pks);
    h(1) = scatter(ax, p(:,1), p(:,2), markerSize, colorAll, "filled", "o");
    p = inView(det.rangeStart);
    h(2) = scatter(ax, p(:,1), p(:,2), markerSize, colorRange.start, "filled", "o");
    p = inView(det.rangeEnd);
    h(3) = scatter(ax, p(:,1), p(:,2), markerSize, colorRange.end, "filled", "o");
    p = inView(pksTrack);   % 自動追跡を先に、手動選択を後に描く（手動選択の点が無い列で、自動追跡の点が見える）
    h(5) = scatter(ax, p(:,1), p(:,2), markerSize, colorSel.track, "filled", "o");
    p = inView(pksManual);
    h(4) = scatter(ax, p(:,1), p(:,2), markerSize, colorSel.manual, "filled", "o");
    hold(ax, "off");
    xlabel(ax, "$x$ [px]");
    lgd = legend(ax, h, ["all groove-bottom points", "groove-bottom range: start", "groove-bottom range: end", ...
        label.manual, label.track], Location=legendLocation, NumColumns=3, FontSize=fontSize*0.9);
    lgd.ItemHitFcn = @togglevisibility;
end
