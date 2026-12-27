--[[
	STORY YOU PLAY (Engine/Scenes, Engine/Hands): the rules of a card that's played, on the real
	engine with a card of each kind made for the test. What is checked:
		a talk goes where the words lead, is remembered, and never sends what lies ahead
		a clock has a choice for doing nothing
		looking round tells you a thing at a time, opens a choice, and there's no time for everything
		hands: the server plays the presses over itself; nonsense is turned away; nobody pressing at
		all, or leaving it to the life, still gets a fair result
		who first: the ones you reached second and the ones you never reached get theirs too
		the live server (playStrict) takes no shortcuts, and a half-played card survives a save
	lune run tests/scenes_check
]]

local V = require("./variety_lib")
local ctx = V.boot()
local sim, Engine = ctx.sim, ctx.Engine
local Scenes, Hands = Engine.Scenes, Engine.Hands
local failed, checks = 0, 0
local function check(name: string, ok: any, more: any?)
	checks += 1
	if not ok then
		failed += 1
	end
	print((if ok then "  ok    " else "  FAIL  ") .. name .. (if ok or more == nil then "" else "  (" .. tostring(more) .. ")"))
end

-- a card made for the test, and a life standing in front of it
local function card(e: any): any
	e.weight, e.once, e.title, e.text = 0, true, e.title or "A test", e.text or "Words."
	sim.eventsById[e.id] = e
	return e
end
local function life(age: number?): any
	local l = sim:newLife({ seed = 4711 })
	l.age = age or 30
	l.queue, l.scheduled, l.pending = {}, {}, nil
	return l
end
local function open(l: any, id: string): any
	l.pending, l.play = id, nil
	return sim:cardView(l).pending
end
local function find(p: any, words: string): any
	for _, c in p.choices do
		if string.find(c.label, words, 1, true) then
			return c
		end
	end
	return nil
end
local function has(t: any, words: string): boolean
	-- (anywhere in what was sent)
	if type(t) == "string" then
		return string.find(t, words, 1, true) ~= nil
	elseif type(t) == "table" then
		for k, v in t do
			if has(v, words) or has(k, words) then
				return true
			end
		end
	end
	return false
end

