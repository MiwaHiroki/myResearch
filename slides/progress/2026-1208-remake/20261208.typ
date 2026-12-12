// 2026/12/08 の進捗報告（作り直し）。全体像は同じフォルダの outline.md（2026-12-13 にユーザーが了承）。
// PDF を作るには、リポジトリの直下で次を実行する（同じフォルダに 20261208.pdf ができる）。
//   typst compile --root slides slides/progress/2026-1208-remake/20261208.typ
//
// 図はすべて figures/ にコピーしてある（元は results/figures/progress/ と slides/progress/2026-1117/figures/）。
// 「// ユーザー未確認」は、ユーザーがまだ確かめていない図の印である。

#import "../../template/progress.typ": *
#show: progress-slides

#title-slide(date: "2026/12/08")

// p2：11/17 のスライドの最後の1枚をコピーし、項目を進み具合で分けた
#slide(title: [11/17 → 12/08])[
  = 完了
  - 外れ値への対処
    - 溝底範囲の幅の上限を変える（8px→4px）
  - 現在の方法で何周分の溝を抽出できるかの実験
    - 上下に広い範囲の画像を使う

  #blank
  = 未着手
  - 外れ値への対処
    - 前の溝底点から大きく離れた点を前の位置に戻す
    - 重心の算出方法を変える
]

// p3：11/17 の5ページ目のコピー
#slide(title: [自動追跡と手動追跡の比較], copied-from: "11/17")[
  さらに拡大

  #fig-at(..cell-left(top: 165pt), image("figures/compare_(centroid_method)(original)_amp_track_and_manual_710-720ms.png"))
  #fig-at(..cell-right(top: 165pt), image("figures/fromSlide_20261117_p5_right.jpeg"))
  #draw(
    mark-arrow((328pt, 272pt), (392pt, 272pt)),
    mark-text(344pt, 250pt, [拡大]),
  )
]

// p4
#slide(title: [外れ値付近の手動追跡と自動追跡の溝底点], title-note: [（p3の該当部分）])[
  #side-text[
    - 図：#cl(fig-magenta)[手動追跡]と#cl(fig-green)[自動追跡]で \ 　　選択された溝底点 \
      #note[(下)溝底範囲の#cl(fig-red)[始め]・#cl(fig-yellow)[終わり]と重ねて表示]
    - 中央の3列：手動追跡では \ ヒストグラムの帯の範囲外 →補間
    - 5周分でもヒストグラムで選択した溝に \ 同じ外れ値がある \
      →外れ値の原因は溝底点そのもの
  ]
  // ユーザー未確認
  // 強調の図形は仮の位置（上の段の外れ値の所。x=1860〜1866）
  #fig-at(..cell-side(), image("figures/grooveOnImage_manualVsTrack_origD_inclBound_centroid_1014_img8_715-716ms_grooveBtmRange.png"),
    marks: (mark-oval(0.47, 0.245, 0.12, h: 0.09),))
]

// p5
#slide(title: [外れ値付近の溝底範囲と暗度の分布], title-note: [（p4の該当部分）])[
  左：暗度の分布を調べた3列の位置　右：その3列の暗度の分布

  しきい値に近い暗度の行が溝底範囲に入る →溝底点が下に変位する \
  #note[しきい値に近い暗度の行は溝の斜面と思われる]

  #fig-at(..cell-left(top: 175pt), image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img8_715-716ms_grooveBtmRange_profileColumns.png"))
  #fig-at(..cell-right(top: 175pt), image("figures/darknessProfile_origD_inclBound_centroid_1014_img8_715-716ms.png"))
]

// p6
#slide(title: [外れ値付近の暗度の3次元表示], title-note: [（p5の該当部分）])[
  #side-text[
    図：外れ値付近の暗度と、 \ 　　#cl(fig-green)[自動追跡]で選択された溝底点 \
    #note[灰色の面：しきい値。3列の色はp5と同じ]
  ]
  #fig-at(..cell-side(), image("figures/grooveOnDarkness3d_origD_inclBound_centroid_track_1014_img8_715-716ms.png"))
]

