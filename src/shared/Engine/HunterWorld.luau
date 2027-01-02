--[[
	HUNTER WORLD: the Gates as a living world (BitLeveling).

	Gates are not menu portals here. Every year of a life, the world around it makes Gates
	of its own: where they open, how strong they are, whether anyone notices, who answers,
	and whether they're cleared or break. A life is only pulled in when it's actually there
	(it lives in that city, it's a Hunter the raid calls on, it's caught in the street).
	Everything else reaches it the way it reaches real people: the news.

	Pure Luau (no Roblox services), deterministic on the life's own RNG, so the headless
	tests can live thousands of lives with it. The server's live 3D incidents use the same
	spawn/lifecycle code on a clock (server/HunterWorld.luau).

	One shared world state per life (life.gw), and one place every system reads and writes:
		life.gw = {
			mode        "normal" | "crisis"  (pack.hunterWorld.modes)
			serial      incidents made so far (ids)
			recent      the last few incidents near this life, for the incident board
			news        headlines: { year, tag, tone, text }  (local, national, world, canon)
			history     what this life lived through: { year, age, kind, rank, role, outcome }
			byEvent     [event id] = the incident a queued card is about (its {tokens})
			damage      [district id] = how hard a district was hit (heals a little a year)
			lost        [district id] = true for places the Gates took (nobody lives there)
			canonDone   [canon id] = true once a timeline entry has happened in this life
			counts      { witnessed, survived, raids, breaks, red, double, saved }
		}

	THE STAGES of a Gate (every incident runs through them; not all reach every stage):
		1 appeared    the Gate opens: place, rank, kind, environment, stability
		2 discovered  someone sees it (at once in a crowded street, days later in a forest,
		              or never, until it breaks)
		3 response    the Association measures it and decides who raids it
		4 active      a raid is organised (a guild contract, an Association call, or nobody yet)
		5 resolved / escalated   cleared, or a Dungeon Break (and maybe worse)
		6 aftermath   casualties, damage, reputations, news, what's left to rebuild

	Content hooks (pack.hunterWorld.cards): the cards a life is pulled in by are ordinary
	events with weight 0 (never rolled at random) and ids `<prefix><rank letter>`, e.g.
	hw_break_C. HunterWorld queues them and fills their {g...} tokens from the incident.
	A choice can carry `hw = "<role>"` (fought, evacuated, helped, sheltered, raided,
	declined, fled, reported, filmed, entered) so the incident knows what the player did.
]]

local Rng = require(script.Parent.Rng)
local Body = require(script.Parent.Body)
local Conditions = require(script.Parent.Conditions)
local Bag = require(script.Parent.Bag)

local HW = {}

HW.RANKS = { "E", "D", "C", "B", "A", "S" }
HW.RANK_INDEX = { E = 1, D = 2, C = 3, B = 4, A = 5, S = 6 }
HW.STAGES = { "appeared", "discovered", "response", "active", "resolved", "aftermath" }

local NEWS_LIMIT = 48
local HISTORY_LIMIT = 80
local RECENT_LIMIT = 14

