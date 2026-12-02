# Dungeons: the inside of a Gate, built from blocks

A raid in BitLeveling is a place. When a Hunter goes into a Gate, the server builds its inside
out of real, solid Parts far under the city, puts the Hunter's own character in it, and the
fight is walked and fought there (`src/server/HunterLive/Dungeon.luau` runs what happens;
`src/server/HunterLive/DungeonBuilder.luau`, described here, only builds the place).

![Every dungeon, from a character's eye](images/dungeons_sheet.jpg)

## What gets built

Rooms run in a chain away from the way in, one room per stage of the raid:

| Stage | Room | Size (studs) | Walls |
|---|---|---|---|
| `halls` | a hall of the Gate | about 90 x 110, a little bigger with rank; one wide, the next long | 35 to 41 high |
| `boss` | the boss room | 130 x 132 or more | 40 to 50: 14 over the boss's own height |
| `break` | a street (a Dungeon Break is fought in the city) | 80 x 160 | shopfronts, 40 and up |

Every room is **one flat, open rectangle of floor**. Monsters steer in straight lines, so
nothing stands in a room but along its walls (within 10 studs of them): no steps, no pits, no
pillars in the middle. What hangs from a roof hangs 14 studs up or more; what lies on a floor
(a carpet, rails, a pool of light, shallow water) is a mark that can be walked through.

Between two rooms is one wall 8 studs thick with a straight opening **20 wide and 16 high**, and
in the opening the **door**: one solid Part (bars, a slab with the Gate's seal, or a wall of the
Gate's light). Destroying that one Part opens the way; what is on it goes with it.

Walls are solid all round, and every room has a roof: a ceiling, or, for the places under a sky
(the snowfield, the eyrie, the street), an unseen lid at the walls' height with the sky itself
60 studs above it. That sky is a dark box round the whole dungeon that glows by itself: the
server's own sky is never seen from inside, and its sun never reaches the floor.

**Light** is the place's own: lamps hung on an even grid over every room (unseen ones under a
sky), plus its torches, crystals, fires, windows and glowing things, all PointLights; and neon.
The Lighting service is never touched (it is everyone's). Because a dungeon has no light but
these, every surface is made a shade lighter than it would be under a sun.

A three-room dungeon is 250 to 420 Parts (the budget is 450), all anchored. Decoration nobody
can reach has `CanCollide`, `CanQuery` and `CanTouch` off.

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

local layout = DungeonBuilder.build({
    theme = "crypt", rank = 3, seed = 1234, origin = Vector3.new(6000, -1600, 6000), parent = folder,
    stages = { { kind = "halls" }, { kind = "boss", boss = "bone_captain" } },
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
    spawns = { Vector3 },                    -- 12 to 18, on the floor, 18+ studs from every wall
    bossSpot = Vector3?,                     -- boss rooms: on the floor, toward the far end
    door = BasePart?,                        -- every room but the last: Destroy it to open the way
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
```

builds every theme at ranks 1, 3 and 6 with one, two and three rooms, as a break's street, with
the tallest boss, and with five more seeds, on real Roblox instance types, and checks: the
interface above; the sizes; rooms in a line and never overlapping; one flat floor per room with
nothing solid in it and nothing hanging low over it; every spawn and boss spot on the floor, 18
studs from the walls, 6 from anything solid, lit, and spread out; the way on clear but for its
door, and the door spanning it; rays cast out from each room's middle at three heights all
hitting something solid; a roof over every spawn; lamps in every room; the part budget; the same
seed giving the same dungeon; every boss standing as tall as it says in a room it fits. The
integration test is `tests/abilities_check` ("walking into a Gate").

## Looking at it

There is no Studio in the build, so the pictures are made in Blender from the same Parts:

```
lune run tools/blender/dump_layout.luau -- dungeon [themes]      # -> tools/blender/out/dungeon.json
tools/blender/run.sh preview.py dungeon [themes] [top,entry,hall,boss]
```

The dump builds each theme as three rooms (two halls and its boss room), stands the game's own
models in it for scale (a Hunter by the entry, a few of the place's monsters, the boss at its
size), and writes every Part and light with four cameras: from above with the roofs off, and from
a character's eye at the entry, in the second hall and in the boss room. The preview renders them
lit by nothing but the dungeon's own lights. Blender's light is not Roblox's: the pictures show
shape, scale and colour faithfully, brightness only roughly.
