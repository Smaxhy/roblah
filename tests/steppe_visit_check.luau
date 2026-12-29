--[[
	A RIDE ON THE HOLLOW STEPPE, from the city and back (server/HunterLive/Steppe, SteppePlay).
		lune run tests/steppe_visit_check
	  1. the way there: the travel desk and the taxi know it, any rank may go, ground stands before you do, the camp is up
	  2. a beast for whoever has none; none of it is kept
	  3. deep grass: half your pace on foot, nothing to a rider
	  4. falling off sets you back and never kills; so does a killing blow
	  5. the jobs, the race, the chests: what they pay, and that they pay in full once a day
	  6. the pack: the grass moves first, for seconds, then they come; outrun, they lie down again; ended, they pay
	  7. the wagons
	  8. home again: nothing stays behind
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("steppe_visit_check", { hunters = { { "Hana", 501, 1, "fighter" }, { "Ari", 503, 5, "mage" }, { "Bo", 504, 3, "tanker" } }, maxSeconds = 4000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, ari, bo = t.who[1], t.who[2], t.who[3]
	local A = S.HunterLive.arcs
	local X = A.steppe
	check(X ~= nil and X.play ~= nil, "the land is there")
	if not X then
		return
	end
	local Land, Rules, P = X.land, X.rules, X.play
	P.stiff = true
	local U = S.HunterLive.upgrades
	local function now(): number
		return Loader.globals.os.clock()
	end
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end
	local function put(w: any, x: number, z: number, up: number?)
		t.put(w.p, Land.at(x, z, up or 3))
	end
	local function told(p: any, mark: number, key: string): { any }
		local out = {}
		for _, d in t.fxTo(p, key, mark) do
			if d.fx == "steppe" then
				table.insert(out, d)
			end
		end
		return out
	end

	print("1. the way there")
	local r = hana.call("hwTravel", { to = "steppe" })
	check(not r.ok, "nobody goes from inside a life", r.error)
	for _, w in t.who do
		t.walk(w)
	end
	local line = nil
	for _, s in hana.call("hwTravel", { list = true }).stops do
		line = if s.id == "steppe" then s.line else line
	end
	check(line ~= nil, "the taxi's list has it", line)
	check(X.tiles.count().tiles == 0, "nothing of it stands while nobody is there")
	local mark = t.mark()
	r = hana.call("hwTravel", { to = "steppe" })
	check(r.ok and r.moved and X.on(t.rootPos(hana.p)), "an E-rank goes, at once", r.error or r.toast)
	check(A.islandAt(t.rootPos(hana.p)) == "steppe" and A.onIsland(t.rootPos(hana.p)), "the city's own rules know where she is")
	check(#told(hana.p, mark, "come") > 0, "her screen is told before she lands")
	local x, z, y = Land.of(t.rootPos(hana.p))
	check(X.tiles.stands(x, z) and y > Land.y(x, z), "with ground under her")
	run(3)
	check(P.camp ~= nil and #P.folk == 4, "the camp is up, and four people in it", X.tiles.count().parts .. " parts of ground")
	local boards = 0
	for _, b in P.camp:GetDescendants() do
		boards += if b.Name == "BoardPrompt" then 1 else 0
	end
	check(boards == #Rules.JOBS + 2, "every job, the race and the way home hang there", boards)
	check(not A.board(hana.p, "steppe").ok, "who is there can't go there")
	check(A.board(ari.p, "steppe").ok and A.board(bo.p, "steppe").ok, "a Mage and a Tanker come after her")
	run(2)

	print("2. a beast for everybody")
	check(U.beastOf(hana.session) ~= nil, "she has none of her own at her level, and is lent one here")
	local c = U.callBeast(hana.p, hana.session)
	check(c.ok and hana.p.Character:GetAttribute("Mounted") ~= nil, "it comes when she calls", c.error)
	check(U.beastOf(ari.session) ~= nil, "a Mage may ride too")
	put(hana, -2200, -60)
	run(1)

	print("3. the deep grass")
	local dx, dz = nil, nil
	for i = 0, 200 do
		local ax, az = -2000 + i * 7, -420
		if Land.deep(ax, az) and Land.solid(ax, az) then
			dx, dz = ax, az
			break
		end
	end
	check(dx ~= nil, "there is deep grass", dx)
	put(bo, dx, dz)
	if bo.p.Character:GetAttribute("Mounted") then
		U.getOff(bo.p, bo.session)
	end
	local hum = bo.p.Character:FindFirstChildOfClass("Humanoid")
	local before = hum.WalkSpeed
	run(1)
	check(math.abs(hum.WalkSpeed / before - 0.5) < 0.06, "on foot it halves his pace", string.format("%.1f, was %.1f", hum.WalkSpeed, before))
	local hh = hana.p.Character:FindFirstChildOfClass("Humanoid")
	local ride = hh.WalkSpeed
	put(hana, dx, dz)
	run(0.6)
	check(hh.WalkSpeed >= ride * 0.99 and ride > before * 1.3, "her beast doesn't care", string.format("%.1f", hh.WalkSpeed))
	put(bo, -2540, -20)
	run(1)
	check(math.abs(hum.WalkSpeed - before) < 0.5, "back on the trail he is as fast as before")

	print("4. falling off")
	put(hana, -2000, 210)
	run(1)
	local at = t.rootPos(hana.p)
	hh.Health = hh.MaxHealth
	t.put(hana.p, V3.new(at.X, Land.ORIGIN.Y + Land.FALL - 5, at.Z))
	run(0.3)
	local back = t.rootPos(hana.p)
	check((V3.new(back.X, 0, back.Z) - V3.new(at.X, 0, at.Z)).Magnitude < 60 and back.Y > Land.ORIGIN.Y - 120, "she is set back where she last stood", (back - at).Magnitude)
	check(hh.Health > 0.5 * hh.MaxHealth, "and is well", hh.Health)
	local ok = X.fell(hana.p, hh)
	check(ok and hh.Health >= hh.MaxHealth * 0.5 and X.on(t.rootPos(hana.p)), "a killing blow sets her back too, on her feet")
	check(hana.life.alive ~= false, "it is no end of anything")

	print("5. jobs, race, chests")
	local function cash(w: any): number
		return w.life.money
	end
	put(hana, -2546, -48)
	run(1)
	mark = t.mark()
	r = P.take(hana.p, "bags")
	check(r.ok and P.jobs[hana.p] ~= nil and #told(hana.p, mark, "goal") > 0, "she takes a job, and is shown the way", r.toast)
	local had = cash(hana)
	for _, q in Rules.JOB.bags.spots do
		put(hana, q[1] + 40, q[2])
		run(0.4)
		put(hana, q[1] + 4, q[2])
		run(0.4)
	end
	local first = cash(hana) - had
	check(P.jobs[hana.p] == nil and first > 0, "three bags: the job is done and paid", first)
	P.take(hana.p, "bags")
	had = cash(hana)
	for _, q in Rules.JOB.bags.spots do
		put(hana, q[1] + 4, q[2])
		run(0.4)
	end
	check(cash(hana) - had < first and cash(hana) - had > 0, "the same again today pays less", cash(hana) - had)
	P.take(hana.p, "ribbons")
	for _, q in Rules.JOB.ribbons.spots do
		put(hana, q[1] + 4, q[2])
		run(0.3)
	end
	check(P.jobs[hana.p] == nil, "five wind stones rung")
	-- the race
	put(hana, Rules.CAMP.race[1], Rules.CAMP.race[2] - 8)
	run(0.3)
	had = cash(hana)
	r = P.join(hana.p)
	check(r.ok, "she starts the race", r.toast)
	run(6.3)
	local rings = P.course()
	for _, q in rings do
		t.put(hana.p, q.at - q.dir * 12)
		run(0.2)
		t.put(hana.p, q.at + q.dir * 12)
		run(0.2)
	end
	check(P.racers[hana.p] == nil and cash(hana) > had, string.format("%d rings, one lap: a medal and money", #rings), cash(hana) - had)
	check(P.best[1] and P.best[1].name ~= nil, "her time is on the board")
	-- a chest
	local q = Rules.CHESTS[2]
	put(hana, q[1] + 6, q[2])
	run(1)
	had = cash(hana)
	check(P.chests[2] ~= nil and P.open(hana.p, 2) and cash(hana) > had, "a rider's chest", cash(hana) - had)
	check(not P.open(hana.p, 2), "once a day")
	check(not P.open(hana.p, 9), "never from afar")

	print("6. what hunts you")
	for _, w in { ari, bo } do
		put(w, -2560, 10)
	end
	-- (hers: well, and in the grass)
	local pack = P.packs[2]
	local gx, gz = pack.def.at[1], pack.def.at[2]
	for _, k in P.packs do
		k.calm = now() + 1e6
	end
	pack.calm = 0
	put(hana, gx, gz)
	hh.MaxHealth, hh.Health = 1e6, 1e6
	mark = t.mark()
	local t0 = now()
	while pack.state ~= "out" and now() - t0 < 30 do
		run(0.1)
	end
	local stirs = told(hana.p, mark, "stir")
	check(pack.state == "out", "a pack finds her", string.format("after %.1f s", now() - t0))
	check(#stirs >= 10, "the grass moved first", #stirs .. " times")
	check(#told(hana.p, mark, "leap") == 1 and #pack.list == pack.def.n + 1, "then they leap out, all of them", #pack.list)
	check(pack.outAt - pack.since >= Rules.PACK.seen - 0.2, "she had seconds to see it coming", string.format("%.1f s", pack.outAt - pack.since))
	run(4.2)
	put(hana, gx + 260, gz + 60)
	run(0.3)
	check(pack.state == "stalk" and #pack.list == 0, "she gets away: they lie down in the grass and run after her", pack.state)
	t0 = now()
	while pack.state == "stalk" and now() - t0 < 30 do
		run(0.1)
	end
	check(pack.state == "out", "and find her again", pack.state)
	had = cash(hana)
	for _, m in table.clone(pack.list) do
		for _, fn in S.HunterLive.killHooks do
			pcall(fn, m, hana.life)
		end
		m.hum.Health = 0
	end
	run(1)
	check(pack.state == "calm" and cash(hana) > had, "she ends them, and is paid", cash(hana) - had)
	put(hana, -2300, -40)
	run(1)

	print("7. the wagons")
	r = P.take(bo.p, "caravan")
	check(r.ok and P.caravan ~= nil and #P.caravan.list == Rules.WAGONS.n, "three wagons wait on the trail", r.toast)
	local car = P.caravan
	had = cash(bo)
	t0 = now()
	local raids = 0
	local sunk = 0
	while P.caravan == car and now() - t0 < 400 do
		local w = car.list[1]
		put(bo, w.at[1] + 16, w.at[2] + 10)
		run(0.5)
		if #car.foes > 0 then
			raids += 1
			for _, m in table.clone(car.foes) do
				m.hum.Health = 0
			end
		end
		for _, one in car.list do
			local wx, wz, wy = Land.of(one.root.CFrame.Position)
			if math.abs(wy - 5 - (Land.y(wx, wz))) > 3 then
				sunk += 1
			end
		end
	end
	check(P.caravan == nil and raids == #Rules.WAGONS.raids and cash(bo) > had, string.format("raided %d times, through in %d s, and paid", raids, now() - t0), cash(bo) - had)
	check(sunk == 0, "their wheels stayed on the ground", sunk)
	run(16)

	print("8. home again")
	for _, w in t.who do
		check(X.home(w.p), w.p.Name .. " goes home")
	end
	check(U.beastOf(hana.session) == nil, "the lent beast stays there")
	run(75)
	local left = X.tiles.root and #X.tiles.root:GetChildren() or 0
	check(X.tiles.count().tiles == 0 and left == 0, "a minute later nothing of it is left", left)
	check(#P.folk == 0 and P.camp == nil and next(X.here) == nil, "nor of its people")
	local strays = 0
	for _, m in S.HunterLive.npcs.monsters do
		strays += if m.steppe then 1 else 0
	end
	check(strays == 0, "nor of what hunted", strays)
end)
