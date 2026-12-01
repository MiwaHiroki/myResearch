% evaluateWideImageGrooves.m
% issue #40 の実験スクリプト。レコードの広い範囲を写した画像（data/pictures/1111/wide/）で、
% 今の溝の抽出方法（grooveHist_Ncycle.m の重心法）が、溝底の写り方が違う溝にも使えるかを確かめる。
%
% 1本目は、#30 と同じ87周目の溝にする（溝の番号は、外側＝画像の下から内側＝上へ増える）。
% 今の findGrooveCenters はクリックした溝より内側（y の小さい側）の山しか選ばないので、
% このスクリプトでは、findGrooveCenters が見つけた山の一覧から、87周目の山の外側と内側の
% k 本ずつを選ぶ（src/ の関数は変えない）。k を K_STEP（5本）ずつ増やし、どこで溝を
% 取り違える・抽出できなくなるかを、正解に依らない指標と、写真に点を重ねた図で調べる。
%
% 処理の流れ（写真 i = 1〜8 ごと。grooveHist_Ncycle.m と同じく、写真 i はファイル 9-i）
%   1. 広い範囲の画像と、今の切り出し（-ori）を読む。-ori が広い範囲の画像の何行目から
%      始まる帯かを探す（-ori に描き込まれた白い点の印を除き、画素がすべて一致することを確かめる）。
%   2. 10セグメントに分け、omitMask で落とす列を -ori と同じ帯の行で決める（広い範囲の画像の
%      上端の黒い縁で、ほぼすべての列が落ちるのを防ぎ、列を #30 とそろえるため）。
%      セグメントごとに重心法で溝底の点を検出する（grooveHist_Ncycle.m と同じ）。
%   3. 1104 の結果に保存したクリック（grooveSelection.seeds）の y に、帯の始まりの行を足して
%      87周目の始点にする（ginput は使わない）。extractMultiGroove（1本）で87周目を追跡し、
%      9次の多項式 trend を得る。
%   4. trend で傾きを補正した点の y のヒストグラムの山（findGrooveCenters の info）から、
%      87周目の山の外側・内側の山を、ある分だけ（K_LIMIT 本まで）選ぶ。
%      extractGrooveBands で ±BAND_TOL の帯の点を取り出し、溝ごとに9次でデトレンドする。
%   5. 溝ごとに指標を計算する（下の「判定」）。
%   6. 比べる相手：広い範囲の画像から -ori と同じ帯の行だけを切り出し、同じ処理（今のパラメータ）を
%      5本でかけた結果と、87〜91周目が一致するかを確かめる。画像を上下に広げても、87〜91周目の
%      抽出が変わらないことを確かめるため。-ori そのものは使わない（-ori には左端の近くに白い点の
%      印が描き込まれていて、広い範囲の画像と違う）。1104 の結果も、WIDTH_THRESH = 8 で作ったので
%      直接は比べない。
%   7. k = K_STEP, 2*K_STEP, … ごとに、判定の表・写真に点を重ねた図・音声を出す。
%
% 判定（issue #40 の「判定の基準」。ユーザーが 2026-12-01 に決めた）
%   溝1本（写真1枚・溝1本ごと）は、次の (1)〜(3) をすべて満たせば抽出できたとする。
%   (1) 山の間隔：87周目の側の隣の山との y の差が、その写真の間隔の中央値の
%       SPACING_RATIO（0.5〜1.5倍）に入る。外れたら、そこで溝を飛ばした・取り違えたとみなし、
%       それより外の溝も（番号がずれるので）すべて失敗にする。
%   (2) 欠損：帯の中に点が無かった列が MAX_MISSING（20列）以下で、最も長い連続欠損が
%       MAX_GAP（40 px）以下。
%   (3) 目視：このスクリプトが出す、写真に点を重ねた図をユーザーが見て判断する（数値では決めない）。
%   新しく加えた溝のうち、どれか1本でも8枚のどれかで満たさなければ、その k で打ち切る。
%   参考（判定には使わない）：隣の列との y の跳びが JUMP_TH（2 px）を超えた列の数、
%   正規化した振幅（デトレンド後の y ÷ AMP_DIV）が ±1 を超えたサンプルの数。
%   失敗した段階：欠損した列を、帯の外に溝底の点がある列（missingOutOfBand。帯の段階）と、
%   点がまったく無い列（missingNoPoint。溝底の点の検出の段階）に分けて数える。
%   写り方：溝のまわり（溝底から間隔の半分以内）の画素値の平均（meanGray）と、溝底の上側と
%   下側（BRIGHT_FLANK の範囲）の画素値の平均の差（upperMinusLower）。
%
% 出力（実行フォルダ results/multiGroove/<date>_wideImage/）
%   - grooveMetrics.csv：写真×溝ごとの指標と (1)(2) の判定
%   - stepSummary.csv：k ごとの、(1)(2) を満たさなかった溝の数
%   - grooveOnImage_wideImg_origD_inclBound_centroid_hist_<N>cyc_img<i>_grooveNo<a>-<b>.png/.fig：
%     写真の切り出しに、すべての溝底点（水色）と、選んだ点（溝ごとに色を変える）を重ねた図。
%     k ごとに、新しく加えた溝の範囲（外側・内側。k = K_STEP では全体）を切り出す。
%   - k ごとの wav と波形・スペクトログラムの図（すべての写真で山があった k だけ）
%   - wideImageGrooves.mat：上の表と、溝ごとの y・found・山の中心
%   experiments/ には何も書かない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること）。
%       data/pictures/1111/wide/ に広い範囲の画像があること。
% 2026/12/01作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
NUM_IMAGES = 8;     % レコードを8回に分けて撮影しているので8枚
NUM_SEGMENTS = 10;  % 細長い画像を10等分する

