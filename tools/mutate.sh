#!/bin/sh
# mutate.sh [OPTIONS] [PATH...]: plants one small bug at a time in PATH (default: rules sim), runs the
# tests that reach it, and lists the bugs no test noticed.
#
#   --all          try every mutant, however long it takes
#   --seconds N    time to spend, set-up included (default 60)
#   --seed N       repeat an earlier sample
#   --jobs N       mutants at a time, 1 to 3 (default 3)
#   --timeout N    seconds before a single test counts as hung (default 10)
#   --root DIR     the workspace to work on (default: this one)
#
# It works on copies in a new temporary directory, with a Blood cache of its own, and never writes to
# the workspace. Survivors don't make it fail: each one is a question, because some changes make no
# difference to behaviour. A run that got no verdict on any mutant, as when setting up took all the time,
# proves nothing: it says INCONCLUSIVE and exits 3.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
usage() { sed -n '2,/^set /{/^#/s/^# \{0,1\}//p;}' "$0" >&2; exit 2; }
number() { case ${1:-} in '' | *[!0-9]*) usage ;; esac; }

root=$here/.. all='' seconds=60 seed='' jobs=3 timeout=10
while [ $# -gt 0 ]; do
  case $1 in
    --all) all=1; shift; continue ;;
    --seconds) number "${2:-}"; seconds=$2 ;;
    --seed) number "${2:-}"; seed=$2 ;;
    --jobs) number "${2:-}"; jobs=$2 ;;
    --timeout) number "${2:-}"; timeout=$2 ;;
    --root) [ -d "${2:-}" ] || usage; root=$2 ;;
    -*) usage ;;
    *) break ;;
  esac
  shift 2
