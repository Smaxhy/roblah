--[[
	THE LIFE'S LOOPS (Games/BitLeveling/LifeLoops.luau, Events/Loop_*.luau): home, work, money,
	body, a name and trouble, as something to play every year.
		lune run tests/life_loops_check [lives a kind]
	1. THE CARDS: short, whole words, two answers or more, each answer moves something, no answer
	   is simply the best one, nothing that hurts before 13
	2. AN OLD SAVE: a life in progress gets sensible bars, and keeps its money, its job, its post
	3. DOING NOTHING IS FINE: a player who only presses the year button has a home, a job's pay,
	   no debt, and no bar below the floor; one who puts nothing first loses nothing by it
	4. THE YEARS: grown lives have something worth deciding nearly every year, one loop card a
	   year at most, none twice, promotions are asked for, and lives aren't made of one loop
	5. MONEY: loans are paid back and end, what's invested comes back, habits never make debt
	6. BOTH HALVES: what a life lends to a fight is one small thing; a year of hunting costs home
	   a little and is won back
	7. WHAT THE SCREEN IS TOLD: words, arrows and chips, two bars at most, plain data that saves
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local api = pack.lifeLoops
local LL = Loader.require(ctx.root.Games.BitLeveling.LifeLoops)
local N = tonumber(process.args[1]) or 3
local META = api.META

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	if ok then
		print("  ok   " .. msg)
	else
		fails += 1
		print("  FAIL " .. msg .. (if detail ~= nil then "  <- " .. tostring(detail) else ""))
	end
end
local function first(list: { any }): any
	return list[1]
end

-- ── 1 ──
print("1. the cards")
do
	local long, few, idle, best, hurts, bare, dash = {}, {}, {}, {}, {}, {}, {}
	local n = 0
	for id, m in META do
		local e = sim.eventsById[id]
		if not e then
			table.insert(bare, id .. " isn't in the game")
			continue
		end
		n += 1
		if #e.text > 300 or #e.title > 40 then
			table.insert(long, id .. " " .. #e.text)
		end
		if #e.choices < 2 then
			table.insert(few, id)
		end
		for token in string.gmatch(e.text .. e.title, "{(%w+)}") do
			if string.sub(token, 1, 2) == "ll" and not LL.TOKENS[token] then
				table.insert(bare, id .. " {" .. token .. "}")
			end
		end
		local all: { any } = {}
		for _, c in e.choices do
			if #c.label > 48 then
				table.insert(long, id .. " '" .. c.label .. "'")
			end
			for _, r in { c.result or false, c.win or false, c.lose or false } do
				if type(r) ~= "table" then
					continue
				end
				if #(r.log or "") > 220 then
					table.insert(long, id .. " log " .. #r.log)
				end
				-- what goes up and what goes down
				local up, down, moves = 0, 0, 0
				for k, v in r do
					if k == "loop" then
						for bar, x in v do
							moves += 1
							if type(x) == "number" then
								if bar == "raise" or bar == "odds" then
									up += x * 30
								elseif (x > 0) == (bar ~= "trouble") then
									up += math.abs(x)
								else
									down += math.abs(x)
								end
							elseif x == "review" then
								up += 8
							elseif x == "stepaside" or x == "quit" then
								down += 4
							end
						end
					elseif type(v) == "number" and k ~= "log" then
						moves += 1
						if v > 0 then
							up += 3
						else
							down += 3
						end
						if k == "vitality" and v < 0 and (m.when.age and m.when.age[1] < 13) and v < -2 then
							table.insert(hurts, id)
						end
					elseif type(v) == "table" then
						moves += 1
						if k == "relationBond" then
							if v.amount > 0 then
								up += 3
							else
								down += 3
							end
						end
					end
				end
				if moves == 0 then
					table.insert(idle, id .. " '" .. c.label .. "'")
				end
				table.insert(all, { up = up, down = down, req = c.requires ~= nil })
			end
		end
		-- every answer all gain and one of them far the biggest: there'd be nothing to decide
		table.sort(all, function(a, b)
			return a.up - a.down > b.up - b.down
		end)
		if #all >= 2 and all[1].down == 0 and not all[1].req and all[1].up - all[1].down > 3 * math.max(3, all[2].up - all[2].down) then
			table.insert(best, id)
		end
	end
	check(n >= 60, n .. " cards")
	check(#long == 0, "short enough to read", first(long))
	check(#few == 0, "two answers or more", first(few))
	check(#bare == 0, "every word can be filled in", first(bare))
	check(#idle == 0, "every answer does something", first(idle))
	check(#best == 0, "no answer is simply the best one", table.concat(best, " "))
	check(#hurts == 0, "nothing hurts before 13", first(hurts))
end

-- plays a life: `how` "press" = the first answer, and the year button, and nothing else
-- (a licence is somebody's own choice: the one who only presses the year button hasn't made it)
local function licence(life: any, i: number): boolean
	local e = sim.eventsById[life.pending]
	local c = e and e.choices and e.choices[i]
	for _, r in { c and c.result or false, c and c.win or false, c and c.lose or false } do
		if type(r) == "table" and r.setFlags and table.find(r.setFlags, "licensed") then
			return true
		end
	end
	return false
end
local function press(life: any, to: number, each: ((life: any) -> ())?)
	local guard = 0
	while life.alive and life.age < to and guard < 900 do
		guard += 1
		if life.pending then
			local v = sim:view(life)
			local n = nil
			for _, c in v.pending.choices do
				-- (somebody who presses the first button that isn't a fight)
				if c.enabled and not c.clash and n == nil and not licence(life, c.index) then
					n = c.index
				end
			end
			if n == nil then
				for _, c in v.pending.choices do
					if c.enabled then
						n = n or c.index
					end
				end
			end
			if not n or not sim:choose(life, n) then
				life.pending = nil
			end
			if life.battle then
				Loader.finishBattle(sim, life)
			end
			if life.run then
				Loader.finishRun(sim, life)
			end
			life.duel = nil
		else
			if life.stats.vitality < 40 then
				life.stats.vitality = 40
			end
			Loader.ageUp(sim, life)
			if each and life.alive then
				each(life)
			end
		end
	end
end
local function spare(life: any, mult: number): number
	return sim:livingCost(life) * mult
end

-- ── 2 ──
print("2. an old save")
do
	local bad = {}
	local seen = 0
	for i = 1, 16 do
		if seen >= 6 then
			break
		end
		local life = V.startLife(ctx, V.newProfile("Yoon"), 300 + i * 11, {})
		press(life, 18 + (i % 8) * 4)
		if not life.alive then
			continue
		end
		if i % 2 == 0 and not life.career then
			sim:setCareer(life, "office", {})
			life.career.rank = 4
		end
		life.pending, life.queue = nil, {}
		for k = #life.scheduled, 1, -1 do
			if META[life.scheduled[k].event] then
				table.remove(life.scheduled, k)
			end
		end
		local money, job, rank = life.money, life.career and life.career.id, life.career and life.career.rank
		local wage = if life.career then sim:salaryOf(life) else 0
		-- (the way it sat in the store before there were loops)
		life.loops = nil
		local old = serde.decode("json", serde.encode("json", { relations = life.relations, money = life.money }))
		check(old ~= nil and sim:view(life).loops == nil, "life " .. i .. " opens without its loops and shows nothing broken")
		local cost = sim:livingCost(life)
		local L = api.join(sim, life)
		seen += 1
		for _, key in { "home", "work", "body" } do
			if L.bar[key] < 45 or L.bar[key] > 90 then
				table.insert(bad, string.format("life %d %s starts at %d", i, key, L.bar[key]))
			end
		end
		if life.money ~= money or (life.career and life.career.id) ~= job or (life.career and life.career.rank) ~= rank or (if life.career then sim:salaryOf(life) else 0) ~= wage then
			table.insert(bad, "life " .. i .. " lost money, a job or a post")
		end
		if sim:livingCost(life) > cost then
			table.insert(bad, "life " .. i .. " started costing more")
		end
		Loader.ageUp(sim, life)
		if life.alive and rank and life.career and life.career.rank < rank then
			table.insert(bad, "life " .. i .. " was moved down")
		end
	end
	check(seen >= 4 and #bad == 0, seen .. " lives in progress keep what they have and start with sensible bars", first(bad))
end

-- ── 3 ──
print("3. doing nothing is fine")
do
	local low, broke, jobs, posts, lives, working = {}, {}, 0, 0, 0, 0
	for i = 1, 4 * N do
		local life = V.startLife(ctx, V.newProfile("Yoon"), 700 + i * 17, {})
		local short = 0
		press(life, 60, function(l)
			local L = l.loops
			if l.age == 17 and l.career == nil then
				sim:setCareer(l, if i % 2 == 0 then "shop" else "office", {}) -- (somebody who took a job once)
			end
			if l.age >= 16 and l.money < -40 then
				short += 1
			end
			if L and L.first == nil and L.last.any == nil then
				for _, key in { "home", "work", "body" } do
					if L.bar[key] < 15 then
						table.insert(low, string.format("life %d at %d: %s %d", i, l.age, key, L.bar[key]))
					end
				end
			end
		end)
		if life.age >= 40 then
			lives += 1
			if short > 8 then
				table.insert(broke, string.format("life %d was far in debt for %d years", i, short))
			end
			if (life.peakRank or 0) > 0 then
				jobs += 1
				posts += life.peakRank
			end
			working += if life.career then 1 else 0
		end
	end
	check(lives >= 2, lives .. " lives got old")
	check(#low == 0, "no bar falls through the floor", first(low))
	check(#broke <= math.floor(lives / 4), "nobody lives in debt by standing still", first(broke))
	check(jobs > 0 and posts / jobs >= 2, string.format("and they still get on at work (top post %.1f on average, %d of %d working at the end)", posts / math.max(1, jobs), working, lives))

	-- the drift alone, twenty years of it
	local life = sim:newLife({ seed = 4141 })
	life.age = 25
	sim:setCareer(life, "office", {})
	local L = api.join(sim, life)
	L.bar.home, L.bar.work, L.bar.body = 80, 80, 80
	local steps = 0
	for _ = 1, 30 do
		life.age += 1
		local was = table.clone(L.bar)
		life.actUsed, life.scheduled, life.queue = {}, {}, {}
		api.year(sim, life, { entries = {} })
		for _, k in { "home", "work", "body" } do
			steps = math.max(steps, was[k] - L.bar[k])
		end
	end
	check(L.bar.home >= LL.FLOOR and L.bar.work >= LL.FLOOR and L.bar.body >= LL.FLOOR, string.format("thirty years untended stops at the floor (home %d, work %d, body %d)", L.bar.home, L.bar.work, L.bar.body))
	check(steps <= 4, "and never more than a little a year (" .. steps .. ")")
	L.bar.home = 5
	local years = 0
	api.choose(sim, life, "home")
	while L.bar.home < 50 and years < 40 do
		years += 1
		life.age += 1
		life.scheduled, life.queue = {}, {}
		api.year(sim, life, { entries = {} })
	end
	check(years <= 9, "home, all but lost, is won back in " .. years .. " years of putting it first")
end

-- ── 4, 5, 7: whole lives ──
print("4. the years")
local weights = pack.hunterWorld.awakening.rankDay.weights
local stock = table.clone(weights)
local LET = { "e", "d", "c", "b", "a", "s" }
local BARE, MANY, WIDE, CHIPS, TWICE, YOUNG = {}, {}, {}, {}, {}, {}
local chipsSeen = 0
local view = sim.cardView
sim.cardView = function(self: any, life: any)
	local v = view(self, life)
	if v.pending and META[life.pending] then
		local shown = v.pending.title .. "|" .. v.pending.text
		for _, c in v.pending.choices do
			shown ..= "|" .. c.label
			if #(c.gains or {}) == 0 and c.enabled and not v.pending.play then -- (a card you play: these are the places to look, not answers)
				table.insert(CHIPS, life.pending .. " '" .. c.label .. "'")
			end
			for _, g in c.gains or {} do
				if g.key == "loop" then
					chipsSeen += 1
					if type(g.text) ~= "string" or #g.text > 34 or string.find(g.text, "%%") or type(g.arrow) ~= "number" then
						table.insert(CHIPS, life.pending .. " chip " .. tostring(g.text))
					end
				end
			end
		end
		if string.find(shown, "{", 1, true) then
			table.insert(BARE, life.pending .. ": " .. shown)
		end
	end
	return v
end
local homes = 0
local homeYear = api.homeYear
api.homeYear = function(self: any, life: any, ...)
	local had = life.flags.has_partner
	homeYear(self, life, ...)
	local p = api.partner(life)
	if p then
		if not had or p.partnerSince == life.age - 1 then
			homes += 1
		end
		if life.age < 22 or (p.age or 0) < 21 then
			table.insert(YOUNG, "at " .. life.age .. " with " .. tostring(p.age))
		end
	end
end
local choose = sim.choose
local rec: any = nil
sim.choose = function(self: any, life: any, i: number, a: any)
	local id = life.pending
	local r, e = choose(self, life, i, a)
	-- (looking round a room in a card you play is an answer to the engine too, and the card is still there after it:
	-- a card is counted once, when it's over)
	if r and rec and id and life.pending ~= id then
		local m = META[id]
		if m then
			table.insert(rec.loop, { id = id, loop = m.loop, age = life.age })
			if rec.seen[id] then
				table.insert(TWICE, id)
			end
			rec.seen[id] = true
			rec.big[life.age] = true
		elseif sim.eventsById[id] and #sim.eventsById[id].choices > 1 then
			for _, c in sim.eventsById[id].choices do
				for _, x in { c.result or false, c.win or false } do
					if type(x) == "table" and (x.setFlags or x.schedule or x.remember or x.trigger or x.career or x.addRelation or x.person) then
						rec.big[life.age] = true
					end
				end
			end
		end
	end
	return r, e
end
do
	local grown, thin, count = 0, 0, {}
	local reviews, posts = 0, 0
	local turned, turns, ends, olds = 0, 0, 0, 0
	-- (every other life would like somebody to share it with, and says so when it's asked: a home
	-- is a choice, so a coin tossed for it proves nothing either way)
	local wants, shared, alone = false, 0, 0
	ctx.pick = function(_life: any, ev: any, opts: any): any
		if wants and ev and (string.sub(ev.id, 1, 8) == "llh_meet" or string.sub(ev.id, 1, 9) == "llh_match") then
			for _, c in opts do
				if c.index == 1 then
					return c
				end
			end
		end
		return nil
	end
	local saved = {}
	local function number(x: any, path: string)
		if type(x) == "function" or type(x) == "userdata" or type(x) == "thread" then
			table.insert(saved, path)
		elseif type(x) == "table" then
			for k, y in x do
				number(y, path .. "." .. tostring(k))
			end
		end
	end
	for _, kind in { "civ", "e", "b" } do
		for i = 1, N do
			for j = 1, 6 do
				weights[j] = if kind == "civ" then stock[j] else (if LET[j] == kind then 1 else 0)
			end
			rec = { loop = {}, seen = {}, big = {} }
			wants = i % 2 == 1
			local homesWere = homes
			local life = V.startLife(ctx, V.newProfile("Yoon"), 900 + i * 31 + #kind * 7, {})
			V.playLife(ctx, life, 40 + i, { maxAge = if kind == "civ" then 82 else 62, people = true })
			if wants and life.age >= 45 then
				if homes > homesWere then
					shared += 1
				else
					alone += 1
				end
			end
			if life.age >= 44 then
				turned += 1
				turns += if life.flags.ll_turned_35 then 1 else 0
			end
			if life.age > 66 then
				ends += if #api.turnLines(life, 2) > 0 and api.turnLines(life, 2)[1] ~= "" then 1 else 0
				olds += 1
			end
			for age = 22, life.age - 1 do
				grown += 1
				if not rec.big[age] then
					thin += 1
				end
			end
			local per = {}
			for _, x in rec.loop do
				count[x.loop] = (count[x.loop] or 0) + 1
				per[x.age] = (per[x.age] or 0) + 1
				reviews += if x.loop == "review" then 1 else 0
				if per[x.age] > 2 then
					table.insert(MANY, kind .. " at " .. x.age)
				end
			end
			posts = math.max(posts, life.peakRank or 0)
			local v = sim:view(life).loops
			number(v, "view")
			number(life.loops, "life")
			if not pcall(serde.encode, "json", life.loops) then
				table.insert(saved, "doesn't save")
			end
			if v and #v.show > 2 then
				table.insert(WIDE, #v.show)
			end
			if v and life.age >= 18 and (#v.bars < 2 or #v.options ~= 6) then
				table.insert(WIDE, "bars " .. #v.bars .. " options " .. #v.options)
			end
			for _, b in (v and v.bars) or {} do
				if type(b.word) ~= "string" or type(b.line) ~= "string" or b.value < 0 or b.value > 100 then
					table.insert(WIDE, b.key)
				end
			end
			rec = nil
		end
	end
	for j = 1, 6 do
		weights[j] = stock[j]
	end
	check(grown > 60 and thin / grown <= 0.12, string.format("%d of %d grown years had nothing worth deciding (at most 12%%)", thin, grown))
	check(#MANY == 0, "one loop card a year, two when a post opens", first(MANY))
	check(#TWICE == 0, "none comes twice", first(TWICE))
	check(reviews >= N, reviews .. " promotions were asked for")
	check((count.work or 0) > 0 and (count.money or 0) > 0, string.format("work %d, money %d, home %d", count.work or 0, count.money or 0, count.home or 0))
	-- (a name is a Hunter's who is out there a lot, and nobody here goes into Gates: asked by itself)
	do
		local life = V.startLife(ctx, V.newProfile("Yoon"), 977, {})
		V.playLife(ctx, life, 44, { maxAge = 34, people = true })
		life.loops.bar.name, life.loops.last.name = 45, life.age - 12
		local wanted, fits = false, 0
		for _, x in api.wants(sim, life) do
			wanted = wanted or x.loop == "name"
		end
		for id, m in META do
			if m.loop == "name" and api.fits(sim, life, id) then
				fits += 1
			end
		end
		check(wanted and fits >= 3, string.format("somebody the city knows gets its cards about that (%d fit at %d)", fits, life.age))
	end
	check((count.home or 0) > N and (count.body or 0) + (count.friends or 0) > 0 and (count.old or 0) > 0 and (N < 3 or ((count.trouble or 0) > 0)), string.format("body %d, friends %d, name %d, trouble %d, old age %d", count.body or 0, count.friends or 0, count.name or 0, count.trouble or 0, count.old or 0))
	check(turned > 0 and turns == turned, string.format("%d of %d lives past 44 had had their turn at 35", turns, turned))
	check(ends == olds, string.format("%d of %d old lives are told by what they chose", ends, olds))
	ctx.pick = nil
	check(#YOUNG == 0 and (shared > 0 or shared + alone < 2) and alone <= math.max(1, math.floor(shared / 3)), string.format("%d of the %d lives that wanted a home with somebody had one by 45 (%d homes in all), grown people every one", shared, shared + alone, homes), first(YOUNG))
	check(#BARE == 0, "no card shows a bare word", first(BARE))
	check(#CHIPS == 0 and chipsSeen > 50, chipsSeen .. " chips say what a choice moves, in words", first(CHIPS))
	check(#WIDE == 0, "the screen is told of two bars at most, in words", first(WIDE))
	check(#saved == 0, "what's kept and what's sent is plain data", first(saved))
end

-- ── 5 ──
print("5. money")
do
	local life = sim:newLife({ seed = 5151 })
	life.age = 30
	sim:setCareer(life, "office", {})
	life.money = 100
	local L = api.join(sim, life)
	api.ACTS.borrow(sim, life, { entries = {} }, {}, "2")
	check(life.money > 100 and L.debt > life.money - 100, "a loan is money now, and more than that to pay back")
	local owed, years = L.debt, 0
	local paid = 0
	while L.debt > 0 and years < 40 do
		years += 1
		paid += api.repay(L.debt)
		life.age += 1
		life.scheduled, life.queue = {}, {}
		api.year(sim, life, { entries = {} })
	end
	check(years < 30 and paid < owed * 1.5, string.format("it ends by itself (%d owed, %d paid, %d years)", owed, paid, years))
	life.stats.charisma = 80
	local before = life.money
	local put = LL.sum(life, 2)
	api.ACTS.invest(sim, life, { entries = {} }, {}, "stall", "2")
	for _ = 1, 3 do
		life.age += 1
		life.scheduled, life.queue = {}, {}
		api.year(sim, life, { entries = {} })
	end
	check(life.money - before > put and #L.bets == 0, "what was put away comes back in three years, with more")
	-- habits: never more than what's left over
	local bad = nil
	for _, habit in { "careful", "normal", "big" } do
		for _, money in { -50, 0, 5, 5000 } do
			L.habits, life.money = habit, money
			for _, c in api.costs(sim, life) do
				if c.key == "habits" and (c.n > math.max(0, money) or c.n > math.max(0, sim:salaryOf(life) - sim:rentOf(life))) then
					bad = habit .. " at " .. money
				end
			end
		end
	end
	check(bad == nil, "habits never put anyone in debt", bad)
end

-- ── 6 ──
print("6. both halves")
do
	local bad = nil
	for id in pack.careers do
		if id == "order" or type(pack.careers[id]) ~= "table" or not pack.careers[id].ranks then
			continue
		end
		for _, home in { 40, 90 } do
			local life = { relations = { { kind = "mother", alive = true, bond = 60 } }, career = { id = id, rank = 1 }, loops = { bar = { home = home, work = 60, body = 50, name = 0, trouble = 0 } } }
			local e = api.edge(life)
			local n = 0
			for k, x in e or {} do
				n += 1
				-- (a builder's or an officer's trade gives what home gives, steadier under a blow: both
				-- count, so there it's the two small things together)
				if type(x) ~= "number" or x > (if home == 90 and k == "guardPts" then 0.05 + 0.04 + 1e-6 else 0.06) then
					bad = id
				end
			end
			-- (home and the trade both count: one each, never more)
			if n > 2 or (home == 40 and n > 1) or (home == 90 and n < 1) then
				bad = id .. " " .. n
			end
		end
	end
	check(bad == nil, "one small thing from home, one from the trade, never more", bad)
	local life = sim:newLife({ seed = 6161 })
	life.age = 27
	local L = api.join(sim, life)
	L.bar.home = 70
	life.flags.licensed = true
	life.gw = life.gw or {}
	life.gw.history = life.gw.history or {}
	local hn = L.hn
	for y = 1, 6 do
		life.age += 1
		for _ = 1, 8 do
			hn += 1
			table.insert(life.gw.history, { hn = hn, won = true, role = "joined", kind = "clean" })
		end
		life.scheduled, life.queue = {}, {}
		api.year(sim, life, { entries = {} })
	end
	check(L.bar.home >= LL.FLOOR and L.bar.home < 70, "six years of eight Gates a year leave home at " .. L.bar.home .. ", never below the floor")
	check(L.bar.name >= 15, "and make a name (" .. L.bar.name .. ")")
end

do
	-- the walked city and the Gates hear about the life
	local life = sim:newLife({ seed = 6262 })
	life.age = 31
	local L = api.join(sim, life)
	api.ACTS.meet(sim, life, { entries = {} })
	api.ACTS.movein(sim, life, { entries = {} })
	api.ACTS.child(sim, life, { entries = {} }, {}, "6")
	local folk = api.homePeople(life)
	check(#folk == 2, "a partner and a child are in when you come home", #folk)
	local home = L.bar.home
	local a, b = api.homeTalk(sim, life, folk[1].id), api.homeTalk(sim, life, folk[1].id)
	check(type(a) == "string" and string.find(a, "Closer") and not string.find(b or "", "Closer") and L.bar.home == home + 2, "the first word of a year brings you closer, the second is only a word")
	L.debt, life.money = 100, 500
	local r = { entries = {} }
	local loan, word = api.afterGate(sim, life, true, r, 200)
	check(loan and loan.n == 20 and loan.left == 80 and type(word) == "string", "the results plate gets what the bank took and what's left, and the word from home is its own")
	check(L.debt == 80 and life.money == 480 and #r.entries == 2, "a Gate's pay: the bank's tenth, coin for coin, and somebody waited up")
	r = { entries = {} }
	api.afterGate(sim, life, true, r, 0)
	check(#r.entries == 0 and L.debt == 80, "a Gate that pays nothing costs nothing, and nobody says it twice in a year")
	L.bar.body, life.age = 20, 32
	api.afterGate(sim, life, false, r, 0)
	local worst = true
	for _, e in r.entries do
		worst = worst and not (e.deltas and next(e.deltas))
	end
	check(#r.entries == 1 and worst, "worn out is a word on the way home, and nothing is taken")
	local ok1, e1 = sim:doActivity(life, "ll_pay")
	check(ok1 ~= nil and L.debt == 0 and life.money == 400, "the bank can be paid any time", e1)
	check(sim:doActivity(life, "ll_pay") == nil, "and not twice")
	for _, bond in { 20, 60, 90 } do
		for _, age in { 4, 8, 12, 15, 19, 30 } do
			for _, kind in { "partner", "child", "mother" } do
				local line = api.homeLine(life, { id = 9, first = "Mina", kind = kind, bond = bond, age = age, dream = "hunter" })
				if type(line) ~= "string" or #line > 110 or string.find(line, "{", 1, true) then
					check(false, "a line at home", kind .. " " .. tostring(line))
				end
			end
		end
	end
end

-- ── 7 ──
print("7. who lives there")
do
	local life = sim:newLife({ seed = 7171 })
	life.age = 17
	api.join(sim, life)
	local before = #life.relations
	api.ACTS.meet(sim, life, { entries = {} })
	check(#life.relations == before, "nobody under age meets anybody")
	life.age = 30
	api.ACTS.meet(sim, life, { entries = {} })
	api.ACTS.movein(sim, life, { entries = {} })
	local p = api.partner(life)
	check(p ~= nil and p.age >= 21 and p.wants ~= nil, "a partner has a name, an age and something they'd like")
	-- thirty years of nothing: it cools, and it never ends by itself
	life.loops.first = "work"
	for _ = 1, 30 do
		life.age += 1
		api.homeYear(sim, life, 6, 1)
	end
	check(api.partner(life) == p and p.bond >= 38, "thirty years of not looking up doesn't end it (" .. p.bond .. ")")
	api.ACTS.marry(sim, life, { entries = {} })
	check(p.married == true, "and they can marry at sixty")
	api.ACTS.child(sim, life, { entries = {} }, {}, "4")
	local kid = first(api.kids(life))
	for _ = 1, 3 do
		api.apply(sim, life, nil, { loop = { kid = 6, kidTrait = "brave", kidDream = "hunter" } }, { entries = {} })
	end
	kid.age = 19
	local plain = sim:newLifeFromHeir(life, kid.id, 99)
	local marks = kid.marks
	kid.marks = nil
	local without = sim:newLifeFromHeir(life, kid.id, 99)
	kid.marks = marks
	check(plain.stats.willpower > without.stats.willpower, string.format("a child told to be brave starts braver (%d, not %d)", plain.stats.willpower, without.stats.willpower))
	local parent = nil
	for _, r in plain.relations do
		parent = if r.kind == "parent" then r else parent
	end
	check(parent ~= nil and parent.first == p.first, "and the one who's left is still their parent")
	api.ACTS.part(sim, life, { entries = {} })
	check(api.partner(life) == nil and p.kind == "friend" and not life.flags.married, "whoever leaves stays a friend")
	-- (the ones from before there was a place to write it down)
	local old = sim:newLife({ seed = 7272 })
	old.age = 33
	local r = sim:addRelation(old, { kind = "acquaintance", bond = 70, age = { 30, 34 } })
	old.flags.partnered = true
	api.join(sim, old)
	check(api.partner(old) == r, "a household from an old save is still a household")
end

print("")
print(if fails == 0 then "LIFE LOOPS: ALL PASS" else "LIFE LOOPS: " .. fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
