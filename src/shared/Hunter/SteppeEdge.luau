--[[
	THE EDGE, AS SHAPES (BitLeveling, shared, pure): the same kind of lists as Hunter/SteppeCraft, which takes these in.

		plate, plateslab     the broken piece's firm middle, and one of the eight slabs round it (Hunter/SteppeLand.EDGE).
		                     Both have the piece's own middle at 0; the slab lies toward -Z, turn it into its place
		crook, crookglow     the drover's crook, stuck in the ground, and what glows in its bell
		ghost1..4            the herd that is long gone: the Standing Herd's own shapes, made of light
		noose                a rope's loop, 13 across from its middle, lying on 0
		lightgap             a strip of light on the ground, 27 wide and 100 long: here nothing runs
]]
return function(tools: any): ({ [string]: () -> any }, { [string]: string })
	local new, add, quad, face, outward, tube, ball, hash = tools.new, tools.add, tools.quad, tools.face, tools.outward, tools.tube, tools.ball, tools.hash
	local Land, Look = tools.land, tools.look
	local V, rgb = Vector3.new, Color3.fromRGB
	local sin, cos, pi = math.sin, math.cos, math.pi
	local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
	-- art: worn turf at dusk, pale old stone let into it, rock, and the bell
	local TURF, DRY, STONE, WORN = rgb(116, 124, 96), rgb(176, 160, 112), rgb(226, 216, 196), rgb(168, 158, 150)
	local ROCK, DEEP = Land.C.rock, Land.C.deepRock
	local WOOD, DARK, BONE, BELL, AMBER, BLUE = rgb(132, 96, 72), rgb(84, 62, 54), rgb(236, 226, 204), rgb(232, 178, 88), rgb(255, 190, 100), rgb(120, 190, 255)
	local E = Land.EDGE
	local Y = {}

	-- the hollow sun let into the ground: what color a place on top has. a: turned, r: from the middle
	local function ground(a: number, r: number, seed: number): Color3
		local turf = TURF:Lerp(DRY, 0.15 + 0.55 * hash(seed, math.floor(r), 3))
		if r > 21 and r < 27.5 or r > 58 and r < 62.5 or r > 109.5 and r < 113 then
			return STONE:Lerp(WORN, 0.6 * hash(seed, math.floor(r), 5))
		end
		-- (its rays, eight long ones)
		if r > 27 and r < 59 then
			local off = math.abs((a / (pi / 4) + 0.5) % 1 - 0.5) * (pi / 4) * r
			if off < 3.4 * (1 - (r - 27) / 40) then
				return STONE:Lerp(WORN, 0.15 + 0.5 * hash(seed, math.floor(r), 7))
			end
		end
		return turf
	end
	-- the top between two radii over an angle, and the rock under it. rows of the side: { out (of r1), down }
	local function piece(a0: number, a1: number, r0: number, r1: number, seg: number, rs: { number }, side: { any }, foot: Vector3?, ragged: (number) -> number)
		local m = new()
		local function at(a: number, r: number, y: number): Vector3
			return V(sin(a) * r, y, -cos(a) * r)
		end
		-- (each face its own color: the sun's edges stay sharp)
		for i = 1, #rs - 1 do
			for k = 0, seg - 1 do
				local a, b = a0 + (a1 - a0) * k / seg, a0 + (a1 - a0) * (k + 1) / seg
				local ra, rb = rs[i], rs[i + 1]
				local o1, o2 = if i == #rs - 1 then ragged(k) else 1, if i == #rs - 1 then ragged(k + 1) else 1
				local c = ground((a + b) / 2, (ra + rb) / 2, k)
				local p1, p2, p3, p4 = add(m, at(a, ra, 0), c), add(m, at(b, ra, 0), c), add(m, at(b, rb * o2, 0), c), add(m, at(a, rb * o1, 0), c)
				if ra > 0.01 then
					face(m, p1, p2, p3)
				end
				face(m, p1, p3, p4)
			end
		end
		-- the outer side
		local whole = a1 - a0 > 6
		local last = nil
		for i, q in side do
			local row = {}
			for k = 0, seg do
				local a = a0 + (a1 - a0) * k / seg
				local kk = if whole then k % seg else k
				local wob = if i == 1 then 1 else 1 + (hash(kk, i, 9) - 0.5) * 0.12
				local c = (if i == 1 then TURF:Lerp(ROCK, 0.5) else ROCK:Lerp(DEEP, (i - 1) / #side)):Lerp(BLACK, 0.14 * hash(kk, i, 11))
				row[k] = add(m, at(a, r1 * q[1] * wob * ragged(k), q[2] * (0.85 + 0.35 * hash(math.floor(kk / 2), i, 4)) * (if i == 1 then 0 else 1)), c)
			end
			if last then
				for k = 0, seg - 1 do
					quad(m, last[k], last[k + 1], row[k + 1], row[k])
				end
			end
			last = row
		end
		return m, last, at
	end

	-- dry grass in tufts, thicker toward the outside
	local function tufts(m: any, n: number, seed: number, a0: number, a1: number, r0: number, r1: number)
		for i = 1, n do
			local a, r = a0 + (a1 - a0) * hash(i, seed, 1), math.sqrt(r0 * r0 + (r1 * r1 - r0 * r0) * hash(i, seed, 2))
			local at = V(sin(a) * r, -0.1, -cos(a) * r)
			local s = 0.8 + 0.9 * hash(i, seed, 3)
			local tint = DRY:Lerp(TURF, hash(i, seed, 4))
			for b = 0, 3 do
				local t = b / 4 * pi * 2 + i
				local d = V(cos(t), 0, sin(t))
				local w = V(-d.Z, 0, d.X) * 0.22 * s
				local tip = at + d * (0.9 * s) + V(0, (1.9 + hash(i, b, 5)) * s, 0)
				local p1, p2, p3 = add(m, at + w, tint:Lerp(BLACK, 0.45)), add(m, at - w, tint:Lerp(BLACK, 0.45)), add(m, tip, tint:Lerp(DRY, 0.6))
				face(m, p1, p2, p3)
				face(m, p2, p1, p3)
			end
		end
	end
	Y.plate = function()
		local rs = { 0, 11, 21.5, 27, 38, 49, 58.5, 62, E.inner }
		local side = { { 1, 0 }, { 1.03, -4 }, { 0.98, -12 }, { 0.8, -30 }, { 0.52, -58 }, { 0.2, -88 } }
		local m, last = piece(0, pi * 2, 0, E.inner, 32, rs, side, nil, function()
			return 1
		end)
		local foot = add(m, V(4, -112, -3), DEEP)
		for k = 0, 31 do
			face(m, last[k], last[k + 1], foot)
		end
		tufts(m, 110, 3, 0, pi * 2, 14, 64)
		return m
	end
	Y.plateslab = function()
		local half = pi / E.n - 0.006
		local out = { 1, 1.012, 0.985, 1.006, 0.99, 1.015, 0.982, 1.004, 1 }
		local function ragged(k: number): number
			return out[k % 9 + 1]
		end
		local rs = { E.inner + 0.7, 82, 96, 109.6, 113, E.outer }
		local side = { { 1, 0 }, { 1.01, -3 }, { 0.96, -11 }, { 0.84, -21 } }
		local m, last, at = piece(-half, half, E.inner, E.outer, 8, rs, side, nil, ragged)
		-- (its under side and its three broken sides)
		local inner, low = {}, {}
		for k = 0, 8 do
			local a = -half + half * 2 * k / 8
			inner[k] = add(m, at(a, E.inner + 0.7, 0), ROCK)
			low[k] = add(m, at(a, E.inner + 5, -15 - 4 * hash(k, 2, 6)), DEEP)
		end
		for k = 0, 7 do
			quad(m, inner[k + 1], inner[k], low[k], low[k + 1])
			quad(m, low[k + 1], low[k], last[k], last[k + 1])
		end
		for _, k in { 0, 8 } do
			local a = if k == 0 then -half else half
			local c = ROCK:Lerp(DEEP, 0.3)
			local p1, p2, p3, p4 = add(m, at(a, E.inner + 0.7, 0), c), add(m, at(a, E.outer * ragged(k), 0), c), add(m, m.pos[last[k]], DEEP), add(m, m.pos[low[k]], DEEP)
			if k == 0 then
				quad(m, p1, p2, p3, p4)
			else
				quad(m, p2, p1, p4, p3)
			end
		end
		tufts(m, 44, 7, -half * 0.95, half * 0.95, 70, 115)
		return m
	end

	-- the crook, as tall as a house: a tree's trunk below, old bone above that bends over, a bell in the bend
	Y.crook = function()
		local m = new(true)
		local pts = {}
		for i = 0, 8 do
			local u = i / 8
			pts[i + 1] = { V(sin(u * 7) * 0.22, -1.5 + 19.5 * u, cos(u * 5) * 0.2), 0.72 - 0.16 * u, if i % 2 == 0 then WOOD else WOOD:Lerp(DARK, 0.6) }
		end
		tube(m, pts, 8)
		pts = {}
		for i = 0, 14 do
			local u = i / 14
			local a = u * 3.9
			local r = 5.2 - 1.7 * u
			pts[i + 1] = { V(0, 19 + 4.4 + (if u < 0.12 then -4.4 * (1 - u / 0.12) else 0) + sin(a) * r * 1.05, -5.2 + cos(a) * r), 0.72 + 0.34 * sin(math.min(1, u * 1.4) * pi) - 0.62 * u ^ 3, BONE:Lerp(rgb(170, 152, 128), 0.5 * hash(i, 4)) }
		end
		tube(m, pts, 8)
		for _, y in { 5, 17.6 } do
			tube(m, { { V(0, y - 0.7, 0), 0.8, DARK }, { V(0, y - 0.3, 0), 1.02, BELL }, { V(0, y + 0.3, 0), 1.02, BELL }, { V(0, y + 0.7, 0), 0.8, DARK } }, 8)
		end
		-- (the bell hangs from the bow's top)
		tube(m, { { V(0, 28.4, -5.2), 0.16, DARK }, { V(0, 24.4, -5.2), 0.16, DARK } }, 5)
		local rows = { { 24.6, 0.4 }, { 24.2, 1.3 }, { 23, 1.75 }, { 21.2, 2.25 }, { 20.1, 2.85 }, { 19.6, 3.05 }, { 19.6, 2.7 }, { 21, 2 }, { 23, 1.2 } }
		local bell = {}
		for i, r in rows do
			bell[i] = { V(0, r[1], -5.2), r[2], if i == 5 or i == 2 then BELL:Lerp(WHITE, 0.35) elseif i > 6 then BELL:Lerp(BLACK, 0.6) else BELL:Lerp(DARK, 0.12 * (i % 2)) }
		end
		-- (a tube along Y whose rings are given: straight down)
		local N = 14
		local last = nil
		for i, q in bell do
			local row = {}
			for k = 0, N - 1 do
				local a = k / N * pi * 2
				local d = V(cos(a), 0, sin(a))
				row[k] = add(m, q[1] + d * q[2], q[3], (d * (if i > 6 then -1 else 1) + V(0, 0.25, 0)).Unit)
			end
			if last then
				for k = 0, N - 1 do
					local j = (k + 1) % N
					quad(m, last[k], last[j], row[j], row[k])
				end
			end
			last = row
		end
		-- cloth tied on, long in the wind
		for c = 0, 2 do
			local edge = nil
			for i = 0, 7 do
				local u = i / 7
				local y = 16.8 - c * 0.7 - u * (5.4 + c)
				local z = 0.8 + u * (3 + c * 1.6) + sin(u * 6 + c) * 0.4
				local x = sin(u * 5 + c * 2) * 0.5
				local w = 0.75 * (1 - 0.5 * u)
				local tint = (if c == 1 then BONE else rgb(74, 128, 214)):Lerp(BLACK, 0.12 * (i % 2))
				local n = V(1, 0.2, 0.2).Unit
				local a, b, a2, b2 = add(m, V(x, y - w, z), tint, n), add(m, V(x, y + w, z), tint, n), add(m, V(x, y - w, z), tint, -n), add(m, V(x, y + w, z), tint, -n)
				if edge then
					quad(m, edge[1], edge[2], b, a)
					quad(m, edge[3], a2, b2, edge[4])
				end
				edge = { a, b, a2, b2 }
			end
		end
		-- stones heaped round its foot
		for k = 0, 7 do
			local a = k / 8 * pi * 2
			local s = 0.9 + 0.7 * hash(k, 21)
			local from = #m.pos
			ball(m, V(cos(a) * (1.7 + 0.5 * hash(k, 22)), 0.25 * s, sin(a) * (1.7 + 0.5 * hash(k, 23))), 6, 4, function(d: Vector3)
				return V(d.X * s * 1.1, d.Y * s * 0.75, d.Z * s), WORN:Lerp(DEEP, 0.5 * hash(k, 24) + math.max(0, -d.Y) * 0.4)
			end)
			for i = from + 1, #m.pos do
				m.nrm[i] = m.nrm[i] or V(0, 1, 0)
			end
		end
		return m
	end
	Y.crookglow = function()
		local m = new(true)
		tube(m, { { V(0, 20.6, -5.2), 0.12, BLUE }, { V(0, 19.6, -5.2), 0.55, WHITE:Lerp(BLUE, 0.3) }, { V(0, 18.7, -5.2), 0.8, BLUE }, { V(0, 17.9, -5.2), 0.1, BLUE } }, 6)
		for k = 0, 17 do
			local a, b = k / 18 * pi * 2, (k + 1) / 18 * pi * 2
			tube(m, { { V(cos(a) * 3.02, 19.55, -5.2 + sin(a) * 3.02), 0.13, AMBER }, { V(cos(b) * 3.02, 19.55, -5.2 + sin(b) * 3.02), 0.13, AMBER } }, 4)
		end
		return m
	end
	for n = 1, 4 do
		Y["ghost" .. n] = function()
			local m = Look.carved("horse" .. n)
			for i, p in m.pos do
				local nn = m.nrm and m.nrm[i] or V(0, 1, 0)
				-- (light on their backs and manes, and nothing left below)
				local k = math.clamp(0.42 + nn.Y * 0.3 + (p.Y - 5) * 0.045, 0, 1)
				m.col[i] = rgb(38, 74, 156):Lerp(rgb(168, 214, 255), k)
			end
			return m
		end
	end
	Y.noose = function()
		local m = new(true)
		for ring = 0, 1 do
			for k = 0, 27 do
				local a, b = k / 28 * pi * 2, (k + 1) / 28 * pi * 2
				local r = 12.6 - ring * 0.9
				local w1, w2 = 0.35 * sin(a * 3 + ring * 2), 0.35 * sin(b * 3 + ring * 2)
				tube(m, { { V(cos(a) * r, 0.7 + ring * 0.6 + w1, sin(a) * r), 0.42, if k % 2 == 0 then rgb(240, 214, 150) else rgb(188, 146, 88) }, { V(cos(b) * r, 0.7 + ring * 0.6 + w2, sin(b) * r), 0.42, if k % 2 == 0 then rgb(240, 214, 150) else rgb(188, 146, 88) } }, 5)
			end
		end
		return m
	end
	Y.lightgap = function()
		local m = new(true)
		local up = V(0, 1, 0)
		for s = -1, 1, 2 do
			for i = 0, 19 do
				local z0, z1 = -50 + i * 5, -50 + i * 5 + 3.1
				local x0, x1 = s * 13.4, s * 12.5
				local c = if i % 2 == 0 then WHITE else rgb(255, 214, 140)
				local a, b, d, e = add(m, V(x0, 0, z0), c, up), add(m, V(x1, 0, z0), c, up), add(m, V(x1, 0, z1), c, up), add(m, V(x0, 0, z1), c, up)
				if s > 0 then
					quad(m, a, b, d, e)
				else
					quad(m, b, a, e, d)
				end
			end
		end
		-- (hoof marks in it, all one way: "stand here" without a word)
		for i = 0, 4 do
			local z = -40 + i * 20
			for k = 0, 9 do
				local t0, t1 = -0.75 * pi + k / 10 * 1.5 * pi, -0.75 * pi + (k + 1) / 10 * 1.5 * pi
				local function q(t: number, r: number): number
					return add(m, V(sin(t) * r, 0, z - cos(t) * r * 1.15), rgb(255, 224, 160), up)
				end
				quad(m, q(t0, 2.3), q(t0, 3.3), q(t1, 3.3), q(t1, 2.3))
			end
		end
		return m
	end

	local mats: { [string]: string } = {}
	for k in Y do
		mats[k] = "Slate"
	end
	for _, k in { "crookglow", "ghost1", "ghost2", "ghost3", "ghost4", "lightgap" } do
		mats[k] = "Neon"
	end
	mats.crook, mats.noose = "Wood", "Fabric"
	local _ = outward
	return Y, mats
end
