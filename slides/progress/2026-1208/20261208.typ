// 2026/12/08 の進捗報告（下書き）。
// PDF を作るには、リポジトリの直下で次を実行する（同じフォルダに 20261208.pdf ができる）。
//   typst compile --root slides slides/progress/2026-1208/20261208.typ
//
// 素材の出どころ
// - figures/ の図：results/figures/progress/grooveBottomDetection/ からコピーした（issue #35 の進捗報告の素材 M1〜M3・M6・M8・M9）。
// - 表と数値：docs/issues/closed/35-wide-bottom-outliers/progress-material.md の M4・M5・M7・M10。
// - 2枚目：slides/progress/2026-1117/20261117.typ の最後のスライドをコピーし、進捗ログ docs/progress/2026-1117_1208.md をもとに分けた。
// - データの対応：「1周分」は experiments/1014（自動追跡）、「5周分」は experiments/1104 の hist5（2〜5本目をヒストグラムで抽出）。5本を1本ずつ自動追跡した track5 は、結果がほぼ同じことの確認にだけ使う。

#import "../../template/progress.typ": *
#show: progress-slides

#title-slide(date: "2026/12/08")

#slide(title: [11/17 → 12/08])[
  = 完了
  - 溝底範囲が広くなる箇所への対処
    - 溝底範囲の幅の上限を変える（8px→4px）

  #blank
  = 未着手
  - 前のピクセルから2px跳んだら戻す（来住先生のアイデア）
  - 重心法の算出方法を変える
]

// ---- 実験条件と言葉 ----

#slide(title: [実験条件])[
  - 比べる条件：*溝底範囲の幅の上限*（変更前8px、変更後4px） \
    #note[幅の上限を超える溝底範囲からは、溝底点を求めない]
  - データ
    - 1周分：自動追跡で選んだ溝1本
    - 5周分：1本目を自動追跡し、2\~5本目をヒストグラムで抽出 \
      #note[5本を1本ずつ自動追跡しても結果はほぼ同じ（変更前の外れ値の数26と25、変更後の溝底点は全列で一致）]
]

#slide(title: [言葉の定義])[
  - *局所的なずれ*：選んだ溝底点のyと、前後10列（計21列）のyの中央値との差[px]
  - *外れ値*：局所的なずれの絶対値が1pxを超える溝底点
]

// ---- 1. 実装内容の説明 ----

#slide(title: [自動追跡で復元した音声の外れ値], title-note: [（1周分）])[
  図：#cl(fig-blue)[従来法]（manual）と#cl(fig-orange)[自動追跡]（tracking）で復元した音声の波形の一部

  #note[※従来法で外れ値が生じないのは、該当する溝底点がヒストグラムの帯の外にあり、前後の列から補間されたためである]

  #fig-at(
    ..cell-full(top: 160pt),
    image("figures/waveform_manualVsTrack_origD_inclBound_centroid_1014_710-720ms.png"),
  )
]

#slide(title: [外れ値付近の溝底範囲], title-note: [（1周分、8枚目の写真）])[
  #side-text[
    図：溝底範囲の#cl(fig-red)[始め]・#cl(fig-yellow)[終わり]と自動追跡で選んだ溝底点（下）と、その写真（上）

    - #cl(fig-green)[幅5以上]の溝底範囲から求めた点が、#cl(fig-magenta)[幅4以下]の溝底範囲から求めた点や溝底の暗い線より下に位置する
    - 溝底範囲の終わりが、溝底の下側の明るさが中程度の領域（溝の斜面？）まで延びている
  ]

  #fig-at(
    ..cell-side(),
    image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img8_715-716ms_grooveBtmRange.png"),
    marks: (mark-rect(0.49, 0.228, 0.08, 0.11),),
  )
]

