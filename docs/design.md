# Horde Flood

An idle lane defence for one player, offline. An orc horde floods down a canyon like water; soldiers
pour out of the base on their own and meet it. The player buys levels, picks units, casts skills, and
prestiges for crowns. Heroes and towers join the army. No store, no ads, no accounts, no network.

Everything in it is ours: names, words, pictures, sounds and maps. `docs/balance.md` has the numbers.

## Screen

A phone-shaped window, 400 by 860 points. The battlefield is on top (400 by 533, one image from
`art`), with cash top left, level and orc counts top right. Below it: the base health bar, the army
panel (one row per unit: name, level, stars, bodies a second, damage, buy button), skill buttons and
AUTO, and a tab bar: Army, Skills, Prestige, Map, Quests. Dark slate, warm torchlight, blue buttons.
Buttons are at least 44 points tall.

## Hands on

- **Tap** (built, but off behind `rules.Flags.taps` until the rest is done; `HORDE_TAPS=1` turns it on) the battlefield to strike the orcs under the finger. It shows at once: a spark, a ring, a
  shove. `Battle.tap(x, y)` decides whether it counts.
- **Zoom** from the whole field (1x) to 4x, by pinch, wheel or the +/- buttons, towards the pointer. Drag
  to pan while zoomed; a double tap on the +/- pair's reset goes back to 1x. A drag of more than 8 points is
  never a tap. Zoomed in, sprites are redrawn at the larger size, never stretched pixels, and the view
  never shows anything outside the field. A battle doesn't know about the zoom.

## Layers

| Package | Owns | May use |
|---|---|---|
| `rules` | numbers, profile, purchases, prestige, quests, offline, save format, maps | nothing |
| `sim` | one battle: movement, crowding, targets, blows, skills | `rules` |
| `art` | the battlefield as pixels, sprites made in code | `rules`, `sim` |
| `sound` | effects and music, made in code; the mixer; and the director, which decides what a battle sounds like | `rules`, `sim` |
| `headless` | bots that play runs, for balance | `rules`, `sim` |
| `game` | window, UI, input, clock, save file | everything |

`rules/plan.blood` and `sim/battle.blood` are the seams. `rules`, `sim` and `art` keep `caps: []`: no
clock, files or randomness of their own. The same plan and seed give the same battle, byte for byte.

## Budgets, on an Apple M1, release build

| Work | Limit |
|---|---|
| `Battle.step` with 6,000 bodies | 6 ms |
| `Painter.paint` with 6,000 marks | 7 ms |
| heap allocations in either, once warm | 0 |

## Proof

Fast code is trusted because something simple checks it. All of this is Blood's own `verify` package
and `std.Tape` (`blood guide testing`), so a failure shrinks to a small case and prints a token that replays it.

| Tool | Used for |
|---|---|
| `verify.compare` | every optimised routine against a short, obvious, slow twin kept in the tests: neighbour search, flow field, target choice, blits, plan building |
| `verify.property` | laws over random input: orcs are accounted for, no body in a wall, no negative balance, saves round-trip, screen to world and back |
| `verify.spec` | the run's life cycle as a small model (fighting, cleared, lost, prestige, travel), explored in full, and the real `Profile` made to conform to it |
| `verify.breaks` | planted bugs: each law above must catch at least one deliberate mistake, so no test passes for nothing |
| mutation run | a script that changes one operator or constant at a time in `rules` and `sim` and reports what no test notices |
| `@budget`, `blood bench` | no heap allocation once warm, and the time limits above |

A speed-up lands only with before and after numbers from the same machine, and its twin still agreeing.
