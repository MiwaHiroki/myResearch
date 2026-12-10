% trackSearchRangeLostGroove.m
% 進捗報告用。issue #35 の12/08 の進捗報告を作り直すためのスクリプト（依頼 (A)）。
% 外れ値を減らす手法の案1「自動追跡で溝底点を探す範囲を狭くする」が失敗することを示す図を作る。
% 自動追跡（trackGroove）は、直近に採った点から予測した y の前後 Tolerance [px] 以内にある溝底点を採る。
% 1周分（1014）で、探す範囲 Tolerance を 2 px（保存した結果の値）と 1.0 px にして、保存したクリック位置から
% 追跡し直す。1.0 px では、写真1の途中で溝を見失い、その先の列で溝底点を採れなくなる。
% 溝を見失い始める所を写真に重ね、2つの探す範囲で採れた点を上下に並べて results/figures/progress/grooveBottomDetection/ に保存する。
% 保存した結果の追跡（探す範囲 2 px）が、求め直した結果と一致すること、点を採れなかった列の数が
% 17 → 1,449 列（issue #35 本文の「確かめたこと」4の表）と一致することを確かめてから、図を作る。
% experiments/ は読むだけで、何も保存しない。ginput は使わない。
% 要る処理は、wideBottomOutlierWTh4.m（plotCrop など）から写した（既存のスクリプトは変えていない）。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
% 2026/12/11作成

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATA_DATE = "2026-1014";
DATA_MMDD = extractAfter(DATA_DATE, "-");   % 図の名前とタイトルに書くデータの日付（MMDD）
DATA_FILE = "cycleResult_origD_track_2026-1014.mat";
UPSAMPLING = "origD";   % 高解像度化（自動追跡は origD だけ）
BOUND = "inclBound";    % 溝底の判定。このデータは ad46b44 以降のコードで作った
METHOD = "centroid";    % 溝底の抽出法（重心法だけ）
SELECT = "track";       % 溝の選び方
TOLERANCES = [2 1.0];   % 探す範囲 [px]。1つ目が保存した結果の値
NUM_SEGMENTS = 10;      % 写真1枚あたりの区間の数
EXPECT_LOST = [17 1449];   % 探す範囲ごとの、点を採れなかった列の数（1周分の合計。issue #35 本文）
PHOTO = 1;              % 図にする写真
MIN_RUN = 100;          % 溝を見失った所とみなす、点を採れない列が続く長さの下限 [列]
X_BEFORE = 100;         % 溝を見失い始める列から、左へ切り出す幅 [px]
X_AFTER = 100;          % 溝を見失い始める列から、右へ切り出す幅 [px]
Y_HALF = 16;            % 切り出す高さの半分 [px]（溝を横切る方向）
STYLE = struct("figSize", [16 10], "markerSize", 18, "fontSize", 9, "legendLocation", "northeast", ...
    "colorAll", "cyan", "colorSel", "green");   % 色は docs/rules/figures.md の「色」（すべての溝底点 cyan、自動追跡 green）
OVERWRITE = false;      % 同じ名前の図を上書きするか

LABEL = struct("origD", "original", "inclBound", "inclusive bounds", "centroid", "centroid", "track", "tracking");
THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);

%% 読み込み
path = fullfile(experimentDir(rootFolder, DATA_DATE, Create=false), DATA_FILE);
R = loadCycleResult(path);
fprintf("%s\n       commit %s、gitDirty %d、スクリプト %s\n", path, R.meta.gitCommit, R.meta.gitDirty, R.meta.scriptName);
cond = R.conditions;
gs = R.grooveSelection;
trk = gs.tracking;
if trk.tolerance ~= TOLERANCES(1) || cond.numSegments ~= NUM_SEGMENTS || cond.upsampling.kind ~= UPSAMPLING
    error("trackSearchRangeLostGroove:conditionsMismatch", "保存した結果の条件が、パラメータと違います。");
end
fs = R.(METHOD).audio.fs;
seeds = trackingSeeds(gs, NUM_SEGMENTS);
numImages = cond.numImages;

%% 1. 探す範囲ごとの追跡（全8枚。点を採れなかった列の数を、保存した結果と照らし合わせる）
PKS = cell(numImages,1); XQ = cell(numImages,1);
FOUND = cell(numImages, numel(TOLERANCES));
Y = cell(numImages, numel(TOLERANCES));
for i = 1:numImages
    ks = (i-1)*NUM_SEGMENTS + (1:NUM_SEGMENTS);
    [PKS{i}, XQ{i}] = mergeSegmentPoints(R.(METHOD).pts(ks), QueryStep=trk.queryStep);
    for t = 1:numel(TOLERANCES)
        w = warning("off", "trackGroove:longGap");   % 溝を見失う警告は、見失う所の確認に使うので表示しない
        [pts, FOUND{i,t}] = trackGroove(PKS{i}, [XQ{i}(1) seeds(i,2)], XQ{i}, "Tolerance", TOLERANCES(t), ...
            "FitLength", trk.fitLength, "SnapRadius", trk.snapRadius, "InitLength", trk.initLength, ...
            "MaxGapLength", trk.maxGapLength);
        warning(w);
        Y{i,t} = pts(:,2);
    end
    if ~isequal(FOUND{i,1}, gs.tracking.foundCnt{i}) || max(abs(Y{i,1} - gs.tracking.yAbsCnt{i})) > 1e-9
        error("trackSearchRangeLostGroove:selectionMismatch", "写真%d：求め直した追跡が、保存した結果と違います。", i);
    end
