// 2026/12/15 のゼミ「AI の使い方の共有」の発表スライド。
// PDF を作るには、リポジトリの直下で次を実行する（同じフォルダに 20261215.pdf ができる）。
//   typst compile --root slides slides/seminar/2026-1215-ai-usage/20261215.typ
//
// 全体像は同じフォルダの outline.md（2026-12-14 にユーザーが了承）。
// 見た目は進捗報告のテンプレート（slides/template/progress.typ）をそのまま使う。
// テンプレートの表紙（title-slide）は「進捗報告」と書くので、表紙は blank-slide で作る。
//
// 素材の出どころ
//   p5  slides/progress/2026-1208/notes.md、git log の「決まりの改善」のコミット
//   p6  docs/rules/wording.md
//   p7  docs/hooks.md、.claude/hooks/guard.ps1（hook D の文）
//   p9  docs/issues/closed/25-groove-tracking/retrospective.md
//   p11 docs/progress/2026-1208_1223.md
//   p12 figures/1208_p7.png（slides/progress/2026-1208/20261208.typ の7ページ目を PNG にしたもの）

#import "../../template/progress.typ": *
#show: progress-slides

// ───────── このスライドだけで使う図の部品 ─────────

#let c-rule = rgb("#DCE6F2") // 決まり
#let c-tool = rgb("#FCE5CD") // 仕組み
#let c-human = rgb("#D9EAD3") // 人が確かめる所
#let c-gray = rgb("#EEEEEE")

// 角の丸い箱。
#let node(body, fill: c-tool, width: auto, height: auto, size: sub-size) = box(
  fill: fill,
  stroke: thin + rgb("#666666"),
  radius: 4pt,
  inset: (x: 7pt, y: 6pt),
  width: width,
  height: height,
  align(center + horizon, text(size: size, body)),
)

// 箱の間の矢印（文字）。
#let arr = text(size: sub-size, fill: rgb("#444444"))[→]

// 箱を矢印でつないで横に並べる。
#let flow(..items) = {
  let xs = items.pos()
  let cells = ()
  for (i, x) in xs.enumerate() {
    if i > 0 { cells.push(arr) }
    cells.push(x)
  }
  grid(columns: cells.len(), column-gutter: 5pt, align: horizon, ..cells)
}

// 文字の例を灰色の枠に入れる（ファイルの抜粋、hook の文など）。
#let excerpt(body, width: 100%) = block(
  width: width,
  fill: c-gray,
  inset: 8pt,
  radius: 3pt,
  text(size: 12pt, body),
)

// ───────── p1 表紙 ─────────

#blank-slide[
  #at(24.5pt, 70pt, box(width: 671pt, align(center, text(size: 40pt, weight: "bold", stroke: title-stroke + black)[
    Claude Code を研究に使う仕組み
  ])))
  #at(24.5pt, 145pt, box(width: 671pt, align(center, text(size: 20pt)[
    調べればすぐにできることは省き、\
    自分で作った仕組みとその理由を紹介する
  ])))
  #at(24.5pt, 260pt, box(width: 671pt, align(center, text(size: cover-info-size)[
    2026/12/15 \
    三輪尋希
  ])))
]

// ───────── p2 ─────────

#slide(title: [任せる量を増やすと困ったこと])[
  - 7月からコード・評価・文書・スライドまで Claude Code に任せている
  #v(4pt)
  #text(size: sub-size, tbl(
    columns: (270pt, 300pt, 80pt),
    align: (left, left, center),
    header: ([困ったこと], [対策], [頁]),
    [同じ指摘を何度もする], [指摘を決まりのファイルにためる], [p4\~p7],
    [品質を確かめきれない], [段階と担当に分け、人が確かめる], [p8, p9],
    [並行した作業が衝突する], [台帳とロック], [p10],
    [進捗報告の準備に時間がかかる], [進捗ログとスライドの自動作成], [p11, p12],
  ))
]

// ───────── p3 ─────────

