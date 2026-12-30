--[[
	THE GATE CAMP'S YARD, AS SHAPES (BitLeveling, shared, pure): what the riders built with an axe and rope. The same
	kind of lists as Hunter/SteppeCraft, which takes these in; every one stands on 0 and looks along -Z.

		racklong (60 wide, the job board), rackrace (12), rackhome (8.4)   hewn posts, a log, a cloth roof
		stall, crates, cratesfew, barrel, handcart, wardrum, weaponrack, trough, hay, bay (a fence's 9 studs), campfire
		lantern + lanternlight (on its post), cage + cagelight (alone, its middle at 0), flames
]]
return function(tools: any): ({ [string]: () -> any }, { [string]: string })
	local new, add, quad, face, outward, tube, ball, box, cloth, hash = tools.new, tools.add, tools.quad, tools.face, tools.outward, tools.tube, tools.ball, tools.box, tools.cloth, tools.hash
	local V, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
	local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	-- art: the riders' colors, and what hangs and lies about in their camp
	local BLUE, DEEP, PALE = rgb(52, 128, 250), rgb(30, 66, 148), rgb(244, 238, 224)
	local WOOD, DARK, CUT, ROPE, IRON = rgb(156, 112, 76), rgb(98, 70, 54), rgb(214, 176, 126), rgb(220, 202, 160), rgb(64, 62, 74)
	local PAPER, AMBER, STRAW, HIDE = rgb(255, 236, 196), rgb(255, 176, 88), rgb(228, 198, 116), rgb(198, 164, 122)
	local STONE1, STONE2, WATER = rgb(122, 124, 142), rgb(76, 80, 102), rgb(96, 170, 226)
	local STEEL, RED, ORANGE = rgb(196, 208, 226), rgb(196, 78, 62), rgb(230, 140, 74)
	local Y = {}

	local function mix(a: Color3, b: Color3, k: number): Color3
		return a:Lerp(b, math.clamp(k, 0, 1))
	end
	-- a trunk somebody hewed: never quite straight, its ends lighter where the axe went through
	local function pole(m: any, a: Vector3, b: Vector3, r0: number, r1: number, seed: number, tint: Color3?, sides: number?)
		local d = b - a
		local n = math.clamp(math.floor(d.Magnitude / 2.4), 2, 12)
		local x = (d:Cross(if abs(d.Unit.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0))).Unit
		local y = d:Cross(x).Unit
		local pts = {}
		for i = 0, n do
			local u = i / n
			local w = if i == 0 or i == n then 0 else r0 * 0.24
			local at = a + d * u + x * ((hash(seed, i, 1) - 0.5) * w) + y * ((hash(seed, i, 2) - 0.5) * w)
			local r = (r0 + (r1 - r0) * u) * (0.92 + 0.18 * hash(seed, i, 3))
			pts[i + 1] = { at, r, mix(tint or WOOD, DARK, 0.1 + 0.5 * hash(seed, i, 4)) }
		end
		-- (the cut ends: a rim and a light face)
		local e0, e1 = pts[1], pts[n + 1]
		table.insert(pts, 1, { e0[1] - d.Unit * 0.12, e0[2] * 0.72, CUT })
		table.insert(pts, { e1[1] + d.Unit * 0.12, e1[2] * 0.72, CUT })
		tube(m, pts, sides or 7)
	end
	-- rope wound round a pole n times
	local function wound(m: any, at: Vector3, along: Vector3, r: number, n: number, tint: Color3?)
		for k = 0, n - 1 do
			local c = at + along * ((k - (n - 1) / 2) * 0.24)
			tube(m, { { c - along * 0.13, r * 0.9, DARK }, { c, r + 0.1, tint or ROPE }, { c + along * 0.13, r * 0.9, DARK } }, 7)
		end
	end
	-- a cloth roof over a log along X: it hangs from the ridge to a line on both sides and sags between the ropes;
	-- its hem is cut into tongues
	local function roof(m: any, w: number, ridge: number, eave: number, deep: number, bays: number)
		local n = bays * 4
		for s = -1, 1, 2 do
			local rows = {}
			local line = {}
			for j = 0, 3 do
				rows[j] = {}
			end
			for i = 0, n do
				local u = i / n
				local x = (u - 0.5) * w
				local sag = abs(sin(u * bays * pi))
				for j = 0, 3 do
					local v = j / 3
					local y = ridge + (eave - ridge) * v - 0.34 * sin(v * pi) - sag * 0.32 * v
					rows[j][i] = V(x, y, s * deep * v)
				end
				line[i] = rows[3][i]
			end
			local function color(i: number, j: number): Color3
				local stripe = (i // 2) % 2 == 0
				local c = if stripe then BLUE else mix(BLUE, DEEP, 0.55)
				if j == 3 then
					c = PALE
				end
				return mix(c, BLACK, 0.12 * hash(i, j, 7))
			end
			for j = 0, 2 do
				for i = 0, n - 1 do
					local p = { rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i] }
					local nn = (p[2] - p[1]):Cross(p[4] - p[1]).Unit
					nn = if nn.Y < 0 then -nn else nn
					local c = color(i, 0)
					for _, side in { 1, -1 } do
						local o = {}
						for q = 1, 4 do
							o[q] = add(m, p[q], if side == 1 then (if q > 2 and j == 2 then color(i, 3) else c) else mix(c, BLACK, 0.34), nn * side)
						end
						if (side == 1) == (s == 1) then
							quad(m, o[4], o[3], o[2], o[1])
						else
							quad(m, o[1], o[2], o[3], o[4])
						end
					end
				end
			end
			-- (the tongues)
			for i = 0, n - 1 do
				local a, b = line[i], line[i + 1]
				local tip = (a + b) / 2 - V(0, 1.05 + 0.2 * hash(i, s, 5), 0) + V(0, 0, s * 0.12)
				local c = if i % 2 == 0 then BLUE else PALE
				for _, side in { 1, -1 } do
					local z = V(0, 0, side)
					local p, q, r = add(m, a, c, z), add(m, b, c, z), add(m, tip, mix(c, DEEP, 0.3), z)
					if side == 1 then
						face(m, p, r, q)
					else
						face(m, p, q, r)
					end
				end
			end
		end
	end
	-- the board's stand: w wide between its posts, h up to its log
	local function rack(w: number, h: number, posts: { number }, bays: number?)
		local m = new(true)
		for k, x in posts do
			local seed = k * 7 + math.floor(w)
			pole(m, V(x + (hash(seed, 1) - 0.5) * 0.3, -1.4, 0), V(x, h + 1.5, 0), 0.74, 0.52, seed)
			wound(m, V(x, h, 0), V(0, 1, 0), 0.62, 4)
			wound(m, V(x, h * 0.36, 0), V(0, 1, 0), 0.7, 3, BLUE)
			-- (stones that hold its foot)
			for i = 0, 3 do
				local a = i / 4 * pi * 2 + seed
				ball(m, V(x + cos(a) * 1.05, 0, sin(a) * 1.0), 6, 3, function(d)
					return d * V(0.8, 0.62, 0.7) * (0.8 + 0.4 * hash(seed, i, math.floor(d.X * 3 + d.Z * 5))), mix(STONE2, STONE1, 0.3 + d.Y * 0.5)
				end)
			end
			if bays then
				pole(m, V(x, h + 0.7, -3), V(x, h + 0.7, 3), 0.24, 0.24, seed + 3, nil, 5)
			end
		end
		pole(m, V(-w / 2 - 2.4, h + 0.1, -0.05), V(w / 2 + 2.4, h - 0.05, 0.05), 0.56, 0.5, math.floor(w) + 5)
		if bays then
			for s = -1, 1, 2 do
				-- (a brace at each end)
				pole(m, V(s * (w / 2 - 0.2), h - 3.4, 0), V(s * (w / 2 - 3.4), h - 0.2, 0), 0.26, 0.24, s * 3 + 8, nil, 5)
			end
			roof(m, w + 5, h + 2, h + 0.5, 3.2, bays)
		end
		return m
	end
	Y.racklong = function()
		return rack(60.2, 10.4, { -30.1, -12.6, 12.6, 30.1 }, 9)
	end
	Y.rackrace = function()
		return rack(12, 10.4, { -6, 6 }, 3)
	end
	Y.rackhome = function()
		return rack(8.4, 7.8, { -4.2, 4.2 })
	end

	-- one crate: dark inside, slats with gaps, battens on its edges
	local function crate(m: any, cf: CFrame, w: number, h: number, tint: Color3, seed: number)
		box(m, cf, V(w * 0.9, h * 0.94, w * 0.9), mix(tint, BLACK, 0.62))
		for f = 0, 3 do
			local side = cf * A(0, f * pi / 2, 0)
			local n = 4
			for k = 0, n - 1 do
				local c = mix(tint, if hash(seed, f, k) > 0.5 then CUT else DARK, 0.1 + 0.28 * hash(seed, f, k, 2))
				box(m, side * CFrame.new(0, (k + 0.5 - n / 2) * h / n, -w * 0.465) * A(0, 0, (hash(seed, k, f, 3) - 0.5) * 0.03), V(w * 0.94, h / n * 0.84, 0.18), c)
			end
			box(m, side * CFrame.new(-w * 0.44, 0, -w * 0.5), V(w * 0.13, h * 1.02, 0.2), mix(tint, DARK, 0.5))
			box(m, side * CFrame.new(w * 0.44, 0, -w * 0.5), V(w * 0.13, h * 1.02, 0.2), mix(tint, DARK, 0.5))
			box(m, side * CFrame.new(0, 0, -w * 0.505) * A(0, 0, math.atan2(h * 0.86, w * 0.8)), V(math.sqrt(h * h * 0.74 + w * w * 0.64), w * 0.1, 0.12), mix(tint, DARK, 0.36))
		end
		for k = 0, 3 do
			box(m, cf * CFrame.new((k - 1.5) * w / 4, h * 0.5, 0) * A(0, (hash(seed, k, 9) - 0.5) * 0.03, 0), V(w / 4 * 0.86, 0.2, w * 0.98), mix(tint, CUT, 0.14 + 0.24 * hash(seed, k, 8)))
		end
		for s = -1, 1, 2 do
			box(m, cf * CFrame.new(0, h * 0.5 + 0.14, s * w * 0.36), V(w, 0.16, w * 0.12), mix(tint, DARK, 0.4))
		end
	end
	local function sack(m: any, at: Vector3, r: number, tint: Color3, seed: number)
		ball(m, at + V(0, r * 0.72, 0), 9, 6, function(d)
			local w = r * (1 + 0.1 * sin(d.X * 5 + seed) + 0.07 * sin(d.Z * 7))
			local up = if d.Y > 0.72 then 0.62 else 1
			return V(d.X * w * up, d.Y * r * (if d.Y > 0 then 1.12 else 0.72), d.Z * w * up), mix(tint, DARK, 0.28 - d.Y * 0.26)
		end)
		tube(m, { { at + V(0, r * 1.6, 0), r * 0.3, ROPE }, { at + V(0, r * 1.78, 0), r * 0.26, ROPE }, { at + V(0, r * 2.1, 0), r * 0.42, mix(tint, WHITE, 0.2) } }, 7)
	end
	local function barrel(m: any, at: Vector3, r: number, h: number, tint: Color3, seed: number)
		local N = 14
		local rows = { { 0, 0.82 }, { 0.12, 0.88 }, { 0.3, 0.98 }, { 0.5, 1.02 }, { 0.7, 0.98 }, { 0.88, 0.88 }, { 1, 0.82 } }
		local from = #m.tri + 1
		-- (every stave is a face of its own, so you see where they meet)
		for k = 0, N - 1 do
			local a0, a1 = k / N * pi * 2 + 0.02, (k + 1) / N * pi * 2 - 0.02
			local c = mix(tint, if k % 2 == 0 then DARK else CUT, 0.08 + 0.26 * hash(seed, k))
			local last = nil
			for _, q in rows do
				local mid = (a0 + a1) / 2
				local n = V(cos(mid), 0, sin(mid))
				local a = add(m, at + V(cos(a0) * r * q[2], h * q[1], sin(a0) * r * q[2]), mix(c, BLACK, 0.2 * (1 - q[1])), n)
				local b = add(m, at + V(cos(a1) * r * q[2], h * q[1], sin(a1) * r * q[2]), mix(c, BLACK, 0.2 * (1 - q[1])), n)
				if last then
					quad(m, last[1], a, b, last[2])
				end
				last = { a, b }
			end
		end
		outward(m, from, at + V(0, h / 2, 0))
		for _, q in { { 0.1, 0.9 }, { 0.3, 1.0 }, { 0.7, 1.0 }, { 0.9, 0.9 } } do
			tube(m, { { at + V(0, h * q[1] - 0.16, 0), r * q[2] * 0.96, IRON }, { at + V(0, h * q[1] - 0.12, 0), r * q[2] + 0.07, IRON }, { at + V(0, h * q[1] + 0.12, 0), r * q[2] + 0.07, mix(IRON, WHITE, 0.16) }, { at + V(0, h * q[1] + 0.16, 0), r * q[2] * 0.96, IRON } }, N)
		end
		tube(m, { { at + V(0, h * 0.9, 0), r * 0.8, mix(tint, CUT, 0.3) }, { at + V(0, h * 0.93, 0), r * 0.79, mix(tint, CUT, 0.45) } }, N)
	end
	Y.barrel = function()
		local m = new(true)
		barrel(m, V(0, 0, 0), 1.75, 4.3, WOOD, 3)
		return m
	end
	Y.crates = function()
		local m = new(true)
		crate(m, CFrame.new(0, 2.2, 0), 4.4, 4.3, WOOD, 1)
		crate(m, CFrame.new(4.9, 1.7, 0.6) * A(0, 0.3, 0), 3.4, 3.3, mix(WOOD, DEEP, 0.3), 5)
		crate(m, CFrame.new(0.3, 5.9, 0.2) * A(0, 0.5, 0), 3, 2.8, mix(WOOD, CUT, 0.3), 9)
		barrel(m, V(-4.3, 0, 0.9), 1.7, 4.2, mix(WOOD, RED, 0.16), 4)
		sack(m, V(-1.9, 0, -3.3), 1.25, HIDE, 1)
		sack(m, V(4.3, 0, -2.5), 1.05, PALE, 4)
		return m
	end
	Y.cratesfew = function()
		local m = new(true)
		crate(m, CFrame.new(0, 2.2, 0), 4.4, 4.3, mix(WOOD, CUT, 0.2), 3)
		crate(m, CFrame.new(4.7, 1.7, 0.6) * A(0, 0.3, 0), 3.4, 3.3, WOOD, 7)
		sack(m, V(4.6, 3.5, 0.6), 1.0, mix(HIDE, BLUE, 0.4), 2)
		sack(m, V(1.6, 0, -3.1), 1.2, HIDE, 6)
		return m
	end

	Y.stall = function()
		local m = new(true)
		-- the counter: planks that stand, a long board on them
		for k = 0, 8 do
			box(m, CFrame.new((k - 4) * 1.1, 1.55, -1.9) * A(0, 0, (hash(k, 1) - 0.5) * 0.04), V(0.98, 3.2, 0.26), mix(WOOD, if k % 2 == 0 then DARK else CUT, 0.12 + 0.2 * hash(k, 2)))
		end
		for s = -1, 1, 2 do
			box(m, CFrame.new(s * 4.8, 1.55, 0), V(0.3, 3.2, 3.6), mix(WOOD, DARK, 0.4))
			box(m, CFrame.new(0, 2.5 * (s + 1) / 2 + 0.35, -2.08), V(10, 0.34, 0.16), mix(WOOD, DARK, 0.55))
		end
		for k = 0, 2 do
			box(m, CFrame.new(0, 3.3, (k - 1) * 1.6), V(10.8, 0.36, 1.52), mix(WOOD, CUT, 0.2 + 0.16 * hash(k, 5)))
		end
		-- baskets with what they sell
		for k, tint in { ORANGE, rgb(236, 206, 118), rgb(126, 176, 232) } do -- art: fruit, cheese, blue salt
			local at = V((k - 2) * 3.1, 3.5, -0.5)
			tube(m, { { at, 0.95, mix(STRAW, DARK, 0.4) }, { at + V(0, 0.3, 0), 1.12, STRAW }, { at + V(0, 0.62, 0), 1.2, mix(STRAW, DARK, 0.3) }, { at + V(0, 0.95, 0), 1.34, STRAW }, { at + V(0, 1.02, 0), 1.2, mix(STRAW, DARK, 0.5) } }, 10)
			for i = 0, 6 do
				local a = i / 6 * pi * 2
				local o = if i == 6 then V(0, 1.35, 0) else V(cos(a) * 0.74, 1.05, sin(a) * 0.74)
				ball(m, at + o, 7, 4, function(d)
					return d * 0.46, mix(tint, if d.Y > 0 then WHITE else BLACK, abs(d.Y) * 0.22)
				end)
			end
		end
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				pole(m, V(sx * 5.1, -0.8, sz * 2.4), V(sx * 5, if sz < 0 then 8 else 8.4, sz * 2.7), 0.3, 0.24, sx * 3 + sz + 9, nil, 6)
			end
		end
		pole(m, V(-6.2, 9.2, 0), V(6.2, 9.2, 0), 0.24, 0.22, 21, nil, 6)
		roof(m, 11.6, 9.6, 8.1, 3.5, 4)
		-- (what hangs from the log: two cured hams, a string of peppers)
		for k, x in { -3.4, 3.2 } do
			tube(m, { { V(x, 9, -1.5), 0.05, ROPE }, { V(x, 8, -1.5), 0.05, ROPE } }, 3)
			ball(m, V(x, 7.2, -1.5), 7, 5, function(d)
				return V(d.X * 0.5, d.Y * 0.9, d.Z * 0.5) * (1 - d.Y * 0.35), mix(if k == 1 then RED else ORANGE, PALE, 0.2 + d.Y * 0.2)
			end)
		end
		return m
	end

	-- the light, and the iron round it: eight ribs over a belly of horn, a little roof, a tassel
	local function cage(m: any, at: Vector3, s: number)
		local function p(a: number, r: number, y: number): Vector3
			return at + V(cos(a) * r, y, sin(a) * r) * s
		end
		local belly = { { -1.12, 0.56 }, { -0.8, 0.94 }, { -0.2, 1.2 }, { 0.4, 1.17 }, { 0.92, 0.86 }, { 1.14, 0.58 } }
		for k = 0, 7 do
			local a = k / 8 * pi * 2
			local pts = {}
			for i, q in belly do
				pts[i] = { p(a, q[2] + 0.03, q[1]), 0.055 * s, IRON }
			end
			tube(m, pts, 4)
		end
		-- (rings)
		for _, q in { { -1.12, 0.6 }, { 0.1, 1.24 }, { 1.12, 0.62 } } do
			local last = nil
			for k = 0, 16 do
				local a = k / 16 * pi * 2
				local here = p(a, q[2], q[1])
				if last then
					tube(m, { { last, 0.06 * s, IRON }, { here, 0.06 * s, IRON } }, 4)
				end
				last = here
			end
		end
		-- (its roof: eight sides that turn up at the corners)
		tube(m, { { at + V(0, 1.12, 0) * s, 1.12 * s, DEEP }, { at + V(0, 1.24, 0) * s, 1.3 * s, BLUE }, { at + V(0, 1.5, 0) * s, 0.86 * s, DEEP }, { at + V(0, 1.86, 0) * s, 0.4 * s, BLUE }, { at + V(0, 2.12, 0) * s, 0.12 * s, IRON }, { at + V(0, 2.3, 0) * s, 0.17 * s, IRON } }, 8)
		tube(m, { { at + V(0, -1.08, 0) * s, 0.66 * s, IRON }, { at + V(0, -1.26, 0) * s, 0.6 * s, DEEP }, { at + V(0, -1.46, 0) * s, 0.2 * s, IRON } }, 8)
		tube(m, { { at + V(0, -1.46, 0) * s, 0.09 * s, ROPE }, { at + V(0, -1.72, 0) * s, 0.16 * s, BLUE }, { at + V(0, -2.4, 0) * s, 0.24 * s, mix(BLUE, WHITE, 0.2) } }, 6)
	end
	local function glow(m: any, at: Vector3, s: number)
		local N = 16
		local from = #m.tri + 1
		local rows = { { -1.1, 0.5 }, { -0.8, 0.88 }, { -0.2, 1.13 }, { 0.4, 1.1 }, { 0.92, 0.8 }, { 1.1, 0.5 } }
		local last = nil
		for i, q in rows do
			local r = {}
			for k = 0, N - 1 do
				local a = k / N * pi * 2
				-- (brightest low in its middle, where the flame is; darker to the rims and along the ribs)
				local c = mix(PAPER, AMBER, abs(q[1] + 0.15) * 0.62 + (if k % 2 == 0 then 0.26 else 0))
				r[k] = add(m, at + V(cos(a) * q[2], q[1], sin(a) * q[2]) * s, c, V(cos(a), q[1] * 0.4, sin(a)).Unit)
			end
			if last then
				for k = 0, N - 1 do
					quad(m, last[k], r[k], r[(k + 1) % N], last[(k + 1) % N])
				end
			end
			last = r
		end
		outward(m, from, at)
	end
	local HANG = V(0, 9.7, 0)
	Y.lantern = function()
		local m = new(true)
		pole(m, V(0, -1.2, 1.7), V(0, 9.4, 1.5), 0.42, 0.33, 17)
		-- (its top bends over and holds the light)
		tube(m, { { V(0, 9.2, 1.5), 0.32, WOOD }, { V(0, 11, 1.48), 0.29, DARK }, { V(0, 12.2, 1.1), 0.25, WOOD }, { V(0, 12.7, 0.35), 0.21, DARK }, { V(0, 12.6, -0.4), 0.15, WOOD }, { V(0, 12.2, -0.8), 0.1, CUT } }, 7)
		wound(m, V(0, 9.3, 1.5), V(0, 1, 0), 0.38, 4, BLUE)
		wound(m, V(0, 2.4, 1.65), V(0, 1, 0), 0.44, 3)
		tube(m, { { HANG + V(0, 2.2, 0), 0.05, IRON }, { V(0, 12.6, 0), 0.05, IRON } }, 4)
		for i = 0, 3 do
			local a = i / 4 * pi * 2 + 0.4
			ball(m, V(cos(a) * 0.8, 0, 1.7 + sin(a) * 0.8), 6, 3, function(d)
				return d * V(0.66, 0.5, 0.6), mix(STONE2, STONE1, 0.4 + d.Y * 0.5)
			end)
		end
		cage(m, HANG, 0.94)
		return m
	end
	Y.lanternlight = function()
		local m = new(true)
		glow(m, HANG, 0.94)
		return m
	end
	Y.cage = function()
		local m = new(true)
		cage(m, V(0, 0, 0), 1)
		tube(m, { { V(0, 2.2, 0), 0.06, IRON }, { V(0, 3.4, 0), 0.06, IRON } }, 4)
		return m
	end
	Y.cagelight = function()
		local m = new(true)
		glow(m, V(0, 0, 0), 1)
		return m
	end

	local function wheel(m: any, x: number, y: number, z: number, r: number)
		local last = nil
		for k = 0, 16 do
			local a = k / 16 * pi * 2
			local here = V(x, y + sin(a) * r, z + cos(a) * r)
			if last then
				tube(m, { { last, 0.26, DARK }, { here, 0.26, DARK } }, 5)
			end
			last = here
			if k % 2 == 0 and k < 16 then
				tube(m, { { V(x, y, z), 0.16, WOOD }, { here, 0.13, WOOD } }, 4)
			end
		end
		tube(m, { { V(x - 0.4, y, z), 0.42, BLUE }, { V(x + 0.4, y, z), 0.42, BLUE } }, 7)
	end
	Y.handcart = function()
		local m = new(true)
		for s = -1, 1, 2 do
			wheel(m, s * 2.7, 2, 0.6, 2)
			pole(m, V(s * 1.9, 2.4, 4.4), V(s * 1.6, 2.9, -6.4), 0.24, 0.19, s + 4, nil, 6)
			for k = 0, 1 do
				box(m, CFrame.new(s * 2.2, 3.2 + k * 0.72, 1), V(0.2, 0.6, 6.6), mix(WOOD, CUT, 0.1 + 0.2 * k))
			end
		end
		pole(m, V(-1.6, 2.9, -6.1), V(1.6, 2.9, -6.1), 0.2, 0.2, 31, nil, 6)
		tube(m, { { V(-2.7, 2, 0.6), 0.22, DARK }, { V(2.7, 2, 0.6), 0.22, DARK } }, 5)
		for k = 0, 4 do
			box(m, CFrame.new((k - 2) * 0.86, 2.72, 1), V(0.8, 0.22, 6.8), mix(WOOD, DARK, 0.1 + 0.3 * hash(k, 4)))
		end
		box(m, CFrame.new(0, 3.55, 4.3), V(4.4, 1.4, 0.2), mix(WOOD, DARK, 0.3))
		sack(m, V(-0.9, 2.8, 2.6), 1.2, HIDE, 3)
		sack(m, V(1, 2.8, 1), 1.1, PALE, 8)
		sack(m, V(-0.8, 2.8, -0.6), 1.05, mix(HIDE, BLUE, 0.45), 5)
		return m
	end

	Y.wardrum = function()
		local m = new(true)
		-- (a drum as tall as a man, on two crossed feet)
		for s = -1, 1, 2 do
			pole(m, V(-2.6, -0.4, s * 2.1), V(2.6, 1.7, s * 2.1), 0.26, 0.24, s + 12, nil, 6)
			pole(m, V(2.6, -0.4, s * 2.1), V(-2.6, 1.7, s * 2.1), 0.26, 0.24, s + 15, nil, 6)
		end
		local R = V(0, 4.1, 0)
		tube(m, { { R + V(0, 0, 2.5), 2.5, HIDE }, { R + V(0, 0, 2.35), 2.86, ROPE }, { R + V(0, 0, 2), 2.88, RED }, { R + V(0, 0, 0.7), 3.12, mix(RED, DARK, 0.2) }, { R + V(0, 0, 0.6), 3.14, BLUE }, { R + V(0, 0, -0.6), 3.14, DEEP }, { R + V(0, 0, -0.7), 3.12, mix(RED, DARK, 0.2) }, { R + V(0, 0, -2), 2.88, RED }, { R + V(0, 0, -2.35), 2.86, ROPE }, { R + V(0, 0, -2.5), 2.5, HIDE } }, 20)
		for s = -1, 1, 2 do
			-- (its skin, and the hollow sun on it)
			tube(m, { { R + V(0, 0, s * 2.46), 2.62, HIDE }, { R + V(0, 0, s * 2.56), 2.56, mix(HIDE, PALE, 0.55) } }, 20)
			for k = 0, 11 do
				local a, b = k / 12 * pi * 2, (k + 1) / 12 * pi * 2
				tube(m, { { R + V(cos(a) * 1.1, sin(a) * 1.1, s * 2.58), 0.12, BLUE }, { R + V(cos(b) * 1.1, sin(b) * 1.1, s * 2.58), 0.12, BLUE } }, 4)
				if k % 2 == 0 then
					tube(m, { { R + V(cos(a) * 1.5, sin(a) * 1.5, s * 2.58), 0.12, BLUE }, { R + V(cos(a) * 2, sin(a) * 2, s * 2.58), 0.04, BLUE } }, 4)
				end
			end
		end
		for k = 0, 15 do
			local a, b = k / 16 * pi * 2, (k + 0.5) / 16 * pi * 2
			tube(m, { { R + V(cos(a) * 2.95, sin(a) * 2.95, 2.1), 0.06, ROPE }, { R + V(cos(b) * 3.2, sin(b) * 3.2, 0), 0.06, ROPE }, { R + V(cos(a) * 2.95, sin(a) * 2.95, -2.1), 0.06, ROPE } }, 3)
		end
		return m
	end

	Y.weaponrack = function()
		local m = new(true)
		for s = -1, 1, 2 do
			pole(m, V(s * 4.7, -0.9, 1.3), V(s * 4.6, 6.2, -0.2), 0.3, 0.24, s + 40, nil, 6)
			pole(m, V(s * 4.7, -0.9, -1.5), V(s * 4.6, 6.2, 0.25), 0.3, 0.24, s + 44, nil, 6)
			wound(m, V(s * 4.6, 5.5, 0), V(0, 1, 0), 0.42, 3)
		end
		pole(m, V(-5.4, 5.4, 0), V(5.4, 5.4, 0), 0.24, 0.22, 48, nil, 6)
		pole(m, V(-5, 1.6, -0.9), V(5, 1.6, -0.9), 0.2, 0.2, 49, nil, 6)
		-- spears that lean on it
		for k = 0, 4 do
			local x = -3.7 + k * 1.15
			local a, b = V(x, 0, -2.1), V(x + (hash(k, 5) - 0.5) * 0.7, 9.1 + hash(k, 6) * 1.3, 0.75)
			tube(m, { { a, 0.13, DARK }, { b, 0.11, WOOD } }, 5)
			local d = (b - a).Unit
			tube(m, { { b - d * 0.5, 0.17, BLUE }, { b, 0.19, BLUE } }, 5)
			tube(m, { { b, 0.1, STEEL }, { b + d * 0.4, 0.34, STEEL }, { b + d * 1.6, 0.02, WHITE } }, 4, 0.35)
		end
		-- two round shields
		for k, x in { 2.2, 4 } do
			local cf = CFrame.new(x, 2.6 + k * 0.2, -1.5 - k * 0.24) * A(-0.3, 0, 0)
			local rows = { { 0.36, 0.3, STEEL }, { 0.3, 0.5, STEEL }, { 0.24, 0.55, if k == 1 then BLUE else PALE }, { 0.12, 1.3, if k == 1 then DEEP else BLUE }, { 0.05, 1.34, WOOD }, { 0, 1.7, WOOD }, { -0.14, 1.66, IRON } }
			local pts = {}
			for i, q in rows do
				pts[i] = { cf * V(0, 0, -q[1]), q[2], q[3] }
			end
			tube(m, pts, 14)
		end
		return m
	end

	Y.trough = function()
		local m = new(true)
		-- (a trunk split and hollowed)
		local from = #m.tri + 1
		local n = 6
		local shell = {}
		for i = 0, n do
			local x = (i / n - 0.5) * 12
			shell[i] = {}
			for k = 0, 8 do
				local a = pi + k / 8 * pi
				local w = 0.94 + 0.1 * hash(i, k)
				shell[i][k] = add(m, V(x, 2.5 + sin(a) * 1.9 * w, cos(a) * 1.85 * w), mix(WOOD, DARK, 0.2 + 0.4 * hash(i, k, 2)), V(0, sin(a), cos(a)))
			end
			if i > 0 then
				for k = 0, 7 do
					quad(m, shell[i - 1][k], shell[i][k], shell[i][k + 1], shell[i - 1][k + 1])
				end
			end
		end
		outward(m, from, V(0, 2.4, 0))
		for s = -1, 1, 2 do
			box(m, CFrame.new(0, 2.5, s * 1.62), V(12, 0.3, 0.46), CUT)
			box(m, CFrame.new(s * 5.8, 1.9, 0), V(0.5, 1.5, 3.2), mix(CUT, WOOD, 0.4))
			for e = -1, 1, 2 do
				pole(m, V(s * 4, -0.6, e * 1.9), V(s * 4, 1.7, e * 0.7), 0.24, 0.24, s * 2 + e + 60, nil, 5)
			end
		end
		box(m, CFrame.new(0, 2.16, 0), V(11.2, 0.12, 2.9), WATER, mix(WATER, WHITE, 0.2))
		return m
	end
	Y.hay = function()
		local m = new(true)
		ball(m, V(0, 0.2, 0), 16, 8, function(d)
			local r = 1 + 0.12 * hash(math.floor(d.X * 6), math.floor(d.Z * 6), 3) + 0.05 * sin(d.X * 14)
			return V(d.X * 5.4 * r, math.max(-0.4, d.Y * 3.7 * r), d.Z * 3.3 * r), mix(STRAW, mix(DARK, STRAW, 0.4), 0.4 - d.Y * 0.4 + 0.24 * hash(math.floor(d.X * 9), math.floor(d.Z * 9), 5))
		end)
		-- (straws that stick out, and a fork in it)
		for k = 0, 33 do
			local a, h = hash(k, 1) * pi * 2, 0.3 + hash(k, 2) * 2.7
			local r = math.sqrt(math.max(0, 1 - (h / 3.8) ^ 2))
			local p = V(cos(a) * 5.4 * r, h, sin(a) * 3.3 * r)
			local d = V(cos(a + (hash(k, 4) - 0.5) * 2), 0.2 + hash(k, 3) * 0.7, sin(a + (hash(k, 5) - 0.5) * 2))
			tube(m, { { p, 0.07, STRAW }, { p + d * (0.7 + hash(k, 6)), 0.03, mix(STRAW, WHITE, 0.3) } }, 3)
		end
		tube(m, { { V(2.4, 2.2, -1), 0.13, WOOD }, { V(3.6, 7.4, -2.2), 0.12, DARK } }, 5)
		return m
	end
	-- nine studs of a fence: its post at -X, two poles tied to it
	Y.bay = function()
		local m = new(true)
		pole(m, V(-4.5, -1.2, 0), V(-4.5 + 0.1, 4.7, 0.05), 0.46, 0.38, 71)
		for k = 0, 1 do
			local y = 1.75 + k * 1.75
			pole(m, V(-5.1, y + 0.1, -0.44), V(4.9, y - 0.06, -0.4), 0.27, 0.22, 74 + k * 5, nil, 6)
			wound(m, V(-4.5, y, -0.06), V(0, 1, 0), 0.52, 3)
		end
		return m
	end
	Y.campfire = function()
		local m = new(true)
		for k = 0, 10 do
			local a = k / 11 * pi * 2
			local r = 0.9 + 0.35 * hash(k, 3)
			ball(m, V(cos(a) * 4.5, 0.2, sin(a) * 4.5), 7, 4, function(d)
				return d * V(1.35, 1, 1.15) * r * (0.82 + 0.34 * hash(k, math.floor(d.X * 3 + 7), math.floor(d.Z * 3 + d.Y * 2 + 9))), mix(mix(STONE2, STONE1, 0.4 + 0.5 * d.Y), AMBER, math.clamp(-(d.X * cos(a) + d.Z * sin(a)) * 0.24, 0, 0.3))
			end)
		end
		-- (ash, and logs that lean together)
		ball(m, V(0, 0, 0), 12, 4, function(d)
			return V(d.X * 3.6, math.max(0, d.Y) * 0.5, d.Z * 3.6), mix(rgb(70, 64, 70), AMBER, math.max(0, d.Y) * 0.5) -- art: ash
		end)
		for k = 0, 6 do
			local a = k / 7 * pi * 2 + 0.3
			pole(m, V(cos(a) * 2.9, 0.1, sin(a) * 2.9), V(cos(a + 0.3) * 0.3, 3.4 + hash(k, 2) * 0.6, sin(a + 0.3) * 0.3), 0.36, 0.24, 80 + k, mix(DARK, BLACK, 0.3), 6)
		end
		return m
	end
	-- the fire itself: five tongues that lean round each other. It takes the part's own color
	Y.flames = function()
		local m = new(true)
		local GOLD, HOT = rgb(255, 208, 112), rgb(255, 128, 56) -- art: flame
		for k = 0, 5 do
			local a = k / 5 * pi * 2
			local o = if k == 5 then V(0, 0, 0) else V(cos(a) * 1.15, 0, sin(a) * 1.15)
			local h = if k == 5 then 5.8 else 2.9 + 1.5 * hash(k, 8)
			local w = if k == 5 then 1.15 else 0.7
			local lean = V(cos(a + 1.3), 0, sin(a + 1.3)) * 0.55
			local pts = {}
			for i = 0, 6 do
				local u = i / 6
				pts[i + 1] = { o + V(0, 0.7 + h * u, 0) + lean * sin(u * 3.4) * u, w * (0.55 + 1.5 * u) * (1 - u) ^ 1.15 + 0.03, mix(GOLD, HOT, u * 0.9 + (if k == 5 then -0.15 else 0.1)) }
			end
			tube(m, pts, 7)
		end
		return m
	end

	local mats: { [string]: string } = {}
	for k in Y do
		mats[k] = "Wood"
	end
	for _, k in { "lanternlight", "cagelight", "flames" } do
		mats[k] = "Neon"
	end
	mats.hay, mats.campfire = "Fabric", "Slate"
	return Y, mats
end
