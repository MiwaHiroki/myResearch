# hooks の一覧

このプロジェクトでは、`docs/` に書いたルールのうち機械的に確かめられるものを、hooks で守らせている。文書に書いただけのルールは、Claude が忘れたり読み落としたりすることがあるためである。このファイルは、どの hook がどのルールを守らせているかの一覧である。ルールの中身と理由は、それぞれの出典の文書が正である。

## 用語

- **Claude Code の hook**：Claude Code が、決まった時点（ツールを使う直前、セッションの開始時など）に自動で実行するコマンド。`.claude/settings.json` の `hooks` に書く。Claude の判断を通さないので、守らせたいことを確実に実行できる。
- **git の hook**：git が、コミットなどの時点で実行するスクリプト。`.githooks/` に置き、`core.hooksPath=.githooks` で有効にする。Claude からでもユーザーからでも、どのシェルからでも動く。
- **止める（deny）**：ツールを実行させず、理由を Claude に返す。
- **確認（ask）**：実行してよいかをユーザーに尋ねる。auto モードでも尋ねる。
- **知らせ**：止めずに、文（`additionalContext`）を Claude に渡す。

## 一覧

記号（A〜O）は、スクリプトのコメントと、Claude に返す文の頭の `[hook A]` などと同じである。C と N は採らなかったので、欠番にしている。

| 記号 | 守らせるルール（出典） | 時点 | スクリプト | 動き |
|---|---|---|---|---|
| A | `data/`・`experiments/` の既存のファイルを変えない（[`rules/data.md`](rules/data.md)） | ツールの前 | `guard.ps1` | Edit・Write による既存のファイルの変更と、この 2 つのフォルダに向けた削除・移動・改名のコマンド（`rm`、`mv`、`Remove-Item` など）を止める。新しいファイルを作るのは止めない |
| B | 取り返しのつかない git・gh の操作をしない（[`git-rules.md`](git-rules.md)、`CLAUDE.md`） | ツールの前 | `guard.ps1` | `gh pr merge`・force-push・`git rebase`・`git pull --rebase` を止める。`git reset --hard` はユーザーに確認させる。`git push` は、ユーザーが最後に送ったメッセージに「push」か「プッシュ」があれば、確認せずに通して知らせる。無いとき、「push しない」のように打ち消しているとき、サブエージェントの中、会話の記録が読めないときは、ユーザーに確認させる。毎回確認すると手間なので、指示があるかどうかで分けている。最後のメッセージは、会話の記録（`transcript_path`）の、`origin.kind` が `human` の行から読む。ほかのセッションからの知らせ（`peer`）は数えない |
| D | 作業ブランチから進捗ログ `docs/progress/` を変えない（`CLAUDE.md`） | ツールの前 | `guard.ps1` | master 以外のブランチでの Edit・Write を止める |
| E | コミットの前にブランチ名を確かめる（`CLAUDE.md`「git と並行作業」） | ツールの前 | `guard.ps1` | `git commit` のとき、いまのブランチ名を知らせる |
| F | Claude のコミットの本文に「なぜ」を 1 行以上書く（[`git-rules.md`](git-rules.md) ルール2） | コミットの時 | `.githooks/commit-msg` | `Co-Authored-By: Claude` を含むコミットで、件名とトレーラー（`Co-Authored-By:`・`Agent:`・`Signed-off-by:`）のほかに行が無ければ、コミットを止める。ユーザーのコミットは確かめない |
| G | 作業セッションは台帳に登録する（[`parallel-sessions.md`](parallel-sessions.md)） | セッションの開始時 | `sessionStart.ps1` | worktree のブランチが台帳に無ければ、`coord register` で登録するよう知らせる |
| H | `archive/` は頼まれない限り触らない（[`rules/coding.md`](rules/coding.md)） | ツールの前 | `guard.ps1` | `archive/` の中のファイルの Edit・Write を、ユーザーに確認させる |
| I | スクリプトの `date` は `"YYYY-MMDD"` のままにする（[`rules/data.md`](rules/data.md)） | ツールの前 | `guard.ps1` | `scripts/` の `.m` に、`date = "2026-1206"` のような実際の日付を書く Edit・Write を止める。`temp/` のコピーは止めない |
| J | `.m` を変えたら `checkcode` で確かめる（[`rules/coding.md`](rules/coding.md)） | ツールの後 | `afterEdit.ps1` | `.m` の Edit・Write の後に、`mcp__matlab__check_matlab_code` を実行するよう知らせる（hook から MATLAB を起動すると遅すぎるので、実行はしない） |
| K | 日本語を含む `gh issue`・`gh pr` の本文は `--body-file` で渡す（`CLAUDE.md`） | ツールの前 | `guard.ps1` | 日本語を含むコマンドで `--body`（`-b`）を使っていたら止める |
| L | サブエージェントはコミットしない（[`git-rules.md`](git-rules.md) ルール6） | ツールの前 | `guard.ps1` | サブエージェントの中の `git commit` を止める |
| M | 共有ファイルをコマンドで書き換えない（[`parallel-sessions.md`](parallel-sessions.md)） | 返答の終わり（Stop） | `stopCheck.ps1` | ほかのセッションが作業中のとき、作業ブランチが変えたファイル（コミット済みと未コミット）に、ロックの無い共有ファイルか、別のブランチがロックしているファイルがあれば、ロックを取るか相談するよう知らせ、Claude に作業を続けさせる。止めはしない。Edit・Write 以外（`sed -i`、`Set-Content`、MATLAB など）での書き換えを、変えた後に見つけるためのもの。同じ返答の中では 1 回だけ知らせる |
| O | Markdown の画像は、`.md` のフォルダからの相対パスで書く（[`rules/explanation.md`](rules/explanation.md)） | ツールの後 | `afterEdit.ps1` | `.md` の Edit・Write の後に、`![...](パス)` と `<img src="パス">` の画像を調べ、`file:///` や絶対パスで書いたものと、ファイルが見つからないものを知らせる。止めはしない。`/` で始まるパスはリポジトリのルートから調べる（[`issues/README.md`](issues/README.md) の決まり）。`http(s):` と、`<名前>` のようなひな型は調べない。issue #30 の試行で、`file:///` の画像が表示されず、毎回直していたため（2026-12-17） |
| （既存） | 共有ファイルはロックを取ってから変える（[`parallel-sessions.md`](parallel-sessions.md)） | ツールの前 | `.claude/skills/coordinate-sessions/scripts/lockHook.ps1` | ほかのブランチがロックしているファイルと、ロックの無い共有ファイルの Edit・Write を止める |
| （既存） | worktree に `data/`・`experiments/`・許可設定を用意する（[`git-rules.md`](git-rules.md)「worktreeでの並行作業」） | worktree の作成時 | `.githooks/post-checkout` | メインへのジャンクションを張り、`settings.local.json` をコピーする |

