#!/bin/sh
# version.sh: the version that the commit checked out here will be released as, such as v0.2.0. Every merge to main is a
# release: a feat raises the minor version, a breaking change the major one (the minor one before 1.0), and anything
# else the patch version. Needs the whole history and its tags.
set -eu
cd "$(dirname "$0")/.."
tag=$(sh hooks/run.sh cog bump --auto --dry-run --skip-untracked 2>/dev/null) || tag=
case $tag in v[0-9]*) ;; *) tag=$(sh hooks/run.sh cog bump --patch --dry-run --skip-untracked) ;; esac
printf '%s\n' "$tag" | grep -Ex 'v[0-9]+\.[0-9]+\.[0-9]+' || { echo "cog gave no version: $tag" >&2; exit 1; }
