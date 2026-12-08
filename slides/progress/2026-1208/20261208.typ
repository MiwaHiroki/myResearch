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
  - 外れ値への対処
    - 溝底範囲の幅の上限を変える（8px→4px）
  - 現在の手法で何本の溝を抽出できるか実験

  #blank
  = 未着手
  - 外れ値への対処
    - 前のピクセルから離れたら外れ値と見なし補間する
    - 重心法の算出方法を変える
]

// ---- データと言葉 ----

#slide(title: [データの概要と言葉の定義])[
  - データ
    - 1周分：自動追跡で選んだ溝1本
    - 5周分：1本目を自動追跡し、2\~5本目を*ヒストグラムで*抽出
  - *局所的なずれ*：ある溝底点のy座標とその前後10列（計21列）の \
    y座標の中央値との差[px]
  - *外れ値*：局所的なずれの絶対値が1pxを超える溝底点
]

// ---- 1. 実装内容の説明 ----

#slide(title: [自動追跡で作成した音声の波形の外れ値])[
  図：#cl(fig-magenta)[手動追跡]と#cl(fig-green)[自動追跡]で作成した音声（1周分）の波形の一部 \
  #note[→外れ値が生じる原因は自動追跡にある？]

  // #note[※手動で選んだ溝で外れ値が生じないのは、該当する溝底点がヒストグラムの帯の外にあり、前後の列から補間されたためである]

  #fig-at(
    ..cell-full(top: 160pt),
    image("figures/waveform_manualVsTrack_origD_inclBound_centroid_1014_710-720ms.png"),
  )
]

// #slide(title: [外れ値を減らす手法], title-note: [（当初想定した手法）])[
#slide(title: [外れ値を減らす手法], title-note: [（当初の想定）])[
  - *自動追跡のパラメータの変更*：溝底点を探す範囲などを変える \
    // #note[←追跡が溝から外れた溝底点を選ぶのを防ぎたい]
    - 外れ値は減らない\
      \+ 探す範囲を狭くすると溝を見失う
    - ヒストグラムで抽出する2\~5本目には効果がない
  - *外れ値の除去と補間*：溝を選んだ後に外れ値を取り除き、補間する \
    // #note[←局所的なずれの大きさをもとに外れ値を取り除きたい]
    - 長く続く外れ値(cf. p17)は原理的に検出しにくい \
      →外れ値を除去しきれない

  →外れ値が生じる原因から調べ直す
]

#slide(title: [外れ値付近の画像と溝底点], title-note: [（p4の該当部分）])[
  #side-text(left: 400pt)[
    図：ある画像において#cl(fig-magenta)[手動] / #cl(fig-green)[自動]追跡で \
    　　選択された溝底点とその溝底範囲

    - p4の波形中の外れ値の原因は \
      図中央の緑の3点
      // #note[ほかの列では、どちらも同じ点を選ぶ]
      - 溝底範囲の終わりが溝の斜面まで延びている
      - 手動追跡では偶然選択されていなかった
    
    →点の抽出方法を見直す
  ]

  #fig-at(
    ..cell-side(left: 420pt),
    image("figures/grooveOnImage_manualVsTrack_origD_inclBound_centroid_1014_img8_715-716ms_grooveBtmRange.png"),
    marks: (mark-rect(0.49, 0.228, 0.08, 0.11),),
  )
]

#slide(title: [外れ値付近の画像と暗度], title-note: [（p4の該当部分）])[
  // #cols[
  //   左：#cl(fig-green)[溝底点]とその溝底範囲 \
  //   #note[縦線：右の図で凡例に示した3列]
  // ][
  //   右：暗度の立体表示に、溝底点としきい値$D_"th"$の面を重ねたもの \
  //   #note[暗度$D = 1 - I \/ 255$（$I$：画素値0\~255）]
  // ]
  溝底範囲が広くなった部分の \
  画像と溝底点(左)、暗度の立体表示(右)

  #note[（重心の算出式をここに書く）]

  #fig-at(
    ..cell-left(top: 175pt),
    image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img8_715-716ms_grooveBtmRange_profileColumns.png"),
  )
  #fig-at(
    ..cell-right(top: 100pt),
    image("figures/grooveOnDarkness3d_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
  )
]