スクリプトは、記号 F と既存のものを除き、`.claude/hooks/` に置く。

## 作りの決まり

- **調べられなかったときは止めない。** 入力が読めない、git に尋ねられないなどのときは、何もせずに終わる（終了コード 0）。`.claude/settings.json` の hooks は、master に取り込むと、すべてのセッションとこれから作る worktree で動く。誤って止める hook は、並行作業のすべてを止めてしまう。
- **Claude に伝えたいことは、JSON か終了コード 2 で返す。** 終了コード 0 で stderr に書いた文は、Claude に届かない（以前のブランチ名を出す hook はこの形で、Claude に届いていなかった。記号 E に置き換えた）。
- **スクリプトは PowerShell 5.1 で書き、UTF-8（BOM 付き）で保存する。** BOM が無いと、PowerShell 5.1 が日本語を読み違える。入力は `[Console]::OpenStandardInput()` から UTF-8 で読む。
- **1 つの時点で起動するスクリプトを少なくする。** PowerShell の起動には約 0.3 秒かかる。ツールの前のルールは、`guard.ps1` 1 本にまとめている。
- **コマンドの判定は文字列で行うので、すべての書き方は捕まえられない。** 変数に入れたパスや、スクリプトの中での書き込みは見えない。hooks は文書のルールの代わりではなく、うっかりを防ぐ仕組みである。

## 毎日の定期タスクとの関係

毎日 3 時の定期タスク `progress-report-daily` は、メインのチェックアウトで master に切り替え、`docs/progress/` を Edit・Write で書き、`git commit -m … -- docs/progress/` でコミットする。どの hook もこれを止めない。
- D は、master で `docs/progress/` を変えるのは止めない。
- E は、知らせるだけである。
- M は、タスクが変える `docs/progress/` が共有ファイルではないので、知らせない。
- F は、タスクのコミットに本文があるので通る。
- O は、知らせるだけである。進捗ログには画像が無いので、ふつうは何も知らせない。

hooks を変えたときは、この流れを止めないかを確かめる。

## 変えるとき・試すとき

- worktree の中のセッションも、メインのチェックアウトの `.claude/settings.json` を読み込み、`$CLAUDE_PROJECT_DIR` もメインのチェックアウトを指す（2026-12-07 に確かめた）。worktree は `.claude/worktrees/` の下にあるためである。そのため、作業ブランチで hooks を変えても、master にマージするまでは、どのセッションにも効かない。マージする前は、下のようにスクリプトを単体で試す。
- メインのチェックアウトの `.claude/settings.json` が変わると、すでに動いているセッションにも、新しい hooks が効く（2026-12-07、マージの後に、前から動いていたセッションで確かめた）。master にマージした hooks は、すぐにすべてのセッションで動き出すので、マージの前に単体の試験を済ませておく。
- hook のスクリプトは、メインのチェックアウトから起動されるので、いまのフォルダで git に尋ねると、master の答えが返る。ブランチやリポジトリは、入力の JSON の `cwd` か、編集するファイルのパスから調べる。
- `guard.ps1` などは、入力の JSON をファイルに書いて `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/guard.ps1 < 入力.json` で試せる。PowerShell のパイプ（`$json | powershell.exe …`）では、日本語が化けて正しく試せない。
- `.githooks/commit-msg` は、メッセージをファイルに書いて `sh .githooks/commit-msg <ファイル>` で試せる。
- hook が作業を止めて困るときは、`.claude/settings.local.json` に `"disableAllHooks": true` を書けば、そのチェックアウトのすべての hook が止まる。直したら、この行を消す。
