# Weekly Gate

Open **More → Team → Weekly Gate** on a licensed Hunter. The solo race has one D-rank boss room, five minutes and the same two or three rules for every Hunter. The Team page lists them before you enter. **More → Rankings → Weekly Gate** lists the best times, fastest first. The weekly Crown Gate for Monarchs remains on its original page.

The server picks one of twelve schedules at midnight on Monday UTC. The room, guards and boss come from the regular dungeon builder. Elapsed time starts when enemies appear. The first clear each week gives three crystals for the current life. A new life keeps the time and reward record. A run still open at the reset can finish, but earns no time or prize for the new week.

## Studio checks

1. Open **Mod menu → New → Weekly Gate**. Compare the rules with the enemies, damage and potion supply in the room. Finish it. The practice run should leave the board and crystals unchanged.
2. On two normal lives on different accounts, compare the room, boss, rules and guards. Try a slower clear, then a faster one. Check the clock down to hundredths of a second, the ordering under Rankings and the first three crystals. Repeat on another life and check that it cannot claim them again.
3. On PC and a phone, check the clock and rules while the boss bar is up. Leave during the introduction and after a loss. Check the camera, controls, sound and a retry. If data access is already available, compare results between servers.
4. The automated Monday check uses a simulated clock. For an actual crossover, leave the panel, reopen it after midnight UTC on Monday and verify the new rules, empty board and fresh reward.

Run `lune run tests/weekly_gate_check`, `lune run tests/tower_check`, `lune run tests/tower_ui_check pc` and `lune run tests/tower_ui_check phone`.