#slide(title: [溝底範囲の幅ごとの局所的なずれ], title-note: [（5周分）])[
  表：自動追跡で選択された溝底点について、溝底範囲の幅ごとの \
  　　点の数、局所的なずれの最大値、外れ値の数 \
  　　#note[※平坦面が溝底と認識されないように、赤点～黄点の距離が8\[px\]以下の部分を溝底としている]

  #tbl(
    columns: 10,
    align: (left,) + (right,) * 9,
    header: ([幅[px]], [0], [1], [2], [3], [4], [5], [6], [7], [8]),
    [点の数], [215], [33,494], [98,155], [26,952], [1,493], [75], [26], [2], [1],
    [最大のずれ[px]], [0.509], [0.967], [0.936], [0.932], [0.962], [*1.487*], [*1.842*], [*1.846*], [*1.342*],
    [外れ値の数], [0], [0], [0], [0], [0], [*6*], [*17*], [*2*], [*1*],
  )

  - 外れ値の26点：すべて溝底範囲の幅が5以上 \
    // #note[幅5以上の点104点は、選んだ溝底点全体の0.06%]
    ⇔溝底範囲の幅が4以下の点の局所的なずれは1pxを超えない \
    　=外れ値と見なされない

→溝底範囲の幅が5以上の点が外れ値の原因
]

#slide(title: [外れ値を減らす手法（2）], title-note: [（原因に基づく手法）])[
  表：原因に基づく3つの手法の概要と \
  　　それぞれの手法で作成した音声の外れ値とサンプルの数（5周分）

  #tbl(
    columns: 4,
    align: (left, left, right, right),
    header: ([手法], [概要], [外れ値 \ の数], [|振幅|>0.8の \ サンプル数]),
    [（変更前）], [—], [26], [56],
    [幅の上限の変更], [幅5以上の溝底範囲からは、溝底点を求めない], [*0*], [*9*],
    [重心の再計算], [幅5以上の溝底範囲だけ、最も暗い行と \ その上下2行で重心を求め直す], [0], [21],
    [重みの変更], [すべての溝底範囲で、重心の重みを \ 「暗度−しきい値」に変える], [2], [—],
  )
  #note[※「—」：数えていない]
]

#slide(title: [外れ値を減らす手法（2）], title-note: [（続き）])[
  - *幅の上限の変更*：パラメータを変えるだけで済む\ 外れ値の数・|振幅|>0.8のサンプル数が最も少ない
    // - 上限を4にするのは、幅4以下の点の局所的なずれが1pxを超えないため
  - *重心の再計算*：計算し直しても溝底の線から約0.45pxずれる（メモ：振幅はどう？） \
    →新しい計算方法を足すほどの差は無いため不採用
  - *重みの変更*：すべての溝底点のy座標が変わり、外れ値も2点残る \
    →保留（今後検討）

  #blank
  →*幅の上限を8→4に変える手法を採用* \
  #note[※そもそも外れ値となる溝底点を抽出しない、という考え方]
]

// ---- 2. 結果 ----

#slide(title: [実験条件])[
  - 比べる条件：*溝底範囲の幅の上限*（変更前8px→変更後4px） \
    #note[幅の上限を超える溝底範囲からは、溝底点を求めない]
  - 比べたデータ：1周分と5周分 \
    - 2\~5周分はヒストグラムを使って溝底点を選択 \ （5周分の5本を1本ずつ自動追跡しても結果はほぼ同じ）
]

#slide(title: [溝底点の座標が変わった列数])[
  表：溝底点のy座標が変わった列の数を \
  　　変更前の列の状態ごとに分類して数えたもの

  #tbl(
    columns: 4,
    align: (left, right, right, left),
    header: ([変更前の列の状態], [1周分], [5周分], [変更後]),
    [幅5以上の点（外れ値）], [1], [26], [溝底点を抽出せず、補間],
    [幅5以上の点（外れ値でない）], [6], [78], [溝底点を抽出せず、補間(※)],
    [点を採れず補間していた列], [0], [2], [補間した位置が少し動く],
    [幅4以下の点], [0], [0], [変わらない],
    [合計], [7], [106], [],
  )

  ※外れ値でなかった幅5以上の点も抽出されなくなる
  // - 補間していた2列は、隣の列の溝底点が補間に変わったため動く（←細かすぎる）
]

#slide(title: [音声の全区間の波形とスペクトログラム], title-note: [（1周分）])[
  #cols[
    左：#cl(fig-azure)[変更前]と#cl(fig-green)[変更後]の音声の波形 \
    #note[（変更後を上に重ねて描いたもの）]
  ][
    右：変更前（上）と変更後（下）の \
    音声のスペクトログラム
  ]

  #fig-at(
    ..cell-left(top: 175pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014.png"),
  )
  #fig-at(
    ..cell-right(top: 175pt),
    image("figures/spectrogram_wTh8VsWTh4_origD_inclBound_centroid_track_1014.png"),
  )
]