% 溝底の検出と1本目の追跡（grooveHist_Ncycle.m の今の値と同じ。変えない）
L_MASK = 20;        % omitMask のしきい値
D_THRESH = 0.6;     % 暗さのしきい値
WIDTH_THRESH = 4;   % 溝底区間の幅の上限[px]（issue #35）
QUERY_STEP = 1;     % 列の間隔[px]（origD）
RPM = 78;           % 回転数[rpm]
TRACK_TOL = 2;
FIT_LENGTH = 60;
SNAP_RADIUS = 10;
INIT_LENGTH = 20;
MAX_GAP_LENGTH = 40;
POLY_DEGREE = 9;
AMP_DIV = 1.5;
BIN_WIDTH = 1;
TH_HIST_RATIO = 0.3;
BAND_TOL = 3;

% 広い範囲の画像と、溝の選び方
FIRST_GROOVE_NO = 87;  % 1本目（クリックした溝）の、広い範囲の画像での溝の番号
K_STEP = 5;            % k（87周目の外側・内側それぞれの本数）を増やす幅
K_LIMIT = 100;         % 片側で選ぶ溝の最大（山がこれより少なければ、ある分だけ）
REF_NUM_GROOVES = 5;   % 比べる相手（-ori の画像）で取り出す本数（#30 と同じ87〜91周目）

% 判定（issue #40）
SPACING_RATIO = [0.5 1.5]; % (1) 隣の山との間隔 ÷ 写真の間隔の中央値 の範囲
MAX_MISSING = 20;          % (2) 帯の中に点が無かった列の数の上限
MAX_GAP = 40;              % (2) 最も長い連続欠損の上限[px]
JUMP_TH = 2;               % 参考：隣の列との y の跳びのしきい値[px]
BRIGHT_FLANK = [3 8];      % 参考：溝底の上下の明るさを比べる範囲（溝底からの距離）[px]

% 図
SAVE_FIG = true;
FIG_WIDTH = 40;            % 写真に点を重ねた図の幅[cm]（写真の幅 約4000 px が、300 dpi でほぼ等倍になる）
CROP_MARGIN = 15;          % 切り出しの上下の余白[px]
MARKER_ALL = 1;            % すべての溝底点の大きさ（scatter の SizeData）
MARKER_SELECTED = 1;       % 選んだ点の大きさ

