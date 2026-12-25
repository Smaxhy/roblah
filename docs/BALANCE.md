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

One blow also has a **ceiling** by rank (`Scaling.CEILING`): it bends from there and can never reach twice it. How much of the ceiling a blow has goes by its kind (`Scaling.WEIGHT`): a plain one 0.4, Q and E 0.5, R and T 0.65, an ultimate 1.7.

**No single hit of an A-rank passes 100,000.** An A-rank's ultimate has 1.1 of the ceiling, and whatever is stacked (SSS+, a form lent, buffs, a broken boss) it stops at 99,000 (`Scaling.RANKED_MOST`). `scaling_check` casts every move an A-rank can put on the bar, on the live server, with all of that on, and fails if one goes over. Without those two numbers the hardest was 181,000.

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
| The biggest hit of a perfect A-rank build | under 100,000 | 99,000, whatever is stacked |
| A perfect S-rank Monarch | well past it | 415,000 |
| Trash at an even rank | 3 to 6 blows | 2.9 to 4.9 |
| An elite | 10 to 20 blows | 10.2 to 19.0 |
| A boss of your rank, alone, a normal player: Easy | 45 to 75 seconds, won 95% | 45 to 79 seconds, won 100% |
| Medium | 60 to 100 seconds, 85% | 61 to 95 seconds, 95 to 100% |
| Hard | 80 to 130 seconds, 70% | 81 to 125 seconds, 68 to 95% |
| One rank over, alone, on Hard, in good hands | a struggle | won 44% |
| Two ranks over | lost | won 0% |
| A rank over the Gate, alone | won | 100%, in 50 seconds at the longest |
| Two typical Hunters, one rank over, on Hard | won | 86 to 100% |
| A new Hunter's first three Gates | almost always | the worst class and Gate 98% |
| Heavy blows woven in | worth it with every weapon | +13% (axes) to +19% (odachi) damage a second |
| A boss out in the world, five Hunters of its rank | 5 to 8 minutes, a quarter less below Extreme | 5.3 to 5.8 minutes |
| The same boss, alone | nearly impossible | won 0% |

## A Gate is as strong as it is

Nothing in a Gate, in the streets or in an arc gets Health or damage because the Hunter in front of it has better gear, better stats or a higher level. What a monster has comes from four things, read as its room opens, and then it stays:

1. the Gate's **rank** (`RAID_HP`, `RAID_DMG`, `BOSS.hp`, `BOSS.dmg`)
2. the **kind** of Gate (High-Danger, double, Red, a Gate above S, a class trial)
3. the **difficulty** of the hardest player inside (`Spec.luau` `difficulties.<id>.foe`, `Scaling.EASE`)
4. how many **real players** opened the room: each one after the first adds 50% to a boss's Health and 40% to everybody else's (`BOSS.party`, `PARTY`). They all hit 10% harder for each other player, up to 30% (`TOGETHER`). The Gate card says both.

Nobody's coming, falling or leaving changes what stands in a room already. Somebody on a harder difficulty who comes in while the boss is up joins the Gate as it is, with its loot.

A class trial and a Gate above S are written once and are the same for everyone (`Scaling.setFor`). `lune run tests/scale_fixed_check` walks a badly dressed Hunter and a perfect build 54 times as strong into the same Gate, on the live server.

**A class trial** is won about every other time by an earned build (three quarters of everything: a good S weapon forged halfway, a full kit) in skilled hands, at the difficulty it opens on: the S+ trial on Medium, the two after it on Hard. The S+ trial on Hard is harder again. A usual Hunter's build almost never gets through, and somebody who only mashes never. `tests/class_trial_odds` plays them; its `fit` finds a trial's Health and blows.

**A companion** at a player's side goes by that player's own blow, not by its rank (`Scaling.beside`): 18 to 36% of what they do beside a typical Fighter, one a rank over included (`tests/ally_share_check`).

## Difficulty

