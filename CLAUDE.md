# CLAUDE.md

このリポジトリで作業する Claude Code への指示である。すべてのセッションに毎回読み込まれるので、ここには要点とリンクだけを書き、詳しい手順は `docs/` の文書に置く。

## 概要

SPレコード（78回転）の盤面の写真から音声を復元する MATLAB のプロジェクトである。写真の列ごとの「暗さ」から溝底の y 座標を読み取り、1周分をつないで波形にし、wav に書き出す。処理の流れ、`src/` のクラスと関数、`scripts/` の各スクリプトの説明は `README.md` が正である。処理の流れを変えるときは、コードから意図を推し量る前に `README.md` を読む。

## テストと CI

単体テストはすべて次のように実行する。`runAllTests` は `test/unit/` の `*Test.m` を `TestSuite.fromFolder` で集める。

```matlab
cd test
results = runAllTests;
```

1つのテストクラスやメソッドだけを実行するときは `runtests` を使う。

```matlab
runtests('test/unit/DarknessMapTest.m')
runtests('test/unit/DarknessMapTest.m', 'ProcedureName', 'testConstructorComputesDMat')
```

テストのために `addpath` する必要は無い。各テストクラスが `TestClassSetup` の `PathFixture` で `src/` をパスに加える。

CI（`.github/workflows/matlab-tests.yml`、GitHub Actions）は、PR と `master` への push のたびに `runAllTests` と `assertSuccess` を実行する。`docs/**`・`*.md`・`slides/**` だけの変更では動かない。CI の環境は `ubuntu-24.04` の MATLAB R2024b で、ツールボックスは Signal Processing Toolbox だけである。`data/` と `experiments/` も無い。そのため、テストは合成データだけを使い、Linux でも動くように書く（ファイル名の大文字・小文字を正確に書き、Windows のパスを使わない）。

インストール済みの MATLAB を `mcp__matlab__*` のツールで使える（静的解析、スクリプトとテストの実行）。MATLAB の画面はユーザーにも見えていて、図はその画面に出る。ユーザーに手で実行してもらう前に、このツールで実行する。

## 守るルール

Claude（メインのセッションもサブエージェントも）は `docs/rules/` のルールに従う。

- [`docs/rules/coding.md`](docs/rules/coding.md)：プログラムの書き方（命名、構造、引数、コメント、テスト、確認）
- [`docs/rules/data.md`](docs/rules/data.md)：生データ（`data/`・`experiments/` の下のすべてのファイル）の扱いと MATLAB の実行
- [`docs/rules/communication.md`](docs/rules/communication.md)：ユーザーへの質問の仕方、受け渡しファイル、報告の書き方
- [`docs/rules/evaluation.md`](docs/rules/evaluation.md)：手法の評価の方法（溝形状の比べ方、正解の考え方、合格基準、受け入れテストと評価スクリプトの置き場所）
- [`docs/rules/explanation.md`](docs/rules/explanation.md)：結果の説明の仕方（結果には図を付ける、図をつなぐ順、数値と図の役割、手法の比べ方、図の載せ方と「図の一覧」、計画・評価基準・報告での図の使い方）
- [`docs/rules/figures.md`](docs/rules/figures.md)：図の置き場所・ファイル名・タイトル・凡例・軸ラベル、スライド用と原稿用の図の大きさと保存（ファイル名とタイトルの語は語彙表から選ぶ）
- [`docs/rules/slides.md`](docs/rules/slides.md)：進捗報告のスライド（Typst）の中身の決まり（論点、スライドの種類、説明の順と流れ、文言と数値、表と図の選び方、強調の図形、確かめること）。`.typ` の書き方は `.claude/agents/slide-writer.md` にある。
- [`docs/rules/writing.md`](docs/rules/writing.md)：文章の書き方（文、番号の付け方、箇条書きのまとめ方）。すべての文書と報告に効くので、毎回読み込む。ユーザーから文章の書き方を指摘されたら、このファイルに書き足す。読み込み：@docs/rules/writing.md
- [`docs/rules/wording.md`](docs/rules/wording.md)：言い換え表（不自然だと指摘された語とその直し方）。個々の語の指摘はこの表に足す。サブエージェントが文書を書き終えたら、main は推敲のエージェント `proofreader`（`.claude/agents/proofreader.md`）にその文書の日本語を直させる（`writing.md` の「推敲」）。

