--[[
	ONE LIFE, ONE STORY: the chapters, what a life remembers, and how much a year holds
	(Games/BitLeveling/LifeStory.luau, Memory.luau, Events/Life_*.luau; docs/STORY.md).
		lune run tests/life_story_check [lives a class]
	1. THE CARDS: every card of the life's own story is found by its director, reads well (short,
	   no bare {token}), has at least two answers, and nothing before 13 takes Vitality
	2. A CHAPTER ALWAYS HAS A GOAL: seeded lives of every kind (E, C, A, a civilian, a life born
	   before the Gates, a world that lets them go) always have a NEXT GOAL with words and a why,
	   chapters come in order, and the same goal never stays up for more than five years
	3. THE PAYOFFS: lives that get old enough reach the promise, the walk home, the rival's turn,
	   the cost, the long night, the morning after and the last story, and the mystery ends
	4. MEMORY: what a choice or a Gate did is remembered, comes back by name, and decides who
	   comes on the long night (and nobody is remembered who was never met)
	5. THE CAP: at most one Gate asked for a year and two in any five, a year has room for three
	   cards, no card comes twice in a life, and few goals are Gate errands
	6. TWO LIVES OF ONE CLASS ARE TWO STORIES
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local api = pack.lifeStory
local Loader = require("./loader")
local LS = Loader.require(ctx.root.Games.BitLeveling.LifeStory)
local N = tonumber(process.args[1]) or 3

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
local function starts(s: any, p: string): boolean
	return type(s) == "string" and string.sub(s, 1, #p) == p
end

-- ── 1. the cards ──
print("1. the cards")
local own, ownCount = {}, 0
do
	local bad = {}
	for _, e in pack.events do
		if starts(e.source, "Life_") then
			own[e.id] = e
			ownCount += 1
			if not api.isOwn(e.id) then
				table.insert(bad, e.id .. ": the director doesn't know it")
			end
			if utf8.len(e.text) > 330 then
				table.insert(bad, string.format("%s: %d characters", e.id, utf8.len(e.text)))
			end
			if #e.choices < 2 then
				table.insert(bad, e.id .. ": one answer")
			end
			for _, c in e.choices do
				local r = c.result or c.win
				if not r or type(r.log) ~= "string" or r.log == "" then
					table.insert(bad, e.id .. "/" .. c.label .. ": nothing comes of it")
				end
				if not r or type(r.page) ~= "string" then
					table.insert(bad, e.id .. "/" .. c.label .. ": no page for the Story so far")
				end
				-- (a card a child can meet: the first two chapters)
				if starts(e.id, "ls_promise") or starts(e.id, "ls_walk") or string.match(e.id, "^ls[kr]_%a+_1$") then
					if r and type(r.vitality) == "number" and r.vitality < 0 then
						table.insert(bad, e.id .. ": hurts a child")
					end
				end
			end
		end
	end
	local deadly = {}
	for _, e in pack.events do
		if (e.weight or 10) > 0 and ((e.when and e.when.minAge) or 0) < 13 then
			for _, c in e.choices or {} do
				if (c.lose and c.lose.cause) or (c.result and c.result.cause) then
					table.insert(deadly, e.id)
				end
			end
		end
	end
	check(#deadly == 0, "nothing that can take a life comes to a child", table.concat(deadly, " "))
	-- STATS, JOBS AND BUILDS open ways of their own (Hunter/Attributes.BUILDS, Conditions.build)
	local Attributes = Loader.require(ctx.root.Hunter.Attributes)
	local opens, jobs, statWays = {}, 0, 0
	for _, e in own do
		local free = 0
		for _, c in e.choices do
			local q = c.requires
			if q == nil then
				free += 1
			else
				for _, b in (if type(q.build) == "table" then q.build else {}) do
					opens[b] = true
				end
				jobs += if q.career then 1 else 0
				statWays += if q.min and q.min.money == nil then 1 else 0
			end
		end
		if free < 2 then
			table.insert(bad, e.id .. ": fewer than two answers anyone can give")
		end
	end
	local shut, unknown = {}, table.clone(opens)
	for _, b in Attributes.BUILDS do
		unknown[b.id] = nil
		if not opens[b.id] then
			table.insert(shut, b.id)
		end
	end
	check(#shut == 0 and next(unknown) == nil, string.format("every named build has a way of its own somewhere (%d builds); %d ways need a stat, %d a job", #Attributes.BUILDS, statWays, jobs), table.concat(shut, " ") .. " / " .. tostring((next(unknown))))
	local issues = ctx.Engine.Validate.run(pack)
	check(#issues.errors == 0, "the pack validates", issues.errors[1])
	check(ownCount >= 90, string.format("%d cards of the life's own story", ownCount))
	check(#bad == 0, "every one reads well and leads somewhere", table.concat(bad, "; "))
end

-- ── the lives ──
local weights = pack.hunterWorld.awakening.rankDay.weights
local stock = table.clone(weights)
local LET = { "e", "d", "c", "b", "a", "s" }
-- (every card that would hand out a licence: a civilian here says no to all of them)
local function licenceWay(life: any, index: number): boolean
	local e = sim.eventsById[life.pending]
	local c = e and e.choices and e.choices[index]
	for _, r in { (c and c.result) or false, (c and c.win) or false, (c and c.lose) or false } do
		if type(r) == "table" and r.setFlags and table.find(r.setFlags, "licensed") then
			return true
		end
	end
	return false
end
-- (a word the game forgot to fill in, on any card a player is shown, would reach them as "{gRank}")
local BARE: { string } = {}
local view = sim.cardView
local kindNow = "e"
sim.cardView = function(self: any, life: any)
	local v = view(self, life)
	if v.pending then
		local shown = tostring(v.pending.title) .. "|" .. tostring(v.pending.text)
		for _, c in v.pending.choices do
			shown ..= "|" .. tostring(c.label)
		end
		local bare = string.match(shown, "{%w+}")
		if bare then
			table.insert(BARE, tostring(life.pending) .. " " .. bare)
		end
	end
	if v.pending and kindNow == "civ" then
		for _, c in v.pending.choices do
			if licenceWay(life, c.index) then
				c.enabled = false
			end
		end
	end
	-- (the world lets the Gates go, in the lives that are about that)
	if v.pending and kindNow == "quiet" and life.pending == "cn_rewrite" and #v.pending.choices > 1 then
		v.pending.choices[1].enabled = false
	end
	return v
end
-- what the year's own draw was (what the player looks for in the city doesn't count against it)
local track: any = nil
local direct = api.direct
api.direct = function(self: any, life: any)
	local before = #life.queue
	direct(self, life)
	if track then
		table.insert(track.years, { age = life.age, drawn = before, cards = table.clone(life.queue) })
		for id, n in life.ls.wait or {} do
			track.wait[id] = math.max(track.wait[id] or 0, n)
		end
	end
end
local ageUp = sim.ageUp
sim.ageUp = function(self: any, life: any, ...)
	local r, e = ageUp(self, life, ...)
	if track and life.alive then
		local g = pack.opening.nextGoal(self, life, nil)
		table.insert(track.goals, { age = life.age, id = g and g.id, text = g and g.text, why = g and g.why, ch = life.ls and life.ls.ch })
	end
	return r, e
end

-- (a civilian stays one: the DO tab's own way to a licence is shut too)
local state = sim.activityState
sim.activityState = function(self: any, life: any, act: any)
	if kindNow == "civ" and act.id == "bl_register" then
		return true, false, "Not this life"
	end
	return state(self, life, act)
end

local LIVES = {}
local kinds = { "e", "c", "a", "civ", "before", "quiet" }
for _, k in kinds do
	for i = 1, N do
		kindNow = k
		for j = 1, 6 do
			weights[j] = if table.find(LET, k) then (if LET[j] == k then 1 else 0) else stock[j]
		end
		track = { years = {}, goals = {}, wait = {}, kind = k }
		local life = V.startLife(ctx, V.newProfile("Yoon"), 100 + i * 37 + #LIVES * 13, { era = if k == "before" then "before" elseif k == "quiet" then "first_gen" else nil })
		if k == "quiet" then
			-- (a life in which the world was rewritten when it was young)
			life.flags.world_rewritten = true
		end
		local seenMem = {}
		track.life = life
		track.rec = V.playLife(ctx, life, 900 + i * 7 + #LIVES, { maxAge = 72, people = true })
		track.seenMem = seenMem
		table.insert(LIVES, track)
		track = nil
	end
end
for j = 1, 6 do
	weights[j] = stock[j]
end

-- ── 2. goals ──
print("2. a chapter always has a goal")
do
	local missing, order, stuck, gateGoals, goals = {}, {}, {}, 0, 0
	for i, t in LIVES do
		local last, run, ch = nil, 0, 0
		for _, g in t.goals do
			goals += 1
			if type(g.text) ~= "string" or g.text == "" or type(g.why) ~= "string" or g.why == "" or string.find(g.text .. g.why, "{", 1, true) then
				table.insert(missing, string.format("%s life %d at %d: %s / %s", t.kind, i, g.age, tostring(g.text), tostring(g.why)))
			end
			if (g.ch or 0) < ch or (g.ch or 0) > ch + 1 then
				table.insert(order, string.format("%s life %d at %d: chapter %d after %d", t.kind, i, g.age, g.ch or 0, ch))
			end
			ch = math.max(ch, g.ch or 0)
			if g.text == last then
				run += 1
			else
				last, run = g.text, 1
			end
			if run == 7 then
				table.insert(stuck, string.format("%s life %d at %d: %s", t.kind, i, g.age, g.text))
			end
			if string.find(g.text, "Gate", 1, true) then
				gateGoals += 1
			end
		end
	end
	check(#missing == 0, string.format("%d years, every one with a goal and a reason", goals), missing[1])
	check(#order == 0, "the chapters come in order, one at a time", order[1])
	check(#stuck == 0, "no goal stays up for more than six years", table.concat(stuck, "; "))
	check(gateGoals / goals <= 0.1, string.format("goals that ask for a Gate: %d of %d years (at most one in ten)", gateGoals, goals))
end

-- (a build's way opens with the build, and only with it)
do
	local life = sim:newLife({ seed = 4242, birthEra = "under" })
	life.queue, life.pending, life.age = {}, "lc_q_piano", 30
	local function open(): boolean
		for _, c in sim:view(life).pending.choices do
			if c.label == "Carry it down yourself" then
				return c.enabled == true
			end
		end
		return false
	end
	life.buildOn = nil
	local without = open()
	life.buildOn = "fareye"
	local wrong = open()
	life.buildOn = "breaker"
	check(not without and not wrong and open(), "a build's own way through a scene opens with that build, and only with it")
end

-- ── 3. payoffs ──
print("3. the arcs reach their payoffs")
do
	local need = {
		{ "the promise", 13, { "ls_promised" }, 0.9 }, { "the walk home from Rank Day", 36, { "WALK" }, 0.8 },
		{ "the rival's turn", 40, { "ls_rival_ally", "ls_rival_even", "ls_rival_enemy" }, 0.75 }, { "the cost", 50, { "COST" }, 0.8 },
		{ "the long night", 64, { "ls_night_held", "ls_night_out", "ls_night_lost" }, 0.75 }, { "the morning after", 64, { "ls_peak_done" }, 0.75 },
		{ "the last story", 72, { "ls_ended" }, 0.7 }, { "the opening's mystery", 64, { "ot_done" }, 0.7 },
	}
	for _, n in need do
		local reached, got = 0, 0
		local miss = {}
		for i, t in LIVES do
			local life = t.life
			local skip = (n[3][1] == "WALK" or n[1] == "the opening's mystery") and t.kind == "quiet"
			if t.rec.age >= n[2] and not skip then
				reached += 1
				local ok = false
				for _, f in n[3] do
					if f == "WALK" then
						for id in life.history do
							ok = ok or starts(id, "ls_walk_")
						end
					elseif f == "COST" then
						ok = life.ls.cost ~= nil and life.history[life.ls.cost] ~= nil
					else
						ok = ok or life.flags[f] == true
					end
				end
				if ok then
					got += 1
				else
					table.insert(miss, t.kind .. i)
				end
			end
		end
		check(reached == 0 or got / reached >= n[4], string.format("%s: %d of the %d lives that got that far", n[1], got, reached), table.concat(miss, " "))
	end
	local pages, rec = 0, 0
	for _, t in LIVES do
		if t.rec.age >= 60 then
			rec += 1
			pages += #api.storyPages(t.life)
		end
	end
	check(rec == 0 or pages / rec >= 6, string.format("the Story so far has a page for %.1f of the 8 chapters by the end", pages / math.max(1, rec)))
end

-- ── 4. memory ──
print("4. what a life did is remembered")
do
	local Memory = pack.memory
	local life = sim:newLife({ seed = 777, birthEra = "under" })
	life.queue, life.pending = {}, nil
	life.age, life.year = 30, life.year + 30
	sim:setForm(life, "hunter_c", {})
	life.flags.licensed = true
	-- a Gate in the street, held
	local HW = ctx.HW
	local who = nil
	for k = 1, 8 do
		HW.addHistory(life, { kind = "city", role = "held", won = true, rank = 2, place = "the fish market", alive = true })
		Memory.digest(sim, life)
		life.mem.gateAge = nil
		who = Memory.find(life, { k = "saved" })[1]
		if who then
			break
		end
	end
	check(who ~= nil and who.where == "the fish market" and who.who ~= nil, "a street that was held leaves somebody with a name", who and who.who)
	-- their card, by name
	if who then
		life.age += 4
		life.mem.now = who.n
		sim:forceEvent(life, "mem_saved_1")
		local v = sim:view(life)
		local text = v.pending and v.pending.text or ""
		check(string.find(text, who.who, 1, true) ~= nil and string.find(text, "ish market", 1, true) ~= nil and string.find(text, "Four years ago", 1, true) ~= nil, "and years later they come back by name, with the place and how long it's been", text)
		sim:choose(life, 1)
		local rel = who.rel and sim:relationById(life, who.rel)
		check(rel and rel.first == who.who and rel.kind == "friend", "and can become one of your people")
	end
	-- a Gate says who's there because of it
	life.mem.allyAge = nil
	local slotOf = { tokens = { gScene = "Phones up." } }
	local line = Memory.atGate(sim, life, slotOf)
	check(line ~= nil and who and string.find(line, who.who, 1, true) ~= nil and slotOf.ally ~= nil, "a later Gate says they're at the tape", line)
	life.stats[sim.vital] = 20
	Memory.afterGate(sim, life, slotOf.ally, false, nil)
	check(life.stats[sim.vital] > 20, "and they get you out when it goes wrong")
	-- the long night: who comes is who was helped
	local alone = api.crewOf(sim, life)
	for k = 1, 9 do
		Memory.add(sim, life, { k = "kind", what = "someone with a ladder", where = "the stairs" })
	end
	life.flags.ls_fc_people = true
	local many = api.crewOf(sim, life)
	check(#many.list > #alone.list and many.size == "many", string.format("the long night: %d come to a life that helped, %d to one that hadn't", #many.list, #alone.list), many.text)
	check(utf8.len(many.text) <= 260, "and the card stays short", many.text)
	-- it isn't given: some lives have a street full of people, some don't
	local sizes = { many = 0, few = 0, none = 0 }
	local licensed = 0
	for _, t in LIVES do
		local crew = t.life.ls.crew
		if crew then
			sizes[crew.size] += 1
		end
		licensed += if t.kind == "civ" and t.life.flags.licensed then 1 else 0
	end
	check(licensed == 0, "the civilians here really never took the license", licensed)
	check(N < 3 or (sizes.many > 0 and sizes.few + sizes.none > 0), string.format("the long night differs: a full street %d times, a few people %d, nobody much %d", sizes.many, sizes.few, sizes.none))
	-- in played lives: every memory card was about somebody, and plenty come back
	local echoes, lives, empty = 0, 0, {}
	for i, t in LIVES do
		if t.rec.age >= 50 then
			lives += 1
			for id in t.life.history do
				if starts(id, "mem_") then
					echoes += 1
				end
			end
			for _, x in (t.life.mem and t.life.mem.list) or {} do
				if x.k ~= "deed" and (x.who == nil or x.who == "") then
					table.insert(empty, t.kind .. i .. ":" .. x.k)
				end
			end
		end
	end
	check(#empty == 0, "every memory has a name", table.concat(empty, " "))
	check(lives == 0 or echoes / lives >= 3, string.format("%.1f memories come back in a long life", echoes / math.max(1, lives)))
	-- the lives' memory is plain and small
	local worst = 0
	for _, t in LIVES do
		worst = math.max(worst, #((t.life.mem and t.life.mem.list) or {}))
	end
	check(worst <= 40, "a life keeps 40 memories at most", worst)
end

-- ── 5. the cap ──
print("5. how much a year holds")
do
	-- nothing stands in line for good: what a life began is told while it still matters
	local late, held, line = {}, 0, {}
	for _, t in LIVES do
		for id, n in t.wait do
			held += 1
			if n >= 7 then
				local k = string.match(id, "^%a+_%a*") or id
				late[k] = math.max(late[k] or 0, n)
				line[#line + 1] = id
			end
		end
	end
	local worst = {}
	for k, n in late do
		table.insert(worst, k .. " " .. n)
	end
	table.sort(worst)
	check(#line <= math.max(2, held * 0.02), string.format("of %d cards that had to wait, %d waited more than six years", held, #line), table.concat(worst, ", "))
	local over, five, crowd, years, cards, gates, twice = {}, {}, {}, 0, 0, 0, {}
	for i, t in LIVES do
		local at = {}
		for _, y in t.years do
			if y.age >= 16 then
				years += 1
			end
			local n = 0
			for _, id in y.cards do
				if y.age >= 16 then
					cards += 1
				end
				if api.asksGate(id) then
					n += 1
					gates += 1
				end
			end
			if n > 0 then
				table.insert(at, y.age)
			end
			if n > 1 then
				table.insert(over, string.format("%s%d at %d", t.kind, i, y.age))
			end
			local soft = 0
			for _, id in y.cards do
				-- (bd_: a birthday you put something away on comes on top: nine in a whole life, Birthday.luau)
				if not (starts(id, "bd_") or starts(id, "cn_") or starts(id, "ws_") or starts(id, "ot_") or starts(id, "aw_") or starts(id, "rd_") or starts(id, "sp_") or starts(id, "ls") or starts(id, "station_")) then
					soft += 1
				end
			end
			if soft > 3 then
				table.insert(crowd, string.format("%s%d at %d: %d (%s)", t.kind, i, y.age, #y.cards, table.concat(y.cards, " ")))
			end
		end
		for a = 1, #at - 2 do
			if at[a + 2] - at[a] < LS.GATE_CAP.window then
				table.insert(five, string.format("%s%d at %d", t.kind, i, at[a + 2]))
			end
		end
		-- (the same card twice in a life: only Gates, mourning and things the player asked for)
		local seen = {}
		-- (as the player saw them: a card that was dealt and never came up hasn't been met)
		for _, c in t.rec.cards do
			local id = c.id
			local e = sim.eventsById[id]
			if e then
				if seen[id] and (e.once or (e.weight or 10) > 0) and not e.always and not api.asksGate(id) then
					table.insert(twice, string.format("%s in a %s life, at %s and %s", id, t.kind, tostring(seen[id]), tostring(c.age)))
				end
				seen[id] = c.age or true
			end
		end
	end
	check(#over == 0, "never two Gates asked for in one year", over[1])
	check(#five == 0, string.format("never more than %d in any %d years", LS.GATE_CAP.inWindow, LS.GATE_CAP.window), five[1])
	check(gates / math.max(1, cards) <= 0.2, string.format("Gates are %d of the %d cards of grown lives (%.0f%%, at most 20%%)", gates, cards, 100 * gates / math.max(1, cards)))
	check(#crowd == 0, "a year has room for three", crowd[1])
	check(#twice == 0, "nothing comes twice in a life", twice[1])
	check(#BARE == 0, "every word is filled in on every card a player is shown", BARE[1])
	check(cards / years >= 1.2 and cards / years <= 3.2, string.format("%.1f cards a grown year", cards / years))
end

-- ── the islands ──
print("   the islands are one rare event")
do
	-- how many lives Saltwind is coming to, and what comes before it
	local dealt, n, both = 0, 0, 0
	for i = 1, 400 do
		local life = sim:newLife({ seed = 50000 + i * 17, birthEra = "under" })
		life.age = 13
		life.year += 13
		pack.worldStory.year(sim, life, sim.newReport())
		n += 1
		dealt += if life.ws.isleY then 1 else 0
		both += if life.ws.isleY and life.ws.isleHeardY then 1 else 0
	end
	check(dealt / n > 0.15 and dealt / n < 0.35 and both == 0, string.format("Saltwind comes to %d of %d lives; the rest only hear of it", dealt, n))
	local bare, went = {}, 0
	for i, t in LIVES do
		local h = t.life.history
		local dark = h.ws_isle_dark_h or h.ws_isle_dark_c
		if dark then
			went += 1
			if not (h.ws_salt_3 and h.ws_salt_3 < dark) then
				table.insert(bare, t.kind .. i)
			end
		end
	end
	check(#bare == 0, string.format("never without its signs first (%d lives here had it)", went), table.concat(bare, " "))
	-- a life made to have it: the three signs, a year apart, and then the call
	local life = nil
	for i = 1, 60 do
		local l = sim:newLife({ seed = 90000 + i * 31, birthEra = "under" })
		l.age = 13
		l.year += 13
		pack.worldStory.year(sim, l, sim.newReport())
		if l.ws.isleY then
			life = l
			break
		end
	end
	local order = {}
	if life then
		life.scheduled = {}
		for _ = 1, 12 do
			life.age += 1
			life.year += 1
			life.scheduled = {}
			pack.worldStory.year(sim, life, sim.newReport())
			for _, s in life.scheduled do
				if starts(s.event, "ws_salt_") or starts(s.event, "ws_isle_dark") then
					table.insert(order, s.event)
					if starts(s.event, "ws_salt_") then
						life.flags[s.event] = true
					end
				end
			end
			if #order > 0 and starts(order[#order], "ws_isle_dark") then
				break
			end
		end
	end
	check(#order == 4 and order[1] == "ws_salt_1" and order[2] == "ws_salt_2" and order[3] == "ws_salt_3" and starts(order[4], "ws_isle_dark"), "a rumor, the news, someone you know, and then the call", table.concat(order, " "))
	-- and no card that comes by chance takes anyone to an island
	local loose = {}
	for _, e in pack.events do
		if (e.weight or 10) > 0 and not (e.when and e.when.flags) then
			for _, c in e.choices or {} do
				local words = string.lower(tostring(c.label))
				if string.find(words, "island", 1, true) and not string.find(words, "look up", 1, true) or string.find(words, "ferry", 1, true) then
					table.insert(loose, e.id)
				end
			end
		end
	end
	check(#loose == 0, "no card that comes by chance takes anyone to an island", table.concat(loose, " "))
end

-- ── 6. two lives ──
print("6. two lives of one class are two stories")
do
	local worst, sum, n = 0, 0, 0
	for a = 1, #LIVES do
		for b = a + 1, #LIVES do
			if LIVES[a].kind == LIVES[b].kind then
				local d = V.overlap(V.cardSet(LIVES[a].rec), V.cardSet(LIVES[b].rec))
				worst = math.max(worst, d)
				sum += d
				n += 1
			end
		end
	end
	check(n == 0 or sum / n <= 0.4, string.format("two lives of a class share %.0f%% of their cards (worst %.0f%%)", 100 * sum / math.max(1, n), 100 * worst))
	-- the spine itself: the family, the rival, the promise and the cost aren't the same set
	local sets, same, all = {}, 0, 0
	for _, t in LIVES do
		local ls = t.life.ls
		if not ls.cost then
			continue -- (it ended before it got there)
		end
		all += 1
		local key = tostring(ls.kinLine) .. "/" .. tostring(ls.rivalLine) .. "/" .. tostring(ls.cost)
		same += if sets[key] then 1 else 0
		sets[key] = true
	end
	check(same <= math.max(1, all * 0.3), string.format("%d of %d lives have a family, a rival and a cost nobody else had", all - same, all))
end

if fails > 0 then
	print(string.format("\n%d check(s) failed", fails))
	process.exit(1)
end
print("\nOK")
