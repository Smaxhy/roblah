--[[
	SALTWIND, ACT FOUR AND THE END (server/HunterLive/IslandLast, IslandActs; Games/BitLeveling/IslandStory, last).
		lune run tests/island_last_check
	  1. everybody saved: each of them does their one thing in the queen's fight, in her four parts; she falls: the
	     film of the pier at dawn, everyone in it together, then the result, the people on the pier, the news, the
	     ferry harbour, what each life keeps of it
	  2. nobody saved: nobody comes; time runs out: the last boat, who is missing, and the captain who waits
	  3. called off in the middle of it; everybody gone when it ends: nothing is left, no film for nobody
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_last_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local T = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory).ARC.saltwind
	local L4 = T.last
	for _, w in t.who do
		t.walk(w)
	end
	local function isle(p: any, key: string, mark: any): { any }
		local out = {}
		for _, d in t.fxTo(p, key, mark) do
			if d.fx == "isle" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function films(p: any, mark: any): { any }
		local out = {}
		for _, d in t.fxTo(p, "kind", mark) do
			if d.fx == "cine" and d.kind == "islandFilm" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function until_(what: () -> any, most: number): boolean
		for _ = 1, most * 4 do
			if what() then
				return true
			end
			t.wait(0.25)
		end
		return false
	end
	local function walker(w: any): any
		return S.HunterLive.people.walking[w.p]
	end
	-- (down in the hall, at their own place: after a crew's win they stand at the ferry harbour in the city as well,
	-- and Miss Maud, if nobody broke her out, is still in the glass on the stair)
	local function down_(id: string): boolean
		local q = L4.hall[id].at
		local spot = R.run.at(q[1], q[2], 0)
		for _, m in t.named(T.cast[id].name) do
			local at = m.PrimaryPart and m.PrimaryPart.CFrame.Position
			if at and Vector3.new(at.X - spot.X, 0, at.Z - spot.Z).Magnitude < 8 then
				return true
			end
		end
		return false
	end
	local function go(w: any, at: any)
		t.put(w.p, at + Vector3.new(0, 3, 0))
		walker(w).invulnUntil = vnow() + 900
	end
	local function view(w: any): any
		local v = {}
		E.KINDS.saltwind.view(R.run.ev, w.p, v)
		return v
	end
	-- the boats, the landing, the tasks and the stair, as the mod menu goes through them
	local function down(who: { any }, saved: { [string]: boolean }): any
		check(E.start("saltwind", { wait = 2, rank = 6 }) ~= nil, "Saltwind is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		for _, w in who do
			local r = w.call("hwArcJoin", { arc = "saltwind" })
			check(r.ok, w.name .. " takes the boat", r.error)
		end
		E.start("islandNext")
		until_(function()
			return run.ev.phase == "raid"
		end, 20)
		t.wait(3)
		E.start("islandNext")
		t.wait(1)
		local X = run.ops.acts
		-- (which tasks are done decides who is saved: five of them, the others are lost at the queen's door)
		for _, g in run.ops.goals do
			if saved[g.def.id] then
				g.state = "done"
				X.done(g)
			end
		end
		-- (the broods and the eggs keep nobody: those four make up the number, whoever is saved or not)
		for _, g in run.ops.goals do
			local keeps = false
			for _, k in T.keep do
				keeps = keeps or k.goal == g.def.id
			end
			if g.state ~= "done" and not keeps then
				g.state = "done"
			end
		end
		local n = 0
		for _, g in run.ops.goals do
			n += if g.state == "done" then 1 else 0
		end
		if n < 5 then
			-- (one more is needed than keeps nobody: the last one is done by nobody in particular)
			for _, g in run.ops.goals do
				if g.state ~= "done" and g.def.id == "knights" then
					g.state = "done"
				end
			end
		end
		until_(function()
			return run.ops.stage == 3
		end, 20)
		until_(function()
			return X.filmed.wings
		end, 6)
		t.wait(9)
		if saved.maud then
			X.saved.maud = true
		end
		X.wings.state = "down"
		E.start("islandNext")
		until_(function()
			return run.ops.stage == 4 and run.ops.fight
		end, 10)
		for i, w in who do
			go(w, run.at(150 + i * 6, -540, 0))
		end
		check(run.ops.stage == 4 and run.ops.fight ~= nil and X.act == 4, "act four: the queen", run.ops.stage)
		return run
	end
	local function left(): string
		local out = {}
		for _, name in { "HallRadio", "Miss Maud", "Tilda", "Doctor Corin", "Captain Ros", "Min", "Birk", "Old Hollis" } do
			local n = 0
			for _, m in t.named(name) do
				n += 1
			end
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end

	print("1. everybody saved")
	local m0 = t.mark()
	local run = down({ hana, jun, ari }, { people = true, relay = true, wreck = true, knights = true, maud = true })
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	local W = X.last
	local fight = ops.fight
	X.count.pier, X.count.water, X.count.street = 4, 3, 5
	X.saved.pier, X.saved.water, X.saved.street = true, true, true
	check(down_("ros") and down_("birk") and down_("maud") and #t.named("HallRadio") == 1, "the captain with her radio, her son, and the teacher stand by the way in")
	for _, id in { "ros", "birk", "maud" } do
		local w = X.who[id]
		local d = (w.at - run.at(188, -570, 0)).Magnitude
		check(d > 84 and d < 122, w.def.name .. " on the step at the wall, out of her way", math.floor(d))
	end
	t.wait(1)
	local guards = W.doomed and #W.doomed or 0
	check(guards >= 2, "her guard has come", guards)
	check(until_(function()
		return W.used.birk
	end, 20), "part one: Birk lights a fuse")
	check(string.find(view(hana).objective, "Birk", 1, true) ~= nil, "the HUD says what it was", view(hana).objective)
	t.wait(2)
	local alive = 0
	for _, m in W.doomed do
		alive += if m.model and m.model.Parent and m.hum.Health > 0 then 1 else 0
	end
	check(alive == 0, "and her guard is gone", alive)
	local h1 = isle(hana.p, "help", m0)
	check(#h1 == 1 and h1[1].help.id == "charges" and #h1[1].help.at == guards and #isle(ari.p, "help", m0) == 1, "everybody sees it", #h1)
	check(until_(function()
		return W.used.min
	end, 30), "the class lets the lamps down")
	check(run.root:GetAttribute("Lanterns") == true and fight.edge == 46, "and the glass will stop where their light falls", fight.edge)
	check(not W.used.light and not W.used.bell and not W.used.maud, "the others wait for their part of it")
	-- her second part
	local function part(n: number)
		fight.m.hum.Health = fight.max * (1 - (n - 1) / 4 - 0.02)
		until_(function()
			return fight.phase >= n
		end, 4)
	end
	part(2)
	check(until_(function()
		return W.used.light
	end, 90), "part two: the cape light finds her")
	check((fight.m.busyUntil or 0) > vnow() + 2 and fight.castAt > vnow() + 2, "for three seconds she can't see")
	check(string.find(view(jun).objective, "can't see", 1, true) ~= nil, "the HUD says so", view(jun).objective)
	part(3)
	t.wait(3)
	local before = #ops.groups.queen.list
	check(until_(function()
		return W.used.bell
	end, 60), "part three: the school's bell")
	local called = isle(hana.p, "help", m0)
	local bell = called[#called].help
	check(bell.id == "bell" and #bell.who >= 1 and #bell.who <= 6 and #ops.groups.queen.list == before - #bell.who, "some of the drones listen to it", string.format("%d of %d", #bell.who, before))
	t.wait(4)
	check(bell.who[1].Parent == nil, "and are gone up through the crater")
	part(4)
	check(until_(function()
		return W.used.maud
	end, 120), "part four: Miss Maud has had enough")
	check((fight.m.exposedUntil or 0) > vnow() + 4 and math.abs(fight.m.exposeMult - 1.35) < 1e-6, "her glass is cracked: open for six seconds", fight.m.exposeMult)
	check(#W.helps == 5, "each of them once", table.concat(W.helps, ", "))
	t.wait(8)
	check(#W.helps == 5, "and no more than once", #W.helps)
	-- she falls
	local m1 = t.mark()
	local news0 = #t.h.errors
	fight.m.hum.Health = 0
	check(until_(function()
		return run.over == "won"
	end, 6), "she falls")
	t.wait(1)
	check(#films(hana.p, m1) == 0 and #t.fxTo(hana.p, "arcEnd", m1) == 0, "first she is seen to fall")
	check(until_(function()
		return #films(hana.p, m1) == 1
	end, 8), "then the film of the pier")
	local f = films(hana.p, m1)[1]
	check(f and f.film == "home" and #films(ari.p, m1) == 1 and f.sub == "51 people came home", "everybody together, with how many came home", f and f.sub)
	check(f and table.concat(f.who, " ") == "birk corin hollis maud min ros tilda", "and who they are", f and table.concat(f.who, " "))
	check((walker(hana).invulnUntil or 0) > vnow() + 6, "nobody can be hurt while it runs")
	check(#t.fxTo(hana.p, "arcEnd", m1) == 0, "the result waits for it")
	t.wait(10)
	local e = t.fxTo(hana.p, "arcEnd", m1)
	check(#e == 1 and e[1].arcEnd.outcome == "won", "then the result, once", #e)
	for _, id in { "ros", "birk", "maud", "min", "tilda", "hollis", "corin" } do
		local w = X.who[id]
		check(w and (w.at - run.at(60, 836, 0, 5)).Magnitude < 26 and w.thing and w.thing.keep, T.cast[id].name .. " stands on the pier, and has a word for you")
	end
	t.wait(3)
	local worn = hana.p.Character:GetAttribute("Wearables") or ""
	check(string.find(worn, "wr_little_tern", 1, true) ~= nil and t.said(hana.p, m1, "Look up."), "the captain's blue ring is on her hand, and she is told: a tern flies with her", worn)
	check(X.who.ros and X.who.ros.lines[1] == L4.pier.ros[2], "the captain has her boy back", X.who.ros and X.who.ros.lines[1])
	for _, w in { hana, jun, ari } do
		local d = (t.rootPos(w.p) - run.at(60, 812, 3, 5)).Magnitude
		check(d < 14, w.name .. " stands on the pier with them", math.floor(d))
	end
	local glass = 0
	for _, d in run.root.Peak:GetDescendants() do
		glass += if (string.find(d.Name, "Glass", 1, true) or d.Name == "CrownLight") and d.CFrame.Position.Y - run.origin.Y > L4.glass then 1 else 0
	end
	check(glass == 0, "and her glass is off the mountain", glass)
	go(hana, X.who.min.at + Vector3.new(3, 0, 0))
	check(ops.use(hana.p, X.who.min.thing), "you can talk to them now that it is over")
	local fl = hana.life.flags
	check(fl.isle_sw and fl.isle_sw_won and fl.isle_sw_min and fl.isle_sw_maud and fl.isle_sw_hollis and fl.saltwind_won, "her life keeps it")
	local n = 0
	for _, q in hana.life.scheduled do
		n += if q.event == "tl_salt_1" then 1 else 0
	end
	check(n == 1, "and a year later something comes in the post", n)
	check(t.said(hana.p, m1, "51 people came home on the boats.") and not t.said(hana.p, m1, "Still missing"), "the news says it")
	-- the harbour in the city
	local H = R.harbor
	check(H.home == nil or #H.home == 7, "the ferry harbour fills with them", H.home and #H.home)
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil and X.last.set == nil and #t.named("Island_saltwind") == 0, "nothing is left", left())

	print("2. nobody saved")
	local m2 = t.mark()
	run = down({ hana, jun }, {})
	ops, ev, X = run.ops, run.ev, run.ops.acts
	W, fight = X.last, ops.fight
	check(down_("ros") and not down_("birk") and not down_("maud") and #t.named("HallRadio") == 1, "the captain is alone with her radio")
	t.wait(44)
	check(#W.helps == 0 and #isle(hana.p, "help", m2) == 0 and run.root:GetAttribute("Lanterns") == nil and W.doomed == nil, "nobody comes", #W.helps)
	part(4)
	t.wait(30)
	check(#W.helps == 0, "nobody", #W.helps)
	local m3 = t.mark()
	ops.timeUp()
	check(run.over == "lost", "the time runs out", run.over)
	check(until_(function()
		return #films(hana.p, m3) == 1
	end, 6), "the film of the last boat")
	f = films(hana.p, m3)[1]
	check(f and f.film == "away" and table.concat(f.who, " ") == "corin ros tilda", "who is on it", f and table.concat(f.who, " "))
	t.wait(10)
	check(#t.fxTo(hana.p, "arcEnd", m3) == 1, "then the result")
	check(t.said(hana.p, m3, "Still missing: Min's class, Miss Maud, the Marigold's crew and Old Hollis."), "the news says who isn't home")
	check(X.who.ros and X.who.ros.lines[1] == L4.pier.ros[3], "the captain waits for one more boat", X.who.ros and X.who.ros.lines[1])
	check(X.who.tilda == nil and X.who.corin == nil and (t.rootPos(hana.p) - run.at(60, 812, 3, 5)).Magnitude < 14, "the others are on it, and the crew stays on the pier with her")
	n = 0
	for _, q in hana.life.scheduled do
		n += if q.event == "tl_salt_1" then 1 else 0
	end
	check(n == 1, "the tin still comes only once", n)
	check(hana.life.flags.isle_sw_min == nil and hana.life.flags.isle_sw == true, "her life keeps the last of it")
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())

	print("3. in the middle of it")
	run = down({ hana }, { wreck = true, maud = true })
	X = run.ops.acts
	until_(function()
		return X.last.used.birk
	end, 20)
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil, "called off while the fuse burns: nothing is left", left())
	run = down({ hana }, { people = true })
	X = run.ops.acts
	local m4 = t.mark()
	check(R.home(hana.p), "Hana sails home before the end")
	t.wait(1)
	run.ops.timeUp()
	t.wait(12)
	check(#films(hana.p, m4) == 0, "whoever is home already isn't taken into the film")
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
	local _ = { m0, news0, ev }
end)
