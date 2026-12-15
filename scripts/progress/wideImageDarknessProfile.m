% wideImageDarknessProfile.m
% 進捗報告用。issue #40 の素材 M6（ユーザーの直し、2026-12-13）。
% 87周目から離れるほど、溝の上側と下側の明るさの差が大きくなることを、暗度 D（= 1 − 画素値/255。
% DarknessMap の dMat と同じ定義）を縦軸にして示す。写真4で、溝の経路（評価スクリプトが 2026-12-01 の実行フォルダの
% wideImageGrooves.mat に保存した yAbs）に沿って平均した暗度を、溝底からの距離ごとに、87周目と
% 外側・内側の溝で並べる。上側と下側の差も暗度で出す（溝底から 3〜8 px の平均の差。上側 − 下側）。
% 暗度の差は −(画素値の差)/255 なので、評価の grooveMetrics.csv の upperMinusLower（画素値の差）と照らして確かめる。
% 暗度の軸は [0 1] にし、しきい値 D_th の線を描く（2026-12-13）。
% 名前は darknessProfile（溝に沿って平均した暗度の分布。2026-12-13、ユーザーの決定。語彙表は後で広げる）。旧名 grooveDarknessProfile_... の図は消した。
% 前の図（画素値を縦軸にした brightnessProfile_...）は、ユーザーが使わないので消した。
% 写真は評価スクリプトと同じ処理で読み直す。グリッドは表示しない。ginput は使わない。
% 実行フォルダ・data/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること。worktree で実行するときは、data/・results/ はメインのチェックアウトを読む。
% 2026/12/13作成（issue #40）
% 2026/12/13（2回目）ユーザーの依頼（12/08 のスライドの作り直し）で、暗い・明るいが分かるようにカラーバー（範囲 [0 1]）を付けた。OVERWRITE=true で作り直した
% 2026/12/15 ユーザーの決定で、溝底点がある列（found）だけで平均するようにした。grooveMetrics.csv との照合は、すべての列で求めた差で行う

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1201_wideImage_2";   % k=5〜40 の実行（溝の番号 24〜160）
PHOTO = 4;
GROOVES = [47 67 87 107 127];          % 87周目と、外側（47・67）、内側（107・127）
FIRST_GROOVE_NO = 87;
HALF_WINDOW = 14;                      % 溝底からの距離の範囲 ±HALF_WINDOW [px]
FLANK = [3 8];                         % 上側・下側を比べる範囲（溝底からの距離）[px]
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;
FIG_SIZE = [12 8];                     % [cm]（素材 M2・M5 と同じ）
LINE_WIDTH = 1;
Y_LIM = [0 1];                         % 暗度は 0〜1 の値を取るので、軸は必ず [0 1]（2026-12-13、ユーザーの決定）
LINE_WIDTH_AUX = 0.5;                  % しきい値の線の太さ [pt]（scripts/slides/202609asj/darknessProfile.m と同じ黒の細い実線）
LEGEND_LOCATION = "south";             % 曲線は 0.45 以上なので、下の空いた所に置く（右上は曲線にかかる）
COLORS = struct("g47", [0 0.25 0.65], "g67", [0.4 0.6 0.95], "g87", [0 0.65 0], ...
    "g107", [0.9 0.5 0.7], "g127", [0.6 0 0.4]);   % 素材 M5 と同じ規則（87周目は緑、外側は青系、内側は赤紫系、遠いほど濃い）
OVERWRITE = true;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid","hist","histogram");
BOUND = "inclBound";

