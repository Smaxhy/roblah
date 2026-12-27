--[[
	SALTWIND, ACT TWO: THE TIDE (server/HunterLive/IslandTide, IslandActs; Games/BitLeveling/IslandStory, tide).
		lune run tests/island_tide_check
	  1. a crew: the storm comes at its time, everyone is safe while the film runs, the bay runs dry, six people
	     stand in the glass; broken out, carried, set down at the steps; a carrier falls; hands already full; the
	     sea gate buys time and brings a pack; the sea comes back and takes nobody who plays with it
	  2. what the island shows of the tasks: the cape light, the bell, who stands in the camp; what is lost
	  3. alone; everybody out before the time is up; the operation ends while the bay is dry: nothing is left
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_tide_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.saltwind.tide
	for _, w in t.who do
		t.walk(w)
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
	local function land(who: { any }): any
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
		E.KINDS.saltwind.view(R.run.ev, w.p, v)
		return v
	end
	local function safe(w: any): boolean
		return (S.HunterLive.people.walking[w.p].invulnUntil or 0) > vnow()
	end
	local function tideY(run: any): number
		local g = run.root:FindFirstChild("Tide")
		local p = g and g:FindFirstChild("Tide")
		return p and p.CFrame.Position.Y or 99
	end
	local function kill(list: any)
		for _, m in table.clone(list) do
			pcall(function()
				m.hum.Health = 0 -- (one that is gone already is no matter)
			end)
		end
	end
	-- (stand there, nobody of the swarm in the way of it)
	local function go(w: any, at: any)
		t.put(w.p, at + Vector3.new(2, 4, 0))
		S.HunterLive.people.walking[w.p].invulnUntil = vnow() + 60
	end
	local function left(): string
		local out = {}
		for _, name in { "OldStreet", "GlassCell", "WaitsInStreet", "SeaGate", "Tilda", "Doctor Corin", "Captain Ros", "Min", "Birk", "Miss Maud", "Old Hollis" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
	end

	print("1. a crew")
	local run = land({ hana, jun, ari, bo })
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	local W = X.tide
	t.wait(3)
	check(W.state == "in" and math.abs(tideY(run) - run.origin.Y + 0.75) < 0.01, "the bay is full, and nothing is said of it yet", tideY(run))
	local m0 = t.mark()
	for _ = 1, 2 do
		-- (two tasks are done, whichever)
		for _, g in ops.goals do
			if g.state ~= "done" and g.def.kind == "nest" then
				g.state = "done"
				X.done(g)
				break
			end
		end
	end
	check(ops.doneCount() == 2, "two tasks done")
	t.wait(2)
	check(W.state == "comes" and #t.named("OldStreet") == 1, "the storm is on its way; the street is ready under the water", W.state)
	for _ = 1, 12 do
		if X.filmed.tide then
			break
		end
		t.wait(0.5)
	end
	check(#films(hana.p, m0) == 1 and #films(bo.p, m0) == 1 and films(hana.p, m0)[1].film == "tide", "everyone sees the film")
	check(safe(hana) and safe(jun) and safe(ari) and safe(bo), "and nobody can be hurt while it runs")
	local City = t.h.replicated and t.h.replicated:FindFirstChild("BitLevelingCity")
	local lightNow = nil
	pcall(function()
		lightNow = game:GetService("ReplicatedStorage").BitLevelingCity:GetAttribute("LightStage_saltwind")
	end)
	check(run.root:GetAttribute("Storm") == true, "the storm stands over the island", lightNow)
	t.wait(9)
	check(W.dry == true and tideY(run) < run.origin.Y - 14.8, "the sea has left the bay", tideY(run))
	check(run.root:FindFirstChild("Tide") ~= nil and #run.root.Tide:GetChildren() == 2, "but it can come back")
	check(#W.cells == 6 and W.left() == 6, "six people stand in the glass")
	local far = view(hana)
	local named = table.concat(far.markNames or {}, "|")
	check(string.find(named, "The dry bay", 1, true) ~= nil, "whoever is far away sees it on their map", named)
	local c1, c2, c3 = W.cells[1], W.cells[2], W.cells[3]
	go(hana, c1.at)
	t.wait(1)
	local near = view(hana)
	check(string.find(near.objective, "Break the glass", 1, true) ~= nil and #near.marks == 7, "down there the HUD says what to do, and where", near.objective)
	local before = #ev.monsters
	check(ops.use(hana.p, c1.thing), "Hana breaks the glass")
	check(W.carry[hana.p] == c1 and c1.r.model:GetAttribute("Doing") == "carried" and hana.p.Character:GetAttribute("Carrying") == "person", "and has them on her back")
	check(#t.fxTo(jun.p, "crack", m0) == 1 and #t.fxTo(jun.p, "carry", m0) == 1, "the others see it")
	check(#ev.monsters > before, "what slept beside them wakes", #ev.monsters - before)
	local v1 = view(hana)
	check(string.find(v1.objective, "to the steps", 1, true) ~= nil and v1.markNames[1] == "The steps", "the HUD shows her the way up", v1.objective)
	t.wait(1)
	check((c1.r.model.PrimaryPart.CFrame.Position - t.rootPos(hana.p)).Magnitude < 4, "they go where she goes")
	go(hana, c2.at)
	t.wait(0.6)
	check(ops.use(hana.p, c2.thing) and c2.state == "waits" and W.carry[hana.p] == c1, "with her hands full she can still break another: they wait")
	go(jun, c2.at)
	t.wait(0.4)
	check(ops.use(jun.p, c2.thing) and W.carry[jun.p] == c2, "and Jun takes them")
	local steps = run.at(T.steps[1], T.steps[2], 0)
	go(hana, steps)
	go(jun, steps)
	t.wait(1.2)
	check(c1.state == "safe" and c2.state == "safe" and X.count.street == 2 and X.saved.street == true, "up at the steps they are safe, no button to press", tostring(X.count.street))
	check(W.carry[hana.p] == nil and hana.p.Character:GetAttribute("Carrying") == nil, "her hands are free")
	local said = c1.r.model:FindFirstChild("Saying", true)
	check(said ~= nil and said.Line.Text == T.cells[1][3], "they have something to say", said and said.Line.Text)
	-- a carrier falls
	go(ari, c3.at)
	t.wait(0.4)
	check(ops.use(ari.p, c3.thing), "Ari takes the third")
	local mid = run.at(-352, 640, 0)
	go(ari, mid)
	t.wait(0.6)
	S.HunterLive.people.walking[ari.p].invulnUntil = 0
	R.fell(ari.p, ari.p.Character:FindFirstChildOfClass("Humanoid"))
	t.wait(1.5)
	check(c3.state == "waits" and (c3.at - mid).Magnitude < 24 and W.carry[ari.p] == nil, "she falls: they wait where she fell", c3.state)
	go(bo, c3.at)
	t.wait(0.4)
	check(ops.use(bo.p, c3.thing) and W.carry[bo.p] == c3, "Bo picks them up")
	-- the sea gate
	go(jun, W.gate.at - Vector3.new(0, 3, 0))
	t.wait(0.4)
	local was, mobs = W.untilT, #ev.monsters
	check(ops.use(jun.p, W.gate), "Jun winds the sea gate shut")
	check(math.abs(W.untilT - was - T.gate.more) < 0.01 and X.chose.gate == true, "forty-five seconds more")
	check(#ev.monsters >= mobs + 5, "and the swarm heard it", #ev.monsters - mobs)
	check(not ops.use(hana.p, W.gate), "once is all it does")
	-- the sea comes back: Bo is still down there with somebody, Hana alone, three in the glass
	go(hana, W.cells[4].at)
	W.untilT = vnow() + 1
	t.wait(2)
	check(W.state == "back" and string.find(view(hana).objective, "coming back", 1, true) ~= nil, "the sea comes back", W.state)
	check(#t.fxTo(hana.p, "surge", m0) == 1, "and it was heard before it was seen")
	for _ = 1, 30 do
		if W.state == "over" then
			break
		end
		t.wait(0.5)
	end
	check(W.state == "over" and math.abs(tideY(run) - run.origin.Y + 0.75) < 0.05, "the bay is full again", tideY(run))
	check((t.rootPos(hana.p) - steps).Magnitude < 20 and (t.rootPos(bo.p) - steps).Magnitude < 20, "it put Hana and Bo down at the steps, on their feet")
	check(c3.state == "safe" and X.count.street == 3, "with whoever Bo had on his back", X.count.street)
	check(W.cells[4].state == "gone" and W.cells[5].state == "gone" and W.cells[6].state == "gone", "the glass that was whole went under")
	check(#t.named("OldStreet") == 0 and #(ops.groups.street.list) == 0, "nothing of it stays")
	check(string.find(X.sofar(), "3 of 6 from the old street", 1, true) ~= nil, "whoever comes late is told: " .. X.sofar())
	check(#films(hana.p, m0) == 1, "the film was shown once")

	print("2. what the island shows")
	local function goal(id: string): any
		for _, g in ops.goals do
			if g.def.id == id then
				return g
			end
		end
		return nil
	end
	check(run.root:GetAttribute("Lamp") == nil and run.root:GetAttribute("Bell") == nil, "the cape light and the bell: nothing decided yet")
	local folk = goal("people")
	folk.state = "done"
	X.done(folk)
	check(#t.named("Min") == 1 and #X.crowd == 3, "Min's class is safe: they sit in the camp", #X.crowd)
	local min = X.who.min
	go(hana, min.at)
	t.wait(0.4)
	check(ops.use(hana.p, min.thing), "Min has something to say", min.lines[1])
	local relay = goal("relay")
	relay.state = "done"
	X.done(relay)
	check(run.root:GetAttribute("Lamp") == "lit", "the mast is mended: the cape light is on")
	local bell = run.root.Town:FindFirstChild("Bell", true)
	local high = bell.CFrame.Position.Y
	ops.hard.lose(goal("knights"))
	check(run.root:GetAttribute("Bell") == "fallen" and bell.CFrame.Position.Y < high - 20 and X.gone.bell == true, "the Knights went through the school: the bell lies in the grass", bell.CFrame.Position.Y - high)
	ops.hard.lose(goal("wreck"))
	check(X.gone.birk == true and #t.named("Birk") == 0, "the Marigold's crew is lost: nobody of it in the camp")
	-- the gate opens; the camp falls
	E.start("islandNext")
	t.wait(2)
	check(ops.stage == 3 and X.act == 3, "act three", ops.stage)
	local worn = (hana.life.gear or {}).waist
	t.wait(1)
	check(worn == "wr_keeper_lantern" or (hana.life.gear or {}).waist == "wr_keeper_lantern", "the keeper's lantern hangs at her side", tostring((hana.life.gear or {}).waist))
	ops.camp.lost = true
	t.wait(2)
	check(#t.named("Min") == 0 and #t.named("Tilda") == 0 and #X.crowd == 0 and #t.named("Captain Ros") == 1, "the camp is overrun: they are down at the boats")
	E.start("islandNext")
	t.wait(2)
	check(ops.stage == 4 and X.act == 4 and X.saved.light and not X.gone.light and not X.saved.birk, "what was saved stays saved, what was lost stays lost")
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil, "called off: nothing is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])

	print("3. alone")
	t.wait(5)
	run = land({ hana })
	ops, ev, X = run.ops, run.ev, run.ops.acts
	W = X.tide
	ev.stageAt -= T.after
	for _ = 1, 16 do
		if W.dry then
			break
		end
		t.wait(1)
	end
	check(W.dry == true, "after seven minutes it comes by itself")
	t.wait(4)
	local s0 = run.at(T.steps[1], T.steps[2], 0)
	for _, f in W.cells do
		go(hana, f.at)
		t.wait(0.5)
		if not (f.thing and ops.use(hana.p, f.thing)) then
			check(false, "one doesn't come out of the glass: " .. f.k, string.format("%s, she is %.0f studs away, %s", f.state, (t.rootPos(hana.p) - f.at).Magnitude, tostring(R.on(t.rootPos(hana.p)))))
			break
		end
		kill(ops.groups.street.list)
		go(hana, s0)
		t.wait(1.3)
	end
	check(X.count.street == 6, "alone she can bring all six up", X.count.street)
	t.wait(2)
	check(W.state == "back" or W.state == "over", "nobody is left down there: no more waiting", W.state)
	for _ = 1, 40 do
		if W.state == "over" then
			break
		end
		t.wait(0.5)
	end
	t.wait(11)
	check(W.state == "over" and #t.named("OldStreet") == 0, "the sea is back")
	R.stop()
	t.wait(5)
	run = land({ hana, bo })
	W = run.ops.acts.tide
	run.ev.stageAt -= T.after
	for _ = 1, 16 do
		if W.dry then
			break
		end
		t.wait(1)
	end
	t.wait(3)
	go(hana, W.cells[1].at)
	t.wait(0.5)
	check(run.ops.use(hana.p, W.cells[1].thing), "somebody is on her back")
	check(E.start("islandEnd") ~= nil, "and the operation is called off")
	t.wait(6)
	check(left() == "" and R.run == nil and hana.p.Character:GetAttribute("Carrying") == nil, "nothing is left, her hands are free", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
end)
