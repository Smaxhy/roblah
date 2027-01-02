--!native
--!optimize 2
--[[
	THE SEA (film "volcano"): the calm water and the rock in it, the light that runs through it, the web of
	molten cracks under it, how it boils and bulges, how it bursts, the wave that rolls out of it, the
	waterfalls that run off the mountain, and every splash after that.
		Sea.new(X)     adds X.sea(t), X.splash(p, age, size, hot), X.steam, X.foam, X.jet, X.crack, X.shore(a, sunk)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, floor, sqrt, exp, noise = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.sqrt, math.exp, math.noise
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local Sea = {}

local WHITE = rgb(244, 252, 255)
local AMBER = rgb(255, 150, 52)

function Sea.new(X: any)
	local kit, low, many, Mount, C = X.kit, X.low, X.many, X.MOUNT, X.C
	local H = Mount.H

	-- ═════ THE BED OF THE SEA ═════ pale sand near the rock, falling away into the blue
	local SAND, REEF, DEEP = rgb(226, 214, 170), rgb(70, 150, 150), rgb(8, 52, 92)
	kit:land(function(x: number, z: number)
		local r = sqrt(x * x + z * z)
		local y = -5.2 - 22 * E.io((r - 14) / 210) + 1.3 * noise(x * 0.045, z * 0.045, 2) + 0.6 * noise(x * 0.16, z * 0.16, 5)
		local k = clamp((-y - 5) / 21, 0, 1)
		local c = if k < 0.4 then F.mix(SAND, REEF, k / 0.4) else F.mix(REEF, DEEP, (k - 0.4) / 0.6)
		return y, c, 0, if k < 0.35 then "Sand" elseif k < 0.7 then "Sandstone" else "Slate"
	end, { reach = if low then 768 else 1024, step = 16 })
	-- (beyond it, plates of the same color to the horizon)
	local far = kit:pool({ shape = "block", n = 24, mat = "SmoothPlastic", color = rgb(40, 130, 160), fixed = true, cast = false, shine = 0.5 })
	local farAt = {}
	for i = -2, 2 do
		for j = -2, 2 do
			if i ~= 0 or j ~= 0 then
				table.insert(farAt, CF(i * 1410, -0.9 - 0.12 * max(abs(i), abs(j)), j * 1410))
			end
		end
	end

	-- ═════ THE ROCK ═════
	local perch = kit:pool({ mesh = "perch", like = "column", n = 1, mat = "Basalt", fixed = true, shine = 0.25 })
	local near = kit:pool({ mesh = "pebble", n = 9, mat = "Basalt", color = rgb(66, 70, 78), fixed = true })
	local ROCK = CF(0.3, 0.68, 1.6)
	local stones = {}
	for i = 1, 9 do
		local a = i * 0.72 + 0.4 * hs(i, 1)
		local r = 7.4 + 2.6 * h(i, 2)
		stones[i] = { cf = CF(0.3 + sin(a) * r * 1.12, -0.5 - 0.5 * h(i, 3), 1.6 + cos(a) * r * 0.86) * CFrame.Angles(i, i * 2, i * 3), s = 1.6 + 2 * h(i, 4) }
	end

	local foam = X.pile({ mesh = "foam", n = 540, mat = "SmoothPlastic", cast = false })
	X.foam = foam
	local steam = X.pile({ mesh = "billow2", n = 860, mat = "SmoothPlastic", cast = false })
	X.steam = steam
	local puff = X.pile({ mesh = "billow1", n = 200, mat = "SmoothPlastic", cast = false })
	X.puff = puff
	local jet = X.pile({ mesh = "jet1", n = 190, mat = "SmoothPlastic", cast = false, shine = 0.2 })
	local jet2 = X.pile({ mesh = "jet2", n = 190, mat = "SmoothPlastic", cast = false, shine = 0.2 })
	X.jet = jet
	local drops = X.pile({ mesh = "drop", n = 330, mat = "Glass", cast = false })
	X.drops = drops
	local hoop = X.pile({ mesh = "hoop", n = 16, mat = "Neon", cast = false, fixed = true })
	X.hoop = hoop
	local glint = kit:emitter({ tex = "star", color = rgb(255, 252, 238), size = { { 0, 0.1 }, { 0.5, 0.75 }, { 1, 0.1 } }, clear = { { 0, 0.2 }, { 1, 0.5 } }, life = { 0.25, 0.6 }, speed = { 0, 0.1 }, spread = { 0, 0 }, emission = 1, box = V(130, 0.1, 110) })
	local spray = kit:emitter({ tex = "smoke", color = rgb(232, 244, 250), size = { { 0, 26 }, { 0.4, 60 }, { 1, 90 } }, clear = { { 0, 0.62 }, { 0.3, 0.66 }, { 1, 1 } }, life = { 1.1, 2 }, speed = { 40, 160 }, spread = { 60, 60 }, accel = V(0, -60, 0), spin = { -40, 40 }, box = V(280, 40, 160) })
	local rain = kit:emitter({ tex = "glow", color = rgb(226, 244, 255), size = { { 0, 0.5 }, { 1, 0.25 } }, clear = { { 0, 0.3 }, { 1, 0.6 } }, life = { 0.5, 0.9 }, speed = { 30, 60 }, spread = { 14, 14 }, squash = 1.4, box = V(70, 1, 60) })
	local simmer = kit:emitter({ tex = "smoke", colors = { rgb(255, 214, 170), rgb(240, 244, 246) }, size = { { 0, 9 }, { 0.5, 24 }, { 1, 38 } }, clear = { { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }, life = { 1, 1.9 }, speed = { 18, 44 }, spread = { 14, 14 }, spin = { -30, 30 }, box = V(300, 2, 260) })

	-- ═════ THE WEB OF CRACKS ═════ from the palm to where the mountain will stand, and all round that
	local web = {}
	local PALM = X.PALM
	local function when(p: Vector3): number
		local d = V(p.X - PALM.X, 0, p.Z - PALM.Z).Magnitude
		return 2.08 + 1.5 * (d / 620) ^ 0.72
	end
	local function deep(x: number, z: number): Vector3
		local r = sqrt(x * x + z * z)
		return V(x, -2.4 - 12 * E.io((r - 4) / 240), z)
	end
	local function edge(p: Vector3, q: Vector3, w: number, main: boolean)
		local d = (q - p).Magnitude
		if d < 1 then
			return
		end
		table.insert(web, { p = p, d = (q - p).Unit, len = d, w = w, main = main, t0 = when(p), dur = 0.05 + d / 420, id = #web + 1, q = q })
	end
	for k = -1, 1 do
		local p = deep(PALM.X, PALM.Z)
		for i = 1, 20 do
			local s = i / 20
			local q = deep(PALM.X + k * 62 * sin(s * pi) + 16 * hs(i, k + 4) * min(1, i / 4) + (C.X - PALM.X) * s, PALM.Z + (C.Z - PALM.Z) * s + 6 * hs(i, k + 9))
			edge(p, q, 0.6 + 8.4 * min(1, i / 7), true)
			if not low and i > 2 then
				local side = V((if h(i, k + 20) > 0.5 then 1 else -1) * (24 + 30 * h(i, k + 21)), 0, -10 - 24 * h(i, k + 22))
				edge(q, deep(q.X + side.X, q.Z + side.Z), 4.4, false)
			end
			p = q
		end
	end
	local spokes, rings = if low then 9 else 13, 8
	local node = {}
	for i = 1, spokes do
		node[i] = { [0] = deep(C.X + 6 * hs(i, 1), C.Z + 6 * hs(i, 2)) }
		for j = 1, rings do
			local a = (i - 0.5 + 0.5 * hs(i, j + 30)) / spokes * 2 * pi
			local r = 44 * j * (1 + 0.22 * hs(i, j + 50))
			node[i][j] = deep(C.X + sin(a) * r * 1.15, C.Z + cos(a) * r)
			edge(node[i][j - 1], node[i][j], 12 - 0.8 * j, j < 7)
		end
	end
	for i = 1, spokes do
		for j = 1, rings do
			if h(i, j + 70) < 0.82 then
				edge(node[i][j], node[i % spokes + 1][if h(i, j + 90) > 0.5 then j else max(1, j - 1)], 6, false)
			end
		end
	end
	-- (where they meet it is wide open: pools of it)
	local pools = {}
	for i = 1, spokes do
		for j = 1, rings - 1 do
			local p = node[i][j]
			table.insert(pools, { p = p + V(0, -2.5, 0), s = (30 + 34 * h(i, j + 110)) * (1.1 - 0.06 * j), t0 = when(p) + 0.1, a = h(i, j + 120) * 6, id = i * 20 + j })
		end
	end
	local molten = X.pile({ mesh = "lavaLump", n = #pools + 1, mat = "Neon", cast = false, fixed = true })
	-- (the same lines of light run down the mountain later: Fire)
	local cracks = { X.pile({ mesh = "crack1", n = 250, mat = "Neon", cast = false, fixed = true }), X.pile({ mesh = "crack2", n = 250, mat = "Neon", cast = false, fixed = true }) }
	function X.crack(id: number, p: Vector3, d: Vector3, len: number, w: number, out: Vector3, c: Color3, clear: number)
		cracks[id % 2 + 1].add(F.along(p, d, out), V(w, len, w), c, clear)
	end
	-- (what of it comes through the water: soft light on the surface)
	local soft = {}
	for i = 1, if low then 22 else 60 do
		soft[i] = kit:beam({ emission = 0.75, fade = 0.12 })
	end
	local HEAT = { rgb(255, 252, 226), rgb(255, 214, 110), rgb(255, 150, 40), rgb(238, 74, 18) }
	X.HEAT = HEAT
	local function lines(t: number)
		if t < 2.05 or t > 5.7 then
			if X.lined then
				X.lined = false
				for _, b in soft do
					b:off()
				end
			end
			return
		end
		X.lined = true
		local bright = F.at({ { 2, 0.55 }, { 3.4, 0.7 }, { 4.6, 1 }, { 5, 1.25 }, { 5.7, 0 } })(t)
		local gone = E.io(F.span(5.05, 5.6, t))
		local up = V(0, 1, 0)
		local b = 0
		for _, l in web do
			local s = (t - l.t0) / l.dur
			if s <= 0 then
				continue
			end
			s = min(1, s)
			local hot = F.hit(t - l.t0, 0.28)
			local beat = 0.5 + 0.5 * sin(t * 6.5 - l.t0 * 9 + l.id * 0.7)
			local w = l.w * (0.5 + 0.35 * bright + 0.8 * hot + 0.2 * beat * bright) * (1 - gone)
			-- (it rises towards the surface as it swells)
			local p = l.p + V(0, 1.5 * bright, 0)
			X.crack(l.id, p, l.d, l.len * s * 1.03, w, up, F.ramp(HEAT, clamp(0.72 - 0.34 * bright - 0.5 * hot - 0.12 * beat, 0, 1)), gone * 0.8)
			if l.main and b < #soft then
				b += 1
				local e = p + l.d * l.len * s
				local k = min(1, 0.12 * bright + 0.22 * hot + 0.04 * beat) * (1 - gone)
				soft[b]:set(V(p.X, 0.35, p.Z), V(e.X, 0.35, e.Z), V(l.d.X, 0, l.d.Z) * l.len * 0.33, V(l.d.X, 0, l.d.Z) * l.len * 0.33, l.w * 3.6 * (0.6 + bright), l.w * 3.6 * (0.6 + bright), F.mix(AMBER, HEAT[2], 0.4 * hot + 0.25 * bright), 1 - 0.75 * k)
			end
		end
		for i = b + 1, #soft do
			soft[i]:off()
		end
		for _, q in pools do
			local s = E.out(F.span(q.t0, q.t0 + 1.6, t)) * (1 - gone)
			if s > 0.03 then
				local k = clamp(0.95 - 0.5 * bright * F.span(q.t0, q.t0 + 1.2, t) - 0.08 * sin(t * 5 + q.id), 0, 1)
				molten.add(CF(q.p + V(0, 1.5 * bright, 0)) * CFrame.Angles(-pi / 2, 0, q.a), V(q.s * 1.3, q.s, q.s * 0.3) * s, F.ramp(HEAT, k), 0)
			end
		end
	end

	-- ═════ BOILING ═════
	local bubble = X.pile({ mesh = "bubble", n = 190, mat = "Glass", cast = false, shine = 0.4 })
	local function boil(t: number)
		local k = E.io(F.span(2.9, 4.6, t)) * (1 - F.span(5.0, 5.15, t))
		simmer.at = CF(C + V(0, 4, 90))
		simmer.rate = if t < 5 then 60 * E.into(F.span(3.2, 4.8, t)) else 0
		if k <= 0 then
			return
		end
		for i = 1, many(190) do
			local life = 0.45 + 0.5 * h(i, 1)
			local n = floor((t + h(i, 2) * life) / life)
			local s = (t + h(i, 2) * life) / life - n
			local id = i * 31 + n
			-- (more and larger ones towards the middle; the first ones near the Hunter are small)
			local r = 330 * h(id, 3) ^ 0.7
			local a = h(id, 4) * 2 * pi
			local p = C + V(sin(a) * r * 1.2, 0, cos(a) * r)
			if i % 4 == 0 then
				p = V(70 * hs(id, 5), 0, -20 - 220 * h(id, 6))
			end
			if h(id, 7) > k then
				continue
			end
			local size = (5 + 21 * h(id, 8) * (1 - r / 420)) * (if i % 4 == 0 then 0.35 else 1) * E.out(s * 1.4)
			local rise = X.bulge and X.bulge((p - C).Magnitude, t) or 0
			bubble.add(CF(p + V(0, rise - 0.6, 0)) * CFrame.Angles(0, id, 0), V(size, size * (0.9 + 0.5 * k), size), F.mix(rgb(190, 238, 240), rgb(255, 190, 104), X.amber * 0.85), 0.12 + 0.5 * E.into(s))
			if s > 0.8 then
				local w = (s - 0.8) / 0.2
				foam.add(CF(p + V(0, rise + 0.3, 0)) * CFrame.Angles(0, id, 0), V(size * (1.4 + w), 1, size * (1.4 + w)), F.mix(WHITE, rgb(255, 214, 160), X.amber * 0.7), 0.15 + 0.6 * w)
			end
		end
		-- foam torn up between them
		for i = 1, many(110) do
			local r = 40 + 300 * h(i, 11)
			local a = h(i, 12) * 2 * pi + t * 0.12
			if h(i, 13) < k then
				local s = 16 + 26 * h(i, 14)
				local rise = X.bulge and X.bulge(r, t) or 0
				foam.add(CF(C + V(sin(a) * r * 1.2, 0.35 + rise, cos(a) * r)) * CFrame.Angles(0, i + t * 0.5, 0), V(s * 1.6, 1, s), F.mix(WHITE, rgb(255, 196, 120), X.amber * 0.8), 0.35)
			end
		end
		-- columns of steam
		for i = 1, if low then 7 else 15 do
			local t0 = 3.3 + 1.3 * h(i, 21)
			local r = 60 + 230 * h(i, 22)
			local a = h(i, 23) * 2 * pi
			local p = C + V(sin(a) * r * 1.25, 0, cos(a) * r)
			for j = 1, if low then 5 else 9 do
				local life = 1.7
				local s = ((t - t0) / life + j / 9) % 1
				local b = t - s * life
				if t < t0 or b < t0 then
					continue
				end
				local size = (12 + 40 * s) * (0.7 + 0.6 * h(i * 9, j))
				steam.add(CF(p + V(9 * hs(i * 9, j + 3) * (1 + s * 2), 6 + 150 * s, 9 * hs(i * 9, j + 6) + 22 * s)) * CFrame.Angles(s * 2 + j, i, s), V(size, size * 1.15, size), F.mix(rgb(244, 246, 248), rgb(255, 170, 96), 0.75 * (1 - s) ^ 2), 0.16 + 0.84 * E.into(s))
			end
		end
	end

	-- ═════ THE BULGE ═════ a hill of glowing water, before it bursts
	local DU, DV = if low then 22 else 40, if low then 9 else 14
	local dome = { v = {}, t = {}, c = {} }
	local domeAt = {}
	for i = 0, DU do
		for j = 0, DV do
			local a, r = (i / DU - 0.5) * 2 * pi * 0.72, (j / DV) ^ 0.85
			table.insert(domeAt, { a = a, s = sin(a), c = cos(a), r = r, id = i * 40 + j })
			table.insert(dome.v, V(0, 0, 0))
			local streak = 0.88 + 0.2 * noise(a * 6, r * 5, 3) + 0.1 * hs(i, j)
			table.insert(dome.c, F.times(F.ramp({ rgb(255, 226, 140), rgb(255, 172, 58), rgb(250, 122, 26), rgb(226, 98, 22), rgb(214, 94, 24) }, r ^ 1.2), streak))
		end
	end
	local function grid(m: any, nu: number, nv: number)
		local function id(i: number, j: number): number
			return i * (nv + 1) + j + 1
		end
		for i = 0, nu - 1 do
			for j = 0, nv - 1 do
				for _, q in { id(i, j), id(i, j + 1), id(i + 1, j + 1), id(i, j), id(i + 1, j + 1), id(i + 1, j) } do
					table.insert(m.t, q)
				end
			end
		end
	end
	X.grid = grid
	grid(dome, DU, DV)
	local hill = kit:live("dome", dome, { mat = "Glass", shine = 0.35, grid = { DU + 1, DV + 1 }, box = V(760, 300, 760) })
	local BR = 330
	function X.bulge(r: number, t: number): number
		local k = (r / BR) ^ 2
		if k >= 1 or t < 3.4 or t > 5.2 then
			return 0
		end
		local up = 104 * E.into3(F.span(3.5, 5.0, t)) + 16 * E.io(F.span(3.4, 4.4, t))
		return up * (1 - k) ^ 1.6 + (if t > 5 then 900 * (t - 5) * (1 - k) ^ 4 else 0)
	end
	local pts = table.create(#domeAt, V(0, 0, 0))
	local function swell(t: number)
		if t < 3.4 or t > 5.22 then
			hill:off()
			return
		end
		local rough = 17 * E.io(F.span(3.4, 4.7, t))
		for i, q in domeAt do
			local r = q.r * BR
			local y = X.bulge(r, t) + rough * (1 - q.r) * (noise(q.s * r * 0.026, q.c * r * 0.026, t * 2.4) + 0.5 * noise(q.s * r * 0.07, q.c * r * 0.07, t * 4)) - 3 * q.r ^ 6
			pts[i] = V(q.s * r * 1.15, y, q.c * r)
		end
		hill:set(CF(C), pts, F.mix(rgb(150, 214, 210), rgb(255, 255, 255), X.amber), 0.04 + 0.9 * F.span(5.06, 5.2, t))
	end

	-- ═════ IT BURSTS ═════
	local G = 430
	local JET = {}
	for k, ring in { { n = 4, r = 26, high = 720, w = 330, d = 0 }, { n = 8, r = 90, high = 560, w = 270, d = 0.04 }, { n = 13, r = 170, high = 370, w = 210, d = 0.11 }, { n = 18, r = 255, high = 210, w = 160, d = 0.22 } } do
		for i = 1, ring.n do
			local a = (i + 0.4 * hs(i, k)) / ring.n * 2 * pi
			local up = ring.high * (0.72 + 0.5 * h(i, k + 5))
			table.insert(JET, { a = a, r = ring.r * (1 + 0.16 * hs(i, k + 9)), v = sqrt(2 * G * up), w = ring.w * (0.75 + 0.5 * h(i, k + 12)), d = ring.d + 0.08 * h(i, k + 15), tilt = 0.05 + ring.r * 0.0016, id = #JET + 1, k = k })
		end
	end
	local function burst(t: number)
		spray.at = CF(C + V(0, 50, 60))
		spray.rate = 90 * F.bump(5.0, 5.12, 6.2, 7.2, t)
		rain.at = CF(0, 46, -34) * CFrame.Angles(pi, 0, 0)
		rain.rate = 170 * F.bump(5.7, 6.0, 7.0, 7.7, t)
		local a0 = t - 5.0
		if a0 < 0 or a0 > 3 then
			return
		end
		local glow = F.hit(a0, 0.32)
		for _, j in JET do
			local a = a0 - j.d
			if a <= 0 then
				continue
			end
			local tip = j.v * a - G * 0.5 * a * a
			local top = j.v * j.v / (2 * G)
			local apex = j.v / G
			-- (what stands before the mountain comes down first, or nobody would see it rise)
			local front = cos(j.a) > -0.25
			local clear = if front then clamp((a - 0.42) / 0.5, 0, 1) else clamp((a - apex * 0.95) / (apex * 0.7), 0, 1)
			if clear >= 1 then
				continue
			end
			local out = V(sin(j.a), 0, cos(j.a))
			local lean = j.tilt * (0.5 + 0.8 * a)
			local w = j.w * (0.55 + 0.55 * E.out(a / 1.2))
			local high = max(12, tip * 1.04 + 8)
			local base = C + out * (j.r + 24 * a) + V(0, -8, 0)
			local cf = CF(base) * CFrame.fromMatrix(V(0, 0, 0), out:Cross(V(0, 1, 0)) * -1, V(0, 1, 0)) * CFrame.Angles(lean, 0, 0) * CFrame.Angles(0, j.id * 1.7, 0)
			local c = F.mix(F.mix(rgb(178, 222, 232), WHITE, 0.35 + 0.3 * h(j.id, 3)), rgb(255, 176, 90), glow * 0.8)
			;(if j.id % 2 == 0 then jet else jet2).add(cf, V(w * 0.85, high, w * 0.85), c, clamp(0.1 + 0.95 * clear + 0.7 * F.span(0.25, 0.8, a), 0, 1))
			-- the body of it: white water, lump over lump, wide at the foot, torn at the top
			local lumps = if j.k <= 2 then (if low then 5 else 13) else (if low then 3 else 6)
			for q = 1, lumps do
				local f = (q - 0.6) / lumps
				local z = w * (0.42 - 0.13 * f) * (0.65 + 0.65 * h(j.id * 3, q))
				local y = high * f * 0.95
				local p = base + out * (y * lean) + V(hs(j.id * 5, q) * w * 0.2, y, hs(j.id * 5, q + 19) * w * 0.2)
				if y > z * 0.2 then
					steam.add(CF(p) * CFrame.Angles(0.3 * hs(q, j.id), a * 1.6 * (if q % 2 == 0 then 1 else -1) + q * 2 + j.id, 0.3 * hs(j.id, q)), V(z, z * clamp(high / lumps / z * 1.5, 0.85, 1.35), z), F.mix(F.mix(rgb(206, 232, 240), WHITE, 0.25 + 0.75 * f), rgb(255, 168, 84), glow * (1 - f) * 0.9), clamp(clear ^ 1.3, 0, 1))
				end
			end
			-- the crown comes apart in spray
			for q = 1, if low then 2 else 5 do
				local b = max(0, a - 0.07 * q)
				local y = j.v * b - G * 0.5 * b * b
				local side = V(hs(j.id, q), 0, hs(j.id, q + 9)) * w * 0.4 * (0.6 + a)
				local p = base + out * (y * lean) + V(0, y * 0.97, 0) + side
				local s = (22 + 46 * E.out(a / 1.6)) * (0.6 + 0.7 * h(j.id, q + 20)) * (j.w / 120)
				steam.add(CF(p) * CFrame.Angles(a * 1.4 + q, j.id, a), V(s * 1.1, s, s), F.mix(WHITE, rgb(255, 190, 120), glow * 0.7), clamp(0.12 + 0.88 * (a / (apex * 1.75)) ^ 2.2 + clear, 0, 1))
			end
		end
		for i = 1, many(230) do
			local a = a0 - 0.25 * h(i, 1)
			if a <= 0 then
				continue
			end
			local w = h(i, 2) * 2 * pi
			local v = 330 + 420 * h(i, 3)
			local o = 60 + 170 * h(i, 4)
			local function at(b: number): Vector3
				return C + V(sin(w) * (30 + o * b), v * b - G * 0.5 * b * b, cos(w) * (30 + o * b))
			end
			local p = at(a)
			if p.Y < 0 then
				continue
			end
			local s = 3 + 6 * h(i, 5)
			drops.add(F.along(p, p - at(a - 0.02), V(0.2, 0.1, 1)), V(s, s * 2.1, s), WHITE, 0.15)
		end
		-- white water where it was torn open
		for i = 1, many(120) do
			local r = (30 + 330 * h(i, 31) ^ 0.7) * (0.5 + 0.5 * E.out(a0 / 0.8))
			local w = h(i, 32) * 2 * pi
			local s = 30 + 46 * h(i, 33)
			foam.add(CF(C + V(sin(w) * r * 1.2, 0.5, cos(w) * r)) * CFrame.Angles(0, i, 0), V(s * 1.5, 1.5, s), WHITE, 0.08 + 0.9 * E.into(F.span(6.4, 7.9, t)))
		end
	end

	-- ═════ THE WAVE THAT ROLLS OUT ═════ taller than a house; it splits at the Hunter's rock
	local WU, WV = if low then 34 else 66, if low then 9 else 13
	local PROFILE = { { -2.3, 0 }, { -1.5, 0.12 }, { -0.95, 0.38 }, { -0.5, 0.74 }, { -0.14, 0.98 }, { 0.14, 1 }, { 0.36, 0.8 }, { 0.3, 0.5 }, { 0.26, 0.22 }, { 0.5, -0.04 } }
	local wall = { v = {}, t = {}, c = {} }
	local wallAt = {}
	local AMAX = 1.02
	for i = 0, WU do
		local u = i / WU * 2 - 1
		local a = AMAX * (0.1 * u + 0.9 * u * u * u)
		for j = 0, WV do
			local x = j / WV * (#PROFILE - 1)
			local n = min(#PROFILE - 2, floor(x))
			local k = E.io(x - n)
			local p, q = PROFILE[n + 1], PROFILE[n + 2]
			table.insert(wallAt, { a = a, s = sin(a), c = cos(a), x = F.lerp(p[1], q[1], k), y = F.lerp(p[2], q[2], k), id = i, fall = 1 - E.io((abs(u) - 0.72) / 0.28) })
			table.insert(wall.v, V(0, 0, 0))
			local c = F.ramp({ rgb(14, 70, 104), rgb(18, 92, 122), rgb(34, 134, 154), rgb(120, 206, 212), rgb(250, 255, 255), rgb(236, 252, 255), rgb(70, 178, 190), rgb(22, 112, 138), rgb(10, 62, 92) }, j / WV)
			table.insert(wall.c, F.mix(F.times(c, 0.86 + 0.24 * noise(i * 0.9, j * 0.3, 4) + 0.12 * h(i, 3)), rgb(232, 250, 252), 0.75 * E.io((0.5 + noise(i * 1.7, j * 0.23, 8) - 0.52) / 0.2) * (if j > WV * 0.45 then 1 else 0.4)))
		end
	end
	grid(wall, WU, WV)
	local roller = kit:live("ring", wall, { mat = "Glass", shine = 0.3, grid = { WU + 1, WV + 1 }, box = V(1500, 160, 1500) })
	local wpts = table.create(#wallAt, V(0, 0, 0))
	local ringR = F.at({ { 5.15, 150 }, { 5.6, 246 }, { 6.2, 394 }, { 6.9, 566 }, { 7.5, 716 }, { 8.0, 840 } })
	local ringH = F.at({ { 5.15, 6 }, { 5.6, 52 }, { 6.2, 47 }, { 6.9, 34 }, { 7.4, 20 }, { 7.95, 0.5 } })
	-- (how wide the way is that it leaves round the rock)
	local function gap(x: number, z: number): (number, number)
		local k = E.io((z + 58) / 44)
		if k <= 0 then
			return 1, 0
		end
		-- (wide enough for him too: the sea parts on him, and the Hunter stands in his lee)
		local w = 18 + 0.34 * max(0, z + 6)
		local d = abs(x - 5.5) / w
		return 1 - k * exp(-(d ^ 4)), k * exp(-((d - 1.45) / 0.42) ^ 2)
	end
	local function ring(t: number)
		if t < 5.15 or t > 7.95 then
			roller:off()
			return
		end
		local R, up = ringR(t), ringH(t)
		local thick = up * 1.25 + 8
		for i, q in wallAt do
			local r = R + q.x * thick
			local x, z = q.s * r, q.c * r
			local open, lip = gap(x, C.Z + z)
			local y = up * q.y * q.fall * (1 + 0.42 * noise(q.a * 6, t * 0.7, 1) + 0.26 * noise(q.a * 23, t * 1.6, 5))
			wpts[i] = V(x, (y + up * 0.3 * lip * q.y) * open - 1.4 * (1 - open) - 0.3, z)
		end
		roller:set(CF(C), wpts, F.mix(rgb(255, 255, 255), rgb(150, 176, 206), X.storm * 0.6), 0.03 + 0.6 * F.span(7.6, 7.95, t))
		-- its crest blows off, foam runs behind it
		local n = many(96)
		for i = 1, n do
			local u = (i / n) * 2 - 1 + 0.02 * hs(i, 1)
			local a = AMAX * (0.25 * u + 0.75 * u * u * u)
			local back = h(i, 2)
			local r = R + (0.1 - back * 0.9) * thick
			local p = C + V(sin(a) * r, 0, cos(a) * r)
			local open = gap(p.X, p.Z)
			local s = (7 + 13 * h(i, 3)) * (up / 40) * (0.6 + back)
			if open > 0.6 then
				puff.add(CF(p + V(0, up * (1.0 - 0.55 * back) + 3 * sin(t * 9 + i), 0)) * CFrame.Angles(t * 2 + i, i, t), V(s * 1.5, s, s) * (0.4 + 0.6 * (1 - E.io((abs(u) - 0.7) / 0.3))), F.mix(WHITE, rgb(196, 212, 232), X.storm * 0.5), 0.05 + 0.5 * back)
			end
			local s2 = 20 + 26 * h(i, 5)
			local w = R - 30 - 130 * h(i, 6)
			-- (small and thin where the camera is near)
			local f = C + V(sin(a) * w, 0.45, cos(a) * w)
			local near2 = 1 - E.io((V(f.X, 0, f.Z).Magnitude - 34) / 90)
			s2 *= 1 - 0.8 * near2
			foam.add(CF(f) * CFrame.Angles(0, i, 0), V(s2 * 1.6, 1, s2), F.mix(WHITE, rgb(170, 192, 214), X.storm * 0.5), min(0.94, 0.3 + 0.5 * h(i, 6) + 0.3 * near2))
		end
		-- where it breaks on the rock: two walls of spray, one at each side
		local b = t - 6.78
		if b > 0 and b < 1.0 then
			for i = 1, many(60) do
				local side = if i % 2 == 0 then 1 else -1
				local late = 0.35 * h(i, 11)
				local a = b - late
				if a <= 0 then
					continue
				end
				local v = 22 + 30 * h(i, 12)
				local z = -9 + 60 * (late + a * 0.7) * 1.4
				local p = V(5.5 + side * (17 + 0.3 * max(0, z) + 13 * a + 4 * h(i, 13)), v * a - 34 * a * a + 1, z)
				if p.Y > -1 then
					local s = (2.6 + 7 * E.out(a / 0.6)) * (0.6 + 0.6 * h(i, 14))
					puff.add(CF(p) * CFrame.Angles(a * 4 + i, i, a * 3), V(s * 1.2, s, s), WHITE, clamp(0.12 + (a / 0.75) ^ 2 * 0.88, 0, 1))
				end
			end
		end
	end

	-- ═════ WHERE THE MOUNTAIN MEETS THE SEA ═════ (heights kept in a table: asked for every frame)
	local SLICE, DR = 40, 11
	local side = {}
	for i = 0, SLICE do
		side[i] = {}
		for j = 0, 38 do
			side[i][j] = Mount.up((i / SLICE - 0.5) * 3.6, Mount.RIM + j * DR)
		end
	end
	function X.shore(a: number, sunk: number): number
		local col = side[clamp(floor((a / 3.6 + 0.5) * SLICE + 0.5), 0, SLICE)]
		for j = 38, 1, -1 do
			if col[j] + sunk > 0 then
				return Mount.RIM + (j + 0.6) * DR
			end
		end
		return 0
	end

	-- ═════ WATER RUNS OFF IT ═════
	local strand = X.pile({ mesh = "strand", n = 250, mat = "SmoothPlastic", cast = false, shine = 0.2 })
	local falls = {}
	for i, deg in { -74, -52, -36, -21, -7, 6, 17, 31, 47, 68 } do
		if not low or i % 2 == 0 then
			table.insert(falls, { path = Mount.path(math.rad(deg), Mount.RIM + 6 + 30 * h(i, 1), Mount.SHORE + 60), w = 15 + 15 * h(i, 2), id = i, a = math.rad(deg) })
		end
	end
	local function pour(t: number)
		local k = F.bump(5.12, 5.5, 7.1, 8.3, t)
		if k <= 0 then
			return
		end
		local sunk = X.sunk(t)
		local tint = F.mix(WHITE, rgb(160, 184, 214), X.storm * 0.55)
		for _, f in falls do
			local L = f.path.len
			local n = if low then 9 else 22
			local foot = nil
			for j = 1, n do
				local s = ((j + 0.4 * h(f.id, j)) / n * L + t * 150) % L
				local p, d, out = Mount.along(f.path, s)
				local y = p.Y + sunk
				if y < -14 then
					continue
				end
				local w = f.w * (0.7 + 0.5 * h(f.id * 7, j)) * k * (0.6 + 0.7 * s / L)
				strand.add(F.along(p + V(0, sunk, 0) + out * 2.5, d, out), V(w, 48 + 26 * h(f.id, j + 30), w * 0.5), tint, 0.1 + 0.6 * (1 - k))
			end
			-- it hits the sea in a white cloud
			local r = X.shore(f.a, sunk)
			if r > 0 then
				foot = C + V(sin(f.a) * (r + 6), 0, cos(f.a) * (r + 6))
				for j = 1, if low then 2 else 5 do
					local s = (t * 1.5 + j / 5 + h(f.id, j)) % 1
					local size = (12 + 28 * s) * k
					steam.add(CF(foot + V(16 * hs(f.id, j) * (0.5 + s), 3 + 26 * s, 18 * s)) * CFrame.Angles(s * 2 + j, f.id, s), V(size * 1.2, size * 0.9, size), tint, 0.16 + 0.84 * E.into(s))
				end
			end
		end
		-- the whole foot of it stands in white water
		for i = 1, many(64) do
			local a = (i / many(64) - 0.5) * 3.3 + 0.03 * hs(i, 1)
			local r = X.shore(a, sunk)
			if r > 0 then
				local s = (22 + 20 * h(i, 2)) * (0.6 + 0.4 * sin(t * 5 + i)) * k
				foam.add(CF(C + V(sin(a) * (r + 5), 0.6, cos(a) * (r + 5))) * CFrame.Angles(0, a, 0), V(s * 1.6, 2, s), tint, 0.12)
				if i % 2 == 0 then
					local q = (t * 1.7 + h(i, 5)) % 1
					local z = (9 + 20 * q) * k
					puff.add(CF(C + V(sin(a) * (r + 8 + 10 * q), 2 + 20 * q - 12 * q * q, cos(a) * (r + 8 + 10 * q))) * CFrame.Angles(q * 3, i, q), V(z * 1.3, z, z), tint, 0.18 + 0.82 * E.into(q))
				end
			end
		end
	end

	-- ═════ A SPLASH ═════ anything heavy that falls into the sea (hot: it burns, and the water boils away)
	local mist = kit:emitter({ tex = "smoke", colors = { rgb(255, 214, 176), rgb(232, 236, 244), rgb(206, 214, 230) }, size = { { 0, 9 }, { 0.4, 30 }, { 1, 46 } }, clear = { { 0, 0.35 }, { 0.4, 0.62 }, { 1, 1 } }, life = { 0.8, 1.5 }, speed = { 16, 62 }, spread = { 24, 24 }, spin = { -50, 50 }, drag = 1.4, box = V(8, 1, 8) })
	mist.rate = 0
	-- (what boils off a burning rock: brown and lit from below, never white in all that red)
	local scald = kit:emitter({ tex = "smoke", colors = { rgb(255, 168, 92), rgb(176, 112, 92), rgb(112, 84, 90) }, size = { { 0, 9 }, { 0.4, 30 }, { 1, 50 } }, clear = { { 0, 0.5 }, { 0.4, 0.72 }, { 1, 1 } }, life = { 0.8, 1.4 }, speed = { 16, 62 }, spread = { 24, 24 }, spin = { -50, 50 }, accel = V(0, -8, 0), box = V(20, 1, 20) })
	scald.rate = 0
	local burstAt = {}
	function X.splash(p: Vector3, a: number, s: number, hot: number, id: number)
		if a < 0 or a > 2.1 then
			return
		end
		local up = s * 3.6 * sin(pi * min(1, (a + 0.06) / 1.35)) ^ 0.75
		local near2 = p.Magnitude < 90
		-- (what stands before the mountain clears away before its side breaks: 11.5 belongs to that)
		local veil = if abs(p.X) < 270 and p.Z < -40 then E.io(F.span(11.05, 11.45, X.t)) else 0
		if a < 0.12 and X.t > (burstAt[id] or -1) + 1 then
			burstAt[id] = X.t
			local e = if hot > 0.5 then scald else mist
			e.def.box = V(s * 0.8, 1, s * 0.8)
			e.at = CF(p + V(0, 2, 0))
			-- (before the mountain it stays thin once its side gives way: that is what one must see)
			local open = X.t > 11.0 and abs(p.X) < 260
			e:burst(if low then 4 elseif open then 3 elseif near2 then 7 else 12)
		end
		if a < 1.29 then
			local c = F.mix(F.mix(rgb(206, 234, 242), rgb(170, 190, 216), X.storm * 0.5), rgb(255, 170, 90), hot * 0.75 * F.hit(a, 0.35))
			-- fingers of water at first, then only the white column
			local thin = E.io(F.span(0.18, 0.62, a))
			if thin < 1 then
				local w = s * (0.75 + 0.8 * E.out(a / 0.9))
				;(if id % 2 == 0 then jet else jet2).add(CF(p + V(0, -1, 0)) * CFrame.Angles(0, id, 0), V(w, up * 0.9, w), c, 0.08 + 0.92 * thin)
			end
			local n = if low then 3 else 6
			for i = 1, n do
				local f = (i - 0.5) / n
				local z = s * (0.66 - 0.36 * f) * (0.75 + 0.5 * h(id, i + 60)) * (0.8 + 0.7 * E.out(a / 0.9))
				if up * f > z * 0.15 then
					steam.add(CF(p + V(0.14 * s * hs(id, i + 50), up * f * 0.95, 0.14 * s * hs(id, i + 54))) * CFrame.Angles(0.3 * hs(id, i + 2), a * 3 + i * 2 + id, 0.3 * hs(id, i)), V(z, clamp(up / n * 1.6, z * 0.9, z * 1.5), z), F.mix(F.mix(F.mix(rgb(196, 226, 236), WHITE, f), rgb(178, 192, 216), X.storm * 0.35), rgb(255, 160, 80), hot * 0.8 * F.hit(a, 0.4)), min(1, clamp(E.into(F.span(0.55, 1.29, a)), 0, 1) + veil))
				end
			end
			-- drops thrown out of it in arcs
			for i = 1, if low then 3 else 9 do
				local w2 = i / 9 * 2 * pi + id
				local v, o = s * (2.6 + 2.4 * h(id, i + 70)), s * (0.5 + 0.9 * h(id, i + 80))
				local y = v * a - s * 3.6 * a * a
				if y > 0 then
					local z = s * 0.075 * (0.6 + 0.8 * h(id, i + 90))
					drops.add(CF(p + V(sin(w2) * o * a, y, cos(w2) * o * a)), V(z, z * 1.7, z), WHITE, 0.1)
				end
			end
		end
		for i = 1, if low then 3 else 7 do
			local v = 1 + 0.8 * h(id, i + 3)
			local w2 = i / 7 * 2 * pi + id * 1.3
			local size = s * (0.45 + 0.95 * E.out(a / 1.3)) * (0.6 + 0.5 * h(id, i + 13))
			local y = s * 2.2 * v * (1 - exp(-1.9 * a)) * (0.35 + 0.8 * h(id, i + 23))
			steam.add(CF(p + V(sin(w2) * s * 0.7 * E.out(a), y, cos(w2) * s * 0.7 * E.out(a))) * CFrame.Angles(a + i, id, a * 0.7), V(size * 1.15, size, size), F.mix(F.mix(WHITE, rgb(178, 192, 216), X.storm * 0.45), rgb(255, 150, 70), hot * 0.7 * F.hit(a, 0.4)), min(1, clamp(0.12 + 0.88 * (a / 2.1) ^ 1.7, 0, 1) + veil))
		end
		for i = 1, if low then 2 else 4 do
			local size = s * (0.9 + 2.0 * E.out(a / 1.2)) * (0.7 + 0.4 * h(id, i + 33)) * (if near2 then 0.55 else 1)
			local w2 = i * 1.6 + id
			foam.add(CF(p + V(sin(w2) * size * 0.4, 0.4, cos(w2) * size * 0.4)) * CFrame.Angles(0, i + id, 0), V(size, 1, size), WHITE, clamp(0.1 + a / 2.2, 0, 1))
		end
	end

	-- ═════ THE CALM ═════
	local function still(t: number)
		perch:set(1, ROCK, 1, nil, 0)
		for i, q in stones do
			near:set(i, q.cf, q.s, nil, 0)
		end
		-- foam breathes round the rock
		local calm = F.bump(-1, -0.5, 4.6, 5.0, t) + F.bump(12.9, 13.4, 90, 91, t)
		for i = 1, 16 do
			local a = i / 16 * 2 * pi
			local w = 0.5 + 0.5 * sin(X.tide * 1.5 + i * 1.9)
			foam.add(CF(0.3 + sin(a) * (8.0 + 0.6 * w), 0.14, 1.6 + cos(a) * (6.3 + 0.6 * w)) * CFrame.Angles(0, a + i, 0), V(2.6 + 1.2 * w, 0.4, 1.7), WHITE, 0.45 + 0.3 * w)
		end
		-- long, thin lines of foam on the open water
		for i = 1, many(26) do
			local d = 24 + 260 * h(i, 1) ^ 1.5
			local a = pi + 1.3 * hs(i, 2)
			local s = 3 + d * 0.05
			local w = 0.5 + 0.5 * sin(X.tide * 0.9 + i)
			if calm > 0.02 then
				foam.add(CF(sin(a) * d, 0.2, cos(a) * d) * CFrame.Angles(0, 0.4 * hs(i, 3), 0), V(s * 3.4, 0.3, s * 0.5), WHITE, 1 - calm * (0.32 * w))
			end
		end
		glint.at = CF(-14, 0.35, -48)
		glint.rate = 90 * min(1, calm) * (1 - 0.9 * X.still)
		local c = F.mix(F.mix(rgb(56, 146, 178), rgb(30, 58, 92), X.storm), rgb(196, 96, 34), X.amber * 0.5)
		if X.farC == nil or abs(c.R - X.farC.R) + abs(c.B - X.farC.B) > 0.01 then
			X.farC = c
			for i, cf in farAt do
				far:set(i, cf, V(1412, 1, 1412), c, 0)
			end
		end
	end

	-- 2.0: the palm touches: rings of light run out under the surface
	local lamp = kit:light()
	local function touch(t: number)
		lamp:off()
		local a = t - 2.0
		if a < 0 or a > 2.2 then
			return
		end
		for i, q in { { 0, 1.35, 150, 1 }, { 0.12, 1.2, 104, 0.7 }, { 0.3, 1.1, 66, 0.5 } } do
			local s = (a - q[1]) / q[2]
			if s > 0 and s < 1 then
				local r = 0.6 + q[3] * E.out(s) ^ 1.15
				hoop.add(CF(PALM.X, 0.07 + 0.02 * i, PALM.Z), V(r, 1.6 + r * 0.05, r), F.ramp(HEAT, 0.2 + 0.6 * s), 1 - q[4] * (1 - s) ^ 1.1 * 0.85)
			end
		end
		lamp:set(PALM + V(0, 0.8, 0), rgb(255, 166, 74), 3.4 * F.bump(0, 0.08, 0.7, 2.1, a), 26)
	end

	function X.sea(t: number)
		still(t)
		touch(t)
		lines(t)
		swell(t)
		boil(t)
		burst(t)
		ring(t)
		pour(t)
	end
end
return Sea