#slide(title: [リポジトリ内の仕組みの全体像])[
  #v(6pt)
  #grid(
    columns: (1fr,) * 5,
    column-gutter: 6pt,
    node(width: 100%, height: 62pt)[hooks \ #note[決まりを守らせる]],
    node(width: 100%, height: 62pt)[サブエージェント \ #note[段階ごとの担当]],
    node(width: 100%, height: 62pt)[skill \ #note[main の手順]],
    node(width: 100%, height: 62pt)[台帳 \ #note[並行セッション]],
    node(width: 100%, height: 62pt)[定期タスク \ #note[毎日の進捗ログ]],
  )
  #v(4pt)
  #node(width: 100%, height: 62pt, fill: c-rule, size: body-size)[
    決まり（`docs/rules/`）\
    #note[書き方・図・評価・説明・スライドなど。CLAUDE.md からリンク]
  ]
  #v(8pt)
  - どの仕組みも土台の決まりを読んで動く \
    #note[決まりを直せばすべての仕組みの動きが変わる]
]

// ───────── p4 ─────────

#slide(title: [指摘は決まりのファイルに書かせる])[
  - 会話で直させるだけだと次の会話で同じ誤りをくり返す
  - ほかの回にも当てはまる指摘は決まりのファイルに1項目加えさせる
  #v(10pt)
  #align(center, flow(
    node(fill: c-human)[ユーザーの指摘],
    node[会話の中で直す],
    node(fill: c-rule)[決まりに1項目加える \ #note[悪い例・よい例を付ける]],
    node[次の作業で読む],
  ))
  #v(10pt)
  - Claude のメモリには書かない \
    #note[←サブエージェントはメモリを読めない。ファイルなら git で共有でき、履歴も残る]
]

// ───────── p5 ─────────

#slide(title: [スライドへの指摘が決まりになるまでの例])[
  #cols(
    [
      指摘の記録（12/08 の `notes.md`）
      #excerpt[
        - 12-03 反映済み：表の前に、何の表かを書く一文を置く。\
        - 12-06 反映済み：「画素の値」を「画素値」にし、共通の言葉に「画素値」を足す。\
        - 12-06 反映済み：…作った後に全ページの配色を確かめる手順を slide-writer の定義に足した。
      ]
    ],
    [
      反映した決まりの改善の例
      #excerpt[
        - タイトルの中の括弧は半角にする（72〜75番）
        - タイトルが1行に収まらないときは、文字を1pt ずつ小さくする。テンプレートで自動化した（76〜79番）
        - 次のスライドで拡大する部分は、前のスライドの図に色の枠で示す
        - 詳しい数値は非表示のスライドに回す
      ]
    ],
  )
  #v(6pt)
  - ほかの回にも当てはまる指摘は番号を付けてため、\
    別のセッションでまとめて反映する
  - 作業中のセッションは決まりを直さず、司令塔に知らせる \
    #note[←並行する作業が同じ決まりのファイルを変えて衝突しないように]
]

// ───────── p6 ─────────

#slide(title: [日本語は言い換え表と推敲役で直す])[
  - Claude の日本語は英語の直訳になりやすい \
    #note[←英語で考えた句を、語順と名詞句の形のまま日本語の語に置き換えるためと思われる \
    　（CLAUDE.md で「Think in English」と指示していることも一因と思われる）]
  - 指摘された語は言い換え表（`docs/rules/wording.md`）に1行加える
  #v(2pt)
  #tbl(
    columns: (150pt, 150pt, 170pt, 80pt),
    header: ([不自然な書き方], [元の英語], [直した書き方], [種類]),
    [ずれの最大], [max deviation], [ずれの最大値], [直訳],
    [溝の曲がり], [curvature], [溝の湾曲], [直訳],
    [模擬の正解], [mock ground truth], [模擬正解], [直訳],
    [（溝底点を）捨てる], [discard], [（溝底点を）除外する], [語の格],
  )
  - 文書を書き終えたら、推敲だけをするエージェント（proofreader）に直させる \
    #note[内容・数値・コードは変えさせない]
]

