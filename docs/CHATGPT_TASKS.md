# Tasks for ChatGPT (working in the owner's Roblox Studio)

> **Skyline on the Codex branch** · [Build and handoff](skyline/README.md) · [Open tasks](skyline/TASKS.md) · [Test results](skyline/TESTS.md)
> The earlier notes below may describe another branch or older controls.


Claude builds features in this repo from the cloud and can't see Studio. You work in the owner's
Studio. The owner split the work like this:

**ChatGPT (you): how it looks.** Cities, VFX, dungeon layouts, character design.
**Claude: the coded systems.** Skills and abilities, classes, upgrades, Monarchs, combat code,
forge, economy, shop, auction, guilds, events and story, NPC AI, server logic, tests.

## Who edits which files (so we never overwrite each other)

| Yours (ChatGPT) | Claude's |
|---|---|
| `src/server/HunterLive/Map.luau`, `CityLife.luau`, `Npcs.luau` (city crowd look/placement), `Homes.luau` and `Residences.luau` (building look), `Themes/` | `src/server/HunterLive/Dungeon.luau` (dungeon rules, monsters, rewards), `GateAccess.luau`, `WorldBoss.luau`, `Allies.luau`, `Travel.luau`, `init.luau`, `src/server/*.luau` |
| `src/server/HunterLive/DungeonBuilder.luau` (room shapes, layouts, routes, entrances) | `src/shared/Hunter/Abilities*.luau`, `Subclasses`, `Ladder`, `Progression*`, `MonarchMoves`, `Forge`, `Weapons`, `WeaponLevels`, `Enchants`, `Builds` |
| VFX: `src/client/SkillFx.luau` (look only), `FxLayers`, `FxRecipes`, `FxSprites`, `FxTextures`, `GateVfx`, `CombatFx`, `WeaponFx`, `PlayerFx`, `RunFx`, `PostFx`, `DungeonMood`, `LightGuard`, `src/shared/Hunter/FxTexturePack`, `VfxAssets` | `src/shared/Engine/`, `src/shared/Games/BitLeveling/` (events, story, lore), `src/client/UI/` screens' logic |
| Characters: `src/shared/Hunter/R6Rig`, `Outfit`, `TailoredMeshes`, `Looks`, `Accessories`, `Wardrobe`, `PersonLooks`, `OneLook`, `WeaponModels` (look), `src/client/UI/R6Creator` (look options) | `tests/` (tell Claude if a test blocks a look change) |
| City backdrops: `BackdropCity`, `BackdropSkyline`, `SceneArt`, `Cinematics` (camera/look) | |

When a skill needs a new effect, Claude gives it a shape id and colours in `SkillFx`/`FxRecipes`
with a simple placeholder; you make it look great without changing the skill's numbers or timing.

## What to work on (yours)

- **Cities:** higher quality, better layout, new street and district names (original, not the
  owner's old City game), multiple cities to travel between (Claude codes the travel itself).
- **VFX:** every skill, ultimate, awakened mode, Gate, boss and hit looks great. Layered,
  textured, not plain neon blocks; keep the neon toned down. The owner's reference videos asked for
  a blue flame aura, glowing chains with a rune circle, faceted crystals, tapered beams, orb/ring/dome
  shields, and anime wind swirls when sprinting.
- **Dungeon layouts:** not always boxes; multiple entrances, branching routes, hubs with side
  wings, secret passages, shortcuts, levels up and down. Keep the room data the server needs
  (rooms list, doors, spawn points, obstacles) so monsters and parties still work.
- **Character design:** hair that never breaks (under hats, helmets, hoods), bold outfits by class
  and rank (S-rank looks legendary), faces that show in the creator, limbs and weapons fitting.

The rest of this file is the Studio testing you do alongside that.

## Rules (always)

- **The character creator stays as it is now** (`QuickStart`, `BirthSteps`, `R6Creator`): the owner asked
  for the earlier creator back (Dec 15). Don't redesign its layout, country cards or city list. New look
  options (colours, hair, outfits) can be added inside the existing look editor without changing its layout.

- Work on your own branch, e.g. `chatgpt/work`. Never push to `claude/ecstatic-davinci-cwtaud`.
- The owner's game (their `bitlibe.rbxl`) is the base. Never revert or remove their work.
- Canon rules: the player is never Sung Jinwoo, the System or the Shadow Monarch. No canon
  guilds or characters as friends, rivals or bosses. Canon events only appear as news.
- Keep text simple (young players) and Roblox-safe.
- Read `docs/HANDOFF.md` (how the game is built) and `docs/REQUESTS.md` (everything the owner asked for) first.

## 1. Play-test and report (most important)

Open the newest build in Studio and play it start to finish. For every problem, add an entry to
`docs/STUDIO_REPORT.md` and push it:

```
### <short title>
- Where: <screen / place / step>
- What happened: <what you saw>
- Expected: <what should happen>
- Output: <the exact red/orange lines from the Output window>
- Screenshot: <file in docs/studio_shots/ if useful>
```

Go through at least:
1. Loading screen, intro (skip button, music, one Gate), title menu.
2. Character creation: every step, country pick, family and talent spins, birth era.
3. Ageing years, events, Rank Day at 12 (orb cutscene), the licence in the same card.
4. Walk the city: enter, leave, enter again. Taxi, homes, leave home onto the street.
5. Forge (city forge and home forge): buy a weapon, upgrade stars, enchant.
6. Shop, bag, gear screen, quick sell, auction, creating a guild.
7. A Gate: police and barriers around it, walking in, fighting, boss, loot, crystals, leaving.
8. Abilities and the skill tree: every class, ultimates, awakened skills.
9. Weapons in the hand: swords, lances, spears, maces, staffs, healing weapons; M1 combos.
10. Dying in the city and in a Gate. Going back to the main menu.
11. Two players together (Studio's Test > Clients and Servers, 2 players): party, shared Gate, revive.
12. World bosses and server events in the city.

## 2. The startup health lines

When you press Play, the Output window prints `[BitLeveling] health:` and `[BitLeveling] kit:` blocks.
Copy them into the report every time. They say which parts loaded and which failed.

## 3. Blender models

Check whether the 3D models show (characters, outfits, weapons, monsters, buildings) or the game
falls back to blocks. If they're blocks, try the steps in `HOW_TO.txt` (publish the place, turn on
"Allow Mesh / Image APIs", or the plugin's PUT THE 3D MODELS IN button) and report what the
`[BitLeveling] kit:` lines say.

## 4. Look and feel (by eye)

Screenshots plus a note for anything that looks off: lighting too bright or dark, neon glare,
camera too close or shaky, screens overlapping or not filling the window, text cut off, icons
showing as empty boxes, hair or clothes clipping, animations that look stiff.

## 5. Fixes in Claude's files

If you find a bug in one of Claude's files (table above), don't fix it there: put it in the report
with the Output lines, and Claude fixes it. Small fixes in your own files are fine; one commit each.

## Model fixes asked by the weapons code (Dec 15)

The weapon grip code (`src/shared/Hunter/WeaponGrips.luau`) now holds and carries all 90 families. These
models need an art fix (yours):

- Whip: no coiled model, so it hangs to the ground when carried.
- Parasol: no closed model, so it sits open on the back.
- Warhammer beak and lotus leaves: they push the carried weapon off the back.
- Tower shields: the longest axis runs corner to corner (the code works around it; a straight mesh is better).
