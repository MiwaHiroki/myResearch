% wideImageAllPoints.m
% 進捗報告用。issue #40 の素材 M8（ユーザーの決定、2026-12-13）。
% 写真4の、87周目の多項式で傾きを補正したすべての溝底点を、写真に重ねず、白い背景に点だけで描く（左）。
% その右に、補正後の溝底点の y座標のヒストグラム（評価スクリプトが山を選ぶのに使ったもの。ビンの幅 1 px）を、
% 縦軸が y座標、横軸が度数の横向きの棒で描き、縦軸を左の図とそろえる。どの溝もおおよそ平行に並び、
% 左右で溝とヒストグラムの山が対応して見える。
% 左の図では、最も近い山の中心から ±3 px（点が選択される帯）の外にある点を、色を変えて重ねる。
% 離れた溝が、写真の左端で帯からはみ出す様子を見るためである。
% 87周目の多項式（trend）と山の中心は、評価スクリプトが 2026-12-01 の実行フォルダの wideImageGrooves.mat に保存した
% ものを読む。溝底点は保存されていないので、評価と同じ処理で求め直し、保存した多項式で補正したヒストグラムの山が、
% 保存した山の中心とすべて一致することを確かめる。グリッドは表示しない。ginput は使わない。
% 実行フォルダ・data/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること。worktree で実行するときは、data/・results/ はメインのチェックアウトを読む。
% 2026/12/13作成（issue #40）
% 2026/12/13（2回目）ユーザーの依頼（12/08 のスライドの作り直し）で、図に描く溝を 51 周分（62〜112 周目。素材 M5 の
%            peakOffset の図と同じ範囲）にし、帯の外の点をヒストグラムでも色（左の図と同じ赤）で分けた
%            （棒を、帯の中の点と外の点に分けて積み重ねる）。87周目と、素材 M5 で比べた4本（62・67・107・112 周目）の
%            山の頭に、素材 M5 と同じ色の点を置き、M5 とのつながりを見せる。OVERWRITE=true で作り直した
% 2026/12/13（3回目）ユーザーの依頼で、帯の外の色を赤から金 [1 0.75 0] に変えた（ヒストグラムの帯の外の部分も同じ色）。OVERWRITE=true で作り直した

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1201_wideImage_2";   % k=5〜40 の実行（溝の番号 24〜160 の山の中心が保存されている）
PHOTO = 4;                             % 素材 M5 と同じ写真
BAND_TOL = 3;                          % 帯の半分の幅 [px]（評価スクリプトと同じ）
BIN_WIDTH = 1;                         % ヒストグラムのビンの幅 [px]（評価スクリプトと同じ）
MIN_PEAK_RATIO = 0.3;                  % 山とみなす高さ ＝ この割合 × 列の数（評価スクリプトと同じ）
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;
GROOVE_RANGE = [62 112];               % 図に描く溝の番号の範囲（51周分。素材 M5 の peakOffset の図と同じ範囲。2026-12-13、ユーザーの依頼。前は 72〜102）
MARK_GROOVES = [62 67 87 107 112];     % 山の頭に点を置く溝の番号（素材 M5 の peakOffset の図の5本）
FIRST_GROOVE_NO = 87;                  % 87周目の溝の番号
Y_PAD = 20;                            % 縦軸の範囲を、範囲の端の山の中心から広げる幅 [px]

% 図
FIG_SIZE = [16 10];                    % [cm]
MARKER_SIZE = 2;                       % 点の大きさ（plot の MarkerSize [pt]。約70万点なので小さくする）
LINE_WIDTH_AUX = 0.5;                  % 補助の線（山の高さのしきい値）の太さ [pt]
LEGEND_LOCATION = "northeast";
% 色：白い背景では cyan が見えにくいので、cyan を暗くした青緑にした。帯の外の点は橙にした（2026-12-13 に金を選んだが、2026-12-14 にユーザーが見にくいとして案Bの橙に代えた）。
% 「白い背景の図」の色の表に、溝底点の色は無いので、この issue の素材で決める。
COLOR_POINT = [0 0.55 0.65];
COLOR_OUT = [1 0.55 0.05];
COLOR_AUX = [0.4 0.4 0.4];
COLORS_MARK = struct("g62", [0 0.25 0.65], "g67", [0.4 0.6 0.95], "g87", [0 0.65 0], ...
    "g107", [0.9 0.5 0.7], "g112", [0.6 0 0.4]);   % 素材 M5（wideImageBandOffset.m）と同じ色（87周目は緑、外側は青系、内側は赤紫系）
