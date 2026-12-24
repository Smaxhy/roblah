# Skyline open tasks

[Build overview](README.md) · [Testing](TESTS.md) · [Original request history](../REQUESTS.md)

Use this list as the starting point for the next session. Rows are open until the acceptance check is recorded. Suggested ownership is for coordination, not a claim that another developer is already working on the task. Keep the game challenging and make the next action easy to understand.

## P0 — Before a public update

| ID | Suggested lead | Work remaining | Evidence needed to close |
| --- | --- | --- | --- |
| 01 | Both | Integrate Claude's current code and Skyline on a separate branch. Resolve conflicts around saves, bosses, NPCs, UI, movement, admin and economy. | A combined commit, clean test results and a test save that loads, advances and rejoins with gear, guild and story state intact. |
| 02 | Codex | Test boss cameras and rig movement in Studio. Reproduce the reported broken intros with slow streaming. | Full, Short, Off, Skip, boss death, player death, reset and back-to-back encounters always return camera, input, FOV and HUD. No rig freezes or abandoned effects. |
| 03 | Both | Test a solo Gate, two clients and a full party. Verify server damage, late entry, death, disconnect, revive and payout. | Warnings match damage, each beat hits at most once, HP percentage survives late entry, no duplicate rewards or blocked exit. |
| 04 | Codex | Profile loading, lighting, combat and street wars on a low-end phone and desktop. Check clocks during cold join and repeated transitions. | Record device, graphics setting, first interactive time, frame times, memory and active effect counts. Identify spikes, fix regressions and repeat. No sustained growth after five cycles. |
| 05 | Claude | Verify pass ownership, inactive slot wipe and account entitlements using disposable test profiles. | Correct experience and product, cancelled purchase safe, ownership survives rejoin, active and stale wipe requests rejected. No real purchase needed for the mock checks. |
| 06 | Both | Confirm all referenced mesh, sound, animation and image assets load with the experience's permissions. | Clean Studio Output and a list of asset IDs requiring replacement. Check the intro music handoff, silent fallbacks and phone audio mix. |

## P1 — Highest gameplay priorities

| ID | Suggested lead | Work remaining | Evidence needed to close |
| --- | --- | --- | --- |
| 07 | Both | Make each boss recognisable without a title card. 310 distinct combos still reuse poses and effects. Start with Wyvern Queen, Lich Archivist, Hollow King, Jeju, Saltwind, Big Hunt and the Crowns. | Track one row per boss in [the catalog](BossBook.csv). Record entrance, movement, attack tell, counterplay, phase, defeat, VFX and SFX. Blind comparisons should identify the boss without colour or name. |
| 08 | Claude | Extend phase-specific tactics beyond the 57 catalog entries with extra attacks. Review generic rank attacks and duplicate world event profiles. | Each boss has a distinct decision for the player, readable safe space, and an alternative to repeating the same opening. Test close, ranged and grouped targets. |
| 09 | Codex | Give cave networks, imperial cities, forest ruins and underwater halls their own silhouettes, landmarks and navigation. | Built and tested offline (arena_check, dungeon_build_check, dungeon_routes_check, world_gaps_check); a walk in Studio is still open. Walk every exit, flank path, elevated spawn and bridge. No floating walls, empty lanes, unreachable mobs, camera traps or signs pointing into scenery. |
| 10 | Both | Complete and verify the Double Dungeon concept. Audit forest survival, harder puzzles, recoverable failure, guaranteed S-rank enemies and co-op scaling. | Verify generated encounters across entry ranks. All Double Dungeon enemies meet the requested rank. Solo and groups can solve each puzzle with in-world clues. A disconnect cannot trap the party. |
| 11 | Codex | Refine flight and animation based on playtests. Check bank transitions, hover, dive recovery, ground probes, wall and water contact, capes and weapons. | R6 and R15, keyboard, controller and touch. Landing on roofs, bridges and slopes is reliable. Cinematics and combat cannot steal controls. Check cooldowns after relaunch. |
| 12 | Both | Continue enemy intelligence. Test healer protection, ranged sightlines, pack flanking, target sharing, retreat and reinforcement pacing. | Eight-player raid and alley fights with no wall attacks, prolonged stacking, stuck mobs or skating bosses. Check idle, walk, cast, stagger and fall at full scale. |
| 13 | Both | Expand mid- and high-rank skills, weapon styles and ultimates. Audit subclasses, S+ through Monarch progression, summons, switching and leaderboard credit. | A distinct input and tactical purpose per class. Test non-beam ultimates, slashes, weapon collisions and city-scale attacks on reduced graphics. Confirm correct PvP boundaries. |
| 14 | Both | Finish city and island passes. Review the number of starting cities, architecture, routes, water, bridges, traffic, random text, volcano, coastlines, camps and ferry travel. | A first-time player can reach housing, guilds, shops and ferries without guessing. Both islands remain explorable outside raids. Outdoor mobs respawn and give correct credit. |
| 15 | Both | Deepen invasions, street wars, rogue S-rank attacks, guild conflict and the effects of rescue decisions. | Verify civilians, building loss and recovery, opt-in rules, allies, party credit and cooldowns. Check endings change later dialogue, objectives or rewards. No overlapping emergencies that strand players. |

## P2 — Progression, polish and ongoing content

| ID | Suggested lead | Work remaining | Evidence needed to close |
| --- | --- | --- | --- |
| 16 | Both | Improve the first ten minutes, story recaps, family businesses and personal arcs. Reduce repeated yearly crises and clarify consequences. | New players can explain who they are, what happened and their next goal. Check different family states, missing relatives, rescue follow-ups, civilian routes and old saves. |
| 17 | Codex | Review Goals, Bonds, character selection, guilds, forge, Taxi, shops and phone layouts. Audit obsolete Hub, Work, Travel, Friends, potion and city weapon controls. | No clipped text, dead buttons, duplicate entry points or missing routes. Preserve friend invites, travel and potion purchasing when removing shortcuts. Test a small screen and controller focus. |
| 18 | Claude | Balance potion price, strength, cooldown and stock, five-star weapons and armour, enchant choices, forge costs, loot and weapon chest rarity. | Compare median time to upgrade, survival and damage at early, middle and endgame ranks. Confirm duplicate, insufficient funds and inventory-full requests are safe. |
| 19 | Both | Expand purchased homes, private forges, enchanting rooms, guild buildings, party travel, guild wars and PvP. Decide what survives a new life or server. | Test invitations, permissions, leader departure, rejoin and rivals. Verify safe-spawn protection and no public street obstruction. Document the chosen persistence model. |
| 20 | Codex | Character and equipment art. Review outfits, body scales, hair, accessories, cape motion, crystal models and weapon carry poses. | Check whip coil, closed parasol, warhammer beak, lotus leaves and shield axes from [the previous art list](../CHATGPT_TASKS.md). No clipping through bodies while running, flying or attacking. |
| 21 | Codex | Add more music and sound variety. Improve hit feedback, elemental effects, scene transitions and options for reduced flash, shake and particle load. | No repeated music restart on join, no overpowering combat mix and no loss of critical attack warnings at the lowest quality. Confirm rights and delivery for every new track. |
| 22 | Claude | Audit admin menu, Forge, Gate police, leaderboards, event catalog and rare rogue spawns. Check the request for hundreds of new events against actual playable events. | Server rejects unauthorized and stale actions. Record verified counts by type and exercise start, cancel, timeout and cleanup. Do not count text variants as separate live events. |

## Recording work

For each task add the owner, branch, commit, device, reproduction steps, before and after result, test evidence and unresolved edge cases. Keep a task open when only the offline test has passed and the acceptance check requires Studio.
