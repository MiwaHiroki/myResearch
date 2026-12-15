% wideImageCropFrames.m
% 進捗報告用。issue #40 の素材 M3。
% 広い範囲の画像（data/pictures/1111/wide/）の写真1枚を全体で表示し、従来使ってきた画像（上下に狭い範囲。
% ファイル名 -ori）の範囲と、31周分（87周目の外側・内側の15本ずつ。72〜102周目）の溝の範囲を、
% 2つの枠で重ねた図を results/figures/progress/multiGroove/ に保存する。
% 枠の位置は、評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m が実行フォルダの
% wideImageGrooves.mat に保存した結果から決める。
%   従来の画像の枠：帯の始まりの行（rowOffset）から、-ori の高さ（468 行）
%   31周分の枠：72〜102周目の溝の経路（yAbs。補間した点も含む）の、すべての列での最小値と最大値
% 写真の列は、評価スクリプトと同じく omitMask で左右の端を落とした後の列である。
% 写真は縦横とも 1/DOWN に縮小して描く（fig を小さくするため。色の変換はしない）。
% data/・experiments/ と、評価の実行フォルダは読むだけで、何も保存しない。ginput は使わない。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。
%       worktree で実行するときは、data/ と results/ は worktree に無いので、メインのチェックアウトを読む。
% 2026/12/11作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
PHOTO = 5;                             % 写真の番号（処理の順。ファイルは 9-PHOTO）
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;                     % -ori の高さ [px]
FIRST_GROOVE_NO = 87;
K_FRAME = 15;                          % 31周分の枠に使う k（87周目の外側・内側それぞれの本数）
L_MASK = 20;                           % omitMask のしきい値（評価スクリプトと同じ）
DOWN = 4;                              % 写真を縮小する倍率

% 図
FIG_WIDTH = 9;            % 図の幅 [cm]
LINE_WIDTH = 1;           % 枠の線の太さ [pt]（データの線と同じ。補助の線ではない）
LEGEND_LOCATION = "northeast";
% 色：枠は docs/rules/figures.md の色の表に無いので、この issue の素材で決める（progress-material.md に書く）
COLOR_CURRENT = "red";      % 従来の画像の枠
COLOR_31CYC = "yellow";     % 31周分の枠
OVERWRITE = false;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg", "wide image");

%% 評価の結果を読む
mainRoot = findMainRoot(rootFolder);
runDir = fullfile(mainRoot, "results", "multiGroove", RUN_NAME);
if ~isfile(fullfile(runDir, "wideImageGrooves.mat"))
    error("wideImageCropFrames:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
p = S.photosSaved(PHOTO);
sel = find(p.grooveNo >= FIRST_GROOVE_NO - K_FRAME & p.grooveNo <= FIRST_GROOVE_NO + K_FRAME);
if numel(sel) ~= 2*K_FRAME + 1
    error("wideImageCropFrames:noPeak", "写真%d に、溝 %d〜%d がそろっていません。", PHOTO, ...
        FIRST_GROOVE_NO - K_FRAME, FIRST_GROOVE_NO + K_FRAME);
end
yFrame31 = [min(p.yAbs(:,sel), [], "all"), max(p.yAbs(:,sel), [], "all")];
yFrameCurrent = [p.rowOffset, p.rowOffset + BAND_HEIGHT - 1];

%% 写真（omitMask の後の列）
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
photo = maskedPhoto(wideImg, p.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK);
if size(photo,2) ~= numel(p.xQuery)
    error("wideImageCropFrames:columnMismatch", "写真の列の数が、評価の結果と違います。");
end
fprintf("写真%d：%d 行 × %d 列。従来の画像の枠 y=%d〜%d、31周分の枠 y=%.1f〜%.1f（72〜102周目）\n", ...
    PHOTO, size(photo,1), size(photo,2), yFrameCurrent, yFrame31);

%% 図
small = blockMean(photo, DOWN);
xc = ((1:size(small,2)) - 0.5) * DOWN + 0.5;   % 縮小した画素の中心の x（元の画像の px）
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
hCur = drawFrame(ax, [1 w], yFrameCurrent, COLOR_CURRENT, LINE_WIDTH);
h31 = drawFrame(ax, [1 w], yFrame31, COLOR_31CYC, LINE_WIDTH);
hold(ax, "off");
xlabel(ax, "$x$ [px]");
ylabel(ax, "$y$ [px]");
title(tl, "Image (" + LABEL.wideImg + ", photo " + PHOTO + ", crop frames)", Interpreter="latex", FontSize=ax.FontSize*1.1);
lgd = legend(ax, [hCur h31], ["current image", "31 cycles (grooves " + (FIRST_GROOVE_NO - K_FRAME) + "-" + (FIRST_GROOVE_NO + K_FRAME) + ")"], ...
    Location=LEGEND_LOCATION, FontSize=ax.FontSize*0.9);
lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 暗い写真の上で文字が読めるように、凡例の背景を暗くする
fig.CreateFcn = "set(gcbo,'Visible','on')";
name = "image_wideImg_img" + PHOTO + "_cropFrame";
saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n図の出力先：%s\n", name, saveDir);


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
            error("wideImageCropFrames:maskMismatch", "omitMask と同じ列を落とせていません。");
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

function hLine = drawFrame(ax, xr, yr, color, lineWidth)
% 長方形の枠を、1本の折れ線で描く（凡例に使うため。丸や矢印ではなく、範囲を示す枠）
    hLine = plot(ax, [xr(1) xr(2) xr(2) xr(1) xr(1)], [yr(1) yr(1) yr(2) yr(2) yr(1)], "-", ...
        Color=color, LineWidth=lineWidth);
end
