#!/usr/bin/env bash
# Renders website images of the widget (docs/assets/widget-*.png).
# The widget's view reads its size from WidgetKit, which only exists inside a real widget,
# so a copy of the source gets the size as a plain property instead.
set -euo pipefail
cd "$(dirname "$0")/.."
TMP=build/widget-preview && rm -rf "$TMP" && mkdir -p "$TMP"
sed -e 's/^@main$//' -e 's/@Environment(\\.widgetFamily) private var family/var family: WidgetFamily = .systemSmall/' \
  Widget/YampirWidget.swift > "$TMP/YampirWidget.swift"
swiftc -parse-as-library -swift-version 6 "$TMP/YampirWidget.swift" Widget/Intents.swift scripts/widget-preview.swift \
  Sources/Yampir/WidgetSnapshot.swift Sources/Yampir/Theme.swift Sources/Yampir/Artwork.swift -o "$TMP/preview"
mkdir -p docs/assets
"$TMP/preview" docs/assets
echo "Rendered docs/assets/widget-*.png"
