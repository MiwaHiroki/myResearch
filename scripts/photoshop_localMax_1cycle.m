% phothshop_localMax_1cycle.m
% 202609asjにおいて，従来法(2026/03に発表したデータ)との比較が必要。
% photoshopで8xに高解像度化を行ったデータに対して，局所的最大値法で音声を作成する
% 

setDefaultIntrpr();
proj = currentProject();

NUM_IMAGES = 8; % レコードを8回に分けて撮影しているので8枚
NUM_SEGMENTS = 10; % 細長い画像を10等分する
TOTAL_SEGMENTS = NUM_SEGMENTS * 8; % 全部で80枚の画像


filenames = strings(NUM_IMAGES,1);

for i=1:NUM_IMAGES
    filenames(i) = "DSC1111-0000" + num2str(i) + "-8x";
end


L_MASK = 20; % Maskを取るためのluminanceのthreshold, 0付近に設定する
TH_HIST = 150*8; % threshold of the peak height in the histogram

D_THRESH = 0.6;
h_prl = 60; % 平行四辺形の底辺（fitGroove で溝を選ぶ平行四辺形の高さ）[px]
binWidth = 5*8; % ヒストグラムのビンの幅 [px]
tol = 3*8; % 溝に含める距離 [px]

% 保存用（実行する人が書き換える場所）
EXPERIMENT_NAME = "photoshopUpscaling";   % results/ の下の実験名（README の「実験名の一覧」から選ぶ）
date = "YYYY-MMDD";                       % 実行した日（例 "2026-1124"）。書き換えないと resultDir がエラーで止める
LABEL = "";                               % 実行フォルダの説明（付けないなら ""）
PURPOSE = "";                             % 実行の目的（何を確かめるために、何と何を比べるか）。書かないと resultDir がエラーで止める
% dir = "C:\Users\owner\Documents\HirokiMiwa\matlab@Miwa\peak detection\data\"+date+"\";

% 以前保存したp1,p2で溝を自動選択する場合は、その結果.matのパスを指定する
% （空文字なら手動でginputにより選択する。詳細はREADMEの「溝の選択（fitGroove）」）
PREV_RESULT_PATH = "";

% 溝底の検出は findpeaks で行い、溝底区間の幅の上限は使わないので WidthThresh は NaN にする
runCond = runConditions( ...      % 冒頭の定数を実験条件にまとめる（runInfo.json と cycleConditions の両方に使う）
    NumImages=NUM_IMAGES, NumSegments=NUM_SEGMENTS, LMask=L_MASK, ...
    Upsampling="origD", Methods="localMax", DThresh=D_THRESH, WidthThresh=NaN, ...
    Selection="manual", ReplayFrom=PREV_RESULT_PATH, ...
    Manual=struct(thHist=TH_HIST, tol=tol, binWidth=binWidth, hPrl=h_prl));
dir = resultDir(proj.RootFolder, EXPERIMENT_NAME, date, runCond, Label=LABEL, Purpose=PURPOSE, ...
    ScriptName="photoshop_localMax_1cycle", Images=filenames, InputFiles=PREV_RESULT_PATH);   % 図・音声の出力先
expDir = experimentDir(proj.RootFolder,date);       % 実験結果.matの保存先

if PREV_RESULT_PATH ~= ""
    prevResult = loadCycleResult(PREV_RESULT_PATH);
    grooveSelection = prevResult.grooveSelection;
else
    grooveSelection = [];
end

%%
allImg(TOTAL_SEGMENTS,1) = ImageData();
allOrigD(TOTAL_SEGMENTS,1) = DarknessMap();
allPts_max_8xD(TOTAL_SEGMENTS,1) = GroovePointCloud();

% 1周分のデータのx,y座標
xcoords = cell(TOTAL_SEGMENTS,1);
ycoords = cell(TOTAL_SEGMENTS,1); % local maximum method
p2 = zeros(1,2);
allP1 = zeros(TOTAL_SEGMENTS,2); % fitGrooveで選んだp1,p2（次回以降の自動選択用に保存）
allP2 = zeros(TOTAL_SEGMENTS,2);


