# Balance: one damage model

Every number a fight is made of comes from three files:

| File | What it holds |
|---|---|
| `src/shared/Hunter/Scaling.luau` | The maths and every knob: the groups and their soft caps, armour, Health, the ceiling, the monsters' curves, pressure, bosses. Plain numbers, no Roblox: the server uses it, a tooltip may too. |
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
| STAT | the weapon's letters x life, worn and build points | bends at 150 and 300 of a stat | - |
| GEAR | grade, stars, shine, weapon level, Keen, Infusion, scroll | 1.0 | +1.3 |
| TRAINING | class skills, stars, title, archetype, named build | 0.6 | +0.7 |
| RISE | the class upgrade, a move's mastery | 1.4 | +0.6 |
| MOMENT | auras, the upgraded form, rage, a full MP bar | 0.4 | +0.4 |
| TARGET | marked, broken, combos, backstab, finisher, Executioner, Bane, Gatebreaker | 0.5 | +0.7 |

One blow also has a **ceiling** by rank (`Scaling.CEILING`): it bends from there and can never reach twice it. An A-rank's is 46,000 (58,000 with SS+).

## Targets, and where they stand

| | Wanted | Now |
|---|---|---|
| The biggest hit of a perfect A-rank build | far under 100,000 | 49,477 |
| A perfect S-rank Monarch | clearly over A | 139,008 |
| Trash at an even rank | 3 to 6 blows | 3.4 to 5.4 (a Healer's hand up to 5.8) |
| An elite | 12 to 20 blows | 11.8 to 18.7 |
| A boss of your rank, alone | 2.5 to 5 minutes | 2.7 to 4.9 minutes, won 93% of the time |
| One rank over, alone, typical | a struggle | won 0%; by someone who reads almost every mark 14%; with the best gear 70% |
| Two ranks over | usually lost | won 0% |
| A perfect build against a boss of its rank | still a fight | at least 73 seconds |
| Two typical Hunters, one rank over | about half | won 63% |
| Three | a little more | won 78% |
| One, with the NPC Healer | a real chance | won 51% |
| A new Hunter's first three Gates | almost always | the worst class and Gate 92% |
| Heavy blows woven in | worth it with every weapon | +13% (axes) to +19% (odachi) damage a second |
| A class trial, by a build that earned it | can be won | 41% at the hardest |
| A boss out in the world, five Hunters of its rank | 5 to 8 minutes | 6.2 to 7.0 minutes, won 98% at the hardest |
| Ten Hunters or more | 3 to 5 minutes | 3.8 to 3.9 minutes |
| The same boss, alone | nearly impossible | won 0% |
| Its worst blow on a prepared Hunter | never from full to nothing | 40% of their Health |

## Bosses out in the world

A world boss, an island's lord, the swarm's queen, an invasion's generals and the voice behind them, and the Hunt's quarry share one rule (`Scaling.OPEN`, `WorkKit.fit`). Their Health is a time: about six and a half minutes for five typical Hunters of the boss's rank, four for ten or more. It counts who is really fighting (anyone whose blow landed in the last 30 seconds; an NPC squad is half a Hunter; a Hunter under the boss's rank counts for what they are worth) and goes up or down as they come and go, at the same share of Health left. It is never set for fewer than four, or two for one of an invasion's three generals. Time limits were raised to fit: 13 minutes for a world boss, an island's lord and the last fight of the invasion, 20 for the Hunt, 25 for Saltwind and for an invasion. The point a general stands on now wears down more slowly, or it would fall long before the general could.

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
| Fighter | E | typical | 15 | 24 | 35 | 22 | 40 | 186 | 77% | 4.4 |
| Fighter | E | best | 76 | 167 | 375 | 258 | 327 | 300 | 53% | 3.2 |
| Fighter | D | typical | 36 | 59 | 175 | 115 | 142 | 310 | 77% | 5.1 |
| Fighter | D | best | 192 | 423 | 858 | 646 | 813 | 467 | 50% | 3.9 |
| Fighter | C | typical | 118 | 192 | 386 | 512 | 910 | 553 | 73% | 4.5 |
| Fighter | C | best | 442 | 1,028 | 1,521 | 0 | 6,308 | 852 | 47% | 4.8 |
| Fighter | B | typical | 349 | 570 | 770 | 1,490 | 1,617 | 1,116 | 59% | 4.5 |
| Fighter | B | best | 954 | 2,306 | 4,869 | 8,866 | 5,856 | 1,557 | 45% | 5.7 |
| Fighter | B | best, S+ | 1,255 | 3,034 | 10,215 | 12,777 | 3,895 | 1,595 | 42% | 5.2 |
| Fighter | A | typical | 997 | 1,686 | 5,572 | 0 | 7,881 | 1,903 | 53% | 4.9 |
| Fighter | A | best | 1,944 | 4,754 | 16,874 | 0 | 19,149 | 2,536 | 41% | 7.5 |
| Fighter | A | best, SS+ | 3,172 | 7,754 | 25,505 | 0 | 49,477 | 2,632 | 33% | 6.4 |
| Fighter | S | typical | 2,632 | 4,448 | 22,043 | 19,016 | 41,414 | 3,653 | 46% | 5.6 |
| Fighter | S | best | 4,793 | 11,718 | 31,678 | 54,859 | 93,199 | 4,773 | 37% | 8.2 |
| Fighter | S | best, SSS+ | 9,868 | 24,125 | 64,722 | 87,621 | 122,595 | 5,008 | 30% | 6.3 |
| Mage | E | typical | 11 | 18 | 25 | 29 | 55 | 169 | 82% | 5.6 |
| Mage | E | best | 79 | 165 | 168 | 220 | 706 | 190 | 62% | 3.1 |
| Mage | D | typical | 36 | 57 | 95 | 157 | 317 | 279 | 82% | 5.2 |
| Mage | D | best | 200 | 440 | 674 | 789 | 2,107 | 319 | 57% | 3.7 |
| Mage | C | typical | 139 | 223 | 301 | 1,133 | 1,666 | 399 | 79% | 3.8 |
| Mage | C | best | 469 | 1,091 | 3,143 | 2,501 | 7,363 | 531 | 53% | 4.6 |
| Mage | B | typical | 401 | 642 | 1,348 | 2,045 | 4,507 | 815 | 70% | 3.9 |
| Mage | B | best | 1,101 | 2,677 | 8,284 | 9,520 | 14,194 | 931 | 51% | 4.8 |
| Mage | B | best, S+ | 1,530 | 3,719 | 8,490 | 13,798 | 16,848 | 1,065 | 50% | 4.3 |
| Mage | A | typical | 1,166 | 1,900 | 5,265 | 6,804 | 10,629 | 1,404 | 64% | 4.4 |
| Mage | A | best | 2,415 | 5,981 | 14,840 | 15,737 | 34,792 | 1,641 | 47% | 6.1 |
| Mage | A | best, SS+ | 3,404 | 8,430 | 24,747 | 34,316 | 0 | 2,065 | 43% | 6.0 |
| Mage | S | typical | 3,055 | 4,979 | 13,848 | 30,466 | 56,559 | 2,783 | 56% | 4.9 |
| Mage | S | best | 5,122 | 12,683 | 45,530 | 76,689 | 145,091 | 3,328 | 46% | 7.8 |
| Mage | S | best, SSS+ | 10,471 | 25,930 | 57,859 | 96,200 | 0 | 4,331 | 37% | 5.9 |
| Assassin | E | typical | 15 | 24 | 26 | 29 | 42 | 169 | 82% | 4.2 |
| Assassin | E | best | 79 | 177 | 152 | 135 | 401 | 203 | 63% | 3.3 |
| Assassin | D | typical | 37 | 60 | 79 | 0 | 0 | 279 | 82% | 5.0 |
| Assassin | D | best | 208 | 490 | 1,708 | 0 | 0 | 330 | 59% | 3.8 |
| Assassin | C | typical | 119 | 194 | 403 | 389 | 0 | 412 | 78% | 4.4 |
| Assassin | C | best | 462 | 1,129 | 3,458 | 3,425 | 0 | 567 | 55% | 4.8 |
| Assassin | B | typical | 354 | 577 | 887 | 1,014 | 2,457 | 873 | 67% | 4.4 |
| Assassin | B | best | 988 | 2,415 | 5,904 | 8,258 | 10,922 | 985 | 53% | 5.8 |
| Assassin | B | best, S+ | 1,302 | 3,184 | 4,356 | 10,588 | 16,223 | 1,127 | 51% | 5.0 |
| Assassin | A | typical | 1,032 | 1,683 | 8,747 | 9,786 | 6,812 | 1,507 | 62% | 5.1 |
| Assassin | A | best | 2,022 | 4,953 | 20,804 | 24,502 | 29,245 | 1,729 | 49% | 7.5 |
| Assassin | A | best, SS+ | 3,317 | 8,123 | 26,400 | 29,016 | 95,861 | 2,129 | 43% | 6.1 |
| Assassin | S | typical | 2,789 | 4,714 | 14,322 | 18,819 | 39,919 | 2,961 | 53% | 5.6 |
| Assassin | S | best | 5,031 | 12,357 | 34,734 | 58,949 | 108,831 | 3,488 | 47% | 8.1 |
| Assassin | S | best, SSS+ | 10,423 | 25,602 | 79,523 | 193,909 | 86,800 | 4,396 | 36% | 6.0 |
| Tanker | E | typical | 16 | 26 | 26 | 0 | 13 | 222 | 71% | 4.0 |
| Tanker | E | best | 98 | 206 | 150 | 0 | 70 | 310 | 40% | 2.0 |
| Tanker | D | typical | 47 | 75 | 71 | 90 | 0 | 401 | 57% | 3.9 |
| Tanker | D | best | 244 | 510 | 390 | 895 | 0 | 535 | 36% | 2.4 |
| Tanker | C | typical | 146 | 234 | 306 | 0 | 629 | 718 | 51% | 3.6 |
| Tanker | C | best | 573 | 1,305 | 1,341 | 0 | 0 | 917 | 31% | 3.0 |
| Tanker | B | typical | 411 | 658 | 910 | 499 | 0 | 1,383 | 38% | 3.8 |
| Tanker | B | best | 1,229 | 2,931 | 4,678 | 2,938 | 0 | 1,633 | 32% | 3.7 |
| Tanker | B | best, S+ | 1,628 | 3,883 | 8,888 | 12,518 | 0 | 1,663 | 29% | 3.5 |
| Tanker | A | typical | 1,320 | 2,113 | 4,651 | 5,437 | 2,461 | 2,279 | 39% | 3.7 |
| Tanker | A | best | 2,470 | 6,007 | 16,303 | 19,966 | 10,567 | 2,645 | 27% | 4.9 |
| Tanker | A | best, SS+ | 4,087 | 9,941 | 22,331 | 25,907 | 47,834 | 2,720 | 25% | 4.5 |
| Tanker | S | typical | 3,573 | 5,717 | 17,133 | 16,473 | 27,455 | 4,351 | 32% | 4.2 |
| Tanker | S | best | 6,041 | 14,693 | 26,006 | 39,462 | 78,139 | 4,942 | 24% | 5.4 |
| Tanker | S | best, SSS+ | 12,708 | 30,910 | 67,038 | 127,482 | 119,604 | 5,122 | 24% | 4.7 |
| Ranger | E | typical | 15 | 24 | 31 | 36 | 48 | 169 | 82% | 4.4 |
| Ranger | E | best | 75 | 157 | 236 | 315 | 400 | 224 | 71% | 3.2 |
| Ranger | D | typical | 36 | 58 | 187 | 101 | 192 | 279 | 82% | 5.2 |
| Ranger | D | best | 191 | 403 | 1,457 | 690 | 1,442 | 391 | 66% | 3.9 |
| Ranger | C | typical | 113 | 184 | 454 | 588 | 924 | 462 | 84% | 4.7 |
| Ranger | C | best | 423 | 989 | 2,010 | 0 | 2,376 | 646 | 63% | 4.9 |
| Ranger | B | typical | 343 | 559 | 1,414 | 2,440 | 3,424 | 906 | 74% | 4.6 |
| Ranger | B | best | 941 | 2,260 | 8,385 | 8,445 | 12,655 | 1,076 | 61% | 5.8 |
| Ranger | B | best, S+ | 1,242 | 2,984 | 8,640 | 17,544 | 12,600 | 1,223 | 60% | 5.3 |
| Ranger | A | typical | 944 | 1,539 | 4,037 | 11,265 | 0 | 1,635 | 68% | 5.6 |
| Ranger | A | best | 1,881 | 4,583 | 17,969 | 22,260 | 25,221 | 1,872 | 58% | 7.6 |
| Ranger | A | best, SS+ | 3,094 | 7,538 | 16,450 | 44,012 | 36,820 | 2,209 | 54% | 6.6 |
| Ranger | S | typical | 2,564 | 4,334 | 17,528 | 15,771 | 32,032 | 3,203 | 59% | 6.0 |
| Ranger | S | best | 4,700 | 11,510 | 33,802 | 43,650 | 64,120 | 3,746 | 56% | 8.3 |
| Ranger | S | best, SSS+ | 9,738 | 23,846 | 64,440 | 49,140 | 139,008 | 4,480 | 46% | 6.4 |
| Healer | E | typical | 14 | 22 | 26 | 0 | 19 | 169 | 82% | 4.6 |
| Healer | E | best | 74 | 154 | 257 | 0 | 123 | 218 | 66% | 2.8 |
| Healer | D | typical | 32 | 52 | 60 | 135 | 57 | 279 | 82% | 5.7 |
| Healer | D | best | 191 | 403 | 340 | 726 | 352 | 388 | 60% | 3.3 |
| Healer | C | typical | 93 | 149 | 375 | 560 | 456 | 479 | 70% | 5.7 |
| Healer | C | best | 430 | 980 | 3,465 | 1,952 | 2,748 | 675 | 51% | 4.2 |
| Healer | B | typical | 273 | 436 | 1,292 | 0 | 1,110 | 976 | 65% | 5.7 |
| Healer | B | best | 923 | 2,200 | 6,484 | 0 | 6,438 | 1,179 | 50% | 5.0 |
| Healer | B | best, S+ | 1,224 | 2,919 | 8,594 | 0 | 8,825 | 1,298 | 49% | 4.7 |
| Healer | A | typical | 876 | 1,401 | 4,315 | 5,218 | 0 | 1,579 | 60% | 5.6 |
| Healer | A | best | 1,940 | 4,720 | 9,081 | 19,230 | 0 | 2,027 | 48% | 6.7 |
| Healer | A | best, SS+ | 3,218 | 7,828 | 26,466 | 26,872 | 87,566 | 2,288 | 43% | 6.0 |
| Healer | S | typical | 2,284 | 3,654 | 11,506 | 18,479 | 43,117 | 3,253 | 52% | 6.5 |
| Healer | S | best | 4,785 | 11,639 | 22,301 | 45,649 | 92,295 | 3,963 | 46% | 7.3 |
| Healer | S | best, SSS+ | 10,146 | 24,678 | 49,209 | 88,771 | 0 | 4,555 | 36% | 6.1 |

