# Endless Tower

Open **More → Team** on a licensed Hunter's life screen. Pick **Climb solo** or form a team. Each teammate chooses **Ready for the Tower**. The leader has one minute to press **Start team climb**. Leaving or falling in the Tower ends just that Hunter's attempt. The others climb on. Use **Pull out** (on a phone, **Out**) and confirm to leave.

Every climb starts on floor 1. Five waves arrive at least 15 seconds apart. Finish within two minutes. You have six seconds between floors to leave before the next fight. Every five floors the enemies go up a rank until S. After 30, the same ranks keep getting stronger.

| Floor | Rule | Boss |
| --- | --- | --- |
| 5 | Twice as many monsters | |
| 10 | Enemies move faster | Yes |
| 15 | No potions | |
| 20 | Twice as many monsters | Yes |
| 25 | Enemies move faster | |
| 30 | No potions | Yes |

The rules repeat every 15 floors and a boss appears every 10. **More → Rankings → Tower** shows the highest completed floor. The Team page shows the personal best across lives. Practice climbs and teams with a modded life stay off the board.

## Studio checks

1. Load a save made before this update. Start with a licensed E-rank Hunter on **More → Team**. Expect a best of zero on a fresh record. Time how long each fight takes. Look for an honest early wall and a working retry. On a new life without a license, check that the climb controls are absent.
2. Use **Mod menu → New → Endless Tower** to jump to 5, 10, 15, 20, 30 and 31. Check the rules above. At 10, 20 and 30, watch the boss entrance and last hit. Try a Monarch on 30. Check that the floor and clock stay visible during the boss fight on a phone. Check that practice did not change your record.
3. In a two-client test, form a team. Cancel Ready, then ready up again. Start together and clear a floor. Disconnect the leader during combat, then repeat during the break. The other player must be able to finish, leave and retry. Also start two solo attempts and check that the players cannot see or hurt each other's enemies.
4. Let the timer expire. Let a monster defeat you. Pull out during a fight and during the break. Each time check your life, camera, lighting, controls, sound, and Team page. Check for abandoned rooms in Workspace → Dungeons.
5. On a normal life, clear a floor, leave and check Rankings. Repeat after loading another life. Check a reconnect and a second server only where saved data is already available. With DataStore access off the leaderboard stays in server memory.

## Automated checks

Run `lune run tests/tower_check`, `lune run tests/tower_balance_check`, and `lune run tests/tower_ui_check pc` and `phone`. The server test builds real rooms and advances the dungeon clock, clearing monsters by setting their health to zero. The balance check measures blows with the existing combat rig and estimates time against rank health at one hit per second. It omits skills, dodging, movement, incoming damage and boss pauses. The UI tests operate the Team sheet in the PC and phone harness. Studio still needs a hands-on playtest.
