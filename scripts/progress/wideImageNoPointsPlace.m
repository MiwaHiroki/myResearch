% wideImageNoPointsPlace.m
% 進捗報告用。issue #40 の素材 M7（ユーザーの直し、2026-12-13。12/08 の進捗報告の作り直し）。
% 写真4・区間3の、98・99周目の所の拡大（x=930〜1080、溝 96〜101 周目）を、次の3枚の図にする。
%   (1) 写真だけ（image_...）
%   (2) すべての溝底点だけを重ねた図（pointCloud_...。取り出した点・補間した点は描かない）
%   (3) すべての溝底点と、取り出した点（ヒストグラム）・補間した点を重ねた図（grooveOnImage_...）
% 3枚の軸の大きさと位置を cm で決め、タイトルも同じ行数（5行。どの行も軸の幅に収まる長さ）にして、
% 書き出した画像（exportgraphics が見えている物の範囲に切り詰める）の大きさもそろえる。
% 3枚の軸の大きさと位置を cm で決めて、スライドで画像の見た目の大きさがそろうようにする（タイトルや凡例の長さで
% 軸の大きさが変わらない）。(1)(3) は wideImageViewDifference.m の M7 と同じ名前の図なので上書きする。
% 取り出した点・補間した点は、2026-12-02 の実行フォルダ（k=15。31周分）の wideImageGrooves.mat の yAbs・found を読む。
% 溝底点と写真は、評価スクリプトと同じ処理で求め直し、保存した選んだ点が、求め直した溝底点の中にあることを確かめる。
% 実行フォルダ・data/ は読むだけで、何も保存しない。グリッドは表示しない。ginput は使わない。
%
% 前提：Research.prj を開いていること。worktree で実行するときは、data/・results/ はメインのチェックアウトを読む。
% 2026/12/13作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_K15 = "2026-1202_wideImage_2";
PHOTO = 4;
VIEW_GROOVES = [96 101];
VIEW_X = [930 1080];
SEGMENT = 3;
K_VIEW = 15;
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;
MARGIN_TOP = 30;
MARGIN_BOTTOM = 12;
MARKER_SIZE = 8;
LEGEND_LOCATION = "northeast";
% 図の大きさと軸の位置 [cm]（3枚で同じ）
FIG_WIDTH = 9;
AX_LEFT = 1.5;
AX_WIDTH = 7.2;
AX_BOTTOM = 1.3;
TOP_SPACE = 2.4;           % 軸の上のタイトルの分（4行まで）
COLOR_ALL = "cyan";
COLOR_HIST = [1 0.5 0];
COLOR_INTERP = "white";
OVERWRITE = true;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid","hist","histogram");
BOUND = "inclBound";