#slide(title: [音声の全区間の波形とスペクトログラム], title-note: [（5周分）])[
  #cols[
    左：変更前と#cl(fig-orange)[変更後]の音声の波形 \
    #note[（変更後を上に重ねて描いたもの）]
  ][
    右：変更前（上）と変更後（下）の \
    音声のスペクトログラム
  ]

  #fig-at(
    ..cell-left(top: 175pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104.png"),
  )
  #fig-at(
    ..cell-right(top: 175pt),
    image("figures/spectrogram_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104.png"),
  )
]

#slide(title: [外れ値が取り除かれた例], title-note: [（1周分）])[
  #cols[
    左：#cl(fig-azure)[変更前]と#cl(fig-green)[変更後]に選んだ溝底点（下）と、その写真（上）
  ][
    右：変更前と変更後の波形の一部
  ]
  #note[変更前に丸の位置で選んだ幅5以上の3点（うち外れ値1点）は、変更後は補間された。]

  #fig-at(
    ..cell-left(top: 175pt),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
    marks: (mark-oval(0.48, 0.27, 0.09, h: 0.07),),
  )
  #fig-at(
    ..cell-right(top: 175pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_714-717ms.png"),
  )
]

#slide(title: [外れ値でない溝底点が補間に置き換わった例], title-note: [（1周分）])[
  #side-text[
    図：変更前と変更後に選んだ溝底点（下）と、その写真（上）

    - 溝底範囲が上下に1行ずつ広がり、幅5となった4列 \
      →重心はずれていないが、補間に置き換わる
    - 5周分では78点が置き換わる \
      #note[この78点のyの変化：中央値0.45px、最大1.24px]

    →暗度のしきい値で溝底を決める限り避けられない欠点として許容する
  ]

  #fig-at(
    ..cell-side(),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_671-672ms.png"),
    marks: (mark-oval(0.5, 0.265, 0.09, h: 0.06),),
  )
]

// ---- 3. 結果の考察 ----

#slide(title: [幅の上限の変更で対処できない箇所], title-note: [（5周分）])[
  #cols[
    左：ヒストグラムで抽出した4本目の溝で#cl(fig-azure)[変更前]と#cl(fig-orange)[変更後]に選んだ溝底点（下）と、その写真（上）
  ][
    右：変更前と変更後の波形の一部
  ]

  #fig-at(
    ..cell-left(top: 195pt),
    image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2718-2719ms.png"),
    marks: (mark-rect(0.38, 0.27, 0.29, 0.09),),
  )
  #fig-at(
    ..cell-right(top: 160pt),
    image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2717-2720ms.png"),
  )
]

#slide(title: [幅の上限の変更で対処できない箇所], title-note: [（続き）])[
  - 変更前は、19列に幅5の点が2列、幅4の点が2列、幅5の点が15列の順に並ぶ \
    →幅5の点が多く続くため前後の中央値も同時に変化し、外れ値として検出されない
  - 変更後：幅5の17点は補間され、この19列の|振幅|の最大は1.228→0.777
  - しかし、溝底の暗い線そのものが約1px下方へ変位している \
    →変更後も、振幅が0.7\~0.8となる区間が残る

  #blank
  針が溝の斜面の一部を削り、溝底が部分的に広がった箇所の影と思われる \
  →溝底範囲の幅の上限だけでは対処できない
]

// ---- 4. 検討事項・今後の方針 ----

#slide(title: [課題])[
  = 幅の上限の変更前から残る課題
  - 高解像度化した画像では未確認
  - 溝底が部分的に広がった箇所への対処（溝の形状か影か？）
  - 幅4以下の溝底範囲で残る小さな不連続な変化（重みの変更？）
  - 11列以上続く外れ値を、外れ値の定義では検出できない

  #blank
  = 幅の上限の変更で生じた課題
  - 外れ値でない点も補間に置き換わる
  - 別の画像・撮影条件では、溝底範囲の幅が5以上になりうる
]

// ==== 広い範囲を写した画像からの複数本の溝の抽出（issue #40） ====
// 素材：docs/issues/40-multi-groove-wide-image/ の experiment-1.md（数値）と progress-material.md の M1・M2（図）。
// 「ある写真」は写真5（DSC1111-00004-wide）、「7番目・3番目・1番目のセグメント」は素材の区間7・区間3・区間1。

// ---- 1. 実装内容の説明 ----

