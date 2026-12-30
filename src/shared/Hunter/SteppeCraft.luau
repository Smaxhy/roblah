--[[
	WHAT PEOPLE MADE ON THE HOLLOW STEPPE, AS SHAPES (BitLeveling, shared, pure): the same kind of lists as
	Hunter/SteppeLook. Where one of these stands the server puts a see-through part with the attribute SteppeShape and
	plain blocks beside it (a Model named Stand); client/SteppeWorld lays the shape there and hides the blocks.

		Craft.SHAPES[name]() -> shape       tent, tentpale, gate, banner, bannerpale, wagon, wagonpale, wheel, gust,
		                                    crown, slice, skyshard (the Hollow Rider's moves, client/SteppeRiderView)
		                                    stormwall1, stormwall2, stormglass, stormheart (client/SteppeStormView)
		                                    each stands on 0 and looks along -Z
]]
local Land = require(script.Parent:WaitForChild("SteppeLand")) :: any
local Look = require(script.Parent:WaitForChild("SteppeLook")) :: any
local T = Look.tools
local new, add, quad, face, outward, tube = T.new, T.add, T.quad, T.face, T.outward, T.tube
local hash = Land.hash
local Craft = {}

local V, rgb = Vector3.new, Color3.fromRGB
local sin, cos, pi, abs, max = math.sin, math.cos, math.pi, math.abs, math.max
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
-- art: the riders' colors
local BLUE, DEEP, PALE = rgb(52, 128, 250), rgb(30, 66, 148), rgb(244, 238, 224)
local WOOD, DARK, HIDE, BONE, GOLD = rgb(150, 108, 74), rgb(86, 62, 50), rgb(206, 178, 138), rgb(232, 222, 200), rgb(240, 194, 98)

local function min01(x: number): number
	return math.min(1, x)
end
-- a box between two corners round `mid`, turned
local function box(m: any, cf: CFrame, size: Vector3, c: Color3, top: Color3?)
	local h = size / 2
	local from = #m.tri + 1
	for _, q in { { V(1, 0, 0), V(0, 1, 0), V(0, 0, 1) }, { V(-1, 0, 0), V(0, 1, 0), V(0, 0, 1) }, { V(0, 1, 0), V(1, 0, 0), V(0, 0, 1) }, { V(0, -1, 0), V(1, 0, 0), V(0, 0, 1) }, { V(0, 0, 1), V(1, 0, 0), V(0, 1, 0) }, { V(0, 0, -1), V(1, 0, 0), V(0, 1, 0) } } do
		local n, a, b = q[1], q[2], q[3]
		local o = {}
		for i, s in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			local p = (n + a * s[1] + b * s[2]) * h
			o[i] = add(m, cf * p, if n.Y > 0.5 then top or c:Lerp(WHITE, 0.08) elseif n.Y < -0.5 then c:Lerp(BLACK, 0.3) else c, cf:VectorToWorldSpace(n))
		end
		quad(m, o[1], o[2], o[3], o[4])
	end
	outward(m, from)
end
-- a cloth between two edges, seen from both sides: rows of { Vector3, Vector3, Color3 }
local function cloth(m: any, rows: { any }, n: Vector3)
	for _, side in { 1, -1 } do
		local last = nil
		for _, r in rows do
			local a, b = add(m, r[1], r[3], n * side), add(m, r[2], r[4] or r[3], n * side)
			if last then
				if side == 1 then
					quad(m, last[1], last[2], b, a)
				else
					quad(m, last[1], a, b, last[2])
				end
			end
			last = { a, b }
		end
	end
end

-- ── a round tent ──────────────────────────────────────────────────────────────
local function tent(hide: Color3)
	local m = new(true)
	local N = 24
	-- how it goes up: { height, out, color by panel }
	local function panel(k: number, dark: number): Color3
		return hide:Lerp(DARK, dark + 0.09 * (k % 2) + 0.06 * hash(k, 3))
	end
	local rows = {
		{ 0, 9, function(k) return panel(k, 0.3) end }, { 1.2, 9.2, function(k) return panel(k, 0.12) end }, { 5.2, 9.1, function(k) return panel(k, 0.02) end },
		{ 5.25, 9.25, function(k) return if k % 2 == 0 then BLUE else DEEP end }, { 6.5, 9.2, function(k) return if k % 2 == 0 then DEEP else BLUE end }, { 6.55, 9.05, function() return PALE end }, { 7, 9, function() return PALE end },
		{ 7.05, 10, function(k) return panel(k, 0.26) end }, { 7.6, 10.1, function(k) return panel(k, 0) end }, { 9.8, 6.7, function(k) return panel(k, -0.0):Lerp(PALE, 0.3) end }, { 11.6, 3.9, function(k) return panel(k, 0):Lerp(PALE, 0.42) end },
		{ 13, 1.9, function(k) return if k % 3 == 0 then BLUE else PALE end }, { 13.7, 1.5, function() return DARK end }, { 13.75, 1.9, function() return WOOD end }, { 14.4, 1.8, function() return WOOD end }, { 14.3, 1.2, function() return rgb(44, 34, 34) end }, { 13.2, 0, function() return rgb(26, 20, 24) end },
	}
	local rings = {}
	for i, r in rows do
		rings[i] = {}
		local up = rows[math.min(#rows, i + 1)]
		local dn = rows[max(1, i - 1)]
		local tilt = V(up[1] - dn[1], 0, dn[2] - up[2])
		for k = 0, N - 1 do
			local a = k / N * pi * 2
			-- (the hides sag a little between the ribs)
			local sag = if i >= 8 and i <= 12 then 1 - 0.025 * (k % 2) else 1
			local d = V(cos(a), 0, sin(a))
			local nn = d * tilt.X + V(0, tilt.Z, 0)
			rings[i][k] = add(m, d * r[2] * sag + V(0, r[1], 0), r[3](k), if nn.Magnitude > 0.01 then nn.Unit else V(0, 1, 0))
		end
	end
	for i = 1, #rows - 1 do
		for k = 0, N - 1 do
			local n = (k + 1) % N
			quad(m, rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][n])
		end
	end
	outward(m, 1)
	-- the door: a frame, a cloth tied to one side, the dark behind it
	box(m, CFrame.new(0, 2.9, -9.05), V(4.6, 5.8, 0.5), rgb(36, 28, 34))
	for s = -1, 1, 2 do
		box(m, CFrame.new(s * 2.5, 3.1, -9.3), V(0.6, 6.4, 0.7), WOOD)
	end
	box(m, CFrame.new(0, 6.4, -9.35), V(6.6, 0.7, 0.8), WOOD, GOLD)
	local rowsC = {}
	for i = 0, 5 do
		local u = i / 5
		table.insert(rowsC, { V(-2.3, 6.1 - u * 5.6, -9.45), V(-2.3 + 2.9 * (1 - 0.75 * sin(u * pi * 0.62)), 6.1 - u * 5.4, -9.75 - 0.4 * sin(u * 7)), BLUE:Lerp(DEEP, u * 0.7), PALE:Lerp(BLUE, 0.2) })
	end
	cloth(m, rowsC, V(0, 0.3, -1).Unit)
	-- ropes and pegs round it
	for k = 0, 7 do
		local a = (k + 0.5) / 8 * pi * 2
		local d = V(cos(a), 0, sin(a))
		if d.Z > -0.86 then
			tube(m, { { d * 9.9 + V(0, 7.3, 0), 0.1, PALE }, { d * 13.4 + V(0, 0.2, 0), 0.1, PALE } }, 3)
			tube(m, { { d * 13.1 + V(0, -0.4, 0), 0.22, WOOD }, { d * 13.7 + V(0, 1.1, 0), 0.2, WOOD } }, 4)
		end
	end
	return m
end

-- ── the wind gate: two tusks that lean together, and ribbons ──────────────────
local function gate()
	local m = new(true)
	for s = -1, 1, 2 do
		local pts = {}
		for i = 0, 16 do
			local u = i / 16
			local w = 4.4 * (1 - u) ^ 0.7 + 0.45
			local band = (u > 0.2 and u < 0.26) or (u > 0.47 and u < 0.52)
			pts[i + 1] = { V(sin(u * 5) * 0.7, -4 + 58 * sin(u * 1.5) / sin(1.5), s * (25 + 3 * sin(u * 2.2) - 25 * u ^ 2.1)), if band then w + 0.5 else w, if band then BLUE else BONE:Lerp(rgb(150, 134, 116), max(0, 0.6 - u * 2.2) + 0.1 * (i % 2)) }
		end
		tube(m, pts, 9, 0.9)
		-- (stones heaped round its foot)
		for k = 0, 6 do
			local a = k / 7 * pi * 2
			local r = Look.rock("stone", k + 1)
			local n0 = #m.pos
			local at, turn, e = V(cos(a) * 6.4, -0.5, s * 25 + sin(a) * 6.2), CFrame.Angles(0, a * 2.3, 0), 0.42 + hash(k, s) * 0.3
			-- (Look.rock has flat faces: each gets corners of its own here)
			for i = 1, #r.tri, 3 do
				local p1, p2, p3 = r.pos[r.tri[i]], r.pos[r.tri[i + 1]], r.pos[r.tri[i + 2]]
				local n = (p2 - p1):Cross(p3 - p1)
				if n.Magnitude > 1e-6 then
					n = turn:VectorToWorldSpace(n.Unit)
					local a1, a2, a3 = add(m, at + turn * (p1 * e), r.col[r.tri[i]], n), add(m, at + turn * (p2 * e), r.col[r.tri[i + 1]], n), add(m, at + turn * (p3 * e), r.col[r.tri[i + 2]], n)
					face(m, a1, a2, a3)
				end
			end
			local _ = n0
		end
	end
	local pts = {}
	for i = 0, 8 do
		local z = (i / 8 - 0.5) * 34
		pts[i + 1] = { V(0, 42.5 - (z / 17) ^ 2 * 1.4, z), 0.95, if i % 2 == 0 then DARK else WOOD }
	end
	tube(m, pts, 6)
	for k = -7, 7 do
		local long = 13 + hash(k, 4) * 9 - abs(k) * 0.3
		local z = k * 2.05
		local rows = {}
		local c = if k % 3 == 0 then PALE elseif k % 2 == 0 then DEEP else BLUE
		for i = 0, 8 do
			local u = i / 8
			local x = 1 + u * u * 5.5 + sin(u * 6 + k * 1.3) * 0.8 * u
			local w = 0.8 * (1 - 0.35 * u)
			local shade = c:Lerp(BLACK, 0.16 * (0.5 + 0.5 * sin(u * 6 + k * 1.3)))
			table.insert(rows, { V(x, 42 - u * long, z - w + sin(u * 4 + k) * 0.5 * u), V(x + 0.3, 42 - u * long, z + w + sin(u * 4 + k) * 0.5 * u), shade })
		end
		cloth(m, rows, V(0.8, 0.5, 0.2).Unit)
	end
	return m
end

-- ── a riders' banner: a long cloth with the hollow sun on it, flying along +x ──
local function banner(body: Color3, mark: Color3)
	local m = new(true)
	tube(m, { { V(0, -1, 0), 0.42, DARK }, { V(0.15, 12, 0), 0.36, WOOD }, { V(0.4, 24, 0), 0.28, WOOD } }, 6)
	tube(m, { { V(0.4, 23.6, 0), 0.5, GOLD }, { V(0.42, 24.6, 0), 0.34, BONE }, { V(0.9, 27, 0), 0.08, BONE } }, 5)
	local function wave(x: number, y: number): Vector3
		local u = x / 13
		return V(0.5 + x * (0.96 - 0.08 * u), y - u * u * 1.7 + sin(u * 6.4 + y * 0.12) * 0.35 * u, sin(u * 5.6 - y * 0.2) * 1.3 * u)
	end
	-- (12 long, its end cut in two tongues)
	local NX, NY = 12, 6
	for _, side in { 1, -1 } do
		local g = {}
		for i = 0, NX do
			g[i] = {}
			for j = 0, NY do
				local v = j / NY
				local x = i / NX * 13
				if i == NX then
					x -= (1 - abs(v * 2 - 1)) * 3.4
				end
				local edge = j == 0 or j == NY
				local fold = 0.14 * (0.5 + 0.5 * cos(x / 13 * 5.6))
				g[i][j] = add(m, wave(x, 23.2 - v * 6.4), (if edge then mark else body):Lerp(BLACK, fold), V(-0.25 * cos(x / 13 * 5.6), 0.25, side).Unit)
			end
		end
		for i = 0, NX - 1 do
			for j = 0, NY - 1 do
				if side == 1 then
					quad(m, g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j])
				else
					quad(m, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])
				end
			end
		end
		-- the hollow sun: a ring and eight short rays, laid just over the cloth
		local function on(x: number, y: number): Vector3
			return wave(x, y) + V(0, 0, side * 0.14)
		end
		local cx, cy = 5, 20
		local last = nil
		for k = 0, 16 do
			local a = k / 16 * pi * 2
			local o, i = add(m, on(cx + cos(a) * 1.75, cy + sin(a) * 1.75), mark, V(0, 0.2, side).Unit), add(m, on(cx + cos(a) * 1.05, cy + sin(a) * 1.05), mark, V(0, 0.2, side).Unit)
			if last then
				if side == 1 then
					quad(m, last[1], o, i, last[2])
				else
					quad(m, last[1], last[2], i, o)
				end
			end
			last = { o, i }
			if k % 2 == 0 and k < 16 then
				local b1, b2, tip = add(m, on(cx + cos(a - 0.16) * 2, cy + sin(a - 0.16) * 2), mark, V(0, 0.2, side).Unit), add(m, on(cx + cos(a + 0.16) * 2, cy + sin(a + 0.16) * 2), mark, V(0, 0.2, side).Unit), add(m, on(cx + cos(a) * 2.85, cy + sin(a) * 2.85), mark, V(0, 0.2, side).Unit)
				if side == 1 then
					face(m, b1, tip, b2)
				else
					face(m, b1, b2, tip)
				end
			end
		end
	end
	return m
