#!/bin/sh
# Runs inside the container that tools/docker.sh starts.
# `game` is type-checked and linted with the rest, and lint needs it: `art` has no other user. It is
# neither built nor tested here, because its window needs the native macOS UI libraries.
set -u
blood check || exit 1
sh tools/lint-blood.sh >/tmp/lint 2>&1 &
lint=$!
status=0
blood test rules sim art sound headless || { echo "docker: tests failed" >&2; status=1; }
wait "$lint" || { cat /tmp/lint >&2; echo "docker: strict lint failed" >&2; status=1; }
[ "$status" -ne 0 ] || echo "ok: check, test and lint on $(uname -sm)"
exit "$status"