%% 読み込み
mainRoot = findMainRoot(rootFolder);
S15 = load(fullfile(mainRoot, "results", "multiGroove", RUN_K15, "wideImageGrooves.mat"), "photosSaved");
p15 = S15.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
[ranges, photo] = detectRanges(wideImg, p15.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
pks = ranges(:, [1 4]);
xQuery = p15.xQuery;
if size(photo,2) ~= numel(xQuery) || ~isequal(xQuery(:)', 1:numel(xQuery))
    error("wideImageNoPointsPlace:columnMismatch", "求め直した列が、評価の結果の列と違います。");
end
for m = 1:numel(p15.grooveNo)
    f = p15.found(:,m);
    if ~all(ismember([xQuery(f), p15.yAbs(f,m)], pks, "rows"))
        error("wideImageNoPointsPlace:pointsMismatch", "選んだ点が、求め直した溝底点と一致しません。");
    end
end
edgesSeg = [0; cumsum(p15.counts(:))];
xr = VIEW_X(1):VIEW_X(2);
if xr(1) <= edgesSeg(SEGMENT) || xr(end) > edgesSeg(SEGMENT+1)
    error("wideImageNoPointsPlace:segment", "切り出しの列が、区間%d に入っていません。", SEGMENT);
end
selV = find(p15.grooveNo >= VIEW_GROOVES(1) & p15.grooveNo <= VIEW_GROOVES(2));
yV = p15.yAbs(xr, selV);
yr = [max(1, floor(min(yV(:))) - MARGIN_TOP), min(size(photo,1), ceil(max(yV(:))) + MARGIN_BOTTOM)];
axHeight = AX_WIDTH * (diff(yr) + 1) / numel(xr);
figSize = [FIG_WIDTH, AX_BOTTOM + axHeight + TOP_SPACE];
axPos = [AX_LEFT AX_BOTTOM AX_WIDTH axHeight];
fprintf("切り出し：x=%d〜%d、y=%d〜%d。図 %.2f × %.2f cm、軸 %.2f × %.2f cm\n", xr(1), xr(end), yr, figSize, AX_WIDTH, axHeight);
partName = "_seg" + SEGMENT + "_grooveNo" + VIEW_GROOVES(1) + "-" + VIEW_GROOVES(2);
partTitle = ["photo " + PHOTO + ", segment " + SEGMENT + ",", "grooves " + VIEW_GROOVES(1) + "-" + VIEW_GROOVES(2) + ")"];
inCrop = pks(:,1) >= xr(1) & pks(:,1) <= xr(end) & pks(:,2) >= yr(1) & pks(:,2) <= yr(2);
x = repmat(xr(:), 1, numel(selV));
yy = p15.yAbs(xr, selV);
f = p15.found(xr, selV);
fprintf("すべての溝底点 %d 点、取り出した点 %d 点、補間した点 %d 点\n", nnz(inCrop), nnz(f), nnz(~f));

%% 図（3枚）
for kind = ["image" "pointCloud" "grooveOnImage"]
    fig = createFigure([0 0 figSize]);
    fig.Visible = "off";
    ax = axes(fig, Units="centimeters", InnerPosition=axPos);
    imagesc(ax, [xr(1) xr(end)], yr, photo(yr(1):yr(2), xr));
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
    axis(ax, "image");
    ax.InnerPosition = axPos;
    ax.Toolbar.Visible = "off";
    grid(ax, "off");
    hold(ax, "on");
    switch kind
        case "image"
            name = "image_wideImg_img" + PHOTO + partName;
            ttl = ["Image", "(" + LABEL.wideImg + ",", "photo " + PHOTO + ",", "segment " + SEGMENT + ",", partTitle(2)];
        case "pointCloud"
            hAll = scatter(ax, pks(inCrop,1), pks(inCrop,2), MARKER_SIZE, COLOR_ALL, "filled");
            name = "pointCloud_wideImg_origD_" + BOUND + "_centroid_img" + PHOTO + partName;
            ttl = ["Groove-bottom points", "(" + LABEL.wideImg + ", " + LABEL.origD + ",", LABEL.(BOUND) + ", " + LABEL.centroid + ",", partTitle];
            lgd = legend(ax, hAll, "all points", Location=LEGEND_LOCATION, FontSize=ax.FontSize*0.9);
        case "grooveOnImage"
            hAll = scatter(ax, pks(inCrop,1), pks(inCrop,2), MARKER_SIZE, COLOR_ALL, "filled");
            hHist = scatter(ax, x(f), yy(f), MARKER_SIZE, COLOR_HIST, "filled");
            hInterp = scatter(ax, x(~f), yy(~f), MARKER_SIZE, COLOR_INTERP, "filled");
            name = "grooveOnImage_wideImg_origD_" + BOUND + "_centroid_hist_" + (2*K_VIEW+1) + "cyc_img" + PHOTO + partName;
            ttl = ["Groove on image (" + LABEL.wideImg + ",", LABEL.origD + ", " + LABEL.(BOUND) + ",", LABEL.centroid + ", " + LABEL.hist + ", " + (2*K_VIEW+1) + " cycles,", partTitle];
            lgd = legend(ax, [hAll hHist hInterp], ["all points", LABEL.hist, "interpolated"], Location=LEGEND_LOCATION, ...
                NumColumns=2, FontSize=ax.FontSize*0.9);
    end
    hold(ax, "off");
    if kind ~= "image"
        lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 白い点が見えるように、凡例の背景を暗くする
        lgd.ItemHitFcn = @togglevisibility;
    end
    xlabel(ax, "$x$ [px]");
    ylabel(ax, "$y$ [px]");
    title(ax, ttl, FontSize=ax.FontSize*1.1);
    ax.InnerPosition = axPos;   % タイトル・凡例を付けても、軸の大きさと位置を変えない
    ax.InnerPosition = axPos;
    fig.CreateFcn = "set(gcbo,'Visible','on')";
    saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
    close(fig);
    fprintf("保存：%s\n", name);
end
fprintf("図の出力先：%s\n\n", saveDir);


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
            error("wideImageNoPointsPlace:maskMismatch", "omitMask と同じ列を落とせていません。");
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
