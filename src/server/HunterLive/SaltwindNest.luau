--[[
	SALTWIND, THE HOLLOW MOUNTAIN (BitLeveling, server): what the swarm has built. The Glass Gate, the six
	halls under the mountain, and the mountain's own rocks and rim. SaltwindIsland says where the ground
	is; this dresses it. Also the swarm's own pieces, which its other places use too:

		Nest.comb(B, at, turn, n, lit)     hexagonal wax tubes stacked against a wall
		Nest.spire(B, at, h, lean)         a spire of green glass
		Nest.clutch(B, at, n)              eggs in a heap with a resin foot
		Nest.PEAK, Nest.X, Nest.Z          the mountain's middle; the nest's own (its halls count from it)
		Nest.build(B, ctx, rooms)
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash

local Nest: any = { X = 70, Z = -230, PEAK = { x = 160, z = -560 } }
local X, Z, PEAK = Nest.X, Nest.Z, Nest.PEAK
local GLASS, RESIN, WAX = C(150, 236, 214), C(226, 158, 58), C(196, 142, 70)
local DARKROCK = C(92, 86, 92)

local function around(r: number, turn: number): (number, number)
	return PEAK.x + math.sin(turn) * r, PEAK.z + math.cos(turn) * r
end

-- ── what the swarm builds ─────────────────────────────────────────────────────
-- a comb: hexagonal wax tubes stacked against a wall, a few of them lit
local function comb(B: any, at: Vector3, turn: number, n: number, lit: boolean?)
	local cf = CFrame.new(at) * A(0, turn, 0)
	if B.close(at, 22) then
		-- (walked past: real cells, six sides, a rim and a mouth, big enough to crawl into; fewer of them,
		-- the same wall. The lit ones glow from inside)
		for k = 0, math.ceil(n * 0.5) - 1 do
			local row, col = math.floor(k / 3), k % 3
			local glow = lit and k % 4 == 1
			B.put("Comb", cf:PointToWorldSpace(V((col - 1) * 8 + (row % 2) * 4, 3 + row * 7, 0)), V(6 + hash(k, at.X) * 3.6, 9, 7.9), if glow then RESIN else WAX:Lerp(Color3.new(0, 0, 0), hash(k, at.Z) * 0.22), if glow then M.Neon else M.SmoothPlastic, k < 6, A(0, turn + pi / 2, 0), { role = "hive_cell" })
		end
		return
	end
	for k = 0, n - 1 do
		local row, col = math.floor(k / 3), k % 3
		local p = cf:PointToWorldSpace(V((col - 1) * 6.4 + (row % 2) * 3.2, 3.2 + row * 5.6, 0))
		local glow = lit and k % 4 == 1
		local q = B.put("Comb", p, V(5 + hash(k, at.X) * 3, 6, 6), WAX:Lerp(Color3.new(0, 0, 0), hash(k, at.Z) * 0.22), M.SmoothPlastic, k < 6, CFrame.Angles(0, turn + pi / 2, 0) * A(pi / 6, 0, 0))
		q.Name = "Comb"
		if glow then
			B.put("Honey", p + V(0, 0, 0), V(5.6 + hash(k, at.X) * 3, 3.8, 3.8), RESIN, M.Neon, false, CFrame.Angles(0, turn + pi / 2, 0) * A(pi / 6, 0, 0))
		end
	end
end
-- a spire of green glass the swarm has spat up
local function spire(B: any, at: Vector3, h: number, lean: number)
	local t = hash(at.X, at.Z) * 6
	local w = h * 0.16
	if B.close(at) then
		-- (walked past: two clusters of real crystals, the great one leaning over the small)
		B.put("GlassSpire", at + V(0, h * 0.42, 0), V(w * 1.5, h * 0.92, w * 1.4), GLASS:Lerp(C(40, 90, 96), 0.2), M.Glass, true, A(lean * 0.6, t, lean * 0.4), { clear = 0.1, shadow = true, role = "crystal_shard" })
		if h > 27 then
			B.put("GlassFoot", at + V(w * 0.9, h * 0.14, w * 0.4), V(w, h * 0.4, w), GLASS, M.Glass, false, A(-0.24, t + 1, 0.3), { clear = 0.15, role = "crystal_shard" })
		end
		return
	end
	B.put("GlassSpire", at + V(0, h * 0.3, 0), V(w, h * 0.7, w * 0.9), GLASS:Lerp(C(40, 90, 96), 0.35), M.Glass, true, A(lean, t, lean * 0.6), { clear = 0.12, shadow = true })
	B.put("GlassTip", (CFrame.new(at + V(0, h * 0.3, 0)) * A(lean, t, lean * 0.6)):PointToWorldSpace(V(0, h * 0.44, 0)), V(w * 0.6, h * 0.62, w * 0.54), GLASS, M.Glass, false, A(lean * 1.5, t + 0.6, lean), { clear = 0.2 })
	B.put("GlassFoot", at + V(w * 0.7, h * 0.12, w * 0.3), V(w * 0.6, h * 0.34, w * 0.6), GLASS:Lerp(C(40, 90, 96), 0.2), M.Glass, false, A(-0.3, t + 1, 0.34), { clear = 0.15 })
end
-- eggs in a heap with a resin foot (scenery: the ones that must burn are the operation's)
local function clutch(B: any, at: Vector3, n: number)
	local near = B.close(at, 8)
	B.put("Resin", at + V(0, 0.5, 0), V(9, 1.4, 8), RESIN:Lerp(C(90, 60, 30), 0.4), M.Glass, false, A(0, hash(at.X, at.Z) * 3, 0))
	for k = 1, n do
		local a = k / n * pi * 2 + hash(at.Z, at.X)
		local w = 3 + hash(k, at.X) * 2
		B.put("Egg", at + V(math.cos(a) * 2.6, w * 0.6, math.sin(a) * 2.4), V(w, w * 1.3, w), C(226, 232, 176), M.Glass, false, A(0.2 * math.cos(a), a, 0.2), { shape = Enum.PartType.Ball, clear = 0.1, role = if near then "egg_sac" else nil })
	end
end
Nest.comb, Nest.spire, Nest.clutch = comb, spire, clutch
Nest.GLASS, Nest.RESIN, Nest.WAX = GLASS, RESIN, WAX

-- THE FACE between the hive cliffs and the mountain: a wall of rock and comb over the gorge's head,
-- and the way into the nest behind it. It comes down in one piece of the arc (Nest.fall)
Nest.face = { x = -154, z = -352, y = 34, w = 124, h = 92 }
local function hiveFace(B: any)
	B.group("HiveFace")
	local f = Nest.face
	local rock, honey = C(178, 132, 82), C(206, 150, 74)
	for row = 0, 4 do
		for col = -2, 2 do
			local n = hash(row, col, 91)
			local w = f.w / 5
			B.put("FaceRock", V(f.x + col * w + (row % 2) * 6 - 3, f.y + 6 + row * 19 + n * 5, f.z - 6 + n * 9), V(w + 7, 25, 22 + n * 12), rock:Lerp(C(110, 78, 50), n * 0.4), M.Sandstone, true, A((n - 0.5) * 0.16, (n - 0.5) * 0.5, (n - 0.5) * 0.12), { shadow = true })
		end
	end
	for k = 0, 11 do
		local col, row = k % 4, math.floor(k / 4)
		local p = V(f.x - 38 + col * 25 + (row % 2) * 12, f.y + 26 + row * 24, f.z + 12)
		for q = 0, 1 do
			B.put("FaceComb", p, V(20, 9, 17), honey:Lerp(C(120, 82, 44), hash(k, 5) * 0.4), M.SmoothPlastic, false, A(0, 0, q * pi / 3 + pi / 6))
		end
		B.put("FaceMouth", p + V(0, 0, 8), V(9, 9, 2), if k % 3 == 0 then C(255, 190, 90) else C(64, 42, 30), if k % 3 == 0 then M.Neon else M.SmoothPlastic, false, A(0, 0, pi / 4))
	end
	for k = -1, 1, 2 do
		B.put("FaceAnchor", V(f.x + k * 44, f.y + 60, f.z + 16), V(4, 104, 4), RESIN:Lerp(C(90, 50, 30), 0.3), M.SmoothPlastic, false, A(0, 0, k * 0.36))
	end
end

function Nest.build(B: any, ctx: any, rooms: any)
	local land = ctx.land
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	-- ── the Glass Gate: the mouth of the nest ──
	B.group("GlassGate")
	local gz = -170
	while gz > -260 and not land.roofed(138, gz) do
		gz -= 4
	end
	Nest.gateZ = gz
	for _, s in { -1, 1 } do
		for k = 1, 5 do
			spire(B, V(138 + s * (18 + k * 12), 56, gz + 34 - k * 3 + (k % 2) * 12), 74 - k * 9, 0.13 * s)
		end
		comb(B, V(138 + s * 17, 58, gz + 5), if s == 1 then 0.5 else -0.5, 12, true)
	end
	for k = 0, 8 do
		local a = pi * k / 8
		local foot = k % 8 == 0
		B.put(if foot then "GateFoot" else "GateRib", V(138 + math.cos(a) * 18, (if foot then 54.5 else 60) + math.sin(a) * 23, gz + 7), V(8, if foot then 20 else 10, 10), RESIN:Lerp(C(110, 70, 34), 0.35), M.SmoothPlastic, false, A(0, 0, a))
		if not foot then
			B.put("GateTooth", V(138 + math.cos(a) * 13.4, 60 + math.sin(a) * 17.6, gz + 9), V(6.4, 2.6, 2.6), C(170, 255, 226), M.Neon, false, A(0, 0, a))
		end
	end
	for k = 1, 5 do
		clutch(B, on(142 + (k - 3) * 22, -96 + (k % 2) * 9), 4)
	end

	-- ── inside: six halls ──
	B.group("Nest")
	local function roofed(x: number, z: number): boolean
		return land.roofed(x + X, z + Z)
	end
	local function floorAt(x: number, z: number): number
		return land.floor(x + X, z + Z)
	end
	local function ledge(x: number, z: number): number
		return land.ledge(x + X, z + Z)
	end
	local function ceiling(x: number, z: number): number?
		return land.ceiling(x + X, z + Z)
	end
	-- (the halls' own measure: from the nest's middle)
	local function under(x: number, z: number, up: number?): Vector3
		return V(x + X, floorAt(x, z) + (up or 0), z + Z)
	end
	local nestLamp = C(255, 190, 96)
	for k = 1, 10 do
		local a = k / 10 * pi * 2
		local x, z = 6 + math.cos(a) * 58, -176 + math.sin(a) * 47
		if roofed(x, z) and math.abs(x - 20) > 14 then
			if k % 2 == 0 then
				comb(B, under(x, z), -a + pi / 2, 9, true)
			else
				clutch(B, under(x * 0.9, z), 5)
			end
		end
	end
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.2
		local x, z = -66 + math.cos(a) * 48, -330 + math.sin(a) * 68
		if roofed(x, z) then
			comb(B, under(x, z), -a + pi / 2, if k % 2 == 0 then 15 else 9, true)
		end
	end
	for k = 1, 16 do
		local a = k / 16 * pi * 2
		local x, z = 118 + math.cos(a) * 104, -340 + math.sin(a) * 96
		if roofed(x, z) and floorAt(x, z) < 14 then
			if k % 4 == 0 then
				-- (the great columns that hold the mountain up)
				B.put("HallColumn", under(x, z, 34), V(18, 72, 18), WAX:Lerp(C(110, 76, 44), 0.3), M.SmoothPlastic, true, A(0, a, 0.05), { role = "root_column" })
				B.put("HallVein", under(x, z, 34), V(4, 70, 18.6), RESIN, M.Neon, false, A(0, a, 0.05))
			elseif k % 2 == 0 then
				comb(B, under(x, z), -a + pi / 2, 15, true)
			else
				clutch(B, under(118 + math.cos(a) * 88, -340 + math.sin(a) * 80), 5)
			end
		end
	end
	for k, p in { { 6, -176, 24 }, { -66, -330, 26 }, { 118, -268, 40 }, { 60, -350, 40 }, { 176, -350, 40 }, { 118, -410, 40 }, { 68, -38, 22 }, { -72, -500, 50 }, { -70, -426, 15 }, { 30, -562, 26 }, { 126, -560, 28 }, { -166, -210, 15 }, { -10, -642, 13 } } do
		if roofed(p[1], p[2]) and ledge(p[1], p[2]) > 0 then
			local l = B.put("AmberLamp", under(p[1], p[2], p[3]), V(4.4, 6.4, 4.4), nestLamp, M.Neon, false, A(0.3, k, 0.2))
			local roof = (ceiling(p[1], p[2]) or 60) + 1.5
			local foot = floorAt(p[1], p[2]) + p[3] + 2
			B.put("AmberCord", V(p[1] + X, (roof + foot) / 2, p[2] + Z), V(0.6, math.max(4, roof - foot), 0.6), C(120, 84, 48), M.Fabric)
			B.lamp(l, nestLamp, if p[3] > 30 then 60 else 54, 2.4)
		end
	end
	-- the chambers' bones: ribs of old wax to the vault, eggs walled in between them, steps round the foot
	local roomOf = {}
	for _, r in rooms do
		roomOf[r.id] = r
	end
	local function eggWall(cols: number, rowsUp: number, big: number): (Vector3, number, number, number) -> ()
		return function(at: Vector3, turn: number, k: number, _a: number)
			local cf = CFrame.new(at) * A(0, turn, 0)
			local w, h = cols * big * 1.15 + 3, rowsUp * big * 1.2 + 3
			B.put("EggBed", cf:PointToWorldSpace(V(0, h / 2 - 1, -1.5)), V(w, h + 2, 5), WAX:Lerp(C(84, 54, 34), 0.5 + (k % 2) * 0.12), M.SmoothPlastic, true, A(0, turn, 0))
			for i = 0, cols - 1 do
				for j = 0, rowsUp - 1 do
					local n = hash(i + k * 3, j, 5)
					if n > 0.16 then
						local lit = n > 0.8
						B.put("Egg", cf:PointToWorldSpace(V((i - (cols - 1) / 2) * big * 1.15 + (j % 2) * big * 0.3, big * 0.62 + j * big * 1.2, 1.4)), V(big, big, big) * (0.82 + n * 0.22), if lit then C(255, 206, 120) else C(214, 222, 164):Lerp(C(176, 150, 96), n * 0.5), if lit then M.Neon else M.SmoothPlastic, false, nil, { shape = Enum.PartType.Ball })
					end
				end
			end
		end
	end
	local BONE = C(150, 108, 66)
	Props.vault(B, land, roomOf.hall, { ribs = 10, turn = 0.2, color = BONE, vein = RESIN, thick = 9, steps = { { 0.86, 2.4, 13 }, { 0.95, 5.6, 15 } }, stepColor = C(120, 82, 52), mat = M.SmoothPlastic, bay = eggWall(4, 3, 7.4) })
	Props.vault(B, land, roomOf.nursery, { ribs = 7, turn = 0.5, color = BONE, vein = RESIN, thick = 5.5, steps = { { 0.93, 2.4, 12 } }, stepColor = C(128, 90, 58), mat = M.SmoothPlastic, bay = eggWall(3, 3, 5.4) })
	Props.vault(B, land, roomOf.comb, { ribs = 7, turn = 0.1, color = BONE:Lerp(WAX, 0.4), thick = 6, steps = { { 0.94, 2.4, 11 } }, stepColor = C(134, 96, 60), mat = M.SmoothPlastic })
	Props.vault(B, land, roomOf.mouth, { ribs = 8, turn = 0.3, color = C(74, 116, 112), vein = GLASS, thick = 5, mat = M.SmoothPlastic })
	Props.vault(B, land, roomOf.well, { ribs = 8, turn = 0.2, color = BONE, vein = RESIN, thick = 6.5, steps = { { 0.9, 3, 13 } }, stepColor = C(122, 84, 52), mat = M.SmoothPlastic })
	Props.vault(B, land, roomOf.lake, { ribs = 9, turn = 0.35, color = C(176, 122, 62), vein = C(255, 196, 92), thick = 6, mat = M.SmoothPlastic })
	Props.tunnels(B, land, { every = 42, color = BONE:Lerp(C(70, 46, 34), 0.4), vein = RESIN, mat = M.SmoothPlastic })
	-- THE GULLET, behind the Glass Gate: green teeth from the floor and the roof, and nothing lit but them
	do
		local h = roomOf.mouth
		for k = 0, 13 do
			local a = k / 14 * pi * 2 + 0.2
			local r = 0.74 + (k % 3) * 0.07
			local x, z = h.x + math.cos(a) * h.rx * r, h.z + math.sin(a) * h.rz * r
			local open = land.roofed(x, z)
			for _, p in land.paths do
				open = open and not (p.cave and Land.onPath(p, x, z) < p.w / 2 + 5)
			end
			if open then
				spire(B, V(x, h.floor, z), 17 + (k % 4) * 5, 0.12)
				local roof = (land.ceiling(x, z) or h.floor + 24) + 1
				local long = 9 + (k * 5) % 9
				B.put("GlassFang", V(x, roof - long / 2, z), V(3.4, long, 3), GLASS:Lerp(C(40, 90, 96), 0.2), M.Glass, false, A(0.1 * math.cos(a * 3), a, 0.1 * math.sin(a * 5)), { clear = 0.12 })
				if k % 3 == 0 then
					B.put("FangLight", V(x, roof - long - 0.4, z), V(1.7, 1.7, 1.7), C(170, 255, 226), M.Neon, false, nil, { shape = Enum.PartType.Ball })
				end
			end
		end
	end
	-- THE WELL: cells all the way up a shaft seventy studs tall, and honey falling down the middle of it
	do
		local h = roomOf.well
		local h0 = h.floor
		for tier = 0, 3 do
			local n = 9
			for k = 0, n - 1 do
				local a = (k + (tier % 2) * 0.5) / n * pi * 2 + 0.3
				local y = h0 + 15 + tier * 13
				-- (out from the middle to the rock at that height; the cell sits square on its face)
				local function rock(px: number, pz: number): boolean
					return not land.roofed(px, pz) or (land.ceiling(px, pz) or 0) < y + 5
				end
				local r = 0.4
				while r < 1.3 and not rock(h.x + math.cos(a) * h.rx * r, h.z + math.sin(a) * h.rz * r) do
					r += 0.02
				end
				local x, z = h.x + math.cos(a) * h.rx * r, h.z + math.sin(a) * h.rz * r
				local clear = r > 0.55 and r < 1.3
				for _, p in land.paths do
					local d, py = Land.onPath(p, x, z)
					clear = clear and not (p.cave and d < p.w / 2 + 6 and y < py + 26)
				end
				if clear then
					local turn = if rock(x - math.cos(a) * 5, z) then (if math.sin(a) > 0 then pi else 0) else (if math.cos(a) > 0 then -pi / 2 else pi / 2)
					local face = V(math.sin(turn), 0, math.cos(turn))
					B.put("WellCell", V(x, y, z), V(16, 11, 7), WAX:Lerp(C(96, 62, 36), 0.2 + hash(k, tier) * 0.35), M.SmoothPlastic, false, A(0, turn, 0))
					B.put("WellMouth", V(x, y, z) + face * 3.2, V(10.6, 7, 1.4), if (k + tier) % 3 == 0 then C(255, 190, 90) else C(66, 42, 30), if (k + tier) % 3 == 0 then M.Neon else M.SmoothPlastic, false, A(0, turn, 0))
				end
			end
		end
		local roof = (land.ceiling(h.x, h.z) or h0 + 70) + 2
		B.drum("HoneyFall", V(h.x, (roof + h0) / 2, h.z), 5.4, roof - h0, C(255, 186, 78), M.Neon, false, { clear = 0.12 })
		B.drum("HoneyFall", V(h.x, (roof + h0) / 2, h.z), 8.6, roof - h0, C(255, 206, 120), M.Glass, false, { clear = 0.5 })
		B.drum("HoneyPool", V(h.x, h0 + 0.35, h.z), 34, 0.7, C(236, 160, 56), M.Glass, false, { clear = 0.06 })
		B.drum("HoneyPool", V(h.x, h0 + 0.5, h.z), 17, 0.6, C(255, 206, 110), M.Neon, false)
		for k = 0, 9 do
			local a = k / 10 * pi * 2
			B.put("PoolRim", V(h.x + math.cos(a) * 18, h0 + 1, h.z + math.sin(a) * 18), V(12.4, 3 + (k % 3) * 0.7, 3.6), WAX:Lerp(C(96, 62, 36), 0.25 + (k % 2) * 0.12), M.SmoothPlastic, true, A(0, pi / 2 - a, 0))
		end
	end
	-- THE HONEY LAKE: the way crosses it on a causeway; amber on both sides, islands of wax, and what
	-- hangs from the roof drips into it
	do
		local h = roomOf.lake
		local h0 = h.floor
		for i = -5, 5 do
			for k = -4, 4 do
				local x, z = h.x + i * 17 + (k % 2) * 8.5, h.z + k * 14.8
				local q = ((x - h.x) / h.rx) ^ 2 + ((z - h.z) / h.rz) ^ 2
				local free = q < 0.9 and land.roofed(x, z) and math.abs(land.floor(x, z) - h0) < 0.6
				for e = 0, 3 do
					local ex, ez = x + (e % 2 * 2 - 1) * 8, z + (math.floor(e / 2) * 2 - 1) * 5
					free = free and land.roofed(ex, ez) and math.abs(land.floor(ex, ez) - h0) < 0.6
				end
				for _, p in land.paths do
					free = free and not (p.cave and Land.onPath(p, x, z) < p.w / 2 + 6)
				end
				if free then
					local n = hash(i, k, 77)
					for t = 0, 1 do
						B.put("HoneyLake", V(x, h0 + 0.24 + t * 0.03, z), V(17.4, 0.4, 10), C(240, 164, 58):Lerp(C(255, 204, 112), n * 0.6), M.Glass, false, A(0, t * pi / 3 + pi / 6, 0), { clear = 0.04 })
					end
					if n > 0.72 then
						B.drum("HoneyGlow", V(x, h0 + 0.42, z), 7.6, 0.3, C(255, 212, 124), M.Neon, false)
					elseif n < 0.24 then
						B.drum("WaxIsle", V(x, h0 + 1.1, z), 9 + n * 14, 2.6, WAX:Lerp(C(236, 200, 130), 0.3), M.SmoothPlastic, true)
						B.drum("WaxIsle", V(x, h0 + 2.8, z), 5 + n * 9, 1.6, WAX:Lerp(C(236, 200, 130), 0.5), M.SmoothPlastic, true)
					end
					if hash(k, i, 78) > 0.55 then
						local roof = (land.ceiling(x, z) or h0 + 30) + 1
						local long = 6 + hash(i, k, 79) * 13
						B.put("HoneyDrip", V(x, roof - long / 2, z), V(2.4, long, 2.2), C(222, 146, 50), M.Glass, false, A(0, n * 6, 0), { clear = 0.06 })
						B.put("HoneyDrop", V(x, roof - long - 0.8, z), V(2.2, 2.2, 2.2), C(255, 214, 120), M.Neon, false, nil, { shape = Enum.PartType.Ball })
					end
				end
			end
		end
	end
	-- the hall's floor: comb underfoot in patches, ridges of resin running in to her seat, and low
	-- broken walls of cells to fight round (low enough to jump; her own legs step over them)
	do
		local h = roomOf.hall
		local seatX, seatZ = X + 150, Z - 372
		local function clearOf(x: number, z: number, m: number): boolean
			if not land.roofed(x, z) or math.abs(land.floor(x, z) - h.floor) > 0.6 or (x - seatX) ^ 2 + (z - seatZ) ^ 2 < 36 ^ 2 then
				return false
			end
			for _, p in land.paths do
				if p.cave and Land.onPath(p, x, z) < p.w / 2 + m then
					return false
				end
			end
			return ((x - h.x) / h.rx) ^ 2 + ((z - h.z) / h.rz) ^ 2 < 0.8 ^ 2
		end
		-- (hexagons on a true comb grid: three crossed slabs would be three parts each, one turned square
		-- in two sizes reads the same from standing height)
		for i = -6, 6 do
			for k = -6, 6 do
				local x, z = h.x + i * 15.6 + (k % 2) * 7.8, h.z + k * 13.5
				local n = hash(i, k, 41)
				if n > 0.3 and Land.roll(x, z, 70, 43) > 0.34 and clearOf(x, z, -99) then
					local tint = C(214, 156, 84):Lerp(C(120, 80, 48), n)
					for q = 0, 1 do
						B.put("HallCell", V(x, h.floor + 0.05 + q * 0.03, z), V(12.6, 0.3, 7.3), tint, M.SmoothPlastic, false, A(0, q * pi / 3 + pi / 6, 0))
					end
					if n > 0.86 then
						B.drum("HoneyCell", V(x, h.floor + 0.12, z), 6.6, 0.34, C(255, 190, 90), M.Neon, false)
					end
				end
			end
		end
		for k = 0, 8 do
			local a = k / 9 * pi * 2 + 0.2
			local px, pz = seatX + math.cos(a) * 38, seatZ + math.sin(a) * 38
			for i = 1, 5 do
				local b = a + math.sin(i * 1.3 + k) * 0.34
				local qx, qz = px + math.cos(b) * 19, pz + math.sin(b) * 19
				local cx, cz = (px + qx) / 2, (pz + qz) / 2
				if clearOf(cx, cz, -30) and clearOf(qx, qz, -30) then
					local tall = 1.7 - i * 0.2
					B.put("ResinRidge", V(cx, h.floor + tall / 2 - 0.2, cz), V(3.6 - i * 0.4, tall, 21), RESIN:Lerp(C(96, 58, 36), 0.45 + (i % 2) * 0.12), M.SmoothPlastic, false, A(0, math.atan2(qx - px, qz - pz), 0))
				end
				px, pz = qx, qz
			end
		end
		for k = 0, 8 do
			local a = k / 9 * pi * 2 + 0.5
			local r = 58 + (k % 3) * 12
			local x, z = h.x - 8 + math.cos(a) * r, h.z + 8 + math.sin(a) * r
			if clearOf(x, z, 10) then
				local turn = math.atan2(math.cos(a), math.sin(a)) + (hash(k, 5) - 0.5) * 0.7
				local cf = CFrame.new(x, h.floor, z) * A(0, turn, 0)
				for i = -1, 1 do
					local tall = 4.4 - math.abs(i) * 1.1 - hash(i, k) * 0.8
					B.put("CellWall", cf:PointToWorldSpace(V(i * 5.8, tall / 2 - 0.4, math.abs(i) * 1.2)), V(6.4, tall + 0.8, 4.4), WAX:Lerp(C(96, 62, 40), 0.35 + hash(k, i, 3) * 0.3), M.SmoothPlastic, true, A(0, turn - i * 0.22, 0))
					B.put("CellMouth", cf:PointToWorldSpace(V(i * 5.8, tall * 0.5, math.abs(i) * 1.2 - 2.1)), V(3, tall * 0.5, 0.6), if (k + i) % 3 == 0 then C(255, 190, 90) else C(70, 44, 32), if (k + i) % 3 == 0 then M.Neon else M.SmoothPlastic, false, A(0, turn - i * 0.22, 0))
				end
			end
		end
	end
	-- what everybody walks towards: the amber heart over her seat, held in glass claws, and the
	-- daylight that falls on it through the crater
	do
		local seat = under(150, -372)
		local heart = B.put("QueenHeart", seat + V(0, 45, -4), V(17, 21, 17), C(255, 178, 70), M.Neon, false, A(0.2, 0.6, 0.3))
		B.put("QueenHeart", seat + V(0, 45, -4), V(20, 17, 20), C(255, 210, 130), M.Glass, false, A(0.5, 0.1, 0.8), { clear = 0.45 })
		B.lamp(heart, C(255, 190, 96), 60, 3.4)
		for k = 0, 4 do
			local a = k / 5 * pi * 2 + 0.3
			local d = V(math.cos(a), 0, math.sin(a))
			local p0, p1, p2 = seat + V(0, -1, -4) + d * 27, seat + V(0, 32, -4) + d * 23, seat + V(0, 58, -4) + d * 11
			for i, s in { { p0, p1, 6 }, { p1, p2, 4 } } do
				B.put("HeartClaw", (s[1] + s[2]) / 2, V(s[3], s[3] * 0.8, (s[2] - s[1]).Magnitude + 2), GLASS:Lerp(C(40, 90, 96), 0.42 - i * 0.14), M.Glass, i == 1, CFrame.lookAt(Vector3.zero, s[2] - s[1]), { clear = 0.08 })
			end
			-- (and the cords it feeds through, up into the vault)
			local up = seat + V(0, 54, -4)
			local out = seat + V(d.X * 34, 84, d.Z * 34 - 4)
			B.put("HeartCord", (up + out) / 2, V(1.6, 1.6, (out - up).Magnitude), RESIN:Lerp(C(90, 50, 30), 0.35), M.SmoothPlastic, false, CFrame.lookAt(Vector3.zero, out - up))
		end
		B.drum("Daylight", under(112, -338, 52), 34, 104, C(255, 240, 206), M.Neon, false, { clear = 0.96 })
		-- a line of small lights from each way in to the seat
		for _, from in { { 100, -436 }, { 70, -290 } } do
			local a, b = under(from[1], from[2]), seat
			for k = 1, 4 do
				local q = a:Lerp(b, k / 5.4)
				for s = -1, 1, 2 do
					local side = V(b.Z - a.Z, 0, a.X - b.X).Unit * s * 10
					B.put("SeatLight", V(q.X + side.X, land.floor(q.X + side.X, q.Z + side.Z) + 0.7, q.Z + side.Z), V(1.9, 1.9, 1.9), C(255, 190, 90), M.Neon, false, nil, { shape = Enum.PartType.Ball })
				end
			end
		end
	end
	-- the queen's seat: rings of wax and glass
	for k = 0, 2 do
		B.drum("Throne", under(150, -372, 1 + k * 2), 40 - k * 9, 2.4, WAX:Lerp(C(236, 200, 130), k * 0.25), M.SmoothPlastic, true)
	end
	for k = 0, 6 do
		local a = k / 6 * pi - 0.6
		spire(B, under(150, -372) + V(math.cos(a) * 24, 2, -math.sin(a) * 20), 24 + (k % 3) * 9, 0.1)
	end

	-- ── the mountain ──
	B.group("Peak")
	for k = 1, 32 do
		local a = k * 2.399
		local r = 132 + (k * 37) % 214
		local x, z = around(r, a)
		local clear = true
		for _, p in land.paths do
			if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 9 then
				clear = false
			end
		end
		if clear then
			local y = land.ledge(x, z)
			x, z = land.settle(x, z, 10)
			if y > 150 and k % 3 == 0 then
				B.put("LavaCrack", V(x, y + 0.15, z), V(3, 0.5, 14 + k % 4 * 2), C(255, 106, 40), M.Neon, false, A(0, a, 0))
			elseif y < 104 and k % 2 == 0 then
				Props.pine(B, V(x, y, z), 20 + k % 5 * 4, C(66, 104, 74))
			else
				Props.rocks(B, V(x, y, z), 9 + k % 5 * 3, C(84, 76, 84))
			end
		end
	end
	for k = 0, 9 do
		local a = k / 10 * pi * 2 + 0.15
		local x, z = around(62, a)
		if land.ledge(x - 14, z - 14) < 0 or land.ledge(x + 14, z + 14) < 0 or land.ledge(x + 14, z - 14) < 0 or land.ledge(x - 14, z + 14) < 0 then
			continue -- (the crater's shaft: nothing to stand on)
		end
		B.put("RimTooth", V(x, land.ledge(x, z) + 5, z), V(20, 22 + (k * 7) % 14, 13), C(74, 64, 74), M.Basalt, true, A(0.1, a, 0.12), { shadow = true })
	end
	local vent = B.put("Vent", V(PEAK.x, 292, PEAK.z), V(4, 1, 4), C(255, 130, 60), M.Neon, false, nil, { clear = 1 })
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(C(120, 110, 116))
	smoke.Size = NumberSequence.new(14, 60)
	smoke.Transparency = NumberSequence.new(0.5, 1)
	smoke.Speed, smoke.Lifetime, smoke.Rate = NumberRange.new(14, 20), NumberRange.new(6, 9), 4
	smoke.Acceleration = V(5, 1, 0)
	smoke.Parent = vent
	-- crags on the flanks: they break the steps and give the mountain its outline
	for k = 0, 21 do
		local a = k * 2.399 + 0.6
		local r = 108 + (k * 53) % 224
		local x, z = around(r, a)
		local clear = true
		for _, p in land.paths do
			-- (the old watch's store opens on the flank: a crag stood in its door)
			if (not p.cave or p.id == "watch") and Land.onPath(p, x, z) < p.w / 2 + (if p.cave then 42 else 30) then
				clear = false
			end
		end
		if clear then
			Props.crag(B, V(x, land.ledge(x, z) - 4, z), 44 + (k % 4) * 9, 40 + (k % 3) * 16, C(86, 78, 86), M.Basalt)
		end
	end
	-- THE GLASS CROWN: what the boats see first. Nine shafts of green glass out of the crater's rim, the
	-- tallest a hundred and ninety studs, each with a light in its tip
	for k = 0, 8 do
		local a = k / 9 * pi * 2 + 0.5
		local r = 80 + (k % 3) * 15
		local x, z = around(r, a)
		local free = true
		for _, p in land.paths do
			if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 13 then
				free = false
			end
		end
		if not free then
			x, z = around(r + 34, a + 0.12)
		end
		local h = 104 + hash(k, 3, 81) * 88
		local w = h * 0.17
		local lean = 0.13 + (k % 2) * 0.09
		local cf = CFrame.new(x, land.ledge(x, z) - 8, z) * A(0, a, 0) * A(lean, 0, 0)
		local tint = GLASS:Lerp(C(34, 96, 104), 0.2 + (k % 3) * 0.14)
		-- (it breaks up out of the rim: a heap of the mountain's own rock round its foot)
		B.put("RimTooth", V(x, land.ledge(x, z) + 3, z), V(w * 1.9, 13, w * 1.6), C(74, 64, 74), M.Basalt, true, A(0.05, a + 0.5, 0.06), { shadow = true })
		B.put("CrownGlass", cf:PointToWorldSpace(V(0, h * 0.27, 0)), V(w, h * 0.6, w * 0.86), tint, M.Glass, false, cf.Rotation * A(0, k, 0), { shadow = true })
		B.put("CrownGlass", cf:PointToWorldSpace(V(0, h * 0.66, 0)), V(w * 0.7, h * 0.44, w * 0.62), tint:Lerp(GLASS, 0.45), M.Glass, false, cf.Rotation * A(0, k + 0.6, 0.02), { shadow = true })
		B.put("CrownGlass", cf:PointToWorldSpace(V(w * 0.66, h * 0.2, w * 0.3)), V(w * 0.5, h * 0.42, w * 0.5), tint:Lerp(C(34, 96, 104), 0.25), M.Glass, false, cf.Rotation * A(-0.1, k + 0.3, -0.2))
		B.put("CrownLight", cf:PointToWorldSpace(V(0, h * 0.93, 0)), V(w * 0.34, h * 0.16, w * 0.34), C(178, 255, 226), M.Neon, false, cf.Rotation * A(0.05, k + 0.9, 0.05))
	end
	-- glass on the seaward cliffs: what the pilots see first
	for k, p in { { 62, 236 }, { 84, 280 }, { 105, 212 }, { 150, 258 }, { 176, 300 }, { 210, 190 }, { 262, 238 }, { 306, 190 }, { 330, 250 } } do
		local x, z = around(p[2], math.rad(p[1] - 60))
		spire(B, V(x, land.ledge(x, z) - 2, z), 46 + (k % 3) * 16, 0.2)
	end
	hiveFace(B)
end

-- (what keeps the halls shut until the way in is open: IslandOps puts these up and takes them down)
Nest.seals = {
	{ name = "HallSeal", at = { X + 122, 12, Z - 470 }, size = V(76, 44, 6), turn = 0 },
	{ name = "HallSeal", at = { X - 14, 10, Z - 330 }, size = V(5, 92, 130), turn = 0 },
	{ name = "VentSeal", at = { X + 100, 288, Z - 332 }, size = V(88, 3, 88), turn = 0.4 },
	{ name = "GateSeal", at = { 138, 58, -214 }, size = V(38, 40, 4), turn = 0 },
	{ name = "BackSeal", at = { -142, 34, -374 }, size = V(60, 38, 5), turn = 0.62 },
	{ name = "SeaSeal", at = { -84, 3, -922 }, size = V(5, 30, 40), turn = 0.9 },
}

return Nest
