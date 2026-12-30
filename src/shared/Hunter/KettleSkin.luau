--[[
	THE CRATER OF KETTLEHORN, ITS SHAPES (BitLeveling, shared; Hunter/LavaLay says where they stand, client/LavaWorld builds
	them, tools/blender/island_shots draws them). The crater is a drum: a floor of six-sided pillars in a lake of lava, the
	torn hoops of something older than the island round it, and pillars of basalt up the walls that the lake lights from below.

		KettleSkin.hex(v)     one pillar of the floor: its top at y = 0, `Rules.HEX.w` from side to side, 44 deep
		KettleSkin.hoop(v)    a torn hoop of an old drum: copper gone green, standing on its broken end, y = 0 in the lake
		KettleSkin.organ(v)   five pillars grown together, y = 0 in the lake, up to 1 high (scaled where they stand)
		KettleSkin.HEXES, .HOOPS, .ORGANS   how many different ones
	Light is painted on: what is near the lake is warm. So it is there on a weak phone too. b as in Hunter/LandSkin.
]]
local V, CF = Vector3.new, CFrame.new
local sin, cos, floor, max, min, pi = math.sin, math.cos, math.floor, math.max, math.min, math.pi
local rgb = Color3.fromRGB

local Skin = {}
Skin.HEXES, Skin.HOOPS, Skin.ORGANS = 4, 3, 4
local WIDE = 30 -- (Rules.HEX.w)

local TOP, WORN, SIDE, DEEP = rgb(92, 84, 90), rgb(138, 126, 124), rgb(58, 52, 60), rgb(34, 30, 38) -- art: basalt walked on, its worn edge, its side, where no light comes
local WARM, HOT, EDGE = rgb(150, 62, 36), rgb(236, 112, 42), rgb(255, 184, 92) -- art: rock lit by lava, rock beside lava, rock about to melt
local COPPER, PATINA, OLD, TORN = rgb(176, 104, 62), rgb(92, 150, 134), rgb(66, 104, 98), rgb(226, 158, 92) -- art: old copper, its green, the green in the shade, where it broke

local function hash(a: number, b: number, c: number?): number
	local x = sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return x - floor(x)
end
local function new(): any
	return { pos = {}, col = {}, tri = {} }
end
local function add(b: any, p: Vector3, c: Color3): number
	table.insert(b.pos, p)
	table.insert(b.col, c)
	return #b.pos
end
local function tri(b: any, x: number, y: number, z: number)
	table.insert(b.tri, x)
	table.insert(b.tri, y)
	table.insert(b.tri, z)
end
-- (counted so that a face looks out: a, b along its foot, c, d over them)
local function quad(b: any, x: number, y: number, z: number, w: number)
	tri(b, x, z, y)
	tri(b, y, z, w)
end
-- (the same, for a shape that is bent: whichever way round looks away from `c`)
local function out3(b: any, x: number, y: number, z: number, c: Vector3)
	local p, q, r = b.pos[x], b.pos[y], b.pos[z]
	if (q - p):Cross(r - p):Dot((p + q + r) / 3 - c) >= 0 then
		tri(b, x, y, z)
	else
		tri(b, x, z, y)
	end
end
-- the lake's light on something `y` over it (studs), for something about `far` high
local function lit(base: Color3, y: number, far: number): Color3
	local k = math.clamp(1 - y / far, 0, 1)
	return base:Lerp(WARM, 0.86 * k):Lerp(HOT, max(0, k - 0.6) * 1.7):Lerp(EDGE, max(0, k - 0.9) * 5)
end

