--!native
--!optimize 2
--[[
	THE FILMS' SHAPES (client/Films), worked out here and built on the player's own device: nothing is
	uploaded, no asset ids. Each builder gives a plain table
		{ v = { Vector3 }, t = { i, j, k, ... }, c = { Color3 }?, uv = { Vector2 }?, size, mid }
	with the box round it centred on 0 (mid = where the shape's own origin went), which client/Films/Kit
	makes a MeshPart of. Pieces that are many (feathers, petals, billows, rocks) are one shape used often.
	Own designs, all of them.

		Shapes.get(name) -> shape      built once, kept
		Shapes.names                   every name
	A shape's own frame: feathers and leaves run from their root (0,0,0) up +Y to 1 and face +Z; what
	stands on the ground stands on y = 0 and is 1 high; billows, rocks and drops are about 1 across.
]]
local F = require(script.Parent:WaitForChild("FilmMath"))
local h, hs, hv, fbm = F.h, F.hs, F.hv, F.fbm
local V, C3 = Vector3.new, Color3.new
local sin, cos, pi, max, min, abs, sqrt, floor, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp

local Shapes: any = { names = {} }
local make: { [string]: () -> any } = {}
local kept: { [string]: any } = {}

local function new(): any
	return { v = {}, t = {}, c = {} }
end
local function vert(m: any, p: Vector3, shade: any): number
	table.insert(m.v, p)
	m.c[#m.v] = if type(shade) == "number" then C3(shade, shade, shade) else shade or C3(1, 1, 1)
	return #m.v
end
local function tri(m: any, a: number, b: number, c: number)
	local t = m.t
	t[#t + 1], t[#t + 2], t[#t + 3] = a, b, c
end
local function quad(m: any, a: number, b: number, c: number, d: number)
	tri(m, a, b, c)
	tri(m, a, c, d)
end
-- a face of its own corners: a hard edge all round it
local function flat(m: any, pts: { Vector3 }, shade: any)
	local id = {}
	for i, p in pts do
		id[i] = vert(m, p, if type(shade) == "table" then shade[i] else shade)
	end
	for i = 2, #pts - 1 do
		tri(m, id[1], id[i], id[i + 1])
	end
end
-- every triangle gets corners of its own (a cut, faceted look)
local function facet(m: any, jitter: number?): any
	local o = new()
	for i = 1, #m.t, 3 do
		local a, b, c = m.t[i], m.t[i + 1], m.t[i + 2]
		local s = 1 - (jitter or 0) * h(i, 3)
		local mean = C3(clamp((m.c[a].R + m.c[b].R + m.c[c].R) / 3 * s, 0, 1), clamp((m.c[a].G + m.c[b].G + m.c[c].G) / 3 * s, 0, 1), clamp((m.c[a].B + m.c[b].B + m.c[c].B) / 3 * s, 0, 1))
		flat(o, { m.v[a], m.v[b], m.v[c] }, mean)
	end
	return o
end
local function join(m: any, o: any, cf: CFrame?, s: any?)
	local n = #m.v
	for i, p in o.v do
		local q = if s then p * s else p
		vert(m, if cf then cf:PointToWorldSpace(q) else q, o.c[i])
	end
	for _, i in o.t do
		table.insert(m.t, i + n)
	end
end
-- a tapering tube along points: { { p, radius } }
local function tube(m: any, path: { any }, sides: number, shade: any)
	local ring = {}
	local up = V(0.13, 0.29, 0.95).Unit
	for i, q in path do
		local a, b = path[max(1, i - 1)][1], path[min(#path, i + 1)][1]
		local d = (b - a).Unit
		local x = d:Cross(up).Unit
		local y = x:Cross(d)
		ring[i] = {}
		for k = 0, sides - 1 do
			local w = k / sides * 2 * pi
			ring[i][k + 1] = vert(m, q[1] + (x * cos(w) + y * sin(w)) * q[2], if type(shade) == "function" then shade(i / #path, k / sides) else shade)
		end
	end
	for i = 1, #path - 1 do
		for k = 1, sides do
			local n = k % sides + 1
			quad(m, ring[i][k], ring[i][n], ring[i + 1][n], ring[i + 1][k])
		end
	end
	local tip = vert(m, path[#path][1], if type(shade) == "function" then shade(1, 0) else shade)
	for k = 1, sides do
		tri(m, ring[#path][k], ring[#path][k % sides + 1], tip)
	end
end
-- a ball of triangles: 0 = 20 of them, each step four times as many
local function ball(steps: number): any
	local m = new()
	local g = (1 + sqrt(5)) / 2
	for _, p in { { -1, g, 0 }, { 1, g, 0 }, { -1, -g, 0 }, { 1, -g, 0 }, { 0, -1, g }, { 0, 1, g }, { 0, -1, -g }, { 0, 1, -g }, { g, 0, -1 }, { g, 0, 1 }, { -g, 0, -1 }, { -g, 0, 1 } } do
		vert(m, V(p[1], p[2], p[3]).Unit, 1)
	end
	m.t = { 1, 12, 6, 1, 6, 2, 1, 2, 8, 1, 8, 11, 1, 11, 12, 2, 6, 10, 6, 12, 5, 12, 11, 3, 11, 8, 7, 8, 2, 9, 4, 10, 5, 4, 5, 3, 4, 3, 7, 4, 7, 9, 4, 9, 10, 5, 10, 6, 3, 5, 12, 7, 3, 11, 9, 7, 8, 10, 9, 2 }
	for _ = 1, steps do
		local half, t = {}, {}
		local function mid(a: number, b: number): number
			local k = min(a, b) * 100000 + max(a, b)
			if not half[k] then
				half[k] = vert(m, ((m.v[a] + m.v[b]) / 2).Unit, 1)
			end
			return half[k]
		end
		for i = 1, #m.t, 3 do
			local a, b, c = m.t[i], m.t[i + 1], m.t[i + 2]
			local x, y, z = mid(a, b), mid(b, c), mid(c, a)
			for _, q in { a, x, z, b, y, x, c, z, y, x, y, z } do
				table.insert(t, q)
			end
		end
		m.t = t
	end
	return m
end

-- ══ FEATHERS ═══════════════════════════════════════════════════════════
-- a closed blade: rows up its length, a front and a back that meet in thin edges
local function blade(m: any, o: any)
	local n, last = o.rows, nil
	for i = 0, n do
		local y = i / n
		local l, r = o.width(y)
		local mid = o.line and o.line(y) or V(0, y, 0)
		local thick = (o.thick or 0.014) * (if o.taper then o.taper(y) else (1 - y * 0.75))
		local z = (o.bend or 0) * y * y
		local cup = o.cup or 0
		local s0, s1 = o.shade(y, -1), o.shade(y, 1)
		local a = vert(m, mid + V(-l, 0, z - cup * l), s0)
		local b = vert(m, mid + V(0, 0, z + thick), o.shade(y, 0))
		local c = vert(m, mid + V(r, 0, z - cup * r), s1)
		local d = vert(m, mid + V(0, 0, z - thick), o.shade(y, 0))
		if last then
			quad(m, last[1], last[2], b, a)
			quad(m, last[2], last[3], c, b)
			quad(m, last[3], last[4], d, c)
			quad(m, last[4], last[1], a, d)
		end
		last = { a, b, c, d }
	end
end
local function vaneWidth(y: number): number
	-- a bare quill, wide by a quarter of it, a round tip
	if y < 0.07 then
		return 0.012
	end
	local k = (y - 0.07) / 0.93
	return 0.012 + 0.1 * min(1, k * 4.2) ^ 0.7 * (1 - k ^ 5) ^ 0.62
end
-- the plain feather: torn where the barbs part (sand)
make.quill = function()
	local m = new()
	blade(m, {
		rows = 18,
		width = function(y)
			local i = floor(y * 18 + 0.5)
			local w = vaneWidth(y)
			local cutL, cutR = if i == 7 or i == 12 then 0.45 else 1, if i == 5 or i == 10 or i == 14 then 0.4 else 1
			return w * 0.62 * cutL, w * 1.2 * cutR
		end,
		bend = -0.06, cup = 0.22, thick = 0.016,
		shade = function(y, side)
			return if side == 0 then 0.78 else 1 - 0.18 * (floor(y * 18) % 2)
		end,
	})
	return m
end
-- water: a full, smooth blade with the run of the water in it, its tip gone to drops
make.ripple = function()
	local m = new()
	blade(m, {
		rows = 20,
		line = function(y)
			return V(0.018 * sin(y * 9), y * 0.9, 0)
		end,
		width = function(y)
			local w = vaneWidth(y)
			return w * (0.75 + 0.16 * sin(y * 19)), w * (1.12 + 0.18 * sin(y * 17 + 1.7))
		end,
		thick = 0.03, bend = -0.05, cup = 0.1,
		taper = function(y)
			return 0.75 + 0.45 * sin(y * 24)
		end,
		shade = function(y, side)
			return if side == 0 then 0.82 + 0.18 * sin(y * 24) else 1
		end,
	})
	for i, d in { { 0.02, 0.945, 0.03 }, { -0.035, 0.975, 0.019 }, { 0.045, 0.99, 0.014 } } do
		join(m, ball(1), CFrame.new(d[1], d[2], -0.05) * CFrame.Angles(0, i, 0), V(d[3] * 0.8, d[3] * 1.5, d[3] * 0.7))
	end
	return m
end
-- one cut crystal: a six-sided needle
local function needle(m: any, cf: CFrame, len: number, wide: number, deep: number, seed: number)
	local rings = { { 0, 0.25 }, { 0.16, 0.85 }, { 0.44, 1 }, { 0.8, 0.62 } }
	local pts = {}
	for i, r in rings do
		pts[i] = {}
		for k = 0, 5 do
			local a = (k + 0.5) / 6 * 2 * pi
			local j = 1 + 0.16 * hs(seed + k, i)
			pts[i][k + 1] = cf:PointToWorldSpace(V(cos(a) * wide * r[2] * j, r[1] * len, sin(a) * deep * r[2] * j))
		end
	end
	local tip = cf:PointToWorldSpace(V(wide * 0.25 * hs(seed, 9), len, 0))
	for k = 1, 6 do
		local n = k % 6 + 1
		local s = 0.76 + 0.24 * h(seed + k, 4)
		for i = 1, #rings - 1 do
			flat(m, { pts[i][n], pts[i][k], pts[i + 1][k], pts[i + 1][n] }, { s * 0.9, s * 0.9, s, s })
		end
		flat(m, { pts[#rings][n], pts[#rings][k], tip }, { s, s, 1 })
	end
	flat(m, { pts[1][1], pts[1][2], pts[1][3], pts[1][4], pts[1][5], pts[1][6] }, 0.7)
end
make.crystal = function()
	local m = new()
	needle(m, CFrame.new(), 1, 0.078, 0.026, 3)
	needle(m, CFrame.new(0.05, 0.12, 0.004) * CFrame.Angles(0, 0, -0.2), 0.56, 0.042, 0.02, 11)
	needle(m, CFrame.new(-0.045, 0.2, -0.004) * CFrame.Angles(0, 0, 0.17), 0.42, 0.034, 0.018, 23)
	return m
end
-- the light in its edges
make.crystalEdge = function()
	local m = new()
	tube(m, { { V(0, 0.03, 0.02), 0.003 }, { V(0.004, 0.4, 0.029), 0.0055 }, { V(0, 0.8, 0.019), 0.0045 }, { V(0.006, 0.99, 0), 0.0015 } }, 3, 1)
	tube(m, { { V(0.055, 0.17, 0.02), 0.003 }, { V(0.115, 0.42, 0.022), 0.004 }, { V(0.158, 0.65, 0.004), 0.001 } }, 3, 1)
	tube(m, { { V(-0.045, 0.24, 0.016), 0.003 }, { V(-0.085, 0.42, 0.018), 0.0035 }, { V(-0.112, 0.6, 0), 0.001 } }, 3, 1)
	return m
end
-- stone: a split slab, chipped round its edge
local SLAB = { { -0.03, 0 }, { 0.035, 0.01 }, { 0.09, 0.16 }, { 0.112, 0.4 }, { 0.092, 0.63 }, { 0.1, 0.72 }, { 0.055, 0.9 }, { 0.012, 1 }, { -0.03, 0.88 }, { -0.055, 0.66 }, { -0.045, 0.58 }, { -0.078, 0.36 }, { -0.062, 0.14 } }
make.slab = function()
	local m = new()
	local n = #SLAB
	local c = V(0.012, 0.45, 0)
	for side = -1, 1, 2 do
		local hub = c + V(0, 0, side * 0.03)
		for i = 1, n do
			local a, b = SLAB[i], SLAB[i % n + 1]
			local pa, pb = V(a[1], a[2], 0), V(b[1], b[2], 0)
			local ia, ib = pa:Lerp(c, 0.26) + V(0, 0, side * (0.021 + 0.007 * h(i, side))), pb:Lerp(c, 0.26) + V(0, 0, side * (0.021 + 0.007 * h(i % n + 1, side)))
			local ea, eb = pa + V(0, 0, side * 0.008), pb + V(0, 0, side * 0.008)
			local s = 0.66 + 0.34 * h(i, side + 5)
			if side > 0 then
				flat(m, { ea, eb, ib, ia }, s)
				flat(m, { ia, ib, hub }, 0.8 + 0.2 * h(i, 8))
				flat(m, { pa - V(0, 0, 0.008), pb - V(0, 0, 0.008), eb, ea }, s * 0.8)
			else
				flat(m, { eb, ea, ia, ib }, s)
				flat(m, { ib, ia, hub }, 0.8 + 0.2 * h(i, 9))
			end
		end
	end
	return m
end
make.slabVein = function()
	local m = new()
	for side = -1, 1, 2 do
		local z = 0.033 * side
		tube(m, { { V(0.005, 0.05, z * 0.8), 0.004 }, { V(0.03, 0.2, z), 0.007 }, { V(-0.012, 0.36, z), 0.0075 }, { V(0.034, 0.53, z), 0.007 }, { V(0.008, 0.7, z), 0.006 }, { V(0.02, 0.9, z * 0.6), 0.002 } }, 4, 1)
		tube(m, { { V(-0.012, 0.36, z), 0.005 }, { V(-0.045, 0.45, z * 0.85), 0.004 }, { V(-0.05, 0.53, z * 0.6), 0.001 } }, 3, 1)
		tube(m, { { V(0.034, 0.53, z), 0.005 }, { V(0.07, 0.6, z * 0.85), 0.004 }, { V(0.082, 0.69, z * 0.6), 0.001 } }, 3, 1)
	end
	return m
end
-- one leaf, folded along its middle
local function leafAt(m: any, cf: CFrame, len: number, wide: number, shade: any, dark: any)
	local a, b, c, d = V(0, 0, 0), V(wide, len * 0.42, wide * 0.3), V(0, len, 0), V(-wide, len * 0.42, wide * 0.3)
	local mid = V(0, len * 0.45, -wide * 0.1)
	local p = {}
	for i, q in { a, b, c, d, mid } do
		p[i] = cf:PointToWorldSpace(q)
	end
	flat(m, { p[1], p[2], p[5] }, { dark, shade, shade })
	flat(m, { p[2], p[3], p[5] }, shade)
	flat(m, { p[3], p[4], p[5] }, shade)
	flat(m, { p[4], p[1], p[5] }, { shade, dark, shade })
	flat(m, { p[2], p[1], p[5] }, dark)
	flat(m, { p[3], p[2], p[5] }, dark)
	flat(m, { p[4], p[3], p[5] }, dark)
	flat(m, { p[1], p[4], p[5] }, dark)
end
make.frond = function()
	local m = new()
	local path = {}
	for i = 0, 8 do
		local y = i / 8
		table.insert(path, { V(0.012 * sin(y * 4), y * 0.92, -0.05 * y * y), 0.008 * (1 - y * 0.8) })
	end
	tube(m, path, 4, C3(0.62, 0.5, 0.3))
	for i = 1, 13 do
		local y = 0.1 + i / 13 * 0.8
		local w = 0.135 * min(1, (y + 0.1) * 2.2) * (1 - (max(0, y - 0.35) / 0.75) ^ 2)
		for side = -1, 1, 2 do
			local s = 0.78 + 0.22 * h(i, side)
			leafAt(m, CFrame.new(0.012 * sin(y * 4), y * 0.92, -0.05 * y * y) * CFrame.Angles(0.12 * side, 0, -side * (0.85 - y * 0.35)) * CFrame.Angles(0, 0.3 * side, 0), w * (1 + 0.12 * hs(i, side)), 0.026, C3(s, s, s), C3(s * 0.66, s * 0.72, s * 0.6))
		end
	end
	leafAt(m, CFrame.new(0.012 * sin(3.7), 0.89, -0.04), 0.11, 0.028, 1, 0.7)
	return m
end
-- fire: a tongue that leans, with two that lick off it
local function tongue(m: any, cf: CFrame, len: number, wide: number, lean: number, seed: number)
	local o = new()
	blade(o, {
		rows = 14,
		line = function(y)
			return V(lean * y * y + 0.035 * sin(y * 7 + seed) * y, y, 0.02 * sin(y * 5 + seed) * y)
		end,
		width = function(y)
			local w = (0.18 + y * 2.6) * (1 - y) ^ 0.95
			w = min(w, 1) * (1 - y * 0.35)
			return w * wide * (0.9 + 0.14 * sin(y * 11 + seed)), w * wide * (1 + 0.16 * sin(y * 9 + seed * 2))
		end,
		thick = wide * 0.34, taper = function(y)
			return min(1, 0.3 + y * 3) * (1 - y)
		end,
		shade = function(y)
			return 1 - 0.3 * y
		end,
	})
	join(m, o, cf, len)
end
make.flame = function()
	local m = new()
	tongue(m, CFrame.new(), 1, 0.1, 0.06, 0.4)
	tongue(m, CFrame.new(0.05, 0.26, 0) * CFrame.Angles(0, 0, -0.42), 0.42, 0.11, 0.16, 2)
	tongue(m, CFrame.new(-0.045, 0.16, 0) * CFrame.Angles(0, 0, 0.36), 0.36, 0.11, -0.14, 4)
	tongue(m, CFrame.new(0.05, 0.5, 0) * CFrame.Angles(0, 0, -0.5), 0.26, 0.1, 0.18, 5)
	return m
end
make.flameCore = function()
	local m = new()
	tongue(m, CFrame.new(0, 0.01, 0), 0.78, 0.075, 0.05, 0.4)
	tongue(m, CFrame.new(0.035, 0.28, 0) * CFrame.Angles(0, 0, -0.4), 0.24, 0.08, 0.14, 2)
	return m
end

-- ══ SMALL PIECES ═════════════════════════════════════════════════════════
make.petal = function()
	local m = new()
	local rim = { V(0, 0, 0), V(0.3, 0.3, 0.1), V(0.4, 0.68, 0.17), V(0.2, 0.96, 0.1), V(0, 0.84, 0.03), V(-0.2, 0.96, 0.1), V(-0.4, 0.68, 0.17), V(-0.3, 0.3, 0.1) }
	local mid = V(0, 0.5, -0.03)
	for i = 1, #rim do
		local a, b = rim[i], rim[i % #rim + 1]
		local s = if i == 1 or i == #rim then 0.8 else 1
		flat(m, { a, b, mid }, { s, s, 0.92 })
		flat(m, { b, a, mid }, 0.86)
	end
	return m
end
make.leaf = function()
	local m = new()
	leafAt(m, CFrame.new(), 1, 0.27, 1, 0.72)
	return m
end
-- a loose feather, thin and light, for the thousands
make.plume = function()
	local m = new()
	blade(m, {
		rows = 7,
		width = function(y)
			local w = vaneWidth(y) * 1.35
			return w * 0.8, w * 1.1
		end,
		bend = -0.16, cup = 0.3, thick = 0.012,
		shade = function(_, side)
			return if side == 0 then 0.75 else 1
		end,
	})
	return m
end
make.shard = function()
	local m = new()
	needle(m, CFrame.new(), 1, 0.17, 0.1, 5)
	return m
end
make.drop = function()
	local m = ball(1)
	for i, p in m.v do
		local k = (p.Y + 1) / 2
		m.v[i] = V(p.X * (1 - k * 0.55), p.Y * 1.35, p.Z * (1 - k * 0.55)) * 0.5
	end
	return m
end

-- a boulder: a ball that many planes have cut
local function boulder(seed: number, steps: number): (any, (Vector3) -> number)
	local cuts = {}
	for i = 1, 15 do
		table.insert(cuts, { hv(seed * 31 + i), 0.36 + 0.13 * h(seed, i) })
	end
	local function far(d: Vector3): number
		local r = 0.5
		for _, c in cuts do
			local k = d:Dot(c[1])
			if k > 0.05 then
				r = min(r, c[2] / k)
			end
		end
		return r * (1 + 0.05 * fbm(d.X * 3 + seed, d.Y * 3, d.Z * 3))
	end
	local m = ball(steps)
	for i, d in m.v do
		m.v[i] = d * far(d)
		m.c[i] = C3(1, 1, 1)
	end
	return facet(m, 0.3), far
end
for n = 1, 2 do
	make["rock" .. n] = function()
		return (boulder(n * 7, 2))
	end
	make["rockVein" .. n] = function()
		local _, far = boulder(n * 7, 0)
		local m = new()
		for k = 1, 7 do
			local d = hv(k * 17 + n)
			local turn = hv(k * 5 + n * 3)
			local path = {}
			for i = 0, 7 do
				d = (d + turn * 0.17 + hv(k * 100 + i) * 0.13).Unit
				table.insert(path, { d * (far(d) * 1.0), (0.013 + 0.007 * h(k, i)) * (1 - abs(i - 3.5) / 4) + 0.002 })
			end
			tube(m, path, 4, 1)
		end
		return m
	end
end
make.pebble = function()
	return (boulder(3, 1))
end

-- billows: many balls grown into one, as clouds, smoke and storms are
for n = 1, 3 do
	make["billow" .. n] = function()
		local lobes = {}
		for i = 1, 16 do
			local d = hv(n * 60 + i)
			table.insert(lobes, { d * (0.42 + 0.1 * h(n, i)), 0.34 + 0.2 * h(n + 5, i) })
		end
		local small = {}
		for i = 1, 90 do
			small[i] = hv(n * 400 + i)
		end
		local m = ball(3)
		local lo, hi = 9, 0
		local rs = {}
		for i, d in m.v do
			local r = 0.5
			for _, l in lobes do
				-- (where the ray leaves this ball)
				local b = d:Dot(l[1])
				local q = b * b - (l[1]:Dot(l[1]) - l[2] * l[2])
				if q > 0 then
					r = max(r, b + sqrt(q))
				end
			end
			local near = 9
			for _, s in small do
				near = min(near, (s - d).Magnitude)
			end
			r += 0.1 * (1 - min(1, near / 0.3)) ^ 0.7
			rs[i] = r
			lo, hi = min(lo, r), max(hi, r)
			m.v[i] = d * r
		end
		for i, r in rs do
			local s = 0.5 + 0.5 * clamp((r - lo) / (hi - lo) * 1.15, 0, 1) ^ 0.8
			m.c[i] = C3(s, s, s)
		end
		for i, p in m.v do
			m.v[i] = p / (2 * hi)
		end
		return m
	end
end

-- ══ WHAT STANDS ON THE LANDS ═════════════════════════════════════════════
-- one spear of ice and the small ones at its foot; 1 high
make.spear = function()
	local m = new()
	local function crystal(cf: CFrame, len: number, wide: number, seed: number)
		local rows = { { -0.12, 1.05 }, { 0.3, 1 }, { 0.66, 0.86 } }
		local pts = {}
		for i, r in rows do
			pts[i] = {}
			for k = 0, 5 do
				local a = (k + 0.4 * h(seed, k)) / 6 * 2 * pi
				pts[i][k + 1] = cf:PointToWorldSpace(V(cos(a) * wide * r[2], (r[1] + 0.1 * hs(seed + k, i) * (if i == 3 then 1 else 0)) * len, sin(a) * wide * r[2]))
			end
		end
		local tip = cf:PointToWorldSpace(V(wide * 0.3 * hs(seed, 1), len, wide * 0.3 * hs(seed, 2)))
		for k = 1, 6 do
			local j = k % 6 + 1
			local s = 0.7 + 0.3 * h(seed + k, 6)
			flat(m, { pts[1][j], pts[1][k], pts[2][k], pts[2][j] }, { s * 0.72, s * 0.72, s * 0.9, s * 0.9 })
			flat(m, { pts[2][j], pts[2][k], pts[3][k], pts[3][j] }, { s * 0.9, s * 0.9, s, s })
			flat(m, { pts[3][j], pts[3][k], tip }, { s, s, 1 })
		end
	end
	crystal(CFrame.new(), 1, 0.105, 2)
	for i = 1, 6 do
		local a = i / 6 * 2 * pi + 0.5 * h(i, 5)
		crystal(CFrame.new(cos(a) * 0.09, 0, sin(a) * 0.09) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -0.32 - 0.3 * h(i, 2)), 0.24 + 0.32 * h(i, 3), 0.045 + 0.025 * h(i, 4), i * 13)
	end
	return m
end
-- a basalt column, 1 high and 1 across: joints across it, a broken top
make.column = function()
	local m = new()
	local rows = { { 0, 1 }, { 0.3, 1 }, { 0.31, 0.95 }, { 0.32, 1 }, { 0.62, 1 }, { 0.63, 0.94 }, { 0.64, 0.99 }, { 0.93, 0.98 }, { 0.98, 0.86 } }
	local function p(i: number, k: number): Vector3
		local a = k / 6 * 2 * pi
		return V(cos(a) * 0.5 * rows[i][2], rows[i][1], sin(a) * 0.5 * rows[i][2])
	end
	for k = 0, 5 do
		local s = 0.72 + 0.28 * h(k, 2)
		for i = 1, #rows - 1 do
			local dark = if i == 2 or i == 3 or i == 5 or i == 6 then 0.5 else 1
			flat(m, { p(i, k + 1), p(i, k), p(i + 1, k), p(i + 1, k + 1) }, s * dark)
		end
		flat(m, { p(#rows, k + 1), p(#rows, k), V(0.06, 1, -0.04) }, 0.86 + 0.14 * h(k, 7))
	end
	return m
end
-- a volcano, 1 high with its foot 1.9 across: gullies down its sides, a torn rim, a crater
local function coneAt(a: number, y: number, seed: number): Vector3
	-- (y: 0 foot .. 1 rim, past 1 down into the crater)
	local ridge = 0.5 + 0.5 * sin(a * 9 + 2.2 * math.noise(cos(a) * 1.7 + seed, y * 1.5, sin(a) * 1.7))
	local rim = 1 - 0.07 * (0.5 + 0.5 * sin(a * 3 + seed)) - 0.05 * h(floor(a * 5), seed)
	if y <= 1 then
		local r = 0.17 + 0.78 * (1 - y) ^ 1.65
		r *= 1 + (0.13 * (ridge - 0.5) + 0.12 * fbm(cos(a) * 2.6, y * 4 + seed, sin(a) * 2.6)) * (0.4 + 0.6 * (1 - y))
		return V(cos(a) * r, y * rim, sin(a) * r)
	end
	local k = y - 1
	return V(cos(a) * 0.17 * (1 - k * 0.75), rim - k * 0.17, sin(a) * 0.17 * (1 - k * 0.75))
end
make.cone = function()
	local m = new()
	local around, rows = 54, { -0.03, 0.07, 0.17, 0.28, 0.4, 0.52, 0.64, 0.76, 0.87, 1, 1.3, 1.9 }
	local id = {}
	for i, y in rows do
		id[i] = {}
		for k = 0, around - 1 do
			local a = k / around * 2 * pi
			local p = coneAt(a, max(y, 0), 1)
			if y < 0 then
				p = V(p.X * 1.08, -0.06, p.Z * 1.08)
			end
			local ridge = 0.5 + 0.5 * sin(a * 9 + 2.2 * math.noise(cos(a) * 1.7 + 1, y * 1.5, sin(a) * 1.7))
			id[i][k + 1] = vert(m, p, clamp(0.55 + 0.45 * ridge + 0.1 * hs(k, i), 0.3, 1) * (if y > 1 then 0.55 else 1))
		end
	end
	for i = 1, #rows - 1 do
		for k = 1, around do
			local n = k % around + 1
			quad(m, id[i][n], id[i][k], id[i + 1][k], id[i + 1][n])
		end
	end
	return facet(m, 0.16)
end
-- its lava: down the gullies, wider as it goes, and the pool in the crater
make.coneLava = function()
	local m = new()
	for s = 1, 6 do
		local a = (s / 6 + 0.05 * hs(s, 4)) * 2 * pi
		local last = nil
		local len = 0.62 + 0.38 * h(s, 8)
		for i = 0, 12 do
			local y = 1.04 - i / 12 * len * 1.02
			a += 0.045 * sin(i * 1.3 + s * 2)
			local w = (0.045 + 0.05 * i / 12) * (1 + 0.3 * sin(i * 2.1 + s)) * (if i == 12 then 0.4 else 1)
			local row = {}
			for q = -1, 1 do
				local p = coneAt(a + q * w, max(0.001, y), 1)
				row[q + 2] = vert(m, V(p.X * (1.015 + (if q == 0 then 0.012 else -0.012)), p.Y + 0.008, p.Z * (1.015 + (if q == 0 then 0.012 else -0.012))), if q == 0 then C3(1, 1, 1) else C3(0.9, 0.52, 0.4))
			end
			if last then
				quad(m, row[1], last[1], last[2], row[2])
				quad(m, row[2], last[2], last[3], row[3])
			end
			last = row
		end
	end
	local mid = vert(m, V(0, 0.88, 0), 1)
	local rim = {}
	for k = 0, 17 do
		local a = k / 18 * 2 * pi
		rim[k + 1] = vert(m, V(cos(a) * 0.135, 0.875, sin(a) * 0.135), C3(1, 0.7, 0.5))
	end
	for k = 1, 18 do
		tri(m, mid, rim[k % 18 + 1], rim[k])
	end
	return m
end
-- the great tree: its trunk (1 high), a limb with its twigs (1 long, up its own +Y), a ball of blossom
make.trunk = function()
	local m = new()
	local path = {}
	for i = 0, 12 do
		local y = i / 12
		table.insert(path, { V(0.05 * sin(y * 4.4), y, 0.04 * sin(y * 3.3 + 1) - 0.033), 0.075 * (1 - y * 0.62) * (1 + 0.7 * max(0, 1 - y * 7) ^ 2) })
	end
	tube(m, path, 9, function(_, k)
		return 0.72 + 0.28 * abs(sin(k * 9.4))
	end)
	for i = 1, 7 do
		local a = i / 7 * 2 * pi + 0.4 * h(i, 1)
		local d = V(cos(a), 0, sin(a))
		tube(m, { { d * 0.05 + V(0, 0.12, 0), 0.04 }, { d * 0.13 + V(0, 0.035, 0), 0.03 }, { d * (0.23 + 0.08 * h(i, 2)) + V(0, -0.02, 0), 0.012 } }, 5, 0.8)
	end
	return m
end
make.limb = function()
	local m = new()
	local function arm(p: Vector3, d: Vector3, len: number, r: number, bend: Vector3, n: number)
		local path = {}
		for i = 0, n do
			local k = i / n
			table.insert(path, { p + d * (len * k) + bend * (len * k * k), r * (1 - k * 0.75) })
		end
		tube(m, path, 5, 0.86)
		return function(k: number): Vector3
			return p + d * (len * k) + bend * (len * k * k)
		end
	end
	local on = arm(V(0, 0, 0), V(0, 1, 0), 1, 0.045, V(0.12, -0.05, 0.05), 7)
	arm(on(0.38), V(0.75, 0.62, 0.1).Unit, 0.42, 0.022, V(0, 0.2, 0), 4)
	arm(on(0.55), V(-0.7, 0.68, -0.2).Unit, 0.4, 0.02, V(0, 0.2, 0), 4)
	arm(on(0.74), V(0.2, 0.7, 0.68).Unit, 0.3, 0.016, V(0, 0.15, 0), 3)
	return m
end
make.blossom = function()
	local m = new()
	local core = ball(1)
	for i, p in core.v do
		core.v[i] = p * (0.3 + 0.05 * hs(i, 3))
		core.c[i] = C3(0.72, 0.6, 0.66)
	end
	join(m, core)
	for i = 1, 88 do
		local z = 1 - 2 * (i - 0.5) / 88
		local a = i * 2.39996
		local r = sqrt(1 - z * z)
		local d = V(r * cos(a), z, r * sin(a))
		local at = d * (0.33 + 0.13 * h(i, 2))
		local cf = F.along(at, (d:Cross(hv(i)) + d * 0.35).Unit, d) * CFrame.Angles(hs(i, 5) * 0.5, 0, 0)
		local s = 0.74 + 0.26 * clamp((at.Y + 0.45) / 0.9, 0, 1)
		local w, l = 0.085 + 0.03 * h(i, 6), 0.17 + 0.05 * h(i, 7)
		local p1, p2, p3, p4 = cf * V(0, -l / 2, 0), cf * V(w, 0, 0.02), cf * V(0, l / 2, 0), cf * V(-w, 0, 0.02)
		flat(m, { p1, p2, p3, p4 }, s)
		flat(m, { p4, p3, p2, p1 }, s * 0.86)
	end
	return m
end
-- a dune (or a swell of the sea): 1 high, its crest along X, steep on +Z where it comes to
make.dune = function()
	local m = new()
	local nx, nz = 14, 11
	local id = {}
	for j = 0, nz do
		id[j] = {}
		local z = j / nz * 2 - 1
		for i = 0, nx do
			local x = i / nx * 2 - 1
			local bend = 0.32 * x * x - 0.1 + 0.05 * sin(x * 5)
			local k = z + bend -- (the ends lag behind the middle)
			local crest = 0.28
			local y = if k < crest then ((k + 1.15) / (1.15 + crest)) ^ 1.7 else max(0, 1 - ((k - crest) / 0.5)) ^ 1.25
			y = clamp(y, 0, 1) * (1 - x * x) ^ 0.8
			-- (its outline is a long leaf, never a rectangle, and it runs into the ground all round)
			local rim = max(abs(x), abs(z)) ^ 6
			y = y * (1 - rim) - 0.34 * rim
			local wide = 1 - 0.3 * z * z + 0.05 * sin(z * 7)
			local deep = 1 - 0.66 * x * x + 0.06 * sin(x * 9)
			id[j][i] = vert(m, V(x * 2.3 * wide, y + 0.012 * sin(z * 40 + x * 3) * (1 - rim), (z - 0.3 * x * x) * 1.6 * deep), 0.8 + 0.2 * max(0, y))
		end
	end
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			quad(m, id[j][i], id[j + 1][i], id[j + 1][i + 1], id[j][i + 1])
		end
	end
	return m
end
-- a thin ring, 1 from its middle, soft in its section: what a push of air looks like from outside
make.hoop = function()
	local m = new()
	local around, side = 60, 6
	local id = {}
	for i = 0, around - 1 do
		local a = i / around * 2 * pi
		id[i] = {}
		for k = 0, side - 1 do
			local w = k / side * 2 * pi
			local r = 1 + 0.028 * cos(w)
			id[i][k] = vert(m, V(sin(a) * r, 0.016 * sin(w), cos(a) * r), 1)
		end
	end
	for i = 0, around - 1 do
		for k = 0, side - 1 do
			local n, q = (i + 1) % around, (k + 1) % side
			quad(m, id[i][k], id[n][k], id[n][q], id[i][q])
		end
	end
	return m
end
-- a tuft of grass, 1 high
make.tuft = function()
	local m = new()
	for i = 1, 14 do
		local a, r = h(i, 1) * 2 * pi, 0.35 * sqrt(h(i, 2))
		local p = V(cos(a) * r, 0, sin(a) * r)
		local lean = V(cos(a), 0, sin(a)) * (0.18 + 0.2 * h(i, 3)) + V(0.1, 0, 0)
		local tall = 0.6 + 0.4 * h(i, 4)
		local side = V(-sin(a * 3), 0, cos(a * 3)) * 0.035
		local mid, tip = p + V(0, tall * 0.55, 0) + lean * 0.35, p + V(0, tall, 0) + lean
		flat(m, { p - side, p + side, mid + side * 0.7, mid - side * 0.7 }, { 0.55, 0.55, 0.85, 0.85 })
		flat(m, { mid - side * 0.7, mid + side * 0.7, tip }, { 0.85, 0.85, 1 })
		flat(m, { mid - side * 0.7, mid + side * 0.7, p + side, p - side }, { 0.8, 0.8, 0.5, 0.5 })
		flat(m, { tip, mid + side * 0.7, mid - side * 0.7 }, { 1, 0.8, 0.8 })
	end
	return m
end

-- ══ THE FLOOR ════════════════════════════════════════════════════════════
-- one plate of the broken plain: a twentieth of a ring whose outer edge is RATIO times its inner. Every
-- ring is the same plate, larger. 1 = the inner edge's distance; the middle of its angle lies on +Z
Shapes.RATIO, Shapes.PLATES = 1.36, 18
make.plate = function()
	local m = new()
	local half = pi / Shapes.PLATES * 1.006 -- (they lap over each other by a hair: no line between them)
	local n = 5
	local top, low, rim = {}, {}, {}
	for i = 0, n do
		local a = -half + 2 * half * i / n
		for j, r in { 0.997, Shapes.RATIO * 1.002 } do
			-- (straight between its corners, as its neighbours are)
			local s = V(sin(a) * r, 0, cos(a) * r)
			top[i * 2 + j] = s
			-- (the dark sides begin a hair lower: they never draw a line between two whole plates)
			rim[i * 2 + j] = s + V(0, -0.005, 0)
			low[i * 2 + j] = s + V(0, -0.06, 0)
		end
	end
	for i = 0, n - 1 do
		local a, b, c, d = top[i * 2 + 1], top[i * 2 + 2], top[i * 2 + 4], top[i * 2 + 3]
		flat(m, { a, b, c, d }, 1)
		local e, f, g, k = low[i * 2 + 1], low[i * 2 + 2], low[i * 2 + 4], low[i * 2 + 3]
		flat(m, { k, g, f, e }, 0.5)
		a, b, c, d = rim[i * 2 + 1], rim[i * 2 + 2], rim[i * 2 + 4], rim[i * 2 + 3]
		flat(m, { b, f, g, c }, 0.6)
		flat(m, { d, k, e, a }, 0.6)
	end
	flat(m, { rim[2], rim[1], low[1], low[2] }, 0.6)
	flat(m, { rim[n * 2 + 1], rim[n * 2 + 2], low[n * 2 + 2], low[n * 2 + 1] }, 0.6)
	return m
end

-- ══ THE LANDS, FAR OUT ═════════════════════════════════════════════════════
-- a sixth of a circle from NEAR to FAR studs, its middle on +Z, with the land's own skyline. In four pieces
-- (left and right, near and far): Roblox draws nothing longer than 2,048 studs
Shapes.NEAR, Shapes.FAR = 470, 3140
local SKY: { [string]: any } = {
	sand = { h = function(a, r)
		local w = sin(r * 0.011 + 3 * sin(a * 7)) 
		return 34 + 40 * (0.5 + 0.5 * w) ^ 2.2 + 60 * max(0, math.noise(a * 5, r * 0.0012, 3)) * min(1, r / 1200)
	end },
	water = { h = function(a, r)
		return -8 + 5 * sin(r * 0.02 + a * 14) 
	end },
	ice = { cut = true, h = function(a, r)
		local k = max(0, math.noise(a * 9, r * 0.004, 7) + 0.25)
		return 6 + 330 * k ^ 1.3 * min(1, (r - 380) / 900) + 26 * h(floor(a * 60), floor(r / 90))
	end },
	fire = { cut = true, h = function(a, r)
		local k = max(0, math.noise(a * 8 + 4, r * 0.003, 2) + 0.12)
		return 4 + 290 * k ^ 1.2 * min(1, (r - 380) / 800) + 18 * h(floor(a * 50), floor(r / 80))
	end },
	leaf = { h = function(a, r)
		return 14 + 120 * max(0, math.noise(a * 4 + 9, r * 0.0022, 5) + 0.3) * min(1, (r - 300) / 900) + 16 * h(floor(a * 90), floor(r / 60))
	end },
	stone = { cut = true, h = function(a, r)
		local k = math.noise(floor(a * 26) * 0.37, floor(r / 110) * 0.6, 11)
		return 6 + floor(max(0, k + 0.35) * 6) * 34 * min(1, (r - 330) / 700)
	end },
}
for kind, s in SKY do
	for piece = 1, 4 do
	make["far_" .. kind .. piece] = function()
		local m = new()
		local cols, rows = 26, 13
		local i0 = if piece % 2 == 1 then 0 else 13
		local j0, j1 = (if piece <= 2 then 0 else 7), (if piece <= 2 then 7 else 13)
		local id = {}
		for j = j0, j1 do
			id[j] = {}
			local r = Shapes.NEAR * (Shapes.FAR / Shapes.NEAR) ^ (j / rows)
			for i = i0, i0 + 13 do
				local a = (i / cols - 0.5) * pi / 3
				local edge = min(1, min(i, cols - i) / 2)
				local y = if j == 0 then -14 else s.h(a, r) * (0.25 + 0.75 * edge)
				id[j][i] = vert(m, V(sin(a) * r, y, cos(a) * r), clamp(0.66 + y / 420 + 0.12 * hs(i, j), 0.4, 1))
			end
		end
		for j = j0, j1 - 1 do
			for i = i0, i0 + 12 do
				quad(m, id[j][i], id[j + 1][i], id[j + 1][i + 1], id[j][i + 1])
			end
		end
		return if s.cut then facet(m, 0.18) else m
	end
	end
end

-- ═════════════════════════════════════════════════════════════════════
function Shapes.finish(m: any): any
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in m.v do
		lo = V(min(lo.X, p.X), min(lo.Y, p.Y), min(lo.Z, p.Z))
		hi = V(max(hi.X, p.X), max(hi.Y, p.Y), max(hi.Z, p.Z))
	end
	local mid = (lo + hi) / 2
	for i, p in m.v do
		m.v[i] = p - mid
	end
	m.mid, m.size = mid, hi - lo
	return m
end
function Shapes.add(name: string, fn: () -> any)
	if not make[name] then
		table.insert(Shapes.names, name)
	end
	make[name], kept[name] = fn, nil
end
for name in make do
	table.insert(Shapes.names, name)
end
table.sort(Shapes.names)
-- (the ones of this file, and none another film adds later: what the Hunter's own wings are made of is in here)
Shapes.own = table.clone(Shapes.names)
function Shapes.get(name: string): any
	if not kept[name] then
		kept[name] = Shapes.finish((make[name] or error("no shape " .. name))())
	end
	return kept[name]
end
function Shapes.has(name: string): boolean
	return make[name] ~= nil
end
-- a great body's shape (client/Films/Bodies): how big it will be is known long before it is worked out
local boxes: { [string]: any } = {}
function Shapes.expect(name: string, box: any)
	boxes[name] = box
end
function Shapes.box(name: string): any
	return kept[name] or boxes[name] or Shapes.get(name)
end
-- (worked out again when it is asked for: a body's are big, and once its mesh is made nobody needs them)
function Shapes.drop(name: string)
	if boxes[name] and kept[name] then
		kept[name] = nil
	end
end
-- for shapes other films add (client/Films/Volcano)
Shapes.tools = { new = new, vert = vert, tri = tri, quad = quad, flat = flat, facet = facet, join = join, tube = tube, ball = ball, blade = blade, needle = needle, boulder = boulder }
return Shapes
