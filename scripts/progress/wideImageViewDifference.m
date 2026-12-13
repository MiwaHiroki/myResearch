% wideImageViewDifference.m
% 進捗報告用。issue #40 の素材 M6・M7。
% 広い範囲の画像（data/pictures/1111/wide/）で見つかった、溝底点や波形を見るだけでは気づきにくい2つのことを
% 示す図を作り、results/figures/progress/multiGroove/ に保存する。
%   M6：87周目から離れるほど、溝の上側と下側の明るさの差が大きくなること。写真4で、溝の経路（溝底の y）に
%       沿って平均した画素値を、溝底からの距離ごとに、87周目と外側・内側の溝で並べる。
%       溝の経路は、評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m が 2026-12-01 の
%       実行フォルダの wideImageGrooves.mat に保存した yAbs（補間した点も含む）を使う。
%       experiment-1.md の「そのほかに見つかったこと」の写り方と同じ値（溝底から 3〜8 px の上側と下側の差）を、
%       評価の grooveMetrics.csv の写真4の値と照らして確かめる。
%   M7：隣り合う2本の溝で、同じ列の溝底点が無い所があること。写真4・区間3の、98・99周目の所の写真だけの図と、
%       すべての溝底点・取り出した点・補間した点を重ねた図。
%       取り出した点・補間した点は、2026-12-02 の実行フォルダ（k=15。31周分）の wideImageGrooves.mat の
%       溝の選択（yAbs・found）を読む。
% 溝底点と写真は、評価スクリプトと同じ処理で求め直す。M7 の溝底点は、保存した結果が求め直した溝底点の中に
% すべてあることを確かめる。ginput は使わない。
% 評価スクリプトと、実行フォルダ・data/ は読むだけで、何も保存しない。
% 要るローカル関数は、評価スクリプトと scripts/progress/wideImageWidthThreshRange.m（素材 M4）から写した。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_*>/ があること。
%       worktree で実行するときは、data/・results/ は worktree に無いので、メインのチェックアウトを読む。
% 2026/12/11作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_K40 = "2026-1201_wideImage_2";    % M6：k=5〜40 の実行（溝の番号 24〜160 が保存されている）
RUN_K15 = "2026-1202_wideImage_2";    % M7：k=5・10・15 の実行
PHOTO = 4;                             % 写真の番号（処理の順。ファイルは 9-PHOTO）
FIRST_GROOVE_NO = 87;
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;                      % 溝底範囲の幅の上限 [px]（評価スクリプトと同じ）
WIDTH_SCAN = 8;                        % M7 で、幅が 5〜8 px の区間があるかを数えるために求める幅の上限 [px]

% M6：明るさ
BRIGHT_GROOVES = [47 67 87 107 127];   % 図にする溝の番号。87周目と、外側（47・67）、内側（107・127）
HALF_WINDOW = 14;                      % 溝底からの距離の範囲 ±HALF_WINDOW [px]（山の間隔 27 px の半分より少し大きい）
BRIGHT_FLANK = [3 8];                  % 上側・下側の明るさを比べる範囲（溝底からの距離）[px]（評価スクリプトと同じ）
% M7：写真4・区間3の拡大
VIEW_GROOVES = [96 101];               % 溝の番号の範囲（98・99周目が真ん中に来る）
VIEW_X = [930 1080];                   % 写真の列 x の範囲（区間3の中）
SEGMENT = 3;
GAP_GROOVES = [98 99];                 % 同じ列で溝底点が無かった2本の溝
K_VIEW = 15;                           % 取り出した点を読む k（31周分）

