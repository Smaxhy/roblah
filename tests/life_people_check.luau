--[[
	YOUR PEOPLE IN THE STREET (server/HunterLive/LifePeople, Games/BitLeveling/LifeStreet): a
	choice brings somebody round on the next visit to the city, and only their own Hunter hears them.
		lune run tests/life_people_check
]]
local Rig = require("./work_rig")

Rig.run("life_people_check", { hunters = { { "Mina", 601, 2, "fighter" }, { "Sol", 602, 3, "mage" } }, maxSeconds = 4000 }, function(t)
	local S, check = t.S, t.check
	local X = S.HunterLive.people
	check(X ~= nil, "they're installed")
	if not X then
		return
	end
	local V = t.Vector3
	local sim = S.sim
	local ways, street = sim.pack.ways, sim.pack.lifeStreet
	local mina, sol = t.who[1], t.who[2]
	local plaza = t.h.require(t.h.serverRoot.HunterLive.Map).marks.plaza + V.new(0, 4, 0)
	-- (no stranger with a story of their own today, for either: tests/street_tale_check)
	mina.life.playedAt, sol.life.playedAt = mina.life.age, sol.life.age
	ways.open(sim, mina.life, { k = "shop", name = "The market", line = "You pay a tenth less in shops.", why = "you kept the shop open" })
	local m0 = t.mark()
	t.walk(mina)
	t.put(mina.p, plaza)
	t.wait(30)
	local one = X.live[mina.p]
	check(one ~= nil and string.sub(one.want.key, 1, 5) == "door:", "somebody a choice brought is there on the first visit", one and one.want.key)
	if not one then
		return
	end
	local d = (V.new(one.at.X, 0, one.at.Z) - V.new(plaza.X, 0, plaza.Z)).Magnitude
	check(d > 20 and d < 110, string.format("a short walk off (%d studs)", d))
	local loud = 0
	for _, e in t.pushesTo(mina.p, m0) do
		loud += if type(e) == "table" and e.toast and t.findText(e, one.want.name) then 1 else 0
	end
	check(loud == 0, "and nothing pops up about it")
	t.walk(sol)
	t.put(sol.p, one.at + V.new(3, 3, 0))
	t.put(mina.p, one.at + V.new(4, 3, 0))
	local m1 = t.mark()
	one.prompts[1].Triggered:Fire(sol.p)
	check(not one.done, "somebody else's prompt does nothing")
	one.prompts[1].Triggered:Fire(mina.p)
	local heard, others = nil, 0
	for _, e in t.pushesTo(mina.p, m1) do
		heard = heard or (type(e) == "table" and e.toast)
	end
	for _, e in t.pushesTo(sol.p, m1) do
		others += if type(e) == "table" and e.toast and t.findText(e, "you kept the shop open") then 1 else 0
	end
	check(type(heard) == "string" and string.find(heard, "Because you kept the shop open.", 1, true) ~= nil and others == 0, "they say why, to their own Hunter only", heard)
	check(mina.life.wy.doors[1].city ~= nil, "once")
	t.wait(20)
	check(X.live[mina.p] ~= one, "and go")
	-- one at a time, and a crowd never
	local n = 0
	for _ in X.live do
		n += 1
	end
	check(n <= 2, "one each")
	-- the family and the rest: by turns, a year at a time
	sim.pack.lifeStory.year(sim, mina.life, nil)
	if sim.pack.mainStories then
		mina.life.ms = { done = {}, n = 0, knotDone = 1, rest = 99 } -- (her main story comes further down)
	end
	X.nextFor[mina.p] = 0
	t.put(mina.p, plaza)
	t.wait(8)
	local two = X.live[mina.p]
	check(two ~= nil and string.sub(two.want.key, 1, 5) == "cast:", "then somebody of her own", two and two.want.key)
	if two then
		t.put(mina.p, two.at + V.new(4, 3, 0))
		local rel = sim:relationById(mina.life, two.want.rel)
		local bond = rel.bond
		two.prompts[1].Triggered:Fire(mina.p)
		check(two.done and (rel.bond > bond or bond >= 100), "a word in the street counts as time together")
	end
	t.put(mina.p, plaza + V.new(4000, 0, 0))
	t.wait(8)
	local left = X.live[mina.p]
	check(left == nil or left ~= two, "nobody runs after her")

	-- a main story: they wait at their place, their words open as a panel, and the answer counts
	local ms = sim.pack.mainStories
	if ms then
		local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
		local People = t.h.require(t.h.serverRoot.HunterLive.LifePeople)
		local lost = {}
		for id in ms.PLACE do
			local q = People.placeAt(Map, id)
			if not q or not Map.openAt(q, 1.5) then
				table.insert(lost, id .. " " .. tostring(q))
			end
		end
		check(#lost == 0, "every place a story meets you at is on the map, with room to stand", table.concat(lost, "; "))
		local s = ms.DATA[1]
		sol.life.ms = { done = {}, n = 0, knotDone = 1, rest = 99, cur = { id = s.id, i = 1, due = sol.life.age, age = sol.life.age, open = sol.life.age } }
		sol.life.pending, sol.life.queue = nil, {}
		if X.live[sol.p] then
			X.drop(sol.p)
		end
		X.nextFor[sol.p] = 0
		t.wait(8)
		local who = X.live[sol.p]
		check(who ~= nil and string.sub(who.want.key, 1, 5) == "main:" and who.want.place == s.beats[1].at, "the next person of the story is standing at their place", who and who.want.key)
		if who then
			local m2 = t.mark()
			t.put(sol.p, who.at + V.new(4, 3, 0))
			who.prompts[1].Triggered:Fire(sol.p)
			t.wait(1)
			local d2 = nil
			for _, e in t.pushesTo(sol.p, m2) do
				d2 = d2 or (type(e) == "table" and e.lifeTalk)
			end
			check(d2 ~= nil and #d2.choices >= 2 and type(d2.text) == "string", "their words come as a panel with answers", d2 and d2.key)
			local ses = S.sessions[sol.p]
			local far = S.handlers.lifeTalk(mina.p, S.sessions[mina.p], { key = who.want.key, n = 1 })
			check(far.ok == false, "nobody else can answer for her")
			local r = S.handlers.lifeTalk(sol.p, ses, { key = who.want.key, n = d2 and d2.choices[1].i or 1 })
			check(r.ok and type(r.text) == "string" and #r.text > 20 and sol.life.ms.cur.i == 2, "and the answer moves the story on", r.error or r.text)
			local twice = S.handlers.lifeTalk(sol.p, ses, { key = who.want.key, n = 1 })
			check(twice.ok == false and sol.life.ms.cur.i == 2, "once")
			-- a story's Gate, from where they stand
			local gi = nil
			for i, b in s.beats do
				gi = gi or (b.gate and i)
			end
			sol.life.ms.cur = { id = s.id, i = gi, due = sol.life.age, age = sol.life.age, open = sol.life.age }
			X.drop(sol.p)
			X.nextFor[sol.p] = 0
			t.wait(8)
			local g = X.live[sol.p]
			if g and string.sub(g.want.key, 1, 5) == "main:" then
				t.put(sol.p, g.at + V.new(4, 3, 0))
				g.prompts[1].Triggered:Fire(sol.p)
				t.wait(1)
				local goes = nil
				for _, c in g.want.choices do
					goes = goes or (c.go and c.i)
				end
				local rg = S.handlers.lifeTalk(sol.p, ses, { key = g.want.key, n = goes })
				t.wait(3)
				local walk = S.HunterLive.walking and S.HunterLive.walking[sol.p]
				check(rg.ok and rg.went, "a Gate of the story takes you in from there", rg.error)
				check(sol.life.battle ~= nil or (walk and walk.dungeon) or sol.life.battleWith ~= nil, "and you're in it", tostring(sol.life.pending))
			else
				check(false, "the story's Gate has somebody by it", g and g.want.key)
			end
		end
	end
end)
