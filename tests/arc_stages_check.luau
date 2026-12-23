--[[
	THE ARCS RUN IN ORDER, AND NOBODY IS THROWN INTO THEM (server/HunterLive/Arcs).
		lune run tests/arc_stages_check
	The play-test: "salt wind arcs are also bugged and overall intros make me fight the boss".
	  1. SALTWIND, the call: an offer with TAKE THE BOAT and NOT NOW; nobody is moved; no camera
	     is flown out over the sea; the HUD says how to join
	  2. joining is the Hunter's own yes (hwArcJoin): they land on the jetty, safe for a moment;
	     a Hunter who says nothing stays in the city the whole raid
	  3. the stages come in order (the beach, the egg chambers, the tunnels, the queen), each
	     with its objective and "Stage n of 4" on the HUD; no boss exists before the last stage;
	     nothing of the swarm is put on the jetty or on top of a Hunter
	  4. a late joiner lands on the jetty and is told what stage the raid is at
	  5. the queen's intro is a short boss intro (3 s) for the Hunters on the island
	  6. THE OLD CROWNS: the call moves nobody; each front runs wave 1, 2, 3 and only then its
	     general; nothing is put on top of a Hunter standing where a wave comes in
]]
local Rig = require("./work_rig")

Rig.run("arc_stages_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 3, "healer" }, { "Ari", 503, 3, "mage" } }, maxSeconds = 9000 }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local E = S.HunterLive.events
	local Vector3 = t.Vector3
	local SW = W.SALTWIND
	for _, w in t.who do
		t.walk(w)
	end
	local function flat(a: any, b: any): number
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	local function cines(p: any, since: number): { any }
		local out = {}
		for _, d in t.pushesTo(p, since) do
			if type(d) == "table" and d.fx == "cine" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function viewOf(p: any, since: number, id: number): any
		local last = nil
		for _, d in t.fxTo(p, "liveEvents", since) do
			for _, v in d.liveEvents do
				if v.id == id then
					last = v
				end
			end
		end
		return last
	end

	print("1. Saltwind: the call is an offer")
	local where0 = {}
	for _, w in t.who do
		where0[w] = t.rootPos(w.p)
	end
	local m0 = t.mark()
	local ev = A.saltwind.call({ rank = 3, call = 20 })
	check(ev ~= nil and ev.phase == "call", "the Association calls the raid")
	if not ev then
		return
	end
	t.wait(2)
	local calls = t.fxTo(jun.p, "arcCall", m0)
	local call = calls[1] and calls[1].arcCall
	check(call and call.join == "saltwind" and call.yes == "TAKE THE BOAT" and call.no == "NOT NOW", "the call is a card with TAKE THE BOAT and NOT NOW")
	check(call and string.find(call.how, "beach", 1, true) and string.find(call.how, "queen", 1, true), "it says what the raid is: the beach, the egg chambers, the tunnels, then the queen")
	local moved = false
	for _, w in t.who do
		if flat(t.rootPos(w.p), where0[w]) > 2 or A.onIsland(t.rootPos(w.p)) then
			moved = true
		end
	end
	check(not moved, "nobody is moved by the call")
	local flown = false
	for _, w in t.who do
		for _, d in cines(w.p, m0) do
			flown = true
			local _ = d
		end
	end
	check(not flown, "no camera is flown out over the sea")
	local v0 = viewOf(jun.p, m0, ev.id)
	check(v0 and v0.canJoin and string.find(tostring(v0.objective), "travel desk", 1, true), "the HUD says how to join", v0 and v0.objective)

	print("2. joining is your own yes")
	local rBad = hana.call("hwArcJoin", { arc = "nothing" })
	check(rBad and rBad.ok == false, "a wrong call is refused")
	local rj = hana.call("hwArcJoin", { arc = "saltwind" })
	check(rj and rj.ok and A.onIsland(t.rootPos(hana.p)), "Hana says yes: the boat lands her on the island", rj and rj.error)
	local jetty = A.islandEntry()
	check(flat(t.rootPos(hana.p), jetty) <= 30, string.format("on the jetty (%.0f studs from it)", flat(t.rootPos(hana.p), jetty)))
	local w = S.HunterLive.walking and S.HunterLive.walking[hana.p]
	check(rj and rj.ok and (w == nil or (w.invulnUntil or 0) > 0), "and safe for a moment as she lands")
	local again = hana.call("hwArcJoin", { arc = "saltwind" })
	check(again and again.ok == false, "(already there: nothing happens twice)")

	print("3. the stages, in order")
	t.wait(22)
	check(ev.phase == "raid" and ev.stage == 1, "the landing starts with the beach")
	local order, bossEarly, onJetty, onHunter, objectives = {}, false, 0, 0, {}
	local junMoved = false
	local m1 = t.mark()
	local seen = {}
	local function watch()
		local st = SW.stages[ev.stage]
		if order[#order] ~= st.id then
			table.insert(order, st.id)
		end
		for _, m in ev.monsters do
			if m.hum.Health > 0 then
				if m.boss and st.id ~= "queen" then
					bossEarly = true
				end
				if not seen[m] then
					seen[m] = true
					local root = m.model.PrimaryPart
					if root then
						if flat(root.CFrame.Position, jetty) < A.SAFE.jetty - 1 then
							onJetty += 1
						end
						if not m.boss and flat(root.CFrame.Position, t.rootPos(hana.p)) < A.SAFE.hunter - 1 then
							onHunter += 1
						end
					end
				end
			end
		end
		objectives[st.id] = { objective = ev.objective, sub = ev.sub }
		if A.onIsland(t.rootPos(jun.p)) then
			junMoved = true
		end
	end
	local function killAll()
		for _, m in table.clone(ev.monsters) do
			if m.hum.Health > 0 and not m.boss then
				m.hum.Health = 0
			end
		end
	end
	-- the beach: Hana stands on one of the terrace's spawn points, so a wave would land on her
	local isl = A.saltwind.island
	t.put(hana.p, isl.rooms[1].spawns[3] + Vector3.new(0, 3, 0))
	for _ = 1, 60 do
		if ev.stage ~= 1 then
			break
		end
		watch()
		killAll()
		t.wait(1)
		watch()
	end
	check(ev.stage == 2, "the beach held: on to the egg chambers")
	-- a late joiner
	local m2 = t.mark()
	local ra = ari.call("hwArcJoin", { arc = "saltwind" })
	check(ra and ra.ok and flat(t.rootPos(ari.p), jetty) <= 30, "Ari joins late: she lands on the jetty, not in the fight", ra and ra.error)
	check(t.said(ari.p, m2, "stage 2 of 4"), "and is told the raid is at stage 2 of 4")
	for k, egg in ev.data.eggs do
		watch()
		t.put(hana.p, egg.at + Vector3.new(3, 0, 0))
		A.saltwind.burn(hana.p, egg)
		t.wait(0.5)
		watch()
		local _ = k
	end
	for _ = 1, 30 do
		if ev.stage ~= 2 then
			break
		end
		watch()
		killAll()
		t.wait(1)
	end
	check(ev.stage == 3, "the egg chambers burned: on to the tunnels")
	for _ = 1, 80 do
		if ev.stage ~= 3 then
			break
		end
		watch()
		killAll()
		t.wait(1)
	end
	check(ev.stage == 4 and ev.queen ~= nil, "the tunnels clear: the queen, at the end")
	watch()
	check(table.concat(order, ",") == "beach,eggs,tunnels,queen", "the stages came in order: beach, eggs, tunnels, queen", table.concat(order, ","))
	check(table.concat(ev.stageLog or {}, ",") == table.concat(A.STAGE_ORDER, ","), "each began once", table.concat(ev.stageLog or {}, ","))
	check(not bossEarly, "no boss existed before the last stage")
	check(onJetty == 0, "nothing of the swarm was put on the jetty", onJetty)
	check(onHunter == 0, "nothing of the swarm was put on top of a Hunter", onHunter)
	local okObj = true
	for i, st in SW.stages do
		local o = objectives[st.id]
		if not o or type(o.objective) ~= "string" or #o.objective < 8 or not string.find(tostring(o.sub), string.format("Stage %d of %d", i, #SW.stages), 1, true) then
			okObj = false
		end
	end
	check(okObj, "every stage had its objective and \"Stage n of 4\" on the HUD")
	check(not junMoved and not A.onIsland(t.rootPos(jun.p)), "Jun never said yes: he was never taken to the island")
	local vj = viewOf(jun.p, m1, ev.id)
	check(vj and string.find(tostring(vj.objective), "stage", 1, true) and vj.canJoin, "his HUD says where the raid is and how to join", vj and vj.objective)

	print("5. the queen's intro")
	local intro, spectacle = nil, false
	for _, d in cines(hana.p, m1) do
		-- (the Skyline build stages her with her own scene: worldBoss with kind2 saltwind)
		if d.kind == "bossIntro" or (d.kind == "worldBoss" and d.kind2 == "saltwind") then
			intro = d
		elseif d.kind == "worldBoss" then
			spectacle = true
		end
	end
	check(intro ~= nil and (intro.hold or 9) <= 3 and string.upper(intro.title) == string.upper(SW.queen.name) and not spectacle, "a short boss intro (3 s at most) for the Hunters on the island, not a city spectacle")
	local toJun = false
	for _, d in cines(jun.p, m1) do
		if d.kind == "bossIntro" then
			toJun = true
		end
	end
	check(not toJun, "a Hunter in the city isn't shown it")
	ev.queen.hum.Health = 0
	t.wait(3)
	check(A.saltwind.ev == nil and A.saltwind.last and A.saltwind.last.outcome == "won", "the queen falls and the raid is won")
	t.wait(32)

	print("6. the Old Crowns")
	local IV = W.INVASION
	for _, x in t.who do
		where0[x] = t.rootPos(x.p)
	end
	local m3 = t.mark()
	local iv = A.invasion.start({ rank = 3, warn = 6 })
	check(iv ~= nil and iv.phase == "warn", "a herald in the plaza")
	if not iv then
		return
	end
	t.wait(2)
	local c3 = t.fxTo(hana.p, "arcCall", m3)
	check(#c3 == 1 and c3[1].arcCall.join == nil and string.find(c3[1].arcCall.how, "DEFEND CITY", 1, true), "the call tells the plan and takes nobody anywhere")
	local moved3 = false
	for _, x in t.who do
		if flat(t.rootPos(x.p), where0[x]) > 2 then
			moved3 = true
		end
	end
	check(not moved3, "nobody is moved")
	-- Hana stands where a wave comes in, at the first front
	local f = iv.fronts[1]
	t.put(hana.p, f.pos + Vector3.new(34, 3, 0))
	local generalEarly, onHana = false, 0
	local seen3 = {}
	for _ = 1, 400 do
		if f.state ~= "waiting" and f.state ~= "waves" and f.state ~= "general" then
			break
		end
		for _, m in f.monsters do
			if not seen3[m] then
				seen3[m] = true
				local root = m.model.PrimaryPart
				if root and flat(root.CFrame.Position, t.rootPos(hana.p)) < A.SAFE.hunter - 1 then
					onHana += 1
				end
			end
			if m.boss and f.wave < IV.waves then
				generalEarly = true
			end
		end
		if f.state == "general" and f.general then
			f.general.hum.Health = 0
		else
			for _, m in f.monsters do
				if m.hum.Health > 0 and not m.boss then
					m.hum.Health = 0
				end
			end
		end
		t.wait(1)
	end
	check(table.concat(f.stageLog or {}, ",") == "wave1,wave2,wave3,general", "a front runs wave 1, 2, 3 and only then its general", table.concat(f.stageLog or {}, ","))
	check(not generalEarly, "no general before the third wave is broken")
	check(onHana == 0, "nothing came in on top of the Hunter standing there", onHana)
	check(f.state == "held", "the general falls: the front is held", f.state)
	E.finish(iv, "over")
	t.wait(3)
end)
