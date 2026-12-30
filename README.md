# Horde Flood

Hold the canyon against the flood. An offline idle horde game for Mac, iPhone and the browser, written in
[Blood](https://github.com/anomalyco/blood), interface included.

**[Play in the browser](https://jackmcpickle.github.io/horde-flood/)** · [Download for Mac](https://github.com/jackmcpickle/horde-flood/releases/latest)

Orcs pour down a canyon like water, thousands to a level. Your soldiers walk out of the base on their own to
meet them. You spend the gold on levels, choose which units join, cast skills, and trade a run for crowns
when the horde gets too strong.

There is no store, no ads, no account and no network.

| The horde meets the army | Zoomed in | Level won |
|:---:|:---:|:---:|
| <img src="docs/screenshots/battle.jpg" width="260" alt="A green mass of orcs fills the top of a forked canyon while soldiers stream up from the base"> | <img src="docs/screenshots/battle-zoomed.jpg" width="260" alt="The same battle closer, with an archer tower and a ballista firing over the road"> | <img src="docs/screenshots/breakthrough.jpg" width="260" alt="A Breakthrough banner: level 12 won, with gold for the orcs that were left"> |

## The game

- **Army.** Ten kinds of soldier, from the Warrior to the Sapper, who runs in and blows up. Every 25 levels
  a unit earns a star, which raises its damage and health.
- **Winning.** Kill the whole horde, or get enough soldiers out through the orcs' gates for a breakthrough.
  If the base falls, you drop one level and keep your cash.
- **Skills, heroes and towers.** Fifteen of each, summoned with gems or tokens you earn by playing. Up to three
  of each are in use at once. Skills can cast themselves.
- **Prestige.** From level 10, trade the run for crowns. They buy upgrades that last, and an 18-step path for each soldier.
- **Zones.** Ten zones of 20 levels, fought over 18 maps. After the tenth they repeat, harder.
- **Time away.** The army earns gold while the game is closed, for up to 4 hours at first.

## The menus

The battle goes on behind every page. All five tabs show from the start, and open as you reach the level for each.

| Troops | A soldier's page | Skills | Towers |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/troops.png" width="200" alt="The Arsenal's list of ten soldiers"> | <img src="docs/screenshots/soldier.png" width="200" alt="The Archer's page, with strengths, weaknesses, numbers and crown path"> | <img src="docs/screenshots/skills.png" width="200" alt="Skill summons, slots and levels"> | <img src="docs/screenshots/towers.png" width="200" alt="Tower summons and slots"> |

| Heroes | Prestige | Map | Quests |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/heroes.png" width="200" alt="Hero summons, slots and levels"> | <img src="docs/screenshots/prestige.png" width="200" alt="Crowns for this run, upgrades and unit paths"> | <img src="docs/screenshots/map.png" width="200" alt="The zones, with travel between those that are open"> | <img src="docs/screenshots/quests.png" width="200" alt="The chest and the five quests of the day"> |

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

Every push to `main` is a release, made by `.github/workflows/release.yml`. On Linux it runs the fast checks and the tests
and builds the page. If all of it passes, it tags the commit, publishes a GitHub release and puts the page on GitHub Pages.
The Mac app is built at the same time on one of GitHub's Macs, which can be hard to get, and joins the release when it is
done. If no Mac came, the run says so, and `gh run rerun RUN --failed` asks again. The commits since the last tag choose the version: a `feat` raises the minor version, a breaking change the major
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
