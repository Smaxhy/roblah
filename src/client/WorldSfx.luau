--[[
	WORLD SOUNDS (BitLeveling): positional sound effects for the 3D world, played on this
	client. Weapons, magic, monsters, Gates and the city each have their own calls; every one
	resolves to a cue (one to four layered sounds), and every sound has a few recorded
	variants, a pitch range and a little volume jitter, so the same move never sounds the same
	twice.

		WorldSfx.start()                                 -- the sound group (idempotent; any call starts it)
		WorldSfx.play(name, at?, opts?) -> boolean       -- a sound, a cue, a namespaced name or an asset id
		WorldSfx.weapon(family, event, at?, opts?)       -- event: swing, hit, equip
		WorldSfx.magic(element, shape, at?, opts?)       -- shape: charge, cast, projectile, impact,
		                                                    explosion, nova, beam, buff, heal (and every
		                                                    SkillFx shape: see SHAPE_ALIAS)
		WorldSfx.monster(family, event, at?, opts?)      -- event: aggro, attack, hurt, death, step
		WorldSfx.monsterOf(model, event, opts?)          -- the same, from a live monster's model
		WorldSfx.gate(event, at?, opts?)                 -- hum (loop), open, surge, break, close,
		                                                    red (sting), redDrone (loop), enter, measure
		WorldSfx.city(event, at?, opts?)                 -- siren (loop), sirenBlip, panic, crowd, cheer,
		                                                    radio, beep, brake, door, crystal
		WorldSfx.loop(name, at, opts?) -> handle?        -- handle:stop(fade?), :Destroy(), :setVolume(v)
		WorldSfx.voice(name, at?, opts?) -> voice?       -- one bank sound, for a caller that mixes for
		                                                    itself (client/AbilitySfx; opts.prio);
		                                                    WorldSfx.stopVoice(voice, fade?), WorldSfx.audible(name, at?)
		WorldSfx.hushed(fn, ...), WorldSfx.hushAt(at, s) -- WorldSfx.play keeps quiet while fn runs, or
		                                                    at that spot (AbilitySfx speaks for a proc)
		WorldSfx.preload(names)                          -- load a few common sounds in the background

	at: a Vector3 (a spot in the world), a BasePart or Attachment (the sound rides along), a
	Model (its PrimaryPart), or nil (heard everywhere, not placed: cutscenes and the UI).
	opts: { volume, pitch, rank (1-6: bigger is lower and louder), power, tier, element, delay }

	Names: a sound ("blade.swish"), a cue ("weapon.blade.swing"), or a namespaced call that
	resolves like the functions above: "weapon.<family>.<event>", "magic.<element>.<shape>",
	"monster.<family>.<event>", "gate.<event>", "city.<event>". An asset id (a number,
	"rbxassetid://...", "rbxasset://sounds/...") plays as itself; the client's old
	rbxasset://sounds/*.wav files that no longer ship are mapped onto Roblox's own uploads of
	the same files (Sfx.LEGACY).

	The mix: everything goes through one SoundGroup (a compressor, a touch of low end) whose
	level follows the player's Effects volume setting (client/Sfx). At most MAX_VOICES sounds
	play at once (the quietest kind make way for the loudest), each sound at most `max` times
	at once, never twice in GAP seconds, and nothing plays beyond its own hearing range.
	Missing or removed audio just stays quiet: every Instance call is guarded.

	SOURCES (docs/SFX.md lists every id). Only two kinds of audio, both checked against the
	Creator Store's own records (apis.roblox.com toolbox-service: name, creator, published):
	  Roblox        uploads by Roblox itself (user 1): the classic client sounds (2009) and its
	                UI sets (2022-2024)
	  PSE           ProSoundEffects (user 7462895450): Roblox's licensed sound-effects partner
	                from the March 2022 audio update, free for every experience
	  APM           APM Music (user 7462718749, "APMOfficial"), Roblox's licensed music partner: the
	                trailer tools and choirs of client/FilmBank (cutscenes only)
	  built in      files that ship inside the Roblox client today (content/sounds in
	                rbxManifest.txt, client 0.748)
	Each variant below is { id, "its name in the Creator Store" }; tools/sfx/verify_ids.py
	re-checks every one of them.
]]

local WorldSfx = {}

WorldSfx.MAX_VOICES = 40
WorldSfx.GAP = 0.03
-- the mix: every sound goes to one bus, a SoundGroup under the world's own (BitLevelingWorld,
-- which the Effects volume setting turns). `vol` its level, `max` how many of its sounds may
-- play at once (the oldest makes way)
WorldSfx.BUSES = {
	combat = { name = "Combat", vol = 1 },
	foley = { name = "Foley", vol = 0.8, max = 10 },
	amb = { name = "Ambience", vol = 0.55, max = 6 },
	boss = { name = "Boss", vol = 1.1, max = 10 },
	film = { name = "Film", vol = 1.7, max = 22 }, -- (client/FilmBank: cutscenes, in a big hall)
}
WorldSfx.MAX_BEDS = 9 -- ambience beds at once (client/AmbientSfx keeps to 4; a scene brings its own, client/SceneSfx)
WorldSfx.REPEAT = 0.3 -- the same sound again within this many seconds plays a touch softer and off-pitch
WorldSfx.BREATH = 0.12 -- how much of it is left while it holds its breath (WorldSfx.breath)
WorldSfx.GAIN=.38 -- (owner) the world's level against the UI's
WorldSfx.enabled = true
WorldSfx.onPlay = nil :: ((name: string, id: string, at: any) -> ())? -- (tests and debugging)
WorldSfx.stats = { played = 0, dropped = 0, failed = 0 }

-- ── the bank ────────────────────────────────────────────────────────────────
-- vol: the sound's level (before the cue's layer and the caller's volume)
-- pitch: { lo, hi } PlaybackSpeed range;  range: heard up to (studs);  min: full volume within
-- max: how many of this sound at once;  prio: 1 ambience, 2 normal, 3 important;  life: seconds
local SOUNDS: { [string]: any } = {}
local function S(name: string, def: any)
	SOUNDS[name] = def
end

-- ·· weapons: swings (PSE, and Roblox's classic sword sounds) ··
S("blade.swish", { vol = 0.6, pitch = { 0.94, 1.12 }, range = 120, v = {
	{ 9119749145, "Sword Swish 102 (SFX)" }, -- PSE
	{ 9119749263, "Sword Swish 5 (SFX)" }, -- PSE
	{ 9119749931, "Sword Swishes 2 (SFX)" }, -- PSE
	{ 9119750447, "Sword Swishes 9 (SFX)" }, -- PSE
	{ 9126013644, "Swish Med High End Sharp Swords Fast Punches (SFX)" }, -- PSE
	{ 12222216, "swordslash.wav" }, -- Roblox (the classic sword slash)
} })
S("heavy.whoosh", { vol = 0.65, pitch = { 0.82, 0.98 }, range = 130, v = {
	{ 9120742729, "Whoosh Thick Quick Multiple Variations 1 (SFX)" }, -- PSE
	{ 9120742716, "Whoosh Thick Quick Multiple Variations 2 (SFX)" }, -- PSE
	{ 9120742710, "Whoosh Thick Quick Multiple Variations 3 (SFX)" }, -- PSE
	{ 9126229927, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)" }, -- PSE
} })
S("thrust.swish", { vol = 0.6, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 12222208, "swordlunge.wav" }, -- Roblox (the classic sword lunge)
	{ 9119699577, "Swish High End Thin Sharp Thick 1 (SFX)" }, -- PSE
	{ 9119691969, "Swish Brass Rod Airy Sharp Sword 8 (SFX)" }, -- PSE
} })
S("blunt.whoosh", { vol = 0.6, pitch = { 0.85, 1.0 }, range = 120, v = {
	{ 9120728815, "Whoosh Heavy Punches 1 (SFX)" }, -- PSE
	{ 9120728883, "Whoosh Heavy Punches 2 (SFX)" }, -- PSE
	{ 9113305619, "Baseball Bat Swing 5 (SFX)" }, -- PSE
} })
S("fist.whoosh", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 100, v = {
	{ 9120729007, "Whoosh Heavy Punches 3 (SFX)" }, -- PSE
	{ 9120729005, "Whoosh Heavy Punches 4 (SFX)" }, -- PSE
	{ 9120729339, "Whoosh Heavy Punches 7 (SFX)" }, -- PSE
	{ 9120729412, "Whoosh Heavy Punches 8 (SFX)" }, -- PSE
} })
S("bow.draw", { vol = 0.4, pitch = { 1.1, 1.3 }, range = 70, v = {
	{ 9125407239, "Bow Stretches Wood Creaking Ripping Tearing  (SFX)" }, -- PSE
} })
S("bow.release", { vol = 0.6, pitch = { 0.95, 1.1 }, range = 130, v = {
	{ 9113167619, "Arrow Pass Bys 12 (SFX)" }, -- PSE
	{ 9113166993, "Arrow Pass Bys 1 (SFX)" }, -- PSE
	{ 9113167197, "Arrow Pass Bys 6 (SFX)" }, -- PSE
} })
S("crossbow.fire", { vol = 0.6, pitch = { 0.92, 1.08 }, range = 130, v = {
	{ 9114001369, "Crossbow Fire 12 (SFX)" }, -- PSE
	{ 9114002577, "Crossbow Fire 3 (SFX)" }, -- PSE
	{ 9114001362, "Crossbow Fire 14 (SFX)" }, -- PSE
} })
S("thrown.whoosh", { vol = 0.55, pitch = { 1.0, 1.2 }, range = 110, v = {
	{ 12222200, "swoosh.wav" }, -- Roblox
	{ 9116904947, "Metal Tube Swishes Single And Multiple 16 (SFX)" }, -- PSE
	{ 9113166206, "Arrow Out Whooshing Pass By 1 (SFX)" }, -- PSE
} })
S("whip.crack", { vol = 0.6, pitch = { 0.95, 1.15 }, range = 130, v = {
	{ 9113612888, "Buggy Whip Quick Swish Crack 11 (SFX)" }, -- PSE
	{ 9113611449, "Buggy Whip Light Crack Swish Many Versions 6 (SFX)" }, -- PSE
	{ 9120669139, "Whip Swish 2 (SFX)" }, -- PSE
} })
S("chain.rattle", { vol = 0.4, pitch = { 0.95, 1.15 }, range = 80, v = {
	{ 9113760085, "Chain Movement 1 (SFX)" }, -- PSE
	{ 9113760230, "Chain Movement 2 (SFX)" }, -- PSE
} })
S("spell.whoosh", { vol = 0.5, pitch = { 0.95, 1.2 }, range = 110, v = {
	{ 9116402961, "Magic Movement Airy Whips Swooshes 67 (SFX)" }, -- PSE
	{ 9125647922, "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)" }, -- PSE
	{ 9125648149, "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)" }, -- PSE
} })
S("bell.chime", { vol = 0.45, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 9116394545, "Magic Glows Soft Clusters Of Chiming Hits 1 (SFX)" }, -- PSE
	{ 9116394876, "Magic Glows Soft Clusters Of Chiming Hits 2 (SFX)" }, -- PSE
} })
S("armor.rattle", { vol = 0.35, pitch = { 0.9, 1.1 }, range = 70, v = {
	{ 9113156159, "Armor Metal 1 (SFX)" }, -- PSE
} })
S("blade.draw", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 80, v = {
	{ 9119742466, "Sword Draw Clang Unsheathing Two Sabers 1 (SFX)" }, -- PSE
    {9119744642,"Sword Draw Clang Unsheathing Two Sabers 29"},
} })
S("equip.gear", { vol = 0.45, pitch = { 0.95, 1.1 }, range = 70, v = {
	{ 17208323435, "Roblox GUI - Equip" }, -- Roblox
} })

-- ·· weapons: hits ··
S("blade.hit", { vol = 0.65, pitch = { 0.92, 1.1 }, range = 130, v = {
	{ 9119746598, "Sword Hit 1 (SFX)" }, -- PSE
	{ 9119746592, "Sword Hit 2 (SFX)" }, -- PSE
	{ 9119746751, "Sword Hit 4 (SFX)" }, -- PSE
	{ 9119747120, "Sword Impact 102 (SFX)" }, -- PSE
	{ 9116196826, "Knife Shing 101 (SFX)" }, -- PSE
} })
S("heavy.hit", { vol = 0.75, pitch = { 0.82, 0.98 }, range = 150, v = {
	{ 9119747138, "Sword Impact 202 (SFX)" }, -- PSE
	{ 9113225986, "Axe Impact Giant Thuddy Hits On Wood Floor 5 (SFX)" }, -- PSE
	{ 9116673678, "Metal Impact Heavy Clunking Hits Scraping 1 (SFX)" }, -- PSE
} })
S("thrust.hit", { vol = 0.6, pitch = { 0.95, 1.12 }, range = 120, v = {
	{ 9119707097, "Swish Suck Reversed Metallic Swoosh Impact 1 (SFX)" }, -- PSE
	{ 9119707271, "Swish Suck Reversed Metallic Swoosh Impact 2 (SFX)" }, -- PSE
	{ 9113449585, "Blade Hits Metal Rod On Knife Impacts 10 (SFX)" }, -- PSE
} })
S("blunt.hit", { vol = 0.75, pitch = { 0.85, 1.0 }, range = 150, v = {
	{ 9125672726, "Metal Impact Sledge Hammer Hits On 5 Ft I- B (SFX)" }, -- PSE
	{ 9116675967, "Metal Impact Railroad Hammer 1 (SFX)" }, -- PSE
	{ 9117969687, "Punch Kit Beefy Hit 2 (SFX)" }, -- PSE
	{ 12221984, "collide.wav" }, -- Roblox
} })
S("arrow.hit", { vol = 0.6, pitch = { 0.95, 1.1 }, range = 110, v = {
	{ 9113162981, "Arrow In And Hit 6 (SFX)" }, -- PSE
	{ 9113161406, "Arrow In And Hit 13 (SFX)" }, -- PSE
	{ 9113161857, "Arrow In And Hit 19 (SFX)" }, -- PSE
} })
S("bolt.hit", { vol = 0.65, pitch = { 0.92, 1.06 }, range = 110, v = {
	{ 9113998001, "Crossbow Bolts Impact 3 (SFX)" }, -- PSE
	{ 9113999645, "Crossbow Bolts Impact 38 (SFX)" }, -- PSE
	{ 9113999366, "Crossbow Bolts Impact 30 (SFX)" }, -- PSE
} })
S("knife.hit", { vol = 0.55, pitch = { 1.0, 1.2 }, range = 100, v = {
	{ 9116197039, "Knife Shing 4 (SFX)" }, -- PSE
	{ 9116197041, "Knife Shing 3 (SFX)" }, -- PSE
} })
S("whip.hit", { vol = 0.6, pitch = { 0.95, 1.12 }, range = 110, v = {
	{ 9120200619, "Towel Cracks Low Intensity Whipping Hits 2 (SFX)" }, -- PSE
	{ 9113764229, "Chains And Metal Impacts 2 (SFX)" }, -- PSE
	{ 9113764330, "Chains And Metal Impacts 4 (SFX)" }, -- PSE
} })
S("spell.hit", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 120, v = {
	{ 9116405618, "Magic Poofs Short Breathy Bursts Punchy 2 (SFX)" }, -- PSE
	{ 9116385087, "Magic Burst 5 (SFX)" }, -- PSE
} })
S("bell.hit", { vol = 0.45, pitch = { 0.95, 1.12 }, range = 110, v = {
	{ 9126073001, "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)" }, -- PSE
} })
S("fist.hit", { vol = 0.7, pitch = { 0.9, 1.08 }, range = 120, v = {
	{ 9117969717, "Punch Kit Beefy Hit 3 (SFX)" }, -- PSE
	{ 9117969878, "Punch Kit Beefy Hit 4 (SFX)" }, -- PSE
	{ 9117969420, "Punching Bag Hits 22 (SFX)" }, -- PSE
} })
S("shield.hit", { vol = 0.7, pitch = { 0.9, 1.05 }, range = 140, v = {
	{ 9119074309, "Shield Impacts 2 (SFX)" }, -- PSE
	{ 9119072660, "Shield Clang As Hit Metal Sword Hubcap 1 (SFX)" }, -- PSE
	{ 9119073323, "Shield Impacts 9 (SFX)" }, -- PSE
	{ 9119075967, "Shield Impacts 19 (SFX)" }, -- PSE
} })

-- ·· magic, by element ··
S("fire.whoosh", { vol = 0.6, pitch = { 0.9, 1.1 }, range = 140, v = {
	{ 9114439868, "Fire Whoosh 11 (SFX)" }, -- PSE
	{ 9114442751, "Fire Whoosh 2 (SFX)" }, -- PSE
} })
S("fire.ball", { vol = 0.6, pitch = { 0.95, 1.12 }, range = 160, life = 6, v = {
	{ 9114428740, "Fireball Pass By 1 (SFX)" }, -- PSE
	{ 9114428748, "Fireball Burning Whoosh By 2 (SFX)" }, -- PSE
} })
S("fire.burst", { vol = 0.7, pitch = { 0.9, 1.1 }, range = 160, v = {
	{ 9117983605, "Pyro Fire Ball Burst 9 (SFX)" }, -- PSE
	{ 9117987278, "Pyro Fire Ball Burst 12 (SFX)" }, -- PSE
} })
S("fire.explode", { vol = 0.8, pitch = { 0.85, 1.05 }, range = 220, prio = 3, life = 7, v = {
	{ 9117982781, "Pyro Explosion 3 (SFX)" }, -- PSE
	{ 9117982785, "Pyro Explosion 4 (SFX)" }, -- PSE
	{ 3149249837, "Cannon_Explode" }, -- Roblox
	{ 9114554567, "Gas Fire Explosion 3 (SFX)" }, -- PSE
} })
S("fire.sizzle", { vol = 0.4, pitch = { 0.9, 1.2 }, range = 90, v = {
	{ 9119165650, "Sizzle Short And Explosive Sear 4 (SFX)" }, -- PSE
} })
S("frost.crackle", { vol = 0.5, pitch = { 0.95, 1.2 }, range = 110, life = 5, v = {
	{ 9114858583, "Ice Crackle Large Block Cracks 1 (SFX)" }, -- PSE
} })
S("frost.chill", { vol = 0.45, pitch = { 0.9, 1.1 }, range = 130, life = 7, v = {
	{ 9125632802, "Lung Wind Whoosh Breathy Blasts Arctic Chill (SFX)" }, -- PSE
} })
S("frost.shatter", { vol = 0.65, pitch = { 0.95, 1.18 }, range = 140, v = {
	{ 9114855626, "Ice Block Drop To Concrete Shatter 1 (SFX)" }, -- PSE
	{ 9114856749, "Ice Block Drop To Concrete Shatter 9 (SFX)" }, -- PSE
	{ 9114855643, "Ice Block Drop To Concrete Shatter 2 (SFX)" }, -- PSE
	{ 12222005, "glassbreak.wav" }, -- Roblox
} })
S("frost.cracks", { vol = 0.6, pitch = { 0.85, 1.0 }, range = 160, life = 7, v = {
	{ 9114858761, "Ice Cracks 2 (SFX)" }, -- PSE
} })
S("volt.static", { vol = 0.4, pitch = { 0.95, 1.2 }, range = 100, v = {
	{ 9114246318, "Electricity Static 1 (SFX)" }, -- PSE
} })
S("volt.zap", { vol = 0.6, pitch = { 0.95, 1.2 }, range = 140, v = {
	{ 9114277757, "Electric Zaps 12 (SFX)" }, -- PSE
	{ 9114277338, "Electric Zaps 4 (SFX)" }, -- PSE
} })
S("volt.whoosh", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 140, v = {
	{ 9114276859, "Electric Whoosh Bys In Groups Buzzy 9 (SFX)" }, -- PSE
} })
S("volt.burst", { vol = 0.7, pitch = { 0.92, 1.12 }, range = 170, v = {
	{ 9116275992, "Lightning Flashes Quick Electrical Bursts 12 (SFX)" }, -- PSE
	{ 9116275998, "Lightning Flashes Quick Electrical Bursts 13 (SFX)" }, -- PSE
	{ 9113150065, "Arc Zaps Phasey Short Bursts Ringing Blast 1 (SFX)" }, -- PSE
} })
S("volt.arc", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 130, v = {
	{ 9114237705, "Electric Arcing 6 (SFX)" }, -- PSE
} })
S("volt.crack", { vol = 0.75, pitch = { 0.9, 1.05 }, range = 220, prio = 3, v = {
	{ 9126067628, "Synth Lightning Crack Sharp Some Rolling Tai (SFX)" }, -- PSE
} })
S("thunder", { vol = 0.8, pitch = { 0.9, 1.05 }, range = 600, min = 60, prio = 3, life = 9, v = {
	{ 12222030, "HalloweenThunder.wav" }, -- Roblox
	{ 12222019, "HalloweenLightning.wav" }, -- Roblox
	{ 9120016738, "Thunder Distant Boom Thud Rapid Hits 2 (SFX)" }, -- PSE
	{ 9120016256, "Thunder Cracks Big Rumbling Blasts Booming 3 (SFX)" }, -- PSE
} })
S("wind.suck", { vol = 0.45, pitch = { 0.95, 1.15 }, range = 120, life = 6, v = {
	{ 9126236071, "Wind Suck Slow Backwards Swooshing Build Up  (SFX)" }, -- PSE
} })
S("wind.burst", { vol = 0.6, pitch = { 0.92, 1.15 }, range = 150, v = {
	{ 9120749129, "Wind Burst Alien Vortex Blasts 1 (SFX)" }, -- PSE
	{ 9120748924, "Wind Burst Alien Vortex Blasts 2 (SFX)" }, -- PSE
	{ 9120749306, "Wind Burst Alien Vortex Blasts 7 (SFX)" }, -- PSE
	{ 9126229273, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)" }, -- PSE
} })
S("wind.big", { vol = 0.75, pitch = { 0.85, 1.0 }, range = 220, prio = 3, life = 8, v = {
	{ 9120749149, "Wind Burst Alien Vortex Blasts 4 (SFX)" }, -- PSE
	{ 9120769331, "Wind Whoosh Sonic Boom Low End Impact 1 (SFX)" }, -- PSE
} })
S("earth.rumble", { vol = 0.45, pitch = { 0.9, 1.1 }, range = 120, v = {
	{ 9114032606, "Debris Movement 5 (SFX)" }, -- PSE
} })
S("earth.scrape", { vol = 0.65, pitch = { 0.9, 1.08 }, range = 140, v = {
	{ 9118617342, "Rock Impact Large Hit Scrape 1 (SFX)" }, -- PSE
} })
S("earth.crack", { vol = 0.7, pitch = { 0.9, 1.12 }, range = 160, v = {
	{ 9125869504, "Rock Cracks Rock Hitting Rock Impact Debris  (SFX)" }, -- PSE
	{ 9118587493, "Rock Drop On Concrete Drops Breaks 1 (SFX)" }, -- PSE
	{ 9118587494, "Rock Drop On Concrete Drops Breaks 2 (SFX)" }, -- PSE
} })
S("earth.burst", { vol = 0.8, pitch = { 0.88, 1.05 }, range = 220, prio = 3, life = 7, v = {
	{ 9114221862, "Earthquake Debris Rock Bursts Scattering 1 (SFX)" }, -- PSE
	{ 9114086455, "Dirt Explosion 3 (SFX)" }, -- PSE
} })
S("earth.quake", { vol = 0.8, pitch = { 0.9, 1.05 }, range = 260, prio = 3, life = 8, v = {
	{ 9114224432, "Earthquake Explosion 3 (SFX)" }, -- PSE
} })
S("water.bubble", { vol = 0.5, pitch = { 0.95, 1.2 }, range = 110, v = {
	{ 9113604979, "Bubble Whooshes Liquid Pass By 1 (SFX)" }, -- PSE
} })
S("water.burst", { vol = 0.65, pitch = { 0.92, 1.1 }, range = 150, v = {
	{ 9120502958, "Water Burst Boom Blast Hissing Spray 1 (SFX)" }, -- PSE
} })
S("water.splash", { vol = 0.65, pitch = { 0.92, 1.15 }, range = 140, v = {
	{ 9117822998, "Pool Jumps Splashes Water Impact Swimming 3 (SFX)" }, -- PSE
	{ 9125703162, "Mud Puddle Splash Shallow Water Impacts Hits (SFX)" }, -- PSE
	{ "rbxasset://sounds/impact_water.mp3", "impact_water.mp3" }, -- built in
} })
S("water.boom", { vol = 0.75, pitch = { 0.88, 1.02 }, range = 200, prio = 3, life = 6, v = {
	{ 9120503525, "Water Burst Boom Blast Some Whirring Hum 1 (SFX)" }, -- PSE
} })
S("water.flow", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 130, life = 6, v = {
	{ 9120674127, "Whirlpool Flowing 1 (SFX)" }, -- PSE
} })
S("holy.rise", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 130, life = 6, v = {
	{ 9125626856, "Light Cone Suck Synth And Reverse Cymbal Bui (SFX)" }, -- PSE
} })
S("holy.chime", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 140, life = 6, v = {
	{ 9116394756, "Magic Glows Soft Clusters Of Chiming Hits 3 (SFX)" }, -- PSE
	{ 9119447936, "Sparkle Bell Tree Wind Chimes 1 (SFX)" }, -- PSE
} })
S("holy.ding", { vol = 0.55, pitch = { 0.95, 1.1 }, range = 150, v = {
	{ 9126073011, "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)" }, -- PSE
	{ 9126072027, "Synth Sparkle Tone High Pitch Bell Tone Burs (SFX)" }, -- PSE
} })
S("holy.swell", { vol = 0.7, pitch = { 0.92, 1.05 }, range = 220, prio = 3, life = 8, v = {
	{ 9125544480, "Energy Blast Big Deep Horn Swell Reverberant (SFX)" }, -- PSE
} })
S("holy.choir", { vol = 0.4, pitch = { 0.98, 1.05 }, range = 160, life = 8, v = {
	{ 9113123536, "Angel Wails 5 (SFX)" }, -- PSE
} })
S("void.suck", { vol = 0.6, pitch = { 0.9, 1.1 }, range = 140, v = {
	{ 9118159096, "Reverse Suck 2 (SFX)" }, -- PSE
	{ 9118808396, "Sci Fi Reverse Suck Close 3 (SFX)" }, -- PSE
} })
S("void.reverse", { vol = 0.55, pitch = { 0.9, 1.1 }, range = 130, v = {
	{ 9118158081, "Reversed Whoosh Backwards Hissing Burst 1 (SFX)" }, -- PSE
	{ 9118158113, "Reversed Whoosh Backwards Hissing Burst 2 (SFX)" }, -- PSE
} })
S("void.boom", { vol = 0.75, pitch = { 0.88, 1.05 }, range = 200, prio = 3, v = {
	{ 9120057087, "Time Warp Searing Build Up Boomy Explosion 5 (SFX)" }, -- PSE
	{ 9120057111, "Time Warp Searing Build Up Boomy Explosion 4 (SFX)" }, -- PSE
} })
S("void.blast", { vol = 0.8, pitch = { 0.88, 1.0 }, range = 260, prio = 3, life = 8, v = {
	{ 9126050066, "Synth Blast Space Explosion Reverberant Tail (SFX)" }, -- PSE
	{ 9126102254, "Time Warp Big Explosion Blast Boom Tonal Tai (SFX)" }, -- PSE
} })
S("void.whisper", { vol = 0.4, pitch = { 0.85, 1.05 }, range = 90, v = {
	{ 9114228524, "Eerie Whispering Eerie Reverberant Demon 2 (SFX)" }, -- PSE
} })
S("venom.bubble", { vol = 0.45, pitch = { 0.95, 1.2 }, range = 100, v = {
	{ 9112872239, "Small Bubbles Water Surface Float Up Pop 5 (SFX)" }, -- PSE
} })
S("venom.spray", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 130, v = {
	{ 9119991930, "Termite Sprays Acid Hissing Bursts 2 (SFX)" }, -- PSE
	{ 9119991802, "Termite Sprays Acid Hissing Bursts 3 (SFX)" }, -- PSE
} })
S("venom.squish", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 120, v = {
	{ 9126209045, "Wet Newspaper Squish Sloshy Impact Suction 1 (SFX)" }, -- PSE
	{ 9116319322, "Liquid Squish 2 (SFX)" }, -- PSE
	{ 9120583506, "Water Slushing Slightly Goopy Squish 1 (SFX)" }, -- PSE
} })
S("arcane.rise", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 130, v = {
	{ 9117297453, "Phasey Synth Power Up High Pitched Rise 2 (SFX)" }, -- PSE
} })
S("arcane.burst", { vol = 0.6, pitch = { 0.92, 1.15 }, range = 150, v = {
	{ 9116384485, "Magic Burst 1 (SFX)" }, -- PSE
	{ 9116384473, "Magic Burst 2 (SFX)" }, -- PSE
	{ 9116385087, "Magic Burst 5 (SFX)" }, -- PSE
} })
S("arcane.shimmer", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 140, v = {
	{ 9125646918, "Magic Whooshes Pass Bys Metallic Shimmering  (SFX)" }, -- PSE
} })
S("arcane.morph", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 120, v = {
	{ 9116421550, "Magic Transformation 6 (SFX)" }, -- PSE
} })
S("arcane.beam", { vol = 0.55, pitch = { 0.95, 1.1 }, range = 160, v = {
	{ 9114340693, "Energy Pass By Sci Fi Tonal Whooshes 1 (SFX)" }, -- PSE
} })
S("arcane.blast", { vol = 0.7, pitch = { 0.9, 1.05 }, range = 200, prio = 3, v = {
	{ 9114314399, "Energy Blasts 4 (SFX)" }, -- PSE
} })
S("heal.sparkle", { vol = 0.5, pitch = { 0.98, 1.12 }, range = 120, life = 6, v = {
	{ 9125635426, "Magical Exit Sparkling Pass Bys Clinking Chi (SFX)" }, -- PSE
} })
S("heal.fall", { vol = 0.45, pitch = { 0.98, 1.1 }, range = 120, v = {
	{ 9116418035, "Magic Tone Falling Shimmer Flanged 3 (SFX)" }, -- PSE
} })
S("heal.aura", { vol = 0.45, pitch = { 0.95, 1.08 }, range = 110, v = {
	{ 17208327798, "Roblox GUI - Aura" }, -- Roblox
} })
S("buff.up", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 110, v = {
	{ 9117887138, "Power Up Sweeteners 3 (SFX)" }, -- PSE
	{ 9117886660, "Power Up Sweeteners 16 (SFX)" }, -- PSE
} })
S("move.whoosh", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 9126229488, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)" }, -- PSE
	{ 9116402961, "Magic Movement Airy Whips Swooshes 67 (SFX)" }, -- PSE
} })
S("air.pound", { vol = 0.7, pitch = { 0.88, 1.05 }, range = 160, v = {
	{ 9125577419, "Giant Air Blast Low Bursts Pound Many Versio (SFX)" }, -- PSE
} })
S("magic.poof", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 9116406610, "Magic Poofs Thumpy Wheezy Exhale 1 (SFX)" }, -- PSE
	{ 9116405713, "Magic Poofs Short Breathy Bursts Punchy 2 (SFX)" }, -- PSE
} })