-- ── one pillar of the floor ──
function Skin.hex(v: number): any
	local b = new()
	local R = (WIDE - 0.9) / 2 / cos(pi / 6)
	-- the middle of its top a little hollow, then the worn ring, the rounded edge, and down
	local mid = add(b, V(0, -0.1, 0), TOP:Lerp(DEEP, 0.12))
	local rings = {
		{ 0.5, 0, 0 }, { 0.86, 0.02, 0.35 }, { 0.965, -0.12, 0.85 }, { 1, -0.9, 0 }, { 0.985, -2.6, 0 }, { 1, -5.2, 0 }, { 0.99, -9, 0 }, { 1, -44, 0 },
	}
	local ids = {}
	for j, q in rings do
		ids[j] = {}
		-- (a corner, and a place between it and the next: the sides aren't flat)
		for i = 0, 11 do
			local a = (i / 12 + 1 / 12) * 2 * pi
			local corner = i % 2 == 0
			local r = R * q[1] * (if corner then 1 else cos(pi / 6) * (if j >= 4 then 1.0 - 0.02 * hash(i, j, v) else 1))
			local jag = if j == 3 or j == 4 then (hash(i, v, 3) - 0.35) * 0.7 else 0
			local color
			if j <= 3 then
				color = TOP:Lerp(WORN, q[3] * (0.55 + 0.45 * hash(i, j, v + 5))):Lerp(DEEP, 0.16 * hash(i, v, 8))
			else
				-- (3.6 studs from its top the lake begins)
				local lake = q[2] + 3.8
				color = lit(SIDE:Lerp(DEEP, 0.4 * hash(i, j, v + 2)), max(0, lake + 0.6), 6.4)
			end
			ids[j][i] = add(b, V(cos(a) * r, q[2] - max(0, jag), sin(a) * r), color)
		end
	end
	for i = 0, 11 do
		local n = (i + 1) % 12
		tri(b, mid, ids[1][n], ids[1][i])
		for j = 1, #rings - 1 do
			quad(b, ids[j + 1][i], ids[j + 1][n], ids[j][i], ids[j][n])
		end
	end
	-- (old scores in its top, like the rings of a drum: dark, thin, never in the way)
	for k = 1, 3 do
		local a0 = hash(k, v, 11) * 2 * pi
		local r = R * (0.3 + 0.2 * k)
		local last = nil
		for q = 0, 4 do
			local a = a0 + q * 0.16
			local w = 0.32 * (1 - math.abs(q - 2) / 2.6)
			local x = add(b, V(cos(a) * (r - w), 0.09, sin(a) * (r - w)), DEEP)
			local y = add(b, V(cos(a) * (r + w), 0.09, sin(a) * (r + w)), DEEP)
			if last then
				tri(b, last[1], y, last[2])
				tri(b, last[1], x, y)
			end
			last = { x, y }
		end
	end
	return b
end

-- ── a torn hoop ── a band of copper bent round, with bolts, and its two ends ripped
function Skin.hoop(v: number): any
	local b = new()
	local spec = ({ { r = 46, from = -0.62, to = 2.2, w = 11, thick = 3 }, { r = 38, from = 0.35, to = 3.5, w = 9, thick = 2.6 }, { r = 30, from = -0.5, to = 1.35, w = 8.4, thick = 2.4 } })[v]
	local n = math.ceil((spec.to - spec.from) * spec.r / 7.5)
	local last = nil
	local function core(i: number): Vector3
		local a = spec.from + (spec.to - spec.from) * i / n
		return V(cos(a), sin(a), 0) * (spec.r + spec.thick / 2) + V(0, spec.r * 0.55, 0)
	end
	local function ring(i: number): any
		local u = i / n
		local a = spec.from + (spec.to - spec.from) * u
		local torn = if i == 0 or i == n then 1 else 0
		local bent = 1 + 0.03 * sin(a * 5 + v)
		local out = V(cos(a), sin(a), 0)
		local set = {}
		for k, q in { { -1, 0 }, { 1, 0 }, { 1, 1 }, { -1, 1 } } do
			local rip = torn * (hash(i, k, v) - 0.4) * 9
			local at = out * (spec.r * bent + q[2] * spec.thick) + V(0, 0, q[1] * spec.w / 2 * (1 - 0.3 * torn)) + V(-sin(a), cos(a), 0) * rip
			local p = at + V(0, spec.r * 0.55, 0)
			local tone = COPPER:Lerp(PATINA, 0.35 + 0.6 * hash(i, k, v + 9)):Lerp(OLD, if q[2] == 0 then 0.5 else 0.12)
			if torn > 0 then
				tone = tone:Lerp(TORN, 0.6)
			end
			set[k] = add(b, p, lit(tone, max(0, p.Y - 1), 26))
		end
		return set
	end
	for i = 0, n do
		local set = ring(i)
		if last then
			for k = 1, 4 do
				local m = k % 4 + 1
				local c = (core(i) + core(i - 1)) / 2
				out3(b, last[k], last[m], set[k], c)
				out3(b, last[m], set[k], set[m], c)
			end
		end
		if i == 0 or i == n then
			local c = core(if i == 0 then 1 else n - 1)
			out3(b, set[1], set[2], set[3], c)
			out3(b, set[1], set[3], set[4], c)
		end
		last = set
		-- (a bolt on every other plate)
		if i > 0 and i < n and i % 2 == 0 then
			local a = spec.from + (spec.to - spec.from) * i / n
			local out = V(cos(a), sin(a), 0)
			local side = V(-sin(a), cos(a), 0)
			for s = -1, 1, 2 do
				local at = out * (spec.r + spec.thick) + V(0, spec.r * 0.55, s * spec.w * 0.3)
				local tip = add(b, at + out * 1.5, TORN:Lerp(PATINA, 0.3))
				local foot = {}
				for q = 1, 5 do
					local w = q / 5 * 2 * pi
					foot[q] = add(b, at + side * cos(w) * 1.3 + V(0, 0, sin(w) * 1.3), COPPER:Lerp(OLD, 0.5))
				end
				for q = 1, 5 do
					out3(b, foot[q], foot[q % 5 + 1], tip, at)
				end
			end
		end
	end
	return b
end

-- ── five pillars grown together ── 1 high, about 0.62 across; its foot is where the lake is
function Skin.organ(v: number): any
	local b = new()
	for k = 1, 5 do
		local a = k * 2.4 + v
		local d = if k == 1 then 0 else 0.13 + 0.06 * hash(k, v)
		local x, z = cos(a) * d * 1.25, sin(a) * d * 0.7
		local high = if k == 1 then 1 else 0.34 + 0.5 * hash(k, v, 4)
		local r = 0.1 + 0.03 * hash(k, v, 5)
		local lean = V((hash(k, v, 6) - 0.5) * 0.05, 0, (hash(k, v, 7) - 0.5) * 0.05)
		local rows = {}
		local levels = { -0.12, 0.05, 0.15, 0.34, high * 0.7 + 0.12, high }
		for j, y in levels do
			rows[j] = {}
			for i = 0, 5 do
				local w = (i / 6) * 2 * pi + v
				local stone = SIDE:Lerp(TOP, 0.4 * hash(i, k, v)):Lerp(DEEP, 0.3 * hash(i + j, k, v + 1))
				local slope = if j == #levels then (hash(i, k, 8) - 0.5) * 0.03 else 0
				rows[j][i] = add(b, V(x + cos(w) * r, y + slope, z + sin(w) * r) + lean * y, lit(stone, max(0, y), 0.42))
			end
		end
		for i = 0, 5 do
			local n = (i + 1) % 6
			for j = 1, #levels - 1 do
				quad(b, rows[j][i], rows[j][n], rows[j + 1][i], rows[j + 1][n])
			end
		end
		local top = add(b, V(x, high + 0.012, z) + lean * high, WORN:Lerp(TOP, 0.5))
		for i = 0, 5 do
			tri(b, top, rows[#levels][(i + 1) % 6], rows[#levels][i])
		end
	end
	return b
end

-- ── a valve of his ── a pipe out of the rock with a wheel on it: Skin.valve() the pipe, Skin.wheel() what turns (its
-- middle at the origin, lying flat)
function Skin.valve(): any
	local b = new()
	local line = { { 2.3, -0.4 }, { 2.3, 0.5 }, { 1.5, 0.9 }, { 1.35, 3.6 }, { 1.9, 4 }, { 1.9, 4.9 }, { 1.1, 5.2 }, { 0.5, 5.5 }, { 0.5, 6.7 } }
	local rows = {}
	for j, q in line do
		rows[j] = {}
		for i = 0, 8 do
			local a = i / 9 * 2 * pi
			local tone = COPPER:Lerp(PATINA, 0.3 + 0.6 * hash(i, j, 3)):Lerp(OLD, if j % 2 == 0 then 0.35 else 0)
			rows[j][i] = add(b, V(cos(a) * q[1], q[2], sin(a) * q[1]), lit(tone, max(0, q[2]), 3))
		end
	end
	for j = 1, #line - 1 do
		for i = 0, 8 do
			quad(b, rows[j][i], rows[j][(i + 1) % 9], rows[j + 1][i], rows[j + 1][(i + 1) % 9])
		end
	end
	return b
end
function Skin.wheel(): any
	local b = new()
	local R, r = 2.7, 0.36
	local rows = {}
	for i = 0, 13 do
		local a = i / 14 * 2 * pi
		local mid = V(cos(a) * R, 0, sin(a) * R)
		rows[i] = {}
		for k = 0, 4 do
			local w = k / 5 * 2 * pi
			rows[i][k] = add(b, mid + V(cos(a) * cos(w) * r, sin(w) * r, sin(a) * cos(w) * r), TORN:Lerp(COPPER, 0.5 + 0.4 * hash(i, k)))
		end
	end
	for i = 0, 13 do
		local n = (i + 1) % 14
		local a = (i + 0.5) / 14 * 2 * pi
		for k = 0, 4 do
			local m = (k + 1) % 5
			local c = V(cos(a) * R, 0, sin(a) * R)
			out3(b, rows[i][k], rows[i][m], rows[n][k], c)
			out3(b, rows[i][m], rows[n][k], rows[n][m], c)
		end
	end
	for s = 0, 2 do
		local a = s / 3 * 2 * pi
		local d, e = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
		local set = {}
		for k, q in { { 0, -1, -1 }, { 0, 1, -1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, -1, -1 }, { 1, 1, -1 }, { 1, 1, 1 }, { 1, -1, 1 } } do
			set[k] = add(b, d * (q[1] * R) + e * (q[2] * 0.24) + V(0, q[3] * 0.2, 0), COPPER:Lerp(OLD, 0.4))
		end
		for k = 1, 4 do
			local m = k % 4 + 1
			local c = d * (R / 2)
			out3(b, set[k], set[m], set[k + 4], c)
			out3(b, set[m], set[k + 4], set[m + 4], c)
		end
	end
	return b
end

-- where the hoops and the pillars stand round the lake: { x, z, turn, lean, high } (LavaLay)
Skin.AT = {
	hoops = {
		{ 1, CF(-92, 0, -238) * CFrame.Angles(0, 0.62, 0) * CFrame.Angles(0.16, 0, 0) },
		{ 2, CF(96, 0, -222) * CFrame.Angles(0, -0.7, 0) * CFrame.Angles(-0.2, 0, 0.05) },
		{ 3, CF(-104, 0, -140) * CFrame.Angles(0, 1.35, 0) * CFrame.Angles(0.1, 0, -0.1) },
	},
	organs = {} :: { any },
}
do
	local list = Skin.AT.organs
	local function wall(x0: number, z0: number, x1: number, z1: number, n: number, turn: number)
		for i = 1, n do
			local u = (i - 0.5) / n
			table.insert(list, { x0 + (x1 - x0) * u + (hash(i, turn, 1) - 0.5) * 6, z0 + (z1 - z0) * u + (hash(i, turn, 2) - 0.5) * 6, turn + hash(i, turn, 3), 46 + 58 * hash(i, turn, 4) })
		end
	end
	wall(-112, -274, -26, -276, 4, 0)
	wall(26, -276, 116, -274, 4, 0.4)
	wall(-125, -268, -125, -200, 3, 1.4)
	wall(-152, -190, -152, -148, 2, 1.7)
	wall(-125, -138, -125, -92, 2, 1.2)
	wall(125, -268, 125, -200, 3, 1.5)
	wall(152, -190, 152, -148, 2, 1.1)
	wall(125, -138, 125, -92, 2, 1.3)
	wall(-84, -90, -66, -86, 1, 0.3)
	wall(66, -86, 84, -90, 1, 0.8)
end
return Skin
