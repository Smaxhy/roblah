# BitLeveling: everything that still needs doing (January 2, 2027, whole handover)

For ChatGPT (or anybody who goes on with the game). Copy all of it, or let it read this file in the repository.

---

You are continuing my Roblox game **BitLeveling**: a life you play from birth, in a world where Gates open and Hunters clear
the dungeons behind them. Life cards like a life sim, a 3D city to walk, real-time fights in dungeons, islands, Monarchs.

## 0. Start here

- **Repository:** `Smaxhy/roblah`. **Branch with the game:** `claude/ecstatic-davinci-cwtaud` (not `main`).
- **You do everything from here on.** Claude has stopped. Nobody else changes the code.
- **If you already have a branch** (`codex/first-20-minutes`): first merge the newest
  `claude/ecstatic-davinci-cwtaud` into it. Keys, tips, birthdays, the first Gates and rank-ups changed there on January 2.
  Keep both sides, then run `life_story_check`, `first_tips_check`, `early_gates_check`, `start_safe_check pc` and `phone`.
- **Work on a branch of your own**, made from that one, named `codex/<what you do>`. Don't push to the game's branch and
  don't rewrite anybody's history. One task, one branch, small commits.
- **Read first:** `docs/HANDOFF.md` sections 0 to 5 (what exists, how to build, where things are), then only the section or
  page named with your task below.
- **Languages and tools:** Luau, built with Rojo 7.4.4, tested with Lune 0.10.4. Python 3 for a few checks.
- **Build:** `bash tools/build_game.sh BitLeveling --no-test` makes `build/BitLeveling.rbxlx`.
- **Before every commit:**

```
lune run tests/compile_check
python3 tests/spelling_check.py
python3 tests/handler_names_check.py
python3 tests/wait_paths_check.py
python3 tests/safety_scan.py src/shared/Games/BitLeveling     (must be 0 hits)
```

  and the tests named with your task. Never run `city_check`.
- **A test that passes isn't proof.** Nobody has seen the newest version in Roblox Studio yet. If you can't open Studio
  either, say so, and tell me exactly what to look at.

### Rules that always hold

1. Build on what is there. Never throw out or undo work that exists. The character creator keeps its layout.
2. Everything is original: no names, characters, places, music or looks from any anime, manga, game or film.
3. Bodies are blocky (R6), no hands, round head, no nose, no ears. No ready-made outfits to pick from.
4. Nothing of a Hunter before age 12. The class you pick in the creator is the class you get.
5. Ranks: E to B are common, A about 1 life in 100, S about 1 in 200, the Leveler about 1 in 250.
6. Only Mages fly. Everybody else rides a mount. Monarchs stay very strong.
7. No effect, weapon or monster may be a plain block. Little neon. The interface is blue. Nothing moves when you hover.
8. Simple words, short texts, American spelling. No window may be empty or lie over another one, on PC and on a phone.
9. It must run on a normal laptop, with up to 16 players.
10. Don't touch game pass ids or the list of admins. Don't upload or publish anything.
11. Never skip or weaken a test to make it pass.

---

## A. My play test of January 2: what is fixed, and what is still open

"Fixed" means: in the code and through its own tests. **Nobody has seen any of it in Studio.** So A1 is the first job: go
through this list in the game. If you can't open Studio, give me the list to check, with exactly where to go.

| What I reported | State | Where to look |
|---|---|---|
| Monsters in dungeons had no models | fixed; play for an hour, see A2 | any Gate |
| Monsters too bright, freezing, plain shapes while loading | fixed | any Gate |
| Floating, flickering, misplaced pieces in dungeons | fixed | at least five kinds of Gate, also "roots" and "cavern" |
| Health halved on entering, alarm that never stops after a Gate | fixed | any Gate |
| Bosses too long and too strong, Hunter too weak | fixed; maybe too easy on Hard now | one boss of every rank |
| Boss scenes' animation | fixed, one camera fault open (A6) | boss arrivals and last blows |
| Early Gates boring, faster double rank-up | fixed | E and D Gates |
| Mage ultimates slow, Restless Grave, C flash, camera in ultimates | fixed | every ultimate once |
| Clothes, accessories, slow creator | fixed, small things open (A7) | creator, gear page |
| House view, signs, buildings, shops | fixed, small things open (A7) | home, every street |
| Summoner: saved monsters, lineup, failing, MP drain, looks, spacing | fixed, small things open (A3) | Necromancer, Gravecaller |
| Events of its own for each Monarch | in, for 19 Monarchs | as a Monarch |
| Keys explained, own guild easy to find, reason to age up | in | F1, guild page > YOUR OWN, the +1 YEAR button |
| Every life's story nearly the same | better, still repeats (A4) | several lives in a row |
| Kettlehorn: volcano raised by a man from THE SYSTEM, films, map | fixed, see A5 | mod menu > New |
| No damage on Kettlehorn, bosses by number of players | fixed | island alone and with friends |
| Signs on the boats, fog on Jeju, PLACES YOU KNOW | done | island start, DO page |
| THE SYSTEM as a hidden quest from A rank | in | mod menu, THE SYSTEM's row > Quest |

