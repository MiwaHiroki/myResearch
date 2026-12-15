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
//   p12 docs/progress/2026-1208_1223.md
//   p13 figures/1208_p7.png（slides/progress/2026-1208/20261208.typ の7ページ目を PNG にしたもの）
//   p14, p15 docs/progress-slides.md、.claude/skills/progress-material/SKILL.md、docs/issues/40-multi-groove-wide-image/progress-material.md
//   付録 docs/hooks.md、docs/rules/、.claude/agents/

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
  #at(24.5pt, 110pt, box(width: 671pt, align(center, text(size: 40pt, weight: "bold", stroke: title-stroke + black)[
    Claude Code を研究に使う仕組み
  ])))
  #at(24.5pt, 230pt, box(width: 671pt, align(center, text(size: cover-info-size)[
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
    [進捗報告の準備に時間がかかる], [進捗ログとスライドの自動作成], [p12\~p15],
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

// ───────── p10（p11 は非表示の詳細） ─────────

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

// ───────── p12 ─────────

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

// ───────── p13 ─────────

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
      issue の作業中にためた素材 \
      #note[次の2枚]
    - このスライドも \
      同じ流れで作った
    #v(4pt)
    #note[右：12/08 の進捗報告で使ったスライドの例]
  ]
  #fig-at(..cell-side(left: 400pt, top: 165pt, bottom: 375pt), image("figures/1208_p7.png"),
    marks: (mark-rect(0, 0, 1, 1, color: rgb("#999999")),))
]

// ───────── p14 ─────────

#slide(title: [進捗報告のスライドの材料])[
  - slide-writer は次の材料を読んで全体像を書く
  #v(2pt)
  #text(size: sub-size, tbl(
    columns: (170pt, 215pt, 270pt),
    align: (left, left, left),
    header: ([材料], [置き場所], [わかること]),
    [進捗ログ], [`docs/progress/`], [期間中に何をしたか（全ブランチ）],
    [issue の受け渡しファイル], [`docs/issues/<番号>-<名前>/`], [案の比較（`plan.md`）\ 評価の結果と合否（`eval-report`）\ 残った課題（`follow-ups.md`）],
    [進捗報告の素材], [同じフォルダの \ `progress-material.md`], [図・表と、それぞれが示すこと],
    [進捗報告用の図], [`results/figures/progress/`], [語彙表の語で名前を付けた図],
    [前回の ToDo], [前回のスライドの最後], [2枚目に写して進み具合で分ける],
  ))
  #v(2pt)
  - 研究に関係しない作業（ルールの整備など）は、私が指定しない限り載せない
]

// ───────── p15 ─────────

#slide(title: [進捗報告の素材は issue の作業中にためる])[
  - 作業の区切りで図の候補を出させ、選んだ図だけを作らせる \
    #note[←終わってから思い出して作るより、内容をよく分かっているときに作るほうが確か]
  #v(4pt)
  #align(center, flow(
    node[区切り \ #note[計画の承認、\ 評価の合否の確認]],
    node[main が \ 図の候補を出す],
    node(fill: c-human)[私が選ぶ],
    node[illustrator が \ MATLAB で作る],
    node(fill: c-rule)[素材ファイルに \ 図と説明を書く],
  ))
  #v(4pt)
  #cols(
    [
      - 候補の型を決めておく
        - 計画の承認：症状の例、原因の仕組み、採らなかった案との比べ
        - 評価の確認：直す前と後、数値の表、限界の例（必ず1つ）
    ],
    [
      素材ファイルの1項目（\#40）
      #excerpt[
        *M1* 広い範囲の画像で11・21・31周分の溝を取り出したときの、補間した点の少ない所と多い所 \
        ＋図の説明、数値の表、気づいた点
      ]
    ],
  )
]

// ───────── p16 ─────────

#slide(title: [うまくいっていないこと])[
  - 決まりが増えて長くなる \
    #note[長くなりそうなら似た項目をまとめる決まりを置いた]
  - トークンと時間を多く消費する \
    #note[サブエージェントが段階ごとにファイルを読み直すため]
  - 仕組みを整える時間の分だけ研究の時間が減る
]


// ───────── 付録 ─────────
// 一覧は 2026-12-15 の master（docs/hooks.md、docs/rules/、.claude/agents/）による。

