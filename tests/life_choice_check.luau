--[[
	WHAT YOU DO, AND HOW, CHANGES WHAT YOU MEET (Games/BitLeveling/Ways.luau, WaysData.luau,
	Events/Ways_Cards.luau; docs/STORY.md).
		lune run tests/life_choice_check [pairs]
	1. THE CARDS: every way and door names a real card, choice, job and person; a card for one kind
	   of person reads well, has a trade-off, and every end of every way has at least three
	2. EVERY CHOICE OF WEIGHT HAS A LATER EFFECT, and says what kind before it's pressed
	3. DOORS: each kind changes what a life may do, says why, and a shut one leaves another way
	4. IT'S FELT: a door is told within two years, and in the city on the next visit
	5. THE SAME LIFE TWICE, with opposite answers: at least a third of what's met after 16 differs,
	   and so do the doors, who you are and the end. With the SAME answers: nothing differs.
	6. AN OLD LIFE (no ways at all) loads and goes on
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local ways = pack.ways
local Data = Loader.require(ctx.root.Games.BitLeveling.WaysData)
local PAIRS = tonumber(process.args[1]) or 8

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		fails += 1
		if detail then
			print("        " .. tostring(detail))
		end
	end
end
local function grown(seed: number, age: number, form: string?): any
	local life = sim:newLife({ seed = seed, birthEra = "under" })
	life.queue, life.pending, life.scheduled, life.age, life.money = {}, nil, {}, age, 500
	life.actionsLeft = 4
	if form then
		life.form = form
		life.flags.licensed = true
	end
	return life
end

-- ── 1 ──
print("1. the cards")
do
	check(#ways.missing == 0, "every way and door sits on a real card and choice", table.concat(ways.missing, "; "))
	local bad, doors = {}, 0
	local ROLES = { pal = true, rival = true, kin = true, mentor = true }
	local function lookDoor(at: string, d: any)
		doors += 1
		if d.k == "job" and not pack.careers[d.id or ""] then
			table.insert(bad, at .. ": no such job " .. tostring(d.id))
		end
		-- (one of the life's own four, or somebody by name)
		if d.k == "person" and not (if d.role then ROLES[d.role] else type(d.name) == "string" and d.name ~= "") then
			table.insert(bad, at .. ": who?")
		end
		if type(d.name) ~= "string" or type(d.line) ~= "string" or string.sub(d.line, -1) ~= "." then
			table.insert(bad, at .. ": no name or line")
		end
		if type(d.why) ~= "string" or string.sub(d.why, 1, 4) ~= "you " or string.sub(d.why, -1) == "." then
			table.insert(bad, at .. ": the reason must read after 'Because'")
		end
	end
	local perEnd: { [string]: number } = {}
	for _, e in pack.events do
		for i, c in e.choices or {} do
			for _, key in { "result", "win", "lose" } do
				local r = c[key]
				if type(r) == "table" then
					if r.door then
						lookDoor(e.id .. "/" .. i, r.door)
					end
					for way, n in r.way or {} do
						if not table.find(ways.ORDER, way) or type(n) ~= "number" or math.abs(n) > 3 then
							table.insert(bad, e.id .. "/" .. i .. ": way " .. tostring(way))
						end
					end
				end
			end
		end
	end
	for _, e in ways.CARDS do
		if utf8.len(e.text) > 330 or #e.choices < 3 then
			table.insert(bad, e.id .. ": too long, or too few answers")
		end
		local seen = {}
		for _, c in e.choices do
			local r = c.result
			if not (r and r.log and r.page and (r.way or r.door or r.remember)) then
				table.insert(bad, e.id .. "/" .. c.label .. ": nothing comes of it")
			end
			local key = ""
			for _, way in ways.ORDER do
				key ..= way .. tostring(r and r.way and r.way[way] or 0)
			end
			seen[key] = true
		end
		if V.size(seen) < 2 then
			table.insert(bad, e.id .. ": every answer says the same about you")
		end
		for way, n in e.when.way do
			local k = way .. (if n > 0 then "+" else "-")
			perEnd[k] = (perEnd[k] or 0) + 1
		end
	end
	check(#bad == 0, string.format("%d doors and %d cards of its own read well", doors, #ways.CARDS), table.concat(bad, "; "))
	local thin = {}
	for _, way in ways.ORDER do
		for _, s in { "+", "-" } do
			if (perEnd[way .. s] or 0) < 3 then
				table.insert(thin, way .. s)
			end
		end
	end
	check(#thin == 0, "each end of each way has at least three cards only it gets", table.concat(thin, " "))
	local ends = 0
	for _ in Data.LAST do
		ends += 1
	end
	check(ends == 18, "a last line for every way a life can turn out (" .. ends .. ")")
	-- no side is better: each gives and each costs
	for _, way in ways.ORDER do
		for _, s in { 1, -1 } do
			local x = Data.ENDS[way][s]
			if not (x.gives and x.costs and x.word and x.line and x.deep) then
				check(false, "every end gives something and costs something", way .. s)
			end
		end
	end
end

-- ── 2 ──
print("2. a choice of weight says so, and does something later")
do
	-- what each kind of weight is read by later: a kind with no reader has no later effect
	local READ = {
		remember = function(r) return pack.memory ~= nil and r.remember.k ~= nil end,
		person = function() return true end, -- (the bond: who comes, who asks, the long night)
		door = function(r) return ({ job = 1, guild = 1, person = 1, district = 1, shop = 1, exam = 1, heirloom = 1 })[r.door.k] ~= nil end,
		way = function() return true end,
		mark = function() return true end,
	}
	local n, dumb, unsaid = 0, {}, {}
	for _, e in pack.events do
		for i, c in e.choices or {} do
			for _, key in { "result", "win", "lose" } do
				local r = c[key]
				if type(r) == "table" then
					for k, read in READ do
						if r[k] and k ~= "way" and not read(r) then
							table.insert(dumb, e.id .. "/" .. i)
						end
					end
					local text = ways.weight(r)
					if text then
						n += 1
						if utf8.len(text) > 36 then
							table.insert(unsaid, text)
						end
						local found = false
						for _, chip in sim:stakesOf(r, nil, nil, nil, nil) do
							found = found or (chip.key == "weight" and chip.text == text)
						end
						if not found then
							table.insert(unsaid, e.id .. "/" .. i)
						end
					end
				end
			end
		end
	end
	check(#dumb == 0, "nothing of weight goes nowhere", table.concat(dumb, " "))
	check(#unsaid == 0 and n > 250, string.format("%d choices of weight say what kind they are before they're pressed", n), table.concat(unsaid, " "))
end

-- ── 3 ──
print("3. doors")
do
	local function open(life: any, spec: any): any
		return ways.open(sim, life, spec)
	end
	local spec = { name = "Them", line = "They know you.", why = "you did the thing" }
	local function door(k: string, shut: boolean?, id: string?, role: string?): any
		local d = table.clone(spec) :: any
		d.k, d.shut, d.id, d.role = k, shut, id, role
		return d
	end
	-- a job
	local life = grown(11, 24)
	life.stats.intelligence, life.stats.charisma = 5, 5
	local before = sim:careerState(life, "paramedic") or sim:careerState(life, "reporter")
	open(life, door("job", nil, "reporter"))
	local ok, why = sim:careerState(life, "reporter")
	check(not before and ok and why == "Because you did the thing.", "an open job door hires you whatever your numbers, and says why", why)
	life = grown(12, 24)
	life.stats.strength, life.stats.willpower, life.stats.charisma = 40, 40, 5
	local was = sim:careerState(life, "police")
	open(life, door("job", true, "police"))
	local now, reason = sim:careerState(life, "police")
	life.stats.charisma = 60
	local round = sim:careerState(life, "police")
	check(was and not now and string.find(reason, "Because", 1, true) and round, "a shut one can be talked round", reason)
	-- a guild
	local G = Loader.require(ctx.root.Games.BitLeveling.Guilds)
	local function guilds(l: any): number
		local n = 0
		for id in G.byId do
			if G.canApply(sim, l, id) then
				n += 1
			end
		end
		return n
	end
	local a = grown(13, 25, "hunter_c")
	local plain = guilds(a)
	open(a, door("guild"))
	local more = guilds(a)
	open(a, door("guild", true))
	local less = guilds(a)
	check(more > plain and less < plain and less > 0, string.format("guilds that would see you: %d, with a door open %d, with it shut %d (never none)", plain, more, less))
	-- a shop, a district, and paying later
	local s = grown(14, 30)
	s.stats.charisma = 0
	local p0 = sim:priceFor(s, 100)
	open(s, door("shop"))
	local p1 = sim:priceFor(s, 100)
	open(s, door("shop", true))
	local p2 = sim:priceFor(s, 100)
	check(p1 < p0 and p2 > p0, string.format("the same thing costs %d, %d from a friend, %d from someone who isn't", p0, p1, p2))
	local t = grown(15, 30)
	open(t, door("district"))
	local here = sim:priceFor(t, 100)
	t.district = if t.district == "busan" then "incheon" else "busan"
	check(here < sim:priceFor(t, 100), "a district that knows you is only that district")
	local u = grown(16, 30)
	open(u, door("shop"))
	local cheap = nil
	for id, g in pack.gear do
		if type(g) == "table" and g.price and not g.unique and g.price >= 3 and g.price <= 6 and g.requires == nil and (g.minAge or 0) <= 30 and not (u.gear and u.gear[g.slot] == id) then
			cheap = if cheap == nil or id < cheap then id else cheap
		end
	end
	if cheap then
		u.money = 1
		pack.lifeLoops.join(sim, u).unit = 8 -- (what a year of theirs is worth: the bank's own measure)
		local row = sim:shopRow(u, cheap)
		local r = sim:buyGear(u, cheap)
		check(r ~= nil and u.money >= 0 and (u.loops.debt or 0) > 0 and row and row.later, "a shop that knows you lets you pay the rest later, and says so first", row and tostring(row.reason))
		local w = grown(17, 30)
		w.money = 1
		check(sim:buyGear(w, cheap) == nil, "and a shop that doesn't, won't")
	end
	-- the examiners
	local x = grown(18, 25, "hunter_d")
	open(x, door("exam"))
	local ask, often = ways.exam(x)
	open(x, door("exam", true))
	local ask2, often2 = ways.exam(x)
	check(ask < 1 and often > 1 and ask2 > 1 and often2 > 0, "an examiner who knows you calls sooner; one who doubts you asks for more, and still calls")
	-- somebody who comes, for a reason
	local y = grown(19, 30, "hunter_c")
	pack.lifeStory.year(sim, y, nil)
	open(y, door("person", nil, nil, "pal"))
	y.age += 2
	local slot = { tokens = { gScene = "A Gate." } }
	pack.memory.atGate(sim, y, slot)
	check(string.find(slot.tokens.gScene, "Because you did the thing", 1, true) ~= nil, "a person's door puts them at the tape, with the reason", slot.tokens.gScene)
	-- the wardrobe
	local z = grown(20, 25, "hunter_c")
	Loader.require(ctx.root.Engine.HunterWorld).state(z)
	z.gw.class = z.gw.class or "fighter"
	open(z, door("heirloom"))
	local rep = { entries = {} }
	z.age += 1
	ways.year(sim, z, rep)
	check(z.wy.doors[1].given ~= nil and rep.entries[#rep.entries] ~= nil and string.find(rep.entries[#rep.entries].text, "yours now", 1, true), "a weapon is handed down once there's a licence, and by whom is said", rep.entries[1] and rep.entries[1].text)
	-- it softens
	local q = grown(21, 30)
	open(q, door("guild", true))
	q.age += 8
	ways.year(sim, q, rep)
	check(ways.door(q, "guild") == nil, "a shut door is forgotten in the end")
end

-- ── the two players ──
-- kind, straight, bold, home first; and the other way about. What says nothing about them is
-- answered the same by both.
local function hash(s: string): number
	local h = 5381
	for i = 1, #s do
		h = (h * 33 + string.byte(s, i)) % 1000003
	end
	return h
end
local function player(side: number): (any, any, any, any) -> any
	return function(_life: any, ev: any, opts: any): any
		local best, bestN = nil, -math.huge
		for _, c in opts do
			local src = ev and ev.choices and ev.choices[c.index]
			local r = src and (src.result or src.win)
			local n = 0
			local way = type(r) == "table" and ways.wayOf(r)
			if way then
				n += (way.heart or 0) * 2 + (way.word or 0) * 1.5 + (way.nerve or 0)
			end
			local loop = type(r) == "table" and r.loop
			if type(loop) == "table" then
				n += ((loop.home or 0) - (loop.name or 0) - (loop.work or 0)) / 20
			end
			n = n * side - (hash((ev and ev.id or "") .. c.index) % 100) / 1000
			if n > bestN then
				best, bestN = c, n
			end
		end
		return best
	end
end
local function play(seed: number, side: number): (any, any)
	ctx.pick = player(side)
	local life = V.startLife(ctx, V.newProfile("Yoon"), seed, {})
	local rec = V.playLife(ctx, life, seed + 5, { maxAge = 66, people = true })
	ctx.pick = nil
	return life, rec
end
local function doorSet(life: any): { [string]: boolean }
	local s = {}
	for _, d in (life.wy and life.wy.doors) or {} do
		s[d.k .. ":" .. tostring(d.id or d.role or d.name) .. (if d.open then "+" else "-")] = true
	end
	return s
end
local function apart(a: { [string]: boolean }, b: { [string]: boolean }): (number, number, number)
	local both, all = 0, 0
	for k in a do
		all += 1
		if b[k] then
			both += 1
		end
	end
	for k in b do
		if not a[k] then
			all += 1
		end
	end
	return if all == 0 then 0 else 1 - both / all, all - both, all
end
local function after16(rec: any): { [string]: boolean }
	local s = {}
	for _, c in rec.cards do
		if c.age >= 16 then
			s[c.id] = true
		end
	end
	return s
end

print("5. the same life twice")
local told, late = 0, {}
do
	local la, ra = play(500, 1)
	local lb, rb = play(500, 1)
	local d = apart(after16(ra), after16(rb))
	check(d == 0 and la.age == lb.age, "the same answers give the same life", d)
	local sumCards, sumOwn, worst, diffEnd, diffWho, doorsN, doorsDiff, marked = 0, 0, 1, 0, 0, 0, 0, 0
	local long, longOwn = 0, 0
	for i = 1, PAIRS do
		local seed = 600 + i * 41
		local a, x = play(seed, 1)
		local b, y = play(seed, -1)
		local cards = apart(after16(x), after16(y))
		-- (not the dice: the cards and doors that only come because of what was chosen)
		local da, db = doorSet(a), doorSet(b)
		local dd, dn, dall = apart(da, db)
		sumCards += cards
		-- (a life that ended before thirty has answered too little to be somebody else's)
		if math.min(a.age, b.age) >= 30 then
			worst = math.min(worst, cards)
		end
		doorsN += dall
		doorsDiff += dn
		local wa, wb = ways.view(a), ways.view(b)
		local ea, eb = ways.ending(a), ways.ending(b)
		if ea ~= eb then
			diffEnd += 1
		end
		local names = function(v: any): string
			local t = {}
			for _, w in v or {} do
				table.insert(t, w.word)
			end
			return if #t == 0 then "nobody in particular" else table.concat(t, ", ")
		end
		if names(wa) ~= names(wb) then
			diffWho += 1
		end
		marked += (if wa then 1 else 0) + (if wb then 1 else 0)
		local ownA, ownB = 0, 0
		for id in a.history do
			ownA += if string.sub(id, 1, 3) == "wy_" then 1 else 0
		end
		for id in b.history do
			ownB += if string.sub(id, 1, 3) == "wy_" then 1 else 0
		end
		sumOwn += ownA + ownB
		-- (three years between two of them, from sixteen on: a life that ends at twenty-five has no room for any)
		if a.age >= 50 then
			long, longOwn = long + 1, longOwn + ownA
		end
		if b.age >= 50 then
			long, longOwn = long + 1, longOwn + ownB
		end
		print(string.format("        %d: cards %.0f%% apart, doors %d of %d; %s (%d cards of their own) / %s (%d)", seed, cards * 100, dn, dall, names(wa), ownA, names(wb), ownB))
		for _, life in { a, b } do
			for _, dr in (life.wy and life.wy.doors) or {} do
				told += 1
				if life.alive and not dr.felt and life.age - dr.age > 2 then
					table.insert(late, string.format("%d %s", seed, dr.name))
				elseif dr.felt and dr.k ~= "heirloom" and dr.felt - dr.age > 2 then
					table.insert(late, string.format("%d %s after %d", seed, dr.name, dr.felt - dr.age))
				end
			end
		end
	end
	check(worst >= 0.34, string.format("cards met after 16: %.0f%% apart on average, %.0f%% at the closest (at least a third)", 100 * sumCards / PAIRS, worst * 100))
	check(doorsN >= PAIRS * 4 and doorsDiff / math.max(1, doorsN) >= 0.6, string.format("%d of %d doors are different", doorsDiff, doorsN))
	-- (the cards ask for more kindness than cruelty: always choosing the cold answer often makes
	-- nobody in particular, and that's an ending too)
	check(diffWho >= PAIRS - 1 and marked >= PAIRS * 1.2, string.format("who they turned out to be differs in %d of %d; %d of %d are known for something", diffWho, PAIRS, marked, PAIRS * 2))
	check(diffEnd >= PAIRS * 0.8, string.format("and how it ends in %d of %d", diffEnd, PAIRS))
	check(long >= 3 and longOwn >= long * 3, string.format("%.1f cards only somebody like that gets, in a life that got to fifty (%.1f in all of them)", longOwn / math.max(1, long), sumOwn / (PAIRS * 2)))
end

print("4. it's felt")
check(#late == 0, string.format("all %d doors were told within two years", told), table.concat(late, "; "))
do
	local life = grown(30, 25)
	ways.open(sim, life, { k = "shop", name = "The market", line = "They know you.", why = "you did the thing" })
	local street = pack.lifeStreet
	local want = street.next(sim, life)
	local text = want and street.answer(sim, life, want.key, 1)
	check(want and string.sub(want.key, 1, 5) == "door:" and text and string.find(text, "Because you did the thing.", 1, true) and street.answer(sim, life, want.key, 1) == nil, "the city says it once, on the next visit", text)
	-- the four: each has a line for every kind of person, and never the same one twice while there are others
	pack.lifeStory.year(sim, life, nil)
	local heard, twice = {}, 0
	-- (somebody with a story of their own is a card, not a line: tests/street_tale_check has them)
	local lines: any = setmetatable({}, { __index = function(_, k)
		return string.sub(k, 1, 5) == "tale:"
	end })
	for _ = 1, 24 do
		local w = street.next(sim, life, lines)
		if w then
			local t = street.answer(sim, life, w.key, 1)
			if not t or string.find(t, "{", 1, true) then
				twice += 100
			elseif heard[t] then
				twice += 1
			end
			heard[t or ""] = true
		else
			life.age += 1
		end
	end
	check(twice <= 1 and V.size(heard) >= 6, string.format("%d different things your people say in the street", V.size(heard)), twice)
end

print("6. an old life")
do
	local life = grown(40, 40, "hunter_b")
	life.wy = nil
	local ok, err = pcall(function()
		for _ = 1, 4 do
			life.pending, life.queue = nil, {}
			Loader.ageUp(sim, life)
		end
		sim:view(life)
	end)
	check(ok, "a life from before it goes on", err)
end

print(if fails == 0 then "LIFE CHOICE CHECK OK" else fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
