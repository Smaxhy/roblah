# The Monarch Invasion: plan

The hourly event the owner asked for on Dec 25. This is the plan it is built from. It is not in the game yet.

## What a player sees

| Time | What happens |
|---|---|
| 0:00 | The sky cracks. One warning, big letters across the sky, a countdown of 60 seconds, a beam over the place. |
| 1:00 | Four to seven Gates open in the sky. Waves drop out of them: an E boss with its pack, then D, then C. A counter says how many are left. |
| about 5:00 | The last one falls. Everything goes quiet for four seconds. |
| about 5:05 | The Monarch comes down. The street breaks under it, buildings near it become ruins, its Health bar runs across the top of the screen. Stage 1. |
| at 50% Health | Everybody sees the same 10-second scene: the Monarch against the player who did the most damage in stage 1. |
| after it | Everybody stands where they stood. The Monarch has its second form, faster and with new attacks. Stage 2. |
| the end | It falls. A results plate shows your damage, your place and what you got. The sky heals, the buildings come back. |

- It comes once an hour on every server, at the same minute everywhere, so friends can plan for it. A server with nobody in the city skips it.
- Players inside a Gate, in their life or in the ring are never pulled out. They get one line and can join when they are done.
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
| `init.luau` | The event manager. States, the hourly clock, joining late, admin commands. Registers with `Events.luau` as the kind `invasion`, so no other big event starts on top of it. |
| `Waves.luau` | The sky Gates and what drops out of them (`Npcs.spawnMonster`, `MonsterAI`). Counts what is left. Stragglers walk to the fight, so nobody hunts for the last one. |
| `Tally.luau` | Damage per player and stage, healing and guarding as well. Picks the scene's lead, works out shares. |
| `Ruin.luau` | Swaps buildings for ruins and puts them back (`Map.collapseNear` with a list of its own), cracks and craters in the street. Never a shop, a station or a building with somebody in it. |
| `Monarch.luau` | The boss. Both forms, its attacks (each marked on the floor first), its Health for who is there (`Scaling.OPEN`). |
| `Scene.luau` | Runs the shared scene: freezes both sides, sends the start time, puts everybody back. |
| `Spoils.luau` | Rewards and drops by class. |

**Shared: `src/shared/Hunter/Invasion/`**

| File | Does |
|---|---|
| `Config.luau` | Every number: times, waves, Health, chances. |
| `Hooks.luau` | The one file for own animations, sounds, particles and sky pictures. |
| `Lords.luau` | The Monarchs that can come: name, look, colours, attacks, second form. |
| `Regalia.luau` | Their armour sets and weapons for each class, and those items' moves. |

**Client: `src/client/Invasion/`**

| File | Does |
|---|---|
| `init.luau` | Listens to the state and starts or clears the parts below. |
| `SkyTear.luau` | The cracked, glitching sky and the letters in it. |
| `Hud.luau` | Countdown, enemies left, the wide Health bar, the results plate. |
| `Impact.luau` | What a blow on the Monarch feels like (`HitFeel`): a short freeze, sparks along the blow, shake by damage. |
| `Duel.luau` | The scene (`Cinematics`, `BossSet`). |
| `RuinView.luau` | Smoke, dust and falling pieces, fewer on weak devices. |

## What travels between server and players

All of it on the remote that exists (`Remotes.HunterLive`), under one key:

| Message | When |
|---|---|
| `invasion = { state, began, ends, lord, at }` | every change of state, and to anyone who joins |
| `invasion = { left, wave, waves }` | the counter, at most twice a second |
| `invasion = { hp, max, stage }` | the bar, at most five times a second |
| `invasion = { scene = { startsAt, lead, look } }` | two seconds before the scene, so every screen starts on the same moment |
| `invasion = { result = {...} }` | the end, to each player their own |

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

`Hooks.luau` is a list with one line for each moment. An empty line uses the game's own.

```lua
return {
	sky      = { crack = nil, glitch = nil, letters = nil },            -- pictures for the sky
	sounds   = { warning = nil, tear = nil, arrival = nil, clash = nil, secondForm = nil, fall = nil },
	anims    = { walkIn = nil, blitz = nil, clash1 = nil, clash2 = nil, clash3 = nil, roar = nil },  -- R6 ids
	particles = { aura1 = nil, aura2 = nil, impact = nil, smoke = nil }, -- names in ReplicatedStorage.InvasionFx
	on = { state = nil, sceneShot = nil, hit = nil },                    -- functions called at that moment
}
```

A wrong id never breaks the event: it is checked once when the server starts, and the game's own is used instead.

## Rewards

- Everybody who did at least 1% of the fight, or healed or guarded as much: money, XP and shards.
- Top half: a chest. Top three: a better one. One roll each for the Monarch's own things.
- The Monarch's armour and weapons are always for the class you play. Chances are low (about 1 in 12 for a top-three player, 1 in 60 for the rest), because the owner asked for rare drops. Hard and Extreme raise them as they do everywhere.
- Each weapon has two moves of its own, each full set has one more and an aura. No single blow passes the game's limits.
- What you got is shown on the results plate and in the pop-up that chests use.

## Cleanup

One list per event. Everything made for it goes on the list when it is made: parts, connections, sounds, the sky, camera changes, HUD, the list of swapped buildings. `cleanup` walks the list backwards and checks that it is empty. It also runs when the server closes, when the event is stopped by an admin, and when a part of it fails.

A test plays the whole event ten times in a row and compares the city before and after: same parts, same buildings, same light, no connections left.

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
