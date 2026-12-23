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
blow   = unit x 1 / 1.1 / 1.3 / 1.8 along a chain, 2.6 for a heavy one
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
| A perfect S-rank Monarch | clearly over A | 149,232 |
| Trash at an even rank | 3 to 6 blows | 3.3 to 5.3 (a Healer's hand up to 7.4) |
| An elite | 12 to 20 blows | 11.5 to 18.7 |
| A boss of your rank, alone | 2.5 to 5 minutes | 2.2 to 5.0 minutes, won 91% of the time |
| One rank over, alone, typical | a struggle | won 0%; by someone who reads almost every mark 91%; with the best gear 78% |
| Two ranks over | usually lost | won 0% |
| A perfect build against a boss of its rank | still a fight | at least 55 seconds |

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
| Fighter | E | typical | 16 | 26 | 35 | 22 | 29 | 186 | 77% | 4.0 |
| Fighter | E | best | 102 | 223 | 375 | 258 | 327 | 300 | 53% | 2.4 |
| Fighter | D | typical | 38 | 62 | 175 | 83 | 142 | 310 | 77% | 4.8 |
| Fighter | D | best | 307 | 676 | 858 | 1,110 | 1,398 | 467 | 50% | 2.5 |
| Fighter | C | typical | 124 | 202 | 386 | 512 | 1,253 | 553 | 73% | 4.3 |
| Fighter | C | best | 587 | 1,365 | 2,662 | 0 | 6,308 | 852 | 47% | 3.6 |
| Fighter | B | typical | 365 | 596 | 770 | 1,490 | 1,617 | 1,116 | 59% | 4.3 |
| Fighter | B | best | 1,381 | 3,337 | 2,632 | 5,252 | 10,823 | 1,557 | 45% | 4.0 |
| Fighter | B | best, S+ | 1,668 | 4,031 | 10,215 | 10,294 | 3,895 | 1,595 | 42% | 3.9 |
| Fighter | A | typical | 1,043 | 1,763 | 5,572 | 0 | 7,881 | 1,903 | 53% | 4.7 |
| Fighter | A | best | 2,813 | 6,877 | 16,874 | 0 | 31,472 | 2,536 | 41% | 5.2 |
| Fighter | A | best, SS+ | 4,590 | 11,223 | 25,505 | 0 | 49,477 | 2,632 | 33% | 4.4 |
| Fighter | S | typical | 2,834 | 4,789 | 22,043 | 19,016 | 41,414 | 3,653 | 46% | 5.2 |
| Fighter | S | best | 6,582 | 16,092 | 31,678 | 54,859 | 93,199 | 4,773 | 37% | 6.0 |
| Fighter | S | best, SSS+ | 13,553 | 33,134 | 64,722 | 72,071 | 149,232 | 5,008 | 30% | 4.6 |
| Mage | E | typical | 14 | 22 | 25 | 29 | 55 | 169 | 82% | 4.6 |
| Mage | E | best | 100 | 210 | 168 | 364 | 427 | 190 | 62% | 2.4 |
| Mage | D | typical | 36 | 58 | 58 | 157 | 411 | 279 | 82% | 5.1 |
| Mage | D | best | 252 | 556 | 674 | 789 | 3,415 | 319 | 57% | 2.9 |
| Mage | C | typical | 140 | 224 | 249 | 833 | 1,666 | 399 | 79% | 3.8 |
| Mage | C | best | 620 | 1,442 | 2,022 | 2,501 | 5,901 | 531 | 53% | 3.5 |
| Mage | B | typical | 402 | 643 | 786 | 2,045 | 4,507 | 815 | 70% | 3.9 |
| Mage | B | best | 1,502 | 3,652 | 2,409 | 8,910 | 14,051 | 931 | 51% | 3.5 |
| Mage | B | best, S+ | 2,114 | 5,138 | 3,188 | 14,675 | 11,651 | 1,065 | 50% | 3.1 |
| Mage | A | typical | 1,166 | 1,901 | 5,265 | 0 | 10,629 | 1,404 | 64% | 4.4 |
| Mage | A | best | 2,293 | 5,679 | 18,673 | 17,015 | 24,865 | 1,641 | 47% | 6.5 |
| Mage | A | best, SS+ | 4,611 | 11,418 | 24,747 | 34,316 | 0 | 2,065 | 43% | 4.4 |
| Mage | S | typical | 3,055 | 4,979 | 13,848 | 30,466 | 82,328 | 2,783 | 56% | 4.9 |
| Mage | S | best | 10,798 | 26,740 | 43,806 | 75,639 | 275,075 | 3,328 | 46% | 3.7 |
| Mage | S | best, SSS+ | 16,452 | 40,739 | 59,982 | 85,488 | 0 | 4,331 | 37% | 3.8 |
| Assassin | E | typical | 18 | 30 | 26 | 24 | 32 | 169 | 82% | 3.5 |
| Assassin | E | best | 124 | 277 | 152 | 112 | 230 | 203 | 63% | 2.1 |
| Assassin | D | typical | 44 | 70 | 66 | 0 | 0 | 279 | 82% | 4.2 |
| Assassin | D | best | 370 | 873 | 1,285 | 0 | 0 | 330 | 59% | 2.1 |
| Assassin | C | typical | 139 | 226 | 403 | 389 | 0 | 412 | 78% | 3.8 |
| Assassin | C | best | 821 | 2,005 | 3,087 | 5,024 | 0 | 567 | 55% | 2.7 |
| Assassin | B | typical | 423 | 690 | 1,009 | 747 | 3,373 | 873 | 67% | 3.7 |
| Assassin | B | best | 1,735 | 4,241 | 2,651 | 3,578 | 21,976 | 985 | 53% | 3.3 |
| Assassin | B | best, S+ | 2,083 | 5,092 | 6,644 | 11,784 | 21,288 | 1,127 | 51% | 3.1 |
| Assassin | A | typical | 1,268 | 2,066 | 8,747 | 13,372 | 5,478 | 1,507 | 62% | 4.1 |
| Assassin | A | best | 3,157 | 7,732 | 22,920 | 25,216 | 24,318 | 1,729 | 49% | 4.8 |
| Assassin | A | best, SS+ | 5,180 | 12,685 | 24,790 | 29,016 | 186,051 | 2,129 | 43% | 3.9 |
| Assassin | S | typical | 3,424 | 5,786 | 14,322 | 18,819 | 64,026 | 2,961 | 53% | 4.6 |
| Assassin | S | best | 8,316 | 20,427 | 44,650 | 58,949 | 191,768 | 3,488 | 47% | 4.9 |
| Assassin | S | best, SSS+ | 13,775 | 33,835 | 85,076 | 400,949 | 124,320 | 4,396 | 36% | 4.5 |
| Tanker | E | typical | 14 | 22 | 26 | 0 | 13 | 222 | 71% | 4.7 |
| Tanker | E | best | 87 | 182 | 150 | 0 | 70 | 310 | 40% | 2.2 |
| Tanker | D | typical | 33 | 53 | 71 | 110 | 0 | 401 | 57% | 5.6 |
| Tanker | D | best | 216 | 452 | 644 | 542 | 0 | 535 | 36% | 2.7 |
| Tanker | C | typical | 103 | 164 | 306 | 0 | 629 | 718 | 51% | 5.1 |
| Tanker | C | best | 510 | 1,161 | 1,341 | 0 | 2,370 | 917 | 31% | 3.4 |
| Tanker | B | typical | 343 | 548 | 1,237 | 499 | 0 | 1,383 | 38% | 4.5 |
| Tanker | B | best | 1,224 | 2,917 | 2,556 | 1,605 | 0 | 1,633 | 32% | 3.7 |
| Tanker | B | best, S+ | 1,448 | 3,453 | 6,241 | 6,181 | 0 | 1,663 | 29% | 3.9 |
| Tanker | A | typical | 930 | 1,489 | 4,651 | 7,394 | 2,461 | 2,279 | 39% | 5.2 |
| Tanker | A | best | 2,195 | 5,339 | 16,303 | 12,101 | 5,683 | 2,645 | 27% | 5.6 |
| Tanker | A | best, SS+ | 3,976 | 9,672 | 22,331 | 17,445 | 83,905 | 2,720 | 25% | 4.6 |
| Tanker | S | typical | 2,586 | 4,138 | 12,598 | 16,473 | 37,339 | 4,351 | 32% | 5.7 |
| Tanker | S | best | 5,541 | 13,478 | 26,006 | 39,462 | 49,810 | 4,942 | 24% | 5.9 |
| Tanker | S | best, SSS+ | 13,006 | 31,633 | 54,868 | 232,588 | 119,604 | 5,122 | 24% | 4.6 |
| Ranger | E | typical | 15 | 24 | 23 | 53 | 70 | 169 | 82% | 4.3 |
| Ranger | E | best | 95 | 198 | 143 | 544 | 750 | 224 | 71% | 2.5 |
| Ranger | D | typical | 36 | 59 | 187 | 67 | 115 | 279 | 82% | 5.1 |
| Ranger | D | best | 263 | 554 | 1,095 | 1,150 | 716 | 391 | 66% | 2.9 |
| Ranger | C | typical | 114 | 185 | 454 | 789 | 1,302 | 462 | 84% | 4.7 |
| Ranger | C | best | 585 | 1,367 | 3,869 | 0 | 0 | 646 | 63% | 3.6 |
| Ranger | B | typical | 343 | 560 | 1,414 | 3,311 | 5,185 | 906 | 74% | 4.6 |
| Ranger | B | best | 1,330 | 3,194 | 7,076 | 18,932 | 25,058 | 1,076 | 61% | 4.1 |
| Ranger | B | best, S+ | 1,755 | 4,215 | 5,766 | 33,782 | 16,940 | 1,223 | 60% | 3.7 |
| Ranger | A | typical | 971 | 1,582 | 5,563 | 15,075 | 0 | 1,635 | 68% | 5.4 |
| Ranger | A | best | 2,674 | 6,517 | 14,853 | 31,935 | 0 | 1,872 | 58% | 5.3 |
| Ranger | A | best, SS+ | 4,031 | 9,821 | 21,330 | 88,631 | 12,381 | 2,209 | 54% | 5.1 |
| Ranger | S | typical | 2,635 | 4,454 | 24,785 | 15,771 | 46,088 | 3,203 | 59% | 5.9 |
| Ranger | S | best | 6,312 | 15,456 | 44,124 | 57,206 | 92,120 | 3,746 | 56% | 6.2 |
| Ranger | S | best, SSS+ | 14,236 | 34,859 | 92,430 | 70,560 | 139,008 | 4,480 | 46% | 4.4 |
| Healer | E | typical | 11 | 18 | 26 | 0 | 26 | 169 | 82% | 5.6 |
| Healer | E | best | 74 | 154 | 156 | 0 | 204 | 218 | 66% | 2.8 |
| Healer | D | typical | 30 | 48 | 49 | 135 | 57 | 279 | 82% | 6.2 |
| Healer | D | best | 189 | 399 | 468 | 726 | 352 | 388 | 60% | 3.4 |
| Healer | C | typical | 74 | 118 | 375 | 560 | 620 | 479 | 70% | 7.2 |
| Healer | C | best | 496 | 1,129 | 3,465 | 1,952 | 2,748 | 675 | 51% | 3.6 |
| Healer | B | typical | 253 | 404 | 1,292 | 0 | 1,110 | 976 | 65% | 6.2 |
| Healer | B | best | 1,026 | 2,447 | 6,484 | 0 | 6,438 | 1,179 | 50% | 4.5 |
| Healer | B | best, S+ | 1,216 | 2,900 | 8,995 | 0 | 14,595 | 1,298 | 49% | 4.8 |
| Healer | A | typical | 811 | 1,298 | 4,315 | 7,096 | 0 | 1,579 | 60% | 6.0 |
| Healer | A | best | 1,928 | 4,690 | 18,162 | 19,230 | 0 | 2,027 | 48% | 6.7 |
| Healer | A | best, SS+ | 3,580 | 8,708 | 24,766 | 17,465 | 167,753 | 2,288 | 43% | 5.4 |
| Healer | S | typical | 1,797 | 2,876 | 11,506 | 18,479 | 43,117 | 3,253 | 52% | 8.3 |
| Healer | S | best | 4,754 | 11,564 | 37,093 | 45,649 | 92,295 | 3,963 | 46% | 7.4 |
| Healer | S | best, SSS+ | 10,081 | 24,520 | 30,090 | 88,771 | 0 | 4,555 | 36% | 6.2 |

Q, R and the ultimate are everything that one cast did to one foe, burns and every tick of a field included; 0 is a heal, a guard or a mark. A single hit is what the ceiling holds.

"Trash: blows" is how many plain blows an ordinary monster of the same rank takes, alone in the Gate, after its answer to that Hunter's strength.

### By Hunter Level (a typical S-rank Fighter, same gear)

| Level | A blow | Ultimate | Health |
|---|---|---|---|
| 1 | 1,850 | 0 | 2,669 |
| 50 | 2,088 | 34,044 | 2,725 |
| 100 | 2,431 | 35,973 | 3,063 |
| 200 | 2,732 | 40,546 | 3,608 |
| 400 | 2,835 | 41,438 | 3,666 |
| 700 | 2,835 | 41,438 | 3,788 |
| 1,000 | 2,835 | 41,438 | 3,888 |

## Monsters

- **Their own numbers** (`Hunter/Monsters`) are multiplied by `SOFT_HP` and `SOFT_DMG` by rank, wherever they stand.
- **A walked raid** adds `RAID_HP` and `RAID_DMG`. An elite has 3.5 times a fighter's Health, a mid-boss 11, a boss 41 (E) to 66 (S).
- **Alone** from C up: a little harder. Each rank a Gate stands over you, a little more on top of the rank itself. Each extra Hunter adds a third to the pack's Health; a second Hunter doubles the boss, each one after adds six tenths.
- **Pressure** (`Scaling.PRESSURE`): how far the party's median Hunter is ahead of a typical one of that rank. A fifth ahead changes nothing. Past that, Health follows lead^0.8 and blows lead^0.3, up to a lead of six. So stronger gear is always felt, a perfect build still fights, and an S-rank still walks through a C-rank Gate.
- **One blow** can take at most 28% (E) to 58% (S) of a full Health bar (`ONE_BLOW`). Nobody falls from full to one mistake; at S two are enough.
- A boss **enrages** after 3.5 (E) to 5.2 (S) minutes, later than a fair fight takes.

## Old saves

Nothing is taken away. Gear, stars, enchants, mastery and upgrades stay. Numbers on screen are smaller, and monsters were set against the smaller numbers. A weapon that asks for more than its owner has keeps at least 30% of its own power; the Build page says what is missing. Build points are there to spend from the first login, from the Hunter Level already earned.

## Changing it

Change a number in `Scaling.luau` or `Attributes.luau`, run `tests/scaling_check` and `tests/build_check`. Do not multiply damage anywhere else: add to a group. In `server/HunterLive/init.luau`, `hurt(..., edge)` takes a sum of shares for the moment, and `PW.unit(life, kind, { training, rise, moment })` the rest.
