#!/bin/sh
# build.sh: the game as a page, in build/web. It needs no server of its own, only one that hands out files.
# Run on a Mac: sips makes the small icon. Linking needs LLVM's wasm-ld (`brew install lld`).
set -eu
cd "$(dirname "$0")/.."
out=build/web
rm -rf "$out"
mkdir -p "$out/ui"

ui=$(sh hooks/run.sh blood pkg info ui.web | sed -n 's/^ *cached: //p')
if [ ! -d "$ui" ]; then
  sh hooks/run.sh blood pkg fetch
  ui=$(sh hooks/run.sh blood pkg info ui.web | sed -n 's/^ *cached: //p')
fi
for part in abi editor host render trap window; do cp "$ui/js/$part.js" "$out/ui/"; done
cp "$(sh hooks/run.sh mise where github:anomalyco/blood)/LICENSE" "$out/ui/LICENSE"
chmod -R u+w "$out/ui"
cp web/native/index.html web/native/page.js "$out/"

sh hooks/run.sh blood build web --release --emit cdylib --target wasm32-unknown-unknown -o "$out/horde-flood.wasm"
sh tools/icon.sh
sips -Z 256 build/icon.png --out "$out/icon.png" >/dev/null
echo "built $out: $(du -sk "$out" | cut -f1) KB"
