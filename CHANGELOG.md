# 変更履歴

## 2026-12-04

### Divorn：紹介のページ（LP）を macorn.app に作る

- **きっかけ**：konta の質問と依頼「このツールを他の人に紹介する際のサイトはありますか？」→「memorn を参考にしてLP を作成して欲しいです」
- **意図・方針**：AGENTS.md で決めていなかった「LP を macorn.app の中に置くかどうか」を、Memorn・Donova と同じく `/divorn/` に置く形で決めた（前提の変更）。ページそのものは LP のリポジトリ（`../macorn-site`）の `site/divorn/` に作り、経緯はそちらの CHANGELOG に書いた。2026-12-05 に macorn-site の main へ push して公開した
- 変更 `AGENTS.md` — 「確定している前提」に LP の置き場を足し、「まだ決めていないこと」を cask の `homepage` の扱いに差し替え、関連リンクに LP を足す

## 2026-11-29

### Divorn：アプリのアイコンを作る

- **きっかけ**：ユーザーの依頼「アプリのアイコンを作って」
- **意図・方針**：兄弟のアプリの Macorn にそろえ、クリーム色の土台に平らな図形だけで描く。上のメニューバーに名札（今のデスクトップの名前を出すこと）、下に横に並んだデスクトップ（左右は端が切れて続いていることを示す）、今いる真ん中のデスクトップにどんぐり（「〜orn」の仲間であること）。マスターを SVG で持ち、スクリプトで各サイズと icns を作る。外部のライブラリは使わず、アセットカタログではなく icns を Resources に入れる

- 追加 `Branding/AppIcon/divorn-icon.svg` — アイコンのマスター（1024px、macOS のアイコングリッドに合わせた角丸）
- 追加 `Branding/AppIcon/png/` — 16〜1024px の PNG
- 追加 `Resources/Divorn.icns` — アプリに入れるアイコン
- 追加 `scripts/make-icon.sh` — SVG から PNG と icns を作る
- 変更 `project.yml`・`Resources/Info.plist` — icns をリソースに入れ、`CFBundleIconFile` を指定した
- 変更 `AGENTS.md`・`README.md` — ファイルの表に足し、「まだ決めていないこと」からアイコンを外して「確定している前提」に移した
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「0.1.8 を出して」）

### Divorn：Mission Control に名前を重ねる機能から「試作」の表記を外す

- **きっかけ**：ユーザーの依頼「このように試作と書かれているのがよくないので修正して欲しいです」（パネルの切り替えの名前の画面写真つき）
- **意図・方針**：前提の変更。重ねる表示は試作ではなくふつうの機能として扱う。macOS のアップデートで効かなくなることがある点は、README に書いたまま残す

- 変更 `Sources/Divorn/Panel.swift` — 切り替えの名前を「Mission Control に名前を重ねる」にした
- 変更 `Sources/Divorn/MissionControlOverlay.swift`・`Sources/Divorn/NameStore.swift` — コメントから「試作」を外した
- 変更 `README.md`・`AGENTS.md` — 「試作」の表記を外し、前提を書き換えた
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「0.1.7 を出して」）

### Divorn：新しい版が出たらパネルで知らせる

- **きっかけ**：ユーザーの質問「自動でupdate されるようにできないのか？」に、アプリで知らせる形と brew で定期的に更新する形を示し、ユーザーが「アプリで新版を知らせる」を選んだ
- **意図・方針**：外部のライブラリを使わない前提のため、入れ替えまではせず、GitHub の最新のリリースの版の番号を今の版と比べて知らせるだけにする。リリースは GitHub に置いているので、Macorn のような LP の `version.json` ではなく GitHub の API を見る。送るのはリリースの情報を取りに行く要求だけ

- 追加 `Sources/Divorn/UpdateChecker.swift` — 起動時と1日に1回、GitHub の最新のリリースを確かめ、版の番号を数として比べる
- 変更 `Sources/Divorn/Panel.swift`・`Sources/Divorn/AppDelegate.swift` — 新しい版があればパネルに「⬆︎ 新しい版 … が出ています」を出し、押すとリリースのページを開く。パネルの下に今の版の番号を出す
- 変更 `README.md`・`AGENTS.md` — 知らせの仕組みを書き、「まだ決めていないこと」から更新の確認を外して「確定している前提」に移した
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「0.1.6 を出して」）

### Divorn：Mission Control に重ねる札の見た目を整えて 0.1.5 を出す

- **きっかけ**：ユーザーの依頼「もう少し下に下げた上で、他のデスクトップに関してもデフォルトで被せるようにしてほしい」「このようになってしまうのですが、調整できますか？」、確認後の「0.1.5 を出して」
- **意図・方針**：札の大きさと置き方は 2026-11-28 の「Mission Control のデスクトップの名前の上に〜」に書いた最終の形のとおり。名前のないデスクトップにも札を被せて見た目をそろえ、今いるデスクトップは macOS の枠ごと覆う

