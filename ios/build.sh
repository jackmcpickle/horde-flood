#!/bin/sh
# build.sh: the app for a real iPhone, unsigned, and then a look at what came out. Every warning is an error.
set -eu
cd "$(dirname "$0")/.."
log=build/ios/build.log
mkdir -p build/ios
if ! xcodebuild -project ios/HordeFlood.xcodeproj -scheme HordeFlood -configuration Release -destination generic/platform=iOS \
  -derivedDataPath build/ios/xcode CODE_SIGNING_ALLOWED=NO build >"$log" 2>&1; then
  grep -E 'error:|rejected|refused' "$log" >&2 || tail -40 "$log" >&2
  echo "ios:build failed; all of it is in $log" >&2
  exit 1
fi

app=build/ios/xcode/Build/Products/Release-iphoneos/HordeFlood.app
fail() { echo "ios:build: $1" >&2; exit 1; }
is() { [ "$(plutil -extract "$1" raw "$app/Info.plist")" = "$2" ] || fail "Info.plist: $1 isn't $2"; }
is CFBundleIdentifier au.com.mcpickle.hordeflood
is CFBundleDisplayName 'Horde Flood'
is CFBundleIcons.CFBundlePrimaryIcon.CFBundleIconName AppIcon
is UILaunchScreen.UIImageName Crest
is MinimumOSVersion 17.4
[ "$(lipo -archs "$app/HordeFlood")" = arm64 ] || fail "it isn't for arm64 alone"
vtool -show-build "$app/HordeFlood" | grep -q 'platform IOS$' || fail "it isn't for the iPhone"
[ -f "$app/Assets.car" ] || fail "it has no pictures"
# Public frameworks only, none of them for the network, and nothing bundled that we didn't mean to.
otool -L "$app/HordeFlood" | awk 'NR > 1 { print $1 }' | while read -r lib; do
  case $lib in
    */PrivateFrameworks/* | */Network.framework/* | */CFNetwork.framework/* | */WebKit.framework/*) fail "it links $lib" ;;
    /System/Library/Frameworks/* | /usr/lib/libobjc.A.dylib | /usr/lib/libSystem.B.dylib) ;;
    *) fail "it links $lib" ;;
  esac
done
if nm -u "$app/HordeFlood" | grep -E '^_(socket|connect|getaddrinfo|CFSocket.*|nw_.*)$|_NSURLSession'; then fail "it can reach the network"; fi
if nm -u "$app/HordeFlood" | grep -q '^_hf_'; then fail "part of the library is missing"; fi
echo "ok: $app, $(du -sk "$app" | cut -f1) KB, of which code $(($(stat -f %z "$app/HordeFlood") / 1024)) KB"
