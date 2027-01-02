# The same game on every device

What a phone, a laptop and a strong PC each draw, how the game picks a level, and what a new model must bring.
The rule: a level changes how the game looks and never how it plays. Damage, rewards, speed and timing are the same on all of them.

## The levels

Settings has Auto, Low, Medium and High (`src/client/Graphics.luau`; its table `PROFILE` is the only place these numbers live).

| | High | Medium | Low |
|---|---|---|---|
| Triangles in view, at most | 800,000 | 350,000 | 150,000 |
| World models laid near you (PC, phone) | 2,340, 900 | 1,092, 420 | 572, 220 |
| Others drawn in full, then in the middle version | 5, then 12 | 2, then 6 | none, then 2 |
| Monsters drawn in full | the 12 nearest | the 4 nearest | none, all in the far version |
| World lamps burning | 50 nearest | 26 nearest | 14 nearest |
| Shadows | all | big things | none |
| Soft light round the sun | yes | no | no |
| Sparks and smoke | all | 70% | 40% |
| Far townsfolk | all | 75% | 40% |

You always see yourself in full.

One place is a little over its budget today: a full island arc on Low on a PC, 16 players and 20 monsters in view, 151,400 triangles. The test holds it to that number, which may only go down; the player's own figure is about 12,000 triangles now. Streets, rooms, bosses and a phone everywhere are under 150,000. A corner of Market Street has more houses in view than the street that was measured first: 160,000 on Low on a PC with 16 players and its usual crowd, 147,000 on a phone. The same corner in chaos (wreckage, barriers, smoke, a guild's patrol, hardly anybody else out) draws no more than that: 160,000 and 142,000, and 345,000 on Medium.

What never changes, on any level: the marks on the floor before a blow, a monster's wind-up, a boss's outline and weak spot, loot, names and Health of your party, and the weapon in a hand. A boss's own light and the light of a way out always burn. Where lamps go out on Medium and Low, the shade is lifted to make up for it.

## Auto

Auto starts from what the device is (a small touch screen starts Low, a tablet Medium, a PC Medium; Auto goes to High only when Roblox's own graphics slider is at 8 or more). Then it watches the frame rate.

- Down one step after 2.5 seconds under 45 frames a second (High) or 31 (Medium). Under 22 it goes straight to Low.
- Up one step after 20 steady seconds at 48 or more (Low) or 56 or more (Medium). If that was too much, it waits longer before it tries again: one minute, then two, up to fifteen.
- It waits while you strike, are struck, or the window isn't in front, so nothing changes in the middle of a blow.
- A level you choose yourself always wins.

## The same game at any frame rate

Anything that moves or counts uses time, never frames. `tests/frame_rate_check` plays the dash, the roll, the air dash, the slide, 59 weapon lunges, attack speed and flight at 20, 60 and 144 frames a second and compares them. The server never takes damage, speed or time from a player's device.

## What a new model must bring

**A weapon** in someone else's hand is put together from its pieces (`Hunter/ArmJoin`): one mesh for what shines, one for metal and one for the rest, near by from its lighter meshes and far off from its plain blocks; what floats or swings is its own. About 3 meshes where it was 7 (near) or 11 blocks (far). Your own, a menu's and a film's keep their pieces, and so do the few that come apart or change color while they are used (`ArmJoin.APART`).

**A monster or a boss** with a design of its own (`tools/blender/mk_*.py`, HANDOFF section 24) is up to 7,500 triangles (a boss 10,500: `tests/monster_models_check`) and has a second body of Roblox's own shapes, which shows from afar, on Low, and wherever meshes can't be built: about 1,800 triangles from afar and 3,400 near on Low, up to 13,000 near on High (`tools/blender/mk_solids.py` fits it, `tests/monster_solids_check` measures it, `tests/device_budget_check` counts every place with and without meshes). One without a design, built from kit roles, gets its far version by itself: `tools/blender/pack_kit.py` makes a lighter copy (`<role>_lite`, about a seventh of the triangles) of every hard mesh over 90 triangles, and `client/KitDresser` swaps by distance. You need to: Close by it is one mesh a joint and one for all that shines on that joint (about 13); past the nearest few (`MonsterKit.full`) it is the same body on fewer joints (`MonsterKit.weave`, `STAYS`: shins go with thighs, forearms with arms, a jaw with its head), about 8 meshes where it used to be some 32 shapes. The shapes show while those are being made, and wherever a place may build no meshes.
1. keep a mesh under 640 triangles, and a whole monster near 10,000 (a boss near 27,000);
2. keep plain parts under the meshes that look right on their own. They are what shows furthest off;
3. put what a player must read (eyes, weak spot, the arm that winds up) in its own part with its own colour, not in a mesh's detail;
4. run `world.py`, then `pack_kit.py`, then `tests/device_budget_check`.

**An outfit.** Its near, middle and far versions all come from `Hunter/GarbFar` (`tests/far_figures_check`). Near you a person is woven: one mesh for each limb and way of shining, about 25 to 35 meshes and 12,000 triangles with the weapon for a Hunter, about 10 and 3,700 for a townsperson (`GarbFar.NEAR` holds the two budgets). The pieces that show the most for what they cost keep their full mesh; the rest come in their middle shape. A cape stays a piece of its own, because it swings. Only a menu's picture has every piece by itself.

**A weapon.** Full in your own hand, its light mesh (`MeshLite`) in someone else's, plain blocks far off.

**A dungeon theme or a building.** A dungeon room under 70,000 triangles on Low. Roblox balls are dear (about 320 triangles, against 12 for a block): for small lamps and flames use blocks or `Builder:glow`. A long chain or a gear that hangs twenty times in a room should stay under 600.

**A lamp.** Put it in with `Builder:light`, so it counts. Mark it `KeepLamp` only if a player would be lost without it.

**A screen.** Under 1,200 interface objects. Lists should build only the rows that show.

**A place players own.** Up to 3,000 triangles near on High, 1,200 on Medium and Low, and 200 from 150 studs away.

## Checking

- `lune run tests/device_budget_check` fails when a street, a Gate room, a boss room or an island goes over. Add `-- table` for every number.
- `lune run tests/graphics_check` tests the levels and Auto, `tests/frame_rate_check` the frame rates.

These count what the real builders make, with everything in view drawn, nothing hidden behind buildings. They can't see how long a graphics card takes.

## Only Studio or a real device can show

- Frame time on a real phone, and the time scripts take in a big fight (the MicroProfiler).
- Memory after ten minutes in the city. The client stops adding models at 2,000 MB on a phone.
- Heat and battery on a phone.
- Whether 16 lamps on Low look bright enough in the crypt and the cavern.
