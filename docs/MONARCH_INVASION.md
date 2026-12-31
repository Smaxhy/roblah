# The Monarch Invasion: plan

The hourly event the owner asked for on Dec 25. This is the plan it was built from, brought up to date as it was built. How far it is: at the end.

## What a player sees

| Time | What happens |
|---|---|
| 0:00 | The sky cracks over a wide crossing with houses round it. One warning, big letters across the sky, a countdown of 60 seconds, a beam over the place. |
| 1:00 | Four to seven Gates open in the sky. Three waves drop out of them, two ranks under the crowd's own, then one, then its own (a C-rank city gets E, D, C): big bosses, each with a pack. A counter says how many are left. |
| about 3:00 | The last one falls. Everything goes quiet for four seconds. |
| right after | The Monarch comes down. The street breaks under it, buildings near it become ruins, its Health bar runs across the top of the screen. Stage 1. |
| at 50% Health | Everybody sees the same 10-second scene: the Monarch against the player who did the most damage in stage 1. |
| after it | Everybody stands where they stood. The Monarch has its second form, faster and with new attacks. Stage 2. |
| the end | It falls. A results plate shows your damage, your place and what you got. The sky heals, the buildings come back. |

- It comes once an hour on every server, at the same minute everywhere, so friends can plan for it. A server with nobody in the city skips it.
- Only whoever is out in the streets is in it. Nobody is pulled out of anything: at home or on an island you get one small line, in your life it is a line of the news, in a Gate or a duel you hear nothing. Step into the street and you are in the right part of it at once.
- Every blow counts, whatever your rank (`Config.level`). An S-rank hits as hard as 38 C-ranks, an E-rank as a tenth of one. In an invasion the ranks are drawn together: in a C-rank street an S-rank is worth three C-ranks and an E-rank nearly half of one. So a street of mixed ranks has a real fight, and somebody on their first day matters in it. Alone, or among your own rank, nothing changes. Its attacks take a share of your own Health, so they are no worse for a new Hunter than for anybody.
- Whoever goes down in it is carried out by the medics and stands at the edge of the fight again, whole, 4 seconds later (7, 10, at most 13 the next times). It is never the end of a life: it comes to everybody's own street, and it is hard on purpose.
- The Monarch has the crowd's own rank for one or two Hunters, one rank above it from three on.
- How long it takes (`tests/invasion_play_check`, quick Hunters who miss nothing): about 7 minutes for one Hunter, about the same for a full server. A real crowd needs longer.
- How dangerous the Monarch is (Dec 30, "more stronger and destructive"): see "Its strength" and "What it breaks" below.
- Admins can start it, jump to any part and stop it from the mod menu.

## States

`idle -> warning -> waves -> hush -> arrival -> stage1 -> scene -> stage2 -> ending -> cleanup -> idle`

