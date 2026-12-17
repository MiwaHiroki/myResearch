# git操作ルール（Claude用）

## 目的

Claudeがこのリポジトリでgit操作を行う際、後から**いつ・どのファイルを・何のために**変更したかを誰でも確実に追えるようにする。

- 「いつ」は`git log`のコミット日時がそのまま記録になる。
- 「どのファイル」は`git diff --stat`/`git show --stat`がそのまま記録になる。
- 「何のために」だけはコミットメッセージ本文に書かない限り残らない。ここが最も欠けやすいので、以下のルールで担保する。

コミットは常にユーザーから明示的な指示があった場合のみ行う（無断コミットはしない）。これは本ドキュメント固有の話ではなく既存のグローバルルールの確認。

例外: `docs/progress/`配下の進捗ログ自動更新に限り、スケジュールタスク（`progress-report-daily`、毎日3時実行）による自動commitを許可する（2026-09-23、ユーザー承認）。このコミットは常に`master`に対して行う。そのため、作業ブランチをチェックアウトしているときは、タスクがメインのチェックアウトを一時的に`master`へ切り替え、コミットした後に元のブランチへ戻すことがある。追跡されているファイルに未コミットの変更があるときは切り替えず、その日は見送って通知する（2026-10-22、issue #27）。

この例外以外のファイル・コードの変更を無断commitすることは引き続き禁止。

## コミットのルール

### ルール1: 1コミット=1目的

複数の目的（例: リネームとバグ修正、機能追加とドキュメント整理）が混ざる変更は、目的ごとに分けてコミットする。`git add`でファイル単位・hunk単位に分割してよい。

### ルール2: コミット本文に「なぜ」を必ず1行以上書く

タイトルは「何をしたか」を簡潔に。本文には、なぜこの変更が必要だったか（背景・目的・きっかけ）を最低1行書く。タイトルだけで自明に見えるケースでも省略しない。Claude のコミットに本文が無ければ、git の `commit-msg` フックが止める（[`hooks.md`](hooks.md) の F）。

本文の行を `#` で始めない。git は `#` で始まる行をコメントとして消すので、フックは本文が無いと判断して止める（`-m` でも `-F` でも同じ）。issue 番号から書き出すときは、「issue #35 の…」のように `#` 以外の文字を先に置く。

本文のある（複数行の）コミットメッセージは、scratchpad の中のファイルに UTF-8 で書き、`git commit -F <ファイル>` で渡す。PowerShell 5.1 では、ヒアドキュメント（here-string）や `-F -`（標準入力）で渡すと失敗することがあるためである（2026-12-17、insights で、マージとコミットが初回に失敗した事例が多かった）。マージのメッセージも同じで、`coord merge -MessageFile <ファイル>` で渡す（[`parallel-sessions.md`](parallel-sessions.md)）。

良い例（過去コミット`df8e061`を踏襲）:

```
DarknessMap.imgWidth/imgHeightをwidth/heightへ改名（rename-proposal P4-1）

ImageData/GroovePointCloudと命名を揃え、img接頭辞を廃した。DarknessMap本体
（プロパティ宣言・コンストラクタ・dInterpのmeshgrid呼び出し）3箇所の書き換え
は、Ollama MCPサーバーに新設した部分編集ツールedit_file_with_ollama経由で
ローカルLLM(gemma4)に委譲し、3/3成功（差し戻し・引き取りなし）。呼び出し元
（GroovePointCloud, DarknessMapTest, scripts/4本）とrename-proposal.mdを
Claudeが機械的に更新。

Co-Authored-By: Claude Sonnet 5 <noreply@anthropic.com>
```

### ルール3: 「いつ」はgitのコミット日時に委ねる

本文に日付を手書きする必要はない（`git log`のAuthor Dateが正）。ただし`docs/`内の経緯記録（`rename-proposal.md`など）に日付を明記するのは従来通りでよい。

### ルール4: 「どのファイル」は`git diff --stat`に委ねつつ、機械的な一括変更は対象範囲を一言添える

ファイル一覧を本文に書き写す必要はない。ただし、リネーム等で多数ファイルを機械的に変更した場合は、対象ファイル群の性質（例:「呼び出し元3ファイルを機械的に更新」）を一言添えると、後から変更の妥当性を判断しやすい。

