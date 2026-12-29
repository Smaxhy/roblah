--!native
--!optimize 2
--[[
	WHAT COMES OUT OF THE WINGS AND GOES BACK INTO THEM: the feathers that sweep the plain into lands, the
	streams that fly into the back, the light in the bud, the great opening, the wheel of six materials, the
	wall of wind, the last feathers.
		Crown.new(X) -> X.crown(t)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Wings = require(script.Parent:WaitForChild("Wings"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, rad, floor, sqrt, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.rad, math.floor, math.sqrt, math.exp
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local WHITE = C3(1, 1, 1)

local Crown = {}
function Crown.new(X: any)
	local kit, KIND, GLOW, low = X.kit, X.KIND, X.GLOW, X.low
	local dir, angle = X.dir, X.landAngle
	local SLOT = Wings.SLOT
	local function many(n: number): number
		return math.ceil(n * X.n)
	end
	local plume = X.pile({ mesh = "plume", n = 1500, mat = "SmoothPlastic", cast = false })
	local lit = X.pile({ mesh = "plume", n = 460, mat = "Neon", cast = false })
	local TINT = {
		sand = { rgb(232, 188, 118), rgb(255, 230, 176) }, water = { rgb(44, 142, 206), rgb(150, 224, 246) }, ice = { rgb(170, 220, 248), rgb(240, 252, 255) },
		fire = { rgb(255, 96, 22), rgb(255, 206, 84) }, leaf = { rgb(92, 178, 62), rgb(255, 178, 206) }, stone = { rgb(86, 78, 104), rgb(168, 96, 255) },
	}
	-- (nothing may cover the lens: what comes too near gets small)
	local function near(p: Vector3): number
		return clamp(((p - X.eye).Magnitude - 6) / 13, 0, 1)
	end
	local function feather(kind: string, id: number, cf: CFrame, s: number, clear: number)
		s *= near(cf.Position)
		if s < 0.05 then
			return
		end
		local c = F.mix(TINT[kind][1], TINT[kind][2], h(id, 91))
		local glows = kind == "fire" or (h(id, 92) < 0.13)
		local pool = if glows then lit else plume
		pool.add(cf, V(s * 1.15, s, s), if glows then F.times(if kind == "fire" then c else GLOW[kind], 0.7) else c, clear)
	end
	-- a piece of a land's own stuff, its long side along +Y of cf
	local function chunk(kind: string, id: number, cf: CFrame, s: number, clear: number?, bright: number?)
		s *= near(cf.Position)
		if s < 0.05 then
			return
		end
		local n = h(id, 93)
		local c
		if kind == "sand" then
			c = F.mix(rgb(196, 138, 74), rgb(255, 220, 150), n)
			if bright then
				c = F.mix(c, WHITE, 0.4 * bright)
			end
			X.storm.add(cf, V(s * 0.95, s * 1.35, s * 0.95), c, clear)
		elseif kind == "water" then
			c = F.mix(rgb(40, 150, 200), rgb(170, 236, 246), n)
			if n > 0.62 then
				X.foam.add(cf, V(s * 0.62, s * 0.9, s * 0.62), F.mix(rgb(206, 240, 246), WHITE, bright or 0), clear)
			else
				X.jet.add(cf * CF(0, -s, 0), V(s * 3.2, s * 2.1, s * 3.6), if bright then F.mix(c, WHITE, 0.5 * bright) else c, max(clear or 0, 0.1))
			end
		elseif kind == "ice" then
			c = F.mix(rgb(140, 208, 246), rgb(238, 251, 255), n)
			X.splint.add(cf * CF(0, -s, 0), V(s * 1.9, s * 2.1, s * 2.2), if bright then F.mix(c, WHITE, 0.6 * bright) else c, max(clear or 0, 0.05))
		elseif kind == "fire" then
			c = F.ramp({ rgb(255, 226, 120), rgb(255, 150, 38), rgb(240, 74, 20) }, n)
			X.flames.add(cf * CF(0, -s * 0.8, 0), V(s * 2.3, s * 2.2, s * 2.6), if bright then F.mix(c, rgb(255, 240, 180), 0.6 * bright) else c, max(clear or 0, 0.08))
		elseif kind == "leaf" then
			if n > 0.72 then
				c = F.mix(rgb(84, 168, 56), rgb(170, 222, 96), h(id, 94))
			else
				c = F.ramp(X.PINK, h(id, 94))
			end
			X.petal.add(cf, V(s, s * 1.15, s), if bright then F.mix(c, WHITE, 0.45 * bright) else c, clear)
		else
			c = F.mix(rgb(62, 57, 74), rgb(116, 108, 134), n)
			if n > 0.7 then
				X.lavaDrop.add(cf, V(s * 0.34, s * 0.7, s * 0.34), F.mix(GLOW.stone, WHITE, 0.2 + 0.5 * (bright or 0)), max(clear or 0, 0.05))
			else
				X.rubble.add(cf, V(s * 0.95, s * 1.1, s * 0.95), if bright then F.mix(c, GLOW.stone, 0.6 * bright) else c, clear)
			end
		end
	end

	-- ═════ 4.15: THE WINGS SHATTER, THE FEATHERS SWEEP THE PLAIN ═════
	local FRONT = { sand = X.storm, water = X.foam, ice = X.foam, fire = X.ash, leaf = X.storm, stone = X.ash }
	local DUST = { sand = rgb(226, 176, 108), water = rgb(196, 234, 240), ice = rgb(222, 238, 250), fire = rgb(120, 52, 36), leaf = rgb(170, 190, 120), stone = rgb(120, 108, 144) }
	local function shatter(t: number)
		if t < 4.15 or t > 6 then
			return
		end
		for k, kind in KIND do
			local t0 = 4.17 + 0.08 * (k - 1)
			if t < t0 then
				break
			end
			local n = many(215)
			for i = 1, n do
				local id = k * 1000 + i
				local lag = 0.02 + 0.42 * (i / n) ^ 1.3
				local r = X.front(k, t - lag) * (0.8 + 0.4 * h(id, 1))
				if r < 1.5 or r > 900 then
					continue
				end
				local w = angle(k) + 0.53 * hs(id, 2)
				local y = 2 + (3 + 11 * h(id, 3)) * min(1, r / 9) + r * 0.09 * h(id, 4) + 1.6 * sin(t * 7 + i)
				local s = (1.7 + 1.5 * h(id, 5)) * (0.5 + 0.5 * min(1, r / 14)) * (1 + r * 0.017)
				local p = dir(w) * r + V(0, y, 0)
				local a = t - t0
				local cf = CFrame.lookAt(p, p + dir(w)) * CFrame.Angles(a * (7 + 6 * h(id, 6)), a * 5 * hs(id, 7), i)
				feather(kind, id, cf, s, 0.05 + 0.9 * E.into(F.span(420, 900, r)))
			end
			-- and what they raise from the floor as they go
			local r = X.front(k, t)
			if r > 3 and r < 1400 then
				local pool = FRONT[kind]
				local m = if low then 5 else 11
				for ring = 0, 1 do
					local rr = r * (1 - 0.24 * ring)
					for i = 1, m do
						local id = k * 50 + i + ring * 20
						local w = angle(k) + ((i - 0.5) / m - 0.5) * 1.08 + 0.05 * hs(id, 1)
						local s = rr * 0.2 * (0.7 + 0.6 * h(id, 2)) + 1.2
						pool.add(CF(dir(w) * rr + V(0, s * 0.2, 0)) * CFrame.Angles(-t * 5 + id, w, id), V(s * 1.25, s * 0.85, s), F.mix(DUST[kind], WHITE, 0.2 * h(id, 3)), 0.3 + 0.35 * ring + 0.35 * F.span(500, 1400, r))
					end
				end
			end
		end
	end

	-- ═════ 8.25 .. 11.1: THE STREAMS ═════
	local TURN = { 1, -1, 1, -1, 1, -1 }
	local TIME = 0.92
	local function streamAt(k: number, u: number, t: number): Vector3
		local slot = SLOT[KIND[k]]
		local back = X.back * V(slot.side * 0.4, 0.62 - (slot.tier - 1) * 0.62, 0.2)
		local mid = X.root.Position
		local yaw = X.yaw
		local a0 = angle(k)
		-- (round to the back, most of a turn, always the same way)
		local a1 = yaw + pi
		local d = (a1 - a0) % (2 * pi)
		if TURN[k] < 0 then
			d -= 2 * pi
		end
		if abs(d) < 2.4 then
			d += 2 * pi * TURN[k]
		end
		local w = a0 + d * E.io(min(1, u * 1.04)) ^ 1.25
		local r = 104 * (1 - u) ^ 2.3 + 15.5 * (4 * u * (1 - u)) ^ 0.8 * (1 - 0.25 * u)
		local y = F.lerp(20, back.Y, E.io(u))
		-- beside, above and below the Hunter; never across the face
		local front = max(0, cos(w - yaw))
		y += front * (if k % 2 == 0 then 11 else -10) * F.span(60, 22, r) + 5.5 * sin(w * 2 + k) * F.span(1, 0.75, u) * F.span(0, 0.2, u)
		local p = V(mid.X, 0, mid.Z) + dir(w) * r + V(0, y, 0)
		return p:Lerp(back, E.into3(F.span(0.72, 1, u)))
	end
	local band = {}
	for i = 1, if low then 6 else 15 do
		band[i] = kit:beam({ emission = 0.05, fade = 0.1 })
	end
	local mote = {}
	for k = 1, 6 do
		mote[k] = kit:emitter({ tex = if KIND[k] == "sand" then "smoke" else "glow", color = F.mix(GLOW[KIND[k]], WHITE, 0.15), size = { { 0, if k == 1 then 3 else 1.8 }, { 1, 0.3 } }, clear = { { 0, 0.35 }, { 1, 1 } }, life = { 0.35, 0.8 }, speed = { 0, 5 }, spread = { 180, 180 }, emission = if k == 1 then 0.2 else 0.6 })
	end
	local function streams(t: number)
		local used = 0
		for k, kind in KIND do
			local t0 = X.BORN[k] - TIME * 0.93
			local n = many(({ sand = 190, water = 120, ice = 130, fire = 120, leaf = 190, stone = 110 })[kind])
			local long = 1.05 -- (how long the land gives)
			local e = mote[k]
			if t < t0 or t > t0 + long + TIME then
				e.rate = 0
				continue
			end
			for i = 1, n do
				local id = k * 300 + i
				local u = (t - t0 - long * (i / n)) / TIME
				if u <= 0 or u >= 1 then
					continue
				end
				u = u ^ 1.12
				local p = streamAt(k, u, t)
				local q = streamAt(k, min(1, u + 0.02), t)
				local v = q - p
				if v.Magnitude < 1e-3 then
					continue
				end
				local loose = (3.4 * (1 - u) + 0.5) * (0.3 + 0.9 * h(id, 8))
				local o = hv(id) * loose
				local s = (1 + 2.1 * h(id, 1) ^ 2) * (0.55 + 0.6 * (1 - u)) * min(1, u * 9)
				chunk(kind, id, F.along(p + o, v.Unit + hv(id + 7) * 0.3, hv(id + 3)) * CFrame.Angles(0, t * 6 + i, 0), s, 0)
			end
			-- its core: one long band from its tail to its head
			local head, tail = min(1, ((t - t0) / TIME)) ^ 1.12, max(0, ((t - t0 - long) / TIME)) ^ 1.12
			local parts = if low then 2 else 5
			for i = 1, parts do
				local u0, u1 = F.lerp(tail, head, (i - 1) / parts), F.lerp(tail, head, i / parts)
				used += 1
				if band[used] and u1 - u0 > 0.01 then
					local p0, p1 = streamAt(k, u0, t), streamAt(k, u1, t)
					local e0 = (streamAt(k, min(1, u0 + 0.01), t) - p0) / 0.01 * (u1 - u0) / 3
					local e1 = (p1 - streamAt(k, max(0, u1 - 0.01), t)) / 0.01 * (u1 - u0) / 3
					local w0, w1 = 0.6 + 6 * sin(clamp((u0 - tail) / max(0.01, head - tail), 0, 1) * pi) ^ 0.6 * (1 - 0.6 * u0), 0.6 + 6 * sin(clamp((u1 - tail) / max(0.01, head - tail), 0, 1) * pi) ^ 0.6 * (1 - 0.6 * u1)
					-- (where it passes the lens it thins out: a band that near is a sheet over the whole picture)
					local near = math.huge
					for q = 0, 4 do
						near = min(near, (streamAt(k, F.lerp(u0, u1, q / 4), t) - X.eye).Magnitude)
					end
					local seen = F.span(9, 24, near)
					band[used]:set(p0, p1, e0, e1, w0 * (0.3 + 0.7 * seen), w1 * (0.3 + 0.7 * seen), F.mix(DUST[kind], GLOW[kind], 0.6), 1 - 0.22 * seen)
				end
			end
			local u = clamp((t - t0) / TIME, 0, 0.97)
			e.at = CF(streamAt(k, if u < 0.96 then u else 0.35 + 0.6 * ((t * 3) % 1), t))
			e.rate = 120
		end
		for i = used + 1, #band do
			band[i]:off()
		end
	end

	-- ═════ 11.4 .. 12.6: LIGHT IN THE BUD, THE LAST BREATH ═════
	local leak = {}
	for i = 1, if low then 7 else 15 do
		leak[i] = kit:beam({ emission = 0.7, fade = 0.12 })
	end
	local heart = kit:emitter({ tex = "glow", color = rgb(255, 240, 214), size = { { 0, 9 }, { 1, 13 } }, clear = { { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } }, life = { 0.2, 0.35 }, speed = { 0, 0.5 }, spread = { 180, 180 }, emission = 0.8 })
	local function breath(t: number)
		local closed = F.bump(11.75, 12.2, 12.6, 12.61, t)
		if closed <= 0 then
			heart.rate = 0
			if t > 11 and t < 13 then
				for _, b in leak do
					b:off()
				end
			end
			return
		end
		local suck = E.into(F.span(12.28, 12.58, t))
		local mid = X.back.Position + V(0, -2, 0)
		local tremble = V(hs(floor(t * 60), 1), hs(floor(t * 60), 2), hs(floor(t * 60), 3)) * 0.18 * suck
		X.spark.add(CF(mid + tremble), V(5.5, 15, 5.5) * (0.6 + 0.5 * closed + 0.12 * suck), F.mix(rgb(255, 196, 120), rgb(255, 250, 240), suck), 0.25 * (1 - suck))
		heart.at = CF(mid)
		heart.rate = 26 * closed + 40 * suck
		X.key:set(mid + (X.eye - mid).Unit * 9, F.mix(rgb(255, 190, 120), WHITE, suck), 1.4 * closed + 3 * suck, 40)
		for i, b in leak do
			local d = (hv(i * 3) * V(1, 0.75, 1)).Unit
			local w = t * 0.35 * (if i % 2 == 0 then 1 else -1)
			d = CFrame.Angles(0, w, 0) * d
			local long = (9 + 11 * h(i, 2)) * (0.45 + 0.75 * suck) * closed
			b:set(mid + d * 4, mid + d * (4 + long), d, d, 0.35, 2.4 + 2 * suck, F.mix(GLOW[KIND[i % 6 + 1]], rgb(255, 246, 226), 0.35 + 0.5 * suck), 1 - (0.3 + 0.36 * suck) * closed)
		end
		-- threads of all six rush in
		for k, kind in KIND do
			for i = 1, many(44) do
				local id = k * 200 + i
				local t0 = 12.16 + 0.24 * h(id, 1)
				local u = (t - t0) / 0.24
				if u > 0 and u < 1 then
					local go = E.into(u)
					local w = angle(k) + 0.42 * hs(id, 2) + 0.9 * go * TURN[k]
					local r = 150 * (1 - go) + 3
					local p = dir(w) * r + V(0, F.lerp(4 + 40 * h(id, 3), mid.Y, go) + 6 * sin(u * pi), 0)
					local d = (mid - p).Unit
					chunk(kind, id, F.along(p, d + hv(id) * 0.1, V(0, 1, 0)), (1.4 + 2.2 * h(id, 4)) * (1 - 0.5 * go), 0, 0.5 * go)
				end
			end
		end
	end

	-- ═════ 12.6: THE GREAT OPENING ═════
	local fans, shaft = {}, {}
	for i = 1, 6 * (if low then 2 else 5) do
		fans[i] = kit:beam({ emission = 0.45, fade = 0.3 })
	end
	for i = 1, if low then 5 else 12 do
		shaft[i] = kit:beam({ emission = 0.4, fade = 0.25 })
	end
	local core = kit:emitter({ tex = "glow", color = rgb(255, 246, 232), size = { { 0, 24 }, { 1, 60 } }, clear = { { 0, 0.3 }, { 1, 1 } }, life = { 0.09, 0.14 }, speed = { 0, 1 }, spread = { 180, 180 }, emission = 0.85 })
	local star = {}
	for k = 1, 6 do
		star[k] = kit:emitter({ tex = "star", color = F.mix(GLOW[KIND[k]], WHITE, 0.2), size = { { 0, 0.4 }, { 0.15, 2.8 }, { 0.6, 2 }, { 1, 0 } }, clear = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.8, 1.9 }, speed = { 50, 170 }, ball = true, spread = { 180, 180 }, drag = 1.8, accel = V(0, -7, 0), emission = 0.75 })
	end
	local FAN = { { 1, 77 }, { 1, 31 }, { 1, -8 }, { -1, 77 }, { -1, 31 }, { -1, -8 } }
	local OF = { "ice", "leaf", "sand", "fire", "water", "stone" }
	local function opening(t: number)
		local a = t - 12.6
		if a < 0 or t > 15.8 then
			return
		end
		local back = X.back
		local mid = back.Position
		if X.once("open", 12.6) then
			core.at = CF(mid)
			core:burst(1)
			for k = 1, 6 do
				star[k].at = CF(mid)
				star[k]:burst(72)
			end
		end
		if a < 0.1 then
			X.spark.add(CF(mid), 5 + 110 * a, WHITE, 0.15 + 7 * a)
		end
		-- fans of light between the wings, one for each
		local shine = E.out(a / 0.06) * (0.42 * F.hit(a, 0.3) + 0.09 * F.bump(12.6, 12.7, 13.9, 14.3, t) + 0.12 * X.flare)
		local each = #fans / 6
		for i, b in fans do
			local f = FAN[floor((i - 1) / each) + 1]
			local j = (i - 1) % each
			local kind = OF[floor((i - 1) / each) + 1]
			local el = rad(f[2] + (j - (each - 1) / 2) * 6.4 + 2 * sin(t * 1.3 + i))
			local d = back:VectorToWorldSpace(V(cos(el) * f[1], sin(el), 0.22))
			local long = (150 + 40 * h(i, 1)) * E.out3(a / 0.28)
			if shine > 0.02 and t < 14.4 then
				b:set(mid + d * 15, mid + d * (15 + long), d, d, 2.6, 10, F.mix(GLOW[kind], WHITE, 0.12), 1 - min(0.7, shine) * (0.65 + 0.35 * h(i, 2)))
			else
				b:off()
			end
		end
		-- two rings of pressure: one over the lands, one upright
		local r1 = (a - 0.02) / 1.1
		if r1 > 0 and r1 < 1 then
			local w = 10 + 1100 * E.into(r1) ^ 0.8
			X.ring(CF(0, 3 + w * 0.012, 0), w, 60 + w * 0.3, rgb(255, 226, 196), r1)
		end
		local r2 = a / 0.6
		if r2 > 0 and r2 < 1 then
			local w = 8 + 150 * E.out(r2)
			X.ring(CF(mid) * back.Rotation * CFrame.Angles(pi / 2, 0, 0), w, 40, rgb(255, 232, 206), r2)
		end
		-- the ring lifts what lies on the lands
		if a > 0.03 and a < 0.85 then
			local w = 8 + 620 * E.into(a / 0.85) ^ 0.85
			for i = 1, many(60) do
				local g = i / many(60) * 2 * pi
				local k = floor(((g - X.L0) / (pi / 3) + 0.5) % 6) + 1
				local s = w * 0.13 * (0.7 + 0.6 * h(i, 5)) + 3
				FRONT[KIND[k]].add(CF(dir(g) * w + V(0, s * 0.2 - 3, 0)) * CFrame.Angles(-t * 6 + i, g, i), V(s * 1.4, s * 0.7, s), F.mix(DUST[KIND[k]], WHITE, 0.25), 0.35 + 0.65 * (a / 0.85) ^ 2)
			end
		end
		-- light falls through the hole in the clouds
		local open = F.bump(12.75, 13.15, 14.3, 15.1, t)
		for i, b in shaft do
			if open > 0.01 then
				-- (they fall behind the Hunter, never across them)
				local w = X.yaw + pi + 1.25 * hs(i, 13)
				local r = 60 + 150 * h(i, 11)
				local top = V(cos(w) * r * 0.55 - 60, 330, sin(w) * r * 0.55)
				b:set(top, V(cos(w) * r, -6, sin(w) * r), V(0, -1, 0), V(0, -1, 0), 9, 10, rgb(255, 226, 184), 1 - open * (0.06 + 0.09 * h(i, 12)) * (0.8 + 0.2 * sin(t * 1.7 + i)))
			else
				b:off()
			end
		end
		-- feathers and sparks of all six, out past the lens
		if t < 14.6 then
			for k, kind in KIND do
				local slot = SLOT[kind]
				for i = 1, many(165) do
					local id = 7000 + k * 400 + i
					local late = if i % 3 == 0 then 0.6 + 0.02 * k elseif i % 5 == 0 then 1.1 else 0.03 * h(id, 1)
					local b = a - late
					if b <= 0 or b > 1.5 then
						continue
					end
					local el = rad(({ 50, 11, -27 })[slot.tier] + 34 * hs(id, 2))
					local d = back:VectorToWorldSpace((V(cos(el) * slot.side, sin(el), 0.75 * hs(id, 3) - 0.4)).Unit)
					local v = 70 + 150 * h(id, 4)
					local go = v * (1 - exp(-1.5 * b)) / 1.5
					local start = if late > 0.1 then 14 + 30 * h(id, 5) else 4
					local p = mid + d * (start + go) - V(0, 7 * b * b, 0) + V(sin(b * 4 + i), cos(b * 3 + i), 0) * b * 2
					local cf = F.along(p, d + hv(id) * (0.25 + b * 0.8), hv(id + 1)) * CFrame.Angles(0, b * 9, 0) * CFrame.Angles(b * 3 * hs(id, 6), 0, 0)
					local s = (2 + 2.4 * h(id, 7)) * min(1, b * 14)
					feather(kind, id, cf, s, 0.02 + 0.98 * E.into3(b / 1.5))
				end
			end
		end
	end

	-- ═════ 12.9: THE WHEEL ═════
	local spinA = F.at({ { 12.9, 0 }, { 13.2, 0.3 }, { 13.45, 0.68 }, { 13.7, 1.15 }, { 13.95, 1.95 }, { 14.2, 3.25 }, { 14.4, 4.4 } })
	local slots = {}
	do
		local id = 0
		-- the great ring: a sixth of each, three rows deep; two inner rings that turn against each other
		for _, ring in { { r = 59, each = 34, row = 3, wide = 4.2, s = 8.2, way = 1, arcs = 6, t0 = 12.9, span = 0.62 }, { r = 44.5, each = 10, row = 1, wide = 0, s = 4.6, way = -1.5, arcs = 12, t0 = 13.12, span = 0.42 }, { r = 35, each = 7, row = 1, wide = 0, s = 3.1, way = 2, arcs = 12, t0 = 13.26, span = 0.4 } } do
			local n = many(ring.each)
			for arc = 1, ring.arcs do
				local k = (arc - 1) % 6 + 1
				for i = 1, n do
					id += 1
					local row = (i - 1) % ring.row - (ring.row - 1) / 2
					table.insert(slots, { id = id, k = k, a = ((arc - 1) + (i - 0.5) / n) / ring.arcs * 2 * pi, r = ring.r + row * ring.wide + 1.4 * hs(id, 1), z = 2.4 * hs(id, 2), s = ring.s * (0.75 + 0.5 * h(id, 3)) * (if KIND[k] == "leaf" then 0.62 else 1), way = ring.way, t0 = ring.t0 + ring.span * (i / n), inner = ring.arcs > 6 })
				end
			end
		end
	end
	X.wheelSlots = #slots
	local halo = kit:emitter({ tex = "glow", color = rgb(255, 224, 190), size = { { 0, 5 }, { 1, 9 } }, clear = { { 0, 0.9 }, { 0.4, 0.82 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 0, 3 }, spread = { 180, 180 }, emission = 0.5 })
	-- the wall it turns into: where slot p is, at time t
	local function wallSlot(p: any, t: number): (Vector3, Vector3, number)
		local W = X.wall(t)
		local w = p.a + 0.5 * hs(p.id, 5) + 0.12 * (t - 14.2)
		local tall = 46 + W * 0.09
		local swirl = t * 5 + p.id
		local y = tall * (0.04 + 0.96 * h(p.id, 6)) * E.out(F.span(14.25, 14.38, t))
		local r = max(3, W * (1 + 0.07 * hs(p.id, 7)) + 5 * sin(swirl) - 0.16 * y)
		return dir(w) * r + V(0, y + 3 * cos(swirl) - 4, 0), dir(w), W
	end
	local function wheel(t: number)
		if t < 12.88 or t > 15.45 then
			halo.rate = 0
			return
		end
		local back = X.back
		local flat = back.LookVector
		flat = V(flat.X, 0, flat.Z).Unit
		-- (upright behind the wings, whatever the body does)
		local mid = V(0, X.root.Position.Y + 5, 0) - flat * 19
		local right = V(0, 1, 0):Cross(-flat)
		local frame = CFrame.fromMatrix(mid, right, V(0, 1, 0), -flat)
		local turn = spinA(t)
		local tight = 1 - 0.09 * E.io(F.span(13.75, 14.12, t))
		local flare = X.flare
		local fall = E.into(F.span(14.19, 14.3, t))
		local tips = {}
		for _, p in slots do
			local kind = KIND[p.k]
			local b = (t - p.t0) / 0.42
			if b <= 0 then
				continue
			end
			local w = p.a + turn * p.way
			local wob = 0.8 * sin(t * 3 + p.id)
			local at = frame * V(cos(w) * (p.r * tight + wob), sin(w) * (p.r * tight + wob), p.z)
			local tangent = frame:VectorToWorldSpace(V(-sin(w), cos(w), 0)) * (if p.way > 0 then 1 else -1)
			local radial = frame:VectorToWorldSpace(V(cos(w), sin(w), 0))
			local s = p.s * (1 + 0.16 * flare)
			local d = tangent
			if kind == "ice" then
				d = (tangent * 0.45 + radial * (if p.id % 2 == 0 then 1 else -0.6)).Unit
			elseif kind == "fire" then
				d = (radial * 0.5 - tangent).Unit
			end
			if b < 1 then
				-- out of the tip of its wing, round behind the Hunter, into its place
				if not tips[p.k] then
					tips[p.k] = X.tip(p.k, t)
				end
				local rel = frame:PointToObjectSpace(tips[p.k])
				local r0, w0 = sqrt(rel.X * rel.X + rel.Y * rel.Y), math.atan2(rel.Y, rel.X)
				local dw = (w - w0 + pi) % (2 * pi) - pi
				local g = E.io(b)
				local rr = F.lerp(r0, p.r, g) + 9 * sin(g * pi)
				local ww = w0 + dw * g
				local pp = frame * V(cos(ww) * rr, sin(ww) * rr, F.lerp(rel.Z, p.z, E.out(b)))
				d = (d * g + frame:VectorToWorldSpace(V(-sin(ww), cos(ww), 0.2)) * ((1 - g) * (if dw > 0 then 1 else -1))).Unit
				at = pp
				s *= 0.35 + 0.65 * g
			end
			if fall > 0 then
				local q, out, W = wallSlot(p, t)
				at = at:Lerp(q, fall)
				d = (d:Lerp(V(0, 1, 0) + out * 0.4 + tangent * 0.4, fall)).Unit
				s = F.lerp(s, (p.s * 0.75 + W * 0.02) * (1 - 0.65 * F.span(900, 3000, W)), fall)
				if W > 2900 then
					continue
				end
			end
			chunk(kind, p.id, F.along(at, d, hv(p.id)) * CFrame.Angles(0, t * 2 + p.id, 0), s, if t > 15.1 then F.span(15.1, 15.4, t) else 0, 0.75 * flare + 0.12)
		end
		-- a breath of light round it
		if t < 14.2 then
			local w = t * 9
			halo.at = frame * CF(cos(w) * 58, sin(w) * 58, 1)
			halo.rate = 90 * F.span(13, 13.6, t)
		else
			halo.rate = 0
		end
	end

	-- ═════ 13.7: IT GATHERS ═════ lightning between the points, everything loose is dragged upwards
	local bolt = {}
	for i = 1, if low then 12 else 30 do
		bolt[i] = kit:beam({ emission = 0.75, fade = 0 })
	end
	local PAIR = { { 3, 4 }, { 3, 5 }, { 4, 2 }, { 5, 1 }, { 2, 6 }, { 3, 4 } }
	local function gather(t: number)
		local on = t > 13.72 and t < 14.22
		local used = 0
		if on then
			local tick = floor(t * 24)
			for n, q in PAIR do
				if h(tick, n) < 0.72 then
					local a, b = X.tip(q[1], t), X.tip(q[2], t)
					local last = a
					local bits = if low then 2 else 5
					for i = 1, bits do
						local p = a:Lerp(b, i / bits)
						if i < bits then
							p += hv(tick * 7 + n * 13 + i) * (a - b).Magnitude * 0.13
						end
						used += 1
						if bolt[used] then
							bolt[used]:set(last, p, V(0, 0.01, 0), V(0, 0.01, 0), 1.5, 1.5, F.mix(GLOW[KIND[q[1]]], WHITE, 0.45), 0.08)
						end
						last = p
					end
				end
			end
			for i = 1, many(150) do
				local id = 5000 + i
				local a = (t - 13.68 - 0.3 * h(id, 1)) / 0.5
				if a > 0 and a < 1 then
					local w = h(id, 2) * 2 * pi + a * 2.6
					local k = floor(((w - X.L0) / (pi / 3) + 0.5) % 6) + 1
					local r = (16 + 80 * h(id, 3)) * (1 - 0.35 * a)
					chunk(KIND[k], id, F.along(dir(w) * r + V(0, -5 + 74 * a * a, 0), V(0, 1, 0) + hv(id) * 0.5, hv(id + 1)), (1.2 + 2.6 * h(id, 4)) * min(1, a * 6), 0)
				end
			end
		end
		for i = used + 1, #bolt do
			bolt[i]:off()
		end
	end

	-- ═════ 14.2: THE WALL OF WIND ═════
	local flash = kit:pool({ shape = "block", n = 24, mat = "Neon", cast = false, fixed = true })
	local veils = {}
	for i = 1, 6 do
		veils[i] = kit:beam({ emission = 0.12, fade = 0.02 })
	end
	local blow = kit:emitter({ tex = "smoke", color = rgb(236, 226, 214), size = { { 0, 5 }, { 0.5, 12 }, { 1, 20 } }, clear = { { 0, 0.75 }, { 0.4, 0.8 }, { 1, 1 } }, life = { 0.5, 0.9 }, speed = { 120, 230 }, side = true, spread = { 180, 22 }, drag = 0.6, spin = { -60, 60 }, emission = 0.15, box = V(8, 14, 8) })
	local function wind(t: number)
		local W = X.wall(t)
		if W > 0 and t < 15.6 then
			if X.once("blow", 14.27) then
				blow.at = CF(0, 12, 0)
				blow:burst(150)
			end
			local tall = 48 + W * 0.09
			local grow = E.out(F.span(14.25, 14.38, t))
			local gone = F.span(1500, 3300, W)
			if gone < 1 then
				for layer = 0, 2 do
					local n = many(({ 58, 50, 42 })[layer + 1])
					for i = 1, n do
						local id = layer * 100 + i
						local w = (i + 0.5 * layer) / n * 2 * pi + 0.06 * hs(id, 1) + t * 0.2
						local k = floor(((w - X.L0) / (pi / 3) + 0.5) % 6) + 1
						local c = F.mix(DUST[KIND[k]], GLOW[KIND[floor(h(id, 2) * 6) % 6 + 1]], 0.42 * h(id, 3))
						-- it rolls: up the front, over, and it is torn: some tower, some hardly rise
						local torn = 0.55 + 0.75 * h(id, 4)
						local s = (13 + W * 0.115) * (0.75 + 0.5 * h(id, 5))
						local y = tall * (0.12 + 0.4 * layer) * torn * grow
						local r = W * (1 - 0.05 * layer + 0.05 * hs(id, 6)) - layer * 3
						local inner = 0.35 + 0.65 * h(id, 7)
						FRONT[KIND[k]].add(CF(dir(w) * max(2, r) + V(0, y - 3, 0)) * CFrame.Angles(0, w, 0) * CFrame.Angles(t * 6 + id, id, 0), V(s * 1.15, s * (0.8 + 0.3 * layer), s * 0.9), F.mix(c, rgb(255, 240, 214), 0.28 * inner * (if layer == 0 then 1 else 0.5)), clamp(0.08 + 0.2 * layer + gone * 0.9, 0, 1))
					end
				end
			end
			-- feathers of all six colors in it, and pieces of the lands close past the lens
			if W < 2600 then
				for i = 1, many(330) do
					local id = 9000 + i
					local k = i % 6 + 1
					local w = h(id, 1) * 2 * pi + 0.5 * (t - 14.2)
					local y = tall * 1.1 * h(id, 2) * grow
					local r = W * (0.9 + 0.17 * h(id, 3)) + 4 * sin(t * 6 + i)
					local s = (2.2 + 2.6 * h(id, 4)) * (1 + W * 0.009)
					feather(KIND[k], id, CF(dir(w) * r + V(0, y - 2, 0)) * CFrame.Angles(t * 9 + i, t * 7 * hs(id, 5), i), s, 0.04 + 0.9 * gone)
				end
			end
			local a = t - 14.24
			if a > 0 and a < 1.05 then
				local eye = X.eye
				for i = 1, many(110) do
					local id = 12000 + i
					local b = a - 0.42 * h(id, 1)
					if b > 0 and b < 0.62 then
						local k = i % 6 + 1
						local aim = (V(eye.X, 0, eye.Z).Unit + dir(h(id, 2) * 2 * pi) * 0.34).Unit
						local y = 6 + (eye.Y - 6) * (b / 0.55) * (0.55 + 0.75 * h(id, 3))
						local p = aim * (12 + 235 * b) + V(0, y, 0)
						-- (never onto the lens itself)
						if (p - eye).Magnitude > 9 then
							chunk(KIND[k], id, CF(p) * CFrame.Angles(b * 12 + i, b * 9 * hs(id, 5), i), 2 + 3.4 * h(id, 4), E.into3(b / 0.62))
						end
					end
				end
			end
		end
		-- it runs into the horizon and flashes there, all round, in six colors
		local b = (t - 15.02) / 0.58
		if b <= 0 or b >= 1 then
			for i = 1, 24 do
				flash:off(i)
			end
			for _, v in veils do
				v:off()
			end
			return
		end
		-- (a thin bright line, and light standing on it, soft towards the sky)
		local up = min(1, b * 5) * (1 - 0.7 * max(0, b - 0.3))
		local gone = 1.6 * max(0, b - 0.4) ^ 1.3
		for q = 0, 23 do
			local w = (q + 0.5) / 24 * 2 * pi
			local c = GLOW[KIND[floor(((w - X.L0) / (pi / 3) + 0.5) % 6) + 1]]
			local p = dir(w) * 1330 + V(0, 3, 0)
			flash:set(q + 1, CFrame.lookAt(p, p + dir(w)), V(2 * 1331 * math.tan(pi / 24), 12 * up, 1), F.mix(c, WHITE, 0.25), clamp(0.2 + gone, 0, 1))
		end
		for k = 1, 6 do
			local w, half = angle(k), pi / 6 * 1.045
			local a0, a1 = dir(w - half) * 1345, dir(w + half) * 1345
			local bend = 4 / 3 * math.tan(half / 2) * 1345
			veils[k]:set(a0, a1, dir(w - half + pi / 2) * bend, dir(w + half + pi / 2) * bend, 380 * up, 380 * up, GLOW[KIND[k]], clamp(0.25 + gone, 0, 1))
		end
	end

	-- ═════ THE LAST FEATHERS ═════
	local function falling(t: number)
		if t < 14.7 or t > 16.98 then
			return
		end
		for i = 1, many(260) do
			local id = 15000 + i
			local kind = KIND[i % 6 + 1]
			local a = t - 14.75 - 0.5 * h(id, 1)
			if a > 0 then
				local w = h(id, 2) * 2 * pi + 0.35 * a
				local r = 3 + 34 * sqrt(h(id, 3))
				-- (the wind has gone: they rock from side to side as they come down)
				local y = 58 - 26 * h(id, 4) - 19 * a - 1.5 * a * a + 1.1 * sin(a * 4 + i)
				local eye = X.eye
				local p = dir(w) * r + V(1.6 * sin(a * 2.4 + i), y, 1.6 * cos(a * 2 + i))
				if y > 0.15 and (p - eye).Magnitude > 7 then
					local s = (1.3 + 1.1 * h(id, 5)) * min(1, a * 4)
					feather(kind, id, CF(p) * CFrame.Angles(1.2 + 0.7 * sin(a * 3.4 + i), a * 1.6 + i, 0.6 * sin(a * 2.7 + i)), s, clamp(0.05 + 0.95 * E.io(F.span(16.15, 16.9, t + 0.25 * hs(id, 6))), 0, 1))
				end
			end
		end
	end

	function X.crown(t: number)
		shatter(t)
		streams(t)
		breath(t)
		opening(t)
		wheel(t)
		gather(t)
		wind(t)
		falling(t)
		-- the Hunter stays readable: a soft light from where the camera is
		if t > 5.7 and t < 11.8 then
			X.key:set(X.root.Position + (X.eye - X.root.Position).Unit * 9 + V(0, 3, 0), rgb(255, 226, 206), 0.85, 26)
		elseif t > 12.6 and t < 15.6 then
			X.key:set(X.root.Position + (X.eye - X.root.Position).Unit * 24 + V(0, 6, 0), rgb(255, 234, 214), 1.5 + 1 * X.flare, 60)
		end
	end
end
return Crown
