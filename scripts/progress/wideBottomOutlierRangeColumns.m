% wideBottomOutlierRangeColumns.m
% 進捗報告用（12/08 のスライド）。issue #35 の外れ値付近（1014 の写真8。2026/12/06 から x=1857〜1869、y=281〜292）の写真に、
% 下から順に、暗度の分布を描いた3列（x=1861・1862・1865）の縦線、溝底範囲の始め（赤）と終わり（黄）、
% 自動追跡で選んだ溝底点（緑）を重ねて、results/figures/progress/grooveBottomDetection/ に保存する。
% 写真と縦線は wideBottomOutlierProfileColumns.m の図、溝底範囲と点の色は wideBottomOutlier.m の M2 の図と同じにし、
% 2つの図を1枚にまとめた（ユーザーの指定、2026-12-02）。暗度の立体表示（wideBottomOutlierDarkness3d.m）の
% 緑の線と対応させるため、選んだ溝底点は幅によらず緑で描く。凡例は溝底範囲と溝底点だけに付ける（縦線には付けない）。
% 溝底点と溝底範囲は、保存した結果の条件（幅の上限 8）で写真から求め直し、保存した溝底点と一致することを確かめる。
% experiments/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること。reconstructImage で読み直す）。
% 2026/12/02作成
% 2026/12/03 ユーザーの決定（docs/rules/figures.md の「色」）で、色を表の色にそろえた。選んだ溝底点（COLOR_SEL）は
%            自動追跡の green、溝底範囲の始め・終わりは red・yellow のままである。3列の縦線の色は、MATLAB の既定の
%            色の順番に任せず、同じ値を COLOR_COLUMNS にした（値は前と同じ。暗度の立体表示 wideBottomOutlierDarkness3d.m
%            の凡例の3列と対応する）。OVERWRITE=true で作り直した。色以外は変えていない
% 2026/12/06 ユーザーの依頼（12/08 のスライドの p6 左）で、溝底範囲が広がっている所がはっきり分かるように、表示する範囲を
%            y=280〜295 から y=281〜292（Y_RANGE。x は x=1863 を中心に同じ幅の正方形）に狭め、点の大きさを
%            30 から 60（MARKER_SIZE）にした。OVERWRITE=true で作り直した。範囲と点の大きさ以外は変えていない

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATE = "2026-1014";     % 読み込む結果の日付（experiments/<DATE>/）
DATE_MMDD = extractAfter(DATE, "-");
UPSAMPLING = "origD"; BOUND = "inclBound"; METHOD = "centroid"; SELECTION = "track";  % 名前の条件（語彙表の語）
I_IMG = 8;              % 写真の番号
PROFILE_X = [1861 1862 1865]; % 暗度の分布を描いた列。この順に COLOR_COLUMNS の色を使う
Y_RANGE = [281 292];    % 表示する y の範囲 [px]（溝底範囲が広がった x=1862〜1865 の付近。溝底の暗い線から下の斜面まで）
X_CENTER = 1863;        % 表示する x の中心 [px]（正方形にする）
FIG_SIZE = [8 8.5];     % 図の大きさ [cm]
FONT_SIZE = 9;          % 目盛りの文字 [pt]（MATLAB の既定）
LINE_WIDTH_AUX = 1;     % 列を示す縦線の太さ [pt]
MARKER_SIZE = 60;       % 点の大きさ（scatter の SizeData。すべての種類で同じ）
COLOR_RANGE = struct("start","red","end","yellow");  % 溝底範囲の始めと終わり（M2 と同じ）
COLOR_SEL = "green";    % 選んだ溝底点（自動追跡の色。docs/rules/figures.md の「色」の、写真の上の表）
COLOR_COLUMNS = [0 0.447 0.741; 0.85 0.325 0.098; 0.929 0.694 0.125];  % 3列の縦線の色（PROFILE_X の順。表に無い。
                        % MATLAB の既定の最初の3色。wideBottomOutlier.m の M3、wideBottomOutlierDarkness3d.m と同じ）
LEGEND_LOCATION = "northeast";
OVERWRITE = false;      % 同じ名前の図を上書きするか（作り直すときだけ true にする）

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("origD","original","inclBound","inclusive bounds","centroid","centroid","track","tracking");