end
numLost = zeros(1, numel(TOLERANCES));
for t = 1:numel(TOLERANCES)
    numLost(t) = sum(cellfun(@(f) nnz(~f), FOUND(:,t)));
end
fprintf("点を採れなかった列の数（探す範囲 %s px）：%s（出典 %s）\n", join(string(TOLERANCES), "、"), ...
    join(string(numLost), "、"), join(string(EXPECT_LOST), "、"));
if ~isequal(numLost, EXPECT_LOST)
    error("trackSearchRangeLostGroove:countMismatch", "点を採れなかった列の数が、出典の数と違います。");
end
fprintf("写真ごとの、点を採れなかった列の数（探す範囲 %s px）\n", join(string(TOLERANCES), "、"));
disp([(1:numImages)', cell2mat(cellfun(@(f) nnz(~f), FOUND, UniformOutput=false))]);

%% 2. 溝を見失い始める所（探す範囲 1.0 px で点を採れない列が MIN_RUN 列以上続く最初の所）
i = PHOTO;
lost = ~FOUND{i,2};
d = diff([0; lost; 0]);
runStart = find(d == 1); runEnd = find(d == -1) - 1;
isLong = (runEnd - runStart + 1) >= MIN_RUN;
if ~any(isLong)
    error("trackSearchRangeLostGroove:noRun", "写真%d に、点を採れない列が %d 列以上続く所がありません。", i, MIN_RUN);
end
r = find(isLong, 1);
xLost = XQ{i}(runStart(r));
runLen = runEnd(r) - runStart(r) + 1;
fprintf("写真%d：探す範囲 %g px で、x=%d から %d 列続けて点を採れない（探す範囲 %g px では、その列のうち %d 列）\n", ...
    i, TOLERANCES(2), xLost, runLen, TOLERANCES(1), nnz(~FOUND{i,1}(runStart(r):runEnd(r))));

%% 3. 切り出す範囲と、図の名前
photo = [reconstructImage(cond, i).img];
if size(photo,2) ~= numel(XQ{i})
    error("trackSearchRangeLostGroove:photoSize", "写真の幅が、溝底点の列の数と違います。");
end
xr = max(1, xLost - X_BEFORE) : min(numel(XQ{i}), xLost + X_AFTER);
yMid = round(median(Y{i,1}(xr)));
yr = max(1, yMid - Y_HALF) : min(size(photo,1), yMid + Y_HALF);
offset = sum(cellfun(@numel, XQ(1:i-1)));   % 前の写真までの列の数（1本目の音声のサンプル番号）
msRange = [floor((offset + xr(1)) / fs * 1e3), ceil((offset + xr(end)) / fs * 1e3)];
fprintf("切り出し：x=%d〜%d、y=%d〜%d、%d-%d ms\n", xr(1), xr(end), yr(1), yr(end), msRange);

% 探す範囲を比べているが、図の名前に使える語が語彙表に無いので、探す範囲は凡例と各段のタイトルに書く
condName = UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + SELECT + "_" + DATA_MMDD;
partName = "_img" + i + sprintf("_%d-%dms", msRange);
figName = "grooveOnImage_" + condName + partName;
titleLines = ["Groove on image", "(" + LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ", " + ...
    LABEL.(SELECT) + ", data " + DATA_MMDD + ", photo " + i + sprintf(", %d-%d ms)", msRange)];

%% 4. 図
fig = createFigure([0 0 STYLE.figSize]);
fig.Visible = "off";
tl = tiledlayout(fig, numel(TOLERANCES), 1, Padding="compact", TileSpacing="compact");
for t = 1:numel(TOLERANCES)
    ax = nexttile(tl);
    imagesc(ax, photo(yr, xr), XData=xr([1 end]), YData=yr([1 end]));
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
    axis(ax, "image");
    ax.FontSize = STYLE.fontSize;
    ax.Toolbar.Visible = "off";
    ylabel(ax, "$y$ [px]");
    hold(ax, "on");
    h = gobjects(2,1);
    pts = pointsInView(PKS{i}, xr, yr);
    h(1) = scatter(ax, pts(:,1), pts(:,2), STYLE.markerSize, STYLE.colorAll, "filled", "o");
    f = FOUND{i,t};
    pts = pointsInView([XQ{i}(f), Y{i,t}(f)], xr, yr);
    h(2) = scatter(ax, pts(:,1), pts(:,2), STYLE.markerSize, STYLE.colorSel, "filled", "o");
    hold(ax, "off");
    if t == numel(TOLERANCES)
        xlabel(ax, "$x$ [px]");
    end
    title(ax, "search range " + sprintf("%g", TOLERANCES(t)) + " px", FontSize=STYLE.fontSize);
    lgd = legend(ax, h, ["all groove-bottom points", LABEL.(SELECT) + ", search range " + sprintf("%g", TOLERANCES(t)) + " px"], ...
        Location=STYLE.legendLocation, NumColumns=2, FontSize=STYLE.fontSize*0.9);
    lgd.ItemHitFcn = @togglevisibility;
end
title(tl, titleLines, Interpreter="latex", FontSize=STYLE.fontSize*1.1);
saveFigure(fig, saveDir, figName, Overwrite=OVERWRITE);
close(fig);
fprintf("\n図の出力先：%s\n名前：%s\n", saveDir, figName);


%% ローカル関数（wideBottomOutlierWTh4.m から写した）
function pks = pointsInView(pks, xRange, yRange)
% 描く範囲（xRange・yRange の端を含む）にある点だけを残す
    inView = pks(:,1) >= xRange(1) & pks(:,1) <= xRange(end) & ...
        pks(:,2) >= yRange(1) & pks(:,2) <= yRange(end);
    pks = pks(inView,:);
end
