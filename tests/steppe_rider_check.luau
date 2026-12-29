--[[
	THE HOLLOW RIDER ON THE SALT MIRROR (server/HunterLive/SteppeRider, Hunter/SteppeRules.RIDER).
		lune run tests/steppe_rider_check
	  1. his body: his own pack, its shapes, his row
	  2. he comes when somebody rides out to the middle; his scene; nobody is hurt while it runs
	  3. every move is told before it lands, on the ground and by the one in the water; there is always a place to stand;
	     inside it hurts, outside it doesn't, and it never kills
	  4. met by a charge from the saddle he is thrown open
	  5. from half his Health on there are two
	  6. he falls: paid in full once a day, less after; the job; left alone he goes; nothing stays behind
]]
local Rig = require("./work_rig")
local Loader = require("./loader")

Rig.run("steppe_rider_check", { hunters = { { "Hana", 501, 5, "fighter" }, { "Bo", 504, 5, "tanker" } }, maxSeconds = 3000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, bo = t.who[1], t.who[2]
	local X = S.HunterLive.arcs.steppe
	local Z = X and X.rider
	check(Z ~= nil, "he is there to be woken")
	if not Z then
		return
	end
	local Land, D = X.land, X.rules.RIDER
	local lake = Land.LAKE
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
	local function put(w: any, dx: number, dz: number)
		t.put(w.p, Land.at(lake.x + dx, lake.z + dz, 3))
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end

	print("1. his body")
	local Hunter = t.h.sharedRoot.Hunter
	local Kit, Solids, Monsters = t.h.require(Hunter.MonsterKit), t.h.require(Hunter.MonsterSolids), t.h.require(Hunter.Monsters)
	check(Kit.has(D.kind), "his meshes are in Hunter/SteppePack")
	check(Solids.has(D.kind), "and his stand-in shapes in Hunter/SteppeSolids")
	check(Monsters.DEFS[D.kind] ~= nil and Monsters.DEFS[D.kind].rank == D.rank, "his row")

	print("2. he comes")
	for _, w in t.who do
		t.walk(w)
		check(X.board(w.p).ok, w.name .. " is on the steppe")
	end
	run(2)
	put(hana, -lake.rx - 60, 0)
	put(bo, -lake.rx - 90, 0)
	run(2)
	check(Z.state == "still", "from the shore there is only a reflection")
	local mark = t.mark()
	put(hana, -60, 0)
	put(bo, -80, 30)
	run(1.5)
	check(Z.state == "come" and Z.m ~= nil, "he comes when she rides out to the middle")
	local film = nil
	for _, d in t.fxTo(hana.p, "island", mark) do
		film = if d.fx == "cine" then d else film
	end
	check(film ~= nil and film.island == "steppe" and film.hold == D.scene, "with a scene of his own")
	local Ent = t.h.require(t.h.sharedRoot.Games.BitLeveling.BossEntrances)
	check(Ent.islands.steppe ~= nil and Ent.list[Ent.islands.steppe] ~= nil, "which is in the table of the ways in")
	local hp = hum(hana).Health
	run(3)
	check(hum(hana).Health >= hp, "nobody is hurt while it runs")
	run(3.2)
	check(Z.state == "fight", "then it begins")
	local m = Z.m
	check(m.hum.MaxHealth > 1000 and m.model:GetAttribute("BossName") == D.name, "his Health is by how many came", m.hum.MaxHealth)

	print("3. his moves")
	-- (his own turn never comes: here each is asked for)
	local function quiet()
		Z.busy, Z.rest = now() + 1e6, now() + 1e6
	end
	local function center(): any
		local p = m.model.PrimaryPart.CFrame.Position
		local x, z = Land.of(p)
		return x - lake.x, z - lake.z
	end
	local function well()
		for _, w in t.who do
			local h = hum(w)
			h.MaxHealth, h.Health = 1000, 1000
			local walking = S.HunterLive.walking or X.L.walking
			walking[w.p].invulnUntil, walking[w.p].lastMonsterHit = 0, 0
		end
	end
	-- where the marks are: is this place inside one of them?
	local function marks(since: number): { any }
		local out = {}
		for _, d in t.fxTo(hana.p, "shape", since) do
			if d.fx == "telegraph" then
				table.insert(out, d)
			end
		end
		return out
	end
	local function hit(d: any, pos: any): boolean
		return Z.inside(d.shape, V3.new(d.at[1], d.at[2], d.at[3]), { radius = d.radius, inner = d.inner, length = d.length, width = d.width, angle = d.angle, dir = d.dir and V3.new(d.dir[1], 0, d.dir[3]) }, pos)
	end
	for id, o in D.MOVES do
		quiet()
		run(3)
		m.model.PrimaryPart.CFrame = t.CFrame.new(Land.at(lake.x, lake.z, 8))
		well()
		put(hana, -70, 0)
		put(bo, 0, lake.rz + 60) -- (on the shore: some moves look for everybody who is on the lake)
		run(0.2)
		local since = t.mark()
		local took = Z.play(id, hana.p)
		check(took ~= nil and took >= 1.3, id .. ": seconds from its first sign to its blow", string.format("%.1f", took or 0))
		run(0.3)
		local list = marks(since)
		local soonest, water = math.huge, 0
		for _, d in list do
			soonest = math.min(soonest, d.time)
		end
		for _, d in t.fxTo(hana.p, "rider", since) do
			water += if d.rider.move ~= nil then 1 else 0
		end
		check(#list > 0 and soonest >= 1.2, id .. ": marked on the ground long enough to ride out of it", soonest)
		check(water > 0, id .. ": the one in the water shows it")
		-- a place to stand, near her: not inside any mark, no further than a beast runs in the time
		local at = t.rootPos(hana.p)
		local free = nil
		for r = 0, 60, 4 do
			for a = 0, 345, 15 do
				local q = V3.new(at.X + math.cos(math.rad(a)) * r, at.Y, at.Z + math.sin(math.rad(a)) * r)
				local bad = false
				for _, d in list do
					bad = bad or hit(d, q)
				end
				if not bad and not free then
					free = r
				end
			end
		end
		check(free ~= nil and free <= 40, id .. ": somewhere to go", free)
		-- she stays where she is: it lands
		run((took or 2) + 2)
		check(hum(hana).Health < 1000 and hum(hana).Health > 0, id .. ": it lands on whoever stays", hum(hana).Health)
		check(hum(bo).Health == 1000, id .. ": and not on who stands on the shore", hum(bo).Health)
	end
	-- a killing blow
	quiet()
	run(3)
	well()
	put(hana, -70, 0)
	run(0.3)
	hum(hana).Health = 3
	Z.play("lance", hana.p)
	quiet()
	run(4)
	check(hum(hana).Health > 100 and X.on(t.rootPos(hana.p)) and hana.life.alive ~= false, "a killing blow sets her back to the shore, on her feet", hum(hana).Health)

	print("4. met in the saddle")
	quiet()
	run(2)
	m.model.PrimaryPart.CFrame = t.CFrame.new(Land.at(lake.x, lake.z, 8))
	well()
	put(hana, -80, 0)
	run(0.2)
	Z.play("lance", hana.p)
	run(D.MOVES.lance.after - 0.1)
	local walking = S.HunterLive.walking or X.L.walking
	walking[hana.p].chargedAt = now() + 0.4
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new(90, 0, 0)
	run(1.2)
	check((m.exposedUntil or 0) > now() and hum(hana).Health == 1000, "her charge breaks his run: he is open, she is not hurt", hum(hana).Health)
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.zero

	print("5. two of them")
	mark = t.mark()
	m.hum.Health = m.hum.MaxHealth * 0.45
	Z.busy, Z.rest = now(), now() + 3
	run(1)
	check(Z.two == true, "from half his Health on the other one rides too")
	well()
	local crossed = false
	for _ = 1, 120 do
		run(0.1)
		well()
		for _, d in t.fxTo(hana.p, "rider", mark) do
			crossed = crossed or d.rider.move == "other"
		end
		if crossed then
			break
		end
	end
	check(crossed, "and crosses his line")

	print("6. he falls")
	X.play.take(hana.p, "rider")
	run(1)
	local had = hana.life.money
	Z.by[hana.p] = 5
	m.hum.Health = 0
	run(2)
	check(Z.state == "still" and Z.m == nil and hana.life.money > had, "he falls, and she is paid", hana.life.money - had)
	check(X.play.jobs[hana.p] == nil, "the job is done with it")
	local first = hana.life.money - had
	check(Z.ready > now() + 60, "he doesn't come back at once")
	Z.ready = 0
	put(hana, -50, 0)
	run(1.5)
	check(Z.state == "come", "later he rides again")
	run(7)
	had = hana.life.money
	Z.by[hana.p] = 5
	Z.m.hum.Health = 0
	run(2)
	check(hana.life.money > had and hana.life.money - had < first, "the second time today pays less", hana.life.money - had)
	Z.ready = 0
	put(hana, -50, 0)
	run(8)
	check(Z.state == "fight", "and a third time")
	for _, w in t.who do
		put(w, -900, 700)
	end
	run(D.alone + 2)
	check(Z.state == "still" and Z.m == nil, "left alone he goes back into the water")
	local left = 0
	for _, one in S.HunterLive.npcs.monsters do
		left += if one.kind == D.kind then 1 else 0
	end
	check(left == 0, "nothing of him stays", left)
end)