// p7
#slide(title: [溝底範囲の幅ごとの外れ値の数])[
  *局所的なずれ*：溝底点のy座標と、前後10列のy座標の中央値との差 \
  *外れ値*：局所的なずれが1pxを超える溝底点

  表：5周分で選択された溝底点について、溝底範囲の幅ごとの \
  　　点の数と外れ値の数

  #tbl(
    columns: 10,
    align: (left,) + (right,) * 9,
    header: ([幅 [px]], [0], [1], [2], [3], [4], [5], [6], [7], [8]),
    [点の数], [215], [33,494], [98,155], [26,952], [1,493], [75], [26], [2], [1],
    [外れ値の数], [0], [0], [0], [0], [0], [*6*], [*17*], [*2*], [*1*],
  )

  #note[※平坦面が溝底と認識されないように、幅8px以下の部分を溝底としていた]
]

// p8（非表示）
#slide(title: [溝底範囲の幅ごとの外れ値の数], title-note: [（詳細）], hidden: true)[
  表：5周分（ヒストグラムで選択した溝、幅の上限8px、重心法）で \
  　　選択された溝底点について、溝底範囲の幅ごとの値

  #tbl(
    columns: 10,
    align: (left,) + (right,) * 9,
    header: ([幅 [px]], [0], [1], [2], [3], [4], [5], [6], [7], [8]),
    [選択された溝底点の数], [215], [33,494], [98,155], [26,952], [1,493], [75], [26], [2], [1],
    [局所的なずれの最大値 [px]], [0.509], [0.967], [0.936], [0.932], [0.962], [1.487], [1.842], [1.846], [1.342],
    [外れ値の数], [0], [0], [0], [0], [0], [6], [17], [2], [1],
    [|振幅|が0.8を超える \ サンプルの数], [0], [2], [5], [2], [0], [29], [15], [2], [1],
  )

  - 選択された溝底点160,413点のうち、幅5以上は104点
]

// p9
#slide(title: [外れ値を減らす手法の案（1）：溝の選び方を変える])[
  - 案1：自動追跡で溝底点を探す範囲を狭くする \
    →狭くすると溝を見失う \
    →ヒストグラムで選択する2本目以降の溝には効果が無い
  - 案2：溝を選択した後、局所的なずれが大きい点を除いて補間する \
    →長く続く外れ値を見逃す。音の鋭い部分も除くおそれがある

  #side-text(left: 300pt)[
    図：自動追跡で \
    　　選択された溝底点 \
    左：探す範囲2px \
    右：探す範囲1px
  ]

  // ユーザー未確認（2026-12-13 に、初めて追跡が失敗した列での予測の直線を足して作り直した版）
  // 図のタイトルを切り出しで除いた
  #fig-at(..cell-side(left: 300pt, top: 245pt), image("figures/grooveOnImage_origD_inclBound_centroid_track_1014_img1_68-69ms.png"),
    crop: (0, 0.1, 1, 1))
]

// p10
#slide(title: [外れ値を減らす手法の案（2）：溝底点の求め方を変える])[
  - 案3：溝底範囲の幅の上限を8px→4pxにする \
    #note[幅5以上の溝底範囲から溝底点を求めない]
  - 案4：幅5以上の溝底範囲だけ、最も暗い行の上下2行で \ 重心を求め直す \
    →変位が少し残る
  - 案5：重心の重みを「暗度−しきい値」にする (cf. p11) \
    →すべての溝底点が変わる
]

// p11
#slide(title: [重心の重みを変える案], title-note: [（補足）])[
  - 現在の重心：$display(y_c = (sum_i y_i D_i) / (sum_i D_i))$
  - 案5の重心：$display(y_c = (sum_i y_i (D_i - D_"th")) / (sum_i (D_i - D_"th")))$ \
    #note[$y_i$：溝底範囲の各行のy座標、$D_i$：その行の暗度、$D_"th"$：暗度のしきい値]
  - しきい値に近い暗度の行の重みがほぼ0になる \
    →溝底範囲が広がっても溝底点が変位しにくい
  - 幅によらずすべての行の重みが変わる \
    →すべての溝底点が変わる
]

// p12
#slide(title: [外れ値を減らす手法の比較])[
  表：5周分で溝を選択し直したときの、案ごとの外れ値などの数

  #tbl(
    columns: 5,
    align: (left, right, right, right, right),
    header: ([案], [外れ値の数], [|振幅|>0.8の \ サンプル数], [|振幅|>1の \ サンプル数], [y座標が変わった列の数 \ （うち幅4以下の点の列）]),
    [変更前], [26], [56], [32], [—],
    [案1], [—], [—], [—], [—],
    [案2], [2], [32], [17], [28（0）],
    [*案3*], [*0*], [9], [*0*], [106（*0*）],
    [案4], [0], [21], [0], [104（0）],
    [案5], [2], [—], [—], [すべての列],
  )

  案3・案4：外れ値が無くなり、幅4以下の溝底点は変わらない \
  →変更するパラメータが1つで済む*案3を採用* \
  #note[案4は変位が少し残る。案1・案5は同じ指標では数えていない（—）。案5は今後検討する]
]