end

-- ── the sail wagon (its wheels are a shape of their own: they turn) ───────────
local function wagon(body: Color3, mark: Color3)
	local m = new(true)
	-- the hull: planks that swell toward the middle and rise at both ends
	local S, L = {}, {}
	local N = 10
	local sheer = { { 0, 0.35, DARK }, { 0.9, 0.72, WOOD:Lerp(DARK, 0.5) }, { 1.9, 0.92, WOOD }, { 2.0, 0.98, BLUE }, { 2.8, 1.02, BLUE:Lerp(DEEP, 0.4) }, { 2.9, 1.0, WOOD:Lerp(PALE, 0.2) }, { 3.5, 1.05, WOOD } }
	for s = -1, 1, 2 do
		for i = 0, N do
			local u = i / N * 2 - 1 -- (-1 the prow)
			local half = 4.7 * (1 - abs(u) ^ (if u < 0 then 2.4 else 5) * (if u < 0 then 0.94 else 0.3))
			local rise = (if u < 0 then 2.6 else 1.1) * abs(u) ^ 3
			S[i] = {}
			for j, q in sheer do
				S[i][j] = add(m, V(s * half * q[2], 3.6 + q[1] + rise, u * 11.5), q[3]:Lerp(BLACK, 0.1 * (i % 2)), V(s, 0.25, u * 0.5).Unit)
			end
		end
		local from = #m.tri + 1
		for i = 0, N - 1 do
			for j = 1, #sheer - 1 do
				quad(m, S[i][j], S[i + 1][j], S[i + 1][j + 1], S[i][j + 1])
			end
		end
		outward(m, from)
		L[s] = S
		S = {}
	end
	-- the inside, the deck and the stern board
	local from = #m.tri + 1
	for i = 0, N - 1 do
		local y = 4.9
		local a1, b1 = m.pos[L[-1][i][4]], m.pos[L[1][i][4]]
		local a2, b2 = m.pos[L[-1][i + 1][4]], m.pos[L[1][i + 1][4]]
		local c = WOOD:Lerp(DARK, 0.15 + 0.12 * (i % 2))
		local up = V(0, 1, 0)
		quad(m, add(m, V(a1.X, y, a1.Z), c, up), add(m, V(b1.X, y, b1.Z), c, up), add(m, V(b2.X, y, b2.Z), c, up), add(m, V(a2.X, y, a2.Z), c, up))
	end
	outward(m, from)
	for s = -1, 1, 2 do
		local f2 = #m.tri + 1
		for i = 0, N - 1 do
			local p, q = m.pos[L[s][i][#sheer]], m.pos[L[s][i + 1][#sheer]]
			local n, c = V(-s, 0.1, 0).Unit, WOOD:Lerp(DARK, 0.35)
			quad(m, add(m, p, c, n), add(m, q, c, n), add(m, V(q.X * 0.97, 4.8, q.Z), c, n), add(m, V(p.X * 0.97, 4.8, p.Z), c, n))
		end
		outward(m, f2)
	end
	box(m, CFrame.new(0, 6.2, 11.2), V(6.6, 4.6, 0.5), WOOD:Lerp(DARK, 0.2))
	box(m, CFrame.new(0, 6.6, 11.5), V(3, 1.6, 0.3), BLUE)
	-- axles, the horn at the prow
	for e = -1, 1, 2 do
		tube(m, { { V(-6, 4, e * 6.4), 0.4, DARK }, { V(6, 4, e * 6.4), 0.4, DARK } }, 5)
	end
	tube(m, { { V(0, 6.6, -10.6), 0.9, BONE:Lerp(DARK, 0.3) }, { V(0, 9.4, -13.4), 0.8, BONE }, { V(0, 13, -14.6), 0.55, BONE }, { V(0, 16.6, -13.6), 0.12, WHITE } }, 7)
	-- the mast, its boom, ropes
	tube(m, { { V(0, 4, -1), 0.6, DARK }, { V(0, 16, -1), 0.5, WOOD }, { V(0, 30, -0.6), 0.28, WOOD } }, 7)
	tube(m, { { V(0, 10.4, -1), 0.34, DARK }, { V(2.4, 10.8, 13), 0.24, DARK } }, 5)
	for _, q in { { V(0, 29, -0.6), V(0, 11, -13.4) }, { V(0, 28, -0.6), V(4.4, 7.2, 3) }, { V(0, 28, -0.6), V(-4.4, 7.2, 3) }, { V(2.4, 10.9, 13), V(0, 8.4, 11.4) } } do
		tube(m, { { q[1], 0.09, PALE }, { q[2], 0.09, PALE } }, 3)
	end
	-- the sails: full of wind (it blows along +x), the hollow sun on the great one
	local function sail(a: Vector3, b: Vector3, c: Vector3, belly: number, color: Color3, stripe: Color3, sun: boolean)
		local K = 9
		for _, side in { 1, -1 } do
			local g = {}
			for i = 0, K do
				g[i] = {}
				for j = 0, K do
					local u, v = i / K, j / K
					-- (a: the foot at the mast, b: the head, c: the foot's far corner; v along the foot)
					local left, right = a:Lerp(b, u), c:Lerp(b, u)
					local p = left:Lerp(right, v)
					local puff = belly * sin(pi * v) * sin(pi * min01(u * 1.08))
					local col = if u > 0.12 and u < 0.24 then stripe elseif u > 0.3 and u < 0.36 then stripe else color
					g[i][j] = add(m, p + V(puff, 0, 0), col:Lerp(BLACK, 0.1 * abs(v - 0.5) + 0.05 * (j % 2)), V(side, 0.15, side * (v - 0.5) * -0.9).Unit)
				end
			end
			for i = 0, K - 1 do
				for j = 0, K - 1 do
					if side == 1 then
						quad(m, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])
					else
						quad(m, g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j])
					end
				end
			end
			if sun then
				local last = nil
				for k = 0, 18 do
					local t = k / 18 * pi * 2
					local function on(r: number): Vector3
						local u, v = 0.5 + sin(t) * r / 16, 0.42 + cos(t) * r / 8
						local p = a:Lerp(b, u):Lerp(c:Lerp(b, u), v)
						return p + V(belly * sin(pi * v) * sin(pi * min01(u * 1.08)) + side * 0.16, 0, 0)
					end
					local o, i = add(m, on(2.1), stripe, V(side, 0.1, 0).Unit), add(m, on(1.25), stripe, V(side, 0.1, 0).Unit)
					if last then
						if side == 1 then
							quad(m, last[1], last[2], i, o)
						else
							quad(m, last[1], o, i, last[2])
						end
					end
					last = { o, i }
				end
			end
		end
	end
	sail(V(0, 11, -0.6), V(0, 28.6, -0.5), V(2.2, 11.4, 12.6), 3.4, body, mark, true)
	sail(V(0, 11.4, -12.8), V(0, 26.4, -1.4), V(1, 11, -2), 1.8, PALE, body, false)
	-- what it carries
	box(m, CFrame.new(1.5, 6.6, 5) * CFrame.Angles(0, 0.2, 0), V(3.8, 3.2, 3.8), WOOD:Lerp(PALE, 0.12))
	box(m, CFrame.new(-1.8, 6.4, 6.4) * CFrame.Angles(0, -0.3, 0), V(3, 2.8, 3), WOOD)
	T.ball(m, V(-1.5, 6, 2.2), 8, 5, function(d)
		return V(d.X * 2, d.Y * 1.5, d.Z * 1.7), HIDE:Lerp(DARK, max(0, -d.Y) * 0.5)
	end)
	T.ball(m, V(1.4, 5.9, 1.4), 8, 5, function(d)
		return V(d.X * 1.8, d.Y * 1.4, d.Z * 2.1), BLUE:Lerp(DEEP, max(0, -d.Y))
	end)
	return m
end
-- a tall wheel, its axle along x, round 0
local function wheel()
	local m = new(true)
	local N = 16
	local from = #m.tri + 1
	for _, r in { { 4.3, 3.6 } } do
		for k = 0, N - 1 do
			local a, b = k / N * pi * 2, (k + 1) / N * pi * 2
			local function p(t: number, w: number, x: number): Vector3
				return V(x, sin(t) * w, cos(t) * w)
			end
			for _, q in { { r[1], r[1], -0.5, 0.5, 0 }, { r[2], r[2], -0.5, 0.5, 1 }, { r[1], r[2], 0.5, 0.5, 2 }, { r[1], r[2], -0.5, -0.5, 3 } } do
				local n1 = if q[5] == 0 then p(a, 1, 0) elseif q[5] == 1 then -p(a, 1, 0) elseif q[5] == 2 then V(1, 0, 0) else V(-1, 0, 0)
				local n2 = if q[5] == 0 then p(b, 1, 0) elseif q[5] == 1 then -p(b, 1, 0) else n1
				local c = if q[5] == 0 then rgb(70, 66, 72) else DARK:Lerp(WOOD, 0.4 * (k % 2))
				if q[5] <= 1 then
					quad(m, add(m, p(a, q[1], q[3]), c, n1), add(m, p(b, q[1], q[3]), c, n2), add(m, p(b, q[1], q[4]), c, n2), add(m, p(a, q[1], q[4]), c, n1))
				else
					quad(m, add(m, p(a, q[1], q[3]), c, n1), add(m, p(b, q[1], q[3]), c, n1), add(m, p(b, q[2], q[3]), c, n1), add(m, p(a, q[2], q[3]), c, n1))
				end
			end
		end
	end
	outward(m, from)
	for k = 0, 7 do
		local a = k / 8 * pi * 2
		tube(m, { { V(0, 0, 0), 0.34, WOOD }, { V(0, sin(a) * 3.7, cos(a) * 3.7), 0.26, WOOD } }, 4)
	end
	tube(m, { { V(-0.9, 0, 0), 0.8, DARK }, { V(0.9, 0, 0), 0.7, BLUE } }, 8)
	return m
end

-- ── the blue wind on a trail: three long curls that open like a gate, lying along -Z ──
local function gust()
	local m = new(true)
	for k = 1, 6 do
		local a0 = k / 6 * pi * 2
		local rows = {}
		for i = 0, 14 do
			local u = i / 14
			local a = a0 + u * 2.1
			local r = 9.5 + sin(u * pi) * 2.6
			local w = 0.95 * sin(math.min(1, u * 1.02) * pi) ^ 0.8 + 0.02
			local d = V(cos(a), sin(a), 0)
			local p = d * r + V(0, 0, 13 - u * 30)
			local side = V(-sin(a), cos(a), 0)
			local c = rgb(140, 200, 255):Lerp(WHITE, 0.55 * sin(u * pi))
			table.insert(rows, { p - side * w, p + side * w, c })
		end
		cloth(m, rows, V(0, 1, 0))
	end
	return m
end

-- ── a wind stone: a ring of stone on a foot, cut with old signs ────────────────
local function windstone()
	local m = new(true)
	local S1, S2, SIGN = rgb(158, 158, 172), rgb(98, 100, 122), rgb(110, 186, 255)
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * pi * 2 - pi / 2
		local low = max(0, -sin(a))
		pts[i + 1] = { V(cos(a) * 6.6, 13.5 + sin(a) * 6.8, sin(a * 3) * 0.3), 1.5 + low * 0.9 + 0.22 * hash(i, 2), if i % 6 == 3 then SIGN else S2:Lerp(S1, 0.35 + 0.5 * hash(i, 5)) }
	end
	tube(m, pts, 7, 0.8)
	tube(m, { { V(0, -2, 0), 4.6, S2 }, { V(0.4, 2.2, 0), 3.7, S2:Lerp(S1, 0.4) }, { V(-0.2, 5.4, 0), 2.6, S1 }, { V(0, 7.4, 0), 2.9, S1 } }, 8, 0.75)
	for k = 0, 4 do
		local a = k / 5 * pi * 2 + 0.4
		T.ball(m, V(cos(a) * 5.4, 0.2, sin(a) * 4.6), 6, 4, function(d)
			local w = 1.5 + hash(k, 7) * 1.3
			return V(d.X * w * 1.2, d.Y * w * 0.8, d.Z * w), S2:Lerp(S1, math.clamp(d.Y, 0, 1) * 0.7)
		end)
	end
	return m
end

-- ── what the Hollow Rider breaks the lake with ────────────────────────────────
local ICE, SALT, GLOW = rgb(150, 196, 246), rgb(240, 246, 255), rgb(196, 226, 255)
-- a crystal: its foot, the way it leans, how tall, how thick
local function crystal(m: any, at: Vector3, lean: Vector3, tall: number, thick: number, seed: number)
	local from = #m.tri + 1
	local up = (V(0, 1, 0) + lean).Unit
	local r = up:Cross(V(cos(seed * 7), 0, sin(seed * 7))).Unit
	local b = up:Cross(r)
	local n = 5
	local lo, mid_ = {}, {}
	for k = 0, n - 1 do
		local a = k / n * pi * 2 + seed
		local d = r * cos(a) + b * sin(a)
		local w = thick * (0.8 + 0.4 * hash(k, seed * 31))
		lo[k] = add(m, at - V(0, 1.5, 0) + d * w * 0.75, ICE:Lerp(BLUE, 0.35), d)
		mid_[k] = add(m, at + up * tall * (0.55 + 0.14 * hash(k + 9, seed * 17)) + d * w, SALT:Lerp(ICE, 0.35 * hash(k, seed * 3)), (d + up * 0.4).Unit)
	end
	local tip = add(m, at + up * tall, WHITE, up)
	for k = 0, n - 1 do
		local j = (k + 1) % n
		quad(m, lo[k], mid_[k], mid_[j], lo[j])
		face(m, mid_[k], tip, mid_[j])
	end
	outward(m, from)
end
-- salt that stands up in a ring: `inner` to `radius` studs out (the server's ring: Hunter/SteppeRules.RIDER)
local function crown()
	local m = new(true)
	for i = 1, 74 do
		local u = i / 74
		local a = i * 2.39996
		local r = 28 + 48 * math.sqrt(u)
		local d = V(cos(a), 0, sin(a))
		local tall = (6 + 9 * hash(i, 2)) * (1.2 - 0.45 * u)
		crystal(m, d * r, d * (0.25 + 0.3 * hash(i, 5)) + V(-d.Z, 0, d.X) * (hash(i, 6) - 0.5) * 0.4, tall, 0.9 + 1.1 * hash(i, 7), i)
	end
	return m
end
-- one slice of the lake, broken and stood on edge: 45 degrees round -Z, 105 studs long
local function slice()
	local m = new(true)
	for i = 1, 30 do
		local u = math.sqrt((i - 0.5) / 30)
		local r = 8 + 95 * u
		local a = (hash(i, 11) - 0.5) * math.rad(41)
		local d = V(sin(a), 0, -cos(a))
		crystal(m, d * r, d * 0.35 + V(hash(i, 3) - 0.5, 0, hash(i, 4) - 0.5) * 0.5, 5 + 10 * hash(i, 2), 0.9 + 1.3 * hash(i, 7), i)
	end
	return m
end
-- a piece of the sky, point down
local function skyshard()
	local m = new(true)
	local from = 1
	local N = 6
	local rows = { { 0, 0 }, { 6, 1.9 }, { 15, 2.5 }, { 19, 1.2 }, { 22, 0 } }
	local rings = {}
	for i, q in rows do
		rings[i] = {}
		for k = 0, N - 1 do
			local a = k / N * pi * 2 + 0.3 * i
			local d = V(cos(a), 0, sin(a))
			rings[i][k] = add(m, d * q[2] * (0.8 + 0.4 * hash(k, i)) + V(0, q[1], 0), (if i <= 2 then WHITE else GLOW:Lerp(BLUE, 0.12 * i)), (d + V(0, (q[1] - 11) / 14, 0)).Unit)
		end
	end
	for i = 1, #rows - 1 do
		for k = 0, N - 1 do
			local j = (k + 1) % N
			quad(m, rings[i][k], rings[i + 1][k], rings[i + 1][j], rings[i][j])
		end
	end
	outward(m, from)
	return m
end

-- ── the storm wall ──
-- one stretch of its front, 640 wide and about 620 high, looking along -Z: dust at its foot, dark behind, light on
-- the heads of the cloud, the top leaning over. Its two sides fit any other stretch (n picks what is between them)
Craft.WALL = 640
local function stormwall(n: number)
	local m = new(true)
	local W, NU, NY = Craft.WALL, 22, 15
	-- art: a storm that carries the dust of the steppe
	local DUST, DARKC, MID, LIT = rgb(226, 186, 140), rgb(40, 46, 80), rgb(98, 110, 162), rgb(226, 234, 252)
	-- how far it stands out at a place, and how deep a fold is there (0 in a fold, 1 on a head)
	local function out(u: number, y: number): (number, number)
		local k = u * pi
		local own = sin(k) ^ 2 -- (nothing of its own at the two sides)
		local a = abs(sin(3 * k + y * 4.2 + sin(y * 9) * 0.5))
		local b = abs(sin(5 * k - y * 8 + 1.1))
		local c = abs(sin(9 * k + y * 16 + 0.4))
		local e = abs(sin((2 + n) * 2 * k + y * (5 + n * 2) + n)) * own
		local head = a * 0.5 + b * 0.28 + c * 0.12 + e * 0.3
		local foot = math.exp(-y * 9)
		return head * 92 * (1 - foot * 0.5) + foot * (70 + 34 * abs(sin(7 * k + 1))) + 120 * y ^ 2.4, math.clamp(head, 0, 1)
	end
	local rows: { { any } } = {}
	for j = 0, NY do
		local v = j / NY
		rows[j] = {}
		for i = 0, NU do
			local u = i / NU
			local x = (u - 0.5) * W
			local p, c
			if v <= 0.86 then
				local y = v / 0.86
				local d, head = out(u, y)
				p = V(x, y * 560 * (1 + 0.1 * abs(sin(3 * u * pi + 0.6)) * y) - 14, -d)
				local base = DARKC:Lerp(MID, math.clamp(y * 0.9 + head * 0.35, 0, 1)):Lerp(LIT, math.clamp((y - 0.35) * 0.9 + (head - 0.55) * 0.9, 0, 1) * math.clamp(y * 1.6, 0, 1))
				c = base:Lerp(DUST, math.clamp(1.2 - y * 5, 0, 0.94)):Lerp(BLACK, (1 - head) * 0.42)
			else
				-- (over its top and down behind)
				local q = (v - 0.86) / 0.14
				local d = out(u, 1)
				local h = 560 * (1 + 0.1 * abs(sin(3 * u * pi + 0.6))) - 14
				p = V(x, h + sin(q * pi) * 44 - q * q * 70, -d + q * 210)
				c = LIT:Lerp(MID, q)
			end
			rows[j][i] = { p = p, c = c }
		end
	end
	for j = 0, NY do
		for i = 0, NU do
			-- (its light side: from the places next to it, the same at both ends)
			local l = if i > 0 then rows[j][i - 1].p else rows[j][NU - 1].p - V(W, 0, 0)
			local r = if i < NU then rows[j][i + 1].p else rows[j][1].p + V(W, 0, 0)
			local a, b = rows[math.max(0, j - 1)][i].p, rows[math.min(NY, j + 1)][i].p
			local nn = (b - a):Cross(r - l)
			nn = if nn.Magnitude > 1e-3 then nn.Unit else V(0, 0, -1)
			if j <= 12 and nn.Z > 0 then
				nn = -nn
			end
			rows[j][i].k = add(m, rows[j][i].p, rows[j][i].c, (nn + V(0, 0.25, 0)).Unit)
		end
	end
	for j = 0, NY - 1 do
		for i = 0, NU - 1 do
			quad(m, rows[j][i].k, rows[j + 1][i].k, rows[j + 1][i + 1].k, rows[j][i + 1].k)
		end
	end
	return m
end
-- what lightning leaves: glass that grew out of the ground at once
local function stormglass()
	local m = new(true)
	local from = 1
	for i = 1, 7 do
		local a = i * 2.4
		local r = if i == 1 then 0 else 0.7 + 0.18 * i
		local lean = V(cos(a) * r * 0.35, 0, sin(a) * r * 0.35)
		local tall, thick = (if i == 1 then 6.4 else 2 + 2.6 * hash(i, 3)), 0.5 + 0.3 * hash(i, 4)
		local at = V(cos(a) * r, -0.6, sin(a) * r)
		local up = (V(0, 1, 0) + lean).Unit
		local lo, hi = {}, {}
		for k = 0, 4 do
			local t = k / 5 * pi * 2 + i
			local d = V(cos(t), 0, sin(t))
			lo[k] = add(m, at + d * thick * 0.7, BLUE, d)
			hi[k] = add(m, at + up * tall * 0.62 + d * thick, rgb(120, 206, 255), (d + up * 0.3).Unit)
		end
		local tip = add(m, at + up * tall, WHITE, up)
		for k = 0, 4 do
			local j = (k + 1) % 5
			quad(m, lo[k], hi[k], hi[j], lo[j])
			face(m, hi[k], tip, hi[j])
		end
	end
	outward(m, from)
	return m
end
-- what burns in a great lantern: a flame of glass, six-sided, 9 high, its middle at 0. It takes the part's own color
local function lampfire()
	local m = new(true)
	local rows = { { 4.3, 1.6 }, { 3.5, 4.1 }, { 1.2, 4.0 }, { -3.4, 3.2 }, { -4.4, 1.6 } }
	local r = {}
	for i, q in rows do
		r[i] = {}
		for k = 0, 5 do
			local a = k / 6 * pi * 2
			local d = V(cos(a), 0, sin(a))
			r[i][k] = add(m, d * q[2] + V(0, q[1], 0), WHITE:Lerp(rgb(255, 206, 140), if i == 3 then 0 else 0.35), (d + V(0, q[1] * 0.12, 0)).Unit)
		end
	end
	for i = 1, 4 do
		for k = 0, 5 do
			local j = (k + 1) % 6
			quad(m, r[i][k], r[i][j], r[i + 1][j], r[i + 1][k])
		end
	end
	local a, b = add(m, V(0, 4.3, 0), WHITE, V(0, 1, 0)), add(m, V(0, -4.4, 0), WHITE, V(0, -1, 0))
	for k = 0, 5 do
		local j = (k + 1) % 6
		face(m, a, r[1][k], r[1][j])
		face(m, b, r[5][k], r[5][j])
	end
	outward(m, 1)
	return m
end
-- a splinter of the giant's bone, about 5 long, its middle at 0
local function splinter()
	local m = new(true)
	local from = 1
	local rows = { { -2.6, 0.12 }, { -1.2, 0.75 }, { 0.6, 0.9 }, { 2.4, 0.2 } }
	local r = {}
	for i, q in rows do
		r[i] = {}
		for k = 0, 3 do
			local a = k / 4 * pi * 2 + i * 0.5
			local d = V(cos(a), 0, sin(a))
			r[i][k] = add(m, d * q[2] * (0.7 + 0.6 * hash(i, k, 3)) + V(0, q[1], 0), BONE:Lerp(DARK, 0.3 * hash(k, i, 4)), (d + V(0, q[1] * 0.2, 0)).Unit)
		end
	end
	for i = 1, 3 do
		for k = 0, 3 do
			local j = (k + 1) % 4
			quad(m, r[i][k], r[i + 1][k], r[i + 1][j], r[i][j])
		end
	end
	outward(m, from)
	return m
end
-- the storm's heart: a hollow sun, 20 across, that turns in the dark
local function stormheart()
	local m = new(true)
	local from = 1
	local N = 24
	for i = 0, N - 1 do
		local a, b = i / N * pi * 2, (i + 1) / N * pi * 2
		local function p(t: number, r: number, z: number): Vector3
			return V(cos(t) * r, sin(t) * r, z)
		end
		local w = 0.9 + 0.5 * abs(sin(a * 4))
		local d = V(cos((a + b) / 2), sin((a + b) / 2), 0)
		local c = rgb(170, 220, 255)
		local o1, o2, i1, i2 = add(m, p(a, 7.4 + w, 0), WHITE, d), add(m, p(b, 7.4 + w, 0), WHITE, d), add(m, p(a, 6.2, 0), c, -d), add(m, p(b, 6.2, 0), c, -d)
		for _, s in { -1, 1 } do
			local q1, q2 = add(m, p(a, 7, s * 0.9), c, V(0, 0, s)), add(m, p(b, 7, s * 0.9), c, V(0, 0, s))
			quad(m, o1, o2, q2, q1)
			quad(m, q1, q2, i2, i1)
		end
		if i % 3 == 0 then
			-- (its rays)
			local long = if i % 6 == 0 then 3.6 else 2.2
			local tip = add(m, d * (8.4 + long), WHITE, d)
			local side = V(-d.Y, d.X, 0) * 0.8
			local r1, r2 = add(m, d * 8.2 + side, c, d), add(m, d * 8.2 - side, c, d)
			local z1, z2 = add(m, d * 8.2 + V(0, 0, 0.6), c, V(0, 0, 1)), add(m, d * 8.2 - V(0, 0, 0.6), c, V(0, 0, -1))
			face(m, r1, tip, z1)
			face(m, z1, tip, r2)
			face(m, r2, tip, z2)
			face(m, z2, tip, r1)
		end
	end
	outward(m, from)
	return m
end

Craft.SHAPES = {
	windstone = windstone,
	tent = function() return tent(HIDE) end,
	tentpale = function() return tent(rgb(226, 214, 190)) end,
	gate = gate,
	banner = function() return banner(BLUE, PALE) end,
	bannerpale = function() return banner(PALE, BLUE) end,
	wagon = function() return wagon(BLUE, PALE) end,
	wagonpale = function() return wagon(PALE, BLUE) end,
	wheel = wheel,
	gust = gust,
	crown = crown, slice = slice, skyshard = skyshard,
	stormwall1 = function() return stormwall(1) end,
	stormwall2 = function() return stormwall(2) end,
	stormglass = stormglass, stormheart = stormheart, splinter = splinter, lampfire = lampfire,
} :: { [string]: () -> any }
Craft.MAT = { windstone = "Slate", tent = "Fabric", tentpale = "Fabric", gate = "Limestone", banner = "Fabric", bannerpale = "Fabric", wagon = "Wood", wagonpale = "Wood", wheel = "Wood", gust = "SmoothPlastic", crown = "Glacier", slice = "Glacier", skyshard = "SmoothPlastic", stormwall1 = "SmoothPlastic", stormwall2 = "SmoothPlastic", stormglass = "Glacier", stormheart = "Neon", splinter = "Limestone", lampfire = "Neon" } :: { [string]: string }

-- what stands about in the Gate Camp's yard (Hunter/SteppeYard), and at the Edge (Hunter/SteppeEdge)
do
	local tools = table.clone(T)
	tools.box, tools.cloth, tools.hash = box, cloth, hash
	tools.look, tools.land = Look, Land
	for _, from in { "SteppeYard", "SteppeEdge" } do
		local shapes, mats = (require(script.Parent:WaitForChild(from)) :: any)(tools)
		for k, f in shapes do
			Craft.SHAPES[k], Craft.MAT[k] = f, mats[k]
		end
	end
end

return Craft
