#!/bin/sh
# Runs tools/docker-checks.sh on Linux, against the working tree as it is now.
# Blood's cache lives in a volume, so a rerun only redoes what an edit changed. To start afresh:
#   docker volume rm horde-flood-blood-cache && docker rmi horde-flood-checks
set -eu
cd "$(dirname "$0")/.."
image=horde-flood-checks

old=$(docker image inspect --format '{{.Id}}' "$image" 2>/dev/null || true)
docker build --quiet --platform linux/arm64 --tag "$image" . >/dev/null
new=$(docker image inspect --format '{{.Id}}' "$image")
# Don't leave the image this build replaced behind. It stays if another worktree is still using it.
if [ -n "$old" ] && [ "$old" != "$new" ]; then docker rmi "$old" >/dev/null 2>&1 || true; fi

exec docker run --rm --init --platform linux/arm64 \
  --cpus 4 --memory 4g --env BLOOD_JOBS=4 --env BLOOD_THREADS=4 \
  --network none --read-only --cap-drop ALL --security-opt no-new-privileges \
  --tmpfs /tmp:exec,mode=1777,size=1g \
  --volume "$PWD:/src:ro" --volume horde-flood-blood-cache:/cache "$image"
