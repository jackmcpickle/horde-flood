#!/bin/sh
# install.sh: signs the app with your own Apple account and puts it on your iPhone. README.md says what to set up
# first. HORDE_TEAM=ABCDE12345 picks the team, HORDE_PHONE=NAME the phone, if there is more than one.
set -eu
cd "$(dirname "$0")/.."
fail() { echo "ios:install: $1" >&2; exit 1; }

team=${HORDE_TEAM:-}
if [ -z "$team" ]; then
  # The team is the OU of the certificate that Xcode made. This only reads its public half.
  teams=$(security find-certificate -a -c 'Apple Development' -p | awk '
    /BEGIN CERTIFICATE/ { cmd = "openssl x509 -noout -subject -nameopt multiline 2>/dev/null" }
    { print | cmd }
    /END CERTIFICATE/ { close(cmd) }' | awk -F' = ' '/organizationalUnitName/ { print $2 }' | sort -u)
  [ -n "$teams" ] || fail "no Apple Development certificate. In Xcode, Settings > Accounts, add your Apple Account first."
  [ "$(printf '%s\n' "$teams" | wc -l)" -eq 1 ] || fail "more than one team; set HORDE_TEAM to one of these:
$teams"
  team=$teams
fi

list=$(mktemp)
trap 'rm -f "$list"' EXIT
xcrun devicectl list devices --quiet --json-output "$list" >/dev/null || fail "can't list phones"
phones=$(sh hooks/run.sh jq -r --arg name "${HORDE_PHONE:-}" '.result.devices[]
  | select(.hardwareProperties.deviceType == "iPhone" and .connectionProperties.pairingState == "paired")
  | select($name == "" or .deviceProperties.name == $name)
  | .deviceProperties.name' "$list")
[ -n "$phones" ] || fail "no paired iPhone. Connect it with a cable, unlock it and tap Trust."
[ "$(printf '%s\n' "$phones" | wc -l)" -eq 1 ] || fail "more than one iPhone; set HORDE_PHONE to a name:
$phones"
phone=$phones
echo "Signing for team $team and installing on $phone..."

log=build/ios/install.log
mkdir -p build/ios
# Xcode makes the app id and the profile, and registers the phone with your team, if they aren't there yet.
if ! xcodebuild -project ios/HordeFlood.xcodeproj -scheme HordeFlood -configuration Release -destination "platform=iOS,name=$phone" \
  -derivedDataPath build/ios/signed -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
  DEVELOPMENT_TEAM="$team" build >"$log" 2>&1; then
  grep -E 'error:|rejected|refused' "$log" >&2 || tail -40 "$log" >&2
  fail "couldn't build or sign; all of it is in $log"
fi
xcrun devicectl device install app --device "$phone" build/ios/signed/Build/Products/Release-iphoneos/HordeFlood.app
echo "Installed. If the phone says 'Untrusted Developer', see README.md."
