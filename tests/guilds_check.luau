--[[
	GUILDS, GATE ALERTS, ACCESS AND THE GATE-RIGHTS AUCTION (BitLeveling: Games/BitLeveling/
	Guilds.luau, GuildList.luau, Events/Guild_*.luau, Engine/HunterWorld's guild hooks).
		lune run tests/guilds_check [lives, default 40]
	  1. the guilds load and are original: about 120 of them as a pyramid (a few top, more
	     major, more mid, most small), ids and names unique, every tier and the pack's countries,
	     the live city's six by their tower names, masters and officers, nobody named S-rank and
	     S-rank Hunters (sRanks) only on a few top guilds' books, no canon guild or person,
	     roster people who exist, the made ones' words clean; the pack validates
	  2. Gates get owners by the rules: about half from C-rank up, E and D never, a tier buys
	     only its ranks, a guild buys its own specialty more, unseen Gates are nobody's, the big
	     and odd ones go to auction, the news names original guilds that raided them
	  3. access by every route (emergency, licence, contract, crew, guild, paid, roster) and refusal
	     without it (civilian, unregistered, not on the strike list, another guild's, at auction,
	     too far above your rank), each saying how to get it
	  4. alerts: they come with the right access, a few a year (capped) and never more than the
	     app keeps; the settings turn kinds off; acting on one puts the right raid card up, and
	     one without access refuses
	  5. the auction start to finish: NPC bids, a player's bid held in full, outbid and
	     refunded, the clock, the close, the winner's licence and its raid card; an NPC winner's
	     raid in the news; an unsold lot goes to the roster
	  6. joining: apply, the test or interview card, accepted (the career and the guild) or
	     refused; ranks from the career ladder; poached; leaving; a guild career with no guild
	     (an old save) goes on freelance and the job list can't sign you; a life saved before guilds still loads
	  7. lives: headless lives through the menus and cards, and how often each route happens
	Exit code 1 on any failure.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Loader.require(root.Engine.HunterWorld)
local Rng = Loader.require(root.Engine.Rng)
local Validate = Loader.require(root.Engine.Validate)
local Guilds = Loader.require(root.Games.BitLeveling.Guilds)
local Roster = Loader.require(root.Games.BitLeveling.Roster)
local sim = Engine.new(pack)
local N = tonumber(process.args[1]) or 40

local failures = 0
local function check(ok: any, msg: string)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
	end
end

local RANKS = { "E", "D", "C", "B", "A", "S" }
local CORE = { "strength", "agility", "intelligence", "willpower", "charisma" }
local cfg = HW.config(pack)
local G = cfg.guilds -- (what the engine reads: the pack's copy, the same functions)

-- a licensed Hunter of a rank in a district, with stats at a share of the rank's caps
local function hunter(seed: number, rank: number, career: string?, district: string?, careerRank: number?): any
	local life = sim:newLife({ seed = seed, difficulty = "normal" })
	life.age = 26
	life.year = 8
	if district then
		life.district = district
	end
	life.form = if rank > 0 then "hunter_" .. string.lower(RANKS[rank]) else "human"
	life.flags.awakened = rank > 0 or nil
	life.flags.licensed = rank > 0 or nil
	life.pending = nil
	life.queue = {}
	life.scheduled = {}
	life.actionsLeft = 4
	life.career = if career then { id = career, rank = careerRank or 2, years = 2, rankYears = 0 } else nil
	for _, key in CORE do
		life.stats[key] = math.floor(sim:statCap(life, key) * 0.6)
	end
	life.money = 5000
	local gw = HW.state(life)
	gw.mode = "normal"
	gw.class = "fighter"
	return life
end

-- a Gate near a life, made by the world's own code
local function gate(life: any, rank: number, opts: any?): any
	local _, mode = HW.modeOf(sim, life)
	local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = life.year, district = sim:districtDef(life), districtId = life.district, rank = rank, kind = opts and opts.kind, place = "street" })
	HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = 1 })
	local gw = HW.state(life)
	gw.serial += 1
	inc.n = gw.serial
	inc.readRank = rank
	inc.unseen = nil
	inc.broke = nil
	inc.outcome = "cleared"
	for k, v in opts or {} do
		inc[k] = v
	end
	return inc
end

-- answer a card with a random choice the life can take (and fight out a raid in turns)
local function fightOut(life: any)
	local turns = 0
	while life.battle and turns < 80 do
		turns += 1
		local key = tostring(life.id)
		local _, err = Engine.Battle.act(sim, life, { [key] = life }, key, "strike", nil)
		if err then
			Engine.Battle.act(sim, life, { [key] = life }, key, "flee")
		end
	end