// p13
#slide(title: [実験条件（溝底範囲の幅の上限の変更）])[
  - 比べる条件：溝底範囲の幅の上限 \
    8px（変更前）、4px（変更後）
  - データ：1周分（自動追跡）、 \
    5周分（1本目は自動追跡、2\~5本目はヒストグラム）
  - 変更したのは自動追跡のプログラムだけ \
    #note[手動追跡は8pxのまま]
]

// p14
#slide(title: [幅の上限の変更前後の音声の波形])[
  左：1周分（#cl(fig-green)[変更後]）　右：5周分（#cl(fig-orange)[変更後]）　#cl(fig-azure)[変更前]と重ねて表示

  外れ値は1周分・5周分とも無くなった \
  幅4以下の溝底点を選択していた列は変わらない

  #fig-at(..cell-left(top: 185pt), image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014.png"))
  #fig-at(..cell-right(top: 185pt), image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104.png"))
]

// p15（非表示）
#slide(title: [幅の上限の変更前後の音声の波形], title-note: [（詳細）], hidden: true)[
  表：重心法。変更前→変更後

  #tbl(
    columns: 4,
    align: (left, center, center, center),
    header: ([項目], [1周分 \ （自動追跡）], [5周分 \ （ヒストグラム）], [5周分（5本それぞれ \ 自動追跡）]),
    [外れ値の数], [1→0], [26→0], [25→0],
    [|振幅|が1を超えるサンプルの数], [1→0], [32→0], [31→0],
    [|振幅|が0.8を超えるサンプルの数], [2→1], [56→9], [55→9],
    [溝底点のy座標が変わった列の数 \ （うち幅4以下の点の列）], [7（0）], [106（0）], [106（0）],
  )

  #note[
    - 変更後に|振幅|が0.8を超えて残るサンプルは、すべて幅1\~3の溝底点による \
      （局所的なずれは最大0.935px）
    - y座標が変わらない列でも、写真ごとに近似した9次の多項式が変わるので、 \
      振幅が最大0.0066（1周分）・0.0245（5周分）変わる
  ]
]

// p16
#slide(title: [幅の上限の変更で外れ値が除かれた例], title-note: [（p3の該当部分）])[
  左：#cl(fig-azure)[変更前]と#cl(fig-green)[変更後]に選択された溝底点　右：音声の波形の一部

  // 強調の図形は仮の位置（上の段の外れ値の所。x=1856〜1866）
  #fig-at(..cell-left(top: 120pt), image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_715-716ms.png"),
    marks: (mark-oval(0.42, 0.27, 0.18, h: 0.09),))
  #fig-at(..cell-right(top: 120pt), image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_714-717ms.png"))
]

// p17
#slide(title: [外れ値でない溝底点が補間した点に置き換わる例])[
  図：変更前と変更後に選択された溝底点（1周分）

  // 強調の図形は仮の位置（上の段の、補間した点に置き換わった4列の所。x=33〜36）
  #fig-at(..cell-full(top: 120pt), image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_track_1014_img8_671-672ms.png"),
    marks: (mark-oval(0.49, 0.26, 0.12, h: 0.08),))
]

// p18（非表示）
#slide(title: [外れ値でない溝底点が補間した点に置き換わる例], title-note: [（詳細）], hidden: true)[
  - 5周分で、外れ値でない幅5以上の溝底点78点が補間した点に置き換わった \
    #note[y座標の変化は中央値0.45px、最大1.24px]
  - p17の4列：y座標の変化は最大0.32px \
    この4列の|振幅|の最大値は0.080→0.285
  - この4列では、変更後は手動追跡（幅の上限8pxのまま）だけが \ 溝底点を選択する
]

