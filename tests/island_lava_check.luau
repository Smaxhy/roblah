--[[
	KETTLEHORN, THE LAVA ARC, PLAYED THROUGH (server/HunterLive/{IslandLava, LavaKinWays, IslandDrum, IslandBlow,
	IslandBellows}; Games/BitLeveling/{KettlehornArc, KettlehornStory, LavaRules}).
		lune run tests/island_lava_check
	  1. the ground: a plate cracks and goes, lava burns and throws you, cold makes rock of it, a jet lifts you, a bomb is
	     told before it falls, the mountain breathes by a clock everybody can read
	  2. the kettlekin: a shell that shuts and opens, a window that turns blows from the front, a wick that burns down,
	     a rock that is lost, one that is two, a drum's three beats
	  3. Lowharbor: the sea goes, the climb waits for the drummer, he strikes on the fourth beat, four drums in order,
	     somebody under a drum, the choice
	  4. the eruption: the island changes, rocks come down the way and miss whoever stands at its edge, the keepers
	  5. Old Bellows: his breath, the lava with it, the pillars, the valves, his four floors, his films, and how he goes out
	  6. nobody goes to the drummer; called off in the middle: nothing is left
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("island_lava_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Jun", 502, 6, "healer" }, { "Ari", 503, 6, "mage" } }, maxSeconds = 30000 }, function(t)
	local check, S = t.check, t.S
	local hana, jun, ari = t.who[1], t.who[2], t.who[3]
	local A, E = S.HunterLive.arcs, S.HunterLive.events
	local Vector3, CFrame = t.Vector3, t.CFrame
	local R = A.islands
	local function vnow(): number
		return Loader.globals.os.clock()
	end
	local Shared = t.h.sharedRoot.Games.BitLeveling
	local Story = t.h.require(Shared.IslandStory)
	local Rules = t.h.require(Shared.LavaRules)
	local T = Story.ARC.kettlehorn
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
	local function films(p: any, id: string, mark: any): number
		local n = 0
		for _, d in t.fxTo(p, "kind", mark) do
			n += if d.fx == "cine" and d.kind == "islandFilm" and d.film == id then 1 else 0
		end
		return n
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local function open(w: any, on: boolean)
		S.HunterLive.people.walking[w.p].invulnUntil = if on then 0 else vnow() + 9999
	end
	local function heal()
		for _, w in t.who do
			hum(w).Health = hum(w).MaxHealth
		end
	end
	local function start(): any
		check(E.start("kettlehorn", { wait = 2, call = 5, rank = 6 }) ~= nil, "Kettlehorn is called from the mod menu")
		for _ = 1, 90 do
			if R.run and R.run.ev then
				break
			end
			t.wait(1)
		end
		local run = R.run
		if not run or not run.ev then
			return nil
		end
		for _, w in t.who do
			local r = w.call("hwArcJoin", { arc = "kettlehorn" })
			check(r.ok, w.name .. " takes a relief boat", r.error)
		end
		E.start("islandNext")
		for _ = 1, 40 do
			if run.ev.phase == "raid" then
				break
			end
			t.wait(1)
		end
		t.wait(3)
		return run
	end
	local function putAt(w: any, run: any, x: number, z: number, up: number?, y: number?)
		t.put(w.p, run.origin + Vector3.new(x, (y or run.land.floor(x, z)) + (up or 3), z))
	end
	local function view(w: any): any
		local v = {}
		R.run.ev.view = nil
		E.KINDS.kettlehorn.view(R.run.ev, w.p, v)
		return v
	end
	local function clear(keep: any?)
		for _, g in R.run.ops.groups do
			for _, m in table.clone(g.list or {}) do
				if m ~= keep then
					pcall(function()
						m.hum.Health = 0
					end)
				end
			end
		end
	end
	local function filmed(run: any)
		for _ = 1, 40 do
			if not run.ops.acts.filming() then
				return
			end
			t.wait(0.5)
		end
	end

	local function Island(_t: any): any
		return t.h.require(t.h.serverRoot.HunterLive.Kettlehorn)
	end

	print("1. the ground")
	local run = start()
	check(run ~= nil and run.ops ~= nil, "the island stands")
	if not run then
		return
	end
	local ops = run.ops
	local acts, L = ops.acts, ops.acts.lava
	check(ops.stage == 1, "the landing", ops.stage)
	for _, w in t.who do
		open(w, false)
	end
	open(hana, true)
	do
		local q = L.plates[20]
		putAt(hana, run, q.x, q.z, 3, 18)
		t.wait(0.5)
		check(q.state == "cracks", "a plate cracks under the first step", q.state)
		t.wait(2)
		check(q.state == "gone", "and goes", q.state)
		putAt(hana, run, q.x, q.z, 0, 14)
		heal()
		local mark = t.mark()
		t.wait(0.4)
		check(hum(hana).Health < hum(hana).MaxHealth and hum(hana).Health > hum(hana).MaxHealth * 0.8, "lava burns, and doesn't kill at once", hum(hana).Health / hum(hana).MaxHealth)
		check(#isle(hana.p, "burn", mark) > 0, "and throws her up")
		putAt(hana, run, 0, 590)
		heal()
		t.wait(Rules.CRUST.back + 1)
		check(q.state == "whole", "and skins over again", q.state)
		check(L.cold(run.origin + Vector3.new(-700, 40, -240), 9, hana.p), "cold makes rock of lava")
		check(#t.named("FrozenLava") >= 1, "which can be stood on")
		local j = Rules.JETS[1]
		mark = t.mark()
		putAt(jun, run, j[1], j[2])
		t.wait(Rules.JET.every + 1)
		check(#isle(jun.p, "jet", mark) >= 1, "a jet of steam lifts Jun")
		putAt(jun, run, 0, 590)
		putAt(ari, run, 0, 590)
		putAt(hana, run, 300, 480)
		mark = t.mark()
		L.bomb(run.origin + Vector3.new(300, 0, 480))
		check(#isle(hana.p, "bomb", mark) == 1, "a bomb is told before it falls")
		heal()
		t.wait(1.6)
		check(hum(hana).Health >= hum(hana).MaxHealth * 0.99, "not yet")
		t.wait(1.4)
		check(hum(hana).Health < hum(hana).MaxHealth * 0.95, "then it hits whoever stayed", hum(hana).Health / hum(hana).MaxHealth)
		local seen = {}
		for _ = 0, Rules.BREATH.all do
			seen[(Rules.breath(L.time()))] = true
			t.wait(1)
		end
		check(seen.rest and seen["in"] and seen.high and seen.out, "the mountain breathes in and out")
	end

	print("2. the kettlekin")
	E.start("islandNext") -- (the landing holds)
	t.wait(1)
	check(ops.stage == 2, "the tasks", ops.stage)
	clear()
	t.wait(1)
	do
		local g = ops.groups.zz or { id = "zz", at = run.origin + Vector3.new(300, run.land.floor(300, 480), 480), leash = 90, list = {} }
		ops.groups.zz = g
		putAt(hana, run, 300, 470)
		local life = S.HunterLive.people.lifeOf and S.HunterLive.people.lifeOf(S.sessions[hana.p]) or nil
		local function one(kind: string): any
			local m = ops.spawnIn(g, kind, run.origin + Vector3.new(300, run.land.floor(300, 484) + 3, 484), 6, { must = true })
			check(m ~= nil, kind .. " is there")
			return m
		end
		local function through(m: any): number
			local n = m.guard(m, 100, false, life)
			return n
		end
		local m = one("kk_crustback")
		check(through(m) < 40, "a shut shell lets little through", through(m))
		m.busyUntil = vnow() + 0.4
		t.wait(0.9)
		check(through(m) >= 100, "open after it strikes", through(m))
		check(m.model:GetAttribute("Soft") == true, "and that can be seen")
		m.hum.Health = 0
		m = one("kk_candlewing")
		m.hum.Health = m.hum.MaxHealth * 0.45
		m.def.sp = {}
		t.wait(0.4)
		check((m.model:GetAttribute("Lit") or 0) > 0.3, "a wick near its end glows", m.model:GetAttribute("Lit"))
		m.hum.Health = m.hum.MaxHealth * 0.2
		for _ = 1, 40 do
			if m.hum.Health <= 0 then
				break
			end
			t.wait(0.2)
		end
		check(m.hum.Health <= 0, "and goes out all at once")
		m = one("kk_tumbler")
		m.hum.Health = m.hum.MaxHealth * 0.4
		t.wait(1.5)
		for _ = 1, 20 do
			if m.model:GetAttribute("Rideless") then
				break
			end
			t.wait(0.3)
		end
		check(m.model:GetAttribute("Rideless") == true, "a tumbler loses its rock")
		m.hum.Health = 0
		m = one("kk_slaghulk")
		local had = #run.ev.monsters
		m.hum.Health = m.hum.MaxHealth * 0.4
		t.wait(1.5)
		check(m.didSplit == true, "a slaghulk comes apart", #run.ev.monsters - had)
		m.hum.Health = 0
		m = one("kk_thumper")
		local Moves = S.HunterLive.people.Npcs and S.HunterLive.people.Npcs.MonsterAI.Carnival or t.h.require(t.h.serverRoot.HunterLive.CarnivalMoves)
		local was = Moves.landed.kv_beat3 or 0
		for _ = 1, 60 do
			putAt(hana, run, 300, 470)
			m.hum.Health = m.hum.MaxHealth
			if (Moves.landed.kv_beat3 or 0) > was then
				break
			end
			t.wait(0.5)
		end
		check((Moves.landed.kv_beat3 or 0) > was, "three beats, each farther out")
		check((m.model:GetAttribute("Beat") or 0) >= 3, "its sticks go with them")
		m.hum.Health = 0
		m = one("kk_paneknight")
		m.def.sp = {}
		m.model.PrimaryPart.CFrame = CFrame.lookAt(m.model.PrimaryPart.CFrame.Position, t.rootPos(hana.p))
		m.wasBusy, m.softUntil = nil, 0
		if life then
			check(through(m) < 40, "a window turns blows from the front", through(m))
			m.model.PrimaryPart.CFrame = CFrame.lookAt(m.model.PrimaryPart.CFrame.Position, m.model.PrimaryPart.CFrame.Position * 2 - t.rootPos(hana.p))
			check(through(m) >= 100, "not from behind", through(m))
		end
		m.hum.Health = 0
		ops.groups.zz = nil
	end
	heal()

	print("3. Lowharbor")
	local blown = nil
	do
		local D = acts.drum
		putAt(hana, run, 0, -640)
		putAt(jun, run, 0, 590)
		putAt(ari, run, 0, 590)
		t.wait(2)
		check(D.state == "in", "he is under the sea", D.state)
		local mark = t.mark()
		for i = 1, 2 do
			ops.goals[i].state = "done"
		end
		t.wait(2)
		check(films(hana.p, "drum", mark) == 1 and films(jun.p, "drum", mark) == 1, "two tasks: the sea draws back, and everybody sees it")
		check(ops.acts.filming(), "the clocks stand still")
		filmed(run)
		t.wait(T.drum.ebb + 3)
		check(L.drained == true, "the town is dry")
		check(D.state == "waits" or D.state == "fight", "somebody is drumming", D.state)
		for i = 3, 4 do
			ops.goals[i].state = "done"
		end
		t.wait(3)
		check(ops.stage == 2, "the climb waits for him", ops.stage)
		check(string.find(view(hana).objective or "", "Lowharbor", 1, true) ~= nil, "and the HUD says where", view(hana).objective)
		check(D.pinned ~= nil, "Sabine lies under one of his drums")
		putAt(hana, run, T.drum.pinned.at[1] + 3, T.drum.pinned.at[2])
		t.wait(1.5)
		if D.pinned then
			check(ops.use(hana.p, D.pinned), "Hana lifts it off her")
		end
		check(acts.saved.sabine == true, "she is safe")
		check(D.state == "fight" and D.m ~= nil, "he has seen her", D.state)
		for _, w in t.who do
			putAt(w, run, 6 * (w == jun and 1 or w == ari and -1 or 0), -742)
			open(w, false)
		end
		t.wait(4)
		local v = view(hana)
		check(v.boss ~= nil and v.boss.name == run.def.beat.name, "his bar is on the screen", v.boss and v.boss.name)
		check(run.root:GetAttribute("DrumT0") ~= nil, "the four beats are on the shared clock")
		-- on the fourth beat
		local Moves = t.h.require(t.h.serverRoot.HunterLive.CarnivalMoves)
		local off, n = 0, 0
		do
			local seen = {}
			for _ = 1, 400 do
				local at0 = {}
				for id, k in Moves.landed do
					at0[id] = k
				end
				t.wait(0.05)
				for id, k in Moves.landed do
					if string.sub(id, 1, 3) == "kv_" and k > (at0[id] or 0) and D.barNow and not seen[D.barNow] and id ~= "kv_drumroll" and id ~= "kv_fan" then
						seen[D.barNow] = true
						n += 1
						off = math.max(off, math.abs(vnow() - (D.barNow.t0 + 3 * D.barNow.beat)))
					end
				end
				if n >= 2 then
					break
				end
			end
		end
		check(n >= 2 and off < 0.35, "he strikes on the fourth beat", n .. " blows, " .. string.format("%.2f s off", off))
		-- what he asks
		local function asked(): any
			for _ = 1, 600 do
				if D.asks and vnow() > D.asks.from + 0.2 then
					return D.asks
				end
				t.wait(0.1)
			end
			return nil
		end
		mark = t.mark()
		local q = asked()
		check(q ~= nil and #isle(jun.p, "drum", mark) > 0, "he asks: four drums light up in an order")
		if q then
			for _, k in q.order do
				t.put(hana.p, D.drums[k].at + Vector3.new(3, 3, 3))
				check(ops.use(hana.p, D.drums[k].thing), "she strikes drum " .. k)
				t.wait(0.3)
			end
			check(D.good == 1 and D.stillUntil ~= nil, "in order: he stops")
			check(D.m.exposedUntil > vnow() + 3, "and takes far more")
			t.wait(T.drum.answer.still + 0.5)
			check(D.m.model:GetAttribute("Open") == nil, "for a while")
		end
		q = asked()
		if q then
			open(ari, true)
			heal()
			for _, w in { jun, ari } do
				putAt(w, run, 0, -742)
			end
			local wrong = q.order[2]
			t.put(hana.p, D.drums[wrong].at + Vector3.new(3, 3, 3))
			ops.use(hana.p, D.drums[wrong].thing)
			check(D.bad == 1, "a wrong one")
			t.wait(2)
			check(hum(ari).Health < hum(ari).MaxHealth * 0.9, "and the whole hall shakes", hum(ari).Health / hum(ari).MaxHealth)
			open(ari, false)
		end
		D.m.hum.Health = D.m.hum.MaxHealth * 0.6
		t.wait(1)
		check(D.phase == 2, "two at once when he is hurt", D.phase)
		D.m.hum.Health = D.m.hum.MaxHealth * 0.3
		t.wait(1)
		check(D.phase == 3, "then faster", D.phase)
		blown = t.mark()
		D.m.hum.Health = 0
		t.wait(1)
		check(D.state == "choose" and #D.boards == 2, "he puts down his sticks, and the crew chooses", D.state)
		t.wait(1)
		check(D.vote(hana.p, "take") and D.vote(jun.p, "take") and D.vote(ari.p, "crack"), "three votes")
		t.wait(4)
		check(acts.chose.drum == "take" and acts.saved.drum == true and D.state == "over", "take it along", acts.chose.drum)
	end

	print("4. the eruption")
	do
		local W = acts.blow
		for _ = 1, 20 do
			if ops.stage == 3 then
				break
			end
			t.wait(0.5)
		end
		check(ops.stage == 3, "now they climb", ops.stage)
		for _, w in t.who do
			putAt(w, run, 0, 500)
		end
		t.wait(2)
		check(films(hana.p, "eruption", blown) == 1, "the mountain erupts, and everybody sees it")
		check(run.root:FindFirstChild("Plug") == nil and run.root:FindFirstChild("PourBridge") == nil and run.root:FindFirstChild("Causeway") ~= nil, "the island isn't what it was")
		filmed(run)
		local function stand(w: any, s: number, side: number)
			local _, p, dir = Story.along(T.blow.way, s)
			local at = run.origin + p + Vector3.new(-dir.Z * side, 3, dir.X * side)
			t.put(w.p, at)
		end
		open(hana, true)
		open(jun, true)
		heal()
		for _ = 1, 400 do
			stand(hana, 60, 0)
			stand(jun, 60, T.blow.wide / 2 + 5)
			hum(hana).Health = hum(hana).MaxHealth
			hum(jun).Health = hum(jun).MaxHealth
			clear()
			if W.rock then
				break
			end
			t.wait(0.2)
		end
		check(W.rock ~= nil, "a rock comes down the way")
		if W.rock then
			check(view(hana).objective == T.blow.say, "and she is told", view(hana).objective)
			check(W.rock.t0 - vnow() > 1.5, "in time", W.rock.t0 - vnow())
			for _ = 1, 100 do
				if not W.rock then
					break
				end
				stand(hana, 60, 0)
				stand(jun, 60, T.blow.wide / 2 + 5)
				clear()
				t.wait(0.1)
			end
			check(hum(hana).Health < hum(hana).MaxHealth * 0.95, "it runs down whoever stands in the middle", hum(hana).Health / hum(hana).MaxHealth)
			check(hum(jun).Health >= hum(jun).MaxHealth * 0.99, "and misses whoever stands at the edge", hum(jun).Health / hum(jun).MaxHealth)
			check(W.riders >= 1, "who rode it gets up")
		end
		open(hana, false)
		open(jun, false)
		-- the hearts, and who stands on them
		for k, q in ops.hearts do
			clear()
			t.put(hana.p, q.at + Vector3.new(8, 2, 8))
			t.wait(2)
			local keeper = nil
			for _, m in q.group.list do
				keeper = keeper or m.keeper and m or nil
			end
			if k <= 2 then
				check(keeper ~= nil and keeper.kind == T.blow.keepers[k].kind, "heart " .. k .. " has its keeper", keeper and keeper.kind)
				check(view(hana).boss ~= nil and view(hana).boss.name == T.blow.keepers[k].name, "with a bar of its own", view(hana).boss and view(hana).boss.name)
			end
			clear()
			t.wait(1.2)
			t.put(hana.p, q.at + Vector3.new(4, 2, 4))
			check(ops.use(hana.p, q.thing), "heart " .. k .. " breaks")
		end
	end

	print("5. Old Bellows")
	do
		local W = acts.bellows
		local mark = t.mark()
		for _ = 1, 30 do
			if ops.stage == 4 and ops.fight then
				break
			end
			t.wait(0.5)
		end
		check(ops.stage == 4 and ops.fight ~= nil, "the crater", ops.stage)
		if not ops.fight then
			return
		end
		for i, w in t.who do
			putAt(w, run, (i - 2) * 9, -120)
		end
		check(films(hana.p, "wakes", mark) == 1, "he wakes, in a film of his own")
		local m = ops.fight.m
		check(m.kind == "kk_bellows" and m.model.PrimaryPart.Anchored, "he sits in his pit")
		check(m.guard(m, 100, false, nil) == 0, "nothing hurts him while it runs")
		filmed(run)
		local seen, low, high, hurtIn, hurtOut = {}, 99, -99, 0, 0
		local uneven, five, out, word = 0, 0, false, nil :: any
		local K = Rules.BY.kettle
		for _ = 1, 400 do
			t.wait(0.1)
			if W.now then
				seen[W.now] = true
				local y = Rules.level(K, L.time(), 0, -170, L.own.kettle)
				low, high = math.min(low, y), math.max(high, y)
				local got = m.guard(m, 100, false, nil) * (if m.exposedUntil > vnow() then m.exposeMult else 1)
				-- (what the floor does: level while his ribs are open; five of it up out of the lake when that is up)
				local top = W.floorOf().top
				if W.now == "in" and vnow() - W.at > 2 then
					for k, q in Rules.HEXES do
						if q.kind ~= "deep" and q.kind ~= "bridge" then -- (the way in lies under the lake while he is awake)
							uneven = math.max(uneven, math.abs(top(k) - Rules.HEX.floor))
						end
					end
				elseif W.now == "out" and vnow() - W.at > 1.5 then
					five, out, word = 0, true, run.root:GetAttribute("Hex_10")
					for k in W.high do
						five += 1
						out = out and top(k) > Rules.BY.kettle.high + 0.5 and Rules.within(K, Rules.HEXES[k].x, Rules.HEXES[k].z) > 0
					end
				end
				if W.now == "in" then
					hurtIn = math.max(hurtIn, got)
				elseif W.now == "out" then
					hurtOut = math.max(hurtOut, got)
				end
			end
			if seen["in"] and seen.hold and seen.out and seen.rest and W.breaths >= 2 then
				break
			end
		end
		check(seen["in"] and seen.hold and seen.out and seen.rest, "in, hold, out, rest")
		check(low < 246.5 and high > 254, "and the lava goes with it", string.format("%.1f to %.1f", low, high))
		check(hurtIn > hurtOut * 1.2, "most gets through when he breathes in", string.format("%.0f and %.0f", hurtIn, hurtOut))
		check(hurtOut > hurtIn * 0.5, "and his fist can be struck while the lake is up: nobody only waits", string.format("%.0f and %.0f", hurtIn, hurtOut))
		check(uneven < 0.1, "while his ribs are open the floor is level: nothing between you and him", uneven)
		check(W.casts >= 3, "he strikes", W.casts)
		local floor = W.floorOf()
		check(five == 5 and out, "five pillars stand out of it", five)
		check(string.find(word or "", "^%S+ %S+ %S+ %S+$") ~= nil, "every screen is told where they go", word)
		-- up on a high one or not
		for _ = 1, 400 do
			if W.now == "out" and vnow() - W.at > 3.2 then
				break
			end
			t.wait(0.1)
		end
		open(hana, true)
		open(jun, true)
		heal()
		putAt(hana, run, -15, -140)
		t.put(jun.p, floor.at(10) + Vector3.new(0, 3, 0))
		W.todo = {}
		t.wait(0.5)
		check(hum(hana).Health < hum(hana).MaxHealth, "whoever stays on the floor burns", hum(hana).Health / hum(hana).MaxHealth)
		check(hum(jun).Health >= hum(jun).MaxHealth * 0.99, "whoever is on a high one doesn't", hum(jun).Health / hum(jun).MaxHealth)
		open(hana, false)
		open(jun, false)
		-- the parts of the fight
		m.hum.Health = m.hum.MaxHealth * 0.7
		t.wait(1.2)
		check(ops.fight.phase == 2, "part two", ops.fight.phase)
		for _ = 1, 200 do
			if ops.fight.split then
				break
			end
			t.wait(0.1)
		end
		check(ops.fight.split ~= nil and W.now == "rest", "three valves open, and his breath waits", W.now)
		check(#string.split(run.root:GetAttribute("Valves") or "", "|") == 4, "they are drawn where they stand", run.root:GetAttribute("Valves"))
		-- (they glow first: time to leave)
		local goes, sunk, glowed = acts.story.bellows.parts[2].goes, 0, 0
		for _, k in goes do
			glowed += if W.hot[k] == "sinks" or W.gone[k] then 1 else 0
		end
		check(glowed == 6, "six pillars at the rim glow before they go", glowed)
		for _ = 1, 60 do
			sunk = 0
			for _, k in goes do
				sunk += if W.gone[k] and floor.top(k) < Rules.BY.kettle.low then 1 else 0
			end
			if sunk == 6 then
				break
			end
			t.wait(0.1)
		end
		check(sunk == 6, "the rim has fallen in: six pillars are gone", sunk)
		for k, site in ops.fight.split and ops.fight.split.sites or {} do
			t.put(t.who[k].p, site.at + Vector3.new(0, 3, 0))
		end
		for _ = 1, 30 do
			if not ops.fight.split then
				break
			end
			t.wait(0.5)
		end
		check(ops.fight.split == nil and m.exposedUntil > vnow() and (W.gasp or 0) > vnow(), "all three shut: he has no breath and hangs open")
		check(run.root:GetAttribute("Valves") == nil, "and they are put away")
		-- what each part of a breath can cost him; and once it has, that part is over: nobody strikes at a stone
		do
			local most = acts.story.bellows.valve.most
			W.left, W.spent = most, nil
			local cost = m.guard(m, m.hum.MaxHealth * 0.5, false, nil)
			check(cost <= m.hum.MaxHealth * most * 1.001 and (m.shown or 0) > cost, "each part of a breath costs him so much and no more, and the number shows the whole blow", cost / m.hum.MaxHealth)
			check(W.gasp < vnow() + 1, "struck for all of it he has his breath back at once", W.gasp - vnow())
			local seen: any = {}
			local slipped = nil
			for _ = 1, 700 do
				local now = W.now
				heal()
				if seen[now] == nil and (now == "in" or now == "out" and W.lean and not slipped) and vnow() - W.at > 1.6 then -- (no part is over before two seconds: struck where the rest is his to shorten)
					if now == "out" then
						local FoeBody = t.h.require(t.h.sharedRoot.Hunter.FoeBody)
						local gap, over = FoeBody.off(m, W.lean.at + Vector3.new(0, 3, 0))
						check(gap < 1 and over < 4, "his fist lies on a high stone, and it can be struck there", string.format("%.1f %.1f", gap, over))
						local k = floor.near(W.lean.at)
						check(k ~= nil and W.high[k] == true and not W.hot[k], "a stone that stands out of the lake, and not one that burns", k)
						check(run.root:GetAttribute("Fist") ~= nil and m.model:GetAttribute("Arms") ~= nil, "every screen is told where")
					end
					local left = W.til - vnow()
					m.guard(m, m.hum.MaxHealth * 0.5, false, nil)
					seen[now] = W.til - vnow() < 0.7 and left > 1
					if now == "out" then
						slipped = true
					end
				elseif slipped and now ~= "out" then
					check(now == "in" and not W.lean and m.model:GetAttribute("Arms") == nil, "his fist slips off, and he falls forward with his ribs open", now)
					break
				end
				t.wait(0.1)
			end
			check(seen["in"] == true, "his ribs snap shut there and then", seen["in"])
			check(seen.out == true, "and so does his fist let go", seen.out)
		end
		mark = t.mark()
		m.hum.Health = m.hum.MaxHealth * 0.45
		t.wait(1.2)
		check(ops.fight.phase == 3 and films(hana.p, "rises", mark) == 1, "part three: he gets up", ops.fight.phase)
		do
			-- (its place came late on one device: the film runs there long after the others have seen theirs)
			local roars = W.roars
			hana.call("hwArcSeen", { film = "kettle:on" })
			t.wait(7.5)
			check(not acts.filming() and W.roars == roars, "he waits for whoever is still in his film", W.roars)
			open(hana, true)
			t.wait(0.3)
			check(S.HunterLive.people.walking[hana.p].invulnUntil > vnow(), "and nothing hurts them in it")
			open(hana, false)
			hana.call("hwArcSeen", { film = "kettle:off" })
			t.wait(1)
			check(W.roars == roars + 1, "once they are through he begins", W.roars)
		end
		filmed(run)
		local burning = 0
		for _ = 1, 600 do
			burning = 0
			for k, why in W.hot do
				burning += if why == "burns" and W.high[k] then 1 else 0
			end
			if burning > 0 then
				break
			end
			t.wait(0.1)
		end
		check(burning == 2 and run.root:GetAttribute("HotSlabs") ~= nil, "two of the high ones burn", burning)
		-- everybody who was saved
		acts.saveAll()
		local L2 = acts.last
		mark = t.mark()
		m.hum.Health = m.hum.MaxHealth * 0.2
		t.wait(1.2)
		check(ops.fight.phase == 4 and films(hana.p, "climbs", mark) == 1, "part four: he climbs out, in a film", ops.fight.phase)
		t.wait(0.3)
		do
			local stood = 0
			for _, w in t.who do
				local k, up = floor.near(t.rootPos(w.p))
				stood += if k and up > -1 and up < 5 then 1 else 0
			end
			check(stood == #t.who, "their stones are up there before they are: nobody falls past them", stood)
			-- (everybody skips it: he begins at once, but never while the floor is still on its way up)
			local roars, t0 = W.roars, vnow()
			for _, w in t.who do
				w.call("hwArcSeen", { film = "kettle:on" })
				w.call("hwArcSeen", { film = "kettle:off" })
			end
			while W.roars == roars and vnow() - t0 < 9 do
				t.wait(0.1)
			end
			check(W.roars == roars + 1 and vnow() - t0 > 1.4 and vnow() - t0 < 4, "skipped by all of them he begins as soon as the floor is there", vnow() - t0)
		end
		filmed(run)
		heal()
		t.wait(4)
		do
			local y = Rules.level(K, L.time(), 0, -170, L.own.kettle)
			local on = 0
			for _, w in t.who do
				local k, up = floor.near(t.rootPos(w.p))
				on += if k and Rules.HEXES[k].kind == "deep" and up > -1 and up < 4 and floor.top(k) > y then 1 else 0
			end
			check(y > 285, "the lake is up under the rim", y)
			check(on == #t.who, "and everybody was put on a stone that rode up with it", on)
			local before = hana.p.Character:FindFirstChildOfClass("Humanoid").Health
			open(hana, true)
			t.put(hana.p, run.origin + Vector3.new(0, 262, -170))
			t.wait(0.8)
			open(hana, false)
			local k, up = floor.near(t.rootPos(hana.p))
			check(k ~= nil and up > -1 and up < 5 and floor.top(k) > y, "whoever sinks in the deep lake is thrown back onto a stone", string.format("%s %.1f", tostring(k), up or 0))
			check(hana.p.Character:FindFirstChildOfClass("Humanoid").Health < before, "and it costs them")
			heal()
			check(math.abs(m.model.PrimaryPart.CFrame.Position.X - run.origin.X - acts.story.bellows.rim[1]) < 1, "he leans over the rim", m.model.PrimaryPart.CFrame.Position.X - run.origin.X)
		end
		local helped = {}
		for _ = 1, 1800 do
			for _, id in L2.helps do
				helped[id] = true
			end
			if #L2.helps >= #T.last.helps then
				break
			end
			if ops.fight and ops.fight.split then
				for k, site in ops.fight.split.sites do
					t.put(t.who[k].p, site.at + Vector3.new(0, 3, 0))
				end
			end
			t.wait(0.1)
		end
		for _, q in T.last.helps do
			check(helped[q.id] == true, "whoever was saved helps: " .. q.id)
		end
		mark = t.mark()
		m.hum.Health = 0
		t.wait(1)
		check(films(hana.p, "sleeps", mark) == 1, "he goes out, and everybody sees it")
		check(run.root:GetAttribute("Asleep") == true, "the mountain sleeps")
		do
			local on = 0
			for _, w in t.who do
				local k, up = floor.near(t.rootPos(w.p))
				on += if k and up > -1 and up < 4 and math.abs(floor.top(k) - Rules.HEX.floor) < 0.1 then 1 else 0
			end
			check(on == #t.who, "and whoever fought him stands on the crater's floor again, not in the lake", on)
		end
		filmed(run)
		t.wait(3)
		check(run.over == true or run.ev == nil or run.ev.state ~= "running", "it is won")
		t.wait(12)
		check(films(hana.p, "home", mark) == 1, "and they come home", films(hana.p, "home", mark))
		check(hana.life.flags.kettlehorn_won == true, "Hana has won Kettlehorn")
		check(hana.life.flags.isle_kh ~= nil, "and will be told about it later")
	end
	R.stop()
	t.wait(3)
	check(R.run == nil and #t.named("FrozenLava") == 0, "the island is gone")

	print("6. nobody goes to him; called off")
	run = start()
	if run then
		ops = run.ops
		acts = ops.acts
		E.start("islandNext")
		t.wait(1)
		for _, w in t.who do
			open(w, false)
			putAt(w, run, 0, 590)
		end
		for i = 1, 4 do
			ops.goals[i].state = "done"
		end
		t.wait(3)
		filmed(run)
		local D = acts.drum
		for _ = 1, 900 do
			clear()
			if D.state == "over" then
				break
			end
			t.wait(1)
		end
		check(D.state == "over" and acts.gone.drum == true, "he drums on", D.state)
		check(acts.gone.sabine == true, "and Sabine stays down there")
		t.wait(3)
		check(ops.stage == 3, "the climb doesn't wait for ever", ops.stage)
		R.stop()
		t.wait(3)
		check(R.run == nil and #t.named("CopperDrum") == 0, "called off: nothing is left")
	end
end)