-- ·· monster voices (PSE): never a person's scream, never anything gory ··
S("goblin.growl", { vol = 0.6, pitch = { 1.0, 1.2 }, range = 120, v = {
	{ 9114624345, "Goblin Growl 1 (SFX)" }, -- PSE
	{ 9114624343, "Goblin Growl 2 (SFX)" }, -- PSE
} })
S("goblin.stutter", { vol = 0.6, pitch = { 1.0, 1.2 }, range = 110, v = {
	{ 9114625192, "Goblin Stutter 2 (SFX)" }, -- PSE
	{ 9114624510, "Goblin Growl 4 (SFX)" }, -- PSE
} })
S("goblin.hurt", { vol = 0.55, pitch = { 1.05, 1.25 }, range = 100, v = {
	{ 9114625189, "Goblin Stutter 3 (SFX)" }, -- PSE
} })
S("goblin.croak", { vol = 0.55, pitch = { 1.0, 1.15 }, range = 110, life = 6, v = {
	{ 9114624129, "Goblin Croak 5 (SFX)" }, -- PSE
} })
S("orc.growl", { vol = 0.7, pitch = { 0.92, 1.08 }, range = 150, v = {
	{ 9114628321, "Goliath Vocal Deep Growling Voice 17 (SFX)" }, -- PSE
	{ 9114628620, "Goliath Vocal Deep Growling Voice 21 (SFX)" }, -- PSE
} })
S("orc.attack", { vol = 0.65, pitch = { 0.92, 1.08 }, range = 140, v = {
	{ 9114628357, "Goliath Vocal Deep Growling Voice 18 (SFX)" }, -- PSE
	{ 9114628818, "Goliath Vocal Deep Growling Voice 22 (SFX)" }, -- PSE
} })
S("orc.groan", { vol = 0.6, pitch = { 0.92, 1.1 }, range = 120, v = {
	{ 9113636490, "Bull Monster Groan 1 (SFX)" }, -- PSE
	{ 9113636681, "Bull Monster Groan 3 (SFX)" }, -- PSE
	{ 9113636491, "Bull Monster Groan 2 (SFX)" }, -- PSE
} })
S("humanoid.hiss", { vol = 0.45, pitch = { 1.05, 1.25 }, range = 100, v = {
	{ 9116430990, "Magic Vocal Hiss Sharp Swooshing Pass By 2 (SFX)" }, -- PSE
} })
S("humanoid.grunt", { vol = 0.55, pitch = { 0.95, 1.12 }, range = 100, v = {
	{ 9116451392, "Male Grunts Two Men Fighting With Spear 2 (SFX)" }, -- PSE
	{ 9116451917, "Male Grunts Two Men Fighting With Spear 6 (SFX)" }, -- PSE
	{ 9116451911, "Male Grunts Two Men Fighting With Spear 7 (SFX)" }, -- PSE
	{ 9116451377, "Male Grunts Two Men Fighting With Spear 1 (SFX)" }, -- PSE
} })
S("humanoid.hurt", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 100, v = {
	{ 9116451739, "Male Grunts Two Men Fighting With Spear 3 (SFX)" }, -- PSE
} })
S("ghost.exhale", { vol = 0.5, pitch = { 0.9, 1.1 }, range = 110, life = 7, v = {
	{ 9114572768, "Ghostly Exhale Breathy Slow Cu 1 (SFX)" }, -- PSE
	{ 9114573102, "Ghostly Exhale Long Breathy Slow Cu 2 (SFX)" }, -- PSE
} })
S("giant.voice", { vol = 0.8, pitch = { 0.78, 0.92 }, range = 220, prio = 3, v = {
	{ 9114630281, "Goliath Vocal Deep Growling Voice 46 (SFX)" }, -- PSE
} })
S("giant.step", { vol = 0.7, pitch = { 0.85, 1.0 }, range = 180, v = {
	{ 9114080709, "Dinosaur Footsteps Boomy Thumps 16 (SFX)" }, -- PSE
} })
S("beast.growl", { vol = 0.6, pitch = { 0.92, 1.1 }, range = 130, v = {
	{ 9120788137, "Wolf Growl 3 (SFX)" }, -- PSE
	{ 9116311527, "Lion Snarl 3 (SFX)" }, -- PSE
} })
S("beast.attack", { vol = 0.7, pitch = { 0.92, 1.1 }, range = 150, v = {
	{ 9120790555, "Wolf Snarl 1 (SFX)" }, -- PSE
	{ 9116302323, "Lion Roar Short Blast Attack Angry Sharp 2 (SFX)" }, -- PSE
	{ 9117733732, "Polar Bear 1 (SFX)" }, -- PSE
} })
S("beast.hurt", { vol = 0.6, pitch = { 1.0, 1.15 }, range = 120, v = {
	{ 9116304872, "Lion Roar Tired 12 (SFX)" }, -- PSE
} })
S("beast.die", { vol = 0.6, pitch = { 0.92, 1.05 }, range = 130, v = {
	{ 9116306682, "Lion Roar Tired 33 (SFX)" }, -- PSE
} })
S("insect.buzz", { vol = 0.5, pitch = { 0.95, 1.2 }, range = 100, v = {
	{ 9113974108, "Creature Mix Big Flying Insects 1 (SFX)" }, -- PSE
} })
S("insect.munch", { vol = 0.55, pitch = { 0.95, 1.15 }, range = 100, v = {
	{ 9113986695, "Creatures Munch Army Of Crablike Insects 7 (SFX)" }, -- PSE
} })
S("insect.click", { vol = 0.45, pitch = { 0.9, 1.2 }, range = 90, v = {
	{ 9113957586, "Crab Claw Repetitive Clicks 8 (SFX)" }, -- PSE
} })
S("insect.hurt", { vol = 0.5, pitch = { 0.95, 1.2 }, range = 100, v = {
	{ 9113977066, "Creature Mix Big Flying Insects 35 (SFX)" }, -- PSE
} })
S("spider.hiss", { vol = 0.55, pitch = { 0.92, 1.12 }, range = 110, v = {
	{ 9113989919, "Creature Vocal Spider Hiss Exhale 1 (SFX)" }, -- PSE
} })
S("spider.attack", { vol = 0.6, pitch = { 0.92, 1.12 }, range = 120, v = {
	{ 9125471800, "Creature Mix Big Spider Attack Vocal Footste (SFX)" }, -- PSE
	{ 9113991185, "Creature Vocal Spider Hiss Squawk 4 (SFX)" }, -- PSE
} })
S("spider.hurt", { vol = 0.55, pitch = { 1.0, 1.2 }, range = 110, v = {
	{ 9113991277, "Creature Vocal Spider Hiss Squawk 7 (SFX)" }, -- PSE
} })
S("spider.screech", { vol = 0.6, pitch = { 0.88, 1.0 }, range = 130, v = {
	{ 9125478014, "Creature Vocal Spider Screech Low To Midrang (SFX)" }, -- PSE
} })
S("reptile.hiss", { vol = 0.55, pitch = { 0.92, 1.1 }, range = 120, v = {
	{ 9120049675, "Tiger Snake- Like Hisses 3 (SFX)" }, -- PSE
	{ 9114808824, "Hissing Alligator 1 (SFX)" }, -- PSE
} })
S("reptile.attack", { vol = 0.6, pitch = { 0.92, 1.1 }, range = 120, v = {
	{ 9119300025, "Snake Attack Vocal 7 (SFX)" }, -- PSE
	{ 9119299847, "Snake Attack Vocal 4 (SFX)" }, -- PSE
} })
S("reptile.hurt", { vol = 0.5, pitch = { 1.0, 1.15 }, range = 110, v = {
	{ 9114854828, "Hydra Wet Throaty Hissing 1 (SFX)" }, -- PSE
} })
S("reptile.die", { vol = 0.55, pitch = { 0.85, 1.0 }, range = 120, v = {
	{ 9119302136, "Snake Growl 2 (SFX)" }, -- PSE
} })
S("undead.whisper", { vol = 0.45, pitch = { 0.88, 1.05 }, range = 100, v = {
	{ 9126213984, "Whisper Bursts Unintelligible Eerie Evil Gho (SFX)" }, -- PSE
	{ 9114228524, "Eerie Whispering Eerie Reverberant Demon 2 (SFX)" }, -- PSE
} })
S("undead.attack", { vol = 0.5, pitch = { 0.92, 1.1 }, range = 110, v = {
	{ 9116430994, "Magic Vocal Hiss Sharp Swooshing Pass By 3 (SFX)" }, -- PSE
} })
S("undead.wail", { vol = 0.45, pitch = { 0.92, 1.08 }, range = 120, v = {
	{ 9114463908, "Flangy Synth Scream Otherworldly Wail Cry 3 (SFX)" }, -- PSE
} })
S("demon.growl", { vol = 0.6, pitch = { 0.85, 1.0 }, range = 140, v = {
	{ 9114315023, "Energy Burst Growl 1 (SFX)" }, -- PSE
	{ 9114315051, "Energy Burst Growl 2 (SFX)" }, -- PSE
	{ 9114315137, "Energy Burst Growl 3 (SFX)" }, -- PSE
} })
S("demon.blast", { vol = 0.6, pitch = { 0.9, 1.05 }, range = 140, v = {
	{ 9114046660, "Demon Vehicle Whooshy Metallic Blast 3 (SFX)" }, -- PSE
} })
S("demon.voice", { vol = 0.5, pitch = { 0.85, 1.0 }, range = 110, v = {
	{ 9118567832, "Robot Voice Nasty Growly 9 (SFX)" }, -- PSE
} })
S("demon.die", { vol = 0.55, pitch = { 0.9, 1.05 }, range = 140, life = 6, v = {
	{ 9114039650, "Demon Screams Reversed Hollow Voice Suck 7 (SFX)" }, -- PSE
} })
S("golem.roar", { vol = 0.6, pitch = { 0.75, 0.9 }, range = 160, v = {
	{ 9119820079, "Synth Roar Growly Ascend Short Bursts 3 (SFX)" }, -- PSE
} })
S("golem.grind", { vol = 0.5, pitch = { 0.8, 0.95 }, range = 120, v = {
	{ 9114561298, "Gear Grind 2 (SFX)" }, -- PSE
} })
S("golem.smash", { vol = 0.75, pitch = { 0.85, 1.0 }, range = 170, v = {
	{ 9118617342, "Rock Impact Large Hit Scrape 1 (SFX)" }, -- PSE
	{ 9125869797, "Rock Drops Smashes Impacts Hits Some Rocking (SFX)" }, -- PSE
} })
S("golem.crack", { vol = 0.6, pitch = { 0.9, 1.1 }, range = 130, v = {
	{ 9125869495, "Rock Cracks Rock Hitting Rock Impact Debris  (SFX)" }, -- PSE
} })
S("golem.crumble", { vol = 0.75, pitch = { 0.88, 1.0 }, range = 200, prio = 3, life = 6, v = {
	{ 9114221264, "Earthquake Debris 2 (SFX)" }, -- PSE
} })
S("elemental.presence", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 120, life = 7, v = {
	{ 9114343925, "Energy Presence 3 (SFX)" }, -- PSE
} })
S("slime.squelch", { vol = 0.55, pitch = { 0.9, 1.2 }, range = 100, v = {
	{ 9119990452, "Tentacle Slime 1 (SFX)" }, -- PSE
	{ 9119990528, "Tentacle Slime 2 (SFX)" }, -- PSE
	{ 9119990151, "Tentacle Slime 3 (SFX)" }, -- PSE
} })
S("slime.splat", { vol = 0.5, pitch = { 0.9, 1.15 }, range = 100, v = {
	{ 12222152, "splat.wav" }, -- Roblox
} })
S("slime.goo", { vol = 0.55, pitch = { 0.9, 1.1 }, range = 110, v = {
	{ 9114631769, "Goo 1 (SFX)" }, -- PSE
} })
S("flier.screech", { vol = 0.55, pitch = { 1.0, 1.2 }, range = 140, v = {
	{ 9125474505, "Creature Screech Pterodactyl Vocals Screams  (SFX)" }, -- PSE
} })
S("flier.flap", { vol = 0.55, pitch = { 0.92, 1.15 }, range = 120, v = {
	{ 9113981169, "Creature Mix Pterodactyl Attack Wing Flaps 7 (SFX)" }, -- PSE
	{ 9125386815, "Bat Noises Bursts Of Wings Flapping Fast Awa (SFX)" }, -- PSE
	{ 9113992528, "Creature Wings 1 (SFX)" }, -- PSE
} })
S("flier.hurt", { vol = 0.5, pitch = { 1.0, 1.2 }, range = 120, v = {
	{ 9113988587, "Creature Vocal Pterodactyl Pained Screams 1 (SFX)" }, -- PSE
	{ 9113988582, "Creature Vocal Pterodactyl Pained Screams 2 (SFX)" }, -- PSE
} })
S("dragon.roar", { vol = 0.85, pitch = { 0.88, 1.0 }, range = 300, min = 30, prio = 3, life = 7, v = {
	{ 9120031442, "Thunder With Lion Roar Searing Blast Growl 3 (SFX)" }, -- Roblox
	{ 9126100173, "Thunder With Lion Roar Growl Low Rumble Roar (SFX)" }, -- PSE
} })
S("dragon.growl", { vol = 0.7, pitch = { 0.8, 0.95 }, range = 200, v = {
	{ 9116300504, "Lion Roar Growl Exhale Low Rumble Breath 1 (SFX)" }, -- PSE
	{ 9116292371, "Lion Roar Beast Snarl Inhale Exhale Breath 1 (SFX)" }, -- PSE
} })
S("dragon.wail", { vol = 0.7, pitch = { 0.88, 1.02 }, range = 220, prio = 3, life = 6, v = {
	{ 9114166971, "Dragon Wailing 1 (SFX)" }, -- PSE
	{ 9114166996, "Dragon Wailing 2 (SFX)" }, -- PSE
} })
S("dragon.step", { vol = 0.65, pitch = { 0.85, 1.0 }, range = 160, v = {
	{ 9114165326, "Dragon Footsteps 1 (SFX)" }, -- PSE
} })
S("plant.rustle", { vol = 0.5, pitch = { 0.9, 1.1 }, range = 100, v = {
	{ 9114576220, "Giant Leaves 1 (SFX)" }, -- PSE
} })
S("plant.creak", { vol = 0.55, pitch = { 0.85, 1.05 }, range = 110, v = {
	{ 9120839174, "Wood Door Creak Squeak 3 (SFX)" }, -- PSE
} })
S("plant.snap", { vol = 0.6, pitch = { 0.9, 1.1 }, range = 120, v = {
	{ 9113581977, "Branch Snap Wood Stick Crack Various Sizes 1 (SFX)" }, -- PSE
	{ 9113581599, "Branch Movement Crackling Impact 1 (SFX)" }, -- PSE
} })
S("plant.splinter", { vol = 0.65, pitch = { 0.9, 1.05 }, range = 150, life = 7, v = {
	{ 9126239755, "Wood Crack Thick Splintering Bursts Creaking (SFX)" }, -- PSE
} })
S("aquatic.whale", { vol = 0.6, pitch = { 0.85, 1.05 }, range = 150, v = {
	{ 9120653665, "Whale Pass By Fat 1 (SFX)" }, -- PSE
	{ 9120653862, "Whale Pass By Fat 5 (SFX)" }, -- PSE
} })
S("aquatic.hiss", { vol = 0.55, pitch = { 0.9, 1.1 }, range = 120, v = {
	{ 9114854877, "Hydra Wet Throaty Hissing 3 (SFX)" }, -- PSE
} })
S("aquatic.water", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 9114124038, "Dolphins Water Movement 6 (SFX)" }, -- PSE
} })
S("monster.vocal", { vol = 0.6, pitch = { 0.9, 1.1 }, range = 130, v = {
	{ 9116966503, "Monster Vocals 1 (SFX)" }, -- PSE
	{ 9116966808, "Monster Vocals 5 (SFX)" }, -- PSE
	{ 9116965705, "Monster Vocals 10 (SFX)" }, -- PSE
} })
S("monster.growl", { vol = 0.6, pitch = { 0.92, 1.1 }, range = 130, v = {
	{ 9113971433, "Creature Growls Lion 2 (SFX)" }, -- PSE
	{ 9113973128, "Creature Growls Lion 8 (SFX)" }, -- PSE
} })
S("monster.die", { vol = 0.55, pitch = { 0.9, 1.05 }, range = 130, life = 6, v = {
	{ 9116967076, "Monster Vocals 7 (SFX)" }, -- PSE
} })

-- ·· Gates ··
S("gate.hum", { vol = 0.5, pitch = { 0.95, 1.05 }, range = 160, min = 12, prio = 1, v = {
	{ 9116390056, "Magic Glow Constant Deep Ticking Bassy Hum 1 (SFX)" }, -- PSE (loops)
	{ 9125485274, "Deep Synth Drone Modulating Sub Rumble Const (SFX)" }, -- PSE (loops)
} })
S("gate.open", { vol = 0.85, pitch = { 0.92, 1.05 }, range = 320, min = 30, prio = 3, life = 6, v = {
	{ 9126102694, "Time Warp Searing Build Up Large Suck Rumble (SFX)" }, -- PSE
} })
S("gate.swoosh", { vol = 0.6, pitch = { 0.92, 1.05 }, range = 260, min = 25, prio = 2, life = 8, v = {
	{ 9120698917, "Whoosh By Reverse Thick Airy Swoosh In 1 (SFX)" }, -- PSE
} })
S("gate.whomp", { vol = 0.6, pitch = { 0.9, 1.05 }, range = 220, min = 20, v = {
	{ 9126087850, "Synth Whomp Boomy Pulsing Various Versions 1 (SFX)" }, -- PSE
	{ 9119855787, "Synth Whomp Boomy Pulsing Various Versions 4 (SFX)" }, -- PSE
} })
S("gate.quake", { vol = 0.9, pitch = { 0.88, 1.0 }, range = 400, min = 40, prio = 3, life = 9, v = {
	{ 9114224721, "Earthquake Explosion 1 (SFX)" }, -- PSE
	{ 9114219864, "Earthquake Cracking 3 (SFX)" }, -- PSE
} })
S("gate.suck", { vol = 0.7, pitch = { 0.92, 1.05 }, range = 260, min = 25, prio = 3, life = 8, v = {
	{ 9118808396, "Sci Fi Reverse Suck Close 3 (SFX)" }, -- PSE
	{ 9114364773, "Extended Reverse Suck 8 (SFX)" }, -- PSE
} })
S("gate.down", { vol = 0.5, pitch = { 0.85, 1.0 }, range = 200, min = 20, v = {
	{ 9117869522, "Power Down 3 (SFX)" }, -- PSE
} })
S("gate.red", { vol = 0.55, pitch = { 0.92, 1.02 }, range = 200, min = 16, prio = 1, v = {
	{ 9119806932, "Synth Drone Deep Pulsing Sub Rumble Fast 1 (SFX)" }, -- PSE (loops)
	{ 9113731775, "Cave Presence Constant Eerie Musical Hum 1 (SFX)" }, -- PSE (loops)
} })
S("gate.alarm", { vol = 0.7, pitch = { 0.92, 1.02 }, range = 300, min = 30, prio = 3, life = 7, v = {
	{ 9118805486, "Sci Fi Alarm Buzzing Rumble Reverberant 1 (SFX)" }, -- PSE
} })

