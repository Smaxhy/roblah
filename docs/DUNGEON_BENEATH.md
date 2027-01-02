# THE SYSTEM, the dungeon beneath: how it is built

The owner's text, word for word, with their answers: `docs/films/DUNGEON_BENEATH.txt`. **Read it whole before you build a
part of it.** This page says how it becomes part of BitLeveling, which files there are, and what the parts promise each
other. The notes on everything else: `docs/HANDOFF.md`.

Answers from the owner: their computer is "not sure" (so: a normal laptop must run it, a phone must read it, stronger
machines get more). The Leveler of Rank Day stays; beating THE SYSTEM is a second way to become it, and only it opens the
Authority. The Authority belongs to the **player**, for ever, in every later life. And: "Also change progression for the
leveler different tasks, different experience overall stats etc".

## What happens, in order

1. **Found.** A Gate above S (or an S one, rarely) is cleared by an S-rank Hunter of Hunter Level 600 or more. The light of
   the way out doesn't come. Behind the fallen boss the wall breaks open and an ancient gate comes out of it. Nobody is ever
   told that this can happen. Nobody goes down for 75 seconds: the way out is there again. Numbers: `Config.FIND`.
   **Or by the hidden quest** (the owner, January 2027): from A rank on, in an A-rank Gate or above, THE SYSTEM's letters are
   suddenly there in the middle of it: bring this Gate's boss down. Then the way is there for certain. Numbers: `Config.QUEST`.
2. **Down.** A second dungeon that is on no map: three stretches, each stranger than the last. It ends at colossal doors.
3. **The opening film**, 47 seconds: the cathedral, the watchers, THE SYSTEM, the fall, the plate beneath, and the first fight (seventeen shots, one guardian after another, then THE SYSTEM itself: `client/Films/System/Clash`).
   It ends where the fight begins, behind your own shoulder.
4. **Phase I, the guardians.** Sentinel, Judicator, Hollow, Architect. THE SYSTEM hangs over the far edge and watches.
5. **Phase II, the Administrator.** Seven powers. It learns what you do too often.
6. **Phase III, failure**, from 20%: no armour, the core bare, the dark gone white, the plate falling apart. One last
   sphere that takes almost all of the floor unless the core is broken in time.
7. **The ending film**, 13.6 seconds (its fist, up its arm, over its head and down into the core; then the owner's ten). Then the prize, the title, a way out. One Hunter in ten thousand inherits: a film of
   its own, and the Authority.

It is a story Gate (`beneath_1`) run by the dungeon code like the Measure's: Health, falls, downs, revives, parties,
potions, marks on the floor and the boss bar are the ones everybody knows.

## Files

| What | Where | Who writes it |
|---|---|---|
| Every number somebody may change | `src/shared/Beneath/Config.luau` | lead |
| Where everything stands, the plate of 37 slabs | `src/shared/Beneath/Lay.luau` | lead |
| All words | `src/shared/Beneath/Words.luau` | lead |
| The gate behind the boss, going down together, who may find it, mod menu, prize | `src/server/HunterLive/Beneath/{init,Way,Prize}.luau` | lead |
| The place: three stretches, doors, plate, sky; slabs that break, hang and heal; gravity | `src/server/HunterLive/Beneath/{Place,Tiles}.luau`, `src/client/Beneath/{Stone,Place,Gravity}.luau` | place |
| The five bodies, two small foes, how they move | `tools/blender/mk_system.py`, `src/shared/Hunter/SystemKin.luau`, `SystemPack`, `SystemSolids`, `src/client/Beneath/Anim.luau` | bodies |
| The fight | `src/server/HunterLive/Beneath/{Fight,Guardians,Powers,Failure,Adapt}.luau`, `src/shared/Beneath/Attacks.luau`, `src/client/Beneath/FightFx.luau` | fight |
| The films, and the scene where the gate comes out of the wall | `src/client/Films/{System,SystemEnd,Inherit}/`, `src/client/Beneath/GateScene.luau` | films |
| THE SYSTEM's own interface | `src/client/Beneath/Panel.luau` | films (first version), used by all |
| The Leveler's progression and the Authority | `src/shared/Hunter/{Leveler,Authority}.luau`, `src/server/HunterLive/{Leveler,Authority}.luau`, `src/client/UI/LevelerPanel.luau`, … | leveler |

Nobody edits a file of somebody else's part. Need something of it: ask the lead. A line in a file everybody shares
(`Dungeon`, `init`, `HunterLive`, `MonsterAnim`, `MonsterKin`, `MonsterKit`, `BossScenes` …) is fine, as few as can be.

## What the parts promise each other

**Sizes** (`Lay.TALL`, studs, floor to top of the head): THE SYSTEM 32, Sentinel 19, Judicator 17, Hollow 13, Architect 16.
A Hunter is about 5. In the films they are the same bodies.

**Kinds** (`Hunter/SystemKin`, family `beneath`, `story = true`): `the_system`, `sys_sentinel`, `sys_judicator`,
`sys_hollow`, `sys_architect`; the small ones in the stretches `sys_vigil` (a statue as tall as a man and a half that
steps off its plinth) and `sys_shard` (a stone eye that hangs in the air). The same ids are the designs in `SystemPack`.
Boss id in `Bosses` and `BossScenes`: `the_system`.

**THE SYSTEM's body** has three looks, one model. Attribute `SysForm` on its model: `calm` (black stone and old metal; the
guardians' phase and the first film), `combat` (its armour risen around it), `broken` (armour off, the core bare in the
chest, pieces of it hanging loose). Four rings behind it, each on its own joint (`Ring1` to `Ring4`), turning by themselves.
Its right hand can close two fingers on a blade.

