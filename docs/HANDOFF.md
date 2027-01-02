# BitLeveling: handoff and how to keep going

> **Skyline on the Codex branch** · [Build and handoff](skyline/README.md) · [Open tasks](skyline/TASKS.md) · [Test results](skyline/TESTS.md)
> The earlier notes below may describe another branch or older controls.

This is the one page to read if you pick the project up yourself, or start a new Claude Code
session on it. It is kept up to date after every merge, so whatever is on the branch matches it.

- **Branch:** `claude/ecstatic-davinci-cwtaud` on `smaxhy/roblah`. Everything finished is pushed
  there. No pull request has been opened.
- **Last updated at commit:** see `git log -1 -- docs/HANDOFF.md`.
- **Deep docs:** [`BITLEVELING.md`](BITLEVELING.md) (every system), [`STUDIO_AND_BLENDER.md`](STUDIO_AND_BLENDER.md)
  (plugin, Blender, meshes, bridge), [`BITLEVELING_CANON.md`](BITLEVELING_CANON.md) (the canon research),
  [`CONTENT_GUIDE.md`](CONTENT_GUIDE.md) (how to write cards and events).

---

## 0. State of the game (Jan 1, 2027)

A short map of what exists now. The sections below go deeper. What the owner asked for and where each thing stands:
`docs/REQUESTS.md`, section 0. What is half done: section 29.

**Since Dec 17**

| System | What it is | Where | Check |
|---|---|---|---|
| Ways a move plays | over a hundred kinds of behaviour, each with its forms, its own look and its own sounds; no two moves of a kit alike | `Hunter/MovePlay.luau`, `MovePlays.luau`, `Plays*.luau`, `server/HunterLive/Plays*.luau`, `client/PlayFx*.luau`, `PlayVoices.luau` | `move_play_check`, `play_fx_check` |
| Monarchs | three for each class and a fourth for the Mage (section 34), with moves, forms, auras and outfits | `Hunter/Reigns*.luau`, `server/HunterLive/Reigns/` | `monarch_check`, `monarch_outfit_check` |
| Monarch Invasion | a world event: warning, torn sky, waves, a towering Monarch, the ten seconds. Once an hour on every server; also from the mod menu (City) | `Hunter/Invasion/`, `server/HunterLive/Invasion/` (its strength: `Monarch.luau`, what it breaks: `Smash.luau`), `client/Invasion/`, `docs/MONARCH_INVASION.md` | `invasion_check`, `invasion_smash_check` |
| Bosses at the top | they learn, each has a trick of its own, an attack of its own, a last tenth (section 31) | `server/HunterLive/BossRules.luau`, `BossRuleBook.luau`, `BossMoves.luau` | `boss_rules_check` |
| The endgame's story | the Monarchs against the Measure; act 1 of 5 is in (section 32, plan: `docs/ENDGAME_ARCS.md`) | `Games/BitLeveling/MeasureArc.luau`, `server/HunterLive/Measure/` | `measure_act1_check` |
| Choices | a Gate you skip or leave has its price in the street and in your life (section 30) | `Games/BitLeveling/Fallout*.luau` | `fallout_check` |
| Family, stories you play, rare cards | sections 19 and 28 | `Family.luau`, `Tales.luau`, `LifeStory.luau`, `client/UI/HunterScenes.luau` | `life_loops_check`, `tales_check`, `variety_check` |
| Auction with the city | NPCs sell and bid (section 26) | `server/HunterLive/` (section 26 names the files) | `auction_check` |
| Rank and class | nothing of a Hunter before 12; you wake up as the class you picked (section 27) | `Engine/HunterWorld.luau`, `client/UI/QuickStart.luau` | `before_twelve_check` |
| Gear on the body | what you put on shows at once, in the city and in a Gate; EQUIP wherever you get something | `server/HunterLive/init.luau` (`refreshGear`), `client/UI/PutOn.luau` | `gear_on_body_check`, `put_on_check` |
| City signs and shop fronts | every sign's words free and whole, nothing in the air, no two faces in one plane, no board without words; shapes of the packed street meshes taken piece by piece (`tools/blender/box_props.luau` writes `Hunter/PropShapes.luau`) | `Map.luau` (`shopFascia`), `CityDetail.streets`, `SolidKit`, `WorldKit` | `city_seen_check [list] plain\|near\|mid\|far`, pictures: `tools/ingame/city_shots` |
| The camera in a home | nothing between your head and it, glass too; the windows' view is a closed box | `client/RoomCamera.luau`, `PlayerCamera.post`, `RoomShell.view` | `room_camera_check [home]` |
| Drawn without meshes | where a place may not build meshes, people, monsters, weapons and the city stand in Roblox's own shapes, fitted to the real ones | `Hunter/SolidKit.luau`, `GarbWedges.luau`, `MonsterKit.luau`, `client/FxShipped.luau` | `solid_kit_check`, `garb_wedges_check`, `monster_solids_check`, `plain_fx_check` |
| Friends | a server of their own, one party, the next Gate by one press, three Gates in an evening (`docs/FRIENDS.md`) | `server/HunterLive/WithFriends.luau`, `NextGate.luau`, `Together.luau` | `two_friends_check`, `with_friends_check` |
| Music | one style, never silent in a Gate, a mood for each kind of moment (`docs/MUSIC.md`) | `Hunter/Score.luau`, `client/Music.luau`, `MusicWatch.luau` | `music_check` |
| THE SYSTEM, the dungeon beneath | a secret arc: an old gate behind the boss of an S Gate or harder, a dungeon on no map, a 47-second film with your first fight in it (`Films/System/Clash`: seventeen takes; `Clash.new(X, set)` tells any other fight the same way, `Films/SystemEnd/Climb` does), four guardians, THE SYSTEM in two more phases, an ending film, a prize, and one chance in 10,000 to inherit (`docs/DUNGEON_BENEATH.md`; every number to change: `shared/Beneath/Config.luau`; for the owner: `tools/package/THE_SYSTEM.txt`) | `server/HunterLive/Beneath/`, `client/Beneath/`, `client/Films/{System,SystemEnd,Inherit}`, `shared/Beneath/` | `beneath_*_check`, `films_check`, `heir_menu_check` |
| The Leveler's own progression | its own tasks, experience and stats, for everybody who is the Leveler; and the Authority on top, only from THE SYSTEM: five trials, five abilities that grow, ten missions, kept for ever (`docs/LEVELER.md`) | `shared/Hunter/{Leveler,Authority}.luau`, `server/HunterLive/{Leveler,Authority}.luau`, `client/UI/LevelerPanel.luau` | `leveler_*_check`, `authority_check` |
| Store | seven things for Crystals, no Robux needed | `Games/BitLeveling/Store.luau`, `server/Store.luau`, `client/UI/Social.luau` | `store_check` |

**What was there before**

| System | What it is | Where | Check |
|---|---|---|---|
| Association | standing in six tiers (Registered to Pillar), the levy on Gate income, quests, bounties, medals, a pension | `Games/BitLeveling/Association.luau`, `server/HunterEstate.luau`, `server/HunterLive/Association.luau`, `client/UI/AssociationUI.luau` | `association_check` |
| Crafting | mana crystals as materials: refine, craft scrolls and gear parts, use them | `Games/BitLeveling/Crafting.luau`, `server/HunterEstate.luau` (`crView`, `crCraft`, `crRefine`, `crUse`) | `crafting_check` |
| My places | homes, buildings, relics and the auction on one screen. Each place has a lot in the city (three lanes of six), a street side and an inside that grow by tier, one decision a year, callers, trouble, staff, set spots | rules: `Games/BitLeveling/Assets.luau` (prices, effects), `Property.luau` (what happens there), `Homes.luau`; server: `HunterEstate.luau` (`as...`, `pl...`), `HunterLive/PlaceRooms.luau`, `Homes.luau`; looks: `Hunter/PlaceLook.luau`, `PlaceInside.luau`, `client/PlaceSets.luau`; screen: `client/UI/PlacesUI.luau` | `property_check`, `places_live_check`, `homes_check`, `assets_check` |
| Hunts and work | the Association's missions and exams, sponsors, a hired Hunter, the Big Hunt, Red Gates (about 1 live Gate in 50) | `Games/BitLeveling/HunterWork.luau`, `server/HunterLive/Hunts.luau`, `Missions.luau`, `WorkKit.luau`, `client/WorkBoards.luau` | `big_hunt_check`, `red_gate_check`, `missions_check` |
| Travel | the taxi, the City Line and the Ferry Harbour in the city; other cities by the travel desk; the arc islands only by relief boat | `server/HunterLive/Travel.luau`, `WorldTravel.luau`, `IslandHarbor.luau` | `travel_check`, `world_travel_check` |
| With friends | WITH FRIENDS on the title, or Friends in the city: ask, they say yes, PLAY TOGETHER moves everyone to a server of their own (`server/FriendServers`, a reserved server; the save is let go first and opened again if it fails, `server/SaveMoves`). Alone you are on a public server. Rankings, guild wars' week, island records, the auction and big news are the same on every server (`server/Worldwide`, failed writes in `server/Outbox`). Teleports only work in the published game: what to turn on and a five-step test are in [`FRIENDS.md`](FRIENDS.md). `tests/friends_server_check`, `tests/friends_live_check` |
| Arcs | the three island arcs (Saltwind, Jeju, Kettlehorn: section "The island arcs") and the Old Crowns invasion | `server/HunterLive/IslandArcs.luau`, `IslandOps.luau`, `SaltwindIsland.luau`, `Jeju.luau`, data in `Games/BitLeveling/IslandArcs.luau`; `Arcs.luau`, `HunterWork.luau` | `island_arcs_check`, `island_ground_check`, `island_seat_check`, `arcs_check`, `arcs_live_check`, `arc_stages_check` |
| Guild wars | a player guild against an NPC guild or another player guild: three points, waves, the master, peace terms. **A recruit won in a war is a real NPC ally** (`life.gw.roster`, two walk into your raids: `Dungeon.bringRecruits`). **A defending player guild's points are guarded by NPC Hunters** (`GW.guardPlan`). An NPC guild fights with its real people, in uniform and by name, its master last | `Games/BitLeveling/GuildWars.luau`, `GuildPeople.luau`, `server/HunterLive/GuildWars.luau`, `GuildFolk.luau`, `client/UI/GuildWar.luau` | `guild_war_check`, `who_comes_check` |
| Skill filter | one rule for every list of moves and stars: only what fits your class, subclass, weapon and schools. **Every Fighter and Tanker weapon has an art group now** (Axe Arts, Hammer Arts beside Sword, Spear, Fist, Shield) | `Hunter/SkillFilter.luau`, `Hunter/Abilities.luau` (`Abilities.ARTS`) | `skill_filter_check` |
| Damage and balance | **one damage model**: six groups that add inside and meet once, soft caps, a ceiling a blow by rank, armour as points, monsters set against a typical Hunter and fixed by the Gate's rank, kind, difficulty and how many opened the room, never by how strong they are. Never multiply damage elsewhere: add to a group | `Hunter/Scaling.luau`, `server/HunterLive/Power.luau`, `HunterPressure.luau`; every table in [`BALANCE.md`](BALANCE.md) | `scaling_check` |
| Stats and builds | seven stats that each do something in a Gate and in life; weapon letters (S to E) and requirements; armour weight and load; build points by Hunter Level, taken back for a fee; 18 named builds. The STATS tab of the skills screen (`client/UI/BuildPanel.luau`) | `Hunter/Attributes.luau`, `server/HunterLive/Power.luau` (`hwBuild`, `hwBuildSpend`, `hwBuildReset`, `hwBuildPick`, `hwBuildWeapon`) | `build_check` |
| Skill jobs, Focus, combos, the road | every move opens, builds, spends, controls, guards or finishes; Focus; twelve combos between states; mastery III twists and VIII encores; something every few Hunter Levels | `Hunter/SkillKit.luau`, `Hunter/Milestones.luau`, `server/HunterLive/init.luau` (`combo`, `PW.focus`) | `build_check` |
| Weapons | 90 families, stars and Shiny, elements, enchants, weapon levels, how each is held and carried | `Hunter/Weapons.luau`, `WeaponGrips.luau`, `WeaponLevels.luau`, `WeaponModels.luau`, `Forge.luau` | `weapons_check`, `weapon_grip_check`, `forge_check`, `enchant_check` |
| Items | capes and boots as slots, sets, the Gear page (opens from the Hunter hub) | `Hunter/Wearables.luau`, `WearablesMore.luau`, `Builds.luau` | `items_check`, `builds_check` |
| NPC AI | NPC Hunters with real movesets on both sides, party roles, bosses that read the fight, Hunter-killers | `Hunter/NpcHunter.luau`, `NpcMoveset.luau`, `server/HunterLive/NpcHunters.luau`, `Allies.luau`, `MonsterAI.luau`, `BossMind.luau`, `Killers.luau` | `npc_ai_check`, `coop_check` |
| Opening | the card after the birth, the family's tie to the first Gate, a mystery thread that pays off in the thirties, NEXT GOAL | `Games/BitLeveling/Opening.luau`, `OpeningData.luau`, `server/Opening.luau`, `client/UI/NextGoal.luau`, `OpeningPanel.luau` | `opening_check` |
| Daily goals | three a day from seven, reset by the real day, Mana for each and a family name roll for all three | `Games/BitLeveling/DailyGoals.luau`, `client/UI/Goals.luau` | `opening_check` |
| Titles | over 130, on the player's record across lives. New: Queensbane, Crownbreaker, Hunt Podium, Out of the Red, The Second Hall, War Banner, five for the Association's tiers, three for the class upgrades | `Hunter/Progression.luau` (`TITLES`), `server/HunterLive/Progress.luau` (`factsOf`, `P.count`) | `progression_check` |
| Rank Day and Gate ranks | E, D, C and B are all common (27 / 26 / 24.5 / 21 in 100), A about 1 life in 100, S about 1 in 200, the Leveler 1 in 250. Gates lean low: mostly E to C; the live city fits its mix to the Hunters walking it (`HW.liveRankWeights`) | `Games/BitLeveling/Spec.luau` (`rankDay.weights`, `eraRank`), `Engine/HunterWorld.luau` | `rankday_check`, `hunterworld_check` |
| Graphics | Settings > Display > Graphics: Auto, Low, Medium, High. It turns the other modules' knobs (effects, cloth, kit meshes, shake, sprint zoom) and thins particles, lights, shadows and the far crowd for this client. Auto measures the frame rate | `client/Graphics.luau` | `graphics_check` |
| Rides | the Mount key (H) gets on the best ride you own or off it; a RIDE button on the dock. Help is F1 now | `Hunter/Rides.luau`, `Hunter/Controls.luau`, `hwMount` in `server/HunterLive/init.luau` | `rides_check` |
| Signs | every board the code stands in the street: one title line, a line under it, a dark face. `Kit.free` and `Kit.claim` keep signs out of each other | `server/HunterLive/WorkKit.luau` | `signs_check` |
| Movement and controls | animation in code, a dash, the game's own shift lock, keys you can change | `client/PlayerAnim.luau`, `Locomotion.luau`, `Dash.luau`, `ShiftLock.luau`, `Binds.luau`, `Hunter/Controls.luau` | `anim_check`, `controls_check` |

**How to test.** One check: `lune run tests/<name>`. Before a commit: `lune run tests/compile_check`
(0 syntax errors) and `python3 tests/safety_scan.py src/shared/Games/BitLeveling` (0 hits). The
checks with a live server are slow (a few minutes) and heavy on memory: run at most four at once.
Never run `city_check` by habit: it builds the whole city.

**The test rigs and the owner's Studio rules.** Several older checks build their own small fake
server. The owner's Studio place changed a few rules those rigs did not know; a rig needs all of
these or its live part fails for reasons that are not bugs:

- a blow lands at the end of the swing's wind-up: after `"attack"`, move the clock on about 0.6 s
  and flush again before looking for the hit;
- the server reads the clock from the global `workspace` (`GetServerTimeNow`), tweens an enchanted
  boss's aura (`TweenService:Create`) and makes GUIDs (`HttpService:GenerateGUID`);
- data modules that hold directions (`Hunter/WeaponGrips`) must be loaded with `Vector3` set, or
  nobody can walk out into the city ("City still loading");
- a move also waits for a Hunter Level (`@level<N>` in the trait set): give the record XP;
- a new weapon is stored, not put in the hand; a Red Gate is not shown as red until found out; one
  world boss in four is enchanted (far more Health); seven world bosses wear a bestiary body.

`tests/live_rig.luau` already does all of this: new checks should use it.

**Needs a look in Studio (cannot be judged from here).**

1. A guild war between two player guilds: the guards stand on the points, fight only the
   attackers, and a new one walks in after one falls.
2. Win a war against an NPC guild with three kills or the master down, then walk into a raid: the
   recruit comes in beside you and says a line. The war screen lists the roster.
3. A Fighter with an axe and a Tanker with a mace: the Axe Arts and Hammer Arts show in the move
   lists and cast. They draw with their shape's plain effect.
4. The owner's Mage moves (Solar Thread, Winter Fan and the rest) play a placeholder effect: the
   shape in its element with a flash. They need a real look.
5. The trade screen (Play Together): the ticks are drawn icons now, not typed glyphs.
6. The titles page: the new titles, with how each is earned.
7. Settings > Display > Graphics: on Low the sun's shadows go, far cars and citizens thin out
   past 80 studs (they must come back when you walk up), particles and small lamps drop. Check a
   laptop really gains frames, and that Auto settles on a level after about eight seconds.
8. Press H in the city with a bike in the bag: the speed changes and a toast names the ride.
   Press again: it is put away. With no ride: the toast says where to buy one.
9. The boards by the Association's door: none stands in another, each title is one line and
   can be read from the street. A world boss's memorial stone reads "HERE FELL <NAME>" with
   the place under it, and its prompt says "Memorial stone".
10. Rank Day over a few lives: C and B come up often; the live city opens mostly E to C Gates.

**What is left.**

- Never put a function on a table the server sends to the client (`pack.activityCategories` is
  one): it breaks the client's hello. `pack.doTrim` lives on the pack for that reason.
- A client cannot change the streaming radius; if laptops still struggle, lower
  `Workspace.StreamingTargetRadius` in Studio (512 now).

- For ChatGPT (looks): real effects for the placeholder signatures (`SkillFx.PLACEHOLDER` lists
  them) and for the sixteen new art moves; guard and recruit outfits in a guild's colours; the
  model fixes in `docs/CHATGPT_TASKS.md`.
- For code: several older checks still fail (see the list of rig rules above).
  Most are older rigs that need the rules above; a few are real gaps (bestiary entries for the
  owner's newer monsters, accessories that draw nothing).

---

## 1. What the game is

BitLeveling is a Roblox **BitLife-style life sim in the Solo Leveling world**, with a **live,
walkable 3D city** on top.

- **The life sim (menus, a year at a time):** you are born, grow up, awaken (or don't), get a
  licence, join a guild, climb E to S, and end in one of 83 fates. Every life has a story: a
  question asked in childhood, tested at the awakening (or at not awakening), pressed in
  mid-career and answered at the end, with one big branching arc in each of five acts. Leveling happens through the
  menus, like BitLife. A Gate's boss and a duel are fought **turn by turn, by hand**: each turn
  you pick ATTACK, a class SKILL (for MP), GUARD, a POTION, an ORDER to your party, or PULL OUT
  (GIVE UP in a duel), seeing the boss's next move first (INCOMING). Quick taps make a hit
  stronger (the timing bar) or a heavy blow softer (the brace ring); an end boss's phase change
  brings a short minigame (weak point, weapons locked, rune seal, power crystals) and its fall
  a finishing move. Small checks on event cards are still one power bar.
- **The live city (real time):** your own R6 character walks a multi-district city. Gates open,
  break, and spill monsters; you fight them with combos, dodges, blocks, skills and lock-on.
  If your guild holds a Gate, you get an alert and a cutscene, then walk into the dungeon and
  fight through it yourself. An end boss's (and a world boss's) phase change brings a **boss
  moment** everyone in the fight plays together: push back its locked blade, hit its glowing
  weak points in order, step a rune circle on the floor in order, or break the crystals feeding it.
- **Canon rules:** the player is never Sung Jinwoo, the System or the Shadow Monarch. No canon
  named characters or guilds are party members, rivals or bosses. Canon events play in the
  background on the news. Everything else is original.
- **Roblox rules:** no gore, romance, alcohol, gambling, drugs, profanity or self-harm words. No
  chance-based purchases. `python3 tests/safety_scan.py src/shared/Games/BitLeveling` must show 0 hits.
- **Fan work:** the Robux store is off (`fanWork = true`). Solo Leveling is someone else's IP.

## 2. Get it running

### Build and play

```
bash tools/build_game.sh BitLeveling --no-test   # -> build/BitLeveling.rbxlx (the place)
bash tools/build_plugin.sh                       # -> build/BitLevelingStudio.rbxmx (the Studio plugin)
```

Open `build/BitLeveling.rbxlx` in Roblox Studio and press **Play**. `build/` is not in git, so
build it yourself (or use the copies you were sent).

Install the plugin by copying `BitLevelingStudio.rbxmx` into Studio's Plugins folder
(Plugins tab > Plugins Folder), then restart Studio. Its PLAY TEST buttons open Gates and start
events (world boss, break waves, Gate storm, crystal rain, red alarm, patrol) while you play.

### Tools

The basics are below. Section 3 lists everything by area: Blender, OpenCV, QRemeshify,
GarmentCode, BlenderProc, the MCP servers and the Claude Code skill.

| Tool | Version used | For |
|---|---|---|
| [Lune](https://github.com/lune-org/lune) | 0.10.4 | every test, the offline UI renderer, the build scripts |
| [Rojo](https://rojo.space) | 7.4.4 | building the place, the kit and the plugin |
| Python 3 | 3.11+ | the safety scan, the Studio bridge, texture tools |
| Blender (or the `bpy` pip module) | 5.3 | `tools/blender` meshes (only to change meshes) |
| Node + Chromium | 22 | the HTML screenshot renderer (`--shots`, optional) |

### Checks (run before every commit)

```
lune run tests/compile_check                     # every .luau parses
lune run tests/project_check                     # every shared module is in every project file
lune run tools/checkgame BitLeveling --quick     # validate, lint, a few headless lives
python3 tests/safety_scan.py src/shared/Games/BitLeveling   # must be 0 hits
lune run tests/theme_check                                   # every colour, size and corner comes from UI/Theme
python3 tests/kit_names_check.py                             # every model asked for by name is there
python3 tests/wait_paths_check.py                            # no WaitForChild waits for something that never comes
lune run tests/names_check                                   # no line asks for a name nobody made (a local used above the line that makes it)
python3 tests/handler_names_check.py                         # no request and no mod menu row is made twice
```

Then the checks for what you touched. The full list, with what each covers, is under **Testing**
in [`BITLEVELING.md`](BITLEVELING.md). The ones used most:

```
ui_check  live_ui_check  lobby_check  abilities_check  enchant_check  weapons_check  auction_check
guilds_check  events_check  cinematics_check  dungeon_build_check  dungeon_scale_check  city_scale_check
raidmode_check  chapters_check  progression_check  party_check  plugin_check  lore_check 60
kit_runtime_check  arcs_check  people_new_check  fates_check  variety_check
birthplace_check  creator_spins_check  family_names_check  houses_check  surnames_check
health_check  sprint_check  cutscene_check  opening_scene_check  player_look_check  opening_check
npc_ai_check  guild_war_check  coop_check
```

Each runs as `lune run tests/<name>`. `city_check` is for the old City pack and times out; it's not
part of BitLeveling.

Nothing from the kit's old games (the City pack, Undermere) may reach a BitLeveling session:
`lune run tests/no_old_models_check` (a real session through every screen, plus the audit), and
`lune run tools/audit/old_models` prints the whole list, file:line, with what keeps each out.

### See the screens without Studio

```
lune run tools/ui/screens -- --list                              # every UI state
lune run tools/ui/screens -- --states hud,market --png --out /tmp/shots   # PC and phone PNGs
```

This renders the real client UI offline (ViewportFrames included). States live in
`tools/ui/states.luau`. Each dump also records the calls the client made to the 3D backdrop
behind it (`backdropCalls`), so the menus can be drawn over the city they really sit on:

```
lune run tools/backdrop/scene -- --list                                   # the backdrop's takes
lune run tools/backdrop/scene -- --takes all --device phone --out /tmp/sky --stats
node tools/gui_render/shoot.js --scene /tmp/sky --png /tmp/sky_png        # the 3D city alone
lune run tools/backdrop/scene -- --calls /tmp/shots/pc/hud.json --out /tmp/sky
node tools/gui_render/shoot.js --dump /tmp/shots/pc/hud.json --scene /tmp/sky/hud.json --png hud.png
lune run tools/backdrop/scene -- --places all --pack BitLeveling --device banner --out /tmp/places
```

The last one builds a game's 3D places the way a card's diorama shows them (Stage.usePlaces).

---

## 3. Skills and tools, by area

What you (or a new session) need for each part of the project: the Claude Code skills and MCP
servers, the software, and the know-how.

### Claude Code skills and MCP servers

| Name | What it's for | How to use it |
|---|---|---|
| `new-life-game` (this repo's skill) | makes a whole new life-sim game from a prompt with this blueprint, then checks and builds it | `.claude/skills/new-life-game/SKILL.md`; type `/new-life-game` in a Claude Code session on this repo |
| Roblox Studio MCP (built into Studio) | lets a Claude Code session on your computer run Luau in your open place and read the output: play-testing, importing meshes, checking things live | Studio: **Assistant > Manage MCP Servers**, turn it on, **Quick Connect** for Claude Code ([Roblox's guide](https://create.roblox.com/docs/studio/mcp)) |
| This repo's Studio bridge | the same from any terminal, with no MCP; it writes the mesh id files back into the repo | `python3 tools/studio_bridge/bridge.py serve`, then the plugin's **BRIDGE > Connect** |
| Blender MCP ([ahujasid/blender-mcp](https://github.com/ahujasid/blender-mcp)) | lets an AI drive Blender's window for hands-on modelling (the `tools/blender` scripts don't need it) | install its add-on in Blender and connect it; the MCP server runs with `uv`. `.mcp.json` in the repo starts it with `uvx mcp-for-blender@2.4.1` (safe mode, no telemetry); `tools/blender/setup_tools.sh mcp` installs uv and the add-on |
| ForgeGUI MCP (optional, paid credits) | lets Claude search your ForgeGUI library and, only if you allow it, generate UI art on your account | `.mcp.json` has a `forgegui` server that reads the key from `FORGEGUI_API_KEY`; with no key it just fails to connect. See *ForgeGUI* below |
| Subagents in git worktrees | how the big streams were run side by side | Claude Code's Agent tool with worktree isolation. In a cloud session, worktrees vanish with the session: merge each stream as soon as it's done |

A cloud Claude Code session can't open Roblox Studio or Blender's window. It runs everything
headless (Lune, Rojo, the `bpy` module) and needs you, or an MCP connection on your computer, for
anything inside Studio.

### Software by area

| Area | Install | Notes |
|---|---|---|
| Code, tests, builds | Lune 0.10.4, Rojo 7.4.4, Python 3.11+ | Lune and Rojo are single binaries from their GitHub releases (or a toolchain manager such as Rokit) |
| Playing and publishing | Roblox Studio | Game Settings > Security: turn on **Enable Studio Access to API Services** (DataStores, MemoryStore). The bridge also needs **Allow HTTP Requests** |
| The Studio plugin | built by `bash tools/build_plugin.sh` | copy `build/BitLevelingStudio.rbxmx` into Studio's Plugins folder |
| UI screenshots | nothing extra for `lune run tools/ui/screens`; Node 22 + Chromium only for `build_game.sh --shots` | |
| Blender meshes | `bpy` 5.3 and Pillow, which `tools/blender/run.sh` puts in a venv on first run (or Blender 5.x desktop) | Python 3.11+ (3.13 works). Headless: no Blender window needed |
| OpenCV: render checks, contact sheets, the `--cv` texture pass | `opencv-python-headless` and `numpy` in the Blender venv | `tools/blender/setup_tools.sh pip` |
| QRemeshify: quad remeshing | the QRemeshify add-on and QuadWild's native libraries, built from source | needs `cmake` and a C++ compiler; without them `tools/blender/remesh.py` uses Blender's QuadriFlow. `tools/blender/setup_tools.sh quadwild` builds it (about 12 minutes, Linux only) |
| GarmentCode: clothes from sewing patterns | `pygarment` (pip) | `tools/blender/garments.py` sews patterns and drapes them on an R6 body. `tools/blender/setup_tools.sh garmentcode` |
| BlenderProc: dataset-style showcase renders | `blenderproc` 2.8 in its own Python 3.11 venv with `bpy==4.2.0` and `USE_EXTERNAL_BPY_MODULE=1` | optional. BlenderProc wants Blender 4.2, so it can't share the Blender 5 venv. `tools/blender/setup_tools.sh blenderproc` makes that venv (about 2 GB). `tools/blender/beauty.py` does Cycles beauty renders in the normal venv |
| Effect textures | Python + Pillow (numpy and OpenCV for `--cv`) | `tools/vfx/make_textures.py` writes `tools/vfx/out/*.png` |
| Sound ids | Python, internet | `python3 tools/sfx/verify_ids.py` checks every id against the Creator Store |
| Screen mockups and UI art (optional) | a forgegui.com account (free tier, paid credits); numpy and Pillow (or OpenCV) for `tools/ui/art/uiart.py` | ForgeGUI gives PNGs only. A mockup goes to a Claude session to rebuild in Kit; art pieces go through `tools/ui/art`. Its Studio plugin isn't needed |
| Publishing meshes from a terminal | a Roblox Open Cloud API key with asset write access | only for `tools/upload_all.sh`; the plugin and the bridge don't need one |

### Know-how by area

| Area | What helps to know |
|---|---|
| Game code | Luau and its types; Roblox's client/server split; RemoteEvents and RemoteFunctions; DataStores (the game uses ProfileStore); MemoryStore; StreamingEnabled; CFrame math |
| Screens | Roblox GUI objects (Frames, UIListLayout, UIScale, ViewportFrame), TweenService, layouts that hold at phone width (390 px) |
| Writing content | the canon rules (`BITLEVELING_CANON.md`), Roblox's Community Standards, the card and condition format (`CONTENT_GUIDE.md`) |
| 3D and meshes | Blender's Python API (`bpy`, `bmesh`); clean topology and UVs; FBX export; Roblox's per-mesh triangle limits and MeshPart import; EditableMesh and `AssetService:CreateAssetAsync` (how the plugin publishes) |
| Effects and cutscenes | ParticleEmitters, Beams, Trails, textures with alpha; the cutscene contract in `BITLEVELING.md` (Cutscenes and the camera) |
| Economy and auctions | DataStore `UpdateAsync`, idempotent operations, two-phase escrow (`BITLEVELING.md`, How a sale stays whole) |
| Testing | Lune; the fake Roblox server in `tests/harness.luau`; the offline UI renderer |
| Publishing | publishing from Studio, Team Test (two players, two servers for the Auction House), the Creator Dashboard (meshes and images go through moderation), the experience questionnaire for the age rating |
| UI art | ImageLabels and nine-slice (`ScaleType.Slice`, `SliceCenter`, `SliceScale`), an Image id versus a Decal id, Roblox's 1024 px image limit, image moderation |

### ForgeGUI: AI art for the screens (optional, paid credits)

[ForgeGUI](https://forgegui.com) (AIMarvex Labs LLC, not part of Roblox) makes UI art from a
text prompt. Everything it gives you is a PNG: buttons, icons, panels and frames, often several
on one sheet. It gives no ScreenGui, no `.rbxmx` and no Luau. Our screens are drawn in code
(`client/UI/Kit.luau`, `Theme.luau`), so a ForgeGUI picture is used in one of two ways. (Don't
mix it up with `client/UI/ForgeUI.luau`, the weapon Forge screen.)

**The mockup route** (nothing to install or upload)

1. On forgegui.com, generate a picture of a whole screen in the game's look: ink-black panels,
   brass corner brackets, condensed capitals, crimson for danger.
2. Attach the PNG to a Claude Code session on this repo and say which screen it's for, for
   example "Rebuild the Guild sheet to look like this, with Kit and Theme."
3. Claude rebuilds it in Kit and Theme and checks it with
   `lune run tools/ui/screens -- --states <state> --png --out <folder>`.

**The art route** (pieces in the game; the details are in `tools/ui/art/README.md`)

1. Generate the pieces with no text, on a transparent or plain background, and download the sheet.
2. Cut it: `python3 tools/ui/art/uiart.py split sheet.png --into prompt --names panel_prompt,button_primary`.
   This trims each piece, works out its nine-slice centre (`uiart.py slice NAME x0,y0,x1,y1` sets
   one by hand) and writes `tools/ui/art/manifest.json` and `src/shared/Hunter/UiArt.luau`.
3. Look at it without Studio: `lune run tests/ui_art_check -- --dump board.json`, then
   `node tools/gui_render/shoot.js --dump board.json --png board.png --no-topbar`.
4. Publish it with any one of these:
   - `python3 tools/studio_bridge/bridge.py import ui` (Studio, with the plugin connected);
   - the plugin's **MESH KIT > UI art** button;
   - `uiart.py upload` (Open Cloud);
   - Studio's Bulk Import, then `uiart.py set NAME=ID`.

   The ids go into `UiArt.luau`.
5. Set `Config.uiArt = true`. `client/UI/Art.luau` places each published piece (for now on the
   prompt card, its main button and tooltips). A piece with id 0 keeps the drawn style, and the
   words stay TextLabels.
6. Run `lune run tests/ui_art_check`.

**Letting Claude use ForgeGUI (MCP)**

The repo's `.mcp.json` has a `forgegui` server. It reads the key from the `FORGEGUI_API_KEY`
environment variable, so no key is ever stored in the repo. Without the variable the server
fails to connect and nothing else changes. Its tools include `library_search` (free) and
`generation_gui` (spends credits).

- **Get a key.** On forgegui.com, go to **Profile > MCP API keys**. Give the key an expiry date
  and, to start with, only the `library:read` scope. That scope is free: Claude can search your
  library but can't generate anything.
- **Generating spends credits.** Only make a key with `generation:write` (plus `generation:read`)
  when you mean to. Each time, tell Claude a cap, for example "at most 3 generations".
- **On your own computer**, run `export FORGEGUI_API_KEY=...` in the terminal before you start
  `claude`. Don't put the key in a file in the repo.
  - Claude Code asks once whether to use the project's servers, and `/mcp` shows whether it
    connected.
  - To keep it off, refuse it there, or list `forgegui` under `disabledMcpjsonServers` in
    `.claude/settings.local.json`.
- **In a cloud session**, add a **network secret** in the environment's settings:
  - host `azyjlkhpdgafuobyxoax.supabase.co`;
  - header `Authorization`, type Bearer;
  - the key as the value.

  The session's proxy then adds the key to its requests to ForgeGUI. Never paste a key into a
  chat.
- ForgeGUI's own Claude Code plugin (`elwinhe/forgegui-plugins`) does the same job, so you don't
  need both.

**Cautions**

- **Only forgegui.com.** Make your account, keys and payments only there. Other sites use
  similar names.
- **The Studio plugin isn't needed.** The bridge or Studio's Bulk Import does the same job. If
  you install it anyway:
  - take only the plugin forgegui.com links to while you're signed in;
  - check the creator name, because the Creator Store has look-alikes;
  - deny **Script Injection** if it asks for it.
- **Billing.** Pay monthly, and cancel well before it renews. Keep a screenshot as proof that
  you cancelled. Expect a strict no-refund policy: its terms refund nothing once a period has
  started or credits are used.
- **Rights.** Before any art goes into the game, read forgegui.com/terms on who owns the art and
  whether free-tier art may be used commercially.
- **Prompts.** Never use Solo Leveling names or art, or another game's thumbnails, in a prompt or
  as a reference.
- **No text in the art.** Labels stay TextLabels, so the text check, the phone layouts and
  translation keep working.

---

## 4. What's built (recap)

| Area | What it has | Main files |
|---|---|---|
| Engine | the life sim: years, stats, careers, cards, conditions, effects, saves | `src/shared/Engine/*` |
| World sim | Gates discovered, raided, broken; Red Gates, Double Dungeons; Normal and High-Danger worlds; canon timeline on the news | `Engine/HunterWorld.luau`, `Games/BitLeveling/Events/Incidents.luau` |
| Content | 84 event files: chapters, sagas, the spine and the arcs, world events, NPC meetings and stories, the people around you, guild life, raids | `Games/BitLeveling/Events/*` |
| Story | 12 Hunter's Chapters (E to S), each with its own walked story Gate; **83 fates** (47, and 36 the story's arcs and questions earn) and an endings book | `Events/Chapter_*.luau`, `StoryDungeons.luau`, `Fates.luau`, `FatesStory.luau` |
| The story of a life | the user: "improve the story". Every life is about **one of six questions** (courage, loyalty, worth, truth, home, a promise): asked in childhood, tested at the awakening or at not awakening, pressed in mid-career, answered late, each stage naming what you chose before. **Five acts by age** (childhood, the awakening years, the climb, the peak, the legacy); the director deals one of the act's arcs that fits the life: **25 branching arcs, 156 cards** (a rival who becomes a brother-in-arms or an enemy, a small guild's rise and the offer to sell it, a mentor's last raid, the only Hunter in town, a sibling who awakens when you don't, a top rank's call list, a Gate that took someone, and a nurse, a smith, a clerk, a reporter and a teacher who never awaken). Callbacks name the real earlier choice. The death record ends with an **epilogue**: the question and your answers, how each arc ended, who you grew close to and lost. 31 of the most-seen cards rewritten (`Rewrites.luau` gives the shared base cards this game's words). Small engine hooks only (`Sim` year and kill, `Report` death) | `Story.luau`, `Events/Arc_Kit.luau`, `Events/Arc_*.luau`, `Events/Spine_Cards.luau`, `FatesStory.luau`, `Rewrites.luau`, `tools/story_audit.luau`, `tests/arcs_check.luau` |
| People | **213 original NPCs** (128, and 85 more: the user: "add even more characters, NPCs") with voices, a want and a flaw, and **77 personal stories**; the 85 new ones are 55 who never awakened, 30 Hunters, 10 children, 12 elders and 24 from abroad (an `abroad` city tag), each with a meeting card and a look of their own, 32 with a story whose last beat remembers an earlier choice; **12 people around you** (classmates, co-workers, neighbours, guildmates: three moments each, years apart); bonds; a party of up to four | `Roster.luau`, `Roster2.luau`, `RosterNew_A/B/C.luau`, `Events/Npc_Meet_New_*.luau`, `Events/Npc_Story_New_*.luau`, `Events/Ambient_People.luau`, `Engine/Party.luau`, `server/HunterParty.luau`, `tests/people_new_check.luau` |
| Things to do each year | the DO tab has **486 activities** under 10 headings (School, Training, Hunter Life, Guild, Work, Friends & Helping, Family & Home, Hobbies, Out & About, Health): about 53 at age 12 and 84-94 a year as an adult (was 9 and 19). Club, school-council, university, academy, apprenticeship (Forge, Association clerk, guild intern), café, hobby, race, pet, volunteering, Hunter (mentor, charity raid, academy teacher, TV, sponsor) and later-life chains open cards (99 activity cards, weight 0) with perks (12 new), wearables, contacts and an **Everyday Life** Journal arc (23 quests); grandparents and 17 family events by age; 28 new interactions and 15 social scenes. `spec.activityCategories` -> `info.categories`; each activity's view entry carries `emblem` (by heading, `pack.activityEmblems`) besides its `act.*` icon; only `family = true` activities spend the people budget | `Games/BitLeveling/Activities*.luau`, `Events/Act_*.luau`, `Interactions.luau`, `JourneyQuests.luau`; `tests/activities_check.luau` |
| Houses | family names in six tiers, each with a crest, words, perk and story; the Family Name spin. **By country**: every birth country has its own names with the same tiers, odds and pity; Korea keeps its full set, the other ten countries have 14-48 common names and one house in each tier above Common (50 houses, `Houses_World.luau`) | `Houses*.luau`, `Countries.luau`, `server/Surnames.luau` |
| Where you're born | the user: "give player a location birth option with names that they can choose which country with appropriate surnames", "make family and skill rolls mandatory in character creation". **40 birth cities in 11 countries** (Korea 8 with Seoul's three districts, Japan 4, China 4, USA 4, India 3, UK 3, France 3, Germany 3, Russia 3, Canada 3, Brazil 2), each with Gate odds, guilds, a news tone and a short line. The creator's WHERE, FAMILY and TALENT steps; BE BORN stays locked until both spins are done; your family and the people around you have your country's names | `Countries.luau`, `Spec.luau` districts, `client/UI/BirthSteps.luau`, `QuickStart.luau` |
| Classes | six classes, 72 skills, 12 magic schools, 329 live moves, 70 birth talents; five non-canon Monarch classes | `Skills.luau`, `MonarchSkills.luau`, `Hunter/Abilities.luau` |
| Health and MP | MP replaces Willpower and Sanity everywhere | `tests/mana_check.luau` |
| Weapons | 15 families per class (90), ★1-3 and Shiny, nine elements, enchants, the Forge (deterministic, no chance), a pricey economy | `Hunter/Weapons.luau`, `Enchants.luau`, `Forge.luau`, `server/HunterForge.luau`, `client/UI/ForgeUI.luau` |
| Moves and weapon buffs | **820 moves** (was 712): every class has its own at every slot, and **three more at every rank E to S, an ULTIMATE among them** (`Abilities_Ranks`, opened by the rank alone; ultimates drawn in four acts up to 16 layers with a screen quake, and each class's with a voice of its own); schools 12-14, physical arts 10-12; **211 weapon arts** (2-3 per family, `wa_<family>_<slug>`, only with that family equipped; tier 5+ needs `sk_weapon_mastery`); 9 launchers and 9 aerial finishers. **284 weapon buffs** (`Hunter/WeaponBuffs.luau`): 194 named (top two per family plus the 20 Journal uniques) and 90 masterwork (any 3-star or Shiny without a named one); on-hit chain, nova, mark, echo, lifesteal, ward, execute, finisher and passive mana, precision, haste, crit, fury; capped (3 procs/s, 6 targets, no crit, no chains of procs; halved in duels). Element combos (frozen + lightning shatter, burning + wind spread, launch + aerial), class roles (fighter finisher, tanker parry, healer heals, ranger range, assassin backstab, mage areas), one cast at a time. The server sends `proc` fx, `dmg` with `element` and `targetId` (a `MonsterId` attribute), and `abilityCast` with `slot` | `Abilities*.luau`, `WeaponBuffs.luau`, `Weapons.luau`, `Forge.luau`, `Skills.luau`, `server/HunterLive/init.luau`, `Arena.luau`; `tests/buffs_check.luau` |
| Auction House | worldwide, across servers: listings, bids, buyouts, escrow, 10% fee, history; **the people of the city sell, bid, haggle and buy there too, so it is never empty (section 26)**; a storefront of 3D item cards with categories and spotlights, a detail view with compare-with-equipped and a bid chart, a clear confirm with the fee, the "bought" moment. Wearables too: a WEARABLES chip, cards by rarity, a detail with the slot, set and archetype synergy and a compare against what you wear in that slot (rings and earrings against the weaker of your two), the set box, selling from the wardrobe or off your body (a worn piece comes off when listed) | `server/AuctionHouse/*`, `client/UI/AuctionUI.luau`, `ItemPreview.luau` (a 3D item in a frame, used by the Forge, the Journal and the market too; `ItemPreview.wearable` puts a piece on a turning stand) |
| Guilds | about 120 original guilds as a pyramid (6 top, 14 major, 30 mid, 70 small; only the top hold S-ranks), six with towers; guilds pre-buy Gates; Gate alerts with access; scouts' letters to licensed Hunters (the letter with the crest and the guild master standing head to feet), poaching offers; a wall-of-crests directory with tier and place filters, guild pages (who runs it, a reputation trend, rivals, story); the Gate-rights auction as lot cards with a 3D diorama, risk pips, a bid bar and the bidders' crests | `GuildList.luau`, `Guilds.luau`, `server/HunterLive/GateAccess.luau`, `client/UI/GuildUi.luau`, `GuildInvite.luau`, `GuildSheet.luau`, `AuctionBoard.luau` |
| Live city | multi-district city, streaming, day/night, crowds and traffic. Gates open in bursts and quiet spells, about 35% near a player, weighted by district and hour, a third on open streets, park paths and rooftops; shops shutter near a Gate; calm and guiding bystanders; a break leaves rubble, scorch, broken lamps, wrecked cars and tape that a repair crew clears; varied broadcasts by rank, place, mode, red and break | `server/HunterLive/Map.luau`, `CityLife.luau`, `Pacing.luau`, `Broadcasts.luau`, `Events.luau` (wreck), `Npcs.luau`; `tests/pacing_check.luau`, `broadcasts_check`, `events_check` |
| Dungeons | 54 kinds of place (Crystal Warren to Celestial Palace), each with its own look, monsters, hazard, mid-boss, bosses by rank, lore and Gate colour; 10 walked layouts (linear, branch, descent, tower climb, arena, maze, gauntlet, islands, rush, and the Double Dungeon's two floors with its Room of Three Rules); High-Danger raids are harder (Health, damage, elites, fewer potions, less healing); 3-10 halls by rank; affixes and dungeon events; floor patterns, centrepieces, wall-foot scatter, ceiling beams and lanterns in every kind, laid last from what the Gate's part budget has left (to 83%); the pale kinds darker (two passes, 35 kinds), each with its own lantern colour | `Games/BitLeveling/DungeonTypes.luau`, `server/HunterLive/Dungeon.luau`, `DungeonBuilder.luau`, `Themes/*`, `MonsterAI.luau`; [`DUNGEONS.md`](DUNGEONS.md) |
| Monsters | 254 kinds in 44 families, 47 special attacks, 22 turn-based bosses; kinds in one family each have their own features and proportions (a family audit finds 0 look-alike pairs, from 15) | `Hunter/Monsters.luau`, `Bosses.luau`, `tools/vfx/family_audit.luau` |
| Bosses | 208 bosses each in a look of its own over its kind (114 place bosses, 54 mid-bosses, 22 classic, 12 story, 6 world bosses), built from a library of 49 piece builders (crowns, horns, halos, extra arms, signature weapons, glowing cores, wings, auras...); every rank adds pieces; within a part budget; the keeper of a Dungeon Break gets one too | `Hunter/BossLooks.luau`, the `[BossLooks hook]` in `Dungeon.luau`, `WorldBoss.luau`, `Events.luau`; `tests/unique_models_check.luau`; sheets `docs/images/boss_looks_*.jpg`, `family_*_before_after.jpg` |
| Combat | combos, heavy, plunge, dodge, block, lock-on, telegraphs, statuses; real-time duels | `server/HunterLive/init.luau`, `client/HunterLive.luau`, `CombatFx.luau` |
| Fights in turns (life sim) | a Gate's boss and a duel, fought by hand on one screen (`client/UI/FightView`): the foe on the 3D stage with its Health (phases marked), INCOMING (its next move: a heavy blow, a charge a skill can break, a hit on everyone; in a duel, what the other side shows), the party's cards, a short log and one line a turn. Moves: ATTACK, SKILL (class skills, MP, a short line each), GUARD, POTION, ORDERS (your call, all out, protect me, heal me), PULL OUT / GIVE UP; keys 1-9 and Space, a pad, big tap targets. Quick moments that never lock (nothing pressed = the normal result): the timing bar on a hit, the brace ring on a heavy blow, an end boss's minigame at each phase change (2-3 per family: weak point, weapons locked, rune seal, power crystals) and a finishing move with a camera push and flash (gentler with Reduced motion). Average hands clear about as often as the old fight did, rank by rank (`Battle.TURNS_RANK_POWER`; normal world, even rank: E 100, D 100, C 85, B 65, A 90, S 30 against 100, 100, 80, 62, 95, 22). The client sends only its choice and what it measured; the server clamps it (a tap is never better than a perfect one) and rolls everything. Duels: both sides choose, then one turn resolves | `Engine/FightTurns.luau` (rules, families, moments), `Engine/Battle.luau` (turns mode), `Engine/Pvp.luau`, `server/Battles.luau`, `server/Duels.luau`, `client/UI/FightView.luau`, `client/App.luau`; `tests/fight_turns_check.luau`, `tools/fight_balance.luau` |
| Boss moments (walked) | an end boss's phase change in a walked Gate, and a world boss's, brings one moment for the 1-4 Hunters in the fight, by the boss's family: WEAPONS LOCKED (attack or tap PUSH fast; it holds still), WEAK POINTS (glowing points on its body light up in order: hit the lit one from its side), RUNE CIRCLE (runes on the floor light up in order: step on them the same way to break its shield), POWER CRYSTALS (break the crystals that mend it). More Hunters, a little more to do. Won: it staggers and takes more for 8 s (the shield breaks, the crystals burst). Lost: Hunters lose a share of Health, or it mends, or its blows grow; it always ends by its own time. The server counts the taps (12 a second at most each), blows (from the point's side, within reach) and steps | `server/HunterLive/BossGames.luau`, `Dungeon.luau`, `WorldBoss.luau`, `client/UI/CombatHud.luau` (the BOSS MOMENT plate), `client/HunterLive.luau`; `tests/boss_games_check.luau`, `tests/events_check.luau` |
| Combat effects | a **flash layer** under every blow, move, proc and death (the user: \"extremely vfx and animation flashy\"): pooled Neon pieces (core flash, shock rings, spark needles, glyph circles, element bursts, crystal shards, motes, scorch marks), hit-stop by weight (0.02-0.14 s), a white flash on the struck model, layered hit sounds by family/element/weight/crit, combo sparks from 5 hits and an \"N HITS!\" ring every 10th; monsters break into crystal shards (no gore). Moves land in **three beats** (wind-up glyphs and gathering needles, release, impact by tier); S-rank and ultimates get a cinematic (screen flash, camera punch, slow-mo, a pillar in the element's colour). Weapons swing in **chains of four** (the fourth a finisher), per-family flair, enchant-coloured trails, star/Shiny glow; snappier PlayerAnim swings with a cast pose per slot; dodge afterimages; monsters flinch and are knocked back, boss specials get `grand()`; damage numbers arc in the element's colour. `CombatFx.proc` draws 8 weapon-proc kinds (burst, chain, slash, mark, heal, shield, execute, echo) by rank 1-6. Caps: 220 pooled parts on PC, 99 and 0.55x pieces on a phone or low graphics; Reduced motion drops shake, punch, slow-mo and flashes; `cleanup()` after every fight. **v-boost**: the 35 effect textures ship as packed data (`shared/Hunter/FxTexturePack`, 463 KB of base64 DEFLATE, `tools/vfx/pack_textures.py`) and are built on the client at start as EditableImages (`client/FxTextures`: chunked, budget-aware, never errors; needs the place's "Enable Mesh / Image APIs" setting, else the Neon look carries on), drawn as pooled BillboardGui/SurfaceGui sprites and planes (`client/FxSprites`: sparks that fall and skid, glows, smoke, dust, rings, glyph circles, slash crescents, scorch and cracks, weapon/projectile trails); a PC (keyboard, graphics 7+ or Automatic, full effects) gets the **high tier** (340 parts, 14 lights + 4 spot lights, 260 sprites / 36 planes, 16 marks, Glass shockwaves, heavier monster flinches) and post-processing (`client/PostFx`: bloom leaning in, ColorCorrection punch, sun rays and exposure on S-rank, depth of field on ultimates and cutscenes, an edge fringe on impact frames; off with Reduced motion or effects off) | `client/CombatFx.luau`, `SkillFx.luau`, `WeaponFx.luau`, `PlayerAnim.luau`, `PlayerFx.luau`, `MonsterAnim.luau`, `CombatWorld.luau`, `FxTextures.luau`, `FxSprites.luau`, `PostFx.luau`; `tests/flashfx_check.luau`, `tests/vfxboost_check.luau`; sheets: `lune run tools/vfx/flash_sheet.luau [page] [--phone or --pc] [--tag=x]` then `python3 tools/vfx/render_fx.py flash_<page>[_x]` |
| Going in together | each Hunter in a group run keeps their own loadout, target and choices; forks can split the party; personal loot; leave on your own; hold to help a teammate up. Carries: a lower rank enters a higher Gate with a party that holds the rank, gets 50/35/25/20/15% of the XP (by ranks over them), a daily cap and no level-up from it; the carrier gets a bonus. A Gate walked in somebody else's party is on everyone's record and counts toward their own next rank like the host's (`HunterWorld.walkedWith`); two or more ranks over, it is a line on the record only | `Engine/Carry.luau`, `server/HunterLive/Dungeon.luau` (GOING IN TOGETHER), `client/UI/GroupResults.luau`, `tests/group_dungeon_check.luau` |
| The opening and NEXT GOAL | the owner: "make sure the intro of the game has more meaning and keeps people playing". The intro cutscene and loading screen are untouched; **right after the birth** one card says how long before or after the first Gate the life was born and **its family's tie to that day** (11 ties, dealt from the birth year and the family: a grandparent who saw the first Gate, a parent in the first cordon, a family that ran, an aunt or uncle lost in a Dungeon Break...), and hands it **a mystery thread** (5: a humming locket, a sealed letter for the 12th birthday, a missing Hunter's licence, a mark on the hand, a compass that never points north). It comes back on **Rank Day**, at **the licence (16)**, in **the twenties**, and **pays off in the thirties** with three endings, each a reward and a **keepsake** the next life is born with; an open thread is handed on (twice at most) and an heir carries it on. **NEXT GOAL** on the life screen always says one thing to do and why (the story card, +1 YEAR, DO, Rank Day in N years, the licence at 16, the first Gate, skill points and the UPGRADE, three Gates, a guild, the mystery, the Journal); the first six steps pay a small reward with a banner. **Daily goals**: three a day from a pool of seven, reset by the real day, +1 Mana each and +2 Mana and a family name roll for all three. The death screen shows **STILL OPEN** and **YOUR NEXT LIFE GETS**. Engine hooks: `Sim:checkAmbitions`, the exam skip, `View.view` | `Games/BitLeveling/Opening.luau`, `OpeningData.luau`, `DailyGoals.luau`, `Events/Opening_Threads.luau`, `server/Opening.luau`, `client/UI/NextGoal.luau`, `client/UI/OpeningPanel.luau`, `tests/opening_check.luau` |
| The Hunter's Journey | a Journal of 187 quests (66 main, 121 side) in 24 arcs, from youth to twilight: rank trials, re-awakening, guild ranks, six national crises, the Deep Atlas of dungeon kinds; rewards that build (20 one-of-a-kind legendary arms, 32 relics, 18 wearables, 64 titles, 13 perks); a ready quest is claimed for you after 2 years | `Games/BitLeveling/Journey.luau`, `JourneyQuests.luau`, `server/HunterJourney.luau`, `client/UI/Journal.luau`, `tests/journey_check.luau` |
| Every life new | the user: "I need every life to feel like a completely new experience". At birth each life is dealt a **beginning** (30, each a two-card opening by age 7), an **inciting** moment and a teen moment (16 + 14, each with an echo years later), a first moment, early cards and a Journal start; **three world twists** (of 25 in six slots: a Gate storm decade, a quiet decade, a rare-mana boom, a guild war, a rising or falling guild, an Association reform, a region surging, snowy winters...) that shift the Gate odds, the news around canon (canon stays fixed), guild leanings and cards; **three made people** (of a friend, a rival, a mentor and a neighbour; a name, a look by `Looks.forPerson`, traits, a goal with a small arc) and which roster people are this life's mentor, rival and friend; saga decks open or close; a city and a family unlike the last lives'; 35 everyday activity scenes told in up to five ways. The birth reveal shows the BEGINNING and THIS WORLD. Across lives the profile keeps the last 3 lives' cards, people, sagas and deals as short codes (about 2.4 KB, capped under 4 KB) and the next life leans away from them; chapter beats, canon and Gate cards are never touched. Measured with `tools/life_variety` (two lives share 10% of their first 20 years' cards, was 36%; one player's 10 lives in a row: at least 80% of each life's first 30 cards are new against the 3 lives before (91% on average; was 44%, and 7% at worst); no two of 50 lives open with the same 5 cards) | `Games/BitLeveling/Variety.luau`, `VarietyData.luau`, `Events/Var_*.luau`, `client/UI/BirthReveal.luau`; hooks in `Engine/Sim.luau`, `Effects.luau`, `Party.luau`, `HunterWorld.luau`, `server/init.luau`; `tests/variety_check.luau` |
| The Association, crafting, assets, more items | the owner: "make associations feel more important, make crystals be used for crafting materials ... scrolls for magic or weapons, add A LOT more super super expensive things to buy that are really useful", "more items and equipment, capes, weapon ideas". **The Association**: standing (missions reputation plus merit) in six tiers that set the levy on Gate income (20% down to 7%), Gate permits (how many a year, up to two ranks over your own; the Gate really opens in the city), legal cover on fines, a pension from 60 and emergency pay; strikes and fines (walking alone into a Gate over your rank with no permit), three strikes suspend the licence for a year (the missions board refuses); a licence renewed every ten years; a branch, head and rule for each of the 11 countries; medals and titles; a yearly report on the life's log; 22 story cards (the Chair's letter, the inspector, national emergencies, a guild dispute). A desk and a crafting bench stand at the HQ; MORE has **Association** and **Assets**; the YOU tab shows the standing. **Crystals**: every crystal picked up or won on a card is also kept whole, with a grade (E to S) and a kind (ember, frost, storm, stone, shade, radiant). They are refined (4 into 1, 3 with a refinery), sold at the exchange (a price that moves every year), handed in for quests, and crafted on the Forge's **CRAFT** tab: 54 data recipes for parts, class weapons E to S, armour, accessories, capes and boots, named weapons, 16 scrolls and 3 consumables. Each recipe says what is missing and where to get it. Scrolls: mend, ward, ember burst, weapon enchants that last a few Gates, escape, open map, travelling smith, hidden room, and teaching scrolls that only your own class can read (Hunter/SkillFilter). **Assets**: 17 buildings, businesses, an aircraft and a bodyguard team in tiers (200 million to 400 billion won), each with a real effect (XP, stat points, cheaper forging, crafts a year, crystals a year, heals and revive insurance, bag space, free travel, reputation, rare recipes, a Gate of your own, guards, income, fewer bad years), yearly upkeep (unpaid: shut that year), half back on sale, and the heir keeps buildings, businesses and relics; the grand auction sells one of 8 relics and one equipment lot a year at a hammer price. In-game won only. **More items**: capes and boots are gear slots of their own (13 worn slots), 10 more sets, 32 more pieces, 12 named weapons (two a class) with their own buffs | `Games/BitLeveling/Association.luau`, `Crafting.luau`, `Assets.luau`, `Estate.luau` (the engine's hooks: `pack.estate`), `Events/Estate_Cards.luau`, `Hunter/WearablesMore.luau`, `WeaponsMore.luau`, `server/HunterEstate.luau` (hqView/hqDo, crView/crCraft/crRefine/crUse, asView/asBuy/asSell/asRelic/asLot/asHeal), `server/HunterLive/Association.luau` (desk, bench, hooks, asGate, asGuards), `client/UI/AssociationUI.luau`, `AssetsUI.luau`, `EstateKit.luau`, `ForgeUI.luau` (CRAFT); `tests/association_check`, `crafting_check`, `assets_check`, `items_check`; UI states `forge-craft`, `association*`, `assets*` |
| Legacy | a house is a surname: renown from quests, records and the book unlocks tiers (Noted, Respected, Renowned, Storied, Legendary): starting perks, choosing the birthplace, an heirloom from the vault on licence day, the house banner; 30 Hunter Records; a collection book of 554 entries paying at 25/50/75/100% | `Legacy.luau`, `Collection.luau`, `client/UI/LegacyBook.luau` (LEGACY on the title menu) |
| Builds | each life is dealt a primary stat (x1.4 growth, x1.5 alone), maybe a secondary (x1.2) and a weak one (x0.75) from its talent, traits, class and family; the awakening can reshape it; 24 archetypes (class x dominant stat: Berserker, Duelist, Arcanist, Reaper, Bulwark, Hawkeye, Lifewarden...), each a trait with a real effect in the walked city | `Hunter/Builds.luau`, `tests/builds_check.luau`; shown in YOU and on the awakening card |
| Wearables | 209 pieces in 11 slots (head, face, neck, ears, wrists, hands, waist, back, ring, chest...), E to S grade, Common to Legendary, with stats; 17 sets with 2/3/5-piece bonuses and archetype synergies; drops from Gates, boss rooms and chests (odds shown on the gear page), 35% from a dungeon kind's own set; the Jeweller (10 pieces a year); quest pieces and the Journal's 18 never drop or sell in shops; they trade on the Auction House | `Hunter/Wearables.luau`, `client/UI/Arsenal.luau`, `tests/wearables_check.luau` |
| Hunter work (live) | **Red Gates and Double Dungeons in live play** (the live city rolls its own: a Red Gate about 1 Gate in 8 and never more than 12 apart (`HunterWork.RED.chance`, `pity`), a Double Dungeon about 1 in 150; a Gate whose licence a player bought turns out Red about a third of the time; inside a Red Gate: sealed, less rest, tougher monsters, the Red Hoard). **The Big Hunt**: posted by the Association, players sign up at the board, NPC squads sign up by name, 2-4 real hunt Gates, a shared goal, a Hunt boss a lone Hunter's blows only bite a third on, a ranking with the squads in it, a weapon for the top three. **Travel**: every birth city by country plus the map's city areas, reached on this server, by TeleportService (`Config.travel.places`), or "not open yet"; a friends list (this server and others) with JOIN; travel desks at every City Line stop. **Missions board**: bounty, Gate inspection (tells a Red Gate or Double Dungeon), collection crew, escort, mining run, guard contract; three licence exams as live trials; reputation; five sponsors; hire an NPC Hunter. **Mana crystals**: walk over to pick up, a label on each drop, a count chip on the HUD, a CRYSTALS tab. **Arcs**: Saltwind Island (a server-wide raid on an island reached from the travel desks: beach, egg chambers, tunnels, the Glasswing Queen) and the Old Crowns' invasion (three districts, defend points, generals, NPC Hunters and guilds, people sent to shelters). **World bosses mark the city**: shops shut, streets wrecked, relief pay for everyone in the city, a marker where it fell. All numbers in `HunterWork.luau` | `Games/BitLeveling/HunterWork.luau`, `Events/Work_Cards.luau`; `server/HunterLive/Hunts.luau`, `WorldTravel.luau`, `Missions.luau`, `Arcs.luau`, `WorkKit.luau`; `client/WorkBoards.luau` (the WORK / TRAVEL dock button); `tests/red_gate_check`, `big_hunt_check`, `world_travel_check`, `missions_check`, `arcs_live_check`, `work_ui_check` (all on `tests/work_rig.luau`) |
| Events | world bosses, break waves, Gate storms, crystal rain, red alarms, patrols | `server/HunterLive/Events.luau`, `WorldBoss.luau`, `client/LiveEvents.luau` |
| Cutscenes | Gate enter, boss intro, mid-boss, cleared, failed, Gate open, world boss, event start; the player camera | `client/Cinematics.luau`, `PlayerCamera.luau` |
| The city behind the menus | BitLeveling's own Seoul-like Hunter city behind the life-sim UI and the intro (the user: "improve it a lot"): near streets, mid blocks, far towers, mountains and the river; the Hunter Association tower, six guild towers in their colours and crests, a cable-stayed bridge and a lit arch bridge with traffic, lit windows, rooftops, billboards, Gates in the sky and the street (GateVfx), mana crystals, birds, drones, helicopters, a train. Hour and weather follow the life; era and world twists (before the Gates, Gate Storm Years, Red Gate Season, a festival); moods for a Dungeon Break, a Red Gate, a world boss on the horizon and an S-rank Gate over the river; a calmer, darker look behind busy screens; 18 camera shots (title, menus, the intro's five, guilds, bridge, aerial, five life views, three mood views), 28 offline takes. PC about 5,200-6,100 parts, phone (lite) 2,200-2,700. The City pack's skyline is never loaded for BitLeveling | `client/BackdropSkyline/*` (init, Plan, Build, Sets), `tools/backdrop/*` |
| Everyday places | twelve 3D places of BitLeveling's own (a street at dusk, a covered night market, an alley, an apartment, a guild office, a training hall, a rooftop, the riverside, a subway platform, a Gate site, the Association's plaza and a school's front yard (every card set at school lands there)) stand in for all 27 stock sets the kit made for the City, in card dioramas, vignettes and street fights (dealt among the eight open-air ones) | `Games/BitLeveling/Places.luau`, `client/UI/Stage.luau` (`replaces`) |
| Nothing from the old game | BitLeveling's foes are drawn as its own Gate monsters (`hunter:<family>` in Engine/Creatures, built from Hunter/Monsters), the avatar catalog drops the City's looks (`cityLooks = false`), every sound and music id is Roblox's own, Pro Sound Effects or APM. An audit lists everything (35 found before, 0 now) and a test drives a real session through 125 screens | `tools/audit/old_models.luau`, `tests/no_old_models_check.luau` |
| Long game | Hunter Level **1 to 1,000** (a much harder road past 100; a soft **ceiling by rank**, E 150 .. S 900, past it a tenth of the XP; the Leveler has none), the star chart with its **ascendant stars** (the endgame: a ring per constellation, raised I to X from Level 100), move mastery **I to X** (awakened at V: a new mode, much bigger and stronger, in its own colours), **117 titles** in groups (how to earn each, what it gives), the daily bounty board; the panel's ASCEND page | `Hunter/Progression.luau`, `server/HunterLive/Progress.luau`, `client/UI/ProgressionPanel.luau`; `tests/progression_check.luau` |
| Characters | R6 creator, 106 accessories in slots, outfits, hair, rank gear and auras, draped garments (GarmentCode) on the rig. The user's character direction: **no hands** (weapons held at the arm's end at Roblox's grip point, `R6Rig.holdWeapon`; gloves are a cap over the arm's end), **the round classic Roblox head**, **anime faces** (big eyes in the eye colour with highlights and a lid line, thin brows, a small mouth; 10 expressions and glowing eyes, thin parts on the head so they show in a ViewportFrame), **no noses and no ears**; the body, clothes, armour, garments, hair and auras otherwise as they were. **No presets** (the user: "no presets", "no clothing presets"): clothes are picked a piece at a time (no PRESETS tab, no WEAR MY CLASS, no ROLL AN OUTFIT, no whole class sets); UNDO / RANDOM / SAVE / CLOSE; RANDOM deals a face plus one Wardrobe basic for the class; a new character starts in a random `Wardrobe.basicFor(class)`; old saves that wore "gear = rank" load as that set's single pieces. The life creator (QuickStart) has no LOOKS or CLOTHES preset tabs either (clothes come back piece by piece in the simpler-screens pass) **Hats and hair**: every headwear and head, face and ear piece fits over every haircut, with and without the mesh kit: hair is squashed or trimmed under lids and brims (a sculpted cut that would squash too far swaps for its block style), bands, goggles, circlets and crowns sit on the hair, helms and hoods hide it, glasses and masks follow the face's curve, brows show under every fringe, the fur hat's flaps are round, headphones and a headset arc over the top with the cups on the hair at the sides, and small riders (a mic, a comm light) move with their piece; `tests/player_look_check.luau` section 12 checks it. **Hair without the kit** (what players see until the place's Mesh / Image APIs setting is on): 28 block styles (`R6Rig.BLOCK_STYLES`, anime hair from Parts, WedgeParts and balls only: tapered fringe locks that break the forehead line above the brows, side locks framing the face, layered tufts, a silhouette per style, at most 18 parts each), and every sculpted cut has its own (`Looks.HAIR` fallback: twin buns, high and low ponytails, hime, mohawk, undercut, afro, pompadour, wolf, locs, ...); their pieces carry `CoveredBy` so the kit's sculpted cut replaces them, except that the mohawk and the top knot keep their sides bare (no plain kit shell; their kit cut tucked under a lid leaves the head bare). Without the kit a beanie's or a cap's dome is fitted as the ball it's drawn as. Roblox catalog hair (`R6Rig.wearHair`) sits on the round head where it sits on the classic head (the head is that size; its hair, hat and face attachments are at the classic 0.6), is scaled to a head of another size, and keeps its texture: a dye tints it (a SpecialMesh's VertexColor, a SurfaceAppearance's Color), and only a MeshPart with nothing but its own TextureID is flattened to the dye; section 13 checks both | `Hunter/Looks.luau`, `R6Rig.luau`, `Accessories.luau`, `Wardrobe.luau`, `OneLook.luau` (one character everywhere), `Unlocks.luau` (earned and bought pieces), `client/UI/R6Creator.luau` (the WARDROBE); `tests/player_look_check.luau`, `tools/ui/look_flow`, `avatar_check`, `outfits_check` |
| People | every named person looks like themselves and nobody else: `Looks.forPerson(id)` (skin by home, face by trait, haircut, build, outfit colours, a signature piece), 47 hand-set people in `PersonLooks.luau` (a `salt` re-picks a clash), the same look on every screen, in dungeons and in the street crowd. Side characters (the street crowd, Association staff, students, Hunter responders, rivals and acquaintances, the cutscene crowds) are dressed by mixing the named people's clothes (`Hunter/Wardrobe.luau`: a pool of 325 tops and 745 pieces from 346 people, tagged civilian or Hunter, class and rank; civilians never in armour, uniforms kept whole, never a named person's signature); who they are (skin, face, hair, build) still comes from `forPerson`. Police keep their uniform | `Hunter/Looks.luau`, `PersonLooks.luau`, `Wardrobe.luau`, `Engine/Party.luau` (personId), `tests/people_look_check.luau`; sheets `docs/images/people_roster.jpg`, `people_guilds.jpg`, `tools/blender/dump_layout.luau -- sheets` |
| UI | pack-aware Hunter theme, HUD, cards, sheets, all screens checked at PC and phone; a polish pass over every screen (tab strips keep the open tab in view and page with arrows, `Kit.showInRow`; enchant chips that fit whole with a +N; three-across grids; group results clear of the thumb buttons; toasts wrap inside the column). **No traces of the older games**: crew/captain/expedition read team/leader/raid through `pack.kitWords` (server, `Util.say`/`Sim:say`) and `Theme.words` (client); Sanity, the Fixers tab, sins, workshops, "the City", the guidebook and more are gated off or reworded for BitLeveling; `tests/no_trace_check.luau` scans every BitLeveling state at pc and phone plus the whole guide (0 traces; a short allowlist of BitLeveling's own words such as the Association Archive). Other packs are unchanged. **Text check**: `lune run tools/ui/textlint` renders every state at pc and phone and flags overlapping, crowded, clipped, "..."-cut and tiny text, uneven letter wordmarks and spacing slips (double spaces, a space before punctuation, uneven separators); allowlist `tools/ui/textlint_allow.json`; `node tools/gui_render/textlint_selftest.js`. The menu and intro BITLEVELING logo is laid out by each letter's real width at one size with even tracking. **Every screen at 0**: the text check finds nothing on all 122 states at pc and phone (was 1,209 on the combat HUD, auction house, group results, progress, guild directory, legacy, forge and market screens alone): one separator style per line ("  ·  "), our own words wrap instead of ending in "...", labels at least 11 px on a phone, rows of cells as tall as their tallest (`ItemLineAlignment = Stretch`), the live events column shows the first event in full on a phone and stays clear of the skill bar, a celebration banner steps the toasts down under it, a long stake chip wraps. The check's "lines" rule measures at 10x and counts only crossings over 1 px (Montserrat's ascent and descent are 0.94 em, so LineHeight 1 lines never touch). **Weapon buff lines**: `WeaponCard.buffOf/buffLine/withoutBuff` put a weapon's buff (a mark by kind, its name in gold, one short line) on the Arsenal tiles, the auction cards, detail, sell and history, and the Forge (with what forging the next star adds) | `client/UI/*`; before/after sheets made with `tools/ui/screens` |
| Simpler screens | for younger players: fewer words, icons first, bigger buttons, one main action per screen. The HUD's top chips are icons clear of Roblox's own; stats read VIT/STR/AGI/INT/CHA/LUCK/MANA; the tabs carry icons; the DO tab is icon sections from the activities' headings (`act.*` emblems); plainer birth and event stakes. The life creator has **Clothes** as its own step: a top, bottoms and shoes, each with a colour, picked a piece at a time (never a whole outfit, `Games/BitLeveling/Clothes.luau`, drawn by `Avatar.PIECES`). **On a PC**: key caps shown only with a keyboard and a pointer (`client/UI/Keys.luau`): 1-9 take an event card's choices, Backspace closes the top sheet then the drawer (Esc is Roblox's own menu); hover and press on every tile, step and card; a faint inner edge on Hunter panels (`Kit.inner`); wider layouts (birth cards two by two). Text check 0 on these screens at pc and phone | `client/UI/{Hud,QuickStart,EventCard,BirthReveal,Menu,Keys}.luau`; sheets made with `tools/ui/screens` |
| Buttons and motion | every button lifts, presses, ripples, shows focus and can't be sent twice; the +1 YEAR button breathes, rolls the age like an odometer, and holds to age 2 or 5 years (stopping at any card); Space/Enter/pad X age a year; a Reduced motion setting | `client/UI/Motion.luau`, `Kit.luau`, `Hud.luau`, `tests/buttons_check.luau`; GIFs with `tools/ui/frames.luau` |
| Sound | every button, swing, spell, monster and Gate has a sound (Roblox's own library). **Every ability, beat by beat** (the user: "find good SFX for abilities"): 76 new bank sounds from 268 Creator Store recordings (ProSoundEffects and Roblox only, all passing `verify_ids`); a move's cue is its element x shape x tier: a wind-up on the cast (risers from C rank), a release (a weapon art adds its family's flourish; an ultimate rings a stinger), an impact where it lands at SkillFx's own landing time (by weight, ground cracks, an S-rank bass drop, lighter hits on later targets), a tail on big moves, channel loops for beams, zones and guards; 89 signature moves have their own; procs, combos (shatter, spread, aerial, launch) and the skill bar (ready blip, no mana) too. A mix that never clips: 24 ability voices of 40 (16 on a phone) in three priorities, per-cue and per-Hunter caps, a duck under ultimates, at most 4 loops | `client/Sfx.luau`, `client/AbilitySfx.luau`, `client/WorldSfx.luau`, `docs/SFX.md`; `tests/ability_sfx_check.luau` |
| Studio plugin | install the game, preview everything, play-test buttons, the mesh importer, the bridge | `src/plugin/*`, `tools/studio_bridge/bridge.py` |
| Blender | 288 character/monster/weapon meshes and 473 world meshes, made from scripts. **In the game with no token** (the user: "I want them imported in cutscenes and everything too", "try to do it without a token", "remember to add the models you made for everything into the game"): all 761 meshes ship packed in the place (`Hunter/KitPack`, 2.81 MB, 394,341 triangles) and each client builds them with EditableMesh in four tiers (body and hair first, the world last, 4 ms a frame) and dresses what it sees (`client/KitDresser`): the intro's street (facades, lamps, police cars, barriers) and party, the title and menu podium, cutscene extras, the R6 rigs in the life-sim screens' viewports, the city (with a Dungeon Break's broken street and the shops' shutters), dungeons (with the Double Dungeon's lamps, bell, seals, obelisks and long stair), every monster kind (the four newer families with meshes of their own), bosses' bodies **and the look pieces the server places** (helmets, hats, halos, wings, horns), weapons and characters. Every mesh made is packed, every packed mesh is asked for, every role asked for has its mesh: `tools/blender/kit_audit.luau` counts it, `tests/kit_coverage_check.luau` fails on a gap. Needs the place's Mesh / Image APIs setting (section 7); a published kit still wins | `tools/blender/kit.py`, `world.py`, `pack_kit.py`, `kit_audit.luau`; `Hunter/KitFromData.luau`, `KitCodec.luau`, `client/KitDresser.luau`; `tests/kit_runtime_check.luau`, `kit_coverage_check.luau` |
| VFX | 35 effect textures (an OpenCV finishing pass, `--cv`, and six normal maps), **in the game with no token**: packed in the place (`Hunter/FxTexturePack`) and built with EditableImage a few a frame (`client/FxTextures`, 16 MB on a PC, a set of 16 elsewhere), drawn as pooled camera-facing sprites and ground planes (`client/FxSprites`). **A PC high tier** (keyboard PC, graphics 7+): bloom, a colour punch on crits and ultimates, sun rays and an exposure flash on S-rank, depth of field in cutscenes and ultimates, a red/cyan edge fringe on impact frames (`client/PostFx`); caps 340 parts, 260 sprites, 36 planes (base PC 171/90/12, phone 99/36/5); sprite trails, smoke, scorch and crack marks, bouncing debris, glass shockwaves, harder monster flinches with sparks and dust, weapon swing trails in the enchant colour, glints on star and Shiny weapons. Off with Reduced motion or effects off; the Neon look if images aren't allowed | `tools/vfx/make_textures.py`, `pack_textures.py`; `client/{FxTextures,FxSprites,PostFx,CombatFx}.luau`; `tests/vfxboost_check.luau` |
| UI art (optional) | picture pieces (ForgeGUI's, or any PNG) on the drawn screens: a sheet splitter that trims pieces and finds their nine-slice centre, an image list, a place-art helper that falls back to Kit's drawn style while a piece has no id, publishing from the bridge, the plugin or Open Cloud, and offline previews. Off until `Config.uiArt = true`; so far the prompt card, its main button and tooltips can wear it | `tools/ui/art/` (`uiart.py`, README), `Hunter/UiArt.luau`, `client/UI/Art.luau`, `.mcp.json` (`forgegui`); `tests/ui_art_check.luau` |
| VFX layers | every move is drawn as **stacked layers across phases**, not one shape (the user: "make a move have multiple layers of vfx"). A move's effect is a recipe (`client/FxRecipes`, pure data): layers with a kind, a phase (wind-up, release, travel, impact, linger), a delay and duration, an anchor (caster, feet, hands, weapon, path, target, ground), a colour from the element's palette, a tier scale, easing, a priority and the lowest quality that draws it; `client/FxLayers` draws them through CombatFx's pools. Every move: its magic circle, its own shape, the muzzle flash, the hit flash (shake by tier, hit-stop from B on your own moves, the cinematic on S and ultimates), the element's own impact (fire's burst, ice shards and spikes, forked bolts from above, spiral streaks, rock chunks, smoke tendrils, bubbles, runes, leaves, rings), the shockwave rings and the element's residue (scorch, frost spread, static arcs, dust, a rift, miasma...), and one more a tier from D: a ribbon on what flies, a glow shell round the shape, the shape family's own (sky mark, afterimages, a pulse shell, a zone circle, a guard's shell, a body glow), the element's release or travel flourish, debris and dust. E 7-8 layers, S 12, an ultimate or a Monarch's move more (embers, a crown in the Monarch's colour). Weapon blows: an inner white arc, a coloured rim and a dust kick on every swing, an afterimage and debris on heavies and finishers, tinted by the enchant. Budgets: a move's pieces (phone 220, PC 500, high 640), a second's (420 / 950 / 1500) and how full the pools are (priority-3 layers drop at 75%, priority-2 at 92%, priority-1 always draw); a phone draws the layers marked for it (at least 3 a move, 7 on average); body glows are pooled Highlights (0 / 2 / 4); delays are generation-checked so `cleanup()` drops whatever was pending | `client/FxRecipes.luau`, `client/FxLayers.luau` (from `SkillFx` cast, release, travel and impact and from `WeaponFx` swings); `tests/vfx_layers_check.luau`; `lune run tools/vfx/layer_audit.luau [--tier=high,base,low] [--root=older checkout] [--weapons]` (every move's layers phase by phase), `layer_sheet.luau [--tag=x]` then `python3 tools/vfx/render_fx.py layers_moves_a_x` (wind-up, release, impact, linger frames), `group_fight.luau` (4 Hunters and 20 monsters on each tier), `fx_harness.luau` |
| Blender tools | render QA and contact sheets (OpenCV), quad remeshing (QuadWild via QRemeshify), garments sewn from GarmentCode patterns and draped on R6, Cycles beauty renders, a BlenderProc dataset, blender-mcp | `tools/blender/{render_qa,contact_sheet,remesh,garments,beauty,bproc_dataset}.py`, `setup_tools.sh`, `.mcp.json`; [`STUDIO_AND_BLENDER.md`](STUDIO_AND_BLENDER.md) "More tools" (every dependency and licence) |

---

## 5. Where things are

```
src/shared/Engine/          the life-sim engine (any pack)
src/shared/Games/BitLeveling/   this game's content: Spec, events, guilds, houses, skills, store
src/shared/Hunter/          the Hunter systems both worlds share: weapons, forge, monsters, looks, rig, meshes
src/shared/Wire.luau        packs mixed tables so they survive a RemoteEvent
src/server/init.luau        the life-sim server
src/server/HunterLive/      the live city: map, dungeons, monsters, NPCs, events, combat
src/server/AuctionHouse/    the worldwide auction house
src/client/App.luau         the life-sim client
src/client/UI/              every screen
src/client/*.luau           the live city client: combat, camera, cutscenes, effects, sound
src/plugin/                 the BitLeveling Studio plugin
games/*.project.json        Rojo projects (BitLeveling, its kit, the plugin)
tests/                      every check (lune); tests/harness.luau fakes a Roblox server
tools/                      build scripts, the UI renderer, Blender, VFX, the Studio bridge
```

Games other than BitLeveling in the repo (City, Undermere, Emberhold) are the kit's older packs.
None of their code, art or sound reaches a BitLeveling session (`tests/no_old_models_check`): the
City pack's skyline (`client/BackdropCity`) and Undermere's crater (`client/Backdrop`) load only
for those packs; BitLeveling's backdrop is `client/BackdropSkyline`.

### The life screen after the play-test pass (the user: "change this WHOLE gui layout")

| What | How it is now | Files |
|---|---|---|
| Life screen (PC) | three panels that always fit (no stale shift pushing the left one off-screen): YOU on the left (the character, name, **class tag** in its colour by the rank, money, stat bars), the life feed and event cards in the middle with a big **+1 YEAR** under them, the hub on the right with five tabs **DO, PEOPLE, STORY, YOU, MORE** (no CITY). STORE and MOD sit under Roblox's top bar (`GuiService.TopbarInset`) | `client/App.luau`, `UI/Hud.luau`, `UI/SidePanel.luau`, `UI/Layout.luau` |
| Life screen (phone) | header with name, dials and the class tag; the action bar is **DO, +1 YEAR, WALK** | `UI/Hud.luau` |
| The city | **WALK THE CITY** on the action bar (Hunter) once you're born (`actions.walkCity`, the server still refuses a walk with no living life). The old CITY tab's chronicle is at the end of STORY | `UI/Hud.luau`, `client/App.luau`, `UI/SidePanel.luau` |
| DO | a short list under four headings, **Grow, Hunter, Life & Money, Health** (`Games/BitLeveling/DoList.luau`: a keep list; every other activity is `unlisted`, still in the content). One card look (`DoTab.card`): a drawn icon, the name, one plain line, chips that wrap (price, gains, NEW). A heading with one card folds into the next. Class skills list two at a time (`listCap`, Engine/View). `lune run tools/do_counts [-- --names]` counts it by age | `UI/DoTab.luau`, `Engine/View.luau`, `Base/init.luau` |
| MORE | one flat list with headings (This life, Other players, The game): Job, Gear, Quests, Goals, Team, Friends, Rankings, Archive, Mana, Past lives, Store, Guidebook, Menu. The Hunter Life sheet is "Life & job" with Job, Gear, Quests, Friends, Records | `UI/SidePanel.luau`, `UI/Sheets.luau` |
| YOU | a **Your class** card first: the badge, the class in its colour, one line, LEANS ON (its stats, `Theme.classes[id].stats`), or "No class yet". The fight/city HUD shows the class badge and name by the health bar | `UI/SidePanel.luau`, `UI/HunterUi.luau` (`classTag`), `UI/CombatHud.luau` |
| Tour | five short steps (This is you, Live a year, Do things, Find things, Walk the city), each card sized to its words, placed by its target, SKIP on every step | `UI/Tutorial.luau`, `client/App.luau` (TUTORIAL) |
| Skill tree | NEXT STEP box at the top of the card (the best star to chart now, SHOW ME), "Needs: ..." on locked stars, and a three-line first-look hint (`skyHintDone` flag, shown once) | `UI/ProgressionPanel.luau`, `server/init.luau` (FLAG_KEYS) |
| Alerts | **one system** (`UI/Alerts.luau`): info, good, warning, danger, each with a colour, a drawn icon and a UiSounds cue; four at most, repeats merged as "x3", danger stays until tapped; App's and HunterLive's toasts and LiveEvents' Gate alerts all use it | `UI/Alerts.luau` |
| Spacing | one scale in `Theme.space` (4, 8, 12, 16, 24, 32) and button heights in `Theme.buttonH` | `UI/Theme.luau` |
| Glyphs | no font arrows or ticks on the life screen: `Kit.chevron` draws them | `UI/Kit.luau`, `UI/EventCard.luau` |

**Softer buffs.** Birth talents (`Games/BitLeveling/Skills.luau`, `SOFTEN = 0.4`: growth
`1 + (g - 1) * 0.4`, flat stats x0.4; the descriptions are made from the numbers), build growth
(`Hunter/Builds.luau`: primary x1.2, solo x1.25, secondary x1.1, weak x0.85), and DO gains
(`DoList.GAIN = 0.5`, never under +1; Vitality and money unchanged). `lune run tools/life_numbers
-- --lives 60` prints awakening, ranks, stats at 30 and lifespan.

**UI shots.** Devices `pc1280`, `pc1366`, `pc1712`, `pc2560`, `phonesmall`, `phoneland` in
`tools/ui/rig.luau`; states `tutorial`, `tutorial-step`, `alerts`, `progress-hint` in
`tools/ui/states.luau`.

**Saves.** `life.spine.acts` keys are strings now (`a1`, `a2`, ...): a number-keyed table with
gaps isn't saveable (`tests/run` "sparse array"); old saves are moved over when read
(`Story.luau`).

---

## 6. Work in progress when this page was written

See section 29: every half-done part has a branch of its own on GitHub (`claude/wip-...`), saved every few minutes while
it is worked on.

---

## 7. What still needs doing (the Studio steps are current; the rest is from mid December)

In order of what matters most for a real launch.

0. **Press PUT THE 3D MODELS IN in the plugin, save, Play** (HOW_TO.txt STEP 3; see "After the
   play-test 'it looks like an old Roblox game'" below). The health block's "models" lines then
   say which groups show as models. Paste ServerStorage.MeshIds into `Hunter/MeshIds.luau`.
1. **Or turn on "Mesh / Image APIs" for the place. Publishing the meshes is now optional.** The
   Blender meshes ship inside the place with no token and no upload. `Hunter/KitPack` holds all
   761 meshes as packed Luau: 2.81 MB, 394,341 triangles (288 for characters, monsters and
   weapons; 473 for the world). Each player's client builds them when it starts
   (`Hunter/KitFromData`, with EditableMesh). It then dresses everything that player sees
   (`client/KitDresser`): the intro, title, menus, the life-sim screens' rigs, cutscenes, city,
   dungeons, Hunters, NPCs, monsters, bosses (their look pieces too) and weapons. Every mesh the
   Blender scripts make is in the pack and asked for by the game, and every role the game asks
   for has its mesh: `lune run tools/blender/kit_audit.luau` prints the counts (made, packed,
   asked, and what's still built of parts), `tests/kit_coverage_check` fails on a gap. Roblox switches EditableMesh off in published games until
   **you** switch it on, using either of these:
   - Creator Dashboard: the game > **Configure > Settings** > **Enable Mesh / Image APIs**.
   - Studio: **Experience Settings > Security** > **Allow Mesh / Image APIs**.

   Read the Terms of Use that the toggle links to before you turn it on. Without the setting
   everything stays parts, as before: nothing errors, and the client logs why. The same happens
   on a device whose editable-memory budget runs out.

   The VFX stream's EditableImage textures need the same toggle. `Config.kitFromData = false`
   turns this path off.

   Publishing is still better when you can do it. A published kit wins over the data kit. It
   costs no build time on the client and no client memory budget, and the server dresses with
   it. (With the data kit, each client dresses the boss look pieces the server places: they carry
   their role, `MeshRole`, from the server either way.) To publish, pick one:
   - **The plugin:** MESH KIT > *Build from data + publish*, pick `tools/blender/out/kit_mesh.json`,
     then again with `world_mesh.json` (unzip `world_mesh.json.gz` first). Then *Ids -> MeshIds*,
     and copy `ServerStorage.MeshIds` over `src/shared/Hunter/MeshIds.luau`. *Effect textures*:
     select everything in `tools/vfx/out`, then copy `ServerStorage.VfxAssets` over
     `src/shared/Hunter/VfxAssets.luau`.
   - **The bridge:** `python3 tools/studio_bridge/bridge.py serve`, connect in Studio (BRIDGE >
     Connect), then `python3 tools/studio_bridge/bridge.py import all`. It writes the id files for you.
   - **Open Cloud:** give a Claude session an API key through the environment's Network secrets
     (host `apis.roblox.com`, header `x-api-key`; never paste it in chat), and it can run
     `tools/upload_all.sh`.

   Commit the two id files afterwards. If you published either kit before this pass, publish
   both again: `kit_mesh.json` now has 288 meshes (the sporefolk's cap and gills, the wasps'
   wings, sting and banded abdomen, the tortoises' shell, the gremlins' ears and teeth, the
   dwarves' braid, a ring on its side for halos and collars), `world_mesh.json` 473 (the Double
   Dungeon's lamps, signs, bell, seal, obelisk and stair; a broken street's scorch marks, snapped
   and fallen lamp posts, wrecked car and tape; the shops' roller shutters). The two cloth meshes (`cape_skinned`, `scarf_skinned`)
   need Studio's Import 3D on `kit.fbx` to publish, because they have bones. The data kit builds
   them with their bones.

   If you change a mesh in Blender, run `tools/blender/run.sh pack_kit.py` to pack it again.
2. **The first real play-test in Studio.** Nothing here can run Roblox itself; the code is
   compiled, type-checked and tested on a fake server, but the first true run is yours. If you
   set the place up by hand (not from `build/BitLeveling.rbxlx` or the plugin's install), set
   **Workspace > FallenPartsDestroyHeight** to `-5000` first: Gates are built at Y = -1600, and
   Roblox's default of -500 would remove your character as you walk in. Then check:
   the title and creator; aging up; awakening; a Gate alert and its cutscene; walking into a
   dungeon and clearing it; a world boss; the Forge stall (press J); the Auction House with two
   servers (Team Test); a duel; a boss fight in a life turn by turn (the timing bar and brace ring feel fair on a phone, a pad moves between the moves, the finishing push on the 3D stage); a group run with two players (Team Test): a fork split, help-up prompts, a carried player's share, a boss moment at the end boss's phase change (the weak points sit where a blow reaches them, the rune circle's pads light and can be stepped); the phone layout (Studio's device emulator). Write down anything
   odd and hand it to a session.
3. **Check the walked dungeons live.** The 54 kinds and 9 layouts are tested on the fake server
   and rendered in Blender, but these need a real server: brightness of the pale and open-sky
   kinds (darkened in Blender renders, but Roblox's lighting differs: Salt Mirage, Celestial Palace, Wyvern Roost, Overgrown Ziggurat); monsters climbing
   tower ramps and being put back after falling off platforms; the frame rate in an S-rank tower
   (the heaviest build). Also: a raid fought on a card still uses the card's boss; only walked
   Gates use the kind's own boss.
4. **Check the new characters live:** the round head and the faces (thin `FaceBit` parts on the
   head, drawn in viewports too) at Roblox's own distances and lighting, weapons at the grip point while swinging,
   gloves on the arm's end, and picking clothes a piece at a time in the creator on a phone.
5. **Garments on the characters.** The long robe, hooded cloak, coat skirt, draped cape and loose
   sleeves are in `kit.py`'s writer and drawn by `R6Rig` (`R6Rig.GARMENT`); re-import `kit.fbx` in
   Studio and Register the kit roles. They cost 3-7x the triangles of the old pieces, and a long robe's legs cut through it when
   walking. The effect textures were regenerated with `--cv`, so upload them again too.
6. **Polish passes after the merges:** re-render every screen at PC and phone and fix what looks
   off; a balance pass on the economy with the wearables in (Forge's and Wearables' economy tables; the weak stat's pull is mild: about 2 points by 30, lower its x0.75 growth if wanted); pacing of
   the Journey against the chapters (A-rank trials are slow, because A-rank Gates are rare; about 57 quests can be active at once in a busy life); performance with many players (the city streams, but big
   events and many monsters are the risk).
7. **Before publishing to the public:** set the place's DataStore and MemoryStore access in Game
   Settings; decide on the fan-work question (the store stays off); age rating questionnaire;
   a thumbnail and icon.

### Known limits (from BITLEVELING.md)

- **A Gate near everybody, with four Hunters or more spread over the city:** a lone Hunter has one within 700 studs 96% of the time, four or fifteen about 55% (somebody can still wait 25 minutes). The knobs are `posted.every` (one posted Gate for this many walkers) and `posted.next` (seconds between them) in `server/HunterLive/Pacing.luau`; about 28 Gates an hour gives 70-75%. Measure with `lune run tests/gate_rate_check 4 60 look`.

- NPCs and monsters chase and strike without pathfinding around buildings (dungeon rooms are open,
  so it holds there).
- The live city is one shared city, whatever each player's life city is.
- The Auction House search sees the 500 listings ending soonest (MemoryStore limits); past that it
  needs an index split by kind and grade.
- Not yet heard or seen in Roblox: the ability sounds' volumes and pitches (set from each recording's description and length; the ultimate stingers ring 3-6 s); the PC tier's post-processing (the proof renderer only approximates bloom, sun rays and depth of field; the Wind "Sky Render" lance whites out when the camera is right at it).
- The no-token kit, unconfirmed until a real device: CreateMeshPartAsync time and memory with all 761 meshes alive per client, whether these meshes render in ViewportFrames (`client/UI/RigView` builds its rigs again when a kit tier arrives), whether cloth bones bind, and how hiding the server's parts (LocalTransparencyModifier) performs at city scale. Each falls back to parts, never an error. Only Studio can also confirm: a boss's look pieces dressed on each client (a wing's mesh riding its Motor6D as MonsterAnim beats it, a halo's ring, a pointed hat) and hidden again when the boss goes; the whole-head meshes laid over an elf's, a demon's and a lycan's parts head (`HeadKit`: each is set where its face meets the parts' face, so a helmet on a lycan can sit inside its mane); a shop's shutter swapping to the kit's roller shutter once it has rolled down (a world mesh doesn't follow a tween); the Double Dungeon's moon, star and sun lamps and the wall candles (hosts unseen as parts, `WorldAlpha` 0) in Roblox's own lighting.
- Rows of cells as tall as their tallest (the lobby pickers, the Arsenal's wear rows) use
  `ItemLineAlignment = Stretch` with a fallback that resizes on AbsoluteSize changes; the fallback never
  runs offline, so check those rows in Studio.
- The offline renderer doesn't draw particles, lights or SurfaceGuis on parts, so glows and auras
  are checked by structure, not by eye.
- `ItemPreview.wearable` builds the piece through the rig (two rig builds the first time a piece is
  shown, then cached): fine for a page of cards, real work in Roblox.
- Hats and hair leftovers: without the mesh kit, the crystal hairpin's top stands up to about 0.3
  off rounded block hair (it leans 30° and the fit moves pieces without tilting them); a headset's
  free end stands about 0.15 off the afro and 0.13 off the spiky cut; bands look wide on flared cuts; some thin kit caps
  let the head show until the kit meshes are made again; the mage hat's brim shows a 0.04 sliver.
- Catalog hair is checked offline on stand-ins made the way catalog hair is (a Handle with its
  attachment, a SpecialMesh or a MeshPart); real catalog meshes, and how a dye's tint reads on each
  one's texture, are only seen in Studio. A tint multiplies the texture, so a light dye on a dark
  texture stays dark; a MeshPart hair with only its own TextureID is flattened to the dye.
- The city behind the menus (`client/BackdropSkyline`) is checked offline by `tools/backdrop/scene`
  and its renderer, which approximate Roblox's lighting, fog, atmosphere and bloom. Only Studio
  shows: the real look of the hour and weather presets (Atmosphere haze, the night's bloom on the
  windows), the GateVfx whirlpools hanging in the sky at distance, the Blender kit's world meshes
  dressed on the skyline (`KitDresser`, with EditableMesh on; parts otherwise), the frame rate on a
  phone with the lite version (about 2,200-2,700 parts) and the slow parallax drift.
- A boss's look is placed for the size it has when dressed (after `ScaleTo`): scale a boss again
  afterwards and `BossLooks.apply(model, id, { force = true })` it again. The boss looks' kit-mesh
  pieces (`crown_spiked`, `horn_ram`, `pauldron_boss`, `core_rune`, `spine_ridge`) are untried in Roblox.

### After the play-test of the walked city (five bugs)

The user's Studio play-test (Play Solo): walking the city crashed the game, many Blender meshes
stayed parts round the bosses, the neon was a mess, the fight minigames lagged, and cars drove
into people in the cutscenes. What changed, and what only Studio can confirm:

- **Walking the city** (`client/KitDresser`, `Hunter/WorldKit.dressOne/undressOne`). The client
  used to lay about 38,000 MeshParts over the whole city (16,700 inside the old 1,024-stud
  streaming radius), a whole unit a frame (up to 590 at once), again on every kit tier, on top of
  the server's 27,000-part city and the 5,000-part menu city, with all 761 EditableMeshes alive.
  Now: the live city is dressed a part at a time near the camera (RADIUS 260 studs, undressed past
  1.35x that), nearest first, CAP 2,600 meshes; people and monsters within 220 studs (bosses 420),
  70 at once; a phone 170 / 1,000 / 30. At spawn that's about 480 parts and 1,000 meshes. A
  **safe mode** takes every mesh off and stops the kit build when memory grows 1,500 MB over the
  start (phone 600) or passes 6,500 MB (phone 2,000), or after 8 dressing errors: the city stays
  plain parts and walkable. The menu's city is taken down while you walk and built again after.
  Streaming holds 512 studs round each client (place file, template, plugin install; the server
  warns past 640). Measure it offline: `lune run tools/perf/city_budget`. Only Studio shows the
  real memory and frame time, and whether 260 studs is far enough to not see the plain parts.
- **The Blender kit built on the client** (`Hunter/KitFromData`): each EditableMesh is turned
  into opaque content (`AssetService:CreateDataModelContentAsync`) and destroyed once its MeshPart
  is made, so the editable budget only holds the few being built; where that call is refused the
  mesh is kept, up to 300,000 triangles (phone 110,000). Identical meshes are built once (13 in
  the world kit), what's asked for near the camera is built first, the world starts alongside the
  people's tiers, and the build stops if memory grows 900 MB (phone 350). Creatures and bosses
  are packed at 640 triangles at most and the world at 640 (hard-surface pieces merge flat faces):
  394,341 -> 357,029 triangles. `CreateDataModelContentAsync` on a client is untried in a real
  place: the Output says which way it went ("let go" or "kept"). The published kit (the plugin's
  "Build from data + publish", then "Ids -> MeshIds") still wins and is the full fix.
- **Neon** (`Hunter/NeonRule`, `client/LightGuard`): a big bright Neon surface (bigger than about
  5x5 studs, not a thin trim, not dark, not faint) is built plain in the city and the dungeons, and
  made plain on the client for anything else; signs (`Sign`), the boss moments' marks and parts
  marked `NeonOK` keep their Neon, a dungeon's sky stays Neon but dimmed. The city's lit window
  bands and road lines aren't Neon any more. LightGuard caps bloom at 0.4 shared (less when more
  than 6,000 sq studs of Neon glow), threshold 1.3, sun rays 0.12 shared, exposure 0.3, and
  publishes the limits on Lighting (`Guard*` attributes) for PostFx to aim inside. Measure:
  `lune run tools/perf/neon_budget`. Only Studio shows how the city reads at night without its
  glowing windows (warm SmoothPlastic now) and whether a plain effect shell looks right.
- **Minigames**: FightView's moments step every rendered frame (RenderStepped) instead of
  `task.wait(1/30)`; the walked boss moments tell the HUD at most every 0.12 s and take 12 taps a
  second from a client. Not felt on a real device yet.
- **Cars and people**: `tests/cutscene_check` looks at every frame of the opening (nobody in anybody,
  the camera in nothing). The live city's cars wait for civilians on a crossing
  (`CityLife.walkers`), but a civilian doesn't wait for a car already crossing; a cinematic's
  runners stop short of a car (`Cinematics.runners`). With many civilians a busy crossing may hold
  its cars longer.
- **What the Output says** (one `[BitLeveling]` line a stage): `walk:` in and out of the live city;
  `backdrop:` the menu's city taken down and built again; `kit:` published / waiting / building,
  a line a tier, then the totals and whether each EditableMesh was let go or kept, or why it
  stopped; `dresser: on:` its limits, a status line every 10 s while the world meshes change, and
  `dresser: SAFE MODE (...)` with the reason; `light:` when the bloom is held back for the Neon
  about; `streaming:` the radius the server found (a warning past 640).

### After the play-test of the outfits (faces, clothes, one character, unlocks)

The user's Studio play-test: "face expressions doesn't work", "clothes don't work", "outfits are
very bugged", "it's the blocky version, not the Blender outfits", "I want the Hunter look to be
the same as your normal life look", "I want outfits to become unlockable or buyable in game",
"there is WAY too little gear". What changed:

- **Faces are parts now** (`R6Rig` face section, `R6Rig.FACE`). They were Frames on a SurfaceGui
  (`FacePlate`), and a ViewportFrame doesn't draw SurfaceGuis: every creator stage, the life
  screen's figure and the menus showed a blank head, so no face or expression ever changed there.
  Each eye, iris, pupil, shine, lash line, brow and mouth is a thin `FaceBit` part (a flattened
  ball or a bar) welded to the head and bent round its curve; the eye is cut to the lids' opening
  (no skin-coloured covers). `FaceDrawn` on the model says which face it wears. Other code that
  hid or faded the face now handles `FaceBit` (`PlayerFx` ghosts skip it; `HunterLive/Npcs`
  knockdown and restore keep each piece's own `BaseT`).
- **Clothes:** a waistcoat, vest or tabard on a broad/heavy build floated off the torso: the
  build's padding is filled (`BodyFill`, covered by the kit's torso mesh). Each pick changes the
  stage at once and keeps the others (`tools/ui/look_flow`, 58 checks: the creator, BE BORN, the
  life's look and HUD figure, a JSON save and load, the city character, the unlocks).
- **One character** (`Hunter/OneLook`). Every place that draws you builds from the life's own
  look (`life.r6`, `Engine/Sim` `appearance.r6` and `appearance.worn`) with the same extras:
  the rank and class, the weapon you hold (stars, Shiny, enchants, element), the charm and the
  worn wearables as accessories. Used by the city's spawn (`HunterLive.spawnCharacter`), every
  menu figure (`RigView`, `AvatarView`), the title podium and the wardrobe's preview. There is no
  second look any more (the podium used the profile's look, the city used a class default).
- **The Blender kit in viewports:** `RigView` retried never after one failed load and cached plain
  figures; it now retries every 3 s, and `KitFromData.onChange` (a tier built) rebuilds every
  figure shown (`RigView.onForget`, `AvatarView.rebuildShown`). `KitDresser` safe mode no longer
  refuses your own character and the scene's figures (`KitDresser.stillDressed`). Tiers 1-2
  (body, hair, clothes, gear) are built first, as before.
- **Unlocks** (`Hunter/Unlocks`, saved in `data.cosmetics`, kept across lives). A free starter
  set of 64 pieces (7 tops, 6 bottoms, 5 shoes, 16 hairs, 5 faces and the plain extras); colours,
  eyes, skin and brows stay free. The rest unlock by playing (each class's rank sets, whole, at
  each rank reached, with a "<R>-RANK SET UNLOCKED" alert; tiers of armour, auras and back gear by
  rank; uniforms and suits by age; work clothes by career; 7 special pieces from Journal quests)
  or are bought: Mana 1-6 (`data.glow`), or this life's money at 4 million won a Mana. The 167
  accessories unlock by rank and class, by buying them in the life shop (charms), or for Mana.
  Old saves keep what they wore (`data.r6unlocks`, once). The server checks every save and BE
  BORN (`Unlocks.restrict`), and `r6Unlock` is the only way to buy. The grant runs after every
  life response (`S.responseHooks`, `res.unlocked`). Counts: `lune run tools/avatar/gear_audit`.
- **The WARDROBE** (`client/UI/R6Creator`, was the HUNTER CREATOR): RANK SETS first (every
  class's E-S sets, yours on top, tap to try one on at its rank), then body, hair, outfit, gear by
  class, colours, accessories. Locked pieces show a lock and the short way to get them; tapping
  one tries it on and a buy card says the whole way and its price. SAVE takes locked pieces off.
  One tap from the city (the dock's WARDROBE), two from the life screen (tap your figure, then
  Wardrobe; or the Gear tab's Wardrobe button). The NEW LIFE creator shows the same locks, and its
  GEAR tab now has headwear, extras, gloves, back and marks.
- **Pictures:** `lune run tools/avatar/look_shot.luau -- <faces|tops|bottoms|shoes|sets|file>`
  then `node tools/gui_render/shoot.js --dump <json> --png <png> --bg none --no-topbar`; the life
  figure next to the city character: `PAIR_OUT=<dir> lune run tools/ui/look_flow` then look_shot
  on `<dir>/pair.json`. States `wardrobe-sets` and `wardrobe-locked` in `tools/ui/states.luau`.
- **Only Studio shows:** the face parts at Roblox's distances and lighting (they're thin parts,
  0.02 studs off the head), the kit's meshes arriving in the viewports, and a phone's frame rate
  with a full menu of figures (about 75 parts each).
- Left as they were: sneakers' soles read as one slab under both feet from the front, and the
  raid leader coat's epaulettes are wide. Old tools still look for `FacePlate`
  (`tools/blender/dump_layout.luau`, `tools/avatar/r6_sheet.luau` face sheet); look_shot draws
  the faces now.

### The birth steps: where you're born, the family name and the talent (mandatory spins)

The user: "give player a location birth option with names that they can choose which country with
appropriate surnames etc" and "make family and skill rolls mandatory in character creation".
What's there:

- **Countries and cities** (`Games/BitLeveling/Countries.luau`, `Spec.world.districts`). Eleven
  countries in `Countries.order`: Korea, Japan, China, the USA, India, the UK, France, Germany,
  Russia, Brazil, Canada. Each has a name, a short line, a flag (three stripes and maybe a disc,
  `dot`), first names (`m`, `f`) and the family names of the people around you (`last`). 40
  cities (27 new): Korea's eight (Seoul's Gangnam, Mapo and Guro, Incheon, Busan, Gwangju, Daegu,
  Jeju), Tokyo, Osaka, Sapporo, Fukuoka, Beijing, Shanghai, Guangzhou, Chengdu, the California
  coast, New York, Chicago, Houston, Mumbai, Delhi, Bengaluru, London, Manchester, Edinburgh,
  Paris, Marseille, Lyon, Berlin, Munich, Hamburg, Moscow, St Petersburg, Vladivostok, Sao Paulo,
  Rio de Janeiro, Toronto, Vancouver, Montreal. Each city has `country`, `city`, Gate odds, its own guilds
  (`GuildList`), a news tone (`NewsLines`), a short line and an outing of its own on the DO tab
  (`Activities_Life`, `ac_city_<id>`: Dotonbori food night, a panda park, the Seawall...). The canon timeline's `country` /
  `abroad` handling covers every country: a canon event in another country reads as foreign news.
- **The creator** (`client/UI/QuickStart.luau`; the three new steps are `client/UI/BirthSteps.luau`).
  Steps: WHERE, FAMILY, LOOK, CLOTHES, GEAR, WHEN, CLASS, TALENT. On a phone the step bar scrolls
  (fixed 70 px steps, an arrow hint). FAMILY and TALENT carry an amber dot until spun, then a tick.
  - WHERE: a country grid (flag and name), then the country's cities as cards (name, line, Gate
    odds, news tone, guilds). A city tap marks the card in place; a country tap slides its cities
    into view on a phone. Changing country after a family spin says to spin again (the spin is
    per country).
  - FAMILY: a slot reel of the country's names (`familySpin`), landing in the tier's colour with
    sounds (`spinWin`; `shimmer` for Old House and Hunter Family, `slam` for Storied and up; a
    shake from Hunter Family up; a celebration for Storied and First Line). Then the house card (words, lore, perk) or the tier's flavour, and,
    if the family already has a name in that country, "Which name do you carry?" (`familyPick`).
    The button says what a spin costs: "Spin (N left)", "Free spin", or "No spins left".
  - TALENT: a slot reel that lands on the talent this life was dealt (`talentSpin`, free), then
    the usual talent card with the same rerolls as before (free rerolls a day, Rare+ for
    Crystals, the odds). The card's buttons take two rows when narrow.
  - BE BORN is locked (a lock, "Spin your family name" or "Spin your talent") until both spins
    are done; pressing it then warns ("NOT YET") and opens the missing step. The footer chip
    lists what's left.
  - The first name box has RANDOM NAME: a first name from the picked country.
- **Server** (`server/Surnames.luau`, `server/Progress.luau`, `server/init.luau` startLife):
  - `familySpin { country }` uses one earned roll. With no rolls left, the first spin for that
    country in this birth is free (`birthSpin.free`), so a new life is never blocked; a free spin
    moves no pity count. A second spin with no rolls is refused.
  - `familyPick { country, pick }`: the new name or the family's old one there.
  - `talentSpin`: shows the dealt talent (`data.talentSpun`); rerolls are unchanged.
  - `startLife { district, spins = true }` checks a real city, the family spin for its country
    and the talent spin ("Spin your family name first.", `need`). The birth uses the spins up
    (the next creator spins again) and sends `res.surnames` back. A crew start (`shared`) and an
    old client (no `spins`) skip the checks; an old client gets a family name the old way.
  - A WHERE pick wins over the Legacy birthplace perk (`Content.legacy.birthplace` runs only
    when nothing was picked).
- **Names by country** (`Engine/Sim` `namesOf`, `randomName(life, who)`, `Engine/Variety`):
  your parents (a mother from `f`, a father from `m`), siblings and relatives carry your family
  name and your country's first names; the people you meet where you live (Variety's locals,
  acquaintances) get that country's names, and a life that moves meets the new country's names.
  Foreign Hunters, the roster's named people and canon names are left as they are; no canon
  character is ever family or a friend.
- **The life view** (`Engine/View`): `district` has `country` and `city`; `born = { district,
  country, picked }`. BirthReveal shows the city with its country and "YOU PICKED IT". Old saves
  and lives without `bornDistrict` still load and build their view.
- **Checks:** `birthplace_check` (every country and city, born where picked, canon news at home
  and abroad), `creator_spins_check` (locked until both spins, rolls and the free spin, the
  talent reroll rules, old clients and old lives), `family_names_check` (family and locals have
  their country's names, foreign people keep theirs), `houses_check` section 4 (every country's
  list). States `creator-where`, `creator-locked`, `creator-family`, `creator-talent-ready`,
  `creator-talent` in `tools/ui/states.luau`; `States.spins(h)` does both spins for any driver
  that presses BE BORN (look_flow, gui_snapshot and game_steps do it too).
- **Only Studio shows:** the reel's sounds and timing, and the country tap's slide on a real
  phone (the test rig can't place items in a list, so its picture scrolls there itself).
- `Kit.chevron` drew "<" for "right"; it points the way it says now.
- Long family names (Tolentino, Tsujimura) fit: the HUD's wide panel shrinks the name, and the
  death card puts the years and the age under it.
- Test fixes found on the way: `activities_check` and `builds_check` now finish the practice
  hall's spar duel (`acx_spar`, choice 2) like `variety_lib` does. A life left mid-duel couldn't
  age and stood still to the end of the run; activities_check now fails on that outright.
  `builds_check` compares each life's primary and weak stat with that same stat's average in the
  no-build lives (it compared with the no-build lives' own would-be weak stats, which also
  compared which stats came out weak, and 40 lives' worth of that noise flipped it).

### After the play-test "it looks like an old Roblox game" (models and looks)

The user's Studio play-test: the game looked messy, "like an old Roblox game", the Blender models
mostly didn't show, faces were missing in the creator, weapons sat wrong in the hand, the neon was
too bright, the intro showed two Gates (one floating), cutscenes "didn't work", the plugin had
been dragged into the place. What changed (each with a line in the Studio health block):

- **One button puts every Blender model in the place** (`plugin/Lib/MeshImport.putIn`, the
  plugin's 3D MODELS (Blender) > PUT THE 3D MODELS IN). Each kit and world mesh is built in Studio
  from the packed data and published as its own Mesh asset (`AssetService:CreateAssetAsync`, six at
  a time, retries, twins once, Stop and go on later), the MeshParts are saved in the place's kits
  and `ServerStorage.MeshIds` is written. `CreateAssetAsync` with a whole Model holding
  EditableMeshes is refused in Studio today, so one-asset-per-mesh is the fast path. The game
  prefers what's in the place, then the run-time EditableMesh build, then parts. Steps for the
  user: HOW_TO.txt "STEP 3". Paste ServerStorage.MeshIds back into `Hunter/MeshIds.luau` to keep
  them in later builds.
- **The plugin inside a place** says so (`plugin/Main.server.luau`, `Health.misplacedPlugin`),
  and its game copy's scripts are all off (`tools/plugin/build_plugin.luau` fails otherwise).
- **Models per group** (`Hunter/ModelHealth`): characters, weapons, monsters, bosses (the server's
  look pieces), city: "N pieces, saved in the place / built by the Mesh API", or "blocks" and why.
- **Faces with the models in**: the kit dressed every face piece (FaceBit) by its shape as a
  "stud"/"seam" mesh and hid it, so any figure with the kit had no eyes or mouth.
  `MeshLibrary.roleOf` never dresses a face piece (`player_look_check` 11 checks it).
- **Weapon models**: every one of the 431 weapons is its own Blender model, packed in the place
  (`Hunter/WeaponPack`, 3.4 MB, its own folder: `pack_kit.py` never touches it). Each is a short function
  named by the weapon's id: `tools/blender/wk_each_s.py` (then `_a _b _c _d _e`, a file a grade);
  `weapons_kit.py` has the twelve Raid Kit arms. `wk_each.py` says how they're written (outlines, blades,
  hilts, shields, bows, books), `wk_core.py` has the modelling tools. **A new weapon**: give it an entry in
  `WeaponsMore.luau`, write `@w("its_id", "family", tier)` in its grade's file, look at it
  (`<bpy venv>/bin/python tools/blender/weapons_kit.py each its_id`, or `each s` for a grade's sheet), then
  `weapons_kit.py pack`. Until it has one it wears its family's shared body (`wk_families.py`). Run the pack
  again after merging, never merge the pack by hand. In the game's hands:
  `lune run tools/blender/wk_dump.luau out.json kiln:rest,stance,carry` then `wk_shots.py`.
  `Hunter/WeaponKit` builds a design: a few pieces, one a colour, each an unseen socket its mesh is laid
  over, and at most 14 plain blocks that show until then (or for good without EditableMesh). A client
  builds a weapon's meshes when it first sees that weapon (`KitFromData.arm`). Where effects start:
  `WeaponKit.point(model, "EdgeTip")`. Every weapon has Tip, EdgeBase, EdgeTip and Grip; what shoots a
  Muzzle, what casts a Focus; some also Gem, Star, Core, StrikeFace, ShieldFace, HammerCore, KnuckleL/R,
  RingPivot, Spine, Halo, Furnace, OffGrip. A mark's LookVector is the way its effect goes. The packer
  (`wk_marks.py`) puts a mark that is off the model back on it; `tests/weapon_points_check` measures every
  one against the meshes. What floats is on a Motor6D
  "<Name>Float" moved by `client/WeaponIdle`; set its attribute `Held` to move it yourself. A bow's arrow
  lies along the bow (`ArrowFloat`, attribute Rest); `WeaponIdle` nocks it when the bow is held upright. `tests/weapon_kit_check` (every
  weapon has its own design, no two share an outline), `tests/weapon_grip_check -- all` (every weapon in
  every blow of its chain, and put away).
- **What the weapon models cost** (`tests/weapon_load_check`): a weapon's meshes take at most 2.5 ms of a
  frame (`KitFromData.ARMS_BUDGET`; a big mesh is spread over several frames), yours first. Someone
  else's weapon is drawn with about 4,000 triangles at most (the packer makes the heaviest ones a lighter
  second mesh: `wk_pack.FAR_TRIS`) and only within 95 studs (`KitDresser.ARM_RADIUS`); past that its plain
  blocks show. At most 180,000 triangles are kept (`ARMS_TRIS`, a phone 60,000): what no one has worn for
  longest is let go. The real memory and frame time have to be read in Studio.
- **A picture of any weapon** for a menu: `client/WeaponIcon.new(parent, gearId, { size = ... })` gives an
  ImageLabel, painted once on the client from the weapon's own model and kept (`WeaponIcon.set` puts
  another weapon's in a reused row). Needs the same setting as the meshes (Allow Mesh / Image APIs);
  without it the label stays clear and has the attribute Missing. `tests/weapon_icon_check -- all` paints
  every one. The best S weapons' own grips are in `tools/blender/wk_grips.py`.
- **Holsters**: `WeaponGrips.CARRY` says where and which way (hipL, hipR, hips, beltR, lowBack, backUp, back,
  backPole, backX, backFlat); `Hunter/Holsters` brings the weapon in until it touches what is worn there
  (any build, a coat, a pack, a cape) each time it's put away. `tests/holster_check`.
- **Weapons in the hand**: the grip at the arm's end is in `WeaponModels.attach` (a weapon swapped
  mid-walk sits right too). A pole, staff, axe or mace whose hold is pitched gets a **wrist**: an
  unseen part on a Motor6D ("Right Wrist"/"Left Wrist", C0 = the arm's end) that `PlayerAnim` aims
  per stance and per swing style (`PlayerAnim.AIM`): spears stay level through a thrust, maces go
  up and smash down, staffs point at the foe for a spell and up for a heal. A healing weapon's
  blow heals the Hunters near (server/HunterLive M1). Offline sheet: `tools/avatar/weapon_poses`.
- **Weapon grips by family** (`Hunter/WeaponGrips`, the one table for all 90 families): the hand,
  one or two hands (the off hand's place on the haft), whether the wrist aims it, the stance, the
  M1 chain (slash, cleave, chop, smash, thrust, lance, polearm, stab, punch, cast, crossbow,
  heal...), the M1's reach / arc / width (`inReach`: spears and lances a long narrow line, maces
  short and wide) and the carry slot (see Holsters, above).
  `WeaponModels.attach` measures each mesh (its long axis, flat side, edge) for the wrist;
  `WeaponModels.sheathe` moves it to a "Right/Left Carry" joint that rests it on the back or hip.
  `PlayerAnim` aims each wrist by direction, pulls a two-handed weapon's off hand onto the haft
  (`reachLeft`) and keeps the off hand on guard. The server's M1 uses the same reach, shoots for
  ranged families and heals near you on every M1 of a healing weapon (`healShare`). Gear can
  change in a Gate between blows (not mid-swing: "Finish your swing first."); 3 saved sets
  (`Sim:saveLoadout/useLoadout`, the Gear page's Loadouts). The dock's INVENTORY, B and the
  life's "Inventory & equipment" all open the one Gear page. `tests/weapon_grip_check.luau`.
- **Anime sprint** (`PlayerAnim` SPRINT: deep lean, the run's swing amplified) and **white wind
  strokes** (`client/RunFx`: crescents round the legs at the sprint's start and on a dash, a streak
  off each footfall; tapered FaceCamera Beams, an FxSprites swirl when the textures are built;
  capped, lighter on phones). `tests/sprint_check`.
- **The intro** (`client/OpeningCutscene`): remade, see "Loading screen, title and intro" below.
- **Cutscenes** (`client/Cinematics`): one taken while the camera was still the menus'
  (Scriptable) gave it back Scriptable and froze the walking player; now a walking player always
  gets Roblox's camera. Each kind adds a health line when it first plays (`Health.seen`). A card
  clash that breaks closes (`UI/ClashView`).
- **Light**: the built place had Voxel lighting, no shadows and a grey ambient. The project now
  sets ShadowMap, shadows, the environment's light and a darker ambient (`tools/newgame` writes
  it); the plugin's Install moves an old place to ShadowMap; the client turns shadows on; the
  health block names the Technology. Bloom is subtler (`LightGuard`: 0.3 shared, threshold 1.4),
  Neon toned further, the menu city lights big parts plain at night, the Gate light is dimmer.
- **Old games**: a BitLeveling build leaves out the City pack's skyline and Undermere's crater
  (`globIgnorePaths`, written by `tools/newgame` from the game's `backdrop`).
- **Outfits** (parts fallback): pauldrons a size smaller and flatter; a green first-aid cross on
  the medic pack. `tools/avatar/class_sheet` draws every class's set at chosen ranks.
- Only Studio can confirm: the uploads and the "kit:" line; the wrist Motor6D on a live character;
  the sprint over Roblox's run; the wind strokes' look; Space skipping the intro; the camera after
  each cutscene; that the round Head mesh in a ViewportFrame sits under the face pieces.

### The combat and progression batch (moves, awakening, the long game, Rank Day, teammates, bosses)

The user's eight requests, in order. What changed, and what only Studio can confirm:

1. **Many more moves** (`Hunter/Abilities_Ranks`): three new moves for every class at every rank
   E to S, one an ULTIMATE (108; 820 in all), opened by the rank alone. Ultimates are drawn in four
   acts (gather, go off, land with a screen quake and aftershock, linger; `FxRecipes` up to 16
   layers) and each class's has its own voice (`AbilitySfx.ULT_VOICE`). Mage/healer fixes: an
   aimed spell with nothing under the aim (or no aim, on a phone) lands on the nearest foe ahead;
   heals, domes, auras and heal-over-time reach the party's NPC Hunters; healer moves also burn
   monsters, and revive moves lift downed Hunters (`Dungeon.reviveBy`). Studio: the quake's feel
   and the ultimate stingers' pitches.
2. **Awakened moves** (mastery V): a new mode, x1.6 power, half again as big, more blows/arrows/
   jumps, longer stuns; drawn in its own palette (`Abilities.AWAKENED`: fire blue-white, frost
   violet...) with extra layers; the bar and the awakening moment show the new colour. Studio: the
   palettes in real lighting and bloom.
3. **Skill tree and titles**: a fifth page, ASCEND (your level ceiling and why, the moves your
   next rank opens, the ascendant stars with RAISE), a ceiling chip in the header, mastery marks
   I-V then VI-X; 117 titles in groups. States `progress-ascend`, `progress-ascend-early`.
4. **Rank Day** (`Events/RankDay`, `Engine/HunterWorld.awakening`, `client/UI/RankDay`): every
   child is measured at 12 (or the year the Association opens), everyone gets a rank (E 50% ..
   S 0.5%, odds on the card), with the orb's cutscene; an S-rank is "Korea's 11th S-rank Hunter"
   (no Korean S before Gate Year 10) with the news, the school and the wall at nineteen; an A-rank
   the local paper. **The licence comes with the rank**, in the same card, at one press: no exam, no
   fee (the owner, 24 Dec). Whoever says Not now, or has an older save, gets GET MY LICENCE: the
   life screen's city button, NEXT GOAL, DO and the Association's screen (`HunterWorld.canLicence`,
   `getLicence`, server `getLicence`, `tests/licence_check`). Nobody is born more than 11 years before
   the Gates, so the orb is there at twelve. The emergency line and the island's raids still wait
   for 16. The random second awakening is off ("double rankings"): a
   rank rises only by an EARNED re-assessment, and turning it down keeps the rank. S-ranks break the
   stat limit (999, `forms.hunter_s.limitBreak`). States `rankday-*`. Studio: the cutscene's timing
   and sounds, and that the card follows it.
5. **The Leveler**: about 1 life in 250; its own cutscene, card, lore, collection slot (Rare
   Lives), Hunter Record and title; re-tested as it grows, climbing to S; no level ceiling.
6. **Level cap 1,000** with rank ceilings (see Long game above); the first hundred levels cost what
   they did, so old records keep their level and charts.
7. **NPC teammates** (`server/HunterLive/Allies`): each fights as its class, sized by rank: real
   damage through `hurt()` (shields, the boss intro, credit to the host), Tanker taunts and braces,
   Healer heals the worst off and the party, ranged classes keep their distance, everyone steps
   out of a boss's marked ground (which now hits them too) and helps the downed up; a party member
   is knocked down, not killed; a Hunter down with the party standing is helped up instead of the
   raid ending. Turn fights: Tankers draw and halve single blows, Healers mend the party and revive
   once, every class hits harder. Studio: NPC pathing in real rooms (MoveTo with no pathfinding),
   PlatformStand as the knocked-down pose, and the moves drawn at an NPC's position.
8. **Bosses**: more phases (E 3 .. S 6), x12 Health, ADDS and a SIGNATURE blow at every phase,
   an ENRAGE (time or near death); ENCHANTED bosses (rarer hoard), RAID bosses (too strong alone);
   the Double Dungeon harder with a warden on each floor; new bosses: Vhorask the Stormwing (A),
   the Last Furnace and Graveth (S), and world bosses Stormcrown, Winterjarl, Deepcoil, Old Marrow.
   Studio: fight length and difficulty at each rank (they're much harder by request), the
   enchanted Highlight, and whether a raid boss is fair with 1-2 players and the NPC party.

Tests: `rankday_check` (new); `abilities_check`, `progression_check`, `vfx_layers_check`,
`ability_sfx_check`, `fight_turns_check`, `hunterworld_check`, `builds_check` extended.

### The world and story batch (world events, arcs, disasters, guild wars, stories, dying)

The user's six requests, in order. The director is `Games/BitLeveling/WorldStory.luau`
(`pack.worldStory`: it deals each life's arcs, posts their news, mourns family deaths, and asks
a licensed Hunter abroad and on raids); its cards are `Events/WS_*.luau` (all original: canon
stays on the news only). Tests: `tests/world_story_check` (sections 1-6).

1. **More events, server-wide**: `WorldServer.luau` adds 8 server-wide world events (a Gate
   surge, mana rain, a red night, a colossus, a great Dungeon Break, a festival, a blackout, an
   open day) to `server/WorldEvents`; those with `live` also start a city event in the walked
   city (`HunterLive/Events`, title from the world event). Six chronicle acts tell other players
   about one player's deeds; 9 world-year cards. Studio: the live events' titles in the city.
2. **Arcs**: **Saltwind Island** (an island overrun by a swarm, cut off; land, then the hive's
   heart; walked Gates `ws_isle_beach`, `ws_isle_hive`; a Glass Crown relic) and **the Old
   Crowns** (ancient rulers from beyond the Gates; omen, herald, war; walked Gates
   `ws_crown_*`; a Crown Shard relic). About half of lives are dealt each, years apart, stage by
   stage over years, a card for every rank (and civilian ones), rare loot (three stars, Shiny
   odds up), news, epilogue lines. Bosses in `Bosses_World.luau` (their scenes `BossScenes.WORLD_PLACE`, their
   looks `BossLooks.WORLD_STORY`); Gates in `WorldStoryDungeons.luau`. Studio: the walked arc Gates and their bosses.
3. **Catastrophes and abroad** (`Events/WS_Disasters.luau`): a Dungeon Break that wrecks a
   district (walked), a quake, a storm, a flood, a fire, the rebuild and the inquiry; five calls
   from abroad (a burning mountain, a flooded city, a frozen pass, a sinking city, a silent city):
   fly out, a foreign raid (walked), rescue, send money or stay home; a medal, house renown.
4. **Guild wars and killers** (`Events/WS_GuildWar.luau`): a war with an original rival guild
   over two years (a duel with their ace, a race for a Gate, report them or not: only the
   ending that fits comes); three original Hunters who kill Hunters (the Grey Wind, the Smiling
   One, the Glass Needle), fought as turn duels against someone stronger (1.2x-1.3x); losing
   leaves you at their mercy, and that card can end even an S-rank's life.
5. **Stories** (`Events/WS_Life.luau`, `WS_Family.luau`, `WS_Invites.luau`): 19 life stories
   (school, love, rivals, mentors, work, scandals, a two-year case, politics), 10 family stories
   and mourning by name (a Hunter leaves their weapon), family bonds that move Willpower and
   Charisma, and invitations: a friend, family, mentor, rival, guildmate or stranger asks you on
   a raid; GO IN brings them along (`choice.with` -> `pack.allyOf` -> `Party.allies`: in the
   card raid and as an NPC Hunter in the walked Gate). Engine hooks: `Validate` (with),
   `Sim.choose`, `Battle.begin`, `Party.allies`, `HunterWorld.afterChoice`. Studio: the
   inviter walking into the Gate beside you.
6. **Dying in the city**: a fall in a fight already ended the life, but the cause never reached
   the screen (fixed: `fell` read the life with `lifeOf`, which hands out living ones only).
   Now YOU DIED (`client/UI/FellScreen`): who, how, THIS LIFE IS OVER, what is LEFT BEHIND and
   what CARRIES ON, 7 seconds; the death record (`HunterWorld.fellInFight`) says what happened
   out there instead of the last card's fight. A fall with no blow (a reset, the void) is
   KNOCKED OUT: the life goes on, with a clinic bill of 5% of the money
   (`HunterWorld.knockedOut`). States `fell-died`, `fell-knockout`. Studio: the screen over
   the real city, and that a reset shows KNOCKED OUT and the bill.

### After the play-test "broken gameplay systems" (Gates, forging, shop, homes, travel, loot)

- **Getting into Gates**: walking hides the life screen, so a waiting card made every Gate say
  "answer it first". The card now steps aside into the queue and comes back after the raid
  (`Games/BitLeveling/Guilds.setAside/putBack`). The city's stations (Forge, Auction stand, HQ
  board, a Gate alert) opened on a hidden layer; `HunterLive.KEEP_ON` keeps their layers on.
- **Gate rooms and runs**: `DungeonBuilder.planOutline/buildOutline` cut halls into octagons,
  apses, caves and vaults (all terrain, kept clear of the way through). Every walked raid draws
  a **twist** by its seed, with a salt per run (`Dungeon.TWISTS`: swarming, rich veins,
  hardened, fierce, hoard, champions), said on the way in and shown on the HUD. A collapsing
  roof drops real stones (`dropRock`: a growing shadow, the fall, damage, rubble that is
  cleared). The HUD's GEAR and the BAG open the life's own Gear page inside a Gate too.
- **Forge, auctions, guilds, quick sell**: the Forge refused every step while a card waited
  (`HunterForge.step`), so it never worked in the city. The Auction House has **SELL NOW** (half
  the worth, paid at once). DO, then Hunter has **Found a guild**, and the investor's guild is
  yours (`guilds_check` 6b).
- **Bag** (`Engine/Bag`): the stash holds 40, and bigger bags take it to 100; a home adds room.
  The Gear page shows the room and sells the next bag (`shop_check`).
- **Shop** (`UI/Arsenal.shop`): tabs follow the pack's own slots (weapons, armour, charms,
  rides, homes, sets), with class and grade filters. The workshop always sells E..C; every
  other weapon (three stars, Shiny, A and S) comes round on a **shelf** a year at a time
  (`Forge.onShelf`). Armour and charms run up to billions, plus rides and six homes.
- **Money** (`Engine/Money.say`, `UI/Format.money`): one formatter everywhere: "1.25 billion
  won" past a thousand million. `shop_check` scans src so no `"%d million won"` comes back.
- **Homes in the city** (`server/HunterLive/Homes`): a front door on the South Bank (J: go
  home). Each tier builds a bigger inside of its own, under the city (Y -900, a slot a
  player): more rooms, a loft, a pillared hall, a training hall. Inside are a forge bench, a gear
  rack, a bed (rest to full Health) and the front door, which puts you on the pavement in front
  of the house, facing the road. `tests/homes_check`.
- **Getting round** (`server/HunterLive/Travel`): the dock's **TAXI** lists the stops (home
  first once you own one) and puts you on a sidewalk point there. It is free, but never in a
  Gate, a duel or a fight, and has a few seconds' wait. A **ride** makes you faster in the city
  (Gear `citySpeed`, 1.15x to 1.85x; never in a Gate). The dock scrolls on short screens.
  **MAIN MENU** is on the dock, at the top of the Menu sheet and at the end of MORE
  (`actions.toMainMenu`). `tests/travel_check` (on the real city).
- **Loot** (`HW.chestResult`, `HW.lootLabel`): crystals show their grade (size, colour, the
  prompt) and the toast says the pay and the Forge's share. Weapon caches say their grade, and
  their toast names the weapon. The boss's hoard always holds a weapon; a hall's chest holds
  one a quarter of the time. The mod menu (Player tab) gives a weapon by grade (the life's
  class; Shiny too) and opens a good chest. In Studio, the dock's TEST WEAPON and TEST CHEST do
  the same in the city. `tests/loot_check`.
- Only Studio can confirm:
  - The home door's spot on the South Bank street, and that the inside is lit and reads well.
  - The taxi's arrival (streaming in) at each stop.
  - The ride speed against the sprint.
  - The scrolling dock on a phone.
  - The falling stones' shadow and rubble.
  - The TEST CHEST's spot on uneven ground.

---

## 8. Continuing with Claude Code

Open a session on `smaxhy/roblah`, branch `claude/ecstatic-davinci-cwtaud`, and start with:

> Read docs/HANDOFF.md, then docs/BITLEVELING.md. Continue BitLeveling from sections 6 and 7 of
> the handoff. Keep the canon and Roblox-safety rules, set up the tools in section 3 for the area
> you work on, run the checks in section 2 before every commit, and update docs/HANDOFF.md as
> things finish.

Things that bit before, worth telling a new session:

- `lune run tests/project_check` must pass: a shared module left off a `games/*.project.json`
  makes the built place hang on start.
- Mixed tables (a list and keys together) lose data over a RemoteEvent; pack them with
  `src/shared/Wire.luau`.
- Lune hands out a new userdata on every access; the test harness keys instances by an attribute
  (`tests/harness.luau`, `keyOf`). Don't compare instances by identity in tests.
- Luau functions have a 200-local limit; long checks wrap blocks in `(function() ... end)()`.
- Never use `git stash` in this repo's workflow; commit work in progress instead.

---

## 9. Sound, the new monster families and the world bosses' bodies

What this batch added, and where to look.

- **Sound** (`docs/SFX.md` has it all). `client/WorldSfx` mixes on four capped buses (Combat,
  Foley, Ambience, Boss) and softens a sound repeated within 0.3 s. Every weapon family has its
  own voice; abilities sound by element and shape (`client/AbilitySfx`), ultimates land with
  their element's sound. `client/AmbientSfx` plays footsteps by surface for you and the 4
  nearest characters, city beds by district, time of day and weather, and dungeon beds by theme
  (crossfaded, at most 4, with quiet one-shots drifting in). Alerts have their own layered cues
  (`client/UiSounds`). Bosses have voices, wind-ups and strikes per move, phase, rise, death and
  sink (`WorldSfx.boss`). Every id is a Roblox or ProSoundEffects library upload
  (`python3 tools/sfx/verify_ids.py` re-checks them against the Creator Store).
  Tests: `tests/sfx_check` (section 8), `tests/ability_sfx_check`.
- **Cutscenes sound like a film** (1 January; the user: "as if it was a movie", then "still sound very basic and boring with
  basic pling sounds"). `client/FilmBank` holds the recordings (brass, booms, falling rock, choirs, bells), `client/MovieSfx`
  says which scene gets which, `Films/Score` is the five films' own. No chime, sparkle, beep or synth is heard in a scene or a
  mode: `FilmBank`'s last table says what is heard instead, and `tests/movie_sfx_check` part 5 holds every sound in the bank to
  it. New sounds for a scene: take `film.*`. The preview videos play other real recordings (`docs/films/PREVIEW_SOUNDS.md`).
- **17 new monster families, 124 kinds** (`Hunter/MonsterKin` holds their rows, looks, foes,
  homes and trophies; `Hunter/MonsterKinBodies` builds their bodies): gloomhorns, cinderfolk,
  hermits, glassborn, rollbacks, marionettes, anglers, skyrays, masques, rimemoths, orreries,
  gourdlings, driftjellies, totems, woolhorns, foldwings, glimmersnails. All original. Every
  family spans E to S, lives in its dungeon themes (`DungeonTypes`), fights on the clash screen
  (`Foes`: `foe_<family>`), has lore (`Lore`: `lore_beast_<family>`) and banes (`Enchants`). New
  moving pieces (`Whirl`, `Tumble`, `Sway`, `Pulse`, `Look`, `Lure`, `Curl` joints) are animated
  in `client/MonsterAnim`. A kill of one drops its crystal and a **trophy** (a horn, a coal, a
  shell...) that sells for more (`Monsters.trophyOf`, server `HunterLive` `dropCrystal`/`pickUp`).
  Tests: `tests/monsters_check`, `tests/unique_models_check`, `tests/kit_coverage_check`.
  Contact sheets: `lune run tools/vfx/monster_sheet.luau --only=<ids> --pose`.
- **The world bosses' own bodies** (`Hunter/Colossi`): all ten (Rimeheart, Bastion, Old Cairn,
  Cinderjaw, Ashmaw, Hollowcoil, Stormcrown, Winterjarl, Deepcoil, Old Marrow) are built as their
  own models: giants, golems, a drake, wyverns, a wyrm and a serpent, each with its own pieces,
  glow and dust. `Monsters.build(kind, id)` builds one; `server/HunterLive/WorldBoss` raises it
  (the old `BossLooks` "wb_" look is kept only for a boss with no body) and sets what the client
  reads: `Rising`, `Charging` with `MoveLen`, `Phase`, `Dying`, `Sinking`.
  `client/ColossusAnim` (handed every model marked `Colossus` by `MonsterAnim`) moves them: idle,
  walk, a wind-up for each move that lasts as long as its ground marks and a blow that lands
  with them, roar, phase (stagger, then rear up, the glow flares), rise, flinch, fall and fade,
  sink, with sound in each boss's own voice. Test: `tests/colossi_check`. Sheets:
  `lune run tools/vfx/monster_sheet.luau --colossi=<pose>` (idle, walk, windup:<move>,
  strike:<move>, roar, phase, rise, death, sink).
- Only Studio can confirm:
  - The mix: bus volumes, the beds' levels against music, footsteps on each surface.
  - The kit's meshes on the new families' parts (the boxes they replace are sized for them).
  - The world bosses at full size in the street: their walk with the Humanoid, the fall's
    pivot, the fade (`LocalTransparencyModifier`), the dust, and that nothing clips a building
    badly (Ashmaw is about 90 studs nose to tail).
  - The trophy on a dropped crystal and its prompt text.

---

## 10. The looks and cinematics batch (fight cinema, outfit lines, loading and title)

### Fight cinema (`client/UI/FightCine.luau`)

The play-test said the fight cutscenes looked like the old game: they were acted on UI/Stage's
street sets. The fights you don't walk are now filmed in a chamber of the Gate's own kind
(`FightCine.buildRoom`: rock, ice, fire, ruin..., the rank's rune ring, the Gate you came through
glowing behind you), with the real characters (UI/RigView: your look, rank gear and weapon, your
party as the party screen shows them) and the live city's monsters (Hunter/Monsters, a boss in
its BossLooks look, sized as BossScenes has it).

- `FightCine.bossIntro` (a Gate boss walks in or drops from above, roars, its name card low on
  the left), `clash` (you and the foe rush in and meet), `outcome` (your finishing blow, or you
  on one knee), `finisher` (the party's blows, your strike, GATE CLEARED; FightView:filmClear).
- App tries FightCine first and falls back to the old Stage scene when it returns false.
  UI/Arena's fights in a Gate use the same chambers (set id `gate:<theme>:<rank>:<red>`).
- A film is a plan of shots and timed cues; every frame and every cue runs in its own pcall,
  slow motion stretches the film's clock, and UI/World3D always puts the camera, the light and
  the HUD back. SKIP (or Space, Enter, a pad's B or Start) ends one at once.
- Neon only on thin or small pieces; big effect shapes are ForceField and Glass.
- Checks: `tests/fight_cine_check`; UI states `cine-*` (`lune run tools/ui/screens -- --states
  cine- --png --out DIR`).

### Outfit lines (`Hunter/Looks`, `Hunter/R6Rig`)

Each class now has three gear lines, E to S: 108 rank sets (`Looks.GEAR_LINES`; line 1 is the
old set). Fighter: Knight, Duelist, Raider. Mage: Arcanist, Spellblade, Sage. Assassin: Shadow,
Phantom, Agent. Tanker: Bulwark, Riot Guard, General. Ranger: Pathfinder, Beast Hunter,
Sharpshooter. Healer: Cleric, Medic, Monk.

- New layered pieces in R6Rig's tier armour (recipe keys): `chest` lamellar and carrier,
  `sash`, `armband`, `elbows`, `holster`, `tabard` ("front" | "both"), `belt` "obi",
  `tassets` "cloth" and "lamellar". Steel, gunmetal and jade join the palette (silver plate
  read as white).
- `Looks.gearSet(class, rank, style?)`, `Looks.gearSets(class, rank)`, `Looks.classPreset(class,
  rank, style?)`; tier presets of lines 2 and 3 are `tier_<class>_<rank>_<style>`.
- The wardrobe's sets page shows each line under its name. Reaching a rank unlocks every line's
  set for it (one alert: "X and 2 more sets are yours"). NPC Hunters and named people wear any
  line, picked from what they already rolled (the random sequence is unchanged).
- Budgets: a rank set may use 68 parts (other looks 62); each stays under the kit's triangle
  budget (`player_look_check`). `tools/avatar/class_sheet.luau` takes styles and classes:
  `lune run tools/avatar/class_sheet -- 1,4,6 out.json 1,2,3 fighter 16` (ranks as numbers).
- Kit line-ups per class and line: `KIT_SCENES=dir lune run tests/kit_runtime_check`, then
  `node tools/gui_render/kit_scenes.js dir --only hunters_tanker_3`.

### Loading screen, title and intro

One piece, in the look of the life screens (Theme and Kit): the loading screen, the opening, the
title and the way into the creator. `BITLEVELING.md` ("The opening") says what each is.

- `client/UI/Logo`: the game's name, drawn from text and one slit of light (the I is a Gate). The
  loading screen, the opening's last shot, the title and the Gate entry all use it or its slit.
- `client/UI/LoadingScreen` shows first: a Gate turning on a night street, the logo, a bar with
  what's loading, a tip; START NOW after 5 s. It starts the opening's track, which the opening and
  the title carry on.
- The opening film: `client/OpeningCutscene` gets it ready and plays it (black, words, SKIP, sound, the
  name), `client/OpeningFilm` is what happens (each shot a table in `SHOTS`: who is there, their keys on
  the shot's own seconds, cues, the lens on its rail; the fight in `OpeningFight`, the promise and the
  morning in `OpeningMorning`), `client/OpeningSet` is the bridge (built 9,000 studs out, night and
  dawn, half the parts on a small device), `client/FilmActing` moves everybody on top of
  `client/Actors` and `client/StageFx`. To change a shot: edit it, then
  `lune run tools/front/opening -- <dir> full pc <shot>@<seconds>...` and
  `tools/front/film.py <dir> <out.png>` draw a strip of it in seconds; `tests/opening_scene_check`
  measures it. It hands straight over to the title: no curtain.
- `client/UI/TitleMenu` over `client/TitleStage` (your character and family in the skyline city).
- `client/Cinematics`: every walked scene; the table is in `BITLEVELING.md`.
- `client/UI/Cutscene`: the life's own turning points; a tap puts every line up, the next ends it.
- Checks: `tests/cutscene_check`, `opening_scene_check`, `title_check`, `cinematics_check`. Pictures with the game's own
  meshes: `lune run tools/front/opening -- <dir>`, `tools/front/title`, `tools/front/cine`, then
  `tools/blender/front_shots.py <out> <frames...>`.

Only Studio can confirm:
- The opening's light in Roblox's own renderer (the low sun and its shafts, the rain, the glow of the
  Gate), and its music: the choir (`openingChoir`) as the six let go, the top (`openingRise`) on you.
- How long the loading screen stays on a real device (the kit's tier 2), and that START NOW
  and the hand-over to the opening are smooth (no frame of the empty place between them).
- The early music: one track from the loading screen through the opening, with no restart.
- The hand-over from the opening to the title: the logo glides, with no black between.
- The fight films in Studio: the camera always comes back, SKIP works, and the monsters' joints
  move (offline they are placed by hand).
- The new outfit lines on real characters, with the kit and without: capes, tabards, sashes and
  obi tails swinging with cloth physics, and limbs clear of the new pieces.

## 11. NPC Hunters, smarter bosses, guild wars, playing together

The owner: "improve NPCs overall, their skills, full on guild wars but properly implemented and
if you're having a solo run the game revolves more around you and with friends as well",
"keep working on NPCs' smartness and dungeon bosses". Tests: `npc_ai_check`, `guild_war_check`,
`coop_check` (each about 10 s).

**A turn fight always opens its screen** (`client/App.luau` openBattle): only a fight that says
it's walked (`view.physical`) skips the turn screen. A Gate whose fight was replaced (the mod
menu, a card, a duel) closes itself (`Dungeon.stale` / `abandon`).

**NPC Hunters, both sides** (`shared/Hunter/NpcHunter.luau`, `server/HunterLive/NpcHunters.luau`):
one profile for every NPC Hunter: class, a subclass from C up, an upgrade rolled by rank, a role
(tank, healer, mage, rogue, ranger, fighter, summoner), its **real moveset** from
`Hunter/NpcMoveset.pick`, numbers by rank (`NpcHunter.FOE`: an S-rank's plain blow is 160+, its
Health asks a player of its rank for about 12 s; a guild master or a Hunter-killer 3.4x), and
its moves turned into MonsterAI specials of their own shape (a beam a line, a nova a ring, a
meteor marked ground, a leap, a heal, a call), all marked on the ground first.
- Hostile ones are monster records with a Hunter's rig: `NpcHunters.spawn(spec, at, { only,
  hurtBy, onDeath, boss })`. `only` keeps them on who they were sent against (nobody else in
  the street is targeted, hit, or can hit them). A monster's `onLethal` (asked first in
  `strikePlayer`) lets one leave a player standing instead of ending the life.
- Friendly ones are Allies (`HunterLive/Allies.luau`, built on, not rewritten): real moves with
  subclass moves, move strength drives skill damage, a mage's beam burns a line, a Beastcaller's
  familiar bites, the ultimate waits for the right moment (`NpcHunter.ultNow`), they step out of
  the street's marked ground (`MonsterAI.zones`, the world boss's too), and a boss remembers
  what they deal. Dungeon Break relief comes at the break's rank (a tank and a healer first);
  a world boss gets an Association squad of 3 at its rank that holds it (their blows count 35%
  on it: the Hunters bring it down).

**Bosses that read the fight** (`server/HunterLive/BossMind.luau`, asked by Dungeon's
bossPattern): who to go after (phase 1 the one who hurts it most; phase 2 its family's focus:
a swarm the healer, a caster or flier the one hanging back, a beast the weak and the lone;
phase 3 the one nearly down; a taunt holds it; it keeps a target 4 s), which move fits (far:
charge, chasing slams, stones; close: sweep, spin; bunched: ring, nova, slam), combos from
phase 2 (three at A and S in phase 3), its answer to an ultimate cast at it (a brute braces,
then is open; a beast leaps clear and charges the caster; a caster turns on the caster; once
every 12 s), a COVER blow in rooms with pillars ("Get behind a pillar!") and a charge into a
pillar that stuns it, and a warning 15 s before the timed enrage. Damage and timing stay the
Dungeon's own; the existing fight tests clear the same bosses.

**A hall's monsters are a pack** (`server/HunterLive/PackMind.luau`, its head says all of it; asked by `MonsterAI`
and `Npcs.stepMonsters` through `MonsterAI.ask`, each time in a pcall: a fault switches it off for that hall
(`formation.plain`) and they fight as before). Bosses, mid-bosses, islands, class trials and practice keep their
own rules.
- Before: asleep, in a heap, sitting, eating, quarrelling, on guard or walking a round. Whoever notices you starts,
  shouts, and the rest wake one after the other. The first blow on one that sleeps or eats counts double
  (`Pack.open`, told once in a life by `D.PACK.caught`), also when it stirs just as the blow lands (`ASLEEP.late`).
- In the fight: three or four strike at once by rank (`Pack.ON`), one landing per half second on one Hunter
  (`Pack.slot`: anything new takes a slot, it never adds a blow), the others wait their turn on two sides of you
  and come when one of them is hit. A family's habit when it waits: `HABIT`.
- The leader: in a pack of four and more, one wears a crown, is a head taller and gives the signs. Its fall is a beat of
  quiet and a sound: some shake, some run, all of them take more and fewer come at once. Put down while most of its pack
  still stands, it leaves its crystal for certain, a good one (`Pack.fellFirst`). First is the clever thing to do.
- **Ten ways to fight, by family** (`server/HunterLive/PackWays.luau`): boars run the whole line and stick in the
  wall, wolves bite and are out again, goblins who wait throw stones, a shield stands before its archers (half from
  the front, a heavy blow knocks it aside, and it goes up when you draw one back), burrowers come up dizzy, dark elves
  step through a ring, rats and wasps come down all together and lie in a heap when you step out, the dead play dead
  once (their eyes glow; two a hall at most), half a hall down and in under half of the halls one blows a horn for two
  more (a hit stops it), ogres pant after a blow that missed. Everything is seen before it lands, everything has a weak moment (`openUntil`: 1.3 times, stars about
  its head). A fault in a way only switches the ways off (`formation.wayless`).
- **Five that several do together** (`server/HunterLive/PackWays2.luau`): all who shoot draw at once, a row of rings
  across you, and then all of them reload (struck while it draws, one's ring is empty); two carry a line at your ankles
  over you (jump it, or strike one and it snaps); orcs, centaurs and mantises stand shoulder to shoulder and charge, a lane each;
  drakes, basilisks and naga breathe from one side to the other (go round behind them); slimes and plants come hop, hop,
  HOP. Each is the pack's ONE blow: while it goes on (`formation.bigTill`) nobody else of them strikes, it is seen
  0.8 s before it lands or longer, and the first time it catches you or you get out of it you are told what to do.
- Struck from behind, one starts and looks round. Thrown ones knock over the next (`Thrown`). One that is at your back
  comes round to your side before it strikes (`Pack.show`, 1.2 s at most).
- **In the street too**: those who come out of a break together are one pack (`Npcs.spawnPack`, each wave of
  `Events`, the Red Gate's leaks: `Npcs.streetPack(the one before)`, `MonsterAI.street`): awake at once, turns
  (shared with the wave before), a leader, their ways, a house instead of the hall's wall. No sleep, no horn, eyes no
  better than before, and whoever is nearest is still their target (`formation.street`). They come at a run and straight
  at you (no places all round you as in a hall: that made breaks longer), and where one of a hall would run away one of the street stands and shakes. What a monster or a boss
  calls up joins its pack and its hall (`Npcs.spawnSummon`), and a world boss's helpers are guards: turns, no leader.
- Your party knows a pack (`AllyMind.pack`, `NpcTalk`): those who shoot or are quick take the one that hangs back,
  the leader and whoever plays dead are left to you, one of them points at the leader. A Tanker calls the biggest one
  from 36 studs away and the next biggest with it (not one that is at you); a Beastcaller's pack goes before its other
  moves (`AllyMoves`' `fits`).
- The client draws it over any body: `client/PackMoves.luau` (attributes `PackAct`, `PackAt`, `PackLead`, `Guarding`)
  and `MonsterAnim`'s DRAW.pack*.
- Measured (`lune run tests/pack_lab halls [ranks] [team] [Gates]`, with and without it): halls take 0 to 18 % less time
  than without it at every rank, and the Health they cost is 28 % less to 5 % more. Whoever changes a number here runs that again: at most 5 % longer,
  no harder, nobody idle for more than three seconds. Tests: `tests/pack_check` (every rank, faults, the leader, the
  sleepers), `tests/pack_ways_check [1|2|3|4|5]` (each way staged; the party; the street and what is called up; the five
  together). Pictures: `lune run tools/vfx/flash_sheet.luau packs`, poses `tools/front/pack acts kind:act,…`. Also
  `tests/npc_sense_check gate`.

**Guild wars** (`Games/BitLeveling/GuildWars.luau` rules, `server/HunterLive/GuildWars.luau` live,
`client/UI/GuildWar.luau` screen and HUD, opened from Home / Guild / Guild war): a player
guild's leader declares on a Guild Quarter NPC guild (the battle is at its tower forecourt) or
on another player guild (its leader must accept within 60 s). Three points (glowing rings: stand
on one to take it, a held point scores every second); the NPC guild holds all three at the start
and sends waves of its Hunters (real moves, fighting only the guild at war), then its **guild
master** as a boss once the war turns. A guild of one gets three NPC allies. Two player guilds
never hurt each other (a race for the points). Nobody dies in a war: a Hunter who would fall is
carried off the field (the rival scores). Ends: the master down, 300 points, 5 minutes, or peace
(truce, tribute, surrender). After: every member's life gets its season score, money, standing
(guild favour), territory and **Gate rights** (that district's licensed Gates open to you this
season: `Guilds.access` "War rights"), a recruit or a loss, and the city's news. One war at a
time; 10 minutes before the same rival again. The owner's player guilds (`Residences.luau`) gained
three read-only helpers only.

**Hunter-killers fought for real** (`server/HunterLive/Killers.luau`): the Grey Wind, the Smiling
One and the Glass Needle (`spar.live` in `Events/WS_GuildWar.luau`) appear in front of you while
you walk the city, a rank above you, 1.8x Health, after you alone. It falls: the card's win.
You'd fall: you're left on 1 Health and the card's lose and its mercy card follow
(`Sim:sparSettle`). Running off is a loss. In a Gate or a duel it stays the screen in turns.

**Playing together and alone** (`server/Together.luau`, `client/UI/Together.luau`, menu: "Trade &
party finder"): trading with a confirm screen (any change clears both confirms; a confirm holds
for one version; the swap is checked again and made all at once, or not at all; weapons keep
their levels; no trading in a fight, a Gate, a duel or a card; asks rate-limited); a party finder
(post what you want to do, ask to join, the answer sends the crew's own invite; friends in the
server with "go to them"); the **solo spotlight**: alone, a rival forms around you (original
name, the class that troubles yours) and challenges you now and then (fought in the street, after
you alone, losing never ends the life), the city's breaks are told to you by name. Nobody is sent
into a Gate with you: your own party comes, and Hunters of your own guild. A crew walking together is told
so. Group Gates were already one server state with everyone's own drops (`Dungeon.claimDrop`).

**Two friends, one evening** (for the owner: [`FRIENDS.md`](FRIENDS.md)). `tests/two_friends_check pc|phone [DIR]`
plays it with the real client, title to three Gates in a row; with DIR it draws each moment and writes down every word
they got. Where each part lives:
- **Finding each other**: `server/HunterLive/WithFriends` (`F.way`, `F.near`, `frGo`, `frJoin`), the title's "Kai is
  here", the section Here now in `client/UI/FriendsPlay`. A card a person waits for has `asks = true` in
  `client/Notices`: it goes before news.
- **A Gate goes on without its leader**: `server/HunterLive/GatePass`. The next one standing leads (`inst.host`), and
  whoever is out is settled at once and once (`inst.settled`). A Gate's end leaves settled ones alone.
  `tests/gate_leader_check`.
- **GO BACK TO**: `server/HunterLive/GateSeats`. The ticket (`life.gateSeat`) is used once: for going back in, or for
  the XP of the halls that were cleared. `Data.lastWith` is the friend they were with last. Both have a cleaning
  function (`GateSeats.clean`, `WithFriends.clean`). `tests/gate_back_check`.
- **Down**: the team rows of a Gate's view carry `at` and `left` for whoever is down (`client/FriendMarks` downs draws
  the red mark); fx `helping` tells the fallen that somebody holds the prompt. Down as the boss falls: up again beside
  the others, by `G.upAtEnd` (not in a class trial).
- **From WITH FRIENDS to the first blow**: beside a friend in the street, `F.offer` sends one card (`gateOffer`, instead
  of "You're with Kai."), and `frGate` is the taxi (`hwTravel` to "gate") with that Gate's card open (`Next.card`), so
  the friend's JOIN line goes out by itself. Measured on the test server: 15 s and 4 presses until the first monsters
  stand there (9 s of it are the Gate's own opening). Before, nothing on the screen said what to do in the street (25 s
  watched), and the way was MAP, its taxi, a few steps and the Gate's prompt.
- **Going again**: `server/HunterLive/NextGate` (`Next.view` is what the results' first button says, `Next.go` a press
  on it or on the light). Nobody is moved without a press of their own; the boss's hoard is opened for whoever hadn't,
  whichever way they leave a won Gate (`Dungeon.takeHoard`).
- **What the other found, and thanks**: fx `mateGot` (one line at the side, `client/UI/Pickups` mate, for named things
  only), `best` in a results row (`G.bestOf`), SAY THANKS (`D.thank`, once a Gate).
- **Three Gates in one evening**: `WithFriends` `F.evening`, asked once per person and won Gate by `ClearHaul.won`; kept
  as `Data.evening` (cleaned in `WithFriends.clean`), its numbers in `shared/Hunter/ClearGrade` `TOGETHER`.

**16 players a server**: `Players.MaxPlayers` can't be set while the game runs. It is set in
`games/BitLeveling.project.json` (`Players.$properties.MaxPlayers = 16`, checked by
`project_check`), and `server/init.luau` onPlayerAdded turns away a 17th ("City full (16)").
In the Studio place, also set Game Settings > Places > Max Players to 16 when publishing.

Only Studio can confirm:
- Hostile NPC Hunters' rigs walking and swinging (MonsterAI moves them with Humanoid:MoveTo; their
  attack lean reads the `Attacking` attribute like a monster's), and their specials' telegraphs.
- A guild war end to end: the three rings at a tower forecourt, waves arriving, the master's
  fight, the HUD bar and the end toast.
- A boss's cover blow in a room with pillars, and the charge into a pillar.
- The Hunter-killer's street fight and the card that follows it.
- Trading between two real players (two clients in Studio's Test > Players 2).

## 12. Only what fits you: the skill filter, subclass trees and the simpler tree screen

The owner: "make a player's skill trees only show what's relevant to him so a mage won't see
sword skills", "sub class skill trees and much more", "make the skill tree area a lot easier to
get used to".

**One rule, `shared/Hunter/SkillFilter.luau`** (plain data and functions; the server and the
client both ask it). A move fits a Hunter when it is their class's (or open to it), their own
subclass's, a weapon art of the weapon family in hand (and that family is their class's), a
physical art made for the weapon in hand (bare hands: every art of the class), a magic school
their class casts (`SkillFilter.SCHOOLS`: Mages ten, Healers four, the Assassin's own venom; a
Fighter, a Tanker and a Ranger none; a school that isn't the class's own stops at its 2nd
spell), and, for a Monarch's or a life technique's move, earned. What doesn't fit isn't listed
at all, not greyed.

- `Abilities.usable` calls `SkillFilter.fits`, so the bar, a cast and the loadout all refuse a
  move that doesn't fit; `Abilities.visible(class, has, family)` is the list.
- The server's `barView` (hwSkillBar) lists only what fits and says `sub` and `family`; slotting
  a stray says why. `Progression.canAllocate` refuses another subclass's star. The Progress view
  carries `sub`, `up` and `family`.
- `Games/BitLeveling/Skills.luau` reads `SkillFilter.SCHOOLS`: a life can only study a school its
  class casts (the class cards' `schools` and `about` say the same).
- Weapon arts follow the weapon in hand, inside a class too (a sword's, then a spear's).

**Subclass trees, 37 stars each (they were 18)**, `Hunter/Subclasses.BRANCHES` and
`Hunter/ProgressionMore`: three branches of five (one attack, one defence, one movement), each
ending in a keystone; then three upgrade tiers (S+, SS+, SSS+), two stars a branch and a crown
keystone where the three meet. Each subclass's tree sits on an upright board of its own past
its class's constellation (`tree.boards[sub]`; `node.board`, `node.branch`, `node.role`,
`node.crown`). Old star ids are kept (`_s<k>b<i>`, `_s<k>r<t><1..4>`); new ones are `c`, `d` and
`r<t><5..7>`. `Ladder.progress` asks for the class's own sky, ONE whole branch (any) and each
crown held, so a trial is no further away than before.

**More moves per subclass** (`Hunter/Abilities_Subclass` "MORE FOR EVERY SUBCLASS",
`Hunter/Abilities_Monarchs` "TWO MORE"): ten more each (one at every rank E to S, two with S+,
two with SS+) and two more for each Monarch: 12 of its own, 6 S+, 6 SS+, 10 SSS+ a subclass.

**The tree screen** (`client/UI/ProgressionPanel.luau`): only the Gate's sky, your class's and
your subclass's tree are drawn. Points to spend, big. PICK NEXT (one line, one button). Three
chips: GATE, your class, your SUBCLASS. Before a subclass is chosen, SUBCLASS (and PICK NEXT at
Level 12 with 4 points) opens CHOOSE YOUR SUBCLASS: the three (a Mage: four, two and two) side by side with their branches,
first moves and where they end; CHOOSE asks twice. A gold line shows the way to the next
keystone (`SkillFilter.pathTo`), and the card says how many stars and points it is. Type chips
(ALL, ATTACK, DEFENCE, MOVE, ULTI) and a search box dim what doesn't match and list what's left
to learn. LEARN is one tap; a pick of 3 points or more, or a subclass, asks for a second tap.
The MOVES tab (it was MASTERY) lists every move that fits you: on the bar, used (with mastery),
ready, locked and why, with the same type chips and a search.

Screens: `lune run tools/ui/screens -- --states progress-sky,progress-choose,progress-subclass,progress-find,progress-mastery --png --out <folder>`.
Test: `lune run tests/skill_filter_check` (every class x subclass x weapon family; the server's
refusals; the trees' size, branches, keystones and reach; the path; the trials).

Only Studio can confirm: the board's place in the sky when panning on a real phone, the pinch
zoom over it, and the search box's keyboard on touch.

---

## 13. How the Hunters move: code-driven animation, the dash, the controls, the cloth

The owner's asks: "animation focused, dashing, running anims, being able to change the shift lock
button, more of a BitLife feel, fix the oversized UIs in the beginning", and "animate the cape
moving, or a wind effect".

### Animation (no animation assets)

| What | Where |
|---|---|
| The body: idle, walk, run, sprint, start/stop lean, turn bank, strafe, jump, fall, land squash, hard-landing roll, roll, dash, air dash, slide, hit, knockback, knockdown, getup, stun | `client/Locomotion.luau` (poses from numbers; one-off moves are layers that fade, never replaced outright) |
| The fight on top: stances, guard, M1 chains, casts; the arms are the fight's while the legs keep running (upper / lower split) | `client/PlayerAnim.luau` (`addSplit`, `t.w.upper`, `t.w.blow`) |
| Your own dash: Dash key = burst (a slide at a sprint), Dodge key = roll, in the air from Hunter Level 10 or rank C = air dash; same charges and gap as the server's "dodge" | `client/Dash.luau`; the cooldown bar is on the combat HUD's DASH row |
| The effect hooks for the art pass (afterimage, speed lines, air dash ring, slide dust, landing dust, jump puff, knockdown thud, wind gust, cast swirl) | `client/MoveFx.luau` (`MoveFx.hooks.<name>`; each has a plain placeholder) |
| Camera: follows a moment behind, wider at a sprint, a shake on a landing | `client/PlayerCamera.luau` (`PlayerCamera.fx`), each off in Settings > Controls |
| Cloth: capes, coat tails, scarves, sashes, hair tails swing with the body and the wind | `client/ClothPhysics.luau`, `client/Wind.luau` |

`PlayerAnim.PROCEDURAL = true` means client/HunterLive no longer plays the old R6 animation ids on
your character (they did not load in the owner's place). Set it to false to get them back.
Every client poses every Hunter it can see from that Hunter's own velocity, so nothing extra is
sent; past 60 studs a Hunter updates every other frame, past 140 not at all.

The server's `fx("dodge")` now passes a `kind` on (dash, roll, slide, airdash): how it looks only.

### Controls

`shared/Hunter/Controls.luau` holds the actions, default keys and rules; `client/Binds.luau` is the
player's copy; `client/CombatInput.luau` and `client/Movement.luau` read it. Settings > Controls
(`UI/Settings.openControls`, also the CONTROLS button on the walk's dock) rebinds keys, flags
clashes, resets, and has shift lock on/off, sprint hold/toggle, camera speed and the camera
effects. Saved by the server's `setSetting` key `controls` (only what differs from the defaults).
Defaults: Shift dash, C dodge roll, Ctrl sprint, Left Alt shift lock.

`client/ShiftLock.luau` is the game's own shift lock (Roblox's is switched off with
`DevEnableMouseLock = false`, because its key can't be changed). Phones get a LOCK button.

### Life screens

The log's cards say "You chose: ..." in one plain line. The NEXT GOAL strip gives the goal, the
reward and the reason their own lines on a narrow screen. The phone's year button says less.

### Checks

```
lune run tests/anim_check        every state, no snapping, the split, the dash, hooks, camera, cloth
lune run tests/controls_check    rules, keys, save and load on the real server, the Controls sheet
lune run tests/ui_size_check     the first screens fit on pc, tablet and phone (slow: minutes each)
lune run tests/sprint_check
```

### To look at in Studio (it can only be judged there)

1. Stand still: breathing and a slow weight shift. Walk, then hold Ctrl: the stride and arm swing
   grow, the body leans deep, the head stays up. Stop: the body sits back for a moment.
2. Turn sharply at a sprint: the body banks into the turn. Walk backwards and sideways with shift lock on.
3. Jump: a knee up, arms back, then arms out falling, a squash on landing. Jump from a roof: a roll.
4. Shift: dash forward, back and sideways. Sprint + Shift: slide. C: roll. In the air at Hunter Level 10: air dash.
5. Draw a weapon and run in a fight: the arms hold the stance while the legs run; M1 chain while running.
6. Left Alt: the mouse locks and the camera sits over the right shoulder; open the bag: the mouse is free again.
7. Settings > Controls: change the shift lock key, make two keys clash, reset.
8. A cape, a long coat, a ponytail: sway at idle, stream back running, flare on landing. If a piece
   ever comes loose or sits wrong, set `ClothPhysics.MAX_RIGID = 0` and report it.
9. The camera lag (Soft camera follow) and the sprint zoom: turn each off if it feels wrong.

## 14. After the play-test "moves have no effects, just sound" (move bodies, beams, quick anims, holsters, body types)

### Every move has a body (`client/MoveForms.luau`)

The old shapes leaned on particles and on the ForceField material, which draws next to nothing on
a plain part: a Crystal Prison had no crystal in it. Now every move also gets a body of real
pooled parts, picked by its **shape** (38 builders: bolt, threads, beam, wave, fan, ring, field,
rain, wall, dome, coat, cage, spikes, eruption, pillar, smite, meteor, summon, dash, leap, blink,
strike, implode, chain, cataclysm...) and drawn in the **style** of its element (crystal, storm,
fire, frost, void, light, poison, earth, water, wind, steel, life, mana, sound: each its own piece,
material, colours, motion and ending). A school's name can set the style (Crystal Magic is mana,
drawn as crystal). Bigger by tier, upgraded form, Unbound and for an ultimate.

- `SkillFx.QUALITY` (0 low, 1 medium, 2 high) sets how many pieces; a phone never goes past low.
- The forms have their own pool budget (`MoveForms.RESERVE`), so flashes never starve them.
- Neon only on thin or small pieces. Big pieces are Glass, Ice, Slate or plain.
- `lune run tests/move_forms_check` casts every move (3.5 minutes; `... 300` for a sample).
- `lune run tools/vfx/forms_sheet.luau --only && python3 tools/vfx/render_fx.py forms` draws a
  contact sheet (`tools/vfx/shots/forms_sheet.png`).

### Mage beams by family, rank and element (`Hunter/MageBeams.luau`, `client/MageBeamFx.luau`)

A caster weapon's M1 (fx `rangedShot`) is drawn from a data table: each of the 30 caster families
has three patterns (E-D, C-B, A-S rank) out of straight, helix, forked, pulsed, lance, ribbon,
orbs, rings, glyphs, braid, its own head (what leaves the weapon) and strand count. Rank makes it
thicker with more layers and pieces. The element (or the enchant's colour) gives the colour, the
sheath's material and an accent. `lune run tests/mage_beams_check`.

### M1 and the run start on the input (`client/PlayerAnim.luau`, `client/Locomotion.luau`)

The swing used to start only when the server's `drawBlade` came back (a round trip), and the stride
followed the body's real speed through slow blends. Now `PlayerAnim.predictSwing` (called by
client/HunterLive as the attack is sent) starts your own blow or heavy wind-up at once, keeping the
server's chain rules; the server's answer for the same blow is not drawn twice. Your own stride is
led by `Humanoid.MoveDirection`, and starts blend in fast (stops still ease out). `PlayerAnim.warm`
works out the weapon's chain and poses at spawn. `PlayerAnim.PREDICT = false` turns it all off.
Checked at the end of `tests/anim_check`.

## 15. How a blow feels: weight, contact, and effects in beats

**One timetable.** `Hunter/WeaponFeel.luau` says how long each family's blow takes, when it lands, how hard
it stops, knocks and kicks the picture, and which signature its strong attack is. The server
(`HunterLive/init.luau`) times the damage from it and the client poses from it, so the two cannot drift:
to change a weapon's rhythm, change it there. A slower weapon hits as much harder as it is slower.

**Who does what on a hit.** `client/PlayerAnim` is the timeline: it calls out "strike" when the weapon
starts to move and "contact" when it lands. `client/HitFeel` answers: the cut in the air on the strike;
on contact the short stop (you and what you hit), the knock, the shape at the contact point
(`client/BlowFx`), the sound and the camera's nudge. The server's "swing" message only says who was hit;
the blow hangs at contact for up to 0.11 s waiting for it, then goes on. Presses made too soon are kept
for 0.6 s, longer when they were in the string's window (`client/AttackBuffer`).

**Poses.** `client/WeaponMoves` holds the key poses: a chain by weight for every family, and a strong attack
of its own for each of the Raid Kit's weapons. `client/SignatureFx` draws those.

**Moves and scenes.** `client/MoveBeats` gives every move the same beats (draw in, flash, body in its element,
ring, broken floor) and scales them by rank and awakening. Boss turns, boss falls, rank-ups and class
upgrades use it too. Pictures are drawn at run time (`tools/vfx/make_textures.py`, then
`tools/vfx/pack_textures.py`, never by hand); where a place may not draw them, the older parts stand in.

**Monsters.** An ordinary blow is one motion: drawn back while the server counts (`BlowTime`), struck when it
lands (`BlowOut`), hit or miss.

**See it without Studio.** `lune run tools/vfx/feel_sheet <name> <weapon>:<blow>` and
`lune run tools/vfx/skill_sheet <name> class:<class> <rank>` write contact sheets. Checks:
`tests/feel_check`, `tests/monster_anim_check`, `tests/anim_check`, `tests/combatfx_check`.

**Where a hit lands** each kind of weapon and element leaves its own mark (`client/BlowFx.SHAPE`: a thrust's
line, a blade's slant, a hammer's cracked ring, a healer's petals, a staff's star, an orb's collapse, a
gauntlet's hex...). `client/HitFeel` picks it by family. The big gold star means a crit and nothing else.

**Solid crystals.** `client/GemMesh` builds five faceted shapes at start (spire, double, cluster, icicle,
boulder); `client/MoveForms` makes crystal, frost, earth and mana moves out of them.

**A new monster body, so it moves** (`client/MonsterAnim`). Joints are Motor6Ds named `<Name>Joint`; the
animator writes `Transform` only, so C0 and C1 are the rest pose. Hang the body off HumanoidRootPart with
`Body` or `Torso`; everything else hangs off that. Turns are about the joint's own axes: +X lifts an arm or
leg forward (the monster faces -Z), +Z lifts a right limb out (the left one gets the mirror), so leave the
joint frames unrotated. Attributes `Gait`, `Attack`, `Size`, `Family` pick the motion. Then run
`lune run tests/monster_anim_check -- --list`.

**Strings instead of spam.** `Hunter/ComboStrings` is the whole system, run the same on both sides: left and
right clicks make a path (`LLH`, `HH`, `^L` in the air, `D` out of a dash, `C` after a perfect dodge or a
parry), every family has its own move at each, and a press counts from the moment a blow lands. Fast
clicking gives the weak first blow over and over. All its damage numbers are in one table,
`ComboStrings.WORTH`; the poses are `client/StringMoves`, the marks `client/PurposeFx`, the turn and the
step toward a foe `client/BlowSteer`. The server's side is the `Str` table in `HunterLive/init.luau`.

**Skills in a string.** Every cast goes through `ComboStrings.cast`: a move ends the string (it counts for
Flow and hits a little harder) or, for a dash, a blink or a buff, carries it on. A move may say which with
`string = "end"` or `"carry"`. In `castAbility` the local `link` says what it was; see the comment there.

**Leaving a blow.** A dodge, a guard or a skill gets out of any blow until `ComboStrings.COMMIT` (a tenth of
a second) before it lands; after that it lands first. Client and server use the same line.

**The lesson.** `client/UI/StringsHud` shows left, left, right as three buttons near a foe until it has been
done twice; the account remembers (`stringsKnown`).

**The arc and the trail** are read off the weapon itself each frame (`BlowFx.bladeHead`,
`WeaponFx.tipsOf`), and shots leave from `WeaponFx.muzzleOf`. Never time them separately.

**Checks for all this:** `tests/combo_check` (strings against mashing, per class), `tests/fight_feel_check`
(stops, reactions, ways out, camera, sound, skills in strings), `tests/blow_steer_check`,
`tests/weapon_sweep_check` (`-- --all` for every weapon: arcs, leftovers, wrong places, white).

### Nothing a move makes may hide you (30 December)

- What a move lets stand (a wall of ice, a dome, a pillar) is seen through where it stands between the lens and you, a
  friend's also between the lens and your target: `PlayFx.VEIL`, measured by `MonsterAnim.between`.
- A stroke of light is never broader than a share of its distance to the lens: `FxPieces.NEAR` (a friend's 0.16, your
  own 0.5; a filmed scene is left as it was made).
- A piece is lit once. `FxFigure.dress` takes off a light the piece already has before it puts one on.
- `tests/effect_veil_check` checks all of it. To see a fight as a player does: `tools/ingame` (README there).

### Packed text and the place file

The place file keeps each script in a CDATA block, and the three characters `]`, `]`, `>` in a row end that block:
Studio then can't open the game at all. Packed shapes are where they turn up. Write `]\093>` instead.
`tests/project_check` looks for it in every source file, and `tools/package.sh` reads the finished file as XML.

## 16. The world pass: light, the mountains, the city and the dungeons' pieces

### One place decides the light
- `Hunter/WorldMoods.luau` holds every mood: the city by hour and weather (`DAY`, `outdoor`), each place's
  lean (`place`), special stages (`stage`, `STAGES`: storm, siege, dread, dawn, victory), interiors
  (`interior`) and every dungeon theme (`THEMES`, `dungeon`). `client/WorldLight.luau` is the only thing
  that writes Lighting while you walk. To hold a stage for a whole island:
  `ReplicatedStorage.BitLevelingCity:SetAttribute("LightStage_saltwind", "storm")` (nil: the everyday).
- No ground you walk on may be darker than `WorldMoods.FLOOR` with no lamp near, or `LIT` under its lamps.
  `tests/world_light_check` works that out for every place, hour, weather, stage and theme.

### The edge
- `server/HunterLive/Mountains.luau`: three rings round the city (foothills and cliffs, mountains, far
  range), the waterfall over the river's west end, rail tunnels, corners. The cliffs are too steep and too
  tall to climb; all of it is solid, with a valley behind the ridge (lakes, a great sword, standing stones,
  a gate); `client/SkyEdge.luau` turns a flyer back softly only past the far range. `tests/world_edge_check` walks the ring for gaps.
- What a client always has: the ground (Map's Ground, RiverGround), the mountains and `FarCity`, one plain block inside
  each building, so nothing stands in the air where the streets are streamed out. `tests/world_gaps_check` measures the
  packed meshes' own vertices and the plain parts: everything touches something that leads to the ground, every mass and
  corner is on its ground, walls have no holes, and a part is only hidden once all its meshes are built. Run it after any
  change to a builder or a world mesh. A piece hung on a building goes in the building's model (or `Map.hangersOf` finds it).

### The city
- `CityDetail.luau`: the Association's court and its board spots, a landmark a district, shop names (one a
  shop, none twice in a street), street trees, and `roles`, which gives the kit's meshes by name to pieces
  that were plain parts. `Wayfinding.luau`: coloured lines and finger posts from the first stop.
- `Hunter/HomePlans` (each home's floor plan), `Hunter/HomeThings` (its furniture), `Hunter/RoomShell` (walls, windows, views), `Hunter/HomeLook` (its street side).
- A window high over the city (a view side that says "high": the officetel, the apartment by the river, the penthouse, a
  guild's watchtower, the guild tower's office): the server only leaves a mark (`HighCity.mark`, tag "HighView"). While you
  stand in there your own client builds the city round it (`client/HighView`, `Hunter/HighCity`) and takes it away after:
  near towers, streets with cars, the river, a Gate, a far skyline, hills and a closed sky, all plain parts, within 300 studs.
  It follows the game's clock and weather and counts about 2800 parts on High, 1950 on Medium, 1000 on Low
  (`HighCity.LEVEL`). `plan.tall` is how high the home is, `plan.open` puts a park by the river where the first row of
  towers stands, `plan.seed` shuffles the rest. Its Neon is held in by `HighCity` itself (marked `NeonToned`, so
  `client/LightGuard` leaves it alone). Pictures: `lune run tools/ingame/home_shots OUT 5 all 13,18,21`; `tests/high_view_check`.
- An owned house or business on its lot: the server's block is unseen, so what each client draws there upright (walls, the
  door) is solid for the camera (`PlaceLook.hold`), or Roblox's camera stands inside the house. Coming out of a door the
  camera is turned once along the street (`client/PlaceSets.lookOut`). `HOUR=17 OUT=1 lune run tools/ingame/play penthouse DIR` films it.

### The dungeons' rooms
- `DungeonSpaces.luau`: what breaks a hall up: walls and arches across it, side bays, a lower roof, fallen
  parts, groups of props with a purpose. `PLACES` says which wall, roof and groups a theme uses.
  `DungeonLandmarks.luau`: one thing to remember each room by (`hall`), and the boss room (`arena`): cut
  corners, a ring of the theme's own pillars, ribs up to a crown, a seal in the floor.
- The lane down the middle stays flat: monsters have no pathfinding and warning marks lie at the floor's
  height. Anything solid that stands in the floor must be marked `Terrain` and listed in `room.blocks`, so
  monsters steer round it. `tests/dungeon_build_check` fails on anything that is not.
- A lantern or a ring of light needs something that holds it. Light from above comes through an opening
  (`Builder:shaft`, a SpotLight): no see-through columns.

### The world kit, remade
- `tools/blender/world_city2.py` and `world_dungeon2.py` remodel the first kit's roles under the same names
  and sizes (`remake`), and cut what is left of it in the same flat facets (`facet`). Order: `world.py`, then
  `pack_kit.py`, then `tests/world_kit_check`, `kit_runtime_check`, `kit_coverage_check`.
- `pack_kit.py` keeps any module in `Hunter/KitPack` that it didn't write (`Tailor.luau`, made in Studio).
- Pictures without Studio: `lune run tools/blender/world_shots.luau out.json city` (or `homes`, or theme
  names), then `world_shots.py out.json folder shots moods places`.

### To look at in Studio
The offline pictures use the game's own numbers but not Roblox's renderer. Check, in this order: exposure at
night and in a crypt (`WorldMoods` `exposure`, `ambient`), haze on the mountains (`air.density`, `air.haze`:
the near ring should be clear, the far one pale), bloom on signs (`bloom`), lamp pools on Low graphics
(`lamp`, `lampRange`), and that Lighting.Technology is ShadowMap or Future.

## 17. The island arcs (Saltwind, Jeju and Kettlehorn)

The islands are **not** places to travel to. They exist only while their arc runs.

- **When**: `Games/BitLeveling/IslandArcs.luau`, `CLOCK.period`: one arc every 6 h 15 min, the three islands in
  turn (each every 18 h 45 min). Counted from the UTC time, so every server says the same; nothing rolled. The
  start moves on an hour a day, so in 25 days each island has come at every hour. An hour before (`CLOCK.signs`)
  every travel desk's board and the harbour's count it down, and the relief force's stores pile up on the deck.
  The city hears of an arc twice: the news half an hour before, and one offer when the boats leave (`R.offer`; it
  waits for the end of a fight, and a no stands for the whole arc). `D.at(now)` says which phase it is; `D.nextOf`, `D.whenWords` give the
  next one in words. Config: `hunterLive.arcs.clock` (period, lengths, or `slots`, a weekly list), `hunterLive.arcs.islands = false` to
  keep them shut.
- **The hour**: 30 min before, the Ferry Harbour fills (`IslandHarbor.luau`, on the river at the west end of
  Harbor Yards), the news says why, a countdown runs (`client/ArcCalendar.luau`), and the island starts going up out at sea:
  `pacer` in `IslandArcs` gives it about a millisecond of work, then a rest of 0.12 s (4 ms every frame when a
  server is late or the mod menu asks). 6 min before, the patrol boats leave. On the hour the boats take whoever
  says yes. 50 min of operation; the way to the boss opens by itself after 30; a boss still standing at the end
  gets the boats' `grace` (6 min more). Then up to 6 quiet minutes, everyone is brought home and the ground is
  taken away, a millisecond a frame. A crew that lands late gets shorter stages (`longest`), so the boss is up at
  least four minutes before the end, plus the grace.
- **Who**: S-ranks (`R.sails`; a run from the mod menu takes anybody). It is meant for a full crew of twelve
  and most crews lose. All its numbers are `Hunter/Scaling.ISLAND`; `tests/island_hard_check` plays whole operations
  with measured Hunters: a typical crew wins about 15%, a prepared one about 45%, seven or fewer almost never.
  Try numbers with `lune run tests/island_hard_check hp=1.3,bite=3`; run it again after any change to weapons,
  Health or mana.
- **Why it is hard** (`IslandHard.luau`): nothing heals by itself outside the camp (`R.noRest`); packs of five or more
  have a warden, later ones a caller; two tasks call at once and the one not done is lost, which strengthens
  the lord; the lord has four parts with splits (three places held at once), marks to share and to carry away, and
  ground that closes in; a Hunter comes back from one fall (one more with the doctor, and what the harbour sends).
- **What it pays** (`Hunter/Drops.ISLAND`): the full spoils once a day (UTC) for each island and player: one win, one
  loss, one harbour shift, one chest with material (`data.islandDay`, `ops.full`). After that 35% of the pay and next to
  no material, no weapon, no first pick. Ten arcs in a week for a prepared crew: half an island weapon found, about 13
  of each island's material (14 make a weapon), one S-rank weapon by first pick; less than Red and Enchanted hoards
  bring in the same hours. The mantle and the title are won once.
- **Everyone else** (`IslandDuty.luau`): the ferry harbour while it runs. Carry the wounded to the ambulance and
  stores to the boats, fend off strays of your own rank. Six loads give the crew one more return; a hand is
  paid once for each arc.
- **Closed means closed**: taxi, travel desk, City Line, call card, friend join, meet-a-friend and the harbour
  gangway all go through `IslandArcs R.board` / `R.can`, and say why and when next. Anyone found out there
  while it is shut is brought back within a second. `E.bigWait` keeps every other big event off from 12 min
  before until it is over. The streets' own small events, the Gates and the street scenes go on for whoever stays
  (`E.streetWait`, `E.away`): `tests/city_pace_check 6 90 arc`.
- **Never the end of a life**: a killing blow on an island is caught (`m.onLethal`, and a hook in
  `HunterLive/init`'s `Died`): the camp while the Hunter has a return left, else the city, and no more boats for them in that arc.
- **The ground**: `IslandLand.luau` turns a description (how far inland, how high, what kind, paths, caves)
  into merged blocks on a stepped grid. `IslandProps.luau` has the trees, houses, boats, walls. Each island
  module holds its shape, its `spots` (where things happen), its patrols' `rounds` and its `seals`.
  Saltwind: about 8,000 parts (3,575 solid), 1.9 million studs squared. Jeju: about 8,200 (4,230), 3.1 million; the test stops it there. The land is
  persistent for whoever is ashore (PersistentPerPlayer); the props stream.
- **Nothing floats**: a standing piece (`Land.FEET`, by name) grows down until every corner of its foot is in the
  earth; slopes get a bank of rock under them; things the operation sets down rest on the ground and are dressed
  (`DRESS`). `lune run tests/island_seat_check` measures every piece's real corners. Offline, use
  `tests/cframe.luau` for `CFrame`: Lune's own `lookAt` comes out transposed.
- **Up close**: `Props.trail` wears a track into every path, lets turf creep over its edges and plants what grows
  beside it (each island's own `grow`); `Props.vault` and `Props.tunnels` are the ribs, egg walls and frames of the
  chambers; `Props.sea` runs water out to the horizon and stands the mainland's hills where it has to stop
  (`Island.east`, `Island.north`). All of that is loose detail: not solid, no shadow, no raycasts.
- **Getting about**: the furthest task is 78 s from the camp at a new Hunter's sprint (`island_ground_check`
  measures every one). From the third stage a relief runner in the camp takes whoever asks to the front, once a
  minute (`spots.front`, `R.lead`). A monster held up by a ledge leaps it (`ops.climb`).
- **The play**: `IslandOps.luau` runs both from data. Saltwind (a story in four acts, below): hold the landing, eight tasks
  in any order (five open the Glass Gate), down through the nest, the queen. Jeju: put out the village's fires, carry
  heartstones to the stone grandfathers while ash falls on the open ground, climb the stair, Haeryun (its story: below). Each
  finished task changes the finale (`effect` in the data).
- **Loot**: Glasswing shards and Heartstone chips (`Crafting.PARTS`), six arms no Gate drops
  (`WeaponsMore.ISLAND`), a mantle for a first win, the titles Queensbane and First Light. Paid once for each
  arc on each record (`profile.Data.islandPaid`).
- **Mod menu**: "Island arc: Saltwind / Jeju", "next part", "end it" (`E.start("saltwind" | "jeju" |
  "islandNext" | "islandEnd")`). In "New": each island from any of its four acts (or act four with everybody saved), and each of its
  five films (`AdminTools/Latest`, `isle`; `tests/island_menu_check [jeju]`): the tester is taken there, what comes before is over.
  "Somebody small walks with you" puts the Pebble Ring or the Tern's Ring on (`friend`).
- **Pictures**: `tools/blender/island_shots.luau`, then `world_shots.py` with `SHOT_KIT=0`.
- The missing ferry's trail, the channel 30 radio and the Night Crossing moved to the Ferry Harbour, so no
  personal story needs a closed island. The rogue at Bell Reef is now at the cape light, once in each Jeju arc.

### Each island is a story in four acts (27 and 28 December)

An island with an entry in `Games/BitLeveling/IslandStory.luau` (who, what is at stake, every word, every spot) is
played as a story by `HunterLive/IslandActs.luau`, beside the operation and its hardness. An island without one: every
function of it does nothing. Each act has its own thing to do, a choice, one film and something to wear. SALTWIND:

- **1 The crossing** (IslandActs). Whoever takes the boat stands on the Tern's deck for 80 seconds (`ride`): Captain Ros,
  Miss Maud, Tilda, Doctor Corin, Min on the radio; four people in the water to throw a ring to; the film; two boards at
  the bow, the most votes win. THE PIER: four people wait, the first wave is bigger and the second smaller. THE CAPE:
  Old Hollis and nobody at your back, half an island to walk, and the pier is empty when you get there. Everybody has
  chosen: she lands at once. A late boat goes to the pier and says in one line what happened (`A.sofar`).
- **2 The tide** (IslandTide). At two tasks done, or after seven minutes, the storm comes and the bay runs dry for two and a half
  minutes: six people stand in the glass in the old street. Break it, carry them up on your back; the sea gate buys 45
  seconds and wakes a pack. The tasks and calls go on meanwhile: that is the price. What a task saves shows on the
  island: the cape light turns, the bell rings, who is safe stands in the camp (`shows`).
- **3 The wings** (IslandWings). At dusk the queen opens them over the crater. From then on a gust goes up the whole stair every 17
  seconds, told 2.6 seconds before; behind the wax you are safe, in the open you are blown back (it hurts nobody), and
  the swarm has to hold on too, so the blow after the wind is the good one. At the bottom hangs Miss Maud: BREAK HER OUT (all of it
  wakes) or GO ON QUIETLY (the queen starts with 6% less Health, Miss Maud stays).
- **4 The queen** (IslandLast). Whoever was saved does one thing in her fight, each once, in its own part of her: Birk's charges take her guard,
  the class's lamps hold the glass that closes in, the cape light blinds her for 3 seconds, the bell calls drones away,
  Miss Maud cracks her glass for 6. Then the end's film: won, the pier at dawn, and her glass comes off the mountain; lost,
  the last boat by lamplight, and the captain who stays. Who stands there is who lived; a lamp burns where somebody
  is missing. The crew is on the pier after it, among them. The news says how many came home and who is missing, and the ferry
  harbour in the city fills with them (`IslandHarbor.after`).
- **What a life keeps**: `isle_sw`, `isle_sw_won`, `isle_sw_<who>` for whoever took part, and a card a year later (`Events/Tale_Salt`:
  the captain at the door with a tin of salt; twelve years on, Min grown up, or the class awake and not a day older).
  Each act's piece to wear is won once (`pay`): the Tern's whistle, the keeper's lantern, a glass feather; for a win the mantle, and the
  **Tern's Ring**: a small white tern flies along over your shoulder and sits down on it when you stand (`client/SmallFriend.luau`).
- **A film** goes to everyone on the island together (`A.film`): at most eight seconds (`FILM_MOST`), nobody can be hurt, nothing of the swarm
  moves, and no clock of the operation runs (`A.hush`). `client/SaltwindFilm.luau` stages it beside where you stand, nobody real is moved, and
  `Cinematics` gives camera, controls, screen and light back whatever happens. A device that hasn't got the place yet waits for it
  behind black (`client/FilmPlace`, 7 s at most; the server sends what is filmed ahead: IslandArcs `run.keep`); only where it never comes is it
  the name alone. These films end by Enter, SKIP or a pad's B/Start, never by the next step or blow (`plan.calm`). The light of each act is a stage of WorldMoods (`IslandArcs.light`: crossing, landing, tide, wings, dawn, away).
- **Its price in numbers**: the helps are worth about what the choices cost. `tests/island_hard_check` plays the story in its model: a prepared
  crew wins as often with it as without (45%, within five), a typical one hardly more often.
- **On your own screen**: `client/SaltwindRide.luau` (the water that runs past the Tern, the ring, the black for the step ashore), `client/SaltwindWorld.luau`
  (the bay, the cape light, the bell, the storm, the wind, somebody on your back), `client/SaltwindHelps.luau` (act four). All of it goes when the island goes.
- **Tests**: `island_acts_check` (act one), `island_tide_check`, `island_wings_check`, `island_last_check` (four, and the end), `saltwind_film_check [film]`,
  `island_menu_check`. **Pictures**: `lune run tools/bench/isle_film -- <outdir> crossing|tide|wings|home|away [seconds]`, then
  `tools/front/film.py`; for the end WHO=ros,birk and MORE=n say who lived.

JEJU has the same four parts with its own middle (an island's `story` says which: `tide` and `wings`, or `grey` and `sixth`):

- **1 The crossing** (IslandActs, `ride`): the ferry Mandarin before sunrise, with Captain Baek, Mason Ko and Nurse Yuna. The mountain throws glowing
  stones after her (`fires`): put them out, or the nurse's boxes burn, and in one of them sits Boram, eleven, who wants her pony back. Granny Oh,
  74, swims out and climbs over the rail. Two boards at the bow. THE QUAY: people wait on it, and more of the swarm. THE CAVE: quiet, and a heart lies in
  it, but the village burns on.
- **2 The grey** (IslandGrey). At two tasks done, or after seven minutes, the mountain breathes out and a wall of ash rolls over the village. For two and a half minutes
  nobody sees further than their own lamp. Five people stand lost in it, each with a little light: take a hand, two at most, walk slowly (they
  follow your lamp), and lead them to a shelter. Boram holds Cloud by his rope: take her alone, quickly, or both, slowly, and his bell is heard.
- **3 The sixth** (IslandSixth). Fire runs down the stair to the crater every 20 seconds, told before. At its foot stands a sixth
  stone grandfather who never had a heart. GIVE HIM ONE (a woken one gives his: his circle goes dark, the drake gets back what he took) and he walks up
  before you, and stops the fire with his hands; or LET HIM SLEEP and go up the edges by yourselves.
- **4 The drake** (IslandLast). The divers throw seawater on his guard, the people you led home hold their lamps along the rim (it falls in less far), the
  cape light blinds him, Nurse Yuna gives everybody Health once, Cloud's bell leads some of them off, and the sixth puts both arms round him.
  Won: snow on the mountain, everybody waves on the quay, and the giant sits on the crater's edge with snow on his hat. Lost: the last ferry by night.
- **What it leaves with you**: the pearl, the picker's leaf, the cuff, and for a win the **Pebble Ring**: a small stone grandfather walks behind whoever wears it
  (`client/SmallFriend.luau`, reads the body's `Wearables`; `KIND` says what is worn and who comes; `tests/small_friend_check`). A card a year later
  (`Events/Tale_Tangerine`: Granny Oh on your stairs with fifty tangerines).
- **On your own screen**: `client/JejuFilm.luau` (its films, and the pieces they share: `ash`, `river`, `sixth`, `puff`, `band`, `whiten`), `client/JejuWorld.luau` (the ash, the lamps, the
  giant, the fire, the snow: from attributes on the island's model), `client/JejuHelps.luau`. Smoke and fire are Beams with a soft edge (`puff`, `band`), never neon balls.
- **Tests**: `island_jeju_check`, `island_grey_check`, `island_sixth_check [crew]`, `island_drake_check`, `ISLE=jeju lune run tests/saltwind_film_check [film | world]`.
  **Pictures**: `ISLE=jeju lune run tools/bench/isle_film -- <outdir> crossing|grey|stair|home|away [seconds]`. The test server's own host counts as
  one of the 16 a server holds, so a test can bring 15 more.

KETTLEHORN, the lava arc (24 to 29 December; the plan with every name: `docs/LAVA_ARC.md`), is a third island with the same four parts, and a place
to go to on any quiet day. Its data: `Games/BitLeveling/KettlehornArc` (tasks, bosses, loot, `K.DAY`), `KettlehornStory` (people, acts, words, `bellows`),
`LavaRules` (the clock of the lava, one table for server and client).

- **The land**: `HunterLive/Kettlehorn` (blocks to stand on; crater, seals, places), and over it on each device the shaped skin of basalt and crust
  (`Hunter/KettleSkin`, `LavaSkin`) and the lava itself (`client/LavaWorld`, `LavaKettle`): meshes in three depths of heat with a dark crust that drifts, never one glowing sheet.
- **The lava breathes** (`IslandLava`, `client/LavaGauge`): a clock of 60 seconds from the root's `LavaT0` and `LavaPace`; both sides work out the same level, so nothing is sent.
  Bombs with a mark, the Skillet's plates, the jets of the Whistles, ash clouds that hide what is in them, and cold moves that turn lava to rock for a while.
- **The kettlekin** (`Hunter/LavaKin`, bodies from `tools/blender/mk_lava.py` in `Hunter/LavaPack`): twelve kinds, two guardians, two bosses. How they fight is in
  `HunterLive/LavaKinWays`, their moves in `Hunter/LavaAttacks`, how they move in `client/LavaAnim`. `tests/kettle_check`, and they are in the monster checks.
- **1 It rises** (IslandActs, `ride`): the relief boat on warm fog, then the great film ("volcano", `Film.GREAT`; without it the short scene). **2 The Long Beat** (`IslandDrum`):
  after two tasks the sea draws back from Lowharbor, and the last drummer, Thrum, strikes to the song you hear; get his song right and he puts the sticks down.
  **3 The eruption** (`IslandBlow`): the south face opens, two old ones hold the new way up, and rocks come down it. **4 Old Bellows** (`IslandBellows`).
- **OLD BELLOWS** sits in a lake of lava, and the stones of his floor stand in it (`KettleFloor`; numbers in `LavaRules.HEXES`). He breathes in: ribs open, hit him. He breathes
  out: the lake comes up, get on a high stone (each glows before it moves). Three valves run him out of breath. Part two: stones sink for good. Three: he stands up, stones crack
  under you. Four: he climbs out over the rim, and the lake comes up after him.
  **Rebuilt on 30 December 2026** (the owner: "weird to fight"): (1) while his ribs are open the floor is level; the stones that will stand out of the lake have a blue ring
  (`HighSlabs`) and rise under your feet as he holds his breath (`W.raised`). Before, they stood 5.6 studs up all the time, a wall between you and him. (2) While the lake is up he
  leans over you with one fist on a high stone (`bellows.lean`, `kv_lean`; `Arms` on his model: `FoeBody.arm`, so blows, moves and steering count there): "Hit his fist". (3) Each part
  of a breath can cost him so much (`bellows.most`), and once it has, THAT PART ENDS (`flinch`): his ribs snap shut, his fist slips and he falls forward with his ribs open. There is no
  time left in which you hit for a big number and nothing leaves his bar; while he reels a last bit still gets through (`reels`). (4) A blow's number stands where he is struck (`FoeBody.number`), not over his middle, 30 studs up. (5) Whoever
  is alone has two valves to shut, not three. (6) Each part begins with his roar (`Roar`: `LavaMoments.roar`, ten fountains out of the lake), every blow of his runs through the stones as a
  wave (`Wave` "x z when how high", `LavaWorld.jump`; the stones are where they are drawn, so you go up with them), both fists together every third breath (`kv_weight`), and his ribs
  give light. (7) The camera stands farther back from a model with the attribute `Giant`, within 160 studs also when he isn't locked on (`HunterLive`, `PlayerCamera.start`'s `boss`). (8) His
  films on everybody's own screen: a film waits behind black for its place (`FilmPlace`), so each screen says when one begins and ends there (`LavaKettle.say`, `kettle:on` / `kettle:off`
  over `hwArcSeen`), and he waits for the last of them, 18 seconds at most (`IslandBellows`: `watching`); once all are through, or skipped it, he begins at once. (9) Part four: their
  stones stand before the film does, and whoever is below them once it is over is put back (they fell 47 studs past stones that were still rising). (10) His warnings are orange and red:
  a blow of rock, ash, bone or steam warns in its second color (`CarnivalFx.warns`), and a warm mark goes to the yellow of a flame as it comes, never to white (`FloorMarks`). (11) What he leaves
  waits until the film and the name across the picture are gone (`Notices.scene`, for everything you open or win). How it plays from the mod menu: `tools/ingame/scenes/bellows_own.luau` (PRESET, CLASS, TOUR=1).
  How strong: `Scaling.BELLOWS` on a quiet day, `Scaling.ISLAND` and the boss row's `times` in the arc. `tests/bellows_check [show] [only=name] [seeds=n]` plays the whole fight
  with bots of every rank on the live server; what came of it is in `docs/BALANCE.md`. Whoever he puts out while a friend still stands is let back in once (`bellows.back`);
  whoever sinks in the lake up at the rim is thrown onto a stone, for 18% of their Health (`bellows.sunk`). A stone between you and the camera is seen through
  (`LavaWorld.before`). His last two minutes as a player sees them: `tools/ingame/scenes/bellows.luau`.
- **Its turn**: the public clock (`IslandArcs.ORDER`) turns all three islands, one every six and a quarter hours, each about every nineteen. **Any time else**: the taxi (or the
  ferry desk), "Relief boat / Kettlehorn", or the second berth at the harbor, for every Hunter from E-rank on. Not while an island's arc runs, nor in the last minutes before one.
- **A quiet day** (`IslandDay`, `IslandWild`): whoever comes the first time sees the volcano's film and wakes on the small rock it ends on, right before the frozen wave (**the Boilover**,
  `Hunter/Boilover`: solid, a way through under it). Packs by place (beach weak, rim strong), black glass to break, and the drum in the crater: hold E, it says who is there, and he wakes.
  The arena closes, then the drum rests. The first win of a day pays best. `tests/island_wild_check`, `tests/island_day_check`, `tests/boilover_check`.
- **The first visit of a life** (`IslandFirst`; the data: `IslandArcs.DAY.<island>.first`, for Jeju and Kettlehorn): middle game, for a D- or C-rank above all. The taxi's list says there is a
  weapon to be had; whoever lives there says what they need; the events' line shows the next thing and the way to it. Kettlehorn: under the wave, one pack of your own strength, black glass,
  Doctor Crewe (about 870 studs). Jeju: Auntie Song's basket, the Dawn Crown, back to Ko within 75 seconds for the better weapon. Once a life (`first_<island>`), about three minutes. A new
  island needs only the table. `tests/island_first_check`; the screen: `tools/ui` state `combat-firstday`.
- **What it leaves**: `isle_kh` flags, a card a year later (`Events/Tale_Kettle`: every kettle in the street taps), a page in the Archive, the title Lullaby, the
  **Lid Ring** (a small kettle with legs walks along and taps, `client/SmallPup`), six weapons, the Lowharbor Black Glass set, kettle glass for the Forge.
- **Films**: `client/KettlehornFilm` (crossing, drum, eruption, wakes, rises, climbs, sleeps, home, away). `ISLE=kettlehorn lune run tests/saltwind_film_check [film]`;
  pictures: `ISLE=kettlehorn lune run tools/bench/isle_film -- <outdir> <film> [seconds]`. The island: `tools/blender/island_shots.luau`, then `world_shots.py`.
- **Mod menu**: "Kettlehorn" (the film, then the island / a quiet day / straight to Old Bellows / each act). `tests/island_menu_check kettlehorn`.

### How often the city speaks (24 December)

`server/HunterLive/CityVoice.luau` is the only place where the city by itself puts something on a
Hunter's screen. Everything it says is in the news; on the screen comes one notice for one
happening, and only if it fits (one rank over the Hunter to two under), is near (650 studs, or the
whole city's: `E.BIG`), nothing else has interrupted them for 270 seconds, and they are in no fight
and no Gate. What happens in a fight goes to those in it (`voice.inside`, level "fight").

- `Events.announce(text, tone, toast, o)` always writes the news; `o = { key, title, rank, at, reach, big }`
  asks for a notice, `o.inside = { at, radius }` tells a fight. Without `o` nobody is interrupted.
- One big thing at a time (`E.bigFree`), and `events.quiet` seconds of nothing after each is over.
  A thing a player starts by hand waits only for `E.handWait`.
- Timetable (`Config.hunterLive.events`, `HunterWork.HUNT/INVASION`, `StreetWar`): a small event every
  18 to 27 minutes, a world boss about every 80 (C-rank streets and up), a Street War, a Big Hunt or an
  invasion now and then, a Gate every 4 to 8 minutes. New Hunters get crystals, a patrol, a small break.
- `tests/city_pace_check [rank] [minutes] [list]` walks one Hunter through an hour of it.
- Between events the streets still have something to walk up to: `HunterLive/StreetScenes.luau`, about
  two small scenes round each Hunter (someone with two answers, something lost to bring back). The words
  hang over the person; nothing is announced. Add one to `StreetScenes.LIST` (`tests/street_scenes_check`).
- What comes out of a Gate into the street is the players' to finish: `Npcs.holdLine(m)` makes NPC Hunters
  hit it softly and leave its last third for 50 seconds while a player is within 240 studs (`Allies`).
- `events_check` is in four files that run at the same time (`events_boss_check`, `events_gates_check`,
  `events_director_check`); the islands' UTC clock is pinned there.

**A lost island** pays for what was held (`IslandBest.measure`: tasks 40, the lord met 10, its Health 50).
The furthest any crew got is kept in the DataStore `BL_IslandBest`, one entry an island for all servers,
and shown on the harbour's board and in the call; the crew that beats it gets a little more material.

## 18. One life, one story (chapters, memory, and a limit on Gate errands)

Read [STORY.md](STORY.md) first: what was wrong, how it works, how to add to it.

| What | Where |
| --- | --- |
| Eight chapters, the cast, the steps in NEXT GOAL, the yearly director | `Games/BitLeveling/LifeStory.luau` (`pack.lifeStory`), one line in `Engine/Sim.luau` (`pack.lifeStory.direct`) |
| What a life remembers; who is at a later Gate because of it | `Games/BitLeveling/Memory.luau` (`pack.memory`) |
| The cards | `Events/Life_Family`, `Life_Rival`, `Life_Chapters`, `Life_City`, `Life_Echoes` |
| For the screens | `life.opening.chapter` = `{ n, of, name, line, steps = { { text, why, done } }, people = { { role, id, name, alive } }, turned }`; a new chapter is a feed entry `kind = "chapter"` (the chapter card); `life.chapter` and `life.storyPages` feed the Goals sheet |
| Tests | `tests/life_story_check` (goals, payoffs, memory, caps, two lives differ); `tests/_life` prints a whole life to read |

Any card can now write `remember`, `person` and `page` in a result (checked by `Engine/Validate`).
Nothing that can end a life comes by itself before 13, whatever a card's own `minAge` says.

## 19. The life side as something to play

The plan is in the head of `Games/BitLeveling/LifeLoops.luau`; who lives with you is
`LifeHome.luau`; the cards are `Events/Loop_School, Loop_Work, Loop_Money, Loop_Home, Loop_Years,
Loop_Turns` (about 180). `lune run tests/life_loops_check` holds all of it.

- **What comes first.** Free, any time, stays until changed (`doActivity("ll_first_home")` and so
  on). What comes first rises, the rest slips a little and stops at `LL.FLOOR`. Someone who only
  presses the year button has a home, a job and no debt.
- **Work.** `Sim.passive` no longer promotes by itself: when a post opens (`LL.POST_YEARS`) a
  review card comes, somebody else wants it, and the odds (`api.odds`) are said in words.
- **Money.** `Sim:livingCost` is the rent (`Sim:rentOf`) plus `api.costs`: habits, children, the
  bank, less your old room at home till 24. Property income and upkeep stay in `Estate.year`.
- **An old save** goes through `api.join` the first time it's aged: bars from its bonds, post and
  health, its money, job and wage untouched, careful habits (no new cost), children free of charge.
- **The next life** starts with what its parent told it (`LifeHome.inherit`), and whoever is left
  at home is its parent.
- **The screen** gets `view.loops` (`api.view`). Two bars at most on the main screen.

What the life does in the Hunter half:

| In the life | In the city | In or after a Gate |
|---|---|---|
| Home close | people at home have a warm word; a first talk each year brings you closer | blows hurt you a little less (`api.edge`, under Power's caps) |
| Home cold | "We thought you were the postman." | that help is gone, and nobody rang |
| A partner, a child | they stand in your home, the rented room included (`server/HunterLive/PlaceRooms`) | once a year, who was waiting up |
| A loan | letters on a stand by your door: hold J to pay | a tenth of what a Gate pays goes to the debt, coin for coin; the results plate says how much and what's left (`view.loan`) |
| Body low | your own bed helps, once a year | a line on the way home; nothing is taken away |
| A steady trade | | one small help by trade: healing, guard, Mana or finds |

And back: many Gates in a year cost home a little and make a name; a lost one costs the body.

In a party all of this is each Hunter's own: the loan is in that player's view only, and the word
from home is one `small` notice to them, which client/Notices holds until the fight is over. The
family (five at most) is built when you come into your home and gone when you leave it.

To tune: the yearly drift is in `api.year`, how often each side gets its turn in `api.wants`, what
an investment gives back in `LL.BETS`.

**Ways, main stories, what comes back** (`docs/STORY.md` says what they are for the player):

| file | what it does |
| --- | --- |
| `Ways.luau`, `WaysData.luau`, `Events/Ways_Cards.luau` | who you turn out to be; doors that open or shut (`pack.ways`) |
| `LifeStreet.luau`, `server/HunterLive/LifePeople.luau`, `client/UI/TalkBox.luau` | your people in the walked city, and what they ask |
| `MainStories.luau`, `MainData_1..3`, `MainTurns`, `MainGates`, `MainDeck`, `Events/Main_Cards` | the twelve main stories (`pack.mainStories`), their Gates, and what a class or a rank changes in them |
| `Carnival.luau`, `CarnivalData_1..3`, `CarnivalPeople`, `CarnivalEnds`, `CarnivalGate`, `CarnivalDeck`, `Events/Carnival_Cards`, `client/UI/CarnivalScenes` | the Night Carnival: sixty cards from six to the fifties, six people, five ends, for about one life in four (`pack.carnival`, `life.cv`, `data.carnival`). It is that life's long story: the main stories stay away. `CarnivalGate` has the one marked block that ties its two Gates to a dungeon type with the id `carnival`. Check: `carnival_story_check` |
| `Returns.luau`, `Events/Returns_Cards.luau` | the kid, the clerk and the empty chair (`pack.returns`) |
| `Carry.luau` | what of your life goes into a Gate with you, said at the door; and close ones, counted at home (`pack.carry`, `life.carry`; `Power.LIFE_EDGE` caps it) |
| `MemoryGates.luau`, `server/HunterLive/MemoryGates.luau` | who you saved stands inside a Gate (and comes along only if asked), who you walked away from waits at its exit, what each trade does that can be seen, and the cards that come home after (`pack.memoryGates`, `life.mg`; `Events/Gate_Cards`) |
| `Marks.luau`, `Events/Marks_Cards.luau`, `server/HunterLive/LifeMarks.luau`, `client/LifeMarks.luau` | words left on the city, for the next life too (`pack.marks`, `data.lifeMarks`) |

A life keeps them in `life.wy`, `life.ms`, `life.back`, `life.marks` and `life.marksOld`: plain data, and a save
without them loads. Tests: `life_choice_check`, `life_people_check`, `main_story_check`, `returns_check`,
`dull_years_check`. Only Studio can show: how the marks and your people look where they stand.

**Bonds** (`Games/BitLeveling/Bonds.luau`, `docs/STORY.md` "What a bond gives"): sizes are `B.GIFT`, the steps
`B.STEPS`, how fast a bond falls `B.REST` and `B.WEAR`. In a Gate they go through `BOND_EDGE` in
`server/HunterLive/Power.luau`; the move together and the step in front of a last blow are `together` and
`stepsIn` in `Dungeon.luau`. Check: `lune run tests/bonds_check`.

## The mod menu (what it is made of)

- **The door**: `server/Admin.luau` asks who may (Config.admin) on every press. `server/AdminTools/Guard`
  bounds what is sent, how often, and what is asked about first.
- **What it offers is data**: one line in `server/AdminTools/Actions.luau` plus one op makes a new action; the
  search, the pins and "again" know it by themselves. Ops are in `Presets`, `Fight`, `Gates`, `World`, `Checks`.
- **The screen**: `client/UI/AdminMenu` (only the rows in sight exist), `AdminIndex` (the search),
  `AdminLocal` (slow motion, the dummy's numbers, cutscenes), `AdminChecks` (numbers, the walk, the report).
- **What it gives stays** (the owner: "it doesnt always save if i make myself monarch or give yourself stuff with mod
  menu"): a preset, a Monarch, a class upgrade and a difficulty used to come off when the tester left, and the whole
  life went back with them to before the first press of that visit. Nothing does that any more. Only the button "Put my
  life back" undoes, for the life it's pressed in (`Snapshot` keeps one copy a life, in memory, never in a save).
  `life.tested` marks such a life; no board or record counts it. `S.testing` is nil unless a switch is on, and the
  switches end in `S.adminLeft`. After every press the save is asked for within seconds (`S.saveSoon`, `server/SaveMoves`:
  one save for many presses, seven seconds apart, tried again until it lands).
- **A place that saves nothing says so**: an unpublished place, or "Enable Studio Access to API Services" off
  (`server/init` `notSaved`, `client/UI/SaveNotice`, and under every press in the menu). Check of all of it:
  `tests/mod_saves_check` (`tests/saves_rig`: the real server on the real ProfileStore, over a DataStore that keeps text).
- **Tests**: `mod_menu_check` (door, search, screen; also with `phone`), `mod_tools_check` (the tools on the real server),
  `admin_check`, `admin_ui_check`. Pictures of it alone: `lune run tools/ui/mod_sheet`.
- A new part of the game wants a line in `Actions.WALK`, so the walk-through goes there.
- **The page "New"** (`server/AdminTools/Latest.luau`): what came last, each one press away, because each of
  these otherwise waits for its own age, year or luck: a story you play, somebody in the street with a "!",
  a card that glows, a district in chaos (uneasy, calm), a power to keep, day seven of the daily reward.
  What comes next goes there first; what has been in the game for a while moves to its own page.

## 20. A boss comes in, changes and falls (filmed scenes in a fight)

| What | Where |
| --- | --- |
| Which boss comes in which way, and every hold time | `Games/BitLeveling/BossEntrances.luau` (server and client read the same table) |
| The set a scene is built with | `client/BossSet.luau` (its header lists every tool) |
| The ways in: shared, and one boss's own | `client/BossStagings.luau`, `client/BossStagingsOwn.luau` |
| Beside a house the camera stays in the street (the owner: "house bugg too", "it happens if u woom in") | `client/PlayerCamera.luau` (`hiddenWall`): Roblox's own camera looks through whatever this device doesn't show, and `KitDresser` hides a house's plain block under its shaped model. So a wall of that kind is looked for by a ray of our own. Homes and businesses, whose server block nobody ever sees, have solid drawn walls (`HomeLook`, `PlaceLook`). A new kit that hides its blocks sets `KitHidden`, or the camera goes through it. | `camera_far_check` |
| Nobody in the street trips (the owner: "npcs also often trip and bug") | `server/HunterLive/Npcs.luau`: `Npcs.steady` (Hunter/Steady's states and upright box, for every person, guild member and monster) and `Npcs.keep` (the server moves them, also after a scene held them still: a player's computer would trip them again) |
| Which way a boss, a guardian or a monster stands: toward whoever comes in | `server/HunterLive/Npcs.luau`: `Npcs.face` (bodies are built looking down -Z, and Gates are walked down -Z), called in `Dungeon.luau` and `Events.luau`; `tests/boss_faces_check` |
| Phase changes; last blows and ways to fall | `client/BossPhases.luau`; `client/LastBlow.luau` |
| Playing, skipping, giving the camera back | `client/Cinematics.luau` (`bossIntro`, `midBoss`, `bossPhase`, `lastBlow`, `worldBoss`) |
| Scenes with you in them: a Gate cleared, failed, its doors closing, a rank and a class gained | `client/GateScenes.luau` |
| Scenes in the street: a Gate tears open, the old crowns rise, two Hunters face each other | `client/CityScenes.luau` (its header lists its tools; `tests/city_scenes_check`) |
| The fight held for it | `server/HunterLive/Dungeon.luau`: `hold`, `phaseScene`, `lastBlow`, `D.skipIntro` |

Hold times (`BossEntrances`):

- An entrance: `Entrances.seconds(way, seen, mid)`, 4 to 7 s; 1.5 s when everyone there has met it.
- A class trial's keeper: `Entrances.trials[tier]` is its way in, held for `Entrances.seconds` of it.
- A phase change: `PHASE` 3 s, `PHASE_SEEN` 1.1 s. Held for less than 1.8 s it is words alone.
- The last blow: `FALL` 3.75 s, nothing when seen.
- An island's boss: `ISLAND` 5.4 s (`islands` says which way).
- A world boss: about 6.5 s, up through the street. `Entrances.rise(k)` says how much of it is out of the
  ground, and the server (`WorldBoss.luau`) and every screen (`BossStagingsOwn` `S.street`) read the same
  sum on the server's clock. From more than `E.FAR` studs away it is a name and nothing else.

How a scene is made (the owner, 26 December: "make the boss cutscenes a lot better"): the camera moves
once per shot and never drifts; the boss's face, its size next to you and its name each get a shot; its
own people stand in it where it has any (`minion` in `BossScenes`; their models are asked for with the
Gate's, `D.kindsIn`); the last shot is over your own shoulder. To see one without Studio:
`tools/front/cine.luau` (its header has the names: a boss's id, `<boss>@phase:horns`,
`<boss>@last:mage`, `wb_<id>` for a world boss).

Rules every scene keeps, each with a test in `tests/boss_scenes_check` or section 9 of
`tests/boss_games_check`: nobody is hurt or moved while it runs; it ends where your camera is; a
party skips it by majority; nothing over an open menu; one at a time; less of everything on Low. If a
frame fails, the lens is lost, the boss goes, you fall, leave or get a new body, or the Gate ends,
the camera is yours within a second. A scene takes the room's size from rays and the named spots as
it plays, never from a table.

What stands and lies in a scene comes from `client/BossProps.luau`: a sword, a shield, a coat, a throne, a
book, a wall's stone, each put together of rods, wedges and rounded pieces and moved as one thing
(`C:sword(...)`, `C:put`, `C:throw`; `C:thing` for one of your own). Never a bare block or plate: the
census in `tests/boss_scenes_check plain` counts them, on Low too.

## 21. The Red Gate is a forest

A Red Gate (1 live Gate in 50, `HunterWork.RED`) looks like any other for three seconds. Then its light
turns, the way back is gone and the wall in front falls onto one open snow forest at night, 1.9 million
square studs, with no way out but the end of it. `HunterLive/RedForest.luau` is the play,
`RedForestLand.luau` the ground (built spread over frames, removed after), `client/RedForestView.luau`
the cold, the snow and the sounds, `WorldMoods.STAGES_RED` its light, `Scaling.RED_FOREST` every number.
A story's own Red Gates keep their written rooms.

- **Two ways to win**, one line on the screen: live through the clock (12 to 15 minutes by rank, a last
  stand in the final 90 seconds; pays 45%, no Red Hoard), or put down both the war-leader in the pale camp
  and the old bear in its den (the Red Hoard). When one falls the other comes for you, angrier.
- **Enemies**: two bands on every walking round, camps, dens and archers' decks. A group nobody is near has no body, only
  a place (`Group.pos`); it gets bodies at 185 studs and loses them at 265, 24 for one Hunter, five more for
  each other, 42 at most. Hunts come all night. A Hunter never goes long without seeing or hearing one.
- **The cold** runs down in 150 seconds away from a fire, slower while you move or fight, and never takes the
  last fifth of your Health. Ten campfires and a beacon; lighting one takes 1.2 seconds and throws back what is near.
- **No safe spot**: a deck, a rock, a cliff, the air or one fire gets you shot at or hunted.
- **Five lost Hunters** can be reached in time or not. Flags on the life: `redforest` (nights, a count),
  `redforest_both`, `redforest_survived`, `redforest_alone`, `redforest_saved` and `redforest_lost` (counts).
- **A dropped connection** has three minutes to be back; after that it is a fall, written only by the
  forest's own server. A server that closes or a forest that breaks costs nothing.
- **Testing**: `S.HunterLive.dungeons.red.skip(inst, "last" | "elf" | "bear" | "blizzard" | "out")` with
  `inst = S.HunterLive.dungeons.of(player)`. `tests/red_forest_check` walks it, `tests/red_hard_check` plays
  whole nights with measured Hunters and prints the table, `tests/red_gate_check` covers the odds and the hoard.

## 22. What else happens in a Gate

`HunterLive/DungeonTurns.luau`: the halls a Gate's goal leaves alone each get one TURN, so a run is a goal, two
to four turns and a boss found one way or another. Thirteen of them (`Turns.DEFS`, seven open to E-rank, all by B):
mana kegs to run into, runaway lights, ones still stone, the gilded one, a burst for three quick kills, a gong
that stops the hall, a champion's duel, a bounty on a clock, a chest that isn't, a roof that falls on them too, a
hand through the wall,
two bound together, a chained beast that fights for you. None waits, none holds a hall shut, none is ever a
penalty. A Hunter never gets one of the last five (`life.hw.gateTurns`), nor twice in one Gate. A boss's room
has kegs or a gong about one time in three, and the boss is found hurt, asleep or with two elites in three
runs of five (`Turns.MOODS`). Not in a first Gate, a story's, a trial's, a Red Gate or a Double Dungeon. The mod
menu's "Go straight inside" picks one ("In the halls"); tests: `D.forceTurn`, `tests/gate_turns_check`.

**Never a Gate without one** (E to B; one in fifty at A): the goal holds 40% of the halls
(`DungeonGoals.TUNE.share`), an ambush, a surge, a collapse or a corridor gives way when a Gate has fewer free
halls than `Turns.TUNE.least`, and if there is still none the goal gives up its last hall. Whoever changes
`DungeonBuilder.HALLS` or the events should count again (`tests/gate_turns_check boss` opens five Gates).

**What only this place does** (`HunterLive/DungeonOwn.luau`): every one of the 67 kinds of place has one thing no
other has, with its own name, line and look, in one hall of nearly every run (with two or more
free halls always, with one in seven of ten). Sixteen ways of working under them (`Own.HOW`): something on rails you call,
a shake that drops things, a light that mends you, pods, a mouth under the floor, a gust, a blow the walls give
back, the fallen who get up for you, one picked out in the light, a beat in the floor, a wheel of three spins, a
bell that holds everyone but you. Each one wounds what is in the hall by a share of its Health, so it helps the
weakest Hunter as much as the strongest (`Own.TUNE`). Four of them can be in a boss's room (`Own.BOSS`).

**Six kinds of place added on 24 December**, each a theme file in `HunterLive/Themes`, a boss, a mid boss and one
of the ways above: the fair (E, D), the night school (E to C), the ship that didn't sink (D to B), the empty
opera house (C to A), the night observatory (B to S) and the glass of hours (A, S). A new kind needs: the
theme file, a line in `DungeonPlaces`, `PlaceKin.LIKE` (which older kind lends it its small tables), its bosses in
`BossLooks`, `BossBook`, `EncounterScore`, and its own thing in `DungeonOwn`; `tests/gate_turns_check own` and
`tests/dungeon_types_check` say what is missing.

**What stands out on their floors** (`HunterLive/DungeonStands.luau`): in those six, two or three great things of the
place's own stand in the open (a carousel, rows of desks, a fallen mast in its rigging, a grand piano, a telescope, a
broken hourglass) as cover you can walk round on every side that isn't a wall. The middle stays clear from door to
door, a boss's room keeps more, and their parts come out of the room's budget. Another kind of place gets some by a
list of pieces in `KIND`; `tests/dungeon_build_check <theme>` says when one is in the way.
`tests/dungeon_types_check places a,b` checks only the kinds you name. `tests/play_pace_check layouts` walks one Gate of
each of the 13 layouts from the way in to the way out, opens every chest, and leaves through the light;
`tests/dungeon_floor_check` says when a foe, a chest or the way out stands where nobody can walk.
The twelve commonest kinds have theirs in `HunterLive/DungeonStandsCommon.luau` (crystals as tall as a house, a great
toadstool, a ribcage, a chief's tent...), and since 28 December every other kind has two or three as well:
`DungeonStandsRest` (E to C: a blade half made on the anvil, a stall with its wares out, a clam with its pearl) and
`DungeonStandsHigh` (B and up: a giant's boot, a door that stands alone, a king's stone head). There a piece is only its
drawing, with a short pen (`p.s` solid, `p.d` to look at, `p.l` a light): how big it is is measured from it. See them all,
two places to a picture: `lune run tools/blender/world_shots.luau -- out.json stands forge,toybox`.

**Cloth and pools on the floors** (`DungeonBuilder`: `Builder:rug`, `:runner`, `:pool`, `layRugs`): no bare sheet of one
color. A rug has a hem, a worn field and a pattern (at most five in a hall, none half under another, before a stall, before
what stands out on the floor, or on the way to the next door); a runner has its hem and bands across it; a pool has a shore.
A market hall has one of its stands (a well, a stall, a cart) in its middle (`Stands.MIDDLE`). Hazard marks and seals keep
their own plain color: they are read, not looked at. Test: `tests/dungeon_cloth_check`.

**A hall that goes somewhere** (`HunterLive/DungeonRide.luau`, `client/DungeonRide.luau`, 28 December): in some Gates one
hall is a ride. You step on, press nothing, and it leaves: a mine cart, a train, a barge, a sled, a wagon, a slag cart, a
raft of rock, a belt (`Ride.KIND` says which place has which). Half way there is a fork, and whoever stands to the left or
the right chooses the way; low beams are jumped, foes board from both sides. The hall itself never moves, the walls do, on
each screen. It arrives whoever leaves, falls or loses the connection. Tests: `D.forceRide`, `tests/dungeon_ride_check`.

**Two doors that tell the truth** (`HunterLive/DungeonForks.luau`): where a Gate forks, each door has its sign (short and
hard with the better chest, long and calm), and what is behind it is what it says. `tests/dungeon_fork_check`.

**Holes in the floor, and stairs** (`HunterLive/DungeonDrops.luau`): one raid Gate in four has holes, never at E-rank, never
in a life's first ten Gates (`Drops.may`, `Drops.CHANCE`; they are to stay something special). Such a hall has one or two great holes with a lit rim and
a kerb. Whatever you knock over the edge is gone and counts as yours (XP, the day's kills, one less to go). A strong one, or
one two ranks above you, climbs out a sixth of its Health the worse, at most once in six seconds. A Hunter who falls stands
where they last stood; nobody sees the end of a life for it. The middle stays clear. `Drops.guide` wraps `MonsterAI.steer`, `Pack.way` and `Npcs.aiCtx.move`
from outside, so foes and the party's own walk round a hole (their circles don't do for something long), and a pack begins none of its straight runs over one (`Drops.mayRun`). Halls in a row
lie on different heights now, with a wide stair between. Neither rides nor holes in a first Gate, a Red Gate, a Double
Dungeon, a break or a practice Gate. Tests: `D.forceDrop`, `tests/dungeon_drop_check`, `tests/dungeon_drop_pack_check`.

**The big ones among what only a place does** (`HunterLive/DungeonOwnMore.luau`, `client/DungeonOwnFx.luau`): a clock whose
hands sweep the hall, a tide that runs its length past lit stones, bouncy things that throw you, and what swings on a
chain. They hit foes and Hunters alike, and take seven tenths of a foe's Health at the most (`TUNE.cap`): the rest is
yours. The clock and the swing get the hall with the widest open floor (`Own.open`).

**Three lucky coins** (`HunterLive/DungeonCoins.luau`, every raid Gate but red, double, story, trial and practice ones):
three halls have a coin as big as a shield, up on the high ground or behind one of the stands, never within ten studs of
the middle line. Walk into it: everybody in the Gate is mended a little and it rings, each higher than the last
(`client/DungeonOwnFx`: "coin" turns it, "got" rings). All of them bring a chest down where the last one was. A line at
the first and at the last, "2 / 3" over the spot in between. A small chime comes from each while it is there. `tests/dungeon_coins_check` looks at where they lie in every
kind of place, and plays it.

**What you see before you have it** (`HunterLive/DungeonLast.luau`): a hall that will leave a chest has it hanging over the
middle from the start, shut; the last foe down and it comes down with a bang. As many as before, and the last hall before
a boss always has one. In that hall something hits the boss's door from the other side, faster as the hall empties, and
they all look round at it; when it is quiet a row of old fires lights up to that door. `tests/dungeon_last_check`.

**No two halls alike** (`DungeonBuilder.GROUNDS`, in planTerrain): a court, a maze's room and a tower's floor are half of
all halls from E to B, and each kind was the same room every time (60 in 100 halls at E had the shape of the one before).
Five ways to stand one up, in turn through a Gate, each Gate starting somewhere else. E-rank Gates can have a hoard, D-rank
ones a caged Hunter and a wellspring. A floor trap shows from the start: an iron grate with a glow in its slits
(`TrapGrate`, `D.trapSpots`).

**The one thing you remember** (`HunterLive/DungeonShow.luau` says when, `client/DungeonShow.luau` draws and sounds it).
The six layouts met most have one each, from E-rank up: a branch a stone door on two weights, a maze a stone that rolls
through, a hub a stone face that lets go of its door, a field a falling star, a descent a floor that sinks as you fight, a
line of halls a flood. Where it doesn't suit the place it is another of them (`Show.DRY`: no water in a forge). One Hunter
alone can do each: a crate in a groove, or whatever falls there, is a weight too; the door can be lifted by hand after a
while (12% of your Health) and gives way by itself at last. Whatever catches you takes a capped share of your Health and never
the last of it (`most`). Not in a story's Gate, a trial, a Red Gate, a Double Dungeon or the first Gate. Tests:
`D.forceShow`, `tests/dungeon_show_check` (`alone`: one Hunter, five ways through every such door), and the walk in
`play_pace_check layouts`. `inst.show` is the one a Gate has.

**Wide bosses** (`HunterLive/Footing.luau`): a boss's root is as big as its body (where it is hit), so it no longer bumps
into walls with it: a round post under its middle does, never wider than 11 studs, made for whatever is measured too wide,
no list of names. It keeps off the walls, lets a Hunter it has held up for a moment past, and its own blow is measured from
the front of its body (65 of 355 stood against you and could never swing). `tests/wide_boss_check` stands every
one in its own room (`boss a,b say`: only those, and what they lean into). A place whose boss is as wide as a house can ask
for slimmer great pillars in its room (`greatPillar`, Themes/slime).

**What helps in the Red Gate** (`Scaling.RED_FOREST.ease`, by difficulty, nothing on Extreme): a longer hush and a horn
from the side a hunt comes from, more time between hunts, a fire that mends whoever nothing has hit for four seconds,
and Health back for everyone round a dead campfire the first time it is lit. More Hunters means more in a hunt (`head`), and
what stands out by rank is evened with the time between hunts and an elf's own blow (`gap`, `even`: a harder difficulty never
has the softer blow). `tests/red_hard_check` holds what a difficulty should let through (`table kept`: only that); `RED_EASE` tries other numbers.

### Powers: a pick of three, for this Gate only (Dec 27)

On the way in and between its halls a Gate puts three cards up and you take one; they are gone when you leave.
`Hunter/GatePowers.luau` is the whole list (32 powers of 7 kinds: storm, fire, frost, shade, light, stone, and the deals,
which give a lot and take something), with their words, their three steps and how many a Gate gives by rank
(`P.MOST` 2, 3, 3, 4, 4, 5). Two of a kind are a pair: both a step stronger.
- Server: `server/HunterLive/GatePowers.luau`. The hall waits while you read (9 s at most), a pick left lying is made for
  you after 45 s. On Hard and Extreme the boss answers with a little more Health for each. A Red Gate gives none; the
  first Gate of a life asks nothing at the door.
- Client: `UI/PowerPick.luau` (cards, the row of what you have, 1/2/3, the cross on a pad, a button on a phone in a fight)
  and `PowerFx.luau` (what each looks and sounds like).
- Tests: `gate_powers_check` (every power does what its card says), `gate_powers_run wait|run|deals|first` (a real Gate),
  `power_fx_check` (drawn, heard, nothing left, no blocks); `tools/vfx/power_sheet.luau` draws them.

## 23. The pace: from one fight to the next

What a player waits for, walks through or presses for nothing, and the tests that keep it short.

- **From the title to a fight: three presses.** CONTINUE, then NEXT GOAL on the life screen when it is a Gate
  (`action = "nextGate"`, `Opening.luau`; the App asks the server's `hwWalk` with `to = "gate"`): you are put down
  in front of one you can go into. Walk up and go in: alone in the server the press itself takes you in, and the
  door says the Gate's rank, danger and owner first. With somebody else there it asks who comes along.
- **NEXT GATE** (`HunterLive/NextGate.luau`): a cleared Gate leads straight into another that stands open in the city
  and that the roster lets you into, of your rank or one under. When none is, the Association posts one. Never a Red
  Gate or a Double Dungeon. In a raid the leader's press takes whoever has said yes, by their own press; nobody else is
  moved. The taxi has "The nearest Gate" too, and so does the map's button. EXIT comes out where you went in.
- **TWO WAYS ON** (30 December). It leads to two of them: two doors beside EXIT, each with a sculpture and a board, and
  the same two as cards on the results. Fifteen kinds (`shared/Hunter/WaysOn.luau`: words, pay, danger, and which two:
  never the pair before, never the kind just walked, never two that pay the same; one of the two is a kind they have
  never seen as long as there is one; what the Hunter needs comes more often, and after three Gates with nobody in them
  one of the two has somebody in it). What the board says is really in there (`HunterLive/DungeonWays.luau`: veins, a
  cage with somebody of their own life, a rival's race, a clock, few monsters and a sleeper ...), its sign stands inside
  the way in (`Hunter/WayShapes.luau`), one line opens it, the corner of the screen keeps count, and its pay lies in a
  chest of its own beside the boss's. Too late (the race, the clock) pays a third. A new kind: a row in `DEFS` and
  `TABLE`, a shape, and its branch in `DungeonWays`; `tests/ways_on_check` then asks for the rest. The cards are
  `client/UI/WayCards.luau`: only for whoever picks (a follower has the one button). The two doors stand equally far
  from EXIT on clear floor, whatever the hall holds, so only one of them asks at a time (`W.spots`); within 14 studs a
  board and the word EXIT go (`NearBoard`, `client/WayMark.luau`), as the prompt says the name, the rank and the pay.
  A cage, a vault or a sleeper is promised, so no fork, ride, rest hall or short layout may take its hall
  (`DungeonBuilder.LOSES`; the plan half of `ways_on_check` counts 2,808 plans). A Gate walked up to
  in the city is as it was. Only one Gate to be had: one light at the EXIT, as before.
- **Each move has its Gate** (30 December; the owner's players had all five moves after two Gates). Gate 1 opens E, Gate
  2 R, Gate 4 T, Gate 6 G (`Abilities.slotGate`): one line as the first hall falls, a stone one to try it on, and a hall
  made for that move in the same Gate (`HunterLive/DungeonLesson.luau`). A Gate of two halls needs both for that, so it has no goal, hoard or ride then
  (`Lesson.busy`); a hall that found no room is owed to the next Gate (`life.gw.slotHall`, letters: "ER"). Or by level, for whoever lives on the life
  screens (`slotLevel`: 6, 10, 15, 20). What a Hunter had open stays open (`Progress.openSlot`). XP is slower at
  E, D and C (`Progression.XP`): what falls pays most of it, so levels come as you fight. An hour is about level 34, and
  levels 2 to 70 each bring something (`Milestones.GEAR`). In a Gate a monster pays by the Gate's rank at the most
  (`m.gateRank`): an A-rank name at the end of an E Gate once gave five levels. An E-rank Gate is two halls and a boss
  (`DungeonBuilder.HALLS`), so D-rank comes at minute 15 to 16. A fork, a hub, a field, a shaft or a loop needs three or four halls
  (`DungeonBuilder.LEAST`): none comes up by chance at E, and one asked for by name gets its halls. A carried Hunter's
  XP is never as much as the same thing pays at their own rank (`Progression.carried`). Whoever makes a C-rank Gate shorter or longer moves all
  of this: run `play_pace_check tour 3 11 13`, put the seconds into `first_hour_check` and look again.
  A new Hunter's first two results show the grade, what they got and the two ways on, and nothing else.
- **A hall of your own class** (31 December; `HunterLive/DungeonMine.luau`, numbers and words in `Mine.OF`). Until then nothing in the
  first five Gates knew which class you had picked: the same moves opened, the same halls came. Now the third Gate's first hall falls
  to what only your class does, and it comes again now and then (`Mine.AGAIN`: four Gates apart at the least). The table is in
  `docs/EARLY_MID.md`, section 4. `HunterLive/Ways` tells the Gate what a Hunter did (`did`: a string's end, a blow from behind, a weak
  spot, a Tanker's blow), `Dungeon.noteWay` and `noteCast` hand it to the hall. The life remembers it (`life.gw.mineHall`, `mineOf`); a
  third Gate without two free halls gives it to the next one. That Gate has no goal, vault or ride (`plain`, as for a new move), and
  "The One That Got Away" takes the hall behind it (`GotAway.hallFor` leaves a class's hall alone). Whoever a Healer gets back on their
  feet joins the party there and then (`D.joinAlly`), if it has room. A new class or subclass: a row in `Mine.OF` and `ORDER`, its
  branch in `Mine.install`, and `tests/class_hall_check` asks for the rest. Seen with `HALL=mage FPS=4 lune run tools/ingame/play class_hall DIR`.
- **In a Gate**: 3 seconds before the first hall (`Dungeon.TUNING.ENTRY_WAIT`), a quarter of one as you walk
  into the next (`APPROACH_WAIT`; none at a boss's door, whose entrance follows), and a 1.6 times run (`RUSH`) for up
  to 7 seconds after a cleared hall, over as a hall wakes, and for 2 seconds after a boss's entrance (`CHARGE`).
- **A run of kills** (`HunterLive/KillRun.luau`): one after another within 6 seconds and you run faster; 20 in a
  row leave one crystal, once in a Gate for each Hunter. The count is on the character ("KillRun").
- **The first hour**: D-rank after 3 Gates won, C after 9, B after 22 (`Spec.luau` `reassess`; A and S stay a
  matter of luck), always said ahead by NEXT GOAL. Every one of levels 2 to 70 brings something (`Milestones.luau`).
- **The middle of the road** (28 December; the owner: "betyee midgame experiences"). A new rank is new monsters:
  `DungeonBuilder.monstersFor` fills a place with the rank's own kinds and one from the rank below for every
  three of them (`OLD_KIN`; at S one for one), and `Scaling.HALL` keeps a hall as long and as hard as it was;
  guardians and bosses take it off again (`Dungeon.hallOf`). Two C-rank Gates in five have a guardian halfway
  (`MID_C`), "Something follows" starts at C, and a guardian is as strong as its Gate, not as its body.
  The rank-up card says what the rank opens (`Hunter/RankNews.luau`: only true things, each with where it
  lives). Levels 18 to 55 bring gear, four of them from the class's own set (`Milestones.GEAR`, `wearFor`).
  NEXT GOAL says what else there is, one at a time, once in reach: a waiting Journal reward, the better
  licences, a sponsor, a legendary weapon, jobs (`Opening.midGoal`).
- **Somebody tells you about a place** (31 December; `Games/BitLeveling/RoadOut.luau`, `HunterLive/RoadOut.luau`). Between
  D-rank and B-rank one of the life's own people walks up in the street and tells of a land they have never seen: the
  Shattered Sky and Jeju from D, the steppe and Kettlehorn from C, five Gates apart, the first of them by the sixth Gate
  at the latest (`R.BY`, `lifeStreet.first`: before anybody of a main story). One press goes there, NEXT GOAL
  says it too, and the first job done there counts as a Gate won. A new land: a row in `R.LIST` (when, who, the words,
  the flag its first job leaves). `tests/road_out_check` holds it.
- **No kind of Gate twice in twenty** (`HunterWorld.KINDS_KEPT`): NEXT GATE looks for one the Hunter has not been in
  lately, and opens one if none stands there. Gates that open by themselves still look at the last four only.
- **Something to want** (`Milestones.WANTS`): over the level bar of the results stands the next big thing on the road and
  its level ("Level 20: a beast to ride"), where the XP to the next level stood; the bar says that. A new big gift: a
  row there, 20 letters at the most (`first_hour_check` sees that the thing is real).
- **NEXT GOAL from C-rank to B-rank** says the next rank one time in three and in the last three Gates; between them the
  Association's jobs, licenses, a sponsor, the Journal (`Opening.midGoal`; a tap opens the board or the Journal:
  `actions.openJobs`, server `hwWalk` with `to = "jobs"`).
- **The family's place in a year** (`LifeStory.LS.HOME`): with the Night Carnival, the Shattered Sky and the school's short
  stories in the same years, one of the family's cards stood in line and none came in six years of ten between sixteen
  and eighteen. Two years after the last one (four from twenty-two on) one of theirs goes before whatever can wait, and
  on top of what the year holds when a long story has a card in it. `tests/tales_check`, `tests/skip_childhood_check`.
- **Ten minutes at a time**: `tests/mid_road_check [life]` plays the road from birth to B-rank and prints what is new in
  every ten minutes (places, foes, moves, choices, people, things to want); none may pass without three of the first
  five, or without a choice, a person and a thing to want. Run it after any change to ranks, ways, goals or the cards of these years.
- **A year on the life screens** gives a licensed Hunter a little Hunter XP, by rank, up to level 30
  (`Progression.XP.year`, `HunterLive/Progress.year`), so somebody who rarely walks into a Gate gets their moves.
- Checks: `tests/mid_goal_check`, `tests/field_year_check`, `tests/dungeon_scale_check`, `tests/scale_fixed_check mids`.
- `tests/play_pace_check` walks and fights a Gate at a player's own speed (`boss 3` prints what a boss does, ten
  seconds at a time; `year` counts the life side's presses), `tests/next_gate_check` goes from one Gate to the
  next, `tests/ways_on_check` into every kind of way on, `tests/move_gates_check` through the Gates that open a move, `tests/first_fight_check` from the title to a fight, `tests/first_hour_check` plays a new life's first hour
  (a person's reading speed is a model), `tests/kill_run_check` the run.

## 24. Every monster, boss and ride is a model of its own

All of them are drawn in headless Blender by `tools/blender/mk_*.py` and travel inside the place as data
(`Hunter/MonsterPack`, generated: never edit or merge it by hand, run the packer again).

The clothes in full, the monsters and the effects' pictures (17.6 MB) aren't sent before the game starts: in a
running game `server/ModelParts` keeps them and each client asks for what it meets (`Hunter/PackParts`). The files
stay in `src/shared/Hunter`. `MODELS=asked` before a test makes it ask too, `MODELS=lost` lets nothing come.
`tests/model_parts_check`.

- **A kind's design** is one function in a family's file (`mk_fam_*.py`, `@design("grey_wolf")`), put together from
  bodies (`mk_bodies`), heads (`mk_heads`), clothes and armour (`mk_wear`) and gear (`mk_gear`). Bosses are in
  `mk_fam_boss1` to `boss6` (`tb_` a place's own, `mid_` the ones halfway, `wb_` the world bosses, `ws_` and `hc_` the
  stories'), rides and mounts in `mk_fam_rides`. A piece with `phase=2` shows from a boss's second half on.
- **Look at it**: `python mk_view.py goblin out.png`; every kind on one sheet: `python mk_all.py out.jpg`.
- **Pack it**: `python mk_kinds.py pack` (only what changed is done again; `MK_CACHE` is where it remembers).
- **In the game** `Hunter/MonsterKit` builds the joints and about twenty plain blocks on the server. No player ever
  sees those blocks: as soon as one comes, the client lays Roblox's own shapes over its joints (below), the nearest
  monster first, a few a frame. The meshes take their place in one frame when they are made (3 milliseconds a frame).
  The joints are the same Motor6Ds as ever, so `client/MonsterAnim`, `MonsterMoves` and `ColossusAnim` move them.
- **Without meshes** (the place may not build them, they are late, one kind fails, far off, on Low):
  `Hunter/MonsterSolids` lays balls, rods, wedges and blocks fitted to the real model, in its colours. The lists are
  in `Hunter/MonsterSolidPack` (generated, one page is read when a kind on it is first met). Each design has one
  list, what counts most first: near all of it (a kind about 45 shapes, a boss up to 150), from afar its first part
  with few balls, on a weak device all of it with few balls (`WAYS`). A place that refuses meshes says so once.
- **Fit them again** after a design changes, and pack its mesh too (both, or the two look like different monsters):
  `python mk_solids.py fit new.pkl [ids]` (one core, about two seconds a design), `python mk_solids.py write new.pkl`
  (into the pack; the others stay as they are), `python mk_solids.py sheet out.png ids` (mesh, near, first part, from
  afar, side by side: look at it). The fitter is `fit_solids.py` and `fit_solids.c`; `mk_solids.settle` then closes
  gaps in legs, gives a bare joint a shape and puts eyes on the skin. Bent things (an arch, tusks, a ram's horns)
  come out as rods since the Bell Eater was fitted; horns like that cost a small beast some of its 45 shapes, so
  count its hooves.
- **What a Hunter calls up** (wolves, a bear, a stag, hawks, knights, golems, a host): `client/CalledBodies`. `KINDS` says
  whose models a kind wears, how tall it is, how it comes, strikes and leaves; `MOVES` which move calls which. The bodies
  are the same shapes on the same joints in the move's colours, moved by `client/MonsterAnim`; `client/SkillFx` (the old
  constructs and hosts) and `client/PlayFx` (`called`: packs, hawks, the bear that slams, wolves that draw foes off)
  stand them up, tell them where to go and when to bite. Twelve of them as the game shows them:
  `docs/images/called_creatures.jpg`. Test: `called_bodies_check` (`-- --table`: every body).
- **Rides**: `Hunter/Rides` says which design a gear is (`MODELS`), which a summoner's beast is (`BEASTS`) and how each
  is sat in (`SEAT`); `client/RideModels` shows it under the rider, rolls its wheels and puts it away in a
  Gate, at home and in a fight. The server only sets the character's `RideId` or `Mounted`.
- **Every class's own beasts, and who flies** (the owner: "make flight only available fir mage and others use mounts"):
  only a Mage flies (`Ladder.FLY_CLASS`, from Level 250 or S+). Everybody else calls their class's own saddled beast
  with V: `Rides.CLASS` (the first at `FIRST` 20, the great one at `GREAT` 250), modelled in
  `tools/blender/mk_fam_mounts.py`. Which one, when it has room, on and off: `server/HunterLive/Upgrades` (`beastOf`,
  `noBeast`, `callBeast`); its pace and leap: `citySpeedOf` and `PW.jump` in `init`. It leaps where its Hunter would
  jump, and any blow or skill gets its rider off first. Pictures: `lune run tools/front/riders -- DIR`, then
  `front_shots.py`. Test: `own_beast_check`.
- **How a beast runs**: `client/BeastGait` (its feet stay where they stand, its back bends, its paws never go into the
  ground); the rider sits where `Rides.SEAT` says and goes up and down with it. `ride_seat_check <beast>` measures all
  of that: run it for every beast after changing a model. The Mounts window: `server/HunterLive/Stable`, `UI/StableUI`.
- **On a beast's back**: `server/HunterLive/Saddle` (rules) and `client/Saddle` (wind, the charge's impact, the prompt),
  numbers in `Rides.GALLOP`, `CHARGE`, `BEHIND`. The long gallop is the character's `Gallop`; the sprint key only spurs
  it on (a beast has no sprint of its own any more, its top is the same 96). A blow from the saddle at a run is a
  charge first. A friend or crew mate behind: the character's `Behind` (whose) and the rider's `Carries`; the two bodies are
  one assembly, so whatever takes the rider away puts the friend down where they last were (`Saddle.LEAP`). A beast
  runs in from behind when it's called and runs on by itself when it's left at a run (`RideModels.RUN_IN`, `RUN_ON`).
  Tests: `saddle_check`, `ride_models_check`. Picture: `lune run tools/front/riders -- DIR gallop fighter behind`.
- **Tails**: `client/TailMotion`, one spring a piece, one kind of tail per animal (`KINDS`); the mounts' kinds are in
  `RideModels.TAILS`, the monsters' in `MonsterAnim` (`TAIL_KIND`, by family). Test: `tail_check`.
- **An island's ground, shaped** (the owner: "and also improve jeju"): the server still lays level blocks (what you stand
  on); `client/IslandSkin` hides them and draws one skin a tile from them (`Hunter/LandSkin`: cliffs, turf, trees, roofs,
  foam, azaleas, the crater's rim), full near by and light far off. No editable meshes on a device: the blocks stay. A new
  kind of wild thing: a letter in `LandSkin.WILD`, its shape in `LandSkin.tile`, its name in `WILD` of
  `tools/blender/world_shots.py`. The root's `Snow` whitens it. Test: `island_skin_check jeju|saltwind`. To see it:
  `tools/blender/island_shots.luau`, then `world_shots.py`. The falls: `client/Waterfalls` (`waterfall_check`).
- **A quiet day on Jeju**: `server/HunterLive/IslandDay` (the island goes up when the first one asks for a boat and comes down
  five minutes after the last one left, or when an arc nears), its courses, pay, stamps and people in
  `Games/BitLeveling/IslandArcs` (`I.DAY`), the racer's screen in `client/IslandDayView`. Saltwind could have the same: give
  it a table there. Tests: `island_day_check` (server), `island_day_view_check` (screen).
- **Flight**: `client/Movement` moves the body, `Locomotion` poses it (`hover`, `cruise`, `soar`, `halt`), `SkyEdge` is the
  wind at the edge of the sky. A place built after the city MUST be handed to `CityLife.addPlaces`: without it no
  player's computer knows it, and the wind drags every flyer away from it (that was the Saltwind bug). `FarSight` asks for
  the map ahead of whoever is fast. Test: `flight_check`. Picture: `lune run tools/front/flyers -- DIR`.
- **Tests**: `monster_models_check` (every kind has a design, budgets, whole in blocks, no two outlines alike, a second
  half that shows), `monster_solids_check` (every one of them without meshes: enough shapes, no big plain box, its
  mesh's outline and colours, every limb; `-- --table` for the numbers, `-- only=goblin,slime`), `monster_wear_check`
  (what a player sees frame by frame: meshes refused, late, failing, walking away, a second half, a death),
  `monster_anim_check`, `colossi_check`, `ride_models_check`, `rides_check`.

### The Z mode's quest (29 December)

The owner: "Also z mode make it unlockable with a small quest".
- An S-rank's form **sleeps** at first. `Hunter/Forms.QUEST` has three steps, in order: eight strings of blows, one
  thing the class is good at, and a boss (or guardian) at half its Health. `Forms.quest(life, class)` says where a
  life is in it; nil: awake.
- `server/HunterLive/Forms` counts (`did`), only in fights with monsters, never in the ring. The last step wakes it
  in the middle of that boss's fight, after its change of phase, with the gauge full.
- Kept with the life as `life.hlForm = { at, k, class }` or `{ open = true }`. A life from before this starts at step
  one. Growing (S+, SS+, a crown) never asks again.
- Shown at the Z slot (attribute `FormQuest`, `UI/FormSlot`), on the goal strip (`Opening.nextGoal`, id `form`), in
  one notice at S-rank and one fight line a step. `FormTier` is on every S-rank, asleep or not: the crowns' auras and
  the street use it.
- Mod menu: New > "The Z mode's quest": from the start, only the boss, awake. Tests: `tests/form_quest_check`.

### The Z modes: a suit and an aura for every form (29 December)

The owner: "improve the modes right now z modes look bery mediocre".
- **A suit each, 25 of them** (`form_<class>` for S to S++, `form_<monarch>` for each Monarch), drawn in
  `tools/blender/mk_fam_forms.py`, `mk_fam_forms2.py` and `mk_fam_forms3.py`, packed with the monsters
  (`MonsterPack`, `MonsterSolidPack`). Each upgrade adds pieces (`rank`), and MonsterKit's `body(..., rank)`
  builds only those. `MK_FORM_BODY=1` puts a dummy inside while you look at a design; never set it when packing.
- **`client/FormSuit`** wears one: `on(ch, id, {rank, arrive, landed})` flies the pieces in and closes them on
  the limbs, `open` spreads the wings, `off` breaks it up. Wings fold back at a run and beat in the air
  (`MOVE`), tails lift. Whatever the outfit has that would stick through it steps aside (`HIDE`, `GarbClear`)
  and comes back. It fades with its Hunter, hides while a filmed scene shows a double, and the double
  (`Actors.double`) wears it too.
- **`client/FormAura`** burns behind the body: seven kinds (`KIND`, by the look's `rise`), Roblox's own
  pictures only, a light, and a stroke now and then. Settings > Auras off means none; on Low only your own.
- `client/FormFx` runs the coming: gather, the suit piece by piece with a sound and a spark each, the burst,
  and your form's name once.
- Tests: `form_suit_check` (all 24 at every rank), `form_check`, `reign_looks_check`. Pictures:
  `tools/vfx/form_sheet.luau` (effects), `tools/front/forms.luau` with `tools/blender/front_shots.py` (on real
  Hunters, real meshes).

### The Arch Monarch and the two films (29 December)

- The mode: `docs/MONARCHS.md`, "The Arch Monarch". The two films it and the lava arc start with: the owner's own
  words in `docs/films/SIX_WINGS.txt` and `docs/films/VOLCANO.txt`.
- **What the mode is made of on the screen** (30 and 31 December): `client/ArchFx` has the wings (`Core`: how they
  lift, fold and draw in where a room is small or the camera close), the moves (`Acts`) and what answers them (`Realm`:
  the coming, the ring of six at their feet, what they tread on, the wheel over them, the bud, a wing's strike with
  each blow). `client/FormFx` and `FormSuit` stand back for it: pale light instead of the crown's colors (`FormFx.SIX`),
  no fire round the body, the crown's armor without its own wings, tails and wheel (`plain`). The dusk is
  `WorldMoods.wings`: light and color only, never the clock (the sky must not move).
  **Whoever wears them stays in sight:** the coming has one dim lamp and no pillar of light (six come down already);
  what stands in the view parts (`Core`, `X.keep`), feathers and armor clear within 8 studs of the lens. Sand is dust in
  the air with small grains in it: a grain never grows with the storm (`G` in `Acts.storm`), or it looks like a boulder.
  A kit that is given up while it is still being made (its Hunter goes through a Gate) stops there (`Kit.stop`).
- **To look at it:** `lune run tools/ingame/play arch_city DIR` (also `arch_hall`, `arch_isle`, `arch_room`), then
  `tools/ingame/sheet.sh DIR 20,36,60 OUT.jpg 3 640`. Its rules: `tests/arch_check`; its looks: `tests/arch_look_check`.
- **Who raises Kettlehorn** is never the player: it is Korvane, the Waker, a huge man out of THE SYSTEM (`Films/Waker`: one list of blocks, as meshes
  in the films, as the plain blocks where no mesh can be made, and as Parts for `KettlehornFilm`'s short crossing). `Films/Volcano/Man` moves him;
  the player's own body stands on the rock behind him and only watches, and the film still ends with them standing where the server puts them.
- **`client/Films`** plays a film made only by code: `Films.play("sixwings" | "volcano", opts)`. A film is a
  function of the second (`Films/SixWings`, `Films/Volcano`) that asks a kit for shapes, so any moment can be drawn
  alone. The kit in the game is `Films/Kit.luau` (every shape is made once as a mesh and copied; what can't be made
  is stood in for); the one for pictures is `tools/films/previewkit.luau`. Three amounts of detail, picked from how
  the computer is doing. `Cinematics.film(name)` plays one in the middle of the game: HUD away, world held, any key
  after two seconds ends it, everything back as it was. Its sounds: `Films/Sound.luau`.
- **A place of its own** with nothing but the two films: `rojo build games/Films.project.json -o Films.rbxl`
  (G six wings, V volcano, 1 2 3 the detail, X stop).
- Pictures and videos: `lune run tools/films/shoot -- SixWings DIR 0-18.5/2`, then `node tools/films/draw.js DIR`.
- **Anything that carries a Hunter** (a leap, a dash, a dive) ends with `T.land(c, dest, dir)` (`Plays.luau`), never with
  a `PivotTo` of its own: `Hunter/FoeBody.beside` finds the free place beside a big body, so nobody lands inside a boss.
- **A test that compares with the server's times uses `env.now()`**, never `os.clock()`: that one is how long the
  machine has been on, and a whole form was once measured with a single key because of it.
- Tests: `tests/films_check -- sixwings|volcano --sums` (no gap, no jump, never more pieces than allowed, the
  player always in the picture), `--stage` (the real kit on a stand-in client).

## 25. How a weapon is held

The owner: "Make sure the weapons are held properly aswell all weapons spears swordsetc". A weapon used to
stand straight out of a hanging hand like a stick. Now every family has a way it is carried when nobody
fights, and three kinds of people use the same tables.

| Way | Who | Standing | Running |
| --- | --- | --- | --- |
| `low`, `pair` | swords, axes, maces, pairs of blades | at the side, the tip just off the floor | trails behind |
| `shoulder` | greatswords, hammers, scythes, war clubs | on the right shoulder | stays there; trails in a sprint |
| `plant`, `phalanx` | spears, halberds, staffs | upright, the butt on the floor | level at the side |
| `couch` | lances | upright in the fist | couched, the point ahead |
| `bow` | bows | in the left hand, the string to the body | the same, lower |
| `rifle`, `point`, `held`, `shield`, `arms`, `small`, `fists` | the rest | see the head of `client/WeaponHold.luau` | |

- **None of it is inside the arm** (the owner: "some weapons when idle are inside the players arm"): an R6 arm is a
  thick block without an elbow, so what lay "on the shoulder" went through it lengthwise. `Hunter/GripRoom` measures a
  weapon when it's built (how thick, how far from the fist) and writes on its wrist at which angle it is clear:
  `GripLay` laid back on the arm's top, `GripOpen` upright in the fist, `GripUnder` standing on it, `GripStub` a short
  thick head. `client/PlayerAnim` (`armRoom`, `aimWrist`) lays it so and lifts the arm as far as it needs.
  Pictures: `lune run tools/avatar/hold_sheet.luau -- <ids> out.json`.
- **`client/WeaponHold.luau`** holds the ways and says which family has which (`wayOf`). To change how a
  family is carried, change it there; nothing else knows.
- **Your own Hunter and other players:** `client/PlayerAnim.luau` lays the way over the walk and takes it
  off again as the fight stance comes in. `settle` keeps both ends over the floor.
- **NPC Hunters** (the city, your guild, who comes into a Gate with you): `client/NpcArms.luau`, asked by
  `client/StreetMotion.luau`. The walk stays on the joints' Transform; this writes C0. A blow plays the
  family's own swing (`PlayerAnim.blowClip`), a spell the caster's.
- **People in a film** (`client/Actors.luau`, `client/FilmActing.luau`): `Actors:carried`. A pose that says
  where the weapon points (`aim`), an arm that is up on purpose and a fight stance are left alone. So a new
  scene needs no aim unless the weapon matters in it.
- **Tests:** `tests/weapon_hold_check` (players, in three parts), `tests/npc_hold_check` (NPCs and film
  people), all 90 families in each.

### Gear shows the moment it is put on

The body that walks the city or a Gate changes at once, never "after a trip to the life". Every way of putting
something on ends in `S.HunterLive.refreshGear` (server/init's gear and wear handlers call it; it also looks
once a second, so a change from anywhere else shows too). The only no is in the middle of a swing.

And you put it on where you got it: `client/UI/PutOn.luau` is the one EQUIP button, on the Auction House's "It's
yours", the Forge's shop and anvil, the Jeweller and the shop (there as Wear / Equip on the tile), the plate
after a Gate and the card outside, and on the pop-up of a chest or of a thing you made. Which of the things you
got it stands on is the server's word (`Hunter/Opened.mark`): it beats what you have on, you can use it, and of
two for the same place only the better one. A new screen that hands out gear takes `PutOn.button { it = { id } }`.
Tests: `tests/gear_on_body_check` (street and Gate), `tests/put_on_check` (every screen, PC and phone),
`tests/haul_check` (the plate).

### Weapons on walls and racks

(The owner: "the weapons in the room on the forge don't have textures".) No wall or rack has plain bars any more:
what hangs there is the game's own weapon with its own meshes and colors. `Hunter/WeaponStand` builds a weapon
that nobody holds (hung from a hook, or lying on pegs), picks what suits a place, and writes on a rack what hangs
there; `client/WeaponRacks` hangs it. A wall this client builds itself (the Forge's screen and stalls, the card
scenes) calls `fill` or `wall` with its hooks; a rack the server built (homes, places, the guild's house) carries
the tag WeaponRack and its attributes, and each client draws the ones near it (42, 70 or 100 studs by graphics
level) and clears them again. Nobody sees half a weapon: it is out of sight until it is whole, and built from its
family's own shapes where meshes are refused. The Forge's wall shows what Bex sells or what you own; the rack at
home shows your best three. A new place that needs weapons takes `WeaponStand.fit(part, hooks, { ... })`, never a
bar. Tests: `tests/weapon_racks_check` (every weapon, every wall); pictures: `tools/bench/rack_sheet`.

## 26. The people of the city at the Auction House

The owner: "Make npcs also be able to sell stuff at the auction house". It only traded between players, so on
a quiet server it was an empty page. Now about two dozen things are up at any time, put there by people of the
city, and those people bid, haggle and buy too. They stand in the same list as the players' things, with a teal
**CITY** tag; EVERYONE / THE CITY / PLAYERS sorts them apart.

| What the player sees | Where it is made |
| --- | --- |
| **The shelf.** Weapons of your class, some of other classes, wearables, materials, a few dreams above your rank. Two in three have a fixed price, the rest are auctions; one always ends within a few minutes. Things sell and new ones come all day. | `server/AuctionHouse/City.luau`, `CONFIG.shelf` |
| **The sellers.** A name, a face, a rank, a job, one sentence why they sell. Guild gear keepers and up to three people out of your own life come too; who likes you asks 5 to 11% less and says so. | `Games/BitLeveling/MarketFolk.luau` |
| **Bidding.** Each rival has a most they'd pay. They answer after 6 to 22 seconds and give up past it. | `City.luau` (`rival`, `answer`) |
| **OFFER LESS.** Once a listing: they take it, meet you in the middle or say no, in their own words. | `City.luau` (`haggle`), `MarketFolk.TEMPERS` |
| **SELL.** What of yours sells well today, what you'd get, who would like it. THE CITY BIDS: people bid on it for a few minutes while you watch. SELL NOW: half its worth, at once. PLAYERS BUY: up for hours on every server, and now and then somebody of the city asks for it. | `Buyers.luau` |
| **A story.** Now and then somebody brings a thing with a past and asks one question. Your answer sets the price and goes into your life's story; a year later they come again because of it. "I'll never sell it" is a promise: the sell page reminds you, and breaking it is found out. | `Tales.luau`, `Games/BitLeveling/MarketTales.luau` |

**Money can't be made here.** `city.floor(item)` is the least anybody in the city takes: over what any shop pays
for one. `city.ceil(item)` is the most anybody pays: after the 10% fee, less than the cheapest way to get one.
A friend's price, a haggle, a won auction and a story's price all stop at the floor. Change a price anywhere (the
shops, the Forge, `Items.worth`) and run `city_market_check`: part 5 walks every weapon, wearable and material.

**Where it is kept.** Only in the player's profile: `data.auction.city` (the shelf, the bids, sales, asks,
stories; its shape is at the head of `City.luau`). It has no DataStore of its own, no step of it waits, and it
goes on when the players' ledger can't be reached. City ids start with N (theirs) or C (yours, up with them); a
player's listing starts with L. Every field is made safe when a save is read (`clean` in `City.luau`,
`cleanMine` in `Buyers.luau`, `cleanTales` in `Tales.luau`): a new one belongs there.

**To add a person:** one entry in `MarketFolk.FOLK` (what they sell, how they talk money, one short sentence for
each kind of thing). **To add a story:** one entry in `MarketTales.LIST` (`from` = who, `kind` = the thing, `text`
= what they tell, `ask` = the question, three `choices` with `at` = where the price ends up, `told` for your
story, `back` for a year later); a stranger also needs an entry in `MarketTales.PEOPLE`, with clothes. From your
own life: `from = "lost" | "saved" | "left" | "kin"`, found in `Tales.luau` (`OWN`). Keep them few: one at a time,
an hour or two apart, each once a life.

**The screen:** `client/UI/AuctionUI.luau` (the window and its pages) and `client/UI/MarketPieces.luau` (the
city's own pieces: the seller, the story, the bids, the offer). It looks again every 30 seconds and whenever the
server says something happened, and redraws only what changed (`rowSig`, `pageSig`: a new thing a row shows
belongs in them).

**Tests:** `tests/city_market_check` (the shelf at every rank, a day of it, buying, bidding, haggling, selling,
the stories, no money machine, nothing twice, and a random player), `tests/auction_check` (the players' ledger).
Screens: `lune run tools/ui/screens -- --pack BitLeveling --states market-quiet --device phone --png` (the city's
shelf), `--states market-tale` (the stories), `--states market` (all of it); without `--only`, they need the
states before them.

## 27. The day you are read (Rank Day, the Leveler, a second reading)

`client/UI/RankDay.play(ctx, layer, pending)` answers the cards `aw_rankday_*`, `aw_leveler` and
`aw_reassess_*`. It plays in a place of its own, `client/ExamHall`: the Association's exam centre, with
the orb on its steps, a ring over it, pillars that take a light each rank, the examiner, your parents
(your own people at a second reading, `RankDay.cast`), and whoever waits for their own turn.

- One clock: `hall.plan` has every moment in seconds (`touch`, `lit[1..6]`, `hush`, `reveal`, `crowd`,
  `react`, `out`), `hall:step(t, dt)` plays it, `hall:lens(t)` is where the camera stands, `hall:jump(t)`
  cuts ahead. A tap jumps to the letter, a second one or SKIP ends it. An E lasts 8 seconds, the Leveler 13.
- The palm lies on the orb for every size of person: the table `REACH` in ExamHall, measured, not guessed. Whoever
  changes the orb (`ExamHall.ORB`, `BALL`) or a body measures again.
- `lite` (a phone, or the lowest graphics) leaves out people and small pieces; reduced motion plays it
  without shakes and flashes.
- It waits up to 2.5 seconds, behind its own dark, until everybody is dressed. If the hall can't be
  built (3D effects off, no look known), or anything in it fails, the older flat scene plays instead.
- **The rank exams** (28 December, `Games/BitLeveling/RankExams.luau`). The letter for D, C and B offers a walked
  exam or only the orb. Three Gates of their own: D "The Yard" (Proctor Ha, a Tanker), C "Two Names" (the
  life's own rival, whose words depend on how you two stand) and B "The Whole House" (Examiner Noh, a Ranger).
  The last opponent is an NPC Hunter with moves (`ClassTrial.luau`). Nobody dies in one; passing also gives a
  weapon of at least two stars. Mod menu: Gates, "Rank exam". Check: `tests/rank_exam_check` (`D`, `C`, `B`).
- Checks: `tests/rank_scene_check pc 1/2`, `pc 2/2`, `phone`. Pictures: `lune run tools/front/rank.luau OUT
  aw_rankday_S "0.8,3,8,11.6" pc`, then `node tools/gui_render/shoot.js --dump OUT --png OUT/png`.

## 28. Stories you play

A card can be played instead of read (`Engine/Scenes.luau`, `Engine/Hands.luau`; drawn by
`client/UI/PlayedCard`, `PlayedLook`, `PlayedHands`), and a card that matters is lit
(`client/UI/SpecialCard`, `Games/BitLeveling/Matters.luau`). How to write one: docs/CONTENT_GUIDE.md.

- Twenty-one tales use them: `Games/BitLeveling/Events/Tale_*.luau`. `Tales.luau` deals eighteen of them over a
  life and keeps moments apart; three start with somebody in the walked city (`StreetTales.luau`,
  `server/HunterLive/LifePeople`, `client/StreetMark`).
- The server says how it went: the screen sends which one was pressed, or for the hands the presses
  themselves, which are played over again.
- `play.soft` (an old card that is only sometimes played) works, and no card has it yet.
- Checks: `tests/scenes_check`, `tests/tales_check [lives] [seed]`, `tests/street_tale_check`,
  `tests/played_card_check pc|phone`, `tests/special_card_check`, `tests/special_lives_check [lives]`.

## 29. Half done, kept on branches of their own (28 December)

What each branch still holds that isn't in the game. `docs/HANDOFF.md` on the branch itself is newer than this list.

- **claude/wip-r-magic**: done and in the game since the evening of 27 December. All 47 plain attacking spells and
  shots have a play of their own (`PlaysMagic3`, `PlaysMagic5`, `PlaysMagic6`), and 83 more moves left the crowded
  forms for these: no form has more than twelve moves but `shell mend`, a healing one. `PlaysMagic7` is the great
  spells of the schools (Deluge floods, Blizzard is a storm you turn, Glacial Reign a peak you stand on) and
  `PlaysMagic8` twelve more (a mountain hangs over the street, two suns meet, the last arrow comes back round the
  world): the next ultimates on small forms are listed by their count in the table of plays. Clouds are smoke
  (`puffs` in `client/PlayFxMagic3`), water, snow and venom one low sheet with foam on its edge (`sheet` and `foamOf`
  in `client/PlayFxMagic7`): never balls, never a round with a rim. A long solid piece (a stave, a board, a strip of
  paper) is cut to a splinter by `FxShipped.cut` when it is made longer than 2.4: make it small and flat (thin along Y),
  then draw it out along its Z (`bookOf`, `pageOf`, the bell). Played scenes are in
  `tests/magic_scenes3` and `7`; `AS=id,id lune run tests/magic_play_check beats FILE` plays a form's scene as any other move
  that has it, for `tools/vfx/play_sheet`, and `PLAY_AS=id,id lune run tests/plain_fx_check base wide` looks for plain
  blocks in it. What a spell throws (an arrow, a knife, an axe, a javelin, a splinter of its
  element) is `flier` in `client/PlayFxMagic3`. A weapon's technique that plays in a way of its own is called what it
  does (`Abilities_Techniques.NAMED`). All plays in one table: docs/BALANCE.md, written by
  `tools/bench/plays_table.luau`.
- **claude/wip-r-life**: finished and all in (healers, songs, the Beastcaller's hosts, and an NPC healer who looks after the
  party between the halls: `tests/npc_healer_check`).
- **claude/wip-r-saltwind**: finished and all in: Saltwind and Jeju, each a story in four acts (section 17).
- **claude/wip-r-packs**: five attacks that several of a pack do together, measured first (no more than a tenth harder).
  Packs in halls and in the street are in the game.
- **claude/wip-r-invasion**: the Monarch Invasion is in the game and starts by itself at half past every hour
  (`Config.auto` in `src/shared/Hunter/Invasion/Config.luau`) or from the mod menu (City). The branch holds what is still
  to come: walls and spikes that aren't slabs, weak devices, the scene with the player's own gear, a file for your own
  animations, sky, particles and sounds. Its 24 weapons (`Invasion/Regalia.luau`) each have a model of their own.
- **claude/wip-r-dungeons**: halls that carry you, pits, forks that say what is behind each door. Nothing merged yet.
- **claude/wip-r-gear**: finished and all in: 64 weapons, 90 things to wear and 46 pieces for shoulders, arms, chest and legs
  (`shared/Hunter/WeaponsGate`, `WearablesGate`, `server/HunterLive/GateGear`, `client/GearFx`; checks:
  `tests/gate_gear_check`, `gate_gear_fx_check`, `body_gear_check`). Models: `tools/blender/wk_each_*.py` and
  `tools/blender/garb/p_more*.py`; stand-in shapes: `tools/blender/fit_arms.py` and `tools/avatar/garb_wedges.py more`.

## 30. What your choices do (Gates you skip or leave)

`shared/Games/BitLeveling/Fallout.luau` (what happens), `FalloutData.luau` (every word and number),
`Events/Fallout_*.luau` (the cards that bring it back), `client/UI/ChoicesPage.luau` (the page CHOICES). Kept in the
life as `life.fo`. Numbers: docs/BALANCE.md, "What your choices do".

- **In the life**: a Gate's card says how many live there, who of yours is near and whether somebody else would go. A no is
  decided afterwards: another team goes (and may pay for it), or it breaks: people with names, the News, the district.
- **Everybody's days** (`Fallout.days`, `FalloutData.DAYS`, `Events/Fallout_Days.luau`): cards that need no deed of yours.
  In a year a Gate broke in your streets a child's class has eleven children in it, there's a curfew, the exam is in a
  shelter; while the city is uneasy or in chaos there's one egg each and a street watch, neighbours move away, and
  somebody of yours packs two suitcases. Who you see off at the station is out of reach of every Gate here until it's
  over (`life.fo.away`, `Fallout.yours`), and comes home then. After chaos comes the first quiet night.
- **What you said**: an answer can leave a mood on the deed (`D.AFTER`), and later cards ask for it: `after` (you had
  promised, and then let another one go), `kept` (you promised, and have kept it for years), `mood = "hid"` (they find the
  letter in the drawer).
- **In the walked city**: `server/HunterLive/CityOrder.luau` keeps how every part of the city is (calm, uneasy, chaos,
  given up) and dresses the streets. A live Gate's own card (`client/UI/EnterGate.luau`) has the same three lines
  and **LEAVE IT** beside GO IN. `O.leave` rolls by the odds the card told; when nobody goes, the engine's plan for that
  Gate becomes a break. `O.gone` (from `endIncident`) tells whoever left it how it ended, and it is kept in their life like
  one they let go there. They can still come back: standing in the street counts as coming (`O.over`). Closing the
  card is no answer and costs nothing. A Gate that comes with a story, or one far too strong, has no LEAVE IT.
- **Try it**: mod menu, page New, "A Gate to leave to others" (nobody else goes to that one).
- **Tests**: `tests/fallout_check` (the life; 13 is everybody's days, 14 what you said), `tests/streets_check` (the city, 5b is LEAVE IT). Picture:
  `lune run tools/ui/screens -- --pack BitLeveling --only --states enter-gate --device phone --out DIR`.

## 31. The bosses at the top (what makes them hard)

`server/HunterLive/BossRules.luau` (the rules; its head says how to add one), `BossRuleBook.luau` (which boss has what:
a row per boss, or its family's), `BossMoves.luau` (their own attacks and their last ones), `client/BossRuleFx.luau` (what
you see of it). Not more Health, but things to see and answer:

- **It learns**: the same move for the third time in a row lands on a raised guard, until something else lands.
- **One thing of its own**, in one stage: strike from behind, right after its blow, out of a dash, only with a heavy blow,
  when it glows, inside the lit ring; break its two lanterns, wards, nurses; lead it into the ring; stand still first.
- **An attack of its own**, every third turn. **The last tenth**: one attack it never showed before, once.
- **Who**: S and above have all four. At A about half have their own thing; on Easy and Medium that is only a gift (it hurts
  the boss more, leaving it costs nothing). B and below, a life's first Gate, drills and rivals: never.
- **Tests**: `tests/boss_rules_check [fights]`, `tests/class_trial_odds`, `tests/scaling_check`.

## 32. The Monarchs against the Measure (the endgame's story)

The plan of all five acts: docs/ENDGAME_ARCS.md. In the game: **act 1, "The Number Over Your Head"**, **act 2,
"The Debt"**, **act 3, "Kings Without Worlds"**, **act 4, "The Climb"**, and **act 5, "Nobody's Number"**.
`shared/Games/BitLeveling/MeasureArc.luau` (its head is the whole order of things), `Events/Measure_Act1.luau` (the cards),
`server/HunterLive/Measure/` (`Halls`: what each hall asks, `Weigher`: the boss runs himself, `ExamHall`: the place,
`Prize`: the piece each class gets, with its stars), `shared/Hunter/Measure/Arms.luau`, models `tools/blender/mk_fam_measure.py`.

- From A-rank or a class upgrade on: the morning card, then the exam centre (its card, or the button in the Hunter
  record), three halls and the Weigher, the last number, and after that the raid as often as you like.
- What you chose that morning counts in there: your family calls you back up once, or you get longer to move, or the
  first hall is half empty.
- The numbers are the same for everybody (`MeasureArc.gates[..].trial.lead`).
- `MeasureArc.LIVE = false` takes the whole act out. **Try it**: mod menu, page New, "The Number Over Your Head".
- **Test**: `tests/measure_act1_check`.
- **Act 2** hangs its own module into act 1's (`Games/BitLeveling/MeasureDebt.luau`, with a `LIVE` of its own; an act after
  it does the same): cards `Events/Measure_Act2.luau`, `server/HunterLive/Measure/Ledger` (the Clerk holds one of your
  moves until the hall's rule is beaten), `LedgerHall` (the place), `Auditor` (writes down your last three moves and
  answers a repeated one with it; four different ones in a row and it stands open), `client/LedgerLook`, `client/DebtScenes`.
  Mod menu, page New, "The Debt". Test: `tests/measure_act2_check`.
- **Act 3, "Kings Without Worlds"** (`Games/BitLeveling/MeasureKings.luau`, with a `LIVE` of its own): the Monarch you beat
  most often in the invasion stands on your roof. Cards `Events/Measure_Act3.luau` (trust it, make it pay, send it away:
  the flags `tk_trust`, `tk_pay`, `tk_away`). `server/HunterLive/Measure/Kings` runs the three halls and the Monarch (beside
  you, for itself, or the first boss), `KingsWorld` builds its white world (four themes, `kw_<monarch>`; `MeasureKings.shape`
  gives the Gate the right one), `Plumb` is the boss, `client/KingsLook` the marks and blows, `client/KingScenes` the roof,
  the way in, the two changes and the end. Its arms: `tools/blender/wk_each_l.py`. Afterwards that Monarch greets you with
  another first line in every invasion (`Invasion/Spoils.greet`). Mod menu, page New. Test: `tests/measure_act3_check`.
- **Act 4, "The Climb"** (`Games/BitLeveling/MeasureClimb.luau`, with a `LIVE` of its own): five floors, each a Gate of its
  own (`measure_4_1` to `measure_4_5`), for whoever has a crown and has done act 3. Cards `Events/Measure_Act4.luau`.
  `server/HunterLive/Measure/`: `Rules` (what the risen Weigher and Auditor have on top), `Twins` (Long and Short: apart
  they can be hurt, together they can't), `Crown` (only in the lamp's light), `Gatewright` (walk into its Gate and come out
  behind it), `Kit` (what the three share), `StairHall` (the place), `client/ClimbScenes`. Every floor can be climbed again.
  Mod menu, page New. Test: `tests/measure_act4_check [floor=1..5]`.
- **Act 5, "Nobody's Number"** (`Games/BitLeveling/MeasureEnd.luau`, with a `LIVE` of its own; its Gate's
  numbers in `MeasureEndGate.luau`, the fight in `server/HunterLive/Measure/End.luau`). Cards `Events/Measure_Act5.luau`.
  As soon as whoever led is out of the Gate, the card "The Empty Chair" asks (`Prize.chair`): break it, sit down in its
  place, or let everybody go; a friend who came along and could have started it gets their own. `te_beaten` is given by
  `Prize.gateEnd` only, never by the card, because a guest is given the card's words too. What an ending does: broken, the
  next lives are read one step higher (`pack.kindReading`); seated, a number over every head in the street on their own
  screen (`client/CountSight`) and a title in the next life; let go, the four Monarchs greet them as a friend in the
  invasion (`Invasion/Spoils`), and nobody else's fight changes. Checks: `measure_act5_check` (the fight),
  `measure_act5_cards_check`, `measure_end_after_check`, `count_sight_check`.
- **A white room's light** (`Measure/KingsWorld.settle`, asked for at the end of `DungeonBuilder`): once everything stands,
  the last room of act 3 walks the places somebody may stand and puts a soft light over the darkest, at most twelve.
- **A boss's size stands in two places**: `bossScale` (its Gate) and `BossScenes.bosses` (its scenes). A body that joins the
  pack can be taller than its stand-in, so set both; `tests/measure_act4_check` compares them.
- **A new body** (`mk_fam_measure.py`) changes the numbering of the whole generated monster pack. Two people who each add
  one: keep both in the python file by hand, take one side's generated files whole, then run the packer again.

## 33. The Night Carnival (an art pack made into the game, 29 December)

Fifteen creatures, six weapons, four worn things and two places, from finished models (`tools/blender/sources/carnival/*.glb`;
they are never remodelled). Everything of it lives in files of its own, so the shared packs are not touched:

- **Creatures**: rows `Hunter/CarnivalKin`, bodies `Hunter/CarnivalPack` (meshes) and `Hunter/CarnivalSolids` (fitted shapes for
  when meshes are off), how every joint moves `client/CarnivalAnim`. Twelve walk its halls (family `carnival`, E to S);
  Tollbelly, Votive and The Last Guest are the show's own (`carnival_cast`).
- **Attacks**: one table, `Hunter/CarnivalAttacks` (56: shape, size, warning, what it does), read by the server that lands them
  (`server/HunterLive/CarnivalMoves`), by the floor marks and effects (`client/CarnivalFx`) and by the body (`CarnivalAnim`).
  A new number is written there and nowhere else.
- **Places**: `carnival` (E to S, `Themes/carnival.luau`: ticket gate, cloakroom, mirror row, canal, big top) and `lastshow` (S,
  rare: the same in its last light, with the host at the end). Its stands: `DungeonStandsCarnival`.
- **Mid-bosses**: `CarnivalMids` runs Tollbelly and Votive with their own turns, another set in their second half.
- **The Last Guest** (`CarnivalGuest`, own = "guest"): three moves, then it bows and three lamps go out one a second. Whoever
  strikes before the third is out gets a seat, and it bows again. A quiet house opens its chest and ends the act. Three broken
  bows lock nobody out. Its scenes: `client/CarnivalScenes` (way in `seat`, changes `fans` and `split`, fall `encore`). A scene
  holds the fans and the face back with the attribute `ActHeld`; the fight's own is `Act`, its pose `GuestPose`.
- **Things to win**: `Hunter/CarnivalItems` (who drops what), `CarnivalLoot`, traits `CarnivalGear` and `client/CarnivalGearFx`.

Made again from the sources (Python with `bpy`; from the repo's root):

    python tools/blender/mk_carnival.py pack
    python tools/blender/mk_carnival.py fit OUT.pkl; python tools/blender/mk_carnival.py write OUT.pkl
    python tools/blender/carnival_items.py pack
    lune run tools/blender/fit_arms.luau IN.json 1/1 paperfang,interval,downbeat,antlerbow,pipeburst,paradehook
    python tools/blender/fit_arms.py fit IN.json FIT.pkl; python tools/blender/fit_arms.py carnival src/shared/Hunter/WeaponSolids FIT.pkl
    python tools/avatar/garb_wedges.py carnival; python tools/avatar/garb_wedges.py missing

To look at it: `mk_carnival.py sheet`, `tools/blender/carnival_poses.luau`, `tools/vfx/carnival_sheet.luau` (`guest` for the bow),
`tools/front/cine` with `last_guest`, `last_guest@phase:fans`, `last_guest@last:warrior`.
Tests: `carnival_check` (bodies, attacks, items), `carnival_live_check` (drops on the live server), `carnival_boss_check`
(`dungeon`, `mids`, `guest`).

## 34. What you beat fights for you (the Gravecaller, the Mage's fourth subclass, 29 December)

The owner: "work on other classes more canon like necromancy and it actually being useful and strong". So the
old rule that nobody raises the dead is off for **one path of our own**. It is nobody else's: no name, title or
line from any work, no black-and-purple soldiers. Theirs is bone, jade light (62, 222, 176) and a grave lantern.

- **An echo.** A monster that falls within 75 studs of a Gravecaller leaves its echo where it fell: a cold
  column of light, its own shape in it (14 s; a guardian's or a boss's 26 s). One key raises every echo within 62
  studs, strongest first: **Y**, LT + left stick, or RAISE on a phone. Full? The weakest gives way to a clearly
  better one, else the echo mends them.
- **The army.** Each is that very monster: its body, its way of fighting, its own attacks (`Monsters`,
  `MonsterAI.step`), darkened, with lit eyes. They go for what you strike, spread over the rest, hold what they
  strike (3 s; a boss only by a great one, now and then), run at foes further off, take 30% of a blow meant for you while one is within 14
  studs, and swing at up to two more foes (a great one four). They pass through you and your friends (a collision
  group of their own) but are solid to each other. **Each has a place of its own** (`Hunter/GraveRanks`): a formation
  behind you by size, a column in a narrow hall, a ring round a foe; `apart` keeps them off each other on the way.
  They walk after you; only one that is far off and can't walk there sinks where it stands and comes up at its place,
  with a little dust and nothing else (`RisenAt`, `Burrowed`: `client/MonsterAnim`). In the streets they go into the
  ground when there is no fight, unless you called them. At home, on a ride and in a duel they are not there.
- **How many**: `Graves.CAP` by rank (2 to 6), +1, +2, +4 with S+, SS+, SSS+, +2 with the crown; 48 on a server.
- **It can fail** (`Graves.chance`): by its rank against yours, less for an elite, a guardian, a boss (never under
  8%); the sign at the light says the chance before you press. The server rolls (`U.roll`). A failed try makes the next
  one likelier (kept in the save: `graves.luck`) till one works; a great one can be tried twice.
- **They live on your MP** (`Graves.drain`): each asks a small part of the bar a second, by strength, half of it out of
  a fight; the HUD says how much. Less than what comes back by itself, so you recover slower and never just run dry.
  At empty the weakest goes back first, one at a time, and they come back by themselves at 35%.
- **Kept for good**: KEEP in the window (`UI/Barrow`, key **2**, the city menu and the fight menu) makes any raised
  monster yours (12 to 24 by tier; a great one is kept at once while there is a place). **The lineup** is who comes: 3 places
  at E and D, 4 at C and B, 5 at A, 6 from S-rank, and 6 for any Monarch of it (`Graves.LINE`, no upgrade to buy): key **1**, LT + left stick with no light in reach, or CALL on a phone calls it or sends it back, in Gates and in
  the city. Half of the places at most hold a guardian or a boss
  (`Graves.greats`). A great one raised with no place free walks along till you leave (`st.guests`); if that is one too
  many, the weakest chosen one rests meanwhile. In the window each ADD shows at once and is sent in its turn, and FILL
  puts the strongest into the free places. Let go asks twice. How many have fallen to it makes it better (20, 80, 250: 6%
  each). A great one that falls is back in 45 s, an ordinary one in 25. Saved in `hlProg.graves` (`list`, `line`,
  `luck`, `away`; the old `walk` is read as a lineup of one), cleaned by `Graves.clean`, survives a new life.
- **Never raised**: rivals, NPC Hunters, whatever was summoned, watchers, colossi, the endgame's own.
- **Moves**: `Abilities_Subclass`, plays `Hunter/PlaysGrave` (rules) and `server/HunterLive/PlaysGrave`; drawn by
  `client/PlayFxGrave` with `client/BoneKit` (ribs, hands, lanterns). With nobody to raise they call up nameless ones.
- **The Monarch of the Restless Grave**: `Hunter/ReignsMore`, `Reigns/Grave` (THE VIGIL: a candle for each foe that
  falls and each string's end; a heavy end blows them out and each is a blow by one of yours; while two burn nobody
  stays down), `client/ReignLooks/Grave`. Form (Z) `form_grave`, its ultimate two great hands (`FormCrownFx`),
  outfit `CrownSets` (its pieces: the late garment book, below), last blow `LastBlow.CROWNS.grave`. As a second crown
  (`CrownPaths`) it is called Necromancer, and whoever wears it raises too.

**A class can have any number of subclasses now**: everything loops over `Subclasses.byClass[class]`; the picking
screen, the ladder and the class page lay out by `CrownCards.count`. Tests compare with the list, not with a number.

**The late garment book**: `tools/blender/garb/p_late.py`, packed alone (`make.py --late`: `GarbPack/Late*`, then
`tools/avatar/garb_wedges.py late` and `missing`), so one new outfit doesn't touch the 60 old pages.

**What only one Monarch gets** (`Games/BitLeveling/MonarchTales`, cards `Events/Monarch_Own`): each of the nineteen
crowns has a story no other crown is dealt: a card you play, and a year later a Gate of its own (`mo_<crown>`, walked,
run by `ClassTrial`) with a relic, or a quiet way for whoever found the good end. The Gravecaller has two more; in one a
knight may ask to come along, and it is then one of the kept (`MonarchTales.JOINS`).

Tests: `raised_keep_check` (saving, the lineup, the chance, the MP, calling), `raised_room_check` (the places, standing,
walking, fighting, a narrow hall, fetched), `monarch_tales_check`,
`necro_check` (rules, echoes, raising, the army, the great ones, the Vigil, every move, cost), on
`tests/sub_rig` (a Hunter of any subclass on the live server, and bodies that walk). Pictures:
`tools/vfx/raised_sheet` (echoes and the raised), `tools/vfx/grave_takes FILE [all] [crown]` then
`tools/vfx/play_sheet`, states `barrow`, `barrow-now`, `barrow-swap`, `barrow-empty`, `combat-raised`, `progress-choose-four`. Numbers:
`tools/bench/subclasses` (docs/BALANCE.md, "Each path").

## 35. Each class does what it promises (29 December)

The owner: "work on other classes more canon ... actually being useful and strong". Every path was measured on the live
server (`tools/bench/subclasses`), then the weakest and dullest points were put right. Numbers: docs/BALANCE.md,
"Each path".

| Class | What it does now | Where |
|---|---|---|
| Fighter | **Fury**: each finished string, broken guard and blow taken is one more of it (4 at most, gone 6 s after the last): 4% harder and 1% less hurt for each. The line under the bars counts it, and says when a Follow Through is ready. | `ClassWays.of.fighter.v`: `fury...`; `Ways.luau`: `rouse`; both models in `scaling_check` and `class_trial_odds` |
| Tanker | **What they strike comes for them** (4 s; a common foe leaves a friend who stands closer, unless another player holds it) and a guardian or a boss counts their blows two and a half times. Their raised guard takes 28% off what hits friends within 14 studs (was 17%). | `ClassWays.of.tanker.v`: `hold`, `threat`, `coverCut`; `Ways.luau`: `hold` |
| Assassin | **They vanish**: an E or a dash through a blow, and the common foes after them go for where they stood for 1.2 s, backs turned. From behind a blow lands 60% harder (was 30%); their plain blows from the front do a tenth less. | `gone`; `Ways.luau`: `vanish`; `ROLE.backstab` in `HunterLive/init.luau` |
| Mage | **A big spell changes the room**: at three threads the ground an R or an ultimate strikes stays charged for 6 s, in the spell's element: whoever stands on it is hurt each second and slowed. Two at most. | `field...`; `Ways.luau`: `charge`; `CombatFx.PROC.ground` |
| Every path | Own moves come first on a bar nobody has set (`SkillKit.PATH`, `LEAD`), and are lifted so none is the worse choice (`Abilities.PATH_POWER`: the subclass's moves, its Monarch's; `PATH_REST`: a storm's and a fire's come back sooner). **No Monarch is weakened by it**, and one of no path (`MonarchMoves`, the Arch Monarch) is lifted as far as any crown, so they stand where they stood (`abilities_check`, `monarch_check`, `arch_check`). The Arch Monarch's form is worth 1.5 to 1.8 times each class's own crown's a second; four classes pay less MP in it for that (`Arch.FORM.costBy`). Measured with a Hunter who walks back to the foe: standing where a move had left them, a Fighter hit the air for most of the form and looked far weaker than they are.

**A dash stops with whoever it hits.** A move's length grows with tier, form, mastery and stars, so a dash of 16 studs had become 78 and about forty moves left their Hunter 20 to 150 studs past the foe. Every forward dash now goes through `P.through` (server/HunterLive/Plays): 8 studs past the last foe on its way, its whole length when nobody is there. A new carrying move uses it too; `tests/carry_check` presses every move of every path and of the forms and says which one doesn't. | `Abilities.resolveBar`, `Abilities.pathPower` |
| Monarch steps | A step pointed at one's own feet (or at a foe one stands in) stays there; it used to go its whole length. | `Reigns/init.luau`: `T.dash` |

**Your path first, but never for less.** A bar nobody has touched puts the moves of the Hunter's path before their class's (`SkillKit.PATH`), and that had gone wrong more than once: a trail for a boss that stands, ultimates that did 0 (a Venom Dancer's at C and B, a Beastcaller's at C, a Tempest Weaver's at B), a Pathfinder's Q and R that ended short of where a bow is fired from, and all Healer paths without Second Chance at B. There is one rule for it now instead of a list of exceptions, `SkillKit.keeps`: on Q, R and G what strikes a boss that stands gives way only to what strikes one too, from as far off as that class fights (`SkillKit.STAND`); an ultimate strikes; a Healer's R heals; whoever can bring the fallen back still can (an upgrade's own ultimate excepted); and where the class has a heal on its bar, so has the path (the guard gives it back). A crown's own moves are left alone, and so is every key a player set themselves. `tests/bar_worth_check` presses Q, R and G of every bar on the live server (`all`: S+ and up too). Four plays missed whoever they were aimed at, and those are repaired in `server/HunterLive/Plays`: a fence goes up through the foe you aim at (a guard's still stands before you), the first of three skipping landings is on them, six scattered landings overlap in the middle, and two crossing blades cross on them.

**A class upgrade is never a step back on a lone boss.** `tests/form_check 11 [path] 1 5` fights one at S+, SS+ and SSS+ for
every path. The Arcanist's and the Marksman's SS+ came out slower: Page Turn had taken the key of a step move that did more, and
both SS+ ultimates paid only for perfect use (the Orrery's lines fired late, Last Light from far off). Now they pay for ordinary
use too. A move that has a play takes its strength from the play (`forms`' numbers and the shares in `Plays*.luau`) and from
`Abilities.PATH_POWER`: its row's `power` is dropped (`MovePlay.apply`), so changing that does nothing. Other SS+ ultimates land less
on one foe than the S one as well (Banner of Hosts, Living Forge, Raised Keep, Sea Wall): they pay in other ways, and those
paths are quicker at SS+ all the same.

**A boss is as long as it should be at every rank.** `Scaling.EASE` has its Health and its blows by rank for Easy, Medium and
Hard; Extreme has none of it. `lune run tests/scaling_check early` measures E, D and C alone in about three minutes. An elite's
Health goes by `Scaling.elite(rank)` (`BOSS.eliteBy`: a tenth less at C).

`tests/class_ways_check` has a check for each. The pictures of the charged ground and of an Assassin who was there:
`tools/vfx/flash_sheet ground`.

## 36. The Hollow Steppe (the first land too big to walk, 30 December)

6,000 studs across, in the same server as the city, far out at `SteppeLand.ORIGIN`. Travel desk, taxi, a friend's side, or the mod
menu's row "The Hollow Steppe" (last under NEW). Files of its own: `server/HunterLive/Steppe*`, `client/Steppe*`, `shared/Hunter/Steppe*`.

- **The land is numbers**: `SteppeLand` says how high the ground is, where trails, ribs, the crack and every thing stand. Server,
  client and tests ask it, nothing is placed by hand. `SteppeRules` holds every number of play (pay, times, who comes), and `OPEN`
  says which places have something in them; the others keep their names to themselves.
- **Ground**: `SteppeTiles` stands tiles up round whoever rides and puts them away a minute after the last one left. One tilted
  block a cell, not the islands' 8-stud ledges: those stop a galloping beast. The client draws the whole land from the first
  second (`SteppeWorld`, `SteppeGrass`) just over those blocks and hides them, so nothing pops up in front of you.
- **Nobody dies there**: `Steppe.fell` sets you back to the last good ground (`X.safe`) with most of your Health.
- **Doors**: `Steppe.install` wraps what `Arcs` gives out (islandAt, islandOpen, islandLine, board, fell), so no file that asks
  about an island had to change. A beast is lent at the camp to whoever has none.
- **Places so far**: Gate Camp (seven jobs, the Wind Run), the Whispering Grass (packs you see coming in the grass, sail wagons,
  chests, wind stones), the Salt Mirror (`SteppeRider`, the Hollow Rider), the storm wall (`SteppeStorm`), the Rib Road
  (`SteppeBones`), Lantern Canyon (`SteppeCanyon`: leaps, four lanterns, what eats the light, a way down, its own wind gate).
  The canyon's gang and the birds share `SteppeGangs`. The Standing Herd (`SteppeHerd`: 70 stone horses, one breathes; wake it, ride
  beside it).
- **The Edge and its last boss** (`SteppeDrover`; `SteppeLand.EDGE`, `SteppeRules.DROVER`, shapes `SteppeEdge`): a round rock beyond the
  rim, a bell in its middle. Whoever rings it calls the Last Drover. Three parts: he keeps his ground; he rides, and a charge from the
  saddle that meets him opens him; four of the eight slabs fall and the whole herd comes, two gaps lit. He changes on the firm middle (`change`), and the slab behind him falls in his own scene (`warns`). One turn of his costs him only
  `most` of his Health (`open` while he is open), so no rank rushes him. A fall sets you back on the rock; brought down you are off it for
  18 seconds, longer each time; nobody left for ten seconds and he goes. His scenes are `client/SteppeEdgeScenes` (way in `drover`,
  changes `team` and `breaks`, last blow `herd`) through the same tables as every boss; the fight is drawn by `client/SteppeDroverView`.
- **How a boss out here fights** is `SteppeFight`: marks that tell and strike, runs that can be met, who is near. The Rider and the
  Drover both use it; the next one should.
- **Light** is each player's own: `SteppeLight` (storm before canyon before the edge's dusk).
- **Models**: `python tools/blender/mk_steppe.py` (creatures: SteppePack, SteppeSolids), `mk_steppe_land.py` (skull and stone horses:
  SteppeCarved).
- **To look at it**: `tools/ingame/steppe_shots.luau` (stills of any place), scenes `steppe_camp`, `steppe_hunt`, `steppe_rider`,
  `steppe_bones`, `steppe_drover` (he comes, his first moves), `steppe_drover2` (both changes, the herd, his last blow) for `tools/ingame/play`.
- **Tests**: `steppe_ground_check` (no gap, trails free, parts within the phone's budget), `steppe_rules_check`, and through a real
  server `steppe_visit_check`, `steppe_rider_check`, `steppe_storm_check`, `steppe_bones_check`, `steppe_canyon_check`,
  `steppe_herd_check`, `steppe_drover_check`. How hard the Drover is: `drover_bout_check` (as `bellows_check`).
- **Not built yet**: the walker (it only stands on the horizon).

## 37. The One That Got Away (a monster of your own, E to B, 30 December)

Part 2 of `docs/EARLY_MID.md`. Every life is dealt one of twelve (`GotAwayWho.LIST`), never one of the last five lives'. It comes four
times: it breaks in after a boss (E), leaves its marks and strikes (D), takes somebody of yours (C), and waits in its den (B).

- **Who it is and when** (`Games/BitLeveling/GotAway.luau`, pure): `of(life)`, `look(life)` (writes nothing: for a child of eleven who sees
  it far away), `due(life, gates, rank, plain)`. Never in the first two Gates, never in a Gate that gives a move (`inst.lesson.made`), one
  thing about it in three Gates at the most (`EVERY`). All it knows is `life.ga` and `life.gaPast`; `clean` mends both.
- **Its words, moves and body**: `GotAwayWho` (moves, answers, what is said), `GotAwayTales` (cards, chase, den, ends, weapon, trophy),
  `Hunter/GotAwayKin`, `GotAwayPack`, `GotAwaySolids` (`tools/blender/mk_gotaway.py`; four looks each, one for each meeting).
- **The fight** (`server/HunterLive/GotAway.luau`): moved by hand, one move of its row at a time, every blow marked first. The order is
  fixed, so it can be learned. It counts how you beat it back (far, dodge, guard, friends) and the next meeting has the row's answer to that
  in it. `TUNE` has its Health and blow for each meeting and difficulty: nothing from the Hunter, the kind of Gate or its twist.
- **Its signs** (`GotAwaySigns`, `G.sign`, `readSign`): what it left is read as you stand by it, whoever it left has a line. HELP UP (a prompt)
  puts them on their feet. Then `watch`: it stands in the door you came in by, a film over your shoulder (`ga_watch`, 3.9 s), hurt by nothing, and
  goes. Helped, they say how it comes (`see.tip`, for its first move at D, `row.d[1]`): `life.ga.aid`. When it strikes you hear it again, and that first
  move is a fifth slower. Used once. While somebody stands there and reads, an arena's next round waits (`quiet`).
- **Its card, its chase and its den** (`GotAwayCards`, `Events/GotAway_Cards`, `server/HunterLive/GotAwayChase.luau`): story Gates
  `ga_run_`, `ga_team_`, `ga_trade_`, `ga_den_<id>`. Alone and too late, or beaten: that person is lost for good. With help: only if you are
  too late. The trade: they walk free, and it is a little stronger in its den. Nobody is lost at E or D. Leave or fall in its den: come back.
- **What it pays** (`GA.over`): a B-rank weapon with its name (`Hunter/GotAwayItems`, designs from `tools/blender/gotaway_arms.py`), an
  ordinary one of the life's own class if that one isn't, a thing for home (`Hunter/GotAwayThings`), a title for each of the three ends, a page.
- **How dangerous it is, on the button**: `GA.threat` (GotAwayCards), by what was measured, not by the card battle's odds: a fair fight of that
  rank reads HIGH, with help EVEN; one step for Easy or Extreme, for each rank over or under, for a weapon two grades under it.
- **Measured on Medium**, a typical Hunter of that rank who gets out of a mark one time in three / two in three, in Health bars and
  without a potion (all six classes): E at level 6 0.40 to 1.05 / 0.20 to 0.69 in its 40 seconds; D 0.24 to 0.57 / 0.09 to 0.34 in 20 to 34
  seconds; C 0.80 to 1.44 / 0.47 to 1.20 in 48 to 103 seconds; its den (Fighter) 1.3 to 1.55 bars in about 170 seconds.
- **The chase opens with a film** (`ga_ahead`: it, far ahead, with whoever it carries; `Chase.CARRY` says how). The chase's clock waits for it.
  In a film: `C.leaves = true` when it is gone for good at the end (else its body stands there again for a moment), `C.faceAt = { down, wide }`
  when a head sits lower or wider than most. A hall that is won is behind you at once: ask `still(inst, room)`, not `inst.at`.
- **On the screen**: films in `client/GotAwayScenes.luau`; `client/GotAwayFight.luau` locks on to it on a phone and sees through what stands
  between; the power cards wait (`PowerPick`, `away`). `boss.ask` is the line under its bar.
  To see through a piece of the place use `GotAwayFight.veil(part, amount)` and `unveil(part)`: a block under a shaped skin stays hidden, its laid
  pieces are seen through instead, and each gets back the value it had.
- **Tests**: `got_away_check` (half a minute; `rules` for the first part alone). How hard it is: `tools/got_away_table <e|d|c|b> <who|all>
  <difficulties|all> <classes|all> <hands> [level]`. To look at it: scenes `getaway_e`, `getaway_sign`, `getaway_d`, `getaway_c`, `getaway_b` with
  `ID=nib` for `tools/ingame/play`; `ga_nib@in:ga_e` for `tools/front/cine`; states `gotaway-card`, `gotaway-den`, `gotaway-end`.

## 38. A childhood you play (30 December)

Three moments before twelve are walked, not read: a game in the street at five (tag, the ball, the floor is lava, the monster),
the siren at eight (market street, school bus, moving day, the pool), a race at eleven (the bell, the tower, Lantern Night, the
last day of school). Which of the four comes is dealt by the life, and none a player had in their last three lives. docs/EARLY_MID.md part 1.

- **A card first**: each is an ordinary card (`Events/Childhood_Cards`), and what the walk decides is only which of its choices
  happens. So a skipped walk, READ IT INSTEAD (whoever has lived before is asked), a street that couldn't be built, somebody who
  left in the middle, and every offline test all get the card. `View` puts `pending.walk` on it; `App.openEvent` hands that to
  `client/Childhood`, which answers through `chEnd`, or gives the card back.
- **Rules**: `Games/BitLeveling/Childhood.luau` (`sim.pack.childhood`): which year, which version, who is in it, what is kept
  (`life.kid.did[moment] = { n, v, age, role, who, how, hunter }`), what it says later. **The streets, people, words, endings**
  are data: `ChildhoodPlays.luau`. **The street**: `server/HunterLive/ChildhoodPlace.luau` builds a piece of the city's own
  street (`Map.kit`) far off, walled in by its own houses. **What happens in it**: `client/ChildhoodPlays.luau`, written with
  the toolkit of `client/Childhood.luau` (say, go, point, goal, film, shot, sky, double).
- **The server watches where they stand** (`server/HunterLive/Childhood.luau`): an ending counts only if the child was at its
  marks; else it is the last ending, which asks for nothing. There is nothing to win by lying: the card offers the same.
- **Nothing of a Hunter**: a body of its own (attribute `Child`, no `HunterLive`), no weapon, no moves, no fight screens. The film's
  bars and SKIP are the walk's own (top corner, in the phone's top bar), because it is one scene from beginning to end.
- **It comes back**: the Hunter of the siren speaks on Rank Day and is a `MemoryGates` debt (one Gate, from 14), friend and rival
  talk about it in the street (`LifeStreet`, `kid = { moment, ending, role }`), and cards years later (`ch_echo_siren`, `_2`, `_3` by
  how the siren ended, `ch_echo_race`, `_2` to `_4` by which race it was; the plain ids are also what older saves have waiting).
- **Who comes back** (`ChildhoodLater.luau`, `pack.childhoodLater`): each of the three is met again once in the walked city, first in
  `LifeStreet.sources`: the friend from twelve, somebody from the siren from thirteen (its Hunter, whoever you went back for, or the
  warden), the rival from fifteen. They say what you did and have something to wear: thirteen small E-grade things in
  `Hunter/WearablesKid` (their looks are shapes that were there, in colors of their own), never dropped or sold in a shop.
  `life.kid.back[moment]` is the age they came. `childhood_check` walks all 32 endings and asks for the person, the thing and the card.
- **Rank Day's hall** (`ExamHall`): the friend stands behind you and runs up to you, the siren's Hunter stands at the back
  (`Childhood.guests`, sent as `pending.guests`).
- **The big shape** at eleven: `life.kid.mark` is the age they saw it, `pack.childhood.marked(life)` asks for it, and
  `pack.childhood.gotAway(sim, life)` says what it looks like: `pack.gotAway.look(life)` (GotAway.luau), or a shape of our own
  if that isn't there. The name isn't sent: a child sees a wolf with one white eye, not Latchkey. The page of that year says it too.
- **How big a child is**: `Hunter/ChildBody` (two thirds of a grown body at eight, the head less so), for the body you walk and
  every child beside it.
- **Fewer cards to read**: a year from four to eleven asks for one card on top of what must be told that year
  (`Childhood.BUDGET`), a walked year for none; one played tale instead of two (`Tales.SLOTS`), and one of the small cards of
  `LifeLoops` in a whole childhood instead of one every other year. About 17 cards to the license; `first_hour_check` allows 28.
- **What's still read is about home**: before eleven, a year with nothing of the family's in it gives its smallest card's
  place to one of theirs that was in line (`home` in `Childhood.luau`; at three or four one of `Act_Family`'s `fam_tiny_*`, so
  nobody walks out before they've met somebody at home). `tests/tales_check` counts the family's years.
- **Pages**: a life keeps sixty (`LifeStory` `api.page`). Over that, the chapter with the most loses its oldest small one; it
  used to be the oldest page of all, and a long life forgot its childhood.
- **Not the same childhood twice** (`variety_check`): six promises (`ls_promise_1` to `_6`, one a life, at nine or ten), six stories
  you play at school (`Tales`), and other tellings (`VarietyData.RETELL`) also for cards every life gets: `Variety.retell` hands
  `Sim` (cards with `always`) and `HunterWorld` (the canon) the telling this player hasn't had. A new telling keeps the first one's place in line.
- **Another version** is a table in `ChildhoodPlays.luau` and a card with as many choices as it has `ends`; the last ending
  asks for no mark. A play with a new kind of game needs a function in `client/ChildhoodPlays.luau` (`GAME`, `Plays.race`).
- **SKIP TO 12**: before twelve the CITY button of the life screen says SKIP TO 12 (phone: SKIP), and so does the last row of every
  childhood card and of MORE. After one question it goes straight to Rank Day: `Sim:skipChildhood()` lives the years without cards (family,
  school, houses and money as in any life; what was open is let go), `handlers.skipChildhood`, `App.actions.skipToTwelve`. The three moments
  happen all the same, one way or another (`Childhood.passed`), and the day says in a line each how they went (`Childhood.recap`):
  so Rank Day has the same friend, Hunter and walk home in it (`ls_walk_*`), and the street the same people. No other reward for it.
  Test: `tests/skip_childhood_check`; screens: states `kid-card`, `kid-skip`.
- **What it looks like**: `ChildhoodPlace.dress` gives every house what a child sees from close by (pipe, doorstep, lamp, what a
  shop puts out). `street.wet = true` makes the road dark and shiny; a sky of "rain" rains. `client/ChildhoodLook` has the rain,
  the puddles that splash, and `ClearView.own`: what stands between the lens and the child is seen through, solid or not.
- **After the badge, up to seventeen: "School tomorrow, a Gate tonight"** (`AfterSchool.luau`, `pack.afterSchool`; cards `Events/After_School`):
  somebody at school wants something out of your next Gate. Four stories of three cards (Wim's band, the friend's paper, the rival's dare,
  Mrs. Dot's soup); the first comes after the first Gate, a second from fourteen, no more. **An answer changes the next Gate**: an `ask`
  (find a trumpet and don't get hit with it, three blue mushrooms, a pepper that only grows while the boss lives, a picture of the boss from
  close by, a hall without a scratch, a boss that hits you five times at most, the whole Gate in time), a `pocket` (Carry: a tune, soup, a window), or no.
  `server/HunterLive/AfterSchool` plays the ask in any plain raid, beside the hall's own goal and the way's; the models are
  `Hunter/SchoolThings`. How it went is how the next card begins (`{asBack}`); two Gates without it and the story goes on all the same.
  What can be spoiled is safe once the next hall is cleared (pick it up afterwards and nothing can happen to it), and a line says
  "Something gold shines in this hall" as you come in. The picture of a boss is taken on screen: `client/SchoolCamera` (`fx = "schoolShot"`:
  the corners of a finder, HOLD STILL, the flash, the photo). Films: `tools/ingame/play school_gate` with `STORY=band|paper|soup`, `N=1..3`.
  NEXT GOAL says what was asked. A new story is a table in `STORIES`, a note for every ask, and three cards. `life.asch`; mod menu "School tomorrow, a Gate
  tonight"; `tools/ingame/play school_gate` (STORY, N, ALL=1). Test: `tests/after_school_check` (`pure`: only words and rules).
- **A rank letter turned down** comes back three Gates later (`hw_letter_later`, `gw.letterAt`), not after every Gate.
- **To look at it**: mod menu, NEW, "A childhood you play"; `tools/ingame/play child_siren` (V=1..4, BACK=a|b|door),
  `child_street`, `child_race`. The tool builds the mesh kits before the walk, as a player's own reading does; `KITS=0` shows
  the plain parts (houses with bare stripes for windows, a beast of boxes). **Test**: `tests/childhood_check` (rules, and every version walked in the real game).

## 39. The Shattered Sky (islands in the air, a region for each rank, 30 December)

The owner's own art pack made into a land: sixty islands in a ring over the clouds, in the same server as the city, at `SkyLand.ORIGIN`.
Open from the first badge (12 and older). Travel desk, or the mod menu's row "The Shattered Sky". Files of its own:
`server/HunterLive/Sky*`, `client/Sky*`, `shared/Hunter/Sky*`. It is an early and mid land: E is Downnest, D Clinker Rise, up to S.

- **The land is numbers** (`SkyLand`): islands, rims, roads of stones, wharves, wind stones, chests, what stands where. Everybody asks it.
  Its looks are `SkyLook` (rims, signs, roots) and `SkyPack` / `SkySolids` (the pack's models and their fitted solids:
  `python tools/blender/mk_sky.py pack`, then `fit` and `write`; sources in `tools/blender/sources/sky`, data only).
- **What is there**: `SkyGround` (server) stands up the islands and stones near anybody and puts them away a minute later; `SkyWorld` (client)
  dresses the islands near your eye and keeps every far one as a cheap shape, so all six regions are seen from the first quay.
- **How you get about**: only Mages fly; everybody else leaps on a beast (`SkyLeap`: hold jump, let go when it leaves the stone; numbers
  `SkyRules.LEAP`). Kessa lends a Longwake. A stone's ring shows where the next leap lands.
- **Falling** never hurts: the wind sets you down where you last stood, a stone or an island (`Sky.stood`, `Sky.fell`); in a region that is still
  shut, on the first island of your own. Beaten by what lives there: up again on the same island, by the edge (`Sky.beaten`).
- **The first quarter of an hour: Kessa's round** (`SkyRules.EARLY`; `SkyEarly` server and client). Between Q01 and rank D an E-rank had nothing to
  do. Now six small jobs follow each other by themselves, each on another island and each of another kind: a hunt, nine flags to leap through, a big
  old one that gets up, a race through rings, milk that must stay warm, a look up the six stairs (film `stair`). After them the light goes to
  whatever island is not in the book yet, and at the end somebody says what comes at rank D. State: `flags.sky_early` (how many are done),
  `sky_estep`, `sky_run` (the best race). A step kind with `wide` runs over the stones, too. Menu: "Kessa's round" (any rank). Test: `sky_early_check`.
- **The whale** (`SkyPath`, pure; `SkyWhale` server, `SkyWhaleView` client): six wharves, once round in five minutes, for ever. Its place comes from
  the server's clock, no word goes between them. The horn at a wharf calls it when nobody rides it. An E-rank may ride the whole round and
  look; it sets you down only where your rank is open. Its ways between islands were found by trying: `sky_check` says if one touches land.
- **Play** (`SkyPlay`, every number and word in `SkyRules`): Q01 to Q03 one after another (`flags.sky_quest`, `flags.sky_step`), letters and hunts
  from the board, nests, a chest on every island once a day, the island book. `SkyGuide` shows one goal at a time: a blue light over it, arrows
  on the ground, its name at the top.
- **Its things** (`SkyItems`, taken in by `WeaponsGate`, `WearablesGate` and `CarnivalLoot`): Reed Edge, Hearth Slab, Pip Thorn, Leafsplit, Sluice Fork, Port Guard, Mending Bloom, One Drop Owed, Pocket Mill; `tools/blender/sky_items.py`.
- **The first visit's film**: `client/SkyFilm.arrival`, played as an island's film (`ISLE_FILMS.sky`), once in a life (`flags.sky_seen`).
- **Tests**: `sky_check` (half a minute: the land, the way there, ranks, falls, the story, what lives there, home again), `ride_seat_check longwake`.
  Scenes for `tools/ingame/play`: `sky_quay`, `sky_ride`, `sky_arrive`, `sky_whale`, `sky_nest`, `sky_gauge`, `sky_reef`, `sky_cart`, `sky_look`.
- **The reef (C) and the groves (B)**: Q04 to Q07 have steps of their own, played by `SkyDeeds` (server) and drawn by `client/SkyDeeds`: three mirrors
  that pass a beam on, a ray to follow without scaring it, a wind cart to walk beside (at a bell it needs you behind its cover). A step's `go` in
  `SkyRules.QUESTS` names it: `mirrors`, `trail`, `guard`, `cart`.
- **Guardians** (`SkyGuard`, numbers in `SkyRules.GUARDS`): one stands on its island until somebody of its rank has come so far in the story, gets up in a
  film (`SkyFilm.gauge`), fights in three parts and lies down again. The place helps: Breakwater's long rush into the well costs it a piece of shell
  (`m.onRush`, the only hook in `CarnivalMoves`). One guardian a server, for everybody on the island; beaten, it is back after a while.
- **What is said in a fight** goes through `X.say(p, head, line, hot?)`: the fight's own line, or a plain word outside one. Never `X.toast`: that is dropped.
- **Ranks**: `Sky.rank(p)` opens the regions; whoever the mod menu brings sees all of them (`Sky.shown`), and is still paid by the true rank.
- **Rimewake (A) and the Noon Works (S)**: Q08 to Q11. Their steps are `SkyTasks` (server and client; `SkyDeeds` hands them over through `D.more`):
  `gust` (a calm, a warning, then the wind: only behind a fir or a rock you stay, `lee` says where that is; whoever stands open is set back to the
  last mark, unhurt) and `pick` (look at a stamp, take the slip that has the same one). Mirrors are general now: any number, on an island's rim too,
  as mirrors or as pads (`look`, `out`, `up` in the step). Snowquill's place helps by its five firs (`posts` in `GUARDS`: rush into one and its crest
  cracks). Its film is `client/SkyFilmHigh.windgauge`. Test: `sky_high_check`; scenes `sky_quill`, `sky_gust`; menu row "The Shattered Sky, high up".
- **While somebody has a task of the hands on an island** (cart, mirrors, a trail, the wind) no new nest gets up there (`busy` in `SkyPlay`).
- **The Loadbearer** (Q12, island I60, 66 studs high; `SkyLast` server and client, hung on `SkyGuard`'s `Z.more`): it does not fall by blows alone.
  Part one: two brass pins to set into the floor (`SkySocket1/2`), part two: four pads to stand on for 2.2 s each, part three: its quiet beat
  (`sk_quiet`) opens its chest, and only a blow in there counts for the end (the floors are `parts` in `GUARDS`). Part three takes three openings
  at least (`once`, `opens`, `shut`: how much one may take, where Health stops); at the last 3 % `latch` blows end it, however weak. It rests then, it does not die.
  Asleep for everybody but who has Q12 (`D.told = 11`). A lost try is kept 15 minutes. Films `client/SkyFilmLast`: `order`, `breath`.
  Menu: `loadbearer`, `loadbearer2`, `loadbearer3`; scenes `sky_last`, `sky_last2`.
- **Beasts to win** (`beast` of a quest in `SkyRules`, `won` in `Rides.STABLE`): Longwake (Q03), Rushplume (Q07), Driftsaber (Q12). Whoever did the quest
  before it gave one gets it on their next visit. The Rushplume goes on two legs: `BeastGait` `sk.two` (one step after another, wings open in a leap).
- **The story in a life** (45 cards, `SkyStory`): docs/STORY.md. Its cards' pictures are `client/UI/SkyScenes`. Test: `sky_story_check`. Menu: "Its story".

## 40. How a fight looks (1 January)
The owner: "Change the combat make it more cinematic and flashier make it look really impressive overall dodging animations too".

| What | Where |
|---|---|
| 22 dodges: flips, rolls, spins, skids, glides; which one by your weapon and class, the way you go, and whether you just did one | `client/DodgeMoves.luau` (key poses; `STYLES` says who has which); played by `client/Locomotion.dash(L, clock, kind, fwd, side, style)`. A clip's height over the floor is found the first time it is played, so no limb goes under it. `lands`, `skid`, `still` on a clip tell the effects when its feet come down |
| A dodge to the side or back keeps the body turned to the foe | `eyesOn` in `client/HunterLive.luau`, `BlowSteer.face` |
| Ghosts, the weapon's light, wind and dust of a dodge; the perfect dodge; the long cut at a string's end; the last of a pack; heat | `client/FightShow.luau`. `heat()` is 0 to 1: blows, finishers, kills and perfect dodges warm it, a blow taken or 2.6 quiet seconds cool it; your own arcs grow with it (`WeaponFx.drawBlow`) |
| The picture leans with your blows, comes in on a finisher, turns a little round you on a perfect dodge | `client/FightCam.luau`, put on in `PlayerCamera.post` before the walls are looked for. Off: Settings > Controls > "Cinematic fights", Reduced motion, effects off. It never turns more than 12 degrees: the keys walk by the picture |
| Your ultimate: the picture goes back; a beam or a cone is seen from 42 or 34 degrees beside **the way it goes** (not beside where you looked: that could end up straight behind it). One with a play of its own (held, aimed, steered) never turns your view | `FightCam.ult`, called by `UltFx.call`; `PlayerCamera.look()` is the way the player really looks |
| The body hangs while time is slow | `PlayerAnim.slow(model, seconds, rate)` |

- **A fault found on the way, in the game since 30 December:** `FoeBody.arm` asks a foe's model for an attribute, and `BlowSteer` and `HitFeel` handed
  it a bare `{ PrimaryPart = ... }`. Every blow of yours died on it inside a `pcall`: no turn to the foe, no step in. They hand over `FoeBody.seen(model, root)`
  now, and `tests/blow_steer_check` runs with the real `FoeBody`.
- **Two more:** a beam ultimate began behind your own back, so the rule that keeps effects from covering you (`inWay`) made the whole beam see-through 0.3 s
  after it came; it opens out of your hands now (`lane` in `UltFx`). And floors of cobblestone, asphalt, brick, earth and sand broke into white shards of
  light (`FIRM` in `FxFigure`).
- Look at it: `lune run tools/ingame/play combat_show OUT` with `PART=string|perfect|left|right|back|through|skill|ult CLASS=... RANK=1..6` (`HELD=1.3`: hold the key; `ULTS=1`: what an ultimate asks for); `TRACE=1` prints which way you
  face against every foe near you. All dodges on one sheet: `lune run tools/avatar/dodge_sheet.luau -- all OUT.json`.
- Tests: `fight_show_check`, `blow_steer_check`, `anim_check`.

## 41. Shorter bosses, a first hour with more in it, two ranks at once (2 January)
The owner: "bosses take SUPER long", "the bosses are also a little too strong", "make the huntere a tinyy bit stronger", "a littl boring now early game", "give
low levels a faster chance to double rank up".

| What | Where |
|---|---|
| Bosses: less Health, fewer changes of phase, and a long fight tires it (by the clock alone, the same for everybody) | `Scaling.EASE`, `PHASE`, `TIRE` |
| What every boss takes off you, in one place: 13% less, 7% less at the end of the game | `Scaling.BOSS_BITE`, asked once, in `strikePlayer` (`m.boss`, `m.mid`, `m.worldBoss`; `m.top` is the Measure's). Anything of a boss that doesn't go through there asks `Scaling.bossBite(m)` itself |
| Old Bellows on a quiet day: Health and blows by how many stand there | `Scaling.BELLOWS` (`hp`, `each`, `blow`) |
| Every Hunter: blows 10% harder, 8% more Health | `Scaling.EDGE`, on in `Power.luau` after the model's own ladder |
| E and D Gates: six moods, never the same one twice running; **the dare** (E to C): a ring of light by the way out of a won hall. Step in and the next fight is the dare (a clock, half your Health at the end, a giant, all at once): a chest and a star. Walk past and nothing happens | `HunterLive/DungeonEarly.luau`; `Early.forceMood`, `Early.forceDare` for tests and films |
| **Two ranks at once**, once in a life, E, D and C: stars for a Gate over your rank (2), a clear graded A or S (1), a dare won (1) | `HW.leapGate`, `HW.leapNeed`, `HW.reassess`; numbers `leap` in `Spec`; `life.gw.leap`, flag `double_ranked`. Nothing for being carried, for a story Gate or for under 40% of a fair share |
| A cast that ends without a blow comes down; it was dropped in one frame (every roar in a change of phase) | `castWas` in `client/MonsterAnim.luau` |

- Look at it: `DARE=giant lune run tools/ingame/play early_dare OUT`.
- Tests: `early_gates_check`, `double_rank_check`, `scaling_check` (it prints how many mistakes a Hunter survives), `boss_scenes_check motion` (every boss, every frame of its scenes),
  `play_pace_check plain DIFFICULTY weak 1 2 3` (seconds for an ordinary player in poor gear).
