--[[
	THE CITY'S OWN ARCS IN LIVE PLAY (server/HunterLive/Arcs): the Old Crowns' invasion, and what a
	world boss does to the city. (The island arcs: tests/island_arcs_check, island_ground_check.)
		lune run tests/arcs_live_check
	  1. the Old Crowns: three fronts, defend points, NPC Hunters and guilds, waves, generals,
	     people sent to the shelters; a front held and a front lost; the city's marks
	  2. a world boss in the city: shops shut, streets wrecked, relief for everyone, a marker
]]
local Rig = require("./work_rig")

Rig.run("arcs_live_check", { hunters = { { "Hana", 501, 4, "fighter" }, { "Jun", 502, 3, "healer" }, { "Ari", 503, 2, "mage" } }, maxSeconds = 9000 }, function(t)
	local check, W, S = t.check, t.W, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local E = S.HunterLive.events
	local T = S.HunterLive.travel
	local Vector3 = t.Vector3
	check(A ~= nil and A.islands ~= nil and E.KINDS.invasion ~= nil, "the arcs are installed: the islands' calendar, and the invasion as a city event")
	if not A then
		return
	end
	for _, w in t.who do
		t.walk(w)
	end
	local function killAll(ev: any, only: any?)
		for _, m in table.clone(ev.monsters) do
			if m.hum.Health > 0 and (only == nil or only(m)) then
				m.hum.Health = 0
			end
		end
	end
	print("1. the Old Crowns")
	local IV = W.INVASION
	local m3 = t.mark()
	local iv = A.invasion.start({ rank = 3, warn = 6 })
	check(iv ~= nil and iv.phase == "warn" and #iv.fronts == IV.fronts, "a herald in the plaza: three fronts are named")
	if not iv then
		return
	end
	check(#t.named("DefendPoint") == 3 and #t.named("Evacuees") == 3, "each front has a defend point, and people hiding near it")
	check(t.said(hana.p, m3, string.sub(IV.news.warn, 1, 24)) and #t.fxTo(hana.p, "arcCall", m3) == 1, "the city is warned")
	local apart = true
	for i = 1, #iv.fronts do
		for j = i + 1, #iv.fronts do
			if (iv.fronts[i].pos - iv.fronts[j].pos).Magnitude < 200 then
				apart = false
			end
		end
	end
	check(apart, "the fronts are in different districts")
	t.wait(9)
	check(iv.phase == "fronts", "the fronts open")
	local f1, f2, f3 = iv.fronts[1], iv.fronts[2], iv.fronts[3]
	local npc, guild = 0, 0
	for _, f in iv.fronts do
		for _, sq in f.squads do
			npc += #sq.members
			if sq.guild and #sq.members > 0 then
				guild += 1
			end
		end
	end
	check(npc >= 6 and guild == 3, string.format("NPC Hunters and a guild's strike team fight at every front (%d NPC Hunters)", npc))
	check(#f1.monsters >= IV.per[1] and f1.wave == 1, "the first wave comes at each front")
	local fam = true
	for _, m in f1.monsters do
		if m.def.family ~= f1.def.family then
			fam = false
		end
	end
	check(fam, "each front is one Crown's army (" .. f1.def.family .. " at " .. f1.label .. ")")
	check(#iv.monsters <= IV.cap, "never more than the cap alive")
	-- evacuation
	check(A.invasion.evacuate(hana.p, f1) == false, "too far to help the people hiding")
	t.put(hana.p, f1.hide.Position + Vector3.new(3, 1, 0))
	local people0 = f1.people
	check(A.invasion.evacuate(hana.p, f1) and f1.people == people0 - 1 and f1.saved == 1, "beside them: someone is sent to the shelter")
	check(f1.hp == IV.pointHp, "a point nobody stands on holds")
	-- the fronts open one after another, so one party can answer each in turn
	check(f2.arrival > f1.arrival and f3.arrival > f2.arrival and #f2.monsters == 0 and #f3.monsters == 0, string.format("the fronts are staggered: the second opens %d s after the first, or as soon as it is held", f2.arrival - f1.arrival))
	-- fronts are won by breaking three waves, then the general
	local function win(f: any)
		for _ = 1, 200 do
			if f.state ~= "waves" then
				break
			end
			for _, m in f.monsters do
				m.hum.Health = 0
			end
			f.hp = IV.pointHp
			t.wait(2)
		end
	end
	win(f1)
	check(f1.state == "general" and f1.general and f1.general.raidBoss and f1.general.model:GetAttribute("BossName") == f1.def.name, "three waves broken at " .. f1.label .. ": " .. f1.def.name .. " comes")
	if f1.general then
		local kept = {}
		for _, sq in f1.squads do
			kept[sq] = sq.members
			sq.members = {}
		end
		t.put(jun.p, Vector3.new(900, 5, 900))
		t.put(ari.p, Vector3.new(900, 5, 930))
		t.put(hana.p, f1.pos + Vector3.new(4, 3, 0))
		local early = f1.general.guard(f1.general, 1000, false, hana.life)
		check(early == 0, "nothing hurts it while it makes its entrance")
		t.wait(6)
		if f1.general.hum.Health > 0 then
			check(math.abs(f1.general.guard(f1.general, 1000, false, hana.life) - 1000 * W.raidTake(1)) < 1, "a general can't be fought alone either")
		end
		for sq, list in kept do
			sq.members = list
		end
		E.hurt(f1.general, 300, hana.life)
		f1.general.hum.Health = 0
		t.wait(2)
		check(f1.state == "held", f1.label .. " is HELD")
	end
	-- front 2 opens at once; its point breaks
	t.wait(7)
	check(#f2.monsters > 0 and f2.wave >= 1, "with the first held, the second opens at once")
	local hp0 = f2.hp
	local on = f2.monsters[1]
	if on then
		on.hum.MaxHealth, on.hum.Health = 1e9, 1e9 -- (the front's own team hits it too: this is about the point)
	end
	for _ = 1, 3 do
		if on then
			on.model:PivotTo(t.CFrame.new(f2.pos + Vector3.new(2, 3, 0)))
		end
		t.wait(1)
	end
	check(f2.hp < hp0, "a monster standing on a defend point wears it down")
	if on then
		on.hum.Health = 0
	end
	local wrecks0 = #E.wrecks
	t.put(hana.p, f2.pos + Vector3.new(20, 4, 0)) -- (told to whoever fights there)
	f2.hp = 0
	local m4 = t.mark()
	t.wait(2)
	check(f2.state == "lost" and #E.wrecks == wrecks0 + 1 and t.said(hana.p, m4, "is LOST"), f2.label .. " is lost: its street is left wrecked")
	local lines = {}
	E.screenLines(lines)
	check(t.findText(lines, "DAMAGED: " .. f2.label), "the plaza screen lists it as damaged")
	-- front 3, then the plaza
	win(f3)
	local m5 = t.mark()
	if f3.general then
		f3.general.hum.Health = 0
	end
	t.wait(3)
	check(iv.phase == "throne" and iv.throne and iv.throne.general and iv.held == 2, "two of three held: the Borrowed Voice takes the plaza, and everyone is called there")
	if iv.throne and iv.throne.general then
		check(iv.throne.general.guard(iv.throne.general, 1000, false, hana.life) == 0, "it can't be hurt before it wakes")
		t.put(hana.p, iv.throne.pos + Vector3.new(20, 3, 0))
		t.wait(8)
		check(iv.throne.wakeAt == nil, "it wakes when the first Hunter reaches the plaza")
		E.hurt(iv.throne.general, 300, hana.life)
		iv.throne.general.hum.Health = 0
	end
	t.wait(3)
	check(A.invasion.ev == nil and A.invasion.last and A.invasion.last.outcome == "won" and A.invasion.last.held == 2, "it falls: the city held")
	local ends2 = t.fxTo(hana.p, "arcEnd", m5)
	check(#ends2 == 1 and ends2[1].arcEnd.arc == "invasion" and ends2[1].arcEnd.saved == 1 and ends2[1].arcEnd.loot ~= nil, "the end card: districts held, people saved, the ranking, top loot")
	check(hana.life.flags.invasion_won, "the life remembers it")
	local heldMarks = 0
	for _, mk in A.marks do
		if mk.kind == "held" then
			heldMarks += 1
		end
	end
	check(heldMarks == 2, "a marker stays at each front that held")
	check(#t.named("DefendPoint") == 0 and #t.named("Evacuees") == 0, "the defend points come down")
	local left = 0
	for _, r in t.h.require(t.h.serverRoot.HunterLive.Npcs).responders do
		if r.model:GetAttribute("Squad") then
			left += 1
		end
	end
	check(left == 0, "the squads go home")

	print("2. a world boss in the city")
	t.wait(5)
	local WBc = W.WORLDBOSS
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)
	local site = Map.sites[1]
	local m6 = t.mark()
	local wbEv = E.start("worldBoss", { at = site.pos, label = site.label })
	check(wbEv ~= nil and wbEv.cityFx ~= nil, "a world boss rises, and the city answers")
	if not wbEv then
		return
	end
	check(not t.said(ari.p, m6, "EVACUATION"), "nobody gets a second message for it: the notice says it once")
	t.put(hana.p, wbEv.home + Vector3.new(20, 3, 0))
	t.put(jun.p, wbEv.home + Vector3.new(900, 3, 900))
	local wrecks1 = #E.wrecks
	t.wait(WBc.damageEvery + 8)
	check(#wbEv.cityFx.wrecks >= 1, "while it walks, it wrecks a street, and the news says where")
	local lines2 = {}
	E.screenLines(lines2)
	check(t.findText(lines2, "DAMAGED: " .. wbEv.cityFx.district), "the district is marked damaged")
	E.scoreOf(wbEv, hana.p).pts += 3
	local moneyJ, moneyH = jun.life.money, hana.life.money
	local m7 = t.mark()
	wbEv.hum.Health = 0
	t.wait(2)
	check(A.worldBoss.last and A.worldBoss.last.outcome == "won", "it's brought down")
	check(jun.life.money == moneyJ + WBc.relief[wbEv.rank] and t.said(jun.p, m7, "CITY RELIEF"), "relief is paid to every Hunter in the city, even one who never reached the fight")
	check(hana.life.money > moneyH + WBc.relief[wbEv.rank], "those who fought are paid for their part on top")
	check(hana.life.flags.wb_scar and not jun.life.flags.wb_scar, "those who fought carry the mark")
	local wbMark = A.worldBoss.last.mark
	check(wbMark and string.find(wbMark.text, "HERE FELL", 1, true) and #t.fxTo(hana.p, "cityMark", m7) == 1, "a marker stays where it fell")
	local repairing = 0
	for _, w in E.wrecks do
		if w.state ~= "broken" then
			repairing += 1
		end
	end
	check(repairing >= 1 or #E.wrecks < wrecks1 + 1, "the wrecked streets get their repair crews")
	check(#A.marks <= WBc.scarsMax, "the city keeps only so many markers")
	local _ = wrecks1
end)
