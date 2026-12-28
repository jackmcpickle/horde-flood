# Horde Flood

Hold the canyon against the flood. An offline idle horde game written in Blood.

See [the design](docs/design.md) and [the numbers](docs/balance.md).

## Set up

Needs an Apple Silicon Mac with the Xcode Command Line Tools, [mise](https://mise.jdx.dev), and Docker
for the Linux checks.

```sh
mise trust && mise install                       # Blood and every tool, at the pinned versions
mise x -- blood pkg fetch                        # the locked packages
mise x -- prek install --allow-missing-config    # git hooks, once per clone; all worktrees share them
```

## Commands

| Run | Does |
|---|---|
| `mise run check`, `mise run test` | type-check; run the tests |
| `mise run verify` | every fast check in parallel: types, strict lint, shell, spelling, secrets |
| `mise run docker` | check, test and lint on Linux, in a container without a network |
| `mise run ci` | `verify`, `test` and `docker`: everything a merge to `main` needs |
| `mise run build` | release build of the game: `build/horde-flood` |
| `mise run mutate` | plant small bugs in `rules` and `sim` for a minute, and list those no test notices. `--all` tries every one; `sh tools/mutate.sh --help` lists the options |
| `mise run bench` | run the `bench_*` functions and fail if one needs more instructions, allocations or copies than the saved baseline. `--save` renews the baseline |

`mutate` and `bench` aren't part of `ci`: one samples, and the other wants a quiet machine.
