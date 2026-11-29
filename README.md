# Divorn

**Name your macOS desktops (Spaces) and always see which one you're on.** Divorn lives in the menu bar and shows the name of the current desktop — "Work", "Research", "Chat" instead of "Desktop 3".

- Shows the current desktop's name in the menu bar
- Switch to any desktop from the menu
- Briefly shows the name in the middle of the screen when you switch (can be turned off)
- Names stick to each desktop, even after you reorder them or restart
- Launch at login (optional)
- Tells you when a new version is out (checks GitHub Releases once a day; it does not update by itself)
- No third-party dependencies (Swift, AppKit). macOS 13 or later, Apple silicon and Intel

**Install:** download the signed and notarized DMG from [Releases](https://github.com/takumi8420/Divorn/releases), or with Homebrew:

```bash
brew tap takumi8420/tap
brew trust --cask takumi8420/tap/divorn   # recent Homebrew asks you to trust casks from third-party taps
brew install --cask divorn
```

The app is in Japanese.

**Build from source:** open `Divorn.xcodeproj` in Xcode 26 or later and press ⌘R. Debug builds are ad-hoc signed, so no Apple developer account is needed. The project is generated from `project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen).

**Why not the Mac App Store?** macOS has no public API that tells an app which desktop is active, so Divorn uses private CoreGraphics functions (as WhichSpace and Spaceman do). The App Store doesn't allow that.

Licensed under the [MIT License](LICENSE). The name "Divorn" is not covered by the license; please don't use it when you distribute your own builds or forks.

---

Mac のデスクトップ（操作スペース）に名前を付けて、今いるデスクトップの名前をメニューバーに表示するアプリ。

## 使い方

- メニューバーの名前を押すとパネルが開き、いちばん上に今のデスクトップの名前の編集欄が出ます。すぐに打てる状態（日本語も可）なので、打って Enter で保存します（Esc で取り消し）。
- 一覧の名前を押すとそのデスクトップへ切り替わり、右の鉛筆を押すとそのデスクトップの名前を編集できます。
- Mission Control の上に並ぶ「デスクトップ 1」などの表示は macOS が描いていて、アプリからは書き換えられません。代わりに、各デスクトップのラベルの上に Divorn の名前を重ねて表示します（名前を付けていないデスクトップも、見た目をそろえるため「デスクトップ N」を重ねます。アクセシビリティの許可が要ります。パネルの「Mission Control に名前を重ねる」で切れます）。macOS の内部の作りに頼っているので、アップデートで効かなくなることがあります。
- 起動時と1日に1回、GitHub の最新のリリースを確かめ、新しい版が出ていればパネルに「⬆︎ 新しい版 … が出ています」と出します（押すとリリースのページが開きます）。入れ替えは自動ではしないので、Homebrew で入れた場合は `brew upgrade --cask divorn` で更新してください。送るのはリリースの情報を取りに行く要求だけです。

## 初回の設定

1. **自動並べ替えをオフ**：システム設定 → デスクトップとDock → Mission Control →
   「最新の使用状況に基づいて操作スペースを自動的に並べ替える」をオフ。オンのままだとメニューに ⚠︎ が出ます。
2. **切り替えのショートカットを有効にする**（メニューから切り替えるときに必要）：
   システム設定 → キーボード → キーボードショートカット → Mission Control で
   「デスクトップ 1へ切り替え」「デスクトップ 2へ切り替え」…にチェックを入れる。
   Divorn はこのショートカットのキー入力を送って切り替えます。
3. **アクセシビリティの許可**：初めてメニューから切り替えたときに求められます。
   システム設定 → プライバシーとセキュリティ → アクセシビリティ で Divorn をオン。

## しくみと注意点

- 今いるデスクトップは CoreGraphics の非公開関数（`CGSGetActiveSpace` など）で取得しています。macOS のアップデートで動かなくなる可能性があります。
- 名前はデスクトップごとの uuid に紐づけて保存します。デスクトップを削除して作り直すと名前は消えます。
- 開発ビルドは簡易署名なので、作り直すとアクセシビリティの許可が外れることがあります。その場合は一覧から Divorn を削除して追加し直してください。
- `Divorn.app/Contents/MacOS/Divorn --dump` で、検出したデスクトップの一覧を確認できます。

## 開発

```bash
./scripts/build-app.sh
```

開発用のビルドを作り、`~/Applications/Divorn.app` に入れて起動します。キーチェーンに Developer ID があればそれで署名するので、作り直してもアクセシビリティの許可が外れません。`project.yml` を変えたら `xcodegen generate` で `Divorn.xcodeproj` を作り直します（このスクリプトは毎回作り直します）。

配布用の DMG は `bash scripts/release.sh` で作ります（Developer ID 署名・公証）。手順は [AGENTS.md](AGENTS.md) を参照。

| ファイル | 役割 |
|---|---|
| `Sources/Divorn/Spaces.swift` | デスクトップ一覧と現在のデスクトップの取得 |
| `Sources/Divorn/NameStore.swift` | 名前と設定の保存 |
| `Sources/Divorn/Switcher.swift` | ショートカット送信による切り替え |
| `Sources/Divorn/HUD.swift` | 切り替え時の名前表示 |
| `Sources/Divorn/AppDelegate.swift` | メニューバーの表示とパネルの開け閉め |
| `Sources/Divorn/Panel.swift` | パネルの中身（名前の編集欄・デスクトップの一覧・設定） |
| `Sources/Divorn/NameField.swift` | 名前の編集欄（⌘C・⌘V などを効かせる） |
| `Sources/Divorn/Alerts.swift` | 確認のダイアログ |
| `Sources/Divorn/MissionControlOverlay.swift` | Mission Control のラベルに名前を重ねる |
| `Sources/Divorn/UpdateChecker.swift` | 新しい版が出ていないか GitHub のリリースを確かめる |
| `project.yml` | XcodeGen の定義（`Divorn.xcodeproj` の元） |
| `scripts/build-app.sh` | 開発用のビルドとインストール |
| `scripts/make-icon.sh` | アイコンの SVG（`Branding/AppIcon/divorn-icon.svg`）から PNG と `Resources/Divorn.icns` を作る |
| `scripts/release.sh` | 配布用の DMG と Homebrew の cask を作る |
| `packaging/homebrew/` | Homebrew の cask のひな形 |