% 図
FIG_WIDTH_PROFILE = [12 8];            % M6 の大きさ [cm]（素材 M2・M5 と同じ）
FIG_WIDTH_VIEW = 9;                    % M7 の幅 [cm]（素材 M1 と同じ）
LINE_WIDTH_DATA = 1;                   % データの線の太さ [pt]
LEGEND_LOCATION = "northeast";
MARGIN_TOP = 30;                       % M7 の切り出しの上の余白 [px]（凡例を溝底点に重ねないために空けた）
MARGIN_BOTTOM = 12;
MARKER_SIZE = 8;                       % M7 の点の大きさ（SizeData。すべての種類で同じ）
Y_LIM_PROFILE = [0 250];               % M6 の縦軸の範囲（画素値）
% 色。M6 の線の色は素材 M5 と同じ（87周目は自動追跡の色、外側は青系、内側は赤紫系。遠いほど濃い）
COLORS_PROFILE = struct("g47", [0 0.25 0.65], "g67", [0.4 0.6 0.95], "g87", [0 0.65 0], ...
    "g107", [0.9 0.5 0.7], "g127", [0.6 0 0.4]);
% M7（docs/rules/figures.md「写真の上に溝底点を描く図」の表。補間した点は素材 M1 と同じ white）
COLOR_ALL = "cyan";
COLOR_HIST = [1 0.5 0];
COLOR_INTERP = "white";
OVERWRITE = true;                      % 同じ名前の図を上書きするか（この素材の図を作り直すときだけ true）

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid", ...
    "hist","histogram");
BOUND = "inclBound";

