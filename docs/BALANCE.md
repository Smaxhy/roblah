# Balance: one damage model

Every number a fight is made of comes from three files:

| File | What it holds |
|---|---|
| `src/shared/Hunter/Scaling.luau` | The maths and every knob: the groups and their soft caps, armour, Health, the ceiling, the monsters' curves, bosses, how strong each difficulty makes them. Plain numbers, no Roblox: the server uses it, a tooltip may too. |
| `src/shared/Hunter/Attributes.luau` | What each stat does, the weapon letters, what gear asks for, load, build points, the eighteen builds. |
| `src/server/HunterLive/Power.luau` | Gathers what one Hunter has (life, gear, points, skills, upgrade) and asks the other two. The only place the server reads a Hunter's strength from. |

`lune run tests/scaling_check` proves the targets below; `lune run tests/scaling_check table` prints these tables.

## The idea in five lines

```
unit   = BASE[rank] x (1+STAT) x (1+GEAR) x (1+TRAINING) x (1+RISE) x (1+MOMENT)
blow   = unit x 1 / 1.1 / 1.3 / 1.8 along a chain; a heavy one 1.7 to 4.6, by how long it takes (Scaling.HEAVY)
move   = unit x the move's own multiplier (Hunter/Abilities: slot and tier)
landed = soft ceiling of (that x (1+TARGET) x crit)
taken  = blow x 1/(1 + armour points) x guard
```

Inside a group everything **adds**. Past a group's knee each further point is worth less. The six groups meet once. Before, about fourteen things multiplied each other and nothing was capped.

| Group | What adds up in it | Knee | The most past it |
|---|---|---|---|
| STAT | the weapon's letters x life, worn and build points | measured from the usual Hunter of the class and rank: see "What a stat is worth" | about 1.7 times the usual |
| GEAR | the weapon (its power x what is done to it: level, Keen, Infusion, stat steps, its needs met), scroll | 1.0 | grows as a power (0.75) of itself; bounded by what a rank can channel |
| TRAINING | class skills, stars, title, archetype, named build | 0.7 | +0.3 |
| RISE | the class upgrade, a move's mastery | 1.4 | +0.6 |
| MOMENT | auras, the upgraded form, rage, a full MP bar | 0.4 | +0.4 |
| TARGET | marked, broken, combos, backstab, finisher, Executioner, Bane, Gatebreaker | 0.5 | +0.7 |

One blow also has a **ceiling** by rank (`Scaling.CEILING`): it bends from there and can never reach twice it. How much of the ceiling a blow has goes by its kind (`Scaling.WEIGHT`): a plain one 0.4, Q and E 0.5, R and T 0.65, an ultimate 1.7. **A move's hits together have that ceiling once**, however many there are: each has as much of it as it is of the move (`Scaling.hitWeight`), so one great throw or fall lands whole and 25 bites have a 25th each. (Until Dec 26 a field or a construct was cut twice, and its great ones landed a sixth to a third of what they were worth.)

**No single hit of an A-rank passes 100,000.** An A-rank's ultimate has 1.1 of the ceiling, and whatever is stacked (SSS+, a form lent, buffs, a broken boss) it stops at 99,000 (`Scaling.RANKED_MOST`). One whole cast, every hit of it on one foe added, has the same lid while that A-rank never rose (`Scaling.whole`; with SS+ it goes past it). The lights a Healer's heals throw past full Health (Overflow) count into the cast that healed: each takes a fifth of what is left at most (and what the move itself still has to land is not left), and past the lid they fly and say no number (Pulse of Light came to 268,000 on one foe before; with usual gear no cast of theirs comes to half the lid). Above that only the lights have a lid: a cast with them stops at 320,000 for an A-rank who rose and at 510,000 for an S-rank (`Scaling.LIGHT_MOST`); a Monarch's (SSS+) have none. Lights of any other heal, a passive's or a weapon's, stand by themselves. `scaling_check` casts every move an A-rank can put on the bar, on the live server, with all of that on, and fails if one goes over. Without those two numbers the hardest was 181,000.

**Ultimates** (`Abilities.ULT`) hit 1.7 times as hard as before, over up to twice the floor.

## What a stat is worth

A stat is measured from the **usual Hunter** of a class and rank (`Scaling.USUAL`: Strength 77 for an E-rank Fighter, 411 at S; the Build page says it beside your own). At those stats every number is what it always was, so monsters stay set to them. Each point more or less **multiplies**:

| Your stat | Ten more points are worth |
|---|---|
| up to 120 | 8% |
| 120 to 200 | 6% |
| 200 to 600 | 4% |
| past about one and a half times the usual | less and less |

| Stat | What it is for | What else it does |
|---|---|---|
| Strength | how hard a blow lands, by the weapon's letter | heavies stun longer, blows throw further |
| Agility | blows follow sooner, more crits, and its letter's blows | you run faster, dodges come back sooner |
| Intelligence | how hard moves land | moves reach wider, hits bring more MP |
| Vitality | Health | less taken, on your feet again sooner |
| MP | how deep the bar is and how fast it fills | healing does more |
| Luck | what a crit adds | crystals sell for more |
| Charisma | the life outside | the Hunters beside you hit harder |

At 50, 100, 200 and 350 each gives a small named bonus for good (`Attributes.MARKS`: Firm Grip, Wide Cast, Big Heart...).

`tests/stat_feel_check` spends ten points on the live server at every rank and reads the change:

| | E | D | C | B | A | S |
|---|---|---|---|---|---|---|
| Strength: a blow | 7% | 13% | 6% | 12% | 4% | 4% |
| Agility: damage a second | 9% | 18% | 7% | 10% | 5% | 5% |
| Intelligence: a move | 8% | 14% | 6% | 6% | 5% | 5% |
| Vitality: Health | 8% | 9% | 9% | 7% | 5% | 5% |
| MP: the bar | 8% | 11% | 6% | 6% | 4% | 4% |
| Luck: what a crit adds | 6% | 6% | 6% | 6% | 6% | 5% |

Over a tenth, those ten also reached the weapon's next step or met what it asks for. From let lie to trained, with the same gear: Strength x1.75 at E to x5.6 at S, Agility x2.0 to x8.8, Intelligence x1.8 to x5.2, Vitality x1.6 to x2.0, MP x1.7 to x3.5, Luck x1.1 to x1.6.

