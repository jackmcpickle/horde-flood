#!/bin/sh
# mac-app.sh [VERSION]: "build/mac/Horde Flood.app" and its zip, for Apple Silicon. Signed for this machine only and not
# notarized, so macOS asks players elsewhere before it opens the first time.
set -eu
cd "$(dirname "$0")/.."
version=${1:-0.0.0}
out=build/mac
app="$out/Horde Flood.app"
rm -rf "$out"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$out/icon.iconset"
sh hooks/run.sh blood build --release game.main -o "$app/Contents/MacOS/horde-flood"
sh tools/icon.sh
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    name=icon_${size}x${size}
    [ "$scale" = 1 ] || name=$name@2x
    sips -Z $((size * scale)) build/icon.png --out "$out/icon.iconset/$name.png" >/dev/null
  done
done
iconutil -c icns "$out/icon.iconset" -o "$app/Contents/Resources/icon.icns"
oldest=$(vtool -show-build "$app/Contents/MacOS/horde-flood" | awk '$1 == "minos" { print $2; exit }')
cat > "$app/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Horde Flood</string>
  <key>CFBundleIdentifier</key><string>au.com.mcpickle.hordeflood.mac</string>
  <key>CFBundleExecutable</key><string>horde-flood</string>
  <key>CFBundleIconFile</key><string>icon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>$oldest</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict></plist>
P
codesign --force --sign - "$app"
codesign --verify --strict "$app"
# The packed program plays ten seconds without a window, away from any save.
HORDE_SMOKE=10 "$app/Contents/MacOS/horde-flood"
ditto -c -k --keepParent "$app" "$out/Horde-Flood-$version-mac-arm64.zip"
echo "built $out/Horde-Flood-$version-mac-arm64.zip for macOS $oldest and later"
