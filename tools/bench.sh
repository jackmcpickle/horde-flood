#!/bin/sh
# bench.sh [--save] [BLOOD BENCH ARGS...]: runs the bench_* functions and compares them with the
# saved baseline. --save, or a first run, saves one instead.
#
# Exit 2 is a regression: about 2% more instructions, or more allocations or buffer copies. Time is
# only printed, because a busy machine changes it. Exit 1 with CHECKSUM_MISMATCH means a benchmark
# returned another value than the baseline did; it must not depend on how often `b.step()` ran.
#
# The baseline holds for this machine only, so it isn't committed. All worktrees share it: save on
# main, then compare in your worktree.
set -eu
cd "$(dirname "$0")/.."
dir=$(git rev-parse --path-format=absolute --git-common-dir)/horde-flood
base=$dir/bench.jsonl
save=
if [ "${1:-}" = --save ]; then save=1; shift; fi

if [ -n "$save" ] || [ ! -f "$base" ]; then
  mkdir -p "$dir"
  new=$(mktemp "$dir/bench.XXXXXX")
  trap 'rm -f "$new" "$new.lock"' EXIT
  # Without --hw the baseline has no instruction counts, and nothing could regress.
  blood bench --hw --save "$new" "$@" rules sim art sound headless
  mv "$new" "$base"
  echo "bench: this run is now the baseline"
else
  exec blood bench --hw --compare "$base" "$@" rules sim art sound headless
fi
