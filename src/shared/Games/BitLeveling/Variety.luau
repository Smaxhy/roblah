--[[
	A LIFE OF ITS OWN (BitLeveling, ORIGINAL GAME CONTENT): every life is dealt its own world,
	and a player who keeps playing keeps meeting new things. pack.variety; the engine asks it
	through small hooks (Engine/Sim, View, Party, HunterWorld; Guilds.claim):

		lifeOpts(data, opts)             before a birth (server/init.luau startLife): the era
		                                 and Gate Year this life is born in (spread wide, and
		                                 away from the last lives'), and the player's record
		atBirth(sim, life, opts, report) at birth (Sim:newLife): the deal (below)
		weight(sim, life, event, w)      a card's weight (Sim:eventWeight): what this player saw
		                                 in recent lives comes much less; what they never saw,
		                                 more. The story's own beats (chapters, canon, always,
		                                 storylines, Gate cards) are never touched.
		npcWeight(sim, life, id, w)      who of the roster is in this world (Party.rosterMeet)
		worldMode(sim, life, mode)       how this world's Gates lean (HunterWorld.modeOf)
		worldYear(sim, life, report)     this world's own headlines (HunterWorld.year)
		tokens(sim, life, ctx)           {vpPal}, {vwCity}... (Sim:render)
		prepare(sim, life, spec)         a made person, or a roster person in a dealt role
		                                 (Sim:addRelation)
		revealView(sim, life)            what the birth reveal shows (View.view: life.reveal)
		retell(sim, life, id)            which telling of an activity scene comes (Effects:
		                                 result.trigger and result.schedule; Events/Var_Retell.luau)
		onLifeEnd(sim, life, data)       after a death (server recordDeath): what this life met
		                                 goes into the player's record

	THE DEAL (VarietyData.luau has the words): a beginning (two cards of its own), an inciting
	event at 6-10 and its echo at 14-19, a teen turning point at 11-15 and its echo at 20-26,
	a first notebook (or the Journal's own), whether a grandparent moves nearby, three world twists from different slots (Gate storm
	years, a booming city, a guild feud, a festival, an awakening wave, snowy winters...), a cast of made
	people (three of a friend, a rival, a mentor and a neighbour: names, traits, a goal each,
	and a small story), which roster people live in this world and who of them is this life's
	mentor, rival and friend, which guilds rise and fall, and which sagas are open. Canon is
	fixed: its events stay on the news as they are; the deal changes only this game's own layer.

	THE RECORD (data.legacy.novelty, next to the Legacy and the collection book): small and
	bounded. For each of the last 3 lives: 3-letter codes of up to 200 cards it met (earliest
	first), up to 24 roster people, and a few short ids (beginning, inciting, first notebook,
	twists, goals, intros, roles, era, year, city, family); and one 8192-bit filter of every card ever met (1366
	letters). Under 4 KB in all, however many lives are played.
	THE LONG RECORD (data.legacy.told): the cards a life is DEALT rather than drawn (its chapters, its turning points,
	its reviews at work, who comes back, the cases, the yard), for the last LONG lives: up to 110 short codes each.
	Every list that deals them asks api.metIn and api.least, so the next lives are told something else.
]]

local D = require(script.Parent:WaitForChild("VarietyData"))
local GuildList = require(script.Parent:WaitForChild("GuildList"))
local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local HW = require(Engine:WaitForChild("HunterWorld"))
local Conditions = require(Engine:WaitForChild("Conditions"))
local Party = require(Engine:WaitForChild("Party"))

local Variety = {}

Variety.TOKENS = { vpPal = 1, vpRival = 1, vpMentor = 1, vpNeighbor = 1, vwCity = 1, vwGuild = 1, vwGuildA = 1, vwGuildB = 1 }
local TOKEN_DEFAULT = {
	vpPal = "your friend", vpRival = "your rival", vpMentor = "your mentor", vpNeighbor = "your neighbor",
	vwCity = "the city", vwGuild = "a guild", vwGuildA = "one guild", vwGuildB = "another",
}

