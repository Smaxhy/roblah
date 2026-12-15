# Tasks for ChatGPT (working in the owner's Roblox Studio)

Claude builds features in this repo from the cloud and can't see Studio. Your job is the
Studio side: run the game, find what breaks or looks wrong, and write it down so Claude can fix it.

## Rules (always)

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
3. Ageing years, events, Rank Day at 12 (orb cutscene), licence at 16.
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

## 5. Small fixes you can make yourself

Only small, safe ones you can check right away in Studio (a wrong number, a typo, a UI position).
Put each one in its own commit on your branch and list it in the report. Leave big systems
(abilities, forge logic, dungeons, events, story) to Claude.
