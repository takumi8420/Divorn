#!/bin/bash
# 配布用の Divorn.dmg を作る（Developer ID 署名 → DMG → Apple の公証 → 公証の結果を DMG に添付）。
# Macorn の scripts/release.sh と同じ流れ。普段の開発ビルドは簡易署名（-）のままにして、ここでだけ署名を上書きする。
#
# 前提（Macorn と共通。一度だけ用意してあればよい）
#   - キーチェーンに「Developer ID Application: TAKUMI KON (Q9Q29NW29B)」の証明書がある
#   - 公証の資格情報を `xcrun notarytool store-credentials macorn-notary ...` で登録してある
#
# 使い方（リポジトリのルートで）
#   bash scripts/release.sh                 # 署名・公証まで行う
#   bash scripts/release.sh --no-notarize   # 公証を省く（手元での確認用。他の Mac では警告が出る）
#   bash scripts/release.sh --publish       # 公証まで行い、GitHub のリリースに DMG を上げる（タグ v<版>）
#
# 出力：build/release/Divorn-<版>.dmg と、Homebrew の cask（build/release/divorn.rb。tap のリポジトリへ写す）
set -euo pipefail

TEAM_ID="${DIVORN_TEAM_ID:-Q9Q29NW29B}"
IDENTITY="${DIVORN_SIGN_IDENTITY:-Developer ID Application: TAKUMI KON ($TEAM_ID)}"
NOTARY_PROFILE="${DIVORN_NOTARY_PROFILE:-macorn-notary}"
REPO="${DIVORN_REPO:-takumi8420/Divorn}"
NOTARIZE=1
PUBLISH=0
for arg in "$@"; do
  case "$arg" in
    --no-notarize) NOTARIZE=0 ;;
    --publish) PUBLISH=1 ;;
    *) echo "知らない指定です: $arg" >&2; exit 1 ;;
  esac
done
if [[ $PUBLISH == 1 && $NOTARIZE == 0 ]]; then
  echo "公証していない DMG は公開できません（--publish と --no-notarize は同時に使えない）" >&2
  exit 1
fi

cd "$(dirname "$0")/.."
OUT="build/release"
DERIVED="$OUT/DerivedData"
APP="$DERIVED/Build/Products/Release/Divorn.app"

if command -v xcodegen >/dev/null; then
  xcodegen generate --quiet
fi

echo "== 1. Release ビルド（Developer ID で署名）"
rm -rf "$OUT"
mkdir -p "$OUT"
xcodebuild -project Divorn.xcodeproj -scheme Divorn -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="$IDENTITY" \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  OTHER_CODE_SIGN_FLAGS="--timestamp" \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  build -quiet

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
DMG="$OUT/Divorn-$VERSION.dmg"

echo "== 2. 署名を確かめる"
codesign --verify --deep --strict --verbose=2 "$APP"
codesign -d --verbose=2 "$APP" 2>&1 | grep -E "Authority=Developer ID Application|TeamIdentifier|Runtime"

echo "== 3. DMG を作る（Divorn.app と「アプリケーション」への近道）"
STAGE="$OUT/dmg"
mkdir -p "$STAGE"
ditto "$APP" "$STAGE/Divorn.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "Divorn" -srcfolder "$STAGE" -ov -format UDZO -imagekey zlib-level=9 "$DMG" -quiet
codesign --sign "$IDENTITY" --timestamp "$DMG"

if [[ $NOTARIZE == 1 ]]; then
  echo "== 4. Apple の公証に出す（数分かかる）"
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "== 5. 公証の結果を DMG に添付する"
  xcrun stapler staple "$DMG"
  xcrun stapler validate "$DMG"
  echo "== 6. Gatekeeper の判定"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
fi

SHA=$(shasum -a 256 "$DMG" | cut -d' ' -f1)
echo "sha256: $SHA"

echo "== 7. Homebrew の cask を書き出す"
sed -e "s/__VERSION__/$VERSION/" -e "s/__SHA256__/$SHA/" -e "s#__REPO__#$REPO#" \
  -e '/^#/d' packaging/homebrew/divorn.rb.template > "$OUT/divorn.rb"
echo "できました: $DMG / $OUT/divorn.rb"

if [[ $PUBLISH == 1 ]]; then
  echo "== 8. GitHub のリリース v$VERSION に DMG を上げる"
  gh release create "v$VERSION" "$DMG#Divorn-$VERSION.dmg" --repo "$REPO" \
    --title "Divorn $VERSION" --generate-notes
  echo "公開しました。$OUT/divorn.rb を tap のリポジトリ（Casks/divorn.rb）へ写して push してください"
fi
