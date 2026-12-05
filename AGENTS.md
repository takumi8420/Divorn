# プロジェクト指示書：Divorn

Mac のデスクトップ（操作スペース）に名前を付けて、メニューバーに表示するアプリ「Divorn」の開発リポジトリ。

- 変更履歴（方針・経緯つき） → [CHANGELOG.md](CHANGELOG.md)
- 使い方・ビルド方法 → [README.md](README.md)

---

## 基本ルール

- すべての応答・資料・コードコメントは**日本語**で記述すること（README の冒頭の英語の紹介だけは英語）
- **ファイルを追加・修正・削除・移動したら、必ず [CHANGELOG.md](CHANGELOG.md) に追記すること**（変更の意図・きっかけとなった依頼や会話も書く）
- コミット・プッシュは、**ユーザーが明示的に指示した場合のみ**行う。コミットメッセージは日本語で、末尾に `Co-Authored-By` の行を付ける
- 作業前に、この AGENTS.md の「確定している前提」を読み、それに沿うこと
- 前提が変わる決定があったら、この AGENTS.md の「確定している前提」と CHANGELOG の両方を更新すること

---

## フォルダ構成

| 場所 | 内容 |
| --- | --- |
| `AGENTS.md` | この指示書 |
| `CLAUDE.md` | `AGENTS.md` を読み込ませるための1行だけ |
| `CHANGELOG.md` | 変更履歴 |
| `project.yml` | XcodeGen の定義。`xcodegen generate` で `Divorn.xcodeproj` を作る。`Divorn.xcodeproj` も、ソースから試す人がすぐ開けるように git に入れる |
| `Sources/Divorn/` | アプリ本体（Swift・AppKit） |
| `Resources/Info.plist` | Info.plist（メニューバー専用 `LSUIElement`） |
| `Resources/Divorn.icns` | アプリのアイコン（`scripts/make-icon.sh` で作る。手で直さない） |
| `Branding/AppIcon/` | アイコンのマスター `divorn-icon.svg` と、各サイズの PNG |
| `scripts/build-app.sh` | 開発用のビルドを作り、`~/Applications/Divorn.app` を差し替えて起動する |
| `scripts/make-icon.sh` | アイコンの SVG から各サイズの PNG と `Resources/Divorn.icns` を作る（rsvg-convert と iconutil を使う） |
| `scripts/release.sh` | 配布用の DMG を作る（Developer ID 署名・公証）。Homebrew の cask も書き出す。出力は `build/release/` |
| `packaging/homebrew/divorn.rb.template` | Homebrew の cask のひな形（版と sha256 は release.sh が埋める）。公開している cask は tap のリポジトリ `takumi8420/homebrew-tap`（手元では `../homebrew-tap`）の `Casks/divorn.rb` |
| `LICENSE` | MIT ライセンスの本文 |
| `build/` | ビルドの出力（git 管理外） |

---

## 確定している前提（作業時は必ず踏まえる）

- **アプリ名は Divorn**（隣のフォルダ名から。Macorn・Memorn と同じ「〜orn」の名前）。バンドル ID は `app.divorn.Divorn`（Memorn の `app.memorn.Memorn` にそろえた。2026-11-28）
- **Mac App Store には出さない**（根拠：2026-11-28 の検討。ユーザーの依頼「可能であれば、app store に挙げたいです。無理ならoss かbrew などに公開したいです」）
  - 今いるデスクトップを知る公開 API がなく、CoreGraphics の非公開関数（`CGSGetActiveSpace`・`CGSCopyManagedDisplaySpaces`）を使うため、審査ガイドライン 2.5.1 に反する。サンドボックスではシステム設定のショートカット（`com.apple.symbolichotkeys`）も読めない
