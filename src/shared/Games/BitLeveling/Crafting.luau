--[[
	MANA CRYSTALS AS MATERIALS (BitLeveling, ORIGINAL GAME CONTENT). Pure data and pure functions
	(no Instances): the server, the Forge's CRAFT tab, the Association's desk and the headless
	tests all read the same thing.

	A mana crystal picked up in a Gate (or the city) is now kept whole as well as sold as before:
	it has a GRADE (E to S, the rank of what dropped it) and a KIND (ember, frost, storm, stone,
	shade, radiant). They are kept on the life: life.mats.graded[kind][grade] = how many.
	(The old count, life.mats.crystals, is the Forge's shards and is untouched.)

	What crystals are for:
		parts      ingots, thread, rune ink, scroll paper, a crystal focus; and the workshop's own
		           frames and lenses
		gear       weapons for your class, armour and charms (the shop's own items)
		scrolls    cast once (mend, ward, ember burst), learn a skill (your own class only),
		           a short weapon enchant, and dungeon scrolls (escape, open map, travelling
		           smith, hidden room)
		refining   4 of a grade into 1 of the next (3 with a refinery)
		selling    the crystal exchange, with a price that moves every year
		quests     the Association and guilds ask for them (Association.luau)
	Every recipe is data (C.RECIPES). Nothing is left to chance: pay what it says and get it.

		C.gain(life, kind?, grade, n)    C.count / C.have / C.take
		C.price(kind, grade, year)       C.sell(life, kind, grade, n, year, bonus)
		C.refine(life, kind, grade, fx, times?)  -> text | nil, why
		C.missing(sim, life, recipe, ctx) -> { lines }     ctx = { at = { forge = bool, assoc = bool }, fx = Assets.fx }
		C.craft(sim, life, id, ctx)      -> text | nil, why      makes the parts it lacks on the way
		C.plan(sim, life, recipe, ctx)   -> { part recipes to make first } | nil      (parts don't use
		                                 up a year's crafts: an S weapon asks for 19 of them)
		C.useScroll(sim, life, id, ctx)  -> text | nil, why     ctx.live = the walked city's hands (server)
		C.view(sim, life, ctx)           what the CRAFT tab shows
]]

local hunter = script.Parent.Parent.Parent:WaitForChild("Hunter")
local Weapons = require(hunter:WaitForChild("Weapons"))
local Forge = require(hunter:WaitForChild("Forge"))
local SkillFilter = require(hunter:WaitForChild("SkillFilter"))

local C = {}

C.LETTERS = { "E", "D", "C", "B", "A", "S" }
C.KINDS = { "ember", "frost", "storm", "stone", "shade", "radiant" }
C.KIND = {
	ember = { name = "Ember", color = { 255, 130, 70 }, from = "fire and lava Gates, and any monster that burns" },
	frost = { name = "Frost", color = { 140, 210, 255 }, from = "ice and water Gates" },
	storm = { name = "Storm", color = { 250, 230, 110 }, from = "sky and tower Gates" },
	stone = { name = "Stone", color = { 170, 150, 120 }, from = "caves, mines and golem Gates" },
	shade = { name = "Shade", color = { 150, 110, 220 }, from = "crypts and night Gates" },
	radiant = { name = "Radiant", color = { 255, 240, 190 }, from = "temple Gates and boss rooms" },
}
C.WHERE = "Monsters drop them in Gates and in the city. A higher-rank Gate drops a higher grade. You can also refine low grades up, or buy from the Association's crystal exchange."

-- ── the crystals a life holds ───────────────────────────────────────────────
function C.bag(life: any): any
	local m = Forge.mats(life)
	if type(m.graded) ~= "table" then
		m.graded = {}
	end
	for _, k in C.KINDS do
		local row = m.graded[k]
		if type(row) ~= "table" then
			row = { 0, 0, 0, 0, 0, 0 }
			m.graded[k] = row
		end
		for g = 1, 6 do
			row[g] = math.max(0, math.floor(tonumber(row[g]) or 0))
		end
	end
	if type(m.parts) ~= "table" then
		m.parts = {}
	end
	return m.graded
end
local function grade(g: any): number
	return math.clamp(math.floor(tonumber(g) or 1), 1, 6)
end
function C.count(life: any, kind: string, g: number): number
	local row = C.bag(life)[kind]
	return row and row[grade(g)] or 0
end
-- how many of `kind` ("any" for every kind) at grade g or better
function C.have(life: any, kind: string, g: number): number
	local bag = C.bag(life)
	local n = 0
	for _, k in C.KINDS do
		if kind == "any" or kind == k then
			for r = grade(g), 6 do
				n += bag[k][r]
			end
		end
	end
	return n
end
-- a crystal kept: a kind of its own, or the next in turn (a count, never dice)
function C.gain(life: any, kind: string?, g: number, n: number?): string
	local bag = C.bag(life)
	local m = life.mats
	if not kind or not C.KIND[kind] then
		m.kindStep = ((tonumber(m.kindStep) or 0) % #C.KINDS) + 1
		kind = C.KINDS[m.kindStep]
	end
	bag[kind :: string][grade(g)] += math.max(0, math.floor(n or 1))
	return kind :: string
end
-- take n of a kind at grade g or better: the lowest grades go first ("any": the fullest kind first)
function C.take(life: any, kind: string, g: number, n: number): boolean
	if C.have(life, kind, g) < n then
		return false
	end
	local bag = C.bag(life)
	local left = n
	for r = grade(g), 6 do
		local kinds = if kind == "any" then table.clone(C.KINDS) else { kind }
		table.sort(kinds, function(a, b)
			if bag[a][r] ~= bag[b][r] then
				return bag[a][r] > bag[b][r]
			end
			return a < b
		end)
		for _, k in kinds do
			local use = math.min(left, bag[k][r])
			bag[k][r] -= use
			left -= use
		end
		if left <= 0 then
			break
		end
	end
	return true
end
function C.total(life: any): number
	return C.have(life, "any", 1)
end

-- ── the crystal exchange: a price that moves every year ─────────────────────
C.EXCHANGE = { base = { 1, 3, 7, 18, 45, 140 }, low = 0.75, high = 1.3, buyMarkup = 1.6, buyPerYear = 12 }
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	-- (two more turns, so that "…:2031" and "…:2032" land far apart)
	h = (h * 48271) % 2147483647
	h = (h * 48271 + 11) % 2147483647
	return h
end
C.hash = hash
-- this year's price for one crystal (million won). The same for everyone in that year.
function C.price(kind: string, g: number, year: number?): number
	local X = C.EXCHANGE
	local swing = (hash(kind .. ":" .. tostring(math.floor(year or 0))) % 1000) / 999
	return math.max(1, math.floor(X.base[grade(g)] * (X.low + (X.high - X.low) * swing) + 0.5))
end
-- which way it moved since last year: "up", "down" or "flat"
function C.trend(kind: string, g: number, year: number?): string
	local now, was = C.price(kind, g, year), C.price(kind, g, (year or 0) - 1)
	return if now > was then "up" elseif now < was then "down" else "flat"
end
function C.sell(life: any, kind: string, g: number, n: number, year: number?, bonus: number?): (number?, string?)
	n = math.max(1, math.floor(tonumber(n) or 1))
	if not C.KIND[kind] then
		return nil, "The exchange doesn't take that."
	end
	if C.count(life, kind, g) < n then
		return nil, string.format("You only have %d %s-grade %s crystals.", C.count(life, kind, g), C.LETTERS[grade(g)], C.KIND[kind].name)
	end
	local pay = math.max(1, math.floor(C.price(kind, g, year) * n * (1 + (bonus or 0)) + 0.5))
	C.bag(life)[kind][grade(g)] -= n
	life.money = (life.money or 0) + pay
	return pay, nil
end
local function buyBook(life: any): any
	local b = life.crystalBuys
	if type(b) ~= "table" or b.age ~= (life.age or 0) then
		b = { age = life.age or 0, n = 0 }
		life.crystalBuys = b
	end
	return b
end
function C.buyLeft(life: any): number
	return math.max(0, C.EXCHANGE.buyPerYear - buyBook(life).n)
end
function C.buy(life: any, kind: string, g: number, year: number?): (number?, string?)
	if not C.KIND[kind] then
		return nil, "The exchange doesn't sell that."
	end
	if C.buyLeft(life) <= 0 then
		return nil, string.format("The exchange has sold you all it can this year (%d). AGE UP for more, or find them in Gates.", C.EXCHANGE.buyPerYear)
	end
	local cost = math.max(1, math.floor(C.price(kind, g, year) * C.EXCHANGE.buyMarkup + 0.5))
	if (life.money or 0) < cost then
		return nil, "You need " .. Forge.cash(cost) .. "."
	end
	life.money -= cost
	buyBook(life).n += 1
	C.gain(life, kind, g, 1)
	return cost, nil
end

-- ── refining: low grades into the next grade ────────────────────────────────
C.REFINE = { ratio = 4, ratioRefinery = 3, fee = { 1, 2, 6, 15, 40 } }
function C.refineRatio(fx: any?): number
	return if fx and (fx.refineRatio or 0) > 0 then C.REFINE.ratioRefinery else C.REFINE.ratio
end
function C.refine(life: any, kind: string, g: number, fx: any?, times: number?): (string?, string?)
	g = grade(g)
	if not C.KIND[kind] then
		return nil, "That isn't a crystal."
	end
	if g >= 6 then
		return nil, "S-grade is the top. Nothing refines higher."
	end
	local ratio = C.refineRatio(fx)
	local have = C.count(life, kind, g)
	if have < ratio then
		return nil, string.format("Refining takes %d %s-grade %s crystals (you have %d). %s", ratio, C.LETTERS[g], C.KIND[kind].name, have, "They drop in " .. C.KIND[kind].from .. ".")
	end
	local fee = C.REFINE.fee[g]
	local n = math.clamp(math.floor(tonumber(times) or 1), 1, math.max(1, have // ratio))
	n = math.max(1, math.min(n, (life.money or 0) // fee))
	if (life.money or 0) < fee then
		return nil, "The refining fee is " .. Forge.cash(fee) .. "."
	end
	life.money -= fee * n
	local bag = C.bag(life)
	bag[kind][g] -= ratio * n
	bag[kind][g + 1] += n
	return string.format("Refined %d %s-grade %s crystals into %d %s-grade.", ratio * n, C.LETTERS[g], C.KIND[kind].name, n, C.LETTERS[g + 1]), nil
end

-- ── parts ───────────────────────────────────────────────────────────────────
C.PARTS = {
	ingot = { name = "Mana-steel ingot", line = "Stone crystals melted into steel." },
	thread = { name = "Mana thread", line = "Storm crystals spun thin." },
	ink = { name = "Rune ink", line = "Shade and ember crystals ground into ink." },
	paper = { name = "Scroll paper", line = "Frost crystals pressed flat." },
	focus = { name = "Crystal focus", line = "A cut radiant crystal set on a monster core." },
	-- (what the island arcs leave: only there, Games/BitLeveling/IslandArcs)
	sea_glass = { name = "Glasswing shard", line = "Hive glass from under Saltwind's mountain. Only an island arc has it.", from = "They come home with whoever fights in Saltwind's arc. The Ferry Harbor's board says when." },
	heartstone = { name = "Heartstone chip", line = "A warm chip of Jeju's mountain. Only an island arc has it.", from = "They come home with whoever fights in Jeju's arc. The Ferry Harbor's board says when." },
	kettle_glass = { name = "Kettle glass", line = "Black glass with one red thread in it, from Kettlehorn. The thread is still warm.", from = "It grows by the lava on Kettlehorn. Any quiet day will do: take the day boat." },
	-- (the owner's workshop parts: Forge.blueprints use them)
	frames = { name = "Frames", line = "Weapon frames, for the Forge's blueprints." },
	lenses = { name = "Lenses", line = "Polished lenses, for the Forge's blueprints." },
}
C.PART_ORDER = { "ingot", "thread", "ink", "paper", "focus", "sea_glass", "heartstone", "kettle_glass", "frames", "lenses" }
local function partsOf(life: any): any
	C.bag(life)
	return life.mats.parts
end
function C.part(life: any, id: string): number
	if id == "frames" or id == "lenses" then
		return math.max(0, math.floor(tonumber(Forge.mats(life)[id]) or 0))
	end
	return math.max(0, math.floor(tonumber(partsOf(life)[id]) or 0))
end
local function addPart(life: any, id: string, n: number)
	if id == "frames" or id == "lenses" then
		local m = Forge.mats(life)
		m[id] = math.max(0, (tonumber(m[id]) or 0) + n)
	else
		local p = partsOf(life)
		p[id] = math.max(0, (tonumber(p[id]) or 0) + n)
	end
end
C.addPart = addPart

-- ── scrolls ─────────────────────────────────────────────────────────────────
-- use: what it does when read. kind: "magic" | "weapon" | "dungeon". class: who can learn it.
C.CLASSES = { "fighter", "mage", "assassin", "tanker", "ranger", "healer" }
C.CLASS_NAMES = { fighter = "Fighter", mage = "Mage", assassin = "Assassin", tanker = "Tanker", ranger = "Ranger", healer = "Healer" }
C.SCROLLS = {
	sc_mend = { name = "Scroll of Mending", kind = "magic", use = "heal", line = "Read it once: back to full Health." },
	sc_ward = { name = "Scroll of Warding", kind = "magic", use = "ward", line = "Read it once: the next blow that would end you leaves you standing instead." },
	sc_burst = { name = "Scroll of Ember Burst", kind = "magic", use = "buff", buff = { id = "scb_burst", pct = 0.3, gates = 1 }, line = "Read it once: your blows hit 30% harder in your next Gate." },
	sc_edge = { name = "Whetstone Scroll", kind = "weapon", use = "buff", buff = { id = "scb_edge", pct = 0.15, gates = 3 }, line = "A short enchant: +15% weapon damage for your next 3 Gates." },
	sc_keen = { name = "Scroll of the Keen Edge", kind = "weapon", use = "buff", buff = { id = "scb_keen", pct = 0.3, gates = 3 }, line = "A short enchant: +30% weapon damage for your next 3 Gates." },
	sc_mastery = { name = "Scroll of Weapon Mastery", kind = "weapon", use = "teach", teach = "sk_weapon_mastery", hunter = true, line = "Teaches Weapon Mastery (any Hunter with a class). Opens the top weapon arts." },
	sc_escape = { name = "Escape Scroll", kind = "dungeon", use = "escape", line = "In a Gate: you are outside at once. Kept unread, it pulls you out of one raid that would end you." },
	sc_map = { name = "Scroll of the Open Map", kind = "dungeon", use = "buff", buff = { id = "scb_map", pct = 0, gates = 1 }, map = true, line = "Shows the way: better odds on every check in your next Gate, and the Gate's halls are told to you." },
	sc_smith = { name = "Scroll of the Traveling Smith", kind = "dungeon", use = "smith", line = "Calls a smith to you: use the Forge anywhere for a while, even inside a Gate." },
	sc_hidden = { name = "Scroll of the Hidden Room", kind = "dungeon", use = "hidden", line = "Opens a hidden room: a weapon cache and extra crystals in your Gate (or your next one)." },
}
-- CONSUMABLES: made and used the same way as a scroll (kind "consumable")
C.SCROLLS.cn_ration = { name = "Hunter's Field Ration", kind = "consumable", use = "heal", share = 0.5, line = "Eat it: half your Health back." }
C.SCROLLS.cn_ironskin = { name = "Ironskin Tonic", kind = "consumable", use = "buff", buff = { id = "scb_iron", pct = 0, gates = 2 }, line = "10% less damage taken for your next 2 Gates." }
C.SCROLLS.cn_incense = { name = "Fortune Incense", kind = "consumable", use = "buff", buff = { id = "scb_luck", pct = 0, gates = 2 }, line = "Better odds on every check for your next 2 Gates." }
for _, cls in C.CLASSES do
	C.SCROLLS["sc_art_" .. cls] = {
		name = "Scroll of the " .. C.CLASS_NAMES[cls] .. "'s Art", kind = "magic", use = "teach", class = cls,
		line = "Teaches a " .. C.CLASS_NAMES[cls] .. " their next class skill. Only a " .. C.CLASS_NAMES[cls] .. " can learn from it.",
	}
end
-- (the traits a buff scroll puts on a life for a while: Estate.install adds them to the pack)
C.BUFF_TRAITS = {
	scb_burst = { name = "Ember Burst (scroll)", desc = "A scroll's fire on your blows, for one Gate.", fight = { base = 3 } },
	scb_edge = { name = "Whetted Edge (scroll)", desc = "A scroll's edge on your weapon, for a few Gates.", fight = { base = 1 } },
	scb_keen = { name = "Keen Edge (scroll)", desc = "A scroll's keen edge on your weapon, for a few Gates.", fight = { base = 2 } },
	scb_iron = { name = "Ironskin (tonic)", desc = "A tonic's toughness, for a couple of Gates.", toughness = 0.9 },
	scb_luck = { name = "Fortune (incense)", desc = "Things go your way for a couple of Gates.", heads = 2 },
	scb_map = { name = "Open Map (scroll)", desc = "You know the way through your next Gate.", heads = 3 },
}

function C.classOf(life: any): string?
	for _, c in C.CLASSES do
		if life.flags and life.flags["class_" .. c] then
			return c
		end
	end
	return nil
end
-- CLASS RELEVANCE: may this class learn from this scroll? The one shared rule for every list of
-- skills decides (Hunter/SkillFilter.fits: a class's own, or open to any class), so a Mage is
-- never taught a sword skill by a scroll either. The words are this module's own.
function C.relevant(classId: string?, def: any): (boolean, string?)
	local ok = SkillFilter.fits({ class = def.class or "any" }, SkillFilter.context({ class = classId }))
	if ok then
		return true, nil
	end
	if def.class and classId then
		return false, "Only a " .. (C.CLASS_NAMES[def.class] or def.class) .. " can learn from this scroll."
	end
	return false, if def.class then "Only a " .. (C.CLASS_NAMES[def.class] or def.class) .. " can learn from this scroll." else "Only a Hunter with a class can learn from this scroll."
end
-- the skill a teaching scroll would give this life (the next one of its class it doesn't have)
function C.teaches(sim: any, life: any, def: any): (string?, string?)
	local traits = sim.pack.traits or {}
	if def.teach then
		if sim:hasTrait(life, def.teach) then
			return nil, "You already know " .. ((traits[def.teach] and traits[def.teach].name) or "that") .. "."
		end
		return if traits[def.teach] then def.teach else nil, "Nothing to learn from it."
	end
	local best, bestStep = nil, math.huge
	for _, id in traits.order or {} do
		local t = traits[id]
		if type(t) == "table" and t.category == "skill" and t.class == def.class and not sim:hasTrait(life, id) then
			local step = (t.rank or 1) * 100 + (t.step or 0)
			if step < bestStep then
				best, bestStep = id, step
			end
		end
	end
	if not best then
		return nil, "You already know every skill of your class."
	end
	return best, nil
end
function C.scrolls(life: any): any
	if type(life.scrolls) ~= "table" then
		life.scrolls = {}
	end
	return life.scrolls
end
function C.scrollCount(life: any, id: string): number
	return math.max(0, math.floor(tonumber(C.scrolls(life)[id]) or 0))
end
function C.giveScroll(life: any, id: string, n: number?)
	if C.SCROLLS[id] then
		C.scrolls(life)[id] = C.scrollCount(life, id) + (n or 1)
	end
end
-- the scroll buffs running on a life: { { id, pct, gates } }
function C.buffs(life: any): { any }
	if type(life.scrollBuffs) ~= "table" then
		life.scrollBuffs = {}
	end
	return life.scrollBuffs
end
-- how much harder a life's blows hit from its scrolls (the walked city reads this)
function C.damageMult(life: any): number
	local m = 1
	for _, b in (type(life) == "table" and type(life.scrollBuffs) == "table" and life.scrollBuffs) or {} do
		m += tonumber(b.pct) or 0
	end
	return m
end
local function dropTrait(life: any, id: string)
	local i = table.find(life.traits or {}, id)
	if i then
		table.remove(life.traits, i)
	end
end
-- a Gate is over (walked or on a card), or a year has passed: the buffs count down
function C.tickBuffs(life: any, years: boolean?): { string }
	local ended = {}
	local list = C.buffs(life)
	for i = #list, 1, -1 do
		local b = list[i]
		if years then
			b.years = (tonumber(b.years) or 1) - 1
		else
			b.gates = (tonumber(b.gates) or 1) - 1
		end
		if (b.gates or 0) <= 0 or (b.years or 1) <= 0 then
			table.remove(list, i)
			dropTrait(life, b.id)
			table.insert(ended, b.id)
		end
	end
	return ended
end

-- read a scroll. ctx.live (the walked city) may carry: inGate, heal(), leave() -> ok, why,
-- hidden() -> ok, halls() -> text. Returns what happened, or nil and why not.
function C.useScroll(sim: any, life: any, id: any, ctx: any?): (string?, string?)
	local def = C.SCROLLS[tostring(id)]
	if not def or type(life) ~= "table" or not life.alive then
		return nil, "That isn't a scroll you can read."
	end
	if C.scrollCount(life, id) <= 0 then
		return nil, "You don't have that scroll. Craft one on the CRAFT tab."
	end
	local live = ctx and ctx.live
	local est = life.estate
	if type(est) ~= "table" then
		est = {}
		life.estate = est
	end
	local said: string
	if def.use == "heal" then
		local max = sim:maxHealthOf(life)
		if def.share then
			if (life.stats[sim.vital] or 0) >= max then
				return nil, "You are at full Health. Keep it for later."
			end
			life.stats[sim.vital] = math.min(max, math.floor((life.stats[sim.vital] or 0) + max * def.share + 0.5))
			if live and live.heal then
				pcall(live.heal, def.share)
			end
			said = "That's better: " .. def.line
		else
			life.stats[sim.vital] = max
			if live and live.heal then
				pcall(live.heal)
			end
			said = "The scroll burned away, and you are whole again: full Health."
		end
	elseif def.use == "ward" then
		if (tonumber(est.wards) or 0) >= 1 then
			return nil, "A ward is already on you. One at a time."
		end
		est.wards = 1
		said = "The ward settles on you. The next blow that would end you won't."
	elseif def.use == "buff" then
		for _, b in C.buffs(life) do
			if b.id == def.buff.id then
				return nil, "That scroll is already working on you."
			end
		end
		table.insert(C.buffs(life), { id = def.buff.id, pct = def.buff.pct, gates = def.buff.gates, years = 2 })
		pcall(function()
			sim:addTrait(life, def.buff.id, {})
		end)
		said = def.line
		if def.map and live and live.halls then
			local ok, text = pcall(live.halls)
			if ok and type(text) == "string" then
				said = text
			end
		end
	elseif def.use == "teach" then
		local okC, whyC = C.relevant(C.classOf(life), def)
		if not okC then
			return nil, whyC
		end
		local skill, why = C.teaches(sim, life, def)
		if not skill then
			return nil, why
		end
		if not sim:addTrait(life, skill, {}) then
			return nil, "Nothing to learn from it."
		end
		said = "You read it twice, and then you could just do it: " .. (sim.pack.traits[skill].name or "a new skill") .. "."
	elseif def.use == "escape" then
		if live and live.inGate then
			local ok, why = live.leave()
			if not ok then
				return nil, why or "The scroll can't open a way out of here."
			end
			said = "The scroll tore, and you were standing outside the Gate."
		else
			return nil, "Keep it. Read it inside a Gate you walk into; unread, it pulls you out of one raid that would end you."
		end
	elseif def.use == "smith" then
		est.smithUntil = os.time() + 300
		est.smithAge = life.age
		said = "A traveling smith answers the scroll. The Forge works wherever you are for a while."
	elseif def.use == "hidden" then
		if live and live.inGate and live.hidden then
			local ok = live.hidden()
			if not ok then
				return nil, "No hidden room here."
			end
			said = "A wall slid open: a hidden room, with a weapon cache and crystals."
		else
			est.hidden = (tonumber(est.hidden) or 0) + 1
			said = "The scroll is set: your next Gate has a hidden room, with extra spoils."
		end
	else
		return nil, "Nothing happens."
	end
	C.scrolls(life)[id] = C.scrollCount(life, id) - 1
	if C.scrolls(life)[id] <= 0 then
		C.scrolls(life)[id] = nil
	end
	return said, nil
end

-- ── recipes ─────────────────────────────────────────────────────────────────
-- needs: crystals = { { kind | "any", minGrade, n } }, parts = { id = n }, cores = { grade, n },
-- shards (Forge crystals), money (million won). lab: research lab tier. bench: where it's made
-- ("forge": any forge or your workshop; "assoc": the Association's bench or a research lab).
-- gives: part = { id, n } | gear = id | weapon = grade (a ★★ weapon of your class) | scroll = id
local function R(id: string, cat: string, name: string, gives: any, needs: any, extra: any?): any
	local r = { id = id, cat = cat, name = name, gives = gives, needs = needs, bench = "forge" }
	for k, v in extra or {} do
		r[k] = v
	end
	return r
end
C.CATS = { "part", "weapon", "armor", "charm", "scroll" }
C.CAT_NAMES = { part = "PARTS", weapon = "WEAPONS", armor = "ARMOR", charm = "ACCESSORIES", scroll = "SCROLLS" }
C.RECIPES = {
	-- (an ingot and a thread take one crystal of their own kind and one of any: with three of their own,
	-- one kind in six held up every weapon and the rare grades never mattered, tests/craft_pace_check)
	R("p_ingot", "part", "Mana-steel ingot", { part = { "ingot", 1 } }, { crystals = { { "stone", 1, 1 }, { "any", 1, 1 } } }),
	R("p_thread", "part", "Mana thread", { part = { "thread", 1 } }, { crystals = { { "storm", 1, 1 }, { "any", 1, 1 } } }),
	R("p_ink", "part", "Rune ink", { part = { "ink", 1 } }, { crystals = { { "shade", 1, 2 }, { "ember", 1, 1 } } }),
	R("p_paper", "part", "Scroll paper", { part = { "paper", 1 } }, { crystals = { { "frost", 1, 2 } } }),
	R("p_focus", "part", "Crystal focus", { part = { "focus", 1 } }, { crystals = { { "radiant", 3, 2 } }, cores = { 3, 1 }, money = 20 }),
	R("p_frames", "part", "Frames (2)", { part = { "frames", 2 } }, { crystals = { { "stone", 1, 3 }, { "ember", 1, 1 } } }),
	R("p_lenses", "part", "Lenses (2)", { part = { "lenses", 2 } }, { crystals = { { "radiant", 1, 3 } } }),

	R("w_e", "weapon", "E-grade weapon for your class", { weapon = 1 }, { parts = { ingot = 2 }, crystals = { { "any", 1, 4 } }, money = 2 }),
	R("w_d", "weapon", "D-grade weapon for your class", { weapon = 2 }, { parts = { ingot = 4 }, crystals = { { "any", 2, 5 } }, money = 8 }),
	R("w_c", "weapon", "C-grade weapon for your class", { weapon = 3 }, { parts = { ingot = 6 }, crystals = { { "any", 3, 6 } }, cores = { 3, 1 }, money = 30 }),
	R("w_b", "weapon", "B-grade weapon for your class", { weapon = 4 }, { parts = { ingot = 8, focus = 1 }, crystals = { { "any", 4, 7 } }, cores = { 4, 2 }, money = 120 }),
	R("w_a", "weapon", "A-grade weapon for your class", { weapon = 5 }, { parts = { ingot = 12, focus = 2 }, crystals = { { "any", 5, 8 } }, cores = { 5, 2 }, money = 550 }, { lab = 1 }),
	R("w_s", "weapon", "S-grade weapon for your class", { weapon = 6 }, { parts = { ingot = 16, focus = 3 }, crystals = { { "any", 6, 9 } }, cores = { 6, 3 }, money = 2800 }, { lab = 2 }),

	R("a_field", "armor", "Reinforced Field Coat", { gear = "gw_field_coat" }, { parts = { thread = 4, ingot = 2 }, money = 4 }),
	R("a_weave", "armor", "Mana-Weave Robe", { gear = "gw_weave_robe" }, { parts = { thread = 8 }, crystals = { { "storm", 3, 4 } }, money = 15 }),
	R("a_night", "armor", "Nightsilk Coat", { gear = "gw_nightsilk" }, { parts = { thread = 12, focus = 1 }, crystals = { { "shade", 4, 6 } }, money = 130 }),
	R("a_wyvern", "armor", "Wyvern-Scale Mail", { gear = "gw_wyvern_mail" }, { parts = { ingot = 10, focus = 2 }, crystals = { { "ember", 5, 6 } }, money = 220 }, { lab = 1 }),
	R("a_wyrm", "armor", "Wyrmbone Plate", { gear = "gw_wyrmbone" }, { parts = { ingot = 14, focus = 3 }, crystals = { { "stone", 6, 2 }, { "any", 6, 6 } }, cores = { 6, 2 }, money = 1200 }, { lab = 2 }),

	R("c_charm", "charm", "Crystal Charm", { gear = "gw_crystal_charm" }, { parts = { thread = 1 }, crystals = { { "radiant", 1, 2 } }, money = 2 }),
	R("c_core", "charm", "Boss-Core Pendant", { gear = "gw_core_pendant" }, { parts = { focus = 1 }, crystals = { { "radiant", 4, 4 } }, cores = { 4, 1 }, money = 230 }),
	R("c_score", "charm", "S-Rank Core Pendant", { gear = "gw_s_core_pendant" }, { parts = { focus = 2 }, crystals = { { "radiant", 6, 2 }, { "any", 6, 3 } }, cores = { 6, 1 }, money = 2000 }, { lab = 1 }),

	R("s_mend", "scroll", "Scroll of Mending", { scroll = "sc_mend" }, { parts = { paper = 1, ink = 1 }, crystals = { { "radiant", 1, 2 } } }, { bench = "any" }),
	R("s_edge", "scroll", "Whetstone Scroll", { scroll = "sc_edge" }, { parts = { paper = 1, ink = 1 }, crystals = { { "ember", 2, 3 } } }, { bench = "any" }),
	R("s_escape", "scroll", "Escape Scroll", { scroll = "sc_escape" }, { parts = { paper = 1, ink = 2 }, crystals = { { "storm", 2, 3 } } }, { bench = "any" }),
	R("s_map", "scroll", "Scroll of the Open Map", { scroll = "sc_map" }, { parts = { paper = 1, ink = 1 }, crystals = { { "frost", 2, 3 } } }, { bench = "any" }),
	R("s_smith", "scroll", "Scroll of the Traveling Smith", { scroll = "sc_smith" }, { parts = { paper = 1, ink = 2, ingot = 1 }, crystals = { { "stone", 3, 3 } }, money = 5 }, { bench = "any" }),
	R("s_hidden", "scroll", "Scroll of the Hidden Room", { scroll = "sc_hidden" }, { parts = { paper = 2, ink = 2 }, crystals = { { "shade", 3, 4 } }, money = 10 }, { bench = "assoc" }),
	R("s_burst", "scroll", "Scroll of Ember Burst", { scroll = "sc_burst" }, { parts = { paper = 1, ink = 2 }, crystals = { { "ember", 3, 4 } }, money = 8 }, { bench = "assoc" }),
	R("s_ward", "scroll", "Scroll of Warding", { scroll = "sc_ward" }, { parts = { paper = 2, ink = 3, focus = 1 }, crystals = { { "radiant", 4, 4 } }, money = 150 }, { bench = "assoc", lab = 1 }),
	R("s_keen", "scroll", "Scroll of the Keen Edge", { scroll = "sc_keen" }, { parts = { paper = 2, ink = 3 }, crystals = { { "ember", 4, 4 }, { "storm", 4, 2 } }, money = 90 }, { bench = "assoc", lab = 1 }),
	R("s_mastery", "scroll", "Scroll of Weapon Mastery", { scroll = "sc_mastery" }, { parts = { paper = 3, ink = 4, focus = 1 }, crystals = { { "any", 4, 8 } }, money = 300 }, { bench = "assoc", lab = 1 }),
}
for _, cls in C.CLASSES do
	local kind = ({ fighter = "ember", mage = "storm", assassin = "shade", tanker = "stone", ranger = "frost", healer = "radiant" })[cls]
	table.insert(C.RECIPES, R("s_art_" .. cls, "scroll", "Scroll of the " .. C.CLASS_NAMES[cls] .. "'s Art", { scroll = "sc_art_" .. cls }, { parts = { paper = 2, ink = 3 }, crystals = { { kind, 3, 5 } }, money = 60 }, { bench = "assoc", class = cls }))
end
-- consumables
table.insert(C.RECIPES, R("n_ration", "scroll", "Hunter's Field Ration", { scroll = "cn_ration" }, { crystals = { { "radiant", 1, 1 }, { "ember", 1, 1 } } }, { bench = "any" }))
table.insert(C.RECIPES, R("n_ironskin", "scroll", "Ironskin Tonic", { scroll = "cn_ironskin" }, { crystals = { { "stone", 2, 3 }, { "frost", 2, 1 } }, money = 3 }, { bench = "any" }))
table.insert(C.RECIPES, R("n_incense", "scroll", "Fortune Incense", { scroll = "cn_incense" }, { crystals = { { "radiant", 2, 2 }, { "storm", 2, 2 } }, money = 3 }, { bench = "any" }))
-- (more items) the capes, boots, rings and the rest that are only ever made (Hunter/WearablesMore
-- from = "craft"): cloth and leather take thread, metal and stone take ingots; B-grade and up a focus
local CLASS_KIND = { fighter = "ember", mage = "storm", assassin = "shade", tanker = "stone", ranger = "frost", healer = "radiant" }
do
	local okW, Wearables = pcall(function()
		return require(hunter:WaitForChild("Wearables")) :: any
	end)
	local SOFT = { cape = true, feet = true, hands = true, waist = true, chest = true, legs = true }
	local made = {}
	for _, from in if okW and Wearables.FROM then { Wearables.FROM.craft, Wearables.FROM.body or {} } else {} do
		for _, id in from do table.insert(made, id) end -- (and the A and S body gear, Hunter/BodyGear)
	end
	for _, id in made do
		local w = Wearables.byId[id]
		local parts: any = { [if SOFT[w.slot] then "thread" else "ingot"] = 2 * w.grade }
		if w.grade >= 4 then
			parts.focus = 1
		end
		table.insert(C.RECIPES, R("g_" .. string.sub(id, 4), "charm", w.name, { gear = id }, {
			parts = parts, crystals = { { CLASS_KIND[w.class] or "any", w.grade, 2 + w.grade } }, money = math.max(1, math.floor(Wearables.worth(id) * 0.4 + 0.5)),
		}, { wearClass = if w.class ~= "any" then w.class else nil, lab = if w.grade >= 5 then 1 else nil }))
	end
	-- named weapons a smith can make (Hunter/WeaponsMore), at two stars; only for the class that holds the family
	for _, base in { "bellringer_mace", "glass_thorn_rapier", "stormline_crossbow", "greenheart_rod", "gatebreaker_claymore", "tidecaller_staff" } do
		local w = Weapons.byId[base]
		if w then
			table.insert(C.RECIPES, R("nw_" .. base, "weapon", w.name, { gear = Weapons.gearId(base, 2, false) }, {
				parts = { ingot = 2 * w.grade, focus = w.grade - 3 }, crystals = { { CLASS_KIND[w.class] or "any", w.grade, 4 + w.grade } }, cores = { w.grade, 2 }, money = math.floor(Forge.ECONOMY.worth[w.grade] * 1.5),
			}, { class = w.class, family = w.family, lab = if w.grade >= 5 then 1 else nil }))
		end
	end
end
-- THE ISLANDS' OWN: each arc's three arms and its mantle, from what that arc leaves (IslandArcs)
do
	local MORE = require(hunter:WaitForChild("WeaponsMore")) :: any
	local PART = { saltwind = "sea_glass", jeju = "heartstone", kettlehorn = "kettle_glass" }
	-- (which island a thing to wear is from; the rest are Jeju's)
	local OF = {
		wr_glasswing_mantle = "saltwind", wr_tern_whistle = "saltwind", wr_keeper_lantern = "saltwind", wr_glass_feather = "saltwind", wr_little_tern = "saltwind",
		wr_kettle_pebble = "kettlehorn", wr_drummer_band = "kettlehorn", wr_two_spoons = "kettlehorn", wr_kettle_pup = "kettlehorn",
	}
	for _, w in MORE.ISLAND or {} do
		local cls = Weapons.byId[w.id].class
		table.insert(C.RECIPES, R("iw_" .. w.id, "weapon", w.name, { gear = Weapons.gearId(w.id, 2, false) }, {
			parts = { [PART[w.arc]] = 14, ingot = 8, focus = 2 }, crystals = { { CLASS_KIND[cls] or "any", 5, 8 } }, cores = { 5, 2 }, money = math.floor(Forge.ECONOMY.worth[6] * 0.8),
		}, { class = cls, family = w.family }))
	end
	local okW, Wearables = pcall(function()
		return require(hunter:WaitForChild("Wearables")) :: any
	end)
	for _, id in (okW and Wearables.FROM.arc) or {} do
		local isle = if Wearables.byId[id].set == "lowharbor" then "kettlehorn" else OF[id] or "jeju"
		table.insert(C.RECIPES, R("ic_" .. string.sub(id, 4), "charm", Wearables.byId[id].name, { gear = id }, {
			parts = { [PART[isle]] = 10, thread = 8, focus = 1 }, crystals = { { "any", 5, 6 } }, money = math.max(1, math.floor(Wearables.worth(id) * 0.3 + 0.5)),
		}, {}))
	end
end
C.RECIPE_BY_ID = {}
for i, r in C.RECIPES do
	r.order = i
	C.RECIPE_BY_ID[r.id] = r
end

-- how many things a life can craft in a year (a workshop of your own adds slots)
C.CRAFTS_PER_YEAR = 8
C.SLOT_CRAFTS = 4
function C.craftCap(fx: any?): number
	return C.CRAFTS_PER_YEAR + C.SLOT_CRAFTS * ((fx and fx.craftSlots) or 0)
end
local function craftBook(life: any): any
	local b = life.craftBook
	if type(b) ~= "table" or b.age ~= (life.age or 0) then
		b = { age = life.age or 0, n = 0 }
		life.craftBook = b
	end
	return b
end
function C.craftsLeft(life: any, fx: any?): number
	return math.max(0, C.craftCap(fx) - craftBook(life).n)
end

-- the weapon a "weapon for your class" recipe makes for this life (★★, plain)
function C.weaponFor(life: any, g: number): string?
	local cls = C.classOf(life)
	local best = nil
	for _, w in Weapons.list do
		local fam = Weapons.FAMILIES[w.family]
		if w.grade == g and not w.unique and not w.place and (not cls or (fam and fam.class == cls)) then
			if not best or w.id < best then
				best = w.id
			end
		end
	end
	return best and Weapons.gearId(best, 2, false) or nil
end

local function costMoney(r: any, fx: any?): number
	local m = (r.needs and r.needs.money) or 0
	return math.max(0, math.floor(m * (1 - ((fx and fx.forge) or 0)) + 0.5))
end
C.costMoney = costMoney

-- what's missing for a recipe, in plain words with where to get it (empty: it can be made)
function C.missing(sim: any, life: any, r: any, ctx: any?): { string }
	local out = {}
	local fx = ctx and ctx.fx
	local needs = r.needs or {}
	if (r.lab or 0) > ((fx and fx.lab) or 0) then
		table.insert(out, string.format("Needs a research lab (tier %d). Buy one in MY PLACES.", r.lab))
	end
	if r.class and C.classOf(life) ~= r.class then
		table.insert(out, "Only a " .. C.CLASS_NAMES[r.class] .. " can use this" .. (if r.gives.scroll then " scroll." else "."))
	elseif r.family and not SkillFilter.familyFits(r.family, C.classOf(life)) then
		table.insert(out, "Not a weapon your class holds.")
	end
	if r.gives.weapon and not C.weaponFor(life, r.gives.weapon) then
		table.insert(out, "No weapon of that grade for your class.")
	end
	local at = (ctx and ctx.at) or {}
	local lab = (fx and fx.lab) or 0
	if r.bench == "assoc" and not at.assoc and lab < 1 then
		table.insert(out, "Made at the Association's bench (the HQ desk), or anywhere once you own a research lab.")
	elseif r.bench == "forge" and not at.forge then
		table.insert(out, "Made at a forge: the city's, your home anvil, or a smithy of your own.")
	elseif r.bench == "any" and not (at.forge or at.assoc) and lab < 1 then
		table.insert(out, "Made at a forge or at the Association's bench.")
	end
	for _, c in needs.crystals or {} do
		local have = C.have(life, c[1], c[2])
		if have < c[3] then
			local what = if c[1] == "any" then "crystals of any kind" else C.KIND[c[1]].name .. " crystals"
			table.insert(out, string.format("%d more %s, grade %s or better (you have %d of %d). %s", c[3] - have, what, C.LETTERS[c[2]], have, c[3], if c[1] == "any" then "Any Gate of that rank drops them; or refine lower ones." else "From " .. C.KIND[c[1]].from .. "; or refine lower ones."))
		end
	end
	for id, n in needs.parts or {} do
		local have = C.part(life, id)
		if have < n then
			table.insert(out, string.format("%d more %s (you have %d of %d). %s", n - have, string.lower(C.PARTS[id].name), have, n, C.PARTS[id].from or "Made from crystals."))
		end
	end
	if needs.cores then
		local have = Forge.coresFrom(life, needs.cores[1])
		if have < needs.cores[2] then
			table.insert(out, string.format("%d more %s-rank monster cores or better (you have %d). A Gate's boss carries one; the Forge's SHOP sells them.", needs.cores[2] - have, C.LETTERS[needs.cores[1]], have))
		end
	end
	if (needs.shards or 0) > Forge.mats(life).crystals then
		table.insert(out, string.format("%d Forge crystals (you have %d).", needs.shards, Forge.mats(life).crystals))
	end
	local money = costMoney(r, fx)
	if (life.money or 0) < money then
		table.insert(out, "You need " .. Forge.cash(money) .. ". Gates, missions and businesses pay.")
	end
	if not r.gives.part and C.craftsLeft(life, fx) <= 0 then
		table.insert(out, string.format("You've crafted all you can this year (%d). AGE UP for more; a smithy of your own adds slots.", C.craftCap(fx)))
	end
	if r.gives.gear or r.gives.weapon then
		local id = r.gives.gear or C.weaponFor(life, r.gives.weapon)
		local def = id and sim.pack.gear[id]
		if def and ((life.gear and life.gear[def.slot] == id) or table.find(life.stash or {}, id) or table.find(life.wardrobe or {}, id)) then
			table.insert(out, "You already have one.")
		end
	end
	return out
end

-- what a recipe costs leaves the bag
local function pay(life: any, r: any, fx: any?)
	local needs = r.needs or {}
	-- (a named kind first, so that "any" never eats what another line asks for by name)
	for pass = 1, 2 do
		for _, c in needs.crystals or {} do
			if (c[1] == "any") == (pass == 2) then
				C.take(life, c[1], c[2], c[3])
			end
		end
	end
	for pid, n in needs.parts or {} do
		addPart(life, pid, -n)
	end
	Forge.take(life, { money = costMoney(r, fx), crystals = needs.shards or 0, cores = needs.cores and needs.cores[2] or 0, coreGrade = needs.cores and needs.cores[1] or 1 })
end

-- the parts a recipe lacks, made from what is in the bag: the part recipes to make first, in order
-- ({} when none is missing), or nil when that can't be done either. Tried on a copy: nothing is taken.
local PART_RECIPE: { [string]: any } = {}
for _, r in C.RECIPES do
	if r.gives.part then
		PART_RECIPE[r.gives.part[1]] = r
	end
end
local function deep(t: any): any
	if type(t) ~= "table" then
		return t
	end
	local out = {}
	for k, v in t do
		out[k] = deep(v)
	end
	return out
end
function C.plan(sim: any, life: any, r: any, ctx: any?): { any }?
	if r.gives.part or next(r.needs and r.needs.parts or {}) == nil then
		return if #C.missing(sim, life, r, ctx) == 0 then {} else nil
	end
	local fx = ctx and ctx.fx
	C.bag(life)
	local try = setmetatable({ mats = deep(life.mats), money = life.money or 0 }, { __index = life })
	-- (a quick no: with every part in hand it still can't be made)
	local rich = setmetatable({ mats = deep(life.mats), money = life.money or 0 }, { __index = life })
	for pid, n in r.needs.parts do
		addPart(rich, pid, n)
	end
	if #C.missing(sim, rich, r, ctx) > 0 then
		return nil
	end
	local steps = {}
	local ids = {}
	for pid in r.needs.parts do
		table.insert(ids, pid)
	end
	-- (the dearest first: a focus asks for good radiant crystals, an ingot for any)
	table.sort(ids, function(a, b)
		if (a == "focus") ~= (b == "focus") then
			return a == "focus"
		end
		return a < b
	end)
	for _, pid in ids do
		local q = PART_RECIPE[pid]
		while C.part(try, pid) < r.needs.parts[pid] do
			if not q or #steps >= 80 or #C.missing(sim, try, q, ctx) > 0 then
				return nil
			end
			pay(try, q, fx)
			addPart(try, pid, q.gives.part[2])
			table.insert(steps, q)
		end
	end
	return if #C.missing(sim, try, r, ctx) == 0 then steps else nil
end

function C.craft(sim: any, life: any, id: any, ctx: any?): (string?, string?)
	local r = C.RECIPE_BY_ID[tostring(id)]
	if not r or type(life) ~= "table" or not life.alive then
		return nil, "That isn't something you can craft."
	end
	local missing = C.missing(sim, life, r, ctx)
	local steps = if #missing > 0 then C.plan(sim, life, r, ctx) else {}
	if not steps then
		return nil, missing[1]
	end
	local fx = ctx and ctx.fx
	local made: string
	-- (the thing first: if it can't be given, nothing is taken)
	if r.gives.gear or r.gives.weapon then
		local gearId = r.gives.gear or C.weaponFor(life, r.gives.weapon)
		local extra = {}
		if not gearId or not sim:giveGear(life, gearId, extra) then
			return nil, "No room for it. Make space in your bag first."
		end
		made = (sim.pack.gear[gearId] and sim.pack.gear[gearId].name) or r.name
	elseif r.gives.part then
		addPart(life, r.gives.part[1], r.gives.part[2])
		made = (if r.gives.part[2] > 1 then tostring(r.gives.part[2]) .. " " else "") .. string.lower(C.PARTS[r.gives.part[1]].name)
	else
		C.giveScroll(life, r.gives.scroll, 1)
		made = C.SCROLLS[r.gives.scroll].name
	end
	for _, q in steps do
		pay(life, q, fx)
		addPart(life, q.gives.part[1], q.gives.part[2])
	end
	pay(life, r, fx)
	if not r.gives.part then
		craftBook(life).n += 1
	end
	life.flags.crafted_first = true
	return "Crafted: " .. made .. "." .. (if #steps > 0 then string.format(" %d part%s made on the way.", #steps, if #steps == 1 then "" else "s") else ""), nil
end

-- what a recipe needs, in one line
function C.needsText(r: any, fx: any?): string
	local bits = {}
	local needs = r.needs or {}
	for _, c in needs.crystals or {} do
		table.insert(bits, string.format("%d %s %s+", c[3], if c[1] == "any" then "any" else string.lower(C.KIND[c[1]].name), C.LETTERS[c[2]]))
	end
	for _, pid in C.PART_ORDER do
		local n = needs.parts and needs.parts[pid]
		if n then
			table.insert(bits, string.format("%d %s", n, string.lower(C.PARTS[pid].name)))
		end
	end
	if needs.cores then
		table.insert(bits, string.format("%d %s-rank core%s+", needs.cores[2], C.LETTERS[needs.cores[1]], if needs.cores[2] == 1 then "" else "s"))
	end
	if (needs.shards or 0) > 0 then
		table.insert(bits, needs.shards .. " Forge crystals")
	end
	local money = costMoney(r, fx)
	if money > 0 then
		table.insert(bits, Forge.cash(money))
	end
	return table.concat(bits, "  ·  ")
end

function C.view(sim: any, life: any, ctx: any?): any
	local fx = ctx and ctx.fx
	local bag = C.bag(life)
	local year = life.year or 0
	local v: any = {
		at = (ctx and ctx.at) or {},
		crystals = {}, parts = {}, recipes = {}, scrolls = {}, buffs = {},
		left = C.craftsLeft(life, fx), cap = C.craftCap(fx), ratio = C.refineRatio(fx), where = C.WHERE,
		class = C.classOf(life), total = C.total(life),
	}
	for _, k in C.KINDS do
		local row = { kind = k, name = C.KIND[k].name, color = C.KIND[k].color, from = C.KIND[k].from, n = table.clone(bag[k]), price = {}, trend = {} }
		for g = 1, 6 do
			row.price[g] = C.price(k, g, year)
			row.trend[g] = C.trend(k, g, year)
		end
		table.insert(v.crystals, row)
	end
	for _, pid in C.PART_ORDER do
		table.insert(v.parts, { id = pid, name = C.PARTS[pid].name, n = C.part(life, pid) })
	end
	for _, r in C.RECIPES do
		local missing = C.missing(sim, life, r, ctx)
		local steps = if #missing > 0 and r.needs.parts then C.plan(sim, life, r, ctx) else nil
		local ready = #missing == 0 or steps ~= nil
		local sc = r.gives.scroll and C.SCROLLS[r.gives.scroll]
		table.insert(v.recipes, {
			id = r.id, cat = r.cat, name = r.name, needs = C.needsText(r, fx), ok = ready or nil, missing = missing,
			parts = steps and #steps > 0 and #steps or nil, -- (how many parts it makes on the way)
			line = (sc and sc.line) or (r.gives.part and C.PARTS[r.gives.part[1]].line) or nil, lab = r.lab, class = r.class,
		})
	end
	local ids = {}
	for id in C.SCROLLS do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local n = C.scrollCount(life, id)
		if n > 0 then
			local def = C.SCROLLS[id]
			local okC, whyC = true, nil
			if def.use == "teach" then
				okC, whyC = C.relevant(C.classOf(life), def)
			end
			table.insert(v.scrolls, { id = id, name = def.name, kind = def.kind, line = def.line, n = n, ok = okC or nil, why = whyC })
		end
	end
	for _, b in C.buffs(life) do
		local t = C.BUFF_TRAITS[b.id]
		table.insert(v.buffs, { id = b.id, name = t and t.name or b.id, gates = b.gates })
	end
	return v
end

return C