- 変更 `Sources/Divorn/MissionControlOverlay.swift` — 全部のデスクトップに札を被せ、サムネイルが並んだ状態では 3pt 下げ、今のデスクトップの札は枠ごと覆う
- 変更 `README.md` — 名前のないデスクトップにも重ねることを書いた
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した

## 2026-11-28

### Divorn：Mission Control のデスクトップの名前の上に、付けた名前を重ねて表示する（試作）

- **きっかけ**：ユーザーの質問「一覧表示で反映されていないのは仕方ないのか？」に、macOS の表示は書き換えられないが、上に重ねる試作はできると答えたところ「試作してみて」との依頼
- **意図・方針**：Mission Control の開閉と、上部のスペースバーの各ボタンの位置を Dock のアクセシビリティの情報（mc → mc.display → mc.spaces.list）から読み、各デスクトップのラベルの真上に自前の小さなウィンドウを置いて覆う。押すと下の本物のボタンに届くようにする。公開された仕様ではないので試作として出し、パネルから切れるようにした。スペースバーが畳まれているときは、ボタンの位置がバーの高さぶん上にずれて返るので補正する。広がっているときはボタン＝サムネイルなので、その下に置く。札は、付けた名前と本物のラベルの文字（AXTitle）の広いほうに合わせた最小の大きさ（高さ 22pt）にし、ラベルの中心に置く（サムネイルが並んだ状態では 3pt 下げる。畳まれた状態では、今のデスクトップに macOS が描く明るい枠が小さな札からはみ出してずれて見えるので、今のデスクトップの札だけ枠ごと覆う大きさにし、少し明るい色で今いることを示す。ユーザーの報告「このようになってしまうのですが、調整できますか？」）（ユーザーの依頼「もう少しコンパクトにできないか？」「もう少し下に下げた上で」）。名前を付けていないデスクトップにも「デスクトップ N」の札を被せて見た目をそろえる（フルスクリーンはアプリ名。ユーザーの依頼「他のデスクトップに関してもデフォルトで被せるようにしてほしい。一つだけ表示が違うのが気になります」）。札の背景は不透明にする（半透明だと下の文字が透けて見えるため。ユーザーの報告「背景の黒が透過しており、元の文字が見えてしまっています」）

- 追加 `Sources/Divorn/MissionControlOverlay.swift` — Mission Control を見張り、名前を重ねる
- 変更 `Sources/Divorn/AppDelegate.swift`・`Sources/Divorn/Panel.swift`・`Sources/Divorn/NameStore.swift` — 起動時に見張りを始め、パネルに「Mission Control に名前を重ねる（試作）」の切り替えを足した（既定はオン）
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「Release 0.1.3」。0.1.3 は札が透けていたので、直して 0.1.4 も出した。依頼「0.1.4 を出して」）
- 変更 `scripts/build-app.sh` — 開発用のビルドも、キーチェーンに Developer ID があればそれで署名するようにした。簡易署名だと作り直すたびに別のアプリ扱いになり、アクセシビリティの許可が外れるため
- 変更 `README.md` — Mission Control に重ねる表示のことを書いた

### Divorn：メニューをやめてパネルにし、名前を日本語で打てるようにする

- **きっかけ**：ユーザーの報告「日本語の入力ができないのとデスクトップ一覧を表示した際にデスクトップ名は変わっていませんでした」
- **意図・方針**：メニュー（NSMenu）の中の入力欄では日本語の入力ができないため、メニューバーの名前を押したらふつうのウィンドウであるポップオーバーを開くようにした。開いた時点で今のデスクトップの名前を選んでおく使い方は変えない。Mission Control の上に並ぶデスクトップの名前は macOS が描いていて変えられないので、README に明記した

- 追加 `Sources/Divorn/Panel.swift` — パネルの中身。名前の編集欄、デスクトップの一覧（押すと切り替え、鉛筆でその名前を編集）、切り替え時に名前を表示・ログイン時に起動・自動並べ替えの注意、終了
- 変更 `Sources/Divorn/AppDelegate.swift` — メニューをやめ、メニューバーの名前を押したらパネルを開くようにした。開くときにアプリを前に出し、入力欄にカーソルを置く。ほかのデスクトップへ移ったらパネルを閉じる
- 追加 `Sources/Divorn/Alerts.swift` — 確認のダイアログを AppDelegate から分けた
- 変更 `Sources/Divorn/NameField.swift` — 説明をパネル用に直した
- 変更 `README.md` — 使い方をパネルに合わせ、Mission Control の表示は変えられないことを書いた
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「Release 0.1.2」）

### Divorn：メニューを開いたら、今のデスクトップの名前をすぐ書き換えられるようにする