A boss on Easy, Medium and Hard is set for a **normal player**, alone: middling gear, 60% of blows land, half of the marks are dodged. Before, most of that player's fights at their own rank were lost, and on Hard all of them.

| | Easy | Medium | Hard | Extreme |
|---|---|---|---|---|
| The most of a full bar one blow takes | 35% | 45% | 60% | 28% (E) to 58% (S) |
| Open and standing still after a big move | 3.5 s | 3 s | 3 s | 2 s, still swinging |
| Longer warning | +20% | +10% | +5% | - |
| Its own arm while a mark falls | down | down | down | swings |
| Phases, E to S | 2 to 3 | 4 | 4 | 3 to 6 |

**A change of phase** is a moment on Easy, Medium and Hard (`Scaling.PHASE`): no blow takes a Gate's own boss past the next one. While its scene runs, and a second and a half after it, nothing reaches it at all, and it shows: a pale light round its body, its bar dimmed. Then it stands open for 3 seconds. So a very strong build still sees every phase and is paid for the wait, and nothing is taken from its weapon for it.

From a full bar nobody falls in under four seconds, except on Extreme. **Extreme** has fixed numbers of its own: 2.7 times Medium's base Health and 1.6 times its blows, before what `BossCunning` adds. It is meant for good hands or great gear.