-- ·· the city ··
S("city.siren", { vol = 0.5, pitch = { 0.97, 1.03 }, range = 320, min = 24, prio = 1, v = {
	{ 9119164345, "Siren Variety 5 (SFX)" }, -- PSE (an ambulance-style wail)
	{ 9119164525, "Siren Variety 8 (SFX)" }, -- PSE
	{ 9119165162, "Siren Variety 16 (SFX)" }, -- PSE
} })
S("city.blat", { vol = 0.5, pitch = { 0.95, 1.05 }, range = 260, min = 20, v = {
	{ 9119162409, "Siren Blat 2 (SFX)" }, -- PSE
} })
S("city.panic", { vol = 0.45, pitch = { 0.95, 1.08 }, range = 150, max = 3, v = {
	{ 9125905538, "Scream Pass Bys Individuals Running Yelling  (SFX)" }, -- PSE (people running past)
	{ 9125905515, "Scream Pass Bys Individuals Running Yelling  (SFX)" }, -- PSE
	{ 9125906052, "Scream Pass Bys Individuals Running Yelling  (SFX)" }, -- PSE
} })
S("city.crowd", { vol = 0.4, pitch = { 0.95, 1.05 }, range = 160, v = {
	{ 9114360486, "Excited Foreign Crowd 3 (SFX)" }, -- PSE (shouting, no words you'd catch)
} })
S("city.radio", { vol = 0.45, pitch = { 0.95, 1.08 }, range = 90, v = {
	{ 9120456889, "Walkie Talkie 12 (SFX)" }, -- PSE (squelch and beeps, no voices)
	{ 9120458059, "Walkie Talkie 5 (SFX)" }, -- PSE
	{ 9120456673, "Walkie Talkie 7 (SFX)" }, -- PSE
	{ 9118027586, "Radio Static 9 (SFX)" }, -- PSE
} })
S("city.beep", { vol = 0.4, pitch = { 0.95, 1.1 }, range = 80, v = {
	{ 9118777437, "Scanner Beeps 10 (SFX)" }, -- PSE
	{ 9117060349, "Nasa Transmission Beep 2 (SFX)" }, -- PSE
	{ 12221990, "electronicpingshort.wav" }, -- Roblox
} })
S("city.brake", { vol = 0.7, pitch = { 0.95, 1.05 }, range = 200, min = 20, prio = 3, life = 5, v = {
	{ 9126104015, "Tire Chirp Engine Car In Short Punchy Skids  (SFX)" }, -- PSE
	{ 9126103903, "Tire Chirp Engine Car In Short Punchy Skids  (SFX)" }, -- PSE
} })
S("city.door", { vol = 0.5, pitch = { 0.95, 1.05 }, range = 90, v = {
	{ 9112968542, "1973 Dodge Tradesman Van 6 (SFX)" }, -- PSE
} })
S("city.jingle", { vol = 0.4, pitch = { 1.0, 1.2 }, range = 70, v = {
	{ 9113849492, "Coins Or Keys Jingle 6 (SFX)" }, -- PSE
} })

-- ·· cinematic (the opening, the title) ··
S("cine.boom", { vol = 0.9, pitch = { 0.95, 1.02 }, range = 300, prio = 3, life = 7, v = {
	{ 9125484367, "Deep Hits Big Reverberant Booms Rumbling Tai (SFX)" }, -- PSE
	{ 9125404320, "Boom Impact Deep Distant Thumping Hits Boomi (SFX)" }, -- PSE
} })
-- (a heart: one hit of a bass drum, cut short. client/HitSfx.near plays it twice, lub-dub)
S("heart", { vol = 0.6, pitch = { 0.98, 1.02 }, range = 100, max = 3, prio = 3, life = 1.2, cut = 0.5, v = {
	{ 9113343286, "Bass Drum Various Hits 3 (SFX)" }, -- PSE
	{ 9113343212, "Bass Drum Various Hits 1 (SFX)" }, -- PSE
} })
S("cine.whomp", { vol = 0.55, pitch = { 0.95, 1.05 }, range = 200, max = 6, v = {
	{ 9119882039, "Synth Whomps 38 (SFX)" }, -- PSE
	{ 9119880580, "Synth Whomps 17 (SFX)" }, -- PSE
} })
S("cine.shimmer", { vol = 0.5, pitch = { 0.98, 1.05 }, range = 200, life = 6, v = {
	{ 9116420445, "Magic Tone Tonal Shimmer Shaking Rattle 1 (SFX)" }, -- PSE
} })
S("cine.gong", { vol = 0.35, pitch = { 0.95, 1.0 }, range = 300, life = 10, v = {
	{ 9114630316, "Gong Hit Resonant Trail 1 (SFX)" }, -- PSE
} })
S("cine.tunnel", { vol = 0.6, pitch = { 1.0, 1.08 }, range = 200, prio = 1, v = {
	{ 15675021174, "Roblox_UI_Loop_Air_Whooshes" }, -- Roblox (loops)
} })
S("cine.whiteout", { vol = 0.7, pitch = { 0.98, 1.02 }, range = 300, prio = 3, life = 8, v = {
	{ 9114364773, "Extended Reverse Suck 8 (SFX)" }, -- PSE
} })
S("cine.zoom", { vol = 0.55, pitch = { 1.0, 1.1 }, range = 200, life = 5, v = {
	{ 9113168250, "Arrow Pass Bys Zooming Past 10 (SFX)" }, -- PSE
} })
S("cine.meteor", { vol = 0.6, pitch = { 0.85, 1.05 }, range = 600, min = 60, max = 6, life = 7, v = {
	{ 12222095, "Rocket whoosh 01.wav" }, -- Roblox
	{ 9114428748, "Fireball Burning Whoosh By 2 (SFX)" }, -- PSE
} })
S("cine.impact", { vol = 0.7, pitch = { 0.85, 1.05 }, range = 600, min = 60, max = 6, life = 5, v = {
	{ "rbxasset://sounds/impact_explosion_03.mp3", "impact_explosion_03.mp3" }, -- built in
} })
S("cine.roar", { vol = 0.85, pitch = { 0.8, 0.9 }, range = 300, min = 30, prio = 3, v = {
	{ 9116302511, "Lion Roar Short Blast Attack Angry Sharp 4 (SFX)" }, -- PSE
} })
S("wind.night", { vol = 0.35, pitch = { 0.95, 1.02 }, range = 400, min = 60, prio = 1, v = {
	{ 9114228774, "Eerie Wind Constant 1 (SFX)" }, -- PSE (loops: the night over the city)
} })
S("car.approach", { vol = 0.6, pitch = { 0.95, 1.05 }, range = 260, min = 20, cut = 3.4, v = {
	{ 9125349932, "2001 Volkswagen Beetle Second Gear Approach  (SFX)" }, -- PSE (cut short: a vehicle pulling up)
} })
S("steps.march", { vol = 0.5, pitch = { 0.92, 1.0 }, range = 120, min = 10, prio = 1, v = {
	{ "rbxasset://sounds/action_footsteps_plastic.mp3", "action_footsteps_plastic.mp3" }, -- built in (loops)
} })

-- ·· footsteps, by what is underfoot (client/AmbientSfx walks them; WorldSfx.step). Short
-- takes on the Foley bus, quiet, pitched a touch up and spread, at most a few at once ··
S("step.hard", { vol = 0.26, pitch = { 1.12, 1.36 }, range = 70, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.45, bus = "foley", v = {
	{ 9114523161, "Foot Stomp 1 (SFX)" }, -- PSE
	{ 9114523351, "Foot Stomp 2 (SFX)" }, -- PSE
	{ 9114523345, "Foot Stomp 3 (SFX)" }, -- PSE
	{ 9114523358, "Foot Stomp 4 (SFX)" }, -- PSE
	{ 9114523636, "Foot Stomp 5 (SFX)" }, -- PSE
	{ 9114523612, "Foot Stomp 6 (SFX)" }, -- PSE
	{ 9114523629, "Foot Stomp 7 (SFX)" }, -- PSE
} })
S("step.metal", { vol = 0.3, pitch = { 1.0, 1.18 }, range = 70, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.5, bus = "foley", v = {
	{ 9118244756, "Robot Footsteps Metal 1 (SFX)" }, -- PSE
	{ 9118243695, "Robot Footsteps Light Bipedal Walking 1 (SFX)" }, -- PSE
	{ 9118243810, "Robot Footsteps Light Bipedal Walking 2 (SFX)" }, -- PSE
	{ 9118243828, "Robot Footsteps Light Bipedal Walking 3 (SFX)" }, -- PSE
} })
S("step.dirt", { vol = 0.3, pitch = { 1.05, 1.3 }, range = 70, min = 6, max = 6, prio = 1, life = 1, bus = "foley", v = {
	{ 9118685374, "Rocks Dirt Impacts In Ground 11 (SFX)" }, -- PSE
	{ 9118685591, "Rocks Dirt Impacts In Ground 12 (SFX)" }, -- PSE
	{ 9118686009, "Rocks Dirt Impacts In Ground 19 (SFX)" }, -- PSE
	{ 9118686212, "Rocks Dirt Impacts In Ground 22 (SFX)" }, -- PSE
	{ 9118686201, "Rocks Dirt Impacts In Ground 23 (SFX)" }, -- PSE
	{ 9118686645, "Rocks Dirt Impacts In Ground 27 (SFX)" }, -- PSE
	{ 9118686853, "Rocks Dirt Impacts In Ground 30 (SFX)" }, -- PSE
	{ 9118687442, "Rocks Dirt Impacts In Ground 41 (SFX)" }, -- PSE
} })
S("step.grass", { vol = 0.28, pitch = { 1.0, 1.25 }, range = 60, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.42, bus = "foley", v = {
	{ 9114517269, "Foliage Movement 3 (SFX)" }, -- PSE
	{ 9114518386, "Foliage Movement 4 (SFX)" }, -- PSE
	{ 9114518233, "Foliage Movement 1 (SFX)" }, -- PSE
	{ 9114517148, "Foliage Drop 5 (SFX)" }, -- PSE
} })
S("step.sand", { vol = 0.3, pitch = { 1.0, 1.25 }, range = 60, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.45, bus = "foley", v = {
	{ 9118768193, "Sand Impacts 5 (SFX)" }, -- PSE
	{ 9118771226, "Sand Slide 7 (SFX)" }, -- PSE
} })
S("step.snow", { vol = 0.3, pitch = { 1.0, 1.25 }, range = 60, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.5, bus = "foley", v = {
	{ 9119310368, "Snowball Hits Lands Semi- Deep Snow 3 (SFX)" }, -- PSE
	{ 9119310649, "Snowball Hits Lands Semi- Deep Snow 6 (SFX)" }, -- PSE
	{ 9119310905, "Snowball Hits Lands Semi- Deep Snow 8 (SFX)" }, -- PSE
} })
S("step.water", { vol = 0.3, pitch = { 1.0, 1.2 }, range = 60, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.42, bus = "foley", v = {
	{ 9117942768, "Puddle Impact Small Footsteps 1 (SFX)" }, -- PSE
	{ 9117943826, "Puddle Impact Small Footsteps 10 (SFX)" }, -- PSE
	{ 9117943981, "Puddle Impact Small Footsteps 11 (SFX)" }, -- PSE
	{ 9117943990, "Puddle Impact Small Footsteps 12 (SFX)" }, -- PSE
	{ 9117944147, "Puddle Impact Small Footsteps 13 (SFX)" }, -- PSE
} })
S("step.wood", { vol = 0.3, pitch = { 1.05, 1.3 }, range = 60, min = 6, max = 6, prio = 1, life = 1.2, cut = 0.4, bus = "foley", v = {
	{ 9120880067, "Wood Grab Muted Thuds 15 (SFX)" }, -- PSE
	{ 9120880314, "Wood Grab Muted Thuds 17 (SFX)" }, -- PSE
	{ 9113314878, "Baseball Shoe Stomp Base Bag 5 (SFX)" }, -- PSE
} })
S("step.giant", { vol = 0.7, pitch = { 0.85, 1.05 }, range = 360, min = 30, max = 4, prio = 2, life = 3, cut = 2.2, bus = "boss", v = {
	{ 9125404769, "Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX)" }, -- PSE
	{ 9125404774, "Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX)" }, -- PSE
	{ 9125404796, "Boomy Footsteps Giant Thumpy Dinosaur Footst (SFX)" }, -- PSE
} })

-- ·· weapon families' own touches (WorldSfx.FAMILY_VOICE layers them on their category) ··
S("metal.clang", { vol = 0.45, pitch = { 0.94, 1.1 }, range = 140, max = 4, life = 3, cut = 1.2, v = {
	{ 9114752064, "Hammer Hits Metal 1 (SFX)" }, -- PSE
	{ 9114752236, "Hammer Hits Metal 3 (SFX)" }, -- PSE
	{ 9116518509, "Metal Bangs 1 (SFX)" }, -- PSE
	{ 9116518524, "Metal Bangs 2 (SFX)" }, -- PSE
	{ 9116519882, "Metal Bangs 10 (SFX)" }, -- PSE
} })
S("wood.smack", { vol = 0.45, pitch = { 0.94, 1.1 }, range = 120, max = 4, life = 2.5, cut = 1, v = {
	{ 9125938423, "Shovel Handle Dull Wooden Smacking Impacts 1 (SFX)" }, -- PSE
	{ 9125938473, "Shovel Handle Dull Wooden Smacking Impacts 1 (SFX)" }, -- PSE
	{ 9125938484, "Shovel Handle Dull Wooden Smacking Impacts 1 (SFX)" }, -- PSE
} })
S("bell.ring", { vol = 0.35, pitch = { 0.96, 1.08 }, range = 160, max = 3, life = 4.5, cut = 2.4, v = {
	{ 9113421646, "Bell Rings 1 (SFX)" }, -- PSE
	{ 9113421863, "Bell Rings 6 (SFX)" }, -- PSE
	{ 9113421870, "Bell Rings 7 (SFX)" }, -- PSE
	{ 9113583605, "Brass Bell Various Rings Long Decays 4 (SFX)" }, -- PSE
} })
S("chain.clink", { vol = 0.4, pitch = { 0.95, 1.12 }, range = 120, max = 4, life = 3, cut = 1, v = {
	{ 9113763820, "Chain Rattles 3 (SFX)" }, -- PSE
} })
S("shield.bang", { vol = 0.5, pitch = { 0.94, 1.08 }, range = 150, max = 4, life = 3, cut = 1.2, v = {
	{ 9119074309, "Shield Impacts 2 (SFX)" }, -- PSE
	{ 9113157070, "Armor Metal 14 (SFX)" }, -- PSE
} })
S("air.flick", { vol = 0.35, pitch = { 1.0, 1.2 }, range = 90, max = 4, life = 2, cut = 0.8, v = {
	{ 9113068331, "Air Fingers Short Swooshing Bursts Sucking 1 (SFX)" }, -- PSE
	{ 9113069868, "Air Fingers Short Swooshing Bursts Sucking 1 (SFX)" }, -- PSE
} })

-- ·· bosses: roars, a giant's weight, the ground giving way (WorldSfx.boss; the Boss bus) ··
S("boss.roar", { vol = 0.9, pitch = { 0.9, 1.04 }, range = 600, min = 50, max = 2, prio = 3, life = 6.5, cut = 4.6, bus = "boss", v = {
	{ 9113987603, "Creature Vocal Giant Crab Monster Roars 1 (SFX)" }, -- PSE
	{ 9113987614, "Creature Vocal Giant Crab Monster Roars 2 (SFX)" }, -- PSE (cut short)
	{ 9113980319, "Creature Mix Giant Crab Monster Roar Growl 1 (SFX)" }, -- PSE
	{ 9113980512, "Creature Mix Giant Crab Monster Roar Growl 2 (SFX)" }, -- PSE
	{ 9113980680, "Creature Mix Giant Crab Monster Roar Growl 5 (SFX)" }, -- PSE (cut short)
} })
S("boss.roar.storm", { vol = 0.85, pitch = { 0.92, 1.04 }, range = 600, min = 50, max = 2, prio = 3, life = 4.5, bus = "boss", v = {
	{ 9120025180, "Thunder With Lion Roar Searing Blast 14 (SFX)" }, -- PSE
	{ 9120025244, "Thunder With Lion Roar Searing Blast 16 (SFX)" }, -- PSE
} })
S("boss.growl", { vol = 0.8, pitch = { 0.86, 1.0 }, range = 420, min = 40, max = 3, prio = 3, life = 3.5, bus = "boss", v = {
	{ 9114628113, "Goliath Vocal Deep Growling Voice 15 (SFX)" }, -- PSE
	{ 9114628321, "Goliath Vocal Deep Growling Voice 17 (SFX)" }, -- PSE
	{ 9114628598, "Goliath Vocal Deep Growling Voice 20 (SFX)" }, -- PSE
} })
S("boss.quake", { vol = 0.85, pitch = { 0.88, 1.02 }, range = 600, min = 50, max = 3, prio = 3, life = 7, cut = 4.5, bus = "boss", v = {
	{ 9114219688, "Earthquake Cracking 2 (SFX)" }, -- PSE
	{ 9114219864, "Earthquake Cracking 3 (SFX)" }, -- PSE
	{ 9114224354, "Earthquake Explosion 1 (SFX)" }, -- PSE
	{ 9114224800, "Earthquake Explosion 2 (SFX)" }, -- PSE
	{ 9114224432, "Earthquake Explosion 3 (SFX)" }, -- PSE
} })
S("boss.debris", { vol = 0.7, pitch = { 0.9, 1.08 }, range = 420, min = 40, max = 4, prio = 2, life = 5, cut = 3.6, bus = "boss", v = {
	{ 9114220841, "Earthquake Debris 1 (SFX)" }, -- PSE
	{ 9114220912, "Earthquake Debris 2 (SFX)" }, -- PSE
	{ 9114220669, "Earthquake Debris 3 (SFX)" }, -- PSE
	{ 9114221035, "Earthquake Debris 4 (SFX)" }, -- PSE
	{ 9118586292, "Rock Debris 1 (SFX)" }, -- PSE (cut short)
} })
S("boss.boom", { vol = 0.85, pitch = { 0.88, 1.02 }, range = 600, min = 50, max = 3, prio = 3, life = 5, bus = "boss", v = {
	{ 9113551995, "Boom Thump Rumble Deep Resonant Impact 1 (SFX)" }, -- PSE
	{ 9113552058, "Boom Thump Rumble Deep Resonant Impact 2 (SFX)" }, -- PSE
} })
S("boss.avalanche", { vol = 0.7, pitch = { 0.9, 1.05 }, range = 500, min = 50, max = 2, prio = 2, life = 8, cut = 5, bus = "boss", v = {
	{ 9113220695, "Avalanche Rolling 1 (SFX)" }, -- PSE
} })
S("boss.crash", { vol = 0.8, pitch = { 0.86, 1.04 }, range = 500, min = 40, max = 3, prio = 3, life = 5.5, bus = "boss", v = {
	{ 9120479801, "Wall Crash 1 (SFX)" }, -- PSE
} })
S("boss.metal", { vol = 0.6, pitch = { 0.85, 1.0 }, range = 500, min = 40, max = 2, prio = 2, life = 5, cut = 3.5, bus = "boss", v = {
	{ 9125668892, "Metal Impact Deep Reverberant Thinking Boomi (SFX)" }, -- PSE (cut short)
} })

-- ·· ambience beds: long loops heard everywhere, on the Ambience bus, outside the voice pool
-- (client/AmbientSfx crossfades at most four by district, time of day, weather, or a dungeon's
-- theme; WorldSfx.bed) ··
-- the city
S("amb.city.day", { vol = 0.4, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112757977, "City Ambience 1 (SFX)" }, -- PSE
	{ 9112758265, "City Ambience 2 (SFX)" }, -- PSE
} })
S("amb.city.night", { vol = 0.4, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112759347, "City Night Ambience 1 (SFX)" }, -- PSE
	{ 9112759541, "City Night Ambience 1 (SFX)" }, -- PSE
	{ 9112759342, "City Night Ambience 2 (SFX)" }, -- PSE
	{ 9112759484, "City Night Ambience 3 (SFX)" }, -- PSE
	{ 9112759548, "City Night Ambience 4 (SFX)" }, -- PSE
} })
S("amb.traffic.far", { vol = 0.35, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112771074, "Distant City Traffic 1 (SFX)" }, -- PSE
	{ 9112771314, "Distant City Traffic 2 (SFX)" }, -- PSE
	{ 9112770809, "Distant City Traffic 3 (SFX)" }, -- PSE
	{ 9112770562, "Distant City Traffic 4 (SFX)" }, -- PSE
} })
S("amb.traffic.near", { vol = 0.3, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112755257, "Chicago Traffic 1 (SFX)" }, -- PSE
	{ 9112755484, "Chicago Traffic 2 (SFX)" }, -- PSE
	{ 9112755537, "Chicago Traffic 3 (SFX)" }, -- PSE
	{ 9112784192, "Freeway Traffic 1 (SFX)" }, -- PSE
} })
S("amb.crowd", { vol = 0.3, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112766532, "Crowd Outdoor 1 (SFX)" }, -- PSE
	{ 9112766533, "Crowd Outdoor 2 (SFX)" }, -- PSE
	{ 9112766543, "Crowd Outdoor 3 (SFX)" }, -- PSE
	{ 9112766370, "Crowd Mumble 1 (SFX)" }, -- PSE
	{ 9112766358, "Crowd Mumble 2 (SFX)" }, -- PSE
} })
S("amb.crowd.busy", { vol = 0.28, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112765591, "Crowd Active 1 (SFX)" }, -- PSE
	{ 9112765812, "Crowd Active 2 (SFX)" }, -- PSE
	{ 9112767169, "Crowd Walla 1 (SFX)" }, -- PSE
	{ 9112767175, "Crowd Walla 2 (SFX)" }, -- PSE
} })
S("amb.harbor.day", { vol = 0.38, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112791870, "Harbor Day Presence 1 (SFX)" }, -- PSE
	{ 9112791882, "Harbor Day Presence 2 (SFX)" }, -- PSE
	{ 9112792108, "Harbor Day Presence 3 (SFX)" }, -- PSE
	{ 9112792112, "Harbor Day Presence 4 (SFX)" }, -- PSE
} })
S("amb.harbor.night", { vol = 0.38, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112792650, "Harbor Night Presence 1 (SFX)" }, -- PSE
	{ 9112792684, "Harbor Night Presence 2 (SFX)" }, -- PSE
	{ 9112792952, "Harbor Night Presence 3 (SFX)" }, -- PSE
} })
S("amb.water.lap", { vol = 0.32, pitch = { 0.97, 1.03 }, bed = true, v = {
	{ 9112791689, "Harbor Constant Water Lap 1 (SFX)" }, -- PSE
	{ 9112791885, "Harbor Constant Water Lap 2 (SFX)" }, -- PSE
} })
S("amb.birds", { vol = 0.3, pitch = { 0.98, 1.04 }, bed = true, v = {
	{ 9112779471, "Field Birds Tweeting 1 (SFX)" }, -- PSE
	{ 9112779493, "Field Birds Tweeting 2 (SFX)" }, -- PSE
	{ 9112750044, "Birds Quiet And Tranquil 1 (SFX)" }, -- PSE
	{ 9112749296, "Birds Quiet And Tranquil 2 (SFX)" }, -- PSE
} })
S("amb.birds.morning", { vol = 0.32, pitch = { 0.98, 1.04 }, bed = true, v = {
	{ 9112831284, "Morning Birds 1 (SFX)" }, -- PSE
	{ 9112831327, "Morning Birds 2 (SFX)" }, -- PSE
} })
S("amb.crickets", { vol = 0.3, pitch = { 0.98, 1.03 }, bed = true, v = {
	{ 9112764546, "Crickets Night 1 (SFX)" }, -- PSE
	{ 9112764558, "Crickets Night 2 (SFX)" }, -- PSE
	{ 9112764573, "Crickets Night 3 (SFX)" }, -- PSE
} })
S("amb.wind", { vol = 0.3, pitch = { 0.96, 1.04 }, bed = true, v = {
	{ 9114057104, "Desert Wind Whistley Light Gusts 1 (SFX)" }, -- PSE
	{ 9114057128, "Desert Wind Whistley Light Gusts 2 (SFX)" }, -- PSE
} })
S("amb.wind.cold", { vol = 0.32, pitch = { 0.95, 1.03 }, bed = true, v = {
	{ 9114228774, "Eerie Wind Constant 1 (SFX)" }, -- PSE
	{ 9114228832, "Eerie Wind Constant 2 (SFX)" }, -- PSE
	{ 9114228928, "Eerie Wind Constant 3 (SFX)" }, -- PSE
} })
S("amb.rain", { vol = 0.42, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112794265, "Heavy Rain 1 (SFX)" }, -- PSE
	{ 9112793875, "Heavy Rain 3 (SFX)" }, -- PSE
} })
S("amb.rain.after", { vol = 0.3, pitch = { 0.98, 1.02 }, bed = true, v = {
	{ 9112739128, "After Rain 1 (SFX)" }, -- PSE
	{ 9112739153, "After Rain 2 (SFX)" }, -- PSE
} })
S("amb.forest", { vol = 0.32, pitch = { 0.98, 1.03 }, bed = true, v = {
	{ 9112781510, "Forest Ambience 1 (SFX)" }, -- PSE
	{ 9112781689, "Forest Ambience 2 (SFX)" }, -- PSE
} })
-- the dungeons
S("amb.cave", { vol = 0.4, pitch = { 0.95, 1.03 }, bed = true, v = {
	{ 9112795295, "Hollow Rumble 1 (SFX)" }, -- PSE
	{ 9112795399, "Hollow Rumble 2 (SFX)" }, -- PSE
	{ 9112795400, "Hollow Rumble 3 (SFX)" }, -- PSE
} })
S("amb.drips", { vol = 0.3, pitch = { 0.95, 1.08 }, bed = true, v = {
	{ 9120505101, "Water Cave Trickle Thin Into Small Puddles 4 (SFX)" }, -- PSE
	{ 9126190860, "Water Drips Into Filled Bowl Cave Water Drop (SFX)" }, -- PSE
	{ 9112902892, "Water Drip Single Drops Into Tin Bucket 6 (SFX)" }, -- PSE
	{ 9112903101, "Water Drip Single Drops Into Tin Bucket 7 (SFX)" }, -- PSE
} })
S("amb.eerie", { vol = 0.34, pitch = { 0.95, 1.03 }, bed = true, v = {
	{ 9112775175, "Eerie Ambience 1 (SFX)" }, -- PSE
	{ 9112775414, "Eerie Ambience 2 (SFX)" }, -- PSE
	{ 9112775375, "Eerie Presence 1 (SFX)" }, -- PSE
	{ 9112775416, "Eerie Presence 2 (SFX)" }, -- PSE
} })
S("amb.choir", { vol = 0.26, pitch = { 0.95, 1.02 }, bed = true, v = {
	{ 9125439864, "Choral Drone Eerie Tones Hollow Reverberant  (SFX)" }, -- PSE
	{ 9125439885, "Choral Drone Eerie Tones Hollow Reverberant  (SFX)" }, -- PSE
} })
S("amb.hum", { vol = 0.3, pitch = { 0.95, 1.03 }, bed = true, v = {
	{ 9125515852, "Eastern Wind Constant Resonant Humming Ambie (SFX)" }, -- PSE
	{ 9125515916, "Eastern Wind Constant Resonant Humming Ambie (SFX)" }, -- PSE
} })
S("amb.desert", { vol = 0.32, pitch = { 0.97, 1.03 }, bed = true, v = {
	{ 9112767683, "Desert Night 1 (SFX)" }, -- PSE
	{ 9112768040, "Desert Night 2 (SFX)" }, -- PSE
} })
S("amb.jungle", { vol = 0.32, pitch = { 0.97, 1.03 }, bed = true, v = {
	{ 9112799237, "Jungle Ambience 1 (SFX)" }, -- PSE
	{ 9112799236, "Jungle Ambience 2 (SFX)" }, -- PSE
	{ 9112799450, "Jungle Ambience 3 (SFX)" }, -- PSE
	{ 9112825808, "Malaysian Forest 1 (SFX)" }, -- PSE
} })
S("amb.swamp", { vol = 0.3, pitch = { 0.96, 1.03 }, bed = true, v = {
	{ 9112881910, "Swamp Insect Swells 2 (SFX)" }, -- PSE
	{ 9112881665, "Swamp Cu Insect Swells 1 (SFX)" }, -- PSE
	{ 9112881664, "Swamp Cu Insect Swells 2 (SFX)" }, -- PSE
	{ 9112881678, "Swamp Cu Insect Swells 3 (SFX)" }, -- PSE
	{ 9112786112, "Frogs And Insects 1 (SFX)" }, -- PSE
	{ 9112786110, "Frogs And Insects 2 (SFX)" }, -- PSE
} })
S("amb.underwater", { vol = 0.36, pitch = { 0.95, 1.02 }, bed = true, v = {
	{ 9112889917, "Underwater Ambience 1 (SFX)" }, -- PSE
	{ 9112889907, "Underwater Ambience 2 (SFX)" }, -- PSE
} })
S("amb.fire", { vol = 0.3, pitch = { 0.92, 1.02 }, bed = true, v = {
	{ 9112780193, "Fireplace Constant Burning Flame 1 (SFX)" }, -- PSE
	{ 9112780438, "Fireplace Constant Burning Flame 2 (SFX)" }, -- PSE
} })
S("amb.lava", { vol = 0.3, pitch = { 0.7, 0.8 }, bed = true, v = {
	{ 9113602975, "Bubble Glugs Large Well Pool Jacuzzi 4 (SFX)" }, -- PSE (slowed: thick, molten)
} })
S("amb.ice", { vol = 0.22, pitch = { 0.95, 1.05 }, bed = true, v = {
	{ 9112796414, "Ice Cracking And Splintering 1 (SFX)" }, -- PSE
	{ 9112796549, "Ice Cracking And Splintering 2 (SFX)" }, -- PSE
} })
S("amb.machine", { vol = 0.26, pitch = { 0.9, 1.0 }, bed = true, v = {
	{ 9119413063, "Spaceship Interior Rocket Engine Constant 1 (SFX)" }, -- PSE
	{ 9119413354, "Spaceship Interior Rocket Engine Constant 1 (SFX)" }, -- PSE
	{ 9125446564, "Command Room Tone Deep Air Conditioning Hum  (SFX)" }, -- PSE
} })
S("amb.thunder", { vol = 0.34, pitch = { 0.95, 1.02 }, bed = true, v = {
	{ 9120018411, "Thunder Distant Rumble 1 (SFX)" }, -- PSE
	{ 9120018421, "Thunder Distant Rumble 2 (SFX)" }, -- PSE
} })
S("amb.space", { vol = 0.3, pitch = { 0.95, 1.02 }, bed = true, v = {
	{ 9119392620, "Space Presence 2 (SFX)" }, -- PSE
} })
S("amb.evil", { vol = 0.26, pitch = { 0.92, 1.0 }, bed = true, v = {
	{ 9114353535, "Evil Drone Eerie 1 (SFX)" }, -- PSE
	{ 9114353539, "Evil Drone Eerie 2 (SFX)" }, -- PSE
} })
S("amb.arena", { vol = 0.3, pitch = { 0.97, 1.03 }, bed = true, v = {
	{ 9112779886, "Fight Crowd Walla 1 (SFX)" }, -- PSE
	{ 9112780027, "Fight Crowd Walla 2 (SFX)" }, -- PSE
	{ 9112780037, "Fight Crowd Walla 3 (SFX)" }, -- PSE
} })
-- one-shots that drift in now and then (a gear turning far off; the rest are the bank's own)
S("amb.gears", { vol = 0.3, pitch = { 0.9, 1.1 }, range = 160, min = 20, max = 2, prio = 1, life = 6, cut = 4, bus = "amb", v = {
	{ 9114766331, "Hand Drill Turning Slowly Gear Movement 1 (SFX)" }, -- PSE
	{ 9114766339, "Hand Drill Turning Slowly Gear Movement 2 (SFX)" }, -- PSE
	{ 9114766459, "Hand Drill Turning Slowly Gear Movement 3 (SFX)" }, -- PSE
} })
-- ·· abilities (client/AbilitySfx): every move's wind-up, release, impact and tail, its weapon
-- art's flourish, the weapon buffs' procs, the combos and the skill bar's blips. Short
-- one-shots (a long recording fades at `cut`), loops for the channels, several takes each ··
-- the wind-ups: a charge in each element, and the risers under the big ones
S("ab.charge", { vol = 0.45, pitch = { 0.95, 1.1 }, range = 110, cut = 2.6, v = {
	{ 9117884922, "Power Up Sweeteners 11 (SFX)" }, -- PSE, 1.2 s
	{ 9117885418, "Power Up Sweeteners 15 (SFX)" }, -- PSE, 1.7 s
	{ 9117887494, "Power Up Sweeteners 6 (SFX)" }, -- PSE, 1.7 s
	{ 9119816546, "Synth Power Up Multi Tone Wind Ups Rise 2 (SFX)" }, -- PSE, 2.7 s
	{ 9119816710, "Synth Power Up Multi Tone Wind Ups Rise 2 (SFX)" }, -- PSE, 2.9 s
	{ 9117297596, "Phasey Synth Power Up High Pitched Rise 3 (SFX)" }, -- PSE, 3.8 s
} })
S("ab.charge.big", { vol = 0.6, pitch = { 0.92, 1.02 }, range = 200, prio = 3, life = 6, v = {
	{ 9125973034, "Spaceship Blast High Pitch Energy Charge Up  (SFX)" }, -- PSE, 2 s
	{ 9125973263, "Spaceship Blast High Pitch Energy Charge Up  (SFX)" }, -- PSE, 2.2 s
	{ 9126102843, "Time Warp Searing Build Up Large Suck Rumble (SFX)" }, -- PSE, 2.9 s
	{ 9120285727, "Tubular Whoosh Suck Explosive Rise Roar 1 (SFX)" }, -- PSE, 3.1 s
	{ 9120286441, "Tubular Whoosh Suck Explosive Rise Roar 3 (SFX)" }, -- PSE, 3.7 s
} })
S("ab.fire.windup", { vol = 0.5, pitch = { 0.92, 1.1 }, range = 120, v = {
	{ 9114463410, "Flame Licks 10 (SFX)" }, -- PSE, 1.9 s
	{ 9114463010, "Flame Licks 5 (SFX)" }, -- PSE, 1.7 s
	{ 9114463219, "Flame Licks 8 (SFX)" }, -- PSE, 1.7 s
	{ 9118591176, "Rocket Amateur Model Ignite Quick Burn 1 (SFX)" }, -- PSE, 1.7 s
} })
S("ab.frost.windup", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 120, cut = 2.2, v = {
	{ 9125611419, "Ice Freeze Large Piece Crackles Liquid Nitro (SFX)" }, -- PSE, 2.5 s
	{ 9114858775, "Ice Cracks 3 (SFX)" }, -- PSE, 7.9 s
	{ 9116420641, "Magic Tone Tonal Shimmer Shaking Rattle 2 (SFX)" }, -- PSE, 4.9 s
} })
S("ab.volt.windup", { vol = 0.5, pitch = { 0.95, 1.12 }, range = 120, cut = 2.2, v = {
	{ 9125980435, "Spaceship Pre Blast Electric Charge Up Buzzy (SFX)" }, -- PSE, 1.4 s
	{ 9125980459, "Spaceship Pre Blast Electric Charge Up Buzzy (SFX)" }, -- PSE, 1.8 s
	{ 9126001417, "Static Squeaky Bursts Sharp Electric Charge  (SFX)" }, -- PSE, 3.8 s
	{ 9119992532, "Tesla Coil 3 (SFX)" }, -- PSE, 1.4 s
} })
S("ab.wind.windup", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 120, cut = 2.4, v = {
	{ 9120767614, "Wind Suck Backwards Swooshing Build Up 1 (SFX)" }, -- PSE, 2.8 s
	{ 9120768064, "Wind Suck Backwards Swooshing Build Up 2 (SFX)" }, -- PSE, 2.1 s
	{ 9120768247, "Wind Suck Backwards Swooshing Build Up 4 (SFX)" }, -- PSE, 2.5 s
	{ 9120183891, "Tone Rise Windy Suck Ripping Funnel Of Air 4 (SFX)" }, -- PSE, 5.2 s
} })
S("ab.earth.windup", { vol = 0.55, pitch = { 0.88, 1.02 }, range = 130, v = {
	{ 9118748998, "Rumble Deep Whomping Swells Light Crackle 2 (SFX)" }, -- PSE, 2.5 s
	{ 9118749296, "Rumble Deep Whomping Swells Light Crackle 6 (SFX)" }, -- PSE, 2.2 s
	{ 9118664646, "Rock Scrape Deep Grinding Impacts 2 (SFX)" }, -- PSE, 1.8 s
	{ 9118664620, "Rock Scrape Deep Grinding Impacts 3 (SFX)" }, -- PSE, 2 s
} })
S("ab.water.windup", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 120, cut = 2.4, v = {
	{ 9125890619, "Rushing Bubbles Churning Water Swell In Out  (SFX)" }, -- PSE, 5.2 s
	{ 9125890982, "Rushing Bubbles Churning Water Swell In Out  (SFX)" }, -- PSE, 5.2 s
	{ 9113604994, "Bubble Swells Underwater Pass Bys Pulsing 3 (SFX)" }, -- PSE, 3.9 s
	{ 9125337823, "Bubbles Big Deep Bloop Swells Slow Pass Bys  (SFX)" }, -- PSE, 4 s
} })
S("ab.holy.windup", { vol = 0.5, pitch = { 0.97, 1.08 }, range = 130, v = {
	{ 9125805383, "Rising Whoosh Hissing Build Up Ascending Swo (SFX)" }, -- PSE, 1.7 s
	{ 9125805390, "Rising Whoosh Hissing Build Up Ascending Swo (SFX)" }, -- PSE, 1.2 s
	{ 9119030632, "Shaft Of Light 2 (SFX)" }, -- PSE, 1.9 s
	{ 9119031439, "Shaft Of Light 4 (SFX)" }, -- PSE, 2.7 s
} })
S("ab.void.windup", { vol = 0.55, pitch = { 0.88, 1.02 }, range = 130, v = {
	{ 9118159031, "Reverse Suck 1 (SFX)" }, -- PSE, 2.1 s
	{ 9118159097, "Reverse Suck 3 (SFX)" }, -- PSE, 1.8 s
	{ 9120747429, "Whooshy Magic Sucks Somewhat Phasey 6 (SFX)" }, -- PSE, 2.4 s
	{ 9120747424, "Whooshy Magic Sucks Somewhat Phasey 7 (SFX)" }, -- PSE, 2.3 s
} })
S("ab.arcane.windup", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 120, cut = 2.4, v = {
	{ 9116408442, "Magic Swirling Tone 1 (SFX)" }, -- PSE, 4.2 s
	{ 9116409128, "Magic Swirling Tone 3 (SFX)" }, -- PSE, 3.6 s
	{ 9126077155, "Synth Suck Reverse Hissy Burst Short Build A (SFX)" }, -- PSE, 3 s
	{ 9126077175, "Synth Suck Reverse Hissy Burst Short Build A (SFX)" }, -- PSE, 2.4 s
} })
S("ab.venom.windup", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 110, v = {
	{ 9119991431, "Termite Sprays Acid Hissing Bursts 1 (SFX)" }, -- PSE, 2.6 s
	{ 9119991609, "Termite Sprays Acid Hissing Bursts 2 (SFX)" }, -- PSE, 3 s
	{ 9120653018, "Wet Suction Tube Goopy Suction 12 (SFX)" }, -- PSE, 2.5 s
	{ 9120652576, "Wet Suction Tube Goopy Suction 6 (SFX)" }, -- PSE, 2.5 s
} })
S("ab.steel.windup", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 110, v = {
	{ 9116197044, "Knife Shing 102 (SFX)" }, -- PSE, 0.9 s
	{ 9116197252, "Knife Shing 202 (SFX)" }, -- PSE, 1.1 s
	{ 9113450908, "Blade On Blade Metal Shing Zuzzy Scrape 11 (SFX)" }, -- PSE, 0.9 s
	{ 9113450682, "Blade On Blade Metal Shing Zuzzy Scrape 9 (SFX)" }, -- PSE, 0.8 s
	{ 9116191964, "Knife Fast Scraping Draws Pull Out 15 (SFX)" }, -- PSE, 0.8 s
} })
S("ab.sonic.windup", { vol = 0.45, pitch = { 0.95, 1.1 }, range = 120, cut = 2.4, v = {
	{ 9126135028, "Tone Rise Spacey Feedback Tones Reverberant  (SFX)" }, -- PSE, 3.4 s
} })
S("ab.life.windup", { vol = 0.45, pitch = { 0.98, 1.1 }, range = 110, cut = 2.4, v = {
	{ 9116395089, "Magic Glows Soft Clusters Of Chiming Hits 4 (SFX)" }, -- PSE, 2.9 s
	{ 9116395179, "Magic Glows Soft Clusters Of Chiming Hits 6 (SFX)" }, -- PSE, 3.8 s
	{ 9125524869, "Electro Bubbles Synthy Spins Ascending Tones (SFX)" }, -- PSE, 1.7 s
} })
-- releases, projectiles and whooshes
S("ab.release", { vol = 0.55, pitch = { 0.95, 1.12 }, range = 140, v = {
	{ 9125645888, "Magic Whooshes Growly Magic Whooshes Airy Gu (SFX)" }, -- PSE, 2.4 s
	{ 9125645907, "Magic Whooshes Growly Magic Whooshes Airy Gu (SFX)" }, -- PSE, 2.6 s
	{ 9125624258, "Layered Rips High End Short Energy Bursts Sp (SFX)" }, -- PSE, 1.3 s
	{ 9125624388, "Layered Rips High End Short Energy Bursts Sp (SFX)" }, -- PSE, 1.1 s
} })
S("ab.release.heavy", { vol = 0.65, pitch = { 0.9, 1.02 }, range = 180, v = {
	{ 9114314786, "Energy Blasts 12 (SFX)" }, -- PSE, 2.7 s
	{ 9114314919, "Energy Blasts 14 (SFX)" }, -- PSE, 3 s
	{ 9114315037, "Energy Blasts 16 (SFX)" }, -- PSE, 2.9 s
	{ 9118879147, "Searing Blast 3 (SFX)" }, -- PSE, 1.9 s
	{ 9118879349, "Searing Blast 7 (SFX)" }, -- PSE, 1.6 s
} })
S("ab.whoosh", { vol = 0.5, pitch = { 0.95, 1.15 }, range = 130, v = {
	{ 9116411491, "Magic Swoosh Fast Zooming Pass Bys 15 (SFX)" }, -- PSE, 2.5 s
	{ 9116414593, "Magic Swoosh Fast Zooming Pass Bys 18 (SFX)" }, -- PSE, 2.5 s
	{ 9116415609, "Magic Swoosh Fast Zooming Pass Bys 28 (SFX)" }, -- PSE, 2.2 s
	{ 9120989040, "Zip Bys Airy Rips 19 (SFX)" }, -- PSE, 0.9 s
	{ 9120995177, "Zip Bys Airy Rips 52 (SFX)" }, -- PSE, 0.9 s
} })
S("ab.whoosh.big", { vol = 0.6, pitch = { 0.9, 1.02 }, range = 170, cut = 2.5, v = {
	{ 9126232408, "Whoosh Phased Fast Sizzling Whomping Pass By (SFX)" }, -- PSE, 4 s
	{ 9126232410, "Whoosh Phased Fast Sizzling Whomping Pass By (SFX)" }, -- PSE, 4.8 s
	{ 9119227893, "Slow Whoosh Beefy Airy Pass By 2 (SFX)" }, -- PSE, 0.7 s
	{ 9119228137, "Slow Whoosh Beefy Airy Pass By 6 (SFX)" }, -- PSE, 0.9 s
} })
-- impacts by weight (light, medium, heavy)
S("ab.hit.light", { vol = 0.5, pitch = { 1.0, 1.15 }, range = 110, max = 6, v = {
	{ 9119062782, "Sharp Punch 12 (SFX)" }, -- PSE, 2.2 s
	{ 9119061383, "Sharp Punch 5 (SFX)" }, -- PSE, 2.8 s
	{ 9119061747, "Sharp Punch 9 (SFX)" }, -- PSE, 2.8 s
	{ 9117970964, "Punch Some Crack 7 (SFX)" }, -- PSE, 2.2 s
} })
S("ab.hit", { vol = 0.6, pitch = { 0.94, 1.08 }, range = 140, max = 6, v = {
	{ 9117969584, "Punch Kit Beefy Hit 1 (SFX)" }, -- PSE, 1.8 s
	{ 9117969990, "Punch Kit Beefy Hit 6 (SFX)" }, -- PSE, 2 s
	{ 9117970227, "Punch Kit Beefy Hit 8 (SFX)" }, -- PSE, 1.9 s
	{ 9113964719, "Cracky Punch 1 (SFX)" }, -- PSE, 1.5 s
	{ 9113965059, "Cracky Punch 10 (SFX)" }, -- PSE, 1.5 s
} })
S("ab.hit.heavy", { vol = 0.75, pitch = { 0.88, 1.0 }, range = 190, v = {
	{ 9125401090, "Boom Impact Deep Distant Thumping Hits Boomi (SFX)" }, -- PSE, 3 s
	{ 9125401225, "Boom Impact Deep Distant Thumping Hits Boomi (SFX)" }, -- PSE, 3 s
	{ 9116907550, "Metal Whomps Deep Pounding Impacts 3 (SFX)" }, -- PSE, 1.1 s
	{ 9116329674, "Low Impacts 1 (SFX)" }, -- PSE, 1.6 s
	{ 9116329922, "Low Impacts 3 (SFX)" }, -- PSE, 1.9 s
	{ 9114036511, "Deep Impacts 7 (SFX)" }, -- PSE, 2.2 s
} })
-- explosions and novas
S("ab.boom", { vol = 0.7, pitch = { 0.92, 1.06 }, range = 200, v = {
	{ 9114362615, "Explosions 1 (SFX)" }, -- PSE, 1.8 s
	{ 9114362774, "Explosions 5 (SFX)" }, -- PSE, 1.7 s
	{ 9114362114, "Explosions 8 (SFX)" }, -- PSE, 2.7 s
	{ 9117982449, "Pyro Explosion 1 (SFX)" }, -- PSE, 2.2 s
} })
S("ab.boom.big", { vol = 0.85, pitch = { 0.88, 1.0 }, range = 300, min = 20, prio = 3, life = 7, v = {
	{ 9117876319, "Power Explosions Big Heavy Searing Boom 1 (SFX)" }, -- PSE, 5.8 s
	{ 9117876774, "Power Explosions Big Heavy Searing Boom 2 (SFX)" }, -- PSE, 6 s
	{ 9126102397, "Time Warp Big Explosion Blast Boom Tonal Tai (SFX)" }, -- PSE, 5.8 s
	{ 9126102402, "Time Warp Big Explosion Blast Boom Tonal Tai (SFX)" }, -- PSE, 5.8 s
} })
S("ab.nova", { vol = 0.65, pitch = { 0.92, 1.08 }, range = 200, v = {
	{ 9120749463, "Wind Burst Alien Vortex Blasts 11 (SFX)" }, -- PSE, 2.1 s
	{ 9120749305, "Wind Burst Alien Vortex Blasts 6 (SFX)" }, -- PSE, 2.2 s
	{ 9120749464, "Wind Burst Alien Vortex Blasts 9 (SFX)" }, -- PSE, 2.7 s
	{ 9125577210, "Giant Air Blast Low Bursts Pound Many Versio (SFX)" }, -- PSE, 2.5 s
	{ 9125577249, "Giant Air Blast Low Bursts Pound Many Versio (SFX)" }, -- PSE, 2.5 s
} })
-- beams and channels: the beam's start, then a loop in its element for as long as it lasts
S("ab.beam.start", { vol = 0.6, pitch = { 0.95, 1.08 }, range = 170, v = {
	{ 9114118855, "Disintegrator Beam Blast 201 (SFX)" }, -- PSE, 3.7 s
	{ 9114119082, "Disintegrator Beam Blast 302 (SFX)" }, -- PSE, 2.7 s
	{ 9116235720, "Laser Cannon 1307 (SFX)" }, -- PSE, 2 s
	{ 9116233551, "Laser Cannon 703 (SFX)" }, -- PSE, 2 s
} })
S("ab.beam.fire", { vol = 0.4, pitch = { 0.95, 1.05 }, range = 140, prio = 1, v = {
	{ 9112780462, "Fireplace Constant Burning Flame 4 (SFX)" }, -- PSE, 42.8 s
	{ 9118748093, "Rumble Constant Roar Energy Building 2 (SFX)" }, -- PSE, 35.2 s
} })
S("ab.beam.volt", { vol = 0.35, pitch = { 0.95, 1.05 }, range = 140, prio = 1, v = {
	{ 9125516672, "Electrical Zap Room Constant Sparking Arcing (SFX)" }, -- PSE, 27 s
	{ 9125566550, "Force Field Constant Sci Fi Electrical Arcin (SFX)" }, -- PSE, 27 s
} })
S("ab.beam.holy", { vol = 0.35, pitch = { 0.98, 1.04 }, range = 140, prio = 1, v = {
	{ 9125605298, "Heavenly Tone Constant Glowing Glassy Ringin (SFX)" }, -- PSE, 36 s
	{ 9113122478, "Angel Presence Cymbal Drone 3 (SFX)" }, -- PSE, 36 s
} })
S("ab.beam.void", { vol = 0.4, pitch = { 0.95, 1.02 }, range = 140, prio = 1, v = {
	{ 9116389698, "Magic Glow Constant Deep Fluttering Purr 2 (SFX)" }, -- PSE, 36.9 s
	{ 9116328633, "Low Drone Pulsing Tone Continuous 2 (SFX)" }, -- PSE, 38.4 s
} })
S("ab.beam.arcane", { vol = 0.35, pitch = { 0.97, 1.05 }, range = 140, prio = 1, v = {
	{ 9116392199, "Magic Glow Constant Swirling Tones 2 (SFX)" }, -- PSE, 36 s
	{ 9116392411, "Magic Glow Constant Swirling Tones 4 (SFX)" }, -- PSE, 36 s
} })
S("ab.beam.water", { vol = 0.4, pitch = { 0.95, 1.05 }, range = 140, prio = 1, v = {
	{ 9114437912, "Fire Hose Constant Water Rushing 1 (SFX)" }, -- PSE, 27 s
} })
S("ab.beam.wind", { vol = 0.4, pitch = { 0.95, 1.05 }, range = 140, prio = 1, v = {
	{ 9116385461, "Magic Flight Constant Fast Airy Swooshing 1 (SFX)" }, -- PSE, 36 s
	{ 9116385460, "Magic Flight Constant Fast Airy Swooshing 2 (SFX)" }, -- PSE, 36 s
} })
S("ab.beam.frost", { vol = 0.35, pitch = { 0.97, 1.05 }, range = 140, prio = 1, v = {
	{ 9125674797, "Metallic Glow Constant Shimmering Glassy Rat (SFX)" }, -- PSE, 34.4 s
	{ 9116390952, "Magic Glow Constant Distant Ringing Chimes 2 (SFX)" }, -- PSE, 28.4 s
} })
S("ab.beam.earth", { vol = 0.4, pitch = { 0.95, 1.02 }, range = 140, prio = 1, v = {
	{ 9125875511, "Rock Rumble Constant Scraping Movement Rolli (SFX)" }, -- PSE, 34 s
} })
S("ab.beam.energy", { vol = 0.35, pitch = { 0.97, 1.05 }, range = 140, prio = 1, v = {
	{ 9117405934, "Plasma Flow Constant Sci Fi 2 (SFX)" }, -- PSE, 32.6 s
	{ 9119807693, "Synthesized Tones Energy Hum Undulating 2 (SFX)" }, -- PSE, 34 s
} })
S("ab.ward.loop", { vol = 0.3, pitch = { 0.97, 1.05 }, range = 110, prio = 1, v = {
	{ 9116386340, "Magic Force Field Constant 1 (SFX)" }, -- PSE, 27 s
	{ 9116386364, "Magic Force Field Constant 2 (SFX)" }, -- PSE, 39.3 s
} })
-- buffs, heals and shields
S("ab.buff", { vol = 0.5, pitch = { 0.97, 1.1 }, range = 120, cut = 2.5, v = {
	{ 9116422021, "Magic Transformation 14 (SFX)" }, -- PSE, 1.6 s
	{ 9116423272, "Magic Transformation 27 (SFX)" }, -- PSE, 1.6 s
	{ 9116424751, "Magic Transformation 42 (SFX)" }, -- PSE, 1.7 s
	{ 9116426727, "Magic Transformation Oscillating Flutter 2 (SFX)" }, -- PSE, 3.2 s
} })
S("ab.heal", { vol = 0.5, pitch = { 0.98, 1.08 }, range = 120, cut = 3, v = {
	{ 9126072697, "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)" }, -- PSE, 2.8 s
	{ 9126072698, "Synth Sparkle Tone High Pitch Bell Tone Ding (SFX)" }, -- PSE, 2.3 s
	{ 9113122880, "Angel Sparkle 5 (SFX)" }, -- PSE, 4.4 s
} })
S("ab.shield", { vol = 0.55, pitch = { 0.95, 1.08 }, range = 130, cut = 2.5, v = {
	{ 9125643524, "Magic Tone Sharp Synthesized Ringing Bursts  (SFX)" }, -- PSE, 2.2 s
	{ 9125643566, "Magic Tone Sharp Synthesized Ringing Bursts  (SFX)" }, -- PSE, 3 s
	{ 9114621053, "Glowing Start And Stop Fluttery Bys 1 (SFX)" }, -- PSE, 3.3 s
	{ 9114622474, "Glowing Start And Stop Fluttery Bys 2 (SFX)" }, -- PSE, 2.1 s
} })
-- dashes and teleports
S("ab.dash", { vol = 0.55, pitch = { 0.97, 1.12 }, range = 120, v = {
	{ 9114374050, "Fast Pass By Airy Whooshes Windy 10 (SFX)" }, -- PSE, 1.8 s
	{ 9114373678, "Fast Pass By Airy Whooshes Windy 4 (SFX)" }, -- PSE, 1.1 s
	{ 9120704978, "Whooshes Fast Wipes Quick Airy Slices 3 (SFX)" }, -- PSE, 0.5 s
	{ 9114890978, "Jump Swish 1 (SFX)" }, -- PSE, 1.2 s
	{ 9114890995, "Jump Swish 2 (SFX)" }, -- PSE, 1.3 s
} })
S("ab.teleport", { vol = 0.55, pitch = { 0.97, 1.1 }, range = 130, cut = 2.5, v = {
	{ 9125634964, "Magical Exit Sparkling Pass Bys Clinking Chi (SFX)" }, -- PSE, 4.2 s
	{ 9125635005, "Magical Exit Sparkling Pass Bys Clinking Chi (SFX)" }, -- PSE, 4.9 s
	{ 9125647528, "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)" }, -- PSE, 1.1 s
	{ 9125647857, "Magic Zoom Up Sharp Tubular Whoosh Fast Hiss (SFX)" }, -- PSE, 0.7 s
	{ 9120436665, "Vision Transition 2 (SFX)" }, -- PSE, 3 s
} })
-- slams and ground cracks
S("ab.slam", { vol = 0.8, pitch = { 0.88, 1.02 }, range = 220, v = {
	{ 9119602547, "Statue Drop 1 (SFX)" }, -- PSE, 2.5 s
	{ 9119602723, "Statue Drop 4 (SFX)" }, -- PSE, 2.3 s
	{ 9119186658, "Slab Drop Debris 4 (SFX)" }, -- PSE, 1.9 s
	{ 9114664889, "Grounder Hard Impact Ground 1 (SFX)" }, -- PSE, 2.1 s
	{ 9125893684, "Sandy Whoosh Impact Big Earth Crumble Groan  (SFX)" }, -- PSE, 3.9 s
} })
S("ab.crack", { vol = 0.7, pitch = { 0.9, 1.06 }, range = 180, v = {
	{ 9119049816, "Shale Break Low End Crackling Rock 2 (SFX)" }, -- PSE, 2.7 s
	{ 9119050770, "Shale Break Low End Crackling Rock 5 (SFX)" }, -- PSE, 1.5 s
	{ 9119050232, "Shale Break Low End Crackling Rock 8 (SFX)" }, -- PSE, 1.4 s
	{ 9118585294, "Rock Cracks Big Boulder Hits 5 (SFX)" }, -- PSE, 2.3 s
	{ 9118585691, "Rock Cracks Big Boulder Hits 9 (SFX)" }, -- PSE, 1.7 s
} })
S("ab.debris", { vol = 0.55, pitch = { 0.92, 1.05 }, range = 160, life = 6, v = {
	{ 9114221908, "Earthquake Debris Rock Bursts Scattering 2 (SFX)" }, -- PSE, 5.7 s
	{ 9114222042, "Earthquake Debris Rock Bursts Scattering 4 (SFX)" }, -- PSE, 6.9 s
	{ 9125884515, "Rocks Tumble Falling Down Cliff Grit Scatter (SFX)" }, -- PSE, 2.2 s
} })
-- an ultimate's cinematic stinger, and the bass drop under an S-rank's landing (kept level:
-- the group's compressor holds it, and AbilitySfx plays it at most once a second)
S("ab.ult.stinger", { vol = 0.6, pitch = { 0.98, 1.02 }, range = 400, min = 40, prio = 3, life = 8, v = {
	{ 9120052909, "Time Breach Sting 1 (SFX)" }, -- PSE, 3.2 s
	{ 9120052976, "Time Breach Sting 2 (SFX)" }, -- PSE, 5.7 s
	{ 9114023924, "Cymbal Sting 3 (SFX)" }, -- PSE, 4.9 s
	{ 9114630450, "Gong Hit Resonant Trail 3 (SFX)" }, -- PSE, 6.1 s
} })
S("ab.bassdrop", { vol = 0.55, pitch = { 0.97, 1.03 }, range = 400, min = 40, prio = 3, life = 6, v = {
	{ 9119661508, "Sub Boom Slapback Element 2 (SFX)" }, -- PSE, 4.7 s
	{ 9126009541, "Subwoofer Impact Deep Rumbling Pops Booming  (SFX)" }, -- PSE, 1.7 s
	{ 9126009582, "Subwoofer Impact Deep Rumbling Pops Booming  (SFX)" }, -- PSE, 1.8 s
	{ 9113552058, "Boom Thump Rumble Deep Resonant Impact 2 (SFX)" }, -- PSE, 3.7 s
} })
S("ab.drop.sweep", { vol = 0.45, pitch = { 0.97, 1.03 }, range = 300, min = 30, life = 6, v = {
	{ 9126222100, "White Noise To Rumble Descending Synth Burst (SFX)" }, -- PSE, 3.8 s
	{ 9126223636, "White Noise To Rumble Descending Synth Burst (SFX)" }, -- PSE, 3.7 s
} })
-- a weapon art's flourish, by family group (WorldSfx.weaponCategory)
S("ab.flourish.blade", { vol = 0.55, pitch = { 0.97, 1.12 }, range = 120, v = {
	{ 9119750538, "Sword Whip 102 (SFX)" }, -- PSE, 2 s
	{ 9119751451, "Sword Whip 401 (SFX)" }, -- PSE, 1.7 s
	{ 9119751891, "Sword Whip 601 (SFX)" }, -- PSE, 2 s
	{ 9119691818, "Swish Brass Rod Airy Sharp Sword 3 (SFX)" }, -- PSE, 1.7 s
} })
S("ab.flourish.heavy", { vol = 0.65, pitch = { 0.85, 0.98 }, range = 150, v = {
	{ 9117034922, "Mrtwister Huge Beefy Swishes Whipping By 13 (SFX)" }, -- PSE, 2.5 s
	{ 9125959352, "Slowed Whip Swishes Whomping Airy Whoosh Bys (SFX)" }, -- PSE, 2 s
	{ 9119226670, "Slow Whoosh Airy Rumble Slicing Spinning 1 (SFX)" }, -- PSE, 2.2 s
} })
S("ab.flourish.spin", { vol = 0.55, pitch = { 0.95, 1.1 }, range = 120, cut = 2.2, v = {
	{ 9120297631, "Twirl Swishes Quick Bursts Spin 2 (SFX)" }, -- PSE, 3.4 s
	{ 9120297624, "Twirl Swishes Quick Bursts Spin 4 (SFX)" }, -- PSE, 3.2 s
	{ 9119705704, "Swish Spin 1 (SFX)" }, -- PSE, 2.4 s
	{ 9113942270, "Cord Swishes Singles Fast Many Versions 9 (SFX)" }, -- PSE, 2.2 s
} })
S("ab.flourish.pole", { vol = 0.55, pitch = { 0.92, 1.06 }, range = 120, v = {
	{ 9125495498, "Dowel Swish Bamboo Thick Midrange Leg Kicks  (SFX)" }, -- PSE, 1.2 s
	{ 9125495923, "Dowel Swish Bamboo Thick Midrange Leg Kicks  (SFX)" }, -- PSE, 1.6 s
	{ 9114162879, "Dowel Swishes Thick Single And Multiple 7 (SFX)" }, -- PSE, 1.3 s
} })
S("ab.flourish.bow", { vol = 0.5, pitch = { 0.97, 1.1 }, range = 130, cut = 2.5, v = {
	{ 9113167812, "Arrow Pass Bys Zooming Past 1 (SFX)" }, -- PSE, 3.2 s
	{ 9113168252, "Arrow Pass Bys Zooming Past 8 (SFX)" }, -- PSE, 3.7 s
	{ 9125478990, "Crossbow Movement Slide For Pulling Bow Back (SFX)" }, -- PSE, 1.9 s
} })
S("ab.flourish.knife", { vol = 0.5, pitch = { 1.0, 1.15 }, range = 110, v = {
	{ 9113648250, "Butterfly Knife 402 (SFX)" }, -- PSE, 1.8 s
	{ 9113647616, "Butterfly Knife 503 (SFX)" }, -- PSE, 1.1 s
	{ 9113648535, "Butterfly Knife 801 (SFX)" }, -- PSE, 1.8 s
	{ 9118035341, "Rake Whooshes Fast Slightly Whistling 3 (SFX)" }, -- PSE, 2.8 s
} })
S("ab.flourish.chain", { vol = 0.5, pitch = { 0.95, 1.1 }, range = 120, v = {
	{ 9118720518, "Rope Swirl Quickly Spinning In Circles 2 (SFX)" }, -- PSE, 2.6 s
	{ 9118723633, "Rope Zuzz Twirl Flap 3 (SFX)" }, -- PSE, 2.8 s
	{ 9125412075, "Buggy Whip Individual Swishes Various Versio (SFX)" }, -- PSE, 0.7 s
	{ 9125412096, "Buggy Whip Individual Swishes Various Versio (SFX)" }, -- PSE, 0.7 s
} })
S("ab.flourish.magic", { vol = 0.5, pitch = { 0.97, 1.1 }, range = 120, v = {
	{ 9116399935, "Magic Movement Airy Whips Swooshes 22 (SFX)" }, -- PSE, 1.6 s
	{ 9116402330, "Magic Movement Airy Whips Swooshes 57 (SFX)" }, -- PSE, 1.2 s
	{ 9125646705, "Magic Whooshes Pass Bys Metallic Shimmering  (SFX)" }, -- PSE, 1.9 s
} })
S("ab.flourish.bell", { vol = 0.4, pitch = { 0.97, 1.08 }, range = 130, cut = 2.5, v = {
	{ 9113804401, "Church Bell Soft Clanking Hits 2 (SFX)" }, -- PSE, 4.9 s
	{ 9113583408, "Brass Bell Various Rings Long Decays 1 (SFX)" }, -- PSE, 5.7 s
} })
S("ab.flourish.fist", { vol = 0.55, pitch = { 0.97, 1.12 }, range = 110, v = {
	{ 9126046512, "Synth Air Whoosh Cheesy Karate Style Swishes (SFX)" }, -- PSE, 1.9 s
	{ 9126047581, "Synth Air Whoosh Cheesy Karate Style Swishes (SFX)" }, -- PSE, 0.4 s
	{ 9114456620, "Fist Hit Palm 2 (SFX)" }, -- PSE, 0.7 s
	{ 9114457142, "Fist Hit Palm 7 (SFX)" }, -- PSE, 0.6 s
} })
S("ab.flourish.shield", { vol = 0.6, pitch = { 0.95, 1.05 }, range = 130, v = {
	{ 9119072379, "Shield Baton 1 (SFX)" }, -- PSE, 1.9 s
	{ 9119072674, "Shield Clang As Hit Metal Sword Hubcap 2 (SFX)" }, -- PSE, 1.3 s
} })
-- the weapon buffs' procs (Hunter/WeaponBuffs): chain, burst, mark, echo, lifesteal, ward, execute, finisher
S("ab.proc.chain", { vol = 0.5, pitch = { 0.97, 1.15 }, range = 140, max = 6, v = {
	{ 9113147430, "Arc Zaps Phasey Short Bursts 1 (SFX)" }, -- PSE, 1.2 s
	{ 9113147515, "Arc Zaps Phasey Short Bursts 2 (SFX)" }, -- PSE, 1.1 s
	{ 9113148134, "Arc Zaps Phasey Short Bursts 3 (SFX)" }, -- PSE, 1.3 s
	{ 9117071740, "Neon Zaps Metallic Arcs Zaps 4 (SFX)" }, -- PSE, 1.7 s
	{ 9114277623, "Electric Zaps 8 (SFX)" }, -- PSE, 2 s
} })
S("ab.proc.burst", { vol = 0.6, pitch = { 0.95, 1.1 }, range = 170, v = {
	{ 9114315422, "Energy Burst Growl 11 (SFX)" }, -- PSE, 2.3 s
	{ 9114315242, "Energy Burst Growl 6 (SFX)" }, -- PSE, 2.3 s
	{ 9114315271, "Energy Burst Growl 8 (SFX)" }, -- PSE, 2.7 s
	{ 9116384799, "Magic Burst 2 (SFX)" }, -- PSE, 1.8 s
	{ 9116384762, "Magic Burst 4 (SFX)" }, -- PSE, 2.7 s
} })
S("ab.proc.mark", { vol = 0.5, pitch = { 1.0, 1.12 }, range = 120, v = {
	{ 9119669295, "Suction Pop 2 (SFX)" }, -- PSE, 0.6 s
	{ 9119669065, "Suction Pop 4 (SFX)" }, -- PSE, 0.5 s
	{ 9119669618, "Suction Pop 6 (SFX)" }, -- PSE, 0.5 s
	{ 9126076030, "Synth Sparkle Tone High Pitch Tone Burst Pin (SFX)" }, -- PSE, 0.9 s
} })
S("ab.proc.mark.set", { vol = 0.35, pitch = { 1.0, 1.1 }, range = 100, v = {
	{ 9125530551, "Electronic Blips Sharp Crystalline Beeps Gat (SFX)" }, -- PSE, 0.8 s
	{ 9125530685, "Electronic Blips Sharp Crystalline Beeps Gat (SFX)" }, -- PSE, 0.8 s
} })
S("ab.proc.echo", { vol = 0.5, pitch = { 0.95, 1.08 }, range = 140, cut = 2.4, v = {
	{ 9119382909, "Sonic Echo 1 (SFX)" }, -- PSE, 4.9 s
	{ 9119383012, "Sonic Echo 2 (SFX)" }, -- PSE, 4.9 s
	{ 9116418234, "Magic Tone Falling Shimmer Flanged 1 (SFX)" }, -- PSE, 4.5 s
	{ 9116418039, "Magic Tone Falling Shimmer Flanged 4 (SFX)" }, -- PSE, 4.5 s
} })
S("ab.proc.drain", { vol = 0.5, pitch = { 0.97, 1.1 }, range = 120, cut = 2.0, v = {
	{ 9120737051, "Whoosh Suction 12 (SFX)" }, -- PSE, 3.6 s
	{ 9120736622, "Whoosh Suction 7 (SFX)" }, -- PSE, 4 s
	{ 9118808233, "Sci Fi Reverse Suck Close 1 (SFX)" }, -- PSE, 2.3 s
	{ 9118159435, "Reverse Suck 3 (SFX)" }, -- PSE, 1.7 s
} })
S("ab.proc.ward", { vol = 0.55, pitch = { 0.97, 1.08 }, range = 130, cut = 2.5, v = {
	{ 9119073615, "Shield Impacts 13 (SFX)" }, -- PSE, 0.3 s
	{ 9119074134, "Shield Impacts 19 (SFX)" }, -- PSE, 0.2 s
	{ 9119073083, "Shield Impacts 5 (SFX)" }, -- PSE, 0.2 s
	{ 9114631069, "Gong Whoosh 3 (SFX)" }, -- PSE, 3.5 s
} })
S("ab.proc.execute", { vol = 0.7, pitch = { 0.92, 1.04 }, range = 180, prio = 3, v = {
	{ 9114559395, "Gavel Hits Big Impacts Reverberant 3 (SFX)" }, -- PSE, 0.7 s
	{ 9114559389, "Gavel Hits Big Impacts Reverberant 5 (SFX)" }, -- PSE, 0.8 s
	{ 9126067191, "Synth Lightning Crack Sharp Some Rolling Tai (SFX)" }, -- PSE, 2.4 s
	{ 9126067243, "Synth Lightning Crack Sharp Some Rolling Tai (SFX)" }, -- PSE, 2.4 s
} })
S("ab.proc.finisher", { vol = 0.6, pitch = { 0.95, 1.08 }, range = 160, cut = 2.5, v = {
	{ 9119854246, "Synth Whip Crack Whoosh Layer Crack 9 (SFX)" }, -- PSE, 3.9 s
	{ 9114158270, "Doppler Whooshes Crackly Airy Bursts 1 (SFX)" }, -- PSE, 2.5 s
	{ 9114157695, "Doppler Whooshes Crackly Airy Bursts 2 (SFX)" }, -- PSE, 2.3 s
	{ 9126229267, "Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)" }, -- PSE, 0.7 s
} })
-- the combos between moves: shatter (frozen + lightning), spread (burning + wind), launch, aerial
S("ab.combo.shatter", { vol = 0.7, pitch = { 0.95, 1.1 }, range = 180, prio = 3, v = {
	{ 9114856016, "Ice Block Drop To Concrete Shatter 2 (SFX)" }, -- PSE, 2.5 s
	{ 9114855872, "Ice Block Drop To Concrete Shatter 4 (SFX)" }, -- PSE, 2.6 s
	{ 9114856543, "Ice Block Drop To Concrete Shatter 7 (SFX)" }, -- PSE, 2.5 s
	{ 9125610574, "Ice Break Small Pieces Break Fall To Concret (SFX)" }, -- PSE, 3 s
} })
S("ab.combo.spread", { vol = 0.6, pitch = { 0.95, 1.1 }, range = 170, cut = 3, v = {
	{ 9125615451, "Kerosene Explosion Whooshing Poofs Crackling (SFX)" }, -- PSE, 1.3 s
	{ 9125616655, "Kerosene Explosion Whooshing Poofs Crackling (SFX)" }, -- PSE, 1.3 s
	{ 9114554766, "Gas Fire Explosion 4 (SFX)" }, -- PSE, 4.9 s
	{ 9114428863, "Fireball Pass By 2 (SFX)" }, -- PSE, 4.1 s
} })
S("ab.launch", { vol = 0.6, pitch = { 0.95, 1.08 }, range = 150, cut = 2.5, v = {
	{ 17283613561, "Catapult Launch" }, -- Roblox, 4 s
	{ 9113077894, "Air Whoosh High End Ascending Short 1 (SFX)" }, -- PSE, 2.9 s
	{ 9113078189, "Air Whoosh High End Ascending Short 3 (SFX)" }, -- PSE, 3.8 s
	{ 9120734010, "Whoosh Rising Swish Airy Various Pitches 2 (SFX)" }, -- PSE, 2 s
} })
S("ab.aerial", { vol = 0.75, pitch = { 0.9, 1.02 }, range = 200, prio = 3, cut = 3, v = {
	{ 9120734590, "Whoosh Slam 4 (SFX)" }, -- PSE, 5 s
	{ 9126234246, "Whoosh Slam Whoosh Bys Doppler Various Versi (SFX)" }, -- PSE, 2.6 s
} })
-- the skill bar: a move ready again, not enough mana (heard everywhere, quietly)
S("ab.ui.ready", { vol = 0.35, pitch = { 1.0, 1.0 }, range = 60, prio = 3, max = 2, v = {
	{ 15675085146, "Roblox_UI_Indicator" }, -- Roblox, 3 s
	{ 17208361335, "Roblox GUI - Notification High" }, -- Roblox, 2 s
} })
S("ab.ui.ready.chime", { vol = 0.3, pitch = { 1.0, 1.05 }, range = 60, prio = 3, max = 2, v = {
	{ 9119802022, "Synth Chime Single Synth Tone 2 (SFX)" }, -- PSE, 1.7 s
	{ 9119802009, "Synth Chime Single Synth Tone 3 (SFX)" }, -- PSE, 1.6 s
} })
S("ab.ui.nomana", { vol = 0.35, pitch = { 1.0, 1.0 }, range = 60, prio = 3, max = 2, v = {
	{ 17208353912, "Roblox GUI - Negative" }, -- Roblox, 0 s
	{ 15675062723, "Roblox_UI_Whistle_Low" }, -- Roblox, 0 s
} })
S("ab.ui.fizzle", { vol = 0.3, pitch = { 0.95, 1.05 }, range = 60, prio = 3, max = 2, v = {
	{ 9119542050, "Squelch Beep Futuristic Synth Beep 11 (SFX)" }, -- PSE, 0.4 s
	{ 9119540859, "Squelch Beep Futuristic Synth Beep 8 (SFX)" }, -- PSE, 0.4 s
	{ 9117870863, "Power Down 4 (SFX)" }, -- PSE, 1.5 s
} })
WorldSfx.SOUNDS = SOUNDS

-- ── cues: what each call plays (layers of sounds) ───────────────────────────
-- a layer: { "sound", vol?, pitch?, delay?, chance? }  (vol and pitch multiply the sound's own)
local CUES: { [string]: any } = {}
WorldSfx.CUES = CUES
local function C(name: string, layers: any)
	CUES[name] = layers
end
-- (what cutscenes sound like: its own file)
local CAST: any = {} -- (what a scene plays for a chime, a sparkle or a beep: its last table)
pcall(function()
	CAST = require(script.Parent:WaitForChild("FilmBank"))(S, C) or CAST
end)
WorldSfx.CAST = CAST

-- ·· weapons: a category per family (Hunter/Weapons.FAMILIES); unknown families fall back by
-- their swing style (fx), then their class, then a word in their name ··
WorldSfx.WEAPON_CATEGORY = {
	sword = "blade", katana = "blade", odachi = "blade", twinswords = "blade", dagger = "blade", daggers = "blade",
	greatsword = "heavy", cleaver = "heavy", scythe = "heavy", axe = "heavy", axes = "heavy", greataxe = "heavy",
	halberd = "heavy", glaive = "heavy",
	spear = "thrust", trident = "thrust", lance = "thrust", rapier = "thrust", sai = "thrust",
	warhammer = "blunt", hammer = "blunt", mace = "blunt", flail = "blunt",
	bow = "bow", longbow = "bow", crossbow = "crossbow", arbalest = "crossbow",
	javelin = "thrown", kunai = "thrown", chakram = "thrown",
	whip = "chain", chainblade = "chain", kusarigama = "chain",
	staff = "staff", wand = "staff", orb = "staff", crystal = "staff", tome = "staff", codex = "staff", tablet = "staff",
	warfan = "fan",
	censer = "holy", thurible = "holy", bell = "holy", rod = "holy", scepter = "holy", crescent = "holy",
	gauntlets = "fist", claws = "claw", katar = "claw",
	shield = "shield", buckler = "shield", towershield = "shield",
}
local STYLE_CATEGORY = {
	slash = "blade", smash = "blunt", thrust = "thrust", shot = "bow", throw = "thrown", spell = "staff",
	gust = "fan", heal = "holy", punch = "fist", lash = "chain", bash = "shield",
}
local CLASS_CATEGORY = { fighter = "blade", tanker = "shield", assassin = "blade", ranger = "bow", mage = "staff", healer = "holy" }
local WORD_CATEGORY = { -- (in order: the first word found in an unknown family's id decides)
	{ "crossbow", "crossbow" }, { "bow", "bow" }, { "shield", "shield" }, { "hammer", "blunt" }, { "mace", "blunt" },
	{ "maul", "blunt" }, { "club", "blunt" }, { "axe", "heavy" }, { "great", "heavy" }, { "scythe", "heavy" },
	{ "spear", "thrust" }, { "lance", "thrust" }, { "pike", "thrust" }, { "rapier", "thrust" }, { "whip", "chain" },
	{ "chain", "chain" }, { "knife", "thrown" }, { "star", "thrown" }, { "staff", "staff" }, { "wand", "staff" },
	{ "orb", "staff" }, { "book", "staff" }, { "fan", "fan" }, { "bell", "holy" }, { "lantern", "holy" },
	{ "fist", "fist" }, { "glove", "fist" }, { "claw", "claw" }, { "blade", "blade" }, { "sword", "blade" },
}
WorldSfx.WEAPON_CATEGORIES = { "blade", "heavy", "thrust", "blunt", "bow", "crossbow", "thrown", "chain", "staff", "fan", "holy", "fist", "claw", "shield" }
WorldSfx.WEAPON_EVENTS = { "swing", "hit", "equip", "crit" }

C("weapon.blade.swing", { { "blade.swish" }, { "thrust.swish", 0.3, 1.1, 0, 0.4 } })
C("weapon.blade.hit", { { "blade.hit" }, { "blade.swish", 0.25, 1.25, 0, 0.5 } })
C("weapon.blade.equip", { { "blade.draw" } })
C("weapon.heavy.swing", { { "heavy.whoosh" }, { "blade.swish", 0.35, 0.8 } })
C("weapon.heavy.hit", { { "heavy.hit" }, { "blunt.hit", 0.45, 0.85, 0.01 }, { "earth.crack", 0.25, 1, 0.02, 0.5 } })
C("weapon.heavy.equip", { { "blade.draw", 0.9, 0.82 }, { "armor.rattle", 0.6 } })
C("weapon.thrust.swing", { { "thrust.swish" } })
C("weapon.thrust.hit", { { "thrust.hit" }, { "blade.hit", 0.35, 1.2, 0, 0.6 } })
C("weapon.thrust.equip", { { "equip.gear" }, { "armor.rattle", 0.5, 1.1 } })
C("weapon.blunt.swing", { { "blunt.whoosh" } })
C("weapon.blunt.hit", { { "blunt.hit" }, { "earth.crack", 0.3, 1.05, 0.01, 0.4 } })
C("weapon.blunt.equip", { { "equip.gear", 1, 0.9 }, { "armor.rattle", 0.7, 0.9 } })
C("weapon.bow.swing", { { "bow.draw", 0.8 }, { "bow.release", 1, 1, 0.07 } })
C("weapon.bow.hit", { { "arrow.hit" } })
C("weapon.bow.equip", { { "bow.draw", 0.7, 1.1 } })
C("weapon.crossbow.swing", { { "crossbow.fire" }, { "bow.release", 0.5, 1.15, 0.03 } })
C("weapon.crossbow.hit", { { "bolt.hit" } })
C("weapon.crossbow.equip", { { "equip.gear" }, { "crossbow.fire", 0.25, 1.3 } })
C("weapon.thrown.swing", { { "thrown.whoosh" } })
C("weapon.thrown.hit", { { "knife.hit" } })
C("weapon.thrown.equip", { { "equip.gear", 1, 1.1 } })
C("weapon.chain.swing", { { "whip.crack" }, { "chain.rattle", 0.7 } })
C("weapon.chain.hit", { { "whip.hit" } })
C("weapon.chain.equip", { { "chain.rattle" } })
C("weapon.staff.swing", { { "spell.whoosh" } })
C("weapon.staff.hit", { { "spell.hit" } })
C("weapon.staff.equip", { { "arcane.morph", 0.6 }, { "equip.gear", 0.6 } })
C("weapon.fan.swing", { { "wind.burst", 0.8 }, { "spell.whoosh", 0.35, 1.1 } })
C("weapon.fan.hit", { { "wind.burst", 0.6, 1.15 } })
C("weapon.fan.equip", { { "spell.whoosh", 0.6 } })
C("weapon.holy.swing", { { "bell.chime" }, { "spell.whoosh", 0.3, 1.1 } })
C("weapon.holy.hit", { { "bell.hit" }, { "holy.chime", 0.35, 1.1 } })
C("weapon.holy.equip", { { "bell.chime", 0.8, 1.1 } })
C("weapon.fist.swing", { { "fist.whoosh" } })
C("weapon.fist.hit", { { "fist.hit" } })
C("weapon.fist.equip", { { "equip.gear" }, { "armor.rattle", 0.5 } })
C("weapon.claw.swing", { { "fist.whoosh", 1, 1.15 }, { "blade.swish", 0.5, 1.25 } })
C("weapon.claw.hit", { { "blade.hit", 0.8, 1.2 }, { "fist.hit", 0.5, 1.1 } })
C("weapon.claw.equip", { { "blade.draw", 0.7, 1.25 } })
C("weapon.shield.swing", { { "fist.whoosh", 1, 0.82 }, { "armor.rattle", 0.5 } })
C("weapon.shield.hit", { { "shield.hit" } })
C("weapon.shield.equip", { { "armor.rattle" }, { "shield.hit", 0.3, 1.1 } })

-- ·· every weapon family's own voice, on top of its category: `p` its pitch (a dagger rings
-- higher than a greatsword), `cat` a category of its own (else WEAPON_CATEGORY / its style),
-- `sw` and `hit` one or two more layers (a flail's chain, a warhammer's clang, a staff's wood,
-- a bell's ring). A crit takes the hit's layers too. Every Hunter/Weapons family is here
-- (tests/sfx_check), so no two weapons of a kind sound quite the same ··
local FAMILY_VOICE: { [string]: any } = {
	-- blades
	sword = { p = 1, hit = { { "metal.clang", 0.12, 1.35, 0, 0.5 } } },
	katana = { p = 1.08, sw = { { "air.flick", 0.35, 1.15 } }, hit = { { "blade.swish", 0.2, 1.4 } } },
	odachi = { p = 0.9, sw = { { "heavy.whoosh", 0.35, 1.05 } } },
	twinswords = { p = 1.04, sw = { { "blade.swish", 0.55, 1.15, 0.07 } }, hit = { { "blade.hit", 0.4, 1.12, 0.06 } } },
	dagger = { p = 1.18, sw = { { "air.flick", 0.4, 1.3 } } },
	daggers = { p = 1.14, sw = { { "blade.swish", 0.5, 1.3, 0.06 } }, hit = { { "knife.hit", 0.4, 1.2, 0.05 } } },
	falchion = { p = 0.96, hit = { { "shield.bang", 0.2, 1.3 } } },
	hookswords = { p = 1.02, cat = "blade", sw = { { "chain.clink", 0.25, 1.35 } } },
	sickles = { p = 1.12, cat = "claw", sw = { { "blade.swish", 0.45, 1.25, 0.05 } } },
	tanto = { p = 1.2, cat = "thrust", hit = { { "knife.hit", 0.35, 1.25 } } },
	karambit = { p = 1.26, cat = "claw", sw = { { "air.flick", 0.4, 1.4 } } },
	spellblade = { p = 1, cat = "blade", sw = { { "arcane.shimmer", 0.25, 1.2 } }, hit = { { "spell.hit", 0.35, 1.1 } } },
	-- heavy cleaves
	greatsword = { p = 0.86, hit = { { "metal.clang", 0.25, 0.8 } } },
	cleaver = { p = 0.95, hit = { { "wood.smack", 0.35, 0.9 } } },
	scythe = { p = 0.92, sw = { { "wind.burst", 0.3, 0.9 } } },
	axe = { p = 0.98, hit = { { "wood.smack", 0.4, 0.82 } } },
	axes = { p = 1.03, sw = { { "heavy.whoosh", 0.5, 1.12, 0.08 } } },
	greataxe = { p = 0.84, cat = "heavy", hit = { { "earth.crack", 0.35, 0.9 } } },
	halberd = { p = 0.9, hit = { { "thrust.hit", 0.35, 0.95 } } },
	glaive = { p = 0.94, sw = { { "thrust.swish", 0.4, 0.95 } } },
	bardiche = { p = 0.88, cat = "heavy", hit = { { "metal.clang", 0.25, 0.75 } } },
	-- thrusts
	spear = { p = 1 },
	trident = { p = 0.95, hit = { { "thrust.hit", 0.4, 1.15, 0.03 } } },
	lance = { p = 0.88, hit = { { "heavy.hit", 0.35, 0.9 } } },
	rapier = { p = 1.15, sw = { { "air.flick", 0.35, 1.3 } } },
	sai = { p = 1.1, hit = { { "metal.clang", 0.18, 1.4 } } },
	shieldspear = { p = 0.95, cat = "thrust", hit = { { "shield.bang", 0.3, 1 } } },
	javelin = { p = 0.9, sw = { { "thrust.swish", 0.4, 0.9 } } },
	-- blunt
	warhammer = { p = 0.85, hit = { { "metal.clang", 0.45, 0.8 } } },
	hammer = { p = 0.95, hit = { { "metal.clang", 0.4, 1 } } },
	mace = { p = 1, hit = { { "metal.clang", 0.35, 1.1 } } },
	flail = { p = 1, sw = { { "chain.clink", 0.5, 1 } }, hit = { { "metal.clang", 0.3, 1.05 } } },
	warclub = { p = 0.9, cat = "blunt", hit = { { "wood.smack", 0.6, 0.8 } } },
	warpick = { p = 1.05, cat = "blunt", hit = { { "metal.clang", 0.3, 1.25 }, { "thrust.hit", 0.3, 1 } } },
	tonfa = { p = 1.05, cat = "fist", hit = { { "wood.smack", 0.5, 1.15 } } },
	-- bows and crossbows
	bow = { p = 1 },
	longbow = { p = 0.9, sw = { { "bow.draw", 0.3, 0.85 } } },
	recurve = { p = 1.06, sw = { { "bow.release", 0.3, 1.2, 0.04 } } },
	compound = { p = 1.1, sw = { { "crossbow.fire", 0.2, 1.4, 0.05 } } },
	handbows = { p = 1.25, cat = "crossbow", sw = { { "crossbow.fire", 0.4, 1.3, 0.09 } } },
	crossbow = { p = 1 },
	arbalest = { p = 0.85, sw = { { "equip.gear", 0.4, 0.8 } } },
	blowgun = { p = 1.3, cat = "thrown", sw = { { "air.flick", 0.6, 1.5 } }, hit = { { "venom.squish", 0.2, 1.3 } } },
	-- thrown
	kunai = { p = 1.2 },
	chakram = { p = 1.05, sw = { { "blade.swish", 0.4, 1.4 } }, hit = { { "metal.clang", 0.15, 1.5 } } },
	shuriken = { p = 1.3, sw = { { "air.flick", 0.4, 1.5 } } },
	sling = { p = 0.95, hit = { { "blunt.hit", 0.4, 1.2 } } },
	boomerang = { p = 1, sw = { { "wind.burst", 0.3, 1.2 }, { "thrown.whoosh", 0.5, 0.95, 0.35 } } },
	throwingaxes = { p = 0.95, hit = { { "wood.smack", 0.3, 1 } } },
	bolas = { p = 1, sw = { { "chain.clink", 0.4, 1.2 } }, hit = { { "blunt.hit", 0.3, 1.2 } } },
	-- chains
	whip = { p = 1 },
	chainblade = { p = 0.95, sw = { { "chain.clink", 0.4, 0.95 } } },
	kusarigama = { p = 1.05, hit = { { "blade.hit", 0.35, 1.2 } } },
	-- staves, wands, books and the rest a mage holds
	staff = { p = 0.95, hit = { { "wood.smack", 0.35, 1 } } },
	wand = { p = 1.25 },
	orb = { p = 1, sw = { { "arcane.shimmer", 0.35, 1 } } },
	crystal = { p = 1.15, hit = { { "frost.shatter", 0.2, 1.4 } } },
	tome = { p = 1, sw = { { "arcane.morph", 0.3, 1.1 } } },
	codex = { p = 0.94, sw = { { "arcane.rise", 0.25, 0.95 } } },
	tablet = { p = 0.9, hit = { { "earth.scrape", 0.25, 1.3 } } },
	hourglass = { p = 1.1, sw = { { "arcane.rise", 0.3, 1.2 } } },
	prism = { p = 1.2, hit = { { "holy.ding", 0.3, 1.3 } } },
	quill = { p = 1.3, sw = { { "air.flick", 0.35, 1.4 } } },
	runestones = { p = 0.92, hit = { { "earth.crack", 0.25, 1.3 } } },
	twinorbs = { p = 1.08, sw = { { "spell.whoosh", 0.5, 1.15, 0.06 } } },
	runegauntlet = { p = 0.95, cat = "fist", hit = { { "arcane.burst", 0.3, 1.1 } } },
	-- fans
	warfan = { p = 1 },
	featherfan = { p = 1.15, cat = "fan", sw = { { "flier.flap", 0.3, 1.3 } } },
	-- holy things a healer swings
	censer = { p = 1, sw = { { "chain.clink", 0.25, 1.2 } }, hit = { { "bell.ring", 0.3, 1.2 } } },
	thurible = { p = 0.92, sw = { { "chain.clink", 0.35, 1 } } },
	bell = { p = 1, hit = { { "bell.ring", 0.5, 1 } } },
	rod = { p = 1.05 },
	scepter = { p = 0.95, hit = { { "holy.ding", 0.3, 1 } } },
	crescent = { p = 1.1, sw = { { "blade.swish", 0.4, 1.2 } } },
	beads = { p = 1.2, sw = { { "chain.clink", 0.25, 1.5 } } },
	lotus = { p = 1.15, hit = { { "heal.sparkle", 0.3, 1.1 } } },
	sundisc = { p = 1, hit = { { "holy.swell", 0.3, 1.1 } } },
	vessel = { p = 0.95, hit = { { "water.bubble", 0.3, 1.1 } } },
	dewwand = { p = 1.2, hit = { { "water.splash", 0.25, 1.3 } } },
	harp = { p = 1.1, sw = { { "bell.chime", 0.4, 1.3 } } },
	mirror = { p = 1.25, hit = { { "frost.shatter", 0.15, 1.6 } } },
	parasol = { p = 1.15, cat = "shield", sw = { { "wind.burst", 0.3, 1.3 } } },
	-- fists and claws
	gauntlets = { p = 0.95, hit = { { "metal.clang", 0.25, 1.2 } } },
	claws = { p = 1.1 },
	katar = { p = 1.05, hit = { { "thrust.hit", 0.3, 1.1 } } },
	-- shields
	shield = { p = 1, hit = { { "shield.bang", 0.5, 1 } } },
	buckler = { p = 1.15, hit = { { "shield.bang", 0.4, 1.2 } } },
	towershield = { p = 0.85, hit = { { "shield.bang", 0.5, 0.8 } } },
	roundshield = { p = 1, cat = "shield", hit = { { "wood.smack", 0.4, 1 } } },
	spikeshield = { p = 0.95, cat = "shield", hit = { { "thrust.hit", 0.35, 1 } } },
}
WorldSfx.FAMILY_VOICE = FAMILY_VOICE

-- ·· magic: every element has the nine shapes (missing ones fall back: see SHAPE_FALLBACK) ··
WorldSfx.ELEMENTS = { "fire", "frost", "lightning", "wind", "earth", "water", "holy", "void", "venom", "arcane", "healing", "sonic", "physical", "grave" }
WorldSfx.SHAPES = { "charge", "cast", "projectile", "impact", "explosion", "nova", "beam", "buff", "heal" }
local ELEMENT_ALIAS = {
	ice = "frost", cold = "frost", electric = "lightning", thunder = "lightning", storm = "lightning",
	air = "wind", rock = "earth", stone = "earth", light = "holy", radiant = "holy", shadow = "void",
	dark = "void", poison = "venom", acid = "venom", mana = "arcane", none = "arcane", magic = "arcane",
	life = "healing", heal = "healing", nature = "healing", sound = "sonic", steel = "physical",
}
WorldSfx.ELEMENT_ALIAS = ELEMENT_ALIAS
-- every SkillFx shape (Abilities.SHAPES) onto the nine, plus a few kinds of their own
local SHAPE_ALIAS = {
	gather = "charge", channel = "charge", release = "cast",
	volley = "projectile", bolt = "projectile", missile = "projectile",
	wave = "beam", lance = "beam", chain = "beam", ray = "beam",
	spikes = "impact", strike = "impact", pillar = "impact", smite = "impact", hit = "impact",
	meteor = "explosion", implode = "explosion", eruption = "explosion", blast = "explosion",
	shockwave = "nova", cone = "nova", burst = "nova",
	rain = "zone", field = "zone", storm = "zone", orbit = "zone",
	wall = "shield", dome = "shield", ward = "shield",
	aura = "buff", haste = "buff",
	motes = "heal", renew = "heal", cleanse = "heal",
	dash = "move", leap = "move", blink = "move",
	construct = "summon",
}
WorldSfx.SHAPE_ALIAS = SHAPE_ALIAS
local SHAPE_FALLBACK = {
	charge = "cast", cast = "impact", projectile = "cast", impact = "cast", explosion = "impact",
	nova = "explosion", beam = "projectile", buff = "cast", heal = "buff",
}
local MAGIC: { [string]: { [string]: any } } = {
	fire = {
		charge = { { "fire.whoosh", 0.6, 0.85 }, { "fire.sizzle", 0.5 } },
		cast = { { "fire.whoosh" } },
		projectile = { { "fire.ball" } },
		impact = { { "fire.burst" }, { "fire.sizzle", 0.4, 1, 0.05, 0.6 } },
		explosion = { { "fire.explode" }, { "fire.burst", 0.5, 0.85, 0.02 } },
		nova = { { "fire.whoosh", 0.9, 0.8 }, { "fire.explode", 0.7, 1.05, 0.05 } },
		beam = { { "fire.whoosh", 1, 0.9 }, { "fire.ball", 0.5, 1.1 } },
		buff = { { "fire.whoosh", 0.6, 1.1 }, { "buff.up", 0.6 } },
		heal = { { "fire.sizzle", 0.4, 1.2 }, { "heal.sparkle", 0.8 } },
	},
	frost = {
		charge = { { "frost.crackle", 0.8 } },
		cast = { { "frost.chill", 0.8 }, { "spell.whoosh", 0.5, 1.1 } },
		projectile = { { "spell.whoosh", 0.9, 0.95 }, { "frost.crackle", 0.4, 1.2 } },
		impact = { { "frost.shatter" } },
		explosion = { { "frost.shatter", 1, 0.9 }, { "frost.cracks", 0.7, 1, 0.05 } },
		nova = { { "frost.chill" }, { "frost.cracks", 0.8, 1, 0.1 } },
		beam = { { "frost.chill", 0.9 }, { "frost.crackle", 0.5 } },
		buff = { { "frost.crackle", 0.6, 1.2 }, { "buff.up", 0.6 } },
		heal = { { "frost.chill", 0.4, 1.2 }, { "heal.sparkle", 0.8 } },
	},
	lightning = {
		charge = { { "volt.static" } },
		cast = { { "volt.zap" } },
		projectile = { { "volt.whoosh" }, { "volt.zap", 0.4, 1.2 } },
		impact = { { "volt.burst" } },
		explosion = { { "volt.crack" }, { "thunder", 0.7, 1.05, 0.08 } },
		nova = { { "volt.burst", 1, 0.9 }, { "volt.arc", 0.6 } },
		beam = { { "volt.arc" }, { "volt.zap", 0.6 } },
		buff = { { "volt.static", 0.7, 1.2 }, { "buff.up", 0.6 } },
		heal = { { "volt.static", 0.3, 1.3 }, { "heal.sparkle", 0.8 } },
	},
	wind = {
		charge = { { "wind.suck" } },
		cast = { { "wind.burst" } },
		projectile = { { "wind.burst", 0.8, 1.1 }, { "move.whoosh", 0.5 } },
		impact = { { "wind.burst", 1, 0.95 } },
		explosion = { { "wind.big" } },
		nova = { { "wind.big", 0.9, 1.05 } },
		beam = { { "wind.burst", 1, 0.9 }, { "wind.suck", 0.4, 1.2 } },
		buff = { { "move.whoosh", 0.7 }, { "buff.up", 0.6 } },
		heal = { { "wind.suck", 0.4, 1.2 }, { "heal.sparkle", 0.8 } },
	},
	earth = {
		charge = { { "earth.rumble" } },
		cast = { { "earth.scrape" } },
		projectile = { { "heavy.whoosh", 0.8, 0.8 }, { "earth.rumble", 0.4 } },
		impact = { { "earth.crack" } },
		explosion = { { "earth.burst" }, { "earth.crack", 0.5, 0.9, 0.04 } },
		nova = { { "earth.quake" } },
		beam = { { "earth.scrape" }, { "earth.crack", 0.6, 1, 0.08 } },
		buff = { { "earth.rumble", 0.7 }, { "buff.up", 0.6, 0.9 } },
		heal = { { "earth.rumble", 0.3 }, { "heal.sparkle", 0.8 } },
	},
	water = {
		charge = { { "water.bubble" } },
		cast = { { "water.burst" } },
		projectile = { { "water.bubble", 0.8, 0.9 }, { "spell.whoosh", 0.5 } },
		impact = { { "water.splash" } },
		explosion = { { "water.boom" }, { "water.splash", 0.6, 0.9, 0.05 } },
		nova = { { "water.boom", 0.9 }, { "water.flow", 0.5 } },
		beam = { { "water.flow" }, { "water.burst", 0.5 } },
		buff = { { "water.bubble", 0.7, 1.2 }, { "buff.up", 0.6 } },
		heal = { { "water.flow", 0.5, 1.1 }, { "heal.sparkle" } },
	},
	holy = {
		charge = { { "holy.rise" } },
		cast = { { "holy.chime" } },
		projectile = { { "arcane.shimmer", 0.9, 1.1 }, { "holy.ding", 0.4 } },
		impact = { { "holy.ding" }, { "holy.chime", 0.4, 1.1 } },
		explosion = { { "holy.swell" }, { "holy.ding", 0.6, 0.9 } },
		nova = { { "holy.swell", 0.8 }, { "holy.chime", 0.6 } },
		beam = { { "holy.rise", 0.8 }, { "holy.ding", 0.5, 1, 0.1 } },
		buff = { { "holy.chime", 0.8 }, { "buff.up", 0.6 } },
		heal = { { "holy.chime" }, { "heal.sparkle", 0.8 }, { "holy.choir", 0.35, 1, 0.1 } },
	},
	void = {
		charge = { { "void.suck" }, { "void.whisper", 0.5 } },
		cast = { { "void.reverse" } },
		projectile = { { "void.reverse", 0.9, 0.9 }, { "spell.whoosh", 0.4, 0.8 } },
		impact = { { "void.boom" } },
		explosion = { { "void.blast" } },
		nova = { { "void.suck", 0.8, 0.85 }, { "void.blast", 0.8, 1.05, 0.2 } },
		beam = { { "void.reverse" }, { "arcane.beam", 0.6, 0.8 } },
		buff = { { "void.whisper", 0.6 }, { "buff.up", 0.5, 0.85 } },
		heal = { { "void.suck", 0.3, 1.3 }, { "heal.sparkle", 0.7 } },
	},
	venom = {
		charge = { { "venom.bubble" } },
		cast = { { "venom.spray" } },
		projectile = { { "venom.spray", 0.7, 1.15 }, { "spell.whoosh", 0.4 } },
		impact = { { "venom.squish" }, { "venom.bubble", 0.4, 1, 0.05 } },
		explosion = { { "venom.spray" }, { "venom.squish", 0.8, 0.85, 0.04 } },
		nova = { { "venom.spray", 1, 0.85 }, { "venom.bubble", 0.6 } },
		beam = { { "venom.spray" } },
		buff = { { "venom.bubble", 0.7 }, { "buff.up", 0.5 } },
		heal = { { "venom.bubble", 0.4, 1.2 }, { "heal.sparkle", 0.8 } },
	},
	arcane = {
		charge = { { "arcane.rise" } },
		cast = { { "arcane.burst" } },
		projectile = { { "arcane.shimmer" } },
		impact = { { "arcane.burst", 1, 1.05 }, { "magic.poof", 0.4 } },
		explosion = { { "arcane.blast" }, { "arcane.burst", 0.5, 0.85 } },
		nova = { { "arcane.blast", 0.9 }, { "arcane.morph", 0.5 } },
		beam = { { "arcane.beam" } },
		buff = { { "arcane.morph" }, { "buff.up", 0.6 } },
		heal = { { "arcane.morph", 0.5, 1.1 }, { "heal.sparkle", 0.8 } },
	},
	healing = {
		charge = { { "holy.rise", 0.6, 1.1 } },
		cast = { { "bell.chime" } },
		projectile = { { "arcane.shimmer", 0.8, 1.15 } },
		impact = { { "heal.fall" } },
		explosion = { { "heal.sparkle" }, { "holy.chime", 0.6 } },
		nova = { { "heal.sparkle" }, { "heal.aura", 0.7 } },
		beam = { { "arcane.shimmer", 0.8, 1.1 }, { "holy.ding", 0.4 } },
		buff = { { "heal.aura" }, { "buff.up", 0.5, 1.1 } },
		heal = { { "heal.sparkle" }, { "heal.fall", 0.6, 1.05, 0.15 } },
	},
	sonic = { -- (the sound school): air thumps and ringing bells
		charge = { { "bell.chime", 0.6, 0.8 } },
		cast = { { "air.pound", 0.8, 1.1 }, { "bell.hit", 0.4, 0.8 } },
		projectile = { { "air.pound", 0.6, 1.25 }, { "move.whoosh", 0.4 } },
		impact = { { "air.pound" }, { "bell.hit", 0.5, 0.7 } },
		explosion = { { "air.pound", 1, 0.85 }, { "wind.big", 0.5 } },
		nova = { { "air.pound", 1, 0.9 }, { "bell.chime", 0.5, 0.75 } },
		beam = { { "arcane.beam", 0.8, 1.2 }, { "bell.hit", 0.4 } },
		buff = { { "bell.chime" }, { "buff.up", 0.5 } },
		heal = { { "bell.chime", 0.6, 1.15 }, { "heal.sparkle", 0.7 } },
	},
	grave = { -- (earth turned over, old bones in it, somebody breathing out)
		charge = { { "void.whisper", 0.7, 1.1 }, { "earth.crack", 0.35, 1.2 } },
		cast = { { "ghost.exhale", 0.7 }, { "armor.rattle", 0.3, 1.35 } },
		projectile = { { "thrown.whoosh", 0.7 }, { "ghost.exhale", 0.4, 1.2 } },
		impact = { { "earth.crack", 0.8, 1.25 }, { "armor.rattle", 0.35, 1.4, 0.04 } },
		explosion = { { "earth.crack", 1, 0.95 }, { "void.boom", 0.4, 1.15 } },
		nova = { { "earth.crack", 0.9, 1.05 }, { "ghost.exhale", 0.6, 0.85, 0.08 } },
		beam = { { "void.reverse", 0.7, 1.2 }, { "ghost.exhale", 0.5 } },
		buff = { { "ghost.exhale", 0.5, 1.15 }, { "buff.up", 0.5, 0.9 } },
		heal = { { "ghost.exhale", 0.5, 1.3 }, { "heal.sparkle", 0.7, 0.9 } },
	},
	physical = { -- (steel: the arts of the blade, spear, fist and shield)
		charge = { { "blade.draw", 0.6 } },
		cast = { { "blade.swish" } },
		projectile = { { "thrown.whoosh" } },
		impact = { { "blade.hit" } },
		explosion = { { "heavy.hit" }, { "earth.crack", 0.6 } },
		nova = { { "heavy.whoosh" }, { "air.pound", 0.7 } },
		beam = { { "thrust.swish" }, { "thrust.hit", 0.5, 1, 0.1 } },
		buff = { { "armor.rattle" }, { "buff.up", 0.6 } },
		heal = { { "heal.fall", 0.6 } },
	},
}
WorldSfx.MAGIC = MAGIC
-- kinds of move that sound alike whatever the element (the element's own layer is added on top)
local MAGIC_KIND: { [string]: any } = {
	zone = { { "@nova", 0.6 }, { "@charge", 0.4 } },
	shield = { { "air.pound", 0.5, 1.1 }, { "@buff" } },
	move = { { "move.whoosh" }, { "@cast", 0.4 } },
	summon = { { "@charge" }, { "arcane.morph", 0.6 }, { "@impact", 0.6, 1, 0.3 } },
	taunt = { { "air.pound" }, { "shield.hit", 0.6, 0.95 } },
	curse = { { "void.whisper", 0.6 }, { "@cast" } },
	slash = { { "blade.swish" }, { "@impact", 0.45 } },
	tick = { { "@impact", 0.5 } },
}

-- ·· monsters ··
WorldSfx.MONSTER_FAMILIES = { "goblinoid", "orc", "elf", "dwarf", "giant", "beast", "insect", "spider", "reptile", "undead", "demon", "golem", "elemental", "slime", "flier", "dragon", "plant", "aquatic", "default" }
WorldSfx.MONSTER_EVENTS = { "aggro", "attack", "hurt", "death" }
local MONSTER: { [string]: { [string]: any } } = {
	goblinoid = {
		aggro = { { "goblin.growl" } }, attack = { { "goblin.stutter" } }, hurt = { { "goblin.hurt" } },
		death = { { "goblin.croak", 0.9, 1.08 } },
	},
	orc = {
		aggro = { { "orc.growl" } }, attack = { { "orc.attack" }, { "heavy.whoosh", 0.35, 0.9, 0.05 } },
		hurt = { { "orc.groan" } }, death = { { "orc.groan", 1, 0.82 }, { "orc.growl", 0.4, 0.72, 0.12 } },
	},
	elf = {
		aggro = { { "humanoid.hiss", 0.9, 1.15 } }, attack = { { "humanoid.grunt", 1, 1.15 }, { "spell.whoosh", 0.4, 1.1 } },
		hurt = { { "humanoid.hurt", 1, 1.15 } }, death = { { "ghost.exhale", 0.6, 1.2 }, { "heal.fall", 0.4, 0.9, 0.1 } },
	},
	dwarf = {
		aggro = { { "humanoid.grunt", 1, 0.85 } }, attack = { { "humanoid.grunt", 1, 0.88 }, { "blunt.whoosh", 0.45 } },
		hurt = { { "humanoid.hurt", 1, 0.85 } }, death = { { "orc.groan", 0.7, 1.15 }, { "armor.rattle", 0.6, 0.9, 0.1 } },
	},
	giant = {
		aggro = { { "giant.voice" }, { "giant.step", 0.6, 1, 0.1 } },
		attack = { { "giant.voice", 0.7, 1.05 }, { "heavy.whoosh", 0.6, 0.7 }, { "giant.step", 0.8, 1, 0.15 } },
		hurt = { { "orc.attack", 0.9, 0.72 } },
		death = { { "giant.voice", 1, 0.85 }, { "cine.boom", 0.6, 1, 0.45 }, { "earth.burst", 0.4, 1, 0.5 } },
		step = { { "giant.step" } },
	},
	beast = {
		aggro = { { "beast.growl" } }, attack = { { "beast.attack" } }, hurt = { { "beast.hurt" } }, death = { { "beast.die" } },
	},
	insect = {
		aggro = { { "insect.buzz" } }, attack = { { "insect.munch" }, { "insect.click", 0.6 } },
		hurt = { { "insect.hurt" }, { "insect.click", 0.5, 1.1 } },
		death = { { "insect.click", 0.8, 0.8 }, { "slime.splat", 0.4 }, { "insect.hurt", 0.6, 0.75, 0.05 } },
	},
	spider = {
		aggro = { { "spider.hiss" } }, attack = { { "spider.attack" } }, hurt = { { "spider.hurt" } },
		death = { { "spider.screech", 1, 0.88 } },
	},
	reptile = {
		aggro = { { "reptile.hiss" } }, attack = { { "reptile.attack" } }, hurt = { { "reptile.hurt", 0.8 } },
		death = { { "reptile.die" } },
	},
	undead = {
		aggro = { { "undead.whisper" } }, attack = { { "undead.attack" }, { "void.reverse", 0.4 } },
		hurt = { { "undead.wail", 0.7 } }, death = { { "ghost.exhale" }, { "void.suck", 0.5, 1, 0.1 } },
	},
	demon = {
		aggro = { { "demon.growl" }, { "void.whisper", 0.4 } }, attack = { { "demon.blast" }, { "demon.growl", 0.5 } },
		hurt = { { "demon.voice" } }, death = { { "demon.die" }, { "void.boom", 0.5, 1, 0.1 } },
	},
	golem = {
		aggro = { { "golem.roar" }, { "golem.grind", 0.6 } }, attack = { { "golem.smash" }, { "earth.crack", 0.5, 0.9, 0.03 } },
		hurt = { { "golem.crack" } }, death = { { "golem.crumble" }, { "cine.boom", 0.45, 1.05, 0.2 } },
		step = { { "giant.step", 0.7, 0.9 }, { "golem.grind", 0.3 } },
	},
	elemental = { -- (an elemental also gets its element's magic on top: opts.element)
		aggro = { { "elemental.presence" } }, attack = { { "arcane.burst", 0.6, 0.9 } }, hurt = { { "magic.poof" } },
		death = { { "arcane.blast", 0.8 }, { "heal.fall", 0.4, 0.8, 0.2 } },
	},
	slime = {
		aggro = { { "slime.squelch", 1, 0.9 } }, attack = { { "slime.squelch" }, { "slime.splat", 0.6 } },
		hurt = { { "slime.squelch", 0.9, 1.2 } }, death = { { "slime.goo" }, { "slime.splat", 0.8, 0.9, 0.05 } },
	},
	flier = {
		aggro = { { "flier.screech" } }, attack = { { "flier.flap" }, { "flier.screech", 0.5, 1.1 } },
		hurt = { { "flier.hurt" } }, death = { { "flier.hurt", 1, 0.8 }, { "flier.flap", 0.5, 0.9 } },
		step = { { "flier.flap", 0.6 } },
	},
	dragon = {
		aggro = { { "dragon.roar" } }, attack = { { "dragon.growl" }, { "heavy.whoosh", 0.5, 0.6 } },
		hurt = { { "dragon.wail", 0.8, 1.1 } }, death = { { "dragon.wail", 1, 0.85 }, { "cine.boom", 0.6, 1, 0.6 } },
		step = { { "dragon.step" } },
	},
	plant = {
		aggro = { { "plant.rustle" } }, attack = { { "plant.creak" }, { "whip.crack", 0.5, 0.8 } },
		hurt = { { "plant.snap" } }, death = { { "plant.splinter" }, { "plant.rustle", 0.5, 0.9, 0.1 } },
	},
	aquatic = {
		aggro = { { "aquatic.whale" } }, attack = { { "aquatic.hiss" }, { "water.splash", 0.6 } },
		hurt = { { "aquatic.water" } }, death = { { "aquatic.whale", 1, 0.8 }, { "water.splash", 0.6, 0.9, 0.1 } },
	},
	default = {
		aggro = { { "monster.growl" } }, attack = { { "monster.vocal" } }, hurt = { { "monster.growl", 0.9, 1.15 } },
		death = { { "monster.die" } },
	},
}
WorldSfx.MONSTER = MONSTER
local MONSTER_EVENT_ALIAS = { spot = "aggro", notice = "aggro", roar = "aggro", strike = "attack", swing = "attack", hit = "hurt", die = "death", dead = "death", kill = "death", walk = "step" }
-- the live city's monster kinds (Hunter/Monsters.DEFS); new kinds are placed by a `family` field
-- if they have one, then by words in their id or name, then by their gait
WorldSfx.KIND_FAMILY = {
	goblin = "goblinoid", hobgoblin = "goblinoid", giant_rat = "beast", cave_bat = "flier", slime = "slime",
	beetle = "insect", spider = "spider", dire_wolf = "beast", orc = "orc", lizardman = "reptile", troll = "giant",
	naga = "reptile", ice_bear = "beast", ogre = "giant", wraith = "undead", iron_golem = "golem", warlord = "orc",
	stone_golem = "golem", wyvern = "dragon", minotaur = "beast", dragonkin = "dragon", colossus = "golem",
	abyss_serpent = "aquatic", hollow_king = "undead",
	-- (the Measure's: brass, stone and paper; whoever is only a coat and a book whispers)
	measure_clerk = "undead", measure_auditor = "undead", measure_crown = "undead", measure_weight = "golem", measure_rod = "golem",
	measure_weigher = "golem", measure_plumb = "golem", measure_long = "golem", measure_short = "golem", measure_gatewright = "giant",
	measure_end = "elemental",
	-- (Kettlehorn's: what the mountain sends, and what became of the town)
	kk_slagling = "elemental", kk_tumbler = "demon", kk_slaghulk = "golem", kk_cindereel = "aquatic", kk_rivermaw = "aquatic",
	kk_paneknight = "golem", kk_lamplighter = "undead", kk_hookhand = "undead", kk_thumper = "giant", kk_thrum = "giant",
	kk_glazier = "giant", kk_bellows = "golem",
	-- (the dungeon beneath: all of it stone that was never alive)
	the_system = "golem", sys_architect = "golem", sys_judicator = "golem", sys_sentinel = "golem", sys_vigil = "golem",
	-- (the Shattered Sky's, and the ones that got away)
	burrowbud = "plant", millseed = "plant", sicklestem = "plant", nightpome = "flier", loadbearer = "golem",
	ga_threecount = "orc", ga_thankyou = "goblinoid", ga_shears = "undead", ga_raincoat = "undead", ga_nobody = "undead", ga_nib = "goblinoid",
}
-- the bestiary's families (Hunter/Monsters: a kind's `family`), each to the voice it uses here
WorldSfx.BESTIARY_FAMILY = {
	goblins = "goblinoid", kobolds = "goblinoid", vermin = "beast", orcs = "orc", high_orcs = "orc",
	ogres = "giant", trolls = "giant", giants = "giant", minotaurs = "beast", centaurs = "beast",
	ice_elves = "elf", forest_elves = "elf", dark_elves = "elf", dwarves = "dwarf",
	lizardfolk = "reptile", naga = "reptile", basilisks = "reptile",
	ants = "insect", beetles = "insect", mantises = "insect", centipedes = "insect", scorpions = "spider", spiders = "spider",
	wolves = "beast", bears = "beast", boars = "beast", great_cats = "beast", lycans = "beast", hounds = "beast",
	harpies = "flier", drakes = "dragon", dragonkin = "dragon",
	golems = "golem", constructs = "golem", slimes = "slime", elementals = "elemental",
	undead = "undead", demons = "demon", plants = "plant", aquatic = "aquatic",
	-- the newer ORIGINAL families (Hunter/MonsterKin)
	gloomhorns = "beast", cinderfolk = "elemental", hermits = "aquatic", glassborn = "elemental", rollbacks = "beast",
	marionettes = "golem", anglers = "aquatic", skyrays = "flier", masques = "undead", rimemoths = "insect",
	orreries = "golem", gourdlings = "plant", driftjellies = "slime", totems = "golem", woolhorns = "beast",
	foldwings = "flier", glimmersnails = "slime", gremlins = "goblinoid", carnival = "golem", carnival_cast = "golem", steppe_cast = "undead", steppe_last = "undead",
	-- (the ones that got away, Hunter/GotAwayKin)
	ga_latchkey = "beast", ga_threecount = "giant", ga_thankyou = "giant", ga_shears = "insect", ga_sayagain = "flier", ga_doorstep = "golem", ga_sevenlights = "beast",
	ga_raincoat = "reptile", ga_nobody = "golem", ga_tumbledown = "plant", ga_nib = "goblinoid", ga_sunday = "beast",
}
local FAMILY_WORDS = {
	{ "goblin", "goblinoid" }, { "kobold", "goblinoid" }, { "gremlin", "goblinoid" }, { "orc", "orc" }, { "elf", "elf" },
	{ "elv", "elf" }, { "dwar", "dwarf" }, { "troll", "giant" }, { "ogre", "giant" },
	{ "cyclop", "giant" }, { "dragon", "dragon" }, { "drake", "dragon" }, { "wyvern", "dragon" },
	{ "wyrm", "dragon" }, { "golem", "golem" }, { "colossus", "golem" }, { "gargoyle", "golem" }, { "statue", "golem" },
	{ "construct", "golem" }, { "elemental", "elemental" }, { "spirit", "elemental" }, { "wisp", "elemental" },
	{ "slime", "slime" }, { "ooze", "slime" }, { "jelly", "slime" }, { "spider", "spider" }, { "arachn", "spider" },
	{ "scorpion", "spider" }, { "beetle", "insect" }, { "ant", "insect" }, { "wasp", "insect" }, { "bee", "insect" },
	{ "mantis", "insect" }, { "centipede", "insect" }, { "locust", "insect" }, { "insect", "insect" },
	{ "serpent", "aquatic" }, { "kraken", "aquatic" }, { "shark", "aquatic" }, { "squid", "aquatic" }, { "crab", "aquatic" },
	{ "fish", "aquatic" }, { "naga", "reptile" }, { "lizard", "reptile" }, { "snake", "reptile" }, { "basilisk", "reptile" },
	{ "croc", "reptile" }, { "wraith", "undead" }, { "ghost", "undead" }, { "skelet", "undead" }, { "lich", "undead" },
	{ "ghoul", "undead" }, { "specter", "undead" }, { "spectre", "undead" }, { "revenant", "undead" }, { "hollow", "undead" },
	{ "demon", "demon" }, { "imp", "demon" }, { "fiend", "demon" }, { "devil", "demon" }, { "bat", "flier" },
	{ "harpy", "flier" }, { "bird", "flier" }, { "griffin", "flier" }, { "gryphon", "flier" }, { "raven", "flier" },
	{ "treant", "plant" }, { "plant", "plant" }, { "vine", "plant" }, { "mandrake", "plant" }, { "fung", "plant" },
	{ "wolf", "beast" }, { "bear", "beast" }, { "rat", "beast" }, { "boar", "beast" }, { "hound", "beast" },
	{ "lion", "beast" }, { "tiger", "beast" }, { "minotaur", "beast" }, { "beast", "beast" },
	-- (last: "giant" and "titan" are as often a size as a kind: a giant spider is a spider)
	{ "giant", "giant" }, { "titan", "giant" },
}
local GAIT_FAMILY = { flyer = "flier", blob = "slime", golem = "golem", spider = "spider", crawler = "insect", serpent = "reptile", float = "undead", quad = "beast" }

-- ·· Gates and the city ··
C("gate.hum", { { "gate.hum" } })
C("gate.open", { { "gate.open" }, { "gate.swoosh", 0.6, 1, 0.05 }, { "wind.big", 0.5, 0.85, 0.35 } })
C("gate.surge", { { "gate.whomp" }, { "wind.big", 0.45, 0.8, 0.02 } })
-- (asked for by scenes under these names)
C("earth.slam", { { "earth.burst", 0.9, 0.85 }, { "ab.slam", 0.8, 0.9, 0.01 }, { "ab.debris", 0.5, 1, 0.12 } })
C("steps.land", { { "step.hard", 1, 0.85 }, { "ab.slam", 0.3, 1.2, 0.01 } })
C("wind.gust", { { "wind.burst", 0.8, 0.85 }, { "wind.big", 0.35, 1.05, 0.05 } })
C("ab.zap", { { "volt.zap" }, { "volt.static", 0.4, 1, 0.05 } })
C("beast.bite", { { "beast.attack", 0.9, 1.1 }, { "ab.crack", 0.35, 1.3, 0.08 } })
C("giant.fist", { { "earth.burst", 1, 0.7 }, { "boss.crash", 0.9, 0.8, 0.02 }, { "earth.quake", 0.5, 0.9, 0.08 } })
C("gate.break", { { "gate.quake" }, { "void.blast", 0.7, 0.9, 0.05 }, { "frost.shatter", 0.45, 0.62, 0.02 } })
C("gate.close", { { "gate.suck" }, { "gate.down", 0.5, 1, 0.4 } })
C("gate.red", { { "gate.alarm" }, { "void.boom", 0.6, 0.85, 0.05 } })
C("gate.redDrone", { { "gate.red" } })
C("gate.enter", { { "void.reverse", 0.7, 1.05 }, { "arcane.morph", 0.5, 0.9 } })
C("gate.measure", { { "city.beep" }, { "city.beep", 0.6, 1.25, 0.18 } })
C("city.siren", { { "city.siren" } })
C("city.sirenBlip", { { "city.blat" } })
C("city.panic", { { "city.panic" } })
C("city.crowd", { { "city.crowd" }, { "city.panic", 0.5, 1, 0.4, 0.6 } })
C("city.cheer", { { "city.crowd", 1, 1.06 } })
C("city.radio", { { "city.radio" } })
C("city.beep", { { "city.beep" } })
C("city.brake", { { "city.brake" } })
C("city.door", { { "city.door" } })
C("city.crystal", { { "holy.ding", 0.5, 1.2 }, { "city.jingle", 0.6, 1.1, 0.04 } })
-- short names (the opening and the title call these)
C("nightWind", { { "wind.night" } })
C("lightning", { { "volt.crack" }, { "volt.burst", 0.6, 0.9, 0.02 } })
C("meteor", { { "cine.meteor" } })
C("meteorImpact", { { "cine.impact" }, { "earth.crack", 0.5, 0.85, 0.03 } })
C("debris", { { "earth.burst", 0.8 }, { "earth.crack", 0.6, 1, 0.05 } })
C("rumble", { { "earth.quake", 0.9 }, { "gate.whomp", 0.5, 0.8 } })
C("vanArrive", { { "car.approach" } })
C("march", { { "steps.march" } })
C("vanish", { { "magic.poof" }, { "move.whoosh", 0.7, 0.9 } })
C("blink", { { "move.whoosh", 0.9, 1.1 }, { "arcane.morph", 0.4, 1.2 } })
C("whoosh", { { "heavy.whoosh" } })
C("tunnel", { { "cine.tunnel" } })
C("taunt", { { "air.pound" }, { "shield.hit", 0.6, 0.95 }, { "orc.growl", 0.25, 1.3, 0.05 } })
C("titleSlam", { { "cine.boom" }, { "cine.gong", 0.6, 1, 0.05 } })
WorldSfx.GATE_EVENTS = { "hum", "open", "surge", "break", "close", "red", "redDrone", "enter", "measure" }
WorldSfx.CITY_EVENTS = { "siren", "sirenBlip", "panic", "crowd", "cheer", "radio", "beep", "brake", "door", "crystal" }
local LOOPING = {
	["gate.hum"] = true, ["gate.redDrone"] = true, ["city.siren"] = true, ["gate.red"] = true, ["cine.tunnel"] = true,
	nightWind = true, march = true, tunnel = true, ["wind.night"] = true, ["steps.march"] = true,
}

-- ·· footsteps: a cue per surface (WorldSfx.step; Enum.Material names map onto them) ··
WorldSfx.SURFACES = { "hard", "metal", "dirt", "grass", "sand", "snow", "ice", "water", "wood", "soft", "lava", "giant" }
C("step.hard", { { "step.hard" } })
C("step.metal", { { "step.metal" } })
C("step.dirt", { { "step.dirt" } })
C("step.grass", { { "step.grass" }, { "step.dirt", 0.25, 1.1, 0, 0.4 } })
C("step.sand", { { "step.sand" } })
C("step.snow", { { "step.snow" } })
C("step.ice", { { "step.hard", 0.8, 1.2 }, { "frost.crackle", 0.12, 1.4, 0, 0.3 } })
C("step.water", { { "step.water" } })
C("step.wood", { { "step.wood" } })
C("step.soft", { { "step.wood", 0.5, 0.82 } })
C("step.lava", { { "step.dirt", 0.9, 0.9 }, { "fire.sizzle", 0.15, 1.3, 0, 0.35 } })
C("step.giant", { { "step.giant" }, { "earth.rumble", 0.3, 1.1, 0, 0.5 } })
WorldSfx.SURFACE_OF = {
	Concrete = "hard", Brick = "hard", Cobblestone = "hard", Slate = "hard", Granite = "hard", Marble = "hard",
	Pavement = "hard", Asphalt = "hard", Rock = "hard", Basalt = "hard", Limestone = "hard", Plastic = "hard",
	SmoothPlastic = "hard", Neon = "hard", Glass = "hard", ForceField = "hard", Plaster = "hard", CeramicTiles = "hard",
	ClayRoofTiles = "hard", RoofShingles = "soft", Metal = "metal", DiamondPlate = "metal", CorrodedMetal = "metal",
	Foil = "metal", Ground = "dirt", Mud = "dirt", Pebble = "dirt", Salt = "sand", Sand = "sand", Sandstone = "sand",
	Grass = "grass", LeafyGrass = "grass", Snow = "snow", Ice = "ice", Glacier = "ice", Water = "water",
	Wood = "wood", WoodPlanks = "wood", Cardboard = "wood", Fabric = "soft", Carpet = "soft", Leather = "soft",
	Rubber = "soft", CrackedLava = "lava",
}

-- ·· bosses: a voice each (WorldSfx.boss). A voice is its roar, its growl, its step, its
-- pitch and its element; a move is a wind-up and a strike; a phase, its rise, its death ··
WorldSfx.BOSS_EVENTS = { "roar", "growl", "hurt", "step", "windup", "strike", "phase", "rise", "death", "sink" }
WorldSfx.BOSS_MOVES = { "stomp", "sweep", "quake", "rockfall", "shockwave", "cataclysm", "adds", "breath", "bite", "dive", "coil", "slam" }
local BOSS_VOICE: { [string]: any } = {
	beast = {
		roar = { { "boss.roar" }, { "beast.growl", 0.5, 0.7, 0.05 } },
		growl = { { "boss.growl", 0.8 }, { "beast.growl", 0.5, 0.8 } },
		step = { { "step.giant", 0.8 } },
	},
	giant = {
		roar = { { "boss.growl", 1, 0.85 }, { "giant.voice", 0.6, 0.9, 0.05 }, { "boss.roar", 0.4, 0.75, 0.12 } },
		growl = { { "boss.growl", 0.9, 0.9 }, { "giant.voice", 0.4, 1 } },
		step = { { "step.giant" }, { "earth.rumble", 0.3, 1.1, 0, 0.5 } },
	},
	golem = {
		roar = { { "golem.roar" }, { "boss.metal", 0.5, 0.8, 0.05 }, { "boss.growl", 0.35, 0.7, 0.1 } },
		growl = { { "golem.grind", 0.9 }, { "boss.growl", 0.3, 0.75 } },
		step = { { "step.giant" }, { "golem.grind", 0.35, 0.8, 0, 0.6 } },
	},
	dragon = {
		roar = { { "dragon.roar" }, { "boss.roar", 0.6, 0.9, 0.05 } },
		growl = { { "dragon.growl" }, { "boss.growl", 0.35, 1 } },
		step = { { "dragon.step" }, { "step.giant", 0.6, 1.05 } },
	},
	wyvern = {
		roar = { { "boss.roar.storm" }, { "flier.screech", 0.5, 0.8, 0.05 } },
		growl = { { "dragon.growl", 0.8, 1.1 }, { "flier.screech", 0.3, 0.9 } },
		step = { { "flier.flap", 0.8, 0.7 }, { "step.giant", 0.4, 1.1, 0.05 } },
	},
	serpent = {
		roar = { { "boss.roar", 1, 0.8 }, { "reptile.hiss", 0.6, 0.7, 0.05 }, { "aquatic.whale", 0.35, 1, 0.2 } },
		growl = { { "reptile.hiss", 0.9, 0.75 }, { "boss.growl", 0.35, 1 } },
		step = { { "earth.scrape", 0.7, 0.7 }, { "boss.debris", 0.2, 1.2, 0, 0.4 } },
	},
	bone = {
		roar = { { "undead.wail", 0.8, 0.7 }, { "boss.growl", 0.8, 0.8, 0.03 }, { "dragon.roar", 0.4, 0.7, 0.1 } },
		growl = { { "undead.whisper", 0.8, 0.8 }, { "boss.growl", 0.4, 0.9 } },
		step = { { "dragon.step", 0.8 }, { "armor.rattle", 0.4, 0.6 } },
	},
}
WorldSfx.BOSS_VOICE = BOSS_VOICE
-- each move: its wind-up (as the floor is marked) and its strike (as it lands)
local BOSS_MOVE: { [string]: any } = {
	stomp = { windup = { { "golem.grind", 0.6, 0.7 }, { "earth.rumble", 0.5 } }, strike = { { "boss.quake" }, { "step.giant", 0.8 }, { "air.pound", 0.6, 0.85 } } },
	sweep = { windup = { { "heavy.whoosh", 0.7, 0.6 } }, strike = { { "heavy.whoosh", 1, 0.55 }, { "boss.debris", 0.6 }, { "heavy.hit", 0.5, 0.6 } } },
	quake = { windup = { { "earth.rumble", 0.8 }, { "boss.growl", 0.5, 0.9 } }, strike = { { "boss.quake" }, { "boss.debris", 0.7, 1, 0.15 }, { "earth.crack", 0.6 } } },
	rockfall = { windup = { { "boss.avalanche", 0.6 } }, strike = { { "boss.debris" }, { "earth.burst", 0.8 }, { "boss.crash", 0.5, 1, 0.1 } } },
	shockwave = { windup = { { "ab.charge.big", 0.7, 0.7 } }, strike = { { "air.pound", 1, 0.7 }, { "boss.boom", 0.9 }, { "wind.big", 0.6, 0.8 } } },
	cataclysm = { windup = { { "ab.charge.big", 0.9, 0.6 }, { "earth.rumble", 0.7, 0.8 } }, strike = { { "boss.boom" }, { "boss.quake", 0.9, 0.9, 0.05 }, { "cine.boom", 0.7 }, { "boss.debris", 0.7, 1, 0.3 } } },
	adds = { windup = { { "gate.whomp", 0.6 } }, strike = { { "gate.swoosh", 0.7 }, { "magic.poof", 0.6 } } },
	breath = { windup = { { "wind.suck", 0.6, 0.7 } }, strike = { { "fire.whoosh", 0.8, 0.7 }, { "wind.big", 0.5, 0.8 } } },
	bite = { windup = { { "reptile.hiss", 0.5, 0.8 } }, strike = { { "beast.attack", 1, 0.7 }, { "heavy.hit", 0.6, 0.7 } } },
	dive = { windup = { { "wind.suck", 0.6, 0.8 }, { "flier.flap", 0.6, 0.7 } }, strike = { { "boss.crash" }, { "air.pound", 0.8, 0.8 } } },
	coil = { windup = { { "earth.scrape", 0.7, 0.7 } }, strike = { { "boss.crash", 0.8 }, { "heavy.hit", 0.6, 0.7 } } },
	slam = { windup = { { "heavy.whoosh", 0.5, 0.6 } }, strike = { { "boss.crash" }, { "boss.debris", 0.6, 1, 0.1 }, { "air.pound", 0.6, 0.8 } } },
}
WorldSfx.BOSS_MOVE = BOSS_MOVE
-- the world bosses (server/HunterLive/WorldBoss ROSTER) and the dungeon bosses' kinds by family
WorldSfx.BOSS_OF = {
	rimeheart = { "giant", "frost" }, bastion = { "golem", "earth" }, oldcairn = { "giant", "earth" },
	cinderjaw = { "golem", "fire" }, ashmaw = { "dragon", "fire" }, hollowcoil = { "serpent", "earth" },
	stormcrown = { "wyvern", "lightning" }, winterjarl = { "giant", "frost" }, deepcoil = { "serpent", "water" },
	oldmarrow = { "bone", "void" },
}
local FAMILY_BOSS_VOICE = {
	dragon = "dragon", golem = "golem", giant = "giant", reptile = "serpent", aquatic = "serpent",
	undead = "bone", flier = "wyvern", orc = "giant", demon = "beast", beast = "beast", elemental = "golem",
	plant = "golem", spider = "beast", insect = "beast", humanoid = "giant", ghost = "bone",
}
WorldSfx.FAMILY_BOSS_VOICE = FAMILY_BOSS_VOICE

-- ── the engine ──────────────────────────────────────────────────────────────
local started = false
local group: any = nil
local buses: { [string]: any } = {}
local perBus: { [string]: number } = {}
local anchor: any = nil
local active: { any } = {}
local perName: { [string]: number } = {}
local lastAt: { [string]: number } = {}
local lastPrio: { [string]: number } = {}
local lastVariant: { [string]: number } = {}
local sfxModule: any = nil
local rng = Random.new()

local function service(name: string): any
	local ok, s = pcall(function()
		return game:GetService(name)
	end)
	return if ok then s else nil
end

local function now(): number
	return os.clock()
end

-- client/Sfx: the effects-volume setting and the legacy-id map (loaded once, if it's there)
local function sfx(): any?
	if sfxModule == nil then
		sfxModule = false
		pcall(function()
			local here = (script :: any).Parent
			local m = here and here:FindFirstChild("Sfx")
			if m then
				sfxModule = require(m :: any)
			end
		end)
	end
	return if sfxModule then sfxModule else nil
end

local function effectsVolume(): number
	local S = sfx()
	if S and S.getVolume then
		local ok, v = pcall(S.getVolume)
		if ok and type(v) == "number" then
			return v
		end
	end
	return 0.8
end

local breathTill = 0
local function applyLevel()
	if group then
		pcall(function()
			group.Volume = WorldSfx.GAIN * math.clamp(effectsVolume() / 0.8, 0, 1.25) * (if now() < breathTill then WorldSfx.BREATH else 1)
		end)
	end
end
-- the world holds its breath: everything all but gone for a moment, then back all at once, on the
-- frame a great blow lands (client/AbilitySfx)
function WorldSfx.breath(seconds: number)
	local s = math.clamp(seconds, 0, 1) -- (a blow: 0.4; a film's stillness: longer)
	if s <= 0 or not group then
		return
	end
	breathTill = math.max(breathTill, now() + s)
	applyLevel()
	task.delay(s, function()
		breathTill = 0
		applyLevel()
	end)
end

-- the world through cotton wool (0 not at all .. 1): the top taken off everything in it, for somebody
-- who is nearly down (client/HitSfx.near)
local dull: any = nil
WorldSfx.dullness = 0
function WorldSfx.muffle(k: number)
	k = math.clamp(k, 0, 1)
	if not group or math.abs(k - WorldSfx.dullness) < 0.01 and not (k == 0 and WorldSfx.dullness ~= 0) then
		return
	end
	WorldSfx.dullness = k
	pcall(function()
		if not dull then
			dull = Instance.new("EqualizerSoundEffect")
			dull.Name = "NearlyDown"
			dull.Parent = group
		end
		dull.Enabled = k > 0
		dull.LowGain, dull.MidGain, dull.HighGain = 1.5 * k, -4 * k, -18 * k
	end)
end

-- the files the Roblox client ships today under content/sounds (rbxManifest.txt, client 0.748)
WorldSfx.BUILT_IN = {
	"action_falling.ogg", "action_footsteps_plastic.mp3", "action_get_up.mp3", "action_jump.mp3", "action_jump_land.mp3",
	"action_swim.mp3", "impact_explosion_03.mp3", "impact_water.mp3", "oof.ogg", "ouch.ogg", "volume_slider.ogg",
}
-- the client's older sound files, no longer shipped, and Roblox's own 2009 uploads of the same
-- files (creator Roblox, user 1; each asset's description is its old path, "\sounds\<file>")
WorldSfx.LEGACY_ID = {
	["swordslash.wav"] = 12222216, ["swordlunge.wav"] = 12222208, ["unsheath.wav"] = 9119742466,
	["electronicpingshort.wav"] = 12221990, ["collide.wav"] = 12221984, ["hit.wav"] = 12222046,
	["swoosh.wav"] = 12222200, ["glassbreak.wav"] = 12222005, ["halloweenthunder.wav"] = 12222030,
	["halloweenlightning.wav"] = 12222019, ["rocket whoosh 01.wav"] = 12222095, ["button.wav"] = 12221967,
	["clickfast.wav"] = 12221976, ["switch.wav"] = 12222170, ["snap.wav"] = 12222140, ["splat.wav"] = 12222152,
	["pageturn.wav"] = 12222076, ["victory.wav"] = 12222253, ["bass.wav"] = 12221944, ["flashbulb.wav"] = 12221996,
	["kerplunk.wav"] = 12222054,
}

-- an id as a SoundId: numbers, "rbxassetid://", "rbxasset://"; the client's old sound files
-- that no longer ship become Roblox's own uploads of them
function WorldSfx.resolveId(raw: any): string?
	if type(raw) == "string" then
		local file = string.match(string.lower(raw), "^rbxasset://sounds/(.+)$")
		if file and WorldSfx.LEGACY_ID[file] then
			return "rbxassetid://" .. tostring(WorldSfx.LEGACY_ID[file])
		end
	end
	local S = sfx()
	local resolve = S and (S.resolveId or S.soundId)
	if resolve then
		local ok, id = pcall(resolve, raw)
		if ok and type(id) == "string" then
			return id
		end
	end
	if type(raw) == "number" then
		return "rbxassetid://" .. tostring(raw)
	elseif type(raw) == "string" and raw ~= "" then
		return if string.match(raw, "^%d+$") then "rbxassetid://" .. raw else raw
	end
	return nil
end

function WorldSfx.start()
	if started then
		return
	end
	started = true
	pcall(function()
		local ss = service("SoundService")
		local g = Instance.new("SoundGroup")
		g.Name = "BitLevelingWorld"
		g.Volume = 0.6
		pcall(function()
			local comp = Instance.new("CompressorSoundEffect")
			comp.Threshold = -16
			comp.Ratio = 2.5
			comp.Attack = 0.005
			comp.Release = 0.15
			comp.GainMakeup = 2
			comp.Parent = g
			local eq = Instance.new("EqualizerSoundEffect")
			eq.LowGain = 2
			eq.MidGain = 0
			eq.HighGain = 0.5
			eq.Parent = g
		end)
		g.Parent = ss
		group = g
		for key, b in WorldSfx.BUSES do
			local child = Instance.new("SoundGroup")
			child.Name = b.name
			child.Volume = b.vol
			pcall(function()
				if key == "amb" then
					-- (the beds sit back: a little less top, so they never fight a voice)
					local eq = Instance.new("EqualizerSoundEffect")
					eq.LowGain = 0
					eq.MidGain = -1
					eq.HighGain = -3
					eq.Parent = child
				elseif key == "boss" then
					-- (a roar over a quake over a fight: held together, not clipped)
					local comp = Instance.new("CompressorSoundEffect")
					comp.Threshold = -12
					comp.Ratio = 3
					comp.Attack = 0.01
					comp.Release = 0.3
					comp.Parent = child
				elseif key == "film" then
					-- (a cinema: a hall round it, brass and falling rock held together)
					local hall = Instance.new("ReverbSoundEffect")
					hall.DecayTime, hall.Density, hall.Diffusion = 3.4, 1, 0.9
					hall.DryLevel, hall.WetLevel = 0, -13
					hall.Priority = 2
					hall.Parent = child
					local comp = Instance.new("CompressorSoundEffect")
					comp.Threshold, comp.Ratio = -14, 3
					comp.Attack, comp.Release = 0.012, 0.25
					comp.GainMakeup = 2
					comp.Priority = 1
					comp.Parent = child
				end
			end)
			child.Parent = g
			buses[key] = child
		end
	end)
	pcall(function()
		-- (a phone mixes fewer before it crackles)
		local uis = game:GetService("UserInputService")
		if uis.TouchEnabled == true and uis.KeyboardEnabled ~= true then
			WorldSfx.MAX_VOICES = math.min(WorldSfx.MAX_VOICES, 28)
		end
	end)
	applyLevel()
	local S = sfx()
	if S and S.onVolume then
		pcall(S.onVolume, applyLevel)
	end
	-- (and a little later what every cutscene is made of)
	task.delay(20, function()
		WorldSfx.preload({ "film.braam", "film.boom", "film.boom.deep", "film.hit", "film.slam", "film.stop", "film.rock.crash", "film.rock.hit", "film.rock.shower", "film.holy.burst" })
	end)
	-- load the sounds of a fight in the background, so the first swing isn't silent
	WorldSfx.preload({ "blade.swish", "blade.hit", "heavy.whoosh", "heavy.hit", "fist.hit", "fist.whoosh", "spell.whoosh", "gate.open", "gate.hum", "city.siren", "fire.burst", "monster.growl" })
end

-- load a few common sounds in the background (every take of each; only the common ones: the
-- rest load the first time they play). Each sound is loaded once.
local preloaded: { [string]: boolean } = {}
WorldSfx.preloaded = preloaded
function WorldSfx.preload(names: { string })
	local todo = {}
	for _, name in names do
		if SOUNDS[name] and not preloaded[name] then
			preloaded[name] = true
			table.insert(todo, name)
		end
	end
	if #todo == 0 then
		return
	end
	task.spawn(function()
		pcall(function()
			local cp = service("ContentProvider")
			local list = {}
			for _, name in todo do
				for _, v in SOUNDS[name].v do
					local s = Instance.new("Sound")
					s.SoundId = WorldSfx.resolveId(v[1]) or ""
					table.insert(list, s)
				end
			end
			if cp and #list > 0 then
				cp:PreloadAsync(list)
			end
		end)
	end)
end

-- where a sound sits: a fresh Attachment at a point (on Terrain, or an invisible anchor at the
-- origin), the part or attachment it was given, or (nil) the group: heard everywhere
local function holderFor(at: any): (any, any) -- (parent, temp-to-destroy)
	if at == nil then
		return group, nil
	end
	local kind = typeof(at)
	if kind == "Instance" then
		if at:IsA("BasePart") or at:IsA("Attachment") then
			return at, nil
		elseif at:IsA("Model") then
			local p = at.PrimaryPart or at:FindFirstChildWhichIsA("BasePart", true)
			if p then
				return p, nil
			end
		end
		return group, nil
	elseif kind == "Vector3" then
		local ws = service("Workspace")
		local base = nil
		pcall(function()
			base = ws:FindFirstChildOfClass("Terrain")
		end)
		if not base then
			if not (anchor and anchor.Parent) then
				local p = Instance.new("Part")
				p.Name = "WorldSfxAnchor"
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Transparency = 1
				p.Size = Vector3.new(0.2, 0.2, 0.2)
				p.CFrame = CFrame.new()
				p.Parent = ws
				anchor = p
			end
			base = anchor
		end
		local a = Instance.new("Attachment")
		a.Name = "WorldSfx"
		a.Position = at
		a.Parent = base
		return a, a
	end
	return group, nil
end

local function positionOf(at: any): Vector3?
	local kind = typeof(at)
	if kind == "Vector3" then
		return at
	elseif kind == "Instance" then
		local ok, p = pcall(function()
			if at:IsA("BasePart") then
				return at.Position
			elseif at:IsA("Attachment") then
				return at.WorldPosition
			elseif at:IsA("Model") then
				return at:GetPivot().Position
			end
			return nil
		end)
		return if ok then p else nil
	end
	return nil
end

local function tooFar(at: any, range: number): boolean
	local p = positionOf(at)
	if not p then
		return false
	end
	local ok, far = pcall(function()
		local cam = (service("Workspace") :: any).CurrentCamera
		return cam and (cam.CFrame.Position - p).Magnitude > range * 1.1
	end)
	return ok and far == true
end

local function release(entry: any)
	if entry.gone then
		return
	end
	entry.gone = true
	perName[entry.name] = math.max(0, (perName[entry.name] or 1) - 1)
	if entry.bus then
		perBus[entry.bus] = math.max(0, (perBus[entry.bus] or 1) - 1)
	end
	local i = table.find(active, entry)
	if i then
		table.remove(active, i)
	end
	pcall(function()
		entry.sound:Destroy()
	end)
	if entry.temp then
		pcall(function()
			entry.temp:Destroy()
		end)
	end
end

-- what is still ringing makes way: every sound played once on this bus that `is(name)` and is older than `age`
-- seconds sinks to `to` of its level in `fade` seconds (0: and is let go)
function WorldSfx.yield(bus: string, is: (string) -> boolean, age: number, to: number, fade: number)
	local t = now()
	for _, e in table.clone(active) do
		if e.bus == bus and not e.loop and not e.gone and t - e.t >= age and is(e.name) and (e.sunk or 1) > to then
			e.sunk = to
			pcall(function()
				service("TweenService"):Create(e.sound, TweenInfo.new(fade), { Volume = (e.baseVolume or 0) * to }):Play()
			end)
			if to <= 0.01 then
				task.delay(fade + 0.05, release, e)
			end
		end
	end
end

-- sounds whose holder went away (a Gate's model destroyed with its hum on it) let go of their place
local function prune()
	for i = #active, 1, -1 do
		local e = active[i]
		local gone = true
		pcall(function()
			gone = e.sound == nil or e.sound.Parent == nil
		end)
		if gone then
			release(e)
		end
	end
end

-- make room: the oldest of the same sound, or the oldest of the least important (prio: the
-- caller's own for this play, client/AbilitySfx's ranking of a move's layers, else the sound's)
local function makeRoom(name: string, def: any, prio: number?, bus: string?): boolean
	prune()
	if (perName[name] or 0) >= (def.max or 4) then
		-- (the oldest of the least important: somebody else's before your own)
		local old = nil
		for _, e in active do
			if e.name == name and not e.loop and (old == nil or (e.prio or 2) < (old.prio or 2)) then
				old = e
			end
		end
		if old then
			release(old)
		end
	end
	local cap = bus and WorldSfx.BUSES[bus] and WorldSfx.BUSES[bus].max
	if cap and (perBus[bus] or 0) >= cap then
		local old = nil
		for _, e in active do -- (one that already sinks before one that is still heard)
			if e.bus == bus and not e.loop and (old == nil or (e.sunk and not old.sunk)) then
				old = e
			end
		end
		if old then
			release(old)
		end
	end
	if #active < WorldSfx.MAX_VOICES then
		return true
	end
	prio = prio or def.prio or 2
	local victim = nil
	for _, e in active do
		local mine, other = if e.sunk then 0 else e.prio or 2, if victim == nil then 9 elseif victim.sunk then 0 else victim.prio or 2
		if not e.loop and mine <= prio and (mine < other or (mine == other and victim and e.t < victim.t)) then
			victim = e
		end
	end
	if victim then
		release(victim)
		return true
	end
	return false
end

local function pick(name: string, def: any): any
	local n = #def.v
	if n <= 1 then
		return def.v[1]
	end
	local i = rng:NextInteger(1, n)
	if i == lastVariant[name] then
		i = (i % n) + 1
	end
	lastVariant[name] = i
	return def.v[i]
end

-- the bus a sound plays on: its own `bus`, else by its name (step.* Foley, amb.* Ambience,
-- boss.* Boss, film.* Film), else Combat
local BUS_PREFIX = { step = "foley", amb = "amb", boss = "boss", film = "film" }
local function busOf(name: string, def: any): string
	if def and def.bus and WorldSfx.BUSES[def.bus] then
		return def.bus
	end
	local head = string.match(name, "^(%a+)%.")
	return (head and BUS_PREFIX[head]) or "combat"
end
WorldSfx.busOf = function(name: string): string
	return busOf(name, SOUNDS[name])
end

-- one sound, once (or looping); returns its entry
-- ── a cutscene is on ──
-- While it is (and for a sound with opts.cast: your own mode, a Gate's birth, a film) no chime, sparkle or beep
-- is heard: what a film would play there instead is (CAST). `seconds`: at most so long; nothing: it is over.
local filmed = -1
local castAt: { [string]: number } = {}
function WorldSfx.film(seconds: number?)
	filmed = if seconds then now() + seconds else -1
end
function WorldSfx.filming(): boolean
	return now() < filmed
end
local function castOf(name: string, opts: any): any
	if now() < filmed or (opts and opts.cast) then
		return CAST[name]
	end
	return nil
end
local function playSound(name: string, at: any, vol: number, pitch: number, loop: boolean?, opts: any?): any?
	local to = if loop then nil else castOf(name, opts)
	if to == false then
		return nil
	elseif to then
		local t = now()
		if t - (castAt[to[1]] or -99) < (to[4] or 0.9) then
			return nil -- (six chimes in a row are one breath of voices)
		end
		if to[1] == "film.holy.glow" and t - math.max(lastAt["film.boom"] or -9, lastAt["film.slam"] or -9) < 0.2 then
			return nil -- (under a blow nobody hears it)
		end
		castAt[to[1]] = t
		name, vol, pitch = to[1], math.clamp(vol, 0.25, 1.4) ^ 0.7 * to[2], to[3] * math.clamp(1 + (pitch - 1) * 0.2, 0.9, 1.08)
		opts = if opts then table.clone(opts) else {}
		opts.bus, opts.prio = nil, 3
	end
	local def = SOUNDS[name]
	if not def or not WorldSfx.enabled then
		return nil
	end
	WorldSfx.start()
	local t = now()
	-- (your own blow is heard though somebody else's sounded the same an instant ago)
	local own = opts and opts.prio == 3 and (lastPrio[name] or 3) < 3
	if not loop and not own and t - (lastAt[name] or -1) < WorldSfx.GAP then
		WorldSfx.stats.dropped += 1
		return nil
	end
	local range = (opts and type(opts.far) == "number" and opts.far) or def.range or 140
	if not loop and tooFar(at, range) then
		WorldSfx.stats.dropped += 1
		return nil
	end
	local prio = (opts and type(opts.prio) == "number" and opts.prio) or def.prio or 2
	local bus = if opts and type(opts.bus) == "string" and WorldSfx.BUSES[opts.bus] then opts.bus else busOf(name, def)
	if not makeRoom(name, def, prio, bus) then
		WorldSfx.stats.dropped += 1
		return nil
	end
	-- (the same sound again right away: a touch softer and off its last pitch, so a flurry
	-- never machine-guns one recording)
	if not loop and t - (lastAt[name] or -1) < WorldSfx.REPEAT then
		vol *= 0.86
		pitch *= 0.97 + rng:NextNumber() * 0.06
	end
	lastAt[name], lastPrio[name] = t, prio
	local variant = pick(name, def)
	local id = WorldSfx.resolveId(variant[1])
	if not id then
		return nil
	end
	local entry: any = { name = name, prio = prio, t = t, loop = loop == true, bus = bus }
	local ok = pcall(function()
		local parent, temp = holderFor(at)
		entry.temp = temp
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		local lo, hi = def.pitch[1], def.pitch[2]
		s.PlaybackSpeed = math.clamp(pitch * (lo + rng:NextNumber() * (hi - lo)), 0.2, 3)
		local opening = service("Workspace"):FindFirstChild("OpeningCutscene")
		s.Volume = math.clamp((if opening then .5 else 1) * vol * (def.vol or 0.6) * (0.92 + rng:NextNumber() * 0.16), 0, .56)
		s.Looped = loop == true
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = (opts and type(opts.near) == "number" and opts.near) or def.min or 10
		s.RollOffMaxDistance = range
		pcall(function()
			s.SoundGroup = buses[bus] or group
		end)
		s.Parent = parent
		entry.sound = s
		entry.baseVolume = s.Volume
		perName[name] = (perName[name] or 0) + 1
		perBus[bus] = (perBus[bus] or 0) + 1
		table.insert(active, entry)
		if loop then
			pcall(function()
				s.AncestryChanged:Connect(function(_, parentNow)
					if parentNow == nil then
						release(entry)
					end
				end)
			end)
		end
		s:Play()
		if bus == "film" and not loop then
			-- (not loaded yet: it comes in where it would be by then, never late)
			pcall(function()
				if s.IsLoaded == false then
					s.Loaded:Once(function()
						s.TimePosition = math.max(0, (now() - t) * s.PlaybackSpeed)
					end)
				end
			end)
		end
	end)
	if not ok then
		WorldSfx.stats.failed += 1
		if entry.sound then
			release(entry)
		elseif entry.temp then
			pcall(function()
				entry.temp:Destroy()
			end)
		end
		return nil
	end
	WorldSfx.stats.played += 1
	if WorldSfx.onPlay then
		pcall(WorldSfx.onPlay :: any, name, id, at)
	end
	if not loop then
		pcall(function()
			entry.sound.Ended:Once(function()
				release(entry)
			end)
		end)
		task.delay(def.life or 4, function()
			release(entry)
		end)
		if def.cut then
			-- (a long recording used for its first moments: fade it out)
			task.delay(def.cut, function()
				pcall(function()
					if not entry.gone then
						game:GetService("TweenService"):Create(entry.sound, TweenInfo.new(0.5), { Volume = 0 }):Play()
					end
				end)
				task.delay(0.55, function()
					release(entry)
				end)
			end)
		end
	end
	return entry
end

-- the layers of a cue: "@shape" layers stand for the current element's own cue for that shape
local function playLayers(layers: any, at: any, opts: any, element: string?)
	local volume = (opts and opts.volume) or 1
	local pitch = (opts and opts.pitch) or 1
	local delay0 = (opts and opts.delay) or 0
	local any = false
	for _, layer in layers do
		local name, lv, lp, ld, chance = layer[1], layer[2] or 1, layer[3] or 1, layer[4] or 0, layer[5]
		if chance == nil or rng:NextNumber() < chance then
			local function go()
				if string.sub(name, 1, 1) == "@" then
					local sub = WorldSfx.magicCue(element or "arcane", string.sub(name, 2))
					if sub then
						playLayers(sub, at, { volume = volume * lv, pitch = pitch * lp, near = opts and opts.near, far = opts and opts.far, cast = opts and opts.cast })
					end
				else
					playSound(name, at, volume * lv, pitch * lp, nil, opts)
				end
			end
			local d = delay0 + ld
			if d > 0 then
				task.delay(d, go)
			else
				go()
			end
			any = true
		end
	end
	return any
end

-- a one-shot cue again and again for opts.duration seconds (every opts.every, about 1.6 s):
-- a crowd running past, a barrage. Returns a handle with :stop() like a loop's.
local function repeating(layers: any, at: any, opts: any): any
	local handle: any = { stopped = false }
	local every = (opts and opts.every) or 1.6
	local untilT = now() + opts.duration
	local function again()
		if handle.stopped or now() > untilT then
			return
		end
		playLayers(layers, at, opts)
		task.delay(every * (0.8 + rng:NextNumber() * 0.4), again)
	end
	again()
	function handle.stop(_self: any)
		handle.stopped = true
	end
	handle.Destroy = handle.stop
	return handle
end

-- size: a rank (1-6) or a tier, or a power: bigger things are lower and louder
local function sized(opts: any?): (number, number)
	local r = opts and (opts.rank or opts.tier)
	if type(r) ~= "number" and opts and type(opts.power) == "number" then
		r = math.clamp(1 + math.log(math.max(opts.power, 1), 10) * 1.6, 1, 6)
	end
	if type(r) ~= "number" then
		return 1, 1
	end
	r = math.clamp(r, 1, 7)
	return 0.8 + r * 0.06, 1.12 - r * 0.045
end
local function withSize(opts: any?): any
	local v, p = sized(opts)
	local o = table.clone(opts or {})
	o.volume = (o.volume or 1) * v
	o.pitch = (o.pitch or 1) * p
	return o
end

-- ── the calls ───────────────────────────────────────────────────────────────
function WorldSfx.weaponCategory(family: string?, style: string?): string
	local f = if type(family) == "string" then string.lower(family) else ""
	local cat = WorldSfx.WEAPON_CATEGORY[f] or (FAMILY_VOICE[f] and FAMILY_VOICE[f].cat)
	if cat then
		return cat
	end
	if table.find(WorldSfx.WEAPON_CATEGORIES, f) then
		return f
	end
	if style and STYLE_CATEGORY[style] then
		return STYLE_CATEGORY[style]
	end
	-- the family's own data (Hunter/Weapons), if this client has it
	local ok, def = pcall(function()
		local hunter = service("ReplicatedStorage"):FindFirstChild("LifeSim")
		hunter = hunter and hunter:FindFirstChild("Hunter")
		local m = hunter and hunter:FindFirstChild("Weapons")
		local W = m and require(m :: any)
		return W and W.FAMILIES and W.FAMILIES[f]
	end)
	if ok and type(def) == "table" then
		if def.fx and STYLE_CATEGORY[def.fx] then
			return STYLE_CATEGORY[def.fx]
		elseif def.class and CLASS_CATEGORY[def.class] then
			return CLASS_CATEGORY[def.class]
		end
	end
	for _, w in WORD_CATEGORY do
		if string.find(f, w[1], 1, true) then
			return w[2]
		end
	end
	return "blade"
end

function WorldSfx.weaponCue(family: string?, event: string?, style: string?): any
	local cat = WorldSfx.weaponCategory(family, style)
	local ev = if event == "shot" or event == "fire" or event == "attack" then "swing" elseif event == "impact" or event == "land" then "hit" elseif event == "draw" or event == "unsheath" then "equip" else (event or "swing")
	local voice = FAMILY_VOICE[if type(family) == "string" then string.lower(family) else ""]
	local function withVoice(base: any, key: string): any
		local extra = voice and voice[key]
		if not extra then
			return base
		end
		local out = table.clone(base)
		for _, l in extra do
			table.insert(out, l)
		end
		return out
	end
	if ev == "crit" then
		-- a critical blow: the family's own hit, with weight under it
		local hit = CUES["weapon." .. cat .. ".hit"] or CUES["weapon.blade.hit"]
		local out = withVoice(hit, "hit")
		out = if out == hit then table.clone(hit) else out
		table.insert(out, { "heavy.hit", 0.55, 0.85, 0.015 })
		table.insert(out, { "air.pound", 0.45, 1.05, 0.02 })
		return out
	end
	local base = CUES["weapon." .. cat .. "." .. ev] or CUES["weapon." .. cat .. ".swing"]
	return withVoice(base, if ev == "hit" then "hit" elseif ev == "swing" then "sw" else "-")
end

-- a family's own pitch (1 for a family it doesn't know)
function WorldSfx.familyPitch(family: string?): number
	local voice = FAMILY_VOICE[if type(family) == "string" then string.lower(family) else ""]
	return (voice and voice.p) or 1
end

-- opts: power, stars (3 is a touch brighter), element (adds the element's impact on a hit), style
function WorldSfx.weapon(family: string?, event: string?, at: any?, opts: any?): boolean
	local layers = WorldSfx.weaponCue(family, event, opts and opts.style)
	if not layers then
		return false
	end
	local o = table.clone(opts or {})
	o.pitch = (o.pitch or 1) * WorldSfx.familyPitch(family)
	if type(o.power) == "number" then
		o.volume = (o.volume or 1) * math.clamp(0.85 + math.log(math.max(o.power, 1), 10) * 0.08, 0.85, 1.25)
	end
	if o.stars and o.stars >= 3 then
		o.pitch = (o.pitch or 1) * 1.03
	end
	local any = playLayers(layers, at, o)
	if (event == "hit" or event == "impact") and o.element and o.element ~= "none" and o.element ~= "physical" then
		WorldSfx.magic(o.element, "impact", at, { volume = (o.volume or 1) * 0.45, power = o.power })
	end
	return any
end

function WorldSfx.element(element: string?): string
	local e = if type(element) == "string" then string.lower(element) else "arcane"
	e = ELEMENT_ALIAS[e] or e
	return if MAGIC[e] then e else "arcane"
end

function WorldSfx.shape(shape: string?): string
	local s = if type(shape) == "string" then shape else "cast"
	return SHAPE_ALIAS[s] or s
end

-- the layers for an element and a shape (after aliases and fallbacks)
function WorldSfx.magicCue(element: string?, shape: string?): any
	local el = MAGIC[WorldSfx.element(element)]
	local s = WorldSfx.shape(shape)
	if MAGIC_KIND[s] then
		return MAGIC_KIND[s]
	end
	local guard = 0
	while not el[s] and guard < 6 do
		s = SHAPE_FALLBACK[s] or "cast"
		guard += 1
	end
	return el[s] or el.cast
end

-- opts: tier / rank / power (size), volume, pitch
function WorldSfx.magic(element: string?, shape: string?, at: any?, opts: any?): boolean
	local el = WorldSfx.element(element)
	local layers = WorldSfx.magicCue(el, shape)
	if not layers then
		return false
	end
	local o = withSize(opts)
	-- an S-rank impact also shakes the air
	local s = WorldSfx.shape(shape)
	local big = (opts and ((opts.tier or opts.rank or 0) >= 5)) and (s == "impact" or s == "explosion" or s == "nova")
	local any = playLayers(layers, at, o, el)
	if big then
		playSound("air.pound", at, (o.volume or 1) * 0.5, 0.85)
	end
	return any
end

function WorldSfx.monsterFamily(kindOrFamily: any, def: any?, gait: string?): string
	if type(def) == "table" and type(def.family) == "string" then
		if MONSTER[def.family] then
			return def.family
		end
		local mapped = WorldSfx.BESTIARY_FAMILY[def.family]
		if mapped and MONSTER[mapped] then
			return mapped
		end
	end
	local k = if type(kindOrFamily) == "string" then string.lower(kindOrFamily) else ""
	if MONSTER[k] then
		return k
	end
	if WorldSfx.KIND_FAMILY[k] then
		return WorldSfx.KIND_FAMILY[k]
	end
	local text = k .. " " .. string.lower(if type(def) == "table" and type(def.name) == "string" then def.name else "")
	for _, w in FAMILY_WORDS do
		-- whole-word-ish: "imp" shouldn't catch "impaler" in a name's middle, "ant" not "giant"
		local i = string.find(text, w[1], 1, true)
		if i and (i == 1 or string.match(string.sub(text, i - 1, i - 1), "[%s_%-]")) then
			return w[2]
		end
	end
	if gait and GAIT_FAMILY[gait] then
		return GAIT_FAMILY[gait]
	end
	return "default"
end

function WorldSfx.monsterCue(family: string?, event: string?): any
	local fam = MONSTER[WorldSfx.monsterFamily(family)] or MONSTER.default
	local ev = MONSTER_EVENT_ALIAS[event or ""] or event or "aggro"
	return fam[ev] or MONSTER.default[ev] or (if ev == "step" then { { "giant.step", 0.4, 1.2 } } else MONSTER.default.aggro)
end

-- opts: rank (1-6), element (for elementals: its magic on top), volume, pitch
function WorldSfx.monster(family: string?, event: string?, at: any?, opts: any?): boolean
	local layers = WorldSfx.monsterCue(family, event)
	local o = withSize(opts)
	local any = playLayers(layers, at, o)
	if WorldSfx.monsterFamily(family) == "elemental" and opts and opts.element then
		local shape = if event == "attack" then "cast" elseif event == "death" then "explosion" elseif event == "hurt" then "impact" else "charge"
		WorldSfx.magic(opts.element, shape, at, { volume = (o.volume or 1) * 0.7, rank = opts.rank })
	end
	return any
end

-- a live monster's model (Kind, Rank and Gait attributes; Hunter/Monsters.build)
function WorldSfx.monsterOf(model: Instance, event: string, opts: any?): boolean
	local kind, rank, gait = nil, nil, nil
	pcall(function()
		kind = model:GetAttribute("Kind")
		rank = model:GetAttribute("Rank")
		gait = model:GetAttribute("Gait")
	end)
	local def = nil
	pcall(function()
		local hunter = service("ReplicatedStorage"):FindFirstChild("LifeSim")
		hunter = hunter and hunter:FindFirstChild("Hunter")
		local m = hunter and hunter:FindFirstChild("Monsters")
		local M = m and require(m :: any)
		def = M and M.DEFS and M.DEFS[kind]
	end)
	local o = table.clone(opts or {})
	o.rank = o.rank or rank
	return WorldSfx.monster(WorldSfx.monsterFamily(kind, def, gait), event, model, o)
end

-- a loop (a Gate's hum, a siren, the red Gate's drone): a handle to stop it
function WorldSfx.loop(name: string, at: any?, opts: any?): any?
	local layers = CUES[name]
	local soundName = if layers then layers[1][1] else name
	local o = withSize(opts)
	-- (in a scene a glassy tone is voices, or something low)
	local under = if CAST.loop and (now() < filmed or o.cast) then CAST.loop[soundName] else nil
	if under then
		soundName, o.volume, o.pitch = under[1], (o.volume or 1) * under[2], under[3]
	end
	if not SOUNDS[soundName] then
		return nil
	end
	local entry = playSound(soundName, at, (o.volume or 1) * ((layers and layers[1][2]) or 1), o.pitch or 1, true, o)
	if not entry then
		return nil
	end
	local s = entry.sound
	local fade = opts and opts.fadeIn
	if fade and fade > 0 then
		pcall(function()
			local target = s.Volume
			s.Volume = 0
			game:GetService("TweenService"):Create(s, TweenInfo.new(fade), { Volume = target }):Play()
		end)
	end
	local handle: any = { sound = s, name = soundName }
	function handle.stop(_self: any, seconds: number?)
		if handle.stopped then
			return
		end
		handle.stopped = true
		local t = if type(_self) == "number" then _self else seconds
		if t and t > 0 then
			pcall(function()
				game:GetService("TweenService"):Create(s, TweenInfo.new(t), { Volume = 0 }):Play()
			end)
			task.delay(t, function()
				release(entry)
			end)
		else
			release(entry)
		end
	end
	handle.Destroy = handle.stop
	-- (false once the loop has let go of its place: stopped, or its holder destroyed and pruned)
	function handle.isActive(_self: any): boolean
		return not entry.gone
	end
	function handle.setVolume(_self: any, v: number)
		pcall(function()
        s.Volume=math.clamp(entry.baseVolume*v,0,.56)
		end)
	end
	if opts and type(opts.duration) == "number" and opts.duration > 0 then
		task.delay(opts.duration, function()
			handle:stop(0.6)
		end)
	end
	-- (a caller that wobbles PlaybackSpeed, as the old siren ping did, gets a gentle doppler)
	return setmetatable(handle, {
		__newindex = function(t, k, v)
			if k == "PlaybackSpeed" and type(v) == "number" then
				pcall(function()
					s.PlaybackSpeed = 1 + (v - 0.97) * 0.08
				end)
			else
				rawset(t, k, v)
			end
		end,
	})
end

function WorldSfx.gate(event: string, at: any?, opts: any?): any
	local name = "gate." .. tostring(event)
	if name == "gate.hum" or name == "gate.redDrone" then
		return WorldSfx.loop(name, at, opts)
	end
	local layers = CUES[name]
	if not layers then
		return false
	end
	if opts and type(opts.duration) == "number" then
		return repeating(layers, at, withSize(opts))
	end
	return playLayers(layers, at, withSize(opts))
end

function WorldSfx.city(event: string, at: any?, opts: any?): any
	local name = "city." .. tostring(event)
	if name == "city.siren" then
		return WorldSfx.loop(name, at, opts)
	end
	local layers = CUES[name]
	if not layers then
		return false
	end
	if opts and type(opts.duration) == "number" then
		return repeating(layers, at, opts)
	end
	return playLayers(layers, at, opts)
end

-- ·· footsteps: what a material sounds like underfoot, and one step on it ··
function WorldSfx.surfaceOf(material: any): string
	local name = if typeof(material) == "EnumItem" then material.Name elseif type(material) == "string" then material else ""
	return WorldSfx.SURFACE_OF[name] or (if table.find(WorldSfx.SURFACES, name) then name else "hard")
end
-- opts: run (a run is louder than a walk), weight (a big body is lower; 3+ a giant's thud),
-- volume, pitch, far
function WorldSfx.step(surface: any, at: any?, opts: any?): boolean
	local s = WorldSfx.surfaceOf(surface)
	local weight = (opts and tonumber(opts.weight)) or 1
	if weight >= 3 then
		s = "giant"
	end
	local layers = CUES["step." .. s]
	if not layers then
		return false
	end
	local o = table.clone(opts or {})
	o.volume = (o.volume or 1) * (if o.run then 1 else 0.72) * math.clamp(0.85 + weight * 0.15, 0.85, 1.4)
	o.pitch = (o.pitch or 1) * math.clamp(1.12 - weight * 0.1, 0.8, 1.1)
	o.prio = o.prio or 1
	return playLayers(layers, at, o)
end

-- ·· beds: an ambience loop heard everywhere (no place: 2D), on the Ambience bus and outside
-- the voice pool (a bed never takes a blow's place), at most MAX_BEDS at once. Returns a
-- handle: :setVolume(v, fade?), :stop(fade?), :isActive() ··
local beds: { any } = {}
function WorldSfx.bedCount(): number
	for i = #beds, 1, -1 do
		local ok, gone = pcall(function()
			return beds[i].sound.Parent == nil
		end)
		if not ok or gone then
			table.remove(beds, i)
		end
	end
	return #beds
end
function WorldSfx.bed(name: string, opts: any?): any?
	local def = SOUNDS[name]
	if not def or not WorldSfx.enabled then
		return nil
	end
	WorldSfx.start()
	if WorldSfx.bedCount() >= WorldSfx.MAX_BEDS then
		WorldSfx.stats.dropped += 1
		return nil
	end
	local id = WorldSfx.resolveId(pick(name, def)[1])
	if not id then
		return nil
	end
	local handle: any = { name = name }
	local ok = pcall(function()
		local s = Instance.new("Sound")
		s.Name = name
		s.SoundId = id
		s.Looped = true
		local lo, hi = def.pitch[1], def.pitch[2]
		s.PlaybackSpeed = math.clamp(((opts and opts.pitch) or 1) * (lo + rng:NextNumber() * (hi - lo)), 0.2, 3)
		handle.target = math.clamp(((opts and opts.volume) or 1) * (def.vol or 0.3), 0, 2)
		s.Volume = 0
		pcall(function()
			s.SoundGroup = buses.amb or group
		end)
		s.Parent = buses.amb or group
		handle.sound = s
		s:Play()
		-- (a loop starts at a random point of its recording, so two beds never line up)
		pcall(function()
			local len = s.TimeLength
			if type(len) == "number" and len > 4 then
				s.TimePosition = rng:NextNumber() * (len - 2)
			end
		end)
	end)
	if not ok or not handle.sound then
		WorldSfx.stats.failed += 1
		if handle.sound then
			pcall(handle.sound.Destroy, handle.sound)
		end
		return nil
	end
	table.insert(beds, handle)
	WorldSfx.stats.played += 1
	if WorldSfx.onPlay then
		pcall(WorldSfx.onPlay :: any, name, id, nil)
	end
	local tween: any = nil
	function handle.setVolume(_self: any, v: number, fade: number?)
		local goal = math.clamp(v * (def.vol or 0.3), 0, 2)
		handle.target = goal
		pcall(function()
			if tween then
				tween:Cancel()
			end
			if fade and fade > 0 then
				tween = game:GetService("TweenService"):Create(handle.sound, TweenInfo.new(fade), { Volume = goal })
				tween:Play()
			else
				handle.sound.Volume = goal
			end
		end)
	end
	function handle.stop(_self: any, fade: number?)
		if handle.stopped then
			return
		end
		handle.stopped = true
		local i = table.find(beds, handle)
		if i then
			table.remove(beds, i)
		end
		if fade and fade > 0 then
			pcall(function()
				game:GetService("TweenService"):Create(handle.sound, TweenInfo.new(fade), { Volume = 0 }):Play()
			end)
			task.delay(fade, function()
				pcall(handle.sound.Destroy, handle.sound)
			end)
		else
			pcall(handle.sound.Destroy, handle.sound)
		end
	end
	handle.Destroy = handle.stop
	function handle.isActive(_self: any): boolean
		return not handle.stopped and handle.sound.Parent ~= nil
	end
	handle:setVolume((opts and opts.volume) or 1, (opts and opts.fadeIn) or 0)
	return handle
end

-- ·· bosses ··
-- a voice for a world boss's id, a kind or a family (beast if nothing fits): voice, element
function WorldSfx.bossVoice(of: any): (string, string?)
	local k = if type(of) == "string" then string.lower(of) else ""
	if BOSS_VOICE[k] then
		return k, nil
	end
	local wb = WorldSfx.BOSS_OF[k]
	if wb then
		return wb[1], wb[2]
	end
	local fam = WorldSfx.monsterFamily(k)
	return FAMILY_BOSS_VOICE[fam] or "beast", nil
end
-- the layers of a boss event: event (BOSS_EVENTS), voice, move (windup / strike)
function WorldSfx.bossCue(event: string?, voice: string?, move: string?): any
	local v = BOSS_VOICE[voice or ""] or BOSS_VOICE.beast
	local ev = event or "roar"
	if ev == "roar" or ev == "growl" or ev == "step" then
		return v[ev]
	elseif ev == "hurt" then
		local out = {}
		for _, l in v.growl do
			table.insert(out, { l[1], (l[2] or 1) * 0.6, (l[3] or 1) * 1.12, l[4], l[5] })
		end
		return out
	elseif ev == "windup" or ev == "strike" then
		local m = BOSS_MOVE[move or ""] or BOSS_MOVE.slam
		return m[ev]
	elseif ev == "phase" then
		local out = table.clone(v.roar)
		table.insert(out, { "gate.whomp", 0.7, 0.8 })
		table.insert(out, { "air.pound", 0.6, 0.8, 0.05 })
		table.insert(out, { "boss.boom", 0.7, 1, 0.1 })
		table.insert(out, { "cine.gong", 0.25, 0.8, 0.2 })
		return out
	elseif ev == "rise" then
		local out = { { "boss.quake", 0.9 }, { "boss.avalanche", 0.6, 1, 0.3 } }
		for _, l in v.roar do
			table.insert(out, { l[1], l[2], l[3], (l[4] or 0) + 1.2, l[5] })
		end
		return out
	elseif ev == "death" then
		local out = {}
		for _, l in v.roar do
			table.insert(out, { l[1], (l[2] or 1) * 0.9, (l[3] or 1) * 0.72, l[4], l[5] })
		end
		table.insert(out, { "boss.crash", 0.9, 0.8, 0.6 })
		table.insert(out, { "boss.debris", 0.8, 1, 1 })
		table.insert(out, { "boss.quake", 0.7, 0.8, 1.2 })
		return out
	elseif ev == "sink" then
		return { { "boss.avalanche", 0.8, 0.8 }, { "earth.rumble", 0.7 } }
	end
	return v.roar
end
-- opts: voice (a BOSS_VOICE, a world boss's id or a kind), move, element (a wind-up charges in
-- it, a strike lands in it), rank, volume, pitch, near, far (a world boss is heard across the
-- city: 600 by default for its voice)
function WorldSfx.boss(event: string?, at: any?, opts: any?): boolean
	local o = table.clone(opts or {})
	local voice, element = WorldSfx.bossVoice(o.voice)
	element = o.element or element
	local layers = WorldSfx.bossCue(event, voice, o.move)
	if not layers then
		return false
	end
	o.far = o.far or 600
	o.near = o.near or 40
	o.prio = o.prio or 3
	local any = playLayers(layers, at, withSize(o))
	if element and element ~= "physical" and (event == "windup" or event == "strike" or event == "phase") then
		local shape = if event == "windup" then "charge" elseif event == "phase" then "nova" else "explosion"
		WorldSfx.magic(element, shape, at, { volume = (o.volume or 1) * 0.55, rank = o.rank or 5, far = o.far, near = o.near })
	end
	return any
end

-- ·· hushing: client/AbilitySfx speaks for a weapon buff's proc, so the stock sounds its picture
-- (client/CombatFx.proc) asks WorldSfx.play for stay quiet: everything asked while fn runs, and
-- (a mark's pop, which comes later) whatever is asked at that very spot for a few seconds.
-- AbilitySfx's own plays (WorldSfx.voice, WorldSfx.loop) are never hushed ··
local hushDepth = 0
local hushSpots: { any } = {}
function WorldSfx.hushed(fn: any, ...: any): (boolean, any)
	hushDepth += 1
	local ok, err = pcall(fn, ...)
	hushDepth -= 1
	return ok, err
end
function WorldSfx.hushAt(at: any, seconds: number)
	local p = positionOf(at)
	if p then
		table.insert(hushSpots, { at = p, untilT = now() + math.clamp(seconds, 0, 6) })
	end
end
function WorldSfx.isHushed(at: any?): boolean
	if hushDepth > 0 then
		return true
	end
	if #hushSpots == 0 then
		return false
	end
	local t = now()
	local p = positionOf(at)
	local hushed = false
	for i = #hushSpots, 1, -1 do
		local h = hushSpots[i]
		if t > h.untilT then
			table.remove(hushSpots, i)
		elseif p and (h.at - p).Magnitude < 0.5 then
			hushed = true
		end
	end
	return hushed
end

-- ·· voices: one sound of the bank, once, for a caller that mixes for itself (client/AbilitySfx).
-- opts: volume, pitch, prio (1-3: who makes way when MAX_VOICES are playing; the sound's own if
-- not given), near, far. Returns the voice (its gone flag turns true once it has stopped) or nil ··
function WorldSfx.voice(name: string, at: any?, opts: any?): any?
	if not SOUNDS[name] then
		return nil
	end
	return playSound(name, at, (opts and opts.volume) or 1, (opts and opts.pitch) or 1, nil, opts)
end
-- would this sound play here now (in its hearing range, not the same sound GAP seconds ago):
-- AbilitySfx asks before it makes room for one
function WorldSfx.audible(name: string, at: any?, opts: any?): boolean
	local def = SOUNDS[name]
	if not def or not WorldSfx.enabled then
		return false
	end
	if now() - (lastAt[name] or -1) < WorldSfx.GAP then
		return false
	end
	return not tooFar(at, (opts and type(opts.far) == "number" and opts.far) or def.range or 140)
end
function WorldSfx.stopVoice(entry: any, fade: number?)
	if type(entry) ~= "table" or entry.gone then
		return
	end
	if fade and fade > 0 and entry.sound then
		pcall(function()
			game:GetService("TweenService"):Create(entry.sound, TweenInfo.new(fade), { Volume = 0 }):Play()
		end)
		task.delay(fade, function()
			release(entry)
		end)
	else
		release(entry)
	end
end
function WorldSfx.has(name: string): boolean
	return SOUNDS[name] ~= nil
end

-- anything by name: a sound, a cue, "weapon.<family>.<event>", "magic.<element>.<shape>",
-- "monster.<family>.<event>", "gate.<event>", "city.<event>", or an asset id
function WorldSfx.play(name: any, at: any?, opts: any?): any
	if WorldSfx.isHushed(at) then
		return false
	end
	if type(name) == "number" then
		return WorldSfx.playId(name, at, opts)
	end
	if type(name) ~= "string" or name == "" then
		return false
	end
	if string.find(name, "://", 1, true) or string.match(name, "^%d+$") then
		return WorldSfx.playId(name, at, opts)
	end
	-- (a loop hands back its handle, truthy, so a caller can stop it)
	if CUES[name] then
		if LOOPING[name] then
			return WorldSfx.loop(name, at, opts) or false
		end
		if opts and type(opts.duration) == "number" then
			return repeating(CUES[name], at, opts)
		end
		return playLayers(CUES[name], at, opts)
	end
	if SOUNDS[name] then
		if LOOPING[name] then
			return WorldSfx.loop(name, at, opts) or false
		end
		return playSound(name, at, (opts and opts.volume) or 1, (opts and opts.pitch) or 1, nil, opts) ~= nil
	end
	local a, b, c = string.match(name, "^(%a+)[%.:]([%w_]+)[%.:]?([%w_]*)$")
	if a == "weapon" then
		return WorldSfx.weapon(b, if c ~= "" then c else "swing", at, opts)
	elseif a == "magic" then
		return WorldSfx.magic(b, if c ~= "" then c else "cast", at, opts)
	elseif a == "monster" then
		return WorldSfx.monster(b, if c ~= "" then c else "aggro", at, opts)
	elseif a == "gate" then
		return WorldSfx.gate(b, at, opts) ~= false
	elseif a == "city" then
		return WorldSfx.city(b, at, opts) ~= false
	elseif a == "boss" then
		return WorldSfx.boss(b, at, opts)
	elseif a == "step" then
		return WorldSfx.step(b, at, opts)
	elseif a and MAGIC[WorldSfx.element(a)] and (ELEMENT_ALIAS[a] or MAGIC[a]) then
		-- "fire.impact", "frost:nova"
		return WorldSfx.magic(a, b, at, opts)
	end
	return false
end

-- the old sound files SkillFx and others still name (rbxasset://sounds/*.wav, which the client
-- no longer ships) play the bank's sound for what they were used for
WorldSfx.LEGACY_SOUND = {
	["rbxasset://sounds/swordslash.wav"] = "blade.swish",
	["rbxasset://sounds/swordlunge.wav"] = "thrust.swish",
	["rbxasset://sounds/electronicpingshort.wav"] = "arcane.burst",
	["rbxasset://sounds/collide.wav"] = "earth.crack",
	["rbxasset://sounds/unsheath.wav"] = "blade.draw",
}

-- an asset id as it is (a SoundId the bank doesn't know)
function WorldSfx.playId(id: any, at: any?, opts: any?): boolean
	local legacy = type(id) == "string" and WorldSfx.LEGACY_SOUND[id]
	if legacy then
		local o = table.clone(opts or {})
		-- (the old ping was pitched all over the place; a recording takes a narrower range)
		o.pitch = math.clamp(o.pitch or 1, 0.6, 1.6)
		return playSound(legacy, at, o.volume or 1, o.pitch) ~= nil
	end
	local resolved = WorldSfx.resolveId(id)
	if not resolved then
		return false
	end
	if not SOUNDS[resolved] then
		SOUNDS[resolved] = { vol = 1, pitch = { 1, 1 }, range = 200, v = { { resolved, "(asset id)" } } }
	end
	return playSound(resolved, at, (opts and opts.volume) or 1, (opts and opts.pitch) or 1) ~= nil
end

-- stop everything (a cutscene skipped, the city left)
function WorldSfx.stopAll()
	for i = #active, 1, -1 do
		release(active[i])
	end
end

function WorldSfx.activeCount(): number
	return #active
end

-- every id in the bank (tests, the verifier)
function WorldSfx.ids(): { any }
	local out = {}
	for name, def in SOUNDS do
		for _, v in def.v do
			if v[2] ~= "(asset id)" then
				table.insert(out, { name = name, id = v[1], label = v[2] })
			end
		end
	end
	return out
end

return WorldSfx
