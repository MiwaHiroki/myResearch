% wideBottomOutlierDarkness3d.m
% 進捗報告用（12/08 のスライドの試行）。issue #35 の素材 M3（暗度の分布）を補う図。
% 1014 の写真8、外れ値の付近（x=1855〜1871、y=280〜295）の暗度を waterfall で立体的に表示し、
% M3 で暗度の分布を描いた3列（x=1861・1862・1865）を M3 と同じ色の線で、しきい値 D_th を不透明寄りの
% 半透明の面で、各列の溝底点（重心）を列の方向にたどった黒の線で重ねて、
% results/figures/progress/grooveBottomDetection/ に保存する。
% 表示の仕方は、ユーザーが選んだモックアップの案E（temp/darkness3d-mockup/makeDarkness3dMockups.m）による。
% waterfall は各線の両端に Z の最小値まで落ちる「裾」を足すので、scripts/paper/202609asj/fig4_darkness3dComparison.m
% と同じく、y を Y_PAD だけ広くして渡し、裾を表示範囲の外に出して axes のクリップで消す。
% 重心は、各列で、自動追跡で選んだ y（デトレンド前）を含む、暗度が D_th 以上の行の連なり（溝底区間）の、
% 暗度で重み付けした y の平均とする。点を採れた列では、保存した追跡の y と一致することを確かめる。
% 保存した結果は幅の上限 8（変更前）で作ったものである。experiments/ は読むだけで、何も保存しない。
%
% 前提：Research.prj を開いていること（撮影画像が MATLAB のパス上にあること。reconstructImage で読み直す）。
% 2026/12/01作成
% 2026/12/02 ユーザーの指定で、写真に重ねた図と対応させるため、溝底点（重心）とそれを結ぶ線を黒から緑にし、
%            凡例を tracking にした。OVERWRITE=true で作り直した
% 2026/12/03 ユーザーの決定（docs/rules/figures.md の「色」の「暗度を3次元で描く図」）で、カラーバーを付け、
%            表示範囲（c.Limits）を暗度の軸の範囲（Z_LIM）に合わせた。溝底点の色は自動追跡の green（COLOR_SEL。
%            前と同じ）。3列の線の色は、MATLAB の既定の色の順番に任せず、同じ値を COLOR_COLUMNS にした
%            （値は前と同じ。wideBottomOutlier.m の M3、wideBottomOutlierRangeColumns.m の縦線と同じ）。
%            OVERWRITE=true で作り直した。色とカラーバーの追加以外は変えていない

setDefaultIntrpr();
proj = currentProject();
rootFolder = proj.RootFolder;

%% パラメータ
DATE = "2026-1014";     % 読み込む結果の日付（experiments/<DATE>/）
DATE_MMDD = extractAfter(DATE, "-");
UPSAMPLING = "origD"; BOUND = "inclBound"; METHOD = "centroid"; SELECTION = "track";  % 名前の条件（語彙表の語）
I_IMG = 8;              % 写真の番号
X_RANGE = [1855 1871];  % 表示する x の範囲 [px]
Y_RANGE = [280 295];    % 表示する y の範囲 [px]（M3 の横軸と同じ）
PROFILE_X = [1861 1862 1865]; % M3 で暗度の分布を描いた列。この順に COLOR_COLUMNS の色を使う（M3 と同じ）
Z_LIM = [0.3 0.8];      % 暗度の軸の範囲
AZ = 20; EL = 40;       % 視点（ユーザーの指定）
Y_PAD = 2;              % waterfall の裾を表示範囲の外に出すため、y の外側に余分に渡す幅 [px]
PLANE_ALPHA = 0.7;      % しきい値の面の不透明度（不透明寄りの半透明。ユーザーの指定）
FIG_SIZE = [12 11];     % 図の大きさ [cm]
FONT_SIZE = 9;          % 目盛りの文字 [pt]（MATLAB の既定）
LINE_WIDTH_DATA = 1.5;  % 3列の線と重心の線の太さ [pt]
MARKER_SIZE = 3;        % 3列の点の大きさ（plot の MarkerSize。塗りつぶす）
COLOR_SEL = "green";    % 溝底点（重心）とそれを結ぶ線の色。自動追跡の色（docs/rules/figures.md の「色」の、写真の上の表）。
                        % 写真に重ねた図（wideBottomOutlierRangeColumns.m）の溝底点と同じ
COLOR_COLUMNS = [0 0.447 0.741; 0.85 0.325 0.098; 0.929 0.694 0.125];  % 3列の線の色（PROFILE_X の順。表に無い。
                        % MATLAB の既定の最初の3色。wideBottomOutlier.m の M3、wideBottomOutlierRangeColumns.m と同じ）
LEGEND_LOCATION = "northeast";
OVERWRITE = false;    % 同じ名前の図を上書きするか（作り直すときだけ true にする）

THEME = "grooveBottomDetection";
saveDir = figureDir(rootFolder, "progress", THEME);
LABEL = struct("origD", "original", "inclBound", "inclusive bounds", "centroid", "centroid", "track", "tracking");

%% 読み込み
result = loadCycleResult(fullfile(experimentDir(rootFolder, DATE, Create=false), ...
    "cycleResult_" + UPSAMPLING + "_" + SELECTION + "_" + DATE + ".mat"));
