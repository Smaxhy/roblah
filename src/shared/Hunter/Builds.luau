--[[
	BUILDS (BitLeveling, ORIGINAL game content): every life's stats have a SHAPE.

	THE PROFILE. When a life is born it is dealt a profile: a PRIMARY stat, usually a SECONDARY
	one, and a WEAK one. The profile is drawn by weight: the talent the life was born with, the
	classes it leans to (the creator's pick), its other traits and its family all tilt it, and
	now and then (SURPRISE, 15%) it is drawn from flat weights: a bookish family's child who
	turns out to be all legs. It is dealt from a dice of its own (a hash of the life's id), so
	the life's own dice roll exactly as they would without it.
		at birth      primary +3 (+4 with no secondary), secondary +2, weak -2
		growth        every gain in a stat (training, raids, events, childhood, lessons) is
		              multiplied: primary x1.2 (x1.25 alone), secondary x1.1, weak x0.85
		Vitality      is the body: its "growth" is what a heal brings back (x1.12, x1.05, x0.95),
		              and the profile moves its ceiling (+6%, +3%, -3% max Vitality)
	When a Hunter AWAKENS the profile is drawn again from what it was: the class leans to the
	profile (a class whose main stat is the primary is twice as likely), then the profile leans
	to the class (65% it stays, 15% the class's main stat takes over as primary, 20% the mana
	reshapes it, leaning to the class's stats).

	THE ARCHETYPE. An awakened Hunter's class and profile make an archetype: 24 of them, four a
	class (three keyed to a stat, one for everything else). The class's archetype for the
	primary stat wins; else the one for the secondary; else the class's own. Each is a trait
	("Archetype: Berserker"), so its clash numbers work everywhere a trait's do (the life sim's
	clashes, Health, MP, toughness), plus a LIVE part the walked city reads
	(server/HunterLive/init.luau, buildLive) and a PARTY part an NPC brings to your fights.
	NPC Hunters get profiles and archetypes too (Builds.forNpc, from a hash of who they are).

		Builds.ARCHETYPES / byId / ofClass(class)       the list
		Builds.roll(rand, lean)                          a profile
		Builds.awaken(rand, build, class, lean)          the profile after an awakening
		Builds.archetypeFor(class, build)                the archetype
		Builds.growth(build, key, vital?)                the growth multiplier
		Builds.label(build)                              "Primary: Agility (x1.2 growth) · ..."
		Builds.forNpc(key, class?, lean?)                an NPC's build
		Builds.hooks                                     what the engine calls (pack.builds)
]]

local Builds = {}

Builds.STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "charisma", "luck" }
Builds.NAMES = { strength = "Strength", agility = "Agility", intelligence = "Intelligence", vitality = "Vitality", willpower = "Mana", charisma = "Charisma", luck = "Luck" }
Builds.SHORT = { strength = "STR", agility = "AGI", intelligence = "INT", vitality = "VIT", willpower = "MP", charisma = "CHA", luck = "LCK" }
Builds.VITAL = "vitality"
-- the growth multipliers (solo: a primary with no secondary beside it). Softened by about half
-- (the user: "nerf the buffs you get"; were x1.4, x1.5, x1.2, x0.75 and x1.25, x1.3, x1.1, x0.9,
-- the birth nudge +6, +8, +3, -3, and the ceiling +12%, +15%, +6%, -5%)
Builds.GROWTH = { primary = 1.2, solo = 1.25, secondary = 1.1, weak = 0.85 }
Builds.VITAL_GROWTH = { primary = 1.12, solo = 1.15, secondary = 1.05, weak = 0.95 }
Builds.HEALTH = { primary = 0.06, solo = 0.08, secondary = 0.03, weak = -0.03 }
Builds.NUDGE = { primary = 3, solo = 4, secondary = 2, weak = -2 }
Builds.SECONDARY_CHANCE = 0.75
Builds.SURPRISE = 0.15
-- what an awakening does to the profile: keep it, the class's stat takes over, reshaped
Builds.AWAKEN = { keep = 0.65, class = 0.15 }
-- the stats each class leans on (main stat first, weighted)
Builds.CLASS_STATS = {
	fighter = { strength = 3, vitality = 1 },
	mage = { intelligence = 3, willpower = 1 },
	assassin = { agility = 3, luck = 1 },
	tanker = { vitality = 3, willpower = 1 },
	ranger = { agility = 2, intelligence = 1, luck = 1 },
	healer = { willpower = 3, charisma = 1 },
}
Builds.CLASS_MAIN = { fighter = "strength", mage = "intelligence", assassin = "agility", tanker = "vitality", ranger = "agility", healer = "willpower" }
Builds.CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
Builds.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }

