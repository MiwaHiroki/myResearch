% wideImageBandOffset.m
% 進捗報告用。issue #40 の素材 M5。
% 広い範囲の画像（data/pictures/1111/wide/）の写真4で、87周目の多項式で傾きを補正した溝底点の y と、
% ヒストグラムの山の中心の差を、写真を横に8等分した区間ごと・溝ごとに比べた図を作る。
% 87周目と、87周目から離れた外側・内側の溝を並べ、写真の左端の区間で、離れた溝の差が帯の半分の幅
% （±3 px）を超えることを見る。experiment-1.md の「限界2」の原因（2026-12-01 の実行）と同じ調べ方である。
% 差：補正後の溝底点の y から、その溝の山の中心を引いた値。その溝の山の中心から、山の間隔の中央値の
% 半分（約 13.5 px）以内にある点の、区間ごとの中央値。
% 溝の山の中心・多項式（trend）は、評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m が
% 2026-12-01 の実行フォルダの wideImageGrooves.mat に保存した結果を読む。溝底点は保存されていないので、
% 評価スクリプトと同じ処理で求め直し、87周目を追跡した多項式と山の中心が、保存した結果と一致することを確かめる。
% ginput は使わない。評価スクリプトと、実行フォルダ・experiments/・data/ は読むだけで、何も保存しない。
% 要るローカル関数は、scripts/progress/wideImageWidthThreshRange.m（素材 M4）から写した。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。
%       worktree で実行するときは、data/・experiments/・results/ は worktree に無いので、
%       メインのチェックアウトを読む。
% 2026/12/11作成（issue #40）
% 2026/12/13 ユーザーの依頼（12/08 のスライドの作り直し）で、縦軸を上下逆にした（上がマイナス）。OVERWRITE=true で作り直した

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1201_wideImage_2";   % 読む評価の実行フォルダ（k=5〜40。溝の番号 24〜160 が保存されている）
PHOTO = 4;                             % 写真の番号（処理の順。ファイルは 9-PHOTO）
GROOVES = [62 67 87 107 112];          % 図にする溝の番号。87周目と、外側（62・67）、内側（107・112）の離れた溝
NUM_SECTIONS = 8;                      % 写真を横に等分する区間の数（experiment-1.md の調べと同じ）
BAND_TOL = 3;                          % 帯の半分の幅 [px]（評価スクリプトと同じ）
FIRST_GROOVE_NO = 87;
NUM_IMAGES = 8;
NUM_SEGMENTS = 10;
BAND_HEIGHT = 468;
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;

% 図
FIG_SIZE = [12 8];        % 図の大きさ [cm]（素材 M2 の波形と同じ）
LINE_WIDTH_DATA = 1;      % データの線の太さ [pt]
LINE_WIDTH_AUX = 0.5;     % 補助の線の太さ [pt]
MARKER_SIZE = 20;         % 区間ごとの点の大きさ（SizeData）
LEGEND_LOCATION = "southeast";   % 縦軸を上下逆にしたので、凡例の場所（5〜8 px）は下になる
Y_LIM = [-4 8];           % 縦軸の範囲 [px]（帯の ±3 px と、最大のずれ 4.5 px が入る。5〜8 px は凡例の場所）
% 色（docs/rules/figures.md の「白い背景に波形・暗度の分布を描く図」の表に、溝ごとの色は無いので、この issue の
% 素材で決める。87周目は自動追跡の色、外側は青系、内側は赤紫系。87周目から遠いほど濃い）
COLORS = struct("g62", [0 0.25 0.65], "g67", [0.4 0.6 0.95], "g87", [0 0.65 0], "g107", [0.9 0.5 0.7], "g112", [0.6 0 0.4]);
COLOR_AUX = [0.4 0.4 0.4];  % 帯の ±3 px の線
OVERWRITE = true;          % 同じ名前の図を上書きするか（この素材の図を作り直すときだけ true）

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid", ...
    "hist","histogram");
BOUND = "inclBound";

