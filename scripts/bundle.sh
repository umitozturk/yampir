#!/usr/bin/env bash
# Builds a universal release binary and wraps it into build/Yampir.app (ad-hoc signed).
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --arch arm64 --arch x86_64
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Yampir"

# Icons and screenshots are rendered by the app itself.
rm -rf build/assets
"$BIN" --render-assets build/assets
iconutil -c icns build/assets/AppIcon.iconset -o build/AppIcon.icns

APP=build/Yampir.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Yampir"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP" >/dev/null
echo "Built $APP ($(du -sh "$APP" | cut -f1))"
