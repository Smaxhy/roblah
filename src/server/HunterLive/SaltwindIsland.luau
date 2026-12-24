--[[
	SALTWIND ISLAND (BitLeveling, server): the ground of the Saltwind arc. It is built only while
	that arc is on (server/HunterLive/IslandArcs) and taken away after it.

	About two thousand studs across, round a volcano the swarm has hollowed into its nest:
	  south     the harbour cove, the pier, the evacuated town and the relief force's camp
	  east      the jungle, its giants and a brood in the clearing; Smuggler's Head and its sea cave
	  centre    the ravine, thirty studs deep from the beach to the nest's back door, two rope
	            bridges over it, a cave behind its spring
	  west      the high mesa: the wind towers, the old salt pans full of eggs, Gull Hill and the
	            radio mast, the cliff hive over the sea
	  north     the drowned cove where the Marigold went aground, the fallen crown on its hill
	  the nest  the Glass Gate, the nursery, the comb gallery, the queen's hall under the crater
	  the peak  a causeway once and a third round the cone to the rim, and what the old watch left there

	Island.land()      the ground (IslandLand), the same every time
	Island.spots       where the operation's things happen, by name ({ x, z } or a list)
	Island.build(B, sign)
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash

local Island: any = { id = "saltwind", name = "Saltwind Island", half = { 960, 960 } }

local PEAK = { x = 90, z = -330 }
local GLASS, RESIN, WAX = C(150, 236, 214), C(226, 158, 58), C(196, 142, 70)
local DARKROCK, SANDROCK = C(92, 86, 92), C(168, 142, 116)

local function around(r: number, turn: number): (number, number)
	return PEAK.x + math.sin(turn) * r, PEAK.z + math.cos(turn) * r
end

-- (how high the mountain stands, by how far from its middle; and the other way round)
local PROFILE = { { 384, 26 }, { 340, 54 }, { 290, 90 }, { 240, 132 }, { 190, 186 }, { 140, 250 }, { 96, 312 }, { 66, 346 } }
local function heightAt(r: number): number
	for i = 2, #PROFILE do
		local a, b = PROFILE[i - 1], PROFILE[i]
		if r >= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((a[1] - r) / (a[1] - b[1]), 0, 1)
		end
	end
	return PROFILE[#PROFILE][2]
end
local function radiusAt(y: number): number
	for i = 2, #PROFILE do
		local a, b = PROFILE[i - 1], PROFILE[i]
		if y <= b[2] then
			return a[1] + (b[1] - a[1]) * math.clamp((y - a[2]) / (b[2] - a[2]), 0, 1)
		end
	end
	return PROFILE[#PROFILE][1]
end

-- ── the shape ─────────────────────────────────────────────────────────────────
local function inside(x: number, z: number): number
	local d = Land.blob(x, z, 0, -70, 740, 610)
	d = Land.join(d, Land.blob(x, z, 420, 390, 350, 270, -0.3), 60)
	d = Land.join(d, Land.blob(x, z, -530, 240, 310, 350, 0.2), 60)
	d = Land.join(d, Land.blob(x, z, 130, -580, 470, 290, 0.15), 60)
	d = math.min(d, -Land.blob(x, z, 0, 730, 230, 262)) -- the harbour cove
	d = math.min(d, -Land.blob(x, z, -880, -90, 210, 150)) -- the west lagoon
	d = math.min(d, -Land.blob(x, z, -390, -720, 200, 190)) -- the drowned cove
	d = math.min(d, -Land.blob(x, z, 800, 70, 190, 92, 0.3)) -- the east inlet
	return d + Land.roll(x, z, 74, 1) * 15 + Land.roll(x, z, 30, 4) * 6
end
local function raise(x: number, z: number, d: number): number
	local h = if d < 34 then 2 elseif d < 62 then 8 else 12 + math.min(12, (d - 62) * 0.05) + Land.roll(x, z, 92, 2) * 6
	if x > 120 and z > -160 and z < 330 and d > 60 then
		h += math.max(0, Land.roll(x, z, 60, 7)) * 14
	end
	local mesa = Land.blob(x, z, -500, 190, 280, 290, 0.2)
	if mesa > 0 then
		h = math.max(h, 34 + math.min(8, mesa * 0.12))
	end
	local gull = Land.blob(x, z, -585, 385, 118, 104)
	if gull > 0 then
		h = math.max(h, 42 + gull * 0.72)
	end
	local ridge = Land.blob(x, z, -500, -230, 190, 140)
	if ridge > 0 then
		h = math.max(h, 40 + math.min(20, ridge * 0.6))
	end
	local rim = Land.blob(x, z, -80, 110, 122, 250)
	if rim > 0 then
		h = math.max(h, 34 + math.min(9, rim * 0.3))
	end
	local head = Land.blob(x, z, 588, 500, 118, 96)
	if head > 0 and d > 8 then
		h = math.max(h, 34 + head * 0.35)
	end
	local crown = Land.blob(x, z, 470, -430, 190, 160)
	if crown > 0 and d > 20 then
		h = math.max(h, 30 + math.min(22, crown * 0.4))
	end
	local north = Land.blob(x, z, -150, -560, 210, 96)
	if north > 0 and d > 16 then
		h = math.max(h, 38 + math.min(12, north * 0.4))
	end
	-- the volcano, stepped, a crater in its head
	local r = math.sqrt((x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2)
	if r < 384 then
		local a = math.atan2(x - PEAK.x, z - PEAK.z)
		local rough = Land.roll(x, z, 46, 9) * 12 + math.sin(a * 7) * 7
		local cone = if r < 62 then 290 + r * 0.3 else heightAt(r) + rough * math.min(1, (r - 58) / 70)
		h = math.max(h, cone)
	end
	return h
end
local KINDS = {
	sand = { top = C(232, 208, 156), alt = C(214, 186, 134), mat = M.Sand, rock = C(186, 158, 124) },
	grass = { top = C(116, 158, 84), alt = C(94, 140, 78), mat = M.Grass, rock = C(150, 128, 104) },
	jungle = { top = C(82, 136, 72), alt = C(62, 112, 64), mat = M.LeafyGrass, rock = C(118, 106, 92) },
	mesa = { top = C(170, 164, 104), alt = C(188, 172, 118), mat = M.Grass, rock = SANDROCK, side = M.Sandstone },
	ruin = { top = C(148, 160, 110), alt = C(168, 160, 126), mat = M.Grass, rock = C(158, 146, 124) },
	slope = { top = C(112, 122, 84), alt = C(104, 96, 88), mat = M.Ground, rock = DARKROCK, side = M.Slate },
	ash = { top = C(104, 94, 98), alt = C(84, 76, 84), mat = M.Slate, rock = C(82, 74, 84), side = M.Basalt },
	ember = { top = C(82, 66, 72), alt = C(120, 72, 58), mat = M.Basalt, rock = C(70, 60, 70), side = M.Basalt },
}
local function kindOf(x: number, z: number, y: number, d: number): string
	local r = math.sqrt((x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2)
	if r < 330 and y > 40 then
		return if y > 250 then "ember" elseif y > 104 then "ash" else "slope"
	end
	if y < 8 then
		return "sand"
	elseif y >= 34 and Land.blob(x, z, -500, 130, 330, 420) > 0 then
		return "mesa"
	elseif x > 330 and z < -290 then
		return "ruin"
	elseif x > 130 and z > -300 and z < 330 then
		return "jungle"
	end
	return "grass"
end

-- ── the ways ──────────────────────────────────────────────────────────────────
local DIRT, COBBLE, SAND, ASH, FLOOR = C(170, 138, 98), C(158, 148, 134), C(222, 196, 146), C(98, 86, 88), C(196, 148, 92)
local function spiral(): { any }
	local out = { { 118, 58, 24 } }
	-- (a little further out each time than the ground of that height: the causeway hugs the slope)
	for k = 1, 12 do
		local y = 58 + k * 22
		local x, z = around(radiusAt(y - 6), math.rad(k * 38))
		table.insert(out, { x, y, z })
	end
	return out
end
local summit = spiral()
local last = summit[#summit]
-- (the old watch's store, cut into the flank off the third bend)
local WATCH = {}
do
	local y = 58 + 3 * 22
	local x, z = around(radiusAt(y - 6), math.rad(3 * 38))
	local x2, z2 = around(radiusAt(y - 6) - 84, math.rad(3 * 38))
	WATCH = { { x, y, z }, { x2, y, z2 } }
end
local paths = {
	{ id = "town", w = 26, look = COBBLE, mat = M.Cobblestone, nodes = { { 0, 5, 462 }, { 20, 10, 385 }, { 10, 18, 290 } } },
	{ id = "main", w = 22, look = DIRT, nodes = { { 10, 18, 290 }, { -50, 34, 205 }, { -90, 42, 92 }, { -20, 50, 24 }, { 70, 58, 44 } } },
	{ id = "jungle", w = 18, look = C(142, 120, 84), nodes = { { 10, 18, 290 }, { 180, 18, 250 }, { 330, 26, 190 }, { 440, 34, 84 }, { 500, 34, -30 }, { 474, 34, -180 }, { 524, 42, -300 }, { 470, 50, -400 } } },
	{ id = "north", w = 18, look = DIRT, nodes = { { 470, 50, -430 }, { 330, 34, -620 }, { 120, 26, -700 }, { -80, 18, -660 }, { -230, 10, -560 }, { -330, 2, -500 } } },
	{ id = "head", w = 18, look = DIRT, nodes = { { 180, 18, 250 }, { 330, 18, 345 }, { 480, 18, 392 }, { 640, 10, 400 } } },
	{ id = "west", w = 20, look = DIRT, nodes = { { 20, 10, 385 }, { -110, 18, 352 }, { -186, 34, 334 } } },
	{ id = "bridge1", w = 10, bridge = true, nodes = { { -186, 34, 334 }, { -322, 42, 334 } } },
	{ id = "mesa", w = 20, look = C(186, 162, 112), nodes = { { -322, 42, 334 }, { -430, 50, 318 }, { -430, 42, 214 }, { -420, 34, 110 }, { -440, 42, -50 }, { -510, 58, -220 }, { -450, 34, -370 }, { -372, 10, -455 }, { -330, 2, -500 } } },
	{ id = "gull", w = 16, look = C(186, 162, 112), nodes = { { -430, 50, 318 }, { -500, 66, 372 }, { -580, 82, 384 } } },
	{ id = "bridge2", w = 10, bridge = true, nodes = { { -118, 42, 96 }, { -324, 34, 96 } } },
	{ id = "sand", w = 22, look = SAND, mat = M.Sand, plain = true, nodes = { { 20, 10, 385 }, { -96, 2, 446 }, { -205, 2, 452 } } },
	{ id = "ravine", w = 58, look = C(198, 172, 130), mat = M.Sand, plain = true, nodes = { { -205, 2, 452 }, { -252, 2, 334 }, { -256, 6, 205 }, { -238, 10, 70 }, { -228, 14, -60 }, { -204, 18, -196 } } },
	{ id = "summit", w = 18, look = ASH, mat = M.Slate, nodes = summit },
	-- under the ground
	{ id = "gate", w = 24, cave = 24, look = FLOOR, nodes = { { 70, 58, 24 }, { 66, 58, -58 }, { 20, 50, -138 } } },
	{ id = "comb", w = 20, cave = 24, look = FLOOR, nodes = { { 10, 50, -170 }, { -50, 42, -250 }, { -66, 34, -322 } } },
	{ id = "deep", w = 20, cave = 24, look = FLOOR, nodes = { { -66, 34, -322 }, { -46, 26, -430 }, { 36, 14, -482 }, { 104, 10, -440 } } },
	{ id = "back", w = 18, cave = 20, look = FLOOR, nodes = { { -204, 18, -196 }, { -132, 26, -262 }, { -66, 34, -322 } } },
	{ id = "sea", w = 18, cave = 20, look = C(120, 108, 94), nodes = { { -330, 2, -520 }, { -150, 4, -560 }, { -20, 8, -520 }, { 36, 14, -482 } } },
	{ id = "smuggler", w = 14, cave = 16, look = C(178, 154, 118), nodes = { { 672, 3, 548 }, { 580, 3, 508 } } },
	{ id = "spring", w = 14, cave = 15, look = C(150, 130, 104), nodes = { { -238, 10, 40 }, { -330, 11, 34 } } },
	{ id = "watch", w = 14, cave = 18, look = ASH, nodes = WATCH },
}
local rooms = {
	{ id = "nursery", x = 6, z = -176, rx = 78, rz = 66, floor = 50, height = 40 },
	{ id = "comb", x = -66, z = -330, rx = 66, rz = 88, floor = 34, height = 48 },
	{ id = "hall", x = 118, z = -340, rx = 124, rz = 116, floor = 10, height = 104 },
	{ id = "smuggler", x = 572, z = 506, rx = 42, rz = 36, floor = 3, height = 20 },
	{ id = "spring", x = -338, z = 34, rx = 38, rz = 36, floor = 11, height = 15 },
	{ id = "watch", x = WATCH[2][1], z = WATCH[2][3], rx = 38, rz = 38, floor = WATCH[2][2], height = 20 },
}
local pads = {
	{ x = 20, z = 385, r = 78, y = 10 }, -- the town square and the camp
	{ x = 74, z = 56, r = 62, y = 58 }, -- before the Glass Gate
	{ x = 500, z = -30, r = 62, y = 34 }, -- the jungle brood
	{ x = -228, z = -50, r = 60, y = 14 }, -- the ravine brood
	{ x = -520, z = -232, r = 60, y = 58 }, -- the cliff hive
	{ x = -432, z = 96, r = 100, y = 34 }, -- the salt pans
	{ x = -580, z = 386, r = 42, y = 82 }, -- Gull Hill
	{ x = -330, z = -500, r = 56, y = 2 }, -- the drowned cove
	{ x = 470, z = -430, r = 84, y = 50 }, -- the fallen crown
	{ x = 640, z = 404, r = 44, y = 10 }, -- the light on the point
}

local made: any = nil
function Island.land(pace: (() -> ())?): any
	if not made then
		made = Land.new({
			half = Island.half, cell = 24, step = 8, shore = 2, bed = -4,
			inside = inside, raise = raise, kind = kindOf, kinds = KINDS,
			paths = paths, rooms = rooms, pads = pads,
			skylights = { { x = 100, z = -332, r = 40 } },
			cave = { top = C(182, 138, 92), mat = M.Ground, roof = C(150, 112, 70), roofMat = M.Sandstone },
		}, pace)

	end
	return made
end

-- ── where things happen (the operation reads these: IslandOps, Games/BitLeveling/IslandArcs) ──
-- the water stops here, short of the mainland and of Tokyo's hills
Island.east, Island.north = 1500, -1500
Island.spots = {
	land = { 0, 520 }, -- where a boat puts you down
	boat = { 9, 552 }, -- the boat home
	camp = { 20, 385 },
	campSpawns = { { -120, 446 }, { 150, 410 }, { 60, 300 }, { -90, 330 }, { 128, 330 } },
	eggs = { { -480, 60 }, { -432, 50 }, { -384, 62 }, { -478, 128 }, { -430, 142 }, { -382, 126 } },
	broods = { { 516, -44 }, { -230, -58 }, { -532, -240 } },
	relay = { -590, 392 },
	wreck = { -322, -508 },
	people = { { -96, 356 }, { 350, 174 }, { 652, 412 }, { 430, -470 } },
	chests = { { 566, 500 }, { -350, 34 }, { WATCH[2][1] - 8, WATCH[2][3] }, { last[1], last[3], y = last[2] }, { 508, -462 } },
	packs = { { 250, 60 }, { -450, 250 }, { 200, -660 }, { 330, 320 } },
	gate = { 70, 24 },
	nursery = { 6, -176 },
	comb = { -66, -330 },
	hall = { 118, -340 },
	front = { nest = { 60, 58 }, queen = { -66, -318 } }, -- where the relief runner takes you
	runner = { -26, 8 },
	bossFrom = { 150, -372 },
	vent = { 100, -332 },
	peak = { last[1], last[3], y = last[2] },
}
-- the roaming patrols: they walk these rounds
Island.rounds = {
	{ { -50, 205 }, { -90, 92 }, { -20, 24 }, { 74, 56 } },
	{ { 180, 250 }, { 330, 190 }, { 440, 84 } },
	{ { 474, -180 }, { 524, -300 }, { 470, -400 } },
	{ { -430, 300 }, { -430, 214 }, { -440, -50 } },
	{ { -256, 205 }, { -238, 70 }, { -228, -60 } },
	{ { 330, -620 }, { 120, -700 }, { -80, -660 } },
}
-- the names the map and the guide use
Island.places = {
	{ "Station", "land" }, { "Camp", "camp" }, { "Glass Gate", "gate" }, { "Salt pans", "eggs", 5 }, { "Gull Hill", "relay" }, { "Jungle brood", "broods", 1 },
	{ "Ravine", "broods", 2 }, { "Cliff hive", "broods", 3 }, { "Drowned cove", "wreck" }, { "Fallen crown", "people", 4 }, { "Lighthouse", "people", 3 }, { "Peak", "peak" },
}

-- ── what the swarm builds ─────────────────────────────────────────────────────
-- a comb: hexagonal wax tubes stacked against a wall, a few of them lit
local function comb(B: any, at: Vector3, turn: number, n: number, lit: boolean?)
	local cf = CFrame.new(at) * A(0, turn, 0)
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
	B.put("GlassSpire", at + V(0, h * 0.3, 0), V(w, h * 0.7, w * 0.9), GLASS:Lerp(C(40, 90, 96), 0.35), M.Glass, true, A(lean, t, lean * 0.6), { clear = 0.12, shadow = true })
	B.put("GlassTip", (CFrame.new(at + V(0, h * 0.3, 0)) * A(lean, t, lean * 0.6)):PointToWorldSpace(V(0, h * 0.44, 0)), V(w * 0.6, h * 0.62, w * 0.54), GLASS, M.Glass, false, A(lean * 1.5, t + 0.6, lean), { clear = 0.2 })
	B.put("GlassFoot", at + V(w * 0.7, h * 0.12, w * 0.3), V(w * 0.6, h * 0.34, w * 0.6), GLASS:Lerp(C(40, 90, 96), 0.2), M.Glass, false, A(-0.3, t + 1, 0.34), { clear = 0.15 })
end
Island.spire = spire
-- eggs in a heap with a resin foot (scenery: the ones that must burn are the operation's)
local function clutch(B: any, at: Vector3, n: number)
	B.put("Resin", at + V(0, 0.5, 0), V(9, 1.4, 8), RESIN:Lerp(C(90, 60, 30), 0.4), M.Glass, false, A(0, hash(at.X, at.Z) * 3, 0))
	for k = 1, n do
		local a = k / n * pi * 2 + hash(at.Z, at.X)
		local w = 3 + hash(k, at.X) * 2
		B.put("Egg", at + V(math.cos(a) * 2.6, w * 0.6, math.sin(a) * 2.4), V(w, w * 1.3, w), C(226, 232, 176), M.Glass, false, A(0.2 * math.cos(a), a, 0.2), { shape = Enum.PartType.Ball, clear = 0.1 })
	end
end

function Island.build(B: any, sign: any)
	local land = Island.land()
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	B.group("Land")
	land.build(B)
	Props.sea(B, land, { color = C(38, 128, 160), shelf = C(150, 176, 150), rock = C(120, 108, 106), top = C(116, 158, 84), gap = { x = 0, z = 640, r = 150 }, east = Island.east, north = Island.north })
	B.group("Shore")
	Props.surf(B, land, 2)

	-- ── the harbour and the pier ──
	B.group("Harbour")
	Props.pier(B, V(0, 5, 456), V(0, 5, 590), 22)
	Props.pier(B, V(-9, 5, 566), V(-62, 5, 566), 12)
	Props.boat(B, V(22, -1, 552), 0, C(56, 92, 120))
	Props.boat(B, V(-58, -1, 540), pi / 2, C(168, 72, 60))
	Props.boat(B, V(-76, -1, 596), 0.5, C(60, 110, 104))
	for k = 0, 4 do
		Props.lantern(B, V(if k % 2 == 0 then 10 else -10, 5, 468 + k * 28), C(255, 214, 140), if k % 2 == 0 then 34 else nil)
	end
	Props.crates(B, V(-7, 5, 530), 0.3, 3)
	Props.crates(B, V(7, 5, 492), 1.1, 2)
	for _, s in { -1, 1 } do
		B.put("Buoy", V(s * 60, 2, 668), V(5, 8, 5), if s == 1 then C(222, 74, 60) else C(66, 170, 110), M.Metal, false, A(0.1, 0.4, 0.08))
		B.put("BuoyLamp", V(s * 60, 7.4, 668), V(2, 3, 2), C(255, 230, 150), M.Neon)
	end
	Props.sign(B, V(0, 5, 474), 0, "SALTWIND  ·  RELIEF LANDING", sign)

	-- ── the evacuated town, and the camp in its square ──
	B.group("Town")
	local WALLS = { C(240, 228, 202), C(226, 206, 178), C(214, 222, 216), C(236, 214, 190) }
	local ROOFS = { C(172, 88, 64), C(62, 98, 124), C(150, 74, 58), C(76, 112, 104) }
	for k, h in { { -96, 392, 1.4 }, { -92, 324, 1.2 }, { -46, 462, 0.4 }, { 70, 474, -0.4 }, { 124, 424, -1.4 }, { 140, 364, -1.6 }, { 92, 300, -2.6 }, { -40, 300, 2.7 }, { 176, 412, -1.2 }, { 184, 330, -2 }, { -150, 390, 1.2 }, { 118, 262, -2.4 } } do
		local x, z = h[1], h[2]
		if land.isLand(x, z) then
			Props.house(B, on(x, z), h[3], { w = 24 + (k % 3) * 4, d = 19, h = 12 + (k % 4) * 2, wall = WALLS[k % 4 + 1], roof = ROOFS[(k * 3) % 4 + 1], broken = k % 4 == 2, boarded = k % 3 ~= 0, chimney = k % 2 == 0 })
		end
	end
	-- the chapel: a bell tower you can see from the pier
	local chapel = on(-148, 338)
	Props.house(B, chapel, 1.2, { w = 40, d = 26, h = 18, wall = C(244, 238, 222), roof = C(66, 96, 116), boarded = true })
	B.put("BellTower", chapel + V(-8, 22, -24), V(13, 44, 13), C(238, 230, 212), M.Plaster, true, A(0, 1.2, 0), { shadow = true })
	B.put("Belfry", chapel + V(-8, 47, -24), V(10, 7, 10), C(70, 62, 60), M.Wood, false, A(0, 1.2, 0))
	B.put("Spire", chapel + V(-8, 51.8, -24), V(15, 3, 15), C(66, 96, 116), M.Slate, false, A(0, 1.2, 0))
	B.put("Spire", chapel + V(-8, 58, -24), V(8, 10, 8), C(66, 96, 116), M.Slate, false, A(0, 1.2 + pi / 4, 0))
	for k = 0, 11 do
		local a = k / 12 * pi * 2 + 0.2
		local x, z = 20 + math.cos(a) * 64, 385 + math.sin(a) * 60
		if k % 3 ~= 0 then
			Props.barricade(B, on(x, z), -a - pi / 2, 15)
		end
	end
	Props.tent(B, on(48, 400), -0.7, C(236, 240, 236), true)
	Props.tent(B, on(-12, 412), 0.5, C(96, 124, 112))
	Props.tent(B, on(-22, 372), 1.3, C(96, 124, 112))
	Props.crates(B, on(2, 356), 0.6, 3)
	Props.crates(B, on(54, 368), -0.4, 3)
	Props.lantern(B, on(-4, 392), C(255, 214, 140), 46)
	Props.lantern(B, on(42, 382), C(255, 214, 140), 46)
	-- a well in the square, and washing nobody took in
	B.drum("Well", on(22, 346, 1.6), 10, 3.6, C(150, 144, 136), M.Slate, true)
	local line = on(118, 440)
	for e = -1, 1, 2 do
		B.put("WashPost", line + V(e * 14, 4.6, 0), V(0.7, 9.4, 0.7), C(96, 72, 54), M.Wood)
	end
	B.put("WashLine", line + V(0, 8.6, 0), V(28.4, 0.25, 0.25), C(214, 204, 180), M.Fabric)
	for k = 0, 4 do
		B.put("Washing", line + V(k * 5 - 10, 6.4, 0), V(3.4, 4.4, 0.3), ({ C(238, 236, 226), C(196, 92, 84), C(96, 134, 176) })[k % 3 + 1], M.Fabric, false, A(0.1, 0.2, 0.04 * (k - 2)))
	end
	Props.sign(B, on(36, 316), 0.2, "GLASS GATE  ↑     JUNGLE  →", sign)
	Props.sign(B, on(-62, 356), 1.4, "←  MESA AND GULL HILL", sign)

	-- ── the jungle ──
	B.group("Jungle")
	local GREEN = { C(66, 122, 66), C(82, 140, 70), C(54, 106, 66), C(98, 146, 66) }
	Props.scatter(land, 150, -260, 700, 330, 170, 11, function(x, z, y)
		return y >= 8 and y < 60 and (x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2 > 330 ^ 2
	end, function(x, y, z, h)
		if h < 0.4 then
			Props.giant(B, V(x, y, z), 40 + h * 60, GREEN[math.floor(h * 97) % 4 + 1])
		elseif h < 0.72 then
			Props.leafy(B, V(x, y, z), 22 + h * 12, GREEN[math.floor(h * 97) % 4 + 1])
		elseif h < 0.9 then
			Props.bush(B, V(x, y, z), 9 + h * 6, GREEN[2])
		else
			Props.rocks(B, V(x, y, z), 9 + h * 6, C(118, 112, 104), C(92, 140, 74))
		end
	end)
	-- (the floor of it: ferns in the shade, broad leaves)
	Props.scatter(land, 150, -260, 700, 330, 120, 57, function(x, z, y)
		return y >= 8 and y < 60 and land.kindAt(x, z) == "jungle"
	end, function(x, y, z, h)
		if h < 0.62 then
			Props.fern(B, V(x, y, z), 7 + h * 8, GREEN[math.floor(h * 97) % 4 + 1], 3)
		else
			Props.tuft(B, V(x, y, z), 3 + h * 2, GREEN[2], if h > 0.85 then C(236, 120, 96) else nil)
		end
	end)
	-- the brood's clearing
	for k = 1, 9 do
		local a = k / 9 * pi * 2
		if k % 3 == 0 then
			clutch(B, on(500 + math.cos(a) * 44, -30 + math.sin(a) * 44), 4)
		else
			spire(B, on(500 + math.cos(a) * 56, -30 + math.sin(a) * 56), 18 + (k % 3) * 9, 0.18)
		end
	end

	-- ── along the ways ──
	B.group("Wayside")
	Props.trail(B, land, {
		step = 25, stone = C(150, 138, 124), skip = { town = true },
		turf = function(x: number, z: number): Color3
			local K = KINDS[land.kindAt(x, z) or "grass"]
			return K.top:Lerp(K.alt, 0.3 + hash(x, z, 9) * 0.5)
		end,
		grow = function(at: Vector3, h: number, x: number, z: number)
			local kind = land.kindAt(x, z)
			if kind == "jungle" then
				if h < 0.5 then
					Props.fern(B, at, 6 + h * 8, GREEN[math.floor(h * 97) % 4 + 1], 3)
				else
					Props.bush(B, at, 3.4 + h * 3, GREEN[math.floor(h * 97) % 4 + 1])
				end
			elseif kind == "sand" then
				B.put("Driftwood", at + V(0, 0.4, 0), V(5 + h * 6, 0.9, 1.1), C(168, 146, 118), M.Wood, false, A(0.05, h * 19, 0.08))
			elseif kind == "ash" or kind == "ember" or kind == "slope" then
				Props.rocks(B, at, 3 + h * 4, DARKROCK, nil, false)
			elseif kind == "mesa" then
				Props.tuft(B, at, 2.6 + h * 2, C(196, 178, 108):Lerp(C(150, 150, 84), h))
			else
				Props.tuft(B, at, 2.6 + h * 2, C(124, 164, 80), if h > 0.6 then (if h > 0.8 then C(248, 226, 120) else C(240, 240, 232)) else nil)
			end
		end,
	})

	-- ── the rest of the green: palms on the sand, junipers and grass on the plateau ──
	B.group("Green")
	Props.scatter(land, -940, -940, 940, 940, 330, 23, function(x, z, y)
		return y < 6 and inside(x, z) > 14
	end, function(x, y, z, h)
		if h < 0.62 then
			Props.palm(B, V(x, y, z), 20 + h * 14)
		else
			Props.rocks(B, V(x, y, z), 6 + h * 9, C(140, 124, 112))
		end
	end)
	Props.scatter(land, -800, -940, 860, 640, 260, 31, function(x, z, y)
		return y >= 8 and y < 64 and not (x > 130 and z > -300 and z < 330) and (x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2 > 300 ^ 2
	end, function(x, y, z, h)
		if h < 0.46 then
			Props.pine(B, V(x, y, z), 20 + h * 26, C(74, 116, 78))
		elseif h < 0.68 then
			Props.leafy(B, V(x, y, z), 17 + h * 8, C(122, 150, 72))
		elseif h < 0.86 then
			Props.bush(B, V(x, y, z), 7 + h * 5, C(112, 146, 74))
		else
			Props.rocks(B, V(x, y, z), 8 + h * 8, C(150, 134, 116), C(126, 158, 88))
		end
	end)

	-- ── the mesa: wind towers, the salt pans, Gull Hill, the cliff hive ──
	B.group("Mesa")
	for _, p in { { -352, 226 }, { -560, 250 }, { -330, 150 }, { -600, 90 } } do
		local at = on(p[1], p[2])
		B.put("WindTower", at + V(0, 15, 0), V(14, 30, 14), C(240, 230, 206), M.Plaster, true, A(0, 0.3, 0), { shadow = true })
		B.put("WindCap", at + V(0, 32, 0), V(16.5, 5, 16.5), C(150, 78, 58), M.Slate, false, A(0, 0.3, 0))
		for k = 0, 3 do
			local a = k * pi / 2 + 0.35 + p[1]
			B.put("Sail", at + V(math.cos(a) * 11, 27 + math.sin(a) * 11, 9), V(4.6, 20, 0.7), C(250, 238, 208), M.Fabric, false, A(0, 0, a - pi / 2))
		end
	end
	for i = -1, 1 do
		for j = -1, 1 do
			local x, z = -432 + i * 50, 96 + j * 48
			if not (i == 0 and j == 0) then
				B.put("Brine", V(x, 34.3, z), V(42, 0.5, 40), if (i + j) % 2 == 0 then C(170, 222, 220) else C(232, 190, 206), M.Glass, false, nil, { clear = 0.06 })
				B.put("SaltBank", V(x + 23, 35, z), V(3, 2, 44), C(248, 242, 232), M.Salt or M.Marble, true)
				B.put("SaltBank", V(x, 35, z + 22), V(44, 2, 3), C(248, 242, 232), M.Salt or M.Marble, true)
			end
		end
	end
	for k = 0, 2 do
		B.put("SaltHeap", V(-352 - k * 5, 38 + k, 160 - k * 5), V(16 - k * 4, 8 - k, 16 - k * 4), C(252, 248, 242), M.Salt or M.Marble, true, A(0, k * 0.7, 0))
	end
	for k = 1, 7 do
		local a = k / 7 * pi * 2 + 0.3
		spire(B, V(-432 + math.cos(a) * 92, 34, 96 + math.sin(a) * 90), 15 + (k % 3) * 8, 0.2)
	end
	-- the radio mast
	local mast = on(-600, 400)
	for k = 0, 5 do
		local w = 11 - k * 1.7
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			B.put("Mast", mast + V(s[1] * (w / 2 - 0.5), 6 + k * 12, s[2] * (w / 2 - 0.5)), V(0.9, 12.4, 0.9), if k % 2 == 0 then C(214, 82, 66) else C(240, 240, 236), M.Metal, k == 0, A(-s[2] * 0.07, 0, s[1] * 0.07))
		end
		B.put("MastBrace", mast + V(0, 12 + k * 12, 0), V(w, 0.7, w), C(120, 124, 130), M.Metal)
	end
	B.put("MastLight", mast + V(0, 73.4, 0), V(2.4, 2.4, 2.4), C(255, 90, 80), M.Neon)
	B.put("RelayHut", on(-568, 402, 5), V(14, 10, 12), C(206, 206, 196), M.Concrete, true, A(0, 0.2, 0), { shadow = true })
	B.put("RelayRoof", on(-568, 402, 10.6), V(16, 1.2, 14), C(96, 100, 106), M.Metal, false, A(0, 0.2, 0))
	-- the cliff hive: combs up the ridge, a great paper bell hung on the edge
	for k = 0, 6 do
		local a = k / 7 * pi * 2 + 0.5
		if k % 2 == 0 then
			comb(B, on(-520 + math.cos(a) * 48, -232 + math.sin(a) * 48), -a + pi / 2, 9, true)
		else
			spire(B, on(-520 + math.cos(a) * 52, -232 + math.sin(a) * 50), 26 + k * 3, 0.16)
		end
	end
	for k = 0, 4 do
		B.drum("PaperBell", on(-566, -262, 6 + k * 7), 36 - math.abs(k - 1.4) * 8, 7.4, WAX:Lerp(C(232, 206, 160), (k % 2) * 0.35 + 0.2), M.Fabric, true, { shadow = true })
	end

	-- ── the ravine ──
	B.group("Ravine")
	for k = 0, 9 do
		local z = 380 - k * 58
		local _, x0 = 0, if z > 334 then -240 elseif z > 205 then -254 elseif z > 70 then -246 else -232
		local s = if k % 2 == 0 then 1 else -1
		local x = x0 + s * 26
		if k % 3 == 1 then
			clutch(B, V(x, land.top(x, z), z), 3)
		else
			Props.rocks(B, V(x, land.top(x, z), z), 8 + (k % 4) * 3, C(172, 148, 122), if k % 2 == 0 then C(120, 158, 88) else nil)
		end
	end
	-- its walls: buttresses and broken shelves out of the sandstone, and what hangs over the rim
	local gorge = nil
	for _, p in land.paths do
		if p.id == "ravine" then
			gorge = p
		end
	end
	for i = 1, 18 do
		local z = 356 - i * 30
		for s = -1, 1, 2 do
			local n = hash(i, s, 21)
			local x = nil
			for cx = -290, -180, 4 do
				local d = Land.onPath(gorge, cx, z)
				if d < 4 then
					x = cx
				end
			end
			if not x then
				continue
			end
			local foot = land.top(x, z)
			local wall = x
			while math.abs(wall - x) < 70 and land.top(wall, z) < foot + 13 do
				wall += s * 4
			end
			local rim = land.ledge(wall + s * 6, z)
			if rim < foot + 13 or math.abs(wall - x) >= 70 or land.roofed(wall, z) or land.ledge(wall, z + 14) < rim - 10 or land.ledge(wall, z - 14) < rim - 10 then
				continue
			end
			local tall = (rim - foot) * (0.42 + n * 0.5)
			local rock = SANDROCK:Lerp(C(120, 92, 74), n * 0.45)
			if n < 0.72 then
				B.put("Boulder", V(wall - s * 1.5, foot + tall / 2 - 1, z), V(9 + n * 7, tall + 2, 15 + hash(i, s, 4) * 12), rock, M.Sandstone, true, A(0, (hash(s, i, 5) - 0.5) * 0.5, s * 0.05), { shadow = true })
				if n > 0.3 then
					B.put("Moss", V(wall - s * 1.5, foot + tall + 0.3, z), V(9 + n * 7, 1.2, 12 + hash(i, s, 4) * 9), C(128, 150, 84), M.Grass, false, A(0, (hash(s, i, 5) - 0.5) * 0.5, s * 0.05))
				end
			end
			if n > 0.45 then
				local len = (rim - foot) * (0.35 + hash(i, s, 6) * 0.35)
				for v = 0, 1 do
					B.put("Vine", V(wall - s * 0.8, rim - len / 2 * (1 - v * 0.3) + 0.6, z + 8 + v * 3), V(1.2, len * (1 - v * 0.3), 2.2 - v * 0.6), C(88, 128, 70):Lerp(C(60, 96, 58), v * 0.7), M.LeafyGrass)
				end
			end
		end
	end
	-- the spring over the cave's mouth, and the stream it leaves
	for k = -2, 2 do
		B.put("Spring", V(-275.4, 27 - math.abs(k), 58 + k * 3), V(1.4, 34, 3.4), C(196, 236, 240):Lerp(C(120, 206, 220), (k % 2)), M.Glass, false, nil, { clear = 0.25 })
	end
	B.put("Pool", V(-262, land.top(-262, 58) + 0.25, 58), V(24, 0.6, 26), C(96, 190, 200), M.Glass, false, nil, { clear = 0.2 })
	for k = 1, 8 do
		local a = k / 8 * pi * 2
		if k % 2 == 0 then
			comb(B, on(-228 + math.cos(a) * 44, -50 + math.sin(a) * 50), -a + pi / 2, 6, k == 4)
		end
	end

	-- ── the drowned cove ──
	B.group("Cove")
	Props.boat(B, V(-352, -2.2, -548), 0.7, C(226, 170, 62), 0.32)
	Props.crates(B, on(-300, -484), 0.4, 3)
	Props.crates(B, on(-352, -478), 1.2, 2)
	Props.lantern(B, on(-318, -478), C(255, 206, 130), 40)
	for k = 1, 5 do
		B.put("Wreckage", on(-300 - k * 22, -470 - (k % 3) * 24, 0.6), V(12 + k % 3 * 5, 1, 2.6), C(120, 88, 62), M.WoodPlanks, false, A(0.06, k * 1.1, 0.1))
	end
	Props.arch(B, V(-250, 0, -650), 58, 44, 0.5, C(132, 120, 116), C(116, 158, 84))
	Props.arch(B, V(780, 0, 250), 66, 50, 1.2, C(150, 128, 112), C(116, 158, 84))
	Props.stack(B, V(-520, 0, -640), 46, 88, C(120, 110, 112), C(116, 158, 84))
	Props.stack(B, V(-470, 0, -700), 30, 54, C(130, 118, 116), C(116, 158, 84))
	Props.stack(B, V(-760, 0, 560), 40, 74, C(168, 142, 118), C(150, 160, 96))
	Props.stack(B, V(-716, 0, 604), 26, 44, C(168, 142, 118), nil)

	-- ── the fallen crown: a ring of pillars, most of them down ──
	B.group("Crown")
	for k = 1, 14 do
		local a = k / 14 * pi * 2
		local at = on(470 + math.cos(a) * 66, -430 + math.sin(a) * 64)
		local h = if k % 3 == 0 then 12 elseif k % 5 == 0 then 22 else 40
		B.put("Pillar", at + V(0, h / 2, 0), V(9, h, 9), C(214, 200, 168):Lerp(C(150, 146, 130), hash(k, 2) * 0.4), M.Limestone, true, A(0, -a, 0), { shadow = true })
		if h == 40 then
			B.put("Capital", at + V(0, h + 1.5, 0), V(13, 3, 13), C(226, 210, 172), M.Limestone, false, A(0, -a, 0))
			if k % 2 == 0 then
				local b = (k + 0.5) / 14 * pi * 2
				B.put("Lintel", on(470 + math.cos(b) * 66, -430 + math.sin(b) * 64, h + 5), V(34, 5, 9), C(206, 190, 154), M.Limestone, false, A(0, -b + pi / 2, 0.02), { shadow = true })
			end
		elseif k % 3 == 0 then
			B.put("FallenDrum", at + V(math.cos(a) * -13, 4, math.sin(a) * -13), V(8, 8, 22), C(196, 184, 154), M.Limestone, true, A(0, a, 0.1))
		end
	end
	for k = 0, 3 do
		B.put("Dais", on(470, -430, 0.7 + k * 1.3), V(40 - k * 8, 1.6, 40 - k * 8), C(222, 208, 176), M.Limestone, true, A(0, k * 0.2, 0))
	end
	B.put("CrownStone", on(470, -430, 14), V(5, 17, 5), C(120, 226, 214), M.Neon, false, A(0.1, 0.6, 0.12))
	-- the light on the point
	B.group("Point")
	Props.lighthouse(B, on(668, 404), 58, C(196, 70, 58), false)
	Props.house(B, on(628, 380), 0.4, { w = 22, d = 16, h = 11, boarded = true, chimney = true })
	Props.rocks(B, on(652, 444), 13, C(140, 124, 112))

	-- ── the Glass Gate: the mouth of the nest ──
	B.group("GlassGate")
	for _, s in { -1, 1 } do
		for k = 1, 4 do
			spire(B, on(72 + s * (18 + k * 13), 26 - k * 3 + (k % 2) * 10), 62 - k * 9, 0.13 * s)
		end
		comb(B, V(72 + s * 17, 58, 12), if s == 1 then 0.5 else -0.5, 12, true)
	end
	for k = 0, 6 do
		local a = pi * k / 6
		B.put(if k % 6 == 0 then "GateFoot" else "GateRib", V(70 + math.cos(a) * 17, (if k % 6 == 0 then 54.5 else 60) + math.sin(a) * 22, 16), V(7, if k % 6 == 0 then 20 else 9, 9), RESIN:Lerp(C(110, 70, 34), 0.35), M.Glass, false, A(0, 0, a), { clear = 0.05 })
	end
	for k = 1, 5 do
		clutch(B, on(74 + (k - 3) * 21, 74 + (k % 2) * 8), 4)
	end

	-- ── inside: the nursery, the comb gallery, the queen's hall ──
	B.group("Nest")
	local function under(x: number, z: number, up: number?): Vector3
		return V(x, land.floor(x, z) + (up or 0), z)
	end
	local nestLamp = C(255, 190, 96)
	for k = 1, 10 do
		local a = k / 10 * pi * 2
		local x, z = 6 + math.cos(a) * 58, -176 + math.sin(a) * 47
		if land.roofed(x, z) and math.abs(x - 20) > 14 then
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
		if land.roofed(x, z) then
			comb(B, under(x, z), -a + pi / 2, if k % 2 == 0 then 15 else 9, true)
		end
	end
	for k = 1, 16 do
		local a = k / 16 * pi * 2
		local x, z = 118 + math.cos(a) * 104, -340 + math.sin(a) * 96
		if land.roofed(x, z) and land.floor(x, z) < 14 then
			if k % 4 == 0 then
				-- (the great columns that hold the mountain up)
				B.put("HallColumn", under(x, z, 34), V(18, 72, 18), WAX:Lerp(C(110, 76, 44), 0.3), M.SmoothPlastic, true, A(0, a, 0.05))
				B.put("HallVein", under(x, z, 34), V(4, 70, 18.6), RESIN, M.Neon, false, A(0, a, 0.05))
			elseif k % 2 == 0 then
				comb(B, under(x, z), -a + pi / 2, 15, true)
			else
				clutch(B, under(118 + math.cos(a) * 88, -340 + math.sin(a) * 80), 5)
			end
		end
	end
	for k, p in { { 6, -176, 24 }, { -66, -330, 26 }, { 118, -268, 40 }, { 60, -350, 40 }, { 176, -350, 40 }, { 118, -410, 40 }, { 66, -30, 16 }, { -46, -430, 16 }, { 36, -482, 16 }, { -132, -262, 14 }, { -150, -560, 14 } } do
		if land.roofed(p[1], p[2]) and land.ledge(p[1], p[2]) > 0 then
			local l = B.put("AmberLamp", under(p[1], p[2], p[3]), V(4.4, 6.4, 4.4), nestLamp, M.Neon, false, A(0.3, k, 0.2))
			local roof = (land.ceiling(p[1], p[2]) or 60) + 1.5
			local foot = land.floor(p[1], p[2]) + p[3] + 2
			B.put("AmberCord", V(p[1], (roof + foot) / 2, p[2]), V(0.6, math.max(4, roof - foot), 0.6), C(120, 84, 48), M.Fabric)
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
	Props.tunnels(B, land, { every = 42, color = BONE:Lerp(C(70, 46, 34), 0.4), vein = RESIN, mat = M.SmoothPlastic })
	-- the hall's floor: comb underfoot in patches, ridges of resin running in to her seat, and low
	-- broken walls of cells to fight round (low enough to jump; her own legs step over them)
	do
		local h = roomOf.hall
		local seatX, seatZ = 150, -372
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
						B.put("HoneyCell", V(x, h.floor + 0.12, z), V(6, 0.34, 6), C(255, 190, 90), M.Neon, false, A(0, n * 9, 0))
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
					B.put("SeatLight", V(q.X + side.X, land.floor(q.X + side.X, q.Z + side.Z) + 0.7, q.Z + side.Z), V(1.6, 1.8, 1.6), C(255, 190, 90), M.Neon, false, A(0.2, k, 0.1))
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
	for k = 1, 26 do
		local a = k * 2.399
		local r = 120 + (k * 37) % 190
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
	for k = 0, 17 do
		local a = k * 2.399 + 0.6
		local r = 96 + (k * 53) % 200
		local x, z = around(r, a)
		local clear = true
		for _, p in land.paths do
			if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 30 then
				clear = false
			end
		end
		if clear then
			Props.crag(B, V(x, land.ledge(x, z) - 4, z), 44 + (k % 4) * 9, 40 + (k % 3) * 16, C(86, 78, 86), M.Basalt)
		end
	end
	-- glass on the seaward cliffs: what the pilots see first
	for k, p in { { 62, 212 }, { 105, 190 }, { 150, 230 }, { 210, 170 }, { 262, 214 }, { 306, 170 } } do
		local x, z = around(p[2], math.rad(p[1] - 60))
		spire(B, V(x, land.ledge(x, z) - 2, z), 46 + (k % 3) * 16, 0.2)
	end
end

-- (the part of the shell the finale opens: what keeps the hall shut until then)
Island.seals = {
	{ name = "HallSeal", at = { 62, 12, -466 }, size = V(76, 44, 6), turn = 1.017 },
	{ name = "HallSeal", at = { -4, 34, -330 }, size = V(5, 60, 130), turn = 0 },
	{ name = "VentSeal", at = { 100, 288, -332 }, size = V(88, 3, 88), turn = 0.4 },
	{ name = "GateSeal", at = { 70, 58, 10 }, size = V(34, 40, 4), turn = 0 },
	{ name = "BackSeal", at = { -190, 18, -206 }, size = V(5, 34, 34), turn = 0.9 },
	{ name = "SeaSeal", at = { -120, 6, -552 }, size = V(5, 30, 34), turn = 0 },
}

-- ── the pictures (tools/blender/island_shots) ─────────────────────────────────
function Island.cameras(shot: any, sign: any): (any, any, any)
	local root = Instance.new("Model")
	root.Name = "Saltwind"
	local B = Land.builder(root, V(0, 0, 0))
	Island.build(B, sign)
	local land = Island.land()
	local function at(x, z, up)
		return V(x, land.floor(x, z) + up, z)
	end
	print(string.format("  saltwind: %d parts, %d real lights, ground %.2f million studs squared, peak %d", B.count, B.lights, land.area / 1e6, land.peak))
	return root, nil, {
		shot("sea", V(230, 26, 965), V(40, 84, 0)), shot("beach", at(-70, 455, 6), V(60, 60, 120)), shot("town", at(8, 432, 6), at(20, 300, 24)), shot("mid", at(-90, 100, 7), V(60, 96, -120)),
		shot("ravine", at(-250, 260, 6), at(-236, 0, 16)), shot("gate", at(40, 96, 7), V(76, 84, -20)), shot("jungle", at(330, 190, 6), at(500, -30, 14)), shot("pans", at(-430, 190, 9), at(-440, 40, 4)),
		shot("hall", at(60, -290, 9), at(150, -372, 22), 80), shot("nursery", at(40, -132, 8), at(-30, -210, 12), 80), shot("cove", at(-300, -440, 9), V(-360, 14, -600)), shot("crown", at(470, -350, 8), at(470, -440, 18)),
		shot("peak", V(last[1] + (last[1] - PEAK.x) * 0.3, last[2] + 12, last[3] + (last[3] - PEAK.z) * 0.3), V(last[1] + (last[1] - PEAK.x) * 7, 20, last[3] + (last[3] - PEAK.z) * 7 + 380)), shot("air", V(1000, 720, 1250), V(0, 10, -40), 58, { far = true }), shot("top", V(1, 2150, 1), V(0, 0, 0), 56, { far = true }),
	}
end

return Island
