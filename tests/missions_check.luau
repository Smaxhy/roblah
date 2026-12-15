--[[
	HUNTER WORK: THE MISSIONS BOARD (server/HunterLive/Missions, Games/BitLeveling/HunterWork).
		lune run tests/missions_check
	  1. the rules: a board is the same for everyone, pay and reputation, tiers, exams, sponsors
	  2. the board in the city; what a Hunter sees on it
	  3. a bounty: kills counted, paid, reputation; a job once per board; dropping one
	  4. a Gate inspection: the reading, and the needle jumping at a Red Gate
	  5. mana crystals: walked over and picked up, counted, labelled, explained; a collection job
	  6. the Field Licence exam: locked jobs, the fee, the trial, failing by the clock
	  7. an escort: the crew walks while you're near, the ambush, the arrival
	  8. a mining run: the veins, the guards, the crystals
	  9. a guard contract (Senior Licence): waves while you hold the place
	 10. a sponsor and a hired Hunter
	 11. the event cards the work leaves in a life
]]
local Rig = require("./work_rig")

Rig.run("missions_check", { hunters = { { "Hana", 501, 3, "fighter" }, { "Jun", 502, 2, "healer" } } }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun = t.who[1], t.who[2]
	local M = S.HunterLive.work
	local Vector3 = t.Vector3
	check(M ~= nil, "the missions board is installed (S.HunterLive.work)")
	if not M then
		return
	end

	print("1. the rules")
	do
		local a, b = W.board(77, 3), W.board(77, 3)
		local same = #a == W.BOARD_SIZE
		for i, m in a do
			if m.id ~= b[i].id or m.kind ~= b[i].kind or m.pay ~= b[i].pay then
				same = false
			end
		end
		check(same, "a board is the same for everyone who reads it")
		local kinds = {}
		for seed = 1, 40 do
			for _, m in W.board(seed, 3) do
				kinds[m.kind] = true
			end
		end
		local n = 0
		for _ in kinds do
			n += 1
		end
		check(n == #W.MISSION_ORDER, "all six kinds of job come up: bounty, inspection, collection, escort, mining, contract")
		local m = { kind = "bounty", pay = 100, rep = 10 }
		local p0 = W.missionPay(m, { rep = 0 })
		local p1 = W.missionPay(m, { rep = 500 })
		local p2 = W.missionPay(m, { rep = 500, sponsor = "auric" })
		check(p0 == 100 and p1 > p0 and p2 > p1, string.format("pay grows with reputation and a sponsor (%d, %d, %d)", p0, p1, p2))
		check(W.repTier(0) == 1 and W.repTier(95) == 3 and W.repTier(1e6) == #W.REP, "six tiers of reputation, Unknown to Legend")
		local okE, whyE = W.canExam({ rep = 0, grade = 0 }, W.EXAMS[1], 100)
		check(not okE and string.find(whyE, "reputation", 1, true), "an exam needs reputation first")
		check(not W.canExam({ rep = 999, grade = 0 }, W.EXAMS[2], 100), "and the one before it")
		check(not W.canSponsor({ rep = 0 }, W.SPONSORS[1]) and W.canSponsor({ rep = 999 }, W.SPONSORS[#W.SPONSORS]), "sponsors want a name people know")
	end

	-- (the jobs on the board, fixed for the check)
	local JOBS = {
		{ id = "t_bounty", kind = "bounty", rank = 3, n = 3, grade = 0, name = "Bounty", pay = 14, rep = 9 },
		{ id = "t_inspect", kind = "inspection", rank = 3, n = 1, grade = 0, name = "Gate inspection", pay = 10, rep = 8 },
		{ id = "t_collect", kind = "collection", rank = 3, n = 2, grade = 0, name = "Collection crew", pay = 11, rep = 8 },
		{ id = "t_escort", kind = "escort", rank = 3, n = 1, grade = 1, name = "Escort", pay = 18, rep = 12 },
		{ id = "t_mine", kind = "mining", rank = 3, n = 4, grade = 1, name = "Mining run", pay = 15, rep = 11 },
		{ id = "t_guard", kind = "contract", rank = 3, n = 20, grade = 2, name = "Guard contract", pay = 25, rep = 15 },
	}
	W.board = function()
		return JOBS
	end
	t.walk(hana)
	t.walk(jun)
	local work = W.state(hana.life)

	print("2. the board")
	check(#t.named("MissionBoard") == 1, "the missions board stands at the Association")
	local v = hana.call("hwWork", { op = "view" }).workBoard
	check(v and #v.missions == #JOBS and #v.exams == 3 and #v.sponsors == #W.SPONSORS, "a Hunter sees the jobs, the three exams and the sponsors")
	check(v.tier == "Unknown" and v.licence == "Hunter Licence" and #v.crystalHelp >= 3, "their standing, their licence, and what mana crystals are for")
	local locked = 0
	for _, m in v.missions do
		if m.locked then
			locked += 1
		end
	end
	check(locked == 3, "jobs above their licence are shown locked, with why")

	print("3. a bounty")
	local m0 = t.mark()
	local rt = hana.call("hwWork", { op = "take", id = "t_bounty" })
	check(rt and rt.ok and work.active and work.active.kind == "bounty", "Hana takes the bounty", rt and rt.error)
	check(#t.fxTo(hana.p, "work", m0) >= 1, "her HUD gets the job's tracker")
	local r2 = hana.call("hwWork", { op = "take", id = "t_inspect" })
	check(r2 and r2.ok == false, "one job at a time")
	local money0, rep0 = hana.life.money, work.rep
	for k = 1, 3 do
		for _, fn in S.HunterLive.killHooks do
			fn({ rank = 2 }, hana.life)
		end
		if k == 1 then
			check(work.active and work.active.progress == 1, "a monster put down counts")
		end
	end
	check(work.active == nil and work.done == 1, "three down: the job is done")
	check(hana.life.money == money0 + 14 and work.rep == rep0 + 9, "paid, and known a little better")
	check(t.said(hana.p, m0, "MISSION DONE") and hana.life.flags.work_first, "she's told, and the life remembers its first job")
	local r3 = hana.call("hwWork", { op = "take", id = "t_bounty" })
	check(r3 and r3.ok == false and string.find(tostring(r3.error), "already did", 1, true), "the same job isn't taken twice from one board")
	-- another Hunter's kills aren't hers
	jun.call("hwWork", { op = "take", id = "t_bounty" })
	for _, fn in S.HunterLive.killHooks do
		fn({ rank = 2 }, hana.life)
	end
	check(W.state(jun.life).active.progress == 0, "someone else's kills don't count for you")
	local rd = jun.call("hwWork", { op = "drop" })
	check(rd and rd.ok and W.state(jun.life).active == nil, "a job can be dropped")

	print("4. a Gate inspection")
	local inc = S.HunterLive.spawn({ kind = "gate", rank = 3 })
	t.wait(1)
	local ri = hana.call("hwWork", { op = "take", id = "t_inspect" })
	check(ri and ri.ok, "Hana takes the inspection", ri and ri.error)
	t.wait(1.5)
	check(work.active ~= nil, "nothing happens away from the Gate")
	t.put(hana.p, inc.pos + Vector3.new(10, 3, 0))
	local m1 = t.mark()
	t.wait(W.MISSIONS.inspection.hold + 1.5)
	check(work.active == nil and inc.inspected and t.said(hana.p, m1, "The reading holds"), "three seconds at the Gate: read, and it's what it says")
	work.took = {}
	inc.kind = "red"
	hana.call("hwWork", { op = "take", id = "t_inspect" })
	local m2 = t.mark()
	t.wait(W.MISSIONS.inspection.hold + 1.5)
	check(t.said(hana.p, m2, "THE NEEDLE JUMPED"), "at a Red Gate the needle jumps: an inspection warns you")
	inc.kind = "gate"
	inc.closing, inc.closeAt = true, 0
	t.wait(3)

	print("5. mana crystals")
	t.put(hana.p, Vector3.new(60, 3.2, 60))
	work.took = {}
	hana.call("hwWork", { op = "take", id = "t_collect" })
	local drop = S.HunterLive.crystals.drop
	local c1 = drop(Vector3.new(120, 0, 60), 2)
	t.wait(0.5)
	check(c1:FindFirstChild("DropLabel") ~= nil, "a crystal on the ground says what it is (a label over it)")
	local prompt = c1:FindFirstChildOfClass("ProximityPrompt")
	check(prompt and string.find(prompt.ObjectText, "mana crystal", 1, true) and string.find(prompt.ObjectText, "walk over it", 1, true), "its prompt says so too")
	t.wait(1)
	check(c1.Parent ~= nil, "far away, it stays where it is")
	local crystals0 = hana.life.mats and hana.life.mats.crystals or 0
	local money1 = hana.life.money
	local m3 = t.mark()
	t.put(hana.p, Vector3.new(120, 3.2, 62))
	t.wait(1)
	check(c1.Parent == nil and hana.life.money > money1, "walked over: picked up and sold for her")
	check((hana.life.mats.crystals or 0) > crystals0 and hana.p.Character:GetAttribute("Crystals") == hana.life.mats.crystals, "a Forge crystal kept, and the count is on the HUD")
	check(t.said(hana.p, m3, "Use Forge crystals at the Forge"), "the first one of a life explains itself")
	check(work.active and work.active.progress == 1, "the collection job counts it")
	local m4 = t.mark()
	drop(Vector3.new(121, 0, 62), 2)
	t.wait(1)
	check(work.active == nil and not t.said(hana.p, m4, "Use Forge crystals at the Forge"), "the second finishes the job (and isn't explained again)")

	print("6. the Field Licence exam")
	work.took = {}
	local re0 = hana.call("hwWork", { op = "take", id = "t_escort" })
	check(re0 and re0.ok == false and string.find(tostring(re0.error), "Field Licence", 1, true), "an escort needs the Field Licence", re0 and re0.error)
	work.rep = 0
	local rx0 = hana.call("hwWork", { op = "exam", id = "field" })
	check(rx0 and rx0.ok == false, "the exam needs reputation first", rx0 and rx0.error)
	work.rep = 60
	local money2 = hana.life.money
	local rx = hana.call("hwWork", { op = "exam", id = "field" })
	check(rx and rx.ok and hana.life.money == money2 - W.EXAMS[1].fee, "with it: the fee is paid and the trial starts", rx and rx.error)
	local run = M.run[hana.p]
	check(run and run.exam and #run.examFoes == W.EXAMS[1].foes, string.format("%d exam monsters in the yard", W.EXAMS[1].foes))
	t.wait(W.EXAMS[1].seconds + 2)
	check(work.grade == 0 and M.run[hana.p] == nil or (M.run[hana.p] and M.run[hana.p].exam == nil), "the clock runs out: failed, and the yard is cleared")
	t.wait(1)
	hana.call("hwWork", { op = "exam", id = "field" })
	run = M.run[hana.p]
	for _, m in (run and run.examFoes) or {} do
		m.hum.Health = 0
	end
	local m5 = t.mark()
	t.wait(1.5)
	check(work.grade == 1 and t.said(hana.p, m5, "EXAM PASSED") and hana.life.flags.work_grade_1, "all down in time: she holds the Field Licence")

	print("7. an escort")
	t.put(hana.p, Vector3.new(60, 3.2, 60))
	local re = hana.call("hwWork", { op = "take", id = "t_escort" })
	check(re and re.ok, "now she can take the escort", re and re.error)
	run = M.run[hana.p]
	check(run and #run.crew == 2 and run.at ~= nil, "a collection crew of two waits for her")
	if run and run.at then
		local start = run.crewPos
		t.wait(3)
		local moved = (run.crewPos - start).Magnitude
		check(moved > 5, string.format("the crew walks while she's near (%d studs in 3 s)", moved))
		t.put(hana.p, run.crewPos + Vector3.new(200, 0, 0))
		local at1 = run.crewPos
		t.wait(2)
		check((run.crewPos - at1).Magnitude < 1, "and stops when she's far")
		local ambushed, arrived = false, false
		for _ = 1, 400 do
			run = M.run[hana.p]
			if not work.active then
				arrived = true
				break
			end
			if not run then
				break
			end
			t.put(hana.p, run.crewPos + Vector3.new(4, 3, 0))
			if run.ambush then
				if not ambushed then
					ambushed = true
					local at2 = run.crewPos
					t.wait(2)
					check((run.crewPos - at2).Magnitude < 1, "halfway something comes for the crew: they stop until it's dealt with")
				end
				for _, m in run.ambush do
					m.hum.Health = 0
				end
			end
			t.wait(1)
		end
		check(ambushed and arrived and work.done >= 4, "she walks them all the way: done")
	end

	print("8. a mining run")
	t.put(hana.p, Vector3.new(60, 3.2, 60))
	local rmn = hana.call("hwWork", { op = "take", id = "t_mine" })
	check(rmn and rmn.ok, "Hana takes the mining run", rmn and rmn.error)
	run = M.run[hana.p]
	check(run and #run.veins == 4 and #run.monsters == W.MISSIONS.mining.guards and #t.named("CrystalVein") == 4, "four crystal veins at the place, and something guarding them")
	if run and run.veins then
		local c0 = hana.life.mats.crystals
		check(M.mine(hana.p, run.veins[1]) == false, "too far to mine")
		check(M.mine(jun.p, run.veins[1]) == false, "and they're hers to mine")
		for _, vein in table.clone(run.veins) do
			t.put(hana.p, vein.part.Position + Vector3.new(2, 0, 0))
			M.mine(hana.p, vein)
		end
		check(work.active == nil and hana.life.mats.crystals >= c0 + 4, string.format("all four mined: +%d Forge crystals, and the job is done", hana.life.mats.crystals - c0))
		t.wait(0.5)
		check(#t.named("CrystalVein") == 0 and M.run[hana.p] == nil, "nothing is left behind")
	end

	print("9. a guard contract")
	work.rep = 120
	hana.call("hwWork", { op = "exam", id = "senior" })
	for _, m in (M.run[hana.p] and M.run[hana.p].examFoes) or {} do
		m.hum.Health = 0
	end
	t.wait(1.5)
	check(work.grade == 2, "(she passes the Senior Licence)")
	t.put(hana.p, Vector3.new(60, 3.2, 60))
	local rgc = hana.call("hwWork", { op = "take", id = "t_guard" })
	check(rgc and rgc.ok, "Hana takes the guard contract", rgc and rgc.error)
	run = M.run[hana.p]
	if run and run.at then
		t.wait(3)
		check(run.held == 0, "nothing counts until she's at the place")
		t.put(hana.p, run.at + Vector3.new(3, 3, 0))
		t.wait(4)
		check(run.held > 2 and run.wave >= 1 and #run.monsters >= W.MISSIONS.contract.per, "at the place the clock runs and a wave comes")
		local m6 = t.mark()
		t.wait(20)
		check(work.active == nil and t.said(hana.p, m6, "The client is safe"), "held to the end: done")
	end

	print("10. a sponsor and a hired Hunter")
	work.rep = 20
	local rs0 = hana.call("hwWork", { op = "sponsor", id = "brightcup" })
	check(rs0 and rs0.ok == false, "a sponsor wants a known name", rs0 and rs0.error)
	work.rep = 100
	local rs = hana.call("hwWork", { op = "sponsor", id = "brightcup" })
	check(rs and rs.ok and work.sponsor == "brightcup" and hana.life.flags.work_sponsored, "Brightcup Tea signs her", rs and rs.error)
	local withSp = W.missionPay({ pay = 100, rep = 10 }, work)
	work.sponsor = nil
	check(withSp > W.missionPay({ pay = 100, rep = 10 }, work), "and every job pays their share on top")
	work.sponsor = "brightcup"
	local rhj = jun.call("hwWork", { op = "hire" })
	check(rhj and rhj.ok == false and string.find(tostring(rhj.error), "Senior Licence", 1, true), "hiring a Hunter needs the Senior Licence")
	local money3 = hana.life.money
	local rh = hana.call("hwWork", { op = "hire" })
	check(rh and rh.ok and hana.life.money == money3 - W.HIRE.cost[3], "Hana hires one: " .. tostring(rh and (rh.toast or rh.error)))
	local hired = M.run[hana.p] and M.run[hana.p].hired
	check(hired ~= nil and hired.model.Parent ~= nil and hired.model:GetAttribute("NpcHunter") == true, "an NPC Hunter stands beside her")
	check(hana.call("hwWork", { op = "hire" }).ok == false, "one at a time")
	t.wait(W.HIRE.seconds + 2)
	check(M.run[hana.p] == nil or M.run[hana.p].hired == nil, "their time runs out and they go home")

	print("11. the event cards")
	local cards = 0
	for _, id in { "wk_first_job", "wk_trusted", "wk_field_licence", "wk_sponsor_shoot", "wk_hunt_story", "wk_hunt_top", "wk_red_out", "wk_abroad", "wk_saltwind", "wk_crowns", "wk_scar" } do
		local ev = t.sim.eventsById[id]
		if ev and ev.once and ev.when and ev.when.flags and #ev.choices >= 2 then
			cards += 1
		end
	end
	check(cards == 11, "eleven cards the live work leaves in a life, each behind the flag the city sets")
	local Conditions = S.Engine.Conditions
	local fresh = t.sim:newLife({ seed = 99, difficulty = "normal" })
	fresh.age = 20
	check(not Conditions.check(t.sim.eventsById.wk_first_job.when, fresh, t.sim.pack) and Conditions.check(t.sim.eventsById.wk_first_job.when, hana.life, t.sim.pack), "a life that never did a job never sees its card; Hana's can")
end)
