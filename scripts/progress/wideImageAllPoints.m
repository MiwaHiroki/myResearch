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
GROOVE_RANGE = [72 102];               % 図に描く溝の番号の範囲（31周分とおおよそ同じ。2026-12-13 に、溝が多すぎるので絞った）
FIRST_GROOVE_NO = 87;                  % 87周目の溝の番号
Y_PAD = 20;                            % 縦軸の範囲を、範囲の端の山の中心から広げる幅 [px]

% 図
FIG_SIZE = [16 10];                    % [cm]
MARKER_SIZE = 2;                       % 点の大きさ（plot の MarkerSize [pt]。約70万点なので小さくする）
LINE_WIDTH_AUX = 0.5;                  % 補助の線（山の高さのしきい値）の太さ [pt]
LEGEND_LOCATION = "northeast";
% 色：白い背景では cyan が見えにくいので、cyan を暗くした青緑にした。帯の外の点は、同じ図の中で見分けやすい赤にした。
% 「白い背景の図」の色の表に、溝底点の色は無いので、この issue の素材で決める。
COLOR_POINT = [0 0.55 0.65];
COLOR_OUT = [0.85 0 0];
COLOR_AUX = [0.4 0.4 0.4];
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

[counts, edges] = histcounts(yCor, BinWidth=BIN_WIDTH);
binCenters = edges(1:end-1) + diff(edges)/2;
inRange = p.grooveNo >= GROOVE_RANGE(1) & p.grooveNo <= GROOVE_RANGE(2);
yLim = [min(p.centers(inRange)) - Y_PAD, max(p.centers(inRange)) + Y_PAD];
inY = yCor >= yLim(1) & yCor <= yLim(2);
fprintf("縦軸の範囲 %.0f〜%.0f px（溝 %d〜%d の山の中心から %d px 広げた）。この範囲の点 %d 点のうち、帯の外の点 %d 点（%.1f%%）、写真の左 1/8 では %.1f%%、残りでは %.1f%%\n", ...
    yLim, GROOVE_RANGE, Y_PAD, nnz(inY), nnz(isOut & inY), 100*mean(isOut(inY)), 100*mean(isOut(inY & leftEighth)), 100*mean(isOut(inY & ~leftEighth)));

%% 図
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 5, Padding="compact", TileSpacing="compact");
axL = nexttile(tl, [1 4]);
hold(axL, "on");
hIn = plot(axL, pks(~isOut & inY,1), yCor(~isOut & inY), ".", Color=COLOR_POINT, MarkerSize=MARKER_SIZE);
hOut = plot(axL, pks(isOut & inY,1), yCor(isOut & inY), ".", Color=COLOR_OUT, MarkerSize=MARKER_SIZE);
hold(axL, "off");
axL.YDir = "reverse";   % 写真と同じく、y が大きい（外側）を下にする
xlim(axL, [1 n]);
ylim(axL, yLim);
grid(axL, "off");
axL.Toolbar.Visible = "off";
xlabel(axL, "$x$ [px]");
ylabel(axL, "$y$ after detrending [px]");
lgd = legend(axL, [hIn hOut], ["inside band ($\pm$" + BAND_TOL + " px)", "outside band"], Location=LEGEND_LOCATION);
lgd.ItemHitFcn = @togglevisibility;
axR = nexttile(tl);
hold(axR, "on");
barh(axR, binCenters, counts, 1, FaceColor=COLOR_POINT, EdgeColor="none");
hTh = xline(axR, minPeakHeight, "-", Color=COLOR_AUX, LineWidth=LINE_WIDTH_AUX);
hold(axR, "off");
axR.YDir = "reverse";
ylim(axR, yLim);
axR.YTickLabel = [];
grid(axR, "off");
axR.Toolbar.Visible = "off";
xlabel(axR, "Count");
legend(axR, hTh, "peak threshold", Location="southeast");
name = "grooveHistogram_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO;
title(tl, ["Groove histogram (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ",", ...
    LABEL.hist + ", photo " + PHOTO + ")"], FontSize=axL.FontSize*1.1);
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
