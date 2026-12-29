--[[
	THE OPENING (BitLeveling: Games/BitLeveling/Opening.luau, OpeningData.luau,
	Events/Opening_Threads.luau, server/Opening.luau's daily goals: Games/BitLeveling/DailyGoals).
		lune run tests/opening_check
	  1. the words: every thread has five beats and three endings, every ending a keepsake, every
	     card is there, every tie renders for every kind of family
	  2. every life gets the opening card at birth (the day the Gates opened, its family's tie, a
	     mystery), its words all filled in; every thread turns up across births
	  3. the first reward: answering the opening card pays a starter goal, once
	  4. beats at their ages in headless lives: Rank Day (and the licence with it), sixteen, the twenties, the payoff
	  5. every payoff is reachable: each ending of each thread rewards and leaves its keepsake
	  6. NEXT GOAL always has words, and moves on as goals are met (and the skip to the exam
	     brings the Rank Day beat with the rank card)
	  7. what the next life inherits: a keepsake, an open mystery handed on (not forever), an heir
	     carrying it on; the end of a life says what's still open
	  8. daily goals: three a day, they count, reward once, and reset with the day
	Exit code 1 on any failure.
]]

local process = require("@lune/process")
local V = require("./variety_lib")

local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local api = pack.opening
local D = api and api.D

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg)
	if not ok then
		failures += 1
		if detail and detail ~= "" then
			print("        " .. detail)
		end
	end
end
if not api then
	check(false, "pack.opening is installed")
	process.exit(1)
end

local function render(life: any, text: string): string
	return sim:render(life, text)
end
local function goalEntries(life: any): number
	local n = 0
	for _, e in life.log do
		if e.celebrate == "goal" then
			n += 1
		end
	end
	return n
end