// tbl は文字を sub-size にするので、表の中の文字の大きさは show で変える。
#let hook-tbl(..rows) = {
  show table: set text(size: 13pt)
  tbl(
  columns: (42pt, 214pt, 64pt),
  align: (center, left, left),
  header: ([記号], [対象], [動き]),
  ..rows,
  )
}

#slide(title: [hooks の一覧], title-pre-note: [(付録)])[
  #grid(
    columns: (1fr, 1fr),
    column-gutter: 16pt,
    hook-tbl(
      [A], [生データの既存のファイルの変更・削除], [止める],
      [B], [force-push・rebase・PR のマージ], [止める],
      [B], [`reset --hard`、指示の無い push], [確認],
      [D], [作業ブランチでの進捗ログの変更], [止める],
      [E], [コミットの前にブランチ名を示す], [知らせる],
      [F], [本文（理由）の無いコミット], [止める],
      [G], [台帳に未登録の作業セッション], [知らせる],
      [H], [`archive/` の中のファイルの変更], [確認],
    ),
    hook-tbl(
      [I], [スクリプトの `date` に実際の日付], [止める],
      [J], [`.m` を変えた後の `checkcode`], [知らせる],
      [K], [日本語の本文を `--body` で渡す], [止める],
      [L], [サブエージェントのコミット], [止める],
      [M], [共有ファイルのコマンドでの書き換え], [知らせる],
      [―], [ロックの無い共有ファイルの編集], [止める],
      [―], [worktree に `data/` と設定を用意], [自動],
    ),
  )
  #v(4pt)
  #note[止める：実行させずに理由を返す。確認：ユーザーに尋ねる。知らせる：止めずに Claude に文を渡す \
  F と worktree の用意は git の hook、ほかは Claude Code の hook。C・N は採らなかった案の欠番]
]

#slide(title: [決まり（docs/rules/）の一覧], title-pre-note: [(付録)])[
  #text(size: 14pt, tbl(
    columns: (150pt, 440pt, 60pt),
    align: (left, left, right),
    header: ([ファイル], [内容], [行数]),
    [`coding.md`], [プログラムの書き方（命名・構造・引数・コメント・テスト）], [79],
    [`data.md`], [生データの扱い、MATLAB の実行], [50],
    [`communication.md`], [ユーザーへの質問の仕方、受け渡しファイル、報告の書き方], [68],
    [`evaluation.md`], [手法の評価の方法（溝形状の比べ方、正解の考え方、合格基準）], [49],
    [`explanation.md`], [結果の説明の仕方（図のつながりの順、手法の比べ方）], [99],
    [`figures.md`], [図の置き場所・ファイル名・タイトル・凡例・大きさ（語彙表）], [359],
    [`slides.md`], [進捗報告のスライドの中身（論点、説明の順、文言、表と図）], [360],
    [`writing.md`], [文章の書き方（毎回読み込む）], [89],
    [`wording.md`], [言い換え表（不自然だと指摘された語と直し方）], [66],
  ))
  #note[CLAUDE.md から各ファイルへリンクし、作業の種類に応じて読ませる]
]

#slide(title: [サブエージェントの一覧], title-pre-note: [(付録)])[
  #text(size: 12pt, tbl(
    columns: (135pt, 270pt, 255pt),
    align: (left, left, left),
    header: ([名前], [担当], [書いてはいけないもの]),
    [planner], [計画（案を比べた `plan.md`）], [コード（`src/`・`scripts/`・`test/`）],
    [evaluator], [評価基準と受け入れテスト、合否の判定], [`src/`、実装担当が書いたファイル],
    [implementer], [実装と実装の報告、不合格のときの直し], [受け入れテスト、評価基準],
    [summarizer], [issue の「解決のまとめ」], [「解決のまとめ」の節以外],
    [illustrator], [進捗報告の素材の図], [既存のコード、生データ],
    [slide-writer], [スライドの全体像、`.typ` と PDF], [決まり・skill・テンプレート],
    [proofreader], [日本語の推敲], [指定外のファイル、内容・数値・構成],
    [matlab-refactor], [名前・構造の変更をコード全体にそろえる], [アルゴリズムの変更],
  ))
  #note[どのサブエージェントもコミットしない（hook L）。コミットは main がまとめて行う]
]