-- how many lives back the record keeps, the cards a life leaves in it, and how much rarer a
-- card is in this life for each of the last lives that met it
local KEEP = 3
local CARD_CAP = 200
local LONG = 7 -- (lives the long record goes back)
local LONG_CAP = 110
local NPC_CAP = 24
local CARD_SEEN = { 0.06, 0.14, 0.3 }
local NPC_SEEN = { 0.15, 0.35, 0.6 }
local DEAL_SEEN = { 0.01, 0.05, 0.2 } -- a beginning, a twist, a goal: how much rarer again
-- what is dealt, by how its id begins (and a chapter's opening: hc_01_open)
local DEALT_LONG = { "ls_", "lsk_", "lsr_", "lc_", "mem_", "llw_", "llt_", "llh_", "lls_", "wy_", "ws_", "sp_", "mk_", "tq_year_", "cn_", "fyl_", "vb_", "vi_", "tl_", "ch_", "aw_", "bd_", "arc_", "tq_child_" }
-- ALREADY LIVED: a card the last lives had, that has little to choose, goes by as one line of the year (api.lived). n: for how
-- many lives. It goes by with its first answer that needs no throw and that this life may give
local LIVED = { cn_rewrite = 6, tq_child_nature = 3, tq_year_1 = 2, tq_year_3 = 3, tq_year_6 = 3, tq_year_10 = 3, tq_year_15 = 3, tq_year_20 = 3 }
local RETELL_SEEN = { 0.01, 0.03, 0.08 } -- a telling of an activity scene met 1, 2, 3 lives ago
local NEVER_SEEN = 1.6
-- the Gate Years each age is born in (wider than the calendar's own jitter). Nobody is born so
-- early that Rank Day, and the licence with it, comes after twelve (the Association opens in Year 1)
local ERA_BANDS = { before = { -30, -20 }, first_gen = { -11, -6 }, gate_year = { -1, 2 }, under = { 6, 12 }, second_wave = { 16, 22 } }
local ERA_SHORT = { before = "Before the Gates", first_gen = "First Generation", gate_year = "Year of the Gates", under = "Under the Gates", second_wave = "Second Wave" }
local SLOTS = { "gates", "place", "guilds", "society", "mana", "weather" }
local GUILD_LEAN = { 0.5, 0.75, 1, 1.3, 1.7 }

-- ── hashing: stable codes and rolls that never touch a life's own dice ─────────────────────
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local B64_INDEX = {}
for i = 1, 64 do
	B64_INDEX[string.sub(B64, i, i)] = i - 1
end

local function djb(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 4294967296
	end
	return h
end

local function sdbm(s: string): number
	local h = 0
	for i = 1, #s do
		h = (string.byte(s, i) + h * 65599) % 4294967296
	end
	return h
end

-- a 32-bit integer mix (xorshift-multiply): seeds that follow each other come out far apart
local function mul32(h: number, m: number): number
	local hi, lo = math.floor(h / 65536), h % 65536
	return ((hi * m) % 65536 * 65536 + lo * m) % 4294967296
end
local function mix32(n: number): number
	local h = math.floor(math.abs(n)) % 4294967296
	for _ = 1, 3 do
		h = bit32.bxor(h, bit32.rshift(h, 16))
		h = mul32(h, 0x045D9F3B)
	end
	return bit32.bxor(h, bit32.rshift(h, 16))
end

-- cards that always come, and so are kept out of a life's record, but for these: the deal leaves
-- them out of the lives right after one that had them (atBirth)
local OPENINGS = { kid_dream = true, tide_tin = true }

local codes: { [string]: string } = {}
local function codeOf(id: string): string
	local c = codes[id]
	if c == nil then
		local n = (djb(id) + sdbm(id) * 7) % 262144
		local a, b, d = n // 4096, (n // 64) % 64, n % 64
		c = string.sub(B64, a + 1, a + 1) .. string.sub(B64, b + 1, b + 1) .. string.sub(B64, d + 1, d + 1)
		codes[id] = c
	end
	return c
end

-- a card and its twin on the kept world line ("<id>_k") are one card to whoever reads it
local function plain(id: string): string
	return (string.gsub(id, "_k$", ""))
end

-- a number in [0, 1) for a key, the same every time
local function roll(key: string): number
	local st = { rng = Rng.seed(djb(key) * 31 + sdbm(key)) }
	Rng.next(st)
	return Rng.next(st)
end

-- the filter of every card ever met (8192 bits, two per card)
local BITS = 8192
local CELLS = math.ceil(BITS / 6)
local function bloomDecode(s: string?): { number }
	local out = table.create(CELLS, 0)
	if type(s) == "string" and #s == CELLS then
		for i = 1, CELLS do
			out[i] = B64_INDEX[string.sub(s, i, i)] or 0
		end
	end
	return out
end
local function bloomEncode(cells: { number }): string
	local parts = table.create(CELLS)
	for i = 1, CELLS do
		local v = cells[i] or 0
		parts[i] = string.sub(B64, v + 1, v + 1)
	end
	return table.concat(parts)
end
local function bloomBits(id: string): (number, number)
	return djb(id) % BITS, sdbm(id) % BITS
end
local function bloomHas(cells: { number }, id: string): boolean
	local p1, p2 = bloomBits(id)
	return bit32.btest(cells[p1 // 6 + 1], 2 ^ (p1 % 6)) and bit32.btest(cells[p2 // 6 + 1], 2 ^ (p2 % 6))
end
local function bloomAdd(cells: { number }, id: string)
	local p1, p2 = bloomBits(id)
	cells[p1 // 6 + 1] = bit32.bor(cells[p1 // 6 + 1], 2 ^ (p1 % 6))
	cells[p2 // 6 + 1] = bit32.bor(cells[p2 // 6 + 1], 2 ^ (p2 % 6))
end

local function listHas(csv: any, value: string): boolean
	return type(csv) == "string" and string.find("," .. csv .. ",", "," .. value .. ",", 1, true) ~= nil
end

-- ── the player's record ────────────────────────────────────────────────────────────────────
local function recordOf(data: any): any
	local lg = data.legacy
	if type(lg) ~= "table" then
		lg = {}
		data.legacy = lg
	end
	local n = lg.novelty
	if type(n) ~= "table" or n.v ~= 1 then
		n = { v = 1, lives = {}, ever = "" }
		lg.novelty = n
	end
	if type(n.lives) ~= "table" then
		n.lives = {}
	end
	if type(n.ever) ~= "string" then
		n.ever = ""
	end
	while #n.lives > KEEP do
		table.remove(n.lives)
	end
	return n
end

-- 1 if the last life had it in `field`, 2 the one before, ...; nil if none of the last lives did
local function recency(lives: any, field: string, value: string): number?
	for i, L in lives or {} do
		if i > KEEP then
			break
		end
		if type(L) == "table" and (L[field] == value or listHas(L[field], value)) then
			return i
		end
	end
	return nil
end

local function pickWeighted(st: any, list: { any }, weightOf: (any) -> number): any
	local ws = {}
	for i, x in list do
		ws[i] = math.max(0, weightOf(x))
	end
	local i = Rng.weighted(st, ws)
	return if i then list[i] else nil
end

-- ── lookups ────────────────────────────────────────────────────────────────────────────────
local BEGIN: { [string]: any } = {}
for _, b in D.BEGINNINGS do
	BEGIN[b.id] = b
end
local TWIST: { [string]: any } = {}
for _, t in D.TWISTS do
	TWIST[t.id] = t
end
local GUILD: { [string]: any } = {}
for _, g in GuildList do
	GUILD[g.id] = g
end

local function rosterOf(e: any): string?
	local function inResult(r: any): string?
		local a = type(r) == "table" and r.addRelation
		return if type(a) == "table" and type(a.roster) == "string" then a.roster else nil
	end
	local found = inResult(e.result)
	if found then
		return found
	end
	for _, c in e.choices or {} do
		found = inResult(c.result) or inResult(c.win) or inResult(c.lose)
		if found then
			return found
		end
	end
	return nil
end

-- a saga's first card, with nothing before it (only a licence or a class)
local function sagaOpener(e: any): boolean
	if not string.match(tostring(e.source or ""), "^Saga_") or (e.weight or 10) <= 0 then
		return false
	end
	for _, f in (e.when and e.when.flags) or {} do
		if f ~= "licensed" and string.sub(f, 1, 6) ~= "class_" then
			return false
		end
	end
	return true
end

function Variety.install(pack: any): any
	local api: any = { TOKENS = Variety.TOKENS }

	-- what every card is to the deal (built the first time it's needed)
	local ix: any = nil
	local function index(): any
		if ix then
			return ix
		end
		ix = { exempt = {}, cont = {}, meet = {}, saga = {}, twist = {}, tellings = {}, retold = {}, storied = {}, opener = {} }
		for _, e in pack.events or {} do
			local id = e.id
			-- a roster person with a story of their own (Npc_Kit's ns_ beats wait on met_<id>)
			if string.sub(id, 1, 3) == "ns_" then
				-- (a story's opener: beat 1 again, coming up by itself once they're met)
				if string.match(id, "^ns_.+_1r") and (e.weight or 0) > 0 then
					ix.opener[id] = true
				end
				for _, f in (e.when and e.when.flags) or {} do
					local npc = string.match(f, "^met_(.+)$")
					if npc then
						ix.storied[npc] = true
					end
				end
			end
			local src = tostring(e.source or "")
			if e.always or e.story or e.takesSlot or e.weight == 0 or string.sub(id, 1, 3) == "hw_" or string.match(src, "^Chapter_") or src == "Canon" then
				ix.exempt[id] = true
			end
			local w = e.when
			if w and (w.flags or w.anyFlags or w.chronicle or w.career) then
				ix.cont[id] = true
			end
			local npc = rosterOf(e)
			if npc then
				ix.meet[id] = npc
			end
			if sagaOpener(e) then
				ix.saga[id] = true
			end
			local tw = string.match(id, "^vw_(.+)_kid$") or string.match(id, "^vw_(.+)_grown$")
			if tw then
				ix.twist[id] = tw
			end
		end
		-- an activity scene and its other tellings (Events/Var_Retell.luau)
		local byId = {}
		for _, e in pack.events or {} do
			byId[e.id] = true
		end
		for base, tellings in D.RETELL do
			if byId[base] then
				local list = { base }
				for i = 1, #tellings do
					if byId[base .. "_r" .. i] then
						table.insert(list, base .. "_r" .. i)
					end
				end
				if #list > 1 then
					ix.tellings[base] = list
					for _, id in list do
						ix.retold[id] = base
					end
				end
			end
		end
		return ix
	end

	-- what this life's player met lately (decoded once per life table)
	local seenCache = setmetatable({}, { __mode = "k" })
	local function seenOf(life: any): any
		local c = seenCache[life]
		if c then
			return c
		end
		c = { cards = {}, npcs = {}, long = {}, ever = nil }
		local s = life.vary and life.vary.seen
		if type(s) == "table" then
			for i, str in s.l or {} do
				for k = 1, #str - 2, 3 do
					local code = string.sub(str, k, k + 2)
					c.long[code] = c.long[code] or i
				end
			end
			for i, str in s.c or {} do
				for k = 1, #str - 2, 3 do
					local code = string.sub(str, k, k + 2)
					if c.cards[code] == nil then
						c.cards[code] = i
					end
				end
			end
			for i, str in s.n or {} do
				for k = 1, #str - 2, 3 do
					local code = string.sub(str, k, k + 2)
					if c.npcs[code] == nil then
						c.npcs[code] = i
					end
				end
			end
			if type(s.e) == "string" and #s.e == CELLS then
				c.ever = bloomDecode(s.e)
			end
		end
		seenCache[life] = c
		return c
	end

	local function twistOf(v: any, id: string): any
		for _, t in v.twists or {} do
			if t.id == id then
				return t
			end
		end
		return nil
	end

	local function active(t: any, year: number): boolean
		return t.from == nil or (year >= t.from and year <= t.to)
	end

	-- the tokens of this life's world and people
	local function tokenTable(v: any): any
		local out = table.clone(TOKEN_DEFAULT)
		for role, p in v.people or {} do
			local def = D.PEOPLE[role]
			if def then
				out[def.token] = p.first
			end
		end
		for _, t in v.twists or {} do
			if t.city then
				out.vwCity = t.city
			end
			if t.guild then
				out.vwGuild = t.guild
			end
			if t.a then
				out.vwGuildA = t.a
			end
			if t.b then
				out.vwGuildB = t.b
			end
		end
		return out
	end
	local function fill(text: string, toks: any): string
		return (string.gsub(text, "{(%w+)}", function(k)
			return toks[k]
		end))
	end

	-- the roster: who lives in this world, and this life's mentor, rival and friend from it
	local function rosterRole(v: any, id: string): string?
		for role, rid in v.roster or {} do
			if rid == id then
				return role
			end
		end
		return nil
	end
	-- who isn't in this life's world: 3 in 10 of the people without a story of their own (the
	-- people with a story are always somewhere; anyone this life has met is there)
	local ABSENT = 0.3
	local function absent(life: any, id: string): boolean
		if index().storied[id] or life.flags["met_" .. id] then
			return false
		end
		return roll(tostring(life.id) .. "|npc|" .. id) < ABSENT
	end
	local function npcMult(life: any, id: string, roleMult: number): number
		local v = life.vary
		if rosterRole(v, id) then
			return roleMult
		end
		if absent(life, id) then
			return 0
		end
		-- (the others meet a life as often in all as the whole cast did)
		local m = if index().storied[id] then 1 else 1 / (1 - ABSENT)
		local i = seenOf(life).npcs[codeOf(id)]
		return m * (if i then NPC_SEEN[i] or 1 else 1)
	end

	-- ── before a birth ──
	function api.lifeOpts(data: any, opts: any)
		local rec = recordOf(data)
		opts.novelty = rec
		opts.told = type(data.legacy.told) == "table" and data.legacy.told or nil
		-- the life's own random stream from a well-mixed seed (MINSTD seeds that follow each
		-- other give lives that start alike: the same city, the same first rolls)
		if type(opts.seed) == "number" then
			opts.seed = mix32(opts.seed) % 2147483646 + 1
		end
		if opts.year ~= nil or opts.mode ~= nil then
			return
		end
		local st = { rng = Rng.seed((tonumber(opts.seed) or 1) * 7 + 13) }
		local last = rec.lives and rec.lives[1]
		-- where: a city this player wasn't born in lately (by population, as the Sim rolls it);
		-- not when the player or the house chose one
		local districts = pack.districts
		if opts.district == nil and opts.side == nil and type(districts) == "table" and type(districts.order) == "table" then
			local ids, w = {}, {}
			for _, id in districts.order do
				local d = districts[id]
				if type(d) == "table" then
					local r = recency(rec.lives, "d", id)
					table.insert(ids, id)
					table.insert(w, (d.birthWeight or d.population or 1) * (if r then ({ 0.15, 0.35, 0.6 })[r] else 1))
				end
			end
			local i = Rng.weighted(st, w)
			if i then
				opts.district = ids[i]
			end
		end
		-- a rolled family: none of the last three lives', while there are two others to roll
		if opts.rollOrigin and type(opts.allowedOrigins) == "table" then
			for back = 1, KEEP do
				local L = rec.lives and rec.lives[back]
				local keep = {}
				for _, id in opts.allowedOrigins do
					if type(L) ~= "table" or id ~= L.o then
						table.insert(keep, id)
					end
				end
				if #keep >= (if back == 1 then 1 else 2) then
					opts.allowedOrigins = keep
				end
			end
		end
		local eraId = opts.birthEra
		-- (a player who picked when to be born is born then, to the year: the bands below spread
		-- only the lives the world places)
		if type(eraId) == "string" and ERA_BANDS[eraId] then
			return
		end
		if not (type(eraId) == "string" and ERA_BANDS[eraId]) then
			local list = {}
			for _, e in (pack.calendar and pack.calendar.eras) or {} do
				if ERA_BANDS[e.id] then
					table.insert(list, e)
				end
			end
			local e = pickWeighted(st, list, function(e)
				local r = recency(rec.lives, "e", e.id)
				return (e.weight or 1) * (if r then ({ 0.3, 0.6, 0.85 })[r] else 1)
			end)
			eraId = e and e.id
		end
		local band = ERA_BANDS[eraId or ""]
		if band then
			opts.birthEra = eraId
			local y = Rng.int(st, band[1], band[2])
			for _ = 1, 4 do
				if not recency(rec.lives, "y", tostring(y)) then
					break
				end
				y = Rng.int(st, band[1], band[2])
			end
			opts.year = y
		end
	end

	-- ── the deal, at birth ──
	function api.atBirth(sim: any, life: any, opts: any, report: any)
		local rec = if type(opts.novelty) == "table" then opts.novelty else { lives = {}, ever = "" }
		local lives = rec.lives or {}
		local st = { rng = Rng.seed(djb(tostring(life.id) .. ":vary") + 17) }
		local v: any = { v = 1, twists = {}, people = {}, said = {}, roster = {}, guilds = {}, born = life.district }
		life.vary = v
		v.seen = { c = {}, n = {}, e = if type(rec.ever) == "string" then rec.ever else "" }
		life.gaPast = if type(rec.ga) == "table" then table.clone(rec.ga) else nil -- (whose monster: GotAway.luau)
		for i, L in lives do
			if i <= KEEP and type(L) == "table" then
				v.seen.c[i] = if type(L.c) == "string" then L.c else ""
				v.seen.n[i] = if type(L.n) == "string" then L.n else ""
			end
		end
		v.seen.l = if type(opts.told) == "table" then table.clone(opts.told) else {}
		seenCache[life] = nil
		local born = life.bornYear or life.year or 0
		local function avoid(field: string, value: string): number
			local r = recency(lives, field, value)
			return if r then DEAL_SEEN[r] else 1
		end
		local function schedule(id: string, age: number)
			if sim.eventsById[id] then
				table.insert(life.scheduled, { event = id, age = age })
			end
		end
		-- an age between lo and hi among the least taken by dealt cards so far (they each take a
		-- year's random card, so spread out they leave the years as full as they were); one more
		-- than the fewest still counts, so the same kind of card doesn't land on the same age
		-- every life (a neighbour always at 3)
		local taken = {}
		local function ageIn(lo: number, hi: number): number
			local fewest = math.huge
			for a = lo, hi do
				fewest = math.min(fewest, taken[a] or 0)
			end
			local open = {}
			for a = lo, hi do
				if (taken[a] or 0) <= fewest + 1 then
					table.insert(open, a)
				end
			end
			local best = open[Rng.int(st, 1, #open)] or lo
			taken[best] = (taken[best] or 0) + 1
			return best
		end

		-- a beginning
		local fits = {}
		for _, b in D.BEGINNINGS do
			local ok = (b.origins == nil or table.find(b.origins, life.origin) ~= nil)
				and (b.cities == nil or table.find(b.cities, life.district) ~= nil)
				and (not b.gates or born >= -1)
				and (not b.quiet or born <= -9)
			if ok then
				table.insert(fits, b)
			end
		end
		local b = pickWeighted(st, fits, function(x)
			return avoid("b", x.id)
		end)
		if b then
			v.beginning = b.id
			life.flags["vb_" .. b.id] = true
			schedule("vb_" .. b.id .. "_1", ageIn(1, 3))
			schedule("vb_" .. b.id .. "_2", ageIn(4, 7))
		end

		-- an inciting event, and its echo
		local incAge = ageIn(6, 10)
		local inc = pickWeighted(st, D.INCITING, function(x)
			return if x.gates and born + incAge < 0 then 0 else avoid("i", x.id)
		end)
		if inc then
			v.inciting = inc.id
			life.flags["vi_" .. inc.id .. "_dealt"] = true
			schedule("vi_" .. inc.id, incAge)
			schedule("vi_" .. inc.id .. "_echo", ageIn(14, 19))
		end

		-- a turning point in the teen years, and its echo
		local teenAge = ageIn(11, 15)
		local teen = pickWeighted(st, D.TEEN, function(x)
			return if x.gates and born + teenAge < 0 then 0 else avoid("nt", x.id)
		end)
		if teen then
			v.teen = teen.id
			life.flags["vn_" .. teen.id .. "_dealt"] = true
			schedule("vn_" .. teen.id, teenAge)
			schedule("vn_" .. teen.id .. "_echo", ageIn(20, 26))
		end

		-- a grandparent who moves nearby (Act_Family's fam_gran_meet) comes to some lives, and
		-- less often right after a life that had one
		local granLast = recency(lives, "x", "gran")
		if Rng.chance(st, if granLast == 1 then 0.9 elseif granLast then 0.7 else 0.15) then
			life.flags.vx_nogran = true
		end

		-- what every life used to open with: the dream of being a Hunter at six and the boat in the biscuit
		-- tin at three. A player who has just had them starts another way, and gets them back later
		do
			local before = seenOf(life).cards
			local dream, tin = before[codeOf("kid_dream")], before[codeOf("tide_tin")]
			life.flags.vx_nodream = if dream and dream <= 2 then true else nil
			life.flags.vx_notin = if tin then true else nil
		end

		-- the first notebook: one of VarietyData's, or none (then jr_notebook comes at 9)
		local jAge = ageIn(6, 8)
		local jOptions = { "jr" }
		for _, j in D.JOURNAL do
			if not j.gates or born + jAge >= 0 then
				table.insert(jOptions, j.id)
			end
		end
		local jid = pickWeighted(st, jOptions, function(x)
			return avoid("j", x)
		end)
		v.journal = jid
		if jid and jid ~= "jr" then
			life.flags["vj_" .. jid .. "_dealt"] = true
			schedule("vj_" .. jid, jAge)
		end

		-- the world's twists: three, from different slots
		local slots = table.clone(SLOTS)
		local district = sim:districtDef(life) or {}
		local country = district.country
		for _ = 1, 3 do
			if #slots == 0 then
				break
			end
			-- a slot whose twists this player hasn't had lately is likelier
			local fresh = {}
			for i, s in slots do
				local w = 0
				for _, t in D.TWISTS do
					if t.slot == s then
						w += avoid("t", t.id)
					end
				end
				fresh[i] = w
			end
			local slot = table.remove(slots, Rng.weighted(st, fresh) or Rng.int(st, 1, #slots))
			local choices = {}
			for _, t in D.TWISTS do
				if t.slot == slot then
					table.insert(choices, t)
				end
			end
			local t = pickWeighted(st, choices, function(x)
				return avoid("t", x.id)
			end)
			if t then
				local tw: any = { id = t.id }
				if t.window then
					tw.from = math.max(0, born + Rng.int(st, 2, 12))
					tw.to = tw.from + 9
				end
				if t.city == "home" then
					tw.city = district.city or district.name
					tw.district = life.district
				elseif t.city == "away" then
					local others, any = {}, {}
					for _, id in (pack.districts and pack.districts.order) or {} do
						local d = pack.districts[id]
						if d and d.city ~= district.city then
							table.insert(any, d)
							if d.country == country then
								table.insert(others, d)
							end
						end
					end
					local d = Rng.pick(st, if #others > 0 then others else any)
					tw.city = d and (d.city or d.name) or nil
				end
				if t.guild then
					local pool = {}
					for _, g in GuildList do
						if g.country == country and not g.canon then
							local okTier = if t.guild == "war" then (#(g.rivals or {}) > 0 and GUILD[g.rivals[1]] ~= nil)
								elseif t.guild == "rise" then g.tier ~= "top"
								else (g.tier == "top" or g.tier == "major")
							if okTier then
								table.insert(pool, g)
							end
						end
					end
					local g = Rng.pick(st, pool)
					if g then
						if t.guild == "war" then
							local o = GUILD[g.rivals[1]]
							tw.a, tw.b, tw.ga, tw.gb = g.short, o.short, g.id, o.id
						else
							tw.guild, tw.gid = g.short, g.id
						end
					else
						t = nil
					end
				end
				if t then
					table.insert(v.twists, tw)
					life.flags["vt_" .. t.id] = true
				end
			end
		end
		-- which guilds rise and fall over this life (the twists lean harder)
		for _, g in GuildList do
			if g.country == country and (g.tier == "top" or g.tier == "major") then
				v.guilds[g.id] = Rng.pick(st, GUILD_LEAN)
			end
		end
		for _, tw in v.twists do
			if tw.ga then
				v.guilds[tw.ga] = 1.8
				v.guilds[tw.gb] = 1.8
			elseif tw.gid then
				v.guilds[tw.gid] = if tw.id == "rising" then 3 else 0.25
			end
		end

		-- the made people: all four have a name and traits (the life's own story needs them:
		-- LifeStory.luau); three of them come with a meeting card, a goal and how it went
		local roles = table.clone(D.PEOPLE_ORDER)
		local quiet = roles[Rng.int(st, 1, #roles)]
		local usedGoals = {}
		-- (they grow up where the life does: the birth country's names, Countries.luau)
		local names = pack.names or {}
		local home = (pack.districts and pack.districts[life.district or ""]) or {}
		local country = life.bornCountry or home.country
		if names.byCountry and country and names.byCountry[country] then
			names = names.byCountry[country]
		end
		for _, role in roles do
			local p = D.PEOPLE[role]
			local first = Rng.pick(st, names.first or { "Sam" })
			-- (one name, one person: not yours, not your family's, not one of the other three's)
			local function taken(name: string): boolean
				if name == life.first then
					return true
				end
				for _, rel in life.relations or {} do
					if rel.first == name then
						return true
					end
				end
				for _, other in v.people do
					if other.first == name then
						return true
					end
				end
				return false
			end
			for _ = 1, 12 do
				if not taken(first) then
					break
				end
				first = Rng.pick(st, names.first or { "Sam" })
			end
			local traits = {}
			local order = table.clone(Party.TRAITS.order)
			for _ = 1, 2 do
				table.insert(traits, table.remove(order, Rng.int(st, 1, #order)))
			end
			local goals = {}
			for _, g in D.GOALS do
				if not (g.nots and table.find(g.nots, role)) and not usedGoals[g.id] then
					table.insert(goals, g)
				end
			end
			local goal = pickWeighted(st, goals, function(g)
				return avoid("g", g.id)
			end)
			local nums = {}
			for i = 1, #p.intros do
				nums[i] = i
			end
			local intro = pickWeighted(st, nums, function(i)
				return avoid("p", role .. i)
			end) or 1
			local meet = ageIn(p.meet[1], p.meet[2])
			v.people[role] = {
				first = first,
				last = Rng.pick(st, names.last or { "Kim" }),
				traits = traits,
				goal = goal and goal.id,
				intro = intro,
				gap = Rng.int(st, p.age[1], p.age[2]),
			}
			if role ~= quiet then
				life.flags["vp_" .. role .. "_" .. intro .. "_dealt"] = true
				schedule("vp_" .. role .. "_" .. intro, meet)
			end
			if goal and role ~= quiet then
				usedGoals[goal.id] = true
				local base = "vg_" .. role .. "_" .. goal.id
				life.flags[base .. "_dealt"] = true
				local ask = ageIn(meet + 2, meet + 4)
				local done = ageIn(ask + 3, ask + 6)
				schedule(base .. "_1", ask)
				schedule(base .. "_y", done)
				schedule(base .. "_n", done)
			end
		end

		-- the roster in this world: this life's mentor, rival and friend among them
		local mentors, peers = {}, {}
		for _, d in pack.roster or {} do
			if type(d) == "table" and type(d.id) == "string" and not d.canon and string.sub(d.id, 1, 7) ~= "npc_sg_" and type(d.born) == "number" then
				if d.born <= born - 10 then
					table.insert(mentors, d)
				end
				if math.abs(d.born - born) <= 6 then
					table.insert(peers, d)
				end
			end
		end
		local function rosterPick(list: { any }, field: string): string?
			local d = pickWeighted(st, list, function(x)
				if rosterRole(v, x.id) then
					return 0
				end
				local r = recency(lives, "r", codeOf(x.id))
				-- (someone with a story of their own is likelier: this life's mentor, rival or
				-- friend brings it with them)
				return (if r then DEAL_SEEN[r] else 1) * (if index().storied[x.id] then 3 else 1)
			end)
			return d and d.id
		end
		v.roster.mentor = rosterPick(mentors, "mentor")
		v.roster.rival = rosterPick(peers, "rival")
		v.roster.friend = rosterPick(peers, "friend")

		-- what the life's first page says about it
		if report then
			local toks = tokenTable(v)
			local names2 = {}
			for _, tw in v.twists do
				table.insert(names2, fill(TWIST[tw.id].name, toks))
			end
			if b then
				sim:push(life, report, { kind = "log", text = b.sub })
			end
			if #names2 > 0 then
				sim:push(life, report, { kind = "system", tone = "strange", text = "This world: " .. table.concat(names2, ", ") .. "." })
			end
		end
	end

	-- ── a card's weight ──
	function api.weight(sim: any, life: any, event: any, w: number): number
		local x = index()
		local id = event.id
		if x.exempt[id] then
			return w
		end
		local v = life.vary
		if v then
			local tw = x.twist[id]
			if tw then
				local t = twistOf(v, tw)
				if t and not active(t, life.year or 0) then
					return 0
				end
			end
			local npc = x.meet[id]
			if npc then
				w *= npcMult(life, npc, 3)
				if w <= 0 then
					return 0
				end
			end
			-- a person's story, once you've met them, calls louder (the deck holds this life's own
			-- cards too, and a met person's story is what makes a life its own); one this player
			-- had lately is rarer again below
			if x.opener[id] then
				w *= 2
			end
			-- this life's sagas: some aren't in its world, some call louder
			if x.saga[id] then
				local r = roll(tostring(life.id) .. "|saga|" .. id)
				if r < 0.3 then
					return 0
				elseif r > 0.7 then
					w *= 2.5
				end
			end
		end
		local seen = seenOf(life)
		local i = seen.cards[codeOf(id)]
		if i then
			local m = CARD_SEEN[i] or 1
			w *= if x.cont[id] then math.sqrt(m) else m
		elseif seen.ever and not bloomHas(seen.ever, id) then
			w *= NEVER_SEEN
		end
		return w
	end

	-- how many lives ago this player last met a card (1: the life before this one), or nil
	function api.metIn(life: any, id: string): number?
		local seen = seenOf(life)
		return seen.cards[codeOf(id)] or seen.long[codeOf(plain(id))]
	end
	-- of these ids, the ones this player has gone longest without (never met: before all of them)
	function api.least(life: any, ids: { string }): { string }
		local best, top = {}, -1
		for _, id in ids do
			local ago = api.metIn(life, id) or 99
			if ago > top then
				best, top = { id }, ago
			elseif ago == top then
				table.insert(best, id)
			end
		end
		return best
	end
	-- (Sim: a card that comes by itself and `rests`. A number: for that many lives after one that had it)
	function api.rests(life: any, e: any): boolean
		if type(e.rests) ~= "number" then
			return life.stale ~= nil and life.stale[e.id] == true
		end
		local ago = api.metIn(life, e.id)
		return ago ~= nil and ago <= e.rests
	end
	-- the year's cards, before they are dealt out (LifeStory.direct): what was lived already goes by as one line
	function api.lived(sim: any, life: any, report: any)
		for i = #life.queue, 1, -1 do
			local id = life.queue[i]
			local base = type(id) == "string" and (string.gsub(plain(id), "_r%d$", "")) or ""
			local n = LIVED[base]
			local e = n and sim.eventsById[id]
			local ago = e and api.metIn(life, base)
			if ago and ago <= n then
				for _, c in e.choices or {} do
					if c.result and (c.requires == nil or Conditions.check(c.requires, life, pack) == true) then
						table.remove(life.queue, i)
						life.history[id] = life.age
						sim:resolveOption(life, { result = c.result }, report, nil, nil)
						break
					end
				end
			end
		end
	end

	-- an activity scene with other tellings (Effects: result.trigger): the one this player met
	-- least lately, and not the one this life just saw
	-- (always: a card that comes by itself every life. It is told the same way until it has come)
	-- THE OTHER ROAD: a follow-up that opens a whole chain, and the chain that may come in its place (Sim, when it falls
	-- due). Whichever this player has gone longest without
	local ROADS = { sg_guild_02 = { "sg_guild_02", "sg_guild_b2" } }
	function api.road(life: any, id: string): string
		local ways = ROADS[id]
		if not ways then
			return id
		end
		local least = api.least(life, ways)
		if #least == 1 then
			return least[1]
		end
		return least[djb(tostring(life.id) .. "|road|" .. id) % #least + 1]
	end
	function api.retell(sim: any, life: any, id: string, always: boolean?): string
		local list = index().tellings[id]
		if not list then
			return id
		end
		local seen = seenOf(life)
		local ws = {}
		for i, tid in list do
			local w = 1
			local r = seen.cards[codeOf(tid)]
			if r then
				w *= RETELL_SEEN[r] or 1
			end
			local n = life.timesSeen and life.timesSeen[tid]
			if type(n) == "number" and n > 0 then
				w *= 0.2 ^ n
			end
			ws[i] = w
		end
		local st = { rng = Rng.seed(djb(tostring(life.id) .. "|" .. id .. "|" .. (if always then "always" else tostring(life.age))) + 11) }
		return list[Rng.weighted(st, ws) or 1]
	end

	function api.npcWeight(sim: any, life: any, id: string, w: number): number
		if not life.vary then
			return w
		end
		return w * npcMult(life, id, 4)
	end

	-- ── the world ──
	local modeCache = setmetatable({}, { __mode = "k" })
	function api.worldMode(sim: any, life: any, mode: any): any
		local v = life.vary
		if not v or #(v.twists or {}) == 0 then
			return mode
		end
		local c = modeCache[life]
		if c and c.year == life.year and c.base == mode and c.district == life.district then
			return c.out
		end
		local out = mode
		for _, t in v.twists do
			local def = TWIST[t.id]
			if def and def.mode and active(t, life.year or 0) and (t.district == nil or t.district == life.district) then
				if out == mode then
					out = table.clone(mode)
				end
				for k, m in def.mode do
					if k == "awaken" then
						out.awaken = (out.awaken or 1) * m
					elseif type(out[k]) == "number" then
						out[k] *= m
					end
				end
			end
		end
		modeCache[life] = { year = life.year, base = mode, district = life.district, out = out }
		return out
	end

	function api.worldYear(sim: any, life: any, report: any)
		local v = life.vary
		if not v then
			return
		end
		v.said = v.said or {}
		local toks = nil
		for _, t in v.twists or {} do
			local def = TWIST[t.id]
			local said = v.said[t.id]
			if def and def.news and active(t, life.year or 0) then
				local n = if type(said) == "table" then said[1] else 0
				local last = if type(said) == "table" then said[2] else -999
				if n < #def.news and (n == 0 or (life.year or 0) - last >= 5) then
					toks = toks or tokenTable(v)
					HW.addNews(life, "national", fill(def.news[n + 1], toks), "plain")
					v.said[t.id] = { n + 1, life.year or 0 }
				end
			end
		end
	end

	function api.tokens(sim: any, life: any, ctx: any)
		local v = life.vary
		if not v then
			for k, s in TOKEN_DEFAULT do
				if ctx[k] == nil then
					ctx[k] = s
				end
			end
			return
		end
		for k, s in tokenTable(v) do
			ctx[k] = s
		end
	end

	-- ── people ──
	function api.prepare(sim: any, life: any, spec: any): (any, any)
		local v = life.vary
		if spec.made then
			for _, rel in life.relations do
				if rel.made == spec.made then
					return rel, nil
				end
			end
			local p = v and v.people and v.people[spec.made]
			local out = table.clone(spec)
			if p then
				out.name = p.first .. " " .. p.last
				out.age = math.max(0, (life.age or 0) + (p.gap or 0))
				out.traits = p.traits
				out.home = life.district
			end
			return nil, out
		end
		-- a roster person this life dealt a role meets you as that (a friend, a rival, a mentor)
		if v and type(spec.roster) == "string" and spec.kind == "acquaintance" then
			local role = rosterRole(v, spec.roster)
			local older = type(spec.age) == "number" and spec.age >= (life.age or 0) + 8
			if role == "friend" or role == "rival" or (role == "mentor" and older) then
				local out = table.clone(spec)
				out.kind = role
				return nil, out
			end
		end
		return nil, spec
	end

	-- ── the birth reveal ──
	function api.revealView(sim: any, life: any): any
		local v = life.vary
		if not v then
			return nil
		end
		local toks = tokenTable(v)
		local out: any = { twists = {} }
		local b = BEGIN[v.beginning or ""]
		if b then
			out.beginning = { id = b.id, name = b.name, sub = b.sub }
		end
		for _, t in v.twists do
			local def = TWIST[t.id]
			if def then
				-- (from, to: the years a ten-year twist holds; the skyline behind the life follows them)
				table.insert(out.twists, { id = t.id, name = fill(def.name, toks), text = fill(def.text, toks), from = t.from, to = t.to })
			end
		end
		if life.bornEra and ERA_SHORT[life.bornEra] then
			out.era = { id = life.bornEra, name = ERA_SHORT[life.bornEra], year = life.bornYear }
		end
		-- (the reel flickers through some beginnings before it lands: only while it's shown)
		if (life.age or 0) == 0 then
			out.pool = {}
			for i = 1, 8 do
				local other = D.BEGINNINGS[(djb(tostring(life.id)) + i * 7) % #D.BEGINNINGS + 1]
				table.insert(out.pool, other.name)
			end
		end
		return out
	end

	-- (cards that are dealt by a list of their own, which gives what was had longest ago: the walks of a childhood, the
	-- tales, the family's and the rival's lines. Without them here that list couldn't know how long ago it was)
	local DEALT = { ch_ = true, tl_ = true, ls_ = true, lsk = true, lsr = true }
	-- ── after a death: into the record ──
	function api.onLifeEnd(sim: any, life: any, data: any)
		if type(life) ~= "table" or life.varyFolded then
			return
		end
		life.varyFolded = true
		local rec = recordOf(data)
		local x = index()
		local met = {}
		for id, age in life.history or {} do
			if (not x.exempt[id] or OPENINGS[id] or x.retold[id] or (pack.lifeLoops and pack.lifeLoops.META[id]) or DEALT[string.sub(id, 1, 3)]) and sim.eventsById[id] then
				table.insert(met, { id = id, age = tonumber(age) or 0 })
			end
			-- (a long story of a life's own, by its first card, and before everything else: the next
			-- lives are dealt another: MainStories)
			local main = pack.mainStories and pack.mainStories.META[id]
			if (main and main.beat == 1) or id == "cv_c01" or id == "sy_t01" then
				table.insert(met, { id = id, age = -1 })
			end
		end
		table.sort(met, function(a, b)
			if a.age ~= b.age then
				return a.age < b.age
			end
			return a.id < b.id
		end)
		local cards = {}
		local ever = bloomDecode(rec.ever)
		for i, m in met do
			if i <= CARD_CAP then
				table.insert(cards, codeOf(m.id))
			end
			bloomAdd(ever, m.id)
		end
		rec.ever = bloomEncode(ever)
		-- (the long record)
		local long, had = {}, {}
		local function keep(id: string)
			local code = codeOf(plain((string.gsub(id, "_r%d$", ""))))
			if not had[code] and #long < LONG_CAP then
				had[code] = true
				table.insert(long, code)
			end
		end
		for id in life.history or {} do
			if id == "hc_01_open" or id == "hc_01_open_k" then
				keep(id)
			else
				for _, p in DEALT_LONG do
					if string.sub(id, 1, #p) == p then
						keep(id)
						break
					end
				end
			end
		end
		local told = if type(data.legacy.told) == "table" then data.legacy.told else {}
		data.legacy.told = told
		table.sort(long)
		table.insert(told, 1, table.concat(long))
		while #told > LONG do
			table.remove(told)
		end
		local npcs = {}
		for _, rel in life.relations or {} do
			if type(rel.roster) == "string" and #npcs < NPC_CAP then
				table.insert(npcs, codeOf(rel.roster))
			end
		end
		local v = life.vary or {}
		local twists, goals, intros, roles = {}, {}, {}, {}
		for _, t in v.twists or {} do
			table.insert(twists, t.id)
		end
		for role, p in v.people or {} do
			if p.goal then
				table.insert(goals, p.goal)
			end
			table.insert(intros, role .. tostring(p.intro))
		end
		for _, rid in v.roster or {} do
			table.insert(roles, codeOf(rid))
		end
		table.insert(rec.lives, 1, {
			c = table.concat(cards),
			n = table.concat(npcs),
			b = v.beginning,
			i = v.inciting,
			j = v.journal,
			nt = v.teen,
			x = if life.history and life.history.fam_gran_meet then "gran" else nil,
			t = table.concat(twists, ","),
			g = table.concat(goals, ","),
			p = table.concat(intros, ","),
			r = table.concat(roles, ","),
			e = life.bornEra,
			y = tostring(life.bornYear or ""),
			d = v.born or life.district,
			o = life.origin,
		})
		while #rec.lives > KEEP do
			table.remove(rec.lives)
		end
		if pack.gotAway then
			pack.gotAway.remember(life, rec)
		end
	end

	pack.variety = api
	return api
end

return Variety
