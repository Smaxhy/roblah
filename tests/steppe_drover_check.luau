--[[
	THE EDGE AND ITS LAST BOSS (server/HunterLive/SteppeDrover, SteppeFight; Hunter/SteppeRules.DROVER, SteppeLand.EDGE).
		lune run tests/steppe_drover_check            (how hard he is: tests/drover_bout_check)
	  1. his body, his row; the rock stands, whole, with a bell on it and the way home before it
	  2. the bell calls him: his own way in; nobody is hurt while it runs
	  3. every move is told long enough, leaves somewhere to stand, hurts inside, never outside, never kills
	  4. he is guarded: one turn costs him so much and no more; no part of the fight can be jumped over
	  5. he rides: a charge from the saddle that meets him opens him; the slabs fall, one after the other, never the middle
	  6. a fall sets you back; brought down you are off the rock for a while; left alone he goes
	  7. he falls: his last blow is filmed, paid in full once a day; the rock is whole again and the bell hangs there
]]
local Rig = require("./work_rig")
local Enum = require("@lune/roblox").Enum

Rig.run("steppe_drover_check", { hunters = { { "Hana", 501, 6, "fighter" }, { "Bo", 504, 6, "tanker" } }, maxSeconds = 3000 }, function(t)
	local check, S, V3 = t.check, t.S, t.Vector3
	local hana, bo = t.who[1], t.who[2]
	local X = S.HunterLive.arcs.steppe
	local Z = X and X.drover
	check(Z ~= nil, "the Edge is there")
	if not Z then
		return
	end
	local Land, D = X.land, X.rules.DROVER
	local N = Land.EDGE
	local mid = Z.mid
	local function now(): number
		return t.h.now()
	end
	local function run(seconds: number)
		local left = seconds
		while left > 0 do
			t.wait(0.1)
			left -= 0.1
		end
	end
	local function put(w: any, dx: number, dz: number, up: number?)
		t.put(w.p, mid + V3.new(dx, up or 3, dz))
	end
	local function hum(w: any): any
		return w.p.Character:FindFirstChildOfClass("Humanoid")
	end
	local walking = S.HunterLive.walking or X.L.walking
	local function well()
		for _, w in t.who do
			local h = hum(w)
			h.MaxHealth, h.Health = 1000, 1000
			walking[w.p].invulnUntil, walking[w.p].lastMonsterHit = 0, 0
		end
	end
	local function filmed(w: any, kind: string, since: number): any
		local film = nil
		for _, d in t.fxTo(w.p, "kind", since) do
			film = if d.fx == "cine" and d.kind == kind then d else film
		end
		return film
	end

	print("1. the place and his body")
	local Hunter = t.h.sharedRoot.Hunter
	local Kit, Solids, Monsters = t.h.require(Hunter.MonsterKit), t.h.require(Hunter.MonsterSolids), t.h.require(Hunter.Monsters)
	check(Kit.has(D.kind) and Solids.has(D.kind), "his meshes and his stand-in shapes")
	check(Monsters.DEFS[D.kind] ~= nil and Monsters.DEFS[D.kind].rank == D.rank, "his row")
	for _, w in t.who do
		t.walk(w)
		check(X.board(w.p).ok, w.name .. " is on the steppe")
	end
	local why = X.menu(hana.p, "edge")
	check(why == nil, "the mod menu's row leads there", why)
	run(1.5)
	local up, solid = 0, 0
	for _, q in Z.slabs do
		up += if q.model and q.model.Parent then 1 else 0
		for _, b in if q.model then q.model:GetDescendants() else {} do
			solid += if b.Name == "EdgeSlab" and b.CanCollide then 1 else 0
		end
	end
	check(up == N.n and solid == N.n * 6, "the rock stands with all its slabs", up .. ", " .. solid)
	check(Z.staff ~= nil and Z.staff.Parent ~= nil, "a crook with a bell stands in its middle")
	local home = 0
	for _, p in Z.tile:GetDescendants() do
		home += if p.Name == "EdgeHome" then 1 else 0
	end
	check(home == 1, "and the way home before it")
	-- (what you walk on has no gap: from the rim over the rock to the far side)
	local floors = {}
	for _, p in Z.tile:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			table.insert(floors, { inv = p.CFrame:Inverse(), h = p.Size / 2, round = p.ClassName == "Part" and p.Shape == Enum.PartType.Cylinder })
		end
	end
	local function ground(x: number, z: number): boolean
		for up_ = -6, 6, 1.5 do
			for _, f in floors do
				local at = f.inv * (Land.ORIGIN + V3.new(x, up_ - 2, z))
				if f.round then
					if math.abs(at.X) < f.h.X and math.sqrt(at.Y * at.Y + at.Z * at.Z) < f.h.Y then
						return true
					end
				elseif math.abs(at.X) < f.h.X and math.abs(at.Y) < f.h.Y and math.abs(at.Z) < f.h.Z then
					return true
				end
			end
		end
		return false
	end
	local holes = {}
	for x = 2800, N.x + N.outer - 6, 3 do
		if not ground(x, N.z) then
			table.insert(holes, x)
		end
	end
	for a = 0, 355, 5 do
		for _, r in { 30, 60, N.inner - 1, N.inner + 1, N.inner + 4, 78, 90, N.outer - 3 } do
			if not ground(N.x + math.sin(math.rad(a)) * r, N.z - math.cos(math.rad(a)) * r) then
				table.insert(holes, a .. "/" .. r)
			end
		end
	end
	check(#holes == 0, "nowhere a gap to fall through, from the rim to its far side", table.concat(holes, " "))

	print("2. the bell")
	put(hana, -60, 0)
	put(bo, -70, 20)
	run(1.2)
	check(Z.state == "still", "nobody comes by himself")
	check(Z.ring(hana.p) ~= nil, "from there she can't reach it")
	put(hana, -8, 0)
	run(0.3)
	local mark = t.mark()
	check(Z.ring(hana.p) == nil and Z.state == "come", "she rings it: he comes")
	local film = filmed(hana, "worldBoss", mark)
	local Ent = t.h.require(t.h.sharedRoot.Games.BitLeveling.BossEntrances)
	check(film ~= nil and film.hold == D.scene and Ent.islands[film.island] == "drover" and Ent.list.drover ~= nil, "with a way in of his own")
	well()
	run(D.scene - 1)
	check(hum(hana).Health == 1000, "nobody is hurt while it runs")
	run(1.8)
	check(Z.state == "fight" and Z.staff == nil, "then it begins, and the crook is in his hand")
	local m = Z.m
	local full = m.hum.MaxHealth
	check(full > 1000 and m.model:GetAttribute("BossName") == D.name, "his Health is by how many came", full)

	print("3. his moves")
	local function quiet()
		Z.busy, Z.rest = now() + 1e6, now() + 1e6
	end
	local function seat(dx: number, dz: number)
		m.model.PrimaryPart.CFrame = t.CFrame.new(mid + V3.new(dx, 8, dz))
	end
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
		return Z.F.inside(d.shape, V3.new(d.at[1], d.at[2], d.at[3]), { radius = d.radius, inner = d.inner, length = d.length, width = d.width, angle = d.angle, dir = d.dir and V3.new(d.dir[1], 0, d.dir[3]) }, pos)
	end
	for _, id in { "sweep", "bell", "herd", "ropes", "drive", "round", "over" } do
		local o = D.MOVES[id]
		quiet()
		run(3)
		seat(0, 0)
		well()
		local where = if id == "round" then { -94, 0 } elseif id == "over" then { -2, -30 } else { -27, 0 }
		put(hana, where[1], where[2])
		put(bo, -N.outer - 130, 0) -- (back on the land)
		run(0.2)
		local since = t.mark()
		local took = Z.play(id, hana.p)
		check(took ~= nil and took >= 1.3, id .. ": seconds from its first sign to its end", string.format("%.1f", took or 0))
		run(0.1)
		local list = marks(since)
		local soonest, seen = math.huge, 0
		for _, d in list do
			soonest = math.min(soonest, d.time)
		end
		for _, d in t.fxTo(hana.p, "drover", since) do
			seen += if d.drover.move == id then 1 else 0
		end
		check(#list > 0 and soonest >= 1.25, id .. ": marked on the ground long enough to get out of it", soonest)
		check(seen > 0, id .. ": and seen coming")
		-- somewhere on the firm middle (she may run 24 a second)
		local at = V3.new(if id == "over" then mid.X - 2 else mid.X - 27, mid.Y, if id == "over" then mid.Z - 30 else mid.Z)
		local free = nil
		for r = 0, 60, 3 do
			for a = 0, 345, 15 do
				local q = V3.new(at.X + math.cos(math.rad(a)) * r, at.Y, at.Z + math.sin(math.rad(a)) * r)
				local bad = Z.F.flat(q, mid) > N.inner - 2
				for _, d in list do
					bad = bad or hit(d, q)
				end
				if not bad and not free then
					free = r
				end
			end
		end
		check(free ~= nil and free <= 24 * (soonest - 0.3), id .. ": somewhere to go in that time", free)
		run((took or 2) + 2)
		if id ~= "over" then
			check(hum(hana).Health < 1000 and hum(hana).Health > 500, id .. ": it lands on whoever stays, and takes no more than a good part of them", hum(hana).Health)
		else
			check(hum(hana).Health > 500, id .. ": it takes no more than a good part of them", hum(hana).Health)
		end
		check(hum(bo).Health == 1000, id .. ": and not on who stands on the land", hum(bo).Health)
	end

	print("4. he is guarded")
	quiet()
	run(2)
	put(bo, -60, 30)
	Z.left = full * D.most
	m.hum.Health = full
	local a1 = m.guard(m, full * 10, false, hana.life)
	local a2 = m.guard(m, full * 10, false, hana.life)
	check(math.abs(a1 - full * D.most) < full * 0.001 and a2 <= full * 1e-4, "one turn of his costs him no more than its share", string.format("%.3f, %.3f", a1 / full, a2 / full))
	seat(0, 0)
	put(hana, -30, 0)
	run(0.1)
	Z.play("sweep", hana.p)
	quiet()
	check(m.guard(m, full, false, hana.life) > full * D.most * 0.9, "his next move opens him again")
	Z.left = full * 5
	m.hum.Health = full * (D.parts[1] + 0.01)
	check(m.guard(m, full, false, hana.life) <= full * 0.0101, "and no part of the fight can be jumped over")
	run(2)

	print("5. he rides")
	mark = t.mark()
	m.hum.Health = full * D.parts[1]
	run(0.3)
	check(Z.state == "turn" and Z.part == 2, "two thirds left: he changes")
	film = filmed(hana, "bossPhase", mark)
	check(film ~= nil and film.monster == D.kind and film.phase == 2 and film.of == 3, "everybody sees it")
	check(Ent.phaseWay(D.kind, 2, 3) == "team" and Ent.phaseWay(D.kind, 3, 3) == "breaks", "in a way of his own")
	well()
	check(m.guard(m, full, false, hana.life) == 0, "nobody strikes him while he changes")
	run(D.turn + 0.3)
	check(Z.state == "fight" and hum(hana).Health == 1000, "and nobody was hurt")
	quiet()
	run(0.5)
	seat(20, 0)
	well()
	put(hana, -50, 0)
	run(0.2)
	Z.play("drive", hana.p)
	run(D.MOVES.drive.after - 0.1)
	walking[hana.p].chargedAt = now() + 0.4
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new(90, 0, 0)
	run(1)
	check((m.exposedUntil or 0) > now() and hum(hana).Health == 1000, "her charge stops all three horses: he is open, she is not hurt", hum(hana).Health)
	check(m.guard(m, full, false, hana.life) > full * D.most * 1.2, "and costs him more")
	hana.p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.zero
	m.hum.Health = full * D.parts[2]
	Z.busy = now()
	run(0.3)
	check(Z.part == 3 and Z.state == "turn", "a third left: he changes again")
	run(D.turn + 0.2)
	local fell, cracked = 0, 0
	for _ = 1, 80 do
		quiet()
		well()
		run(0.1)
		fell, cracked = 0, 0
		for _, q in Z.slabs do
			fell += if q.state == "down" then 1 else 0
			cracked += if q.state == "crack" then 1 else 0
		end
		if fell > 0 and cracked == 0 and fell == D.fall.first then
			break
		end
	end
	check(fell == D.fall.first and N.n - fell >= 4, "slab after slab falls, and as many stay", fell)
	local through = 0
	for _, q in Z.slabs do
		for _, b in q.model:GetDescendants() do
			through += if b.Name == "EdgeSlab" and (b.CanCollide == (q.state == "down")) then 1 else 0
		end
	end
	check(through == 0, "what fell carries nobody, what stands does")

	print("6. you fall")
	quiet()
	run(2)
	well()
	put(hana, 0, -95, -300)
	run(0.4)
	local at = t.rootPos(hana.p)
	check(Z.F.flat(at, mid) < N.inner and at.Y > mid.Y and hum(hana).Health > 850, "a fall sets her back on the middle, a little sore", string.format("%.0f from the middle, %d", Z.F.flat(at, mid), hum(hana).Health))
	hum(hana).Health = 3
	local ok = m.onLethal(m, hana.p, hum(hana))
	run(0.3)
	at = t.rootPos(hana.p)
	check(ok and hum(hana).Health > 100 and Z.F.flat(at, mid) > N.outer and hana.life.alive ~= false, "brought down she is off the rock, on her feet", Z.F.flat(at, mid))
	check((Z.out[hana.p] or 0) > now() + 5, "and can't go back at once", (Z.out[hana.p] or 0) - now())
	put(hana, -20, 10)
	run(0.2)
	check(m.guard(m, full, false, hana.life) == 0, "whoever goes back too soon does nothing to him")
	local card: any = { title = "", mine = {} }
	Z.view(hana.p, card, hana.p.Character.HumanoidRootPart)
	check(string.find(card.objective or "", "Back in") ~= nil, "the card says how long", card.objective)
	Z.out[hana.p] = nil

	print("7. he falls")
	put(hana, -30, 0)
	put(bo, -40, 20)
	run(0.3)
	mark = t.mark()
	local had = hana.life.money
	Z.by = { [hana.p] = 5 }
	m.felledBy = hana.p
	m.hum.Health = 0
	run(0.5)
	film = filmed(bo, "lastBlow", mark)
	check(film ~= nil and film.killer == hana.p.UserId and film.monster == D.kind, "his last blow, for everybody there")
	run(D.last + 1)
	local first = hana.life.money - had
	check(Z.state == "still" and Z.m == nil and first > 0, "she is paid", first)
	up = 0
	for _, q in Z.slabs do
		up += if q.state == nil then 1 else 0
	end
	check(up == N.n and Z.staff ~= nil, "the rock is whole again, the bell hangs in its middle")
	put(hana, -8, 0)
	run(0.2)
	check(Z.ring(hana.p) ~= nil, "but it is silent for a while", Z.ring(hana.p))
	Z.ready = 0
	check(Z.ring(hana.p) == nil, "later it calls him again")
	mark = t.mark()
	run(D.scene + 1)
	had = hana.life.money
	Z.by = { [hana.p] = 5 }
	Z.m.hum.Health = 0
	run(D.last + 1.5)
	check(hana.life.money > had and hana.life.money - had < first, "the second time today pays less", hana.life.money - had)
	Z.ready = 0
	put(hana, -8, 0)
	run(0.2)
	Z.ring(hana.p)
	run(D.scene + 1)
	check(Z.state == "fight", "and a third time")
	for _, w in t.who do
		t.put(w.p, Land.at(2300, 300, 4))
	end
	run(D.alone + 1.5)
	check(Z.state == "still" and Z.m == nil and Z.staff ~= nil, "left alone he goes, and the bell hangs there again")
	local left = 0
	for _, one in S.HunterLive.npcs.monsters do
		left += if one.kind == D.kind then 1 else 0
	end
	check(left == 0, "nothing of him stays", left)
end)