#slide(title: [広い範囲を写した画像からの複数本の溝の抽出])[
  幅の上限4などは、これまでの画像で決めた値（p19の課題） \
  →別の場所を写した画像でも、今の方法が使えるかを確かめる

  - これまでの画像：盤面の一部の帯で、溝は約17本写る \
    #note[この範囲では、溝底の写り方はどの溝もほぼ同じ]
  - 広い範囲を写した画像：溝底の写り方が場所によって違う \
    #note[全体的に明るい所、溝底の上側と下側で明るさが違う所がある]

  →暗度のしきい値が固定なので、写り方の違う溝では溝底点を抽出できない？
]

#slide(title: [ヒストグラムによる溝の選び方])[
  5周分の2\~5本目と同じ方法で、写真ごとに溝を選ぶ

  + クリックした溝を自動追跡し、9次の多項式を当てはめる
  + 写真のすべての溝底点のy座標から、その多項式を引く
  + 引いた後のy座標のヒストグラムの山を、溝の中心とする
  + 山の中心±3pxの*帯*に入った溝底点を、その溝の点とする \
    #note[帯に溝底点が無い列は、前後の列から補間する]

  #blank
  ※今の方法は、クリックした溝より内側の溝しか選べない \
  　→この実験では、内側と外側の両方の山を選んだ
]

// ---- 2. 結果 ----

#slide(title: [実験条件])[
  - 比べる条件：*選ぶ溝の本数* \
    #note[クリックした87周目の溝の外側・内側から、5・10・15本ずつ選ぶ]
    - 11周分：82\~92周目
    - 21周分：77\~97周目
    - 31周分：72\~102周目
  - 溝の番号は、外側（画像の下）から内側（画像の上）へ増える \
    #note[これまでの5周分は87\~91周目にあたる]
  - 溝底範囲の幅の上限4px、帯±3px
]

#slide(title: [欠損に関する言葉の定義])[
  - *欠損*：帯の中に溝底点が無く、前後の列から補間した列
  - *最長の連続欠損*：1本の溝で、欠損が続いた最も長い列の数

  #blank
  欠損した列を、溝底点がどこにあるかで2つに分ける
  - *帯の段階の欠損*：帯の外（溝の間隔の半分以内）に溝底点がある列 \
    #note[←溝底点は抽出できたが、帯から外れた]
  - *検出の段階の欠損*：溝の間隔の半分以内に溝底点が無い列 \
    #note[←溝底点そのものが抽出されなかった]
]

#slide(title: [溝を抽出できたかの判定の基準])[
  写真ごとに、溝1本が次の3つをすべて満たせば、抽出できたとする

  + 隣の山との間隔が、その写真の山の間隔の中央値の0.5\~1.5倍 \
    #note[←外れたら、溝を飛ばした / 取り違えたとみなす]
  + 欠損が20列以下、かつ最長の連続欠損が40列以下 \
    #note[※幅の上限が8pxのときに、5周分で決めた値]
  + 写真に溝底点を重ねた図を目視し、溝底に乗っている
]

#slide(title: [選ぶ溝の本数ごとの欠損])[
  表：すべての写真の欠損の合計とその内訳、最長の連続欠損の最大、\
  　　判定の(2)を満たさない溝の数

  #tbl(
    columns: 6,
    align: (left, right, right, right, right, right),
    header: ([溝], [欠損の \ 合計[列]], [帯の \ 段階], [検出の \ 段階], [最長の \ 連続欠損], [(2)を満たさ \ ない溝]),
    [21周分の溝（77\~97周目）], [854], [27], [*827*], [22], [9],
    [31周分で加えた溝 \ （72\~76周目、98\~102周目）], [2,323], [*1,822*], [501], [*239*], [17],
  )
  #note[※(2)を満たさない溝：写真1枚の溝1本ずつ数えた数。(1)の山の間隔は、どの溝も満たした]

  →溝を増やしたときに増える欠損は、 \
  　溝底点の抽出ではなく、帯による選び方で生じる
]

#slide(title: [補間が少ない例])[
  図：ある写真の左から7番目のセグメントで、#cl(fig-orange)[ヒストグラムで選択された溝底点] \
  　　と補間した点（interpolated）（左から11・21・31周分） \
  　　#note[#cl(fig-green)[87周目]は自動追跡で選択。すべての溝底点（all points）も重ねた]

  #fig-at(31.3pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg7_grooveNo82-92.png"))
  #fig-at(253.6pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_21cyc_img5_seg7_grooveNo77-97.png"))
  #fig-at(475.9pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg7_grooveNo72-102.png"))
]

#slide(title: [周回数によらずまばらな補間の例])[
  図：同じ写真の左から3番目のセグメント（左から11・21・31周分） \
  #note[周回数によらず、帯の外にも溝底点が無い短い補間がまばらに現れる（検出の段階の欠損） \
  →幅の上限4で溝底点を求めなかった列と思われる（p16と同じ現象と思われる）]

  #fig-at(31.3pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg3_grooveNo82-92.png"))
  #fig-at(253.6pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_21cyc_img5_seg3_grooveNo77-97.png"))
  #fig-at(475.9pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg3_grooveNo72-102.png"))
]

