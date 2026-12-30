--[[
	THE HOLLOW STEPPE, WRITTEN DOWN (BitLeveling, shared): the first land that is too big to walk. A plate of
	hills 6,000 studs across that lost its underside: under every hole in it there is only sky.

	This file is the land as numbers and nothing else: how high it stands, where it ends, what grows, where the
	trails run, what stands where. The server builds what feet need from it (server/HunterLive/SteppeTiles), each
	client draws what eyes need from it (client/SteppeWorld, SteppeGrass), and both see the same land because both
	read this.

	THE HEIGHT RULE: height(x, z) = F(x) + G(z), and both are straight between nodes a CELL apart. So every cell of
	the land is one flat, tilted face and meets its neighbors edge to edge: ONE block a cell, no steps, no gaps,
	nothing for a galloping beast to trip over.
	THE EDGE RULE: ground is there where `inside` is above 0 at the corners of a half cell (SUB). A half cell with
	three corners in is a triangle: the rims of the holes and of the land are cut at an angle, not in squares.

	All places here are the land's own (its middle is 0, 0): Land.ORIGIN + V(x, y, z) is the world's.
]]
local Land = {}

local V = Vector3.new
local floor, abs, min, max, sin, cos, sqrt = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.sqrt
local rgb = Color3.fromRGB

