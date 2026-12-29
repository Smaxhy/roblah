# Big Lands: the plan for huge islands, open areas and giant dungeons

The wish: places so big that you **need** a mount or flight, not just want one.
This file is the plan and the rules. Nothing in it is built yet, except what the table "What we already have" lists.

## 1. How big is big

Real speeds in the game today, in studs a second: an S-rank on foot 28 (more with good legs), the best mount 64,
a Mage in flight 46 to 90 (about 1.65 times that while the boost lasts). The city is 2,554 studs across,
Saltwind and Jeju about 2,600.

| Land | Across | On foot (28) | Mount (60) | Flight (72) |
|---|---|---|---|---|
| Island today | 2,600 | 1 min 33 s | 43 s | 36 s |
| Medium land | 6,000 | 3 min 34 s | 1 min 40 s | 1 min 23 s |
| **Big land** | 12,000 | 7 min 9 s | 3 min 20 s | 2 min 47 s |

12,000 across is the target. Bigger only makes empty road.

## 2. Why you need a mount there

Distance alone is boring. Every big land uses at least three of these:

1. **Deep ground.** Tall grass, snow or sand halves your speed on foot. Hooves and paws don't care.
2. **Something is coming.** A storm wall, a flood or a herd crosses the land. You see it from far off, and you ride.
3. **Gaps.** A canyon a great beast can leap, a person can't. Flyers cross it. On foot you take the long way round.
4. **Prey that runs.** Bosses and caravans that move all the time. You catch them from the saddle.
5. **A giant that walks.** A boss as big as a building crosses the map. You ride along its legs and climb it.

New for mounts:
- **Long gallop**: four seconds straight ahead on open ground and the beast goes up to 96. A turn or a hit ends it.
- **One charge from the saddle**: ride something down, jump off into your first move.
- **Call it back anywhere**: V, and it comes running from behind you.

Fair for everyone: Mages fly, but strong wind over some regions forces them low. Whoever has no beast yet (below
Level 20) gets one lent at the first camp. A friend can ride behind you.

## 3. The first three

### A. The Hollow Steppe (open land, for riders)
12,000 by 8,000. Endless grass over a hollow world: where the ground breaks, you look down into another sky.

| Region | What it looks like | What you do there |
|---|---|---|
| Gate Camp | tents and banners round the way in | borrow a beast, take jobs, race for the best time |
| The Whispering Grass | grass over your head, paths only animals know | hunt a pack that hunts you |
| Salt Mirror | a white lake one inch deep, the sky in it | nothing hides here: a duel with a rider boss |
| The Rib Road | a dead giant's bones, a road through its chest | ambushes from above, a merchant caravan to guard |
| Lantern Canyon | a crack 90 studs wide, lights far below | leap it, fly it, or climb down for the best chests |
| The Standing Herd | a thousand stone horses, one of them breathes | find the one that is alive: the rarest mount |
| The Edge | the grass ends, and so does the world | the last boss, on a piece of land that is breaking off |

- **The storm wall**: every 12 minutes, 8,000 studs wide, told two minutes before. Inside it: no sight, strong monsters, the best loot.
- **The walker**: a boss 180 studs tall that crosses the steppe in 20 minutes. Ride beside it, break its knees, climb.
- **Story in four acts**: the caravan that never arrived, the riders without faces, the walker's heart, the Edge.

### B. The Shattered Sky (islands in the air, for flyers and great beasts)
About 60 islands between 80 and 900 studs, up to 1,500 apart in height. Mages fly. Everybody else leaps from wind
stone to wind stone on a great beast, or rides the sky whale that passes every five minutes. Fall, and the wind sets you
down on the lowest island: nobody dies from falling.

### C. The Under-Realm (one giant dungeon)
Five caves, each about 2,000 studs, with roofs 400 high: a glowing forest, a black sea you cross by boat, a city hung upside
down, a river of glass, a throne. No corridors. Camps inside, so a group can stop and go on another day. This is
the first Gate where mounts are allowed.

## 4. The way it is built

**What we already have**
| Piece | Where | Used for |
|---|---|---|
| Land from a height rule (hills, paths, caves, pads) | `server/HunterLive/IslandLand` | the shape of every land |
| Island stories in acts, tasks, films | `IslandActs`, `IslandOps`, `IslandDuty` | stories and jobs |
| The map loaded ahead of whoever is fast | `FarSight` | gallop and flight without freezes |
| Every place told to every player | `CityLife.addPlaces` | name, light, music, wind |
| Beasts that run, tails, the Mounts window | `BeastGait`, `TailMotion`, `Stable` | riding |
| Own servers for a group | `FriendServers` | one land, one server |

**What is new**
1. **A server of its own for each big land.** The city alone is about 45,000 parts and the server holds them all. A big land starts as
   the same game with the city left out.
2. **The ground is Roblox Terrain.** Hills as blocks would need far too many parts at this size. Terrain can still be seen from far
   away when it isn't loaded. The height rule stays the same as for the islands.
3. **Regions wake and sleep.** The land is cut into tiles of 1,500 studs. Trees, ruins and camps of a tile are built when
   somebody comes within 1,800 studs, and put away a minute after the last one left.
4. **Monsters are only numbers until you are near** (400 studs). Then they get a body.
5. **Camps**: light the fire once, and you can travel to it, come back to life at it and save there.
6. **A map** that fills in as you ride, one compass line at the top, and a light beam over your goal. No other screens.

**The limits (tests will hold them)**
| | Phone | PC |
|---|---|---|
| Parts awake on the server | 20,000 | 20,000 |
| Parts of one tile | 3,000 | 3,000 |
| Monsters with a body near one player | 14 | 24 |
| Loaded round you | 512 studs | 512 studs |
| Longest walk without anything to see or do | 20 seconds of riding | same |

## 5. Order of work

Each step can be played before the next one starts.

1. **Test field**: 6,000 studs of bare Terrain on its own server. Measure build time, memory and gallop on a phone.
   *This has to be tried in Studio: Terrain can't be run where I work, so the first numbers come from you.*
2. **Riding**: long gallop, charge, a second rider, a beast that comes running: done, and in the city and on the islands
   already. Still to come with the first land: deep ground, lent beasts.
3. **Tiles, camps, map and compass.**
4. **The Hollow Steppe**, three regions first (Gate Camp, Whispering Grass, Salt Mirror) with the rider boss.
5. **The storm wall and the walker.**
6. The other four regions and the story in four acts.
7. **The Shattered Sky.**
8. **The Under-Realm.**

If step 1 is too slow on a phone: the land becomes 6,000 across with the same seven regions closer together. The rest of the plan
stays as it is.

## 6. What could be modeled outside (ChatGPT or anyone else)

One zip each, with a list of names and sizes, original designs only:
- **Steppe set**: 12 grass and rock pieces, 6 giant bones, 8 tents and banners, 4 bridges, 3 broken towers.
- **The walker**: one giant with separate legs, knees, back and heart, at most 20,000 triangles, all joints named.
- **Riders without faces**: 4 riders and 3 dead beasts, plus the rider boss.
- **Sky set**: 10 floating rock shapes, wind stones, a sky whale with a platform on its back.
