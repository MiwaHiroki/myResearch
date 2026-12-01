// 2026/12/08 の進捗報告（下書き）。
// PDF を作るには、リポジトリの直下で次を実行する（同じフォルダに 20261208.pdf ができる）。
//   typst compile --root slides slides/progress/2026-1208/20261208.typ
//
// 素材の出どころ
// - figures/ の図：results/figures/progress/grooveBottomDetection/ からコピーした（issue #35 の進捗報告の素材 M1〜M3・M6・M8・M9）。
// - 表と数値：docs/issues/closed/35-wide-bottom-outliers/progress-material.md の M4・M5・M7・M10。
// - 2枚目：slides/progress/2026-1117/20261117.typ の最後のスライドをコピーし、進捗ログ docs/progress/2026-1117_1208.md をもとに分けた。
// - データの対応：「1周分」は experiments/1014（自動追跡）、「5周分」は experiments/1104（提案法と正解データ）。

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
  - 比べる条件：*溝底区間の幅の上限*（変更前8px、変更後4px） \
    #note[幅の上限を超える溝底区間からは、溝底点を求めない]
  - データ
    - 1周分：自動追跡で選んだ溝1本
    - 5周分（提案法）：1本目を自動追跡し、2\~5本目をヒストグラムで抽出
    - 5周分（正解データ）：5本の溝を1本ずつクリックして自動追跡
]

#slide(title: [言葉の定義])[
  - *局所的なずれ*：選んだ溝底点のyと、前後10列（計21列）のyの中央値との差[px]
  - *外れ値*：局所的なずれの絶対値が1pxを超える溝底点
]

// ---- 1. 実装内容の説明 ----

#slide(title: [自動追跡で復元した音声の外れ値], title-note: [（1周分）])[
  図：#cl(fig-blue)[従来法（manual）]と#cl(fig-orange)[自動追跡（tracking）]で復元した音声の波形の一部

  #note[※従来法で外れ値が生じないのは、該当する溝底点がヒストグラムの帯の外にあり、前後の列から補間されたためである]

  #fig-at(
    ..cell-full(top: 160pt),
    image("figures/waveform_manualVsTrack_origD_inclBound_centroid_1014_710-720ms.png"),
  )
]

#slide(title: [外れ値付近の溝底区間], title-note: [（1周分、8枚目の写真）])[
  #side-text[
    図：溝底区間の#cl(fig-red)[始め]・#cl(fig-yellow)[終わり]と自動追跡で選んだ溝底点（下）と、その写真（上）

    - #cl(fig-green)[幅5以上の溝底区間から求めた点]が、#cl(fig-magenta)[幅4以下の溝底区間から求めた点]や溝底の暗い線より下に位置する
    - 溝底区間の終わりが、溝底の下側の明るさが中程度の領域（溝の斜面？）まで延びている
  ]

  #fig-at(
    ..cell-side(),
    image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img8_715-716ms_grooveBtmRange.png"),
    marks: (mark-rect(0.49, 0.69, 0.08, 0.11),),
  )
]

#slide(title: [しきい値付近の暗さによる溝底区間の拡大])[
  #side-text[
    図：外れ値付近の3列の暗さの分布 \
    #note[黒の横線：しきい値$D_"th"$、色の縦線：各列の重心（=溝底点）]

    - y=289\~291の暗さが0.59\~0.62 \
      →しきい値をわずかに上回る列では、溝底区間がy=291まで広がる
    - 重心：#cl(fig-blue)[286.53]→#cl(fig-orange)[287.92]→#cl(fig-gold)[288.39] \
      #note[区間が片側に1行広がるごとに、重心が約0.45pxずれる]
  ]

  #fig-at(
    ..cell-side(),
    image("figures/darknessProfile_origD_inclBound_centroid_1014_img8_715-716ms.png"),
  )
]

#slide(title: [溝底区間の幅ごとの局所的なずれ], title-note: [（5周分、提案法）])[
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
]

#slide(title: [外れ値を減らす手法の比較], title-note: [（5周分、提案法）])[
  #tbl(
    columns: 5,
    align: (left, right, right, right, center),
    header: ([手法], [外れ値の数], [|振幅|>1の \ サンプル数], [変わった列 \ （うち幅4以下）], [採否]),
    [（変更前）], [26], [32], [—], [—],
    [幅の上限の変更（8→4）], [*0*], [*0*], [106（*0*）], [採用],
    [追跡のパラメータの変更], [減少せず], [—], [—], [不採用],
    [外れ値の除去と補間], [2], [17], [28（0）], [不採用],
    [幅5以上の区間の重心の再計算], [0], [0], [104（0）], [不採用],
    [重みの変更（暗さ−しきい値）], [2], [—], [全列], [保留],
  )

  #note[
    ※外れ値の除去：11列以上連続する外れ値を検出できない \
    ※重心の再計算：最も暗い行の上下2行で計算し直すが、約0.45pxのずれが残る \
    ※「—」：数えていない
  ]
]

