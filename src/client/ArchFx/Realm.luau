--!native
--!optimize 2
--[[
	WHAT THE WORLD DOES WHILE THE SIX WINGS ARE WORN (client/ArchFx; the moves themselves are Acts). The same pieces,
	the same clock: A[ev](a, q) -> true while it goes on.
		cut      a wing strikes with a blow: six elements, six shapes. q = { at, dir, R, kind, k, last }
		tread    where they step, that element comes up under the foot. q = { at, kind, turn }
		seal     the ground answers: six arcs round their feet, each lit with its wing (q.off ends it)
		crown    the sky answers: a wheel of six colors far over their head, seen from across a city (q.off ends it)
		wake     six ribbons behind the wing tips in the air (q.off ends it)
		dawn     their coming: six lights fall out of the sky into the back, and the ground breaks in six
		bud      the wings shut round them, and burst open
		Realm.new(X, A)       A: Acts' own table, gets these beside its own
]]
local Films = script.Parent.Parent:WaitForChild("Films")
local F = require(Films:WaitForChild("FilmMath"))
local V, CF, C3 = Vector3.new, CFrame.new, Color3.new
local rgb = Color3.fromRGB
local sin, cos, pi, max, min, clamp, ceil = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.ceil
local E, h, hs = F.ease, F.h, F.hs
local TAU = pi * 2
local UP = V(0, 1, 0)

