--!native
--!optimize 2
--[[
	THE PLACE BENEATH (film "system", 15 to 30 s; "systemend" too): the plate of 37 slabs (Beneath/Lay), what floats round
	it in the dark (ruins, stairs, chains, frames), what the blows do to it, lightning, the pillars of light.
		Void.new(X, { slam, flick, pillars, from }) -> v     v.at(t)
		o.tile(tile, t) -> up, turn?, gone?     where a slab is (nil: it isn't there any more)
		o.bare(place, t) -> boolean             there is no floor there any more, so no crack in it
		o.melt(place, size, t, id) -> 0..1      how much of a floating thing has gone to dust. size 0: a link of a chain or a
		                                       far frame, no dust of its own; id is then its turn, 0..1
		v.hit(t0, place, size, o?)      once, while it is built: a blow on the floor at t0 (ring, crack, chips, dust)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp, math.sqrt
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local Void = {}
function Void.new(X: any, o: any): any
	local kit, pile, low = X.kit, X.pile, X.low
	local Lay, Forms = X.Lay, X.Forms
	local Q: any = { hits = {} }
	local FROM = o.from or 0
	local SLAM, FLICK = o.slam or 1e9, o.flick or 1e9

	-- ═════ THE PLATE ═════
	local hex, vein = {}, {}
	for n = 1, 6 do
		hex[n] = pile({ mesh = "hex" .. n, n = 7, mat = "Basalt", color = rgb(150, 146, 176), fixed = true })
		vein[n] = pile({ mesh = "hex" .. n .. "Light", n = 7, mat = "Neon", color = rgb(150, 196, 230), fixed = true, cast = false })
	end
	local function plate(t: number)
		for _, q in Lay.TILES do
			local y, tip, gone = 0, CF(), nil
			for _, b in Q.hits do
				local u = t - b.t
				if u > 0 and u < 1.6 and b.size > 5 and not (b.o.till and t >= b.o.till) then
					local d = sqrt((q.x - b.p.X) ^ 2 + (q.z - b.p.Z) ^ 2)
					local w = u - d / 190
					if w > 0 then
						y -= min(1.6, b.size * 0.05) * exp(-w * 5) * sin(w * 17) * exp(-d / 90)
					end
				end
			end
			if o.tile then
				local dy, turn, away = o.tile(q, t)
				if dy == nil then
					continue
				end
				y += dy
				tip, gone = turn or tip, away
			end
			local cf = CF(q.x, y, q.z) * tip
			hex[q.i % 6 + 1].add(cf, 1, F.mix(rgb(160, 156, 186), rgb(124, 120, 146), h(q.i, 3)), gone)
			vein[q.i % 6 + 1].add(cf, 1, F.mix(rgb(20, 24, 32), rgb(150, 196, 230), 0.3 + 0.12 * sin(t * 1.4 + q.i)), gone)
		end
	end

	-- ═════ WHAT FLOATS ═════
	local ruin = {}
	for n = 1, 4 do
		ruin[n] = pile({ mesh = "ruin" .. n, n = 15, mat = "Basalt", color = rgb(128, 124, 150), cast = false, fixed = true })
	end
	local stair = pile({ mesh = "stair", n = 11, mat = "Basalt", color = rgb(134, 130, 156), cast = false, fixed = true })
	local eight = pile({ mesh = "frameEight", n = 5, mat = "Slate", color = rgb(52, 54, 68), cast = false, fixed = true })
	local cube = pile({ mesh = "frameCube", n = 5, mat = "Slate", color = rgb(52, 54, 68), cast = false, fixed = true })
	local link = pile({ mesh = "link", n = if low then 200 else 330, mat = "Basalt", color = rgb(150, 146, 172), cast = false, fixed = true })
	local chip = {}
	for n = 1, 4 do
		chip[n] = pile({ mesh = "chip" .. n, n = if low then 90 else 190, mat = "Basalt", color = rgb(190, 186, 212), cast = false, fixed = true })
	end
	local turn = 0
	local function scrap(cf: CFrame, s: any, c: Color3?, clear: number?)
		turn = turn % 4 + 1
		chip[turn].add(cf, s, c, clear)
	end
	Q.scrap = scrap
	local LOOSE = {}
	for i = 1, 46 do
		local a = i * 2.39996 + 0.5 * hs(i, 1)
		local r = 190 + 420 * h(i, 2) ^ 1.3
		local y = -90 + 330 * h(i, 3)
		if abs(y) < 40 and r < 250 then
			y += 70
		end
		local x, z = sin(a) * r, cos(a) * r
		if z < 0 and abs(x) < 130 then
			x = (if x < 0 then -1 else 1) * (130 + 0.5 * abs(x)) -- (nothing hangs where THE SYSTEM comes down)
		end
		LOOSE[i] = { p = V(x, y, z), s = (16 + 46 * h(i, 4) ^ 1.6) * (0.7 + r / 500), k = if i % 5 == 0 then "stair" else (i % 4) + 1, w = hv(i + 40), id = i, a0 = i * 1.3 }
	end
	-- pairs that crash into each other when weight comes back: the second of each goes to the first
	local PAIRS = {}
	for i = 1, 9 do
		local a, b = LOOSE[i * 3], LOOSE[i * 3 + 1]
		local m = (a.p + b.p) / 2
		if m.Z < 0 and abs(m.X) < 150 then
			m = V(if i % 2 == 0 then 170 else -170, m.Y, m.Z) -- (not before THE SYSTEM)
		end
		-- (they have been near each other all along)
		local d = (a.p - b.p)
		d = if d.Magnitude > 1 then d.Unit else V(1, 0, 0)
		a.p, b.p = m + d * (a.s * 0.9 + 14), m - d * (b.s * 0.9 + 14)
		local c = { a = a, b = b, at = X.still(SLAM) + 0.16 + 0.085 * i, m = m - V(0, 40, 0), d = d }
		a.pair, b.pair = c, c
		table.insert(PAIRS, c)
	end
	-- the five that stand behind the Hunter, where the wave goes
	local WRECK = {}
	for i = 1, 5 do
		WRECK[i] = { p = V(({ -46, 52, 4, -92, 96 })[i], ({ 26, 40, 66, 58, 20 })[i], ({ 176, 196, 232, 236, 214 })[i]), s = ({ 42, 50, 62, 54, 40 })[i], k = (i % 4) + 1, at = FLICK + ({ 0.5, 0.55, 0.66, 0.68, 0.6 })[i], id = 70 + i, w = hv(i + 90), a0 = i }
	end
	local function burst(p: Vector3, at: number, size: number, id: number, t: number, way: Vector3, n: number)
		local u = t - at
		if u < 0 or u > 2.6 then
			return
		end
		for c = 1, n do
			local k = id * 31 + c
			local dir = hv(k)
			local v = dir * size * (0.5 + 1.5 * h(k, 1)) + way * (0.4 + h(k, 2))
			local drag = (1 - exp(-u * 1.1)) / 1.1
			local q = p + dir * size * 0.3 + v * drag - V(0, 16 * u * u, 0)
			local s = size * (0.1 + 0.22 * h(k, 3) ^ 2)
			scrap(CF(q) * CFrame.fromAxisAngle(hv(k + 5), 1 + u * (2 + 5 * h(k, 4))), s, nil, E.into(F.span(1.7, 2.6, u)))
		end
	end
	local CHAINS = {}
	for i = 1, if low then 4 else 7 do
		local a = i * 2.1 + 0.4
		local r = 210 + 60 * (i % 3)
		local p = V(sin(a) * r, 250 + 40 * hs(i, 1), cos(a) * r)
		local q = V(sin(a + 1.1) * (r + 90), -130 + 60 * hs(i, 2), cos(a + 1.1) * (r + 90))
		CHAINS[i] = { p, q, 60 + 40 * h(i, 3), 15 + 5 * h(i, 4) }
	end
	local melt = o.melt
	local function floats(t: number)
		local now = t
		t = X.still(t)
		-- weight comes back at SLAM: everything drops, swings, hangs lower
		local u = t - X.still(SLAM)
		local fall = if u > 0 then 46 * (1 - exp(-u * 3.4) * cos(u * 4.2)) else 0
		for i, q in LOOSE do
			local p = q.p + V(0, 3 * sin(t * 0.3 + i) - fall * (0.6 + 0.8 * h(i, 8)), 0)
			local spin = t * 0.05 * hs(i, 9) + (if u > 0 then 0.6 * (1 - exp(-u * 3)) * hs(i, 7) else 0)
			local c = q.pair
			if c and u > 0 then
				local other = if c.a == q then 1 else -1
				local k = E.into(F.span(X.still(SLAM), c.at, t))
				p = (q.p + V(0, 3 * sin(t * 0.3 + i), 0)):Lerp(c.m + c.d * other * q.s * 0.42, k)
				if t > c.at then
					local w = t - c.at
					-- (the smaller one is gone; the larger reels away)
					if (if other == 1 then c.a.s < c.b.s else c.b.s <= c.a.s) then
						continue
					end
					p += c.d * other * (20 * (1 - exp(-w * 2))) - V(0, 14 * w, 0)
					spin += 0.7 * (1 - exp(-w * 2))
				end
			end
			local cf = CF(p) * CFrame.fromAxisAngle(q.w, q.a0 + spin) 
			if type(q.k) == "number" and i % 3 ~= 0 then
				cf = CF(p) * A(0.5 * hs(i, 5) + spin * 0.6, q.a0 + spin, 0.5 * hs(i, 6))
			end
			local tone = F.mix(rgb(176, 172, 200), rgb(98, 84, 146), F.span(200, 620, q.p.Magnitude))
			local gone = if melt then melt(cf.Position, q.s, now, i) else nil
			if gone and gone >= 1 then
				continue
			end
			if q.k == "stair" then
				stair.add(cf, q.s * 1.5, tone, gone)
			else
				ruin[q.k].add(cf, q.s, tone, gone)
			end
		end
		for _, c in PAIRS do
			burst(c.m, c.at, min(c.a.s, c.b.s), c.a.id, t, V(0, 10, 0), if low then 8 else 15)
		end
		for _, q in WRECK do
			if melt and melt(q.p, q.s, now, q.id) > 0.5 then
				continue
			elseif t < X.still(q.at) then
				ruin[q.k].add(CF(q.p + V(0, 2 * sin(t * 0.4 + q.id), 0)) * A(0.2 * hs(q.id, 1), q.a0, 0.2 * hs(q.id, 2)), q.s)
			else
				burst(q.p, X.still(q.at), q.s * 0.9, q.id, t, V(0, 12, 130), if low then 12 else 26)
			end
		end
		for i, c in CHAINS do
			local n = floor((c[1] - c[2]).Magnitude / (c[4] * (if low then 0.82 else 0.62)))
			local last = nil
			for k = 0, n do
				local x = k / n
				local sag = V(0, -c[3] * 4 * x * (1 - x), 0) + V(6 * sin(t * 0.5 + i + x * 3), 0, 6 * sin(t * 0.4 + i * 2 + x * 2)) * sin(x * pi) * (1 + (if u > 0 then 3 * exp(-u * 1.5) else 0))
				local p = c[1]:Lerp(c[2], x) + sag - V(0, fall * 0.5, 0)
				-- (size 0: a link of a chain; its id is how far down the chain it is, 0..1)
				local gone = if melt then melt(p, 0, now, x) else nil
				if last and (gone or 0) < 1 then
					local d = p - last
					link.add(F.along((p + last) / 2, d, if k % 2 == 0 then V(1, 0.1, 0.2) else V(0.2, 0.1, 1)), V(c[4] * 1.5, d.Magnitude * 1.5, c[4] * 1.5), nil, gone)
				end
				last = p
			end
		end
		for i = 1, 5 do
			local a = i * 1.257 + 0.7
			local r = 560 + 130 * (i % 2)
			local gone = if melt then melt(V(0, 0, -560), 0, now, i / 6) else nil
			if gone and gone >= 1 then
				continue
			end
			eight.add(CF(sin(a) * r, 60 + 120 * hs(i, 4) - fall * 0.3, cos(a) * r) * A(t * 0.05 + i, t * 0.07, 0), 120 + 40 * h(i, 6), nil, gone)
			cube.add(CF(sin(a + 0.6) * (r + 60), 20 + 190 * hs(i, 5) - fall * 0.3, cos(a + 0.6) * (r + 60)) * A(i, t * 0.06 + i, t * 0.04), 130 + 60 * h(i, 7), nil, gone)
		end
	end

	-- ═════ BLOWS ═════
	local line = pile({ mesh = "shardLine", n = 200, mat = "Slate", color = rgb(14, 15, 20), cast = false, fixed = true })
	local seam = pile({ mesh = "shardLine", n = 200, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local dust = kit:emitter({ tex = "smoke", color = rgb(168, 174, 192), size = { { 0, 2.5 }, { 0.3, 8 }, { 1, 15 } }, clear = { { 0, 0.62 }, { 0.3, 0.72 }, { 1, 1 } }, life = { 0.9, 1.9 }, speed = { 22, 60 }, side = true, spread = { 180, 9 }, drag = 2.6, accel = V(0, 2, 0), spin = { -50, 50 }, emission = 0.14, box = V(6, 1, 6) })
	local puff = kit:emitter({ tex = "smoke", color = rgb(168, 174, 192), size = { { 0, 1.5 }, { 0.4, 5 }, { 1, 9 } }, clear = { { 0, 0.55 }, { 0.3, 0.7 }, { 1, 1 } }, life = { 0.7, 1.5 }, speed = { 8, 26 }, spread = { 60, 60 }, drag = 2, accel = V(0, -4, 0), spin = { -60, 60 }, emission = 0.14, box = V(3, 1, 3) })
	function Q.hit(t0: number, p: Vector3, size: number, more: any?)
		table.insert(Q.hits, { t = t0, p = p, size = size, o = more or {}, id = #Q.hits + 1 })
	end
	local function blows(t: number)
		for _, b in Q.hits do
			local u = t - b.t
			if b.o.till and t >= b.o.till then
				continue -- (the camera is somewhere else by now: its cracks and stones are not needed any more)
			end
			if u >= 0 and (X.was or 0) < b.t and u < 0.2 then
				if not b.o.dry then
					dust.at = CF(b.p + V(0, 1, 0))
					dust:burst(floor((8 + b.size * 1.5) * (b.o.dust or 1)))
				end
				if b.size < 12 then
					puff.at = CF(b.p + V(0, 0.5, 0))
					puff:burst(floor((6 + b.size) * (b.o.dust or 1)))
				end
			end
			if u > 0 then
				-- the ring that runs over the floor: a low edge of air, then a second, slower one
				if u < 0.7 and not b.o.quiet then
					local R = b.size * (1 + 7 * E.out3(u / 0.9))
					X.ring(CF(b.p + V(0, 0.6, 0)), R, 0.8 + b.size * 0.12, rgb(206, 216, 240), (u / 0.7) ^ 0.6, 0.5 * (b.o.ring or 1))
					X.ring(CF(b.p + V(0, 1.2 + b.size * 0.1 * u, 0)), R * 0.62, 1.2 + b.size * 0.18, rgb(180, 188, 214), (u / 0.7) ^ 0.5, 0.35 * (b.o.ring or 1))
				end
				-- the floor splits outwards from it and stays split
				local arms = b.o.arms or min(9, 4 + floor(b.size / 4))
				if not b.o.whole then
					for a = 1, arms do
						local k0 = b.id * 17 + a
						local ang = a / arms * 2 * pi + 0.5 * hs(k0, 1)
						local p, dir = b.p, ang
						for s = 1, 3 do
							local len = b.size * (0.75 - 0.15 * s) * (0.7 + 0.6 * h(k0, s + 2))
							dir += 0.5 * hs(k0, s + 6)
							local q = p + V(sin(dir), 0, cos(dir)) * len
							local k = E.out(F.span(0.03 * s, 0.03 * s + 0.07, u))
							if k > 0 and X.onPlate(q) and not (o.bare and o.bare(q, t)) then
								local cf = CFrame.lookAt((p + q) / 2, q) + V(0, 0.07, 0)
								local w = b.size * 0.085 * (1.2 - 0.3 * s)
								line.add(cf, V(w * k, 0.12, len * 1.15))
								local hot = (b.o.hot or 0.8) * F.hit(u, 0.45) + 0.1
								if hot > 0.03 then
									seam.add(cf + V(0, 0.05, 0), V(w * 0.22 * k, 0.1, len), F.mix(rgb(12, 13, 18), b.o.color or X.PALE, hot))
								end
							end
							p = q
						end
					end
				end
				-- stone thrown up: each piece its own way, its own weight, one bounce
				local n = b.o.chips or floor(6 + b.size)
				if low then
					n = floor(n * 0.5)
				end
				if u < 2.6 then
					for c = 1, n do
						local k = b.id * 53 + c
						local a = h(k, 1) * 2 * pi
						local vy, vh = (16 + 30 * h(k, 2)) * (0.5 + b.size * 0.05), b.size * (0.5 + 1.8 * h(k, 3))
						local g = 78
						local land = 2 * vy / g
						local go, y = u, 0
						if u < land then
							y = vy * u - g / 2 * u * u
						else
							local v2 = vy * 0.3
							local w = u - land
							local l2 = 2 * v2 / g
							y = if w < l2 then v2 * w - g / 2 * w * w else 0
							go = land + min(w, l2) * 0.5
						end
						local s = (0.5 + 1.9 * h(k, 4) ^ 2) * (0.35 + b.size * 0.06)
						local at = b.p + V(sin(a), 0, cos(a)) * (b.size * 0.3 + vh * go) + V(0, y + s * 0.25, 0)
						scrap(CF(X.aside(at, s, 1)) * A(go * 9 * hs(k, 5), a, go * 8 * hs(k, 6)), s, nil, E.into(F.span(1.9, 2.6, u)))
					end
				end
			end
		end
	end

	-- ═════ LIGHTNING ═════ white, far off and near; each a few ragged lengths, there for a tenth of a second
	local bolt = pile({ shape = "cyl", n = if low then 60 else 130, mat = "Neon", color = rgb(236, 242, 255), cast = false, fixed = true })
	function Q.strike(t: number, t0: number, a: Vector3, b: Vector3, w: number, seed: number)
		local u = t - t0
		if u < 0 or u > 0.34 then
			return 0
		end
		local flick = if u < 0.05 then 1 elseif u < 0.09 then 0.15 elseif u < 0.16 then 0.85 else 0.7 * (1 - (u - 0.16) / 0.18)
		local n = if low then 7 else 11
		local d = b - a
		local x = d:Cross(V(0.3, 0.2, 1)).Unit
		local y = d:Cross(x).Unit
		local last = a
		for i = 1, n do
			local k = i / n
			local off = d.Magnitude * 0.075 * sin(k * pi) ^ 0.5
			local p = if i == n then b else a + d * k + x * off * hs(i + seed * 7, 1) + y * off * hs(i + seed * 7, 2)
			local m = p - last
			local thick = w * (0.5 + 0.5 * flick) * (1 - 0.35 * k)
			bolt.add(CF((p + last) / 2) * (F.along(V(0, 0, 0), m, V(0.1, 0.2, 1))) * A(0, 0, pi / 2), V(m.Magnitude * 1.03, thick, thick), nil, 1 - flick)
			if i % 4 == 2 and i < n - 1 then
				local q = p + (d.Unit * 0.6 + x * hs(seed + i, 4) + y * hs(seed + i, 5)) * d.Magnitude * 0.16
				local e = q - p
				bolt.add(CF((p + q) / 2) * (F.along(V(0, 0, 0), e, V(0.1, 0.2, 1))) * A(0, 0, pi / 2), V(e.Magnitude, thick * 0.45, thick * 0.45), nil, 1 - flick * 0.8)
			end
			last = p
		end
		return flick
	end
	local BOLTS = o.bolts or {}
	local function storm(t: number)
		local sum = 0
		for i, b in BOLTS do
			sum = max(sum, Q.strike(t, b[1], b[2], b[3], b[4] or 2, i) * (b[5] or 1))
		end
		Q.flash = sum
	end

	-- ═════ PILLARS OF WHITE ENERGY ═════
	local veil = pile({ mesh = "veil", n = 30, mat = "Neon", color = rgb(226, 234, 255), cast = false, fixed = true })
	local cores = {}
	local PILLARS = o.pillars or {}
	for i = 1, #PILLARS do
		cores[i] = { kit:beam({ emission = 0.9, fade = 0.1 }), kit:beam({ emission = 0.9, fade = 0.1 }) }
	end
	local base = pile({ mesh = "bow1", n = 30, mat = "Basalt", color = rgb(160, 156, 186), cast = false, fixed = true })
	local function pillars(t: number)
		for i, q in PILLARS do
			local k = E.out3(F.span(q[1], q[1] + 0.5, t))
			if k > 0 then
				local p, r, high = q[2], q[3], q[4] * k
				local pulse = 1 + 0.08 * sin(t * 5 + i)
				cores[i][1]:set(p, p + V(0, high, 0), V(0, 0, 0), V(0, 0, 0), r * 0.5 * pulse, r * 0.36, rgb(240, 244, 255), 0.3)
				cores[i][2]:set(p - V(0, 10, 0), p + V(0, high * 1.05, 0), V(0, 0, 0), V(0, 0, 0), r * 2.6 * pulse, r * 2, rgb(150, 132, 226), 0.8)
				for c = 0, 1 do
					veil.add(CF(p) * A(0, t * (1.4 + 0.5 * c) * (if c == 0 then 1 else -1) + i + c * 2, 0), V(r * (1.05 + 0.5 * c), high * (0.96 - 0.2 * c), r * (1.05 + 0.5 * c)), if c == 0 then nil else rgb(176, 150, 255), 0.25 + 0.3 * c)
				end
				-- (each comes out of a broken ring of stone)
				for c = 0, 2 do
					base.add(CF(p) * A(pi / 2, 0, 0) * A(0, 0, c * 2.1 + t * 0.4 * (if i % 2 == 0 then 1 else -1)), V(r * 1.7, r * 1.7, r * 4))
				end
			else
				cores[i][1]:off()
				cores[i][2]:off()
			end
		end
	end
	local motes = kit:emitter({ tex = "star", color = rgb(206, 212, 240), size = { { 0, 0 }, { 0.3, 0.5 }, { 0.7, 0.5 }, { 1, 0 } }, clear = { { 0, 1 }, { 0.3, 0.3 }, { 0.7, 0.4 }, { 1, 1 } }, life = { 2, 4 }, speed = { 0.3, 2 }, spread = { 180, 180 }, accel = V(0, 0.5, 0), emission = 0.8, box = V(170, 50, 170) })

	function Q.at(t: number)
		if t < FROM then
			motes.rate = 0
			return
		end
		plate(t)
		floats(t)
		blows(t)
		storm(t)
		pillars(t)
		motes.at = CF(0, 22, 10)
		motes.rate = o.motes and o.motes(t) or 34
	end
	return Q
end
return Void