#slide(title: [外れ値付近の暗度の立体表示], title-note: [（1周分、8枚目の写真）])[
  #cols[
    左：写真に重ねた溝底範囲の#cl(fig-red)[始め]・#cl(fig-yellow)[終わり]と#cl(fig-green)[溝底点] \
    #note[色の縦線：暗度の分布を求めた3列]
  ][
    右：暗度の立体表示 \
    #note[緑の線：溝底点、灰色の面：しきい値$D_"th"$]
  ]

  #fig-at(
    ..cell-left(top: 175pt),
    image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img8_715-716ms_grooveBtmRange_profileColumns.png"),
  )
  #fig-at(
    ..cell-right(top: 175pt),
    image("figures/grooveOnDarkness3d_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
  )
]
#slide(title-pre-note: [（参考）], title: [外れ値を減らす手法（1）], title-note: [（当初想定した手法）])[
  - *追跡のパラメータの変更*：溝底点を探す範囲などを変える \
    #note[ねらい：追跡が溝から外れた溝底点を選ぶのを防ぐ]
    - 外れ値は減らない（外れ値の点のずれは、探す範囲2pxの内側） \
      探す範囲を1pxにすると、|振幅|>0.8のサンプルが2→22に増える（1周分）
    - ヒストグラムで抽出する2\~5本目には効かない
  - *外れ値の除去と補間*：溝を選んだ後で外れ値を除き、補間する \
    #note[ねらい：原因によらず、局所的なずれの大きさから外れ値を除く]
    - 外れ値26→2、|振幅|>1のサンプル32→17（5周分）
    - 11列以上続く外れ値は、前後の中央値も一緒に動くため検出できない

  →外れ値が生じる原因から調べ直す
]

#slide(title: [溝底範囲の幅ごとの局所的なずれ], title-note: [（5周分）])[
  #tbl(
    columns: 10,
    align: (left,) + (right,) * 9,
    header: ([幅[px]], [0], [1], [2], [3], [4], [5], [6], [7], [8]),
    [点の数], [215], [33,494], [98,155], [26,952], [1,493], [75], [26], [2], [1],
    [ずれの最大[px]], [0.509], [0.967], [0.936], [0.932], [0.962], [*1.487*], [*1.842*], [*1.846*], [*1.342*],
    [外れ値の数], [0], [0], [0], [0], [0], [*6*], [*17*], [*2*], [*1*],
  )

  - 外れ値の26点はすべて幅5以上 \
    #note[幅5以上の点は全体の0.06%]
  - 幅4以下の点の局所的なずれは、最大0.967pxで1pxを超えない

  →幅5以上の溝底範囲の重心が、外れ値の原因
]

#slide(title-pre-note: [（参考）], title: [外れ値を減らす手法（2）], title-note: [（原因に基づく手法）])[
  #tbl(
    columns: 4,
    align: (left, left, right, right),
    header: ([手法], [概要], [外れ値 \ の数], [|振幅|>0.8の \ サンプル数]),
    [（変更前）], [—], [26], [56],
    [幅の上限の変更], [幅5以上の溝底範囲からは、溝底点を求めない \ （8px→4px）], [*0*], [*9*],
    [重心の再計算], [幅5以上の溝底範囲だけ、最も暗い行と \ その上下2行で重心を求め直す], [0], [21],
    [重みの変更], [すべての溝底範囲で、重心の重みを \ 「暗度−しきい値」に変える], [2], [—],
  )
  #note[5周分。「—」：数えていない]
]

#slide(title-pre-note: [（参考）], title: [外れ値を減らす手法（2）], title-note: [（続き）])[
  - *幅の上限の変更*：パラメータを変えるだけで、外れ値も|振幅|>0.8も最も少ない \
    →採用
    - 上限を4にするのは、幅4以下の点の局所的なずれが1pxを超えないため
  - *重心の再計算*：求め直した重心にも約0.45pxのずれが残る \
    →新しい計算方法を足すほどの差は無いため、不採用
  - *重みの変更*：すべての溝底点が変わり、外れ値も2点残る \
    →幅4以下の点の小さな跳びも消えるため、保留（今後検討）
]

// ---- 2. 結果 ----

#slide(title: [幅の上限を8→4に変えた結果], title-note: [（1周分）])[
  #cols[
    左：#cl(fig-yellow)[変更前]と#cl(fig-magenta)[変更後]に選んだ溝底点（下）と、その写真（上）
  ][
    右：#cl(fig-orange)[変更前]と#cl(fig-blue)[変更後]の波形の一部
  ]

  #fig-at(
    ..cell-left(top: 160pt),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
    marks: (mark-oval(0.48, 0.27, 0.09, h: 0.07),),
  )
  #fig-at(
    ..cell-right(top: 160pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_714-717ms.png"),
  )
]