機械的に確かめられるルールの一部は、フック（`.claude/settings.json`・`.claude/hooks/`・`.githooks/`）で守らせている。フックに止められたら別の方法で回り道をせず、示された理由に従う。フックの一覧と目的は [`docs/hooks.md`](docs/hooks.md) にある。

## MATLAB の規約

- **最初に `Research.prj` を開く。** スクリプトは MATLAB プロジェクトが開いていることを前提に、プロジェクトのルートからパスを組み立てる。プロジェクトが閉じていたら、スクリプトを実行する前に開き直す。
  ```matlab
  proj = currentProject();
  rootFolder = proj.RootFolder;
  ```
  パスはすべて `rootFolder` から組み立て、絶対パスを書かない。
- フォルダを MATLAB プロジェクトの恒久的なパスに加えない。各スクリプトが必要なフォルダを `addpath` する。
- 定数は UPPER_SNAKE_CASE（例：`W_TH`）で書く。変数は camelCase で書き、インデックスには `iImg` のような接頭辞を付ける。
- 新しいスクリプトに名前を付ける前に、`scripts/` の今のファイル名を確かめ、その命名規則に合わせる。
- 図の置き場所・名前・大きさは [`docs/rules/figures.md`](docs/rules/figures.md) に従う。図を変えたら、MATLAB のツールでスクリプトを実行し、書き出した PNG を目で確かめる（凡例とマーカーの重なりも含む）。
- `scripts/` の多くは対話的に動く。`fitGroove` の段で `ginput` を呼び、ユーザーが溝の中心をマウスでクリックする。ただし、以前の `cycleResult_*.mat` の `grooveSelection.p1`・`.p2` を渡して再現するときは、`ginput` も図の作成も行わないので、人がいなくても最後まで動く。

## 結果の置き場所と git の追跡

- 実験の出力は実行フォルダ `results/<実験名>/<YYYY-MMDD>[_<説明>]/` に置く。実行フォルダは `resultDir(rootFolder, EXPERIMENT_NAME, date, runConditions(...), Label=LABEL, Purpose=PURPOSE)` で作り、実行記録 `runInfo.json` もこのとき書かれる。スクリプトには `date = "YYYY-MMDD"` と `PURPOSE = ""` のまま置き、実行の前に書き換える。
- 実験の目的は Claude が書く。実験名ごとの目的は README の「実験名の一覧」の「目的」の列に、実行ごとの目的はスクリプトの `PURPOSE` に書く（README の「実験の目的の書き方」）。ユーザーにスクリプトを実行してもらう前に、`PURPOSE` を書いて見せる。
- 完成した図は `figureDir(rootFolder, purpose, name)` が返すフォルダ（`results/figures/progress/<テーマ>/` または `results/figures/<発表名>/{slides,paper}/`）に置く。
- 実験名の一覧と実行記録の項目は、`README.md` の「結果の置き場所と実行記録」にある（issue #28）。
- `data/`・`experiments/`・`results/` は git で追跡しない。ただし、ほかの PC と共有するため、次のものは追跡する。
  - スライド用の完成図 `results/figures/<発表名>/slides/`（例：`results/figures/202609asj/slides/`）と進捗報告用の図 `results/figures/progress/`。原稿用の `results/figures/<発表名>/paper/` と実行フォルダは追跡しない。
  - `.claude/` の下では、サブエージェントの定義 `.claude/agents/`、skill の `.claude/skills/`、共有の設定 `.claude/settings.json`、フックの `.claude/hooks/` だけを追跡する。

## git と並行作業

