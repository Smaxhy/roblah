--[[
	ABILITY SOUNDS (BitLeveling): what every move sounds like, beat by beat, on this client, and
	the weapon buffs' procs, the combos between moves and the skill bar's blips. client/SkillFx
	draws the moves and client/CombatFx the procs; this is their sound (client/HunterLive hands
	both the same server events, at the same beats).

		AbilitySfx.init(opts?)        -- { me = UserId, phone = bool? } (any call starts it)
		AbilitySfx.cast(d)            -- fx "abilityCast": the WIND-UP, while the move gathers
		AbilitySfx.play(d)            -- fx "ability": the RELEASE now, the IMPACT where and when it
		                                 lands (SkillFx's landing: a projectile's flight, a move's
		                                 delay), a TAIL after a big one, a channel's loop
		AbilitySfx.tick(d)            -- fx "abilityTick": a construct's blow, a storm's bolt
		AbilitySfx.beat(d)            -- fx "play": a beat of a move's own way (client/PlayVoices)
		AbilitySfx.proc(d, draw?)     -- fx "proc": a weapon buff's proc or a combo; draw (CombatFx.proc)
		                                 runs hushed, so its stock sounds don't double these
		AbilitySfx.dmg(d)             -- fx "dmg": a move's blow landing on one more foe
		AbilitySfx.cooldown(slot, left), AbilitySfx.noMana(slot), AbilitySfx.notReady(slot)    -- the skill bar's blips
		AbilitySfx.cue(move, beat) -> layers    -- what a beat plays (beat: windup, release, impact, tail)
		AbilitySfx.procCue(kind, combo?) -> layers

	THE CUES. A move's sound is built from its element x its shape x its tier:
	  element  a wind-up of its own (fire licks, ice crackling, a buzzing charge, a wind suck...),
	           its WorldSfx magic cues ("@cast", "@impact", "@nova"...), a loop for its channels
	           and a tail
	  shape    a group: bolt (projectile, volley), beam (lance, wave, chain), burst (nova,
	           shockwave, cone), blast (meteor, eruption, implode, pillar, smite, spikes), strike
	           (strike, slash), slam (leap), zone (rain, field, storm, orbit), guard (dome, ward,
	           wall), buff (aura, haste), curse, heal (motes, renew, cleanse), dash, blink, taunt,
	           summon (construct): each its own release and impact
	  tier     E light (a quick hit, higher), S big (lower, louder, longer): a riser under the
	           wind-up from C, the heavy release from B, a heavy impact from A, a tail from A,
	           and an S-rank's bass drop; an ultimate (G, or S-rank) also rings the cinematic
	           stinger (heard everywhere by its caster) and ducks the small sounds under it
	A weapon art (`family`) adds its family's flourish (blade, heavy, pole, spin, bow, knife, chain,
	magic, bell, fist, shield) and the weapon's own swing and hit; a launcher (`launch`) the launch,
	an aerial finisher (`aerial`) the slam. A signature move (`fx`) can take its own cue for any
	beat (SIGNATURE below). Every sound is a WorldSfx bank sound (docs/SFX.md lists every id).

	THE MIX. Every layer is a WorldSfx voice in the world's SoundGroup (the Effects volume
	setting; Reduced motion never mutes a sound). At most VOICES ability sounds at once (fewer on
	a phone): a new one makes way by stopping the oldest of the least important, never one more
	important than itself (priority: 3 an ultimate, an S or A-rank move, your own combos; 2 a
	mid move, your own moves and procs; 1 a small move or another Hunter's proc). The same cue
	plays at most PER_SECOND times a second, one Hunter's moves start at most CASTER_PER_SECOND
	layers a second, channels loop at most CHANNELS at once, and while an ultimate rings the
	small sounds play at DUCK of their level.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilitySfx = {}

AbilitySfx.VOICES = 24 -- ability sounds at once (of WorldSfx.MAX_VOICES): 16 on a phone
AbilitySfx.PHONE_VOICES = 16
AbilitySfx.PER_SECOND = 4 -- the same cue (one proc kind, one move's impact) at most this often a second
AbilitySfx.CASTER_PER_SECOND = 16 -- layers one Hunter's moves may start in a second (12 on a phone)
AbilitySfx.CHANNELS = 4 -- channel loops at once
AbilitySfx.DUCK = 0.55 -- the small sounds' level while an ultimate rings
AbilitySfx.DUCK_TIME = 2.6
AbilitySfx.READY_MIN = 1.5 -- a cooldown shorter than this doesn't blip when it's over
AbilitySfx.enabled = true
AbilitySfx.stats = { played = 0, evicted = 0, capped = 0, held = 0, rated = 0, ducked = 0, loops = 0, cappedByPrio = { 0, 0, 0 }, evictedByPrio = { 0, 0, 0 } }
AbilitySfx.onLayer = nil :: ((name: string, prio: number, volume: number, at: any) -> ())? -- (tests)

local W: any = nil
local Abilities: any = nil
local me: number? = nil
local phone = false
local started = false

local function clock(): number
	return os.clock()
end

-- ── what a move is made of ──────────────────────────────────────────────────
-- the element's sound key (Abilities' elements and WorldSfx's aliases)
local KEY = {
	fire = "fire", frost = "frost", ice = "frost", lightning = "lightning", electric = "lightning",
	wind = "wind", air = "wind", earth = "earth", stone = "earth", water = "water", holy = "holy",
	light = "holy", void = "void", dark = "void", shadow = "void", venom = "venom", poison = "venom",
	mana = "arcane", arcane = "arcane", magic = "arcane", life = "life", healing = "life",
	nature = "life", sound = "sonic", sonic = "sonic", physical = "physical", steel = "physical",
	none = "physical", grave = "grave",
}
AbilitySfx.KEY = KEY
-- each element: its wind-up, its channel's loop, its tail, and its WorldSfx magic element
local EL = {
	fire = { windup = "ab.fire.windup", loop = "ab.beam.fire", tail = "fire.sizzle", magic = "fire" },
	frost = { windup = "ab.frost.windup", loop = "ab.beam.frost", tail = "frost.chill", magic = "frost" },
	lightning = { windup = "ab.volt.windup", loop = "ab.beam.volt", tail = "thunder", magic = "lightning" },
	wind = { windup = "ab.wind.windup", loop = "ab.beam.wind", tail = "wind.big", magic = "wind" },
	earth = { windup = "ab.earth.windup", loop = "ab.beam.earth", tail = "ab.debris", magic = "earth" },
	water = { windup = "ab.water.windup", loop = "ab.beam.water", tail = "water.flow", magic = "water" },
	holy = { windup = "ab.holy.windup", loop = "ab.beam.holy", tail = "holy.choir", magic = "holy" },
	void = { windup = "ab.void.windup", loop = "ab.beam.void", tail = "void.whisper", magic = "void" },
	arcane = { windup = "ab.arcane.windup", loop = "ab.beam.arcane", tail = "arcane.shimmer", magic = "arcane" },
	grave = { windup = "ab.earth.windup", loop = "ab.beam.void", tail = "void.whisper", magic = "grave" },
	venom = { windup = "ab.venom.windup", loop = "ab.beam.energy", tail = "venom.bubble", magic = "venom" },
	life = { windup = "ab.life.windup", loop = "ab.beam.holy", tail = "heal.fall", magic = "healing" },
	sonic = { windup = "ab.sonic.windup", loop = "ab.beam.energy", tail = "bell.chime", magic = "sonic" },
	physical = { windup = "ab.steel.windup", loop = nil, tail = "ab.debris", magic = "physical" },
}
AbilitySfx.EL = EL
-- every SkillFx shape (Abilities.SHAPES) into a group that sounds alike
local GROUP = {
	projectile = "bolt", volley = "bolt", bolt = "bolt", missile = "bolt",
	lance = "beam", wave = "beam", chain = "beam", beam = "beam", ray = "beam",
	nova = "burst", shockwave = "burst", cone = "burst", burst = "burst",
	meteor = "blast", eruption = "blast", implode = "blast", pillar = "blast", smite = "blast", spikes = "blast",
	strike = "strike", slash = "strike",
	leap = "slam",
	rain = "zone", field = "zone", storm = "zone", orbit = "zone",
	dome = "guard", ward = "guard", wall = "guard",
	aura = "buff", haste = "buff", curse = "curse",
	motes = "heal", renew = "heal", cleanse = "heal",
	dash = "dash", blink = "blink", taunt = "taunt", construct = "summon",
}
AbilitySfx.GROUP = GROUP
-- a move whose shape isn't known, by its kind
local KIND_GROUP = {
	projectile = "bolt", beam = "beam", chain = "beam", aoe = "burst", strike = "strike", dash = "dash",
	blink = "blink", buff = "buff", heal = "heal", shield = "guard", zone = "zone", construct = "summon",
	taunt = "taunt",
}
-- the shapes that land round the caster (SkillFx's SELF_SHAPES)
local SELF_SHAPES = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = true }
-- a weapon art's flourish, by its family's category (WorldSfx.weaponCategory)
local FLOURISH = {
	blade = "ab.flourish.blade", heavy = "ab.flourish.heavy", thrust = "ab.flourish.pole",
	blunt = "ab.flourish.heavy", bow = "ab.flourish.bow", crossbow = "ab.flourish.bow",
	thrown = "ab.flourish.knife", chain = "ab.flourish.chain", staff = "ab.flourish.magic",
	fan = "ab.flourish.spin", holy = "ab.flourish.bell", fist = "ab.flourish.fist",
	claw = "ab.flourish.knife", shield = "ab.flourish.shield",
}
AbilitySfx.FLOURISH = FLOURISH

-- ── the cues ────────────────────────────────────────────────────────────────
-- a layer: { "sound" | "@shape" (the element's WorldSfx magic cue), vol?, pitch?, delay?, chance? }
-- what each group's release and impact are (the wind-up and the tail are the element's)
local RELEASE = {
	bolt = { { "ab.release", 0.75 }, { "@cast", 0.7 }, { "ab.whoosh", 0.8, 1, 0.03 } },
	beam = { { "ab.beam.start", 0.9 }, { "@beam", 0.8 } },
	burst = { { "ab.release", 0.7 }, { "@cast", 0.8 } },
	blast = { { "@cast", 0.8 }, { "ab.release", 0.6, 0.95 } },
	strike = { { "blade.swish", 0.9 }, { "@cast", 0.45 } },
	slam = { { "ab.dash", 0.9 }, { "ab.launch", 0.5, 1.1 } },
	zone = { { "@cast", 0.9 }, { "ab.release", 0.55, 0.95 } },
	guard = { { "ab.shield", 1 }, { "@buff", 0.6 } },
	buff = { { "ab.buff", 1 }, { "@buff", 0.6 } },
	curse = { { "void.whisper", 0.7 }, { "@cast", 0.8 }, { "ab.buff", 0.4, 0.8 } },
	heal = { { "ab.heal", 1 }, { "@heal", 0.7 } },
	dash = { { "ab.dash", 1 }, { "@cast", 0.4 } },
	blink = { { "ab.teleport", 1 }, { "@cast", 0.4 }, { "magic.poof", 0.5, 1, 0.15 } },
	taunt = { { "air.pound", 0.9 }, { "shield.hit", 0.6, 0.95 }, { "ab.flourish.shield", 0.5 } },
	summon = { { "ab.buff", 0.6, 0.85 }, { "arcane.morph", 0.7 }, { "@cast", 0.6 } },
}
AbilitySfx.RELEASE = RELEASE
-- "#hit": the move's weight (light E-D, medium C-B, heavy A-S); "#boom": a blast's weight
local IMPACT = {
	bolt = { { "#hit", 0.8 }, { "@impact", 0.9 } },
	beam = { { "@impact", 0.9 }, { "#hit", 0.6 } },
	burst = { { "ab.nova", 0.8 }, { "@nova", 0.8 } },
	blast = { { "#boom", 0.9 }, { "@explosion", 0.8 } },
	strike = { { "#hit", 0.9 }, { "@impact", 0.6 } },
	slam = { { "ab.slam", 1 }, { "ab.crack", 0.8, 1, 0.04 }, { "@impact", 0.5 } },
	zone = { { "@impact", 0.7 }, { "ab.hit.light", 0.5 } },
	guard = { { "shield.hit", 0.5, 1.1 }, { "@buff", 0.4, 1.1, 0.05 } },
	buff = { { "@buff", 0.5, 1.1 }, { "ab.charge", 0.3, 1.2 } },
	curse = { { "void.boom", 0.4, 1.2 }, { "@impact", 0.6 } },
	heal = { { "heal.fall", 0.7 }, { "@heal", 0.5 } },
	dash = { { "#hit", 0.7 }, { "@impact", 0.6 } },
	blink = { { "magic.poof", 0.7 }, { "ab.teleport", 0.4, 1.15 } },
	taunt = { { "ab.hit.light", 0.6 }, { "air.pound", 0.5, 1.1 } },
	summon = { { "@impact", 0.7 }, { "ab.hit", 0.6 } },
}
AbilitySfx.IMPACT = IMPACT
local GROUND = { pillar = true, spikes = true, eruption = true, meteor = true }

-- signature moves (an ability's `fx`): their own cue for a beat (the rest is their shape's)
local SIG: { [string]: any } = {
	fireball = { release = { { "fire.ball", 1 }, { "ab.whoosh", 0.7 } }, impact = { { "fire.burst", 1 }, { "ab.boom", 0.5, 1.1 }, { "fire.sizzle", 0.5, 1, 0.08 } } },
	frost_shard = { release = { { "frost.crackle", 0.7, 1.2 }, { "ab.whoosh", 0.8, 1.1 } }, impact = { { "frost.shatter", 1 }, { "ab.hit.light", 0.5 } } },
	mana_bolt = { release = { { "arcane.burst", 0.8 }, { "ab.whoosh", 0.7, 1.1 } }, impact = { { "arcane.burst", 0.9, 1.1 }, { "magic.poof", 0.5 } } },
	void_orb = { release = { { "void.reverse", 0.9 }, { "ab.whoosh", 0.6, 0.9 } }, impact = { { "void.boom", 1 }, { "ab.proc.drain", 0.4, 1.2 } } },
	explosive_arrow = { release = { { "bow.release", 1 }, { "ab.flourish.bow", 0.6 } }, impact = { { "fire.explode", 1 }, { "ab.boom", 0.8 } } },
	flame_lance = { release = { { "ab.beam.start", 0.8 }, { "fire.whoosh", 1 } }, impact = { { "fire.burst", 0.9 }, { "ab.hit.light", 0.5 } } },
	piercing_arrow = { release = { { "bow.release", 1 }, { "ab.whoosh", 0.8, 1.2 } }, impact = { { "arrow.hit", 1 }, { "ab.hit", 0.6 } } },
	skypierce = { release = { { "ab.beam.start", 1, 0.9 }, { "arcane.beam", 1 }, { "ab.release.heavy", 0.8 } }, impact = { { "arcane.blast", 1 }, { "ab.boom.big", 0.7 } } },
	chain_lightning = { release = { { "volt.zap", 1 }, { "volt.arc", 0.8 } }, impact = { { "volt.burst", 1 }, { "ab.proc.chain", 0.7, 1, 0.06 }, { "ab.proc.chain", 0.5, 1.1, 0.14 } } },
	static_spark = { release = { { "volt.static", 0.8, 1.2 }, { "volt.zap", 0.8 } }, impact = { { "ab.proc.chain", 0.9 }, { "ab.hit.light", 0.4 } } },
	phantom_dance = { release = { { "ab.teleport", 1 }, { "void.reverse", 0.8 } }, impact = { { "blade.hit", 0.8 }, { "void.boom", 0.7 }, { "ab.teleport", 0.5, 1.2, 0.1 } } },
	frost_nova = { release = { { "frost.chill", 1 } }, impact = { { "ab.nova", 0.8, 1.1 }, { "frost.cracks", 0.9 }, { "frost.shatter", 0.6, 1, 0.05 } } },
	thunderclap = { release = { { "volt.burst", 0.8 } }, impact = { { "volt.crack", 1 }, { "ab.nova", 0.7 }, { "thunder", 0.5, 1.05, 0.08 } } },
	inferno = { release = { { "ab.release.heavy", 1 }, { "fire.whoosh", 1, 0.85 } }, impact = { { "fire.explode", 1 }, { "ab.boom.big", 0.9 }, { "ab.nova", 0.6, 0.9 } } },
	dawnbreak = { release = { { "holy.swell", 1 } }, impact = { { "holy.swell", 0.8 }, { "ab.boom.big", 0.8 }, { "holy.choir", 0.6, 1, 0.1 } } },
	meteor = { release = { { "ab.whoosh.big", 1, 0.8 }, { "cine.meteor", 0.6 } }, impact = { { "cine.impact", 0.8 }, { "ab.boom.big", 1 }, { "ab.slam", 0.7 }, { "fire.explode", 0.6, 1, 0.03 } } },
	cataclysm = { release = { { "ab.whoosh.big", 1, 0.8 }, { "arcane.rise", 0.6 } }, impact = { { "ab.boom.big", 1 }, { "arcane.blast", 0.9 }, { "ab.slam", 0.6 } } },
	singularity = { release = { { "void.suck", 1, 0.85 }, { "ab.void.windup", 0.6, 0.8 } }, impact = { { "void.blast", 1 }, { "ab.boom.big", 0.7, 0.9 } } },
	gravity_well = { release = { { "void.suck", 1 }, { "ab.void.windup", 0.6 } } },
	earth_pillars = { impact = { { "earth.burst", 0.9 }, { "ab.crack", 0.9 }, { "ab.debris", 0.5, 1, 0.1 } } },
	earthsplitter = { release = { { "ab.slam", 0.8 }, { "heavy.whoosh", 0.7, 0.85 } }, impact = { { "earth.quake", 0.9 }, { "ab.crack", 1 }, { "ab.crack", 0.7, 0.9, 0.12 }, { "ab.debris", 0.6, 1, 0.2 } } },
	ice_spikes = { impact = { { "frost.shatter", 0.9 }, { "ab.crack", 0.6, 1.2 }, { "frost.cracks", 0.6 } } },
	pillar_of_light = { release = { { "holy.rise", 0.9 } }, impact = { { "holy.ding", 1 }, { "ab.boom", 0.6, 1.1 }, { "holy.chime", 0.5 } } },
	smite = { impact = { { "holy.ding", 1 }, { "ab.hit", 0.7 }, { "bell.hit", 0.5 } } },
	slam = { release = { { "heavy.whoosh", 0.9 } }, impact = { { "ab.slam", 1 }, { "ab.crack", 0.8 }, { "air.pound", 0.6 } } },
	rampart_slam = { impact = { { "ab.slam", 1 }, { "shield.hit", 0.6 }, { "ab.crack", 0.7 } } },
	leap_strike = { release = { { "ab.dash", 1 }, { "ab.launch", 0.6 } }, impact = { { "ab.slam", 1 }, { "ab.crack", 0.8 }, { "earth.crack", 0.6 } } },
	whirlwind = { release = { { "ab.flourish.spin", 1 }, { "heavy.whoosh", 0.7 } } },
	bladestorm = { release = { { "ab.flourish.spin", 1 }, { "ab.flourish.blade", 0.8, 1, 0.15 }, { "ab.flourish.spin", 0.7, 1.1, 0.35 } } },
	blade_flurry = { release = { { "ab.flourish.blade", 1 }, { "blade.swish", 0.8, 1.1, 0.08 }, { "blade.swish", 0.7, 1.2, 0.16 } }, impact = { { "blade.hit", 1 }, { "ab.hit.light", 0.6, 1, 0.08 }, { "ab.hit.light", 0.5, 1.1, 0.16 } } },
	cleave = { release = { { "heavy.whoosh", 1 }, { "ab.flourish.heavy", 0.7 } }, impact = { { "heavy.hit", 0.9 }, { "ab.hit", 0.7 } } },
	rising_cut = { release = { { "ab.flourish.blade", 0.9 }, { "ab.launch", 0.7 } } },
	crippling_strike = { impact = { { "blade.hit", 1 }, { "ab.hit", 0.8 } } },
	silent_verdict = { release = { { "ab.teleport", 0.8 }, { "void.whisper", 0.6 } }, impact = { { "ab.proc.execute", 1 }, { "blade.hit", 0.8 }, { "void.blast", 0.6, 1, 0.05 } } },
	assassinate = { release = { { "ab.teleport", 0.9, 0.9 }, { "void.reverse", 0.6 } }, impact = { { "ab.proc.execute", 0.9 }, { "blade.hit", 0.8 } } },
	shadow_step = { release = { { "ab.teleport", 1, 1.05 }, { "void.reverse", 0.6 } } },
	blink = { release = { { "ab.teleport", 1 }, { "arcane.morph", 0.6 } } },
	arcane_step = { release = { { "ab.teleport", 1, 1.1 }, { "arcane.morph", 0.5 } } },
	smoke_bomb = { release = { { "magic.poof", 1 }, { "ab.teleport", 0.6, 0.9 } } },
	gale_step = { release = { { "ab.dash", 1 }, { "wind.burst", 0.6, 1.1 } } },
	backstep_shot = { release = { { "ab.dash", 1 }, { "bow.release", 0.8, 1, 0.1 } } },
	shoulder_charge = { release = { { "ab.dash", 1 }, { "armor.rattle", 0.6 } }, impact = { { "shield.hit", 0.9 }, { "ab.hit", 0.8 } } },
	bulwark_charge = { release = { { "ab.dash", 1, 0.95 }, { "armor.rattle", 0.7 } }, impact = { { "shield.hit", 1 }, { "ab.hit", 0.8 } } },
	shield_bash = { release = { { "ab.flourish.shield", 1 } }, impact = { { "shield.hit", 1 }, { "ab.hit", 0.7 } } },
	shield_wall = { release = { { "ab.shield", 1 }, { "shield.hit", 0.6 } } },
	aegis = { release = { { "holy.swell", 0.8 }, { "ab.shield", 1 }, { "ab.flourish.bell", 0.6 } } },
	war_cry = { release = { { "air.pound", 1 }, { "ab.buff", 0.8 }, { "shield.hit", 0.5, 0.9 } } },
	bastion = { release = { { "earth.quake", 0.8 }, { "shield.hit", 0.8 }, { "ab.flourish.shield", 0.8 } } },
	multishot = { release = { { "bow.release", 1 }, { "bow.release", 0.8, 1.08, 0.06 }, { "bow.release", 0.7, 0.95, 0.12 } } },
	fan_of_knives = { release = { { "ab.flourish.knife", 1 }, { "thrown.whoosh", 0.8, 1.1, 0.05 }, { "thrown.whoosh", 0.7, 1.2, 0.1 } } },
	wind_blades = { release = { { "wind.burst", 0.9 }, { "ab.whoosh", 0.7, 1.1, 0.06 }, { "ab.whoosh", 0.6, 1.2, 0.12 } } },
	arrow_rain = { release = { { "bow.release", 1 }, { "ab.whoosh", 0.7, 1.1, 0.1 } }, impact = { { "arrow.hit", 0.9 }, { "arrow.hit", 0.7, 1.1, 0.1 }, { "arrow.hit", 0.6, 0.95, 0.2 } } },
	starfall_volley = { release = { { "holy.rise", 0.9 }, { "ab.whoosh", 0.7, 1.1, 0.1 } }, impact = { { "holy.ding", 0.9 }, { "arrow.hit", 0.6, 1.1, 0.08 }, { "holy.ding", 0.6, 1.15, 0.18 } } },
	thunderstorm = { release = { { "thunder", 0.7 }, { "volt.static", 0.8 } } },
	blizzard = { release = { { "wind.big", 0.7 }, { "frost.chill", 0.9 } } },
	tempest = { release = { { "wind.big", 1 }, { "ab.wind.windup", 0.6 } } },
	ring_of_fire = { release = { { "fire.whoosh", 1 }, { "fire.burst", 0.7 } } },
	venom_mist = { release = { { "venom.spray", 1 }, { "ab.venom.windup", 0.6 } } },
	sanctuary = { release = { { "holy.chime", 1 }, { "ab.shield", 0.6 } } },
	warding_sigil = { release = { { "holy.chime", 0.9 }, { "ab.shield", 0.7 } } },
	snare_trap = { release = { { "arcane.morph", 0.8 }, { "chain.rattle", 0.7 } } },
	purifying_wave = { release = { { "water.flow", 0.6 }, { "holy.chime", 0.8 } }, impact = { { "ab.nova", 0.6, 1.15 }, { "holy.ding", 0.7 } } },
	stone_skin = { release = { { "earth.rumble", 0.8 }, { "ab.shield", 0.9 } } },
	iron_resolve = { release = { { "armor.rattle", 0.9 }, { "ab.shield", 0.8 } } },
	mana_armour = { release = { { "arcane.morph", 0.8 }, { "ab.shield", 0.9 } } },
	afterimage = { release = { { "ab.teleport", 0.6, 1.2 }, { "ab.buff", 0.9 } } },
	eagle_eye = { release = { { "ab.buff", 0.9 }, { "bow.draw", 0.7 } } },
	stone_colossus = { release = { { "earth.rumble", 1 }, { "golem.grind", 0.8 }, { "ab.slam", 0.6, 1, 0.3 } } },
	mana_hawk = { release = { { "flier.flap", 0.8 }, { "arcane.shimmer", 0.7 } } },
	mon_rakan_king_of_beasts = { impact = { { "ab.nova", 0.9 }, { "air.pound", 0.8 }, { "beast.attack", 0.5 } } },
	mon_rakan_fang_of_the_king = { release = { { "ab.beam.start", 0.8 }, { "ab.flourish.blade", 1 } } },
	mon_rakan_thousand_fangs = { release = { { "ab.flourish.knife", 1 }, { "thrown.whoosh", 0.8, 1.1, 0.05 }, { "thrown.whoosh", 0.7, 1.2, 0.1 } } },
	mon_sillad_absolute_zero = { impact = { { "frost.cracks", 1 }, { "frost.shatter", 0.9, 0.85 }, { "ab.combo.shatter", 0.7 } } },
	mon_sillad_glacier_lance = { release = { { "ab.beam.start", 0.9 }, { "frost.chill", 1 } }, impact = { { "frost.shatter", 1, 0.85 }, { "ab.crack", 0.6, 1.2 } } },
	mon_sillad_hall_of_winter = { release = { { "ab.shield", 1 }, { "frost.cracks", 0.7 } } },
	mon_sillad_frozen_court = { release = { { "frost.chill", 1 }, { "golem.grind", 0.5 } } },
	mon_legia_footfall = { impact = { { "giant.step", 1 }, { "ab.slam", 1 }, { "earth.quake", 0.8 } } },
	mon_legia_mountain_rising = { impact = { { "earth.burst", 1 }, { "ab.crack", 1 }, { "ab.debris", 0.8, 1, 0.15 } } },
	mon_legia_earthen_fist = { impact = { { "ab.hit.heavy", 1 }, { "earth.burst", 0.8 }, { "ab.crack", 0.6 } } },
	mon_legia_the_beginning = { impact = { { "earth.quake", 1 }, { "ab.boom.big", 0.8 } } },
	mon_legia_stone_titan = { release = { { "earth.rumble", 1 }, { "golem.grind", 0.8 }, { "ab.slam", 0.6, 1, 0.3 } } },
	mon_querehsha_queens_plague = { impact = { { "venom.squish", 0.8 }, { "void.blast", 0.6 }, { "ab.boom", 0.6 } } },
	mon_querehsha_queen_of_insects = { release = { { "insect.buzz", 0.8 }, { "venom.bubble", 0.6 }, { "ab.buff", 0.5, 0.85 } } },
	mon_querehsha_living_hive = { release = { { "insect.buzz", 0.8 }, { "venom.bubble", 0.6 } } },
	mon_tarnak_body_of_iron = { release = { { "armor.rattle", 1 }, { "ab.buff", 0.7, 0.85 } }, impact = { { "ab.nova", 0.8 }, { "shield.hit", 0.8, 0.85 } } },
	mon_tarnak_iron_rampage = { release = { { "ab.dash", 1, 0.9 }, { "armor.rattle", 0.7 } }, impact = { { "heavy.hit", 1 }, { "ab.hit.heavy", 0.8 } } },
	mon_tarnak_unbroken = { release = { { "ab.shield", 1, 0.9 }, { "shield.hit", 0.7, 0.85 } } },
	mon_tarnak_horde_call = { release = { { "armor.rattle", 1 }, { "air.pound", 0.6 } } },
	mon_tarnak_endless_horde = { release = { { "armor.rattle", 1 }, { "air.pound", 0.7 }, { "ab.charge.big", 0.5 } } },
}
AbilitySfx.SIGNATURE = SIG

-- the weapon buffs' procs (Hunter/WeaponBuffs, server/HunterLive procFx): kind -> what it is
AbilitySfx.PROC_NAMES = {
	chain = "chain zap", burst = "nova burst", mark = "mark pop", echo = "echo", heal = "lifesteal",
	shield = "ward", execute = "execute", slash = "finisher", ground = "nova burst", gone = "vanish",
}
local PROC = {
	chain = { { "ab.proc.chain", 1 }, { "@impact", 0.45, 1.1, 0.02 } },
	burst = { { "ab.proc.burst", 1 }, { "@nova", 0.6 } },
	gone = { { "blade.swish", 0.5, 0.7 }, { "ab.proc.mark.set", 0.5, 0.8 } },
	ground = { { "ab.proc.burst", 0.7, 0.85 }, { "@nova", 0.5 } },
	slash = { { "ab.proc.finisher", 1 }, { "blade.swish", 0.6, 1.1 }, { "@impact", 0.4, 1, 0.05 } },
	mark = { { "ab.proc.mark.set", 1 } }, -- (set now; it pops later: MARK_POP)
	heal = { { "ab.proc.drain", 1 }, { "heal.sparkle", 0.5, 1.1, 0.12 } },
	shield = { { "ab.proc.ward", 1 }, { "ab.shield", 0.6, 1.1 } },
	execute = { { "ab.proc.execute", 1 }, { "ab.hit.heavy", 0.8, 1, 0.01 }, { "volt.crack", 0.4, 1.3, 0.02 } },
	echo = { { "ab.proc.echo", 0.9 }, { "blade.swish", 0.6, 1.15, 0.1 }, { "blade.swish", 0.45, 1.25, 0.2 }, { "@impact", 0.4, 1, 0.1 } },
}
AbilitySfx.PROC = PROC
local MARK_POP = { { "ab.proc.mark", 1 }, { "@impact", 0.7 }, { "ab.hit", 0.6 } }
AbilitySfx.MARK_POP = MARK_POP
-- the combos between moves (server/HunterLive combo: a proc with `combo`)
local COMBO = {
	shatter = { { "ab.combo.shatter", 1 }, { "frost.shatter", 0.8, 0.9, 0.02 }, { "volt.zap", 0.5, 1.2 } },
	spread = { { "ab.combo.spread", 0.9 }, { "fire.whoosh", 0.6, 1.1, 0.04 } },
	aerial = { { "ab.aerial", 1 }, { "ab.hit.heavy", 0.8, 1, 0.03 }, { "@impact", 0.5, 1, 0.03 } },
	launch = { { "ab.launch", 1 }, { "ab.hit", 0.6 } },
}
AbilitySfx.COMBO = COMBO
-- the skill bar (heard everywhere, quietly): a move ready again (each slot its own pitch), no mana
local UI = {
	ready = { { "ab.ui.ready", 0.8 }, { "ab.ui.ready.chime", 0.5, 1.1, 0.03 } },
	noMana = { { "ab.ui.nomana", 1 }, { "ab.ui.fizzle", 0.6, 1, 0.02 } },
	press = { { "ab.whoosh", 0.5, 1.35 } },
	notReady = { { "ab.ui.nomana", 0.7, 1.35 }, { "ab.ui.nomana", 0.5, 1.2, 0.07 } },
}
AbilitySfx.UI = UI
local SLOT_PITCH = { Q = 1, E = 1.06, R = 1.12, T = 1.18, G = 0.9 }
-- the sounds worth loading before the first fight (the rest load the first time they play)
AbilitySfx.PRELOAD = { "ab.release", "ab.whoosh", "ab.hit", "ab.hit.light", "ab.charge", "ab.ui.ready", "ab.ui.nomana" }

-- ── resolving a beat ────────────────────────────────────────────────────────
local function abilitiesModule(): any
	if Abilities == nil then
		Abilities = false
		pcall(function()
			Abilities = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities") :: any)
		end)
	end
	return if Abilities then Abilities else nil
end
local function world(): any
	if W == nil then
		W = false
		pcall(function()
			W = require((script :: any).Parent:WaitForChild("WorldSfx") :: any)
		end)
	end
	return if W then W else nil
end
local function moveOf(m: any): any
	if type(m) == "table" then
		return m
	end
	local A = abilitiesModule()
	return if A and type(m) == "string" then A.byId[m] else nil
end

function AbilitySfx.keyOf(element: any): string
	return KEY[string.lower(tostring(element or "physical"))] or "arcane"
end
function AbilitySfx.groupOf(ab: any, shape: string?): string
	local s = shape or (ab and ab.shape)
	return GROUP[s or ""] or KIND_GROUP[(ab and ab.kind) or ""] or "burst"
end
-- 1 light (E, D), 2 medium (C, B), 3 heavy (A, S)
local function weightOf(tier: number): number
	return if tier >= 5 then 3 elseif tier >= 3 then 2 else 1
end
local HIT = { "ab.hit.light", "ab.hit", "ab.hit.heavy" }

local function bigOf(tier: number, slot: string?): boolean
	return tier >= 6 or slot == "G"
end
-- an ULTIMATE's own voice, by class: the stinger at the class's own pitch and one more sound on
-- top of it as it goes off, and a boom where it lands at every rank (an S-rank's bass drop
-- below it), so a Tanker's quake, a Mage's falling star and a Healer's choir don't sound alike
AbilitySfx.ULT_VOICE = {
	fighter = { pitch = 0.86, extra = { "ab.release.heavy", 0.75, 0.9, 0.05 } },
	mage = { pitch = 1.14, extra = { "ab.charge.big", 0.55, 1.25, 0 } },
	assassin = { pitch = 1.28, extra = { "ab.whoosh.big", 0.7, 1.3, 0.03 } },
	tanker = { pitch = 0.72, extra = { "ab.crack", 0.85, 0.8, 0.06 } },
	ranger = { pitch = 1.04, extra = { "ab.whoosh.big", 0.7, 0.95, 0.08 } },
	healer = { pitch = 1.2, extra = { "ab.charge", 0.6, 1.35, 0 } },
}

-- an ULTIMATE's landing in its element: one more sound under the boom, so a fire ultimate
-- erupts, a lightning one cracks the sky and an earth one shakes the ground
AbilitySfx.ULT_ELEMENT = {
	fire = { "fire.explode", 0.6, 0.8, 0.05 }, frost = { "frost.shatter", 0.6, 0.75, 0.05 },
	lightning = { "thunder", 0.7, 0.9, 0.04 }, wind = { "wind.big", 0.7, 0.8, 0.03 },
	earth = { "boss.quake", 0.5, 1.05, 0.04 }, water = { "water.boom", 0.7, 0.85, 0.03 },
	holy = { "holy.choir", 0.5, 1, 0.1 }, void = { "void.boom", 0.7, 0.8, 0.03 }, grave = { "boss.quake", 0.5, 0.9, 0.04 },
	arcane = { "arcane.blast", 0.6, 0.85, 0.03 }, venom = { "venom.spray", 0.6, 0.8, 0.03 },
	life = { "holy.swell", 0.6, 1, 0.05 }, sonic = { "bell.ring", 0.55, 0.8, 0.02 },
	physical = { "boss.boom", 0.55, 1.05, 0.03 },
}

-- the raw layers of a beat (with "@shape", "#hit" and "#boom" still in them)
local function rawBeat(ab: any, beat: string, o: any?): { any }
	o = o or {}
	local tier = math.clamp(tonumber(o.tier or (ab and ab.tier)) or 1, 1, 6)
	local slot = o.slot or (ab and ab.slot)
	local key = AbilitySfx.keyOf(o.element or (ab and ab.element))
	local el = EL[key]
	local shape = (ab and ab.shape) or o.shape
	local group = AbilitySfx.groupOf(ab, shape)
	local big = bigOf(tier, slot)
	local sig = ab and ab.fx and SIG[ab.fx]
	local out = {}
	local function add(list: any)
		for _, l in list do
			table.insert(out, l)
		end
	end
	if beat == "windup" then
		if sig and sig.windup then
			add(sig.windup)
		else
			table.insert(out, { el.windup, if tier <= 2 then 0.7 else 0.9 })
			if group == "heal" or group == "buff" or group == "guard" then
				table.insert(out, { "@charge", 0.45 })
			elseif key ~= "physical" then
				table.insert(out, { "@charge", if tier <= 2 then 0.4 else 0.6 })
			end
			if ab and ab.family and key ~= "physical" then
				table.insert(out, { "ab.steel.windup", 0.45 })
			end
		end
		if tier >= 3 then
			table.insert(out, { "ab.charge", 0.45 + 0.08 * (tier - 3) })
		end
		if tier >= 5 or big then
			table.insert(out, { "ab.charge.big", if big then 0.85 else 0.65 })
		end
	elseif beat == "release" then
		if sig and sig.release then
			add(sig.release)
		else
			add(RELEASE[group] or RELEASE.burst)
			if group == "bolt" then
				if tier >= 5 then
					table.insert(out, { "ab.whoosh.big", 0.8, 1, 0.04 })
				end
				if shape == "volley" or (ab and (tonumber(ab.count) or 1) > 1) then
					table.insert(out, { "ab.whoosh", 0.6, 1.1, 0.12 })
					table.insert(out, { "ab.whoosh", 0.5, 0.95, 0.22, 0.7 })
				end
			elseif group == "strike" and tier >= 4 then
				table.insert(out, { "heavy.whoosh", 0.7, 0.95 })
			elseif group == "blast" and shape == "meteor" then
				table.insert(out, { "ab.whoosh.big", 0.9, 0.85, 0.1 })
			end
		end
		if tier >= 4 and group ~= "heal" and group ~= "buff" and group ~= "blink" then
			table.insert(out, { "ab.release.heavy", 0.45 + 0.1 * (tier - 4) })
		end
		if ab and ab.family then
			table.insert(out, { "~swing", 0.8 })
			table.insert(out, { FLOURISH[o.category or "blade"] or "ab.flourish.blade", 0.85, 1, 0.02 })
		end
		if big then
			-- (the cinematic stinger: its caster hears it everywhere; an ultimate's at its class's
			-- pitch, with its class's own sound on top)
			local voice = slot == "G" and ab and AbilitySfx.ULT_VOICE[ab.class or ""]
			table.insert(out, { "ab.ult.stinger", 0.85, if voice then voice.pitch else 1, 0, nil, "flat" })
			if voice then
				table.insert(out, table.clone(voice.extra))
			end
		end
	elseif beat == "impact" then
		if sig and sig.impact then
			add(sig.impact)
		else
			add(IMPACT[group] or IMPACT.burst)
			if group == "blast" and GROUND[shape or ""] then
				table.insert(out, { "ab.crack", 0.8, 1, 0.03 })
			end
			if group == "burst" and tier >= 4 then
				table.insert(out, { "#hit", 0.6 })
			end
		end
		if ab and ab.family then
			table.insert(out, { "~hit", 0.6, 1, 0.01 })
		end
		if ab and ab.launch then
			table.insert(out, { "ab.launch", 0.9, 1, 0.05 })
		end
		if ab and ab.aerial then
			table.insert(out, { "ab.aerial", 0.9 })
		end
		if tier < 6 and slot == "G" then
			-- (every ultimate lands with a boom, whatever its rank)
			table.insert(out, { "ab.bassdrop", 0.55, 1.15, 0.02, nil, "bass" })
		end
		if big and AbilitySfx.ULT_ELEMENT[key] then
			table.insert(out, table.clone(AbilitySfx.ULT_ELEMENT[key]))
		end
		if tier >= 6 then
			table.insert(out, { "ab.bassdrop", 0.8, 1, 0.02, nil, "bass" })
			if phone or o.phone then
				-- (a phone's speaker drops the sub: a mid boom says it instead)
				table.insert(out, { "ab.boom", 0.35, 1.1, 0.02 })
			end
		end
	elseif beat == "tail" then
		if sig and sig.tail then
			add(sig.tail)
		elseif tier >= 5 or big then
			table.insert(out, { el.tail, 0.6, 1, 0.25 })
			if (group == "blast" or group == "slam" or group == "burst") and el.tail ~= "ab.debris" then
				table.insert(out, { "ab.debris", 0.55, 1, 0.3 })
			end
			if big then
				table.insert(out, { "ab.drop.sweep", 0.55, 1, 0.12 })
			end
		end
	end
	return out
end

-- expand "@shape" (the element's WorldSfx magic cue), "#hit"/"#boom" (the move's weight) and
-- "~swing"/"~hit" (a weapon art's own weapon) into sounds of the bank: { name, vol, pitch,
-- delay, chance, tag }
local function expand(layers: { any }, magic: string, weight: number, family: string?, out: { any }?, depth: number?): { any }
	out = out or {}
	local Wd = world()
	for _, l in layers do
		local name, lv, lp, ld, chance, tag = l[1], l[2] or 1, l[3] or 1, l[4] or 0, l[5], l[6]
		local sub = nil
		local first = string.sub(name, 1, 1)
		if first == "@" and Wd then
			sub = Wd.magicCue(magic, string.sub(name, 2))
		elseif first == "~" and Wd then
			sub = Wd.weaponCue(family, string.sub(name, 2))
		elseif name == "#hit" then
			name = HIT[weight]
		elseif name == "#boom" then
			name = if weight >= 3 then "ab.boom.big" else "ab.boom"
		end
		if sub then
			if (depth or 0) < 3 then
				local inner = expand(sub, magic, weight, family, nil, (depth or 0) + 1)
				for _, s in inner do
					table.insert(out :: any, { s[1], s[2] * lv, s[3] * lp, s[4] + ld, if chance and s[5] then chance * s[5] else (chance or s[5]), tag or s[6] })
				end
			end
		elseif first ~= "@" and first ~= "~" then
			table.insert(out :: any, { name, lv, lp, ld, chance, tag })
		end
	end
	return out :: any
end

-- one sound at the same moment (within 50 ms) once (the louder): a weapon art's swing, its element's cast and
-- its shape's release can each name the same swish, and WorldSfx would drop the copies anyway
local function merged(list: { any }): { any }
	local out, seen = {}, {}
	for _, l in list do
		local k = l[1] .. "@" .. tostring(math.floor(l[4] * 20 + 0.5))
		local i = seen[k]
		if i then
			if l[2] > out[i][2] then
				out[i] = l
			end
		else
			table.insert(out, l)
			seen[k] = #out
		end
	end
	return out
end

-- what a beat plays: a list of { sound, vol, pitch, delay, chance?, tag? } (sounds of the bank)
-- move: an ability (or its id); beat: windup, release, impact, tail; o: { element, tier, slot }
-- the layers that say what a move did: they outlast the filler when a cue is too thick
local WHOLE: { [string]: boolean } = { ["ab.launch"] = true, ["ab.aerial"] = true, ["ab.bassdrop"] = true, ["ab.ult.stinger"] = true, ["ab.boom.big"] = true, ["ab.crack"] = true }
function AbilitySfx.cue(move: any, beat: string, o: any?): { any }
	local ab = moveOf(move)
	o = table.clone(o or {})
	local tier = math.clamp(tonumber(o.tier or (ab and ab.tier)) or 1, 1, 6)
	o.tier = tier
	local Wd = world()
	if ab and ab.family and Wd and not o.category then
		local ok, cat = pcall(Wd.weaponCategory, ab.family)
		o.category = if ok then cat else "blade"
	end
    local key = AbilitySfx.keyOf(o.element or (ab and ab.element))
    local layers=merged(expand(rawBeat(ab,beat,o),EL[key].magic,weightOf(tier),ab and ab.family))
    local class=o.casterClass or (ab and ab.class)
    local accents={
        fighter={"ab.flourish.blade","blade.hit",.94,.035},
        assassin={"ab.flourish.knife","void.reverse",1.17,.078},
        tanker={"ab.flourish.shield","air.pound",.81,.06},
        mage={"ab.flourish.magic","holy.swell",1.04,.12},
        ranger={"bow.release","arrow.hit",1.08,.04},
        healer={"ab.flourish.bell","heal.fall",1.1,.15}
    }
    local accent=accents[class]
    local big=(o.slot or (ab and ab.slot))=="G"
    if accent and (beat=="release" or beat=="impact") then
        local release=beat=="release"
        local voice=accent[if release then 1 else 2]
        local shape=ab and ab.shape
        if not release and (shape=="renew" or shape=="cleanse" or (ab and ab.heal and ab.mult==0)) then voice="heal.fall" end
        local step=accent[3]*(if big then .89 elseif tier<=2 then 1.04 else 1)
        local unique={}
        for _,layer in layers do
            if layer[1]~=voice then
                layer[2]*=if release then .84 else .91
                table.insert(unique,layer)
            end
        end
        table.insert(unique,1,{voice,if big then .65 elseif release then .49 else .34,step,if release then 0 else accent[4]})
        layers=unique
    end
    -- Leave headroom for a second cast and for the impact, especially on phones.
    local limit=if big then 6 elseif beat=="tail" then 2 else 4
	-- (the quietest filler goes first and never what makes the move this move: cut from the end, as it
	-- was, it lost every launch, every slam, the weapon's own flourish and an ultimate's drop)
	if #layers > limit then
		local own = ab and ab.fx and SIG[ab.fx] and SIG[ab.fx][beat]
		local mine: { [string]: boolean } = {}
		for _, l in own or {} do
			mine[l[1]] = true
		end
		local small = phone or o.phone
		local drop = big and beat == "impact" and AbilitySfx.ULT_ELEMENT[key]
		local function worth(l: any, i: number): number
			local name = l[1]
			if small and name == "ab.bassdrop" then
				return -1 -- (a phone's speaker drops it anyway)
			end
			return l[2] + (if WHOLE[name] or (drop and name == drop[1]) or string.sub(name, 1, 12) == "ab.flourish." or (small and name == "ab.boom") then 2 else 0) + (if mine[name] then 3 else 0) + (if i <= 2 then 1 else 0)
		end
		local rank = {}
		for i, l in layers do
			rank[i] = { i = i, w = worth(l, i) }
		end
		table.sort(rank, function(a, b)
			return if a.w ~= b.w then a.w > b.w else a.i < b.i
		end)
		-- (one more than the limit when all of them say something)
		local kept: { [number]: boolean } = {}
		for n, r in rank do
			kept[r.i] = n <= limit or (n == limit + 1 and beat ~= "tail" and r.w >= 2)
		end
		local left = {}
		for i, l in layers do
			if kept[i] then
				table.insert(left, l)
			end
		end
		layers = left
	end
    return layers
end
function AbilitySfx.procCue(kind: string, combo: string?, element: string?): { any }
	local raw = (combo and COMBO[combo]) or PROC[kind] or (kind == "pop" and MARK_POP) or PROC.burst
	local key = AbilitySfx.keyOf(element)
	return merged(expand(raw, EL[key].magic, 2, nil))
end
function AbilitySfx.uiCue(kind: string): { any }
	return expand(UI[kind] or UI.ready, "arcane", 1, nil)
end

-- ── the mix ─────────────────────────────────────────────────────────────────
local voices: { any } = {} -- { v = WorldSfx voice, prio, t }
local rateLog: { [string]: { number } } = {}
local casterLog: { [any]: { number } } = {}
local duckUntil = 0
local loops: { any } = {}
local windups: { [string]: any } = {}

local function stopVoice(v: any, fade: number?)
	local Wd = world()
	if Wd and Wd.stopVoice then
		pcall(Wd.stopVoice, v, fade)
	end
end
local function budget(): number
	return if phone then AbilitySfx.PHONE_VOICES else AbilitySfx.VOICES
end
local function prune()
	for i = #voices, 1, -1 do
		if voices[i].v.gone then
			table.remove(voices, i)
		end
	end
end
function AbilitySfx.voices(): number
	prune()
	return #voices
end
-- the voices playing now by priority (tests): { [prio] = count }
function AbilitySfx.byPriority(): { [number]: number }
	prune()
	local out = { [1] = 0, [2] = 0, [3] = 0 }
	for _, e in voices do
		out[e.prio] = (out[e.prio] or 0) + 1
	end
	return out
end
-- room for one more: the budget, else the oldest of the least important that isn't above it
local function admit(prio: number): boolean
	prune()
	if #voices < budget() then
		return true
	end
	local victim, vi = nil, nil
	for i, e in voices do
		if e.prio <= prio and (victim == nil or e.prio < victim.prio or (e.prio == victim.prio and e.t < victim.t)) then
			victim, vi = e, i
		end
	end
	if not victim then
		AbilitySfx.stats.capped += 1
		AbilitySfx.stats.cappedByPrio[prio] = (AbilitySfx.stats.cappedByPrio[prio] or 0) + 1
		return false
	end
	AbilitySfx.stats.evictedByPrio[victim.prio] = (AbilitySfx.stats.evictedByPrio[victim.prio] or 0) + 1
	table.remove(voices, vi)
	stopVoice(victim.v)
	AbilitySfx.stats.evicted += 1
	return true
end
-- at most `limit` of `key` in the last second
local function rate(key: string, limit: number): boolean
	local t = clock()
	local log = rateLog[key]
	if not log then
		log = {}
		rateLog[key] = log
	end
	while #log > 0 and t - log[1] >= 1 do
		table.remove(log, 1)
	end
	if #log >= limit then
		AbilitySfx.stats.rated += 1
		return false
	end
	table.insert(log, t)
	return true
end
local function casterRoom(who: any, n: number): boolean
	if who == nil then
		return true
	end
	local t = clock()
	local log = casterLog[who]
	if not log then
		log = {}
		casterLog[who] = log
	end
	while #log > 0 and t - log[1] >= 1 do
		table.remove(log, 1)
	end
	local cap = if phone then 12 else AbilitySfx.CASTER_PER_SECOND
	if #log + n > cap then
		return false
	end
	for _ = 1, n do
		table.insert(log, t)
	end
	return true
end
local function nearCamera(at: any, range: number): boolean
	if typeof(at) ~= "Vector3" then
		return true
	end
	local ok, near = pcall(function()
		local cam = (game:GetService("Workspace") :: any).CurrentCamera
		return cam == nil or (cam.CFrame.Position - at).Magnitude <= range
	end)
	return not ok or near
end

-- one layer, now
local function voice(name: string, at: any, volume: number, pitch: number, prio: number): any?
	local Wd = world()
	if not Wd or not AbilitySfx.enabled then
		return nil
	end
	if prio < 3 and clock() < duckUntil then
		volume *= AbilitySfx.DUCK
		AbilitySfx.stats.ducked += 1
	end
	-- (out of earshot, or the same sound a moment ago: it wouldn't play, so it takes no one's place)
	if Wd.audible and not Wd.audible(name, at) then
		return nil
	end
	if not admit(prio) then
		return nil
	end
	local ok, v = pcall(Wd.voice, name, at, { volume = volume, pitch = pitch, prio = prio })
	if not ok or v == nil then
		return nil
	end
	table.insert(voices, { v = v, prio = prio, t = clock() })
	AbilitySfx.stats.played += 1
	if AbilitySfx.onLayer then
		pcall(AbilitySfx.onLayer :: any, name, prio, volume, at)
	end
	return v
end

-- a cue's layers at a spot. opts: volume, pitch, prio, caster (for the caster's cap), mine,
-- keep (a table that collects the voices, so they can be faded: a wind-up)
local function playCue(layers: { any }, at: any, opts: any): boolean
	if not AbilitySfx.enabled or #layers == 0 then
		return false
	end
	local prio = opts.prio or 2
	if prio < 3 and not casterRoom(opts.caster, #layers) then
		AbilitySfx.stats.held += 1
		return false
	end
	local volume = opts.volume or 1
	local pitch = opts.pitch or 1
	local any = false
	for _, l in layers do
		local name, lv, lp, ld, chance, tag = l[1], l[2], l[3], l[4], l[5], l[6]
		if chance == nil or math.random() < chance then
			any = true
			local where = at
			if tag == "flat" then
				-- (an ultimate's stinger: its caster hears it everywhere, the rest where it is)
				where = if opts.mine then nil else at
			end
			local vol = volume * lv
			if tag == "bass" then
				-- (a bass drop: at most one a second, and never louder than the move)
				if not rate("bass", 1) then
					continue
				end
				vol = math.min(vol, 0.9)
			end
			local function go()
				local v = voice(name, where, vol, pitch * lp, prio)
				if v and opts.keep then
					table.insert(opts.keep, v)
				end
			end
			local d = (opts.delay or 0) + ld
			if d > 0 then
				task.delay(d, go)
			else
				go()
			end
		end
	end
	return any
end
AbilitySfx.playCue = playCue

-- ── the events ──────────────────────────────────────────────────────────────
local function v3(t: any, default: Vector3?): Vector3?
	if typeof(t) == "Vector3" then
		return t
	elseif type(t) == "table" and type(t[1]) == "number" then
		return Vector3.new(t[1], t[2] or 0, t[3] or 0)
	elseif type(t) == "table" and type(t.X) == "number" then
		return Vector3.new(t.X, t.Y or 0, t.Z or 0)
	end
	return default
end
-- a move's size: bigger is louder and lower (E 0.84 / 1.06 ... S 1.14 / 0.86; an ultimate a bit more)
function AbilitySfx.size(tier: number, slot: string?): (number, number)
	local t = math.clamp(tier, 1, 6)
	local vol, pitch = 0.78 + t * 0.06, 1.1 - t * 0.04
	if slot == "G" then
		vol, pitch = vol + 0.05, pitch - 0.02
	end
	return vol, pitch
end
-- how much a move matters to the mix
function AbilitySfx.priority(tier: number, slot: string?, mine: boolean?): number
	if tier >= 5 or slot == "G" then
		return 3
	elseif tier >= 3 or mine then
		return 2
	end
	return 1
end

-- what fx "ability"/"abilityCast" says, read once
local function read(d: any): any?
	if type(d) ~= "table" then
		return nil
	end
	local ab = moveOf(d.ability) or {}
	local tier = math.clamp(tonumber(d.tier) or tonumber(ab.tier) or 1, 1, 6)
	local slot = d.slot or ab.slot
	local at = v3(d.at)
	if not at then
		return nil
	end
	local mine = d.player ~= nil and d.player == me
	local vol, pitch = AbilitySfx.size(tier, slot)
	local P = {
		ab = ab, id = d.ability, tier = tier, slot = slot, at = at, mine = mine, player = d.player,
		element = d.element or ab.element, big = bigOf(tier, slot), vol = vol, pitch = pitch,
		prio = AbilitySfx.priority(tier, slot, mine), group = AbilitySfx.groupOf(ab, d.shape),
	}
	P.key = AbilitySfx.keyOf(P.element)
	P.o = { casterClass=d.casterClass, element = P.element, tier = tier, slot = slot, shape = d.shape }
	P.to = v3(d.to)
	if not P.to then
		local dir = v3(d.dir, Vector3.new(0, 0, -1)) :: Vector3
		P.to = at + dir * math.min(tonumber(d.range) or 30, 30)
	end
	P.targets = {}
	for _, t in (if type(d.targets) == "table" then d.targets else {}) do
		local p = v3(t)
		if p then
			table.insert(P.targets, p)
		end
	end
	return P
end
local function opts(P: any, extra: any?): any
	local o = { volume = P.vol, pitch = P.pitch, prio = P.prio, caster = P.player, mine = P.mine }
	for k, v in extra or {} do
		o[k] = v
	end
	return o
end

-- the wind-up, while the move gathers (faded out by its release)
function AbilitySfx.cast(d: any)
	AbilitySfx.start()
	local P = read(d)
	if not P then
		return
	end
	local key = tostring(d.player) .. ":" .. tostring(d.ability)
	local old = windups[key]
	if old then
		for _, v in old.voices do
			stopVoice(v, 0.1)
		end
	end
	local keep = {}
	windups[key] = { voices = keep, t = clock() }
	playCue(AbilitySfx.cue(P.ab, "windup", P.o), P.at, opts(P, { keep = keep, volume = P.vol * 0.9 }))
	-- (a wind-up nobody released: let go of it after the longest cast)
	task.delay(4, function()
		if windups[key] and windups[key].voices == keep then
			windups[key] = nil
		end
	end)
end

-- the wind-up a Hunter's move is making now (tests): its voices
function AbilitySfx.windupVoices(player: any, ability: string): { any }
	local w = windups[tostring(player) .. ":" .. tostring(ability)]
	return if w then w.voices else {}
end

-- where it lands, and after how long (SkillFx's landing)
local function landing(P: any): ({ Vector3 }, number)
	local list = {}
	for i, t in P.targets do
		if i <= 3 then
			table.insert(list, t)
		end
	end
	if #list == 0 then
		table.insert(list, if SELF_SHAPES[P.ab.shape or ""] or P.ab.center == "self" then P.at else P.to)
	end
	local wait = 0.08
	if P.ab.kind == "projectile" then
		wait = math.clamp((list[1] - P.at).Magnitude / (tonumber(P.ab.speed) or 130), 0.05, 1.2)
	elseif type(P.ab.delay) == "number" then
		wait = math.clamp(P.ab.delay, 0.05, 1.5)
	end
	return list, wait
end
AbilitySfx.landing = landing

-- the moves whose blows are landing now (for fx "dmg"): { at, untilT, left, key, tier }
local windows: { any } = {}

-- a channel's loop in its element (a beam, a zone, a ward) for as long as it lasts
local function channel(P: any, at: Vector3, seconds: number)
	local Wd = world()
	local el = EL[P.key]
	local name = if P.group == "guard" then "ab.ward.loop" else el.loop
	if not Wd or not name or seconds < 1.2 then
		return
	end
	for i = #loops, 1, -1 do
		local h = loops[i]
		if h.stopped or (h.isActive and not h:isActive()) then
			table.remove(loops, i)
		end
	end
	while #loops >= AbilitySfx.CHANNELS do
		local oldest = table.remove(loops, 1)
		pcall(function()
			oldest:stop(0.4)
		end)
	end
	local ok, h = pcall(Wd.loop, name, at, { volume = P.vol * (if P.group == "guard" then 0.5 else 0.7), pitch = P.pitch, fadeIn = 0.25, duration = math.min(seconds, 8) })
	if ok and h then
		table.insert(loops, h)
		AbilitySfx.stats.loops += 1
	end
end

-- the move itself: release now, impact when it lands, a tail after a big one
function AbilitySfx.play(d: any): boolean
	AbilitySfx.start()
	local P = read(d)
	if not P then
		return false
	end
	-- (the wind-up gives way to the release)
	local key = tostring(d.player) .. ":" .. tostring(d.ability)
	local wound = windups[key]
	windups[key] = nil
	if wound then
		for _, v in wound.voices do
			stopVoice(v, 0.12)
		end
	end
	if P.big and (P.mine or nearCamera(P.at, 180)) then
		-- (an ultimate rings: the small sounds duck under it)
		duckUntil = clock() + AbilitySfx.DUCK_TIME
	end
	local played = playCue(AbilitySfx.cue(P.ab, "release", P.o), P.at, opts(P))
	local seconds = tonumber(d.duration) or tonumber(P.ab.duration) or 0
	if P.group == "beam" or P.group == "zone" or (P.group == "guard" and P.ab.shape ~= "wall") then
		channel(P, if P.group == "zone" and not SELF_SHAPES[P.ab.shape or ""] then P.to else P.at, seconds)
	end
	local list, wait = landing(P)
	-- (the last instant before your own ultimate lands is near silence, the music with it; then all of
	-- it at once, and the hand feels it)
	if P.big and P.mine then
		local hush = math.min(0.16, wait - 0.04)
		if hush >= 0.05 then
			task.delay(wait - hush, function()
				local Wd = world()
				if Wd and Wd.breath then
					pcall(Wd.breath, hush)
				end
			end)
		end
		task.delay(wait, function()
			pcall(function()
				(require(script.Parent:FindFirstChild("HitSfx") :: any) :: any).touch("ultimate")
			end)
		end)
		pcall(function()
			(require(script.Parent:FindFirstChild("Sfx") :: any) :: any).duck(0.75, wait + 1.4)
		end)
	end
	local impact = AbilitySfx.cue(P.ab, "impact", P.o)
	local minor = expand({ { "@impact", 0.7 }, { "#hit", 0.5 } }, EL[P.key].magic, weightOf(P.tier), nil)
	task.delay(wait, function()
		if not rate("impact:" .. tostring(P.player) .. ":" .. tostring(P.id), AbilitySfx.PER_SECOND) then
			return
		end
		for i, at in list do
			playCue(if i == 1 then impact else minor, at, opts(P, { delay = (i - 1) * 0.03, volume = P.vol * (if i == 1 then 1 else 0.7) }))
		end
		table.insert(windows, { at = list[1], untilT = clock() + 0.7, left = 3, key = P.key, tier = P.tier })
		-- (a move of several hits: the rest of them, lighter)
		local hits = math.min(tonumber(P.ab.hits) or 1, 4)
		local every = math.clamp(tonumber(P.ab.tick) or 0.12, 0.08, 0.4)
		for h = 2, hits do
			playCue(minor, list[1], opts(P, { delay = (h - 1) * every, volume = P.vol * 0.6 }))
		end
		local tail = AbilitySfx.cue(P.ab, "tail", P.o)
		if #tail > 0 then
			playCue(tail, list[1], opts(P, { delay = 0.1 }))
		end
	end)
	return played
end

-- a construct's blow, a storm's bolt
function AbilitySfx.tick(d: any)
	AbilitySfx.start()
	local P = read(d)
	if not P then
		return
	end
	local o = opts(P, { prio = math.min(P.prio, 2), volume = P.vol * 0.75 })
	if not rate("tick:" .. tostring(P.player) .. ":" .. tostring(P.id), 6) then
		return
	end
	local magic = EL[P.key].magic
	if P.ab.shape == "storm" and #P.targets > 0 then
		local bolt = if P.key == "lightning" then { { "volt.crack", 0.8 }, { "thunder", 0.35, 1.05, 0.06 } } else { { "@impact", 0.8 }, { "ab.hit.light", 0.4 } }
		for i, t in P.targets do
			if i <= 2 then
				playCue(expand(bolt, magic, 1, nil), t, opts(P, { prio = o.prio, volume = o.volume, delay = (i - 1) * 0.05 }))
			end
		end
	elseif d.done then
		playCue(expand({ { "arcane.morph", 0.5 }, { "magic.poof", 0.4 } }, magic, 1, nil), P.at, o)
	elseif d.hit and d.to then
		local at = v3(d.to) or P.at
		playCue(expand({ { "ab.hit", 0.8 }, { "@impact", 0.6 }, { "blade.swish", 0.4, 1.1 } }, magic, 2, nil), at, o)
	end
end

-- a beat of a move's own way of playing (fx "play"; client/PlayVoices): the trap that snaps, the blade
-- back in the hand. One that lands is heard where it lands; one more of the same goes up a step
AbilitySfx.BEATS_PER_SECOND = 6
function AbilitySfx.beat(d: any): boolean
	if type(d) ~= "table" then
		return false
	end
	local ok, Voices = pcall(function()
		return require(script.Parent:WaitForChild("PlayVoices", 5) :: any) :: any
	end)
	local layers, lands = nil, false
	if ok and Voices then
		layers, lands = Voices.of(d.play, d.ev, d.form)
	end
	if not layers then
		return false
	end
	AbilitySfx.start()
	local first = d.targets and d.targets[1]
	local at = (lands and (v3(d.to) or v3(first))) or v3(d.at) or v3(d.to) or v3(first)
	if not at then
		return false
	end
	local m = table.clone(d)
	m.at = at
	local P = read(m)
	if not P or not rate("beat:" .. tostring(d.player) .. ":" .. tostring(d.play) .. ":" .. tostring(d.ev), AbilitySfx.BEATS_PER_SECOND) then
		return false
	end
	local k = math.clamp(tonumber(d.k) or 1, 1, 8)
	return playCue(expand(layers :: any, EL[P.key].magic, weightOf(P.tier), P.ab.family), at, opts(P, {
		prio = if lands then P.prio else math.min(P.prio, 2),
		volume = P.vol * (if lands then 0.95 else 0.8),
		pitch = P.pitch * (1 + (k - 1) * 0.045),
	}))
end

-- a weapon buff's proc, or a combo between moves (draw: CombatFx.proc, run with WorldSfx.play hushed)
function AbilitySfx.proc(d: any, draw: any?): boolean
	AbilitySfx.start()
	if type(d) ~= "table" then
		return false
	end
	local Wd = world()
	local kind = tostring(d.kind)
	local at = v3(d.at) or v3(d.to) or v3(d.from)
	local mine = d.player ~= nil and d.player == me
	local rank = math.clamp(tonumber(d.rank) or 1, 1, 6)
	local vol, pitch = AbilitySfx.size(rank, nil)
	local combo = if type(d.combo) == "string" and COMBO[d.combo] then d.combo else nil
	local prio = if combo or kind == "execute" then (if mine then 3 else 2) elseif mine then 2 else 1
	local played = false
	if at and rate("proc:" .. (combo or kind), if kind == "chain" then 6 else AbilitySfx.PER_SECOND) then
		local o = { volume = vol * 0.85, pitch = pitch, prio = prio, caster = d.player, mine = mine }
		played = playCue(AbilitySfx.procCue(kind, combo, d.element), at, o)
		if kind == "mark" and not combo then
			-- (the mark pops after its hold: CombatFx.proc's own pop at that spot keeps quiet)
			local hold = math.clamp(tonumber(d.delay) or 0.9, 0.3, 3)
			if Wd then
				pcall(Wd.hushAt, at, hold + 0.4)
			end
			local pop = AbilitySfx.procCue("pop", nil, d.element)
			task.delay(hold, function()
				playCue(pop, at, o)
			end)
		end
	end
	if draw then
		if Wd and Wd.hushed then
			Wd.hushed(draw, d)
		else
			pcall(draw, d)
		end
	end
	return played
end

-- a move's blow landing on one more foe (fx "dmg" near a move's impact): a lighter hit there
function AbilitySfx.dmg(d: any)
	if type(d) ~= "table" or d.kind == "player" then
		return
	end
	local at = v3(d.at)
	if not at or #windows == 0 then
		return
	end
	local t = clock()
	for i = #windows, 1, -1 do
		local w = windows[i]
		if t > w.untilT or w.left <= 0 then
			table.remove(windows, i)
		elseif (w.at - at).Magnitude < 16 and (d.element == nil or AbilitySfx.keyOf(d.element) == w.key) then
			w.left -= 1
			if rate("dmg", 8) then
				local vol = AbilitySfx.size(w.tier, nil)
				playCue(expand({ { "ab.hit.light", 0.5 }, { "@impact", 0.35 } }, EL[w.key].magic, 1, nil), at, { volume = vol * (if d.crit then 1 else 0.8), pitch = 1.05, prio = 1 })
			end
			return
		end
	end
end

-- the skill bar: a move's cooldown started (its ready blip when it's over), not enough mana
local readyToken: { [string]: number } = {}
function AbilitySfx.cooldown(slot: string, left: number)
	if type(slot) ~= "string" then
		return
	end
	readyToken[slot] = (readyToken[slot] or 0) + 1
	local token = readyToken[slot]
	left = tonumber(left) or 0
	if left < AbilitySfx.READY_MIN then
		return
	end
	task.delay(left, function()
		if readyToken[slot] == token and rate("ui:ready", 3) then
			playCue(AbilitySfx.uiCue("ready"), nil, { volume = 1, pitch = SLOT_PITCH[slot] or 1, prio = 3 })
		end
	end)
end
function AbilitySfx.noMana(slot: string?)
	AbilitySfx.start()
	if rate("ui:noMana", 3) then
		playCue(AbilitySfx.uiCue("noMana"), nil, { volume = 1, pitch = 1, prio = 3 })
	end
end

-- a move's key goes down: one light breath, now (its own wind-up follows on the server's word)
function AbilitySfx.press(slot: string?)
	AbilitySfx.start()
	if rate("ui:press", 5) then
		playCue(AbilitySfx.uiCue("press"), nil, { volume = 0.45, pitch = SLOT_PITCH[slot or ""] or 1, prio = 2 })
	end
end

-- pressed while it is still cooling, or with no dodge left: two dull ticks, never a buzzer
function AbilitySfx.notReady(_slot: string?)
	AbilitySfx.start()
	if rate("ui:notReady", 3) then
		playCue(AbilitySfx.uiCue("notReady"), nil, { volume = 0.7, pitch = 1, prio = 2 })
	end
end

-- ── starting ────────────────────────────────────────────────────────────────
function AbilitySfx.start()
	if started then
		return
	end
	started = true
	local Wd = world()
	if Wd and Wd.preload then
		pcall(Wd.preload, AbilitySfx.PRELOAD)
	end
	if not phone then
		pcall(function()
			local uis = game:GetService("UserInputService")
			phone = uis.TouchEnabled == true and uis.KeyboardEnabled ~= true
		end)
	end
end
function AbilitySfx.init(o: any?)
	if type(o) == "table" then
		me = tonumber(o.me) or me
		if o.phone ~= nil then
			phone = o.phone == true
		end
	end
	AbilitySfx.start()
end
function AbilitySfx.isPhone(): boolean
	return phone
end
-- forget the mix (tests; a place left)
function AbilitySfx.reset()
	for _, e in voices do
		stopVoice(e.v)
	end
	for _, h in loops do
		pcall(function()
			h:stop()
		end)
	end
	table.clear(voices)
	table.clear(loops)
	table.clear(rateLog)
	table.clear(casterLog)
	table.clear(windups)
	table.clear(windows)
	table.clear(readyToken)
	duckUntil = 0
end

return AbilitySfx