-- ── 1. the words ──
print("1. the words")
do
	local bad = {}
	local cards = 0
	for _, tid in D.THREAD_ORDER do
		local t = D.THREADS[tid]
		for n = 0, 4 do
			local b = t.beats[n]
			local id = api.cardId(tid, n)
			if not b then
				table.insert(bad, tid .. " has no beat " .. n)
			elseif not sim.eventsById[id] then
				table.insert(bad, id .. " is not a card")
			else
				cards += 1
				local ev = sim.eventsById[id]
				if (ev.weight or 0) ~= 0 then
					table.insert(bad, id .. " can be drawn at random")
				end
				if #b.choices < 2 then
					table.insert(bad, id .. " has one choice")
				end
			end
		end
		local endings = 0
		for _, c in t.beats[4].choices do
			if c.ending and c.keep and D.KEEPSAKES[c.keep] then
				endings += 1
			else
				table.insert(bad, tid .. ": an ending without a keepsake")
			end
		end
		if endings < 3 then
			table.insert(bad, tid .. " has " .. endings .. " endings")
		end
	end
	check(#bad == 0 and cards == #D.THREAD_ORDER * 5, string.format("%d threads, %d cards, three endings each with a keepsake", #D.THREAD_ORDER, cards), table.concat(bad, "; "))
	check(#D.THREAD_ORDER >= 5, "at least five threads")
	-- every era has ties, and every tie renders for every kind of family
	local eras = { before = 0, gate = 0, after = 0 }
	local left = {}
	for _, t in D.TIES do
		for e in t.eras do
			eras[e] += 1
		end
		for _, kin in { "your mother", "your father", "your grandmother" } do
			local fake = { op = { tie = t.id, kin = kin, lost = "your uncle" }, bornYear = 5, age = 0 }
			local w = api.words(fake)
			if string.find(w.opTie, "{", 1, true) or w.opTie == "" then
				table.insert(left, t.id)
			end
		end
	end
	check(eras.before >= 2 and eras.gate >= 2 and eras.after >= 2, string.format("ties for every era (before %d, the Gate year %d, after %d)", eras.before, eras.gate, eras.after))
	check(#left == 0, "every tie renders its words", table.concat(left, ", "))
end

-- ── 2. every life gets the opening card ──
print("2. the opening card at birth")
local data = V.newProfile("Hollin")
do
	local missing, unfilled, long, threads, ties, eras = {}, {}, {}, {}, {}, {}
	local births = 0
	for i = 1, 36 do
		local era = ({ "first_gen", "gate_year", "under", nil })[(i % 4) + 1]
		local life = V.startLife(ctx, data, 9100 + i * 37, { era = era })
		births += 1
		local op = life.op
		local want = op and op.thread and api.cardId(op.thread, 0)
		if not (want and life.pending == want) then
			table.insert(missing, string.format("seed %d: pending %s", i, tostring(life.pending)))
		else
			local v = sim:view(life)
			local text = (v.pending and v.pending.text) or ""
			if string.find(text, "{", 1, true) or text == "" then
				table.insert(unfilled, text)
			end
			if utf8.len(text) and utf8.len(text) > 340 then
				table.insert(long, string.format("%d: %s", utf8.len(text), text))
			end
			threads[op.thread] = (threads[op.thread] or 0) + 1
			ties[op.tie or "none"] = true
			eras[api.eraOf(life)] = true
		end
		-- (walk away from it: the next birth is a new life, as a player starting over)
		sim:kill(life, nil, "Walked away from this life")
		V.recordDeath(ctx, data, life)
		-- (a fresh mystery for each, here: what's handed on is part 7)
		data.opening = nil
	end
	check(#missing == 0, string.format("all %d births open on the opening card", births), table.concat(missing, "; "))
	check(#unfilled == 0, "the opening card's words are all filled in", unfilled[1])
	check(#long == 0, "the opening card stays short (340 characters at most)", long[1])
	local seen = 0
	for _ in threads do
		seen += 1
	end
	check(seen == #D.THREAD_ORDER, string.format("every thread turns up across births (%d of %d)", seen, #D.THREAD_ORDER))
	local tieCount = 0
	for _ in ties do
		tieCount += 1
	end
	check(tieCount >= 6 and not ties.none, string.format("the family's tie varies (%d kinds), and every life has one", tieCount))
	check(eras.before and eras.gate and eras.after, "births before, at and after the first Gate")
end

-- ── 3. the first reward ──
print("3. the first reward")
do
	data = V.newProfile("Marrow")
	local life = V.startLife(ctx, data, 4242)
	local ng = sim:view(life).nextGoal
	check(ng and ng.id == "open" and ng.text ~= "", "at birth, NEXT GOAL says to read the family's story", ng and ng.text)
	local luck = life.stats.luck
	local report = sim:choose(life, 1)
	check(report ~= nil and life.flags.ot_open, "answering the opening card opens the thread")
	check(goalEntries(life) == 1 and (life.op.goals or {}).open == 0, "the first starter goal pays at once (a 'Goal done' banner)")
	check(life.stats.luck > luck or life.stats.willpower ~= nil, "the opening's choice and the goal raise a stat")
	local ng2 = sim:view(life).nextGoal
	check(ng2.id == "year", "then NEXT GOAL says to age up", ng2.text)
	local tease = false
	for _, e in life.log do
		if type(e.text) == "string" and string.find(e.text, "orb will read you", 1, true) then
			tease = true
		end
	end
	check(tease or string.find(ng2.why or "", "orb", 1, true), "Rank Day is teased from the start", ng2.why)
	-- (a goal pays once: another look doesn't pay it again)
	sim:checkAmbitions(life, sim.newReport())
	check(goalEntries(life) == 1, "a starter goal pays only once")
end

-- ── 4 and 6. beats at their ages, and the NEXT GOAL as a life goes on ──
print("4. beats at their ages (headless lives)")
local lives = {}
do
	data = V.newProfile("Ostrander")
	local wrong, reached, payoffs, goalless, seqs = {}, 0, 0, {}, {}
	for i = 1, 8 do
		local life = V.startLife(ctx, data, 5300 + i * 101, { era = if i % 3 == 0 then "first_gen" else nil })
		-- (NEXT GOAL at every age: recorded as the life is played)
		local seq, last = {}, nil
		local orig = sim.ageUp
		local function look()
			local g = sim:view(life).nextGoal
			if not (g and type(g.text) == "string" and g.text ~= "" and type(g.why) == "string" and g.why ~= "") then
				table.insert(goalless, string.format("life %d at %d", i, life.age))
			elseif g.id ~= last then
				last = g.id
				table.insert(seq, g.id)
			end
		end
		look()
		sim.ageUp = function(self: any, l: any, ...: any)
			local r, err = orig(self, l, ...)
			if l == life then
				look()
			end
			return r, err
		end
		V.playLife(ctx, life, 77 + i, { maxAge = 40 })
		sim.ageUp = orig
		seqs[i] = seq
		table.insert(lives, life)
		local op = life.op
		local at = function(n: number): number?
			return life.history[api.cardId(op.thread, n)]
		end
		local rankAt = nil
		for id, age in life.history do
			if string.sub(id, 1, 12) == "aw_rankday_" or id == "aw_leveler" then
				rankAt = age
			end
		end
		if at(0) ~= 0 then
			table.insert(wrong, string.format("life %d: opening at %s", i, tostring(at(0))))
		end
		if at(1) and rankAt and at(1) ~= rankAt then
			table.insert(wrong, string.format("life %d: Rank Day beat at %d, Rank Day at %d", i, at(1), rankAt))
		end
		if at(2) and (at(2) < 16 or at(2) < (at(1) or 0) + 2) then
			table.insert(wrong, string.format("life %d: license beat at %d", i, at(2)))
		end
		if at(3) and (at(3) < 21 or at(3) > 32) then
			table.insert(wrong, string.format("life %d: twenties beat at %d", i, at(3)))
		end
		if at(4) and at(4) < 30 then
			table.insert(wrong, string.format("life %d: payoff at %d", i, at(4)))
		end
		if life.alive and life.age >= 40 then
			reached += 1
			if not at(3) then
				table.insert(wrong, string.format("life %d: alive at 40 and no twenties beat", i))
			end
		end
		if life.flags.ot_done then
			payoffs += 1
			if not (op.keep and D.KEEPSAKES[op.keep]) then
				table.insert(wrong, string.format("life %d: a payoff without a keepsake", i))
			end
		end
		if not life.alive then
			V.recordDeath(ctx, data, life)
		end
		data.opening = nil
	end
	check(#wrong == 0, "every beat came at its age", table.concat(wrong, "; "))
	-- (how many get to 40 is the Gates' business: a player who says yes to everything at random loses about
	-- four lives in ten before it. Whoever gets there has their payoff)
	check(payoffs >= 1 and payoffs >= reached * 0.75, string.format("payoffs happen in played lives (%d of 8, %d reached 40)", payoffs, reached))
	print("6. NEXT GOAL as a life goes on")
	check(#goalless == 0, "NEXT GOAL always has words and a reason", table.concat(goalless, ", "))
	local moved, order = 0, {}
	for i, seq in seqs do
		if #seq >= 4 then
			moved += 1
		end
		order[i] = table.concat(seq, ">")
	end
	check(moved >= 7, string.format("NEXT GOAL moves on as goals are met (%d of 8 lives saw 4 or more)", moved), order[1])
	local firstSteps = 0
	for _, seq in seqs do
		-- (the licence comes with the rank: the first Gate is what's next)
		local r, l = table.find(seq, "rank"), table.find(seq, "gate") or table.find(seq, "licence")
		if seq[1] == "open" and r and l and r < l then
			firstSteps += 1
		end
	end
	check(firstSteps >= 7, string.format("the first steps come in order: the story, Rank Day, the first Gate (%d of 8)", firstSteps), order[1])
end

-- NEXT GOAL, step by step on a made-up life
do
	local life = sim:newLife({ seed = 777, birthEra = "under" })
	life.queue = {}
	-- (the opening's own order, as a save from before the chapters has it; what the chapters say
	-- in between is tests/life_story_check)
	life.ls = nil
	local function g(extra: any?): any
		return api.nextGoal(sim, life, extra)
	end
	life.flags.ot_open = true
	life.age = 13
	life.flags.rank_day, life.flags.aw_done = true, true
	check(g().id == "licence" and g().action == nil and string.find(g().text, "card", 1, true), "13, and the orb's card unanswered: answer it", g().text)
	life.form = "hunter_c"
	check(g().id == "licence" and g().action == "getLicence", "ranked, no license: NEXT GOAL is GET MY LICENSE, one tap", g().text)
	life.flags.licensed = true
	life.age = 17
	check(g().id == "gate", "licensed: clear your first Gate", g().text)
	life.jr = { c = { w = { 1, 0, 0, 0, 0, 0 } } }
	check(g({ level = 9, free = 5, missing = 9, total = 12 }).id == "points", "a handful of free skill points: spend them")
	-- (every level brings a point: one or two may not hide the way to the next rank)
	life.form = "hunter_e"
	check(g({ level = 14, free = 1, missing = 40, total = 60 }).id == "rankup", "a point left over and an open skill tree: still the way to the next rank", g({ level = 14, free = 1, missing = 40, total = 60 }).text)
	life.form = "hunter_c"
	life.flags.up_ready_1 = true
	check(g().id == "upgrade", "the constellation is full: take the UPGRADE trial")
	life.flags.up_ready_1 = nil
	check(g().id == "gates3", "after the first Gate: three Gates", g().text)
	life.jr.c.w = { 3, 0, 0, 0, 0, 0 }
	life.age = 14
	check(g().id ~= "guild", "at 14 no guild signs you: nobody is sent to one", g().id)
	life.age = 17
	local at17 = g()
	check(at17.id == "guild" or at17.id == "rankup", "three Gates at 17: join a guild, or the next rank", at17.id)
	life.form = "hunter_a"
	check(g().id == "guild", "no rank that is sure to come: join a guild", g().id)
	life.gd = life.gd or {}
	life.career = "guild_hunter"
	check(g({ level = 70, free = 0, missing = 3, total = 12 }).id == "tree", "level 70 and stars left: fill the skill tree for an UPGRADE", g({ level = 70, free = 0, missing = 3, total = 12 }).text)
	life.career = "guild_hunter"
	check(g().id == "mystery", "in a guild: the mystery", g().text)
	life.flags.ot_done = true
	local last = g()
	check(last.id == "journal" or last.id == "live", "and then the Journal (or a word to live well)", last.text)
	life.alive = false
	check(g().id == "over" and g().text ~= "", "a life that's over still has words")
end

-- the skip to the exam brings the Rank Day beat with the rank card
do
	local life = sim:newLife({ seed = 31337, birthEra = "under" })
	-- (answer the opening card, then skip to the exam at 12, as handlers.skipChildhood does)
	sim:advance(life, sim.newReport())
	while life.pending do
		sim:choose(life, 1)
	end
	life.year += 11 - life.age
	life.age = 11
	local report = sim:ageUp(life, true)
	local queued = table.find(life.queue, api.cardId(life.op.thread, 1)) ~= nil or life.pending == api.cardId(life.op.thread, 1)
	check(report ~= nil and life.flags.rank_day and queued, "skipping to the exam: the Rank Day beat comes with the rank card")
end

-- ── 5. every payoff is reachable ──
print("5. every payoff is reachable")
do
	local bad, n = {}, 0
	for _, tid in D.THREAD_ORDER do
		for i, c in D.THREADS[tid].beats[4].choices do
			local life = sim:newLife({ seed = 600 + n, birthEra = "under", thread = tid })
			n += 1
			if life.op.thread ~= tid then
				table.insert(bad, tid .. ": not dealt when asked for")
				continue
			end
			life.queue, life.pending = {}, nil
			for _, f in { "ot_open", "ot_b1", "ot_b2", "ot_b3" } do
				life.flags[f] = true
			end
			life.age = 40
			life.op.at = { [0] = 0, [1] = 12, [2] = 16, [3] = 24 }
			api.year(sim, life, nil)
			sim:advance(life, sim.newReport())
			if life.pending ~= api.cardId(tid, 4) then
				table.insert(bad, string.format("%s: the payoff didn't come (pending %s)", tid, tostring(life.pending)))
				continue
			end
			local before = table.clone(life.stats)
			local money = life.money
			local report = sim:choose(life, i)
			local gained = life.money > money or (life.maxHealthBonus or 0) > 0
			for k, v in life.stats do
				if v > (before[k] or 0) then
					gained = true
				end
			end
			if not (report and life.flags.ot_done and life.flags["ot_end_" .. tid .. "_" .. c.ending]) then
				table.insert(bad, tid .. "/" .. c.ending .. ": the ending's flags")
			elseif not gained then
				table.insert(bad, tid .. "/" .. c.ending .. ": no reward")
			elseif life.op.keep ~= c.keep then
				table.insert(bad, string.format("%s/%s: keepsake %s, not %s", tid, c.ending, tostring(life.op.keep), c.keep))
			end
		end
	end
	check(#bad == 0, string.format("all %d endings reward and leave their keepsake", n), table.concat(bad, "; "))
end

-- ── 7. what the next life inherits ──
print("7. what the next life inherits")
do
	data = V.newProfile("Quill")
	-- a finished thread: its keepsake
	local life = V.startLife(ctx, data, 8080)
	while life.pending do
		sim:choose(life, 1)
	end
	for _, f in { "ot_b1", "ot_b2", "ot_b3", "ot_done" } do
		life.flags[f] = true
	end
	local k = D.THREADS[life.op.thread].beats[4].choices[1]
	life.flags["ot_end_" .. life.op.thread .. "_" .. k.ending] = true
	sim:checkAmbitions(life, sim.newReport())
	check(life.op.keep == k.keep, "a payoff's keepsake is kept on the life")
	sim:kill(life, sim.newReport(), "Old age")
	local ending = sim:view(life).opening
	check(ending and ending.ending and #ending.ending.next >= 1 and string.find(ending.ending.next[1], D.KEEPSAKES[k.keep].name, 1, true), "the end of the life says what the next one gets", ending and ending.ending and ending.ending.next[1])
	V.recordDeath(ctx, data, life)
	check(data.opening and data.opening.last and data.opening.last.keep == k.keep, "the keepsake is saved with the profile")
	local stat, amount = next(D.KEEPSAKES[k.keep].result)
	local nextLife = V.startLife(ctx, data, 8081)
	local from = nextLife.op.from
	local logged = false
	for _, e in nextLife.log do
		if type(e.text) == "string" and string.find(e.text, "From your last life", 1, true) then
			logged = true
		end
	end
	check(from and from.kind == "keep" and from.id == k.keep and logged, string.format("the next life is born with it (%s, +%d %s) and is told so", D.KEEPSAKES[k.keep].name, amount, stat))
	check(sim:view(nextLife).opening.from ~= nil, "the life screen shows what was handed down")
	sim:kill(nextLife, sim.newReport(), "Walked away from this life")
	V.recordDeath(ctx, data, nextLife)
	data.opening.last = nil
	local again = V.startLife(ctx, data, 8082)
	check(again.op.from == nil, "a keepsake is for one life only")

	-- an open mystery is handed on: the same thing, named on the opening card
	sim:kill(again, sim.newReport(), "Walked away from this life")
	local open = sim:view(again).opening
	check(open and open.ending and #open.ending.open >= 1, "the end of a life says what's still open", open and open.ending and open.ending.open[1])
	V.recordDeath(ctx, data, again)
	local thread = again.op.thread
	local handed = V.startLife(ctx, data, 8083)
	local text = (sim:view(handed).pending or {}).text or ""
	check(handed.op.thread == thread and handed.op.from and handed.op.from.kind == "handed" and string.find(text, "once belonged to", 1, true) ~= nil, "an open mystery is handed on to the next life, and its card says whose it was", text)
	-- (not forever: after two lives in a row, a new one)
	sim:kill(handed, sim.newReport(), "Walked away from this life")
	V.recordDeath(ctx, data, handed)
	local twice = V.startLife(ctx, data, 8084)
	check(twice.op.thread == thread and twice.op.from and twice.op.from.count == 2, "handed on a second time")
	sim:kill(twice, sim.newReport(), "Walked away from this life")
	V.recordDeath(ctx, data, twice)
	local fresh = V.startLife(ctx, data, 8085)
	check(fresh.op.from == nil, "but not a third: a fresh mystery")

	-- an heir carries it on from where the parent left it
	local parent = V.startLife(ctx, data, 8086)
	while parent.pending do
		sim:choose(parent, 1)
	end
	parent.flags.ot_b1 = true
	local kid = nil
	for _, rel in parent.relations do
		if rel.kind == "child" then
			kid = rel
		end
	end
	if not kid then
		table.insert(parent.relations, { id = parent.nextRelId, kind = "child", first = "Wren", last = parent.last, age = 22, bond = 70, alive = true, look = parent.look })
		kid = parent.relations[#parent.relations]
		parent.nextRelId += 1
	end
	parent.age = 50
	sim:kill(parent, sim.newReport(), "Old age")
	local ends = sim:view(parent).opening.ending
	check(ends and string.find(ends.open[1] or "", kid.first, 1, true) ~= nil, "the end names the heir who still carries it", ends and ends.open[1])
	V.recordDeath(ctx, data, parent)
	local heirLife = sim:newLifeFromHeir(parent, kid.id, 4321)
	pack.legacy.onLifeStart(sim, heirLife, data, sim.newReport())
	check(heirLife and heirLife.op and heirLife.op.thread == parent.op.thread and heirLife.flags.ot_b1, "an heir carries the mystery on from the parent's step")
	check(api.nextAge(heirLife) ~= nil and api.nextAge(heirLife) > heirLife.age - 1, "and its next part is still ahead", tostring(api.nextAge(heirLife)))
end

-- ── 8. daily goals ──
print("8. daily goals")
do
	local DailyMod = pack.dailyGoals
	if not DailyMod then
		check(false, "pack.dailyGoals is installed")
	else
		local profile: any = {}
		local day = 20000
		local st = DailyMod.ensure(profile, day)
		check(#st.goals == 3, "three goals a day")
		local ids = {}
		for _, g in st.goals do
			ids[g.id] = true
			check(type(g.text) == "string" and g.text ~= "" and (g.need or 0) >= 1, "a goal says what to do: " .. tostring(g.text))
		end
		local same = DailyMod.ensure(profile, day)
		check(same == st, "the same day keeps the same goals")
		-- count the first goal to done: it pays once
		local g1 = st.goals[1]
		local paid = {}
		for _ = 1, g1.need + 2 do
			for _, p in DailyMod.bump(profile, day, g1.event, 1) do
				table.insert(paid, p)
			end
		end
		check(g1.done and #paid == 1, "a goal done pays once", tostring(#paid))
		check((profile.glow or 0) >= 1, "its reward lands on the profile")
		-- all three: the bonus
		local before = profile.glow or 0
		local rolls = profile.rolls or 0
		for _, g in st.goals do
			for _ = 1, g.need do
				DailyMod.bump(profile, day, g.event, 1)
			end
		end
		check(st.bonusPaid and (profile.glow or 0) > before and (profile.rolls or 0) > rolls, "all three done: the bonus")
		-- a new day: new goals, counts back to zero
		local tomorrow = DailyMod.ensure(profile, day + 1)
		local fresh = true
		for _, g in tomorrow.goals do
			if g.done or (g.have or 0) > 0 then
				fresh = false
			end
		end
		check(tomorrow.day == day + 1 and fresh and not tomorrow.bonusPaid, "a new day resets them")
		local differ = false
		for _, g in tomorrow.goals do
			if not ids[g.id] then
				differ = true
			end
		end
		check(differ, "and they're not the same three every day")
		local view = DailyMod.view(profile, day + 1, (day + 1) * 86400 + 3600)
		check(view and #view.goals == 3 and view.resetIn ~= nil, "the client's view: the goals and when they reset", view and view.resetIn)
	end
end

print(if failures == 0 then "\nall opening checks passed" else string.format("\n%d opening check(s) FAILED", failures))
process.exit(if failures == 0 then 0 else 1)
