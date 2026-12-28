--[[
	JEJU, ACT FOUR AND THE END (server/HunterLive/IslandLast, IslandSixth; Games/BitLeveling/IslandStory, ARC.jeju.last).
		lune run tests/island_drake_check
	  1. everybody saved: the divers' buckets, the lamps along the rim, the cape light, the nurse, Cloud's bell, and
	     the sixth grandfather who gets up and holds the drake, each once, each in its part; he falls: the film of
	     the quay in the snow, then the result, the people on the quay, the news, what each life keeps
	  2. nobody saved: nobody comes; time runs out: the last ferry, who is missing, and Granny Oh who stays
	  3. called off while the giant has him; everybody gone when it ends: nothing is left
]]
local RING = "wr_little_grandfather"
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_drake_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local T = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory).ARC.jeju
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
	-- (up in the crater, at their own place: some of them stand elsewhere as well)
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
		E.KINDS.jeju.view(R.run.ev, w.p, v)
		return v
	end
	-- the ferry, the landing, the tasks and the stair, as the mod menu goes through them
	local function up(who: { any }, saved: { [string]: boolean }): any
		check(E.start("jeju", { wait = 2, rank = 6 }) ~= nil, "Jeju is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		for _, w in who do
			local r = w.call("hwArcJoin", { arc = "jeju" })
			check(r.ok, w.name .. " takes the ferry", r.error)
		end
		E.start("islandNext")
		until_(function()
			return run.ev.phase == "raid"
		end, 20)
		t.wait(3)
		E.start("islandNext")
		t.wait(1)
		local X = run.ops.acts
		for _, g in run.ops.goals do
			if (g.def.id == "people" or g.def.id == "light") and saved[g.def.id] then
				g.state = "done"
				X.done(g)
			end
		end
		E.start("islandNext") -- (four grandfathers are awake)
		until_(function()
			return run.ops.stage == 3
		end, 20)
		until_(function()
			return X.filmed.stair
		end, 8)
		t.wait(9)
		for _, k in { "boram", "cloud", "medicine", "grey" } do
			X.saved[k] = saved[k] or nil
		end
		X.count.grey = if saved.grey then 4 else nil
		if saved.sixth then
			t.put(who[1].p, (X.sixth.stair(100)) + Vector3.new(0, 3, 0))
			walker(who[1]).invulnUntil = vnow() + 900
			t.wait(1.5)
			X.sixth.vote(who[1].p, "wake")
			until_(function()
				return X.sixth.state == "walks"
			end, 40)
		end
		E.start("islandNext")
		until_(function()
			return run.ops.stage == 4 and run.ops.fight
		end, 60)
		for i, w in who do
			go(w, run.at(-20 + i * 10, -110, 0))
		end
		check(run.ops.stage == 4 and run.ops.fight ~= nil and X.act == 4, "act four: the drake", run.ops.stage)
		return run
	end
	local function left(): string
		local out = {}
		for _, name in { "HallRadio", "Granny Oh", "Mason Ko", "Nurse Yuna", "Boram", "Auntie Sun", "Uncle Pil", "Captain Baek", "Sixth", "Pony" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end

	print("1. everybody saved")
	local m0 = t.mark()
	local run = up({ hana, jun, ari }, { people = true, light = true, grey = true, boram = true, cloud = true, medicine = true, sixth = true })
	local ops, X = run.ops, run.ops.acts
	local W = X.last
	local fight = ops.fight
	X.saved.quay, X.count.quay = true, 3
	check(down_("oh") and down_("ko") and down_("yuna") and down_("boram") and #t.named("HallRadio") == 1, "Granny Oh with the radio, the mason, the nurse and the girl stand at the top of the stair")
	for id in L4.hall do
		local w = X.who[id]
		local d = (w.at - fight.hall).Magnitude
		check(d > 76 and d < 110, w.def.name .. " out of his way", math.floor(d))
	end
	t.wait(1)
	local guards = W.doomed and #W.doomed or 0
	check(guards >= 2, "his guard has come", guards)
	check(until_(function()
		return W.used.people
	end, 20), "part one: the divers and their buckets")
	check(string.find(view(hana).objective, "seawater", 1, true) ~= nil, "the HUD says what it was", view(hana).objective)
	t.wait(2)
	local alive = 0
	for _, m in W.doomed do
		alive += if m.model and m.model.Parent and m.hum.Health > 0 then 1 else 0
	end
	local h1 = isle(hana.p, "help", m0)
	check(alive == 0 and #h1 == 1 and h1[1].help.id == "steam" and #h1[1].help.at == guards and #isle(ari.p, "help", m0) == 1, "his guard goes out, and everybody sees it", #h1)
	check(until_(function()
		return W.used.grey
	end, 30), "the people from the ash come to the rim")
	check(fight.edge == 46 and #W.rim == 4, "four of them, and it falls in less far", string.format("%s, %d", tostring(fight.edge), #W.rim))
	for _, one in W.rim do
		local at = one.model.PrimaryPart.CFrame.Position
		local d = Vector3.new(at.X - fight.hall.X, 0, at.Z - fight.hall.Z).Magnitude
		check(at.Y - fight.hall.Y > 30 and d < 195 and one.model:GetAttribute("Lost") == true, "up on the edge, with a lamp", string.format("%d up, %d away", at.Y - fight.hall.Y, d))
	end
	check(not W.used.light and not W.used.medicine and not W.used.cloud and not W.used.sixth, "the others wait for their part of it")
	local function part(n: number)
		fight.m.hum.Health = fight.max * (1 - (n - 1) / 4 - 0.02)
		until_(function()
			return fight.phase >= n
		end, 4)
	end
	part(2)
	check(until_(function()
		return W.used.light
	end, 90), "part two: the cape light finds him")
	check((fight.m.busyUntil or 0) > vnow() + 2, "for three seconds he can't see")
	local hum = hana.p.Character:FindFirstChildOfClass("Humanoid")
	local hurt = 0
	check(until_(function()
		if not W.used.medicine then
			hum.Health = hum.MaxHealth * 0.4
			hurt = hum.Health
		end
		return W.used.medicine
	end, 60), "the nurse comes with her boxes")
	check(hum.Health >= hurt + hum.MaxHealth * L4.helps[4].share - 1 and L4.helps[4].share >= 0.15, "and everybody who stands has health back", string.format("%d to %d of %d", hurt, hum.Health, hum.MaxHealth))
	part(3)
	t.wait(3)
	local before = #ops.groups.queen.list
	check(until_(function()
		return W.used.cloud
	end, 60), "part three: Cloud's bell")
	local called = isle(hana.p, "help", m0)
	local bell = called[#called].help
	check(bell.id == "bell" and #bell.who >= 1 and #bell.who <= 6 and #ops.groups.queen.list == before - #bell.who, "some of them follow it", string.format("%d of %d", #bell.who, before))
	t.wait(4)
	check(bell.who[1].Parent == nil, "and are gone")
	part(4)
	local home = X.sixth.part.CFrame.Position
	check(((home - fight.hall) * Vector3.new(1, 0, 1)).Magnitude < 80 and X.sixth.ward.finale ~= nil, "he stands in the crater, in a circle of his own", tostring(home - run.origin))
	check(until_(function()
		return W.used.sixth
	end, 120), "part four: the sixth grandfather gets up")
	check(until_(function()
		return X.sixth.part:GetAttribute("State") == "grips"
	end, 8), "he has him", X.sixth.part:GetAttribute("State"))
	t.wait(0.5)
	local gap = (X.sixth.part.CFrame.Position - fight.m.model.PrimaryPart.CFrame.Position) * Vector3.new(1, 0, 1)
	check(gap.Magnitude < fight.m.model.PrimaryPart.Size.Z * 0.5 + 9, "from right behind him", math.floor(gap.Magnitude))
	local hold = L4.helps[6] -- (how long and how open: the data's to say, island_hard_check measures it)
	check((fight.m.exposedUntil or 0) > vnow() + hold.seconds - 2 and math.abs(fight.m.exposeMult - hold.open) < 1e-6 and hold.open > 1.1, "held for some seconds, and open", fight.m.exposeMult)
	check(#W.helps == 6, "each of them once", table.concat(W.helps, ", "))
	t.wait(11)
	check(#W.helps == 6 and (X.sixth.part.CFrame.Position - home).Magnitude < 1 and X.sixth.part:GetAttribute("State") == "stands", "then he stands in his place again", X.sixth.part:GetAttribute("State"))
	-- he falls
	local m1 = t.mark()
	fight.m.hum.Health = 0
	check(until_(function()
		return run.over == "won"
	end, 6), "the drake falls")
	t.wait(1)
	check(#films(hana.p, m1) == 0 and #t.fxTo(hana.p, "arcEnd", m1) == 0, "first he is seen to fall")
	check(until_(function()
		return #films(hana.p, m1) == 1
	end, 8), "then the film of the quay")
	local f = films(hana.p, m1)[1]
	check(run.root:GetAttribute("Snow") == true, "and snow on the mountain")
	check(f and f.film == "home" and #films(ari.p, m1) == 1 and f.sub == "18 people came home", "everybody together, with how many came home", f and f.sub)
	check(f and table.concat(f.who, " ") == "baek boram ko oh pil sun yuna" and f.sixth and f.cloud and f.light, "and who they are", f and table.concat(f.who, " "))
	check((walker(hana).invulnUntil or 0) > vnow() + 6, "nobody can be hurt while it runs")
	t.wait(10)
	local e = t.fxTo(hana.p, "arcEnd", m1)
	check(#e == 1 and e[1].arcEnd.outcome == "won", "then the result, once", #e)
	for _, id in L4.order do
		local w = X.who[id]
		check(w and (w.at - run.at(0, 788, 0, 5)).Magnitude < 20 and w.thing and w.thing.keep, T.cast[id].name .. " stands on the quay, and has a word for you")
	end
	check(X.who.ko and X.who.ko.lines[1] == L4.pier.ko[2] and X.who.boram.lines[1] == L4.pier.boram[2], "the mason has finished a mouth, and Cloud has had nine tangerines", X.who.ko and X.who.ko.lines[1])
	for _, w in t.who do
		local d = (t.rootPos(w.p) - run.at(0, 762, 3, 5)).Magnitude
		check(d < 14, w.name .. " stands on the quay with them", math.floor(d))
	end
	local fl = hana.life.flags
	check(fl.isle_jj and fl.isle_jj_won and fl.isle_jj_boram and fl.isle_jj_cloud and fl.isle_jj_both and fl.isle_jj_sixth and fl.isle_sw == nil, "her life keeps it")
	local n = 0
	for _, q in hana.life.scheduled do
		n += if q.event == "tl_tangerine_1" then 1 else 0
	end
	check(n == 1, "and a year later somebody is at the door", n)
	t.wait(3)
	check(t.said(hana.p, m1, "Look behind you."), "and she is told, when the film is over")
	check(((hana.life.gear or {}).ring == RING or (hana.life.gear or {}).ring2 == RING) and string.find(hana.p.Character:GetAttribute("Wearables") or "", RING .. "$") ~= nil or string.find(hana.p.Character:GetAttribute("Wearables") or "", RING .. ",", 1, true) ~= nil, "the pebble ring is on her hand: he walks behind her", hana.p.Character:GetAttribute("Wearables"))
	check(t.said(hana.p, m1, "18 people came home on the ferries.") and not t.said(hana.p, m1, "Still missing"), "the news says it")
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil and #t.named("Island_jeju") == 0, "nothing is left", left())

	print("2. nobody saved")
	local m2 = t.mark()
	run = up({ hana, jun }, {})
	ops, X = run.ops, run.ops.acts
	W, fight = X.last, ops.fight
	check(down_("oh") and not down_("boram") and #t.named("HallRadio") == 1, "Granny Oh has come up all the same, and no girl")
	t.wait(44)
	check(#W.helps == 0 and #isle(hana.p, "help", m2) == 0 and W.doomed == nil and W.rim == nil, "nobody comes", #W.helps)
	part(4)
	t.wait(30)
	check(#W.helps == 0, "nobody", #W.helps)
	local m3 = t.mark()
	ops.timeUp()
	check(run.over == "lost", "the time runs out", run.over)
	check(until_(function()
		return #films(hana.p, m3) == 1
	end, 6), "the film of the last ferry")
	f = films(hana.p, m3)[1]
	check(run.root:GetAttribute("Snow") == nil, "no snow on it")
	check(f and f.film == "away" and table.concat(f.who, " ") == "baek ko oh pil yuna" and not f.sixth, "who is on it", f and table.concat(f.who, " "))
	t.wait(10)
	check(#t.fxTo(hana.p, "arcEnd", m3) == 1, "then the result")
	check(t.said(hana.p, m3, "Still missing: the divers and the pickers, Auntie Sun and Boram."), "the news says who isn't home")
	check(X.who.oh and X.who.baek == nil and (t.rootPos(hana.p) - run.at(0, 762, 3, 5)).Magnitude < 14, "the others are on it; Granny Oh stays, and the crew with her")
	n = 0
	for _, q in hana.life.scheduled do
		n += if q.event == "tl_tangerine_1" then 1 else 0
	end
	check(n == 1 and hana.life.flags.isle_jj_boram == nil and hana.life.flags.isle_jj == true, "one visit a life; and it keeps the last of it", n)
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())

	print("3. in the middle of it")
	run = up({ hana }, { sixth = true })
	X = run.ops.acts
	local q = X.last
	for k = 2, 4 do
		fight = run.ops.fight
		part(k)
	end
	until_(function()
		return q.used.sixth and X.sixth.part:GetAttribute("State") == "grips"
	end, 150)
	check(X.sixth.part:GetAttribute("State") == "grips", "he holds him", X.sixth.part:GetAttribute("State"))
	R.stop()
	t.wait(8)
	check(left() == "" and R.run == nil, "called off while he has him: nothing is left", left())
	run = up({ hana }, { people = true })
	local m4 = t.mark()
	check(R.home(hana.p), "Hana sails home before the end")
	t.wait(1)
	run.ops.timeUp()
	t.wait(12)
	check(#films(hana.p, m4) == 0, "whoever is home already isn't taken into the film")
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())
	local bad = nil
	for _, er in t.h.errors do
		bad = bad or not string.find(tostring(er), "AllyMoves", 1, true) and er or nil -- (see tests/island_grey_check)
	end
	check(bad == nil, "no errors", bad)
end)