The table is `tests/scaling_check normal` with three sets of stats and the same gear: stats let lie (half of a usual life's), usual, and trained (1.8 times). Seconds a win takes, and wins in a hundred:

| Easy | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | 211 s, 52 | **70 s, 100** | 179 s, 74 | **61 s, 100** | 160 s, 82 | **46 s, 100** |
| D | 162 s, 33 | **75 s, 100** | 132 s, 55 | **59 s, 100** | 117 s, 57 | **46 s, 100** |
| C | 151 s, 34 | **78 s, 100** | 118 s, 50 | **60 s, 100** | 109 s, 55 | **47 s, 100** |
| B | 181 s, 22 | **83 s, 100** | 167 s, 56 | **60 s, 100** | 156 s, 58 | **48 s, 100** |
| A | 233 s, 5 | **97 s, 100** | 168 s, 50 | **61 s, 100** | 153 s, 53 | **48 s, 100** |
| S | 208 s, 17 | **105 s, 100** | 122 s, 72 | **62 s, 100** | 119 s, 71 | **50 s, 100** |

| Medium | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | 247 s, 1 | **91 s, 100** | 196 s, 13 | **78 s, 100** | 172 s, 18 | **59 s, 100** |
| D | 175 s, 1 | **98 s, 81** | 147 s, 7 | **77 s, 96** | 142 s, 5 | **60 s, 100** |
| C | 177 s, 5 | **99 s, 84** | 142 s, 14 | **79 s, 98** | 132 s, 14 | **64 s, 100** |
| B | 207 s, 12 | **107 s, 90** | 185 s, 15 | **79 s, 100** | 192 s, 11 | **66 s, 100** |
| A | lost every time | **130 s, 70** | 218 s, 1 | **80 s, 100** | 189 s, 6 | **65 s, 100** |
| S | lost every time | **133 s, 67** | 145 s, 22 | **79 s, 100** | 153 s, 16 | **67 s, 100** |

| Hard | Stats let lie: before | now | Usual stats: before | now | Trained: before | now |
|---|---|---|---|---|---|---|
| E | lost every time | **118 s, 91** | lost every time | **102 s, 95** | lost every time | **79 s, 100** |
| D | lost every time | **122 s, 45** | lost every time | **100 s, 70** | lost every time | **79 s, 90** |
| C | lost every time | **134 s, 43** | lost every time | **105 s, 74** | lost every time | **84 s, 91** |
| B | lost every time | **138 s, 36** | lost every time | **102 s, 76** | lost every time | **83 s, 95** |
| A | lost every time | **163 s, 25** | lost every time | **105 s, 79** | lost every time | **84 s, 95** |
| S | lost every time | **172 s, 11** | lost every time | **101 s, 67** | lost every time | **86 s, 90** |

**Extreme**, usual stats and gear unless it says otherwise:

| Boss of your rank | Won |
|---|---|
| Ordinary play | 3 to 8% |
| Reading nearly every mark | 47 to 56% |
| The same with the best gear | 93 to 100% |
| A rank over the Gate, ordinary play | 73 to 97% |
| Two, one a Healer, ordinary play | 10 to 62% |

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
| E | weak | 14 | 16 (+14%) | 14 | 16 (+14%) | 12 |
| E | typical | 15 | 18 (+20%) | 15 | 17 (+13%) | 13 |
| E | perfect | 67 | 67 (+0%) | 71 | 81 (+14%) | 53 |
| D | weak | 30 | 35 (+17%) | 29 | 34 (+17%) | 27 |
| D | typical | 36 | 41 (+14%) | 37 | 42 (+14%) | 34 |
| D | perfect | 167 | 167 (+0%) | 186 | 215 (+16%) | 147 |
| C | weak | 78 | 89 (+14%) | 80 | 91 (+14%) | 67 |
| C | typical | 101 | 114 (+13%) | 99 | 112 (+13%) | 83 |
| C | perfect | 384 | 384 (+0%) | 529 | 612 (+16%) | 443 |
| B | weak | 211 | 240 (+14%) | 214 | 242 (+13%) | 164 |
| B | typical | 296 | 326 (+10%) | 318 | 374 (+18%) | 254 |
| B | perfect | 830 | 830 (+0%) | 1,368 | 1,565 (+14%) | 1,144 |
| A | weak | 574 | 643 (+12%) | 616 | 713 (+16%) | 499 |
| A | typical | 851 | 902 (+6%) | 939 | 1,117 (+19%) | 782 |
| A | perfect | 1,686 | 1,691 (+0%) | 3,331 | 3,850 (+16%) | 2,830 |
| S | weak | 1,608 | 1,774 (+10%) | 1,754 | 2,074 (+18%) | 1,422 |
| S | typical | 2,261 | 2,334 (+3%) | 2,879 | 3,408 (+18%) | 2,330 |
| S | perfect | 8,546 | 8,581 (+0%) | 20,391 | 23,658 (+16%) | 18,186 |

Before, a weapon counted up to a cap a perfect one had long passed, so levels did nothing for the builds that cared most.

## Bosses out in the world

A world boss, the lord of an island, an invasion's generals and the voice behind them, and the Hunt's quarry share one rule (`Scaling.OPEN`, `WorkKit.fit`). Their Health is a time: about six and a half minutes for five typical Hunters of the boss's rank, four for ten or more. It counts who starts the fight: everyone standing there when it comes and everyone who strikes it in its first 40 seconds (an NPC squad is half a Hunter; a Hunter under the boss's rank counts for what the rank is worth). Then it is fixed. It is never set for fewer than four, or two for one of an invasion's three generals. **A quarter less** of the Health and of the blows (`EASE_CROWD`), raid bosses in Gates too, unless somebody who plays on Extreme started it. Time limits: 13 minutes for a world boss and the last fight of the invasion, 20 for the Hunt, 25 for an invasion, 50 for an island.

