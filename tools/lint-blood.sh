#!/bin/sh
# `blood lint` exits 0 when it only has advice, so nothing but its all-clear line passes.
# `blood bench` calls the public bench_* functions that take a Bencher, but lint can't see that, so each is
# named as an entry. That replaces lint's own entries, the public mains, so they are named too. Anything
# else without a caller is still reported.
cd "$(dirname "$0")/.." || exit 1
entries=$(find . -name '*.blood' ! -path '*/.*/*' ! -path './build/*' -exec awk '
  FNR == 1 { ns = "" }
  /^namespace / { ns = $2 }
  /^pub fn main\(/ { print ns ".main" }
  match($0, /^pub fn bench_[A-Za-z0-9_]*\(mut [a-z_]+: std\.perf\.Bencher\)/) {
    name = substr($0, 8); sub(/\(.*/, "", name); print ns "." name
  }' {} + | sort)
set --
for entry in $entries; do set -- "$@" --entry "$entry"; done
out=$(blood lint --dead --format=compact "$@" 2>&1) && printf '%s\n' "$out" | grep -qx 'ok: 0 lint findings' && exit 0
printf '%s\n' "$out" >&2
exit 1