% 入力
PREV_RESULT_PATH = fullfile(rootFolder, "experiments", "2026-1104", "cycleResult_origD_hist5_2026-1104.mat");
WIDE_DIR = fullfile(rootFolder, "data", "pictures", "1111", "wide");

% 保存用（実行する人が書き換える場所）
EXPERIMENT_NAME = "multiGroove";
date = "YYYY-MMDD";     % 実行した日（例 "2026-1201"）。書き換えないと resultDir がエラーで止める
LABEL = "wideImage";

filenamesOri = strings(NUM_IMAGES,1);
filenamesWide = strings(NUM_IMAGES,1);
for i = 1:NUM_IMAGES
    filenamesOri(i) = "DSC1111-0000" + i + "-ori";
    filenamesWide(i) = "DSC1111-0000" + i + "-wide";
end

runCond = runConditions( ...
    Region=struct(imageSet="wide", firstGrooveNo=FIRST_GROOVE_NO, kStep=K_STEP, kLimit=K_LIMIT, ...
                  maskRows="oriBand"), ...
    NumImages=NUM_IMAGES, NumSegments=NUM_SEGMENTS, LMask=L_MASK, ...
    Upsampling="origD", Methods="centroid", DThresh=D_THRESH, WidthThresh=WIDTH_THRESH, ...
    Selection="histogram", ReplayFrom=PREV_RESULT_PATH, ...
    Tracking=struct(tolerance=TRACK_TOL, fitLength=FIT_LENGTH, snapRadius=SNAP_RADIUS, ...
                    initLength=INIT_LENGTH, maxGapLength=MAX_GAP_LENGTH), ...
    Histogram=struct(binWidth=BIN_WIDTH, thHistRatio=TH_HIST_RATIO, bandTol=BAND_TOL), ...
    PolyDegree=POLY_DEGREE, DetrendScope="photo", Rpm=RPM, AmpDiv=AMP_DIV, ...
    Other=struct(spacingRatioMin=SPACING_RATIO(1), spacingRatioMax=SPACING_RATIO(2), ...
                 maxMissing=MAX_MISSING, maxGap=MAX_GAP, jumpTh=JUMP_TH));
outDir = resultDir(rootFolder, EXPERIMENT_NAME, date, runCond, Label=LABEL, ...
    ScriptName="evaluateWideImageGrooves", Images=[filenamesWide; filenamesOri], ...
    InputFiles=PREV_RESULT_PATH, Note="issue #40");

mgArgs = {"TrackTolerance",TRACK_TOL, "FitLength",FIT_LENGTH, "SnapRadius",SNAP_RADIUS, ...
    "InitLength",INIT_LENGTH, "MaxGapLength",MAX_GAP_LENGTH, "PolyDegree",POLY_DEGREE, ...
    "BinWidth",BIN_WIDTH, "MinPeakRatio",TH_HIST_RATIO, "BandTolerance",BAND_TOL};

prevResult = loadCycleResult(PREV_RESULT_PATH);
prevSeeds = trackingSeeds(prevResult.grooveSelection, NUM_SEGMENTS);

%% 写真ごとに溝を抽出する
photos = struct("rowOffset",cell(NUM_IMAGES,1), "trend",[], "numMarks",[], "pks",[], "xQuery",[], "counts",[], ...
    "grooveNo",[], "centers",[], "yAbs",[], "found",[], "shapes",[], "medianSpacing",[], ...
    "refMaxDiff",[], "refFoundEqual",[], "cropImg",[]);

