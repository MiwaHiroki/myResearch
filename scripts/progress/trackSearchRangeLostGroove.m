% trackSearchRangeLostGroove.m
% 進捗報告用。issue #35 の12/08 の進捗報告を作り直すためのスクリプト（依頼 (A)）。
% 外れ値を減らす手法の案1「自動追跡で溝底点を探す範囲を狭くする」が失敗することを示す図を作る。
% 自動追跡（trackGroove）は、直近に採った点から予測した y の前後 Tolerance [px] 以内にある溝底点を採る。
% 1周分（1014）で、探す範囲 Tolerance を 2 px（保存した結果の値）と 1.0 px にして、保存したクリック位置から
% 追跡し直す。1.0 px では、写真1の途中で溝を見失い、その先の列で溝底点を採れなくなる。
% 溝を見失い始める所を写真に重ね、2つの探す範囲で採れた点を左右に並べて results/figures/progress/grooveBottomDetection/ に保存する。
% 保存した結果の追跡（探す範囲 2 px）が、求め直した結果と一致すること、点を採れなかった列の数が
% 17 → 1,449 列（issue #35 本文の「確かめたこと」4の表）と一致することを確かめてから、図を作る。
% experiments/ は読むだけで、何も保存しない。ginput は使わない。
% 要る処理は、wideBottomOutlierWTh4.m（plotCrop など）から写した（既存のスクリプトは変えていない）。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
% 2026/12/11作成
% 2026/12/13（2回目）ユーザーの決定で、探す範囲 1.0 px の図に、初めて追跡に失敗した列（点を採れた最後の列 xLost-1 の次の列）での
%            予測の直線（点を採れた最後の列までの採用点で当てはめた直線）と、その探す範囲（直線 ± Tolerance）を、
%            別の色（COLOR_FIT）で重ね、凡例にも足した。直線は当てはめた区間（FitLength）から先まで延ばす（3回目の直しで、最後の点から右だけにした）。
%            追跡が各列で直線を当てはめて、その探す範囲に点があるかを調べていることを伝えるため。
% 2026/12/13（3回目）ユーザーの依頼で、予測の直線とその探す範囲を、点を採れた最後の列（xLost-1）から右だけに描くようにした
%            （前は切り出しの左端から描いていて、左側は意味が無かった）。OVERWRITE=true で作り直した
% 2026/12/13 ユーザーの決定で、表示範囲を、溝を見失い始める所の周り（幅 29 px、高さ 25 px）に狭めた。2つの探す範囲の図は
%            左右に並べる。追跡が各列で予測した y と、探す範囲（予測 ± Tolerance）の上端・下端の線を重ね、見失った
%            原因（溝底点が探す範囲の外に出た）が読み取れるようにした。グリッドは描かない（ユーザーの指示）。
%            前の図（65-71 ms）は、このスクリプトが作った図なので、削除してこの範囲の図に置き換えた

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATA_DATE = "2026-1014";
DATA_MMDD = extractAfter(DATA_DATE, "-");   % 図の名前とタイトルに書くデータの日付（MMDD）
DATA_FILE = "cycleResult_origD_track_2026-1014.mat";
UPSAMPLING = "origD";   % 高解像度化（自動追跡は origD だけ）
BOUND = "inclBound";    % 溝底の判定。このデータは ad46b44 以降のコードで作った
METHOD = "centroid";    % 溝底の抽出法（重心法だけ）
SELECT = "track";       % 溝の選び方
TOLERANCES = [2 1.0];   % 探す範囲 [px]。1つ目が保存した結果の値
NUM_SEGMENTS = 10;      % 写真1枚あたりの区間の数
EXPECT_LOST = [17 1449];   % 探す範囲ごとの、点を採れなかった列の数（1周分の合計。issue #35 本文）
PHOTO = 1;              % 図にする写真
MIN_RUN = 100;          % 溝を見失った所とみなす、点を採れない列が続く長さの下限 [列]
X_BEFORE = 14;          % 溝を見失い始める列から、左へ切り出す幅 [px]
X_AFTER = 14;           % 溝を見失い始める列から、右へ切り出す幅 [px]
Y_HALF = 12;            % 切り出す高さの半分 [px]（溝を横切る方向）
STYLE = struct("figSize", [18 9.5], "markerSize", 18, "lineWidthAux", 0.5, "lineWidthData", 1, "colorRange", "k", "colorFit", [0.4 0.4 1], "fontSize", 9, "legendLocation", "northeast", ...
    "colorAll", "cyan", "colorSel", "green");   % 探す範囲の線の色（表に無い。黒）は素材の説明に書く。色は docs/rules/figures.md の「色」（すべての溝底点 cyan、自動追跡 green）
