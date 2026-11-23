#!/bin/bash
set -e
cd "$(dirname "$0")"
swift build -c release 2>&1
APP="PostIt.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
mkdir -p "$APP/Contents/Resources"
cp .build/release/PostIt "$APP/Contents/MacOS/PostIt"
cp Info.plist "$APP/Contents/Info.plist"
cp Assets/icon.png "$APP/Contents/Resources/icon.png"
# Build an .icns from the png using sips/iconutil if available
if command -v iconutil >/dev/null 2>&1; then
  TMP=$(mktemp -d)
  ICONSET="$TMP/icon.iconset"
  mkdir -p "$ICONSET"
  for s in 16 32 64 128 256 512; do
    sips -z $s $s Assets/icon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null 2>&1 || true
  done
  # standard iconset names
  cp "$ICONSET/icon_16x16.png" "$ICONSET/icon_16x16.png" 2>/dev/null || true
  sips -z 32 32 Assets/icon.png --out "$ICONSET/icon_16x16@2x.png" >/dev/null 2>&1 || true
  sips -z 32 32 Assets/icon.png --out "$ICONSET/icon_32x32.png" >/dev/null 2>&1 || true
  sips -z 64 64 Assets/icon.png --out "$ICONSET/icon_32x32@2x.png" >/dev/null 2>&1 || true
  sips -z 128 128 Assets/icon.png --out "$ICONSET/icon_128x128.png" >/dev/null 2>&1 || true
  sips -z 256 256 Assets/icon.png --out "$ICONSET/icon_128x128@2x.png" >/dev/null 2>&1 || true
  sips -z 256 256 Assets/icon.png --out "$ICONSET/icon_256x256.png" >/dev/null 2>&1 || true
  sips -z 512 512 Assets/icon.png --out "$ICONSET/icon_256x256@2x.png" >/dev/null 2>&1 || true
  sips -z 512 512 Assets/icon.png --out "$ICONSET/icon_512x512.png" >/dev/null 2>&1 || true
  sips -z 1024 1024 Assets/icon.png --out "$ICONSET/icon_512x512@2x.png" >/dev/null 2>&1 || true
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/icon.icns" 2>/dev/null || cp Assets/icon.png "$APP/Contents/Resources/icon.png"
  rm -rf "$TMP"
fi
echo "Built $APP"
