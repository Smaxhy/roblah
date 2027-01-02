--[[
	THE RED FOREST (BitLeveling, server): the ground a Red Gate opens onto (server/HunterLive/RedForest
	runs what happens there). One open wood under a red moon, about fifteen hundred studs each way,
	ringed by cliffs with a storm on top of them; no rooms, no walls you can't see.

	  south    a plain stone hall, like any Gate's first room, and the glade outside it
	  middle   the beacon hill; the ravine to its west with a fallen pine across; the frozen lake east
	  east     the ruins on their rise; north of them the pale camp of the elves
	  west     the bears' country, and the old den under the cliff
	  caves    one in the south-west, one in the south-east: out of the wind

	The same shape of module as the islands' (Jeju, SaltwindIsland): .land(), .spots, .rounds, .build.
	Models named SnapPine are trees a bear can break; the parts under HallFront fall when it opens.
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash

local F: any = { id = "redforest", name = "The Red Forest", half = { 816, 816 } }

local ROCK, PALE = C(96, 104, 122), C(150, 162, 184)
local BARK, NEEDLE = C(74, 60, 56), C(44, 82, 84)
local SNOW, SHADE = C(236, 243, 252), C(188, 206, 232)
local FIRE, COLD = C(255, 158, 76), C(130, 220, 255)

local LAKE = { x = 246, z = 176, rx = 190, rz = 128 }
local HILL = { x = -60, z = -196 }
F.LAKE = LAKE

local function inside(x: number, z: number): number
	return Land.blob(x, z, 0, 0, 780, 780) + Land.roll(x, z, 120, 4) * 16
end
local function raise(x: number, z: number, d: number): number
	local h = 19 + Land.roll(x, z, 150, 2) * 7 + Land.roll(x, z, 60, 9) * 3
	-- the high ground either side of the ravine
	local cut = Land.blob(x, z, -270, 190, 260, 170, -0.4)
	if cut > 0 then
		h = math.max(h, 26 + math.min(8, cut * 0.2))
	end
	-- the north stands higher than the south
	if z < -300 then
		h = math.max(h, 26 + math.min(10, (-300 - z) * 0.05) + Land.roll(x, z, 90, 5) * 4)
	end
	-- the beacon hill, in steps
	local hill = Land.blob(x, z, HILL.x, HILL.z, 168, 150)
	if hill > 0 then
		h = math.max(h, 24 + math.min(34, hill * 0.42))
	end
	-- knolls that hide what is behind them
	for _, k in { { -420, 330, 70, 26 }, { 380, 520, 90, 30 }, { 640, -60, 80, 34 }, { -640, 230, 90, 32 }, { 90, -390, 64, 24 }, { -330, -300, 80, 28 }, { 420, -60, 60, 22 } } do
		local r = math.sqrt((x - k[1]) ^ 2 + (z - k[2]) ^ 2)
		if r < k[3] then
			h += k[4] * (1 - (r / k[3]) ^ 2)
		end
	end
	-- the roofs of the caves and of the old den
	local den = Land.blob(x, z, -640, -390, 130, 110)
	if den > 0 then
		h = math.max(h, 78 + math.min(20, den * 0.4))
	end
	for _, k in { { -600, 500 }, { 610, 440 } } do
		local c = Land.blob(x, z, k[1], k[2], 92, 74)
		if c > 0 then
			h = math.max(h, 52 + math.min(10, c * 0.3))
		end
	end
	-- the lake lies in its own bowl
	if Land.blob(x, z, LAKE.x, LAKE.z, LAKE.rx, LAKE.rz) > 0 then
		h = 10
	end
	-- the cliffs all round
	if d < 104 then
		h = math.max(h, 30 + (104 - d) * 1.5 + Land.roll(x, z, 44, 7) * 14)
	end
	return h
end
local KINDS = {
	snow = { top = SNOW, alt = C(208, 222, 242), mat = M.Snow, rock = ROCK, side = M.Rock },
	shade = { top = C(206, 219, 240), alt = C(166, 186, 214), mat = M.Snow, rock = ROCK, side = M.Rock },
	ice = { top = C(162, 214, 238), alt = C(120, 184, 220), mat = M.Ice, rock = C(110, 160, 194), side = M.Ice, bare = true },
	crag = { top = C(182, 196, 220), alt = PALE, mat = M.Slate, rock = C(84, 90, 110), side = M.Basalt },
}
local function kindOf(x: number, z: number, y: number, d: number): string
	if y <= 11 and Land.blob(x, z, LAKE.x, LAKE.z, LAKE.rx + 30, LAKE.rz + 30) > 0 then
		return "ice"
	elseif y > 62 then
		return "crag"
	end
	return if Land.roll(x, z, 110, 12) > 0.05 then "shade" else "snow"
end

local TROD, STEP = C(176, 192, 216), C(122, 130, 148)
local paths = {
	{ id = "main", w = 20, look = TROD, mat = M.Snow, nodes = { { 0, 18, 640 }, { 0, 18, 560 }, { 14, 18, 460 }, { -26, 18, 350 }, { -20, 18, 240 }, { 10, 14, 130 }, { -20, 24, 20 }, { -60, 40, -70 }, { -60, 58, -150 } } },
	{ id = "east", w = 18, look = TROD, mat = M.Snow, nodes = { { 14, 18, 460 }, { 190, 18, 424 }, { 390, 18, 380 }, { 530, 26, 270 }, { 556, 26, 80 }, { 510, 26, -110 }, { 470, 26, -230 }, { 390, 34, -370 }, { 280, 34, -470 } } },
	{ id = "west", w = 18, look = TROD, mat = M.Snow, nodes = { { 14, 18, 460 }, { -150, 26, 420 }, { -262, 34, 280 } } },
	{ id = "west2", w = 18, look = TROD, mat = M.Snow, nodes = { { -330, 34, 118 }, { -410, 34, 10 }, { -490, 34, -150 }, { -500, 26, -320 } } },
	{ id = "north", w = 18, look = TROD, mat = M.Snow, nodes = { { -500, 26, -360 }, { -350, 34, -520 }, { -120, 34, -510 }, { 60, 34, -540 }, { 180, 34, -530 } } },
	{ id = "back", w = 16, look = STEP, mat = M.Slate, nodes = { { -60, 58, -236 }, { -84, 42, -330 }, { -110, 34, -420 }, { -120, 34, -510 } } },
	{ id = "ravine", w = 42, look = C(198, 212, 234), mat = M.Snow, plain = true, nodes = { { -560, 18, 330 }, { -440, 6, 262 }, { -296, 2, 196 }, { -150, 2, 146 }, { -50, 8, 112 }, { 10, 14, 130 } } },
	{ id = "cave1", w = 16, look = TROD, mat = M.Snow, nodes = { { -150, 26, 420 }, { -340, 18, 490 }, { -470, 18, 510 } } },
	{ id = "cave2", w = 16, look = TROD, mat = M.Snow, nodes = { { 390, 18, 380 }, { 470, 18, 440 }, { 500, 18, 446 } } },
	{ id = "in1", w = 18, cave = 18, look = C(120, 128, 146), mat = M.Slate, nodes = { { -470, 18, 510 }, { -596, 18, 502 } } },
	{ id = "in2", w = 18, cave = 18, look = C(120, 128, 146), mat = M.Slate, nodes = { { 500, 18, 446 }, { 606, 18, 440 } } },
	{ id = "den", w = 34, cave = 30, look = C(120, 122, 138), mat = M.Slate, nodes = { { -540, 26, -372 }, { -640, 26, -390 } } },
}
local rooms = {
	{ id = "cave1", x = -606, z = 500, rx = 50, rz = 42, floor = 18, height = 24 },
	{ id = "cave2", x = 616, z = 438, rx = 50, rz = 42, floor = 18, height = 24 },
	{ id = "den", x = -650, z = -392, rx = 72, rz = 62, floor = 26, height = 42 },
}
local pads = {
	{ x = 0, z = 672, r = 50, y = 18 }, -- the hall
	{ x = 0, z = 560, r = 62, y = 18 }, -- the glade
	{ x = HILL.x, z = HILL.z, r = 62, y = 58 }, -- the hill's top
	{ x = 470, z = -230, r = 74, y = 26 }, -- the ruins
	{ x = 262, z = -540, r = 112, y = 34 }, -- the pale camp
	{ x = -476, z = -372, r = 92, y = 26 }, -- before the old den
	{ x = -262, z = 290, r = 30, y = 34 },
	{ x = -334, z = 104, r = 30, y = 34 },
	{ x = -590, z = 60, r = 46, y = 26 },
	{ x = -210, z = -600, r = 40, y = 34 },
	{ x = 620, z = 70, r = 42, y = 26 },
}

local made: any = nil
function F.land(pace: (() -> ())?): any
	if not made then
		made = Land.new({
			half = F.half, cell = 24, step = 8, shore = 2, bed = -30, deep = -14, crags = 0.3, shade = C(40, 44, 66),
			inside = inside, raise = raise, kind = kindOf, kinds = KINDS,
			paths = paths, rooms = rooms, pads = pads,
			cave = { top = C(142, 152, 172), mat = M.Slate, roof = C(110, 120, 144) },
		}, pace)
	end
	return made
end

F.spots = {
	entry = { 0, 682 },
	glade = { 0, 556 },
	hill = { HILL.x, HILL.z },
	lake = { LAKE.x, LAKE.z },
	ruins = { 470, -230 },
	camp = { 262, -540 },
	den = { -476, -372 },
	denIn = { -640, -392 },
	-- campfires: { x, z, lit at the start, out of the wind }
	fires = { { 0, 548, true }, { -606, 500, false, true }, { 616, 438, false, true }, { 74, 330 }, { 520, 200 }, { 452, -196, false, true }, { -286, 306 }, { -430, -30 }, { -120, -470 }, { 90, -90 } },
	beacon = { HILL.x, HILL.z },
	-- where elves shoot from: a platform up a giant pine
	stands = { { 120, 400 }, { -120, 300 }, { 470, 330 }, { 610, -140 }, { 360, -290 }, { 150, -420 }, { 330, -430 }, { 40, -360 }, { -210, -400 }, { -380, 60 } },
	dens = { { -590, 60 }, { -210, -600 }, { 620, 70 } },
	-- Hunters who came through this Gate before the others did
	lost = { { 300, 214, "ice" }, { -300, 176, "ravine" }, { 606, 452, "cave" }, { -420, 356, "tree" }, { 500, -262, "ruins" } },
	chests = { { 486, -254 }, { -634, 488 }, { 200, 120 }, { -650, -420 }, { 300, -590 } },
}
-- what walks the wood: loops, elves and bears
F.rounds = {
	{ who = "elf", { 390, 380 }, { 530, 270 }, { 556, 80 }, { 400, 30 }, { 420, 300 } },
	{ who = "elf", { 470, -120 }, { 390, -370 }, { 160, -330 }, { 200, -120 } },
	{ who = "elf", { -120, -510 }, { -84, -330 }, { -230, -240 }, { -350, -420 } },
	{ who = "elf", { -20, 240 }, { -26, 350 }, { 190, 424 }, { 120, 330 } },
	{ who = "elf", { -330, 118 }, { -410, 10 }, { -180, 40 }, { -20, 20 } },
	{ who = "bear", { -500, -230 }, { -490, -150 }, { -560, 0 }, { -380, -190 } },
	{ who = "bear", { -440, 420 }, { -560, 330 }, { -520, 230 }, { -330, 380 } },
	{ who = "bear", { 600, 20 }, { 640, 200 }, { 560, 300 }, { 480, 160 } },
}

-- ── trees ─────────────────────────────────────────────────────────────────────
local function pine(B: any, at: Vector3, h: number, n: number)
	local t = n * 6
	local tint = NEEDLE:Lerp(C(74, 108, 118), hash(at.X, at.Z, 2) * 0.8)
	B.put("Trunk", at + V(0, h * 0.17, 0), V(h * 0.075, h * 0.4, h * 0.075), BARK:Lerp(C(110, 96, 100), n * 0.4), M.Wood, true)
	for k = 1, 3 do
		local w = h * (0.47 - k * 0.108)
		B.put("Pine", at + V(0, h * (0.22 + k * 0.205), 0), V(w, h * 0.25, w), tint:Lerp(SNOW, 0.05 + k * 0.05), M.LeafyGrass, false, A(0, t + k * 0.7, 0), { shadow = k == 1 })
	end
	if n > 0.36 then
		local w = h * 0.2
		B.put("SnowCap", at + V(0, h * 0.975, 0), V(w, h * 0.05, w), SNOW, M.Snow, false, A(0.06, t + 2.1, 0.05))
	end
end
F.pine = pine
local function giant(B: any, at: Vector3, h: number)
	B.put("Trunk", at + V(0, h * 0.3, 0), V(6.4, h * 0.66, 6.4), BARK, M.Wood, true, A(0, hash(at.X, at.Z) * 3, 0), { shadow = true })
	for k = 1, 4 do
		local w = h * (0.5 - k * 0.09)
		B.put("Pine", at + V(0, h * (0.42 + k * 0.14), 0), V(w, h * 0.17, w), NEEDLE:Lerp(SNOW, 0.06 + k * 0.05), M.LeafyGrass, false, A(0, k * 0.8, 0), { shadow = k == 1 })
	end
end
function F.fire(B: any, at: Vector3, lit: boolean): BasePart
	for k = 0, 6 do
		local a = k / 7 * pi * 2
		B.put("RingStone", at + V(math.cos(a) * 4, 0.6, math.sin(a) * 4), V(2.2, 1.8, 1.8), C(104, 110, 126), M.Slate, false, A(0.1, a, 0.1))
	end
	for k = 0, 2 do
		B.put("FireLog", at + V(0, 1.1 + k * 0.5, 0), V(1.2, 1.2, 6), C(84, 58, 44), M.Wood, false, A(0.12, k * 1.05, 0))
	end
	local flame = B.put("Flame", at + V(0, 3.6, 0), V(2.8, 4.6, 2.8), FIRE, M.Neon, false, A(0.2, 0.6, 0.15), { clear = if lit then 0.1 else 1 })
	B.lamp(flame, FIRE, 46, if lit then 2.4 else 0)
	return flame
end
local function torch(B: any, at: Vector3, cold: boolean?)
	B.put("TorchPole", at + V(0, 3.6, 0), V(0.7, 7.6, 0.7), C(70, 58, 58), M.Wood, false, A(0.05, 0, 0.07))
	local f = B.put("TorchFlame", at + V(0, 8, 0), V(1.3, 2.2, 1.3), if cold then COLD else FIRE, M.Neon, false, A(0, 0.7, 0.1))
	B.lamp(f, f.Color, 34, 1.7)
end
local function stone(B: any, at: Vector3, w: number, h: number, a: number, lean: number?)
	B.put("WardStone", at + V(0, h / 2 - 1, 0), V(w, h, w * 0.66), C(108, 116, 136):Lerp(C(74, 80, 100), hash(at.X, at.Z)), M.Slate, true, A(lean or 0.05, a, 0.06), { shadow = true })
	B.put("SnowCap", at + V(0, h - 1, 0), V(w * 1.06, 1, w * 0.72), SNOW, M.Snow, false, A(lean or 0.05, a, 0.06))
end

-- the first room, plain as any Gate's: up before the forest is, so nobody waits outside. HallFront falls
-- when the forest opens
function F.hall(B: any)
	B.group("Hall")
	do
		local y, g = 18, C(118, 122, 134)
		B.put("HallFloor", V(0, y - 0.6, 676), V(46, 1.6, 66), C(104, 108, 120), M.Slate, true)
		for s = -1, 1, 2 do
			B.put("HallWall", V(s * 24, y + 11, 676), V(4, 26, 68), g:Lerp(C(80, 84, 96), s * 0.2 + 0.2), M.Slate, true)
			for k = 0, 2 do
				B.put("HallPillar", V(s * 20, y + 11, 656 + k * 20), V(4.4, 24, 4.4), g, M.Basalt, true)
			end
			torch(B, V(s * 17, y, 664))
		end
		B.put("HallBack", V(0, y + 11, 710), V(50, 26, 4), g, M.Slate, true)
		B.put("HallRoof", V(0, y + 25, 676), V(52, 4, 72), g:Lerp(C(60, 62, 74), 0.4), M.Slate, true)
		B.put("SnowBank", V(0, y + 27.4, 676), V(54, 1.6, 74), SNOW, M.Snow, false)
	end
	B.group("HallFront")
	for i = -2, 2 do
		for j = 0, 2 do
			B.put("HallBlock", V(i * 9.4, 18 + 4 + j * 8.2, 643 + hash(i, j) * 0.8), V(9.6, 8.6, 4.6), C(112, 116, 130):Lerp(C(78, 82, 96), hash(i, j, 4) * 0.7), M.Slate, true, A(0, 0, 0))
		end
	end
end

function F.build(B: any)
	local land = F.land(B.pace)
	local spots = F.spots
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	local function under(x: number, z: number, up: number?): Vector3
		return V(x, land.floor(x, z) + (up or 0), z)
	end
	B.group("Land") -- (never into whatever was built last: HallFront is destroyed when it opens)
	land.build(B)

	-- ── the way over the ravine: a pine that came down across it ──
	B.group("FallenPine")
	do
		local a, b = V(-262, 34, 282), V(-333, 34, 104)
		local mid, len = (a + b) / 2, (b - a).Magnitude
		local frame = CFrame.lookAt(Vector3.zero, b - a)
		B.put("BridgeLog", mid - V(0, 4.6, 0), V(9.4, 9, len + 20), BARK:Lerp(C(120, 100, 96), 0.3), M.Wood, true, frame, { shadow = true })
		B.put("BridgeSnow", mid + V(0, 0, 0), V(8, 0.9, len + 16), SNOW, M.Snow, true, frame)
		for k = 0, 9 do
			local q = a:Lerp(b, 0.08 + k * 0.094)
			local s = if k % 2 == 0 then 1 else -1
			B.put("Branch", q + frame.RightVector * s * 6.5 + V(0, 0.5 + hash(k, 3) * 2, 0), V(9, 1, 1), BARK, M.Wood, false, frame * A(0, s * 0.5, s * 0.3))
			if k > 5 then
				B.put("Pine", q + frame.RightVector * s * 11 - V(0, 2, 0), V(9, 6, 11), NEEDLE:Lerp(SNOW, 0.15), M.LeafyGrass, false, frame * A(0.2, s * 0.4, 0))
			end
		end
		for k = 0, 5 do
			local r = k / 6 * pi * 2
			B.put("Root", a + V(math.cos(r) * 7, -4 + math.sin(r) * 7, 8), V(1.6, 1.6, 10), BARK, M.Wood, false, A(math.sin(r) * 0.7, math.cos(r) * 0.7, 0))
		end
	end

	-- ── the frozen lake ──
	B.group("Lake")
	for k = 0, 21 do
		local a, r = k * 2.4, 0.18 + hash(k, 2) * 0.7
		local x, z = LAKE.x + math.cos(a) * LAKE.rx * r, LAKE.z + math.sin(a) * LAKE.rz * r
		B.put("Crack", V(x, 10.1, z), V(0.7 + hash(k, 3), 0.3, 20 + hash(k, 4) * 40), C(226, 246, 255), M.SmoothPlastic, false, A(0, hash(k, 5) * 3, 0))
		if k % 3 == 0 then
			B.put("SnowBank", V(x + 14, 10.2, z - 8), V(26, 0.9, 16), SNOW, M.Snow, false, A(0, k, 0))
		end
	end
	for k = 0, 15 do
		local a = k / 16 * pi * 2
		local x, z = LAKE.x + math.cos(a) * (LAKE.rx - 16), LAKE.z + math.sin(a) * (LAKE.rz - 16)
		if land.top(x, z) <= 11 then
			B.put("IceTooth", V(x, 12, z), V(5, 9 + hash(k, 8) * 9, 4), C(170, 224, 246), M.Ice, false, A(0.3 * math.sin(k), a, 0.35), { clear = 0.12 })
		end
	end
	Props.boat(B, V(LAKE.x - 40, 9.4, LAKE.z - 56), 0.6, C(92, 78, 80), 0.24)
	-- (something was frozen in it, long ago: ribs through the ice)
	for k = 0, 5 do
		for s = -1, 1, 2 do
			B.put("OldRib", V(LAKE.x + 60 + k * 9, 14, LAKE.z + 30 + s * 9), V(1.8, 16 - math.abs(k - 2) * 2, 1.8), C(214, 214, 212), M.Limestone, true, A(s * -0.42, 0.2, 0))
		end
	end

	-- ── the beacon hill ──
	B.group("Hill")
	for k = 0, 11 do
		local a = k / 12 * pi * 2 + 0.26
		local x, z = HILL.x + math.cos(a) * 52, HILL.z + math.sin(a) * 50
		if k ~= 2 and k ~= 3 and k ~= 8 and k ~= 9 then
			stone(B, on(x, z), 7, 15 + hash(k, 7) * 9, -a)
		end
	end
	for k, p in { { -92, -160, 0.6 }, { -26, -158, -0.6 }, { -96, -234, 2.5 }, { -22, -232, -2.5 } } do
		Props.barricade(B, on(p[1], p[2]), p[3], 20)
	end
	B.drum("Pyre", on(HILL.x, HILL.z, 1), 18, 2.4, C(104, 110, 128), M.Slate, true)
	for k = 0, 7 do
		local a = k / 8 * pi * 2
		B.put("PyreLog", on(HILL.x + math.cos(a) * 3.4, HILL.z + math.sin(a) * 3.4, 7), V(1.6, 12, 1.6), C(92, 66, 52), M.Wood, false, A(-0.3 * math.sin(a), 0, 0.3 * math.cos(a)))
	end

	-- ── the ruins: a watch-house of a people nobody knows ──
	B.group("Ruins")
	do
		local cx, cz = 470, -230
		for i = -3, 3 do
			for j = -2, 2 do
				if hash(i, j, 21) > 0.24 then
					B.put("RuinFloor", V(cx + i * 15, 26.1, cz + j * 15), V(14.4, 0.8, 14.4), C(140, 148, 168):Lerp(C(96, 102, 122), hash(i, j)), M.Slate, true, A(0, hash(i, j, 3) * 0.08, 0))
				end
			end
		end
		for k, p in { { -48, -34, 26 }, { -48, 34, 12 }, { -16, -38, 30 }, { -16, 38, 20 }, { 16, -38, 30 }, { 16, 38, 8 }, { 48, -34, 24 }, { 48, 34, 28 } } do
			local at = V(cx + p[1], 26, cz + p[2])
			B.put("BrokenPillar", at + V(0, p[3] / 2, 0), V(6.4, p[3], 6.4), PALE:Lerp(ROCK, hash(k, 2) * 0.6), M.Slate, true, A(0, k * 0.4, 0), { shadow = true })
			B.put("SnowCap", at + V(0, p[3] + 0.4, 0), V(7, 1, 7), SNOW, M.Snow, false, A(0, k * 0.4, 0))
			if p[3] < 22 then
				B.put("FallenDrum", at + V(9, 2.6, 4), V(6, 6, 10), PALE:Lerp(ROCK, 0.3), M.Slate, true, A(0, k * 1.3, 0.1))
			end
		end
		B.put("Lintel", V(cx, 26 + 32, cz - 38), V(42, 5, 7), PALE:Lerp(ROCK, 0.2), M.Slate, true, A(0, 0, 0.03), { shadow = true })
		B.put("SnowBank", V(cx, 26 + 35, cz - 38), V(43, 1.2, 7.6), SNOW, M.Snow, false, A(0, 0, 0.03))
		for s = -1, 1, 2 do
			B.put("RuinWall", V(cx + s * 58, 26 + 7, cz), V(5, 15, 52), PALE:Lerp(ROCK, 0.4), M.Slate, true, nil, { shadow = true })
			torch(B, V(cx + s * 24, 26, cz - 26), true)
		end
		B.put("Altar", V(cx, 29, cz - 20), V(18, 5, 9), C(120, 128, 150), M.Slate, true, nil, { shadow = true })
		B.put("AltarRune", V(cx, 31.7, cz - 20), V(12, 0.3, 1.2), COLD, M.Neon, false)
	end

	-- ── the pale camp ──
	B.group("PaleCamp")
	do
		local cx, cz = spots.camp[1], spots.camp[2]
		for k = 0, 27 do
			local a = k / 28 * pi * 2
			local x, z = cx + math.cos(a) * 100, cz + math.sin(a) * 98
			local clear = true
			for _, p in land.paths do
				if Land.onPath(p, x, z) < p.w / 2 + 6 then
					clear = false
				end
			end
			if clear and math.abs(land.top(x, z) - 34) < 9 then
				for q = -1, 1 do
					B.put("Palisade", on(x - math.sin(a) * q * 6.6, z + math.cos(a) * q * 6.6, 7), V(4.6, 17 + hash(k, q) * 4, 4.6), C(150, 142, 148):Lerp(C(98, 88, 92), hash(q, k)), M.Wood, true, A(0.09 * math.sin(a), a, -0.09 * math.cos(a)))
				end
			end
		end
		for k, p in { { -58, 20, 0.7 }, { -64, -26, 1.4 }, { -26, -66, 2.9 }, { 34, -66, 3.4 }, { 66, -18, 4.6 }, { 58, 36, 5.4 } } do
			Props.tent(B, on(cx + p[1], cz + p[2]), p[3], C(206, 218, 238):Lerp(C(120, 150, 196), (k % 3) * 0.25))
		end
		for k, p in { { -34, 40 }, { 34, 42 }, { -44, -46 }, { 48, -44 } } do
			torch(B, on(cx + p[1], cz + p[2]), true)
		end
		-- the war-leader's seat: antlers and ice on three steps
		for k = 0, 2 do
			B.put("Dais", on(cx, cz - 44, 0.8 + k * 1.6), V(40 - k * 9, 1.8, 30 - k * 7), C(150, 164, 190):Lerp(C(110, 122, 150), k * 0.3), M.Slate, true, nil)
		end
		B.put("Seat", on(cx, cz - 50, 9), V(9, 9, 5), C(150, 210, 240), M.Ice, true, nil, { clear = 0.08 })
		for s = -1, 1, 2 do
			for k = 0, 3 do
				B.put("Antler", on(cx + s * (6 + k * 2.4), cz - 51, 13 + k * 3), V(1.4, 8 - k, 1.4), C(224, 216, 204), M.Limestone, false, A(0, 0, -s * (0.4 + k * 0.22)))
			end
		end
		-- the great cold fire in the middle, and racks of spears
		B.drum("Pyre", on(cx, cz + 8, 0.8), 13, 2, C(110, 118, 140), M.Slate, true)
		local f = B.put("ColdFlame", on(cx, cz + 8, 6), V(5, 9, 5), COLD, M.Neon, false, A(0.15, 0.7, 0.1), { clear = 0.15 })
		B.lamp(f, COLD, 60, 2.6)
		for k = 0, 4 do
			B.put("SpearRack", on(cx + 40 + k * 2.2, cz + 8, 5), V(0.6, 12, 0.6), C(170, 214, 238), M.Metal, false, A(0.18, 0, 0.05))
		end
	end

	-- ── bears' country: the old den and the small ones ──
	B.group("Dens")
	do
		for k, p in { { -512, -330 }, { -520, -420 }, { -560, -336 }, { -556, -418 } } do
			Props.crag(B, on(p[1], p[2], -3), 26, 26 + k * 4, ROCK, M.Basalt, SNOW)
		end
		for k = 0, 11 do
			local a = k * 2.4
			local x, z = -476 + math.cos(a) * (30 + (k % 4) * 14), -372 + math.sin(a) * (26 + (k % 3) * 16)
			B.put("Bone", on(x, z, 0.5), V(1.4, 1.2, 7 + hash(k, 3) * 5), C(222, 216, 204), M.Limestone, false, A(0.1, hash(k, 4) * 6, 0.05))
		end
		-- (standing stones it can be led into)
		for k, p in { { -424, -336 }, { -430, -414 }, { -482, -310 }, { -486, -440 } } do
			stone(B, on(p[1], p[2]), 9, 17 + k, k * 0.7)
		end
		for k = 0, 9 do
			local a = k / 10 * pi * 2
			local x, z = -650 + math.cos(a) * 56, -392 + math.sin(a) * 46
			if land.roofed(x, z) and Land.onPath(paths[12], x, z) > 24 then
				B.put("DenTooth", under(x, z, 9), V(7, 22, 6), C(104, 112, 134), M.Slate, true, A(0.12 * math.sin(a), a, 0.12))
			end
		end
		local bed = B.put("DenBed", under(-668, -396, 0.8), V(34, 2, 28), C(112, 98, 92), M.Ground, false, A(0, 0.3, 0))
		bed.CanCollide = false
		for k, p in { { -636, -362 }, { -640, -424 } } do
			local g = B.put("DenCrystal", under(p[1], p[2], 5), V(3.4, 12, 3.4), COLD, M.Neon, false, A(0.25, k, 0.2), { clear = 0.1 })
			B.lamp(g, COLD, 56, 2.2)
		end
		for _, d in spots.dens do
			for k = 0, 4 do
				local a = k / 5 * pi * 2 + 0.6
				local x, z = d[1] + math.cos(a) * 30, d[2] + math.sin(a) * 28
				if math.abs(land.top(x, z) - land.top(d[1], d[2])) < 9 then
					Props.rocks(B, on(x, z), 15 + hash(k, d[1]) * 9, ROCK, SNOW)
				end
			end
			for k = 0, 3 do
				B.put("Bone", on(d[1] + k * 5 - 8, d[2] + (k % 2) * 9, 0.5), V(1.2, 1, 6), C(222, 216, 204), M.Limestone, false, A(0, k * 1.7, 0))
			end
		end
	end

	-- ── the caves: dry, dark blue, a fire ring in each ──
	B.group("Caves")
	for i, r in { rooms[1], rooms[2] } do
		Props.vault(B, land, r, { ribs = 6, turn = 0.3 * i, color = C(110, 120, 144), vein = COLD, thick = 5, steps = {}, stepColor = C(120, 128, 150), mat = M.Slate })
		for k = 0, 2 do
			local a = k * 2.1 + i
			local g = B.put("DenCrystal", under(r.x + math.cos(a) * r.rx * 0.7, r.z + math.sin(a) * r.rz * 0.7, 3), V(2.4, 8, 2.4), COLD, M.Neon, false, A(0.3, a, 0.2))
			if k == 0 then
				B.lamp(g, COLD, 40, 1.8)
			end
		end
	end

	-- ── what the people before you left ──
	B.group("Leavings")
	Props.crates(B, on(18, 536), 0.5, 3)
	Props.tent(B, on(-34, 548), 1.1, C(150, 70, 66))
	for k, p in { { 14, 500 }, { -30, 400 }, { 100, 442 }, { -60, 440 }, { 300, 402 }, { -30, 290 }, { 470, 330 }, { -180, 400 }, { 560, 180 }, { -380, 60 }, { -470, -90 }, { -110, -440 }, { 30, -536 }, { 420, -320 }, { -30, 60 }, { 536, -20 } } do
		local x, z = p[1], p[2]
		for _, q in land.paths do
			if not q.cave and Land.onPath(q, x, z) < q.w / 2 + 3 then
				x += q.w / 2 + 5
			end
		end
		torch(B, on(x, z))
	end

	-- ── the archers' stands ──
	for i, p in spots.stands do
		B.group("Stand" .. i)
		local x, z = land.settle(p[1], p[2], 7)
		local at = on(x, z)
		giant(B, at, 72 + hash(i, 2) * 14)
		B.put("StandDeck", at + V(0, 24, 0), V(15, 1.4, 15), C(136, 118, 112), M.WoodPlanks, true, A(0, i, 0), { shadow = true })
		for k = 0, 3 do
			local a = i + k * pi / 2 + pi / 4
			B.put("StandRail", at + V(math.cos(a) * 9.6, 26.4, math.sin(a) * 9.6), V(0.8, 4.6, 0.8), C(108, 92, 90), M.Wood)
		end
		B.put("StandLadder", at + V(math.cos(i) * 7.4, 12, math.sin(i) * 7.4), V(2.6, 25, 0.8), C(120, 102, 98), M.Wood, false, A(0, -i, 0))
	end

	-- ── the wood ──
	local open = { { 0, 556, 66 }, { HILL.x, HILL.z, 74 }, { 470, -230, 78 }, { 262, -540, 116 }, { -476, -372, 98 }, { -590, 60, 44 }, { -210, -600, 40 }, { 620, 70, 40 }, { -262, 290, 26 }, { -334, 104, 26 } }
	for _, f in spots.fires do
		table.insert(open, { f[1], f[2], 19 })
	end
	for _, s in spots.stands do
		table.insert(open, { s[1], s[2], 15 })
	end
	for _, s in spots.lost do
		table.insert(open, { s[1], s[2], 12 })
	end
	local function wood(x: number, z: number, y: number): boolean
		if y < 12 or y > 150 then
			return false
		end
		for _, o in open do
			if (x - o[1]) ^ 2 + (z - o[2]) ^ 2 < o[3] ^ 2 then
				return false
			end
		end
		return true
	end
	-- (the ones a bear can bring down: near its rounds, each a model of its own)
	local snaps = 0
	for _, r in F.rounds do
		if r.who == "bear" then
			for i, n in ipairs(r) do
				for k = 0, 3 do
					local a = k * 1.7 + i
					local x, z = n[1] + math.cos(a) * (18 + k * 7), n[2] + math.sin(a) * (18 + k * 7)
					local y = land.top(x, z)
					local free = land.isLand(x, z) and wood(x, z, y) and y < 60
					for _, p in land.paths do
						if Land.onPath(p, x, z) < p.w / 2 + 4 then
							free = false
						end
					end
					if free then
						B.group("SnapPine")
						pine(B, V(x, y, z), 32 + hash(x, z) * 16, hash(z, x))
						snaps += 1
					end
				end
			end
		end
	end
	F.snaps = snaps
	B.group("Wood")
	Props.scatter(land, -760, -760, 760, 760, 560, 23, wood, function(x, y, z, h)
		if h < 0.8 or y > 62 then
			-- (thicker in drifts, thin between them)
			pine(B, V(x, y, z), (if y > 62 then 24 else 32) + h * 30, hash(z, x, 3))
		elseif h < 0.88 then
			B.put("Trunk", V(x, y + 7, z), V(2.6, 16, 2.6), C(96, 86, 90), M.Wood, true, A(0.1, h * 20, 0.06))
			B.put("Branch", V(x + 2, y + 12, z), V(7, 0.9, 0.9), C(96, 86, 90), M.Wood, false, A(0, h * 31, 0.5))
		elseif h < 0.95 then
			Props.rocks(B, V(x, y, z), 9 + h * 7, ROCK, SNOW)
		else
			B.put("FallenLog", V(x, y + 1.6, z), V(3.4, 3.4, 26), BARK, M.Wood, true, A(0, h * 40, 0))
			B.put("SnowCap", V(x, y + 3.5, z), V(3, 0.7, 25), SNOW, M.Snow, false, A(0, h * 40, 0))
		end
	end)
	-- (the thick of it: stands of close young pines, everywhere but on the paths and the open places)
	Props.scatter(land, -740, -740, 740, 740, 1900, 91, function(x: number, z: number, y: number): boolean
		if y > 62 or not wood(x, z, y) then
			return false
		end
		return hash(math.floor(x / 74), math.floor(z / 74), 9) > 0.34 -- (in drifts, with glades between them)
	end, function(x, y, z, h)
		local tall = 27 + h * 25
		local tint = NEEDLE:Lerp(C(74, 108, 118), hash(x, z, 2))
		B.put("Trunk", V(x, y + tall * 0.12, z), V(1.9, tall * 0.3, 1.9), BARK, M.Wood, true)
		B.put("Pine", V(x, y + tall * 0.4, z), V(tall * 0.29, tall * 0.44, tall * 0.29), tint, M.LeafyGrass, false, A(0, h * 40, 0), { shadow = true })
		B.put("Pine", V(x, y + tall * 0.78, z), V(tall * 0.16, tall * 0.38, tall * 0.16), tint:Lerp(SNOW, 0.2), M.LeafyGrass, false, A(0, h * 40 + 0.7, 0))
	end)
	Props.scatter(land, -720, -720, 720, 720, 250, 57, function(x, z, y)
		return y > 12 and y < 62
	end, function(x, y, z, h)
		if h < 0.62 then
			B.put("SnowBank", V(x, y - 0.1, z), V(14 + h * 18, 2.4, 9 + h * 9), SNOW:Lerp(SHADE, h * 0.7), M.Snow, false, A(0.05, h * 23, 0.06))
		elseif h < 0.86 then
			Props.bush(B, V(x, y, z), 5 + h * 3, C(96, 122, 132))
		else
			B.put("IceTooth", V(x, y + 2, z), V(2.6, 7 + h * 3, 2.4), C(170, 224, 246), M.Ice, false, A(0.25, h * 17, 0.2), { clear = 0.14 })
		end
	end)

	-- ── the fires (the play lights them and puts them out) and the pyre on the hill ──
	B.flames = {}
	for i, f in spots.fires do
		B.group("Fire" .. i)
		B.flames[i] = F.fire(B, if f[4] and land.roofed(f[1], f[2]) then under(f[1], f[2]) else on(f[1], f[2]), f[3] == true)
	end
	B.group("Beacon")
	do
		local at = on(HILL.x, HILL.z, 9)
		local flame = B.put("Flame", at, V(8, 15, 8), FIRE, M.Neon, false, A(0.12, 0.7, 0.08), { clear = 1 })
		B.lamp(flame, FIRE, 60, 0)
		B.beacon = flame
	end
end

function F.cameras(shot: any, _sign: any): (any, any, any)
	local root = Instance.new("Model")
	root.Name = "RedForest"
	local B = Land.builder(root, V(0, 0, 0))
	F.hall(B)
	F.build(B)
	local front = root:FindFirstChild("HallFront")
	if front then
		front:Destroy()
	end
	local land = F.land()
	local function at(x, z, up)
		return V(x, land.floor(x, z) + up, z)
	end
	-- (its sky is drawn by each screen: client/RedForestView)
	require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("RedSky")).build(root, V(0, 10, 0))
	print(string.format("  red forest: %d parts, %d real lights, ground %.2f million studs squared, %d trees to break", B.count, B.lights, land.area / 1e6, F.snaps))
	return root, nil, {
		shot("in", at(0, 664, 7), at(0, 480, 20)), shot("glade", at(40, 610, 9), at(-20, 480, 14)), shot("lake", at(90, 330, 12), at(300, 100, 6)), shot("ravine", at(-190, 160, 8), at(-330, 210, 30)),
		shot("log", at(-240, 330, 10), at(-330, 110, 6)), shot("hill", at(-20, 30, 10), at(-60, -196, 14)), shot("top", at(-60, -140, 9), at(200, 100, 20)), shot("ruins", at(520, -140, 12), at(460, -240, 12)),
		shot("camp", at(262, -450, 26), at(262, -580, 12)), shot("den", at(-400, -330, 12), at(-580, -380, 14)), shot("cave", at(-560, 506, 7), at(-620, 498, 6), 80),
		shot("air", V(700, 620, 1150), V(0, 10, 0), 58, { far = true }), shot("map", V(1, 1900, 1), V(0, 0, 0), 58, { far = true }),
	}
end

return F
