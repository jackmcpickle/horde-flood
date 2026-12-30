#!/bin/sh
# notes.sh TAG: what a release says: how to play it, and what changed since the one before.
set -eu
cd "$(dirname "$0")/.."
tag=$1
cat <<N
**[Play in the browser](https://jackmcpickle.github.io/horde-flood/)**. The sound starts with your first press.

**On a Mac** with Apple Silicon, unpack the zip that ends in \`mac-arm64\` and open the app. The zip
comes a little later than the rest. The app isn't notarized, so the first
time macOS refuses: then choose Open Anyway in System Settings > Privacy & Security.

N
# cog only writes about tags that exist, so this one does for a moment.
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && { sh hooks/run.sh cog changelog --at "$tag"; exit; }
git tag "$tag"
trap 'git tag -d "$tag" >/dev/null' EXIT
sh hooks/run.sh cog changelog --at "$tag"
