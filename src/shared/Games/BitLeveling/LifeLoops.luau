--[[
	THE LIFE'S LOOPS (BitLeveling, ORIGINAL GAME CONTENT): pack.lifeLoops. The side of a life that
	has no monster in it, as something to play every year: home, work (school before 18), money,
	body, a name people know, and trouble.

	BARS (life.loops.bar, 0 to 100) move a little each year and by what is chosen. Nobody has to
	look after them: left alone they settle at FLOOR and stay, and every one of them can be won
	back. Only choices take a bar lower.

	WHAT COMES FIRST (life.loops.first): one of home, work, money, body, friends, craft, or
	nothing. It stays until it is changed (activities ll_first_<key>, free, any time). What comes
	first rises; the others are looked after a little less.

	ONE CARD A YEAR at most, about the bar that needs it most (LL.matter; the cards are
	Events/Loop_*.luau, written with LifeLoopsKit). It takes a place in the year that a chance
	card had: LifeStory's director still says how many cards a year holds.

	MONEY IN THE LIFE'S OWN SIZE: a card says means = -1 and the life pays about a third of a
	year's money, whether it keeps a shop or closes S-rank Gates (LL.sum).

	WORK: a promotion is no longer something that happens to you. When a post opens there's a
	review card, somebody else wants it too (life.loops.mate), and the odds are how the work
	bar stands, the job's stat, and what was put first (LL.odds). A post already held is kept.

	BOTH HALVES: LL.edge(life) is what a life outside lends to a fight, one small thing at a time
	(server/HunterLive/Power adds it under its own caps).

	State is plain data on the life (life.loops), saved with it. A life from before this file gets
	bars from what it already has (LL.join). tests/life_loops_check.luau.
]]

local Root = script.Parent.Parent.Parent
local Engine = Root:WaitForChild("Engine")
local Rng = require(Engine:WaitForChild("Rng"))
local Money = require(Engine:WaitForChild("Money"))
local K = require(script.Parent:WaitForChild("LifeLoopsKit"))
local LifeHome = require(script.Parent:WaitForChild("LifeHome"))

local LL = {}