for iImg=1:NUM_IMAGES
    for jSegment=1:NUM_SEGMENTS
        kImgSmall = (iImg-1)*NUM_SEGMENTS+jSegment;
        % 何番目のimgSmallか。kImgSmall = 1 ~ TOTAL_SEGMENTS

        img_new = imread(filenames(9-iImg) + ".png");
        img_gray = rgb2gray(img_new);

        [height,width] = size(img_gray);

        divWidth = round(width / NUM_SEGMENTS);
        xarray = [1:divWidth:width width+1]';
        img_small = img_gray(:, xarray(jSegment):xarray(jSegment+1)-1);

        [img_omitMask,newWidth] = omitMask(img_small, L_MASK);
        origImg = ImageData(img_omitMask, [iImg;jSegment]);
        origWidth = origImg.width;
        origHeight = origImg.height;
        

        origD = DarknessMap(origImg);
        origD = origD.setDiffTF(D_THRESH);
        dMat = origD.dMat;

        % objects in which groove candidates are recorded.
        pts_max = GroovePointCloud(origD);

        % W_MAX = 8*8;
        % for x=1:origImg.width
        %     [startIdx, endIdx] = getStartEndIdx(origD, x);
        %     [origD,~,~,pksNum] = ...
        %         getGrooveBtmIdx(origD,x,startIdx,endIdx,W_MAX);
        %     % startIdx_btm, endIdx_btm, pksNumは今後不要になる予定
        % 
        %     max_x = origD.extractGrv_max(x);
        %     pts_max.peakCells{x} = [x*ones(pksNum,1), max_x];
        % end

        pksCell = cell(newWidth,1);
        for k=1:newWidth % 各x座標についてピークを見つけ、pksCellに格納
            minh = 0.5;maxh = 0.75; % Min & MaxPeakHeight
            mind = 50; % MinPeakDistance
            minp = 0.2; % MinPeakProminence
            th_prd = 10; % threshold of the product
            % product = peakWidth * peakProminence

            % [tmpPks,tmpLocs,w,p] = findpeaks(z(:,k),...
            %     'MinPeakDistance',mind,...
            %     'MinPeakProminence',minp);

            [tmpPks,tmpLocs,w,p] = findpeaks(dMat(:,k),...
                'MinPeakHeight',minh,...
                'MinPeakDistance',mind,...
                'MinPeakWidth',10);
            % idx=find(tmpPks<maxh);

            product = w.*p;
            idx = find(product < th_prd);

            num = length(idx);

            tmpPksX = k * ones(num,1);
            tmpPksY = zeros(num,1);
            tmpPksY(:,1) = tmpLocs(idx);

            pksCell{k,1} = [tmpPksX tmpPksY];

        end

        % pkDots_max = vertcat(pts_max.peakCells{:});
        pkDots_max = vertcat(pksCell{:});

        w_prl = origWidth; % 平行四辺形の高さ

        % fitGroove()を使って、溝1本分の形状データを抽出する
        % local maximum method
        if isempty(grooveSelection)
            fig = figure;
            origImg.showImage();
            % fig = createFigure([0 0 6 6]);
            % imshow(img_omitMask,"InitialMagnification","fit");
            hold on;
            scatter(pkDots_max(:,1),pkDots_max(:,2),5,'c','filled');
            % scatter(pks_cnt_intp(:,1),pks_cnt_intp(:,2),5,'c','filled');
            [p1,p2,pksCorCell] = fitGroove(jSegment,fig,p2,w_prl,h_prl,{pkDots_max});
        else
            % 保存済みの点で自動選択するのでfigureは作らない
            [p1,p2,pksCorCell] = fitGroove(jSegment,[],p2,w_prl,h_prl,{pkDots_max}, ...
                P1=grooveSelection.p1(kImgSmall,:), P2=grooveSelection.p2(kImgSmall,:));
        end
        pks_cor = pksCorCell{1};

        allP1(kImgSmall,:) = p1;
        allP2(kImgSmall,:) = p2;

        points_fit = extractGrooveWaveform(pks_cor, p1(2), (1:origD.nCols)', ...
            BinWidth=binWidth, MinPeakHeight=TH_HIST, Tolerance=tol);

        xcoords{kImgSmall,1} = points_fit(:,1);
        ycoords{kImgSmall,1} = points_fit(:,2);

        %}

        % データの保存
        allImg(kImgSmall) = origImg;
        allOrigD(kImgSmall) = origD;
        allPts_max_8xD(kImgSmall) = pts_max;

    end % for jSegment=1:NUM_SEGMENTS
end % for iImg = 1:NUM_IMAGES


%%
y_comb_max = vertcat(ycoords{:}); % 平均を引く前の1周分のy座標（保存用）

figure;
plot(y_comb_max);hold on;axis tight;
title("$y$ coordinates (original)");
xlabel("$x$");ylabel("$y$");

num_samples = length(y_comb_max);
fs = round(num_samples /(60/78));
tidx = (1:num_samples)'/fs;


y_mean0_max = y_comb_max;
y_mean0_max = y_mean0_max - mean(y_mean0_max);

amp_max = y_mean0_max / (tol/2);
% y_raw_max = max(abs(y_comb_raw));
% amp_raw = y_comb_raw / y_raw_max;

figure;plot(tidx,amp_max);
title("amplitude (photoshop-localMax)");xlabel("Time [s]");ylabel("$y$");
axis tight;ylim([-1 1]);

origMaxAudio = AudioData("audio (photoshop-localMax)",amp_max,fs);

fig = figure;origMaxAudio.plotWaveform();
saveas(fig,dir+origMaxAudio.filename+"_amp","fig");saveas(fig,dir+origMaxAudio.filename+"_amp","png");close;

fig = figure;origMaxAudio.plotFFT();
saveas(fig,dir+origMaxAudio.filename+"_fft","fig");saveas(fig,dir+origMaxAudio.filename+"_fft","png");close;

fig = figure;origMaxAudio.plotSpectrogram(8192);
saveas(fig,dir+origMaxAudio.filename+"_stft","fig");saveas(fig,dir+origMaxAudio.filename+"_stft","png");close;

origMaxAudio.saveAudio(dir);



%%
% cycleCondition.mより
% REQUIRED = ["Upsampling","Date","SaveDir", ...
        % "LMask","ThHist","DThresh","WTh","Tol","BinWidth","HPrl"];

cond = cycleConditions(runCond, Date=date, SaveDir=dir, ExperimentDir=expDir, ...
    Filenames=filenames, ScriptName="photoshop_localMax_1cycle", Note="use_super-zoom");

res_max = cycleMethodResult("localMax", allPts_max_8xD,xcoords,ycoords,y_comb_max,origMaxAudio);


matPath = saveCycleResult(cond, allImg, res_max, ...
    GrooveSelection=struct('p1',allP1,'p2',allP2));