Land.ID = "steppe"
Land.NAME = "The Hollow Steppe"
Land.ORIGIN = V(10500, 240, 0) -- (nothing else of the game's is out here: the city ends at 4,600)
Land.CELL = 96
Land.SUB = 48
Land.TILE = 768
Land.HALF = { x = 3072, z = 2304 }
Land.TILES = { x = 8, z = 6 }
Land.FALL = -170 -- (this far below the middle of the land: the wind takes you back)
Land.THICK = 7

local function hash(a: number, b: number, c: number?): number
	local s = sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return s - floor(s)
end
Land.hash = hash
-- slow rolling noise, -1..1
local function roll(x: number, z: number, scale: number, seed: number?): number
	local s = seed or 0
	local a, b = x / scale, z / scale
	return (sin(a * 1.7 + s) * cos(b * 1.3 - s * 0.7) + sin(a * 0.9 - b * 1.9 + s * 1.3) * 0.6 + sin(b * 3.1 + a * 0.5 + s * 2.1) * 0.35) / 1.95
end
Land.roll = roll
local function smooth(x: number, a: number, b: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
Land.smooth = smooth

-- ── the places ────────────────────────────────────────────────────────────────
Land.CAMP = { x = -2540, z = 0, r = 200 }
Land.GATE = { x = -2690, z = 0 } -- where you come through
Land.LAKE = { x = 576, z = -1152, rx = 430, rz = 400 }
Land.PLACES = {
	camp = { name = "Gate Camp", line = "Tents, beasts, and work on the board", x = -2540, z = 0, r = 300 },
	grass = { name = "The Whispering Grass", line = "It hides more than the wind", x = -1300, z = -120, r = 1050 },
	mirror = { name = "The Salt Mirror", line = "A white lake with the sky in it", x = 576, z = -1152, r = 620 },
	ribs = { name = "The Rib Road", line = "The road runs between the bones", x = 1250, z = 520, r = 900 },
	canyon = { name = "Lantern Canyon", line = "Lights, far down", x = -250, z = 1450, r = 700 },
	herd = { name = "The Standing Herd", line = "They all look the same way", x = 2000, z = -1180, r = 620 },
	edge = { name = "The Edge", line = "Here the land ends", x = 2744, z = 250, r = 420 },
}
Land.ORDER = { "camp", "grass", "mirror", "ribs", "canyon", "herd", "edge" }

-- which of them a place belongs to (the nearest, each as big as it is)
function Land.region(x: number, z: number): string
	local best, at = "grass", 1e9
	for _, id in Land.ORDER do
		local p = (Land.PLACES :: any)[id]
		local d = sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2) / p.r
		if d < at then
			best, at = id, d
		end
	end
	return best
end

-- LANTERN CANYON: one long crack, { x, z, half its width }, from west to east. Where it is 28 it is 96 studs across
-- from rim to rim (a great beast leaps that at a gallop), where it is 60 it is 144
Land.CRACK = {
	{ -1200, 1395, 0 }, { -1090, 1460, 26 }, { -950, 1545, 50 }, { -760, 1560, 66 }, { -560, 1560, 62 }, { -400, 1540, 32 }, { -260, 1536, 28 }, { -80, 1568, 60 },
	{ 60, 1584, 34 }, { 240, 1584, 28 }, { 400, 1562, 56 }, { 540, 1536, 30 }, { 700, 1536, 28 }, { 850, 1500, 50 }, { 980, 1452, 30 }, { 1070, 1405, 0 },
}
-- its middle and half its width at an x
function Land.crackAt(x: number): (number, number)
	local C = Land.CRACK
	for i = 2, #C do
		if x <= C[i][1] then
			local a, b = C[i - 1], C[i]
			local t = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	return C[#C][2], 0
end
-- studs from it (below 0: over it)
function Land.offCrack(x: number, z: number): number
	local C = Land.CRACK
	if x < C[1][1] - 400 or x > C[#C][1] + 400 or z < 1000 or z > 2050 then
		return 400
	end
	local best = 400
	for i = 2, #C do
		local a, b = C[i - 1], C[i]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = min(best, sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2) - a[3] - (b[3] - a[3]) * t)
	end
	return best
end
-- where it is leapt: a lane of beaten earth up to it and on behind it. stone: a piece of rock hangs in the middle, for
-- smaller beasts
Land.LEAPS = { { x = -320, z = 1536, stone = true }, { x = 200, z = 1584 }, { x = 630, z = 1536, stone = true } }

-- the trails: beaten earth, no grass, the quickest way anywhere
Land.TRAILS = {
	{ id = "mirror", w = 30, nodes = { { -2540, 0 }, { -2200, -60 }, { -1820, -250 }, { -1440, -330 }, { -1080, -560 }, { -700, -720 }, { -330, -980 }, { 20, -1100 }, { 170, -1130 } } },
	{ id = "ribs", w = 30, nodes = { { -2540, 0 }, { -2180, 110 }, { -1840, 330 }, { -1420, 420 }, { -960, 330 }, { -520, 420 }, { -60, 520 }, { 420, 500 }, { 900, 470 }, { 1400, 560 }, { 1900, 560 }, { 2330, 330 }, { 2640, 230 } } },
	{ id = "canyon", w = 26, nodes = { { -1420, 420 }, { -1240, 760 }, { -960, 1060 }, { -700, 1290 }, { -300, 1330 }, { 160, 1300 }, { 560, 1420 }, { 1000, 1250 }, { 1300, 900 }, { 1400, 560 } } },
	{ id = "herd", w = 26, nodes = { { 990, -1130 }, { 1330, -1060 }, { 1700, -1140 }, { 2000, -1180 }, { 2260, -860 }, { 2350, -400 }, { 2330, 330 } } },
	{ id = "cross", w = 22, nodes = { { -700, -720 }, { -560, -380 }, { -600, -20 }, { -520, 420 } } },
}
-- how far from the nearest trail's middle, less half its width (below 0: on it)
local function segment(x: number, z: number, a: any, b: any): number
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / max(dx * dx + dz * dz, 1e-6), 0, 1)
	return sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end
local lanes = false -- (the lanes at the canyon are trodden like trails, but there is no ground under them where it ends)
function Land.offTrail(x: number, z: number): number
	-- (they wind a little between their nodes)
	local wx, wz = x + roll(x, z, 130, 3) * 16, z + roll(x, z, 110, 8) * 16
	local best = 1e9
	for _, p in Land.TRAILS do
		for i = 1, #p.nodes - 1 do
			local a, b = p.nodes[i], p.nodes[i + 1]
			local pad = best + p.w / 2
			if wx > min(a[1], b[1]) - pad and wx < max(a[1], b[1]) + pad and wz > min(a[2], b[2]) - pad and wz < max(a[2], b[2]) + pad then
				best = min(best, segment(wx, wz, a, b) - p.w / 2)
			end
		end
	end
	if lanes and z > 1200 and z < 1900 then
		for _, q in Land.LEAPS do
			if abs(x - q.x) < 200 then
				best = min(best, segment(x, z, { q.x, q.from }, { q.x, q.z + 170 }) - 11)
			end
		end
	end
	return best
end

-- (each lane at the canyon starts on the trail that runs along it)
for _, q in Land.LEAPS do
	local nodes = Land.TRAILS[3].nodes
	for i = 2, #nodes do
		local a, b = nodes[i - 1], nodes[i]
		if q.x >= min(a[1], b[1]) and q.x <= max(a[1], b[1]) and not q.from then
			q.from = a[2] + (b[2] - a[2]) * (q.x - a[1]) / (b[1] - a[1])
		end
	end
end
-- the camp's own ground: worn by feet and hooves between its things and bare under them, short grass everywhere else
-- { x1, z1, x2, z2, how wide }
Land.WORN = {
	{ -2690, 0, -2430, -8, 17 }, { -2560, -6, -2560, -6, 30 }, { -2560, -20, -2546, -54, 10 }, { -2546, -60, -2546, -60, 27 }, { -2560, 10, -2494, 58, 9 }, { -2494, 62, -2494, 62, 16 },
	{ -2570, 20, -2562, 60, 10 }, { -2560, 88, -2560, 88, 33 }, { -2590, -20, -2616, -60, 8 }, { -2480, -10, -2432, 74, 9 }, { -2418, 85, -2418, 85, 27 },
	{ -2622, -78, -2622, -78, 14 }, { -2584, -112, -2584, -112, 12 }, { -2500, -122, -2500, -122, 13 }, { -2628, 74, -2628, 74, 12 }, { -2600, 116, -2600, 116, 14 }, { -2452, -84, -2452, -84, 11 },
	{ -2464, 100, -2464, 100, 9 }, { -2606, -40, -2606, -40, 8 }, { -2540, -84, -2540, -84, 6 }, { -2600, -58, -2590, -68, 6 },
}
function Land.worn(x: number, z: number): number
	local best = 1e9
	for _, p in Land.WORN do
		best = min(best, segment(x, z, p, { p[3], p[4] }) - p[5])
	end
	best += roll(x, z, 21, 9) * 5
	return 1 - math.clamp((best + 2) / 12, 0, 1)
end

-- ── where there is ground ─────────────────────────────────────────────────────
-- the holes: x, z, half sizes, turn (radians)
Land.HOLES = {
	-- the Whispering Grass
	{ -1960, -20, 120, 78, 0.5 }, { -1500, 40, 190, 120, -0.35 }, { -1660, -640, 170, 90, 0.4 }, { -1010, -170, 130, 200, 0.2 }, { -1120, -960, 210, 110, -0.2 },
	{ -760, 130, 110, 76, 0.9 }, { -1960, 760, 190, 120, 0.3 }, { -2160, -560, 120, 90, 0 },
	-- the rift between the lake and the bones
	{ 120, -330, 330, 84, -0.24 }, { 720, -290, 330, 78, 0.12 }, { 1330, -330, 260, 100, -0.3 },
	-- the bones' own
	{ 700, 790, 170, 92, 0.3 }, { 1660, 860, 200, 110, -0.2 }, { 1900, 200, 150, 90, 0.4 },
	-- the herd's, and the breaking land at the Edge
	{ 1560, -820, 130, 90, 0.2 }, { 2300, -1500, 160, 110, -0.4 }, { 2560, -240, 90, 260, 0.2 }, { 2520, 760, 100, 230, -0.25 },
}
local function blob(x: number, z: number, h: any): number
	local dx, dz = x - h[1], z - h[2]
	local c, s = cos(h[5]), sin(h[5])
	dx, dz = dx * c + dz * s, -dx * s + dz * c
	local k = sqrt((dx / h[3]) ^ 2 + (dz / h[4]) ^ 2)
	return (k - 1) * min(h[3], h[4])
end
-- studs of ground around a place: above 0 there is ground (and how far off the rim is), below 0 there is none
function Land.inside(x: number, z: number): number
	local k = (abs(x) / 2985) ^ 3 + (abs(z) / 2215) ^ 3
	local d = (1 - k ^ (1 / 3)) * 2215 - 10 - 120 * (1 + roll(x, z, 330, 5)) - 46 * (1 + roll(x, z, 110, 9))
	local camp = Land.CAMP
	d = max(d, camp.r + 70 - sqrt((x - camp.x) ^ 2 + (z - camp.z) ^ 2))
	-- (its corners are broken off, and the Edge has bays)
	local n = roll(x, z, 84, 2) * 22
	for _, h in Land.HOLES do
		if d > 0 and abs(x - h[1]) < h[3] + h[4] + d + 40 and abs(z - h[2]) < h[3] + h[4] + d + 40 then
			d = min(d, blob(x, z, h) + n)
		end
	end
	return if d > 0 then min(d, Land.offCrack(x, z) + n * 0.45) else d
end

-- ── how high ──────────────────────────────────────────────────────────────────
local NX, NZ = Land.HALF.x * 2 / Land.CELL, Land.HALF.z * 2 / Land.CELL
local FLAT_X = { { -2784, -2304 }, { 96, 1056 } } -- (the camp, the lake)
local FLAT_Z = { { -192, 192 }, { -1632, -672 }, { 1440, 1728 } } -- (and both rims of the canyon: a leap over it comes down as high as it began)
local function nodes(n: number, half: number, flats: any, want: (number) -> number): { number }
	local h = {}
	local function flat(at: number): any
		for _, f in flats do
			if at >= f[1] and at <= f[2] then
				return f
			end
		end
		return nil
	end
	for i = 0, n do
		local at = -half + i * Land.CELL
		local f = flat(at)
		h[i] = if f then f[3] or want((f[1] + f[2]) / 2) else want(at)
	end
	-- (never steeper than a beast gallops up: from the flats outward)
	local STEEP = 0.15 * Land.CELL
	for _ = 1, 12 do
		for i = 1, n do
			local a, b = -half + (i - 1) * Land.CELL, -half + i * Land.CELL
			local d = h[i] - h[i - 1]
			if abs(d) > STEEP then
				local over = (abs(d) - STEEP) * (if d > 0 then 1 else -1)
				local fa, fb = flat(a) ~= nil, flat(b) ~= nil
				if fa and not fb then
					h[i] -= over
				elseif fb and not fa then
					h[i - 1] += over
				elseif not fa then
					h[i] -= over / 2
					h[i - 1] += over / 2
				end
			end
		end
	end
	return h
end
local LAKE_Y = -14 -- (the lake lies low: from every side you look down on it)
FLAT_X[2][3], FLAT_Z[2][3] = LAKE_Y, 0
FLAT_X[1][3], FLAT_Z[1][3] = 10, 0
local F = nodes(NX, Land.HALF.x, FLAT_X, function(x)
	return 25 * sin(x / 262 + 0.6) + 10 * sin(x / 121 + 2.1) + 5
end)
local G = nodes(NZ, Land.HALF.z, FLAT_Z, function(z)
	return 22 * sin(z / 236 + 0.4) + 8 * sin(z / 113 + 1.2)
end)
Land.F, Land.G = F, G
Land.LAKE.y = LAKE_Y
local function lerpNode(h: { number }, at: number, half: number, n: number): (number, number)
	local u = math.clamp((at + half) / Land.CELL, 0, n - 0.0001)
	local i = floor(u)
	local a, b = h[i], h[i + 1]
	return a + (b - a) * (u - i), (b - a) / Land.CELL
end
-- how high the ground is there (also over a hole: how high it would be), and how it leans (x, z)
function Land.y(x: number, z: number): (number, number, number)
	local a, sx = lerpNode(F, x, Land.HALF.x, NX)
	local b, sz = lerpNode(G, z, Land.HALF.z, NZ)
	return a + b, sx, sz
end

-- ── the half cells ────────────────────────────────────────────────────────────
local MX, MZ = NX * 2, NZ * 2
Land.SUBS = { x = MX, z = MZ }
local corner: { [number]: boolean } = {}
do
	for i = 0, MX do
		for j = 0, MZ do
			local x, z = -Land.HALF.x + i * Land.SUB, -Land.HALF.z + j * Land.SUB
			corner[i * 1000 + j] = Land.inside(x, z) > 0
		end
	end
	-- (a trail never ends in the air: every half cell under one has its ground)
	for i = 0, MX - 1 do
		for j = 0, MZ - 1 do
			local x, z = -Land.HALF.x + (i + 0.5) * Land.SUB, -Land.HALF.z + (j + 0.5) * Land.SUB
			if Land.offTrail(x, z) < 14 then
				for a = 0, 1 do
					for b = 0, 1 do
						corner[(i + a) * 1000 + j + b] = true
					end
				end
			end
		end
	end
	-- (the lanes at the canyon: ground up to the rim, whatever the noise says)
	for _, q in Land.LEAPS do
		for i = 0, MX do
			local x = -Land.HALF.x + i * Land.SUB
			if abs(x - q.x) <= Land.SUB then
				for j = 0, MZ do
					local z = -Land.HALF.z + j * Land.SUB
					if abs(z - q.z) < 200 then
						corner[i * 1000 + j] = z ~= q.z
					end
				end
			end
		end
	end
	lanes = true
	for i = 0, MX do
		corner[i * 1000], corner[i * 1000 + MZ] = false, false
	end
	for j = 0, MZ do
		corner[j], corner[MX * 1000 + j] = false, false
	end
end
function Land.corner(i: number, j: number): boolean
	return corner[i * 1000 + j] == true
end
-- a half cell: "full", nil (nothing), or 1 to 4: the triangle with its right angle at
-- 1 (-x, -z), 2 (+x, -z), 3 (+x, +z), 4 (-x, +z)
function Land.sub(i: number, j: number): any
	if i < 0 or j < 0 or i >= MX or j >= MZ then
		return nil
	end
	local a, b, c, d = corner[i * 1000 + j], corner[(i + 1) * 1000 + j], corner[(i + 1) * 1000 + j + 1], corner[i * 1000 + j + 1]
	local n = (if a then 1 else 0) + (if b then 1 else 0) + (if c then 1 else 0) + (if d then 1 else 0)
	if n == 4 then
		return "full"
	elseif n == 3 then
		return if not c then 1 elseif not d then 2 elseif not a then 3 else 4
	end
	return nil
end
-- is there ground under this place?
function Land.solid(x: number, z: number): boolean
	local u, w = (x + Land.HALF.x) / Land.SUB, (z + Land.HALF.z) / Land.SUB
	local i, j = floor(u), floor(w)
	local s = Land.sub(i, j)
	if s == nil then
		return false
	elseif s == "full" then
		return true
	end
	local a, b = u - i, w - j
	if s == 2 or s == 3 then
		a = 1 - a
	end
	if s == 3 or s == 4 then
		b = 1 - b
	end
	return a + b <= 1
end
-- the nearest ground to a place that is wide enough to stand on
function Land.ashore(x: number, z: number, room: number?): (number, number)
	local r0 = room or 26
	local function good(a: number, b: number): boolean
		return Land.solid(a, b) and Land.solid(a + r0, b) and Land.solid(a - r0, b) and Land.solid(a, b + r0) and Land.solid(a, b - r0)
	end
	if good(x, z) then
		return x, z
	end
	for r = 24, 1200, 24 do
		for k = 0, 15 do
			local t = k / 16 * math.pi * 2
			local a, b = x + cos(t) * r, z + sin(t) * r
			if good(a, b) then
				return a, b
			end
		end
	end
	return Land.CAMP.x, Land.CAMP.z
end

-- ── what grows ────────────────────────────────────────────────────────────────
-- studs from the lake's shore (below 0: on the salt)
function Land.offLake(x: number, z: number): number
	local L = Land.LAKE
	local k = sqrt(((x - L.x) / L.rx) ^ 2 + ((z - L.z) / L.rz) ^ 2)
	return (k - 1) * min(L.rx, L.rz) + roll(x, z, 60, 4) * 9
end
-- how high the grass is: 0 none, 1 over your head
function Land.grass(x: number, z: number): number
	local camp = sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2) - Land.CAMP.r
	local off = min(Land.offTrail(x, z) / 26, (camp + 30) / 60, (Land.offLake(x, z) - 8) / 90)
	if camp < 0 then
		local w = Land.worn(x, z)
		off = max(off, 0)
		if w > 0.5 then
			return 0
		end
		return max(off * 0.4, (0.17 + 0.09 * roll(x, z, 34, 4)) * (1 - w))
	end
	if off <= 0 then
		return 0
	end
	local g = min(1, off)
	local home = Land.PLACES.grass
	local near = 1 - smooth(sqrt((x - home.x) ^ 2 + (z - home.z) ^ 2), 820, 1180)
	local deep = smooth(roll(x, z, 185, 6) + 0.42 * near, -0.12, 0.3)
	local short = 0.34 + 0.16 * roll(x, z, 90, 1)
	return g * (short + (1 - short) * deep * (0.3 + 0.7 * near))