**An island** is written for a prepared crew (forged S weapons, a class upgrade: about three times a typical S-rank). Twelve like that take it a little more than every other time, about one in three with somebody on Extreme there; twelve typical S-ranks almost never (`tests/island_hard_check`).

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
| Fighter | E | typical | 15 | 24 | 28 | 21 | 43 | 186 | 77% | 4.4 |
| Fighter | E | best | 97 | 212 | 381 | 291 | 373 | 300 | 53% | 2.6 |
| Fighter | D | typical | 37 | 61 | 97 | 110 | 195 | 310 | 77% | 4.9 |
| Fighter | D | best | 257 | 566 | 660 | 1,188 | 2,497 | 467 | 50% | 3.0 |
| Fighter | C | typical | 116 | 190 | 363 | 531 | 102 | 553 | 73% | 4.5 |
| Fighter | C | best | 709 | 1,650 | 3,535 | 5,462 | 1,462 | 852 | 47% | 3.5 |
| Fighter | B | typical | 382 | 624 | 943 | 1,898 | 2,755 | 1,116 | 59% | 4.1 |
| Fighter | B | best | 1,799 | 4,348 | 5,903 | 15,733 | 17,891 | 1,557 | 45% | 3.9 |
| Fighter | B | best, S+ | 2,369 | 5,727 | 6,649 | 18,494 | 4,820 | 1,595 | 42% | 3.6 |
| Fighter | A | typical | 1,146 | 1,936 | 7,689 | 8,100 | 10,917 | 1,903 | 53% | 4.2 |
| Fighter | A | best | 4,591 | 11,225 | 28,310 | 36,246 | 61,029 | 2,536 | 41% | 4.5 |
| Fighter | A | best, SS+ | 7,491 | 18,316 | 46,225 | 0 | 82,415 | 2,632 | 33% | 3.9 |
| Fighter | S | typical | 3,539 | 5,981 | 10,956 | 32,668 | 45,075 | 3,653 | 46% | 4.2 |
| Fighter | S | best | 13,213 | 32,303 | 50,957 | 132,039 | 231,964 | 4,773 | 37% | 4.5 |
| Fighter | S | best, SSS+ | 27,206 | 66,513 | 156,935 | 186,755 | 19,937 | 5,008 | 30% | 3.5 |
| Mage | E | typical | 11 | 18 | 24 | 40 | 51 | 169 | 82% | 5.6 |
| Mage | E | best | 101 | 211 | 352 | 325 | 838 | 190 | 62% | 2.5 |
| Mage | D | typical | 36 | 58 | 131 | 94 | 245 | 279 | 82% | 5.1 |
| Mage | D | best | 267 | 589 | 1,511 | 500 | 926 | 319 | 57% | 2.8 |
| Mage | C | typical | 137 | 220 | 379 | 683 | 1,006 | 399 | 79% | 3.8 |
| Mage | C | best | 783 | 1,823 | 4,865 | 4,015 | 8,639 | 531 | 53% | 3.2 |
| Mage | B | typical | 413 | 661 | 1,858 | 2,104 | 3,507 | 815 | 70% | 3.8 |
| Mage | B | best | 1,805 | 4,389 | 10,370 | 14,371 | 6,463 | 931 | 51% | 3.7 |
| Mage | B | best, S+ | 3,318 | 8,066 | 14,397 | 18,379 | 30,952 | 1,065 | 50% | 2.5 |
| Mage | A | typical | 1,339 | 2,182 | 7,249 | 14,291 | 15,593 | 1,404 | 64% | 3.8 |
| Mage | A | best | 5,158 | 12,773 | 16,981 | 42,860 | 65,860 | 1,641 | 47% | 4.1 |
| Mage | A | best, SS+ | 8,039 | 19,907 | 20,396 | 56,571 | 179,618 | 2,065 | 43% | 3.7 |
| Mage | S | typical | 4,106 | 6,693 | 22,324 | 43,513 | 44,237 | 2,783 | 56% | 3.7 |
| Mage | S | best | 14,121 | 34,969 | 93,335 | 147,728 | 190,810 | 3,328 | 46% | 4.3 |
| Mage | S | best, SSS+ | 28,869 | 71,487 | 27,004 | 35,395 | 329,984 | 4,331 | 37% | 3.3 |
| Assassin | E | typical | 15 | 24 | 19 | 32 | 56 | 169 | 82% | 4.3 |
| Assassin | E | best | 101 | 226 | 204 | 258 | 658 | 203 | 63% | 2.6 |
| Assassin | D | typical | 39 | 62 | 146 | 140 | 141 | 279 | 82% | 4.8 |
| Assassin | D | best | 278 | 655 | 1,416 | 2,099 | 2,115 | 330 | 59% | 3.1 |
| Assassin | C | typical | 117 | 191 | 374 | 564 | 0 | 412 | 78% | 4.5 |
| Assassin | C | best | 743 | 1,814 | 3,513 | 5,843 | 0 | 567 | 55% | 3.5 |
| Assassin | B | typical | 387 | 631 | 1,072 | 2,367 | 2,842 | 873 | 67% | 4.0 |
| Assassin | B | best | 1,862 | 4,554 | 2,010 | 15,737 | 4,514 | 985 | 53% | 3.9 |
| Assassin | B | best, S+ | 2,627 | 6,423 | 2,408 | 19,732 | 26,275 | 1,127 | 51% | 3.4 |
| Assassin | A | typical | 1,186 | 1,933 | 6,645 | 13,618 | 10,855 | 1,507 | 62% | 4.3 |
| Assassin | A | best | 5,062 | 12,395 | 37,032 | 45,139 | 62,854 | 1,729 | 49% | 4.2 |
| Assassin | A | best, SS+ | 7,835 | 19,185 | 50,550 | 62,822 | 162,832 | 2,129 | 43% | 3.9 |
| Assassin | S | typical | 3,750 | 6,338 | 10,065 | 32,597 | 57,881 | 2,961 | 53% | 4.3 |
| Assassin | S | best | 15,949 | 39,176 | 54,390 | 140,764 | 212,703 | 3,488 | 47% | 3.9 |
| Assassin | S | best, SSS+ | 28,737 | 70,586 | 180,063 | 221,055 | 205,152 | 4,396 | 36% | 3.3 |
| Tanker | E | typical | 16 | 25 | 23 | 0 | 0 | 222 | 71% | 4.1 |
| Tanker | E | best | 124 | 260 | 207 | 190 | 0 | 310 | 40% | 1.6 |
| Tanker | D | typical | 46 | 73 | 74 | 51 | 71 | 401 | 57% | 4.0 |
| Tanker | D | best | 326 | 681 | 602 | 1,030 | 972 | 535 | 36% | 1.9 |
| Tanker | C | typical | 137 | 220 | 250 | 353 | 672 | 718 | 51% | 3.8 |
| Tanker | C | best | 920 | 2,096 | 3,037 | 1,031 | 6,900 | 917 | 31% | 2.2 |
| Tanker | B | typical | 423 | 676 | 936 | 1,938 | 587 | 1,383 | 38% | 3.7 |
| Tanker | B | best | 2,320 | 5,531 | 4,820 | 11,497 | 4,967 | 1,633 | 32% | 2.5 |
| Tanker | B | best, S+ | 3,073 | 7,326 | 10,938 | 17,479 | 4,208 | 1,663 | 29% | 2.3 |
| Tanker | A | typical | 1,419 | 2,270 | 2,720 | 10,189 | 8,283 | 2,279 | 39% | 3.4 |
| Tanker | A | best | 5,813 | 14,140 | 19,704 | 39,764 | 18,828 | 2,616 | 28% | 3.1 |
| Tanker | A | best, SS+ | 9,622 | 23,404 | 37,962 | 51,722 | 93,046 | 2,700 | 25% | 2.6 |
| Tanker | S | typical | 4,508 | 7,213 | 8,770 | 20,213 | 30,098 | 4,351 | 32% | 3.3 |
| Tanker | S | best | 16,604 | 40,387 | 89,289 | 25,875 | 121,137 | 4,894 | 24% | 3.1 |
| Tanker | S | best, SSS+ | 34,932 | 84,963 | 0 | 19,016 | 273,940 | 5,094 | 24% | 2.5 |
| Ranger | E | typical | 14 | 22 | 24 | 36 | 40 | 169 | 82% | 4.6 |
| Ranger | E | best | 96 | 200 | 328 | 180 | 400 | 224 | 71% | 2.6 |
| Ranger | D | typical | 36 | 59 | 62 | 179 | 219 | 279 | 82% | 5.1 |
| Ranger | D | best | 254 | 537 | 573 | 2,366 | 1,070 | 391 | 66% | 3.0 |
| Ranger | C | typical | 111 | 182 | 556 | 640 | 1,165 | 462 | 84% | 4.7 |
| Ranger | C | best | 681 | 1,590 | 4,189 | 1,861 | 7,488 | 646 | 63% | 3.5 |
| Ranger | B | typical | 375 | 612 | 816 | 2,049 | 2,904 | 906 | 74% | 4.3 |
| Ranger | B | best | 1,775 | 4,264 | 5,742 | 2,964 | 21,828 | 1,076 | 61% | 3.9 |
| Ranger | B | best, S+ | 2,342 | 5,625 | 5,379 | 15,116 | 20,364 | 1,223 | 60% | 3.6 |
| Ranger | A | typical | 1,084 | 1,767 | 5,924 | 11,475 | 7,316 | 1,635 | 68% | 4.7 |
| Ranger | A | best | 4,443 | 10,826 | 27,209 | 41,453 | 52,009 | 1,977 | 58% | 4.6 |
| Ranger | A | best, SS+ | 7,309 | 17,811 | 42,730 | 42,736 | 71,580 | 2,254 | 54% | 3.9 |
| Ranger | S | typical | 3,447 | 5,826 | 24,173 | 30,071 | 36,190 | 3,203 | 59% | 4.6 |
| Ranger | S | best | 12,961 | 31,737 | 80,000 | 123,191 | 148,473 | 3,905 | 56% | 4.6 |
| Ranger | S | best, SSS+ | 26,851 | 65,751 | 146,150 | 108,528 | 352,563 | 4,524 | 46% | 3.5 |
| Healer | E | typical | 15 | 24 | 10 | 0 | 0 | 169 | 82% | 4.3 |
| Healer | E | best | 105 | 219 | 85 | 0 | 0 | 218 | 66% | 2.1 |
| Healer | D | typical | 37 | 59 | 91 | 139 | 69 | 279 | 82% | 5.0 |
| Healer | D | best | 283 | 597 | 624 | 971 | 482 | 388 | 60% | 2.3 |
| Healer | C | typical | 102 | 164 | 446 | 454 | 528 | 479 | 70% | 5.2 |
| Healer | C | best | 768 | 1,749 | 3,185 | 5,067 | 4,910 | 675 | 51% | 2.8 |
| Healer | B | typical | 312 | 499 | 681 | 0 | 1,142 | 976 | 65% | 5.0 |
| Healer | B | best | 1,934 | 4,611 | 5,748 | 0 | 12,143 | 1,179 | 50% | 3.1 |
| Healer | B | best, S+ | 2,566 | 6,117 | 8,054 | 15,666 | 4,721 | 1,298 | 49% | 2.9 |
| Healer | A | typical | 1,118 | 1,788 | 4,006 | 4,118 | 0 | 1,579 | 60% | 4.4 |
| Healer | A | best | 5,092 | 12,385 | 17,394 | 31,454 | 0 | 2,027 | 48% | 3.7 |
| Healer | A | best, SS+ | 8,447 | 20,546 | 41,670 | 51,207 | 7,409 | 2,288 | 43% | 3.1 |
| Healer | S | typical | 3,411 | 5,458 | 12,479 | 39,343 | 32,780 | 3,253 | 52% | 4.4 |
| Healer | S | best | 14,657 | 35,650 | 86,406 | 135,204 | 39,619 | 3,963 | 46% | 3.7 |
| Healer | S | best, SSS+ | 31,080 | 75,595 | 154,869 | 201,117 | 0 | 4,555 | 36% | 2.9 |

