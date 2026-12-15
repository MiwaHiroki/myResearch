% wideImageWaveformSpectrogram.m
% 進捗報告用。issue #40 の素材 M2（ユーザーの直し、2026-12-13。12/08 の進捗報告の作り直し）。
% 31周分（87周目の外側・内側の15本ずつ。72〜102周目）の音声の波形（上）とスペクトログラム（下）を、
% 時間軸（横軸）をそろえて縦に並べた1枚の図にする。波形で振幅が大きい所（外れ値）が、
% スペクトログラムのどの時刻の縦筋（広い周波数にわたる成分）に当たるかを、1枚の図で見られるようにするため。
% 音声の作り方と、評価が出した wav との照合、スペクトログラムの描き方は scripts/progress/wideImageAudioWide.m
% （素材 M2）と同じである。2つの図の軸の大きさは、図の中の位置（cm）で決めて、確実にそろえる。
% 軸は tiledlayout を使わず、位置を cm で決める（カラーバーを下の図にだけ付け、上の図と時間軸の幅をそろえるため）。
% 元の2枚（waveform_...、spectrogram_...）は残す。
% 評価の実行フォルダは読むだけで、何も保存しない。グリッドは表示しない。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。
% 2026/12/13作成（issue #40）

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
K = 15;                                % 87周目の外側・内側それぞれの本数（31周分）
FIRST_GROOVE_NO = 87;                  % 1本目（自動追跡した溝）の溝の番号
RPM = 78;                              % 回転数 [rpm]（評価と同じ）
AMP_DIV = 1.5;                         % 振幅の正規化（評価と同じ）
WIN_SIZE = 1024;                       % スペクトログラムの窓の長さ
CLIM = [-120 0];                       % スペクトログラムの色の範囲 [dB]
AMP_LIM_STEP = 0.1;                    % 波形の振幅の軸は ±(|振幅| の最大をこの刻みで切り上げた値)。0 を中心に対称にする
OUTLIER_AMP = 1;                       % 外れ値とみなす |振幅| の下限（波形が ±1 を超える所）

% 図の大きさと軸の位置 [cm]（スライドの本文の幅いっぱい、高さは本文の範囲に収まる大きさ）
FIG_SIZE = [24 10];
AX_LEFT = 1.7;                         % 軸の左端（目盛りの数字と軸ラベルの分を空ける）
AX_WIDTH = 19.3;                       % 2つの軸の幅（時間軸をそろえる）。右に、カラーバーとそのラベルの分を空ける
AX_BOTTOM_LOWER = 1.3;                 % 下の図（スペクトログラム）の軸の下端
AX_HEIGHT = 3.6;                       % 2つの軸の高さ
AX_GAP = 0.5;                          % 2つの軸の間 [cm]
CBAR_GAP = 0.4;                        % 軸の右端からカラーバーまでの間 [cm]
CBAR_WIDTH = 0.4;                      % カラーバーの幅 [cm]
LINE_WIDTH = 1;                        % 波形の線の太さ [pt]（データの線）
COLOR_HIST = [0.95 0.45 0];            % ヒストグラムの色（docs/rules/figures.md「色」の、白い背景の表）
OVERWRITE = true;

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds", ...
    "centroid","centroid","hist","histogram");
BOUND = "inclBound";

