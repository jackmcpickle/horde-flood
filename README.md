# Horde Flood

Hold the canyon against the flood. An offline idle horde game written in Blood.

**[Play in the browser](https://jackmcpickle.github.io/horde-flood/)** · [Download for Mac](https://github.com/jackmcpickle/horde-flood/releases/latest)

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
| `mise run mac:app` | the Mac app and its zip as a release has them, in `build/mac` |
| `mise run web:build` | the game as a page, in `build/web`; needs `brew install lld` |
| `mise run web:check` | open that page in a Chrome without a window, and check that it plays |
| `mise run ios:build` | the iPhone app, unsigned, in `build/ios/xcode/Build/Products/Release-iphoneos` |
| `mise run ios:check` | play the iPhone app's code on this Mac, and compare its pictures with the Mac game's |
| `mise run ios:install` | sign the app and put it on your iPhone: see below |
| `mise run mutate` | plant small bugs in `rules` and `sim` for a minute, and list those no test notices. `--all` tries every one; `sh tools/mutate.sh --help` lists the options |
| `mise run bench` | run the `bench_*` functions and fail if one needs more instructions, allocations or copies than the saved baseline. `--save` renews the baseline |

`mutate` and `bench` aren't part of `ci`: one samples, and the other wants a quiet machine.

## Releases

Every push to `main` is a release. `.github/workflows/release.yml` runs the fast checks and the tests, and builds the Mac app
and the page. If all of it passes, it tags the commit, publishes both as a GitHub release, and puts the page on GitHub
Pages. The commits since the last tag choose the version: a `feat` raises the minor version, a breaking change the major
one (before 1.0 the minor one), and anything else the patch version. `sh tools/version.sh` says what comes next. Merges
that land while a release runs share the next one.

The Mac app is for Apple Silicon and isn't notarized, so the first time macOS refuses to open it: choose Open Anyway in
System Settings > Privacy & Security. There is no Windows build for now.

## In the browser

`web` hosts the same game as the Mac and the phone, compiled to WebAssembly. `web/native` is the page: it passes on input and
time, draws, and keeps the save in the browser's `localStorage`, so clearing the site's data deletes the save. A
page has no threads to share, so a worker runs the module a second time, only for the mixing desk. Browsers allow no sound
before the first press.

## On an iPhone

Needs Xcode (the Command Line Tools aren't enough) and an iPhone with iOS 17.4 or later. The first time:

1. In Xcode, open Settings > Accounts and add your Apple Account. A free one will do.
2. Connect the phone with a cable, unlock it, and tap Trust.
3. On the phone, turn on Settings > Privacy & Security > Developer Mode. It restarts. If the switch isn't there,
   open Xcode's Window > Devices and Simulators with the phone connected, and look again.
4. Run `mise run ios:install`. macOS may ask to use your signing key: choose Always Allow. With several teams or
   phones, set `HORDE_TEAM=ABCDE12345` or `HORDE_PHONE="My iPhone"`.
5. If the phone says "Untrusted Developer", open Settings > General > VPN & Device Management, tap your name under
   Developer App, and tap Trust. The phone needs the internet for that, once. The game itself never uses it.

Signed by a free account, the app stops opening after seven days. Run `mise run ios:install` again: it installs over
the old one, and the save stays. Deleting the app from the phone deletes the save. With a paid membership it lasts up
to a year.

`ios/HordeFlood.xcodeproj` is the same build for working in Xcode. The rules, the battle, the pictures and the panels
are the Blood of the Mac game. `ios/native` only has the screen, the fingers and the app's life cycle.

The game keeps quiet when the phone is set to silent, during calls, and after headphones are pulled out. While
another app plays music or a podcast, only the game's effects are heard.
