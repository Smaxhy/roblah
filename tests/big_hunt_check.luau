--[[
	THE BIG HUNT (server/HunterLive/Hunts): the Association's scheduled large raid.
		lune run tests/big_hunt_check
	  1. posted: the board, the announcement, who can sign up, NPC squads signing up by name
	  2. running: hunt Gates open across the city (real Gates), a squad at each, signed-up
	     Hunters on the list whatever their rank
	  3. the shared goal: a Gate cleared by a party walking it, another by its squad
	  4. the Hunt boss: far too strong alone (a lone Hunter's blows bite a third)
	  5. the end: everyone paid by their part, the ranking with the squads in it, top loot
	  6. out of time: called off, nothing left behind
]]
local Rig = require("./work_rig")

Rig.run("big_hunt_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 4, "healer" }, { "Ari", 503, 1, "mage" }, { "Min", 504, 0 } } }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun, ari, min = t.who[1], t.who[2], t.who[3], t.who[4]
	local H = S.HunterLive.hunts
	local E = S.HunterLive.events
	local D = S.HunterLive.dungeons
	local Vector3 = t.Vector3
	check(H ~= nil and E ~= nil and E.KINDS.bigHunt ~= nil, "the Big Hunt is installed as a city event")
	if not (H and E) then
		return
	end
	for _, w in { hana, jun, ari } do
		local r = t.walk(w)
		check(r and r.ok, w.name .. " walks the city", r and r.error)
	end

	print("1. posted")
	local v0 = hana.call("hwHunt", { op = "view" })
	check(v0 and v0.ok and v0.hunt.posted == false, "no hunt posted: the board says so")
	t.wait(12) -- (a Hunter who only just stepped out is left alone)
	local m0 = t.mark()
	S.HunterLive.voice.last[hana.p] = nil -- (the city hasn't just spoken to her)
	local h = H.post({ rank = 4, signup = 40 })
	check(h ~= nil and h.state == "posted" and H.post() == nil, "the Association posts a B-rank Big Hunt (one at a time)")
	check(t.said(hana.p, m0, "BIG HUNT POSTED") and #t.fxTo(hana.p, "bigHunt", m0) >= 1, "everyone in the city is told, and their HUD gets the board")
	check(#t.named("HuntBoard") == 1, "the Hunt board stands at the Association")
	local rj = hana.call("hwHunt", { op = "join" })
	check(rj and rj.ok and rj.hunt.mine == true and rj.hunt.signed == 1, "Hana signs up", rj and rj.error)
	check(jun.call("hwHunt", { op = "join" }).ok and ari.call("hwHunt", { op = "join" }).ok, "Jun and Ari (E-rank) sign up too")
	local rm = min.call("hwHunt", { op = "join" })
	check(rm and rm.ok == false and string.find(tostring(rm.error), "licensed", 1, true), "someone with no licence can't", rm and rm.error)
	local rl = jun.call("hwHunt", { op = "leave" })
	check(rl and rl.ok and rl.hunt.signed == 2, "Jun takes his name off again")
	jun.call("hwHunt", { op = "join" })
	local m1 = t.mark()
	t.wait(30)
	local v1 = hana.call("hwHunt", { op = "view" }).hunt
	check(#v1.squads >= W.HUNT.squads[1] and not t.said(hana.p, m1, "signed up ("), string.format("%d NPC squads signed up, by name (%s...)", #v1.squads, tostring(v1.squads[1] and v1.squads[1].name)))
	check(v1.startsIn ~= nil and v1.startsIn <= 12, "the board counts down")

	print("2. running")
	local m2 = t.mark()
	t.wait(12)
	check(h.state == "running" and h.ev ~= nil, "the board closes and the hunt begins")
	check(#h.gates == W.huntGates(3) and #h.gates >= 2, string.format("%d hunt Gates open at once (3 signed up)", #h.gates))
	local real = true
	for _, g in h.gates do
		if not (table.find(S.HunterLive.incidents, g.inc) and g.inc.bigHunt == h.id and g.inc.readRank == 4) then
			real = false
		end
	end
	check(real, "each is a real B-rank Gate of the city, marked as the hunt's")
	check(t.said(hana.p, m2, "THE BIG HUNT HAS BEGUN"), "the start is announced")
	local stood = 0
	for _, sq in h.squads do
		stood += #sq.members
	end
	check(stood >= 2, string.format("the squads stand at their Gates (%d NPC Hunters)", stood))
	t.wait(1.5)
	local views = t.fxTo(hana.p, "liveEvents", m2)
	local lv = nil
	for _, d in views do
		for _, v in d.liveEvents do
			if v.kind == "bigHunt" then
				lv = v
			end
		end
	end
	check(lv and lv.progress and lv.progress.need == #h.gates and lv.top and #lv.top >= 2, "the live-events HUD shows the shared goal and the ranking")

	print("3. the shared goal")
	-- Ari is E-rank: the roster would never take them into a B-rank Gate; the hunt's list does
	local g1, g2 = h.gates[1], h.gates[2]
	t.put(ari.p, g1.pos + Vector3.new(6, 3, 6))
	ari.call("hwRespond", { id = g1.inc.id })
	t.wait(0.6)
	local ra = ari.call("raidChoice", { mode = "solo" })
	check(ra and ra.ok and D.of(ari.p) ~= nil, "Ari (E-rank, signed up) is on the list at a B-rank hunt Gate", ra and ra.error)
	local instA = D.of(ari.p)
	if instA then
		instA.done = true
		D.leave(ari.p)
		ari.life.battle, ari.life.pending, ari.life.run = nil, nil, nil
		t.wait(0.5)
		t.walk(ari)
	end
	t.put(hana.p, g1.pos + Vector3.new(6, 3, 6))
	hana.call("hwRespond", { id = g1.inc.id })
	t.wait(0.6)
	D.forceGoal = "clear" -- (this walk only knows how to clear halls)
	local rh = hana.call("raidChoice", { mode = "solo" })
	check(rh and rh.ok, "Hana walks into the first hunt Gate", rh and rh.error)
	t.wait(1)
	local inst = D.of(hana.p)
	check(inst ~= nil and inst.hunt == h.id and inst.gateKey == g1.inc.key, "her dungeon knows it's the hunt's")
	if not inst then
		return
	end
	-- (its squad waits while a party is inside)
	g1.clearAt = 0
	t.wait(2)
	check(not g1.cleared, "the squad at that Gate waits while a party is inside")
	for _ = 1, 900 do
		if inst.done then
			break
		end
		local rm2 = inst.rooms[inst.at]
		if rm2 then
			t.put(hana.p, rm2.layout.center + Vector3.new(0, 3, 0))
			for _, mm in rm2.monsters or {} do
				if D.hpOf(mm) > 0 then
					mm.hum.Health = 0
				end
			end
			if rm2.side then
				for _, mm in rm2.side.monsters or {} do
					if D.hpOf(mm) > 0 then
						mm.hum.Health = 0
					end
				end
			end
		end
		t.wait(0.5)
	end
	check(inst.done, "she clears it")
	t.wait(1)
	check(g1.cleared and string.find(tostring(g1.by), "Hana", 1, true), "the hunt counts it as her party's", g1.by)
	check(E.scoreOf(h.ev, hana.p).pts >= W.HUNT.gatePoints, "and she gets the Gate's points")
	D.leave(hana.p)
	hana.life.battle, hana.life.pending, hana.life.run = nil, nil, nil
	t.wait(0.5)
	t.walk(hana)
	-- the other Gates: their squads clear them by themselves
	for k = 2, #h.gates do
		local g = h.gates[k]
		if g.squad then
			g.clearAt = 0
		else
			-- (no squad there: the Association's own)
			g.inc.closing, g.inc.closeAt = true, 0
		end
	end
	local m3 = t.mark()
	t.wait(20)
	check(g2.cleared and (g2.squad == nil or g2.by == g2.squad.name), "the second Gate is cleared by its squad", g2.by)
	check(g2.squad == nil or g2.squad.score >= W.HUNT.gatePoints, "the squad is on the ranking for it")

	print("4. the Hunt boss")
	check(h.stage == "boss" and h.boss ~= nil and t.said(hana.p, m3, "can't be fought alone"), "every Gate cleared: the Hunt boss comes out, and everyone is called")
	local boss = h.boss
	if not boss then
		return
	end
	check(boss.raidBoss and boss.model:GetAttribute("RaidBoss") == true and boss.hum.MaxHealth > 0, "a raid boss: " .. tostring(h.bossName))
	local bossPos = boss.model.PrimaryPart.Position
	for _, sq in h.squads do
		for _, r in sq.members do
			pcall(S.HunterLive.events.gone, r.model)
		end
	end
	-- alone at it (the squads sent away): a third of every blow
	local keep = {}
	for _, sq in h.squads do
		keep[sq] = sq.members
		sq.members = {}
	end
	t.put(hana.p, bossPos + Vector3.new(8, 2, 0))
	t.put(jun.p, bossPos + Vector3.new(900, 2, 0))
	t.put(ari.p, bossPos + Vector3.new(900, 2, 30))
	local through = boss.guard(boss, 1000, false, hana.life)
	check(math.abs(through - 1000 * W.raidTake(1)) < 1 and W.raidTake(1) < 0.5, string.format("alone, %d%% of a blow lands: it can't be soloed", math.floor(W.raidTake(1) * 100)))
	t.put(jun.p, bossPos + Vector3.new(-8, 2, 0))
	check(math.abs(boss.guard(boss, 1000, false, hana.life) - 1000 * W.raidTake(2)) < 1, "two Hunters: more")
	t.put(ari.p, bossPos + Vector3.new(0, 2, 8))
	check(boss.guard(boss, 1000, false, hana.life) == 1000, "three or more: in full")
	for sq, list in keep do
		sq.members = list
	end
	local solo = W.HUNT.bossHp
	check(boss.hum.MaxHealth > (boss.def.hp or 1) * solo, "its Health grows with everyone who signed up")

	print("5. the end")
	local Ev = S.HunterLive.events
	Ev.hurt(boss, boss.hum.MaxHealth * 0.5, hana.life)
	Ev.hurt(boss, boss.hum.MaxHealth * 0.2, jun.life)
	local m4 = t.mark()
	local money0 = hana.life.money
	boss.hum.Health = 0
	t.wait(2)
	check(H.hunt == nil and H.last ~= nil and H.last.outcome == "won", "the boss falls: the hunt is won")
	local ends = t.fxTo(hana.p, "bigHuntEnd", m4)
	check(#ends == 1 and #ends[1].bigHuntEnd.ranking >= 3, "the ranking of contributors is sent")
	local rk = ends[1] and ends[1].bigHuntEnd.ranking or {}
	local sawSquad, first = false, rk[1]
	for _, e in rk do
		if e.squad then
			sawSquad = true
		end
	end
	check(sawSquad and first and first.name == "Hana", "players and squads are ranked together; Hana is first", first and first.name)
	check(ends[1] and ends[1].bigHuntEnd.loot ~= nil and t.said(hana.p, m4, "FIRST PICK"), "the top Hunter gets first pick: a weapon")
	check(hana.life.money > money0, "and is paid")
	local paidJun = false
	for _, d in t.fxTo(jun.p, "liveEventEnd", m4) do
		if d.liveEventEnd.kind == "bigHunt" and d.liveEventEnd.reward then
			paidJun = true
		end
	end
	check(paidJun, "everyone who took part is paid by their part")
	local gone = true
	for _, sq in h.squads do
		if #sq.members > 0 then
			gone = false
		end
	end
	check(gone, "the squads go home")
	local invites = 0
	for _, inv in S.HunterLive.gates.G.state(hana.life).invites do
		if type(inv) == "table" and inv.hunt then
			invites += 1
		end
	end
	check(invites == 0, "the hunt's list is torn up")
	check(H.nextAt ~= nil and H.nextAt > 0, "the next one is on the calendar")

	print("6. out of time")
	t.wait(20)
	local h2 = H.post({ rank = 2, signup = 2 })
	hana.call("hwHunt", { op = "join" })
	t.wait(4)
	check(h2 and h2.state == "running", "another hunt runs")
	if h2 and h2.ev then
		local m5 = t.mark()
		h2.ev.endsAt = 0
		t.wait(2)
		check(H.hunt == nil and H.last.outcome == "over" and not t.said(hana.p, m5, "FIRST PICK"), "out of time: called off, no top loot")
		t.wait(12)
		local left = 0
		for _, inc in S.HunterLive.incidents do
			if inc.bigHunt then
				left += 1
			end
		end
		check(left == 0, "its Gates close")
	end
end)
