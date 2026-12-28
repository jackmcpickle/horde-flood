#!/bin/sh
# run.sh TOOL [ARGS...]: runs a tool at the version mise.toml pins, also from shells and GUI git
# clients that never activated mise.
PATH="$PATH:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin"
command -v mise >/dev/null || { echo "mise not found: https://mise.jdx.dev" >&2; exit 127; }
exec mise x -- "$@"
