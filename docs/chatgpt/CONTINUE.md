# BitLeveling: everything that still needs doing (January 2, 2027)

For ChatGPT (or anybody who goes on with the game). Copy all of it, or let it read this file in the repository.

---

You are continuing my Roblox game **BitLeveling**: a life you play from birth, in a world where Gates open and Hunters clear
the dungeons behind them. Life cards like a life sim, a 3D city to walk, real-time fights in dungeons, islands, Monarchs.

## 0. Start here

- **Repository:** `Smaxhy/roblah`. **Branch with the game:** `claude/ecstatic-davinci-cwtaud` (not `main`).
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

## A. The bug list from my play test (January 2)

**Claude is finishing these right now.** Take one only if I tell you so, or you will both change the same files. "In" means
it is on the game's branch and passes its own tests, but still has to be seen in Studio.

### A1. Monsters' models in dungeons (most important)

- **What I saw:** every monster, boss and raised monster was plain pale shapes instead of its model.
- **Most likely cause, fixed:** after the game had used 1.5 GB more memory, `src/client/KitDresser.luau` took away every
  monster's model until you left. It now only thins out the city and ends by itself. Also changed:
  `src/shared/Hunter/KitFromData.luau`, `src/shared/Hunter/MonsterKit.luau`.
- **To do:** play for an hour in Studio and check that monsters keep their models. If not, read the output window for lines
  that begin with `[BitLeveling] dresser:` or `[BitLeveling] kit:`. They say why.
- **Still open:**
  - monsters are washed out or nearly white in some Gates (too much light, too many highlights);
  - the plain shapes shown while a model loads must look right too, with no piece missing or in the air;
  - monsters a summoner raised look bad: big glowing parts, hard to recognize.
- **Tests:** `kit_runtime_check`, `monster_wear_check`, `monster_solids_check`, `monster_models_check`.

### A2. Dungeons

- In: monsters no longer freeze; less light beside bosses.
- Still open: walls, doors and props that float, stand in each other, flicker or come up through the floor. Go through at
  least five kinds of dungeon. Files: `src/server/HunterLive/DungeonBuilder.luau`, `DungeonLandmarks.luau`,
  `DungeonScenes.luau`, `Themes/`.

### A3. Clothes and the character creator

- In: no dark patches or skin on top of the sleeves, accessories sit on what you wear, the creator answers faster.
- Still open: the loose braid that stands off the head; a choker, gloves and a few earrings are hidden by big clothes; a
  small skin-colored spot on top of the hair.
- Two tests fail at a count and have to be looked into: `lune run tools/ui/look_flow` (1,212 of 1,269 pieces have a way to get them)
  and `look_pics_check`.
- Not finished: `one_body_check`, `hair_fit_check`, `body_gear_check`, `player_look_check`, `people_look_check`,
  `far_figures_check`, `avatar_check`, `first_screen_check`.

### A4. The house and the city

- In: you no longer look outside or under the map at home; signs, shop fronts and houses put right.
- Still open: the last corners where the home camera sees through a wall (`room_camera_check`; a fix is made and will be
  merged), and a walk through every street in Studio for signs inside walls, black beams and empty walls.

### A5. Fights

- In: bosses fall sooner and hit less, a Hunter hits a little harder, boss scenes don't snap, early Gates have moods and a
  dare, a young Hunter can go up two ranks at once.
- Still open: play one boss of every rank and time it. Nobody should need more than a few minutes in ordinary gear.
- **Tests:** `boss_scenes_check`, `dungeon_scale_check`, `scaling_check`.

### A6. Moves and ultimates

- In: Mage ultimates are lighter and start sooner, Restless Grave strikes, C dodges without a flash, the camera doesn't
  jump in an ultimate.
- Still open: try every ultimate once in Studio and list what stutters, shows nothing or comes late.
- **Tests:** `ult_fx_check`, `ult_camera_check`, `plain_fx_check` (slow).

### A7. The Summoner Monarch

- In: a window for monsters you keep for good, a lineup, a chance that raising fails (higher for strong ones), MP drain
  while they are out, a place of their own for each, and a story and a Gate for every Monarch.
- Still open: how the raised ones look (A1), and the knight who should join you (fixed, will be merged).
- Files: `src/server/HunterLive/Risen.luau`, `src/client/RaisedLook.luau`, `src/shared/Hunter/GraveRanks.luau`.

### A8. The life part

- In: a page with every key (F1), each key taught when you first need it, a second way to your own guild, more different
  openings, birthdays that bring something, and the last seven lives are remembered so they don't repeat.
- Still open: `life_story_check` fails at "a year has room for three": with the new birthday cards, a year sometimes shows
  too many cards. Either the birthday card takes the place of another one, or that rule has to be written anew on purpose.
- Then: play five lives in a row and write down every card you saw twice.

### A9. Kettlehorn, the lava island

- In: a huge man from THE SYSTEM (Korvane) raises the volcano, cutscenes no longer leave you inside the mountain, rocks
  have no invisible walls, a strong Hunter does real damage alone, and bosses go by how many players are there.
- Still open: the lava that moves up and down like a slab, pieces that float, the way under the great wave, and people who
  walk badly there. Also look for the same faults on Saltwind and Jeju.
- Read: `docs/LAVA_ARC.md`, `docs/HANDOFF.md` section 17. Files: `src/shared/Games/BitLeveling/LavaRules.luau`,
  `src/server/HunterLive/Island*.luau`. Tests: `island_hard_check`, `island_wild_check`, `bellows_check`.

---

## B. Bigger tasks nobody is working on (best for you to start)

They are in the order I would do them.

### B1. The first 20 minutes

Play it as somebody who knows nothing. Write down every moment that is boring, unclear or has too much text, then fix it.
In the first 5 minutes there must be a fight or something to do, and at every moment one clear next step. Read
`docs/EARLY_MID.md`. **Done when** a new player gets through the first five Gates without asking anything.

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
| `boss_scenes_check` | 7 lines (may be fixed by A5) |
| `ult_fx_check base 1/6` | 4 lines (may be fixed by A6) |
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
