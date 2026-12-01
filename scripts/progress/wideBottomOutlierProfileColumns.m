% wideBottomOutlierProfileColumns.m
% 進捗報告用（12/08 のスライドの試行）。issue #35 の素材 M3（暗度の分布）を補う図。
% M3（darknessProfile_origD_inclBound_centroid_1014_img8_715-716ms）で暗度の分布を描いた3列
% （x=1861・1862・1865）が、写真の上でどこにあるかを示すため、1014 の写真8の切り出しに、
% その3列の位置を、M3 の折れ線と同じ色の縦線で重ねて、results/figures/progress/grooveBottomDetection/ に保存する。
% 切り出しは正方形で、y=280〜295（M3 の横軸と同じ範囲）、x は X_CENTER を中心に同じ幅にする（ユーザーの指定）。
% 縦線は列の位置を示す補助の線なので、図の種類は写真そのもの（image）とする（docs/rules/figures.md）。
% experiments/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること。reconstructImage で読み直す）。
% 2026/12/01作成
% 2026/12/01 スライドで M3 の図と並べるため、図の大きさを 12×12 cm から 6×6.5 cm にし、タイトルを2行に
%            分けて、OVERWRITE=true で作り直した

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATE = "2026-1014";     % 読み込む結果の日付（experiments/<DATE>/）。写真の条件と時刻の計算に使う
DATE_MMDD = extractAfter(DATE, "-");
RESULT_FILE = "cycleResult_origD_track_" + DATE + ".mat";
I_IMG = 8;              % 写真の番号
PROFILE_X = [1861 1862 1865]; % M3 で暗度の分布を描いた列（写真の中の px）。この順に MATLAB の既定の色を使う（M3 と同じ）
Y_RANGE = [280 295];    % 表示する y の範囲 [px]（M3 の横軸と同じ）
X_CENTER = 1863;        % 表示する x の中心 [px]（ユーザーの指定）
FIG_SIZE = [6 6.5];     % 図の大きさ [cm]（スライドで M3 の図の下に並べたとき、文字が M3 と同じくらいになる大きさ）
FONT_SIZE = 9;          % 目盛りの文字 [pt]（MATLAB の既定）
LINE_WIDTH_AUX = 1;     % 列を示す縦線の太さ [pt]
LEGEND_LOCATION = "northeast";
OVERWRITE = false;      % 同じ名前の図を上書きするか（作り直すときだけ true にする）

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);

%% 読み込み
result = loadCycleResult(fullfile(experimentDir(rootFolder, DATE, Create=false), RESULT_FILE));
cond = result.conditions;
trk = result.grooveSelection.tracking;
imgs = reconstructImage(cond, I_IMG);
photoImg = [imgs.img];

% 名前・タイトルの時間の範囲（scripts/progress/wideBottomOutlier.m の M3 と同じ求め方）
counts = cellfun(@numel, trk.yAbsCnt);
fs = result.centroid.audio.fs;
toMs = @(x) (sum(counts(1:I_IMG-1)) + x)/fs*1e3;
msRange = [floor(toMs(min(PROFILE_X))), max(ceil(toMs(max(PROFILE_X))), floor(toMs(min(PROFILE_X))) + 1)];

%% 図
halfSide = diff(Y_RANGE)/2 + 0.5;          % 正方形の一辺の半分（画素の端から端まで）
xLim = X_CENTER + [-halfSide halfSide];
yLim = Y_RANGE + [-0.5 0.5];
xr = floor(xLim(1)) : ceil(xLim(2));
yr = Y_RANGE(1) : Y_RANGE(2);

fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
ax = axes(fig);
imagesc(ax, photoImg(yr, xr), XData=xr([1 end]), YData=yr([1 end]));
colormap(ax, gray); clim(ax, [0 255]);    % 撮影画像の表示範囲は [0 255] に固定する
axis(ax, "image");
xlim(ax, xLim); ylim(ax, yLim);
ax.FontSize = FONT_SIZE;
hold(ax, "on");
colors = ax.ColorOrder;
h = gobjects(numel(PROFILE_X), 1);
for k = 1:numel(PROFILE_X)
    h(k) = xline(ax, PROFILE_X(k), "-", Color=colors(k,:), LineWidth=LINE_WIDTH_AUX);
end
hold(ax, "off");
xlabel(ax, "$x$ [px]"); ylabel(ax, "$y$ [px]");
title(ax, ["Image", "(data " + DATE_MMDD + ", photo " + I_IMG + sprintf(", %d-%d ms)", msRange)]);  % 図の幅に収まらないので2行に分ける
legend(ax, h, "$x$ = " + PROFILE_X, Location=LEGEND_LOCATION, FontSize=FONT_SIZE*0.9);
ax.Toolbar.Visible = "off";

fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, "image_" + DATE_MMDD + "_img" + I_IMG + sprintf("_%d-%dms", msRange), Overwrite=OVERWRITE);
close(fig);