// p19
#slide(title: [幅の上限の変更で除けない溝底の位置の局所的な変位の例])[
  左：#cl(fig-azure)[変更前]と#cl(fig-orange)[変更後]に選択された溝底点（5周分の4本目） \
  右：音声の波形の一部

  // 強調の図形は仮の位置（上の段で、溝底の暗い線そのものが下方に変位する所）
  #fig-at(..cell-left(top: 165pt), image("figures/grooveOnImage_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2718-2719ms.png"),
    marks: (mark-oval(0.37, 0.255, 0.32, h: 0.13),))
  #fig-at(..cell-right(top: 165pt), image("figures/waveform_wTh8VsWTh4_origD_inclBound_centroid_hist_5cyc_1104_img5_groove4_2717-2720ms.png"))
]

// p20
#slide(title: [幅4以下の溝底範囲で残る溝底点の変位の例])[
  左：変更後に選択された溝底点（1周分）　右：音声の波形の一部

  溝底範囲全体が1行ずれる →溝底点も変位する

  #fig-at(..cell-left(top: 150pt), image("figures/grooveOnImage_origD_inclBound_wTh4_centroid_track_1014_img1_57-60ms_grooveBtmRange.png"))
  #fig-at(..cell-right(top: 150pt), image("figures/waveform_origD_inclBound_wTh4_centroid_track_1014_img1_56-61ms.png"))
]

// p21
#slide(title: [幅の上限の変更後に残る課題])[
  = 変更で生じた課題
  - 溝底の上にある点も補間した点に置き換わる (cf. p17)
  - 溝底範囲が全体的に広い撮影条件では、溝底点が大量に欠損する？

  = 変更前から残る課題
  - 溝底の位置そのものの変位 (cf. p19) →溝の形状か、撮影時の影か？
  - 幅4以下の溝底点の変位 (cf. p20)
  - 長く続く外れ値を数える指標が無い
  - 高解像度化した画像では確かめていない
]

// p22
#slide(title: [上下に広い範囲の画像での複数本の溝の抽出])[
  - 現在の画像に写る溝は約17本 \
    →上下に広い範囲の画像を使う
  - 5周分で抽出した溝から上下に離れた溝は、写り方が異なる \
    →現在の方法で抽出できる？ \
    #note[抽出できる本数を厳密に数えることは目的にしない]
]

// p23
#slide(title: [上下に広い範囲の画像と現在の画像の範囲])[
  #side-text(left: 430pt)[
    図：広い範囲の画像（写真5）と、 \
    　　#cl(fig-red)[現在の画像の範囲]・ \
    　　#cl(fig-yellow)[31周分の溝の範囲]
  ]
  #fig-at(..cell-side(left: 430pt), image("figures/image_wideImg_img5_cropFrame.png"))
]

// p24
#slide(title: [実験条件（広い範囲の画像）])[
  - 画像：溝が直線になるように変形した、上下に広い範囲の写真8枚
  - *溝の番号*：外側（画像の下側）から数えた周回の番号 \
    #note[5周分の1本目は87周目]
  - 87周目を中心に、外側・内側に5・10・15本ずつ \
    →11・21・31周分
  - *補間した点*：ヒストグラムの帯の中に溝底点が無いため、 \ 前後の列から補間した点 \
    #note[87周目は自動追跡、ほかはヒストグラム。幅の上限は4px]
]

// p25
#slide(title: [補間した点が少ない区間の例])[
  #side-text(left: 460pt)[
    図：#cl(fig-orange)[ヒストグラム]で選択された溝底点 \ 　　（31周分、写真5の区間7） \
    #note[11・21周分でも同じ結果なので図を省いた]

    選択された点が溝に沿って並ぶ
  ]
  // ユーザー未確認
  #fig-at(..cell-side(left: 460pt), image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg7_grooveNo72-102.png"))
]

// p26
#slide(title: [まばらに補間した点がある区間の例])[
  #side-text[
    図：11周分で選択された溝底点と \ 　　補間した点（写真5の区間3）

    87周目の近くでも \ 補間した点がまばらにある \
    →幅の上限4pxによる？ (cf. p27)
  ]
  // ユーザー未確認
  #fig-at(..cell-side(), image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg3_grooveNo82-92.png"))
]

