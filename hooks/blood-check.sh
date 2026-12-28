#!/bin/sh
# Type-checks the workspace when a commit touches Blood. prek passes the added and changed .blood
# files; it never passes deleted or renamed ones, so ask git about those.
if [ $# -eq 0 ] && git diff --cached --quiet --diff-filter=DR -- '*.blood'; then exit 0; fi
exec sh "$(dirname "$0")/run.sh" blood check
