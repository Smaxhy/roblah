--[[
	SALTWIND ISLAND (BitLeveling, server): the ground of the Saltwind arc. It is built only while
	that arc is on (server/HunterLive/IslandArcs) and taken away after it.

	Twenty-seven hundred studs across, in seven places that look like nothing else on it:
	  south       the relief landing, the upper town and the camp in its square
	  south-west  THE DROWNED TOWN: the old harbour quarter under a deep lagoon. Its roofs and its
	              church tower stand out of the water; when the tide goes out you walk its streets
	  west        THE SALT FLATS: white pans to the horizon, brine in rose and blue, a salt works,
	              windmills, a little railway; Gull Hill and the radio mast beyond
	  south-east  THE LIGHTHOUSE CAPE: chalk cliffs, coves, arches, the keeper's house, the
	              smugglers' cave underneath
	  east        THE GLASSWOOD: a forest the swarm has turned to glass; the fallen crown behind it
	  north-west  THE HIVE CLIFFS: a hundred and twenty studs of honey-coloured rock hung with combs,
	              one ledge up its face, a bridge over the cleft, the swarm's high ground on top
	  middle      the downs, and the gorge that runs from the lagoon to the foot of the cliffs
	  north       THE HOLLOW MOUNTAIN, a causeway round it to the rim, and under it six halls: the
	              Glass Gate, the nursery, the comb gallery, the Well, the honey lake, the queen's

	Island.land()      the ground (IslandLand), the same every time
	Island.spots       where the operation's things happen, by name ({ x, z } or a list)
	Island.build(B, sign)     (its places: SaltwindRegions, SaltwindNest)
	Island.drain(root, k)     the tide: how far the lagoon has run out, 0 (full) to 1 (gone)
]]

local Land = require(script.Parent:WaitForChild("IslandLand"))
local Props = require(script.Parent:WaitForChild("IslandProps"))
local Ground = require(script.Parent:WaitForChild("IslandGround"))
local Regions = require(script.Parent:WaitForChild("SaltwindRegions"))
local Nest = require(script.Parent:WaitForChild("SaltwindNest"))

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material

local Island: any = { id = "saltwind", name = "Saltwind Island", half = { 1344, 1232 } }

local PEAK = Nest.PEAK
local DARKROCK = C(92, 86, 92)

local function around(r: number, turn: number): (number, number)
	return PEAK.x + math.sin(turn) * r, PEAK.z + math.cos(turn) * r
end

-- (how high the mountain stands, by how far from its middle; and the other way round)
local PROFILE = { { 430, 26 }, { 381, 54 }, { 325, 92 }, { 269, 136 }, { 213, 192 }, { 157, 258 }, { 104, 318 }, { 72, 350 } }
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

-- ── the shape ──────────────────────────────────────────────────────────────
-- the lagoon: { x0, z0, x1, z1 } is a hole in the sea round it (its water and its bed are its own)
local LAGOON = { x = -470, z = 660, rx = 290, rz = 210 }
Island.lagoon = { -796, 414, -148, 904 }
local function lagoon(x: number, z: number): number
	return Land.blob(x, z, LAGOON.x, LAGOON.z, LAGOON.rx, LAGOON.rz)
end
local function inside(x: number, z: number): number
	local d = Land.blob(x, z, 0, -120, 1000, 850)
	d = Land.join(d, Land.blob(x, z, -900, 80, 415, 440), 60)
	d = Land.join(d, Land.blob(x, z, 830, -130, 480, 480), 60)
	d = Land.join(d, Land.blob(x, z, -470, 640, 490, 400), 60)
	d = Land.join(d, Land.blob(x, z, 90, 480, 440, 330), 60)
	d = Land.join(d, Land.blob(x, z, 1010, 650, 320, 196, 0.3), 60)
	d = Land.join(d, Land.blob(x, z, -380, -850, 560, 280), 60)
	d = Land.join(d, Land.blob(x, z, 520, -830, 420, 250), 60)
	d = math.min(d, -Land.blob(x, z, 60, 1012, 205, 254)) -- the harbour cove
	d = math.min(d, -Land.blob(x, z, -1330, -430, 230, 160)) -- the west bay
	d = math.min(d, -Land.blob(x, z, 1250, -640, 240, 150)) -- the north-east inlet
	d = math.min(d, -Land.blob(x, z, -130, -1190, 190, 214)) -- the sea cave's cove
	d = math.min(d, -Land.blob(x, z, 690, 940, 200, 190)) -- the cape's beach
	return d + Land.roll(x, z, 84, 1) * 15 + Land.roll(x, z, 32, 4) * 6
