--[[
	FIGHT TURNS: the rules every interactive turn-based fight shares (Engine/Battle's turns mode,
	Engine/Pvp's duels in turns), kept here so the server, the client and the tests read the
	same numbers.

	A TURN. Each fighter picks one action: attack, a class skill (costs MP), guard, a potion,
	or pull out (give up, in a duel). With a party, one order to the allies rides along for free.

	TIMING. An attack or a skill comes with a timing bar: tap while the marker is in the bright
	zone for a stronger hit, dead centre for a critical. A heavy blow aimed at you comes with a
	brace ring: tap as it closes to cut the damage. The client turns each tap into a number
	from 0 (no tap: the normal result) to 1 (perfect), and sends only that. The server clamps
	it (FightTurns.clamp): nothing is better than a perfect tap.

		FightTurns.bar(seed)            the bar for a turn: { time, speed, zone, sweet }
		FightTurns.timingAt(bar, pos)   the result of a tap at pos (0..1 along the bar)
		FightTurns.braceAt(err)         the result of a brace tap err seconds off the ring
		FightTurns.grade(t)             "perfect" | "good" | "ok" | "miss"

	SKILLS. A Hunter's class skills (BitLeveling's Skills.luau traits) each have a role in a
	fight: power (a big hit), break (stops a charge, blocks a blow), shield, heal, weaken. A
	fighter brings their best skill of each role they have, and a basic one of their class.

		FightTurns.skillsOf(sim, life, class) -> { { id, name, role, tier, cost, desc } }
		FightTurns.mpMax(sim, life)

	BOSS MOMENTS. An end boss's phase change brings a short minigame, chosen to fit the boss's
	family (2-3 games each): pick the glowing weak point, a struggle meter, repeat a rune order,
	break the crystals feeding it. The server makes the spec, the client plays it and sends back
	what happened (hits, taps, the order, crystals broken), and FightTurns.scoreGame clamps it
	to what a perfect run could do.

		FightTurns.familyOf(def, id)            the boss's family
		FightTurns.gameFor(family, phase, rng)  a game's spec
		FightTurns.scoreGame(spec, input)       { score 0..1, won, perfect, timedOut }

	The words are short and plain, for young players. No game here is anyone else's: these are
	this game's own.
]]

local Rng = require(script.Parent.Rng)

local FightTurns = {}

-- ── TIMING ───────────────────────────────────────────────────────────────────
FightTurns.PERFECT = 0.92
FightTurns.GOOD = 0.55
FightTurns.CRIT = 1.2 -- a perfect tap's blow
FightTurns.HIT_BASE = 0.88 -- a blow with no tap (the normal result)
FightTurns.HIT_SPAN = 0.16 -- what the best tap adds to it
FightTurns.ODDS_SPAN = 0.12 -- of the odds you were missing, what the best tap wins back
FightTurns.POWER_ODDS = 0.08 -- a power skill's edge in a blow against blow
FightTurns.POWER_BASE = 1.3 -- a power skill's blow, against an attack's
FightTurns.POWER_STEP = 0.07 -- and more for each tier (E 1 .. S 6)
FightTurns.MP_REGEN = 0.12 -- of the pool, back every turn
FightTurns.POTIONS = 2

-- any timing a client sends, made safe: a number, 0 to 1 (NaN, infinities and junk are a miss)
function FightTurns.clamp(x: any): number
	if type(x) ~= "number" or x ~= x or x == math.huge or x == -math.huge then
		return 0
	end
	return math.clamp(x, 0, 1)
end

function FightTurns.grade(t: number?): string
	local v = FightTurns.clamp(t)
	if v >= FightTurns.PERFECT then
		return "perfect"
	elseif v >= FightTurns.GOOD then
		return "good"
	elseif v > 0 then
		return "ok"
	end
	return "miss"
end

FightTurns.GRADE_WORD = { perfect = "PERFECT!", good = "GOOD HIT", ok = "HIT", miss = "" }

