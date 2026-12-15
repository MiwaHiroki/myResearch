% wideImageAudio.m
% 進捗報告用。issue #40 の素材 M2。
% 広い範囲の画像（data/pictures/1111/wide/）から、87周目の外側・内側の K 本ずつ（11・21・31周分）の溝を
% ヒストグラムで取り出して作った音声の、全区間の波形とスペクトログラムを作り、
% results/figures/progress/multiGroove/ に保存する。スライドで、同じ周回数の波形とスペクトログラムを
% 横に並べるので、2つは同じ大きさ（FIG_SIZE）にする。3つの周回数で、スペクトログラムの色の範囲
% （CLIM）と波形の振幅の範囲をそろえる。
% 評価スクリプト scripts/evaluation/multiGroove/evaluateWideImageGrooves.m が 2026-12-02 に
% results/multiGroove/2026-1202_wideImage_2/ に出した同じ内容の図（waveform_wideImg_origD_inclBound_centroid_hist_<N>cyc、
% spectrogram_...）は、体裁（大きさ、色、タイトル）が進捗報告用に合っていないので、写さずに作り直した。
% 音声は、評価スクリプトが実行フォルダの wideImageGrooves.mat に保存した、溝ごとのデトレンド後の y（shapes）から、
% 評価スクリプトと同じ式（溝の番号の順、写真1〜8の順につなぎ、平均を引いて AMP_DIV で割る）で作る。
% 評価が出した wav（実行フォルダ）と一致する（±1 に切り捨てた値で、16 ビットの量子化誤差の範囲）ことを確かめる。
% 評価スクリプトは変えていない。評価の実行フォルダは読むだけで、何も保存しない（wav も書かない）。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること
%       （worktree で実行するときは、results/ は worktree ごとに別なので、メインのチェックアウトを読む）。
% 2026/12/08作成（issue #40）
% 2026/12/13 カラーバーのラベルの Interpreter を latex にした（ユーザーの決定：文字は必ず LaTeX）。図を作り直した

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
K_VALUES = [5 10 15];                  % 87周目の外側・内側それぞれの本数（11・21・31周分）
FIRST_GROOVE_NO = 87;                  % 1本目（自動追跡した溝）の溝の番号
RPM = 78;                              % 回転数 [rpm]（評価と同じ）
AMP_DIV = 1.5;                         % 振幅の正規化（評価と同じ）
WIN_SIZE = 1024;                       % スペクトログラムの窓の長さ
CLIM = [-120 0];                       % スペクトログラムの色の範囲 [dB]（AudioData.plotSpectrogram と同じ。3つでそろえる）
AMP_LIM_STEP = 0.1;                    % 波形の振幅の軸は ±(3つの |振幅| の最大をこの刻みで切り上げた値)。0 を中心に対称にし、3つでそろえる
FIG_SIZE = [12 8];                     % 図の大きさ [cm]（波形とスペクトログラムは同じ大きさ）
LINE_WIDTH = 1;                        % 波形の線の太さ [pt]（データの線）
COLOR_HIST = [0.95 0.45 0];            % ヒストグラムの色（docs/rules/figures.md「色」の、白い背景の表）
OVERWRITE = true;                      % 同じ名前の図を上書きするか（この issue の素材 M2 の図だけを書く）

THEME = "multiGroove";
saveDir = figureDir(rootFolder, "progress", THEME);

% タイトルの表記（docs/rules/figures.md の語彙表の「表記」の列）
LABEL = struct("wideImg","wide image","origD","original","inclBound","inclusive bounds", ...
    "centroid","centroid","hist","histogram");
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
    error("wideImageAudio:noRun", "評価の実行フォルダがありません：%s", runDir);
end
S = load(fullfile(runDir, "wideImageGrooves.mat"), "photosSaved");
photos = S.photosSaved;
numImages = numel(photos);
numSamples = sum(arrayfun(@(p) numel(p.xQuery), photos));   % 1周分
fs = round(numSamples / (60/RPM));
fprintf("評価の実行フォルダ：%s\n1周分 %d サンプル、fs = %d Hz\n", runDir, numSamples, fs);