OVERWRITE = true;       % 同じ名前の図を上書きするか（この依頼と前の依頼で自分が作った図を作り直すので true）

LABEL = struct("origD", "original", "inclBound", "inclusive bounds", "centroid", "centroid", "track", "tracking");
THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);

%% 読み込み
path = fullfile(experimentDir(rootFolder, DATA_DATE, Create=false), DATA_FILE);
R = loadCycleResult(path);
fprintf("%s\n       commit %s、gitDirty %d、スクリプト %s\n", path, R.meta.gitCommit, R.meta.gitDirty, R.meta.scriptName);
cond = R.conditions;
gs = R.grooveSelection;
trk = gs.tracking;
if trk.tolerance ~= TOLERANCES(1) || cond.numSegments ~= NUM_SEGMENTS || cond.upsampling.kind ~= UPSAMPLING
    error("trackSearchRangeLostGroove:conditionsMismatch", "保存した結果の条件が、パラメータと違います。");
end
fs = R.(METHOD).audio.fs;
seeds = trackingSeeds(gs, NUM_SEGMENTS);
numImages = cond.numImages;

%% 1. 探す範囲ごとの追跡（全8枚。点を採れなかった列の数を、保存した結果と照らし合わせる）
PKS = cell(numImages,1); XQ = cell(numImages,1);
FOUND = cell(numImages, numel(TOLERANCES));
Y = cell(numImages, numel(TOLERANCES));
for i = 1:numImages
    ks = (i-1)*NUM_SEGMENTS + (1:NUM_SEGMENTS);
    [PKS{i}, XQ{i}] = mergeSegmentPoints(R.(METHOD).pts(ks), QueryStep=trk.queryStep);
    for t = 1:numel(TOLERANCES)
        w = warning("off", "trackGroove:longGap");   % 溝を見失う警告は、見失う所の確認に使うので表示しない
        [pts, FOUND{i,t}] = trackGroove(PKS{i}, [XQ{i}(1) seeds(i,2)], XQ{i}, "Tolerance", TOLERANCES(t), ...
            "FitLength", trk.fitLength, "SnapRadius", trk.snapRadius, "InitLength", trk.initLength, ...
            "MaxGapLength", trk.maxGapLength);
        warning(w);
        Y{i,t} = pts(:,2);
    end
    if ~isequal(FOUND{i,1}, gs.tracking.foundCnt{i}) || max(abs(Y{i,1} - gs.tracking.yAbsCnt{i})) > 1e-9
        error("trackSearchRangeLostGroove:selectionMismatch", "写真%d：求め直した追跡が、保存した結果と違います。", i);
    end
end
numLost = zeros(1, numel(TOLERANCES));
for t = 1:numel(TOLERANCES)
    numLost(t) = sum(cellfun(@(f) nnz(~f), FOUND(:,t)));
end
fprintf("点を採れなかった列の数（探す範囲 %s px）：%s（出典 %s）\n", join(string(TOLERANCES), "、"), ...
    join(string(numLost), "、"), join(string(EXPECT_LOST), "、"));
if ~isequal(numLost, EXPECT_LOST)
    error("trackSearchRangeLostGroove:countMismatch", "点を採れなかった列の数が、出典の数と違います。");