for iImg = 1:NUM_IMAGES
    tStart = tic;
    iFile = NUM_IMAGES + 1 - iImg;   % grooveHist_Ncycle.m と同じ（写真 i はファイル 9-i）
    wideImg = toGray(imread(fullfile(WIDE_DIR, filenamesWide(iFile) + ".png")));
    oriImg = toGray(imread(filenamesOri(iFile) + ".png"));

    % 1. -ori が広い範囲の画像の何行目から始まる帯か
    [rowOffset, numMarks] = findBandOffset(wideImg, oriImg);
    bandRows = rowOffset + (0:size(oriImg,1)-1);

    % 2. セグメントごとに溝底の点を検出する（広い範囲の画像と -ori の両方）
    [ptsWide, segImgsWide] = detectSegments(wideImg, bandRows, NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);
    bandImg = wideImg(bandRows,:);   % 比べる相手（広い範囲の画像の、-ori と同じ帯）
    ptsOri = detectSegments(bandImg, 1:size(bandImg,1), NUM_SEGMENTS, L_MASK, D_THRESH, WIDTH_THRESH);

    [pks, xQuery, counts] = mergeSegmentPoints(ptsWide, QueryStep=QUERY_STEP);
    [pksOri, xQueryOri] = mergeSegmentPoints(ptsOri, QueryStep=QUERY_STEP);
    if ~isequal(xQuery, xQueryOri)
        error("evaluateWideImageGrooves:columnMismatch", ...
            "写真%d：広い範囲の画像と -ori で、omitMask の後の列が一致しません。", iImg);
    end

    % 3. 87周目を追跡し、傾きを補正する多項式を得る
    seedOri = [xQuery(1), prevSeeds(iImg,2)];
    seed = [xQuery(1), prevSeeds(iImg,2) + rowOffset - 1];
    [shape1, info1] = extractMultiGroove(pks, seed, xQuery, 1, mgArgs{:});
    trend = info1.trend;

    % 4. 補正後の y のヒストグラムの山から、87周目の外側・内側の山を選ぶ
    pksCor = [pks(:,1), pks(:,2) - polyval(trend.p, pks(:,1), trend.S, trend.mu)];
    [~, infoHist] = findGrooveCenters(pksCor, 1, BinWidth=BIN_WIDTH, MinPeakHeight=info1.minPeakHeight);
    i0 = infoHist.firstIdx;
    numPeaks = numel(infoHist.peakCenters);
    kOut = min(K_LIMIT, numPeaks - i0);   % 外側（y の大きい側、peakCenters の番号の大きい側）
    kIn = min(K_LIMIT, i0 - 1);           % 内側（y の小さい側）
    selIdx = (i0 + kOut:-1:i0 - kIn)';    % 外側から内側へ（溝の番号の小さい順）
    grooveNo = FIRST_GROOVE_NO - (selIdx - i0);
    centers = infoHist.peakCenters(selIdx)';
    is87 = grooveNo == FIRST_GROOVE_NO;

    [bands, foundBands] = extractGrooveBands(pks, trend, centers(~is87), xQuery, Tolerance=BAND_TOL);

    numSel = numel(selIdx);
    yAbs = zeros(numel(xQuery), numSel);
    found = false(numel(xQuery), numSel);
    shapes = cell(numSel,1);
    yAbs(:,is87) = info1.yAbs;
    found(:,is87) = info1.found;
    shapes{is87} = shape1{1};
    others = find(~is87);
    for m = 1:numel(others)
        yAbs(:,others(m)) = bands{m}(:,2);
        found(:,others(m)) = foundBands(:,m);
        shapes{others(m)} = detrendTrackedShape(bands{m}, PolyDegree=POLY_DEGREE);
    end

    % 6. 比べる相手：-ori と同じ帯に同じ処理を5本でかけ、87〜91周目と比べる
    [~, infoRef] = extractMultiGroove(pksOri, seedOri, xQuery, REF_NUM_GROOVES, mgArgs{:});
    refMaxDiff = NaN(1, REF_NUM_GROOVES);
    refFoundEqual = false(1, REF_NUM_GROOVES);
    for j = 1:REF_NUM_GROOVES
        m = find(grooveNo == FIRST_GROOVE_NO + j - 1, 1);
        if ~isempty(m)
            refMaxDiff(j) = max(abs((yAbs(:,m) - (rowOffset - 1)) - infoRef.yAbs(:,j)));
            refFoundEqual(j) = isequal(found(:,m), infoRef.found(:,j));
        end
    end

    photos(iImg).rowOffset = rowOffset;
    photos(iImg).trend = trend;
    photos(iImg).numMarks = numMarks;
    photos(iImg).pks = pks;
    photos(iImg).xQuery = xQuery;
    photos(iImg).counts = counts;
    photos(iImg).grooveNo = grooveNo;
    photos(iImg).centers = centers;
    photos(iImg).yAbs = yAbs;
    photos(iImg).found = found;
    photos(iImg).shapes = shapes;
    photos(iImg).medianSpacing = median(abs(diff(centers)));
    photos(iImg).refMaxDiff = refMaxDiff;
    photos(iImg).refFoundEqual = refFoundEqual;
    photos(iImg).cropImg = [segImgsWide{:}];   % 図に使う写真（omitMask の後の列）

    fprintf("写真%d（ファイル%d）：帯の始まり %d 行目（-ori の白い印 %d 画素）、山 %d 個（外側 %d、内側 %d）、" + ...
        "間隔の中央値 %.2f px、-ori との最大差 %s px、found の一致 %s（%.0f 秒）\n", ...
        iImg, iFile, rowOffset, numMarks, numPeaks, kOut, kIn, photos(iImg).medianSpacing, ...
        mat2str(refMaxDiff, 3), mat2str(refFoundEqual), toc(tStart));