HIST_LINE_WIDTH = 0.5;                 % ヒストグラムの輪郭の太さ [pt]（1 px 幅のビンが細く消えないように、棒の色と同じ色の線を付ける）
MARK_SIZE = 4;                         % 山の頭の点の大きさ（plot の MarkerSize [pt]）
LEGEND_POINT_SIZE = 3;                 % 凡例の inside band・outside band の点の大きさ（plot の MarkerSize [pt]。溝の点 MARK_SIZE より小さくする）
OVERWRITE = true;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid","hist","histogram");
BOUND = "inclBound";

%% 読み込みと求め直し
mainRoot = findMainRoot(rootFolder);
S = load(fullfile(mainRoot, "results", "multiGroove", RUN_NAME, "wideImageGrooves.mat"), "photosSaved");
p = S.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
[ranges, photo] = detectRanges(wideImg, p.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
pks = ranges(:, [1 4]);
n = numel(p.xQuery);
if size(photo,2) ~= n
    error("wideImageAllPoints:columnMismatch", "写真の列の数が、評価の結果と違います。");
end
yCor = pks(:,2) - polyval(p.trend.p, pks(:,1), p.trend.S, p.trend.mu);
minPeakHeight = MIN_PEAK_RATIO * n;
[~, infoHist] = findGrooveCenters([pks(:,1), yCor], 1, BinWidth=BIN_WIDTH, MinPeakHeight=minPeakHeight);
if ~all(ismember(round(p.centers(:), 6), round(infoHist.peakCenters(:), 6)))
    error("wideImageAllPoints:centerMismatch", "求め直した山が、保存した山の中心と一致しません。");
end
fprintf("溝底点 %d 点。保存した山の中心 %d 個が、求め直したヒストグラムの山と一致した\n", size(pks,1), numel(p.centers));

%% 帯の外の点
centers = sort(p.centers(:));
[~, iNear] = min(abs(yCor - centers'), [], 2);
dNear = yCor - centers(iNear);
isOut = abs(dNear) > BAND_TOL;
leftEighth = pks(:,1) <= n / 8;
fprintf("最も近い山の中心から ±%d px の外にある点：全体 %d 点（%.1f%%）、写真の左 1/8 では %.1f%%、残りでは %.1f%%\n", ...
    BAND_TOL, nnz(isOut), 100*mean(isOut), 100*mean(isOut(leftEighth)), 100*mean(isOut(~leftEighth)));

[~, edges] = histcounts(yCor, BinWidth=BIN_WIDTH);
countsIn = histcounts(yCor(~isOut), edges);    % 帯の中の点の度数
countsOut = histcounts(yCor(isOut), edges);    % 帯の外の点の度数
binCenters = edges(1:end-1) + diff(edges)/2;
inRange = p.grooveNo >= GROOVE_RANGE(1) & p.grooveNo <= GROOVE_RANGE(2);
yLim = [min(p.centers(inRange)) - Y_PAD, max(p.centers(inRange)) + Y_PAD];
inY = yCor >= yLim(1) & yCor <= yLim(2);
fprintf("縦軸の範囲 %.0f〜%.0f px（溝 %d〜%d の山の中心から %d px 広げた）。この範囲の点 %d 点のうち、帯の外の点 %d 点（%.1f%%）、写真の左 1/8 では %.1f%%、残りでは %.1f%%\n", ...
    yLim, GROOVE_RANGE, Y_PAD, nnz(inY), nnz(isOut & inY), 100*mean(isOut(inY)), 100*mean(isOut(inY & leftEighth)), 100*mean(isOut(inY & ~leftEighth)));
% 帯の外の点を、最も近い山の溝ごとに数える（溝の番号は、山の中心を並べた順。保存した結果の grooveNo と同じ並び）
[~, order] = sort(p.centers(:));
grooveOfPeak = p.grooveNo(order);
grooveNear = grooveOfPeak(iNear);
fprintf("帯の外の点の数（溝の番号ごと。範囲 %d〜%d 周目）\n", GROOVE_RANGE);
numOutPer = zeros(1, GROOVE_RANGE(2) - GROOVE_RANGE(1) + 1);
for g = GROOVE_RANGE(1):GROOVE_RANGE(2)
    numOutPer(g - GROOVE_RANGE(1) + 1) = nnz(isOut & grooveNear == g);
end
fprintf("  %s\n", join(compose("%d:%d", (GROOVE_RANGE(1):GROOVE_RANGE(2))', numOutPer'), " "));
inGr = grooveNear >= GROOVE_RANGE(1) & grooveNear <= GROOVE_RANGE(2);
fprintf("  範囲内の溝の点 %d 点のうち、帯の外 %d 点（%.2f%%）。外側の2周目まで（62・63 周目と 111・112 周目）の帯の外 %d 点\n", ...
    nnz(inGr), nnz(isOut & inGr), 100*mean(isOut(inGr)), sum(numOutPer(ismember(GROOVE_RANGE(1):GROOVE_RANGE(2), [62 63 111 112]))));

%% 図
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 5, Padding="compact", TileSpacing="compact");
axL = nexttile(tl, [1 4]);
hold(axL, "on");
plot(axL, pks(~isOut & inY,1), yCor(~isOut & inY), ".", Color=COLOR_POINT, MarkerSize=MARKER_SIZE);
plot(axL, pks(isOut & inY,1), yCor(isOut & inY), ".", Color=COLOR_OUT, MarkerSize=MARKER_SIZE);
% 凡例用（山の頭の点と同じ色・形の点。右の図の点は、左の図の凡例には使えないので、左の図に見えない点を置く）
hMarkLegend = gobjects(1, numel(MARK_GROOVES));
for k = 1:numel(MARK_GROOVES)
    hMarkLegend(k) = plot(axL, NaN, NaN, "o", Color=COLORS_MARK.("g" + MARK_GROOVES(k)), ...
        MarkerFaceColor=COLORS_MARK.("g" + MARK_GROOVES(k)), MarkerSize=MARK_SIZE);
end
hThLegend = plot(axL, NaN, NaN, "-", Color=COLOR_AUX, LineWidth=LINE_WIDTH_AUX);
% 凡例用（溝底点は MARKER_SIZE が小さく凡例で見えにくいので、大きい点を別に置く）
hInLegend = plot(axL, NaN, NaN, "o", Color=COLOR_POINT, MarkerFaceColor=COLOR_POINT, MarkerSize=LEGEND_POINT_SIZE);
hOutLegend = plot(axL, NaN, NaN, "o", Color=COLOR_OUT, MarkerFaceColor=COLOR_OUT, MarkerSize=LEGEND_POINT_SIZE);   % 右の図の山の高さのしきい値の線（凡例用）
hold(axL, "off");
axL.YDir = "reverse";   % 写真と同じく、y が大きい（外側）を下にする
xlim(axL, [1 n]);
ylim(axL, yLim);
grid(axL, "off");
axL.Toolbar.Visible = "off";
xlabel(axL, "$x$ [px]");
ylabel(axL, "$y$ after detrending [px]");
names = "groove " + MARK_GROOVES + " (" + abs(MARK_GROOVES - FIRST_GROOVE_NO) + " outer)";
isInnerM = MARK_GROOVES > FIRST_GROOVE_NO;
names(isInnerM) = "groove " + MARK_GROOVES(isInnerM) + " (" + (MARK_GROOVES(isInnerM) - FIRST_GROOVE_NO) + " inner)";
names(MARK_GROOVES == FIRST_GROOVE_NO) = "groove " + FIRST_GROOVE_NO + " (tracking)";
lgd = legend(axL, [hInLegend hOutLegend hThLegend hMarkLegend], ["inside band ($\pm$" + BAND_TOL + " px)", "outside band", "peak threshold", names], ...
    Location=LEGEND_LOCATION, NumColumns=2);
lgd.ItemHitFcn = @togglevisibility;
axR = nexttile(tl);
hold(axR, "on");
% 度数は線形の軸にする（進捗報告では直感的に分かることを優先する。帯の外の点は線形では見えにくくなる）。
% 帯の外の点を含む全体（赤）を先に描き、その上に帯の中の点だけ（帯の中の色）を重ねる。度数 0 のビンは軸の左端（0）にそろえる
yEdge = binCenters([1 1:end end]);
hTotal = patch(axR, [0, countsIn + countsOut, 0], yEdge, COLOR_OUT, EdgeColor=COLOR_OUT, LineWidth=HIST_LINE_WIDTH);
hInside = patch(axR, [0, countsIn, 0], yEdge, COLOR_POINT, EdgeColor=COLOR_POINT, LineWidth=HIST_LINE_WIDTH);
xline(axR, minPeakHeight, "-", Color=COLOR_AUX, LineWidth=LINE_WIDTH_AUX);
for k = 1:numel(MARK_GROOVES)   % 山の頭（その溝の山の中心に最も近い、隣の2つのビンまでで度数が最大のビン）に点を置く
    c = p.centers(p.grooveNo == MARK_GROOVES(k));
    [~, ib] = min(abs(binCenters - c));
    cand = max(1, ib-1) : min(numel(binCenters), ib+1);
    tot = countsIn(cand) + countsOut(cand);
    [topCount, jTop] = max(tot);
    col = COLORS_MARK.("g" + MARK_GROOVES(k));
    plot(axR, topCount, binCenters(cand(jTop)), "o", Color=col, MarkerFaceColor=col, MarkerSize=MARK_SIZE);
    fprintf("  溝 %d：山の中心 y=%.1f px、山の頭の度数 %d（帯の外 %d）\n", MARK_GROOVES(k), c, topCount, countsOut(cand(jTop)));
end
hold(axR, "off");
xlim(axR, [0 max(countsIn + countsOut) * 1.05]);   % 度数の最大に少し余白を付ける
axR.YDir = "reverse";
ylim(axR, yLim);
axR.YTickLabel = [];
grid(axR, "off");
axR.Toolbar.Visible = "off";
xlabel(axR, "Count");
axR.XMinorTick = "off";
name = "grooveHistogram_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO;
title(tl, ["Groove histogram (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ",", ...
    LABEL.hist + ", photo " + PHOTO + ")"], Interpreter="latex", FontSize=axL.FontSize*1.1);   % tiledlayout の文字は既定の解釈（setDefaultIntrpr）に従わないので、指定する
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n", name);


%% ローカル関数（wideImageWidthThreshRange.m から写した）
function mainRoot = findMainRoot(rootFolder)
% worktree には results/multiGroove/ が無い（data/・experiments/ もある保証が無い）ので、その上のメインのチェックアウトを返す
    mainRoot = rootFolder;
    if ~isfolder(fullfile(rootFolder, "results", "multiGroove"))
        cut = strfind(rootFolder, fullfile(".claude", "worktrees"));
        if ~isempty(cut)
            mainRoot = extractBefore(rootFolder, cut(1));
        end
    end
end

function g = toGray(img)
% グレースケールにする（広い範囲の画像はグレースケール）
    if ndims(img) == 3
        g = rgb2gray(img);
    else
        g = img;
    end
end

function [rangesAll, photo] = detectRanges(img, maskRows, numSegments, lMask, dThresh, widthThresh)
% evaluateWideImageGrooves.m の detectSegments と同じく10区間に分け、重心法で溝底の点を検出する。
% 溝底範囲の始め・終わりの行も返す。rangesAll の列は [写真の中の x, 始めの行, 終わりの行, 重心の y]。
% 溝底範囲（区間）の幅が widthThresh 以下のものだけが残る。photo は omitMask の後の写真
    width = size(img,2);
    divWidth = round(width / numSegments);
    xarray = [1:divWidth:width width+1]';
    segRows = cell(numSegments,1);
    segImgs = cell(1,numSegments);
    xOffset = 0;
    for jSegment = 1:numSegments
        seg = img(:, xarray(jSegment):xarray(jSegment+1)-1);
        band = seg(maskRows,:);
        [maskL, maskR] = maskColumns(band, lMask);
        if ~isequal(band(:,maskL:maskR), omitMask(band, lMask))
            error("wideImageAllPoints:maskMismatch", "omitMask と同じ列を落とせていません。");
        end
        segImg = ImageData(seg(:,maskL:maskR), [0;jSegment]);
        segImgs{jSegment} = segImg.img;

        dMap = DarknessMap(segImg);
        dMap = dMap.setDiffTF(dThresh);
        extractor = GrooveExtractor(dMap);
        cols = cell(segImg.width,1);
        for x = 1:segImg.width
            [firstIdx, lastIdx] = extractor.findThresholdIntervals(dMap, x);
            [extractor,~,~,numPeaks] = extractor.findGrooveBottomIntervals(dMap,x,firstIdx,lastIdx,widthThresh);
            centroidY = extractor.extractByCentroid(dMap,x);
            startRows = extractor.startIdxCells{1,x};
            endRows = extractor.endIdxCells{1,x};
            cols{x} = [x*ones(numPeaks,1) + xOffset, startRows(:,2), endRows(:,2), centroidY];
        end
        segRows{jSegment} = vertcat(cols{:});
        xOffset = xOffset + segImg.width;
    end
    rangesAll = vertcat(segRows{:});
    photo = [segImgs{:}];
end

function [maskL, maskR] = maskColumns(band, th)
% omitMask と同じ規則で、残す列の範囲を返す
    maskL = 1;
    maskR = size(band,2);
    while any(band(:,maskL) <= th)
        maskL = maskL + 1;
    end
    while any(band(:,maskR) <= th)
        maskR = maskR - 1;
    end
end