-- ── THE ARCHETYPES ─────────────────────────────────────────────────────────
-- trait: the life sim's numbers (a trait's fields: clash, heads, fight, toughness, maxHealth,
--        mana, manaRegen)
-- live:  the walked city's (server/HunterLive/init.luau buildLive):
--        dmg      every blow and skill, x(1 + dmg)
--        attack   plain blows only, x(1 + attack)
--        skill    skills only, x(1 + skill)
--        crit     + crit chance; critMult + crit damage
--        haste    blows come this much faster (x(1 - haste) between them)
--        cool     cooldowns this much shorter
--        hp       + max Health, a share; speed + walk speed, a share
--        heal     + healing done, a share
--        rage     up to this much more damage as your Health falls to nothing
--        execute  this much more damage to a monster under 30% Health
--        reflect  this share of a blow taken goes back into the monster
--        dodge    more dodge charges; fortune a share more crystals from pickups and chests
-- party: what an NPC Hunter of this archetype adds to your fights beside the class's own
--        (base: x(1 + base) of the class's power; heads: + points; absorb: + share)
local LIST = {
	-- FIGHTER
	{ id = "berserker", class = "fighter", stats = { "strength" }, name = "Berserker", perk = "Red Rage", line = "Hits harder the more it hurts.",
		trait = { clash = { strength = { base = 2 } } }, live = { rage = 0.3 }, party = { base = 0.3 } },
	{ id = "duelist", class = "fighter", stats = { "agility" }, name = "Duelist", perk = "Riposte Rhythm", line = "Quick hands, clean openings.",
		trait = { clash = { agility = { coinPower = 1 } }, heads = 3 }, live = { crit = 0.06, haste = 0.08 }, party = { heads = 3 } },
	{ id = "warlord", class = "fighter", stats = { "charisma" }, name = "Warlord", perk = "Banner Voice", line = "The front line moves when this one moves.",
		trait = { clash = { charisma = { base = 2 } }, fight = { base = 1 } }, live = { dmg = 0.06, hp = 0.05 }, party = { base = 0.15, heads = 2 } },
	{ id = "vanguard", class = "fighter", stats = { "vitality" }, default = true, name = "Vanguard", perk = "Front Rank", line = "First through the door, last to fall back.",
		trait = { fight = { base = 1 }, toughness = 0.95 }, live = { dmg = 0.05, hp = 0.08 }, party = { absorb = 0.03 } },
	-- MAGE
	{ id = "arcanist", class = "mage", stats = { "intelligence" }, name = "Arcanist", perk = "Deep Formulae", line = "Every spell worked out to the last decimal.",
		trait = { clash = { intelligence = { base = 2, coinPower = 1 } } }, live = { skill = 0.12 }, party = { base = 0.3 } },
	{ id = "wellspring", class = "mage", stats = { "willpower" }, name = "Wellspring", perk = "Bottomless Well", line = "Runs dry long after everyone else.",
		trait = { clash = { willpower = { base = 2 } }, mana = 30, manaRegen = 0.2 }, live = { cool = 0.05 }, party = { base = 0.15 } },
	{ id = "battlemage", class = "mage", stats = { "strength" }, name = "Battlemage", perk = "Spell-Edged Blows", line = "A Mage who walks up and hits things.",
		trait = { clash = { strength = { base = 1 }, intelligence = { base = 1 } } }, live = { attack = 0.15 }, party = { base = 0.2, absorb = 0.02 } },
	{ id = "starcaller", class = "mage", stats = { "agility", "luck" }, default = true, name = "Starcaller", perk = "Quick Sigils", line = "Short spells, fast hands, a lot of them.",
		trait = { heads = 3 }, live = { cool = 0.1, crit = 0.03 }, party = { heads = 3 } },
	-- ASSASSIN
	{ id = "fortunes_edge", class = "assassin", stats = { "luck" }, name = "Fortune's Edge", perk = "Lucky Opening", line = "The gap in the armour is always where it looks.",
		trait = { clash = { luck = { base = 2 } }, heads = 6 }, live = { crit = 0.08, critMult = 0.25 }, party = { heads = 5 } },
	{ id = "shadowstep", class = "assassin", stats = { "agility" }, name = "Shadowstep", perk = "Between Heartbeats", line = "Gone before the blow lands.",
		trait = { clash = { agility = { base = 2 } }, heads = 2 }, live = { haste = 0.1, dodge = 1, speed = 0.06 }, party = { heads = 4 } },
	{ id = "reaper", class = "assassin", stats = { "strength" }, name = "Reaper", perk = "Last Cut", line = "Finishes what someone else started.",
		trait = { clash = { strength = { coinPower = 1 } } }, live = { execute = 0.35 }, party = { base = 0.25 } },
	{ id = "nightblade", class = "assassin", stats = { "intelligence" }, default = true, name = "Nightblade", perk = "Venom Habit", line = "Patient, quiet, and always a little poisonous.",
		trait = { heads = 3, fight = { base = 1 } }, live = { crit = 0.04, dmg = 0.04 }, party = { heads = 3, base = 0.1 } },
	-- TANKER
	{ id = "bulwark", class = "tanker", stats = { "vitality" }, name = "Bulwark", perk = "Unmoving", line = "A wall that learned to walk.",
		trait = { toughness = 0.88, maxHealth = 15 }, live = { hp = 0.15 }, party = { absorb = 0.05 } },
	{ id = "siegebreaker", class = "tanker", stats = { "strength" }, name = "Siegebreaker", perk = "Shield Bash", line = "Blocks with the shield, then hits with it.",
		trait = { clash = { strength = { base = 2 } }, toughness = 0.95 }, live = { dmg = 0.08, reflect = 0.1 }, party = { base = 0.2, absorb = 0.02 } },
	{ id = "aegis", class = "tanker", stats = { "willpower" }, name = "Aegis", perk = "Mana Shell", line = "A skin of mana over the armour.",
		trait = { clash = { willpower = { base = 1 } }, toughness = 0.92, manaRegen = 0.15 }, live = { hp = 0.05 }, party = { absorb = 0.04 } },
	{ id = "stalwart", class = "tanker", stats = { "charisma" }, default = true, name = "Stalwart", perk = "Hold the Line", line = "Never the strongest, never the one who breaks.",
		trait = { toughness = 0.94, maxHealth = 10 }, live = { hp = 0.08 }, party = { absorb = 0.03 } },
	-- RANGER
	{ id = "hawkeye", class = "ranger", stats = { "agility" }, name = "Hawkeye", perk = "Long Sight", line = "Sees the weak point from across the street.",
		trait = { clash = { agility = { base = 1 } }, heads = 4 }, live = { crit = 0.06, skill = 0.06 }, party = { heads = 5 } },
	{ id = "tactician", class = "ranger", stats = { "intelligence" }, name = "Tactician", perk = "Snare Craft", line = "The fight was over before it started.",
		trait = { clash = { intelligence = { base = 2 } } }, live = { cool = 0.1, skill = 0.06 }, party = { base = 0.15, heads = 2 } },
	{ id = "wayfinder", class = "ranger", stats = { "luck" }, name = "Wayfinder", perk = "Found Paths", line = "Always finds the side passage, and what's in it.",
		trait = { clash = { luck = { base = 2 } }, heads = 2 }, live = { fortune = 0.15, crit = 0.03 }, party = { heads = 3 } },
	{ id = "pathfinder", class = "ranger", stats = { "vitality" }, default = true, name = "Pathfinder", perk = "Light Feet", line = "Covers ground nobody else can.",
		trait = { heads = 2, fight = { base = 1 } }, live = { speed = 0.08, haste = 0.05 }, party = { heads = 3 } },
	-- HEALER
	{ id = "lifewarden", class = "healer", stats = { "willpower" }, name = "Lifewarden", perk = "Deep Mending", line = "Heals that close what shouldn't close.",
		trait = { clash = { willpower = { base = 2 } }, manaRegen = 0.1 }, live = { heal = 0.2 }, party = { absorb = 0.05 } },
	{ id = "beacon", class = "healer", stats = { "charisma" }, name = "Beacon", perk = "Rallying Light", line = "People fight better where they can see this one.",
		trait = { clash = { charisma = { base = 2 } } }, live = { heal = 0.1, dmg = 0.05 }, party = { absorb = 0.03, heads = 3 } },
	{ id = "oracle", class = "healer", stats = { "intelligence" }, name = "Oracle", perk = "Foresight", line = "Heals the wound before it happens.",
		trait = { clash = { intelligence = { base = 1 } }, heads = 3, manaRegen = 0.1 }, live = { cool = 0.1 }, party = { heads = 3, absorb = 0.02 } },
	{ id = "mender", class = "healer", stats = { "vitality" }, default = true, name = "Mender", perk = "Steady Hands", line = "Calm in every emergency.",
		trait = { clash = { willpower = { base = 1 } }, toughness = 0.95 }, live = { heal = 0.1 }, party = { absorb = 0.03 } },
}
Builds.ARCHETYPES = LIST
local byId: { [string]: any } = {}
for _, a in LIST do
	byId[a.id] = a
end
Builds.byId = byId

function Builds.ofClass(class: string): { any }
	local out = {}
	for _, a in LIST do
		if a.class == class then
			table.insert(out, a)
		end
	end
	return out
end

-- ── what an archetype does, in words ───────────────────────────────────────
local function pct(x: number): string
	return tostring(math.floor(x * 100 + 0.5)) .. "%"
end
function Builds.effectText(a: any): string
	local parts = {}
	local t = a.trait or {}
	for stat, v in t.clash or {} do
		local nm = Builds.NAMES[stat] or stat
		if (v.base or 0) > 0 then
			table.insert(parts, string.format("+%d Attack with %s", v.base, nm))
		end
		if (v.coinPower or 0) > 0 then
			table.insert(parts, string.format("+%d power per strike with %s", v.coinPower, nm))
		end
	end
	if t.fight and (t.fight.base or 0) > 0 then
		table.insert(parts, string.format("+%d Attack in fights", t.fight.base))
	end
	if (t.heads or 0) > 0 then
		table.insert(parts, string.format("+%d%% hit chance", t.heads))
	end
	if t.toughness then
		table.insert(parts, pct(1 - t.toughness) .. " less damage taken")
	end
	if (t.maxHealth or 0) > 0 then
		table.insert(parts, string.format("+%d max Vitality", t.maxHealth))
	end
	if (t.mana or 0) > 0 then
		table.insert(parts, string.format("+%d max MP", t.mana))
	end
	if (t.manaRegen or 0) > 0 then
		table.insert(parts, "MP comes back " .. pct(t.manaRegen) .. " faster")
	end
	local L = a.live or {}
	local live = {}
	if L.rage then
		table.insert(live, "up to " .. pct(L.rage) .. " more damage as your Health falls")
	end
	if L.execute then
		table.insert(live, pct(L.execute) .. " more damage to a monster under 30% Health")
	end
	if L.dmg then
		table.insert(live, "+" .. pct(L.dmg) .. " damage")
	end
	if L.attack then
		table.insert(live, "+" .. pct(L.attack) .. " to plain blows")
	end
	if L.skill then
		table.insert(live, "+" .. pct(L.skill) .. " skill damage")
	end
	if L.crit then
		table.insert(live, "+" .. pct(L.crit) .. " crit chance")
	end
	if L.critMult then
		table.insert(live, "crits hit " .. pct(L.critMult) .. " harder")
	end
	if L.haste then
		table.insert(live, "blows " .. pct(L.haste) .. " faster")
	end
	if L.cool then
		table.insert(live, "cooldowns " .. pct(L.cool) .. " shorter")
	end
	if L.hp then
		table.insert(live, "+" .. pct(L.hp) .. " Health")
	end
	if L.speed then
		table.insert(live, "+" .. pct(L.speed) .. " speed")
	end
	if L.heal then
		table.insert(live, "heals " .. pct(L.heal) .. " stronger")
	end
	if L.reflect then
		table.insert(live, pct(L.reflect) .. " of a blow taken goes back")
	end
	if L.dodge then
		table.insert(live, string.format("+%d dodge", L.dodge))
	end
	if L.fortune then
		table.insert(live, "+" .. pct(L.fortune) .. " crystals from pickups and chests")
	end
	local s = ""
	if #parts > 0 then
		s = "In fights: " .. table.concat(parts, ", ") .. "."
	end
	if #live > 0 then
		s ..= (if s ~= "" then " " else "") .. "In the city: " .. table.concat(live, ", ") .. "."
	end
	return s
end

-- the trait each archetype is (pack.traits["arch_<id>"]): "Archetype: Berserker"
function Builds.traitId(id: string): string
	return "arch_" .. id
end
function Builds.traits(): ({ [string]: any }, { string })
	local out, order = {}, {}
	for _, a in LIST do
		local def: any = {
			name = "Archetype: " .. a.name,
			desc = a.perk .. ". " .. a.line .. " " .. Builds.effectText(a) .. " (" .. Builds.CLASS_NAMES[a.class] .. ")",
			archetype = a.id,
		}
		for k, v in a.trait or {} do
			def[k] = v
		end
		local id = Builds.traitId(a.id)
		out[id] = def
		table.insert(order, id)
	end
	return out, order
end

-- ── a dice of its own ──────────────────────────────────────────────────────
local function hashOf(key: string): number
	local h = 5381
	for i = 1, #key do
		h = (h * 33 + string.byte(key, i)) % 2147483647
	end
	if h == 0 then
		h = 1
	end
	return h
end
Builds.hashOf = hashOf
-- a float in [0, 1) from a string, again and again
function Builds.rand(key: string): () -> number
	local h = hashOf(key)
	for _ = 1, 3 do
		h = (h * 48271) % 2147483647
	end
	return function(): number
		h = (h * 48271) % 2147483647
		return (h - 1) / 2147483646
	end
end

local function weighted(rand: () -> number, keys: { string }, weights: { [string]: number }): string?
	local total = 0
	for _, k in keys do
		total += math.max(0, weights[k] or 0)
	end
	if total <= 0 then
		return keys[1]
	end
	local r = rand() * total
	for _, k in keys do
		r -= math.max(0, weights[k] or 0)
		if r < 0 then
			return k
		end
	end
	return keys[#keys]
end

-- ── the profile ────────────────────────────────────────────────────────────
local BASE_WEIGHT = { strength = 10, agility = 10, intelligence = 10, vitality = 9, willpower = 9, charisma = 8, luck = 7 }

-- the weights a life's profile is drawn with: a base for every stat, plus its leaning
function Builds.weights(lean: { [string]: number }?, flat: boolean?): { [string]: number }
	local w = {}
	for _, k in Builds.STATS do
		w[k] = BASE_WEIGHT[k] + (if flat then 0 else math.max(0, (lean and lean[k]) or 0))
	end
	return w
end

-- a profile: { p = primary, s = secondary?, w = weak, sur = true when it was a surprise }
function Builds.roll(rand: () -> number, lean: { [string]: number }?): any
	local surprise = rand() < Builds.SURPRISE
	local w = Builds.weights(lean, surprise)
	local p = weighted(rand, Builds.STATS, w) :: string
	local rest = {}
	for _, k in Builds.STATS do
		if k ~= p then
			table.insert(rest, k)
		end
	end
	local s = nil
	if rand() < Builds.SECONDARY_CHANCE then
		s = weighted(rand, rest, w)
	end
	-- the weak stat leans the other way: what the life leans to least. With no leaning each
	-- stat is as likely to be weak as primary (its base weight), so no stat is weaker across
	-- everyone (Luck and Charisma, the rarer primaries, aren't the commoner weak ones)
	local inv = {}
	local weakFrom = {}
	for _, k in rest do
		if k ~= s then
			table.insert(weakFrom, k)
			inv[k] = BASE_WEIGHT[k] * BASE_WEIGHT[k] / math.max(1, w[k])
		end
	end
	local weak = weighted(rand, weakFrom, inv)
	return { p = p, s = s, w = weak, sur = if surprise then true else nil }
end

-- the profile after an awakening into `class`
function Builds.awaken(rand: () -> number, build: any, class: string, lean: { [string]: number }?): any
	local main = Builds.CLASS_MAIN[class] or "strength"
	local out = { p = build.p, s = build.s, w = build.w }
	local r = rand()
	local how = "keep"
	if r < Builds.AWAKEN.keep or build.p == main then
		how = "keep"
	elseif r < Builds.AWAKEN.keep + Builds.AWAKEN.class then
		how = "class"
		-- the class's stat takes over; what led before comes second
		out.s = out.p
		out.p = main
	else
		how = "reshaped"
		local l = {}
		for k, v in lean or {} do
			l[k] = v
		end
		for k, v in Builds.CLASS_STATS[class] or {} do
			l[k] = (l[k] or 0) + v * 6
		end
		local again = Builds.roll(rand, l)
		out.p, out.s, out.w = again.p, again.s, again.w
	end
	-- a class with a second stat may bring it out
	if out.s == nil and out.p ~= main and rand() < 0.5 then
		out.s = main
	end
	if out.s == out.p then
		out.s = nil
	end
	if out.w == out.p or out.w == out.s then
		local from = {}
		local inv = {}
		local cs = Builds.CLASS_STATS[class] or {}
		for _, k in Builds.STATS do
			if k ~= out.p and k ~= out.s then
				table.insert(from, k)
				inv[k] = 10 / (1 + (cs[k] or 0) * 3)
			end
		end
		out.w = weighted(rand, from, inv)
	end
	return out, how
end

-- how much more likely an awakening is to land in `class` for a life with this profile
function Builds.classWeight(build: any, class: string): number
	if type(build) ~= "table" then
		return 1
	end
	local cs = Builds.CLASS_STATS[class] or {}
	local m = 1
	if (cs[build.p] or 0) >= 3 then
		m += 1 -- the class is made for the primary: twice as likely
	elseif (cs[build.p] or 0) > 0 then
		m += 0.5
	end
	if build.s and (cs[build.s] or 0) >= 2 then
		m += 0.3
	end
	if build.w and (cs[build.w] or 0) >= 3 then
		m *= 0.6 -- a body weak in the class's own stat seldom wakes into it
	end
	return m
end

function Builds.archetypeFor(class: string?, build: any): any
	if not class or not Builds.CLASS_MAIN[class] then
		return nil
	end
	local list = Builds.ofClass(class)
	local function keyed(stat: string?): any
		if not stat then
			return nil
		end
		for _, a in list do
			if not a.default and table.find(a.stats, stat) then
				return a
			end
		end
		return nil
	end
	local a = keyed(build and build.p) or keyed(build and build.s)
	if a then
		return a
	end
	for _, d in list do
		if d.default then
			return d
		end
	end
	return list[1]
end

function Builds.roleOf(build: any, key: string): string?
	if type(build) ~= "table" then
		return nil
	end
	if build.p == key then
		return if build.s then "primary" else "solo"
	elseif build.s == key then
		return "secondary"
	elseif build.w == key then
		return "weak"
	end
	return nil
end

function Builds.growth(build: any, key: string, vital: boolean?): number
	local role = Builds.roleOf(build, key)
	if not role then
		return 1
	end
	local t = if vital then Builds.VITAL_GROWTH else Builds.GROWTH
	return t[role] or 1
end

function Builds.healthMult(build: any): number
	local role = Builds.roleOf(build, Builds.VITAL)
	return 1 + (if role then Builds.HEALTH[role] or 0 else 0)
end

local function mult(x: number): string
	local s = string.format("%.2f", x)
	s = string.gsub(s, "0+$", "")
	s = string.gsub(s, "%.$", "")
	return "×" .. s
end
Builds.mult = mult

-- "Primary: Agility (×1.2 growth) · Secondary: Luck · Weak: Vitality"
function Builds.label(build: any): string
	if type(build) ~= "table" or not build.p then
		return ""
	end
	local parts = { string.format("Primary: %s (%s growth)", Builds.NAMES[build.p] or build.p, mult(Builds.growth(build, build.p, build.p == Builds.VITAL))) }
	if build.s then
		table.insert(parts, "Secondary: " .. (Builds.NAMES[build.s] or build.s))
	end
	if build.w then
		table.insert(parts, "Weak: " .. (Builds.NAMES[build.w] or build.w))
	end
	return table.concat(parts, " · ")
end

-- what a screen shows: the three roles with their multipliers, and the archetype
function Builds.view(build: any, class: string?): any
	if type(build) ~= "table" or not build.p then
		return nil
	end
	local function row(key: string?): any
		if not key then
			return nil
		end
		local vital = key == Builds.VITAL
		return { stat = key, name = Builds.NAMES[key] or key, short = Builds.SHORT[key], growth = Builds.growth(build, key, vital), text = mult(Builds.growth(build, key, vital)) }
	end
	local a = build.arch and byId[build.arch] or nil
	local health = Builds.healthMult(build)
	return {
		primary = row(build.p),
		secondary = row(build.s),
		weak = row(build.w),
		label = Builds.label(build),
		surprise = build.sur == true,
		awakened = build.aw == true,
		reshaped = build.how,
		born = if build.born then Builds.label(build.born) else nil,
		health = if health ~= 1 then health else nil,
		archetype = if a
			then { id = a.id, name = a.name, perk = a.perk, line = a.line, class = a.class, className = Builds.CLASS_NAMES[a.class], effect = Builds.effectText(a) }
			else nil,
		-- an unawakened life: the archetypes its profile points at, one a class
		leans = if not a and class == nil then Builds.leansView(build) else nil,
	}
end

-- for a life that hasn't awakened yet: which archetype each class would make of this profile
function Builds.leansView(build: any): { any }
	local out = {}
	for _, c in Builds.CLASSES do
		local a = Builds.archetypeFor(c, build)
		if a and not a.default then
			table.insert(out, { class = c, className = Builds.CLASS_NAMES[c], name = a.name })
		end
	end
	return out
end

-- an NPC's build, from a key that names them (the same person always has the same one)
function Builds.forNpc(key: string, class: string?, lean: { [string]: number }?): any
	local rand = Builds.rand(key .. ":build")
	local l = {}
	for k, v in lean or {} do
		l[k] = v
	end
	for k, v in (class and Builds.CLASS_STATS[class]) or {} do
		l[k] = (l[k] or 0) + v * 6
	end
	local b = Builds.roll(rand, l)
	local a = if class then Builds.archetypeFor(class, b) else nil
	b.arch = a and a.id
	return b
end

-- ── what the engine calls (pack.builds) ────────────────────────────────────
-- Everything here takes the Sim and the life. A life saved before builds existed is given its
-- profile the first time it's looked at (Builds.ensure), from the same hash, so it never
-- changes after.
local hooks = {}
Builds.hooks = hooks
hooks.Builds = Builds

-- an NPC Hunter's build and archetype (Engine/Party): from who they are (a roster Hunter is the
-- same in every life; anyone else, the same in this one), redrawn only if their class changes
function hooks.npc(sim: any, life: any, rel: any): any
	if type(rel) ~= "table" or (tonumber(rel.rank) or 0) <= 0 or type(rel.class) ~= "string" or not Builds.CLASS_STATS[rel.class] then
		return nil
	end
	local b = rel.build
	if type(b) == "table" and b.p and b.cls == rel.class then
		return b
	end
	local key = if rel.roster then "roster:" .. tostring(rel.roster) else tostring(life.id) .. ":" .. tostring(rel.id)
	b = Builds.forNpc(key, rel.class)
	b.cls = rel.class
	rel.build = b
	return b
end
function hooks.npcArchetype(sim: any, life: any, rel: any): any
	local b = hooks.npc(sim, life, rel)
	return b and b.arch and byId[b.arch]
end

local function addLean(l: { [string]: number }, key: string?, n: number)
	if key and BASE_WEIGHT[key] then
		l[key] = (l[key] or 0) + n
	end
end
-- how a trait leans a profile: the stats it grows, checks and adds to
local function traitLean(l: { [string]: number }, def: any, k: number)
	if type(def) ~= "table" then
		return
	end
	if def.affinity then
		for stat, n in Builds.CLASS_STATS[def.affinity] or {} do
			addLean(l, stat, n * 4 * k)
		end
	end
	if type(def.growth) == "table" then
		for stat in def.growth do
			addLean(l, stat, 12 * k)
		end
	end
	for stat in (type(def.clash) == "table" and def.clash) or {} do
		addLean(l, stat, 6 * k)
	end
	for stat in (type(def.stats) == "table" and def.stats) or {} do
		addLean(l, stat, 5 * k)
	end
	if type(def.toughness) == "number" then
		addLean(l, "vitality", 6 * k)
	end
	if type(def.heads) == "number" then
		addLean(l, "agility", 2 * k)
		addLean(l, "luck", 2 * k)
	end
	if type(def.fight) == "table" then
		addLean(l, "strength", 4 * k)
	end
	if type(def.yearly) == "table" and def.yearly.vitality then
		addLean(l, "vitality", 4 * k)
	end
end

-- the leaning of a life at birth: its talent (most), its other traits, the classes it leans
-- to, its family
function hooks.lean(sim: any, life: any): { [string]: number }
	local l: { [string]: number } = {}
	local tdef = life.talent and sim:traitDef(life.talent)
	traitLean(l, tdef, 1)
	for _, id in life.traits or {} do
		if id ~= life.talent then
			traitLean(l, sim:traitDef(id), 0.5)
		end
	end
	for _, c in life.affinities or {} do
		for stat, n in Builds.CLASS_STATS[c] or {} do
			addLean(l, stat, n * 5)
		end
	end
	local origin = sim.originsById and sim.originsById[life.origin or ""]
	for stat, n in (origin and origin.stats) or {} do
		addLean(l, stat, math.max(0, n) * 2)
	end
	return l
end

local function nudge(sim: any, life: any, key: string?, n: number)
	if key and life.stats[key] ~= nil and n ~= 0 then
		local cap = sim:statCap(life, key)
		life.stats[key] = math.clamp(life.stats[key] + n, 1, math.max(life.stats[key], cap))
	end
end

-- a life is born: its profile, and the stats lean that way already
function hooks.atBirth(sim: any, life: any, report: any?)
	local rand = Builds.rand(tostring(life.id) .. ":build")
	local b = Builds.roll(rand, hooks.lean(sim, life))
	b.v = 1
	life.build = b
	local N = Builds.NUDGE
	nudge(sim, life, b.p, if b.s then N.primary else N.solo)
	nudge(sim, life, b.s, N.secondary)
	if b.w ~= sim.vital then
		nudge(sim, life, b.w, N.weak)
	end
	if report and sim.push then
		sim:push(life, report, {
			kind = "system",
			tone = "strange",
			build = true,
			text = "Your build: " .. Builds.label(b) .. "." .. (if b.sur then " (Nobody in the family saw that coming.)" else ""),
		})
	end
	return b
end

-- a life from before builds: a profile, from the same hash (no stat nudge: it's grown already)
function hooks.ensure(sim: any, life: any): any
	if type(life.build) == "table" and life.build.p then
		return life.build
	end
	local rand = Builds.rand(tostring(life.id) .. ":build")
	local b = Builds.roll(rand, hooks.lean(sim, life))
	b.v = 1
	life.build = b
	-- an awakened Hunter from before builds: its archetype, from its class
	local class = hooks.classOf(life)
	if class then
		local a = Builds.archetypeFor(class, b)
		if a then
			b.arch = a.id
			b.aw = true
			if sim.addTrait then
				sim:addTrait(life, Builds.traitId(a.id))
			end
		end
	end
	return b
end

function hooks.classOf(life: any): string?
	for _, c in Builds.CLASSES do
		if life.flags and life.flags["class_" .. c] then
			return c
		end
	end
	return nil
end

-- the awakening's class roll leans to the profile
function hooks.classWeight(sim: any, life: any, class: string): number
	local b = hooks.ensure(sim, life)
	return Builds.classWeight(b, class)
end

-- the life awakened into `class`: the profile is drawn again, the archetype is set
function hooks.atAwakening(sim: any, life: any, class: string, extra: { any }?): any
	local before = hooks.ensure(sim, life)
	local rand = Builds.rand(tostring(life.id) .. ":awaken:" .. tostring(life.age))
	local after, how = Builds.awaken(rand, before, class, hooks.lean(sim, life))
	after.v = 1
	after.aw = true
	after.how = how
	after.born = { p = before.p, s = before.s, w = before.w }
	-- an archetype from before (a second awakening into the same class keeps its trait)
	if before.arch and before.arch ~= nil then
		local old = Builds.traitId(before.arch)
		if sim.removeTrait and sim:hasTrait(life, old) then
			sim:removeTrait(life, old)
		end
	end
	local a = Builds.archetypeFor(class, after)
	after.arch = a and a.id
	life.build = after
	if a and sim.addTrait then
		sim:addTrait(life, Builds.traitId(a.id))
	end
	if extra then
		local how2 = if how == "class" then " The mana pulled your build toward the class." elseif how == "reshaped" then " The awakening reshaped you from the ground up." else ""
		table.insert(extra, {
			kind = "system",
			tone = "strange",
			build = true,
			text = string.format("Archetype: %s (%s). %s%s", if a then a.name else "?", Builds.label(after), if a then a.perk .. ": " .. a.line else "", how2),
		})
	end
	return after, a
end

function hooks.growth(sim: any, life: any, key: string): number
	local b = life.build
	if type(b) ~= "table" then
		return 1
	end
	return Builds.growth(b, key, key == sim.vital)
end

-- a child grows into its build, with no dice (the same every time): the primary +1 at every
-- even age from 6, the secondary +1 at every age divisible by 4
function hooks.childYear(sim: any, life: any, addStat: (string, number) -> ())
	local b = life.build
	if type(b) ~= "table" or not b.p or life.age < 6 then
		return
	end
	if life.age % 2 == 0 and b.p ~= sim.vital then
		addStat(b.p, 1)
	end
	if b.s and life.age % 4 == 0 and b.s ~= sim.vital then
		addStat(b.s, 1)
	end
end

function hooks.healthMult(_sim: any, life: any): number
	return Builds.healthMult(life.build)
end

function hooks.view(sim: any, life: any): any
	local b = hooks.ensure(sim, life)
	return Builds.view(b, hooks.classOf(life))
end

-- the tokens an awakening card reads: {gBuild} and {gArch}
function hooks.tokens(life: any): (string, string)
	local b = life.build
	local a = type(b) == "table" and b.arch and byId[b.arch]
	return Builds.label(b), if a then a.name else "no archetype yet"
end

return Builds
