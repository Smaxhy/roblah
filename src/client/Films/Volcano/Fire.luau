--!native
--!optimize 2
--[[
	THE FIRE (film "volcano"): the mountain as it comes, the cracks that breathe in it, the storm above, the
	eruption (fountain, ash, lightning, burning rocks), the rivers of lava with their walls of steam, and the
	side of the mountain that gives way into one towering wave.
		Fire.new(X)     adds X.fire(t), X.bolt, X.breath, X.blown(p, id), X.waveAt(i, j)
	What hangs in the air stands still from 12.5 on; the wind takes it (X.blown). What flows turns to stone
	where the cold has come (X.cold).
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, floor, sqrt, exp, noise = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.sqrt, math.exp, math.noise
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local Fire = {}

local COLD = { rgb(36, 36, 42), rgb(60, 59, 66), rgb(88, 85, 92) }

function Fire.new(X: any)
	local kit, low, many, Mount, C = X.kit, X.low, X.many, X.MOUNT, X.C
	local H, RIM = Mount.H, Mount.RIM
	local HOT = { rgb(255, 250, 214), rgb(255, 208, 92), rgb(255, 140, 32), rgb(232, 66, 16), rgb(140, 28, 14) }

	-- ═════ THE WIND THAT CLEARS THE AIR ═════ from the Hunter outwards; nil = gone
	function X.blown(p: Vector3, id: number): (any, number)
		local b = X.t - (X.FIST + 0.12 + p.Magnitude / 2400 + 0.1 * h(id, 77))
		if b <= 0 then
			return p, 0
		end
		local s = b / 0.55
		if s >= 1 then
			return nil, 1
		end
		local out = V(p.X, 0, p.Z)
		out = if out.Magnitude > 1 then out.Unit else V(0, 0, -1)
		return p + out * (240 * b + 620 * b * b) + V(0, 60 * b * b, 0), s ^ 1.4
	end

	-- ═════ THE MOUNTAIN ═════
	local slices = {}
	for i = 1, 3 do
		slices[i] = kit:pool({ mesh = "mount" .. (if low then "Lo" elseif kit.tier == "high" then "Hi" else "Mid") .. i, n = 1, mat = "Basalt", fixed = true, shine = 0.12 })
	end
	local crag = {}
	for i = 1, 3 do
		crag[i] = X.pile({ mesh = "crag" .. i, n = 34, mat = "Basalt", fixed = true, shine = 0.1 })
	end
	local boulder = X.pile({ mesh = "rock1", n = 110, mat = "Basalt" })
	local ember = X.pile({ mesh = "rockVein1", n = 60, mat = "Neon", cast = false })
	-- needles on its ribs, stacks of rock in the water round it
	local NEEDLE = {}
	for i = 1, if low then 22 else 40 do
		local stack = i % 2 == 0
		local a = 1.62 * hs(i, 1)
		local r = if stack then 384 + 74 * h(i, 2) else 236 + 128 * h(i, 2)
		local tall = if stack then 26 + 62 * h(i, 3) ^ 2 else 26 + 30 * h(i, 3)
		-- (nothing stands in the way of the great wave)
		if abs(a) < 0.5 then
			a = 0.55 * (if a < 0 then -1 else 1) + a
		end
		local p = if stack then C + V(sin(a) * r, -12, cos(a) * r) else Mount.at(a, r) - V(sin(a) * tall * 0.35, tall * 0.3, cos(a) * tall * 0.35)
		NEEDLE[i] = { p = p, s = V(tall * (0.75 + 0.4 * h(i, 4)), tall, tall * (0.7 + 0.4 * h(i, 5))), cf = CFrame.Angles(0, a, 0) * CFrame.Angles((if stack then 0.08 else 0.3) * (0.5 + h(i, 6)), i, 0.14 * hs(i, 7)), t0 = 5.5 + 1.5 * h(i, 8), k = i % 3 + 1, tall = tall, c = F.mix(rgb(170, 170, 178), rgb(255, 248, 244), h(i, 9)) }
	end
	-- the side that gives way at 11.5
	local SLAB = {}
	for i = 1, 6 do
		local a, r = -0.28 + 0.115 * i + 0.03 * hs(i, 1), 120 + 26 * ((i * 3) % 6)
		SLAB[i] = { a = a, r = r, tall = 66 + 26 * h(i, 2), t0 = 11.44 + 0.05 * ((i * 2) % 6), i = i }
	end
	local fallen = {}
	for i = 1, 38 do
		local a = 1.25 * hs(i, 1)
		local r = 90 + 150 * h(i, 2)
		local t0 = 5.45 + 1.75 * h(i, 3)
		local o = 70 + 90 * h(i, 4)
		local up, g = 60 + 70 * h(i, 5), 230
		local from = Mount.at(a, r) + V(0, X.sunk(t0) + 10, 0)
		local fall = (up + sqrt(up * up + 2 * g * max(1, from.Y))) / g
		fallen[i] = { from = from, v = V(sin(a) * o, up, cos(a) * o), g = g, t0 = t0, fall = fall, s = 12 + 17 * h(i, 6), id = i, ok = from.Y > 40 }
	end
	local function mountain(t: number)
		if t < 4.55 then
			if X.stood then
				X.stood = false
				for _, p in slices do
					p:off(1)
				end
			end
			return
		end
		local sunk = X.sunk(t)
		local tremble = if t < 7.5 then V(noise(t * 21, 1), 0, noise(t * 21, 2)) * 2.4 * (1 - X.grown(t) * 0.7) else V(0, 0, 0)
		if not (X.stood and t > 7.7) then
			for _, p in slices do
				p:set(1, CF(C + V(0, sunk, 0) + tremble), 1, nil, 0)
			end
		end
		X.stood = true
		for i, q in NEEDLE do
			local k = F.settle((t - q.t0) / 0.6, 0.6, 4)
			if k > 0.02 and q.p.Y + sunk + q.tall > -10 then
				crag[q.k].add(CF(q.p + V(0, sunk - q.tall * 0.9 * (1 - k), 0) + tremble) * q.cf, q.s, q.c, 0)
			end
		end
		for _, q in SLAB do
			local p = Mount.at(q.a, q.r)
			local a = t - q.t0
			local cf = CF(p + V(-sin(q.a) * q.tall * 0.2, sunk - q.tall * 0.3, -cos(q.a) * q.tall * 0.2) + tremble) * CFrame.Angles(0, q.a, 0) * CFrame.Angles(-0.62, 0, 0.3 * hs(q.i, 6))
			if a > 0 then
				-- it tips out, slides, and goes under in what comes behind it
				local s = 210 * a * a + 60 * a
				local r = q.r + s * 0.72
				if r > Mount.SHORE + 30 then
					continue
				end
				cf = CF(Mount.at(q.a, r) + V(0, -q.tall * (0.34 + 0.5 * a), 0)) * CFrame.Angles(0, q.a + a * 0.5 * hs(q.i, 4), 0) * CFrame.Angles(1.5 * a, 0, 0.7 * a * hs(q.i, 5))
			end
			crag[q.i % 3 + 1].add(cf, V(q.tall * 1.6, q.tall, q.tall * 0.6), rgb(190, 188, 194), 0)
		end
		-- 5.4 to 7.3: pieces break off, turn over in the air and fall into the sea
		if t < 9.9 then
			for _, q in fallen do
				local a = t - q.t0
				if a <= 0 or not q.ok then
					continue
				end
				if a < q.fall then
					boulder.add(CF(q.from + q.v * a - V(0, 0.5 * q.g * a * a, 0)) * CFrame.Angles(a * 3 * hs(q.id, 7), a * 2.4, a * 2 * hs(q.id, 8)), q.s, rgb(72, 72, 80), 0)
				else
					local p = q.from + q.v * q.fall
					X.splash(V(p.X, 0, p.Z), a - q.fall, q.s * 1.25, 0, q.id)
				end
			end
		end
	end

	-- ═════ THE CRACKS IN IT ═════ they breathe before the storm, and stay lit until the cold comes
	local veins = {}
	for i, deg in { -78, -64, -50, -39, -29, -19, -10, -2, 8, 17, 27, 36, 47, 60, 74 } do
		if low and i % 2 == 0 then
			continue
		end
		local path = Mount.path(math.rad(deg), RIM + 2 + 24 * h(i, 1), Mount.SHORE + 8)
		local s = 6 + 20 * h(i, 2)
		while s < path.len - 20 do
			local len = 26 + 26 * h(i, floor(s))
			local p, _, out = Mount.along(path, s)
			local q = Mount.along(path, s + len)
			table.insert(veins, { p = p + out * 3, d = (q - p).Unit, len = (q - p).Magnitude, out = out, w = (4.2 + 4.2 * h(i, floor(s) + 1)) * (1.25 - 0.6 * s / path.len), s = s / path.len, id = #veins + 1 })
			s += len * (if h(i, floor(s) + 2) < 0.24 then 1.9 else 1)
		end
	end
	local function cracks(t: number)
		if t < 6.6 or t > 13.6 then
			X.breath = 0
			return
		end
		local wake = E.io(F.span(6.7, 7.5, t))
		-- slow, deep breaths, each deeper
		local beat = 0.5 - 0.5 * cos((t - 7.5) * 2 * pi / 0.5)
		local breath = if t < 7.5 then 0.25 * wake elseif t < 8.5 then (0.22 + 0.78 * beat * (0.6 + 0.4 * F.span(7.5, 8.4, t))) else 1
		X.breath = if t < 8.5 then breath else 0
		local base = V(0, X.sunk(t), 0)
		for _, v in veins do
			local p = v.p + base
			if p.Y < 0 then
				continue
			end
			-- (each breath starts in the crater and runs down)
			local own = if t > 7.5 and t < 8.5 then 0.22 + 0.78 * (0.5 - 0.5 * cos((t - 7.5 - v.s * 0.16) * 2 * pi / 0.5)) else breath
			local out = clamp((t - X.cold(p)) / 0.12, 0, 1)
			if out >= 1 then
				continue
			end
			local k = own * wake * (1 - out)
			X.crack(v.id, p, v.d, v.len * 1.04, v.w * (0.35 + 0.9 * k), v.out, F.ramp(HOT, clamp(0.78 - 0.48 * k + 0.06 * sin(t * 12 + v.id), 0, 1)), 0.75 * (1 - k))
		end
	end

	-- ═════ THE CLOUDS ═════ a few white ones far away; the lid of the storm, and the hole in it
	local lid = X.pile({ mesh = "billow3", n = 210, mat = "SmoothPlastic", cast = false })
	local LID = {}
	for i = 1, if low then 52 else 120 do
		local r = 1750 * ((i - 0.5) / (if low then 52 else 120)) ^ 0.62
		local w = i * 2.39996 + 0.3 * hs(i, 1)
		LID[i] = { r = r, w = w, y = 590 + 90 * h(i, 2) - r * 0.05, s = (250 + 190 * h(i, 3)) * (if low then 1.45 else 1) * (0.8 + r / 2600), t0 = 5.15 + 1.5 * h(i, 4), id = i }
	end
	local WHITE = {}
	for i = 1, 6 do
		local a, d = pi + 1.25 * (i - 3.5) / 2.5 + 0.12 * hs(i, 1), 1500 + 700 * h(i, 2)
		for j = 1, if low then 4 else 8 do
			local o = (j - (if low then 2.5 else 4.5)) / 4
			local s = (170 + 90 * h(i, j)) * (1 - 0.5 * abs(o)) * (if low then 1.3 else 1)
			table.insert(WHITE, { p = V(sin(a) * d + cos(a) * o * 330, 300 + 130 * h(i, 3) + 34 * h(i, j + 9) * (1 - abs(o)), cos(a) * d - sin(a) * o * 330), s = V(s * 1.7, s * 0.55, s * 1.1), id = i * 10 + j })
		end
	end
	local function clouds(t: number)
		local fair = if t < 9 then 1 - F.span(5.0, 6.2, t) else E.io(F.span(13.0, 13.7, t))
		if fair > 0.01 then
			for _, q in WHITE do
				lid.add(CF(q.p + V(t * 3, 0, 0)) * CFrame.Angles(0, q.id, 0), q.s, rgb(252, 253, 255), 1 - fair * 0.96)
			end
		end
		if t < 5.15 or t > 14.4 then
			return
		end
		local hole = 400 * E.out3(F.span(8.5, 9.35, t)) + 30 * F.span(9.3, 12.5, t)
		for _, q in LID do
			local k = E.io((t - q.t0) / 0.9)
			if k <= 0 then
				continue
			end
			local r = sqrt(q.r * q.r + hole * hole)
			local w = q.w + (min(t, 12.5) - 5) * 0.03 * (1 + 300 / (r + 200)) + 0.5 * exp(-r / 500) * F.span(8.5, 9.5, t)
			local p = C + V(sin(w) * r, q.y + 24 * exp(-(r - hole) / 120) * F.span(8.5, 9, t), cos(w) * r)
			local at, gone = X.blown(p, q.id)
			if at == nil then
				continue
			end
			local lit = exp(-((r - hole * 0.7) / 420) ^ 2) * X.ember
			local c = F.mix(F.mix(rgb(124, 138, 174), rgb(74, 86, 122), h(q.id, 6)), rgb(255, 128, 58), 0.6 * lit)
			c = F.mix(c, rgb(214, 196, 255), 0.6 * (X.bolt or 0) * exp(-r / 700))
			lid.add(CF(at) * CFrame.Angles(0, q.id + w, 0), V(q.s * 1.7, q.s * 0.52, q.s * 1.25) * (0.5 + 0.5 * k), c, 1 - k * (1 - gone))
		end
	end

	-- ═════ 7.5: NEARLY SILENT ═════ small stones and drops of water rise round the Hunter
	local grit = X.pile({ mesh = "pebble", n = 150, mat = "Basalt", cast = false })
	X.grit = grit
	local function hush(t: number)
		local a = t - 7.55
		if a < 0 or a > 1.5 then
			return
		end
		local shot = t - 8.5
		for i = 1, many(78) do
			local late = 0.35 * h(i, 1)
			local b = a - late
			if b <= 0 then
				continue
			end
			local w, r = h(i, 2) * 2 * pi, 3.2 + 15 * h(i, 3) ^ 0.8
			local y = 0.1 + (0.8 + 6.5 * h(i, 4)) * E.io5(b / 0.95) + 0.25 * sin(t * 3 + i)
			local p = V(0.3 + sin(w) * r, y, 1 - cos(w) * r)
			local s = 0.2 + 0.46 * h(i, 5) ^ 2
			if (p - X.eye).Magnitude < 9 then
				continue
			end
			if shot > 0 then
				p += V(sin(w), 0.5 + h(i, 6), -cos(w)) * (70 * shot - 30 * shot * shot)
				s *= 1 - F.span(0.15, 0.5, shot)
			end
			if s > 0.03 then
				if i % 2 == 0 then
					grit.add(CF(p) * CFrame.Angles(t * hs(i, 7) * 2, t + i, 0), s, rgb(74, 76, 86), 0)
				else
					X.drops.add(CF(p) * CFrame.Angles(0.3 * sin(t * 5 + i), 0, 0.3 * cos(t * 4 + i)), V(s, s * (1.1 + 0.2 * sin(t * 9 + i)), s), rgb(196, 232, 246), 0.1)
				end
			end
		end
	end

	-- ═════ LAVA ═════ thick lumps on their way down, plates of crust riding on them
	local lump = X.pile({ mesh = "lavaLump", n = 560, mat = "Neon", cast = false })
	local cold = X.pile({ mesh = "coldLump", n = 560, mat = "Basalt", cast = false, shine = 0.4 })
	local crust = X.pile({ mesh = "crust", n = 760, mat = "Slate", cast = false })
	local rivers = {}
	for i, deg in { -68, -53, -40, -27, -14, 3.4, 14, 26, 39, 52, 67 } do
		if low and i % 2 == 0 and i ~= 6 then
			continue
		end
		local path = Mount.path(math.rad(deg), RIM - 4, Mount.SHORE + 40)
		local foot = path.len
		for _, k in path.list do
			if k.p.Y < 1 then
				foot = k.s
				break
			end
		end
		table.insert(rivers, { path = path, foot = foot, t0 = 8.6 + 0.16 * h(i, 1), v = 290 + 90 * h(i, 2), w = 24 + 14 * h(i, 3) + (if i == 6 then 12 else 0), id = i, n = if low then 15 else 30 })
	end
	local halo = {}
	for i = 1, #rivers * 3 do
		halo[i] = kit:beam({ emission = 0.9, fade = 0.3 })
	end
	-- (a lump or a plate, hot or cold: where it lies says which)
	local function molten(p: Vector3, d: Vector3, out: Vector3, size: Vector3, heat: number, id: number)
		local f = (X.t - X.cold(p)) / 0.14
		if f < 1 then
			local c = F.ramp(HOT, clamp(heat, 0, 1))
			lump.add(F.along(p, d, out), size, if f > 0 then F.mix(c, rgb(60, 12, 8), f) else c, 0)
		end
		if f > 0.4 then
			cold.add(F.along(p, d, out), size * 1.02, F.ramp(COLD, 0.2 + 0.6 * h(id, 3)), 0)
		end
	end
	local function run(t: number)
		if t < 8.55 then
			for _, b in halo do
				b:off()
			end
			return
		end
		local now = min(t, X.FIST)
		for ri, q in rivers do
			local L = q.foot + 14
			local front = (now - q.t0) * q.v * (0.75 + 0.25 * min(1, (now - q.t0) / 0.8))
			if front <= 0 then
				continue
			end
			local move = now * 74
			for j = 1, q.n do
				local s = ((j + 0.35 * h(q.id, j)) / q.n * L + move) % L
				if s > front then
					continue
				end
				local p, d, out = Mount.along(q.path, s)
				local head = exp(-((front - s) / 34) ^ 2) * (1 - F.span(0.95, 1, front / L))
				local wide = q.w * (0.75 + 0.85 * s / L) * (1 + 0.2 * noise(s * 0.05, q.id, now * 2) + 0.5 * head)
				local id = q.id * 50 + j
				molten(p + out * (2 + head * 3), d, out, V(wide, L / q.n * 1.75, wide * 0.85), 0.1 + 0.5 * s / L + 0.14 * hs(id, 1) + 0.08 * sin(now * 5 + id) - 0.3 * head, id)
				-- crust: it floats, turns, breaks and drifts down
				for c = 1, 1 do
					local s2 = (s + 9 * c + 11 * hs(id, c + 4)) % L
					if s2 < front - 14 then
						local p2, d2, o2 = Mount.along(q.path, s2)
						local side = d2:Cross(o2)
						local at = p2 + side * (wide * 0.34 * hs(id, c + 8)) + o2 * (wide * 0.21 + 4)
						local z = (6 + 9 * h(id, c + 12)) * (0.8 + 0.9 * s2 / L)
						crust.add(F.along(at, d2, o2) * CFrame.Angles(0.12 * sin(now * 4 + id), 0.12 * cos(now * 3 + id), id + now * 0.8 * hs(id, c)), V(z, z * 1.4, z * 0.8), F.ramp(COLD, h(id, c + 2)), 0)
					end
				end
			end
			-- its light on the rock beside it
			for b = 1, 3 do
				local beam = halo[(ri - 1) * 3 + b]
				local s0, s1 = L * (b - 1) / 3, min(front, L * b / 3)
				local p0, d0, o0 = Mount.along(q.path, s0)
				local out = clamp((t - X.cold(p0) + 0.1) / 0.2, 0, 1)
				if s1 > s0 + 10 and out < 1 then
					local p1, d1, o1 = Mount.along(q.path, s1)
					local len = (s1 - s0) / 3
					beam:set(p0 + o0 * 9, p1 + o1 * 9, d0 * len, d1 * len, q.w * 5.5, q.w * 6.5, rgb(255, 104, 30), 1 - 0.34 * (1 - out) * (0.9 + 0.1 * sin(t * 13 + ri * 2 + b)))
				else
					beam:off()
				end
			end
			-- 10.3 on: it meets the sea, and the sea goes up in white walls
			local a = now - (q.t0 + L / q.v)
			if a > 0 then
				local foot = Mount.along(q.path, q.foot)
				local out = V(foot.X - C.X, 0, foot.Z - C.Z).Unit
				local grow = min(1, a / 0.7)
				for j = 1, if low then 5 else 13 do
					local life = 1.5 + 0.5 * h(q.id, j)
					local s = ((now + j * 0.37) / life) % 1
					if s * life > a then
						continue
					end
					local size = (20 + 58 * s) * (0.65 + 0.6 * h(q.id * 3, j)) * (0.6 + 0.4 * grow)
					local part = E.io(F.span(11.15, 11.55, now)) * (1 - E.io((abs(foot.X) - 230) / 90))
					local side = V(out.Z, 0, -out.X) * (q.w * (1.2 + 1.8 * s) * hs(q.id * 5, j))
					local at, gone = X.blown(foot + out * (12 + 34 * s) + side + V(0, 6 + 175 * s ^ 0.85 * (0.7 + 0.5 * h(q.id, j + 9)), 0), q.id * 40 + j)
					if at then
						X.steam.add(CF(at) * CFrame.Angles(s * 2.2 + j, q.id, s * 1.4), V(size * 1.1, size * 1.1, size), F.mix(F.mix(rgb(206, 196, 200), rgb(134, 104, 108), s), rgb(255, 132, 54), 0.9 * (1 - s) ^ 1.8), clamp(0.08 + 0.92 * E.into3(s) + gone + part, 0, 1))
					end
				end
			end
		end
	end

	-- ═════ 8.5: IT ERUPTS ═════
	local ash = X.pile({ mesh = "billow1", n = 500, mat = "Slate", cast = false })
	X.ash = ash
	local flame = X.pile({ mesh = "flame", n = 330, mat = "Neon", cast = false })
	local gob = X.pile({ mesh = "drop", n = 330, mat = "Neon", cast = false })
	X.gob = gob
	local ball = X.pile({ shape = "ball", n = 4, mat = "Neon", cast = false, fixed = true })
	local MOUTH = C + V(0, H - 62, 14)
	local fan = kit:emitter({ tex = "fire", colors = { rgb(255, 240, 170), rgb(255, 160, 50), rgb(226, 58, 18), rgb(70, 26, 24) }, size = { { 0, 60 }, { 0.4, 110 }, { 1, 60 } }, clear = { { 0, 0.35 }, { 0.6, 0.5 }, { 1, 1 } }, life = { 0.45, 0.85 }, speed = { 320, 620 }, spread = { 16, 16 }, spin = { -60, 60 }, emission = 0.7, box = V(60, 10, 60) })
	local reek = kit:emitter({ tex = "smoke", colors = { rgb(190, 84, 44), rgb(74, 58, 66), rgb(52, 48, 62) }, size = { { 0, 90 }, { 0.5, 190 }, { 1, 260 } }, clear = { { 0, 0.7 }, { 0.3, 0.6 }, { 1, 1 } }, life = { 0.7, 1.2 }, speed = { 260, 460 }, spread = { 20, 20 }, spin = { -20, 20 }, box = V(80, 20, 60) })
	local cinder = kit:emitter({ tex = "star", colors = { rgb(255, 232, 160), rgb(255, 120, 34) }, size = { { 0, 0.8 }, { 1, 0.15 } }, clear = { { 0, 0 }, { 0.8, 0.2 }, { 1, 1 } }, life = { 1.2, 2.4 }, speed = { 3, 12 }, spread = { 180, 180 }, accel = V(3, -5, 4), emission = 1, box = V(110, 46, 90) })
	local pillar = { kit:beam({ emission = 1, fade = 0.1 }), kit:beam({ emission = 1, fade = 0.1 }) }
	local function rise(a: number): number
		return 1900 * (1 - exp(-0.85 * a)) / 0.85
	end
	local function fountain(t: number)
		local a0 = t - 8.5
		local on = a0 > 0 and t < 12.5
		fan.at, reek.at = CF(MOUTH), CF(MOUTH + V(0, 60, -40))
		fan.rate = if on and t < 12.4 then 95 else 0
		reek.rate = if on and t < 12.3 then 60 else 0
		cinder.at = CF(0, 26, -26)
		cinder.rate = if t > 9.0 and t < 12.5 then 70 else 0
		-- the crater breathes light before it, and a column of light stands in it after
		local k = if t < 8.5 then 0.5 * (X.breath or 0) * F.span(7.3, 7.7, t) else 0.8 * (1 - F.span(12.5, 12.9, t))
		if k > 0.02 and t < 12.95 then
			local high = if t < 8.5 then 150 else 1500
			pillar[1]:set(MOUTH + V(0, 20, 0), MOUTH + V(0, 40 + high, 0), V(0, high / 3, 0), V(0, high / 3, 0), 150, 210 + high * 0.12, rgb(255, 126, 40), 1 - 0.55 * k)
			pillar[2]:set(MOUTH + V(0, 20, 0), MOUTH + V(0, 30 + high * 0.8, 0), V(0, high / 4, 0), V(0, high / 4, 0), 60, 90 + high * 0.04, rgb(255, 214, 130), 1 - 0.6 * k)
		else
			pillar[1]:off()
			pillar[2]:off()
		end
		if a0 <= 0 then
			return
		end
		-- the flash
		if a0 < 0.42 then
			local s = a0 / 0.42
			ball.add(CF(MOUTH + V(0, 40, 0)), 60 + 420 * E.out3(s), rgb(255, 238, 196), 0.1 + 0.9 * s ^ 0.7)
			ball.add(CF(MOUTH + V(0, 40, 0)), 40 + 640 * E.out3(s), rgb(255, 150, 70), 0.55 + 0.45 * s ^ 0.6)
		end
		-- rings of air: one over the sea, one through the clouds
		for i, q in { { C + V(0, 4, 0), 910, 0.95, 70, 0 }, { C + V(0, 4, 0), 760, 0.9, 40, 0.1 } } do
			local s = (a0 - q[5]) / q[3]
			if s > 0 and s < 1 then
				local r = 60 + q[2] * E.out(s)
				X.hoop.add(CF(q[1]), V(r, q[4] * 4 * (1 - 0.6 * s), r), F.mix(rgb(255, 244, 224), rgb(255, 176, 110), s), clamp(0.35 + 0.65 * s ^ 0.8 + 0.6 * exp(-((r - 590) / 130) ^ 2), 0, 1))
			end
		end
		local ring = a0 / 1.1
		if ring < 1 then
			for i = 1, many(70) do
				local a = (i / many(70) - 0.5) * 3.1
				local r = 330 + 640 * E.out(ring) * (0.95 + 0.1 * h(i, 1))
				local s = (18 + 30 * ring) * (0.7 + 0.6 * h(i, 2))
				X.puff.add(CF(C + V(sin(a) * r, 5 + 9 * h(i, 3), cos(a) * r)) * CFrame.Angles(-a0 * 5 + i, a, 0), V(s * 1.7, s * 0.8, s), rgb(236, 232, 236), 0.25 + 0.75 * ring ^ 1.4)
			end
		end
		-- the fountain: it climbs through the hole in the clouds
		local now = min(t, 12.5)
		local out = F.span(12.52, 12.95, t)
		if out < 1 then
			local LIFE = 2.3
			for i = 1, many(210) do
				local born = 8.5 + i / many(210) * LIFE
				local a = now - born
				if a < 0 then
					-- (the first push is dense)
					a = now - 8.5 - 0.3 * h(i, 9)
					if a < 0 then
						continue
					end
				else
					a = a % LIFE
				end
				local core = i % 3 ~= 0
				local w = h(i, 1) * 2 * pi + a * 1.3
				local wide = (20 + 70 * a + 34 * a * a) * (if core then 0.5 else 1.25) * (0.2 + h(i, 2))
				local y = rise(a) * (if core then 1 else 0.86) * (0.85 + 0.3 * h(i, 3))
				local s = (58 + 62 * a) * (0.7 + 0.6 * h(i, 4)) * (1 - 0.35 * F.span(1.5, LIFE, a))
				local p = MOUTH + V(sin(w) * wide, y, cos(w) * wide)
				flame.add(F.along(p, V(sin(w) * 0.12 * a, 1, cos(w) * 0.12 * a), V(sin(w * 3), 0, cos(w * 3))), V(s * 1.05, s * 2.7, s * 1.05), F.ramp(HOT, clamp(0.02 + 0.3 * a + 0.16 * h(i, 5) - (if core then 0.06 else -0.14), 0, 0.8)), clamp(0.04 + 0.9 * F.span(1.7, LIFE, a) + out, 0, 1))
			end
		end
		-- what falls out of it, in heavy arcs
		for i = 1, many(230) do
			local G = 250
			local v = 300 + 420 * h(i, 11)
			local o = 40 + 185 * h(i, 12) ^ 1.2
			local w = h(i, 13) * 2 * pi
			local life = (v + sqrt(v * v + 2 * G * 190)) / G * 0.94
			local a = now - 8.5 - 0.012 * (i % 50)
			if a < 0 then
				continue
			end
			local n = floor(a / life + h(i, 14) * 0.6)
			a = if a < life then a else (a + h(i, 14) * 0.6 * life) % life
			local function at(b: number): Vector3
				return MOUTH + V(sin(w + n) * o * b, 30 + v * b - 0.5 * G * b * b, cos(w + n) * o * b)
			end
			local p = at(a)
			local d = p - at(a - 0.02)
			local s = (9 + 17 * h(i, 15)) * (1 - 0.35 * a / life)
			gob.add(F.along(p, d, V(0.3, 0.1, 1)), V(s, s * (1.5 + d.Magnitude * 0.16), s), F.ramp(HOT, clamp(0.1 + 0.62 * a / life + 0.1 * hs(i, 16), 0, 1)), clamp(out * 1.4, 0, 1))
		end
	end

	-- ═════ THE ASH ═════ it rolls up behind the fountain, and spreads under the sky
	local BOLTS = { { 8.98, 1 }, { 9.12, 2 }, { 9.5, 3 }, { 9.86, 4 }, { 10.02, 5 }, { 10.42, 6 }, { 10.74, 7 }, { 10.86, 8 }, { 11.2, 9 }, { 11.62, 10 }, { 11.74, 11 }, { 12.1, 12 }, { 12.34, 13 } }
	local ZIG = if low then 6 else 9
	local wires = {}
	for i = 1, 2 * (ZIG * 2 + 4) do
		wires[i] = kit:beam({ emission = 1, fade = 0 })
	end
	local boltAt: any = nil
	local function lightning(t: number)
		local n = 0
		X.bolt = 0
		boltAt = nil
		for _, b in BOLTS do
			local a = t - b[1]
			if a < 0 or a > 0.24 then
				continue
			end
			-- it flares, almost goes out, flares again
			local k = if a < 0.05 then 1 elseif a < 0.09 then 0.25 else 0.9 * (1 - (a - 0.09) / 0.15)
			X.bolt = max(X.bolt, k)
			local id = b[2]
			local x0 = 190 * hs(id, 1)
			local from = C + V(x0 * 0.4, 800 + 230 * h(id, 2), -40)
			local to = C + V(x0 * 1.7, 470 + 130 * h(id, 3), 60)
			boltAt = from:Lerp(to, 0.5)
			local p = from
			for i = 1, ZIG do
				local q = from:Lerp(to, i / ZIG) + V(hs(id * 20 + i, 5) * 52, hs(id * 20 + i, 6) * 30, hs(id * 20 + i, 7) * 20) * (if i == ZIG then 0.3 else 1)
				for layer = 1, 2 do
					if n < #wires then
						n += 1
						local w = if layer == 1 then 11 * (1 - 0.6 * i / ZIG) + 3 else 58
						wires[n]:set(p, q, (q - p) / 3, (q - p) / 3, w, w * 0.92, if layer == 1 then rgb(248, 240, 255) else rgb(156, 96, 255), if layer == 1 then 1 - k else 1 - 0.4 * k)
					end
				end
				if i % 3 == 0 and n < #wires then
					n += 1
					local e = q + V(hs(id * 20 + i, 8) * 130, -40 - 60 * h(id * 20 + i, 9), 10)
					wires[n]:set(q, e, (e - q) / 3 + V(20, 10, 0), (e - q) / 3, 6, 1.5, rgb(206, 170, 255), 1 - 0.8 * k)
				end
				p = q
			end
		end
		for i = n + 1, #wires do
			wires[i]:off()
		end
	end
	local function column(t: number)
		if t < 8.55 then
			return
		end
		local now = min(t, 12.5)
		local LIFE = 4.6
		local N = many(270)
		for i = 1, N do
			local born = 8.55 + (i / N) ^ 0.9 * LIFE
			local a = now - born
			if a < 0 then
				-- (half of it is there from the first second: it all came at once)
				if i % 2 == 0 then
					a = (now - 8.55) * (0.15 + 0.85 * h(i, 9))
				else
					continue
				end
			else
				a = a % LIFE
			end
			local y = 520 * (1 - exp(-1.5 * a)) + 80 * a
			local w = h(i, 1) * 2 * pi + 0.5 * a
			local shell = 0.35 + 0.65 * h(i, 2) ^ 0.6
			local wide = (44 + 96 * a ^ 0.8 + 430 * E.io((y - 480) / 330)) * shell
			-- (it stands behind the fire: its front is held back)
			local z = cos(w) * wide
			local p = MOUTH + V(sin(w) * wide + 18 * a * a * 0.6, y - 16, (if z > 0 then z * 0.5 else z) - 74 - 16 * a)
			local s = (114 + 54 * a) * (0.6 + 0.75 * h(i, 3)) * (if low then 1.45 else 1)
			local at, gone = X.blown(p, i)
			if at == nil then
				continue
			end
			-- dark outside, lit from inside: low in the column and near its middle
			local glow = clamp(1.15 - y / 300, 0, 1) ^ 1.2 * (0.55 + 0.45 * (1 - shell)) + 0.55 * clamp(1 - wide / (90 + 70 * a), 0, 1)
			glow *= 0.86 + 0.14 * sin(now * 15 + i)
			local c = F.mix(F.mix(rgb(34, 30, 38), rgb(84, 76, 94), clamp(y / 700, 0, 1) * 0.7 + 0.3 * h(i, 4)), rgb(255, 104, 34), min(0.88, glow))
			if boltAt and X.bolt > 0 then
				c = F.mix(c, rgb(190, 150, 255), 0.85 * X.bolt * exp(-((p - boltAt).Magnitude / 230) ^ 2))
			end
			ash.add(CF(at) * CFrame.Angles(a * 0.8 + i, a * 0.5 * (if i % 2 == 0 then 1 else -1), i), V(s * 1.15, s, s), c, clamp(0.02 + E.into3(F.span(LIFE * 0.72, LIFE, a)) + gone, 0, 1))
		end
	end

	-- ═════ BURNING ROCKS ═════ high arcs, trails of fire and smoke, a column of water for each
	local NEAR = { { -27, -44, 9.62, 9 }, { 36, -66, 9.88, 12 }, { -66, -104, 10.08, 15 }, { 17, -31, 10.44, 8 }, { 62, -40, 10.72, 11 }, { -42, -74, 10.96, 13 }, { 28, -96, 11.18, 14 }, { -19, -30, 11.4, 7 } }
	local METEOR = {}
	for i = 1, if low then 20 else 38 do
		local q = NEAR[i]
		local x, z, hit, s
		if q then
			x, z, hit, s = q[1], q[2], q[3], q[4]
		else
			local a = 1.05 * hs(i, 1)
			local d = 110 + 330 * h(i, 2)
			x, z, hit, s = sin(a) * d * 1.3, -30 - cos(a) * d * 0.62, 9.45 + 2.6 * ((i - 8) / 30), 13 + 15 * h(i, 3)
			-- (the way of the great wave stays free)
			if hit > 11.2 and abs(x) < 210 then
				x += if x < 0 then -210 else 210
			end
			-- (what would come down on the mountain comes down beside it)
			local off = V(x - C.X, 0, z - C.Z)
			if off.Magnitude < 400 then
				off = off.Unit * (400 + 60 * h(i, 4))
				x, z = C.X + off.X, C.Z + off.Z
			end
		end
		local fly = min(hit - 8.52, 1.35 + 0.95 * h(i, 5))
		METEOR[i] = { from = MOUTH + V(0, 40, 0), to = V(x, 0, z), hit = hit, fly = fly, s = s, g = 640 + 260 * h(i, 6), id = i }
	end
	local function meteors(t: number)
		if t < 8.5 or t > 14.6 then
			return
		end
		local now = min(t, 12.5)
		for _, m in METEOR do
			local a = now - (m.hit - m.fly)
			if a <= 0 then
				continue
			end
			local vy = (m.to.Y - m.from.Y + 0.5 * m.g * m.fly * m.fly) / m.fly
			local function at(b: number): Vector3
				local k = b / m.fly
				return V(F.lerp(m.from.X, m.to.X, k), m.from.Y + vy * b - 0.5 * m.g * b * b, F.lerp(m.from.Z, m.to.Z, k))
			end
			if a < m.fly then
				local p = at(a)
				local d = p - at(a - 0.02)
				local p2, gone = X.blown(p, m.id)
				if p2 then
					local cf = CF(p2) * CFrame.Angles(a * 5, a * 3.4 + m.id, 0)
					boulder.add(cf, m.s, rgb(84, 58, 52), gone)
					ember.add(cf, m.s * 1.02, rgb(255, 150, 50), gone)
					for j = 1, if low then 2 else 3 do
						local s = m.s * (1.9 - 0.22 * j)
						flame.add(F.along(at(max(0, a - 0.022 * j)) + (p2 - p), -d.Unit + hv(m.id * 9 + j + floor(now * 24)) * 0.16, V(0.2, 0.4, 1)), V(s, s * 2.3, s), F.ramp(HOT, 0.12 + 0.15 * j), clamp(0.08 + 0.13 * j + gone, 0, 1))
					end
				end
			end
			-- the smoke stays where the rock has been
			for j = 1, if low then 3 else 6 do
				local b = a - 0.1 * j - 0.02
				local stay = floor(b / 0.1) * 0.1 -- (puffs hang still, they don't follow)
				if stay <= 0.02 or stay > m.fly - 0.03 then
					continue
				end
				local age = a - stay
				local p2, gone = X.blown(at(stay) + V(0, 9 * age, 0) + hv(m.id * 40 + floor(stay / 0.1 + 0.5)) * m.s * 0.35, m.id * 3 + j)
				if p2 then
					local s = m.s * (0.9 + 2.5 * age) * (0.75 + 0.5 * h(m.id, floor(stay / 0.1 + 0.5)))
					ash.add(CF(p2) * CFrame.Angles(age * 2 + j, m.id, j), V(s, s, s), F.mix(rgb(72, 62, 68), rgb(255, 122, 40), 0.95 * exp(-age * 7)), clamp(0.1 + (age / 0.8) ^ 1.5 * 0.9 + gone, 0, 1))
				end
			end
			if a >= m.fly then
				X.splash(m.to, a - m.fly + max(0, t - 12.5) * 1.6, m.s * 1.7, 1, m.id)
			end
		end
	end

	-- ═════ 11.5: THE SIDE GIVES WAY ═════
	local LANE = {}
	for i = 1, if low then 4 else 7 do
		local a = -0.3 + 0.62 * (i - 0.5) / (if low then 4 else 7)
		LANE[i] = { path = Mount.path(a, RIM + 6, Mount.SHORE + 14), id = i, a = a }
	end
	local function breach(t: number)
		local now = min(t, X.FIST)
		local a = now - 11.42
		if a <= 0 then
			return
		end
		local front = 90 * a + 760 * a * a
		for _, q in LANE do
			local L = q.path.len
			local n = if low then 9 else 17
			for j = 1, n do
				local s = ((j + 0.4 * h(q.id, j)) / n * L + now * 210) % L
				if s > front then
					continue
				end
				local p, d, out = Mount.along(q.path, s)
				local id = 700 + q.id * 30 + j
				local wide = (58 + 26 * h(id, 1)) * (if low then 1.5 else 1) * (0.7 + 0.5 * min(1, (front - s) / 90))
				molten(p + out * 4, d, out, V(wide, L / n * 2.1, wide * 0.5), 0.12 + 0.36 * s / L + 0.16 * hs(id, 2) + 0.07 * sin(now * 7 + id), id)
				for c = 1, if low then 1 else 1 + j % 2 do
					local s2 = (s + 24 * hs(id, c + 4)) % L
					if s2 < front - 20 then
						local p2, d2, o2 = Mount.along(q.path, s2)
						local z = 10 + 16 * h(id, c + 12)
						crust.add(F.along(p2 + d2:Cross(o2) * (wide * 0.42 * hs(id, c + 8)) + o2 * (wide * 0.12 + 5), d2, o2) * CFrame.Angles(0.2 * sin(now * 5 + id), 0.2 * cos(now * 4 + id), id + now * hs(id, c)), V(z, z * 1.3, z * 0.7), F.ramp(COLD, h(id, c + 2)), 0)
					end
				end
			end
		end
		-- dust and smoke where it tears loose
		for i = 1, many(34) do
			local s = (now * 0.9 + h(i, 1)) % 1
			if s * 1.1 > a then
				continue
			end
			-- (along both edges of the tear and at its top, so the lava between them stays open to the eye)
			local edge = i % 3
			local w = if edge == 0 then -0.46 - 0.16 * h(i, 2) elseif edge == 1 then 0.48 + 0.16 * h(i, 2) else -0.3 + 0.62 * h(i, 2)
			local r = if edge == 2 then 84 + 40 * h(i, 3) else 110 + 230 * h(i, 3)
			local at, gone = X.blown(Mount.at(w, r) + V(0, 14 + 90 * s, 20 * s), i * 3)
			if at then
				local z = (24 + 62 * s) * (0.7 + 0.6 * h(i, 4))
				ash.add(CF(at) * CFrame.Angles(s * 3 + i, i, s), V(z * 1.1, z, z), F.mix(rgb(56, 46, 50), rgb(255, 110, 36), 0.8 * (1 - s) ^ 2), clamp(0.1 + 0.9 * E.into(s) + gone, 0, 1))
			end
		end
	end

	-- ═════ THE WAVE OF LAVA ═════ one sheet, worked out anew every frame; a second one of stone lies in it, and comes
	-- to the surface where the cold has reached (so the one turns into the other without a seam)
	local NU, NV = if low then 28 elseif kit.tier == "high" then 60 else 46, if low then 19 elseif kit.tier == "high" then 40 else 32
	-- (across the wave, from the mountain to its foot: z forward, y up, in heights; the first two reach back to the shore)
	local CURL = { { -1.55, 0.44 }, { -0.95, 0.76 }, { -0.42, 0.98 }, { 0.06, 1.06 }, { 0.46, 0.99 }, { 0.74, 0.78 }, { 0.74, 0.6 }, { 0.5, 0.68 }, { 0.2, 0.62 }, { 0.0, 0.36 }, { 0.02, 0.12 }, { 0.3, -0.05 } }
	local hot = { v = {}, t = {}, c = {} }
	local dead = { v = {}, t = {}, c = {} }
	local cell = {}
	for i = 0, NU do
		local u = i / NU * 2 - 1
		u = 0.42 * u + 0.58 * u * u * u -- (finer in the middle, where it hangs over the Hunter)
		for j = 0, NV do
			local s = j / NV
			local x = s * 13
			local n = min(12, floor(x))
			table.insert(cell, { u = u, s = s, n = n, k = x - n, i = i, j = j, lip = exp(-((s - 0.56) / 0.09) ^ 2), wag = 5 * noise(s * 6, u * 7, 3) })
			table.insert(hot.v, V(0, 0, 0))
			table.insert(dead.v, V(0, 0, 0))
			local skin = 1 - min(1, abs(noise(u * 9 + 0.5 * noise(s * 9, u * 5, 2), s * 7, 6)) * 2.6)
			local c = F.ramp({ rgb(150, 34, 10), rgb(176, 46, 12), rgb(204, 66, 14), rgb(226, 96, 22), rgb(250, 170, 66), rgb(236, 126, 34), rgb(206, 74, 16), rgb(168, 44, 12), rgb(220, 104, 26) }, s)
			table.insert(hot.c, F.mix(c, rgb(40, 14, 14), E.io((skin - 0.58) / 0.26) * (0.92 - 0.5 * exp(-((s - 0.5) / 0.16) ^ 2))))
			local rope = 0.5 + 0.5 * sin(s * 58 + 5 * noise(u * 5, s * 3, 2))
			local g = 0.25 + 0.17 * rope + 0.06 * h(i, j)
			table.insert(dead.c, C3(g * 0.97, g * 0.97, g * 1.08))
		end
	end
	X.grid(hot, NU, NV)
	X.grid(dead, NU, NV)
	local lava = kit:live("lava", hot, { mat = "Neon", grid = { NU + 1, NV + 1 }, box = V(640, 220, 520) })
	local stone = kit:live("stone", dead, { mat = "Basalt", shine = 0.55, grid = { NU + 1, NV + 1 }, box = V(640, 220, 520) })
	local skin = table.create(#cell, V(0, 0, 0))
	local over, under = table.create(#cell, V(0, 0, 0)), table.create(#cell, V(0, 0, 0))
	local crestZ = F.at({ { 11.72, -200 }, { 11.95, -168 }, { 12.2, -118 }, { 12.4, -76 }, { 12.5, -59, 60 }, { 12.54, -57.5 }, { 15.5, -57.5 } })
	local crestH = F.at({ { 11.72, 6 }, { 11.95, 34 }, { 12.2, 58 }, { 12.4, 74 }, { 12.5, 80 }, { 12.54, 80.5 }, { 15.5, 80.5 } })
	local MID = V(0, 0, -100)
	local lineZ, lineY = {}, {}
	local side: { [number]: any } = {} -- (what is out of it, once it stands still)
	local plates = many(200)
	local tears = many(46)
	local function out(id: number): Vector3
		local q = cell[id]
		local a = skin[if q.j > 0 then id - 1 else id]
		local b = skin[if q.j < NV then id + 1 else id]
		local c = skin[if q.i > 0 then id - NV - 1 else id]
		local d = skin[if q.i < NU then id + NV + 1 else id]
		local n = (b - a):Cross(d - c)
		return if n.Magnitude > 1e-4 then n.Unit else V(0, 1, 0)
	end
	local function wave(t: number)
		if t < 11.72 then
			lava:off()
			stone:off()
			return
		end
		local now = min(t, 12.54)
		local all = t > 13.35 -- (stone everywhere: it lies still)
		if not (all and X.lain) then
			local Z, Hw = crestZ(now), crestH(now)
			if X.skinAt ~= now then
				X.skinAt = now
				local id = 0
				for i = 0, NU do
					-- what a whole column of it shares
					local u = cell[id + 1].u
					local x = u * 262
					-- (a dip in it, a little to the right of the Hunter: the hand holds it back there, and the mountain shows through)
					local dip = exp(-((u - 0.055) / 0.105) ^ 2)
					local tall = Hw * (1 - 0.62 * u * u) * (1 - 0.46 * dip) * (1 + 0.13 * noise(u * 4.2, 1.5, 3) + 0.06 * noise(u * 13, now * 1.5, 7))
					-- (its arms reach further than its middle, then fall back at the ends; before the Hunter it holds a little)
					local ahead = Z + 30 * exp(-((abs(u - 0.05) - 0.26) / 0.17) ^ 2) - 10 * dip - 120 * max(0, abs(u) - 0.5) ^ 1.6 + 8 * noise(u * 6, 4.5, now)
					-- the lip hangs in fingers; the back is thick and lumpy, and it all moves
					local finger = max(0, noise(u * 21, 3.3, 1)) * 1.7 + max(0, noise(u * 9, 8.3, 1))
					local thick = 0.35 + 0.65 * min(1, tall / 40)
					lineZ[0], lineY[0] = -214, 34 * (1 - 0.7 * u * u)
					lineZ[1], lineY[1] = F.lerp(-214, ahead - 1.55 * tall, 0.55), tall * 0.3 + 12 * (1 - u * u)
					for n = 2, 13 do
						local p = CURL[n - 1]
						lineZ[n], lineY[n] = ahead + p[1] * tall, p[2] * tall
					end
					lineZ[-1], lineY[-1] = lineZ[0], lineY[0]
					for _ = 0, NV do
						id += 1
						local q = cell[id]
						local k, n, sv = q.k, q.n, q.s
						-- a smooth line through the points of the curl
						local a, b, c, d = lineZ[n - 1], lineZ[n], lineZ[n + 1], lineZ[min(13, n + 2)]
						local z = 0.5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k * k + (3 * b - a - 3 * c + d) * k * k * k)
						a, b, c, d = lineY[n - 1], lineY[n], lineY[n + 1], lineY[min(13, n + 2)]
						local y = 0.5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k * k + (3 * b - a - 3 * c + d) * k * k * k)
						y -= tall * 0.2 * finger * q.lip
						z += tall * 0.06 * finger * q.lip
						local lumpy = (1 - 0.6 * q.lip) * thick
						y += 7 * lumpy * noise(x * 0.028, sv * 8 - now * 3.4, 2) + 3 * lumpy * noise(x * 0.08, sv * 20 - now * 5, 5)
						z += 5 * lumpy * noise(x * 0.035, sv * 7 - now * 3, 9)
						local p = V(x + q.wag, max(-6, y), z)
						skin[id] = p
						over[id] = p - MID
					end
				end
			end
			if t > 12.44 then
				for id in cell do
					local p = skin[id]
					local n = if now < 12.54 then out(id) else side[id]
					if n == nil then
						n = out(id)
						side[id] = n
					end
					local f = if all then 1 else E.io((t - X.cold(p) + 0.03) / 0.13)
					over[id] = p - n * (1.1 * f) - MID
					under[id] = p - n * (1.1 * (1 - f)) - MID
				end
			end
		end
		if t < 13.0 then
			lava:set(CF(MID), over, nil, 0)
		else
			lava:off()
		end
		if t > 12.5 then
			stone:set(CF(MID), under, nil, 0, all and X.lain)
		else
			stone:off()
		end
		X.lain = all
		-- plates of crust ride up its face and over
		for i = 1, plates do
			local ui = 1 + floor(h(i, 1) * (NU - 1))
			local s = (h(i, 2) + now * 0.42) % 1
			local j = clamp(floor(s * NV), 1, NV - 1)
			local id = ui * (NV + 1) + j + 1
			local p = skin[id]:Lerp(skin[id + 1], s * NV - j)
			if p.Y < 1 then
				continue
			end
			local n = out(id)
			local z = (5 + 11 * h(i, 3) ^ 1.6) * (if low then 1.4 else 1)
			local d = (skin[id + 1] - skin[id])
			-- (gone cold it sinks in, and is one with the rest)
			local f = clamp((t - X.cold(p)) / 0.3, 0, 1)
			crust.add(F.along(p + n * (1.2 - 1.1 * f), if d.Magnitude > 0.01 then d else V(0, 1, 0), n) * CFrame.Angles(0.1 * sin(now * 5 + i), 0.1 * cos(now * 4 + i), i), V(z, z * 1.25, z * (0.8 - 0.4 * f)), F.mix(F.ramp(COLD, 0.2 + 0.6 * h(i, 4)), rgb(98, 95, 104), 0.6 * f), 0)
		end
		-- drops run together on the lip and fall; the last ones hang there for good
		local lipJ = floor(0.56 * NV)
		for i = 1, tears do
			local ui = floor((i - 0.5) / tears * NU)
			local p = skin[ui * (NV + 1) + lipJ + 1]
			if abs(p.X) < 11 then
				continue -- (none before the Hunter's face)
			end
			local s = (h(i, 21) + now * 1.4) % 1
			local z = (1.8 + 2.6 * h(i, 22)) * (0.4 + 0.6 * s)
			local at = p - V(0, z * (0.6 + 1.6 * s) + 26 * max(0, s - 0.7) ^ 1.5 * 6, 0)
			local f = (t - X.cold(at)) / 0.1
			if f < 1 then
				gob.add(CF(at), V(z, z * (1.6 + 2.2 * s), z), F.ramp(HOT, 0.2 + 0.3 * h(i, 23)), 0)
			elseif s < 0.75 then
				grit.add(CF(p - V(0, z * 0.9, 0)), V(z * 1.1, z * 3.4, z * 1.1), F.ramp(COLD, 0.3), 0)
			end
		end
		-- where its foot meets the water: steam, thrown forward
		if t < 13.4 then
			for i = 1, many(74) do
				local ui = floor(h(i, 31) * NU)
				local p = skin[ui * (NV + 1) + NV + 1]
				local s = (now * 1.5 + h(i, 32)) % 1
				local z = (8 + 22 * s) * (0.6 + 0.7 * h(i, 33)) * (0.4 + 0.6 * crestH(now) / 76)
				-- (it keeps clear of the Hunter)
				local side = if abs(p.X) < 40 then 0.45 else 1
				local at, gone = X.blown(V(p.X, 2 + 22 * s * side, p.Z + 5 + 14 * s * side), i * 7)
				if at then
					X.steam.add(CF(at) * CFrame.Angles(s * 3 + i, i, s), V(z * 1.2, z, z) * side, F.mix(rgb(176, 146, 146), rgb(255, 140, 60), 0.85 * (1 - s)), clamp(0.16 + 0.84 * E.into(s) + gone, 0, 1))
				end
			end
		end
	end

	-- its toes: before the wave stands over them, the lava has run ahead as far as their rock. Gone cold it is the
	-- shore they stand on
	local toeN = many(86)
	local function toes(t: number)
		if t < 12.14 then
			return
		end
		for i = 1, toeN do
			local s = (i - 0.5) / toeN -- (0 at the Hunter's rock, 1 under the wave)
			local k = hs(i, 41)
			local p = V(1.5 + 9 * s + k * (7 + 27 * s ^ 1.2), -0.95 + 0.7 * s, F.lerp(-6.5, -50, s) + 2.4 * hs(i, 42) + 3 * k * k)
			local grown = E.io((t - 12.14 - 0.24 * (1 - s) - 0.05 * h(i, 43)) / 0.13)
			if grown > 0.01 then
				local z = 5.2 + 7 * s + 3.4 * h(i, 44)
				local size = V(z * 1.25, z * (0.3 + 0.14 * h(i, 45)) * (1 - 0.4 * k * k) * (0.3 + 0.7 * grown), z * (1.1 + 0.5 * h(i, 46)) * grown)
				local cf = CF(p) * CFrame.Angles(0, 0.5 * hs(i, 47), 0)
				local cool = clamp((t - X.cold(p)) / 0.12, 0, 1)
				if cool < 1 then
					lump.add(cf, size * (1 - 0.06 * cool), F.ramp(HOT, clamp(0.34 + 0.4 * h(i, 48) - 0.2 * (1 - grown), 0, 1)), 0)
				end
				if cool > 0 then
					cold.add(cf, size * (0.94 + 0.06 * cool), F.mix(rgb(176, 176, 190), rgb(238, 238, 252), h(i, 49)), 0)
				end
			end
		end
	end

	local lamps = { kit:light(), kit:light() }
	function X.fire(t: number)
		lightning(t)
		cracks(t)
		mountain(t)
		clouds(t)
		hush(t)
		run(t)
		fountain(t)
		column(t)
		meteors(t)
		breach(t)
		wave(t)
		toes(t)
		-- the light of it on the Hunter
		local k = F.bump(8.5, 8.55, 12.5, 12.75, t) * (0.8 + 0.12 * sin(t * 17) + 0.08 * sin(t * 31)) + 2.2 * F.hit(t - 8.5, 0.2)
		if k > 0.02 and t < 13 then
			lamps[1]:set(V(-2, 9, -15), rgb(255, 128, 48), 1.5 * k + 2.4 * F.bump(11.8, 12.4, 12.5, 12.65, t), 46)
			lamps[2]:set(V(9, 7, -9), rgb(255, 150, 70), 0.9 * k, 30)
		else
			lamps[1]:off()
			lamps[2]:off()
		end
	end
end
return Fire
