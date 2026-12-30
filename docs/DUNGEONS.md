# Dungeons: the inside of a Gate, built from blocks

A raid in BitLeveling is a place. When a Hunter goes into a Gate, the server builds its inside
out of real, solid Parts far under the city, puts the Hunter's own character in it, and the
fight is walked and fought there (`src/server/HunterLive/Dungeon.luau` runs what happens;
`src/server/HunterLive/DungeonBuilder.luau`, described here, only builds the place).

A Gate opens onto one of **71 kinds of place** (and a Dungeon Break is fought in the street), its
rooms are laid out one of **thirteen ways** (below), and it asks one of **sixteen things** of whoever walks in.

![Every dungeon, from a character's eye](images/dungeons_sheet.jpg)

## What gets built

Rooms run in a chain away from the way in. A raid's card has its halls and its boss room; walked,
its halls become as many rooms as its rank asks for (`DungeonBuilder.plan`, below), each with a
shape and, often, something that happens in it:

| Stage | Room | Size (studs) | Walls |
|---|---|---|---|
| `halls` | a hall of the Gate: its shape's size times the rank's scale (1.6 at E to 2.5 at S): a plain hall about 155 x 175 at E, 240 x 275 at S | 34 + 3 a rank, and more for a cavern or a hall of pillars |
| `boss` | the boss room | 130 x 132 times 1.26 (E) to 1.72 (S): about 165 to 250 across | 44 + 4 a rank, and 18 over the boss's own height |
| `break` | a street (a Dungeon Break is fought in the city) | 80 x 160 | shopfronts, 40 and up |

**What a boss room holds** (`DungeonLandmarks.arena` and `.sleeping`, `Dungeon`'s `D.arenaTurn`; `tests/arena_check`):
high ground down one side with two ramps (a wave along the floor, and what the floor itself does, pass under
whoever stands there); great pillars to hide behind, one brought down at each new phase and one by every charge
the boss drives into them, the last always left standing; and the place's own hazard asleep in the floor, dark
until the second phase, then lit, going off near you every few seconds, marked first. Each mark is a real thing
(an open grave, a split with fire under it, a pool, a sheet of ice, a rune seal: `Landmarks.MARK`, by the
hazard's id). What the boss guards is built by the theme's `boss` and made 2.3 times as big (`bossGrow`). One
strong light comes from its end of the room (`Landmarks.KEY`, or the theme's own `key`), the stone darkens
away from it (`Landmarks.bake`), and the ground is laid by the place's own floor (`Landmarks.ground`). Fires burn
by the door and behind the boss on every device.

**Named spots for cutscenes** (`DungeonLandmarks.stage`): `Boss`, `Throne`, `Ceiling`, `WallLeft`, `WallRight`, `Pit`,
`Door` and six for the camera (`CamDoor`, `CamLow`, `CamLeft`, `CamRight`, `CamHigh`, `CamBack`), worked out from what
really stands in the room, so a camera there has open air round it and the boss in sight. On the server
`layout.rooms[i].stage[name]`; on the client the Attachments of the unseen Part `BossStage`.

The shapes a hall can be (`stage.shape`):

| Shape | What it is |
|---|---|
| `hall` | the plain one: one wide, the next long (a hall with no shape asked for alternates the same way) |
| `gallery` | long and narrow (about 100 x 270 at E, 160 x 420 at S); from B up, outcrops to fight round |
| `cavern` | E D | field, linear, descent, shaft
| `pillars` | two files of pillars each side of the way through (the place's own: rock, piers, marble, trunks, basalt, ice...), low cover between them, a torch on every other |
| `ledge` | a raised ledge down one side (7 to 10 high, 21 to 26 deep), two ramps up to it; the archers and casters start up there |
| `alcoves` | deep piers out from both walls: the bays between them are alcoves, each lit |
| `corridor` | the trap corridor: 48 to 72 wide, very long, blade slots across it end to end |
| `vault`, `rest` | small rooms: a hoard, a quiet spring |

Every room has one flat floor. What stands in its open floor (more than BAND studs from the walls)
is its **terrain**: pillars, cover, a ledge and its ramps, piers, a cage. It is solid, marked
`Terrain`, never across the way through (12 studs either side of the room's middle, end to end), and
listed for the monsters, who walk straight at what they want: `obstacles` (circles they steer round)
and `ledge` (the high ground and its ramps: someone up there is reached by the nearest ramp,
`MonsterAI.steer`). Everything else stands along the walls; along a ledge's wall it stands on the
ledge, and where a pier juts out, nothing does. What hangs from a roof hangs 14 studs up or more;
what lies on a floor (a carpet, rails, a pool of light, shallow water, a hazard's marks) is a mark
that can be walked through.

**Floor and ceiling detail** (`DungeonBuilder.DETAIL`, one line a place, or the place's own
`detail`): so a hall is not a bare plane with its dressing on the walls, every room but the street
also gets a pattern laid in its floor (tiles, flagstones, planks, cracks, glowing veins, roots,
frost, moss, puddles, sand ripples, a checker, rugs, straw, salt crust, drifts, wax cells, leaf
litter, starlight), a centrepiece in a hall's middle where it fits (a rune circle, a mosaic, a
compass rose, a pool, a hearth), low scatter at the foot of its walls (rubble, pebbles, bones,
leaves, shards, books, crates, pots, candles, glowcaps, weed, gears, embers, feathers, coins,
salt) and depth overhead (beams, vault ribs, chains, hanging roots, points of rock or ice, drapes,
pipes, webs; a place can ask for shafts of light too). The pale places also hang lanterns in their own colour low over the
floor (under a sky, lamps at the foot of the walls), each with its pool of coloured light below it.
None of it is solid: what lies in the open floor is a flat mark (0.4 studs at most), what hangs is
14 studs up or more, the scatter keeps within 11 studs of the wall. It is laid last, once every
room is built, out of what the Gate's part budget has left up to `DungeonBuilder.GATE_DETAIL` (83%)
of it, shared out by the rooms' budgets (what one room leaves goes on to the next; no room past
`DungeonBuilder.DETAIL_SHARE`, 86%, of its own). Each part of it is sized to its share of that (the
lanterns about a third, the pattern a half of the rest, what's overhead a third, the scatter what
is left), so an E-rank hall, with twenty parts or so to spare, still gets a little of each, and an
S-rank hall a lot more. Its numbers come from a stream of their own, so the rest of the build (and
the spawns) are the same with or without it.

Between two rooms is one wall 8 studs thick with a straight opening **20 wide and 16 high**, and
in the opening the **door**: one solid Part (bars, a slab with the Gate's seal, or a wall of the
Gate's light). Destroying that one Part opens the way; what is on it goes with it.

Walls are solid all round, and every room has a roof: a ceiling, or, for the places under a sky
(the snowfield, the eyrie, the street), an unseen lid at the walls' height with the sky itself
60 studs above it. That sky is a dark box round the whole dungeon that glows by itself: the
server's own sky is never seen from inside, and its sun never reaches the floor.

**Light** is the place's own: lamps hung on an even grid over every room (a lamp every 42 studs,
a little further apart and brighter in a bigger room; unseen ones under a sky), plus its torches,
crystals, fires, windows and glowing things, all PointLights (a room keeps to 30 of those little
lights; past that what glows still glows); and neon. The Lighting service is never touched (it is
everyone's). Because a dungeon has no light but these, every surface is made a shade lighter than it
would be under a sun.

**The part budget** is by room and rank (`DungeonBuilder.ROOM_BUDGET`: a hall 225 parts at E to 350
at S, a boss room 620 to 695, a street 185; `DungeonBuilder.budget(stages, rank)` is a Gate's). The
longest Gates, a Red Gate's (a hall more than a raid's), come to about 870 parts at E, 1,060 at D,
1,320 at C, 1,620 at B, 2,170 at A and 2,830 at S, with 120 to 450 PointLights. All anchored.
Decoration nobody can reach has `CanCollide`, `CanQuery` and `CanTouch` off.

## The walk: rooms by rank, and what happens in them

`DungeonBuilder.plan({ rank, kind, seed, stages })` turns a raid's card (its halls, then its boss
room) into the rooms that are walked:

| Rank | Halls | Mid-boss | Events (besides a vault, a rest room, a caged Hunter) |
|---|---|---|---|
| E | 3 | | at most one: an ambush or the place's hazard |
| D | 4 | | one, and the trap corridor among them |
| C | 5 | | two, and a mana surge among them |
| B | 6 | half way | three, and a collapsing hall among them |
| A | 8 | half way | four |
| S | 10 | a third and two thirds of the way | five |

A Red Gate or a Double Dungeon has one hall more. The first hall is always a plain one. Now and
then there is a **vault** (from D, after the mid-boss if there is one), a **rest room** right before
the boss (from C, likelier with rank, always at S) and a **caged Hunter** (from C). No two rooms in a
row have the same shape or the same event, and each kind of event comes once before any comes
round again. A break is one room, its street; a story Gate and a practice Gate are walked as
written (the caller doesn't plan them). Each planned room says which of the card's stages it
stands for (`card`), so the life's raid follows its Hunter.

The events (`stage.event`; `server/HunterLive/Dungeon.luau` makes them happen; the builder
dresses for them): `hazard` (the place's own, `DungeonBuilder.HAZARDS`, marked on its floor:
lava cracks in the forge and the lair, ice slicks, poison and acid pools in the nest and the hive,
grave-cold in the crypt, void glyphs in the tower, thorn beds in the grove, spike pits in the
fort, whirlpools in the ruin, rocks falling where you stand in the mine, the caves and the eyrie),
`corridor` (blade slots), `ambush`, `collapse` (cracks in the roof, rubble by the walls), `surge`
(mana crystal grown out of the walls), `vault` (hoards along the walls, chest spots), `rest` (a
spring of light and four lanterns), `rescue` (a cage by the far wall, off the way on). A room with
`stage.mid` has a ring where its mid-boss stands (`midSpot`).

## No two Gates the same

`tests/dungeon_variety_check` holds all of this.

**Kinds.** 16 at E, 20 at D, 27 at C, 31 at B, 28 at A, 24 at S, and two each at S+, SS+ and SSS+. Nobody gets the same kind twice in
five Gates (`HunterWorld.noteKind`, `gw.gateKinds`: a party goes by whoever opened the Gate), and the live city's own
Gates keep clear of what the people walking it have just been in.

**Goals** (`server/HunterLive/DungeonGoals`, `tests/gate_goals_check`). One a Gate, in some of its halls, never one of the
last four; story, trial, Red and Double Gates keep their own.

**The ground** (`server/HunterLive/DungeonFall`, `tests/dungeon_floor_check`, `tests/gate_goals_check fall`). No floor has a hole nobody meant: the check walks every kind of place a stud at a time. Whoever does get under a floor is put back where they last stood for 8% of their Health (never the last of it, and nothing in a Gate's first ten seconds); monsters, bosses and helpers are put back too. A drop that is meant has a pale broken edge (`Builder:rim`), dark depth with light in it (`Builder:depth`), and says so in `room.chasms`.

**The first Gate of a life** (`server/HunterLive/DungeonFirst`, `tests/gate_goals_check first`). Whoever has never cleared a raid gets this E-rank Gate, and gets it again if they lose: two halls in a line, 3 then 2 monsters, the tame pup in the second hall, a chest, and the place's boss with about two fifths of its Health and two phases. One new thing at a time (`First.FROM`): this one is hit, step off the red, E, the pup and the boss; the three powers come in the second Gate, leaders and a boss's moment in the third. At half the first boss stumbles, and E on it then is a great blow (`DungeonLesson.STUMBLE`, `tests/first_taste_check`). No traps, no twist, no enchanted or raid boss. Any place in the city it opens onto keeps its look.

**The loose stone** (`server/HunterLive/DungeonSecrets`, `tests/gate_goals_check secret`). Every raid Gate has one, in a hall
past the first, off the way through; nothing on the HUD says so. Stand on it once the hall is quiet and it opens on two
lights, and the party takes one: crystals, or (by the Gate) Health back, the boss's name (it is met 5% down) or a drawing
of the next hall (its first wave is a third smaller). Rewards stay small: `Secrets.HEAL`, `Secrets.CUT`.

| Goal | Ranks | What it asks |
|---|---|---|
| `clear` | all | the old one: beat what is in here |
| `lamps`, `stones` | E to S | light the lamps while they try to put them out; touch the stones in the order shown |
| `thief`, `pup` | E to A; E, D | catch what ran off with the haul; follow a tame thing to what it smells |
| `captives` | all | free the ones in the cages before their keepers get to them |
| `hoard`, `source` | all | take as many piles as you dare, each wakes more, and leave by the door when you like; more keep coming until the big one calling them falls |
| `carry`, `sleepers` | D to S | get a heavy thing across the halls; walk through without waking them |
| `seal`, `hunt` | D to S | hold the ground while it closes; one named beast, before the rest |
| `feud`, `fall`, `escort` | C to S | two sides fight each other; the hall is coming down; walk somebody through |
| `follower` | B to S | something follows you, and it matters that it lives |
| `siege`, `stalker` | A, S | hold the wall against waves; something hunts you from hall to hall |

What it pays is by how much it asks (`Scaling.GOAL`): crystals and a chest at the end of its last hall, half when some of
it went wrong.

**What each rank has of its own.**

| Rank | |
|---|---|
| E | small and bright, and one friendly face a Gate once a hall is quiet (`DungeonFriends`: a picnic, a vending machine, somebody's cat...) |
| D, C | forks, mazes and loops (`DungeonBuilder.RANK_LAYOUT`), the trap corridor, the first goals that can go wrong |
| B | seven in ten are **two places, one behind the other** (`spec.first`, `DungeonTypes.BEFORE`): the first halls are another place's, with its own monsters and its own light (`DungeonMood`), and it opens into the one on the card |
| A | arenas, open fields and sieges |
| S | halls that **change shape** (`DungeonShift`): great pieces of the place's own stone rise and sink with every wave, lit in the floor 1.6 seconds before, never under anybody, and never closer than 11 studs to anything, so there is always a way round |
| S+, SS+, SSS+ | about four S-rank Gates in ten, for a Hunter whose class has been upgraded that far (`HunterWorld.plusFor`): places nothing else opens onto, at an S-rank raid's numbers times `Scaling.PLUS` |

**Line-ups** (`Lineups`): a swarm, a shield wall, a hunting party, a firing line, a leader and its guard. A hall uses the next one its
place's monsters can make, starting somewhere else each Gate; every kind can make four or more at every rank.

## Layouts: how a Gate's rooms are laid out

The walk above is the same whatever the place; how its rooms stand is the place's own. Each kind
of place (below) lists the layouts that suit it, the first the commonest, and
`DungeonBuilder.plan({ ..., theme })` picks one of them by the Gate's seed (`DungeonBuilder.layoutFor`;
`info.layout` forces one). Every stage of the plan carries it (`stage.layout`), and
`DungeonBuilder.build` builds it. A story or practice Gate, a break, and a plan with no theme are
always a chain.

| Layout | What it is | What it does to the walk |
|---|---|---|
| `linear` | a chain of halls down -Z, one wall between each two with the way through its middle | as above |
| `branch` | one hall forks: two narrow halls ("The Left Way", "The Right Way") side by side, both leading to the hall where they meet. One side is often a **hoard** (a vault and its keepers) | walking into either side seals the other behind a wall of light; whichever is walked is the stage |
| `descent` | every hall lower than the last (12 to 27 studs a time), a walled stair from each way on down to the next way in | |
| `climb` | a tower: every floor the same footprint, stacked; out of each floor's far wall by its corner, a ramp up the outside of the side wall, in at the next floor's near corner, the side changing each floor | |
| `arena` | one great room (a boss room 1.18 times as wide): every hall of the raid is a **round** on its floor, then its boss comes down into it | a few seconds' quiet between rounds ("Round 3 of 7"); a round can have the place's hazard or a mana surge; a mid-boss holds a round from B up |
| `maze` | a grid of small rooms (three abreast, two at E): the way through runs across a row and on to the next; **dead ends** open off it, some with a chest | clearing a room opens every way out of it, the dead ends' too: the right one is found by trying; a dead end's chest is there when it opens |
| `gauntlet` | a third of the halls become **runs**: narrow, very long, blade slots across them every 20 studs | the way on opens at once; the blades go off one after another, faster as the clock (22 to 52 s) runs down; a few monsters on your heels; whoever is still in it when it runs out is swept; done when everyone is through |
| `islands` | the fight halls are **platforms over nothing**: a shore at each end, a strip along each wall, islands three abreast between, a jump (8 studs) apart, the middle file always there | a fall puts you back where you last stood, for 15% of your Health (never the last of it); a monster that falls climbs back to where it started; a hoard, a quiet room, a cage and a mid-boss keep solid ground |
| `hub` | a great hall with a wing behind every door in its sides, taken in any order; the way on opens when all are done | `stage.groups`; the way on is a `LateDoor` |
| `loop` | round four halls and back beside the first; the last opens a short way back to it | |
| `field` | one great open cave of many grounds, no walls between them, any order; when most are taken there are several ways to the boss | the grounds left over are yours to take or leave |
| `shaft` | down a well: each floor's hatch opens under you and you drop to the next | allies follow (`D.hatchFor`) |
| `rush` | (A and S) a **champion** every other hall: the place's own mid-boss first, then the champions of the places that share its monsters, then of others; a quiet room or a hoard between | each champion is a mid-boss (its own name, title, monster and introduction) |

![The layouts, from above](images/dungeon_layouts.jpg)

What each layout builds (`DungeonBuilder.build`): a chain (`linear`, `gauntlet`, `rush`, `islands`)
is the chain above, a platform hall having islands for a floor (`room.islands`, each marked
`Floor`, a rock under each, an unseen catch 40 studs down and the place's void at 30); an `arena` is
one room that every stage's entry in `layout.rooms` shares; the others (`descent`, `climb`, `maze`,
`branch`) give every room its own four walls, a way through wherever the plan says (`room.gaps`),
each framed in the place's own arch, a door in every way on, and the stairs, ramps and landings
between. The dressing along a wall keeps clear of every way through in it (`Builder:along`,
`Builder:freeWall`). The layouts cost a little more (`DungeonBuilder.LAYOUT_EXTRA` a room, the
other side of a fork a hall's budget, a dead end `DungeonBuilder.ANNEX`); the heaviest of each,
built at every rank of every place that has it (and as a Red Gate's), as `tests/dungeon_types_check`
prints it:

| Layout | Heaviest | Parts / budget |
|---|---|---|
| linear | the beast den, E | 740 / 900 (82%) |
| branch | the mycelium wood, E, a Red Gate | 1,312 / 1,620 (81%) |
| descent | the kobold diggings, E | 908 / 1,100 (83%) |
| climb | the lich's spire, S, a Red Gate | 4,039 / 4,870 (83%), 511 lights |
| arena | the war camp, C | 336 / 530 (63%) |
| maze | the mycelium wood, E | 936 / 1,360 (69%) |
| gauntlet | the brass bastion, S, a Red Gate | 3,423 / 4,150 (82%) |
| islands | the mire, D | 1,021 / 1,465 (70%) |
| rush | the black tower, A, a Red Gate | 2,637 / 3,210 (82%) |

(The floor and ceiling detail is laid last and fills what a Gate has left to `GATE_DETAIL` of its
budget, so the heaviest sit near 83%; none goes past it.)

## The kinds of dungeon

There are **71 kinds of place** behind a Gate (`Games/BitLeveling/DungeonTypes.luau`, the newest fifteen in
`DungeonPlaces.luau`), and the
street a Dungeon Break is fought in. The first fifteen are the original places, built in
`DungeonBuilder.luau` itself; the others are one module each in
`src/server/HunterLive/Themes/<id>.luau` (`return function(K) return place end`: the same fields as
the originals, plus `pieces`, `hazard` and `arch`), loaded by the builder. Each has its own
architecture, palette and materials (no two have the same floor and walls), light and sky, set
pieces along its walls and overhead, the set at the far end of its boss room, its hazard, the
monsters that live there, a mid-boss and a boss of its own at every rank it opens at, its layouts,
room names, a line of lore, a codex page and the colours of its Gate.

![One hall of every kind, from the same camera, with the world kit](images/dungeon_types_1.jpg)
![...continued](images/dungeon_types_2.jpg)

**How a Gate gets one.** `Engine/HunterWorld.spawn` picks a kind for every incident
(`HW.pickDungeon`: `pack.hunterWorld.dungeons.pick`), from the incident itself, never the life's
dice: every kind that opens at the Gate's **true** rank, fits a Red Gate or a Double Dungeon if it
is one (`red`, `double`; a Red Gate also opens onto a place at the rank of a red boss that lives
there), and fits where it opened (`urban` kinds only in the city, `wild` ones never), weighed by
how rare it is (`rarity`) and how much it likes the place (`places`: a coral grotto by the coast, a
subway line under a station, a golem quarry by a construction site). The incident's `{gEnv}` and
`{gMonster}` become the place and the ones who live there; the raid card, a Red Gate's and a Double
Dungeon's say what the scouts saw inside (`{gInside}`: its name and lore); the news names it
(`HW.headline`: "... Inside: The Coral Grotto."). The walked Gate is built as that place
(`DungeonBuilder.themeFor({ dungeon })`), its boss is the place's own at the Gate's rank
(`DungeonTypes.bossFor`; the life's raid is told), the codex's page on it opens
(`lx_dg_<id>`, `LoreExtra`), and in the live city the Gate itself is tinted by it: its arms take
the place's colour over the blue and something of the place clings to its rim (`client/GateVfx`,
`opts.look` from `DungeonTypes.gateLook`: shards, snow, flames, leaves, bubbles, bones, gears,
pages, stars...). Over 3,600 incidents every kind is reached (`tests/dungeon_types_check` prints the
spread): the commonest are the drowned temple and the crystal warren (about 150 each), the rarest
the wild places that want a place of their own (the mire, the wyvern roost, the overgrown ziggurat,
the starfall crater: 4 to 8), and the S-rank rarities about 50 each (the void rift, the celestial
palace).

**Bosses.** Every kind has a boss at every rank it opens at: an original boss that lives there
(`bosses`), or the place's own (`Bosses.luau tb_<id>_<rank letter>`, generated from
`DungeonTypes`: the rank's numbers, the place's names, moves, phase line and barks; its
`BossScenes` entry is the monster it stands as, scaled to the height it says). A Red Gate meets the
red boss that lives there when there is one (`redBosses`). Every kind has a mid-boss (`mid_<id>`), and
a boss rush draws its champions from the mid-bosses of the places that share its monsters.

| Kind | Ranks | Layouts | Monsters | Hazard | Mid-boss | Boss |
|---|---|---|---|---|---|---|
| **The Crystal Warren** `cavern` | E D | linear, descent | Goblin, Goblin Archer, Goblin Shaman, Giant Rat, Cave Bat | Falling rocks | Old Gristle | Goblin Chieftain; Gristlejaw; Cave Bat Matriarch (Red Gate, E) |
| **The Kobold Diggings** `mine` | E D | shaft, linear, descent, loop | Kobold, Kobold Slinger, Kobold Tunneler, Kobold Trapper, Kobold Foreman | Falling rocks | Foreman Skrit | Kobold Tunnel-Boss; The Spoil-Heap Golem |
| **The Brood Caves** `nest` | D C | hub, descent, linear | Giant Spider, Spiderling, Weaver Spider | Poison pools | The Weaver Below | Brood Mother; The Phase Weaver |
| **The War Camp** `fort` | D C | arena, hub, linear | Orc Scout, Orc, Orc Archer, Orc Shaman, Orc Berserker | Spike pits | Grukk Twice-Scarred | Quartermaster Grubb; Orc Warlord; Hobgoblin Captain (Red Gate, D) |
| **The Bone Vaults** `crypt` | D C B | hub, descent, linear | Skeleton Archer, Skeleton Mage, Skeleton Soldier, Ghoul, Wraith | Grave-cold | Sir Ashlow, Who Kept Watch | Bone Captain; The Ossuary Knight; Wraith Lord (Red Gate, B) |
| **The Drowned Temple** `ruin` | C B A S | linear, descent, loop, hub | Lizardman, Lizardman Shaman, Naga, Merfolk Warrior, Mimic | Whirlpools | Sethra of the Colonnade | The Tide Priestess; Golem Overlord; The Lich of the Sunken Archive; Naga Matriarch (Red Gate, C) |
| **The Lantern Wood** `grove` | C B | loop, branch, field | Forest Elf Warden, Forest Elf Ranger, Frost Wolf, Wolf Alpha, Ironhide Boar | Thorn beds | Greymane | Forest Elf Huntmaster; The Old Wood |
| **The Frozen Halls** `ice` | C B | linear, descent, hub | Cave Bear, Ice Bear | Ice slicks | Old Frostback | The Rime Troll; Alpha Ice Bear |
| **The Deep Forge** `forge` | C B | loop, linear, descent | Dwarf Axe-guard, Dwarf Thunderer, Dwarf Miner, Dwarf Runesmith, Dwarf Berserker | Lava cracks | Brannoc Cinderjaw | Runesmith Halvard; Forge-Lord of the Deep Hall |
| **The Hive** `hive` | B A S | hub, shaft, descent | Winged Ant, Ghost Mantis, Ant Soldier, Ant Spitter, Blade Mantis | Acid pools | The Amber Sentinel | The Winged Consort; Hive Matron |
| **The Black Tower** `throne` | A S | climb, rush, linear, hub | Dark Elf Spellblade, Dark Elf Sorceress, Demon Knight, Demon Warlock, Dark Elf Stalker | Void glyphs | Vael the Unsleeping | The Steward of the Tower; Demon Noble; Dark Elf Matriarch (Red Gate, A); The Hollow King (Red Gate, S) |
| **The White Waste** `snowfield` | A S | field, arena, linear | Hill Giant, Stone Giant, Ice Elf Hunter, Ice Elf Archer, Ice Elf Frost-mage | Black ice | Hrava Whitestep | Ice Elf Warchief; Frost Giant Jarl |
| **The Eyrie** `ridge` | B A | loop, field, linear | Harpy Shrieker, Fire Drake, Harpy, Wyvern Hatchling, Thunderbird | Rockslides | Stormcall | The Storm-Crow; Wyvern Queen (Red Gate, A) |
| **The Ember Lair** `lair` | A S | descent, field, linear | Dragon-kin Drakeling, Storm Elemental, Frost Elemental, Two-headed Hound, Dragon-kin | Fire in the floor | Ember-Sworn Kaldra | Flamecaller Ashkara; Dragon-kin Tyrant |
| **The Toy Box** `toybox` | E | linear, maze, hub | Mana Wisp, Mana Slime, Imp | Marble rolls | Captain Tinplate | The Wind-Up Colossus |
| **The Slime Caverns** `slime` | E D | maze, descent, field | Giant Rat, Cave Bat, Cave Crawler, Scarab, Mana Slime | Acid puddles | The Big Wobble | The Gelatinous Sovereign |
| **The Goblin Bazaar** `market` | E D | maze, branch, loop | Goblin, Goblin Archer, Goblin Shaman, Kobold, Kobold Slinger | Snare traps | Haggler Nib | Grand Peddler Skivvet |
| **The Mycelium Wood** `mushroom` | E D C | branch, field, maze | Scarab, Mana Slime, Mandrake, Armoured Beetle, Bombardier Beetle | Spore clouds | Old Puffcap | The Mycelium Mother |
| **The Beast Den** `den` | E D C | hub, maze, branch | Grey Wolf, Wild Boar, Dire Wolf, Razorback, Frost Wolf | Snares | Scar-Ear | The Den Mother |
| **The Endless Line** `subway` | E D C | gauntlet, linear, loop | Giant Rat, Cave Bat, Cave Crawler, Mana Slime, Skeleton Soldier | Live rails | The Night Conductor | The Last Train |
| **The Moonlit Graveyard** `graveyard` | D C B | maze, hub, branch | Shriek Bat, Skeleton Archer, Skeleton Mage, Giant Rat, Cave Bat | Grave mist | The Groundskeeper | The Moonwarden |
| **The Mire** `bog` | E D C | islands, branch, field | Moss Troll, Lizardman Skirmisher, Bog Toad, Acid Slime, Mana Wisp | Sucking mud | Old Moss | The Mire Hag-Toad |
| **The Coral Grotto** `coral` | E D C B | field, branch, islands | Reef Crab, Naga, Merfolk Warrior, Naga Siren, Naga Myrmidon | Stinging coral | Shellback | The Pearl Tyrant |
| **The Bamboo Grove** `bamboo` | E D C | maze, branch, loop | Razorback, Wild Boar, Blade Mantis, Ironhide Boar, Dusk Panther | Bamboo spikes | Silent Stripe | The Jade Mantis |
| **The Thorn Maze** `thornmaze` | E D C B | maze, branch | Dire Wolf, Vine Lasher, Spore Shambler, Grey Wolf, Mandrake | Briar snares | The Gardener | The Briar Queen |
| **The Sandworm Burrows** `burrows` | D C B | shaft, descent, gauntlet | Armoured Beetle, Bombardier Beetle, Tunnel Centipede, Scorpling, Scarab | Sinking sand | Stingtail | The Burrowing Maw |
| **The Sand Tomb** `tomb` | D C B A S | descent, maze, gauntlet, hub | Armoured Beetle, Bombardier Beetle, Scorpling, Skeleton Archer, Skeleton Mage | Sand traps | The Tomb Guardian | The Sun-Wrapped King |
| **The Golem Quarry** `quarry` | D C B | descent, shaft, arena | Kobold Foreman, Living Armour, Kobold, Kobold Slinger, Kobold Tunneler | Rockfall | Half-Carved | The Foreman Colossus |
| **The Overgrown Ziggurat** `jungle` | C B | climb, branch, loop | Lizardman, Lizardman Shaman, Dusk Panther, Lizardman Skirmisher, Bog Toad | Snare vines | The Feathered Priest | The Jaguar King |
| **The Hollow Manor** `manor` | C B | hub, maze, branch | Ghoul, Mimic, Shriek Bat, Skeleton Archer, Skeleton Mage | Cold spots | The Butler | The Lady of the House |
| **The Clockwork Foundry** `clockwork` | C B A | climb, gauntlet, loop | Dwarf Axe-guard, Dwarf Thunderer, Mimic, Dwarf Miner, Living Armour | Steam vents | Unit Seven | The Grand Regulator |
| **The World-Tree Roots** `roots` | C B A | descent, shaft, maze | Forest Elf Warden, Forest Elf Ranger, Rhino Beetle, Forest Elf Scout, Armoured Beetle | Sap pools | Barkhide | The Rootwarden |
| **The Iron Warcamp** `warcamp` | C B A | arena, branch, hub | Orc, Orc Archer, Orc Shaman, Orc Berserker, Orc Scout | Fire pots | Drill-Sergeant Ruk | Warlord Gorrath Ironhide |
| **The Ancient Colosseum** `colosseum` | C B A S | arena, rush, hub | Lizardman, Lizardman Shaman, Mimic, Centaur Skirmisher, Lizardman Skirmisher | Spike traps | The Undefeated | The Grand Champion |
| **The Drowned City** `drowned` | C B A S | islands, branch, loop | Lizardman, Lizardman Shaman, Naga, Merfolk Warrior, Lizardman Skirmisher | Undertow | The Harbourmaster | The Kraken Regent |
| **The Glacier Crevasse** `crevasse` | C B A | descent, shaft, islands | Cave Troll, Frost Wolf, Wolf Alpha, Cave Bear, Earth Elemental | Crumbling ice | Old Bluefang | The Glacier's Heart |
| **The Moonleaf Sanctum** `sanctum` | C B | branch, climb, loop | Forest Elf Warden, Forest Elf Ranger, Centaur Skirmisher, Forest Elf Scout, Vine Lasher | Moonwells | Warden Ithriel | The Moonleaf Oracle |
| **The Salt Mirage** `saltflat` | C B A | arena, field, linear | Sand Scorpion, Earth Elemental, Fire Elemental, Tunnel Centipede, Scorpling | Brine pits | The Mirage | The Salt Basilisk |
| **The Ash Library** `library` | B A S | maze, climb, hub | Frost Elemental, Wraith, Gargoyle, Earth Elemental, Fire Elemental | Burning pages | The Archivist's Clerk | The Ash Librarian |
| **The Frozen Citadel** `citadel` | B A | climb, loop, linear | Frost Troll, Troll Elder, Ice Elf Scout, Frost Elemental, Gargoyle | Frost glyphs | The Rime Knight | The Winter Regent |
| **The Lava Tubes** `lavatube` | B A | gauntlet, descent, field | Iron Golem, Crystal Golem, Frost Elemental, Crowned Slime, Two-headed Hound | Lava cracks | Cinderback | The Magma Wyrm-Golem |
| **The Crystal Cathedral** `cathedral` | B A S | linear, climb, rush, hub | Iron Golem, Crystal Golem, Frost Elemental, Gargoyle, Earth Elemental | Prism beams | The Prism Warden | The Choir of Facets |
| **The Obsidian Labyrinth** `obsidian` | B A S | maze, gauntlet, loop | Dark Elf Stalker, Dark Elf Arbalest, Minotaur Raider, Dark Elf Spellblade, Dark Elf Sorceress | Blade floors | The Horned Sentry | The Labyrinth Lord |
| **The Mirror Halls** `mirror` | B A | maze, branch, loop | Dark Elf Stalker, Dark Elf Arbalest, Phase Spider, Gargoyle, Weaver Spider | Reflected beams | Your Reflection | The Silvered Duchess |
| **The Wyvern Roost** `roost` | B A | climb, islands, field | Harpy Shrieker, Fire Drake, Harpy, Wyvern Hatchling, Thunderbird | Dive attacks | Redcrest | The Roost Matriarch |
| **The Sky Islands** `skyisle` | B A S | islands, climb | Harpy Shrieker, Fire Drake, Frost Elemental, Centaur Archer, Harpy | Gusts | Windcaller | The Thunder Roc |
| **The Giant's Hall** `giant` | A S | arena, hub, linear | Ogre Warlord, Hill Giant, Stone Giant, Ogre, Ogre Mage | Tremors | The Scullion | Thane Hallgrund |
| **The Caldera** `caldera` | A S | islands, descent, field | Wyvern, Stone Golem, Magma Golem, Storm Elemental, Fire Drake | Lava geysers | Emberfang | The Caldera Wrath |
| **The Storm Peak** `stormpeak` | A S | climb, islands, field | Thunder Tiger, Thunderbird, Wyvern, Storm Elemental, Sabre Cat | Lightning strikes | Static | The Storm Wyrm |
| **The Lich's Spire** `lichtower` | A S | climb, rush, shaft | Storm Elemental, Grave Knight, Rune Sentinel, Frost Elemental, Wraith | Soul fire | The Apprentice | Magister Vellcroft |
| **The Brass Bastion** `bastion` | A S | climb, rush, gauntlet, hub | Demon Knight, Demon Warlock, Rune Sentinel, Demon Soldier, Two-headed Hound | Brimstone vents | Gatekeeper Marrow | The Brass Marquess |
| **The Starfall Crater** `starfall` | A S | field, descent, arena | Stone Golem, Magma Golem, Storm Elemental, Basilisk, Iron Golem | Falling stars | Shardling | The Fallen Star |
| **The Void Rift** `rift` | S | islands, rush | Dark Elf Matriarch, Inferno Elemental, Dark Elf Spellblade, Dark Elf Sorceress, Storm Elemental | Void tears | The Unravelled | The Hollow Between |
| **The Celestial Palace** `celestial` | S | islands, climb, rush | Inferno Elemental, Thunderbird, Storm Elemental, Rune Sentinel, Centaur Lancer | Sunlances | The Herald | The Seraph Engine |
| **The Windfall Orchard** `orchard` | E | branch, field, linear | Scarab, Wild Boar, Mandrake, Bristle Piglet, Wasp Drone | Windfalls | The Orchard Keeper | Old Russet |
| **The Giant's Pantry** `pantry` | E | maze, hub, loop | Giant Rat, Cave Bat, Cave Crawler, Scarab, Mana Slime | Rolling cheeses | The Jam Thing | The Larder King |
| **The Lost Luggage Hall** `luggage` | E D | loop, maze, gauntlet | Tin Soldier, Gremlin Tinker, Fuse Runner, Pebble Hermit, Jester Doll | Runaway trolleys | The Porter | Unclaimed Item No. 9; Unclaimed Item No. 9 |
| **The Lily Ponds** `lilypond` | E D | islands, field, branch | Scarab, Brine Crab, Wasp Drone, Anglerfry, Dropjelly | Bursting bubbles | The Heron's Regret | Grandfather Croak; Grandfather Croak |
| **The Paper Garden** `papergarden` | E D | hub, branch, linear | Mana Wisp, Gremlin Tinker, Fuse Runner, Jester Doll, Kite Ray | Paper cuts | The First Fold | The Thousandth Crane; The Thousandth Crane |
| **The Swallowed Sea** `leviathan` | S | shaft, descent, field | Abyssal Serpent, Isleback Tortoise, Sunken Citadel, Palace Hermit, Deep Lantern | Rising bile | The Captain Who Stayed | The Tide Within |
| **The Upturned City** `upturned` | S | hub, loop, climb | Dark Elf Matriarch, Dark Elf Inquisitor, Curtain King, Masque of the Court, Grand Orrery | Falling masonry | The Lamplighter | The Mayor of Nowhere |
| **The Eclipse Court** `eclipse` | S | loop, rush, field | Demon Noble, Three-headed Warhound, Grand Orrery, Sky Totem, Thunder Tiger | Bands of shadow | The Eleventh Hour | The Noon That Never Came |
| **The Glass Wood** `glasswood` | S | field, branch, islands | Inferno Elemental, Prism Mother, Duskcrown Stag, Glass Sovereign, Storm Elemental | Glass rain | The Woodcutter | The Stag in the Lightning |
| **The World's Spine** `worldspine` | S+ | climb, loop, field | Frost Giant, Frost Giant Jarl, Storm Wyvern, Lich, Hollow King | Bone spurs | The Marrow Miner | What the World Was Built On |
| **The Still Sea** `glasssea` | S+ | field, islands, loop | Abyssal Serpent, Isleback Tortoise, Sunken Citadel, Deep Lantern, Sky Mantle | Something under the water | The Last Helmsman | The Drowned Moon |
| **The Silent Choir** `choir` | SS+ | hub, rush, climb | Glass Sovereign, Curtain King, Masque of the Court, Rune Sentinel, Shard Warden | Held notes | The Page-Turner | The Conductor |
| **The Dying Star** `dyingstar` | SS+ | shaft, islands, descent | Frost Giant, Frost Giant Jarl, Colossus, Inferno Elemental, Cinder Giant | Flares | The Keeper of the Last Hour | The Last Light |
| **The Road of Dead Kings** `kingsroad` | SSS+ | rush, hub, loop | Frost Giant, Frost Giant Jarl, Lich, Hollow King, Bone Drake | Royal graves | The Kingmaker | The King Under Every King |
| **The First Gate** `firstgate` | SSS+ | loop, field, islands | Dark Elf Matriarch, Dragon-kin, Dragon-kin Knight, Dragon-kin Flamecaller, Colossus | Gates opening | The Doorkeeper | The First to Come Through |
| **The Night Carnival** `carnival` | E D C B A S | linear, branch, loop | Stubbit, Wickskate, Ratchet Smile, Vesperlace, Drub, Madam Selvage, Hushpipe, Giltstride, Sun off its Axle, Snips on Stilts, The Crawling Pavilion, Brassmaw | Hot wax | Tollbelly (A: Votive; S: both) | The Big Ticket; Old Grin; The Bandmaster; The Lead Hart; The Sky Wheel; The Big Top |
| **The Night Carnival: The Last Show** `lastshow` | S (rare) | linear | the same, at S | Hot wax | Tollbelly and Votive | The Last Guest (docs/HANDOFF.md 33) |

**The Crystal Warren** (`cavern`). Limestone that drips, stalactites like teeth, and crystal growing out of every wall: the commonest Gate there is, and the first most Hunters ever walk into. Rooms: The Lower Galleries, The Dripping Hall, The Crystal Vein, The Long Dark; the boss room, The Warren's Heart. Common. Likeliest near: mountain. Can be one of Red Gates and Double Dungeons.

**The Kobold Diggings** (`mine`). Timber frames down a tunnel, rails and carts, lanterns, and seams of crystal the kobolds defend as if they were their young. Rooms: The Upper Drift, The Cart Road, The Timbered Gallery, The Ore Face; the boss room, The Deep Cut. Common. Likeliest near: construction, industrial. Can be one of Double Dungeons.

**The Brood Caves** (`nest`). Sheets of web from wall to wall, egg sacs that glow green, and things wrapped and hung from the roof for later. Rooms: The Outer Web, The Larder, The Spinning Hall, The Egg Gallery; the boss room, The Brood Chamber. Likeliest near: forest. Can be one of Double Dungeons.

**The War Camp** (`fort`). A palisade of logs, roof trusses black with smoke, banners and braziers: goblins and orcs build these inside their dungeons, and defend them like home. Rooms: The Outer Yard, The Barracks, The Mess Hall, The Armoury; the boss room, The War Hall. Can be one of Red Gates.

**The Bone Vaults** (`crypt`). Vaults on square piers, stone coffins down the walls, candles that never burn down: the dead here keep the order they kept alive. Rooms: The Ossuary, The Hall of Lids, The Long Vault, The Quiet Rows; the boss room, The Captain's Tomb. Can be one of Red Gates and Double Dungeons.

**The Drowned Temple** (`ruin`). Black water over the floor, broken columns, and a light coming up through it from somewhere much deeper. Rooms: The Sunken Court, The Drowned Stair, The Colonnade, The Tide Hall; the boss room, The Altar of the Deep. Likeliest near: coast, riverside. Can be one of Red Gates.

**The Lantern Wood** (`grove`). Trunks as thick as houses, a red gate, stone lanterns on a path nobody laid: the forest elves hunt here, and the wolves hunt with them. Rooms: The Root Path, The Lantern Walk, The Hollow Wood, The Mossed Court; the boss room, The Shrine Clearing. Likeliest near: forest, park.

**The Frozen Halls** (`ice`). Pillars of clear ice, icicles the length of a car, and a waterfall frozen as it fell. The great bears sleep in the walls. Rooms: The Blue Gallery, The Hall of Breath, The Frozen Stair, The Rime Vault; the boss room, The Frozen Fall. Likeliest near: mountain. Can be one of Red Gates.

**The Deep Forge** (`forge`). Rune pillars, channels of molten metal down the floor, and a furnace that has never once gone out. Rooms: The Ingot Road, The Hammer Hall, The Quench, The Chain Gallery; the boss room, The Great Furnace. Likeliest near: industrial.

**The Hive** (`hive`). Walls of amber cells, ribs of resin like the inside of something alive, and a royal chamber at the bottom of it all. Rooms: The Outer Comb, The Nursery, The Honey Vault, The Soldiers' Run; the boss room, The Royal Cell. Likeliest near: farmland.

**The Black Tower** (`throne`). Pillars that go up into the dark, banners, a carpet edged in gold, and a throne someone is still sitting on. Rooms: The Antechamber, The Hall of Banners, The Long Gallery, The Court; the boss room, The Throne Room. Can be one of Red Gates and Double Dungeons.

**The White Waste** (`snowfield`). Open snow, dead pines, standing ice with the Gate's light in it, and lights moving in a sky that has no stars. Rooms: The White Approach, The Dead Pines, The Wind Field, The Standing Ice; the boss room, The Jarl's Field. Likeliest near: mountain. Can be one of Red Gates.

**The Eyrie** (`ridge`). Spires of rock leaning the way the wind goes, nests of whole branches, and cloud below the rim at dusk. Rooms: The Goat Path, The Wind Stair, The Bone Ledge, The High Shelf; the boss room, The Eyrie. Likeliest near: mountain. Can be one of Red Gates.

**The Ember Lair** (`lair`). Columns of basalt round a floor veined with fire, and at the far end a hoard nobody has ever carried out. Rooms: The Ash Road, The Ember Gallery, The Glass Floor, The Cinder Vault; the boss room, The Hoard. Likeliest near: mountain. Can be one of Red Gates.

**The Toy Box** (`toybox`). Building blocks the size of cars, tin soldiers in ranks, spinning tops and a painted sky: the Association rates it E and still sends Hunters in pairs. Rooms: The Block Pile, The Tin Parade, The Rug Road, The Shelf Below; the boss room, The Wind-Up Stage. Rare. Likeliest near: residential.

**The Slime Caverns** (`slime`). Walls slick and green, pools that wobble when you look at them, and a steady drip from a roof you can't see. Everything sticks. Rooms: The Wet Gallery, The Drip, The Gloop Pools, The Green Throat; the boss room, The Jelly Throne.

**The Goblin Bazaar** (`market`). Stalls of stolen cloth under strings of lanterns, piles of junk sorted by shine, and a hundred goblins haggling over a single spoon. Rooms: The Haggling Row, The Junk Stalls, The Lantern Lane, The Back Market; the boss room, The Peddler's Counting House. Can be one of Double Dungeons.

**The Mycelium Wood** (`mushroom`). Stems as thick as towers, caps that glow violet and blue overhead, and spores drifting in the air like slow snow. It breathes. Rooms: The Stem Hall, The Spore Glade, The Gill Gallery, The Ring of Caps; the boss room, The Mother Ring. Likeliest near: forest, park. Can be one of Double Dungeons.

**The Beast Den** (`den`). Burrows of packed earth, straw beds, gnawed bones and claw marks higher than a man: everything that lives here is hungry, and lives in packs. Rooms: The Scrape, The Bone Hollow, The Long Burrow, The Sleeping Den; the boss room, The Mother's Den. Likeliest near: farmland, forest.

**The Endless Line** (`subway`). Tiled platforms, a timetable for trains that never came, fluorescent tubes flickering over rails that run on past the end of the map. An urban Gate, opened under a station. Rooms: Platform Two, The Interchange, The Down Tunnel, The Last Stop; the boss room, The Depot. Likeliest near: station. Only in the city.

**The Moonlit Graveyard** (`graveyard`). Leaning stones in rows, iron railings, dead trees and a mist that comes up to the knee, under a moon three times the size of ours. Nobody is buried here. Rooms: The Old Rows, The Railings, The Yew Walk, The Gravedigger's Field; the boss room, The Moon Gate. Can be one of Red Gates and Double Dungeons.

**The Mire** (`bog`). Islands of moss in water the colour of tea, dead trees hung with grey beards, and little lights out over the water that move when you do. Between the islands, the mud has no bottom. Rooms: The Black Water, The Drowned Trees, The Reed Beds, The Wisp Lights; the boss room, The Hag's Pool. Likeliest near: riverside. Never in the city.

**The Coral Grotto** (`coral`). A sea cave with air in it somehow: coral in every colour, kelp standing up in the still water, bubbles rising from the floor. The roof is the sea. Rooms: The Reef Wall, The Kelp Forest, The Shell Beds, The Bubbling Sands; the boss room, The Pearl Chamber. Likeliest near: coast, riverside. Never in the city.

**The Bamboo Grove** (`bamboo`). Bamboo grown so close it makes walls, stone paths through it, a pond with pale fish in it, mist at knee height. Something always moves just off the path. Rooms: The Whispering Stand, The Stone Path, The Koi Pond, The Lantern Turn; the boss room, The Moon-Viewing Clearing. Likeliest near: forest, park.

**The Thorn Maze** (`thornmaze`). Walls of briar higher than a house, roses that glow red, topiary that wasn't cut into those shapes by anyone. The way through moves when nobody is looking. Rooms: The Briar Walk, The Rose Turn, The Topiary Court, The Dead End; the boss room, The Heart of the Maze. Likeliest near: park.

**The Sandworm Burrows** (`burrows`). Round tunnels in packed sand, ribbed where something pushed through them, old bones half buried in the floor. Every so often the whole Gate shivers. Rooms: The Ribbed Tunnel, The Shed Skin, The Bone Drift, The Sinkhole; the boss room, The Maw's Chamber. Likeliest near: construction.

**The Sand Tomb** (`tomb`). Sandstone halls cut with pictures of a people nobody has heard of, sand pouring from cracks in the roof, gold in the dark, and a long rest that does not want to be broken. Rooms: The Hall of Pictures, The Bearers' Walk, The Golden Antechamber, The Sand Stair; the boss room, The King's Rest. Can be one of Red Gates and Double Dungeons.

**The Golem Quarry** (`quarry`). Terraces cut into a cliff, timber cranes, blocks half carved into shoulders and fists: someone used to quarry golems here. Some of them finished themselves. Rooms: The Cutting Floor, The Crane Terrace, The Unfinished, The Spoil Heap; the boss room, The Foreman's Pit. Likeliest near: construction, mountain.

**The Overgrown Ziggurat** (`jungle`). A stepped temple under a green sky, vines thick as arms over carved stone, the jungle so loud you can't hear yourself. It goes up. Rooms: The First Step, The Serpent Stair, The Vine Court, The Altar Terrace; the boss room, The Summit Shrine. Likeliest near: forest. Never in the city. Can be one of Double Dungeons.

**The Hollow Manor** (`manor`). Wallpaper peeling in long curls, portraits whose eyes have been painted over, chandeliers with dust on the candles, a clock that strikes thirteen. The doors lock themselves. Rooms: The Long Gallery, The Drawing Room, The Portrait Hall, The Servants' Passage; the boss room, The Ballroom. Likeliest near: residential. Can be one of Red Gates and Double Dungeons.

**The Clockwork Foundry** (`clockwork`). Gears the size of houses turning in the walls, pistons, pipes hissing steam, conveyor floors: a factory that builds soldiers, still running, with nobody to switch it off. Rooms: The Gear Hall, The Piston Row, The Assembly Line, The Boiler Room; the boss room, The Mainspring. Likeliest near: industrial.

**The World-Tree Roots** (`roots`). Roots as wide as roads, running up the walls and across the roof, sap glowing in their cracks, fungus lit like lamps. Far above, something drinks from the dark. Rooms: The Taproot, The Sap Run, The Fungus Shelf, The Root Gate; the boss room, The Heartwood. Likeliest near: forest, park. Never in the city.

**The Iron Warcamp** (`warcamp`). Hide tents in rows, war banners on spears, spiked barricades, siege engines half built, and fires big enough to see from the next valley. An army waiting for its order. Rooms: The Tent Lines, The Muster Ground, The Siege Yard, The Banner Row; the boss room, The Warlord's Ground. Likeliest near: farmland. Can be one of Red Gates.

**The Ancient Colosseum** (`colosseum`). A floor of raked sand ringed by tiers of empty stone seats, arches, banners, iron gates in the walls. A crowd nobody can see roars at every good blow, and goes quiet when you look up. Rooms: The Holding Pens, The Practice Sand, The Champions' Tunnel, The Lower Ring; the boss room, The Great Arena. Likeliest near: plaza. Can be one of Red Gates.

**The Drowned City** (`drowned`). Rooftops and streets of a city nobody built, half under still green water, leaning towers, lamp posts standing in the flood. Fish swim through the shop windows. Rooms: The Flooded Street, The Bell Square, The Drowned Market, The Leaning Row; the boss room, The Harbour Gate. Likeliest near: coast, riverside. Can be one of Double Dungeons.

**The Glacier Crevasse** (`crevasse`). Walls of blue ice going up out of sight to a slit of sky, snow bridges over drops with no bottom, and the glacier groaning as it moves. Rooms: The Blue Drop, The Snow Bridge, The Serac Hall, The Bottom of the Crack; the boss room, The Glacier's Heart. Likeliest near: mountain. Never in the city. Can be one of Red Gates.

**The Moonleaf Sanctum** (`sanctum`). White stone arches under silver trees, still pools that hold the moon, runes that glow when you walk past them. Whoever built it meant it to be beautiful, and left it guarded. Rooms: The Silver Walk, The Moon Pools, The Hall of Leaves, The Quiet Arches; the boss room, The Oracle's Glade. Likeliest near: forest, park.

**The Salt Mirage** (`saltflat`). White salt to every horizon, a skin of water on it that mirrors the sky perfectly, heat that bends the air, bones bleached white. Distances lie here. Rooms: The White Crust, The Mirror Pan, The Bone Field, The Shimmer; the boss room, The Basilisk's Pan. Likeliest near: coast.

**The Ash Library** (`library`). Shelves up to a roof you can't see, every book ash and still legible, pages drifting in the air like falling leaves, candles that burn grey. The librarians are still at their desks. Rooms: The Reading Room, The Stacks, The Index, The Scriptorium; the boss room, The Librarian's Desk. Can be one of Double Dungeons.

**The Frozen Citadel** (`citadel`). Battlements of blue ice, banners frozen stiff on their poles, a stair up through towers of frost, and a court of knights that stand very still until you pass. Rooms: The Gatehouse, The Frost Court, The Hall of Banners, The Rime Stair; the boss room, The Throne of Ice. Likeliest near: mountain. Can be one of Red Gates.

**The Lava Tubes** (`lavatube`). Round tunnels of black glass, lava still running in channels down the floor, cracks in the walls glowing orange. It's hot enough to make a Hunter's armour tick. Rooms: The Glass Tube, The Running Channel, The Crust, The Vent Gallery; the boss room, The Magma Chamber. Likeliest near: mountain.

**The Crystal Cathedral** (`cathedral`). Pillars of clear crystal holding up a vault of it, windows of coloured crystal throwing light in every colour across the floor, and a hum that never stops. Rooms: The Nave of Light, The Prism Aisle, The Choir, The Chapter House; the boss room, The Crystal Altar. Can be one of Double Dungeons.

**The Obsidian Labyrinth** (`obsidian`). Walls of black volcanic glass, polished like mirrors, seams of red light in them, corners sharp enough to cut. Every corridor looks like the last one. Rooms: The Black Turn, The Blade Walk, The Hall That Repeats, The Red Seam; the boss room, The Labyrinth's Heart. Can be one of Red Gates and Double Dungeons.

**The Mirror Halls** (`mirror`). Mirrors in silver frames from floor to roof, a checkered floor that goes on in every reflection, and in some of the mirrors you are a step behind. Rooms: The Long Reflection, The Second Room, The Hall of Faces, The Wrong Way; the boss room, The Duchess's Glass. Can be one of Double Dungeons.

**The Wyvern Roost** (`roost`). A red sandstone canyon, its walls full of nest holes, ledges and perches all the way up, clutches of eggs as big as a person, and the beat of wings overhead at all hours. Rooms: The Canyon Floor, The Nest Wall, The Perch Ledges, The Hatching Shelf; the boss room, The Matriarch's Nest. Likeliest near: mountain. Never in the city. Can be one of Red Gates.

**The Sky Islands** (`skyisle`). Islands of rock and grass floating over a sea of cloud, waterfalls pouring off their edges into nothing, chains between them that hold nothing up. Don't look down. Rooms: The First Isle, The Chain Crossing, The Falling Water, The Windward Isle; the boss room, The Roc's Crown. Likeliest near: mountain.

**The Giant's Hall** (`giant`). A table leg like a tower, a bench you could live under, a hearth like a cave mouth and a bowl you could swim in. The giants are home. Rooms: The Boot Room, The Under-Table, The Long Bench, The Larder; the boss room, The Thane's Hearth. Likeliest near: mountain. Can be one of Red Gates.

**The Caldera** (`caldera`). The inside of a volcano, open to an ash-red sky: a lake of lava, islands of black rock in it, ash falling like snow, fire fountaining from the vents. Rooms: The Ash Slope, The Sulphur Vents, The Lava Shore, The Rim Path; the boss room, The Throat. Likeliest near: mountain. Never in the city. Can be one of Red Gates.

**The Storm Peak** (`stormpeak`). A peak of black rock inside a storm that never ends: lightning every few seconds, iron rods hammered into the rock by someone, rain going sideways, and the climb goes on above the clouds. Rooms: The Scoured Ledge, The Iron Rods, The Cairn Path, The Last Shelf; the boss room, The Summit. Likeliest near: mountain. Never in the city. Can be one of Red Gates.

**The Lich's Spire** (`lichtower`). A tower of black stone, floor on floor of it: rings of green fire on the floors, shelves of skulls and jars, a stair that winds up the outside over a drop, and at the top, a study. Rooms: The Antechamber, The Specimen Room, The Circle Floor, The Observatory; the boss room, The Study. Can be one of Red Gates and Double Dungeons.

**The Brass Bastion** (`bastion`). Walls of brass and black iron, chains thick as trees, fire pits in the courtyards, a red sky that rains ash. The demons here are an army, and this is their gate. Rooms: The Outer Gate, The Chain Yard, The Barracks of Brass, The Furnace Walk; the boss room, The Marquess's Gate. Can be one of Red Gates and Double Dungeons.

**The Starfall Crater** (`starfall`). A crater of scorched glass under a sky packed with stars, pieces of the fallen star glowing in the slopes, and an aurora that sings faintly. It's still cooling. Rooms: The Glass Slope, The Shard Field, The Burn, The Singing Rim; the boss room, The Impact. Likeliest near: farmland. Never in the city.

**The Void Rift** (`rift`). Floating shards of rock and buildings and things that might be either, over a void full of stars that are too close. Gravity has opinions here. Only S-rank Gates open onto it. Rooms: The First Tear, The Broken Stair, The Weightless Field, The Seam; the boss room, The Gap Between. Rare. Can be one of Red Gates and Double Dungeons.

**The Celestial Palace** (`celestial`). White marble and gold on islands above the clouds, colonnades open to a sky of stars at noon, bridges of light, statues of no one in particular. It is very beautiful, and it does not want guests. Rooms: The Colonnade, The Hall of Statues, The Golden Bridge, The Starlit Court; the boss room, The Throne of Light. Rare. Can be one of Double Dungeons.

`DungeonBuilder.themeFor(info)` picks the place: a break is always the street; then the kind the
incident chose (`info.dungeon`); else by the boss (`Games/BitLeveling/BossScenes.luau`), else by
the monsters' family, else a Red Gate is the snowfield, a Double Dungeon the ruin, and failing all
that by rank. Every theme id that ever worked still does (the story and practice Gates name theirs).
The door, the mark where Hunters arrive and the ring where the boss stands are lit in the Gate's
rank colour, or red for a Red Gate.

## The interface

```lua
local DungeonBuilder = require(script.Parent.DungeonBuilder)

DungeonBuilder.themes                        -- every place's id (72: the 71 kinds and the street)
DungeonBuilder.themeFor({ dungeon = id?, boss = bossId?, family = monsterFamily?, kind = "raid" | "break" | "red" | "double", rank = 1..6 })
DungeonBuilder.monstersFor(theme, rank)      -- the monster kinds that live in a place (empty for the street)
DungeonBuilder.describe(theme)               -- { id, names, outdoors, title, lore, layouts, hazard, ranks }
DungeonBuilder.plan({ rank, kind, seed, stages = card, theme?, layout? })   -- the rooms walked (above)
DungeonBuilder.layoutFor(info, rank)         -- the layout a plan picks
DungeonBuilder.budget(stages, rank)          -- the most parts they may take (a layout's too)
DungeonBuilder.Types                         -- Games/BitLeveling/DungeonTypes
DungeonBuilder.SCALE, .BOSS_SCALE, .HALLS, .SHAPES, .LAYOUT_SHAPES, .EVENTS, .LAYOUT_EVENTS, .HAZARDS,
               .ROOM_BUDGET, .LAYOUT_EXTRA, .ANNEX, .LAYOUT_KINDS, .K (what Themes/ build with)

local layout = DungeonBuilder.build({
    theme = "crypt", rank = 3, seed = 1234, origin = Vector3.new(6000, -1600, 6000), parent = folder,
    stages = { { kind = "halls", shape = "pillars", event = "hazard" }, { kind = "boss", boss = "bone_captain" } },
    red = false,                             -- optional: a Red Gate's light (also read off the boss)
})
layout.model      -- the Model, under spec.parent; its children are Room1, Room2... (Room3b: a fork's
                  -- other side; Room4x1: a dead end), and Sky
layout.kind       -- the layout it was built as
layout.entry      -- CFrame: 3 studs over the floor, 22 studs inside room 1, looking down -Z into it
layout.exit       -- Vector3: on the floor by the wall behind the entry (a ring of the Gate's light marks it)
layout.parts      -- how many Parts
layout.rooms[i] = {
    index, kind, name,                       -- "halls" | "break" | "boss"; what a HUD calls it
    center = Vector3, size = Vector2,        -- the floor's middle; its width (X) and depth (Z)
    floorY, height,                          -- the floor's top; how high the walls go
    spawns = { Vector3 },                    -- on the floor (an island's, on platforms), 18+ studs from every wall, clear of terrain
    bossSpot = Vector3?,                     -- boss rooms: on the floor, toward the far end
    door = BasePart?,                        -- every room but the last: Destroy it to open the way
    doors = { BasePart }?,                   -- every door out of it (a fork's two, a maze room's dead ends')
    shape, event?, mid?, midSpot = Vector3?, -- what it is, what happens in it, a mid-boss's spot
    near, far = Vector3,                     -- the middle of the way in and of the way on, on the floor
    nearCF, exitCF = CFrame,                 -- the same, the way in looking into the room, the way on looking out
    obstacles = { { x, z, r } },             -- the terrain, as circles to steer round
    ledge = { side, x0, x1, z0, z1, y, ramps = { { foot, top } } }?,
    highSpawns = { Vector3 }?,               -- on the ledge
    hazards = { { shape = "circle", at, radius } | { shape = "line", at, dir, length, width, order? } | { shape = "drop" } }?,
    chestSpots = { Vector3 }?, restSpot = Vector3?, cage = Model?, cageSpot = Vector3?,
    islands = { { x0, x1, z0, z1 } }?,       -- platforms (world X and Z): a fall below them is caught
    alt = room?, entryDoor = BasePart?,      -- a fork: the other side (a room like this one), the doors into each
    annexes = { { center, size, floorY, kind = "chest" | "empty", door, chestSpot? } }?,   -- a maze room's dead ends
    arena = true?, round = number?,          -- an arena: every stage's entry is the one room
}
```

`spec.origin` is the floor under the entry; rooms run down -Z from it. The same spec builds the
same dungeon, part for part.

`server/HunterLive/Dungeon.luau` walks every layout: a room wakes when someone is inside its box
(up to its roof: a tower's floors are stacked); a fork's side is chosen by walking into it and the
other is sealed; clearing a room opens all its doors (a maze room's dead ends too, and spawns a dead
end's chest); an arena's next round waits a few seconds; a collapsing hall and a run are done when
everyone is through their way on (`exitCF`), or out of time; a Hunter who falls below a floor of
platforms is put back where they last stood for 15% of their Health (`Dungeon.FALL_COST`), and a
monster that falls is put back where it started; a champion of a boss rush is its room's mid-boss
(`stage.champion`). The HUD's room count is the Gate's stages, whatever the layout.

`BossScenes[bossId]` says what each boss is in the world: `kind` (the monster), `tall` (how tall
it stands, in studs) and `scale` (that as a multiple of the monster's own model), `theme`,
and `red` for a Red Gate's boss. `BossScenes.HEIGHT` holds the built models' heights the places'
own bosses are scaled by.

## Unique bosses

Every boss in a Gate wears a look of its own over the monster kind that stands for it
(`Hunter/BossLooks.luau`).

**How a boss gets its look.** `server/HunterLive/Dungeon` has one hook beside `bossKind`, marked
`[BossLooks hook]`:
- `dressBoss` runs after the model is scaled and before it is marked as a boss.
- A place's boss is dressed by its id (`tb_<place>_<rank letter>`), at the Gate's rank.
- A mid-boss or champion is dressed as `mid_<place>`, with the smaller look.
- A classic or story boss is dressed by its own id.
- The world bosses are dressed in `WorldBoss`, as `wb_<id>`.
- An id with no recipe gets a look made from the id, the same every time.

**How a look is made.** Each look is a recipe:
- Pieces are named `name.style@where*n^rank~size`.
- A palette gives the body colour, the accent and the glow.
- A place's recipe can also name an aura and a grand piece.

**Rank.** The rank ladder adds grandeur in this order: glowing eyes, a light, an aura, the grand
piece, then a flare at S. The rank also scales the pieces.

**Limits.**
- Budget: 30 parts for a mid-boss, 48 for a boss and 60 for a world boss. The heaviest boss is the
  Seraph Engine at S, with 44 parts.
- A look only adds welded, massless, non-colliding parts. It never moves or resizes what the kind
  built.
- A weapon of its own hides the kind's weapon in that hand.
- What circles a boss, and its own wings, hang on `Spin1..8` and `LookWingR/L` joints, which
  `client/MonsterAnim` turns. MonsterAnim re-rigs a model that gets its look after it was first seen.

**Height.** A boss still stands as tall as its scene says: the kinds' own features were kept low
enough that `dungeon_build_check`'s fit holds.

![Every place's boss at its top rank, 1 of 2](images/boss_looks_places_1.jpg)
![Every place's boss at its top rank, 2 of 2](images/boss_looks_places_2.jpg)
![Every mid-boss, 1 of 2](images/boss_looks_mids_1.jpg)
![Every mid-boss, 2 of 2](images/boss_looks_mids_2.jpg)

To draw the sheets again:

```
lune run tools/vfx/boss_sheet.luau bosses [out.json] [--plain]     # every boss, as parts (--plain: its kind alone)
lune run tools/vfx/boss_sheet.luau ids=tb_toybox_e,mid_mine [out.json]
<venv>/bin/python tools/blender/boss_sheet.py grid IN.json OUT.jpg "TITLE" [cols]
<venv>/bin/python tools/blender/boss_sheet.py pairs PLAIN.json LOOK.json OUT.jpg "TITLE" ids=a,b [cols]
<venv>/bin/python tools/blender/boss_sheet.py rows BEFORE.json AFTER.json OUT.jpg "TITLE" ids=a,b   # a family
lune run tools/vfx/family_audit.luau [--all]                     # how alike a family's kinds are
lune run tests/unique_models_check                               # every boss its own, in budget
```

## Checking it

```
lune run tests/dungeon_build_check            # every place; or: ... dungeon_build_check crypt
lune run tests/dungeon_scale_check            # the walk by rank, the live rooms, the scaling
lune run tests/dungeon_types_check            # the kinds of dungeon, every layout walked, the incidents
lune run tools/dungeon_catalogue.luau         # the catalogue above, as Markdown
```

`dungeon_build_check` builds every place at ranks 1, 3 and 6 with one, two and three rooms, as a
break's street, with the tallest boss, with five more seeds, and as raids walked at ranks 2, 4 and
6 (every shape and event among them), on real Roblox instance types, and checks: the interface
above; the sizes; rooms in a line and never overlapping; one flat floor per room with nothing solid
in it but its terrain and nothing hanging low over it; the terrain never across the way through,
every piece of it listed for the monsters, a ledge's ramps from the floor up to it; every spawn and
boss spot on the floor, 18 studs from the walls, 6 from anything solid, lit, and spread out; the way
on clear but for its door, and the door spanning it; rays cast out from each room's middle at three
heights all hitting something solid; a roof over every spawn; lamps in every room; the part budget;
the same seed giving the same dungeon; every boss standing as tall as it says in a room it fits.

`dungeon_types_check` holds the catalogue (50 or more kinds, each with its own name, lore, ranks,
room names, hazard, monsters at every rank, a boss of its own at every rank in Bosses and BossScenes
and as tall as it says, a mid-boss, a codex page, its Gate's colours and a rim client/GateVfx draws,
layouts it knows; no two with the same floor and walls or the same Gate), builds every kind at every
rank it opens at with every layout it has, as a raid and as a Red Gate, within budget (the heaviest
printed by layout), walks every layout live from the way in to the boss's fall (the HUD's count, the
doors, a fork sealed, an arena's rounds, a maze's dead ends, a run, a fall from the platforms, the
champions, every floor of a tower above the last and every hall of a descent below it, the cine
sends, the raid paid), checks story and practice Gates are still chains in their own places, and
spawns 3,600 incidents over 120 lives (every kind reached, the spread printed; Red Gates and Double
Dungeons only where they fit; the card's `{gInside}` and the news).

`dungeon_scale_check` holds the walk by rank (the halls, the mid-bosses, every room standing for a
card stage), the sizes and budgets by rank (and prints them), and walks Gates on a stand-in live
city: waves, the mid-boss and the boss with their camera sends and their holds (no harm in or out
while the camera has them), the end, every affix and every room event, story and practice Gates as
written, steering round pillars and up ramps, the tactics by rank; and prints the scaling. The
integration test is `tests/abilities_check` ("walking into a Gate").

## Looking at it

There is no Studio in the build, so the pictures are made in Blender from the same Parts:

```
lune run tools/blender/dump_layout.luau -- dungeon [places] [rank=N] [walk] [layout=<kind>] [seed=N]   # -> out/dungeon.json
tools/blender/run.sh preview.py dungeon [places] [top,entry,hall,boss]
lune run tools/blender/world_layout.luau                                    # every place, for the world kit
tools/blender/run.sh world_preview.py [places] [top,entry,hall,boss] [before,after]   # with the kit on
```

`-- dungeon [places] rank=N walk` builds each place as the raid of that rank is walked (every hall
and the boss room, laid out as the place lays them, or as `layout=` says; `seed=` walks another),
and the top view shows it all: a fork's other side and a maze's dead ends too, each room's overheads
off above its own floor, and a tower from the side with its near wall off. Without them, the dump builds each place as three rooms (two halls and its boss room), stands
the game's own models in it for scale (a Hunter by the entry, a few of the place's monsters, the boss
at its size), and writes every Part and light with four cameras: from above with the roofs off, and
from a character's eye at the entry, in the second hall and in the boss room. The preview renders
them lit by nothing but the dungeon's own lights; `world_preview.py` lays the world kit over them
first. Blender's light is not Roblox's: the pictures show shape, scale and colour faithfully,
brightness only roughly (`DUNGEON_LIGHT` scales the dungeon's lamps, 4 by default: the open-sky
places read better at 1; `WORLD_VIEW=AgX WORLD_EXPOSURE=-0.3` keeps their highlights in
`world_preview.py`, as the sheets of every kind above were made).

![Three raids as they are walked: a fork, a maze, platforms](images/dungeon_walks.jpg)
