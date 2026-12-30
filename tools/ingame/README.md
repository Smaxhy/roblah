# In-game video

A fight as it plays out in the game, filmed without Roblox Studio: the real server and the real client run
in `lune` with a clock of their own, a scene file holds the keys, every picture is written down and drawn,
and every sound the game asks for is made and mixed.

    export PATH=<lune>:$PATH THREE_DIR=<node_modules/three> PYTHON=<python with numpy>
    tools/ingame/video.sh SCENE OUT.mp4 [seconds]      the whole way: 1280x720, 24 a second, with sound
    tools/ingame/sheet.sh WORKDIR 12,60,96 OUT.jpg     a look at some moments of a scene already played
    EVENTS=1 RIG_REAL=1 lune run tools/ingame/play SCENE     only played: what happens, second by second
    DEVICE=phone EVENTS=1 RIG_REAL=1 lune run tools/ingame/play SCENE OUTDIR     on a phone held upright (390x844): the scene's
                                                       keys are a thumb on the buttons, and a button that isn't there is said
    node tools/ingame/hud.js WORKDIR --lint 4          no pictures: every text that lies on another, runs off the screen or
                                                       is cut off, with its place and when (every 4th different screen)

The work (parts, screens, pictures, sound) goes to `work_SCENE` beside OUT.mp4. `SKIP=play` draws again what was
already played; with `KEEP=1` only what is missing. `PARTS=2` draws with two browsers. `SIZE=640x360` is three times as
fast: a first look.

Can you see who you are hitting? At the end of a play it says how much of the nearest foe within a blow's reach was on the
picture and not behind your own Hunter or a wall, in how many pictures it was half of it or more, and when it was gone.

What is that on the picture? Played with `WHO=8.3,15:570:40` the long beams before the camera at 8.3 s are named, and the
parts under the spot 570, 40 of the picture (1280 x 720) at 15 s. `CAMERA=1` says when the camera is pulled in, and by what.

## A scene

A file in `tools/ingame/scenes`. `arch_monarch.luau` is a whole one; `ordinary.luau` holds what most players do: a first Gate,
a pack, a mid-boss, a boss with a party for each class, a Red Gate, a street, an island, being down, the chest.

```lua
return {
	seconds = 46,          -- of film
	warm = 3.4,            -- played before the film begins (t = -3.4 .. 0 of the timeline)
	seed = 77,
	hunter = {
		first = "Rowan", class = "fighter", gender = "m", age = 27,
		monarch = "furnace", tier = 3,       -- a Monarch and its upgrade (3 is SSS+), or sub = "<subclass>"
		arch = true,                         -- the Arch Monarch, awake
		met = true,                          -- beat this place's boss before: its scenes are the short ones
		admin = { { op = "..." } },          -- anything else of the testers' menu (server/AdminTools)
		preset = "typicalB",                 -- or one of the testers' ready Hunters (AdminTools/Presets): "start", "typicalC", "bestA"
	},
	place = {
		gate = { rank = 6, dungeon = "celestial", layout = "climb", boss = true },   -- op gateIn (goal = "clear": plain halls)
		room = 2,                            -- (without boss) which hall; "mid": the one its mid-boss holds
		party = { { class = "healer", rank = 5 } },   -- who comes along
		tough = 2,                           -- the boss's Health, times this
		powers = 5,                          -- the power cards they would have picked on the way
		ordinary = true,                     -- never an enchanted boss
		moments = false,                     -- without the boss's little games for a group
		-- or go = "<place>" (op goTo), or setup = function(K)
	},
	monsters = { only = true, { id = "grave_knight", rank = 6, at = { { -6, 20 }, { 6, 22 } }, tough = 2, hard = 1 } },
	                                         -- more of them: { right, ahead } of the Hunter. only: none of the room's own
	far = 3000,                              -- how far from the lens things are still written down (620)
	farFx = 3000,                            -- the same for fire, smoke and beams (260)
	camera = { zoom = 21, pitch = -8 },      -- the player's own camera: how far out, how high it looks
	timeline = { ... },
	music = { bpm = 132, hit = 5.5, ["end"] = 41, parts = { { t = 0, level = 1 }, { t = 5.5, level = 3 } } },
	                                         -- hit: a bar begins there; level 0 to 3; false: no music
	step = function(K, t, dt) end,           -- every frame, if it is needed
}
```

