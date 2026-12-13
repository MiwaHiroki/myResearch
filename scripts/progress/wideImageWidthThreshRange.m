% wideImageWidthThreshRange.m
% 進捗報告用。issue #40 の素材 M4。
% 広い範囲の画像（data/pictures/1111/wide/）の写真5・区間3の11周分（82〜92周目）で、まばらに補間した点が
% 溝底範囲の幅の上限 4 px のためかを確かめるために、幅の上限 8 px と 4 px で、写真・溝底点・
% 溝底範囲の始めと終わり・取り出した点・補間した点を、同じ範囲の拡大で並べた図を作る。
% results/figures/progress/multiGroove/ に保存する。
% 幅の上限 4 px は評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m と同じ処理で、
% 溝底範囲（各列で溝底とみなした区間）の幅が 8 px 以下の区間をすべて求めてから、4 px 以下のものだけを使う。
% 幅の上限 8 px は、同じ処理で、8 px 以下の区間をすべて使い、87周目の追跡とヒストグラムによる溝の取り出しを
% やり直す。#30 と同じ条件である（experiment-1.md の「限界1」の原因の表）。
% 幅の上限 4 px の結果が、評価が実行フォルダの wideImageGrooves.mat に保存した溝の番号・点を採れた列・y と
% 完全に一致することを確かめる。
% 幅が 5〜8 px の区間（幅の上限 4 px では除かれる区間）は、ひし形の点で描き分ける（案。点の色は同じ）。
% 87周目の始点は、1104 のクリック位置（experiments/2026-1104/cycleResult_origD_hist5_2026-1104.mat）に
% 帯の始まりの行を足したもの（評価スクリプトと同じ）。ginput は使わない。
% 評価スクリプトと、実行フォルダ・experiments/・data/ は読むだけで、何も保存しない。
% 要るローカル関数は、評価スクリプトと scripts/progress/wideImageGroovesCrop.m の末尾から写した。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。
%       worktree で実行するときは、data/・experiments/・results/ は worktree に無いので、
%       メインのチェックアウトを読む。
% 2026/12/11作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
PHOTO = 5;                             % 写真の番号（処理の順。ファイルは 9-PHOTO）
SEGMENT = 3;                           % 区間の番号
K = 5;                                 % 87周目の外側・内側それぞれの本数（11周分）
FIRST_GROOVE_NO = 87;
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;                     % -ori の高さ [px]
% 拡大する場所：溝の番号の範囲と、写真の列 x の範囲。
% 1つ目は、幅の上限 4 px で補間した点が長く続く、90周目の場所（1141〜1159 列）。
% 2つ目は、幅の上限 8 px でも補間した点が残る、92・91周目の場所（802〜820 列、826〜828 列）。
CROPS = struct("grooves", {[90 91], [91 92]}, "xRange", {[1125 1185], [795 855]});

% 検出のパラメータ（評価スクリプトと同じ値）
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_VALUES = [8 4];                  % 比べる溝底範囲の幅の上限 [px]。左の図が最初の値
WIDTH_SCAN = max(WIDTH_VALUES);        % 区間を求めるときの幅の上限（これ以下の区間をすべて求める）
WIDTH_DEFAULT = 4;                     % 今の幅の上限（評価の結果と比べる値。これを超える区間をひし形で描く）
QUERY_STEP = 1;
PREV_RESULT_FILE = "cycleResult_origD_hist5_2026-1104.mat";
PREV_DATE = "2026-1104";
MG_ARGS = {"TrackTolerance",2, "FitLength",60, "SnapRadius",10, "InitLength",20, "MaxGapLength",40, ...
    "PolyDegree",9, "BinWidth",1, "MinPeakRatio",0.3, "BandTolerance",3};

