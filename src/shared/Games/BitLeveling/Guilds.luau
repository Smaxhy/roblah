--[[
	GUILDS, GATE ALERTS, ACCESS AND THE GATE-RIGHTS AUCTION (BitLeveling, ORIGINAL GAME CONTENT
	on canon's rules: the Association measures a Gate and sells the licence to raid it; guilds
	buy them; Gates nobody bought go on its roster; a break is everyone's).

	Pure Luau (no Roblox services), read by the engine through pack.hunterWorld.guilds
	(Engine/HunterWorld.luau calls claim, sought, year, after, op, ownerLine). Deterministic: a
	life's guild decisions run on a stream of their own (life.gd.rng), so they never shift the
	life's own dice.

	THE GUILDS (GuildList.luau): 22 original guilds in four tiers (small, mid, major, top), each
	with a master and officers, members, a specialty (Guilds.THEMES), reputation and wealth,
	colours and a crest, a headquarters (the live city's six have towers: Map.marks.guild_<id>),
	a motto, a history and what it takes to get in.

	1 CLAIMS. When the world makes a Gate (HW.year), a guild that works that city holds about half
	  of those from C-rank up: by the Gate's rank (each tier has the ranks it buys), the guild's
	  wealth and its specialty. E and D are everybody's. inc.owner = guild id, or nil (the
	  Association's roster). Some of the rare and high ones (A and S, an odd reading, a strange
	  theme) go to AUCTION instead. A held Gate is not a locked door: any Hunter of the right rank
	  goes in for a small fee (Guilds.gateFee), taken from the winnings and only on a clear.
	2 ACCESS. Guilds.access(sim, life, inc) -> { ok, route, label, how }. Routes: emergency (a
	  break), licence (yours: won at auction, or your own guild's at the desk), contract (a
	  guild hired you), crew (a crewmate with access invited you), guild (your guild's Gate and
	  you're on its strike list), paid (another guild holds it: its fee, on a clear), roster
	  (nobody bought it, and your rank is near enough).
	  Without access, `how` says how to get it.
	3 ALERTS. The Hunter app (life.gd.alerts): a few a year (Guilds.ALERTS_PER_YEAR), the most
	  urgent first, kept to Guilds.ALERT_MAX, each with its access; settings pick which kinds.
	  Acting on one with access puts the Gate's raid card up (GO IN walks into its dungeon).
	4 MEMBERSHIP. Apply (a test or an interview card), accepted or refused; ranks Recruit,
	  Member, Strike Team, Officer, Vice Master (the guild careers' ladders: Careers.luau);
	  favour and loyalty; leave, or be poached; the guild's own cards (Events/Guild_Life.luau).
	  A life in a guild career with no guild (an old save, or a job taken off the jobs list) is
	  given one of its city's guilds of the right tier, and a life that leaves the career leaves.
	5 THE AUCTION. Lots: rank, theme, yield, risk, the bid and who holds it, the NPC guilds
	  bidding (each values it by its wealth, specialty and rivalries), days left. A player's bid
	  is held in full (escrow) and refunded when outbid; the winner holds the licence. An NPC
	  winner raids it and the news says so. server/HunterLive/GateAccess.luau runs the same lots
	  on a clock for the live city's Gates.
]]

local Engine = script.Parent.Parent.Parent:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
-- money in words (Engine/Money): "1.25 billion won" past a thousand million
local Money = require(Engine:WaitForChild("Money"))
local function cash(n: any): string
	return Money.say(tonumber(n) or 0)
end
-- (HunterWorld reads the guilds from the pack, never requires this module: no cycle)
local HW = require(Engine:WaitForChild("HunterWorld"))
local LIST = require(script.Parent:WaitForChild("GuildList"))

local G = {}
-- (a guild's named Hunters and who of them comes in with you; its Gates and its place in the world)
G.people = require(script.Parent:WaitForChild("GuildPeople"))
G.record = require(script.Parent:WaitForChild("GuildRecord"))

G.list = LIST
G.byId = {}
for i, g in LIST do
	g.order = i
	G.byId[g.id] = g
end

local function cap(text: string): string
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end
G.cap = cap

-- a guild's grade: the rank of the strongest Hunter on its books (S only where it keeps S-rank
-- Hunters, which few do). The directory sorts and badges by it.
function G.gradeOf(def: any): number
	if (def.sRanks or 0) > 0 then
		return 6
	end
	local best = def.master and def.master.rank or 1
	for _, o in def.officers or {} do
		best = math.max(best, o.rank or 1)
	end
	return best
end

-- (a hash of a string, for the steady numbers below: the same every time)
local function hashOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

-- what the public has thought of a guild over the years (its reputation, Gate Year by Gate
-- Year, up to now): from its founding to today's number, with the ups and downs every guild
-- has. Up to `points` numbers; { { year, rep } }.
function G.repTrend(def: any, year: number?, points: number?): { { number } }
	local now = math.max((def.founded or 1) + 1, math.floor(year or 8))
	local from = def.founded or 1
	local n = math.clamp(now - from + 1, 2, points or 8)
	local h = hashOf(def.id .. ":trend")
	local start = math.clamp(def.rep - 8 - (h % 20), 20, 95)
	local out = {}
	for i = 1, n do
		local t = (i - 1) / (n - 1)
		local y = math.floor(from + (now - from) * t + 0.5)
		local wobble = ((hashOf(def.id .. ":" .. i) % 13) - 6) * (1 - t)
		local v = start + (def.rep - start) * t + wobble
		if i == n then
			v = def.rep
		end
		table.insert(out, { y, math.clamp(math.floor(v + 0.5), 0, 100) })
	end
	return out
end

-- the ranks letters, and what a Gate of each rank pays one Hunter (million won: the raid
-- cards' own numbers, Events/Incidents.luau)
local LETTERS = { "E", "D", "C", "B", "A", "S" }
G.PAY = { { 1, 3 }, { 3, 9 }, { 10, 30 }, { 40, 120 }, { 200, 600 }, { 2000, 8000 } }
-- the Association's licence fee by rank (Spec: hunterWorld.licence)
G.FEE = { 1, 2, 8, 30, 150, 1800 }

-- ── tiers ───────────────────────────────────────────────────────────────────
-- minRank..maxRank: the Gates a tier buys; appetite: how keen; purse: what its richest can
-- pay at auction (million won, x wealth/100); career: the ladder its Hunters are on
G.TIERS = {
	small = { id = "small", name = "Small guild", order = 1, minRank = 1, maxRank = 3, appetite = 0.8, purse = 60 },
	mid = { id = "mid", name = "Mid-size guild", order = 2, minRank = 1, maxRank = 4, appetite = 1, purse = 420 },
	major = { id = "major", name = "Major guild", order = 3, minRank = 2, maxRank = 5, appetite = 1.35, purse = 2600 },
	top = { id = "top", name = "Top guild", order = 4, minRank = 3, maxRank = 6, appetite = 1.8, purse = 16000 },
}
G.TIER_ORDER = { "top", "major", "mid", "small" }

-- the ranks inside a guild, and how each guild career's ladder reads as them
G.RANK_NAMES = { "Recruit", "Member", "Strike Team", "Officer", "Vice Master" }
G.CAREER_RANKS = {
	guild_hunter = { 1, 2, 3, 3, 4 }, -- Trainee, Member, Strike Team, Squad Leader, Guild Officer
	elite_guild = { 3, 3, 4, 4, 5 }, -- Strike Member, Strike Lead, Assault Captain, Executive, Vice Guild Master
}

-- ── themes: what's inside a Gate, from its monsters (then its place) ───────────
G.THEMES = {
	strange = { name = "Strange places", words = { "labyrinth", "floating", "maze", "mimic", "nobody had a name", "spoke" }, rare = true },
	demons = { name = "Demons and dark elves", words = { "demon", "dark", "black iron", "abyss" }, rare = true },
	undead = { name = "The undead", words = { "skeleton", "ghoul", "wraith", "grave", "lich", "crypt", "dead kingdom" } },
	frost = { name = "Ice and snow", words = { "ice", "frost", "frozen", "snow" } },
	fire = { name = "Fire and ash", words = { "fire", "volcanic", "red sand", "desert", "ember" } },
	fliers = { name = "Wings: harpies, wyverns, drakes", words = { "harp", "wyvern", "drake", "dragon" } },
	water = { name = "Water and swamp", words = { "naga", "kraken", "siren", "lizard", "serpent", "flooded", "swamp", "sunken", "aquatic" } },
	insects = { name = "Insects and crawlers", words = { "spider", "beetle", "mantis", "mantises", "scorpion", "crawler", "centipede", "ant", "hive" } },
	mines = { name = "Mines, golems and dwarves", words = { "dwarf", "golem", "mine", "crystal", "rune", "construct", "forge", "iron" } },
	vermin = { name = "Goblins and vermin", words = { "goblin", "hobgoblin", "kobold", "rat", "bat", "slime", "wisp", "mandrake" } },
	orcs = { name = "Orcs, trolls and giants", words = { "orc", "troll", "ogre", "giant", "minotaur", "colossus" } },
	beasts = { name = "Beasts", words = { "wolf", "wolves", "boar", "bear", "lycan", "hound", "warhound", "tiger", "basilisk", "centaur" } },
	elves = { name = "Elves and old forests", words = { "elf", "elves", "treant", "mushroom", "jungle", "forest" } },
}
G.THEME_ORDER = { "strange", "demons", "undead", "frost", "fire", "fliers", "water", "insects", "mines", "vermin", "orcs", "beasts", "elves" }

local function matches(text: string, words: { string }): boolean
	for _, w in words do
		if string.find(text, "%f[%a]" .. w) then
			return true
		end
	end
	return false
end

function G.themeOf(inc: any): string
	if type(inc.theme) == "string" and G.THEMES[inc.theme] then
		return inc.theme
	end
	local mon = string.lower(tostring(inc.monster or ""))
	local env = string.lower(tostring(inc.env or ""))
	for _, id in G.THEME_ORDER do
		if matches(mon, G.THEMES[id].words) then
			return id
		end
	end
	for _, id in G.THEME_ORDER do
		if matches(env, G.THEMES[id].words) then
			return id
		end
	end
	return "orcs"
end

-- what the whole Gate is likely to yield (crystals and drops, million won): a raid party's
-- pay times what a guild master's haul is (Incidents: haul = pay x 2.8)
function G.yieldOf(rank: number, odd: boolean?): { number }
	local r = math.clamp(math.floor(rank), 1, 6)
	if odd then
		r = math.min(6, r + 2)
	end
	local p = G.PAY[r]
	local f = if odd then 3.4 else 2.8
	return { math.floor(p[1] * f), math.floor(p[2] * f) }
end

G.RISK_NAMES = { "Low", "Moderate", "High", "Severe", "Extreme" }
function G.riskOf(inc: any): number
	local r = inc.readRank or inc.rank or 1
	local risk = 1 + (if r >= 3 then 1 else 0) + (if r >= 5 then 1 else 0)
	local th = G.THEMES[G.themeOf(inc)]
	if th and th.rare then
		risk += 1
	end
	if inc.odd then
		risk += 2
	end
	return math.clamp(risk, 1, 5)
end

-- days from the reading to the raid (what an alert says: "raid in 2 days")
function G.raidIn(inc: any): number
	local from = inc.responseDay or inc.foundDay or 0
	local to = inc.raidDay or inc.breakDays or (from + 2)
	return math.max(1, math.ceil(to - from))
end

-- ── a life's guild state (made the first time it's needed: old saves have none) ──
function G.state(life: any): any
	local gd = life.gd
	if gd == nil then
		gd = {
			v = 1,
			rng = Rng.seed((life.rng or 1) * 31 + 7919),
			guild = nil,
			favour = 0,
			loyalty = 0,
			applied = {},
			refused = {},
			met = {},
			licences = {},
			contracts = {},
			invites = {},
			alerts = {},
			seq = 0,
			set = { guild = true, roster = true, contract = true, auction = true, warn = true, other = false },
			lots = {},
			day = 0,
			stats = {},
		}
		life.gd = gd
	end
	return gd
end

local function count(gd: any, key: string, n: number?)
	gd.stats = gd.stats or {}
	gd.stats[key] = (gd.stats[key] or 0) + (n or 1)
end
G.count = count

function G.guildOf(life: any): any
	local gd = life.gd
	return gd and gd.guild and G.byId[gd.guild] or nil
end

-- your rank inside your guild (1 Recruit .. 5 Vice Master), from your career's ladder
function G.rankOf(life: any): number
	local gd = life.gd
	if not gd or not gd.guild then
		return 0
	end
	if gd.vice then
		return 5
	end
	local c = life.career
	local map = c and G.CAREER_RANKS[c.id]
	if not map then
		return 1
	end
	return map[math.clamp(c.rank or 1, 1, #map)]
end

G.people.rankOf = G.rankOf

function G.rankName(i: number): string
	return G.RANK_NAMES[math.clamp(i, 1, 5)]
end

local function hwOf(sim: any): any
	return sim.pack.hunterWorld
end
local function prankOf(sim: any, life: any): number
	local form = sim.pack.forms and sim.pack.forms[life.form or ""]
	return (form and form.hunterRank) or 0
end
G.prankOf = prankOf

local function countryOfLife(sim: any, life: any): string
	local d = sim:districtDef(life)
	return d.country or "home"
end

local function works(g: any, district: string?, country: string?, rank: number): boolean
	if district and table.find(g.districts, district) then
		return true
	end
	-- a top guild buys the big Gates anywhere in its country
	return g.tier == "top" and country == g.country and rank >= 4
end

-- the guilds of a place, by tier
function G.guildsIn(district: string?, country: string?): { any }
	local out = {}
	for _, g in LIST do
		if (district and table.find(g.districts, district)) or (district == nil and g.country == country) then
			table.insert(out, g)
		end
	end
	return out
end

-- which career a guild puts a Hunter of this rank on
function G.careerFor(def: any, prank: number): string
	if (def.tier == "major" or def.tier == "top") and prank >= 4 then
		return "elite_guild"
	end
	return "guild_hunter"
end

-- ── membership kept in step with the careers ────────────────────────────────
-- (a life in a guild career has a guild; a life that left the career has left it)
function G.ensure(sim: any, life: any)
	local gd = G.state(life)
	local cid = life.career and life.career.id
	local inCareer = cid ~= nil and G.CAREER_RANKS[cid] ~= nil
	if gd.guild and (not G.byId[gd.guild] or not inCareer) then
		gd.former = gd.former or {}
		gd.former[gd.guild] = life.year
		gd.guild = nil
		gd.vice = nil
		gd.favour = 0
	end
	-- Nobody is put in a guild they didn't pick. The one card that signs you (the Kestrel Guild's
	-- chapter, a choice you make) names its guild; any other guild career without a guild (a life
	-- saved before guilds, a guild that's gone) carries on as a freelancer, rank kept.
	if inCareer and not gd.guild then
		if life.flags.hc_kestrel and G.byId.kestrel and not (gd.former and gd.former.kestrel) then
			gd.guild = "kestrel"
			gd.joined = gd.joined or life.year
			gd.favour = math.max(gd.favour or 0, 20)
			gd.loyalty = math.max(gd.loyalty or 0, 30)
			count(gd, "join_career")
		elseif sim.pack.careers and sim.pack.careers.freelance_hunter then
			life.career.id = "freelance_hunter"
			count(gd, "freelance_kept")
		end
	end
	life.flags.gd_member = if gd.guild then true else nil
	for _, t in G.TIER_ORDER do
		life.flags["gd_tier_" .. t] = nil
	end
	local def = G.guildOf(life)
	if def then
		life.flags["gd_tier_" .. def.tier] = true
	end
	-- (what the guild cards wait on: Events/Guild_Life.luau)
	life.flags.gd_officer = if G.rankOf(life) >= 4 then true else nil
	life.flags.gd_favoured = if def and (gd.favour or 0) >= 60 then true else nil
	life.flags.gd_loyal = if def and (gd.loyalty or 0) >= 60 then true else nil
	life.flags.gd_met_master = if def and gd.met[def.master.name] then true else nil
	life.flags.gd_met_officer = if def and def.officers[1] and gd.met[def.officers[1].name] then true else nil
end

-- ── 1. CLAIMS: who holds a Gate's licence ──────────────────────────────────
-- (with the auctions, about half of the Gates from C-rank up are a guild's; E and D are open)
local CLAIM_P = { 0, 0, 0.5, 0.48, 0.42, 0.35 } -- that a guild holds it before the public hears
local AUCTION_P = { 0, 0, 0.03, 0.08, 0.2, 0.3 } -- that the Association auctions it instead
G.CLAIM_P, G.AUCTION_P = CLAIM_P, AUCTION_P

-- what a guild takes from an outside Hunter who clears a Gate it holds: about a fourteenth of
-- what the raid card pays (5 to 10 of every 100), and nothing if they don't clear it
-- (friends of your guild ask less, its rivals more: GuildPeople.tie)
G.FEE_SHARE = 0.07
G.FEE_TIE = { friend = 0.05, rival = 0.1 }
function G.gateFee(rank: number?, tie: string?): number
	local p = G.PAY[math.clamp(math.floor(tonumber(rank) or 1), 1, 6)]
	return math.max(1, math.floor((p[1] + p[2]) / 2 * 1.1 * (G.FEE_TIE[tie or ""] or G.FEE_SHARE) + 0.5))
end
-- what this life would be asked for this Gate
function G.feeFor(life: any, inc: any): number
	return G.gateFee(inc.readRank, G.people.tie(G.guildOf(life), G.byId[inc.owner or ""]))
end

-- the guilds that would buy this Gate, and how much each wants it
local function buyers(inc: any, district: string?, country: string?, lost: any?): ({ any }, { number })
	local r = inc.readRank or 1
	local theme = G.themeOf(inc)
	local list, ws = {}, {}
	for _, g in LIST do
		local tier = G.TIERS[g.tier]
		local displaced = lost and lost[g.home] and not (district and district ~= g.home and table.find(g.districts, district))
		if not displaced and r >= tier.minRank and r <= tier.maxRank and works(g, district, country, r) then
			local w = (g.wealth / 100) * tier.appetite
			if table.find(g.specialty, theme) then
				w *= 2.2
			end
			-- (a guild looks after its own district first)
			if g.home == district then
				w *= 1.6
			end
			-- a guild sweet on its own ranks (a top guild hardly bothers with a C)
			if r == tier.maxRank or r == tier.maxRank - 1 then
				w *= 1.4
			end
			table.insert(list, g)
			table.insert(ws, w)
		end
	end
	return list, ws
end

local function setOwner(inc: any, g: any?)
	if g then
		inc.owner = g.id
		inc.ownerName = g.name
		inc.ownerShort = g.short
		inc.guild = g.name
	else
		inc.owner = nil
		inc.ownerName = nil
		inc.ownerShort = nil
	end
end
G.setOwner = setOwner

-- (HW.year, for every Gate the world makes near this life; far = a headline from elsewhere)
function G.claim(sim: any, life: any, inc: any, district: any, far: boolean?)
	local gd = G.state(life)
	local dId = inc.district
	local country = (district and district.country) or inc.country
	local gw = life.gw
	inc.theme = G.themeOf(inc)
	-- a Double Dungeon's reading looks low; now and then the instruments see something odd
	if inc.kind == "double" and Rng.chance(gd, 0.6) then
		inc.odd = true
	end
	if inc.unseen then
		-- nobody bought what nobody saw
		setOwner(inc, nil)
		inc.guild = nil
		return
	end
	local r = inc.readRank or 1
	local theme = G.THEMES[inc.theme]
	local list, ws = buyers(inc, dId, country, gw and gw.lost)
	-- (Variety.luau) the guilds rising and falling in this life's world buy more, or less
	local lean = life.vary and life.vary.guilds
	if lean then
		for i, g in list do
			ws[i] *= lean[g.id] or 1
		end
	end
	-- (an auction needs a raid to sell: not a Gate that broke before anyone went in)
	if not far and #list > 0 and not inc.sought and inc.raidDay and not inc.broke then
		local p = AUCTION_P[r] + (if inc.odd then 0.85 else 0) + (if theme and theme.rare and r >= 3 then 0.2 else 0)
		if Rng.chance(gd, math.min(0.95, p)) then
			inc.auction = true
			setOwner(inc, nil)
			inc.guild = "the licence auction's winner"
			return
		end
	end
	-- (a guild that holds a Gate never shuts a Hunter out: whoever the open roster would have
	-- taken may go in for its fee. G.access, route "paid")
	if #list > 0 and Rng.chance(gd, CLAIM_P[r]) then
		setOwner(inc, list[Rng.weighted(gd, ws) or 1])
		count(gd, "claimed")
	else
		setOwner(inc, nil)
		inc.guild = "Association open roster"
		count(gd, "roster")
	end
end

-- a live city's Gate (server/HunterLive/GateAccess): one of the guilds that work the city, by
-- its size, what it is good at and whose streets it opened on (`turf`: the city's district), or
-- the roster
function G.claimLive(st: any, inc: any, ids: { string }, turf: string?): boolean
	inc.theme = G.themeOf(inc)
	local r = inc.readRank or 1
	if inc.unseen then
		setOwner(inc, nil)
		return false
	end
	local list, ws = {}, {}
	for _, id in ids do
		local g = G.byId[id]
		local tier = g and G.TIERS[g.tier]
		if tier and r <= tier.maxRank and r >= math.min(tier.minRank, 2) then
			local w = (g.wealth / 100) * tier.appetite * (if table.find(g.specialty, inc.theme) then 2.2 else 1)
			if turf and G.people.turf(g) == turf then
				w *= 4
			end
			table.insert(list, g)
			table.insert(ws, w)
		end
	end
	if #list > 0 and Rng.chance(st, CLAIM_P[r]) then
		setOwner(inc, list[Rng.weighted(st, ws) or 1])
		return true
	end
	setOwner(inc, nil)
	return false
end

-- the guild a licence was bought out from under: a rival of yours, or another guild of the city
function G.rivalName(life: any): string
	local gd = G.state(life)
	local mine = gd.guild and G.byId[gd.guild]
	local rival = mine and mine.rivals[1] and G.byId[mine.rivals[1]]
	if not rival then
		local others = {}
		for _, g in G.guildsIn(life.district, nil) do
			if g.id ~= gd.guild then
				table.insert(others, g)
			end
		end
		rival = Rng.pick(gd, others)
	end
	return if rival then rival.name else "a bigger guild"
end

-- (HW.seekRaid) the Gate a Hunter went looking for: the roster's, their guild's, their own
function G.sought(sim: any, life: any, inc: any, aff: string?)
	G.ensure(sim, life)
	local gd = G.state(life)
	inc.theme = G.themeOf(inc)
	inc.auction = nil
	inc.rival = G.rivalName(life)
	if aff == "guild" and gd.guild then
		setOwner(inc, G.byId[gd.guild])
	elseif aff == "own" then
		inc.owner = "own"
		inc.ownerName = "the " .. tostring(life.last) .. " Guild"
		inc.ownerShort = "your guild"
		inc.guild = inc.ownerName
	else
		setOwner(inc, nil)
	end
end

-- the line a Gate card carries about its licence ({gOwnerLine})
function G.ownerLine(inc: any): string
	if inc.owner == "own" then
		return "Licence: at the Association's desk, for your guild to buy."
	elseif inc.owner == "player" then
		return "Licence: yours, won at auction."
	elseif inc.ownerName then
		return string.format("Held by %s. Its team goes in in %d %s, if nobody has cleared it.", inc.ownerName, G.raidIn(inc), if G.raidIn(inc) == 1 then "day" else "days")
	elseif inc.auction then
		return "The licence is up for auction at the Association."
	end
	return "Association roster (unclaimed)."
end

-- ── 2. ACCESS ──────────────────────────────────────────────────────────────
-- on the strike list: Strike Team and up, or a Member the guild trusts with a Gate their rank fits
function G.onStrikeList(sim: any, life: any, inc: any): boolean
	local gd = G.state(life)
	local gr = G.rankOf(life)
	if gr >= 3 then
		return true
	end
	return gr == 2 and (gd.favour or 0) >= 40 and (inc.readRank or 1) <= prankOf(sim, life)
end

local function keyOf(inc: any): string
	return if inc.key then tostring(inc.key) else tostring(inc.n)
end
G.keyOf = keyOf

function G.access(sim: any, life: any, inc: any): any
	local gd = G.state(life)
	local prank = prankOf(sim, life)
	local key = keyOf(inc)
    if inc.owner and inc.owner ~= "own" and inc.owner ~= "player" and not G.byId[inc.owner] then setOwner(inc,nil) end
    if prank <= 0 then
		return { ok = false, route = "none", label = "Civilian", how = "Only licensed Hunters go into Gates. Keep clear of the cordon." }
	end
	if not life.flags.licensed then
		return { ok = false, route = "none", label = "Unregistered", how = "Press GET MY LICENCE on your life screen first. It's free, and there's no exam." }
	end
	if inc.broke or inc.breakOut then
		return { ok = true, route = "emergency", label = "Emergency call", how = "It broke: the Association's emergency call goes to every Hunter in range." }
	end
	if gd.licences[key] or inc.owner == "own" or (inc.owner == "player" and inc.holder == life.id) then
		return { ok = true, route = "licence", label = "Your licence", how = "You hold the licence: you lead the raid, and your team can come in with you." }
	end
	local c = gd.contracts[key]
	if c then
		return { ok = true, route = "contract", label = "Contract: " .. tostring(c.short or c.guildName or "a guild"), how = cap(string.format("%s hired you: %s to go in, and a share of the crystals.", tostring(c.guildName or "A guild"), cash(c.fee or 0))) }
	end
	local inv = gd.invites[key]
	if inv then
		return { ok = true, route = "crew", label = "Team invite", how = string.format("%s holds this Gate and asked you in with the team.", tostring(inv.from or "A teammate")) }
	end
	if inc.owner and inc.owner == gd.guild then
		if G.onStrikeList(sim, life, inc) then
			return { ok = true, route = "guild", label = "Your guild's Gate", how = "Your guild holds the licence, and you're on the strike list." }
		end
		if (inc.readRank or 1) <= prank then
			return { ok = true, route = "guild", label = "Your guild's Gate", how = "Your guild holds the licence, and it reads no higher than your own: you go in at the back, with the reserves." }
		end
		return { ok = false, route = "guild", label = "Your guild's Gate", how = "Your guild holds the licence, but it reads above your rank and you're not on the strike list: reach Strike Team, or earn the guild's favour (ask for a place on the strike list)." }
	end
	if inc.auction and not inc.owner then
		return { ok = false, route = "auction", label = "At auction", how = "The Association is auctioning the licence: bid for it on the auction board. The winner and their team go in." }
	end
	-- (a guild war won this season: its Gate rights in that district, Games/BitLeveling/GuildWars)
	if inc.owner and inc.district and type(life.gw) == "table" and type(life.gw.rights) == "table" and life.gw.rights[inc.district] ~= nil then
		local okW, GW = pcall(require, script.Parent:WaitForChild("GuildWars"))
		if okW and GW.hasRights(life, inc.district) then
			return { ok = true, route = "roster", label = "War rights", how = "Your guild won a war for this district this season: you may raid its Gates." }
		end
	end
	if inc.owner then
		local name = inc.ownerShort or inc.ownerName or "another guild"
		if G.canPay(sim, life, inc) then
			local fee = G.feeFor(life, inc)
			local tie = G.people.tie(G.guildOf(life), G.byId[inc.owner])
			local why = if tie == "friend" then " (less, for a friend of your guild)" elseif tie == "rival" then " (more, for a rival of your guild)" else ""
			return { ok = true, route = "paid", fee = fee, tie = tie, label = "Held by " .. name, how = cap(string.format("%s holds this Gate. Its fee is %s%s, taken only if you clear it. You keep the rest, and everything you find.", tostring(inc.ownerName or name), cash(fee), why)) }
		end
		return { ok = false, route = "owned", label = "Held by " .. name, how = cap(string.format("%s holds this Gate, and it reads two or more ranks above your licence. Join %s, or win the next licence at auction.", tostring(inc.ownerName or name), tostring(name))) }
	end
	local r = inc.readRank or 1
	if r > prank + 1 then
		return { ok = false, route = "roster", label = "Association roster", how = "It's on the Association's roster, but it reads two or more ranks above your licence: the roster won't take you. A guild could, or the auction." }
	end
	return { ok = true, route = "roster", label = "Association roster", how = "Nobody bought it: sign the Association's roster and go in with the party it assembles." }
end

-- the raid card a route goes in by (nil: no card for it)
function G.cardFor(sim: any, inc: any, route: string): string?
	local ev = sim.eventsById
	local function has(id: string): string?
		return if ev[id] then id else nil
	end
	if route == "emergency" then
		local L = LETTERS[math.clamp(inc.rank or 1, 1, 6)]
		return has("hw_break_" .. L .. "_h") or has("hw_break_" .. L)
	end
	local L = LETTERS[math.clamp(inc.readRank or 1, 1, 6)]
	if inc.kind == "red" then
		return has("hw_red_" .. L)
	elseif inc.kind == "double" then
		return has("hw_double_" .. L)
	end
	local suffix = ({ roster = "", guild = "_guild", licence = "_lic", contract = "_contract", paid = "_paid", crew = "_crew" })[route]
	if suffix == nil then
		return nil
	end
	if route == "licence" and inc.owner == "own" then
		return has("hw_raid_" .. L .. "_own") or has("hw_raid_" .. L .. "_lic")
	end
	return has("hw_raid_" .. L .. suffix)
end

-- ── 3. ALERTS ──────────────────────────────────────────────────────────────
G.ALERT_MAX = 12 -- kept in the app
G.ALERTS_PER_YEAR = 4 -- new Gate alerts a year, at most (the most urgent)
G.LIVE_ALERTS = 6 -- live-city alerts kept
G.SETTINGS = {
	{ id = "guild", name = "Your guild's Gates" },
	{ id = "roster", name = "Roster Gates you can sign" },
	{ id = "contract", name = "Guild contracts" },
	{ id = "auction", name = "Licence auctions" },
	{ id = "warn", name = "Red Gates and breaks" },
	{ id = "other", name = "Other guilds' Gates" },
	{ id = "war", name = "Rivals who want a war" },
}
local SETTING_OF = { guild = "guild", roster = "roster", contract = "contract", auction = "auction", outbid = "auction", won = "auction", lost = "auction", red = "warn", ["break"] = "warn", near = "warn", owned = "other", challenge = "war", licence = nil, invite = nil, live = nil }
local PRIORITY = { licence = 100, invite = 95, guild = 90, red = 86, ["break"] = 84, contract = 70, roster = 60, auction = 50, owned = 30, near = 20 }

local function compact(inc: any): any
	return {
		n = inc.n, key = inc.key, rank = inc.rank, readRank = inc.readRank, kind = inc.kind, place = inc.place, placeName = inc.placeName,
		city = inc.city, country = inc.country, district = inc.district, env = inc.env, monster = inc.monster, outcome = inc.outcome,
		casualties = inc.casualties, hunterLosses = inc.hunterLosses, year = inc.year, broke = inc.broke == true, urban = inc.urban,
		owner = inc.owner, ownerName = inc.ownerName, ownerShort = inc.ownerShort, guild = inc.guild, dungeon = inc.dungeon, theme = inc.theme, odd = inc.odd,
		auction = inc.auction, raidDay = inc.raidDay, responseDay = inc.responseDay, foundDay = inc.foundDay, breakDays = inc.breakDays,
		live = inc.live, pos = inc.pos, rival = inc.rival, bigHunt = inc.bigHunt,
	}
end
G.compact = compact

local function where(inc: any): string
	return tostring(inc.placeName or inc.place or "?") .. ", " .. tostring(inc.city or "?")
end

-- the words of an alert about a Gate, by its kind and your access
local function gateAlert(kind: string, inc: any, acc: any): any
	local rw = LETTERS[math.clamp(inc.readRank or 1, 1, 6)] .. "-rank"
	local days = G.raidIn(inc)
	local dayWord = if days == 1 then "1 day" else (days .. " days")
	local title, text, tone, action = "GATE ALERT", "", "plain", "none"
	if kind == "guild" then
		title = string.format("GATE ALERT · %s · %s", rw, inc.city or "?")
		text = string.format("%s, held by %s (your guild): the strike team musters in %s.", where(inc), inc.ownerShort or inc.ownerName or "your guild", dayWord)
		tone = "good"
	elseif kind == "roster" then
		title = string.format("ROSTER · %s · %s", rw, inc.city or "?")
		text = string.format("%s Gate on the Association roster near you, at %s: sign up.", rw, where(inc))
	elseif kind == "licence" then
		title = string.format("YOUR LICENCE · %s · %s", rw, inc.city or "?")
		text = string.format("The licence for %s is yours. Lead the raid when you're ready.", where(inc))
		tone = "good"
	elseif kind == "red" then
		title = "RED GATE WARNING · " .. tostring(inc.city or "?")
		text = string.format("A raid at %s went in and the Gate turned red. Nobody else can go in; keep clear of the cordon.", where(inc))
		tone = "danger"
	elseif kind == "break" then
		title = "DUNGEON BREAK · " .. tostring(inc.city or "?")
		text = string.format("The Gate at %s broke. %s monsters are in the streets.", where(inc), LETTERS[math.clamp(inc.rank or 1, 1, 6)] .. "-rank")
		tone = "danger"
	elseif kind == "auction" then
		title = string.format("AUCTION · %s · %s", rw, inc.city or "?")
		text = string.format("The Association is auctioning the licence for the Gate at %s%s.", where(inc), if inc.odd then " (an unusual reading)" else "")
		action = "bid"
	elseif kind == "owned" then
		title = string.format("GATE ALERT · %s · %s", rw, inc.city or "?")
		text = string.format("%s: held by %s, raid in %s.", where(inc), inc.ownerShort or inc.ownerName or "another guild", dayWord)
	elseif kind == "near" then
		title = string.format("GATE NEAR YOU · %s", inc.city or "?")
		text = string.format("A %s Gate opened at %s. The cordon is up: keep clear.", rw, where(inc))
		tone = if (inc.readRank or 1) >= 4 then "danger" else "plain"
	end
	if acc and acc.ok and kind ~= "red" and kind ~= "near" then
		action = "raid"
	end
	return { title = title, text = cap(text), tone = tone, action = action }
end

-- add an alert to the app (newest first; the oldest drop off)
function G.addAlert(life: any, a: any): any
	local gd = G.state(life)
	gd.seq = (gd.seq or 0) + 1
	a.id = gd.seq
	a.year = a.year or life.year
	a.read = false
	table.insert(gd.alerts, 1, a)
	while #gd.alerts > G.ALERT_MAX do
		table.remove(gd.alerts)
	end
	count(gd, "alert_" .. tostring(a.kind))
	return a
end

local function wants(gd: any, kind: string): boolean
	local s = SETTING_OF[kind]
	if s == nil then
		return true
	end
	return gd.set[s] ~= false
end
G.wants = wants

function G.unread(life: any): number
	local gd = life.gd
	if not gd then
		return 0
	end
	local n = 0
	for _, a in gd.alerts do
		if not a.read and not a.done then
			n += 1
		end
	end
	return n
end

-- the alerts the year's Gates make (HW.year: `incs`, every Gate near this life this year)
local function yearAlerts(sim: any, life: any, incs: { any })
	local gd = G.state(life)
	local prank = prankOf(sim, life)
	local cands = {}
	-- (nobody gets the Hunter app's alerts before 13: the incident cards' own age)
	local minAge = (sim.pack.hunterWorld and sim.pack.hunterWorld.minCardAge) or 13
	if life.age < minAge then
		return
	end
	for _, inc in incs do
		-- (a Gate whose card is already in front of you needs no alert)
		if inc.player == nil then
			local acc = G.access(sim, life, inc)
			local kind: string? = nil
			if inc.kind == "red" and inc.outcome and string.sub(inc.outcome, 1, 3) == "red" then
				kind = "red"
			elseif inc.broke and inc.urban then
				kind = "break"
			elseif prank <= 0 or not life.flags.licensed then
				if inc.urban and (inc.readRank or 1) >= 3 then
					kind = "near"
				end
			elseif acc.route == "licence" then
				kind = "licence"
			elseif inc.auction then
				kind = "auction"
			elseif inc.owner and inc.owner == gd.guild then
				kind = "guild"
			elseif acc.route == "roster" and acc.ok and (inc.readRank or 1) >= prank - 1 then
				kind = "roster"
			elseif inc.owner and (inc.readRank or 1) >= prank - 1 and (inc.readRank or 1) <= prank + 1 then
				kind = "owned"
			end
			if kind and wants(gd, kind) then
				table.insert(cands, { inc = inc, kind = kind, acc = acc, p = (PRIORITY[kind] or 0) + (inc.readRank or 1) })
			end
		end
	end
	table.sort(cands, function(a, b)
		return a.p > b.p
	end)
	local made = 0
	for _, c in cands do
		if made >= G.ALERTS_PER_YEAR then
			count(gd, "alert_capped")
		else
			made += 1
			local w = gateAlert(c.kind, c.inc, c.acc)
			-- a break or a red Gate this year is already over by the time it's news: a warning
			if c.kind == "break" then
				w.action = "none"
			end
			G.addAlert(life, {
				kind = c.kind, title = w.title, text = w.text, tone = w.tone, action = w.action,
				access = c.acc, inc = compact(c.inc), rank = c.inc.readRank, gateKind = c.inc.kind,
				owner = c.inc.ownerName, odd = c.inc.odd,
			})
		end
	end
end

-- a guild offers a contract for one of its Gates near your rank (no guild, or a small one)
local function contractOffer(sim: any, life: any, incs: { any })
	local gd = G.state(life)
	local prank = prankOf(sim, life)
	if prank < 2 or not life.flags.licensed or not wants(gd, "contract") then
		return
	end
	local mine = G.guildOf(life)
	if mine and mine.tier ~= "small" then
		return
	end
	if not Rng.chance(gd, 0.45) then
		return
	end
	local pool = {}
	for _, inc in incs do
		if inc.owner and G.byId[inc.owner] and inc.owner ~= gd.guild and not inc.broke and inc.player == nil and math.abs((inc.readRank or 1) - prank) <= 1 then
			table.insert(pool, inc)
		end
	end
	local inc = Rng.pick(gd, pool)
	if not inc then
		return
	end
	local g = G.byId[inc.owner]
	local p = G.PAY[math.clamp(inc.readRank or 1, 1, 6)]
	local fee = math.max(1, math.floor((p[1] + p[2]) * 0.25))
	local key = keyOf(inc)
	gd.contracts[key] = { guild = g.id, guildName = g.name, short = g.short, fee = fee, year = life.year }
	local acc = G.access(sim, life, inc)
	local rw = LETTERS[math.clamp(inc.readRank or 1, 1, 6)] .. "-rank"
	G.addAlert(life, {
		kind = "contract",
		title = string.format("CONTRACT · %s · %s", g.short, rw),
		text = cap(string.format("%s needs a %s Hunter for the Gate at %s: %s to go in, and a share of the crystals.", g.name, LETTERS[math.clamp(prank, 1, 6)] .. "-rank", where(inc), cash(fee))),
		tone = "good", action = "raid", access = acc, inc = compact(inc), rank = inc.readRank, gateKind = inc.kind, owner = g.name,
	})
end

-- ── 4. MEMBERSHIP ──────────────────────────────────────────────────────────
-- what it takes to get in: { ok, why }
function G.canApply(sim: any, life: any, id: string): (boolean, string?)
	local def = G.byId[id]
	if not def then
		return false, "No such guild."
	end
	local gd = G.state(life)
	if def.open == false then
		return false, def.short .. " doesn't take applications. It takes people it knows."
	end
	if gd.guild == id then
		return false, "You're already in " .. def.short .. "."
	end
	if life.age < 17 then
		return false, "Guilds sign Hunters from 17."
	end
	local prank = prankOf(sim, life)
	if prank <= 0 then
		return false, "Guilds sign awakened Hunters."
	end
	if not life.flags.licensed then
		return false, "Register with the Association first."
	end
	local need = def.entry and def.entry.rank or 1
	-- (pack.ways) what this life did, in front of people who talk to guilds
	local more, numbers, because = 0, true, nil
	if sim.pack.ways then
		more, numbers, because = sim.pack.ways.guild(life)
	end
	need = math.clamp(need + more, 1, 6)
	if prank < need then
		return false, string.format("%s takes %s-rank Hunters and up.%s", def.short, LETTERS[need], if more > 0 and because then " " .. because else "")
	end
	for stat, n in if numbers then (def.entry and def.entry.stats) or {} else {} do
		if (life.stats[stat] or 0) < n then
			return false, string.format("%s wants %d %s.", def.short, n, string.upper(string.sub(stat, 1, 1)) .. string.sub(stat, 2))
		end
	end
	if gd.applied[id] == life.year or gd.refused[id] == life.year then
		return false, "You've applied this year. Try again next year."
	end
	if gd.app then
		return false, "Your other application is still open."
	end
	if life.pending then
		return false, "Decide what to do first."
	end
	if (life.actionsLeft or 0) <= 0 then
		return false, "No actions left this year."
	end
	if life.battle or life.battleWith or life.duel or life.run then
		return false, "Finish what you're doing first."
	end
	return true, if more < 0 then because else nil
end

-- the guild's people, as a card's tokens (and the year's guild cards' tokens)
local function guildTokens(life: any, def: any?): any
	local t = {}
	if def then
		t.gdGuild = def.name
		t.gdShort = def.short
		t.gdMaster = def.master.name
		t.gdOfficer = (def.officers[1] and def.officers[1].name) or def.master.name
		t.gdMotto = def.motto
		t.gdTier = string.lower(G.TIERS[def.tier].name)
		t.gdRival = (def.rivals[1] and G.byId[def.rivals[1]] and G.byId[def.rivals[1]].short) or "a rival guild"
		t.gdRank = G.rankName(math.max(1, G.rankOf(life)))
		t.gdNext = G.rankName(math.min(5, math.max(1, G.rankOf(life)) + 1))
		t.gdTest = if def.entry and def.entry.test == "interview" then "an interview" else "a test Gate"
	end
	return t
end
G.guildTokens = guildTokens

-- the guild cards (Events/Guild_Life.luau): their tokens are your guild's, refreshed each year
G.CARD_IDS = { "gd_payday", "gd_promotion", "gd_vice", "gd_camp", "gd_rivals", "gd_master", "gd_officer", "gd_loyalty", "gd_dues" }
function G.refreshTokens(sim: any, life: any)
	local gw = life.gw
	if not gw then
		return
	end
	local def = G.guildOf(life)
	for _, id in G.CARD_IDS do
		if sim.eventsById[id] then
			if def then
				local slot = gw.byEvent[id]
				if slot == nil or slot.inc == nil then
					gw.byEvent[id] = { tokens = guildTokens(life, def), guild = def.id }
				end
			elseif gw.byEvent[id] and gw.byEvent[id].inc == nil then
				gw.byEvent[id] = nil
			end
		end
	end
end

local function queueGuildCard(sim: any, life: any, id: string, tokens: any): boolean
	if not sim.eventsById[id] or table.find(life.queue, id) then
		return false
	end
	local gw = life.gw
	if gw then
		gw.byEvent[id] = { tokens = tokens }
	end
	table.insert(life.queue, id)
	return true
end

-- apply: a test or an interview card comes up
function G.apply(sim: any, life: any, id: string): (any?, string?)
	local ok, why = G.canApply(sim, life, id)
	if not ok then
		return nil, why
	end
	local def = G.byId[id]
	local gd = G.state(life)
	local report = sim.newReport and sim.newReport() or { entries = {} }
	life.actionsLeft -= 1
	gd.applied[id] = life.year
	gd.app = { id = id, year = life.year }
	count(gd, "applied")
	local card = (if def.entry and def.entry.test == "interview" then "gd_interview_" else "gd_trial_") .. def.tier
	local tokens = guildTokens(life, def)
	tokens.gdRank = "Recruit"
	sim:push(life, report, { kind = "event", title = "You applied to " .. def.name, thread = "you" })
	if not queueGuildCard(sim, life, card, tokens) then
		gd.app = nil
		return nil, "The guild couldn't see you this year."
	end
	sim:advance(life, report)
	return report, nil
end

local function aOrAn(w: string): string
	return (if string.find("AEIOU", string.upper(string.sub(w, 1, 1)), 1, true) then "an " else "a ") .. w
end

-- meet one of a guild's people (once): a relation in your life
function G.meet(sim: any, life: any, def: any, who: any, extra: any, bond: number?): any
	local gd = G.state(life)
	if not who then
		return nil
	end
	local known = gd.met[who.name]
	if known then
		for _, rel in life.relations do
			if rel.id == known and rel.alive then
				return rel
			end
		end
	end
	local spec: any = { kind = "acquaintance", name = who.name, bond = bond or 30 }
	if who.roster then
		spec.roster = who.roster
	else
		spec.age = math.max(18, (life.year or 0) - (who.born or -30))
		spec.rank = who.rank
		spec.class = who.class
		spec.hunter = true
		spec.work = who.role
		spec.role = who.role
	end
	local rel = sim:addRelation(life, spec)
	if rel then
		rel.guild = def.id
		rel.work = rel.work or who.role
		if not who.roster then
			rel.rank = rel.rank or who.rank
			rel.class = rel.class or who.class
		end
		gd.met[who.name] = rel.id
		if who.roster then
			life.flags["met_" .. who.roster] = true
		end
		if extra then
			table.insert(extra, { kind = "system", text = string.format("You met %s, %s.", who.name, who.role) })
		end
	end
	return rel
end

function G.join(sim: any, life: any, id: string, extra: any, how: string?)
	local def = G.byId[id]
	if not def then
		return
	end
	local gd = G.state(life)
	local prank = prankOf(sim, life)
	local career = G.careerFor(def, prank)
	local was = gd.guild
	local keepRank = nil
	if life.career and life.career.id ~= career then
		sim:quitCareer(life, extra, if was and G.byId[was] then ("You left " .. G.byId[was].name .. ".") else nil)
	elseif life.career and life.career.id == career then
		-- (the same ladder, another guild: a poached Hunter keeps their rank, anyone else starts again)
		if how == "poached" then
			keepRank = life.career.rank
		end
		life.career = nil
	end
	gd.guild = id
	-- (its own line below says what you are; the career's would call you something else)
	local lines = {}
	sim:setCareer(life, career, lines)
	for _, e in lines do
		if not string.find(e.text or "", "^You joined ") then
			table.insert(extra, e)
		end
	end
	-- a Hunter well above a small guild's ranks starts on its strike team
	if life.career and career == "guild_hunter" and prank >= 4 then
		life.career.rank = math.max(life.career.rank, 3)
	end
	if life.career and keepRank then
		life.career.rank = math.max(life.career.rank, keepRank)
	end
	gd.joined = life.year
	gd.vice = nil
	gd.favour = if how == "poached" then 40 else 20
	gd.loyalty = if how == "poached" then 20 else 30
	gd.app = nil
	G.ensure(sim, life)
	count(gd, "joined")
	table.insert(extra, { kind = "system", tone = "good", text = string.format("You joined %s as %s. %s", def.name, aOrAn(G.rankName(G.rankOf(life))), def.motto) })
	table.insert(extra, { kind = "system", text = string.format("What you get: %s.%s", table.concat(G.GIVES[math.max(1, G.rankOf(life))], ". "), if G.people.turf(def) then " Talk to the people in its hall: one of them shows you the way to its Gates." else "") })
	sim:news(life, string.format("%s signed with %s.", life.first, def.name))
	G.meet(sim, life, def, def.officers[1] or def.master, extra, 32)
	G.refreshTokens(sim, life)
end

function G.leave(sim: any, life: any, extra: any, why: string?)
	local gd = G.state(life)
	local def = G.guildOf(life)
	if not def then
		return
	end
	if life.career and G.CAREER_RANKS[life.career.id] then
		sim:quitCareer(life, extra, why or ("You left " .. def.name .. "."))
	end
	gd.former = gd.former or {}
	gd.former[def.id] = life.year
	gd.guild = nil
	gd.vice, gd.heard = nil, nil
	gd.favour = 0
	gd.loyalty = 0
	G.ensure(sim, life)
	G.refreshTokens(sim, life)
	count(gd, "left")
end

-- the guild menu's own LEAVE
function G.quit(sim: any, life: any): (any?, string?)
	local def = G.guildOf(life)
	if not def then
		return nil, "You're not in a guild."
	end
	if life.pending or life.battle or life.battleWith or life.duel or life.run then
		return nil, "Finish what you're doing first."
	end
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local extra = {}
	G.leave(sim, life, extra, "You handed back your " .. def.short .. " badge. The master shook your hand and didn't say much.")
	for _, e in extra do
		sim:push(life, report, e)
	end
	return report, nil
end

-- ── RISING: what each rank gives, and asking for the next one ────────────────
-- (every line is a rule of this file or of GuildPeople: what a place opens, never a promise)
G.GIVES = {
	{ "One of its people comes with you when you ask", "Its Gates: no fee once the team takes you" },
	{ "Two of its people come when you ask", "With 40 favour, its Gates your rank can take" },
	{ "Every Gate it holds, and no fee", "Its strikers come when you ask" },
	{ "Its officers come when you ask", "Its vice master's chair is next" },
	{ "Its master comes into a Gate with you" },
}
-- the favour each place asks for, and what asking spends of it
G.RISE = { 0, 15, 35, 60, 80 }
G.RISE_COST = 15
G.CHAIR_LOYALTY, G.CHAIR_AGE = 60, 24

-- the next step up: { title, place, favour, need, ok, why } or nil at the top
function G.rise(sim: any, life: any): any?
	local gd = G.state(life)
	local def, c = G.guildOf(life), life.career
	local map = c and G.CAREER_RANKS[c.id]
	local at = G.rankOf(life)
	if not def or not map or at >= 5 then
		return nil
	end
	local cdef = sim.pack.careers[c.id]
	local chair = c.rank >= #map
	local place = if chair then 5 else map[c.rank + 1]
	local need = G.RISE[place] - (if place == at then 10 else 0)
	local out: any = { title = if chair then G.rankName(5) else cdef.ranks[c.rank + 1], place = place, favour = gd.favour or 0, need = need, ok = true }
	if gd.rose == life.year then
		out.ok, out.why = false, "You rose this year already. Ask again next year."
	elseif (gd.favour or 0) < need then
		out.ok, out.why = false, string.format("%d more favour. Clear Gates with the guild, and stay with it.", need - (gd.favour or 0))
	elseif chair and (gd.loyalty or 0) < G.CHAIR_LOYALTY then
		out.ok, out.why = false, string.format("%d more loyalty. Every year with the guild counts.", G.CHAIR_LOYALTY - (gd.loyalty or 0))
	elseif chair and life.age < G.CHAIR_AGE then
		out.ok, out.why = false, string.format("The chair waits until you are %d.", G.CHAIR_AGE)
	end
	return out
end

function G.askRise(sim: any, life: any): (any?, string?)
	local next_ = G.rise(sim, life)
	if not next_ then
		return nil, if G.guildOf(life) then "There is no higher place in the guild." else "You're not in a guild."
	elseif life.pending or life.battle or life.battleWith or life.duel or life.run then
		return nil, "Finish what you're doing first."
	elseif not next_.ok then
		return nil, next_.why
	end
	local gd = G.state(life)
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local extra = {}
	gd.favour = math.max(0, (gd.favour or 0) - G.RISE_COST)
	gd.rose = life.year
	if next_.place == 5 and life.career.rank >= #G.CAREER_RANKS[life.career.id] then
		gd.vice = true
		table.insert(extra, { kind = "system", tone = "good", text = string.format("You're %s's vice master now.", (G.guildOf(life) :: any).name) })
	else
		sim:promote(life, extra)
		for _, e in extra do
			if string.find(e.text or "", "^Promoted to ") then
				e.text = string.format("You're %s of %s now.", aOrAn(next_.title), (G.guildOf(life) :: any).short)
			end
		end
	end
	G.ensure(sim, life)
	G.refreshTokens(sim, life)
	for _, e in extra do
		sim:push(life, report, e)
	end
	count(gd, "rose")
	return report, nil
end

-- WHAT YOUR GUILD HEARD OF YOU, last: a Gate of theirs you went into, a war, a challenge nobody took up.
-- The next few of its people you talk to in the hall say something about it, then it's old news.
--   what = "cleared" | "tried" | "won" | "beaten" | "stayed"; o = { place?, rank?, vs? }
G.HEARD_BY = 3
function G.hear(life: any, what: string, o: any)
	local gd = G.state(life)
	if gd.guild then
		gd.heard = { what = what, place = o.place, rank = o.rank, vs = o.vs, n = 0, by = {} }
	end
end

-- favour in your guild, and what it's good for, in a line: "+6 favour with Skyforge. 9 more and you can be Member."
function G.favourLine(sim: any, life: any, n: number): string
	local def = G.guildOf(life)
	if not def then
		return ""
	end
	local up, line = G.rise(sim, life), string.format("%+d favour with %s.", n, def.short)
	if up and up.ok then
		line ..= string.format(" Ask its master: you can be %s.", up.title)
	elseif up and up.favour < up.need then
		line ..= string.format(" %d more and you can be %s.", up.need - up.favour, up.title)
	end
	return line
end

-- somebody of a guild, in their own hall, says something (GuildTalk); and in YOUR guild you come to know
-- one of them a year (a bond like any other: LifePeople, the Gate's BRING list). Its master takes you in
-- or moves you up: told what you'd need first, done when you talk to them again.
--   o = { n = how many times you've talked to them this visit, again = you were just told, gate = a Gate
--         they hold now { label, rank } and this is who shows you the way }
--   -> what they say, a report?, what it was: "ask" (say it again to do it) "done" "way"
local Talk = require(script.Parent:WaitForChild("GuildTalk")) :: any
local NOW = { nil, "Two of our people come when you ask.", "Every Gate we hold is yours to take.", "Our officers come when you ask.", "I'll walk into a Gate with you." } :: { any }
local function masterSays(sim: any, life: any, def: any, mine: boolean, again: boolean): (string, any?, string?)
	if mine then
		local up = G.rise(sim, life)
		if not up then
			return "There's nobody above you here but me. Look after them.", nil, nil
		elseif not up.ok then
			return string.format("Next for you: %s. %s", up.title, up.why), nil, nil
		elseif not again then
			return string.format("You've earned it: %s. Talk to me again and it's yours.", up.title), nil, "ask"
		end
		local at = G.rankOf(life)
		local report, err = G.askRise(sim, life)
		return if report then string.format("Then it's settled. %s.%s", up.title, if G.rankOf(life) > at then " " .. (NOW[G.rankOf(life)] or "") else "") else (err or "Not today."), report, if report then "done" else nil
	end
	local ok, why = G.canApply(sim, life, def.id)
	if not ok then
		return "Welcome. " .. (why or "Look around."), nil, nil
	elseif not again then
		return "Want to join us? Talk to me again and I'll see what you can do.", nil, "ask"
	end
	local report, err = G.apply(sim, life, def.id)
	return if report then "Good. Then show me." else (err or "Not today."), report, if report then "done" else nil
end

function G.greet(sim: any, life: any, def: any, m: any, o: any?): (string, any?, string?)
	local gd = G.state(life)
	local mine = gd.guild == def.id
	local n = o and o.n or 1
	if mine and not gd.met[m.name] and gd.hallYear ~= life.year then
		gd.hallYear = life.year
		local report = sim.newReport and sim.newReport() or { entries = {} }
		local extra = {}
		if G.meet(sim, life, def, { name = m.name, role = m.role or "of the guild", rank = m.rank, class = m.class, born = m.born, roster = m.roster }, extra, 34) then
			for _, e in extra do
				sim:push(life, report, e)
			end
			G.ensure(sim, life)
			return string.format("%s, right? I'm %s. Good to have you with us.", life.first or "Hunter", m.name), report, nil
		end
	end
	if m.part == "master" then
		return masterSays(sim, life, def, mine, o ~= nil and o.again == true)
	end
	-- (each of them once, and only the next few: then it's old news)
	local heard = mine and gd.heard
	if heard and not heard.by[m.name] then
		local line = Talk.heard(m, heard)
		heard.by[m.name] = true
		heard.n += 1
		if heard.n >= G.HEARD_BY then
			gd.heard = nil
		end
		if line then
			return line, nil, nil
		end
	end
	local gate = o and o.gate
	if gate and n % 2 == 1 then
		local which = string.format("We hold the %s-rank Gate at %s.", LETTERS[math.clamp(gate.rank or 1, 1, 6)], tostring(gate.label))
		if gate.shut then
			return which .. " Not for you yet.", nil, nil
		end
		return which .. " I've marked the way for you.", nil, "way"
	end
	local function defs(ids: any): { any }
		local out = {}
		for _, id in ids or {} do
			table.insert(out, G.byId[id])
		end
		return out
	end
	local lines = Talk.lines(def, m, { mine = mine, record = G.record.of(life, def), friends = defs(G.people.friends(def)), rivals = defs(def.rivals) })
	return lines[(n - 1) % #lines + 1], nil, nil
end

-- a guild's page: what its short entry leaves out (the server's part; who its people are and what
-- they wear is GuildPeople's, the same on both sides)
function G.page(sim: any, life: any, id: string): any?
	local def = G.byId[id]
	if not def then
		return nil
	end
	local rec = G.record.of(life, def)
	local mine = G.guildOf(life)
	return {
		id = def.id, cleared = rec.cleared, lost = rec.lost, helped = rec.helped, log = rec.log, standing = G.record.standing(life, def),
		friends = G.people.friends(def), rivals = def.rivals, tie = G.people.tie(mine, def),
		gives = G.GIVES, ranks = G.RANK_NAMES, hall = if G.people.turf(def) then def.short .. " hall" else nil,
	}
end

-- a year in a guild: favour, loyalty, being poached, the guild's cards
local function memberYear(sim: any, life: any, report: any)
	local gd = G.state(life)
	local def = G.guildOf(life)
	if not def then
		return
	end
	local cha = life.stats.charisma or 0
	gd.favour = math.clamp((gd.favour or 0) + 2 + math.floor(cha / 60), 0, 100)
	gd.loyalty = math.clamp((gd.loyalty or 0) + 4, 0, 100)
	-- a rival comes calling for a strong Hunter (now and then)
	local prank = prankOf(sim, life)
	if prank >= 3 and life.age >= 20 and not table.find(life.queue, "gd_poach") and Rng.chance(gd, 0.07 + math.max(0, prank - 3) * 0.04 - (gd.loyalty or 0) / 1000) then
		local options = {}
		for _, g in LIST do
			if g.id ~= def.id and g.open ~= false and (G.TIERS[g.tier].order >= G.TIERS[def.tier].order) and (table.find(g.districts, life.district) or (g.tier == "top" and g.country == def.country)) then
				table.insert(options, g)
			end
		end
		local other = Rng.pick(gd, options)
		if other then
			local t = guildTokens(life, def)
			t.gdOther = other.name
			t.gdOtherShort = other.short
			t.gdOtherMaster = other.master.name
			gd.offer = { id = other.id, year = life.year, kind = "poach" }
			if queueGuildCard(sim, life, "gd_poach", t) then
				count(gd, "poach_offer")
			end
		end
	end
	G.refreshTokens(sim, life)
end

-- a guild comes looking for a licensed Hunter who isn't in one (now and then): a scout's letter
-- with the offer in it (Events/Guild_Life gd_recruit; the client shows it as a letter, UI/
-- GuildInvite). Which guild: one that works where you live and takes your rank, the bigger the
-- stronger you are. A year or two between letters, fewer when you already have a job.
function G.scoutFor(sim: any, life: any): any?
	local prank = prankOf(sim, life)
	if prank <= 0 then
		return nil
	end
	local gd = G.state(life)
	local d = sim:districtDef(life)
	local options, ws = {}, {}
	for _, g in LIST do
		local tier = G.TIERS[g.tier]
		local need = g.entry and g.entry.rank or 1
		local fits = prank >= need and prank >= tier.minRank - 1 and prank <= tier.maxRank + 1
		local where = table.find(g.districts, life.district) ~= nil or (g.tier == "top" and g.country == d.country and prank >= 4)
		local declined = gd.declined and gd.declined[g.id] and gd.declined[g.id] >= life.year - 2
		local statsOk = true
		for stat, n in (g.entry and g.entry.stats) or {} do
			if (life.stats[stat] or 0) < n then
				statsOk = false
			end
		end
		if fits and where and statsOk and g.open ~= false and not declined and (gd.former == nil or gd.former[g.id] == nil) then
			-- a strong Hunter interests the big guilds; a new one the small and mid-size ones
			local w = (g.wealth + 10) / 10
			local order = tier.order
			if prank >= 4 then
				w *= order
			elseif prank <= 2 then
				w *= (5 - order)
			end
			if table.find(g.specialty, life.gw and life.gw.class or "") then
				w *= 1.2
			end
			table.insert(options, g)
			table.insert(ws, w)
		end
	end
	local i = Rng.weighted(gd, ws)
	return i and options[i] or nil
end

local function scoutYear(sim: any, life: any, report: any)
	local gd = G.state(life)
	if gd.guild or gd.app or not life.flags.licensed or life.flags.world_rewritten or (life.age or 0) < 18 then
		return
	end
	if life.pending or table.find(life.queue, "gd_recruit") or table.find(life.queue, "gd_poach") then
		return
	end
	if gd.scouted and life.year - gd.scouted < 2 then
		return
	end
	local prank = prankOf(sim, life)
	if prank <= 0 then
		return
	end
	local p = 0.1 + prank * 0.03
	if life.career then
		p *= 0.5
	end
	if not Rng.chance(gd, p) then
		return
	end
	local g = G.scoutFor(sim, life)
	if not g then
		return
	end
	local t = guildTokens(life, nil)
	t.gdOther = g.name
	t.gdOtherShort = g.short
	t.gdOtherMaster = g.master.name
	t.gdOtherTier = string.lower(G.TIERS[g.tier].name)
	gd.offer = { id = g.id, year = life.year, kind = "recruit" }
	gd.scouted = life.year
	if queueGuildCard(sim, life, "gd_recruit", t) then
		count(gd, "scout_offer")
	else
		gd.offer = nil
	end
end
G.scoutYear = scoutYear

-- the {tokens} an offer's card reads (gd_recruit, gd_poach): your guild's (a poach names it),
-- the guild that's asking, and whatever the card was queued with
function G.offerTokens(sim: any, life: any, def: any, kind: string?): { [string]: any }
	local t = guildTokens(life, G.guildOf(life))
	t.gdOther = def.name
	t.gdOtherShort = def.short
	t.gdOtherMaster = def.master.name
	t.gdOtherTier = string.lower(G.TIERS[def.tier].name)
	local slot = life.gw and life.gw.byEvent and life.gw.byEvent[if kind == "poach" then "gd_poach" else "gd_recruit"]
	if slot and slot.tokens then
		for k, v in slot.tokens do
			t[k] = v
		end
	end
	return t
end

-- what an offer on the table is, for the letter (G.view's `offer`): the guild, the role and
-- what it pays, the Gates you'd go into, and what comes with it
function G.offerView(sim: any, life: any): any?
	local gd = G.state(life)
	local offer = gd.offer
	local def = offer and G.byId[offer.id]
	if not def or (offer.year or 0) < life.year - 1 then
		return nil
	end
	local prank = prankOf(sim, life)
	local kind = offer.kind or (if gd.guild then "poach" else "recruit")
	local career = G.careerFor(def, prank)
	local cdef = sim.pack.careers and sim.pack.careers[career]
	local rank = 1
	if kind == "poach" and life.career and life.career.id == career then
		rank = life.career.rank
	elseif career == "guild_hunter" and prank >= 4 then
		rank = 3
	end
	local ladder = G.CAREER_RANKS[career]
	local gRank = ladder and ladder[math.clamp(rank, 1, #ladder)] or 1
	local salary = cdef and sim:salaryFor(life, career, rank) or 0
	local tier = G.TIERS[def.tier]
	local places = {}
	for _, id in def.districts do
		local dd = sim.pack.districts and sim.pack.districts[id]
		table.insert(places, (dd and dd.name) or id)
	end
	local lo, hi = tier.minRank, math.min(tier.maxRank, math.max(prank, 1) + 1)
	local gates = string.format("%s to %s-rank Gates in %s", LETTERS[lo], LETTERS[math.max(lo, hi)], table.concat(places, ", "))
	if def.tier == "top" then
		gates ..= string.format(", and the big ones anywhere in %s", def.country == "usa" and "the States" or cap(def.country))
	end
	local perks = {}
	local themes = G.THEMES[def.specialty[1]]
	if themes then
		table.insert(perks, "Known for " .. string.lower(themes.name))
	end
	if def.tier == "small" then
		table.insert(perks, "The master knows every name")
		table.insert(perks, "A Healer you'll know by name")
	elseif def.tier == "mid" then
		table.insert(perks, "A share of the bonus pool")
		table.insert(perks, "A training camp every year")
	elseif def.tier == "major" then
		table.insert(perks, "A-rank licences and the strike teams for them")
		table.insert(perks, "Sponsors, and the evening news")
	else
		table.insert(perks, "The biggest licences in the country")
		if (def.sRanks or 0) > 0 then
			table.insert(perks, if def.sRanks == 1 then "An S-rank Hunter on its books" else string.format("%d S-rank Hunters on its books", def.sRanks))
		end
	end
	if kind == "poach" then
		table.insert(perks, "You keep your rank")
	end
	local card = G.card(def)
	card.grade = G.gradeOf(def)
	card.trend = G.repTrend(def, life.year)
	-- the card's words with the offer's names in them, rendered the way the card is (Sim:render,
	-- with the tokens it was queued with), so the letter never shows a {token}, however the card
	-- came up
	local tokens = G.offerTokens(sim, life, def, kind)
	local words = nil
	local ev = sim.eventsById[if kind == "poach" then "gd_poach" else "gd_recruit"]
	if ev and sim.render then
		local labels, hints = {}, {}
		for i, c in ev.choices or {} do
			labels[i] = sim:render(life, c.label, tokens)
			hints[i] = if c.hint then sim:render(life, c.hint, tokens) else false
		end
		words = { title = sim:render(life, ev.title, tokens), text = sim:render(life, ev.text, tokens), labels = labels, hints = hints }
	end
	return {
		kind = kind,
		guild = card,
		tokens = tokens,
		words = words,
		role = G.rankName(gRank),
		title = cdef and cdef.ranks and cdef.ranks[math.clamp(rank, 1, #cdef.ranks)] or nil,
		career = cdef and cdef.name or nil,
		salary = salary,
		current = if life.career then sim:salaryOf(life) else nil,
		gates = gates,
		perks = perks,
		from = if kind == "poach" and G.guildOf(life) then G.guildOf(life).short else nil,
		year = offer.year,
	}
end

-- ── 5. THE AUCTION ─────────────────────────────────────────────────────────
G.AUCTION = {
	days = { 3, 5 }, -- a lot runs this many days of the life's auction clock
	reserve = 2, -- the opening bid: the Association's licence fee times this
	step = 0.06, -- a raise is at least this share of the bid (and at least 1 million won)
	value = { 0.34, 0.62 }, -- an NPC guild values a licence at this share of its likely yield
	specialty = 1.3,
	rival = 1.12,
	bidders = 4,
	perYear = 3,
	live = { seconds = 90, snipe = 15, every = { 5, 12 } },
}

function G.stepOf(price: number): number
	return math.max(1, math.ceil(price * G.AUCTION.step))
end
function G.minBid(lot: any): number
	if not lot.holder then
		return lot.reserve
	end
	return lot.price + G.stepOf(lot.price)
end

-- the NPC guilds that bid on a lot, and (hidden) what each would pay
local function biddersFor(st: any, inc: any, district: string?, country: string?, ids: { string }?): { any }
	local r = inc.readRank or 1
	local y = G.yieldOf(r, inc.odd)
	local mid = (y[1] + y[2]) / 2
	local theme = G.themeOf(inc)
	local pool, ws = {}, {}
	for _, g in LIST do
		local tier = G.TIERS[g.tier]
		local fits = if ids then table.find(ids, g.id) ~= nil else works(g, district, country, r)
		local can = r <= tier.maxRank and (r + (if inc.odd then 1 else 0)) >= tier.minRank
		if fits and can then
			table.insert(pool, g)
			table.insert(ws, g.wealth * (if table.find(g.specialty, theme) then 2 else 1))
		end
	end
	local out = {}
	while #out < G.AUCTION.bidders and #pool > 0 do
		local i = Rng.weighted(st, ws) or 1
		local g = table.remove(pool, i)
		table.remove(ws, i)
		local v = G.AUCTION.value
		local share = v[1] + Rng.next(st) * (v[2] - v[1])
		local cap = mid * share * (0.85 + g.wealth / 400)
		if table.find(g.specialty, theme) then
			cap *= G.AUCTION.specialty
		end
		cap = math.min(cap, G.TIERS[g.tier].purse * g.wealth / 100)
		table.insert(out, { id = g.id, name = g.name, short = g.short, tier = g.tier, cap = math.floor(cap), keen = table.find(g.specialty, theme) ~= nil })
	end
	-- rivals push each other: a guild bidding against its rival will go a little further
	for _, b in out do
		local def = G.byId[b.id]
		for _, o in out do
			if o ~= b and table.find(def.rivals, o.id) then
				b.cap = math.floor(b.cap * G.AUCTION.rival)
				b.rival = o.short
			end
		end
	end
	return out
end

function G.newLot(st: any, inc: any, ctx: any): any
	local r = inc.readRank or 1
	local fee = G.FEE[math.clamp(r, 1, 6)]
	local y = G.yieldOf(r, inc.odd)
	local lot = {
		id = ctx.id or ("L" .. tostring(inc.n)),
		key = keyOf(inc),
		n = inc.n,
		rank = r,
		kind = inc.kind,
		odd = inc.odd == true,
		theme = G.themeOf(inc),
		themeName = G.THEMES[G.themeOf(inc)].name,
		place = inc.placeName,
		city = inc.city,
		yield = y,
		risk = G.riskOf(inc),
		reserve = fee * G.AUCTION.reserve,
		price = 0,
		holder = nil,
		holderName = nil,
		bids = {},
		bidders = biddersFor(st, inc, ctx.district, ctx.country, ctx.ids),
		left = ctx.days,
		ends = ctx.ends,
		state = "open",
		inc = compact(inc),
	}
	return lot
end

local function record(lot: any, who: string, name: string, amount: number)
	table.insert(lot.bids, 1, { who = who, name = name, amount = amount })
	while #lot.bids > 8 do
		table.remove(lot.bids)
	end
end

-- a bid: who ("player" or a guild id or a userId string), their shown name, the amount
function G.place(lot: any, who: string, name: string, amount: number): (boolean, string?)
	if lot.state ~= "open" then
		return false, "That auction is closed."
	end
	if amount < G.minBid(lot) then
		return false, string.format("The bid has to be at least %s.", cash(G.minBid(lot)))
	end
	if lot.holder == who then
		return false, "You already hold the top bid."
	end
	lot.price = amount
	lot.holder = who
	lot.holderName = name
	record(lot, who, name, amount)
	return true, nil
end

-- the NPC guilds' turn: each that still wants it may raise (chance p each; `last`: the closing call)
function G.npcRound(st: any, lot: any, p: number?): number
	local raised = 0
	local order = table.clone(lot.bidders)
	-- (shuffled, so the same guild doesn't always answer first)
	for i = #order, 2, -1 do
		local j = Rng.int(st, 1, i)
		order[i], order[j] = order[j], order[i]
	end
	for _, b in order do
		local need = G.minBid(lot)
		if lot.holder ~= b.id and b.cap >= need and Rng.chance(st, p or 0.55) then
			-- a raise by the step, or a jump when it's keen and far under its limit
			local amount = need
			if b.keen and b.cap > need * 1.5 and Rng.chance(st, 0.35) then
				amount = math.min(b.cap, math.floor(need * 1.18))
			end
			G.place(lot, b.id, b.short, amount)
			raised += 1
		end
	end
	return raised
end

-- close: the last call (every guild that would still pay more may answer), then the winner
function G.closeLot(st: any, lot: any): any
	local guard = 0
	repeat
		guard += 1
	until G.npcRound(st, lot, 0.8) == 0 or guard > 40
	lot.state = "closed"
	lot.winner = lot.holder
	lot.winnerName = lot.holderName
	return lot
end

-- ── the life's own auction (the life sim: a lot runs a few days of its clock) ──
local function lifeCtx(sim: any, life: any): any
	local d = sim:districtDef(life)
	return { district = life.district, country = d.country }
end

local function refund(life: any, lot: any, report: any?, extra: any?)
	local held = lot.mine or 0
	if held > 0 then
		life.money += held
		lot.mine = 0
		local line = { kind = "system", text = string.format("Outbid on the %s-rank Gate at %s: your %s deposit came back.", LETTERS[lot.rank], tostring(lot.place), cash(held)) }
		if extra then
			table.insert(extra, line)
		end
	end
end

-- a lot ends: the licence is the winner's; an NPC winner raids it and the news says so
local function settle(sim: any, life: any, lot: any, extra: any)
	local gd = G.state(life)
	local hw = hwOf(sim)
	G.closeLot(gd, lot)
	local inc = lot.inc
	local rw = LETTERS[lot.rank] .. "-rank"
	if lot.winner == "player" then
		-- the deposit is the price: it's spent
		lot.paid = lot.mine or lot.price
		lot.mine = 0
		gd.licences[lot.key] = { key = lot.key, rank = lot.rank, place = lot.place, city = lot.city, year = life.year, from = "auction", paid = lot.paid }
		inc.owner = "player"
		inc.ownerName = "you"
		inc.holder = life.id
		count(gd, "won")
		local acc = G.access(sim, life, inc)
		G.addAlert(life, {
			kind = "licence", title = string.format("LICENCE WON · %s · %s", rw, tostring(lot.city)),
			text = string.format("You won the licence for the Gate at %s for %s. Lead the raid when you're ready.", tostring(lot.place), cash(lot.paid)),
			tone = "good", action = "raid", access = acc, inc = inc, rank = lot.rank, gateKind = inc.kind, owner = "you",
		})
		table.insert(extra, { kind = "system", tone = "good", text = string.format("AUCTION: you won the licence for the %s Gate at %s (%s).", rw, tostring(lot.place), cash(lot.paid)) })
		sim:news(life, string.format("%s won a Gate licence at auction.", life.first))
		if life.gw then
			table.insert(life.gw.news, { year = life.year, age = life.age, tag = "local", tone = "good", text = string.format("Auction: a %s Gate's licence at %s goes to %s %s for %s.", rw, tostring(lot.place), life.first, life.last, cash(lot.paid)) })
		end
	else
		refund(life, lot, nil, extra)
		local g = lot.winner and G.byId[lot.winner]
		if g then
			inc.owner = g.id
			inc.ownerName = g.name
			inc.ownerShort = g.short
			inc.guild = g.name
			count(gd, "npc_won")
			if (lot.mineEver or 0) > 0 then
				G.addAlert(life, { kind = "lost", title = "AUCTION LOST · " .. rw, text = string.format("%s won the licence for the Gate at %s, at %s.", g.name, tostring(lot.place), cash(lot.price)), tone = "plain", action = "none", rank = lot.rank, owner = g.name })
			end
		else
			inc.guild = "an Association roster party"
			count(gd, "unsold")
		end
		if life.gw and hw then
			local text = if g then string.format("Auction: %s won the licence for the %s Gate at %s, %s, for %s.", g.name, rw, tostring(lot.place), tostring(lot.city), cash(lot.price)) else string.format("Nobody met the reserve for the %s Gate at %s: it goes on the Association's roster.", rw, tostring(lot.place))
			table.insert(life.gw.news, { year = life.year, age = life.age, tag = "local", tone = "plain", text = text })
			-- how the raid went (the world already decided it: HW.lifecycle)
			local line, tone = HW.headline(inc, hw, nil, life)
			table.insert(life.gw.news, { year = life.year, age = life.age, tag = "local", tone = tone, text = line })
			while #life.gw.news > 48 do
				table.remove(life.gw.news, 1)
			end
		end
	end
end

-- the auction clock moves a day: each open lot's NPC round, and the lots whose time is up close
function G.auctionDay(sim: any, life: any, extra: any)
	local gd = G.state(life)
	gd.day = (gd.day or 0) + 1
	for _, lot in gd.lots do
		if lot.state == "open" then
			local wasMine = lot.holder == "player"
			G.npcRound(gd, lot, if (lot.left or 1) <= 1 then 0.8 else 0.5)
			if wasMine and lot.holder ~= "player" then
				refund(life, lot, nil, extra)
				count(gd, "outbid")
			end
			lot.left = (lot.left or 1) - 1
			if lot.left <= 0 then
				settle(sim, life, lot, extra)
			end
		end
	end
end

-- a player's bid (the auction board): held in full, refunded if outbid
function G.bid(sim: any, life: any, lotId: string, amount: number): (any?, string?)
	local gd = G.state(life)
	local lot = nil
	for _, l in gd.lots do
		if l.id == lotId then
			lot = l
		end
	end
	if not lot or lot.state ~= "open" then
		return nil, "That auction is closed."
	end
	amount = math.floor(tonumber(amount) or 0)
	if prankOf(sim, life) <= 0 or not life.flags.licensed then
		return nil, "Only licensed Hunters (or their guilds) can bid for a Gate's licence."
	end
	if life.age < 18 then
		return nil, "You have to be 18 to bid at the Association."
	end
	if life.pending or life.battle or life.battleWith or life.duel or life.run then
		return nil, "Finish what you're doing first."
	end
	if amount < G.minBid(lot) then
		return nil, string.format("The bid has to be at least %s.", cash(G.minBid(lot)))
	end
	local more = amount - (lot.mine or 0)
	if more > life.money then
		return nil, string.format("You'd need %s on hand: the whole bid is held as a deposit.", cash(amount))
	end
	local ok, why = G.place(lot, "player", life.first .. " " .. life.last, amount)
	if not ok then
		return nil, why
	end
	life.money -= more
	lot.mine = amount
	lot.mineEver = math.max(lot.mineEver or 0, amount)
	count(gd, "bids")
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local extra = {}
	table.insert(extra, { kind = "system", text = string.format("You bid %s for the %s-rank Gate at %s. The deposit is held.", cash(amount), LETTERS[lot.rank], tostring(lot.place)) })
	-- the guilds answer at once
	G.npcRound(gd, lot, 0.5)
	if lot.holder ~= "player" then
		refund(life, lot, nil, extra)
		count(gd, "outbid")
		table.insert(extra, { kind = "system", tone = "bad", text = string.format("%s raised to %s.", tostring(lot.holderName), cash(lot.price)) })
	end
	for _, e in extra do
		sim:push(life, report, e)
	end
	return report, nil
end

-- wait a day (the board's button): the clock moves
function G.wait(sim: any, life: any): (any?, string?)
	local gd = G.state(life)
	local open = false
	for _, l in gd.lots do
		if l.state == "open" then
			open = true
		end
	end
	if not open then
		return nil, "No auctions are open."
	end
	if life.pending or life.battle or life.battleWith or life.duel or life.run then
		return nil, "Finish what you're doing first."
	end
	local report = sim.newReport and sim.newReport() or { entries = {} }
	local extra = {}
	G.auctionDay(sim, life, extra)
	for _, e in extra do
		sim:push(life, report, e)
	end
	sim:advance(life, report)
	return report, nil
end

-- the year: last year's open lots close; this year's are listed
local function yearAuction(sim: any, life: any, report: any, incs: { any })
	local gd = G.state(life)
	local extra = {}
	for _, lot in gd.lots do
		if lot.state == "open" then
			settle(sim, life, lot, extra)
		end
	end
	-- (closed lots stay on the board a year, then go)
	local keep = {}
	for _, lot in gd.lots do
		if lot.state == "open" or (lot.closedYear or life.year) >= life.year - 1 then
			lot.closedYear = lot.closedYear or (if lot.state == "closed" then life.year else nil)
			table.insert(keep, lot)
		end
	end
	gd.lots = keep
	gd.day = 0
	local ctx = lifeCtx(sim, life)
	local made = 0
	for _, inc in incs do
		if inc.auction and made < G.AUCTION.perYear then
			made += 1
			local days = Rng.int(gd, G.AUCTION.days[1], G.AUCTION.days[2])
			local lot = G.newLot(gd, inc, { district = ctx.district, country = ctx.country, days = days })
			-- a first NPC bid or two before you hear of it
			G.npcRound(gd, lot, 0.6)
			table.insert(gd.lots, lot)
			count(gd, "lots")
		elseif inc.auction then
			-- (more than the board holds: the Association sells it privately)
			inc.auction = nil
			G.claim(sim, life, inc, sim:districtDef(life), true)
		end
	end
	for _, e in extra do
		sim:push(life, report, e)
	end
end

-- ── the year (HW.year calls it with every Gate near this life) ──
function G.year(sim: any, life: any, report: any, incs: { any })
	G.ensure(sim, life)
	local gd = G.state(life)
	-- last year's contracts, invites and unspent licences lapse (a licence lasts until the Gate's raid)
	for k, v in gd.contracts do
		if (v.year or 0) < life.year then
			gd.contracts[k] = nil
		end
	end
	for k, v in gd.invites do
		if (v.year or 0) < life.year then
			gd.invites[k] = nil
		end
	end
	for k, v in gd.licences do
		if (v.year or 0) < life.year - 1 then
			gd.licences[k] = nil
		end
	end
	-- an old alert can't be acted on (its Gate is long closed)
	for _, a in gd.alerts do
		if (a.year or 0) < life.year and a.action ~= "none" then
			a.action = "none"
			a.expired = true
		end
	end
	if gd.app and gd.app.year < life.year then
		gd.app = nil
	end
	yearAuction(sim, life, report, incs)
	-- (the Gates it held near you, and how they ended: its record, and its place in the world)
	for _, inc in incs or {} do
		local g = inc.owner and G.byId[inc.owner]
		local how = g and G.record.outcome(inc)
		if g and how then
			G.record.note(life, g, how, inc)
		end
	end
	yearAlerts(sim, life, incs)
	contractOffer(sim, life, incs)
	if #gd.lots > 0 then
		local open = 0
		for _, l in gd.lots do
			if l.state == "open" then
				open += 1
			end
		end
		if open > 0 and wants(gd, "auction") then
			local seen = false
			for _, a in gd.alerts do
				if a.kind == "auction" and a.year == life.year then
					seen = true
				end
			end
			if not seen then
				G.addAlert(life, { kind = "auction", title = "AUCTION BOARD", text = string.format("%d Gate licence%s under the hammer at the Association this week.", open, if open == 1 then " is" else "s are"), tone = "plain", action = "bid" })
			end
		end
	end
	memberYear(sim, life, report)
	scoutYear(sim, life, report)
	local n = G.unread(life)
	if n > 0 and report then
		sim:push(life, report, { kind = "system", text = string.format("HUNTER APP: %d new Gate alert%s.", n, if n == 1 then "" else "s") })
	end
end

-- ── acting on an alert ──────────────────────────────────────────────────────
function G.alertById(life: any, id: number): any
	local gd = G.state(life)
	for _, a in gd.alerts do
		if a.id == id then
			return a
		end
	end
	return nil
end

-- go in (an alert with access): the Gate's raid card comes up
function G.act(sim: any, life: any, id: number): (any?, string?)
	local a = G.alertById(life, id)
	if not a then
		return nil, "That alert is gone."
	end
	a.read = true
	if a.done then
		return nil, "You've already answered that one."
	end
	if a.action == "bid" then
		return nil, "Open the auction board to bid."
	end
	if a.action ~= "raid" or not a.inc then
		return nil, a.access and a.access.how or "There's nothing to do about it but keep clear."
	end
	if a.year ~= life.year then
		return nil, "That Gate closed long ago."
	end
	if life.battle or life.battleWith or life.duel or life.run then
		return nil, "Finish what you're doing first."
	end
	local acc = G.access(sim, life, a.inc)
	a.access = acc
	if not acc.ok then
		return nil, acc.how
	end
	-- (a card waiting in the life steps aside for the Gate, and comes back right after it)
	local aside = G.setAside(sim, life, nil)
	local id2, why = G.raidCard(sim, life, a.inc, acc)
	if not id2 then
		G.putBack(life, aside)
		return nil, why
	end
	-- (the raid first in line: the card set aside is next)
	local at = table.find(life.queue, id2)
	if aside and at and at > 1 then
		table.remove(life.queue, at)
		table.insert(life.queue, 1, id2)
	end
	local report = sim.newReport and sim.newReport() or { entries = {} }
	a.done = true
	sim:push(life, report, { kind = "event", title = a.title, text = acc.label .. ". " .. acc.how, thread = "you" })
	sim:advance(life, report)
	return report, nil
end

-- put a Gate's raid card up by a route (an alert acted on, a live Gate walked up to): its id
function G.raidCard(sim: any, life: any, gateInc: any, acc: any): (string?, string?)
	local id2 = G.cardFor(sim, gateInc, acc.route)
	if not id2 then
		return nil, "There's no raid for that Gate."
	end
	if table.find(life.queue, id2) or life.flags["hw_on_" .. id2] then
		return nil, "Another raid of that kind is already waiting for you."
	end
	local inc = table.clone(gateInc)
	inc.player = { role = "raider" }
	if acc.route == "guild" or inc.owner == "own" then
		inc.rival = inc.rival or G.rivalName(life)
	end
	HW.queueCard(sim, life, id2, inc, "raider")
	-- the card's opening says who you go in with
	local slot = life.gw and life.gw.byEvent[id2]
	if slot then
		slot.route = acc.route
		slot.key = keyOf(gateInc)
		local c = life.gd.contracts[keyOf(gateInc)]
		slot.tokens.gOwner = gateInc.ownerName or "the Association"
		slot.owner = gateInc.owner
		slot.fee = if acc.route == "paid" then acc.fee or G.feeFor(life, gateInc) else nil
		slot.tokens.gdFee = tostring(slot.fee or (c and c.fee) or 0)
		slot.tokens.gOwnerShort = gateInc.ownerShort or slot.tokens.gOwner
		local line = G.SCENES[acc.route]
		if line then
			slot.tokens.gScene = HW.capital((string.gsub(Rng.pick(G.state(life), line), "{(%w+)}", function(k)
				return slot.tokens[k] or ("{" .. k .. "}")
			end)))
		end
	end
	count(G.state(life), "route_" .. acc.route)
	return id2, nil
end

-- ── WALKING UP TO A GATE IN THE LIVE CITY (server/HunterLive/GateAccess: its banner's prompt) ──
-- Everything that can stop a Hunter going in, said plainly, and the raid card put first in the
-- queue so it's the one that opens (it went to the back: any card already waiting opened instead,
-- the walk-in did nothing, and the next try said a raid was already waiting).
-- A guild that holds a Gate lets any Hunter in the open roster would have taken, one rank above
-- yours at most: its name on a Gate is who gets a small share of a clear, never a locked door.
-- Returns (event id, access) or (nil, why, access).
function G.canPay(sim: any, life: any, inc: any): boolean
	local gd = G.state(life)
	local prank = prankOf(sim, life)
	local g = inc.owner and G.byId[inc.owner]
	return g ~= nil and prank > 0 and life.flags.licensed == true and inc.owner ~= gd.guild and not inc.auction
		and (inc.readRank or 1) <= prank + 1
end

-- The card a life has waiting (life.pending) steps aside: it goes back to the front of the
-- queue, as it was, and opens again after what comes first. `except`: the card about to be put
-- up anyway (the same raid card waiting is dropped, not doubled). Returns the card set aside.
function G.setAside(sim: any, life: any, except: string?): string?
	local id = life.pending
	if not id then
		return nil
	end
	life.pending = nil
	life.sceneRel, life.focusLink, life.actor = nil, nil, nil
	if id == except then
		return nil
	end
	table.insert(life.queue, 1, id)
	-- (it's shown again later: not counted as seen twice)
	if life.timesSeen and life.timesSeen[id] then
		life.timesSeen[id] = math.max(0, life.timesSeen[id] - 1)
	end
	local ev = sim.eventsById and sim.eventsById[id]
	if ev and ev.story and life.storyBeats then
		life.storyBeats = math.max(0, life.storyBeats - 1)
	end
	return id
end

-- (the Gate didn't open after all: the card set aside is the one waiting again)
function G.putBack(life: any, id: string?)
	if not id or life.pending then
		return
	end
	local at = table.find(life.queue, id)
	if at then
		table.remove(life.queue, at)
	end
	life.pending = id
end

function G.walkIn(sim: any, life: any, inc: any): (string?, string?, any)
	if not life.alive then
		return nil, "This life is over.", nil
	end
	if life.battle or life.battleWith or life.duel then
		return nil, "You're already in a fight. Finish it first.", nil
	end
	if life.run then
		return nil, "You're on a raid already. Finish it first.", nil
	end
	local acc = G.access(sim, life, inc)
	if not acc.ok then
		return nil, acc.label .. ": " .. acc.how, acc
	end
	local want = G.cardFor(sim, inc, acc.route)
	if not want then
		return nil, "There's no raid for that Gate.", acc
	end
	-- (a card waiting in the life never blocks the Gate: it steps aside, and is the next card
	-- after the raid. It used to refuse with "answer it first", and a Hunter in the city, whose
	-- life screen is hidden, couldn't go in at all)
	local aside = G.setAside(sim, life, want)
	-- (a try that never opened left its card in the queue, flagged: start it clean)
	for i = #life.queue, 1, -1 do
		if life.queue[i] == want then
			table.remove(life.queue, i)
		end
	end
	life.flags["hw_on_" .. want] = nil
	local id, why = G.raidCard(sim, life, inc, acc)
	if not id then
		G.putBack(life, aside)
		return nil, why, acc
	end
	local at = table.find(life.queue, id)
	if at and at > 1 then
		table.remove(life.queue, at)
		table.insert(life.queue, 1, id)
	end
	return id, nil, acc
end

-- the openings of the guild routes' raid cards ({gScene})
G.SCENES = {
	licence = {
		"the licence for {gARank} Gate at {gPlace} is in your name. The Association's clerk stamps the entry permit and slides it back to you.",
		"you won the licence for {gPlace}'s Gate ({gRank}). The cordon officers step aside when they see the permit.",
	},
	contract = {
		"{gOwner} holds the licence for {gARank} Gate at {gPlace}, and it's short a Hunter. The contract on the table pays {gdFee} million won to go in, and a share of the crystals.",
		"a recruiter from {gOwner} meets you at the tape: '{gRank}, {gPlace}. You go in on our licence, on our strike list, for {gdFee} million and a share.'",
	},
	paid = {
		"{gOwner} holds {gARank} Gate at {gPlace}. Its people have the door, and they'll let you by: {gdFee} million won if you clear it, nothing if you don't.",
		"two of {gOwner}'s Hunters are standing at {gPlace}'s Gate ({gRank}). 'You first, then. {gdFee} million won if you clear it. We'll wait out here.'",
	},
	crew = {
		"your teammate holds the licence for {gARank} Gate at {gPlace}, and the permit has room for your name on it.",
		"the team's chat lights up: a licence for {gPlace}, {gRank}, and a spot on the permit with your name.",
	},
}

function G.markRead(life: any)
	local gd = G.state(life)
	for _, a in gd.alerts do
		a.read = true
	end
end

function G.setAlert(life: any, key: string, on: boolean): boolean
	local gd = G.state(life)
	for _, s in G.SETTINGS do
		if s.id == key then
			gd.set[key] = on == true
			return true
		end
	end
	return false
end

-- ── what a guild card's choice does (result.raidCall = { guild = "<op>" }) ──
function G.op(sim: any, life: any, spec: any, extra: any): boolean
	local gd = G.state(life)
	local op = spec.guild
	if op == "accept" then
		local app = gd.app
		if app and G.byId[app.id] then
			G.join(sim, life, app.id, extra, "applied")
		end
		gd.app = nil
	elseif op == "refuse" then
		local app = gd.app
		if app then
			gd.refused[app.id] = life.year
			count(gd, "refused")
			local def = G.byId[app.id]
			if def then
				table.insert(extra, { kind = "system", text = string.format("%s turned you down this year. You can apply again next year.", def.name) })
			end
		end
		gd.app = nil
	elseif op == "withdraw" then
		gd.app = nil
	elseif op == "switch" then
		local offer = gd.offer
		if offer and G.byId[offer.id] then
			G.join(sim, life, offer.id, extra, "poached")
			count(gd, "poached")
		end
		gd.offer = nil
	elseif op == "recruit" then
		-- (a scout's letter, signed: you join with a little more goodwill than an applicant)
		local offer = gd.offer
		if offer and G.byId[offer.id] and gd.guild ~= offer.id then
			G.join(sim, life, offer.id, extra, "scouted")
			gd.favour = math.max(gd.favour or 0, 30)
			count(gd, "scouted")
		end
		gd.offer = nil
	elseif op == "decline" then
		local offer = gd.offer
		if offer then
			gd.declined = gd.declined or {}
			gd.declined[offer.id] = life.year
			count(gd, "declined")
		end
		gd.offer = nil
	elseif op == "stay" then
		gd.offer = nil
		gd.loyalty = math.clamp((gd.loyalty or 0) + 15, 0, 100)
		gd.favour = math.clamp((gd.favour or 0) + 8, 0, 100)
	elseif op == "leave" then
		G.leave(sim, life, extra)
	elseif op == "favour" then
		gd.favour = math.clamp((gd.favour or 0) + (tonumber(spec.n) or 5), 0, 100)
	elseif op == "loyalty" then
		gd.loyalty = math.clamp((gd.loyalty or 0) + (tonumber(spec.n) or 5), 0, 100)
	elseif op == "vice" then
		if G.guildOf(life) then
			gd.vice = true
			G.ensure(sim, life)
			table.insert(extra, { kind = "system", tone = "good", text = "You're the guild's vice master now." })
		end
	elseif op == "meet" then
		local def = G.guildOf(life)
		if def then
			local who = if spec.who == "master" then def.master else (def.officers[1] or def.master)
			G.meet(sim, life, def, who, extra, tonumber(spec.bond) or 34)
		end
	end
	G.ensure(sim, life)
	return true
end

-- ── after a raid card (HW.afterChoice): favour, loyalty, a licence used up ──
function G.after(sim: any, life: any, event: any, choice: any, slot: any, won: boolean?, report: any?)
	local gd = G.state(life)
	local id = event.id
	local role = choice and choice.hw
	-- (the Gate, by the name its card gave it)
	local at = slot and slot.inc and { rank = slot.inc.rank, readRank = slot.inc.readRank, placeName = slot.inc.placeName or slot.inc.label or (slot.tokens and slot.tokens.gPlace) }
	if string.match(id, "^hw_raid_%a_guild$") then
		local n = if role == "declined" then -6 elseif won then 6 else 2
		gd.favour = math.clamp((gd.favour or 0) + n, 0, 100)
		if gd.guild and life.alive ~= false then
			if role ~= "declined" and at then
				G.hear(life, if won then "cleared" else "tried", { place = at.placeName, rank = at.readRank })
			end
			if report and report.entries and sim.push then
				sim:push(life, report, { kind = "system", tone = if n > 0 then "good" else nil, text = G.favourLine(sim, life, n), thread = "you" })
			end
		end
	elseif string.match(id, "^hw_raid_%a_contract$") then
		-- (a contract with someone else's guild: your own notices)
		if gd.guild and role ~= "declined" then
			gd.loyalty = math.max(0, (gd.loyalty or 0) - 4)
		end
	end
	-- (a held Gate cleared: the guild's fee, out of the winnings; and its record, helped or its own)
	local inc = slot and slot.inc
	local holder = inc and slot.owner and G.byId[slot.owner]
	if won and role ~= "declined" and holder and life.alive ~= false then
		if slot.route == "paid" then
			local fee = math.min(math.max(0, math.floor(life.money or 0)), slot.fee or G.gateFee(inc.readRank))
			if fee > 0 then
				life.money -= fee
				count(gd, "fees", fee)
				if report and report.entries and sim.push then
					sim:push(life, report, { kind = "system", text = string.format("%s took its fee for the Gate: %s.", HW.capital(holder.name), cash(fee)), deltas = { money = -fee }, thread = "you" })
				end
			end
			G.record.note(life, holder, "helped", at)
			gd.helped = gd.helped or {}
			gd.helped[holder.id] = (gd.helped[holder.id] or 0) + 1
		elseif slot.route == "guild" then
			G.record.note(life, holder, "cleared", at)
		end
	end
	if slot and slot.key then
		if slot.route == "licence" then
			gd.licences[slot.key] = nil
		elseif slot.route == "contract" then
			gd.contracts[slot.key] = nil
		elseif slot.route == "crew" then
			gd.invites[slot.key] = nil
		end
	end
	if slot and slot.route then
		count(gd, "raided_" .. slot.route)
	end
end

-- ── what the menus show ─────────────────────────────────────────────────────
local function c3(t: { number }): { number }
	return { t[1], t[2], t[3] }
end

function G.card(def: any, life: any?, sim: any?): any
	local tier = G.TIERS[def.tier]
	local ok, why = true, nil
	if life and sim then
		ok, why = G.canApply(sim, life, def.id)
	end
	local need = {}
	if def.entry and def.entry.rank then
		table.insert(need, LETTERS[def.entry.rank] .. "-rank+")
	end
	for stat, n in (def.entry and def.entry.stats) or {} do
		table.insert(need, string.format("%d %s", n, if stat == "willpower" then "MP" else string.upper(string.sub(stat, 1, 3))))
	end
	local themes = {}
	for _, t in def.specialty do
		table.insert(themes, G.THEMES[t] and G.THEMES[t].name or t)
	end
	return {
		id = def.id, name = def.name, short = def.short, tier = def.tier, tierName = tier.name, country = def.country, home = def.home,
		members = def.members, rep = def.rep, wealth = def.wealth, color = c3(def.color), color2 = c3(def.color2), crest = def.crest,
		motto = def.motto, history = def.history, hq = def.hq, specialty = themes, founded = def.founded,
		master = { name = def.master.name, role = def.master.role, rank = def.master.rank, class = def.master.class },
		officers = (function()
			local o = {}
			for _, x in def.officers do
				table.insert(o, { name = x.name, role = x.role, rank = x.rank, class = x.class })
			end
			return o
		end)(),
		entry = table.concat(need, " · "), test = def.entry and def.entry.test or "test", open = def.open ~= false,
		canApply = ok, why = why,
	}
end

-- a guild's short entry (the directory's): who it is at a glance, without its long words
function G.brief(def: any): any
	local tier = G.TIERS[def.tier]
	local need = {}
	if def.entry and def.entry.rank then
		table.insert(need, LETTERS[def.entry.rank] .. "-rank+")
	end
	for stat, n in (def.entry and def.entry.stats) or {} do
		table.insert(need, string.format("%d %s", n, if stat == "willpower" then "MP" else string.upper(string.sub(stat, 1, 3))))
	end
	local themes = {}
	for _, t in def.specialty do
		table.insert(themes, G.THEMES[t] and G.THEMES[t].name or t)
	end
	return {
		id = def.id, name = def.name, short = def.short, tier = def.tier, tierName = tier.name, country = def.country, home = def.home,
		members = def.members, rep = def.rep, wealth = def.wealth, color = c3(def.color), color2 = c3(def.color2), crest = def.crest,
		specialty = themes, themes = def.specialty, founded = def.founded, grade = G.gradeOf(def), sRanks = def.sRanks,
		master = { name = def.master.name, rank = def.master.rank, class = def.master.class },
		rivals = def.rivals, entry = table.concat(need, " · "), test = def.entry and def.entry.test or "test", open = def.open ~= false,
	}
end

local function lotView(lot: any, mine: string?): any
	local bidders = {}
	for _, b in lot.bidders or {} do
		local mood = if b.cap <= lot.price then "out" elseif b.keen then "keen" else "steady"
		table.insert(bidders, { id = b.id, name = b.short or b.name, tier = b.tier, mood = mood, rival = b.rival, holds = lot.holder == b.id })
	end
	return {
		id = lot.id, rank = lot.rank, kind = if lot.odd then "double" else nil, odd = lot.odd, theme = lot.themeName, place = lot.place, city = lot.city,
		yield = lot.yield, risk = lot.risk, riskName = G.RISK_NAMES[lot.risk], reserve = lot.reserve, price = lot.price,
		holder = lot.holderName, mine = lot.holder == (mine or "player"), held = lot.mine or 0, minBid = G.minBid(lot),
		bids = lot.bids, bidders = bidders, left = lot.left, ends = lot.ends, state = lot.state, winner = lot.winnerName,
		won = lot.state == "closed" and lot.winner == (mine or "player"), paid = lot.paid,
	}
end
G.lotView = lotView

function G.view(sim: any, life: any): any
	G.ensure(sim, life)
	local gd = G.state(life)
	local def = G.guildOf(life)
	local prank = prankOf(sim, life)
	local d = sim:districtDef(life)
	local mine = nil
	if def then
		mine = G.card(def)
		mine.grade = G.gradeOf(def)
		mine.trend = G.repTrend(def, life.year)
		mine.rivals = def.rivals
		mine.rank = G.rankOf(life)
		mine.rankName = G.rankName(mine.rank)
		mine.ranks = G.RANK_NAMES
		mine.favour = gd.favour or 0
		mine.loyalty = gd.loyalty or 0
		mine.joined = gd.joined
		mine.salary = sim:salaryOf(life)
		mine.title = life.career and sim:rankName(life) or nil
		mine.page = G.page(sim, life, def.id)
		mine.next = G.rise(sim, life)
		mine.strike = G.rankOf(life) >= 3 or ((gd.favour or 0) >= 40 and G.rankOf(life) == 2)
		-- its Gates this year (from the incident board), and the people you've met
		local gates = {}
		for _, r in (life.gw and life.gw.recent) or {} do
			if r.owner == def.id and r.year == life.year then
				table.insert(gates, { rank = r.rank, kind = r.kind, place = r.place, city = r.city, outcome = r.outcome })
			end
		end
		mine.gates = gates
		local people = {}
		for _, rel in life.relations do
			if rel.alive and rel.userId == nil and (rel.guild == def.id) then
				table.insert(people, { id = rel.id, name = rel.first .. (if rel.last ~= "" then " " .. rel.last else ""), rank = rel.rank, class = rel.class, bond = rel.bond, work = rel.work })
			end
		end
		mine.people = people
	end
	-- the directory: every guild in the world (about 120), each as a short entry; its long words
	-- (history, motto, hall, officers) are GuildList's, which the client reads itself. With it:
	-- the people you know there, its Gates you've seen, and its name over the years.
	local known, seen = {}, {}
	for _, rel in life.relations do
		if rel.alive and rel.userId == nil and type(rel.guild) == "string" then
			known[rel.guild] = known[rel.guild] or {}
			if #known[rel.guild] < 6 then
				table.insert(known[rel.guild], { id = rel.id, name = rel.first .. (if rel.last ~= "" then " " .. rel.last else ""), rank = rel.rank, class = rel.class, bond = rel.bond, work = rel.work })
			end
		end
	end
	for _, r in (life.gw and life.gw.recent) or {} do
		if type(r.owner) == "string" and (r.year or 0) >= life.year - 1 then
			seen[r.owner] = seen[r.owner] or {}
			if #seen[r.owner] < 5 then
				table.insert(seen[r.owner], { rank = r.rank, kind = r.kind, place = r.place, city = r.city, outcome = r.outcome, year = r.year })
			end
		end
	end
	local dir = {}
	for _, g in LIST do
		local c = G.brief(g)
		c.canApply, c.why = G.canApply(sim, life, g.id)
		c.local_ = g.country == d.country
		c.here = table.find(g.districts, life.district) ~= nil
		c.mine = gd.guild == g.id
		c.known = known[g.id]
		c.gates = seen[g.id]
		c.trend = G.repTrend(g, life.year, 6)
		c.place = G.record.place(life, g)
		c.tie = G.people.tie(def, g)
		table.insert(dir, c)
	end
	table.sort(dir, function(a, b)
		if a.here ~= b.here then
			return a.here
		end
		if a.local_ ~= b.local_ then
			return a.local_
		end
		local ta, tb = G.TIERS[a.tier].order, G.TIERS[b.tier].order
		if ta ~= tb then
			return ta > tb
		end
		return a.name < b.name
	end)
	local alerts = {}
	for _, a in gd.alerts do
		table.insert(alerts, {
			id = a.id, kind = a.kind, title = a.title, text = a.text, tone = a.tone, action = a.action, done = a.done == true, read = a.read == true,
			year = a.year, rank = a.rank, gateKind = a.gateKind, owner = a.owner, odd = a.odd, expired = a.expired,
			access = a.access and { ok = a.access.ok, route = a.access.route, label = a.access.label, how = a.access.how } or nil,
			live = a.live, guild = a.guild,
		})
	end
	local lots = {}
	for _, lot in gd.lots do
		table.insert(lots, lotView(lot))
	end
	local settings = {}
	for _, s in G.SETTINGS do
		table.insert(settings, { id = s.id, name = s.name, on = gd.set[s.id] ~= false })
	end
	return {
		guild = mine,
		directory = dir,
		offer = G.offerView(sim, life),
		alerts = alerts,
		unread = G.unread(life),
		settings = settings,
		lots = lots,
		day = gd.day or 0,
		money = life.money,
		rank = if prank > 0 then LETTERS[prank] else nil,
		licensed = life.flags.licensed == true,
		former = gd.former,
		applying = gd.app and G.byId[gd.app.id] and G.byId[gd.app.id].short or nil,
		licences = (function()
			local n = 0
			for _ in gd.licences do
				n += 1
			end
			return n
		end)(),
	}
end

-- the tokens the guild cards use (pack.hunterWorld.tokens: Engine/Validate accepts them)
G.TOKENS = {
	gOwner = 1, gOwnerLine = 1, gdGuild = 1, gdShort = 1, gdMaster = 1, gdOfficer = 1, gdMotto = 1, gdTier = 1, gdRival = 1,
	gdRank = 1, gdNext = 1, gdTest = 1, gdOther = 1, gdOtherShort = 1, gdOtherMaster = 1, gdOtherTier = 1, gdFee = 1, gOwnerShort = 1,
}

return G