// ───────── p7 ─────────

#slide(title: [書いただけの決まりは hooks で守らせる])[
  #cols(
    [
      - 決まりは読み落とされる \
        →機械で判定できる違反は止める
        - 生データの上書き・削除
        - 作業ブランチからの進捗ログの変更
        - 本文（理由）の無いコミット
        - force-push・rebase
    ],
    [
      止めたときに返す文（hook D）
      #excerpt[
        [hook D] docs/progress/… は進捗ログで、master でだけ変えます（いまのブランチ：claude/…）。変える必要があれば、master のセッションで更新するようユーザーに伝えてください（CLAUDE.md）。
      ]
      #note[理由と出典を返すので Claude が回り道をしない]
    ],
  )
  #v(4pt)
  - 作るときに決めたこと
    - 判定できないときは止めない ←誤って止めると全セッションが止まる
    - push はユーザーの最後の発言に「push」があれば確認せずに通す
    - 文字列で判定するので、決まりの完全な代わりにはならない
]

// ───────── p8 ─────────

#slide(title: [大きな作業は段階と担当に分ける])[
  - 1つの issue を担当の違うサブエージェントに段階ごとに任せる
  #v(8pt)
  #align(center, flow(
    node[計画 \ #note[planner]],
    node[評価基準 \ #note[evaluator]],
    node[実装 \ #note[implementer]],
    node[評価 \ #note[evaluator]],
    node[まとめ \ #note[summarizer]],
  ))
  #v(8pt)
  - 担当ごとに書いてよいファイルを決める \
    #note[例：実装担当は受け入れテストと評価基準を変えられない]
  - 受け渡しには issue ごとのフォルダに置いたファイルを使う \
    #note[←会話が途切れても、ファイルを読めば続きから再開できる]
]

// ───────── p9 ─────────

#slide(title: [評価基準は実装より先に別の担当が決める])[
  - 実装した本人が合格基準を決めると基準が甘くなる \
    →評価担当が受け入れテストと基準を先に書く
  #v(6pt)
  #align(center, flow(
    node[計画],
    node(fill: c-human)[承認],
    node[評価基準],
    node(fill: c-human)[承認],
    node[実装],
    node[評価],
    node(fill: c-human)[合否の確認],
  ))
  #align(center, note[#box(fill: c-human, inset: 2pt)[緑] は人が必ず確かめる段階])
  #v(4pt)
  - 試験運用（issue \#25、溝の自動追跡）では、\
    4段階を約2時間で終え、差し戻しは無かった \
    #note[計画担当が実データで案を試し、参考にしたコードの欠点を実装の前に見つけた]
]

// ───────── p10 ─────────

#slide(title: [worktree で複数のセッションを並行させる])[
  #cols(
    [
      #v(4pt)
      #align(center, stack(
        spacing: 6pt,
        node(fill: c-human, width: 300pt)[司令塔（master のセッション）\ #note[子を始める・マージを判断する]],
        text(size: sub-size)[↓始める　　↑台帳で状態を読む],
        grid(columns: 2, column-gutter: 8pt,
          node(width: 146pt)[子セッション \ #note[worktree A]],
          node(width: 146pt)[子セッション \ #note[worktree B]],
        ),
        text(size: sub-size)[↓登録・ロック],
        node(fill: c-rule, width: 300pt)[台帳 \ #note[作業・変える予定のファイル・ロック]],
      ))
    ],
    [
      - 子は変える予定のファイルを \
        台帳に登録する
      - 共有ファイルは \
        ロックを取ってから変える \
        #note[ロックの無い編集は hooks が止める]
      - 子は司令塔に知らせを送らない \
        #note[←司令塔の会話が知らせで長くなるため]
      - MATLAB はセッションごとに \
        別々に起動する
    ],
  )
]

