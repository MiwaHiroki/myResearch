% wideImageAudioWide.m
% 進捗報告用。issue #40 の素材 M2（ユーザーの直し、2026-12-13）。
% 31周分（87周目の外側・内側の15本ずつ）の音声のスペクトログラムを、横幅を広げて作り直す。
% 12 cm 幅では、23.85 秒の時間が圧縮されて見えるためである。同じ名前の図（素材 M2 の31周分）に上書きする。
% 音声の作り方、wav との照合、スペクトログラムの描き方は scripts/progress/wideImageAudio.m と同じで、
% 図の大きさ（FIG_SIZE）だけが違う。11・21周分の図は作り直さない。
% 評価の実行フォルダは読むだけで、何も保存しない。グリッドは表示しない。
%
% 前提：Research.prj を開いていること。評価の実行フォルダ results/multiGroove/<RUN_NAME>/ があること。
% 2026/12/13作成（issue #40）
% 2026/12/13（2回目）カラーバーのラベルの Interpreter を latex にした（ユーザーの決定：文字は必ず LaTeX）。図を作り直した

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
RUN_NAME = "2026-1202_wideImage_2";   % 読む評価の実行フォルダ（results/multiGroove/<RUN_NAME>/）
K_VALUES = 15;                         % 87周目の外側・内側それぞれの本数（31周分）
FIRST_GROOVE_NO = 87;                  % 1本目（自動追跡した溝）の溝の番号
RPM = 78;                              % 回転数 [rpm]（評価と同じ）
AMP_DIV = 1.5;                         % 振幅の正規化（評価と同じ）
WIN_SIZE = 1024;                       % スペクトログラムの窓の長さ
CLIM = [-120 0];                       % スペクトログラムの色の範囲 [dB]（AudioData.plotSpectrogram と同じ。素材 M2 の11・21周分と同じ）
FIG_SIZE = [24 8];                     % 図の大きさ [cm]（素材 M2 の 12 × 8 cm の横幅を2倍にした）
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
    error("wideImageAudioWide:noRun", "評価の実行フォルダがありません：%s", runDir);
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
                error("wideImageAudioWide:noGroove", "写真%d に溝 %d がありません。", iImg, nos(n));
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
        error("wideImageAudioWide:wavMismatch", "k=%d：作った音声が、評価が出した wav と一致しません。", k);
    end
end

%% 図
for s = 1:numel(AUDIO)
    k = AUDIO(s).k;
    numGrooves = 2*k + 1;
    audio = AudioData("wideImage " + numGrooves + " cycles", AUDIO(s).amp, fs);
    nameTail = "wideImg_origD_" + BOUND + "_centroid_hist_" + numGrooves + "cyc_grooveNo" + AUDIO(s).nos(1) + "-" + AUDIO(s).nos(end);
    titleLines = ["(" + LABEL.wideImg + ", " + LABEL.origD + ", " + LABEL.(BOUND) + ", " + LABEL.centroid + ",", ...
        LABEL.hist + ", " + numGrooves + " cycles, grooves " + AUDIO(s).nos(1) + "-" + AUDIO(s).nos(end) + ")"];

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
    grid(ax, "off");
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
