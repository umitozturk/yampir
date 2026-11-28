#!/usr/bin/env bash
# Packs build/Yampir.app into build/Yampir.dmg (drag-to-Applications layout).
set -euo pipefail
cd "$(dirname "$0")/.."

STAGE=build/dmg
rm -rf "$STAGE" build/Yampir.dmg
mkdir -p "$STAGE"
cp -R build/Yampir.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname Yampir -srcfolder "$STAGE" -ov -format UDZO build/Yampir.dmg >/dev/null
rm -rf "$STAGE"
echo "Built build/Yampir.dmg ($(du -h build/Yampir.dmg | cut -f1))"
