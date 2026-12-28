#!/bin/sh
# `blood lint` exits 0 when it only has advice, so nothing but its all-clear line passes.
out=$(blood lint --dead --format=compact 2>&1) && printf '%s\n' "$out" | grep -qx 'ok: 0 lint findings' && exit 0
printf '%s\n' "$out" >&2
exit 1