A line of the timeline is `{ t = seconds, <what> }`:

| what | does |
| --- | --- |
| `press = "Q"`, `long = 0.5` | a key (its Roblox name: `One`, `LeftShift`, `Space`), held that long |
| `cast = "Q"` | a move's key, again until the server lets it through |
| `hold = "F"`, `letgo = "F"` | down, and up again |
| `blow = "click"` or `"heavy"` | a mouse button |
| `blows = 5, every = 0.34` | a string of clicks |
| `move = { to = "boss", stop = 13 }, long = 1` | walk: to `"foe"`, `"boss"`, a place or a function; or `{ ahead = 1, side = -1 }`; `{ to = "boss", away = 26 }`: to a place that far from it, the nearest with room for the camera behind you |
| `stop = true` | stand |
| `look = { at = "boss", pitch = -7, pace = 3 }` | turn the camera there, as a hand on the mouse does; `at` as for move, or `yaw`; `off = 20`: held that many degrees to the left of it (it stands to the right of you in the picture, also while locked) |
| `lock = true` | Tab, until the lock is on the strongest |
| `zoom = 26` | the mouse wheel |
| `boss = { least = 0.08 }`, `boss = { health = 0.05 }`, `boss = { own = false }` | staging: its Health doesn't fall under this share for now; is set to it; the attack of its own (every third turn) gives way to another one |
| `admin = { op = "archLit" }` | the testers' menu |
| `say = { payload }` | a message to the client as the server sends it |
| `call = function(K) end` | anything: `K.h` (the harness), `K.me`, `K.S`, `K.HL`, `K.body()`, `K.foes()`, `K.boss()`, `K.press`, `K.gauge(100)` |

Whatever stands in Workspace is drawn: parts, MeshParts out of an EditableMesh (also when its corners move, as
the films' kit does), particles, beams, trails and lamps. A new effect needs nothing here.

## What is the game's own, and what stands in

The game's own code, unchanged: the server (Gates, monsters, their minds, Health, cooldowns), the client (movement,
the camera's own additions, poses, monsters' movement, every effect, damage numbers, the screen), the places, bodies,
clothes, weapons and monsters with their meshes.

Standing in for Roblox (`world.luau`): physics (walking, falling, being thrown, walls; no ragdolls or joints with
springs), the camera's follow, raycasts, the clock, EditableMesh. For its renderer (`view.html`, `tiles.js`, `fx.js`):
three.js with a sun and its shadow, the 14 strongest lamps, fog and Atmosphere, bloom, color correction; materials
are patterns made here, not Roblox's textures; particle pictures are ours (`tools/vfx/out`). Ground written as terrain
(`WriteVoxels`) is a mesh of its heights, its water a sheet with our waves; clouds are the sky's own. Not drawn: a Highlight's
outline (its fill is), Decals, SurfaceGuis, meshes and pictures that only exist as asset ids.
For its sounds (`synth.py`): the game's sounds are ids in Roblox's library. Each is made here by its name (a whoosh, a
slam, thunder) and laid where, when, how loud and how fast the game played it. The music is ours, not the game's.
A loop that changes speed or volume is followed; a recording entered late (`TimePosition`) ends where the game wants its
last moment (every recording is `World.LONG` seconds by the clock here); `WorldSfx.breath` and `Music.duck` are heard.
The music goes by the game's own tracks: when one starts, dips and ends, ours does (`CUES` in synth.py: the fight's,
the six wings', a won fight's). `head.json` names the module that asked for each sound (`by`). A scene plays the same
every time (`seed`), so its sound can be made again without drawing: play, then `SKIP=play KEEP=1`.

## The files

`play.luau` runs a scene, on `world.luau` (the engine's stand-in, over `tools/ui/rig` and `tests/harness`) and
`capture.luau` (what a picture needs). `draw.js` + `view.html` draw the place, `hud.js` the screen
(`tools/gui_render`), `synth.py` the sound, `video.sh` puts them together.