**You see it.** The Build page says of every stat what ten more would do in these hands ("hit 812 -> 868"), and what the last points did. A year, a training, a job or a thing put on ends with one line: "In your hands: Hit 812 -> 868, Health 4,100 -> 4,180." (`Power.hands`, `Power.handsLine`; the server's own numbers).

## Targets, and where they stand

| | Wanted | Now |
|---|---|---|
| The biggest hit of a perfect A-rank build | under 100,000 | 99,000, whatever is stacked; 95,000 in an ordinary fight |
| A perfect S-rank Monarch | well past it | 400,000 |
| Trash at an even rank | 3 to 6 blows, a tenth less since 2 January 2027 | 2.6 to 4.7 (a Healer 5.3) |
| An elite | 9 to 20 blows | 9.1 to 17.1 |
| A boss of your rank, alone, a normal player: Easy | 30 to 50 seconds, won 95% | 28 to 49 seconds, won 100% |
| Medium | 40 to 70 seconds, 85% | 41 to 65 seconds, 100% |
| Hard | 55 to 90 seconds, 70% or more | 57 to 85 seconds, 99 to 100% |
| Extreme | ordinary play a third at most, very good hands two thirds | 25 to 41%, 57 to 74%, in about two minutes |
| A perfect build, Medium | felt | 13 to 22 seconds |
| One rank over, alone, on Hard, in good hands | a struggle | won 52% (all classes, `tests/scaling_check`) |
| Two ranks over | lost | won 0% |
| A rank over the Gate, alone | won | 100%, in 48 seconds at the longest |
| Two typical Hunters, one rank over, on Hard | won | 95% |
| Three together on Extreme, one a Healer | a real chance | won 70% |
| A new Hunter's first three Gates | almost always | the worst class and Gate 98% |
| Heavy blows woven in | worth it with every weapon | +13% (axes) to +19% (odachi) damage a second |
| A boss out in the world, five Hunters of its rank | 5 to 8 minutes, a quarter less below Extreme | 5.0 to 5.3 minutes |
| The same boss, alone | nearly impossible | won 0% |
| A class trial, an earned build in skilled hands | about half | 37 to 61%, in 4 to 5.7 minutes |
| An island: twelve prepared, eight, seven or fewer | super hard | won 44%, 27%, 0% |
| An island: twelve typical S-ranks | almost never | won 0% |
| Old Bellows on a quiet day: one S-rank with a forged weapon, a Monarch, four such A-ranks | hardest of them all | won 20 of 24 in 3.8 minutes, 8 of 8 in 2.2, 8 of 8 in 3.0 |
| The Last Drover at the Edge of the Hollow Steppe: the same three | as hard | won 5 of 8 in 5.5 minutes, 8 of 8 in 4.0, 8 of 8 in 5.3 |

**The first three ranks, at the levels people have there now** (E 6, D 15, C 35; `tests/scaling_check early`, about three minutes, 30 December). A normal player, alone, the middle of the six classes; in brackets the quickest and the slowest class:

| | Easy | Medium | Hard |
|---|---|---|---|
| E | 58 s (40 to 76), won 100% | 97 s (77 to 122), 100% | 117 s (90 to 146), 90% |
| D | 59 s (47 to 71), 100% | 86 s (69 to 102), 100% | 107 s (86 to 125), 83% |
| C | 69 s (48 to 85), 100% | 93 s (68 to 110), 100% | 120 s (90 to 143), 84% |

The slowest are the Tanker at E and D and the Mage at C. The hardest on Hard: a Healer at D (won 55%), a Healer at C (65%), a Fighter at D and a Mage at C (68%).

## A Gate is as strong as it is

Nothing in a Gate, in the streets or in an arc gets Health or damage because the Hunter in front of it has better gear, better stats or a higher level. What a monster has comes from four things, read as its room opens, and then it stays:

1. the Gate's **rank** (`RAID_HP`, `RAID_DMG`, `BOSS.hp`, `BOSS.dmg`)
2. the **kind** of Gate (High-Danger, double, Red, a Gate above S, a class trial)
3. the **difficulty** of the hardest player inside (`Spec.luau` `difficulties.<id>.foe`, `Scaling.EASE`)
4. how many **real players** opened the room: each one after the first adds 50% to a boss's Health and 40% to everybody else's (`BOSS.party`, `PARTY`). They all hit 10% harder for each other player, up to 30% (`TOGETHER`). The Gate card says both.

Nobody's coming, falling or leaving changes what stands in a room already. Somebody on a harder difficulty who comes in while the boss is up joins the Gate as it is, with its loot.

**With friends, once an evening:** the third Gate you win with a friend beside you pays its crystals one more time (`ClearGrade.TOGETHER`: 3 Gates, no more than 3 hours apart, again after 16 hours). The bonuses for the grade, the streak and the first Gate of a rank are not in that sum. A Hunter who is carried gets it by their own share.

A class trial and a Gate above S are written once and are the same for everyone (`Scaling.setFor`). `lune run tests/scale_fixed_check` walks a badly dressed Hunter and a perfect build 54 times as strong into the same Gate, on the live server.

**A class trial** is won about every other time by an earned build (three quarters of everything: a good S weapon forged halfway, a full kit) in skilled hands, at the difficulty it opens on: the S+ trial on Medium, the two after it on Hard. The S+ trial on Hard is harder again. A usual Hunter's build almost never gets through, and somebody who only mashes never. `tests/class_trial_odds` plays them; its `fit` finds a trial's Health and blows.

**A companion** at a player's side goes by that player's own blow, not by its rank (`Scaling.beside`): 20 to 35% of what they do beside a typical Fighter, one a rank over or with a class upgrade of its own included (`tests/ally_share_check`).

## Difficulty

A boss on Easy, Medium and Hard is set for a **normal player**, alone: middling gear, 60% of blows land, half of the marks are dodged. Before, most of that player's fights at their own rank were lost, and on Hard all of them.

| | Easy | Medium | Hard | Extreme |
|---|---|---|---|---|
| The most of a full bar one blow takes | 35% | 45% | 60% | 28% (E) to 58% (S) |
| Open and standing still after a big move | 3.5 s | 3 s | 3 s | 2 s, still swinging |
| Longer warning | +20% | +10% | +5% | - |
| Its own arm while a mark falls | down | down | down | swings |
| Phases, E to S | 2 to 3 | 4 | 4 | 3 to 6 |

**2 January 2027, shorter and softer** (the owner: "bosses take SUPER long", "a little too strong"). About 30% less Health on Easy, Medium and Hard, 24% on Extreme; fewer changes; from 25, 35, 45 or 90 seconds on it tires (`Scaling.TIRE`), for everybody alike. Every boss takes 13% less off you (`BOSS_BITE`), the last ones 7%. To keep the two hardest what they are, Hard's marks come a fifth sooner and Extreme's killing string every 19 seconds (it was 28): more to dodge, nothing heavier. Marked blows an ordinary Hunter of the rank stands up after with no potion, in its first phase and raging, E to S: Easy 18 to 28 and 9 to 15, Medium 12 to 20 and 6 to 9, Hard 12 to 14 and 6 to 7 (about a quarter more than before); the most one takes of a full bar 11%, 18%, 22%, and on Extreme a killing string 57% (65%).

**A change of phase** is a moment on Easy, Medium and Hard (`Scaling.PHASE`): no blow takes a Gate's own boss past the next one. While its scene runs, and 0.6 seconds after it, nothing reaches it at all, and it shows: a pale light round its body, its bar dimmed. Then it stands open for 3 seconds. So a very strong build still sees every phase and is paid for the wait, and nothing is taken from its weapon for it.

From a full bar nobody falls in under four seconds, except on Extreme. **Extreme** has fixed numbers of its own: 2.7 times Medium's base Health and 1.6 times its blows, before what `BossCunning` adds. It is meant for good hands or great gear.

The table is `tests/scaling_check normal` with three sets of stats and the same gear: stats let lie (half of a usual life's), usual, and trained (1.8 times). Seconds a win takes, and wins in a hundred:

| Easy | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | 211 s, 52 | **73 s, 100** | 179 s, 74 | **65 s, 100** | 160 s, 82 | **41 s, 100** |
| D | 162 s, 33 | **77 s, 100** | 132 s, 55 | **61 s, 100** | 117 s, 57 | **37 s, 100** |
| C | 151 s, 34 | **93 s, 100** | 118 s, 50 | **62 s, 100** | 109 s, 55 | **36 s, 100** |
| B | 181 s, 22 | **102 s, 100** | 167 s, 56 | **61 s, 100** | 156 s, 58 | **37 s, 100** |
| A | 233 s, 5 | **150 s, 100** | 168 s, 50 | **62 s, 100** | 153 s, 53 | **33 s, 100** |
| S | 208 s, 17 | **201 s, 90** | 122 s, 72 | **63 s, 100** | 119 s, 71 | **35 s, 100** |

| Medium | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | 247 s, 1 | **120 s, 99** | 196 s, 13 | **108 s, 100** | 172 s, 18 | **70 s, 100** |
| D | 175 s, 1 | **107 s, 86** | 147 s, 7 | **88 s, 98** | 142 s, 5 | **55 s, 100** |
| C | 177 s, 5 | **128 s, 68** | 142 s, 14 | **88 s, 98** | 132 s, 14 | **55 s, 100** |
| B | 207 s, 12 | **141 s, 86** | 185 s, 15 | **87 s, 100** | 192 s, 11 | **55 s, 100** |
| A | lost every time | **206 s, 27** | 218 s, 1 | **90 s, 99** | 189 s, 6 | **50 s, 100** |
| S | lost every time | **243 s, 9** | 145 s, 22 | **86 s, 100** | 153 s, 16 | **51 s, 100** |

| Hard | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | lost every time | **149 s, 74** | lost every time | **134 s, 87** | lost every time | **86 s, 100** |
| D | lost every time | **130 s, 48** | lost every time | **111 s, 72** | lost every time | **69 s, 100** |
| C | lost every time | **159 s, 24** | lost every time | **112 s, 84** | lost every time | **69 s, 100** |
| B | lost every time | **171 s, 24** | lost every time | **111 s, 90** | lost every time | **69 s, 100** |
| A | lost every time | **235 s, 2** | lost every time | **113 s, 86** | lost every time | **64 s, 100** |
| S | lost every time | **lost every time** | lost every time | **114 s, 82** | lost every time | **66 s, 100** |

Half of a usual life's stats is a third to a half of the usual blow at A and S, so those two rows are long and mostly lost from Medium up. The Gate card says it beforehand ("Strength 45, most here have 411"); a rank lower, or Easy, is where that Hunter is at home.

**Extreme**, usual stats and gear unless it says otherwise:

| Boss of your rank | Won |
|---|---|
| Ordinary play | 3 to 8% |
| Reading nearly every mark | 46 to 61% |
| The same with the best gear | 96 to 100% |
| A rank over the Gate, ordinary play | 72 to 97% |
| Two, one a Healer, ordinary play | 10 (E) to 71% (S) |
| Three, one a Healer, ordinary play | 57% |

A group plays on the hardest difficulty of anyone inside (`Dungeon.luau` `G.harden`), with that difficulty's loot; it never goes down again in that Gate.

## The weapon

```
own  = power/15 x (1 + level + enchant + 0.2 x stat steps + 0.1 if all it asks is met) x (1 - lost)
GEAR = own + scroll + worn, straight to 1, then as x^0.75
```

- **Power** is the grade, the stars and the shine. **Level** adds 3% a level (57% at 20). **Keen** 6% a level, an **Infusion** 3%.
- **Stat steps**: the weapon's first stat passing 100, 200, 350 and 500 (`Attributes.STEPS`). The point that reaches one adds 5% or more to all damage at once.
- **The number on its page** (`Scaling.rating`): 20 for a plain E sword, 140 for a plain S, about 1,050 for the best there can be. The Forge and the Build page also say what a blow and a move do in *your* hands, and what the next step is.
- **Passives** (`Hunter/WeaponTraits`, carried out by `HunterLive/Traits`): each of the 177 A and S weapons has one of 34, and no family has the same one twice. They change when you press, where you stand and what you do next. Asleep until everything the weapon asks is met; rank II at a stat of 350, rank III at 500.

The same weapon at its first and its last level (Fighter; weak: last rank's plain weapon and half the training; perfect: five stars, shiny, every enchant at V, trained to the end, SSS+ at S). `tests/weapon_growth_check table`:

| Rank | Build | Before: a blow, weapon level 1 | level 20 | Now: level 1 | level 20 | Now, a move at 20 |
|---|---|---|---|---|---|---|
| E | weak | 14 | 16 (+14%) | 13 | 15 (+15%) | 14 |
| E | typical | 15 | 18 (+20%) | 15 | 17 (+13%) | 16 |
| E | perfect | 67 | 67 (+0%) | 74 | 84 (+14%) | 71 |
| D | weak | 30 | 35 (+17%) | 30 | 34 (+13%) | 30 |
| D | typical | 36 | 41 (+14%) | 41 | 46 (+12%) | 42 |
| D | perfect | 167 | 167 (+0%) | 196 | 226 (+15%) | 187 |
| C | weak | 78 | 89 (+14%) | 74 | 84 (+14%) | 75 |
| C | typical | 101 | 114 (+13%) | 99 | 112 (+13%) | 101 |
| C | perfect | 384 | 384 (+0%) | 594 | 686 (+15%) | 638 |
| B | weak | 211 | 240 (+14%) | 185 | 209 (+13%) | 163 |
| B | typical | 296 | 326 (+10%) | 324 | 381 (+18%) | 296 |
| B | perfect | 830 | 830 (+0%) | 1,543 | 1,766 (+14%) | 1,601 |
| A | weak | 574 | 643 (+12%) | 530 | 613 (+16%) | 456 |
| A | typical | 851 | 902 (+6%) | 931 | 1,107 (+19%) | 841 |
| A | perfect | 1,686 | 1,691 (+0%) | 3,998 | 4,622 (+16%) | 3,707 |
| S | weak | 1,608 | 1,774 (+10%) | 1,320 | 1,561 (+18%) | 1,128 |
| S | typical | 2,261 | 2,334 (+3%) | 2,854 | 3,378 (+18%) | 2,516 |
| S | perfect | 8,546 | 8,581 (+0%) | 23,816 | 27,632 (+16%) | 22,307 |

Before, a weapon counted up to a cap a perfect one had long passed, so levels did nothing for the builds that cared most.

## Bosses out in the world

A world boss, the lord of an island, an invasion's generals and the voice behind them, and the Hunt's quarry share one rule (`Scaling.OPEN`, `WorkKit.fit`). Their Health is a time: about six and a half minutes for five typical Hunters of the boss's rank, four for ten or more. It counts who starts the fight: everyone standing there when it comes and everyone who strikes it in its first 40 seconds (an NPC squad is half a Hunter; a Hunter under the boss's rank counts for what the rank is worth). Then it is fixed. It is never set for fewer than four, or two for one of an invasion's three generals. **A quarter less** of the Health and of the blows (`EASE_CROWD`), raid bosses in Gates too, unless somebody who plays on Extreme started it. Time limits: 13 minutes for a world boss and the last fight of the invasion, 20 for the Hunt, 25 for an invasion, 50 for an island.

**An island** is written for a prepared crew (forged S weapons, a class upgrade: about three times a typical S-rank). Twelve like that take it about two times in five (three in ten with somebody on Extreme there), eight one in four, seven or fewer never; twelve typical S-ranks never (`tests/island_hard_check`).

**Old Bellows on a quiet day** (Kettlehorn; `Scaling.BELLOWS`, `IslandBellows`, `tests/bellows_check`: the real fight, played by hands that see a mark after 0.4 seconds and miss some) is the one lord anybody can wake alone, so he is the hardest. What one breath can cost him has an end (about 12% of his Health, each part of it its own): nobody is through in less than nine or ten, a Monarch neither. Since 31 December 2026 he is half as long and never dull: a melee Hunter can really hurt him in 60% of the fight and never waits six seconds for it. One whole blow takes 65% of your Health, so two in a row are the end, one never is. Out of eight fights each:

Since 2 January 2027 he goes by who stands there (the owner: "base them on the amount of players"): alone he has two thirds of the Health he had and his blows half to two thirds of what they took (`BELLOWS.blow` times `BOSS_BITE`); four find about four fifths of the Health.

| Who | Won | Minutes (before) | Falls (before) |
|---|---|---|---|
| a good S-rank alone, forged S weapon | 18 of 18 | 2.6 (3.8) | 0 (0.2) |
| four such S-ranks | 6 of 6 | 2.2 (3.0) | 0.5 (1.2) |
| a Monarch in their form | 6 of 6 | 1.7 (2.2) | 0 |
| four good A-ranks who go with his breath | 6 of 6 | 2.1 (3.0) | 0 |
| a typical S-rank alone | 1 of 6 | 6.9 (never) | 0.8 |
| a good S-rank who misses one mark in five; whoever stands still | 0 | | 1 |

Whoever he puts out while friends still stand is let back in once, after 22 seconds, with 60% of their Health (`KettlehornStory` bellows.back). Without that, eight lost every time.

**No boss takes its own Health back.** An island's lord used to drink a tenth of it when a crew failed to hold three places at once; now it goes wild for 14 seconds (`Scaling.ISLAND.frenzy`): its blows and marks hit 1.3 times as hard, and the next one comes after 0.7 of the time.

## Before

Read from the live server with the same Hunters (`tests/scaling_rig`), on the code before this change. *Typical*: main stat at half the rank's cap, a plain or fine weapon of the rank, the first path of skills. *Best*: every stat at its cap, a Shiny five-star S-grade weapon with six enchants at V, everything worn, the whole sky, mastery X.

| Class | Rank | Build | A blow | Biggest crit | Quick (Q) | Power (R) | Ultimate | Health |
|---|---|---|---|---|---|---|---|---|
| Fighter | E | typical | 33 | 82 | 70 | 43 | 57 | 174 |
| Fighter | E | best | 1,036 | 4,352 | 2,535 | 953 | 1,832 | 284 |
| Fighter | D | typical | 79 | 196 | 347 | 159 | 271 | 283 |
| Fighter | D | best | 2,003 | 18,501 | 9,237 | 5,630 | 7,674 | 405 |
| Fighter | C | typical | 227 | 564 | 653 | 1,043 | 1,525 | 490 |
| Fighter | C | best | 10,146 | 58,049 | 17,283 | 27,796 | 43,954 | 795 |
| Fighter | B | typical | 746 | 1,853 | 4,040 | 2,654 | 2,912 | 920 |
| Fighter | B | best, S+ | 27,099 | 337,917 | 277,132 | 340,021 | 102,764 | 2,689 |
| Fighter | A | typical | 2,961 | 7,708 | 17,368 | 0 | 18,392 | 1,507 |
| Fighter | A | best | 75,302 | 597,684 | 221,142 | 0 | 254,173 | 2,781 |
| Fighter | A | best, SS+ | 183,361 | 1,871,135 | 1,938,488 | 1,677,720 | 3,301,482 | 7,251 |
| Fighter | S | typical | 10,720 | 29,258 | 49,564 | 60,077 | 128,871 | 2,740 |
| Fighter | S | best | 137,813 | 2,023,681 | 567,505 | 696,483 | 1,745,135 | 5,344 |
| Fighter | S | best, SSS+ | 915,927 | 13,449,695 | 19,240,528 | 12,508,681 | 29,438,198 | 26,976 |
| Mage | E | typical | 30 | 67 | 48 | 55 | 106 | 160 |
| Mage | E | best | 920 | 8,024 | 1,830 | 1,512 | 11,991 | 171 |
| Mage | D | typical | 73 | 163 | 109 | 291 | 789 | 260 |
| Mage | D | best | 2,847 | 18,154 | 6,060 | 24,507 | 42,170 | 284 |
| Mage | C | typical | 249 | 553 | 416 | 1,528 | 3,056 | 357 |
| Mage | C | best | 13,236 | 79,263 | 28,018 | 76,947 | 95,480 | 462 |
| Mage | B | typical | 775 | 1,718 | 1,538 | 4,474 | 8,115 | 660 |
| Mage | B | best, S+ | 48,296 | 258,853 | 104,778 | 755,961 | 624,905 | 1,117 |
| Mage | A | typical | 2,802 | 6,364 | 14,743 | 0 | 31,608 | 1,122 |
| Mage | A | best | 102,558 | 616,862 | 321,707 | 188,986 | 1,234,761 | 1,276 |
| Mage | A | best, SS+ | 200,256 | 3,541,293 | 1,963,415 | 4,676,518 | 0 | 2,838 |
| Mage | S | typical | 9,403 | 21,352 | 48,330 | 109,743 | 397,154 | 2,040 |
| Mage | S | best | 253,230 | 3,356,517 | 2,271,768 | 1,550,424 | 7,814,628 | 2,440 |
| Mage | S | best, SSS+ | 2,180,593 | 26,686,238 | 8,289,707 | 29,966,414 | 0 | 9,960 |
| Assassin | E | typical | 35 | 78 | 51 | 47 | 81 | 160 |
| Assassin | E | best | 902 | 4,585 | 1,459 | 691 | 5,753 | 185 |
| Assassin | D | typical | 78 | 174 | 124 | 0 | 0 | 260 |
| Assassin | D | best | 2,950 | 23,666 | 14,798 | 0 | 0 | 296 |
| Assassin | C | typical | 226 | 513 | 1,045 | 0 | 0 | 370 |
| Assassin | C | best | 6,455 | 74,755 | 19,637 | 32,329 | 0 | 496 |
| Assassin | B | typical | 704 | 1,681 | 1,298 | 1,323 | 5,334 | 720 |
| Assassin | B | best, S+ | 25,556 | 316,213 | 195,301 | 289,974 | 582,172 | 1,235 |
| Assassin | A | typical | 2,544 | 6,351 | 25,910 | 38,777 | 9,321 | 1,210 |
| Assassin | A | best | 34,205 | 518,790 | 707,304 | 450,060 | 116,903 | 1,364 |
| Assassin | A | best, SS+ | 131,513 | 1,457,415 | 1,762,186 | 1,762,186 | 11,504,966 | 3,190 |
| Assassin | S | typical | 8,790 | 23,010 | 40,238 | 53,962 | 168,716 | 2,200 |
| Assassin | S | best | 161,470 | 1,827,006 | 415,659 | 1,856,861 | 3,261,145 | 2,600 |
| Assassin | S | best, SSS+ | 837,909 | 10,749,376 | 48,420,780 | 6,548,994 | 150,337,600 | 11,400 |
| Tanker | E | typical | 28 | 64 | 63 | 0 | 31 | 212 |
| Tanker | E | best | 699 | 5,838 | 1,698 | 923 | 726 | 309 |
| Tanker | D | typical | 65 | 144 | 164 | 240 | 0 | 377 |
| Tanker | D | best | 1,456 | 12,161 | 3,932 | 5,189 | 0 | 542 |
| Tanker | C | typical | 172 | 383 | 576 | 0 | 0 | 652 |
| Tanker | C | best | 5,767 | 35,077 | 11,301 | 0 | 0 | 989 |
| Tanker | B | typical | 564 | 1,250 | 1,693 | 894 | 0 | 1,220 |
| Tanker | B | best, S+ | 20,309 | 176,279 | 154,011 | 172,504 | 0 | 3,277 |
| Tanker | A | typical | 1,769 | 3,918 | 10,833 | 12,717 | 5,763 | 1,986 |
| Tanker | A | best | 20,289 | 255,815 | 108,688 | 127,015 | 67,281 | 3,318 |
| Tanker | A | best, SS+ | 79,156 | 804,358 | 888,576 | 352,465 | 4,150,822 | 9,029 |
| Tanker | S | typical | 5,710 | 13,295 | 35,301 | 59,760 | 88,086 | 3,611 |
| Tanker | S | best | 66,798 | 872,817 | 345,994 | 598,955 | 946,752 | 6,464 |
| Tanker | S | best, SSS+ | 680,181 | 5,918,919 | 8,919,689 | 21,604,410 | 41,467,187 | 34,176 |
| Ranger | E | typical | 26 | 59 | 44 | 96 | 126 | 160 |
| Ranger | E | best | 660 | 6,167 | 1,462 | 1,846 | 9,894 | 206 |
| Ranger | D | typical | 60 | 137 | 268 | 115 | 227 | 260 |
| Ranger | D | best | 2,493 | 14,841 | 7,578 | 5,626 | 7,909 | 360 |
| Ranger | C | typical | 161 | 365 | 699 | 1,356 | 4,410 | 420 |
| Ranger | C | best | 3,468 | 39,984 | 18,808 | 0 | 102,708 | 583 |
| Ranger | B | typical | 541 | 1,229 | 2,745 | 7,090 | 10,288 | 770 |
| Ranger | B | best, S+ | 16,188 | 206,591 | 415,144 | 1,269,252 | 867,664 | 1,426 |
| Ranger | A | typical | 1,665 | 3,974 | 10,832 | 60,165 | 10,887 | 1,353 |
| Ranger | A | best | 22,909 | 326,995 | 126,856 | 675,495 | 0 | 1,507 |
| Ranger | A | best, SS+ | 93,810 | 1,005,817 | 924,107 | 6,336,824 | 0 | 3,762 |
| Ranger | S | typical | 14,253 | 58,579 | 58,577 | 47,234 | 546,224 | 2,460 |
| Ranger | S | best | 185,910 | 1,377,550 | 631,581 | 1,268,401 | 6,123,432 | 2,860 |
| Ranger | S | best, SSS+ | 581,637 | 8,952,857 | 88,315,830 | 83,045,865 | 24,463,745 | 13,740 |
| Healer | E | typical | 17 | 23 | 0 | 71 | 36 | 160 |
| Healer | E | best | 433 | 3,613 | 0 | 699 | 1,173 | 199 |
| Healer | D | typical | 50 | 113 | 92 | 252 | 105 | 260 |
| Healer | D | best | 1,002 | 8,526 | 2,546 | 4,324 | 2,587 | 348 |
| Healer | C | typical | 86 | 190 | 625 | 803 | 783 | 437 |
| Healer | C | best | 2,150 | 21,116 | 38,323 | 19,768 | 0 | 604 |
| Healer | B | typical | 374 | 829 | 0 | 0 | 1,911 | 772 |
| Healer | B | best, S+ | 10,165 | 94,083 | 0 | 291,954 | 133,177 | 1,558 |
| Healer | A | typical | 1,177 | 2,607 | 11,271 | 20,316 | 0 | 1,287 |
| Healer | A | best | 12,273 | 99,210 | 339,071 | 244,461 | 0 | 1,679 |
| Healer | A | best, SS+ | 44,142 | 448,562 | 1,557,994 | 633,266 | 11,833,602 | 4,075 |
| Healer | S | typical | 2,473 | 5,479 | 37,284 | 57,263 | 133,613 | 2,340 |
| Healer | S | best | 37,401 | 302,320 | 1,016,443 | 629,759 | 1,600,932 | 3,192 |
| Healer | S | best, SSS+ | 232,046 | 2,896,744 | 10,025,846 | 5,300,577 | 0 | 14,749 |

An S-rank boss had about 160,000 Health. A best-in-slot A-rank did twenty times that in one ultimate.

## After

| Class | Rank | Build | A blow | A crit | Quick (Q) | Power (R) | Ultimate | Health | Gets through | Trash: blows |
|---|---|---|---|---|---|---|---|---|---|---|
| Fighter | E | typical | 17 | 27 | 63 | 47 | 181 | 187 | 78% | 3.8 |
| Fighter | E | best | 114 | 239 | 660 | 625 | 1,669 | 473 | 51% | 0.6 |
| Fighter | D | typical | 43 | 70 | 150 | 210 | 709 | 311 | 77% | 4.3 |
| Fighter | D | best | 306 | 640 | 1,585 | 2,213 | 5,372 | 711 | 48% | 0.6 |
| Fighter | C | typical | 132 | 215 | 554 | 1,489 | 391 | 555 | 72% | 4.0 |
| Fighter | C | best | 900 | 1,897 | 4,204 | 7,327 | 2,744 | 1,314 | 45% | 0.6 |
| Fighter | B | typical | 441 | 718 | 1,310 | 3,616 | 8,913 | 1,119 | 59% | 3.5 |
| Fighter | B | best | 2,296 | 4,865 | 6,541 | 19,059 | 40,498 | 2,451 | 44% | 0.7 |
| Fighter | B | best, S+ | 2,996 | 6,350 | 18,253 | 19,404 | 8,920 | 2,512 | 41% | 0.5 |
| Fighter | A | typical | 1,275 | 2,155 | 6,780 | 17,550 | 32,081 | 1,905 | 53% | 3.8 |
| Fighter | A | best | 6,231 | 13,227 | 29,101 | 43,990 | 82,421 | 3,975 | 40% | 0.8 |
| Fighter | A | best, SS+ | 10,019 | 21,269 | 51,147 | 0 | 101,519 | 4,128 | 33% | 0.5 |
| Fighter | S | typical | 3,941 | 6,897 | 12,917 | 51,415 | 133,248 | 3,721 | 46% | 3.8 |
| Fighter | S | best | 17,832 | 37,873 | 49,514 | 142,829 | 400,184 | 7,494 | 36% | 0.8 |
| Fighter | S | best, SSS+ | 35,922 | 76,292 | 194,171 | 198,531 | 0 | 7,854 | 29% | 0.4 |
| Mage | E | typical | 9 | 15 | 48 | 115 | 254 | 170 | 83% | 6.8 |
| Mage | E | best | 95 | 197 | 426 | 771 | 2,364 | 214 | 62% | 0.7 |
| Mage | D | typical | 30 | 48 | 193 | 170 | 850 | 280 | 83% | 6.1 |
| Mage | D | best | 231 | 485 | 1,418 | 520 | 1,600 | 336 | 57% | 0.8 |
| Mage | C | typical | 113 | 180 | 381 | 1,005 | 2,759 | 400 | 78% | 4.6 |
| Mage | C | best | 812 | 1,714 | 4,550 | 5,628 | 17,846 | 562 | 52% | 0.6 |
| Mage | B | typical | 339 | 542 | 1,839 | 2,704 | 6,600 | 817 | 69% | 4.5 |
| Mage | B | best | 2,148 | 4,554 | 11,970 | 14,212 | 7,118 | 999 | 51% | 0.7 |
| Mage | B | best, S+ | 2,838 | 6,018 | 14,122 | 20,420 | 57,356 | 1,130 | 50% | 0.5 |
| Mage | A | typical | 1,086 | 1,770 | 5,988 | 11,147 | 31,812 | 1,406 | 64% | 4.5 |
| Mage | A | best | 6,084 | 12,933 | 16,125 | 40,347 | 74,572 | 1,807 | 47% | 0.8 |
| Mage | A | best, SS+ | 10,004 | 21,264 | 40,126 | 55,432 | 299,080 | 2,282 | 43% | 0.5 |
| Mage | S | typical | 3,347 | 5,656 | 25,060 | 43,232 | 83,560 | 2,796 | 56% | 4.4 |
| Mage | S | best | 18,339 | 38,998 | 109,108 | 154,982 | 289,856 | 4,049 | 45% | 0.8 |
| Mage | S | best, SSS+ | 38,299 | 81,444 | 26,860 | 377,479 | 573,097 | 5,001 | 37% | 0.4 |
| Assassin | E | typical | 13 | 21 | 35 | 106 | 345 | 170 | 83% | 5.0 |
| Assassin | E | best | 96 | 202 | 418 | 480 | 2,580 | 226 | 63% | 0.7 |
| Assassin | D | typical | 34 | 54 | 170 | 230 | 489 | 280 | 83% | 5.4 |
| Assassin | D | best | 273 | 576 | 1,854 | 2,516 | 5,997 | 341 | 59% | 0.7 |
| Assassin | C | typical | 112 | 182 | 544 | 1,085 | 0 | 412 | 77% | 4.7 |
| Assassin | C | best | 810 | 1,717 | 5,683 | 8,367 | 0 | 608 | 54% | 0.6 |
| Assassin | B | typical | 377 | 615 | 1,454 | 3,700 | 6,374 | 876 | 66% | 4.1 |
| Assassin | B | best | 2,224 | 4,720 | 2,106 | 16,850 | 7,942 | 1,034 | 53% | 0.7 |
| Assassin | B | best, S+ | 2,933 | 6,223 | 13,963 | 22,758 | 55,725 | 1,166 | 51% | 0.5 |
| Assassin | A | typical | 1,159 | 1,889 | 7,037 | 12,915 | 30,876 | 1,507 | 61% | 4.2 |
| Assassin | A | best | 5,542 | 11,772 | 37,409 | 49,542 | 75,102 | 1,808 | 49% | 0.9 |
| Assassin | A | best, SS+ | 9,625 | 20,446 | 40,493 | 64,148 | 274,875 | 2,229 | 43% | 0.5 |
| Assassin | S | typical | 3,684 | 6,447 | 12,703 | 66,416 | 203,195 | 2,962 | 53% | 4.0 |
| Assassin | S | best | 17,264 | 36,683 | 53,571 | 151,686 | 431,997 | 4,010 | 47% | 0.9 |
| Assassin | S | best, SSS+ | 35,837 | 76,147 | 196,930 | 28,524 | 698,984 | 4,793 | 36% | 0.4 |
| Tanker | E | typical | 17 | 26 | 56 | 0 | 0 | 236 | 71% | 3.9 |
| Tanker | E | best | 131 | 273 | 483 | 631 | 0 | 481 | 39% | 0.5 |
| Tanker | D | typical | 52 | 83 | 183 | 169 | 444 | 403 | 57% | 3.5 |
| Tanker | D | best | 348 | 727 | 1,474 | 2,899 | 5,825 | 826 | 36% | 0.5 |
| Tanker | C | typical | 139 | 222 | 605 | 840 | 3,930 | 721 | 51% | 3.8 |
| Tanker | C | best | 1,015 | 2,137 | 4,940 | 1,155 | 17,088 | 1,428 | 31% | 0.5 |
| Tanker | B | typical | 429 | 686 | 2,086 | 5,698 | 3,235 | 1,435 | 38% | 3.6 |
| Tanker | B | best | 2,842 | 6,014 | 13,435 | 19,353 | 20,815 | 2,521 | 32% | 0.5 |
| Tanker | B | best, S+ | 3,721 | 7,873 | 12,056 | 21,159 | 8,828 | 2,567 | 29% | 0.4 |
| Tanker | A | typical | 1,455 | 2,328 | 8,201 | 23,718 | 19,810 | 2,298 | 39% | 3.4 |
| Tanker | A | best | 7,531 | 15,987 | 32,238 | 46,510 | 22,383 | 3,835 | 28% | 0.7 |
| Tanker | A | best, SS+ | 10,886 | 23,109 | 32,520 | 60,624 | 307,963 | 3,959 | 25% | 0.5 |
| Tanker | S | typical | 4,680 | 7,769 | 16,803 | 24,296 | 136,178 | 4,502 | 33% | 3.2 |
| Tanker | S | best | 22,692 | 48,170 | 82,970 | 26,688 | 311,813 | 7,053 | 24% | 0.7 |
| Tanker | S | best, SSS+ | 46,023 | 97,698 | 122,998 | 19,417 | 588,010 | 7,301 | 24% | 0.3 |
| Ranger | E | typical | 14 | 22 | 37 | 72 | 155 | 183 | 83% | 4.7 |
| Ranger | E | best | 92 | 192 | 583 | 371 | 1,640 | 247 | 71% | 0.7 |
| Ranger | D | typical | 41 | 67 | 127 | 630 | 1,291 | 280 | 83% | 4.5 |
| Ranger | D | best | 270 | 564 | 959 | 2,640 | 2,238 | 424 | 66% | 0.7 |
| Ranger | C | typical | 112 | 182 | 521 | 1,022 | 2,711 | 464 | 83% | 4.7 |
| Ranger | C | best | 780 | 1,646 | 5,476 | 2,007 | 16,835 | 697 | 63% | 0.7 |
| Ranger | B | typical | 366 | 597 | 1,218 | 2,595 | 10,434 | 991 | 73% | 4.2 |
| Ranger | B | best | 2,038 | 4,318 | 6,401 | 3,087 | 46,219 | 1,219 | 60% | 0.8 |
| Ranger | B | best, S+ | 2,666 | 5,648 | 7,989 | 16,410 | 75,684 | 1,344 | 59% | 0.6 |
| Ranger | A | typical | 1,094 | 1,784 | 6,748 | 17,411 | 19,376 | 1,637 | 67% | 4.5 |
| Ranger | A | best | 5,338 | 11,333 | 28,812 | 45,964 | 66,956 | 2,268 | 58% | 0.9 |
| Ranger | A | best, SS+ | 8,612 | 18,286 | 20,032 | 42,039 | 95,197 | 2,592 | 53% | 0.6 |
| Ranger | S | typical | 3,444 | 6,026 | 21,117 | 49,537 | 93,500 | 3,459 | 59% | 4.3 |
| Ranger | S | best | 15,586 | 33,107 | 117,997 | 141,833 | 471,548 | 4,761 | 55% | 0.9 |
| Ranger | S | best, SSS+ | 31,463 | 66,832 | 74,095 | 114,318 | 775,530 | 5,362 | 46% | 0.5 |
| Healer | E | typical | 13 | 21 | 32 | 80 | 77 | 183 | 83% | 5.0 |
| Healer | E | best | 94 | 195 | 319 | 1,183 | 1,160 | 251 | 66% | 0.7 |
| Healer | D | typical | 35 | 55 | 179 | 365 | 516 | 280 | 83% | 5.3 |
| Healer | D | best | 257 | 537 | 1,215 | 2,753 | 2,519 | 486 | 58% | 0.7 |
| Healer | C | typical | 94 | 150 | 857 | 1,282 | 2,221 | 481 | 70% | 5.6 |
| Healer | C | best | 812 | 1,710 | 4,644 | 6,220 | 15,223 | 902 | 50% | 0.6 |
| Healer | B | typical | 286 | 458 | 1,498 | 4,221 | 5,366 | 1,062 | 64% | 5.4 |
| Healer | B | best | 2,112 | 4,470 | 10,911 | 42,570 | 31,376 | 1,532 | 49% | 0.7 |
| Healer | B | best, S+ | 2,776 | 5,873 | 25,048 | 19,901 | 8,308 | 1,640 | 48% | 0.6 |
| Healer | A | typical | 1,095 | 1,751 | 7,919 | 12,982 | 6,308 | 1,587 | 60% | 4.5 |
| Healer | A | best | 5,660 | 12,010 | 25,074 | 51,303 | 24,053 | 2,675 | 47% | 0.9 |
| Healer | A | best, SS+ | 9,165 | 19,446 | 114,143 | 63,951 | 8,428 | 3,033 | 43% | 0.5 |
| Healer | S | typical | 3,365 | 5,586 | 21,022 | 72,465 | 62,015 | 3,503 | 52% | 4.4 |
| Healer | S | best | 16,689 | 35,429 | 84,618 | 218,130 | 69,141 | 5,407 | 45% | 0.9 |
| Healer | S | best, SSS+ | 33,955 | 72,080 | 164,231 | 287,246 | 0 | 6,022 | 36% | 0.4 |

Q, R and the ultimate are everything that one cast did to one foe, burns and every tick of a field included; 0 is a heal, a guard or a mark. A single hit is what the ceiling holds.

"Trash: blows" is how many plain blows an ordinary monster of the same rank takes, alone in the Gate.

### By Hunter Level (a typical S-rank Fighter, same gear)

| Level | A blow | Ultimate | Health |
|---|---|---|---|
| 1 | 1,509 | - | 2,181 |
| 50 | 2,174 | 110,797 | 2,439 |
| 100 | 2,741 | 91,274 | 2,972 |
| 200 | 3,352 | 115,347 | 3,594 |
| 400 | 3,983 | 137,942 | 4,064 |
| 700 | 3,983 | 200,015 | 5,398 |
| 1,000 | 3,983 | 137,942 | 5,504 |

The ultimate opens after level 1. It is one cast's sum on one foe, so how many of its hits crit moves it from row to row.

## The ways on

A cleared Gate has two ways into the next one (`Hunter/WaysOn`, `server/HunterLive/DungeonWays`). Each pays **one thing more** than a Gate you walk up to in the city, and only that one. It lies in a chest of its own beside the boss's, and the board over the door says exactly what is in it.

| Way | More danger | On top of the Gate's own pay: E, D, C, B, A, S |
|---|---|---|
| A rich vein, Two packs at war (C and up) | no | 7, 11, 16, 22, 30, 40 mana crystals |
| An armed band | a step | a weapon of your class, of the Gate's rank, two stars or more |
| Somebody you know is in there | no | 12 closer to them, and 3 to 90 million won |
| Race your rival | no | 4 to 120 million won and 4 to 24 crystals. Second place: a third |
| A hall on no map | a step | a scroll and 2 to 80 million won, and both lights under the loose stone |
| About to break | a step | 7, 13, 24, 46, 90, 220 million won. Too late: a third |
| A quiet one | a step less | ingots and thread for the Forge, a focus from A |
| One strong thing (D and up) | a step | a core and 3 to 20 crystals |
| People inside | no | 5 to 170 million won |
| Take what you dare | a step | 4 to 140 million won |
| A lost pup (E and D) | a step less | something to wear |
| Somebody owes you | a step less | 4 to 24 crystals and a potion, and them at your side |
| Their champion | a step | 45, 80, 170, 320, 480, 700 XP |
| The singing stones | a step less | a scroll |

A walked Gate gives about 16, 27, 47, 60, 96 and 136 crystals by rank in all: the clear, its four chests and those picked up on the way (`Forge.GAIN`). The richest way adds a third of that, almost half at E and D. Nothing in a way's Gate has more Health or hits harder because of what was picked: the danger is in what stands there (a band of elites, a clock), not in its numbers. The one exception is the big sleeper of a quiet Gate, 15% more Health for the free blows it gives away.

What comes up is weighed, never sold: a kind that fits what the Hunter lacks comes more often, one they have never seen comes twice as often, and never the same pair twice running. `lune run tests/ways_on_check` opens each kind on the live server and counts what its chest really gives.

## The classes, before and after (December 30)

What each class was given to do what it promises (docs/HANDOFF.md, section 35), and what it is worth.
Before: the mean of seven full runs of `tests/scaling_check` the day before. After: one run, 0 FAIL. A typical
Hunter alone at a boss of their own rank on **Hard**, won of a hundred, by rank; then the seconds a won
fight takes (all ranks), and how often they win one rank over.

| Class | E | D | C | B | A | S | A fight | One rank over |
|---|---|---|---|---|---|---|---|---|
| Fighter | 72 -> 95 | 65 -> 72 | 74 -> 88 | 99 -> 100 | 62 -> 68 | 62 -> 88 | 126 -> 118 s | 49 -> 59 |
| Mage | 100 -> 100 | 91 -> 100 | 95 -> 85 | 78 -> 92 | 67 -> 57 | 66 -> 78 | 112 -> 111 s | 33 -> 36 |
| Assassin | 94 -> 100 | 64 -> 100 | 86 -> 90 | 65 -> 95 | 56 -> 75 | 72 -> 78 | 109 -> 94 s | 36 -> 52 |
| Tanker | 94 -> 100 | 100 -> 100 | 100 -> 100 | 100 -> 100 | 100 -> 100 | 100 -> 100 | 131 -> 124 s | 82 -> 84 |
| Ranger | 92 -> 100 | 94 -> 100 | 98 -> 92 | 98 -> 95 | 72 -> 82 | 83 -> 85 | 109 -> 106 s | 40 -> 43 |
| Healer | 90 -> 88 | 90 -> 88 | 99 -> 92 | 100 -> 100 | 95 -> 92 | 97 -> 98 | 111 -> 116 s | 45 -> 41 |

One rank over, all classes together: 45 to 50% before, **52%** now (55% is the most the check allows).
A first version of the Fighter and the Assassin had brought it to 55%: Fury went from five steps to four
and from 2% to 1% less hurt each, and the Assassin's hands came down a little from E to B, where they
are the quickest class. One run moves a cell by up to ten points; the last column by about three.

What moved:

- **Fighter**: Fury, 4% harder for each finished string, broken guard or blow taken, 4 steps.
- **Assassin**: a blow from behind hits 60% harder (it was 30%), and they vanish when a rush starts.
- **Tanker**: of six foes with a friend closer to them, all go for the Tanker (it was none).
- **Healer**: heals on the same Hunter fade by 40% each time, not 50%, and the R of a bar nobody touched
  always heals. They and the Tanker bring the most to a party (as the third on Extreme: 100% each; a
  second Fighter in their place: 98%). Alone they win about what they did.
- **Mage**: a full pattern charges the ground for six seconds.
- **Gravecaller** (the Mage's fourth path): about a third of what they do to one foe is done by those they
  raised. Three tiers up: about 640 foes felled a minute, 65,000 a second on a guardian, 69,000 on a boss,
  where the other paths do 40,000 to 80,000. (Measured before the last changes to the other paths.)
- **The Arch Monarch's form** (December 30, after "needs to be stronger"): see "The Arch Monarch's form" at the end. Before that, against each class's own crown's form, a second: Fighter 1.61, Assassin 1.54, Tanker 1.67, Mage 1.74, Ranger 1.59, Healer 1.59.
- **Dashes** end 8 studs past the last foe they hit; about forty moves had ended 20 to 150 studs past
  (`tests/carry_check`).

### At the levels of the new pace (December 30, evening)

A typical Hunter's levels came down (6, 15, 35, 130, 230, 380 from E to S), so the first ranks were measured again. A normal
player alone (60% of blows land) against a boss of their rank, mean of the six classes, before and now; the slowest class behind it.

| | Easy (45 to 75 s) | Medium (60 to 100 s) | Hard (80 to 130 s) | won on Hard |
|---|---|---|---|---|
| E | 69 (89) -> 58 (75) | 114 (142) -> 95 (118) | 140 (174) -> 116 (144) | 84% -> 92% |
| D | 59 (71) -> 60 (70) | 86 (102) -> 87 (99) | 107 (125) -> 107 (123) | 74% -> 84% |
| C | 83 (100) -> 66 (77) | 116 (135) -> 90 (104) | 146 (170) -> 117 (133) | 59% -> 86% |

- **A boss's Health** (`Scaling.EASE`) is down by about a sixth at E and by 18 to 22% at C, on all three difficulties; D only on
  Hard, a little. Then its **blows on Hard**: E 1.05 -> 1.15, D 0.92 -> 0.84, C 0.84 -> 0.81. B, A, S and Extreme are as they were.
- **A C-rank elite** has a tenth less Health (`Scaling.elite`), on every difficulty: at most 18.8 blows at the base numbers (23.6 before).
- **The Mage and the Healer at C** were the slowest by far, and it was not their weapon or their main stat: a Fighter, a Tanker
  and a Ranger have a star for plain blows and hold 12 to 18% from it at level 35, a Mage and a Healer had none until the shared
  stars at B. Now "Mage's Focus" and "Healer's Light" give 5% on blows too. A blow of a typical one, measured, before and now:

| | D | C | B | A | S | in the best gear |
|---|---|---|---|---|---|---|
| Mage | +7% | 51 -> 63 | 261 -> 300 | +1% | +2% | +1% at most |
| Healer | +4% | 57 -> 66 | 260 -> 294 | +4% | +6% | +2% at most |

- **SS+ on a lone boss** (`tests/form_check 11`, seconds, S+ and SS+): Arcanist 29 and 35 -> 29 and 29, Marksman 29 and 31 -> 29
  and 27. Page Turn, the Orrery and Shot at Last Light were what held them back.
- **Who to bring as a third** (to a Fighter and a Ranger, on Extreme, now 400 fights a rank): Tanker 99.6%, Healer 95.2%, Fighter 94.7%, Assassin 92.6%, Ranger 90.3%, Mage 85.6%.

## Monsters

- **Their own numbers** (`Hunter/Monsters`) are multiplied by `SOFT_HP` and `SOFT_DMG` by rank, wherever they stand.
- **A walked raid** adds `RAID_HP` and `RAID_DMG`, and its halls `HALL` (0.76 to 1: they hold the rank's own monsters, which are stronger than the mix with the rank below they held before). An elite has 3.5 times a fighter's Health, a mid-boss 11, a boss `BOSS.hp` (66 at E to 83 at S on Extreme, a third to a half of that below it), set so a fair fight is about as long at every rank. A boss counts as a boss of its Gate's rank whatever body it wears (`BOSS.kind`), and it can be reached from as far off as its body is thick, by every weapon.
- **Raid bosses** (`Dungeon.luau` `RAID_BOSS`; 8% of B Gates, 16% of A, 24% of S) have 2.2 times the Health and shrug off 60% of what one Hunter alone does to them. They only come for two or more players.
- **The first Gates** (`Scaling.FIRST`): a new Hunter's first seven, E and D only, start at a third of the Health and half the blows and climb to normal. The Association's sparring construct has 40% of a boss's Health.
- **One blow** can take at most 28% (E) to 58% (S) of a full Health bar (`ONE_BLOW`), and less on Easy, Medium and Hard. The one mark that may take more is Extreme's killing string.
- A boss **enrages** after 4.2 (E) to 5.3 (S) minutes, later than a fair fight usually takes.

## What a family is worth

How things are at home (`pack.family.mood` in `Games/BitLeveling/Family.luau`) changes a life and a Gate. It goes by how close you are to the people there: **close** when somebody is at 75 or more and all of them at 55 on average, **cold** when nobody reaches 45 or they average under 35, **alone** when there is nobody, and fine in between. Every line of this table is said in the game, on the FAMILY page and where it counts.

| | A close home | A cold one, or nobody |
|---|---|---|
| School and training till 18 | a parent at 55 or more pays | you pay |
| First gear | a vest under the bed: 15% less damage | none |
| Health and Mana between Gates | back half as fast again (home at 60) | at their own speed |
| Down, once a Gate | their voice: up again with 45% Health and 25% Mana (one bond at 90, home at 60) | down is down |
| A meal before a Gate | blows hurt 4% less, healing does 5% more, for one Gate | none |
| Things to do in a year | as ever | one more, after two years of it |
| Your blows | as ever | 6% harder, after two years of it |
| What they leave you | 3 to 5% each, for good; the newest four count | the same, from whoever you sat with |

The numbers are `F.PAYS`, `F.VOICE`, `F.REST`, `F.MEAL` and `F.ALONE` in that file and `D.KEEPS` in `FamilyData.luau`; `lune run tests/family_check` holds each of them. A sum in a Gate goes through the same groups and caps as everything else (`Carry`, `Bonds.gate`).

Counted over headless lives to the end, three kinds of player: close (visits all the time) / now and then / cold (never):

| | Before (100 lives each) | Now (40 lives each) |
|---|---|---|
| Family cards a life | 14 / 14 / 15 | 26 / 25 / 22 |
| Years with a family card | 25 / 25 / 26% | 39 / 38 / 39% |
| At 30: Health and Mana back between Gates | the same for everybody | +50% / +5% / as ever |
| At 30: a voice that gets you up | nobody | 96 / 7 / 0% of lives |
| At 45: on their own (6% harder, one more thing to do) | nobody | 0 / 4 / 16% |
| At 45: things to do in a year | the same for everybody | 5.9 / 5.8 / 6.1 |
| At 60: on their own | nobody | 4 / 21 / 65% |

Before, a close family and a cold one were nearly the same life. What keeps it from drowning a life: one ordinary family card in three to five years (`F.GAP`), the year's budget of three cards (`LifeStory.direct`), and glowing cards at about one in eight at most (`tests/special_lives_check`).

## What your choices do

A Gate somebody says no to is decided again without them: somebody else clears it and pays for it, or nobody goes and it breaks in a street with people in it (`Games/BitLeveling/Fallout.luau`; every number below is in `FalloutData.luau`). These are whole lives on Normal, up to 70, played by a machine that answers all other cards at random. One player never goes. The other goes four times in five. The averages are of the lives that got a licence.

| | Never goes | Goes four times in five |
|---|---|---|
| Lives, and those with a licence | 100, 70 | 70, 47 |
| Gate cards in a life (the roster's own among them) | 9.6 (3.8) | 7.0 (2.6) |
| Gates let go that broke | 2.5 | 0.1 |
| Dead in them | 5.3 | 0.2 |
| Alive because of this life | 0.6 | 14.6 |
| Lives in which somebody close dies in one | 13% | 0% |
| Lives in which streets are given up | 31% | 0% |
| Years the city is uneasy, in chaos | 20.9%, 1.8% | 0.6%, 0.0% |
| Cards about it in a life: the day after, years later | 2.3, 2.9 | 0.1, 1.6 |
| **At 39:** Gates let go that broke | 1.5 | 0.1 |
| **At 39:** have lost somebody to one | 66% | 12% |

Who always goes loses nobody to a Gate they were asked about, and their city stays calm.

**Everybody's days** (`FalloutData.DAYS`): a Gate breaks in a child's own streets in about one year in six (16 lives, 208
years from five to seventeen), so a childhood has about one card of that kind. Grown, they come only while the city is
uneasy or in chaos, which is one year in five for somebody who never goes. One every other year at most, each once.

**By difficulty**, somebody who never goes, from 18 to 39 (`lune run tests/fallout_check 12`: 40 lives each, with no cards but the roster's, so there's more of it than in a whole life):

| | Easy | Normal | Extreme | Normal, always goes |
|---|---|---|---|---|
| Gates let go that broke | 2.0 | 3.1 | 4.2 | 0 |
| Dead in them | 2.9 | 7.9 | 21.1 | 0 |
| Lives that have lost people | 33 of 40 | 36 | 38 | 0 |
| Lost somebody close | 0 of 40 | 2 | 9 | 0 |
| Streets given up | 3 of 40 | 16 | 33 | 0 |
| Years the city is uneasy or worse | 7% | 16% | 49% | 0% |
| Alive because of them | 0 | 0 | 0 | 24 |

- **Asked** (`D.ASK`, `LifeStory`): the roster leaves a Hunter alone for three years, then its Gate has a place in the next year that isn't full of older cards; after four years it has one anyway. Before, a full life had no room for it, and most were asked once or never.
- **Somebody else goes** (`D.OTHERS`): 74% of the time at E, 38% at S. Each no in a row makes it less likely that anybody does (the chance that nobody comes: 0.75 times the usual at first, 1.75 times after four). Having gone within two years nearly halves that chance.
- **A break** (`D.DEAD`, `D.HURT`, `D.SHAKE`): up to 2 dead at E, 3 to 12 at B, more at A and S, in a full street. It shakes the district by 20 (E) to 85 (S): uneasy from 25, chaos from 60, and 26 less every year on Normal.
- **Streets given up** (`D.DIFF.give`, `win`): after four breaks in one district on Easy, three on Normal and Crisis, two on Extreme. One, two, two and three Gates cleared there open them again. Each Gate cleared before that takes one break back.
- **Fair**: nothing is held against anybody for a Gate more than a rank over theirs, one they never answered, or one before they were sixteen. Two cards that bring something back are two years apart at least; only the day a fence goes up doesn't wait for that.
- **In the walked city** (`server/HunterLive/CityOrder.luau`): a break shakes its part of the city by 36 (E) to 84 (S), a cleared Gate takes 9 to 32 back, and by itself a street goes from chaos to calm in about twelve minutes. Streets that are given up in a life don't.
- **A Gate in the walked city that you leave to others** (LEAVE IT on its card, `CityOrder.leave`): the same chances as in the life. When nobody goes it holds another 42 to 70 seconds, and one of rank C or more spreads 35% of the time. Somebody you know near it dies 18% of the time at most (30% in the life, where there's a call first), never a child, never while you mourn, and never when Hunters held the street. Closing the card is no answer and costs nothing.

## Old saves

Nothing is taken away. Gear, stars, enchants, mastery and upgrades stay. Numbers on screen are smaller, and monsters were set against the smaller numbers. A weapon that asks for more than its owner has keeps at least 30% of its own power; the Build page says what is missing. Build points are there to spend from the first login, from the Hunter Level already earned.

## How moves play

A move has a **shape** (a cone, a dash, a rain) and, for most of them, a **play**: what it asks of the hand. The first plays are in `src/shared/Hunter/MovePlay.luau`, the rest in parts beside it (`PlaysBlades`, `PlaysMagic` to `PlaysMagic8`, `PlaysSongs`, `PlaysBloom` and so on, all of them below); `src/shared/Hunter/MovePlays.luau` and each part's own `moves` say which move has which (`split_ground = "called lines held"`: the play, its form, what it also does to a foe). The server does them in `src/server/HunterLive/Plays.luau`, the client draws them in `src/client/PlayFx.luau`.

- A play shares out the move's own damage. Played well it comes to about 1.0 to 1.3 of it, played badly to less; it has no multiplier of its own and goes through the same groups and ceiling as everything else. A move that also heals or guards does half.
- **The same-play measure** (`MovePlay.apart`): the behaviour, then its form, its timing, what it asks, what it does to a foe, what it does for you. Two moves of one behaviour that differ in fewer than two of the rest play alike.
- Of two alike moves on one key the lesser is an **earlier form**: it leaves the list once the better can be used, unless it's on the bar.
- No form has more than twelve moves over the whole game (Mend, a healing one, still has fifteen). Of two alike and equally strong a path's own move stays, not the weapon's.
- `lune run tests/move_play_check` casts every form on the live server and holds the rule; `lune run tests/play_fx_check` draws what the server sent.

### Healing, songs, holy light, whom you call, and craft

Every one of these 56 moves is something you do: aim it, catch it, stand in it, pass it on, time it. Whoever it helps sees it on themselves (a green ring and what they got). Alone each still gives: the healer mends, or a light fights for them. A play that shares out its healing itself (`mercy = true` in its row) gives about 0.6 of the move's healing if you just press it and 1.3 if you play it well; `heals`, `guards`, `healMul` and `guardMul` in a row are what it may give at all. The packs are `Hunter/PlaysMagic4` and what it joins (`PlaysBloom`, `PlaysSongs`, `PlaysHosts`, `PlaysHoly`, `PlaysCraft`, `PlaysWard`), each with a half on the server and one on the client. Played scenes with what each must do: `lune run tests/magic_play_check "lantern,sun"`.

| Kind | Move (key) | Play and form | What you do |
|---|---|---|---|
| Healing | First Aid (Q) | `poise wrap` | Stand still: each turn mends more. Walk and it tears. |
|  | Helping Wind (E) | `windrun pass` | Run past friends: they run and mend. Press: one long leap. |
|  | Mending Line (R) | `lifeline chain` | Hold it on somebody: it runs on. Friends mend, foes burn. |
|  | Clear Mind (T) | `pace breath` | Press as each ring shuts: a deep breath mends you all. |
|  | Barrier (T) | `dome keepout` | A dome that throws foes out. Press: it bursts outward. |
|  | Mercy Seal (E) | `mercy seal` | A foe fights for you, and its blows mend. Press: it breaks. |
|  | Regeneration (R) | `rewind wounds` | What you just lost flows back. Press: all at once. |
|  | Radiant Burst (R) | `harvest burst` | Each foe hit leaves a spark. Walk through it, or call them. |
| What grows | Bloom Burst (Q) | `bed again` | A bed of flowers. Each new one sets off all that stand. |
|  | Grove Road (E) | `grove road` | A road takes you along, and mends friends. Press: it blooms. |
|  | Spring Comes Again (G) | `season year` | Winter, thaw, spring: held, washed off, and all of you mend. |
|  | The World in Bloom (G) | `bud world` | A great bud drinks from foes and your blows. Press: it opens. |
|  | The Forest Wakes (G) | `forest wake` | Press for each of three trees. Between them the ground wakes. |
|  | Breath of Spring (G) | `gale breath` | Breathe in, hold it, press: a gale of petals mends all. |
|  | Second Chance (G) | `second chance` | Whoever would fall is back at their light instead. Once. |
|  | Second Life (G) | `chalice font` | Your blows fill a great cup. Press: it pours over all. |
| Songs | Lullaby (R) | `lull song` | Hold and sing them to sleep. A sleeper takes far more. |
|  | Keeper's Round (Q) | `pace round` | Six notes. Press on the beat: each strikes twice. |
|  | Resonance (R) | `note carry` | It jumps on, louder each time. Press: all it touched ring. |
|  | Shatter Note (R) | `note glass` | Hold; let go as the two rings meet, and glass shatters. |
|  | Chorus Call (Q) | `note answer` | Each foe answers with a line to you, through all between. |
|  | Echoing Round (E) | `note ride` | Three leaps. Every place you landed rings again each time. |
|  | The Ringing Street (R) | `street ring` | Each step rings and mends. Every fourth rings them all. |
|  | Hymn of Return (G) | `peal hymn` | A great bell strikes three times: all you lost comes back. |
| Whom you call | Knight Call (R) | `squire knight` | A knight strikes with your skills. Press: he leaps where you aim. |
|  | Guardian of Spring (E) | `squire warden` | A tree takes three blows for you. Press: its roots mend. |
|  | The Great Stag (G) | `squire stag` | A giant stag charges. Press to wheel it, four times. |
|  | The Wild Court (G) | `squire court` | Four beasts, a press each: gather, stomp, dive, charge. |
|  | Vanguard Riders (E) | `march riders` | Riders drive foes into one heap. Press to ride along. |
|  | The Host Marches (G) | `march column` | Eight walk before you and shield you. Press: they charge. |
|  | The Marching Host (G), Host Horn (R) | `march waves` | Rank after rank marches where you aim. Press: all at once. |
|  | Banner of Hosts (G) | `march banner` | Each blow brings a knight to your banner. Press: all charge. |
| Holy light | Sanctum Field (R) | `lantern stand` | Walk under it: it mends, and your blows burn. Press: it bursts. |
|  | Noonfall (R) | `sun noon` | A sun follows your aim, hotter all the time. Press: it falls. |
|  | Daybreak Over the City (G) | `sun dawn` | The sun comes up over the field. Press at noon. |
|  | Dawn Hymn (T) | `sun hymn` | It grows while you don't strike. Your first blow sends it. |
|  | Grace (G) | `grace wings` | Under these wings nobody falls. Press: they beat once. |
|  | Rebirth (G) | `rebirth seed` | Wait inside the seed, then rise. The longer, the more. |
|  | Evergreen Sanctum (G) | `orchard grove` | Fruit turns gold: walk to one. Press: it all falls. |
|  | Lantern Road (E) | `lantern road` | Lanterns behind you. Walk through one to take its light. |
| Craft: every Hunter can learn these | Blink (E) | `heels nick` | Gone, and there. A blow in that moment hits air. |
|  | Swift Feet (E) | `heels far` | The farther you run, the harder your next blow. |
|  | Mana Armor (T) | `poise skin` | Blows cost MP, not Health. Press: it bursts off you. |
|  | Challenge (R) | `poise dare` | All come at you. The lower your Health, the harder you hit back. |
|  | Unhurried (T) | `poise calm` | Stand still: stone grows over you. Press: it flies off. |
|  | Mana Barrier (T) | `dome bubble` | A friend is safe in it, a foe is shut in. Press: one more. |
|  | Masterwork (G) | `pace forge` | Three hammer strokes on the beat, then the master blow. |
|  | Shift Worker's Pace (T) | `pace walk` | Keep walking and your wounds close. Press: rest. |
| What stands before others | Standing Order (T) | `poise front` | A wall that turns with you. Press: it runs forward. |
|  | Rounds (T) | `street rounds` | Pass friends to heal, foes to burn. Press: all at once. |
|  | Signature (G) | `signature three` | Your last three skills strike once more, then all of it. |
|  | Rain Canopy (G) | `dome rain` | Under the rain blows are soft. Press: it sweeps foes out. |
|  | Dew Wand Clear Light (T) | `chalice dew` | Drops gather while nobody hits you. Press: they heal. |
|  | Feather Fan Sanctum (G) | `dome feathers` | Each blow takes a feather, and it flies back. Press: all fly. |
|  | Moon Mirror Bright Bonk (Q) | `mercy flash` | Dazzle a foe: its next blow heals you. |
|  | Parasol Sanctum (G) | `dome parasol` | It catches what falls on you. Press: it flies out. |
|  | Light Vessel Bright Bonk (Q) | `chalice cup` | Your blows fill a cup. Press: drink it, or pour it out. |

A move that also heals (the touch `mends`, or any that heals as it goes off) mends you, the players within 22 studs and the party's own Hunters there.

**The healer of your party** (`server/HunterLive/Allies.luau`). In a fight one heal gives 6 to 8% of somebody's Health (`Allies.HEAL`, by rank) every 4 seconds, or three quarters of that to everybody within 28 studs every 6.4; whoever is worst off is always among them. When a hall is cleared they come to the worst off, hold their hands out and mend, and the next heal is ready after 45% of its wait (`Allies.CALM`), till everybody is over 85%. In three Gates each of 150 seconds a typical Fighter's party got back, of what it lost: rank C 73% before, 80% now; rank A 66% before, 81% now (the Fighter alone in rank A: 51% before, 72% now). Test: `lune run tests/npc_healer_check`.

**No toy twice in one kit.** Inside one class, family, subclass or craft no two moves of fighters, tanks, assassins and healers play the same way, on any key. The healers' last ones: Sun Shower (`paint rain`: light falls along a line you draw), Pulse of Light (`stormeye calm`), Life Wave (`windwall front`), Calm Water (`dome rain`), Steady Heart (`pace breath`), Radiant Judgement (`sun noon`), Song of the City (`street ring`: keys as wide as the street, with pipes), Dawn Ray (`lifeline chain`), Exorcism (`kneel decree`: six on their knees), Green Mend (`garden light`), Saint's Garden (`orchard grove`). The two newest forms are theirs: Timberfall (`timber fall`: a great tree, three chops or blows, and it falls where you aim) and the Tower Shield's Moving Fortress (`dome fortress`: walls and towers that walk with you, take blows and fly outward). `tools/bench/plain_moves.luau` lists moves without a play; there are none.

At most 12 moves have one form over the whole game (some older ones have more), and within one Hunter's reach no two moves on a key play alike. What a party member needs to know of a play (is it for close by, for a crowd, for somebody hurt, does it move foes) is a line in `Moves.WANT`, `server/HunterLive/AllyMoves`; without `moves = true` one that moves foes would pull yours away (`lune run tests/npc_moves_check 2`).

<!-- plays: lune run tools/bench/plays_table.luau -->
### Every play

208 plays, 473 forms in use, 2056 moves, 0 of them plain. A form's own words are in its file (`Hunter/<part>.luau`: `words`); the server does it in `server/HunterLive/<part>.luau` (`MovePlay`: `Plays.luau`), the client draws it in `client/PlayFx…`.

**`MovePlay`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| anchor | Snap back | burst 10, line 10, mend 9 |
| banner | Banner | mercy 8, might 8, shelter 12 |
| boomerang | Out and back | straight 9, twin 10, wide 11 |
| bounce | Bouncing | foes 12, ground 8, home 8 |
| brand | Mark and cash in | doom 12, spreads 12, stacks 9 |
| called | Called strikes | bolts 8, lines 12, stones 11 |
| charge | Hold to charge | cut 5, quake 12, shot 12 |
| decoy | Decoy | burst 6, dummy 5 |
| drain | Drain | all 9, leash 7 |
| echo | Delayed copies | chorus 8, mirror 10, shade 11 |
| facing | Changes with your step | blade 11, shot 12 |
| fence | Fence | posts 11, triangle 11 |
| flow | Goes again | behind 9, three 9 |
| focus | Changes with Focus | blade 11, bolt 10 |
| form_class | In the form | arrow 1, doors 1, light 1, skydown 1, skyline 1, stand 1 |
| form_reign | The crown, awake | anvil 1, bastion 1, bloom 1, choir 1, codex 1, dawn 1, edges 1, furnace 1, horizon 1, host 1, mountain 1, sky 1, storm 1, tide 1, veil 1, venoms 1, wilds 1, winter 1 |
| gates | Two doors | pair 6 |
| height | Changes in the air | slam 10, volley 12 |
| hook | Hook | from 11, swing 8, to 6 |
| hush | Held breath | still 12 |
| inout | In, then out | self 9, spot 10 |
| lend | Send it | friend 7, spot 12 |
| link | Shared wounds | web 11 |
| lives | Blows that miss | answer 12, plates 12 |
| lob | Lobbed | cluster 12, high 9, skip 7 |
| loose | Circle, then loose | one 12, out 12, rain 9 |
| pack | Command them | blast 4, guard 11, hunt 9 |
| plant | Plant, then set off | deep 12, fan 12, ground 9 |
| pulse | On the beat | columns 12, rings 11 |
| reign_anvil | The heat | chains 1, quake 1, ringing 1, shoulder 1, unbending 1 |
| reign_anvil_crown | The world on the anvil | world 1 |
| reign_bastion | The debt | chains 1, charge 1, edge 1, halo 1, roof 1 |
| reign_bastion_crown | Every debt paid | city 1 |
| reign_bloom | Living roots | bark 1, bound 1, grove 1, road 1, seed 1 |
| reign_bloom_crown | The district in bloom | city 1 |
| reign_choir | On the beat | chord 1, chorus 1, heroes 1, note 1, step 1 |
| reign_choir_crown | The whole choir | all 1 |
| reign_codex | A shape of stars | line 1, margin 1, seal 1, turn 1, volley 1 |
| reign_codex_crown | The last page | page 1 |
| reign_dawn | The sun | beams 1, chains 1, halo 1, ray 1, step 1 |
| reign_dawn_crown | The sun over the city | noon 1 |
| reign_edges | Standing blades | bow 1, cuts 1, line 1, prison 1, steps 1 |
| reign_edges_crown | Every blade at once | verdict 1 |
| reign_furnace | Walking fires | cage 1, embers 1, heart 1, needle 1, wings 1 |
| reign_furnace_crown | The furnace opens | furnace 1 |
| reign_horizon | The long breath | eye 1, leap 1, past 1, pin 1, rain 1 |
| reign_horizon_crown | Arrows over the city | over 1 |
| reign_host | The host | banner 1, call 1, charge 1, horn 1, line 1 |
| reign_host_crown | Every banner raised | banners 1 |
| reign_mountain | Standing stones | cliff 1, fist 1, range 1, shackles 1, throne 1 |
| reign_mountain_crown | The mountain comes | peak 1 |
| reign_sky | Never still | blade 1, bonds 1, spiral 1, tailwind 1, walk 1 |
| reign_sky_crown | The sky comes down | fall 1 |
| reign_storm | Two charges | coil 1, heads 1, pole 1, road 1, spark 1 |
| reign_storm_crown | When the sky breaks | sky 1 |
| reign_tide | The tide | dome 1, maelstrom 1, prison 1, ride 1, undertow 1 |
| reign_tide_crown | The flood | flood 1 |
| reign_veil | Unheard | cut 1, gag 1, hush 1, through 1, unseen 1 |
| reign_veil_crown | The silent night | night 1 |
| reign_venoms | The mix | blood 1, coils 1, garden 1, stings 1, waltz 1 |
| reign_venoms_crown | The withering | wither 1 |
| reign_wilds | Hunger | beast 1, claw 1, pounce 1, prey 1, roar 1 |
| reign_wilds_crown | The rampage | rampage 1 |
| reign_winter | Held winter | coffin 1, mantle 1, reaper 1, road 1, whiteout 1 |
| reign_winter_crown | One long winter | winter 1 |
| ride | Ride it | bull 9, wave 11 |
| riposte | Counter | cut 8, store 10, vanish 7 |
| roller | Rolls on | boulder 11, tide 11, wheel 10 |
| seize | Grab | shield 8, slam 12, throw 9 |
| shatter | Wall you can break | front 11, march 10, ring 11 |
| shell | Shell | burst 10, mend 14 |
| skyfall | Up, and down | dive 11, volley 12 |
| split | Splitting | behind 9, burst 10, fork 12 |
| stance | Stance | blast 8, echo 11, leech 6, wave 11 |
| string | Three presses | cuts 7, steps 8, thrusts 9 |
| swap | Swap places | double 10, foe 11 |
| sweep | Turns with you | beam 9, breath 9, wheel 7 |
| tether | Tether | drag 12, leash 9, pair 10 |
| trail | Leaves a trail | fire 10, seeds 11 |
| trap | Trap | foot 12, row 10, snare 9 |
| turret | Turret | bolt 12, lantern 12, spray 10 |
| veil | Slip under | burrow 7, smoke 9 |
| vow | Pay for it | blood 7, stand 5 |

**`PlaysBlades`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| arsenal | Four weapons | four 6, last 5 |
| boost | A leg up | up 7 |
| bowl | Knocked flying | one 6, row 5 |
| callback | Called back | fan 7, one 8, ring 11 |
| carry | Carried off | drop 11, gather 10, ram 10 |
| catch | Thrown and caught | axe 8, spear 8 |
| copycat | What they did to you | blow 8 |
| dance | To the beat | blows 12, steps 7 |
| dodger | From where you dodged | cut 10, double 4, spark 8 |
| finish | The weakest first | fall 6, reap 6 |
| giant | What stands behind them | fist 10, leap 7 |
| grown | Grown huge | blade 10, shield 9 |
| heat | Hotter each time | jabs 9, stomps 9 |
| juggle | Kept in the air | blade 5, kick 3, rise 8 |
| kickable | Struck by your own blows | bell 8, crystal 3, slab 10 |
| maypole | Whirled round | post 5, you 10 |
| opening | An opening | back 7, sides 11 |
| pincer | From both sides | pincer 8 |
| pins | Nailed down | pins 12 |
| relay | There and back | pass 7 |
| ringed | Shut in | crowd 8, duel 6 |
| seesaw | See-saw | self 8, slab 8 |
| sheathe | Unseen cuts | around 7, one 7, path 11 |
| slide | Low slide | rise 11, trip 11 |
| spring | Wound spring | blows 10, hurt 7 |
| standoff | Who moves first | draw 7, many 8 |
| stowaway | In its shadow | shadow 8, smoke 4 |
| stride | Every step | bloom 8, frost 6, stomp 10 |
| thread | Wire | loop 7, wire 8 |
| vault | Over its head | across 9, off 10, over 6 |
| windup | Wound by walking | run 10, turn 9 |

**`PlaysBloom`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| bed | Beds of flowers | again 1 |
| bud | One great bud | world 1 |
| chalice | The cup | cup 1, dew 1, font 1 |
| forest | Three trees | wake 1 |
| gale | One great breath | breath 1 |
| grove | A road of flowers | road 1 |
| season | The year goes by | year 1 |
| second | Back to where you stood | chance 1 |

**`PlaysCraft`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| heels | Quick heels | far 1, nick 1 |

**`PlaysHoly`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| grace | Wings over you all | wings 1 |
| lantern | Lanterns | road 1, stand 1 |
| orchard | An orchard | grove 2 |
| rebirth | A seed of light | seed 1 |
| sun | The sun | dawn 2, hymn 1, noon 2 |

**`PlaysHosts`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| march | They march | banner 1, column 2, riders 4, waves 3 |
| squire | At your side | court 1, knight 2, stag 1, warden 1 |

**`PlaysMagic`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| bond | Tied to a friend | fetch 0, give 2, share 1, step 1 |
| garden | It grows | coals 1, frost 3, light 4, vines 1 |
| guided | Steer it | bird 3, comet 3, pillar 2, swarm 1 |
| locks | Mark them | darts 5, hands 1, stars 2, stitch 3 |
| longshot | From far off | far 2, lane 4, still 2 |
| paint | Draw it | burst 2, rain 3, river 2, wall 2 |

**`PlaysMagic2`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| figure | Draw a shape | fall 1, lines 3 |
| glide | In the air | kite 3, wings 3 |
| halves | Two halves | seed 3, sunmoon 2, tide 3 |
| poles | Between two | fold 1, iron 3, silk 1, storm 1 |
| prelude | Before the next | free 3, twice 1, wide 1 |
| triad | Three over you | elements 1, songs 1 |

**`PlaysMagic3`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| burnin | Burn through | stare 4 |
| catcher | Caught, and thrown back | gust 2, hand 1 |
| cell | Shut in | crystal 3, ice 1, water 1 |
| current | A stream | lash 3, road 3 |
| overhead | It hangs there | arrow 7, rock 3, stone 3, weight 6 |
| phase | Out of the world | walk 3 |
| pitfall | The floor gives way | crack 3, mire 2, well 2 |
| scissor | They close | chord 5 |
| stormeye | The calm in the middle | arrows 7, calm 8, fire 2 |
| upturn | Up, then down | all 2, drop 1, wind 2 |
| weather | A cloud | fog 3, thunder 2 |

**`PlaysMagic4`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| dome | A dome | bubble 1, feathers 1, fortress 1, keepout 1, parasol 1, rain 2 |
| harvest | Gather the light | burst 1 |
| lifeline | Hold the line | chain 2 |
| mercy | Mercy | flash 1, seal 1 |
| pace | In time with it | breath 2, forge 1, round 1, walk 1 |
| poise | Stand still for it | calm 1, dare 2, front 2, skin 1, wrap 1 |
| rewind | As it was | wounds 1 |
| windrun | Run past them | pass 1 |

**`PlaysMagic5`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| bundle | Tied together | cord 2 |
| circler | Round and round | ring 5 |
| crossing | Where they cross | notes 4 |
| kindle | Set alight | ball 2 |
| kneel | On your knees | decree 3 |
| shove | Push and pull | push 4 |
| taps | Tap, tap, all of them | rod 3 |
| tread | At a run | boom 3, lances 7 |
| turnover | A glass of sand | glass 2 |
| weakspot | A weak spot shows | eye 1 |

**`PlaysMagic6`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| arcway | Eight leaps, one roof | vault 1 |
| cyclone | A storm you steer | drag 1 |
| encore | Your last three again | book 1 |
| flights | As many as you can loose | arrows 5 |
| orbits | Stars round you | orrery 2 |
| overcast | A sky you load | skies 1 |
| prism | Seven colours | fan 2 |
| sunrise | The sun comes up | dawn 1 |
| swallow | It swallows, and gives back | point 1 |
| toll | A bell that tolls | bell 1 |
| windwall | A wall of wind | front 5 |

**`PlaysMagic7`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| circles | Three circles behind you | behind 1 |
| flood | The water rises | drain 1 |
| icepeak | Up on the ice | slides 1 |
| liverod | It strikes you, and leaps on | storm 1 |
| pools | Pools that join | join 1 |
| rink | On thin ice | skate 1 |
| runes | One sets off the next | chain 1 |
| whiteout | A storm that freezes | drift 1 |

**`PlaysMagic8`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| bellows | Pump the bellows | pump 1 |
| constellation | Drawn from star to star | draw 1 |
| gusts | You lead the wind | turn 1 |
| horizon | Once round the world | crosses 1 |
| icecrown | A crown that closes | closes 1 |
| leafpage | A page as big as a house | falls 1 |
| mountain | A mountain | falls 1 |
| ninth | Eight, and the ninth | spear 1 |
| skycrack | The sky cracks | shards 1 |
| spearline | Between you and the spear | between 1 |
| twinsuns | Two suns | meet 1 |
| whitesky | Whoever moves is struck | movers 1 |

**`PlaysSongs`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| lull | Sung to sleep | song 1 |
| note | One note | answer 1, carry 1, glass 1, ride 1 |
| peal | The great bell | hymn 1 |
| street | Where you walk | ring 2, rounds 1 |

**`PlaysTimber`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| timber | Timber | fall 1 |

**`PlaysWard`**

| Play | What it is | Its forms, and how many moves have each |
|---|---|---|
| signature | All that you are | three 1 |
<!-- /plays -->

## Changing it

Change a number in `Scaling.luau` or `Attributes.luau`, run `tests/scaling_check` and `tests/build_check`. Do not multiply damage anywhere else: add to a group. In `server/HunterLive/init.luau`, `hurt(..., edge)` takes a sum of shares for the moment, and `PW.unit(life, kind, { training, rise, moment })` the rest.

## How often a story is played

A card you play (a talk, a clock, your own hands: docs/CONTENT_GUIDE.md) is a moment, and moments keep apart. Sixty lives, `lune run tests/tales_check 32 700` and `28 900`:

| Part of a life | Moments in it | One every |
|---|---|---|
| childhood, 5 to 12 | 1.5 | 5.4 years |
| school, 13 to 21 | 2.1 | 4.3 years |
| 22 to 35 | 2.8 | 5.0 years |
| 36 to 55 | 3.6 | 5.6 years |
| from 56 on | 2.7 | 7.8 years |

Nobody goes through a part of life without one. Half of them come within four years of the last, nine in ten within nine. Two years running happens only for a farewell (1 of 515). A card about the family still comes in 35 to 38 % of the years, and one card in 8.5 is one that glows.

The knobs: `Tales.SLOTS` (when a story can begin), `Tales.APART` (years between two moments: 2 as a child and at school, 4 up to 58, then 2), `StreetTales.REST` (years between two in the street). `tests/tales_check 32` fails outside 1.8 to 3.2 in the school years, one every 3.9 to 6.2 years after them, or under 34 % for the family.

## The Arch Monarch's form (December 30)

The owner: "the arch monarch mode needs to be stronger and mor eimpressive". The aim: 2 to 2.5 times what the class's own
crown does in its form, a minute long. Level 700 (where it opens), typical gear, one S Gate's boss that stands still.

| Damage a second | no form | own crown | Arch before | Arch now |
|---|---|---|---|---|
| Fighter | 75k | 108k | 202k | 245k |
| Mage | 79k | 112k | 176k | 255k |
| Healer | 69k | 94k | 146k | 210k |
| Tanker | 53k | 76k | 148k | about 200k |
| Ranger | 76k | 107k | 167k | 259k |
| Assassin | 61k | 106k | 106k | about 200k |

- 60 seconds (it was 50 with its coming). The gauge is full again after about 40 seconds of a fight, a Tanker's after 70: nothing of that changed.
- Half of a blow gets through, 1.5% of full Health comes back a second, and the wings shut round them once in each form.
- What it means for a Fighter, seconds with every blow landing (own crown, before, now): an S Gate's boss 15, 8, 6; a boss of the Measure 38 to 54, 20 to 29, 17 to 24; its last Gate 117, 62, 51; the invasion's Monarch alone 58, 31, 26; Old Bellows on a quiet day 157, 83, 69; a world boss alone 224, 119, 98.
- Only the ordinary S Gate's boss falls in seconds, and it did before.
- Knobs: `ArchMonarch.POWER` (its moves; `tests/arch_check` 4 keeps each under its share of a boss), `CUT` and `VOLLEY` (the wings), `STAND` (what it holds), `FORM.by` (does little past 1.8: `Scaling`'s `moment` flattens there).

## The Leveler (January 1)

They play by other rules (docs/LEVELER.md): XP by what was hard, walls, a point with every level, and Overcome, a group of its own in
`Scaling` (`own`: knee 35%, room 25%). Blows against another Hunter of the same level and gear: 0.98 up to level 40, 1.10 at 130,
1.23 at 300, 1.42 at 700, 1.60 at 1000. Knobs: `Leveler.FELT` (how points bend) and `Leveler.OVER`; `tests/leveler_path_check 7` holds them.
THE SYSTEM's heir has up to 20% more on every blow (2% a step, 1% a form; half of it on Health), in the same group, once all of the
path is walked: `Authority.STEP_SHARE`, `FORM_SHARE`. A Monarch loses nothing by it.
