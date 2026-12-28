# Balance reference

The numbers Horde Flood starts from. They come from studying Horde Rush for a private, offline game.
Only numbers and rules are here: no art, sound, text or maps were taken, and none may be added.
Change a number in `rules/`, not here, once the game has its own balance.

## Levels

- Level L pours `min(6 * 1.25^(L-1), 45)` orcs a second for `min(45 + 10(L-1), 120)` seconds; from
  level 12 the seconds grow by 10 a level again, up to 250. Budget = pour * seconds, at most 50,000.
- Orc health at level L is the product of a per-level factor: 1.3 for levels 2 and 3, 1.402 for 4 to
  10, 1.73 for 11 to 13, 1.36781 from 14. Damage: 1.22, 1.293, 1.52, 1.27031 at the same levels.
  Speed: +1.5% a level.
- Zone Z multiplies health by 3^(Z-1), damage by 2.3^(Z-1), gold by 2.4^(Z-1). Clearing level 20 of a
  zone opens the next. Ten zones, then they repeat, ever harder.
- Kill gold = gold * 0.667 * (1 + 0.25(L-1)). A level's total gold is at least 1.65 times the level
  before (1.3313 from level 14), so gold per kill rises once the budget stops growing.
- **Maps.** Flow = gate cells / 6 (a gate three units wide is 1). It multiplies the pour and the budget,
  never gold per kill, so a wide map has more orcs and pays more. To keep it fair, orc health is
  multiplied by `flow^-0.834` and damage by `flow^-0.637`, both times a tuning factor per map, found by
  the bots (0.55 to 1.45 in the reference). Checks: level 11 on flow 4 has 21,600 orcs; level 7 on 1.33
  has about 3,200.
- **Breakthrough.** The army pushes up from the start. Once 25 soldiers have walked out through the
  gates the level is won, and every orc not yet killed pays its gold as if it had been. Killing the
  whole budget wins too.
- **Faucet.** The pour follows the battle. Take how far up their road the last 30 orcs died, as a median
  (0 at the base, 1 at the gates). An even fight is about 0.75; from there to 0.98 the pour rises in a
  line to 1.5 times. It only spends the budget sooner. Smooth it over 2.5 seconds.
- Base health 75. At 0 the game drops one level (never below 1) and keeps the cash. An orc that gets
  through costs its base damage. The next level starts 2 seconds after a clear.
- An alive cap of 1,200 soldiers; spawning waits while it is full.

## Army

- Row price at unit level N: `price(slot) * 1.05^(N-1)`; slot 1 costs 10, later slots their unlock cost:
  100, 700, 4,900, 34,000, 240,000, 1.7M, 12M, 82M, 580M.
- Bodies a second: `base * (1 + 0.05(N-1))`, times Spawn Rate. A unit in slot 2 or later starts at 30%
  of its rate and reaches all of it at level 6.
- Every 25 levels is a star: damage and health x1.3, and 1 gem.
- Damage and health by slot: 1, 3.3, 10.89, 35.94, 118.6, 391.4, 1291.5, 4261.9, 14064, 46412.
- Slot 1 is always the Warrior. Each later unlock offers two random units not yet in the army, with one
  free reroll. Three slots, plus one per level of Unit Slots.

## Taps (ours, not in the reference)