// p27
#slide(title: [幅の上限8pxと4pxでの補間した点の比較], title-note: [（p26の該当部分）])[
  左：90周目　右：92周目（それぞれ幅の上限8pxと4px） \
  #note[#cl(fig-red)[始め]・#cl(fig-yellow)[終わり]のひし形は幅5\~8pxの溝底範囲]

  補間の一部は幅の上限4pxによる →92周目の補間は8pxでも残る \
  #note[90周目の図は5周分の4本目（p19）と同じ箇所]

  #fig-at(..cell-left(top: 215pt), image("figures/grooveOnImage_wTh8VsWTh4_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg3_grooveNo90-91_grooveBtmRange.png"))
  #fig-at(..cell-right(top: 215pt), image("figures/grooveOnImage_wTh8VsWTh4_wideImg_origD_inclBound_centroid_hist_11cyc_img5_seg3_grooveNo91-92_grooveBtmRange.png"))
]

// p28
#slide(title: [周回数とともに補間した点が増える区間の例])[
  #side-text(left: 400pt)[
    左：21周分　右：31周分 \ （写真5の左端の区間） \
    #note[11周分の図は省いた]

    31周分では溝底点があるのに \ 選択されない列が長く続く
  ]
  // ユーザー未確認
  #fig-at(400pt, 85pt, 140pt, 313pt, image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_21cyc_img5_seg1_grooveNo77-97.png"))
  // ユーザー未確認
  #fig-at(548pt, 85pt, 140pt, 313pt, image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img5_seg1_grooveNo72-102.png"))
]

// p29（非表示）
#slide(title: [周回数とともに補間した点が増える区間の例], title-note: [（詳細）], hidden: true)[
  #note[判定の基準（溝1本・写真1枚ごと）：(1) ヒストグラムの山の間隔が写真の中央値の0.5\~1.5倍、 \
  (2) 補間した点が20点以下で最長の連続補間が40点以下、(3) 図の目視]

  #cols[
    #note[表：周回数ごとの、基準を満たさなかった溝 \ 　　（新しく加えた溝×写真）の数]
    #tbl(
      columns: 4,
      align: (left, right, right, right),
      header: ([周回数], [山が無い], [(1) 間隔], [(2) 補間 \ （帯の範囲外 / \ 溝底点が無い）]),
      [11周分], [0], [0], [5（0 / 5）],
      [21周分], [0], [0], [4（1 / 3）],
      [31周分], [0], [0], [17（14 / 3）],
      [41周分], [0], [0], [58（49 / 9）],
    )
  ][
    #note[表：写真5の各区間の補間した点の数 \ 　　（最長の連続補間の列の数）]
    #tbl(
      columns: 4,
      align: (left, right, right, right),
      header: ([区間], [11周分], [21周分], [31周分]),
      [区間7], [0（0）], [0（0）], [4（2）],
      [区間3], [37（15）], [37（15）], [41（15）],
      [区間1], [0（0）], [36（8）], [1044（239）],
    )
    #note[区間7はp25、区間3はp26、区間1はp28の区間 \
    21周分までの補間した列854列のうち、97%は \ 近くに溝底点が無い列 \
    31周分で加えた溝の補間した列2323列のうち、 \ 78%は帯の範囲外に溝底点がある列]
  ]
]

// p30
#slide(title: [87周目の形状で補正した溝底点とヒストグラム])[
  #side-text[
    左：87周目の形状で補正した溝底点 \
    右：そのy座標のヒストグラム \
    #note[（写真4）]

    どの溝もほぼ平行に並び、 \ ヒストグラムの山と対応する \
    #note[2本目以降はこの山の中心から \ ±3pxの帯の中の点を選択する]
  ]
  // ユーザー未確認（illustrator が表示範囲を31周分の範囲くらいに絞って作り直している。名前が変わるかもしれない）
  #fig-at(..cell-side(), image("figures/grooveHistogram_wideImg_origD_inclBound_centroid_hist_img4.png"))
]

// p31
#slide(title: [補間した点が長く続く原因])[
  #side-text[
    図：補正後の溝底点のy座標と \ 　　ヒストグラムの山の中心の差 \
    #note[写真4、写真を横に8等分した区間ごと]

    87周目から離れた溝ほど、 \ 写真の左端で差が大きい \
    →帯の範囲外になる
  ]
  // ユーザー未確認
  #fig-at(..cell-side(), image("figures/peakOffset_wideImg_origD_inclBound_centroid_hist_img4_grooveNo62-112.png"))
]

