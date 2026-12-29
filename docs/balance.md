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
- **Breakthrough.** The army pushes up from the start. Once 25 soldiers, and from level 11 on 10 more for each level, have walked out through the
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

Switched off for now by `rules.Flags.taps`; the rest of the game is balanced without them.

A tap hits up to 6 of the nearest orcs within 0.45 units for 40% of Army Damage, at most 8 times a second.
The crown upgrade Heavy Hand (reveal cost 10, 20 levels, geometric x1.25 to x10, Cash Multiplier's costs)
raises it. Kills by tap pay like any other. Taps are a bonus for playing along, never a need: over a
run to level 10, a bot tapping 4 times a second should finish 10% to 25% sooner than one that never
taps, and every level must stay winnable without a tap. Tune the 40% until that holds.

## Blows

How damage lands, for soldiers and orcs alike unless it says otherwise:

- **Overkill spills.** What a single-target blow (a strike, an arrow, a bullet) has left after killing its target goes
  on, whole, to the nearest foe within 0.3 units past touching it, and so on through at most 3 more while it
  keeps killing. So no damage is wasted, and a kill takes damage divided by health, not whole blows. Spins,
  blasts, cones and sweeps already hit many and don't spill.
- **Aggro is what the table says.** An orc turns on any soldier it knows of within its aggro range (3), not only
  on those in its way.
- **Lobs fall behind the front.** Units that lob look for the thickest pack up to a depth behind the nearest foe:
  Wizard 1.2 units, Shocker 1.5, Thrower 1.5, Grenadier 2.0.
- **Rock stops it** (ours, not the reference's). A flat shot ends at the first rock on its way. A blow, blast, shove,
  flame, gust, pull or log reaches only bodies with a clear line from its middle, and what a blow has left over goes on
  only along one. Whoever shoots, throws or burns, orcs too, walks on until he has a clear line to the enemy he goes for,
  and throws only at packs that he sees; a throw that chance would carry into rock falls just short of it. Skills from
  the sky come down anywhere, but on open ground: what is aimed at rock slides to the nearest road within 1 unit, or else
  bursts on the rock and reaches nobody. Freeze, Rage, taps and the soldiers' auras don't ask about rock.
- **Blasts shove by harm.** A blast's shove reaches 1.6 times its damage radius. The dead fly in full. A living orc
  is shoved by the share of its health that the blast is worth, and never on towards the base. Skills and heroes
  always shove in full.
- **Stuns don't chain** (ours). A stun on an orc isn't renewed while it lasts, and only a longer one replaces it. For 1 second after
  it, no other takes hold. Before, a few Shockers held a horde for ever. Being thrown down, blown over and frozen are not stuns
  in this sense.
- **Fire** keeps burning for 1.6 seconds after it last touched an orc, at half the Flamer's damage a second.
- **Frozen and blown over.** The army's own blows, heroes' plain ones included, count double on an orc that is frozen
  (Freeze, Snowball) or that the Gale blew over, which lasts 1 second after the wind. Skills, towers, heroes'
  abilities and burning don't. An orc that is only stunned, as by a Shocker, takes no more than usual.
- A shooter turns to within 14 degrees of its target before it shoots; a striker to within 65.
- An orc that throws drifts on at 0.4 of its speed and looks at its target meanwhile, so it also throws to the side.
- A Flamer's range counts from his own middle to the edge of the orc. He walks up until that is reached.

## Prestige

- From level 10. Crowns = `max(30, floor(10 * (run gold / 69.034)^0.15))` times the crown bonus.
- **Crown bonus** (ours) = `2 + 1.5 * ((zone - 1) + highest level of the run / 20)`: x3.5 at level 20 of zone 1, x5 in zone 2,
  x12.5 in zone 7. It takes the place of the reference's x2 and x3 for good, which multiplied to x12 from zone 3 on and left
  every later zone without a fight.
- Resets cash, army and level. Keeps crowns, upgrades, gems, skills, quests and zones. Travelling to
  another open zone is a prestige too, and pays the same (nothing below level 10).
- General upgrades appear one at a time, at the reveal cost in the table; Unit Slots, Cash Multiplier
  and Spawn Rate are there from the start.

## Offline

Away for 3 minutes or more, up to 4 hours plus Offline Duration: 10% of the recent gold rate, times
Offline Income. Time away is real time: summer time, a journey, or a clock set back and right again pay nothing.
Quests and chests renew at the player's own midnight, and no day comes twice.

## No money, no ads

There is no store and there are no ads. What they sold is here for playing:

Our player is therefore like one who bought everything there, and progresses as fast as that one would. That is
intended. Never weaken a free perk, or strengthen the orcs, to bring the pace back to that of a player who
paid nothing. Compare with the reference like for like: its unpaid pace against ours without the perks.

| Sold there | Here |
|---|---|
| x2 units for 5 minutes, by ad | the Boost button, free, up to 25 minutes stacked |
| x2 crowns on a prestige, by ad | always on, as the start of the crown bonus |
| x2 offline cash, by ad | always on |
| permanent x2 crowns, x3 crowns | the crown bonus, which grows with every level and zone |
| permanent x2 cash | a Blessing: earned by clearing level 20 of zone 3 |
| gems | stars, quests, zone milestones (see Medals and tokens) and the chest |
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

Power is a percentage of Support Damage, as it is for heroes and towers. Army Damage is the summed damage of one soldier
of each unlocked unit. Support Damage (ours) is the same sum with each unit's part times `sqrt(1 + 0.05(N-1))` at unit
level N: the square root of what its levels do to the bodies it sends. Without it all three fall behind, as an army
grows in numbers as well as in strength. Taps go by Army Damage.

## Heroes

Up to three fight beside the army, in slots that cost 0, 300 and 900 gems. The tab opens at level 10, and the
first summon is free. They come out of the base before the first soldiers of each battle. One that falls is
gone until the next battle. Kept through a prestige.

- Let `x = 3 * rarity + stars / 5 + 3 * (level - 1) / 49`, with rarity 0 to 4.
- Damage = Support Damage * 7.2 * role damage * 1.271^x. Health = Army Health (summed the same way) * 7.2 * role
  health * 1.271^x. Checks: front, common, 1 star: 529% damage at level 1, 537% at 2, 561% at 5; ranged,
  common: 1152%, with 1 star 1208%.
- Every hero owned, fielded or not, multiplies the damage and health of all soldiers by
  `(1 + 0.2166 * 1.2^x)^0.8`; all are multiplied together. Checks: common x1.17, uncommon x1.29.
- Copies for stars 1 to 5: 1, 2, 3, 4, 5. Level cap by stars, from 0: 10, 18, 26, 34, 42, 50. Level N to N+1 costs
  `round(10 * 1.12^(N-1))` medals.
- The ability has three forms: the first at once, the second with star 3, the third with star 5. Star 2: front
  health x1.25, ranged attack speed x1.25, area ability size x1.2. Star 4: front and area cooldown x0.75, ranged
  damage x1.25. Ability power is in multiples of the hero's damage.
- Abilities start only at orcs that the hero can see, and what he sends stops at rock. Merrin's hawk flies over it, and
  so do its darts.
- An aura multiplies the damage and health of soldiers in it by 2.4, 4.2 or 6.3 by form.
- Summons cost 100 gems, ten for 900, on their own summoner, with the one table of odds.

| Role | Damage | Health | Attack | Interval | Aggro | Splash | Knock | Pierce | Speed |
|---|---|---|---|---|---|---|---|---|---|
| Front | 0.7 | 1.6 | Melee | 0.9 | 2.2 | 0.35 | 1.2 | 1 | 1.55 |
| Ranged | 1.6 | 0.6 | Shot | 1.1 | 4.4 | 0 | 0.8 | 2 | 1.5 |
| Area | 1 | 1 | Lob | 1.4 | 4 | 0.5 | 3 | 1 | 1.5 |

All have radius 0.26, mass 6.4 and reach 0.1.

| Hero | Title | Role | Rarity | Cooldown | Power | Radius | Range | Seconds | Knock | Stun | Aura |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Tamsin | Shieldbearer | Front | Common | 6 | 2.5 | 1.05 | 3 | 5 | 6 | 1.6 |  |
| Wick | Siege Bow | Ranged | Common | 6 | 3 | 0 | 5 | 5 | 4.5 | 1.5 |  |
| Dunmore | Keg Roller | Area | Common | 7 | 2.6 | 1.1 | 4.2 | 5 | 6 | 1.5 |  |
| Isolde | Whirling Blade | Front | Uncommon | 7 | 1 | 0.75 | 3 | 5 | 4 | 1.4 |  |
| Merrin | Hawk Keeper | Ranged | Uncommon | 10 | 1 | 0 | 4.5 | 7 | 2 | 1.5 | yes |
| Pell | Net Caster | Area | Uncommon | 8 | 1.2 | 0.95 | 4 | 5 | 2 | 3 |  |
| Anselm | Hammer Monk | Front | Rare | 8 | 2.2 | 1 | 2.5 | 7 | 5 | 1.5 | yes |
| Fuse | Powder Archer | Ranged | Rare | 7 | 2.5 | 0.9 | 4.8 | 5 | 5.5 | 1.5 |  |
| Cinder | Fire Whip | Area | Rare | 7 | 1.8 | 2.2 | 3 | 5 | 2.5 | 1.5 |  |
| Ragna | Axe Thrower | Front | Legendary | 7 | 1 | 0.6 | 3.6 | 5 | 2.5 | 1.5 |  |
| Linnet | Forest Scout | Ranged | Legendary | 6.5 | 2.2 | 0 | 5.5 | 5 | 3 | 1.5 |  |
| Umbo | Drum Shaman | Area | Legendary | 10 | 1.2 | 1.6 | 4 | 8 | 4 | 1.5 | yes |
| Cairn | Walking Stone | Front | Mythic | 9 | 3 | 1.3 | 3.8 | 5 | 7.5 | 1.5 |  |
| Asha | Snake Charmer | Ranged | Mythic | 8 | 1 | 0 | 5.5 | 5 | 4 | 1.5 |  |
| Nerys | Tide Caller | Area | Mythic | 9 | 1 | 1.1 | 4.5 | 5 | 7 | 1.5 |  |

- **Tamsin**: Bashes the orcs in front and throws them back; bashed orcs are stunned; charges through the horde, stunning all in the way.
- **Wick**: A heavy bolt that goes through orcs and throws them back; goes through every orc in its line; three bolts at the thickest lines.
- **Dunmore**: Rolls a keg that explodes in the horde; the blast sets orcs on fire; 3 kegs, each further than the last.
- **Isolde**: Spins, hitting all around; walks forward while spinning; spins longer, and the last turn stuns.
- **Merrin**: A hawk circles and strengthens the soldiers below it; a wider circle, and it drops darts; it stays while the hero lives.
- **Pell**: A net that holds orcs in place; holds more orcs; 3 nets in a fan.
- **Anselm**: Slams down and leaves a ring that strengthens soldiers in it; a stronger, wider ring; the ring follows the hero for good.
- **Fuse**: An arrow that explodes in a pack; goes through 3 orcs and explodes at each; a whole line of explosions.
- **Cinder**: Whips the front rows with fire; whips there and back; grabs a group and slams it down.
- **Ragna**: Throws an axe that spins on the spot in the horde; the axe comes back, cutting on the way; throws two, one to each side.
- **Linnet**: 3 piercing arrows in a fan; 5 arrows; a second fan right after.
- **Umbo**: Plants a drum that strengthens soldiers near it; stronger beats, further; it stays while the hero lives.
- **Cairn**: Leaps into the horde and shakes the ground; the landing stuns; leaps again onto the next pack.
- **Asha**: A snake of light bites every orc on its path; at the end it strikes those nearby; three snakes.
- **Nerys**: A wave-arm slams down from a wall; two, from different sides; three, slamming twice each.

## Towers

Up to three stand on rock beside the road, at the map's three tower spots, in slots that cost 0, 300 and 900
gems. They open after level 20 of zone 1. Orcs can't hurt them. They stand high: their arrows, bolts, balls, bullets,
beams and breath, the Swinging Ball, the Storm Orb on its way and the Storm Coil's first bolt cross rock. What bursts
or opens on the ground comes down on the road, and rock shields those behind it; lightning doesn't jump through rock.

- Damage of a hit = Support Damage * power% * (1 + 0.0542 * stars). Towers have stars, with a hero's copies, but no
  levels.
- Every tower owned, standing or not, multiplies the damage and health of all soldiers by
  `1 + 0.17 * 1.68^rarity + 0.038 * stars`. Checks: common x1.17, uncommon x1.2856.
- Summons cost 100 tower tokens, ten for 900, on their own summoner. The first is free.

| Tower | Rarity | Power % | Per | Reach | Does |
|---|---|---|---|---|---|
| Archers | Common | 96 | an arrow | 5 | 3 archers shoot the nearest orcs, a volley every cycle |
| Ballista | Common | 2160 | a bolt | 5 | a bolt at the biggest orc, hitting all along its line |
| Rock Sling | Common | 2880 | a boulder | 5 | a boulder on the thickest pack |
| Cannon | Uncommon | 5320 | a ball | 5 | a ball down the line with the most orcs |
| Mortar | Uncommon | 8870 | a shell | 5 | a shell high onto the thickest pack |
| Rocket Rack | Uncommon | 425 | a rocket (16 a salvo) | 5 | 16 rockets at the thickest pack |
| Gatling | Rare | 320 | a bullet | 3.4 | bursts that sweep the thickest pack nearby |
| Swinging Ball | Rare | 11500 | a sweep | 2.6 | an iron ball swept across the road beside it |
| Trebuchet | Rare | 1080 | a stone (14 a throw) | 5 | 14 stones on the thickest pack |
| Storm Coil | Legendary | 16200 | a bolt | 5 | lightning that jumps from orc to orc and stuns |
| Storm Orb | Legendary | 27400 | a ball | 5 | a slow ball of lightning down the fullest line, bursting at the end |
| Burning Glass | Legendary | 12200 | a second while the beam is on | 3.6 | a beam that burns the thickest pack nearby |
| Dragon Perch | Mythic | 96600 | a breath | 4.3 | fire down the fullest line |
| The Rift | Mythic | 1.286e+05 | a rift | 5 | a hole that drags orcs in and swallows them |
| Stone Fist | Mythic | 95600 | a blow | 2.75 | a slam on the thickest pack nearby, throwing orcs about |

Timing in seconds and sizes in units:

- **Archers**: cycle 0.4, arrow speed 13, scatter 0.1, damage spread 0.22.
- **Ballista**: every 3, start since 1.6, turn rate 2.6, wind seconds 1.6, load seconds 0.3, bolt speed 16, bolt range 9, bolt width 0.12, push 1.
- **Rock Sling**: every 4, start since 2.4, turn rate 1.3, throw seconds 0.16, thud seconds 0.75, wind seconds 2, load seconds 0.4, flight seconds 0.6, flight per unit 0.13, blast radius 1, push 2.6, lift 2.6, shove 1.8, stagger 0.4.
- **Cannon**: every 3.6, fuse 0.5, start since 1.4, lane half width 0.36, lane run 8.5, turn rate 1.8, ball speed 15, ball range 10, ball width 0.24, ball radius 0.11, push 1.45.
- **Mortar**: every 6, load at 4.3, fuse at 5.35, start since 3.2, turn rate 1.1, flight seconds 1.7, flight per unit 0.1, arc 3, shell radius 0.085, blast radius 1.5.
- **Rocket Rack**: every 4.6, start since 2.6, gap 0.045, patch radius 0.95, reload at 2.4, turn rate 1.6, patch lead 0.85, fly min 0.72, fly max 1, bend 0.55, arc min 0.5, arc max 0.9, scatter 0.06, burst radius 0.12.
- **Gatling**: burst 3.6, cool 1.7, start since 1.2, spin up 2.2, shots min 5, shots max 18, bullet speed 22, scatter 0.08, sweeps 0.9, knock 1.8, stagger 0.14, fling 2.6, turn rate 8, line drift 0.4, line back 0.2.
- **Swinging Ball**: slew 1.3, sweep seconds 1.4, wait seconds 2.4, start since 1.2, ball radius 0.3, pull 16, damp 1.3, strike speed 1, throw along 0.85, throw out 1.4, lift 1.6, lift per speed 0.25, shove along 0.3, shove out 1.3, stagger 0.3.
- **Trebuchet**: every 5, start since 3.4, turn rate 0.9, throw seconds 0.34, settle seconds 0.9, haul seconds 2.4, load seconds 0.7, stones 14, flight seconds 1.15, flight per unit 0.08, patch radius 0.85, patch stretch 2.2, spill radius 0.8, stone scatter 0.05, stone radius 0.12, push 1.3, lift 1.3, shove 0.9, stagger 0.25.
- **Storm Coil**: every 2.6, charge 0.8, start since 1, jump 0.95, hop 0.03, max jumps 30, stun 0.9.
- **Storm Orb**: every 4.4, charge 1, start since 1.8, aim lead 0.3, lane half width 0.5, lane run 8, turn rate 1.6, ball speed 3, strike reach 0.55, strike gap 0.045, ball radius 0.2, ball range 9, stun 0.8, burst radius 0.9, burst push 2.4, burst lift 2, burst shove 1.6, burst stagger 0.5.
- **Burning Glass**: on 2.8, off 2.2, warm 0.5, start since 0.9, point fast 3.4, point slow 0.5, burn near 0.2, row step 0.34, row drift 0.25, start back 0.25, turn rate 5.
- **Dragon Perch**: rest 5.4, rear 0.75, breath 1.4, settle 0.6, fire fan 0.17, lane half 0.55, turn rate 1.7, body turn rate 0.8, toss push 1.6, toss lift 0.7.
- **The Rift**: rest 6.4, cast 0.8, open 2.4, close 0.45, pull radius 2.1, swallow radius 0.36, hole radius 0.34, lead 1, pull min 3, pull gain 10, pull swirl 0.55, shut radius 1.3, shut shove 2.4, shut stagger 0.4.
- **Stone Fist**: rest 4.8, raise 0.9, slam 0.12, hold 0.55, draw back 1.1, blast radius 1.35, push 3.4, lift 3, shove 2.2, stagger 0.5.

## Medals and tokens

Zone milestones, the first time each is reached. They hold what the reference splits into a free and a paid track:

| Level of the zone | Zone 1 | Zone 2 | Zone 3 and on |
|---|---|---|---|
| 5 | 125 gems | 125 gems | 125 gems |
| 10 | 125 medals | 125 medals | 125 medals |
| 15 | 125 gems | 150 tokens | 150 tokens |
| 20 | 350 gems | 350 gems | 350 gems |

The reference also pays medals and tokens in its timed events, which we don't have. In their place the
chest and Daily Champion may pay some: enough that a player who comes back daily can summon a tower or raise
a hero most days. The bots set the amounts.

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