end
Land.DEEP = 0.72 -- (grass this high: on foot you wade)
function Land.deep(x: number, z: number): boolean
	return Land.grass(x, z) >= Land.DEEP
end

-- art: the colors of the land (hollows cool and blue, crests pale gold, the lake white)
Land.C = {
	hollow = rgb(66, 122, 134), field = rgb(124, 158, 128), crest = rgb(216, 196, 120), tip = rgb(240, 228, 172), root = rgb(58, 100, 104),
	trail = rgb(178, 146, 110), camp = rgb(176, 158, 118), salt = rgb(232, 240, 248), shore = rgb(196, 206, 200), ash = rgb(132, 128, 124), rust = rgb(150, 116, 86),
	slate = rgb(84, 92, 116), silver = rgb(168, 186, 190), rock = rgb(108, 104, 112), deepRock = rgb(58, 62, 88), glow = rgb(120, 190, 255), bone = rgb(232, 224, 206),
}
local C = Land.C
-- the ground's color; `soft` leaves out the trail and the shore (what the grass there wears)
function Land.tint(x: number, z: number, soft: boolean?): Color3
	local y = Land.y(x, z)
	local n = roll(x, z, 74, 2) * 0.5 + roll(x, z, 27, 7) * 0.3
	local up = math.clamp((y + 40) / 84 + n * 0.18, 0, 1)
	local c = if up < 0.5 then C.hollow:Lerp(C.field, up * 2) else C.field:Lerp(C.crest, up * 2 - 1)
	local function lean(id: string, to: Color3, k: number)
		local p = (Land.PLACES :: any)[id]
		local d = 1 - smooth(sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2), p.r * 0.55, p.r * 1.25)
		c = c:Lerp(to, d * k)
	end
	lean("ribs", C.rust, 0.42)
	lean("herd", C.silver, 0.55)
	lean("edge", C.slate, 0.6)
	lean("canyon", C.deepRock, 0.32)
	if soft then
		return c
	end
	local lake = Land.offLake(x, z)
	if lake < 110 then
		c = c:Lerp(C.shore, 1 - smooth(lake, 0, 110))
	end
	local camp = sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2)
	if camp < Land.CAMP.r + 40 then
		c = c:Lerp(C.camp, 0.75 * (1 - smooth(camp, Land.CAMP.r - 70, Land.CAMP.r + 40)) * (0.18 + 0.82 * Land.worn(x, z)))
	end
	local t = Land.offTrail(x, z)
	if t < 22 then
		c = c:Lerp(C.trail, (1 - smooth(t, -8, 22)) * 0.9)
	end
	local rim = Land.inside(x, z)
	if rim < 60 then
		c = c:Lerp(C.rock, 0.5 * (1 - smooth(rim, 0, 60)))
	end
	return c
