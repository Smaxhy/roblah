--[[
	WHO COMES BACK (Games/BitLeveling/Returns.luau, Events/Returns_Cards.luau).
		lune run tests/returns_check
	1. THE WORDS: every card is found, says what you did and when, is short, has two or three answers
	2. BOTH WAYS: the same life answers the other way, and another card comes years later; what it
	   leaves (a friend at a Gate, a weapon, papers on top or at the bottom of the pile) is different
	2b. THE LONG NIGHT: a friend and a rival kept close each do one thing; sent away, their place is
	   empty, by name and age, and the Gate goes worse
	3. IT'S RARE: one card in two years, none twice, nobody is met in a Gate as a child, and it saves
	Exit code 1 on any failure.
]]
local process = require("@lune/process")
local serde = require("@lune/serde")
local V = require("./variety_lib")
local ctx = V.boot()
local sim, pack = ctx.sim, ctx.pack
local HW = require("./loader").require(ctx.root.Engine.HunterWorld)
local Party = require("./loader").require(ctx.root.Engine.Party)
local R = pack.returns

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
local function has(text: any, word: string): boolean
	return type(text) == "string" and string.find(text, word, 1, true) ~= nil
end

print("1. the words")
do
	local bad, n = {}, 0
	local used = {}
	for _, set in R.CARD do
		for _, id in set do
			used[id] = true
		end
	end
	for _, e in pack.events do
		if string.sub(e.id, 1, 3) == "rt_" then
			n += 1
			if not used[e.id] then
				table.insert(bad, e.id .. " is never dealt")
			end
			used[e.id] = nil
			if #e.text > 380 or #e.choices < 2 or #e.choices > 3 then
				table.insert(bad, e.id .. " " .. #e.text .. " letters, " .. #e.choices .. " answers")
			end
			if not (has(e.text, "{rtAt}") or has(e.text, "{rtSaid}") or has(e.text, "{rtSaidN}")) then
				table.insert(bad, e.id .. " doesn't say when")
			end
			for _, c in e.choices do
				if not c.result or #tostring(c.result.log) > 300 or #c.label > 45 then
					table.insert(bad, e.id .. " '" .. c.label .. "'")
				end
			end
		end
	end
	for id in used do
		table.insert(bad, id .. " isn't written")
	end
	check(#bad == 0 and n >= 9, n .. " cards, short, and each says when it was", table.concat(bad, "; "))
end

local function grown(seed: number, age: number): any
	local life = sim:newLife({ seed = seed, birthEra = "under" })
	HW.state(life)
	life.age = age
	life.form = "hunter_c"
	life.flags.licensed = true
	life.money = 200
	life.queue, life.pending, life.scheduled = {}, nil, {}
	pack.lifeStory.year(sim, life, nil)
	life.queue, life.pending, life.scheduled = {}, nil, {}
	return life
end
-- answers `id` as it stands, by the start of its label
local function answer(life: any, id: string, label: string): (any, string)
	life.pending = id
	local v = sim:view(life).pending
	for _, c in v.choices do
		if has(c.label, label) then
			sim:choose(life, c.index)
			life.queue, life.pending, life.scheduled = {}, nil, {}
			return v, c.label
		end
	end
	error(id .. " has no '" .. label .. "': " .. v.text)
end
-- years pass with nothing else in them, until a rt_ card is due
local function wait(life: any, years: number): (string?, number)
	for _ = 1, years do
		life.age += 1
		life.stats[pack.stats.vital or "vitality"] = 90
		life.alive = true
		R.year(sim, life)
		for _, x in life.scheduled do
			if string.sub(x.event, 1, 3) == "rt_" then
				local id = x.event
				life.scheduled = {}
				return id, life.age
			end
		end
		life.scheduled = {}
	end
	return nil, life.age
end
local function doors(life: any): string
	local out = {}
	for _, d in (life.wy and life.wy.doors) or {} do
		table.insert(out, (if d.open then "+" else "-") .. d.k .. " " .. d.name .. " because " .. d.why)
	end
	return table.concat(out, "; ")
end

print("2. both ways")
do
	-- the child
	local ends = {}
	for _, how in { "Sign it", "'You don't owe", "Close the door" } do
		local life = grown(11, 22)
		pack.memory.add(sim, life, { k = "saved", who = "Nari", what = "a kid with one shoe", kid = true, where = "the fish market" })
		life.mem.now = life.mem.n
		life.age = 30
		answer(life, "mem_saved_kid", how)
		local id = wait(life, 12)
		local v = answer(life, id :: string, if how == "Sign it" then "Come home" elseif how == "Close the door" then "Stand behind" else "Do as")
		check(has(v.text, "Nari") and has(v.text, "the fish market") and has(v.text, "at twenty-two") and has(v.text, "at thirty"), how .. " -> " .. tostring(id) .. ": the card says who, where and when", v.text)
		ends[how] = tostring(id) .. " " .. doors(life)
		if how == "Sign it" then
			local id2, age = wait(life, 30)
			check(id2 == "rt_kid_comes" and age >= 40, "and they come for you, grown, when you're " .. age, id2)
			local v2 = answer(life, "rt_kid_comes", "Let them")
			check(has(v2.text, "Everybody goes home tonight"), "saying what you told them the first day", v2.text)
			check(has(doors(life), "+person Nari"), "and after that they come to your Gates", doors(life))
			local slot = { tokens = { gScene = "A Gate." } }
			life.age += 3
			life.mem.allyAge = nil
			local line = pack.memory.atGate(sim, life, slot)
			check(line and has(line, "Nari"), "the Gate's own card says who's at the tape: " .. tostring(line), line)
		end
	end
	check(ends["Sign it"] ~= ends["Close the door"] and ends["Sign it"] ~= ends["'You don't owe"] and has(ends["Close the door"], "-person"), "three answers, three grown people", serde.encode("json", ends))

	-- the one you walked past
	local a, b = grown(12, 25), grown(12, 25)
	for i, life in { a, b } do
		pack.memory.add(sim, life, { k = "left", who = "Jun", what = "a brother", where = "the bus depot" })
		life.mem.now = life.mem.n
		life.age = 28
		answer(life, "mem_left_1", if i == 1 then "Yes. I did" else "I don't remember")
	end
	local ia, ib = wait(a, 9), wait(b, 9)
	local va, vb = answer(a, ia :: string, "Take your time"), answer(b, ib :: string, "another office")
	check(ia == "rt_left_kind" and ib == "rt_left_cold" and has(va.text, "said so, to their face") and has(vb.text, "didn't remember"), "the clerk remembers which you said", va.text .. " / " .. vb.text)
	check(has(doors(a), "+exam") and has(doors(b), "-exam"), "and your papers go on top of the pile, or at the bottom", doors(a) .. " / " .. doors(b))

	-- the empty chair
	local got = {}
	for _, how in { "Stop. Sit", "Pay their rent", "Not yet" } do
		local life = grown(13, 31)
		local rel = sim:addRelation(life, { kind = "friend", name = "Taeo", bond = 60, age = 34, rank = 3, hunter = true })
		Party.fall(sim, life, rel, { entries = {} }, "Taeo didn't come out.")
		R.year(sim, life)
		local first = life.scheduled[#life.scheduled]
		life.scheduled = {}
		check(first and first.event == "rt_chair", "somebody on the team didn't come out: their table is laid", first and first.event)
		answer(life, "rt_chair", how)
		local id, age = wait(life, 14)
		local v = answer(life, id :: string, if how == "Stop. Sit" then "Sit in it" elseif how == "Not yet" then "Look out" else "Cross the road")
		got[how] = tostring(id) .. " " .. doors(life)
		check(age >= 41 and has(v.text, "Taeo") and has(v.text, "thirty-one"), how .. " -> " .. tostring(id) .. ", ten years on", v.text)
	end
	check(has(got["Stop. Sit"], "+heirloom") and has(got["Pay their rent"], "+heirloom") and has(got["Not yet"], "-guild") and has(got["Stop. Sit"], "went") and has(got["Not yet"], "away"), "and it's three different lives", serde.encode("json", got))
end

do
	local life = sim:newLife({ seed = 88, birthEra = "under" })
	life.queue, life.pending, life.age = {}, nil, 30
	R.year(sim, life)
	local before = if life.mem then #life.mem.list else 0
	life.flags.redforest_saved, life.flags.redforest_lost = 3, 1
	R.year(sim, life)
	R.year(sim, life)
	local saved, left = pack.memory.find(life, { k = "saved" })[1], pack.memory.find(life, { k = "left" })[1]
	check(#life.mem.list == before + 2 and saved and left and saved.who ~= nil and saved.where == "the red forest", "a night in the red forest is remembered once: who came out with you, and who didn't", serde.encode("json", life.mem.list))
end

print("2b. the long night: who comes, what they do, and whose place is empty")
do
	local story, ms = pack.lifeStory, pack.mainStories
	local life = V.startLife(ctx, V.newProfile("Yoon"), 515, nil)
	V.playLife(ctx, life, 516, { maxAge = 26, people = true })
	life.queue, life.pending, life.battle = {}, nil, nil
	for _, f in { "ls_rival_ally", "ls_rival_even", "ls_rival_enemy" } do
		life.flags[f] = nil
	end
	local pal, rival = story.cast(sim, life, "pal"), story.cast(sim, life, "rival")
	check(pal ~= nil and rival ~= nil, "a life of twenty-six has a friend and a rival")
	pal.bond, life.flags.ls_rival_ally = 80, true
	local near = story.crewOf(sim, life)
	life.flags.ls_rival_ally, life.flags.ls_rival_enemy, pal.bond = nil, true, 10
	pack.memory.add(sim, life, { k = "grudge", who = rival.first, what = "the wrong door", where = "your door" })
	local far = story.crewOf(sim, life)
	check(#near.key > #far.key and near.gap == nil, "keep them close, and each does one thing nobody else could: " .. near.did)
	check(has(far.gap, rival.first) and has(far.gap, "You sent them away at twenty-"), "send them away, and there's an empty place, with a name and an age: " .. tostring(far.gap))
	check(utf8.len(near.text) <= 260 and utf8.len(far.text) <= 260, "the card stays short", far.text)
	local function edge(crew: any): (number, any)
		life.ls.crew, life.battle = crew, { eventId = "ls_night_c_photo" }
		local e, lines = pack.lifeLoops.edge(life) or {}, ms.night(life)
		life.battle = nil
		return (e.guardPts or 0) + (e.mana or 0), lines
	end
	local a, la = edge(near)
	local b, lb = edge(far)
	check(a > b and la[1].who == pal.first, "in its Gate, those who came say so, and help", tostring(a) .. " " .. tostring(b))
	check(lb[#lb].who == "The empty place", "and the empty place is said on the way in", serde.encode("json", lb))
	check(ms.night(life) == nil and (pack.lifeLoops.edge(life) or {}).guardPts ~= a, "and only that night")
end

print("3. whole lives")
do
	local seen, wrong, lives = {}, {}, 0
	local last = 0
	for i = 1, tonumber(process.args[1]) or 16 do -- (they are rare on purpose: eight lives may see only one)
		local data = V.newProfile("Yoon")
		local life = V.startLife(ctx, data, 900 + i * 37, {})
		local rec = V.playLife(ctx, life, 3 + i, { maxAge = 75 })
		lives += 1
		last = -9
		local met = {}
		for _, c in rec.cards do
			local id, age = if type(c) == "table" then c.id else c, if type(c) == "table" then c.age else 0
			if string.sub(id, 1, 3) == "rt_" then
				seen[id] = (seen[id] or 0) + 1
				if met[id] or age - last < 2 then
					table.insert(wrong, id .. " at " .. age)
				end
				met[id] = true
				last = age
			end
		end
		if not pcall(serde.encode, "json", life.back) then
			table.insert(wrong, "it doesn't save")
		end
	end
	local t = {}
	for id, n in seen do
		table.insert(t, id .. " " .. n)
	end
	table.sort(t)
	print("        " .. table.concat(t, ", "))
	check(#wrong == 0, lives .. " whole lives: rare, never twice, and it saves", table.concat(wrong, "; "))
	check(#t >= 2, "and it does come up", #t)
end

print(if fails == 0 then "\nreturns_check: all ok" else "\nreturns_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