done
[ "$jobs" -ge 1 ] || jobs=1
[ "$jobs" -le 3 ] || jobs=3
[ -n "$seed" ] || seed=$(($(date +%s) % 100000))
[ $# -gt 0 ] || set -- rules sim
cd "$root"
start=$(date +%s)

export LC_ALL=C
# Give each worker a process group, so that stopping it also stops the Blood it runs.
set -m
pids=''
tmp=$(mktemp -d /tmp/horde-mutate.XXXXXX)
cleanup() {
  trap - EXIT
  for pid in $pids; do kill -- "-$pid" 2>/dev/null || true; done
  # Blood's idle test workers leave the group, but name the directory in their command line.
  pkill -f "$tmp/" 2>/dev/null || true
  rm -rf "$tmp" 2>/dev/null || { sleep 1; rm -rf "$tmp"; }
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# --- The mutants, in an order the seed decides.
find "$@" -type f -name '*.blood' ! -name '*_tests.blood' ! -name package.blood ! -name workspace.blood |
  sort > "$tmp/files"
while IFS= read -r file; do
  awk -v file="$file" -f "$here/mutants.awk" "$file"
done < "$tmp/files" |
  awk -v seed="$seed" 'BEGIN { srand(seed) } { printf "%.9f\t%s\n", rand(), $0 }' | sort -n | cut -f2- > "$tmp/mutants"
total=$(wc -l < "$tmp/mutants" | tr -d ' ')
[ "$total" -gt 0 ] || { echo "mutate: nothing to mutate in $*" >&2; exit 1; }

# --- A copy of the workspace for each worker, and a Blood cache none of the real ones share.
# `game` is a stub there: it holds no rules, its UI is slow to build, and package.lock needs its manifest. `ios`
# is one too, as it is built on `game`.
mkdir "$tmp/base" "$tmp/t" "$tmp/out"
tar -cf - --exclude ./.git --exclude ./.claude --exclude ./.blood --exclude ./build --exclude ./shots . |
  tar -xf - -C "$tmp/base"
if [ -d "$tmp/base/game" ]; then
  find "$tmp/base/game" -name '*.blood' ! -name package.blood -exec rm {} +
  printf 'namespace game\n\npub fn main() -> u8 { 0 }\n' > "$tmp/base/game/main.blood"
fi
if [ -d "$tmp/base/ios" ]; then
  find "$tmp/base/ios" -name '*.blood' ! -name package.blood -exec rm {} +
  printf 'namespace ios\n\npub fn stub() -> u8 { 0 }\n' > "$tmp/base/ios/phone.blood"
fi
export BLOOD_PKG_CACHE="${BLOOD_PKG_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/blood/v1/pkgs}"
export BLOOD_CACHE_DIR="$tmp/cache" TMPDIR="$tmp/t"
# Blood remembers verdicts. Make it run the tests every time instead.
export BLOOD_NO_VERDICT_CACHE=1

# run LIMIT OUT ARGS...: `blood ARGS`, killed after LIMIT seconds (status 124).
run() {
  limit=$(($1 * 10)) out=$2 ticks=0
  shift 2
  blood "$@" > "$out" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$ticks" -ge "$limit" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      return 124
    fi
    sleep 0.1
    ticks=$((ticks + 1))
  done
  wait "$pid"
}

# Every worker first runs all tests unchanged. That warms its cache, and a suite that already fails, or
# is empty, would make every mutant look caught, or missed.
w=0
while [ "$w" -lt "$jobs" ]; do
  cp -R "$tmp/base" "$tmp/w$w"
  (cd "$tmp/w$w" && run 600 "$tmp/out/$w" test --timeout "$timeout") &
  pids="$pids $!"
  w=$((w + 1))
done
w=0
for pid in $pids; do
  wait "$pid" || {
    echo "mutate: the tests must pass before mutating (seconds for one test: --timeout $timeout):" >&2
    tail -n 30 "$tmp/out/$w" >&2
    exit 1
  }
  w=$((w + 1))
done
warm=$(($(date +%s) - start))
hard=$((warm + timeout * 3))

# --- One worker: every JOBS-th mutant, until the time is up.
work() {
  cd "$tmp/w$1"
  awk -v w="$1" -v jobs="$jobs" 'NR % jobs == w' "$tmp/mutants" > "$tmp/todo$1"
  while IFS='	' read -r file line col len new old; do
    if [ -z "$all" ] && [ $(($(date +%s) - start)) -ge "$seconds" ]; then break; fi
    NEW=$new awk -v line="$line" -v col="$col" -v len="$len" '
      NR == line { $0 = substr($0, 1, col - 1) ENVIRON["NEW"] substr($0, col + len) } { print }
    ' "$tmp/base/$file" > "$file"
    status=0
    run "$hard" "$tmp/out/$1" test --timeout "$timeout" --fail-fast --all-reaching "$file" || status=$?
    case $status in
      0) verdict=survived ;;
      1) verdict=killed; ! grep -q '^  timeout ' "$tmp/out/$1" || verdict=hung ;;
      124) verdict=hung ;;
      *)
        if grep -q 'no matching tests' "$tmp/out/$1"; then verdict=untested
        elif grep -q 'rejected' "$tmp/out/$1"; then verdict=invalid
        # How Blood's VM reports a test that ran out of time or steps.
        elif grep -q 'without a verdict' "$tmp/out/$1"; then verdict=hung
        else verdict=unclear; fi ;;
    esac
    printf '%s\t%s:%s\t%s\t%s\t%s\n' "$verdict" "$file" "$line" "$old" "$new" \
      "$(sed -n "${line}s/^ *//p" "$tmp/base/$file")" >> "$tmp/results$1"
    cp "$tmp/base/$file" "$file"
  done < "$tmp/todo$1"
}
pids=''
w=0
while [ "$w" -lt "$jobs" ]; do
  : > "$tmp/results$w"
  work "$w" &
  pids="$pids $!"
  w=$((w + 1))
done
for pid in $pids; do wait "$pid"; done

# --- The report.
cat "$tmp"/results[0-9] | sort -t '	' -k2,2V > "$tmp/results"
awk -F '\t' -v total="$total" -v seed="$seed" -v warm="$warm" -v seconds="$seconds" -v took=$(($(date +%s) - start)) '
  { n[$1]++ }
  $1 == "survived" || $1 == "untested" || $1 == "unclear" {
    printf "%s  %s -> %s  %s\n    %s\n", $2, $3, $4, ($1 == "survived" ? "" : "(" $1 ")"), $5
  }
  END {
    judged = n["killed"] + n["hung"] + n["survived"] + n["untested"]
    caught = n["killed"] + n["hung"]; missed = n["survived"] + n["untested"]
    printf "\n%d of %d mutants in %d s, seed %d: %d killed (%d by hanging), %d survived (%d reached by no test), %d did not compile",
      NR, total, took, seed, caught, n["hung"], missed, n["untested"], n["invalid"]
    if (n["unclear"]) printf ", %d unclear", n["unclear"]
    if (judged) printf ". Caught %d%%", 100 * caught / (caught + missed)
    print "."
    if (!judged) {
      printf "INCONCLUSIVE: no mutant was judged. Setting up took %d s of the %d; give it more with --seconds.\n", warm, seconds
      exit 3
    }
  }' "$tmp/results"