One table on the server holds the state and the server time it began. Players who join late get the same table, so they see the right part.
Every state has a longest time. If one runs out (nobody fights, the boss can't be reached), the event goes to `ending` and cleans up. A failed invasion costs the city nothing for good.

## Files

All new files are in folders of their own. The parts that exist are used as they are.

**Server: `src/server/HunterLive/Invasion/`**

| File | Does |
|---|---|
| `init.luau` | The event manager. States, the hourly clock, joining late, admin commands. Registers with `Events.luau` as the kind `monarch` (`invasion` is the Old Crowns'), so no other big event starts on top of it. |
| `Waves.luau` | The sky Gates and what drops out of them (`Npcs.spawnMonster`, `MonsterAI`). Counts what is left. Stragglers walk to the fight, so nobody hunts for the last one. |
| `Tally.luau` | Damage per player and stage, healing and guarding as well. Picks the scene's lead, works out shares. |
| `Ruin.luau` | Swaps buildings for ruins and puts them back (`Map.collapseNear` with a list of its own), cracks and craters in the street. Never a shop, a station or a building with somebody in it. |
| `Smash.luau` | What its blows break in the street: cars, lamps, traffic lights, trees, hydrants, holes in walls, the road, the top of a tower. One list, put back piece by piece at the end. |
| `Monarch.luau` | The boss. Both forms, its attacks (each marked on the floor first), its Health for who is there (`Scaling.OPEN`). |
| `Scene.luau` | Runs the shared scene: freezes both sides, sends the start time, puts everybody back. |
| `Spoils.luau` | Rewards and drops by class. |
| `Gifts.luau` | The power each Monarch leaves in its weapons: one lid on all the damage it adds. |

**Shared: `src/shared/Hunter/Invasion/`**

| File | Does |
|---|---|
| `Config.luau` | Every number: times, waves, Health, chances. |
| `Hooks.luau` | The one file for own animations, sounds, particles and sky pictures. |
| `Lords.luau` | The Monarchs that can come: name, look, colours, attacks, second form. |
| `Regalia.luau` | Their armor sets and weapons for each class, and those items' moves. |
| `RuinKit.luau` | What a building's ruin is made of: broken walls in its own color, torn edges, floors, beams. |

**Client: `src/client/Invasion/`**

| File | Does |
|---|---|
| `init.luau` | Listens to the state and starts or clears the parts below. |
| `SkyTear.luau` | The cracked, glitching sky and the letters in it. |
| `Hud.luau` | One band across the top: countdown, enemies left, the wide Health bar. Under it: what the Monarch does and the way out of it. |
| `Plate.luau` | The results plate, once, after its fall. Something of the Monarch's own lies behind a shut band that opens on it. |
| `Body.luau`, `Poses.luau` | The Monarch's body as you see it: how it falls, stands, winds up and strikes. |
| `Blows.luau` | What its attacks look like: bells, glass, seeds, water. |
| `Broken.luau` | What breaks and grows: slabs of street, spikes of ice, blades of grass, glass. Made of wedges and shards, never of plain blocks. |
| `Gifts.luau` | What the gifts of its weapons look like, for you and for whoever fights beside you. |
| `Kit.luau` | Small tools the others share. |
| `Song.luau` | Which music fits: the street fight under the waves, silence before it lands, the biggest track under the second form (`client/MusicWatch` asks). |
| `Impact.luau` | What a blow on the Monarch feels like (`HitFeel`): a short freeze, sparks along the blow, shake by damage. |
| `Duel.luau` | The scene (`Cinematics`, `BossSet`). |
| `SmashView.luau` | How cars fly, lamps fall, walls burst, the road opens and a tower's top slides off; what burns there until the end (at most 7 fires, 2 on a weak device). |
| `RuinView.luau` | Smoke, dust and falling pieces, fewer on weak devices. |
| `Clear.luau` | What the Monarch broke and lies between the camera and you, or right before the lens, is seen through (a fifth of it stays) as long as it lies there. The event's own folder, and the street lamps round it (`Clear.LAMPS`, `Clear.SLIM`). |

## What travels between server and players

All of it on the remote that exists (`Remotes.HunterLive`), under one key:

| Message | When |
|---|---|
| `monarch = { state = { id, name, lord, rank, at, floor, began, ends, ... } }` | every change of state, and to anyone who joins (`late`) |
| `{ left, of, wave }` | the counter, at most twice a second |
| `{ hp, max, stage }` | the bar, at most five times a second |
| `{ drop }`, `{ arrive }`, `{ attack }`, `{ soon }`, `{ land }`, `{ safe }`, `{ tired }`, `{ thrown }` | something falls, winds up, lands |
| `{ ruin }`, `{ back }` | a building breaks, and is whole again |
| `{ blow = { n, share } }` | to whoever struck it: how heavy that was |
| `{ down = { seconds } }` | to whoever went down |
| `{ scene = { startsAt, lead, ... } }` | before the scene, so every screen starts on the same moment |
| `{ result = {...} }` | the end, to each player their own |
| `{ off = true }` | it is over: everything of it goes |

Players never send damage. The server counts it, as it does today.

## The scene (10 seconds)

| Second | Shot |
|---|---|
| 0.0 | Black bars slide in. The Monarch, low angle. |
| 1.2 | The lead player, over the shoulder: a copy of their body, outfit and weapon. |
| 2.4 | Both walk toward each other, from the side. |
| 4.0 | Both vanish. A streak from each side. |
| 4.4 | They meet. White frame, black frame. Three clashes, the last one locks the weapons. |
| 7.2 | The lead's aura against the Monarch's. The lead is thrown back and lands standing. |
| 8.4 | The second form breaks out. Its name. |
| 9.6 | Bars slide out, the camera is yours again. |

- Nobody can be hurt while it plays, and nothing moves on the server.
- If the lead leaves in those seconds, the copy stays, so the scene never breaks.
- Under 15 years old, the lead is shown from further away and only guards. The story rules hold here too.
- Every player can skip it for themselves. They wait where they stood.

## Own animations, sounds and pictures

`src/shared/Hunter/Invasion/Hooks.luau` is the one file for it: a list with one line for each moment. Every line is `nil`, and an empty line uses the game's own. Put yours behind the `=` and it is used everywhere, for everybody. Nothing else has to change.

| Group | Names to fill in | What goes in |
|---|---|---|
| `sky` | `crack` the tear, `glitch` the flicker over it, `letters` the great words | a picture's id |
| `sounds` | `warning`, `tear` (looped), `gate`, `drop`, `arrival`, `hit`, `bigHit`, `fall`; in the scene `walk`, `vanish`, `clash`, `secondForm`; music (looped) `music1`, `music2` | a sound's id |
| `anims` | the star of the scene: `walkIn`, `blitz`, `clash1`, `clash2`, `clash3`, `thrown`, `roar` | an animation's id, made for an R6 body |
| `particles` | `aura1`, `aura2` round the Monarch, `playerAura`, `impact` your blow, `clash`, `landing`, `smoke` over a ruin | the name of something in `ReplicatedStorage > InvasionFx` |
| `on` | `state`, `sceneShot`, `hit` | a function of yours |

One example of each. The ids and names here are stand-ins: put your own there.

```lua
sky = { crack = "rbxassetid://YOUR_PICTURE_ID" }

sounds = { music2 = "rbxassetid://YOUR_SOUND_ID" }

anims = { clash3 = "rbxassetid://YOUR_ANIMATION_ID" }

-- in Studio: a Folder "InvasionFx" in ReplicatedStorage, with a ParticleEmitter named "MyAura" in it
particles = { aura2 = "MyAura" }

on = {
	-- called at every change: on the server and on every screen
	state = function(name, info)
		if name == "stage2" then
			print("the second form is out")
		end
	end,
}
```

What you upload has to be allowed for this game (your own, or the group's that owns it), or Roblox won't play it. A wrong id never breaks the event: every screen asks for all of them as the warning starts, says once in the output which one didn't come, and uses the game's own. `tests/invasion_hooks_check` fills in every line, once right and once wrong, and plays the whole event with it.

## Rewards

- Everybody who took part: money, XP and shards, by their effort for their OWN rank. Ten seconds of your own blows is enough to count; healing others and turning the Monarch's blows on your guard count too.
- The first three have first pick of an ordinary weapon (alone or with one other: one time in three).
- One roll each for the Monarch's own things, always for the class you play, never one you have. Chances are low (1 in 8 for the first, 1 in 12 for the next two, 1 in 40 for the rest), because the owner asked for rare drops.
- 24 armor sets (each Monarch, each class; five pieces with an aura, S-grade) and 24 weapons. In numbers a set is the same as the best one its class already has, so no limit moves. Every id starts with the Monarch's name.
- Three moves for each Monarch, taken from its own attacks. They are yours while you hold one of its weapons or wear four pieces of one of its sets. The first needs C-rank, the second B, the third A.
- One power for each Monarch (`Regalia.GIFT`), in all six of its weapons, in the way of each class: Corrow's Third Toll, Isaura's The Drop Above, Marrowen's What You Sow, Saverne's High Tide. Three ranks, by how far the weapon's first stat has come. It is worth 8 to 19 % of what a Hunter's own blows do, and `Regalia.LID` holds it there, whatever the crowd (`tests/regal_gifts_check`).
- What you got is shown on the results plate, and only there. Something of the Monarch's own gets a moment: a band stays shut while the numbers run up, a line of light opens in it, and there it is, turning.
- The collection book has the 24 weapons with the legendary arms, and the 24 sets in a part of their own, "Monarchs' Gear": found with the first piece, and it says how many of the five there are.

## Its strength

All in `Config.monarch`. Nothing in it scales to the player: four Hunters who are three times as strong fight the same Monarch.

- **Its Health** is a crowd's fight of about four and a half minutes. **It can't be burned down** (`burn`): a little under four thousandths of its Health a second goes through, with room for one good burst; of what comes on top of that nearly nothing counts. While it is out of breath (after its greatest attack) everything counts, so that is the moment to give it all you have.
- **Its blows** (`blows`) take 30 to 45 hundredths of a Health bar, its greatest one nearly 80 (never all of it from full Health). Somebody two ranks and more below it is let off a quarter of that (`gentle`). Marks, medics and "it is never the end of a life" are as they were.
- **It doesn't stand and wait**: pauses of 1.5 and 0.85 seconds, and in the second form two attacks in five follow at once (`pace`, `chain`).
- **The charge** (`rush` in `Lords`): somebody runs from it or shoots from far, or it hasn't done it for a while: a line on the floor, then it is there itself, the road torn open behind it. In the second form it stamps where it stops. **The stamp**: somebody stays under its feet: the ground under it, then the ground round it. Every Monarch has both, under names of its own.
- **To measure it**: `lune run tests/invasion_play_check -- 4 corrow boss 6 3 0.7` (four Hunters, only the Monarch, rank 6, three times a typical one's strength, who see seven marks in ten).

## What it breaks

All limits in `Config.smash` and `Config.ruins`. `tests/invasion_smash_check` breaks everything there is and compares the city before and after.

- As the sky cracks people run from their cars; up to eleven stand in the streets round it. A blow that goes through one throws it end over end, and it burns where it lands. The Monarch kicks away what it walks into.
- Lamps and traffic lights fall, trees go down, a hydrant sprays until the end.
- A heavy blow that reaches a house tears a hole in its wall and takes its windows; the third one brings the house down (never one with a counter or a station in it, never one with somebody in it).
- A charge opens the road; at a wall it goes through the wall.
- As its second form breaks out, one tower loses its top: the top slides off and lies in the next street.
- Nothing that lies there stops anybody, and no ground is ever taken away. All of it is made of the city's own broken pieces (`Hunter/WorldKit`: `car_wreck`, `lamp_fallen`, `rubble_chunk`, `ruin_block`) and of splinters where those aren't loaded.
- At the end a repair crew runs in and one thing after the other stands again, then the houses.

## Cleanup

One list per event. Everything made for it goes on the list when it is made: parts, connections, sounds, the sky, camera changes, HUD, the list of swapped buildings. `cleanup` walks the list backwards and checks that it is empty. It also runs when the server closes, when the event is stopped by an admin, and when a part of it fails.

A test plays the whole event ten times in a row and compares the city before and after: same parts, same buildings, same light, no connections left. Another does the same for a player's screen, three in a row: world, screen, light, camera, music and memory.

## Order of building

1. States, clock, admin commands and cleanup, with a plain boss. Test: ten runs, nothing left over.
2. Waves and sky Gates.
3. The Monarch, stage 1 and 2, and the ruins.
4. The scene.
5. Rewards and the Monarch's things.
6. The sky, sounds and effects at full quality, then weak devices.

## Rules it must keep

- Original Monarchs only, with names of our own.
- One warning, no repeated alerts.
- No effect shows as a plain block.
- Sixteen players on a server at most, and it must run on a laptop.

## Looking at it without Roblox

- `lune run tools/bench/invasion_record -- out.json corrow 3` writes down what the server tells one screen.
- `lune run tools/bench/invasion_view -- folder out.json 10 32 60` draws those seconds.
- `tests/invasion_check` runs it ten times and compares the city; `tests/invasion_play_check` plays it with one Hunter, with a full server, with a street of mixed ranks (`-- 15 corrow street`) and for a whole hour on the clock (`-- 3 clock`).
- `lune run tools/ingame/play invasion OUTDIR` (`LORD=`, `FROM=60`: how far off, `PART=2`: its second form) is what somebody in the street sees; `tools/ingame/sheet.sh` draws it.
- `tests/invasion_screen_check` plays a player's screen, on a computer and on a weak phone.

## How far it is

Dec 28: it is all built, and it comes by itself, at half past every hour.

- All six parts are built and tested offline. How long it takes when it is played out: for one Hunter about 8 minutes, for fifteen about 7. A whole hour on the clock runs clean: it starts at its minute, ends, leaves nothing, and the next one comes an hour later with the next Monarch.
- It is hard, as the owner wants it: three Hunters of its rank went down twice between them. Every attack has a way out.
- For a crowd the Gates let go of a handful at once (`Config.handful`), so a street of fifteen fills up and nobody waits for something to hit.
- A boss is an argument everywhere: the stage, the scene, the bar and the sky take a row of `Lords.LIST` (name, colours, look, attacks, second form, its lines), and not one of these four names. Another boss for the same stage is a new row there, with its attacks in `Monarch.luau` and `Blows.luau` and its joints in `Poses.luau`. Three small tables are by name, for the looks: the light (`SkyTear`), how its weapon meets yours (`Duel`), ice or grass in what breaks (`Blows`, `Body`).
- Still to do: somebody has to see it in Roblox itself, with real players, on a real phone.
- Ideas for later: a crown and a cloak for whoever wears a whole set.
