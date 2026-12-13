% wideImageGroovesCrop.m
% 進捗報告用。issue #40 の素材 M1。
% 広い範囲の画像（data/pictures/1111/wide/）の1枚の写真 PHOTO で、11・21・31周分（87周目の外側・内側の
% K 本ずつ）の溝の溝底点を、写真の1区間（SEGMENTS）だけに拡大して重ねた図を作り、
% results/figures/progress/multiGroove/ に保存する。区間ごとに、補間した点が少ない所（うまくいった所）と
% 多い所（うまくいかなかった所）を選ぶ。3つの周回数で同じ写真・同じ区間を使う。
% 評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m の図（写真の全幅、約4:1）は、
% スライドで欠損が見えないので、区間に拡大した。
% 溝の選択（yAbs・found・溝の番号）は、評価スクリプトが実行フォルダの wideImageGrooves.mat に保存した結果を
% 読む。写真と、すべての溝底点は保存されていないので、評価スクリプトと同じ処理で求め直し、
% 保存した結果の列数・選んだ点と一致することを確かめる。ginput は使わない。
% 評価スクリプトは変えていない。要るローカル関数は、その末尾から写した。
% experiments/・data/ と、評価の実行フォルダは読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
%       評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。worktree で実行するときは、
%       results/ は worktree ごとに別なので、実行フォルダのあるメインのチェックアウトを読む。
% 2026/12/08作成（issue #40）
% 2026/12/13 ユーザーの依頼（12/08 のスライドの作り直し）で、区間7の図の x の範囲を、区間の幅の2倍に広げた（X_SCALE）。
%            ほかの区間の図は変えず、9枚をすべて作り直した（OVERWRITE=true）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
PHOTO = 5;                             % 写真の番号（処理の順。ファイルは 9-PHOTO）
NUM_IMAGES = 8;                        % 写真の枚数
NUM_SEGMENTS = 10;                     % 写真1枚あたりの区間の数
SEGMENTS = [7 1 3];                    % 図にする区間。順に、補間が少ない所・左端で補間が多い所・まばらに補間が多い所
X_SCALE = [2 1 1];                     % 区間ごとの、表示する x の範囲の倍率（区間の幅に対する割合。区間の中心を保って広げる）。
                                       % 区間7は、スライドに余白ができたので2倍にした（2026-12-13、ユーザーの依頼）
SEGMENT_ROLE = ["good" "leftEdge" "sparse"];   % 区間の役割（素材ファイルの説明用。名前には使わない）
K_VALUES = [5 10 15];                  % 87周目の外側・内側それぞれの本数（11・21・31周分）
FIRST_GROOVE_NO = 87;                  % 1本目（自動追跡した溝）の溝の番号
TRACK_NO = FIRST_GROOVE_NO;            % 自動追跡で取り出した溝の番号（ほかはヒストグラム）
BAND_HEIGHT = 468;                     % -ori の高さ [px]（omitMask で落とす列を決める行の数。列数で確かめる）

% 検出のパラメータ（評価スクリプトと同じ値）
L_MASK = 20;
D_THRESH = 0.6;
WIDTH_THRESH = 4;
QUERY_STEP = 1;

% 図
FIG_WIDTH = 9;            % 図の幅 [cm]
MARGIN_TOP = 70;          % 切り出しの上の余白 [px]（凡例を選んだ点に重ねないために、写真の上に空けた。上の余白には、選んでいない溝のすべての溝底点が写る）
MARGIN_BOTTOM = 15;       % 切り出しの下の余白 [px]
MARKER_SIZE = 6;          % 点の大きさ（SizeData。すべての種類で同じ。#35 の切り出しの 18 は、60 px 幅の切り出しの値で、
                          % 400 px 幅の切り出しでは点が 9 px ほどになり、重なって溝が見えないので小さくした）