end

-- ── the tiles ─────────────────────────────────────────────────────────────────
function Land.tileOf(x: number, z: number): (number, number)
	return math.clamp(floor((x + Land.HALF.x) / Land.TILE), 0, Land.TILES.x - 1), math.clamp(floor((z + Land.HALF.z) / Land.TILE), 0, Land.TILES.z - 1)
end
function Land.tileBox(ti: number, tj: number): (number, number, number, number)
	local x, z = -Land.HALF.x + ti * Land.TILE, -Land.HALF.z + tj * Land.TILE
	return x, z, x + Land.TILE, z + Land.TILE
end
-- is this place of the world on, over or just beside the land?
function Land.over(p: Vector3): boolean
	local d = p - Land.ORIGIN
	return abs(d.X) < Land.HALF.x + 500 and abs(d.Z) < Land.HALF.z + 500 and d.Y > -900 and d.Y < 2200
end
function Land.at(x: number, z: number, up: number?): Vector3
	return Land.ORIGIN + V(x, (Land.y(x, z)) + (up or 0), z)
end
-- the world's place in the land's own numbers
function Land.of(p: Vector3): (number, number, number)
	local d = p - Land.ORIGIN
	return d.X, d.Z, d.Y
end

-- ── what stands there ─────────────────────────────────────────────────────────
--[[ Every thing: { k = what, x, z, turn, s = its size }. The same list for the server (what you bump into) and for
	the client (what you see). `big`: seen from the other end of the land.
		stone, slab, spire    rocks           marker   a leaning stone with a blue ribbon, beside the trails
		tree                  bent by the wind   cairn  a heap of stones
		rib, vertebra, skull  the dead giant's
		ledge, post, arm, string  the canyon's (Land.CANYON)   ]]
local THINGS: { [number]: { any } } = {}
local function clearOf(x: number, z: number, room: number): boolean
	return Land.solid(x, z) and Land.inside(x, z) > room and Land.offTrail(x, z) > room and Land.offLake(x, z) > room + 20 and sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2) > Land.CAMP.r + room
end
Land.clearOf = clearOf
Land.BONES = {} :: { any }
Land.SKULL = nil :: any
do
	-- the dead giant: the road runs along its spine, between its ribs, to its skull
	local road = Land.TRAILS[2].nodes
	local function along(d: number): (number, number, number)
		-- (from the node at x = 420 on)
		local left = d
		for i = 8, #road - 1 do
			local a, b = road[i], road[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local l = sqrt(dx * dx + dz * dz)
			if left <= l then
				return a[1] + dx * left / l, a[2] + dz * left / l, math.atan2(dx, dz)
			end
			left -= l
		end
		return road[#road][1], road[#road][2], 0
	end
	for k = 0, 10 do
		local x, z, t = along(140 + k * 118)
		local s = 1 - abs(k - 4) * 0.075
		for side = -1, 1, 2 do
			table.insert(Land.BONES, { k = "rib", x = x + cos(t) * side * 74 * s, z = z - sin(t) * side * 74 * s, turn = t + (if side > 0 then 0 else math.pi), s = s, big = true })
		end
		-- (its back lies on the ribs' tips, some of it has come down)
		if k == 2 or k == 7 then
			table.insert(Land.BONES, { k = "vertebra", x = x + cos(t) * 62, z = z - sin(t) * 62, turn = t + 0.9, s = s * 0.9, up = 9, roll = 0.5, big = true })
		else
			table.insert(Land.BONES, { k = "vertebra", x = x, z = z, turn = t + math.pi, s = s, up = 172 * s, roll = 0, big = true })
		end
	end
	local x, z, t = along(1530)
	Land.SKULL = { x = x, z = z, turn = t + math.pi }
	table.insert(Land.BONES, { k = "skull", x = x, z = z, turn = t + math.pi, s = 1, big = true })
	-- a place on its road, `d` studs from where the ribs begin; and which way it runs there
	Land.boneRoad = along
end

--[[ THE CANYON'S OWN: what hangs in it and what lights it. Things with a `y` hang there, whatever the ground does.
	ledge   a piece of rock with a flat top: its size (long, wide), `pitch` how it leans along its own Z
	post    a small lantern on a bent pole (blue: where it is leapt)     arm    a great lantern on a horn of stone
	string  small lanterns on a rope from rim to rim
	horse   one of the Standing Herd: stone, `n` which of the four it is ]]
Land.CANYON = { things = {}, lamps = {}, way = {} } :: any
do
	local N = Land.CANYON
	local function lay(t: any): any
		table.insert(N.things, t)
		return t
	end
	N.home = { x = -352, z = 1364 } -- (the wind gate's board, where the trail meets the first leap)
	-- the way down: from the crack's west end, stone after stone along its middle
	local x = -1240
	while Land.solid(x, (Land.crackAt(x))) do
		x += 4
	end
	local y = Land.y(x, (Land.crackAt(x)))
	local LONG, DROP = 44, 11
	x -= 10
	N.top = { x = x - 20, z = (Land.crackAt(x)) }
	N.floor = y - 88
	for side = -1, 1, 2 do
		lay({ k = "post", x = N.top.x - 8, z = N.top.z + side * 17, turn = if side > 0 then 0 else math.pi, s = 1.5 })
	end
	local down = y - 1
	while down > N.floor + 1 do
		local d = min(DROP, down - N.floor)
		local za, zb = Land.crackAt(x), Land.crackAt(x + LONG - 4)
		local turn = math.atan2(LONG - 4, zb - za)
		local t = lay({ k = "ledge", x = x + LONG / 2 - 2, z = (za + zb) / 2, y = down - d / 2, turn = turn, long = LONG + 5, wide = 21, pitch = math.atan2(d, LONG - 4), s = 1 })
		table.insert(N.way, t)
		x += LONG - 4
		down -= d
	end
	-- the shelf at its foot, and three small stones on to the one with the chest
	N.shelf = { x = x + 58, z = (Land.crackAt(x + 58)), y = N.floor, long = 124, wide = 74 }
	lay({ k = "ledge", x = N.shelf.x, z = N.shelf.z, y = N.floor, turn = math.pi / 2, long = 124, wide = 74, pitch = 0, s = 1, big = true, shelf = true })
	N.lift = { x = N.shelf.x + 36, z = N.shelf.z + 20 } -- (the wind that takes you up again)
	x = N.shelf.x + 62
	for k = 1, 3 do
		local cx = x + 9 + 10
		lay({ k = "ledge", x = cx, z = (Land.crackAt(cx)) + (k % 2 * 2 - 1) * 9, y = N.floor + k * 2.5, turn = math.pi / 2 + k * 0.4, long = 20, wide = 18, pitch = 0, s = 1 })
		x = cx + 10
	end
	N.deep = { x = x + 9 + 19, z = (Land.crackAt(x + 28)), y = N.floor + 10 }
	lay({ k = "ledge", x = N.deep.x, z = N.deep.z, y = N.deep.y, turn = 1.2, long = 40, wide = 34, pitch = 0, s = 1 })
	-- (rock in the middle of the narrow places)
	for _, q in Land.LEAPS do
		if q.stone then
			lay({ k = "ledge", x = q.x, z = q.z, y = Land.y(q.x, q.z) - 1.5, turn = 0, long = 40, wide = 36, pitch = 0, s = 1 })
		end
		for side = -1, 1, 2 do
			for at = -1, 1, 2 do
				local z = q.z + at * 58
				lay({ k = "post", x = q.x + side * 25, z = z, turn = if side > 0 then math.pi / 2 else -math.pi / 2, s = 1.25, blue = true })
			end
		end
	end
	-- the first ground north (-1) or south (1) of its middle, `room` studs in from the rim
	local function bank(x0: number, way: number, room: number): number
		local z, w = Land.crackAt(x0)
		z += way * w * 0.5
		while not Land.solid(x0, z) or not Land.solid(x0 - 10, z) or not Land.solid(x0 + 10, z) do
			z += way * 3
		end
		return z + way * room
	end
	Land.bank = bank
	-- the four great lanterns
	for k, q in { { -520, -1 }, { -90, 1 }, { 395, -1 }, { 850, -1 } } do
		local z = bank(q[1], q[2], 9)
		local lamp = lay({ k = "arm", x = q[1], z = z, turn = if q[2] < 0 then math.pi else 0, s = 1, n = k, big = true })
		N.lamps[k] = { x = q[1], z = z, y = Land.y(q[1], z), side = q[2], ox = q[1], oz = z - q[2] * 27, oy = Land.y(q[1], z) + 15, turn = lamp.turn }
	end
	local function free(x0: number, room: number): boolean
		for _, q in Land.LEAPS do
			if abs(x0 - q.x) < 40 + room then
				return false
			end
		end
		for _, q in N.lamps do
			if abs(x0 - q.x) < 24 + room then
				return false
			end
		end
		return true
	end
	-- small ones along both rims, and ropes of them across
	for i = 0, 17 do
		local x0 = -1010 + i * 108 + (hash(i, 4) - 0.5) * 30
		for way = -1, 1, 2 do
			local xx = x0 + way * 22
			if free(xx, 0) then
				lay({ k = "post", x = xx, z = bank(xx, way, 5 + hash(i, way, 2) * 5), turn = (if way < 0 then math.pi else 0) + (hash(i, way) - 0.5), s = 0.9 + hash(i, way, 6) * 0.35 })
			end
		end
		if free(x0, 8) then
			local a, c = bank(x0, -1, 0), bank(x0, 1, 0)
			if c - a < 190 then
				lay({ k = "string", x = x0, z = (a + c) / 2, y = Land.y(x0, (a + c) / 2) - 2, turn = 0, s = (c - a + 6) / 120 })
			end
		end
	end
end

--[[ THE EDGE'S OWN: a round piece of the land that has broken off beyond the rim and hangs there on nothing. A bell
hangs in the middle of it. Round its firm middle (`inner`) lie eight slabs, and those don't hold for ever
(server/HunterLive/SteppeDrover). y: how high its top is; one rock leads over to it. ]]
Land.EDGE = {
	x = 2976, z = 280, y = 0, inner = 66, outer = 118, n = 8,
	home = { x = 2738, z = 236 }, -- (the wind gate's board, where the trail ends)
	come = { x = 2726, z = 268 }, -- (where you are set back to while the plate is no place to stand)
	things = {
		{ k = "ledge", x = 2828, z = 280, y = -2.3, turn = math.pi / 2, long = 76, wide = 38, pitch = -math.atan2(5.2, 68), s = 1 },
		-- (some of the herd got this far)
		{ k = "horse", n = 2, x = 2768, z = 208, turn = -1.35, s = 1, big = true }, { k = "horse", n = 4, x = 2752, z = 330, turn = -1.7, s = 1.05, big = true },
		{ k = "horse", n = 1, x = 2700, z = 206, turn = -1.45, s = 0.95, big = true }, { k = "horse", n = 3, x = 2776, z = 356, turn = -1.6, s = 1, big = true },
		{ k = "horse", n = 4, x = 2660, z = 316, turn = -1.5, s = 1.1, big = true },
	},
} :: any
-- how far from the middle of the broken piece a place is
function Land.offPlate(x: number, z: number): number
	return sqrt((x - Land.EDGE.x) ^ 2 + (z - Land.EDGE.z) ^ 2)
end

--[[ THE STANDING HERD: seventy horses of stone, every one of them on its way to the Edge. One of them still breathes
(server/HunterLive/SteppeHerd). `alive`: those it can be, by their number in `things`; `run`: the way it takes once it is
awake, round them all. ]]
Land.HERD = { x = 1960, z = -1150, things = {}, alive = {}, long = 0, run = {} } :: any
do
	local H = Land.HERD
	local dir = V(Land.EDGE.x - H.x, 0, Land.EDGE.z - H.z).Unit
	local side = V(-dir.Z, 0, dir.X)
	local turn = math.atan2(-dir.X, -dir.Z)
	-- (a herd on the run: narrow in front, wide behind, nobody on another's heels)
	for row = 0, 14 do
		local n = min(8, 2 + floor(row * 0.62))
		for k = 1, n do
			local a, b, c = hash(row, k, 41), hash(row, k, 42), hash(row, k, 43)
			local ahead = 250 - row * 36 + (a - 0.5) * 20
			local off = (k - (n + 1) / 2) * (31 + row * 1.6) + (b - 0.5) * 15
			local x, z = H.x + dir.X * ahead + side.X * off, H.z + dir.Z * ahead + side.Z * off
			if Land.solid(x, z) and Land.inside(x, z) > 20 and Land.offTrail(x, z) > 13 then
				table.insert(H.things, { k = "horse", n = if c < 0.12 then 3 elseif c < 0.3 then 1 elseif c < 0.65 then 2 else 4, x = x, z = z, turn = turn + (a - 0.5) * 0.35, s = 0.86 + b * 0.3, big = true, herd = true })
				if row >= 3 and row <= 12 and k > 1 and k < n then
					table.insert(H.alive, #H.things)
				end
			end
		end
	end
	-- the way round them: a long bent ring, closed, a node every few studs
	local last = nil
	for i = 0, 119 do
		local a = i / 120 * math.pi * 2
		local r = 1 + 0.09 * sin(a * 3 + 0.6)
		local ahead, off = cos(a) * 372 * r - 14, sin(a) * (252 - 66 * cos(a)) * r
		local x, z = H.x + dir.X * ahead + side.X * off, H.z + dir.Z * ahead + side.Z * off
		if last then
			H.long += sqrt((x - last[1]) ^ 2 + (z - last[2]) ^ 2)
		end
		last = { x, z, H.long }
		H.run[i + 1] = last
	end
	H.long += sqrt((H.run[1][1] - last[1]) ^ 2 + (H.run[1][2] - last[2]) ^ 2)
end
-- where it is after so many studs of that way: x, z, and which way it goes there
function Land.herdAt(far: number): (number, number, number, number)
	local H = Land.HERD
	far %= H.long
	local n = #H.run
	local lo, hi = 1, n
	while lo < hi do
		local m = floor((lo + hi + 1) / 2)
		if H.run[m][3] <= far then
			lo = m
		else
			hi = m - 1
		end
	end
	local a, b = H.run[lo], H.run[lo % n + 1]
	local long = (if lo == n then H.long else b[3]) - a[3]
	local k = (far - a[3]) / math.max(long, 1e-3)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local l = math.max(sqrt(dx * dx + dz * dz), 1e-3)
	return a[1] + dx * k, a[2] + dz * k, dx / l, dz / l
end
-- the nearest place of that way to somebody
function Land.herdNear(x: number, z: number): number
	local best, bd = 0, math.huge
	for _, q in Land.HERD.run do
		local d = (q[1] - x) ^ 2 + (q[2] - z) ^ 2
		if d < bd then
			best, bd = q[3], d
		end
	end
	return best
end

function Land.things(ti: number, tj: number): { any }
	local key = ti * 100 + tj
	if THINGS[key] then
		return THINGS[key]
	end
	local out = {}
	local x0, z0, x1, z1 = Land.tileBox(ti, tj)
	local STEP = 96
	for a = 0, Land.TILE / STEP - 1 do
		for b = 0, Land.TILE / STEP - 1 do
			local cx, cz = x0 + a * STEP, z0 + b * STEP
			local h = hash(cx, cz, 1)
			local x, z = cx + hash(cx, cz, 2) * STEP, cz + hash(cx, cz, 3) * STEP
			local turn = hash(cx, cz, 4) * math.pi * 2
			local where = Land.region(x, z)
			local rim = Land.inside(x, z)
			if rim > 14 and rim < 70 and h < 0.5 and clearOf(x, z, 12) then
				table.insert(out, { k = if h < 0.12 then "spire" else "slab", x = x, z = z, turn = turn, s = 0.7 + h * 1.4 })
			elseif h < 0.075 and clearOf(x, z, 22) then
				table.insert(out, { k = "stone", x = x, z = z, turn = turn, s = 0.7 + hash(cx, cz, 5) * 1.3 })
			elseif h > (if where == "grass" then 0.93 elseif where == "mirror" then 0.95 elseif where == "herd" then 0.965 else 0.982) and clearOf(x, z, 26) then
				table.insert(out, { k = "tree", x = x, z = z, turn = 0.5 + hash(cx, cz, 5) * 0.5, s = 0.8 + hash(cx, cz, 6) * 0.7, big = true })
			end
		end
	end
	-- the trails' markers: left and right by turns, one every 230 studs or so
	for n, p in Land.TRAILS do
		local since, side = 120, 1
		for i = 1, #p.nodes - 1 do
			local a, b = p.nodes[i], p.nodes[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local l = sqrt(dx * dx + dz * dz)
			for d = 0, l - 1, 10 do
				since += 10
				if since >= 230 then
					local x, z = a[1] + dx * d / l + dz / l * side * (p.w / 2 + 13), a[2] + dz * d / l - dx / l * side * (p.w / 2 + 13)
					if Land.solid(x, z) and Land.inside(x, z) > 12 and Land.offTrail(x, z) > 3 and sqrt((x - Land.CAMP.x) ^ 2 + (z - Land.CAMP.z) ^ 2) > Land.CAMP.r and Land.offLake(x, z) > 20 then
						since, side = 0, -side
						if x >= x0 and x < x1 and z >= z0 and z < z1 then
							table.insert(out, { k = "marker", x = x, z = z, turn = math.atan2(dx, dz), s = 0.9 + hash(n, d) * 0.3, big = true })
						end
					end
				end
			end
		end
	end
	for _, all in { Land.BONES, Land.CANYON.things, Land.EDGE.things, Land.HERD.things } do
		for _, q in all do
			if q.x >= x0 and q.x < x1 and q.z >= z0 and q.z < z1 then
				table.insert(out, q)
			end
		end
	end
	THINGS[key] = out
	return out
end

return Land