cond = result.conditions;
trk = result.grooveSelection.tracking;
yAbs = trk.yAbsCnt{I_IMG};
found = trk.foundCnt{I_IMG};
imgs = reconstructImage(cond, I_IMG);
D = 1 - double([imgs.img])/255;   % DarknessMap.dMat と同じ式（高解像度化しない）
dTh = cond.dThresh;

counts = cellfun(@numel, trk.yAbsCnt);
fs = result.(METHOD).audio.fs;
toMs = @(x) (sum(counts(1:I_IMG-1)) + x)/fs*1e3;
msRange = [floor(toMs(min(PROFILE_X))), max(ceil(toMs(max(PROFILE_X))), floor(toMs(min(PROFILE_X))) + 1)];

%% 各列の溝底区間と重心
xs = X_RANGE(1):X_RANGE(2);
ys = (Y_RANGE(1):Y_RANGE(2))';
nX = numel(xs);
cen = NaN(1, nX);
for k = 1:nX
    col = D(:, xs(k));
    y0 = round(yAbs(xs(k)));
    if col(y0) < dTh
        continue
    end
    a = y0; while col(a-1) >= dTh, a = a - 1; end
    b = y0; while col(b+1) >= dTh, b = b + 1; end
    r = (a:b)';
    cen(k) = sum(r.*col(r))/sum(col(r));
end
isFound = found(xs)';
errCen = max(abs(cen(isFound) - yAbs(xs(isFound))'));
fprintf("点を採れた %d 列で、求めた重心と保存した追跡の y の差の最大 %.1e\n", nnz(isFound), errCen);
if any(isnan(cen)) || errCen > 1e-9
    error("wideBottomOutlierDarkness3d:centroidMismatch", "求めた重心が、保存した追跡の y と合いません。");
end
dCen = arrayfun(@(k) interp1(ys, D(ys, xs(k)), cen(k)), 1:nX);
disp(table(xs', cen', 'VariableNames', ["x", "centroid"]));

%% 図
ysPad = (Y_RANGE(1)-Y_PAD : Y_RANGE(2)+Y_PAD)';
fig = createFigure([0 0 FIG_SIZE]);
fig.Visible = "off";
ax = axes(fig);
hold(ax, "on");
% waterfall(X,Y,Z) は size(Z)=[numel(Y) numel(X)] なので転置する。第1軸が y、第2軸が x になる
p = waterfall(ax, ysPad', xs', D(ysPad, xs)', Marker=".");
p.MarkerSize = 4;
colormap(ax, flipud(gray)); clim(ax, [0 1]);
colors = COLOR_COLUMNS;
h = gobjects(0,1);
for j = 1:numel(PROFILE_X)
    x = PROFILE_X(j);
    h(end+1) = plot3(ax, ys, repmat(x, size(ys)), D(ys, x), "-o", Color=colors(j,:), ...
        LineWidth=LINE_WIDTH_DATA, MarkerSize=MARKER_SIZE, MarkerFaceColor=colors(j,:)); %#ok<SAGROW>
end
h(end+1) = plot3(ax, cen, xs, dCen, "-o", Color=COLOR_SEL, LineWidth=LINE_WIDTH_DATA, MarkerSize=4, MarkerFaceColor=COLOR_SEL);
h(end+1) = patch(ax, Y_RANGE([1 2 2 1]), X_RANGE([1 1 2 2]), dTh*[1 1 1 1], "k", ...
    FaceAlpha=PLANE_ALPHA, EdgeColor="k", LineWidth=0.5);
hold(ax, "off");
xlim(ax, Y_RANGE); ylim(ax, X_RANGE); zlim(ax, Z_LIM);
view(ax, AZ, EL);
grid(ax, "on"); box(ax, "on");
ax.FontSize = FONT_SIZE;
c = colorbar(ax); c.Limits = Z_LIM;   % カラーバーには図に出ている暗度の範囲だけを出す（clim は [0 1] のまま）
xlabel(ax, "$y$ [px]"); ylabel(ax, "$x$ [px]"); zlabel(ax, "Darkness $D$");
title(ax, ["Groove on darkness (3D)", "(" + LABEL.(UPSAMPLING) + ", " + LABEL.(BOUND) + ", " + LABEL.(METHOD) + ...
    ", " + LABEL.(SELECTION) + ",", "data " + DATE_MMDD + ", photo " + I_IMG + sprintf(", %d-%d ms)", msRange)]);
legend(ax, h, ["$x$ = " + PROFILE_X, LABEL.(SELECTION),"$D_\mathrm{th}$ = " + dTh], ...
    Location=LEGEND_LOCATION, FontSize=FONT_SIZE*0.9);
ax.Toolbar.Visible = "off";

fig.CreateFcn = "set(gcbo,'Visible','on')";
saveFigure(fig, saveDir, "grooveOnDarkness3d_" + UPSAMPLING + "_" + BOUND + "_" + METHOD + "_" + SELECTION + ...
    "_" + DATE_MMDD + "_img" + I_IMG + sprintf("_%d-%dms", msRange), Overwrite=OVERWRITE);
close(fig);