LL.KEYS = { "home", "work", "money", "body", "name", "trouble" }
LL.CHILD = 7 -- (years between two of these before twelve: a childhood has one)
LL.FLOOR = 38 -- (as far as a bar slides by itself)
LL.LEAST = 16 -- (as far as answers can take it)
LL.LOW = 30 -- (about to break: the year's card is about it)
LL.TOKENS = {
	llMate = 1, llBoss = 1, llNext = 1, llJob = 1, llPost = 1, llOdds = 1, llWho = 1, llKid = 1, llKidAge = 1, llDream = 1, llKin = 1, llPal = 1, llParent = 1, llTold = 1,
	llM1 = 1, llM2 = 1, llM3 = 1, llM5 = 1, llHalf = 1, llDebt = 1, llMarks = 1, llBet = 1,
}

local FIRST = { "home", "work", "money", "body", "friends", "craft" }
LL.FIRST = FIRST
local PLAN = {
	home = { name = "Home", gives = "Closer to the people at home", slips = "Everything else waits a little", line = "You're back in time for supper." },
	work = { name = "Work", gives = "The next post comes easier", slips = "They keep you a plate at home", line = "First in, last out." },
	school = { name = "School", gives = "Better marks", slips = "Less time for everything else", line = "Your books go everywhere with you." },
	money = { name = "Money", gives = "Extra money every year", slips = "It wears you down a little", line = "You take the extra shifts." },
	body = { name = "Body", gives = "Stronger, and you heal", slips = "The early nights cost you evenings", line = "You sleep, you eat, you run." },
	friends = { name = "Friends", gives = "Closer to your friends", slips = "Work notices", line = "Somebody's always at your door." },
	craft = { name = "Practice", gives = "You get better at what you do best", slips = "Home sees less of you", line = "One more hour, then one more." },
}
LL.PLAN = PLAN

LL.GROUPS = {
	desk = { "office", "assoc_staff", "researcher", "reporter" },
	hands = { "construction", "collection_crew" },
	care = { "paramedic", "police" },
	till = { "shop" },
	hunt = { "collection_crew", "freelance_hunter", "guild_hunter", "elite_guild", "assoc_surveillance" },
}
-- years in a post before the next one opens
LL.POST_YEARS = { 2, 3, 4, 5, 6, 6 }
LL.HABITS = { careful = 0, normal = 0.2, big = 0.45 }

-- what money can be put into: how long it is away, and what brings it back. What comes back is
-- never a throw of the dice: it's how it was chosen and how the life was lived since.
LL.BETS = {
	stall = { name = "The food stall", years = 3, back = 1.6, poor = 0.7, by = "charisma" },
	flat = { name = "A share of a flat", years = 6, back = 1.7, poor = 1.1, by = "intelligence" },
	friend = { name = "A friend's idea", years = 4, back = 2, poor = 0.4, by = "friends" },
	shares = { name = "Shares in a wall company", years = 4, back = 1.5, poor = 0.6, by = "intelligence" },
	course = { name = "Evening classes", years = 2, back = 0, poor = 0, by = "study" },
	safe = { name = "The savings account", years = 5, back = 1.25, poor = 1.25, by = "none" },
}

local function has(list: { any }, v: any): boolean
	return table.find(list, v) ~= nil
end
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 2147483647
	end
	return h
end
-- its own dice: the life's own fall exactly as they did before
local function dice(life: any, salt: string): any
	return { rng = Rng.seed(hash(tostring(life.id) .. ":" .. tostring(life.age) .. ":" .. salt)) }
end
local function starts(s: any, p: string): boolean
	return type(s) == "string" and string.sub(s, 1, #p) == p
end

function LL.inGroup(id: string?, names: { string }): boolean
	if id == nil then
		return false
	end
	for _, n in names do
		if n == id or n == "any" or (LL.GROUPS[n] and has(LL.GROUPS[n], id)) then
			return true
		end
	end
	return false
end

-- a round, sayable amount
local function nice(n: number): number
	local a = math.abs(n)
	local step = if a < 20 then 1 elseif a < 100 then 5 elseif a < 1000 then 10 ^ math.floor(math.log10(a)) / 2 else 10 ^ math.floor(math.log10(a)) / 10
	return math.floor(n / step + 0.5) * step
end
-- `n` of this life's own size of money, in the pack's unit
function LL.sum(life: any, n: number): number
	local u = life.loops and life.loops.unit or 6
	local v = nice(math.abs(n) * u)
	v = math.max(1, v)
	return if n < 0 then -v else v
end

function LL.install(pack: any): any
	local api: any = { KEYS = LL.KEYS, TOKENS = LL.TOKENS, sum = LL.sum, META = K.META, FIRST = FIRST }
	pack.lifeLoops = api
	local byId: { [string]: any } = {}
	for _, e in pack.events or {} do
		byId[e.id] = e
	end
	local ids = {}
	for id in K.META do
		if byId[id] then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	api.ids = ids

	-- ── the people of the loops ──
	local function person(sim: any, life: any, salt: string): any
		local keep = life.rng
		life.rng = dice(life, salt).rng
		local first, last
		for _ = 1, 10 do
			first, last = sim:randomName(life)
			local taken = first == life.first
			for _, r in life.relations do
				taken = taken or r.first == first
			end
			local L = life.loops
			for _, p in { (L and L.mate) or false, (L and L.boss) or false } do
				taken = taken or (type(p) == "table" and p.first == first)
			end
			if not taken then
				break
			end
		end
		life.rng = keep
		return { first = first, last = last }
	end
	function api.partner(life: any): any
		for _, r in life.relations do
			if r.alive and r.kind == "partner" then
				return r
			end
		end
		return nil
	end
	function api.kids(life: any): { any }
		local out = {}
		for _, r in life.relations do
			if r.alive and r.kind == "child" then
				table.insert(out, r)
			end
		end
		return out
	end
	local function family(life: any): { any }
		local out = {}
		for _, r in life.relations do
			local k = pack.relationKinds[r.kind]
			if r.alive and k and k.family then
				table.insert(out, r)
			end
		end
		return out
	end

	-- ── money ──
	local function salary(sim: any, life: any): number
		return if life.career then sim:salaryOf(life) else 0
	end
	-- what a year costs on top of the rent: habits that grow with the wage, children, the bank
	function api.costs(sim: any, life: any): { any }
		local L = life.loops
		local out = {}
		if type(L) ~= "table" or life.age < (pack.meta.adultAge or 18) then
			return out
		end
		local rent = sim:rentOf(life)
		-- (the first years out of school, there's still your old room)
		if api.atHome(life) and rent >= 2 then
			local help = math.floor(rent * 0.5)
			rent -= help
			table.insert(out, { key = "room", name = "Your old room", n = -help })
		end
		-- (habits are what's left over being spent: nobody goes into debt over them)
		local habits = math.floor(salary(sim, life) * (LL.HABITS[L.habits or "normal"] or 0) + 0.5)
		habits = math.min(habits, math.max(0, math.floor((salary(sim, life) - rent) * 0.6)), math.max(0, life.money))
		if habits > 0 then
			table.insert(out, { key = "habits", name = "Habits", n = habits })
		end
		local small = 0
		for _, k in api.kids(life) do
			-- (a child from before this file never starts costing a player money)
			if k.age < 19 and not k.free then
				small += 1
			end
		end
		if small > 0 then
			table.insert(out, { key = "kids", name = "Children", n = small * math.max(3, math.floor((L.unit or 6) * 0.25 + 0.5)) })
		end
		if (L.debt or 0) > 0 then
			table.insert(out, { key = "bank", name = "The bank", n = api.repay(L.debt) })
		end
		return out
	end
	function api.atHome(life: any): boolean
		if life.age >= 24 or life.home or (life.flags.homeTier or 0) > 0 or api.partner(life) then
			return false
		end
		for _, r in life.relations do
			if r.alive and (r.kind == "mother" or r.kind == "father" or r.kind == "grandparent") then
				return true
			end
		end
		return false
	end
	function api.cost(sim: any, life: any): number
		local n = 0
		for _, c in api.costs(sim, life) do
			n += c.n
		end
		return n
	end
	-- a debt is paid down by a quarter a year
	function api.repay(debt: number): number
		return math.max(1, math.ceil(debt * 0.25))
	end
	local function measure(sim: any, life: any)
		local L = life.loops
		local pay = salary(sim, life)
		local income = math.max(pay, (L.income or 0))
		L.unit = math.max(2, if life.age < 18 then 2 else math.floor(math.max(6, income * 0.33, math.min(life.money, 1e7) * 0.08) + 0.5))
	end

	-- how well known a licence alone makes you: nobody at E and D, everybody at S
	local function rankName(life: any): number
		local rank = if life.age >= 12 and pack.hunterWorld and type(life.form) == "string" and starts(life.form, "hunter_") then table.find({ "e", "d", "c", "b", "a", "s" }, string.sub(life.form, 8)) or 0 else 0
		return if life.flags.licensed and rank >= 3 then (rank - 2) * 12 else 0
	end

	-- ── the state ──
	-- a life in progress gets bars from what it already has
	function api.join(sim: any, life: any): any
		local L = life.loops
		if type(L) == "table" then
			return L
		end
		local bond, n = 0, 0
		for _, r in family(life) do
			bond += r.bond or 50
			n += 1
		end
		local stats = life.stats or {}
		local vital = sim.vital
		local top = sim:maxHealthOf(life)
		local bar = {
			home = math.clamp(if n > 0 then bond / n else 50, 45, 80),
			work = if life.career then math.clamp(48 + 6 * (life.career.rank or 1), 50, 80) else math.clamp(40 + (stats.intelligence or 10) * 0.4, 45, 75),
			body = math.clamp(55 + 35 * math.clamp((stats[vital] or 50) / math.max(1, top), 0, 1), 55, 90),
			name = 0,
			trouble = 0,
		}
		bar.name = rankName(life)
		for k, v in bar do
			bar[k] = math.floor(v + 0.5)
		end
		L = {
			v = 1, bar = bar, was = table.clone(bar), years = {}, last = {}, bets = {}, debt = 0, moods = {},
			-- (somebody who was already living and working keeps every coin they were keeping)
			habits = if life.age >= 18 then "careful" else "normal",
			money = life.money, income = salary(sim, life), hn = 0,
		}
		life.loops = L
		if life.age >= 18 then
			for _, k in api.kids(life) do
				k.free = true
			end
		end
		if life.career then
			L.job = life.career.id
			L.mate = person(sim, life, "mate")
			L.boss = person(sim, life, "boss")
		end
		for _, h in (life.gw and life.gw.history) or {} do
			L.hn = math.max(L.hn, h.hn or 0)
		end
		api.joinHome(sim, life)
		measure(sim, life)
		return L
	end

	function api.move(life: any, key: string, n: number)
		local L = life.loops
		if type(L) == "table" and L.bar[key] then
			-- (one answer never takes home, work or the body all the way down)
			local least = if n < 0 and (key == "home" or key == "work" or key == "body") then math.min(L.bar[key], LL.LEAST) else 0
			L.bar[key] = math.clamp(math.floor(L.bar[key] + n + 0.5), least, 100)
		end
	end

	local function say(sim: any, life: any, report: any, text: string, tone: string?, deltas: any?)
		sim:push(life, report, { kind = if tone then "system" else "log", tone = tone, text = sim:render(life, text), deltas = deltas })
	end

	-- ── what comes first ──
	local function planKey(life: any, key: string): string
		return if key == "work" and life.age < 18 then "school" else key
	end
	function api.choose(sim: any, life: any, key: string): (any, string?)
		if not life.alive then
			return nil, "This life is over."
		end
		local L = api.join(sim, life)
		if key == "pay" then
			local text, paid = api.payBank(sim, life)
			if not paid then
				return nil, text
			end
			local r = { entries = {} }
			say(sim, life, r, text, "good", { money = -paid })
			return r
		end
		if key == "none" then
			L.first = nil
		elseif has(FIRST, key) then
			L.first = key
		else
			return nil, "Pick one of the six."
		end
		L.ask = nil
		local report = { entries = {} }
		local p = L.first and PLAN[planKey(life, L.first)]
		sim:push(life, report, { kind = "log", text = if p then p.name .. " comes first now. " .. p.line else "Nothing in particular comes first. You take the years as they come." })
		return report
	end
	local acts = pack.activities
	for _, key in { "home", "work", "money", "body", "friends", "craft", "none" } do
		local p = PLAN[key]
		table.insert(acts, {
			id = "ll_first_" .. key, category = "social", icon = "act.heart", plan = key, unlisted = true, minAge = 6,
			name = if p then p.name .. " first" else "Nothing first", desc = if p then p.gives .. "." else "Take the years as they come.",
			result = { log = "You decided what comes first." },
		})
	end

	table.insert(acts, {
		id = "ll_pay", category = "work", icon = "act.suitcase", plan = "pay", unlisted = true, minAge = 16, name = "Pay the bank",
		desc = "As much of it as you can.", result = { log = "You paid the bank." },
	})
	-- what you owe, as much of it as there's money for: any time, and it saves next year's interest
	function api.payBank(sim: any, life: any): (string, number?)
		local L = api.join(sim, life)
		if (L.debt or 0) <= 0 then
			return "You don't owe the bank anything.", nil
		end
		local n = math.min(L.debt, math.floor(math.max(0, life.money)))
		if n < 1 then
			return "There's nothing to pay it with yet.", nil
		end
		life.money -= n
		L.debt -= n
		if pack.ways then
			pack.ways.deed(life, "paid")
		end
		return if L.debt <= 0 then "You paid the last of it. The bank sent a calendar." else "You paid " .. Money.say(n) .. ". You still owe " .. Money.say(L.debt) .. ".", n
	end

	-- ── work ──
	-- (Engine/Sim.passive) promotions come by review, not by themselves
	function api.gated(life: any): boolean
		return type(life.loops) == "table"
	end
	function api.postAt(life: any): number?
		local c = life.career
		local def = c and pack.careers[c.id]
		if not c or not def or c.rank >= #def.ranks then
			return nil
		end
		local worked = (c.jobs or 0) >= ((pack.jobs and pack.jobs.perRank) or 2)
		return math.max(1, (LL.POST_YEARS[c.rank] or 6) - (if worked then 1 else 0))
	end
	function api.ready(life: any): boolean
		local at = api.postAt(life)
		return at ~= nil and life.age < 66 and (life.career.rankYears or 0) >= at
	end
	-- how likely the post is yours: how work stands, the job's own stat, the work already done
	function api.odds(sim: any, life: any, extra: number?): number
		local c = life.career
		local def = c and pack.careers[c.id]
		if not def then
			return 0
		end
		local L = life.loops
		local need = (def.promoteAt and def.promoteAt[c.rank]) or 30
		local have = life.stats[def.promoteStat or sim.roles.work] or 0
		local p = 0.5 + (if c.rank == 1 then 0.2 else 0) + (L.bar.work - 50) / 100
			+ math.clamp((have - need) / math.max(20, need), -0.3, 0.25)
			+ (if (c.jobs or 0) >= 2 then 0.1 else 0) + (if L.first == "work" then 0.1 else 0)
			+ 0.15 * (L.passed or 0) + (extra or 0)
		return math.clamp(p, 0.1, 0.95)
	end
	local function oddsWord(p: number): string
		return if p >= 0.7 then "Good chance" elseif p >= 0.4 then "Even chance" else "Long shot"
	end
	api.oddsWord = oddsWord

	local function pay(life: any, n: number): any
		life.money += n
		return { money = n }
	end

	-- things a choice can set going: result.loop.act = "name arg arg"
	local ACTS: any = {}
	api.ACTS = ACTS
	function ACTS.review(sim: any, life: any, report: any, fx: any)
		local L, c = life.loops, life.career
		if not c then
			return
		end
		local p = api.odds(sim, life, fx.odds)
		if Rng.chance(dice(life, "review" .. c.rank), p) then
			local extra = {}
			sim:promote(life, extra)
			c.jobs = 0
			L.passed = 0
			for _, e in extra do
				sim:push(life, report, e)
			end
			say(sim, life, report, "{llMate} shook your hand, and only squeezed it a bit too hard.")
			L.mate = person(sim, life, "mate" .. c.rank)
			api.move(life, "work", -4) -- (a new post, and everything to prove again)
		else
			L.passed = (L.passed or 0) + 1
			c.rankYears = math.max(0, (api.postAt(life) or 2) - 2)
			say(sim, life, report, "{llMate} got it. You stay where you are, and your name's first on the list next time.")
		end
	end
	-- let somebody else have it: they remember
	function ACTS.stepaside(sim: any, life: any, report: any)
		local L, c = life.loops, life.career
		if not c then
			return
		end
		c.rankYears = math.max(0, (api.postAt(life) or 2) - 3)
		L.passed = 0
		if pack.memory and L.mate then
			pack.memory.add(sim, life, { k = "kind", who = L.mate.first, what = "who got the post", where = "work" })
		end
		L.mate = person(sim, life, "mateb" .. c.rank)
	end
	function ACTS.quit(sim: any, life: any, report: any)
		local extra = {}
		sim:quitCareer(life, extra)
		for _, e in extra do
			sim:push(life, report, e)
		end
	end
	function ACTS.join(sim: any, life: any, report: any, _fx: any, id: string, rank: string?)
		if not pack.careers[id] then
			return
		end
		local extra = {}
		sim:setCareer(life, id, extra)
		if life.career and life.career.id == id and rank then
			life.career.rank = math.clamp(tonumber(rank) or 1, 1, #pack.careers[id].ranks)
			life.peakRank = math.max(life.peakRank or 0, life.career.rank)
		end
		for _, e in extra do
			sim:push(life, report, e)
		end
	end
	-- a turn in the life: from now on this comes first (it can be changed again, like always)
	function ACTS.first(_sim: any, life: any, _report: any, _fx: any, key: string)
		if has(FIRST, key) then
			life.loops.first = key
			life.loops.ask = nil
		end
	end
	-- out on your own: the same trade, the top of a small ladder
	function ACTS.own(sim: any, life: any, report: any)
		local L, c = life.loops, life.career
		if c then
			c.extra = math.clamp((c.extra or 0) + 0.35, 0, 0.6)
			c.own = true
			L.bar.work = math.max(55, L.bar.work)
			say(sim, life, report, "You work for yourself now.", "good")
		end
	end
	function ACTS.borrow(sim: any, life: any, report: any, _fx: any, n: string)
		local L = life.loops
		local got = LL.sum(life, tonumber(n) or 1)
		L.debt = math.floor((L.debt or 0) + got * 1.2 + 0.5)
		say(sim, life, report, string.format("The bank gave you %s. You owe %s, a quarter of what's left each year.", Money.say(got), Money.say(L.debt)), "bad", pay(life, got))
	end
	function ACTS.clear(sim: any, life: any, report: any)
		local L = life.loops
		local n = math.min(L.debt or 0, math.max(0, life.money))
		if n > 0 then
			L.debt -= n
			say(sim, life, report, if L.debt <= 0 then "You paid the bank the last of it. They sent a calendar." else "You paid off a piece of it.", "good", pay(life, -n))
		end
	end
	-- `invest <what> <n>`: the money itself is the card's own means = -n
	function ACTS.invest(sim: any, life: any, report: any, _fx: any, what: string, n: string)
		local L, def = life.loops, LL.BETS[what]
		if def then
			table.insert(L.bets, { k = what, put = LL.sum(life, tonumber(n) or 1), at = life.age + def.years, from = life.age })
			while #L.bets > 6 do
				table.remove(L.bets, 1)
			end
		end
	end

	api.say = Money.say
	LifeHome.install(pack, api)

	-- ── what a card did (the results' own `loop` key) ──
	local WORDS = {
		home = { "Closer at home", "Home slips" }, work = { "Work goes better", "Work slips" }, body = { "Your body thanks you", "It wears you down" },
		name = { "More people know you", "Fewer people know you" }, trouble = { "More trouble", "Less trouble" },
	}
	local SCHOOL = { "Better marks", "Marks slip" }
	function api.chips(life: any, fx: any): { any }
		local out = {}
		local function add(bar: string, up: string, n: number, good: boolean)
			table.insert(out, { key = "loop", bar = bar, min = 0, max = 0, text = up, arrow = (if n > 0 then 1 else -1) * (if math.abs(n) >= 7 then 2 else 1), tone = if good then "good" else "bad" })
		end
		for _, key in { "home", "work", "body", "name", "trouble" } do
			local n = fx[key]
			if type(n) == "number" and n ~= 0 then
				local w = if key == "work" and life ~= nil and life.age < 18 then SCHOOL else WORDS[key]
				add(key, if n > 0 then w[1] else w[2], n, (n > 0) == (key ~= "trouble"))
			end
		end
		if type(fx.partner) == "number" then
			local p = life and api.partner(life)
			add("home", if fx.partner > 0 then "Closer to " .. (if p then p.first else "them") else "Further from " .. (if p then p.first else "them"), fx.partner, fx.partner > 0)
		end
		if type(fx.kid) == "number" then
			local kid = life and api.kidNow(life)
			add("home", if fx.kid > 0 then "Closer to " .. (if kid then kid.first else "them") else "Further from " .. (if kid then kid.first else "them"), fx.kid, fx.kid > 0)
		end
		if type(fx.time) == "number" and fx.time < 0 then
			table.insert(out, { key = "loop", bar = "time", min = 0, max = 0, text = "Takes up your year", arrow = -1, tone = "bad" })
		end
		if type(fx.raise) == "number" then
			table.insert(out, { key = "loop", bar = "money", min = 0, max = 0, text = "Better pay", arrow = if fx.raise >= 0.2 then 2 else 1, tone = "good" })
		end
		local spend = fx.habits and ({ careful = "You spend less", normal = "You spend a little", big = "You spend more" })[fx.habits]
		if spend then
			table.insert(out, { key = "loop", bar = "money", min = 0, max = 0, text = spend, arrow = if fx.habits == "big" then -1 elseif fx.habits == "careful" then 1 else 0, tone = nil })
		end
		if type(fx.act) == "string" then
			if starts(fx.act, "review") and life and life.career then
				table.insert(out, { key = "loop", bar = "work", min = 0, max = 0, text = oddsWord(api.odds(api.sim, life, fx.odds)), arrow = 0, tone = nil })
			elseif fx.act == "stepaside" then
				table.insert(out, { key = "loop", bar = "work", min = 0, max = 0, text = "You wait for the next post", arrow = 0, tone = nil })
			elseif starts(fx.act, "first") then
				local p = PLAN[string.split(fx.act, " ")[2]]
				table.insert(out, { key = "loop", bar = "first", min = 0, max = 0, text = p.name .. " comes first now", arrow = 0, tone = nil })
			elseif fx.act == "own" then
				table.insert(out, { key = "loop", bar = "work", min = 0, max = 0, text = "You're the boss now", arrow = 1, tone = "good" })
			elseif fx.act == "part" then
				table.insert(out, { key = "loop", bar = "home", min = 0, max = 0, text = "You part as friends", arrow = -1, tone = "bad" })
			elseif fx.act == "movein" or fx.act == "marry" then
				table.insert(out, { key = "loop", bar = "home", min = 0, max = 0, text = if fx.act == "marry" then "You get married" else "Share a home", arrow = 1, tone = "good" })
			elseif fx.act == "meet" then
				table.insert(out, { key = "loop", bar = "home", min = 0, max = 0, text = "Get to know them", arrow = 1, tone = "good" })
			elseif starts(fx.act, "child") then
				table.insert(out, { key = "loop", bar = "home", min = 0, max = 0, text = "A child in the house, for years", arrow = 1, tone = "good" })
			elseif starts(fx.act, "join") then
				local def = pack.careers[string.split(fx.act, " ")[2] ]
				table.insert(out, { key = "loop", bar = "work", min = 0, max = 0, text = "A job: " .. def.ranks[1], arrow = 1, tone = "good" })
			elseif fx.act == "quit" then
				table.insert(out, { key = "loop", bar = "work", min = 0, max = 0, text = "You leave the job", arrow = -1, tone = "bad" })
			elseif fx.act == "clear" then
				table.insert(out, { key = "loop", bar = "money", min = 0, max = 0, text = "Less to pay back", arrow = 1, tone = "good" })
			elseif starts(fx.act, "borrow") then
				table.insert(out, { key = "loop", bar = "money", min = 0, max = 0, text = "Pay it back, and more", arrow = -1, tone = "bad" })
			elseif starts(fx.act, "invest") then
				local def = LL.BETS[string.split(fx.act, " ")[2]]
				if def then
					table.insert(out, { key = "loop", bar = "money", min = 0, max = 0, text = string.format("Back in %d years", def.years), arrow = 0, tone = nil })
				end
			end
		end
		return out
	end
	function api.apply(sim: any, life: any, _event: any, result: any, report: any)
		local fx = type(result) == "table" and result.loop
		if type(fx) ~= "table" or not life.alive then
			return
		end
		local L = api.join(sim, life)
		for _, key in { "home", "work", "body", "name", "trouble" } do
			if type(fx[key]) == "number" then
				api.move(life, key, fx[key])
			end
		end
		if type(fx.time) == "number" then
			life.actionsLeft = math.max(0, (life.actionsLeft or 0) + fx.time)
		end
		if type(fx.habits) == "string" and LL.HABITS[fx.habits] then
			L.habits = fx.habits
		end
		if type(fx.raise) == "number" and life.career then
			-- (what you talked them into: a share on top, while you're in this job)
			life.career.extra = math.clamp((life.career.extra or 0) + fx.raise, 0, 0.6)
		end
		local p = api.partner(life)
		if type(fx.partner) == "number" and p then
			p.bond = math.clamp((p.bond or 50) + fx.partner, 0, 100)
		end
		local kid = api.kidNow(life)
		if type(fx.kid) == "number" and kid then
			kid.bond = math.clamp((kid.bond or 50) + fx.kid, 0, 100)
		end
		api.applyHome(sim, life, fx)
		if type(fx.act) == "string" then
			local bits = string.split(fx.act, " ")
			local f = ACTS[bits[1]]
			if f then
				f(sim, life, report, fx, bits[2], bits[3], bits[4])
			end
		end
	end
	-- the child a card is about (the one LL.matter picked, else the youngest)
	function api.kidNow(life: any): any
		local L = life.loops
		local list = api.kids(life)
		for _, k in list do
			if L and k.id == L.kid then
				return k
			end
		end
		return list[#list]
	end

	-- ── the year ──
	local function raidsSince(life: any, L: any): (number, number)
		local n, lost, top = 0, 0, L.hn or 0
		for _, h in (life.gw and life.gw.history) or {} do
			if (h.hn or 0) > (L.hn or 0) then
				top = math.max(top, h.hn or 0)
				if h.role ~= "declined" and h.role ~= "evacuated" and h.role ~= "filmed" then
					n += 1
					if h.won == false then
						lost += 1
					end
				end
			end
		end
		L.hn = top
		return n, lost
	end
	local STAGE = {
		[6] = "School starts. What comes first?", [13] = "You're not small any more. What comes first?",
		[18] = "It's your own life now. What comes first?", [60] = "The days are getting longer. What comes first?",
	}
	function api.year(sim: any, life: any, report: any)
		if not life.alive then
			return
		end
		local L = api.join(sim, life)
		local age = life.age
		L.was = table.clone(L.bar)
		-- what came in last year, wages and Gates and all
		local earned = math.max(0, life.money - (L.money or 0) + sim:livingCost(life))
		L.income = math.floor(0.5 * (L.income or 0) + 0.5 * math.min(earned, 1e9) + 0.5)
		if (L.debt or 0) > 0 then
			L.debt = math.max(0, math.floor((L.debt - api.repay(L.debt)) * 1.06 + 0.5))
			if L.debt <= 1 then
				L.debt = 0
				say(sim, life, report, "The bank's last letter says you owe them nothing. You put it on the fridge.", "good")
			end
		end
		measure(sim, life)

		-- a job, new or gone
		local job = life.career and life.career.id
		if job ~= L.job then
			if job then
				L.bar.work = if L.job == nil and age < 22 then math.clamp(L.bar.work, 45, 70) else 50
				L.mate, L.boss, L.passed = person(sim, life, "mate"), person(sim, life, "boss"), 0
				L.ask = { text = "A new job. What comes first now?", age = age }
				-- (good marks open the door a step higher)
				if (L.marks == "top" or life.flags.ll_student) and LL.inGroup(job, { "desk" }) and life.career.rank == 1 and life.career.years <= 1 and not L.stepped then
					L.stepped = true
					life.career.rank = 2
					say(sim, life, report, "They read your papers twice, and started you a step up.", "good")
				end
			end
			L.job = job
		end

		-- the things done last year count, whatever comes first
		local tended = { home = 0, work = 0, body = 0, friends = 0 }
		for _, r in life.relations do
			if r.talked then
				local at = 0
				for _, x in r.talked do
					at = math.max(at, x)
				end
				if at >= age - 1 then
					local k = pack.relationKinds[r.kind]
					local where = if k and k.family then "home" else "friends"
					tended[where] += 1
				end
			end
		end
		local AREA = { school = "work", work = "work", training = "body", health = "body", family = "home", guild = "work" }
		for id, at in life.actUsed or {} do
			if at == age - 1 then
				local a = sim.activitiesById[id]
				if a and a.category == "crime" then
					L.bar.trouble = math.min(100, L.bar.trouble + 8)
				end
				local where = a and AREA[a.category]
				if where and not a.plan then
					tended[where] += 1
				end
			end
		end
		local raids, lost = raidsSince(life, L)
		L.raids = raids
		api.homeYear(sim, life, raids, lost)
		local first = L.first
		if first then
			L.years[first] = (L.years[first] or 0) + 1
		end
		-- a slide is slow, and stops by itself
		local function drift(key: string, n: number)
			local v = L.bar[key]
			if n < 0 then
				if v > LL.FLOOR then
					L.bar[key] = math.max(LL.FLOOR, v + n)
				elseif v < LL.FLOOR then
					-- (left alone, what's low gets a little better)
					L.bar[key] = v + 1
				end
			else
				L.bar[key] = math.min(100, v + n)
			end
		end
		local alone = #family(life) == 0
		local child = age < 18
		drift("home", (if first == "home" then 6 else -2) + math.min(4, 2 * tended.home) + (if child then 1 else 0) - math.min(4, math.max(0, raids - 2)))
		if job or child then
			drift("work", (if first == "work" then 6 else -3) + math.min(3, tended.work) - (if first == "friends" then 1 else 0))
		end
		drift("body", (if first == "body" then 6 else (if age < 30 then -1 elseif age < 50 then -2 else -3)) + math.min(3, tended.body) - 3 * lost - (if first == "money" then 1 else 0))
		if raids > 0 and life.flags.licensed then
			drift("name", math.min(5, raids))
		elseif L.bar.name < rankName(life) then
			drift("name", 3) -- (a high rank is known by itself, Gates or no Gates)
		else
			L.bar.name = math.max(rankName(life), L.bar.name - 2)
		end
		if L.bar.trouble > 0 and L.bar.trouble <= 3 and (L.peakTrouble or 0) >= 16 then
			life.flags.ll_straight = true -- (it's behind you)
		end
		L.peakTrouble = math.max(L.peakTrouble or 0, L.bar.trouble)
		L.bar.trouble = math.max(0, L.bar.trouble - 3)
		-- (a year of hunting costs home something, and gives it something: they're proud, and fed)
		if raids >= 4 and not alone and age - (L.last.raids or -9) >= 5 then
			L.last.raids = age
			say(sim, life, report, ({ "They keep every cutting about you at home, in a biscuit tin. Your chair was empty a lot this year.", "The street knows whose kid you are. At home they'd just like to know when you'll be back.", "You missed some suppers. You also paid for the new roof, and nobody has stopped talking about it." })[1 + hash(tostring(life.id) .. age) % 3])
		end

		-- what comes first gives something
		if first == "money" and age >= 15 then
			local n = math.max(1, math.floor((if job then salary(sim, life) else 8) * 0.25 + 0.5))
			say(sim, life, report, "The extra shifts paid.", nil, pay(life, n))
		elseif first == "friends" then
			local n = 0
			for _, r in life.relations do
				if r.alive and r.userId == nil and n < 3 and (r.kind == "friend" or r.kind == "mentor") then
					r.bond = math.min(100, (r.bond or 50) + 4)
					n += 1
				end
			end
		elseif first == "home" then
			for _, r in family(life) do
				r.bond = math.min(100, (r.bond or 50) + 2)
			end
		elseif first == "body" then
			local vital = sim.vital
			life.stats[vital] = math.min(math.max(life.stats[vital], sim:statCap(life, vital)), life.stats[vital] + 3)
		elseif first == "craft" and age >= 8 then
			local best, n = nil, -1
			for _, k in sim.coreStats do
				if k ~= sim.vital and (life.stats[k] or 0) > n and (life.stats[k] or 0) < sim:statCap(life, k) then
					best, n = k, life.stats[k]
				end
			end
			if best then
				life.stats[best] += 1
			end
		end

		-- what was put away comes back
		for i = #L.bets, 1, -1 do
			local b = L.bets[i]
			if b.at <= age then
				table.remove(L.bets, i)
				local def = LL.BETS[b.k]
				local good = true
				if def.by == "charisma" or def.by == "intelligence" then
					good = (life.stats[def.by] or 0) >= math.min(70, 25 + (b.from - 18))
				elseif def.by == "friends" then
					good = b.good ~= false
				end
				if def.back > 0 then
					local n = nice(b.put * (if good then def.back else def.poor))
					say(sim, life, report, if n >= b.put then def.name .. " paid off. You put in " .. Money.say(b.put) .. " and got back " .. Money.say(n) .. "." else def.name .. " didn't work out. Of " .. Money.say(b.put) .. ", " .. Money.say(n) .. " came back.", if n >= b.put then "good" else "bad", pay(life, n))
				end
			end
		end

		-- ask again only at a new stage of life, or when something's about to break
		if L.ask and L.ask.age < age then
			L.ask = nil
		end
		if STAGE[age] then
			L.ask = { text = STAGE[age], age = age }
		else
			for _, key in { "home", "work", "body" } do
				if L.bar[key] < LL.LOW and L.was[key] >= LL.LOW and (key ~= "work" or job or child) then
					L.ask = { text = ({ home = "Home has gone quiet. What comes first now?", work = "They've started to notice at work. What comes first now?", body = "Your body is asking for something. What comes first now?" })[key], age = age }
				end
			end
		end
		L.money = life.money

		local id = api.matter(sim, life)
		if id then
			L.last[K.META[id].loop] = age
			if age < 12 then
				L.small = age
			end
			table.insert(life.scheduled, { event = id, age = age })
		end
	end

	-- which way the life has leaned so far: home, work, or neither yet
	function api.lean(life: any): string?
		local L = life.loops
		local y = L.years
		local home, work = (y.home or 0) + (y.friends or 0), (y.work or 0) + (y.money or 0) + (y.craft or 0)
		if home > work and home >= 3 then
			return "home"
		elseif work > home and work >= 3 then
			return "work"
		elseif api.partner(life) or #api.kids(life) > 0 then
			return "home"
		elseif L.bar.work >= 62 then
			return "work"
		end
		return nil
	end

	-- ── the year's one card ──
	function api.fits(sim: any, life: any, id: string): boolean
		local L, m = life.loops, K.META[id]
		local w = m.when
		local age = life.age
		if w.age and (age < w.age[1] or age > (w.age[2] or 999)) then
			return false
		end
		local bar = L.bar[m.loop]
		if (w.low and (bar or 100) > w.low) or (w.high and (bar or 0) < w.high) then
			return false
		end
		local job = life.career and life.career.id
		if w.job and not LL.inGroup(job, w.job) then
			return false
		end
		if (w.notJob and LL.inGroup(job, w.notJob)) or (w.jobless and job) then
			return false
		end
		if w.bright and (life.stats.intelligence or 0) < w.bright then
			return false
		end
		if w.rank and not (life.career and life.career.rank >= w.rank[1] and life.career.rank <= (w.rank[2] or 99)) then
			return false
		end
		if w.top and not (life.career and life.career.rank >= #pack.careers[job].ranks) then
			return false
		end
		if w.review and not api.ready(life) then
			return false
		end
		if w.partner ~= nil then
			local p = api.partner(life)
			if w.partner == false then
				if p then
					return false
				end
			elseif not p or (w.partner == "married" and not p.married) or (w.partner == "home" and p.married) then
				return false
			end
			if w.want and p and p.wants ~= w.want then
				return false
			end
			if w.close and p and (p.bond or 0) < w.close then
				return false
			end
			if w.cold and p and (p.bond or 0) > w.cold then
				return false
			end
		end
		if w.kids and #api.kids(life) ~= w.kids then
			return false
		end
		if w.maxKids and #api.kids(life) > w.maxKids then
			return false
		end
		if w.kid then
			local found = nil
			for _, k in api.kids(life) do
				if k.age >= w.kid[1] and k.age <= w.kid[2] and (w.dream == nil or k.dream == w.dream) then
					found = found or k
				end
			end
			if not found then
				return false
			end
		end
		if w.debt ~= nil and w.debt ~= ((L.debt or 0) > 0) then
			return false
		end
		if w.broke and life.money >= (L.unit or 6) then
			return false
		end
		if w.rich and life.money < (L.unit or 6) * w.rich then
			return false
		end
		if w.heat and L.bar.trouble < w.heat then
			return false
		end
		if (w.first and L.first ~= w.first) or (w.lean and api.lean(life) ~= w.lean) then
			return false
		end
		if w.hunter ~= nil and w.hunter ~= (life.flags.licensed == true) then
			return false
		end
		if w.home and not (life.home or (life.flags.homeTier or 0) > 0) then
			return false
		end
		for _, f in w.flags or {} do
			if not life.flags[f] then
				return false
			end
		end
		for _, f in w.notFlags or {} do
			if life.flags[f] then
				return false
			end
		end
		if w.gates and life.flags.world_rewritten then
			return false
		end
		return true
	end
	-- how much each side of the life wants its turn
	function api.wants(sim: any, life: any): { any }
		local L = life.loops
		local age = life.age
		local job = life.career ~= nil
		local list = {}
		local function add(loop: string, base: number)
			local bar = L.bar[loop]
			-- (never had a turn yet: the wait is counted from the first year it could have one)
			L.last[loop] = L.last[loop] or (age - 5)
			local n = base + math.min(24, 2.5 * (age - L.last[loop]))
			if bar and loop ~= "trouble" and loop ~= "name" and bar < LL.FLOOR then
				n += (LL.FLOOR - bar)
			end
			table.insert(list, { loop = loop, n = n + Rng.next(dice(life, loop)) * 6 })
		end
		-- (somebody on their own who hasn't said they like it that way: more goes on at home)
		local single = age >= 22 and age <= 50 and not life.flags.has_partner and not life.flags.ll_single and not life.flags.ll_match
		-- (the one a childhood has: at home for two in three, at school for the others)
		add("home", if age < 12 and (hash(tostring(life.id) .. ":small") % 3 < 2 or (pack.childhood ~= nil and not pack.childhood.home(life))) then 8 elseif age < 18 then 4 elseif single then 9 else 5)
		if job or age < 18 then
			add("work", 5)
		elseif age <= 58 then
			add("work", 7)
		end
		if age >= 16 then
			add("money", if (L.debt or 0) > 0 or life.money < 0 then 12 else 3)
			add("trouble", if L.bar.trouble >= 40 then 16 elseif L.bar.trouble >= 16 then 7 else 3)
		end
		if age >= 14 then
			add("body", if age >= 45 then 5 elseif age >= 25 then 3 else 0)
		end
		if L.bar.name >= 20 then
			add("name", 6)
		end
		if age >= 7 then
			add("friends", 2)
		end
		if age >= 58 then
			add("old", 7)
		end
		if job and api.ready(life) then
			table.insert(list, { loop = "review", n = 60 })
		end
		for _, at in { 35, 50, 65 } do
			if age >= at and age <= at + 8 and not life.flags["ll_turned_" .. at] then
				table.insert(list, { loop = "turn", n = 50 })
			end
		end
		table.sort(list, function(a, b)
			return if a.n ~= b.n then a.n > b.n else a.loop < b.loop
		end)
		return list
	end
	-- (one of these in a life, whichever it was: when.one is the name they share)
	local function told(life: any, m: any): boolean
		local one = m.when.one
		if one and life.history then
			for other in life.history do
				local o = K.META[other]
				if o and o.when.one == one then
					return true
				end
			end
		end
		return false
	end
	function api.matter(sim: any, life: any): string?
		if life.age < 5 then
			return nil
		end
		-- (before twelve one of these, not one every other year: a childhood is walked now, Childhood.luau, and read less)
		if life.age < 12 and pack.childhood and life.loops.small and life.age < life.loops.small + LL.CHILD then
			return nil
		end
		-- (last year's may still be waiting its turn: if it isn't true any more it goes)
		local waiting, asked = false, false
		for _, list in { life.queue, life.scheduled } do
			for i = #list, 1, -1 do
				local s = list[i]
				local id = if type(s) == "table" then s.event else s
				local m = K.META[id]
				if m and not m.when.chain and (type(s) ~= "table" or (s.age or 0) <= life.age + 1) then
					if api.fits(sim, life, id) then
						waiting = true
						asked = asked or m.loop == "review"
					else
						table.remove(list, i)
					end
				end
			end
		end
		local L = life.loops
		-- (a card one of this player's last three lives had comes only when nothing newer will do;
		-- for a child nothing at all comes in its place: those years are full enough)
		local variety = pack.variety
		local again = nil
		for _, w in api.wants(sim, life) do
			if waiting and (w.loop ~= "review" or asked) then
				continue
			end
			local best, top, met = {}, -99, nil
			for _, id in ids do
				local m = K.META[id]
				if m.loop == w.loop and not m.when.chain and not (life.history and life.history[id]) and not told(life, m) and api.fits(sim, life, id) then
					-- (a card that's about exactly this comes before one that's about anyone)
					local x = m.when
					local n = (x.prio or 0) + (if x.kid then 1 else 0) + (if x.job and not has(x.job, "any") then 1 else 0) + (if x.low or x.high or x.debt or x.broke or x.rich or x.heat then 2 else 0) + (if x.first then 2 else 0) + (if x.want or x.dream then 1 else 0)
					local ago = variety and variety.metIn and variety.metIn(life, id)
					if ago and ago <= 3 and w.loop ~= "review" and w.loop ~= "turn" and (x.prio or 0) <= 0 then
						met = met or id
						continue
					end
					-- (a question that has to be asked is asked another way: what was never met before what was, whoever it is
					-- about, and of those the one from longest ago)
					if ago and w.loop ~= "home" then
						n -= 30 - math.min(ago, 8)
					end
					if n > top then
						best, top = { id }, n
					elseif n == top then
						table.insert(best, id)
					end
				end
			end
			if #best == 0 and met then
				again = again or met
				continue
			end
			if #best > 0 then
				local id = Rng.pick(dice(life, "pick"), best)
				if id == "lls_results" then
					L.marks = api.marksWord(life) -- (how school went is written down once)
				end
				local kid = K.META[id].when.kid
				if kid then
					for _, k in api.kids(life) do
						if k.age >= kid[1] and k.age <= kid[2] and (K.META[id].when.dream == nil or k.dream == K.META[id].when.dream) then
							L.kid = k.id
							break
						end
					end
				end
				return id
			elseif w.loop == "review" then
				-- (every way of asking has been used in this life: it simply happens)
				if Rng.chance(dice(life, "plain"), api.odds(sim, life)) then
					ACTS.review(sim, life, { entries = {} }, { odds = 1 })
				else
					life.career.rankYears -= 2
				end
			end
		end
		-- (one they had in the life before this is left out: the year has other things in it)
		return if life.age >= 18 and again and (variety.metIn(life, again) or 9) > 1 then again else nil
	end

	-- ── words ──
	function api.fillTokens(sim: any, life: any, ctx: any)
		local L = life.loops or {}
		ctx.llMate = L.mate and L.mate.first or "someone at work"
		ctx.llBoss = L.boss and L.boss.first or "your boss"
		local c = life.career
		local def = c and pack.careers[c.id]
		ctx.llPost = if def then def.ranks[c.rank] else "helper"
		ctx.llNext = if def then def.ranks[math.min(#def.ranks, c.rank + 1)] else "the next post"
		ctx.llJob = if def then sim:careerName(life) else "work"
		ctx.llM1, ctx.llM2, ctx.llM3, ctx.llM5 = Money.say(LL.sum(life, 1)), Money.say(LL.sum(life, 2)), Money.say(LL.sum(life, 3)), Money.say(LL.sum(life, 5))
		ctx.llHalf = Money.say(LL.sum(life, 0.5))
		ctx.llDebt = Money.say(L.debt or 0)
		ctx.llMarks = ({ top = "near the top of the list", mid = "in the middle of the list", low = "near the bottom of the list" })[L.marks or api.marksWord(life)]
		local p = api.partner(life)
		local match = L.match and sim:relationById(life, L.match)
		ctx.llWho = if p then p.first elseif match then match.first else "a friend"
		local raised = life.raised or {}
		ctx.llParent = raised.by or "somebody"
		ctx.llTold = LifeHome.TOLD[raised.mark or "none"] or LifeHome.TOLD.none
		local kid = api.kidNow(life)
		ctx.llKid = if kid then kid.first else "the kid"
		ctx.llKidAge = if kid then tostring(kid.age) else "ten"
		ctx.llDream = (kid and kid.dreamWords) or "something new every week"
		local kin = nil
		for _, r in family(life) do
			if r.kind ~= "partner" and r.kind ~= "child" and (kin == nil or r.kind == "mother" or (r.kind == "father" and kin.kind ~= "mother")) then
				kin = r
			end
		end
		ctx.llKin = if kin == nil then "your neighbor" elseif kin.kind == "mother" or kin.kind == "father" then "your " .. kin.kind else kin.first
		local pal = nil
		for _, r in life.relations do
			if r.alive and r.kind == "friend" and (pal == nil or (r.bond or 0) > (pal.bond or 0)) then
				pal = r
			end
		end
		ctx.llPal = if pal then pal.first else "a friend"
	end
	function api.marksWord(life: any): string
		local v = life.loops and life.loops.bar.work or 50
		return if v >= 70 then "top" elseif v >= 45 then "mid" else "low"
	end

	-- ── what the screen is told ──
	local BAR_NAME = { home = "Home", work = "Work", money = "Money", body = "Body", name = "Name", trouble = "Trouble" }
	local BAR_WORDS: any = {
		home = { "Close", "Fine", "Slipping", "Cold" }, work = { "Trusted", "Fine", "Slipping", "In doubt" }, school = { "Top marks", "Fine", "Slipping", "Failing" },
		money = { "Comfortable", "Fine", "Tight", "In debt" }, body = { "Strong", "Fine", "Tired", "Worn out" }, name = { "Famous", "Known", "A few know you", "Nobody special" },
		trouble = { "They're coming", "Watched", "A little", "None" },
	}
	local LINES: any = {
		home = { "There's always a plate kept for you.", "People ask how your day was.", "They've stopped waiting up.", "The kitchen light is off when you get in." },
		work = { "They ask you first.", "You do your bit.", "Your name comes up in meetings, and not nicely.", "Somebody has been counting your desk." },
		school = { "Teachers ask you to read out.", "You keep up.", "There's red ink on most things.", "They've rung home twice." },
		money = { "You don't look at prices any more.", "It lasts till payday.", "You count it before you go in.", "The letters have red on them." },
		body = { "You take the stairs.", "Nothing hurts that shouldn't.", "You wake up tired.", "Something hurts every day." },
		name = { "People stop you in the street.", "Somebody's cousin has heard of you.", "One old man waves.", "Nobody stops you. It's quiet." },
		trouble = { "A car has been outside for three days.", "The same man, on two trains.", "You look behind you sometimes.", "" },
	}
	function api.bars(life: any): { any }
		local L = life.loops
		local out = {}
		local child = life.age < 18
		local function add(key: string, value: number, arrow: number)
			local set = if key == "work" and child then "school" else key
			local n = if value >= 70 then 1 elseif value >= 45 then 2 elseif value >= LL.LOW then 3 else 4
			if key == "trouble" or key == "name" then
				n = if value >= 60 then 1 elseif value >= 35 then 2 elseif value > 0 then 3 else 4
			end
			table.insert(out, {
				key = key, name = if set == "school" then "School" else BAR_NAME[key], value = math.floor(value + 0.5), word = BAR_WORDS[set][n],
				line = LINES[set][n], arrow = arrow, low = if key == "trouble" then value >= 35 elseif key == "name" then false else value < LL.FLOOR,
			})
		end
		local function arrowOf(key: string): number
			local d = L.bar[key] - (L.was and L.was[key] or L.bar[key])
			return if d > 1 then 1 elseif d < -1 then -1 else 0
		end
		add("home", L.bar.home, arrowOf("home"))
		if (child and life.age >= 6) or life.career then
			add("work", L.bar.work, arrowOf("work"))
		end
		if life.age >= 16 then
			local v = if (L.debt or 0) > 0 or life.money < 0 then 15 else math.clamp(32 + 12 * life.money / math.max(1, L.unit or 6), 32, 100)
			add("money", v, 0)
		end
		add("body", L.bar.body, arrowOf("body"))
		if L.bar.name > 0 then
			add("name", L.bar.name, arrowOf("name"))
		end
		if L.bar.trouble > 0 then
			add("trouble", L.bar.trouble, arrowOf("trouble"))
		end
		return out
	end
	function api.view(sim: any, life: any): any?
		local L = life.loops
		if type(L) ~= "table" then
			return nil
		end
		local v: any = { bars = api.bars(life), show = {}, options = {} }
		local first = L.first and PLAN[planKey(life, L.first)]
		if first then
			v.first = { key = L.first, name = first.name, line = first.line }
		end
		if life.age >= 6 then
			for _, key in FIRST do
				local p = PLAN[planKey(life, key)]
				local ok = key ~= "money" or life.age >= 15
				table.insert(v.options, {
					id = "ll_first_" .. key, key = key, name = p.name, gives = p.gives, slips = p.slips, on = L.first == key,
					enabled = ok and life.alive and not life.pending, reason = if not ok then "When you're 15" elseif life.pending then "Decide first" else nil,
				})
			end
			v.ask = if L.ask and L.ask.age == life.age then L.ask.text else nil
		end
		-- two at most: what's slipping, and what comes first
		local worst = nil
		for _, b in v.bars do
			local n = if b.key == "trouble" then 100 - b.value elseif b.key == "name" then 999 else b.value
			if b.low and (worst == nil or n < worst.n) then
				worst = { b = b, n = n }
			end
		end
		if worst then
			table.insert(v.show, worst.b)
		end
		for _, b in v.bars do
			if b.key == L.first and not (worst and worst.b == b) then
				table.insert(v.show, b)
			end
		end
		local c = life.career
		if c then
			local def = pack.careers[c.id]
			local at = api.postAt(life)
			v.work = {
				title = def.ranks[c.rank], place = sim:careerName(life), mate = if at then L.mate and L.mate.first else nil, next = def.ranks[c.rank + 1],
				nextAt = if at then life.age + math.max(0, at - (c.rankYears or 0)) else nil, ready = if at then oddsWord(api.odds(sim, life)) else nil, top = at == nil,
			}
		end
		if life.age >= 16 then
			local out = {}
			local rent = sim:rentOf(life)
			if rent > 0 and life.age >= 18 then
				table.insert(out, { name = "Living", n = rent })
			end
			for _, x in api.costs(sim, life) do
				table.insert(out, { name = x.name, n = x.n })
			end
			local waiting = {}
			for _, b in L.bets do
				table.insert(waiting, { name = LL.BETS[b.k].name, back = b.at })
			end
			v.money = { inYear = if c then sim:salaryOf(life) else 0, out = out, debt = L.debt or 0, pay = if (L.debt or 0) > 0 and life.money >= 1 then { id = "ll_pay", n = math.min(L.debt, math.floor(life.money)) } else nil, habits = L.habits, waiting = waiting,
				-- (what the places it owns brought in last year: Estate.year counts it)
				places = life.estate and type(life.estate.lastYear) == "table" and life.estate.lastYear.net or nil }
		end
		-- (what this life lends you in a Gate, in one line)
		v.lends = select(2, api.edgeOf(life))
		v.lendsHint = if v.lends then nil else "Nothing from outside today. A closer home or steady work lends you a little in a Gate."
		local kids = {}
		for _, k in api.kids(life) do
			table.insert(kids, { id = k.id, name = k.first, age = k.age, dream = k.dreamWords, close = k.bond })
		end
		local p = api.partner(life)
		v.home = {
			partner = if p then { id = p.id, name = p.first, married = p.married == true, wants = p.wantWords, state = if (p.bond or 50) >= 40 then "Good" else "Strained" } else nil,
			kids = kids,
		}
		return v
	end

	-- ── the endings ──
	local ENDS = {
		home = { "%s came home. Most of the years, that was the whole plan.", "The Kitchen Light" },
		work = { "%s gave the best years to the job, and the job kept a photograph.", "First In, Last Out" },
		money = { "%s never wasted a coin. There's a jar of them, still, on the shelf.", "The Full Jar" },
		body = { "%s was running along the river the week before. People set their clocks by it.", "The Long Run" },
		friends = { "They had to open the doors at the back. %s had that many friends.", "Standing Room Only" },
		craft = { "%s was still practicing at the end. It was getting quite good.", "One More Hour" },
	}
	-- what the turns of a life leave behind (Events/Loop_Turns: a flag, and what's said of it)
	LL.TURNS = {
		{ "llt_beds", "Four thousand beds. No name on any of them." },
		{ "llt_last_door", "There's a ball in the glass case now, next to the blade." },
		-- (Events/Loop_More)
		{ "llt_plaque", "There's a plaque with four names on it, and the word 'sorry'. People touch it." },
		{ "llt_slide", "There's a library with a slide in it. The line for the slide went round the block." },
		{ "llt_train", "Seven cousins came by train, all in one carriage, singing." },
		{ "llt_cat", "The cat runs a clinic. She was very dignified about it all." },
		{ "llt_class", "Eleven people came, and each of them had brought a pencil." },
		{ "llt_greek", "It's in Greek, on the stone. You'd have to have gone to the class." },
		{ "llt_noodles", "The big table at the noodle place was left empty, that Thursday." },
		{ "llt_stood", "Every spring, somebody still shows the new ones where to stand." },
		{ "llt_loud", "There was a trombone. It was played badly, on purpose." },
		{ "llt_zip", "'It had a zip,' said the doctor, who'd come to say goodbye to it." },
		{ "llt_beans", "The beans won again that year. Nobody else had dared." },
		{ "llt_gloves", "A grown woman came, in gloves that were at last exactly her size." },
		{ "llt_noface", "There's still a question mark on the cereal box." },
		{ "llt_swim", "Everybody who swims at the cold beach went in, all at once." },
		{ "llt_called", "There's sand in the old phone. Nobody will throw it out." },
		{ "llt_friday", "Nobody ever found out what was on that Friday." },
		{ "llt_sooner", "'I'd have started sooner,' it says. It was asked for." },
		{ "llt_cross", "There was half a crossword in the wallet. It was all answers." },
		{ "llt_book", "There's a book. It's got a coffee ring on the front." },
		{ "llt_council", "Every school in the city has a shelter. The council still flinches." },
		{ "llt_voice", "There's a grown man who can still tell you which way was warm." },
		{ "llt_street", "The street put its lights on, all of it, for a week." },
		{ "llt_doors", "Thirty front doors had a ribbon on." },
		{ "llt_alarm", "They rang the night alarm, once, at noon, on purpose." },
		{ "llt_bell", "Somebody at last asked who'd been paying for the bell." },
		{ "llt_yard", "The whole yard stood the way %s used to stand." },
		{ "llt_kitchen", "At every Gate in the city, that night, there was soup." },
		{ "llt_own", "The sign's still up. It's still a bit crooked." },
		{ "llt_together", "One of the children drove all night to be there. It runs in the family." },
		{ "llt_house", "In the summer the chair by the water stayed empty, and nobody sat in it." },
		{ "llt_boat", "They scattered flowers from a small green boat. It didn't sink." },
		{ "llt_tower", "The lights on the tower went off, floor by floor." },
		{ "llt_kettle", "There was a Wednesday, and the kettle was still warm." },
		{ "llt_wall", "The lad from the tire shop spoke. He said who'd held the wall." },
		{ "llt_took_it", "Somebody at the back cried harder than anyone, and wouldn't say why." },
		{ "llt_signed", "There was a letter in the drawer, about an alarm. It had never been posted." },
		{ "llt_came_home", "The clock in the kitchen was stopped at five. It's when %s always came in." },
		{ "llt_this", "'%s was the happiest person I knew,' said somebody famous." },
		{ "llt_began", "The certificate was dated late. It was in the best frame." },
		{ "llt_all_in", "They retired the peg where %s hung a coat." },
	}
	function api.turnLines(life: any, most: number): { string }
		local out = {}
		for _, t in LL.TURNS do
			if life.flags[t[1]] and #out < most then
				local line = string.gsub(t[2], "%%s", life.first or "They")
				table.insert(out, line)
			end
		end
		return out
	end
	function api.ending(life: any): (string?, string?)
		local L = life.loops
		local best, n = nil, 4
		for k, y in (L and L.years) or {} do
			if ENDS[k] and (y > n or (y == n and best ~= nil and k < best)) then
				best, n = k, y
			end
		end
		if best then
			return string.format(ENDS[best][1], life.first or "They"), ENDS[best][2]
		end
		return nil, nil
	end

	-- ── what a life outside lends to a fight: home and trade, a little each (server/HunterLive/Power) ──
	local TRADE = {
		{ { "paramedic" }, { heal = 0.06 }, "Your trade: you heal others a little better." },
		{ { "construction", "police", "collection_crew" }, { guardPts = 0.04 }, "Your trade: blows hurt you a little less." },
		{ { "office", "assoc_staff", "researcher" }, { mana = 0.06 }, "Your trade: Mana comes back a little faster." },
		{ { "shop", "reporter" }, { fortune = 0.05 }, "Your trade: you find a little more." },
	}
	function api.edgeOf(life: any): (any?, string?)
		local L = life.loops
		if type(L) ~= "table" then
			return nil, nil
		end
		-- (home and the trade both count; what a trade does that can be SEEN is MemoryGates.TRADES)
		local job = life.career and life.career.id
		local edge, says = {}, {}
		if L.bar.home >= 70 and #family(life) > 0 then
			edge.guardPts = 0.05
			table.insert(says, "Someone to come home to: blows hurt you a little less.")
		end
		if job and L.bar.work >= 45 then
			for _, t in TRADE do
				if has(t[1], job) then
					for k, v in t[2] do
						edge[k] = (edge[k] or 0) + v
					end
					table.insert(says, t[3])
				end
			end
		end
		return if #says > 0 then edge else nil, if #says > 0 then table.concat(says, " ") else nil
	end
	function api.edge(life: any): any?
		return (api.edgeOf(life))
	end

	-- ── into the life ──
	local variety = pack.variety
	if variety then
		local merged = table.clone(variety.TOKENS or {})
		for token in LL.TOKENS do
			merged[token] = 1
		end
		variety.TOKENS = merged
		local tokens = variety.tokens
		variety.tokens = function(sim: any, life: any, ctx: any, text: string?)
			tokens(sim, life, ctx, text)
			if text == nil or string.find(text, "{ll", 1, true) then
				api.fillTokens(sim, life, ctx)
			end
		end
	end
	local story = pack.story
	if story then
		local year, epilogue = story.year, story.epilogue
		story.year = function(sim: any, life: any, report: any)
			api.sim = sim
			api.year(sim, life, report)
			if year then
				year(sim, life, report)
			end
		end
		story.epilogue = function(sim: any, life: any): { string }
			local out = if epilogue then epilogue(sim, life) or {} else {}
			local first = {}
			local line = api.ending(life)
			if line then
				table.insert(first, line)
			end
			for _, t in api.turnLines(life, if line then 1 else 2) do
				table.insert(first, t)
			end
			for i, t in first do
				table.insert(out, i, t)
			end
			return out
		end
	end
	local ws = pack.worldStory
	if ws and ws.afterChoice then
		local after = ws.afterChoice
		ws.afterChoice = function(sim: any, life: any, event: any, choice: any, report: any)
			api.sim = sim
			after(sim, life, event, choice, report)
			local rep = if type(report) == "table" and type(report.entries) == "table" then report else nil
			local result = choice and choice.result
			if choice and (choice.win or choice.lose) then
				local won = report and report.clash and report.clash.won
				result = if won == true then choice.win elseif won == false then choice.lose else nil
			end
			if rep then
				api.apply(sim, life, event, result, rep)
			end
		end
	end
	return api
end

return LL
