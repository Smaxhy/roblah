--[[
	JEJU (BitLeveling, server): the ground of the arc "The Mountain Wakes". Built only while that arc
	is on (server/HunterLive/IslandArcs), taken away after it. The place is real; what happens on it
	here is this game's own (nothing of canon's is re-enacted, none of its names are used).

	About twenty-four hundred studs by seventeen hundred, a shield of terraces round one mountain:
	  south     the fishing village and its harbour, basalt columns to the east of it
	  east      stone walls and tangerine terraces, then the Dawn Crown: a ring of cliffs in the sea
	  north     the crescent beach, the pony pasture, the falls that drop into the sea
	  west      the lava tube (the Dragon's Throat), small cinder hills, the cape and its light
	  the peak  a stair up the south face to the crater and its lake
	  five grandfathers, each forty feet of basalt, look out over all of it

	The same shape of module as SaltwindIsland: Island.land(), .spots, .rounds, .places, .seals, .build.
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local pi = math.pi
local hash = Land.hash

local Island: any = { id = "jeju", name = "Jeju", half = { 1316, 980 } }

local PEAK = { x = 0, z = -150 }
local BASALT, WARM = C(74, 78, 86), C(112, 104, 100)
local STONE = C(96, 100, 104)
local OREUM = { { -500, 372, 104, 44 }, { -800, -40, 118, 52 }, { -640, -440, 112, 46 }, { 330, -480, 128, 40 }, { 700, 300, 118, 50 }, { 560, -230, 112, 46 }, { -250, 590, 72, 26 }, { 250, 610, 66, 24 } }

local function far(x: number, z: number): number
	return math.sqrt(((x - PEAK.x) / 1.32) ^ 2 + (z - PEAK.z) ^ 2)
end

-- (how high the mountain stands, by how far from its middle; and the other way round)
local PROFILE = { { 440, 40 }, { 380, 70 }, { 320, 108 }, { 260, 154 }, { 205, 208 }, { 155, 262 }, { 112, 304 } }
local function heightAt(r: number): number
	for i = 2, #PROFILE do
		local a, b = PROFILE[i - 1], PROFILE[i]
		if r >= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((a[1] - r) / (a[1] - b[1]), 0, 1)
		end
	end
	return PROFILE[#PROFILE][2]
end

-- ── the shape ─────────────────────────────────────────────────────────────────
local function inside(x: number, z: number): number
	local d = Land.blob(x, z, 0, -40, 1204, 820)
	d = Land.join(d, Land.blob(x, z, -1090, 240, 180, 116), 70)
	d = Land.join(d, Land.blob(x, z, 1070, -120, 186, 176), 50)
	d = math.min(d, -Land.blob(x, z, 0, 900, 250, 232)) -- the harbour
	d = math.min(d, -Land.blob(x, z, 760, -760, 250, 170, 0.4)) -- the crescent
	d = math.min(d, -Land.blob(x, z, -1180, -150, 190, 130)) -- the west bay
	d = math.min(d, -Land.blob(x, z, 1130, 200, 190, 100, -0.3)) -- behind the Dawn Crown
	return d + Land.roll(x, z, 84, 3) * 15 + Land.roll(x, z, 33, 6) * 7
end
local function raise(x: number, z: number, d: number): number
	local h = if d < 34 then 2 elseif d < 64 then 9 else 13 + math.min(26, (d - 64) * 0.07) + Land.roll(x, z, 104, 5) * 5
	-- the cinder hills
	for _, o in OREUM do
		local r = math.sqrt((x - o[1]) ^ 2 + (z - o[2]) ^ 2)
		if r < o[3] then
			h += o[4] * (if r < 20 then 0.7 else 1 - (r - 20) / (o[3] - 20))
		end
	end
	-- the roof of the lava tube
	local ridge = Land.blob(x, z, -424, 76, 146, 200, 0.35)
	if ridge > 0 then
		h = math.max(h, 58 + math.min(26, ridge * 0.6))
	end
	-- sea cliffs: the falls, the divers' head, the cape
	local falls = Land.blob(x, z, -190, -690, 190, 112)
	if falls > 0 and d > 22 then
		h = math.max(h, 42 + math.min(10, falls * 0.4))
	end
	local head = Land.blob(x, z, -640, 560, 126, 84)
	if head > 0 and d > 10 then
		h = math.max(h, 38 + math.min(10, head * 0.3))
	end
	local cape = Land.blob(x, z, -1090, 240, 150, 86)
	if cape > 0 and d > 12 then
		h = math.max(h, 34)
	end
	-- the Dawn Crown: a ring of cliffs with a bowl of grass in it
	local cr = math.sqrt((x - 1070) ^ 2 + (z + 120) ^ 2)
	if cr < 148 and d > 4 then
		h = if cr < 74 then 50 else 100 + math.sin(math.atan2(z + 120, x - 1070) * 5) * 13 - math.max(0, cr - 112) * 0.9
	end
	-- the mountain
	local r = far(x, z)
	if r < 440 then
		local a = math.atan2(x - PEAK.x, z - PEAK.z)
		local rough = Land.roll(x, z, 56, 8) * 11 + math.sin(a * 6 + 1) * 6
		h = math.max(h, if r < 100 then 234 else heightAt(r) + rough * math.min(1, (r - 96) / 80))
	end
	return h
end
local KINDS = {
	sand = { top = C(236, 218, 176), alt = C(220, 198, 150), mat = M.Sand, rock = C(120, 114, 110) },
	basalt = { top = C(88, 92, 98), alt = C(70, 74, 82), mat = M.Basalt, rock = C(66, 70, 78), side = M.Basalt },
	grass = { top = C(112, 164, 88), alt = C(92, 144, 82), mat = M.Grass, rock = C(98, 98, 98), side = M.Slate },
	meadow = { top = C(188, 186, 126), alt = C(158, 170, 106), mat = M.Grass, rock = C(102, 100, 98), side = M.Slate },
	forest = { top = C(76, 126, 78), alt = C(62, 108, 72), mat = M.LeafyGrass, rock = C(90, 90, 92), side = M.Slate },
	scree = { top = C(126, 122, 108), alt = C(104, 104, 102), mat = M.Slate, rock = C(84, 86, 92), side = M.Basalt },
	frost = { top = C(236, 242, 248), alt = C(206, 216, 226), mat = M.Snow, rock = C(92, 96, 106), side = M.Basalt },
	crater = { top = C(82, 78, 82), alt = C(104, 92, 88), mat = M.Slate, rock = C(74, 72, 80), side = M.Basalt },
}
local function kindOf(x: number, z: number, y: number, d: number): string
	local r = far(x, z)
	if r < 104 then
		return "crater"
	elseif y > 214 then
		return "frost"
	elseif y > 140 and r < 400 then
		return "scree"
	elseif y > 62 and r < 420 then
		return "forest"
	end
	if y < 8 then
		return if (z > 420 and math.abs(x) < 260) or (z < -430 and x > 380) then "sand" else "basalt"
	end
	for _, o in OREUM do
		if (x - o[1]) ^ 2 + (z - o[2]) ^ 2 < (o[3] + 14) ^ 2 then
			return "meadow"
		end
	end
	return if Land.roll(x, z, 130, 12) > 0.42 then "meadow" else "grass"
end

-- ── the ways ──────────────────────────────────────────────────────────────────
local DIRT, STONEWAY, STAIR = C(164, 142, 110), C(132, 130, 126), C(116, 112, 112)
local paths = {
	{ id = "village", w = 26, look = STONEWAY, mat = M.Cobblestone, nodes = { { 0, 5, 668 }, { 0, 10, 590 }, { 0, 18, 490 } } },
	{ id = "stair", w = 22, look = STAIR, mat = M.Slate, nodes = { { 0, 18, 490 }, { -64, 34, 390 }, { 60, 50, 300 }, { -80, 76, 226 }, { 96, 112, 166 }, { -92, 150, 104 }, { 88, 188, 46 }, { -66, 218, 2 }, { 0, 234, -56 }, { 0, 234, -110 } } },
	{ id = "east", w = 20, look = DIRT, nodes = { { 0, 18, 490 }, { 170, 18, 476 }, { 320, 26, 440 }, { 452, 34, 420 }, { 600, 34, 404 }, { 790, 34, 180 }, { 850, 42, -30 }, { 912, 50, -112 }, { 996, 50, -120 }, { 1060, 50, -120 } } },
	{ id = "north", w = 18, look = DIRT, nodes = { { 850, 42, -30 }, { 740, 42, -250 }, { 640, 26, -400 }, { 590, 10, -520 }, { 470, 18, -560 }, { 330, 42, -590 }, { 90, 42, -600 }, { -60, 50, -606 }, { -180, 50, -612 } } },
	{ id = "beach", w = 18, look = C(226, 206, 160), mat = M.Sand, plain = true, nodes = { { 590, 10, -520 }, { 640, 2, -590 } } },
	{ id = "pasture", w = 16, look = DIRT, nodes = { { 330, 42, -590 }, { 330, 66, -500 } } },
	{ id = "falls", w = 16, look = STAIR, mat = M.Slate, nodes = { { -60, 50, -606 }, { -50, 26, -700 }, { -110, 2, -776 }, { -200, 2, -790 } } },
	{ id = "west", w = 18, look = DIRT, nodes = { { -180, 50, -612 }, { -380, 42, -540 }, { -520, 42, -400 }, { -640, 42, -260 }, { -600, 42, -110 }, { -720, 34, 60 }, { -830, 34, 170 }, { -980, 34, 226 }, { -1120, 34, 244 } } },
	{ id = "coast", w = 20, look = DIRT, nodes = { { 0, 18, 490 }, { -170, 18, 460 }, { -340, 26, 470 }, { -520, 26, 500 }, { -640, 34, 380 }, { -640, 26, 260 }, { -720, 34, 200 }, { -830, 34, 170 } } },
	{ id = "divers", w = 16, look = STAIR, mat = M.Slate, nodes = { { -340, 26, 470 }, { -430, 10, 570 }, { -500, 2, 632 } } },
	-- under the ground
	{ id = "throat", w = 26, cave = 28, look = C(140, 126, 118), mat = M.Slate, nodes = { { -640, 26, 260 }, { -540, 26, 200 }, { -440, 28, 130 }, { -396, 30, 60 }, { -470, 34, -40 }, { -600, 42, -110 } } },
	{ id = "cave", w = 16, cave = 18, look = C(120, 112, 104), mat = M.Slate, nodes = { { -500, 3, 632 }, { -610, 3, 566 } } },
}
local rooms = {
	{ id = "throat", x = -392, z = 64, rx = 84, rz = 72, floor = 30, height = 40 },
	{ id = "cave", x = -628, z = 556, rx = 56, rz = 40, floor = 3, height = 26 },
}
local pads = {
	{ x = 0, z = 590, r = 116, y = 10 }, -- the village
	{ x = 0, z = 478, r = 40, y = 18 }, -- its grandfather
	{ x = 452, z = 424, r = 46, y = 34 }, -- the orchard's
	{ x = 850, z = -50, r = 46, y = 42 }, -- the dawn's
	{ x = -190, z = -622, r = 46, y = 50 }, -- the falls'
	{ x = -830, z = 176, r = 50, y = 34 }, -- the west's
	{ x = 1070, z = -120, r = 66, y = 50 }, -- the bowl of the Dawn Crown
	{ x = 330, z = -470, r = 52, y = 66 }, -- the pony pasture, up on its hill
	{ x = 640, z = -590, r = 44, y = 2 }, -- the crescent beach
	{ x = 0, z = -150, r = 98, y = 234 }, -- the crater
	{ x = 0, z = -150, r = 40, y = 234 },
}

local made: any = nil
function Island.land(pace: (() -> ())?): any
	if not made then
		made = Land.new({
			half = Island.half, cell = 28, step = 8, shore = 2, bed = -4,
			crags = 0.26,
			inside = inside, raise = raise, kind = kindOf, kinds = KINDS,
			paths = paths, rooms = rooms, pads = pads,
			skylights = { { x = -420, z = 84, r = 40 } },
			cave = { top = C(134, 122, 118), mat = M.Slate, roof = C(118, 106, 106) },
		}, pace)

	end
	return made
end

-- the water stops here, short of the mainland and of Tokyo's hills
Island.east, Island.north = 1500, -3300
Island.spots = {
	land = { 0, 722 },
	boat = { 9, 756 },
	camp = { 0, 590 },
	campSpawns = { { -150, 480 }, { 160, 500 }, { 60, 420 }, { -80, 440 } },
	fires = { { -58, 612 }, { 70, 566 }, { -40, 520 } },
	statues = { { 0, 470, "the Harbour Grandfather" }, { 452, 440, "the Orchard Grandfather" }, { 850, -66, "the Dawn Grandfather" }, { -196, -640, "the Falls Grandfather" }, { -846, 186, "the West Grandfather" } },
	stones = { { -384, 50, "the Dragon's Throat" }, { 1076, -120, "the Dawn Crown" }, { 648, -596, "the crescent beach" }, { 330, -470, "the pony pasture" }, { -640, 552, "the divers' cave" } },
	people = { { -620, 566 }, { 560, 330 }, { -196, -786 } },
	light = { -1128, 250 },
	chests = { { -392, 108 }, { -664, 548 }, { -214, -792 }, { 1104, -160 }, { 0, -232 } },
	packs = { { 700, 250 }, { -560, -330 }, { 200, -600 }, { -740, 80 } },
	hearts = { { 60, 300 }, { 96, 166 }, { 88, 46 } }, -- on the stair, in order
	crater = { 0, -150 },
	front = { nest = { -64, 390 }, queen = { 88, 46 } }, -- where the relief runner takes you
	runner = { -26, -12 },
	bossFrom = { 0, -196 },
	peak = { 0, -150 },
}
Island.rounds = {
	{ { 170, 476 }, { 320, 440 }, { 452, 420 }, { 600, 404 } },
	{ { 790, 180 }, { 850, -30 }, { 740, -250 } },
	{ { 590, -520 }, { 330, -590 }, { 90, -600 } },
	{ { -380, -540 }, { -520, -400 }, { -640, -260 } },
	{ { -720, 60 }, { -830, 170 }, { -980, 226 } },
	{ { -170, 460 }, { -340, 470 }, { -520, 500 } },
	{ { -540, 200 }, { -440, 130 }, { -396, 60 } },
}
Island.places = {
	{ "Station", "land" }, { "Village", "camp" }, { "Orchard", "statues", 2 }, { "Dawn Crown", "stones", 2 }, { "Crescent beach", "stones", 3 },
	{ "Pony pasture", "stones", 4 }, { "Falls", "statues", 4 }, { "Lava tube", "stones", 1 }, { "Cape light", "light" }, { "Divers' cave", "stones", 5 }, { "Crater", "crater" },
}

-- ── a grandfather: a brimmed cap, wide eyes, hands on the belly (basalt, `h` tall) ───────────
function Island.grandfather(B: any, at: Vector3, h: number, turn: number): BasePart
	local cf = CFrame.new(at) * A(0, turn, 0)
	local function put(n, x, y, z, w, t, d, c, m, solid, tw): BasePart
		return B.put(n, cf:PointToWorldSpace(V(x * h, y * h, z * h)), V(w * h, t * h, d * h), c, m or M.Basalt, solid == true, A(0, turn, 0) * (tw or CFrame.identity), { shadow = h > 20 and t > 0.2 })
	end
	local dark = STONE:Lerp(C(40, 42, 50), 0.4)
	put("Grandfather", 0, 0.28, 0, 0.42, 0.56, 0.34, STONE, nil, true)
	put("Grandfather", 0, 0.7, 0, 0.36, 0.32, 0.32, STONE:Lerp(C(255, 255, 255), 0.05), nil, true)
	put("Shoulder", 0, 0.5, 0, 0.5, 0.12, 0.36, STONE:Lerp(dark, 0.3))
	B.drum("Brim", cf:PointToWorldSpace(V(0, h * 0.87, 0)), h * 0.54, h * 0.05, dark, M.Basalt, true, { shadow = h > 20 })
	B.drum("Cap", cf:PointToWorldSpace(V(0, h * 0.93, 0)), h * 0.36, h * 0.1, dark, M.Basalt, true)
	B.drum("Cap", cf:PointToWorldSpace(V(0, h * 0.99, 0)), h * 0.26, h * 0.06, dark, M.Basalt, true)
	put("Nose", 0, 0.675, 0.19, 0.085, 0.15, 0.09, STONE:Lerp(C(255, 255, 255), 0.12))
	put("Nose", 0, 0.62, 0.2, 0.13, 0.05, 0.1, STONE:Lerp(C(255, 255, 255), 0.12))
	put("Mouth", 0, 0.565, 0.17, 0.19, 0.03, 0.03, dark)
	put("Hand", -0.1, 0.36, 0.17, 0.2, 0.09, 0.07, dark, nil, false, A(0, 0, 0.2))
	put("Hand", 0.08, 0.27, 0.17, 0.2, 0.09, 0.07, dark, nil, false, A(0, 0, 0.12))
	for s = -1, 1, 2 do
		put("Arm", s * 0.215, 0.36, 0.04, 0.05, 0.28, 0.2, dark)
		put("Socket", s * 0.1, 0.74, 0.16, 0.15, 0.12, 0.03, dark)
	end
	local eye = nil
	for s = -1, 1, 2 do
		eye = put("Eye", s * 0.1, 0.74, 0.175, 0.095, 0.075, 0.05, C(150, 152, 156), M.Slate)
	end
	return eye :: BasePart
end

local function thatch(B: any, at: Vector3, turn: number, w: number, d: number, k: number)
	-- a low house of black field stone under a rope-tied thatch
	local cf = CFrame.new(at) * A(0, turn, 0)
	local function f(x, y, z)
		return cf:PointToWorldSpace(V(x, y, z))
	end
	local R = A(0, turn, 0)
	B.put("StoneHouse", f(0, 4.6, 0), V(w, 10, d), BASALT:Lerp(C(130, 128, 126), 0.25 + hash(at.X, at.Z) * 0.2), M.Slate, true, R, { shadow = true })
	B.put("Thatch", f(0, 10.6, 0), V(w + 6, 3.4, d + 6), C(196, 164, 98), M.Fabric, true, R, { shadow = true })
	B.put("ThatchTop", f(0, 13, 0), V(w + 1, 2.4, d - 1), C(210, 180, 112), M.Fabric, true, R)
	for s = -1, 1 do
		B.put("RoofRope", f(s * w * 0.32, 12.5, 0), V(0.7, 4.4, d + 6.4), C(120, 96, 62), M.Fabric, false, R)
	end
	B.put("Door", f(-w * 0.1, 4.2, d / 2 + 0.1), V(5, 7.4, 0.6), C(112, 80, 58), M.Wood, false, R)
	for s = -1, 1, 2 do
		B.put("Window", f(s * w * 0.32, 5.8, d / 2 + 0.2), V(4, 3.4, 0.5), if k % 2 == 0 then C(255, 216, 140) else C(66, 78, 88), if k % 2 == 0 then M.Neon else M.Glass, false, R)
	end
end

function Island.build(B: any, sign: any)
	local land = Island.land()
	local function on(x: number, z: number, up: number?): Vector3
		return V(x, land.top(x, z) + (up or 0), z)
	end
	local function under(x: number, z: number, up: number?): Vector3
		return V(x, land.floor(x, z) + (up or 0), z)
	end
	B.group("Land")
	land.build(B)
	Props.sea(B, land, { color = C(30, 126, 150), shelf = C(124, 164, 150), rock = C(82, 86, 94), top = C(104, 156, 88), gap = { x = 0, z = 830, r = 170 }, stacks = 18, east = Island.east, north = Island.north })
	B.group("Shore")
	Props.surf(B, land, 2)

	-- ── the harbour and the village ──
	B.group("Harbour")
	Props.pier(B, V(0, 5, 660), V(0, 5, 800), 22)
	Props.pier(B, V(-9, 5, 770), V(-70, 5, 770), 12)
	Props.boat(B, V(22, -1, 756), 0, C(70, 104, 128))
	Props.boat(B, V(-66, -1, 744), pi / 2, C(214, 150, 60))
	Props.boat(B, V(-84, -1, 806), 0.4, C(62, 122, 116))
	Props.boat(B, V(92, -1, 748), 1.9, C(180, 76, 62))
	for k = 0, 4 do
		Props.lantern(B, V(if k % 2 == 0 then 10 else -10, 5, 674 + k * 29), C(255, 214, 140), if k % 2 == 0 then 34 else nil)
	end
	Props.crates(B, V(-7, 5, 742), 0.3, 3)
	Props.sign(B, V(0, 5, 684), 0, "JEJU  ·  RELIEF LANDING", sign)
	-- the breakwater, and its little red light
	for k = 0, 7 do
		Props.rocks(B, V(120 + k * 14, -1, 812 - k * k * 2.2), 17, BASALT)
	end
	B.drum("PierLight", V(114, 11, 822), 8, 24, C(206, 68, 56), M.Concrete, true)
	B.drum("PierLamp", V(114, 25, 822), 5, 5, C(255, 220, 140), M.Neon)

	B.group("Village")
	for k, h in { { -58, 634, 0.3 }, { -96, 596, 1.2 }, { 66, 628, -0.4 }, { 104, 590, -1.3 }, { -92, 546, 1.8 }, { 92, 540, -1.9 }, { 48, 520, -2.6 }, { -46, 508, 2.7 }, { -150, 612, 1 }, { 154, 610, -1 }, { -150, 540, 1.6 }, { 156, 548, -1.6 }, { 196, 580, -1.4 }, { -200, 560, 1.4 } } do
		if land.isLand(h[1], h[2]) then
			thatch(B, on(h[1], h[2]), h[3], 24 + (k % 3) * 4, 18, k)
		end
	end
	for k = 0, 9 do
		local a = k / 10 * pi * 2
		if k % 5 ~= 2 then
			local x1, z1 = math.cos(a) * 122, 590 + math.sin(a) * 96
			local b = a + 0.5
			if land.isLand(x1, z1) and land.isLand(math.cos(b) * 122, 590 + math.sin(b) * 96) then
				Props.wall(B, land, x1, z1, math.cos(b) * 122, 590 + math.sin(b) * 96, BASALT)
			end
		end
	end
	Props.tent(B, on(28, 604), -0.8, C(236, 240, 236), true)
	Props.tent(B, on(-26, 596), 0.7, C(82, 116, 124))
	Props.crates(B, on(22, 570), 0.5, 3)
	Props.crates(B, on(-26, 566), -0.5, 3)
	Props.lantern(B, on(-15, 618), C(255, 214, 140), 46)
	Props.lantern(B, on(16, 584), C(255, 214, 140), 46)
	-- racks of drying squid, and the nets
	for k = 0, 3 do
		local at = on(-70 + k * 9, 662)
		B.put("Rack", at + V(0, 5, 0), V(8.6, 0.6, 0.6), C(140, 112, 80), M.Wood)
		B.put("RackPost", at + V(4.3, 2.6, 0), V(0.6, 5.4, 0.6), C(110, 86, 62), M.Wood)
		B.put("Drying", at + V(0, 3.6, 0), V(7, 2.4, 0.3), C(236, 214, 190), M.Fabric)
	end
	for s = -1, 1, 2 do
		Island.grandfather(B, on(s * 17, 648), 11, 0)
		Island.grandfather(B, on(s * 16, 516), 9, 0)
	end
	Props.sign(B, on(-26, 496), 0.2, "CRATER STAIR  ↑", sign)
	Props.sign(B, on(44, 500), 0.2, "ORCHARD · DAWN CROWN  →", sign)
	Props.sign(B, on(-60, 478), 0.4, "←  LAVA TUBE · CAPE", sign)

	-- ── the five grandfathers ──
	B.group("Grandfathers")
	Island.eyes = {}
	for i, s in Island.spots.statues do
		local x, z = s[1], s[2]
		local turn = math.atan2(x - PEAK.x, z - PEAK.z) -- (each looks out to sea, its back to the mountain)
		local at = on(x, z)
		B.put("Plinth", at + V(0, 1, 0), V(26, 3.4, 24), WARM, M.Slate, true, A(0, turn, 0))
		B.put("Plinth", at + V(0, 2.6, 0), V(22, 2, 20), WARM:Lerp(C(255, 255, 255), 0.08), M.Slate, true, A(0, turn, 0))
		B.group("Grandfather" .. i)
		Island.grandfather(B, at + V(0, 3.4, 0), 40, turn)
		B.group("Grandfathers")
		for k = 0, 5 do
			local a = k / 6 * pi * 2 + turn + pi / 6
			local p = at + V(math.sin(a) * 27, 0, math.cos(a) * 27)
			B.put("WardStone", V(p.X, land.top(p.X, p.Z) + 2.2, p.Z), V(3.4, 6 + hash(k, i) * 3, 2.8), BASALT, M.Basalt, true, A(0.06, a, 0.05))
		end
	end

	-- ── the orchards: rows of citrus between dry stone walls ──
	B.group("Orchard")
	for i = 0, 8 do
		for j = 0, 5 do
			local x, z = 190 + i * 44 + (j % 2) * 12, 340 + j * 42
			local y = land.top(x, z)
			local clear = y >= 8 and y < 60 and math.abs(x - 452) + math.abs(z - 440) > 54
			for _, p in land.paths do
				if not p.cave and Land.onPath(p, x, z) < p.w / 2 + 9 then
					clear = false
				end
			end
			if clear and land.isLand(x, z) and land.ledge(x, z) == y and hash(i, j) > 0.12 then
				Props.citrus(B, V(x, y, z), 15 + hash(j, i) * 5)
			end
		end
	end
	for j = 0, 4 do
		local z = 360 + j * 42
		for i = 0, 2 do
			local x = 176 + i * 140
			local mid = z + 4
			local crosses = false
			for _, p in land.paths do
				for q = 0, 6 do
					if not p.cave and Land.onPath(p, x + q * 20, mid) < p.w / 2 + 4 then
						crosses = true
					end
				end
			end
			if not crosses and land.isLand(x, mid) and land.isLand(x + 120, mid) and math.abs(x + 60 - 452) + math.abs(mid - 440) > 110 then
				Props.wall(B, land, x, mid, x + 120, mid, BASALT)
			end
		end
	end
	Props.crates(B, on(400, 392), 0.4, 3)
	thatch(B, on(540, 372), -0.6, 26, 18, 2)
	thatch(B, on(556, 440), -1.2, 24, 18, 1)

	-- ── the Dawn Crown: a ring of standing stones round the heartstone's bed, open to the sunrise ──
	B.group("DawnCrown")
	do
		local cx, cz = 1076, -120
		for k = 0, 11 do
			local a = k / 12 * pi * 2 + 0.26
			local x, z = cx + math.cos(a) * 46, cz + math.sin(a) * 44
			local h = 15 + hash(k, 77) * 9
			if Land.onPath(land.paths[1], x, z) > 12 and land.top(x, z) < 60 and math.abs(land.top(x, z) - land.top(cx, cz)) < 5 and k ~= 5 and k ~= 6 then
				local at = on(x, z)
				B.put("WardStone", at + V(0, h / 2 - 1, 0), V(6.4, h, 4.4), BASALT:Lerp(C(132, 134, 140), hash(k, 5) * 0.35), M.Basalt, true, A(0.04, -a, 0.05), { shadow = true })
				if k % 3 ~= 1 then
					B.put("Moss", at + V(0, h - 1, 0), V(6.8, 1.2, 4.8), C(112, 160, 92), M.Grass, false, A(0.04, -a, 0.05))
				end
			end
			-- wild azaleas along the foot of the cliffs
			local fx, fz = cx - 6 + math.cos(a + 0.2) * 60, cz + math.sin(a + 0.2) * 58
			if math.abs(land.top(fx, fz) - land.top(cx, cz)) < 5 then
				fx, fz = land.settle(fx, fz, 7)
				Props.azalea(B, on(fx, fz), 6 + hash(k, 9) * 4, if k % 2 == 0 then C(230, 132, 164) else C(244, 176, 196))
			end
		end
		B.drum("Dais", on(cx, cz, 0.3), 30, 1.6, WARM, M.Slate, true)
		B.drum("Dais", on(cx, cz, 1.4), 20, 1.4, WARM:Lerp(C(255, 255, 255), 0.12), M.Slate, true)
	end

	-- ── the pasture walls, the turbines on the west shore ──
	B.group("Fields")
	for _, w in { { 250, -520, 300, -430 }, { 360, -420, 420, -470 }, { 220, -640, 400, -650 }, { 700, 120, 700, 230 }, { 560, 180, 690, 170 }, { -300, 520, -200, 510 }, { -760, 260, -700, 330 }, { -560, 460, -460, 440 }, { -420, -480, -330, -500 }, { 740, -120, 760, -30 } } do
		if land.isLand(w[1], w[2]) and land.isLand(w[3], w[4]) then
			Props.wall(B, land, w[1], w[2], w[3], w[4], BASALT)
		end
	end
	for k, p in { { -930, 60 }, { -960, -300 }, { -860, 330 } } do
		if land.isLand(p[1], p[2]) then
			local at = on(p[1], p[2])
			B.drum("Turbine", at + V(0, 48, 0), 6, 96, C(240, 244, 246), M.Metal, true, { shadow = true })
			B.put("Nacelle", at + V(0, 97, 2), V(6, 6, 13), C(230, 234, 238), M.Metal)
			B.put("Hub", at + V(0, 97, 9), V(5, 5, 2.4), C(214, 220, 226), M.Metal)
			for b = 0, 2 do
				local a = b * pi * 2 / 3 + k
				B.put("Blade", at + V(math.cos(a) * 24, 97 + math.sin(a) * 24, 9.4), V(4, 46, 0.9), C(246, 248, 250), M.Metal, false, A(0, 0, a - pi / 2))
			end
		end
	end

	-- ── the green ──
	B.group("Green")
	Props.scatter(land, -1240, -900, 1240, 900, 390, 17, function(x, z, y)
		return y >= 8 and y < 62 and not (x > 170 and x < 620 and z > 320 and z < 620)
	end, function(x, y, z, h)
		if h < 0.36 then
			Props.pine(B, V(x, y, z), 20 + h * 40, C(58, 108, 76))
		elseif h < 0.56 then
			Props.leafy(B, V(x, y, z), 18 + h * 10, C(94, 148, 76))
		elseif h < 0.72 then
			if h < 0.64 then
				Props.azalea(B, V(x, y, z), 7 + h * 4, C(226, 128, 160))
			else
				Props.bush(B, V(x, y, z), 7 + h * 4, C(104, 152, 80))
			end
		elseif h < 0.86 then
			B.put("Pampas", V(x, y + 3, z), V(6 + h * 4, 6, 6 + h * 3), C(226, 206, 150), M.LeafyGrass, false, A(0, h * 9, 0))
		else
			Props.rocks(B, V(x, y, z), 8 + h * 8, BASALT, C(104, 156, 88))
		end
	end)
	Props.scatter(land, -560, -560, 560, 260, 190, 41, function(x, z, y)
		return y >= 58 and y < 210 and far(x, z) > 130
	end, function(x, y, z, h)
		if h < 0.64 and y < 140 then
			Props.pine(B, V(x, y, z), 22 + h * 24, C(48, 96, 74))
		elseif h < 0.8 and y < 120 then
			Props.azalea(B, V(x, y, z), 8, C(226, 128, 160))
		else
			Props.rocks(B, V(x, y, z), 9 + h * 8, C(86, 88, 94))
		end
	end)

	-- ── along the ways ──
	B.group("Wayside")
	Props.trail(B, land, {
		step = 26, stone = C(96, 98, 104), skip = { village = true },
		turf = function(x: number, z: number): Color3
			local K = KINDS[land.kindAt(x, z) or "grass"]
			return K.top:Lerp(K.alt, 0.3 + hash(x, z, 9) * 0.5)
		end,
		grow = function(at: Vector3, h: number, x: number, z: number)
			local kind = land.kindAt(x, z)
			if kind == "forest" then
				if h < 0.5 then
					Props.fern(B, at, 5 + h * 7, C(74, 128, 74), 3)
				else
					Props.azalea(B, at, 4 + h * 3, C(226, 128, 160))
				end
			elseif kind == "scree" or kind == "frost" or kind == "crater" or kind == "basalt" then
				Props.rocks(B, at, 3 + h * 4, C(86, 88, 94), nil, false)
			elseif kind == "meadow" then
				Props.tuft(B, at, 3 + h * 2.4, C(214, 198, 138), if h > 0.7 then C(244, 236, 216) else nil)
			elseif kind == "sand" then
				B.put("Driftwood", at + V(0, 0.4, 0), V(5 + h * 6, 0.9, 1.1), C(168, 146, 118), M.Wood, false, A(0.05, h * 19, 0.08))
			else
				Props.tuft(B, at, 2.8 + h * 2, C(112, 168, 84), if h > 0.5 then (if h > 0.75 then C(255, 214, 90) else C(244, 170, 190)) else nil)
			end
		end,
	})

	-- ── the coast: ranks of basalt columns, arches, stacks ──
	B.group("Coast")
	for k, p in { { 340, 690 }, { 410, 668 }, { 484, 640 }, { 560, 606 }, { 636, 566 }, { -760, 480 }, { -820, 440 }, { -330, 690 } } do
		local x, z = p[1], p[2]
		local out = math.atan2(x, z + 40)
		Props.columns(B, V(x, 0, z), 6, 12, 30 + (k % 3) * 8, out, BASALT)
		Props.columns(B, V(x + math.sin(out) * 14, 0, z + math.cos(out) * 14), 5, 12, 17 + (k % 2) * 6, out, BASALT:Lerp(C(120, 122, 126), 0.2))
	end
	Props.arch(B, V(860, 0, 520), 70, 52, 0.7, C(84, 88, 96), C(104, 156, 88))
	Props.arch(B, V(-980, 0, -420), 60, 46, -0.6, C(84, 88, 96), C(104, 156, 88))
	Props.stack(B, V(-300, 0, 800), 34, 92, C(88, 92, 98), C(104, 156, 88))
	Props.stack(B, V(-344, 0, 830), 22, 46, C(96, 98, 104), nil)
	Props.stack(B, V(1240, 0, -300), 48, 76, C(88, 92, 98), C(104, 156, 88))

	-- ── the falls ──
	B.group("Falls")
	local lip = land.ledge(-196, -740)
	Props.columns(B, V(-196, 0, -756), 13, 10, math.max(40, lip), 0, BASALT)
	for k = -3, 3 do
		B.put("Cascade", V(-196 + k * 3.6, 25, -764 - (k % 2)), V(3.8, 52 - math.abs(k) * 2, 2.2), C(206, 240, 244):Lerp(C(120, 206, 220), (k % 2) * 0.6), M.Glass, false, nil, { clear = 0.22 })
	end
	B.put("Plunge", V(-196, 2.35, -778), V(52, 0.7, 24), C(90, 190, 204), M.Glass, false, nil, { clear = 0.15 })
	B.put("Foam", V(-196, 3, -768), V(28, 1.8, 6), C(240, 250, 250), M.SmoothPlastic, false, nil, { clear = 0.3 })

	-- ── the cape and its light ──
	B.group("Cape")
	local cape = Island.spots.light
	Island.capeLamp = Props.lighthouse(B, on(cape[1] - 20, cape[2]), 62, C(66, 110, 156), false)
	thatch(B, on(cape[1] + 34, cape[2] + 24), 2.6, 24, 16, 1)

	-- ── the Dragon's Throat and the divers' cave ──
	B.group("Throat")
	for k = 1, 14 do
		local a = k / 14 * pi * 2
		local x, z = -392 + math.cos(a) * 70, 64 + math.sin(a) * 60
		if land.roofed(x, z) then
			local free = true
			for _, p in land.paths do
				if p.cave and Land.onPath(p, x, z) < p.w / 2 + 6 then
					free = false
				end
			end
			if free then
				Props.columns(B, under(x, z), 2, 7, 24, a, C(84, 80, 88))
				if k % 3 == 0 then
					B.put("Ember", under(x * 0.985, z, 0.6), V(9, 1.2, 7), C(255, 116, 44), M.Neon, false, A(0, a, 0))
				end
			end
		end
	end
	for k, p in { { -540, 200 }, { -440, 130 }, { -392, 34 }, { -470, -40 }, { -620, 562 }, { -590, 236 }, { -330, 96 }, { -550, -80 } } do
		local l = B.put("ThroatLight", under(p[1] + 11, p[2] + 6, 4.6), V(3.2, 12, 3.2), if k == 5 then C(130, 226, 226) else C(255, 156, 84), M.Neon, false, A(0.3, k, 0.3))
		B.lamp(l, l.Color, 60, 2.6)
	end
	-- the throat's own teeth: a ring of basalt fangs closing over the heartstone, and the seam of
	-- fire that runs to it over the floor
	do
		local tx, tz = -384, 50
		for k = 0, 9 do
			local a = k / 10 * pi * 2
			local x, z = tx + math.cos(a) * 24, tz + math.sin(a) * 24
			local free = true
			for _, p in land.paths do
				if p.cave and Land.onPath(p, x, z) < p.w / 2 + 4 then
					free = false
				end
			end
			if free then
				local h = 20 + hash(k, 77) * 12
				local foot = under(x, z)
				local tip = V(tx + math.cos(a) * 11, foot.Y + h, tz + math.sin(a) * 11)
				local mid = foot:Lerp(tip, 0.55) + V(math.cos(a) * 3, 0, math.sin(a) * 3)
				for i, s in { { foot - V(0, 1.5, 0), mid, 6 }, { mid, tip, 3.6 } } do
					B.put("Fang", (s[1] + s[2]) / 2, V(s[3], s[3] * 0.9, (s[2] - s[1]).Magnitude + 2), C(66, 66, 76):Lerp(C(150, 120, 104), (i - 1) * 0.3), M.Basalt, i == 1, CFrame.lookAt(Vector3.zero, s[2] - s[1]))
				end
			end
		end
		local from = V(tx, 0, tz)
		for k, q in { { -372, 74 }, { -350, 86 }, { -336, 104 }, { -372, 24 }, { -352, 8 } } do
			local start = if k == 4 then V(tx, 0, tz) else from
			local to = V(q[1], 0, q[2])
			local c = (start + to) / 2
			B.put("FireSeam", under(c.X, c.Z, 0.12), V(2.6 + (k % 3) * 0.8, 0.5, (to - start).Magnitude + 2), C(255, 116, 44), M.Neon, false, A(0, math.atan2(to.X - start.X, to.Z - start.Z), 0))
			B.put("SeamCrust", under(c.X, c.Z, 0.02), V(8, 0.4, (to - start).Magnitude + 5), C(52, 48, 54), M.Basalt, false, A(0, math.atan2(to.X - start.X, to.Z - start.Z), 0))
			from = to
		end
	end
	-- (the tube's own shape: arches of cooled rock with the heat still in their seams)
	Props.vault(B, land, rooms[1], { ribs = 8, turn = 0.35, color = C(76, 74, 84), vein = C(255, 122, 52), thick = 7, steps = { { 0.92, 2.6, 13 } }, stepColor = C(92, 86, 92), mat = M.Basalt })
	Props.tunnels(B, land, { every = 40, color = C(70, 70, 80), vein = C(255, 122, 52), mat = M.Basalt })
	Props.vault(B, land, rooms[2], { ribs = 6, turn = 0.2, color = C(88, 92, 100), vein = C(96, 214, 220), thick = 4.5, steps = {}, stepColor = C(92, 86, 92), mat = M.Basalt })
	B.put("CavePool", under(-640, 540, 0.3), V(44, 0.6, 22), C(70, 190, 206), M.Glass, false, nil, { clear = 0.12 })

	-- ── the stair and the crater ──
	B.group("Crater")
	for k = 0, 13 do
		local a = k / 14 * pi * 2 + 0.22
		local x, z = PEAK.x + math.sin(a) * 146, PEAK.z + math.cos(a) * 110
		if math.abs(math.sin(a / 2)) > 0.22 then
			B.put("RimTooth", V(x, land.ledge(x, z) - 6, z), V(26, 56 + (k * 7) % 20, 18), C(88, 92, 102), M.Basalt, true, A(0.08, a, 0.1), { shadow = true })
			B.put("RimSnow", V(x, land.ledge(x, z) + 23 + ((k * 7) % 20) / 2, z), V(21, 2.4, 14), C(240, 246, 250), M.Snow, false, A(0.08, a, 0.1))
		end
	end
	for k = 0, 15 do
		local a = k * 2.399 + 0.3
		local r = 150 + (k * 47) % 190
		local x, z = PEAK.x + math.sin(a) * r * 1.32, PEAK.z + math.cos(a) * r
		local clear = true
		for _, p in land.paths do
			if Land.onPath(p, x, z) < p.w / 2 + 34 then
				clear = false
			end
		end
		if clear then
			local y = land.ledge(x, z)
			Props.crag(B, V(x, y - 4, z), 46 + (k % 4) * 9, 40 + (k % 3) * 14, C(88, 92, 100), M.Basalt, if y > 180 then C(238, 244, 250) else nil)
		end
	end
	-- the lake: shallow over black rock, its middle walked on
	B.drum("CraterLake", V(0, 234.5, -186), 96, 0.8, C(72, 196, 214), M.Glass, false, { clear = 0.12 })
	for k = 0, 15 do
		local a = k / 16 * pi * 2
		Props.rocks(B, V(math.cos(a) * 52, 233.4, -186 + math.sin(a) * 50), 5 + (k % 3) * 2, C(76, 78, 88), nil, false)
	end
	-- the drake's perch behind the water: ranks of basalt, a molten heart held between them, and the
	-- floor cracked with fire all the way out to the walls
	for k = -2, 2 do
		local h = 50 - math.abs(k) * 11
		local x, z = k * 13, -248 + math.abs(k) * 4
		if land.isLand(x, z) then
			Props.columns(B, V(x, land.floor(x, z) - 1, z), 3, 7, h, k * 0.4, C(66, 66, 76):Lerp(C(96, 90, 96), math.abs(k) * 0.2))
		end
	end
	-- (the heart sits in a cleft of the ranks and runs down their face into the water)
	local ember = B.put("DrakeHeart", V(1, 234 + 27, -239), V(9, 11, 8), C(255, 150, 70), M.Neon, false, A(0.3, 0.5, 0.2))
	B.lamp(ember, C(255, 140, 70), 60, 3)
	for k, q in { { 0, 12, 8.4, 25 }, { -4.6, 8.5, 5, 18 }, { 5, 6.5, 4, 14 }, { 9, 4, 2.4, 9 } } do
		B.put("MoltenFall", V(q[1], 234 + q[2], -239.4 + (k % 2) * 0.5), V(q[3], q[4], 3), C(255, 116 + k * 9, 44), M.Neon, false, A(0.05, 0, (k % 3 - 1) * 0.05))
	end
	B.put("MoltenPool", V(1, 234.3, -230), V(26, 0.9, 13), C(255, 128, 50), M.Neon, false, A(0, 0.2, 0))
	for s = -1, 1, 2 do
		B.put("Basalt", V(s * 10, 234 + 17, -240), V(8, 38 + s * 4, 8), C(62, 62, 72), M.Basalt, true, A(0.08, s * 0.4, s * 0.06), { shadow = true })
	end
	local function level(x: number, z: number): boolean
		for _, o in { { -6, -6 }, { 6, -6 }, { -6, 6 }, { 6, 6 } } do
			if math.abs(land.ledge(x + o[1], z + o[2]) - 234) > 1 then
				return false
			end
		end
		return true
	end
	for k = 0, 8 do
		local a = k / 9 * pi * 2 + 0.35
		if math.abs(a - pi / 2) > 0.3 then -- (not over the way in)
			local from = V(math.cos(a) * 60, 0, -170 + math.sin(a) * 52)
			for i = 1, 3 do
				local b = a + (hash(k, i, 3) - 0.5) * 0.5
				local step = V(math.cos(b), 0, math.sin(b)) * (12 + hash(k, i) * 9)
				local to = from + step
				local c = (from + to) / 2
				if level(from.X, from.Z) and level(to.X, to.Z) then
					local turn = math.atan2(step.X, step.Z)
					B.put("SeamCrust", V(c.X, 234.04, c.Z), V(11 - i * 1.8, 0.4, step.Magnitude + 5), C(48, 44, 50), M.Basalt, false, A(0, turn, 0))
					B.put("FireSeam", V(c.X, 234.16, c.Z), V(4.2 - i * 0.8, 0.4, step.Magnitude + 1), C(255, 116, 44), M.Neon, false, A(0, turn, 0))
				end
				from = to
			end
		end
	end
	local F = 234
	-- the floor itself: plates of darker and paler rock, so the fire has something to split
	for i = -5, 5 do
		for k = -3, 3 do
			local x, z = i * 25 + (k % 2) * 12, -138 + k * 23
			if hash(i, k, 61) > 0.35 and level(x, z) and (math.abs(x) > 50 or z < -140) and (x ^ 2 + (z + 186) ^ 2) > 60 ^ 2 then
				B.put("FloorPlate", V(x, F - 0.06 + (i + 2 * k) % 4 * 0.04, z), V(20 + hash(i, k, 2) * 8, 0.3, 17 + hash(i, k, 3) * 7), C(58, 54, 60):Lerp(C(112, 100, 98), hash(i, k, 4)), M.Slate, false, A(0, hash(i, k, 5) * 3, 0))
			end
		end
	end
	-- the nest beside the perch: a wall of burnt trunks and ribs of rock round three lit eggs
	do
		local nx, nz = -60, -236
		B.put("NestBed", V(nx, F + 0.5, nz), V(25, 2, 22), C(64, 50, 44), M.Ground, false, A(0, 0.4, 0))
		for k = 0, 15 do
			local a = k / 16 * pi * 2
			local r = 14 + (k % 2) * 1.6
			B.put("NestLog", V(nx + math.cos(a) * r, F + 0.5 + (k % 3) * 1.6, nz + math.sin(a) * r * 0.86), V(2, 2, 13 + hash(k, 6) * 6), C(52, 42, 40):Lerp(C(120, 92, 74), hash(k, 7) * 0.6), M.Wood, false, A(0.1 - (k % 3) * 0.12, -a + (hash(k, 8) - 0.5) * 0.5, 0))
		end
		for k = 0, 2 do
			local a = k * 2.1 + 0.4
			B.put("DrakeEgg", V(nx + math.cos(a) * 4.6, F + 4.4, nz + math.sin(a) * 4.2), V(5.4, 6.8, 5.4), C(150, 60, 44), M.Basalt, false, A(0.14, a, 0.12))
			B.put("DrakeEgg", V(nx + math.cos(a) * 4.6, F + 4.6, nz + math.sin(a) * 4.2), V(5.7, 1.2, 5.7), C(255, 140, 60), M.Neon, false, A(0.3, a, 0.35))
		end
	end
	-- old bones: something as big as she is died here first. The spine half in the ash, its ribs up, the
	-- skull towards the way in
	do
		local BONE, OLD = C(226, 214, 188), C(178, 162, 136)
		local cf = CFrame.new(-86, F, -128) * A(0, 0.42, 0)
		local function bone(n: string, p: Vector3, q: Vector3, w: number, c: Color3)
			B.put(n, cf:PointToWorldSpace((p + q) / 2), V(w, w * 0.9, (q - p).Magnitude + w * 0.5), c, M.Limestone, false, cf.Rotation * CFrame.lookAt(Vector3.zero, q - p))
		end
		for k = 0, 7 do
			B.put("Spine", cf:PointToWorldSpace(V(math.sin(k * 0.5) * 2, 1, 30 - k * 8)), V(6 - k * 0.4, 4.6 - k * 0.3, 6), BONE:Lerp(OLD, hash(k, 1)), M.Limestone, false, cf.Rotation * A(0.1, k * 0.12, 0.2))
		end
		for k = 0, 4 do
			local z, big = 24 - k * 8, 1 - math.abs(k - 1.4) * 0.16
			for s = -1, 1, 2 do
				local broken = k == 3 and s == 1 or k == 1 and s == -1
				local a, b, c = V(s * 1.5, 0.4, z), V(s * 13 * big, 9 * big, z - 2), V(s * 11 * big, 20 * big, z - 4)
				bone("Rib", a, b, 2.4, OLD)
				if not broken then
					bone("Rib", b, c, 2, BONE)
					bone("Rib", c, V(s * 4 * big, 25 * big, z - 5), 1.5, BONE)
				end
			end
		end
		-- the skull: brow, snout, jaw, horns, and the dark of its eyes
		local sk = cf * CFrame.new(0, 0, 46) * A(0, -0.25, 0)
		local function skull(n: string, x: number, y: number, z: number, w: number, h: number, d: number, c: Color3, r: CFrame?)
			B.put(n, sk:PointToWorldSpace(V(x, y, z)), V(w, h, d), c, M.Limestone, false, sk.Rotation * (r or CFrame.identity))
		end
		skull("Skull", 0, 5, 0, 13, 9, 12, BONE)
		skull("Skull", 0, 3.6, 11, 9, 5.4, 13, BONE:Lerp(OLD, 0.3), A(0.12, 0, 0))
		skull("Skull", 0, 0.5, 9, 10, 2, 17, OLD)
		for s = -1, 1, 2 do
			skull("Socket", s * 5, 6, 4.4, 4, 3.4, 4.4, C(30, 24, 26))
			skull("Horn", s * 7, 11, -6, 2.6, 2.6, 13, OLD, A(0.6, s * 0.35, 0))
			for q = 0, 2 do
				skull("Fang", s * 3.6, 1.8, 7 + q * 4, 1, 2.8, 1.2, C(244, 236, 214))
			end
		end
	end
	-- broken pillars: stumps to put between you and her, the drums they lost beside them, the tall ones
	-- only along the walls
	for k, p in { { 62, -112, 5 }, { -34, -92, 4.4 }, { 84, -168, 5 }, { -76, -186, 4.6 }, { 40, -76, 4 }, { 112, -128, 17 }, { 108, -84, 23 }, { -118, -92, 21 }, { 104, -194, 26 }, { -100, -204, 19 } } do
		if level(p[1], p[2]) then
			local stone = C(112, 106, 110):Lerp(C(82, 80, 90), hash(k, 3))
			B.put("BrokenPillar", V(p[1], F + p[3] / 2 - 0.5, p[2]), V(8, p[3] + 1, 8), stone, M.Basalt, true, A(0, k * 0.7, 0), { shadow = true })
			B.put("PillarFoot", V(p[1], F + 0.6, p[2]), V(11, 1.6, 11), stone:Lerp(C(60, 58, 66), 0.4), M.Basalt, false, A(0, k * 0.7, 0))
			B.put("PillarTop", V(p[1], F + p[3], p[2]), V(6, 2.4, 7), stone:Lerp(C(190, 180, 176), 0.2), M.Basalt, false, A(0.24, k * 0.7, 0.2))
			B.put("FallenDrum", V(p[1] + math.cos(k * 2) * 11, F + 2.2, p[2] + math.sin(k * 2) * 11), V(9, 5.4, 5.4), stone:Lerp(C(60, 58, 66), 0.15), M.Basalt, false, A(0.4, k * 1.9, 0))
		end
	end
	-- snow against the foot of the walls, and steam out of the cracks
	for k = 0, 21 do
		local a = k / 22 * pi * 2 + 0.1
		local x, z = math.cos(a) * 112, -140 + math.sin(a) * 68
		if level(x, z) and math.abs(x) > 24 then
			B.put("SnowBank", V(x, F - 0.1, z), V(16 + hash(k, 9) * 12, 2.2, 8 + hash(k, 10) * 5), C(232, 240, 248), M.Snow, false, A(0.06, -a + pi / 2, 0.05))
		end
	end
	for k, p in { { 74, -138 }, { -58, -156 }, { 30, -224 } } do
		local vent = B.put("SteamVent", V(p[1], F + 0.3, p[2]), V(8, 0.6, 5), C(255, 140, 64), M.Neon, false, A(0, k, 0))
		local steam = Instance.new("ParticleEmitter")
		steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		steam.Color = ColorSequence.new(C(236, 232, 230))
		steam.Size = NumberSequence.new(4, 22)
		steam.Transparency = NumberSequence.new(0.6, 1)
		steam.Speed, steam.Lifetime, steam.Rate = NumberRange.new(6, 10), NumberRange.new(3, 5), 3
		steam.Parent = vent
	end
	Island.grandfather(B, V(-30, 234, -72), 10, 0)
	Island.grandfather(B, V(30, 234, -72), 10, 0)
	-- a stack of prayer stones at every bend of the stair
	for i, n in paths[2].nodes do
		if i > 1 and i < 9 then
			local s = if n[1] > 0 then 1 else -1
			local at = V(n[1] + s * 14, n[2], n[3])
			for k = 0, 3 do
				B.put("PrayerStone", V(at.X, n[2] + 1 + k * 2, at.Z), V(5.4 - k * 1.2, 2, 5 - k * 1.1), STONE:Lerp(C(160, 160, 160), k * 0.12), M.Slate, k == 0, A(0, k * 0.8, 0))
			end
		end
	end
end

Island.seals = {
	{ name = "StairSeal", at = { 0, 234, -50 }, size = V(40, 40, 5), turn = 0 },
}

function Island.cameras(shot: any, sign: any): (any, any, any)
	local root = Instance.new("Model")
	root.Name = "Jeju"
	local B = Land.builder(root, V(0, 0, 0))
	Island.build(B, sign)
	local land = Island.land()
	local function at(x, z, up)
		return V(x, land.floor(x, z) + up, z)
	end
	print(string.format("  jeju: %d parts, %d real lights, ground %.2f million studs squared, peak %d", B.count, B.lights, land.area / 1e6, land.peak))
	return root, nil, {
		shot("sea", V(430, 34, 968), V(-60, 96, 0)), shot("beach", V(0, 12, 730), V(0, 60, 300)), shot("town", at(4, 640, 6), at(0, 480, 26)), shot("mid", at(-60, 400, 8), V(20, 110, 100)),
		shot("orchard", at(300, 452, 7), at(452, 440, 20)), shot("stair", V(-60, 88, 262), V(60, 130, 60)), shot("dawn", at(980, -60, 9), at(1090, -130, 22)), shot("bowl", at(1000, -120, 8), at(1110, -130, 8)),
		shot("throat", at(-446, 118, 8), at(-370, 50, 9), 80), shot("statue", at(-196, -700, 10), at(-196, -640, 22)), shot("falls", V(-196, 14, -850), V(-190, 30, -740)), shot("crater", V(0, 244, -62), V(0, 240, -230), 80), shot("cape", at(-980, 220, 8), at(-1140, 250, 30)),
		shot("peak", V(96, 330, -40), V(420, 30, 620)), shot("air", V(1150, 780, 1500), V(0, 10, -20), 58, { far = true }), shot("top", V(1, 2500, 1), V(0, 0, 0), 58, { far = true }),
	}
end

return Island