LEGEND_LOCATION = "northeast";   % 凡例の位置（docs/rules/figures.md「進捗報告用」）
% 色（docs/rules/figures.md「色」の写真の上の表。補間した点は表に無いので white とし、素材ファイルに書く）
COLOR_ALL = "cyan";           % すべての溝底点
COLOR_TRACK = "green";        % 自動追跡で取り出した点
COLOR_HIST = [1 0.5 0];       % ヒストグラムで取り出した点
COLOR_INTERP = "white";       % 補間した点
OVERWRITE = true;             % 同じ名前の図を上書きするか（作り直すときだけ true にする。この issue の素材 M1 の図だけを書く）

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);

% タイトル・凡例の表記（docs/rules/figures.md の語彙表の「表記」の列）
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds","centroid","centroid", ...
    "track","tracking","hist","histogram");
BOUND = "inclBound";

%% 評価の結果を読む
mainRoot = rootFolder;
if ~isfolder(fullfile(mainRoot, "results", "multiGroove", RUN_NAME))
    % worktree の results/ にはなく、メインのチェックアウト（.claude/worktrees/ の上）にある
    cut = strfind(rootFolder, fullfile(".claude", "worktrees"));
    if ~isempty(cut)
        mainRoot = extractBefore(rootFolder, cut(1));
    end