- git の操作（コミットメッセージ、ブランチ、作業ブランチの取り込み方、PR、worktree）は [`docs/git-rules.md`](docs/git-rules.md) に従う。
- 毎回のコミットの前に `git branch --show-current` を実行し、返信にブランチ名を書く。セッションの途中で、進捗ログの定期タスクや並行する worktree によってブランチが切り替わったり、`master` が進んだりすることがある。前に確かめたときからブランチが変わっていないと決めつけない。
- 小さな変更は `master` に直接コミットしてよい。「master にコミットして」と言われたら、そこへ直接コミットする。複数のファイルにまたがる変更を自律的に行うときは、作業ブランチを切る（詳しくは `git-rules.md` の「ブランチ運用」）。
- 作業ブランチはローカルの `master` から作る。ローカルの `master` には push 前の進捗ログのコミットが毎日入るので、`origin/master` から作ると古くなる。worktree も、メインのチェックアウトの今の `HEAD` から作られる。
- worktree の中では、`data/` と `experiments/` はメインのチェックアウトへのジャンクションで、中身を共有している。消したり上書きしたりしない。
- 複数のセッションを worktree で並行して動かすときは [`docs/parallel-sessions.md`](docs/parallel-sessions.md) に従う。
  - 作業セッションは始めたらすぐ台帳に登録する。共有ファイルはロックを取ってから変える（取らずに編集するとフックが止める）。
  - `master` のメインのセッション（司令塔）は、skill `start-work-session`（`/start-work-session`）で作業セッションを始め、skill `coordinate-sessions` で状況を確かめ、残った worktree を片付ける。
  - マージ、ブランチの削除、セッションのアーカイブは、その作業をした作業セッションがユーザーの指示を受けて行う（`docs/parallel-sessions.md` の「作業セッションの終わり方」）。master の push は司令塔だけが行う。作業セッションは master にマージしたら司令塔に知らせる。作業ブランチの push は作業セッションが行ってよい。
  - MATLAB はセッションごとに別々に起動するので、並行して使ってよい。

## issue と段階的な開発

- タスクは GitHub Issues で管理している。issue を受け取るときと作るときは [`docs/issue-guide.md`](docs/issue-guide.md) の手順に従う。受け取ったら、着手する前に「未決事項」を確かめる。受け渡しフォルダの `follow-ups.md` の案から issue を作ったら、閉じた issue のものでも、その案の状態を書き換える。ラベルごとのひな型は `.github/ISSUE_TEMPLATE/` にある。
- 段階を分けて進める issue の受け渡しファイルは `docs/issues/<番号>-<slug>/` に置き、close したら `docs/issues/closed/` へ移す（ルールは [`docs/issues/README.md`](docs/issues/README.md)）。各 issue の `README.md` は「解決のまとめ」「作業履歴」「ファイル一覧」で構成し、作業のたびに作業履歴へ書き足す。
- 計画→評価基準→実装→評価をサブエージェント（`.claude/agents/` の planner・evaluator・implementer）に任せて進め、仕上げで summarizer に「解決のまとめ」を書かせるときは、[`docs/staged-development.md`](docs/staged-development.md) の手順に従う。

## 進捗ログと進捗報告のスライド

- 進捗ログ（`docs/progress/`）は、スケジュールタスク `progress-report-daily` が毎日、全ブランチのコミット履歴から書き足し、`master` にコミットする。作業ブランチでは `docs/progress/` を変えない。仕組みは [`docs/progress-log.md`](docs/progress-log.md) にあり、自動のコミットの扱いは [`docs/git-rules.md`](docs/git-rules.md) にある。
- **ユーザーから次回の進捗報告や打ち合わせの予定日を伝えられたら**、どのセッションでも [`docs/progress-log.md`](docs/progress-log.md) の「次回の報告日が決まったとき」に従う。`master` をチェックアウトしているセッションは状態ファイルと期間ファイルの名前を更新し、作業ブランチや worktree のセッションは自分では変えずに、`master` のセッションで更新する必要があることをユーザーに伝える。
- 進捗報告のスライドは Typst で `slides/` の下に作る。テンプレートは `slides/template/progress.typ`、報告ごとのフォルダは `slides/progress/<YYYY-MMDD>/` である。
  - Claude はフォルダ・下書き・PDF を用意する。ユーザーが図と文言を直し、Google Drive にアップロードする（Drive と Claude は連携しない）。構成と分担は [`docs/progress-slides.md`](docs/progress-slides.md)、ルールは [`docs/rules/slides.md`](docs/rules/slides.md)、main の手順は skill `make-progress-slides` にある。
  - `.typ` を書いて PDF を確かめるのはエージェント `slide-writer`（`.claude/agents/slide-writer.md`）である。main はスライドの全体像（`outline.md`。slide-writer が書き、ユーザーが直す）をユーザーに確かめ、指摘を取り次ぐ。
  - PDF は `typst compile --root slides <.typ のパス>` で作る。
- issue の作業中は、スライドの材料になる図と表を、受け渡しフォルダの `progress-material.md`（進捗報告の素材）にためる。手順は skill `progress-material` にある。MATLAB で作る図はエージェント `illustrator` が作る。