%% 評価の結果を読んで、音声を作る
mainRoot = findMainRoot(rootFolder);
runDir = fullfile(mainRoot, "results", "multiGroove", RUN_NAME);
if ~isfile(fullfile(runDir, "wideImageGrooves.mat"))
    error("wideImageWaveformSpectrogram:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
photos = S.photosSaved;
numImages = numel(photos);
numSamples = sum(arrayfun(@(p) numel(p.xQuery), photos));   % 1周分
fs = round(numSamples / (60/RPM));
nos = FIRST_GROOVE_NO + (-K:K);
y = cell(numel(nos), numImages);
for iImg = 1:numImages
    for n = 1:numel(nos)
        m = find(photos(iImg).grooveNo == nos(n));
        if isempty(m)
            error("wideImageWaveformSpectrogram:noGroove", "写真%d に溝 %d がありません。", iImg, nos(n));
        end
        y{n,iImg} = photos(iImg).shapes{m}(:,2);
    end
end
yT = y';                 % 列の順（溝ごとに写真1〜8）が再生順になる
yComb = vertcat(yT{:});
amp = (yComb - mean(yComb)) / AMP_DIV;
% 評価が出した wav と比べる（wav は ±1 に切り捨てられ、16 ビットに量子化される）
[w, fsWav] = audioread(fullfile(runDir, "audio_(centroid_method)(original)(wide_hist_" + (2*K+1) + "_cycles).wav"));
err = max(abs(w - max(min(amp, 1), -1)));
if err > 1/2^14 || fsWav ~= fs || numel(w) ~= numel(amp)
    error("wideImageWaveformSpectrogram:wavMismatch", "作った音声が、評価が出した wav と一致しません。");
end
numGrooves = 2*K + 1;
duration = numel(amp) / fs;
fprintf("%d周分：%d サンプル（%.2f 秒）、fs %d Hz、wav との差の最大 %.1e\n", numGrooves, numel(amp), duration, fs, err);
tSample = (1:numel(amp))' / fs;
isOut = abs(amp) > OUTLIER_AMP;
fprintf("|振幅| > %g のサンプル：%d 個、時刻 %s s（最大 |振幅| %.3f）\n", OUTLIER_AMP, nnz(isOut), ...
    mat2str(round(tSample(isOut)', 2)), max(abs(amp)));
ampLim = ceil(max(abs(amp)) / AMP_LIM_STEP) * AMP_LIM_STEP;

%% 図
audio = AudioData("wideImage " + numGrooves + " cycles", amp, fs);
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
yLower = AX_BOTTOM_LOWER;
yUpper = AX_BOTTOM_LOWER + AX_HEIGHT + AX_GAP;
axW = axes(fig, Units="centimeters", InnerPosition=[AX_LEFT yUpper AX_WIDTH AX_HEIGHT]);
axS = axes(fig, Units="centimeters", InnerPosition=[AX_LEFT yLower AX_WIDTH AX_HEIGHT]);

% 上：波形
plot(axW, tSample, amp, Color=COLOR_HIST, LineWidth=LINE_WIDTH);
xlim(axW, [0 duration]);
ylim(axW, [-ampLim ampLim]);
axW.XTickLabel = [];          % 時間軸は下の図にだけ書く
ylabel(axW, "Amplitude");
grid(axW, "off");
axW.Toolbar.Visible = "off";

% 下：スペクトログラム
axes(axS);                    % plotSpectrogram は gca に描く
audio.plotSpectrogram(WIN_SIZE, ShowTitle=false, ShowColorbar=false);
clim(axS, CLIM);
hSurf = findobj(axS, "Type", "Surface");   % mesh の線が見えにくいように、面を色で塗り、線を消す
hSurf.FaceColor = "flat"; hSurf.EdgeColor = "none";
xlim(axS, [0 duration]);      % 波形と同じ時間の範囲にする
grid(axS, "off");
axS.Toolbar.Visible = "off";
c = colorbar(axS);
c.Units = "centimeters";
c.Position = [AX_LEFT + AX_WIDTH + CBAR_GAP, yLower, CBAR_WIDTH, AX_HEIGHT];
c.Label.String = "Magnitude [dB]";
c.Label.Interpreter = "latex";
c.TickLabelInterpreter = "latex";
% 軸の大きさがカラーバーの追加で変わっていないことを確かめる
axS.InnerPosition = [AX_LEFT yLower AX_WIDTH AX_HEIGHT];
if any(abs(axS.InnerPosition([1 3]) - axW.InnerPosition([1 3])) > 1e-6)
    error("wideImageWaveformSpectrogram:alignMismatch", "2つの軸の左端と幅がそろっていません。");
end
linkaxes([axW axS], "x");
title(axW, ["Waveform and spectrogram (" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ",", ...
    LABEL.hist + ", " + numGrooves + " cycles, grooves " + nos(1) + "-" + nos(end) + ")"]);

name = "waveformSpectrogram_wideImg_origD_" + BOUND + "_centroid_hist_" + numGrooves + "cyc_grooveNo" + nos(1) + "-" + nos(end);
fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, name, Overwrite=OVERWRITE);
close(fig);
fprintf("保存：%s\n図の出力先：%s\n", name, saveDir);


%% ローカル関数
function mainRoot = findMainRoot(rootFolder)
% worktree には results/multiGroove/ が無いので、その上のメインのチェックアウトを返す
    mainRoot = rootFolder;
    if ~isfolder(fullfile(rootFolder, "results", "multiGroove"))
        cut = strfind(rootFolder, fullfile(".claude", "worktrees"));
        if ~isempty(cut)
            mainRoot = extractBefore(rootFolder, cut(1));
        end
    end
end