end

%% 5. 溝ごとの指標と判定
rows = cell(0,1);
for iImg = 1:NUM_IMAGES
    p = photos(iImg);
    numSel = numel(p.grooveNo);
    i87 = find(p.grooveNo == FIRST_GROOVE_NO);
    spacing = NaN(numSel,1);   % 87周目の側の隣の山との間隔
    for m = 1:numSel
        if m < i87
            spacing(m) = p.centers(m) - p.centers(m+1);   % 外側：y が大きい
        elseif m > i87
            spacing(m) = p.centers(m-1) - p.centers(m);
        end
    end
    ratio = spacing / p.medianSpacing;
    spacingOk = isnan(ratio) | (ratio >= SPACING_RATIO(1) & ratio <= SPACING_RATIO(2));
    % 取り違えた溝より外は、番号がずれるので失敗にする
    for m = i87-1:-1:1
        spacingOk(m) = spacingOk(m) && spacingOk(m+1);
    end
    for m = i87+1:numSel
        spacingOk(m) = spacingOk(m) && spacingOk(m-1);
    end

    % 欠損した列を、失敗した段階で分けるための準備：傾きを補正した点の y と列の番号
    yCor = p.pks(:,2) - polyval(p.trend.p, p.pks(:,1), p.trend.S, p.trend.mu);
    [~, col] = ismember(p.pks(:,1), p.xQuery);
    n = numel(p.xQuery);
    halfSpacing = p.medianSpacing / 2;

    for m = 1:numSel
        f = p.found(:,m);
        missing = nnz(~f);
        maxGap = longestRun(~f) * QUERY_STEP;
        % 欠損した列のうち、帯の外（中心から BAND_TOL より遠く、間隔の半分以内）に溝底の点が
        % ある列は「帯」の段階、点がまったく無い列は「溝底の点の検出」の段階で失敗したとみなす
        d = abs(yCor - p.centers(m));
        colsOut = false(n,1);
        colsOut(col(col > 0 & d > BAND_TOL & d <= halfSpacing)) = true;
        missingOutOfBand = nnz(~f & colsOut);
        missingNoPoint = missing - missingOutOfBand;
        jumps = nnz(abs(diff(p.yAbs(:,m))) > JUMP_TH);
        ampOver = nnz(abs(p.shapes{m}(:,2) / AMP_DIV) > 1);
        [meanGray, upperMinusLower] = grooveBrightness(p.cropImg, p.yAbs(:,m), halfSpacing, BRIGHT_FLANK);
        missingOk = missing <= MAX_MISSING && maxGap <= MAX_GAP;
        row = {iImg, p.grooveNo(m), p.grooveNo(m) - FIRST_GROOVE_NO, p.centers(m), ...
            spacing(m), ratio(m), spacingOk(m), missing, maxGap, missingOk, ...
            spacingOk(m) && missingOk, missingOutOfBand, missingNoPoint, jumps, ampOver, ...
            meanGray, upperMinusLower};
        rows{end+1,1} = row; %#ok<SAGROW>
    end
