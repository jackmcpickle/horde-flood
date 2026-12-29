# Horde Flood

An idle lane defence for one player, offline. An orc horde floods down a canyon like water; soldiers
pour out of the base on their own and meet it. The player buys levels, picks units, casts skills, and
prestiges for crowns. Heroes and towers join the army. No store, no ads, no accounts, no network.

Everything in it is ours: names, words, pictures, sounds and maps. `docs/balance.md` has the numbers.

## Screen

A phone-shaped window, 400 by 860 points on a Mac, and an iPhone of 375 by 667 points or more. It shows what
the player needs now; the rest is one tap away. Dark slate, warm torchlight, blue buttons that spend. No
target is smaller than 44 points.

**The battle.** The battlefield, one image from `art` and always 3 to 4, takes the full width where three
rows still fit below it, and nearly that on the smallest phone. A thin line above it has the zone and what the
player owns: gems, and crowns, medals and tokens once they have come. Over it lie, at the top left, the cash,
the income, and in small numbers the orcs left and killed; at the top right the level, the gear and the Boost. The Boost is
a blue button that says what it does; while it runs it is a clock, with a button of its own for five more minutes,
which goes when they wouldn't all count. Under it come gifts that wait: a chest, a finished quest, a free
summon. The first two are taken on the spot, the others lead to their page. Three show at most, each for 20 seconds, and then only
the light on its tab tells of it. At its foot lie a round button for each open skill slot, AUTO once there is a skill, a button
for the whole field while zoomed in, and how many levels a press buys (x1, x10, Max). The base's health is a
line along the foot, with a number once it is hurt. Below is a row for each unit: picture, name, level,
stars, price. A press on the row shows its numbers now and at its next star. The last row opens the choice of a new unit, which takes the
place of the army until it is made.

**Zoomed in**, the battle fills all the room between the title and the panel, whatever its shape, and what sticks out is cut off;
every edge of the field can still be dragged into sight. Only the whole field keeps its 3 to 4.

**The grip.** The panel of units has a short bar on its edge. Pulled or tapped, the panel rests at two rows, at what a
full-width field leaves, or at three fifths of the window with the tabs. The battle takes what is left and stays whole, so under a high
panel it is small, and then the gifts and the damage list wait until there is room again.

**Tabs.** A badge and a word. All five are there from the start, and open one by one: Quests at once, Arsenal at level 5,
Prestige at 8, Heroes at 10, Map at 15. One that isn't open yet is dim, and a press says when it will be. What was ever
reached decides, by the profile, so a tab that has opened never closes. A light means that something waits: a chest, a quest to claim, a free summon, a prestige that pays more than the last
(kept in the save), or an upgrade that can be paid for.

**Pages** cover the battle, which goes on unpainted. A page has its main button first and lines as compact as
a unit's row; odds, abilities and what isn't found yet open where they are pressed. The Arsenal has
Troops, Skills and Towers.

**The guide**, under Troops, has a page for each soldier and each orc: what it does, its numbers as they are
in the battle now, and bars that compare it with its kind. A soldier's page also opens from the choice of a
new unit and from a unit's row, so it doesn't need the Arsenal. An orc not met yet shows only the level it
comes at. Who is good against an orc is measured by `bots advice`, not thought up.

## Hands on

- **Tap** (built, but off behind `rules.Flags.taps` until the rest is done; `HORDE_TAPS=1` turns it on) the battlefield to strike the orcs under the finger. It shows at once: a spark, a ring, a
  shove. `Battle.tap(x, y)` decides whether it counts.
- **Zoom** from the whole field (1x) to 4x: by pinch on a phone, by wheel, two fingers or the + and - keys on the Mac,
  towards the pointer. Drag to pan while zoomed. One button, there only while zoomed in, shows the whole field again. A
  drag of more than 8 points is never a tap. Zoomed in, sprites are redrawn at the larger size, never stretched pixels,
  and the view never shows anything outside the field. A battle doesn't know about the zoom.

## Layers

| Package | Owns | May use |
|---|---|---|
| `rules` | numbers, profile, purchases, prestige, quests, offline, save format, maps | nothing |
| `sim` | one battle: movement, crowding, targets, blows, skills. And the run: one battle after another, between a profile and the field | `rules` |
| `art` | the battlefield as pixels, sprites made in code | `rules`, `sim` |
| `sound` | effects and music, made in code; the mixer; and the director, which decides what a battle sounds like | `rules`, `sim` |
| `headless` | bots that play runs, for balance | `rules`, `sim` |
| `game` | window, UI, input, clock, save file | everything |

`rules/plan.blood` and `sim/battle.blood` are the seams of a battle. Above it, `sim/run.blood` pays kills, cools skills,
settles a battle and times the pause, for the window and the bots alike. `game/session.blood` is the life of an open
game, from its save to its save; the Mac's window and the iPhone only bring input and show pictures. `rules`, `sim` and `art` keep `caps: []`: no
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
