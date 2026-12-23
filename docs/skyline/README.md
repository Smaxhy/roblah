# Skyline handoff for BitLeveling

**Branch** `codex/jeju-city-guide` · **Game source** [866f9de](https://github.com/Smaxhy/roblah/commit/866f9de65d1797ebd70ffcdab0bc5dcab1fad133) · **Status** Unpublished Studio build

[Open tasks](TASKS.md) · [Test plan and results](TESTS.md) · [Boss attacks and dodge hints](BossBook.csv) · [Build downloads](../../builds/Skyline/README.md) · [Source inventory](source-manifest.csv)

## Start here

1. Download the [place](../../builds/Skyline/BitLeveling-Skyline.rbxlx) and open it in Roblox Studio. To inspect the models, textures, mesh exports and historical notes too, use the [complete ZIP](../../builds/Skyline/BitLeveling-Skyline.zip). The place inside the ZIP is the same build. Use one copy.
2. Play on a test profile. Set cutscenes to **Full**. Short mode deliberately uses a card for dungeon boss intros. Use a second client for co-op, streaming and camera tests.
3. Try a regular Gate, a phase change, a city emergency and a flight landing. Record problems in [the task list](TASKS.md) with the steps in [the test plan](TESTS.md).
4. For code changes, start from the branch source. The checked-in place and ZIP are snapshots and do not automatically absorb later commits.

## Working with Claude

The historical [handoff](../HANDOFF.md) describes Claude's branch. This page describes Skyline. Neither implies a merge. Check the current heads before integration. Older release notes in the ZIP describe their own builds. In Skyline, **Y dives, N brakes, C dodges** and the catalog has **310 profiles**.

- Suggested split for the next pass — Codex handles scene direction, dungeon geometry, animation, VFX, UI and flight feel. Claude handles combat rules, save data, economy, guild persistence, progression and event scheduling. Confirm ownership in the task before concurrent edits.
- Review both branches together around `Dungeon`, `EncounterScore`, `HunterLive`, `WorldBoss`, `Npcs`, `Movement`, `WorldStory`, the admin tools and both server init scripts. Skyline contains server changes alongside presentation work.
- Preserve the server's attack shape, position, direction, time and per-beat hit tracking. Keep the three hints in order with the marks. Preserve scene IDs, body references, skip cleanup, player settings and the server's entitlement checks.
- Use a separate integration branch for the combined game. Compare the source trees and test save compatibility before publishing. Do not import a whole place over another developer's newer work.

## What is in this build

| Area | Player experience and source entry points |
| --- | --- |
| Boss fights | 310 different ordered attack combinations use shared mechanics. 57 named bosses have additional phase attacks. Four island sequences and four Line Nine sequences bring the tested scene total to 375. The Big Hunt and Saltwind event reuse catalog profiles. Start with [EncounterScore](../../src/server/HunterLive/EncounterScore.luau), [BossDance](../../src/client/BossDance.luau), [Cinematics](../../src/client/Cinematics.luau) and [WorldBoss](../../src/server/HunterLive/WorldBoss.luau). |
| Dungeon combat | Read the red floor marks, dodge, then counter during the opening. Heavy hits, finishers and counters break guard. Extra players change health and reinforcement pressure. See [Dungeon](../../src/server/HunterLive/Dungeon.luau), [GuardBreak](../../src/server/HunterLive/GuardBreak.luau) and [MonsterAI](../../src/server/HunterLive/MonsterAI.luau). |
| Dungeon spaces | Terraces, ramps, protected flank paths, void crossings and theme-specific walls. The client limits distant dungeon lamps. Start with [DungeonBuilder](../../src/server/HunterLive/DungeonBuilder.luau), [ChamberArt](../../src/client/ChamberArt.luau) and [DungeonMood](../../src/client/DungeonMood.luau). |
| Flight | After unlock, V toggles flight, Space climbs, Y dives and N brakes. Sprint boosts. Touch has climb, dive, boost and brake. D-pad left toggles, right climbs and down dives. Dive momentum carries into glide. Check [Movement](../../src/client/Movement.luau), [Slipstream](../../src/client/Slipstream.luau) and [ShiftLock](../../src/client/ShiftLock.luau). |
| City and islands | Look for the station, port, courts, side roads, bridge arches and river traffic. Jeju and Saltwind have outdoor camps and guardians. The timed Saltwind rescue is separate from normal travel. See [Map](../../src/server/HunterLive/Map.luau), [CityBlocks](../../src/server/HunterLive/CityBlocks.luau) and [IslandRaids](../../src/server/HunterLive/IslandRaids.luau). |
| Old Crowns | Finish the life arc, then open City → Defend City. Friends on the server can rally. Protect two districts, rescue civilians, interrupt the siege and regroup at the plaza. See [CrownSiege](../../src/server/HunterLive/CrownSiege.luau) and [Arcs](../../src/server/HunterLive/Arcs.luau). |
| Line Nine | City → Street War has four chapters. Defend an exit, restore relays, hunt couriers and hold a seal. Stand in a gold circle for three seconds to save a block. A victory unlocks a lasting engineer or hunter choice. See [StreetWar](../../src/server/HunterLive/StreetWar.luau) and [WarDesk](../../src/client/WarDesk.luau). |
| Life and lore | Goals → Story so far tracks choices. New lives have earlier major arcs, six personal mysteries and two city side stories. Family and guild eligibility affect which events appear. See [WorldStory](../../src/shared/Games/BitLeveling/WorldStory.luau) and [family events](../../src/shared/Games/BitLeveling/Events/WS_Family.luau). |
| Classes and gear | After the SSS+ trial, Class → Switch Monarch changes paths outside combat. Each path keeps a separate move bar. Summoner uses Q, E and G. Five-star weapons enable Starfall. Armour inscriptions can raise stars. Renovation tiers two and three add a private forge and enchanting room. |
| Friends, homes and guilds | Guild → Roster supports team formation. Garden Court houses and guild entrances are separate from the central streets. The leader can buy the lodge and watchtower. Membership is server-specific and upgrades are tied to the leader's life. Confirm the intended persistence model before changing saves. |
| Slots | Three free slots and three additional slots via pass `75089933405510`. The numeric ReplicatedStorage attribute `ExtraSlotsPassId` overrides it at startup. Zero disables checkout. Verify the pass and experience in Roblox before sale. Wipe is permanent for an inactive slot. Only test it on a disposable save. |

## Limits

The scene count includes alternate attacks. It does not represent 375 different bosses or individually animated mesh assets. The animation library, camera logic and many visual effects are shared. Some projects in the backlog are design requests without a verified implementation. See the acceptance checks before marking them complete.
