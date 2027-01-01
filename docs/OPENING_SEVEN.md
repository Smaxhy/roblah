# The opening in seven seconds

The owner's text, word for word: `docs/films/OPENING_BRIDGE.txt`. Read it first, all of it. This page says how it is built
and who builds what. Numbers every part shares (places, times, colors): `src/client/Films/Bridge/Plan.luau`.

It is a film like the others (`client/Films`, film "bridge"): the film is only sums, `Kit` is its hands, everything is made
by code from our own shapes, and nothing of it stays behind. Seven seconds by the wall clock, on every computer.

## The parts

| File | What | Who |
| --- | --- | --- |
| `Films/Bridge/Plan.luau` | where things stand, when what happens, colors | all; lead wrote it |
| `Films/Bridge/Place.luau` (and `PlaceForms.luau`) | the bridge, its cables and towers, the road and its damage, the cars, the river, the city, sunset light and haze | Place |
| `Films/Bridge/Beyond.luau` | the tunnel behind the tear: lightning, floating ruins, bent lands, great silhouettes | Place |
| `Films/Bridge/Beast.luau` (and `BeastForms.luau`) | the hand and its arm, claws, scales, glowing cracks; the eyes in the dark | Beast |
| `Films/Bridge/Tear.luau` | the tear: how it rips open, its depth, its torn edge, the air that bends, its blow over the road | Beast |
| `Films/Bridge/init.luau` | the clock, the Hunter's every movement, the lens, light from moment to moment, putting it all together | Director |
| `Films/Bridge/Cut.luau` | everything of the blade: filling up, the trail, the crescent, sparks, shattered scales, the blow; footsteps that crack the road; the name at the end and its fragments | Director |
| `Films/init.luau` (`o.wall`), `OpeningCutscene`, `init.client`, settings, mod menu, `Films/Sound`, `Films/Score`, video, guides | playing it at every start, skip and off, the sound, the way into the title | lead |

## How the parts speak to each other

```lua
local P = Place.new(kit, X)     P.at(t, T)      -- t: the picture's own time (slow while it is slow), T: the clock
local Y = Beyond.new(kit, X)    Y.at(t, T, k)   -- k 0..1 how far in; off outside Plan.T.dive - 0.1 .. Plan.T.title
local B = Beast.new(kit, X)     B.at(t, T)      B.wrist(t) -> CFrame   B.claws(t) -> { Vector3 x 4 }   B.hurt(t) -> 0..1
local G = Tear.new(kit, X)      G.at(t, T)      G.inside(p) -> boolean   G.glow(t) -> Color3, number   (what it throws on everything)
```

`X` is the Director's table: `X.low`, `X.n` (how many of a thing: 0.42, 0.7, 1 for low, mid, high), `X.pile` (client/Films/Piles),
`X.pal`. Each part only uses what it asks the kit for in `new`, and draws nothing when its time is over. A part must also
run ALONE, so that whoever builds it can look at it: give your file a small scene in `tools/films` of your own if you need one.

## What counts

1. **Readable.** Seven seconds, one action each. Big shapes, clear silhouettes, the Hunter never lost in the picture.
2. **Scale.** The hand is wider than the road is half wide. The camera is low. Something near, something far, in every moment.
3. **Warm against cold.** Sunset on everything; the tear and the blade are the only cold light. No neon walls, no flat glowing
   sheets, no rows of the same block. A glow is thin, and dark next to something darker.
4. **Weight.** Before every move a coil, after every blow something breaks and stays broken: the road, the railing, the cars.
5. **Original.** No face, name, mark or monster out of anybody's series.
6. R6 Hunter: blocky, no hands, no nose, no ears, in the player's own clothes with their own weapon (`kit:gear()` says what
   kind; a bow, a staff or fists must look right too). Nobody yet: the preset, dark outfit and a sword.

## Limits

- All of it together on "high": at most 70 shapes, 110,000 triangles, 900 pieces at once, 14 emitters; "low" a third of it.
  Place may use half, Beast and Tear a third, the Director the rest. One shape at most 9,000 triangles.
- Made ready under the loading screen in at most 5 seconds on a normal laptop. `film.at(t)` at most 4 ms a frame on "high" here.
- It must look right with mesh building refused too (Kit's stand-ins): no grey boxes standing in the picture.
  How: a pool says `only = true` (nothing stands in for this shape), `like = "plate" | "column" | "ball" | "Wedge"` (what
  does), or `instead = "brRope"` (these plain pieces are only there where that shape could not be made). Look at it with
  `PLAIN=1` before `tools/films/shoot`.
- Nothing that has to be uploaded. No asset ids but the game's own sounds and Roblox's built-in textures, as in `Kit.TEX`.

## Done when

`tests/films_check -- bridge` is green (the Director adds it), a strip of 14 pictures, one every half second, has been looked
at by whoever built the part, and the text in `OPENING_BRIDGE.txt` has been gone through line by line against it.
