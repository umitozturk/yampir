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
rm -rf build/widget && mkdir -p build/widget
# App Intents (the widget's buttons) need constant values extracted for the metadata step below.
printf '["AppIntent","EntityQuery","AppEntity","TransientEntity","AppEnum","AppShortcutsProvider","AnyResolverProviding","AppIntentsPackage","DynamicOptionsProvider"]' > build/widget/protocols.json
for arch in arm64 x86_64; do
  swiftc -O -wmo -parse-as-library -swift-version 6 -target "$arch-apple-macos14.0" \
    -application-extension -module-name YampirWidget -Xlinker -e -Xlinker _NSExtensionMain \
    -emit-const-values-path "build/widget/YampirWidget-$arch.swiftconstvalues" \
    -Xfrontend -const-gather-protocols-file -Xfrontend build/widget/protocols.json \
    "${WIDGET_SRC[@]}" -o "build/widget/YampirWidget-$arch"
done
APPEX="$APP/Contents/PlugIns/YampirWidget.appex"
mkdir -p "$APPEX/Contents/MacOS" "$APPEX/Contents/Resources"
lipo -create build/widget/YampirWidget-arm64 build/widget/YampirWidget-x86_64 -output "$APPEX/Contents/MacOS/YampirWidget"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
BUILD=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" Resources/Info.plist)
sed -e "s/VERSION/$VERSION/" -e "s/BUILD/$BUILD/" Widget/Info.plist > "$APPEX/Contents/Info.plist"

# What Xcode's "Extract App Intents Metadata" phase does.
printf '%s\n' "${WIDGET_SRC[@]/#/$PWD/}" > build/widget/sources.txt
echo "$PWD/build/widget/YampirWidget-arm64.swiftconstvalues" > build/widget/constvalues.txt
xcrun appintentsmetadataprocessor --quiet-warnings \
  --output "$APPEX/Contents/Resources" --module-name YampirWidget \
  --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" \
  --sdk-root "$(xcrun --sdk macosx --show-sdk-path)" \
  --xcode-version "$(xcodebuild -version | awk '/Build version/ {print $3}')" \
  --platform-family macOS --deployment-target 14.0 --target-triple arm64-apple-macos14.0 \
  --binary-file "$APPEX/Contents/MacOS/YampirWidget" \
  --source-file-list build/widget/sources.txt --swift-const-vals-list build/widget/constvalues.txt \
  --compile-time-extraction --deployment-aware-processing --no-app-shortcuts-localization >/dev/null
codesign --force --sign - --entitlements Widget/YampirWidget.entitlements "$APPEX" >/dev/null

codesign --force --sign - "$APP" >/dev/null
echo "Built $APP ($(du -sh "$APP" | cut -f1))"