end
fprintf("写真ごとの、点を採れなかった列の数（探す範囲 %s px）\n", join(string(TOLERANCES), "、"));
disp([(1:numImages)', cell2mat(cellfun(@(f) nnz(~f), FOUND, UniformOutput=false))]);

%% 2. 溝を見失い始める所（探す範囲 1.0 px で点を採れない列が MIN_RUN 列以上続く最初の所）
i = PHOTO;
lost = ~FOUND{i,2};
d = diff([0; lost; 0]);
runStart = find(d == 1); runEnd = find(d == -1) - 1;
isLong = (runEnd - runStart + 1) >= MIN_RUN;
if ~any(isLong)
    error("trackSearchRangeLostGroove:noRun", "写真%d に、点を採れない列が %d 列以上続く所がありません。", i, MIN_RUN);
end
r = find(isLong, 1);
xLostIdx = runStart(r);   % 溝を見失い始める列の番号
xLost = XQ{i}(xLostIdx);
runLen = runEnd(r) - runStart(r) + 1;
fprintf("写真%d：探す範囲 %g px で、x=%d から %d 列続けて点を採れない（探す範囲 %g px では、その列のうち %d 列）\n", ...
    i, TOLERANCES(2), xLost, runLen, TOLERANCES(1), nnz(~FOUND{i,1}(runStart(r):runEnd(r))));

%% 3. 切り出す範囲と、図の名前
photo = [reconstructImage(cond, i).img];
if size(photo,2) ~= numel(XQ{i})
    error("trackSearchRangeLostGroove:photoSize", "写真の幅が、溝底点の列の数と違います。");
end
xr = max(1, xLost - X_BEFORE) : min(numel(XQ{i}), xLost + X_AFTER);
yMid = round(median(Y{i,1}(xr)));
yr = max(1, yMid - Y_HALF) : min(size(photo,1), yMid + Y_HALF);
offset = sum(cellfun(@numel, XQ(1:i-1)));   % 前の写真までの列の数（1本目の音声のサンプル番号）
msRange = [floor((offset + xr(1)) / fs * 1e3), ceil((offset + xr(end)) / fs * 1e3)];
fprintf("切り出し：x=%d〜%d、y=%d〜%d、%d-%d ms\n", xr(1), xr(end), yr(1), yr(end), msRange);

% 探す範囲を比べているが、図の名前に使える語が語彙表に無いので、探す範囲は凡例と各段のタイトルに書く
condName = UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + SELECT + "_" + DATA_MMDD;
partName = "_img" + i + sprintf("_%d-%dms", msRange);
figName = "grooveOnImage_" + condName + partName;
titleLines = ["Groove on image", "(" + LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ", " + ...
    LABEL.(SELECT) + ", data " + DATA_MMDD + ", photo " + i + sprintf(", %d-%d ms)", msRange)];

%% 4. 図
fig = createFigure([0 0 STYLE.figSize]);
fig.Visible = "off";
tl = tiledlayout(fig, 1, numel(TOLERANCES), Padding="compact", TileSpacing="compact");
for t = 1:numel(TOLERANCES)
    ax = nexttile(tl);
    imagesc(ax, photo(yr, xr), XData=xr([1 end]), YData=yr([1 end]));
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255] に固定する
    axis(ax, "image");
    ax.FontSize = STYLE.fontSize;
    ax.Toolbar.Visible = "off";
    if t == 1
        ylabel(ax, "$y$ [px]");
    end
    hold(ax, "on");
    h = gobjects(5,1);
    pts = pointsInView(PKS{i}, xr, yr);
    h(1) = scatter(ax, pts(:,1), pts(:,2), STYLE.markerSize, STYLE.colorAll, "filled", "o");
    f = FOUND{i,t};
    pts = pointsInView([XQ{i}(f), Y{i,t}(f)], xr, yr);
    h(2) = scatter(ax, pts(:,1), pts(:,2), STYLE.markerSize, STYLE.colorSel, "filled", "o");
    % 追跡が各列で予測した y の前後 Tolerance の線（探す範囲の上端・下端）。線は、列ごとの段差が見えるように階段ではなく折れ線で描く
    cols = find(XQ{i} >= xr(1) & XQ{i} <= xr(end));
    yp = predictedY(XQ{i}, Y{i,t}, FOUND{i,t}, trk.fitLength, cols);
    checkRange(PKS{i}, XQ{i}, Y{i,t}, FOUND{i,t}, cols, yp, TOLERANCES(t));
    h(3) = plot(ax, XQ{i}(cols), yp + TOLERANCES(t), "-", Color=STYLE.colorRange, LineWidth=STYLE.lineWidthAux);
    plot(ax, XQ{i}(cols), yp - TOLERANCES(t), "-", Color=STYLE.colorRange, LineWidth=STYLE.lineWidthAux);
    labels = ["all groove-bottom points", LABEL.(SELECT), "search range ($\pm$ " + sprintf("%g", TOLERANCES(t)) + " px, each column)", ...
        "line fitted up to $x$ = " + (xLost-1), "its search range ($\pm$ " + sprintf("%g", TOLERANCES(t)) + " px)"];
    nShown = 3;   % 凡例に出す項目の数（直線は、最後の探す範囲の図だけ）
    if t == numel(TOLERANCES)
        % 初めて追跡に失敗した列 xLost での予測の直線。点を採れた最後の列までの採用点（最後の点から FitLength 未満）に直線をあてはめ、
        % 切り出しの全体まで延ばす。trackGroove と同じ予測なので、xLost での値が predictedY と一致することを確かめる
        acc = find(FOUND{i,t}(1:xLostIdx-1));
        win = acc(XQ{i}(acc) > XQ{i}(acc(end)) - trk.fitLength);
        pp = polyfit(XQ{i}(win) - XQ{i}(xLostIdx), Y{i,t}(win), 1);
        if abs(pp(2) - predictedY(XQ{i}, Y{i,t}, FOUND{i,t}, trk.fitLength, xLostIdx)) > 1e-9
            error("trackSearchRangeLostGroove:fitMismatch", "当てはめた直線が、追跡の予測と合いません。");
        end
        colsFit = cols(XQ{i}(cols) >= XQ{i}(xLostIdx-1));   % 点を採れた最後の列から右だけに描く（左は、直線を当てはめた区間で、予測としては意味が無い）
        yFit = polyval(pp, XQ{i}(colsFit) - XQ{i}(xLostIdx));
        fprintf("探す範囲 %g px：x=%d（初めて点を採れなかった列）での予測 y=%.3f、直線の傾き %.4f、当てはめた点 %d 点（x=%d〜%d）\n", ...
            TOLERANCES(t), xLost, pp(2), pp(1), numel(win), XQ{i}(win(1)), XQ{i}(win(end)));
        h(4) = plot(ax, XQ{i}(colsFit), yFit, "-", Color=STYLE.colorFit, LineWidth=STYLE.lineWidthData);
        h(5) = plot(ax, XQ{i}(colsFit), yFit + TOLERANCES(t), "-", Color=STYLE.colorFit, LineWidth=STYLE.lineWidthAux);
        plot(ax, XQ{i}(colsFit), yFit - TOLERANCES(t), "-", Color=STYLE.colorFit, LineWidth=STYLE.lineWidthAux);
        nShown = 5;
    end
    hold(ax, "off");
    grid(ax, "off");
    xlabel(ax, "$x$ [px]");
    title(ax, "search range " + sprintf("%g", TOLERANCES(t)) + " px", FontSize=STYLE.fontSize);
    lgd = legend(ax, h(1:nShown), labels(1:nShown), ...
        Location=STYLE.legendLocation, NumColumns=1, FontSize=STYLE.fontSize*0.9);
    lgd.ItemHitFcn = @togglevisibility;
end
title(tl, titleLines, Interpreter="latex", FontSize=STYLE.fontSize*1.1);
saveFigure(fig, saveDir, figName, Overwrite=OVERWRITE);
close(fig);
fprintf("\n図の出力先：%s\n名前：%s\n", saveDir, figName);


%% ローカル関数（wideBottomOutlierWTh4.m から写した）
function pks = pointsInView(pks, xRange, yRange)
% 描く範囲（xRange・yRange の端を含む）にある点だけを残す
    inView = pks(:,1) >= xRange(1) & pks(:,1) <= xRange(end) & ...
        pks(:,2) >= yRange(1) & pks(:,2) <= yRange(end);
    pks = pks(inView,:);
end

function yp = predictedY(xQ, y, found, fitLength, cols)
% trackGroove（右向きに進む部分）が各列で使う予測の y を、列 cols について求める。最後に採った点から
% fitLength 未満の採用点（5点以上）に直線をあてはめ、その列の x での値を予測にする。5点に足りなければ最後に採った点の y。
% 採用点が無ければ NaN。found は、その列で点を採れたか。y は、採れた列だけ使う
    MIN_FIT_POINTS = 5;   % trackGroove の MIN_FIT_POINTS と同じ
    yp = NaN(numel(cols), 1);
    for q = 1:numel(cols)
        c = cols(q);
        acc = find(found(1:c-1));
        if isempty(acc)
            continue
        end
        win = acc(xQ(acc) > xQ(acc(end)) - fitLength);
        if numel(win) >= MIN_FIT_POINTS
            pp = polyfit(xQ(win) - xQ(c), y(win), 1);
            yp(q) = pp(2);
        else
            yp(q) = y(acc(end));
        end
    end
end

function checkRange(pks, xQ, y, found, cols, yp, tol)
% 求めた予測が、追跡の結果と合うことを確かめる。点を採れた列は、採った点が予測から tol 以内にある。
% 点を採れなかった列は、その列のすべての溝底点が予測から tol を超えて離れている
    EPS_PX = 1e-9;
    for q = 1:numel(cols)
        c = cols(q);
        if found(c)
            ok = abs(y(c) - yp(q)) <= tol + EPS_PX;
        else
            cand = pks(pks(:,1) == xQ(c), 2);
            ok = isempty(cand) || min(abs(cand - yp(q))) > tol - EPS_PX;
        end
        if ~ok
            error("trackSearchRangeLostGroove:rangeMismatch", "x=%d：求めた探す範囲が、追跡の結果と合いません。", xQ(c));
        end
    end
end
