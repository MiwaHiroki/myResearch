% wideImageGroovePaths.m
% 進捗報告用。issue #40 の素材 M6（ユーザーの直し、2026-12-13。12/08 の進捗報告の作り直し）。
% 暗度の図（darknessProfile_wideImg_..._img4_grooveNo47-127）の5本の溝（47・67・87・107・127周目）が、写真4の全体の
% どこにあるかを示すため、写真4を全体で表示し、5本の溝の経路（評価スクリプトが 2026-12-01 の実行フォルダの
% wideImageGrooves.mat に保存した yAbs）を、暗度の図の線と同じ色の線で重ねる。何周目かは凡例に書く。
% 写真は評価スクリプトと同じ処理で読み直し（omitMask の後の列）、縦横とも 1/DOWN に縮小して描く。
% 実行フォルダ・data/ は読むだけで、何も保存しない。グリッドは表示しない。ginput は使わない。
%
% 前提：Research.prj を開いていること。worktree で実行するときは、data/・results/ はメインのチェックアウトを読む。
% 2026/12/13作成（issue #40）
% 2026/12/15 ユーザーの決定で、補間した区間（found が false の列）を白の点線にした

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1201_wideImage_2";   % 暗度の図と同じ実行
PHOTO = 4;
GROOVES = [47 67 87 107 127];          % 暗度の図と同じ溝
FIRST_GROOVE_NO = 87;
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
DOWN = 4;
FIG_WIDTH = 9;
LINE_WIDTH = 1;
LINE_WIDTH_INTERP = 1.5;                % 補間した区間の点線の太さ [pt]（点線は細いと写真の上で見えないので、実線より太くする）
LEGEND_LOCATION = "northeast";
COLORS = struct("g47", [0 0.25 0.65], "g67", [0.4 0.6 0.95], "g87", [0 0.65 0], ...
    "g107", [0.9 0.5 0.7], "g127", [0.6 0 0.4]);   % 暗度の図（wideImageDarknessProfile.m）と同じ
OVERWRITE = true;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid","hist","histogram");
BOUND = "inclBound";

%% 読み込み
mainRoot = findMainRoot(rootFolder);
S = load(fullfile(mainRoot, "results", "multiGroove", RUN_NAME, "wideImageGrooves.mat"), "photosSaved");
p = S.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
photo = maskedPhoto(wideImg, p.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK);
if size(photo,2) ~= numel(p.xQuery)
    error("wideImageGroovePaths:columnMismatch", "写真の列の数が、評価の結果と違います。");
end

%% 図
small = blockMean(photo, DOWN);
xc = ((1:size(small,2)) - 0.5) * DOWN + 0.5;
yc = ((1:size(small,1)) - 0.5) * DOWN + 0.5;
w = size(photo,2);
h = size(photo,1);
fig = createFigure([0 0 FIG_WIDTH FIG_WIDTH * h / w * 1.05 + 3]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
imagesc(ax, [xc(1) xc(end)], [yc(1) yc(end)], small);
colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
axis(ax, "image");
ax.Toolbar.Visible = "off";
hold(ax, "on");
hL = gobjects(1, numel(GROOVES));
for iG = 1:numel(GROOVES)
    m = find(p.grooveNo == GROOVES(iG));
    % 溝底点がある列は実線、補間した列は点線で描く（2026-12-15、ユーザーの決定。溝47の x=1〜966 の補間した経路は溝から外れる）。
    % 点線は、補間した区間の両端の溝底点の列まで描き、実線とつなげる
    f = p.found(:,m);
    yFound = p.yAbs(:,m); yFound(~f) = NaN;
    isInterpSeg = ~f | [~f(2:end); false] | [false; ~f(1:end-1)];
    yInterp = p.yAbs(:,m); yInterp(~isInterpSeg) = NaN;
    col = COLORS.("g" + GROOVES(iG));
    hL(iG) = plot(ax, p.xQuery, yFound, "-", Color=col, LineWidth=LINE_WIDTH);
    plot(ax, p.xQuery, yInterp, ":", Color="white", LineWidth=LINE_WIDTH_INTERP);   % 溝の色の点線は写真の上で見えにくいので白にする（2026-12-15、ユーザーの指示）
    fprintf("溝 %d：y の平均 %.0f px、補間した列 %.1f%%\n", GROOVES(iG), mean(p.yAbs(:,m)), 100*mean(~f));
end
hInterpLegend = plot(ax, NaN, NaN, ":", Color="white", LineWidth=LINE_WIDTH_INTERP);   % 凡例用（補間した区間）
hold(ax, "off");
grid(ax, "off");
xlabel(ax, "$x$ [px]");
ylabel(ax, "$y$ [px]");
names = "groove " + GROOVES + " (" + abs(GROOVES - FIRST_GROOVE_NO) + " outer)";
isInner = GROOVES > FIRST_GROOVE_NO;
names(isInner) = "groove " + GROOVES(isInner) + " (" + (GROOVES(isInner) - FIRST_GROOVE_NO) + " inner)";
names(GROOVES == FIRST_GROOVE_NO) = "groove " + FIRST_GROOVE_NO + " (tracking)";
lgd = legend(ax, [hL hInterpLegend], [names, "interpolated"], Location=LEGEND_LOCATION, FontSize=ax.FontSize*0.9);
lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 暗い写真の上で文字が読めるように、凡例の背景を暗くする
% 図の幅が狭く、LaTeX の字は幅が広いので、3行に分ける
title(tl, ["Groove on image (" + LABEL.wideImg + ", " + LABEL.origD + ",", ...
    LABEL.(BOUND) + ", " + LABEL.centroid + ", " + LABEL.hist + ",", ...
    "photo " + PHOTO + ", grooves " + min(GROOVES) + "-" + max(GROOVES) + ")"], Interpreter="latex", FontSize=ax.FontSize*1.1);
fig.CreateFcn = "set(gcbo,'Visible','on')";
name = "grooveOnImage_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO + "_grooveNo" + min(GROOVES) + "-" + max(GROOVES);
saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n", name);


%% ローカル関数
function mainRoot = findMainRoot(rootFolder)
% worktree には results/multiGroove/ が無い（data/ もある保証が無い）ので、その上のメインのチェックアウトを返す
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

function photo = maskedPhoto(img, maskRows, numSegments, lMask)
% 評価スクリプトの detectSegments と同じく、10区間に分け、maskRows の行で決めた列だけを残して連結する
    width = size(img,2);
    divWidth = round(width / numSegments);
    xarray = [1:divWidth:width width+1]';
    segs = cell(1,numSegments);
    for j = 1:numSegments
        seg = img(:, xarray(j):xarray(j+1)-1);
        band = seg(maskRows,:);
        maskL = 1;
        maskR = size(band,2);
        while any(band(:,maskL) <= lMask)
            maskL = maskL + 1;
        end
        while any(band(:,maskR) <= lMask)
            maskR = maskR - 1;
        end
        if ~isequal(band(:,maskL:maskR), omitMask(band, lMask))
            error("wideImageGroovePaths:maskMismatch", "omitMask と同じ列を落とせていません。");
        end
        segs{j} = seg(:,maskL:maskR);
    end
    photo = [segs{:}];
end

function small = blockMean(img, n)
% 画像を n × n の画素ごとの平均で縮小する（端の余りは捨てる）
    h = floor(size(img,1) / n) * n;
    w = floor(size(img,2) / n) * n;
    b = reshape(double(img(1:h,1:w)), n, h/n, n, w/n);
    small = uint8(round(squeeze(mean(mean(b, 1), 3))));
end