A tap hits up to 6 of the nearest orcs within 0.45 units for 40% of Army Damage, at most 8 times a second.
The crown upgrade Heavy Hand (reveal cost 10, 20 levels, geometric x1.25 to x10, Cash Multiplier's costs)
raises it. Kills by tap pay like any other. Taps are a bonus for playing along, never a need: over a
run to level 10, a bot tapping 4 times a second should finish 10% to 25% sooner than one that never
taps, and every level must stay winnable without a tap. Tune the 40% until that holds.

## Prestige

- From level 10. Crowns = `max(30, floor(10 * (run gold / 69.034)^0.15))`.
- Resets cash, army and level. Keeps crowns, upgrades, gems, skills, quests and zones. Travelling to
  another open zone is a prestige too, and pays the same (nothing below level 10).
- General upgrades appear one at a time, at the reveal cost in the table; Unit Slots, Cash Multiplier
  and Spawn Rate are there from the start.

## Offline

Away for 3 minutes or more, up to 4 hours plus Offline Duration: 10% of the recent gold rate, times
Offline Income.

## No money, no ads

There is no store and there are no ads. What they sold is here for playing:

| Sold there | Here |
|---|---|
| x2 units for 5 minutes, by ad | the Boost button, free, up to 25 minutes stacked |
| x2 crowns on a prestige, by ad | always on |
| x2 offline cash, by ad | always on |
| permanent x2 crowns, x3 crowns, x2 cash | Blessings: earned by clearing level 20 of zones 1, 2 and 3 |
| gems | stars, quests, zone milestones (levels 5, 10, 15, 20: 25, 25, 50, 100 gems) and the chest |
| the flying chest | 30%: 20 to 30 gems; 70%: 30 seconds of income times 14. Every 60 seconds, 10 a day |

Skill summons cost 100 gems, ten for 900, and the first is free. Skill slots 2 and 3 cost 300 and 900
gems. Skill level N+1 takes N copies.

## Soldiers

| Unit | HP | Damage | Interval | Reach | Aggro | Splash | Knock | Pierce | Spread | Shot speed | Shot life | Stun | Speed | Radius | Mass |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Warrior | 30 | 5 | 0.8 | 0.06 | 1.6 | 0 | 0.3 | 1 | 0.06 | 11 | 0.45 | 0 | 1.45 | 0.13 | 1.6 |
| Archer | 12 | 4 | 0.85 | 0.06 | 3.8 | 0 | 0.15 | 2 | 0.05 | 10 | 0.45 | 0 | 1.45 | 0.11 | 0.9 |
| Wizard | 14 | 7 | 1.6 | 0.06 | 3.4 | 0.55 | 3 | 1 | 0.05 | 6 | 0.45 | 0 | 1.35 | 0.12 | 1 |
| Grenadier | 16 | 7 | 1.5 | 0.06 | 3.6 | 0.6 | 4.5 | 1 | 0.12 | 7 | 0.45 | 0 | 1.35 | 0.12 | 1.1 |
| Flamer | 20 | 3.1 | 0.15 | 0.06 | 0.9 | 0 | 0 | 1 | 0.32 | 3.2 | 0.32 | 0 | 1.3 | 0.13 | 1.3 |
| Ninja | 14 | 2.45 | 0.75 | 0.06 | 3.4 | 0 | 0.12 | 6 | 0.06 | 9 | 0.45 | 0 | 1.6 | 0.11 | 0.9 |
| Valkyrie | 45 | 7.7 | 1 | 0.1 | 1.9 | 0.45 | 0.35 | 1 | 0.06 | 11 | 0.45 | 0 | 1.55 | 0.14 | 2 |
| Minigunner | 34 | 1.86 | 0.1 | 0.06 | 2.5 | 0 | 0.04 | 2 | 0.1 | 15 | 0.45 | 0 | 1.15 | 0.14 | 1.8 |
| Shocker | 16 | 2.75 | 1.8 | 0.06 | 3.4 | 0.75 | 0.12 | 1 | 0.1 | 6.5 | 0.45 | 0.9 | 1.35 | 0.12 | 1 |
| Sapper | 20 | 27 | 0.2 | 0.06 | 2.6 | 1 | 7 | 1 | 0.06 | 11 | 0.45 | 0 | 1.9 | 0.12 | 1 |

Base bodies a second (level 1): Warrior 0.8, Archer 0.5, Wizard 0.35, Grenadier 0.3, Flamer 0.28, Ninja 0.32, Valkyrie 0.24, Minigunner 0.22, Shocker 0.2, Sapper 0.9.

Attack: Warrior Melee; Valkyrie Spin; Archer, Ninja, Minigunner Shot; Wizard, Grenadier, Shocker Lob; Flamer Cone (sets fire); Sapper Suicide.

## Orcs

| Unit | HP | Damage | Interval | Reach | Aggro | Splash | Knock | Pierce | Spread | Shot speed | Shot life | Stun | Speed | Radius | Mass |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Orc | 10.3 | 2.57 | 0.9 | 0.05 | 3 | 0 | 0 | 1 | 0.06 | 11 | 0.45 | 0 | 1.25 | 0.14 | 1 |
| Thrower | 12.3 | 5.13 | 3 | 0.05 | 3 | 0.3 | 0.8 | 1 | 0.1 | 6 | 0.45 | 0 | 1.2 | 0.14 | 1 |
| Spear | 41 | 9 | 1.1 | 0.3 | 3 | 0 | 0 | 1 | 0.06 | 11 | 0.45 | 0 | 1.1 | 0.18 | 2.5 |
| Horned | 51.3 | 9 | 1.25 | 0.1 | 3 | 0 | 0.15 | 1 | 0.06 | 11 | 0.45 | 0 | 1.05 | 0.19 | 3 |
| Club | 51.3 | 9 | 1.25 | 0.1 | 3 | 0 | 0.15 | 1 | 0.06 | 11 | 0.45 | 0 | 1.05 | 0.19 | 3 |
| Brute | 51.3 | 9 | 1.25 | 0.1 | 3 | 0 | 0.15 | 1 | 0.06 | 11 | 0.45 | 0 | 1.05 | 0.19 | 3 |
| Elite | 328 | 15.4 | 1.7 | 0.14 | 3 | 0.4 | 6 | 1 | 0.06 | 11 | 0.45 | 0 | 0.9 | 0.29 | 10 |

| Orc | From level | Weight | Gold | Base damage |
|---|---|---|---|---|
| Orc | 1 | 12 | 1 | 1 |
| Thrower | 6 | 0.6 | 2 | 1 |
| Spear | 8 | 0.25 | 6 | 2 |
| Horned | 4 | 0.3 | 6 | 2 |
| Club | 4 | 0.3 | 6 | 2 |
| Brute | 4 | 0.3 | 6 | 2 |
| Elite | 10 | 0.08 | 40 | 5 |

Thrower lobs javelins into the ranks behind the front (Lob). Elite sweeps up to 6 soldiers a blow.

## General crown upgrades

Value at level n of max m: linear `min + (max-min)*(n-1)/(m-1)`, or geometric `min * (max/min)^((n-1)/(m-1))`.

| Upgrade | Reveal | Max | Shape | First | Last | Cost per level |
|---|---|---|---|---|---|---|
| Unit Slots | 10 | 7 | linear | 1 | 7 | 20, 130, 230, 500, 850, 1300, 5000 |
| Cash Multiplier | 10 | 20 | geometric | 1.25 | 10 | 15, 16, 18, 19, 21, 24, 35, 45, 65, 90, 120, 170, 240, 330, 460, 630, 1700, 5400, 17000, 54000 |
| Spawn Rate | 10 | 20 | linear | 1.05 | 2 | 12, 13, 14, 16, 17, 20, 27, 35, 50, 70, 100, 140, 190, 260, 370, 510, 1400, 4300, 14000, 43000 |
| Offline Duration | 15 | 16 | linear | 0.25 | 4 | 10, 10, 10, 11, 13, 20, 30, 45, 70, 100, 160, 240, 360, 1400, 5800, 23000 |
| Offline Income | 25 | 15 | linear | 1.2 | 4 | 10, 11, 13, 14, 19, 29, 45, 70, 110, 170, 260, 410, 1600, 6300, 25000 |
| Move Speed | 40 | 8 | linear | 1.1 | 2 | 10, 10, 10, 14, 35, 80, 320, 1300 |
| Attack Speed | 65 | 20 | linear | 1.1 | 3 | 10, 11, 12, 13, 14, 16, 23, 30, 45, 60, 85, 110, 160, 220, 300, 420, 1100, 3600, 11000, 36000 |
| Skill Cooldown | 100 | 20 | linear | 0.975 | 0.5 | 10, 11, 12, 13, 14, 16, 23, 30, 45, 60, 85, 110, 160, 220, 300, 420, 1100, 3600, 11000, 36000 |
| Army Health | 160 | 20 | geometric | 1.25 | 10 | 12, 13, 14, 16, 17, 20, 27, 35, 50, 70, 100, 140, 190, 260, 370, 510, 1400, 4300, 14000, 43000 |
| Fortified Base | 260 | 10 | linear | 5 | 50 | 10, 10, 10, 10, 15, 30, 60, 120, 470, 1900 |
| Damage Multiplier | 410 | 20 | geometric | 1.25 | 10 | 15, 16, 18, 19, 21, 24, 35, 45, 65, 90, 120, 170, 240, 330, 460, 630, 1700, 5400, 17000, 54000 |

## Unit crown paths

Steps are bought in order. A step replaces an earlier one of the same kind. `area` is the splash radius in units, except on the Sapper, where it multiplies the splash.

- **Warrior** (unlock 0): area 0.2 (10); damage x 1.6 (11); attack speed x 1.1 (12); health x 1.5 (13); damage x 2.5 (15); attack speed x 1.2 (20); area 0.3 (28); damage x 4 (40); attack speed x 1.3 (60); health x 2 (85); damage x 6.3 (120); attack speed x 1.5 (170); area 0.4 (250); damage x 10 (360); attack speed x 1.7 (750); health x 3 (2700); damage x 16 (9900); attack speed x 2 (36000)
- **Archer** (unlock 10): pierce = 3 (12); damage x 1.6 (13); attack speed x 1.1 (14); shots = 2 (15); damage x 2.5 (17); attack speed x 1.2 (23); pierce = 4 (35); damage x 4 (45); attack speed x 1.3 (65); shots = 3 (95); damage x 6.3 (140); attack speed x 1.5 (200); pierce = 5 (290); damage x 10 (420); attack speed x 1.7 (870); shots = 4 (3100); damage x 16 (11000); attack speed x 2 (41000)
- **Ninja** (unlock 12): shots = 2 (13); damage x 1.6 (14); attack speed x 1.1 (16); pierce = 8 (17); damage x 2.5 (19); attack speed x 1.2 (26); shots = 3 (35); damage x 4 (55); attack speed x 1.3 (75); pierce = 10 (110); damage x 6.3 (160); attack speed x 1.5 (230); shots = 4 (330); damage x 10 (470); attack speed x 1.7 (980); pierce = 14 (3600); damage x 16 (13000); attack speed x 2 (47000)
- **Wizard** (unlock 13): area 0.65 (14); damage x 1.6 (16); attack speed x 1.1 (18); shots = 2 (19); damage x 2.5 (21); attack speed x 1.2 (29); area 0.8 (40); damage x 4 (60); attack speed x 1.3 (85); shots = 3 (120); damage x 6.3 (180); attack speed x 1.5 (250); area 1 (360); damage x 10 (520); attack speed x 1.7 (1100); shots = 4 (4000); damage x 16 (14000); attack speed x 2 (52000)
- **Grenadier** (unlock 14): shots = 2 (16); damage x 1.6 (18); attack speed x 1.1 (19); area 0.7 (21); damage x 2.5 (23); attack speed x 1.2 (30); shots = 3 (45); damage x 4 (65); attack speed x 1.3 (95); area 0.85 (140); damage x 6.3 (190); attack speed x 1.5 (280); shots = 4 (400); damage x 10 (580); attack speed x 1.7 (1200); area 1 (4400); damage x 16 (16000); attack speed x 2 (58000)
- **Flamer** (unlock 16): range x 1.2 (18); damage x 1.6 (19); health x 1.1 (21); cone width = 0.416 (23); damage x 2.5 (26); health x 1.2 (35); range x 1.4 (50); damage x 4 (70); health x 1.3 (100); cone width = 0.512 (150); damage x 6.3 (210); health x 1.5 (310); range x 1.7 (440); damage x 10 (630); health x 1.7 (1300); cone width = 0.64 (4800); damage x 16 (17000); health x 2 (63000)
- **Valkyrie** (unlock 17): area 0.55 (19); damage x 1.6 (21); attack speed x 1.1 (23); health x 1.5 (25); damage x 2.5 (28); attack speed x 1.2 (35); area 0.65 (55); damage x 4 (75); attack speed x 1.3 (110); health x 2 (160); damage x 6.3 (230); attack speed x 1.5 (330); area 0.8 (480); damage x 10 (690); attack speed x 1.7 (1400); health x 3 (5200); damage x 16 (19000); attack speed x 2 (68000)
- **Minigunner** (unlock 18): range x 1.15 (20); damage x 1.6 (23); health x 1.1 (25); shots = 2 (27); damage x 2.5 (30); health x 1.2 (40); range x 1.3 (60); damage x 4 (85); health x 1.3 (120); shots = 3 (170); damage x 6.3 (250); health x 1.5 (360); range x 1.5 (520); damage x 10 (740); health x 1.7 (1500); shots = 4 (5600); damage x 16 (20000); health x 2 (74000)
- **Shocker** (unlock 20): area 0.9 (22); damage x 1.6 (24); attack speed x 1.1 (27); shots = 2 (29); damage x 2.5 (30); attack speed x 1.2 (45); area 1.05 (60); damage x 4 (90); attack speed x 1.3 (130); shots = 3 (190); damage x 6.3 (270); attack speed x 1.5 (380); area 1.25 (550); damage x 10 (800); attack speed x 1.7 (1700); shots = 4 (6000); damage x 16 (22000); attack speed x 2 (79000)
- **Sapper** (unlock 21): area 1.15 (23); damage x 1.6 (26); area 1.3 (28); speed x 1.25 (30); damage x 2.5 (35); knockback x 1.25 (45); area 1.45 (65); damage x 4 (95); area 1.6 (140); speed x 1.5 (200); damage x 6.3 (290); knockback x 1.5 (410); area 1.8 (590); damage x 10 (850); area 2 (1800); speed x 2 (6400); damage x 16 (23000); knockback x 2 (85000)

## Skills

| Skill | Rarity | Cooldown | Power % | Count | Seconds | Radius | Power per level |
|---|---|---|---|---|---|---|---|
| airstrike | Common | 50 | 50 | 7 | 2.2 | 2 | 0.05 |
| arrow_rain | Common | 32 | 17 | 16 | 1 | 1.4 | 0.05 |
| meteor_shower | Common | 42 | 52 | 4 | 1.2 | 2 | 0.05 |
| gale | Uncommon | 35 | 4.5 | 0 | 1.6 | 2 | 0.05 |
| lightning | Uncommon | 40 | 50 | 3 | 0.8 | 2 | 0.05 |
| log | Uncommon | 22 | 600 | 1 | 4 | 2.4 | 0.05 |
| missile_barrage | Rare | 45 | 60 | 12 | 0.12 | 1.9 | 0.05 |
| snowball | Rare | 45 | 30 | 5 | 1.2 | 2 | 0.05 |
| static | Rare | 40 | 50 | 4 | 6 | 1.4 | 0.05 |
| domino | Legendary | 50 | 70 | 6 | 6 | 2 | 0.05 |
| ghost_army | Legendary | 50 | 0 | 0 | 15 | 2 | 0.05 |
| rage | Legendary | 45 | 0 | 0 | 6 | 1.8 | 0.05 |
| dragon | Mythic | 45 | 21 | 0 | 4.5 | 1.4 | 0.05 |
| freeze | Mythic | 55 | 0 | 0 | 5 | 2 | 0.05 |
| reinforcements | Mythic | 63 | 25 | 2 | 1 | 0.7 | 0.05 |

Power is a percentage of Army Damage: the summed damage of one soldier of each unlocked unit.

## Towers (second milestone)

| Tower | Rarity | Power % | Per | Reach |
|---|---|---|---|---|
| archer | Common | 96 | an arrow | 5 |
| ballista | Common | 2160 | a bolt | 5 |
| rock | Common | 2880 | a boulder | 5 |
| cannon | Uncommon | 5320 | a ball | 5 |
| mortar | Uncommon | 8870 | a shell | 5 |
| rockets | Uncommon | 425 | a rocket (16 a salvo) | 5 |
| gatling | Rare | 320 | a bullet | 3.4 |
| trebuchet | Rare | 1080 | a stone (14 a throw) | 5 |
| wrecker | Rare | 11500 | a sweep | 2.6 |
| orb | Legendary | 27400 | a ball | 5 |
| ray | Legendary | 12200 | a second while the beam is on | 3.6 |
| tesla | Legendary | 16200 | a bolt | 5 |
| dragon | Mythic | 96600 | a breath | 4.3 |
| fist | Mythic | 95600 | a blow | 2.75 |
| rift | Mythic | 1.286e+05 | a rift | 5 |

## Summoner odds (%)

One table for skills, heroes and towers.

| Level | Summons to next | Common | Uncommon | Rare | Legendary | Mythic |
|---|---|---|---|---|---|---|
| 1 | 5 | 100 | 0 | 0 | 0 | 0 |
| 2 | 10 | 80 | 20 | 0 | 0 | 0 |
| 3 | 15 | 50 | 50 | 0 | 0 | 0 |
| 4 | 15 | 30 | 60 | 10 | 0 | 0 |
| 5 | 20 | 20 | 45 | 35 | 0 | 0 |
| 6 | 25 | 20 | 30 | 50 | 0 | 0 |
| 7 | 35 | 20 | 20 | 50 | 10 | 0 |
| 8 | 55 | 20 | 20 | 30 | 30 | 0 |
| 9 | 90 | 20 | 20 | 20 | 30 | 10 |
| 10 | 0 | 20 | 20 | 20 | 20 | 20 |

## Daily quests

login 1; playtime 900; orcs_killed 1000; big_orcs_killed 50; cash_earned 20000; cash_spent 10000; unit_upgrades 20; unit_unlock 1; skills_summoned 2; skills_cast 10; levels_cleared 3; chests_opened 1; skill_upgrades 1; prestige 1; gems_spent 100; boost_activated 1. Each pays 5 gems, all of a day pay 25 more. A day has login plus 4 drawn from the rest.