%% 読み込み
mainRoot = findMainRoot(rootFolder);
S = load(fullfile(mainRoot, "results", "multiGroove", RUN_NAME, "wideImageGrooves.mat"), "photosSaved");
metrics = readtable(fullfile(mainRoot, "results", "multiGroove", RUN_NAME, "grooveMetrics.csv"));
p = S.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
[~, photo] = detectRanges(wideImg, p.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
if size(photo,2) ~= numel(p.xQuery)
    error("wideImageDarknessProfile:columnMismatch", "写真の列の数が、評価の結果と違います。");
end
D = 1 - double(photo) / 255;
% DarknessMap の dMat と同じ定義かを、先頭の400列で確かめる
map = DarknessMap(ImageData(photo(:,1:400), [0;1]));
if max(abs(map.dMat - D(:,1:400)), [], "all") > 1e-12
    error("wideImageDarknessProfile:dMatMismatch", "暗度が DarknessMap の dMat と違います。");
end

%% 溝の経路に沿った暗度
halfSpacing = p.medianSpacing / 2;
dy = -HALF_WINDOW:HALF_WINDOW;
profile = zeros(numel(GROOVES), numel(dy));
x = (1:size(D,2))';
fprintf("溝底から %d〜%d px の暗度の平均の差（上側 − 下側）\n", FLANK);
for iG = 1:numel(GROOVES)
    m = find(p.grooveNo == GROOVES(iG));
    y0 = round(p.yAbs(:,m));
    % 溝底点がある列だけで平均する（2026-12-15、ユーザーの決定）。補間した列では経路が実際の溝から
    % 外れることがあり（溝47の x=1〜966）、すべての列で平均すると上側と下側の差が大きく見えるため
    f = p.found(1:size(D,2), m);
    for k = 1:numel(dy)
        profile(iG,k) = meanAt(D, x(f), y0(f), dy(k), size(D,1));
    end
    diffD = meanAt(D, x(f), y0(f), -FLANK(2):-FLANK(1), size(D,1)) - meanAt(D, x(f), y0(f), FLANK(1):FLANK(2), size(D,1));
    % grooveMetrics.csv（画素値の差）は、補間した列も含むすべての列で求めた値なので、すべての列の差と照合する
    diffAll = meanAt(D, x, y0, -FLANK(2):-FLANK(1), size(D,1)) - meanAt(D, x, y0, FLANK(1):FLANK(2), size(D,1));
    csv = metrics.upperMinusLower(metrics.photo == PHOTO & metrics.grooveNo == GROOVES(iG));
    if abs(diffAll + csv/255) > 1e-9
        error("wideImageDarknessProfile:csvMismatch", "溝 %d のすべての列の差が、grooveMetrics.csv（画素値の差）と合いません。", GROOVES(iG));
    end
    fprintf("  溝 %3d（87周目から %+3d 本）：補間した列 %.1f%%、暗度の差 %+.3f（溝底点がある列）、%+.3f（すべての列。grooveMetrics.csv と一致）\n", ...
        GROOVES(iG), GROOVES(iG) - FIRST_GROOVE_NO, 100*mean(~f), diffD, diffAll);
    fprintf("      上側の谷 %.3f、下側の谷 %.3f、溝底 %.3f、距離 11 px 以上の平均 %.3f\n", min(profile(iG,dy<0)), ...
        min(profile(iG,dy>0)), profile(iG,dy==0), mean(profile(iG,abs(dy)>=11)));
end
fprintf("8枚の写真の中央値（暗度の差。grooveMetrics.csv の −1/255 倍。補間した列を含む）\n");
for off = [-40 -20 0 20 40]
    v = -metrics.upperMinusLower(metrics.offset == off) / 255;
    fprintf("  ずれ %+3d：写真 %d 枚、中央値 %+.3f\n", off, numel(v), median(v));
end

%% 図
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
hold(ax, "on");
hLines = gobjects(1, numel(GROOVES));
for iG = 1:numel(GROOVES)
    hLines(iG) = plot(ax, dy, profile(iG,:), "-", Color=COLORS.("g" + GROOVES(iG)), LineWidth=LINE_WIDTH);
end
hThresh = yline(ax, D_THRESH, "-", LineWidth=LINE_WIDTH_AUX, Color="k");
hold(ax, "off");
grid(ax, "off");
ax.Toolbar.Visible = "off";
xlim(ax, dy([1 end]));
ylim(ax, Y_LIM);
xlabel(ax, "$y$ relative to groove bottom [px]");
ylabel(ax, "Darkness $D$ (mean over found columns)");
names = "groove " + GROOVES + " (" + abs(GROOVES - FIRST_GROOVE_NO) + " outer)";
isInner = GROOVES > FIRST_GROOVE_NO;
names(isInner) = "groove " + GROOVES(isInner) + " (" + (GROOVES(isInner) - FIRST_GROOVE_NO) + " inner)";
names(GROOVES == FIRST_GROOVE_NO) = "groove " + FIRST_GROOVE_NO + " (tracking)";
legend(ax, [hLines hThresh], [names, "$D_\mathrm{th}$"], Location=LEGEND_LOCATION, NumColumns=2);
% カラーバー：暗度の軸（ylim）と同じ範囲 [0 1] を出す（scripts/progress/wideBottomOutlier.m の darknessProfile と同じ作り方）
colormap(ax, flipud(gray)); clim(ax, Y_LIM);   % 暗いほど黒い。clim は [0 1] に固定する
c = colorbar(ax); c.Layout.Tile = "east";
c.Limits = Y_LIM;
c.Label.String = "Darkness $D$"; c.Label.Interpreter = "latex";
name = "darknessProfile_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO + "_grooveNo" + min(GROOVES) + "-" + max(GROOVES);
title(tl, ["Darkness profile (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ",", ...
    LABEL.centroid + ", " + LABEL.hist + ", photo " + PHOTO + ", grooves " + min(GROOVES) + "-" + max(GROOVES) + ")"], ...
    Interpreter="latex", FontSize=ax.FontSize*1.1);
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
            error("wideImageDarknessProfile:maskMismatch", "omitMask と同じ列を落とせていません。");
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

function v = meanAt(img, x, y0, offsets, h)
% 列 x の行 y0 + offsets の値の平均（画像の外の行は使わない）
    rowsAll = y0 + offsets;
    colsAll = repmat(x, 1, numel(offsets));
    inside = rowsAll >= 1 & rowsAll <= h;
    v = mean(double(img(sub2ind(size(img), rowsAll(inside), colsAll(inside)))));
end
