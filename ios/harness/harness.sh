#!/bin/sh
# harness.sh: the iPhone app's view and library, built for this Mac and played without a window. Its pictures are
# held against the Mac game's at the same moment of the same battle. `harness.sh time` also times the frames.
set -eu
cd "$(dirname "$0")/../.."
timed=${1:-}
out=build/ios/maccatalyst-arm64
mkdir -p "$out" build
sh ios/library.sh maccatalyst-arm64
sh hooks/run.sh blood build --release game.main -o build/horde-flood
sdk=$(xcrun --sdk macosx --show-sdk-path)
set --
for f in UIKit Metal QuartzCore CoreText CoreGraphics ImageIO UniformTypeIdentifiers CoreVideo IOSurface Foundation AVFAudio; do
  set -- "$@" -framework "$f"
done
xcrun --sdk macosx clang -target arm64-apple-ios17.4-macabi -std=c23 -fobjc-arc -Os -Wall -Wextra -Werror \
  -isystem "$sdk/System/iOSSupport/usr/include" -iframework "$sdk/System/iOSSupport/System/Library/Frameworks" \
  -I"$out/gen" -I"$out/ui" -I"$out/ui/mac" -Iios/native -Igame/native \
  ios/harness/harness.m ios/native/HFSurface.m ios/native/HFSound.m ios/native/Renderer.m "$out/libhordeflood.a" "$@" -o "$out/harness"
# It has a pretend device of its own, and must never make a noise.
if nm -u "$out/harness" | grep -E '_(AudioOutputUnit|AudioComponent|AudioQueue)|_AV(AudioPlayer|AudioEngine)'; then echo "the harness could play aloud" >&2; exit 1; fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
game=$PWD/build/horde-flood
harness=$PWD/$out/harness
HORDE_SAMPLE=1 HORDE_SMOKE=0 HORDE_KEEP=$work/save "$game"

status=0
# Each run gets a copy, for playing saves.
fresh() { rm -rf "$work/play" && cp -R "$work/save" "$work/play" && printf '%s/play' "$work"; }
"$harness" hear "$(fresh)" || status=1
"$harness" play "$(fresh)" || status=1
HORDE_SAVE=$work/play HORDE_SMOKE=1 "$game" 2>/dev/null || { echo "FAIL  the Mac game reads the phone's save"; status=1; }
if ls "$work"/play/damaged-* >/dev/null 2>&1; then echo "FAIL  the Mac game found the phone's save damaged"; status=1; else echo "ok    the Mac game reads the phone's save"; fi

shots=build/ios/shots
mkdir -p "$shots"
for size in 375x667 393x759 402x778 440x860; do
  for tab in Battle Heroes Arsenal Prestige Map Quests; do
    [ "$tab" = Battle ] || [ "$size" = 375x667 ] || continue
    lower=$(printf %s "$tab" | tr '[:upper:]' '[:lower:]')
    "$harness" shot "$(fresh)" "$size" 300 "$tab" "$shots/$size-$lower-phone.png" >/dev/null || status=1
    HORDE_SAVE=$(fresh) HORDE_SMOKE=5 HORDE_SIZE=$size HORDE_TAB=$lower HORDE_SHOT=$shots/$size-$lower-mac.png "$game" 2>/dev/null
    "$harness" same "$shots/$size-$lower-mac.png" "$shots/$size-$lower-phone.png" || status=1
  done
done
if [ "$timed" = time ]; then "$harness" time "$(fresh)" 375x667 900; fi
exit "$status"