print("a talk")
do
	card({
		id = "t_talk",
		play = { kind = "talk", who = { name = "Mrs. Oh", age = 71 }, start = { { "t_known", "known" }, "a" }, nodes = {
			known = { say = "You again.", mood = "stern", replies = { { "Me again.", ends = 1 }, { "Sorry.", ends = 2 } } },
			a = { say = "Do I know you, {first}? I'm {who}.", mood = "curious", replies = {
				{ "You did once.", to = "b", warm = 1, note = "t_note" },
				{ "No.", to = "b", warm = -1 },
				{ "I have a badge.", ends = 3, requires = { flags = { "t_badge" } } },
			} },
			b = { say = "The secret is in the kettle.", mood = "smile", replies = {
				{ "Thank you.", ends = { { 1, 1 }, { -9, 2 } } },
				{ "I never liked tea.", ends = 2 },
			} },
		} },
		choices = {
			{ label = "She trusts you", result = { log = "She gave you the kettle.", setFlags = { "t_end1" } } },
			{ label = "She doesn't", result = { log = "She kept the kettle.", setFlags = { "t_end2" } } },
			{ label = "The badge", result = { log = "She saluted.", setFlags = { "t_end3" } } },
		},
	})
	local l = life()
	local p = open(l, "t_talk")
	check("it is sent as a talk: who, what they say, their mood", p.play and p.play.kind == "talk" and p.play.who.name == "Mrs. Oh" and p.play.mood == "curious" and p.play.who.appearance ~= nil)
	check("their words know your name and theirs", has(p.play.say, l.first) and has(p.play.say, "Mrs. Oh"), p.play.say)
	check("what you can say are the choices; what you can't isn't there", #p.choices == 2 and p.choices[1].index == 101 and p.choices[1].step == true, #p.choices)
	check("nothing about what lies ahead is sent", not has(p, "kettle") and not has(p, "t_end") and not has(p, "t_note"))
	check("two things to be said", p.play.n == 1 and p.play.of == 2, p.play.of)
	local r = sim:choose(l, 101)
	check("a step leaves the card up", r and r.step == true and l.pending == "t_talk")
	check("what you said is remembered", l.flags.t_note == true)
	p = sim:cardView(l).pending
	check("they answer, with another face", p.play.mood == "smile" and has(p.play.say, "kettle") and p.play.you == "You did once." and p.play.n == 2)
	check("and say so when they'll remember it", p.play.felt == "Mrs. Oh will remember that.", p.play.felt)
	-- (a save in the middle of it)
	local saved = Engine.Util.deepCopy(l)
	r = sim:choose(l, 101)
	check("it ends where it led: warm words, the good end", r and not r.step and l.flags.t_end1 and not l.flags.t_end2 and l.pending == nil and l.play == nil)
	r = sim:choose(saved, 102)
	check("a talk picked up from a save goes on where it was", r and saved.flags.t_end2 == true and saved.pending == nil)
	local cold = life()
	open(cold, "t_talk")
	sim:choose(cold, 102)
	sim:choose(cold, 101)
	check("the same last words after cold ones end otherwise", cold.flags.t_end2 == true and not cold.flags.t_end1)
	local badge = life()
	badge.flags.t_badge = true
	p = open(badge, "t_talk")
	check("what only some can say is there for them", #p.choices == 3)
	local again = life()
	again.flags.t_known = true
	p = open(again, "t_talk")
	check("a talk can begin by what happened before", p.play.say == "You again.")
	local nope, why = sim:choose(again, 107)
	check("something that isn't there can't be said", nope == nil and type(why) == "string")
end

print("the live server takes no shortcuts")
do
	sim.playStrict = true
	local l = life()
	open(l, "t_talk")
	local r = sim:choose(l, 1)
	check("an ending can't be asked for by its number", r == nil and l.pending == "t_talk")
	sim.playStrict = nil
	r = sim:choose(l, 1)
	check("(a tool or a test may)", r ~= nil and l.flags.t_end1 == true)
end

print("a clock")
do
	card({
		id = "t_clock", play = { kind = "clock", seconds = 10, late = 2, line = "Quick." },
		choices = { { label = "Run", result = { log = "You ran.", setFlags = { "t_ran" } } }, { label = "Stand there", result = { log = "You stood there.", setFlags = { "t_stood" } } } },
	})
	local l = life()
	local p = open(l, "t_clock")
	check("the seconds and the late choice are sent", p.play.seconds == 10 and p.play.late == 2 and #p.choices == 2)
	check("time's up: doing nothing is what happened", sim:choose(l, p.play.late) ~= nil and l.flags.t_stood == true)
end

print("looking round")
do
	card({
		id = "t_look", play = { kind = "look", most = 2, spots = {
			{ id = "kettle", name = "The kettle", say = "It's still warm.", at = { -2, 1 }, note = "t_warm" },
			{ id = "coat", name = "A coat", say = "There's a key in it.", at = { 0, 1 } },
			{ id = "door", name = "The door", say = "It's locked.", at = { 2, 1 } },
		} },
		choices = {
			{ label = "Leave", result = { log = "You left.", setFlags = { "t_left" } } },
			{ label = "Use the key", found = "coat", result = { log = "It opened.", setFlags = { "t_key" } } },
			{ label = "He's still here", found = { "kettle", "door" }, result = { log = "He was.", setFlags = { "t_here" } } },
		},
	})
	local l = life()
	local p = open(l, "t_look")
	check("three things to look at, one choice, no answers yet", #p.play.spots == 3 and find(p, "Leave") and not find(p, "Use the key") and not has(p, "still warm") and not has(p, "a key in it"))
	check("each can be pressed as a button too", find(p, "The kettle") and find(p, "The kettle").index == 201 and find(p, "The kettle").step == true)
	sim.playStrict = true
	check("what you haven't found can't be done", sim:choose(l, 2) == nil)
	sim.playStrict = nil
	check("looking leaves the card up", (sim:choose(l, 202) or {}).step == true)
	p = sim:cardView(l).pending
	check("it tells you, and opens a choice", has(p, "There's a key in it.") and find(p, "Use the key") ~= nil and find(p, "Use the key").fresh == true and not has(p, "still warm") and p.play.left == 1)
	check("the same thing isn't looked at twice", sim:choose(l, 202) == nil)
	sim:choose(l, 203)
	p = sim:cardView(l).pending
	check("two looks and no more", p.play.left == 0 and find(p, "The kettle") == nil and sim:choose(l, 201) == nil)
	check("a choice that needs both isn't there with one", find(p, "still here") == nil)
	check("and what you found can be used", sim:choose(l, 2) ~= nil and l.flags.t_key == true)
end

print("your own hands")
do
	-- somebody who can do it, and somebody who can't
	local function presses(plan: any, good: boolean): { number }
		local out = {}
		if plan.how == "hold" then
			local st, held = Hands.holdStart(), false
			for k = 1, plan.steps do
				-- (six times a second they press or let go: as quick as a thumb is)
				if k % 5 == 0 then
					local want = if good then st.at + st.v * 0.16 < Hands.band(plan, k + 3) else k % 45 < 10
					if want ~= held then
						held = want
						table.insert(out, k)
					end
				end
				Hands.holdStep(plan, st, held)
			end
		elseif plan.how == "beat" then
			for _, t in plan.beats do
				table.insert(out, math.floor((t + (if good then 0.05 else 0.42)) * 1000))
			end
		else
			for i, m in plan.line do
				if good or i < #plan.line * 0.3 then
					table.insert(out, math.floor(m[1] * 1000))
					table.insert(out, math.floor((m[2] + (if good then 0.03 else 0)) * 1000))
				end
			end
		end
		return out
	end
	for _, how in { "hold", "beat", "trace" } do
		local id = "t_" .. how
		card({
			id = id, play = { kind = "hands", how = how, stat = "strength", level = 2, seconds = 8, skin = "door", line = "Hold it.", button = "HOLD", ends = { good = 1, fair = 2, poor = 3 } },
			choices = { { label = "Good", result = { log = "Good.", setFlags = { "t_good" } } }, { label = "Fair", result = { log = "Fair.", setFlags = { "t_fair" } } }, { label = "Poor", result = { log = "Poor.", setFlags = { "t_poor" } } } },
		})
		local l = life()
		l.stats.strength = 40
		local p = open(l, id)
		check(how .. ": one choice, to let it play out, and what's needed to draw it", #p.choices == 1 and p.choices[1].index == 99 and type(p.play.seed) == "number" and p.play.skill == 0.4)
		local plan = Hands.plan({ how = p.play.how, level = p.play.level, seconds = p.play.seconds, shape = p.play.shape }, p.play.seed, p.play.skill)
		check(how .. ": the screen's plan is the server's", Hands.judge(plan, presses(plan, true)) >= Hands.GOOD, Hands.judge(plan, presses(plan, true)))
		sim:choose(l, 99, nil, presses(plan, true))
		check(how .. ": done well", l.flags.t_good == true and l.pending == nil)
		local bad = life()
		bad.stats.strength = 40
		open(bad, id)
		sim:choose(bad, 99, nil, presses(plan, false))
		check(how .. ": done badly is a story too", bad.flags.t_poor == true, Hands.judge(plan, presses(plan, false)))
		for name, raw in { ["a score"] = { 1.5 }, ["a word"] = { "good" }, ["far too much"] = table.create(2000, 5) } :: { [string]: any } do
			local odd = life()
			open(odd, id)
			check(how .. ": " .. name .. " is turned away, and the card stays", sim:choose(odd, 99, nil, raw) == nil and odd.pending == id)
		end
		-- nobody pressed anything: the life does it, by what it's good at
		local tally = { [10] = { 0, 0, 0 }, [90] = { 0, 0, 0 } }
		for stat, t in tally do
			for i = 1, 200 do
				local n = life()
				n.rng = Engine.Rng.seed(i * 7919)
				n.stats.strength = stat
				open(n, id)
				sim:choose(n, 99, nil, {})
				t[if n.flags.t_good then 1 elseif n.flags.t_fair then 2 else 3] += 1
			end
		end
		check(how .. ": left alone, the strong do better than the weak, and both get every end", tally[90][1] > tally[10][1] + 30 and tally[10][1] > 20 and tally[10][3] > 20 and tally[90][3] > 0, string.format("%d/%d/%d and %d/%d/%d", tally[10][1], tally[10][2], tally[10][3], tally[90][1], tally[90][2], tally[90][3]))
	end
	-- the band is wide enough for a child of nine with one thumb: slow hands still get through
	local slow = 0
	for seed = 1, 60 do
		local plan = Hands.plan({ how = "hold", level = 1, seconds = 8 }, seed * 31, 0.2)
		local st, held, raw = Hands.holdStart(), false, {}
		for k = 1, plan.steps do
			-- (they look four times a second)
			if k % 8 == 0 then
				local want = st.at < Hands.band(plan, k)
				if want ~= held then
					held = want
					table.insert(raw, k)
				end
			end
			Hands.holdStep(plan, st, held)
		end
		slow += if Hands.judge(plan, raw) >= Hands.FAIR then 1 else 0
	end
	check("slow hands hold an easy door most of the time", slow >= 48, slow .. " of 60")
end

print("who first")
do
	local function place(n: string): any
		return { label = n, result = { log = n .. " first.", setFlags = { "t_first_" .. n } }, second = { log = n .. " second.", setFlags = { "t_second_" .. n } }, missed = { log = n .. " alone.", setFlags = { "t_missed_" .. n } } }
	end
	card({ id = "t_first", play = { kind = "first", most = 2, at = { { who = { rel = "mother" }, line = "She's on the roof." }, { who = { name = "Mr. Do", age = 60 }, line = "He's on the stairs." } } }, choices = { place("roof"), place("stairs"), place("shop") } })
	local l = life()
	local p = open(l, "t_first")
	check("three places, time for two", #p.play.places == 3 and p.play.most == 2 and p.play.left == 2 and #p.choices == 3 and p.choices[1].step == true)
	check("nobody's 'missed' is sent", not has(p, "alone.") and not has(p, "second."))
	check("the first one leaves the card up", (sim:choose(l, 2) or {}).step == true)
	p = sim:cardView(l).pending
	check("the next one ends it", find(p, "roof") and not find(p, "roof").step and find(p, "stairs") == nil and find(p, "Only them") ~= nil and p.play.picks[1] == 2)
	local r = sim:choose(l, 3)
	check("first, second and never reached each get theirs", r and l.flags.t_first_stairs and l.flags.t_second_shop and l.flags.t_missed_roof and not l.flags.t_first_shop and not l.flags.t_missed_shop)
	local logged = false
	for _, e in r.entries do
		if e.kind == "event" and has(e.choice, "First: stairs. Then: shop") then
			logged = true
		end
	end
	check("and the log says who you went to", logged)
	local one = life()
	open(one, "t_first")
	check("nobody at all isn't an answer", sim:choose(one, 98) == nil)
	sim:choose(one, 1)
	sim:choose(one, 98)
	check("staying with the first is", one.flags.t_first_roof and one.flags.t_missed_stairs and one.flags.t_missed_shop and one.pending == nil)
end

print("no card is left half told")
do
	-- a headless player who presses anything gets through every kind of card
	for _, id in { "t_talk", "t_clock", "t_look", "t_hold", "t_first" } do
		local stuck = 0
		for i = 1, 40 do
			local l = life()
			l.rng = Engine.Rng.seed(i * 104729)
			open(l, id)
			local guard = 0
			while l.pending == id and guard < 20 do
				guard += 1
				local list = sim:cardView(l).pending.choices
				sim:choose(l, list[(i * guard) % #list + 1].index)
			end
			stuck += if l.pending == id then 1 else 0
		end
		check(id .. " always ends", stuck == 0, stuck)
	end
	local l = life()
	open(l, "t_look")
	sim:choose(l, 201)
	local other = open(l, "t_look")
	check("another card, another year: nothing is left over", #other.play.spots == 3 and l.play ~= nil)
	l.pending = "t_clock"
	sim:cardView(l)
	check("what was done belongs to its card", l.play.id == "t_clock" and next(l.play.seen) == nil)
end

print(string.format("scenes_check: %d checks, %d failed", checks, failed))
if failed > 0 then
	error("scenes_check failed")
end
