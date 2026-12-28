#!/bin/sh
# library.sh TARGET: everything the app needs from Blood, into build/ios: the game as a static library and its
# header, a link to the pinned `ui` package's native sources, and the icon and launch pictures. Xcode runs this
# before it compiles, with its own SDK, tools and hundreds of settings, which break Blood's clang when it builds the
# icon tool for this Mac. So it starts again with none of them.
set -eu
target=${1:-ios-arm64}
cd "$(dirname "$0")/.."
if [ -z "${HORDE_CLEAN:-}" ]; then
  exec env -i HORDE_CLEAN=1 HOME="$HOME" USER="${USER:-}" TMPDIR="${TMPDIR:-/tmp}" LANG=en_US.UTF-8 \
    ${BLOOD_CACHE_DIR:+BLOOD_CACHE_DIR="$BLOOD_CACHE_DIR"} \
    PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" sh ios/library.sh "$target"
fi
out=build/ios
[ "$target" = ios-arm64 ] || out=build/ios/$target
mkdir -p "$out/gen"

ui=$(sh hooks/run.sh blood pkg info ui | sed -n 's/^ *cached: //p')
if [ ! -d "$ui" ]; then
  sh hooks/run.sh blood pkg fetch
  ui=$(sh hooks/run.sh blood pkg info ui | sed -n 's/^ *cached: //p')
fi
ln -sfn "$ui" "$out/ui"

sh hooks/run.sh blood build ios --release --emit staticlib --target "$target" --emit-header "$out/gen/HordeFlood.h" -o "$out/libhordeflood.a"
if [ "$target" = ios-arm64 ]; then sh hooks/run.sh blood run --release ios.appicon.main -- "$out/Art.xcassets"; fi
