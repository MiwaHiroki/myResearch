# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

MATLAB project for restoring audio from photographs of an SP (78rpm) record surface. It reads the groove-bottom y-coordinate from column-wise "darkness" of the disc image, chains one revolution together into a waveform, and writes a wav. `README.md` (Japanese) is the authoritative description of the processing pipeline, the `src/` classes/functions, and each `scripts/` entry — read it before making pipeline changes rather than re-deriving intent from code.

## Commands

Run all unit tests (from project root or `test/`):

```matlab
cd test
results = runAllTests;   % discovers test/unit/*Test.m via TestSuite.fromFolder
```

Run a single test class or method:

```matlab
runtests('test/unit/DarknessMapTest.m')
runtests('test/unit/DarknessMapTest.m', 'ProcedureName', 'testConstructorComputesDMat')
```

Tests do **not** need a manual `addpath` — each test class adds `src/` in its `TestClassSetup` via `PathFixture`.

CI: `.github/workflows/matlab-tests.yml` (GitHub Actions) runs `runAllTests` + `assertSuccess` on every PR and every push to `master` (changes touching only `docs/**` or `*.md` are skipped). It uses MATLAB R2024b on `ubuntu-24.04` with only Signal Processing Toolbox, and has no `data/`/`experiments/` — so tests must stay synthetic-data-only and Linux-safe (exact file-name case, no Windows paths).

An installed MATLAB is available through the `mcp__matlab__*` tools (static analysis, running scripts/tests). MATLAB is visible to the user and figures render in its UI; prefer these tools over asking the user to run code by hand.

## Working conventions

- **Claude（メインセッション・サブエージェントとも）は `docs/rules/` のルールに従う。**
  - [`docs/rules/coding.md`](docs/rules/coding.md): プログラムの書き方（命名、構造、引数、コメント、テスト、確認）
  - [`docs/rules/data.md`](docs/rules/data.md): 生データ（`data/`・`experiments/` 配下のすべてのファイル）の扱い、MATLABの実行
  - [`docs/rules/communication.md`](docs/rules/communication.md): ユーザーへの質問の仕方、受け渡しファイル、報告の書き方
  - [`docs/rules/evaluation.md`](docs/rules/evaluation.md): 手法の評価の方法（溝形状の比べ方、正解の考え方、合格基準、受け入れテスト・評価スクリプトの置き場所）
  - [`docs/rules/explanation.md`](docs/rules/explanation.md): 結果の説明の仕方（結果は図を付けて説明する、図のつながりの順、数値と図の役割、手法の比べ方、図の載せ方と「図の一覧」、計画・評価基準・報告での図の使い方）
  - [`docs/rules/figures.md`](docs/rules/figures.md): 図の置き場所・ファイル名・タイトル・凡例・軸ラベル、スライド用・原稿用の図の大きさと保存（ファイル名とタイトルの語は語彙表から選ぶ）
  - [`docs/rules/slides.md`](docs/rules/slides.md): 進捗報告のスライド（Typst）の中身の決まり（論点、スライドの種類、説明の順と流れ、文言と数値、表と図の選び方、強調の図形、確かめること）。`.typ` の書き方は `.claude/agents/slide-writer.md`
  - [`docs/rules/writing.md`](docs/rules/writing.md): 文章の書き方（文、番号の付け方、箇条書きのまとめ方）。文書・報告のすべてに効くので、毎回読み込む。ユーザーから文章の書き方を指摘されたら、このファイルに書き足す。読み込み： @docs/rules/writing.md
  - [`docs/rules/wording.md`](docs/rules/wording.md): 言い換え表（不自然だと指摘された語とその直し方）。個々の語の指摘はこの表に足す。サブエージェントが文書を書き終えたら、main は推敲のエージェント `proofreader`（`.claude/agents/proofreader.md`）にその文書の日本語を直させる（`writing.md` の「推敲」）
- **Open `Research.prj` first.** Scripts assume the MATLAB project is loaded and resolve paths from the project root:
  ```matlab
  proj = currentProject();
  rootFolder = proj.RootFolder;
  ```
  Base all path construction on `rootFolder`; do not hard-code absolute paths.
