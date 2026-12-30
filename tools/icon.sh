#!/bin/sh
# icon.sh: the game's icon in build/icon.png, 1024 pixels wide, and build/icon-256.png. They are drawn again only when what draws it has changed.
set -eu
cd "$(dirname "$0")/.."
icon=build/icon.png
if [ -f "$icon" ] && [ -f build/icon-256.png ] && [ -z "$(find art rules sim ios/appicon.blood game/theme.blood workspace.blood -name '*.blood' ! -name '*_tests.blood' -newer "$icon" | head -1)" ]; then exit 0; fi
mkdir -p build
sh hooks/run.sh blood run --release ios.appicon.main -- build/icon.xcassets
cp build/icon.xcassets/AppIcon.appiconset/icon.png "$icon"
