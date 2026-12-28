# Horde Flood

An idle lane defence for one player, offline. An orc horde floods down a canyon like water; soldiers
pour out of the base on their own and meet it. The player buys levels, picks units, casts skills, and
prestiges for crowns. No store, no ads, no accounts, no network.

Everything in it is ours: names, words, pictures, sounds and maps. `docs/balance.md` has the numbers.

## Screen

A phone-shaped window, 400 by 860 points. The battlefield is on top (400 by 533, one image from
`art`), with cash top left, level and orc counts top right. Below it: the base health bar, the army
panel (one row per unit: name, level, stars, bodies a second, damage, buy button), skill buttons and
AUTO, and a tab bar: Army, Skills, Prestige, Map, Quests. Dark slate, warm torchlight, blue buttons.
Buttons are at least 44 points tall.

## Layers

| Package | Owns | May use |
|---|---|---|
| `rules` | numbers, profile, purchases, prestige, quests, offline, save format, maps | nothing |
| `sim` | one battle: movement, crowding, targets, blows, skills | `rules` |
| `art` | the battlefield as pixels, sprites made in code | `rules`, `sim` |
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