%% 音声を作る
AUDIO = struct("k", num2cell(K_VALUES), "amp", [], "nos", []);
for s = 1:numel(K_VALUES)
    k = K_VALUES(s);
    nos = FIRST_GROOVE_NO + (-k:k);
    y = cell(numel(nos), numImages);
    for iImg = 1:numImages
        for n = 1:numel(nos)
            m = find(photos(iImg).grooveNo == nos(n));
            if isempty(m)
                error("wideImageAudio:noGroove", "写真%d に溝 %d がありません。", iImg, nos(n));
            end
            y{n,iImg} = photos(iImg).shapes{m}(:,2);
        end
    end
    yT = y';                 % 列の順（溝ごとに写真1〜8）が再生順になる
    yComb = vertcat(yT{:});
    AUDIO(s).amp = (yComb - mean(yComb)) / AMP_DIV;
    AUDIO(s).nos = nos;
    % 評価が出した wav と比べる（wav は ±1 に切り捨てられ、16 ビットに量子化される）
    wavPath = fullfile(runDir, "audio_(centroid_method)(original)(wide_hist_" + (2*k+1) + "_cycles).wav");
    [w, fsWav] = audioread(wavPath);
    err = max(abs(w - max(min(AUDIO(s).amp, 1), -1)));
    fprintf("k=%d（%d周分）：%d サンプル（%.2f 秒）、|振幅| の最大 %.4f、|振幅| > 1 が %d サンプル、wav との差の最大 %.1e（fs %d）\n", ...
        k, 2*k+1, numel(AUDIO(s).amp), numel(AUDIO(s).amp)/fs, max(abs(AUDIO(s).amp)), nnz(abs(AUDIO(s).amp) > 1), err, fsWav);
    if err > 1/2^14 || fsWav ~= fs || numel(w) ~= numel(AUDIO(s).amp)
        error("wideImageAudio:wavMismatch", "k=%d：作った音声が、評価が出した wav と一致しません。", k);
    end
end
ampLim = ceil(max(arrayfun(@(a) max(abs(a.amp)), AUDIO)) / AMP_LIM_STEP) * AMP_LIM_STEP;
fprintf("振幅の軸：±%.1f\n", ampLim);

%% 図
for s = 1:numel(AUDIO)
    k = AUDIO(s).k;
    numGrooves = 2*k + 1;
    audio = AudioData("wideImage " + numGrooves + " cycles", AUDIO(s).amp, fs);
    nameTail = "wideImg_origD_" + BOUND + "_centroid_hist_" + numGrooves + "cyc_grooveNo" + AUDIO(s).nos(1) + "-" + AUDIO(s).nos(end);
    titleLines = ["(" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ",", ...
        LABEL.hist + ", " + numGrooves + " cycles, grooves " + AUDIO(s).nos(1) + "-" + AUDIO(s).nos(end) + ")"];

    % 波形
    fig = createFigure([0 0 FIG_SIZE]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, 1, Padding="compact");
    ax = nexttile(tl);
    t = (1:numel(audio.signal))' / fs;
    plot(ax, t, audio.signal, Color=COLOR_HIST, LineWidth=LINE_WIDTH);
    xlim(ax, [t(1) t(end)]);
    ylim(ax, [-ampLim ampLim]);
    xlabel(ax, "Time [s]");
    ylabel(ax, "Amplitude");
    title(ax, ["Waveform " + titleLines(1), titleLines(2)]);
    ax.Toolbar.Visible = "off";
    saveAndClose(fig, saveDir, "waveform_" + nameTail, OVERWRITE);

    % スペクトログラム
    fig = createFigure([0 0 FIG_SIZE]);
    fig.Visible = "off";
    tl = tiledlayout(fig, 1, 1, Padding="compact");
    ax = nexttile(tl);   % plotSpectrogram は gca に描くので、先に nexttile を呼ぶ
    audio.plotSpectrogram(WIN_SIZE, ShowTitle=false, ShowColorbar=false);
    clim(ax, CLIM);
    hSurf = findobj(ax, "Type", "Surface");   % mesh の線が見えにくいように、面を色で塗り、線を消す
    hSurf.FaceColor = "flat"; hSurf.EdgeColor = "none";
    c = colorbar(ax);
    c.Layout.Tile = "east";
    c.Label.String = "Magnitude [dB]"; c.Label.Interpreter = "latex";   % カラーバーのラベルは既定では LaTeX にならない
    title(ax, ["Spectrogram " + titleLines(1), titleLines(2)]);
    ax.Toolbar.Visible = "off";
    saveAndClose(fig, saveDir, "spectrogram_" + nameTail, OVERWRITE);
end
fprintf("\n図の出力先：%s\n", saveDir);


%% ローカル関数
function saveAndClose(fig, saveDir, name, overwrite)
% saveFigure で png と fig を保存して閉じる。見えない図のまま fig を保存すると、開いたときにも
% 見えないので、開いたときに見えるようにしておく
    fig.CreateFcn = "set(gcbo,'Visible','on')";
    saveFigure(fig, saveDir, name, Overwrite=overwrite);
    close(fig);
    fprintf("保存：%s\n", name);
end
