--[[
	ENCHANTS (BitLeveling, v0.20): what a weapon can be enchanted with at the Forge, at levels
	I to V. ORIGINAL to this game. Enchanting is DETERMINISTIC: pay the cost (Hunter/Forge) and
	the enchant is on the weapon. No chance, no failure, nothing sold for Robux.

	A weapon carries its enchants in its gear id, after its rarity:
		w_<base>_<stars>[_s]+<enchant><level>+<enchant><level>...
		w_frostbite_saber_2+keen3+infuse_fire1
	so wherever a weapon goes (the hand, the stash, the market's escrow, an heir, a save) its
	enchants go with it. The enchants in an id are sorted by key, so one weapon has one id.

	SLOTS: ★ 1, ★★ 2, ★★★ 3, Shiny +1. One of each enchant a weapon (one Infusion, one Bane).

	Every enchant is a real effect in BOTH fights:
		live   the walked city's real-time combat (server/HunterLive: Enchants.live)
		clash  the life sim's coin clashes (the weapon's gear def, Hunter/Forge.installGear:
		       Enchants.clash adds to it: Attack, hit chance, toughness, speed, an ability...)

		(live damage: Keen and an Infusion add to the weapon's power, the rest to what is true of
		the foe; Hunter/Scaling's GEAR and TARGET groups hold the sums)
		keen         live: +6% weapon power a level              clash: +1 Attack a level (the weapon's stat)
		swift        live: blows 4% quicker a level           clash: +3 speed a level (strike first)
		leech        live: 2% of damage dealt back as Health a level (at most 2% of max Health a blow)
		                                                      clash: Drink (Health back per clash won)
		precision    live: +2.4% crit chance a level          clash: +2% hit chance a level
		ruin         live: crits +10% harder a level          clash: +1 power per strike every 2 levels
		bulwark      live and clash: 3% less damage taken a level
		manaflow     live and clash: MP comes back 8% faster a level
		vigor        live: +4% max Health a level             clash: +5 max Health a level
		executioner  live: +8% damage a level to foes under 35% Health
		                                                      clash: Crush
		gatebreaker  live: +8% damage a level to bosses and elites
		                                                      clash: Pierce (their base counts less)
		bane_<group> live: +10% damage a level to one group of monsters (beasts, insects...)
		                                                      clash: Rupture
		fortune      live: crystals sell for 6% more a level and carry an extra shard
		                                                      clash: +3 Luck a level
		thorns       live: 6% of a monster's blow goes back to it, a level
		                                                      clash: Riposte
		momentum     live: each blow of a chain after the first +3% a level, building
		                                                      clash: Charge
		undertow     live: an ultimate's hit slows them         reprise  live: R's first hit gives MP back
		GREAT ones   one a weapon at most, dearer (Enchants.GREAT_COST), each with a price in the
		             fight: Red Tithe, Glass Edge, Slow Giant, Last Ember, Hollow Well
		PAIRS        two that are on one weapon together do something more (Enchants.PAIRS)
		infuse_<el>  the weapon's element becomes <el> (its glow, its particles, its swings all
		             follow). live: +3% damage a level, and the last blow of a chain or a heavy
		             one carries the element (fire and venom burn, frost slows, lightning and
		             earth stun, void exposes, holy heals, wind throws back)
		                                                      clash: the element's status
]]

local Enchants = {}

Enchants.MAX_LEVEL = 5
Enchants.ROMAN = { "I", "II", "III", "IV", "V" }
-- the slots a weapon has, by stars; a shiny one has one more
Enchants.SLOTS = { 1, 2, 3, 4, 5 }
Enchants.SHINY_SLOT = 1

-- the elements an Infusion can be (Hunter/Weapons.ELEMENT_LIST without "none"; checked in tests)
Enchants.ELEMENTS = { "fire", "frost", "lightning", "venom", "void", "holy", "wind", "earth" }
Enchants.ELEMENT_NAMES = { fire = "Fire", frost = "Frost", lightning = "Lightning", venom = "Venom", void = "Void", holy = "Holy", wind = "Wind", earth = "Earth" }
local ELEMENT_COLOR = {
	fire = { 255, 120, 40 }, frost = { 150, 220, 255 }, lightning = { 255, 232, 90 }, venom = { 120, 230, 80 },
	void = { 150, 80, 240 }, holy = { 255, 236, 170 }, wind = { 150, 255, 200 }, earth = { 214, 160, 80 },
}
-- each element's status in a clash (Engine/Clash)
local ELEMENT_STATUS = { fire = "burn", venom = "bleed", frost = "sinking", void = "sinking", lightning = "tremor", earth = "tremor", holy = "poise", wind = "poise" }

-- the groups a Bane can be against: every monster family (Hunter/Monsters) is in one
Enchants.BANE_ORDER = { "beasts", "insects", "greenskins", "giants", "undead", "demons", "dragons", "elementals", "gatefolk" }
Enchants.BANES = {
	beasts = { name = "Beasts", families = { "vermin", "wolves", "bears", "boars", "great_cats", "lycans", "centaurs", "harpies", "shellbacks", "gloomhorns", "rollbacks", "woolhorns", "skyrays", "anglers", "hermits", "glimmersnails", "steppe_cast", "steppe_last", "sky_reef", "sky_low" } },
	insects = { name = "Insects", families = { "ants", "beetles", "mantises", "centipedes", "scorpions", "spiders", "wasps", "rimemoths" } },
	greenskins = { name = "Goblinkind", families = { "goblins", "kobolds", "orcs", "high_orcs", "gremlins" } },
	giants = { name = "Giants and Golems", families = { "ogres", "trolls", "giants", "minotaurs", "golems", "constructs", "marionettes", "orreries", "totems", "foldwings", "measure", "carnival", "carnival_cast", "beneath", "lowharbor", "ga_cast", "sky_guard", "sky_noon", "sky_dusk" } },
	undead = { name = "the Undead", families = { "undead", "masques" } },
	demons = { name = "Demons", families = { "demons", "hounds" } },
	dragons = { name = "Dragonkind", families = { "drakes", "dragonkin", "lizardfolk", "naga", "basilisks" } },
	elementals = { name = "Elementals", families = { "elementals", "slimes", "plants", "aquatic", "sporefolk", "cinderfolk", "glassborn", "driftjellies", "gourdlings", "kettlekin", "kettle_lords", "sky_rime", "sky_cinder" } },
	gatefolk = { name = "Gate-Folk", families = { "ice_elves", "forest_elves", "dark_elves", "dwarves" } },
}
Enchants.baneOf = {} -- monster family -> bane group
for g, def in Enchants.BANES do
	for _, f in def.families do
		Enchants.baneOf[f] = g
	end
end

-- id, name, what it does (one line, {n} the level's number), its colour, and `param`:
-- "element" (Infusion) or "bane" (Bane) for the ones that are about something
Enchants.LIST = {
	{ id="undertow",name="Undertow",color={93,224,255},line="Slow monsters for %d tenths of a second on an ultimate hit",per=4 },
	{ id="reprise",name="Reprise",color={255,187,97},line="Restore %d MP on the first monster hit of a power skill (R)",per=3 },
	{ id = "keen", name = "Keen", color = { 225, 235, 255 }, line = "+%d%% weapon power, on top of its grade and stars", per = 6 },
	{ id = "swift", name = "Swift", color = { 150, 255, 205 }, line = "blows %d%% quicker", per = 4 },
	{ id = "leech", name = "Leech", color = { 230, 60, 90 }, line = "%d%% of damage dealt comes back as Health", per = 2 },
	{ id = "precision", name = "Precision", color = { 255, 214, 90 }, line = "+%.1f%% crit chance", per = 2.4 },
	{ id = "ruin", name = "Ruin", color = { 255, 120, 60 }, line = "crits %d%% harder", per = 10 },
	{ id = "bulwark", name = "Bulwark", color = { 110, 160, 255 }, line = "%d%% less damage taken", per = 3 },
	{ id = "manaflow", name = "Mana Flow", color = { 80, 220, 255 }, line = "MP comes back %d%% faster", per = 8 },
	{ id = "vigor", name = "Vigor", color = { 120, 230, 110 }, line = "+%d%% max Health", per = 4 },
	{ id = "executioner", name = "Executioner", color = { 190, 40, 60 }, line = "+%d%% damage to foes under 35%% Health", per = 8 },
	{ id = "gatebreaker", name = "Gatebreaker", color = { 190, 130, 255 }, line = "+%d%% damage to bosses and elites", per = 8 },
	{ id = "bane", name = "Bane", color = { 255, 170, 60 }, line = "+%d%% damage to %s", per = 10, param = "bane" },
	{ id = "fortune", name = "Fortune", color = { 240, 220, 110 }, line = "crystals pay %d%% more, and carry an extra shard", per = 6 },
	{ id = "thorns", name = "Thorns", color = { 150, 200, 80 }, line = "%d%% of a monster's blow goes back to it", per = 6 },
	{ id = "momentum", name = "Momentum", color = { 255, 100, 210 }, line = "each blow of a chain +%d%% more than the last", per = 3 },
	{ id = "infuse", name = "Infusion", color = { 255, 255, 255 }, line = "the weapon turns %s: +%d%% weapon power, and its last blow carries the element", per = 3, param = "element" },
	-- THE GREAT ONES: one a weapon. base + per x level; `price` is what it takes from you
	{ id = "redtithe", name = "Red Tithe", color = { 214, 30, 52 }, great = true, base = 15, per = 4, line = "+%d%% weapon power", price = "every blow that lands costs you 1% of your Health (it can't end you)" },
	{ id = "glassedge", name = "Glass Edge", color = { 206, 246, 255 }, great = true, base = 15, per = 4, line = "crits deal %d%% more", price = "you take 15% more damage" },
	{ id = "slowgiant", name = "Slow Giant", color = { 226, 168, 92 }, great = true, base = 25, per = 4, line = "+%d%% weapon power", price = "your blows are 18% slower" },
	{ id = "lastember", name = "Last Ember", color = { 255, 150, 60 }, great = true, base = 15, per = 4, line = "+%d%% damage while you are under 35%% Health", price = "15% less max Health" },
	{ id = "hollowwell", name = "Hollow Well", color = { 116, 92, 255 }, great = true, base = 10, per = 4, line = "your moves hit %d%% harder", price = "moves cost 25% more MP" },
}
-- what a great one costs, against a plain one of the same level: money, crystals; and cores more
Enchants.GREAT_COST = { money = 3, crystals = 2, cores = 1 }

-- THE FAMILIES, for choosing one (the Forge's circle): a colour, and a line
Enchants.FAMILIES = {
	{ id = "edge", name = "Edge", color = { 255, 132, 74 }, line = "Harder and faster blows", ids = { "keen", "swift", "momentum", "precision", "ruin" } },
	{ id = "hunt", name = "Hunt", color = { 232, 84, 96 }, line = "More against one kind of foe", ids = { "executioner", "gatebreaker", "bane", "fortune" } },
	{ id = "guard", name = "Guard", color = { 122, 170, 255 }, line = "Stay on your feet", ids = { "vigor", "bulwark", "leech", "thorns" } },
	{ id = "flow", name = "Flow", color = { 84, 220, 236 }, line = "For your moves and your MP", ids = { "manaflow", "reprise", "undertow" } },
	{ id = "element", name = "Element", color = { 178, 140, 255 }, line = "Fire, frost and the rest", ids = { "infuse" } },
	{ id = "great", name = "Great", color = { 255, 212, 116 }, line = "One a weapon. Strong, with a price", ids = { "redtithe", "glassedge", "slowgiant", "lastember", "hollowwell" } },
}
Enchants.familyOf = {}
for _, f in Enchants.FAMILIES do
	for _, id in f.ids do
		Enchants.familyOf[id] = f
	end
end

-- THE PAIRS: both on one weapon, any level, and this is true as well. (param: the second one has to
-- be about one of these.) What each does in numbers is in Enchants.live.
Enchants.PAIRS = {
	{ id = "unbroken", name = "Unbroken", a = "swift", b = "momentum", line = "From a chain's third blow on, +10% damage" },
	{ id = "openvein", name = "Open Vein", a = "precision", b = "ruin", line = "Crits deal 10% more on top" },
	{ id = "lastmeal", name = "Last Meal", a = "executioner", b = "leech", line = "A kill gives back 6% of your Health" },
	{ id = "siege", name = "Siege Edge", a = "keen", b = "gatebreaker", line = "+10% damage to bosses and elites" },
	{ id = "briar", name = "Iron Briar", a = "bulwark", b = "thorns", line = "What Thorns gives back is doubled" },
	{ id = "deepcold", name = "Deep Cold", a = "undertow", b = "infuse", param = { frost = true, wind = true }, line = "+10% damage to anything that is slowed" },
	{ id = "wildfire", name = "Wildfire", a = "ruin", b = "infuse", param = { fire = true, venom = true }, line = "+10% damage to anything that burns" },
	{ id = "opentap", name = "Open Tap", a = "manaflow", b = "reprise", line = "Reprise answers your E skill too" },
}
-- the pairs a list has, and the ones one more enchant would make
function Enchants.pairs(list: { any }?): { any }
	local have = {}
	for _, e in list or {} do
		have[e.id] = e
	end
	local out = {}
	for _, p in Enchants.PAIRS do
		local a, b = have[p.a], have[p.b]
		if a and b and (not p.param or p.param[b.param or ""]) then
			table.insert(out, p)
		end
	end
	return out
end
-- the great one on a list, if it has one
function Enchants.great(list: { any }?): any
	for _, e in list or {} do
		local d = Enchants.byId[e.id]
		if d and d.great then
			return e
		end
	end
	return nil
end
Enchants.byId = {}
for i, e in Enchants.LIST do
	e.order = i
	Enchants.byId[e.id] = e
end

-- the slots a weapon of these stars has
function Enchants.slots(stars: number?, shiny: boolean?): number
	return (Enchants.SLOTS[math.clamp(math.floor(stars or 1), 1, 5)] or 1) + (if shiny then Enchants.SHINY_SLOT else 0)
end

-- one enchant on a weapon: { id, param?, lv }. Its key is id or id_param ("infuse_fire").
function Enchants.key(e: any): string
	return if e.param then e.id .. "_" .. e.param else e.id
end

-- is this a real enchant? (id known, param right for it, level 1..5)
function Enchants.valid(e: any): boolean
	if type(e) ~= "table" then
		return false
	end
	local def = Enchants.byId[e.id]
	if not def or type(e.lv) ~= "number" or e.lv ~= math.floor(e.lv) or e.lv < 1 or e.lv > Enchants.MAX_LEVEL then
		return false
	end
	if def.param == "element" then
		return type(e.param) == "string" and ELEMENT_COLOR[e.param] ~= nil
	elseif def.param == "bane" then
		return type(e.param) == "string" and Enchants.BANES[e.param] ~= nil
	end
	return e.param == nil
end

-- read "+keen3+infuse_fire1" back as a list (nil if any part of it isn't an enchant)
function Enchants.parse(tail: string?): { any }?
	if type(tail) ~= "string" or tail == "" then
		return {}
	end
	local out, seen, greats = {}, {}, 0
	for part in string.gmatch(tail, "[^+]+") do
		local key, lv = string.match(part, "^([%a_]+)(%d)$")
		if not key then
			return nil
		end
		local id, param = string.match(key, "^(%a+)_([%a_]+)$")
		local e = { id = id or key, param = param, lv = tonumber(lv) }
		if not Enchants.valid(e) or seen[e.id] then
			return nil
		end
		seen[e.id] = true
		if Enchants.byId[e.id].great then
			greats += 1
			if greats > 1 then
				return nil
			end
		end
		table.insert(out, e)
	end
	-- (the text has to be exactly what format would write, in its order: one weapon, one id)
	if Enchants.format(out) ~= tail then
		return nil
	end
	return out
end

-- a list as the tail of an id, sorted by key ("" when there are none)
function Enchants.format(list: { any }?): string
	if not list or #list == 0 then
		return ""
	end
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return Enchants.key(a) < Enchants.key(b)
	end)
	local bits = {}
	for _, e in sorted do
		table.insert(bits, "+" .. Enchants.key(e) .. tostring(e.lv))
	end
	return table.concat(bits)
end

-- sorted the way they're written (by key), so a list and its id agree
function Enchants.sorted(list: { any }?): { any }
	local out = table.clone(list or {})
	table.sort(out, function(a, b)
		return Enchants.key(a) < Enchants.key(b)
	end)
	return out
end

-- what one enchant is called: "Keen III", "Fire Infusion II", "Bane of Beasts IV"
function Enchants.name(e: any): string
	local def = Enchants.byId[e.id]
	local roman = Enchants.ROMAN[e.lv] or tostring(e.lv)
	if not def then
		return tostring(e.id)
	end
	if def.param == "element" then
		return (Enchants.ELEMENT_NAMES[e.param] or "?") .. " Infusion " .. roman
	elseif def.param == "bane" then
		return "Bane of " .. ((Enchants.BANES[e.param] or {}).name or "?") .. " " .. roman
	end
	return def.name .. " " .. roman
end

-- what it does at its level, in a line
function Enchants.describe(e: any): string
	local def = Enchants.byId[e.id]
	if not def then
		return ""
	end
	local n = (def.base or 0) + def.per * e.lv
	if def.param == "element" then
		return string.format(def.line, string.lower(Enchants.ELEMENT_NAMES[e.param] or "?"), math.floor(n + 0.5))
	elseif def.param == "bane" then
		return string.format(def.line, math.floor(n + 0.5), string.lower((Enchants.BANES[e.param] or {}).name or "?"))
	elseif def.id == "precision" then
		return string.format(def.line, n)
	end
	return string.format(def.line, math.floor(n + 0.5))
end

-- its colour, as { r, g, b } (an Infusion takes its element's)
function Enchants.color(e: any): { number }
	if e.id == "infuse" then
		return ELEMENT_COLOR[e.param] or { 255, 255, 255 }
	end
	local def = Enchants.byId[e.id]
	return (def and def.color) or { 255, 255, 255 }
end

-- the element a list infuses (nil: the weapon keeps its own)
function Enchants.element(list: { any }?): string?
	for _, e in list or {} do
		if e.id == "infuse" then
			return e.param
		end
	end
	return nil
end

-- the strongest enchant of a list (its colour is the weapon's enchanted glow)
function Enchants.primary(list: { any }?): any
	local best = nil
	for _, e in list or {} do
		if not best or e.lv > best.lv or (e.lv == best.lv and (Enchants.byId[e.id].order < Enchants.byId[best.id].order)) then
			best = e
		end
	end
	return best
end

-- the sum of the levels (how enchanted a weapon looks: the glow grows with it)
function Enchants.total(list: { any }?): number
	local n = 0
	for _, e in list or {} do
		n += e.lv
	end
	return n
end

-- ── what a list does in the walked city's real-time fights ────────────────────
local liveCache: { [string]: any } = {}
function Enchants.live(list: { any }?): any
	local out = {
		dmg = 1, haste = 1, critMult = 0, leech = 0, thorns = 0, execute = 0, boss = 0,
		bane = nil, baneMult = 0, momentum = 0, hp = 1, fortune = 0, element = nil, elementLv = 0,
		-- (the great ones and the pairs) shares that are added where the fight already sums
		tithe = 0, critEdge = 0, lowEdge = 0, moves = 0, moveCost = 0, chainEdge = 0, slowEdge = 0, burnEdge = 0, killHeal = 0,
	}
	for _, e in list or {} do
		local lv = e.lv
		if e.id=="undertow" then out.undertow=lv*.4
		elseif e.id=="reprise" then out.reprise=lv*3
		elseif e.id == "keen" then
			out.dmg += 0.06 * lv
		elseif e.id == "swift" then
			out.haste *= 1 - 0.04 * lv
		elseif e.id == "leech" then
			out.leech = 0.02 * lv
		elseif e.id == "ruin" then
			out.critMult = 0.1 * lv
		elseif e.id == "vigor" then
			out.hp *= 1 + 0.04 * lv
		elseif e.id == "executioner" then
			out.execute = 0.08 * lv
		elseif e.id == "gatebreaker" then
			out.boss = 0.08 * lv
		elseif e.id == "bane" then
			out.bane, out.baneMult = e.param, 0.1 * lv
		elseif e.id == "fortune" then
			out.fortune = 0.06 * lv
		elseif e.id == "thorns" then
			out.thorns = 0.06 * lv
		elseif e.id == "momentum" then
			out.momentum = 0.03 * lv
		elseif e.id == "infuse" then
			out.dmg += 0.03 * lv
			out.element, out.elementLv = e.param, lv
		elseif e.id == "redtithe" then
			out.dmg += 0.15 + 0.04 * lv
			out.tithe = 0.01
		elseif e.id == "glassedge" then
			out.critEdge += 0.15 + 0.04 * lv
		elseif e.id == "slowgiant" then
			out.dmg += 0.25 + 0.04 * lv
			out.haste *= 1.18
		elseif e.id == "lastember" then
			out.lowEdge = 0.15 + 0.04 * lv
			out.hp *= 0.85
		elseif e.id == "hollowwell" then
			out.moves = 0.10 + 0.04 * lv
			out.moveCost = 0.25
		end
		-- (precision, bulwark, manaflow and Glass Edge's price work through the gear def: hit chance, toughness, MP)
	end
	for _, p in Enchants.pairs(list) do
		if p.id == "unbroken" then
			out.chainEdge = 0.1
		elseif p.id == "openvein" then
			out.critEdge += 0.1
		elseif p.id == "lastmeal" then
			out.killHeal = 0.06
		elseif p.id == "siege" then
			out.boss += 0.1
		elseif p.id == "briar" then
			out.thorns *= 2
		elseif p.id == "deepcold" then
			out.slowEdge = 0.1
		elseif p.id == "wildfire" then
			out.burnEdge = 0.1
		elseif p.id == "opentap" then
			out.repriseE = out.reprise
		end
	end
	return out
end
-- the same, from a weapon's id tail (cached: a hit asks every time)
function Enchants.liveOf(tail: string): any
	local have = liveCache[tail]
	if have then
		return have
	end
	local out = Enchants.live(Enchants.parse(tail) or {})
	liveCache[tail] = out
	return out
end

-- a monster's extra damage taken from these enchants (live): its family, its Health, a boss; and what
-- is true of this blow (now = { crit, slowed, burning })
function Enchants.against(live: any, family: string?, healthShare: number, boss: boolean?, now: any?): number
	local m = 1
	if live.execute > 0 and healthShare < 0.35 then
		m += live.execute
	end
	if live.boss > 0 and boss then
		m += live.boss
	end
	if live.bane and family and Enchants.baneOf[family] == live.bane then
		m += live.baneMult
	end
	if now then
		m += (if now.crit then live.critEdge else 0) + (if now.slowed then live.slowEdge else 0) + (if now.burning then live.burnEdge else 0)
	end
	return m
end

-- ── what a list does in a life-sim clash (added onto the weapon's gear def) ────────
-- def: a copy of the weapon's gear item; stat: the weapon family's stat
function Enchants.clash(def: any, list: { any }?, stat: string)
	def.clash = def.clash or {}
	local function into(key: string, n: number)
		local c = def.clash[stat] or {}
		def.clash[stat] = c
		c[key] = (c[key] or 0) + n
	end
	local abilities = {}
	local half = function(lv: number): number
		return math.ceil(lv / 2)
	end
	for _, e in list or {} do
		local lv = e.lv
		if e.id == "keen" then
			into("base", lv)
		elseif e.id == "swift" then
			def.speed = (def.speed or 0) + 3 * lv
		elseif e.id == "leech" then
			table.insert(abilities, { id = "drink", potency = lv })
		elseif e.id == "precision" then
			def.heads = (def.heads or 0) + 2 * lv
		elseif e.id == "ruin" then
			into("coinPower", half(lv))
		elseif e.id == "bulwark" then
			def.toughness = (def.toughness or 1) * (1 - 0.03 * lv)
		elseif e.id == "manaflow" then
			def.manaRegen = (def.manaRegen or 0) + 0.08 * lv
		elseif e.id == "vigor" then
			def.maxHealth = (def.maxHealth or 0) + 5 * lv
		elseif e.id == "executioner" then
			table.insert(abilities, { id = "crush", potency = half(lv) })
		elseif e.id == "gatebreaker" then
			table.insert(abilities, { id = "pierce", potency = lv })
		elseif e.id == "bane" then
			table.insert(abilities, { id = "rupture", potency = half(lv) })
		elseif e.id == "fortune" then
			def.luck = (def.luck or 0) + 3 * lv
		elseif e.id == "thorns" then
			table.insert(abilities, { id = "riposte", potency = half(lv) })
		elseif e.id == "momentum" then
			table.insert(abilities, { id = "charge", potency = half(lv) })
		elseif e.id == "infuse" then
			table.insert(abilities, { id = ELEMENT_STATUS[e.param] or "burn", potency = half(lv) })
		elseif e.id == "redtithe" then
			into("coinPower", 1 + half(lv))
			def.maxHealth = (def.maxHealth or 0) - 6
		elseif e.id == "glassedge" then
			into("coinPower", half(lv))
			def.toughness = (def.toughness or 1) * 1.15
		elseif e.id == "slowgiant" then
			into("base", 2 + lv)
			def.speed = (def.speed or 0) - 12
		elseif e.id == "lastember" then
			table.insert(abilities, { id = "charge", potency = half(lv) })
		elseif e.id == "hollowwell" then
			into("base", 1 + half(lv))
			def.manaRegen = (def.manaRegen or 0) - 0.15
		end
	end
	if #abilities > 0 then
		-- (Engine/Body reads gear.ability, one, and gear.abilities, a list)
		local strongest = abilities[1]
		for _, a in abilities do
			if a.potency > strongest.potency then
				strongest = a
			end
		end
		def.ability = strongest
		def.abilities = abilities
	end
	return def
end

return Enchants
