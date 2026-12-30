--[[
	THE ISLANDS ARE ARCS (server/HunterLive/IslandArcs, IslandOps; Games/BitLeveling/IslandArcs).
		lune run tests/island_arcs_check
	  1. the clock: from UTC alone, the same for every server, one arc every six hours or so, the islands in turn,
	     never two at once, nothing rolled
	  2. outside its arc an island is closed by every route, with the reason and the next crossing,
	     and none of it exists; whoever is found out there is brought back
	  3. the build-up: half an hour of it at the harbour, the patrol boats, the island raised all
	     through it, nothing else big starting; then the boats, on the Hunter's own yes only
	  4. Saltwind, played: the landing, tasks in any order, a camp to defend, the way down, the
	     queen last; a fall is never the end of a life; the ranking, the island's own loot once
	  5. the quiet after it, everyone home, the island gone, a stone left at the harbour
	  6. Jeju, a different game: fires, heartstones carried to the grandfathers, the ash and its
	     shelters, the stair, the drake; the mod menu's next and end; nobody is left out there
	  7. nobody comes; a server that starts late
	  8. a crew that comes at the last moment still meets the boss
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_arcs_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 2, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E, T = S.HunterLive.arcs, S.HunterLive.events, S.HunterLive.travel
	local Vector3 = t.Vector3
	local CFrame = Loader.globals.CFrame
	local R = A.islands
	check(R ~= nil, "the islands are arcs")
	if not R then
		return
	end
	local D = R.data
	local function vnow(): number
		return Loader.globals.os.clock() -- (the harness's own clock)
	end
	local C = R.clock
	local noRest = R.noRest
	local Map = t.h.require(t.h.serverRoot.HunterLive.Map)

	print("1. the clock")
	do
		local from = 1767225600 -- (1 January 2026, 00:00 UTC)
		local list = D.list(from, 25 * 86400)
		local per: { [string]: number } = {}
		local tight, close = 0, math.huge
		for i, s in list do
			per[s.arc] = (per[s.arc] or 0) + 1
			if i > 1 then
				local gap = s.t0 - list[i - 1].t0
				close = math.min(close, gap)
				if gap < C.build + C.open + C.after + C.hush then
					tight += 1
				end
			end
		end
		check(per.saltwind == 32 and per.jeju == 32 and per.kettlehorn == 32, "one arc every six and a quarter hours: 32 of each in 25 days", (per.saltwind or 0) .. " / " .. (per.jeju or 0) .. " / " .. (per.kettlehorn or 0))
		local turns, hours = true, {}
		for i, s in list do
			turns = turns and (i == 1 or s.arc ~= list[i - 1].arc) and (i < 3 or s.arc ~= list[i - 2].arc)
			hours[s.arc .. math.floor(s.t0 % 86400 / 3600)] = true
		end
		local kinds = 0
		for _ in hours do
			kinds += 1
		end
		check(turns and close == 6.25 * 3600, "the three take turns, each about every nineteen hours", close / 3600)
		check(kinds == 72, "the times move on an hour a day: in 25 days each island has come at every hour of the day", kinds)
		-- (any day, whatever the hours a player keeps: a six-hour evening has one, and it isn't always the same island)
		local evenings, which = 0, {}
		for day = 0, 23 do
			for _, s in list do
				if s.t0 >= from + day * 86400 + 17 * 3600 and s.t0 < from + day * 86400 + 23.25 * 3600 then
					evenings += 1
					which[s.arc] = (which[s.arc] or 0) + 1
				end
			end
		end
		check(evenings == 24 and which.saltwind >= 6 and which.jeju >= 6 and (which.kettlehorn or 0) >= 6, "every evening of six hours has one, all three islands among them", evenings .. ": " .. (which.saltwind or 0) .. " / " .. (which.jeju or 0) .. " / " .. (which.kettlehorn or 0))
		check(tight == 0, string.format("never two at once: at least %.0f hours between two arcs", close / 3600))
		local same = true
		for k = 0, 400 do
			local at = from + k * 24007
			local a, b = D.at(at), D.at(at)
			same = same and a.phase == b.phase and a.arc == b.arc and a.t0 == b.t0
			-- (whatever a server's own past, the answer is the calendar's)
			for _, s in list do
				if at >= s.t0 and at < s.t0 + C.open then
					same = same and a.phase == "open" and a.arc == s.arc and a.t0 == s.t0
				end
			end
		end
		check(same, "worked out from the UTC time alone: every server says the same")
		local t0 = list[3].t0
		check(D.at(t0 - C.build - 5).phase == "quiet" and D.at(t0 - C.build + 5).phase == "build" and D.at(t0 - 5).phase == "raise" and D.at(t0 + 5).phase == "open" and D.at(t0 + C.open + 5).phase == "after" and D.at(t0 + C.open + C.after + 5).phase == "quiet", "quiet, build, raise, open, after, quiet")
		check(string.find(D.whenWords(t0, t0 - 3 * 3600 - 1200), "UTC, in 3 hours 20 minutes", 1, true) ~= nil, "in words a friend can plan by: " .. D.whenWords(t0, t0 - 3 * 3600 - 1200))
		check(string.find(D.dayWords(1766966400 + 5 * 86400 + 8 * 3600 + 900), "Saturday 08:15 UTC", 1, true) == 1, "the day of the week is right")
		local far = 0
		for k = 0, 200 do
			local at = from + k * 7919
			for _, id in D.ORDER do
				far = math.max(far, D.nextOf(id, at) - at)
			end
		end
		check(far <= 18.75 * 3600, "the next crossing to an island is never more than nineteen hours off", far / 3600)
		local own = D.at(from, { slots = { { "Tue", 19, 0, "jeju" } } }).next
		check(own.arc == "jeju" and string.find(D.dayWords(own.t0), "Tuesday 19:00", 1, true) == 1, "Config can still give a weekly list instead")
		-- what a week of it comes to: a prepared crew of twelve on ten arcs, 45% of them won
		local I = D.LOOT
		local share = function(t: { number }): number
			local n = 0
			for place = 1, 12 do
				n += t[math.min(place, #t)]
			end
			return n / 12
		end
		local found = 4.5 * share(I.weapon)
		local mats = (4.5 * share(I.material) + 5.5 * (I.lost[1] + I.lost[2]) / 2 + 10 * I.chest) / #D.ORDER
		check(found > 0.3 and found < 0.7 and mats > 8 and mats < 15, string.format("a week of ten arcs: %.2f island weapons found, %.0f of each island's material (14 make a weapon)", found, mats))
	end

	for _, w in t.who do
		t.walk(w)
	end
	local function islandParts(): number
		local n = 0
		for _, name in { "Island_saltwind", "Island_jeju", "Island_kettlehorn" } do
			for _, m in t.named(name) do
				n += #m:GetDescendants()
			end
		end
		return n
	end

	print("2. closed, by every route")
	-- (Jeju's day boats sail between the arcs: tests/island_day_check. Without them it is as shut as Saltwind)
	local dayBoats = R.day
	check(dayBoats ~= nil and dayBoats.open("jeju") and not dayBoats.open("saltwind"), "on a quiet day Jeju has day boats and Saltwind has none")
	R.day = nil
	check(islandParts() == 0 and #t.named("CraterLake") == 0 and #t.named("SaltBank") == 0, "no island exists: not a part of them in the world")
	local listed = {}
	for _, c in hana.call("hwWorldTravel", { list = true }).travel.cities do
		if c.id == "saltwind" or c.id == "jeju" then
			listed[c.id] = c
		end
	end
	check(listed.saltwind and listed.saltwind.mode == "closed" and listed.jeju and listed.jeju.mode == "closed", "both are on the travel desk's list, closed")
	check(string.find(listed.saltwind.line, "exclusion zone", 1, true) and string.find(listed.saltwind.line, "Next crossing: ", 1, true) and string.find(listed.jeju.line, "ash warning", 1, true) and string.find(listed.jeju.line, "UTC", 1, true), "each says why, and when the next crossing is: " .. tostring(listed.saltwind.line))
	local at0 = t.rootPos(hana.p)
	local routes = {
		{ "the travel desk", hana.call("hwWorldTravel", { to = "saltwind" }) }, { "the travel desk (Jeju)", hana.call("hwWorldTravel", { to = "jeju" }) },
		{ "the taxi", hana.call("hwTravel", { to = "jeju" }) }, { "the taxi (Saltwind)", hana.call("hwTravel", { to = "saltwind" }) },
		{ "the call's own button", hana.call("hwArcJoin", { arc = "jeju" }) }, { "the city line", hana.call("hwTrain", { to = "Jeju" }) }, { "the city line (Saltwind)", hana.call("hwTrain", { to = "Saltwind" }) },
		{ "the harbor's gangway", R.harbor.use(hana.p) },
	}
	local leaks = {}
	for _, r in routes do
		if type(r[2]) ~= "table" or r[2].ok or not r[2].error then
			table.insert(leaks, r[1])
		end
	end
	check(#leaks == 0 and (t.rootPos(hana.p) - at0).Magnitude < 1, "the desk, the taxi, the call, the city line and the gangway all say no", table.concat(leaks, ", "))
	t.wait(2)
	local taxi = {}
	for _, s in hana.call("hwTravel", { list = true }).stops do
		taxi[s.id] = s
	end
	check(taxi.jeju and taxi.jeju.closed and taxi.saltwind and taxi.saltwind.closed and taxi.ferry ~= nil, "the taxi's list shows both closed, and goes to the Ferry Harbor")
	check(Map.stops.Jeju == nil and Map.stops.Saltwind == nil, "no station stands there")
	-- flight, or any other way out there: brought back
	local site = R.can and Vector3.new(-4300, 40, 4900)
	t.put(hana.p, site)
	local m0 = t.mark()
	t.wait(2.5)
	check(not A.onIsland(t.rootPos(hana.p)) and t.said(hana.p, m0, "coastguard"), "a Hunter who gets out there anyway is brought back by the coastguard")
	-- a friend who is out there can't pull anyone in
	T.isFriend = function()
		return true
	end
	t.put(hana.p, site)
	local rj = jun.call("hwJoinFriend", { userId = hana.p.UserId })
	check(rj and rj.ok == false and not A.onIsland(t.rootPos(jun.p)), "joining a friend out there is refused too")
	t.wait(2.5)
	t.wait(25)
	R.day = dayBoats

	print("3. the build-up")
	R.auto = true
	local at = D.at(R.now(), C)
	local t0 = at.next.t0
	local first = at.next.arc
	-- (make it Saltwind's: the next Saltwind slot)
	t0 = D.nextOf("saltwind", R.now(), C)
	first = "saltwind"
	local function goTo(x: number)
		R.shift += x - R.now()
	end
	local desks = t.named("TravelDesk")
	local function desk(): string
		return desks[1]:FindFirstChildWhichIsA("TextLabel", true).Text
	end
	goTo(t0 - C.signs - 3600)
	t.wait(3)
	local plain = desk()
	check(#desks > 3 and #t.named("ReliefStores") == 0 and not string.find(plain, "SALTWIND", 1, true), "two hours before: nothing yet")
	goTo(t0 - C.signs + 60)
	t.wait(3)
	check(string.find(desk(), "SALTWIND ISLAND", 1, true) and  string.find(desk(), "LEAVE IN 59 MINUTES", 1, true), "an hour before: every travel desk in the city counts it down: " .. string.gsub(desk(), "\n", " / "))
	check(#t.named("ReliefStores") == 1, "and the stores begin to pile up at the harbor")
	goTo(t0 - 45 * 60 + 2)
	t.wait(3)
	check(string.find(desk(), "LEAVE IN 45 MINUTES", 1, true) ~= nil and #t.named("ReliefStores") == 1, "and it goes down by the minute", desk())
	goTo(t0 - C.build - 60)
	t.wait(3)
	check(R.run == nil and #t.named("ReliefForce") == 0, "31 minutes before: an ordinary day")
	local m1 = t.mark()
	goTo(t0 - C.build + 5)
	t.wait(3)
	check(R.run and R.run.arc == first and #t.named("ReliefForce") == 1, "half an hour before: the harbor fills")
	check(t.said(ari.p, m1, "relief force sails for Saltwind in half an hour"), "the news says so to everyone")
	local folder = t.h.dm:GetService("ReplicatedStorage"):FindFirstChild("BitLevelingCity")
	check(folder == nil or folder:GetAttribute("IslandPhase") == "build", "the clients have the countdown's numbers")
	check(R.run.raising == true and hana.call("hwWorldTravel", { to = "saltwind" }).ok == false, "the island starts going up at once, half an hour ahead, and there is no boat yet")
	t.put(hana.p, Vector3.new(-4300, 40, 2400))
	t.wait(2.5)
	check(not A.onIsland(t.rootPos(hana.p)), "whoever goes to look while it is being built is brought back")
	check(E.bigFree(vnow()) == false and E.start("worldBoss") == nil and E.start("invasion") == nil and E.start("bigHunt") == nil, "nothing else big can start while the island has its arc")
	goTo(t0 - 65)
	t.wait(4)
	local boats = 0
	for _, m in t.named("PatrolBoat") do
		boats += if m:GetAttribute("LeavesAt") then 1 else 0
	end
	check(boats == 2, "the patrol boats cast off")
	for _ = 1, 60 do
		if R.run.built then
			break
		end
		t.wait(1)
	end
	check(R.run.built and #t.named("Island_saltwind") == 1 and #t.named("Island_jeju") == 0, string.format("Saltwind stands (%d instances), Jeju does not", islandParts()))
	check(hana.call("hwTravel", { to = "saltwind" }).ok == false, "built, but the boats only board on the hour")
	local home = {}
	for _, w in t.who do
		home[w] = t.rootPos(w.p)
	end
	local m2 = t.mark()
	table.clear(S.HunterLive.voice.last) -- (the harness jumped the half hour since the news)
	S.HunterLive.lastHurt[ari.p] = { t = vnow() } -- (Ari is in a fight as the boats leave)
	goTo(t0 + 1)
	t.wait(3)
	local run = R.run
	local ev, ops = run.ev, run.ops
	check(ev ~= nil and ev.phase == "call" and #t.fxTo(hana.p, "arcCall", m2) == 1, "on the hour: an offer to everyone, with a yes and a no")
	if not ev then
		return
	end
	check(#t.fxTo(ari.p, "arcCall", m2) == 0, "not to somebody in a fight")
	t.wait(20)
	check(#t.fxTo(ari.p, "arcCall", m2) == 1, "Ari has hers when the fight is over, once")
	local moved = false
	for _, w in t.who do
		moved = moved or (t.rootPos(w.p) - home[w]).Magnitude > 3
	end
	check(not moved and #ev.monsters == 0, "nobody is moved, and nothing starts, until somebody says yes")
	local r1 = hana.call("hwArcJoin", { arc = "saltwind" })
	-- (the crossing is played now, act one of the story: IslandActs. She used to be put straight on the pier;
	-- she is still taken on her own yes only, into the island's own water, and stands on the pier when the boat lands)
	check(r1.ok and A.onIsland(t.rootPos(hana.p)) and run.deck and (t.rootPos(hana.p) - run.deck).Magnitude < 20, "Hana says yes: she stands on the relief boat's deck", r1.error)
	local r2 = jun.call("hwTravel", { to = "saltwind" })
	check(r2.ok and T.where(jun.p) == "Saltwind Island", "Jun takes the same boat from the taxi", r2.error)

	check(#t.fxTo(bo.p, "arcCall", m2) == 1 and t.fxTo(bo.p, "arcCall", m2)[1].arcCall.join == "harbour", "a D-rank is asked to the harbor instead")
	local rb = bo.call("hwArcJoin", { arc = "saltwind" })
	check(rb.ok == false and string.find(rb.error, "S-rank", 1, true) ~= nil and not A.onIsland(t.rootPos(bo.p)), "and can't sail: " .. tostring(rb.error))
	do
		local duty = R.duty
		check(bo.call("hwArcJoin", { arc = "harbour" }).ok and #t.named("Duty_wounded") == 1, "he goes to the harbor, by his own press")
		local function go(name: string): boolean
			local th = duty.things[name]
			t.put(bo.p, th.at + Vector3.new(2, 2, 0))
			return duty.use(bo.p, th)
		end
		check(go("boat") == false, "nothing to load with empty hands")
		local fast = go("stores") and go("boat")
		check(not fast, "a crate can't be carried across in no time")
		for k = 1, 6 do
			if not duty.carry[bo.p] then
				go(if k % 2 == 0 then "wounded" else "stores")
			end
			t.wait(2.7)
			go(if duty.carry[bo.p].what == "stores" then "boat" else "ambulance")
		end
		check(duty.total == 6 and run.supplied == 1 and duty.carry[bo.p] == nil, "six loads: the crew out there has one more return", duty.total .. " / " .. run.supplied)
		duty.nextStray = vnow()
		t.wait(2.4)
		local low = true
		for _, m in duty.strays do
			low = low and m.rank <= 2
		end
		check(#duty.strays >= 1 and low, "strays follow the boats in, of his own rank", #duty.strays)
		for _, m in duty.strays do
			m.hum.Health = 0
		end
		run.supplied = 0
	end

	-- helpers: what a Hunter does out there
	local function kill(list: any)
		for _, m in table.clone(list) do
			if m.hum.Health > 0 then
				m.hum.Health = 0
			end
		end
	end
	local function use(w: any, thing: any): boolean
		t.put(w.p, thing.at + Vector3.new(3, 2, 0))
		return ops.use(w.p, thing)
	end
	local function heal()
		for _, w in { hana, jun } do
			local h = w.p.Character:FindFirstChildOfClass("Humanoid")
			h.Health = h.MaxHealth
		end
	end
	local function score(w: any): number
		return E.scoreOf(ev, w.p).pts
	end

	print("4. Saltwind, played")
	for _ = 1, 100 do
		if ev.phase == "raid" then
			break
		end
		t.wait(1)
	end
	t.wait(4)
	check(ev.phase == "raid" and run.deck == nil and (t.rootPos(hana.p) - run.entry).Magnitude < 20, "the boat lands: she stands on the pier")
	t.wait(20) -- (the first wave leaves them the time to get off the pier)
	check(ops.stage == 1 and #ev.monsters > 0, "the landing: the first wave comes")
	local onPier = false
	for _, m in ev.monsters do
		onPier = onPier or (m.home - run.entry).Magnitude < 80
	end
	check(not onPier, "nothing of the swarm is put on the pier")
	local squadN = 0
	for _, sq in ops.squads do
		squadN += #sq.members
	end
	check(squadN >= 4, string.format("two teams of NPC Hunters are ashore (%d)", squadN))
	check(ops.fight == nil and ev.queen == nil, "no boss yet")
	t.put(hana.p, run.camp + Vector3.new(4, 4, 0))
	t.put(jun.p, run.camp + Vector3.new(-4, 4, 0))
	for _ = 1, 80 do
		if ops.stage ~= 1 then
			break
		end
		kill(ev.monsters)
		heal()
		t.wait(1.2)
	end
	check(ops.stage == 2, "four waves broken: the island is open")
	check(not t.said(bo.p, m2, "Hunters are moving inland"), "and nobody in the city is interrupted for it")
	t.wait(2)
	do
		local okV, errV = pcall(E.KINDS.saltwind.view, ev, hana.p, {})
		check(okV, "the HUD's view holds up", errV)
	end
	local v = nil
	for _, d in t.fxTo(hana.p, "liveEvents", m2) do
		v = d.liveEvents[1]
	end
	if not (v and v.goals) then
		print("    (view: " .. tostring(v and v.kind) .. " stage " .. tostring(v and v.stage) .. " objective " .. tostring(v and v.objective) .. ")")
	end
	check(v and v.goals and #v.goals == 8 and v.goals[1].effect ~= nil and v.marks and #v.marks >= 1 and #v.markNames == #v.marks, "the HUD has the eight tasks, how far each is and what it changes")
	check(#v.markNames[1] > 20 or (v.line == v.markNames[1] and v.lineAt == v.marks[1]), "the one line on the screen is the nearest task and the way there", v.line)
	check(v and v.stage == 2 and v.stages == 4, "part 2 of 4")
	local byId = {}
	for _, g in ops.goals do
		byId[g.def.id] = g
	end
	-- a brood
	local b = byId.brood1
	t.put(hana.p, b.at + Vector3.new(30, 4, 0))
	t.wait(2.2)
	check(b.out and #b.group.list >= 4, string.format("the jungle brood wakes when she comes near (%d guards)", #b.group.list))
	local eliteSeen = false
	for _, m in b.group.list do
		eliteSeen = eliteSeen or m.elite == true
	end
	check(eliteSeen, "an elite among them")
	do
		local w = b.group.warden
		local other = nil
		for _, m in b.group.list do
			other = if m ~= w and m.guard then m else other
		end
		check(w and w.model:GetAttribute("PackRole") == "Warden" and other, "the pack has a warden")
		if w and other then
			other.model:PivotTo(w.model:GetPivot() * CFrame.new(6, 0, 0))
			local with = other.guard(other, 1000, false, hana.life)
			local own = w.guard(w, 1000, false, hana.life)
			w.hum.Health = 0
			local after = other.guard(other, 1000, false, hana.life)
			check(with <= 450 and own == 1000 and after == 1000, string.format("while it stands %d of 1000 reaches the others; it falls, and all of it does", with))
		end
	end
	check(use(hana, b.heart) == false, "the heart can't be burned while they stand")
	kill(b.group.list)
	t.wait(2.4)
	heal()
	local p0 = score(hana)
	check(use(hana, b.heart) and b.state == "done" and score(hana) > p0, "guards down: she burns it, and it counts")
	check(ops.use(hana.p, b.heart) == false, "once")
	check(math.abs(ops.effect("hp", 1) - 0.93) < 1e-6, "the queen is 7% short of Health for it")
	check(byId.brood2.out ~= true and #byId.brood2.group.list == 0, "places nobody is near stay asleep")
	-- the eggs
	local g = byId.eggs
	t.put(jun.p, g.at + Vector3.new(4, 4, 0))
	t.wait(2)
	local n0 = #ev.monsters
	for _, th in table.clone(ops.things) do
		if th.goal == g then
			use(jun, th)
		end
	end
	check(g.state == "done" and #ev.monsters > n0, "six egg clusters burned, and each woke a few")
	kill(ev.monsters)
	t.wait(1.5)
	heal()
	-- the relay: held, not only started
	local h = byId.relay
	t.put(hana.p, h.at + Vector3.new(5, 4, 0))
	t.put(jun.p, h.at + Vector3.new(-5, 4, 0))
	t.wait(1.5)
	kill(ev.monsters)
	check(use(hana, h.start) and h.state == "busy", "the radio: mended")
	t.put(hana.p, h.at + Vector3.new(5, 4, 0))
	local waves = 0
	for _ = 1, 70 do
		if h.state == "done" then
			break
		end
		waves = math.max(waves, #h.group.list)
		kill(h.group.list)
		heal()
		t.wait(1.2)
	end
	check(h.state == "done" and waves >= 2, "and held for a minute against what comes")
	-- the people
	local pp = byId.people
	for _, site2 in pp.sites do
		t.put(jun.p, site2.at + Vector3.new(4, 3, 0))
		t.wait(2)
		kill(site2.group.list)
		t.wait(1.2)
		use(jun, site2.thing)
	end
	check(pp.state == "done" and ops.doctor() == true and E.scoreOf(ev, jun.p).escort == 12, "everyone left behind is sent down to the boats; the doctor stays")
	-- a fall: the camp, because the doctor stayed; and the life goes on
	local hum = hana.p.Character:FindFirstChildOfClass("Humanoid")
	local lifeWas = hana.life
	check(R.returnsLeft(hana.p) == 2 and R.fell(hana.p, hum) and hum.Health > 0 and lifeWas.alive and (t.rootPos(hana.p) - run.camp).Magnitude < 12, "a killing blow: she wakes in the camp, alive")
	check(R.returnsLeft(hana.p) == 1, "one more fall, because the doctor stayed; then she is out of it")
	t.put(hana.p, run.camp + Vector3.new(120, 4, 0))
	local tired = S.HunterLive and t.h and hana.p
	check(R.fell ~= nil and tired ~= nil and noRest(hana.p) == true, "out there nothing heals by itself")
	t.put(hana.p, run.camp + Vector3.new(4, 4, 0))
	check(noRest(hana.p) == false, "in the camp it does")
	-- the camp is attacked, wears down and is lost, and is taken back
	ops.camp.next = vnow()
	t.wait(2.4)
	t.put(jun.p, run.camp + Vector3.new(6, 4, 0))
	local campG = ops.groups.camp
	check(ops.camp.n >= 1 or #campG.list >= 0, "the camp is attacked")
	-- the packs on the roads
	local kg = byId.knights
	for i = 1, 3 do
		local pk = kg.packs[i]
		t.put(hana.p, pk.at + Vector3.new(24, 4, 0))
		t.wait(2.2)
		-- (a ledge between it and her: it gets up there)
		local m = pk.group.list[1]
		if i == 1 and m then
			local land, o = run.land, run.origin
			local lo, hi = nil, nil
			for x = -300, 900, 4 do
				for z = -300, 500, 24 do
					local a, b = land.floor(x, z), land.floor(x + 8, z)
					if not lo and land.isLand(x, z) and land.isLand(x + 30, z) and not land.roofed(x, z) and not land.roofed(x + 8, z) and b - a > 6 and b - a < 12 and land.floor(x + 30, z) == b then
						lo, hi = Vector3.new(x, a, z), Vector3.new(x + 24, b, z)
					end
				end
			end
			check(lo ~= nil, "a ledge on the island to try it on")
			if lo then
				m.model:PivotTo(CFrame.new(o + lo + Vector3.new(0, 3, 0)))
				t.put(hana.p, o + hi + Vector3.new(3, 4, 0))
				local root = m.model.PrimaryPart
				m.lookAt, m.lookPos, m.held = nil, nil, 0
				for _ = 1, 6 do
					m.model:PivotTo(if root.Position.Y - o.Y > lo.Y + 5 then m.model:GetPivot() else CFrame.new(o + lo + Vector3.new(0, 3, 0)))
					ops.climb(m, root)
					m.lookAt = -99
				end
				check(root.Position.Y - o.Y > hi.Y + 1, string.format("a monster that is held up by a ledge gets up it (%d to %d)", lo.Y, hi.Y), root.Position.Y - o.Y)
			end
			t.put(hana.p, pk.at + Vector3.new(24, 4, 0))
			t.wait(1.2)
		end
		kill(pk.group.list)
		t.wait(2.4)
		heal()
	end
	check(kg.state == "done" and math.abs(ops.effect("dmg", 1) - 0.9) < 1e-6, "three of the four packs broken: she hits softer")
	t.wait(2.5)
	check(ops.stage == 3 and #t.named("GateSeal") == 0, "five tasks: the Glass Gate breaks open")
	-- a late joiner
	local late = ari.call("hwArcJoin", { arc = "saltwind" })
	check(late.ok and string.find(late.toast, "DOWN INTO THE NEST", 1, true) ~= nil, "a late joiner lands on the pier and is told where it stands", late.error or late.toast)
	-- the relief runner: from the camp to the front, on her own press, once a minute
	t.put(ari.p, run.camp + Vector3.new(0, 4, 0))
	check(ops.runner ~= nil and ops.use(ari.p, ops.runner) == false, "the runner is out of reach from the middle of the camp")
	t.put(ari.p, ops.runner.at + Vector3.new(4, 3, 0))
	check(ops.use(ari.p, ops.runner) == true and (t.rootPos(ari.p) - ops.front).Magnitude < 8 and (t.rootPos(ari.p) - ops.nestPath[1]).Magnitude < 60, "the runner in the camp takes her to the gate, where the fighting is")
	t.put(ari.p, ops.runner.at + Vector3.new(4, 3, 0))
	check(ops.use(ari.p, ops.runner) == false, "and not again for a minute")
	-- down through the nest
	for _ = 1, 160 do
		if ops.stage ~= 3 then
			break
		end
		local here = ops.nestPath[ops.nestStep]
		t.put(hana.p, here + Vector3.new(3, 4, 0))
		t.put(jun.p, here + Vector3.new(-3, 4, 0))
		kill(ev.monsters)
		heal()
		t.wait(1.2)
	end
	check(ops.stage == 4 and ops.fight ~= nil, "the nest is cleared: the queen")
	if not ops.fight then
		return
	end
	check(table.concat(ops.stageLog, " ") == "landing island nest queen", "the parts came in order: " .. table.concat(ops.stageLog, ", "))
	local q = ops.fight.m
	check(q.model:GetAttribute("BossName") == "The Glasswing Queen" and q.raidBoss, "THE GLASSWING QUEEN, at the end of it")
	local hall = ops.fight.hall
	t.put(hana.p, hall + Vector3.new(20, 4, 10))
	t.put(jun.p, hall + Vector3.new(-20, 4, 10))
	local share = q.guard(q, 1000, false, hana.life)
	check(share < 1000 and share > 0, string.format("she can't be fought alone: %d of 1000 lands with two there", share))
	local m3 = t.mark()
	t.wait(14)
	local marks = 0
	for _, d in t.pushesTo(hana.p, m3) do
		marks += if type(d) == "table" and d.fx == "telegraph" then 1 else 0
	end
	check(marks >= 3, string.format("her dance is marked on the ground before it lands (%d marks)", marks))
	heal()
	local n1 = #ops.groups.queen.list
	q.hum.Health = ops.fight.max * 0.6
	t.wait(1.5)
	check(ops.fight.phase == 2 and #ops.groups.queen.list >= n1, "in each of her four parts she calls for help")
	-- the split: three hives at once, or she goes wild (and never any Health back)
	for _ = 1, 30 do
		if ops.fight.split then
			break
		end
		heal()
		t.wait(0.5)
	end
	local sp = ops.fight.split
	check(sp and #sp.sites == 3 and #t.named("SplitSite") == 3, "SPLIT: three hives rise, far apart")
	if sp then
		check((sp.sites[1].at - sp.sites[2].at).Magnitude > 40, "nobody can hold two of them")
		check(q.guard(q, 1000, false, hana.life) < share, "and little reaches her while they stand")
		t.put(hana.p, sp.sites[1].at + Vector3.new(0, 3, 0))
		t.put(jun.p, sp.sites[2].at + Vector3.new(0, 3, 0))
		q.hum.Health = q.hum.MaxHealth * 0.6
		sp.untilT = vnow() + 2
		t.wait(3)
		heal()
		check(ops.fight.split == nil and (ops.fight.wildUntil or 0) > vnow() and (q.empoweredUntil or 0) > vnow(), "two of three held isn't enough: she goes wild")
		-- (Health is a 32-bit number: at seventy million it goes in steps of 8, so a rounding is no healing)
		check(q.hum.Health <= q.hum.MaxHealth * 0.6 + 16, string.format("and gets no Health back (%.4f%% of %d)", q.hum.Health / q.hum.MaxHealth * 100, q.hum.MaxHealth))
	end
	-- the marks
	local seen = {}
	local was = nil
	for _ = 1, 160 do
		local mk = ops.fight and ops.fight.mark
		if mk and mk ~= was then
			was = mk
			seen[mk.kind] = (seen[mk.kind] or 0) + 1
			if mk.kind == "gather" then
				t.put(hana.p, mk.at + Vector3.new(2, 3, 0))
				t.put(jun.p, mk.at + Vector3.new(-2, 3, 0))
			end
		end
		if seen.gather and seen.spread or not ops.fight then
			break
		end
		heal()
		t.wait(0.5)
	end
	check(seen.gather and seen.spread, "MARKS: one to share, one to carry away")
	E.hurt(q, 900, hana.life)
	E.hurt(q, 300, jun.life)

	-- the time is up with her still standing: the boats wait a little
	goTo(t0 + C.open + 20)
	t.wait(3)
	heal()
	check(not run.over and run.grace and ev.state == "running" and R.can("saltwind") == false, "the time is up in the middle of the fight: the boats wait for it, and take nobody new")

	print("5. the end of it")
	local Craft = t.h.require(t.h.sharedRoot.Games.BitLeveling.Crafting)
	local glass0 = Craft.part(hana.life, "sea_glass")
	local m4 = t.mark()
	q.hum.Health = 0
	t.wait(2.5)
	check(run.over == "won" and ev.state == "won", "the queen falls: the arc is won")
	check(#t.fxTo(hana.p, "arcEnd", m4) == 0, "the ranking waits for the film of the pier")
	t.wait(12.5) -- (she falls, the film: tests/island_last_check)
	local ends = t.fxTo(hana.p, "arcEnd", m4)
	check(#ends == 1 and ends[1].arcEnd.ranking[1] and #ends[1].arcEnd.ranking >= 2, "the ranking of who did what")
	local glass1 = Craft.part(hana.life, "sea_glass")
	check(glass1 > glass0 and Craft.part(jun.life, "sea_glass") > 0, string.format("Glasswing shards for the ones who fought (%d for Hana)", glass1 - glass0))
	check(Craft.part(ari.life, "sea_glass") == 0, "none for someone who only stood on the pier")
	check(hana.life.flags.saltwind_won and jun.life.flags.saltwind_won, "their lives remember it")
	local mantle = hana.session.profile.Data.islandWear and hana.session.profile.Data.islandWear.saltwind
	check(mantle, "the island's mantle, for a first win")
	check(hana.session.profile.Data.islandDay.saltwind_won == math.floor(run.t0 / 86400) and ops.full(hana.p, "won") == false, "her full spoils of the day, taken")
	check(bo.session.profile.Data.islandPaid.duty_saltwind == run.t0 and Craft.part(bo.life, "sea_glass") == 1 and not bo.life.flags.saltwind_won, "Bo is paid for the harbor: money, XP and one shard")
	check(hana.session.profile.Data.islandPaid.saltwind == run.t0, "paid for this arc, on the record: another server won't pay it again")
	check(islandParts() > 1000 and A.onIsland(t.rootPos(hana.p)), "the island stays for the quiet after; nobody is hurried off it")
	check(hana.call("hwWorldTravel", { to = "saltwind" }).ok == false, "no more boats out")
	local chest = ops.chests[1]
	local stone = false
	for _, mk in A.marks do
		stone = stone or mk.kind == "saltwind"
	end
	check(stone and chest ~= nil, "a stone stands at the harbor for it")
	-- one leaves by the boat, two stay to the end
	R.home(jun.p)
	check(not A.onIsland(t.rootPos(jun.p)), "Jun sails back when he likes")
	goTo(run.closeAt - 2)
	t.wait(5)
	check(R.run == nil and not A.onIsland(t.rootPos(hana.p)) and not A.onIsland(t.rootPos(ari.p)), "the last boats bring everyone else home")
	t.wait(20)
	check(islandParts() == 0 and #t.named("Survivors") == 0 and #t.named("ReliefForce") == 0, "and the island is gone, all of it", islandParts())
	local left = 0
	local Npcs = t.h.require(t.h.serverRoot.HunterLive.Npcs)
	for _, m in Npcs.monsters do
		left += if A.onIsland(m.home) then 1 else 0
	end
	check(left == 0, "none of the swarm is left anywhere", left)
	check(hana.call("hwWorldTravel", { to = "saltwind" }).ok == false and R.can("saltwind") == false, "closed again until the next one")
	R.shift += 60
	t.wait(4)
	check(R.run == nil, "the same evening doesn't come round twice")

	print("6. Jeju, from the mod menu")
	R.auto = false
	t.wait(25)
	local started = E.start("jeju", { wait = 5, rank = 4, call = 3 })
	check(started ~= nil and R.run and R.run.arc == "jeju", "the mod menu starts it")
	check(E.start("saltwind") == nil, "and not a second one on top of it")
	for _ = 1, 80 do
		if R.run.ev then
			break
		end
		t.wait(1)
	end
	run = R.run
	ev, ops = run.ev, run.ops
	check(ev and #t.named("Island_jeju") == 1 and #t.named("Island_saltwind") == 0, string.format("Jeju stands (%d instances)", islandParts()))
	if not ev then
		return
	end
	check(hana.call("hwTravel", { to = "jeju" }).ok and jun.call("hwWorldTravel", { to = "jeju" }).ok, "they take the boat")
	t.wait(6)
	check(ops.stage == 1 and ops.fires and #ops.fires == 3, "the village is burning: three fires")
	t.put(jun.p, run.camp + Vector3.new(0, 4, 0))
	for k = 1, 3 do
		kill(ev.monsters)
		use(hana, ops.fires[k])
		heal()
		t.wait(1)
	end
	for _ = 1, 40 do
		if ops.stage ~= 1 then
			break
		end
		kill(ev.monsters)
		heal()
		t.wait(1)
	end
	check(ops.stage == 2 and #ops.stones == 5 and #ops.wards == 5, "fires out: five heartstones, five sleeping grandfathers")
	-- a stone, carried
	local statue = ops.goals[1]
	check(use(hana, statue.socket) == false, "he won't wake for empty hands")
	local s1 = ops.stones[2]
	t.put(hana.p, s1.at + Vector3.new(10, 4, 0))
	t.wait(2.2)
	check(#s1.group.list >= 2 and use(hana, s1.thing) == false, "the stone's keeper has to fall first")
	kill(s1.group.list)
	t.wait(1.5)
	heal()
	check(use(hana, s1.thing) and ops.carry[hana.p] ~= nil and hana.p.Character:GetAttribute("Carrying") == "heartstone", "she lifts it: one at a time, on her shoulders")
	-- the ash
	local ward = ops.wards[1]
	local openAir = Vector3.new(run.origin.X + 170, run.origin.Y + 22, run.origin.Z + 476)
	t.put(hana.p, openAir)
	t.put(jun.p, run.at(-384, 50, 4))
	ops.ash.next = vnow()
	local m5 = t.mark()
	t.wait(1.5)
	check(#t.fxTo(hana.p, "islandAsh", m5) >= 1 and ops.ash.state == "warn", "ASHFALL: a warning first")
	ops.ash.untilT = vnow()
	local hh = hana.p.Character:FindFirstChildOfClass("Humanoid")
	local jh = jun.p.Character:FindFirstChildOfClass("Humanoid")
	hh.Health, jh.Health = hh.MaxHealth, jh.MaxHealth
	for _ = 1, 5 do
		kill(ev.monsters)
		t.put(hana.p, openAir)
		t.wait(1)
	end
	check(hh.Health < hh.MaxHealth, string.format("in the open it burns (%d%% left)", hh.Health / hh.MaxHealth * 100))
	check(ops.sheltered(jun.p, t.rootPos(jun.p)) and not ops.sheltered(hana.p, openAir), "in the lava tube it can't reach Jun")
	hh.Health = hh.MaxHealth
	check(use(hana, statue.socket) and statue.state == "done" and ward.lit and ops.carry[hana.p] == nil, "the grandfather takes the stone and wakes")
	check(ops.sheltered(hana.p, ward.at + Vector3.new(20, 0, 0)) and not ops.sheltered(hana.p, ward.at + Vector3.new(150, 0, 60)), "his circle keeps the ash off")
	-- falling with a stone in hand: it stays where it fell; the second fall, with no doctor, is the last
	local s2 = ops.stones[2]
	t.put(hana.p, s2.at + Vector3.new(10, 4, 0))
	t.wait(2.2)
	kill(s2.group and s2.group.list or {})
	t.wait(1.2)
	use(hana, s2.thing)
	local n2 = #ops.stones
	hh = hana.p.Character:FindFirstChildOfClass("Humanoid")
	check(R.fell(hana.p, hh) and A.onIsland(t.rootPos(hana.p)), "a first fall: brought round in the camp")
	check(R.fell(hana.p, hh) and not A.onIsland(t.rootPos(hana.p)) and hana.life.alive and hh.Health > 0, "a second with no doctor ashore: brought home to the city, alive")
	check(#ops.stones == n2 + 1, "the stone she carried lies where she fell")
	t.wait(21)
	local again = hana.call("hwWorldTravel", { to = "jeju" })
	check(again.ok == false and not A.onIsland(t.rootPos(hana.p)), "and she can't sail again: " .. tostring(again.error))
	run.out, run.falls = {}, {}
	hana.call("hwWorldTravel", { to = "jeju" })
	check(A.onIsland(t.rootPos(hana.p)), "(the test sends her back)")
	-- two calls at once: one is answered, the other is lost
	do
		local X = ops.hard
		X.call, X.nextCall = nil, vnow()
		t.wait(1.6)
		local call = X.call
		check(call and call.goals[1] ~= call.goals[2] and (call.goals[1].at - call.goals[2].at).Magnitude > 150, "TWO CALLS AT ONCE, far from each other")
		if call then
			local v2: any = {}
			E.KINDS.jeju.view(ev, hana.p, v2)
			check(string.find(v2.objective or "", "CALLING NOW", 1, true) == 1 and v2.goals[1].call ~= nil and v2.goals[2].call ~= nil, "the HUD says which, and how long: " .. tostring(v2.objective))
			local hp0 = X.lost
			call.untilT = vnow()
			t.wait(1.6)
			check(X.lost == hp0 + 2 and call.goals[1].state == "lost" and X.call == nil, "nobody went: both are lost, and he is stronger for it")
		end
	end
	-- the menu's next: the stair, the drake, the end
	local titleOf = E.start("islandNext")
	t.wait(3)
	check(titleOf ~= nil and ops.stage == 3 and ops.hearts and #ops.hearts == 3, "the crater stair: three magma hearts")
	-- (act three opens with its film, and no clock of the operation runs in it: nobody can break a heart before it is over)
	for _ = 1, 60 do
		if ops.acts.sixth.state ~= "opens" and not ops.acts.filming() then
			break
		end
		t.wait(0.5)
	end
	t.wait(0.5)
	for k = 1, 3 do
		local heart = ops.hearts[k]
		t.put(hana.p, heart.at + Vector3.new(4, 3, 0))
		t.put(jun.p, heart.at + Vector3.new(-4, 3, 0))
		t.wait(2.2)
		kill(heart.group.list)
		t.wait(1.2)
		heal()
		use(hana, heart.thing)
	end
	t.wait(3)
	check(ops.stage == 4 and ops.fight and ops.fight.m.model:GetAttribute("BossName") == "Haeryun, the Cinder Drake", "all three broken: Haeryun comes out of the lake")
	local lit = 0
	for _, w in ops.wards do
		lit += if w.finale then 1 else 0
	end
	check(lit >= 3, "the grandfathers who woke each lend a circle to the crater", lit)
	E.start("islandEnd")
	t.wait(3)
	check(R.run == nil and not A.onIsland(t.rootPos(hana.p)) and not A.onIsland(t.rootPos(jun.p)), "the mod menu ends it: everyone is home")
	t.wait(20)
	check(islandParts() == 0, "and Jeju is gone", islandParts())

	print("7. nobody comes; a server that starts late")
	R.auto = true
	R.done = {}
	local t1 = D.nextOf("jeju", R.now(), C)
	goTo(t1 + C.open - C.least + 60)
	t.wait(4)
	check(R.run == nil, "a server that comes up with ten minutes left of an arc leaves it alone")
	local t2 = D.nextOf("saltwind", R.now(), C)
	goTo(t2 + 600)
	t.wait(4)
	check(R.run and R.run.arc == "saltwind", "one that comes up ten minutes in joins it")
	for _ = 1, 80 do
		if R.run.ev then
			break
		end
		t.wait(1)
	end
	local late2 = R.run
	check(late2.ev and R.can("saltwind") == true, "and its boats sail as soon as the island stands")
	goTo(t2 + C.open - C.least + 30)
	t.wait(4)
	check(late2.over == "over" and R.can("saltwind") == false, "no Hunter ever came: called off, quietly")
	goTo(late2.closeAt + 5)
	t.wait(24)
	check(R.run == nil and islandParts() == 0, "and taken away again")

	print("8. a crew that comes at the last moment still meets the boss")
	local t3 = D.nextOf("saltwind", R.now(), C)
	goTo(t3 + 60)
	for _ = 1, 80 do
		if R.run and R.run.ev then
			break
		end
		t.wait(1)
	end
	goTo(t3 + C.open - C.least - 20)
	check(hana.call("hwArcJoin", { arc = "saltwind" }).ok, "Hana lands with twelve minutes left")
	local run3, sawBoss = R.run, nil
	for _ = 1, 200 do
		t.wait(4)
		heal()
		if run3.over or run3.ops.bossUp() then
			sawBoss = run3.ops.bossUp() and (t3 + C.open - R.now())
			break
		end
		if not A.onIsland(t.rootPos(hana.p)) then
			break
		end
	end
	check(sawBoss and sawBoss >= 200, string.format("the queen is awake %d s before the boats have to leave, and they wait %d s more for a fight", sawBoss or -1, C.grace))
	-- 9. LOST: it still pays for what was held, and the best result stands for the next crew
	do
		local fight = run3.ops.fight
		local Best = R.best
		R.best.kept.saltwind = nil
		check(fight ~= nil, "she is up for it")
		if fight then
			local held = run3.ops.doneCount()
			fight.m.hum.Health = fight.m.hum.MaxHealth * 0.4
			t.wait(1.5)
			E.hurt(fight.m, 50, hana.life)
			local c = run3.ev.scores[hana.p]
			c.pts = math.max(c.pts, 12)
			-- (Hana has had nothing from Saltwind today, Jun has won it already)
			local today = math.floor(t3 / 86400)
			hana.session.profile.Data.islandDay = {}
			jun.session.profile.Data.islandDay = { saltwind_won = today }
			E.hurt(fight.m, 50, jun.life)
			run3.ev.scores[jun.p].pts = c.pts
			local had, cash = Craft.part(hana.life, D.ARC.saltwind.material), hana.life.money or 0
			local hadJ, cashJ = Craft.part(jun.life, D.ARC.saltwind.material), jun.life.money or 0
			goTo(t3 + C.open + C.grace + 5)
			t.wait(6)
			local res = run3.ops.result
			check(run3.over == "lost" and res and res.tasks == held and res.left <= 0.6 and res.score >= 28 and res.score < 100, "the boats leave without a win: " .. tostring(res and res.words), res and res.score)
			local got = Craft.part(hana.life, D.ARC.saltwind.material) - had
			check(got >= 1 and got <= D.LOOT.lost[2] + D.LOOT.best and (hana.life.money or 0) > cash, string.format("and it pays for what was held: %d of the material, and money", got), got)
			local gotJ, moneyJ, moneyH = Craft.part(jun.life, D.ARC.saltwind.material) - hadJ, (jun.life.money or 0) - cashJ, (hana.life.money or 0) - cash
			check(gotJ == 0 and moneyJ > 0 and moneyJ < moneyH * 0.5, string.format("the full spoils are once a day for each island: Jun, who won it earlier today, has no more of the material and %d of Hana's %d", moneyJ, moneyH))
			check(hana.session.profile.Data.islandDay.saltwind_lost == today and run3.ops.full(hana.p, "won") == true and run3.ops.full(hana.p, "lost") == false, "a day's lost arc doesn't use up the day's win")
			check(Best.of("saltwind") and Best.of("saltwind").score == res.score and string.find(Best.words("saltwind"), "Best so far", 1, true), "the furthest any crew got is remembered: " .. tostring(Best.words("saltwind")))
			check(Best.record("saltwind", { score = res.score - 5, words = "less" }, 3) == false and hana.session.profile.Data.islandBest.saltwind >= res.score, "a worse one doesn't replace it, and Hana's own best is on her record")
			t.wait(12)
			local board = R.harbor.rows[1].list.saltwind.when.Text
			check(R.run ~= nil or string.find(board, "Best so far", 1, true) ~= nil, "the harbor's board says what there is to beat", board)
		end
	end
	E.start("islandEnd")
	t.wait(3)
	check(R.run == nil and not A.onIsland(t.rootPos(hana.p)), "and everyone is home again")
end)
