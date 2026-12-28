#!/bin/sh
# Stop: type-check, strict lint and tests, when this branch or the working tree changes Blood.
# Exit 2 keeps the agent working, with stderr as the reason.
run=$(cd "$(dirname "$0")/../../hooks" && pwd)/run.sh
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 1
input=$(cat)
active=$(printf '%s' "$input" | sh "$run" jq -r '.stop_hook_active // false') || exit 1
# Already continuing because of this hook: let the agent stop rather than loop.
[ "$active" = true ] && exit 0

# Verify the checkout the session is in, which may be another worktree of this repository.
cwd=$(printf '%s' "$input" | sh "$run" jq -r '.cwd // empty') || exit 1
repo=$(git rev-parse --path-format=absolute --git-common-dir) || exit 1
if [ "$(git -C "${cwd:-.}" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" = "$repo" ]; then
  cd "$(git -C "${cwd:-.}" rev-parse --show-toplevel)" || exit 1
fi

# Compare with the merge base, so that committing the work doesn't skip the checks.
base=$(git merge-base HEAD main 2>/dev/null)
set -- '*.blood'
if [ -n "$base" ] && git diff --quiet "$base" -- "$@" &&
  [ -z "$(git ls-files --others --exclude-standard -- "$@")" ]; then
  exit 0
fi

fail() {
  printf '%s failed:\n' "$1" >&2
  printf '%s\n' "$2" | tail -n 60 >&2
}
# Lint and tests say nothing useful about code that doesn't type-check.
out=$(sh "$run" blood check 2>&1) || { fail "blood check" "$out"; exit 2; }
status=0
out=$(sh "$run" mise run lint:blood 2>&1) || { fail "mise run lint:blood" "$out"; status=2; }
out=$(sh "$run" blood test 2>&1) || { fail "blood test" "$out"; status=2; }
exit $status
