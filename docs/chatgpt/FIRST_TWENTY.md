# The first 20 minutes of BitLeveling

## Where I got stuck following the game

I followed the cards, prompts, doors and goals in the Lune game and UI tests. This is a scripted walkthrough. A first-time player still needs to try the route in Roblox Studio.

| Moment | What got in the way | What changed |
| --- | --- | --- |
| Birth | A long introduction put the family choice at the bottom of the card. The next goal said to grow up but opened a list of goals. | The five opening stories get to the choice sooner. After the card, tapping the goal advances a year. |
| Ages 1–5 | Rank Day felt far away. There was no hint that I could play before then. | The goal tells me what age comes next and previews the street game at five. |
| Ages 6–11 | Ignoring DO left the same suggestion up for years. Some stories repeated the setup across several choices. | DO opens directly at six. If I keep growing, the game previews the siren when it fits the year, then the race. The first Gate news and four childhood stories have shorter introductions. |
| Rank Day | The orb description buried the rank. Leaving the license behind could hide the way to get it. | The rank appears sooner. I can still take the free license from the life screen that year or keep living as a civilian. |
| Leaving home | The hint pointed at the city instead of the shortcut. A high rank could take me past the short first dungeon. | NEXT GOAL takes a new Hunter to a free E-rank Gate. The tip points at the shortcut when available. |
| At the light | I could arrive before the entry prompt existed. A map tip competed with the door. | The prompt is ready on arrival. The hint says to hold the entry button. Leaving without a win keeps the first lesson available. |
| After a win | A chapter errand or spare skill points could hide the next Gate. With two fast wins the Journal still said to clear Gate 2. | The life screen counts wins out of five, including the latest win before the Journal updates. Solo results with two doors name the upcoming Gate. Rank letters still get priority. |
| Gates 2–5 | A move name could repeat, school requests were long on a phone, and the two crystal messages were easy to confuse. | The goal names a move when it is due. Shorter school goals say what to do. The pickup text distinguishes a sale from a crystal kept for crafting. Ordinary goals resume after five wins. |

## Timing and limits

The same 12 simulated lives were measured from birth with `lune run tests/first_hour_check 12`. The timing model allows 4.5 words per second, 1.2 seconds per press and extra time for a beginner's movement. It excludes character creation and loading.

| Measure | Before | After |
| --- | ---: | ---: |
| Latest first playable walk | 63 s | 60 s |
| Mean time to license | 7.2 min | 6.7 min |
| Mean time to first Gate | 7.9 min | 7.4 min |
| Most ordinary cards before the license | 24 | 24 |

In `lune run tests/mid_road_check 1 loud`, one Hunter visited The Night School, The Toy Box, The Paper Garden, The Slime Caverns and The Goblin Bazaar at modeled minutes 8, 10, 13, 16 and 19. The test drives the server and clears enemies automatically. It checks the route and the words. It cannot establish how long a new player needs to win a fight.

`lune run tests/first_fight_check` starts with a licensed save. Continue, NEXT GOAL and entering the Gate reached a live monster in 4.6 simulated seconds. `lune run tests/first_five_check` checks the route, including a B-rank beginner, a previous retreat, the immediate door, the Journal refresh and the end of the guide.

## Studio playtest

1. Open the place locally. Use a fresh first life on desktop and repeat in the phone emulator. Start a timer at birth. Leave Skip to 12 alone. Check that the first street game starts within five minutes and a new player can tell what to press without coaching.
2. Try DO at six, then leave it alone on another run. Check the siren and race previews against what happens. On a birth before the Gates, check that a siren is never promised for a year before the first Gate.
3. Pick a class. Leave the license at the desk on Rank Day and take it from NEXT GOAL. Also try accepting it right away. Check the class still matches and the city never opens before twelve.
4. Try an E-rank and a higher-ranked newcomer. Press NEXT GOAL immediately. Look for one free E-rank door, one tip and a working hold prompt. Retreat and retry. The short pup rescue and simple controls should still be there.
5. Win five times. Try both routes out, a door straight on and EXIT followed by MY LIFE. Return home after the second win. Expect two of five and a way to the third, unless a letter is waiting. Read any letter and check the next goal again. Look for clipped words or tips covering a button, especially with a school task.
6. After five wins, look for a normal life or Hunter goal. Start a second life and check that its chapter goals still appear. With two players, verify that only someone who chose to follow goes through the leader's door.

The birthday-card limit in A8 is still open. This task does not change the yearly card budget.