end
local function answer(life: any, pickFirst: boolean?)
	local g = 0
	while life.alive and life.pending and g < 30 do
		g += 1
		local ev = sim.eventsById[life.pending]
		local open = {}
		for i, c in (ev and ev.choices) or {} do
			if Engine.Conditions.check(c.requires, life, pack, { noChance = true }) then
				table.insert(open, i)
			end
		end
		if #open == 0 then
			life.pending = nil
			break
		end
		sim:choose(life, if pickFirst then open[1] else open[Rng.int(life, 1, #open)], nil)
		fightOut(life)
	end
end

-- ══ 1. the guilds ══════════════════════════════════════════════════════════
print("1. the guilds load and are original")
do
	local list = Guilds.list
	check(#list >= 100 and #list <= 180, string.format("about 160 guilds, in 40 cities of 11 countries (%d)", #list))
	local ids, names, tiers, countries = {}, {}, {}, {}
	local dupes = 0
	for _, g in list do
		if ids[g.id] or names[g.name] then
			dupes += 1
		end
		ids[g.id], names[g.name] = true, true
		tiers[g.tier] = (tiers[g.tier] or 0) + 1
		countries[g.country] = true
	end
	check(dupes == 0, "ids and names are unique")
	check(tiers.small and tiers.mid and tiers.major and tiers.top, string.format("every tier (small %d, mid %d, major %d, top %d)", tiers.small or 0, tiers.mid or 0, tiers.major or 0, tiers.top or 0))
	-- a pyramid: a handful at the top, then more at each tier down, and most of them small
	check((tiers.top or 0) <= 8 and (tiers.top or 0) < (tiers.major or 0) and (tiers.major or 0) < (tiers.mid or 0) and (tiers.mid or 0) < (tiers.small or 0) and (tiers.small or 0) * 2 >= #list,
		"a pyramid: a handful of top guilds, more major, more mid, and over half of them small")
	-- S-rank Hunters on the books: only a few top guilds, never Korea's (canon counts Korea's S-ranks)
	local withS, sOff = {}, {}
	for _, g in list do
		if g.sRanks and g.sRanks > 0 then
			table.insert(withS, g.id)
			if g.tier ~= "top" or g.country == "korea" then
				table.insert(sOff, g.id)
			end
		end
	end
	check(#withS >= 2 and #withS <= 6 and #sOff == 0, string.format("S-rank Hunters on only a few top guilds' books, none in Korea (%s%s)", table.concat(withS, ", "), if #sOff > 0 then "; wrong: " .. table.concat(sOff, ", ") else ""))
	-- every city has small guilds, and the big cities a few of each size
	local smallIn, made = {}, 0
	for _, g in list do
		if g.tier == "small" then
			smallIn[g.home] = (smallIn[g.home] or 0) + 1
		end
		if g.generated then
			made += 1
		end
	end
	local noSmall = {}
	for id in pack.districts do
		if smallIn[id] then
			continue
		end
		local any = false
		for _, g in list do
			any = any or g.home == id
		end
		if any then
			table.insert(noSmall, id)
		end
	end
	check(#noSmall == 0, "every guild city has small guilds" .. (if #noSmall > 0 then " (none in " .. table.concat(noSmall, ", ") .. ")" else ""))
	check(made >= 80, string.format("the rest are made from rows (%d made, %d by hand)", made, #list - made))
	local missing = {}
	for id, c in cfg.countries do
		if not countries[id] then
			table.insert(missing, id)
		end
	end
	check(#missing == 0, "every country of the pack has a guild" .. (if #missing > 0 then " (missing " .. table.concat(missing, ", ") .. ")" else ""))
	-- the live city's six towers (server/HunterLive/Map.GUILDS), by the same names
	local mapSrc = fs.readFile("src/server/HunterLive/Map.luau")
	local towers = 0
	local badTower = {}
	for id, name in string.gmatch(mapSrc, '{ id = "([%w_]+)", name = "([^"]+)", initial') do
		towers += 1
		local g = Guilds.byId[id]
		if not g or string.upper(g.short) ~= name then
			table.insert(badTower, id)
		end
	end
	check(towers == 6 and #badTower == 0, string.format("the live city's six towers are guilds here by the same names (%d towers%s)", towers, if #badTower > 0 then ", wrong: " .. table.concat(badTower, ", ") else ""))
	local bad = {}
	local rosterIds = {}
	for _, r in Roster do
		rosterIds[r.id] = true
	end
	local districts = pack.districts
	for _, g in list do
		local ok = type(g.master) == "table" and type(g.master.name) == "string" and type(g.officers) == "table"
			and type(g.motto) == "string" and type(g.history) == "string" and #g.history > 80 and type(g.hq) == "string"
			and type(g.color) == "table" and type(g.color2) == "table" and type(g.crest) == "table" and type(g.crest.mark) == "string"
			and Guilds.TIERS[g.tier] ~= nil and districts[g.home] ~= nil and type(g.members) == "number" and g.rep >= 0 and g.rep <= 100
			and g.wealth >= 0 and g.wealth <= 100 and type(g.entry) == "table" and #g.specialty >= 1
		for _, t in g.specialty do
			ok = ok and Guilds.THEMES[t] ~= nil
		end
		for _, d in g.districts do
			ok = ok and districts[d] ~= nil
		end
		for _, p in { g.master, table.unpack(g.officers) } do
			ok = ok and (p.rank or 0) >= 1 and (p.rank or 0) <= 5 and type(p.role) == "string"
			if p.roster then
				ok = ok and rosterIds[p.roster] == true
			end
		end
		if not ok then
			table.insert(bad, g.id)
		end
	end
	check(#bad == 0, "every guild has a master, officers (nobody S-rank), colours, a crest, a home, a specialty, a history and its words" .. (if #bad > 0 then " (" .. table.concat(bad, ", ") .. ")" else ""))
	-- no canon guild, no canon person (the manhwa's names, from docs/BITLEVELING_CANON.md)
	local CANON = {
		"Hunters Guild", "White Tiger", "Fiend", "Reaper Guild", "Ahjin", "Yujin", "Fame Guild", "Knights Guild", "Scavenger", "Draw Sword",
		"Jinwoo", "Sung ", "Hae-In", "Haein", "Choi Jong", "Baek Yoonho", "Yoonho Baek", "Go Gunhee", "Woo Jinchul", "Thomas Andre", "Christopher Reed",
		"Liu Zhigang", "Siddharth", "Goto Ryuji", "Ma Dongwook", "Lim Tae", "Park Jongsoo", "Yoo Jinho", "Hwang Dongsoo", "Min Byung",
		"Kim Chul", "Han Song", "Adam White", "Sugimoto", "Kamish", "Ashborn",
	}
	local hits = {}
	local function scan(where: string, text: any)
		if type(text) ~= "string" then
			return
		end
		for _, w in CANON do
			if string.find(text, w, 1, true) then
				table.insert(hits, where .. ": " .. w)
			end
		end
	end
	for _, g in list do
		for _, k in { "name", "short", "motto", "history", "hq" } do
			scan(g.id .. "." .. k, g[k])
		end
		scan(g.id .. ".master", g.master.name)
		scan(g.id .. ".master", g.master.role)
		for _, o in g.officers do
			scan(g.id .. ".officer", o.name)
			scan(g.id .. ".officer", o.role)
		end
		for _, m in Guilds.people.members(g) do
			scan(g.id .. ".people", m.name)
			scan(g.id .. ".people", m.role)
			scan(g.id .. ".people", m.line)
		end
	end
	for _, e in pack.events do
		if type(e.id) == "string" and (string.sub(e.id, 1, 3) == "gd_" or string.match(e.id, "^hw_raid_%a_lic$") or string.match(e.id, "^hw_raid_%a_contract$") or string.match(e.id, "^hw_raid_%a_paid$") or string.match(e.id, "^hw_raid_%a_crew$")) then
			scan(e.id, e.title)
			scan(e.id, e.text)
			for _, c in e.choices or {} do
				scan(e.id, c.label)
				scan(e.id, c.hint)
			end
		end
	end
	check(#hits == 0, "no canon guild or person in the guilds or their cards" .. (if #hits > 0 then " (" .. table.concat(hits, "; ") .. ")" else ""))
	-- the made guilds' words are put together from pieces (tests/safety_scan.py reads the pieces);
	-- the whole sentences are checked here, word by word, for the scan's plainest banned words
	local BANNED = {}
	for _, w in {
		"alcohol", "beer", "wine", "whisky", "whiskey", "vodka", "booze", "liquor", "drunk", "bartender", "cocktail", "soju", "rum", "gin",
		"tavern", "pub", "cigar", "cigarette", "tobacco", "vape", "nicotine", "drug", "drugs", "cocaine", "heroin", "meth", "opium", "gamble",
		"gambling", "casino", "bet", "bets", "betting", "wager", "poker", "roulette", "lottery", "sex", "nude", "naked", "kiss", "dating",
		"girlfriend", "boyfriend", "romance", "romantic", "lover", "lovers", "flirt", "husband", "wife", "bride", "suicide", "gore", "gory",
		"entrails", "cannibal", "damn", "crap", "bastard", "hell",
	} do
		BANNED[w] = true
	end
	local badWords = {}
	for _, g in list do
		if g.generated then
			local all = { g.name, g.motto, g.history, g.hq, g.master.name, g.master.role }
			for _, o in g.officers do
				table.insert(all, o.name)
				table.insert(all, o.role)
			end
			for _, text in all do
				for word in string.gmatch(string.lower(text), "%a+") do
					if BANNED[word] then
						table.insert(badWords, g.id .. ": " .. word)
					end
				end
			end
		end
	end
	check(#badWords == 0, "the made guilds' words are clean" .. (if #badWords > 0 then " (" .. table.concat(badWords, "; ") .. ")" else ""))
	local v = Validate.run(pack)
	check(#v.errors == 0, string.format("the pack validates (%d errors%s)", #v.errors, if #v.errors > 0 then ": " .. v.errors[1] else ""))
	local cards = 0
	for _, e in pack.events do
		if type(e.id) == "string" and (string.sub(e.id, 1, 3) == "gd_" or string.match(e.id, "^hw_raid_%a_lic$") or string.match(e.id, "^hw_raid_%a_contract$") or string.match(e.id, "^hw_raid_%a_paid$") or string.match(e.id, "^hw_raid_%a_crew$")) then
			cards += 1
		end
	end
	check(cards >= 30, string.format("the guild cards are in the pack (%d: tests, interviews, poaching, member years, the route raids)", cards))
end

-- ══ 2. owners ══════════════════════════════════════════════════════════════
print("2. Gates get owners by the rules")
do
	local life = hunter(2001, 3, nil, "seoul_gangnam")
	local _, mode = HW.modeOf(sim, life)
	local d = sim:districtDef(life)
	local byRank = {}
	for r = 1, 6 do
		byRank[r] = { n = 0, owned = 0, auction = 0 }
	end
	local outOfTier, unseenOwned, unseenN, auctionLow = 0, 0, 0, 0
	local skyMines, mines, skyOther, other = 0, 0, 0, 0
	for i = 1, 6000 do
		local inc = HW.spawn(life, { cfg = cfg, mode = mode, year = 9, district = d, districtId = "seoul_gangnam" })
		HW.lifecycle(life, inc, { mode = mode, breakDays = cfg.breakDays, capacity = 1 })
		inc.n = i
		G.claim(sim, life, inc, d)
		local b = byRank[inc.readRank]
		b.n += 1
		if inc.unseen then
			unseenN += 1
			if inc.owner then
				unseenOwned += 1
			end
		end
		if inc.auction then
			b.auction += 1
			if inc.readRank <= 2 and not inc.odd then
				auctionLow += 1
			end
		end
		if inc.owner then
			b.owned += 1
			local g = Guilds.byId[inc.owner]
			local t = Guilds.TIERS[g.tier]
			if inc.readRank > t.maxRank or inc.readRank < t.minRank then
				outOfTier += 1
			end
			if inc.theme == "mines" then
				mines += 1
				if inc.owner == "skyforge" then
					skyMines += 1
				end
			else
				other += 1
				if inc.owner == "skyforge" then
					skyOther += 1
				end
			end
		end
	end
	local seen = 0
	local owned = 0
	local line = {}
	for r = 1, 6 do
		local b = byRank[r]
		seen += b.n
		owned += b.owned + b.auction
		table.insert(line, string.format("%s %d%% (+%d%% auction)", RANKS[r], math.floor(100 * b.owned / math.max(1, b.n)), math.floor(100 * b.auction / math.max(1, b.n))))
	end
	print("    owned by a guild, by rank: " .. table.concat(line, ", "))
	local far = {}
	for r = 3, 6 do
		local b = byRank[r]
		local share = (b.owned + b.auction) / math.max(1, b.n)
		if b.n >= 40 and (share < 0.38 or share > 0.68) then
			table.insert(far, string.format("%s %d%%", RANKS[r], math.floor(share * 100)))
		end
	end
	check(#far == 0, "about half of the Gates from C-rank up are a guild's, held or at auction" .. (if #far > 0 then ": " .. table.concat(far, ", ") else ""))
	check(byRank[1].owned == 0 and byRank[2].owned == 0, "every E and D stays open to everyone")
	check(outOfTier == 0, "a guild only buys the ranks its tier buys")
	-- (Gangnam's Gates are all in its streets: the mountains of Daegu hide some)
	local dl = hunter(2002, 3, nil, "daegu")
	local dd = sim:districtDef(dl)
	for i = 1, 3000 do
		local inc = HW.spawn(dl, { cfg = cfg, mode = mode, year = 9, district = dd, districtId = "daegu" })
		HW.lifecycle(dl, inc, { mode = mode, breakDays = cfg.breakDays, capacity = 1 })
		inc.n = i
		G.claim(sim, dl, inc, dd)
		if inc.unseen then
			unseenN += 1
			if inc.owner or inc.auction then
				unseenOwned += 1
			end
		end
	end
	check(unseenN > 0 and unseenOwned == 0, string.format("a Gate nobody saw is nobody's (%d unseen)", unseenN))
	check(auctionLow == 0 and byRank[5].auction > 0 and byRank[6].auction > 0, "the auction is for the big and the odd ones (none at E or D unless odd)")
	check(mines > 0 and skyMines / mines > skyOther / math.max(1, other), string.format("a guild buys its specialty more (Skyforge: %d%% of mine Gates, %d%% of the rest)", math.floor(100 * skyMines / math.max(1, mines)), math.floor(100 * skyOther / math.max(1, other))))
	-- the news names original guilds, never the canon's big guilds
	local named, canonNamed = 0, 0
	for i = 1, 12 do
		local l = hunter(2100 + i, 3, nil, if i % 2 == 0 then "seoul_mapo" else "busan")
		for _ = 1, 4 do
			l.pending = nil
			l.queue = {}
			HW.year(sim, l, sim.newReport())
			l.year += 1
		end
		for _, nw in l.gw.news do
			if nw.tag ~= "canon" then
				for _, g in Guilds.list do
					if string.find(nw.text, g.name, 1, true) then
						named += 1
						break
					end
				end
				for _, w in { "Hunters Guild", "White Tiger", "Fame Guild", "Draw Sword", "Scavenger" } do
					if string.find(nw.text, w, 1, true) then
						canonNamed += 1
					end
				end
			end
		end
	end
	check(named > 0 and canonNamed == 0, string.format("the news names the original guilds that raided (%d headlines) and never a canon guild (%d)", named, canonNamed))
end

-- ══ 3. access ══════════════════════════════════════════════════════════════
print("3. access by every route, and refusal without it")
do
	-- a Strike Team Hunter of Skyforge (B-rank, elite ladder rank 1 = Strike Team)
	local life = hunter(3001, 4, nil, "seoul_gangnam")
	G.join(sim, life, "skyforge", {})
	local gd = G.state(life)
	local function acc(inc: any): any
		return G.access(sim, life, inc)
	end
	local mine = gate(life, 4)
	G.setOwner(mine, Guilds.byId.skyforge)
	local a = acc(mine)
	check(a.ok and a.route == "guild", "your guild's Gate, on the strike list: in (guild)")
	local broke = gate(life, 5, { broke = true })
	G.setOwner(broke, Guilds.byId.ironvale)
	a = acc(broke)
	check(a.ok and a.route == "emergency", "a break, whoever held it: in (emergency)")
	local lic = gate(life, 5)
	gd.licences[G.keyOf(lic)] = { year = life.year }
	a = acc(lic)
	check(a.ok and a.route == "licence", "your licence: in (licence)")
	local con = gate(life, 4)
	G.setOwner(con, Guilds.byId.azure_tide)
	gd.contracts[G.keyOf(con)] = { guild = "azure_tide", guildName = "the Azure Tide Guild", short = "Azure Tide", fee = 20, year = life.year }
	a = acc(con)
	check(a.ok and a.route == "contract", "a guild's contract: in (contract)")
	local crew = gate(life, 4)
	G.setOwner(crew, Guilds.byId.ironvale)
	gd.invites[G.keyOf(crew)] = { from = "A crewmate", year = life.year }
	a = acc(crew)
	check(a.ok and a.route == "crew", "a crewmate's invite: in (crew)")
	local roster = gate(life, 5)
	a = acc(roster)
	check(a.ok and a.route == "roster", "an unclaimed Gate a rank above yours: in (roster)")
	-- refusals, each with how
	local function refused(x: any, route: string, word: string, what: string)
		check(not x.ok and x.route == route and type(x.how) == "string" and string.find(string.lower(x.how), word, 1, true) ~= nil, what .. " (" .. tostring(x.route) .. ": " .. tostring(x.how) .. ")")
	end
	local far = gate(life, 6)
	refused(acc(far), "roster", "roster", "two ranks above: the roster refuses, and says a guild or the auction could")
	-- (the owner opened every Gate to every Hunter in Studio, Dec 14: a guild's Gate takes on
	-- whoever the open roster would have, and refuses only what the roster refuses)
	local shut = {}
	for me = 1, 5 do
		local h = hunter(3050 + me, me, nil, "seoul_gangnam")
		for r = 1, 6 do
			local open, held = gate(h, r), gate(h, r)
			G.setOwner(held, Guilds.byId.ironvale)
			if G.access(sim, h, open).ok ~= G.access(sim, h, held).ok then
				table.insert(shut, me .. ">" .. r)
			end
		end
	end
	check(#shut == 0, "a guild's name on a Gate never locks out anybody the open roster would take" .. (if #shut > 0 then " (" .. table.concat(shut, " ") .. ")" else ""))
	local theirs = gate(life, 4)
	G.setOwner(theirs, Guilds.byId.ironvale)
	a = acc(theirs)
	check(a.ok and a.route == "paid" and string.find(a.how, "only if you clear it", 1, true) ~= nil, "another guild's Gate: in, for its fee (" .. tostring(a.how) .. ")")
	local offs = {}
	for r = 1, 6 do
		local usual = (Guilds.PAY[r][1] + Guilds.PAY[r][2]) / 2 * 1.1
		local share = Guilds.gateFee(r) / usual
		if r >= 3 and (share < 0.05 or share > 0.1) then
			table.insert(offs, string.format("%s %.0f%%", RANKS[r], share * 100))
		end
	end
	check(#offs == 0, "the fee is 5 to 10 of every 100 a Gate usually pays" .. (if #offs > 0 then ": " .. table.concat(offs, ", ") else ""))
	local above = gate(life, 6)
	G.setOwner(above, Guilds.byId.ironvale)
	refused(acc(above), "owned", "join", "another guild's Gate two ranks above: no, and how (join it, the auction)")
	local auc = gate(life, 5, { auction = true })
	refused(acc(auc), "auction", "bid", "a Gate at auction: no, and how (bid)")
	local recruit = hunter(3002, 2, nil, "seoul_mapo")
	G.join(sim, recruit, "lantern_row", {})
	recruit.career.rank = 1
	local low = gate(recruit, 2)
	G.setOwner(low, Guilds.byId.lantern_row)
	check(G.access(sim, recruit, low).ok, "a Recruit goes along with the reserves to their guild's Gates at their own rank")
	local lr = gate(recruit, 3)
	G.setOwner(lr, Guilds.byId.lantern_row)
	local r1 = G.access(sim, recruit, lr)
	check(not r1.ok and r1.route == "guild" and string.find(r1.how, "strike list", 1, true) ~= nil, "a Recruit isn't on the strike list yet, and is told how to get on it")
	recruit.career.rank = 2
	G.state(recruit).favour = 45
	check(G.access(sim, recruit, low).ok, "a Member the guild trusts (favour) is on it for a Gate their rank fits")
	local civ = hunter(3003, 0, nil, "seoul_gangnam")
	refused(G.access(sim, civ, roster), "none", "licensed", "a civilian: never (only licensed Hunters)")
	local unreg = hunter(3004, 3, nil, "seoul_gangnam")
	unreg.flags.licensed = nil
	refused(G.access(sim, unreg, roster), "none", "get my licence", "an unregistered Hunter: no, and how (one press)")
	-- the card each route goes in by
	local cards = {
		{ mine, "guild", "^hw_raid_B_guild$" }, { roster, "roster", "^hw_raid_A$" }, { lic, "licence", "^hw_raid_A_lic$" },
		{ con, "contract", "^hw_raid_B_contract$" }, { theirs, "paid", "^hw_raid_B_paid$" }, { crew, "crew", "^hw_raid_B_crew$" }, { broke, "emergency", "^hw_break_%a_h$" },
	}
	local wrong = {}
	for _, c in cards do
		local id = G.cardFor(sim, c[1], c[2])
		if not id or not string.match(id, c[3]) then
			table.insert(wrong, c[2] .. "=" .. tostring(id))
		end
	end
	check(#wrong == 0, "each route has its raid card" .. (if #wrong > 0 then " (" .. table.concat(wrong, ", ") .. ")" else ""))
end

-- ══ 3b. walking up to a Gate in the live city (Guilds.walkIn: server/HunterLive/GateAccess) ══
print("3b. walking up to a live Gate: the raid opens, or you're told why")
do
	-- what the server does after walkIn: the queue's first card opens, its GO IN is taken
	local function goThrough(life: any, inc: any): (boolean, string?)
		local id, why = G.walkIn(sim, life, inc)
		if not id then
			return false, why
		end
		sim:advance(life, sim.newReport())
		if life.pending ~= id then
			return false, "the raid card didn't open (" .. tostring(life.pending) .. ")"
		end
		local go = nil
		for i, c in sim.eventsById[id].choices do
			if c.go then
				go = i
				break
			end
		end
		local rep, err = sim:choose(life, go, nil)
		return rep ~= nil and life.battle ~= nil, err
	end
	-- a free E-rank Hunter (no guild) at an unclaimed E Gate: in
	local e = hunter(3101, 1, nil, "seoul_gangnam")
	local ok, why = goThrough(e, gate(e, 1))
	check(ok, "a licensed E-rank with no guild walks into an unclaimed E Gate" .. (if why then " (" .. why .. ")" else ""))
	-- the year's cards already waiting: the raid still opens first, and they wait their turn
	local busy = hunter(3102, 2, nil, "seoul_gangnam")
	local other = nil
	for id, ev in sim.eventsById do
		if ev.choices and not ev.when and not string.find(id, "^hw_") then
			other = id
			break
		end
	end
	busy.queue = { other, other }
	ok, why = goThrough(busy, gate(busy, 2))
	check(ok and table.find(busy.queue, other) ~= nil, "with cards already queued the raid opens first, and they keep their place" .. (if why then " (" .. why .. ")" else ""))
	-- a try that never opened (its card left queued and flagged): the next try still goes in
	local stale = hunter(3103, 2, nil, "seoul_gangnam")
	local sg = gate(stale, 2)
	local first = G.walkIn(sim, stale, sg)
	stale.queue = { other, first :: any }
	ok, why = goThrough(stale, sg)
	check(first ~= nil and ok, "a raid card stuck in the queue from an earlier try doesn't block the next one" .. (if why then " (" .. why .. ")" else ""))
	-- another guild's Gate at or under your rank: in, for its fee, taken on a clear and only then
	local free = hunter(3104, 3, nil, "seoul_gangnam")
	local held = gate(free, 3)
	G.setOwner(held, Guilds.byId.ironvale)
	local idH, _, accH = G.walkIn(sim, free, held)
	check(idH ~= nil and string.match(idH, "_paid$") ~= nil and accH and accH.fee == Guilds.gateFee(3), "another guild's Gate at your rank: its card, with its fee (" .. tostring(idH) .. ")")
	do
		local ev = sim.eventsById[idH :: any]
		local slot = free.gw.byEvent[idH :: any]
		check(slot ~= nil and slot.tokens.gdFee == tostring(Guilds.gateFee(3)) and string.find(tostring(slot.tokens.gScene), "Ironvale", 1, true) ~= nil, "the card says whose Gate it is and the fee (" .. tostring(slot and slot.tokens.gScene) .. ")")
		local had, rep = free.money, { entries = {} }
		G.after(sim, free, ev, ev.choices[1], slot, false, rep)
		check(free.money == had and #rep.entries == 0, "lost or left: no fee")
		free.money = 100
		G.after(sim, free, ev, ev.choices[1], slot, true, rep)
		check(free.money == 100 - Guilds.gateFee(3) and #rep.entries == 1 and string.find(rep.entries[1].text, "took its fee", 1, true) ~= nil, "cleared: the fee comes out, and the year says so (" .. tostring(rep.entries[1] and rep.entries[1].text) .. ")")
		local rec = Guilds.record.of(free, Guilds.byId.ironvale)
		check(rec.helped == 1 and rec.log[1] and rec.log[1].what == "helped", "and it is in the guild's record")
		free.money = 0
		G.after(sim, free, ev, ev.choices[1], slot, true, rep)
		check(free.money == 0, "nobody is put in debt by it")
	end
	-- two ranks above yours, it doesn't: refused, and told how
	local hi = gate(free, 5)
	G.setOwner(hi, Guilds.byId.ironvale)
	local idHi, whyHi = G.walkIn(sim, free, hi)
	check(idHi == nil and type(whyHi) == "string" and string.find(whyHi, "Join", 1, true) ~= nil, "another guild's Gate two ranks above yours: no, and how to get in (" .. tostring(whyHi) .. ")")
	-- every refusal says why, in words
	local civ = hunter(3105, 0, nil, "seoul_gangnam")
	local _, whyC = G.walkIn(sim, civ, gate(civ, 1))
	check(type(whyC) == "string" and string.find(whyC, "licensed", 1, true) ~= nil, "a civilian is told only licensed Hunters go in (" .. tostring(whyC) .. ")")
	-- a card waiting in the life (the life screen is hidden while you walk): it steps aside, the
	-- raid opens, and the waiting card is the very next one after it
	local waiting = hunter(3106, 2, nil, "seoul_gangnam")
	waiting.pending = other
	local okP, whyP = goThrough(waiting, gate(waiting, 2))
	check(okP and waiting.queue[1] == other, "a card waiting in the life steps aside: the raid opens, and the card comes back next (" .. tostring(whyP) .. ", next " .. tostring(waiting.queue[1]) .. ")")
	-- the same, through the Hunter app's alert (Guilds.act): the raid first, the card after
	local waiting2 = hunter(3107, 2, nil, "seoul_gangnam")
	local inc2 = gate(waiting2, 2)
	local alert = G.addAlert(waiting2, { kind = "gate", action = "raid", inc = inc2, year = waiting2.year, title = "GATE ALERT", text = "test" })
	waiting2.pending = other
	local rep2, whyA2 = G.act(sim, waiting2, alert.id)
	check(rep2 ~= nil and waiting2.pending ~= nil and waiting2.pending ~= other and string.match(tostring(waiting2.pending), "^hw_raid") ~= nil and table.find(waiting2.queue, other) ~= nil, "an alert's GO IN with a card waiting: the raid card opens, the waiting card keeps its place (" .. tostring(whyA2) .. ", " .. tostring(waiting2.pending) .. ")")
	local auc = gate(free, 3, { auction = true })
	local _, whyA = G.walkIn(sim, free, auc)
	check(type(whyA) == "string" and string.find(string.lower(whyA), "bid", 1, true) ~= nil, "a Gate at auction: told to bid (" .. tostring(whyA) .. ")")
end

-- ══ 4. alerts ══════════════════════════════════════════════════════════════
print("4. alerts")
do
	local life = hunter(4001, 4, nil, "seoul_gangnam")
	G.join(sim, life, "skyforge", {})
	local gd = G.state(life)
	gd.set.other = true
	local incs = {}
	for i = 1, 14 do
		local inc = gate(life, ({ 3, 4, 4, 5, 3, 4, 2, 4, 5, 3, 4, 4, 3, 5 })[i])
		if i % 3 == 0 then
			G.setOwner(inc, Guilds.byId.skyforge)
		elseif i % 3 == 1 then
			G.setOwner(inc, Guilds.byId.ironvale)
		end
		table.insert(incs, inc)
	end
	local before = #gd.alerts
	G.year(sim, life, sim.newReport(), incs)
	local made = 0
	local wrongAccess = 0
	for _, a in gd.alerts do
		if a.inc and a.kind ~= "contract" and a.kind ~= "auction" then
			made += 1
		end
		if a.inc and a.access then
			local now = G.access(sim, life, a.inc)
			if now.ok ~= a.access.ok or now.route ~= a.access.route then
				wrongAccess += 1
			end
		end
	end
	check(#gd.alerts > before and made <= Guilds.ALERTS_PER_YEAR, string.format("a busy year makes at most %d Gate alerts (%d from 14 Gates)", Guilds.ALERTS_PER_YEAR, made))
	check(wrongAccess == 0, "each alert says the access its Gate really gives")
	local firstGuild = gd.alerts[1] and gd.alerts[1].kind
	check(firstGuild == "guild" or firstGuild == "contract", "your guild's Gates come first (" .. tostring(firstGuild) .. ")")
	for _ = 1, 8 do
		G.year(sim, life, sim.newReport(), incs)
	end
	check(#gd.alerts <= Guilds.ALERT_MAX, string.format("the app never holds more than %d (%d)", Guilds.ALERT_MAX, #gd.alerts))
	-- settings: roster alerts off
	local l2 = hunter(4002, 3, nil, "seoul_mapo")
	G.setAlert(l2, "roster", false)
	local only = {}
	for i = 1, 8 do
		table.insert(only, gate(l2, 3))
	end
	G.year(sim, l2, sim.newReport(), only)
	local rosterN = 0
	for _, a in G.state(l2).alerts do
		if a.kind == "roster" then
			rosterN += 1
		end
	end
	check(rosterN == 0, "turned off, roster alerts don't come")
	G.setAlert(l2, "roster", true)
	G.year(sim, l2, sim.newReport(), only)
	local rosterOn = 0
	for _, a in G.state(l2).alerts do
		if a.kind == "roster" then
			rosterOn += 1
		end
	end
	check(rosterOn > 0, "turned back on, they do")
	-- acting: with access the card comes up; without, the reason
	local l3 = hunter(4003, 4, nil, "seoul_gangnam")
	G.join(sim, l3, "skyforge", {})
	local g1 = gate(l3, 4)
	G.setOwner(g1, Guilds.byId.skyforge)
	local g2 = gate(l3, 4)
	G.setOwner(g2, Guilds.byId.ironvale)
	G.state(l3).set.other = true
	G.state(l3).alerts = {}
	G.year(sim, l3, sim.newReport(), { g1, g2 })
	local okA, noA = nil, nil
	for _, a in G.state(l3).alerts do
		if a.kind == "guild" then
			okA = a
		elseif a.kind == "owned" then
			noA = a
		end
	end
	check(okA ~= nil and noA ~= nil, "a guild alert, and another guild's")
	if okA and noA then
		l3.pending = nil
		local rep, err = G.act(sim, l3, okA.id)
		check(rep ~= nil and l3.pending ~= nil and string.match(l3.pending, "^hw_raid_B_guild$") ~= nil, "acting on it puts your guild's raid card up (" .. tostring(l3.pending or err) .. ")")
		local slot = l3.gw.byEvent[l3.pending or ""]
		local text = slot and sim:render(l3, sim.eventsById[l3.pending].text, slot.tokens) or ""
		check(string.find(text, "Held by the Skyforge Guild", 1, true) ~= nil, "the card says who holds the licence")
		check(slot and slot.tokens.gGuild ~= "the Skyforge Guild", "and the guild it outbid isn't your own (" .. tostring(slot and slot.tokens.gGuild) .. ")")
		answer(l3, true)
		noA.inc.readRank, noA.inc.rank = 6, 6 -- (two ranks over them: a fee doesn't open that one)
		local rep2, err2 = G.act(sim, l3, noA.id)
		check(rep2 == nil and type(err2) == "string" and string.find(err2, "Join", 1, true) ~= nil, "acting without access is refused, with how (" .. tostring(err2) .. ")")
	end
	-- a civilian's app: warnings only
	local civ = hunter(4004, 0, nil, "seoul_gangnam")
	local cincs = {}
	for i = 1, 6 do
		local inc = gate(civ, 3 + i % 3)
		inc.urban = true
		table.insert(cincs, inc)
	end
	G.year(sim, civ, sim.newReport(), cincs)
	local civBad = 0
	for _, a in G.state(civ).alerts do
		if a.kind ~= "near" and a.kind ~= "red" and a.kind ~= "break" then
			civBad += 1
		end
		if a.action ~= "none" then
			civBad += 1
		end
	end
	check(#G.state(civ).alerts > 0 and civBad == 0, "a civilian gets warnings only, with nothing to go into")
end

-- ══ 5. the auction ═════════════════════════════════════════════════════════
print("5. the auction, start to finish")
do
	local life = hunter(5001, 5, nil, "seoul_gangnam")
	local gd = G.state(life)
	local a5 = gate(life, 5, { auction = true })
	local a4 = gate(life, 4, { auction = true })
	G.year(sim, life, sim.newReport(), { a5, a4 })
	check(#gd.lots == 2, string.format("the Association lists the auctioned Gates (%d lots)", #gd.lots))
	local lotA, lotB = gd.lots[1], gd.lots[2]
	-- (B is bid on and run out first, so A must outlast it: how long each runs is the dice's, and the
	-- dice follow what's inside each Gate, DungeonTypes)
	if lotA and lotB and lotA.left and lotB.left and lotA.left <= lotB.left then
		lotA.left = lotB.left + 1
	end
	check(lotA and #lotA.bidders >= 2, string.format("NPC guilds bid on it (%d bidding)", lotA and #lotA.bidders or 0))
	local start = life.money
	local function held(): number
		local n = 0
		for _, l in gd.lots do
			n += l.mine or 0
		end
		return n
	end
	-- below the minimum: refused
	local r0, e0 = G.bid(sim, life, lotA.id, G.minBid(lotA) - 1)
	check(r0 == nil and type(e0) == "string", "a bid under the minimum is refused")
	-- outbid on B: a small bid, the guilds answer, the deposit comes back
	local amount = G.minBid(lotB)
	G.bid(sim, life, lotB.id, amount)
	check(life.money + held() == start, "a bid is held in full (money on hand + deposits = what you had)")
	local guard = 0
	while lotB.state == "open" and guard < 20 do
		guard += 1
		G.wait(sim, life)
	end
	check(lotB.state == "closed" and lotB.winner ~= "player" and (lotB.mine or 0) == 0 and life.money + held() == start, "outbid, the lot closes on the clock and the deposit comes back")
	check(lotB.winner == nil or Guilds.byId[lotB.winner] ~= nil, "an NPC guild won it (" .. tostring(lotB.winnerName) .. ")")
	local news = false
	for _, nw in life.gw.news do
		if string.find(nw.text, "Auction:", 1, true) and lotB.winnerName and string.find(nw.text, tostring(Guilds.byId[lotB.winner or ""] and Guilds.byId[lotB.winner].name or "?"), 1, true) then
			news = true
		end
	end
	check(news, "the news says who won it")
	local raidNews = false
	for _, nw in life.gw.news do
		if lotB.winner and string.find(nw.text, Guilds.byId[lotB.winner].name, 1, true) and not string.find(nw.text, "Auction:", 1, true) then
			raidNews = true
		end
	end
	check(raidNews, "and how its raid went")
	-- win A: outbid every guild's limit
	local top = 0
	for _, b in lotA.bidders do
		top = math.max(top, b.cap)
	end
	local winBid = math.max(G.minBid(lotA), top + G.stepOf(top) + 1)
	life.money = math.max(life.money, winBid + 10)
	local before = life.money
	local rw, ew = G.bid(sim, life, lotA.id, winBid)
	check(rw ~= nil and lotA.holder == "player", "a bid over every guild's limit holds (" .. tostring(ew) .. ")")
	guard = 0
	while lotA.state == "open" and guard < 20 do
		guard += 1
		G.wait(sim, life)
	end
	check(lotA.state == "closed" and lotA.winner == "player" and life.money == before - winBid, string.format("the winner pays their bid and no more (%d)", winBid))
	check(gd.licences[lotA.key] ~= nil, "and holds the licence")
	local la = nil
	for _, a in gd.alerts do
		if a.kind == "licence" then
			la = a
		end
	end
	check(la ~= nil and la.access and la.access.ok and la.access.route == "licence", "an alert says so, with access by the licence")
	if la then
		life.pending = nil
		G.act(sim, life, la.id)
		check(life.pending == "hw_raid_A_lic", "acting on it puts the licence's raid card up (" .. tostring(life.pending) .. ")")
		answer(life, true)
		check(gd.licences[lotA.key] == nil, "the licence is spent on the raid")
	end
	-- unsold: no bidders, no bids
	local u = gate(life, 4, { auction = true })
	G.year(sim, life, sim.newReport(), { u })
	local lotU = gd.lots[#gd.lots]
	lotU.bidders = {}
	lotU.holder, lotU.price = nil, 0
	G.year(sim, life, sim.newReport(), {})
	check(lotU.state == "closed" and lotU.winner == nil, "a lot nobody meets the reserve for closes unsold (the roster's)")
	-- prices: in proportion to what a Gate pays
	local y = Guilds.yieldOf(5)
	check(lotA.reserve >= Guilds.FEE[5] and (lotB.price or 0) <= Guilds.yieldOf(4)[2], string.format("prices in proportion: an A-rank opens at %d and yields %d-%d; the B-rank sold for %d", lotA.reserve, y[1], y[2], lotB.price or 0))
end

-- ══ 6. joining, ranks, leaving, old saves ══════════════════════════════════
print("6. joining a guild")
do
	local life = hunter(6001, 2, nil, "seoul_mapo")
	local ok, why = G.canApply(sim, life, "skyforge")
	check(not ok and type(why) == "string", "too low a rank for Skyforge: " .. tostring(why))
	ok = G.canApply(sim, life, "kestrel")
	check(not ok, "Kestrel takes people it knows (its door opens in the story)")
	local rep, err = G.apply(sim, life, "lantern_row")
	check(rep ~= nil and life.pending == "gd_interview_small", "applying to Lantern Row puts its interview up (" .. tostring(life.pending or err) .. ")")
	ok, why = G.canApply(sim, life, "lantern_row")
	check(not ok, "one application at a time, once a year: " .. tostring(why))
	-- the card itself: accepted or refused
	local accepted, refusedN = 0, 0
	local firstIn = nil
	for i = 1, 30 do
		local l = hunter(6100 + i, 2, nil, "seoul_mapo")
		l.stats.charisma = (i % 3) * 30
		G.apply(sim, l, "lantern_row")
		answer(l, true)
		if G.state(l).guild == "lantern_row" then
			accepted += 1
			firstIn = firstIn or l
		elseif G.state(l).refused.lantern_row == l.year then
			refusedN += 1
		end
	end
	check(accepted > 0 and refusedN > 0, string.format("the interview accepts some and refuses others (%d accepted, %d refused of 30)", accepted, refusedN))
	check(firstIn and firstIn.career and firstIn.career.id == "guild_hunter" and firstIn.flags.gd_member and G.rankOf(firstIn) == 1, "accepted: the Guild Hunter career, the guild, a Recruit")
	local metSomeone = false
	for _, rel in (firstIn and firstIn.relations) or {} do
		if rel.guild == "lantern_row" then
			metSomeone = true
		end
	end
	check(metSomeone, "and someone from the guild in your life (its officer, met at the door)")
	-- ranks from the career ladder
	local m = hunter(6201, 4, nil, "seoul_gangnam")
	G.join(sim, m, "skyforge", {})
	check(m.career.id == "elite_guild" and G.rankOf(m) == 3, "a B-rank joins a top guild on its strike team (Major Guild Strike Team)")
	m.career.rank = 5
	check(G.rankOf(m) == 5, "the ladder's top is the Vice Master")
	local s = hunter(6202, 3, nil, "seoul_mapo")
	G.join(sim, s, "morning_star", {})
	check(s.career.id == "guild_hunter" and G.rankOf(s) == 1, "a C-rank joins a mid guild as a Recruit (Guild Hunter)")
	s.career.rank = 3
	G.state(s).offer = { id = "crimson_kite", year = s.year }
	G.op(sim, s, { guild = "switch" }, {})
	check(G.state(s).guild == "crimson_kite" and s.career.rank >= 3, "poached: another guild, the same rank")
	local rq = G.quit(sim, s)
	check(rq ~= nil and s.career == nil and G.state(s).guild == nil and not s.flags.gd_member, "leaving: no career, no guild")
	-- a scout's letter: a guild comes looking for a licensed Hunter who isn't in one
	local sc = hunter(6211, 3, nil, "seoul_mapo")
	local pickG = G.scoutFor(sim, sc)
	local fitsTier = pickG ~= nil and Guilds.TIERS[pickG.tier].minRank <= 4 and table.find(pickG.districts, "seoul_mapo") ~= nil
	check(fitsTier, "a scout's letter comes from a guild of your city that takes your rank (" .. tostring(pickG and pickG.name) .. ")")
	local letters, tiersSeen = 0, {}
	for i = 1, 30 do
		local l = hunter(6400 + i, 1 + (i % 5), nil, "seoul_gangnam")
		local g = G.scoutFor(sim, l)
		if g then
			letters += 1
			tiersSeen[g.tier] = (tiersSeen[g.tier] or 0) + 1
		end
	end
	check(letters >= 25 and (tiersSeen.small or 0) > 0 and ((tiersSeen.major or 0) + (tiersSeen.top or 0)) > 0, string.format("scouts write to E- to A-ranks alike, from small guilds to big ones (%d letters: small %d, mid %d, major %d, top %d)", letters, tiersSeen.small or 0, tiersSeen.mid or 0, tiersSeen.major or 0, tiersSeen.top or 0))
	if pickG then
		G.state(sc).offer = { id = pickG.id, year = sc.year, kind = "recruit" }
		local okV, vo = pcall(G.view, sim, sc)
		local o = okV and vo and vo.offer
		check(o ~= nil and o.kind == "recruit" and o.guild and o.guild.id == pickG.id and o.salary > 0 and type(o.role) == "string" and #o.perks >= 2 and type(o.gates) == "string",
			"the offer on the table is in the view: the guild, the role, the pay, its Gates and its perks" .. (if o then string.format(" (%s, %s, %s)", o.role, tostring(o.salary), o.gates) else ""))
		G.op(sim, sc, { guild = "decline" }, {})
		check(G.state(sc).offer == nil and G.state(sc).guild == nil and (G.state(sc).declined or {})[pickG.id] == sc.year, "a letter declined: no guild, and that guild doesn't write again for a while")
		G.state(sc).offer = { id = pickG.id, year = sc.year, kind = "recruit" }
		G.op(sim, sc, { guild = "recruit" }, {})
		check(G.state(sc).guild == pickG.id and sc.career ~= nil and sc.flags.gd_member == true, "a letter signed: you're in, on its career ladder")
	end
	-- the letter's words and its card show no {token}, however the card came up: by itself (the
	-- year's scout, its card from the queue) or forced (the mod menu's event, Sim:forceEvent)
	do
		local function rawIn(list: { any }): string?
			for _, s in list do
				if type(s) == "string" and string.match(s, "{%a%w*}") then
					return string.match(s, "{%a%w*}")
				end
			end
			return nil
		end
		local function cardRaw(life: any): string?
			local v = sim:view(life)
			local p = v and v.pending
			if not p then
				return "no card"
			end
			local all = { p.title, p.text }
			for _, c in p.choices or {} do
				table.insert(all, c.label)
				table.insert(all, c.hint)
			end
			return rawIn(all)
		end
		local function letterRaw(life: any): string?
			local o = G.offerView(sim, life)
			local w = o and o.words
			if not w then
				return "no words"
			end
			local all = { w.title, w.text }
			for _, s in w.labels or {} do
				table.insert(all, s)
			end
			for _, s in w.hints or {} do
				table.insert(all, s)
			end
			return rawIn(all)
		end
		local queued, byItself, forced, letterBad = nil, nil, nil, nil
		for i = 1, 60 do
			local l = hunter(6600 + i, 1 + (i % 5), nil, "seoul_gangnam")
			l.flags.world_rewritten = nil
			G.ensure(sim, l)
			G.scoutYear(sim, l, sim.newReport())
			if table.find(l.queue, "gd_recruit") then
				queued = l
				break
			end
		end
		if queued then
			sim:advance(queued, sim.newReport())
			byItself = if queued.pending == "gd_recruit" then cardRaw(queued) else "it didn't come up"
			letterBad = letterRaw(queued)
			-- forced, with nothing handed to the card beforehand but the slot it was queued with
			queued.pending = nil
			queued.gw.tokens = nil
			local _, err = sim:forceEvent(queued, "gd_recruit")
			forced = if err then err else cardRaw(queued)
			queued.gw.tokens = nil
			letterBad = letterBad or letterRaw(queued)
		end
		check(queued ~= nil, "a year's scout queues its letter (gd_recruit)")
		check(queued ~= nil and byItself == nil and forced == nil and letterBad == nil, string.format("no {token} left in the card or the letter (by itself: %s; forced: %s; the letter: %s)", tostring(byItself or "ok"), tostring(forced or "ok"), tostring(letterBad or "ok")))
		-- a poach's letter names both guilds
		local pl = hunter(6700, 4, nil, "seoul_gangnam")
		G.join(sim, pl, "skyforge", {})
		G.state(pl).offer = { id = "ironvale", year = pl.year, kind = "poach" }
		check(letterRaw(pl) == nil, "and a poach's letter fills its tokens too (" .. tostring(letterRaw(pl) or "ok") .. ")")
	end
	-- the directory at 160 guilds: short entries (about 750 bytes a guild), with the people you know and each guild's name over the years
	local dv = G.view(sim, sc)
	local e = dv.directory[1]
	local size = #serde.encode("json", dv.directory)
	check(e and e.history == nil and type(e.grade) == "number" and type(e.trend) == "table" and #e.trend >= 2 and size < 750 * #dv.directory, string.format("the directory's entries are short (%d guilds, %d bytes), with a grade and a trend", #dv.directory, size))
	-- (each card: its place in the world, no two the same; and in a guild, its friends and its rivals)
	do
		local places, twice, ties, wrong = {}, 0, { friend = 0, rival = 0 }, 0
		local inn = hunter(6701, 4, nil, "seoul_gangnam")
		G.join(sim, inn, "skyforge", {})
		local own = G.guildOf(inn)
		for _, c in G.view(sim, inn).directory do
			twice += if type(c.place) ~= "number" or places[c.place] then 1 else 0
			places[c.place or 0] = true
			if c.tie then
				ties[c.tie] += 1
			end
			wrong += if c.tie ~= G.people.tie(own, G.byId[c.id]) then 1 else 0
		end
		check(twice == 0 and wrong == 0 and ties.friend >= 1 and ties.rival >= 1, string.format("each has its place in the world, and is a friend or a rival of yours or neither (%d friends, %d rivals)", ties.friend, ties.rival), twice .. " " .. wrong)
	end
	-- (the quickest of twenty: the code's own time, not how busy this machine is with other work)
	local ms = math.huge
	for _ = 1, 20 do
		local t0 = os.clock()
		G.view(sim, sc)
		ms = math.min(ms, (os.clock() - t0) * 1000)
	end
	check(ms < 40, string.format("the guild view builds quickly at this scale (%.1f ms)", ms))
	-- the jobs list and old saves
	-- nobody is put in a guild they didn't pick: the guild careers aren't on the job list (a guild
	-- signs you when you apply to it), and a guild career without a guild carries on freelance
	local j = hunter(6301, 3, nil, "busan")
	local okJ, whyJ = sim:careerState(j, "guild_hunter")
	sim:joinCareer(j, "guild_hunter")
	G.ensure(sim, j)
	check(not okJ and type(whyJ) == "string" and string.find(whyJ, "GUILD", 1, true) ~= nil and G.state(j).guild == nil and (j.career == nil or j.career.id ~= "guild_hunter"), "the job list can't sign you to a guild: it says to join one first (" .. tostring(whyJ) .. ")")
	local stray = hunter(6303, 3, "guild_hunter", "busan", 3)
	G.ensure(sim, stray)
	check(G.state(stray).guild == nil and stray.career and stray.career.id == "freelance_hunter" and stray.career.rank == 3, "a guild career with no guild (an old save) goes on freelance, rank kept, not into a guild picked for it")
	-- (the Kestrel Guild's own card says "you signed": it does, once. Whoever left it, or was put
	-- out of it, isn't put back when the life loads)
	local signed = hunter(6305, 3, "guild_hunter", "busan", 3)
	signed.flags.hc_kestrel = true
	G.ensure(sim, signed)
	check(G.state(signed).guild == "kestrel" and signed.career.rank == 3, "whoever pressed Join on Kestrel's card is in Kestrel")
	for _, how in { "leave", "expel" } do
		local gone = hunter(6306, 3, "guild_hunter", "busan", 3)
		gone.flags.hc_kestrel = true
		G.ensure(sim, gone)
		G.leave(sim, gone, {}, if how == "expel" then "You were put out." else nil)
		local loaded = serde.decode("json", serde.encode("json", gone))
		G.ensure(sim, loaded)
		if loaded.career == nil then
			loaded.career = { id = "guild_hunter", rank = 3, years = 3, performance = 50 }
		end
		G.ensure(sim, loaded)
		check(G.state(loaded).guild == nil and loaded.flags.hc_kestrel, "and whoever then " .. (if how == "expel" then "was put out" else "left") .. " isn't put back when the life loads")
	end
	local chose = hunter(6304, 3, nil, "busan")
	local busanGuild = nil
	for _, g in Guilds.list do
		if table.find(g.districts, "busan") and g.open ~= false then
			busanGuild = g
			break
		end
	end
	if busanGuild then
		G.join(sim, chose, busanGuild.id, {})
	end
	check(busanGuild ~= nil and G.state(chose).guild == busanGuild.id and chose.career and chose.career.id == G.careerFor(busanGuild, 3), "joining the guild you picked signs you, on its career")
	local old = hunter(6302, 4, "elite_guild", "seoul_gangnam", 3)
	old.gd = nil
	-- (saved before guilds: an incident board without owners)
	table.insert(old.gw.recent, { n = 1, year = 7, rank = 3, trueRank = 3, kind = "gate", place = "a street", city = "Seoul", outcome = "cleared", dead = 0, lost = 0, broke = false, unseen = false, stages = 6 })
	local okYear = pcall(function()
		for _ = 1, 3 do
			old.pending = nil
			old.queue = {}
			HW.year(sim, old, sim.newReport())
			old.year += 1
		end
	end)
	check(okYear and old.gd ~= nil and old.gd.guild == nil and old.career and old.career.id == "freelance_hunter", "a life saved before guilds plays on, freelance (no guild is picked for it)")
	local okView, v = pcall(G.view, sim, old)
	check(okView and v and #v.directory == #Guilds.list, "and its guild view and directory build")
	local okJson = pcall(function()
		serde.decode("json", serde.encode("json", old))
	end)
	check(okJson, "the life saves (no functions, no mixed tables)")
end

-- ══ 6b. founding your own guild ══════════════════════════════════════════
print("6b. founding a guild of your own, when you choose to")
do
	local spec = pack.hunterWorld or {}
	local function affiliation(life: any): string?
		local ok, a = pcall(function()
			return spec.affiliation(sim, life)
		end)
		return if ok then a else nil
	end
	for _, way in { 1, 2 } do
		local life = hunter(7700 + way, 2, nil, nil)
		life.flags.sg_career_arc = true -- (another story going: it used to block the card for good)
		local rep, err = sim:doActivity(life, "bl_found_guild")
		local guard = 0
		while rep and not life.pending and #life.queue > 0 and guard < 4 do
			guard += 1
			sim:advance(life)
		end
		check(rep ~= nil and life.pending == "sg_guild_found", string.format("DO, Found a guild: the form is in front of you (%s, %s)", tostring(err), tostring(life.pending)))
		if life.pending == "sg_guild_found" then
			sim:choose(life, way, nil)
			check(life.flags.sgg_on and life.flags.sgg_own and affiliation(life) == "own", string.format("%s: the guild is yours (%s)", if way == 1 then "with your own savings" else "with an investor's money", tostring(affiliation(life))))
		end
		local again = sim:doActivity(life, "bl_found_guild")
		check(again == nil, "and you can't found a second one")
	end
	-- "Not yet" doesn't close the door
	local life = hunter(7710, 1, nil, nil)
	sim:doActivity(life, "bl_found_guild")
	local guard = 0
	while not life.pending and #life.queue > 0 and guard < 4 do
		guard += 1
		sim:advance(life)
	end
	if life.pending == "sg_guild_found" then
		sim:choose(life, 3, nil)
	end
	life.actionsLeft = 4
	local back = sim:doActivity(life, "bl_found_guild")
	check(back ~= nil and not life.flags.sgg_on, "Not yet: the form waits, and DO can bring it back")
end

-- ══ 7. lives ═══════════════════════════════════════════════════════════════
print(string.format("7. %d headless lives through the menus and cards", N))
do
	local tally: { [string]: number } = {}
	local function add(k: string, n: number?)
		tally[k] = (tally[k] or 0) + (n or 1)
	end
	local maxAlerts, errors = 0, 0
	local firstErr = nil
	for i = 1, N do
		local ok, e = pcall(function()
			local life = sim:newLife({ seed = 9000 + i * 17, birthEra = "first_gen", difficulty = if i % 4 == 0 then "crisis" else "normal" })
			local guard = 0
			while life.alive and guard < 90 do
				guard += 1
				answer(life)
				if not life.alive then
					break
				end
				local gd = life.gd
				-- the menus: register, apply to a guild, act on alerts, bid, wait
				if gd and life.age >= 17 then
					if G.prankOf(sim, life) > 0 and not life.flags.licensed and life.flags.unregistered then
						sim:doActivity(life, "bl_register")
					end
					if not gd.guild and life.flags.licensed and Rng.chance(life, 0.35) then
						local v = G.view(sim, life)
						for _, c in v.directory do
							if c.canApply and c.here then
								if G.apply(sim, life, c.id) then
									add("applied")
								end
								break
							end
						end
						answer(life)
					end
					for _, a in gd.alerts do
						if not a.done and a.action == "raid" and a.year == life.year and not life.pending and life.alive and Rng.chance(life, 0.6) then
							local rep = G.act(sim, life, a.id)
							if rep then
								add("acted")
								answer(life)
							end
						end
					end
					for _, lot in gd.lots do
						if lot.state == "open" and life.flags.licensed and G.minBid(lot) < life.money * 0.5 and Rng.chance(life, 0.4) then
							if G.bid(sim, life, lot.id, G.minBid(lot)) then
								add("bids")
							end
						end
					end
					if Rng.chance(life, 0.3) then
						G.wait(sim, life)
					end
				end
				if gd then
					maxAlerts = math.max(maxAlerts, #gd.alerts)
				end
				answer(life)
				if not life.alive then
					break
				end
				if not Loader.ageUp(sim, life) then
					break
				end
			end
			local gd = life.gd
			if gd then
				for k, n in gd.stats or {} do
					add(k, n)
				end
				if gd.guild or (gd.former and next(gd.former)) then
					add("lives_in_guilds")
				end
			end
			if life.money < -100000 then
				add("deep_debt")
			end
			local okJ = pcall(function()
				serde.encode("json", life)
			end)
			if not okJ then
				add("unsaveable")
			end
		end)
		if not ok then
			errors += 1
			firstErr = firstErr or tostring(e)
		end
	end
	local keys = {}
	for k in tally do
		table.insert(keys, k)
	end
	table.sort(keys)
	local parts = {}
	for _, k in keys do
		table.insert(parts, k .. " " .. tally[k])
	end
	print("    " .. table.concat(parts, ", "))
	check(errors == 0, "no life errors" .. (if firstErr then " (" .. firstErr .. ")" else ""))
	check(maxAlerts <= Guilds.ALERT_MAX, string.format("the app never held more than %d alerts (%d)", Guilds.ALERT_MAX, maxAlerts))
	-- (going in through your own guild is rare in a headless life: the guild must own a Gate of your
	-- rank the year you're on its strike list; section 3 checks that route on its own, so here the
	-- lives only have to show the guild calling its members, and say how often they went in)
	check((tally.route_roster or 0) > 0, "Hunters go in by the roster")
	check((tally.alert_guild or 0) > 0, string.format("guilds call their own members in (%d calls, %d went in by their guild)", tally.alert_guild or 0, (tally.route_guild or 0) + (tally.raided_guild or 0)))
	check((tally.applied or 0) > 0 and (tally.joined or 0) > 0, "lives apply to guilds and are taken on")
	check((tally.claimed or 0) > 0, string.format("the guilds hold some of the Gates near them (%d, %d open)", tally.claimed or 0, tally.roster or 0))
	check((tally.unsaveable or 0) == 0, "every life saves")
end

print(string.format("\n%s", if failures == 0 then "Guilds hold: owners, access, alerts, the auction and joining." else failures .. " failure(s)"))
process.exit(if failures > 0 then 1 else 0)