#slide(title: [周回数とともに補間が増える例])[
  図：同じ写真の左端のセグメント（左から11・21・31周分） \
  #note[11周分では補間が無い。21周分で外側の溝に短い補間が現れ、 \
  31周分では外側と内側の溝で補間が長く続く]

  #fig-at(31.3pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg1_grooveNo82-92.png"))
  #fig-at(253.6pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_21cyc_img5_seg1_grooveNo77-97.png"))
  #fig-at(475.9pt, 182pt, 212.3pt, 216pt,
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg1_grooveNo72-102.png"))
]

#slide(title: [帯から外れて選択されない溝底点], title-note: [（p28の該当部分）])[
  #cols[
    左：31周分の内側の溝（上の方）
  ][
    右：31周分の外側の溝（下の方）
  ]
  補間した点の付近に溝底点（all points）があるが、 \
  帯から外れて選択されない

  #fig-at(..cell-left(top: 205pt),
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg1_grooveNo72-102.png"),
    crop: (0.142, 0.14, 0.994, 0.28))
  #fig-at(..cell-right(top: 205pt),
    image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg1_grooveNo72-102.png"),
    crop: (0.142, 0.84, 0.994, 0.95))
]

#slide(title: [11周分の音声の波形とスペクトログラム])[
  #cols[
    左：11周分の音声の波形
  ][
    右：そのスペクトログラム
  ]
  #note[※振幅の絶対値が1を超えたサンプル数：24]

  #fig-at(..cell-left(top: 160pt),
    image("figures/waveform_wideImg_origD_inclBound_centroid_hist_11cyc_grooveNo82-92.png"))
  #fig-at(..cell-right(top: 160pt),
    image("figures/spectrogram_wideImg_origD_inclBound_centroid_hist_11cyc_grooveNo82-92.png"))
]

#slide(title: [21周分の音声の波形とスペクトログラム])[
  #cols[
    左：21周分の音声の波形
  ][
    右：そのスペクトログラム
  ]
  #note[※振幅の絶対値が1を超えたサンプル数：75]

  #fig-at(..cell-left(top: 160pt),
    image("figures/waveform_wideImg_origD_inclBound_centroid_hist_21cyc_grooveNo77-97.png"))
  #fig-at(..cell-right(top: 160pt),
    image("figures/spectrogram_wideImg_origD_inclBound_centroid_hist_21cyc_grooveNo77-97.png"))
]

#slide(title: [31周分の音声の波形とスペクトログラム])[
  #cols[
    左：31周分の音声の波形
  ][
    右：そのスペクトログラム
  ]
  #note[※振幅の絶対値が1を超えたサンプル数：106]

  #fig-at(..cell-left(top: 160pt),
    image("figures/waveform_wideImg_origD_inclBound_centroid_hist_31cyc_grooveNo72-102.png"))
  #fig-at(..cell-right(top: 160pt),
    image("figures/spectrogram_wideImg_origD_inclBound_centroid_hist_31cyc_grooveNo72-102.png"))
]

// ---- 3. 結果の考察 ----

#slide(title: [溝底点が帯から外れる原因])[
  - 帯の位置は、87周目の多項式で傾きを補正したy座標で決める \
    #note[←どの溝も87周目と同じ形で傾いていることを前提にしている]
  - 87周目から離れた溝ほど、87周目の多項式では \
    傾きを補正しきれないと考えられる
  - 帯の幅は固定 \
    →溝の中心が少しずれるだけで、抽出できた溝底点を捨てる
  - 帯の段階の欠損は、写真の左端に集中する \
    #note[p26\~28の写真の72周目：写真全体の欠損400列のうち376列が、左端の1/8にある]

  →2本目以降の溝も、山の中心から自動追跡する？
]

// ---- 4. 検討事項・今後の方針 ----

#slide(title: [課題], title-note: [（複数本の溝の抽出）])[
  - 幅の上限4による、まばらな欠損 \
    #note[87周目の近くの溝でも生じる。欠損の基準（幅の上限8で決めた値）も見直す？]
  - 87周目から離れた溝で、溝底点が帯から外れる
  - 溝底の写り方の違いが、帯から外れる原因かは未確認
  - 振幅の絶対値が1を超えるサンプルの原因は未確認
]

#slide(title: [12/08 → MM/DD])[
  - #sym.zws
]