#slide(title: [worktree で複数のセッションを並行させる], title-note: [(詳細)], hidden: true)[
  #cols(
    [
      台帳（`ledger.json`）の1件
      #excerpt[
        ```json
        "branch": "claude/ai-usage-seminar-4e7595",
        "theme": "AIの使い方を紹介するゼミのスライド",
        "files": ["slides/seminar/**"],
        "status": "active"
        ```
      ]
      ロックの1件
      #excerpt[
        ```json
        "pattern": "docs/issues/40-.../README.md",
        "branch": "claude/slides-1208-remake-20cf90",
        "since": "2026-12-11T02:17:59"
        ```
      ]
      #note[台帳は git の管理外に置くので、\ 台帳そのものは衝突しない]
    ],
    [
      共有ファイル（ロックが要る）の例
      #excerpt[
        CLAUDE.md、README.md、`docs/rules/*`、\
        `.claude/settings.json`、`.claude/agents/*`、\
        `.claude/skills/*`、`src/*` など
      ]
      #note[←多くの作業が書き足すファイルと、\ 全体の動きを決める設定]
      #v(6pt)
      台帳を操作するコマンド
      #excerpt[
        `coord register -Theme "…" -Files "slides/seminar/**"` \
        `coord lock -Paths "docs/rules/slides.md"` \
        `coord set-status -Status merge-ready` \
        `coord check-merge`（司令塔がマージの前に確かめる）
      ]
    ],
  )
]

// ───────── p11 ─────────

#slide(title: [毎日の進捗ログを自動で書く])[
  - 毎日3時の定期タスクが全ブランチのコミットを読んで進捗ログに追記する \
    #note[作業ブランチの分も merge を待たずに載る。進捗報告の予定日でファイルを区切る]
  #v(2pt)
  進捗ログ（`docs/progress/2026-1208_1223.md`）の抜粋
  #excerpt[
    *\#\#\# 2026-12-09* \
    - \[claude/slides-rules-improve-2ff8d3\] 音声入力を整理する skill voice-input を追加 \
    - \[claude/slides-rules-improve-2ff8d3\] push の確認を、ユーザーの指示が無いときだけにする \
    - \[claude/explain-results-rule-e600a0\] 次回の進捗報告の予定日を 2026-12-23 にする \
    - \[claude/slides-review-1208-18a387\] スライドは文と数値を減らし、詳しい数値は非表示のスライドに回す
  ]
  - 進捗報告のスライドを作るときの材料になる
]

// ───────── p12 ─────────

#slide(title: [進捗報告のスライドを Typst で作らせる])[
  #align(center, flow(
    node[全体像 \ #note[outline.md]],
    node(fill: c-human)[人が直す],
    node[下書き \ #note[.typ と PDF]],
    node(fill: c-human)[人の指摘],
    node(fill: c-rule)[指摘の記録 \ と決まり],
  ))
  #v(4pt)
  #side-text(left: 400pt)[
    - 材料は進捗ログと \
      issue ごとにためた図
    - このスライドも \
      同じ流れで作った
    #v(4pt)
    #note[右：12/08 の進捗報告で使ったスライドの例]
  ]
  #fig-at(..cell-side(left: 400pt, top: 165pt, bottom: 375pt), image("figures/1208_p7.png"),
    marks: (mark-rect(0, 0, 1, 1, color: rgb("#999999")),))
]

// ───────── p13 ─────────

#slide(title: [うまくいっていないこと])[
  - 決まりが増えて長くなる \
    #note[長くなりそうなら似た項目をまとめる決まりを置いた]
  - トークンと時間を多く消費する \
    #note[サブエージェントが段階ごとにファイルを読み直すため]
  - 仕組みを整える時間の分だけ研究の時間が減る
]

// ───────── p14 ─────────

#slide(title: [まとめ：私が Claude Code を使うときにしていること])[
  #set enum(numbering: "(1)")
  + 指摘をファイルに書かせ、決まりとして育てる
  + 機械で確かめられる決まりは hooks で守らせる
  + 作業を段階に分け、どこで人が確かめるかを決めておく
  #v(10pt)
  - 中でも効果が大きいと感じているのは(1)
  - 仕組みのファイルはこのリポジトリにあり、見せられる
]