end
local function sunk(x: number, z: number): number?
	local l = lagoon(x, z)
	return if l > 54 then -2 elseif l > 0 then -1 else nil
end
local function raise(x: number, z: number, d: number): number
	local h = if d < 34 then 2 elseif d < 62 then 8 else 12 + math.min(12, (d - 62) * 0.05) + Land.roll(x, z, 104, 2) * 6
	-- the glasswood rolls
	if x > 420 and z > -420 and z < 330 and d > 60 then
		h += math.max(0, Land.roll(x, z, 66, 7)) * 15
	end
	-- the flats are flat, right to the sea
	local pans = Land.blob(x, z, -890, 110, 400, 330)
	if pans > 0 and d > 30 then
		h = if pans > 34 then 10 else math.min(h, 14)
	end
	-- round the lagoon: a quay's height on the town's side, a low bar of sand on the sea's
	local rim = Land.blob(x, z, LAGOON.x, LAGOON.z, LAGOON.rx + 84, LAGOON.rz + 90)
	if rim > 0 then
		h = if z > 800 then 2 elseif x < -690 then 6 else 10
	end
	local gull = Land.blob(x, z, -1066, -206, 138, 120)
	if gull > 0 and d > 16 then
		h = math.max(h, 26 + math.min(44, gull * 0.72))
	end
	-- the downs, with the gorge through them
	local downs = Land.blob(x, z, -392, 170, 130, 300)
	if downs > 0 then
		-- (level with the rope bridge where it is tied: its head lay under a bank eight studs high)
		h = math.max(h, 34 + if x > -380 and math.abs(z - 374) < 44 then 0 else math.min(9, downs * 0.3))
	end
	local swell = Land.blob(x, z, 60, 110, 330, 230)
	if swell > 0 then
		h = math.max(h, 26 + math.min(18, swell * 0.16) + Land.roll(x, z, 70, 15) * 5)
	end
	-- the hive cliffs: straight up
	local hive = Land.blob(x, z, -560, -560, 360, 220)
	if hive > 0 then
		h = math.max(h, 128 + math.min(6, hive * 0.1) + Land.roll(x, z, 60, 21) * 5)
	end
	local foot = Land.blob(x, z, -560, -540, 440, 300)
	if foot > 0 then
		h = math.max(h, 18 + math.min(16, foot * 0.3))
	end
	-- chalk cliffs all round the cape
	local cape = Land.blob(x, z, 1060, 680, 270, 130, 0.3)
	if cape > 0 and d > 8 then
		h = math.max(h, 42 + math.min(18, cape * 0.4))
	end
	local crown = Land.blob(x, z, 860, -460, 210, 176)
	if crown > 0 and d > 20 then
		h = math.max(h, 30 + math.min(24, crown * 0.42))
	end
	local north = Land.blob(x, z, 420, -880, 230, 110)
	if north > 0 and d > 16 then
		h = math.max(h, 38 + math.min(12, north * 0.4))
	end
	-- the volcano, stepped, a crater in its head
	local r = math.sqrt((x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2)
	if r < 430 then
		local a = math.atan2(x - PEAK.x, z - PEAK.z)
		local rough = Land.roll(x, z, 50, 9) * 12 + math.sin(a * 7) * 7
		local cone = if r < 62 then 290 + r * 0.3 else heightAt(r) + rough * math.min(1, (r - 58) / 70)
		h = math.max(h, cone)
	end
	-- the brow over the Glass Gate: a sheer face sixty studs high, and rock enough for the hall behind it
	local brow = Land.blob(x, z, 138, -292, 98, 64)
	if brow > 0 then
		h = math.max(h, 116 + math.min(12, brow * 0.4))
	end
	return h
end
local SALT = M.Salt or M.Marble
local KINDS = {
	sand = { top = C(232, 208, 156), alt = C(214, 186, 134), mat = M.Sand, rock = C(186, 158, 124) },
	grass = { top = C(122, 160, 86), alt = C(98, 142, 80), mat = M.Grass, rock = C(150, 128, 104) },
	seabed = { top = C(142, 138, 114), alt = C(92, 116, 100), mat = M.Ground, rock = C(96, 92, 84), side = M.Slate },
	salt = { top = C(216, 212, 207), alt = C(192, 189, 194), mat = SALT, rock = C(206, 196, 186), side = M.Limestone },
	glass = { top = C(132, 170, 158), alt = C(92, 138, 140), mat = M.LeafyGrass, rock = C(92, 112, 122), side = M.Slate },
	chalk = { top = C(130, 166, 92), alt = C(108, 150, 84), mat = M.Grass, rock = C(236, 232, 220), side = M.Limestone },
	hive = { top = C(196, 158, 96), alt = C(214, 178, 112), mat = M.Sandstone, rock = C(190, 140, 86), side = M.Sandstone },
	ruin = { top = C(148, 160, 110), alt = C(168, 160, 126), mat = M.Grass, rock = C(158, 146, 124) },
	slope = { top = C(112, 122, 84), alt = C(104, 96, 88), mat = M.Ground, rock = DARKROCK, side = M.Slate },
	ash = { top = C(104, 94, 98), alt = C(84, 76, 84), mat = M.Slate, rock = C(82, 74, 84), side = M.Basalt },
	ember = { top = C(82, 66, 72), alt = C(120, 72, 58), mat = M.Basalt, rock = C(70, 60, 70), side = M.Basalt },
}
Island.KINDS = KINDS
local function kindOf(x: number, z: number, y: number, d: number): string
	if y < 0 then
		return "seabed"
	end
	-- (no straight borders: one kind of ground reaches into the next in tongues)
	x, z = x + Land.roll(x, z, 52, 61) * 36, z + Land.roll(x, z, 47, 67) * 36
	local r = math.sqrt((x - PEAK.x) ^ 2 + (z - PEAK.z) ^ 2)
	if r < 372 and y > 44 and not (x < -190 and y > 90) then
		return if y > 262 then "ember" elseif y > 112 then "ash" else "slope"
	end
	if Land.blob(x, z, -560, -545, 430, 290) > 0 and y > 40 then
		return "hive"
	elseif Land.blob(x, z, -890, 110, 412, 342) > 0 and y >= 8 and y < 20 then
		return "salt"
	elseif Land.blob(x, z, 1040, 670, 340, 200, 0.3) > 0 and y > 24 then
		return "chalk"
	end
	if y < 8 then
		return "sand"
	elseif x > 640 and z < -290 then
		return "ruin"
	elseif x > 430 and z < 330 and z > -620 then
		return "glass"
	end
	return "grass"
end

-- ── the ways ─────────────────────────────────────────────────────────
local DIRT, COBBLE, SAND, ASH, FLOOR = C(170, 138, 98), C(158, 148, 134), C(222, 196, 146), C(98, 86, 88), C(196, 148, 92)
local WET, SALTWAY, GLASSWAY, CHALK, HONEY = C(132, 124, 108), C(224, 214, 204), C(128, 142, 138), C(226, 218, 196), C(206, 164, 104)
local LX, LZ = Nest.X, Nest.Z -- (where the nest's own middle is)
local function spiral(): { any }
	local out = { { 196, 58, -166 } }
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
	{ id = "town", w = 26, look = COBBLE, mat = M.Cobblestone, nodes = { { 60, 5, 772 }, { 78, 10, 670 }, { 60, 10, 560 }, { 50, 18, 430 } } },
	{ id = "main", w = 22, look = DIRT, nodes = { { 50, 18, 430 }, { 8, 34, 318 }, { -76, 42, 190 }, { -20, 50, 60 }, { 74, 58, -60 }, { 138, 58, -140 } } },
	{ id = "wood", w = 20, look = GLASSWAY, mat = M.Slate, nodes = { { 50, 18, 430 }, { 236, 18, 384 }, { 424, 26, 270 }, { 620, 26, 140 }, { 816, 34, -50 }, { 896, 42, -250 }, { 860, 50, -430 } } },
	{ id = "north", w = 18, look = DIRT, nodes = { { 860, 50, -430 }, { 790, 42, -640 }, { 600, 34, -790 }, { 350, 18, -960 }, { 90, 10, -1000 }, { -120, 2, -950 } } },
	{ id = "cape", w = 20, look = CHALK, mat = M.Limestone, nodes = { { 236, 18, 384 }, { 460, 18, 480 }, { 676, 26, 552 }, { 850, 42, 622 }, { 1010, 58, 676 }, { 1166, 58, 742 } } },
	{ id = "capebeach", w = 18, look = SAND, mat = M.Sand, plain = true, nodes = { { 676, 26, 552 }, { 720, 10, 650 }, { 800, 2, 760 }, { 906, 2, 836 } } },
	{ id = "west", w = 20, look = DIRT, nodes = { { 60, 10, 560 }, { -90, 18, 470 }, { -200, 34, 396 }, { -316, 34, 376 } } },
	{ id = "bridge1", w = 10, bridge = true, nodes = { { -316, 34, 376 }, { -470, 34, 370 } } },
	{ id = "flats", w = 22, look = SALTWAY, mat = SALT, plain = true, nodes = { { -470, 34, 370 }, { -590, 26, 346 }, { -720, 10, 296 }, { -860, 10, 176 }, { -1050, 10, 56 } } },
	{ id = "gull", w = 16, look = DIRT, nodes = { { -1050, 10, 56 }, { -1110, 34, -70 }, { -1066, 66, -190 } } },
	{ id = "climb", w = 18, look = HONEY, mat = M.Sandstone, nodes = { { -860, 10, 176 }, { -800, 10, 0 }, { -830, 34, -170 }, { -850, 50, -330 }, { -760, 66, -362 }, { -650, 74, -334 }, { -574, 82, -324 } } },
	{ id = "bridge2", w = 10, bridge = true, nodes = { { -574, 82, -324 }, { -436, 90, -336 } } },
	{ id = "ledge", w = 18, look = HONEY, mat = M.Sandstone, nodes = { { -436, 90, -336 }, { -322, 106, -384 }, { -246, 122, -466 }, { -340, 130, -540 }, { -470, 130, -560 } } },
	-- down into the lagoon, along its street, and up again on the flats' side
	{ id = "quay", w = 26, look = COBBLE, mat = M.Cobblestone, nodes = { { 60, 10, 560 }, { -90, 10, 604 }, { -168, 2, 622 } } },
	{ id = "street", w = 30, look = WET, mat = M.Cobblestone, plain = true, nodes = { { -168, 2, 622 }, { -270, -14, 644 }, { -470, -14, 664 }, { -650, -14, 640 }, { -752, 2, 556 }, { -776, 10, 440 }, { -720, 10, 296 } } },
	{ id = "gorge", w = 52, look = C(178, 156, 124), mat = M.Sand, plain = true, nodes = { { -430, -14, 566 }, { -414, 2, 440 }, { -396, 6, 300 }, { -378, 10, 160 }, { -362, 18, 20 }, { -318, 26, -120 }, { -230, 34, -236 }, { -154, 34, -336 } } },
	{ id = "bar", w = 20, look = SAND, mat = M.Sand, plain = true, nodes = { { 60, 5, 772 }, { -90, 2, 856 }, { -250, 2, 932 }, { -470, 2, 944 }, { -680, 2, 896 }, { -826, 6, 740 }, { -776, 10, 440 } } },
	{ id = "summit", w = 18, look = ASH, mat = M.Slate, nodes = summit },
	-- under the ground
	{ id = "gate", w = 24, cave = 24, look = FLOOR, nodes = { { 138, 58, -160 }, { 138, 58, -256 }, { LX + 20, 50, LZ - 138 } } },
	{ id = "comb", w = 20, cave = 24, look = FLOOR, nodes = { { LX + 10, 50, LZ - 170 }, { LX - 50, 42, LZ - 250 }, { LX - 66, 34, LZ - 322 } } },
	{ id = "well", w = 20, cave = 24, look = FLOOR, nodes = { { LX - 66, 34, LZ - 322 }, { LX - 72, 26, LZ - 424 }, { LX - 72, 18, LZ - 496 } } },
	{ id = "lake", w = 20, cave = 24, look = FLOOR, nodes = { { LX - 72, 18, LZ - 496 }, { LX + 4, 12, LZ - 556 }, { LX + 80, 10, LZ - 566 }, { LX + 126, 10, LZ - 510 }, { LX + 118, 10, LZ - 438 } } },
	{ id = "back", w = 26, cave = 26, look = FLOOR, nodes = { { -154, 34, -356 }, { -96, 36, -440 }, { -24, 36, -516 }, { LX - 66, 34, LZ - 322 } } },
	{ id = "sea", w = 18, cave = 20, look = C(120, 108, 94), nodes = { { -120, 2, -944 }, { -46, 4, -900 }, { 60, 8, -872 }, { LX + 80, 10, LZ - 566 } } },
	{ id = "smuggler", w = 14, cave = 16, look = C(178, 154, 118), nodes = { { 906, 2, 836 }, { 990, 3, 780 }, { 1064, 3, 716 } } },
	{ id = "spring", w = 14, cave = 15, look = C(150, 130, 104), nodes = { { -380, 10, 170 }, { -462, 11, 160 } } },
	{ id = "watch", w = 14, cave = 18, look = ASH, nodes = WATCH },
}
local rooms = {
	{ id = "mouth", x = 138, z = -288, rx = 58, rz = 50, floor = 58, height = 36 },
	{ id = "nursery", x = LX + 6, z = LZ - 176, rx = 78, rz = 66, floor = 50, height = 40 },
	{ id = "comb", x = LX - 66, z = LZ - 330, rx = 66, rz = 88, floor = 34, height = 48 },
	{ id = "well", x = LX - 72, z = LZ - 500, rx = 66, rz = 62, floor = 18, height = 76 },
	{ id = "lake", x = LX + 80, z = LZ - 562, rx = 92, rz = 62, floor = 10, height = 50 },
	{ id = "hall", x = LX + 118, z = LZ - 340, rx = 124, rz = 116, floor = 10, height = 104 },
	{ id = "smuggler", x = 1070, z = 712, rx = 44, rz = 38, floor = 3, height = 22 },
	{ id = "spring", x = -468, z = 160, rx = 32, rz = 34, floor = 11, height = 15 },
	{ id = "watch", x = WATCH[2][1], z = WATCH[2][3], rx = 38, rz = 38, floor = WATCH[2][2], height = 20 },
}
local pads = {
	{ x = 60, z = 560, r = 92, y = 10 }, -- the town square and the camp
	{ x = 140, z = -130, r = 64, y = 58 }, -- before the Glass Gate
	{ x = 138, z = -196, r = 40, y = 58 },
	{ x = 820, z = -60, r = 72, y = 34 }, -- the glasswood's brood
	{ x = -300, z = -140, r = 56, y = 26 }, -- the gorge's brood
	{ x = -540, z = -560, r = 118, y = 130 }, -- the swarm's high ground
	{ x = -1066, z = -196, r = 46, y = 66 }, -- Gull Hill
	{ x = 860, z = -440, r = 86, y = 50 }, -- the fallen crown
	{ x = 1160, z = 738, r = 60, y = 58 }, -- the light
	{ x = -120, z = -946, r = 44, y = 2 }, -- the sea cave's cove
	{ x = -720, z = 330, r = 58, y = 10 }, -- the salt works
}

local made: any = nil
function Island.land(pace: (() -> ())?): any
	if not made then
		made = Land.new({
			half = Island.half, cell = 28, step = 8, shore = 2, bed = -4,
			inside = inside, raise = raise, sunk = sunk, kind = kindOf, kinds = KINDS,
			paths = paths, rooms = rooms, pads = pads,
			skylights = { { x = LX + 100, z = LZ - 332, r = 40 } },
			cave = { top = C(182, 138, 92), mat = M.Ground, roof = C(150, 112, 70), roofMat = M.Sandstone },
		}, pace)
	end
	return made
end

-- ── where things happen (the operation reads these: IslandOps, Games/BitLeveling/IslandArcs) ──
-- the water stops here, short of the mainland and of Tokyo's hills
Island.east, Island.north = 2000, -1660
Island.spots = {
	land = { 60, 836 }, -- where a boat puts you down
	boat = { 69, 868 }, -- the boat home
	camp = { 60, 560 },
	campSpawns = { { -96, 650 }, { 210, 620 }, { 50, 420 }, { -110, 480 }, { 206, 402 } },
	eggs = { { -930, 60 }, { -860, 40 }, { -790, 90 }, { -980, 190 }, { -900, 250 }, { -810, 220 } },
	broods = { { 832, -66 }, { -306, -150 }, { -560, -580 } },
	relay = { -1072, -200 },
	wreck = { -632, 886 },
	people = { { -58, 474 }, { 648, 182 }, { 1132, 712 }, { 850, -470 } },
	chests = { { 1074, 706 }, { -470, 160 }, { WATCH[2][1] - 8, WATCH[2][3] }, { last[1], last[3], y = last[2] }, { 906, -486 } },
	packs = { { 420, 300 }, { -700, 260 }, { 560, -800 }, { 560, 520 } },
	gate = { 138, -150 },
	nursery = { LX + 6, LZ - 176 },
	comb = { LX - 66, LZ - 330 },
	well = { LX - 72, LZ - 500 },
	lake = { LX + 80, LZ - 562 },
	hall = { LX + 118, LZ - 340 },
	front = { nest = { 128, -118 }, queen = { LX - 66, LZ - 318 } }, -- where the relief runner takes you
	runner = { -26, 8 },
	bossFrom = { LX + 150, LZ - 372 },
	vent = { LX + 100, LZ - 332 },
	peak = { last[1], last[3], y = last[2] },
	-- the relief runner's posts: one in each part of the island ({ x, z, name })
	posts = { { 34, 604, "The camp" }, { 640, 172, "The Glasswood" }, { 1120, 700, "The cape" }, { -740, 268, "The salt works" }, { -806, -30, "Under the cliffs" }, { -440, -540, "The cliff top" }, { 116, -96, "The Glass Gate" } },
}
-- the roaming patrols: they walk these rounds
Island.rounds = {
	{ { 8, 318 }, { -76, 190 }, { -20, 60 }, { 74, -60 } },
	{ { 236, 384 }, { 424, 270 }, { 620, 140 } },
	{ { 816, -50 }, { 896, -250 }, { 860, -400 } },
	{ { -720, 296 }, { -860, 176 }, { -1050, 56 } },
	{ { -396, 300 }, { -378, 160 }, { -362, 20 } },
	{ { 600, -790 }, { 350, -960 }, { 90, -1000 } },
	{ { 460, 480 }, { 676, 552 }, { 850, 622 } },
	{ { -800, 0 }, { -830, -170 } },
}
-- the names the map and the guide use
Island.places = {
	{ "Station", "land" }, { "Camp", "camp" }, { "Glass Gate", "gate" }, { "Salt flats", "eggs", 5 }, { "Gull Hill", "relay" }, { "Glasswood", "broods", 1 },
	{ "Gorge", "broods", 2 }, { "Hive cliffs", "broods", 3 }, { "The Marigold", "wreck" }, { "Fallen crown", "people", 4 }, { "Lighthouse", "people", 3 }, { "Peak", "peak" },
}

function Island.build(B: any, sign: any)
	local land = Island.land()
	B.group("Land")
	land.build(B)
	Props.sea(B, land, { color = C(38, 128, 160), shelf = C(150, 176, 150), rock = C(120, 108, 106), top = C(116, 158, 84), gap = { x = 60, z = 1010, r = 210 }, east = Island.east, north = Island.north, hole = Island.lagoon })
	-- the lagoon's own water, and the bed that holds whoever wades in it up: both go down together
	-- when the tide goes out (Island.drain)
	B.group("Tide")
	local h = Island.lagoon
	local mx, mz = (h[1] + h[3]) / 2, (h[2] + h[4]) / 2
	B.put("Tide", V(mx, -0.75, mz), V(h[3] - h[1], 0.5, h[4] - h[2]), C(34, 116, 146), M.SmoothPlastic, false)
	B.put("TideBed", V(mx, -5, mz), V(h[3] - h[1], 2, h[4] - h[2]), C(70, 110, 112), M.Sand, true)
	B.group("Shore")
	Ground.shore(B, land, { sand = { sand = C(206, 178, 126), grass = C(206, 178, 126), salt = C(224, 216, 210), glass = C(168, 190, 176), ruin = C(196, 178, 136), slope = C(136, 126, 112), hive = C(196, 158, 104), chalk = C(222, 212, 190) }, KINDS = KINDS })
	B.group("Banks")
	Ground.banks(B, land, { most = 13, corners = 40, ends = false, KINDS = KINDS })
	local ctx = { land = land, sign = sign, KINDS = KINDS, inside = inside, lagoon = lagoon, paths = paths }
	Regions.build(B, ctx)
	Nest.build(B, ctx, rooms)
end

-- (how far down it goes: between the two floors of the old town. Its ground lies dry then, and in the sunk street it
-- is ankle deep)
Island.EBB = 14.8
function Island.drain(root: Instance, k: number)
	local g = root:FindFirstChild("Tide")
	if not g then
		return
	end
	for _, p in g:GetChildren() do
		if p:IsA("BasePart") then
			local at = p.CFrame.Position
			local was = p:GetAttribute("Full")
			if not was then
				was = at.Y
				p:SetAttribute("Full", was)
			end
			p.CFrame = CFrame.new(at.X, was - Island.EBB * k, at.Z)
			if k >= 1 then
				p:Destroy()
			end
		end
	end
end

-- (the part of the shell the finale opens: what keeps the hall shut until then)
Island.seals = Nest.seals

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
		shot("sea", V(150, 34, 1330), V(30, 100, 0)), shot("landing", V(60, 13, 884), V(60, 52, 500)), shot("town", at(66, 640, 7), at(40, 430, 26)),
		shot("lagoon", at(-128, 610, 14), V(-520, 4, 680)), shot("street", at(-286, 648, 7), V(-560, 6, 660)), shot("flats", at(-720, 300, 9), V(-1060, 24, 20)), shot("works", at(-760, 246, 12), V(-856, 34, 350)),
		shot("cape", V(760, 34, 900), V(1100, 60, 730)), shot("light", at(1010, 676, 8), V(1180, 90, 750)), shot("wood", at(560, 180, 7), V(800, 40, -40)), shot("brood", at(740, 20, 8), V(850, 44, -90)), shot("crown", at(868, -330, 9), V(860, 66, -470)),
		shot("cliffs", at(-700, 60, 12), V(-540, 110, -420)), shot("ledge", at(-770, -360, 9), V(-430, 108, -340)), shot("top", at(-420, -520, 8), V(-600, 146, -600)), shot("gorge", at(-396, 300, 8), V(-330, 60, -200)),
		shot("gate", at(110, -60, 8), V(142, 84, -230)), shot("mouth", V(138, 65, -240), V(128, 70, -330), 84), shot("nursery", at(LX + 40, LZ - 132, 8), at(LX - 30, LZ - 210, 12), 80), shot("comb", at(LX - 60, LZ - 268, 8), at(LX - 76, LZ - 390, 16), 80),
		shot("well", at(LX - 72, LZ - 452, 12), at(LX - 74, LZ - 540, 30), 84), shot("lake", at(LX + 12, LZ - 556, 9), at(LX + 140, LZ - 566, 12), 80), shot("hall", at(LX + 60, LZ - 290, 9), at(LX + 150, LZ - 372, 22), 80),
		shot("peak", V(last[1] + (last[1] - PEAK.x) * 0.3, last[2] + 12, last[3] + (last[3] - PEAK.z) * 0.3), V(last[1] + (last[1] - PEAK.x) * 7, 20, last[3] + (last[3] - PEAK.z) * 7)),
		shot("air", V(1100, 900, 1500), V(-60, 0, -60)), shot("above", V(0, 2600, 1), V(0, 0, 0), 56),
		-- (from a walker's own height: what is right beside the way)
		shot("by_quay", at(82, 770, 6.5), at(128, 742, 9)), shot("by_market", at(74, 742, 6), at(82, 690, 5)), shot("by_camp", at(66, 612, 6.5), at(44, 556, 5)), shot("by_tent", at(56, 590, 6), at(92, 566, 5)),
		shot("by_town", at(66, 676, 6), at(20, 610, 8)), shot("by_wood", at(560, 180, 6), at(600, 130, 7)), shot("by_salt", at(-690, 300, 6), at(-740, 300, 5)), shot("by_mill", at(-700, 330, 7), at(-760, 370, 20)),
		shot("by_cape", at(1060, 716, 6.5), at(1130, 730, 7)), shot("by_crown", at(860, -380, 6.5), at(872, -440, 9)), shot("by_gorge", at(-392, 262, 6), at(-376, 200, 10)), shot("by_downs", at(120, 330, 6), at(140, 270, 6)),
		shot("by_beach", at(4, 780, 6.5), at(-70, 806, 0)), shot("by_drowned", at(-286, 648, 6), at(-360, 652, 0)), shot("by_green", at(300, 300, 6), at(340, 250, 6)), shot("by_comb", at(LX - 60, LZ - 300, 6.5), at(LX - 100, LZ - 340, 7)),
	}
end

return Island
