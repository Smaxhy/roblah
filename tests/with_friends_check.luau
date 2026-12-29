--[[
	PLAYING WITH FRIENDS IN THE CITY AND AT A GATE (server/HunterLive/WithFriends, server/Crews), on the
	whole server with four Hunters on it. Mina and Kai are Roblox friends; Tess is nobody's friend; Rook
	is a friend of Mina's who hasn't a licence that lets him in alone (E-rank).
		lune run tests/with_friends_check
	  1. friends on one server are one party at once, told once; who isn't a friend stays out; who
	     left isn't put back, and is when they ask
	  2. where they are is told to friends only, and only when it changes
	  3. CALL HERE: a yes brings them, a no is said once and holds for a while; nobody can answer a
	     call that wasn't made, or call somebody who isn't a friend
	  4. JOIN at a Gate: one line each, once; pressed while you stand there they are put next to you
	     and go in with you; pressed later they come in beside you; not once the boss's door is shut
	  5. three Gates in one evening: counted with a friend only, the third pays, once an evening; too long a
	     break and it starts again; what a save holds is cleaned as it opens
]]
local Rig = require("./work_rig")
local Loader = require("./loader") :: any

local L: any = nil -- (what the city's modules share)
local Module: any = nil
local function listen(_, _, h)
	local mod = h.require(h.serverRoot.HunterLive.WithFriends)
	Module = mod
	local install = mod.install
	mod.install = function(l)
		L = l
		return install(l)
	end
end
Rig.run("with_friends_check", { cfg = listen, hunters = { { "Mina", 501, 4, "fighter" }, { "Kai", 502, 4, "healer" }, { "Tess", 503, 4, "mage" }, { "Rook", 504, 1, "ranger" } } }, function(t)
	local check, S, h = t.check, t.S, t.h
	local mina, kai, tess, rook = t.who[1], t.who[2], t.who[3], t.who[4]
	local F = S.HunterLive.friends
	local D = S.HunterLive.dungeons
	local Vector3 = t.Vector3
	check(F ~= nil and F.mates ~= nil, "playing with friends is installed")
	if not F then
		return
	end
	local function crew(w)
		local c = S.Crews.crewOf(w.p.UserId)
		return c
	end
	local function together(...)
		local first = nil
		for _, w in { ... } do
			local c = crew(w)
			if not c or (first and c ~= first) then
				return false
			end
			first = first or c
		end
		return true
	end
	local function lines(w, key, since)
		return t.fxTo(w.p, key, since)
	end

	print("1. one party at once")
	local m = t.mark()
	t.wait(8)
	check(not crew(mina) and not crew(kai) and not crew(tess), "strangers on one server are no party")
	h.befriend(501, 502)
	h.befriend(501, 504)
	m = t.mark()
	t.wait(100) -- (a no is asked again after a while: they became friends on Roblox just now)
	check(together(mina, kai, rook) and not crew(tess), "friends are one party at once, and Tess isn't in it")
	check(t.said(kai.p, m, "one party") or t.said(mina.p, m, "one party"), "and they are told, in one line")
	local c = crew(mina)
	check(c and c.syncAge == false, "each still ages up by themselves")
	kai.call("crewLeave", {})
	t.wait(10)
	check(not crew(kai) and together(mina, rook), "who leaves the party isn't put back into it")
	kai.call("crewInvite", { userId = 501 })
	t.wait(1)
	check(S.Crews.apart[502] == nil, "asking somebody is wanting one again")
	kai.call("crewLeave", {})
	S.Crews.apart[502] = nil
	t.wait(8)
	check(together(mina, kai, rook), "and then they are together again")

	print("2. where they are")
	for _, w in { mina, kai, tess, rook } do
		local r = t.walk(w)
		check(r and r.ok, w.name .. " walks the city", r and r.error)
	end
	local m0 = t.mark()
	t.wait(2)
	local far = lines(mina, "mates", m0)
	check(#far > 0 and far[#far].mates[1].w ~= nil and far[#far].mates[1].x == nil, "indoors, at home, only that is said", #far > 0 and far[#far].mates[1].w)
	local r0 = mina.call("frCall", { uid = 502 })
	check(r0 and r0.ok == false, "nobody is called into somebody's home", r0 and r0.error)
	for _, w in { mina, kai, tess, rook } do
		S.HunterLive.homes.forget(w.p) -- (out of the door)
	end
	local spot = L.Map.ORIGIN + Vector3.new(0, 4, 0)
	t.put(mina.p, spot)
	t.put(rook.p, spot + Vector3.new(-60, 0, 0))
	t.put(kai.p, spot + Vector3.new(200, 0, 0))
	t.put(tess.p, spot + Vector3.new(20, 0, 20))
	m = t.mark()
	t.wait(3)
	local seen = lines(mina, "mates", m)
	local function of(list, id)
		for i = #list, 1, -1 do
			for _, e in list[i].mates do
				if e.u == id then
					return e
				end
			end
		end
		return nil
	end
	local e = of(seen, 502)
	check(e and e.x and math.abs(e.x - (spot.X + 200)) < 3 and e.n == "Kai", "Mina is told where Kai is")
	check(of(seen, 503) == nil and #lines(tess, "mates", m) == 0, "Tess is told nothing, and nobody is told about Tess")
	m = t.mark()
	t.wait(5)
	check(#lines(mina, "mates", m) <= 1, string.format("said only when it changes (%d in 5 s of standing still)", #lines(mina, "mates", m)))
	m = t.mark()
	t.put(kai.p, spot + Vector3.new(120, 0, 0))
	t.wait(1.5)
	e = of(lines(mina, "mates", m), 502)
	check(e and e.x and math.abs(e.x - (spot.X + 120)) < 3, "Kai moves, and Mina is told within a second or so")

	print("3. call here")
	m = t.mark()
	local r = mina.call("frCall", { uid = 502 })
	check(r and r.ok and #lines(kai, "friendCall", m) == 1 and #lines(rook, "friendCall", m) == 0, "Mina calls Kai: one line, only to him", r and r.error)
	r = mina.call("frCall", { uid = 502 })
	check(r and r.ok == false, "twice in a row isn't possible")
	r = mina.call("frCall", { uid = 503 })
	check(r and r.ok == false and #lines(tess, "friendCall", m) == 0, "nor calling somebody who isn't a friend")
	r = tess.call("frAnswer", { uid = 501, yes = true })
	check(r and r.ok == false, "nor answering a call nobody made")
	r = kai.call("frAnswer", { uid = 501, yes = true })
	t.wait(0.5)
	local d = (t.rootPos(kai.p) - t.rootPos(mina.p)).Magnitude
	check(r and r.ok and d < 20, string.format("Kai says yes and stands by her (%.0f studs)", d), r and r.error)
	local offer = lines(kai, "gateOffer", m)
	check(#offer == 1 and offer[1].gateOffer.n == "Mina" and offer[1].gateOffer.goal == 3 and not r.toast and r.asked == true, "and one card asks him about a Gate together, instead of a second line", r and r.toast)
	check(#lines(mina, "gateOffer", m) == 0, "she reads only that he is here")
	r = kai.call("frAnswer", { uid = 501, yes = true })
	check(r and r.ok == false, "one call, one answer")
	t.put(rook.p, spot + Vector3.new(-180, 0, 0))
	t.wait(1)
	r = mina.call("frCall", { uid = 504 })
	m = t.mark()
	rook.call("frAnswer", { uid = 501, yes = false })
	check(r and r.ok and t.said(mina.p, m, "can't come right now"), "a no is said once, plainly")
	t.wait(30)
	r = mina.call("frCall", { uid = 504 })
	check(r and r.ok == false, "and he isn't asked again at once")
	for _, bad in { nil, 5, {}, { uid = "x" }, { uid = -1 }, { uid = 501 } } do
		local q = mina.call("frCall", bad)
		check(q and q.ok == false, "a made-up call changes nothing (" .. tostring(bad and (type(bad) == "table" and tostring(bad.uid) or bad)) .. ")")
	end

	print("4. into one Gate")
	local GA = S.HunterLive.gates
	local inc = L.spawnIncident({ rank = 3, kind = "gate" })
	check(inc ~= nil, "there is a Gate in the city")
	if not inc then
		return
	end
	D.forceGoal = "clear"
	t.put(mina.p, inc.pos + Vector3.new(6, 3, 6))
	t.put(kai.p, inc.pos + Vector3.new(400, 3, 6))
	m = t.mark()
	mina.call("hwRespond", { id = inc.id })
	t.wait(0.6)
	check(#lines(mina, "raidChoice", m) == 1, "Mina steps up to it: its card opens")
	local g = lines(kai, "gateMate", m)[1]
	check(#lines(kai, "gateMate", m) == 1 and g.gateMate.n == "Mina" and not g.gateMate.over, "Kai gets one line about it")
	check(#lines(tess, "gateMate", m) == 0, "Tess doesn't")
	local gr = lines(rook, "gateMate", m)[1]
	check(gr and gr.gateMate.over == true, "Rook is told it is over his rank")
	r = kai.call("frJoin", { uid = 501 })
	t.wait(0.4)
	d = (t.rootPos(kai.p) - t.rootPos(mina.p)).Magnitude
	check(r and r.ok and d < 20, string.format("he presses JOIN and stands by her (%.0f studs)", d), r and r.error)
	local w = lines(mina, "gateWith", m)
	check(#w >= 2 and w[#w].gateWith[1] == "Kai", "and her card says so")
	t.wait(1.2)
	m = t.mark()
	mina.call("hwRespond", { id = inc.id })
	t.wait(0.6)
	check(#lines(kai, "gateMate", m) == 0 and #lines(rook, "gateMate", m) == 0, "stepping up again says nothing twice")
	r = mina.call("raidChoice", { mode = "solo" })
	check(r and r.ok and D.of(mina.p) ~= nil, "she goes in", r and r.error)
	t.wait(3)
	local inst = D.of(mina.p)
	check(inst ~= nil and D.of(kai.p) == inst, "and he is in there with her")
	check(D.of(tess.p) == nil and D.of(rook.p) == nil, "nobody else is")
	check(#lines(rook, "gateMate", m) == 0, "who had his line already isn't told again when they have gone in")
	-- later: the one line's JOIN still works while the door is open
	m = t.mark()
	t.wait(1.5)
	e = of(lines(rook, "mates", m), 501) or of(lines(rook, "mates"), 501)
	check(e and e.w and string.find(e.w, "In a Gate", 1, true) and e.j == true, "Rook sees where she is, and that he can still follow", e and e.w)
	r = rook.call("frJoin", { uid = 501 })
	t.wait(3)
	check(r and r.ok and D.of(rook.p) == inst, "he presses JOIN and comes in, carried", r and r.error)
	if D.of(rook.p) == inst then
		d = (t.rootPos(rook.p) - t.rootPos(mina.p)).Magnitude
		check(d < 90, string.format("beside her, not on his own (%.0f studs)", d))
	end
	r = tess.call("frJoin", { uid = 501 })
	check(r and r.ok == false and D.of(tess.p) == nil, "Tess can't follow: she is nobody's friend")
	h.befriend(503, 501)
	t.wait(100)
	if inst and not inst.done then
		local was = inst.state
		inst.state = "boss"
		check(F.late(inst) ~= nil, "once the boss's door is shut nobody can follow")
		r = tess.call("frJoin", { uid = 501 })
		check(r and r.ok == false and D.of(tess.p) == nil, "and it says so", r and r.error)
		inst.state = was
	end

	print("5. three Gates in one evening")
	local now = Loader.globals.os.time -- (the game's own clock)
	local data = S.sessions[mina.p].profile.Data
	local function won(...): any
		local g = { players = {} }
		for _, w in { ... } do
			g.players[w.p] = "in"
		end
		return F.evening(mina.p, g)
	end
	data.evening = nil
	check(string.find(F.goal(mina.p), "3 Gates together", 1, true) ~= nil, "the goal is said:" .. F.goal(mina.p))
	check(won(mina) == nil and won(mina, tess) ~= nil, "alone it isn't counted; with a friend it is")
	data.evening = nil
	local fled = { players = { [mina.p] = "in", [kai.p] = "fled" } }
	check(F.evening(mina.p, fled) == nil, "nor with a friend who has left it")
	local a, b, c3 = won(mina, kai), won(mina, kai), won(mina, kai)
	check(a.n == 1 and not a.pay and b.n == 2 and not b.pay and c3.n == 3 and c3.pay == true, "the first, the second; the third pays")
	check(won(mina, kai) == nil and data.evening.n == 0, "once an evening: the fourth says nothing")
	check(string.find(F.goal(mina.p), "own drops", 1, true) ~= nil, "and the goal isn't said again")
	data.evening.paid -= 17 * 3600
	a = won(mina, kai)
	check(a and a.n == 1, "the next evening it begins again")
	data.evening = { n = 2, t = now() - 4 * 3600 }
	a = won(mina, kai)
	check(a and a.n == 1 and not a.pay, "four hours without one: from the start")
	local save: any = { evening = { n = 99, t = now(), paid = now() + 1e6 } }
	Module.clean(save)
	check(save.evening.n == 2 and save.evening.paid == nil, "a save's own numbers are kept inside what can be")
	save = { evening = { n = 0 / 0, t = "x" } }
	Module.clean(save)
	check(save.evening == nil, "and nonsense is thrown out")
	save = { evening = "three" }
	Module.clean(save)
	check(save.evening == nil, "whatever it is")

	print("6. beside a friend: one press to a Gate for two")
	for _, w in { mina, kai, rook } do
		if D.of(w.p) then
			D.leave(w.p)
		end
	end
	t.wait(100) -- (nobody waits at a Gate any more)
	for _, w in { mina, kai } do
		if not L.walking[w.p] then
			t.walk(w)
		end
		local life = S.sessions[w.p].profile.Data.life
		life.pending, life.queue, life.battle, life.battleWith = nil, {}, nil, nil
		S.HunterLive.homes.forget(w.p)
	end
	t.put(mina.p, spot)
	t.put(kai.p, spot + Vector3.new(300, 0, 0))
	t.wait(1)
	local function busy(w)
		local l = S.sessions[w.p].profile.Data.life
		return string.format("pending %s, battle %s, in a Gate %s, walks %s", tostring(l.pending), tostring(l.battle ~= nil), tostring(D.of(w.p) ~= nil), tostring(L.walking[w.p] ~= nil))
	end
	m = t.mark()
	r = mina.call("frGo", { uid = 502 })
	t.wait(0.3)
	check(r and r.ok and #lines(mina, "gateOffer", m) == 1, "she goes to him, and is asked", (r and r.error or "") .. " " .. busy(mina) .. " / " .. busy(kai))
	-- (Tess is of their party since section 4)
	for _, bad in { { uid = 501 }, { uid = 999 }, { uid = "x" }, {} } do
		local q = mina.call("frGate", bad)
		check(q and q.ok == false and D.of(mina.p) == nil, "a made-up friend brings no taxi (" .. tostring(bad.uid) .. ")", q and q.error)
	end
	local crewless = S.sessions[mina.p].profile.Data.life
	crewless.flags.licensed = nil
	r = mina.call("frGate", { uid = 502 })
	check(r and r.ok == false and D.of(mina.p) == nil, "nor has anybody without a license", r and r.error)
	crewless.flags.licensed = true
	m = t.mark()
	r = mina.call("frGate", { uid = 502 })
	t.wait(1.2)
	local card = lines(mina, "raidChoice", m)
	check(r and r.ok and #card == 1, "TO A GATE: the taxi takes her there and the Gate's card is open", r and r.error)
	g = lines(kai, "gateMate", m)
	check(#g == 1 and g[1].gateMate.n == "Mina", "and he has his line, with JOIN on it")
	r = kai.call("frJoin", { uid = 501 })
	t.wait(0.4)
	d = (t.rootPos(kai.p) - t.rootPos(mina.p)).Magnitude
	check(r and r.ok and d < 20, string.format("he is beside her (%.0f studs)", d), r and r.error)
	check(#lines(kai, "gateOffer", m) == 0, "and isn't asked about a Gate at the Gate")
	r = mina.call("raidChoice", { mode = "solo" })
	t.wait(3)
	check(r and r.ok and D.of(mina.p) ~= nil and D.of(kai.p) == D.of(mina.p), "GO IN, and both are in it", r and r.error)
	D.leave(kai.p)
	D.leave(mina.p)
	t.wait(100)
	for _, w in { mina, kai } do
		local life = S.sessions[w.p].profile.Data.life
		life.pending, life.queue, life.battle, life.battleWith = nil, {}, nil, nil
	end
	t.put(mina.p, spot)
	t.put(kai.p, spot + Vector3.new(300, 0, 0))
	m = t.mark()
	r = mina.call("frGo", { uid = 502 })
	t.wait(0.3)
	check(r and r.ok and #lines(mina, "gateOffer", m) == 0 and r.toast ~= nil, "to him again some minutes later: only that she is with him", r and (r.toast or r.error))
end)