%% 評価の結果を読む
mainRoot = findMainRoot(rootFolder);
runDir = fullfile(mainRoot, "results", "multiGroove", RUN_NAME);
if ~isfile(fullfile(runDir, "wideImageGrooves.mat"))
    error("wideImageBandOffset:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
saved = S.photosSaved(PHOTO);
if ~all(ismember(GROOVES, saved.grooveNo))
    error("wideImageBandOffset:noGroove", "写真%d に、図にする溝がそろっていません。", PHOTO);
end
fprintf("評価の実行フォルダ：%s\n写真%d：帯の始まり %d 行目、溝 %d 本（溝の番号 %d〜%d）\n", ...
    runDir, PHOTO, saved.rowOffset, numel(saved.grooveNo), min(saved.grooveNo), max(saved.grooveNo));

%% 溝底点を求め直し、保存した多項式と山の中心と一致することを確かめる
iFile = NUM_IMAGES + 1 - PHOTO;
wideImg = toGray(imread(fullfile(mainRoot, "data", "pictures", "1111", "wide", "DSC1111-0000" + iFile + "-wide.png")));
bandRows = saved.rowOffset + (0:BAND_HEIGHT-1);
[ranges, photo] = detectRanges(wideImg, bandRows, NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
pks = ranges(:, [1 4]);   % [x 重心の y]
xQuery = saved.xQuery;
if size(photo,2) ~= numel(xQuery) || ~isequal(xQuery(:)', 1:numel(xQuery))
    error("wideImageBandOffset:columnMismatch", "求め直した列が、評価の結果の列と違います。");
end
yCor = pks(:,2) - polyval(saved.trend.p, pks(:,1), saved.trend.S, saved.trend.mu);
% 保存した多項式（trend）で傾きを補正した、求め直した溝底点のヒストグラムの山が、保存した山の中心と
% すべて一致することを確かめる（溝底点が評価のときと同じであることの確認）
[~, infoHist] = findGrooveCenters([pks(:,1), yCor], 1, BinWidth=1, MinPeakHeight=0.3*numel(xQuery));
centersNew = infoHist.peakCenters(:);
tf = ismember(round(saved.centers(:), 6), round(centersNew, 6));
if ~all(tf)
    error("wideImageBandOffset:centerMismatch", "求め直した山の中心が、保存した結果と一致しません。");
end
fprintf("求め直した溝底点 %d 点。保存した山の中心 %d 個が、求め直したヒストグラムの山と一致した\n", size(pks,1), numel(saved.centers));

%% 区間ごとの差
medianSpacing = saved.medianSpacing;
edgesSec = round(linspace(0, numel(xQuery), NUM_SECTIONS + 1));
xCenter = (edgesSec(1:end-1) + edgesSec(2:end)) / 2;
offsetMedian = NaN(numel(GROOVES), NUM_SECTIONS);
for iG = 1:numel(GROOVES)
    m = find(saved.grooveNo == GROOVES(iG));
    d = yCor - saved.centers(m);
    near = abs(d) <= medianSpacing / 2;
    for s = 1:NUM_SECTIONS
        inSec = pks(:,1) > edgesSec(s) & pks(:,1) <= edgesSec(s+1);
        offsetMedian(iG, s) = median(d(inSec & near));
    end
    fprintf("溝 %3d（87周目から %+3d 本）：%s\n", GROOVES(iG), GROOVES(iG) - FIRST_GROOVE_NO, ...
        mat2str(round(offsetMedian(iG,:), 1)));
end

%% 図
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, 1, Padding="compact");
ax = nexttile(tl);
hold(ax, "on");
hBand = plot(ax, xCenter([1 end]) + [-1 1] * diff(edgesSec(1:2)) / 2, BAND_TOL * [1 1], "-", ...
    Color=COLOR_AUX, LineWidth=LINE_WIDTH_AUX);
plot(ax, xCenter([1 end]) + [-1 1] * diff(edgesSec(1:2)) / 2, -BAND_TOL * [1 1], "-", ...
    Color=COLOR_AUX, LineWidth=LINE_WIDTH_AUX);
hLines = gobjects(1, numel(GROOVES));
for iG = 1:numel(GROOVES)
    c = COLORS.("g" + GROOVES(iG));
    hLines(iG) = plot(ax, xCenter, offsetMedian(iG,:), "-o", Color=c, LineWidth=LINE_WIDTH_DATA, ...
        MarkerFaceColor=c, MarkerSize=sqrt(MARKER_SIZE));
end
hold(ax, "off");
ax.Toolbar.Visible = "off";
ylim(ax, Y_LIM);
ax.YDir = "reverse";   % 上がマイナス（素材 M8 の溝底点の図の縦軸の向きにそろえる。2026-12-13、ユーザーの依頼）
xlim(ax, [0 numel(xQuery)]);
xlabel(ax, "$x$ [px]");
ylabel(ax, "Offset from peak center [px]");
names = "groove " + GROOVES + " (" + abs(GROOVES - FIRST_GROOVE_NO) + " outer)";
names(GROOVES > FIRST_GROOVE_NO) = "groove " + GROOVES(GROOVES > FIRST_GROOVE_NO) + " (" + ...
    (GROOVES(GROOVES > FIRST_GROOVE_NO) - FIRST_GROOVE_NO) + " inner)";
names(GROOVES == FIRST_GROOVE_NO) = "groove " + FIRST_GROOVE_NO + " (tracking)";
lgd = legend(ax, [hLines hBand], [names, "band limit $\pm$" + BAND_TOL + " px"], Location=LEGEND_LOCATION, NumColumns=2);
lgd.ItemHitFcn = @togglevisibility;

name = "peakOffset_wideImg_origD_" + BOUND + "_centroid_hist_img" + PHOTO + "_grooveNo" + min(GROOVES) + "-" + max(GROOVES);
title(tl, ["Peak offset (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ",", ...
    LABEL.centroid + ", " + LABEL.hist + ", photo " + PHOTO + ", grooves " + min(GROOVES) + "-" + max(GROOVES) + ")"], ...
    Interpreter="latex", FontSize=ax.FontSize*1.1);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n図の出力先：%s\n", name, saveDir);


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