Q, R and the ultimate are everything that one cast did to one foe, burns and every tick of a field included; 0 is a heal, a guard or a mark. A single hit is what the ceiling holds.

"Trash: blows" is how many plain blows an ordinary monster of the same rank takes, alone in the Gate.

### By Hunter Level (a typical S-rank Fighter, same gear)

| Level | A blow | Ultimate | Health |
|---|---|---|---|
| 1 | 1,829 | 0 | 2,669 |
| 50 | 2,446 | 49,166 | 2,725 |
| 100 | 2,849 | 36,742 | 3,063 |
| 200 | 3,412 | 62,399 | 3,608 |
| 400 | 3,541 | 45,100 | 3,666 |
| 700 | 3,541 | 45,100 | 3,788 |
| 1,000 | 3,541 | 45,100 | 3,888 |

## Monsters

- **Their own numbers** (`Hunter/Monsters`) are multiplied by `SOFT_HP` and `SOFT_DMG` by rank, wherever they stand.
- **A walked raid** adds `RAID_HP` and `RAID_DMG`. An elite has 3.5 times a fighter's Health, a mid-boss 11, a boss `BOSS.hp` (66 at E to 83 at S on Extreme, a third to a half of that below it), set so a fair fight is about as long at every rank. A boss counts as a boss of its Gate's rank whatever body it wears (`BOSS.kind`), and it can be reached from as far off as its body is thick, by every weapon.
- **Raid bosses** (`Dungeon.luau` `RAID_BOSS`; 8% of B Gates, 16% of A, 24% of S) have 2.2 times the Health and shrug off 60% of what one Hunter alone does to them. They only come for two or more players.
- **The first Gates** (`Scaling.FIRST`): a new Hunter's first seven, E and D only, start at a third of the Health and half the blows and climb to normal. The Association's sparring construct has 40% of a boss's Health.
- **One blow** can take at most 28% (E) to 58% (S) of a full Health bar (`ONE_BLOW`), and less on Easy, Medium and Hard. The one mark that may take more is Extreme's killing string.
- A boss **enrages** after 4.2 (E) to 5.3 (S) minutes, later than a fair fight usually takes.