%% 評価の結果と写真4を読む
mainRoot = findMainRoot(rootFolder);
S40 = load(fullfile(mainRoot, "results", "multiGroove", RUN_K40, "wideImageGrooves.mat"), "photosSaved");
S15 = load(fullfile(mainRoot, "results", "multiGroove", RUN_K15, "wideImageGrooves.mat"), "photosSaved");
metrics = readtable(fullfile(mainRoot, "results", "multiGroove", RUN_K40, "grooveMetrics.csv"));
p40 = S40.photosSaved(PHOTO);
p15 = S15.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
bandRows = p15.rowOffset + (0:BAND_HEIGHT-1);
[ranges, photo] = detectRanges(wideImg, bandRows, NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_SCAN);
% ranges の列：[x 始めの行 終わりの行 重心の y]。評価スクリプトの溝底点は、幅が WIDTH_THRESH 以下のもの
width = ranges(:,3) - ranges(:,2);
pks = ranges(width <= WIDTH_THRESH, [1 4]);
xQuery = p15.xQuery;
if size(photo,2) ~= numel(xQuery) || ~isequal(xQuery(:)', 1:numel(xQuery)) || ~isequal(p40.xQuery, xQuery)
    error("wideImageViewDifference:columnMismatch", "求め直した列が、評価の結果の列と違います。");
end
fprintf("写真%d：%d 行 × %d 列、溝底点 %d 点（幅 %d px 以下）\n", PHOTO, size(photo,1), size(photo,2), size(pks,1), WIDTH_THRESH);

%% M6：溝の経路に沿った画素値の平均
halfSpacing = p40.medianSpacing / 2;
fprintf("\n[M6] 溝底の上側と下側の差（溝底から %d〜%d px の画素値の平均の差。上側−下側）\n", BRIGHT_FLANK);
dy = -HALF_WINDOW:HALF_WINDOW;
profile = zeros(numel(BRIGHT_GROOVES), numel(dy));
for iG = 1:numel(BRIGHT_GROOVES)
    m = find(p40.grooveNo == BRIGHT_GROOVES(iG));
    if isempty(m)
        error("wideImageViewDifference:noGroove", "写真%d に、溝 %d がありません。", PHOTO, BRIGHT_GROOVES(iG));
    end
    yPath = p40.yAbs(:,m);
    y0 = round(yPath(:));
    for k = 1:numel(dy)
        profile(iG,k) = meanAt(photo, (1:size(photo,2))', y0, dy(k), size(photo,1));
    end
    [~, upperMinusLower] = grooveBrightness(photo, yPath, halfSpacing, BRIGHT_FLANK);
    csv = metrics.upperMinusLower(metrics.photo == PHOTO & metrics.grooveNo == BRIGHT_GROOVES(iG));
    if abs(upperMinusLower - csv) > 1e-9
        error("wideImageViewDifference:csvMismatch", "溝 %d の上側と下側の差が、grooveMetrics.csv と違います。", BRIGHT_GROOVES(iG));
    end
    fprintf("  溝 %3d（87周目から %+3d 本）：写真%d の差 %+.1f（grooveMetrics.csv と一致）\n", BRIGHT_GROOVES(iG), ...
        BRIGHT_GROOVES(iG) - FIRST_GROOVE_NO, PHOTO, upperMinusLower);
end
for iG = 1:numel(BRIGHT_GROOVES)
    isUp = dy < 0;
    isLow = dy > 0;
    isFar = abs(dy) >= 11;
    fprintf("  溝 %3d：上側（距離が負）の山 %.0f、下側の山 %.0f、溝底の値 %.0f、距離 11 px 以上の平均 %.0f\n", BRIGHT_GROOVES(iG), ...
        max(profile(iG,isUp)), max(profile(iG,isLow)), profile(iG, dy == 0), mean(profile(iG,isFar)));
end
fprintf("  8枚の写真での差（grooveMetrics.csv）\n");
for off = [-40 -20 0 20 40]
    v = metrics.upperMinusLower(metrics.offset == off);
    fprintf("    ずれ %+3d：写真 %d 枚、平均 %+.1f、中央値 %+.1f、最小 %+.1f、最大 %+.1f\n", off, numel(v), mean(v), median(v), min(v), max(v));
end

fig = createFigure([0 0 FIG_WIDTH_PROFILE]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
hold(ax, "on");
hLines = gobjects(1, numel(BRIGHT_GROOVES));
for iG = 1:numel(BRIGHT_GROOVES)
    hLines(iG) = plot(ax, dy, profile(iG,:), "-", Color=COLORS_PROFILE.("g" + BRIGHT_GROOVES(iG)), LineWidth=LINE_WIDTH_DATA);
end
hold(ax, "off");
ax.Toolbar.Visible = "off";
xlim(ax, dy([1 end]));
ylim(ax, Y_LIM_PROFILE);
xlabel(ax, "$y$ relative to groove bottom [px]");
ylabel(ax, "Pixel value (mean along groove)");
names = "groove " + BRIGHT_GROOVES + " (" + abs(BRIGHT_GROOVES - FIRST_GROOVE_NO) + " outer)";
isInner = BRIGHT_GROOVES > FIRST_GROOVE_NO;
names(isInner) = "groove " + BRIGHT_GROOVES(isInner) + " (" + (BRIGHT_GROOVES(isInner) - FIRST_GROOVE_NO) + " inner)";
names(BRIGHT_GROOVES == FIRST_GROOVE_NO) = "groove " + FIRST_GROOVE_NO + " (tracking)";
legend(ax, hLines, names, Location=LEGEND_LOCATION, NumColumns=2);
nameProfile = "brightnessProfile_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO + "_grooveNo" + ...
    min(BRIGHT_GROOVES) + "-" + max(BRIGHT_GROOVES);
title(tl, ["Brightness profile (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ",", ...
    LABEL.centroid + ", " + LABEL.hist + ", photo " + PHOTO + ", grooves " + min(BRIGHT_GROOVES) + "-" + max(BRIGHT_GROOVES) + ")"], ...
    Interpreter="latex", FontSize=ax.FontSize*1.1);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, nameProfile, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n", nameProfile);

%% M7：隣り合う2本の溝で、同じ列の溝底点が無い所
fprintf("\n[M7] 写真%d の溝 %d・%d\n", PHOTO, GAP_GROOVES);
mG = arrayfun(@(no) find(p15.grooveNo == no), GAP_GROOVES);
% 保存した選んだ点が、求め直した溝底点の中にあること、2つの実行で同じであること
for m = 1:numel(p15.grooveNo)
    f = p15.found(:,m);
    if ~all(ismember([xQuery(f), p15.yAbs(f,m)], pks, "rows"))
        error("wideImageViewDifference:pointsMismatch", "選んだ点が、求め直した溝底点と一致しません。");
    end
end
for no = VIEW_GROOVES(1):VIEW_GROOVES(2)
    a = p15.grooveNo == no;
    b = p40.grooveNo == no;
    if ~isequal(p15.found(:,a), p40.found(:,b)) || max(abs(p15.yAbs(:,a) - p40.yAbs(:,b))) > 1e-9
        error("wideImageViewDifference:runMismatch", "溝 %d の選んだ点が、2つの実行で違います。", no);
    end
end
fprintf("  保存した選んだ点（%d 本）は、求め直した溝底点の中にある。溝 %d〜%d の選んだ点は、2つの実行で同じ\n", ...
    numel(p15.grooveNo), VIEW_GROOVES);
missBoth = ~p15.found(:,mG(1)) & ~p15.found(:,mG(2));
fprintf("  溝 %d・%d：欠損 %d・%d 点、両方が欠損の列 %d 列（x=%d〜%d）\n", GAP_GROOVES, nnz(~p15.found(:,mG(1))), ...
    nnz(~p15.found(:,mG(2))), nnz(missBoth), find(missBoth, 1, "first"), find(missBoth, 1, "last"));
% 両方が欠損の列に、幅が 5〜8 px の区間があるか（溝の経路の ±3 px 以内に、重心がある区間）
colsBoth = find(missBoth);
for m = mG
    nWide = 0;
    nAny = 0;
    for x = colsBoth'
        inCol = ranges(:,1) == x & abs(ranges(:,4) - p15.yAbs(x,m)) <= 3;
        nAny = nAny + any(inCol & width <= WIDTH_THRESH);
        nWide = nWide + any(inCol & width > WIDTH_THRESH);
    end
    fprintf("  溝 %d：両方が欠損の %d 列のうち、経路の ±3 px 以内に、幅 %d px 以下の区間がある列 %d、幅 %d〜%d px の区間がある列 %d\n", ...
        p15.grooveNo(m), numel(colsBoth), WIDTH_THRESH, nAny, WIDTH_THRESH + 1, WIDTH_SCAN, nWide);
end

edgesSeg = [0; cumsum(p15.counts(:))];
xr = VIEW_X(1):VIEW_X(2);
if xr(1) <= edgesSeg(SEGMENT) || xr(end) > edgesSeg(SEGMENT+1)
    error("wideImageViewDifference:segment", "切り出しの列が、区間%d に入っていません。", SEGMENT);
end
selV = find(p15.grooveNo >= VIEW_GROOVES(1) & p15.grooveNo <= VIEW_GROOVES(2));
yV = p15.yAbs(xr, selV);
yr = [max(1, floor(min(yV(:))) - MARGIN_TOP), min(size(photo,1), ceil(max(yV(:))) + MARGIN_BOTTOM)];
fprintf("  切り出し：x=%d〜%d、y=%d〜%d\n", xr(1), xr(end), yr);
figH = FIG_WIDTH_VIEW * diff(yr) / numel(xr) * 1.05 + 3;
partName = "_seg" + SEGMENT + "_grooveNo" + VIEW_GROOVES(1) + "-" + VIEW_GROOVES(2);

% 写真だけの図
fig = createFigure([0 0 FIG_WIDTH_VIEW figH]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
imagesc(ax, [xr(1) xr(end)], yr, photo(yr(1):yr(2), xr));
colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
axis(ax, "image");
ax.Toolbar.Visible = "off";
xlabel(ax, "$x$ [px]");
ylabel(ax, "$y$ [px]");
nameImage = "image_wideImg_img" + PHOTO + partName;
title(tl, ["Image (" + LABEL.wideImg + ", photo " + PHOTO + ", segment " + SEGMENT + ",", ...
    "grooves " + VIEW_GROOVES(1) + "-" + VIEW_GROOVES(2) + ")"], Interpreter="latex", FontSize=ax.FontSize*1.1);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, nameImage, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n", nameImage);

% すべての溝底点・取り出した点・補間した点を重ねた図
fig = createFigure([0 0 FIG_WIDTH_VIEW figH]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
imagesc(ax, [xr(1) xr(end)], yr, photo(yr(1):yr(2), xr));
colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
axis(ax, "image");
ax.Toolbar.Visible = "off";
hold(ax, "on");
inCrop = pks(:,1) >= xr(1) & pks(:,1) <= xr(end) & pks(:,2) >= yr(1) & pks(:,2) <= yr(2);
hAll = scatter(ax, pks(inCrop,1), pks(inCrop,2), MARKER_SIZE, COLOR_ALL, "filled");
x = repmat(xr(:), 1, numel(selV));
y = p15.yAbs(xr, selV);
f = p15.found(xr, selV);
hHist = scatter(ax, x(f), y(f), MARKER_SIZE, COLOR_HIST, "filled");
hInterp = scatter(ax, x(~f), y(~f), MARKER_SIZE, COLOR_INTERP, "filled");
hold(ax, "off");
xlabel(ax, "$x$ [px]");
ylabel(ax, "$y$ [px]");
lgd = legend(ax, [hAll hHist hInterp], ["all points", LABEL.hist, "interpolated"], Location=LEGEND_LOCATION, ...
    NumColumns=2, FontSize=ax.FontSize*0.9);
lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 白い点が見えるように、凡例の背景を暗くする
lgd.ItemHitFcn = @togglevisibility;
nameGroove = "grooveOnImage_wideImg_origD_" + BOUND + "_centroid_hist_" + (2*K_VIEW+1) + "cyc_img" + PHOTO + partName;
title(tl, ["Groove on image (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ",", ...
    LABEL.centroid + ", " + LABEL.hist + ", " + (2*K_VIEW+1) + " cycles, photo " + PHOTO + ", segment " + SEGMENT + ",", ...
    "grooves " + VIEW_GROOVES(1) + "-" + VIEW_GROOVES(2) + ")"], Interpreter="latex", FontSize=ax.FontSize*1.1);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, nameGroove, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n\n図の出力先：%s\n", nameGroove, saveDir);


%% ローカル関数（評価スクリプトと wideImageWidthThreshRange.m から写した）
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
            error("wideImageViewDifference:maskMismatch", "omitMask と同じ列を落とせていません。");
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

function [meanGray, upperMinusLower] = grooveBrightness(img, yAbs, halfSpacing, flank)
% 溝の経路 yAbs（列ごとの溝底の y）のまわりの画素値の平均と、溝底の上側と下側の差を返す
% （評価スクリプトの grooveBrightness と同じ）
    [h, w] = size(img);
    x = (1:w)';
    y0 = round(yAbs(1:w));
    around = -floor(halfSpacing):floor(halfSpacing);
    upper = -flank(2):-flank(1);
    lower = flank(1):flank(2);
    meanGray = meanAt(img, x, y0, around, h);
    upperMinusLower = meanAt(img, x, y0, upper, h) - meanAt(img, x, y0, lower, h);
end

function v = meanAt(img, x, y0, offsets, h)
% 列 x の行 y0 + offsets の画素値の平均（画像の外の行は使わない）
    rowsAll = y0 + offsets;
    colsAll = repmat(x, 1, numel(offsets));
    inside = rowsAll >= 1 & rowsAll <= h;
    v = mean(double(img(sub2ind(size(img), rowsAll(inside), colsAll(inside)))));
end