### ルール5: Claude以外（ローカルLLM等）が実際に編集した箇所は明記する

Ollama経由のgemma4など、Claude以外のツール・エージェントが実際にファイルを書き換えた場合は、その旨をコミット本文に明記する。誰が（何が）どの範囲を担当したかを後から追えるようにするため。

### ルール6: サブエージェントが関わったコミットには`Agent:`を付ける

サブエージェント（`.claude/agents/`の`planner`・`evaluator`・`implementer`など）はコミットしない（サブエージェントの`git commit`はフックが止める。[`hooks.md`](hooks.md)のL）。各段階の成果物は、ユーザーの承認後にメインセッションがコミットする。そのコミットまでに関わったエージェントを、コミットメッセージ末尾の`Co-Authored-By:`の直前に1行ずつ書く。メインセッション自身が編集した場合は`Agent: main`と書く。

```
Agent: planner
Agent: main
```

`git log --grep "Agent: planner"`で、そのエージェントが関わったコミットを検索できる。

## ブランチ運用

- 指示内容が明確で影響範囲が小さい単純な変更（例: 1ファイルのリネーム、ドキュメント更新）は、これまで通り`master`に直接コミットしてよい。
- Claudeが自律的に複数ファイル・複数ステップにまたがる変更を行う場合は、作業ブランチを切る。ユーザーがマージ前に差分をレビューできるようにするため。
- ブランチ名は`claude/<内容を表す短い英語スラッグ>`とする（例: `claude/darkness-map-rename`）。既存の`feature/*`・`backup/*`と混在させず、Claude発の作業ブランチだと一目で分かるようにする。
- ローカルの`master`には、進捗ログの自動更新のコミットが毎日入る。`master`をrebase・resetしない（`git pull --rebase`を含む）。コミットのハッシュが変わり、進捗ログに同じ作業が二重に載ったり、`.state.json`の`seen_tips`のコミットが消えてタスクが止まったりするため（issue #27）。作業ブランチも、進捗ログに載った後のrebaseは避ける（同じ理由）。

## 作業ブランチの取り込み方

作業ブランチを master に取り込む方法は2つある。どちらにするかは、次の線引きで決める（2026-11-26、ユーザー承認）。

- (a) **ローカルの master にマージする**：次の3つをすべて満たすとき。PR にしても CI が文書・スライドだけの変更では動かず（`.github/workflows/matlab-tests.yml` の `paths-ignore`）、手間だけが増えるためである。
  - `.m` ファイル（`src/`・`scripts/`・`test/` など）を変えていない。文書・設定・スライド・図だけの変更である。
  - issue を閉じる作業ではない。`docs/issues/<番号>-<slug>/` を `closed/` へ移す作業も含めない。
  - 並行作業中なら `coord check-merge` が OK で、ユーザーが差分の一覧（`git diff --stat master...<ブランチ>`）を見て了承した。
- (b) **PR にする**：上のどれかを満たさないとき。とくに、CI のテストが意味を持つコードの変更と、レビューの記録を残したい issue の作業。手順は下の「プルリクエスト運用」に従う。

ローカルの master にマージするときは、次のとおりにする。

1. マージはユーザーに指示されたときだけ行う。マージするのは、そのブランチで作業したセッションである。worktree の作業セッションは `coord merge` でマージする（[`parallel-sessions.md`](parallel-sessions.md) の「作業セッションの終わり方」）。master のセッションが自分で切った作業ブランチは、そのセッションがマージする（2026-12-16、ユーザーの指示）。
2. `git merge --no-ff <ブランチ>` でマージし、マージコミットを残す。進捗ログに、ブランチ名付きで1行載るようにするためである。マージコミットの本文にも、何のための変更かを1行以上書く（ルール2）。`coord merge` も内部でこの形のマージを行う。
3. マージの後、master の push はユーザーに尋ねてから行う。並行作業中は、master の push は司令塔（master をチェックアウトしたメインのセッション）だけが行う。作業セッションは master を push せず、マージしたことを司令塔に知らせる（2026-12-16、ユーザーの指示）。作業ブランチの push は、ユーザーに尋ねてから作業セッションが行ってよい。
4. 並行作業中なら、台帳の状態を merged にする。`coord merge` はこれを自動で行う。自分で `git merge` したときは `coord set-status -Branch <ブランチ> -Status merged` を実行する。

