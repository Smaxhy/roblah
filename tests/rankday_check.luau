--[[
	RANK DAY, THE LEVELER, RE-ASSESSMENT AND THE LIMIT BREAK (Engine/HunterWorld.awakening,
	Games/BitLeveling/Events/RankDay.luau, Spec's awakening.rankDay and .reassess, Engine/Body):
	  1. Rank Day is mandatory and once: every life that reaches 12 in the Gate era is measured,
	     exactly once (a life already older when the Association opened is measured that year)
	  2. everyone gets a rank: E the most common, S very rare; the Leveler about 1 in 250; the
	     odds are on the card; a Korean child never reads S before canon's 10th S-rank, and after
	     it an S-rank is "Korea's 11th S-rank Hunter"
	  3. what follows: an S-rank's national news (then the school, then the wall), an A-rank's
	     local paper
	  4. the Leveler: its own card, flag, lore, collection slot, record and title; re-tested
	     every year it has earned it, climbing to S
	  5. re-assessment is earned and rare: never without a Gate record, one rank on record at
	     a time (turning it down keeps the rank; the old second awakening's "keep the old
	     licence" no longer changes the rank behind the licence)
	  6. the limit break: an S-rank's stats go past the normal cap, and it's noticed
		lune run tests/rankday_check
]]

local process = require("@lune/process")
local Loader = require("./loader")

process.env.LIFESIM_PACK = "BitLeveling"
local root = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local Engine = Loader.require(root.Engine)
local pack = Loader.pack(root)
local HW = Engine.HunterWorld
local Rng = Engine.Rng
local Body = Engine.Body or Loader.require(root.Engine.Body)
local P = Loader.require(root.Hunter.Progression)
local Collection = Loader.require(root.Games.BitLeveling.Collection)
local RankExams = Loader.require(root.Games.BitLeveling.RankExams)
local Legacy = Loader.require(root.Games.BitLeveling.Legacy)
local Lore = Loader.require(root.Games.BitLeveling.Lore)

local failures = 0
local function check(ok: boolean, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		failures += 1
	end
end

assert(pack.id == "BitLeveling", "the BitLeveling pack didn't load")
local cfg = HW.config(pack)
local sim = Engine.new(pack)
local aw = cfg.awakening

-- a fresh twelve-year-old (Gate Year `year`, born in `district`)
local function child(seed: number, year: number?, district: string?): any
	local life = sim:newLife({ seed = seed, birthEra = "under", district = district or "daegu" })
	life.age = 12
	life.year = year or 15
	life.pending, life.queue, life.scheduled = nil, {}, {}
	life.flags.aw_done = nil
	life.form = "human"
	return life
end
local function dealt(life: any): string?
	for _, id in life.queue do
		if string.sub(id, 1, 11) == "aw_rankday_" or id == "aw_leveler" then
			return id
		end
	end
	return nil
end
local function answer(life: any, id: string, pick: number?)
	life.pending = id
	HW.onShow(sim, life, sim.eventsById[id])
	sim:choose(life, pick or 1, nil)
end

-- ── 1. mandatory, once ──
do
	local missed, twice, young = 0, 0, 0
	for i = 1, 80 do
		local life = child(5000 + i)
		life.age = 11
		HW.awakening(sim, life, cfg)
		if dealt(life) then
			young += 1
		end
		life.age = 12
		life.queue = {}
		HW.awakening(sim, life, cfg)
		local id = dealt(life)
		if not id then
			missed += 1
		else
			answer(life, id, 1)
			life.queue = {}
			HW.awakening(sim, life, cfg)
			HW.awakening(sim, life, cfg)
			if dealt(life) then
				twice += 1
			end
		end
	end
	check(young == 0, "nobody is measured before twelve")
	check(missed == 0, "every twelve-year-old goes to Rank Day (80 of 80)", missed)
	check(twice == 0, "and it happens once: no second Rank Day", twice)
	-- a life already grown when the Association opened is measured that year
	local adult = child(5200, 0)
	adult.age = 30
	HW.awakening(sim, adult, cfg)
	local before = dealt(adult)
	adult.year = 1
	HW.awakening(sim, adult, cfg)
	check(before == nil and dealt(adult) ~= nil, "a grown life is measured the year the Association opens (Gate Year 1), not before")
	-- the whole way, through lives played year by year
	local noRank, played = 0, 0
	for i = 1, 24 do
		local life = sim:newLife({ seed = 6100 + i * 7, birthEra = if i % 2 == 0 then "first_gen" else "gate_year", district = "daegu" })
		local guard = 0
		while life.alive and life.age < 14 and guard < 80 do
			guard += 1
			local g = 0
			while life.pending and g < 20 do
				g += 1
				local ev = sim.eventsById[life.pending]
				local open = {}
				for k, c in (ev and ev.choices) or {} do
					if Engine.Conditions.check(c.requires, life, pack, { noChance = true }) then
						table.insert(open, k)
					end
				end
				if #open == 0 then
					life.pending = nil
					break
				end
				sim:choose(life, open[1], nil)
			end
			-- (a dream is fought first, and the card that waited behind it comes up: answer that one too)
			if not Loader.ageUp(sim, life) and not life.pending then
				break
			end
		end
		-- (a world rewritten at the canon's end has no Gates and no Hunters: nobody is measured)
		if life.alive and life.age >= 13 and (life.year or 0) >= 1 and not life.flags.world_rewritten then
			played += 1
			if HW.playerRank(sim, life) == 0 then
				noRank += 1
			end
		end
	end
	check(played >= 10 and noRank == 0, string.format("every life that lives past twelve in the Gate era has a rank (%d lives played year by year)", played), noRank)
end

-- ── 2. the odds ──
do
	local N = 40000
	local ranks = { 0, 0, 0, 0, 0, 0 }
	local lev = 0
	for i = 1, N do
		local life = child(100000 + i)
		HW.awakening(sim, life, cfg)
		local id = dealt(life)
		if id == "aw_leveler" then
			lev += 1
		elseif id then
			local L = string.sub(id, -1)
			local r = table.find({ "E", "D", "C", "B", "A", "S" }, L)
			if r then
				ranks[r] += 1
			end
		end
	end
	local most = true
	for r = 2, 6 do
		if ranks[r] >= ranks[1] then
			most = false
		end
	end
	print(string.format("  (40,000 Rank Days: E %d  D %d  C %d  B %d  A %d  S %d  Leveler %d)", ranks[1], ranks[2], ranks[3], ranks[4], ranks[5], ranks[6], lev))
	-- (the owner: "too hard to become B or C; only A and S on the rarer side: S once every 200
	-- lives, A 1 in 100")
	local _ = most
	local common = true
	for r = 1, 4 do
		if ranks[r] < N * 0.17 or ranks[r] > N * 0.33 then
			common = false
		end
	end
	check(common and ranks[1] >= ranks[4], string.format("E, D, C and B are all common and close to even (%.0f%% %.0f%% %.0f%% %.0f%%)", ranks[1] / N * 100, ranks[2] / N * 100, ranks[3] / N * 100, ranks[4] / N * 100))
	check(ranks[3] + ranks[4] > N * 0.4, "C or B is easy to get: more than 4 lives in 10")
	check(ranks[5] > N / 100 * 0.7 and ranks[5] < N / 100 * 1.35, string.format("A is about 1 life in 100 (1 in %.0f)", N / math.max(1, ranks[5])))
	check(ranks[6] > N / 200 * 0.65 and ranks[6] < N / 200 * 1.4, string.format("S is about 1 life in 200 (1 in %.0f)", N / math.max(1, ranks[6])))
	check(lev >= N / 250 * 0.6 and lev <= N / 250 * 1.5, string.format("the Leveler is about 1 in 250 (%d in %d)", lev, N))
	check(aw.rankDay.leveler <= 1 / 250 + 1e-9, "and never likelier than 1 in 250")
	local card = sim.eventsById.aw_rankday_E
	local hint = card and card.choices[1].hint or ""
	check(card ~= nil and string.find(hint, "S 0.5%", 1, true) ~= nil and string.find(hint, "250", 1, true) ~= nil, "the odds are on the card (every rank, and the Leveler's)")
	-- Korea: no S before canon's 10th S-rank; after it, the 11th
	local earlyS = 0
	for i = 1, 3000 do
		local life = child(300000 + i, 8, "seoul_gangnam")
		HW.awakening(sim, life, cfg)
		if dealt(life) == "aw_rankday_S" then
			earlyS += 1
		end
	end
	check(earlyS == 0, "no Korean child reads S before Gate Year 10 (3,000 tries in Year 8)")
	local s = nil
	for i = 1, 20000 do
		local life = child(400000 + i, 11, "seoul_gangnam")
		HW.awakening(sim, life, cfg)
		if dealt(life) == "aw_rankday_S" then
			s = life
			break
		end
	end
	check(s ~= nil, "a Korean child can read S after canon's 10th")
	if s then
		HW.onShow(sim, s, sim.eventsById.aw_rankday_S)
		local headline = sim:render(s, "{gHeadline}")
		check(string.find(headline, "11th S%-rank Hunter") ~= nil, "and it's \"" .. headline .. "\"")
	end
end

-- ── 3. what follows Rank Day ──
local function findRank(letter: string, year: number?, district: string?): any
	for i = 1, 40000 do
		local life = child(700000 + i * 3, year, district)
		HW.awakening(sim, life, cfg)
		if dealt(life) == "aw_rankday_" .. letter then
			return life
		end
	end
	return nil
end
do
	local s = findRank("S", 20, "seoul_gangnam")
	check(s ~= nil, "an S-rank Rank Day can be found")
	if s then
		s.queue = {}
		answer(s, "aw_rankday_S", 1)
		check(s.form == "hunter_s" and (s.pending == "rd_s_news" or table.find(s.queue, "rd_s_news") ~= nil), "an S-rank on Rank Day makes the national news at once")
		s.queue = {}
		answer(s, "rd_s_news", 2)
		local later = {}
		for _, x in s.scheduled do
			later[x.event] = x.age
		end
		check(later.rd_s_school ~= nil and later.rd_s_recognised ~= nil and later.rd_s_recognised > later.rd_s_school, "then the school, and years later the ceremony: recognized")
		local news = sim.eventsById.rd_s_news
		check(string.find(news.text, "Reporters", 1, true) ~= nil and string.find(news.text, "guilds", 1, true) ~= nil and string.find(news.text, "family", 1, true) ~= nil, "the news has reporters, the guilds' offers and the family")
		check(sim.eventsById.rd_s_school ~= nil and sim.eventsById.rd_s_recognised ~= nil, "the school's reaction and the wall are cards of their own")
	end
	local a = findRank("A")
	if a then
		a.queue = {}
		answer(a, "aw_rankday_A", 1)
		check(a.form == "hunter_a" and (a.pending == "rd_a_local" or table.find(a.queue, "rd_a_local") ~= nil), "an A-rank gets a story in the local paper")
	end
	local e = findRank("E")
	if e then
		e.queue = {}
		answer(e, "aw_rankday_E", 1)
		check(e.form == "hunter_e" and e.flags.awakened and e.flags.licensed and not e.flags.unregistered and #e.queue == 0 and e.pending == nil, "an E-rank goes home a licensed Hunter, no headlines")
	end
end

-- ── 4. the Leveler ──
do
	local lv = nil
	for i = 1, 20000 do
		local life = child(900000 + i)
		HW.awakening(sim, life, cfg)
		if dealt(life) == "aw_leveler" then
			lv = life
			break
		end
	end
	check(lv ~= nil, "a Leveler can be found")
	if lv then
		check(lv.flags.leveler == true, "the life is flagged a Leveler")
		lv.queue = {}
		answer(lv, "aw_leveler", 1)
		check(lv.form == "hunter_e" and HW.playerRank(sim, lv) == 1, "its card says E: the last number the orb could hold")
		local card = sim.eventsById.aw_leveler
		check(string.find(card.text, "UNBOUNDED", 1, true) ~= nil and card.rare == true, "its own card: the reading that doesn't stop")
		local lowered = string.lower(card.text)
		check(not string.find(lowered, "system", 1, true) and not string.find(lowered, "shadow", 1, true) and not string.find(lowered, "monarch", 1, true), "never the System, the shadows or a Monarch")
		-- it climbs: re-tested when it has earned it, all the way to S
		local gw = HW.state(lv)
		gw.counts = gw.counts or {}
		lv.age = 18
		local climbed = 0
		for year = 1, 40 do
			gw.counts.raids = 4 * year
			for _, k in { "strength", "agility", "intelligence", "willpower" } do
				lv.stats[k] = math.max(lv.stats[k] or 0, 40 * year)
			end
			-- (a card left over from last year, the licence letter, isn't waiting on this one)
			lv.queue, lv.pending = {}, nil
			lv.flags.hw_reassess_waiting = nil
			HW.awakening(sim, lv, cfg)
			for _, id in lv.queue do
				if string.sub(id, 1, 12) == "aw_reassess_" then
					-- (to D, C and B the exam comes first on the card: tests/rank_exam_check walks it. The orb alone)
					answer(lv, id, if RankExams.defs[string.sub(id, -1)] then 2 else 1)
					climbed += 1
				end
			end
			if HW.playerRank(sim, lv) >= 6 then
				break
			end
		end
		check(HW.playerRank(sim, lv) == 6 and climbed >= 4, string.format("re-tested as it grows, the Leveler climbs all the way to S (%d re-assessments)", climbed))
		check(P.ceilingOf(1, true) == P.MAX_LEVEL and P.titleById.life_leveler ~= nil, "as a Hunter it has no level ceiling, and a title of its own")
		local lg = { book = {} }
		Collection.fold(pack, lg, lv, {})
		check(lg.book.lives and lg.book.lives.leveler == true, "a slot of its own in the collection book (Rare Lives)")
		local rec = nil
		for _, r in Legacy.RECORDS do
			if r.id == "leveler" then
				rec = r
			end
		end
		check(rec ~= nil and rec.test({}, lv, {}) == true, "and a Hunter Record (achievement) of its own")
	end
	local found = {}
	for _, e in Lore.entries or Lore do
		if type(e) == "table" and e.id then
			found[e.id] = true
		end
	end
	check(found.lore_leveler and found.lore_rank_day and found.lore_reassessment, "the story's entries: Rank Day, the Leveler, re-assessment (the codex)")
end

-- ── 5. re-assessment: earned, rare, one rank on record ──
do
	local life = child(123456)
	life.form = "hunter_d"
	life.flags.aw_done, life.flags.awakened, life.flags.licensed = true, true, true
	life.age = 20
	local gw = HW.state(life)
	gw.counts = gw.counts or {}
	gw.counts.raids = 0
	local unearned = 0
	for _ = 1, 400 do
		life.queue = {}
		life.flags.hw_reassess_waiting = nil
		HW.awakening(sim, life, cfg)
		if #life.queue > 0 then
			unearned += 1
		end
	end
	check(unearned == 0, "no Gate record, no re-assessment (400 years tried)", unearned)
	gw.counts.raids = 200
	for _, k in { "strength", "agility", "intelligence", "willpower" } do
		life.stats[k] = 300
	end
	local earned, tries = 0, 400
	for _ = 1, tries do
		life.queue = {}
		life.flags.hw_reassess_waiting = nil
		life.form = "hunter_d"
		HW.awakening(sim, life, cfg)
		if #life.queue > 0 then
			earned += 1
		end
	end
	check(earned == tries, string.format("earned, C comes for sure (%d of %d)", earned, tries))
	earned = 0
	for _ = 1, tries do
		life.queue = {}
		life.flags.hw_reassess_waiting = nil
		life.form = "hunter_b"
		HW.awakening(sim, life, cfg)
		if #life.queue > 0 then
			earned += 1
		end
	end
	check(earned > 0 and earned < tries * 0.2, string.format("and A rarely (%d of %d years)", earned, tries))
	life.form = "hunter_d"
	-- in the city, after a Gate: the sure ones only
	life.queue, life.flags.hw_reassess_waiting = {}, nil
	check(HW.reassess(sim, life, cfg) == "aw_reassess_C" and life.queue[1] == "aw_reassess_C", "and it comes as soon as it's earned")
	life.form, life.queue, life.flags.hw_reassess_waiting = "hunter_b", {}, nil
	check(HW.reassess(sim, life, cfg) == nil, "A never comes with the Gate itself")
	life.form = "hunter_d"
	-- one rank on record: turning it down keeps the rank
	life.queue = {}
	life.flags.hw_reassess_waiting = nil
	local id = nil
	for _ = 1, 400 do
		HW.awakening(sim, life, cfg)
		id = life.queue[1]
		if id then
			break
		end
		life.flags.hw_reassess_waiting = nil
	end
	check(id ~= nil and string.sub(id, 1, 12) == "aw_reassess_", "a re-assessment card is dealt", id)
	if id then
		answer(life, id, #sim.eventsById[id].choices)
		check(life.form == "hunter_d" and not life.flags.hw_reassess_waiting, "turning it down keeps the old rank (one rank on record)")
		-- (and nobody asks again after the very next Gate: some Gates later, and the goal says how many)
		if life.flags.hw_letter_later then
			life.queue, life.pending = {}, nil
			local counts, came = HW.state(life).counts, 0
			local first = HW.reassessNeed(sim, life, cfg)
			for gate = 1, 6 do
				counts.raids = (counts.raids or 0) + 1
				counts.won = if counts.won then counts.won + 1 else nil
				if HW.reassess(sim, life, cfg) then
					came = gate
					break
				end
			end
			check(came >= 3 and came <= 4, "turned down, the letter comes again three or four Gates later", came)
			check(first and first.of > first.raids, "and until then the goal says how many Gates that is")
			check(not life.flags.hw_letter_later and HW.state(life).letterAt == nil, "and nothing of it stays")
		end
	end
	-- the old second awakening: keeping the old licence keeps the old rank too
	local old = sim.eventsById.aw_reawaken_B
	check(old ~= nil and old.choices[2].result.form == nil, "the old second awakening's \"keep your old rank\" no longer changes the rank behind the license")
	check(aw.reawaken == 0, "and no rank goes up by chance any more")
end

-- ── 6. the limit break ──
do
	local life = child(55555)
	life.form = "hunter_s"
	life.flags.aw_done, life.flags.awakened = true, true
	local normal = Body.normalCap(sim, life, "strength")
	local cap = sim:statCap(life, "strength")
	check(cap > normal and cap >= 999, string.format("an S-rank's stats go past the normal cap (%d -> %d)", normal, cap))
	local a = child(55556)
	a.form = "hunter_a"
	check(sim:statCap(a, "strength") == Body.normalCap(sim, a, "strength"), "an A-rank's don't")
	life.stats.strength = normal + 5
	life.queue = {}
	HW.awakening(sim, life, cfg)
	check(life.flags.limit_broken == true and table.find(life.queue, "rd_limit_break") ~= nil, "a stat past it is noticed: LIMIT BREAK (a card, a title, a collection slot)")
end

if failures > 0 then
	print(string.format("rankday_check: %d failed", failures))
	process.exit(1)
end
print("rankday_check: all held")