## Old saves

Nothing is taken away. Gear, stars, enchants, mastery and upgrades stay. Numbers on screen are smaller, and monsters were set against the smaller numbers. A weapon that asks for more than its owner has keeps at least 30% of its own power; the Build page says what is missing. Build points are there to spend from the first login, from the Hunter Level already earned.

## How moves play

A move has a **shape** (a cone, a dash, a rain) and, for most of them, a **play**: what it asks of the hand. 43 plays in 112 forms are in `src/shared/Hunter/MovePlay.luau`; `src/shared/Hunter/MovePlays.luau` says which move has which (`split_ground = "called lines held"`: the play, its form, what it also does to a foe). The server does them in `src/server/HunterLive/Plays.luau`, the client draws them in `src/client/PlayFx.luau`.

- A play shares out the move's own damage. Played well it comes to about 1.0 to 1.3 of it, played badly to less; it has no multiplier of its own and goes through the same groups and ceiling as everything else. A move that also heals or guards does half.
- **The same-play measure** (`MovePlay.apart`): the behaviour, then its form, its timing, what it asks, what it does to a foe, what it does for you. Two moves of one behaviour that differ in fewer than two of the rest play alike.
- Of two alike moves on one key the lesser is an **earlier form**: it leaves the list once the better can be used, unless it's on the bar.
- `lune run tests/move_play_check` casts every form on the live server and holds the rule; `lune run tests/play_fx_check` draws what the server sent.

## Changing it

Change a number in `Scaling.luau` or `Attributes.luau`, run `tests/scaling_check` and `tests/build_check`. Do not multiply damage anywhere else: add to a group. In `server/HunterLive/init.luau`, `hurt(..., edge)` takes a sum of shares for the moment, and `PW.unit(life, kind, { training, rise, moment })` the rest.
