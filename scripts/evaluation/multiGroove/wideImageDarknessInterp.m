% wideImageDarknessInterp.m
% 12/08 の進捗報告（作り直し）の p38「溝底からの距離ごとの暗度」の図は、溝の経路 yAbs のすべての列で暗度を
% 平均しており、溝底点が無く補間した列（found が false の列）も平均に入っている。
% このスクリプトは、その影響を調べる。
%   1. 5本の溝それぞれで、補間した列の割合と、補間が続く最長の長さを数える。
%   2. 暗度の分布（溝底からの距離ごとの暗度の平均）を、すべての列・溝底点がある列・補間した列に分けて比べる。
%   3. 補間した列で、経路の y と実際の溝底（その列の暗度が最も大きい行、とその列の溝底点）が何 px ずれているかを調べる。
% 溝の経路と found は、evaluateWideImageGrooves.m が 2026-12-01 に保存した wideImageGrooves.mat から読む。
% 写真は wideImageDarknessProfile.m（作り直しのブランチ）と同じ処理で読み直す。
% data/・既存の実行フォルダは読むだけで、図は新しい実行フォルダに保存する。ginput は使わない。
%
% 前提：Research.prj を開いていること。worktree で実行するときは、data/・results/multiGroove/ はメインのチェックアウトを読む。
% 2026/12/15作成（12/08 のスライドの作り直し p38 の議論）
%
% 結果（2026-12-15 の実行、results/multiGroove/2026-1215_wideImageDarknessInterp/）
%   - 補間した列の割合は、溝47が 27.6 %（x=1〜966 が続けて補間）、67・127 が 10.9 %、107 が 1.5 %、87 が 0 % だった。
%   - 溝47の x=1〜966 では、経路がほぼ水平な線になり、上へ曲がる実際の溝から外れて溝と溝の間を通る。
%     87周目に合わせた帯（±3 px）と溝47の曲がり方が違うため、近くの溝底点が帯の範囲外になる。
%   - 補間した列で、経路から最も暗い行までのずれの中央値は、溝47で 4.6 px、溝127で 3.4 px だった。
%     溝67・107 の補間は 1 px 以内で、短い欠損をうまく補間できている。
%   - 上側 − 下側の暗度の差（溝底から 3〜8 px）は、すべての列で平均すると溝47で +0.084 だが、溝底点がある列だけでは +0.045 になる。
%     溝底点がある列だけでも、外側の溝は正、内側の溝は負で、87周目から離れるほど大きい傾向は残る
%     （47：+0.045、67：+0.019、87：−0.011、107：−0.051、127：−0.052）。
%   - ユーザーの決定（2026-12-15）：p38 の左の図は溝底点がある列だけで平均して作り直す。右の図は補間した区間を区別して描く。
%     本文は「→溝底点の検出に影響する？」に直す。

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1201_wideImage_2";   % 評価の実行フォルダ（k=5〜40、溝の番号 24〜160）
PHOTO = 4;
GROOVES = [47 67 87 107 127];          % p38 の図と同じ5本（87周目は自動追跡、ほかはヒストグラムの帯）
FIRST_GROOVE_NO = 87;
HALF_WINDOW = 14;                      % 溝底からの距離の範囲 ±HALF_WINDOW [px]（p38 の図と同じ）
PEAK_SEARCH = 6;                       % 実際の溝底を探す範囲 ±PEAK_SEARCH [px]（溝の間隔の約半分）
LONG_RUN = 50;                         % 長く続く補間として位置を表示する長さ [列]
CROP_GROOVE = 47;                      % 切り出しの図で示す溝（補間した列が最も多い）
CROP_HALF_WIDTH = 150;                 % 切り出しの幅の半分 [列]（最長の補間の終わりを中心にする）
CROP_HALF_HEIGHT = 30;                 % 切り出しの高さの半分 [px]
FLANK = [3 8];                      % 上側・下側を比べる範囲（溝底からの距離）[px]（p38 の図と同じ）
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;
BAND_TOL = 3;                          % 評価の帯の幅 ±BAND_TOL [px]（evaluateWideImageGrooves.m と同じ）
FIG_SIZE_PROFILE = [24 14];            % [cm]
FIG_SIZE_OFFSET = [24 9];              % [cm]
LINE_WIDTH = 1;
Y_LIM = [0 1];
COLORS = struct("all", [0 0 0], "found", [0 0.45 0.74], "interp", [0.85 0.33 0.1]);

