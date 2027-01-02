--[[
	THE LONG GAME (BitLeveling, ORIGINAL game content): everything that keeps growing over many
	hours in the live city, as plain data and pure functions. The server applies it
	(server/HunterLive/Progress.luau: it alone decides XP, points and mastery), the client draws
	it (client/HunterLive.luau, client/UI/ProgressionPanel.luau), the tests walk it
	(tests/progression_check.luau). No Roblox globals here.

	It belongs to the PLAYER, not to one life: it is kept in profile.Data.hlProg (plain data) and
	goes on from life to life, the way the Archive and the Endings do. None of it is the System's
	(that is one man's, and he isn't you): a Hunter Level is the Association's own measure of
	field experience, the number on a licence's renewal stamp.

	1. HUNTER LEVEL  1 to 1,000. XP from monsters put down (by their rank; a Gate's boss is worth
	   three), Gates walked into and cleared (or pulled out of, or lost), Gates stood by to the
	   end, Dungeon Breaks held, civilians helped, crystals collected, incidents answered and
	   moves used in a fight (Progression.XP). Progression.xpFor(level) is the XP from one level
	   to the next: the first hundred are about 131,000 XP, the road to 1,000 about 29 million.
	   Each rank has a soft CEILING (E 150 .. S 900): past it a tenth of the XP counts. The
	   Leveler has none.

	2. THE CONSTELLATION  a passive tree drawn as a night sky: 269 stars in seven constellations.
	   THE GATE (52 stars) is for everyone; each class has its own (36, the Lantern 37): the Fighter's
	   GREATSWORD, the Mage's STAFF, the Assassin's TWIN FANGS, the Tanker's KITE SHIELD, the
	   Ranger's DRAWN BOW, the Healer's LANTERN. A star is small (1 point: a little damage, mana,
	   cooldown, guard, healing, speed...), notable (2 points: it changes how a kind of move
	   works) or a keystone (3 points, at a constellation's far ends: a strong gift with a price).
	   Points: one a Hunter Level, and one or two for each title earned. A star can be charted if
	   it is its constellation's first star or touches a charted one. The Gate's stars are shared
	   by every class; each class keeps its own chart, and only the class of the life being lived
	   counts (available = points - spent in the Gate - spent in that class's constellation).
	   A constellation can be released for a price (Progression.respecCost: mana shards, or the
	   life's money).

	3. MASTERY  every move in Hunter/Abilities (all of them, whatever file they came from) gains
	   mastery when it is used in a fight: ranks I to V, each a little stronger and quicker; at V
	   the move AWAKENS into a new mode with its own name: half again as big, stronger, with
	   more of it, in its own colours (Progression.evolvedName, Progression.evolved). At III it
	   learns something its kind lacked, at VIII a combo brings it back sooner (Hunter/SkillKit);
	   past V, ranks VI to X make the awakened move a little stronger again.

	4. TITLES  over a hundred, earned by feats in the city, in Gates and in the life. One is worn under the
	   Hunter's name; each has a small bonus, and each earned adds to the constellation's points.

	Progression.effective(move, bonuses, mods, rank, class) is the one place where all of that
	meets a move: it returns the move as this Hunter casts it (damage, mana, cooldown, guard,
	heal, reach, what it does), and the server resolves that, never the base move.
]]

local Abilities = require(script.Parent:WaitForChild("Abilities"))

local Progression = {}

-- ══ 1. HUNTER LEVEL ════════════════════════════════════════════════════════
-- (the user: "level cap raised from 100 to around 1,000 with a much harder XP curve; normal
-- Hunters hit a soft ceiling by rank") The first hundred levels cost what they always did (a
-- record that stood at 100 still does); from 100 the road is far longer: about 3,400 XP a level
-- at 100, 67,000 at 999, about 29 million to the top.
Progression.MAX_LEVEL = 1000
Progression.MOST_GIFT = 20000 -- skill points given by hand, at most
Progression.OLD_MAX = 100
local NEED: { number } = {}
local CUM: { number } = { 0 }
for L = 1, Progression.MAX_LEVEL - 1 do
	NEED[L] = math.floor(38 + 8 * L + 0.23 * L * L + 0.5)
	CUM[L + 1] = CUM[L] + NEED[L]
end
-- the XP from `level` to the next (nil at the top)
function Progression.xpFor(level: number): number?
	return NEED[level]
end
-- the XP a Hunter has earned in all by the time they reach `level`
function Progression.totalFor(level: number): number
	return CUM[math.clamp(math.floor(level), 1, Progression.MAX_LEVEL)]
end
-- level, XP into it, XP it needs (0, 0 at the top)
function Progression.levelOf(xp: number): (number, number, number)
	local x = math.max(0, xp or 0)
	local lo, hi = 1, Progression.MAX_LEVEL
	while lo < hi do
		local mid = math.floor((lo + hi + 1) / 2)
		if CUM[mid] <= x then
			lo = mid
		else
			hi = mid - 1
		end
	end
	if lo >= Progression.MAX_LEVEL then
		return Progression.MAX_LEVEL, 0, 0
	end
	return lo, x - CUM[lo], NEED[lo]
end

-- THE CEILING BY RANK: a Hunter's rank (the life being lived) is how far the Association's
-- measure goes for them. Up to their rank's ceiling every XP counts in full; past it only a
-- tenth does (a soft ceiling: the level still climbs, slowly). Only the Leveler (a life whose
-- orb could not read them: Games/BitLeveling's Rank Day) has no ceiling at all.
Progression.CEILING = { [0] = 100, 150, 250, 400, 550, 750, 900 }
Progression.PAST_CEILING = 0.1
function Progression.ceilingOf(rank: number?, leveler: boolean?): number
	if leveler then
		return Progression.MAX_LEVEL
	end
	return Progression.CEILING[math.clamp(math.floor(tonumber(rank) or 0), 0, 6)] or 100
end
-- what a carried Hunter keeps of a Gate's XP (share: Engine/Carry's, by how far over them it is): never as much as the
-- same thing pays at their own rank. (A C-rank Gate pays ten times a D-rank one's kills, so half of it was five times
-- their own.) what: "gate", "boss", or anything else that falls
function Progression.carried(own: number, gate: number, share: number, what: string?): number
	local XP = Progression.XP
	local o, g = math.clamp(own, 1, 6), math.clamp(gate, 1, 6)
	local function pays(r: number): number
		return if what == "gate" then XP.gate[r] elseif what == "boss" then XP.kill[r] else XP.kill[r] * XP.dungeonKill[r]
	end
	return math.min(share, 0.9 * pays(o) / pays(g))
end
-- the XP a gain is worth to a record at `xp`, under its rank's ceiling: in full up to the
-- ceiling's level, a tenth of the rest past it
function Progression.ceilingGain(xp: number, gain: number, rank: number?, leveler: boolean?): number
	local cap = Progression.ceilingOf(rank, leveler)
	if cap >= Progression.MAX_LEVEL or gain <= 0 then
		return gain
	end
	local edge = CUM[cap]
	if xp + gain <= edge then
		return gain
	end
	local full = math.max(0, edge - xp)
	return math.floor(full + (gain - full) * Progression.PAST_CEILING + 0.5)
end

-- what earns it (the server reads these; ranks are 1 E .. 6 S)
Progression.XP = {
	-- (E, D and C pay little and ask little: a new Hunter comes to about level 8 in their three E-rank Gates,
	-- 16 in D, 33 to 35 after an hour, and each of those levels brings something: Hunter/Milestones, measured by
	-- tests/play_pace_check and held by tests/first_hour_check)
	kill = { 3, 4, 42, 90, 160, 300 }, -- a monster put down, by its rank
	assist = 0.4, -- of a kill's, for a Hunter who hurt it badly enough and didn't land the last blow
	assistShare = 0.08, -- "badly enough": this share of its health
	summon = 0.2, -- of a kill's, for something a monster called up (they don't end)
	crystal = { 2, 3, 5, 14, 20, 30 }, -- a mana crystal collected
	cache = 30, -- a weapon cache opened
	help = 30, -- a frozen bystander got moving
	respond = 35, -- an incident answered (it became a card in the life)
	gate = { 50, 60, 120, 340, 480, 700 }, -- a Gate walked into and cleared from the inside (server/HunterLive/Dungeon)
	gateFled = 0.25, -- of that, for pulling out alive
	gateLost = 0.35, -- of that, for a raid that went down fighting
	practice = 0.5, -- x, for the Association's practice Gate (safe: nobody dies in practice)
	-- (a walked Gate holds three to nine times the monsters a raid once did: its plain monsters
	-- are worth a share of a kill, less the higher the rank, and a later wave less again;
	-- bosses, mid-bosses, elites and the clear itself pay in full)
	dungeonKill = { 0.6, 0.5, 0.42, 0.34, 0.28, 0.22 },
	laterWave = 0.7,
	boss = 3, -- x a kill's, for a Gate's boss
	elite = 2, -- x a kill's, for an elite (a monster with an affix: armored, vampiric, volatile...)
	watch = { 20, 30, 50, 115, 160, 220 }, -- stood by a Gate until the raid closed it
	held = { 60, 90, 150, 300, 420, 600 }, -- fought in a Dungeon Break that was put down
	red = 1.5, -- x for a Red Gate seen through
	cast = { Q = 2, E = 2, R = 4, T = 4, G = 9 }, -- a move used in a fight (twice that if it landed)
	-- what has no rank of its own (a move used, a cache, a bystander, an answered call) is worth this share of
	-- itself, by the Hunter's rank
	share = { 0.15, 0.25, 0.4, 1, 1, 1 },
	watchRadius = 110, -- how near "stood by" is (studs)
	fightRadius = 90, -- a monster this near makes it "a fight"
}
-- a year of a licensed Hunter's life, whatever they did with it: somebody who lives mostly on the life
-- screens gets their moves too, a little at a time. Only up to a level: the rest is for the Gates.
Progression.XP.year = { 30, 50, 90, 200, 280, 400 }
Progression.XP.yearTo = 30
-- a bounty's XP (HunterLive/Progress BOUNTY_PAY: 400, 700 or 1,100), times this by rank
Progression.XP.bounty = { 0.08, 0.15, 0.4, 1, 1, 1 }
-- mana shards: what a crystal leaves in the Hunter's own record (the price of redrawing a chart)
Progression.SHARDS = { crystal = { 1, 2, 3, 4, 5, 6 }, cache = 5 }

-- ══ 2. THE CONSTELLATION ═══════════════════════════════════════════════════
Progression.COST = { small = 1, notable = 2, keystone = 3 }
Progression.CLASSES = Abilities.CLASSES
-- where each class's constellation stands in the sky (degrees; 90 is up), and how far out
local ANGLE = { fighter = 90, mage = 30, assassin = -30, tanker = -90, ranger = -150, healer = 150 }
local ROOT_AT = 22

local KIND_WORD = {
	projectile = "bolts and arrows", beam = "lances, waves and lines", aoe = "bursts and blasts", strike = "strikes",
	chain = "chains", zone = "fields, rains and storms", dash = "dashes and leaps", construct = "constructs",
	taunt = "taunts", heal = "healing light", blink = "blinks", shield = "guards", buff = "auras",
}
local SLOT_WORD = { Q = "Quick (Q)", E = "Move (E)", R = "Power (R)", T = "Guard (T)", G = "Ultimate (G)" }

local function num(x: number): string
	local v = math.floor(math.abs(x) * 1000 + 0.5) / 10
	if v == math.floor(v) then
		return tostring(math.floor(v))
	end
	return tostring(v)
end
-- what an effect does, in words (so a star's description can never disagree with its numbers)
local EFFECT_ORDER = { "dmg", "attack", "dmgOwn", "dmgTech", "dmgKind", "dmgElement", "dmgSlot", "dmgLow", "dmgFull", "crit", "mana", "regen", "cost", "costSlot", "cd", "cdSlot", "cdKind", "tough", "toughLow", "guard", "guardTime", "heal", "buff", "curse", "burn", "speed", "health", "crystal", "xp", "mastery" }
local function line(key: string, v: number, sub: string?): string
	local up = v >= 0
	local n = num(v)
	if key == "dmg" then
		return (if up then "+" else "-") .. n .. "% damage with every move and attack"
	elseif key == "attack" then
		return (if up then "+" else "-") .. n .. "% damage with weapon attacks"
	elseif key == "dmgOwn" then
		return (if up then "+" else "-") .. n .. "% damage with your class's own moves"
	elseif key == "dmgTech" then
		return (if up then "+" else "-") .. n .. "% damage with techniques"
	elseif key == "dmgKind" then
		return (if up then "+" else "-") .. n .. "% damage with " .. (KIND_WORD[sub :: string] or tostring(sub))
	elseif key == "dmgElement" then
		local e = Abilities.ELEMENTS[sub :: string]
		return (if up then "+" else "-") .. n .. "% damage with " .. (if e then e.name else tostring(sub)) .. " moves"
	elseif key == "dmgSlot" then
		return (if up then "+" else "-") .. n .. "% damage with " .. (SLOT_WORD[sub :: string] or tostring(sub)) .. " moves"
	elseif key == "dmgLow" then
		return "+" .. n .. "% damage while below 35% health"
	elseif key == "dmgFull" then
		return "+" .. n .. "% damage while above 80% mana"
	elseif key == "crit" then
		return (if up then "+" else "-") .. n .. "% chance of a telling blow"
	elseif key == "mana" then
		return (if up then "+" else "-") .. n .. "% mana"
	elseif key == "regen" then
		return (if up then "+" else "-") .. n .. "% mana regeneration"
	elseif key == "cost" then
		return "Moves cost " .. n .. "% " .. (if up then "less" else "more") .. " mana"
	elseif key == "costSlot" then
		return (SLOT_WORD[sub :: string] or tostring(sub)) .. " moves cost " .. n .. "% " .. (if up then "less" else "more") .. " mana"
	elseif key == "cd" then
		return "Moves come back " .. n .. "% " .. (if up then "sooner" else "later")
	elseif key == "cdSlot" then
		return (SLOT_WORD[sub :: string] or tostring(sub)) .. " moves come back " .. n .. "% " .. (if up then "sooner" else "later")
	elseif key == "cdKind" then
		local w = KIND_WORD[sub :: string] or tostring(sub)
		return string.upper(string.sub(w, 1, 1)) .. string.sub(w, 2) .. " come back " .. n .. "% " .. (if up then "sooner" else "later")
	elseif key == "tough" then
		return n .. "% " .. (if up then "less" else "more") .. " damage taken"
	elseif key == "toughLow" then
		return n .. "% less damage taken while below 35% health"
	elseif key == "guard" then
		return "Guards you raise turn aside " .. n .. "% " .. (if up then "more" else "less")
	elseif key == "guardTime" then
		return "Guards you raise last " .. n .. "% " .. (if up then "longer" else "shorter")
	elseif key == "heal" then
		return (if up then "+" else "-") .. n .. "% healing done"
	elseif key == "buff" then
		return "Damage auras you give are " .. n .. "% stronger"
	elseif key == "curse" then
		return "Marks and curses are " .. n .. "% stronger"
	elseif key == "burn" then
		return "+" .. n .. "% burn damage"
	elseif key == "speed" then
		return (if up then "+" else "-") .. n .. "% movement speed"
	elseif key == "health" then
		return (if up then "+" else "-") .. n .. "% maximum health"
	elseif key == "crystal" then
		return "+" .. n .. "% won from mana crystals"
	elseif key == "xp" then
		return "+" .. n .. "% experience"
	elseif key == "mastery" then
		return "+" .. n .. "% mastery from using moves"
	end
	return key .. " " .. tostring(v)
end
function Progression.effectLines(effect: any?, mods: any?): { string }
	local out = {}
	for _, key in EFFECT_ORDER do
		local v = effect and effect[key]
		if type(v) == "number" then
			table.insert(out, line(key, v))
		elseif type(v) == "table" then
			local subs = {}
			for sub in v do
				table.insert(subs, sub)
			end
			table.sort(subs)
			-- several kinds at the same number read as one line
			local same = #subs > 2
			for _, sub in subs do
				if v[sub] ~= v[subs[1]] then
					same = false
				end
			end
			if same and key == "dmgElement" then
				table.insert(out, (if v[subs[1]] >= 0 then "+" else "-") .. num(v[subs[1]]) .. "% damage with " .. tostring(#subs) .. " elements' moves")
			else
				for _, sub in subs do
					table.insert(out, line(key, v[sub], sub))
				end
			end
		end
	end
	for _, m in mods or {} do
		if m.text then
			table.insert(out, m.text)
		end
	end
	return out
end

-- small stars: by tree, a code -> { name, effect }. A name repeats in a constellation (II, III...).
local function K1(kind: string, v: number): any
	return { dmgKind = { [kind] = v } }
end
local SMALL = {
	general = {
		dmg = { "Honed Mana", { dmg = 0.015 } }, atk = { "Weapon Drill", { attack = 0.04 } },
		mana = { "Deeper Well", { mana = 0.04 } }, regen = { "Steady Breath", { regen = 0.05 } },
		cost = { "Clean Casting", { cost = 0.02 } }, cd = { "Quick Hands", { cd = 0.015 } },
		tough = { "Thick Hide", { tough = 0.015 } }, guard = { "Firm Guard", { guard = 0.04 } },
		heal = { "Warm Hands", { heal = 0.04 } }, speed = { "Light Feet", { speed = 0.015 } },
		health = { "Sound Body", { health = 0.03 } }, crystal = { "Collector's Eye", { crystal = 0.05 } },
		xp = { "Field Notes", { xp = 0.02 } }, mastery = { "Muscle Memory", { mastery = 0.03 } },
	},
	fighter = {
		own = { "Fighter's Edge", { dmgOwn = 0.025 } }, strike = { "Keen Edge", K1("strike", 0.03) }, aoe = { "Wide Swing", K1("aoe", 0.03) },
		dash = { "Momentum", K1("dash", 0.04) }, atk = { "Weapon Drill", { attack = 0.04 } }, tough = { "Scar Tissue", { tough = 0.015 } },
		health = { "Broad Shoulders", { health = 0.03 } }, cdQ = { "Quick Wrists", { cdSlot = { Q = 0.03 } } },
	},
	mage = {
		-- (attack: a Fighter, a Tanker and a Ranger have a star for their blows; without this a Mage and a Healer had nothing
		-- for theirs until the shared stars at B, and fell behind at C)
		own = { "Mage's Focus", { dmgOwn = 0.025, attack = 0.05 } }, proj = { "True Bolt", K1("projectile", 0.03) }, beam = { "Straight Line", K1("beam", 0.03) },
		zone = { "Standing Spell", K1("zone", 0.03) }, aoe = { "Wide Burst", K1("aoe", 0.03) }, mana = { "Deeper Well", { mana = 0.04 } },
		regen = { "Open Channel", { regen = 0.05 } }, cost = { "Clean Casting", { cost = 0.02 } },
	},
	assassin = {
		own = { "Assassin's Edge", { dmgOwn = 0.025 } }, strike = { "Keen Edge", K1("strike", 0.03) }, dash = { "Closing Step", K1("dash", 0.04) },
		chain = { "Next One", K1("chain", 0.04) }, speed = { "Light Feet", { speed = 0.015 } }, cdE = { "Restless", { cdSlot = { E = 0.03 } } },
		venom = { "Coated Blade", { dmgElement = { venom = 0.04 } } }, void = { "Unlit", { dmgElement = { void = 0.04 } } },
	},
	tanker = {
		own = { "Tanker's Weight", { dmgOwn = 0.025 } }, tough = { "Thick Hide", { tough = 0.015 } }, health = { "Broad Shoulders", { health = 0.03 } },
		guard = { "Firm Guard", { guard = 0.04 } }, guardTime = { "Set Feet", { guardTime = 0.06 } }, aoe = { "Heavy Landing", K1("aoe", 0.03) },
		atk = { "Shield Arm", { attack = 0.04 } },
	},
	ranger = {
		own = { "Ranger's Eye", { dmgOwn = 0.025 } }, proj = { "True Flight", K1("projectile", 0.03) }, beam = { "Clean Line", K1("beam", 0.03) },
		zone = { "Killing Field", K1("zone", 0.03) }, speed = { "Light Feet", { speed = 0.015 } }, cdQ = { "Quick Draw", { cdSlot = { Q = 0.03 } } },
		atk = { "Bow Arm", { attack = 0.04 } },
	},
	healer = {
		own = { "Healer's Light", { dmgOwn = 0.025, attack = 0.05 } }, heal = { "Warm Hands", { heal = 0.04 } }, regen = { "Open Channel", { regen = 0.05 } },
		mana = { "Deeper Well", { mana = 0.04 } }, guard = { "Firm Guard", { guard = 0.04 } },
		holy = { "Bright Flame", { dmgElement = { holy = 0.04, life = 0.04 } } }, cost = { "Clean Casting", { cost = 0.02 } },
	},
}

--[[ notable stars (n) and keystones (k), by tree: key -> { name, effect?, mods? }.
	A mod changes how matching moves work (Progression.effective applies it):
	  match    { kind, shape, element, slot (a value or a list), own = true, has = field, lacks = field }
	  mul      { field = factor }       fields the move has
	  add      { field = n }            fields the move has
	  default  { field = value }        fields the move doesn't have (a strike that didn't stun, now does)
	  burst    f                        a move that did no damage where it lands now does (f of its slot and tier)
	  construct { speed = f, reach = f }
	  text     what it does, in words ]]
local BIG = {
	general = {
		-- the six spokes, one toward each class
		aftershock = { "Aftershock", nil, { { match = { has = "stun" }, mul = { stun = 1.25 }, text = "Stuns last 25% longer" } } },
		open_channels = { "Open Channels", { mana = 0.08, regen = 0.06 } },
		rhythm = { "Rhythm of the Raid", { cd = 0.03, cdSlot = { Q = 0.05 } } },
		second_skin = { "Second Skin", { tough = 0.03, health = 0.04 } },
		long_reach = { "Long Reach", nil, { { match = { kind = { "projectile", "beam" } }, mul = { range = 1.15 }, text = "Bolts, arrows and lines reach 15% further" } } },
		steady_hands = { "Steady Hands", { heal = 0.06, guard = 0.05 } },
		-- the rim
		wide_ground = { "Wide Ground", nil, { { match = { kind = { "aoe", "zone" } }, mul = { radius = 1.1 }, text = "Bursts and fields are 10% wider" } } },
		cold_snap = { "Cold Snap", nil, { { match = { has = "slow" }, mul = { slow = 0.85 }, add = { slowFor = 1 }, text = "Slows bite 15% harder and last a second longer" } } },
		kindling = { "Kindling", { burn = 0.25 }, { { match = { element = "fire", lacks = "burn", kind = { "projectile", "beam", "aoe", "strike", "chain", "dash" } }, default = { burn = 0.1 }, text = "Fire moves that didn't burn now leave a small burn" } } },
		read_the_room = { "Read the Room", { curse = 0.2 }, { { match = { shape = "curse" }, add = { duration = 2 }, text = "Marks and curses last 2 seconds longer" } } },
		economy = { "Economy", { cost = 0.04, costSlot = { T = 0.08 } } },
		prospector = { "Prospector", { crystal = 0.15, xp = 0.03 } },
		-- the far ends
		glass_edge = { "Glass Edge", { dmg = 0.16, tough = -0.10 } },
		deep_well = { "The Deep Well", { mana = 0.35, cd = -0.06 } },
		unbroken = { "Unbroken", { tough = 0.14, dmg = -0.06 } },
		quicksilver = { "Quicksilver", { cd = 0.12, cost = -0.12 } },
	},
	fighter = {
		iron_lungs = { "Iron Lungs", { health = 0.06, tough = 0.03 } },
		follow_through = { "Follow-Through", nil, { { match = { shape = { "slash", "cone", "wave" } }, mul = { range = 1.2 }, text = "Cuts, sweeps and waves reach 20% further" } } },
		heavy_hands = { "Heavy Hands", nil, { { match = { kind = "strike" }, add = { stun = 0.2 }, default = { stun = 0.3 }, text = "Strikes stun for a moment (longer, if they already did)" } } },
		whetstone = { "Whetstone", { dmgKind = { strike = 0.06, aoe = 0.04 }, crit = 0.02 } },
		blood_up = { "Blood Up", { dmgLow = 0.12 } },
		shockfront = { "Shockfront", nil, { { match = { shape = { "shockwave", "nova" } }, mul = { radius = 1.15, knock = 1.3 }, text = "Shockwaves and novas are 15% wider and throw things further" } } },
		carry_the_charge = { "Carry the Charge", nil, { { match = { kind = "dash" }, mul = { range = 1.2 }, default = { radius = 7 }, text = "Dashes and leaps go 20% further and burst where they end" } } },
		war_drummer = { "War Drummer", { buff = 0.2 }, { { match = { kind = "buff" }, mul = { duration = 1.2 }, text = "Auras last 20% longer" } } },
		last_stand = { "Last Stand", { toughLow = 0.25, dmgLow = 0.15, health = -0.08 } },
		earthshaker = { "Earthshaker", { dmgSlot = { R = 0.18 }, cdSlot = { R = -0.15 } }, { { match = { slot = "R", kind = { "aoe", "zone" } }, mul = { radius = 1.15 }, text = "Power (R) bursts and fields are 15% wider" } } },
		edge_alone = { "The Edge Alone", { dmgSlot = { Q = 0.22 }, guard = -0.15 } },
	},
	mage = {
		deep_reserves = { "Deep Reserves", { mana = 0.10, costSlot = { G = 0.10 } } },
		standing_wave = { "Standing Wave", nil, { { match = { kind = "zone" }, mul = { duration = 1.25 }, text = "Fields, rains and storms last 25% longer" } } },
		split_bolt = { "Split Bolt", nil, { { match = { shape = "projectile" }, mul = { splash = 1.25 }, default = { splash = 6 }, text = "Single bolts burst where they land (wider, if they already did)" } } },
		forked_path = { "Forked Path", nil, { { match = { kind = "chain" }, add = { chains = 2 }, text = "Chains jump two more times" } } },
		second_volley = { "Second Volley", nil, { { match = { shape = "volley" }, add = { count = 1 }, text = "Volleys loose one more bolt" } } },
		overchannel = { "Overchannel", { dmgFull = 0.10 } },
		schooled = { "Schooled", { dmgElement = { fire = 0.05, frost = 0.05, lightning = 0.05, wind = 0.05, earth = 0.05, water = 0.05, void = 0.05, mana = 0.05, sound = 0.05 } } },
		fold_space = { "Fold Space", nil, { { match = { kind = "blink" }, mul = { range = 1.25 }, default = { radius = 8 }, burst = 0.5, text = "Blinks go 25% further and burst where you land" } } },
		archmage = { "Archmage's Patience", { dmgSlot = { R = 0.18, G = 0.18, Q = -0.10 } } },
		glass_cannon = { "Glass Cannon", { dmg = 0.18, health = -0.15 } },
		mana_tide = { "Mana Tide", { regen = 0.60, mana = -0.20 } },
	},
	assassin = {
		twist_the_knife = { "Twist the Knife", { dmgKind = { strike = 0.06 }, crit = 0.03 }, { { match = { kind = "strike", lacks = "slow" }, default = { slow = 0.6, slowFor = 2 }, text = "Strikes that didn't slow now leave their target limping" } } },
		gone_again = { "Gone Again", { cdKind = { dash = 0.12, blink = 0.12 } } },
		lingering_venom = { "Lingering Venom", nil, { { match = { element = "venom", has = "burn" }, mul = { burn = 1.3 }, text = "Venom works 30% harder" }, { match = { element = "venom", lacks = "burn", kind = { "projectile", "beam", "aoe", "strike", "chain", "dash" } }, default = { burn = 0.15 }, text = "Venom moves that didn't linger now do" } } },
		afterimages = { "Afterimages", nil, { { match = { kind = "chain" }, add = { chains = 2 }, mul = { jump = 1.2 }, text = "Chains jump two more times, and further" } } },
		quiet_feet = { "Quiet Feet", { speed = 0.05, cdSlot = { E = 0.08 } } },
		open_wound = { "Open Wound", { curse = 0.25 } },
		ambusher = { "Ambusher", { dmgKind = { dash = 0.08 }, dmgFull = 0.06 } },
		cold_blood = { "Cold Blood", { dmgLow = 0.10, tough = 0.02 } },
		one_perfect_cut = { "One Perfect Cut", { dmgKind = { strike = 0.28, aoe = -0.15, zone = -0.15 }, crit = 0.05 } },
		never_there = { "Never There", { speed = 0.10, cdKind = { dash = 0.2, blink = 0.2 }, health = -0.12 } },
		nights_edge = { "Night's Edge", { dmgElement = { void = 0.22, venom = 0.22 }, dmg = -0.05 } },
	},
	tanker = {
		bedrock = { "Bedrock", { tough = 0.05, health = 0.05 } },
		wardens = { "Warden's Craft", { guard = 0.10 } },
		long_watch = { "Long Watch", { guardTime = 0.25 } },
		hold_fast = { "Hold Fast", nil, { { match = { kind = "taunt" }, mul = { radius = 1.2 }, add = { duration = 2 }, text = "Taunts reach 20% further and hold 2 seconds longer" } } },
		shield_mender = { "Shield Mender", nil, { { match = { kind = "shield", lacks = "heal" }, default = { heal = 0.05 }, text = "Guards you raise also mend a little" } } },
		ramming_speed = { "Ramming Speed", nil, { { match = { kind = "dash" }, mul = { knock = 1.4 }, default = { stun = 0.3 }, text = "Charges throw things further, and stun what didn't get stunned" } } },
		stonefoot = { "Stonefoot", nil, { { match = { shape = { "shockwave", "nova" } }, add = { stun = 0.4 }, default = { stun = 0.4 }, text = "Shockwaves and novas stun 0.4 seconds longer" } } },
		spite = { "Spite", { dmgLow = 0.10, toughLow = 0.10 } },
		immovable = { "Immovable", { tough = 0.18, speed = -0.08 } },
		aegis_bearer = { "Aegis Bearer", { guard = 0.25, guardTime = 0.25, dmg = -0.10 } },
		juggernaut = { "Juggernaut", { dmgKind = { dash = 0.20, aoe = 0.20 }, cost = -0.15 } },
	},
	ranger = {
		fletcher = { "Fletcher", { dmgKind = { projectile = 0.07 }, crit = 0.02 } },
		far_sight = { "Far Sight", { dmgKind = { beam = 0.04 } }, { { match = { kind = { "projectile", "beam" } }, mul = { range = 1.2 }, text = "Arrows and lines reach 20% further" } } },
		killing_ground = { "Killing Ground", nil, { { match = { kind = "zone" }, mul = { radius = 1.15, duration = 1.2 }, text = "Rains and fields are 15% wider and last 20% longer" } } },
		trapper = { "Trapper", nil, { { match = { kind = "zone", has = "slow" }, mul = { slow = 0.8 }, add = { slowFor = 0.5 }, text = "Traps and fields hold 20% harder, for longer" } } },
		split_shot = { "Split Shot", nil, { { match = { shape = "volley" }, add = { count = 1 }, text = "Volleys loose one more arrow" } } },
		bodkin = { "Bodkin", nil, { { match = { kind = "beam" }, mul = { width = 1.25, range = 1.1 }, text = "Piercing shots are 25% wider and go 10% further" } } },
		falconer = { "Falconer", nil, { { match = { kind = "construct" }, mul = { duration = 1.3 }, construct = { speed = 1.25 }, text = "Constructs last 30% longer and move a quarter faster" } } },
		skirmisher = { "Skirmisher", { speed = 0.05, cdSlot = { Q = 0.08 } } },
		deadeye = { "Deadeye", { dmgKind = { projectile = 0.22, beam = 0.22, aoe = -0.12 }, crit = 0.05 } },
		rain_caller = { "Rain Caller", { dmgKind = { zone = 0.25 }, dmgSlot = { Q = -0.10 } } },
		wind_at_back = { "Wind at Your Back", { speed = 0.12, tough = -0.08 } },
	},
	healer = {
		gentle_hands = { "Gentle Hands", { heal = 0.10 } },
		wellspring = { "Wellspring", { regen = 0.12, mana = 0.06 } },
		long_light = { "Long Light", nil, { { match = { kind = "heal", has = "duration", lacks = "guard" }, mul = { duration = 1.25 }, text = "Healing that keeps working lasts 25% longer" } } },
		wide_circle = { "Wide Circle", nil, { { match = { kind = { "heal", "shield" }, has = "radius" }, mul = { radius = 1.2 }, text = "Heals and guards reach 20% further" } } },
		sanctuary_keeper = { "Sanctuary Keeper", { guard = 0.05 }, { { match = { kind = "zone", has = "heal" }, mul = { duration = 1.25 }, text = "Ground that heals lasts 25% longer" } } },
		wardens_bond = { "Warden's Bond", nil, { { match = { kind = "construct" }, mul = { duration = 1.3, heal = 1.2 }, text = "Constructs last 30% longer, and one that heals, heals 20% more" } } },
		burning_light = { "Burning Light", { dmgElement = { holy = 0.08, life = 0.08 } } },
		overflow = { "Overflow", nil, { { match = { kind = "heal", lacks = "duration" }, default = { guard = 0.85, duration = 3 }, text = "A heal that lands at once also guards for 3 seconds" } } },
		saints_burden = { "Saint's Burden", { heal = 0.30, dmg = -0.15 } },
		open_hands = { "Open Hands", { cost = 0.15, mana = -0.15 } },
		wrath_of_light = { "Wrath of Light", { dmgElement = { holy = 0.25, life = 0.25 }, heal = -0.15 } },
	},
}

--[[ THE SHAPES. A constellation is a list of parts; a part places stars and links each to the
	next. Coordinates are local: x across, y outward from the sky's centre (a class's first star
	is at 0, 0). A star is "s:<small code>", "n:<notable key>" or "k:<keystone key>", with an
	optional "@name" to join things to later.
	  { at = { { x, y }, ... }, stars = { ... }, from = "name"?, to = "name"?, closed = bool? } ]]
local function pts(...: number): { { number } }
	local a = { ... }
	local out = {}
	for i = 1, #a, 2 do
		table.insert(out, { a[i], a[i + 1] })
	end
	return out
end
local function lineTo(x0: number, y0: number, x1: number, y1: number, n: number): { { number } }
	local out = {}
	for i = 1, n do
		local t = if n == 1 then 0 else (i - 1) / (n - 1)
		table.insert(out, { x0 + (x1 - x0) * t, y0 + (y1 - y0) * t })
	end
	return out
end
local function polar(r: number, deg: number): { number }
	local a = math.rad(deg)
	return { math.cos(a) * r, math.sin(a) * r }
end
local function _mirror(points: { { number } }): { { number } }
	local out = {}
	for i, p in points do
		out[i] = { -p[1], p[2] }
	end
	return out
end

local SHAPES: { [string]: any } = {}
SHAPES.fighter = {
	name = "The Greatsword", title = "Fighter",
	blurb = "A blade pointing out of the sky: the grip, the guard, two edges and a fuller, and a point.",
	parts = {
		{ at = lineTo(0, 0, 0, 2.6, 3), stars = { "s:own@root", "s:health", "n:iron_lungs@grip" } },
		{ at = pts(0, 3.9), stars = { "s:atk@hub" }, from = "grip" },
		{ at = pts(-1.4, 3.9, -2.8, 3.9, -4.2, 3.9), stars = { "s:tough", "n:follow_through@gl", "k:last_stand" }, from = "hub" },
		{ at = pts(1.4, 3.9, 2.8, 3.9, 4.2, 3.9), stars = { "s:tough", "n:heavy_hands@gr", "k:earthshaker" }, from = "hub" },
		{ at = lineTo(-1.7, 5.2, -1.2, 12.3, 7), stars = { "s:strike", "s:own", "s:aoe@l3", "s:strike", "s:own", "s:dash@l6", "n:whetstone@ltop" }, from = "hub" },
		{ at = lineTo(1.7, 5.2, 1.2, 12.3, 7), stars = { "s:dash", "s:own", "s:aoe@r3", "s:strike", "s:own", "s:strike@r6", "n:blood_up@rtop" }, from = "hub" },
		{ at = lineTo(0, 6.4, 0, 12.8, 6), stars = { "s:cdQ", "n:shockfront@f2", "s:atk", "n:carry_the_charge@f4", "s:aoe", "s:own@f6" }, from = "hub" },
		{ at = pts(0, 14.3), stars = { "k:edge_alone@tip" }, from = "f6" },
		{ at = pts(-2.8, 2.6), stars = { "s:health" }, from = "gl" },
		{ at = pts(2.8, 2.6), stars = { "s:health" }, from = "gr" },
		{ at = pts(-1.5, 1.9), stars = { "n:war_drummer" }, from = "grip" },
		{ at = pts(-1.3, 0.3), stars = { "s:atk" }, from = "root" },
		{ at = pts(1.3, 0.3), stars = { "s:cdQ" }, from = "root" },
	},
	links = { { "ltop", "f6" }, { "rtop", "f6" }, { "f2", "l3" }, { "f2", "r3" }, { "f4", "l6" }, { "f4", "r6" } },
}
SHAPES.mage = {
	name = "The Staff", title = "Mage",
	blurb = "A staff with a lit orb at its head and five rays beyond it.",
	parts = {
		{ at = lineTo(0, 0, 0, 7.0, 7), stars = { "s:own@root", "s:mana@s2", "s:cost", "n:deep_reserves", "s:regen@s5", "s:own", "s:mana@neck" } },
		{ at = pts(-1.5, 2.2, -2.9, 3.0), stars = { "s:zone", "n:standing_wave" }, from = "s2" },
		{ at = pts(1.5, 2.2, 2.9, 3.0), stars = { "s:proj", "n:split_bolt" }, from = "s2" },
		{ at = pts(-1.5, 6.0, -2.9, 6.7), stars = { "s:beam", "n:forked_path" }, from = "s5" },
		{ at = pts(1.5, 6.0, 2.9, 6.7), stars = { "s:aoe", "n:second_volley" }, from = "s5" },
		-- the orb: a ring of eight around (0, 10.4)
		{ at = pts(0, 8.1, 1.63, 8.77, 2.3, 10.4, 1.63, 12.03, 0, 12.7, -1.63, 12.03, -2.3, 10.4, -1.63, 8.77), stars = { "s:own@ob", "s:proj", "s:regen@or", "s:zone@oru", "s:own@ot", "s:beam@olu", "s:cost@ol", "s:mana" }, closed = true },
		{ at = pts(0, 10.4), stars = { "n:overchannel@core" }, from = "ol" },
		{ at = pts(0, 13.8, 0, 14.9), stars = { "s:own", "k:archmage" }, from = "ot" },
		{ at = pts(2.6, 13.0, 3.6, 14.0), stars = { "s:aoe", "k:glass_cannon" }, from = "oru" },
		{ at = pts(-2.6, 13.0, -3.6, 14.0), stars = { "s:zone", "k:mana_tide" }, from = "olu" },
		{ at = pts(-3.6, 10.4, -4.9, 10.4), stars = { "s:regen", "n:schooled" }, from = "ol" },
		{ at = pts(3.6, 10.4, 4.9, 10.4), stars = { "s:proj", "n:fold_space" }, from = "or" },
		{ at = pts(-1.3, 0.5), stars = { "s:cost" }, from = "root" },
		{ at = pts(1.3, 0.5), stars = { "s:regen" }, from = "root" },
	},
	links = { { "neck", "ob" }, { "core", "or" } },
}
SHAPES.assassin = {
	name = "The Twin Fangs", title = "Assassin",
	blurb = "Two curved blades from one hilt, their points nearly touching, and a drop between them.",
	parts = {
		{ at = pts(0, 0), stars = { "s:own@root" } },
		{ at = pts(-1.3, 1.1, -2.4, 2.4, -3.2, 3.9, -3.7, 5.5, -3.8, 7.1, -3.5, 8.7, -2.9, 10.2, -2.0, 11.6, -1.15, 12.9, -1.0, 14.3), stars = { "s:speed", "s:strike", "s:own@l3", "n:twist_the_knife", "s:dash@l5", "s:own@l6", "s:strike", "n:gone_again", "s:cdE", "k:one_perfect_cut" }, from = "root" },
		{ at = pts(1.3, 1.1, 2.4, 2.4, 3.2, 3.9, 3.7, 5.5, 3.8, 7.1, 3.5, 8.7, 2.9, 10.2, 2.0, 11.6, 1.15, 12.9, 1.0, 14.3), stars = { "s:speed", "s:dash", "s:own@r3", "n:lingering_venom", "s:venom@r5", "s:own@r6", "s:chain", "n:afterimages", "s:void", "k:never_there" }, from = "root" },
		{ at = pts(-1.6, 4.1, 0, 4.3, 1.6, 4.1), stars = { "s:speed", "n:quiet_feet@m1", "s:cdE" }, from = "l3", to = "r3" },
		{ at = pts(-1.75, 8.9, 0, 9.1, 1.75, 8.9), stars = { "s:strike", "n:open_wound@m2", "s:venom" }, from = "l6", to = "r6" },
		{ at = pts(0, 10.3, 0, 11.4, 0, 12.6), stars = { "s:void", "s:own", "k:nights_edge" }, from = "m2" },
		{ at = pts(0, 1.5, 0, 2.9), stars = { "s:strike", "s:dash" }, from = "root", to = "m1" },
		{ at = pts(-4.7, 6.3, -5.3, 7.6), stars = { "s:chain", "n:ambusher" }, from = "l5" },
		{ at = pts(4.7, 6.3, 5.3, 7.6), stars = { "s:cdE", "n:cold_blood" }, from = "r5" },
	},
}
SHAPES.tanker = {
	name = "The Kite Shield", title = "Tanker",
	blurb = "A shield, point down toward the Gate: two sides, a spine, a bar across, and a crest above.",
	parts = {
		{ at = pts(0, 0), stars = { "s:own@root" } },
		{ at = pts(-1.2, 1.6, -2.3, 3.3, -3.2, 5.1, -3.8, 7.0, -4.1, 9.0, -4.3, 11.2), stars = { "s:tough", "s:health", "s:guard@sl3", "n:bedrock@sl4", "s:guardTime@sl5", "k:immovable@cl" }, from = "root" },
		{ at = pts(1.2, 1.6, 2.3, 3.3, 3.2, 5.1, 3.8, 7.0, 4.1, 9.0, 4.3, 11.2), stars = { "s:tough", "s:health", "s:guard@sr3", "n:wardens@sr4", "s:guardTime@sr5", "k:aegis_bearer@cr" }, from = "root" },
		{ at = pts(-2.2, 11.9, 0, 12.3, 2.2, 11.9), stars = { "s:health", "n:long_watch@top", "s:health" }, from = "cl", to = "cr" },
		{ at = pts(0, 1.7, 0, 3.5, 0, 5.3, 0, 7.1, 0, 8.9, 0, 10.6), stars = { "s:own", "s:tough@sp2", "n:hold_fast", "s:own@boss", "n:shield_mender@sp5", "s:guard" }, from = "root", to = "top" },
		{ at = pts(-1.3, 7.1, -2.6, 7.1), stars = { "s:aoe", "s:atk" }, from = "boss", to = "sl4" },
		{ at = pts(1.3, 7.1, 2.6, 7.1), stars = { "s:aoe", "s:atk" }, from = "boss", to = "sr4" },
		{ at = pts(0, 13.5, 0, 14.7), stars = { "n:spite", "k:juggernaut" }, from = "top" },
		{ at = pts(-1.5, 4.3), stars = { "n:ramming_speed" }, from = "sp2", to = "sl3" },
		{ at = pts(1.5, 4.3), stars = { "n:stonefoot" }, from = "sp2", to = "sr3" },
		{ at = pts(-1.4, 9.4, -2.8, 9.3), stars = { "s:guardTime", "s:tough" }, from = "sp5", to = "sl5" },
		{ at = pts(1.4, 9.4, 2.8, 9.3), stars = { "s:own", "s:health" }, from = "sp5", to = "sr5" },
		{ at = pts(-1.4, 13.2), stars = { "s:guard" }, from = "top" },
		{ at = pts(1.4, 13.2), stars = { "s:own" }, from = "top" },
	},
}
SHAPES.ranger = {
	name = "The Drawn Bow", title = "Ranger",
	blurb = "A bow at full draw: the arrow down the middle, the limbs bent back, the string to the nock.",
	parts = {
		{ at = lineTo(0, 0, 0, 11.7, 10), stars = { "s:own@root", "s:speed", "s:proj", "s:own@grip", "s:cdQ", "n:fletcher@s6", "s:proj@s7", "s:own", "s:beam@s9", "n:far_sight@neck" } },
		{ at = pts(-1.15, 12.7), stars = { "s:proj@bl" }, from = "neck" },
		{ at = pts(1.15, 12.7), stars = { "s:beam@br" }, from = "neck" },
		{ at = pts(0, 12.95, 0, 14.3), stars = { "s:own@pre", "k:deadeye@tip" }, from = "neck" },
		{ at = pts(-1.5, 4.3, -2.9, 4.4, -4.1, 4.0, -5.0, 3.1, -5.5, 1.9), stars = { "s:atk", "s:zone", "n:killing_ground", "s:speed", "k:rain_caller@tl" }, from = "grip" },
		{ at = pts(1.5, 4.3, 2.9, 4.4, 4.1, 4.0, 5.0, 3.1, 5.5, 1.9), stars = { "s:atk", "s:zone", "n:trapper", "s:speed", "k:wind_at_back@tr" }, from = "grip" },
		{ at = pts(-3.7, 1.1, -1.9, 0.5), stars = { "s:cdQ", "s:own" }, from = "tl", to = "root" },
		{ at = pts(3.7, 1.1, 1.9, 0.5), stars = { "s:cdQ", "s:proj" }, from = "tr", to = "root" },
		{ at = pts(-1.5, 8.4), stars = { "n:split_shot" }, from = "s7" },
		{ at = pts(1.5, 8.4), stars = { "n:bodkin" }, from = "s7" },
		{ at = pts(-2.4, 13.4), stars = { "n:falconer" }, from = "bl" },
		{ at = pts(2.4, 13.4), stars = { "n:skirmisher" }, from = "br" },
		{ at = pts(-1.4, 10.4), stars = { "s:proj" }, from = "s9" },
		{ at = pts(1.4, 10.4), stars = { "s:beam" }, from = "s9" },
		{ at = pts(-1.4, 6.5), stars = { "s:zone" }, from = "s6" },
		{ at = pts(1.4, 6.5), stars = { "s:cdQ" }, from = "s6" },
	},
	links = { { "bl", "pre" }, { "br", "pre" } },
}
SHAPES.healer = {
	name = "The Lantern", title = "Healer",
	blurb = "A lantern held up: its frame, the flame inside it, a light to either side and the hand above.",
	parts = {
		{ at = pts(0, 0, 0, 1.4, 0, 2.8), stars = { "s:own@root", "s:heal", "n:gentle_hands@base" } },
		{ at = pts(-1.1, 3.5, -2.2, 4.3, -3.2, 5.2, -3.2, 7.2, -3.2, 9.2, -2.2, 10.1, -1.1, 10.9, 0, 11.7), stars = { "s:regen", "s:heal", "n:wellspring", "s:mana@ml", "n:long_light@ul", "s:heal", "s:regen", "n:wide_circle@top" }, from = "base" },
		{ at = pts(1.1, 3.5, 2.2, 4.3, 3.2, 5.2, 3.2, 7.2, 3.2, 9.2, 2.2, 10.1, 1.1, 10.9), stars = { "s:guard", "s:heal", "n:sanctuary_keeper", "s:cost@mr", "n:wardens_bond@ur", "s:heal", "s:guard" }, from = "base", to = "top" },
		{ at = pts(0, 4.3, 0, 5.7, 0, 7.2, 0, 8.7, 0, 10.2), stars = { "s:holy", "s:heal", "n:burning_light@flame", "s:holy@f4", "s:own" }, from = "base", to = "top" },
		{ at = pts(-1.6, 7.2), stars = { "s:regen" }, from = "flame", to = "ml" },
		{ at = pts(1.6, 7.2), stars = { "s:regen" }, from = "flame", to = "mr" },
		{ at = pts(0, 13.0, 0, 14.3), stars = { "n:overflow", "k:saints_burden" }, from = "top" },
		{ at = pts(-4.3, 7.2, -5.4, 7.2), stars = { "s:mana", "k:open_hands" }, from = "ml" },
		{ at = pts(4.3, 7.2, 5.4, 7.2), stars = { "s:holy", "k:wrath_of_light" }, from = "mr" },
		{ at = pts(-1.3, 12.7), stars = { "s:regen" }, from = "top" },
		{ at = pts(1.3, 12.7), stars = { "s:mana" }, from = "top" },
		{ at = pts(-1.3, 0.5), stars = { "s:cost" }, from = "root" },
		{ at = pts(1.3, 0.5), stars = { "s:guard" }, from = "root" },
		{ at = pts(-1.6, 8.9), stars = { "s:holy" }, from = "f4", to = "ul" },
		{ at = pts(1.6, 8.9), stars = { "s:own" }, from = "f4", to = "ur" },
	},
}
-- THE GATE (everyone's): a core, a ring, six spokes toward the classes, a rim, and arms out
-- through the gaps between them (already in sky coordinates: its centre is the sky's)
do
	local order = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
	local ringCodes = { "dmg", "mana", "speed", "tough", "cd", "heal" }
	local spokeSmall = { "atk", "regen", "cd", "health", "dmg", "guard" }
	local spokeBig = { "aftershock", "open_channels", "rhythm", "second_skin", "long_reach", "steady_hands" }
	-- the arc from each spoke to the next (clockwise): its two small stars and the notable between
	local rimSmall = { { "dmg", "mana" }, { "cost", "speed" }, { "cd", "tough" }, { "health", "tough" }, { "regen", "heal" }, { "guard", "mana" } }
	local rimBig = { "kindling", "read_the_room", "cold_snap", "wide_ground", "prospector", "economy" }
	-- beyond each arc: a keystone's arm, or a short tail
	local arms = {
		{ "dmg", "atk", "k:glass_edge" }, { "xp" }, { "cd", "speed", "k:quicksilver" },
		{ "tough", "health", "k:unbroken" }, { "crystal", "mastery" }, { "mana", "regen", "k:deep_well" },
	}
	local parts: { any } = { { at = pts(0, 0), stars = { "s:xp@core" } } }
	local ringAt, ringStars = {}, {}
	for i, class in order do
		table.insert(ringAt, polar(3, ANGLE[class]))
		table.insert(ringStars, "s:" .. ringCodes[i] .. "@in" .. i)
	end
	table.insert(parts, { at = ringAt, stars = ringStars, closed = true })
	local links = {}
	for i, class in order do
		local a = ANGLE[class]
		table.insert(links, { "core", "in" .. i })
		table.insert(parts, { at = { polar(5.6, a), polar(8.3, a) }, stars = { "s:" .. spokeSmall[i], "n:" .. spokeBig[i] .. "@sp" .. i }, from = "in" .. i })
	end
	for i in order do
		local a = ANGLE[order[i]]
		local nextI = i % 6 + 1
		table.insert(parts, {
			at = { polar(10.9, a - 16), polar(11.3, a - 30), polar(10.9, a - 44) },
			stars = { "s:" .. rimSmall[i][1], "n:" .. rimBig[i] .. "@rim" .. i, "s:" .. rimSmall[i][2] },
			from = "sp" .. i, to = "sp" .. nextI,
		})
		local arm = arms[i]
		local at, stars = {}, {}
		for k, code in arm do
			table.insert(at, polar(11.3 + k * 2.6, a - 30))
			table.insert(stars, if string.find(code, ":", 1, true) then code else "s:" .. code)
		end
		table.insert(parts, { at = at, stars = stars, from = "rim" .. i })
	end
	SHAPES.general = {
		name = "The Gate", title = "Everyone",
		blurb = "The Gate itself, in the middle of the sky: its eye, its ring, its rim, and the long arms of light that reach out between the others. Any class can chart it.",
		parts = parts, links = links, sky = true,
	}
end

-- ── building the sky ──
Progression.TREE_ORDER = { "general", "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
Progression.trees = {} :: { [string]: any }
Progression.nodes = {} :: { [string]: any }
Progression.nodeList = {} :: { any }
local PREFIX = { general = "g", fighter = "ft", mage = "mg", assassin = "as", tanker = "tk", ranger = "rg", healer = "hl" }
local ROMAN = { "", " II", " III", " IV", " V", " VI", " VII", " VIII", " IX", " X" }

local function addLink(a: any, b: any)
	if a == b then
		return
	end
	if not table.find(a.links, b.id) then
		table.insert(a.links, b.id)
	end
	if not table.find(b.links, a.id) then
		table.insert(b.links, a.id)
	end
end

for _, treeId in Progression.TREE_ORDER do
	local shape = SHAPES[treeId]
	local tree: any = { id = treeId, name = shape.name, title = shape.title, blurb = shape.blurb, nodes = {}, root = nil, class = if treeId == "general" then nil else treeId }
	local angle = ANGLE[treeId]
	local ux, uy, px, py = 0, 1, 1, 0
	if angle then
		local a = math.rad(angle)
		ux, uy = math.cos(a), math.sin(a)
		px, py = math.sin(a), -math.cos(a) -- (to the right of "outward")
		tree.angle = angle
	end
	local named: { [string]: any } = {}
	local seenName: { [string]: number } = {}
	local count = 0
	for _, part in shape.parts do
		local prev: any = if part.from then named[part.from] else nil
		assert(part.from == nil or prev, treeId .. ": no star named " .. tostring(part.from))
		assert(#part.at == #part.stars, treeId .. ": a part's points and stars don't match")
		local first: any = nil
		for i, spec in part.stars do
			local kindCh, code, key = string.match(spec, "^(%a):([%w_]+)@?([%w_]*)$")
			assert(kindCh, treeId .. ": bad star '" .. spec .. "'")
			count += 1
			local node: any = { id = string.format("%s_%02d", PREFIX[treeId], count), tree = treeId, links = {} }
			if kindCh == "s" then
				local def = SMALL[treeId][code]
				assert(def, treeId .. ": no small star '" .. code .. "'")
				node.kind = "small"
				node.code = code
				seenName[def[1]] = (seenName[def[1]] or 0) + 1
				node.name = def[1] .. (ROMAN[seenName[def[1]]] or (" " .. seenName[def[1]]))
				node.effect = def[2]
			else
				local def = BIG[treeId][code]
				assert(def, treeId .. ": no star '" .. code .. "'")
				assert(not def.used, treeId .. ": star '" .. code .. "' is placed twice")
				def.used = true
				node.kind = if kindCh == "k" then "keystone" else "notable"
				node.code = code
				node.name = def[1]
				node.effect = def[2] or {}
				node.mods = def[3]
			end
			node.cost = Progression.COST[node.kind]
			local lx, ly = part.at[i][1], part.at[i][2]
			if shape.sky then
				node.x, node.y = lx, ly
			else
				node.x = ux * (ROOT_AT + ly) + px * lx
				node.y = uy * (ROOT_AT + ly) + py * lx
			end
			node.x = math.floor(node.x * 100 + 0.5) / 100
			node.y = math.floor(node.y * 100 + 0.5) / 100
			node.desc = table.concat(Progression.effectLines(node.effect, node.mods), ". ") .. "."
			if key ~= "" then
				assert(not named[key], treeId .. ": two stars named " .. key)
				named[key] = node
			end
			if prev then
				addLink(prev, node)
			end
			prev = node
			first = first or node
			Progression.nodes[node.id] = node
			table.insert(Progression.nodeList, node)
			table.insert(tree.nodes, node.id)
			if tree.root == nil then
				tree.root = node.id
				node.root = true
			end
		end
		if part.to then
			assert(named[part.to], treeId .. ": no star named " .. tostring(part.to))
			addLink(prev, named[part.to])
		end
		if part.closed then
			addLink(prev, first)
		end
	end
	for _, l in shape.links or {} do
		assert(named[l[1]] and named[l[2]], treeId .. ": a link names a star that isn't there")
		addLink(named[l[1]], named[l[2]])
	end
	for code, def in BIG[treeId] do
		assert(def.used, treeId .. ": star '" .. code .. "' is never placed")
	end
	-- Keep old node identifiers stable by extending the outermost branch.
    local outer=Progression.nodes[tree.root]
    for _,id in tree.nodes do
        local n=Progression.nodes[id]
        if n.x^2+n.y^2 > outer.x^2+outer.y^2 then outer=n end
    end
    -- (written out: math.max(.001, ...) here crashed Lune itself, not just the script, once this file had
    -- a few more constants than it has now)
    local len=math.sqrt(outer.x*outer.x+outer.y*outer.y)
    if len<.001 then len=.001 end
    local dx,dy=outer.x/len,outer.y/len
    for side,branch in {{ "Weapon rhythm", "attack" },{"Spell focus","dmgTech"}} do
        local prev=outer
        for i=1,3 do
            local offset=(if side==1 then -1 else 1)*(2+i)
            local n={id=PREFIX[treeId].."_extra_"..side.."_"..i,tree=treeId,links={},code=branch[2],
                kind=if i==3 then "notable" else "small",name=branch[1]..ROMAN[i],
                x=outer.x+dx*i*3-dy*offset,y=outer.y+dy*i*3+dx*offset,
                effect={[branch[2]]=if i==3 then .05 else .02}}
            n.cost=Progression.COST[n.kind]
            Progression.nodes[n.id]=n
            table.insert(tree.nodes,n.id)
            table.insert(Progression.nodeList,n)
            addLink(prev,n)
            prev=n
        end
    end
    -- Optional specialisations continue from existing purchased nodes.
    for side,defs in {
        {{"Counterweight","guard",.05},{"Second Wind","speed",.025},{"Break Formation","attack",.065},{"Unbroken","tough",.045}},
        {{"Deep Reserve","mana",.07},{"Channel","regen",.08},{"Spell Weave","cd",.03},{"Overcharge","dmg",.055}}
    } do
        local prev=Progression.nodes[PREFIX[treeId].."_extra_"..side.."_3"]
        for i,def in defs do
            local dist=9+3*i
            local cross=(if side==1 then -1 else 1)*(5+i*.65)
            local n={id=PREFIX[treeId].."_branch_"..side.."_"..i,tree=treeId,links={},code=def[2],kind=if i==4 then "notable" else "small",
                name=def[1],cost=({1,2,2,3})[i],effect={[def[2]]=def[3]},x=outer.x+dx*dist-dy*cross,y=outer.y+dy*dist+dx*cross}
            Progression.nodes[n.id]=n
            table.insert(tree.nodes,n.id)
            table.insert(Progression.nodeList,n)
            addLink(prev,n)
            prev=n
        end
    end

    local branches = {
        general={{"Trailblazer",{speed=.035,regen=.05}},{"Resonance",{mana=.09,cd=.02}}},
        mage={{"Prism Scribe",{dmgKind={beam=.13,projectile=.09}}},{"Star Caller",{dmgKind={zone=.11,aoe=.08}}}},
        fighter={{"Duelist",{dmgKind={strike=.13},crit=.02}},{"Vanguard",{dmgKind={dash=.12},tough=.03}}},
        assassin={{"Night Runner",{speed=.04,dmgKind={dash=.10}}},{"Silent Fang",{crit=.035,dmgKind={strike=.08}}}},
        tanker={{"Iron Warden",{tough=.05,health=.05}},{"Siege Captain",{dmgKind={aoe=.12},attack=.04}}},
        ranger={{"Wind Archer",{dmgKind={projectile=.12},speed=.02}},{"Storm Scout",{dmgKind={zone=.12,beam=.07}}}},
        healer={{"Sanctuary",{heal=.11,mana=.05}},{"Dawn Herald",{regen=.09,dmgKind={beam=.09}}}}
    }
    for side,cap in branches[treeId] or branches.general do
        local prev=Progression.nodes[PREFIX[treeId].."_branch_"..side.."_4"]
        local sign=if side==1 then -1 else 1
        for i,def in {{if side==1 then "Close Quarters" else "Steady Channel",if side==1 then {attack=.035} else {regen=.055}},cap} do
            local node={id=PREFIX[treeId].."_path_"..side.."_"..i,tree=treeId,links={},code="path",
                kind=if i==2 then "keystone" else "notable",name=def[1],effect=def[2],cost=if i==2 then 5 else 3,
                x=prev.x+dx*3-dy*sign,y=prev.y+dy*3+dx*sign}
            Progression.nodes[node.id]=node
            table.insert(tree.nodes,node.id)
            table.insert(Progression.nodeList,node)
            addLink(prev,node)
            prev=node
        end
    end
    if treeId~="general" then
        local specs={
            mage={{"Arcanist",{dmgKind={beam=.16,projectile=.13},mana=.12}},{"Tempest Weaver",{dmgKind={zone=.17,aoe=.10},regen=.12}}},
            fighter={{"Blade Master",{attack=.12,crit=.04}},{"Iron Breaker",{dmgKind={strike=.16,dash=.14},tough=.04}}},
            assassin={{"Phantom",{dmgKind={dash=.2},cd=.06}},{"Venom Dancer",{crit=.045,dmgKind={zone=.12,strike=.12}}}},
            tanker={{"Sentinel",{guard=.1,tough=.07}},{"Bulwark",{health=.15,dmgKind={aoe=.12}}}},
            ranger={{"Marksman",{crit=.04,dmgKind={projectile=.13}}},{"Pathfinder",{dmgKind={zone=.16},cd=.06}}},
            healer={{"Lifebinder",{heal=.18,regen=.08}},{"Exorcist",{dmgKind={beam=.16,aoe=.12},mana=.1}}}
        }
        local rootNode=Progression.nodes[tree.root]
        for side,spec in specs[treeId] do
            local best,chosenX,chosenY=-1,0,0
            for j=0,23 do
                local angle=j*math.pi/12
                local x,y=rootNode.x+math.cos(angle)*4,rootNode.y+math.sin(angle)*4
                local gap=100
                for _,other in Progression.nodeList do
                    gap=math.min(gap,(x-other.x)^2+(y-other.y)^2)
                end
                if gap>best then best,chosenX,chosenY=gap,x,y end
            end
            local node={id=PREFIX[treeId].."_spec_"..side,tree=treeId,links={},code="subclass",kind="keystone",
                name=spec[1],effect=spec[2],cost=4,x=chosenX,y=chosenY,subclass=true}
            addLink(rootNode,node)
            Progression.nodes[node.id]=node
            table.insert(tree.nodes,node.id)
            table.insert(Progression.nodeList,node)
        end
        tree.blurb=tree.blurb.."  At level 12 choose one subclass beside the first star for 4 points."
    end
    Progression.trees[treeId] = tree
end
-- (subclasses and class upgrades) the third subclass of each class, a branch of stars for every
-- subclass and the upgrade trials' rings (Hunter/ProgressionMore, Hunter/Subclasses)
do
	local more = script.Parent:FindFirstChild("ProgressionMore")
	if more then
		(require(more) :: any).extend(Progression, addLink)
	end
end

-- ══ 2b. THE ASCENDANT STARS (the endgame) ═══════════════════════════════════
--[[ Past the old cap the sky grows outward: every constellation has a ring of ASCENDANT STARS
	(the Gate 12, each class 8). Each is raised one rank at a time, I to X, for ASC_COST points a
	rank, and every rank adds its effect again. Rank k opens at Hunter Level 100 + (k - 1) x 100
	(rank X at 1,000), and only once that constellation has ASC_SKY stars charted: the sky
	first, then the climb. A class's ascendant stars count for that class only, like its sky.
	Kept in the record as state.asc = { [id] = rank }. ]]
Progression.ASC_COST = 3
Progression.ASC_RANKS = 10
Progression.ASC_SKY = 20
Progression.ASC_FROM = 100
Progression.ASC_STEP = 100
local ASC_DEF: { [string]: { any } } = {
	general = {
		{ "asc_might", "Ascendant Might", { dmg = 0.01 } },
		{ "asc_vigor", "Ascendant Vigor", { health = 0.02 } },
		{ "asc_well", "Ascendant Well", { mana = 0.02 } },
		{ "asc_flow", "Ascendant Flow", { regen = 0.02 } },
		{ "asc_haste", "Ascendant Haste", { cd = 0.006 } },
		{ "asc_hide", "Ascendant Hide", { tough = 0.006 } },
		{ "asc_edge", "Ascendant Edge", { crit = 0.004 } },
		{ "asc_grace", "Ascendant Grace", { heal = 0.015 } },
		{ "asc_stride", "Ascendant Stride", { speed = 0.005 } },
		{ "asc_craft", "Ascendant Craft", { attack = 0.012 } },
		{ "asc_study", "Ascendant Study", { mastery = 0.02, xp = 0.005 } },
		{ "asc_fortune", "Ascendant Fortune", { crystal = 0.02 } },
	},
	fighter = {
		{ "asc_fig_own", "Warlord's Ascent", { dmgOwn = 0.012 } },
		{ "asc_fig_cut", "Ascending Edge", { dmgKind = { strike = 0.015, aoe = 0.01 } } },
		{ "asc_fig_rush", "Ascending Charge", { dmgKind = { dash = 0.02 } } },
		{ "asc_fig_hide", "Iron Ascent", { tough = 0.006, health = 0.01 } },
		{ "asc_fig_drill", "Ascending Drill", { attack = 0.015 } },
		{ "asc_fig_ult", "Fighter's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_fig_rage", "Last Stand Ascent", { dmgLow = 0.02 } },
		{ "asc_fig_will", "Unbowed Ascent", { toughLow = 0.012 } },
	},
	mage = {
		{ "asc_mag_own", "Archmage's Ascent", { dmgOwn = 0.012 } },
		{ "asc_mag_field", "Ascending Storm", { dmgKind = { zone = 0.02, aoe = 0.01 } } },
		{ "asc_mag_bolt", "Ascending Bolt", { dmgKind = { projectile = 0.015, beam = 0.015 } } },
		{ "asc_mag_well", "Deep Well Ascent", { mana = 0.025 } },
		{ "asc_mag_cost", "Thrifty Ascent", { cost = 0.006 } },
		{ "asc_mag_flow", "Flowing Ascent", { regen = 0.025 } },
		{ "asc_mag_ult", "Mage's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_mag_full", "Brimming Ascent", { dmgFull = 0.02 } },
	},
	assassin = {
		{ "asc_asn_own", "Shadow's Ascent", { dmgOwn = 0.012 } },
		{ "asc_asn_crit", "Telling Ascent", { crit = 0.005 } },
		{ "asc_asn_cut", "Ascending Fang", { dmgKind = { strike = 0.02 } } },
		{ "asc_asn_step", "Quickstep Ascent", { speed = 0.006 } },
		{ "asc_asn_dash", "Ascending Lunge", { dmgKind = { dash = 0.02, chain = 0.015 } } },
		{ "asc_asn_quick", "Ascending Hands", { cdSlot = { E = 0.01, Q = 0.006 } } },
		{ "asc_asn_ult", "Assassin's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_asn_blade", "Ascending Blades", { attack = 0.015 } },
	},
	tanker = {
		{ "asc_tnk_own", "Bulwark's Ascent", { dmgOwn = 0.012 } },
		{ "asc_tnk_hide", "Stone Ascent", { tough = 0.008 } },
		{ "asc_tnk_guard", "Ascending Guard", { guard = 0.02 } },
		{ "asc_tnk_hold", "Long Guard Ascent", { guardTime = 0.02 } },
		{ "asc_tnk_body", "Mountain Ascent", { health = 0.025 } },
		{ "asc_tnk_low", "Last Wall Ascent", { toughLow = 0.015 } },
		{ "asc_tnk_ult", "Tanker's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_tnk_bash", "Ascending Bash", { dmgKind = { aoe = 0.015, taunt = 0.02 } } },
	},
	ranger = {
		{ "asc_rng_own", "Hawkeye's Ascent", { dmgOwn = 0.012 } },
		{ "asc_rng_shot", "Ascending Arrow", { dmgKind = { projectile = 0.02, beam = 0.01 } } },
		{ "asc_rng_rain", "Ascending Rain", { dmgKind = { zone = 0.02 } } },
		{ "asc_rng_feet", "Light Feet Ascent", { speed = 0.006 } },
		{ "asc_rng_eye", "Keen Eye Ascent", { crit = 0.005 } },
		{ "asc_rng_draw", "Quick Draw Ascent", { cdSlot = { R = 0.01, Q = 0.006 } } },
		{ "asc_rng_ult", "Ranger's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_rng_bow", "Ascending Bow", { attack = 0.015 } },
	},
	healer = {
		{ "asc_hea_own", "Lifewarden's Ascent", { dmgOwn = 0.012 } },
		{ "asc_hea_mend", "Ascending Mend", { heal = 0.02 } },
		{ "asc_hea_aura", "Ascending Hymn", { buff = 0.02 } },
		{ "asc_hea_well", "Deep Spring Ascent", { mana = 0.025 } },
		{ "asc_hea_flow", "Ascending Flow", { regen = 0.025 } },
		{ "asc_hea_quick", "Ascending Grace", { cdKind = { heal = 0.01, shield = 0.008 } } },
		{ "asc_hea_ult", "Healer's Finale", { dmgSlot = { G = 0.02 } } },
		{ "asc_hea_ward", "Ascending Ward", { guard = 0.015, tough = 0.004 } },
	},
}
Progression.ascendant = {} :: { [string]: any }
Progression.ASC_ORDER = {} :: { [string]: { string } }
for treeId, rows in ASC_DEF do
	Progression.ASC_ORDER[treeId] = {}
	for i, r in rows do
		local star = { id = r[1], name = r[2], effect = r[3], tree = treeId, order = i, cost = Progression.ASC_COST, ranks = Progression.ASC_RANKS }
		star.desc = table.concat(Progression.effectLines(star.effect, nil), ". ") .. " a rank."
		Progression.ascendant[star.id] = star
		table.insert(Progression.ASC_ORDER[treeId], star.id)
	end
end
-- the Hunter Level an ascendant star's rank k needs
function Progression.ascLevel(k: number): number
	return Progression.ASC_FROM + (math.max(1, k) - 1) * Progression.ASC_STEP
end
function Progression.ascRank(state: any, id: string): number
	return math.clamp(math.floor(tonumber(state.asc and state.asc[id]) or 0), 0, Progression.ASC_RANKS)
end
function Progression.ascSpent(state: any, treeId: string): number
	local n = 0
	for id, rank in state.asc or {} do
		local star = Progression.ascendant[id]
		if star and star.tree == treeId then
			n += star.cost * math.clamp(math.floor(tonumber(rank) or 0), 0, star.ranks)
		end
	end
	return n
end

-- which constellation a class charts beside the Gate ("none": an unawakened civilian, the Gate only)
function Progression.classKey(class: string?): string
	return if class and Progression.trees[class] and class ~= "general" then class else "none"
end

-- ── a player's record ──
Progression.Abilities = Abilities
Progression.Powers = require(script.Parent:WaitForChild("GatePowers")) :: any
Progression.Graves = require(script.Parent:WaitForChild("Graves")) :: any
Progression.Leveler = require(script.Parent:WaitForChild("Leveler")) :: any
function Progression.newState(): any
	return {
		v = 1, xp = 0, shards = 0, alloc = {}, asc = {}, mastery = {}, titles = {}, title = nil, bonus = 0, stats = {}, seen = {}, up = {}, pts = {},
		-- (powers kept for life, by class, and the three on offer: Hunter/GatePowers, HunterLive/KeepPower)
		keep = {}, keepOpen = {},
		-- (and `open`, once it has been through `clean`: the slots that are open, { E = true, ... }: Hunter/Abilities.slotGate)
	}
end
-- whatever was saved, made safe: plain data, known ids only, sane numbers (old saves, edited saves)
function Progression.clean(raw: any): any
	local s = Progression.newState()
	s.open = {}
	if type(raw) ~= "table" then
		return s
	end
	local function n(v: any, lo: number, hi: number): number
		if type(v) ~= "number" or v ~= v then
			return lo
		end
		return math.clamp(v, lo, hi)
	end
	s.xp = math.floor(n(raw.xp, 0, CUM[Progression.MAX_LEVEL]))
	s.shards = math.floor(n(raw.shards, 0, 1e7))
	-- (skill points somebody was given, on top of what the level and the titles give: the mod menu)
	local gift = math.floor(n(raw.gift, 0, Progression.MOST_GIFT))
	s.gift = if gift > 0 then gift else nil
	for key, list in (if type(raw.alloc) == "table" then raw.alloc else {}) do
		if Progression.trees[key] and type(list) == "table" then
			local out, have = {}, {}
			for _, id in list do
				local node = type(id) == "string" and Progression.nodes[id] or nil
				if node and node.tree == key and not have[id] then
					-- (kept only while the chart stays joined up: a star needs the root or a neighbour)
					local ok = node.root == true
					for _, other in node.links do
						if have[other] then
							ok = true
						end
					end
					if ok then
						have[id] = true
						table.insert(out, id)
					end
				end
			end
			s.alloc[key] = out
		end
	end
	for id, rank in (if type(raw.asc) == "table" then raw.asc else {}) do
		local star = type(id) == "string" and Progression.ascendant[id] or nil
		if star and type(rank) == "number" and rank == rank and rank >= 1 then
			s.asc[id] = math.clamp(math.floor(rank), 1, star.ranks)
		end
	end
	for id, pts_ in (if type(raw.mastery) == "table" then raw.mastery else {}) do
		if type(id) == "string" and Abilities.byId[id] and type(pts_) == "number" and pts_ > 0 then
			s.mastery[id] = math.floor(math.min(pts_, 1e6) * 10 + 0.5) / 10
		end
	end
	for id, at in (if type(raw.titles) == "table" then raw.titles else {}) do
		if type(id) == "string" and Progression.titleById[id] then
			s.titles[id] = if type(at) == "number" then at else 1
		end
	end
	if type(raw.title) == "string" and s.titles[raw.title] then
		s.title = raw.title
	end
	-- (the powers kept for life: known ones only, each once, no more than the levels give)
	for field, most in { keep = #Progression.Powers.KEEP_AT, keepOpen = 3 } do
		for key, list in (if type(raw[field]) == "table" then raw[field] else {}) do
			if type(key) == "string" and Progression.trees[key] and key ~= "general" and type(list) == "table" then
				local own = {}
				for _, id in list do
					if #own < most and Progression.Powers.canKeep(id) and not table.find(own, id) then
						table.insert(own, id)
					end
				end
				s[field][key] = if #own > 0 then own else nil
			end
		end
	end
	-- (the slots: a record from before they opened in Gates had them by its level, and keeps every one)
	do
		local had, level = type(raw.open) == "table", Progression.levelOf(s.xp)
		for slot, at in Abilities.slotWas do
			if (had and raw.open[slot] == true) or (not had and level >= at) or level >= Abilities.slotLevel[slot] then
				s.open[slot] = true
			end
		end
	end
	-- (the class upgrades won in the trials: Hunter/Ladder, { [class] = 1..3 })
	for key, t in (if type(raw.up) == "table" then raw.up else {}) do
		if type(key) == "string" and Progression.trees[key] and key ~= "general" and type(t) == "number" and t == t and t >= 1 then
			s.up[key] = math.clamp(math.floor(t), 1, 3)
		end
	end
	-- (the build points spent, by class: whole numbers by stat; server/HunterLive/Power holds
	-- them to what the level and the rank give, Hunter/Attributes.clean)
	for key, pts_ in (if type(raw.pts) == "table" then raw.pts else {}) do
		if type(key) == "string" and Progression.trees[key] and key ~= "general" and type(pts_) == "table" then
			local own = {}
			for stat, n_ in pts_ do
				if type(stat) == "string" and #stat <= 16 and type(n_) == "number" and n_ == n_ and n_ >= 1 then
					own[stat] = math.floor(math.min(n_, 2000)) -- (a Leveler's have no limit but how many there are)
				end
			end
			s.pts[key] = own
		end
	end
	for key, v in (if type(raw.stats) == "table" then raw.stats else {}) do
		if type(key) == "string" and #key <= 24 and type(v) == "number" and v == v then
			s.stats[key] = math.clamp(math.floor(v), 0, 1e9)
		end
	end
	for key, v in (if type(raw.seen) == "table" then raw.seen else {}) do
		if type(key) == "string" and #key <= 48 and v == true then
			s.seen[key] = true
		end
	end
	-- (the great ones a Gravecaller keeps: Hunter/Graves, server/HunterLive/Risen)
	local kept = Progression.Graves.clean(raw.graves)
	s.graves = if Progression.Graves.bare(kept) then nil else kept
	-- (a Leveler's own: walls, tasks, what they overcame: Hunter/Leveler, server/HunterLive/Leveler)
	s.lev = Progression.Leveler.clean(raw.lev)
	return s
end

-- points earned: one a level after the first, each title's, and what was given (the mod menu)
function Progression.points(state: any): number
	local level = Progression.levelOf(state.xp or 0)
	local n = level - 1 + (tonumber(state.gift) or 0)
	for id in state.titles or {} do
		local t = Progression.titleById[id]
		if t then
			n += t.points or 1
		end
	end
	return n
end
function Progression.spent(state: any, treeId: string): number
	local n = 0
	for _, id in (state.alloc and state.alloc[treeId]) or {} do
		local node = Progression.nodes[id]
		if node then
			n += node.cost
		end
	end
	-- (and its ascendant stars, rank by rank)
	return n + Progression.ascSpent(state, treeId)
end
-- `amount` more skill points to spend (less than 0 takes given ones back). Returns what is free now.
function Progression.give(state: any, classKey: string, amount: number): number
	local gift = math.clamp((tonumber(state.gift) or 0) + math.floor(amount), 0, Progression.MOST_GIFT)
	state.gift = if gift > 0 then gift else nil
	return Progression.available(state, classKey)
end
-- how many points are still missing for every star of the shared sky and the class's own, each
-- ascendant star at its last rank (the stars of subclasses that aren't theirs left out)
function Progression.lacking(state: any, classKey: string): number
	local sub, cost = Progression.subOf(state, classKey), 0
	for id, node in Progression.nodes do
		local mine = node.tree == "general" or node.tree == classKey
		if mine and not Progression.has(state, id) and (node.subclass == nil or sub == nil) and (node.sub == nil or sub == nil or node.sub == sub) then
			cost += node.cost
		end
	end
	for id, star in Progression.ascendant do
		if star.tree == "general" or star.tree == classKey then
			cost += star.cost * (star.ranks - Progression.ascRank(state, id))
		end
	end
	return math.max(0, cost - Progression.available(state, classKey))
end
-- how many stars of a constellation's sky are charted (not its ascendant ring)
function Progression.charted(state: any, treeId: string): number
	local n = 0
	for _, id in (state.alloc and state.alloc[treeId]) or {} do
		if Progression.nodes[id] then
			n += 1
		end
	end
	return n
end
-- may this ascendant star go up a rank now? (ok, why not)
function Progression.canAscend(state: any, classKey: string, id: any): (boolean, string?)
	local star = type(id) == "string" and Progression.ascendant[id] or nil
	if not star then
		return false, "No such star."
	end
	if star.tree ~= "general" and star.tree ~= classKey then
		return false, "Only the class of the life you're living can raise it."
	end
	local rank = Progression.ascRank(state, star.id)
	if rank >= star.ranks then
		return false, "It's at its last rank."
	end
	local need = Progression.ascLevel(rank + 1)
	if Progression.levelOf(state.xp or 0) < need then
		return false, string.format("Rank %d needs Hunter Level %d.", rank + 1, need)
	end
	if Progression.charted(state, star.tree) < Progression.ASC_SKY then
		return false, string.format("Chart %d stars of %s first.", Progression.ASC_SKY, Progression.trees[star.tree].name)
	end
	if Progression.available(state, classKey) < star.cost then
		return false, string.format("Needs %d points.", star.cost)
	end
	return true, nil
end
function Progression.ascend(state: any, classKey: string, id: any): (boolean, string?)
	local ok, why = Progression.canAscend(state, classKey, id)
	if not ok then
		return false, why
	end
	state.asc = state.asc or {}
	state.asc[id] = Progression.ascRank(state, id) + 1
	return true, nil
end
function Progression.available(state: any, classKey: string): number
	local own = if classKey ~= "none" then Progression.spent(state, classKey) else 0
	return Progression.points(state) - Progression.spent(state, "general") - own
end
-- the subclass charted on a class's constellation (its id: Hunter/Subclasses), or nil
function Progression.subOf(state: any, classKey: string?): string?
	local list = type(state) == "table" and state.alloc and classKey and state.alloc[classKey]
	for _, id in list or {} do
		local n = Progression.nodes[id]
		if n and n.subclass and n.sub then
			return n.sub
		end
	end
	return nil
end
function Progression.has(state: any, nodeId: string): boolean
	local node = Progression.nodes[nodeId]
	local list = node and state.alloc and state.alloc[node.tree]
	return list ~= nil and table.find(list, nodeId) ~= nil
end
-- may this star be charted now? (ok, why not)
function Progression.canAllocate(state: any, classKey: string, nodeId: any): (boolean, string?)
	local node = type(nodeId) == "string" and Progression.nodes[nodeId] or nil
	if not node then
		return false, "No such star."
	end
	if node.tree ~= "general" and node.tree ~= classKey then
		return false, string.format("%s answers a %s. Only the class of the life you're living can chart it.", Progression.trees[node.tree].name, Progression.trees[node.tree].title)
	end
	if Progression.has(state, nodeId) then
		return false, "Already charted."
	end
	-- (another subclass's branch is never yours to chart: Hunter/SkillFilter)
	if node.sub ~= nil and not node.subclass and node.sub ~= Progression.subOf(state, classKey) then
		return false, "That star belongs to another subclass."
	end
	if node.subclass then
        if Progression.levelOf(state.xp or 0)<12 then return false,"Subclasses unlock at level 12." end
        for _,id in (state.alloc and state.alloc[classKey]) or {} do
            if Progression.nodes[id] and Progression.nodes[id].subclass then
                return false,"Reset this class tree before changing subclass."
            end
        end
    end
    -- (an upgrade ring's star needs its class upgrade: Hunter/Ladder's trials)
    if node.upTier then
        local held = state.up and tonumber(state.up[classKey]) or 0
        if held < node.upTier then
            return false, "Needs the " .. tostring(node.upMark or node.upTier) .. " class upgrade (clear its trial)."
        end
    end
    if not node.root then
        local touching = false
		for _, other in node.links do
			if Progression.has(state, other) then
				touching = true
				break
			end
		end
		if not touching then
			return false, "It has to touch a star you've charted."
		end
	end
	if Progression.available(state, classKey) < node.cost then
		return false, string.format("Needs %d point%s.", node.cost, if node.cost == 1 then "" else "s")
	end
	return true, nil
end
function Progression.allocate(state: any, classKey: string, nodeId: any): (boolean, string?)
	local ok, why = Progression.canAllocate(state, classKey, nodeId)
	if not ok then
		return false, why
	end
	local node = Progression.nodes[nodeId]
	state.alloc = state.alloc or {}
	state.alloc[node.tree] = state.alloc[node.tree] or {}
	table.insert(state.alloc[node.tree], nodeId)
	return true, nil
end
-- a class's chart that no longer fits (the Gate took points since): its newest stars go back,
-- newest first (the order they were charted in keeps the rest joined up). Returns how many.
function Progression.fit(state: any, classKey: string): number
	local list = classKey ~= "none" and state.alloc and state.alloc[classKey] or nil
	local removed = 0
	-- (its ascendant ranks go back first, then its newest stars)
	if classKey ~= "none" then
		for _, id in Progression.ASC_ORDER[classKey] or {} do
			while Progression.available(state, classKey) < 0 and Progression.ascRank(state, id) > 0 do
				local r = Progression.ascRank(state, id) - 1
				state.asc[id] = if r > 0 then r else nil
				removed += 1
			end
		end
	end
	while list and #list > 0 and Progression.available(state, classKey) < 0 do
		table.remove(list)
		removed += 1
	end
	return removed
end
-- what releasing a constellation costs: mana shards, or the life's money (million won)
function Progression.respecCost(state: any, treeId: string): { shards: number, money: number }
	local spent = Progression.spent(state, treeId)
	return { shards = 10 + spent, money = 4 + math.ceil(spent / 2) }
end
function Progression.respec(state: any, treeId: string): number
	local n = Progression.spent(state, treeId)
	if state.alloc then
		state.alloc[treeId] = {}
	end
	for id in table.clone(state.asc or {}) do
		local star = Progression.ascendant[id]
		if star and star.tree == treeId then
			state.asc[id] = nil
		end
	end
	return n
end

-- everything a chart gives: the summed numbers, and the mods, for the class being lived (and the
-- title worn). { dmg, attack, ..., dmgKind = {}, dmgElement = {}, dmgSlot = {}, cdSlot = {}, cdKind = {}, costSlot = {} }, { mods }
local NESTED = { dmgKind = true, dmgElement = true, dmgSlot = true, cdSlot = true, cdKind = true, costSlot = true }
local FLAT = { "dmg", "attack", "dmgOwn", "dmgTech", "dmgLow", "dmgFull", "crit", "mana", "regen", "cost", "cd", "tough", "toughLow", "guard", "guardTime", "heal", "buff", "curse", "burn", "speed", "health", "crystal", "xp", "mastery" }
Progression.EFFECT_KEYS = { flat = FLAT, nested = NESTED }
local function addEffect(B: any, effect: any, f: number?)
	local k = f or 1
	for key, v in effect or {} do
		if NESTED[key] then
			for sub, x in v do
				B[key][sub] = (B[key][sub] or 0) + x * k
			end
		elseif type(v) == "number" then
			B[key] = (B[key] or 0) + v * k
		end
	end
end
-- (class upgrades) how much a class constellation's stars count at an upgrade tier (Hunter/Ladder)
Progression.TREE_UP = { 1.15, 1.3, 1.5 }
-- cap: the upgrade tier this life may use (nil: all the record holds)
function Progression.bonuses(state: any, classKey: string, cap: number?): (any, { any })
	local B: any = {}
	for _, key in FLAT do
		B[key] = 0
	end
	for key in NESTED do
		B[key] = {}
	end
	local mods = {}
	local upT = math.clamp(math.min(tonumber(state.up and state.up[classKey]) or 0, cap or 3), 0, 3)
	local function take(treeId: string)
		local f = if treeId ~= "general" and upT > 0 then Progression.TREE_UP[upT] else 1
		for _, id in (state.alloc and state.alloc[treeId]) or {} do
			local node = Progression.nodes[id]
			if node and not (node.upTier and node.upTier > upT) then
				addEffect(B, node.effect, f)
				for _, m in node.mods or {} do
					table.insert(mods, m)
				end
			end
		end
	end
	take("general")
	if classKey ~= "none" then
		take(classKey)
	end
	-- the ascendant stars: their effect once a rank
	for id, rank in state.asc or {} do
		local star = Progression.ascendant[id]
		if star and (star.tree == "general" or star.tree == classKey) then
			for _ = 1, math.clamp(math.floor(tonumber(rank) or 0), 0, star.ranks) do
				addEffect(B, star.effect)
			end
		end
	end
	local title = state.title and Progression.titleById[state.title]
	if title and state.titles and state.titles[title.id] then
		addEffect(B, title.bonus)
	end
	return B, mods
end

-- ══ 3. MASTERY ═════════════════════════════════════════════════════════════
Progression.MASTERY = {
	-- I to V, then (the endgame) VI to X past the awakening: each a little stronger again
	ranks = 10,
	letters = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" },
	need = { 0, 20, 60, 140, 300, 700, 1400, 2600, 4500, 7500 }, -- mastery points to stand at each rank
	perCast = { Q = 1, E = 1.5, R = 2.5, T = 4, G = 10 }, -- a use in a fight, by slot (an ultimate comes back slowly)
	landed = 1.5, -- x when it hurt, healed or covered something
	power = { 1, 1.04, 1.08, 1.12, 1.3, 1.33, 1.36, 1.39, 1.42, 1.45 }, -- what it does, by rank (added to a class upgrade's, Hunter/Scaling RISE)
	cd = { 1, 0.98, 0.96, 0.94, 0.85, 0.84, 0.83, 0.82, 0.81, 0.80 }, -- how soon it comes back
	-- at V it AWAKENS: a new mode of the move, half again as big, lasting longer, more of it
	-- (more arrows, more jumps, more blows), longer stuns and slows, far stronger (power[5]), in
	-- its own colours (Hunter/Abilities.AWAKENED; client/FxHands draws it its own way)
	awaken = 5,
	size = 1.5, duration = 1.3, extra = 2, stun = 1.4, slow = 0.8,
}
function Progression.masteryRank(points: number?): number
	local p = points or 0
	local rank = 1
	for i, need in Progression.MASTERY.need do
		if p >= need then
			rank = i
		end
	end
	return rank
end
-- rank, points into it, points it needs (0, 0 at V)
function Progression.masteryProgress(points: number?): (number, number, number)
	local p = points or 0
	local rank = Progression.masteryRank(p)
	local M = Progression.MASTERY
	if rank >= M.ranks then
		return rank, 0, 0
	end
	return rank, p - M.need[rank], M.need[rank + 1] - M.need[rank]
end

-- the names moves awaken into. Signature moves and techniques have theirs written by hand; every
-- other move's is made from its element and its shape (and any move added later gets one too).
local EVOLVED: { [string]: string } = {
	-- Fighter
	cleave = "Sundering Cleave", rising_cut = "Skyward Cut", shoulder_charge = "Juggernaut Charge", leap_strike = "Falling Star Strike",
	slam = "Faultline Slam", whirlwind = "Whirlwind of Steel", iron_resolve = "Adamant Resolve", war_cry = "Warlord's Cry",
	earthsplitter = "Worldsplitter", bladestorm = "Thousand-Blade Storm",
	-- Mage
	mana_bolt = "Arcane Comet", flame_lance = "Sunfire Lance", arcane_step = "Astral Stride", frost_nova = "Glacial Supernova",
	chain_lightning = "Stormchain", mana_shield = "Prismatic Shield", meteor = "Cometfall", arcane_guardian = "Runic Champion",
	cataclysm = "Astral Cataclysm",
	-- Assassin
	blade_flurry = "Blade Tempest", fan_of_knives = "Storm of Knives", shadow_step = "Phantom Step", smoke_bomb = "Blackout Bomb",
	venom_mist = "Venom Shroud", crippling_strike = "Severing Strike", assassinate = "Execution", afterimage = "Thousand Afterimages",
	phantom_dance = "Phantom Requiem", silent_verdict = "Final Verdict",
	-- Tanker
	shield_bash = "Thunder Bash", rampart_slam = "Citadel Slam", bulwark_charge = "Avalanche Charge", provoke = "Commanding Presence",
	hold_the_line = "No Step Back", shield_wall = "Wall of a Hundred Shields", guardian_oath = "Oath Unbroken", bastion = "Citadel",
	aegis = "Aegis of the City",
	-- Ranger
	piercing_arrow = "Linebreaker Arrow", multishot = "Fanfire", backstep_shot = "Vaulting Shot", arrow_rain = "Arrow Deluge",
	snare_trap = "Ironjaw Trap", explosive_arrow = "Sunburst Arrow", eagle_eye = "Raptor's Eye", mana_hawk = "Storm Hawk",
	skypierce = "Heavenpierce", starfall_volley = "Falling Sky Volley",
	-- Healer
	mend = "Greater Mend", soothing_light = "Abiding Light", purifying_wave = "Purifying Tide", sanctuary = "Greater Sanctuary",
	regeneration = "Second Spring", barrier = "Radiant Barrier", warding_sigil = "Grand Sigil", light_warden = "Dawn Warden",
	grace = "Saving Grace", resurgence = "Great Resurgence",
	-- Hunter craft
	blink = "Phase Blink", mana_armour = "Mana Plate",
	-- the schools' first moves
	fireball = "Greater Fireball", ring_of_fire = "Crown of Fire", inferno = "Conflagration",
	frost_shard = "Glacier Shard", ice_spikes = "Frost Spires", blizzard = "Whiteout",
	static_spark = "Ball Lightning", thunderclap = "Thunderpeal", thunderstorm = "Supercell",
	gale_step = "Hurricane Step", wind_blades = "Razor Gale", tempest = "Great Tempest",
	stone_skin = "Granite Skin", earth_pillars = "Earth Colonnade", stone_colossus = "Mountain Colossus",
	smite = "Greater Smite", pillar_of_light = "Tower of Light", dawnbreak = "High Noon",
	void_orb = "Void Star", gravity_well = "Gravity Abyss", singularity = "Great Singularity",
	-- techniques: Veteran's Craft
	tq_breath_count = "Deep Count", tq_second_wind = "Third Wind", tq_marked_exit = "Every Exit", tq_callout = "Rallying Callout",
	tq_measured_strike = "Exact Strike", tq_old_hands_read = "Open Book", tq_economy_of_motion = "Perfect Economy",
	tq_everything_youve_got = "Everything, and Then Some", tq_veterans_wall = "The Wall That Stayed", tq_the_long_road = "The Whole Road",
	-- Awakening Arts
	tq_playground_step = "Playground Sprint", tq_second_nature = "First Nature", tq_cohort_drill = "The Ten-Thousandth Drill",
	tq_graduation_piece = "Masterpiece", tq_shift_workers_pace = "Double Shift", tq_trade_hands = "Trade Secret",
	tq_late_bloom = "Full Bloom", tq_unhurried = "All the Time in the World", tq_second_dawn = "High Dawn",
	-- Mentor's Arts
	tq_needle_and_thread = "Needle's Eye", tq_patchwork_ward = "Heirloom Quilt", tq_the_long_stitch = "The Longest Stitch",
	tq_dawn_set = "The Thousandth Dawn", tq_falling_mountain = "The Mountain Falls", tq_one_knee_down = "And Stand Back Up",
	tq_triage_line = "No One Waits", tq_field_hospital = "The Circle Holds", tq_nobody_left_behind = "Nobody, Ever",
	-- Guild Secrets
	tq_porters_brace = "Loadbearer's Brace", tq_miners_strike = "Motherlode Strike", tq_guild_formation = "Perfect Formation",
	tq_strike_team_breach = "Breach and Clear", tq_squad_leaders_volley = "Full Squad Volley", tq_jack_of_all_raids = "Master of Some",
	tq_vault_technique = "Vault Technique, Page Seven", tq_assault_captains_charge = "Captain's Vanguard", tq_surveillance_hold = "Iron Custody",
	-- Self-Made
	tq_raid_rhythm = "Perfect Tempo", tq_worn_groove = "Canyon Groove", tq_margin_notes = "Marginalia", tq_blind_spot = "Never Seen",
	tq_standing_order = "Standing Order: Hold", tq_ranging_shot = "Third Arrow", tq_rounds = "Grand Rounds", tq_signature = "Full Signature",
	-- Survivor's Arts
	tq_street_sense = "Sixth Sense", tq_hold_the_corner = "Hold the Block", tq_breakwater = "Seawall", tq_carry_out = "Carry Them All",
	tq_stand_over = "Until Help Comes", tq_sealed_calm = "Sealed Peace", tq_red_hour = "The Red Night", tq_last_one_out = "Last One Standing",
	tq_hollow_echo = "Hollow Chorus",
	-- Monster Studies
	tq_wolfs_circle = "Pack Leader's Circle", tq_spiders_line = "Broodmother's Web", tq_harpys_dive = "Stormwing Dive",
	tq_mantis_draw = "Mantis Flash", tq_nagas_coil = "Tidal Coil", tq_golems_patience = "Mountain's Patience",
	tq_basilisks_stare = "Petrifying Stare", tq_drakes_breath = "Wyrm's Breath", tq_lycans_second_wind = "White Lycan's Hour",
	-- Exchange Arts
	tq_kogetsu_ebb = "Kogetsu First Form: Low Tide", tq_kogetsu_flood_tide = "Kogetsu Final Form: Drowned Moon",
	tq_foundry_hook = "Boiler Ringer", tq_freight_line = "Express Line", tq_nine_bends_palm = "Ten Bends Palm",
	tq_river_returns = "River Returns Tenfold", tq_monsoon_breath = "Monsoon Season", tq_still_water_form = "Deep Water Form",
	tq_lantern_oath = "Lantern Oath, Renewed", tq_vigil_of_the_order = "The Long Vigil",
}
-- words for a made name: by element, and by shape
local ELEMENT_WORDS = {
	physical = { "Peerless", "Tempered", "Master's", "Unerring", "Sundering" },
	fire = { "Infernal", "Blazing", "Sunforged", "Searing", "Cinder" },
	frost = { "Glacial", "Winter's", "Rimebound", "Deepfrost", "Hoarbound" },
	lightning = { "Thundering", "Stormcalled", "Skyborn", "Galvanic", "Fulminant" },
	wind = { "Cyclone", "Howling", "Skyward", "Zephyr's", "Galeborne" },
	earth = { "Tectonic", "Mountain's", "Bedrock", "Stonebound", "Quaking" },
	water = { "Tidal", "Abyssal", "Riptide", "Deepwater", "Surging" },
	holy = { "Radiant", "Hallowed", "Dawnlit", "Luminous", "Gilded" },
	void = { "Starless", "Eventide", "Hollow", "Lightless", "Sunken" },
	venom = { "Virulent", "Withering", "Baneful", "Caustic", "Blighted" },
	life = { "Verdant", "Evergreen", "Wildgrown", "Blooming", "Deep-Rooted" },
	mana = { "Astral", "Runic", "Prismatic", "Resonant", "Arcane" },
	sound = { "Resounding", "Thunderous", "Harmonic", "Echoing", "Pealing" },
	grave = { "Restless", "Unburied", "Sleepless", "Lantern-lit", "Barrow" },
}
local SHAPE_WORDS = {
	projectile = { "True", "Seeking" }, volley = { "Tenfold", "Hailing" }, wave = { "Far-Reaching", "Rending" }, lance = { "Unerring", "Piercing" },
	spikes = { "Jagged", "Rising" }, nova = { "Grand", "Outward" }, shockwave = { "Grand", "Shattering" }, cone = { "Sweeping", "Roaring" },
	slash = { "Peerless", "Sundering" }, strike = { "Relentless", "Hundredfold" }, meteor = { "Greater", "Falling" }, pillar = { "Towering", "Greater" },
	smite = { "Greater", "Unerring" }, implode = { "Greater", "Crushing" }, eruption = { "Greater", "Upheaving" }, rain = { "Endless", "Darkening" },
	field = { "Lingering", "Spreading" }, storm = { "Unending", "Raging" }, wall = { "Towering", "Unbroken" }, orbit = { "Ceaseless", "Whirling" },
	chain = { "Unbroken", "Leaping" }, dash = { "Headlong", "Unseen" }, leap = { "Soaring", "Crashing" }, blink = { "Twofold", "Far" },
	dome = { "Greater", "Unyielding" }, ward = { "Tempered", "Unyielding" }, aura = { "Exalted", "Unflagging" }, haste = { "Fleet", "Unflagging" },
	motes = { "Greater", "Overflowing" }, renew = { "Abiding", "Overflowing" }, cleanse = { "Greater", "Clear" }, taunt = { "Commanding", "Thunderous" },
	curse = { "Deepening", "Binding" }, construct = { "Elder", "Greater" },
}
-- (the newer shapes: thin beams, layered beams, piercing shots, a district's blow, binds, a host)
SHAPE_WORDS.needle = { "Threadfine", "Unerring" }
SHAPE_WORDS.barrage = { "Layered", "Thousandfold" }
SHAPE_WORDS.piercer = { "Piercing", "Through-Going" }
SHAPE_WORDS.cataclysm = { "World-Ending", "Skyfall" }
SHAPE_WORDS.bind = { "Binding", "Unbreaking" }
SHAPE_WORDS.legion = { "Marching", "Countless" }
local LAST_RESORT = { "Awakened", "Perfected", "Ascendant", "Unbound" }
local evolvedNames: { [string]: string } = {}
local function words(s: string): { string }
	local out = {}
	for w in string.gmatch(string.lower(s), "%a+") do
		table.insert(out, w)
	end
	return out
end
-- (a made name mustn't stutter: no "Glacial Glacial Wall", no "Blazing Blaze Step")
local function clashes(word: string, name: string): boolean
	local w = string.lower(word)
	local root = string.sub(string.gsub(w, "[^%a]", ""), 1, 4)
	for _, n in words(name) do
		if n == w or (#n >= 4 and string.sub(n, 1, 4) == root) then
			return true
		end
	end
	return false
end
do
	local taken: { [string]: boolean } = {}
	for _, ab in Abilities.list do
		taken[string.lower(ab.name)] = true
	end
	for id, name in EVOLVED do
		if Abilities.byId[id] then
			assert(not taken[string.lower(name)], "evolved name '" .. name .. "' is already a name")
			taken[string.lower(name)] = true
			evolvedNames[id] = name
		end
	end
	local byElement: { [string]: number } = {}
	for _, ab in Abilities.list do
		if not evolvedNames[ab.id] then
			local k = byElement[ab.element] or 0
			byElement[ab.element] = k + 1
			local el = ELEMENT_WORDS[ab.element] or ELEMENT_WORDS.mana
			local sh = SHAPE_WORDS[ab.shape] or { "Greater", "Grand" }
			-- candidates, by turns: an element's word, then the shape's, and round again
			local cand = {}
			for i = 0, #el - 1 do
				local e = el[(k + i) % #el + 1]
				local s = sh[(k + i) % #sh + 1]
				if (k + i) % 2 == 0 then
					table.insert(cand, e)
					table.insert(cand, s)
				else
					table.insert(cand, s)
					table.insert(cand, e)
				end
			end
			for _, w in LAST_RESORT do
				table.insert(cand, w)
			end
			local the = string.sub(ab.name, 1, 4) == "The "
			local first = words(ab.name)[1] or ""
			local pick: string? = nil
			for _, w in cand do
				-- ("Sundering Rending Claw" stutters too: not two -ing words in a row)
				local twoIng = string.sub(string.lower(w), -3) == "ing" and string.sub(first, -3) == "ing"
				if not clashes(w, ab.name) and not twoIng then
					local name = if the then "The " .. w .. " " .. string.sub(ab.name, 5) else w .. " " .. ab.name
					if not taken[string.lower(name)] then
						pick = name
						break
					end
				end
			end
			if not pick then
				local n = 2
				local made: string = ab.name .. " Awakened"
				while taken[string.lower(made)] do
					made = ab.name .. " Awakened " .. n
					n += 1
				end
				pick = made
			end
			local name: string = pick or ab.name
			taken[string.lower(name)] = true
			evolvedNames[ab.id] = name
		end
	end
end
function Progression.evolvedName(id: string): string?
	return evolvedNames[id]
end
Progression.handNamed = EVOLVED

-- ══ a move, as one Hunter casts it ═════════════════════════════════════════
local GEOM = { "range", "radius", "width", "splash", "jump" }
local LASTING = { zone = true, shield = true, buff = true, taunt = true, construct = true }
local function listHas(v: any, x: any): boolean
	if type(v) == "table" then
		return table.find(v, x) ~= nil
	end
	return v == x
end
local function matches(m: any, v: any, class: string?): boolean
	if m == nil then
		return true
	end
	if m.kind and not listHas(m.kind, v.kind) then
		return false
	end
	if m.shape and not listHas(m.shape, v.shape) then
		return false
	end
	if m.element and not listHas(m.element, v.element) then
		return false
	end
	if m.slot and not listHas(m.slot, v.slot) then
		return false
	end
	if m.own and v.class ~= class then
		return false
	end
	if m.has and v[m.has] == nil then
		return false
	end
	if m.lacks and v[m.lacks] ~= nil then
		return false
	end
	return true
end
local function round(x: number, places: number): number
	local f = 10 ^ places
	return math.floor(x * f + 0.5) / f
end
-- the awakened form of a move (mastery V): its own name, a new mode of it, half again as big,
-- longer, with more of it and far stronger (MASTERY.power[5])
local evolvedCache: { [string]: any } = {}
function Progression.evolved(ab: any): any
	local hit = evolvedCache[ab.id]
	if hit then
		return hit
	end
	local M = Progression.MASTERY
	local v = table.clone(ab)
	v.evolved = true
	v.baseName = ab.name
	v.name = evolvedNames[ab.id] or (ab.name .. " Awakened")
	for _, key in GEOM do
		if type(v[key]) == "number" then
			v[key] = round(v[key] * M.size, 1)
		end
	end
	if type(v.duration) == "number" and (LASTING[v.kind] or v.kind == "heal") then
		v.duration = round(v.duration * M.duration, 2)
	end
	if v.shape == "volley" and type(v.count) == "number" then
		v.count += M.extra * 2
	elseif v.kind == "chain" and type(v.chains) == "number" then
		v.chains += M.extra
	elseif v.kind == "strike" and type(v.hits) == "number" then
		v.hits += M.extra
	end
	if type(v.stun) == "number" then
		v.stun = round(v.stun * M.stun, 2)
	end
	if type(v.slow) == "number" then
		-- (slow is the share of speed kept: an awakened slow keeps less)
		v.slow = round(math.max(0.2, v.slow * M.slow), 2)
	end
	if type(v.splash) == "number" then
		v.splash = round(v.splash * M.size, 1)
	end
	if type(v.construct) == "table" then
		v.construct = table.clone(v.construct)
		v.construct.reach = round((v.construct.reach or 7) * 1.35, 1)
		v.construct.speed = round((v.construct.speed or 16) * 1.25, 1)
	end
	v.awakenedMode = true
	evolvedCache[ab.id] = v
	return v
end

local EMPTY_B: any = nil
-- move: Abilities' own. B, mods: Progression.bonuses' (nil: none). rank: its mastery rank.
-- Returns a new table: the move as cast (never changes the move it was given).
function Progression.effective(ab: any, B: any?, mods: { any }?, rank: number?, class: string?): any
	if EMPTY_B == nil then
		EMPTY_B = Progression.bonuses({}, "none")
	end
	local b = B or EMPTY_B
	local M = Progression.MASTERY
	local r = math.clamp(math.floor(rank or 1), 1, M.ranks)
	local v = table.clone(if r >= M.awaken then Progression.evolved(ab) else ab)
	v.rank = r
	-- (mastery III: it learns something its kind lacked, Hunter/SkillKit.TWISTS)
	if r >= Abilities.SkillKit.TWIST_AT then
		Abilities.SkillKit.twist(v, r, Abilities.SLOT_BASE[v.slot].mult * Abilities.TIER.power[math.clamp(v.tier, 1, 6)])
	end
	-- what the stars change about how it works
	local list: { any } = mods or {}
	for _, m in list do
		if matches(m.match, v, class) then
			for key, f in m.mul or {} do
				if type(v[key]) == "number" then
					v[key] = round(v[key] * f, 2)
				end
			end
			for key, n in m.add or {} do
				if type(v[key]) == "number" then
					v[key] = round(v[key] + n, 2)
				end
			end
			for key, value in m.default or {} do
				if v[key] == nil then
					v[key] = value
				end
			end
			if m.burst and (v.mult or 0) <= 0 then
				local S = Abilities.SLOT_BASE[v.slot]
				v.mult = round(S.mult * Abilities.TIER.power[math.clamp(v.tier, 1, 6)] * m.burst, 2)
			end
			if m.construct and type(v.construct) == "table" then
				v.construct = table.clone(v.construct)
				for key, f in m.construct do
					if type(v.construct[key]) == "number" then
						v.construct[key] = round(v.construct[key] * f, 1)
					end
				end
			end
		end
	end
	-- the numbers
	local power = M.power[r]
	local dm = 1 + b.dmg + (b.dmgKind[v.kind] or 0) + (b.dmgElement[v.element] or 0) + (b.dmgSlot[v.slot] or 0)
	if class and v.class == class then
		dm += b.dmgOwn
	end
	if v.technique then
		dm += b.dmgTech
	end
	-- (a number whose factor comes to exactly 1 is left as it was: a Hunter with nothing charted,
	-- no mastery and no title casts every move exactly as Hunter/Abilities wrote it)
	dm = math.max(0.25, dm)
	local hit = dm * power
	-- (for the one damage model, Hunter/Scaling: the move's own numbers, and what was charted and
	-- mastered as shares, so the server can add them where they belong instead of multiplying)
	v.raw, v.rawBurn = v.mult, v.burn
	v.train, v.mast = dm - 1, power - 1
	if (v.mult or 0) > 0 and hit ~= 1 then
		v.mult = round(v.mult * hit, 4)
	end
	if type(v.burn) == "number" then
		local f = math.max(0.25, 1 + b.burn + (b.dmgElement[v.element] or 0)) * power
		if f ~= 1 then
			v.burn = round(v.burn * f, 4)
		end
	end
	local costF = math.clamp(1 - b.cost - (b.costSlot[v.slot] or 0), 0.5, 1.6)
	if costF ~= 1 then
		v.mana = math.max(1, math.floor(v.mana * costF + 0.5))
	end
	local cdF = math.clamp(1 - b.cd - (b.cdSlot[v.slot] or 0) - (b.cdKind[v.kind] or 0), 0.5, 1.6) * M.cd[r]
	if cdF ~= 1 then
		v.cd = round(v.cd * cdF, 2)
	end
	if type(v.heal) == "number" then
		local f = math.max(0.25, 1 + b.heal) * power
		if f ~= 1 then
			v.heal = math.min(1, round(v.heal * f, 3))
		end
	end
	if type(v.guard) == "number" then
		-- guard is the share of a blow still taken: what it turns aside grows
		local f = math.max(0.25, 1 + b.guard) * (1 + (power - 1) * 0.5)
		if f ~= 1 then
			v.guard = round(1 - math.min(0.8, (1 - v.guard) * f), 3)
		end
		if v.kind == "shield" and type(v.duration) == "number" and b.guardTime ~= 0 then
			v.duration = round(v.duration * math.max(0.5, 1 + b.guardTime), 2)
		end
	end
	local auraF = math.max(0.25, 1 + b.buff) * power
	if type(v.buff) == "table" and type(v.buff.dmg) == "number" and auraF ~= 1 then
		v.buff = { dmg = round(1 + (v.buff.dmg - 1) * auraF, 3), speed = v.buff.speed }
	end
	local curseF = math.max(0.25, 1 + b.curse) * power
	if type(v.expose) == "number" and curseF ~= 1 then
		v.expose = round(1 + (v.expose - 1) * curseF, 3)
	end
	if type(v.weaken) == "number" and curseF ~= 1 then
		v.weaken = round(math.max(0.3, 1 - (1 - v.weaken) * curseF), 3)
	end
	return v
end

-- ══ 4. TITLES ══════════════════════════════════════════════════════════════
--[[ { id, name, how it's earned, need = { fact = at least }, bonus (worn), points (1) }.
	FACTS a title can wait on. From the record: kills, k1..k6 (kills by the monster's rank),
	bosses, assists, helped, civHelped (helped as an unawakened civilian), crystals, caches,
	casts, gates (Gates cleared from the inside), clears (Gates stood by to the end), breaks
	(Dungeon Breaks held), reds, responds, downs; and the city events' (server/HunterLive/
	Events): events, worldBosses, wbossTop (the most damage on one), escorted, sealed, patrols.
	Worked out: level, stars, keystones, fullChart, awakened, barAwakened, techs, ranksSlain.
	From the life being lived: lifeRank (1..6), lifeAge, lifeRaids, lifeRed, lifeDouble,
	lifeSaved, lifeY10, lifeY20 (the licence's years, 1 or 0), lifeMentors, lifeSchools, lowVet.
	The open world: queensbane, firstlight, lullaby, crownbreaker (first place in an arc that was won), uncounted (the Weigher), paidInFull (the Auditor), gaEnded, gaFreed, gaThird (the one that got away), huntTop3,
	redClears, doubleClears (walked Gates), warWins (guild wars), assocTier (1..6, the life's
	standing with the Association), upTier (0..3, the highest class upgrade on the record). ]]
Progression.TITLES = {
	-- monsters
	{ id = "first_strike", name = "Opening Strike", how = "Put down your first monster in the city.", need = { kills = 1 }, bonus = { dmg = 0.01 } },
	{ id = "kills_25", name = "Cordon Hand", how = "Put down 25 monsters.", need = { kills = 25 }, bonus = { attack = 0.03 } },
	{ id = "kills_100", name = "Century", how = "Put down 100 monsters.", need = { kills = 100 }, bonus = { dmg = 0.02 } },
	{ id = "kills_500", name = "Break-Ender", how = "Put down 500 monsters.", need = { kills = 500 }, bonus = { dmg = 0.03 } },
	{ id = "kills_1000", name = "The Thousand", how = "Put down 1,000 monsters.", need = { kills = 1000 }, bonus = { dmg = 0.04 } },
	{ id = "kills_5000", name = "Stormwall", how = "Put down 5,000 monsters.", need = { kills = 5000 }, bonus = { dmg = 0.05, tough = 0.02 }, points = 2 },
	{ id = "slay_c", name = "Proven", how = "Put down a C-rank monster.", need = { k3 = 1 }, bonus = { dmg = 0.015 } },
	{ id = "slay_b", name = "Giant's Bane", how = "Put down a B-rank monster.", need = { k4 = 1 }, bonus = { dmg = 0.02 } },
	{ id = "slay_a", name = "Calamity's Answer", how = "Put down an A-rank monster.", need = { k5 = 1 }, bonus = { dmg = 0.03 } },
	{ id = "slay_s", name = "S-Rank Slayer", how = "Put down an S-rank monster.", need = { k6 = 1 }, bonus = { dmg = 0.04 } },
	{ id = "slay_s10", name = "Calamity's End", how = "Put down ten S-rank monsters.", need = { k6 = 10 }, bonus = { dmg = 0.05, health = 0.03 }, points = 2 },
	{ id = "every_rank", name = "Rank and File", how = "Put down a monster of every rank, E to S.", need = { ranksSlain = 6 }, bonus = { dmg = 0.02, xp = 0.02 } },
	{ id = "assists_50", name = "Good Company", how = "Help bring down 50 monsters somebody else finished.", need = { assists = 50 }, bonus = { xp = 0.03 } },
	-- people
	{ id = "help_1", name = "Good Neighbor", how = "Get a frozen bystander moving.", need = { helped = 1 }, bonus = { speed = 0.01 } },
	{ id = "help_25", name = "Steady Voice", how = "Get 25 frozen bystanders moving.", need = { helped = 25 }, bonus = { speed = 0.02 } },
	{ id = "help_100", name = "Shepherd", how = "Get 100 frozen bystanders moving.", need = { helped = 100 }, bonus = { speed = 0.03, tough = 0.02 } },
	{ id = "help_500", name = "Everybody Home", how = "Get 500 frozen bystanders moving.", need = { helped = 500 }, bonus = { speed = 0.04, tough = 0.03 }, points = 2 },
	{ id = "civilian", name = "No License Needed", how = "Get ten bystanders moving as an unawakened civilian.", need = { civHelped = 10 }, bonus = { speed = 0.03, health = 0.03 } },
	-- crystals
	{ id = "crystals_10", name = "Crystal Picker", how = "Collect 10 mana crystals.", need = { crystals = 10 }, bonus = { crystal = 0.05 } },
	{ id = "crystals_100", name = "Seam Finder", how = "Collect 100 mana crystals.", need = { crystals = 100 }, bonus = { crystal = 0.10 } },
	{ id = "crystals_1000", name = "Mother Lode", how = "Collect 1,000 mana crystals.", need = { crystals = 1000 }, bonus = { crystal = 0.20 }, points = 2 },
	{ id = "cache_1", name = "Lucky Find", how = "Open a weapon cache a monster was carrying.", need = { caches = 1 }, bonus = { crystal = 0.03 } },
	{ id = "cache_25", name = "Quartermaster", how = "Open 25 weapon caches.", need = { caches = 25 }, bonus = { crystal = 0.08, attack = 0.03 } },
	-- Gates
	{ id = "watch_1", name = "Witness", how = "Stand by a Gate until the raid closes it.", need = { clears = 1 }, bonus = { xp = 0.01 } },
	{ id = "watch_50", name = "Regular at the Tape", how = "Stand by 50 Gates to the end.", need = { clears = 50 }, bonus = { xp = 0.03 } },
	{ id = "watch_300", name = "Gatewatcher", how = "Stand by 300 Gates to the end.", need = { clears = 300 }, bonus = { xp = 0.05 } },
	{ id = "break_1", name = "Held the Street", how = "Fight in a Dungeon Break that is put down.", need = { breaks = 1 }, bonus = { tough = 0.02 } },
	{ id = "break_10", name = "Breakwall", how = "Fight in 10 Dungeon Breaks that are put down.", need = { breaks = 10 }, bonus = { tough = 0.03 } },
	{ id = "break_50", name = "The Line", how = "Fight in 50 Dungeon Breaks that are put down.", need = { breaks = 50 }, bonus = { tough = 0.05 }, points = 2 },
	{ id = "gate_1", name = "Through the Gate", how = "Walk into a Gate and see it cleared from the inside.", need = { gates = 1 }, bonus = { dmg = 0.01, tough = 0.01 } },
	{ id = "gate_10", name = "Raid Regular", how = "Clear 10 Gates from the inside.", need = { gates = 10 }, bonus = { dmg = 0.02, tough = 0.01 } },
	{ id = "gate_50", name = "Fifty Doors", how = "Clear 50 Gates from the inside.", need = { gates = 50 }, bonus = { dmg = 0.03, tough = 0.02 }, points = 2 },
	{ id = "boss_1", name = "Head of the Room", how = "Put down a Gate's boss.", need = { bosses = 1 }, bonus = { dmg = 0.015, crit = 0.01 } },
	{ id = "red_1", name = "Red Sky", how = "Stand by a Red Gate until it opens again.", need = { reds = 1 }, bonus = { tough = 0.02, dmg = 0.01 } },
	{ id = "respond_10", name = "First on Scene", how = "Answer 10 incidents in the city.", need = { responds = 10 }, bonus = { speed = 0.02, xp = 0.01 } },
	{ id = "downs_10", name = "Gets Back Up", how = "Be brought down in the city 10 times, and come back.", need = { downs = 10 }, bonus = { health = 0.04 } },
	-- city events (server/HunterLive/Events: breaks in waves, world bosses, Gate storms...)
	{ id = "events_1", name = "Answered the Call", how = "Take part in a city event.", need = { events = 1 }, bonus = { xp = 0.01 } },
	{ id = "events_25", name = "Always There", how = "Take part in 25 city events.", need = { events = 25 }, bonus = { xp = 0.03, tough = 0.01 } },
	{ id = "wboss_1", name = "Colossus Breaker", how = "Help bring down a world boss.", need = { worldBosses = 1 }, bonus = { dmg = 0.02 } },
	{ id = "wboss_10", name = "Skyline Guardian", how = "Help bring down 10 world bosses.", need = { worldBosses = 10 }, bonus = { dmg = 0.03, tough = 0.02 }, points = 2 },
	{ id = "wboss_top", name = "Tip of the Spear", how = "Deal the most damage to a world boss.", need = { wbossTop = 1 }, bonus = { dmg = 0.02, crit = 0.01 } },
	{ id = "escort_10", name = "Safe Passage", how = "Lead 10 civilians out of Dungeon Breaks to a shelter.", need = { escorted = 10 }, bonus = { speed = 0.02, tough = 0.01 } },
	{ id = "sealed_10", name = "Stormbreaker", how = "Seal 10 Gates in Gate storms.", need = { sealed = 10 }, bonus = { cd = 0.02 } },
	{ id = "patrol_10", name = "On the Beat", how = "Walk 10 of the Association's patrols to the end.", need = { patrols = 10 }, bonus = { speed = 0.02 } },
	-- moves
	{ id = "cast_100", name = "Practiced", how = "Use moves 100 times in fights.", need = { casts = 100 }, bonus = { cd = 0.01 } },
	{ id = "cast_2000", name = "Fluent", how = "Use moves 2,000 times in fights.", need = { casts = 2000 }, bonus = { cd = 0.02 } },
	{ id = "awaken_1", name = "Awakened Art", how = "Bring one move to mastery V.", need = { awakened = 1 }, bonus = { mastery = 0.05 } },
	{ id = "awaken_5", name = "Five Forms", how = "Bring five moves to mastery V.", need = { awakened = 5 }, bonus = { mastery = 0.08 } },
	{ id = "awaken_20", name = "Arsenal", how = "Bring twenty moves to mastery V.", need = { awakened = 20 }, bonus = { mastery = 0.10, dmg = 0.01 } },
	{ id = "awaken_50", name = "Living Manual", how = "Bring fifty moves to mastery V.", need = { awakened = 50 }, bonus = { mastery = 0.15, dmg = 0.02 }, points = 2 },
	{ id = "bar_5", name = "Full Hand", how = "Walk the city with five awakened moves on your bar.", need = { barAwakened = 5 }, bonus = { cd = 0.02, dmg = 0.01 } },
	-- the licence
	{ id = "level_10", name = "Licensed Regular", how = "Reach Hunter Level 10.", need = { level = 10 }, bonus = { mana = 0.02 } },
	{ id = "level_25", name = "Seasoned", how = "Reach Hunter Level 25.", need = { level = 25 }, bonus = { mana = 0.03 } },
	{ id = "level_50", name = "Veteran of the Tape", how = "Reach Hunter Level 50.", need = { level = 50 }, bonus = { mana = 0.04, regen = 0.04 } },
	{ id = "level_75", name = "Old Guard", how = "Reach Hunter Level 75.", need = { level = 75 }, bonus = { mana = 0.05, regen = 0.05 } },
	{ id = "level_100", name = "Hundredth Renewal", how = "Reach Hunter Level 100.", need = { level = 100 }, bonus = { mana = 0.06, regen = 0.06, dmg = 0.02 }, points = 2 },
	-- the sky
	{ id = "stars_10", name = "Stargazer", how = "Chart 10 stars.", need = { stars = 10 }, bonus = { regen = 0.03 } },
	{ id = "stars_60", name = "Cartographer", how = "Chart 60 stars on one class's sky.", need = { stars = 60 }, bonus = { regen = 0.05, mana = 0.02 } },
	{ id = "keystone_1", name = "Keystone", how = "Chart a keystone.", need = { keystones = 1 }, bonus = { cost = 0.02 } },
	{ id = "full_chart", name = "A Sky Complete", how = "Chart every star of one class's constellation.", need = { fullChart = 1 }, bonus = { dmg = 0.02, tough = 0.02 }, points = 2 },
	-- techniques (found across all your lives)
	{ id = "tech_1", name = "Taught, Not Bought", how = "Learn a technique.", need = { techs = 1 }, bonus = { dmgTech = 0.03 } },
	{ id = "tech_10", name = "Many Teachers", how = "Learn 10 different techniques, across your lives.", need = { techs = 10 }, bonus = { dmgTech = 0.05 } },
	{ id = "tech_30", name = "Walking Library", how = "Learn 30 different techniques, across your lives.", need = { techs = 30 }, bonus = { dmgTech = 0.08 } },
	{ id = "tech_60", name = "Nothing Left to Learn", how = "Learn 60 different techniques, across your lives.", need = { techs = 60 }, bonus = { dmgTech = 0.12 }, points = 2 },
	-- the life
	{ id = "life_s", name = "One of the Few", how = "Walk the city in a life that awakened at S-rank.", need = { lifeRank = 6 }, bonus = { dmg = 0.02, mana = 0.02 } },
	{ id = "life_low_vet", name = "The Long E", how = "Walk the city as an E-rank with ten years on the license.", need = { lowVet = 1 }, bonus = { tough = 0.03, xp = 0.03 } },
	{ id = "life_red", name = "Red Gate Survivor", how = "Walk the city in a life that came out of a Red Gate.", need = { lifeRed = 1 }, bonus = { tough = 0.03 } },
	{ id = "life_double", name = "Twice Through", how = "Walk the city in a life that came out of a Double Dungeon.", need = { lifeDouble = 1 }, bonus = { tough = 0.02, dmg = 0.02 } },
	{ id = "life_raids_10", name = "Raider", how = "Walk the city in a life with 10 raids behind it.", need = { lifeRaids = 10 }, bonus = { attack = 0.03 } },
	{ id = "life_raids_40", name = "Raid Captain", how = "Walk the city in a life with 40 raids behind it.", need = { lifeRaids = 40 }, bonus = { attack = 0.05, dmg = 0.01 } },
	{ id = "life_saved_5", name = "Lifesaver", how = "Walk the city in a life that has saved people at five incidents.", need = { lifeSaved = 5 }, bonus = { heal = 0.05, speed = 0.02 } },
	{ id = "life_y20", name = "Twenty Years", how = "Walk the city in a life with twenty years on the license.", need = { lifeY20 = 1 }, bonus = { tough = 0.02, cd = 0.02 } },
	{ id = "life_old", name = "Still Here", how = "Walk the city as a Hunter of sixty or more.", need = { lifeAge = 60, lifeRank = 1 }, bonus = { tough = 0.03, heal = 0.03 } },
	{ id = "life_mentors", name = "Three Teachers", how = "Walk the city in a life taught by all three retired Hunters.", need = { lifeMentors = 3 }, bonus = { dmgTech = 0.06, xp = 0.02 } },
	{ id = "life_schools", name = "Well Traveled", how = "Walk the city in a life that trained at three schools abroad.", need = { lifeSchools = 3 }, bonus = { dmgTech = 0.06, speed = 0.02 } },

	-- ── the long road (the endgame: the user's "titles reworked, more titles, clear bonuses,
	-- how to earn them shown") ──
	-- the licence, past the old cap
	{ id = "level_150", name = "Past the Old Line", how = "Reach Hunter Level 150.", need = { level = 150 }, bonus = { mana = 0.03, dmg = 0.01 }, group = "level" },
	{ id = "level_200", name = "Double Century", how = "Reach Hunter Level 200.", need = { level = 200 }, bonus = { dmg = 0.02, regen = 0.03 }, group = "level" },
	{ id = "level_300", name = "Three Hundred Stamps", how = "Reach Hunter Level 300.", need = { level = 300 }, bonus = { dmg = 0.02, tough = 0.01 }, group = "level" },
	{ id = "level_400", name = "Deep License", how = "Reach Hunter Level 400.", need = { level = 400 }, bonus = { health = 0.04, tough = 0.01 }, group = "level" },
	{ id = "level_500", name = "Halfway to a Thousand", how = "Reach Hunter Level 500.", need = { level = 500 }, bonus = { dmg = 0.03, mana = 0.03 }, points = 2, group = "level" },
	{ id = "level_600", name = "Six Hundred Strong", how = "Reach Hunter Level 600.", need = { level = 600 }, bonus = { cd = 0.02, dmg = 0.02 }, group = "level" },
	{ id = "level_700", name = "Seventh Hundred", how = "Reach Hunter Level 700.", need = { level = 700 }, bonus = { tough = 0.03, health = 0.03 }, group = "level" },
	{ id = "level_800", name = "Eight Hundred Doors", how = "Reach Hunter Level 800.", need = { level = 800 }, bonus = { dmg = 0.03, health = 0.03 }, group = "level" },
	{ id = "level_900", name = "The Ninth Hundred", how = "Reach Hunter Level 900.", need = { level = 900 }, bonus = { dmg = 0.04, mana = 0.04 }, points = 2, group = "level" },
	{ id = "level_1000", name = "A Thousand Renewals", how = "Reach Hunter Level 1,000, the very top.", need = { level = 1000 }, bonus = { dmg = 0.05, tough = 0.03, mana = 0.05 }, points = 3, group = "level" },
	{ id = "ceiling", name = "Head Against the Sky", how = "Reach the level ceiling of your rank.", need = { atCeiling = 1 }, bonus = { xp = 0.05 }, group = "level" },
	-- mastery, past the awakening
	{ id = "mastered_1", name = "Past Awakening", how = "Bring one move to mastery X.", need = { mastered = 1 }, bonus = { mastery = 0.05, dmg = 0.01 }, group = "moves" },
	{ id = "mastered_10", name = "Ten Perfect Forms", how = "Bring ten moves to mastery X.", need = { mastered = 10 }, bonus = { dmg = 0.03, mastery = 0.05 }, points = 2, group = "moves" },
	{ id = "awaken_100", name = "Hundred Forms", how = "Bring 100 moves to mastery V.", need = { awakened = 100 }, bonus = { mastery = 0.15, dmg = 0.03 }, points = 2, group = "moves" },
	{ id = "ults_10", name = "Big Finish", how = "Use your ultimate (G) 10 times in fights.", need = { ults = 10 }, bonus = { dmgSlot = { G = 0.05 } }, group = "moves" },
	{ id = "ults_100", name = "Showstopper", how = "Use your ultimate (G) 100 times in fights.", need = { ults = 100 }, bonus = { dmgSlot = { G = 0.08 }, cdSlot = { G = 0.03 } }, group = "moves" },
	{ id = "ults_500", name = "Grand Finale", how = "Use your ultimate (G) 500 times in fights.", need = { ults = 500 }, bonus = { dmgSlot = { G = 0.12 }, cdSlot = { G = 0.05 } }, points = 2, group = "moves" },
	{ id = "cast_10000", name = "Second Nature", how = "Use moves 10,000 times in fights.", need = { casts = 10000 }, bonus = { cd = 0.03, cost = 0.02 }, points = 2, group = "moves" },
	-- the ascendant stars
	{ id = "asc_1", name = "First Ascent", how = "Raise an ascendant star (from Hunter Level 100).", need = { ascRanks = 1 }, bonus = { regen = 0.03 }, group = "sky" },
	{ id = "asc_25", name = "Climbing", how = "Raise ascendant stars 25 ranks in all.", need = { ascRanks = 25 }, bonus = { mana = 0.04 }, group = "sky" },
	{ id = "asc_100", name = "High Ascent", how = "Raise ascendant stars 100 ranks in all.", need = { ascRanks = 100 }, bonus = { dmg = 0.03, tough = 0.02 }, points = 2, group = "sky" },
	{ id = "asc_200", name = "Summit", how = "Raise ascendant stars 200 ranks in all.", need = { ascRanks = 200 }, bonus = { dmg = 0.05 }, points = 2, group = "sky" },
	{ id = "stars_100", name = "Star Charter", how = "Chart 100 stars.", need = { stars = 100 }, bonus = { regen = 0.06, mana = 0.03 }, group = "sky" },
	-- bosses
	{ id = "boss_10", name = "Room Clearer", how = "Put down 10 Gate bosses.", need = { bosses = 10 }, bonus = { dmg = 0.02, crit = 0.005 }, group = "bosses" },
	{ id = "boss_50", name = "Boss Breaker", how = "Put down 50 Gate bosses.", need = { bosses = 50 }, bonus = { dmg = 0.03, crit = 0.01 }, group = "bosses" },
	{ id = "boss_200", name = "Doom of Bosses", how = "Put down 200 Gate bosses.", need = { bosses = 200 }, bonus = { dmg = 0.05, crit = 0.01 }, points = 2, group = "bosses" },
	{ id = "ench_1", name = "Spellbreaker", how = "Put down an enchanted boss (it glows, and drops rarer things).", need = { enchanted = 1 }, bonus = { crystal = 0.1 }, group = "bosses" },
	{ id = "ench_10", name = "Enchanted Hunt", how = "Put down 10 enchanted bosses.", need = { enchanted = 10 }, bonus = { crystal = 0.15, dmg = 0.02 }, group = "bosses" },
	{ id = "raid_1", name = "Raid Breaker", how = "Help bring down a raid boss (too strong to face alone).", need = { raidBosses = 1 }, bonus = { dmg = 0.02, tough = 0.02 }, group = "bosses" },
	{ id = "raid_10", name = "Raid Legend", how = "Help bring down 10 raid bosses.", need = { raidBosses = 10 }, bonus = { dmg = 0.04, tough = 0.03 }, points = 2, group = "bosses" },
	{ id = "wboss_25", name = "Skyline Legend", how = "Help bring down 25 world bosses.", need = { worldBosses = 25 }, bonus = { dmg = 0.04, tough = 0.03 }, points = 2, group = "bosses" },
	{ id = "double_boss", name = "Both Floors", how = "Put down a boss on both floors of a Double Dungeon.", need = { doubleBosses = 2 }, bonus = { tough = 0.03, dmg = 0.02 }, group = "bosses" },
	-- the long fight
	{ id = "kills_10000", name = "Ten Thousand", how = "Put down 10,000 monsters.", need = { kills = 10000 }, bonus = { dmg = 0.06, tough = 0.02 }, points = 2, group = "monsters" },
	{ id = "kills_50000", name = "Endless Line", how = "Put down 50,000 monsters.", need = { kills = 50000 }, bonus = { dmg = 0.08, tough = 0.03 }, points = 3, group = "monsters" },
	{ id = "gate_200", name = "Two Hundred Doors", how = "Clear 200 Gates from the inside.", need = { gates = 200 }, bonus = { dmg = 0.04, tough = 0.03 }, points = 2, group = "gates" },
	{ id = "gate_1000", name = "Thousand Doors", how = "Clear 1,000 Gates from the inside.", need = { gates = 1000 }, bonus = { dmg = 0.06, tough = 0.04 }, points = 3, group = "gates" },
	{ id = "revive_5", name = "Back on Your Feet", how = "Help 5 Hunters back up in Gates.", need = { revives = 5 }, bonus = { heal = 0.05 }, group = "people" },
	{ id = "revive_25", name = "Never Left Behind", how = "Help 25 Hunters back up in Gates.", need = { revives = 25 }, bonus = { heal = 0.08, tough = 0.02 }, group = "people" },
	-- the life (Rank Day and after)
	{ id = "life_a", name = "Local Hero", how = "Walk the city in a life ranked A on Rank Day.", need = { lifeRank = 5 }, bonus = { dmg = 0.015, mana = 0.015 }, group = "life" },
	{ id = "life_reassessed", name = "Read Again", how = "Walk the city in a life re-assessed to a higher rank.", need = { lifeReassessed = 1 }, bonus = { dmg = 0.02, xp = 0.02 }, group = "life" },
	{ id = "life_limit", name = "Limit Broken", how = "Walk the city as an S-rank with a stat past the limit.", need = { lifeLimit = 1 }, bonus = { health = 0.04, dmg = 0.02 }, group = "life" },
	{ id = "life_leveler", name = "The Leveler", how = "Walk the city as the Leveler: the life the orb could not read.", need = { lifeLeveler = 1 }, bonus = { xp = 0.1, dmg = 0.03, mastery = 0.05 }, points = 3, group = "life" },
	-- the open world's arcs, the Big Hunt and the stranger Gates (server/HunterLive/Arcs, Hunts, Dungeon)
	{ id = "queensbane", name = "Queensbane", how = "Come first on Saltwind Island when the Glasswing Queen falls.", need = { queensbane = 1 }, bonus = { dmg = 0.04, crit = 0.01 }, points = 2, group = "bosses" },
	{ id = "firstlight", name = "First Light", how = "Come first on Jeju when the Cinder Drake falls.", need = { firstlight = 1 }, bonus = { dmg = 0.04, tough = 0.01 }, points = 2, group = "bosses" },
	{ id = "lullaby", name = "Lullaby", how = "Come first on Kettlehorn when Old Bellows goes back to sleep.", need = { lullaby = 1 }, bonus = { dmg = 0.04, health = 0.02 }, points = 2, group = "bosses" },
	{ id = "crownbreaker", name = "Crownbreaker", how = "Come first in the defense of the city when the Old Crowns are driven back.", need = { crownbreaker = 1 }, bonus = { dmg = 0.03, tough = 0.03 }, points = 2, group = "bosses" },
	{ id = "uncounted", name = "Uncounted", how = "Bring down the Weigher in the folded exam center.", need = { uncounted = 1 }, bonus = { dmg = 0.04, tough = 0.02 }, points = 2, group = "bosses" },
	{ id = "nobodys_number", name = "Nobody's Number", how = "Bring down the Measure, behind the door with no handle.", need = { nobodysNumber = 1 }, bonus = { dmg = 0.05, tough = 0.04, mastery = 0.05 }, points = 3, group = "bosses" },
	{ id = "uncorrected", name = "Uncorrected", how = "Bring down something that has no record.", need = { uncorrected = 1 }, bonus = { dmg = 0.06, tough = 0.04, health = 0.04 }, points = 3, group = "bosses" },
	{ id = "known_above", name = "Known Above", how = "Be born after one of your lives sat down in the Measure's place.", need = { knownAbove = 1 }, bonus = { xp = 0.02 }, points = 1, group = "life" },
	{ id = "first_up", name = "First Up", how = "Win all five floors of the stair in the sky.", need = { firstUp = 1 }, bonus = { dmg = 0.04, mastery = 0.04 }, points = 2, group = "bosses" },
	{ id = "off_the_line", name = "Off The Line", how = "Bring down the Plumb Line in a finished world.", need = { offTheLine = 1 }, bonus = { dmg = 0.03, xp = 0.04 }, points = 2, group = "bosses" },
	{ id = "paid_in_full", name = "Paid In Full", how = "Bring down the Auditor in the Ledger Halls.", need = { paidInFull = 1 }, bonus = { dmg = 0.03, mastery = 0.04 }, points = 2, group = "bosses" },
	{ id = "ga_ended", name = "It Ends Here", how = "Finish the one that got away, in its den.", need = { gaEnded = 1 }, bonus = { dmg = 0.02 }, points = 1, group = "bosses" },
	{ id = "ga_freed", name = "Open Hand", how = "Beat the one that got away in its den, and let it go.", need = { gaFreed = 1 }, bonus = { health = 0.02 }, points = 1, group = "bosses" },
	{ id = "ga_third", name = "The Third Way", how = "Find out what the one that got away really wanted.", need = { gaThird = 1 }, bonus = { xp = 0.03 }, points = 1, group = "bosses" },
	{ id = "hunt_top3", name = "Hunt Podium", how = "Finish in the top three Hunters of a Big Hunt that was won.", need = { huntTop3 = 1 }, bonus = { dmg = 0.02, xp = 0.03 }, group = "bosses" },
	{ id = "red_clear_1", name = "Out of the Red", how = "Clear a Red Gate from the inside for the first time.", need = { redClears = 1 }, bonus = { tough = 0.03, dmg = 0.02 }, group = "gates" },
	{ id = "double_clear_1", name = "The Second Hall", how = "Walk out of a Double Dungeon for the first time.", need = { doubleClears = 1 }, bonus = { tough = 0.02, mana = 0.03 }, group = "gates" },
	-- the Association's standing (Games/BitLeveling/Association: one for each tier above the first)
	{ id = "assoc_2", name = "On the Books", how = "Reach Member standing with the Association.", need = { assocTier = 2 }, bonus = { xp = 0.01 }, group = "life" },
	{ id = "assoc_3", name = "Trusted Hand", how = "Reach Trusted Member standing with the Association.", need = { assocTier = 3 }, bonus = { xp = 0.02 }, group = "life" },
	{ id = "assoc_4", name = "Senior Hand", how = "Reach Senior Member standing with the Association.", need = { assocTier = 4 }, bonus = { xp = 0.02, crystal = 0.05 }, group = "life" },
	{ id = "assoc_5", name = "Honored Name", how = "Reach Honored Member standing with the Association.", need = { assocTier = 5 }, bonus = { xp = 0.03, crystal = 0.08 }, group = "life" },
	{ id = "assoc_6", name = "Pillar", how = "Reach the top standing with the Association: Pillar of the Association.", need = { assocTier = 6 }, bonus = { xp = 0.04, crystal = 0.1, tough = 0.02 }, points = 2, group = "life" },
	-- a guild war won (Games/BitLeveling/GuildWars)
	{ id = "war_win_1", name = "War Banner", how = "Win a guild war.", need = { warWins = 1 }, bonus = { dmg = 0.02, tough = 0.02 }, group = "life" },
	-- the class upgrades (Hunter/Ladder: the S+, SS+ and SSS+ trials)
	{ id = "up_1", name = "Ascended", how = "Clear the S+ Trial: your first class upgrade.", need = { upTier = 1 }, bonus = { dmg = 0.03, health = 0.02 }, points = 2, group = "level" },
	{ id = "up_2", name = "Sovereign", how = "Clear the SS+ Trial: your second class upgrade.", need = { upTier = 2 }, bonus = { dmg = 0.04, health = 0.03 }, points = 2, group = "level" },
	{ id = "up_3", name = "Crown of the Class", how = "Clear the SSS+ Trial: the last class upgrade.", need = { upTier = 3 }, bonus = { dmg = 0.06, health = 0.04 }, points = 3, group = "level" },
}
Progression.titleById = {} :: { [string]: any }
-- the titles page's groups, in order: { id, name }
Progression.TITLE_GROUPS = {
	{ "level", "Hunter Level" }, { "monsters", "Monsters" }, { "bosses", "Bosses" }, { "gates", "Gates" },
	{ "moves", "Moves" }, { "sky", "The Sky" }, { "people", "People" }, { "finds", "Finds" }, { "life", "The Life" },
}
for i, t in Progression.TITLES do
	t.order = i
	t.points = t.points or 1
	t.desc = table.concat(Progression.effectLines(t.bonus, nil), ". ") .. "."
	Progression.titleById[t.id] = t
	-- (the titles page groups them: what kind of deed earns each)
	if not t.group then
		local id = t.id
		t.group = if string.find(id, "^kills") or string.find(id, "^slay") or id == "every_rank" or id == "assists_50" or id == "first_strike" then "monsters"
			elseif string.find(id, "^help") or id == "civilian" or string.find(id, "^escort") then "people"
			elseif string.find(id, "^crystal") or string.find(id, "^cache") then "finds"
			elseif string.find(id, "^watch") or string.find(id, "^break") or string.find(id, "^gate") or id == "red_1" or id == "respond_10" or id == "downs_10" or string.find(id, "^patrol") or string.find(id, "^sealed") or string.find(id, "^events") then "gates"
			elseif string.find(id, "^wboss") or id == "boss_1" then "bosses"
			elseif string.find(id, "^cast") or string.find(id, "^awaken") or id == "bar_5" or string.find(id, "^tech") then "moves"
			elseif string.find(id, "^level") then "level"
			elseif string.find(id, "^stars") or id == "keystone_1" or id == "full_chart" then "sky"
			else "life"
	end
end

-- the facts a record gives by itself (the server adds the life's and the bar's)
function Progression.facts(state: any, classKey: string?): any
	local f: any = {}
	for key, v in state.stats or {} do
		f[key] = v
	end
	f.level = Progression.levelOf(state.xp or 0)
	local stars, keystones = 0, 0
	local function count(treeId: string): number
		local n = 0
		for _, id in (state.alloc and state.alloc[treeId]) or {} do
			local node = Progression.nodes[id]
			if node then
				n += 1
				if node.kind == "keystone" then
					keystones += 1
				end
			end
		end
		return n
	end
	stars = count("general")
	local best, full = 0, 0
	for _, class in Progression.CLASSES do
		local n = count(class)
		best = math.max(best, n)
		if n >= #Progression.trees[class].nodes then
			full = 1
		end
	end
	f.stars = stars + best
	f.keystones = keystones
	f.fullChart = full
	local awakened = 0
	for _, pts_ in state.mastery or {} do
		if Progression.masteryRank(pts_) >= Progression.MASTERY.awaken then
			awakened += 1
		end
	end
	f.awakened = awakened
	local mastered = 0
	for _, pts_ in state.mastery or {} do
		if Progression.masteryRank(pts_) >= Progression.MASTERY.ranks then
			mastered += 1
		end
	end
	f.mastered = mastered
	local asc = 0
	for id, rank in state.asc or {} do
		if Progression.ascendant[id] then
			asc += math.clamp(math.floor(tonumber(rank) or 0), 0, Progression.ASC_RANKS)
		end
	end
	f.ascRanks = asc
	local techs = 0
	for _ in state.seen or {} do
		techs += 1
	end
	f.techs = techs
	local ranks = 0
	for r = 1, 6 do
		if (f["k" .. r] or 0) > 0 then
			ranks += 1
		end
	end
	f.ranksSlain = ranks
	-- (the highest class upgrade any class of this record holds: Hunter/Ladder)
	local up = 0
	for _, t in (if type(state.up) == "table" then state.up else {}) do
		up = math.max(up, math.clamp(math.floor(tonumber(t) or 0), 0, 3))
	end
	f.upTier = up
	local _ = classKey
	return f
end
function Progression.titleMet(title: any, facts: any): boolean
	for key, min in title.need do
		if (facts[key] or 0) < min then
			return false
		end
	end
	return true
end
-- the titles these facts have earned that the record doesn't have yet (it is given them): { id }
function Progression.earnTitles(state: any, facts: any, now: number?): { string }
	local out = {}
	state.titles = state.titles or {}
	for _, t in Progression.TITLES do
		if not state.titles[t.id] and Progression.titleMet(t, facts) then
			state.titles[t.id] = now or 1
			table.insert(out, t.id)
		end
	end
	return out
end
-- how far along a title is: have, need (its first fact, or the furthest behind)
function Progression.titleProgress(title: any, facts: any): (number, number)
	local worstHave, worstNeed, worst = 0, 1, math.huge
	for key, min in title.need do
		local have = math.min(facts[key] or 0, min)
		local share = have / math.max(1, min)
		if share < worst then
			worst, worstHave, worstNeed = share, have, min
		end
	end
	return worstHave, worstNeed
end

-- ══ the problems with all of it (tests/progression_check; an empty list means it's sound) ══
function Progression.problems(): { string }
	local out = {}
	-- levels
	for L = 2, Progression.MAX_LEVEL - 1 do
		if not (NEED[L] > NEED[L - 1]) then
			table.insert(out, "level " .. L .. " doesn't need more XP than the one before")
		end
	end
	-- the sky
	local total = 0
	local where: { any } = {}
	for _, treeId in Progression.TREE_ORDER do
		local tree = Progression.trees[treeId]
		local counts = { small = 0, notable = 0, keystone = 0 }
		for _, id in tree.nodes do
			local node = Progression.nodes[id]
			counts[node.kind] += 1
			total += 1
			table.insert(where, node)
			if #node.links == 0 then
				table.insert(out, id .. ": a star with no links")
			end
			for _, other in node.links do
				local o = Progression.nodes[other]
				if not o or o.tree ~= treeId then
					table.insert(out, id .. ": linked outside its constellation")
				elseif not table.find(o.links, id) then
					table.insert(out, id .. ": a one-way link")
				end
			end
			if #Progression.effectLines(node.effect, node.mods) == 0 then
				table.insert(out, id .. " (" .. node.name .. "): does nothing")
			end
		end
		-- every star can be reached from the first
		local seen, queue = { [tree.root] = true }, { tree.root }
		while #queue > 0 do
			local id = table.remove(queue) :: string
			for _, other in Progression.nodes[id].links do
				if not seen[other] then
					seen[other] = true
					table.insert(queue, other)
				end
			end
		end
		for _, id in tree.nodes do
			if not seen[id] then
				table.insert(out, id .. ": can't be reached from the constellation's first star")
			end
		end
		if treeId ~= "general" then
			if #tree.nodes < 30 then
				table.insert(out, treeId .. ": fewer than 30 stars")
			end
			if counts.keystone < 2 or counts.notable < 6 then
				table.insert(out, treeId .. ": needs keystones and notable stars")
			end
		end
		-- a keystone is at a far end: one link only, or the furthest reach of its arm
		for _, id in tree.nodes do
			local node = Progression.nodes[id]
			-- (a subclass's keystone opens its three branches, and a tier's crown is where they
			-- meet: both are joined on purpose)
			-- (and the owner's Studio arms, "Weapon rhythm" and "Spell focus", grow on from the
			-- outermost star of each sky, which is a keystone: those two links don't count)
			local joined = 0
			for _, o in node.links do
				if not string.find(o, "_extra_", 1, true) then
					joined += 1
				end
			end
			if node.kind == "keystone" and joined > 2 and not node.subclass and not node.crown then
				table.insert(out, id .. " (" .. node.name .. "): a keystone in the middle of things")
			end
		end
	end
	if total < 200 then
		table.insert(out, "fewer than 200 stars in the sky")
	end
	-- no two stars on top of each other
	for i = 1, #where do
		for j = i + 1, #where do
			local a, b = where[i], where[j]
			local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
			if d < 1.05 then
				table.insert(out, string.format("%s and %s are %.2f apart", a.id, b.id, d))
			end
		end
	end
	-- names
	local seenNames = {}
	for _, ab in Abilities.list do
		seenNames[string.lower(ab.name)] = ab.id
	end
	local evolved = {}
	for _, ab in Abilities.list do
		local name = evolvedNames[ab.id]
		if type(name) ~= "string" or #name < 3 or #name > 44 then
			table.insert(out, ab.id .. ": no good evolved name (" .. tostring(name) .. ")")
		else
			local low = string.lower(name)
			if seenNames[low] then
				table.insert(out, ab.id .. ": evolves into the name of " .. seenNames[low])
			end
			if evolved[low] then
				table.insert(out, ab.id .. " and " .. evolved[low] .. " evolve into the same name")
			end
			evolved[low] = ab.id
		end
	end
	for id in EVOLVED do
		if not Abilities.byId[id] and string.sub(id, 1, 3) ~= "tq_" then
			table.insert(out, "an evolved name for '" .. id .. "', which isn't a move")
		end
	end
	-- titles
	local ids, names = {}, {}
	for _, t in Progression.TITLES do
		if ids[t.id] or names[t.name] then
			table.insert(out, "title " .. t.id .. ": repeated id or name")
		end
		ids[t.id], names[t.name] = true, true
		if next(t.need) == nil then
			table.insert(out, "title " .. t.id .. ": needs nothing")
		end
		if #Progression.effectLines(t.bonus, nil) == 0 then
			table.insert(out, "title " .. t.id .. ": no bonus")
		end
		for key, v in t.bonus do
			if type(v) == "number" and math.abs(v) > 0.2 then
				table.insert(out, "title " .. t.id .. ": a title's bonus is small")
			end
			local _ = key
		end
	end
	return out
end

return Progression
