# Skyline verification

[Handoff](README.md) · [Tasks](TASKS.md) · [Recorded output](offline-results.txt)

## Evidence

- All 109 scripts in the [packaging inventory](source-manifest.csv) compiled. The packaging check compared their source with the place, kit model and Studio plugin. All 57 ZIP entries were checked. The inventory covers the cumulative build changes, not every module in the repository.
- Compared source and tests against the tree at [866f9de](https://github.com/Smaxhy/roblah/commit/866f9de65d1797ebd70ffcdab0bc5dcab1fad133), allowing CRLF versus LF. No tracked source or test differences were found.
- All 11 focused suites passed. Their output includes 310 catalog profiles, 375 staged sequences, flight from 20 to 144 Hz, 43 personal story routes and the four Line Nine chapters. The animation tests check code, transforms and cleanup. They cannot judge how a scene looks or feels.
- During development the Lune checks for boss games, dungeon scaling, dungeon routes, dungeon types, group dungeon, NPC AI and combat FX passed. The type check exercised 54 dungeon kinds. These checks ran at different points in development. The group test was rerun after correcting NPC targeting, the board update and the simulated server clock.
- Content validation loaded 4,380 events, 518 activities, 13 careers and 7 origins. The 3,000-life run had no final result at handoff. Recheck for a final OK before recording a pass.
- No live Studio or published-server result is claimed. The group test uses a simulated open floor. Confirm actual geometry, device performance, replication, streaming, audio and paid entitlements separately.

## Repeat the checks

Run from the repository root using Node.js, Luau CLI and Lune on PATH. The focused checks create temporary files. Run sequentially in a clean working copy.

```powershell
$ErrorActionPreference = "Stop"
foreach ($suite in "flight","avenues","pursuit","depths","reign","siege","horizon","arcs","crossing","boss-sequences","citadel") {
    node "tools/check-$suite.cjs"
    if ($LASTEXITCODE) { throw $suite }
}
foreach ($suite in "boss_games_check","dungeon_routes_check","dungeon_scale_check","dungeon_types_check","group_dungeon_check","npc_ai_check","combatfx_check") {
    lune run "tests/$suite"
    if ($LASTEXITCODE) { throw $suite }
}
lune run tests/run 3000
if ($LASTEXITCODE) { throw "Life simulation failed" }
```

Read the whole output for warnings and runtime errors even if the exit status is zero. The life simulation can take much longer than the focused checks. The initial content count alone is not a pass.

## Studio playtest order

1. **Cold join.** Test a new profile and an existing save. Verify that loading hands off once, music continues, language is clear and the next choice is visible on a phone.
2. **Solo boss.** Set Full. Start before the body streams in. Skip during each beat in separate runs. Check death, reset, late entry and camera return. Repeat in Short and Off. Inspect foot contact, arena visibility, first impact and the second phase.
3. **Party Gate.** Start solo, join from a second client, add more players, then disconnect one mid-attack. Check HP percentage, reinforcement pads, line of sight, dodge windows, combo credit and loot. Walk both sides of a split room, a ramp and a void bridge.
4. **Flight.** Test both rigs and all input types. Dive under a bridge, bank near a wall, stop on a roof and land in water. Exhaust boost, toggle flight and check charge. Enter an arena, Gate and cinematic while moving. Verify camera and input recovery.
5. **Public events.** Rally a friend to Old Crowns and Line Nine. Save a building and lose another. Confirm reconstruction when clear. Test a failure, replay, first win, repeat reward, journal entry and locked decision. Check both island camps and guardian resets.
6. **Progression.** Switch Monarch, change gear, enchant armour, visit a private forge and join a guild. Confirm state after reconnect. Test a cancelled checkout and disposable inactive-slot wipe without making a real purchase.
7. **Performance.** Capture Studio Output and profiler readings on cold start and after five repeated transitions. Check distant lamps, frame times, memory, part counts, concurrent sounds and lingering effects.

Report the task ID, commit, device, graphics level, number of players, steps, expected and observed outcome, Output and supporting capture. Remove account details and private data before attaching evidence.
