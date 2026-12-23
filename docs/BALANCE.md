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

@@TARGETS@@

## Before

Read from the live server with the same Hunters (`tests/scaling_rig`), on the code before this change. *Typical*: main stat at half the rank's cap, a plain or fine weapon of the rank, the first path of skills. *Best*: every stat at its cap, a Shiny five-star S-grade weapon with six enchants at V, everything worn, the whole sky, mastery X.

@@BEFORE@@

An S-rank boss had about 160,000 Health. A best-in-slot A-rank did twenty times that in one ultimate.

## After

@@AFTER@@

"Trash: blows" is how many plain blows an ordinary monster of the same rank takes, alone in the Gate, after its answer to that Hunter's strength.

### By Hunter Level (a typical S-rank Fighter, same gear)

@@LEVELS@@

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
