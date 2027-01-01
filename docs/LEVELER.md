# The Leveler and the Authority

Two ways to become the Leveler: Rank Day (about 1 life in 250, as before) and the fall of THE SYSTEM (1 Hunter in 10,000,
`Beneath/Config.INHERIT.chance`). Every Leveler plays by part A. Only those THE SYSTEM chose also walk part B.

## A. Other rules (`Hunter/Leveler`, `server/HunterLive/Leveler`, kept in `hlProg.lev`: this life's)

**Experience.** Other Hunters are paid for everything that falls. A Leveler is paid for what was hard.

| What fell, against your own rank | Another Hunter | A Leveler |
|---|---|---|
| two ranks under you, or more | all of it | a tenth |
| one rank under | all | a quarter |
| your own rank | all | six tenths |
| one over (or S+) | all | one and a half |
| two over (or SS+) | all | two and a quarter |
| three over (or SSS+) | all | three |

On top, when a Gate is won, for what nobody else would try (shares of everything that Gate paid, 150% at most):
a hall without being hit 6% (five at most), a boss before its time 20%, alone 20%, no potion 10%, not one blow from the boss 15%,
never hit at all 40%, won from under 15% Health 15%. And their own tasks. Crystals, cards and the Association's board are worth a
quarter. Measured on the live server, a B-rank in a B-rank Gate: another Hunter 1, a careless Leveler 0.75, one who plays it well
1.2; in a D-rank Gate 0.2; alone and unhurt in an A-rank one 3.4.

**The level.** No rank limits it, and it stands before a *wall*: at 50, 100, 200, 300, 450, 600 and 800 it stops until one hard
thing is done (two to choose from; they count from a little before it: a tenth of its level, 5 at least). XP earned at a wall isn't lost: half of it waits behind it,
up to three levels' worth. A broken wall gives 8 points and 40 more room for each stat; after the fourth there is no limit. It is
shown as "LEVEL 312, 4 of 7 walls down", with a pale white line.

**Stats.** One free point with *every* level, for ever (others: one in three after 100). The first 65% of the ordinary limit count in
full, what comes after bends (`Leveler.felt`): all of it helps, none of it runs away. And a line nobody else has, **Overcome**: what
you brought down that should have stopped you. It makes every blow, and your Health, a little more, and bends too. The stats page says
where each came from: your life, gear, points.

**Tasks.** Three a day, all three count by themselves; the one you choose pays half again as much. They are dealt by what this life
is: one of the class's own, one hard one, one way of going about it, by rank, never what yesterday's were, and a Hunter who was always
alone yesterday is asked to bring somebody. One a week, longer. Six *standing* ones with three steps each, for the whole life.

**Lives that were Levelers before this:** no level and no point is lost. Walls below their level count as broken, and Overcome starts
at what such a level usually has, less a third.

**How strong**, against another Hunter of the same level in the same gear (mean of the six classes, `tests/leveler_path_check 7`).
Bosses keep their own fixed strength; nothing of a Monarch was touched.

| Level, rank | 8 E | 20 D | 40 C | 130 B | 230 A | 300 S | 500 SS+ | 700 SSS+ | 1000 SSS+ |
|---|---|---|---|---|---|---|---|---|---|
| blows | 0.98 | 0.98 | 0.98 | 1.10 | 1.17 | 1.23 | 1.31 | 1.42 | 1.60 |
| Health | 1.00 | 0.99 | 0.99 | 1.01 | 1.04 | 1.04 | 1.02 | 1.00 | 1.02 |

Where: `client/UI/LevelerPanel` (the city's Class pages, last tab; the goal strip). Knobs: `Hunter/Leveler` GAP, FEATS, WALLS, FELT,
OVER, PAY. Checks: `tests/leveler_path_check`, `tests/leveler_ui_check`.

## B. The Authority (`Hunter/Authority`, `server/HunterLive/Authority`, kept in `profile.Data.authority`: the player's, for ever)

`Authority.roll(player, session, inst)` once for each Hunter when THE SYSTEM falls. It is rolled on the server, with the server's
own dice, once for each win; nothing a client sends leads to it; it is saved at once and written in the log. The whole server hears
one line, without a name. This life's mark is `flags.sys_heir` (`flags.heir` is another thing: a life that goes on as the last
one's child). A later life is asked once, by a card, after its license; "not yet" asks again in five years, and the page can do it
at any time. What was opened comes back with the level (1, 60, 140, 220, 320), not all at once.

| Step | The trial, and what opens the foes in it | What it gives | From level |
|---|---|---|---|
| 1 | What Comes Next: only a blow into the weak side counts | The Reading: a foe's weak side, and what it does next | 130 |
| 2 | Nothing On the Floor: only what you throw counts | The Lift: foes leave the ground, and fly where you point | 230 |
| 3 | The Loud One: for six seconds after you hushed it | The Hush: a foe's special is taken away for a moment | 350 |
| 4 | The Same Hour Twice: for eight seconds after you went back | Four Seconds: where you were, with the Health you had | 550 |
| 5 | The Empty Seat: for seven seconds after the Order | The Order: the whole field stands still, then pays | 800 |

A trial is a story Gate of its own, alone, with foes of the Gate's rank; its ability is lent for as long as you are in there.

| | Waits (form I, II, III) | MP | Form I | Form III |
|---|---|---|---|---|
| The Reading | 14, 12, 10 s | 6% | 1 foe, 8 s, weak side +10% | 8 foes, 15 s, +20% |
| The Lift | 20, 18, 16 s | 14% | 2 small foes | 9, and a boss loses its footing |
| The Hush | 28, 25, 22 s | 18% | 1 foe for 2.5 s, a boss for 1.2 s | 12 for 4.5 s, a boss for 2.4 s |
| Four Seconds | 75, 65, 55 s | 22% | half the lost Health | all of it, moves 4 s further on |
| The Order | 150, 135, 120 s | 50% | 2.2 s, a boss for 1 s | 3.8 s, a boss for 2 s |

A form comes when the ability was used often enough on foes worth it *and* its mission is done: ten missions only an heir has. No
points go into it. The path itself adds 2% for each step and 1% for each form, 20% in all. An heir also has two walls more, at
900 and 1,000.

**In the hand.** One key for all five: 4, LT + R3 on a gamepad, a round button on a phone. Tap it to use the one that is on it, hold
it for the next. THE SYSTEM writes what is new, in its own hand (`Beneath/Panel`), in the heir's colors (`Authority.HAND`).

Where: `client/Heir` (the key and what is told), `UI/HeirSlot` (the button), `HeirFx` (the looks), `UI/AuthorityPage` (the
Leveler's window, last tab), `HunterLive/AuthorityArts` (what the abilities do), `Games/BitLeveling/HeirTrials`. The mod menu: page
New, "THE SYSTEM's heir" (it stays on the account until "Take it away again") and "The Leveler's own rules". Checks:
`tests/authority_check`, `tests/heir_menu_check`, `tests/leveler_ui_check`, and two evenings played and read, `tests/leveler_evening_check`; pictures of the looks: `tools/vfx/heir_sheet`.