#slide(title: [変更前後の外れ値と振幅の数])[
  #tbl(
    columns: 3,
    align: (left, center, center),
    header: ([変更前→変更後], [1周分], [5周分]),
    [外れ値の数], [1→*0*], [26→*0*],
    [|振幅|>1のサンプル数], [1→*0*], [32→*0*],
    [|振幅|>0.8のサンプル数], [2→1], [56→9],
    [変わった列], [7], [106],
    [（幅5以上／補間していた列／幅4以下）], [（7／0／*0*）], [（104／2／*0*）],
  )

  - 幅4以下の点を採っていた列は、1列も変わらない
  - 補間していた2列は、隣の幅5以上の点が補間に変わったため変わる
  - 変更後も|振幅|>0.8で残るのは幅1\~3の点 \
    #note[局所的なずれは最大0.935pxで、不連続な変化ではない]
]

// ---- 3. 結果の考察 ----

#slide(title: [変更後も残る溝底位置の局所的な変位], title-note: [（5周分）])[
  #cols[
    左：4本目の溝で変更前と変更後に選んだ溝底点（下）と、その写真（上）
  ][
    右：変更前と変更後の波形の一部
  ]

  #fig-at(
    ..cell-left(top: 160pt),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2718-2719ms.png"),
    marks: (mark-rect(0.38, 0.27, 0.29, 0.09),),
  )
  #fig-at(
    ..cell-right(top: 160pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2717-2720ms.png"),
  )
]

#slide(title: [変更後も残る溝底位置の局所的な変位], title-note: [（続き）])[
  - 変更前は、19列に幅5の点が2列、幅4の点が2列、幅5の点が15列の順に並ぶ \
    →幅5の点が多く続くため前後の中央値も同時に変化し、外れ値として検出されない
  - 変更後：幅5の17点は補間され、|振幅|の最大は1.228→0.777
  - 溝底の暗い線そのものが、約1px下方へ変位している \
    →変更後も、振幅が0.7\~0.8に偏った区間が残る

  #blank
  針が溝の斜面の一部を削り、溝底が部分的に広がった箇所の影と思われる \
  →溝の形状か影かを、画像の暗度だけで区別できる？
]

#slide(title: [幅の大きい溝底範囲の点の補間への置き換え], title-note: [（1周分）])[
  #side-text[
    図：変更前と変更後に選んだ溝底点（下）と、その写真（上）

    - 溝底範囲が上下に1行ずつ広がり、幅5となった4列 \
      →重心はずれていないが、補間に置き換わる
    - 5周分では78点が置き換わる \
      #note[yの変化：中央値0.45px、最大1.24px]

    →暗度のしきい値で溝底を決める限り避けられない欠点として許容する
  ]

  #fig-at(
    ..cell-side(),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_671-672ms.png"),
    marks: (mark-oval(0.5, 0.265, 0.09, h: 0.06),),
  )
]

// ---- 4. 検討事項・今後の方針 ----

#slide(title: [幅の上限の変更前から残る課題])[
  - 高解像度化した画像では未確認 \
    #note[→高解像度化の検討の中で確かめる]
  - 溝底が部分的に広がった箇所では、溝底点が溝底の中央からやや外れる
    - 5周分の4本目の溝で約1px、振幅0.7\~0.8 \
      →溝の形状か影か？
]

#slide(title: [幅の上限の変更で生じた課題])[
  - 外れ値でない点も補間に置き換わる
    - 5周分で78点。溝底の上にある点も置き換わる \
      →重みの変更と組み合わせ、幅の上限を上げる？
  - 別の画像・撮影条件や、同じ画像の他の部分では、溝底範囲の幅が5以上になりうる \
    #note[→溝底点が長く途切れたら、幅の上限を見直す]
]
#slide(title: [12/08 → MM/DD])[
  - #sym.zws
]
