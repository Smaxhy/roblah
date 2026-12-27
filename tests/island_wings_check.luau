--[[
	SALTWIND, ACT THREE: THE WINGS (server/HunterLive/IslandWings, IslandActs; Games/BitLeveling/IslandStory, wings).
		lune run tests/island_wings_check
	  1. a crew: dusk, the film, everyone safe while it runs; the wind is told before it comes; behind the wax you
	     stay, in the open you are blown up the stair, nobody loses Health; the swarm holds on and takes more; at
	     the bottom the vote: BREAK HER OUT, what wakes, Miss Maud comes along
	  2. the other side: GO ON QUIETLY: she stays, the queen starts with less Health; nobody says a word: the same
	  3. alone; the operation is called off in the middle of the choice: nothing is left
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_wings_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 20000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari, bo = t.who[1], t.who[2], t.who[3], t.who[4]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3 = t.Vector3
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Story = t.h.require(t.h.sharedRoot.Games.BitLeveling.IslandStory)
	local T = Story.ARC.saltwind.wings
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
	local function land(who: { any }, saved: boolean?): any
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
		E.start("islandNext") -- (the landing holds)
		t.wait(1)
		if saved then
			for _, g in run.ops.goals do
				if g.def.id == "people" then
					g.state = "done"
					run.ops.acts.done(g)
				end
			end
		end
		E.start("islandNext") -- (five tasks done: the gate breaks at the next step)
		for _ = 1, 10 do
			if run.ops.stage == 3 then
				break
			end
			t.wait(0.5)
		end
		check(run.ops.stage == 3 and run.ops.acts.act == 3, "act three", run.ops.stage)
		return run
	end
	local function view(w: any): any
		local v = {}
		E.KINDS.saltwind.view(R.run.ev, w.p, v)
		return v
	end
	local function walker(w: any): any
		return S.HunterLive.people.walking[w.p]
	end
	local function hp(w: any): number
		return w.p.Character:FindFirstChildOfClass("Humanoid").Health
	end
	local function go(w: any, at: any)
		t.put(w.p, at + Vector3.new(0, 3, 0))
		walker(w).invulnUntil = vnow() + 60
	end
	local function kill(list: any)
		for _, m in table.clone(list) do
			pcall(function()
				m.hum.Health = 0
			end)
		end
	end
	local function clearStair(run: any)
		-- (the swarm on the stair is dealt with: what is left of the stage is the story's)
		run.ev.data.toSpawn = 0
		kill(run.ops.groups.nest.list)
	end
	local function left(): string
		local out = {}
		for _, name in { "WaxLee", "LeeMark", "WayBoard", "GlassCell", "Miss Maud", "Tilda", "Doctor Corin", "Captain Ros", "Min", "Birk", "Old Hollis" } do
			local n = #t.named(name)
			if n > 0 then
				table.insert(out, name .. " x" .. n)
			end
		end
		return table.concat(out, ", ")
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

	print("1. a crew")
	local m0 = t.mark()
	local run = land({ hana, jun, ari, bo }, true)
	local ops, ev, X = run.ops, run.ev, run.ops.acts
	local W = X.wings
	check(until_(function()
		return X.filmed.wings
	end, 6), "her wings open")
	local f = films(hana.p, m0)
	check(#f > 0 and f[#f].film == "wings" and #films(bo.p, m0) == #f, "everyone sees the film", #f)
	for _, w in t.who do
		check((walker(w).invulnUntil or 0) > vnow() + 6, w.name .. " can't be hurt while it runs")
	end
	check(#W.lees == #T.covers and #t.named("WaxLee") == #T.covers, "wax to hide behind, all the way down", #W.lees)
	check(#t.named("Miss Maud") == 1 and X.who.maud, "somebody from the boat is down there")
	check(run.root:GetAttribute("Storm") == nil, "the storm is through")
	local n0 = W.next
	t.wait(4)
	check(W.next > n0 + 3, "the wind waits for the film", string.format("%.1f s later", W.next - n0))
	-- into the wind: Hana behind the wax, Jun in the open, Bo outside at the gate
	local lee = W.lees[4]
	go(hana, lee)
	local open_ = run.at(76, -406, 0)
	go(jun, open_)
	go(ari, W.lees[3])
	go(bo, run.at(138, -110, 0))
	local h0 = { hp(hana), hp(jun) }
	local m1 = t.mark()
	check(until_(function()
		return W.hit
	end, 30), "she is about to beat them")
	check(#isle(hana.p, "wings", m1) == 1 and #isle(jun.p, "wings", m1) == 1, "it is told before it comes")
	check(isle(jun.p, "wings", m1)[1].wings.warn >= 2, "in time to get behind something", isle(jun.p, "wings", m1)[1].wings.warn)
	check(#isle(bo.p, "wings", m1) == 0, "whoever isn't on the stair hears nothing of it")
	t.wait(0.3)
	check(view(jun).objective == T.say and #view(jun).marks == 1, "the HUD says where to", view(jun).objective)
	check(view(hana).objective == T.good, "and whoever is there already can stay", view(hana).objective)
	local beast = nil
	for _, m in ops.groups.nest.list do
		if m.hum.Health > 0 and W.inside(m.model.PrimaryPart.Position) then
			beast = m
			break
		end
	end
	go(hana, lee)
	go(jun, open_)
	check(until_(function()
		return W.beats == 1
	end, 6), "the wind comes")
	local a, b = isle(hana.p, "gust", m1)[1], isle(jun.p, "gust", m1)[1]
	check(a and a.gust.safe == true, "behind the wax nothing happens to her")
	check(b and not b.gust.safe and math.abs(b.gust.x ^ 2 + b.gust.z ^ 2 - 1) < 0.01, "in the open it takes him", b and string.format("%.2f %.2f", b.gust.x, b.gust.z))
	check(b.gust.z > 0.3, "up the stair, to the gate")
	check(hp(hana) >= h0[1] and hp(jun) >= h0[2], "and hurts nobody")
	if beast then
		check((beast.busyUntil or 0) > vnow() + 2 and (beast.exposedUntil or 0) > vnow() + 2 and beast.exposeMult >= T.open, "the swarm holds on, and takes more", beast.exposeMult)
	else
		check(false, "somebody of the swarm is there to hold on")
	end
	check(#isle(bo.p, "gust", m1) == 0, "at the gate it is only a breeze")
	local beats = W.beats
	check(until_(function()
		return W.beats > beats
	end, 26), "and again, by the clock")
	-- Miss Maud speaks when somebody comes near
	local m2 = t.mark()
	go(hana, run.at(6, -590, 0))
	t.wait(1.5)
	check(W.seen == true, "she sees somebody")
	-- the stair is clear
	clearStair(run)
	check(until_(function()
		return W.state == "ask"
	end, 6), "the stair is clear: now it is the crew's word")
	check(ops.stage == 3, "nobody is taken any further before that")
	local v = view(hana)
	check(string.find(v.objective or "", "Miss Maud", 1, true) and #v.marks == 2 and v.markNames[1] == "Break her out", "both ways are marked", v.objective)
	check(not W.hit, "she rests: no wind")
	for _, w in { jun, ari, bo } do
		go(w, run.at(2, -600, 0))
	end
	t.wait(0.5)
	local function press(w: any, id: string)
		for _, q in W.boards do
			if q.def.id == id then
				q.prompt.Triggered:Fire(w.p)
			end
		end
	end
	press(jun, "go")
	press(ari, "free")
	t.wait(1.5)
	check(W.state == "ask" and string.find(view(hana).objective, "1 to 1", 1, true), "they wait for the others", view(hana).objective)
	press(bo, "go")
	press(bo, "free")
	press(hana, "free")
	check(until_(function()
		return W.state == "pack"
	end, 3), "everybody has said it: BREAK HER OUT")
	check(X.saved.maud and X.chose.maud == "free" and not X.gone.maud, "Miss Maud is out")
	check(#isle(hana.p, "crack", m2) == 1, "the glass gives way")
	check(W.left() >= T.pack and W.left() <= T.pack + T.per * 4 + 1, "and everything down there wakes", W.left())
	check(string.find(view(hana).objective, "Miss Maud", 1, true), "the HUD says how many", view(hana).objective)
	t.wait(2)
	check(ops.stage == 3, "nobody goes down before that is dealt with")
	kill(W.pack.list)
	check(until_(function()
		return W.state == "after"
	end, 4), "it is quiet again")
	check(until_(function()
		return ops.stage == 4
	end, 8), "down into the hall")
	check(X.act == 4 and (X.bonus.hp or 0) == 0, "the queen has heard them coming: she has all her Health")
	t.wait(1)
	check((hana.life.gear or {}).ears == "wr_glass_feather" or (hana.life.gear or {}).head == "wr_glass_feather" or table.concat((function()
		local all = {}
		for _, q in hana.life.gear or {} do
			table.insert(all, tostring(q))
		end
		return all
	end)(), " "):find("wr_glass_feather", 1, true) ~= nil, "a splinter of the wing, behind her ear")
	local late = X.sofar()
	check(late and string.find(late, "Miss Maud", 1, true), "whoever comes late hears of it", late)
	R.stop()
	t.wait(5)
	check(left() == "" and R.run == nil, "called off: nothing is left", left())

	print("2. the other side")
	run = land({ hana, jun })
	ops, ev, X = run.ops, run.ev, run.ops.acts
	W = X.wings
	until_(function()
		return X.filmed.wings
	end, 6)
	t.wait(9)
	go(hana, run.at(4, -590, 0))
	go(jun, run.at(-6, -600, 0))
	t.wait(1)
	clearStair(run)
	until_(function()
		return W.state == "ask"
	end, 6)
	press(hana, "go")
	press(jun, "go")
	check(until_(function()
		return W.state == "after"
	end, 3), "both say it: GO ON QUIETLY")
	check(X.gone.maud and not X.saved.maud and W.left() == 0 and #t.named("GlassCell") == 1, "nothing wakes. She stays")
	check(until_(function()
		return ops.stage == 4
	end, 8), "down into the hall")
	check(math.abs(X.bonus.hp - T.quiet) < 1e-6 and math.abs(ops.effect("hp", 1) - (1 - T.quiet - (function()
		local n = 0
		for _, g in ops.goals do
			n += if g.state == "done" and g.def.hp then g.def.hp else 0
		end
		return n
	end)())) < 1e-6, "she was still asleep: less Health", ops.effect("hp", 1))
	check(string.find(X.sofar() or "", "Lost", 1, true) and string.find(X.sofar(), "Miss Maud", 1, true), "and she is among the lost", X.sofar())
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())

	print("3. alone")
	run = land({ hana })
	ops, ev, X = run.ops, run.ev, run.ops.acts
	W = X.wings
	until_(function()
		return X.filmed.wings
	end, 6)
	t.wait(9)
	clearStair(run)
	until_(function()
		return W.state == "ask"
	end, 6)
	t.wait(T.choice.seconds + 4)
	check(W.state == "ask", "while nobody is down there the choice waits", W.state)
	go(hana, run.at(4, -590, 0))
	t.wait(1)
	check(W.state == "ask", "then she has her time for it")
	check(until_(function()
		return W.state == "after"
	end, T.choice.seconds + 3), "she says nothing: Miss Maud says it for her")
	check(X.chose.maud == "none" and X.gone.maud, "and stays")
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())
	run = land({ hana, bo })
	X = run.ops.acts
	W = X.wings
	until_(function()
		return X.filmed.wings
	end, 6)
	t.wait(9)
	go(hana, run.at(4, -590, 0))
	clearStair(run)
	until_(function()
		return W.state == "ask"
	end, 6)
	R.stop()
	t.wait(6)
	check(left() == "" and R.run == nil, "called off in the middle of it: nothing is left", left())
	-- everybody leaves while the wind blows
	run = land({ hana })
	X = run.ops.acts
	W = X.wings
	until_(function()
		return X.filmed.wings
	end, 6)
	t.wait(9)
	go(hana, run.at(76, -406, 0))
	until_(function()
		return W.hit
	end, 30)
	local r = hana.call("hwArcLeave", {})
	t.wait(6)
	check(r ~= nil and #t.h.errors == 0, "she leaves in the middle of it: no errors", t.h.errors[1])
	R.stop()
	t.wait(5)
	check(left() == "", "nothing is left", left())
	check(#t.h.errors == 0, "no errors", t.h.errors[1])
end)
