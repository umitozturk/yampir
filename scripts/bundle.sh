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

# Desktop widget: a WidgetKit extension built straight with swiftc, sharing the
# app's theme and artwork code. Sign it first, then the app around it.
WIDGET_SRC=(Widget/*.swift Sources/Yampir/WidgetSnapshot.swift Sources/Yampir/Theme.swift Sources/Yampir/Artwork.swift)
mkdir -p build/widget
for arch in arm64 x86_64; do
  swiftc -O -parse-as-library -swift-version 6 -target "$arch-apple-macos14.0" \
    -application-extension -module-name YampirWidget \
    "${WIDGET_SRC[@]}" -o "build/widget/YampirWidget-$arch"
done
APPEX="$APP/Contents/PlugIns/YampirWidget.appex"
mkdir -p "$APPEX/Contents/MacOS"
lipo -create build/widget/YampirWidget-arm64 build/widget/YampirWidget-x86_64 -output "$APPEX/Contents/MacOS/YampirWidget"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" Resources/Info.plist)
sed -e "s/VERSION/$VERSION/" -e "s/BUILD/$BUILD/" Widget/Info.plist > "$APPEX/Contents/Info.plist"
codesign --force --sign - --entitlements Widget/YampirWidget.entitlements "$APPEX" >/dev/null

codesign --force --sign - "$APP" >/dev/null
echo "Built $APP ($(du -sh "$APP" | cut -f1))"