- **きっかけ**：ユーザーの依頼「デスクトップの名前の変更はかなりの頻度で行いたいので、メニューを選択したら現状のデスクトップの編集欄はデフォで出るようにして欲しい」
- **意図・方針**：ダイアログを開く手間をなくす。メニューのいちばん上に編集欄を置き、開いた時点でカーソルを置いて名前全体を選んでおく（そのまま打てば置き換わる）。Enter で保存して閉じ、Esc は保存せずに閉じる。Enter を押さずにほかの所を押して閉じたときも保存する

- 変更 `Sources/Divorn/AppDelegate.swift` — メニューの先頭に今のデスクトップの名前の編集欄を置いた。「このデスクトップの名前を変更…」を外し、ほかのデスクトップ用の項目を「ほかのデスクトップの名前を変更」にした
- 追加 `Sources/Divorn/NameField.swift` — メニューの中の編集欄で ⌘X・⌘C・⌘V・⌘A・⌘Z が効くようにした（メニューバー専用のアプリには編集メニューがないため）
- 変更 `README.md` — 使い方に編集欄のことを書いた
- 変更 `project.yml` — 版を上げ、公証した DMG を GitHub のリリースと Homebrew の tap に出した（ユーザーの依頼「Release 0.1.1」）

### Divorn：GitHub で公開し、0.1.0 を公証つきでリリースして Homebrew の tap から入れられるようにする

- **きっかけ**：ユーザーの依頼「進めて」（GitHub に公開のリポジトリと tap を作って最初のリリースまで進めるか、の問いへの答え）
- **意図・方針**：Macorn と同じく公証した DMG だけを配る。Homebrew は自分の tap（`takumi8420/homebrew-tap`）から入れてもらい、公式の homebrew/cask への申請は人気の基準を満たしてから考える

- 変更 `AGENTS.md` — 公開したリポジトリと tap、新しい版を出す手順を「確定している前提」に移した
- 変更 `README.md` — brew で入れる手順に、他人の tap の cask を信頼する `brew trust` を足した
- 変更 `packaging/homebrew/divorn.rb.template` — `brew style` の指摘に合わせ、説明から macOS の語を外し、`depends_on macos: :ventura` にした
- 変更 `scripts/release.sh` — 書き出す cask から、ひな形の説明のコメントを除くようにした

### Divorn：Xcode プロジェクトにして、署名・公証つきで配る準備をする

- **きっかけ**：ユーザーの依頼「swiftアプリ化したいです。可能であれば、app store に挙げたいです。無理ならoss かbrew などに公開したいです」と、「memorn やmackorn の状況を把握して適宜本件でも活かして欲しい」
- **意図・方針**：非公開の API を使うので App Store には出さず、Macorn と同じ Developer ID 署名・公証の流れで DMG を作り、GitHub のリリースと Homebrew の自分の tap で配る。指示書・変更履歴の形は Macorn・Memorn にそろえた

- 追加 `project.yml`・`Divorn.xcodeproj` — XcodeGen で Xcode プロジェクトにした（Hardened Runtime を有効、配布用はユニバーサル）。それまでの Swift Package（`Package.swift`）は削除
- 変更 `Resources/Info.plist` — バンドル ID を `app.divorn.Divorn` に、版を Xcode の設定から入れるようにした
- 変更 `scripts/build-app.sh` — xcodebuild で作るようにした
- 追加 `scripts/release.sh` — Macorn の release.sh をもとに、Developer ID 署名・DMG・公証・Homebrew の cask の書き出し・GitHub のリリースへの公開（`--publish`）を行う
- 追加 `packaging/homebrew/divorn.rb.template` — Homebrew の cask のひな形
- 追加 `LICENSE` — MIT ライセンス
- 追加 `AGENTS.md`・`CLAUDE.md`・`CHANGELOG.md` — 指示書と変更履歴
- 変更 `README.md` — 冒頭に英語の紹介、インストールの方法、App Store に出さない理由を書いた

### Divorn：デスクトップに名前を付けるメニューバーのアプリを作る

- **きっかけ**：ユーザーの質問「デスクトップの名前は変えられますか？」に標準ではできないと答えたところ、「mac 用のアプリとして自前で開発したい」との依頼。機能はユーザーが選んだ4つ（メニューバーに名前・メニューから切り替え・切り替え時に名前を表示・ログイン時に起動）
- **意図・方針**：WhichSpace・Spaceman と同じく CoreGraphics の非公開関数で今のデスクトップを知り、名前は再起動しても変わらない uuid に紐づけて保存する。切り替えは公開 API がないので、システム設定のショートカットを送る

- 追加 `Sources/Divorn/` — メニューバー（`AppDelegate.swift`）、デスクトップの検出（`Spaces.swift`）、名前の保存（`NameStore.swift`）、切り替え（`Switcher.swift`）、切り替え時の表示（`HUD.swift`）
- 追加 `README.md` — 使い方と初回の設定
