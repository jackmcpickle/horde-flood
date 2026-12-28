#!/bin/sh
# Checks the way out for sound (game/native/audio_host.m) on macOS, against a pretend device: nothing is played.
# It also compiles the file for iOS, if Xcode has the SDK.
set -eu
[ "$(uname -s)" = Darwin ] || { echo "skipped: only macOS has the audio units"; exit 0; }
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
clang -std=gnu11 -Wall -Wextra -Werror -fobjc-arc -O1 -fsanitize=address,undefined tools/audio_host_check.m -o "$tmp/check"
"$tmp/check"
if sdk=$(xcrun --sdk iphoneos --show-sdk-path 2>/dev/null); then
  clang -target arm64-apple-ios17 -isysroot "$sdk" -std=gnu11 -Wall -Wextra -Werror -fobjc-arc -c game/native/audio_host.m -o "$tmp/ios.o"
  echo "ok    it compiles for iOS"
fi
