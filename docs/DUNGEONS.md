# Dungeons: the inside of a Gate, built from blocks

A raid in BitLeveling is a place. When a Hunter goes into a Gate, the server builds its inside
out of real, solid Parts far under the city, puts the Hunter's own character in it, and the
fight is walked and fought there (`src/server/HunterLive/Dungeon.luau` runs what happens;
`src/server/HunterLive/DungeonBuilder.luau`, described here, only builds the place).

![Every dungeon, from a character's eye](images/dungeons_sheet.jpg)

## What gets built

Rooms run in a chain away from the way in. A raid's card has its halls and its boss room; walked,
its halls become as many rooms as its rank asks for (`DungeonBuilder.plan`, below), each with a
shape and, often, something that happens in it:

| Stage | Room | Size (studs) | Walls |
|---|---|---|---|
| `halls` | a hall of the Gate: its shape's size times the rank's scale (1.6 at E to 2.5 at S): a plain hall about 155 x 175 at E, 240 x 275 at S | 34 + 3 a rank, and more for a cavern or a hall of pillars |
| `boss` | the boss room | 130 x 132 times 1.5 (E) to 2.2 (S): about 200 to 320 across | 44 + 4 a rank, and 18 over the boss's own height |
| `break` | a street (a Dungeon Break is fought in the city) | 80 x 160 | shopfronts, 40 and up |

The shapes a hall can be (`stage.shape`):

| Shape | What it is |
|---|---|
| `hall` | the plain one: one wide, the next long (a hall with no shape asked for alternates the same way) |
| `gallery` | long and narrow (about 100 x 270 at E, 160 x 420 at S); from B up, outcrops to fight round |
| `cavern` | wide and shallow, taller, with outcrops of the floor itself as cover |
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
at S, a boss room 225 to 300, a street 185; `DungeonBuilder.budget(stages, rank)` is a Gate's). The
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

## The places

| Theme | What it is | Who lives there |
|---|---|---|
| `cavern` | Limestone, masses of rock for walls, stalactites, cyan crystal growing out of everything | goblins, vermin, ogres, trolls, beetles, slimes; the Goblin Chieftain, the Cave Bat Matriarch |
| `mine` | The kobolds' diggings: timber frames, a cart road, carts of ore, lanterns | kobolds; the Kobold Tunnel-Boss |
| `nest` | Sheets of web from wall to wall and overhead, egg sacs, things wrapped and hung | spiders; the Brood Mother |
| `fort` | A timber hall: log palisade, roof trusses, banners, torches, racks of shields | orcs, high orcs, minotaurs; the Hobgoblin Captain, the Orc Warlord |
| `crypt` | Vaults on square piers, stone coffins, niches, candles, a cold green light | the undead; the Bone Captain, the Wraith Lord |
| `ruin` | A drowned temple: ankle-deep water, columns standing and broken, light coming up through it | naga, lizardfolk, golems; the Naga Matriarch, the Golem Overlord, the Lich |
| `grove` | A shrine in a forest with no sky: trunks as thick as houses, stone lanterns, a red gate | forest elves, wolves, great cats, plants; the Forest Elf Huntmaster |
| `ice` | Pillars of clear ice, icicles, a waterfall frozen as it fell | bears; the Alpha Ice Bear |
| `forge` | The dwarves' deep hall: rune pillars, channels of molten metal, gears, a furnace mouth | dwarves; the Forge-Lord |
| `hive` | Wax and resin: walls of cells, ribs meeting overhead, amber light | ants, mantises; the Hive Matron |
| `throne` | Black marble at the top of a tower: pillars, banners, a carpet to a throne | dark elves, demons; the Dark Elf Matriarch, the Hollow King, the Demon Noble |
| `snowfield` | Open snow under a sky that isn't ours (red for a Red Gate): ice cliffs, dead pines, standing ice | ice elves, giants; the Ice Elf Warchief, the Frost Giant Jarl |
| `ridge` | An eyrie at dusk: spires of rock, nests, glowing eggs | harpies, drakes; the Wyvern Queen |
| `lair` | A dragon's: basalt columns, fire running in the floor, a hoard | dragon-kin, elementals, hounds; the Dragon-kin Tyrant |
| `street` | A city street with the cordon up: shopfronts, parked cars and lamps along the kerbs, the Gate torn open at the far end | whatever came out |

Each theme has its own floor, walls, roof or sky, lamp, door and set dressing, its own names
for its rooms ("The Ossuary", "The Hall of Lids", "The Captain's Tomb"), and its own set at the
far end of its boss room (a fan of great crystals, a war seat, a furnace, a throne on its
stair, a hoard...). The door, the mark where Hunters arrive and the ring where the boss stands
are lit in the Gate's rank colour, or red for a Red Gate.

`DungeonBuilder.themeFor(info)` picks the theme: a break is always the street; otherwise by the
boss (`Games/BitLeveling/BossScenes.luau`), else by the monsters' family, else a Red Gate is
the snowfield, a Double Dungeon the ruin, and failing all that by rank.

## The interface

```lua
local DungeonBuilder = require(script.Parent.DungeonBuilder)

DungeonBuilder.themes                        -- every theme id
DungeonBuilder.themeFor({ boss = bossId?, family = monsterFamily?, kind = "raid" | "break" | "red" | "double", rank = 1..6 })
DungeonBuilder.monstersFor(theme, rank)      -- the monster kinds that live in a place (empty for the street)
DungeonBuilder.describe(theme)               -- { id, names, outdoors, title = "The Deep Forge" }
DungeonBuilder.plan({ rank, kind, seed, stages = card })   -- the rooms walked (above)
DungeonBuilder.budget(stages, rank)          -- the most parts they may take
DungeonBuilder.SCALE, .BOSS_SCALE, .HALLS, .SHAPES, .EVENTS, .HAZARDS, .ROOM_BUDGET

local layout = DungeonBuilder.build({
    theme = "crypt", rank = 3, seed = 1234, origin = Vector3.new(6000, -1600, 6000), parent = folder,
    stages = { { kind = "halls", shape = "pillars", event = "hazard" }, { kind = "boss", boss = "bone_captain" } },
    red = false,                             -- optional: a Red Gate's light (also read off the boss)
})
layout.model      -- the Model, under spec.parent; its children are Room1, Room2... (and Sky)
layout.entry      -- CFrame: 3 studs over the floor, 22 studs inside room 1, looking down -Z into it
layout.exit       -- Vector3: on the floor by the wall behind the entry (a ring of the Gate's light marks it)
layout.parts      -- how many Parts
layout.rooms[i] = {
    index, kind, name,                       -- "halls" | "break" | "boss"; what a HUD calls it
    center = Vector3, size = Vector2,        -- the floor's middle; its width (X) and depth (Z)
    floorY, height,                          -- the floor's top; how high the walls go
    spawns = { Vector3 },                    -- 10 or more, on the floor, 18+ studs from every wall, clear of terrain
    bossSpot = Vector3?,                     -- boss rooms: on the floor, toward the far end
    door = BasePart?,                        -- every room but the last: Destroy it to open the way
    shape, event?, mid?, midSpot = Vector3?, -- what it is, what happens in it, a mid-boss's spot
    near, far = Vector3,                     -- the middle of the way in and of the way on, on the floor
    obstacles = { { x, z, r } },             -- the terrain, as circles to steer round
    ledge = { side, x0, x1, z0, z1, y, ramps = { { foot, top } } }?,
    highSpawns = { Vector3 }?,               -- on the ledge
    hazards = { { shape = "circle", at, radius } | { shape = "line", at, dir, length, width, order? } | { shape = "drop" } }?,
    chestSpots = { Vector3 }?, restSpot = Vector3?, cage = Model?, cageSpot = Vector3?,
}
```

`spec.origin` is the floor under the entry; rooms run down -Z from it. The same spec builds the
same dungeon, part for part.

`BossScenes[bossId]` says what each boss is in the world: `kind` (the monster), `tall` (how tall
it stands, 10 to 30 studs) and `scale` (that as a multiple of the monster's own model), `theme`,
and `red` for a Red Gate's boss.

## Checking it

```
lune run tests/dungeon_build_check            # every theme; or: ... dungeon_build_check crypt
lune run tests/dungeon_scale_check            # the walk by rank, the live rooms, the scaling
```

`dungeon_build_check` builds every theme at ranks 1, 3 and 6 with one, two and three rooms, as a
break's street, with the tallest boss, with five more seeds, and as raids walked at ranks 2, 4 and
6 (every shape and event among them), on real Roblox instance types, and checks: the interface
above; the sizes; rooms in a line and never overlapping; one flat floor per room with nothing solid
in it but its terrain and nothing hanging low over it; the terrain never across the way through,
every piece of it listed for the monsters, a ledge's ramps from the floor up to it; every spawn and
boss spot on the floor, 18 studs from the walls, 6 from anything solid, lit, and spread out; the way
on clear but for its door, and the door spanning it; rays cast out from each room's middle at three
heights all hitting something solid; a roof over every spawn; lamps in every room; the part budget;
the same seed giving the same dungeon; every boss standing as tall as it says in a room it fits.

`dungeon_scale_check` holds the walk by rank (the halls, the mid-bosses, every room standing for a
card stage), the sizes and budgets by rank (and prints them), and walks Gates on a stand-in live
city: waves, the mid-boss and the boss with their camera sends and their holds (no harm in or out
while the camera has them), the end, every affix and every room event, story and practice Gates as
written, steering round pillars and up ramps, the tactics by rank; and prints the scaling. The
integration test is `tests/abilities_check` ("walking into a Gate").

## Looking at it

There is no Studio in the build, so the pictures are made in Blender from the same Parts:

```
lune run tools/blender/dump_layout.luau -- dungeon [themes]      # -> tools/blender/out/dungeon.json
tools/blender/run.sh preview.py dungeon [themes] [top,entry,hall,boss]
```

`-- dungeon [themes] rank=N walk` builds each theme as the raid of that rank is walked
(every hall and the boss room), and the top view shows it all. Without them, the dump builds each
theme as three rooms (two halls and its boss room), stands the game's own
models in it for scale (a Hunter by the entry, a few of the place's monsters, the boss at its
size), and writes every Part and light with four cameras: from above with the roofs off, and from
a character's eye at the entry, in the second hall and in the boss room. The preview renders them
lit by nothing but the dungeon's own lights. Blender's light is not Roblox's: the pictures show
shape, scale and colour faithfully, brightness only roughly.