### A1. See all of it in Studio

Go down the table. For each line: works, or a picture and what is wrong. Fix what is wrong before anything in part B.

### A2. Monsters' models over a long time

The likely cause was `src/client/KitDresser.luau`: after 1.5 GB more memory it took every model away until you left. It now
only thins out the city and ends by itself. Play for an hour. If models still go, read the output window for lines that
begin with `[BitLeveling] dresser:` or `[BitLeveling] kit:`; they say why.
Tests: `kit_runtime_check`, `monster_wear_check`, `monster_solids_check`, `dungeon_float_check`.

### A3. The summoner's monsters

Fixed: each has a place of its own; when all of them attack one monster, 0 to 2% still overlap (it was 10%). No flash when they
follow you from far away. Saving them, the lineup, failing and the MP drain are in. Still open:

1. `raised_room_check` fails now and then (1 of 3 runs) at "nobody was fetched through the ground for it": in a big fight a
   blocked one counts as stuck after about 5 seconds. Look at `astray` in `src/server/HunterLive/Risen.luau` and `Ranks.apart`
   in `src/shared/Hunter/GraveRanks.luau`. Letting blocked ones strike from the second row fixed that, but broke "stuck
   against something" in `necro_check`.
2. Is the MP drain fair, and the chance that raising fails? Nobody has measured it: `lune run tools/bench/subclasses`.
3. Look at a called lineup fighting in a Gate, in Studio. No picture of it was ever made.

Tests: `raised_room_check`, `raised_keep_check`, `monarch_tales_check`, and `necro_check` (its time limit of 6 ms fails on a busy
computer).

### A4. Lives still repeat

On January 2 14 cards were added: a second first sign for each of five illnesses, five goodbyes, and four more ways to
retire. In the same two test players, cards seen in three or more of eight lives went from 212 to 129 (part of that is chance:
the lives came out differently too). About one card in thirteen still repeats. What is left is mostly Gate and raid cards
(`Events/Incidents.luau`: always the same title and the same three choices), the guild story (`Saga_Guild`), school and its
graduation (`Act_School`), and birthdays.

To do: for each of those moments at least three versions, each with a real choice and result, short text. A moment that may
happen only once in a life gets `one = "name"` in its rules (see `llw_retire` in `Events/Loop_Work.luau`). Measure with
`lune run tools/eight_lives`. Then `life_story_check`, `life_loops_check`, `variety_check`, `story_check`, `lore_check`.
**Done when** it is fewer than one in twenty.

### A5. Kettlehorn's map

Fixed: the lava lies in basins and no longer moves like a slab, leaning rocks no longer have an upright invisible block, the
way under the great wave is clear, and people go round obstacles. `lune run tests/island_faults_check kettlehorn late tell`
lists every place that is left (also `jeju`, `saltwind`). It passes, but it allows unseen walls at up to 6% of the places.

Still open:

1. **The stone wave** (about x -160 to -560, z 560 to 780): hidden `HeldStone` blocks don't all match the drawn rock. On
   January 2 it got 420 blocks instead of 256 and tighter ones on its steep front (`Boilover.slabs`), which took away about a
   fifth of the unseen walls (1,896 places left). Look first at its ends by the sea. More blocks alone won't solve it: try
   pairs of wedges that follow each four-corner exactly. Tests: `boilover_check` (no hole), `island_faults_check`.
2. Boulders, basalt, trunks, crags and the crater's rim rocks (`RimTooth`) are off at some edges. You stand up to 2.8 studs
   above the edges of the Skillet's crust plates.
