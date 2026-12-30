#!/bin/sh
# check.sh: opens build/web in a Chrome without a window, and fails unless the game starts and plays 60 frames within a
# minute.
set -eu
cd "$(dirname "$0")/.."
chrome=${CHROME:-$(command -v google-chrome || echo "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")}
[ -x "$chrome" ] || { echo "web:check needs Chrome; set CHROME to its program" >&2; exit 1; }
port=${PORT:-8977}
work=$(mktemp -d)
server=
browser=
# shellcheck disable=SC2329 # the trap calls it
finish() {
  for pid in $browser $server; do kill "$pid" 2>/dev/null && wait "$pid" 2>/dev/null || true; done
  # Chrome may write a last file as it ends.
  rm -rf "$work" 2>/dev/null || { sleep 2; rm -rf "$work" || true; }
}
trap finish EXIT
python3 -m http.server "$port" --bind 127.0.0.1 --directory build/web >"$work/server" 2>&1 &
server=$!
"$chrome" --headless=new --user-data-dir="$work/profile" --no-first-run --window-size=500,900 --remote-debugging-port=0 \
  --enable-logging=stderr "http://127.0.0.1:$port/index.html" >"$work/log" 2>&1 &
browser=$!
waited=0
while [ "$waited" -lt 60 ]; do
  if grep -q 'CONSOLE.*Horde Flood is playing' "$work/log"; then echo "ok: the page starts and plays"; exit 0; fi
  if grep 'CONSOLE.*Error' "$work/log" >&2; then echo "web:check: the game stopped" >&2; exit 1; fi
  sleep 1
  waited=$((waited + 1))
done
echo "web:check: the game didn't play within a minute" >&2
tail -10 "$work/server" "$work/log" >&2
exit 1
