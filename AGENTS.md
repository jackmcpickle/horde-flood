# Horde Flood

An offline idle horde game in pure Blood, UI included. Read `docs/design.md` first; `docs/balance.md`
has every number. `blood guide` prints the language's laws, `blood guide traps` its pitfalls.

## Verify

`mise.toml` pins the tools; without `mise activate`, prefix commands with `mise x --`.

- `blood check` and `blood test`: the inner loop.
- `mise run verify`: every fast check. Run it and `mise run test` before you finish.
- `mise run ci`: adds the same checks on Linux in Docker. It must pass before a merge to `main`.
- `blood lint` exits 0 while printing advice, so use `mise run lint:blood`, which fails on any advice or
  dead code. Fix findings in the source.
- `mise run mutate rules/some_file.blood` after writing tests: a survivor is a missing test, or a change that
  makes no difference.
- `mise run bench --save` on `main`, then `mise run bench` in your worktree, for a speed-up. A `bench_*`
  function must return the same value however often `b.step()` runs.

## Rules

- Game rules live in `rules/` and `sim/`, never in `game/`. Both stay pure (`caps: []`).
- Tests sit beside the code as `*_tests.blood` and say what the player would notice.
- Blood first. Shell for scripts. A little C or Objective-C only for what Blood has no way to reach (the sound
  device, the iPhone screen), and plain JavaScript for the browser page, each kept in a `native/` folder. No Python or
  TypeScript.
- Unfinished features hide behind `rules.Flags`, off by default, with their tests turning them on.
- Nothing copied from another game: no names, words, pictures, sounds or maps.
- One branch, `main`. Work in a worktree and land small conventional commits. Every push to `main` is a public release:
  `.github/workflows/release.yml` checks, tags, builds and publishes it. That is the only GitHub Action; every other
  check runs on this machine or in Docker.