- **`scripts/` are interactive, with an unattended escape hatch.** The `fitGroove` step calls `ginput` to have the user click the groove center with the mouse — these scripts cannot run fully unattended *unless* a previous `cycleResult_*.mat`'s `grooveSelection.p1`/`.p2` is replayed (see the `fitGroove` architecture note below), in which case `ginput` and figure creation are both skipped.
- Experiment outputs go to a run folder `results/<experiment>/<YYYY-MMDD>[_<label>]/`, created (with a `runInfo.json` run record) via `resultDir(rootFolder, EXPERIMENT_NAME, date, runConditions(...), Label=LABEL)`; scripts keep `date = "YYYY-MMDD"` and the runner fills in the run date. Finished figures go to `figureDir(rootFolder, purpose, name)` (`results/figures/progress/<theme>/` or `results/figures/<venue>/{slides,paper}/`). Experiment names and the run-record fields are listed in README "結果の置き場所と実行記録" (issue #28).
- `data/` and `results/` are gitignored (`CLAUDE.md` is tracked); input images and generated output are not committed. Exceptions: the スライド用の完成図表 `results/figures/<venue>/slides/` (e.g. `results/figures/202609asj/slides/`) and `results/figures/progress/` are tracked so they can be shared across machines — `results/figures/<venue>/paper/` and everything else under `results/` (run folders, etc.) stays ignored.
- 機械的に確かめられるルールの一部は、hooks（`.claude/settings.json`・`.claude/hooks/`・`.githooks/`）で守らせている。hook に止められたら、別の方法で回り道をせず、理由の文に従う。一覧と目的は [`docs/hooks.md`](docs/hooks.md)。
- git操作（コミットメッセージ・ブランチ・PR・worktreeでの並行作業のルール）は [`docs/git-rules.md`](docs/git-rules.md) を参照。worktree内では`data/`・`experiments/`がメインへのジャンクション（共有）なので、削除・上書きに注意。
- 複数のセッションを worktree で並行して動かすときは [`docs/parallel-sessions.md`](docs/parallel-sessions.md) に従う。作業セッションは始めたらすぐ台帳に登録し、共有ファイルはロックを取ってから変える（取らずに編集するとフックが止める）。master のメインのセッションは、skill `start-work-session`（`/start-work-session`）で作業セッションを始め、skill `coordinate-sessions` で状況確認・マージの判断をする。MATLAB はセッションごとに別々に起動するので、並行して使ってよい。
- タスクはGitHub Issuesで管理している。issueを受け取ったとき・作るときは [`docs/issue-guide.md`](docs/issue-guide.md) の手順に従う（受け取ったら「未決事項」を着手前に確認する。受け渡しフォルダの `follow-ups.md` の案から作ったら、閉じたissueのものでも、その案の状態を更新する）。ラベルごとのひな型は `.github/ISSUE_TEMPLATE/`。段階を分けて進めるissueの受け渡しファイルは `docs/issues/<番号>-<slug>/`（closeしたら `docs/issues/closed/` へ移す。ルールは [`docs/issues/README.md`](docs/issues/README.md)。各issueの `README.md` は「解決のまとめ」「作業履歴」「ファイル一覧」で構成し、作業のたびに作業履歴へ追記する）。計画→評価基準→実装→評価をサブエージェント（`.claude/agents/` の planner・evaluator・implementer）に任せて進め、仕上げで summarizer に「解決のまとめ」を書かせるときは、[`docs/staged-development.md`](docs/staged-development.md) の手順に従う。
- 進捗レポート（数週間に一度、進捗報告のスライドにする前提のまとめ）は `docs/progress/` 配下で自動更新している。状態は `docs/progress/.state.json`（`current_file`/`next_report_date`/`seen_tips`など）で管理し、スケジュールタスク`progress-report-daily`（毎日3時実行、詳細はアプリのスケジュールタスク管理から確認可能）が**全ブランチ（ローカルのブランチとGitHubの`origin/*`）の**コミット履歴を元に追記し、**masterに**コミットする。作業ブランチのコミットもmergeを待たずに、そのコミットの日付の見出しの下に`[ブランチ名]`を付けて書くので、期間ファイルを見ればその期間の作業がすべて分かる（mergeは1行だけ書く）。どこまで読んだかは、前回見た全ブランチの先端`seen_tips`で覚える。作業ブランチをチェックアウト中なら、追跡されているファイルに未コミットの変更が無いときだけ、一時的にmasterへ切り替えてコミットし、元のブランチに戻す。変更があれば、その日は見送って通知する（issue #27）。進捗ログの最新は常にmasterにある（作業ブランチの`docs/progress/`は古いことがある）。進行中の期間ファイル名は`<開始日 YYYY-MMDD>_<次回予定日 MMDD>.md`（`next_report_date`が未定な間は、日付の代わりに文字列`MMDD`をそのまま使い`<開始日>_MMDD.md`とする。`YYYY-MMDD_MMDD`という命名パターンを保ちつつ、未定であることを示すため）。**ユーザーから次回の進捗報告・打ち合わせ予定日を伝えられたら（Claudeから尋ねた場合に限らず、どのセッションでも）、masterをチェックアウトしているセッションでは、`.state.json`の`next_report_date`を更新し、それに合わせて現在の`current_file`を`git mv`でリネームし、`current_file`の値とファイル先頭の見出しも更新すること。作業ブランチやworktreeのセッションでは自分では変えず、masterをチェックアウトしているセッションで更新する必要があることをユーザーに伝えること**（masterの状態と食い違い、マージのときにぶつかるため）。進捗ファイルへの自動commitの扱いは [`docs/git-rules.md`](docs/git-rules.md) の例外規定を参照。
- 進捗報告のスライドは Typst で `slides/` 配下に作る（テンプレートは `slides/template/progress.typ`、報告ごとのフォルダは `slides/progress/<YYYY-MMDD>/`）。Claude はフォルダ・下書き・PDF を用意し、ユーザーが図と文言を直して Google Drive にアップロードする（Drive と Claude は連携しない）。構成と分担は [`docs/progress-slides.md`](docs/progress-slides.md)、ルールは [`docs/rules/slides.md`](docs/rules/slides.md)、main の手順は skill `make-progress-slides`。`.typ` を書き PDF を確かめるのはエージェント `slide-writer`（`.claude/agents/slide-writer.md`）で、main はスライドの全体像（`outline.md`、slide-writer が書きユーザーが直す）をユーザーに確かめ、指摘を取り次ぐ。PDF は `typst compile --root slides <.typのパス>` で作る。issue の作業中は、スライドの材料になる図と表を、受け渡しフォルダの `progress-material.md`（進捗報告の素材）にためる（手順は skill `progress-material`、MATLAB で作る図はエージェント `illustrator` が作る）。

## Git ブランチの安全確認
- 毎回のコミット前に `git branch --show-current` を実行し、返信の中でブランチ名を明記する。
- 「master/main にコミットして」と言われたら、そこへ直接コミットする。基本的には、頼まれない限り新しいブランチは作らない。
- フィーチャーブランチは最新の master からのみ作る（`git fetch && git switch --no-track -c <name> origin/master`）。`--no-track` は、新しいブランチの上流が `origin/master` にならないようにするために付ける。
- 前回確認したときからブランチが変わっていないと決めつけない。進捗ログの定期タスクや並行する worktree によって、セッション中にブランチが切り替わったり master が進んだりすることがある。


## MATLAB の規約
- フォルダを MATLAB プロジェクトの恒久パスに追加しない。各スクリプトが必要なフォルダを `addpath` する。
- 定数は UPPER_SNAKE_CASE（例：`W_TH`）。変数は camelCase で、`iImg` のようなインデックス接頭辞を付ける。
- 図の置き場所・名前・大きさは [`docs/rules/figures.md`](docs/rules/figures.md) に従う。図を変更したら、MATLAB MCP 経由でスクリプトを実行し、書き出した PNG を目視で確認する（凡例とマーカーの重なりも含む）。
- MATLAB プロジェクトが閉じていたら、スクリプトを実行する前に開き直す。
- scripts/ の現行の命名規則に従い、新しいスクリプトに名前を付ける前に既存ファイルを確認する。

## Windows／自動化の環境
- シェルは Bash ではなく PowerShell であることが多い。無人の定期タスク用に許可ルールを書くときは、`Bash(...)` と `PowerShell(...)` の両方の形と、使われるすべてのフラグの変種（例：`git commit -q`、`git commit -m`）をカバーする。
- 無人ルーチンを「完了」とする前に、実際に試し実行して承認プロンプトが 1 つも出ないことを確認する。
- 日本語を含む `gh issue create`／`gh pr create` では、本文を UTF-8（BOM なし）のファイルに書き出して `--body-file` を使う。ヒアドキュメントは使わない。

## 計画と説明
- 結論を先に述べ、詳細はその後に書く。
- 実装計画では、各手順の目的を説明し、新しく導入する記号や変数はすべて初出時に定義する。
- バグや NaN が起きる理由を述べる前に、コードで確認する。推測で答えない。
- 返答は日本語か英語のみ。それ以外の言語は使わない。


## Architecture notes

- **Value classes, not handles — and no inheritance.** `src/` classes (`ImageData`, `DarknessMap`, `GrooveExtractor`, `GroovePointCloud`, `AudioData`) are plain `classdef` value types with no common base class. Transform methods return a modified copy (e.g. `newObj = dResample(obj,p,q)`, `obj = setDiffTF(obj,D_THRESH)`); reassign the result — mutating in place does nothing. Constructors are written to accept zero args so arrays can be preallocated (`allImg(N,1) = ImageData()`). An abstract `MediaData` base class used to exist but was never inherited from; it now sits unused in `src/archive/MediaData.m` (its test moved to `test/archive/`) — do not reintroduce inheritance without a reason.
- **`DarknessMap` holds the darkness matrix; `GrooveExtractor` finds groove bottoms in it.** `DarknessMap` holds `dMat = 1 - img/255` and handles upsampling/display: `dResample`/`dInterp` (upsampling) → `setDiffTF(D_THRESH)` (threshold crossings) → `plotDarknessColumn`. `GrooveExtractor` is a separate value class that consumes a `DarknessMap` instance passed into each call (it does not copy `dMat`, which can reach ~2GB after upsampling): `findThresholdIntervals(map,x)` → `findGrooveBottomIntervals(map,x,firstIdx,lastIdx,WIDTH_THRESH)` (candidate intervals, held in the extractor's own `startIdxCells`/`endIdxCells`) → `extractByCentroid(map,x)` / `extractByLocalMax(map,x)`. Typical call-site idiom:
  ```matlab
  map = DarknessMap(imgData);
  map = map.setDiffTF(D_THRESH);
  extractor = GrooveExtractor(map);
  for x = 1:map.nCols
      [firstIdx,lastIdx] = extractor.findThresholdIntervals(map,x);
      [extractor,~,~,numPeaks] = extractor.findGrooveBottomIntervals(map,x,firstIdx,lastIdx,WIDTH_THRESH);
      centroidY = extractor.extractByCentroid(map,x);
  end
  ```
- **`fitGroove` takes multiple pks datasets and can skip both `ginput` and figure creation.** `fitGroove(jSegment,fig,p2,w,h,pksCell,opts)` fits a straight line to points inside a user- (or replay-) selected parallelogram and detrends every dataset in `pksCell` (e.g. `{pks_max,pks_cnt}`) with that single fit, so centroid and local-max no longer need separate `ginput` clicks per segment. Passing `opts.P1`/`opts.P2` (both) replaces `ginput` with those points *and* skips all figure/plotting calls entirely — pass `fig=[]` in that path. `_1cycle` scripts persist the per-segment `p1`/`p2` via `saveCycleResult(...,GrooveSelection=struct('p1',allP1,'p2',allP2))` and can replay them from `result.grooveSelection` on a later run (see README "溝の選択（fitGroove）"). The old multi-peak-averaging variant lives at `src/archive/fitGroove_multiPeaks.m`, unintegrated.
- **After `fitGroove`, `findGrooveCenter` → `extractGrooveShape` → `detrendGrooveShape` (or the `extractGrooveWaveform` wrapper that chains all three) turn one `fitGroove`-corrected dataset into a single groove's clean y-shape.** `findGrooveCenter(pksCor,prevCenter,BinWidth=...,MinPeakHeight=...)` picks the histogram peak nearest `prevCenter` (typically `p1(2)`); `extractGrooveShape(pksCor,grooveCenter,xQuery,Tolerance=...)` gathers points within `Tolerance` into a NaN-filled array over `xQuery` and fills gaps with `fillmissing` (`ismember`-based, so `xQuery` can be integer or fractional, e.g. `dInterp`'s `QUERY_STEP` grid); `detrendGrooveShape(points,PolyDegree=...)` (default 3) removes a polynomial trend and recenters to zero mean. Most `_1cycle` scripts and `pkCentroid_interp2.m` call `extractGrooveWaveform` directly; `scripts/pkCentroid_resample.m` only needs the sparse pre-`fillmissing` point cloud, so it calls `findGrooveCenter` alone and keeps its own inline tolerance filter.
- **`scripts/grooveTrack_1cycle.m` replaces `fitGroove` → `extractGrooveWaveform` with per-photo automatic tracking (issue #25).** For each of the 8 photos (10 segments each), `mergeSegmentPoints(ptsArray,QueryStep=...)` concatenates the segments' `GroovePointCloud` points into one `[x y]` array (x shifted by cumulative segment widths) and returns the photo's `xQuery` and per-segment `counts`; `trackGroove(pks,seed,xQuery,...)` starts from one click (`seed`) at the left edge — the script uses only the click's y and pins the seed's x to the photo's first column (`seed = [xQuery(1), y]`, mirroring `fitGroove`'s `[1, p1(2)]`, also when replaying saved seeds/`p1`) so the click's x cannot change the start column — and tracks that groove column by column in both directions (line fit over the last `FitLength` px of accepted points, nearest point within `Tolerance`), returning the gap-filled y over `xQuery`, a `found` mask and `info`; `detrendTrackedShape(points,PolyDegree=9)` removes a polynomial fitted over the whole photo (`polyfit` `[p,S,mu]` form) and recenters to zero mean; the result is split back into the usual 80×1 `ycoords` with `mat2cell(...,counts)`. All length parameters are in original-image px (not columns) so the same values work for `dInterp`'s fractional grid. Clicks are saved as `grooveSelection.seeds` (8×2) alongside `method="tracking"`, `tracking` (params and pre-detrend y), and derived 80×2 `p1`/`p2`; `trackingSeeds(grooveSelection,numSegments)` returns seeds from either the new format or an old manual 80×2 `p1`, so `PREV_RESULT_PATH` can replay either without `ginput`. Only the non-upsampled (`origD`) path is implemented so far. See README "溝の自動追跡（trackGroove）".
- **`scripts/grooveHist_Ncycle.m` extends that to N grooves (= N revolutions) from the same one click per photo (issue #30).** `extractMultiGroove(pks,seed,xQuery,numGrooves,...)` tracks groove 1 exactly as above, takes `detrendTrackedShape`'s second output `trend` (`.p/.S/.mu/.degree`), subtracts it from all of the photo's points, and `findGrooveCenters` picks the histogram peak nearest y=0 plus the next N−1 peaks toward **smaller y (= inner grooves)**; `extractGrooveBands` takes points within ±`BandTolerance` of each peak (nearest point wins per column), interpolates in original-image y, and every groove gets its own 9th-order `detrendTrackedShape`. The peak threshold is a ratio of the column count (`MinPeakRatio`), not a point count. Shapes go into an 8×N cell (`shapes{i,j}` = photo i, groove j) and are saved as **80×N `ycoords`/`xcoords`** (`cycleMethodResult` accepts `TOTAL_SEGMENTS×N`; `pts` stays 80×1); `vertcat(ycoords{:})` is playback order (groove j photo 8 is followed by groove j+1 photo 1), and linear `ycoords{k}` for k≤80 is the first revolution — code that assumes `numel(ycoords)==80` does not work on these files. Extra parameters/results live in `grooveSelection.multiGroove`. `scripts/grooveTrack_Ncycle.m` builds the reference data by clicking N grooves per photo and tracking each separately. See README "複数本の溝の抽出（N周分）".
- **`scaleFactor` scaling is load-bearing.** After resample/interp, `scaleFactor.row` is the vertical (across-groove) scale factor. Extracted y-coordinates are mapped back to original image space with `(idx - 1) / scaleFactor.row + 1`. Any new detection method must apply the same inverse scaling.
- **Two detection methods × two upsampling methods.** Centroid vs. local-max, and resample vs. interp2, are compared throughout — most `scripts/` exist to run some subset of that 2×2 matrix. `_1cycle` scripts produce a full revolution of audio; the non-`1cycle` ones inspect a single image segment.
- One record image = 8 photos × 10 horizontal splits = 80 segments; scripts iterate `TOTAL_SEGMENTS = 80`.
- `scripts/archive/`, `src/archive/`, and `test/archive/` hold superseded code kept for reference (not wired into the live pipeline; `checkStaticAnalysis` skips any `archive` folder and `runAllTests` only scans `test/unit/`); `scripts/evaluation/stylus/` compares the restored audio against a physical stylus playback.