// p32（非表示）
#slide(title: [補間した点が長く続く原因], title-note: [（詳細）], hidden: true)[
  - 写真4の補正後の溝底点のy座標とヒストグラムの山の中心の差 \
    #note[87周目はどの区間も−0.5px前後。左端の区間では62周目が+4.5px、67周目が+3.3px、 \
    107周目が−1.9px、112周目が−2.2px（いずれも31周分の範囲の外）]
  - 帯の範囲外に溝底点があるため補間した列は、写真の左1/8に集中する \
    #note[写真2の101周目は101列すべて、写真5の72周目は400列のうち376列]
  - 5周分のときから帯の余裕は小さかった \
    #note[補正後の溝の位置は中央値から−1.7\~+2.2pxずれる。 \
    これにヒストグラムのビンによる山の中心のずれ（最大0.5px）を加えると最大2.7px。 \
    帯の半分の幅3pxまでの余裕は0.3px]
]

// p33
#slide(title: [31周分の音声の波形とスペクトログラム])[
  #side-text(left: 330pt)[
    上：31周分の音声の波形 \
    下：スペクトログラム

    振幅1を超える鋭い山がある \
    →原因は未調査
  ]
  #fig-at(330pt, 85pt, 358pt, 160pt, image("figures/waveform_wideImg_origD_inclBound_centroid_hist_31cyc_grooveNo72-102.png"))
  #fig-at(..cell-full(top: 250pt), image("figures/spectrogram_wideImg_origD_inclBound_centroid_hist_31cyc_grooveNo72-102.png"))
]

// p34（非表示）
#slide(title: [31周分の音声の波形とスペクトログラム], title-note: [（詳細）], hidden: true)[
  - |振幅|が1を超えるサンプルの数 \
    #note[11周分24、21周分75、31周分106（音声の長さは8.46秒・16.15秒・23.85秒）]
  - |振幅|の最大値 \
    #note[11周分・21周分1.9477、31周分3.1128]
]

// p35
#slide(title: [広い範囲の画像で分かった現在の方法の限界])[
  - 幅の上限4pxによるまばらな欠損 (cf. p27) \
    #note[一部は8pxでも残る]
  - ヒストグラムと固定幅の帯による選別 (cf. p31) \
    →31周分から溝底点があるのに選択されない
  - 写り方の違いで溝底点の検出に失敗した例は見られない
]

// p36
#slide(title: [検討事項・今後の方針])[
  - 2本目以降も自動追跡する？ / \ ヒストグラムの山の中心を写真の中で求め直す？
  - 重心の重みを「暗度−しきい値」にする (cf. p11) \
    →幅の上限を上げ、まばらな欠損と溝底の上にある点の補間を減らせる？
  - 溝底の位置の変位は、溝の形状か、撮影時の影か？ (cf. p19)
  - 振幅1を超える鋭い山の原因を調べる (cf. p33)
]

// p37
#slide(title: [広い範囲の画像で見つかったこと], title-pre-note: [（参考）])[
  #note[
    - 87周目から離れるほど、溝の上側と下側の暗度の差が大きい \
      外側の溝は下側、内側の溝は上側の暗度が小さい →選別の失敗と関係がある？
    - 隣り合う2本の溝で、同じ列に溝底点が無い所がある \
      →画像の傷・ごみ、または幅の上限4px？
  ]
  #cols[
    #note[左：溝に沿って平均した暗度（写真4）]
  ][
    #note[右：写真と、溝底点を重ねた写真（写真4）]
  ]

  // ユーザー未確認（illustrator が縦軸を [0,1] にして作り直している。できたら同じ名前で入れ替える）
  #fig-at(..cell-left(top: 215pt), image("figures/grooveDarknessProfile_wideImg_origD_inclBound_centroid_hist_img4_grooveNo47-127.png"))
  // ユーザー未確認
  // 強調の図形は仮の位置（隣り合う2本の溝で溝底点が無い所。x=970〜1050、y=2388〜2426）
  #fig-at(364.8pt, 215pt, 158pt, 183pt, image("figures/image_wideImg_img4_seg3_grooveNo96-101.png"),
    marks: (mark-oval(0.35, 0.44, 0.46, h: 0.19),))
  // ユーザー未確認
  #fig-at(530.3pt, 215pt, 158pt, 183pt, image("figures/grooveOnImage_wideImg_origD_inclBound_centroid_hist_31cyc_img4_seg3_grooveNo96-101.png"))
]

// p38
#slide(title: [12/08 → 12/23])[
  - #sym.zws
]
