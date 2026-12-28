#!/bin/sh
# PostToolUse: a fast check of the one file an edit touched. Exit 2 hands stderr back to the agent.
run=$(cd "$(dirname "$0")/../../hooks" && pwd)/run.sh
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 1
# Exit 1 (shown to the user, not blocking) when the tools themselves are missing.
file=$(sh "$run" jq -r '.tool_input.file_path // empty') || exit 1
[ -f "$file" ] || exit 0

# Check in the file's own checkout, which may be another worktree of this repository.
dir=$(dirname "$file")
repo=$(git rev-parse --path-format=absolute --git-common-dir) || exit 1
[ "$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = "$repo" ] || exit 0
rel=$(git -C "$dir" rev-parse --show-prefix)$(basename "$file")
cd "$(git -C "$dir" rev-parse --show-toplevel)" || exit 1

case "$rel" in
  *.blood) out=$(sh "$run" blood check 2>&1) ;;
  *.sh) out=$(sh "$run" shellcheck "$rel" 2>&1) ;;
  *) exit 0 ;;
esac || { printf 'Check of %s failed:\n%s\n' "$rel" "$out" | head -n 60 >&2; exit 2; }
