--[[
	THE SHORT STORIES YOU PLAY (Games/BitLeveling/Tales.luau, Events/Tale_*.luau).
		lune run tests/tales_check [lives] [seed]
	1. Every tale is walked on the real engine to every end it has: whatever you say, find, do with
	   your hands or let go by. Checked: 3 to 6 cards long, at least two real endings (their own words,
	   and something of their own left behind), something that comes back a year or more later, every
	   card, every choice and every grade of hands can happen, nothing leads to a card that isn't there
	   or can't come, and the people in it wear clothes that exist.
	2. No two are built the same: the way each is put together (which kinds of play, in which order).
	3. Lives are lived (12 unless told otherwise): how often one has a moment (a year with a card that
	   is played in it). Two or three at school, then one every four to six years; never two years
	   running; and the cards about the family still come in more than a third of the years.
	(the ones that start with somebody in the walked city are two cards long, and these lives never
	walk: tests/street_tale_check. So is the one an island sends to whoever was there, tests/
	island_last_check: it is walked with everything that can have happened out there)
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

-- what comes to a life from outside its years, and what it may have done to be sent it
local SENT: { [string]: { { string } } } = {
	salt = { { "isle_sw" }, { "isle_sw", "isle_sw_birk" }, { "isle_sw", "isle_sw_min" }, { "isle_sw", "isle_sw_birk", "isle_sw_min", "isle_sw_both" } },
	kettle = { { "isle_kh" }, { "isle_kh", "isle_kh_drum" }, { "isle_kh", "isle_kh_sabine", "isle_kh_marn", "isle_kh_both", "isle_kh_drum" } },
	tangerine = { { "isle_jj" }, { "isle_jj", "isle_jj_sixth" }, { "isle_jj", "isle_jj_boram" }, { "isle_jj", "isle_jj_boram", "isle_jj_cloud", "isle_jj_both", "isle_jj_sixth" } },
}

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
	for _, done in SENT[tale.id] or { {} } do
		local l = Util.deepCopy(start)
		for _, f in done do
			l.flags[f] = true
		end
		seen = {}
		walk(l, tale.first, 1)
	end
	local short = byId[tale.first].street or SENT[tale.id] ~= nil
	local nEnds = 0
	for _ in ends do
		nEnds += 1
	end
	if short then
		check(tale.id .. ": the street or an island, and what comes of it", longest == 2 and #tale.slots == 0, longest)
	else
		check(tale.id .. ": three to six cards long", longest >= 3 and longest <= 6, longest)
	end
	check(tale.id .. ": two real endings at least", nEnds >= 2, nEnds)
	check(tale.id .. ": something comes back a year later or more", later > 0)
	check(tale.id .. ": enough of its cards are played", played >= (if short then 1 else 2), played)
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
-- (a moment is a year with a card you play in it, whoever wrote it, and all that follows straight on)
local LIVES = tonumber(process.args[1]) or 12
local seed0 = tonumber(process.args[2]) or 70
-- (the files whose cards are about the family: these stories mustn't push them out)
local FAMILY = { Act_Family = true, House_Stories = true, Life_Family = true, Loop_Home = true, WS_Family = true, Family_Acts = true, Family_Alone = true, Family_Big = true, Family_Days = true, Family_Last = true, Family_Near = true, Family_Next = true }
local STAGES = { { "childhood", 5, 12 }, { "school", 13, 21 }, { "the climb", 22, 35 }, { "the peak", 36, 55 }, { "old", 56, 200 } }
if LIVES > 0 then
	local sum, tales, plays, cards, special = {}, 0, 0, 0, 0
	local most, met = 0, {}
	local years, moments, apart, farewells, row = 0, 0, {}, 0, {}
	local grownYears, grown = 0, 0 -- (from twenty-two on)
	local homeYears = 0
	for _, s in STAGES do
		sum[s[1]] = { lives = 0, moments = 0, years = 0, none = 0 }
	end
	local function urgent(id: string): boolean
		local meta = pack.family and pack.family.META[id]
		return meta ~= nil and meta.act ~= nil
	end
	local profile = nil
	for i = 1, LIVES do
		-- (four lives to a player: what the last ones met comes less)
		if (i - 1) % 4 == 0 then
			profile = V.newProfile("Yoon")
		end
		local life = V.startLife(ctx, profile, seed0 + i * 37, {})
		-- (a card that can be read as well: was it played? the engine's own word for it)
		local wasPlayed: { [string]: boolean } = {}
		local choose = sim.choose
		sim.choose = function(self: any, l: any, ...)
			local e = if l == life and l.pending then byId[l.pending] else nil
			if e and e.play then
				wasPlayed[e.id] = wasPlayed[e.id] or Engine.Scenes.plays(self, l, e)
			end
			return choose(self, l, ...)
		end
		local rec = V.playLife(ctx, life, seed0 + i * 37, { maxAge = 90, people = true })
		sim.choose = choose
		if V.recordDeath and not life.alive then
			pcall(V.recordDeath, ctx, profile, life)
		end
		local perYear: { [number]: number } = {}
		local last: { [number]: string } = {}
		local home: { [number]: boolean } = {}
		for _, c in rec.cards do
			local e = byId[c.id]
			cards += 1
			special += if e and e.special then 1 else 0
			if e and FAMILY[tostring(e.source)] and not home[c.age] then
				home[c.age] = true
				homeYears += 1
			end
			if e and e.play and wasPlayed[c.id] then
				plays += 1
				perYear[c.age] = (perYear[c.age] or 0) + 1
				last[c.age] = (last[c.age] or "") .. " " .. c.id
				if urgent(c.id) then
					farewells += 1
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
		local lived = life.age or 0
		local ages = {}
		for age, k in perYear do
			most = math.max(most, k)
			table.insert(ages, age)
		end
		table.sort(ages)
		moments += #ages
		years += math.max(0, lived - 4)
		grownYears += math.max(0, lived - 21)
		for _, age in ages do
			grown += if age >= 22 then 1 else 0
		end
		for k = 2, #ages do
			local gap = ages[k] - ages[k - 1]
			table.insert(apart, gap)
			if gap < 2 then
				local farewell = false
				for id in string.gmatch(last[ages[k]] .. last[ages[k - 1]], "%S+") do
					farewell = farewell or urgent(id)
				end
				table.insert(row, { farewell = farewell, what = string.format("life %d, %d:%s, %d:%s", i, ages[k - 1], last[ages[k - 1]], ages[k], last[ages[k]]) })
			end
		end
		for _, s in STAGES do
			local t = sum[s[1]]
			local here = 0
			for _, age in ages do
				here += if age >= s[2] and age <= s[3] then 1 else 0
			end
			if lived >= s[3] or (s[1] == "old" and lived >= 66) then
				t.lives += 1
				t.moments += here
				t.years += math.min(lived, s[3]) - s[2] + 1
				t.none += if here == 0 then 1 else 0
			end
		end
		if LIVES <= 40 then
			print(string.format("  life %d: died at %d, %d cards, %d tales dealt, %d moments (%s)", i, lived, #rec.cards, dealt, #ages, table.concat(ages, " ")))
		end
	end
	table.sort(apart)
	local every = years / math.max(1, moments)
	local waits = 0
	for _, r in row do
		waits += if r.farewell then 1 else 0
	end
	print(string.format("  %d lives, %.0f cards a life. A life: %.1f tales begun, %.1f moments (%.1f cards played), one every %.1f years", LIVES, cards / LIVES, tales / LIVES, moments / LIVES, plays / LIVES, every))
	print(string.format("  from one moment to the next: half within %d years, nine in ten within %d, the longest %d; at most %d cards in one", apart[math.ceil(#apart * 0.5)] or 0, apart[math.ceil(#apart * 0.9)] or 0, apart[#apart] or 0, most))
	print(string.format("  two years running: %d of %d, %d of them because of a farewell (farewells played: %d)", #row, #apart, waits, farewells))
	local after, home = grownYears / math.max(1, grown), 100 * homeYears / math.max(1, years)
	print(string.format("  from twenty-two on one every %.1f years. Special cards: one in %.1f. A card about the family in %.0f %% of the years", after, cards / math.max(1, special), home))
	for _, s in STAGES do
		local t = sum[s[1]]
		if t.lives > 0 then
			print(string.format("  %-10s %.1f moments a life, one every %.1f years (%d lives, %d with none)", s[1], t.moments / t.lives, t.years / math.max(1, t.moments), t.lives, t.none))
		end
	end
	local names = {}
	for id, k in met do
		table.insert(names, id .. " " .. k)
	end
	table.sort(names)
	print("  tales begun: " .. table.concat(names, ", "))
	for _, r in row do
		if not r.farewell then
			check("never two years running", false, r.what)
		end
	end
	check("a moment is never more than four cards", most <= 4, most)
	if LIVES >= 12 then
		local school = sum.school
		if school.lives >= 8 then
			local n = school.moments / school.lives
			check("two or three at school", n >= 1.8 and n <= 3.2, string.format("%.1f", n))
		end
		check("then one every four to six years", after >= 3.9 and after <= 6.2, string.format("%.1f", after))
		check("the family has a card in more than a third of the years", home >= 34, string.format("%.0f %%", home))
		for _, s in STAGES do
			local t = sum[s[1]]
			if t.lives >= 6 then
				check(s[1] .. ": nearly everybody meets one", t.none / t.lives <= 0.2, t.none .. " of " .. t.lives)
			end
		end
	end
end

print(string.format("tales_check: %d tales, %d checks, %d failed", #pack.tales.LIST, checks, failed))
if failed > 0 then
	process.exit(1)
end
