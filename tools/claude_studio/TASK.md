# BitLeveling: work directly in the user's Roblox Studio

You are running on the user's own Windows PC, connected to their open Roblox Studio through the
`Roblox_Studio` MCP tools. The user wants you to fix and test their game, BitLeveling, directly in
Studio. Talk to them in short, simple words.

## 1. Check the connection first (do this before anything else)
- List the Studio sessions and find the BitLeveling place: it has
  `ServerScriptService.LifeSimKit` with `Shared`, `Server` and `Client` inside. Tell the user the
  place name and id. If more than one place is open, ask which one. If Studio isn't connected,
  find out why and stop before changing anything.
- Run this read-only check in Studio (edit mode) and show the user the result. It says whether
  the place is published, whether Roblox allows the mesh building, and which uploaded models the
  place has:
  `check.luau` in this folder (the same file is `tools/studio_bridge/check.luau` in the repo).

## 2. Get the game's source
The game is built from code in the user's GitHub repo, not edited by hand in Studio. Changes made
only inside Studio are lost the next time the place is rebuilt, so fix the source:
- Clone `https://github.com/smaxhy/roblah` into `./roblah` (branch `claude/ecstatic-davinci-cwtaud`),
  or `git pull` it if it's already there. Read `docs/HANDOFF.md` first.
- The place is built with Rojo from `games/BitLeveling.project.json`. Install Rojo, run
  `rojo serve games/BitLeveling.project.json`, and help the user connect the Rojo plugin in Studio,
  so your code changes show up live in their open place. (If Rojo can't be used, update the
  matching scripts through the MCP and copy the same change into the repo.)
- Another Claude session in the cloud also pushes fixes to that branch. `git pull` before you start
  and before every push. Never force-push. Commit small, clear commits and push them, so both
  sessions and the next game build keep your work.
- Tests run with `lune` (see HANDOFF). Run the ones that touch what you changed.

## 3. Rules that always apply
- Canon Solo Leveling world: the player is never Sung Jinwoo, the System or the Shadow Monarch. No
  canon guilds or characters as friends, rivals or bosses. Canon events appear only as news.
- Roblox-safe: no gore, romance, alcohol, gambling, drugs, profanity or self-harm.
- Short, simple words for young players.
- Characters are blocky R6 with no hands, a round head and anime faces. One character everywhere.
- Nothing from the user's old "City" game.
- Don't publish the place, don't upload paid assets, don't touch other places, don't reset saves.
  Ask the user before any upload to their account.
- Never say something is fixed because it compiles. Test it with Play in Studio, read the Output,
  and tell the user plainly what you saw and what you couldn't test.

## 4. The work, most important first
Pull first: the cloud session is already fixing several of these, so test what's on the branch
before rewriting it.
1. Play-test and fix: entering dungeons; leaving the city and getting back in; being put in guilds
   you didn't choose (or that don't exist); items and inventory; skills and click attacks;
   animations; icons that don't show.
2. Models: the Blender models (weapons, monsters, bosses, buildings) must show in game. Find out
   why they don't in this Studio (published? mesh API allowed? ids?) and get them in the fastest
   way, in batches, not one by one. Weapons must show in hand.
3. Opening: clean intro, an obvious skip button, ONE Gate on the ground (not two, none floating),
   much less neon glow and bloom. Country and city picking, faces, limbs, outfits and gear must
   show in the creator, previews and in play.
4. Rank Day: a required Hunter test at 12 with an animated grade reveal; S-rank makes the server
   news. The city only opens after you have your rank and Hunter licence. Levelling, skill points
   and "what to do next" must be obvious on PC and phone.
5. The life screen: a much clearer layout, a bigger and easier skill tree (moves, magic, strong
   moves), a working bag with equip and use, clear mana-crystal pickups and drops, a simple auction.
6. The city: you spawn in a home; distinct districts with detailed shops, tall buildings,
   crosswalks, coloured fronts and calm night signs. Gate scenes: police and tape load, crowds run
   away from the Gate (never from inside it). Dying in the street ends the life with a clear
   explanation and a real penalty.
7. Friends: 16-player servers, travel between cities and countries, crew invites, group raids. Red
   Gates, big hunts, bought and rare Gates, proper Double Dungeons and dungeon layouts, world events,
   and strong animated group bosses (too strong to solo) with rare, enchanted drops.

Keep a checklist as you go, and after each step tell the user what you changed, what you tested in
Studio, and what's left.