- **配布は Developer ID 署名・公証つきの DMG を GitHub のリリースに置き、Homebrew の自分の tap から入れられるようにする**（根拠：ユーザーの選択 2026-11-28「始めて」）
  - 署名・公証は Macorn と同じ開発者アカウント（チーム TAKUMI KON・`Q9Q29NW29B`）と、同じ公証のキーチェーンのプロファイル `macorn-notary` を使う
  - Homebrew 5.0 から署名のない cask は非推奨で、Gatekeeper を通らない cask は公式から外される予定のため、公証は必須とする
  - 公式の Homebrew（homebrew/cask）への申請は、人気の基準を満たしてから考える
  - 配布用はユニバーサル（arm64・x86_64）にする
  - リポジトリは公開の https://github.com/takumi8420/Divorn 、tap は公開の https://github.com/takumi8420/homebrew-tap （どちらも 2026-11-28 に作成。根拠：ユーザーの依頼「進めて」）。最近の Homebrew は他人の tap の cask を `brew trust` するまで読み込まないので、README の手順に入れてある
  - 新しい版の公開：`project.yml` の `MARKETING_VERSION`（と `CURRENT_PROJECT_VERSION`）を上げて `bash scripts/release.sh --publish` を実行すると、公証した DMG が GitHub のリリース `v<版>` に上がる。そのあと `build/release/divorn.rb` を `../homebrew-tap/Casks/divorn.rb` へ写し、tap のリポジトリで commit・push する
- **ソースは MIT ライセンスの OSS にする**（Macorn にそろえる）。「Divorn」の名前はライセンスの対象外（README に明記）
- **技術は Swift・AppKit、外部のライブラリは使わない**。対応は macOS 13 以降
- **デスクトップの切り替えは、システム設定の「デスクトップ N へ切り替え」のショートカットをキー入力として送る**（公開 API がないため）。アクセシビリティの許可が要る
- **名前の入力はメニューではなくポップオーバーのパネルで行う**（前提の変更 2026-11-28。メニューの中の入力欄では日本語を打てないため。根拠：ユーザーの報告「日本語の入力ができない」）
- **Mission Control のラベルは書き換えられないので、上に重ねて表示する**（根拠：ユーザーの依頼 2026-11-28「試作してみて」。前提の変更 2026-11-29：試作の扱いをやめ、表示からも「試作」を外した。根拠：ユーザーの依頼「試作と書かれているのがよくないので修正して欲しい」）。Dock のアクセシビリティの情報を読むので、macOS のアップデートで効かなくなることがある
- **新しい版は、アプリが GitHub の最新のリリース（API の releases/latest）を起動時と1日に1回確かめ、パネルで知らせるだけにする。入れ替えはしない**（根拠：ユーザーの選択 2026-11-29「アプリで新版を知らせる」）。外部のライブラリ（Sparkle など）は使わない。更新は `brew upgrade --cask divorn` か DMG で行ってもらう
- **アイコンは、Macorn と同じクリーム色の土台に平らな図形で描く。上のメニューバーに名札、下に横に並んだデスクトップ、今いるデスクトップにどんぐり**（根拠：ユーザーの依頼 2026-11-29「アプリのアイコンを作って」）。マスターは `Branding/AppIcon/divorn-icon.svg`
- 開発用のビルドも Developer ID で署名する（簡易署名だとアクセシビリティの許可が作り直すたびに外れるため）

- **紹介のページ（LP）とサポートは macorn.app の中の `/divorn/`（https://macorn.app/divorn/）に置く**。ソースは LP のリポジトリ（非公開の `takumi8420/macorn-site`、手元では `../macorn-site`）の `site/divorn/`。作りは Memorn のページ（`/memorn/`）に合わせる。機能を足したり変えたりしたら、LP の文面もそろえる（根拠：ユーザーの依頼 2026-12-04「memorn を参考にしてLP を作成して欲しいです」）

### まだ決めていないこと

- Homebrew の cask の `homepage` を LP に変えるかどうか（今は GitHub のリポジトリ）

---

## 関係者

- 開発者：konta

## 関連リンク

- 兄弟のアプリ：Macorn（`../Macorn`、https://github.com/takumi8420/Macorn）、Memorn（`../memorn`）
- LP：https://macorn.app/divorn/（ソースは `../macorn-site` の `site/divorn/`）

---

## 変更履歴（CHANGELOG.md）の記載ルール

- 日付見出し `## YYYY-MM-DD`（JST）を新しい順に積む。同じ日の作業は既存の日付見出しに追記する
- 日付の下に、作業のまとまりごとに `### Divorn：{作業の要約}` を立てる
- 各まとまりの冒頭に **きっかけ**（誰の依頼か、どの会話・指示を受けての作業か）と **意図・方針**（なぜその形にしたか）の2行を書く
- 続けて変更を箇条書きにする。行頭に種別（追加／変更／移動／削除）を付け、`` `パス` — 何をどうしたか `` の形で書く
- 同じ日の試行錯誤は書かず、最終状態と、方針が変わった理由だけを書く。前提・決定が変わった場合は「前提の変更」と明記する
- バージョン番号やコミットハッシュは付けない