end
metrics = cell2table(vertcat(rows{:}), VariableNames=["photo","grooveNo","offset","center", ...
    "spacing","spacingRatio","spacingOk","missingCols","maxGapPx","missingOk","numericOk", ...
    "missingOutOfBand","missingNoPoint","jumpsOver2px","ampOver1","meanGray","upperMinusLower"]);
writetable(metrics, outDir + "grooveMetrics.csv");

%% 7. k ごとのまとめ
kAvailOut = min(arrayfun(@(p) find(p.grooveNo == FIRST_GROOVE_NO) - 1, photos));
kAvailIn = min(arrayfun(@(p) numel(p.grooveNo) - find(p.grooveNo == FIRST_GROOVE_NO), photos));
kMaxStep = ceil(max(kAvailOut, kAvailIn) / K_STEP) * K_STEP;
steps = (K_STEP:K_STEP:kMaxStep)';
summaryRows = cell(numel(steps),1);
fprintf("\n片側で全写真に山があった本数：外側 %d、内側 %d\n", kAvailOut, kAvailIn);
fprintf("%4s %8s %10s %10s %10s %8s %8s %s\n", "k", "溝の数", "山が無い", "(1)間隔", "(2)欠損", ...
    "うち帯", "うち検出", "満たさなかった溝（写真:溝の番号）");
for s = 1:numel(steps)
    k = steps(s);
    % 新しく加えた溝（k = K_STEP では87周目を含む全体）
    if k == K_STEP
        isNew = abs(metrics.offset) <= k;
        newNos = FIRST_GROOVE_NO + (-k:k);
    else
        isNew = abs(metrics.offset) > k - K_STEP & abs(metrics.offset) <= k;
        newNos = FIRST_GROOVE_NO + [-k:-(k-K_STEP+1), (k-K_STEP+1):k];
    end
    % 山が無かった（写真の上端・下端を超えた）溝
    numNoPeak = 0;
    for iImg = 1:NUM_IMAGES
        numNoPeak = numNoPeak + nnz(~ismember(newNos, photos(iImg).grooveNo));
    end
    failSpacing = metrics(isNew & ~metrics.spacingOk, :);
    failMissing = metrics(isNew & ~metrics.missingOk, :);
    failAll = metrics(isNew & ~metrics.numericOk, :);
    failList = join(string(failAll.photo) + ":" + string(failAll.grooveNo), " ");
    if isempty(failList) || ismissing(failList), failList = ""; end
    % (2) を満たさなかった溝を、欠損の多い段階（帯の外に点がある／点が無い）で分ける
    numBand = nnz(failMissing.missingOutOfBand >= failMissing.missingNoPoint);
    numDetect = height(failMissing) - numBand;
    fprintf("%4d %8d %10d %10d %10d %8d %8d %s\n", k, 2*k+1, numNoPeak, height(failSpacing), ...
        height(failMissing), numBand, numDetect, failList);
    summaryRows{s} = {k, 2*k+1, numNoPeak, height(failSpacing), height(failMissing), ...
        numBand, numDetect, height(failAll), failList};
end
summary = cell2table(vertcat(summaryRows{:}), VariableNames=["k","numGrooves","noPeak", ...
    "spacingFail","missingFail","missingFailBand","missingFailDetect","numericFail","failedGrooves"]);
writetable(summary, outDir + "stepSummary.csv");

save(outDir + "wideImageGrooves.mat", "metrics", "summary", "runCond", "-v7.3");
photosSaved = rmfield(photos, ["pks","cropImg"]);   % 画素と全点は大きいので保存しない
save(outDir + "wideImageGrooves.mat", "photosSaved", "-append");