3. `StairSeal` (58, 34, 406), `RimSeal` and `HarborSeal`: do these closed ways look closed, or like invisible walls?
4. Nothing new warns you before the lava rises; there is only the gauge.
5. **Saltwind:** the first rope bridge's planks start sunk in the grass (about -336 to -362, 375); a hall column stands in the
   lake cave's way (188, -668), with room to go round; look at the old watch store's door.
6. `bellows_check` failed one line on its last run: a Monarch wins in 2.1 minutes, the test wants at least 2.2. Run it again.
   `island_hard_check` has no result on the newest version.

In Studio: walk the whole island once on foot and once on a mount, with people beside you, and watch the lava rise and fall.
Files: `src/server/HunterLive/Kettlehorn.luau` and `Island*.luau`, `src/client/LavaWorld.luau`,
`src/shared/Hunter/LandSkin.luau`, `LavaSkin.luau`, `Boilover.luau`. Read `docs/LAVA_ARC.md` and `docs/HANDOFF.md` section 17.

### A6. The camera in one boss scene

In `tb_orchard_e`'s last blow the camera is inside the boss's head for about 10 pictures of 89 when a rock stands at one
spot. Cause: in `src/client/LastBlow.luau` (about line 1120 to 1180) the swing shot calls `clearEye`, which pulls the camera in
toward the boss. Keep a least distance, or swing to the other side. Replay: `lune run tests/boss_scenes_check lens tb_orchard_e fighter`.

### A7. Small things left

- A loose braid stands off the head; a choker, gloves and a few earrings are hidden by big clothes; a small skin-colored
  spot on top of the hair.
- 4 of about 490 signs in the city are partly covered; a small flicker at shop edges; tree crowns look blocky.
- Rocks and crystals are blocky when Roblox refuses to build meshes ("Allow Mesh / Image APIs" off).
- Extreme difficulty is still very long in weak gear. Hard may be too easy now: judge it by playing.
- The short version of Kettlehorn's crossing was never looked at in a picture.
- New tips over a live fight, and the key names on the Class, Skill tree and Moves tabs, were never looked at either.

### A8. Tests that did not run to the end on the newest version

Run each once, four at a time at most, and fix real faults: `island_hard_check`, `birthday_check`, `variety_check`, `bellows_check`,
`screens_check`, `press_check`, `main_story_check`, `lore_check`, `chapters_check`, `ui_size_check`, `hover_check`,
`dungeon_types_check`, `one_body_check`, `hair_fit_check`, `body_gear_check`, `people_look_check`, `far_figures_check`,
`avatar_check`, `first_screen_check`, and every `ult_fx_check base 1/6` to `6/6`.

`dungeon_build_check` takes over 20 minutes and reports things standing in the open floor of some halls (`ArenaSeal`,
`BossRing`, `FloorMark`, for example in "bamboo"). Find out whether these are only flat marks on the floor, which the test
should then allow by name, or whether you really bump into them.

---

## B. Bigger tasks, in this order

Parts of B2 to B8 were begun before. What was saved then is on GitHub and **not** in the game:

| Task | Branch with unfinished work |
|---|---|
| B2 childhood | `claude/wip-s-childhood-open` |
| B3 One That Got Away | `claude/wip-s-gotaway-open` |
| B4 fights on the screen | `claude/wip-s-fights-open` |
| B5 screens | `claude/wip-s-windows-open` |
| B6 Old Bellows | `claude/wip-s-lava-open` |
| B8 necromancy | `claude/wip-s-necro-open` |
| B12 tests | `claude/wip-s-sweep-open` |

They are older than the game. Look with `git log` and `git show` at the last commit, take the idea or the piece you need by
hand, and never merge one whole.

### B1. The first 20 minutes

You did this one. What is left: merge the newest game branch into it (section 0), explain the three tests that fail, push
it, and check in Studio that the first five Gates explain themselves.

### B2. A childhood you play

Three short moments before age 12 that you walk and do yourself instead of reading, and at most 28 cards in all. At least
three versions of each, so the next life is different. Who has lived before can press READ IT, and "Skip to 12" stays. Plan:
`docs/EARLY_MID.md`, part 1. Begun on the branch `claude/wip-s-childhood`: look at what is there first.