-- how much harder a blow lands for its timing (a perfect tap also crits)
function FightTurns.hitMult(t: number): number
	local v = FightTurns.clamp(t)
	local m = FightTurns.HIT_BASE + FightTurns.HIT_SPAN * v
	if v >= FightTurns.PERFECT then
		m *= FightTurns.CRIT
	end
	return m
end

-- the odds of beating a blow head on, with a well-timed tap
function FightTurns.oddsWith(p: number, t: number, bonus: number?): number
	local v = FightTurns.clamp(t)
	local q = math.clamp(p, 0, 1) + (bonus or 0)
	q = q + (1 - math.clamp(q, 0, 1)) * FightTurns.ODDS_SPAN * v
	return math.clamp(q, 0.02, 0.97)
end

-- what of a blow you take: guarding (the brace tap makes it less), or caught by a heavy one
function FightTurns.guardTake(tg: number): number
	return 0.45 - 0.3 * FightTurns.clamp(tg)
end
function FightTurns.dodgeTake(tg: number): number
	return 1 - 0.4 * FightTurns.clamp(tg)
end

-- the timing bar for a turn: the marker sweeps across in `speed` seconds and back; the bright
-- zone and its centre (the sweet spot) sit somewhere along it. After `time` seconds without a
-- tap, the normal result plays.
function FightTurns.bar(seed: number?): any
	local st = { rng = Rng.seed(math.floor(tonumber(seed) or 1) * 7 + 3) }
	local center = 0.42 + Rng.int(st, 0, 36) / 100
	local zone = 0.22
	local sweet = 0.07
	return {
		time = 2.6,
		speed = 0.85 + Rng.int(st, 0, 5) * 0.07,
		center = center,
		zone = { center - zone / 2, center + zone / 2 },
		sweet = { center - sweet / 2, center + sweet / 2 },
	}
end

-- a tap at `pos` along the bar (0..1): 1 in the sweet spot, 0.55-0.9 in the bright zone, a
-- little near it, nothing far off
function FightTurns.timingAt(bar: any, pos: number): number
	local p = FightTurns.clamp(pos)
	local c = (bar and bar.center) or 0.6
	local half = ((bar and bar.zone and (bar.zone[2] - bar.zone[1])) or 0.22) / 2
	local sweetHalf = ((bar and bar.sweet and (bar.sweet[2] - bar.sweet[1])) or 0.07) / 2
	local d = math.abs(p - c)
	if d <= sweetHalf then
		return 1
	elseif d <= half then
		return 0.55 + 0.35 * (1 - (d - sweetHalf) / math.max(0.001, half - sweetHalf))
	end
	return math.max(0, 0.3 - (d - half) * 2)
end

-- the brace ring closes over BRACE.close seconds; a tap `err` seconds off the moment it closes
FightTurns.BRACE = { close = 1.1, time = 2.2, perfect = 0.08, miss = 0.4 }
function FightTurns.braceAt(err: number?): number
	if type(err) ~= "number" or err ~= err then
		return 0
	end
	local e = math.abs(err)
	local B = FightTurns.BRACE
	if e <= B.perfect then
		return 1
	elseif e >= B.miss then
		return 0
	end
	return 1 - (e - B.perfect) / (B.miss - B.perfect)
end

