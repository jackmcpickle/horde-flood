# Horde Flood

An offline idle horde game in pure Blood, UI included. Read `docs/design.md` first; `docs/balance.md`
has every number. `blood guide` prints the language's laws, `blood guide traps` its pitfalls.

## Verify

`mise.toml` pins the tools; without `mise activate`, prefix commands with `mise x --`.

- `blood check` and `blood test`: the inner loop.
- `blood lint --dead` must print `ok: 0 lint findings` before a merge to `main`.

## Rules

- Game rules live in `rules/` and `sim/`, never in `game/`. Both stay pure (`caps: []`).
- Tests sit beside the code as `*_tests.blood` and say what the player would notice.
- Blood only. Shell for scripts. No Python, TypeScript or native code.
- Nothing copied from another game: no names, words, pictures, sounds or maps.
- One branch, `main`, kept locally. Work in a worktree and land small conventional commits. No GitHub
  Actions: every check runs on this machine or in Docker.