% 図
FIG_WIDTH = 17;           % 図の幅 [cm]（2つの図を横に並べる）
MARGIN_TOP = 22;          % 切り出しの上の余白 [px]（凡例を選んだ点に重ねないために、写真の上に空けた）
MARGIN_BOTTOM = 10;       % 切り出しの下の余白 [px]
MARKER_SIZE = 14;         % 点の大きさ（SizeData。すべての種類で同じ）
LEGEND_LOCATION = "northeast";
% 色（docs/rules/figures.md「写真の上に溝底点を描く図」の表。補間した点は表に無いので、素材 M1 と同じ white）
COLOR_ALL = "cyan";
COLOR_START = "red";
COLOR_END = "yellow";
COLOR_HIST = [1 0.5 0];
COLOR_INTERP = "white";
OVERWRITE = false;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid", ...
    "hist","histogram");
BOUND = "inclBound";

%% 評価の結果を読む
mainRoot = findMainRoot(rootFolder);
runDir = fullfile(mainRoot, "results", "multiGroove", RUN_NAME);
if ~isfile(fullfile(runDir, "wideImageGrooves.mat"))
    error("wideImageWidthThreshRange:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
saved = S.photosSaved(PHOTO);
prev = loadCycleResult(fullfile(mainRoot, "experiments", PREV_DATE, PREV_RESULT_FILE));
seeds = trackingSeeds(prev.grooveSelection, NUM_SEGMENTS);
fprintf("評価の実行フォルダ：%s\n写真%d：帯の始まり %d 行目、溝 %d 本\n", runDir, PHOTO, saved.rowOffset, numel(saved.grooveNo));

%% 写真と、幅が WIDTH_SCAN 以下の区間をすべて求める
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
bandRows = saved.rowOffset + (0:BAND_HEIGHT-1);
[ranges, photo] = detectRanges(wideImg, bandRows, NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_SCAN);
% ranges の列：[x 始めの行 終わりの行 重心の y]（x は写真の中の列。omitMask の後）
xQuery = saved.xQuery;
if size(photo,2) ~= numel(xQuery) || ~isequal(xQuery(:)', 1:numel(xQuery))
    error("wideImageWidthThreshRange:columnMismatch", "求め直した列が、評価の結果の列と違います。");
end
width = ranges(:,3) - ranges(:,2);   % 溝底範囲の幅（最後の行 − 最初の行）

%% 幅の上限ごとに、87周目の追跡とヒストグラムによる取り出しをやり直す
res = struct("grooveNo",cell(1,numel(WIDTH_VALUES)), "yAbs",[], "found",[]);
for iW = 1:numel(WIDTH_VALUES)
    keep = width <= WIDTH_VALUES(iW);
    pks = ranges(keep, [1 4]);
    seed = [xQuery(1), seeds(PHOTO,2) + saved.rowOffset - 1];
    [~, info1] = extractMultiGroove(pks, seed, xQuery, 1, MG_ARGS{:});
    trend = info1.trend;
    pksCor = [pks(:,1), pks(:,2) - polyval(trend.p, pks(:,1), trend.S, trend.mu)];
    [~, infoHist] = findGrooveCenters(pksCor, 1, BinWidth=1, MinPeakHeight=info1.minPeakHeight);
    i0 = infoHist.firstIdx;
    numPeaks = numel(infoHist.peakCenters);
    selIdx = (numPeaks:-1:1)';                       % 外側（y の大きい側）から内側へ、すべての山
    grooveNo = FIRST_GROOVE_NO - (selIdx - i0);
    centers = infoHist.peakCenters(selIdx)';
    is87 = grooveNo == FIRST_GROOVE_NO;
    [bands, foundBands] = extractGrooveBands(pks, trend, centers(~is87), xQuery, Tolerance=3);
    yAbs = zeros(numel(xQuery), numel(selIdx));
    found = false(size(yAbs));
    yAbs(:,is87) = info1.yAbs;
    found(:,is87) = info1.found;
    others = find(~is87);
    for m = 1:numel(others)
        yAbs(:,others(m)) = bands{m}(:,2);
        found(:,others(m)) = foundBands(:,m);
    end
    res(iW).grooveNo = grooveNo;
    res(iW).yAbs = yAbs;
    res(iW).found = found;
    fprintf("幅の上限 %d px：区間 %d 個、山 %d 個\n", WIDTH_VALUES(iW), nnz(keep), numPeaks);
end

% 幅の上限 4 px の結果が、評価の結果と一致することを確かめる
iDefault = find(WIDTH_VALUES == WIDTH_DEFAULT);
r4 = res(iDefault);
if ~isequal(r4.grooveNo(:), saved.grooveNo(:)) || ~isequal(r4.found, saved.found) || ...
        max(abs(r4.yAbs - saved.yAbs), [], "all") > 1e-9
    error("wideImageWidthThreshRange:resultMismatch", "幅の上限 %d px の結果が、評価の結果と一致しません。", WIDTH_DEFAULT);
end
fprintf("幅の上限 %d px の溝の番号・点を採れた列・y は、評価の結果と一致した（点 %d 点）\n", WIDTH_DEFAULT, nnz(width <= WIDTH_DEFAULT));

%% 区間3の11周分の補間した点の数
edgesSeg = [0; cumsum(saved.counts(:))];
xrSeg = edgesSeg(SEGMENT)+1 : edgesSeg(SEGMENT+1);
rangeNos = FIRST_GROOVE_NO + [-K K];
for iW = 1:numel(WIDTH_VALUES)
    sel = find(res(iW).grooveNo >= rangeNos(1) & res(iW).grooveNo <= rangeNos(2));
    miss = sum(~res(iW).found(xrSeg, sel), 1);
    fprintf("幅の上限 %d px、区間%d・%d周分：補間した点 %d 点。溝の番号 %s ごとに %s\n", WIDTH_VALUES(iW), SEGMENT, ...
        2*K+1, nnz(~res(iW).found(xrSeg, sel)), mat2str(res(iW).grooveNo(sel)'), mat2str(miss));
end

%% 図
for iCrop = 1:numel(CROPS)
    g = CROPS(iCrop).grooves;
    xr = CROPS(iCrop).xRange(1) : CROPS(iCrop).xRange(2);
    selG = res(1).grooveNo >= g(1) & res(1).grooveNo <= g(2);
    if any(res(1).grooveNo(selG) == FIRST_GROOVE_NO)
        error("wideImageWidthThreshRange:trackGroove", "拡大する範囲に87周目（自動追跡した溝）が入っています。");
    end
    yAll = [res(1).yAbs(xr, selG); res(2).yAbs(xr, selG)];
    yr = [max(1, floor(min(yAll(:))) - MARGIN_TOP), min(size(photo,1), ceil(max(yAll(:))) + MARGIN_BOTTOM)];

    name = "grooveOnImage_wTh" + WIDTH_VALUES(1) + "VsWTh" + WIDTH_VALUES(2) + "_wideImg_origD_" + BOUND + ...
        "_centroid_hist_" + (2*K+1) + "cyc_img" + PHOTO + "_seg" + SEGMENT + "_grooveNo" + g(1) + "-" + g(2) + ...
        "_grooveBtmRange";
    titleLines = ["Groove on image: width threshold " + WIDTH_VALUES(1) + " px vs " + WIDTH_VALUES(2) + " px", ...
        "(" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ", " + LABEL.hist + ",", ...
        (2*K+1) + " cycles, photo " + PHOTO + ", segment " + SEGMENT + ", grooves " + g(1) + "-" + g(2) + ")"];
    fprintf("図：x=%d〜%d、y=%d〜%d、溝 %d〜%d\n", xr(1), xr(end), yr, g);

    fig = createFigure([0 0 FIG_WIDTH (FIG_WIDTH/2) * diff(yr) / numel(xr) * 1.0 + 4.5]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, numel(WIDTH_VALUES), Padding="compact", TileSpacing="compact");
    for iW = 1:numel(WIDTH_VALUES)
        ax = nexttile(tl);
        plotTile(ax, photo, xr, yr, ranges, width, WIDTH_VALUES(iW), WIDTH_DEFAULT, res(iW), selG, ...
            struct("markerSize",MARKER_SIZE, "legendLocation",LEGEND_LOCATION, "colorAll",COLOR_ALL, ...
            "colorStart",COLOR_START, "colorEnd",COLOR_END, "colorHist",COLOR_HIST, ...
            "colorInterp",COLOR_INTERP), LABEL);
        title(ax, "width threshold " + WIDTH_VALUES(iW) + " px");
    end
    title(tl, titleLines, Interpreter="latex", FontSize=ax.FontSize*1.1);
    fig.CreateFcn = "set(gcbo,'Visible','on')";
    saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
    close(fig);
    fprintf("保存：%s\n", name);
end
fprintf("\n図の出力先：%s\n", saveDir);


%% ローカル関数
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
            error("wideImageWidthThreshRange:maskMismatch", "omitMask と同じ列を落とせていません。");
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

function plotTile(ax, photo, xr, yr, ranges, width, widthLimit, widthDefault, r, selG, style, label)
% 写真の列 xr・行 yr の切り出しに、溝底点・溝底範囲の始めと終わり・取り出した点・補間した点を重ねる。
% 幅が widthLimit 以下の区間だけを描く。幅が widthDefault を超える区間は、ひし形で描き分ける。
% 切り出しには87周目（自動追跡した溝）が入らない前提で、取り出した点はすべてヒストグラムの色で描く
    imagesc(ax, [xr(1) xr(end)], yr, photo(yr(1):yr(2), xr));
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
    axis(ax, "image");
    ax.Toolbar.Visible = "off";
    hold(ax, "on");
    inCrop = ranges(:,1) >= xr(1) & ranges(:,1) <= xr(end) & ranges(:,4) >= yr(1) & ranges(:,4) <= yr(2) ...
        & width <= widthLimit;
    isWide = width > widthDefault;
    nrm = inCrop & ~isWide;
    wide = inCrop & isWide;
    sz = style.markerSize;
    hAll = scatter(ax, ranges(nrm,1), ranges(nrm,4), sz, style.colorAll, "filled", "o");
    hAllW = scatter(ax, ranges(wide,1), ranges(wide,4), sz, style.colorAll, "filled", "d");
    hStart = scatter(ax, ranges(nrm,1), ranges(nrm,2), sz, style.colorStart, "filled", "o");
    hStartW = scatter(ax, ranges(wide,1), ranges(wide,2), sz, style.colorStart, "filled", "d");
    hEnd = scatter(ax, ranges(nrm,1), ranges(nrm,3), sz, style.colorEnd, "filled", "o");
    hEndW = scatter(ax, ranges(wide,1), ranges(wide,3), sz, style.colorEnd, "filled", "d");
    sel = find(selG);
    x = repmat(xr(:), 1, numel(sel));
    y = r.yAbs(xr, sel);
    f = r.found(xr, sel);
    hHist = scatter(ax, x(f), y(f), sz, style.colorHist, "filled", "o");
    hInterp = scatter(ax, x(~f), y(~f), sz, style.colorInterp, "filled", "o");
    hold(ax, "off");
    xlabel(ax, "$x$ [px]");
    ylabel(ax, "$y$ [px]");
    handles = [hAll hStart hEnd];
    names = ["all points", "range start", "range end"];
    if any(wide)
        handles = [handles hAllW hStartW hEndW];
        names = [names, "all points (width " + (widthDefault+1) + "-" + widthLimit + " px)", ...
            "range start (width " + (widthDefault+1) + "-" + widthLimit + " px)", ...
            "range end (width " + (widthDefault+1) + "-" + widthLimit + " px)"];
    end
    handles = [handles hHist hInterp];
    names = [names, label.hist, "interpolated"];
    lgd = legend(ax, handles, names, Location=style.legendLocation, NumColumns=2, FontSize=ax.FontSize*0.8);
    lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 白い点が見えるように、凡例の背景を暗くする
    lgd.ItemHitFcn = @togglevisibility;
end