-- ── SKILLS ───────────────────────────────────────────────────────────────────
-- what each role does, in a fight (cost: a share of the MP pool)
FightTurns.ROLES = {
	power = { cost = 0.3, word = "Big hit", desc = "A big hit. Better odds, more damage." },
	["break"] = { cost = 0.25, word = "Break", desc = "Stops a charge. Blocks its next blow on you." },
	shield = { cost = 0.25, word = "Shield", desc = "Blocks most of the next blow on you." },
	heal = { cost = 0.35, word = "Heal", desc = "Heals you." },
	weaken = { cost = 0.25, word = "Weaken", desc = "Its next 2 blows hit softer." },
}
-- the class's own versions of some roles' words
FightTurns.CLASS_DESC = {
	tanker = { shield = "Shields your whole party from the next blow." },
	healer = { heal = "Heals you and your whole party." },
}
-- the order a class's skills are shown in
FightTurns.CLASS_ROLES = {
	fighter = { "power", "break", "weaken", "shield" },
	mage = { "power", "break", "weaken", "shield" },
	assassin = { "power", "weaken", "break", "shield" },
	tanker = { "shield", "break", "weaken", "power" },
	ranger = { "power", "break", "weaken", "shield" },
	healer = { "heal", "shield", "power", "weaken" },
}
-- what a class can always do (before it has learned anything)
FightTurns.CLASS_BASIC = {
	fighter = { id = "basic_fighter", name = "Heavy Swing", role = "power" },
	mage = { id = "basic_mage", name = "Mana Burst", role = "power" },
	assassin = { id = "basic_assassin", name = "Swift Cut", role = "power" },
	tanker = { id = "basic_tanker", name = "Shield Up", role = "shield" },
	ranger = { id = "basic_ranger", name = "Charged Shot", role = "power" },
	healer = { id = "basic_healer", name = "Quick Mend", role = "heal" },
	none = { id = "basic_hunter", name = "Mana Strike", role = "power" },
}
-- every class skill's role (BitLeveling's Skills.luau trees)
FightTurns.SKILL_ROLE = {
	-- fighter
	power_strike = "power", whirlwind = "power", iron_resolve = "shield", sundering_blow = "break",
	berserk = "power", bladestorm = "power", shoulder_charge = "break", rising_cut = "break",
	war_cry = "weaken", leap_strike = "power", earthsplitter = "break", unbowed = "shield",
	-- mage
	mana_bolt = "power", flame_lance = "power", frost_nova = "break", chain_lightning = "power",
	meteor = "power", cataclysm = "power", mana_shield = "shield", arcane_step = "shield",
	spellweaving = "power", deep_reserves = "weaken", runic_circle = "weaken", arcanum = "power",
	-- assassin
	quick_strike = "power", stealth = "shield", venom_edge = "weaken", shadow_step = "break",
	assassinate = "power", phantom_dance = "shield", smoke_bomb = "shield", twin_fangs = "power",
	crippling_strike = "weaken", fan_of_knives = "power", afterimage = "shield", silent_verdict = "power",
	-- tanker
	taunt = "shield", shield_wall = "shield", iron_skin = "shield", fortress = "shield",
	unbreakable = "shield", bastion = "shield", shield_bash = "break", hold_the_line = "weaken",
	bulwark_charge = "break", guardian_oath = "shield", rooted_stance = "shield", aegis = "shield",
	-- ranger
	aimed_shot = "power", multishot = "power", eagle_eye = "weaken", piercing_arrow = "break",
	arrow_rain = "power", skypierce = "power", trackers_eye = "weaken", snare_trap = "break",
	backstep_shot = "shield", mana_hawk = "power", explosive_arrow = "break", starfall_volley = "power",
	-- healer
	mend = "heal", purify = "heal", barrier = "shield", regeneration = "heal", sanctuary = "shield",
	grace = "heal", soothing_light = "heal", renewing_touch = "heal", warding_sigil = "shield",
	mana_transfer = "power", light_warden = "shield", resurgence = "heal",
}
-- a skill's tier (1 E .. 6 S) from its def (Skills.luau keeps the rank on the trait), else 1
local function tierOf(def: any): number
	local t = type(def) == "table" and (tonumber(def.skillRank) or tonumber(def.tier) or tonumber(def.rank)) or nil
	return math.clamp(math.floor(t or 1), 1, 6)
end

-- the MP pool a fighter brings in (a game with a mana pool: sim.mpOf; else 100)
function FightTurns.mpMax(sim: any, life: any): number
	if sim and sim.mpOf and life then
		local ok, m = pcall(sim.mpOf, sim, life)
		if ok and type(m) == "table" and tonumber(m.max) then
			return math.max(20, math.floor(m.max))
		end
	end
	return 100
end

