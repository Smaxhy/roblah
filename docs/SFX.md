# Sound effects (BitLeveling)

Everything the player hears that isn't music. There are six client modules:

| Module | What it does |
|---|---|
| `src/client/Sfx.luau` | The mix: one SoundGroup per bus, compressor and EQ, and the Effects volume setting (`Sfx.setVolume`, `Sfx.getVolume`, `Sfx.onVolume`). It also plays the app's named one-shots from `Config.sfx` (`Sfx.play("click")`) and maps the legacy files (`Sfx.soundId`). |
| `src/client/UiSounds.luau` | Every button in every GUI clicks on press and ticks softly on hover, including buttons made later. It also plays the app's named UI sounds and the spin ticker. |
| `src/client/WorldSfx.luau` | The 3D world: weapons, magic, monsters, Gates and the city, each placed where it happens. Also the opening and the title. |
| `src/client/AbilitySfx.luau` | Every Hunter move, beat by beat (wind-up, release, impact, tail, channel loop), the weapon buffs' procs, the combos between moves, and the skill bar's blips. It plays WorldSfx bank sounds under its own voice limits. See [AbilitySfx](#abilitysfx-every-move-proc-and-combo). |
| `src/client/PlayVoices.luau` | What a move's own way sounds like, beat by beat: the trap that snaps, the blade back in the hand, the thread that is pulled. 45 behaviours, about 150 beats, each in the move's own element; one more of the same goes up a step. `AbilitySfx.beat` plays them; the plays of blades and the Monarchs' sound where they are drawn. |
| `src/client/HitSfx.luau` | What a blow sounds like: the weapon, the body it struck, the weight under it; and a parry, a perfect dodge, a guard break and a kill, each with a sound of its own. Also the controller's or phone's vibration. See [HitSfx](#hitsfx-every-blow). |
| `src/client/AmbientSfx.luau` | The beds where you stand (the city by district, time of day and weather; a dungeon by its theme) and footsteps by surface. See [Buses, beds, footsteps and bosses](#buses-beds-footsteps-and-bosses). |

`init.client.luau` starts the first three before the opening plays, so even the opening's SKIP button clicks. `client/HunterLive` starts AbilitySfx.

## Where the sounds come from

The rule is **real sounds only**: no invented ids. Every id used was looked up in the Roblox Creator Store's own records (`apis.roblox.com/toolbox-service/v1/items/details`), which give the asset's name, creator and published state. Only three kinds of source are used:

| Source | What it is | Why it's safe |
|---|---|---|
| **Roblox**, user 1 | Roblox's own uploads:<br>- the classic client sounds of 2009 (`swordslash.wav`, `HalloweenThunder.wav`...)<br>- its UI sets: `RBLX UI ... (SFX)` (2022), `Roblox_UI_*` (2023), `Roblox GUI - *` (2024) | Owned and published by Roblox. |
| **ProSoundEffects**, user 7462895450 | Roblox's licensed sound-effects partner. Its library arrived in the March 2022 audio update, with names like `Sword Hit 1 (SFX)`. | Free for every experience. It is the sound-effects counterpart of the `APMOfficial` music the game already uses in `Config.music`. |
| **Built in** | Files that ship inside the Roblox client today, under `rbxasset://sounds/`. | No download needed, so they can't be taken down. |

**The built-in files, verified.** The current client (version 0.748, per its `rbxManifest.txt`, which MaximumADHD/Roblox-Client-Tracker mirrors) ships exactly 11 files in `content/sounds`:

> action_falling.ogg, action_footsteps_plastic.mp3, action_get_up.mp3, action_jump.mp3, action_jump_land.mp3, action_swim.mp3, impact_explosion_03.mp3, impact_water.mp3, oof.ogg, ouch.ogg, volume_slider.ogg

`swordslash.wav`, `swordlunge.wav`, `electronicpingshort.wav` and `collide.wav` are **not** among them. The game used to name those four (the live city's sirens, the swing sound, every SkillFx move), and in today's client they play silence.

Roblox uploaded the whole 2009 set as assets: each asset's description is its old path, `\sounds\<file>`. So the old paths now map onto those uploads:

| Old file | Roblox upload |
|---|---|
| swordslash.wav | 12222216 |
| swordlunge.wav | 12222208 |
| unsheath.wav | 12222225 |
| electronicpingshort.wav | 12221990 |
| collide.wav | 12221984 |
| … | 21 in all, in `WorldSfx.LEGACY_ID` and `Sfx.LEGACY` |

**What was left out, on purpose:**
- Anything ProSoundEffects files under "Gore - Blood", or whose description mentions wounds or bodies. The two "Sword Stab" clips and "Stab Twice" are examples. Blows land on metal and air instead.
- People screaming in pain, and "death cries".
- Voice lines.
- `Kid saying Ouch.wav`: children are never shown hurt.
- `uuhhh.wav`, the old "oof", which was withdrawn over licensing.
- Community re-uploads of other games' audio. The kit's old `Config.sfx` was mostly Limbus Company rips: `"LIMBUS COMPANY!"`, `"Proelium Fatale!"` and its clash sounds.

**Re-checking.** `python3 tools/sfx/verify_ids.py` checks every id in WorldSfx, UiSounds and `Config.sfx` against the Creator Store. It confirms each one exists, is published audio, and is by Roblox or ProSoundEffects. It also checks that the name written next to each WorldSfx id matches the store's name, that nothing mentions gore, and that every `rbxasset://` path is one the client ships. It exits 1 on any problem. Run it before a release: an upload can be taken down at any time. A missing sound just goes quiet, and nothing errors.

## HitSfx: every blow

`HitSfx.blow(pos, opts)` plays every layer on the frame the blow is seen:

- **The weapon.** Its family's own contact. The softer the thing struck, the less metal is heard.
- **The body.** What it struck: flesh, hide, shell, bone, stone, metal, wood, slime, ice or a ghost. `HitSfx.surfaceOf(model)` works that out from the monster's `Kind`.
- **The weight.** A low thump, only from weight 1.5 up. The last blow of a string drops lower and is the loudest one in it.

`HitSfx.moment(name, pos, mine)` plays `parry`, `perfect` (a dodge at the last instant), `guardBreak`, `kill` or `block`. No two begin with the same sound.

**Other people's fights** are the weapon alone at 36%, at most three blows in a quarter of a second. Your own always find a voice. A phone plays 28 sounds at once instead of 40.

**The breath.** `WorldSfx.breath(seconds)` drops the world to 12% for up to 0.16 s before your own ultimate lands, and the music dips with it.

**Touch.** `HitSfx.touch(weight or name)` plays one short kick on a controller or a phone (a `HapticEffect`), stronger for a heavier blow. The "Camera shake" choice turns it down and off, and Roblox's own vibration setting is applied on top.

`lune run tests/blow_sound_check` checks all of it.

## WorldSfx

```lua
local WorldSfx = require(client.WorldSfx)
WorldSfx.weapon("katana", "swing", character)                         -- swing, hit, equip, crit
WorldSfx.weapon("greataxe", "hit", targetPos, { power = 420, element = "fire" })
WorldSfx.magic("frost", "nova", caster.Position, { tier = 5 })        -- an element and a shape
WorldSfx.monster("spider", "attack", model, { rank = 2 })              -- aggro, attack, hurt, death, step
WorldSfx.monsterOf(model, "death")                                     -- from the model's Kind/Rank/Gait
local hum = WorldSfx.gate("hum", gateCorePart, { rank = 4 })           -- loops hand back a handle
hum:stop(1.5)
WorldSfx.gate("break", pos, { rank = 5 })                              -- open, surge, break, close, red, enter, measure
local siren = WorldSfx.city("siren", policeCar)                        -- siren (loop), sirenBlip, panic, crowd,
WorldSfx.city("panic", pos, { duration = 6 })                          --   radio, beep, brake, door, crystal
WorldSfx.play("magic.fire.impact", pos)                                -- any of the above by name, a sound or cue
WorldSfx.play(9119746598, pos)                                         -- or an asset id
```

**Where a sound plays from (`at`):**
- a **Vector3** puts it at a point in the world;
- a **BasePart** or **Attachment** makes it ride along with that object;
- a **Model** uses its PrimaryPart;
- **nil** makes it heard everywhere, not placed (cutscenes, the title).

**Options (`opts`):**
- `volume`, `pitch`
- `rank`, `tier` or `power`: bigger things sound lower and louder
- `element`: an elemental monster's magic on top, or a weapon hit's elemental layer
- `delay`
- `near` / `far`: rolloff distances
- `duration`: a loop stops itself after this long; a one-shot repeats until it ends (a crowd running past)
- `fadeIn` (loops)

**Variety.** Every sound has two to six recordings and a pitch range. The variant never repeats twice in a row. Volume jitters ±8%. Each call is a cue of one to four layers: a katana swing is a swish plus a thin air layer 40% of the time; a greataxe hit is the hit, a heavy clunk under it and sometimes stone. So a long fight never repeats itself exactly.

**Limits.**
- At most `MAX_VOICES` (40) sounds play at once. When full, a more important sound takes the place of the oldest less important one.
- Each sound plays at most `max` times at once (default 4), and never twice within 30 ms.
- Nothing is made beyond its hearing range.
- Loops let go of their slot when stopped, or when the part they ride on is destroyed.

**Level.** Everything plays through the `BitLevelingWorld` SoundGroup, whose level follows the player's Effects volume (`Sfx.onVolume`).

**For other modules** (AbilitySfx uses these):

| Call | What it does |
|---|---|
| `WorldSfx.voice(name, at?, opts?) -> voice?` | Plays one bank sound and hands back its voice. `opts.prio` sets how important it is (1 to 3) for this play only. |
| `WorldSfx.stopVoice(voice, fade?)` | Fades that voice out and frees its slot. |
| `WorldSfx.audible(name, at?)` | Whether a play would be heard: it's in range and not within 30 ms of the same sound. |
| `WorldSfx.hushed(fn, ...)` | Runs `fn` with `WorldSfx.play` silent, so another module's stock sounds don't double. |
| `WorldSfx.hushAt(at, s)` | Keeps `WorldSfx.play` silent at that spot for `s` seconds (at most 6), for a sound that comes later. |
| `WorldSfx.preload(names)` | Loads those sounds' recordings in the background, once each. |

### Weapons

`WorldSfx.weapon(family, event, at, opts)` handles all 53 families in `Hunter/Weapons`, grouped into 14 kinds of sound:

| Kind | Families | Swing | Hit |
|---|---|---|---|
| blade | sword, katana, odachi, twinswords, dagger(s) | sword swishes (and Roblox's classic slash) | sword hits, knife shing |
| heavy | greatsword, cleaver, scythe, axe(s), greataxe, halberd, glaive | thick quick whooshes | big impacts, a heavy clunk, sometimes stone |
| thrust | spear, trident, lance, rapier, sai | the classic lunge, thin sharp swishes | metallic swoosh-impacts |
| blunt | warhammer, hammer, mace, flail | heavy-punch whooshes, a bat swing | sledgehammer and railroad-hammer hits |
| bow | bow, longbow | the bow's creak, then the arrow going by | arrows landing |
| crossbow | crossbow, arbalest | crossbow shots | bolts landing |
| thrown | javelin, kunai, chakram | swooshes, a spinning metal tube | knife shing |
| chain | whip, chainblade, kusarigama | whip cracks over a chain's rattle | whip and chain hits |
| staff | staff, wand, orb, crystal, tome, codex, tablet | magic whooshes | magic poofs and bursts |
| fan | warfan | vortex wind bursts | wind |
| holy | censer, thurible, bell, rod, scepter, crescent | soft chimes | bell dings |
| fist | gauntlets | heavy-punch whooshes | punch-kit hits |
| claw | claws, katar | a punch whoosh with a blade's edge | blade and fist together |
| shield | shield, buckler, towershield | a low whoosh with armour rattling | shield impacts |

**Unknown families.** A family it doesn't know is sorted by its swing style (`fx`), then its class, then a word in its id ("crossbow", "hammer", "staff"...), and finally treated as a blade.

**Other events:**
- `equip` is the draw.
- `crit` is the family's hit with weight under it.
- `opts.element` on a hit adds that element's impact at 45%.

### Magic

`WorldSfx.magic(element, shape, at, opts)`.

**Elements.** fire, frost, lightning, wind, earth, water, holy, void, venom, arcane and healing. Also sonic (the sound school) and physical (the weapon arts). Aliases include ice, electric, light, shadow, poison, mana, life and sound. An unknown element is treated as arcane.

**Shapes.** charge (cast), projectile, impact, explosion, nova, beam, buff and heal. Every one of SkillFx's 34 shapes maps onto them:
- volley → projectile
- wave, lance, chain → beam
- spikes, strike, pillar, smite → impact
- meteor, implode, eruption → explosion
- shockwave, cone → nova
- aura, haste → buff
- motes, renew, cleanse → heal

A few kinds sound alike whatever the element, with the element's own layer on top:
- rain, field, storm, orbit → zone
- wall, dome, ward → shield
- dash, leap, blink → move
- construct → summon
- plus taunt, curse and slash

A tier of 5 or more on an impact also shakes the air.

### Monsters

`WorldSfx.monster(family, event, at, opts)` takes the events aggro, attack, hurt and death, plus step for giants, golems, dragons and fliers. The families are goblinoid, orc, elf, dwarf, giant, beast, insect, spider, reptile, undead, demon, golem, elemental, slime, flier, dragon, plant, aquatic and default.

Every voice is an animal, a creature or an effect:
- goblin growls and croaks;
- deep growling "goliath" voices for orcs;
- wolves, lions and a polar bear for beasts;
- insect wings and crab-claw clicks;
- spider hisses;
- snake and alligator hisses;
- whispers and ghostly exhales for the undead;
- energy growls for demons;
- stone cracking and grinding for golems;
- tentacle slime;
- pterodactyl screeches and wingbeats;
- Roblox's own thunder-and-lion-roar for dragons;
- creaking wood and leaves for plants;
- whales and water.

Nothing is a person screaming.

`rank` makes it bigger: lower and louder.

**Placing a monster in a family.** The live city's 24 kinds are mapped in `WorldSfx.KIND_FAMILY`. A new kind is placed by the first of these that applies:
1. its own `family` field (Bestiary data);
2. a word in its id or name (wyrm, skeleton, scorpion, treant...; "giant" counts only as a last resort, so a giant spider is a spider);
3. its gait;
4. `default`.

### Gates and the city

**Gate events:**

| Event | What it plays |
|---|---|
| `hum` (loop) | a deep pulsing magic drone |
| `open` | a time-warp build-up and suck, a reverse whoosh, a low sonic boom |
| `surge` | a boomy synth whomp and wind |
| `break` | an earthquake explosion, a space-blast tail, glass |
| `close` | a reverse suck and a power-down |
| `red` | a sci-fi alarm and a void boom |
| `redDrone` (loop) | a fast pulsing sub drone |
| `enter` | a reversed hiss and a transformation shimmer |
| `measure` | scanner beeps |

**City events:**

| Event | What it plays |
|---|---|
| `siren` (loop) | siren wails |
| `sirenBlip` | a blat |
| `panic` | people running past, yelling |
| `crowd` | a shouting crowd, some of it frightened |
| `cheer` | the same crowd, only glad (Rank Day at A and S) |
| `radio` | walkie-talkie squelches, no voices |
| `beep` | a short beep |
| `brake` | tyres chirping to a stop |
| `door` | a van door |
| `crystal` | a mana crystal's glint |

### Short names

The opening and the title call these: `nightWind`, `lightning`, `thunder`, `meteor`, `meteorImpact`, `debris`, `rumble`, `vanArrive`, `march`, `vanish`, `blink`, `whoosh`, `tunnel`, `taunt` and `titleSlam`.

## AbilitySfx: every move, proc and combo

```lua
AbilitySfx.init({ me = player.UserId })   -- { phone = true } forces the phone budget
AbilitySfx.cast(d)       -- fx "abilityCast": the wind-up
AbilitySfx.play(d)       -- fx "ability": the release now; the impact where and when it lands; a tail; a channel's loop
AbilitySfx.tick(d)       -- fx "abilityTick": a storm's bolt, a construct's blow
AbilitySfx.proc(d, draw) -- fx "proc": a weapon buff's proc or a combo; draw (CombatFx.proc) runs with its stock sounds hushed
AbilitySfx.dmg(d)        -- fx "dmg": one of a move's blows landing on one more foe
AbilitySfx.cooldown(slot, left), AbilitySfx.noMana(slot)    -- the skill bar
AbilitySfx.cue(move, beat) -> layers      -- what a beat plays: "windup", "release", "impact", "tail"
AbilitySfx.procCue(kind, combo?) -> layers
```

All of its sounds are WorldSfx bank sounds. The 76 made for it are named `ab.*`, with 268 recordings: 263 from ProSoundEffects and 5 from Roblox. They are in the table at the end. Most are short one-shots of 0.2 to 2.5 seconds; a longer one has a `cut` fade. The channel sounds are loops. Every sound has two to six recordings, except `ab.sonic.windup`, `ab.beam.water` and `ab.beam.earth`, which have one each.

### The cue map

A move's sound is its **element** × its **shape** × its **tier**, played over four beats:

| Beat | When | What plays |
|---|---|---|
| wind-up | `abilityCast`, while the move gathers | The element's own wind-up and its `magic.<el>.charge`. From C rank, a riser (`ab.charge`); from A rank and on an ultimate, the big riser (`ab.charge.big`). It fades out when the release plays. |
| release | `ability` | The shape group's release. From B rank, the heavy release. A weapon art adds the weapon's swing and its family's flourish. An ultimate (slot G, or S rank) rings the cinematic stinger: everywhere for its caster, in place for anyone else. |
| impact | where the move lands, when it lands (SkillFx's own timing: a projectile's distance ÷ its speed, otherwise the move's `delay`) | The group's impact, and a hit by weight: light for E-D, medium for C-B, heavy for A-S. Pillars, spikes, eruptions and meteors crack the ground. A launcher adds the launch and an aerial finisher the slam. An S rank drops the bass. Targets 2 and 3 get a lighter hit, and a move of several `hits` repeats a lighter hit up to 4 times. |
| tail | 0.1 s after the impact; A rank, S rank and ultimates | The element's tail (fire's sizzle, thunder, a choir, debris...). After a blast, slam or burst, debris. On an ultimate, the descending sweep. |
| channel | a beam, zone or guard (not a wall) lasting 1.2 s or more | The element's loop (a guard: `ab.ward.loop`) for as long as it lasts, up to 8 s. At most 4 loop at once. |

**Elements** (each has its own wind-up, loop and tail):

| Element | Wind-up | Loop |
|---|---|---|
| fire | Flame Licks, Rocket Amateur Model Ignite Quick Burn | Fireplace Constant Burning Flame |
| frost | Ice Freeze Large Piece Crackles Liquid Nitro, Ice Cracks | Metallic Glow Constant Shimmering Glassy Rat... |
| lightning | Spaceship Pre Blast Electric Charge Up Buzzy, Tesla Coil | Electrical Zap Room Constant Sparking Arcing |
| wind | Wind Suck Backwards Swooshing Build Up | Magic Flight Constant Fast Airy Swooshing |
| earth | Rumble Deep Whomping Swells Light Crackle, Rock Scrape | Rock Rumble Constant Scraping Movement |
| water | Rushing Bubbles Churning Water Swell, Bubble Swells | Fire Hose Constant Water Rushing |
| holy, life | Rising Whoosh Hissing Build Up, Shaft Of Light; life: Magic Glows Soft Clusters Of Chiming Hits | Heavenly Tone Constant Glowing Glassy Ringing |
| void | Reverse Suck, Whooshy Magic Sucks | Magic Glow Constant Deep Fluttering Purr |
| arcane (mana) | Magic Swirling Tone | Magic Glow Constant Swirling Tones |
| venom | Termite Sprays Acid Hissing Bursts, Wet Suction Tube | Plasma Flow Constant Sci Fi |
| sonic (sound) | Tone Rise Spacey Feedback Tones | Plasma Flow Constant Sci Fi |
| physical | Knife Shing, Blade On Blade Metal Shing | (none) |

**Shapes**, in groups that sound alike (`@x` is the element's WorldSfx magic cue, `#hit` the weight's hit, `#boom` the blast's):

| Group | Shapes | Release | Impact |
|---|---|---|---|
| bolt | projectile, volley | `ab.release`, `@cast`, `ab.whoosh` | `#hit`, `@impact` |
| beam | lance, wave, chain | `ab.beam.start`, `@beam` | `@impact`, `#hit` |
| burst | nova, shockwave, cone | `ab.release`, `@cast` | `ab.nova`, `@nova` |
| blast | meteor, eruption, implode, pillar, smite, spikes | `@cast`, `ab.release` | `#boom` (`ab.boom`, or `ab.boom.big` from A rank), `@explosion` |
| strike | strike, slash | `blade.swish`, `@cast` | `#hit`, `@impact` |
| slam | leap | `ab.dash`, `ab.launch` | `ab.slam`, `ab.crack`, `@impact` |
| zone | rain, field, storm, orbit | `@cast`, `ab.release` | `@impact`, `ab.hit.light` |
| guard | dome, ward, wall | `ab.shield`, `@buff` | `shield.hit`, `@buff` |
| buff | aura, haste | `ab.buff`, `@buff` | `@buff`, `ab.charge` |
| curse | curse | `void.whisper`, `@cast`, `ab.buff` | `void.boom`, `@impact` |
| heal | motes, renew, cleanse | `ab.heal`, `@heal` | `heal.fall`, `@heal` |
| dash | dash | `ab.dash`, `@cast` | `#hit`, `@impact` |
| blink | blink | `ab.teleport`, `@cast`, `magic.poof` | `magic.poof`, `ab.teleport` |
| taunt | taunt | `air.pound`, `shield.hit`, `ab.flourish.shield` | `ab.hit.light`, `air.pound` |
| summon | construct | `ab.buff`, `arcane.morph`, `@cast` | `@impact`, `ab.hit` |

**Tiers.** `AbilitySfx.size(tier, slot)` sets the level and the pitch: E plays at 0.84 and pitch 1.06, S at 1.14 and pitch 0.86, and slot G a little louder and lower again. An S-rank move plays more layers than an E-rank one (12 sounds against 5 in the test). Its sounds are also lower (mean PlaybackSpeed 0.84 against 1.09) and louder (1.36×).

**Weapon arts** (`family`) add the family's flourish, by the family's category: blade → `ab.flourish.blade` (Sword Whip), heavy and blunt → `.heavy` (Mrtwister Huge Beefy Swishes), thrust → `.pole` (Dowel Swish), bow and crossbow → `.bow` (Arrow Pass Bys, Crossbow Movement), thrown and claw → `.knife` (Butterfly Knife), chain → `.chain` (Rope Swirl, Buggy Whip), staff → `.magic` (Magic Movement Airy Whips), fan → `.spin` (Twirl Swishes), holy → `.bell` (Church Bell Soft, Brass Bell), fist → `.fist` (Fist Hit Palm), shield → `.shield` (Shield Baton, Shield Clang).

**Signature moves** (`fx`) replace any beat in `SIG`; 89 moves do. Fireball releases Fireball Pass By and lands Pyro Fire Ball Burst. Chain Lightning's impact arcs twice more with `ab.proc.chain`. Earthsplitter cracks the ground twice and scatters debris.

**Procs, combos and the skill bar:**

| Event | Lead sound | Recordings |
|---|---|---|
| proc `chain` (chain zap) | `ab.proc.chain` | Arc Zaps Phasey Short Bursts, Neon Zaps, Electric Zaps |
| proc `burst` (nova burst) | `ab.proc.burst` | Energy Burst Growl, Magic Burst |
| proc `mark` (mark pop) | `ab.proc.mark.set`, then `ab.proc.mark` after its hold | Electronic Blips Sharp Crystalline; Suction Pop, Synth Sparkle Tone Burst |
| proc `echo` | `ab.proc.echo`, then two lighter swishes | Sonic Echo, Magic Tone Falling Shimmer |
| proc `heal` (lifesteal) | `ab.proc.drain` | Whoosh Suction, Sci Fi Reverse Suck Close |
| proc `shield` (ward) | `ab.proc.ward` | Shield Impacts, Gong Whoosh |
| proc `execute` | `ab.proc.execute`, and a heavy hit | Gavel Hits Big Impacts, Synth Lightning Crack |
| proc `slash` (finisher) | `ab.proc.finisher` | Synth Whip Crack, Doppler Whooshes Crackly |
| combo `shatter` (lightning on a frozen foe) | `ab.combo.shatter` | Ice Block Drop To Concrete Shatter |
| combo `spread` (wind on a burning foe) | `ab.combo.spread` | Kerosene Explosion, Gas Fire Explosion |
| combo `aerial` (an aerial finisher) | `ab.aerial` | Whoosh Slam |
| a launcher's impact | `ab.launch` | Catapult Launch (Roblox), Air Whoosh High End Ascending |
| a move ready again (cooldowns of 1.5 s or more) | `ab.ui.ready`, `ab.ui.ready.chime`, pitched by slot | Roblox_UI_Indicator, Roblox GUI - Notification High (Roblox); Synth Chime Single |
| not enough mana | `ab.ui.nomana`, `ab.ui.fizzle` | Roblox GUI - Negative, Roblox_UI_Whistle_Low (Roblox); Squelch Beep, Power Down |

The server marks a combo with `combo` on its proc event (`aerial`, `shatter`, `spread`). CombatFx.proc still draws every proc, but with its stock sounds hushed, so nothing plays twice.

### The mix

| Limit | Value |
|---|---|
| Ability sounds at once (`VOICES`) | 24 of WorldSfx's 40; 16 on a phone |
| Priority | 3: an ultimate, an A or S-rank move, your own combos and executes. 2: a C or B-rank move, any move of yours, your procs, another Hunter's combo or execute. 1: the rest. |
| When full | The new sound stops the oldest of the least important, but never one more important than itself. Otherwise it isn't played. A sound too far away to hear never takes a slot. |
| The same cue | at most 4 a second (`PER_SECOND`); chain zaps 6; a bass drop 1 |
| One Hunter's moves | at most 16 layers a second (`CASTER_PER_SECOND`); 12 on a phone |
| Ducking | For 2.6 s after an ultimate is released (yours, or one within 180 studs of the camera), every ability sound below priority 3 plays at 55%. |
| Loops | 4 channels at once |
| Bass drop | `ab.bassdrop` at volume 0.55. The test's loudest was 0.53. A phone adds a mid boom, because a phone speaker drops the sub. |

Everything plays in the `BitLevelingWorld` SoundGroup, so the Effects volume setting covers it, and Reduced motion never mutes a sound. Only 7 sounds preload (`ab.release`, `ab.whoosh`, `ab.hit`, `ab.hit.light`, `ab.charge`, `ab.ui.ready`, `ab.ui.nomana`). The rest load the first time they play.

**A six-Hunter fight** (the test's burst: 6 Hunters, 20 rounds of a move and 2 procs each, plus 4 ultimates):

| Result | Value |
|---|---|
| Layers played | 251 |
| Peak ability voices | 24 of 24 |
| Peak world voices | 32 of 40 |
| Stopped early to make room | 203 |
| Not played (no room) | 289: 203 small, 86 mid, 0 big |
| Held by the 16-a-second limit per Hunter | 465 |
| Held by the per-cue limit | 76 |
| Ducked | 462 |
| Loops | 22 |
| Dropped by WorldSfx | 0 |

On a phone the peak is 16 of 16. Twenty chain zaps in one second play 6, and five S-rank landings at once play one bass drop.

### Where it's hooked

All the hooks are small edits in `client/HunterLive`, each marked `-- (sfx)`:
- It requires AbilitySfx and inits it. If AbilitySfx doesn't load, every sound plays as before.
- SkillFx's `ctx.sound` stays quiet while AbilitySfx is there.
- `onFx` hands `ability`, `abilityTick` and `abilityCast` to AbilitySfx after SkillFx draws them.
- `proc` goes through `AbilitySfx.proc(d, CombatFx.proc)`.
- `COMBAT_FX.dmg` calls `dmg`.
- The skill bar's no-mana paths call `noMana`, and a cooldown from the server calls `cooldown`.

`server/HunterLive`'s `procFx` passes `combo`. SkillFx, CombatFx and WeaponFx are unchanged.

## Wired in

**`client/WeaponFx`**
- `swing` plays the family's swing, by style.
- `hit` plays the element's impact (plus the family's blow when `opts.family` is given).
- `equip` plays the draw (with a ding for a Shiny weapon).
- `opts.sound = false` silences any of them.

**`client/HunterLive`.** The `sound(id, at, volume, pitch, opts)` helper takes a WorldSfx name or an asset id. The old `rbxasset://sounds/*.wav` constants SkillFx passes play the bank's sound for what they were used for, so every SkillFx move already makes a real sound. While AbilitySfx is loaded, it plays the moves', procs' and skill bar's sounds instead (see [Where it's hooked](#where-its-hooked)). In `onFx`:

| fx | What plays |
|---|---|
| `swing` | the family's hit on every target; the swing too when WeaponFx didn't draw it |
| `slash` (an NPC Hunter's blow) | a sword's swing and hit, and the monster's hurt |
| `hit` (a monster's blow) | the monster's attack voice where it stands, and the blow where it lands |
| `kill` | the monster's death, and a mana crystal's glint |
| `enter` | `gate.enter` |
| `gateOpen` | `gate.open`, then the Gate's `hum` loop |
| `redGate` | `gate.red`; the hum gives way to the red drone |
| `break` | `gate.break`, then people running |
| `siren` | a blat and a radio squelch as the police arrive |

The Gate's siren is a real looped wail riding on the Gate. The siren handle takes the old PlaybackSpeed wobble as a gentle doppler, and `:Destroy()` stops it.

## For the integrator: calls the other streams' files should make

These are files this stream doesn't own. Each change is a few lines, and each one is safe if WorldSfx is missing.

### SkillFx: the move's own element and shape

**Done another way.** AbilitySfx now plays every move's sound from HunterLive, and SkillFx's `ctx.sound` stays quiet while AbilitySfx is loaded. So nothing in SkillFx needs to change. The notes below are for a build without AbilitySfx.

SkillFx already calls `ctx.sound(id, at, volume, pitch)`, the HunterLive helper, which takes WorldSfx names. Add one line at the end of each of the three entry points.

```lua
-- in SkillFx.play(d), after `local ok, err = pcall(draw, d, info(d))`:
if ok and not (ab and ab.fx and E[ab.fx]) then -- (hand-made effects call their own sounds)
	local I = info(d)
	local shape = I.def.shape or d.shape or "cast"
	ctx.sound("magic." .. tostring(d.element or I.def.element or "arcane") .. "." .. shape,
		if shape == "projectile" or shape == "volley" or shape == "lance" or shape == "wave" then I.at else I.to,
		1, nil, { tier = I.tier })
end

-- in SkillFx.cast(d), inside its pcall after `local I = info(d)`: the gathering
ctx.sound("magic." .. tostring(d.element or I.def.element or "arcane") .. ".charge", I.at, 0.8, nil, { tier = I.tier })

-- in SkillFx.tick(d), where a storm's bolts land (in place of sound(THUD, I.at, 0.5, 1.2)):
ctx.sound("magic." .. tostring(I.def.element or "lightning") .. ".impact", I.targets[1] or I.at, 0.6, nil, { tier = I.tier })
```

Inside the hand-made effects, the four old constants can become element-aware names. Use `I.def.element` for `<el>`:

| Old constant | Use instead |
|---|---|
| `PING` (a cast) | `"magic.<el>.cast"` |
| `SLASH` | `"weapon.sword.swing"`, or `"magic.<el>.slash"` for an element-edged cut |
| `LUNGE` | `"magic.<el>.projectile"` (a dash: `"magic.<el>.move"`) |
| `THUD` | `"magic.<el>.impact"` (a big one: `"magic.<el>.explosion"`) |

Until then the old constants are mapped:

| Old constant | Plays |
|---|---|
| SLASH | `blade.swish` |
| LUNGE | `thrust.swish` |
| PING | `arcane.burst` |
| THUD | `earth.crack` |

The full grid: elements fire, frost, lightning, wind, earth, water, holy, void, venom, arcane (mana), healing (life), sonic (sound), physical. Shapes charge, cast, projectile, impact, explosion, nova, beam, buff, heal, and every SkillFx shape name. `tests/sfx_check` resolves every pair.

### MonsterAnim: aggro, attack, hurt, death per family

Every live monster model carries `Kind`, `Rank` and `Gait`, so `WorldSfx.monsterOf(model, event)` finds the family itself.

```lua
-- at the top of client/MonsterAnim.luau
local okW, WorldSfx = pcall(function()
	return require(script.Parent:WaitForChild("WorldSfx", 5))
end)
if not okW then
	WorldSfx = nil
end

-- in watchAttacks(model, r): an attack
model:GetAttributeChangedSignal("Attacking"):Connect(function()
	r.lastAttack = os.clock()
	if WorldSfx then
		WorldSfx.monsterOf(model, "attack")
	end
end)

-- in MonsterAnim.start, when a monster is first tracked (r just rigged): it notices you
if r and WorldSfx and math.random() < 0.6 then
	WorldSfx.monsterOf(model, "aggro")
end

-- the server's fx carry the rest: in client/HunterLive's onFx, "kill" plays the death and the
-- slash plays the hurt (once the server sends `kind`: below). Heavy walkers' steps, every few frames
-- of the gait's footfall (giants, golems, dragons, wyverns: rank 4 and up):
if WorldSfx and r.footfall then
	WorldSfx.monsterOf(model, "step", { volume = 0.6 })
end
```

### Server: say which monster it was

In `server/HunterLive/init.luau`, add `kind = m.kind` to the monster's fx so the client can pick its family. Until then the client falls back to a generic creature by rank.

```lua
fx("hit", { from = ..., to = ..., rank = m.rank, player = victim.UserId, kind = m.kind })   -- (all three "hit" calls)
fx("kill", { at = ..., rank = m.rank, kind = m.kind })
fx("slash", { from = ..., to = ..., rank = best.rank, kind = best.kind })                  -- (the monster hit)
```

### HunterLive: a Gate's hum from the start, and its close

`onFx` starts the hum on `gateOpen`, but a client that joins late builds Gates from the snapshot.

```lua
-- in buildGate(snap), after `local g = { ... }`:
g.hum = WorldSfx and WorldSfx.gate(if snap.red then "redDrone" else "hum", core, { rank = snap.rank, fadeIn = 2 })

-- in closeGate(g), before g.vfx:close(1.5):
if g.hum then g.hum:stop(1) end
if g.redHum then g.redHum:stop(1) end
if WorldSfx then WorldSfx.gate("close", g.center.Position, { rank = g.rank }) end
```

(Both `WorldSfx` and the helper are locals defined just above `onFx`. Move the `okWorldSfx` require to the top of the file when making these changes.)

## Buses, beds, footsteps and bosses

The second sound pass added a mix with buses, ambience for every place, footsteps, a voice for every weapon family, boss sounds and the alerts' own sounds.

### The buses

Every WorldSfx sound plays on one bus. A bus is a SoundGroup under `BitLevelingWorld`, so the Effects volume setting still turns everything down.

| Bus | SoundGroup | Level | Holds at most | What plays on it |
|---|---|---|---|---|
| combat | `Combat` | 1 | (the voice pool) | blows, spells, monsters, Gates, the city's one-shots, AbilitySfx |
| foley | `Foley` | 0.8 | 10 | footsteps (`step.*`) |
| amb | `Ambience` | 0.55, softer highs | 6 one-shots, plus the beds | beds (`amb.*`) and the one-shots that drift in |
| boss | `Boss` | 1.1, its own compressor | 10 | roars, quakes, debris, a giant's steps (`boss.*`, `step.giant`) |

A sound picks its bus by its `bus` field, else by its name (`step.` Foley, `amb.` Ambience, `boss.` Boss), else Combat. A caller can pass `opts.bus`. When a bus is full, its oldest one-shot makes way. The same sound again within `WorldSfx.REPEAT` (0.3 s) plays a little softer and off its last pitch, so a flurry never machine-guns one recording.

### Every weapon family's own voice

`WorldSfx.FAMILY_VOICE` has an entry for every one of the 90 `Hunter/Weapons` families: a pitch (`p`), sometimes a category of its own (`cat`), and one or two more layers for the swing (`sw`) and the hit (`hit`). These go on top of the family's category cue. So a dagger rings higher than a sword, a greatsword lower, a flail rattles its chain, a warhammer clangs, a staff's hit is wood, a bell rings and a tower shield booms. A crit takes the hit's layers too. `sfx_check` checks that the 90 families make 90 different combinations.

### Footsteps (client/AmbientSfx, WorldSfx.step)

`WorldSfx.step(material or surface, at, { run, weight, volume })` plays one step. `WorldSfx.surfaceOf(material)` maps every `Enum.Material` onto one of 12 surfaces: hard, metal, dirt, grass, sand, snow, ice, water, wood, soft, lava, giant. A `weight` of 3 or more is a giant's thud. AmbientSfx walks your character and the 4 nearest other characters within 60 studs. Steps are paced by speed (about 2.7 a second at a walk, up to 4 running) and stop in the air. It turns Roblox's single plastic footstep loop (`Running` in the root) down to 0 on those characters.

### Beds (client/AmbientSfx, WorldSfx.bed)

`WorldSfx.bed(name, { volume, fadeIn })` starts an ambience loop heard everywhere, on the Ambience bus, outside the voice pool. It starts at a random point in its recording and returns a handle (`:setVolume(v, fade)`, `:stop(fade)`, `:isActive()`). WorldSfx holds at most `MAX_BEDS` (6). AmbientSfx keeps to 4 and crossfades over 3 s as you move.

- **The city**, by district and time: Downtown is traffic and busy crowds, the market its stalls, the harbour its water and night, the park birds and crickets, and so on (`AmbientSfx.DISTRICT`). Dawn (5:00 to 8:30) adds the morning birds. Rain adds rain and thins the crowds. For 90 s after the rain stops there is a wet hush. Fog brings a cold wind.
- **A dungeon**, by its theme: every `DungeonTypes` id maps onto one of 25 sets (`AmbientSfx.THEME`, `AmbientSfx.SETS`). For example: a cave's hollow rumble and drips, a crypt's eerie presence and choir, a jungle, a swamp, the deep, a forge, ice in a cold wind, thunder on a peak, a machine's hum, an arena crowd, the space between stars. Every 7 to 15 s a quiet one-shot from the set drifts in somewhere around you (a rock cracking, a far wing, a gear, a whisper), never the same one twice running.
- **Elsewhere** (the title, the menus, a life's screens), the beds fade out. `AmbientSfx.duck(level, seconds)` turns them down for a while.

AmbientSfx is started by `client/HunterLive` next to CityHud.

### Bosses (WorldSfx.boss)

`WorldSfx.boss(event, at, { voice, move, element, rank })`:

- **voices** (`BOSS_VOICE`): beast, giant, golem, dragon, wyvern, serpent, bone. Each has a roar, a growl and a step.
- **events** (`BOSS_EVENTS`): roar, growl, hurt, step, windup, strike, phase, rise, death, sink.
- **moves** (`BOSS_MOVE`): a wind-up and a strike for each of stomp, sweep, quake, rockfall, shockwave, cataclysm, adds, breath, bite, dive, coil and slam.

A voice can be named directly, or found from a world boss's id (`BOSS_OF`: Stormcrown is a wyvern in lightning, Old Marrow is bone in void) or a monster kind (by its family). Its element adds that magic's charge to a wind-up, its explosion to a strike and its nova to a phase. A world boss is heard 600 studs away. A dungeon boss's phase change now plays its phase sound (`client/HunterLive`, `COMBAT_FX.bossPhase`).

The world bosses' own bodies (`Hunter/Colossi`) speak through `client/ColossusAnim`, in their own voice (their id): a step as each foot lands (a rumble for the wyrm and the serpent), a wind-up when a move starts and a strike when it lands (a drake's or a wyvern's sweep is its `breath`, a serpent's stomp its `bite`: `ColossusAnim.SOUND_MOVE`), a roar, a growl when struck (at most every 3.5 s), the rise, the death and the sink. A new phase's roar is the HUD's `phase` sound, so it is not played twice.

### Ultimates and alerts

- **Ultimates:** an ultimate's impact also plays its element's own landing (`AbilitySfx.ULT_ELEMENT`). Fire erupts, lightning cracks the sky, earth quakes, holy sings.
- **Alerts:** each UI alert level has its own layered cue (`UiSounds`: `alertInfo`, `alertGood`, `alertWarn`, `alertDanger`), with pitch ranges so no two are identical. `UI/Alerts` plays them.

## FormSfx: a mode, from its first moment to its last (Dec 30)

`client/FormSfx.luau`, called by `FormFx` (`coming`, `knock`, `burst`, `on`, `off`, `over`, `finish`, `ready`, `quest`, `woke`)
and `HitSfx.blow`. One row in `FormSfx.WHO` for each of the nineteen crowns, the six classes and the Arch Monarch.

- **The draw** ends on the burst: the recording is entered as far before its own last moment as the burst is away (`rush`).
  Only recordings that build up to their end may be used there: `wind.suck`, `ab.charge.big`, `cine.whiteout`. The mode's own
  element lies over it. From SSS+ on the world holds its breath (`WorldSfx.breath`) for the last tenth of a second.
- **The burst**: ground and voice, + weight at S+, + its element at SS+, + the stinger at SSS+, + the horn at the Arch Monarch.
- **The tone**: one quiet loop on the body (bus `foley`), a small sound of what it is made of every 3 to 5 s. It lifts as you
  run, and sinks in its last 3 s. The Arch Monarch's wings have a second loop that is only there when they carry you.
- **Your hits** get a light top of its element, one in 0.11 s at most.
- **The end**: it breathes out (`out`). Spent in one blow, the tone climbs into the blow.
- **The music** (`Music.surge`, `Music.power`): a crown's mode sends the fight's track to its biggest part, if that is still
  ahead. Six wings have the cue `archMode` over any fight, and then the fight's own track goes on from where it was.
- Somebody else's mode is at 0.4, two tones of others at most, none on Low.

## Tests

`lune run tests/form_sfx_check`: every row's sounds exist, no two tones alike, the draw ends on the burst, nothing is left after.


```
lune run tests/sfx_check             # UI buttons, every WorldSfx category, plays, ids, failures, the mix, loops,
                                     # then tests/cutscene_check and tests/title_check as their own runs
lune run tests/sfx_check -- quick    # without those two (section 8: buses, family voices, steps, beds, bosses, alerts)
lune run tests/ability_sfx_check     # AbilitySfx: every move's beats, procs, combos, the bank, tiers, the voice limits, the mix
python3 tools/sfx/verify_ids.py      # every id against the Creator Store (network)
python3 tools/sfx/verify_ids.py --table
```

`sfx_check` runs on real Roblox instance types with a fake clock. Lune can't play audio, so `Sound:Play` is recorded instead.

**What can't be checked here** is how the sounds actually sound. Volumes and pitch ranges were set from each recording's description and length. They should be listened to in Studio and tuned in WorldSfx's `S(...)` entries, where `vol` and `pitch` are per sound, or in a cue's layers.

## Every sound in WorldSfx's bank

Generated from the bank and the Creator Store (name, creator and length in seconds, as the store reports them). Each id is also written in a comment next to its use in `src/client/WorldSfx.luau`.

| sound | id | Creator Store name | creator | s |
|---|---|---|---|---|
| `film.braam` | 1837831737 | BRAAAMS-Low Brass Braaam 01 | APMOfficial | 9 |
| `film.braam` | 1837831744 | BRAAAMS-Low Brass Braaam 02 | APMOfficial | 7 |
| `film.braam` | 1837831763 | BRAAAMS-Low Brass Braaam 03 | APMOfficial | 7 |
| `film.braam` | 1837831956 | BRAAAMS-Low Brass Braaam 04 | APMOfficial | 6 |
| `film.braam` | 131557850414701 | Juggernaut Braam | APMOfficial | 11 |
| `film.braam` | 140437543928805 | Heavy Industry Braam | APMOfficial | 9 |
| `film.braam.dark` | 1837831813 | BRAAAMS-Dissonant Boom 01 | APMOfficial | 6 |
| `film.braam.dark` | 1837831828 | BRAAAMS-Dissonant Boom 02 | APMOfficial | 10 |
| `film.braam.dark` | 1837831782 | BRAAAMS-Resonant Boom | APMOfficial | 8 |
| `film.braam.dark` | 140528689236462 | Cosmic Dust Braam | APMOfficial | 9 |
| `film.braam.horn` | 1837832133 | BRAAAMS-Crazed Horn | APMOfficial | 14 |
| `film.braam.horn` | 1837831811 | BRAAAMS-Nasal Horn | APMOfficial | 16 |
| `film.braam.horn` | 1837831799 | BRAAAMS-Resonant Call | APMOfficial | 12 |
| `film.braam.magma` | 9039690185 | Magma Braam | APMOfficial | 7 |
| `film.braam.magma` | 1837831700 | BRAAAMS-Electrified Air | APMOfficial | 6 |
| `film.braam.magma` | 1837832188 | BRAAAMS-Grind Blaster | APMOfficial | 5 |
| `film.boom` | 1837830075 | BOOM-Sub Boom 04 | APMOfficial | 9 |
| `film.boom` | 1837830087 | BOOM-Sub Boom 06 | APMOfficial | 7 |
| `film.boom` | 1837830108 | BOOM-Sub Boom 07 | APMOfficial | 7 |
| `film.boom` | 1837830157 | BOOM-Sub Boom 11 | APMOfficial | 8 |
| `film.boom.deep` | 1837830231 | BOOM-Deep Boom 07 | APMOfficial | 5 |
| `film.boom.deep` | 1837830221 | BOOM-Deep Boom 05 | APMOfficial | 4 |
| `film.boom.deep` | 1837830236 | BOOM-Deep Boom 08 | APMOfficial | 4 |
| `film.boom.deep` | 1837830248 | BOOM-Deep Boom 09 | APMOfficial | 4 |
| `film.boom.deep` | 1837830267 | BOOM-Deep Boom 10 | APMOfficial | 4 |
| `film.boom.deep` | 1843025542 | Deep Impact | APMOfficial | 7 |
| `film.boom.deep` | 1843023670 | Rumble Slam | APMOfficial | 7 |
| `film.boom.far` | 1837829891 | BOOM-Air Boom 01 | APMOfficial | 9 |
| `film.boom.far` | 1837829899 | BOOM-Air Boom 02 | APMOfficial | 10 |
| `film.boom.far` | 1837830030 | BOOM-Air Boom 03 | APMOfficial | 7 |
| `film.slam` | 9117876720 | Power Explosions Big Heavy Searing Boom 1 (SFX) | ProSoundEffects | 8 |
| `film.slam` | 9117876706 | Power Explosions Big Heavy Searing Boom 2 (SFX) | ProSoundEffects | 5 |
| `film.hit` | 1837829355 | HIT-Power Hit 01 | APMOfficial | 6 |
| `film.hit` | 1837829395 | HIT-Power Hit 06 | APMOfficial | 6 |
| `film.hit` | 1837829574 | HIT-Hard Hit 02 | APMOfficial | 4 |
| `film.hit` | 1837829576 | HIT-Hard Hit 03 | APMOfficial | 4 |
| `film.hit` | 1837829604 | HIT-Hard Hit 05 | APMOfficial | 4 |
| `film.hit.metal` | 1837829140 | HIT-Metal Hit 02 | APMOfficial | 7 |
| `film.hit.metal` | 1837829133 | HIT-Metal Hit 03 | APMOfficial | 6 |
| `film.hit.metal` | 1837829144 | HIT-Metal Hit 04 | APMOfficial | 6 |
| `film.hit.metal` | 1837829196 | HIT-Metal Hit 10 | APMOfficial | 7 |
| `film.hit.ring` | 1837829449 | HIT-Metallic Ring Hit 01 | APMOfficial | 7 |
| `film.hit.ring` | 1837829443 | HIT-Metallic Ring Hit 02 | APMOfficial | 7 |
| `film.hit.ring` | 1837829481 | HIT-Metallic Ring Hit 10 | APMOfficial | 7 |
| `film.hit.ring` | 1837829496 | HIT-Metallic Ring Hit 12 | APMOfficial | 7 |
| `film.hit.ring` | 1837829551 | HIT-Metallic Ring Hit 16 | APMOfficial | 10 |
| `film.hit.door` | 1837829564 | HIT-Door Slam 01 | APMOfficial | 6 |
| `film.hit.door` | 1837829565 | HIT-Door Slam 02 | APMOfficial | 4 |
| `film.hits.end` | 1837833184 | Orchestral End Hits - D | APMOfficial | 20 |
| `film.hits.end` | 1837833263 | Orchestral End Hits - G# | APMOfficial | 20 |
| `film.hits.end` | 1837833139 | Orchestral End Hits - C | APMOfficial | 20 |
| `film.orch` | 1843054136 | Orchestra Hit C (No Choir) | APMOfficial | 9 |
| `film.orch` | 1843054270 | Orchestra Hit D (No Choir) | APMOfficial | 10 |
| `film.orch` | 1843054324 | Orchestra Hit E (No Choir) | APMOfficial | 10 |
| `film.orch` | 1843054400 | Orchestra Hit F (No Choir) | APMOfficial | 10 |
| `film.orch` | 1843054460 | Orchestra Hit G (No Choir) | APMOfficial | 9 |
| `film.perc` | 1841318049 | Cinematic Percussion Hits 1 | APMOfficial | 13 |
| `film.perc` | 1841318074 | Cinematic Percussion Hits 2 | APMOfficial | 14 |
| `film.perc` | 1841318097 | Cinematic Percussion Hits 4 | APMOfficial | 18 |
| `film.drum` | 9120032750 | Tibetan Instrument 1 (SFX) | ProSoundEffects | 9 |
| `film.drum` | 9120032667 | Tibetan Instrument 2 (SFX) | ProSoundEffects | 7 |
| `film.drum` | 9120033014 | Tibetan Instrument 3 (SFX) | ProSoundEffects | 8 |
| `film.drum` | 9120032991 | Tibetan Instrument 4 (SFX) | ProSoundEffects | 7 |
| `film.drum` | 9120033190 | Tibetan Instrument 5 (SFX) | ProSoundEffects | 8 |
| `film.drum.big` | 9113343298 | Bass Drum Various Hits 2 (SFX) | ProSoundEffects | 8 |
| `film.drum.big` | 9113343212 | Bass Drum Various Hits 1 (SFX) | ProSoundEffects | 5 |
| `film.sonic` | 9119382258 | Sonic Boom 1 (SFX) | ProSoundEffects | 5 |
| `film.sonic` | 9119382493 | Sonic Boom 1 (SFX) | ProSoundEffects | 8 |
| `film.sonic` | 9119382515 | Sonic Boom 2 (SFX) | ProSoundEffects | 7 |
| `film.sonic` | 9119382752 | Sonic Boom 3 (SFX) | ProSoundEffects | 6 |
| `film.horn` | 9119077417 | Ship Horn Uss Constellation 1 (SFX) | ProSoundEffects | 5 |
| `film.horn` | 9119077419 | Ship Horn Uss Constellation 2 (SFX) | ProSoundEffects | 5 |
| `film.tear` | 1837835093 | ONESHOT FX-Tear The Sky | APMOfficial | 9 |
| `film.groan` | 9116636433 | Metal Groans 1 (SFX) | ProSoundEffects | 8 |
| `film.groan` | 9116636731 | Metal Groans 2 (SFX) | ProSoundEffects | 8 |
| `film.groan` | 9116637654 | Metal Groans 8 (SFX) | ProSoundEffects | 5 |
| `film.groan` | 9116637795 | Metal Groans 9 (SFX) | ProSoundEffects | 7 |
| `film.stop` | 1837834244 | REVERSE HARD STOP-Noise Build 02 | APMOfficial | 4 |
| `film.stop` | 1837834264 | REVERSE HARD STOP-Noise Build 03 | APMOfficial | 4 |
| `film.stop` | 1837834271 | REVERSE HARD STOP-Noise Build 04 | APMOfficial | 4 |
| `film.stop` | 1837834298 | REVERSE HARD STOP-Noise Build 07 | APMOfficial | 4 |
| `film.stop` | 1837834330 | REVERSE HARD STOP-Noise Build 10 | APMOfficial | 4 |
| `film.stop.metal` | 1837834355 | REVERSE HARD STOP-Metal Build 01 | APMOfficial | 4 |
| `film.stop.metal` | 1837834352 | REVERSE HARD STOP-Metal Build 02 | APMOfficial | 4 |
| `film.stop.grit` | 1837834368 | REVERSE HARD STOP-Gritty Build 01 | APMOfficial | 5 |
| `film.stop.grit` | 1837834373 | REVERSE HARD STOP-Gritty Build 02 | APMOfficial | 4 |
| `film.stop.grit` | 1837834390 | REVERSE HARD STOP-Gritty Build 03 | APMOfficial | 4 |
| `film.stop.holy` | 9125626498 | Light Cone Suck Synth And Reverse Cymbal Bui (SFX) | ProSoundEffects | 6 |
| `film.stop.holy` | 9125626578 | Light Cone Suck Synth And Reverse Cymbal Bui (SFX) | ProSoundEffects | 6 |
| `film.stop.holy` | 9125626779 | Light Cone Suck Synth And Reverse Cymbal Bui (SFX) | ProSoundEffects | 6 |
| `film.stop.holy` | 9125626784 | Light Cone Suck Synth And Reverse Cymbal Bui (SFX) | ProSoundEffects | 6 |
| `film.stop.choir` | 9040286410 | Sacred Ground | APMOfficial | 18 |
| `film.riser` | 1837834530 | RISER-High Pulse Riser | APMOfficial | 13 |
| `film.riser` | 1837834536 | RISER-Peristent Riser | APMOfficial | 13 |
| `film.fall` | 1837832370 | LONG TRANSITIONS-Fall Into Abyss | APMOfficial | 13 |
| `film.suck` | 9120698917 | Whoosh By Reverse Thick Airy Swoosh In 1 (SFX) | ProSoundEffects | 6 |
| `film.suck` | 9120699643 | Whoosh By Reverse Thick Airy Swoosh In 2 (SFX) | ProSoundEffects | 6 |
| `film.suck` | 9120698965 | Whoosh By Reverse Thick Airy Swoosh In 3 (SFX) | ProSoundEffects | 6 |
| `film.suck` | 9120699211 | Whoosh By Reverse Thick Airy Swoosh In 4 (SFX) | ProSoundEffects | 6 |
| `film.rock.crash` | 9113216642 | Avalanche Crashing 1 (SFX) | ProSoundEffects | 4 |
| `film.rock.crash` | 9113216640 | Avalanche Crashing 2 (SFX) | ProSoundEffects | 3 |
| `film.rock.crash` | 9113217346 | Avalanche Crashing 4 (SFX) | ProSoundEffects | 3 |
| `film.rock.crash` | 9113219393 | Avalanche Rock Debris Crashing 1 (SFX) | ProSoundEffects | 3 |
| `film.rock.crash` | 9113219402 | Avalanche Rock Debris Crashing 2 (SFX) | ProSoundEffects | 2 |
| `film.rock.crash` | 9125366799 | Avalanche Crashing 5 (SFX) | ProSoundEffects | 3 |
| `film.rock.big` | 9113215872 | Avalanche Crashing 1 (SFX) | ProSoundEffects | 6 |
| `film.rock.big` | 9113224030 | Avalanche Rumbling 2 (SFX) | ProSoundEffects | 6 |
| `film.rock.big` | 9113224141 | Avalanche Rumbling 4 (SFX) | ProSoundEffects | 7 |
| `film.rock.big` | 9114219864 | Earthquake Cracking 3 (SFX) | ProSoundEffects | 5 |
| `film.rock.slide` | 9113224527 | Avalanche Very Deep Crumbling 3 (SFX) | ProSoundEffects | 17 |
| `film.rock.slide` | 9113224606 | Avalanche Very Deep Crumbling 4 (SFX) | ProSoundEffects | 17 |
| `film.rock.slide` | 9113224719 | Avalanche Very Deep Crumbling 5 (SFX) | ProSoundEffects | 17 |
| `film.rock.slide` | 9113218937 | Avalanche Deep Crumbling 3 (SFX) | ProSoundEffects | 16 |
| `film.rock.slide` | 9113219268 | Avalanche Deep Crumbling 9 (SFX) | ProSoundEffects | 16 |
| `film.rock.hit` | 9118610078 | Rock Impact 10 (SFX) | ProSoundEffects | 2 |
| `film.rock.hit` | 9118613208 | Rock Impact 11 (SFX) | ProSoundEffects | 2 |
| `film.rock.hit` | 9118613444 | Rock Impact 15 (SFX) | ProSoundEffects | 2 |
| `film.rock.hit` | 9118613457 | Rock Impact 16 (SFX) | ProSoundEffects | 3 |
| `film.rock.hit` | 9118613697 | Rock Impact 18 (SFX) | ProSoundEffects | 2 |
| `film.rock.hit` | 9118614718 | Rock Impact 1 (SFX) | ProSoundEffects | 3 |
| `film.rock.hit` | 9118616096 | Rock Impact 11 (SFX) | ProSoundEffects | 2 |
| `film.rock.drop` | 9125392275 | Big Rocks Drop Interior Muffled Some Debris  (SFX) | ProSoundEffects | 5 |
| `film.rock.drop` | 9125392392 | Big Rocks Drop Interior Muffled Some Debris  (SFX) | ProSoundEffects | 5 |
| `film.rock.drop` | 9125392421 | Big Rocks Drop Interior Muffled Some Debris  (SFX) | ProSoundEffects | 5 |
| `film.rock.drop` | 9125392439 | Big Rocks Drop Interior Muffled Some Debris  (SFX) | ProSoundEffects | 6 |
| `film.rock.crack` | 9118584956 | Rock Cracks Big Boulder Hits 1 (SFX) | ProSoundEffects | 3 |
| `film.rock.crack` | 9118585294 | Rock Cracks Big Boulder Hits 5 (SFX) | ProSoundEffects | 2 |
| `film.rock.crack` | 9118615857 | Rock Impact 10 (SFX) | ProSoundEffects | 2 |
| `film.rock.crack` | 9118613688 | Rock Impact 17 (SFX) | ProSoundEffects | 2 |
| `film.rock.break` | 9114221862 | Earthquake Debris Rock Bursts Scattering 1 (SFX) | ProSoundEffects | 5 |
| `film.rock.break` | 9114221908 | Earthquake Debris Rock Bursts Scattering 2 (SFX) | ProSoundEffects | 6 |
| `film.rock.break` | 9114222038 | Earthquake Debris Rock Bursts Scattering 3 (SFX) | ProSoundEffects | 5 |
| `film.rock.break` | 9114222042 | Earthquake Debris Rock Bursts Scattering 4 (SFX) | ProSoundEffects | 7 |
| `film.rock.shower` | 9113218105 | Avalanche Debris 1 (SFX) | ProSoundEffects | 10 |
| `film.rock.chips` | 9118582938 | Rock Crack Crackling Debris Splattering 1 (SFX) | ProSoundEffects | 2 |
| `film.rock.chips` | 9118582917 | Rock Crack Crackling Debris Splattering 2 (SFX) | ProSoundEffects | 2 |
| `film.rock.chips` | 9118582978 | Rock Crack Crackling Debris Splattering 3 (SFX) | ProSoundEffects | 3 |
| `film.rock.chips` | 9118583402 | Rock Crack Crackling Debris Splattering 7 (SFX) | ProSoundEffects | 3 |
| `film.rock.tomb` | 9118582585 | Rock Crack 2 (SFX) | ProSoundEffects | 6 |
| `film.rock.tomb` | 9118582680 | Rock Crack 4 (SFX) | ProSoundEffects | 5 |
| `film.rock.tomb` | 9113219397 | Avalanche Rock Cracks 2 (SFX) | ProSoundEffects | 4 |
| `film.rock.drag` | 9125883248 | Rock Scrape Huge Boulder Movement Across Dir (SFX) | ProSoundEffects | 9 |
| `film.rock.drag` | 9125883255 | Rock Scrape Huge Boulder Movement Across Dir (SFX) | ProSoundEffects | 6 |
| `film.rock.drag` | 9125883506 | Rock Scrape Huge Boulder Movement Across Dir (SFX) | ProSoundEffects | 7 |
| `film.rock.drag` | 9125883521 | Rock Scrape Huge Boulder Movement Across Dir (SFX) | ProSoundEffects | 6 |
| `film.rock.slab` | 9125878961 | Rock Scrape Deep Clunky Slides Rumbling Thun (SFX) | ProSoundEffects | 4 |
| `film.rock.slab` | 9125880551 | Rock Scrape Deep Clunky Slides Rumbling Thun (SFX) | ProSoundEffects | 4 |
| `film.rock.slab` | 9125880790 | Rock Scrape Deep Clunky Slides Rumbling Thun (SFX) | ProSoundEffects | 4 |
| `film.rock.slab` | 9125878391 | Rock Scrape Deep Clunky Slides Rumbling Thun (SFX) | ProSoundEffects | 3 |
| `film.rock.tumble` | 9118694978 | Rock Tumble Ravine Crack Over Boulder 8 (SFX) | ProSoundEffects | 4 |
| `film.rock.tumble` | 9118694686 | Rock Tumble Ravine Crack Over Boulder 7 (SFX) | ProSoundEffects | 6 |
| `film.quake` | 9114222747 | Earthquake Deep Subterranean Booms 3 (SFX) | ProSoundEffects | 46 |
| `film.quake` | 9114223844 | Earthquake Deep Subterranean Booms 3 (SFX) | ProSoundEffects | 40 |
| `film.rock.split` | 9114219690 | Earthquake Cracking 1 (SFX) | ProSoundEffects | 8 |
| `film.rock.split` | 9114219688 | Earthquake Cracking 2 (SFX) | ProSoundEffects | 7 |
| `film.rock.split` | 9114220331 | Earthquake Cracking 3 (SFX) | ProSoundEffects | 8 |
| `film.rock.split` | 9114220333 | Earthquake Cracking 4 (SFX) | ProSoundEffects | 10 |
| `film.holy.chorus` | 1846114947 | Conflicts Of Opinion D | APMOfficial | 8 |
| `film.holy.chorus` | 1848098909 | Cloudy Skies M | APMOfficial | 13 |
| `film.holy.chorus` | 1846114039 | Senseweaves B | APMOfficial | 15 |
| `film.holy.chorus` | 1848124042 | Broken Syntax | APMOfficial | 14 |
| `film.holy.choir` | 9114791989 | Heavenly Presence Thick Melodic Choir Pad 1 (SFX) | ProSoundEffects | 36 |
| `film.holy.choir` | 9114791988 | Heavenly Presence Thick Melodic Choir Pad 2 (SFX) | ProSoundEffects | 36 |
| `film.holy.choir` | 9114792002 | Heavenly Presence Thick Melodic Choir Pad 3 (SFX) | ProSoundEffects | 36 |
| `film.holy.shout` | 9039598193 | Ad Mortem (sting a) | APMOfficial | 7 |
| `film.holy.shout` | 1841323713 | Angelic Ah Sting | APMOfficial | 8 |
| `film.holy.shout` | 1836704972 | Soul Hunter | APMOfficial | 10 |
| `film.holy.shout` | 1836246033 | Dark Avenger | APMOfficial | 9 |
| `film.holy.shout` | 1846902441 | Drama Sting 7 | APMOfficial | 7 |
| `film.holy.wrath` | 1842438785 | Days of Wrath (a edit 1) | APMOfficial | 28 |
| `film.holy.wrath` | 1836222451 | Requiem, Dies Irae - Theme 2 To End | APMOfficial | 33 |
| `film.holy.chant` | 9043351479 | GREGORIAN 01 | APMOfficial | 36 |
| `film.holy.chant` | 9043351784 | GREGORIAN 02 | APMOfficial | 34 |
| `film.holy.chant` | 9043351765 | GREGORIAN 03 | APMOfficial | 17 |
| `film.holy.chant` | 9043351958 | GREGORIAN 06 | APMOfficial | 15 |
| `film.holy.arrive` | 1836222453 | Requiem, Sanctus | APMOfficial | 15 |
| `film.holy.burst` | 9039598670 | Only Light (sting) | APMOfficial | 7 |
| `film.holy.burst` | 1836246033 | Dark Avenger | APMOfficial | 9 |
| `film.holy.power` | 9046341885 | Black Dawn Orch Swell | APMOfficial | 11 |
| `film.holy.bell` | 9126005605 | Sting Rumble Deep Church Bell Ringing Hummin (SFX) | ProSoundEffects | 22 |
| `film.holy.bell` | 9126005610 | Sting Rumble Deep Church Bell Ringing Hummin (SFX) | ProSoundEffects | 23 |
| `film.holy.bell` | 9126005637 | Sting Rumble Deep Church Bell Ringing Hummin (SFX) | ProSoundEffects | 22 |
| `film.holy.bell` | 9126005781 | Sting Rumble Deep Church Bell Ringing Hummin (SFX) | ProSoundEffects | 22 |
| `film.holy.toll` | 9113803913 | Church Bell Single Hits Double At Head 1 (SFX) | ProSoundEffects | 12 |
| `film.holy.toll` | 9113804175 | Church Bell Single Hits Double At Head 2 (SFX) | ProSoundEffects | 9 |
| `film.holy.toll` | 9113804189 | Church Bell Single Hits Double At Head 3 (SFX) | ProSoundEffects | 8 |
| `film.holy.wail` | 9120358057 | Unhappy Angels Discordant Choral Wail Airy 1 (SFX) | ProSoundEffects | 18 |
| `film.holy.wail` | 9120358061 | Unhappy Angels Discordant Choral Wail Airy 2 (SFX) | ProSoundEffects | 26 |
| `film.holy.glow` | 1846114466 | Secret Hopes B | APMOfficial | 13 |
| `film.holy.glow` | 1846115298 | A Human Touch B | APMOfficial | 19 |
| `film.holy.glow` | 9113802577 | Choral Wind Group Ahs Eerie Whisper Like 1 (SFX) | ProSoundEffects | 18 |
| `film.holy.glow` | 9113802588 | Choral Wind Group Ahs Eerie Whisper Like 2 (SFX) | ProSoundEffects | 18 |
| `film.bed.dread` | 1837835491 | DRONE-Dark Waters | APMOfficial | 48 |
| `film.bed.dread` | 1837835575 | DRONE-Hidden Evil Thoughts | APMOfficial | 54 |
| `film.bed.machine` | 1837835371 | DRONE-Groaning Ghost Machine | APMOfficial | 29 |
| `film.bed.machine` | 9114353374 | Evil Drone Deep Unsetting Rumbly Keening 3 (SFX) | ProSoundEffects | 74 |
| `film.bed.chorus` | 1846114196 | Floating Beauty B | APMOfficial | 38 |
| `film.bed.chorus` | 1846115972 | Without Walls | APMOfficial | 34 |
| `film.bed.choir` | 9114792221 | Heavenly Presence Thick Melodic Choir Pad 4 (SFX) | ProSoundEffects | 52 |
| `film.bed.choir` | 9114791989 | Heavenly Presence Thick Melodic Choir Pad 1 (SFX) | ProSoundEffects | 36 |
| `film.bed.dark` | 9125604611 | Heavenly Presence Lower Pitch Choral Drone E (SFX) | ProSoundEffects | 36 |
| `film.bed.dark` | 9043351784 | GREGORIAN 02 | APMOfficial | 34 |
| `film.bed.quake` | 9112775181 | Earthquake Rumble 2 (SFX) | ProSoundEffects | 49 |
| `film.bed.quake` | 9112775165 | Earthquake Rumble 1 (SFX) | ProSoundEffects | 36 |
| `blade.swish` | 9119749145 | Sword Swish 102 (SFX) | ProSoundEffects | 1 |
| `blade.swish` | 9119749263 | Sword Swish 5 (SFX) | ProSoundEffects | 1 |
| `blade.swish` | 9119749931 | Sword Swishes 2 (SFX) | ProSoundEffects | 1 |
| `blade.swish` | 9119750447 | Sword Swishes 9 (SFX) | ProSoundEffects | 1 |
| `blade.swish` | 9126013644 | Swish Med High End Sharp Swords Fast Punches (SFX) | ProSoundEffects | 1 |
| `blade.swish` | 12222216 | swordslash.wav | Roblox | 1 |
| `heavy.whoosh` | 9120742729 | Whoosh Thick Quick Multiple Variations 1 (SFX) | ProSoundEffects | 1 |
| `heavy.whoosh` | 9120742716 | Whoosh Thick Quick Multiple Variations 2 (SFX) | ProSoundEffects | 1 |
| `heavy.whoosh` | 9120742710 | Whoosh Thick Quick Multiple Variations 3 (SFX) | ProSoundEffects | 1 |
| `heavy.whoosh` | 9126229927 | Whoosh By Fast Airy Swooshing Whipping Thuds (SFX) | ProSoundEffects | 1 |
| `thrust.swish` | 12222208 | swordlunge.wav | Roblox | 1 |
| `thrust.swish` | 9119699577 | Swish High End Thin Sharp Thick 1 (SFX) | ProSoundEffects | 1 |
| `thrust.swish` | 9119691969 | Swish Brass Rod Airy Sharp Sword 8 (SFX) | ProSoundEffects | 2 |
| `blunt.whoosh` | 9120728815 | Whoosh Heavy Punches 1 (SFX) | ProSoundEffects | 1 |
| `blunt.whoosh` | 9120728883 | Whoosh Heavy Punches 2 (SFX) | ProSoundEffects | 1 |
| `blunt.whoosh` | 9113305619 | Baseball Bat Swing 5 (SFX) | ProSoundEffects | 1 |
| `fist.whoosh` | 9120729007 | Whoosh Heavy Punches 3 (SFX) | ProSoundEffects | 1 |
| `fist.whoosh` | 9120729005 | Whoosh Heavy Punches 4 (SFX) | ProSoundEffects | 1 |
| `fist.whoosh` | 9120729339 | Whoosh Heavy Punches 7 (SFX) | ProSoundEffects | 1 |
| `fist.whoosh` | 9120729412 | Whoosh Heavy Punches 8 (SFX) | ProSoundEffects | 1 |
| `bow.draw` | 9125407239 | Bow Stretches Wood Creaking Ripping Tearing  (SFX) | ProSoundEffects | 1 |
| `bow.release` | 9113167619 | Arrow Pass Bys 12 (SFX) | ProSoundEffects | 3 |
| `bow.release` | 9113166993 | Arrow Pass Bys 1 (SFX) | ProSoundEffects | 2 |
| `bow.release` | 9113167197 | Arrow Pass Bys 6 (SFX) | ProSoundEffects | 2 |
| `crossbow.fire` | 9114001369 | Crossbow Fire 12 (SFX) | ProSoundEffects | 1 |
| `crossbow.fire` | 9114002577 | Crossbow Fire 3 (SFX) | ProSoundEffects | 2 |
| `crossbow.fire` | 9114001362 | Crossbow Fire 14 (SFX) | ProSoundEffects | 1 |
| `thrown.whoosh` | 12222200 | swoosh.wav | Roblox | 0 |
| `thrown.whoosh` | 9116904947 | Metal Tube Swishes Single And Multiple 16 (SFX) | ProSoundEffects | 0 |
| `thrown.whoosh` | 9113166206 | Arrow Out Whooshing Pass By 1 (SFX) | ProSoundEffects | 3 |
| `whip.crack` | 9113612888 | Buggy Whip Quick Swish Crack 11 (SFX) | ProSoundEffects | 1 |
| `whip.crack` | 9113611449 | Buggy Whip Light Crack Swish Many Versions 6 (SFX) | ProSoundEffects | 1 |
| `whip.crack` | 9120669139 | Whip Swish 2 (SFX) | ProSoundEffects | 2 |
| `chain.rattle` | 9113760085 | Chain Movement 1 (SFX) | ProSoundEffects | 1 |
| `chain.rattle` | 9113760230 | Chain Movement 2 (SFX) | ProSoundEffects | 2 |
| `spell.whoosh` | 9116402961 | Magic Movement Airy Whips Swooshes 67 (SFX) | ProSoundEffects | 1 |
| `spell.whoosh` | 9125647922 | Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX) | ProSoundEffects | 1 |
| `spell.whoosh` | 9125648149 | Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX) | ProSoundEffects | 1 |
| `bell.chime` | 9116394545 | Magic Glows Soft Clusters Of Chiming Hits 1 (SFX) | ProSoundEffects | 2 |
| `bell.chime` | 9116394876 | Magic Glows Soft Clusters Of Chiming Hits 2 (SFX) | ProSoundEffects | 2 |
| `armor.rattle` | 9113156159 | Armor Metal 1 (SFX) | ProSoundEffects | 1 |
| `blade.draw` | 9119742466 | Sword Draw Clang Unsheathing Two Sabers 1 (SFX) | ProSoundEffects | 1 |
| `blade.draw` | 12222225 | unsheath.wav | Roblox | 1 |
| `equip.gear` | 17208323435 | Roblox GUI - Equip | Roblox | 1 |
| `blade.hit` | 9119746598 | Sword Hit 1 (SFX) | ProSoundEffects | 1 |
| `blade.hit` | 9119746592 | Sword Hit 2 (SFX) | ProSoundEffects | 1 |
| `blade.hit` | 9119746751 | Sword Hit 4 (SFX) | ProSoundEffects | 1 |
| `blade.hit` | 9119747120 | Sword Impact 102 (SFX) | ProSoundEffects | 1 |
| `blade.hit` | 9116196826 | Knife Shing 101 (SFX) | ProSoundEffects | 0 |
| `heavy.hit` | 9119747138 | Sword Impact 202 (SFX) | ProSoundEffects | 2 |
| `heavy.hit` | 9113225986 | Axe Impact Giant Thuddy Hits On Wood Floor 5 (SFX) | ProSoundEffects | 1 |
| `heavy.hit` | 9116673678 | Metal Impact Heavy Clunking Hits Scraping 1 (SFX) | ProSoundEffects | 2 |
| `thrust.hit` | 9119707097 | Swish Suck Reversed Metallic Swoosh Impact 1 (SFX) | ProSoundEffects | 1 |
| `thrust.hit` | 9119707271 | Swish Suck Reversed Metallic Swoosh Impact 2 (SFX) | ProSoundEffects | 1 |
| `thrust.hit` | 9113449585 | Blade Hits Metal Rod On Knife Impacts 10 (SFX) | ProSoundEffects | 1 |
| `blunt.hit` | 9125672726 | Metal Impact Sledge Hammer Hits On 5 Ft I- B (SFX) | ProSoundEffects | 2 |
| `blunt.hit` | 9116675967 | Metal Impact Railroad Hammer 1 (SFX) | ProSoundEffects | 2 |
| `blunt.hit` | 9117969687 | Punch Kit Beefy Hit 2 (SFX) | ProSoundEffects | 2 |
| `blunt.hit` | 12221984 | collide.wav | Roblox | 1 |
| `arrow.hit` | 9113162981 | Arrow In And Hit 6 (SFX) | ProSoundEffects | 2 |
| `arrow.hit` | 9113161406 | Arrow In And Hit 13 (SFX) | ProSoundEffects | 3 |
| `arrow.hit` | 9113161857 | Arrow In And Hit 19 (SFX) | ProSoundEffects | 3 |
| `bolt.hit` | 9113998001 | Crossbow Bolts Impact 3 (SFX) | ProSoundEffects | 2 |
| `bolt.hit` | 9113999645 | Crossbow Bolts Impact 38 (SFX) | ProSoundEffects | 1 |
| `bolt.hit` | 9113999366 | Crossbow Bolts Impact 30 (SFX) | ProSoundEffects | 1 |
| `knife.hit` | 9116197039 | Knife Shing 4 (SFX) | ProSoundEffects | 1 |
| `knife.hit` | 9116197041 | Knife Shing 3 (SFX) | ProSoundEffects | 1 |
| `whip.hit` | 9120200619 | Towel Cracks Low Intensity Whipping Hits 2 (SFX) | ProSoundEffects | 1 |
| `whip.hit` | 9113764229 | Chains And Metal Impacts 2 (SFX) | ProSoundEffects | 2 |
| `whip.hit` | 9113764330 | Chains And Metal Impacts 4 (SFX) | ProSoundEffects | 2 |
| `spell.hit` | 9116405618 | Magic Poofs Short Breathy Bursts Punchy 2 (SFX) | ProSoundEffects | 2 |
| `spell.hit` | 9116385087 | Magic Burst 5 (SFX) | ProSoundEffects | 2 |
| `bell.hit` | 9126073001 | Synth Sparkle Tone High Pitch Bell Tone Ding (SFX) | ProSoundEffects | 1 |
| `fist.hit` | 9117969717 | Punch Kit Beefy Hit 3 (SFX) | ProSoundEffects | 2 |
| `fist.hit` | 9117969878 | Punch Kit Beefy Hit 4 (SFX) | ProSoundEffects | 2 |
| `fist.hit` | 9117969420 | Punching Bag Hits 22 (SFX) | ProSoundEffects | 1 |
| `shield.hit` | 9119074309 | Shield Impacts 2 (SFX) | ProSoundEffects | 2 |
| `shield.hit` | 9119072660 | Shield Clang As Hit Metal Sword Hubcap 1 (SFX) | ProSoundEffects | 1 |
| `shield.hit` | 9119073323 | Shield Impacts 9 (SFX) | ProSoundEffects | 0 |
| `shield.hit` | 9119075967 | Shield Impacts 19 (SFX) | ProSoundEffects | 2 |
| `fire.whoosh` | 9114439868 | Fire Whoosh 11 (SFX) | ProSoundEffects | 1 |
| `fire.whoosh` | 9114442751 | Fire Whoosh 2 (SFX) | ProSoundEffects | 1 |
| `fire.ball` | 9114428740 | Fireball Pass By 1 (SFX) | ProSoundEffects | 4 |
| `fire.ball` | 9114428748 | Fireball Burning Whoosh By 2 (SFX) | ProSoundEffects | 5 |
| `fire.burst` | 9117983605 | Pyro Fire Ball Burst 9 (SFX) | ProSoundEffects | 2 |
| `fire.burst` | 9117987278 | Pyro Fire Ball Burst 12 (SFX) | ProSoundEffects | 1 |
| `fire.explode` | 9117982781 | Pyro Explosion 3 (SFX) | ProSoundEffects | 2 |
| `fire.explode` | 9117982785 | Pyro Explosion 4 (SFX) | ProSoundEffects | 1 |
| `fire.explode` | 3149249837 | Cannon_Explode | Roblox | 4 |
| `fire.explode` | 9114554567 | Gas Fire Explosion 3 (SFX) | ProSoundEffects | 4 |
| `fire.sizzle` | 9119165650 | Sizzle Short And Explosive Sear 4 (SFX) | ProSoundEffects | 1 |
| `frost.crackle` | 9114858583 | Ice Crackle Large Block Cracks 1 (SFX) | ProSoundEffects | 4 |
| `frost.chill` | 9125632802 | Lung Wind Whoosh Breathy Blasts Arctic Chill (SFX) | ProSoundEffects | 6 |
| `frost.shatter` | 9114855626 | Ice Block Drop To Concrete Shatter 1 (SFX) | ProSoundEffects | 1 |
| `frost.shatter` | 9114856749 | Ice Block Drop To Concrete Shatter 9 (SFX) | ProSoundEffects | 1 |
| `frost.shatter` | 9114855643 | Ice Block Drop To Concrete Shatter 2 (SFX) | ProSoundEffects | 2 |
| `frost.shatter` | 12222005 | glassbreak.wav | Roblox | 2 |
| `frost.cracks` | 9114858761 | Ice Cracks 2 (SFX) | ProSoundEffects | 6 |
| `volt.static` | 9114246318 | Electricity Static 1 (SFX) | ProSoundEffects | 3 |
| `volt.zap` | 9114277757 | Electric Zaps 12 (SFX) | ProSoundEffects | 1 |
| `volt.zap` | 9114277338 | Electric Zaps 4 (SFX) | ProSoundEffects | 2 |
| `volt.whoosh` | 9114276859 | Electric Whoosh Bys In Groups Buzzy 9 (SFX) | ProSoundEffects | 1 |
| `volt.burst` | 9116275992 | Lightning Flashes Quick Electrical Bursts 12 (SFX) | ProSoundEffects | 1 |
| `volt.burst` | 9116275998 | Lightning Flashes Quick Electrical Bursts 13 (SFX) | ProSoundEffects | 1 |
| `volt.burst` | 9113150065 | Arc Zaps Phasey Short Bursts Ringing Blast 1 (SFX) | ProSoundEffects | 2 |
| `volt.arc` | 9114237705 | Electric Arcing 6 (SFX) | ProSoundEffects | 2 |
| `volt.crack` | 9126067628 | Synth Lightning Crack Sharp Some Rolling Tai (SFX) | ProSoundEffects | 2 |
| `thunder` | 12222030 | HalloweenThunder.wav | Roblox | 4 |
| `thunder` | 12222019 | HalloweenLightning.wav | Roblox | 5 |
| `thunder` | 9120016738 | Thunder Distant Boom Thud Rapid Hits 2 (SFX) | ProSoundEffects | 4 |
| `thunder` | 9120016256 | Thunder Cracks Big Rumbling Blasts Booming 3 (SFX) | ProSoundEffects | 7 |
| `wind.suck` | 9126236071 | Wind Suck Slow Backwards Swooshing Build Up  (SFX) | ProSoundEffects | 4 |
| `wind.burst` | 9120749129 | Wind Burst Alien Vortex Blasts 1 (SFX) | ProSoundEffects | 1 |
| `wind.burst` | 9120748924 | Wind Burst Alien Vortex Blasts 2 (SFX) | ProSoundEffects | 2 |
| `wind.burst` | 9120749306 | Wind Burst Alien Vortex Blasts 7 (SFX) | ProSoundEffects | 2 |
| `wind.burst` | 9126229273 | Whoosh By Fast Airy Swooshing Whipping Thuds (SFX) | ProSoundEffects | 1 |
| `wind.big` | 9120749149 | Wind Burst Alien Vortex Blasts 4 (SFX) | ProSoundEffects | 3 |
| `wind.big` | 9120769331 | Wind Whoosh Sonic Boom Low End Impact 1 (SFX) | ProSoundEffects | 6 |
| `earth.rumble` | 9114032606 | Debris Movement 5 (SFX) | ProSoundEffects | 3 |
| `earth.scrape` | 9118617342 | Rock Impact Large Hit Scrape 1 (SFX) | ProSoundEffects | 1 |
| `earth.crack` | 9125869504 | Rock Cracks Rock Hitting Rock Impact Debris  (SFX) | ProSoundEffects | 2 |
| `earth.crack` | 9118587493 | Rock Drop On Concrete Drops Breaks 1 (SFX) | ProSoundEffects | 1 |
| `earth.crack` | 9118587494 | Rock Drop On Concrete Drops Breaks 2 (SFX) | ProSoundEffects | 2 |
| `earth.burst` | 9114221862 | Earthquake Debris Rock Bursts Scattering 1 (SFX) | ProSoundEffects | 5 |
| `earth.burst` | 9114086455 | Dirt Explosion 3 (SFX) | ProSoundEffects | 5 |
| `earth.quake` | 9114224432 | Earthquake Explosion 3 (SFX) | ProSoundEffects | 7 |
| `water.bubble` | 9113604979 | Bubble Whooshes Liquid Pass By 1 (SFX) | ProSoundEffects | 1 |
| `water.burst` | 9120502958 | Water Burst Boom Blast Hissing Spray 1 (SFX) | ProSoundEffects | 3 |
| `water.splash` | 9117822998 | Pool Jumps Splashes Water Impact Swimming 3 (SFX) | ProSoundEffects | 2 |
| `water.splash` | 9125703162 | Mud Puddle Splash Shallow Water Impacts Hits (SFX) | ProSoundEffects | 1 |
| `water.splash` | `rbxasset://sounds/impact_water.mp3` | impact_water.mp3 | built into the client | |
| `water.boom` | 9120503525 | Water Burst Boom Blast Some Whirring Hum 1 (SFX) | ProSoundEffects | 4 |
| `water.flow` | 9120674127 | Whirlpool Flowing 1 (SFX) | ProSoundEffects | 4 |
| `holy.rise` | 9125626856 | Light Cone Suck Synth And Reverse Cymbal Bui (SFX) | ProSoundEffects | 3 |
| `holy.chime` | 9116394756 | Magic Glows Soft Clusters Of Chiming Hits 3 (SFX) | ProSoundEffects | 4 |
| `holy.chime` | 9119447936 | Sparkle Bell Tree Wind Chimes 1 (SFX) | ProSoundEffects | 5 |
| `holy.ding` | 9126073011 | Synth Sparkle Tone High Pitch Bell Tone Ding (SFX) | ProSoundEffects | 2 |
| `holy.ding` | 9126072027 | Synth Sparkle Tone High Pitch Bell Tone Burs (SFX) | ProSoundEffects | 1 |
| `holy.swell` | 9125544480 | Energy Blast Big Deep Horn Swell Reverberant (SFX) | ProSoundEffects | 7 |
| `holy.choir` | 9113123536 | Angel Wails 5 (SFX) | ProSoundEffects | 6 |
| `void.suck` | 9118159096 | Reverse Suck 2 (SFX) | ProSoundEffects | 2 |
| `void.suck` | 9118808396 | Sci Fi Reverse Suck Close 3 (SFX) | ProSoundEffects | 1 |
| `void.reverse` | 9118158081 | Reversed Whoosh Backwards Hissing Burst 1 (SFX) | ProSoundEffects | 2 |
| `void.reverse` | 9118158113 | Reversed Whoosh Backwards Hissing Burst 2 (SFX) | ProSoundEffects | 2 |
| `void.boom` | 9120057087 | Time Warp Searing Build Up Boomy Explosion 5 (SFX) | ProSoundEffects | 3 |
| `void.boom` | 9120057111 | Time Warp Searing Build Up Boomy Explosion 4 (SFX) | ProSoundEffects | 3 |
| `void.blast` | 9126050066 | Synth Blast Space Explosion Reverberant Tail (SFX) | ProSoundEffects | 7 |
| `void.blast` | 9126102254 | Time Warp Big Explosion Blast Boom Tonal Tai (SFX) | ProSoundEffects | 6 |
| `void.whisper` | 9114228524 | Eerie Whispering Eerie Reverberant Demon 2 (SFX) | ProSoundEffects | 2 |
| `venom.bubble` | 9112872239 | Small Bubbles Water Surface Float Up Pop 5 (SFX) | ProSoundEffects | 1 |
| `venom.spray` | 9119991930 | Termite Sprays Acid Hissing Bursts 2 (SFX) | ProSoundEffects | 2 |
| `venom.spray` | 9119991802 | Termite Sprays Acid Hissing Bursts 3 (SFX) | ProSoundEffects | 2 |
| `venom.squish` | 9126209045 | Wet Newspaper Squish Sloshy Impact Suction 1 (SFX) | ProSoundEffects | 1 |
| `venom.squish` | 9116319322 | Liquid Squish 2 (SFX) | ProSoundEffects | 4 |
| `venom.squish` | 9120583506 | Water Slushing Slightly Goopy Squish 1 (SFX) | ProSoundEffects | 3 |
| `arcane.rise` | 9117297453 | Phasey Synth Power Up High Pitched Rise 2 (SFX) | ProSoundEffects | 3 |
| `arcane.burst` | 9116384485 | Magic Burst 1 (SFX) | ProSoundEffects | 3 |
| `arcane.burst` | 9116384473 | Magic Burst 2 (SFX) | ProSoundEffects | 3 |
| `arcane.burst` | 9116385087 | Magic Burst 5 (SFX) | ProSoundEffects | 2 |
| `arcane.shimmer` | 9125646918 | Magic Whooshes Pass Bys Metallic Shimmering  (SFX) | ProSoundEffects | 2 |
| `arcane.morph` | 9116421550 | Magic Transformation 6 (SFX) | ProSoundEffects | 2 |
| `arcane.beam` | 9114340693 | Energy Pass By Sci Fi Tonal Whooshes 1 (SFX) | ProSoundEffects | 3 |
| `arcane.blast` | 9114314399 | Energy Blasts 4 (SFX) | ProSoundEffects | 4 |
| `heal.sparkle` | 9125635426 | Magical Exit Sparkling Pass Bys Clinking Chi (SFX) | ProSoundEffects | 4 |
| `heal.fall` | 9116418035 | Magic Tone Falling Shimmer Flanged 3 (SFX) | ProSoundEffects | 3 |
| `heal.aura` | 17208327798 | Roblox GUI - Aura | Roblox | 2 |
| `buff.up` | 9117887138 | Power Up Sweeteners 3 (SFX) | ProSoundEffects | 2 |
| `buff.up` | 9117886660 | Power Up Sweeteners 16 (SFX) | ProSoundEffects | 1 |
| `move.whoosh` | 9126229488 | Whoosh By Fast Airy Swooshing Whipping Thuds (SFX) | ProSoundEffects | 1 |
| `move.whoosh` | 9116402961 | Magic Movement Airy Whips Swooshes 67 (SFX) | ProSoundEffects | 1 |
| `air.pound` | 9125577419 | Giant Air Blast Low Bursts Pound Many Versio (SFX) | ProSoundEffects | 2 |
| `magic.poof` | 9116406610 | Magic Poofs Thumpy Wheezy Exhale 1 (SFX) | ProSoundEffects | 2 |
| `magic.poof` | 9116405713 | Magic Poofs Short Breathy Bursts Punchy 2 (SFX) | ProSoundEffects | 2 |
| `goblin.growl` | 9114624345 | Goblin Growl 1 (SFX) | ProSoundEffects | 2 |
| `goblin.growl` | 9114624343 | Goblin Growl 2 (SFX) | ProSoundEffects | 3 |
| `goblin.stutter` | 9114625192 | Goblin Stutter 2 (SFX) | ProSoundEffects | 2 |
| `goblin.stutter` | 9114624510 | Goblin Growl 4 (SFX) | ProSoundEffects | 2 |
| `goblin.hurt` | 9114625189 | Goblin Stutter 3 (SFX) | ProSoundEffects | 2 |
| `goblin.croak` | 9114624129 | Goblin Croak 5 (SFX) | ProSoundEffects | 4 |
| `orc.growl` | 9114628321 | Goliath Vocal Deep Growling Voice 17 (SFX) | ProSoundEffects | 2 |
| `orc.growl` | 9114628620 | Goliath Vocal Deep Growling Voice 21 (SFX) | ProSoundEffects | 3 |
| `orc.attack` | 9114628357 | Goliath Vocal Deep Growling Voice 18 (SFX) | ProSoundEffects | 1 |
| `orc.attack` | 9114628818 | Goliath Vocal Deep Growling Voice 22 (SFX) | ProSoundEffects | 3 |
| `orc.groan` | 9113636490 | Bull Monster Groan 1 (SFX) | ProSoundEffects | 1 |
| `orc.groan` | 9113636681 | Bull Monster Groan 3 (SFX) | ProSoundEffects | 1 |
| `orc.groan` | 9113636491 | Bull Monster Groan 2 (SFX) | ProSoundEffects | 1 |
| `humanoid.hiss` | 9116430990 | Magic Vocal Hiss Sharp Swooshing Pass By 2 (SFX) | ProSoundEffects | 2 |
| `humanoid.grunt` | 9116451392 | Male Grunts Two Men Fighting With Spear 2 (SFX) | ProSoundEffects | 1 |
| `humanoid.grunt` | 9116451917 | Male Grunts Two Men Fighting With Spear 6 (SFX) | ProSoundEffects | 1 |
| `humanoid.grunt` | 9116451911 | Male Grunts Two Men Fighting With Spear 7 (SFX) | ProSoundEffects | 1 |
| `humanoid.grunt` | 9116451377 | Male Grunts Two Men Fighting With Spear 1 (SFX) | ProSoundEffects | 3 |
| `humanoid.hurt` | 9116451739 | Male Grunts Two Men Fighting With Spear 3 (SFX) | ProSoundEffects | 1 |
| `ghost.exhale` | 9114572768 | Ghostly Exhale Breathy Slow Cu 1 (SFX) | ProSoundEffects | 3 |
| `ghost.exhale` | 9114573102 | Ghostly Exhale Long Breathy Slow Cu 2 (SFX) | ProSoundEffects | 6 |
| `giant.voice` | 9114630281 | Goliath Vocal Deep Growling Voice 46 (SFX) | ProSoundEffects | 3 |
| `giant.step` | 9114080709 | Dinosaur Footsteps Boomy Thumps 16 (SFX) | ProSoundEffects | 3 |
| `beast.growl` | 9120788137 | Wolf Growl 3 (SFX) | ProSoundEffects | 2 |
| `beast.growl` | 9116311527 | Lion Snarl 3 (SFX) | ProSoundEffects | 1 |
| `beast.attack` | 9120790555 | Wolf Snarl 1 (SFX) | ProSoundEffects | 2 |
| `beast.attack` | 9116302323 | Lion Roar Short Blast Attack Angry Sharp 2 (SFX) | ProSoundEffects | 2 |
| `beast.attack` | 9117733732 | Polar Bear 1 (SFX) | ProSoundEffects | 2 |
| `beast.hurt` | 9116304872 | Lion Roar Tired 12 (SFX) | ProSoundEffects | 2 |
| `beast.die` | 9116306682 | Lion Roar Tired 33 (SFX) | ProSoundEffects | 2 |
| `insect.buzz` | 9113974108 | Creature Mix Big Flying Insects 1 (SFX) | ProSoundEffects | 1 |
| `insect.munch` | 9113986695 | Creatures Munch Army Of Crablike Insects 7 (SFX) | ProSoundEffects | 2 |
| `insect.click` | 9113957586 | Crab Claw Repetitive Clicks 8 (SFX) | ProSoundEffects | 0 |
| `insect.hurt` | 9113977066 | Creature Mix Big Flying Insects 35 (SFX) | ProSoundEffects | 1 |
| `spider.hiss` | 9113989919 | Creature Vocal Spider Hiss Exhale 1 (SFX) | ProSoundEffects | 1 |
| `spider.attack` | 9125471800 | Creature Mix Big Spider Attack Vocal Footste (SFX) | ProSoundEffects | 1 |
| `spider.attack` | 9113991185 | Creature Vocal Spider Hiss Squawk 4 (SFX) | ProSoundEffects | 2 |
| `spider.hurt` | 9113991277 | Creature Vocal Spider Hiss Squawk 7 (SFX) | ProSoundEffects | 1 |
| `spider.screech` | 9125478014 | Creature Vocal Spider Screech Low To Midrang (SFX) | ProSoundEffects | 2 |
| `reptile.hiss` | 9120049675 | Tiger Snake- Like Hisses 3 (SFX) | ProSoundEffects | 2 |
| `reptile.hiss` | 9114808824 | Hissing Alligator 1 (SFX) | ProSoundEffects | 4 |
| `reptile.attack` | 9119300025 | Snake Attack Vocal 7 (SFX) | ProSoundEffects | 2 |
| `reptile.attack` | 9119299847 | Snake Attack Vocal 4 (SFX) | ProSoundEffects | 2 |
| `reptile.hurt` | 9114854828 | Hydra Wet Throaty Hissing 1 (SFX) | ProSoundEffects | 2 |
| `reptile.die` | 9119302136 | Snake Growl 2 (SFX) | ProSoundEffects | 3 |
| `undead.whisper` | 9126213984 | Whisper Bursts Unintelligible Eerie Evil Gho (SFX) | ProSoundEffects | 2 |
| `undead.whisper` | 9114228524 | Eerie Whispering Eerie Reverberant Demon 2 (SFX) | ProSoundEffects | 2 |
| `undead.attack` | 9116430994 | Magic Vocal Hiss Sharp Swooshing Pass By 3 (SFX) | ProSoundEffects | 2 |
| `undead.wail` | 9114463908 | Flangy Synth Scream Otherworldly Wail Cry 3 (SFX) | ProSoundEffects | 2 |
| `demon.growl` | 9114315023 | Energy Burst Growl 1 (SFX) | ProSoundEffects | 2 |
| `demon.growl` | 9114315051 | Energy Burst Growl 2 (SFX) | ProSoundEffects | 2 |
| `demon.growl` | 9114315137 | Energy Burst Growl 3 (SFX) | ProSoundEffects | 2 |
| `demon.blast` | 9114046660 | Demon Vehicle Whooshy Metallic Blast 3 (SFX) | ProSoundEffects | 2 |
| `demon.voice` | 9118567832 | Robot Voice Nasty Growly 9 (SFX) | ProSoundEffects | 1 |
| `demon.die` | 9114039650 | Demon Screams Reversed Hollow Voice Suck 7 (SFX) | ProSoundEffects | 4 |
| `golem.roar` | 9119820079 | Synth Roar Growly Ascend Short Bursts 3 (SFX) | ProSoundEffects | 2 |
| `golem.grind` | 9114561298 | Gear Grind 2 (SFX) | ProSoundEffects | 2 |
| `golem.smash` | 9118617342 | Rock Impact Large Hit Scrape 1 (SFX) | ProSoundEffects | 1 |
| `golem.smash` | 9125869797 | Rock Drops Smashes Impacts Hits Some Rocking (SFX) | ProSoundEffects | 2 |
| `golem.crack` | 9125869495 | Rock Cracks Rock Hitting Rock Impact Debris  (SFX) | ProSoundEffects | 2 |
| `golem.crumble` | 9114221264 | Earthquake Debris 2 (SFX) | ProSoundEffects | 4 |
| `elemental.presence` | 9114343925 | Energy Presence 3 (SFX) | ProSoundEffects | 6 |
| `slime.squelch` | 9119990452 | Tentacle Slime 1 (SFX) | ProSoundEffects | 1 |
| `slime.squelch` | 9119990528 | Tentacle Slime 2 (SFX) | ProSoundEffects | 2 |
| `slime.squelch` | 9119990151 | Tentacle Slime 3 (SFX) | ProSoundEffects | 1 |
| `slime.splat` | 12222152 | splat.wav | Roblox | 0 |
| `slime.goo` | 9114631769 | Goo 1 (SFX) | ProSoundEffects | 3 |
| `flier.screech` | 9125474505 | Creature Screech Pterodactyl Vocals Screams  (SFX) | ProSoundEffects | 1 |
| `flier.flap` | 9113981169 | Creature Mix Pterodactyl Attack Wing Flaps 7 (SFX) | ProSoundEffects | 1 |
| `flier.flap` | 9125386815 | Bat Noises Bursts Of Wings Flapping Fast Awa (SFX) | ProSoundEffects | 3 |
| `flier.flap` | 9113992528 | Creature Wings 1 (SFX) | ProSoundEffects | 1 |
| `flier.hurt` | 9113988587 | Creature Vocal Pterodactyl Pained Screams 1 (SFX) | ProSoundEffects | 0 |
| `flier.hurt` | 9113988582 | Creature Vocal Pterodactyl Pained Screams 2 (SFX) | ProSoundEffects | 1 |
| `dragon.roar` | 9120031442 | Thunder With Lion Roar Searing Blast Growl 3 (SFX) | Roblox | 4 |
| `dragon.roar` | 9126100173 | Thunder With Lion Roar Growl Low Rumble Roar (SFX) | ProSoundEffects | 2 |
| `dragon.growl` | 9116300504 | Lion Roar Growl Exhale Low Rumble Breath 1 (SFX) | ProSoundEffects | 6 |
| `dragon.growl` | 9116292371 | Lion Roar Beast Snarl Inhale Exhale Breath 1 (SFX) | ProSoundEffects | 5 |
| `dragon.wail` | 9114166971 | Dragon Wailing 1 (SFX) | ProSoundEffects | 3 |
| `dragon.wail` | 9114166996 | Dragon Wailing 2 (SFX) | ProSoundEffects | 4 |
| `dragon.step` | 9114165326 | Dragon Footsteps 1 (SFX) | ProSoundEffects | 2 |
| `plant.rustle` | 9114576220 | Giant Leaves 1 (SFX) | ProSoundEffects | 2 |
| `plant.creak` | 9120839174 | Wood Door Creak Squeak 3 (SFX) | ProSoundEffects | 1 |
| `plant.snap` | 9113581977 | Branch Snap Wood Stick Crack Various Sizes 1 (SFX) | ProSoundEffects | 1 |
| `plant.snap` | 9113581599 | Branch Movement Crackling Impact 1 (SFX) | ProSoundEffects | 2 |
| `plant.splinter` | 9126239755 | Wood Crack Thick Splintering Bursts Creaking (SFX) | ProSoundEffects | 6 |
| `aquatic.whale` | 9120653665 | Whale Pass By Fat 1 (SFX) | ProSoundEffects | 2 |
| `aquatic.whale` | 9120653862 | Whale Pass By Fat 5 (SFX) | ProSoundEffects | 2 |
| `aquatic.hiss` | 9114854877 | Hydra Wet Throaty Hissing 3 (SFX) | ProSoundEffects | 3 |
| `aquatic.water` | 9114124038 | Dolphins Water Movement 6 (SFX) | ProSoundEffects | 1 |
| `monster.vocal` | 9116966503 | Monster Vocals 1 (SFX) | ProSoundEffects | 3 |
| `monster.vocal` | 9116966808 | Monster Vocals 5 (SFX) | ProSoundEffects | 2 |
| `monster.vocal` | 9116965705 | Monster Vocals 10 (SFX) | ProSoundEffects | 2 |
| `monster.growl` | 9113971433 | Creature Growls Lion 2 (SFX) | ProSoundEffects | 2 |
| `monster.growl` | 9113973128 | Creature Growls Lion 8 (SFX) | ProSoundEffects | 2 |
| `monster.die` | 9116967076 | Monster Vocals 7 (SFX) | ProSoundEffects | 5 |
| `gate.hum` | 9116390056 | Magic Glow Constant Deep Ticking Bassy Hum 1 (SFX) | ProSoundEffects | 14 |
| `gate.hum` | 9125485274 | Deep Synth Drone Modulating Sub Rumble Const (SFX) | ProSoundEffects | 14 |
| `gate.open` | 9126102694 | Time Warp Searing Build Up Large Suck Rumble (SFX) | ProSoundEffects | 3 |
| `gate.swoosh` | 9120698917 | Whoosh By Reverse Thick Airy Swoosh In 1 (SFX) | ProSoundEffects | 6 |
| `gate.whomp` | 9126087850 | Synth Whomp Boomy Pulsing Various Versions 1 (SFX) | ProSoundEffects | 1 |
| `gate.whomp` | 9119855787 | Synth Whomp Boomy Pulsing Various Versions 4 (SFX) | ProSoundEffects | 4 |
| `gate.quake` | 9114224721 | Earthquake Explosion 1 (SFX) | ProSoundEffects | 7 |
| `gate.quake` | 9114219864 | Earthquake Cracking 3 (SFX) | ProSoundEffects | 5 |
| `gate.suck` | 9118808396 | Sci Fi Reverse Suck Close 3 (SFX) | ProSoundEffects | 1 |
| `gate.suck` | 9114364773 | Extended Reverse Suck 8 (SFX) | ProSoundEffects | 7 |
| `gate.down` | 9117869522 | Power Down 3 (SFX) | ProSoundEffects | 3 |
| `gate.red` | 9119806932 | Synth Drone Deep Pulsing Sub Rumble Fast 1 (SFX) | ProSoundEffects | 14 |
| `gate.red` | 9113731775 | Cave Presence Constant Eerie Musical Hum 1 (SFX) | ProSoundEffects | 9 |
| `gate.alarm` | 9118805486 | Sci Fi Alarm Buzzing Rumble Reverberant 1 (SFX) | ProSoundEffects | 6 |
| `city.siren` | 9119164345 | Siren Variety 5 (SFX) | ProSoundEffects | 4 |
| `city.siren` | 9119164525 | Siren Variety 8 (SFX) | ProSoundEffects | 4 |
| `city.siren` | 9119165162 | Siren Variety 16 (SFX) | ProSoundEffects | 6 |
| `city.blat` | 9119162409 | Siren Blat 2 (SFX) | ProSoundEffects | 2 |
| `city.panic` | 9125905538 | Scream Pass Bys Individuals Running Yelling  (SFX) | ProSoundEffects | 3 |
| `city.panic` | 9125905515 | Scream Pass Bys Individuals Running Yelling  (SFX) | ProSoundEffects | 3 |
| `city.panic` | 9125906052 | Scream Pass Bys Individuals Running Yelling  (SFX) | ProSoundEffects | 3 |
| `city.crowd` | 9114360486 | Excited Foreign Crowd 3 (SFX) | ProSoundEffects | 2 |
| `city.radio` | 9120456889 | Walkie Talkie 12 (SFX) | ProSoundEffects | 1 |
| `city.radio` | 9120458059 | Walkie Talkie 5 (SFX) | ProSoundEffects | 1 |
| `city.radio` | 9120456673 | Walkie Talkie 7 (SFX) | ProSoundEffects | 1 |
| `city.radio` | 9118027586 | Radio Static 9 (SFX) | ProSoundEffects | 1 |
| `city.beep` | 9118777437 | Scanner Beeps 10 (SFX) | ProSoundEffects | 1 |
| `city.beep` | 9117060349 | Nasa Transmission Beep 2 (SFX) | ProSoundEffects | 1 |
| `city.beep` | 12221990 | electronicpingshort.wav | Roblox | 0 |
| `city.brake` | 9126104015 | Tire Chirp Engine Car In Short Punchy Skids  (SFX) | ProSoundEffects | 3 |
| `city.brake` | 9126103903 | Tire Chirp Engine Car In Short Punchy Skids  (SFX) | ProSoundEffects | 3 |
| `city.door` | 9112968542 | 1973 Dodge Tradesman Van 6 (SFX) | ProSoundEffects | 2 |
| `city.jingle` | 9113849492 | Coins Or Keys Jingle 6 (SFX) | ProSoundEffects | 2 |
| `cine.boom` | 9125484367 | Deep Hits Big Reverberant Booms Rumbling Tai (SFX) | ProSoundEffects | 5 |
| `cine.boom` | 9125404320 | Boom Impact Deep Distant Thumping Hits Boomi (SFX) | ProSoundEffects | 3 |
| `cine.whomp` | 9119882039 | Synth Whomps 38 (SFX) | ProSoundEffects | 1 |
| `cine.whomp` | 9119880580 | Synth Whomps 17 (SFX) | ProSoundEffects | 1 |
| `cine.shimmer` | 9116420445 | Magic Tone Tonal Shimmer Shaking Rattle 1 (SFX) | ProSoundEffects | 5 |
| `cine.gong` | 9114630316 | Gong Hit Resonant Trail 1 (SFX) | ProSoundEffects | 10 |
| `cine.tunnel` | 15675021174 | Roblox_UI_Loop_Air_Whooshes | Roblox | 11 |
| `cine.whiteout` | 9114364773 | Extended Reverse Suck 8 (SFX) | ProSoundEffects | 7 |
| `cine.zoom` | 9113168250 | Arrow Pass Bys Zooming Past 10 (SFX) | ProSoundEffects | 3 |
| `cine.meteor` | 12222095 | Rocket whoosh 01.wav | Roblox | 6 |
| `cine.meteor` | 9114428748 | Fireball Burning Whoosh By 2 (SFX) | ProSoundEffects | 5 |
| `cine.impact` | `rbxasset://sounds/impact_explosion_03.mp3` | impact_explosion_03.mp3 | built into the client | |
| `cine.roar` | 9116302511 | Lion Roar Short Blast Attack Angry Sharp 4 (SFX) | ProSoundEffects | 2 |
| `wind.night` | 9114228774 | Eerie Wind Constant 1 (SFX) | ProSoundEffects | 36 |
| `car.approach` | 9125349932 | 2001 Volkswagen Beetle Second Gear Approach  (SFX) | ProSoundEffects | 18 |
| `steps.march` | `rbxasset://sounds/action_footsteps_plastic.mp3` | action_footsteps_plastic.mp3 | built into the client | |
| `step.hard` | 9114523161 | Foot Stomp 1 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523351 | Foot Stomp 2 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523345 | Foot Stomp 3 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523358 | Foot Stomp 4 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523636 | Foot Stomp 5 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523612 | Foot Stomp 6 (SFX) | ProSoundEffects | 1 |
| `step.hard` | 9114523629 | Foot Stomp 7 (SFX) | ProSoundEffects | 1 |
| `step.metal` | 9118244756 | Robot Footsteps Metal 1 (SFX) | ProSoundEffects | 1 |
| `step.metal` | 9118243695 | Robot Footsteps Light Bipedal Walking 1 (SFX) | ProSoundEffects | 0 |
| `step.metal` | 9118243810 | Robot Footsteps Light Bipedal Walking 2 (SFX) | ProSoundEffects | 1 |
| `step.metal` | 9118243828 | Robot Footsteps Light Bipedal Walking 3 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118685374 | Rocks Dirt Impacts In Ground 11 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118685591 | Rocks Dirt Impacts In Ground 12 (SFX) | ProSoundEffects | 1 |
| `step.dirt` | 9118686009 | Rocks Dirt Impacts In Ground 19 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118686212 | Rocks Dirt Impacts In Ground 22 (SFX) | ProSoundEffects | 1 |
| `step.dirt` | 9118686201 | Rocks Dirt Impacts In Ground 23 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118686645 | Rocks Dirt Impacts In Ground 27 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118686853 | Rocks Dirt Impacts In Ground 30 (SFX) | ProSoundEffects | 0 |
| `step.dirt` | 9118687442 | Rocks Dirt Impacts In Ground 41 (SFX) | ProSoundEffects | 0 |
| `step.grass` | 9114517269 | Foliage Movement 3 (SFX) | ProSoundEffects | 1 |
| `step.grass` | 9114518386 | Foliage Movement 4 (SFX) | ProSoundEffects | 2 |
| `step.grass` | 9114518233 | Foliage Movement 1 (SFX) | ProSoundEffects | 1 |
| `step.grass` | 9114517148 | Foliage Drop 5 (SFX) | ProSoundEffects | 1 |
| `step.sand` | 9118768193 | Sand Impacts 5 (SFX) | ProSoundEffects | 1 |
| `step.sand` | 9118771226 | Sand Slide 7 (SFX) | ProSoundEffects | 1 |
| `step.snow` | 9119310368 | Snowball Hits Lands Semi- Deep Snow 3 (SFX) | ProSoundEffects | 1 |
| `step.snow` | 9119310649 | Snowball Hits Lands Semi- Deep Snow 6 (SFX) | ProSoundEffects | 1 |
| `step.snow` | 9119310905 | Snowball Hits Lands Semi- Deep Snow 8 (SFX) | ProSoundEffects | 1 |
| `step.water` | 9117942768 | Puddle Impact Small Footsteps 1 (SFX) | ProSoundEffects | 2 |
| `step.water` | 9117943826 | Puddle Impact Small Footsteps 10 (SFX) | ProSoundEffects | 2 |
| `step.water` | 9117943981 | Puddle Impact Small Footsteps 11 (SFX) | ProSoundEffects | 2 |
| `step.water` | 9117943990 | Puddle Impact Small Footsteps 12 (SFX) | ProSoundEffects | 2 |
| `step.water` | 9117944147 | Puddle Impact Small Footsteps 13 (SFX) | ProSoundEffects | 2 |
| `step.wood` | 9120880067 | Wood Grab Muted Thuds 15 (SFX) | ProSoundEffects | 1 |
| `step.wood` | 9120880314 | Wood Grab Muted Thuds 17 (SFX) | ProSoundEffects | 1 |
| `step.wood` | 9113314878 | Baseball Shoe Stomp Base Bag 5 (SFX) | ProSoundEffects | 2 |
| `step.giant` | 9125404769 | Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX) | ProSoundEffects | 5 |
| `step.giant` | 9125404774 | Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX) | ProSoundEffects | 4 |
| `step.giant` | 9125404796 | Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX) | ProSoundEffects | 9 |
| `metal.clang` | 9114752064 | Hammer Hits Metal 1 (SFX) | ProSoundEffects | 3 |
| `metal.clang` | 9114752236 | Hammer Hits Metal 3 (SFX) | ProSoundEffects | 3 |
| `metal.clang` | 9116518509 | Metal Bangs 1 (SFX) | ProSoundEffects | 2 |
| `metal.clang` | 9116518524 | Metal Bangs 2 (SFX) | ProSoundEffects | 2 |
| `metal.clang` | 9116519882 | Metal Bangs 10 (SFX) | ProSoundEffects | 2 |
| `wood.smack` | 9125938423 | Shovel Handle Dull Wooden Smacking Impacts 1 (SFX) | ProSoundEffects | 1 |
| `wood.smack` | 9125938473 | Shovel Handle Dull Wooden Smacking Impacts 1 (SFX) | ProSoundEffects | 2 |
| `wood.smack` | 9125938484 | Shovel Handle Dull Wooden Smacking Impacts 1 (SFX) | ProSoundEffects | 2 |
| `bell.ring` | 9113421646 | Bell Rings 1 (SFX) | ProSoundEffects | 3 |
| `bell.ring` | 9113421863 | Bell Rings 6 (SFX) | ProSoundEffects | 3 |
| `bell.ring` | 9113421870 | Bell Rings 7 (SFX) | ProSoundEffects | 3 |
| `bell.ring` | 9113583605 | Brass Bell Various Rings Long Decays 4 (SFX) | ProSoundEffects | 4 |
| `chain.clink` | 9113763820 | Chain Rattles 3 (SFX) | ProSoundEffects | 3 |
| `shield.bang` | 9119074309 | Shield Impacts 2 (SFX) | ProSoundEffects | 2 |
| `shield.bang` | 9113157070 | Armor Metal 14 (SFX) | ProSoundEffects | 2 |
| `air.flick` | 9113068331 | Air Fingers Short Swooshing Bursts Sucking 1 (SFX) | ProSoundEffects | 2 |
| `air.flick` | 9113069868 | Air Fingers Short Swooshing Bursts Sucking 1 (SFX) | ProSoundEffects | 2 |
| `boss.roar` | 9113987603 | Creature Vocal Giant Crab Monster Roars 1 (SFX) | ProSoundEffects | 6 |
| `boss.roar` | 9113987614 | Creature Vocal Giant Crab Monster Roars 2 (SFX) | ProSoundEffects | 27 |
| `boss.roar` | 9113980319 | Creature Mix Giant Crab Monster Roar Growl 1 (SFX) | ProSoundEffects | 4 |
| `boss.roar` | 9113980512 | Creature Mix Giant Crab Monster Roar Growl 2 (SFX) | ProSoundEffects | 6 |
| `boss.roar` | 9113980680 | Creature Mix Giant Crab Monster Roar Growl 5 (SFX) | ProSoundEffects | 18 |
| `boss.roar.storm` | 9120025180 | Thunder With Lion Roar Searing Blast 14 (SFX) | ProSoundEffects | 4 |
| `boss.roar.storm` | 9120025244 | Thunder With Lion Roar Searing Blast 16 (SFX) | ProSoundEffects | 3 |
| `boss.growl` | 9114628113 | Goliath Vocal Deep Growling Voice 15 (SFX) | ProSoundEffects | 3 |
| `boss.growl` | 9114628321 | Goliath Vocal Deep Growling Voice 17 (SFX) | ProSoundEffects | 2 |
| `boss.growl` | 9114628598 | Goliath Vocal Deep Growling Voice 20 (SFX) | ProSoundEffects | 2 |
| `boss.quake` | 9114219688 | Earthquake Cracking 2 (SFX) | ProSoundEffects | 7 |
| `boss.quake` | 9114219864 | Earthquake Cracking 3 (SFX) | ProSoundEffects | 5 |
| `boss.quake` | 9114224354 | Earthquake Explosion 1 (SFX) | ProSoundEffects | 8 |
| `boss.quake` | 9114224800 | Earthquake Explosion 2 (SFX) | ProSoundEffects | 9 |
| `boss.quake` | 9114224432 | Earthquake Explosion 3 (SFX) | ProSoundEffects | 7 |
| `boss.debris` | 9114220841 | Earthquake Debris 1 (SFX) | ProSoundEffects | 4 |
| `boss.debris` | 9114220912 | Earthquake Debris 2 (SFX) | ProSoundEffects | 4 |
| `boss.debris` | 9114220669 | Earthquake Debris 3 (SFX) | ProSoundEffects | 4 |
| `boss.debris` | 9114221035 | Earthquake Debris 4 (SFX) | ProSoundEffects | 4 |
| `boss.debris` | 9118586292 | Rock Debris 1 (SFX) | ProSoundEffects | 11 |
| `boss.boom` | 9113551995 | Boom Thump Rumble Deep Resonant Impact 1 (SFX) | ProSoundEffects | 5 |
| `boss.boom` | 9113552058 | Boom Thump Rumble Deep Resonant Impact 2 (SFX) | ProSoundEffects | 4 |
| `boss.avalanche` | 9113220695 | Avalanche Rolling 1 (SFX) | ProSoundEffects | 8 |
| `boss.crash` | 9120479801 | Wall Crash 1 (SFX) | ProSoundEffects | 5 |
| `boss.metal` | 9125668892 | Metal Impact Deep Reverberant Thinking Boomi (SFX) | ProSoundEffects | 24 |
| `amb.city.day` | 9112757977 | City Ambience 1 (SFX) | ProSoundEffects | 39 |
| `amb.city.day` | 9112758265 | City Ambience 2 (SFX) | ProSoundEffects | 27 |
| `amb.city.night` | 9112759347 | City Night Ambience 1 (SFX) | ProSoundEffects | 39 |
| `amb.city.night` | 9112759541 | City Night Ambience 1 (SFX) | ProSoundEffects | 36 |
| `amb.city.night` | 9112759342 | City Night Ambience 2 (SFX) | ProSoundEffects | 45 |
| `amb.city.night` | 9112759484 | City Night Ambience 3 (SFX) | ProSoundEffects | 34 |
| `amb.city.night` | 9112759548 | City Night Ambience 4 (SFX) | ProSoundEffects | 57 |
| `amb.traffic.far` | 9112771074 | Distant City Traffic 1 (SFX) | ProSoundEffects | 46 |
| `amb.traffic.far` | 9112771314 | Distant City Traffic 2 (SFX) | ProSoundEffects | 46 |
| `amb.traffic.far` | 9112770809 | Distant City Traffic 3 (SFX) | ProSoundEffects | 46 |
| `amb.traffic.far` | 9112770562 | Distant City Traffic 4 (SFX) | ProSoundEffects | 46 |
| `amb.traffic.near` | 9112755257 | Chicago Traffic 1 (SFX) | ProSoundEffects | 26 |
| `amb.traffic.near` | 9112755484 | Chicago Traffic 2 (SFX) | ProSoundEffects | 27 |
| `amb.traffic.near` | 9112755537 | Chicago Traffic 3 (SFX) | ProSoundEffects | 27 |
| `amb.traffic.near` | 9112784192 | Freeway Traffic 1 (SFX) | ProSoundEffects | 54 |
| `amb.crowd` | 9112766532 | Crowd Outdoor 1 (SFX) | ProSoundEffects | 36 |
| `amb.crowd` | 9112766533 | Crowd Outdoor 2 (SFX) | ProSoundEffects | 36 |
| `amb.crowd` | 9112766543 | Crowd Outdoor 3 (SFX) | ProSoundEffects | 66 |
| `amb.crowd` | 9112766370 | Crowd Mumble 1 (SFX) | ProSoundEffects | 36 |
| `amb.crowd` | 9112766358 | Crowd Mumble 2 (SFX) | ProSoundEffects | 36 |
| `amb.crowd.busy` | 9112765591 | Crowd Active 1 (SFX) | ProSoundEffects | 36 |
| `amb.crowd.busy` | 9112765812 | Crowd Active 2 (SFX) | ProSoundEffects | 36 |
| `amb.crowd.busy` | 9112767169 | Crowd Walla 1 (SFX) | ProSoundEffects | 36 |
| `amb.crowd.busy` | 9112767175 | Crowd Walla 2 (SFX) | ProSoundEffects | 42 |
| `amb.harbor.day` | 9112791870 | Harbor Day Presence 1 (SFX) | ProSoundEffects | 34 |
| `amb.harbor.day` | 9112791882 | Harbor Day Presence 2 (SFX) | ProSoundEffects | 36 |
| `amb.harbor.day` | 9112792108 | Harbor Day Presence 3 (SFX) | ProSoundEffects | 36 |
| `amb.harbor.day` | 9112792112 | Harbor Day Presence 4 (SFX) | ProSoundEffects | 56 |
| `amb.harbor.night` | 9112792650 | Harbor Night Presence 1 (SFX) | ProSoundEffects | 36 |
| `amb.harbor.night` | 9112792684 | Harbor Night Presence 2 (SFX) | ProSoundEffects | 36 |
| `amb.harbor.night` | 9112792952 | Harbor Night Presence 3 (SFX) | ProSoundEffects | 36 |
| `amb.water.lap` | 9112791689 | Harbor Constant Water Lap 1 (SFX) | ProSoundEffects | 56 |
| `amb.water.lap` | 9112791885 | Harbor Constant Water Lap 2 (SFX) | ProSoundEffects | 58 |
| `amb.birds` | 9112779471 | Field Birds Tweeting 1 (SFX) | ProSoundEffects | 36 |
| `amb.birds` | 9112779493 | Field Birds Tweeting 2 (SFX) | ProSoundEffects | 66 |
| `amb.birds` | 9112750044 | Birds Quiet And Tranquil 1 (SFX) | ProSoundEffects | 36 |
| `amb.birds` | 9112749296 | Birds Quiet And Tranquil 2 (SFX) | ProSoundEffects | 36 |
| `amb.birds.morning` | 9112831284 | Morning Birds 1 (SFX) | ProSoundEffects | 36 |
| `amb.birds.morning` | 9112831327 | Morning Birds 2 (SFX) | ProSoundEffects | 36 |
| `amb.crickets` | 9112764546 | Crickets Night 1 (SFX) | ProSoundEffects | 36 |
| `amb.crickets` | 9112764558 | Crickets Night 2 (SFX) | ProSoundEffects | 36 |
| `amb.crickets` | 9112764573 | Crickets Night 3 (SFX) | ProSoundEffects | 64 |
| `amb.wind` | 9114057104 | Desert Wind Whistley Light Gusts 1 (SFX) | ProSoundEffects | 37 |
| `amb.wind` | 9114057128 | Desert Wind Whistley Light Gusts 2 (SFX) | ProSoundEffects | 92 |
| `amb.wind.cold` | 9114228774 | Eerie Wind Constant 1 (SFX) | ProSoundEffects | 36 |
| `amb.wind.cold` | 9114228832 | Eerie Wind Constant 2 (SFX) | ProSoundEffects | 36 |
| `amb.wind.cold` | 9114228928 | Eerie Wind Constant 3 (SFX) | ProSoundEffects | 36 |
| `amb.rain` | 9112794265 | Heavy Rain 1 (SFX) | ProSoundEffects | 56 |
| `amb.rain` | 9112793875 | Heavy Rain 3 (SFX) | ProSoundEffects | 67 |
| `amb.rain.after` | 9112739128 | After Rain 1 (SFX) | ProSoundEffects | 46 |
| `amb.rain.after` | 9112739153 | After Rain 2 (SFX) | ProSoundEffects | 52 |
| `amb.forest` | 9112781510 | Forest Ambience 1 (SFX) | ProSoundEffects | 36 |
| `amb.forest` | 9112781689 | Forest Ambience 2 (SFX) | ProSoundEffects | 57 |
| `amb.cave` | 9112795295 | Hollow Rumble 1 (SFX) | ProSoundEffects | 66 |
| `amb.cave` | 9112795399 | Hollow Rumble 2 (SFX) | ProSoundEffects | 66 |
| `amb.cave` | 9112795400 | Hollow Rumble 3 (SFX) | ProSoundEffects | 72 |
| `amb.drips` | 9120505101 | Water Cave Trickle Thin Into Small Puddles 4 (SFX) | ProSoundEffects | 19 |
| `amb.drips` | 9126190860 | Water Drips Into Filled Bowl Cave Water Drop (SFX) | ProSoundEffects | 14 |
| `amb.drips` | 9112902892 | Water Drip Single Drops Into Tin Bucket 6 (SFX) | ProSoundEffects | 26 |
| `amb.drips` | 9112903101 | Water Drip Single Drops Into Tin Bucket 7 (SFX) | ProSoundEffects | 21 |
| `amb.eerie` | 9112775175 | Eerie Ambience 1 (SFX) | ProSoundEffects | 56 |
| `amb.eerie` | 9112775414 | Eerie Ambience 2 (SFX) | ProSoundEffects | 64 |
| `amb.eerie` | 9112775375 | Eerie Presence 1 (SFX) | ProSoundEffects | 56 |
| `amb.eerie` | 9112775416 | Eerie Presence 2 (SFX) | ProSoundEffects | 56 |
| `amb.choir` | 9125439864 | Choral Drone Eerie Tones Hollow Reverberant  (SFX) | ProSoundEffects | 31 |
| `amb.choir` | 9125439885 | Choral Drone Eerie Tones Hollow Reverberant  (SFX) | ProSoundEffects | 35 |
| `amb.hum` | 9125515852 | Eastern Wind Constant Resonant Humming Ambie (SFX) | ProSoundEffects | 36 |
| `amb.hum` | 9125515916 | Eastern Wind Constant Resonant Humming Ambie (SFX) | ProSoundEffects | 46 |
| `amb.desert` | 9112767683 | Desert Night 1 (SFX) | ProSoundEffects | 36 |
| `amb.desert` | 9112768040 | Desert Night 2 (SFX) | ProSoundEffects | 38 |
| `amb.jungle` | 9112799237 | Jungle Ambience 1 (SFX) | ProSoundEffects | 36 |
| `amb.jungle` | 9112799236 | Jungle Ambience 2 (SFX) | ProSoundEffects | 36 |
| `amb.jungle` | 9112799450 | Jungle Ambience 3 (SFX) | ProSoundEffects | 38 |
| `amb.jungle` | 9112825808 | Malaysian Forest 1 (SFX) | ProSoundEffects | 36 |
| `amb.swamp` | 9112881910 | Swamp Insect Swells 2 (SFX) | ProSoundEffects | 76 |
| `amb.swamp` | 9112881665 | Swamp Cu Insect Swells 1 (SFX) | ProSoundEffects | 36 |
| `amb.swamp` | 9112881664 | Swamp Cu Insect Swells 2 (SFX) | ProSoundEffects | 36 |
| `amb.swamp` | 9112881678 | Swamp Cu Insect Swells 3 (SFX) | ProSoundEffects | 68 |
| `amb.swamp` | 9112786112 | Frogs And Insects 1 (SFX) | ProSoundEffects | 36 |
| `amb.swamp` | 9112786110 | Frogs And Insects 2 (SFX) | ProSoundEffects | 58 |
| `amb.underwater` | 9112889917 | Underwater Ambience 1 (SFX) | ProSoundEffects | 59 |
| `amb.underwater` | 9112889907 | Underwater Ambience 2 (SFX) | ProSoundEffects | 28 |
| `amb.fire` | 9112780193 | Fireplace Constant Burning Flame 1 (SFX) | ProSoundEffects | 36 |
| `amb.fire` | 9112780438 | Fireplace Constant Burning Flame 2 (SFX) | ProSoundEffects | 36 |
| `amb.lava` | 9113602975 | Bubble Glugs Large Well Pool Jacuzzi 4 (SFX) | ProSoundEffects | 31 |
| `amb.ice` | 9112796414 | Ice Cracking And Splintering 1 (SFX) | ProSoundEffects | 46 |
| `amb.ice` | 9112796549 | Ice Cracking And Splintering 2 (SFX) | ProSoundEffects | 58 |
| `amb.machine` | 9119413063 | Spaceship Interior Rocket Engine Constant 1 (SFX) | ProSoundEffects | 36 |
| `amb.machine` | 9119413354 | Spaceship Interior Rocket Engine Constant 1 (SFX) | ProSoundEffects | 36 |
| `amb.machine` | 9125446564 | Command Room Tone Deep Air Conditioning Hum  (SFX) | ProSoundEffects | 35 |
| `amb.thunder` | 9120018411 | Thunder Distant Rumble 1 (SFX) | ProSoundEffects | 81 |
| `amb.thunder` | 9120018421 | Thunder Distant Rumble 2 (SFX) | ProSoundEffects | 96 |
| `amb.space` | 9119392620 | Space Presence 2 (SFX) | ProSoundEffects | 47 |
| `amb.evil` | 9114353535 | Evil Drone Eerie 1 (SFX) | ProSoundEffects | 27 |
| `amb.evil` | 9114353539 | Evil Drone Eerie 2 (SFX) | ProSoundEffects | 34 |
| `amb.arena` | 9112779886 | Fight Crowd Walla 1 (SFX) | ProSoundEffects | 56 |
| `amb.arena` | 9112780027 | Fight Crowd Walla 2 (SFX) | ProSoundEffects | 56 |
| `amb.arena` | 9112780037 | Fight Crowd Walla 3 (SFX) | ProSoundEffects | 66 |
| `amb.gears` | 9114766331 | Hand Drill Turning Slowly Gear Movement 1 (SFX) | ProSoundEffects | 4 |
| `amb.gears` | 9114766339 | Hand Drill Turning Slowly Gear Movement 2 (SFX) | ProSoundEffects | 9 |
| `amb.gears` | 9114766459 | Hand Drill Turning Slowly Gear Movement 3 (SFX) | ProSoundEffects | 5 |
| `ab.charge` | 9117884922 | Power Up Sweeteners 11 (SFX) | ProSoundEffects | 1 |
| `ab.charge` | 9117885418 | Power Up Sweeteners 15 (SFX) | ProSoundEffects | 2 |
| `ab.charge` | 9117887494 | Power Up Sweeteners 6 (SFX) | ProSoundEffects | 2 |
| `ab.charge` | 9119816546 | Synth Power Up Multi Tone Wind Ups Rise 2 (SFX) | ProSoundEffects | 3 |
| `ab.charge` | 9119816710 | Synth Power Up Multi Tone Wind Ups Rise 2 (SFX) | ProSoundEffects | 3 |
| `ab.charge` | 9117297596 | Phasey Synth Power Up High Pitched Rise 3 (SFX) | ProSoundEffects | 4 |
| `ab.charge.big` | 9125973034 | Spaceship Blast High Pitch Energy Charge Up  (SFX) | ProSoundEffects | 2 |
| `ab.charge.big` | 9125973263 | Spaceship Blast High Pitch Energy Charge Up  (SFX) | ProSoundEffects | 2 |
| `ab.charge.big` | 9126102843 | Time Warp Searing Build Up Large Suck Rumble (SFX) | ProSoundEffects | 3 |
| `ab.charge.big` | 9120285727 | Tubular Whoosh Suck Explosive Rise Roar 1 (SFX) | ProSoundEffects | 3 |
| `ab.charge.big` | 9120286441 | Tubular Whoosh Suck Explosive Rise Roar 3 (SFX) | ProSoundEffects | 4 |
| `ab.fire.windup` | 9114463410 | Flame Licks 10 (SFX) | ProSoundEffects | 2 |
| `ab.fire.windup` | 9114463010 | Flame Licks 5 (SFX) | ProSoundEffects | 2 |
| `ab.fire.windup` | 9114463219 | Flame Licks 8 (SFX) | ProSoundEffects | 2 |
| `ab.fire.windup` | 9118591176 | Rocket Amateur Model Ignite Quick Burn 1 (SFX) | ProSoundEffects | 2 |
| `ab.frost.windup` | 9125611419 | Ice Freeze Large Piece Crackles Liquid Nitro (SFX) | ProSoundEffects | 2 |
| `ab.frost.windup` | 9114858775 | Ice Cracks 3 (SFX) | ProSoundEffects | 8 |
| `ab.frost.windup` | 9116420641 | Magic Tone Tonal Shimmer Shaking Rattle 2 (SFX) | ProSoundEffects | 5 |
| `ab.volt.windup` | 9125980435 | Spaceship Pre Blast Electric Charge Up Buzzy (SFX) | ProSoundEffects | 1 |
| `ab.volt.windup` | 9125980459 | Spaceship Pre Blast Electric Charge Up Buzzy (SFX) | ProSoundEffects | 2 |
| `ab.volt.windup` | 9126001417 | Static Squeaky Bursts Sharp Electric Charge  (SFX) | ProSoundEffects | 4 |
| `ab.volt.windup` | 9119992532 | Tesla Coil 3 (SFX) | ProSoundEffects | 1 |
| `ab.wind.windup` | 9120767614 | Wind Suck Backwards Swooshing Build Up 1 (SFX) | ProSoundEffects | 3 |
| `ab.wind.windup` | 9120768064 | Wind Suck Backwards Swooshing Build Up 2 (SFX) | ProSoundEffects | 2 |
| `ab.wind.windup` | 9120768247 | Wind Suck Backwards Swooshing Build Up 4 (SFX) | ProSoundEffects | 2 |
| `ab.wind.windup` | 9120183891 | Tone Rise Windy Suck Ripping Funnel Of Air 4 (SFX) | ProSoundEffects | 5 |
| `ab.earth.windup` | 9118748998 | Rumble Deep Whomping Swells Light Crackle 2 (SFX) | ProSoundEffects | 2 |
| `ab.earth.windup` | 9118749296 | Rumble Deep Whomping Swells Light Crackle 6 (SFX) | ProSoundEffects | 2 |
| `ab.earth.windup` | 9118664646 | Rock Scrape Deep Grinding Impacts 2 (SFX) | ProSoundEffects | 2 |
| `ab.earth.windup` | 9118664620 | Rock Scrape Deep Grinding Impacts 3 (SFX) | ProSoundEffects | 2 |
| `ab.water.windup` | 9125890619 | Rushing Bubbles Churning Water Swell In Out  (SFX) | ProSoundEffects | 5 |
| `ab.water.windup` | 9125890982 | Rushing Bubbles Churning Water Swell In Out  (SFX) | ProSoundEffects | 5 |
| `ab.water.windup` | 9113604994 | Bubble Swells Underwater Pass Bys Pulsing 3 (SFX) | ProSoundEffects | 4 |
| `ab.water.windup` | 9125337823 | Bubbles Big Deep Bloop Swells Slow Pass Bys  (SFX) | ProSoundEffects | 4 |
| `ab.holy.windup` | 9125805383 | Rising Whoosh Hissing Build Up Ascending Swo (SFX) | ProSoundEffects | 2 |
| `ab.holy.windup` | 9125805390 | Rising Whoosh Hissing Build Up Ascending Swo (SFX) | ProSoundEffects | 1 |
| `ab.holy.windup` | 9119030632 | Shaft Of Light 2 (SFX) | ProSoundEffects | 2 |
| `ab.holy.windup` | 9119031439 | Shaft Of Light 4 (SFX) | ProSoundEffects | 3 |
| `ab.void.windup` | 9118159031 | Reverse Suck 1 (SFX) | ProSoundEffects | 2 |
| `ab.void.windup` | 9118159097 | Reverse Suck 3 (SFX) | ProSoundEffects | 2 |
| `ab.void.windup` | 9120747429 | Whooshy Magic Sucks Somewhat Phasey 6 (SFX) | ProSoundEffects | 2 |
| `ab.void.windup` | 9120747424 | Whooshy Magic Sucks Somewhat Phasey 7 (SFX) | ProSoundEffects | 2 |
| `ab.arcane.windup` | 9116408442 | Magic Swirling Tone 1 (SFX) | ProSoundEffects | 4 |
| `ab.arcane.windup` | 9116409128 | Magic Swirling Tone 3 (SFX) | ProSoundEffects | 4 |
| `ab.arcane.windup` | 9126077155 | Synth Suck Reverse Hissy Burst Short Build A (SFX) | ProSoundEffects | 3 |
| `ab.arcane.windup` | 9126077175 | Synth Suck Reverse Hissy Burst Short Build A (SFX) | ProSoundEffects | 2 |
| `ab.venom.windup` | 9119991431 | Termite Sprays Acid Hissing Bursts 1 (SFX) | ProSoundEffects | 3 |
| `ab.venom.windup` | 9119991609 | Termite Sprays Acid Hissing Bursts 2 (SFX) | ProSoundEffects | 3 |
| `ab.venom.windup` | 9120653018 | Wet Suction Tube Goopy Suction 12 (SFX) | ProSoundEffects | 2 |
| `ab.venom.windup` | 9120652576 | Wet Suction Tube Goopy Suction 6 (SFX) | ProSoundEffects | 2 |
| `ab.steel.windup` | 9116197044 | Knife Shing 102 (SFX) | ProSoundEffects | 1 |
| `ab.steel.windup` | 9116197252 | Knife Shing 202 (SFX) | ProSoundEffects | 1 |
| `ab.steel.windup` | 9113450908 | Blade On Blade Metal Shing Zuzzy Scrape 11 (SFX) | ProSoundEffects | 1 |
| `ab.steel.windup` | 9113450682 | Blade On Blade Metal Shing Zuzzy Scrape 9 (SFX) | ProSoundEffects | 1 |
| `ab.steel.windup` | 9116191964 | Knife Fast Scraping Draws Pull Out 15 (SFX) | ProSoundEffects | 1 |
| `ab.sonic.windup` | 9126135028 | Tone Rise Spacey Feedback Tones Reverberant  (SFX) | ProSoundEffects | 3 |
| `ab.life.windup` | 9116395089 | Magic Glows Soft Clusters Of Chiming Hits 4 (SFX) | ProSoundEffects | 3 |
| `ab.life.windup` | 9116395179 | Magic Glows Soft Clusters Of Chiming Hits 6 (SFX) | ProSoundEffects | 4 |
| `ab.life.windup` | 9125524869 | Electro Bubbles Synthy Spins Ascending Tones (SFX) | ProSoundEffects | 2 |
| `ab.release` | 9125645888 | Magic Whooshes Growly Magic Whooshes Airy Gu (SFX) | ProSoundEffects | 2 |
| `ab.release` | 9125645907 | Magic Whooshes Growly Magic Whooshes Airy Gu (SFX) | ProSoundEffects | 3 |
| `ab.release` | 9125624258 | Layered Rips High End Short Energy Bursts Sp (SFX) | ProSoundEffects | 1 |
| `ab.release` | 9125624388 | Layered Rips High End Short Energy Bursts Sp (SFX) | ProSoundEffects | 1 |
| `ab.release.heavy` | 9114314786 | Energy Blasts 12 (SFX) | ProSoundEffects | 3 |
| `ab.release.heavy` | 9114314919 | Energy Blasts 14 (SFX) | ProSoundEffects | 3 |
| `ab.release.heavy` | 9114315037 | Energy Blasts 16 (SFX) | ProSoundEffects | 3 |
| `ab.release.heavy` | 9118879147 | Searing Blast 3 (SFX) | ProSoundEffects | 2 |
| `ab.release.heavy` | 9118879349 | Searing Blast 7 (SFX) | ProSoundEffects | 2 |
| `ab.whoosh` | 9116411491 | Magic Swoosh Fast Zooming Pass Bys 15 (SFX) | ProSoundEffects | 2 |
| `ab.whoosh` | 9116414593 | Magic Swoosh Fast Zooming Pass Bys 18 (SFX) | ProSoundEffects | 2 |
| `ab.whoosh` | 9116415609 | Magic Swoosh Fast Zooming Pass Bys 28 (SFX) | ProSoundEffects | 2 |
| `ab.whoosh` | 9120989040 | Zip Bys Airy Rips 19 (SFX) | ProSoundEffects | 1 |
| `ab.whoosh` | 9120995177 | Zip Bys Airy Rips 52 (SFX) | ProSoundEffects | 1 |
| `ab.whoosh.big` | 9126232408 | Whoosh Phased Fast Sizzling Whomping Pass By (SFX) | ProSoundEffects | 4 |
| `ab.whoosh.big` | 9126232410 | Whoosh Phased Fast Sizzling Whomping Pass By (SFX) | ProSoundEffects | 5 |
| `ab.whoosh.big` | 9119227893 | Slow Whoosh Beefy Airy Pass By 2 (SFX) | ProSoundEffects | 1 |
| `ab.whoosh.big` | 9119228137 | Slow Whoosh Beefy Airy Pass By 6 (SFX) | ProSoundEffects | 1 |
| `ab.hit.light` | 9119062782 | Sharp Punch 12 (SFX) | ProSoundEffects | 2 |
| `ab.hit.light` | 9119061383 | Sharp Punch 5 (SFX) | ProSoundEffects | 3 |
| `ab.hit.light` | 9119061747 | Sharp Punch 9 (SFX) | ProSoundEffects | 3 |
| `ab.hit.light` | 9117970964 | Punch Some Crack 7 (SFX) | ProSoundEffects | 2 |
| `ab.hit` | 9117969584 | Punch Kit Beefy Hit 1 (SFX) | ProSoundEffects | 2 |
| `ab.hit` | 9117969990 | Punch Kit Beefy Hit 6 (SFX) | ProSoundEffects | 2 |
| `ab.hit` | 9117970227 | Punch Kit Beefy Hit 8 (SFX) | ProSoundEffects | 2 |
| `ab.hit` | 9113964719 | Cracky Punch 1 (SFX) | ProSoundEffects | 2 |
| `ab.hit` | 9113965059 | Cracky Punch 10 (SFX) | ProSoundEffects | 2 |
| `ab.hit.heavy` | 9125401090 | Boom Impact Deep Distant Thumping Hits Boomi (SFX) | ProSoundEffects | 3 |
| `ab.hit.heavy` | 9125401225 | Boom Impact Deep Distant Thumping Hits Boomi (SFX) | ProSoundEffects | 3 |
| `ab.hit.heavy` | 9116907550 | Metal Whomps Deep Pounding Impacts 3 (SFX) | ProSoundEffects | 1 |
| `ab.hit.heavy` | 9116329674 | Low Impacts 1 (SFX) | ProSoundEffects | 2 |
| `ab.hit.heavy` | 9116329922 | Low Impacts 3 (SFX) | ProSoundEffects | 2 |
| `ab.hit.heavy` | 9114036511 | Deep Impacts 7 (SFX) | ProSoundEffects | 2 |
| `ab.boom` | 9114362615 | Explosions 1 (SFX) | ProSoundEffects | 2 |
| `ab.boom` | 9114362774 | Explosions 5 (SFX) | ProSoundEffects | 2 |
| `ab.boom` | 9114362114 | Explosions 8 (SFX) | ProSoundEffects | 3 |
| `ab.boom` | 9117982449 | Pyro Explosion 1 (SFX) | ProSoundEffects | 2 |
| `ab.boom.big` | 9117876319 | Power Explosions Big Heavy Searing Boom 1 (SFX) | ProSoundEffects | 6 |
| `ab.boom.big` | 9117876774 | Power Explosions Big Heavy Searing Boom 2 (SFX) | ProSoundEffects | 6 |
| `ab.boom.big` | 9126102397 | Time Warp Big Explosion Blast Boom Tonal Tai (SFX) | ProSoundEffects | 6 |
| `ab.boom.big` | 9126102402 | Time Warp Big Explosion Blast Boom Tonal Tai (SFX) | ProSoundEffects | 6 |
| `ab.nova` | 9120749463 | Wind Burst Alien Vortex Blasts 11 (SFX) | ProSoundEffects | 2 |
| `ab.nova` | 9120749305 | Wind Burst Alien Vortex Blasts 6 (SFX) | ProSoundEffects | 2 |
| `ab.nova` | 9120749464 | Wind Burst Alien Vortex Blasts 9 (SFX) | ProSoundEffects | 3 |
| `ab.nova` | 9125577210 | Giant Air Blast Low Bursts Pound Many Versio (SFX) | ProSoundEffects | 2 |
| `ab.nova` | 9125577249 | Giant Air Blast Low Bursts Pound Many Versio (SFX) | ProSoundEffects | 2 |
| `ab.beam.start` | 9114118855 | Disintegrator Beam Blast 201 (SFX) | ProSoundEffects | 4 |
| `ab.beam.start` | 9114119082 | Disintegrator Beam Blast 302 (SFX) | ProSoundEffects | 3 |
| `ab.beam.start` | 9116235720 | Laser Cannon 1307 (SFX) | ProSoundEffects | 2 |
| `ab.beam.start` | 9116233551 | Laser Cannon 703 (SFX) | ProSoundEffects | 2 |
| `ab.beam.fire` | 9112780462 | Fireplace Constant Burning Flame 4 (SFX) | ProSoundEffects | 43 |
| `ab.beam.fire` | 9118748093 | Rumble Constant Roar Energy Building 2 (SFX) | ProSoundEffects | 35 |
| `ab.beam.volt` | 9125516672 | Electrical Zap Room Constant Sparking Arcing (SFX) | ProSoundEffects | 27 |
| `ab.beam.volt` | 9125566550 | Force Field Constant Sci Fi Electrical Arcin (SFX) | ProSoundEffects | 27 |
| `ab.beam.holy` | 9125605298 | Heavenly Tone Constant Glowing Glassy Ringin (SFX) | ProSoundEffects | 36 |
| `ab.beam.holy` | 9113122478 | Angel Presence Cymbal Drone 3 (SFX) | ProSoundEffects | 36 |
| `ab.beam.void` | 9116389698 | Magic Glow Constant Deep Fluttering Purr 2 (SFX) | ProSoundEffects | 37 |
| `ab.beam.void` | 9116328633 | Low Drone Pulsing Tone Continuous 2 (SFX) | ProSoundEffects | 38 |
| `ab.beam.arcane` | 9116392199 | Magic Glow Constant Swirling Tones 2 (SFX) | ProSoundEffects | 36 |
| `ab.beam.arcane` | 9116392411 | Magic Glow Constant Swirling Tones 4 (SFX) | ProSoundEffects | 36 |
| `ab.beam.water` | 9114437912 | Fire Hose Constant Water Rushing 1 (SFX) | ProSoundEffects | 27 |
| `ab.beam.wind` | 9116385461 | Magic Flight Constant Fast Airy Swooshing 1 (SFX) | ProSoundEffects | 36 |
| `ab.beam.wind` | 9116385460 | Magic Flight Constant Fast Airy Swooshing 2 (SFX) | ProSoundEffects | 36 |
| `ab.beam.frost` | 9125674797 | Metallic Glow Constant Shimmering Glassy Rat (SFX) | ProSoundEffects | 34 |
| `ab.beam.frost` | 9116390952 | Magic Glow Constant Distant Ringing Chimes 2 (SFX) | ProSoundEffects | 28 |
| `ab.beam.earth` | 9125875511 | Rock Rumble Constant Scraping Movement Rolli (SFX) | ProSoundEffects | 34 |
| `ab.beam.energy` | 9117405934 | Plasma Flow Constant Sci Fi 2 (SFX) | ProSoundEffects | 33 |
| `ab.beam.energy` | 9119807693 | Synthesized Tones Energy Hum Undulating 2 (SFX) | ProSoundEffects | 34 |
| `ab.ward.loop` | 9116386340 | Magic Force Field Constant 1 (SFX) | ProSoundEffects | 27 |
| `ab.ward.loop` | 9116386364 | Magic Force Field Constant 2 (SFX) | ProSoundEffects | 39 |
| `ab.buff` | 9116422021 | Magic Transformation 14 (SFX) | ProSoundEffects | 2 |
| `ab.buff` | 9116423272 | Magic Transformation 27 (SFX) | ProSoundEffects | 2 |
| `ab.buff` | 9116424751 | Magic Transformation 42 (SFX) | ProSoundEffects | 2 |
| `ab.buff` | 9116426727 | Magic Transformation Oscillating Flutter 2 (SFX) | ProSoundEffects | 3 |
| `ab.heal` | 9126072697 | Synth Sparkle Tone High Pitch Bell Tone Ding (SFX) | ProSoundEffects | 3 |
| `ab.heal` | 9126072698 | Synth Sparkle Tone High Pitch Bell Tone Ding (SFX) | ProSoundEffects | 2 |
| `ab.heal` | 9113122880 | Angel Sparkle 5 (SFX) | ProSoundEffects | 4 |
| `ab.shield` | 9125643524 | Magic Tone Sharp Synthesized Ringing Bursts  (SFX) | ProSoundEffects | 2 |
| `ab.shield` | 9125643566 | Magic Tone Sharp Synthesized Ringing Bursts  (SFX) | ProSoundEffects | 3 |
| `ab.shield` | 9114621053 | Glowing Start And Stop Fluttery Bys 1 (SFX) | ProSoundEffects | 3 |
| `ab.shield` | 9114622474 | Glowing Start And Stop Fluttery Bys 2 (SFX) | ProSoundEffects | 2 |
| `ab.dash` | 9114374050 | Fast Pass By Airy Whooshes Windy 10 (SFX) | ProSoundEffects | 2 |
| `ab.dash` | 9114373678 | Fast Pass By Airy Whooshes Windy 4 (SFX) | ProSoundEffects | 1 |
| `ab.dash` | 9120704978 | Whooshes Fast Wipes Quick Airy Slices 3 (SFX) | ProSoundEffects | 0 |
| `ab.dash` | 9114890978 | Jump Swish 1 (SFX) | ProSoundEffects | 1 |
| `ab.dash` | 9114890995 | Jump Swish 2 (SFX) | ProSoundEffects | 1 |
| `ab.teleport` | 9125634964 | Magical Exit Sparkling Pass Bys Clinking Chi (SFX) | ProSoundEffects | 4 |
| `ab.teleport` | 9125635005 | Magical Exit Sparkling Pass Bys Clinking Chi (SFX) | ProSoundEffects | 5 |
| `ab.teleport` | 9125647528 | Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX) | ProSoundEffects | 1 |
| `ab.teleport` | 9125647857 | Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX) | ProSoundEffects | 1 |
| `ab.teleport` | 9120436665 | Vision Transition 2 (SFX) | ProSoundEffects | 3 |
| `ab.slam` | 9119602547 | Statue Drop 1 (SFX) | ProSoundEffects | 2 |
| `ab.slam` | 9119602723 | Statue Drop 4 (SFX) | ProSoundEffects | 2 |
| `ab.slam` | 9119186658 | Slab Drop Debris 4 (SFX) | ProSoundEffects | 2 |
| `ab.slam` | 9114664889 | Grounder Hard Impact Ground 1 (SFX) | ProSoundEffects | 2 |
| `ab.slam` | 9125893684 | Sandy Whoosh Impact Big Earth Crumble Groan  (SFX) | ProSoundEffects | 4 |
| `ab.crack` | 9119049816 | Shale Break Low End Crackling Rock 2 (SFX) | ProSoundEffects | 3 |
| `ab.crack` | 9119050770 | Shale Break Low End Crackling Rock 5 (SFX) | ProSoundEffects | 2 |
| `ab.crack` | 9119050232 | Shale Break Low End Crackling Rock 8 (SFX) | ProSoundEffects | 1 |
| `ab.crack` | 9118585294 | Rock Cracks Big Boulder Hits 5 (SFX) | ProSoundEffects | 2 |
| `ab.crack` | 9118585691 | Rock Cracks Big Boulder Hits 9 (SFX) | ProSoundEffects | 2 |
| `ab.debris` | 9114221908 | Earthquake Debris Rock Bursts Scattering 2 (SFX) | ProSoundEffects | 6 |
| `ab.debris` | 9114222042 | Earthquake Debris Rock Bursts Scattering 4 (SFX) | ProSoundEffects | 7 |
| `ab.debris` | 9125884515 | Rocks Tumble Falling Down Cliff Grit Scatter (SFX) | ProSoundEffects | 2 |
| `ab.ult.stinger` | 9120052909 | Time Breach Sting 1 (SFX) | ProSoundEffects | 3 |
| `ab.ult.stinger` | 9120052976 | Time Breach Sting 2 (SFX) | ProSoundEffects | 6 |
| `ab.ult.stinger` | 9114023924 | Cymbal Sting 3 (SFX) | ProSoundEffects | 5 |
| `ab.ult.stinger` | 9114630450 | Gong Hit Resonant Trail 3 (SFX) | ProSoundEffects | 6 |
| `ab.bassdrop` | 9119661508 | Sub Boom Slapback Element 2 (SFX) | ProSoundEffects | 5 |
| `ab.bassdrop` | 9126009541 | Subwoofer Impact Deep Rumbling Pops Booming  (SFX) | ProSoundEffects | 2 |
| `ab.bassdrop` | 9126009582 | Subwoofer Impact Deep Rumbling Pops Booming  (SFX) | ProSoundEffects | 2 |
| `ab.bassdrop` | 9113552058 | Boom Thump Rumble Deep Resonant Impact 2 (SFX) | ProSoundEffects | 4 |
| `ab.drop.sweep` | 9126222100 | White Noise To Rumble Descending Synth Burst (SFX) | ProSoundEffects | 4 |
| `ab.drop.sweep` | 9126223636 | White Noise To Rumble Descending Synth Burst (SFX) | ProSoundEffects | 4 |
| `ab.flourish.blade` | 9119750538 | Sword Whip 102 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.blade` | 9119751451 | Sword Whip 401 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.blade` | 9119751891 | Sword Whip 601 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.blade` | 9119691818 | Swish Brass Rod Airy Sharp Sword 3 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.heavy` | 9117034922 | Mrtwister Huge Beefy Swishes Whipping By 13 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.heavy` | 9125959352 | Slowed Whip Swishes Whomping Airy Whoosh Bys (SFX) | ProSoundEffects | 2 |
| `ab.flourish.heavy` | 9119226670 | Slow Whoosh Airy Rumble Slicing Spinning 1 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.spin` | 9120297631 | Twirl Swishes Quick Bursts Spin 2 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.spin` | 9120297624 | Twirl Swishes Quick Bursts Spin 4 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.spin` | 9119705704 | Swish Spin 1 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.spin` | 9113942270 | Cord Swishes Singles Fast Many Versions 9 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.pole` | 9125495498 | Dowel Swish Bamboo Thick Midrange Leg Kicks  (SFX) | ProSoundEffects | 1 |
| `ab.flourish.pole` | 9125495923 | Dowel Swish Bamboo Thick Midrange Leg Kicks  (SFX) | ProSoundEffects | 2 |
| `ab.flourish.pole` | 9114162879 | Dowel Swishes Thick Single And Multiple 7 (SFX) | ProSoundEffects | 1 |
| `ab.flourish.bow` | 9113167812 | Arrow Pass Bys Zooming Past 1 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.bow` | 9113168252 | Arrow Pass Bys Zooming Past 8 (SFX) | ProSoundEffects | 4 |
| `ab.flourish.bow` | 9125478990 | Crossbow Movement Slide For Pulling Bow Back (SFX) | ProSoundEffects | 2 |
| `ab.flourish.knife` | 9113648250 | Butterfly Knife 402 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.knife` | 9113647616 | Butterfly Knife 503 (SFX) | ProSoundEffects | 1 |
| `ab.flourish.knife` | 9113648535 | Butterfly Knife 801 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.knife` | 9118035341 | Rake Whooshes Fast Slightly Whistling 3 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.chain` | 9118720518 | Rope Swirl Quickly Spinning In Circles 2 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.chain` | 9118723633 | Rope Zuzz Twirl Flap 3 (SFX) | ProSoundEffects | 3 |
| `ab.flourish.chain` | 9125412075 | Buggy Whip Individual Swishes Various Versio (SFX) | ProSoundEffects | 1 |
| `ab.flourish.chain` | 9125412096 | Buggy Whip Individual Swishes Various Versio (SFX) | ProSoundEffects | 1 |
| `ab.flourish.magic` | 9116399935 | Magic Movement Airy Whips Swooshes 22 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.magic` | 9116402330 | Magic Movement Airy Whips Swooshes 57 (SFX) | ProSoundEffects | 1 |
| `ab.flourish.magic` | 9125646705 | Magic Whooshes Pass Bys Metallic Shimmering  (SFX) | ProSoundEffects | 2 |
| `ab.flourish.bell` | 9113804401 | Church Bell Soft Clanking Hits 2 (SFX) | ProSoundEffects | 5 |
| `ab.flourish.bell` | 9113583408 | Brass Bell Various Rings Long Decays 1 (SFX) | ProSoundEffects | 6 |
| `ab.flourish.fist` | 9126046512 | Synth Air Whoosh Cheesy Karate Style Swishes (SFX) | ProSoundEffects | 2 |
| `ab.flourish.fist` | 9126047581 | Synth Air Whoosh Cheesy Karate Style Swishes (SFX) | ProSoundEffects | 0 |
| `ab.flourish.fist` | 9114456620 | Fist Hit Palm 2 (SFX) | ProSoundEffects | 1 |
| `ab.flourish.fist` | 9114457142 | Fist Hit Palm 7 (SFX) | ProSoundEffects | 1 |
| `ab.flourish.shield` | 9119072379 | Shield Baton 1 (SFX) | ProSoundEffects | 2 |
| `ab.flourish.shield` | 9119072674 | Shield Clang As Hit Metal Sword Hubcap 2 (SFX) | ProSoundEffects | 1 |
| `ab.proc.chain` | 9113147430 | Arc Zaps Phasey Short Bursts 1 (SFX) | ProSoundEffects | 1 |
| `ab.proc.chain` | 9113147515 | Arc Zaps Phasey Short Bursts 2 (SFX) | ProSoundEffects | 1 |
| `ab.proc.chain` | 9113148134 | Arc Zaps Phasey Short Bursts 3 (SFX) | ProSoundEffects | 1 |
| `ab.proc.chain` | 9117071740 | Neon Zaps Metallic Arcs Zaps 4 (SFX) | ProSoundEffects | 2 |
| `ab.proc.chain` | 9114277623 | Electric Zaps 8 (SFX) | ProSoundEffects | 2 |
| `ab.proc.burst` | 9114315422 | Energy Burst Growl 11 (SFX) | ProSoundEffects | 2 |
| `ab.proc.burst` | 9114315242 | Energy Burst Growl 6 (SFX) | ProSoundEffects | 2 |
| `ab.proc.burst` | 9114315271 | Energy Burst Growl 8 (SFX) | ProSoundEffects | 3 |
| `ab.proc.burst` | 9116384799 | Magic Burst 2 (SFX) | ProSoundEffects | 2 |
| `ab.proc.burst` | 9116384762 | Magic Burst 4 (SFX) | ProSoundEffects | 3 |
| `ab.proc.mark` | 9119669295 | Suction Pop 2 (SFX) | ProSoundEffects | 1 |
| `ab.proc.mark` | 9119669065 | Suction Pop 4 (SFX) | ProSoundEffects | 0 |
| `ab.proc.mark` | 9119669618 | Suction Pop 6 (SFX) | ProSoundEffects | 0 |
| `ab.proc.mark` | 9126076030 | Synth Sparkle Tone High Pitch Tone Burst Pin (SFX) | ProSoundEffects | 1 |
| `ab.proc.mark.set` | 9125530551 | Electronic Blips Sharp Crystalline Beeps Gat (SFX) | ProSoundEffects | 1 |
| `ab.proc.mark.set` | 9125530685 | Electronic Blips Sharp Crystalline Beeps Gat (SFX) | ProSoundEffects | 1 |
| `ab.proc.echo` | 9119382909 | Sonic Echo 1 (SFX) | ProSoundEffects | 5 |
| `ab.proc.echo` | 9119383012 | Sonic Echo 2 (SFX) | ProSoundEffects | 5 |
| `ab.proc.echo` | 9116418234 | Magic Tone Falling Shimmer Flanged 1 (SFX) | ProSoundEffects | 4 |
| `ab.proc.echo` | 9116418039 | Magic Tone Falling Shimmer Flanged 4 (SFX) | ProSoundEffects | 4 |
| `ab.proc.drain` | 9120737051 | Whoosh Suction 12 (SFX) | ProSoundEffects | 4 |
| `ab.proc.drain` | 9120736622 | Whoosh Suction 7 (SFX) | ProSoundEffects | 4 |
| `ab.proc.drain` | 9118808233 | Sci Fi Reverse Suck Close 1 (SFX) | ProSoundEffects | 2 |
| `ab.proc.drain` | 9118159435 | Reverse Suck 3 (SFX) | ProSoundEffects | 2 |
| `ab.proc.ward` | 9119073615 | Shield Impacts 13 (SFX) | ProSoundEffects | 0 |
| `ab.proc.ward` | 9119074134 | Shield Impacts 19 (SFX) | ProSoundEffects | 0 |
| `ab.proc.ward` | 9119073083 | Shield Impacts 5 (SFX) | ProSoundEffects | 0 |
| `ab.proc.ward` | 9114631069 | Gong Whoosh 3 (SFX) | ProSoundEffects | 4 |
| `ab.proc.execute` | 9114559395 | Gavel Hits Big Impacts Reverberant 3 (SFX) | ProSoundEffects | 1 |
| `ab.proc.execute` | 9114559389 | Gavel Hits Big Impacts Reverberant 5 (SFX) | ProSoundEffects | 1 |
| `ab.proc.execute` | 9126067191 | Synth Lightning Crack Sharp Some Rolling Tai (SFX) | ProSoundEffects | 2 |
| `ab.proc.execute` | 9126067243 | Synth Lightning Crack Sharp Some Rolling Tai (SFX) | ProSoundEffects | 2 |
| `ab.proc.finisher` | 9119854246 | Synth Whip Crack Whoosh Layer Crack 9 (SFX) | ProSoundEffects | 4 |
| `ab.proc.finisher` | 9114158270 | Doppler Whooshes Crackly Airy Bursts 1 (SFX) | ProSoundEffects | 2 |
| `ab.proc.finisher` | 9114157695 | Doppler Whooshes Crackly Airy Bursts 2 (SFX) | ProSoundEffects | 2 |
| `ab.proc.finisher` | 9126229267 | Whoosh By Fast Airy Swooshing Whipping Thuds (SFX) | ProSoundEffects | 1 |
| `ab.combo.shatter` | 9114856016 | Ice Block Drop To Concrete Shatter 2 (SFX) | ProSoundEffects | 2 |
| `ab.combo.shatter` | 9114855872 | Ice Block Drop To Concrete Shatter 4 (SFX) | ProSoundEffects | 3 |
| `ab.combo.shatter` | 9114856543 | Ice Block Drop To Concrete Shatter 7 (SFX) | ProSoundEffects | 2 |
| `ab.combo.shatter` | 9125610574 | Ice Break Small Pieces Break Fall To Concret (SFX) | ProSoundEffects | 3 |
| `ab.combo.spread` | 9125615451 | Kerosene Explosion Whooshing Poofs Crackling (SFX) | ProSoundEffects | 1 |
| `ab.combo.spread` | 9125616655 | Kerosene Explosion Whooshing Poofs Crackling (SFX) | ProSoundEffects | 1 |
| `ab.combo.spread` | 9114554766 | Gas Fire Explosion 4 (SFX) | ProSoundEffects | 5 |
| `ab.combo.spread` | 9114428863 | Fireball Pass By 2 (SFX) | ProSoundEffects | 4 |
| `ab.launch` | 17283613561 | Catapult Launch | Roblox | 4 |
| `ab.launch` | 9113077894 | Air Whoosh High End Ascending Short 1 (SFX) | ProSoundEffects | 3 |
| `ab.launch` | 9113078189 | Air Whoosh High End Ascending Short 3 (SFX) | ProSoundEffects | 4 |
| `ab.launch` | 9120734010 | Whoosh Rising Swish Airy Various Pitches 2 (SFX) | ProSoundEffects | 2 |
| `ab.aerial` | 9120734590 | Whoosh Slam 4 (SFX) | ProSoundEffects | 5 |
| `ab.aerial` | 9126234246 | Whoosh Slam Whoosh Bys Doppler Various Versi (SFX) | ProSoundEffects | 3 |
| `ab.ui.ready` | 15675085146 | Roblox_UI_Indicator | Roblox | 3 |
| `ab.ui.ready` | 17208361335 | Roblox GUI - Notification High | Roblox | 2 |
| `ab.ui.ready.chime` | 9119802022 | Synth Chime Single Synth Tone 2 (SFX) | ProSoundEffects | 2 |
| `ab.ui.ready.chime` | 9119802009 | Synth Chime Single Synth Tone 3 (SFX) | ProSoundEffects | 2 |
| `ab.ui.nomana` | 17208353912 | Roblox GUI - Negative | Roblox | 0 |
| `ab.ui.nomana` | 15675062723 | Roblox_UI_Whistle_Low | Roblox | 0 |
| `ab.ui.fizzle` | 9119542050 | Squelch Beep Futuristic Synth Beep 11 (SFX) | ProSoundEffects | 0 |
| `ab.ui.fizzle` | 9119540859 | Squelch Beep Futuristic Synth Beep 8 (SFX) | ProSoundEffects | 0 |
| `ab.ui.fizzle` | 9117870863 | Power Down 4 (SFX) | ProSoundEffects | 2 |

767 recordings, 754 distinct sources: 730 by ProSoundEffects, 21 by Roblox, 3 built-in files. Checked with tools/sfx/verify_ids.py on 2026-12-15.

## What the place and your own body say (Dec 27)

- **Echo.** `AmbientSfx.ECHO` gives every kind of dungeon the room it rings like (`SoundService.AmbientReverb`): a cave, a
  stone corridor, a sewer pipe, an arena... Outside there is none. The title and the life's 3D screens set their own
  (`UI/World3D`), and the walk says it again when you are back in it.
- **Your heart.** Under 30 % Health `HitSfx.near(share, dt)` plays a bass drum twice (lub-dub), quicker the less there is
  left, with a small kick in a controller or phone, and `WorldSfx.muffle(k)` takes the top off everything else. Both let go
  as soon as you are above it again. Fed ten times a second by the walk's HUD (`HunterLive.heart`).
- **A Gate's powers.** `PowerFx.SOUND`: every power has its own recording, and what lands later is heard when it lands. The
  cards coming up and the one you take are `UiSounds` `powerOpen` and `powerTake`. Checked by `tests/power_fx_check`.
- **A card that matters** (`client/UI/SpecialCard`): one short breath as its light comes, a different one
  for each kind: `UiSounds` `cardStory`, `cardTurn`, `cardFamily`, `cardLoss` (one low bell), `cardWonder`,
  `cardCrown`. Sounds the game already had. The same card put back is silent. `tests/special_card_check`.

## A story card's place
`AmbientSfx.card(art, words)` (called by `UI/EventCard`) plays what you'd hear in the place the card's picture shows,
turned low (never over 0.4), as long as the card is up: `AmbientSfx.CARD` has a row per picture name. "night" and
"rain" in the card's own words change it. A new picture needs a row there: `tests/sfx_check` fails without one.

## Cutscenes (`client/SceneSfx`)

Every scene of `client/Cinematics` goes through one sound layer, so none of them can be silent:

1. **A floor.** One or two ambience beds under the whole scene. A boss brings its monster family's
   (`FLOOR`), a Gate, a rank-up, an island film or the Measure its own place (`PLACE`, `KIND`, `FILM`,
   `COMES_WITH`). They swell into the main moment, sink under the name and go with the scene. The place you
   stand in steps back meanwhile (`AmbientSfx.duck`).
2. **A rise.** The music dips 0.3 s before it and is back on it. A scene says when its main moment is (`P.hit = seconds`), and a recording is entered so that
   its last instant lands there. `P.rise = { sound, volume, pitch }` picks another one.
3. **A weight.** The name on the screen lands with a hit that is heavier the higher the rank. A banner or a
   quiet name gets a low bell, and only where the scene says nothing itself.
4. **What is drawn is heard.** `CombatFx`, `Stage:fx` and the scenes' `K.fx` tell it what they draw
   (`DRAWN`: rings, dust, flashes, cracks, sparks). It stays quiet if the scene has just played its own.
5. **The lens.** A fast flight of the camera has air in it.

The films (`client/Films`) are laid out in `Films/Sound`: `OF` (the hits of each beat), `UNDER` (what lies
under it from that beat on), `RISE` (a recording that ends so many seconds later) and `SONG` (`Music.build`: the
track is entered so that its biggest part begins on the burst, or on the eruption).

A skip takes all of it along. A scene's own sounds (`api.sound`) always go first.

Nothing can be heard offline, so the test writes down what is played beside what is seen (cuts, bursts,
flashes, names) and fails on a big moment without a sound, on silence, on too many voices and on anything
left over:

```
lune run tests/scene_sound_check [long] [ways|changes|last|you|gates|big] [name]
EAR=1 lune run tests/<any test that plays scenes>     (EAR=long: every sound and its time)
```

### The cinema (`client/MovieSfx`, `client/FilmBank`, Jan 1)

The user: "as if it was a movie: bam, rocks crashing down, holy sounds, make it match the scenario". On top of the layer
above every cutscene has a film's sound. 58 sounds (`film.*`, 204 recordings) are chosen by what is on the screen:

| What you see | What you hear |
|---|---|
| a name, a giant, a turning point | brass (`film.braam`, `film.horn`), a boom that goes through the floor, an orchestra's hit |
| stone that breaks, slides or comes down | a crack, blocks one after the other left and right, then the small stuff |
| metal, locks, chains, doors | a ring, a groan, a slam |
| light, judgment, a crown, a win | bells, an organ, one voice, then the choir |
| just before any of them | a build that stops dead, or a held breath: nothing at all |

- **The mood.** `MOOD`: wild, dark, hot, stone, steel, calm, holy. A scene has one from its kind, its film or its monster's
  family (`moodOf`), and that picks its blow, its build, its bed and what is still coming down afterwards.
- **What comes along.** `WITH`: an ordinary sound that is loud enough brings its film sound (an earthquake its falling
  rock, a gong its bell). `SEEN`: so does what is drawn (a shock ring, a split in the ground, shafts of light).
- **Quiet, then the blow.** `KIND`: brass, weight, rock and voices have one voice each at a time. What still rings of the
  last one sinks when the next one speaks (`WorldSfx.yield`), so a blow stands out of what was before it.
- **The five films** have a score of their own (`Films/Score`): `OF` by beat, `AT` by the second (every bar, wheel, drum and
  plate that comes down, on its side of the picture), `UNDER`, `RISE`, and the held breaths (`{ second, "breath", seconds }`).
  The opening film has `OpeningScore`. THE SYSTEM's fight has `MovieSfx.MOMENT`. Your own mode's burst from S+ up, a Monarch's
  invasion and the title get it too.

```
lune run tests/movie_sfx_check                    every name, beat and second; each film by its clock; skipped half way
SYNTH_KEEP=folder python3 tools/films/sound.py System out.wav      the stand-in track of a preview video
```

**No chime in a scene.** While a cutscene is on (`WorldSfx.film(seconds)`, set by `SceneSfx.open` and the opening), and for every
sound of a mode, an ultimate, a film, a Gate's birth or THE SYSTEM's fight (`opts.cast = true`), no chime, sparkle, beep or synth
is heard. `FilmBank`'s last table says what is heard instead: voices, a church bell, a deep stroke, or nothing (`WorldSfx.CAST`;
`.loop` for what lies under a scene, `.ui` for a window's sounds while a scene is on). Six chimes in a row are one breath of voices.
`tests/movie_sfx_check` part 5 asks for every sound and cue in the bank during a scene and fails if one of them is a pling by its
recording's own name. Outside of scenes the game's small sounds are what they were.

The films' *videos* can't have these recordings (they only play inside Roblox): see `docs/films/PREVIEW_SOUNDS.md`.
