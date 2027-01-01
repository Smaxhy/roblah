--!native
--!optimize 2
--[[
	WHAT THE ARCH MONARCH DOES, DRAWN (client/ArchFx; server/HunterLive/Arch says when). Each beat is an act with a
	clock of its own: a function of its time, out of the same shapes as the film (client/Films/SixWings), at the size
	of a fight. Nothing here knows where the world is: X.play gives places relative to the kit.
		Acts.new(X) -> A        A[ev](a, q) -> true while it goes on
		    a = seconds since it began; q = { at, to, dir, R, time, k, ... , id }
	Shared pieces only (X.pile): whatever isn't asked for in a frame is put away.
]]
local Films = script.Parent.Parent:WaitForChild("Films")
local F = require(Films:WaitForChild("FilmMath"))
local Realm = require(script.Parent:WaitForChild("Realm"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, abs, clamp, ceil, floor, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.ceil, math.floor, math.sqrt
local E, h, hs = F.ease, F.h, F.hs
local TAU = pi * 2
local UP = V(0, 1, 0)

local Acts = {}
local STORM = { rgb(150, 106, 62), rgb(194, 142, 84), rgb(226, 174, 104), rgb(250, 212, 136), rgb(255, 232, 178) }
local HOT = { rgb(255, 244, 178), rgb(255, 200, 70), rgb(255, 122, 26), rgb(222, 46, 16) }
local PINK = { rgb(255, 140, 184), rgb(255, 186, 210), rgb(255, 224, 232) }
local FROST = { rgb(116, 188, 236), rgb(176, 224, 250), rgb(240, 251, 255) }
local STONE = { rgb(64, 62, 72), rgb(126, 122, 138) } -- (gray stone: in a red or violet light a purple one was a wall of pink)

function Acts.new(X: any): any
	local kit, KIND, GLOW, low = X.kit, X.KIND, X.GLOW, X.low
	local A: any = {}
	local function many(n: number): number
		return ceil(n * X.n)
	end

	-- ═════ THE PIECES ═════
	local storm = X.pile({ mesh = "billow2", n = 330, mat = "Sand", cast = false, cloud = true })
	local foam = X.pile({ mesh = "billow1", n = 360, mat = "Snow", cast = false, cloud = true })
	local smoke = X.pile({ mesh = "billow1", n = 130, mat = "Slate", cast = false, cloud = true })
	local splint = X.pile({ mesh = "shard", n = 170, mat = "Glass", color = rgb(206, 238, 255), clear = 0.06, shine = 0.4, cast = false })
	local spear = X.pile({ mesh = "spear", firm = true, n = 110, mat = "Ice", color = rgb(176, 220, 246), shine = 0.4 })
	local jet = X.pile({ mesh = "ripple", n = 80, mat = "Glass", color = rgb(110, 206, 226), clear = 0.12, cast = false })
	local column = X.pile({ mesh = "column", firm = true, n = 170, mat = "Basalt", color = STONE[1] })
	local rock = X.pile({ mesh = "rock1", firm = true, n = 30, mat = "Slate", color = rgb(74, 69, 86) })
	local vein = X.pile({ mesh = "rockVein1", firm = true, n = 30, mat = "Neon", color = GLOW.stone, cast = false })
	local rubble = X.pile({ mesh = "pebble", n = 130, mat = "Slate", color = rgb(92, 86, 106), cast = false })
	local cone = X.pile({ mesh = "cone", firm = true, n = 3, mat = "Basalt", color = rgb(98, 78, 78), fixed = true })
	local lava = X.pile({ mesh = "coneLava", firm = true, n = 3, mat = "Neon", color = rgb(255, 122, 28), cast = false, fixed = true })
	local head = X.pile({ mesh = "drop", n = 40, mat = "Neon", cast = false })
	local flames = X.pile({ mesh = "flame", n = 230, mat = "Neon", cast = false })
	local petal = X.pile({ mesh = "petal", n = 390, mat = "SmoothPlastic", cast = false })
	local trunk = X.pile({ mesh = "trunk", firm = true, n = 4, mat = "Wood", color = rgb(92, 62, 52), fixed = true })
	local limb = X.pile({ mesh = "limb", firm = true, n = 20, mat = "Wood", color = rgb(92, 62, 52), fixed = true })
	local bloom = X.pile({ mesh = "blossom", n = 110, mat = "SmoothPlastic", color = PINK[2], cast = false })
	local tuft = X.pile({ mesh = "tuft", free = true, n = 70, mat = "Grass", color = rgb(98, 168, 62), cast = false })
	local hoop = X.pile({ mesh = "hoop", free = true, n = 70, mat = "Neon", cast = false, fixed = true })
	local puff = X.pile({ mesh = "billow1", n = 130, mat = "SmoothPlastic", cast = false })
	-- (the ground of the six lands)
	local soil = {}
	for kind, d in {
		sand = { mat = "Sand", c = rgb(226, 178, 108) }, water = { mat = "Glass", c = rgb(26, 118, 150), clear = 0.12 }, ice = { mat = "Snow", c = rgb(214, 232, 248) },
		fire = { mat = "Basalt", c = rgb(56, 40, 40) }, leaf = { mat = "Grass", c = rgb(84, 146, 58) }, stone = { mat = "Slate", c = rgb(82, 77, 96) },
	} do
		soil[kind] = X.pile({ mesh = "dune", free = true, n = 15, mat = d.mat, color = d.c, clear = d.clear or 0, cast = false, fixed = true })
	end
	X.hoop, X.flames, X.petal, X.splint, X.puff = hoop, flames, petal, splint, puff
	X.P = { storm = storm, foam = foam, splint = splint, spear = spear, jet = jet, column = column, rubble = rubble, flames = flames, petal = petal, bloom = bloom, tuft = tuft, hoop = hoop, puff = puff } -- (ArchFx/Realm)

	-- a push of air: rings close behind each other, each fainter (s 0..1 of its life)
	local function ring(p: Vector3, w: number, thick: number, c: Color3, s: number, turn: CFrame?)
		local cf = CF(p) * (turn or CF())
		for i = 0, 1 do
			hoop.add(cf, V(w * (1 - 0.05 * i), thick * (1 + 0.6 * i), w * (1 - 0.05 * i)), c, 1 - (1 - s) ^ 1.3 * (0.62 - 0.26 * i))
		end
	end
	X.ring = ring

	-- ═════ WHAT IS FINER THAN PIECES ═════ (each has an owner a frame: the act that asked for it last)
	local air: any = {}
	local function dust(name: string, d: any)
		local e = kit:emitter(d)
		e.want = 0
		air[name] = e
	end
	dust("sand", { tex = "smoke", colors = { rgb(214, 160, 92), rgb(238, 194, 124) }, size = { { 0, 3 }, { 0.4, 6 }, { 1, 9 } }, clear = { { 0, 1 }, { 0.25, 0.66 }, { 0.6, 0.76 }, { 1, 1 } }, life = { 0.6, 1.1 }, speed = { 3, 12 }, spread = { 90, 90 }, spin = { -60, 60 } })
	dust("spray", { tex = "smoke", color = rgb(226, 246, 250), size = { { 0, 1.4 }, { 0.4, 3.4 }, { 1, 5 } }, clear = { { 0, 0.5 }, { 0.5, 0.68 }, { 1, 1 } }, life = { 0.4, 0.8 }, speed = { 6, 18 }, spread = { 50, 60 }, accel = V(0, -20, 0) })
	dust("drops", { tex = "glow", color = rgb(232, 250, 255), size = { { 0, 0.6 }, { 1, 0.2 } }, clear = { { 0, 0.1 }, { 1, 0.8 } }, life = { 0.4, 0.9 }, speed = { 10, 30 }, spread = { 60, 70 }, accel = V(0, -60, 0), emission = 0.3 })
	dust("snow", { tex = "glow", color = rgb(240, 248, 255), size = { { 0, 0.5 }, { 1, 0.3 } }, clear = { { 0, 0.25 }, { 0.8, 0.3 }, { 1, 1 } }, life = { 0.6, 1.3 }, speed = { 4, 16 }, spread = { 180, 180 }, accel = V(0, -5, 0), emission = 0.4 })
	dust("mist", { tex = "smoke", color = rgb(206, 230, 250), size = { { 0, 2.5 }, { 0.5, 5 }, { 1, 7 } }, clear = { { 0, 1 }, { 0.25, 0.7 }, { 0.7, 0.82 }, { 1, 1 } }, life = { 0.7, 1.3 }, speed = { 2, 9 }, spread = { 90, 90 }, spin = { -40, 40 } })
	dust("fire", { tex = "fire", colors = { rgb(255, 226, 130), rgb(255, 140, 34), rgb(220, 50, 16), rgb(80, 24, 20) }, size = { { 0, 3 }, { 0.4, 5.5 }, { 1, 2 } }, clear = { { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }, life = { 0.4, 0.9 }, speed = { 22, 46 }, spread = { 24, 24 }, accel = V(0, -22, 0), emission = 0.7 })
	dust("cinder", { tex = "star", colors = { rgb(255, 226, 150), rgb(255, 110, 30) }, size = { { 0, 0.9 }, { 1, 0.1 } }, clear = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.6, 1.4 }, speed = { 6, 26 }, spread = { 80, 80 }, accel = V(0, -10, 0), emission = 1 })
	dust("breeze", { tex = "glow", color = rgb(255, 198, 216), size = { { 0, 0.5 }, { 1, 0.2 } }, clear = { { 0, 0.3 }, { 0.7, 0.35 }, { 1, 1 } }, life = { 0.8, 1.6 }, speed = { 3, 12 }, spread = { 90, 90 }, accel = V(2, -3, 0), emission = 0.5 })
	dust("grit", { tex = "smoke", color = rgb(146, 138, 160), size = { { 0, 2 }, { 0.4, 5 }, { 1, 8 } }, clear = { { 0, 0.55 }, { 0.5, 0.72 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { 6, 20 }, spread = { 80, 80 }, accel = V(0, 2, 0) })
	dust("ash", { tex = "smoke", colors = { rgb(150, 66, 34), rgb(52, 44, 48), rgb(38, 34, 38) }, size = { { 0, 3 }, { 0.4, 7 }, { 1, 11 } }, clear = { { 0, 0.35 }, { 0.5, 0.5 }, { 1, 1 } }, life = { 0.9, 1.6 }, speed = { 12, 24 }, spread = { 22, 22 }, spin = { -50, 50 }, accel = V(0, 3, 0) })
	local function breathe(name: string, at: any, box: Vector3, rate: number)
		local e = air[name]
		if rate >= e.want then
			e.want, e.at, e.def.box = rate, if typeof(at) == "Vector3" then CF(at) else at, box
		end
	end
	local function puffOnce(q: any, key: string, name: string, at: Vector3, box: Vector3, n: number)
		if q[key] then
			return
		end
		q[key] = true
		local e = air[name]
		e.at, e.def.box = CF(at), box
		e.want = max(e.want, 0.01)
		e:burst(n)
	end
	X.breathe, X.once1 = breathe, puffOnce
	function X.settleAir()
		for _, e in air do
			e.rate, e.want = if e.want > 0.02 then e.want else 0, 0
		end
	end
	local lines = {}
	for i = 1, if low then 24 else 52 do -- (the ring at their feet and the crown in the sky: Realm)
		lines[i] = kit:beam({ emission = 0.45, fade = 0 })
	end
	local lineN = 0
	local function streak(a: Vector3, b: Vector3, ba: Vector3, bb: Vector3, w0: number, w1: number, c: Color3, clear: number)
		if lineN < #lines and clear < 0.98 then
			lineN += 1
			lines[lineN]:set(a, b, ba, bb, w0, w1, c, clear)
		end
	end
	X.streak = streak
	local lineWas = 0
	function X.settleLines()
		for i = lineN + 1, lineWas do
			lines[i]:off()
		end
		lineWas, lineN = lineN, 0
	end
	local lamp = kit:light()
	local lampAt = 0
	local function shine(p: Vector3, c: Color3, bright: number, range: number)
		if bright > lampAt then
			lampAt = bright
			lamp:set(p, c, bright, range)
		end
	end
	X.shine = shine
	function X.settleLamp()
		if lampAt <= 0 then
			lamp:off()
		end
		lampAt = 0
	end

	-- ═════ SAND ═════ a wall of it, and then one storm
	function A.storm(a: number, q: any): boolean
		local T, H, R = q.time, q.hold or 2.4, q.R
		local G = min(R, 11) -- (the size of a grain: a wide storm has more of them, never boulders; its body is dust in the air)
		if a > T + H + 0.6 then
			return false
		end
		local out = q.dir
		local side = V(out.Z, 0, -out.X)
		local born = E.out(a / 0.22)
		local wall = 1 - F.span(T * 0.92, T + 0.4, a)
		if wall > 0.01 then
			local c = (q.at - out * 7):Lerp(q.to, clamp(a / T, 0, 1) ^ 1.3)
			local cols, rows = if low then 8 elseif X.n < 0.8 then 13 else 17, if low then 5 else 7
			for i = 1, cols do
				local u = (i - 0.5) / cols * 2 - 1
				for j = 1, rows do
					local id = i * 40 + j * 3 + q.id
					local w = a * 6 + h(id, 1) * TAU
					local top = R * 0.86 * born * (1 - 0.3 * u * u) * (0.85 + 0.3 * h(i, 5))
					local y = (j - 0.7) / rows * top + R * 0.06 * sin(w)
					local p = c + side * (u * R * 1.05) + out * (R * 0.07 * cos(w) + (j / rows) ^ 2 * R * 0.3 - R * 0.3 * u * u) + V(0, y, 0)
					local s = G * (0.13 + 0.15 * h(id, 3)) * born
					local shade = clamp((j - 1) / (rows - 1) * 0.86 + 0.16 * sin(w) + 0.1 * hs(id, 4), 0, 1)
					storm.add(CF(p) * CFrame.Angles(w * 0.5, id, id * 2), V(s * 1.7, s * 0.8, s), F.ramp(STORM, 0.2 + 0.8 * shade), clamp((if j == rows then 0.5 else 0.12 + 0.3 * h(id, 6)) + (1 - wall), 0, 1))
				end
			end
			breathe("sand", CF(c + V(0, R * 0.3, 0)), V(R * 1.6, R * 0.5, 4), (if low then 60 else 170) * wall)
		end
		local on = F.span(T * 0.8, T + 0.25, a)
		local ends = F.span(T + H, T + H + 0.55, a)
		if on > 0 then
			local n = many(150)
			for i = 1, n do
				local v = h(i, 201)
				local up = (v + a * 0.22) % 1
				local r = R * (0.2 + 0.72 * up ^ 0.7 + 0.05 * sin(a * 6 + i)) * (1 + 1.1 * E.out(ends)) * (1.5 - 0.5 * on)
				local w = h(i, 307) * TAU + a * (6.4 - 3 * up)
				local s = G * (0.13 + 0.18 * h(i, 3)) * (0.4 + 0.6 * on) * (0.7 + 0.5 * up) * (1 - 0.7 * E.into(ends)) * (1 - 0.6 * clamp((up - 0.75) / 0.25, 0, 1))
				local fade = clamp((up - 0.92) / 0.08, 0, 1) * 0.9 + clamp((0.05 - up) / 0.05, 0, 1) * 0.6
				storm.add(CF(q.to + V(cos(w) * r, up * R * 1.3 + 0.4, sin(w) * r)) * CFrame.Angles(w, i, a * 3), V(s * 1.8, s * 0.7, s), F.ramp(STORM, clamp(0.2 + up * 0.7 + 0.2 * sin(w * 2 + i), 0, 1)), clamp(0.12 + 0.28 * h(i, 6) + fade + (if ends > 0.7 then (ends - 0.7) * 3.3 else 0), 0, 1))
			end
			for i = 1, 6 do
				local w = i / 6 * TAU + a * 7
				local r = R * (0.55 + 0.3 * h(i, 9))
				local y = R * (0.15 + 0.16 * i)
				local p0, p1 = q.to + V(cos(w) * r, y, sin(w) * r), q.to + V(cos(w - 1.2) * r, y - 0.6, sin(w - 1.2) * r)
				streak(p0, p1, V(sin(w), 0, -cos(w)) * r * 0.42, V(sin(w - 1.2), 0, -cos(w - 1.2)) * r * 0.42, 0.7, 0.1, rgb(255, 226, 160), 0.35 + 0.65 * ends + 0.6 * (1 - on))
			end
			breathe("sand", CF(q.to + V(0, R * 0.4, 0)), V(R * 1.5, R * 0.7, R * 1.5), (if low then 70 else 190) * on * (1 - ends))
		end
		return true
	end

	-- ═════ STONE ═════ a run over the keys
	function A.keys(a: number, q: any): boolean
		local T, w = q.time, q.R
		local stay = q.stay or 1.25
		if a > T + stay + 0.95 then
			return false
		end
		local far = (q.to - q.at).Magnitude
		local out = q.dir
		local side = V(out.Z, 0, -out.X)
		local cols = if low then 3 elseif q.squat and X.n > 0.9 then 7 else 5 -- (a medium device has 106 pillars in all)
		local pitch = w * 2 / cols
		local rows = min(floor(far / pitch * 1.05), if low then 9 else 14)
		for i = 1, rows do
			local v = i / rows
			for j = 1, cols do
				local id = i * 11 + j
				local t0 = T * (v - 0.04 * h(id, 1)) + 0.02 * abs(j - (cols + 1) / 2)
				local b = a - t0
				if b > 0 then
					local tall = (w * 0.5 + w * 1.25 * v) * (0.45 + 0.8 * h(id, 2)) * (1 - 0.22 * abs(j - (cols + 1) / 2) / cols * 2) * (q.squat or 1)
					local g = F.settle(b / 0.34, 0.9, 4.4)
					local sink = E.into((a - T - stay - 0.3 * h(id, 3)) / 0.6)
					if sink < 1 then
						local off = (j - (cols + 1) / 2 + 0.5 * (i % 2) - 0.25) * pitch
						local p = q.at + out * (far * (v - 0.5 / rows)) + side * off
						column.add(CF(p + V(0, (g - 1 - sink) * (tall + 1.5), 0)) * CFrame.Angles(0.05 * hs(id, 5), 0, 0.05 * hs(id, 6)), V(pitch * 1.02, tall, pitch * 1.02), F.mix(F.mix(STONE[1], STONE[2], h(id, 4)), GLOW.stone, 0.4 * clamp(1 - b / 0.4, 0, 1)), 0)
						-- (a cap of light on its head while it is new)
						local cap = clamp(1 - (b - 0.12) / 0.7, 0, 1)
						if cap > 0 and (i + j) % 2 == 0 then
							hoop.add(CF(p + V(0, (g - sink) * (tall + 1.5) - 1.5, 0)), V(pitch * 0.42, 1.6, pitch * 0.42), GLOW.stone, 1 - cap)
						end
						if b < 0.5 and j == ceil(cols / 2) then
							breathe("grit", CF(p), V(w * 1.6, 1, 3), 70)
						end
					end
				end
			end
		end
		-- a violet seam runs under them
		local go = clamp(a / T, 0, 1)
		if a < T + 0.6 then
			streak(q.at + V(0, 0.3, 0), q.at + out * (far * go) + V(0, 0.3, 0), V(0, 0, 0), V(0, 0, 0), 1.4, 2.6, GLOW.stone, 0.15 + 0.85 * F.span(T, T + 0.6, a))
		end
		-- what they threw up hangs, and comes down
		local fall = T + 0.65
		for i = 1, if low then 4 else 9 do
			local v = i / (if low then 4 else 9)
			local b = a - T * v
			if b > 0 and a < fall + 1 then
				local top = w * (0.9 + 0.5 * h(i, 11))
				local y = top * E.out3(b / 0.6) + 0.3 * sin(a * 3 + i)
				local s = w * (0.24 + 0.16 * h(i, 12))
				local down = clamp((a - fall) / 0.22, 0, 1)
				y = y * (1 - down * down) + s * 0.2 * down
				local gone = E.into((a - fall - 0.45) / 0.5)
				local p = q.at + out * (far * (v - 0.05)) + side * (w * 0.8 * hs(i, 13)) + V(0, y, 0)
				local cf = CF(p) * CFrame.Angles(b * 1.5 * hs(i, 14) * (1 - down) + i, b * 1.2, i)
				rock.add(cf, V(s * 1.15, s, s) * (1 - gone), F.mix(rgb(62, 57, 74), rgb(104, 97, 120), h(i, 15)), 0)
				vein.add(cf, V(s * 1.15, s, s) * (1.015 * (1 - gone)), F.mix(rgb(150, 70, 255), rgb(214, 160, 255), 0.5 + 0.5 * sin(a * 9 + i)), 0.02)
				if down > 0 and down < 1 then
					streak(p + V(0, w * 0.8, 0), p, V(0, 0, 0), V(0, 0, 0), 0.1, s * 0.9, GLOW.stone, 0.35)
				end
				if down >= 1 then
					local c = a - fall - 0.22
					ring(V(p.X, q.at.Y + 0.4, p.Z), s * (1 + 2.2 * E.out(c / 0.4)), 0.3, GLOW.stone, clamp(c / 0.4, 0, 1))
				end
			end
		end
		if a > fall + 0.2 then
			puffOnce(q, "fell", "grit", q.at + out * far * 0.5, V(w * 1.6, 1, far * 0.5), 70)
			A.rubble(a - fall - 0.2, q, q.at + out * far * 0.5, far * 0.45, 40)
		end
		return true
	end
	-- stones thrown up round a place, on their arcs
	function A.rubble(a: number, q: any, at: Vector3, wide: number, n: number)
		if a <= 0 or a > 0.9 then
			return
		end
		for i = 1, many(n) do
			local w = h(i, 21 + q.id) * TAU
			local r = wide * sqrt(h(i, 22)) + 12 * a * h(i, 23)
			local y = (20 + 22 * h(i, 24)) * a - 46 * a * a
			if y > -1 then
				rubble.add(CF(at + V(cos(w) * r, y, sin(w) * r)) * CFrame.Angles(a * 9 + i, a * 7, i), (0.5 + 1.2 * h(i, 25)) * (1 - (a / 0.9) ^ 3), nil, 0)
			end
		end
	end

	-- ═════ ICE ═════ a field of spears; then all of it breaks
	local function spearsAt(q: any, a: number, over: number)
		local R = q.R
		local n = many(if q.big then 60 else 46)
		for i = 1, n do
			local v = sqrt((i - 0.3) / n)
			local w = i * 2.39996 + q.id
			local t0 = 0.015 + 0.15 * v
			local b = a - t0
			if b > 0 then
				local tall = R * (0.36 + 0.42 * h(i, 31)) * (1.15 - 0.5 * v) * (if i % 6 == 0 then 1.45 else 1)
				local o = V(cos(w), 0, sin(w))
				local g = E.out5(b / 0.1)
				local d = (UP + o * (0.18 + 0.5 * v) + F.hv(i) * 0.16).Unit
				spear.add(F.along(q.at + o * (R * v * 0.93) - d * (tall * (1 - g)), d, o), V(tall * 0.46, tall, tall * 0.46), F.ramp(FROST, clamp(h(i, 32) + max(0, 0.35 - b) * 1.6, 0, 1)), over)
			end
		end
	end
	function A.spears(a: number, q: any): boolean
		if a > q.time + 0.02 then
			return false
		end
		local R = q.R
		spearsAt(q, a, 0)
		if a < 0.4 then
			ring(q.at + V(0, 0.4, 0), R * 1.05 * E.out(a / 0.25), 0.5, rgb(190, 238, 255), a / 0.4)
			puffOnce(q, "cold", "mist", q.at + V(0, 1.5, 0), V(R * 1.5, 2, R * 1.5), 50)
		end
		-- (it creaks before it goes: a light runs up inside)
		local near = F.span(q.time - 0.35, q.time, a)
		if near > 0 then
			shine(q.at + V(0, R * 0.4, 0), rgb(190, 238, 255), 2.5 * near, R * 2)
		end
		breathe("snow", CF(q.at + V(0, R * 0.35, 0)), V(R * 1.6, R * 0.6, R * 1.6), 70)
		breathe("mist", CF(q.at + V(0, 1, 0)), V(R * 1.6, 1, R * 1.6), 22)
		return true
	end
	function A.shatter(a: number, q: any): boolean
		if a > 0.95 then
			return false
		end
		local R = q.R
		local n = many(110)
		for i = 1, n do
			local v = sqrt(h(i, 41))
			local w = i * 2.39996 + q.id
			local o = V(cos(w), 0, sin(w))
			local d = (o * (0.4 + h(i, 42)) + UP * (0.5 + 1.2 * h(i, 43))).Unit
			local s = R * (0.07 + 0.13 * h(i, 44)) * (1 - (a / 0.95) ^ 3)
			local p = q.at + o * (R * 0.85 * v) + V(0, R * 0.3 * h(i, 45), 0) + d * ((38 + 46 * h(i, 46)) * a * (1 - 0.3 * a)) - V(0, 40 * a * a, 0)
			if p.Y > q.at.Y - 1 then
				splint.add(CF(p) * CFrame.Angles(a * 12 + i, a * 9 * hs(i, 47), i), V(s * 1.3, s * 2.6, s * 1.3), F.ramp(FROST, h(i, 48)), 0.02 + 0.5 * (a / 0.95) ^ 2)
			end
		end
		ring(q.at + V(0, 0.6, 0), R * (0.6 + 1.0 * E.out(a / 0.35)), 0.8, C3(1, 1, 1), clamp(a / 0.4, 0, 1))
		shine(q.at + V(0, 5, 0), rgb(214, 244, 255), 5 * (1 - a / 0.4), R * 2.4)
		puffOnce(q, "dust", "mist", q.at + V(0, 3, 0), V(R * 1.4, 5, R * 1.4), 80)
		puffOnce(q, "glit", "snow", q.at + V(0, 3, 0), V(R * 1.4, 6, R * 1.4), 90)
		return true
	end

	-- ═════ WATER ═════ one closed sheet, worked out anew every frame; two of them (out, and home)
	local NU, NV = if low then 15 else 25, if low then 13 else 19
	local HUMP = { { -2.1, 0 }, { -1.35, 0.16 }, { -0.72, 0.52 }, { -0.28, 0.86 }, { 0, 1 }, { 0.24, 0.86 }, { 0.56, 0.5 }, { 1.0, 0.15 }, { 1.55, 0 } }
	local BREAK = { { -1.9, 0 }, { -1.15, 0.2 }, { -0.6, 0.62 }, { -0.16, 0.96 }, { 0.36, 1.04 }, { 0.82, 0.72 }, { 0.3, 0.74 }, { -0.02, 0.3 }, { 0.75, 0 } }
	local FALL = { { -1.6, 0 }, { -1.0, 0.2 }, { -0.5, 0.5 }, { 0, 0.7 }, { 0.7, 0.66 }, { 1.36, 0.06 }, { 0.8, 0.3 }, { 0.62, 0.16 }, { 1.7, 0 } }
	local function along(list: any, s: number): (number, number)
		local x = s * (#list - 1)
		local i = clamp(floor(x), 0, #list - 2)
		local k = x - i
		local b, c = list[i + 1], list[i + 2]
		local a, d = list[max(i, 1)], list[min(i + 3, #list)]
		local function cr(n: number): number
			return 0.5 * (2 * b[n] + (c[n] - a[n]) * k + (2 * a[n] - 5 * b[n] + 4 * c[n] - d[n]) * k * k + (3 * b[n] - a[n] - 3 * c[n] + d[n]) * k * k * k)
		end
		return cr(1), cr(2)
	end
	-- (the outline of each stage at each row, once)
	local LINE = { {}, {}, {} }
	for n, list in { HUMP, BREAK, FALL } do
		for j = 0, NV do
			LINE[n][j] = { along(list, j / NV) }
		end
	end
	local waves = {}
	for n = 1, 2 do
		local sheet = { v = {}, t = {}, c = {} }
		for i = 0, NU do
			for j = 0, NV do
				local c = F.ramp({ rgb(6, 48, 78), rgb(10, 80, 112), rgb(26, 132, 150), rgb(120, 214, 214), rgb(250, 255, 255), rgb(222, 248, 246), rgb(40, 158, 162), rgb(8, 86, 112), rgb(4, 44, 74) }, j / NV)
				table.insert(sheet.v, V(0, 0, 0))
				table.insert(sheet.c, F.times(c, 0.84 + 0.42 * F.noise(i * 1.7, j * 0.22, 4) + 0.12 * h(i, 3)))
			end
		end
		local function id(i: number, j: number): number
			return i * (NV + 1) + j + 1
		end
		for i = 0, NU - 1 do
			for j = 0, NV - 1 do
				for _, q in { id(i, j), id(i, j + 1), id(i + 1, j + 1), id(i, j), id(i + 1, j + 1), id(i + 1, j) } do
					table.insert(sheet.t, q)
				end
			end
		end
		waves[n] = kit:live("tide" .. n, sheet, { mat = "Glass", shine = 0.3, color = rgb(255, 255, 255), grid = { NU + 1, NV + 1 }, box = V(150, 60, 150) })
	end
	X.waves = waves
	function A.wave(a: number, q: any): boolean
		local mesh = waves[(q.k or 1) % 2 + 1]
		local T = q.time
		local over = T + 0.5
		if a > over then
			mesh:off()
			return false
		end
		local R, way = q.R, q.dir
		local side = V(-way.Z, 0, way.X)
		local H = R * (if q.big then 0.85 else 0.92) * F.bump(0, 0.34 * T + 0.08, 0.86 * T, T + 0.45, a)
		local curlAll = if a < 0.4 * T then 0.75 * E.io(a / (0.4 * T)) elseif a < 0.8 * T then 0.75 + 0.35 * (a / T - 0.4) / 0.4 else 1.1 + 0.9 * E.io((a - 0.8 * T) / (0.2 * T + 0.3))
		local c = q.at:Lerp(q.to, clamp(a / T, 0, 1.06))
		local v, lip = {}, {}
		local mid = floor(NV * 0.58 + 0.5)
		for i = 0, NU do
			local u = i / NU * 2 - 1
			local own = E.io((1 - abs(u)) / 0.55)
			local curl = clamp(curlAll - 0.2 * u * u, 0, 2)
			local tall = H * (0.05 + 0.95 * own ^ 0.8) * (1 + 0.07 * sin(u * 7 + a * 2) + 0.24 * F.noise(u * 5, a * 1.4, 3))
			local x0 = u * R * 1.2
			local base = c - way * (R * 0.34 * u * u) + side * x0
			local n = if curl <= 1 then 1 else 2
			local L0, L1, k = LINE[n], LINE[n + 1], E.io(if curl <= 1 then curl else curl - 1)
			for j = 0, NV do
				local p0, p1 = L0[j], L1[j]
				local x, y = p0[1] + (p1[1] - p0[1]) * k, p0[2] + (p1[2] - p0[2]) * k
				local s = j / NV
				local rip = 0.38 * sin(s * 22 - a * 14 + x0 * 0.35 + 3 * F.noise(u * 4, s * 3, 5)) * min(1, y * 3)
				local p = base + way * (x * tall * 0.66 + rip) + V(0, max(-0.6, y * tall - 0.5 + rip * 0.4), 0)
				v[i * (NV + 1) + j + 1] = p
				if j == mid then
					lip[i] = p
				end
			end
		end
		mesh:set(CF(), v, nil, if a > T then E.io((a - T) / 0.5) else 0.04)
		local wild = F.span(0.18 * T, 0.45 * T, a) * (1 - F.span(T, over, a))
		if wild > 0 then
			for i = 1, NU - 1, if X.n < 0.8 then 2 else 1 do
				for n = 1, 2 do
					local id = i * 5 + n
					local s = R * (0.09 + 0.12 * h(id, 1)) * (0.35 + 0.65 * (1 - abs(i / NU * 2 - 1))) * wild * (0.8 + 0.3 * sin(a * 12 + id))
					foam.add(CF(lip[i] + V(hs(id, 2) * R * 0.05, R * 0.03 * hs(id, 3) - n * R * 0.03, hs(id, 4) * R * 0.05)) * CFrame.Angles(a * 4 + id, id, 0), V(s * 1.5, s * 0.8, s), F.mix(rgb(214, 240, 244), rgb(255, 255, 255), h(id, 5)), 0.06 + 0.9 * F.span(T, over, a))
				end
			end
			-- (the crest runs over to its back, in streaks; behind it the floor is white)
			for i = 1, many(46) do
				local u = hs(i, 15)
				local own = E.io((1 - abs(u)) / 0.55)
				local b = (a * 1.5 + h(i, 16)) % 1
				local tall = H * (0.05 + 0.95 * own ^ 0.8)
				local x, y = -0.1 - 1.02 * b, 1 - 0.86 * b ^ 1.1
				local s = R * (0.07 + 0.1 * h(i, 17)) * wild * (1.1 - 0.6 * b)
				foam.add(CF(c - way * (R * 0.34 * u * u) + side * (u * R * 1.2) + way * (x * tall) + V(0, y * tall, 0)) * CFrame.Angles(i, a * 2, 0), V(s * 1.7, s * 0.5, s * 1.2), rgb(236, 250, 252), 0.04 + 0.6 * b)
			end
			for i = 1, many(40) do
				local b = h(i, 18)
				local at = q.at:Lerp(q.to, clamp(a / T - 0.06 - 0.32 * b, 0, 1))
				local s = R * (0.05 + 0.08 * h(i, 19)) * wild * (1 - b)
				if a / T > 0.08 + 0.32 * b then
					foam.add(CF(at + side * (hs(i, 20) * R * 0.95) + V(0, 0.1, 0)), V(s * 2, s * 0.35, s * 1.6), rgb(224, 246, 250), 0.15)
				end
			end
			-- (and all it throws up before its foot)
			for i = 1, many(34) do
				local u = hs(i, 11)
				local b = (a * 2.2 + h(i, 13)) % 1
				local s = R * (0.1 + 0.15 * h(i, 12)) * wild * (0.4 + 0.8 * b)
				foam.add(CF(c + way * (H * 0.55 + R * 0.24 * b - R * 0.3 * u * u) + side * (u * R * 1.05) + V(0, R * 0.34 * sin(b * pi) * h(i, 14), 0)) * CFrame.Angles(i, a * 3, 0), V(s * 1.5, s, s), rgb(238, 250, 252), 0.08 + 0.88 * b ^ 2)
			end
			local at = CFrame.lookAt(c + V(0, H * 0.8, 0), c + V(0, H * 0.8, 0) + way)
			breathe("spray", at, V(R * 1.8, H * 0.4, 3), 120 * wild)
			breathe("drops", at, V(R * 1.8, H * 0.4, 3), 110 * wild)
		end
		return true
	end

	-- ═════ FIRE ═════ a volcano out of the floor
	local function crater(q: any): Vector3
		return q.at + V(0, q.R * 1.02, 0)
	end
	function A.cone(a: number, q: any): boolean
		local T, R = q.time, q.R
		if a > T + 0.75 then
			return false
		end
		local g = F.settle(a / 0.6, 0.85, 4)
		local sink = E.into((a - T) / 0.7)
		local S = R * 1.02
		local p = q.at + V(0, (g - 1 - sink) * S * 1.05, 0)
		local cf = CF(p) * CFrame.Angles(0, q.id, 0)
		cone.add(cf, V(S * 0.95, S, S * 0.95), F.mix(rgb(98, 78, 78), rgb(160, 84, 50), max(0, 0.6 - a)), 0)
		lava.add(cf, V(S * 0.955, S * 1.004, S * 0.955), F.ramp(HOT, 0.42 + 0.14 * sin(a * 7)), 0)
		local top = p + V(0, S * 0.98, 0)
		local on = F.span(0.3, 0.5, a) * (1 - F.span(T - 0.1, T + 0.3, a))
		if on > 0 then
			breathe("fire", CF(top), V(R * 0.4, 1, R * 0.4), 120 * on)
			breathe("cinder", CF(top + V(0, 2, 0)), V(R * 0.6, 3, R * 0.6), 60 * on)
			shine(top + V(0, 4, 0), rgb(255, 130, 50), 4 * on, R * 3)
		end
		-- (smoke: black, lit from below. Real smoke carries it up; only right over the crater there are a few dark rolls
		-- of it, small: big ones hung in the hall like brown boulders)
		if on > 0 then
			breathe("ash", CF(top + V(0, R * 0.25, 0)), V(R * 0.5, 2, R * 0.5), 46 * on)
		end
		local n = many(26)
		for i = 1, n do
			local span = 0.9
			local b = a - 0.3 - i / n * span
			if b > 0 and a - (b % span) < T then
				b %= span
				local y = (15 * b - 3 * b * b) * R / 16
				local s = R * (0.12 + 0.2 * b) * (0.7 + 0.6 * h(i, 51))
				local w = h(i, 52) * TAU + b
				local r = R * (0.06 + 0.2 * b) * h(i, 53)
				local glow = clamp(1 - y / (R * 0.3), 0, 1) ^ 2
				local fade = if a > T then (a - T) / 0.75 else 0
				smoke.add(CF(V(p.X, q.at.Y + S * 0.95, p.Z) + V(cos(w) * r, y, sin(w) * r)) * CFrame.Angles(b * 1.4 + i, b, i), V(s * 1.1, s, s), F.mix(rgb(30, 26, 30), rgb(255, 98, 30), glow * 0.8), clamp(0.05 + (b / span) ^ 1.5 * 0.95 + fade, 0, 1))
			end
		end
		-- fountain: gouts of it on short arcs
		for i = 1, if low then 6 else 16 do
			local b = (a * 1.7 + h(i, 54)) % 1
			if on > 0.1 then
				local w = h(i + floor(a * 1.7 + h(i, 54)) * 17, 55) * TAU
				local d = V(cos(w), 0, sin(w)) * R * 0.75 * h(i, 56)
				local at = top + d * b + V(0, 26 * b - 34 * b * b, 0) * (R / 16)
				local vel = d + V(0, 26 - 68 * b, 0) * (R / 16)
				flames.add(F.along(at, -vel.Unit, V(0.2, 0.3, 1)), V(R * 0.2, R * 0.34, R * 0.2) * (1 - 0.6 * b) * on, F.ramp(HOT, 0.15 + 0.7 * b), 0.05 + 0.5 * b)
			end
		end
		if a < 0.7 then
			A.rubble(a, q, q.at, R * 0.9, 34)
			ring(q.at + V(0, 0.5, 0), R * 1.4 * E.out(a / 0.4), 0.7, HOT[3], a / 0.7)
			puffOnce(q, "up", "grit", q.at + V(0, 1, 0), V(R * 1.6, 2, R * 1.6), 60)
		end
		return true
	end
	-- a burning rock on its arc; where it lands it splashes
	function A.meteor(a: number, q: any): boolean
		local T = q.time
		if a > T + 0.55 then
			return false
		end
		local from = q.from or crater({ at = q.at, R = q.R0 or 16 })
		local high = max(12, (from - q.to).Magnitude * 0.4)
		local function where(s: number): Vector3
			return from:Lerp(q.to, s) + V(0, high * 4 * s * (1 - s) * 0.6, 0)
		end
		if a < T then
			local s = clamp(a / T, 0, 1)
			local p, back = where(s), where(max(0, s - 0.05))
			local v = p - back
			local d = if v.Magnitude > 0.01 then v.Unit else V(0, -1, 0)
			local big = q.size or 2.6
			head.add(F.along(p, d, V(0.3, 0, 1)), V(big, big * 1.75, big), F.ramp(HOT, 0.1), 0)
			for j = 1, if low then 2 else 4 do
				local e = where(max(0, s - 0.07 * j))
				flames.add(F.along(e, -d + F.hv(j * 7 + q.id) * 0.14, V(0.2, 0.3, 1)), V(big * 2.4, big * 4, big * 2.4) * (1 - 0.17 * j), F.ramp(HOT, 0.2 + 0.18 * j), 0.1 + 0.16 * j)
			end
			local tail = where(max(0, s - 0.4))
			streak(p, tail, (tail - p) / 3, (tail - p) / 3, big * 1.1, 0.2, rgb(255, 124, 34), 0.45)
		else
			local b = a - T
			for i = 1, if low then 5 else 9 do
				local w = i / 9 * TAU + q.id
				local o = V(cos(w), 0, sin(w))
				local k = b / 0.55
				flames.add(F.along(q.to + o * (1 + 7 * E.out(k)), UP * (1.2 - k) + o * 0.8, V(0.2, 0.3, 1)), V(3.2, 6, 3.2) * (1 - k), F.ramp(HOT, 0.2 + 0.7 * k), 0.1 + 0.8 * k)
			end
			ring(q.to + V(0, 0.4, 0), 2 + 10 * E.out(b / 0.35), 0.4, HOT[3], clamp(b / 0.4, 0, 1))
			puffOnce(q, "hit", "cinder", q.to + V(0, 1, 0), V(2, 1, 2), 22)
			shine(q.to + V(0, 3, 0), HOT[3], 3 * (1 - b / 0.4), 18)
		end
		return true
	end

	-- ═════ LEAF ═════ a tree, and everything that falls from it
	local function treeAt(at: Vector3, R: number, a: number, gone: number, id: number, t: number)
		local S = R * 1.15
		local g = F.settle(a / 0.42, 0.7, 4.2)
		local bark = rgb(104, 72, 58)
		if gone < 1 then
			trunk.add(CF(at - V(0, 0.4, 0)) * CFrame.Angles(0, id, 0), V(S * 0.62, S * 0.8 * max(0.02, g), S * 0.62) * (1 - gone * 0.6), bark, gone)
		end
		local n = 6
		for i = 1, n do
			local w = i * 2.39996 + id
			local d = V(cos(w), 0.75 + 0.5 * (i / n), sin(w)).Unit
			local base = at + V(0, S * (0.5 + 0.2 * i / n) * g, 0)
			local gg = F.settle((a - 0.16 - 0.02 * i) / 0.4, 0.8, 4.4)
			if gg > 0 and gone < 1 then
				limb.add(F.along(base, d, UP), S * 0.5 * gg, bark, gone)
			end
			for j = 1, if low then 4 else 9 do
				local id2 = i * 13 + j
				local b = F.settle((a - 0.26 - 0.03 * j) / 0.42, 0.8, 4.2)
				if b > 0 then
					local k = 0.5 + 0.62 * h(id2, 61)
					local p = base + d * (S * 0.5 * k) + F.hv(id2) * V(S * 0.2, S * 0.12, S * 0.2) + V(sin(t * 1.6 + id2), 0.5 * sin(t * 2.2 + i), cos(t * 1.4 + id2)) * 0.18
					local s = S * (0.17 + 0.13 * h(id2, 62)) * b * (1 - E.into(gone))
					bloom.add(CF(p + d * (gone * 6)) * CFrame.Angles(id2, id2 * 2, 0), V(s * 1.15, s * 0.9, s * 1.15), F.mix(F.mix(rgb(236, 104, 158), rgb(255, 190, 214), h(id2, 63)), rgb(255, 240, 244), max(0, d.Y * 0.4 - 0.2)), 0)
				end
			end
		end
	end
	function A.tree(a: number, q: any): boolean
		local T, R = q.time, q.R
		if a > T + 0.45 then
			return false
		end
		local gone = F.span(T, T + 0.4, a)
		treeAt(q.at, R, a, gone, q.id, X.t)
		for i = 1, many(34) do
			local v = sqrt(h(i, 71))
			local w = i * 2.39996
			local b = F.settle((a - 0.1 - 0.3 * v) / 0.4, 0.9, 4.4) * (1 - gone)
			if b > 0 then
				local s = (1.4 + 1.2 * h(i, 72)) * b
				tuft.add(CF(q.at + V(cos(w) * R * v, -0.1, sin(w) * R * v)) * CFrame.Angles(0, i, 0), V(s * 1.4, s, s * 1.4), F.mix(rgb(78, 150, 52), rgb(150, 206, 84), h(i, 73)), 0)
			end
		end
		-- the petals go round it, and every tick a ring of them closes in
		local wild = F.span(0.3, 0.8, a) * (1 - gone)
		for i = 1, many(150) do
			local r = R * (0.25 + 0.72 * h(i, 74)) + 1.2 * sin(a * 2 + i)
			local w = h(i, 75) * TAU + a * (2.6 + 22 / r)
			local y = R * (0.06 + 0.8 * h(i, 76) ^ 1.4) + 1.5 * sin(a * 2.3 + i * 1.3)
			petal.add(CF(q.at + V(cos(w) * r, y, sin(w) * r)) * CFrame.Angles(a * 5 + i, a * 4 * hs(i, 77), i), (0.8 + 0.7 * h(i, 78)) * wild, F.ramp(PINK, h(i, 79)), 0)
		end
		local beat = (a * 2) % 1
		if wild > 0.2 then
			ring(q.at + V(0, 0.5, 0), R * (1 - 0.75 * beat), 0.3, rgb(255, 200, 220), 0.35 + 0.65 * beat)
		end
		breathe("breeze", CF(q.at + V(0, R * 0.5, 0)), V(R * 1.6, R * 0.8, R * 1.6), 70 * wild)
		shine(q.at + V(0, R * 0.6, 0), rgb(255, 190, 214), 1.6 * wild, R * 2)
		return true
	end
	function A.bloom(a: number, q: any): boolean
		if a > 1.15 then
			return false
		end
		local R = q.R
		for i = 1, many(190) do
			local w = h(i, 81 + q.id) * TAU + a * 1.6
			local up = h(i, 82)
			local d = V(cos(w) * (1 - 0.5 * up), 0.15 + 0.9 * up, sin(w) * (1 - 0.5 * up))
			local p = q.at + V(0, R * 0.5, 0) + d * (R * 1.35 * E.out3(a / 0.7) * (0.5 + 0.5 * h(i, 83))) - V(0, 16 * a * a, 0)
			petal.add(CF(p) * CFrame.Angles(a * 9 + i, a * 7 * hs(i, 84), i), (1.1 + 1.1 * h(i, 85)) * (1 - (a / 1.15) ^ 3), F.ramp(PINK, h(i, 86)), 0)
		end
		ring(q.at + V(0, R * 0.4, 0), R * (0.3 + 1 * E.out(a / 0.4)), 0.7, rgb(255, 206, 224), clamp(a / 0.5, 0, 1))
		shine(q.at + V(0, R * 0.5, 0), rgb(255, 200, 220), 4 * (1 - a / 0.5), R * 2.4)
		puffOnce(q, "out", "breeze", q.at + V(0, R * 0.5, 0), V(R, R * 0.6, R), 80)
		return true
	end

	-- ═════ THE COMET ═════
	function A.rise(a: number, q: any): boolean
		if a > 0.8 then
			return false
		end
		for i = 1, 6 do
			local k = clamp(a / 0.5, 0, 1)
			local w = i / 6 * TAU + k * 4
			local function p(s: number): Vector3
				local ww = i / 6 * TAU + s * 4
				return q.at + V(cos(ww) * 3.4 * (1 - 0.6 * s), s * s * 46, sin(ww) * 3.4 * (1 - 0.6 * s))
			end
			local b = max(0, k - 0.35)
			streak(p(k), p(b), V(0, -6 * k, 0), V(0, 5 * k, 0), 0.9, 0.05, GLOW[KIND[i]], F.span(0.45, 0.8, a))
			local _ = w
		end
		for i = 1, 3 do
			local b = a - 0.07 * i
			if b > 0 then
				ring(q.at + V(0, 0.6 + 9 * (i - 1) * E.out(b / 0.5), 0), (14 - 3 * i) * E.out(b / 0.4), 0.5, C3(1, 1, 1), clamp(b / 0.55, 0, 1))
			end
		end
		for i = 1, many(34) do
			local w = i * 2.4
			local k = E.out(a / 0.7)
			local s = (1.6 + 2.2 * h(i, 91)) * (0.5 + 0.8 * k) * (1 - E.into(a / 0.8))
			puff.add(CF(q.at + V(cos(w), 0, sin(w)) * (2 + 12 * k * (0.6 + 0.5 * h(i, 92))) + V(0, 0.6 + 1.6 * h(i, 93) * k, 0)) * CFrame.Angles(i, a * 2, 0), V(s * 1.4, s * 0.8, s), rgb(222, 226, 234), 0)
		end
		return true
	end
	-- (where they come down: one feather's light of each element standing in a ring)
	function A.mark(a: number, q: any): boolean
		if q.over or a > q.time + 0.4 then
			return false
		end
		q.now = if q.now then q.now:Lerp(q.at, 0.3) else q.at
		local R = q.R
		for i = 1, 6 do
			local w = i / 6 * TAU + a * 1.6
			local p = q.now + V(cos(w) * R, 0, sin(w) * R)
			streak(p + V(0, 0.1, 0), p + V(0, 5.5 + sin(a * 5 + i), 0), V(0, 0, 0), V(0, 0, 0), 1.1, 0.1, GLOW[KIND[i]], 0.15)
		end
		local close = 1 - (a * 1.4) % 1
		ring(q.now + V(0, 0.3, 0), R * close, 0.25, C3(1, 1, 1), 0.35 + 0.5 * close)
		ring(q.now + V(0, 0.3, 0), R, 0.3, rgb(226, 236, 255), 0.2)
		return true
	end
	function A.dive(a: number, q: any): boolean
		if a > q.time + 0.05 then
			return false
		end
		-- (round the body itself: X.bodyAt)
		local p = X.bodyAt()
		local d = (q.to - (q.at + V(0, 40, 0))).Unit
		local k = clamp(a / q.time, 0, 1)
		for i = 1, 6 do
			local w = i / 6 * TAU + a * 22
			local s = V(cos(w), 0, sin(w)) * 1.7
			streak(p + s, p + s * 2.4 - d * (16 + 14 * k), d * -5, d * -5, 1.6, 0.1, GLOW[KIND[i]], 0.05)
		end
		for i = 1, many(30) do
			local b = (a * 9 + h(i, 95)) % 1
			local w = i * 2.4
			local o = V(cos(w), 0, sin(w))
			flames.add(F.along(p + o * (0.6 + 1.6 * b) + d * (2 - 9 * b), -d + o * 0.3, o), V(2.2, 5.5, 2.2) * (1.1 - b), F.mix(GLOW[KIND[i % 6 + 1]], C3(1, 1, 1), 0.35 * (1 - b)), 0.15 + 0.75 * b)
		end
		ring(p + d * 2.2, 7 + 2 * sin(a * 60), 0.5, C3(1, 1, 1), 0.3, F.along(V(0, 0, 0), -d, V(0, 0, 1)))
		return true
	end
	-- six sixths of a ring, each thrown up in its own element
	function A.crash(a: number, q: any): boolean
		if a > 1.25 then
			return false
		end
		local R, lit = q.R, q.k or 6
		local k = E.out3(a / 0.6)
		local fade = F.span(0.6, 1.25, a)
		for s = 1, 6 do
			local kind = KIND[s]
			local mid = (s - 0.5) / 6 * TAU + (q.turn or 0)
			local strong = if s <= lit then 1 else 0.6
			for i = 1, many(16) do
				local id = s * 50 + i
				local w = mid + hs(id, 1) * 0.5
				local o = V(sin(w), 0, cos(w))
				local r = R * (0.16 + 0.84 * k * (0.55 + 0.5 * h(id, 2)))
				local up = R * (0.35 + 0.5 * h(id, 3)) * strong
				local y = max(-1, up * 4 * (a / 0.95) * (1 - a / 0.95) * 0.9)
				local p = q.at + o * r + V(0, y, 0)
				if kind == "sand" then
					-- (a burst of sand: many small ones that thin out as they fly, never a few balls)
					for n = 0, 1 do
						local z = min(R, 15) * (0.045 + 0.05 * h(id + n, 4)) * (0.5 + 0.7 * k) * (1 - E.into(fade))
						storm.add(CF(p + F.hv(id + n * 7) * R * 0.12) * CFrame.Angles(a * 4, id + n, 0), V(z * 1.4, z, z), F.ramp(STORM, 0.3 + 0.7 * h(id + n, 5)), 0.1 + 0.5 * k)
					end
				elseif kind == "water" then
					local z = R * 0.62 * strong * (0.5 + 0.6 * h(id, 4)) * sin(clamp(a / 0.95, 0, 1) * pi)
					jet.add(F.along(q.at + o * r * 0.85 - V(0, 0.5, 0), UP + o * 0.75, o), V(z * 0.75, z + 0.1, z * 0.5), F.mix(rgb(60, 168, 206), rgb(200, 244, 248), h(id, 5)), 0.08 + 0.9 * fade)
				elseif kind == "ice" then
					local z = R * 0.5 * strong * (0.5 + 0.7 * h(id, 4)) * E.out5((a - 0.12 * h(id, 6)) / 0.12) * (1 - E.into(fade))
					if z > 0.05 then
						spear.add(F.along(q.at + o * (R * (0.25 + 0.65 * h(id, 2))), UP + o * 0.8, o), V(z * 0.46, z, z * 0.46), F.ramp(FROST, h(id, 5)), 0)
					end
				elseif kind == "fire" then
					local z = R * 0.42 * strong * (0.6 + 0.6 * h(id, 4)) * (1 - E.into(a / 1.1))
					flames.add(F.along(q.at + o * r * 0.8, UP + o * 0.5, o), V(z * 0.9, z, z * 0.9), F.ramp(HOT, h(id, 5) * 0.7 + 0.3 * k), 0.08 + 0.85 * fade)
				elseif kind == "leaf" then
					for n = 0, 2 do
						petal.add(CF(p + F.hv(id + n) * 3) * CFrame.Angles(a * 9 + id + n, a * 6, id), (1 + h(id, 4)) * (1 - fade), F.ramp(PINK, h(id + n, 5)), 0)
					end
				else
					local z = R * (0.05 + 0.08 * h(id, 4)) * (1 - E.into(fade))
					if i % 4 == 0 then
						local cf = CF(p) * CFrame.Angles(a * 5 + id, a * 3, 0)
						rock.add(cf, z * 1.2, nil, 0)
						vein.add(cf, z * 1.22, nil, 0)
					else
						rubble.add(CF(p) * CFrame.Angles(a * 8 + id, a * 5, 0), z, nil, 0)
					end
				end
			end
			local far = q.at + V(sin(mid), 0, cos(mid)) * R * (0.3 + 0.7 * k) + V(0, 0.4, 0)
			streak(q.at + V(0, 0.4, 0), far, V(0, 0, 0), V(0, 0, 0), 0.6, 2.4, GLOW[kind], 0.1 + 0.9 * F.span(0.3, 0.8, a))
		end
		ring(q.at + V(0, 0.6, 0), R * 1.15 * E.out(a / 0.35), 1, C3(1, 1, 1), clamp(a / 0.45, 0, 1))
		ring(q.at + V(0, 3, 0), R * 0.7 * E.out(a / 0.5), 0.6, C3(1, 1, 1), clamp(a / 0.6, 0, 1))
		shine(q.at + V(0, 9, 0), C3(1, 1, 1), (q.dim or 1) * 3 * (1 - a / 0.5), R * 2.6)
		puffOnce(q, "in", "grit", q.at + V(0, 2, 0), V(R, 3, R), 70)
		return true
	end

	-- ═════ SIX LIVING LANDS ═════
	local function lay(q: any)
		local list = {}
		local R = q.R
		for s = 1, 6 do
			local kind = KIND[s]
			local mid = (s - 0.5) / 6 * TAU + q.turn
			local function put(style: string, r: number, off: number, z: any)
				local w = mid + off
				z.style, z.kind, z.r, z.w = style, kind, r, w
				z.p = V(sin(w) * r, 0, cos(w) * r)
				z.t0 = 0.12 + 0.6 * r / R + 0.05 * h(#list, 7)
				table.insert(list, z)
			end
			-- (its ground)
			for i = 1, 15 do
				local v = sqrt((i - 0.4) / 15)
				local wide = R * (0.075 + 0.075 * v)
				put("soil", R * (0.08 + 0.84 * v), hs(s * 20 + i, 1) * 0.4, { s = V(wide, wide * (0.1 + 0.12 * h(i, s)), wide * 0.95), yaw = i * 2 })
			end
			local n = many(if kind == "stone" then 24 elseif kind == "leaf" then 26 else 14)
			for i = 1, n do
				local v = (i / n) ^ 0.8
				local id = s * 100 + i
				local r = R * (0.2 + 0.74 * v)
				local off = hs(id, 2) * 0.42
				local tall = R * (0.05 + 0.16 * v) * (0.6 + 0.8 * h(id, 3))
				if kind == "sand" then
					put("dune", r, off * 0.8, { s = V(tall * 1.7, tall * 1.1, tall * 1.5), yaw = mid + hs(id, 4), c = F.mix(rgb(222, 172, 102), rgb(250, 212, 148), h(id, 5)) })
				elseif kind == "water" then
					put("swell", r, off, { s = V(tall * 2.6, tall * 0.5, tall * 1.2), yaw = mid, c = F.mix(rgb(36, 128, 150), rgb(120, 206, 212), h(id, 5)) })
				elseif kind == "ice" then
					put("spear", r, off, { s = V(tall * 0.9, tall * 1.9, tall * 0.9), d = (UP + F.hv(id) * 0.35).Unit, c = F.ramp(FROST, h(id, 5)) })
				elseif kind == "fire" then
					put(if i % 3 == 0 then "boulder" else "tongue", r, off, { s = if i % 3 == 0 then V(tall, tall, tall) else V(tall * 0.9, tall * 1.5, tall * 0.9), yaw = i, c = if i % 3 == 0 then rgb(52, 40, 42) else F.mix(rgb(255, 184, 60), rgb(255, 92, 22), h(id, 5)) })
				elseif kind == "leaf" then
					put(if i % 4 == 0 then "flower" else "tuft", r, off, { s = V(2.6, 2, 2.6) * (0.7 + 0.8 * h(id, 3)), yaw = i, c = if i % 4 == 0 then F.ramp(PINK, h(id, 5)) else F.mix(rgb(78, 150, 52), rgb(150, 206, 84), h(id, 5)) })
				else
					local w = R * 0.052
					put("column", r, off, { s = V(w, tall * 1.7 + 1, w), yaw = i, c = F.mix(STONE[1], STONE[2], h(id, 5)) })
				end
			end
		end
		q.list = list
	end
	A["break"] = function(a: number, q: any): boolean
		if not q.list then
			lay(q)
		end
		local R, T = q.R, q.time
		if a > T + 1.1 then
			return false
		end
		-- the cracks between the lands
		local go = E.out(a / 0.3)
		for s = 0, 5 do
			local w = s / 6 * TAU + q.turn
			local o = V(sin(w), 0, cos(w))
			local n = V(o.Z, 0, -o.X)
			local bend = n * (R * 0.12 * (if s % 2 == 0 then 1 else -1))
			streak(q.at + V(0, 0.5, 0), q.at + o * (R * go) + V(0, 0.5, 0), bend, bend, 1.1 + 0.3 * sin(a * 9 + s), 2.6, F.mix(GLOW[KIND[s + 1]], C3(1, 1, 1), 0.4), 0.05 + 0.95 * F.span(T, T + 0.4, a))
		end
		if a < 0.5 then
			ring(q.at + V(0, 0.8, 0), R * E.out(a / 0.42), 1.2, C3(1, 1, 1), a / 0.5)
			A.rubble(a, q, q.at, R * 0.7, 60)
		end
		for i, z in q.list do
			local b = a - z.t0
			if b <= 0 then
				continue
			end
			local wall = T + z.r / R * 0.4 -- (the last beat's wind takes it)
			local c = (a - wall) / 0.45
			if c >= 1 then
				continue
			end
			local g = F.settle(b / 0.4, 0.9, 4.4)
			local s: Vector3, p: Vector3, clear = z.s, q.at + z.p, 0
			local o = z.p.Unit
			local more = CF()
			if c > 0 then
				p += o * (46 * c * c) + V(0, 9 * c * (1 - c) * 2, 0)
				s *= 1 - E.into(c)
				more = CFrame.Angles(-2 * c, c * 1.5, 0)
			end
			local style = z.style
			if style == "soil" then
				soil[z.kind].add(CF(p + V(0, -s.Y * (1 - min(g, 1)) - 0.12, 0)) * CFrame.Angles(0, z.yaw, 0), V(s.X * (0.4 + 0.6 * min(g, 1)), max(0.05, s.Y * g), s.Z * (0.4 + 0.6 * min(g, 1))), nil, if c > 0 then E.into(c) else nil)
			elseif style == "dune" then
				storm.add(CF(p + V(0, s.Y * 0.12 * g, 0)) * CFrame.Angles(0, z.yaw, 0) * more, V(s.X, s.Y * max(0.02, g), s.Z), z.c, 0)
			elseif style == "swell" then
				local run = sin(a * 3.4 + i)
				jet.add(CF(p + o * run * 1.6 + V(0, -0.3, 0)) * CFrame.Angles(0, z.yaw + 0.5 * pi, 0) * more, V(s.X, s.Y * (0.7 + 0.5 * run) * max(0.02, g), s.Z), z.c, 0.12)
			elseif style == "spear" then
				spear.add(F.along(p - z.d * (s.Y * (1 - E.out5(b / 0.12))), z.d, o) * more, s, z.c, clear)
			elseif style == "boulder" then
				rock.add(CF(p + V(0, s.Y * (g - 1), 0)) * CFrame.Angles(0, z.yaw, 0) * more, s, z.c, 0)
			elseif style == "tongue" then
				local lick = 0.16 * sin(a * 13 + i * 1.7) + 0.1 * sin(a * 23 + i)
				flames.add(CF(p) * CFrame.Angles(0, z.yaw + a, 0.12 * sin(a * 8 + i)) * more, V(s.X * (1 - lick), s.Y * g * (1 + lick), s.Z), z.c, 0.1)
			elseif style == "tuft" then
				tuft.add(CF(p) * CFrame.Angles(0, z.yaw, 0) * more, s * max(0.02, g), z.c, 0)
			elseif style == "flower" then
				bloom.add(CF(p + V(0, 1.2 * g, 0)) * CFrame.Angles(0, z.yaw, 0) * more, s * 0.8 * max(0.02, g), z.c, 0)
			else
				column.add(CF(p + V(0, (g - 1) * (s.Y + 1), 0)) * CFrame.Angles(0, z.yaw, 0) * more, s, z.c, 0)
			end
		end
		return true
	end
	-- each land's own blow, over the whole ring: the moves again, at its size
	function A.strike(a: number, q: any): boolean
		if q.done then
			return false
		end
		q.done = true
		local R, kind = q.R, KIND[q.k]
		local o = V(sin(q.turn), 0, cos(q.turn))
		local from, to = q.at + o * (R * 0.86), q.at - o * (R * 0.5)
		if kind == "sand" then
			X.play("storm", { at = from, to = q.at - o * R * 0.1, dir = -o, R = R * 0.36, time = 0.42, hold = 0.35 })
		elseif kind == "water" then
			X.play("wave", { at = from, to = to, dir = -o, R = R * 0.5, time = 0.62, k = 1, big = true })
		elseif kind == "ice" then
			X.play("spears", { at = q.at + o * R * 0.12, R = R * 0.62, time = 0.42, big = true })
			X.later(0.42, "shatter", { at = q.at + o * R * 0.12, R = R * 0.6 })
		elseif kind == "fire" then
			X.play("cone", { at = q.at + o * R * 0.62, R = R * 0.24, time = 1.1 })
			for i = 1, if low then 5 else 10 do
				local w = i * 2.4
				X.play("meteor", { from = q.at + o * R * 0.62 + V(0, R * 0.26, 0), to = q.at + V(cos(w), 0, sin(w)) * R * 0.7 * sqrt(h(i, 97)), time = 0.42 + 0.05 * i, size = 3.4 })
			end
		elseif kind == "leaf" then
			X.play("tree", { at = q.at + o * R * 0.55, R = R * 0.3, time = 0.75 })
			X.later(0.34, "bloom", { at = q.at, R = R * 0.72 })
		else
			X.play("keys", { at = from, to = to, dir = -o, R = R * 0.22, time = 0.3, stay = 0.5, squat = 0.5 }) -- (squat: across the whole ring they were walls as high as a house)
		end
		return false
	end
	-- one beat of six wings: a wall of wind from their feet to the edge
	function A.beat(a: number, q: any): boolean
		if a > 1 then
			return false
		end
		local R = q.R
		local r = R * clamp(a / 0.42, 0, 1.2)
		local fade = F.span(0.42, 0.95, a)
		for i = 1, many(120) do
			local w = i * 2.39996
			local row = h(i, 101)
			local s = R * (0.05 + 0.07 * h(i, 102)) * (0.7 + 0.7 * a) * (1 - E.into(fade))
			local kind = KIND[floor((w / TAU % 1) * 6) + 1]
			puff.add(CF(q.at + V(cos(w), 0, sin(w)) * (r - R * 0.1 * row) + V(0, R * 0.26 * row * (0.5 + a), 0)) * CFrame.Angles(a * 6 + i, i, 0), V(s * 1.2, s, s), F.mix(rgb(226, 232, 242), GLOW[kind], 0.25 + 0.3 * h(i, 103)), 0)
		end
		for i = 0, 2 do
			ring(q.at + V(0, 0.6 + i * 2.2, 0), max(0.1, r - i * 3), 1.1 - 0.3 * i, C3(1, 1, 1), clamp(a / 0.7 + 0.15 * i, 0, 1))
		end
		for s = 1, 6 do
			local w = (s - 0.5) / 6 * TAU + a * 2
			local o = V(cos(w), 0, sin(w))
			local n = V(-o.Z, 0, o.X)
			streak(q.at + o * r + V(0, 2, 0), q.at + o * r * 0.55 - n * r * 0.4 + V(0, 1, 0), n * r * -0.2, o * r * -0.2, 2.6, 0.2, GLOW[KIND[s]], 0.1 + 0.9 * F.span(0.3, 0.7, a))
		end
		shine(q.at + V(0, 6, 0), C3(1, 1, 1), 8 * (1 - a / 0.5), 60)
		puffOnce(q, "w", "grit", q.at + V(0, 2, 0), V(R * 0.8, 3, R * 0.8), 90)
		return true
	end

	-- ═════ A FEATHER OF EACH LIT WING ═════
	local quills = {}
	for _, kind in KIND do
		local L = X.LOOK[kind]
		quills[kind] = X.pile({ mesh = L.mesh, n = 4, mat = L.mat, color = L.c[3], clear = L.clear, fixed = true, cast = false })
	end
	function A.quill(a: number, q: any): boolean
		local T = q.time
		if a > T + 0.3 then
			return false
		end
		local glow = GLOW[q.kind]
		if a < T then
			local s = a / T
			local bend = q.bend
			local function where(k: number): Vector3
				k = clamp(k, 0, 1)
				return q.at:Lerp(q.to, k * k * (1.6 - 0.6 * k)) + bend * (4 * k * (1 - k))
			end
			local p, b = where(s), where(s - 0.08)
			local v = p - b
			quills[q.kind].add(F.along(p, if v.Magnitude > 0.01 then v else q.to - q.at, UP), V(2.4, 3.4, 2.4), nil, 0)
			streak(p, where(s - 0.5), (b - p) * 2, (p - b) * 2, 0.8, 0.05, glow, 0.1)
		else
			local k = (a - T) / 0.3
			ring(q.to, 1 + 6 * E.out(k), 0.4, glow, k, CFrame.Angles(q.id, q.id * 2, 0))
			puffOnce(q, "hit", if q.kind == "water" then "drops" elseif q.kind == "ice" then "snow" elseif q.kind == "fire" then "cinder" elseif q.kind == "leaf" then "breeze" else "grit", q.to, V(1, 1, 1), 12)
		end
		return true
	end

	-- ═════ IT COMES OVER THEM ═════ six streams run in to the back, and the wings break open
	function A.come(a: number, q: any): boolean
		local T = q.time
		if a > T + 0.7 then
			return false
		end
		local p = X.bodyAt() + V(0, 0.6, 0)
		if a < T then
			for k = 1, 6 do
				local c = clamp((a - 0.06 * k) / (T - 0.45), 0, 1)
				if c > 0 then
					local function where(s: number): Vector3
						s = clamp(s, 0, 1)
						local w = k / 6 * TAU - s * 5.2
						local r = 17 * (1 - s) ^ 1.3 + 0.6
						return p + V(cos(w) * r, 7 * sin(s * pi) * (0.4 + 0.2 * k) * (1 - s) - 1.5 * (1 - s), sin(w) * r)
					end
					local e = E.io(c)
					local h0, h1, h2 = where(e), where(e - 0.12), where(e - 0.24)
					local glow = GLOW[KIND[k]]
					streak(h0, h1, (where(e - 0.04) - h0), (h1 - where(e - 0.08)), 1.5, 1, glow, 0.05)
					streak(h1, h2, (where(e - 0.16) - h1), (h2 - where(e - 0.2)), 1, 0.1, glow, 0.35)
					A.speck(KIND[k], h0, a, k)
				end
			end
			shine(p + V(0, 6, 0), C3(1, 1, 1), 0.7 * a / T, 24)
		else
			local b = a - T
			for k = 1, 6 do
				local c = b - 0.018 * (k - 1)
				if c > 0 then
					ring(p + V(0, -2.4 + k * 0.9, 0), (q.R or 26) * E.out(c / 0.4) * (1.02 - 0.07 * k), 0.35, GLOW[KIND[k]], clamp(c / 0.5, 0, 1))
				end
			end
			shine(p + V(0, 9, 0), C3(1, 1, 1), 1 * (1 - b / 0.5), 36)
			for i = 1, many(70) do
				local w = i * 2.39996
				local e = E.out3(b / 0.6)
				local s = (1.2 + 2 * h(i, 111)) * (0.5 + e) * (1 - E.into(b / 0.7))
				puff.add(CF(q.at + V(cos(w), 0, sin(w)) * (3 + (q.R or 26) * 0.8 * e * (0.7 + 0.3 * h(i, 112))) + V(0, 0.5 + 2.4 * h(i, 113) * e, 0)) * CFrame.Angles(i, b * 3, 0), V(s * 1.4, s * 0.8, s), F.mix(rgb(150, 156, 172), GLOW[KIND[i % 6 + 1]], 0.3), 0.3 + 0.5 * e)
			end
		end
		return true
	end
	-- a bit of an element: what the head of its stream is made of
	function A.speck(kind: string, p: Vector3, a: number, k: number)
		for i = 1, if low then 2 else 4 do
			local o = F.hv(i * 3 + k + floor(a * 14)) * 0.7
			local cf = CF(p + o) * CFrame.Angles(a * 14 + i, a * 11, i)
			if kind == "sand" then
				storm.add(cf, 1.3, STORM[4], 0)
			elseif kind == "water" then
				foam.add(cf, 1.1, rgb(150, 224, 246), 0.1)
			elseif kind == "ice" then
				splint.add(cf, V(1.2, 2, 1.2), nil, 0)
			elseif kind == "fire" then
				flames.add(cf, V(1.8, 2.6, 1.8), F.ramp(HOT, i / 5), 0.1)
			elseif kind == "leaf" then
				petal.add(cf, 1.1, PINK[i % 3 + 1], 0)
			else
				rubble.add(cf, 1.1, rgb(120, 96, 170), 0)
			end
		end
	end
	Realm.new(X, A)
	return A
end
return Acts
