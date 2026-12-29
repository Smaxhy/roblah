--[[
	A STORY THAT STARTS IN THE STREET, on the real server (Games/BitLeveling/StreetTales, its cards in
	Events/Tale_Street, server/HunterLive/LifePeople who stands them up, StreetLife.spare who keeps their
	bench). The card over the city, on the screen: tests/played_card_check.
		lune run tests/street_tale_check
	Each of the three: somebody sits on a bench, or stands by a door, with a "!" for one Hunter only. They
	stay where they are. Somebody else's prompt does nothing, nor does one from down the street. Their own
	Hunter walks up: the card is in front of them, sent at once, and nobody can hurt them while they read.
	They answer; the other goes, the bench is free again, and what they did is on its way, years from now.
	Nothing while another card waits, nothing near another moment, and nobody twice in a life.
]]
local Rig = require("./work_rig")

Rig.run("street_tale_check", { hunters = { { "Mina", 611, 2, "fighter" }, { "Sol", 612, 3, "mage" } }, maxSeconds = 6000 }, function(t)
	local S, check = t.S, t.check
	local X, Street = S.HunterLive.people, S.HunterLive.streetLife
	local V, sim = t.Vector3, S.sim
	local tales = sim.pack.streetTales
	check(X ~= nil and Street ~= nil and Street.spare ~= nil and tales ~= nil, "it's all there")
	if not (X and Street and tales) then
		return
	end
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local Looks = t.h.require(t.h.sharedRoot.Hunter.Looks)
	local plaza, market = Map.marks.plaza + V.new(0, 4, 0), Map.marks.market_gate + V.new(0, 4, 0)
	local mina, sol = t.who[1], t.who[2]
	local walking, clock = X.walking, t.h.now
	local function flat(a: any, b: any): number
		return (V.new(a.X, 0, a.Z) - V.new(b.X, 0, b.Z)).Magnitude
	end
	local function clean(w: any)
		local life = w.life
		life.pending, life.play, life.queue, life.scheduled = nil, nil, {}, {}
	end
	-- the next one in the street, now
	local function comes(w: any, at: any): any
		if X.live[w.p] then
			X.drop(w.p)
		end
		X.nextFor[w.p], X.skip[w.p] = 0, nil
		t.put(w.p, at)
		t.wait(8)
		return X.live[w.p]
	end
	-- answers the card the way a thumb would, through the server's own door: the first that's open, or
	-- `last`, the last one
	local function answer(w: any, last: boolean?): number
		local n = 0
		while w.life.pending and n < 14 do
			n += 1
			local open = {}
			for _, c in sim:cardView(w.life).pending.choices do
				if c.enabled then
					table.insert(open, c.index)
				end
			end
			local id = w.life.pending
			local r = w.call("choose", { index = open[if last then #open else 1] })
			if not r or r.ok == false then
				check(false, "an answer to " .. id .. " is taken", r and r.error)
				break
			elseif w.life.pending ~= id then
				break
			end
		end
		return n
	end
	t.walk(mina)
	t.walk(sol)
	t.put(sol.p, plaza + V.new(900, 0, 0))
	local seen, benches = {}, {}
	for k, row in tales.LIST do
		local tag = row.id .. ": "
		clean(mina)
		mina.life.age = 26 + 10 * k
		mina.life.playedAt, mina.life.tales = nil, nil
		sim.pack.tales.state(mina.life).street = { next = row.id }
		-- (the plaza has benches, and no shop for two hundred studs; the market has shops)
		local from = if row.wall then market else plaza
		local one = comes(mina, from)
		check(one ~= nil and one.want.card == row.id, tag .. "somebody with a story is there", one and one.want.key)
		if not one or one.want.card ~= row.id then
			continue
		end
		local body = one.r.model
		check(body:HasTag("StoryMark") and body:GetAttribute("StoryFor") == mina.p.UserId, tag .. "with a mark for her alone", body:GetAttribute("StoryFor"))
		check(body:GetAttribute("Doing") == row.doing, tag .. "they're busy with something", body:GetAttribute("Doing"))
		local d = flat(one.at, from)
		check(d > 20 and d < 160, tag .. string.format("a short walk off (%d studs)", d))
		if row.seat then
			check(one.spot ~= nil and (body:GetAttribute("SeatY") or 0) > 0.5, tag .. "on a bench", body:GetAttribute("SeatY"))
			benches[row.id] = one.spot
		elseif row.wall then
			check(one.spot ~= nil and body:GetAttribute("SeatY") == nil, tag .. "by a shop's door")
			-- (their face to the door: two studs on is nearer to it than they are)
			local f = body.PrimaryPart.CFrame.LookVector
			local best, on = math.huge, math.huge
			for _, shop in Map.shops do
				best = math.min(best, flat(shop.door, one.at))
				on = math.min(on, flat(shop.door, one.at + f * 1.2))
			end
			check(best < 5 and on < best, tag .. "looking at it", string.format("%.1f, %.1f", best, on))
		end
		check(Map.openAt(one.at, 0.8), tag .. "with room to stand")
		local d0 = body.PrimaryPart.CFrame.Position
		t.wait(9)
		check(X.live[mina.p] == one and (body.PrimaryPart.CFrame.Position - d0).Magnitude < 0.5, tag .. "they stay where they are")
		-- somebody else, and from too far away
		t.put(sol.p, one.at + V.new(3, 3, 0))
		one.prompts[1].Triggered:Fire(sol.p)
		check(mina.life.pending == nil and sol.life.pending == nil, tag .. "somebody else's prompt does nothing")
		one.prompts[1].Triggered:Fire(mina.p)
		check(mina.life.pending == nil, tag .. "nor does one from down the street")
		t.put(sol.p, plaza + V.new(900, 0, 0))
		-- she walks up
		t.put(mina.p, one.at + V.new(4, 3, 0))
		local m = t.mark()
		one.prompts[1].Triggered:Fire(mina.p)
		check(mina.life.pending == row.first, tag .. "she walks up, and their card is in front of her", mina.life.pending)
		local sent = nil
		for _, e in t.pushesTo(mina.p, m) do
			sent = sent or (type(e) == "table" and e.life and e.life.pending)
		end
		check(sent ~= nil and sent.id == row.first and sent.street == true, tag .. "it's sent at once, as a card of the street", sent and sent.id)
		check(body:GetAttribute("StoryFor") == nil and one.prompts[1].Enabled == false, tag .. "the mark has gone")
		-- (the one on the card is the one on the bench: the same face, the same clothes)
		local who = sent and sent.play and sent.play.who
		if who and who.appearance and who.appearance.person then
			local desc = who.appearance.person
			local want = Looks.clean((Looks.forPerson(desc.person, desc.preset, desc)))
			local have = one.look
			local off = {}
			for _, key in { "skin", "hair", "hairDye", "top", "topColor", "bottom", "build", "eyes" } do
				if have and have[key] ~= want[key] then
					table.insert(off, key)
				end
			end
			check(have ~= nil and #off == 0, tag .. "the same body as on the card", have and table.concat(off, ", ") or "no look")
		end
		t.wait(2)
		local w = walking[mina.p]
		check(X.live[mina.p] == one and (w.invulnUntil or 0) > clock(), tag .. "nobody can hurt her while she reads")
		local age = mina.life.age
		local n = answer(mina, k == 2)
		check(mina.life.pending == nil and n >= 1, tag .. "she answers, there and then", mina.life.pending)
		check(sim.pack.tales.state(mina.life).street.at == age and mina.life.playedAt == age, tag .. "it's a moment like any other")
		local later = nil
		for _, q in mina.life.scheduled do
			local e = sim.eventsById[q.event]
			if string.sub(q.event, 1, #row.first - 1) == string.sub(row.first, 1, #row.first - 1) then
				later = q
				check(e ~= nil and q.event ~= row.first and q.age - age >= 4 and q.age - age <= 6, tag .. "and it comes back to her, years on", q.event .. " in " .. tostring(q.age - age))
			end
		end
		check(later ~= nil, tag .. "what she did is on its way")
		t.wait(2)
		check(one.done == true, tag .. "they've said it all")
		t.wait(18)
		check(X.live[mina.p] ~= one and one.r.model.Parent == nil, tag .. "and go")
		check((w.invulnUntil or 0) <= clock(), tag .. "she can be hurt again like anybody")
		if row.seat then
			local again = Street.spare("seat", plaza, 26, 150, nil)
			check(again ~= nil and flat(again.at, benches[row.id].at) < 0.1, tag .. "the bench is anybody's again")
			if again then
				again.let()
			end
		end
		seen[row.id] = true
		-- nobody else with a story, so soon after
		local two = comes(mina, plaza)
		check(two == nil or two.want.card == nil, tag .. "nobody else has a story so soon", two and two.want.key)
		check(tales.want(sim, mina.life) == nil and tales.begin(sim, mina.life, tales.LIST[k % #tales.LIST + 1].id) == false, tag .. "nor can one be asked for")
	end

	-- whoever a choice of hers brought round comes first (they were promised), then the story, then her own
	clean(mina)
	mina.life.playedAt, mina.life.tales = nil, nil
	for _, row in tales.LIST do
		mina.life.history[row.first] = nil
	end
	local street = sim.pack.lifeStreet
	local before = street.next(sim, mina.life, {})
	check(before ~= nil and before.card ~= nil, "a story comes before her own people's word for her", before and before.key)
	sim.pack.ways.open(sim, mina.life, { k = "shop", name = "The market", line = "You pay a tenth less in shops.", why = "you kept the shop open" })
	local first1 = street.next(sim, mina.life, {})
	check(first1 ~= nil and string.sub(first1.key, 1, 5) == "door:", "somebody a choice brought comes before a story", first1 and first1.key)
	mina.life.wy.doors[#mina.life.wy.doors].city = mina.life.age
	for _, row in tales.LIST do
		mina.life.history[row.first] = 1
	end

	-- once in a life: all three told, and the street has no more of them
	clean(mina)
	mina.life.age = 80
	mina.life.playedAt = nil
	sim.pack.tales.state(mina.life).street = nil
	check(tales.want(sim, mina.life) == nil, "each of them once in a life")

	-- something else is in front of you: that first
	local a = sol.life
	clean(sol)
	a.age, a.playedAt, a.tales = 30, nil, nil
	check(tales.want(sim, a) ~= nil, "(the other Hunter has a story waiting)")
	a.queue = { "tl_ring_1" }
	check(tales.want(sim, a) == nil and tales.begin(sim, a, "shoes") == false and a.pending == nil, "not while another card waits")
	a.queue = {}
	a.age = 12
	check(tales.want(sim, a) == nil, "not for a child")
	a.age = 30
	-- the same person while you walk about, not another one each time he looks
	local first = tales.want(sim, a).key
	for _ = 1, 12 do
		if tales.want(sim, a).key ~= first then
			check(false, "they turned into somebody else")
			break
		end
	end
	-- no door for her to stand by on the plaza: then it's somebody else, and she's not lost
	tales.want(sim, a)
	sim.pack.tales.state(a).street.next = "open"
	local other = comes(sol, plaza)
	check(other ~= nil and other.want.card ~= nil and other.want.card ~= "open", "no shop's door about: somebody else is there", other and other.want.key)
	check(X.skip[sol.p] and X.skip[sol.p].keys["tale:open"] and X.skip[sol.p].bench ~= nil, "and she's asked again when he has walked on")
	-- walked past: gone for a while, then back
	local one = comes(sol, plaza)
	check(one ~= nil and one.want.card ~= nil, "somebody waits for him", one and one.want.key)
	if one and one.want.card then
		one.untilT = 0
		t.wait(4)
		check(X.live[sol.p] ~= one and X.skip[sol.p] and X.skip[sol.p].keys[one.want.key], "he walks past, and they've gone")
		check(X.skip[sol.p] and X.skip[sol.p].bench ~= nil, "but not for good")
		-- home with the card open: it's his card there
		local back = comes(sol, plaza)
		if back and back.want.card then
			t.put(sol.p, back.at + V.new(4, 3, 0))
			back.prompts[1].Triggered:Fire(sol.p)
			local id = a.pending
			sol.call("hwWalk", { on = false })
			t.wait(6)
			check(id ~= nil and a.pending == id and X.live[sol.p] == nil, "he goes home with it open: it's still his to answer", a.pending)
			answer(sol)
			check(a.pending == nil, "and he can")
		else
			check(false, "they're back for him", back and back.want.key)
		end
	end
end)