end
runDir = fullfile(mainRoot, "results", "multiGroove", RUN_NAME);
if ~isfile(fullfile(runDir, "wideImageGrooves.mat"))
    error("wideImageGroovesCrop:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
p = S.photosSaved(PHOTO);
metrics = readtable(fullfile(runDir, "grooveMetrics.csv"));
fprintf("評価の実行フォルダ：%s\n写真%d：帯の始まり %d 行目、溝 %d 本（溝の番号 %d〜%d）\n", ...
    runDir, PHOTO, p.rowOffset, numel(p.grooveNo), min(p.grooveNo), max(p.grooveNo));

%% 写真と、すべての溝底点を求め直す
iFile = NUM_IMAGES + 1 - PHOTO;   % 写真 i はファイル 9-i（grooveHist_Ncycle.m と同じ）
wideDir = fullfile(rootFolder, "data", "pictures", "1111", "wide");
wideImg = toGray(imread(fullfile(wideDir, "DSC1111-0000" + iFile + "-wide.png")));
bandRows = p.rowOffset + (0:BAND_HEIGHT-1);
[ptsArray, segImgs] = detectSegments(wideImg, bandRows, NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
[pks, xQuery, counts] = mergeSegmentPoints(ptsArray, QueryStep=QUERY_STEP);
photo = [segImgs{:}];   % 図に使う写真（omitMask の後の列）
if ~isequal(counts(:), p.counts(:)) || ~isequal(xQuery(:), p.xQuery(:)) || size(photo,2) ~= numel(xQuery) || ...
        ~isequal(xQuery(:)', 1:numel(xQuery))
    error("wideImageGroovesCrop:columnMismatch", "求め直した列が、評価の結果の列と違います。");
end
% 保存した結果で、点を採れた列の y が、求め直した溝底点にあること
nSel = numel(p.grooveNo);
numBad = 0;
for m = 1:nSel
    f = p.found(:,m);
    tf = ismember([xQuery(f), p.yAbs(f,m)], pks, "rows");
    numBad = numBad + nnz(~tf);
end
fprintf("求め直した溝底点 %d 点。選んだ点のうち、求め直した溝底点に無い点 %d 点\n", size(pks,1), numBad);
if numBad > 0
    error("wideImageGroovesCrop:pointsMismatch", "選んだ点が、求め直した溝底点と一致しません。");
end
% 欠損の数が、評価の表（grooveMetrics.csv）と一致すること
mm = metrics(metrics.photo == PHOTO, :);
[tf, loc] = ismember(p.grooveNo(:), mm.grooveNo);
if ~all(tf) || ~isequal(mm.missingCols(loc), sum(~p.found,1)')
    error("wideImageGroovesCrop:missingMismatch", "欠損の数が、grooveMetrics.csv と違います。");
end
fprintf("欠損の数は grooveMetrics.csv と一致した\n");

%% 図
edgesSeg = [0; cumsum(counts(:))];
for iSeg = 1:numel(SEGMENTS)
    seg = SEGMENTS(iSeg);
    xr = edgesSeg(seg)+1 : edgesSeg(seg+1);
    if X_SCALE(iSeg) ~= 1   % 区間の中心を保って、x の範囲を広げる（写真の端を超えない）
        half = round(numel(xr) * X_SCALE(iSeg) / 2);
        mid = round((xr(1) + xr(end)) / 2);
        xr = max(1, mid - half) : min(size(photo,2), mid + half - 1);
    end
    for k = K_VALUES
        numGrooves = 2*k + 1;
        rng = FIRST_GROOVE_NO + [-k k];
        sel = find(p.grooveNo >= rng(1) & p.grooveNo <= rng(2));
        if numel(sel) ~= numGrooves
            error("wideImageGroovesCrop:noPeak", "写真%d に、溝 %d〜%d がそろっていません。", PHOTO, rng);
        end
        ySel = p.yAbs(xr, sel);
        yTop = max(1, floor(min(ySel(:))) - MARGIN_TOP);
        yBottom = min(size(photo,1), ceil(max(ySel(:))) + MARGIN_BOTTOM);
        numInterp = nnz(~p.found(xr, sel));
        fprintf("区間%d・k=%d（%d周分）：x=%d〜%d、y=%d〜%d、補間した点 %d、最長の連続補間 %d\n", seg, k, numGrooves, ...
            xr(1), xr(end), yTop, yBottom, numInterp, longestRun(~p.found(xr, sel)));

        cyc = numGrooves + "cyc";
        name = "grooveOnImage_wideImg_origD_" + BOUND + "_centroid_hist_" + cyc + "_img" + PHOTO + ...
            "_seg" + seg + "_grooveNo" + rng(1) + "-" + rng(2);
        titleLines = ["Groove on image (" + LABEL.wideImg + ", " + LABEL.origD + ",", ...
            LABEL.(BOUND) + ", " + LABEL.centroid + ", " + LABEL.hist + ",", ...
            numGrooves + " cycles, photo " + PHOTO + ", segment " + seg + ",", ...
            "grooves " + rng(1) + "-" + rng(2) + ")"];
        fig = plotCrop(photo, xr, [yTop yBottom], pks, p, sel, TRACK_NO, ...
            struct("figWidth", FIG_WIDTH, "markerSize", MARKER_SIZE, "legendLocation", LEGEND_LOCATION, ...
            "colorAll", COLOR_ALL, "colorTrack", COLOR_TRACK, "colorHist", COLOR_HIST, "colorInterp", COLOR_INTERP), ...
            LABEL, titleLines);
        fig.CreateFcn = "set(gcbo,'Visible','on')";   % 見えない図のまま fig を保存すると、開いたときも見えない
        saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
        close(fig);
        fprintf("保存：%s\n", name);
    end
end
fprintf("\n図の出力先：%s\n", saveDir);


%% ローカル関数（scripts/evaluation/multiGroove/evaluateWideImageGrooves.m から写した。
%% 図の描き方（plotCrop）だけが違う）
function g = toGray(img)
% グレースケールにする（広い範囲の画像はグレースケール）
    if ndims(img) == 3
        g = rgb2gray(img);
    else
        g = img;
    end
end

function [ptsArray, segImgs] = detectSegments(img, maskRows, numSegments, lMask, dThresh, widthThresh)
% grooveHist_Ncycle.m と同じく10セグメントに分け、重心法で溝底の点を検出する。
% omitMask で落とす列は、maskRows の行だけで決める（広い範囲の画像では -ori と同じ帯の行）
    width = size(img,2);
    divWidth = round(width / numSegments);
    xarray = [1:divWidth:width width+1]';
    ptsArray(numSegments,1) = GroovePointCloud();
    segImgs = cell(1,numSegments);
    for jSegment = 1:numSegments
        seg = img(:, xarray(jSegment):xarray(jSegment+1)-1);
        band = seg(maskRows,:);
        [maskL, maskR] = maskColumns(band, lMask);
        if ~isequal(band(:,maskL:maskR), omitMask(band, lMask))
            error("wideImageGroovesCrop:maskMismatch", "omitMask と同じ列を落とせていません。");
        end
        segImg = ImageData(seg(:,maskL:maskR), [0;jSegment]);
        segImgs{jSegment} = segImg.img;

        dMap = DarknessMap(segImg);
        dMap = dMap.setDiffTF(dThresh);
        pts = GroovePointCloud(dMap);
        extractor = GrooveExtractor(dMap);
        for x = 1:segImg.width
            [firstIdx, lastIdx] = extractor.findThresholdIntervals(dMap, x);
            [extractor,~,~,numPeaks] = extractor.findGrooveBottomIntervals(dMap,x,firstIdx,lastIdx,widthThresh);
            centroidY = extractor.extractByCentroid(dMap,x);
            pts.peakCells{x} = [x*ones(numPeaks,1), centroidY];
        end
        ptsArray(jSegment) = pts;
    end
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

function n = longestRun(tf)
% 論理行列で、1本の溝（列）ごとに true が続く最も長い長さの最大
    n = 0;
    for m = 1:size(tf,2)
        d = diff([0; tf(:,m); 0]);
        starts = find(d == 1);
        ends = find(d == -1);
        if ~isempty(starts)
            n = max(n, max(ends - starts));
        end
    end
end

function fig = plotCrop(photo, xr, yr, pks, p, sel, trackNo, style, label, titleLines)
% 写真の列 xr・行 yr の切り出しに、すべての溝底点（水色）、選んだ点（自動追跡で取り出した溝は green、
% ヒストグラムの溝は orange）、補間した点（white）を重ねる（docs/groove-on-image.md）。点はすべて同じ大きさにする。
% 補間した点を最後に描き、点が無い列が見えるようにする
    crop = photo(yr(1):yr(2), xr);
    [h, w] = size(crop);
    fig = createFigure([0 0 style.figWidth style.figWidth * h / w * 1.05 + 4.5]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, 1, Padding="compact");
    ax = nexttile(tl);
    imagesc(ax, [xr(1) xr(end)], yr, crop);
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
    axis(ax, "image");
    ax.Toolbar.Visible = "off";
    hold(ax, "on");
    inCrop = pks(:,1) >= xr(1) & pks(:,1) <= xr(end) & pks(:,2) >= yr(1) & pks(:,2) <= yr(2);
    hAll = scatter(ax, pks(inCrop,1), pks(inCrop,2), style.markerSize, style.colorAll, "filled");
    x = repmat((xr(:)), 1, numel(sel));
    y = p.yAbs(xr, sel);
    f = p.found(xr, sel);
    isTrack = repmat(p.grooveNo(sel)' == trackNo, numel(xr), 1);
    hTrack = scatter(ax, x(f & isTrack), y(f & isTrack), style.markerSize, style.colorTrack, "filled");
    hHist = scatter(ax, x(f & ~isTrack), y(f & ~isTrack), style.markerSize, style.colorHist, "filled");
    hInterp = scatter(ax, x(~f), y(~f), style.markerSize, style.colorInterp, "filled");
    hold(ax, "off");
    xlabel(ax, "$x$ [px]");
    ylabel(ax, "$y$ [px]");
    title(tl, titleLines, Interpreter="latex", FontSize=ax.FontSize*1.1);
    lgd = legend(ax, [hAll hTrack hHist hInterp], ["all points", label.track, label.hist, "interpolated"], ...
        Location=style.legendLocation, NumColumns=2, FontSize=ax.FontSize*0.9);
    lgd.Color = [0.2 0.2 0.2]; lgd.TextColor = "white"; lgd.EdgeColor = "white";   % 白い点が見えるように、凡例の背景を暗くする
    lgd.ItemHitFcn = @togglevisibility;
end
