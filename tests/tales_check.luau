--[[
	THE SHORT STORIES YOU PLAY (Games/BitLeveling/Tales.luau, Events/Tale_*.luau).
		lune run tests/tales_check [lives] [seed]
	1. Every tale is walked on the real engine to every end it has: whatever you say, find, do with
	   your hands or let go by. Checked: 3 to 6 cards long, at least two real endings (their own words,
	   and something of their own left behind), something that comes back a year or more later, every
	   card, every choice and every grade of hands can happen, nothing leads to a card that isn't there
	   or can't come, and the people in it wear clothes that exist.
	2. No two are built the same: the way each is put together (which kinds of play, in which order).
	3. Lives are lived (12 unless told otherwise): how many tales one meets, how many cards it plays,
	   and that each stage of life has some without a flood.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local Loader = require("./loader")
local ctx = V.boot()
local sim, Engine, pack = ctx.sim, ctx.Engine, ctx.pack
local Util = Engine.Util
local Looks = Loader.require(ctx.root.Hunter.Looks)
local failed, checks = 0, 0
local function check(name: string, ok: any, more: any?)
	checks += 1
	if not ok then
		failed += 1
		print("  FAIL  " .. name .. (if more == nil then "" else "  (" .. tostring(more) .. ")"))
	end
end
local byId = sim.eventsById

-- ── 1. every way through each ──
-- a life that fits the tale's first card (the ages it asks for, licensed when it must be)
local function lifeFor(tale: any): any
	local e = byId[tale.first]
	local when = e.when or {}
	local slot = nil
	for _, s in pack.tales.SLOTS do
		if table.find(tale.slots, s.id) then
			slot = slot or s
		end
	end
	local l = sim:newLife({ seed = 90210 })
	l.age = math.max(when.minAge or 0, slot and slot.from or 0)
	l.year = l.age
	l.queue, l.scheduled, l.pending = {}, {}, nil
	for k, v in l.stats do
		if type(v) == "number" then
			l.stats[k] = math.max(v, 60)
		end
	end
	l.stats.money = 200
	if tale.dress then
		tale.dress(l)
	end
	for _, f in if type(when.flags) == "table" then when.flags elseif when.flags then { when.flags } else {} do
		l.flags[f] = true
	end
	if when.form then
		l.form = if type(when.form) == "table" then when.form[1] else when.form
	end
	return l
end

local function tl(id: string): boolean
	return string.sub(id, 1, 3) == "tl_"
end

local SHAPES: { [string]: string } = {}
local kinds: { [string]: number } = {}
for _, tale in pack.tales.LIST do
	local e0 = byId[tale.first]
	check(tale.id .. ": its first card is there", e0 ~= nil, tale.first)
	if not e0 then
		continue
	end
	local prefix = string.match(tale.first, "^(tl_%a+_)") or tale.first
	local cards, choicesMet, ends, order = {}, {}, {}, {}
	local later, longest, played = 0, 0, 0
	local walked, seen = 0, {}
	local start = lifeFor(tale)
	do
		local why = e0.when and { Engine.Conditions.check(e0.when, start, pack, { noChance = true }) } or { true }
		check(tale.id .. ": a life its age can be dealt it", why[1] == true, why[2])
	end
	-- (the same card with the same flags and the same talk so far was walked already)
	local function key(life: any, id: string): string
		local flags = {}
		for f, v in life.flags do
			if v and string.sub(f, 1, 3) == "tl_" then
				table.insert(flags, f)
			end
		end
		table.sort(flags)
		local st = life.play
		local more = ""
		if type(st) == "table" and st.id == id then
			local seenSpots = {}
			for s in st.seen do
				table.insert(seenSpots, s)
			end
			table.sort(seenSpots)
			more = tostring(st.node) .. "/" .. tostring(st.warm) .. "/" .. table.concat(seenSpots, ",") .. "/" .. table.concat(st.picks, ",")
		end
		-- (and what an earlier card of it has put off is still to come)
		local due = {}
		for _, s in life.scheduled do
			table.insert(due, s.event .. "@" .. tostring(s.age - life.age))
		end
		table.sort(due)
		return id .. "|" .. table.concat(flags, ",") .. "|" .. more .. "|" .. table.concat(due, ",")
	end
	local function walk(life: any, id: string, depth: number)
		local k = key(life, id)
		if seen[k] or walked > 6000 then
			longest = math.max(longest, depth)
			return
		end
		seen[k] = true
		walked += 1
		longest = math.max(longest, depth)
		local e = byId[id]
		if not e then
			check(tale.id .. ": leads to a card that's there", false, id)
			return
		end
		if e.when then
			local ok, why = Engine.Conditions.check(e.when, life, pack, { noChance = true })
			if not ok then
				check(tale.id .. ": " .. id .. " can come when it's due", false, why)
				return
			end
		end
		if not cards[id] then
			cards[id] = true
			table.insert(order, id)
			if e.play then
				played += 1
				kinds[e.play.kind] = (kinds[e.play.kind] or 0) + 1
			end
		end
		life.pending = id
		local list = {}
		if e.play and e.play.kind == "hands" then
			-- (each way it can go)
			for g, n in e.play.ends do
				table.insert(list, { index = n, grade = g })
			end
		else
			for _, c in sim:cardView(life).pending.choices do
				if c.enabled then
					table.insert(list, { index = c.index })
				end
			end
		end
		check(tale.id .. ": " .. id .. " has something to press", #list > 0)
		for _, pick in list do
			local l = Util.deepCopy(life)
			l.queue = {}
			local before = #l.scheduled
			local r, why = sim:choose(l, pick.index)
			if not r then
				check(tale.id .. ": " .. id .. " #" .. pick.index .. " can be pressed", false, why)
				continue
			end
			if r.step then
				walk(l, id, depth)
				continue
			end
			if pick.index < 98 then
				choicesMet[id .. "#" .. pick.index] = true
			end
			-- (a talk's or a clock's ending: which of the card's own choices it was, by its words)
			local entry = nil
			for _, en in r.entries do
				if en.kind == "event" and en.choice then
					entry = en.choice
				end
			end
			for i, c in e.choices do
				if entry and sim:render(l, c.label) == entry then
					choicesMet[id .. "#" .. i] = true
				end
			end
			if e.play and e.play.kind == "first" then
				for i in e.choices do
					choicesMet[id .. "#" .. i] = true
				end
			end
			-- what comes of it: the soonest first, and the rest of it is still to come after that
			local coming = {}
			for _, s in l.scheduled do
				if tl(s.event) then
					table.insert(coming, s)
				end
			end
			if #coming > before then
				later += 1
			end
			table.sort(coming, function(a, b)
				return a.age < b.age
			end)
			local nxt = nil
			if l.pending and tl(l.pending) then
				-- (shown right away: Sim:choose has opened it already)
				nxt = { id = l.pending, age = l.age }
			end
			for _, q in l.queue do
				if tl(q) then
					nxt = nxt or { id = q, age = l.age }
				end
			end
			if not nxt and coming[1] then
				local s = table.remove(coming, 1)
				nxt = { id = s.event, age = s.age }
			end
			if not nxt then
				ends[id .. "#" .. tostring(entry)] = true
			else
				local m = Util.deepCopy(l)
				m.queue, m.scheduled, m.play = {}, coming, nil
				m.year = (m.year or m.age) + (nxt.age - m.age)
				m.age = nxt.age
				walk(m, nxt.id, depth + 1)
			end
		end
	end
	walk(start, tale.first, 1)
	local nEnds = 0
	for _ in ends do
		nEnds += 1
	end
	check(tale.id .. ": three to six cards long", longest >= 3 and longest <= 6, longest)
	check(tale.id .. ": two real endings at least", nEnds >= 2, nEnds)
	check(tale.id .. ": something comes back a year later or more", later > 0)
	check(tale.id .. ": at least two of its cards are played", played >= 2, played)
	-- every card and every choice of it can happen
	for _, e in pack.events do
		if string.sub(e.id, 1, #prefix) == prefix then
			check(tale.id .. ": " .. e.id .. " can happen", cards[e.id] == true)
			for i, c in e.choices do
				check(tale.id .. ": '" .. tostring(c.label) .. "' can happen (" .. e.id .. ")", choicesMet[e.id .. "#" .. i] == true)
			end
			-- the people in it are dressed in things that exist
			local function dressed(where: string, who: any)
				for f, v in (who and who.look) or {} do
					local list = if f == "preset" then "PRESETS" else Looks.FIELDS[f]
					check(tale.id .. ": " .. where .. ": " .. f .. " = " .. tostring(v) .. " is something to wear", type(list) == "string" and (if string.find(list, "PALETTE", 1, true) then Looks.color(list, v) ~= nil else Looks.find(list, v) ~= nil))
				end
			end
			if e.play then
				dressed(e.id, e.play.who)
				for i, at in e.play.at or {} do
					dressed(e.id .. " " .. i, at.who)
				end
			end
		end
	end
	-- how it's put together
	local shape = {}
	for _, id in order do
		local e = byId[id]
		table.insert(shape, if e.play then e.play.kind .. (if e.play.kind == "hands" then ":" .. e.play.how else "") else "read")
	end
	local s = table.concat(shape, " ")
	check(tale.id .. ": built like no other", SHAPES[s] == nil, "the same as " .. tostring(SHAPES[s]) .. ": " .. s)
	SHAPES[s] = tale.id
	print(string.format("  %-10s %d cards, longest way %d, %d endings: %s", tale.id, #order, longest, nEnds, s))
end
local n = 0
for k, c in kinds do
	n += 1
	print("  played as " .. k .. ": " .. c)
end

-- ── 3. in lives ──
local LIVES = tonumber(process.args[1]) or 12
local seed0 = tonumber(process.args[2]) or 70
local STAGES = { { "childhood", 0, 12 }, { "school", 13, 21 }, { "the climb", 22, 35 }, { "the peak", 36, 55 }, { "old", 56, 200 } }
if LIVES > 0 then
	local sum, long, tales, plays = {}, 0, 0, 0
	local most, met = 0, {}
	for _, s in STAGES do
		sum[s[1]] = { lives = 0, played = 0, none = 0 }
	end
	local profile = nil
	for i = 1, LIVES do
		-- (four lives to a player: what the last ones met comes less)
		if (i - 1) % 4 == 0 then
			profile = V.newProfile("Yoon")
		end
		local life = V.startLife(ctx, profile, seed0 + i * 37, {})
		local rec = V.playLife(ctx, life, seed0 + i * 37, { maxAge = 90, people = true })
		if V.recordDeath and not life.alive then
			pcall(V.recordDeath, ctx, profile, life)
		end
		local at: { [string]: number } = {}
		local here = 0
		local perYear: { [number]: number } = {}
		for _, c in rec.cards do
			local e = byId[c.id]
			if e and e.play then
				plays += 1
				here += 1
				perYear[c.age] = (perYear[c.age] or 0) + 1
				for _, s in STAGES do
					if c.age >= s[2] and c.age <= s[3] then
						at[s[1]] = (at[s[1]] or 0) + 1
					end
				end
			end
			if tl(c.id) then
				local id = string.match(c.id, "^tl_(%a+)_")
				if id then
					met[id] = (met[id] or 0) + (if string.sub(c.id, -2) == "_1" then 1 else 0)
				end
			end
		end
		local dealt = 0
		for _ in (life.tales and life.tales.dealt) or {} do
			dealt += 1
		end
		tales += dealt
		for _, k in perYear do
			most = math.max(most, k)
		end
		local lived = life.age or 0
		if lived >= 60 then
			long += 1
		end
		for _, s in STAGES do
			if lived >= s[3] or (s[1] == "old" and lived >= 66) then
				local t = sum[s[1]]
				t.lives += 1
				t.played += at[s[1]] or 0
				if (at[s[1]] or 0) == 0 then
					t.none += 1
				end
			end
		end
		print(string.format("  life %d: died at %d, %d cards, %d tales dealt, %d cards played", i, lived, #rec.cards, dealt, here))
	end
	print(string.format("  a life: %.1f tales, %.1f cards played, at most %d played cards in a year", tales / LIVES, plays / LIVES, most))
	for _, s in STAGES do
		local t = sum[s[1]]
		if t.lives > 0 then
			print(string.format("  %-10s %.1f played cards a life (%d lives, %d with none)", s[1], t.played / t.lives, t.lives, t.none))
		end
	end
	local names = {}
	for id, k in met do
		table.insert(names, id .. " " .. k)
	end
	table.sort(names)
	print("  tales begun: " .. table.concat(names, ", "))
	if process.args[3] == "strict" or #pack.tales.LIST >= 12 then
		check("a year never plays more than three", most <= 3, most)
		for _, s in STAGES do
			local t = sum[s[1]]
			if t.lives >= 6 then
				local avg = t.played / t.lives
				check(s[1] .. ": about two or three played cards", avg >= 1.4 and avg <= 5, string.format("%.1f", avg))
				check(s[1] .. ": nearly everybody meets one", t.none / t.lives <= 0.3, t.none .. " of " .. t.lives)
			end
		end
	end
end

print(string.format("tales_check: %d tales, %d checks, %d failed", #pack.tales.LIST, checks, failed))
if failed > 0 then
	process.exit(1)
end