%% 図と音声
LABEL_TITLE = "wide image, original, inclusive bounds, centroid, histogram";
for s = 1:numel(steps)
    k = steps(s);
    numGrooves = 2*k + 1;
    if k == K_STEP
        ranges = {FIRST_GROOVE_NO + [-k k]};
    else
        ranges = {FIRST_GROOVE_NO + [-k, -(k-K_STEP+1)], FIRST_GROOVE_NO + [k-K_STEP+1, k]};
    end

    if SAVE_FIG
        for iImg = 1:NUM_IMAGES
            for r = 1:numel(ranges)
                rng = ranges{r};
                if ~any(photos(iImg).grooveNo >= rng(1) & photos(iImg).grooveNo <= rng(2))
                    continue   % この範囲の山が無い
                end
                fig = plotGroovesOnCrop(photos(iImg), rng, FIRST_GROOVE_NO, CROP_MARGIN, ...
                    FIG_WIDTH, MARKER_ALL, MARKER_SELECTED, ...
                    sprintf("Groove on image (%s, %d cycles, photo %d, grooves %d-%d)", ...
                    LABEL_TITLE, numGrooves, iImg, rng(1), rng(2)));
                saveFigure(fig, outDir, sprintf("grooveOnImage_wideImg_origD_inclBound_centroid_hist_%dcyc_img%d_grooveNo%d-%d", ...
                    numGrooves, iImg, rng(1), rng(2)), Resolution=300);
                close(fig);
            end
        end
    end

    % 音声：すべての写真で 87-k〜87+k の山があったときだけ作る（外側の溝から順に再生する）
    nos = FIRST_GROOVE_NO + (-k:k);
    if all(arrayfun(@(p) all(ismember(nos, p.grooveNo)), photos))
        y = cell(numel(nos), NUM_IMAGES);
        for iImg = 1:NUM_IMAGES
            for n = 1:numel(nos)
                y{n,iImg} = photos(iImg).shapes{photos(iImg).grooveNo == nos(n)}(:,2);
            end
        end
        yT = y';                 % 列の順（溝ごとに写真1〜8）が再生順になる
        yComb = vertcat(yT{:});
        numSamples = sum(arrayfun(@(p) numel(p.xQuery), photos));   % 1周分
        fs = round(numSamples / (60/RPM));
        amp = (yComb - mean(yComb)) / AMP_DIV;
        audio = AudioData("audio (centroid method)(original)(wide hist " + numGrooves + " cycles)", amp, fs);
        audio.saveAudio(outDir);
        fig = figure("Visible","off"); audio.plotWaveform();
        saveFigure(fig, outDir, "waveform_wideImg_origD_inclBound_centroid_hist_" + numGrooves + "cyc");
        close(fig);
        fig = figure("Visible","off"); audio.plotSpectrogram(1024);
        saveFigure(fig, outDir, "spectrogram_wideImg_origD_inclBound_centroid_hist_" + numGrooves + "cyc");
        close(fig);
        fprintf("k = %d：%d周分の音声を保存した（fs = %d Hz、±1 を超えたサンプル %d）\n", ...
            k, numGrooves, fs, nnz(abs(amp) > 1));
    end
end
fprintf("出力：%s\n", outDir);


%% ローカル関数
function g = toGray(img)
% グレースケールにする（-ori は RGB、広い範囲の画像はグレースケール）
    if ndims(img) == 3
        g = rgb2gray(img);
    else
        g = img;
    end
end

function [rowOffset, numMarks] = findBandOffset(wideImg, oriImg)
% oriImg が wideImg の何行目から始まる帯か（列はそろっている前提）。
% -ori には、左端の近くに白い点の印（画素値 255）が描き込まれていて、広い範囲の画像には無い。
% そこで、印（oriImg が 255 の画素）を除いたすべての画素が一致する帯を探す。
% numMarks は、一致しなかった（印の）画素の数
    if size(wideImg,2) ~= size(oriImg,2)
        error("evaluateWideImageGrooves:widthMismatch", "画像の幅が違います（%d と %d）。", ...
            size(wideImg,2), size(oriImg,2));
    end
    h = size(oriImg,1);
    rowOffset = [];
    numMarks = [];
    % 1行目（印を除く）が一致する行だけを候補にする（すべての行で帯を比べると遅いため）
    keep1 = oriImg(1,:) ~= 255;
    candidates = find(all(wideImg(1:end-h+1, keep1) == oriImg(1, keep1), 2));
    for r = candidates'
        band = wideImg(r:r+h-1,:);
        diffPx = band ~= oriImg;
        if ~any(diffPx(:))
            rowOffset(end+1) = r; numMarks(end+1) = 0; %#ok<AGROW>
        elseif all(oriImg(diffPx) == 255) && nnz(diffPx) < 1e-3 * numel(oriImg)
            rowOffset(end+1) = r; numMarks(end+1) = nnz(diffPx); %#ok<AGROW>
        end
    end
    if numel(rowOffset) ~= 1
        error("evaluateWideImageGrooves:bandNotFound", ...
            "-ori と（白い印を除いて）一致する帯が %d か所あります（1か所のはず）。", numel(rowOffset));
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
            error("evaluateWideImageGrooves:maskMismatch", "omitMask と同じ列を落とせていません。");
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

