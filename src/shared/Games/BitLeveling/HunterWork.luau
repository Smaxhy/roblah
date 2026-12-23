--[[
	HUNTER WORK (BitLeveling, ORIGINAL GAME CONTENT): the numbers and words for the Hunter
	systems of the walked city. Pure data and pure functions (no Instances), so the server
	modules, the client boards and the headless tests all read the same thing.

		W.RED       Red Gates: how often a Gate is one (and a bought one), the rules, the hoard
		W.RARE      Double Dungeons: how often one opens in the live city (with a pity count)
		W.HUNT      the Association's Big Hunt: sign-up, Gates, the Hunt boss, the top loot
		W.TRAVEL    travel between cities and countries: fares, the special places
		W.MISSIONS  the Association's missions board: kinds, pay, reputation
		W.EXAMS     work-licence exams (grades), W.REP (reputation tiers), W.SPONSORS
		W.CRYSTALS  what a mana crystal is, in plain words (the HUD chip's card)
		W.SALTWIND  the Saltwind Island raid: the swarm, the four stages
		W.INVASION  the Old Crowns' invasion of the city: districts, waves, generals
		W.WORLDBOSS what a world boss does to the city

	Everything here is this game's own. Canon's island raid and war are only ever on the news;
	Saltwind Island, the Glasswing swarm and the Old Crowns are original.
]]

local W = {}

W.LETTERS = { "E", "D", "C", "B", "A", "S" }

-- ── RED GATES ────────────────────────────────────────────────────────────────
W.RED = {
	chance = 1 / 50, -- the owner asked for 1 in 50: a live Gate is a Red Gate (it reads as a normal one from outside)
	pity = 150, -- ...and the 150th Gate since the last one always is
	bought = 0.05, -- a Gate whose licence a player bought turns out Red this often
	-- inside (server/HunterLive/Dungeon RED): tougher monsters, less rest, a better hoard
	hp = 1.25,
	dmg = 1.15,
	breath = 0.5,
	crystals = 2, -- x the boss room's crystals
	reward = { name = "The Red Hoard", pay = 3.5, minStars = 3, shinyBoost = 6, rankUp = 1 },
	rules = {
		"No way out until the boss falls.",
		"Less rest between rooms.",
		"Everything inside is stronger.",
		"The Red Hoard waits at the end: a rare weapon and more crystals.",
	},
}

-- ── DOUBLE DUNGEONS in the live city ─────────────────────────────────────────
W.RARE = {
	double = 1 / 150, -- the owner asked for about 1 live Gate in 150
	doublePity = 450,
	doubleRanks = { 1, 1, 2, 2, 3 }, -- what it reads as (three ranks worse inside)
}

-- which rare kind the next live Gate is: st = { sinceRed, sinceDouble }, roll() in [0, 1)
function W.rarePick(st: any, roll: () -> number): (string?, number?)
	st.sinceRed = (st.sinceRed or 0) + 1
	st.sinceDouble = (st.sinceDouble or 0) + 1
	if st.sinceDouble >= W.RARE.doublePity or roll() < W.RARE.double then
		st.sinceDouble = 0
		local ranks = W.RARE.doubleRanks
		return "double", ranks[math.clamp(math.floor(roll() * #ranks) + 1, 1, #ranks)]
	end
	if st.sinceRed >= W.RED.pity or roll() < W.RED.chance then
		st.sinceRed = 0
		return "red", nil
	end
	return nil, nil
end

-- ── THE BIG HUNT ─────────────────────────────────────────────────────────────
W.HUNT = {
	first = 600, -- seconds after the city wakes before the first is posted
	every = { 1500, 2400 },
	signup = 150, -- seconds the board stays open
	maxSeconds = 1200,
	gates = { 2, 4 }, -- hunt Gates: two, and one more for every three Hunters signed up
	squads = { 2, 4 }, -- NPC Hunter squads that sign up
	squadSize = 3,
	squadClear = { 210, 300 }, -- seconds an NPC squad takes to clear a hunt Gate alone
	gatePoints = 12, -- a hunt Gate cleared by a party: shared between its Hunters
	bossHp = 48, -- x its kind's Health, and more for every Hunter and squad
	bossPerHunter = 0.6,
	bossPart = 1, -- (its Health is a crowd's fight: Hunter/Scaling.OPEN)
	bossDmg = 1.5,
	bossScale = 2.2,
	take = { 0.35, 0.7, 1 }, -- a lone Hunter's blows on the Hunt boss bite this much (two, three or more)
	topLoot = {
		{ minStars = 3, shinyBoost = 8, rankUp = 1, money = 3 },
		{ minStars = 2, shinyBoost = 3, rankUp = 0, money = 2 },
		{ minStars = 2, shinyBoost = 0, rankUp = 0, money = 1.5 },
	},
	reward = { xp = { 500, 700, 1000, 1400, 2000, 2900 }, money = 4, shards = 14 },
	squadNames = { "Lantern Squad", "Harbor Watch", "North Line", "Iron Bell", "Kite Team", "Brass Nine" },
}

function W.huntGates(signed: number): number
	return math.clamp(W.HUNT.gates[1] + math.floor(math.max(0, signed) / 3), W.HUNT.gates[1], W.HUNT.gates[2])
end

-- how much of a blow lands on a boss that can't be fought alone
function W.raidTake(hunters: number): number
	local t = W.HUNT.take
	return t[math.clamp(math.floor(hunters), 1, #t)]
end

-- ── TRAVEL ───────────────────────────────────────────────────────────────────
W.TRAVEL = {
	cooldown = 20, -- seconds between trips
	rest = 8, -- seconds out of a fight first
	fareHome = 2, -- million won: a city in your own country
	fareAbroad = 12, -- another country
	fareIsland = 0, -- the relief boats are free
	presenceEvery = 45, -- seconds between "where I am" notes for friends on other servers
	presenceTtl = 150,
	friendsMax = 30,
	-- places that aren't cities: open only while their arc runs
	special = {
		saltwind = { name = "Saltwind Island", country = "sea", line = "The relief boats leave from the harbor. The swarm holds the island." },
	},
}

-- the cities a life can travel to, from the pack's districts: { { id, name, country, line } },
-- one for each city, sorted by country then name
function W.cities(districts: any, countries: any?): { any }
	local seen, out = {}, {}
	for id, d in districts or {} do
		local city = d.city or d.name
		local country = d.country or "korea"
		if type(city) == "string" and not seen[country .. "|" .. city] then
			seen[country .. "|" .. city] = true
			local c = countries and countries.byId and countries.byId[country]
			table.insert(out, { id = string.lower((string.gsub(city, "[^%w]", ""))), name = city, country = country, countryName = (c and (c.short or c.name)) or country, line = d.line or d.blurb or "" , district = id })
		end
	end
	table.sort(out, function(a, b)
		if a.country ~= b.country then
			return a.country < b.country
		end
		return a.name < b.name
	end)
	return out
end

function W.fare(fromCountry: string?, toCountry: string?): number
	if toCountry == "sea" then
		return W.TRAVEL.fareIsland
	end
	return if fromCountry == toCountry then W.TRAVEL.fareHome else W.TRAVEL.fareAbroad
end

-- ── REPUTATION ───────────────────────────────────────────────────────────────
W.REP = {
	{ at = 0, name = "Unknown", pay = 1 },
	{ at = 30, name = "Known", pay = 1.05 },
	{ at = 90, name = "Trusted", pay = 1.1 },
	{ at = 200, name = "Respected", pay = 1.18 },
	{ at = 400, name = "Renowned", pay = 1.26 },
	{ at = 800, name = "Legend", pay = 1.35 },
}
function W.repTier(rep: number): (number, any)
	local tier = 1
	for i, t in W.REP do
		if (rep or 0) >= t.at then
			tier = i
		end
	end
	return tier, W.REP[tier]
end

-- ── WORK-LICENCE EXAMS ───────────────────────────────────────────────────────
-- Three grades on top of the Hunter licence. Each is a short live trial at the Association's
-- yard: put down the exam monsters before the clock runs out.
W.EXAMS = {
	{ id = "field", name = "Field Licence", line = "Lets you take escort and mining jobs.", rep = 20, fee = 2, foes = 4, seconds = 90, unlocks = { "escort", "mining", "collection" } },
	{ id = "senior", name = "Senior Licence", line = "Lets you take contracts and lead a hired Hunter.", rep = 90, fee = 8, foes = 6, seconds = 100, unlocks = { "contract", "hire" } },
	{ id = "master", name = "Master Licence", line = "Top pay on every job, and first pick in a Big Hunt.", rep = 300, fee = 30, foes = 8, seconds = 110, unlocks = {} },
}
W.EXAM_BY_ID = {}
for i, e in W.EXAMS do
	e.grade = i
	W.EXAM_BY_ID[e.id] = e
end

-- ── SPONSORS ─────────────────────────────────────────────────────────────────
-- Original brands. One at a time. Each pays a little on every finished job and has one perk.
W.SPONSORS = {
	{ id = "brightcup", name = "Brightcup Tea", tier = 2, stipend = 0.1, perk = "fare", line = "Free travel inside your country." },
	{ id = "ironlace", name = "Ironlace Boots", tier = 3, stipend = 0.15, perk = "crystal", line = "One more Forge crystal from every crystal you pick up." },
	{ id = "skyline", name = "Skyline Rail", tier = 3, stipend = 0.12, perk = "abroad", line = "Half-price travel to other countries." },
	{ id = "beacon", name = "Beacon News", tier = 4, stipend = 0.2, perk = "rep", line = "A quarter more reputation from every job." },
	{ id = "auric", name = "Auric Tools", tier = 5, stipend = 0.3, perk = "mining", line = "Double crystals from mining runs." },
}
W.SPONSOR_BY_ID = {}
for _, s in W.SPONSORS do
	W.SPONSOR_BY_ID[s.id] = s
end

-- ── MISSIONS ─────────────────────────────────────────────────────────────────
-- kind: what you do. pay: million won by the mission's rank, x the kind's share.
W.MISSION_PAY = { 3, 6, 14, 32, 75, 190 }
W.MISSIONS = {
	bounty = { name = "Bounty", icon = "skull", grade = 0, pay = 1, rep = 6, line = "Put down {n} monsters of {rank} or stronger.", count = { 6, 8, 10, 12, 14, 16 } },
	inspection = { name = "Gate inspection", icon = "gate", grade = 0, pay = 0.7, rep = 5, line = "Go to an open Gate and read it for the Association.", hold = 3 },
	collection = { name = "Collection crew", icon = "crystal", grade = 1, pay = 0.8, rep = 5, line = "Pick up {n} mana crystals for the collection team.", count = { 6, 8, 10, 12, 14, 16 } },
	escort = { name = "Escort", icon = "shield", grade = 1, pay = 1.3, rep = 9, line = "Walk a collection crew to {place}. Stay close and keep them safe.", near = 45, speed = 9, ambush = 3 },
	mining = { name = "Mining run", icon = "pick", grade = 1, pay = 1.1, rep = 8, line = "Mine {n} crystal veins at {place}. Something guards them.", veins = 4, hold = 1.5, guards = 3, crystals = { 3, 4, 6, 8, 11, 15 } },
	contract = { name = "Guard contract", icon = "scroll", grade = 2, pay = 1.8, rep = 12, line = "A client hired you: hold {place} for {n} seconds.", seconds = 75, waves = 3, per = 3 },
}
W.MISSION_ORDER = { "bounty", "inspection", "collection", "escort", "mining", "contract" }
W.BOARD_SIZE = 5
W.BOARD_REFRESH = 600 -- seconds
-- hire a Hunter: an NPC Hunter fights at your side for a while (million won by their rank)
W.HIRE = { cost = { 2, 4, 9, 20, 48, 120 }, seconds = 480, grade = 2 }

-- a small deterministic roll (so a board is the same for everyone looking at it)
local function lcg(seed: number): () -> number
	local s = (math.floor(seed) % 2147483646) + 1
	return function(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
W.lcg = lcg

-- the board for a Hunter: BOARD_SIZE missions near their rank, from a seed (the server's board
-- number). Each: { id, kind, rank, n, pay, rep, grade, name, line }
function W.board(seed: number, prank: number): { any }
	local roll = lcg(seed * 7919 + prank * 131)
	local out = {}
	for i = 1, W.BOARD_SIZE do
		local kind = W.MISSION_ORDER[(i - 1) % #W.MISSION_ORDER + 1]
		if i > #W.MISSION_ORDER or roll() < 0.35 then
			kind = W.MISSION_ORDER[math.clamp(math.floor(roll() * #W.MISSION_ORDER) + 1, 1, #W.MISSION_ORDER)]
		end
		local def = W.MISSIONS[kind]
		local rank = math.clamp(prank + (if roll() < 0.3 then 1 elseif roll() < 0.3 then -1 else 0), 1, 6)
		local n = if def.count then def.count[rank] elseif kind == "mining" then def.veins elseif kind == "contract" then def.seconds else 1
		table.insert(out, {
			id = string.format("m%d_%d", seed, i), kind = kind, rank = rank, n = n, grade = def.grade, name = def.name, icon = def.icon,
			pay = math.max(1, math.floor(W.MISSION_PAY[rank] * def.pay + 0.5)), rep = def.rep + rank,
		})
	end
	return out
end

function W.missionLine(m: any, place: string?): string
	local def = W.MISSIONS[m.kind]
	local s = def.line
	s = string.gsub(s, "{n}", tostring(m.n))
	s = string.gsub(s, "{rank}", W.LETTERS[math.clamp(m.rank, 1, 6)] .. "-rank")
	s = string.gsub(s, "{place}", place or m.place or "the place marked")
	return s
end

-- what a finished mission pays: money (million won), reputation; by the Hunter's standing
function W.missionPay(m: any, work: any): (number, number)
	local _, tier = W.repTier(work and work.rep or 0)
	local sp = work and work.sponsor and W.SPONSOR_BY_ID[work.sponsor]
	local grade = (work and work.grade) or 0
	local money = m.pay * tier.pay * (1 + (if sp then sp.stipend else 0)) * (if grade >= 3 then 1.15 else 1)
	local rep = m.rep * (if sp and sp.perk == "rep" then 1.25 else 1)
	return math.max(1, math.floor(money + 0.5)), math.max(1, math.floor(rep + 0.5))
end

-- the work record kept on a life (small: it's saved with it)
function W.state(life: any): any
	local w = life.work
	if type(w) ~= "table" then
		w = { rep = 0, grade = 0, done = 0, kinds = {} }
		life.work = w
	end
	w.rep = tonumber(w.rep) or 0
	w.grade = tonumber(w.grade) or 0
	w.done = tonumber(w.done) or 0
	w.kinds = if type(w.kinds) == "table" then w.kinds else {}
	return w
end

function W.canTake(work: any, m: any): (boolean, string?)
	if (work.grade or 0) < (m.grade or 0) then
		local e = W.EXAMS[m.grade]
		return false, "Needs the " .. (e and e.name or "next licence") .. ". Take the exam at the board."
	end
	return true, nil
end

function W.canExam(work: any, exam: any, money: number): (boolean, string?)
	if (work.grade or 0) >= exam.grade then
		return false, "You already hold it."
	end
	if (work.grade or 0) < exam.grade - 1 then
		return false, "Pass the " .. W.EXAMS[exam.grade - 1].name .. " exam first."
	end
	if (work.rep or 0) < exam.rep then
		return false, string.format("Needs %d reputation (you have %d). Do missions first.", exam.rep, work.rep or 0)
	end
	if (money or 0) < exam.fee then
		return false, "The exam fee is " .. require(script.Parent.Parent.Parent:WaitForChild("Engine"):WaitForChild("Money")).say(exam.fee) .. "."
	end
	return true, nil
end

function W.canSponsor(work: any, sp: any): (boolean, string?)
	local tier = W.repTier(work.rep or 0)
	if tier < sp.tier then
		return false, "Needs the " .. W.REP[sp.tier].name .. " reputation."
	end
	return true, nil
end

-- ── MANA CRYSTALS, in plain words ────────────────────────────────────────────
W.CRYSTALS = {
	autoRadius = 7, -- walk this near one and it's picked up
	title = "MANA CRYSTALS",
	lines = {
		"Monsters drop them. Walk over one to pick it up.",
		"Each one is sold for you at once (won), and you keep a Forge crystal.",
		"Forge crystals make weapons stronger at any Forge (city or home).",
		"A dark box next to one is a weapon cache: hold to open it.",
	},
	first = "You picked up a mana crystal. It was sold for you, and you kept a Forge crystal. Use Forge crystals at the Forge.",
}

-- ── SALTWIND ISLAND ──────────────────────────────────────────────────────────
-- The Glasswing swarm: workers, soldiers, spitters, fliers, diggers, elite guards, a queen.
W.SALTWIND = {
	name = "Saltwind Island",
	first = 95,
    every = { 920, 1300 },
	call = 55, -- seconds the relief boats wait before the landing starts
	maxSeconds = 1500,
	rankFloor = 2,
	cap = 22, -- monsters alive at once on the island
	swarm = {
		worker = "wasp_drone", soldier = "wasp_lancer", spitter = "wasp_spitter", flier = "winged_ant",
		digger = "ant_worker", guard = "wasp_hornet_guard", queen = "wasp_matriarch",
	},
	stages = {
		{ id = "beach", name = "HOLD THE BEACH", objective = "Hold the landing. Break {n} waves.", waves = 3, mix = { "worker", "worker", "soldier", "flier" }, per = 6 },
		{ id = "eggs", name = "BURN THE EGG CHAMBERS", objective = "Burn the egg chambers ({done} of {n}). Guards wake when you light one.", chambers = 4, hold = 2, mix = { "soldier", "spitter", "worker" }, per = 3 },
		{ id = "tunnels", name = "CLEAR THE TUNNELS", objective = "Clear the tunnels: {left} of the swarm left.", total = 18, mix = { "digger", "digger", "soldier", "spitter", "guard" }, per = 6 },
		{ id = "queen", name = "THE GLASSWING QUEEN", objective = "Bring down the queen. She can't be fought alone.", guards = 4 },
	},
	queen = { name = "The Glasswing Queen", hp = 62, perHunter = 0.7, part = 1, dmg = 1.6, scale = 2.4, phases = 4, adds = 4 }, -- (part: of a whole crowd's fight, Hunter/Scaling.OPEN),
	points = { wave = 2, chamber = 3, stage = 4 },
	topLoot = {
		{ minStars = 3, shinyBoost = 10, rankUp = 1, money = 4, title = "Queensbane" },
		{ minStars = 3, shinyBoost = 4, rankUp = 0, money = 2.5 },
		{ minStars = 2, shinyBoost = 2, rankUp = 0, money = 2 },
	},
	reward = { xp = { 600, 850, 1200, 1700, 2400, 3400 }, money = 5, shards = 18 },
	news = {
		call = "A Gate broke open on Saltwind Island. The Glasswing swarm has cut it off. Relief boats leave from every travel desk.",
		beach = "The relief force holds the beach at Saltwind.",
		eggs = "The egg chambers at Saltwind are burning.",
		tunnels = "The tunnels under Saltwind are clear.",
		won = "The Glasswing Queen has fallen. Saltwind Island is free.",
		lost = "The relief force pulled back from Saltwind. The swarm still holds the island.",
	},
}

-- ── THE OLD CROWNS' INVASION ─────────────────────────────────────────────────
W.INVASION = {
	name = "The Old Crowns",
	first = 430,
    every = { 1100, 1450 },
	warn = 35, -- seconds between the herald's warning and the first wave
	maxSeconds = 1500,
	fronts = 3, -- districts hit at once
	waves = 3, -- at each front, then its general
	waveEvery = 23,
	per = { 4, 5, 6 }, -- monsters a wave, by wave
	cap = 26,
	pointHp = 100, -- a defend point's Health; monsters standing on it wear it down
	pointRadius = 22,
	pointLoss = 2.5, -- a second, for each monster on it
	squads = 2, -- NPC Hunters at each front
	guildSquad = 3,
	evacuate = 4, -- civilians to lead out at each front
	generals = {
		{ name = "Ismaer, the Drowned Queen", key="tide", kind="naga_tidecaller", family = "naga", line = "Run through the gaps between the waves." },
		{ name = "Dolgrim, the Stone King", key="stone", kind="dwarf_deepking", family = "golems", line = "Step sideways off the fault lines." },
		{ name = "Ysolde, the Thorn Mother", key="thorn", kind="elder_treant", family = "plants", line = "Spread apart before the roots erupt." },
	},
	general = { hp = 38, perHunter = 0.55, part = 0.8, floor = 2, dmg = 1.45, scale = 2.85 }, -- (a front is held by a few: its fight is set for two at least)
	points = { wave = 2, general = 6, evac = 1.5, held = 3 },
	topLoot = {
		{ minStars = 3, shinyBoost = 8, rankUp = 1, money = 4, title = "Crownbreaker" },
		{ minStars = 2, shinyBoost = 4, rankUp = 0, money = 2.5 },
		{ minStars = 2, shinyBoost = 0, rankUp = 0, money = 2 },
	},
	reward = { xp = { 550, 780, 1100, 1550, 2200, 3100 }, money = 4.5, shards = 16 },
	news = {
		warn = "Channel 30 has been hijacked. Open Defend City and choose a district. Save two to reach the plaza.",
		start = "The Old Crowns' army is in the streets. Hunters and guilds are holding three districts.",
		won = "The Borrowed Voice fell. Seoul held.",
		lost = "The Old Crowns' army pulled back by itself. Some districts were lost for now.",
	},
}

-- ── WORLD BOSSES AND THE CITY ────────────────────────────────────────────────
W.WORLDBOSS = {
	evacRadius = 260,
	damageEvery = 45, -- seconds it walks the city before another block is damaged
	maxDamage = 3,
	shopsRadius = 150,
	scarSeconds = 1800, -- how long a district stays marked "damaged" (the memorial stays)
	relief = { 1, 2, 4, 8, 16, 40 }, -- million won: the Association's relief pay if it falls
	lostTax = 0.5, -- of that, taken from everyone's reward if it isn't brought down
	scarsMax = 4,
}

return W