**What a body is doing**: the server sets on its model `SysAct` (an id of `Beneath/Attacks`, or `idle`, `watch`, `down`,
`rise`, `stagger`), `SysWind` (seconds until it lands), `SysImpact` (`workspace:GetServerTimeNow()` of it) and, where it
matters, `SysAim` (a place). `client/Beneath/Anim` turns that into a pose: anticipation, the blow, the follow-through, the
way back, at any frame rate. Nobody else moves its joints.
THE SYSTEM's looks are `SysForm` (`calm`, `combat`, `broken`); its rings go by that and by the act, unless `SysRings`
(`calm`, `wide`, `fast`, `stop`, `break`) says otherwise. A new act is one row of poses in `Anim.luau`; an id of `Attacks`
without one of its own gets one in `Anim.IDS`. Joints: top of `Hunter/SystemKin`. Look: `tools/blender/mk_system.py`.

**The plate** (`Beneath/Tiles`, server): `T.warn(i, secs)`, `T.drop(i, o)`, `T.hang(i, up, o)`, `T.mend(i?)`, `T.solid()`,
`T.at(p)`, `T.ground(p)`, `T.safe(p)`. Each slab is a Model `Slab<i>` tagged `BeneathSlab` with the attributes `S`
(`on`, `warn`, `off`, `hang`), `Y` (its height over the floor), `T` (server time of the change) and `N` (how often it
changed). The client draws the fall, the climb, the healing. What holds people up is the server's.

**Gravity**: attribute `Pull` on the Gate's model (`Beneath`, tagged the same): `{x: studs/s² up, from, until}` as
`PullG`, `PullFrom`, `PullUntil` on the server's clock. Each client moves its own Hunter by it (`Beneath/Gravity`); the
server moves everybody it owns. Boxes with a pull of their own in the stretches: parts tagged `BeneathPull`.

**Words to the client**: `fx = "beneath"`, with `cue = …`, through the same road as every other fx. `client/Beneath/init`
hands each cue to the part that knows it.

**Films**: `Films.play("system" | "systemend" | "inherit")`. The first ends with the camera where the game's own stands
behind a Hunter at `Lay.START` who looks toward -Z, and THE SYSTEM at `Lay.STAND` in `combat`, rings wide. The game goes on
from there: the Hunter is put where the film left them, the light and the camera come from its last look (`Film.END`).
Everybody in the Gate sees them, whole, every time (on "Cutscenes: short" the first one's last 6 seconds), each on their own
screen: Enter, B or SKIP ends it there. Two clocks: `most` is how long a computer may take to its first picture (it has to be
built), and from that picture on, which the server is told (`hwBeneath { n, begun = true }`), it has 1.6 times its length and
6 seconds. The fight is held for whoever takes longest (`D.holdOn`). Nothing of the game's screen lies over a film.
The mod menu plays the opening film and the ending in a row (`to = "all"`, `B.show`, `d.after`). After a film that ends in the dark the sound rings out (`Sound.TAIL`).

Its two changes of part are 6.4 seconds each, whole every time, and each has a blow in it that comes at you (`client/Beneath/PhaseScenes`, `BossEntrances.phaseSecs`).
`tests/beneath_film_check`, `tests/beneath_frame_check`; live: `tools/ingame/scenes/beneath_cuts` (every cut) and `beneath_film`.

## Rules for every part

- Black stone, pale white, deep violet; pale blue only in the gate's cracks. Light comes from thin cracks and small
  sources. No big glowing surface, no plain block, no cloud of sparks where a shape would do.
- The Hunter can always be told from what is behind them: a rim of light, never a dark figure on dark stone.
- Every dangerous thing is shown before it lands, on the floor and on the body, at least 0.9 s (phase III 0.75).
- Anything that moves or counts uses time, never frames. The server decides everything; a client only draws and moves
  its own Hunter.
- Everything made is taken away again: connections, parts, sounds, light, gravity, camera; also when somebody leaves,
  falls, skips, or the Gate closes in the middle of it.
- No ids of uploaded things: no meshes, pictures or sounds that the game hasn't got already.
- All ORIGINAL: no name, line, look or move of any known work. Players are R6 with blocky bodies.
- Without editable meshes (the place may not build them) everything still stands there in Roblox's own shapes.