%% 読み込み
result = loadCycleResult(fullfile(experimentDir(rootFolder, DATE, Create=false), ...
    "cycleResult_" + UPSAMPLING + "_" + SELECTION + "_" + DATE + ".mat"));
cond = result.conditions;
trk = result.grooveSelection.tracking;
yAbs = trk.yAbsCnt{I_IMG};
found = trk.foundCnt{I_IMG};
imgs = reconstructImage(cond, I_IMG);
photoImg = [imgs.img];

counts = cellfun(@numel, trk.yAbsCnt);
fs = result.(METHOD).audio.fs;
toMs = @(x) (sum(counts(1:I_IMG-1)) + x)/fs*1e3;
msRange = [floor(toMs(min(PROFILE_X))), max(ceil(toMs(max(PROFILE_X))), floor(toMs(min(PROFILE_X))) + 1)];

%% 溝底点と溝底範囲を求め直す
det = detectPhoto(imgs, cond.dThresh, cond.wTh, trk.queryStep);
ks = (I_IMG-1)*cond.numSegments + (1:cond.numSegments);
saved = mergeSegmentPoints(result.(METHOD).pts(ks), QueryStep=trk.queryStep);
if ~isequal(size(saved), size(det.pks)) || max(abs(saved - det.pks), [], "all") > 1e-9
    error("wideBottomOutlierRangeColumns:pointsMismatch", "求め直した溝底点が、保存した溝底点と違います。");
end
pksSel = [det.xQuery(found), yAbs(found)];
if ~all(ismember(pksSel, det.pks, "rows"))
    error("wideBottomOutlierRangeColumns:trackNotDetected", "選んだ点の中に、求め直した溝底点に無い点があります。");
end

%% 図
halfSide = diff(Y_RANGE)/2 + 0.5;
xLim = X_CENTER + [-halfSide halfSide];
yLim = Y_RANGE + [-0.5 0.5];
xr = floor(xLim(1)) : ceil(xLim(2));
yr = Y_RANGE(1) : Y_RANGE(2);
inView = @(p) p(p(:,1) >= xLim(1) & p(:,1) <= xLim(2) & p(:,2) >= yLim(1) & p(:,2) <= yLim(2), :);

fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
ax = axes(fig);
imagesc(ax, photoImg(yr, xr), XData=xr([1 end]), YData=yr([1 end]));
colormap(ax, gray); clim(ax, [0 255]);    % 撮影画像の表示範囲は [0 255] に固定する
axis(ax, "image");
xlim(ax, xLim); ylim(ax, yLim);
ax.FontSize = FONT_SIZE;
hold(ax, "on");
colors = COLOR_COLUMNS;
for k = 1:numel(PROFILE_X)
    xline(ax, PROFILE_X(k), "-", Color=colors(k,:), LineWidth=LINE_WIDTH_AUX);
end
h = gobjects(3, 1);
p = inView(det.rangeStart);
h(1) = scatter(ax, p(:,1), p(:,2), MARKER_SIZE, COLOR_RANGE.start, "filled", "o");
p = inView(det.rangeEnd);
h(2) = scatter(ax, p(:,1), p(:,2), MARKER_SIZE, COLOR_RANGE.end, "filled", "o");
p = inView(pksSel);
h(3) = scatter(ax, p(:,1), p(:,2), MARKER_SIZE, COLOR_SEL, "filled", "o");
hold(ax, "off");
xlabel(ax, "$x$ [px]"); ylabel(ax, "$y$ [px]");
title(ax, ["Groove on image", "(" + LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ", " + ...
    LABEL.(SELECTION) + ",", "data " + DATE_MMDD + ", photo " + I_IMG + sprintf(", %d-%d ms)", msRange)]);
legend(ax, h, ["groove-bottom range: start", "groove-bottom range: end", LABEL.(SELECTION)], ...
    Location=LEGEND_LOCATION, FontSize=FONT_SIZE*0.9);
ax.Toolbar.Visible = "off";

fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, "grooveOnImage_" + UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + SELECTION + "_" + ...
    DATE_MMDD + "_img" + I_IMG + sprintf("_%d-%dms", msRange) + "_grooveBtmRange_profileColumns", Overwrite=OVERWRITE);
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
        error("wideBottomOutlierRangeColumns:rangeCount", "溝底範囲の並びが、溝底点の並びと合いません。");
    end
end