### B3. The One That Got Away

A monster of your own that escapes at E rank and comes back stronger at D, C and B, with signs of it in between. It is in
the game. To do: play all of it once, check that it always comes back, that it remembers what you did, and that the last
meeting feels like an end. Plan: `docs/EARLY_MID.md`, part 2. Code: `src/server/HunterLive/GotAway.luau`.

### B4. Ordinary fights on the screen

For every class, at a low, a middle and a high rank, on PC and on a phone: is every blow seen and felt, does any effect hide
a warning on the floor, does the camera get stuck, does anything lie over the buttons? Fix what you find. Scenes to play
without Studio: `tools/ingame/`.

### B5. Every other screen

Draw every screen for PC and phone and go through them one by one: nothing empty, cut off, overlapping or hard to
understand. `lune run tools/ui/screens -- --list` shows all of them, `--states NAME --png --out DIR` draws one.

### B6. Old Bellows, Kettlehorn's boss

His entrance has to be a real event, and nobody should ever wait more than 6 seconds for something to do in his fight. Read
"Old Bellows, blow by blow" in `docs/LAVA_ARC.md`. Code: `src/server/HunterLive/IslandBellows.luau`. Test: `bellows_check`.

### B7. The Arch Monarch and the invading Monarchs

- The Arch Monarch is the strongest mode, for the Leveler, on Z: six wings, every element, moves of its own. Check every
  move in Studio, and that the wings are always there and never hidden by the crown's fire.
- The four Monarchs that invade the city every hour must feel far stronger and break more. One has been timed; do the other
  three: how long each fight takes, and where it gets boring.
- Read `docs/MONARCHS.md`, `docs/MONARCH_INVASION.md`. Code: `src/client/ArchFx/`, `src/server/HunterLive/Invasion/`.

### B8. Necromancy and the other classes

Raising what you beat must be as strong and as useful as any other class, from the first hour to the end. Then the other
classes: each does one thing nobody else can, and you feel it in every fight. Read `docs/HANDOFF.md` sections 34 and 35.
Don't change damage in single moves without reading `docs/BALANCE.md`: there is one damage model for everything.

### B9. The Shattered Sky

A land in the sky from E to S rank, made from your own art pack. It is in the game. To do: walk all six regions, check the
ground, the ways between the islands, falling down, the monsters and the last boss, and connect it better to the life's
story. Read `docs/BIG_LANDS.md`. Code: `src/server/HunterLive/Sky*.luau`, `src/client/SkyWorld.luau`.

### B10. THE SYSTEM's hidden quest (new today)

From A rank on, in a Gate of A rank or above, THE SYSTEM can suddenly give you a hidden quest: beat this Gate's boss, and
the way down opens. About 1 such Gate in 8, never more than 14 without it. To do: try it alone and with friends, and check
that an A-rank Hunter has a chance down there. Numbers: `src/shared/Beneath/Config.luau` (`QUEST`). Read
`docs/DUNGEON_BENEATH.md`. In the mod menu: THE SYSTEM's row, **Quest**.

### B11. Ten Gates to Remember

Ten new dungeons for E, D and C rank, as an art and data pack. The whole task is in `docs/chatgpt/TEN_GATES.md`. This one
needs no knowledge of the code, so it is safe to do beside everything else.

### B12. One full test of everything

Run all tests in `tests/` once, four at a time at most, and look at every failure. These were failing before today:

| Test | What is wrong |
|---|---|
| `boss_scenes_check` | only the camera lines of A6 should be left |
| `ult_fx_check base 1/6` | 4 lines on an older version: run it again |
| `scene_sound_check` | 1 line |
| `form_check` | 2 balance points |
| `buffs_check` | 6 lines |
| `dungeon_scale_check`, `scaling_check`, `special_lives_check` | numbers that have drifted |
| `monster_models_check` | the monster `ga_latchkey` |
| `weapon_load_check` | 2 lines |
| `system_bodies_check` | too many triangles |
| `plain_fx_check`, `fx_faults_check` | too slow: they need more than 20 minutes |

---

## C. What you give me at the end of each task

1. The name of your branch, and the commit.
2. What you changed, in plain words, and where in the game I can see it.
3. Which tests you ran and what came out, also the ones that failed.
4. What you couldn't check, and what I should look at in Studio.
5. What is still open.
