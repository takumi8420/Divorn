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

xcodebuild -project Divorn.xcodeproj -scheme Divorn -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath build/DerivedData build -quiet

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