% 保存用（実行する人が書き換える場所）
EXPERIMENT_NAME = "multiGroove";
date = "YYYY-MMDD";     % 実行した日（例 "2026-1215"）。書き換えないと resultDir がエラーで止める
LABEL = "wideImageDarknessInterp";
PURPOSE = "";     % 実行の目的（何を確かめるために、何と何を比べるか）。書かないと resultDir がエラーで止める

%% 読み込み
mainRoot = findMainRoot(rootFolder);
inFile = fullfile(mainRoot, "results", "multiGroove", RUN_NAME, "wideImageGrooves.mat");
S = load(inFile, "photosSaved");
p = S.photosSaved(PHOTO);
iFile = NUM_IMAGES + 1 - PHOTO;
imgName = "DSC1111-0000" + iFile + "-wide";
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", imgName + ".png")));
[rangesAll, photo] = detectRanges(wideImg, p.rowOffset + (0:BAND_HEIGHT-1), NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
if size(photo,2) ~= numel(p.xQuery)
    error("wideImageDarknessInterp:columnMismatch", "写真の列の数が、評価の結果と違います。");
end
D = 1 - double(photo) / 255;
[h, w] = size(D);
pkX = rangesAll(:,1);
pkY = rangesAll(:,4);

runCond = runConditions( ...
    Region=struct(imageSet="wide", photo=PHOTO, grooveNo=GROOVES), ...
    NumImages=NUM_IMAGES, NumSegments=NUM_SEGMENTS, LMask=L_MASK, ...
    Upsampling="origD", Methods="centroid", DThresh=D_THRESH, WidthThresh=WIDTH_THRESH, ...
    Selection="histogram", Histogram=struct(bandTol=BAND_TOL), ...
    Other=struct(halfWindow=HALF_WINDOW, peakSearch=PEAK_SEARCH));
outDir = resultDir(rootFolder, EXPERIMENT_NAME, date, runCond, Label=LABEL, Purpose=PURPOSE, ...
    ScriptName="wideImageDarknessInterp", Images=imgName, InputFiles=string(inFile), ...
    Note="12/08 のスライドの作り直し p38：補間した列の影響");

%% 溝ごとの集計
dy = -HALF_WINDOW:HALF_WINDOW;
numG = numel(GROOVES);
x = (1:w)';
profAll = zeros(numG, numel(dy));
profFound = zeros(numG, numel(dy));
profInterp = nan(numG, numel(dy));
fracInterp = zeros(numG,1);
longestRun = zeros(numG,1);
offsetPeak = cell(numG,2);   % {found の列, 補間した列}：暗度が最大の行 − 経路の y [px]
offsetPk = cell(numG,2);     % 同じく、最も近い溝底点 − 経路の y [px]（±PEAK_SEARCH に無ければ NaN）
pkByCol = accumarray(pkX, pkY, [w 1], @(v) {v}, {zeros(0,1)});
fprintf("写真%d：溝ごとの補間した列（found が false の列）\n", PHOTO);
for iG = 1:numG
    m = find(p.grooveNo == GROOVES(iG));
    yPath = p.yAbs(1:w, m);
    f = p.found(1:w, m);
    y0 = round(yPath);
    fracInterp(iG) = mean(~f);
    longestRun(iG) = maxRun(~f);
    for k = 1:numel(dy)
        profAll(iG,k) = meanAt(D, x, y0, dy(k), h);
        profFound(iG,k) = meanAt(D, x(f), y0(f), dy(k), h);
        if any(~f)
            profInterp(iG,k) = meanAt(D, x(~f), y0(~f), dy(k), h);
        end
    end
    % 実際の溝底：経路の y から ±PEAK_SEARCH の中で暗度が最大の行
    offs = -PEAK_SEARCH:PEAK_SEARCH;
    rows = min(max(y0 + offs, 1), h);
    vals = D(sub2ind([h w], rows, repmat(x, 1, numel(offs))));
    [~, iMax] = max(vals, [], 2);
    peakRow = rows(sub2ind(size(rows), x, iMax));
    dPeak = peakRow - yPath;
    % 最も近い溝底点
    dPk = nan(w,1);
    for c = 1:w
        d = pkByCol{c} - yPath(c);
        d = d(abs(d) <= PEAK_SEARCH);
        if ~isempty(d)
            [~, j] = min(abs(d));
            dPk(c) = d(j);
        end
    end
    dd = diff([false; ~f; false]);
    runStarts = find(dd == 1); runEnds = find(dd == -1) - 1;
    isLong = runEnds - runStarts + 1 >= LONG_RUN;
    offsetPeak(iG,:) = {dPeak(f), dPeak(~f)};
    offsetPk(iG,:) = {dPk(f), dPk(~f)};
    fprintf("  溝 %3d：補間した列 %4d / %d 列（%.1f %%）、補間が続く最長 %d 列\n", GROOVES(iG), nnz(~f), w, ...
        100*fracInterp(iG), longestRun(iG));
    if any(isLong)
        fprintf("        %d 列以上続く補間：%s\n", LONG_RUN, strjoin(compose("x=%d〜%d", runStarts(isLong), runEnds(isLong)), "、"));
    end
    fprintf("        溝底の暗度：すべて %.3f、溝底点がある列 %.3f、補間した列 %.3f\n", profAll(iG,dy==0), ...
        profFound(iG,dy==0), profInterp(iG,dy==0));
    fprintf("        暗度が最大の行のずれの中央値（絶対値）：溝底点がある列 %.1f px、補間した列 %.1f px\n", ...
        median(abs(dPeak(f))), median(abs(dPeak(~f))));
    fprintf("        補間した列で ±%d px に溝底点がある割合 %.1f %%（そのずれの絶対値の中央値 %.1f px、±%d px より遠い割合 %.1f %%）\n", ...
        PEAK_SEARCH, 100*mean(~isnan(dPk(~f))), median(abs(dPk(~f)), "omitnan"), BAND_TOL, ...
        100*mean(abs(dPk(~f)) > BAND_TOL, "omitnan"));
    fprintf("        すべての列と溝底点がある列の分布の差の最大 %.3f\n", max(abs(profAll(iG,:) - profFound(iG,:))));
    flankDiff = @(prof) mean(prof(dy <= -FLANK(1) & dy >= -FLANK(2))) - mean(prof(dy >= FLANK(1) & dy <= FLANK(2)));
    fprintf("        上側 − 下側（溝底から %d〜%d px の暗度の平均の差）：すべて %+.3f、溝底点がある列 %+.3f\n", FLANK, ...
        flankDiff(profAll(iG,:)), flankDiff(profFound(iG,:)));
end
T = table(GROOVES', fracInterp, longestRun, VariableNames=["grooveNo","fracInterp","longestRun"]);
writetable(T, outDir + "interpSummary_img" + PHOTO + ".csv");

%% 図1：暗度の分布（すべての列・溝底点がある列・補間した列）
LABEL_TITLE = "wide image, original, inclusive bounds, centroid, histogram, photo " + PHOTO;
fig = createFigure([0 0 FIG_SIZE_PROFILE]);
tl = tiledlayout(fig, 2, 3, Padding="compact", TileSpacing="compact");
for iG = 1:numG
    ax = nexttile(tl);
    hold(ax, "on");
    hA = plot(ax, dy, profAll(iG,:), "-", Color=COLORS.all, LineWidth=LINE_WIDTH*1.5);
    hF = plot(ax, dy, profFound(iG,:), "--", Color=COLORS.found, LineWidth=LINE_WIDTH);
    hI = plot(ax, dy, profInterp(iG,:), "-", Color=COLORS.interp, LineWidth=LINE_WIDTH);
    hT = yline(ax, D_THRESH, "-", LineWidth=0.5, Color="k");
    hold(ax, "off");
    xlim(ax, dy([1 end])); ylim(ax, Y_LIM);
    xlabel(ax, "$y$ relative to groove bottom [px]");
    ylabel(ax, "Darkness $D$");
    title(ax, sprintf("groove %d (%s, interpolated %.0f\\%%)", GROOVES(iG), grooveRole(GROOVES(iG), FIRST_GROOVE_NO), ...
        100*fracInterp(iG)), Interpreter="latex");
end
lgd = legend(ax, [hA hF hI hT], ["all columns", "columns with groove-bottom points", ...
    "interpolated columns", "$D_\mathrm{th}$"], Location="south");
lgd.ItemHitFcn = @togglevisibility;
axB = nexttile(tl);
bar(axB, categorical(string(GROOVES), string(GROOVES)), 100*fracInterp, FaceColor=COLORS.interp);   % 溝の番号の順に並べる
xlabel(axB, "Groove number"); ylabel(axB, "Interpolated columns [\%]");
title(axB, "Ratio of interpolated columns", Interpreter="latex");
name = "darknessProfile_allVsFoundVsInterp_wideImg_origD_inclBound_centroid_hist_img" + PHOTO + ...
    "_grooveNo" + min(GROOVES) + "-" + max(GROOVES);
title(tl, ["Darkness profile: all vs found vs interpolated columns", "(" + LABEL_TITLE + ")"], Interpreter="latex");
saveFigure(fig, outDir, name);

%% 図2：補間した列で、経路の y と実際の溝底のずれ
fig2 = createFigure([0 0 FIG_SIZE_OFFSET]);
tl2 = tiledlayout(fig2, 1, 2, Padding="compact", TileSpacing="compact");
edges = (-PEAK_SEARCH:PEAK_SEARCH+1) - 0.5;
ax1 = nexttile(tl2); hold(ax1, "on");
ax2 = nexttile(tl2); hold(ax2, "on");
cmap = lines(numG);
for iG = 1:numG
    lbl = "groove " + GROOVES(iG);
    histogram(ax1, offsetPeak{iG,2}, edges, Normalization="probability", DisplayStyle="stairs", ...
        EdgeColor=cmap(iG,:), LineWidth=LINE_WIDTH, DisplayName=lbl);
    histogram(ax2, offsetPeak{iG,1}, edges, Normalization="probability", DisplayStyle="stairs", ...
        EdgeColor=cmap(iG,:), LineWidth=LINE_WIDTH, DisplayName=lbl);
end
for ax = [ax1 ax2]
    xline(ax, [-BAND_TOL BAND_TOL], ":", Color=[0.5 0.5 0.5], HandleVisibility="off");
    hold(ax, "off");
    xlim(ax, [-PEAK_SEARCH PEAK_SEARCH] + [-0.5 0.5]);
    xlabel(ax, "Row of maximum $D$ $-$ path $y$ [px]");
    ylabel(ax, "Ratio of columns");
end
title(ax1, "interpolated columns", Interpreter="latex");
title(ax2, "columns with groove-bottom points", Interpreter="latex");
legend(ax1, Location="northeast");
name2 = "offsetHist_foundVsInterp_wideImg_origD_inclBound_centroid_hist_img" + PHOTO + ...
    "_grooveNo" + min(GROOVES) + "-" + max(GROOVES);
title(tl2, ["Offset of darkest row from groove path", "(" + LABEL_TITLE + ")"], Interpreter="latex");
saveFigure(fig2, outDir, name2);

%% 図3：補間が最も長く続く所の切り出し（画像、溝底点、溝底点と経路）
m = find(p.grooveNo == CROP_GROOVE);
f = p.found(1:w, m);
dd = diff([false; ~f; false]);
runStarts = find(dd == 1); runLens = find(dd == -1) - runStarts;
[~, iLong] = max(runLens);
xc = runStarts(iLong) + runLens(iLong);   % 補間が終わり、溝底点がある列に戻る所を中心にする
cols = max(1, xc - CROP_HALF_WIDTH):min(w, xc + CROP_HALF_WIDTH);
yc = round(median(p.yAbs(cols, m)));
rows = max(1, yc - CROP_HALF_HEIGHT):min(h, yc + CROP_HALF_HEIGHT);
inCrop = pkX >= cols(1) & pkX <= cols(end) & pkY >= rows(1) & pkY <= rows(end);
fig3 = createFigure([0 0 FIG_SIZE_OFFSET(1) 16]);
tl3 = tiledlayout(fig3, 3, 1, Padding="compact", TileSpacing="compact");
for k = 1:3
    ax = nexttile(tl3);
    image(ax, cols([1 end]), rows([1 end]), photo(rows, cols)); colormap(ax, gray(256)); clim(ax, [0 255]);
    axis(ax, "image"); hold(ax, "on");
    if k >= 2
        plot(ax, pkX(inCrop), pkY(inCrop), ".", Color=[1 0.85 0], MarkerSize=4, DisplayName="groove-bottom points");
    end
    if k == 3
        yF = p.yAbs(cols, m); yI = yF;
        yF(~f(cols)) = NaN; yI(f(cols)) = NaN;
        plot(ax, cols, yF, "-", Color=COLORS.found, LineWidth=LINE_WIDTH, DisplayName="path (found)");
        plot(ax, cols, yI, "-", Color=COLORS.interp, LineWidth=LINE_WIDTH, DisplayName="path (interpolated)");
        legend(ax, Location="northeast");
    end
    hold(ax, "off");
    xlabel(ax, "$x$ [px]"); ylabel(ax, "$y$ [px]");
end
name3 = "grooveOnImage_wideImg_origD_inclBound_centroid_hist_img" + PHOTO + "_grooveNo" + CROP_GROOVE + ...
    "_x" + cols(1) + "-" + cols(end);
title(tl3, ["Groove on image (" + LABEL_TITLE + ", groove " + CROP_GROOVE + ",", ...
    "$x$ = " + cols(1) + "-" + cols(end) + ")"], Interpreter="latex");
saveFigure(fig3, outDir, name3);
fprintf("保存：%s\n", outDir);


%% ローカル関数
function s = grooveRole(g, g0)
% 凡例・タイトル用：87周目からの向きと本数
    if g == g0
        s = "tracking";
    elseif g < g0
        s = (g0 - g) + " outer";
    else
        s = (g - g0) + " inner";
    end
end

function n = maxRun(tf)
% tf が true の連続の最長の長さ
    d = diff([false; tf(:); false]);
    starts = find(d == 1);
    ends = find(d == -1);
    if isempty(starts)
        n = 0;
    else
        n = max(ends - starts);
    end
end

function mainRoot = findMainRoot(rootFolder)
% worktree には results/multiGroove/ が無いので、その上のメインのチェックアウトを返す（wideImageDarknessProfile.m と同じ）
    mainRoot = rootFolder;
    if ~isfolder(fullfile(rootFolder, "results", "multiGroove", "2026-1201_wideImage_2"))
        cut = strfind(rootFolder, fullfile(".claude", "worktrees"));
        if ~isempty(cut)
            mainRoot = extractBefore(rootFolder, cut(1));
        end
    end
end

function g = toGray(img)
% グレースケールにする
    if ndims(img) == 3
        g = rgb2gray(img);
    else
        g = img;
    end
end

function [rangesAll, photo] = detectRanges(img, maskRows, numSegments, lMask, dThresh, widthThresh)
% wideImageDarknessProfile.m と同じ（evaluateWideImageGrooves.m の detectSegments と同じく10区間に分け、重心法で溝底点を検出する）。
% rangesAll の列は [写真の中の x, 始めの行, 終わりの行, 重心の y]。photo は omitMask の後の写真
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