local Realm = {}
local STORM = { rgb(194, 142, 84), rgb(226, 174, 104), rgb(250, 212, 136), rgb(255, 232, 178) }
local HOT = { rgb(255, 244, 178), rgb(255, 200, 70), rgb(255, 122, 26), rgb(222, 46, 16) }
local PINK = { rgb(255, 140, 184), rgb(255, 186, 210), rgb(255, 224, 232) }
local FROST = { rgb(116, 188, 236), rgb(176, 224, 250), rgb(240, 251, 255) }
local GREEN = { rgb(78, 150, 52), rgb(150, 206, 84) }
Realm.CUT = 0.55 -- (seconds a wing's strike is seen)
Realm.HIGH = 74 -- (studs over their head: the crown in the sky)

function Realm.new(X: any, A: any)
	local KIND, GLOW, low, P = X.KIND, X.GLOW, X.low, X.P
	local streak, ring, shine, breathe, once = X.streak, X.ring, X.shine, X.breathe, X.once1
	local function many(n: number): number
		return ceil(n * X.n)
	end
	-- a bow of light, from a0 to a1 round `at` (angles from the direction `face`), one ribbon a third of a turn at most.
	-- thin: it is widest past its middle and gone at both ends (a light has no edge)
	local function bow(at: Vector3, face: number, a0: number, a1: number, r: number, w0: number, w1: number, c: Color3, clear: number, tilt: number?, thin: boolean?)
		local n = max(if thin then 2 else 1, ceil(math.abs(a1 - a0) / 1.75))
		for i = 1, n do
			local b0, b1 = face + a0 + (a1 - a0) * (i - 1) / n, face + a0 + (a1 - a0) * i / n
			local hand = r * 4 / 3 * math.tan((b1 - b0) / 4)
			local p0, p1 = V(sin(b0), 0, cos(b0)), V(sin(b1), 0, cos(b1))
			local t0, t1 = V(cos(b0), 0, -sin(b0)), V(cos(b1), 0, -sin(b1))
			local lift = tilt or 0
			local y0, y1 = V(0, lift * r * sin(b0 - face), 0), V(0, lift * r * sin(b1 - face), 0)
			local k0, k1 = (i - 1) / n, i / n
			if thin then
				k0, k1 = sin(pi * k0 ^ 1.4), sin(pi * k1 ^ 1.4)
			end
			streak(at + p0 * r + y0, at + p1 * r + y1, t0 * hand, t1 * hand, w0 + (w1 - w0) * k0, w0 + (w1 - w0) * k1, c, clear)
		end
	end

	-- ═════ A WING STRIKES WITH THE HAND ═════
	-- (each comes at them in its own way: sand rolls, water stands up and falls, ice stabs and stops, fire licks out,
	-- leaves whirl, stone comes up from under)
	local SHAPE: { [string]: any } = {}
	function SHAPE.sand(a, q, face, half, R)
		local k = E.out(a / 0.32)
		local fade = F.span(0.28, Realm.CUT, a)
		local n = many(if q.last then 96 else 60)
		for i = 1, n do
			local w = face + half * ((i - 0.5) / n * 2 - 1)
			local row = h(i, 3)
			local r = 4 + (R - 4) * k * (0.72 + 0.28 * h(i, 5))
			local s = R * (0.05 + 0.055 * h(i, 7)) * (0.5 + 0.8 * k) * (1 - E.into(fade))
			P.storm.add(CF(q.at + V(sin(w) * r, R * 0.2 * row * (0.4 + k) + 0.6, cos(w) * r)) * CFrame.Angles(a * 7 + i, i, a * 3), V(s * 1.7, s * 0.85, s * 1.2), F.ramp(STORM, clamp(row * 0.8 + 0.2 * h(i, 9), 0, 1)), 0.03 + 0.4 * fade)
		end
		breathe("sand", CF(q.at + V(sin(face), 0, cos(face)) * R * 0.5 * k + V(0, 2, 0)), V(R, 3, R), 60 * (1 - fade))
	end
	function SHAPE.water(a, q, face, half, R)
		local k = E.out(a / 0.3)
		local fade = F.span(0.26, Realm.CUT, a)
		local n = many(if q.last then 64 else 40)
		for i = 1, n do
			local u = (i - 0.5) / n * 2 - 1
			local w = face + half * u
			local o = V(sin(w), 0, cos(w))
			local r = 3 + (R - 5) * k * (1 - 0.12 * u * u)
			local tall = R * 0.36 * sin(clamp(a / Realm.CUT, 0, 1) * pi) * (0.75 + 0.5 * h(i, 5))
			P.jet.add(F.along(q.at + o * r - V(0, 0.4, 0), UP + o * (0.5 + 0.9 * k), o), V(R * 0.26, tall + 0.1, R * 0.16), F.mix(rgb(44, 150, 200), rgb(190, 240, 248), h(i, 6)), 0.08 + 0.7 * fade)
			if i % 2 == 0 then
				local s = R * (0.05 + 0.05 * h(i, 8)) * (1 - E.into(fade))
				P.foam.add(CF(q.at + o * (r + tall * 0.55) + V(0, tall * 0.72, 0)) * CFrame.Angles(i, a * 5, 0), V(s * 1.6, s * 0.8, s), rgb(238, 251, 255), 0.05 + 0.6 * fade)
			end
		end
		breathe("drops", CF(q.at + V(sin(face), 0, cos(face)) * R * 0.6 * k + V(0, 3, 0)), V(R, 3, R), 70 * (1 - fade))
	end
	function SHAPE.ice(a, q, face, half, R)
		local over = E.into(F.span(0.36, Realm.CUT, a))
		for j = 1, if low then 2 else 3 do
			local n = many(if q.last then 9 + 6 * j else 3 + 4 * j)
			for i = 1, n do
				local id = j * 40 + i
				local w = face + half * ((i - 0.5) / n * 2 - 1) + hs(id, 1) * 0.08
				local o = V(sin(w), 0, cos(w))
				local g = E.out5((a - 0.055 * (j - 1) - 0.02 * h(id, 2)) / 0.09)
				if g > 0 then
					local tall = R * (0.12 + 0.07 * j) * (0.7 + 0.6 * h(id, 3))
					local d = (UP + o * 0.95).Unit
					P.spear.add(F.along(q.at + o * (R * 0.29 * j) - d * (tall * (1 - g)), d, o), V(tall * 0.5, tall, tall * 0.5) * (1 - over), F.ramp(FROST, h(id, 4)), 0)
				end
			end
		end
		breathe("snow", CF(q.at + V(sin(face), 0, cos(face)) * R * 0.5 + V(0, 3, 0)), V(R, 5, R), 40)
	end
	function SHAPE.fire(a, q, face, half, R)
		local k = E.out(a / 0.34)
		local fade = F.span(0.22, Realm.CUT, a)
		local n = many(if q.last then 96 else 62)
		for i = 1, n do
			local w = face + half * ((i - 0.5) / n * 2 - 1)
			local o = V(sin(w), 0, cos(w))
			local back = h(i, 5)
			local r = 3 + (R - 4) * k * (1 - 0.42 * back)
			local z = R * (0.2 + 0.18 * h(i, 7)) * (1 - 0.35 * back) * (1 - E.into(fade)) * (0.6 + 0.6 * k)
			P.flames.add(F.along(q.at + o * r + V(0, 0.2, 0), UP + o * (0.35 + 0.3 * k), o), V(z * 1.15, z, z * 1.15), F.ramp(HOT, 0.12 + 0.55 * back + 0.3 * fade), 0.06 + 0.7 * fade)
		end
		breathe("cinder", CF(q.at + V(sin(face), 0, cos(face)) * R * 0.6 * k + V(0, 2, 0)), V(R, 3, R), 60 * (1 - fade))
	end
	function SHAPE.leaf(a, q, face, half, R)
		local k = E.out(a / 0.36)
		local fade = F.span(0.3, Realm.CUT, a)
		for i = 1, many(if q.last then 110 else 70) do
			local w = face + half * hs(i, 3) + (1 - k) * 1.6 * (if q.k % 2 == 0 then 1 else -1)
			local r = 3 + (R - 3) * k * (0.45 + 0.55 * h(i, 5))
			local y = 1 + R * 0.24 * h(i, 7) + 1.4 * sin(a * 9 + i)
			local s = (1.1 + 1.1 * h(i, 8)) * (1 - E.into(fade))
			P.petal.add(CF(q.at + V(sin(w) * r, y, cos(w) * r)) * CFrame.Angles(a * 13 + i, a * 9 * hs(i, 9), i), s, if i % 3 == 0 then F.mix(GREEN[1], GREEN[2], h(i, 4)) else F.ramp(PINK, h(i, 4)), 0)
		end
		local n = many(if q.last then 18 else 11)
		for i = 1, n do
			local w = face + half * ((i - 0.5) / n * 2 - 1)
			local g = F.settle((a - 0.02 * i) / 0.2, 0.8, 4) * (1 - E.into(fade))
			if g > 0 then
				P.tuft.add(CF(q.at + V(sin(w), 0, cos(w)) * R * (0.3 + 0.5 * h(i, 11))) * CFrame.Angles(0, i, 0), V(3, 3.4, 3) * g, F.mix(GREEN[1], GREEN[2], h(i, 12)), 0)
			end
		end
	end
	function SHAPE.stone(a, q, face, half, R)
		local sink = E.into(F.span(0.34, Realm.CUT + 0.1, a))
		for j = 1, if low then 2 else 3 do
			local n = many(if q.last then 7 + 5 * j else 2 + 3 * j)
			for i = 1, n do
				local id = j * 30 + i
				local w = face + half * 0.92 * ((i - 0.5) / n * 2 - 1)
				local g = F.settle((a - 0.06 * (j - 1)) / 0.16, 0.85, 4.6)
				if g > 0 then
					local tall = R * (0.1 + 0.055 * j) * (0.7 + 0.7 * h(id, 3))
					local wide = R * 0.13
					local p = q.at + V(sin(w), 0, cos(w)) * (R * 0.29 * j)
					P.column.add(CF(p + V(0, (g - 1 - sink) * (tall + 1), 0)) * CFrame.Angles(0.16 * cos(w), i, -0.16 * sin(w)), V(wide, tall, wide), F.mix(rgb(64, 62, 72), rgb(126, 122, 138), h(id, 4)), 0)
					if a < 0.34 then
						P.hoop.add(CF(p + V(0, g * tall + 0.3, 0)), V(wide * 0.5, 1.2, wide * 0.5), GLOW.stone, 0.15 + a * 2)
					end
				end
			end
		end
		A.rubble(a, q, q.at + V(sin(face), 0, cos(face)) * R * 0.5, R * 0.5, 22)
	end
	function A.cut(a: number, q: any): boolean
		if a > Realm.CUT + 0.08 then
			return false
		end
		local face = math.atan2(q.dir.X, q.dir.Z)
		local half = if q.last then pi * 0.985 else 1.2
		SHAPE[q.kind](a, q, face, half, q.R)
		-- (and the wing's own edge, a bow of its light: it runs round with the blow, and out)
		local go = E.out(a / 0.2)
		local side = if q.k % 2 == 0 then 1 else -1
		local fade = F.span(0.14, 0.42, a)
		if fade < 1 then
			local r = q.R * (0.42 + 0.5 * go)
			local from = -half * side
			local to = from + 2 * half * side * go
			local tilt = if q.last then 0 else 0.16 * side
			bow(q.at + V(0, 3.2, 0), face, from, to, r, 0.05, 2.6, GLOW[q.kind], 0.1 + 0.9 * fade, tilt, true)
			if not low then
				bow(q.at + V(0, 3.4, 0), face, from + 0.3 * side, to, r * 0.9, 0.05, 1, C3(1, 1, 1):Lerp(GLOW[q.kind], 0.35), 0.3 + 0.7 * fade, tilt, true)
			end
		end
		if q.last then
			ring(q.at + V(0, 0.5, 0), q.R * E.out(a / 0.34), 0.6, GLOW[q.kind], clamp(a / 0.45, 0, 1))
		end
		shine(q.at + q.dir * q.R * 0.4 + V(0, 4, 0), GLOW[q.kind], 2.4 * (1 - a / (Realm.CUT + 0.08)), q.R * 1.4)
		return true
	end

	-- ═════ WHERE THEY STEP ═════
	function A.tread(a: number, q: any): boolean
		local T = 1.5
		if a > T then
			return false
		end
		local g = F.settle(a / 0.22, 0.8, 4.2)
		local off = E.into(F.span(0.9, T, a))
		local z = q.size or 1
		local kind = q.kind
		for i = 1, if low then 2 else 4 do
			local w = i * 2.4 + q.turn
			local o = V(cos(w), 0, sin(w))
			local id = i + q.id * 5
			if kind == "sand" then
				local s = 1.6 * z * (0.7 + 0.6 * h(id, 1)) * g * (1 - off)
				P.storm.add(CF(q.at + o * (0.8 + 1.3 * g) * z + V(0, 0.2 * s, 0)) * CFrame.Angles(0, i, 0), V(s * 1.5, s * 0.55, s), F.ramp(STORM, h(id, 2)), 0.05)
			elseif kind == "ice" then
				local tall = 2.6 * z * (0.6 + 0.8 * h(id, 1))
				P.spear.add(F.along(q.at + o * 0.5 * z, UP + o * 0.8, o), V(tall * 0.5, tall, tall * 0.5) * E.out5(a / 0.1) * (1 - off), F.ramp(FROST, h(id, 2)), 0)
			elseif kind == "fire" then
				local s = 2.3 * z * (0.7 + 0.6 * h(id, 1)) * g * (1 - off) * (1 + 0.16 * sin(a * 17 + i * 2))
				P.flames.add(CF(q.at + o * 0.9 * z) * CFrame.Angles(0, i, 0.1 * sin(a * 9 + i)), V(s * 0.8, s, s * 0.8), F.ramp(HOT, 0.2 + 0.5 * h(id, 2)), 0.12 + 0.6 * off)
			elseif kind == "leaf" then
				local s = 1.7 * z * (0.7 + 0.6 * h(id, 1)) * g * (1 - off)
				P.tuft.add(CF(q.at + o * 0.9 * z) * CFrame.Angles(0, i, 0), V(s * 1.3, s, s * 1.3), F.mix(GREEN[1], GREEN[2], h(id, 2)), 0)
				if i % 2 == 0 then
					P.bloom.add(CF(q.at + o * 1.1 * z + V(0, s * 0.8, 0)), 0.9 * z * g * (1 - off), F.ramp(PINK, h(id, 3)), 0)
				end
			elseif kind == "stone" then
				local tall = 1.5 * z * (0.6 + 0.9 * h(id, 1))
				P.column.add(CF(q.at + o * 1.1 * z + V(0, (min(g, 1.1) - 1 - off) * (tall + 0.4), 0)) * CFrame.Angles(0, i, 0), V(1.3 * z, tall, 1.3 * z), F.mix(rgb(64, 62, 72), rgb(126, 122, 138), h(id, 2)), 0)
			end
		end
		if kind == "water" then
			ring(q.at + V(0, 0.15, 0), 4.2 * z * E.out(a / 0.7), 0.3, rgb(170, 232, 250), clamp(a / 0.9, 0, 1))
			if a > 0.18 then
				ring(q.at + V(0, 0.15, 0), 2.6 * z * E.out((a - 0.18) / 0.7), 0.25, rgb(210, 246, 255), clamp((a - 0.18) / 0.9, 0, 1))
			end
			once(q, "wet", "drops", q.at + V(0, 0.4, 0), V(1, 0.4, 1), 7)
		elseif a < 0.5 and not low then
			ring(q.at + V(0, 0.15, 0), 3 * z * E.out(a / 0.4), 0.22, GLOW[kind], 0.25 + 0.75 * clamp(a / 0.45, 0, 1))
		end
		return true
	end

	-- one bit of an element
	local function speck(kind: string, cf: CFrame, z: number, i: number)
		if kind == "sand" then
			P.storm.add(cf, 1.1 * z, STORM[3], 0)
		elseif kind == "water" then
			P.foam.add(cf, 0.9 * z, rgb(150, 224, 246), 0.1)
		elseif kind == "ice" then
			P.splint.add(cf, V(0.9, 1.7, 0.9) * z, nil, 0)
		elseif kind == "fire" then
			P.flames.add(CF(cf.Position), V(1.2, 2, 1.2) * z, F.ramp(HOT, 0.2 + 0.2 * i), 0.1)
		elseif kind == "leaf" then
			P.petal.add(cf, 1.2 * z, PINK[i % 3 + 1], 0)
		else
			P.rubble.add(cf, 0.9 * z, rgb(120, 96, 170), 0)
		end
	end
	-- (something that stays: how much of it is there now; false once it is gone for good)
	local function weight(q: any, on: boolean, pace: number): number?
		q.w = (q.w or 0) + ((if on and not q.off then 1 else 0) - (q.w or 0)) * pace
		return if q.off and q.w < 0.02 then nil else q.w
	end

	-- ═════ THE GROUND ANSWERS ═════ six arcs round their feet, in the order of the wings; a lit wing's burns
	function A.seal(_a: number, q: any): boolean
		local on = weight(q, not q.hide, 0.12)
		if not on then
			return false
		elseif on < 0.02 or not q.at then
			return true
		end
		for s = 1, 6 do
			local heat = clamp(X.heat[s] or 0, 0, 1.6)
			local r = (q.R or 8.5) * on * (1 + 0.03 * sin(X.t * 2.6 + s))
			local mid = X.t * 0.5 + (s - 0.5) / 6 * TAU
			bow(q.at + V(0, 0.22, 0), mid, -0.43, 0.43, r, 0.3 + 0.35 * heat, 0.3 + 0.35 * heat, GLOW[KIND[s]], 1 - on * (0.3 + 0.5 * min(heat, 1)))
			-- (what it is made of rises along a lit one)
			if heat > 0.3 then
				for i = 1, if low then 1 else 3 do
					local up = (X.t * 0.55 + i / 3 + s * 0.17) % 1
					local w = mid + 0.42 * hs(s * 7 + i, 1)
					speck(KIND[s], CF(q.at + V(sin(w) * r, 0.4 + 3.6 * up, cos(w) * r)) * CFrame.Angles(X.t * 3 + i, X.t * 2 + s, i), min(heat, 1) * on * sin(up * pi), i)
				end
			end
		end
		return true
	end

	-- ═════ THE SKY ANSWERS ═════ a slow wheel of six arms far over them. (Only where there is a sky: client/ArchFx)
	function A.crown(_a: number, q: any): boolean
		local on = weight(q, not q.hide, 0.05)
		if not on then
			return false
		elseif on < 0.02 or not q.at then
			return true
		end
		local mid = q.at + V(0, Realm.HIGH, 0)
		for s = 1, 6 do
			local heat = clamp(X.heat[s] or 0, 0, 1.4)
			local c = GLOW[KIND[s]]
			local w = X.t * 0.22 + (s - 0.5) / 6 * TAU
			-- (an arm: from near the middle out and round, wide at its end and gone at the point)
			local r = 58 * (0.4 + 0.6 * on) * (1 + 0.04 * sin(X.t * 1.3 + s))
			local o0, o1, o2 = V(sin(w), 0, cos(w)), V(sin(w + 1.15), 0, cos(w + 1.15)), V(sin(w + 2), 0, cos(w + 2))
			local n1, n2 = V(cos(w + 1.15), 0, -sin(w + 1.15)), V(cos(w + 2), 0, -sin(w + 2))
			local clear = 1 - on * (0.4 + 0.46 * min(heat, 1))
			local wide = 9 + 4 * heat
			streak(mid + o0 * 10 + V(0, 5, 0), mid + o1 * r - V(0, 7, 0), o0 * 26, n1 * 34, 1, wide, c, clear)
			if not low then
				streak(mid + o1 * r - V(0, 7, 0), mid + o2 * (r * 1.12) - V(0, 12, 0), n1 * 18, n2 * 18, wide, 0.3, c, clear + (1 - clear) * 0.2)
			end
		end
		return true
	end

	-- ═════ BEHIND THEM IN THE AIR ═════ six ribbons from the points of the wings
	function A.wake(_a: number, q: any): boolean
		local on = weight(q, q.fly == true, 0.14)
		if not on then
			return false
		end
		q.log = q.log or {}
		local log = q.log
		if on < 0.03 then
			table.clear(log)
			return true
		end
		local tips = {}
		for k = 1, 6 do
			tips[k] = X.tip(k, X.t)
		end
		table.insert(log, 1, { t = X.t, p = tips })
		while #log > 2 and X.t - log[#log].t > 0.5 do
			table.remove(log)
		end
		local m, z = log[max(1, ceil(#log / 2))], log[#log]
		for k = 1, 6 do
			local p0, p1, p2 = tips[k], m.p[k], z.p[k]
			if (p0 - p2).Magnitude > 3 then
				streak(p0, p2, (p1 - p0) * 0.66, (p2 - p1) * 0.66, 0.9, 0.05, GLOW[KIND[k]], 1 - 0.62 * on)
			end
		end
		return true
	end

	-- ═════ THEIR COMING ═════ six lights fall into the back; the ground breaks in six, and each sixth stands up
	function A.dawn(a: number, q: any): boolean
		local T, R = q.time, q.R
		if a > T + 1 then
			return false
		end
		local at = X.bodyAt()
		if a < T then
			for s = 1, 6 do
				local c = clamp((a - 0.09 * (s - 1)) / (T - 0.62), 0, 1)
				if c > 0 then
					local w = (s - 0.5) / 6 * TAU + 0.6 * a
					local o = V(sin(w), 0, cos(w))
					local e = E.into(c)
					local far = 24 * (1 - e) + 0.8
					local foot = at + o * far + V(0, 34 * (1 - e) ^ 2 + 1, 0)
					local clear = 0.12 + 0.88 * E.into(F.span(T - 0.3, T, a))
					local neck = foot + o * 1.6 + V(0, 7, 0)
					streak(at + o * (far + 9) + V(0, q.high or 62, 0), neck, V(0, -16, 0), V(0, -8, 0) - o * 2, 0.3, 2.6 * (1 - 0.5 * e), GLOW[KIND[s]], clear)
					streak(neck, foot, V(0, -2, 0), V(0, -2, 0), 2.6 * (1 - 0.5 * e), 0.1, GLOW[KIND[s]], clear)
					speck(KIND[s], CF(foot) * CFrame.Angles(a * 9, a * 7, s), 1.6, s % 3 + 1)
					ring(V(at.X, q.at.Y + 0.4, at.Z) + o * far, 2.6 + 2 * sin(a * 9 + s), 0.3, GLOW[KIND[s]], 0.3 + 0.5 * e)
				end
			end
			return true
		end
		local b = a - T
		local go = E.out(b / 0.26)
		local fade = F.span(0.45, 1, b)
		for s = 1, 6 do
			local w = (s - 1) / 6 * TAU
			local o = V(sin(w), 0, cos(w))
			local n = V(o.Z, 0, -o.X) * (R * 0.1 * (if s % 2 == 0 then 1 else -1))
			streak(q.at + V(0, 0.4, 0), q.at + o * (R * 1.7 * go) + V(0, 0.4, 0), n, n, 1.5, 0.2, F.mix(GLOW[KIND[s]], C3(1, 1, 1), 0.35), 0.04 + 0.96 * fade)
			-- (a light goes up out of each of them)
			local w2 = (s - 0.5) / 6 * TAU
			local p = q.at + V(sin(w2), 0, cos(w2)) * R * 0.75
			-- (thin at the foot and gone at the top: a light has no edge)
			local top = (q.high or 70) * E.out(b / 0.3)
			streak(p, p + V(0, top * 0.3, 0), V(0, 0, 0), V(0, 0, 0), 0.2, 4.5 * (1 - fade), GLOW[KIND[s]], 0.25 + 0.75 * fade)
			streak(p + V(0, top * 0.3, 0), p + V(0, top, 0), V(0, 0, 0), V(0, 0, 0), 4.5 * (1 - fade), 0.2, GLOW[KIND[s]], 0.25 + 0.75 * fade)
		end
		if not q.done then
			q.done = true
			X.play("crash", { at = q.at, R = R, k = 6, dim = 0.35 }) -- (six lights at once: whoever stands in them has to stay in sight)
		end
		return true
	end

	-- ═════ THE BUD ═════ (the wings themselves shut: ArchFx/Core)
	function A.bud(a: number, q: any): boolean
		local T = q.time
		if a > T then
			X.play("crash", { at = q.at, R = q.R * 0.62, k = 6 })
			X.play("beat", { at = q.at, R = q.R, dir = V(0, 0, 1) })
			X.pulse()
			return false
		end
		-- (everything loose is drawn in, and light stands in the gaps)
		local at = X.bodyAt()
		local k = clamp(a / T, 0, 1)
		for i = 1, many(60) do
			local b = (a * 1.6 + h(i, 121)) % 1
			local w = i * 2.4 + b * 2
			local r = 26 * (1 - b) ^ 1.4 + 2
			speck(KIND[i % 6 + 1], CF(at + V(cos(w) * r, 9 * hs(i, 122) * (1 - b), sin(w) * r)) * CFrame.Angles(a * 9 + i, i, 0), 1.3 * sin(b * pi), i % 3 + 1)
		end
		for i = 1, 3 do
			ring(at + V(0, -2.6 + 3 * i, 0), 13 * (1 - (a * 1.5 + i / 3) % 1) + 2, 0.3, GLOW[KIND[(i * 2 - 1) % 6 + 1]], 0.4 + 0.5 * (1 - k))
		end
		shine(at + V(0, 2, 0), rgb(255, 236, 196), 1 + 3 * k * k, 30)
		return true
	end
end
return Realm