## worktreeでの並行作業

複数のClaudeセッションを並行して走らせるときは、セッションごとにgit worktreeを使い、編集が衝突しないようにする。

- **作り方**: デスクトップアプリでセッション開始時に「worktree」を選ぶ（CLIなら`claude --worktree <名前>`）。`.claude/worktrees/<名前>/`に作られ、`.claude/`ごとgitignore済み。分岐元はメインのチェックアウトの現在の`HEAD`（`.claude/settings.json`の`worktree.baseRef: "head"`。未pushのコミットも含めるため）。
- **初期化は自動**: `core.hooksPath=.githooks`で有効化した`.githooks/post-checkout`が、worktree作成時に以下を行う（メインのチェックアウトでは何もしない）。
  - `data/`・`experiments/`: メインへのジャンクションを張る。**中身はメインと共有**なので、worktree側で消すとメインからも消える。worktreeを削除してもリンクが消えるだけで、リンク先は残る（確認済み）。
  - `.claude/settings.local.json`（許可設定）: メインからコピー（gitignoreされているため）。コピーなので、恒久的に直したい場合はメイン側を編集する。
  - 失敗した・手動で`git worktree add`した場合は、worktree内で`sh .githooks/post-checkout`を実行すればやり直せる。別PCでは`git config core.hooksPath .githooks`を一度実行して有効化する。
- **`results/`は共有しない**: worktreeの`results/`は独立。残したい出力はマージ前にメインへ移す。
- **ブランチ**: worktreeのブランチもClaude発の作業ブランチとして扱い、上記「作業ブランチの取り込み方」に従う。`master`はメインのチェックアウトが使っているため、worktree内で直接`master`にコミットはできない。worktreeで`master`をチェックアウトしない（進捗ログのタスクが、メインのチェックアウトを`master`に切り替えられなくなる。issue #27）。
- **MATLAB**: MATLABはセッションごとに別々に起動する（2026-11-26に確かめた）。worktreeのセッションは、そのworktreeの`Research.prj`を開いて`scripts/`を実行してよい。ほかのセッションには影響しない。同じセッションのサブエージェントどうしは、1つのMATLABを共有する。詳しくは[`parallel-sessions.md`](parallel-sessions.md)の「MATLAB」。
- **衝突を避けるルール**: 台帳への登録、共有ファイルのロック、マージの順番は[`parallel-sessions.md`](parallel-sessions.md)に従う。司令塔の手順はskill `coordinate-sessions`にある。
- **後片付け**: 作業が終わったworktreeは、ブランチをマージしてから消す。マージ・ブランチの削除・セッションのアーカイブは、作業セッション自身がユーザーの指示を受けて行う（[`parallel-sessions.md`](parallel-sessions.md)の「作業セッションの終わり方」）。セッションは自分の worktree のフォルダを消せないので、アーカイブの後に残ったフォルダは司令塔が`coord prune`で消す。

## プルリクエスト運用

- 「作業ブランチの取り込み方」で PR にすると決めた作業ブランチは、変更が完了したらリモートへpushし、`gh pr create`でPRを作成する。push・PR作成はユーザーへの影響が及ぶ操作なので、実行前に一言確認してから行う（既存のグローバルルールの適用）。
- PRのタイトル・本文はコミットメッセージと同じ基準（何を・なぜ）を満たす。本文には目的・背景を必ず書く。
- PRを作ると、CI（[`.github/workflows/matlab-tests.yml`](../.github/workflows/matlab-tests.yml)）が`test/unit`を自動で実行する。マージ前に結果を確かめ、失敗していたら直す。段階的な開発（[`staged-development.md`](staged-development.md)）で、実装前の受け入れテストが失敗するのは想定どおり。
- `docs/issues/<番号>-<slug>/` を使ったissueでは、PRの最後のコミットでそのフォルダを `docs/issues/closed/` へ`git mv`し、PR本文に`Closes #<番号>`を書く（[`issues/README.md`](issues/README.md)）。
- PRの**マージはユーザーが行う**。Claudeは`gh pr merge`を実行しない。
- マージ済みブランチの削除も、ユーザーの指示があってから行う（削除は破壊的操作のため）。
- force-pushや履歴の書き換えは、共有ブランチに対しては行わない（既存のグローバルルールの適用）。

