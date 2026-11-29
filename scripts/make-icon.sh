#!/bin/bash
# アイコンのマスター（Branding/AppIcon/divorn-icon.svg）から、各サイズの PNG と
# アプリに入れる Resources/Divorn.icns を作る。rsvg-convert（brew install librsvg）と iconutil を使う
set -euo pipefail
cd "$(dirname "$0")/.."

SVG=Branding/AppIcon/divorn-icon.svg
PNG=Branding/AppIcon/png
WORK=$(mktemp -d)
ICONSET="$WORK/Divorn.iconset"
mkdir -p "$PNG" "$ICONSET"

for size in 16 32 64 128 256 512 1024; do
  rsvg-convert -w $size -h $size "$SVG" -o "$PNG/divorn-icon-$size.png"
done
for size in 16 32 128 256 512; do
  cp "$PNG/divorn-icon-$size.png" "$ICONSET/icon_${size}x${size}.png"
  cp "$PNG/divorn-icon-$((size * 2)).png" "$ICONSET/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$ICONSET" -o Resources/Divorn.icns
rm -rf "$WORK"
echo "できました: Resources/Divorn.icns と $PNG/"