// ---- 2. 結果 ----

#slide(title: [幅の上限を8→4に変えた結果], title-note: [（1周分）])[
  #cols[
    左：#cl(fig-yellow)[変更前]と#cl(fig-magenta)[変更後]に選んだ溝底点（下）と、その写真（上）
  ][
    右：#cl(fig-orange)[変更前]と#cl(fig-blue)[変更後]の波形の一部 \
    #note[#cl(fig-blue)[点]：溝底点が変わった列]
  ]

  #fig-at(
    ..cell-left(top: 160pt),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
    marks: (mark-oval(0.48, 0.715, 0.09, h: 0.07),),
  )
  #fig-at(
    ..cell-right(top: 160pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_714-717ms.png"),
  )
]

#slide(title: [変更前後の外れ値と振幅の数])[
  #tbl(
    columns: 4,
    align: (left, center, center, center),
    header: ([変更前→変更後], [1周分], [5周分 \ （提案法）], [5周分 \ （正解データ）]),
    [外れ値の数], [1→*0*], [26→*0*], [25→*0*],
    [|振幅|>1のサンプル数], [1→*0*], [32→*0*], [31→*0*],
    [|振幅|>0.8のサンプル数], [2→1], [56→9], [55→9],
    [変わった列（うち幅4以下）], [7（*0*）], [106（*0*）], [106（*0*）],
  )

  - 幅4以下の点を採っていた列は、1列も変わらない
  - 変更後も|振幅|>0.8で残るのは幅1\~3の点 \
    #note[局所的なずれは最大0.935pxで、不連続な変化ではない]
]

// ---- 3. 結果の考察 ----

#slide(title: [変更後も残る溝底位置の局所的な変位], title-note: [（5周分）])[
  #cols[
    左：4本目の溝で#cl(fig-yellow)[変更前]と#cl(fig-magenta)[変更後]に選んだ溝底点（下）と、その写真（上）
  ][
    右：#cl(fig-orange)[変更前]と#cl(fig-blue)[変更後]の波形の一部 \
    #note[#cl(fig-blue)[点]：溝底点が変わった列]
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
  - 幅5の点が17列連続していた \
    →前後の中央値も同時に変化するため、外れ値として検出されない
  - 変更後：17列は補間され、|振幅|の最大は1.228→0.777
  - 溝底の暗い線そのものが、約1px下方へ変位している \
    →変更後も、振幅が0.7\~0.8に偏った区間が残る

  #blank
  針が溝の斜面の一部を削り、溝底が部分的に広がった箇所の影と思われる \
  →溝の形状か影かを、画像の暗さだけで区別できる？
]

#slide(title: [幅の大きい溝底区間の点の補間への置き換え], title-note: [（1周分）])[
  #side-text[
    図：#cl(fig-yellow)[変更前]と#cl(fig-magenta)[変更後]に選んだ溝底点（下）と、その写真（上）

    - 溝底区間が上下に1行ずつ広がり、幅5となった4列 \
      →重心はずれていないが、補間に置き換わる
    - 5周分では78点が置き換わる \
      #note[yの変化：中央値0.45px、最大1.24px]

    →暗さのしきい値で溝底を決める限り避けられない欠点として許容する
  ]

  #fig-at(
    ..cell-side(),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_671-672ms.png"),
    marks: (mark-oval(0.5, 0.71, 0.09, h: 0.06),),
  )
]

// ---- 4. 検討事項・今後の方針 ----

#slide(title: [幅の上限の変更後も残る課題])[
  - 外れ値でない点も補間に置き換わる
    - 5周分で78点。溝底の上にある点も置き換わる \
      →重みの変更と組み合わせ、幅の上限を上げる？
  - 溝底位置の局所的な変位が残る
    - 5周分の4本目の溝で約1px、振幅0.7\~0.8 \
      →溝の形状か影か？
  - 幅4以下の点でも、約0.9pxの不連続な変化が残る
    - 溝底区間全体が1行ずれると生じる \
      →重心の重みを「暗さ−しきい値」にする（試行では、ずれが0.75pxを超える点が193→0）
]

// ---- 5. 補足・参考事項 ----

#slide(title: [その他の課題], title-note: [（参考）])[
  - 11列以上連続する外れ値を検出できない \
    #note[→連続した外れ値を検出する指標を作る]
  - 高解像度化した画像では未確認 \
    #note[→高解像度化の検討の中で確かめる]
  - 従来法（幅の上限8）と自動追跡（幅の上限4）の溝底点が一致しない \
    #note[→両者の比較方法を決め直す]
  - 他のレコード・撮影条件では、溝底そのものの幅が5以上になりうる \
    #note[→溝底点が長く途切れたら、幅の上限を見直す]
]

#slide(title: [12/08 → MM/DD])[
  - #sym.zws
]
