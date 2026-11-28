#!/bin/bash
# Divorn.app を Xcode でビルドして ~/Applications に入れる
#   ./scripts/build-app.sh          ビルドしてインストール・起動
#   ./scripts/build-app.sh --no-run ビルドとインストールだけ
set -euo pipefail
cd "$(dirname "$0")/.."

# project.yml から Xcode プロジェクトを作り直す（XcodeGen が入っていれば）
if command -v xcodegen >/dev/null; then
  xcodegen generate --quiet
fi

# キーチェーンに Developer ID があればそれで署名する。簡易署名（-）だと作り直すたびに別のアプリ扱いになり、
# アクセシビリティの許可が外れてしまうため（Developer ID なら同じチーム・同じアプリ ID として許可が残る）
IDENTITY="Developer ID Application: TAKUMI KON (Q9Q29NW29B)"
SIGN_ARGS=()
if security find-identity -p codesigning -v | grep -q "$IDENTITY"; then
  SIGN_ARGS=(CODE_SIGN_STYLE=Manual "CODE_SIGN_IDENTITY=$IDENTITY" DEVELOPMENT_TEAM=Q9Q29NW29B CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO)
fi

xcodebuild -project Divorn.xcodeproj -scheme Divorn -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build/DerivedData "${SIGN_ARGS[@]}" build -quiet

APP="build/DerivedData/Build/Products/Release/Divorn.app"
DEST="$HOME/Applications/Divorn.app"
pkill -x Divorn 2>/dev/null || true
mkdir -p "$HOME/Applications"
rm -rf "$DEST"
cp -R "$APP" "$DEST"
echo "インストールしました: $DEST"

if [[ "${1:-}" != "--no-run" ]]; then
  open "$DEST"
fi