-- ── defaults (a pack's hunterWorld overrides any of these) ─────────────────
HW.DEFAULT = {
	firstYear = 0, -- the year the first Gates opened
	breakDays = 7, -- an uncleared Gate breaks after this many days
	defaultMode = "normal",
	modes = {
		normal = {
			name = "Medium",
			localGates = 6, -- Gates a typical city sees in a year (the notable ones are simulated)
			rankWeights = { 46, 29, 16.5, 6, 2, 0.5 },
			cityShare = 0.1, -- share of Gates that open in populated places
			discovery = 1, -- how long remote Gates go unseen (x)
			responseDays = { 0, 2 },
			capacity = 1, -- what the Association and the guilds can field (x)
			raidFail = { 0.03, 0.05, 0.08, 0.12, 0.18, 0.3 },
			secondRaid = 0.85, -- a failed raid is tried again in time, if there's time
			contain = { 0.98, 0.95, 0.9, 0.82, 0.7, 0.5 }, -- a break is put down before it spreads
			loseZone = 0.04, -- an S-rank break that isn't contained can take the whole area
			red = 0.003, -- per Gate: it turns red when the raid goes in
			double = 0.00015, -- per Gate: there's a second dungeon inside
			exposure = 0.06, -- a life in that city is caught near a street incident
			breakExposure = 0.45,
			instability = 0,
			raidCall = 0.55, -- a working Hunter is called on for a Gate their rank fits
			maxCards = 2,
			lethality = 1,
			damageHeal = 2,
			national = 3, -- headlines from elsewhere in the country a year
			world = 2,
			eraBias = 1,
		},
		crisis = {
			name = "Hard",
			localGates = 10,
			rankWeights = { 40, 28, 18.5, 9, 3.5, 1 },
			cityShare = 0.24,
			discovery = 1.5,
			responseDays = { 0.4, 2.4 },
			capacity = 0.74,
			raidFail = { 0.05, 0.08, 0.13, 0.2, 0.3, 0.45 },
			secondRaid = 0.6,
			contain = { 0.94, 0.86, 0.74, 0.6, 0.46, 0.28 },
			loseZone = 0.18,
			red = 0.011,
			double = 0.0009,
			exposure = 0.1,
			breakExposure = 0.22,
			instability = 0.45,
			raidCall = 0.7,
			maxCards = 3,
			lethality = 1.35,
			damageHeal = 1,
			national = 5,
			world = 3,
			eraBias = 1.3,
		},
	},
	-- how busy the Gates are over the timeline (a year's local count and how high the ranks
	-- lean): { from = year, mult = x, high = extra weight on B/A/S }
	eras = { { from = 0, mult = 1, high = 0 } },
	-- what a Gate can open in or near: weight in a district comes from district.places
	places = {
		street = { name = "a street", urban = true, pop = 0.9, vis = 1 },
		plaza = { name = "a plaza", urban = true, pop = 1, vis = 1 },
		parking = { name = "a parking lot", urban = true, pop = 0.6, vis = 0.9 },
		station = { name = "a subway station", urban = true, pop = 1, vis = 1 },
		industrial = { name = "an industrial park", urban = true, pop = 0.35, vis = 0.6 },
		residential = { name = "a residential block", urban = true, pop = 0.8, vis = 0.95 },
		park = { name = "a park", urban = true, pop = 0.5, vis = 0.8 },
		construction = { name = "a construction site", urban = true, pop = 0.3, vis = 0.7 },
		riverside = { name = "the riverside", urban = true, pop = 0.45, vis = 0.75 },
		forest = { name = "a forest", urban = false, pop = 0.05, vis = 0.2 },
		mountain = { name = "a mountainside", urban = false, pop = 0.03, vis = 0.15 },
		farmland = { name = "farmland", urban = false, pop = 0.12, vis = 0.45 },
		coast = { name = "a stretch of coast", urban = false, pop = 0.1, vis = 0.4 },
	},
	envs = { "a cave", "a forest", "an old ruin", "a frozen cavern", "a swamp", "a stone maze" },
	monsters = {
		E = { "goblins" }, D = { "lycans" }, C = { "orcs" }, B = { "high orcs" }, A = { "giants" }, S = { "something nobody had a name for" },
	},
	countries = {
		home = { name = "the country", association = "the Hunter Association", capacity = 1 },
	},
	cards = {
		cityGate = "hw_city_", -- a Gate opens in the street where the life is
		raid = "hw_raid_", -- a working Hunter is called to raid one
		breakOut = "hw_break_", -- the monsters are out
		red = "hw_red_", -- the raid went in and the Gate turned red
		double = "hw_double_", -- there was a second dungeon inside
	},
	canon = {},
	-- an S-rank Gate is rare enough to make the news wherever it is
	headlineRank = 3,
}

local function cfgOf(pack: any): any
	local c = pack.hunterWorld
	if c == nil then
		return nil
	end
	if c._merged then
		return c
	end
	-- fill in what the pack leaves out (once)
	for k, v in HW.DEFAULT do
		if c[k] == nil then
			c[k] = v
		end
	end
	for id, m in c.modes do
		local base = HW.DEFAULT.modes[id] or HW.DEFAULT.modes.normal
		for k, v in base do
			if m[k] == nil then
				m[k] = v
			end
		end
	end
	c._merged = true
	return c
end
HW.config = cfgOf

function HW.enabled(sim: any): boolean
	return sim.pack.hunterWorld ~= nil
end

function HW.rankLetter(i: number): string
	return HW.RANKS[math.clamp(math.floor(i), 1, 6)]
end

-- what the clash on a card fights, by Gate rank: base, coins, power per heads. The same
-- numbers the content generator writes into the cards, so a card and the 3D world agree.
HW.FOE = {
	{ base = 4, coins = 2, coinPower = 3 }, -- E
	{ base = 8, coins = 2, coinPower = 4 }, -- D
	{ base = 13, coins = 3, coinPower = 5 }, -- C
	{ base = 19, coins = 3, coinPower = 6 }, -- B
	{ base = 28, coins = 4, coinPower = 8 }, -- A
	{ base = 42, coins = 4, coinPower = 11 }, -- S
}
function HW.foe(rank: number): any
	return HW.FOE[math.clamp(rank, 1, 6)]
end

-- ── the life's world state ─────────────────────────────────────────────────
function HW.state(life: any): any
	local gw = life.gw
	if gw == nil then
		gw = {
			mode = nil,
			serial = 0,
			recent = {},
			news = {},
			history = {},
			byEvent = {},
			damage = {},
			lost = {},
			canonDone = {},
			counts = { witnessed = 0, survived = 0, raids = 0, breaks = 0, red = 0, double = 0, saved = 0, cityGates = 0 },
		}
		life.gw = gw
	end
	return gw
end

function HW.modeOf(sim: any, life: any): (string, any)
	local cfg = cfgOf(sim.pack)
	local gw = HW.state(life)
	local id = gw.mode
	if id == nil then
		-- the world a life is born into: the difficulty picked on the start screen (when it
		-- names a world), or a game mode's own (pack.modes[].world = "crisis")
		local m = life.mode and sim:modeDef(life.mode)
		if m and m.world and cfg.modes[m.world] then
			id = m.world
		elseif sim:difficultyDef(life) and cfg.modes[sim:difficultyDef(life).world or ""] then
			id = sim:difficultyDef(life).world
		elseif life.difficulty and cfg.modes[life.difficulty] then
			id = life.difficulty
		else
			id = cfg.defaultMode
		end
		gw.mode = id
	end
	local mode = cfg.modes[id] or cfg.modes[cfg.defaultMode]
	-- (pack.variety) this life's world leans its own way: a Gate storm, a quiet decade...
	local variety = sim.pack.variety
	if variety and life.vary then
		mode = variety.worldMode(sim, life, mode)
	end
	return id, mode
end

-- the player's Hunter rank (1..6), or 0 for someone who never awakened. A pack says which
-- forms are which rank: pack.forms[id].hunterRank
function HW.playerRank(sim: any, life: any): number
	local form = sim.pack.forms and sim.pack.forms[life.form or ""]
	return (form and form.hunterRank) or 0
end

local function eraOf(cfg: any, year: number): any
	local pick = cfg.eras[1]
	for _, e in cfg.eras do
		if year >= (e.from or -math.huge) then
			pick = e
		end
	end
	return pick or { mult = 1, high = 0 }
end
HW.eraOf = eraOf

local function countryOf(cfg: any, district: any): any
	return cfg.countries[district.country or "home"] or cfg.countries.home or { name = "the country", association = "the Hunter Association", capacity = 1 }
end
HW.countryOf = countryOf

local function poisson(st: any, mean: number): number
	-- small means only (a year's Gates near one life): Knuth's method
	local l = math.exp(-mean)
	local k, p = 0, 1
	repeat
		k += 1
		p *= Rng.next(st)
	until p <= l or k > 60
	return k - 1
end

local function pickWeighted(st: any, map: any): string?
	local ids, ws = {}, {}
	for id, w in map do
		table.insert(ids, id)
	end
	table.sort(ids)
	for i, id in ids do
		ws[i] = map[id]
	end
	local i = Rng.weighted(st, ws)
	return if i then ids[i] else nil
end

-- THE LIVE CITY'S GATE RANKS (the owner: "too many high rank gates open"): the mode's mix with
-- no era lean, fitted a little to the Hunters on the server. A Gate more than one rank over
-- the strongest Hunter walking is four times rarer, one more than two over ten times rarer
-- (nobody could clear it); when the strongest is B-rank or higher, B and up open a little more
-- often. With nobody about, the mode's own mix. Returns six weights, E to S.
function HW.liveRankWeights(mode: any, playerRanks: { number }?): { number }
	local w = table.clone(mode.rankWeights)
	local top = 0
	for _, r in playerRanks or {} do
		top = math.max(top, math.clamp(math.floor(tonumber(r) or 0), 0, 6))
	end
	if top <= 0 then
		return w
	end
	for i = 1, #w do
		if i > top + 2 then
			w[i] *= 0.1
		elseif i > top + 1 then
			w[i] *= 0.25
		elseif top >= 4 and i >= 4 then
			w[i] *= 1.5
		end
	end
	return w
end

-- ── stage 1: a Gate appears ────────────────────────────────────────────────
-- ctx = { cfg, mode, year, district (def), districtId, country (def), rankBias, cityBias, kind }
function HW.spawn(st: any, ctx: any): any
	local cfg, mode = ctx.cfg, ctx.mode
	local era = eraOf(cfg, ctx.year or 0)
	-- rank: the mode's weights, leaned higher by the era (the story escalates)
	-- (ctx.rankWeights: the live city's own mix, already fitted to who is on the server)
	local w = table.clone(ctx.rankWeights or mode.rankWeights)
	local high = if ctx.rankWeights then 0 else (era.high or 0) * (mode.eraBias or 1)
	local lean = cfg.eraRank or { 0.5, 0.3, 0.2 }
	w[4] += high * lean[1]
	w[5] += high * lean[2]
	w[6] += high * lean[3]
	if ctx.minRank then
		for i = 1, ctx.minRank - 1 do
			w[i] = 0
		end
	end
	local rank = ctx.rank or Rng.weighted(st, w) or 1
	-- where: the district's own mix of places, leaned toward the streets by the mode
	local d = ctx.district or {}
	local placeMix = {}
	for id, pw in d.places or { street = 1, forest = 1 } do
		local p = cfg.places[id]
		if p then
			local urban = if p.urban then mode.cityShare * 10 else (1 - mode.cityShare) * 2
			placeMix[id] = pw * urban * (if p.urban then (ctx.cityBias or 1) else 1)
		end
	end
	local placeId = ctx.place or pickWeighted(st, placeMix) or "street"
	local place = cfg.places[placeId] or cfg.places.street
	local names = (d.placeNames and d.placeNames[placeId]) or nil
	local placeName = if names and #names > 0 then Rng.pick(st, names) else place.name
	local monsters = cfg.monsters[HW.rankLetter(rank)] or { "monsters" }
	local inc = {
		n = 0,
		year = ctx.year or 0,
		day = Rng.int(st, 1, 360),
		rank = rank,
		readRank = rank, -- what the Association's reading says
		kind = "gate",
		place = placeId,
		placeName = placeName,
		urban = place.urban == true,
		pop = math.clamp((place.pop or 0.5) * (d.population or 1), 0, 1.5),
		vis = place.vis or 0.5,
		district = ctx.districtId,
		city = d.city or d.name or "the city",
		country = d.country or "home",
		tone = d.newsTone, -- (how the city's own news sounds: a news line's `t`)
		env = Rng.pick(st, cfg.envs) or "a cave",
		monster = Rng.pick(st, monsters) or "monsters",
		stage = "appeared",
		timeline = {},
		casualties = 0,
		hunterLosses = 0,
	}
	-- the rare ones: a Gate that turns red on the raid, a dungeon with a dungeon inside.
	-- A Double Dungeon reads low (the outer dungeon is all the instruments can see).
	if ctx.kind then
		inc.kind = ctx.kind
	elseif Rng.chance(st, mode.double * (ctx.rareMult or 1)) and rank <= 4 then
		inc.kind = "double"
	elseif Rng.chance(st, mode.red * (ctx.rareMult or 1)) and rank <= 5 then
		inc.kind = "red"
	end
	if inc.kind == "double" then
		inc.readRank = math.max(1, rank)
		inc.rank = math.min(6, rank + 3) -- what's really inside
	elseif inc.kind == "red" then
		inc.rank = math.min(6, rank + 1) -- the red side is worse than the reading
	end
	table.insert(inc.timeline, { day = inc.day, stage = "appeared" })
	inc.plus = if inc.rank >= 6 and inc.kind == "gate" and (ctx.plus or 0) > 0 then ctx.plus else nil
	HW.pickDungeon(cfg, inc, ctx.avoid)
	return inc
end

-- (a pack with kinds of dungeon: pack.hunterWorld.dungeons, BitLeveling's Games/BitLeveling/
-- DungeonTypes) what is behind the Gate: by what's really inside (its true rank), where it
-- opened, how rare the place is, and whether it can be a Red Gate or a Double Dungeon. Picked
-- from the incident itself, not the life's dice (nothing else the life rolls changes), and it
-- says where the cards are: {gEnv} is the place, {gMonster} the ones who live there.
-- avoid: the kinds this Hunter has just been in (HW.kindsOf). inc.plus: a Gate above S.
function HW.pickDungeon(cfg: any, inc: any, avoid: { string }?)
	local DT = cfg and cfg.dungeons
	if type(DT) ~= "table" or type(DT.pick) ~= "function" then
		return
	end
	local key = table.concat({ tostring(inc.year), tostring(inc.day), tostring(inc.rank), tostring(inc.kind), tostring(inc.place), tostring(inc.placeName), tostring(inc.env), tostring(inc.monster), tostring(inc.district) }, "|")
	local s = 7
	for i = 1, #key do
		s = (s * 31 + string.byte(key, i)) % 2147483647
	end
	s = s % 2147483646 + 1
	local function rand(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	local id = DT.pick({ rank = inc.rank, kind = inc.kind, place = inc.place, urban = inc.urban, plus = inc.plus, avoid = avoid }, rand)
	local t = id and DT.byId and DT.byId[id]
	if t then
		inc.dungeon = id
		inc.env = t.kind or inc.env
		inc.monster = t.foes or inc.monster
	end
end

-- NO REPEATS: the kinds of place a Hunter's last twenty Gates were (gw.gateKinds, the last one last), written
-- down when a raid's card is dealt and again on the way in (the same one twice counts once). A Gate opened for one
-- Hunter is none of them (HunterLive/NextGate); one that opens by itself is none of the last four of anybody who walks
-- the city (HW.KINDS_LAST: with all twenty of everybody there would be no kind left). A party goes by the one who
-- opened the Gate.
local KINDS_KEPT = 20
HW.KINDS_LAST = 4
function HW.kindsOf(life: any): { string }
	local gw = HW.state(life)
	if type(gw.gateKinds) ~= "table" then
		gw.gateKinds = {}
	end
	return gw.gateKinds
end
function HW.noteKind(life: any, id: any)
	if type(id) ~= "string" then
		return
	end
	local list = HW.kindsOf(life)
	local at = table.find(list, id)
	if at then
		table.remove(list, at)
	end
	table.insert(list, id)
	while #list > KINDS_KEPT do
		table.remove(list, 1)
	end
end
-- the highest mark above S this life can walk into: 0, or the class upgrade it holds (Hunter/Ladder), and
-- only at S-rank itself
function HW.plusCap(sim: any, life: any): number
	if HW.playerRank(sim, life) < 6 then
		return 0
	end
	for tier = 3, 1, -1 do
		if life.flags["upgraded_" .. tier] then
			return tier
		end
	end
	return 0
end
-- what a sought S-rank Gate turns out to be: about two in five read past S, the highest mark most often.
-- A mark whose places are all fresh in memory gives way to the next one down.
function HW.plusFor(cfg: any, cap: number, avoid: { string }, roll: number, roll2: number): number?
	local DT = cfg and cfg.dungeons
	if cap <= 0 or roll >= 0.4 or type(DT) ~= "table" or not DT.candidates then
		return nil
	end
	local plus = cap - (if roll2 < 0.6 then 0 elseif roll2 < 0.85 then 1 else 2)
	for p = math.max(1, plus), 1, -1 do
		for _, t in (DT.candidates({ rank = 6, kind = "gate", plus = p })) do
			if not table.find(avoid, t.id) then
				return p
			end
		end
	end
	return nil
end

-- ── stages 2-6: run it to the end ──────────────────────────────────────────
-- ctx adds: capacity (what can answer here, x), breakDays
function HW.lifecycle(st: any, inc: any, ctx: any): any
	local mode = ctx.mode
	-- canon: about seven days is typical, but Tokyo's S-rank Gate broke in about three. Each
	-- Gate gets its own clock (ORIGINAL spread): mode.instability pulls it shorter
	local typical = ctx.breakDays or 7
	local spread = 0.62 + Rng.next(st) * 0.62 - (mode.instability or 0) * 0.22
	local breakDays = math.max(2.5, typical * spread - (inc.rank >= 6 and 1 or 0))
	inc.breakDays = math.floor(breakDays * 10) / 10
	local cap = math.max(0.15, ctx.capacity or 1)
	local r = inc.readRank
	local trueRank = inc.rank
	local function mark(day: number, stage: string, note: string?)
		inc.stage = stage
		table.insert(inc.timeline, { day = math.floor(day * 10) / 10, stage = stage, note = note })
	end

	-- 2. discovery: a crowded street sees it at once; a forest may never, until it breaks
	local unseen = (1 - inc.vis) * (1.4 - math.min(1, inc.pop))
	local findDays = if inc.urban and inc.pop >= 0.5 then 0 else unseen * 4 * (mode.discovery or 1) * (0.3 + Rng.next(st) * 1.1)
	inc.foundDay = findDays
	if findDays >= breakDays then
		-- nobody knew it was there
		inc.unseen = true
		mark(breakDays, "escalated", "unseen")
	else
		mark(findDays, "discovered")
		-- 3. response: measure it, decide who raids it (higher ranks take longer to field)
		local lo, hi = mode.responseDays[1], mode.responseDays[2]
		local delay = (lo + Rng.next(st) * (hi - lo)) * (1 + (r - 1) * 0.18) / cap
		if r >= 6 then
			delay += 1 + Rng.next(st) * 2 -- an S-rank raid needs the top guilds together
		end
		if inc.urban then
			delay *= 0.7 -- a Gate in a street gets people there faster
		end
		inc.responseDay = findDays + delay
		mark(inc.responseDay, "response")
		-- 4. active: a raid
		local raidDay = inc.responseDay + 0.3 + Rng.next(st) * 0.8
		if raidDay >= breakDays then
			inc.late = true
			mark(breakDays, "escalated", "late")
		else
			mark(raidDay, "active")
			inc.raidDay = raidDay
			if inc.kind == "red" then
				-- the raid went in and the Gate turned red: nobody else can go in, and the way
				-- out is shut until its boss dies. It's decided inside.
				local live = math.clamp(0.75 - (trueRank - r) * 0.2 - (trueRank - 1) * 0.06, 0.05, 0.9) * math.sqrt(cap)
				inc.redSurvived = Rng.chance(st, live)
				inc.hunterLosses = if inc.redSurvived then Rng.int(st, 1, 4 + trueRank) else Rng.int(st, 6, 14 + trueRank * 2)
				mark(raidDay + 0.5, "resolved", if inc.redSurvived then "red_survived" else "red_lost")
				inc.outcome = if inc.redSurvived then "red_survivors" else "red_lost"
			elseif inc.kind == "double" then
				local live = math.clamp(0.25 * math.sqrt(cap), 0.03, 0.4)
				inc.doubleSurvived = Rng.chance(st, live)
				inc.hunterLosses = Rng.int(st, 5, 16)
				mark(raidDay + 0.4, "resolved", if inc.doubleSurvived then "double_survived" else "double_lost")
				inc.outcome = if inc.doubleSurvived then "double_survivors" else "double_lost"
			else
				local fail = mode.raidFail[trueRank] / math.sqrt(cap)
				if Rng.chance(st, fail) then
					inc.hunterLosses = Rng.int(st, 1, 3 + trueRank)
					mark(raidDay + 0.2, "active", "raid_failed")
					-- a second team, if there's time and someone to send
					local again = raidDay + 0.8 + Rng.next(st) * 1.6 / cap
					if again < breakDays and Rng.chance(st, mode.secondRaid * math.sqrt(cap)) then
						inc.raidDay = again
						mark(again, "resolved", "cleared_second")
						inc.outcome = "cleared"
					else
						mark(breakDays, "escalated", "raid_failed")
						inc.late = true
					end
				else
					mark(raidDay + 0.2, "resolved", "cleared")
					inc.outcome = "cleared"
				end
			end
		end
	end

	-- 5b. escalation: a Dungeon Break
	if inc.outcome == nil then
		inc.broke = true
		local contain = mode.contain[trueRank] * math.sqrt(cap)
		-- an unseen Gate's break is found by its victims: the response starts late
		if inc.unseen then
			contain *= 0.85
		end
		local severity = trueRank
		local people = inc.pop * (if inc.urban then 1 else 0.3)
		if Rng.chance(st, contain) then
			inc.outcome = "break_contained"
			inc.casualties = math.floor(people * severity * severity * (0.5 + Rng.next(st)) * (if inc.unseen then 2 else 1))
			mark(breakDays + 0.5 + severity * 0.2 / cap, "resolved", "contained")
		else
			inc.casualties = math.floor(people * severity * severity * (3 + Rng.next(st) * 6) + severity * 4)
			if trueRank >= 6 and Rng.chance(st, mode.loseZone) then
				inc.outcome = "zone_lost"
				mark(breakDays + 3, "escalated", "zone_lost")
			else
				inc.outcome = "break_spread"
				mark(breakDays + 1 + severity * 0.6 / cap, "resolved", "spread")
			end
		end
		inc.hunterLosses += Rng.int(st, 0, severity * 2)
	end
	mark((inc.timeline[#inc.timeline] or { day = 0 }).day + 1, "aftermath")
	return inc
end

-- how bad an incident is for the place it happened (feeds damage and the news)
function HW.severity(inc: any): number
	local base = ({ cleared = 0, red_survivors = 1, red_lost = 2, double_survivors = 1, double_lost = 2, break_contained = 2, break_spread = 5, zone_lost = 12 })[inc.outcome or "cleared"] or 0
	return base * inc.rank
end

-- ── words ──────────────────────────────────────────────────────────────────
local function rankWord(i: number): string
	return HW.rankLetter(i) .. "-rank"
end
HW.rankWord = rankWord

local function article(word: string): string
	local first = string.sub(word, 1, 1)
	-- "an E-rank", "an S-rank", "an A-rank" (letters said with a vowel sound)
	if string.find("AEFHILMNORSX", first, 1, true) then
		return "an " .. word
	end
	return "a " .. word
end
HW.article = article

-- fill {tokens} in a line from a table (lines in pack.hunterWorld.lines use the g-tokens)
local function fill(line: string, t: any): string
	return (string.gsub(line, "{(%w+)}", function(k)
		local v = t[k]
		return if v ~= nil then tostring(v) else "{" .. k .. "}"
	end))
end

-- the {g...} tokens a card about this incident can use. `situation` picks the lines (the
-- card's kind: city, raid, break, red, double); st is an RNG (the life), so the same kind of
-- card reads differently every time it comes up.
-- (a card opens with its scene: the lines are written to follow a time of day as well)
local function capital(line: string): string
	return string.upper(string.sub(line, 1, 1)) .. string.sub(line, 2)
end
HW.capital = capital
-- (and so does each sentence of it: "...by the stairs. A B-rank reading.")
local function sentences(line: string): string
	return (string.gsub(line, "([^%.][%.%?!] +)(%l)", function(before: string, first: string): string
		return before .. string.upper(first)
	end))
end

function HW.tokens(inc: any, cfg: any, situation: string?, st: any?, prank: number?): any
	local country = cfg.countries[inc.country] or cfg.countries.home or {}
	local rw = rankWord(inc.readRank)
	-- (a Gate above S says so wherever its rank is said)
	local DP = inc.plus and cfg.dungeons and cfg.dungeons.PLUS and cfg.dungeons.PLUS[inc.plus]
	if DP then
		rw = DP.mark .. " rank"
	end
	local t = {
		gRank = rw,
		gARank = article(rw),
		gTrueRank = if DP then rw else rankWord(inc.rank),
		gPlace = inc.placeName,
		gCity = inc.city,
		gCountry = country.name or "the country",
		gAssoc = country.association or "the Hunter Association",
		gGuild = inc.guild or country.guild or "a guild",
		gMonster = inc.monster,
		gEnv = inc.env,
		gDead = tostring(inc.casualties or 0),
		gScene = "",
		gCrowd = "",
		gTime = "",
		gWarn = "",
		-- (a pack with kinds of dungeon: what the scouts saw inside, and its name)
		gInside = "",
		gDungeon = "",
		-- (pack.fallout) what's at stake if nobody goes, and how likely it is that somebody else does
		gStake = "",
		gSkip = "",
	}
	local DT = cfg.dungeons
	if inc.dungeon and type(DT) == "table" and type(DT.cardLine) == "function" then
		t.gInside = DT.cardLine(inc.dungeon)
		t.gDungeon = DT.title(inc.dungeon) or ""
	end
	-- (guilds) who holds the licence: pack.hunterWorld.guilds (Games/BitLeveling/Guilds.luau)
	t.gOwner = inc.ownerName or t.gAssoc
	t.gOwnerLine = if cfg.guilds and cfg.guilds.ownerLine then cfg.guilds.ownerLine(inc) else ""
	t.gdFee = "0"
	t.gOwnerShort = inc.ownerShort or t.gOwner
	local lines = cfg.lines or {}
	local function pickLine(pool: any): string
		if type(pool) ~= "table" or #pool == 0 then
			return ""
		end
		local line = if st then Rng.pick(st, pool) else pool[1]
		return sentences(fill(line, t))
	end
	t.gTime = pickLine(lines.times)
	local sit = situation and lines[situation]
	if sit then
		-- a place can have its own openings (lines.city.station...), or the situation's own
		t.gScene = capital(pickLine((sit.byPlace and sit.byPlace[inc.place]) or sit.scenes))
		t.gCrowd = pickLine(if cfg._crisisLines and sit.crowdCrisis then sit.crowdCrisis else sit.crowd)
	end
	-- the warning the reading gives a Hunter who doesn't fit it
	local w = lines.warnings
	if w and prank ~= nil then
		local gap = inc.readRank - prank
		if prank <= 0 then
			t.gWarn = pickLine(w.civilian)
		elseif gap >= 2 then
			t.gWarn = pickLine(w.deadly)
		elseif gap == 1 then
			t.gWarn = pickLine(w.above)
		elseif gap <= -2 then
			t.gWarn = pickLine(w.below)
		elseif lines.short then
			pickLine(w.even)
		else
			t.gWarn = pickLine(w.even)
		end
	end
	-- (lines.short: a Gate card is read a hundred times in a life. The one thing that's different this
	-- time is said, not three: a warning that matters, or what the street's doing, or what's inside)
	if lines.short and situation ~= "red" and situation ~= "double" and (t.gWarn ~= "" or t.gInside ~= "") then
		t.gCrowd = ""
	end
	if lines.short and situation == "raid" then
		-- (you were rung up about it, so what time it was doesn't matter; and with a warning to read,
		-- the inside is only named)
		t.gTime = ""
		if t.gWarn ~= "" and t.gDungeon ~= "" then
			t.gInside = "Inside: " .. t.gDungeon .. "."
		end
		if not (inc.owner or inc.ownerName or inc.auction) then
			t.gOwnerLine = "" -- (its title says it's the Association's)
		end
	end
	-- (guilds) a raid card ends with who holds the licence (in {gWarn}: a card saved before the
	-- guilds keeps its own words)
	-- (only when it's news: on the open roster, or your own guild's, the card's first line says so)
	if situation == "raid" and t.gOwnerLine ~= "" and inc.owner ~= "own" and inc.owner ~= "player" and (inc.ownerName or inc.auction) then
		t.gWarn = if t.gWarn ~= "" then t.gWarn .. " " .. t.gOwnerLine else t.gOwnerLine
	end
	return t
end

-- ── the news's words for a Gate ────────────────────────────────────────────
-- A pack can give the news pools of lines (pack.hunterWorld.news: Games/BitLeveling/NewsLines):
-- a pool of headlines for each way a Gate ends, and short blurbs to follow one. A line can say
-- when it fits (the rank, the place, the country, the year, the mode, who was hurt), and a
-- life never reads the same line twice in a row. The picks come from a stream of the life's
-- own (gw.newsPick, seeded once from the life's RNG), so a replay reads the same news and the
-- life's own dice are never touched. Without a life (the live server) the Gate itself seeds it.

local function eraWord(year: number): string
	if year <= 1 then
		return "first"
	elseif year <= 7 then
		return "settled"
	elseif year <= 12 then
		return "story"
	end
	return "after"
end

local function capFirst(s: string): string
	return (string.gsub(s, "^%l", string.upper))
end

-- which pool an incident's headline comes from
local function newsPool(inc: any): string
	local o = inc.outcome
	if o == "break_contained" and inc.unseen then
		return "break_unseen"
	elseif o == "cleared" or o == nil then
		return if (inc.readRank or 1) >= 6 then "s_cleared" else "cleared"
	end
	return o
end

local POOL_TONE = {
	cleared = "plain", s_cleared = "good",
	break_contained = "danger", break_unseen = "danger", break_spread = "danger", zone_lost = "danger",
	red_lost = "strange", red_survivors = "strange", double_lost = "strange", double_survivors = "strange",
}

-- what a line can ask of the Gate
local function newsFacts(inc: any, cfg: any, life: any?): any
	local r = inc.readRank or inc.rank or 1
	local mode = if life and life.gw then life.gw.mode else (if cfg._crisisLines then "crisis" else "normal")
	return {
		c = if (inc.casualties or 0) > 0 then "some" else "none",
		hl = if (inc.hunterLosses or 0) > 0 then "some" else "none",
		r = if r <= 2 then "low" elseif r <= 4 then "mid" else "high",
		u = inc.urban == true,
		m = mode,
		e = eraWord(inc.year or 0),
		k = inc.country or "home",
		g = inc.guild ~= nil,
		t = inc.tone or "calm",
	}
end

local function newsFits(line: any, facts: any): boolean
	for k, v in line do
		if type(k) == "string" and facts[k] ~= v then
			return false
		end
	end
	-- a line that counts the lost is only for a Gate that lost someone
	local text = line[1]
	if facts.c ~= "some" and string.find(text, "{people}", 1, true) then
		return false
	end
	if facts.hl ~= "some" and (string.find(text, "{hunters}", 1, true) or string.find(text, "{lost}", 1, true)) then
		return false
	end
	return true
end

-- a weighted pick among the lines that fit, never `last` while another fits (a headline that
-- asks more of the Gate is a little likelier: the place and the year show through; `flat`
-- weighs every line the same)
local function newsPick(st: any, lists: { any }, facts: any, last: { [string]: boolean }, flat: boolean?): string?
	local cands, weights, fallback = {}, {}, nil
	for _, pool in lists do
		for _, line in pool do
			if newsFits(line, facts) then
				fallback = fallback or line[1]
				if not last[line[1]] then
					local w = 1
					if not flat then
						for k in line do
							if type(k) == "string" then
								w += 1
							end
						end
					end
					table.insert(cands, line[1])
					table.insert(weights, w)
				end
			end
		end
	end
	if #cands == 0 then
		return fallback
	end
	return cands[Rng.weighted(st, weights) or 1]
end

-- the stream the news draws from
local function newsStream(inc: any, life: any?): any
	if life then
		local gw = HW.state(life)
		if type(gw.newsPick) ~= "table" or type(gw.newsPick.rng) ~= "number" then
			gw.newsPick = { rng = Rng.seed((life.rng or 1) + 7919), last = {} }
		end
		return gw.newsPick
	end
	local key = table.concat({ tostring(inc.n or inc.id or 0), tostring(inc.day or 0), tostring(inc.year or 0), tostring(inc.placeName or ""), tostring(inc.outcome or "") }, "|")
	local s = 7
	for i = 1, #key do
		s = (s * 31 + string.byte(key, i)) % 2147483647
	end
	return { rng = Rng.seed(s) }
end

local function newsTokens(inc: any, cfg: any): any
	local rw = rankWord(inc.readRank or inc.rank or 1)
	local country = cfg.countries[inc.country] or cfg.countries.home or {}
	local assoc = country.association or "the Hunter Association"
	local guild = inc.guild or "a raid team"
	local monster = inc.monster or "monsters"
	local dead, lost = inc.casualties or 0, inc.hunterLosses or 0
	return {
		rank = rw,
		aRank = article(rw),
		ARank = capFirst(article(rw)),
		where = tostring(inc.placeName) .. ", " .. tostring(inc.city),
		place = tostring(inc.placeName),
		city = tostring(inc.city),
		country = country.name or "the country",
		assoc = assoc,
		Assoc = capFirst(assoc),
		guild = (string.gsub(guild, "^The Association", "the Association")), -- (it stands in the middle of a line)
		Guild = capFirst(guild),
		monster = monster,
		Monster = capFirst(monster),
		env = inc.env or "a dungeon",
		people = if dead == 1 then "1 person" else tostring(dead) .. " people",
		hunters = if lost == 1 then "1 Hunter" else tostring(lost) .. " Hunters",
		lost = tostring(lost),
	}
end

-- the old one-line headlines: a pack with no news lines of its own
local function plainHeadline(inc: any, cfg: any): (string, string)
	local rw = rankWord(inc.readRank)
	local where = inc.placeName .. ", " .. inc.city
	local country = cfg.countries[inc.country] or {}
	local o = inc.outcome
	if o == "zone_lost" then
		return string.format("CATASTROPHE: an S-rank Dungeon Break overruns %s. The area is being evacuated and sealed.", inc.city), "danger"
	elseif o == "break_spread" then
		return string.format("DUNGEON BREAK at %s: %s monsters spread before Hunters could contain them. %d lost.", where, rw, inc.casualties), "danger"
	elseif o == "break_contained" then
		if inc.unseen then
			return string.format("An unreported %s Gate near %s broke. Hunters contained it; %d lost.", rw, where, inc.casualties), "danger"
		end
		return string.format("Dungeon Break contained at %s (%s). %d lost.", where, rw, inc.casualties), "danger"
	elseif o == "red_lost" then
		return string.format("A %s raid at %s has not come out. The Association says the Gate turned red.", rw, where), "strange"
	elseif o == "red_survivors" then
		return string.format("Survivors walk out of a Red Gate at %s. %d Hunters did not.", where, inc.hunterLosses), "strange"
	elseif o == "double_lost" or o == "double_survivors" then
		return string.format("A low-rank raid at %s ended in disaster. The Association is investigating what was inside.", where), "strange"
	end
	if inc.readRank >= 6 then
		return string.format("S-RANK GATE at %s. %s fielded its top guilds; the Gate is closed.", where, country.association or "The Association"), "good"
	end
	return string.format("%s Gate at %s cleared by %s.", rw, where, inc.guild or "a raid team"), "plain"
end

-- the headline, its tone, and a blurb to follow it (or nil)
local function headlineOf(inc: any, cfg: any, scope: string?, life: any?): (string, string, string?)
	local news = cfg.news
	local pool = newsPool(inc)
	if type(news) ~= "table" or type(news.headlines) ~= "table" or type(news.headlines[pool]) ~= "table" then
		local text, tone = plainHeadline(inc, cfg)
		return text, tone, nil
	end
	local st = newsStream(inc, life)
	local facts = newsFacts(inc, cfg, life)
	st.last = st.last or {}
	local seen = st.last
	local tokens = newsTokens(inc, cfg)
	local line = newsPick(st, { news.headlines[pool] }, facts, { [seen[pool] or ""] = true, [seen._any or ""] = true })
	if line == nil then
		local text, tone = plainHeadline(inc, cfg)
		return text, tone, nil
	end
	seen[pool] = line
	seen._any = line
	local blurb = nil
	local group = news.groups and news.groups[pool]
	local blurbs = news.blurbs
	if blurbs and Rng.chance(st, news.blurbChance or 0.7) then
		local b = newsPick(st, { (group and blurbs[group]) or {}, blurbs.any or {} }, facts, { [seen._blurb or ""] = true }, true)
		if b then
			seen._blurb = b
			blurb = fill(b, tokens)
		end
	end
	return fill(line, tokens), POOL_TONE[pool] or "plain", blurb
end

-- the news's line on an incident (and, for a pack with kinds of dungeon, what was inside a Gate
-- that was gone into). `life`, when there is one, keeps a life's news from repeating itself.
function HW.headline(inc: any, cfg: any, scope: string?, life: any?): (string, string)
	local text, tone, blurb = headlineOf(inc, cfg, scope, life)
	local DT = cfg and cfg.dungeons
	local o = inc.outcome
	if inc.dungeon and type(DT) == "table" and type(DT.title) == "function" and o ~= "zone_lost" and o ~= "break_spread" and o ~= "break_contained" then
		local name = DT.title(inc.dungeon)
		if name then
			text ..= " Inside: " .. name .. "."
		end
	end
	if blurb then
		text ..= " " .. blurb
	end
	return text, tone
end

-- ── news, history ──────────────────────────────────────────────────────────
function HW.addNews(life: any, tag: string, text: string, tone: string?, extra: any?)
	local gw = HW.state(life)
	table.insert(gw.news, { year = life.year, age = life.age, tag = tag, tone = tone or "plain", text = text, canon = extra and extra.canon or nil, n = extra and extra.n or nil })
	while #gw.news > NEWS_LIMIT do
		table.remove(gw.news, 1)
	end
end

function HW.addHistory(life: any, entry: any)
	local gw = HW.state(life)
	entry.year = entry.year or life.year
	entry.age = entry.age or life.age
	-- a serial, so readers can count past the history's cap (the Hunter's Journal does)
	gw.hn = (gw.hn or 0) + 1
	entry.hn = gw.hn
	table.insert(gw.history, entry)
	while #gw.history > HISTORY_LIMIT do
		table.remove(gw.history, 1)
	end
end

local function remember(gw: any, inc: any)
	table.insert(gw.recent, {
		dungeon = inc.dungeon,
		n = inc.n,
		year = inc.year,
		rank = inc.readRank,
		trueRank = inc.rank,
		kind = inc.kind,
		place = inc.placeName,
		city = inc.city,
		district = inc.district, -- (the skyline behind the life: client/BackdropSkyline)
		outcome = inc.outcome,
		dead = inc.casualties,
		lost = inc.hunterLosses,
		broke = inc.broke == true,
		unseen = inc.unseen == true,
		stages = #inc.timeline,
		player = inc.player,
		owner = inc.owner, -- (guilds) the licence: a guild id, or nil (the roster)
		ownerName = inc.ownerName,
		auction = inc.auction,
		claimed = inc.theme ~= nil or nil, -- (the guilds saw it: no owner means the roster's)
	})
	while #gw.recent > RECENT_LIMIT do
		table.remove(gw.recent, 1)
	end
end

-- ── the year ───────────────────────────────────────────────────────────────
-- what can answer a Gate in this life's district (x): the country, the district's own
-- Hunters, the mode, and how stretched everyone already is this year
local function capacityFor(cfg: any, mode: any, district: any, strain: number): number
	local country = countryOf(cfg, district)
	return (country.capacity or 1) * (district.hunters or 1) * (mode.capacity or 1) / (1 + strain * 0.12)
end
HW.capacityFor = capacityFor

-- a card's id: <prefix><rank letter>, and <prefix><letter>_h for a Hunter when the pack has one
local function cardFor(cfg: any, sim: any, prefix: string, rank: number, hunter: boolean?): string?
	local id = prefix .. HW.rankLetter(rank)
	if hunter and sim.eventsById[id .. "_h"] then
		return id .. "_h"
	end
	if sim.eventsById[id] then
		return id
	end
	return nil
end

-- queue a card about an incident: its tokens are kept by event id until the card is up
local function queueCard(sim: any, life: any, eventId: string, inc: any, role: string)
	local gw = HW.state(life)
	local cfg = cfgOf(sim.pack)
	local situation = string.match(eventId, "^hw_(%a+)_") or "city"
	cfg._crisisLines = gw.mode == "crisis"
	local tokens = HW.tokens(inc, cfg, situation, life, HW.playerRank(sim, life))
	cfg._crisisLines = nil
	-- a raid's opening says who called (the roster, your guild, your own licence), and what
	-- the Association asks for the Gate's licence
	tokens.gFee = tostring((cfg.licence and cfg.licence[inc.readRank]) or 0)
	local call = string.match(eventId, "^hw_raid_%a_(%a+)$") or "roster"
	-- (guilds) your own guild's Gate: the guild in its lines is the rival it outbid (Guilds.sought)
	if (call == "guild" or call == "own") and inc.rival then
		tokens.gGuild = inc.rival
	end
	local byCall = situation == "raid" and cfg.lines and cfg.lines.raid and cfg.lines.raid.byCall
	local pool = byCall and byCall[call]
	if type(pool) == "table" and #pool > 0 then
		tokens.gScene = sentences(capital(fill(Rng.pick(life, pool), tokens)))
	end
	gw.byEvent[eventId] = { n = inc.n, role = role, tokens = tokens, inc = {
		n = inc.n, rank = inc.rank, readRank = inc.readRank, kind = inc.kind, place = inc.placeName, city = inc.city,
		outcome = inc.outcome, dead = inc.casualties, year = inc.year, district = inc.district, broke = inc.broke == true,
		-- (the Hunter's Journal) the kind of Gate it is (Guilds.THEMES), for its history entry
		theme = inc.theme or (if cfg and cfg.guilds and cfg.guilds.themeOf then cfg.guilds.themeOf(inc) else nil),
		dungeon = inc.dungeon, bigHunt = inc.bigHunt, plus = inc.plus,
	} }
	-- (pack.fallout: Games/BitLeveling/Fallout.luau) who lives there, and what happens if you don't go
	if sim.pack.fallout then
		sim.pack.fallout.dress(sim, life, inc, gw.byEvent[eventId], situation)
	end
	if role == "raider" then
		HW.noteKind(life, inc.dungeon)
	end
	life.flags["hw_on_" .. eventId] = true
	table.insert(life.queue, eventId)
end
HW.queueCard = queueCard

-- the canon timeline: what happens this year, to everyone, and to the people who are there
local function canonYear(sim: any, life: any, report: any, cfg: any)
	local gw = HW.state(life)
	local d = sim:districtDef(life)
	for _, c in cfg.canon do
		if not gw.canonDone[c.id] and life.year >= c.year and life.year <= (c.untilYear or c.year) then
			local reaches = true
			if c.onlyIf and not life.flags[c.onlyIf] then
				reaches = false
			end
			if c.notIf and life.flags[c.notIf] then
				reaches = false
			end
			if reaches then
				gw.canonDone[c.id] = true
				-- the news, for everyone the news reaches (public events only)
				if c.public ~= false and c.headline then
					local here = c.country == nil or c.country == d.country
					local text = c.headline
					if not here then
						-- foreign news: its own line, or the headline under the country's name
						local from = cfg.countries[c.country]
						text = c.abroad or string.format("From %s: %s", (from and from.name) or "abroad", c.headline)
					end
					HW.addNews(life, "canon", text, c.tone or "plain", { canon = c.id })
					sim:push(life, report, { kind = "world", text = "NEWS: " .. text })
				end
				-- what it does to the world
				local fx = c.effect or {}
				if fx.lose then
					gw.lost[fx.lose] = true
				end
				if fx.restore then
					gw.lost[fx.restore] = nil
				end
				if fx.damage then
					for id, n in fx.damage do
						gw.damage[id] = (gw.damage[id] or 0) + n
					end
				end
				if fx.flag then
					life.flags[fx.flag] = true
				end
				-- the people who are there live it (a card of the pack's own)
				local there = c.firsthand and sim.eventsById[c.firsthand]
				if there then
					local inPlace = (c.district == nil or c.district == life.district or (type(c.district) == "table" and table.find(c.district, life.district) ~= nil))
						and (c.country == nil or c.country == d.country)
					if inPlace and life.alive and life.age >= (c.minAge or cfg.minCardAge or 13) then
						life.flags["hw_on_" .. c.firsthand] = true
						local variety = sim.pack.variety
						table.insert(life.queue, if variety and variety.retell then variety.retell(sim, life, c.firsthand) else c.firsthand)
					elseif inPlace and life.alive and c.young then
						-- (somebody too small for the card: it goes by as one line, and the world is the same afterwards)
						life.flags[c.young.flag] = true
						sim:push(life, report, { kind = "log", text = c.young.text })
					end
				end
			end
		end
	end
end

-- a life living in a place the Gates took is moved out (an evacuation, not a choice)
local function evacuate(sim: any, life: any, report: any, cfg: any)
	local gw = HW.state(life)
	if not gw.lost[life.district] then
		return
	end
	local here = sim:districtDef(life)
	local options = {}
	for _, id in sim.pack.districts.order do
		local d = sim.pack.districts[id]
		if not gw.lost[id] and d.country == here.country then
			table.insert(options, id)
		end
	end
	if #options == 0 then
		for _, id in sim.pack.districts.order do
			if not gw.lost[id] then
				table.insert(options, id)
			end
		end
	end
	local to = Rng.pick(life, options)
	if to then
		local extra = {}
		sim:moveDistrict(life, to, extra)
		local d = sim.pack.districts[to]
		sim:push(life, report, { kind = "system", tone = "danger", text = string.format("%s is gone. The evacuation buses took you to %s.", here.name or "Home", d.name or to) })
		for _, e in extra do
			sim:push(life, report, e)
		end
		HW.addHistory(life, { kind = "evacuated", from = here.name, to = d.name })
	end
end

-- the cards: a life is pulled in only when it's really there (or really called)
local function involvement(sim: any, life: any, inc: any, mode: any, prank: number): (string?, string?, number)
	local cfg = cfgOf(sim.pack)
	local cards = cfg.cards
	local working = life.career ~= nil and sim.pack.careers[life.career.id] ~= nil and sim.pack.careers[life.career.id].hunter == true
	-- how this Hunter gets into Gates (cfg.affiliation: "roster" | "guild" | "own"...): a raid
	-- card can have a kind of its own for each (hw_raid_<L>_guild...), and a guild master is
	-- called whatever their day job is
	local aff = if cfg.affiliation then cfg.affiliation(sim, life) else nil
	if aff == "own" then
		working = true
	end
	local function raidCard(rank: number): string?
		local id = cards.raid .. HW.rankLetter(rank)
		if aff and sim.eventsById[id .. "_" .. aff] then
			return id .. "_" .. aff
		end
		return cardFor(cfg, sim, cards.raid, rank)
	end
	-- (a rank card is not a licence: without one, nobody asks to see it)
	-- (a licence at 12 opens the city's Gates; the emergency line rings for grown Hunters, 16 up)
	local active = prank > 0 and ((life.flags.licensed == true and life.age >= 16) or cfg.awakening == nil)
	local sameDistrict = inc.district == life.district
	if not sameDistrict then
		return nil, nil, 0
	end
	-- children are never put in an incident card (Roblox: children are never shown hurt);
	-- they live through the Gates in the gentler cards of the pack's own, and the news
	if life.age < (cfg.minCardAge or 13) then
		return nil, nil, 0
	end
	-- a working Hunter is called for a Gate their rank fits (the Association keeps raids
	-- to Hunters who can survive them: at most one rank above their own)
	if prank > 0 and working and inc.raidDay and inc.readRank <= prank + 1 and inc.readRank >= prank - 2 then
		if Rng.chance(life, mode.raidCall * 0.5) then
			if inc.kind == "red" then
				return cardFor(cfg, sim, cards.red, inc.readRank), "raider", 90
			elseif inc.kind == "double" then
				return cardFor(cfg, sim, cards.double, inc.readRank), "raider", 95
			end
			return raidCard(inc.readRank), "raider", 40
		end
	end
	-- a minor is in school or at home most of the day: less often caught out
	local minor = if life.age < 18 then 0.4 else 1
	-- the monsters are out where you live
	if inc.broke and inc.urban then
		local p = mode.breakExposure * math.min(1, inc.pop) * minor
		if Rng.chance(life, p) then
			return cardFor(cfg, sim, cards.breakOut, inc.rank, active), if active then "hunter" else "civilian", 80
		end
	end
	-- a Gate opens in the street in front of you
	if inc.urban and not inc.unseen then
		local p = mode.exposure * math.min(1, inc.pop) * minor
		if Rng.chance(life, p) then
			return cardFor(cfg, sim, cards.cityGate, inc.readRank, active), if active then "hunter" else "civilian", 60
		end
	end
	return nil, nil, 0
end

local function guildFor(sim: any, life: any, cfg: any, inc: any, district: any): string
	local country = countryOf(cfg, district)
	local list = country.guilds
	if inc.readRank >= 5 and country.topGuilds and #country.topGuilds > 0 then
		list = country.topGuilds
	end
	if list and #list > 0 then
		return Rng.pick(life, list)
	end
	return country.association or "a raid team"
end

-- A HUNTER GOES LOOKING FOR A RAID (an activity's result: raidCall = { offset = 0 }): a Gate
-- near their rank, measured this week where they live, and the raid card of their own kind
-- for it (the roster, their guild's list, the licence desk). The Gate is as real as any the
-- year brings: it is on the board, and it can turn red behind the raid, or have a second
-- dungeon in it. Returns false when there is nothing to find (no Gates in this world, or
-- this life isn't a Hunter).
function HW.seekRaid(sim: any, life: any, spec: any, extra: any?): boolean
	local cfg = cfgOf(sim.pack)
	-- (guilds) a guild card's own step (raidCall = { guild = "accept" | "leave" | ... }): Guilds.op
	if cfg and cfg.guilds and type(spec) == "table" and spec.guild ~= nil then
		return cfg.guilds.op(sim, life, spec, extra or {}) ~= false
	end
	local public = type(spec) == "table" and spec.public == true and life.age >= 12 and life.flags.licensed
	if not cfg or not life.alive or (life.year < cfg.firstYear and not public) or life.flags.world_rewritten then
		return false
	end
	local prank = HW.playerRank(sim, life)
	if prank <= 0 then
		return false
	end
	local gw = HW.state(life)
	local _, mode = HW.modeOf(sim, life)
	local district = sim:districtDef(life)
	local rank = math.clamp(prank + ((type(spec) == "table" and spec.offset) or 0), 1, 6)
	gw.serial += 1
	local kinds = HW.kindsOf(life)
	-- (past S, for a Hunter whose class has been upgraded: rolled off the Gate's own number)
	local seed = (gw.serial * 7919 + life.year * 31 + (tonumber(life.id) or 0) * 17) % 10007
	local plus = if rank >= 6 then HW.plusFor(cfg, HW.plusCap(sim, life), kinds, (seed % 101) / 101, (seed % 97) / 97) else nil
	if type(spec) == "table" and spec.expedition then
		plus = nil
	end
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = district, districtId = life.district, rank = rank, avoid = kinds, plus = plus })
	if type(spec) == "table" and spec.expedition == "double" then
        inc.kind = "double"
        inc.odd = true
        inc.plus = nil
        HW.pickDungeon(cfg, inc, kinds)
    end
    inc.n = gw.serial
    inc.guild = guildFor(sim, life, cfg, inc, district)
	inc.sought = true
	HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = capacityFor(cfg, mode, district, 0) })
	-- (guilds) the roster's Gate, your guild's, or the licence you bought
	if cfg.guilds then
		cfg.guilds.sought(sim, life, inc, if not public and cfg.affiliation then cfg.affiliation(sim, life) else nil)
	end
	local cards = cfg.cards
	local id: string? = nil
	if inc.kind == "red" then
		id = cardFor(cfg, sim, cards.red, inc.readRank)
	elseif inc.kind == "double" then
		id = cardFor(cfg, sim, cards.double, inc.readRank)
	end
	if not id then
		local base = cards.raid .. HW.rankLetter(inc.readRank)
		local aff = if not public and cfg.affiliation then cfg.affiliation(sim, life) else nil
		id = if aff and sim.eventsById[base .. "_" .. aff] then base .. "_" .. aff else cardFor(cfg, sim, cards.raid, inc.readRank)
	end
	remember(gw, inc)
	if not id or table.find(life.queue, id) or life.flags["hw_on_" .. id] then
		-- (the same card is already waiting: one Gate at a time)
		return false
	end
	inc.player = { role = "raider" }
	queueCard(sim, life, id, inc, "raider")
	return true
end

function HW.year(sim: any, life: any, report: any)
	local cfg = cfgOf(sim.pack)
	if not cfg or not life.alive then
		return
	end
	local gw = HW.state(life)
	local modeId, mode = HW.modeOf(sim, life)
	-- old damage heals a little, and canon happens first (it shapes the year)
	for id, n in gw.damage do
		local left = n - (mode.damageHeal or 2)
		gw.damage[id] = if left > 0 then left else nil
	end
	canonYear(sim, life, report, cfg)
	evacuate(sim, life, report, cfg)
	if life.alive and life.age >= 12 then HW.awakening(sim, life, cfg) end
	-- before the first Gate, and after the world is rewritten, there are no Gates
	if life.year < cfg.firstYear or life.flags.world_rewritten then
		return
	end
	local district = sim:districtDef(life)
	local era = eraOf(cfg, life.year)
	local prank = HW.playerRank(sim, life)
	local strain = 0
	-- ── the Gates near this life ──
	local mean = mode.localGates * (era.mult or 1) * (district.gates or 1)
	local count = math.min(24, poisson(life, mean))
	local picked = {}
	local nearby = {} -- (guilds) every Gate near this life this year
	for _ = 1, count do
		gw.serial += 1
		local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = district, districtId = life.district, avoid = HW.kindsOf(life) })
		inc.n = gw.serial
		inc.guild = guildFor(sim, life, cfg, inc, district)
		local cap = capacityFor(cfg, mode, district, strain)
		HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = cap })
		if inc.readRank >= 4 or inc.broke then
			strain += inc.rank -- a bad week leaves fewer Hunters for the next Gate
		end
		-- the place pays for it
		local sev = HW.severity(inc)
		if sev > 0 then
			gw.damage[life.district] = (gw.damage[life.district] or 0) + sev
		end
		if inc.outcome == "zone_lost" then
			gw.lost[life.district] = true
		end
		-- (guilds) who holds the licence: a guild that bought it first, the roster, or the auction
		if cfg.guilds then
			cfg.guilds.claim(sim, life, inc, district)
			table.insert(nearby, inc)
		end
		-- is this life there?
		local eventId, role, priority = involvement(sim, life, inc, mode, prank)
		if eventId then
			table.insert(picked, { inc = inc, id = eventId, role = role, priority = priority })
			-- (guilds) a raid you're called to is your guild's Gate, the roster's, or your licence
			if role == "raider" and cfg.guilds then
				cfg.guilds.sought(sim, life, inc, if cfg.affiliation then cfg.affiliation(sim, life) else nil)
			end
		end
		-- the local news: anything that broke, anything big, anything strange (an auctioned
		-- licence's raid is news when the auction closes: Guilds)
		if not inc.auction and (inc.broke or inc.readRank >= cfg.headlineRank or inc.kind ~= "gate" or (inc.urban and inc.pop >= 0.8)) then
			local text, tone = HW.headline(inc, cfg, nil, life)
			-- (pack.fallout) a Gate you may be asked about isn't news yet: how it ends is up to you too
			if eventId and sim.pack.fallout and inc.kind == "gate" and not string.find(eventId, "^hw_break_") then
				inc.held = { text, tone }
			else
				HW.addNews(life, "local", text, tone, { n = inc.n })
			end
			inc.reported = true
		end
		if inc.broke then
			gw.counts.breaks += 1
		end
		remember(gw, inc)
	end
	-- the cards this year: the most urgent first, at most mode.maxCards, never the same card twice
	table.sort(picked, function(a, b)
		return a.priority > b.priority
	end)
	local used, shown = {}, 0
	for _, p in picked do
		if shown >= (mode.maxCards or 2) then
			break
		end
		if not used[p.id] and not table.find(life.queue, p.id) then
			used[p.id] = true
			shown += 1
			p.inc.player = { role = p.role }
			queueCard(sim, life, p.id, p.inc, p.role)
			p.inc.asked = true
		end
	end
	for _, p in picked do
		if p.inc.held and not p.inc.asked then
			HW.addNews(life, "local", p.inc.held[1], p.inc.held[2], { n = p.inc.n })
		end
	end
	-- (guilds) the year in the guilds: the auction, the Hunter app's alerts, membership
	if cfg.guilds then
		cfg.guilds.year(sim, life, report, nearby)
	end
	-- ── the rest of the country and the world, in headlines ──
	local elsewhere = {}
	for _, id in sim.pack.districts.order do
		local d = sim.pack.districts[id]
		if id ~= life.district and not gw.lost[id] then
			table.insert(elsewhere, { id = id, def = d, home = d.country == district.country })
		end
	end
	local function headlineFrom(list: any, n: number, tag: string)
		for _ = 1, n do
			if #list == 0 then
				return
			end
			local pick = Rng.pick(life, list)
			local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = pick.def, districtId = pick.id, minRank = if Rng.chance(life, 0.6) then 3 else 1 })
			gw.serial += 1
			inc.n = gw.serial
			inc.guild = guildFor(sim, life, cfg, inc, pick.def)
			HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = capacityFor(cfg, mode, pick.def, 0) })
			if cfg.guilds then
				cfg.guilds.claim(sim, life, inc, pick.def, true) -- (guilds: the news names who raided it)
			end
			if inc.outcome == "zone_lost" and pick.def.canLose == false then
				inc.outcome = "break_spread"
			end
			if inc.outcome == "zone_lost" then
				gw.lost[pick.id] = true
			end
			-- big and strange things abroad, everything worth a headline at home
			if tag == "national" or inc.readRank >= 4 or inc.broke or inc.kind ~= "gate" then
				local text, tone = HW.headline(inc, cfg, nil, life)
				HW.addNews(life, tag, text, tone)
			end
		end
	end
	local home, abroad = {}, {}
	for _, e in elsewhere do
		table.insert(if e.home then home else abroad, e)
	end
	headlineFrom(home, mode.national or 3, "national")
	headlineFrom(abroad, mode.world or 2, "world")
	-- (pack.variety) this life's world in the news: its guilds rising and falling, its reforms
	if sim.pack.variety and life.vary then
		sim.pack.variety.worldYear(sim, life, report)
	end
	-- the biggest headline of the year goes in the life's log
	local top = nil
	for i = #gw.news, 1, -1 do
		local n = gw.news[i]
		if n.year ~= life.year then
			break
		end
		if n.tag ~= "canon" and (top == nil or n.tone == "danger") then
			top = n
		end
	end
	if top then
		sim:push(life, report, { kind = "world", text = "NEWS: " .. top.text })
	end
	-- a city still rebuilding is a hard place to live
	local dmg = gw.damage[life.district] or 0
	if dmg >= 12 then
		sim:changeSanity(life, -math.min(4, math.floor(dmg / 12)), nil)
		if dmg >= 24 and life.age - (gw.saidRebuild or -99) >= 6 then
			gw.saidRebuild = life.age
			sim:push(life, report, { kind = "system", tone = "danger", text = (district.name or "The city") .. " is still rebuilding. Half the streets are cordoned off." })
		end
	end
	gw.lastYear = life.year
	gw.modeName = mode.name
	gw.modeId = modeId
end

-- the highest rank a life can measure at, here and now. Canon counts some countries' S-ranks
-- (Korea's 10th was recognised at the story's start, the first since its 9th two years before),
-- so a life there can't be an S-rank the story never mentions: awakening.rankCaps =
-- { { country, untilYear, max } }. Past the year, the count is open again.
function HW.rankCap(sim: any, life: any, cfg: any): number
	local d = sim:districtDef(life)
	local cap = 6
	for _, rule in (cfg.awakening and cfg.awakening.rankCaps) or {} do
		if (rule.country == nil or rule.country == d.country) and life.year <= (rule.untilYear or math.huge) then
			cap = math.min(cap, rule.max or 6)
		end
	end
	return cap
end

local function district(sim: any, life: any): string
	local d = sim:districtDef(life)
	return d.city or d.name or "the city"
end

-- AWAKENING (pack.hunterWorld.awakening): after the Gates came, some people awakened. The
-- rank they measure at is the rank they keep (canon: rank is normally fixed for life); a
-- very few reawaken, once. The odds by age, the rank and class weights are this game's own
-- (canon gives no numbers). Queues `<card><rank letter>` (or `<reawaken><letter>`).
-- (BitLeveling) the S-rank count a new Korean S-rank makes: canon's 10th was Gate Year 10, so
-- a life's S-rank is the 11th, and later ones count on a little (about one every five years)
function HW.sRankNumber(sim: any, life: any): number
	return 11 + math.max(0, math.floor(((life.year or 11) - 11) / 5))
end
local function ordinal(n: number): string
	local last2, last = n % 100, n % 10
	local suffix = if last2 >= 11 and last2 <= 13 then "th" elseif last == 1 then "st" elseif last == 2 then "nd" elseif last == 3 then "rd" else "th"
	return tostring(n) .. suffix
end
HW.ordinal = ordinal

-- THE LICENCE (the owner: at 12, "with no other hassle"): it comes with the rank, on Rank Day, in
-- the same card. Whoever left it there, awakened some other way, or has a save from when it came
-- at 16, gets it at one press: no exam, no fee, no waiting. The view says when (hw.canLicence).
function HW.canLicence(sim: any, life: any): boolean
	local cfg = cfgOf(sim.pack)
	local rd = cfg and cfg.awakening and cfg.awakening.rankDay
	return rd ~= nil and life.alive == true and not life.flags.licensed and not life.flags.world_rewritten
		and (life.age or 0) >= (rd.licenceAge or 12) and HW.playerRank(sim, life) >= 1
end
function HW.getLicence(sim: any, life: any, report: any): (boolean, string?)
	if life.flags.licensed then
		return false, "You already have your license."
	elseif not HW.canLicence(sim, life) then
		return false, HW.cityClosed(sim, life) or "There are no Gates in this world."
	end
	life.flags.licensed = true
	life.flags.unregistered = nil
	life.flags.rd_licence_offered = true
	-- (the letter that asks the same thing has nothing left to ask)
	local at = table.find(life.queue, "rd_licence")
	if at then
		table.remove(life.queue, at)
	end
	sim:push(life, report, { kind = "log", text = "You signed your name at the Association's desk. It's official now: you're a licensed Hunter." })
	return true, nil
end
-- why the city's door (and a public raid) is shut for this life; nil: it's open
function HW.cityClosed(sim: any, life: any): string?
	if life.flags.world_rewritten then
		return "There are no Gates in this world. Restore them in MORE."
	elseif (life.age or 0) < 12 then
		return "The city opens at 12, after Rank Day."
	elseif HW.playerRank(sim, life) < 1 then
		return if life.flags.aw_done then "Answer your Rank Day card first." else "Rank Day comes first. Press +1 YEAR."
	elseif not life.flags.licensed then
		return "Press GET MY LICENSE first. It's free."
	end
	return nil
end
local function rankDayCards(rd: any): { string }
	local out = { rd.levelerCard or "aw_leveler" }
	for i = 1, 6 do
		table.insert(out, (rd.card or "aw_rankday_") .. HW.rankLetter(i))
	end
	return out
end

-- RE-ASSESSMENT (awakening.reassess): the letter that raises a rank, once a life has EARNED it: a
-- Gate record and a main stat past what the rank asks. To D, C and B it is sure, and comes as soon
-- as it's earned (the server asks after every Gate); to A and S it stays rare, one roll a year. The
-- Leveler is called in readily and climbs to S. One letter at a time; never past the country's cap.
-- HW.reassessNeed(sim, life) -> { rank, raids, of, stat, statOf, sure }? what the next rank asks
function HW.reassessNeed(sim: any, life: any, cfg: any?): any
	cfg = cfg or HW.config(sim.pack)
	local ra = cfg and cfg.awakening and cfg.awakening.reassess
	local prank = HW.playerRank(sim, life)
	if not ra or prank < 1 or prank >= 6 or prank >= HW.rankCap(sim, life, cfg) or life.age > (ra.maxAge or 55) then
		return nil
	end
	local lv = life.flags.leveler == true
	local rule = if lv and ra.leveler then ra.leveler else ra
	local main = 0
	for _, key in { "strength", "agility", "intelligence", "willpower", "vitality" } do
		main = math.max(main, life.stats[key] or 0)
	end
	local counts = HW.state(life).counts or {}
	-- (pack.ways) examiners who know this life: they ask for less and call sooner, or ask for more
	local ask, often, door = 1, 1, nil
	if sim.pack.ways then
		ask, often, door = sim.pack.ways.exam(life)
	end
	local sure, won = not lv and prank < (ra.sure or 0), counts.won or counts.raids or 0
	local of = math.ceil(((rule.raids or ra.raids)[prank] or math.huge) * ask)
	if sure and life.flags.hw_letter_later then
		of = math.max(of, HW.state(life).letterAt or won + 3)
	end
	return {
		rank = prank + 1, raids = won, of = of,
		stat = main, statOf = math.ceil(((rule.stat or ra.stat)[prank] or math.huge) * math.max(0.85, ask)),
		sure = sure, leveler = lv, chance = math.min(1, (rule.chance or ra.chance or 0) * often),
		door = door,
	}
end
-- THE DOUBLE RANK-UP (awakening.reassess.leap; the owner: "give low levels a faster chance to double rank up"): a
-- young Hunter's stars. A Gate won over your rank gives `above`, a run graded A or S gives `clean`, a dare won in it
-- gives `dare` (server/HunterLive/DungeonEarly), and with all of
-- them the letter that comes is for TWO ranks up. Once in a life. Counted by the server as a Gate is won
-- (server/HunterLive/ClearHaul), kept in life.gw.leap; what is over after an ordinary rank stays.
-- HW.leapNeed(sim, life) -> { rank, stars, of, stat, statOf } or nil (not for this life, or not any more)
function HW.leapNeed(sim: any, life: any, cfg: any?): any
	cfg = cfg or HW.config(sim.pack)
	local ra = cfg and cfg.awakening and cfg.awakening.reassess
	local leap = ra and ra.leap
	if not leap or life.flags.double_ranked or life.flags.leveler or life.age > (ra.maxAge or 55) then
		return nil
	end
	local prank = HW.playerRank(sim, life)
	local of = leap.stars[prank]
	if prank < 1 or not of or prank + 2 > HW.rankCap(sim, life, cfg) or not sim.eventsById[leap.card .. HW.rankLetter(prank + 2)] then
		return nil
	end
	local main = 0
	for _, key in { "strength", "agility", "intelligence", "willpower", "vitality" } do
		main = math.max(main, life.stats[key] or 0)
	end
	local had = HW.state(life).leap
	return { rank = prank + 2, stars = math.min(of, math.max(0, math.floor(tonumber(had) or 0))), of = of, stat = main, statOf = leap.stat[prank], above = leap.above, clean = leap.clean, dare = leap.dare or 0 }
end
-- a Gate won: what it gives toward it (read: the Gate's rank; grade: Hunter/ClearGrade's letter). Only for who
-- fought it themselves: the caller knows who was carried. -> { got, stars, of, rank }, or nil
function HW.leapGate(sim: any, life: any, read: number, grade: string?, dared: boolean?): any
	local need = HW.leapNeed(sim, life)
	if not need then
		return nil
	end
	local prank = need.rank - 2
	local got = (if read > prank then need.above else 0) + (if read >= prank and (grade == "S" or grade == "A") then need.clean else 0) + (if read >= prank and dared then need.dare else 0)
	local stars = math.min(need.of, need.stars + got)
	got = stars - need.stars
	HW.state(life).leap = stars
	return { got = got, stars = stars, of = need.of, rank = need.rank, stat = need.stat, statOf = need.statOf }
end
-- roll: a yearly roll already made, false: make one if it's needed, nil: only the sure ones
function HW.reassess(sim: any, life: any, cfg: any?, roll: any?): string?
	cfg = cfg or HW.config(sim.pack)
	-- (a B the orb read at once: after the Gates a B is EARNED with, nobody asks which of the two it was.
	-- Every class upgrade is open to them too: Hunter/Ladder.allowed)
	local prove = cfg and cfg.awakening and cfg.awakening.reassess and cfg.awakening.reassess.raids
	if prove and not life.flags.proved and HW.playerRank(sim, life) >= 4 then
		local counts = HW.state(life).counts or {}
		if (counts.won or counts.raids or 0) >= (prove[3] or math.huge) then
			life.flags.proved = true
		end
	end
	if life.flags.hw_reassess_waiting then
		return nil
	end
	-- (they said no to the last letter, and meant it: the next one comes some Gates later, not after the very next)
	if life.flags.hw_letter_later then
		local gw = HW.state(life)
		gw.letterAt = gw.letterAt or ((gw.counts or {}).won or (gw.counts or {}).raids or 0) + 3
	end
	-- (two ranks at once, earned: that letter goes first, and at once, even after a no to the ordinary one. With only
	-- the stat short the ordinary one comes as ever, and says what is missing)
	local leap = HW.leapNeed(sim, life, cfg)
	if leap and leap.stars >= leap.of and leap.stat >= leap.statOf and not (life.flags.hw_leap_later and ((HW.state(life).counts or {}).won or 0) < (HW.state(life).letterAt or 0)) then
		HW.state(life).letterAt, life.flags.hw_letter_later, life.flags.hw_leap_later = nil, nil, nil
		local card = cfg.awakening.reassess.leap.card .. HW.rankLetter(leap.rank)
		life.flags.hw_reassess_waiting = true
		life.flags["hw_on_" .. card] = true
		HW.state(life).byEvent[card] = { tokens = { gRank = rankWord(leap.rank), gARank = article(rankWord(leap.rank)), gTrueRank = rankWord(leap.rank - 2), gCity = district(sim, life), gRaids = tostring((HW.state(life).counts or {}).won or 0) } }
		table.insert(life.queue, 1, card)
		return card
	end
	local need = HW.reassessNeed(sim, life, cfg)
	if not need or need.raids < need.of or need.stat < need.statOf then
		return nil
	end
	HW.state(life).letterAt, life.flags.hw_letter_later = nil, nil
	if not need.sure and (roll == nil or life.pending or (roll or Rng.next(life)) >= need.chance) then
		return nil
	end
	local prank = need.rank - 1
	local up = math.min(HW.rankCap(sim, life, cfg), prank + (if not need.sure and not need.leveler and Rng.chance(life, 0.2) then 2 else 1))
	local id = (cfg.awakening.reassess.card or "aw_reassess_") .. HW.rankLetter(up)
	if up <= prank or not sim.eventsById[id] then
		return nil
	end
	life.flags.hw_reassess_waiting = true
	life.flags["hw_on_" .. id] = true
	HW.state(life).byEvent[id] = { tokens = { gRank = rankWord(up), gARank = article(rankWord(up)), gTrueRank = rankWord(prank), gCity = district(sim, life), gRaids = tostring(need.raids),
		-- (what turning it down could still bring)
		gLeap = if leap and leap.stars >= leap.of then string.format(" (You have every star for a DOUBLE RANK-UP. Train your best stat to %d and it comes instead. Take this one, and your stars stay.)", leap.statOf)
			elseif leap and leap.stars * 2 >= leap.of then string.format(" (You have %d of %d stars for a DOUBLE RANK-UP. Turn this down to go on for it, or take it: your stars stay.)", leap.stars, leap.of) else "" } }
	table.insert(life.queue, 1, id)
	return id
end

-- THE CLASS PICKED in the creator ("Pick your class"): the one this life wakes up as, always. (A life from
-- before the pick was kept by name has it as its first leaning.) nil: nobody picked one
function HW.pickedClass(sim: any, life: any): string?
	local cfg = cfgOf(sim.pack)
	local aw = cfg and cfg.awakening
	local want = life.chosenClass or (type(life.affinities) == "table" and life.affinities[1]) or nil
	for _, c in (aw and aw.classes) or {} do
		if c.id == want then
			return want
		end
	end
	return nil
end

function HW.awakening(sim: any, life: any, cfg: any)
	local aw = cfg.awakening
	if not aw then
		return
	end
	local prank = HW.playerRank(sim, life)
	local gw = HW.state(life)
	local function luckTilt(weights: { number }): { number }
		local out = table.clone(weights)
		local luck = sim:luckOf(life)
		local f = 1 + math.clamp(luck - 10, 0, 60) / 60 -- the lucky lean a little higher
		-- (C and B only: how rare A and S are is the game's own number, luck or no luck)
		for i = 3, math.min(4, #out) do
			out[i] *= f
		end
		return out
	end
	-- the class a life awakens as: THE ONE PICKED in the creator (the owner: "you don't get the class you
	-- picked": it was only three times as likely). Nobody picked: by the pack's weights and the build's fit
	local function pickClass(): any
		local classes = aw.classes or {}
		local ws = {}
		for i, c in classes do
			ws[i] = c.weight or 1
			if sim.pack.builds then
				ws[i] *= sim.pack.builds.classWeight(sim, life, c.id)
			end
		end
		-- (the roll is made either way: a seeded life's later rolls stay what they were)
		local ci = Rng.weighted(life, ws)
		local picked = HW.pickedClass(sim, life)
		for _, c in classes do
			if c.id == picked then
				return c
			end
		end
		return ci and classes[ci]
	end
	-- (S-ranks, and the Leveler once it is one) a stat past the normal cap: the limit is broken
	if prank >= 6 and not life.flags.limit_broken then
		for _, key in sim.coreStats or {} do
			if key ~= sim.vital and (life.stats[key] or 0) > Body.normalCap(sim, life, key) then
				life.flags.limit_broken = true
				HW.addHistory(life, { kind = "limitBreak", stat = key })
				if sim.eventsById["rd_limit_break"] then
					table.insert(life.queue, "rd_limit_break")
				end
				break
			end
		end
	end
	local rd = aw.rankDay
	-- THE LICENCE comes with the rank (Events/RankDay). A life with a rank and no licence that was
	-- never asked (an old save, a rank a story gave) is asked once (rd.licenceCard)
	if rd and HW.canLicence(sim, life) and not life.flags.rd_licence_offered and sim.eventsById[rd.licenceCard or "rd_licence"] then
		life.flags.rd_licence_offered = true
		table.insert(life.queue, rd.licenceCard or "rd_licence")
	end
	if prank == 0 and rd then
		-- RANK DAY: mandatory, once. At 12 (or the year the Association opened, for a life
		-- already older): everyone is measured, and everyone gets a rank.
		if life.flags.aw_done and life.age >= (rd.age or 12) then
			-- (the orb has read this life, and its card was lost on the way: it comes back, as it was)
			for _, id in rankDayCards(rd) do
				if life.flags["hw_on_" .. id] and sim.eventsById[id] then
					if life.pending ~= id and not table.find(life.queue, id) then
						table.insert(life.queue, 1, id)
					end
					break
				end
			end
		end
		if life.flags.aw_done or life.age < (rd.age or 12) or (life.year or 0) < (rd.fromYear or 1) then
			return
		end
		local leveler = Rng.chance(life, rd.leveler or 0)
		local rank = if leveler then 1 else (Rng.weighted(life, luckTilt(rd.weights or aw.rankWeights)) or 1)
		if not leveler and sim.pack.kindReading then
			rank = sim.pack.kindReading(life, rank) -- (read by people, not by the orb: Games/BitLeveling/MeasureEnd)
		end
		rank = math.min(rank, HW.rankCap(sim, life, cfg))
		local class = pickClass()
		local id = if leveler then (rd.levelerCard or "aw_leveler") else (rd.card or "aw_rankday_") .. HW.rankLetter(rank)
		if not sim.eventsById[id] then
			return
		end
		life.flags.aw_done = true
		life.flags.rank_day = true
		if leveler then
			life.flags.leveler = true
		end
		if class then
			life.flags["class_" .. class.id] = true
			gw.class = class.id
			for k, n in class.stats or {} do
				if life.stats[k] then
					life.stats[k] += n
				end
			end
		end
		local gBuild, gArch = "", ""
		if class and sim.pack.builds then
			sim.pack.builds.atAwakening(sim, life, class.id, nil)
			gBuild, gArch = sim.pack.builds.tokens(life)
		end
		local d = sim:districtDef(life)
		local country = countryOf(cfg, d)
		local nation = country.name or "the country"
		-- (the S-rank's headline: Korea counts its S-ranks; elsewhere, the country's newest)
		local nth = if d.country == "korea" or d.country == nil then string.format("%s's %s S-rank Hunter", nation, ordinal(HW.sRankNumber(sim, life))) else string.format("%s's newest S-rank Hunter", nation)
		local tokens = { gRank = rankWord(rank), gARank = article(rankWord(rank)), gClass = (class and class.name) or "Fighter", gCity = district(sim, life), gBuild = gBuild, gArch = gArch, gNation = nation, gHeadline = nth }
		gw.byEvent[id] = { tokens = tokens }
		-- (the cards after it read the same words: the S-rank's news, the A-rank's local story)
		gw.rankDay = { rank = rank, class = class and class.id, headline = nth, nation = nation, city = tokens.gCity, leveler = leveler or nil, year = life.year }
		for _, follow in (if rank >= 6 then { "rd_s_news", "rd_s_school", "rd_s_recognised" } elseif rank == 5 then { "rd_a_local" } else {}) do
			gw.byEvent[follow] = { tokens = tokens }
		end
		life.flags["hw_on_" .. id] = true
		table.insert(life.queue, id)
		HW.addHistory(life, { kind = "awakened", rank = rank, class = class and class.id, rankDay = true, leveler = leveler or nil })
		return
	end
	-- RE-ASSESSMENT (HW.reassess, below): a rank goes up only when it's been EARNED
	if prank >= 1 and prank < 6 and aw.reassess then
		-- (one roll a year, where the old chance of a second awakening rolled: a seeded life's
		-- later rolls, its Gates and its world, stay what they were)
		local roll: number? = nil
		if not life.flags.reawakened and life.age <= (aw.reawakenMaxAge or 45) then
			roll = Rng.next(life)
		end
		HW.reassess(sim, life, cfg, roll or false)
		return
	end
	if prank == 0 then
		if life.age < 12 then return end
  if life.flags.aw_done then
   -- Repair an interrupted licence without rerolling stats or the exam.
   for i=1,6 do
    local exam=(aw.card or "aw_wake_")..HW.rankLetter(i)
    if life.flags["hw_on_"..exam] and sim.eventsById[exam] then
     if life.pending~=exam and not table.find(life.queue,exam) then table.insert(life.queue,1,exam) end
     return
    end
   end
   if life.flags.licensed then return end
   if gw.class then
    for i=#(gw.history or {}),1,-1 do
     local entry=gw.history[i]
     if entry.kind=="awakened" and entry.rank then
      local exam=(aw.card or "aw_wake_")..HW.rankLetter(entry.rank)
      if sim.eventsById[exam] then
       life.flags["hw_on_"..exam]=true
       if life.pending~=exam and not table.find(life.queue,exam) then table.insert(life.queue,1,exam) end
       return
      end
     end
    end
    return
   end
  end
		local rank = Rng.weighted(life, luckTilt(aw.rankWeights)) or 1
		rank = math.min(rank, HW.rankCap(sim, life, cfg))
		local class = pickClass()
		local id = (aw.card or "aw_wake_") .. HW.rankLetter(rank)
		if not sim.eventsById[id] then
			return
		end
		life.flags.aw_done = true
		if class then
			life.flags["class_" .. class.id] = true
			gw.class = class.id
			for k, n in class.stats or {} do
				if life.stats[k] then
					life.stats[k] += n
				end
			end
		end
		-- (builds) the build is drawn again, and class and build make an archetype (pack.builds)
		local gBuild, gArch = "", ""
		if class and sim.pack.builds then
			sim.pack.builds.atAwakening(sim, life, class.id, nil)
			gBuild, gArch = sim.pack.builds.tokens(life)
		end
		gw.byEvent[id] = { tokens = { gRank = rankWord(rank), gARank = article(rankWord(rank)), gClass = (class and class.name) or "Fighter", gCity = district(sim, life), gBuild = gBuild, gArch = gArch } }
		life.flags["hw_on_" .. id] = true
		table.insert(life.queue, 1, id)
		HW.addHistory(life, { kind = "awakened", rank = rank, class = class and class.id })
	elseif prank < 6 and not life.flags.reawakened and life.age <= (aw.reawakenMaxAge or 45) then
		if Rng.chance(life, aw.reawaken or 0.0015) then
			local up = math.min(HW.rankCap(sim, life, cfg), prank + (if Rng.chance(life, 0.25) then 2 else 1))
			if up <= prank then
				return
			end
			local id = (aw.reawakenCard or "aw_reawaken_") .. HW.rankLetter(up)
			if sim.eventsById[id] then
				life.flags.reawakened = true
				gw.byEvent[id] = { tokens = { gRank = rankWord(up), gARank = article(rankWord(up)), gTrueRank = rankWord(prank), gCity = district(sim, life) } }
				life.flags["hw_on_" .. id] = true
				table.insert(life.queue, id)
				HW.addHistory(life, { kind = "reawakened", rank = up, from = prank })
			end
		end
	end
end

-- a card about an incident is on screen: its tokens are this incident's
function HW.onShow(sim: any, life: any, event: any)
	local gw = life.gw
	local slot = gw and gw.byEvent[event.id]
	if slot then
		gw.tokens = slot.tokens
		if gw.tokens and gw.tokens.gLeap == nil then
			gw.tokens.gLeap = "" -- (a letter that lay there before there was such a thing as two ranks at once)
		end
	end
	-- (pack.fallout) which of this life's deeds the card is about
	if sim.pack.fallout then
		sim.pack.fallout.onShow(sim, life, event)
	end
end

-- WHAT A GATE LEAVES ON THE LIFE OF WHOEVER WAS IN IT: the line in their record, the counts that make the
-- next rank (HW.reassessNeed), and what lives in there for their Bestiary. role: what they did there
local function writeGate(sim: any, life: any, event: any, inc: any, role: string, won: boolean?, extra: any?, report: any): any
	local kind = string.match(event.id, "^hw_(%a+)_") or "incident"
	local cfg = cfgOf(sim.pack)
	local entry = {
		-- (a Gate they rang you about twice is a raid like any other)
		kind = if kind == "call" then "raid" else kind,
		fo = extra and extra.told or nil,
		with = extra and extra.with or nil,
		carried = extra and extra.carried or nil,
		rank = inc.readRank,
		trueRank = inc.rank,
		gateKind = inc.kind,
		place = inc.place,
		city = inc.city,
		role = role,
		won = won,
		outcome = inc.outcome,
		alive = life.alive,
		-- (the Hunter's Journal) the card, and the kind of Gate (Guilds.THEMES)
		ev = event.id,
		theme = if cfg and cfg.guilds and cfg.guilds.themeOf then cfg.guilds.themeOf(inc) else nil,
		dungeon = inc.dungeon,
	}
	HW.addHistory(life, entry)
	-- a lasting mark of what this life came through: cards can wait on it
	life.flags["hw_was_" .. entry.kind] = true
	if won and (role == "helped" or role == "fought" or role == "held") then
		life.flags.hw_saved = true
	end
	local c = life.gw.counts
	c.witnessed += 1
	if life.alive then
		c.survived += 1
	end
	if entry.kind == "raid" or entry.kind == "red" or entry.kind == "double" then
		if role ~= "declined" then
			-- (the ones that count toward the next rank: HW.reassess. Lost or run from, they don't, nor
			-- does one you were only carried through. A life from before this was counted starts from
			-- its raids)
			c.won = (tonumber(c.won) or c.raids) + (if won ~= false and not (extra and extra.carried) then 1 else 0)
			c.raids += 1
			-- (somebody at school wants something out of the next one: Games/BitLeveling/AfterSchool)
			if sim.pack.afterSchool then
				sim.pack.afterSchool.gate(sim, life, won ~= false)
			end
		end
	end
	if entry.kind == "red" and life.alive and role ~= "declined" then
		c.red += 1
	end
	if entry.kind == "double" and life.alive and role ~= "declined" then
		c.double += 1
	end
	if entry.kind == "city" then
		c.cityGates += 1
	end
	if (role == "helped" or role == "fought" or role == "held") and won then
		c.saved += 1
	end
	-- what you fought there goes in your Bestiary: one of the families at the Gate's rank
	local fams = cfg and cfg.bestiary and cfg.bestiary[math.clamp(inc.rank, 1, 6)]
	if fams and #fams > 0 and (role == "raided" or role == "fought" or role == "held" or role == "helped") then
		local fam = fams[1 + ((inc.n or 0) * 7 + inc.rank) % #fams]
		sim:unlockCodex(life, { "lore_beast_" .. fam }, report)
	end
	-- (a pack with kinds of dungeon: the codex's page on the place, for whoever went in)
	if inc.dungeon and (role == "raided" or role == "fought" or role == "entered") then
		sim:unlockCodex(life, { "lx_dg_" .. tostring(inc.dungeon) }, report)
	end
	return entry
end

-- A GATE WALKED IN SOMEBODY ELSE'S PARTY (Engine/Battle.finish, through sim.partyHook) counts for everyone
-- who came along just as one of their own does, whoever answered the call: friends who always go in
-- together rise together. One rank over yours counts too: you fought in a harder Gate than your letter
-- asks for. Further over (carried), it's a line in your record and no more. inc: the host's incident
function HW.walkedWith(sim: any, life: any, host: any, event: any, inc: any, won: boolean, report: any, carried: boolean?): any
	if not (cfgOf(sim.pack) and life and life.alive and event and inc) then
		return nil
	end
	HW.state(life)
	local entry = writeGate(sim, life, event, inc, "raided", won, { with = host and host.first or nil, carried = carried or nil }, report)
	if won then
		HW.reassess(sim, life)
	end
	sim:tally(life, "hw_" .. entry.kind)
	return entry
end

-- the player answered a card: the incident (and the record) knows what they did
function HW.afterChoice(sim: any, life: any, event: any, choice: any, report: any)
	-- (the world's story: Games/BitLeveling/WorldStory.luau) what a card did, on the news at once
	local ws = sim.pack.worldStory
	if ws and ws.afterChoice then
		ws.afterChoice(sim, life, event, choice, report)
	end
	local gw = life.gw
	if not gw then
		return
	end
	local slot = gw.byEvent[event.id]
	life.flags["hw_on_" .. event.id] = nil
	if not slot then
		-- a canon card answered: its choice may rewrite the world
		if choice and choice.hwRewrite and life.alive then
			HW.rewrite(sim, life, report)
		end
		return
	end
	gw.byEvent[event.id] = nil
	gw.tokens = nil
	if slot.inc == nil then
		-- an awakening card, not an incident: nothing for the board
		return
	end
	local won = if report and report.clash then report.clash.won else nil
	-- (guilds) favour, loyalty, a licence or contract used up: Guilds.after
	local cfgG = cfgOf(sim.pack)
	if cfgG and cfgG.guilds and choice then
		cfgG.guilds.after(sim, life, event, choice, slot, won, if report and report.entries then report else report and report.report)
	end
	-- (pack.fallout) what this answer does to the Gate: who goes instead of you, or that nobody does. It
	-- comes before the record is written, because it's what the record has to say
	local fallout = sim.pack.fallout
	local told = fallout and choice and fallout.afterGate(sim, life, event, choice, slot, won, if report and report.entries then report else report and report.report)
	local role = choice.hw or "watched"
	local inc = slot.inc
	local entry = writeGate(sim, life, event, inc, role, won, { told = told }, report)
	-- the incident board shows what you did there
	for _, r in gw.recent do
		if r.n == inc.n then
			r.player = { role = role, won = won }
		end
	end
	-- a Gate record that has outgrown its rank: the Association's letter comes now, not next year
	if won and life.alive then
		HW.reassess(sim, life)
	end
	-- a deed the news would carry
	if won and (role == "fought" or role == "held" or role == "helped") and inc.rank >= 3 then
		HW.addNews(life, "local", string.format("Witnesses credit %s %s with saving lives at %s.", if HW.playerRank(sim, life) > 0 then "Hunter" else "a civilian,", life.first .. " " .. life.last, inc.place), "good")
		sim:news(life, string.format("%s held the line at a %s incident in %s.", life.first, rankWord(inc.rank), inc.city))
	end
	sim:tally(life, "hw_" .. entry.kind)
end

-- the canon ending: the world is rewritten. A life that lets it happen keeps living, in a
-- world that never had Gates (the Hunter it was is gone, and nobody remembers).
function HW.rewrite(sim: any, life: any, report: any)
	local gw = HW.state(life)
	life.returnToGates={form=life.form,licensed=life.flags.licensed==true}
    life.flags.world_rewritten = true
	local extra = {}
	local civ = (sim.pack.hunterWorld and sim.pack.hunterWorld.rewriteForm) or "human"
	if sim.pack.forms[civ] and life.form ~= civ then
		sim:setForm(life, civ, extra)
	end
	if life.career and sim.pack.careers[life.career.id] and sim.pack.careers[life.career.id].hunter then
		sim:quitCareer(life, extra, "The world was rewritten.")
	end
	for _, e in extra do
		sim:push(life, report, e)
	end
	HW.addHistory(life, { kind = "rewritten" })
	gw.byEvent = {}
end

-- ── loot: weapons out of Gates (result.loot) ───────────────────────────────
-- Hunter/Weapons.luau lives beside the Engine in a BitLeveling build (absent in other packs)
local weaponsModule: any = nil
local function weapons(): any
	if weaponsModule == nil then
		local shared = script.Parent.Parent
		local hunter = shared and shared:FindFirstChild("Hunter")
		local m = hunter and hunter:FindFirstChild("Weapons")
		weaponsModule = if m then require(m :: any) else false
	end
	return weaponsModule or nil
end
HW.weapons = weapons
-- (v0.20) Hunter/Forge beside it: materials out of Gates, and what a weapon is worth
local forgeModule: any = nil
local function forge(): any
	if forgeModule == nil then
		local shared = script.Parent.Parent
		local hunter = shared and shared:FindFirstChild("Hunter")
		local m = hunter and hunter:FindFirstChild("Forge")
		forgeModule = if m then require(m :: any) else false
	end
	return forgeModule or nil
end
HW.forge = forge

-- MP: how much mana a life holds and how fast it comes back. The pool is the rank's, grown by
-- Intelligence and Mana (the stat in the pack's `will` role), plus whatever the life's traits
-- and gear add (`mana` = max MP, `manaRegen` = that much faster). A life that isn't a Hunter
-- holds a little: everyone has some.
local abilitiesModule: any = nil
function HW.mana(sim: any, life: any): { max: number, regen: number }
	if abilitiesModule == nil then
		local shared = script.Parent.Parent
		local hunter = shared and shared:FindFirstChild("Hunter")
		local m = hunter and hunter:FindFirstChild("Abilities")
		abilitiesModule = if m then require(m :: any) else false
	end
	local A = abilitiesModule
	local rank = math.max(0, HW.playerRank(sim, life) or 0)
	local will = sim.roles and sim.roles.will
	local wit = sim.roles and sim.roles.work
	local max, regen = 60, 1.2
	if A and A.manaPool then
		local class = nil
		for flag in life.flags or {} do
			class = class or string.match(tostring(flag), "^class_(%l+)$")
		end
		max, regen = A.manaPool(math.max(1, rank), (will and life.stats[will]) or 0, class)
		if rank <= 0 then
			max = math.floor(max * 0.4)
		end
	end
	local flat, faster = 0, 0
	local function add(def: any)
		if type(def) == "table" then
			flat += tonumber(def.mana) or 0
			faster += tonumber(def.manaRegen) or 0
		end
	end
	for _, id in life.traits or {} do
		add(sim:traitDef(id))
	end
	local gear = sim.pack.gear
	for _, id in life.gear or {} do
		if type(id) == "string" and gear then
			add(gear[id])
		end
	end
	-- (builds) set bonuses and synergies (pack.wearables; the pieces' own are gear above)
	local wear = sim.pack.wearables
	if wear then
		flat += wear.setSum(sim, life, "mana")
		faster += wear.setSum(sim, life, "manaRegen")
	end
	max = math.max(20, math.floor(max + flat))
	local per = (A and A.MANA and A.MANA.regen) or 0.02
	return { max = max, regen = max * per * (1 + math.max(-0.8, faster)), faster = faster, flat = flat }
end

-- spec: { rank = 1..6 (what grade it leans to), chance = 0..1, minStars, shinyBoost }
function HW.loot(sim: any, life: any, spec: any, extra: any)
	local Weapons = weapons()
	if not Weapons or type(spec) ~= "table" or not life.alive then
		return
	end
	local rank = math.clamp(math.floor(spec.rank or math.max(1, HW.playerRank(sim, life))), 1, 6)
	-- (v0.20) a Gate's spoils always carry materials for the Forge: its crystals, and the boss's
	-- core when it was a boss room (a loot chance of 3 in 4 or better, or a sure one)
	local F = forge()
	if F and not spec.noMats then
		local boss = spec.chance == nil or spec.chance >= 0.75
		-- (and a Gate without a boss room leaves a core every other time: Forge.luckyCore)
		local core = boss or (F.luckyCore ~= nil and F.luckyCore(life, "gate"))
		local found = sim:lootCount(life, F.GAIN.gate[rank]) -- (the difficulty's loot)
		F.gain(life, found, rank, if core then 1 else 0)
		table.insert(extra, { kind = "system", text = string.format("Spoils for the Forge: %d mana crystals%s.", found, if core then " and " .. HW.rankLetter(rank) .. "-rank monster core" else "") })
		-- (crystals as materials) graded crystals to keep, and the Association's count of it
		if sim.pack.estate then
			sim.pack.estate.spoils(sim, life, rank, extra, boss)
		end
		-- (weapon levels) the weapon in hand grows with every raid it comes home from
		local WL = F.Levels
		local held = life.gear and life.gear.weapon
		if WL and type(held) == "string" then
			local up = WL.add(life, held, WL.GAIN.raid * rank)
			if up then
				local def = sim.pack.gear and sim.pack.gear[held]
				table.insert(extra, { kind = "system", tone = "good", text = string.format("Your %s reached level %d: +%d%% weapon power.", (def and def.name) or "weapon", up, math.floor(WL.PER_LEVEL * (up - 1) * 100 + 0.5)) })
			end
		end
	end
	-- (builds) maybe a wearable, on dice of its own (pack.wearables; the odds are on the gear page)
	if sim.pack.wearables and not spec.bare then -- (bare: the weapon that was promised, and only that)
		for _ = 1, sim:lootRolls(life, function()
			return Rng.next(life)
		end) do
			sim.pack.wearables.drop(sim, life, spec, rank, extra)
		end
	end
    spec=table.clone(spec)
    spec.luck=math.clamp(life.stats.luck or 0,0,100)
    spec.shinyBoost=(spec.shinyBoost or 1)*(1+spec.luck/100)*sim:lootMult(life)
	-- (the difficulty's loot: a weapon that isn't a sure one comes that much more or less often)
	if spec.chance and spec.chance < 1 then
		spec.chance = math.min(1, spec.chance * sim:lootMult(life))
	end
	if spec.chance and not Rng.chance(life, spec.chance) then
		return
	end
	local base, stars, shiny = Weapons.roll(rank, function(n)
		return Rng.int(life, 1, n)
	end, function()
		return Rng.next(life)
	end, spec)
	local id = Weapons.gearId(base, stars, shiny)
	if not (sim.pack.gear and sim.pack.gear[id]) then
		return
	end
	local power = Weapons.power(base, stars, shiny)
	local cb, cs, csh = Weapons.parse(life.gear and life.gear.weapon)
	local held = if cb then Weapons.power(cb, cs, csh) else 0
	local label = Weapons.label(base, stars, shiny)
	table.insert(extra, { gearId = id, kind = "system", tone = if shiny or stars == 3 then "strange" else "good", text = "LOOT: " .. label .. "." })
	do
		life.stash = life.stash or {}
		if #life.stash < Bag.cap(life) and (not life.gear or life.gear.weapon ~= id) and not table.find(life.stash, id) then
			table.insert(life.stash, id)
			table.insert(extra, { kind = "system", text = "Stored in Inventory. Select Equip to switch weapons." })
		else
			local pay = if F then F.sellValue(id) else math.max(1, math.floor(power * 2))
			life.money += pay
			table.insert(extra, { kind = "system", soldId = id, text = string.format("Duplicate or full stash. A broker paid %s.", (require(script.Parent.Money) :: any).say(pay)) })
		end
	end
	local gw = HW.state(life)
	gw.counts.loot = (gw.counts.loot or 0) + 1
	if shiny then
		gw.counts.shiny = (gw.counts.shiny or 0) + 1
		table.insert(extra, { kind = "system", tone = "strange", text = "It's SHINY: the mana has soaked right into it." })
		HW.addNews(life, "local", string.format("A Shiny weapon came out of a Gate in %s: %s.", district(sim, life), label), "good")
		sim:news(life, life.first .. " found a Shiny " .. label .. ".")
	end
	HW.addHistory(life, { kind = "loot", base = base, stars = stars, shiny = shiny })
end

-- what a report's loot came to, for a clear toast: the weapon's label (HW.loot says "LOOT: ..."),
-- or nil when no weapon came of it
function HW.lootLabel(report: any): string?
	for _, e in (report and report.entries) or {} do
		local t = type(e) == "table" and e.text
		if type(t) == "string" and string.sub(t, 1, 6) == "LOOT: " then
			return (string.gsub(string.sub(t, 7), "%.$", ""))
		end
	end
	return nil
end

-- A GOOD CHEST (the mod menu's, and the walked city's test chest): money by its grade, a weapon
-- of that grade with two stars or more (and a better chance of a shiny one), and the Forge's
-- spoils (HW.loot). A result for sim:applyResult.
HW.CHEST_PAY = { 4, 10, 25, 60, 150, 400 } -- million won, by grade (E..S)
function HW.chestResult(rank: number): any
	local r = math.clamp(math.floor(tonumber(rank) or 1), 1, 6)
	local pay = HW.CHEST_PAY[r]
	return {
		money = pay,
		loot = { rank = r, chance = 1, minStars = 2, shinyBoost = 4 },
		log = string.format("You opened a %s-rank chest: %s in mana stones, and a weapon.", HW.rankLetter(r), (require(script.Parent.Money) :: any).say(pay)),
	}
end

-- ── what the client shows: the incident board and the news ────────────────
-- the little that rides along with every view of a life (the HUD strip)
-- ── FATES: how a life ends (pack.hunterWorld.fates, BitLeveling/Fates.luau) ──────
-- Every fate has a `when` (the same keys as a card's) and maybe a `cause` (a piece of the
-- death cause, lower case). At death, of the fates that fit, the highest priority wins (then
-- the rarer). The fallback has priority 0 and no conditions, so every life has a fate.
function HW.fatesOf(pack: any): { any }
	local cfg = pack.hunterWorld
	return (cfg and cfg.fates) or {}
end

function HW.fateOf(sim: any, life: any): any
	local cause = string.lower(tostring(life.cause or ""))
	local best = nil
	for _, f in HW.fatesOf(sim.pack) do
		local fits = true
		if f.cause and not string.find(cause, string.lower(f.cause), 1, true) then
			fits = false
		end
		if fits and f.when and next(f.when) ~= nil and not Conditions.check(f.when, life, sim.pack, { noChance = true }) then
			fits = false
		end
		if fits then
			local p, bp = f.priority or 0, if best then best.priority or 0 else -math.huge
			if best == nil or p > bp or (p == bp and (f.rarity or 1) > (best.rarity or 1)) then
				best = f
			end
		end
	end
	return best
end

-- what a player's collection shows: found fates in full, locked ones as a hint
function HW.fateList(pack: any, found: { [string]: number }?): any
	local list, got = {}, 0
	for i, f in HW.fatesOf(pack) do
		local n = found and found[f.id] or 0
		if n > 0 then
			got += 1
		end
		table.insert(list, {
			id = f.id,
			order = i,
			name = if n > 0 then f.name else "???",
			desc = if n > 0 then f.desc else nil,
			hint = f.hint,
			rarity = f.rarity or 1,
			canon = f.canon ~= false,
			count = n,
		})
	end
	table.sort(list, function(a, b)
		if a.canon ~= b.canon then
			return a.canon
		end
		if a.rarity ~= b.rarity then
			return a.rarity < b.rarity
		end
		return a.order < b.order
	end)
	return { list = list, found = got, total = #list }
end

function HW.summary(sim: any, life: any): any
	local cfg = cfgOf(sim.pack)
	local gw = life.gw
	local _, mode = HW.modeOf(sim, life)
	local prank = HW.playerRank(sim, life)
	local latest = {}
	for i = #gw.news, math.max(1, #gw.news - 2), -1 do
		table.insert(latest, gw.news[i])
	end
	-- (the skyline behind the life, client/BackdropSkyline) this year's Gates in the life's own
	-- district: a break, a Red Gate or an S-rank one shows behind the screens
	local here = {}
	for _, r in gw.recent do
		if r.year == life.year and r.district == life.district and #here < 4 then
			table.insert(here, { kind = r.kind, rank = r.rank and HW.rankLetter(r.trueRank or r.rank) or nil, broke = r.broke or nil, outcome = r.outcome })
		end
	end
	return {
		here = here, licensed = life.flags.licensed == true,
		canLicence = HW.canLicence(sim, life) or nil, -- (GET MY LICENCE: the life screen's button)
		mode = gw.mode,
		modeName = mode.name,
		gateYear = life.year - cfg.firstYear,
		beforeGates = life.year < cfg.firstYear,
		rewritten = life.flags.world_rewritten == true,
		rank = if prank > 0 then HW.rankLetter(prank) else nil,
		-- (before the awakening) the class picked in the creator: the one this life wakes up as
		wakesAs = if prank <= 0 then HW.pickedClass(sim, life) else nil,
		damage = gw.damage[life.district] or 0,
		latest = latest,
		counts = gw.counts,
		-- (guilds) the Hunter app's unread alerts, and your guild's short name
		alerts = if cfg.guilds and life.gd then cfg.guilds.unread(life) else nil,
		-- (pack.fallout) how the streets are: { level = 0 calm, 1 uneasy, 2 chaos, word, line, why }
		order = if sim.pack.fallout then sim.pack.fallout.orderView(life) else nil,
		guild = if cfg.guilds and life.gd and life.gd.guild and cfg.guilds.byId[life.gd.guild] then cfg.guilds.byId[life.gd.guild].short else nil,
	}
end

function HW.view(sim: any, life: any): any
	if not life.gw or not sim.pack.hunterWorld then
		return nil
	end
	local cfg = cfgOf(sim.pack)
	local gw = life.gw
	local _, mode = HW.modeOf(sim, life)
	local d = sim:districtDef(life)
	local news = {}
	for i = #gw.news, math.max(1, #gw.news - 24), -1 do
		table.insert(news, gw.news[i])
	end
	local recent = {}
	for i = #gw.recent, 1, -1 do
		table.insert(recent, gw.recent[i])
	end
	local hist = {}
	for i = #gw.history, math.max(1, #gw.history - 30), -1 do
		table.insert(hist, gw.history[i])
	end
	local prank = HW.playerRank(sim, life)
	return {
		mode = gw.mode,
		modeName = mode.name,
		year = life.year,
		gateYear = life.year - cfg.firstYear,
		beforeGates = life.year < cfg.firstYear,
		rewritten = life.flags.world_rewritten == true,
		city = d.city or d.name,
		country = (countryOf(cfg, d).name),
		damage = gw.damage[life.district] or 0,
		news = news,
		recent = recent,
		history = hist,
		counts = gw.counts,
		rank = if prank > 0 then HW.rankLetter(prank) else nil,
		lost = gw.lost,
		-- (how the streets are, and since which Gate: the first line of the News)
		streets = if sim.pack.fallout and life.year >= cfg.firstYear then sim.pack.fallout.orderView(life) else nil,
	}
end


-- ── going down out in the walked city (server/HunterLive: the character's Died) ──
-- Two ways down, and both are said plainly (client/UI/FellScreen):
--   HW.fellInFight(sim, life, report, { rank?, where?, inGate?, cause?, how? })  a blow took the last of the
--       Health: ONE LIFE IS ONE LIFE, the life ends. Its death record says how it happened here
--       (not the last card's fight: the stale clash and hit are cleared), what it cost, and what
--       would have helped. Returns the cause.
--   HW.knockedOut(sim, life, report)  no blow did it (a reset, a fall out of the world): not a
--       death, but not free either. You black out and wake at a clinic, and pay its bill
--       (KNOCKOUT_BILL of the money, at least 1 and at most KNOCKOUT_CAP; never more than you
--       have). Returns the bill (0 when there was nothing to pay with) and the line it says.
HW.FELL_COST = "This life is over. Its money, rank, level, gear and people stay behind with it."
HW.FELL_KEEP = "What carries on: your family name and its renown, the perks you unlocked, your outfits, and any legendary weapon (it goes into the family vault)."
HW.KNOCKOUT_BILL, HW.KNOCKOUT_CAP = 0.05, 200
function HW.fellInFight(sim: any, life: any, report: any, info: any?): string
	local o = info or {}
	local where = if type(o.where) == "string" and o.where ~= "" then o.where else "the street"
	local letter = if tonumber(o.rank) then HW.rankLetter(math.clamp(math.floor(tonumber(o.rank) :: number), 1, 6)) else nil
	local what = if letter then article(letter .. "-rank monster") else "a monster"
	local cause = if o.cause then tostring(o.cause) else string.format("Fell fighting %s %s", what, if where == "the street" then "in the street" else "at " .. where)
	-- (the record says what happened out here, not what the last card's fight did)
	life.lastClash, life.lastHit, life.lastChoice = nil, nil, nil
	life.scene = if o.inGate then "a Gate, walked into" else "the city, out walking (" .. where .. ")"
	sim:kill(life, report, cause)
	local d = life.death
	if type(d) == "table" then
		d.lines = d.lines or {}
		d.tips = d.tips or {}
		-- (whatever the record put there by default goes: this is what happened)
		for i = #d.lines, 1, -1 do
			if d.lines[i] == "Nothing in particular did it. The years did." or string.sub(d.lines[i], 1, 22) == "It happened during: th" then
				table.remove(d.lines, i)
			end
		end
		local who = string.upper(string.sub(what, 1, 1)) .. string.sub(what, 2)
		table.insert(d.lines, if o.how then tostring(o.how) else string.format("%s's blow took the last of your Health. One life is one life: a fall in a fight ends it.", who))
		table.insert(d.lines, HW.FELL_COST)
		table.insert(d.lines, HW.FELL_KEEP)
		d.walked = { where = where, rank = tonumber(o.rank), inGate = o.inGate == true }
		table.insert(d.tips, "Back off when your Health runs low: out of the fight, it comes back slowly.")
		table.insert(d.tips, "Guard or dodge the big, slow blows, and carry potions.")
		table.insert(d.tips, "Fight monsters of your own rank, or fight them with others.")
	end
	return cause
end
function HW.knockedOut(sim: any, life: any, report: any): (number, string)
	if not life or not life.alive then
		return 0, ""
	end
	local Money = require(script.Parent.Money) :: any
	local have = math.max(0, tonumber(life.money) or 0)
	local bill = math.min(have, math.clamp(math.floor(have * HW.KNOCKOUT_BILL + 0.5), 1, HW.KNOCKOUT_CAP))
	local text
	if bill > 0 then
		life.money -= bill
		text = string.format("You blacked out in the street and woke up at the clinic. The bill: %s.", Money.say(bill))
	else
		text = "You blacked out in the street and woke up at the clinic. They let you off the bill this time."
	end
	local st = HW.state(life)
	st.knockouts = (st.knockouts or 0) + 1
	sim:push(life, report, { kind = "log", text = text, deltas = if bill > 0 then { money = -bill } else nil, thread = "danger" })
	return bill, text
end

return HW