function [meanGray, upperMinusLower] = grooveBrightness(img, yAbs, halfSpacing, flank)
% 溝の経路 yAbs（列ごとの溝底の y）のまわりの画素値の平均と、溝底の上側と下側の差を返す。
% 写り方（全体的に明るい、溝底の左右＝上下で明るさが違う）を数で見るための参考の値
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

function n = longestRun(tf)
% 論理ベクトルで true が続く最も長い長さ
    d = diff([0; tf(:); 0]);
    starts = find(d == 1);
    ends = find(d == -1);
    if isempty(starts)
        n = 0;
    else
        n = max(ends - starts);
    end
end

function fig = plotGroovesOnCrop(p, rng, firstNo, margin, figWidth, markerAll, markerSel, titleStr)
% 溝の番号 rng(1)〜rng(2) の範囲を写真から切り出し、すべての溝底点（水色）と、
% 各溝で選んだ点（補間した列は描かない。溝ごとに色を交互に変え、87周目は緑）を重ねる。
% 左端に溝の番号を書く
    sel = find(p.grooveNo >= rng(1) & p.grooveNo <= rng(2));
    ySel = p.yAbs(:,sel);
    yTop = max(1, floor(min(ySel(:))) - margin);
    yBottom = min(size(p.cropImg,1), ceil(max(ySel(:))) + margin);
    crop = p.cropImg(yTop:yBottom, :);
    [h, w] = size(crop);

    figHeight = figWidth * h / w + 2.5;   % タイトルと目盛りの分
    fig = createFigure([0 0 figWidth figHeight]);
    set(fig, "Visible", "off");
    tl = tiledlayout(fig,1,1,Padding="compact");
    ax = nexttile(tl);
    imagesc(ax, [1 w], [yTop yBottom], crop);
    colormap(ax, gray); clim(ax, [0 255]);   % 撮影画像の表示範囲は [0 255]（docs/rules/figures.md）
    axis(ax, "image");
    hold(ax, "on");
    inCrop = p.pks(:,2) >= yTop & p.pks(:,2) <= yBottom;
    hAll = scatter(ax, p.pks(inCrop,1), p.pks(inCrop,2), markerAll, "cyan", "filled");
    colors = [1 0 0; 1 0.8 0];   % 赤と黄を交互に
    hSel = gobjects(0);
    hFirst = gobjects(0);
    for m = sel'
        f = p.found(:,m);
        if p.grooveNo(m) == firstNo
            c = [0 0.8 0];
        else
            c = colors(mod(p.grooveNo(m),2)+1, :);
        end
        hh = scatter(ax, p.xQuery(f), p.yAbs(f,m), markerSel, c, "filled");
        if p.grooveNo(m) == firstNo
            hFirst = hh;
        elseif isempty(hSel)
            hSel = hh;
        end
        text(ax, 5, p.yAbs(1,m), string(p.grooveNo(m)), Color="white", FontSize=6, ...
            HorizontalAlignment="left", VerticalAlignment="middle");
    end
    hold(ax, "off");
    xlabel(ax, "$x$ [px]");
    ylabel(ax, "$y$ [px]");
    title(ax, titleStr);
    hs = [hAll hSel hFirst];
    names = ["all groove-bottom points", "selected points (histogram)", "selected points (tracking, groove " + firstNo + ")"];
    keep = [true ~isempty(hSel) ~isempty(hFirst)];
    legend(ax, hs, names(keep), Location="northeast");
end
