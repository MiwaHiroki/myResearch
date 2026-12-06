# 生データの扱い

Claude（メインセッション・サブエージェントとも）がデータを扱うときのルール。

## 生データの範囲

`data/` と `experiments/` 配下の**すべてのファイル**を生データとして扱う（元の写真、cycleResult、wav、比較用の音など、種類を問わない）。

## 既存のファイル

- 読み取りのみ。**変更・上書き・削除・移動・改名はしない。** Edit・Write による変更と、削除・移動のコマンドは、フックが止める（[`../hooks.md`](../hooks.md) の A）。
- 必要に見えても、自分では行わない。ユーザーに質問する（[`communication.md`](communication.md)）。

## 新しいファイル

- `data/`・`experiments/` に新しいファイルを作るのは、タスク（issue）で指示された場合に限る。
- cycleResultは `saveCycleResult(..., Overwrite=false)` で保存する。同名のファイルがあってもエラーにはならず、`_2` などを付けた別名で保存して警告（`saveCycleResult:fileExists`）を出す。既存のファイルは消えないが、意図しない別名のファイルができていないかを確かめる。
- 図など、生データ以外の出力は、実験名と実行した日の実行フォルダ `results/<実験名>/<YYYY-MMDD>[_<説明>]/` に置く。実行フォルダは、スクリプトの冒頭で `resultDir` が作り、実行記録 `runInfo.json` も書く（README の「結果の置き場所と実行記録」）。完成した図は `figureDir` が作る `results/figures/` の下に置く（[`figures.md`](figures.md)）。

## 出力の上書き

- `results/` の既存の図・wavも上書きしない。過去の結果と比べるときの材料になるため。`resultDir` は、同じ名前の実行フォルダがあれば `_2`、`_3`… を付けた別のフォルダを作り、警告（`resultDir:folderExists`）を出す。
- スクリプトには実行日を書き込まず、`date = "YYYY-MMDD"` と書いておく（`scripts/` に実際の日付を書く編集は、フックが止める。[`../hooks.md`](../hooks.md) の I）。実行する人が、実行した日（`"2026-1124"` の形）に書き換える。書き換えずに実行すると、`resultDir` がエラー（`resultDir:dateNotSet`）で止める。
- スクリプトを実行する前に、`experiments/<YYYY-MMDD>/` に同じ名前のファイルが無いかを確かめる。図のフォルダ（`results/figures/`）に保存する図のスクリプトでは、同じ名前の図が無いかも確かめる。
- 日付や `PREV_RESULT_PATH` を変えて実行したいだけのときは、リポジトリのスクリプトを書き換えず、プロジェクトの `temp/` にコピーして冒頭の数行だけを変えて実行する。`temp/` はgitの管理外で、ユーザーも中身を確かめられる（スクラッチパッドはユーザーから見えないので使わない）。コピーは消さずに残す。

## 実データの記録と作業ツリー

- `saveCycleResult` は、保存したときのgitのコミット（`meta.gitCommit`）と、作業ツリーに未コミットの変更があったか（`meta.gitDirty`。`git status --porcelain` が空でないと `true`。未追跡のファイルも含む）を記録する。
- `experiments/` に残すデータは、**作業ツリーがきれいな状態（必要な変更をすべてコミットした後）**で作る。どのコードで作ったかを、ファイルから正確にたどれるようにするため。
- そのため、データを作り終えるまでは、gitで追跡される場所にファイルを作らない（報告書などは最後に書く）。書き換えたスクリプトのコピーは `temp/` に置く（`temp/` は `.gitignore` 済みなので、作業ツリーの判定に影響しない）。
- 実装の途中での動作確認（コミットの前）では、`experiments/` に保存しない。`temp/` のコピーで保存の行を外して実行し、図や数値の表示だけで確かめる。

## worktree

worktreeの `data/`・`experiments/` は、メインのチェックアウトへのジャンクション（共有）。worktree側で消すと、メインからも消える。詳しくは [`../git-rules.md`](../git-rules.md) の「worktreeでの並行作業」を参照。

## git

生データはgitにコミットしない（`data/`・`experiments/` は `.gitignore` 済み）。

## 重いデータ

- `DarknessMap.dMat` は、高解像度化した後で最大で約2GBになる。
- `loadCycleResult` の `LoadDarknessValues` は、`dMat` が本当に必要なときだけ `true` にする。

## MATLABの実行

- MATLABは1つを全セッションで共有している。複数のセッションやエージェントから、同時にスクリプトを実行しない。
- `ginput` が要るスクリプトは、無人で実行しない。保存した選択（cycleResultの `grooveSelection`）を再現して `ginput` を使わずに済む場合だけ実行する。