## Windows と自動化の環境

- シェルは Bash ではなく PowerShell であることが多い。無人の定期タスクのために許可ルールを書くときは、`Bash(...)` と `PowerShell(...)` の両方の形と、使うすべてのフラグの変種（例：`git commit -q`、`git commit -m`）を書く。
- 無人のルーチンを「完了」とする前に、実際に試しに実行して、承認を求める画面が1つも出ないことを確かめる。
- 日本語を含む `gh issue create`・`gh pr create` では、本文を UTF-8（BOM なし）のファイルに書き出して `--body-file` で渡す。ヒアドキュメントは使わない。

## 計画と説明

- 結論を先に書き、詳細は後に書く。
- 実装の計画では、各手順の目的を説明する。新しく導入する記号や変数は、すべて初めて出たところで定義する。
- バグや NaN が起きる理由を述べる前に、コードで確かめる。推測で答えない。
- 返答は日本語か英語だけで書く。

## 設計の要点

各クラスと関数の詳しい説明は `README.md` の「`src/` の主なクラス・関数」以降の節にある。ここには、知らずに変えると壊れる点だけを書く。

- **クラスはすべて値クラスで、継承しない。** `src/` のクラス（`ImageData`・`DarknessMap`・`GrooveExtractor`・`GroovePointCloud`・`AudioData`）はハンドルクラスではなく、共通の基底クラスも無い。変換のメソッドは変えたコピーを返すので、結果を代入し直す（例：`newObj = dResample(obj,p,q)`、`obj = setDiffTF(obj,D_THRESH)`）。配列を前もって確保できるように、コンストラクタは引数なしでも呼べる（`allImg(N,1) = ImageData()`）。使われなかった抽象基底クラス `MediaData` は `src/archive/` にある。理由なく継承を戻さない。
- **`GrooveExtractor` は `DarknessMap` を複製しない。** 高解像度化した暗さ行列 `dMat` は約2GB になることがあるので、`GrooveExtractor` の各メソッドは `DarknessMap` を毎回引数で受け取る。典型的な呼び方は次のとおりである。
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
- **`scaleFactor` による逆変換を省かない。** リサンプルや内挿の後、`scaleFactor.row` は縦（溝を横切る向き）の倍率である。求めた y 座標は `(idx - 1) / scaleFactor.row + 1` で元の画像の座標に戻す。新しい検出の方法を足すときも、同じ逆変換をかける。
- **溝の選び方は3通りある。** 詳しくは `README.md` の各節にある。
  - (a) `fitGroove`：セグメントごとに平行四辺形を選ぶ従来の方法（1周80回のクリック）。保存した `p1`・`p2` を渡すと `ginput` と図の作成を省ける（「溝の選択（fitGroove）」）。
  - (b) `trackGroove`：写真1枚につき1回のクリックから溝1本を自動で追跡する（`scripts/grooveTrack_1cycle.m`、issue #25。「溝の自動追跡（trackGroove）」）。長さの引数はすべて元の画像の px で指定する。
  - (c) `extractMultiGroove`：1回のクリックから内側の溝も含めて N 本を取り出し、N 周分の音声を作る（`scripts/grooveHist_Ncycle.m`、issue #30。「複数本の溝の抽出（N周分）」）。
- **N 周分の結果の `ycoords` は 80×N である。** `ycoords{k}`（k≦80）が1周目で、`vertcat(ycoords{:})` が再生の順になる。`numel(ycoords)==80` を前提にしたコードは、N 周分のファイルでは動かない。`pts` は 80×1 のままである。
- 1枚のレコードの画像は、8枚の写真 × 横10分割 ＝ 80セグメントである。スクリプトは `TOTAL_SEGMENTS = 80` で繰り返す。
- 溝底の検出の2つの方法（重心法・局所的最大値法）と高解像度化の2つの方法（リサンプル・`interp2` による内挿）を、全体を通して比べている。`scripts/` の多くは、この2×2の組み合わせの一部を実行する。名前に `_1cycle` が付くスクリプトは1周分の音声を作り、付かないものは画像1枚（1セグメント）を調べる。
- `scripts/archive/`・`src/archive/`・`test/archive/` は、使わなくなったコードを参考のために残す場所で、今の処理には組み込まれていない。`checkStaticAnalysis` は `archive` のフォルダを飛ばし、`runAllTests` は `test/unit/` だけを調べる。