function FightTurns.costOf(role: string, mpMax: number): number
	local r = FightTurns.ROLES[role]
	return math.max(1, math.ceil((mpMax or 100) * (if r then r.cost else 0.3)))
end

-- a fighter's skills in a fight: their best of each role (by tier), plus their class's basic
-- move when they have nothing of its role. At most four, in the class's order.
function FightTurns.skillsOf(sim: any, life: any, class: string?, mpMax: number?): { any }
	local cls = if type(class) == "string" and FightTurns.CLASS_ROLES[class] then class else nil
	local best: { [string]: any } = {}
	for _, id in (life and life.traits) or {} do
		-- (a class skill's trait is "sk_<skill>": Skills.luau)
		local role = type(id) == "string" and FightTurns.SKILL_ROLE[(string.gsub(id, "^sk_", ""))] or nil
		if role then
			local def = sim and sim.traitDef and sim:traitDef(id)
			local tier = tierOf(def)
			if not best[role] or tier > best[role].tier then
				best[role] = { id = id, name = (def and def.name) or id, role = role, tier = tier }
			end
		end
	end
	local basic = FightTurns.CLASS_BASIC[cls or "none"]
	if not best[basic.role] then
		best[basic.role] = { id = basic.id, name = basic.name, role = basic.role, tier = 1, basic = true }
	end
	local out = {}
	local max = mpMax or FightTurns.mpMax(sim, life)
	for _, role in FightTurns.CLASS_ROLES[cls or "fighter"] do
		local s = best[role]
		if s and #out < 4 then
			local words = FightTurns.CLASS_DESC[cls or ""]
			s.desc = (words and words[role]) or FightTurns.ROLES[role].desc
			s.cost = FightTurns.costOf(role, max)
			s.word = FightTurns.ROLES[role].word
			table.insert(out, s)
		end
	end
	return out
end

-- what a skill does, in numbers, by its tier
function FightTurns.power(tier: number?): number
	return FightTurns.POWER_BASE + FightTurns.POWER_STEP * math.clamp(tier or 1, 1, 6)
end
function FightTurns.shieldTake(tier: number?): number
	return math.max(0.08, 0.24 - 0.025 * math.clamp(tier or 1, 1, 6))
end
function FightTurns.healShare(tier: number?): number
	return 0.2 + 0.02 * math.clamp(tier or 1, 1, 6)
end

-- ── ORDERS TO THE PARTY ──────────────────────────────────────────────────────
FightTurns.ORDERS = {
	{ id = "free", name = "Your call", desc = "They fight their own way." },
	{ id = "attack", name = "All out", desc = "They hit harder but guard less." },
	{ id = "protect", name = "Protect me", desc = "They guard you from its blows." },
	{ id = "heal", name = "Heal me", desc = "A healer heals you first." },
}
FightTurns.ORDER = {}
for _, o in FightTurns.ORDERS do
	FightTurns.ORDER[o.id] = o
end

-- ── WHAT IT'S ABOUT TO DO (the INCOMING card) ────────────────────────────────
function FightTurns.incoming(mode: string, heavy: boolean?, all: boolean?): any
	if mode == "stunned" then
		return { kind = "stunned", word = "STUNNED", tip = "It can't move this turn. Hit it hard!" }
	elseif mode == "gather" then
		return { kind = "charge", word = "CHARGING UP", tip = "A huge blow comes next turn. Break it with a skill, or hit it hard!" }
	elseif mode == "charged" then
		return { kind = "charged", word = "HUGE BLOW", tip = "It lets go now! Guard it, and tap when it lands." }
	elseif heavy then
		return { kind = "heavy", word = "HEAVY BLOW", tip = "A big hit. Guard it, or tap to dodge when it lands." }
	elseif all then
		return { kind = "sweep", word = "HITS EVERYONE", tip = "It hits the whole party. Guard, or heal first." }
	end
	return { kind = "blow", word = "ATTACK", tip = "Attack to beat it, or guard." }
end

-- ── BOSS FAMILIES AND THEIR MOMENTS ──────────────────────────────────────────
-- (checked in this order: a Wyvern Queen is a drake before she is anything else)
-- (a word with a space in front starts a word: " ant " is an ant, never the end of "giant")
local FAMILY_WORDS = {
	{ "drake", { "dragon", "wyvern", " drake", "wyrm", "basilisk", "cockatrice" } },
	{ "aquatic", { "naga", "kraken", "merfolk", " tide", " reef", " crab", "turtle", "tortoise", "serpent", " sea ", "shellback", " pearl", " coral" } },
	{ "demon", { "demon", " imp ", " imps ", "fiend", "infern", "gremlin" } },
	{ "undead", { "wraith", " lich", " bone", "skeleton", "ghoul", " hollow", " grave", " bell ", "phantom", "ghost", " spirit", " knight", "librarian" } },
	{ "insect", { "brood", "spider", " hive", " ant ", " ants ", "mantis", " wasp", "hornet", "centipede", "scorpion", "beetle", " widow", " silk", "scarab", " weaver" } },
	{ "construct", { "golem", " forge", "construct", "armour", "armor", "clockwork", "gargoyle", " brass", " tin ", "mimic", "elemental", " engine", "regulator" } },
	{ "growth", { "treant", " plant", " vine", "mandrake", " spore", "thorn", " slime", " moss", "mycelium", " briar", " root" } },
	{ "giant", { " giant", " jarl", " troll", " ogre", " titan", "colossus", "minotaur", " thane", "labyrinth" } },
	{ "caster", { " elf ", " elves", " witch", "sorcer", " mage", "shaman", "archivist", " priest", " oracle", " regent", " duchess" } },
	{ "beast", { " bear", " wolf", " wolves", " bat ", " cat ", " boar", " lynx", " sow ", " hound", " lion", " tiger", " lycan", " beast", " jaguar", " roc ", " crow", " panther", " toad" } },
	{ "brute", { " orc", " goblin", " kobold", " warlord", " chief", " captain", " brute", " bandit", " champion", " peddler" } },
}
-- (no word in its name: the place it holds; then how it fights)
local PLACE_FAMILY = {
	bamboo = "insect", bastion = "construct", bog = "growth", burrows = "insect", caldera = "construct", cathedral = "construct",
	cavern = "brute", celestial = "construct", citadel = "caster", clockwork = "construct", colosseum = "brute", coral = "aquatic",
	crevasse = "giant", crypt = "undead", den = "beast", drowned = "aquatic", forge = "construct", fort = "brute", giant = "giant",
	graveyard = "undead", grove = "growth", hive = "insect", ice = "beast", jungle = "beast", lair = "drake", lavatube = "drake",
	library = "undead", lichtower = "undead", manor = "undead", market = "brute", mine = "construct", mirror = "caster",
	mushroom = "growth", nest = "insect", obsidian = "giant", quarry = "giant", ridge = "beast", rift = "undead", roost = "drake",
	roots = "growth", ruin = "aquatic", saltflat = "drake", sanctum = "caster", skyisle = "beast", slime = "growth",
	snowfield = "giant", starfall = "construct", stormpeak = "drake", subway = "undead", thornmaze = "growth", throne = "demon",
	tomb = "undead", toybox = "construct", warcamp = "brute",
	funfair = "construct", carnival = "construct", lastshow = "construct", nightschool = "undead", wreck = "beast", opera = "construct", observatory = "construct", hourglass = "construct",
	orchard = "beast", pantry = "beast", luggage = "construct", lilypond = "beast", papergarden = "construct",
	leviathan = "aquatic", upturned = "caster", eclipse = "construct", glasswood = "beast",
	worldspine = "undead", glasssea = "aquatic", choir = "caster", dyingstar = "construct", kingsroad = "undead", firstgate = "giant",
}
local TEMPER_FAMILY = { brute = "brute", cunning = "caster", quick = "beast" }

function FightTurns.familyOf(def: any, id: string?): string
	if type(def) == "table" and type(def.family) == "string" and FightTurns.GAMES[def.family] then
		return def.family
	end
	local text = " " .. string.lower(table.concat({
		tostring(id or ""), tostring(def and def.name or ""), tostring(def and def.monster or ""), tostring(def and def.place or ""), tostring(def and def.enemy or ""),
	}, " ")) .. " "
	text = string.gsub(text, "[_%-',%.]", " ")
	for _, f in FAMILY_WORDS do
		for _, w in f[2] do
			if string.find(text, w, 1, true) then
				return f[1]
			end
		end
	end
	local place = type(def) == "table" and PLACE_FAMILY[tostring(def.place or "")]
	if place then
		return place
	end
	return TEMPER_FAMILY[def and def.temper or ""] or "brute"
end

-- each family's moments, in the order its phases bring them
FightTurns.GAMES = {
	brute = { "struggle", "weakpoint" },
	giant = { "struggle", "weakpoint", "crystals" },
	beast = { "weakpoint", "struggle" },
	insect = { "crystals", "weakpoint" },
	drake = { "weakpoint", "struggle", "runes" },
	undead = { "runes", "crystals" },
	construct = { "weakpoint", "runes", "crystals" },
	caster = { "runes", "crystals" },
	aquatic = { "weakpoint", "runes" },
	demon = { "runes", "struggle", "crystals" },
	growth = { "crystals", "weakpoint" },
}

-- the words a game is shown with, and each family's own name for the thing in it
FightTurns.GAME_WORDS = {
	weakpoint = { title = "WEAK POINT", tip = "Tap the glowing spot before it moves!" },
	struggle = { title = "WEAPONS LOCKED", tip = "Tap fast to push it back!" },
	runes = { title = "RUNE SEAL", tip = "Watch the runes light up, then tap them in the same order." },
	crystals = { title = "POWER CRYSTALS", tip = "Break the crystals feeding it!" },
}
FightTurns.FAMILY_THING = {
	brute = { weakpoint = "the scar on its arm", crystals = "war totems" },
	giant = { weakpoint = "its weak knee", crystals = "frost crystals" },
	beast = { weakpoint = "its blind side", struggle = "It has you pinned! Tap fast to break free!" },
	insect = { weakpoint = "the soft joint", crystals = "glowing nests" },
	drake = { weakpoint = "the loose scale", struggle = "Its jaws lock on your blade! Tap fast!", crystals = "fire crystals" },
	undead = { crystals = "spirit lamps", runes = "Break the dark seal: tap the runes in order." },
	construct = { weakpoint = "its glowing core", crystals = "power cores" },
	caster = { crystals = "mana crystals", runes = "Undo the spell: tap the runes in order." },
	aquatic = { weakpoint = "the gap in its scales", runes = "Close the tide circle: tap the runes in order." },
	demon = { crystals = "dark crystals", runes = "Close the fire circle: tap the runes in order." },
	growth = { weakpoint = "the glowing knot", crystals = "glowing seeds" },
}

-- a game's spec for the boss's `phase` (2 = its first change), from the fight's rng stream
function FightTurns.gameFor(family: string, phase: number, rng: any): any
	local list = FightTurns.GAMES[family] or FightTurns.GAMES.brute
	local idx = ((math.max(2, phase) - 2) % #list) + 1
	local kind = list[idx]
	local hard = math.max(0, phase - 2) -- a later change is a little harder
	local words = FightTurns.GAME_WORDS[kind]
	local thing = FightTurns.FAMILY_THING[family] and FightTurns.FAMILY_THING[family][kind] or nil
	local spec: any = { kind = kind, family = family, phase = phase, title = words.title, tip = words.tip }
	if kind == "weakpoint" then
		spec.points = 4 + math.min(1, hard)
		spec.rounds = 3
		spec.window = 2.2 - 0.2 * math.min(2, hard)
		spec.time = spec.rounds * spec.window + 1
		spec.glows = {}
		for i = 1, spec.rounds do
			spec.glows[i] = Rng.int(rng, 1, spec.points)
		end
		if thing then
			spec.tip = "Tap " .. thing .. " when it glows!"
		end
	elseif kind == "struggle" then
		spec.time = 4.5
		spec.need = 18 + 3 * math.min(2, hard)
		spec.maxTaps = math.floor(spec.time * 14)
		if thing then
			spec.tip = thing
		end
	elseif kind == "runes" then
		spec.runes = 4 + math.min(1, hard)
		local order = {}
		local pool = {}
		for i = 1, spec.runes do
			table.insert(pool, i)
		end
		for i = #pool, 2, -1 do
			local j = Rng.int(rng, 1, i)
			pool[i], pool[j] = pool[j], pool[i]
		end
		for i = 1, 4 do
			order[i] = pool[i]
		end
		spec.order = order
		spec.show = 0.6 * #order + 0.6
		spec.time = spec.show + 7
		if thing then
			spec.tip = thing
		end
	elseif kind == "crystals" then
		spec.count = 3 + math.min(1, hard)
		spec.hits = 3
		spec.time = 6 + spec.count * 0.5
		if thing then
			spec.tip = "Break the " .. thing .. " feeding it!"
		end
	end
	return spec
end

local function int(x: any, lo: number, hi: number): number
	if type(x) ~= "number" or x ~= x then
		return lo
	end
	return math.clamp(math.floor(x), lo, hi)
end

-- what a client says happened in a game, made safe, and scored. `input` may be nil (no answer
-- in time: a timeout). A result can never be better than a perfect run.
function FightTurns.scoreGame(spec: any, input: any): any
	if type(spec) ~= "table" then
		return { score = 0, won = false, perfect = false, timedOut = true }
	end
	if type(input) ~= "table" then
		return { score = 0, won = false, perfect = false, timedOut = true }
	end
	local score, won, perfect = 0, false, false
	if spec.kind == "weakpoint" then
		local hits = int(input.hits, 0, spec.rounds or 3)
		score = hits / math.max(1, spec.rounds or 3)
		won = hits >= math.max(1, (spec.rounds or 3) - 1)
		perfect = hits >= (spec.rounds or 3)
	elseif spec.kind == "struggle" then
		local taps = int(input.taps, 0, spec.maxTaps or 60)
		local need = math.max(1, spec.need or 18)
		score = math.min(1, taps / need)
		won = taps >= need
		perfect = taps >= math.ceil(need * 1.35)
	elseif spec.kind == "runes" then
		local order = spec.order or {}
		local got = 0
		if type(input.order) == "table" then
			for i = 1, #order do
				local v = input.order[i]
				if type(v) == "number" and v == order[i] then
					got = i
				else
					break
				end
			end
		end
		score = got / math.max(1, #order)
		won = got >= #order
		perfect = won and (input.mistakes == nil or input.mistakes == 0)
	elseif spec.kind == "crystals" then
		local broken = int(input.broken, 0, spec.count or 3)
		score = broken / math.max(1, spec.count or 3)
		won = broken >= (spec.count or 3)
		perfect = won and int(input.left, 0, 60) >= 2
	end
	return { score = score, won = won, perfect = perfect, timedOut = input.timedOut == true and not won }
end

-- what a game's outcome does (Battle applies it; the words are for the log)
FightTurns.WIN_DAMAGE = 0.08
FightTurns.PERFECT_DAMAGE = 0.12
FightTurns.FAIL = {
	struggle = { hurt = 0.08, line = "It shoves you back and lands a hit." },
	weakpoint = { fury = 2, line = "It shakes you off and gets angry: its blows hit harder." },
	runes = { ward = 2, line = "The seal holds: your hits do less for a while." },
	crystals = { heal = 0.06, line = "The crystals pour power back into it." },
}
FightTurns.WIN_LINE = {
	struggle = "You push it back. It staggers!",
	weakpoint = "A clean hit on its weak point. It staggers!",
	runes = "The seal breaks. It staggers!",
	crystals = "The crystals shatter. It staggers!",
}

return FightTurns