Q, R and the ultimate are everything that one cast did to one foe, burns and every tick of a field included; 0 is a heal, a guard or a mark. A single hit is what the ceiling holds.

"Trash: blows" is how many plain blows an ordinary monster of the same rank takes, alone in the Gate, after its answer to that Hunter's strength.

### By Hunter Level (a typical S-rank Fighter, same gear)

| Level | A blow | Ultimate | Health |
|---|---|---|---|
| 1 | 1,449 | 0 | 2,669 |
| 50 | 1,939 | 34,044 | 2,725 |
| 100 | 2,258 | 35,973 | 3,063 |
| 200 | 2,538 | 40,546 | 3,608 |
| 400 | 2,634 | 58,478 | 3,666 |
| 700 | 2,634 | 58,478 | 3,788 |
| 1,000 | 2,634 | 41,438 | 3,888 |

## Monsters

- **Their own numbers** (`Hunter/Monsters`) are multiplied by `SOFT_HP` and `SOFT_DMG` by rank, wherever they stand.
- **A walked raid** adds `RAID_HP` and `RAID_DMG`. An elite has 3.5 times a fighter's Health, a mid-boss 11, a boss 52 (E) to 82 (A). A boss counts as a boss of its Gate's rank whatever body it wears (`BOSS.kind`).
- **Alone** from C up: a little harder. Each rank a Gate stands over you, a little more on top of the rank itself. Each extra Hunter adds a third to the pack's Health; a boss has 1.45 times as much for two, 1.85 for three, and so on (`BOSS.party`).
- **Underdogs** (`Scaling.UNDERDOG`): a Gate one rank over everyone in it, gone into with somebody (a friend, or the NPC Healer who joins a lone Hunter from D up), is easier than the rank alone would make it. Alone, or two ranks over, there is no help. The game says which it is on the way in.
- **The first Gates** (`Scaling.FIRST`): a new Hunter's first seven, E and D only, start at 40% of the Health and half the blows and climb to normal. The Association's sparring construct has 40% of a boss's Health.
- **Pressure** (`Scaling.PRESSURE`): how far the party's median Hunter is ahead of a typical one of that rank. A fifth ahead changes nothing. Past that, Health follows lead^0.8 and blows lead^0.3, up to a lead of six. So stronger gear is always felt, a perfect build still fights, and an S-rank still walks through a C-rank Gate.
- **One blow** can take at most 28% (E) to 58% (S) of a full Health bar (`ONE_BLOW`). Nobody falls from full to one mistake; at S two are enough.
- A boss **enrages** after 4.2 (E) to 5.3 (S) minutes, later than a fair fight usually takes.

## Old saves

Nothing is taken away. Gear, stars, enchants, mastery and upgrades stay. Numbers on screen are smaller, and monsters were set against the smaller numbers. A weapon that asks for more than its owner has keeps at least 30% of its own power; the Build page says what is missing. Build points are there to spend from the first login, from the Hunter Level already earned.

## Changing it

Change a number in `Scaling.luau` or `Attributes.luau`, run `tests/scaling_check` and `tests/build_check`. Do not multiply damage anywhere else: add to a group. In `server/HunterLive/init.luau`, `hurt(..., edge)` takes a sum of shares for the moment, and `PW.unit(life, kind, { training, rise, moment })` the rest.
