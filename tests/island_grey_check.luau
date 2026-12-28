--[[
	JEJU, ACT TWO: THE GREY (server/HunterLive/IslandGrey, IslandActs; Games/BitLeveling/IslandStory, ARC.jeju.grey).
		lune run tests/island_grey_check
	  1. a crew: the mountain breathes out at its time, everyone is safe while the film runs; five people and a girl
	     with a pony are out there; a hand taken, two at most; whoever runs ahead loses them; a leader falls; a
	     grandfather who is awake is a shelter too; the girl and her pony come together, slowly
	  2. the other side of the choice: the girl alone; the rest is left out there, and gone
	  3. the way up opens while it lasts; called off while it lasts: nothing is left
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_grey_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3, CFrame = t.Vector3, Loader.globals.CFrame
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.jeju.grey
	for _, w in t.who do
		t.walk(w)
	end
	local function films(p: any, mark: any, name: string): number
		local n = 0
		for _, d in t.fxTo(p, "kind", mark) do
			n += if d.fx == "cine" and d.kind == "islandFilm" and d.film == name then 1 else 0
		end
		return n
	end
	local function safe(w: any): boolean
		return (S.HunterLive.people.walking[w.p].invulnUntil or 0) > vnow()
	end
	local function land(who: { any }): any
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
		for _ = 1, 20 do
			if run.ev.phase == "raid" then
				break
			end
			t.wait(1)
		end
		t.wait(3)
		E.start("islandNext")
		check(run.ops.stage == 2 and run.ops.acts.act == 2, "act two", run.ops.stage)
		return run
	end
	local function view(w: any): any
		local v = {}
		R.run.ev.view = nil
		E.KINDS.jeju.view(R.run.ev, w.p, v)
		return v
	end
	local function go(w: any, at: any)
		t.put(w.p, at + Vector3.new(2, 3, 0))
		S.HunterLive.people.walking[w.p].invulnUntil = vnow() + 60
	end
	-- (on foot, as fast as somebody walks who looks round)
	local function lead(w: any, to: any, near: number, pace: number?): boolean
		for _ = 1, 320 do
			local at = t.rootPos(w.p)
			local d = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
			if d.Magnitude < near then
				return true
			end
			local n = at + d.Unit * math.min(d.Magnitude, pace or 9)
			go(w, R.run.origin + Vector3.new(n.X - R.run.origin.X - 2, R.run.land.floor(n.X - R.run.origin.X, n.Z - R.run.origin.Z), n.Z - R.run.origin.Z))
			for _ = 1, 2 do
				t.wait(0.25)
				-- (nobody walks on the test server by themselves: whoever follows does it here, as fast as they were told)
				for _, f in R.run.ops.acts.grey.lost do
					local m = f.r.model.PrimaryPart
					if f.state == "comes" and f.to and m then
						local way = Vector3.new(f.to.X - m.CFrame.Position.X, 0, f.to.Z - m.CFrame.Position.Z)
						if way.Magnitude > 0.5 then
							local p = m.CFrame.Position + way.Unit * math.min(way.Magnitude, f.r.hum.WalkSpeed * 0.25)
							m.CFrame = CFrame.new(p.X, f.to.Y + 3, p.Z)
						end
					end
				end
			end
		end
		return false
	end
	-- (type() of a player is "table" on the test server alone: HunterLive/AllyMoves asks for it)
	local function clean(): (boolean, any)
		for _, e in t.h.errors do
			if not string.find(tostring(e), "AllyMoves", 1, true) then
				return false, e
			end
		end
		return true
	end
	local function left(): string
		local out = {}
		for _, name in { "Pony", "LostHand", "PonyRope", "Boram", "Mason Ko", "Nurse Yuna", "Captain Baek" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end
	local function start(run: any): any
		local W = run.ops.acts.grey
		local m0 = t.mark()
		check(W.start(vnow()), "it begins")
		for _ = 1, 12 do
			if W.state == "out" then
				break
			end
			t.wait(0.5)
		end
		check(films(hana.p, m0, "grey") == 1 and safe(hana), "everyone sees the film, and nobody can be hurt")
		for _ = 1, 24 do
			if not run.ops.acts.filming() then
				break
			end
			t.wait(0.5)
		end
		t.wait(0.6)
		return W
	end

	print("1. a crew")
	local run = land({ hana, jun, ari })
	local ops, X = run.ops, run.ops.acts
	local W = X.grey
	t.wait(2)
	check(W.state == "in" and run.root:GetAttribute("Grey") == nil, "the air is clear, and nothing is said of it yet")
	local girl0 = X.who.boram and X.who.boram.at
	local m0 = t.mark()
	-- (two tasks are done: a grandfather is awake, and the kilns are broken)
	local statue = ops.goals[2]
	for _, g in { statue, ops.goals[8] } do
		g.state = "done"
		if g.ward then
			g.ward.lit = true
		end
		X.done(g)
	end
	t.wait(2)
	check(W.state == "comes" and #W.lost == 6, "the mountain draws breath: six people are out there", W.state .. " " .. #W.lost)
	check(girl0 and (X.who.boram.at - girl0).Magnitude > 300 and #t.named("Pony") == 1, "Boram isn't in the camp any more")
	for _ = 1, 12 do
		if X.filmed.grey then
			break
		end
		t.wait(0.5)
	end
	check(films(hana.p, m0, "grey") == 1 and films(ari.p, m0, "grey") == 1, "everyone sees the film")
	check(safe(hana) and safe(jun) and safe(ari), "and nobody can be hurt while it runs")
	check(run.root:GetAttribute("Grey") == true and W.state == "out", "then it is grey")
	local before = W.untilT
	t.wait(5)
	check(W.untilT - before > 4, "its clock waits for the film", W.untilT - before)
	t.wait(5)
	local v = view(hana)
	check(string.find(v.objective, "Find who is lost in the ash", 1, true) ~= nil and #v.marks == 6 and string.find(v.objective, "0 of 6", 1, true) ~= nil, "everyone is told what to do and where the lights are", v.objective)
	check(ops.ash.state == "clear" and ops.ash.next > vnow() + 40, "the ash that hurts waits")
	-- two hands, not three
	local f1, f2, f3 = W.lost[1], W.lost[5], W.lost[2]
	go(hana, f1.at)
	check(ops.use(hana.p, f1.thing) and f1.state == "comes" and f1.by == hana.p, "Hana takes a hand")
	t.wait(1)
	check(#W.g.list > 0, "and something else has heard it", #W.g.list)
	local v2 = view(hana)
	check(string.find(v2.objective, "Lead them to a shelter", 1, true) ~= nil and v2.markNames[1] == "The village", "the HUD shows the way in", v2.objective)
	check(lead(hana, run.camp, 60) and (f1.state == "safe" or W.saved == 1), "she walks them to the village", f1.state)
	check(X.count.grey == 1 and X.saved.grey == true, "one is safe")
	-- too fast
	go(jun, f3.at)
	check(ops.use(jun.p, f3.thing), "Jun takes a hand")
	t.wait(1)
	t.put(jun.p, f3.at + Vector3.new(90, 6, 20))
	t.wait(2)
	check(f3.state == "lost" and f3.by == nil, "he runs ahead: they've lost his light, and wait again", f3.state)
	go(jun, f3.at)
	check(ops.use(jun.p, f3.thing) and f3.state == "comes", "he goes back for them")
	t.wait(1)
	-- a leader falls
	check(R.fell(jun.p, jun.p.Character:FindFirstChildOfClass("Humanoid")), "Jun falls")
	t.wait(1.2)
	check(f3.state == "lost", "whoever he led waits where they are", f3.state)
	-- the girl and her pony, to the orchard's grandfather, who is awake
	local g = W.lost[6]
	check(g.girl and g.also ~= nil, "Boram holds a rope")
	go(ari, g.at)
	check(ops.use(ari.p, g.also) and g.both == true and W.chose == "both", "Ari leads them both")
	t.wait(0.6)
	check(string.find(view(ari).markNames[1], "Orchard", 1, true) ~= nil, "the nearest shelter is the grandfather who is awake", view(ari).markNames[1])
	local pony0 = W.pony.CFrame.Position
	local got = lead(ari, statue.ward.at, 26, 7)
	t.wait(1.5)
	check(got and X.saved.boram == true and X.saved.cloud == true and not X.gone.cloud, "slowly: both are in", g.state)
	check((W.pony.CFrame.Position - pony0).Magnitude > 20, "the pony walked with them", (W.pony.CFrame.Position - pony0).Magnitude)
	-- two at once
	go(hana, f2.at)
	check(ops.use(hana.p, f2.thing), "Hana takes another hand")
	local spare = W.lost[3]
	spare.thing.at = t.rootPos(hana.p)
	go(hana, spare.at)
	t.wait(0.3)
	check(f2.state ~= "comes" or W.led(hana.p) == 1, "one hand is full")
	-- the rest of the time
	for _ = 1, 400 do
		if W.state == "over" then
			break
		end
		t.wait(0.5)
	end
	check(W.state == "over" and run.root:GetAttribute("Grey") == nil, "it lifts")
	check(#t.named("LostHand") == 0 and #t.named("PonyRope") == 0, "nobody waits out there any more", left())
	check(X.who.boram ~= nil and (X.who.boram.at - run.camp).Magnitude < 40 and #t.named("Pony") == 1 and (W.pony.CFrame.Position - run.camp).Magnitude < 40, "Boram is back in the village, and Cloud with her")
	check(string.find(tostring(X.sofar()), "Boram, Cloud the pony", 1, true) ~= nil and string.find(tostring(X.sofar()), "of 5 out of the ash", 1, true) ~= nil, "whoever comes late is told: " .. tostring(X.sofar()))
	check(X.sky == nil, "the light is the island's own again", X.sky)
	t.wait(1)
	E.start("islandNext")
	t.wait(2)
	check(ops.stage == 3, "act three", ops.stage)
	check((hana.life.gear or {}).ears == "wr_tangerine_sprig" or (hana.life.gear or {}).ear == "wr_tangerine_sprig" or (S.HunterLive.people.walking[hana.p].dress or ""):find("windleaf") ~= nil, "a picker's leaf behind her ear", tostring((hana.life.gear or {}).ears))
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off: nothing is left", left())
	local ok1, err1 = clean()
	check(ok1, "no errors", err1)

	print("2. alone: the girl without her pony")
	t.wait(4)
	run = land({ hana })
	ops, X = run.ops, run.ops.acts
	W = start(run)
	g = W.lost[6]
	go(hana, g.at)
	check(ops.use(hana.p, g.thing) and g.both ~= true and W.chose == "girl" and g.also == nil, "she takes only Boram: the rope is let go")
	check(lead(hana, run.camp, 60), "it is a long way")
	t.wait(1.5)
	check(X.saved.boram == true and X.gone.cloud == true and not X.saved.cloud, "Boram is in; Cloud is gone", g.state)
	for _ = 1, 400 do
		if W.state == "over" then
			break
		end
		t.wait(0.5)
	end
	check(X.gone.grey == true and #t.named("Pony") == 0, "nobody went for the others: they are gone too")

	print("3. it ends early")
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())
	run = land({ hana, jun })
	ops, X = run.ops, run.ops.acts
	W = start(run)
	go(hana, W.lost[1].at)
	ops.use(hana.p, W.lost[1].thing)
	E.start("islandNext")
	t.wait(3)
	check(ops.stage == 3 and W.state == "over" and #t.named("LostHand") == 0, "the stair opens while it is grey: it lifts at once", W.state)
	R.stop()
	t.wait(5)
	run = land({ hana, jun })
	W = start(run)
	R.home(hana.p, "Home.")
	R.home(jun.p, "Home.")
	t.wait(3)
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil, "called off in the middle of it: nothing is left", left())
	local ok2, err2 = clean()
	check(ok2, "no errors", err2)
end)
