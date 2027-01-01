--!native
--!optimize 2
--[[
	THE SUCCESSOR (client/Films; the owner's text: docs/films/DUNGEON_BENEATH.txt, "Secret inheritance"). 14 seconds that one
	Hunter in ten thousand sees. It goes on from the last picture of the ending (Films/SystemEnd): he stands in the dark,
	what is left of THE SYSTEM hangs round him, and the core comes to him. White and dark violet light; rings that press
	together into one sign; his eyes; the pages he has always had fall to pieces and build themselves up again in another
	hand; three lines.

		Film.new(kit, o) -> film     film.at(t), film.length, film.beats
]]
local Films = script.Parent
local System = Films:WaitForChild("System")
local F = require(Films:WaitForChild("FilmMath"))
local Hunter = require(Films:WaitForChild("Hunter"))
local Actor = require(Films:WaitForChild("Actor"))
local Stage = require(System:WaitForChild("Stage"))
local Remains = require(System:WaitForChild("Remains"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, floor, clamp, exp, tan, rad = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.floor, math.clamp, math.exp, math.tan, math.rad
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local Film: any = { LENGTH = 14 }
Film.beats = {
	{ 0.05, "start" }, { 0.7, "comes" }, { 2.6, "enters" }, { 3.0, "light" }, { 3.9, "rings" }, { 5.4, "press" }, { 6.3, "symbol" }, { 7.35, "eyes" }, { 8.5, "breaks" }, { 9.3, "anew" },
	{ 10.7, "found" }, { 11.4, "given" }, { 12.1, "answers" }, { 13.3, "rest" },
}
local IN, PRESS, SIGN, EYES, BREAK, ANEW = 2.6, 5.4, 6.3, 7.35, 8.5, 9.15
local VIO, DEEP = rgb(150, 110, 255), rgb(86, 48, 170) -- (an heir's own colors, as light: Hunter/Authority)

-- ── the body ──
local function like(base: any, more: any): any
	local q = table.clone(base)
	for k, x in more do
		q[k] = x
	end
	return q
end
local STAND = { rx = 1, ty = -4, ll = 5, rl = -5, lo = 4, ro = 4, la = 4, ls = 8, ra = 6, rs = 10, hx = 6, hy = 2 }
local ARCH = { rx = 24, ty = 6, la = -26, ls = 58, ra = -30, rs = 62, ll = -8, rl = -26, lo = 7, ro = 9, hx = 34, hy = 4 }
local HANGS = { rx = 14, ty = -4, la = -14, ls = 74, ra = -10, rs = 78, ll = 6, rl = -20, lo = 6, ro = 8, hx = 20, hy = -4 }
local FOLD = { rx = -22, ty = 0, la = 74, ls = 12, lc = 46, ra = 70, rs = 10, rc = 46, ll = 62, rl = 38, lo = 3, ro = 4, hx = -30 }
local KING = { rx = 3, ty = 0, ll = 5, rl = -6, lo = 6, ro = 7, la = -4, ls = 15, ra = -4, rs = 16, hx = 2 }
local POSES = {
	{ 0, STAND }, { 0.8, like(STAND, { hx = 10 }) },
	-- (it comes at him; he lifts a hand against it, and it goes through)
	{ 1.5, like(STAND, { rx = 6, ty = 14, la = 62, ls = 4, lc = 6, ra = 14, rs = 18, hx = 8, hy = -6, rl = -16 }) }, { 2.1, like(STAND, { rx = 9, ty = 18, la = 84, ls = 2, lc = 20, ra = 10, rs = 24, hx = -4, hy = -10, rl = -20 }) }, { 2.5, like(STAND, { rx = 6, ty = 12, la = 70, ls = 8, lc = 22, ra = 12, rs = 24, hx = -16, hy = -6, rl = -20 }) },
	{ 2.72, ARCH }, { 2.9, like(ARCH, { rx = 30, hx = 42 }) }, { 3.9, HANGS }, { 5.0, like(HANGS, { rx = 10, ls = 82, rs = 84, hx = 12 }) }, { 5.5, like(HANGS, { rx = 4, hx = 0 }) }, { 6.2, FOLD }, { 6.3, FOLD },
	{ 6.44, { rx = 16, la = -20, ls = 70, ra = -22, rs = 74, ll = -4, rl = -22, lo = 9, ro = 10, hx = 26 } }, { 6.9, { rx = 6, la = 4, ls = 34, ra = 4, rs = 36, ll = 8, rl = -10, lo = 6, ro = 7, hx = -16 } }, { 7.3, { rx = 0, la = 2, ls = 18, ra = 2, rs = 18, ll = 4, rl = -6, lo = 5, ro = 6, hx = -12 } },
	{ 7.6, like(KING, { hx = 3 }) }, { 8.5, like(KING, { hx = 2 }) }, { 8.9, like(KING, { hy = 20, hx = 4 }) }, { 9.5, like(KING, { hy = -16, hx = 6, ra = 26, rs = 20 }) },
	-- (he lifts his open hand, and it is still; it closes)
	{ 10.3, like(KING, { ra = 52, rs = 14, hx = -4, hy = -8 }) }, { 11.6, like(KING, { ra = 62, rs = 12, hx = -2, hy = -4 }) }, { 12.1, like(KING, { ra = 50, rs = 18, hx = 4 }) }, { 12.7, KING }, { 14, like(KING, { hx = 3 }) },
}
local place = F.at({
	{ 0, V(0, 3, 3) }, { 2.58, V(0, 3, 3) }, { 2.75, V(0, 3.5, 3.5), V(0, 4, 1) }, { 3.9, V(0, 5.4, 3.3) }, { 5.4, V(0, 5.8, 3) }, { 6.28, V(0, 5.5, 3) }, { 6.45, V(0, 5.9, 3) }, { 7.35, V(0, 3.4, 3) }, { 7.9, V(0, 3, 3) }, { 14, V(0, 3, 3) },
})

-- ── the camera: from behind him, where the ending left it, round to his face; told from him ──
local SHOTS, CUTS = Stage.shots({
	{ from = 0, near = true,
		at = { { 0, V(6, 2.4, 12) }, { 0.7, V(7.4, 2.4, 10) }, { 1.6, V(11.5, 1.8, 0) }, { 2.6, V(7.2, 0.8, -8.4) }, { 3.9, V(4.4, -1.4, -11.5) }, { 5.0, V(0.4, -1.0, -13.4) }, { 6.3, V(-0.8, 0.2, -11.4) }, { 6.98, V(-0.6, 0.6, -10.6) } },
		to = { { 0, V(0, 2.2, -7) }, { 0.7, V(0, 1.6, -5) }, { 1.6, V(0, 0.8, -1.6) }, { 2.6, V(0, 0.4, 0) }, { 3.9, V(0, 0.6, 0) }, { 5.0, V(0, 0.4, 0) }, { 6.98, V(0, 0.3, 0) } },
		fov = { { 0, 60 }, { 1.6, 56 }, { 2.6, 52 }, { 2.8, 60 }, { 3.9, 60 }, { 5.4, 58 }, { 6.25, 50 }, { 6.4, 62 }, { 6.98, 56 } },
		lean = { { 0, 0 }, { 2.6, 0 }, { 3.4, -0.07 }, { 5.0, 0.03 }, { 6.98, 0 } } },
	{ from = 6.98, near = true, -- his face
		at = { { 6.98, V(1.7, 1.2, -5.6) }, { 8.08, V(1.1, 1.5, -4.7) } },
		to = { { 6.98, V(0, 1.1, 0) }, { 8.08, V(0, 1.42, 0) } },
		fov = { { 6.98, 42 }, { 8.08, 38 } } },
	{ from = 8.08, near = true, -- what he has always had, on both sides of him; then from lower and farther, what there is now
		at = { { 8.08, V(0, 1.5, -13) }, { 8.5, V(0, 1.4, -12.8) }, { 10.2, V(0, 0.9, -13.6) }, { 11.6, V(1.3, -1.0, -14) }, { 13.3, V(1.9, -1.9, -13.6) }, { 14, V(1.9, -1.9, -13.7) } },
		to = { { 8.08, V(0, 1.1, 0) }, { 10.2, V(0, 1.6, 0) }, { 11.6, V(0, 2.8, 0) }, { 13.3, V(0, 3.5, 0) }, { 14, V(0, 3.5, 0) } },
		fov = { { 8.08, 56 }, { 10.2, 56 }, { 11.6, 60 }, { 13.3, 62 }, { 14, 62 } } },
})
Film.SHOTS = SHOTS
local SHAKES = { { IN, 0.9, 0.2 }, { 3.0, 0.25, 0.9 }, { 5.5, 0.2, 0.9 }, { SIGN, 1.2, 0.22 }, { BREAK, 0.25, 0.4 }, { 11.4, 0.22, 0.3 }, { 12.1, 0.3, 0.35 } }

local LOOK = {
	alone = { ambient = rgb(150, 152, 196), ambientLow = rgb(96, 84, 134), ambientPower = 1.25, sun = V(0.5, 0.5, 0.5), sunColor = rgb(206, 212, 250), sunPower = 2.6, haze = rgb(22, 21, 36), fogNear = 40, fogFar = 420, exposure = 0.24 },
	full = { ambient = rgb(168, 160, 214), ambientLow = rgb(116, 92, 166), ambientPower = 1.55, sun = V(0.25, 0.55, -0.7), sunColor = rgb(222, 220, 255), sunPower = 3.2, haze = rgb(42, 32, 70), fogNear = 40, fogFar = 480, exposure = 0.28 },
	heir = { ambient = rgb(160, 154, 208), ambientLow = rgb(106, 86, 156), ambientPower = 1.55, sun = V(0.3, 0.6, -0.7), sunColor = rgb(226, 224, 255), sunPower = 3.4, haze = rgb(38, 30, 64), fogNear = 50, fogFar = 520, exposure = 0.28 },
}
local WHEN: { any } = { { 0, "alone" }, { 2.4, "alone" }, { 3.1, "full" }, { 6.3, "full" }, { 7.0, "heir" }, { 14, "heir" } }

function Film.new(kit: any, o: any): any
	local X = Stage.new(kit, o)
	local hunter_: any = nil -- (his limbs, as they are now)
	local low, pile = X.low, X.pile
	X.P, X.eye = V(0, 3, 3), V(6, 5.4, 15)

	-- ═════ WHAT IS LEFT OF IT ═════ it swings round him, away from where we look from, and there it stays
	local sys = Actor.new(kit, "the_system", { tall = 32 })
	sys:line({ { 0, sys.pose("offer", 3, { look = 0 }) }, { 14, sys.pose("offer", 3, { look = 0 }) } })
	local remains = Remains.new(sys)
	local function one(): number
		return 1
	end
	local HOME = CF(0, 0, -20) * A(0, pi, 0)
	local function left(t: number)
		local r = sys.r
		r:form("broken")
		r:lit(0.25 + 0.3 * F.bump(IN, 3.2, 5.4, 6.3, t) + 0.5 * F.hit(t - SIGN, 0.5) + 0.35 * E.io(F.span(11.9, 12.8, t)))
		r:tint(rgb(44, 34, 74), 0.3 * E.io(F.span(IN, 4, t)) + 0.35 * E.io(F.span(9.6, 11, t)))
		sys:at(t, HOME, { look = nil })
		local blown = E.out3(F.span(IN, IN + 0.8, t)) * 4 + 9 * E.out3(F.span(SIGN, SIGN + 0.9, t)) + 8 * E.io(F.span(9.4, 11.4, t))
		remains(t, one, 2.6 + t, { turn = pi * E.io(F.span(0.5, 3.0, t)), out = blown, sink = -2 * E.io(F.span(8, 11, t)) })
	end

	-- ═════ DUST ═════
	local swarm = pile({ mesh = "swarm2", n = if low then 14 else 26, mat = "Basalt", color = rgb(176, 174, 206), cast = false, fixed = true })
	local glints = pile({ mesh = "swarm2", n = 10, mat = "Neon", color = VIO, cast = false, fixed = true })
	local function dust(t: number)
		-- (it is drawn in as the rings close, and thrown out again with the sign)
		local pull = 1 - 0.45 * E.into(F.span(PRESS, SIGN, t)) * (1 - E.out3(F.span(SIGN, SIGN + 0.7, t)))
		for i = 1, if low then 14 else 26 do
			local a = i * 2.39996
			local far = (26 + 46 * h(i, 1)) * pull
			local p = V(sin(a) * far, -6 + 40 * h(i, 2) * pull, cos(a) * far + 3)
			if (p - X.eye).Magnitude > 30 then
				swarm.add(CF(p) * A(0.05 * t * hs(i, 3), 0.08 * t * hs(i, 4) + i, 0.04 * t), 34, nil, 0.25)
			end
		end
		local k = F.bump(IN, 3.4, 9, 14, t)
		for i = 1, 8 do
			local a = i * 2.39996 + t * 0.12
			local far = (17 + 9 * h(i, 5)) * pull
			if k > 0.02 and (X.P + V(sin(a) * far, 0, cos(a) * far) - X.eye).Magnitude > 15 then
				glints.add(CF(X.P + V(sin(a) * far, 3 * hs(i, 6), cos(a) * far)) * A(0, t * 0.3 + i, 0), 20, if i % 3 == 0 then X.PALE else nil, 1 - 0.7 * k)
			end
		end
	end

	-- ═════ THE CORE ═════
	local gem = pile({ mesh = "coreGem", n = 2, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local cage = pile({ mesh = "coreCage", n = 3, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local streak = kit:beam({ emission = 1, fade = 0.5 })
	local needle = pile({ mesh = "shardLine", n = if low then 34 else 60, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local chest = V(0, 3.4, 2.4)
	local function core(t: number)
		if t >= IN + 0.02 then
			streak:off()
			X.core = nil
			return
		end
		-- (slow at first, as if it looked at him; then it has made up its mind)
		local k = F.span(0.7, IN, t) ^ 2.6
		local from = V(0, 4.9 + 0.15 * sin((t + 10) * 1.7), -4.6)
		local p = from:Lerp(chest, k) + V(0.9, 0.5, 0) * sin(k * pi) * 0.6
		X.core = p
		local s = 0.62 * (1 - 0.35 * k)
		gem.add(CF(p) * A(0.3, t * (1.4 + 5 * k), 0), s)
		cage.add(CF(p) * A(0.2, -t * 0.9, 0.3), s * 1.5, nil, 0.1)
		cage.add(CF(p) * A(1.3, t * 0.6, 0.9), s * 2.3, VIO, 0.45)
		local right, up = X.cam.RightVector, X.cam.UpVector
		streak:set(p - right * 5, p + right * 5, V(0, 0, 0), V(0, 0, 0), 0.22, 0.22, X.WHITE, 0.55)
		for i = 1, 12 do
			local a = i / 12 * 2 * pi + t * 0.25 * (if i % 2 == 0 then 1 else -0.6)
			local d = right * cos(a) + up * sin(a)
			local len = 1.1 + 1.6 * h(i, 3) + 0.5 * sin(t * 6 + i * 2)
			needle.add(CFrame.lookAt(p + d * (0.9 + len / 2), p + d * (1.9 + len)), V(0.09, 0.03, len), nil, 0.35)
		end
		-- (what it draws behind it)
		for i = 1, 14 do
			local b = F.span(0.7, IN, t - 0.03 * i) ^ 2.6
			if k > 0.02 then
				local q = from:Lerp(chest, b) + V(0.9, 0.5, 0) * sin(b * pi) * 0.6 + hv(i) * 0.25
				needle.add(CFrame.lookAt(q, p + V(0, 0, 0.01)), V(0.12, 0.05, 0.9) * (1 - i / 16), if i % 2 == 0 then VIO else nil, 0.2 + 0.05 * i)
			end
		end
	end

	-- ═════ WHITE AND DARK VIOLET ═════ out of his chest, round his body, up and away
	local hair = pile({ shape = "block", n = if low then 70 else 130, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	local function stroke(a: Vector3, b: Vector3, w: number, c: Color3, clear: number)
		local d = b - a
		if d.Magnitude > 1e-3 and clear < 0.98 then
			hair.add(F.along((a + b) / 2, d, V(0.2, 0.3, 1)), V(w, d.Magnitude, w), c, clear)
		end
	end
	local bands = {}
	for i = 1, if low then 6 else 10 do
		bands[i] = kit:beam({ emission = if i % 3 == 0 then 1 else 0.55, fade = 0.3 })
	end
	local function power(t: number): number
		return F.bump(IN, IN + 0.25, PRESS + 0.3, SIGN, t) + 0.9 * F.bump(SIGN, SIGN + 0.05, SIGN + 0.25, 6.92, t) + 0.34 * E.io(F.span(10.6, 11.6, t))
	end
	local function energy(t: number)
		local k = power(t)
		local body = X.root
		local heart = body * V(0, 0.45, -0.55)
		X.heart = heart
		-- ribbons that wind up round him, one in three white, the others so dark a violet that they are nearly shadow
		for i, b in bands do
			if k > 0.03 then
				local a = i * 2.4 + t * (1.5 + 0.5 * h(i, 1)) * (if i % 4 == 0 then -1 else 1)
				local r = 1.9 + 2.3 * h(i, 2) + 0.3 * sin(t * 2 + i)
				local y0 = -3.4 + 1.6 * h(i, 3)
				local y1 = y0 + 4.5 + 3.5 * h(i, 4)
				local turn = 2.1 + h(i, 5)
				local p0, p1 = V(sin(a) * r, y0, cos(a) * r), V(sin(a + turn) * r * 0.9, y1, cos(a + turn) * r * 0.9)
				local d0, d1 = V(cos(a), 0.5, -sin(a)) * r * 1.5, V(cos(a + turn), 0.5, -sin(a + turn)) * r * 1.5
				local white = i % 3 == 0
				b:set(X.P + p0, X.P + p1, d0, d1, if white then 0.1 else 0.5, if white then 0.05 else 0.9, if white then X.WHITE else F.mix(DEEP, VIO, h(i, 6) * 0.6), 1 - (if white then 0.85 else 0.55) * min(1, k))
			else
				b:off()
			end
		end
		-- rays from where it went in
		local ray = 0.75 * F.bump(IN, IN + 0.1, PRESS, SIGN - 0.1, t) * (0.7 + 0.3 * sin(t * 11) * sin(t * 7)) + 1.2 * F.hit(t - IN, 0.25) + 1.3 * F.hit(t - SIGN, 0.16)
		if ray > 0.04 and t > IN then
			local right, up = X.cam.RightVector, X.cam.UpVector
			for i = 1, if low then 18 else 34 do
				local a = i * 2.39996 + t * 0.3 * (if i % 2 == 0 then 1 else -0.7)
				local d = (right * cos(a) + up * sin(a)).Unit
				local len = (1.2 + 5.5 * h(i, 7) ^ 2) * min(1.8, ray)
				needle.add(CFrame.lookAt(heart + d * (1.1 + len / 2), heart + d * (1.6 + len)), V(0.11 - 0.05 * h(i, 8), 0.03, len), if i % 3 == 0 then VIO else nil, 0.45 + 0.4 * h(i, 9))
			end
		end
		-- small ragged lightning over his body and off it
		if k > 0.5 and hunter_ then
			local L = hunter_
			local from = { L.torso, L.left, L.right, L.leftLeg, L.rightLeg, L.head }
			for i = 1, if low then 5 else 9 do
				local tick = floor(t * 14 + h(i, 10) * 3)
				if h(i, tick) < 0.55 then
					local limb = from[i % #from + 1]
					local p = limb * V(0.5 * hs(i, tick), 0.9 * hs(i, tick + 1), -0.52)
					local way = (p - heart + hv(i + tick)).Unit
					for s = 1, 4 do
						local q = p + way * (0.45 + 0.5 * h(s, tick + i)) + hv(tick + i * 5 + s) * 0.38
						stroke(p, q, 0.055 - 0.008 * s, if i % 2 == 0 then X.WHITE else VIO, 0.1 + 0.15 * s)
						p = q
					end
				end
			end
		end
		-- splinters of light that rise off him
		for i = 1, if low then 16 else 34 do
			local life = 0.9 + 0.8 * h(i, 11)
			local ph = (t / life + h(i, 12)) % 1
			if k > 0.05 then
				local a = h(i, 13) * 2 * pi + ph * 1.4
				local r = 0.9 + 1.5 * h(i, 14) + ph * 1.3
				local p = X.P + V(sin(a) * r, -2.8 + 7.5 * ph, cos(a) * r)
				stroke(p, p + V(0.06 * sin(i), 0.35 + 0.6 * h(i, 15), 0), 0.05, if i % 3 == 0 then X.PALE else VIO, 1 - min(1, k) * 0.9 * sin(ph * pi))
			end
		end
	end

	-- ═════ THE RINGS ═════ clear as glass, each its own way round him; then all of them become one sign
	local function wires(mesh: string, n: number): any
		return pile({ mesh = mesh, n = n, mat = "Neon", color = X.PALE, cast = false, fixed = true })
	end
	local line, fine, marks, six = wires("lineRing", 12), wires("lineRingFine", 12), wires("lineMarks", 4), wires("lineHex", 4)
	local sign = pile({ mesh = "heirSign", n = 4, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local RINGS = { { 2.7, 0.35, 0.1, 1.3 }, { 3.5, -0.7, 0.5, -1.0 }, { 4.3, 1.25, -0.3, 0.8 }, { 5.2, 0.2, 1.2, -0.66 }, { 6.2, -1.1, -0.8, 0.5 } }
	local function rings(t: number)
		-- (the ones that weighed him are still there, and go as it enters)
		local old = 1 - E.io(F.span(IN - 0.3, IN + 0.1, t))
		if old > 0.02 then
			local P = X.P
			line.add(CF(P + V(0, 2.9 * cos((t + 3.8) * 2.2), 0)) * A(pi / 2, 0, 0), 2.3, nil, 1 - 0.7 * old)
			marks.add(CF(P) * A(0, t * 0.5 + 5, 0) * A(0.12, 0, t * 0.35 + 3.5), 4.4, nil, 1 - 0.55 * old)
			marks.add(CF(P) * A(0, -t * 0.4 - 2.7, 0) * A(-0.1, 0, -t * 0.3 - 3), 5.8, VIO, 1 - 0.35 * old)
		end
		-- (the floor he stands on: only circles)
		local stands = if t < 4 then 1 - 0.7 * F.span(IN, 3.4, t) else E.io(F.span(7.3, 8.2, t))
		if stands > 0.02 then
			six.add(CF(0, 0.04, 3) * A(pi / 2, 0, t * 0.3), 3.4 + 1.2 * E.out3(F.span(7.8, 8.4, t)), if t > 7 then VIO else nil, 1 - (if t > 7 then 0.3 else 0.6) * stands)
			fine.add(CF(0, 0.03, 3) * A(pi / 2, 0, 0), 4.6, nil, 1 - 0.5 * stands)
			fine.add(CF(0, 0.02, 3) * A(pi / 2, 0, 0), 7.4, VIO, 1 - 0.4 * stands)
		end
		if t > 3.8 and t < SIGN + 0.05 then
			local face = CF(X.P + V(0, 0.4, -1.9)) -- (the sign stands before his chest, and looks at us)
			for i, q in RINGS do
				local come = E.out3(F.span(3.75 + 0.14 * i, 4.35 + 0.14 * i, t))
				if come > 0 then
					-- (pressed: first they slow, tremble, then all at once, the widest last)
					local k = E.into(F.span(PRESS + 0.05 * i, SIGN - 0.03 * (5 - i), t))
					local R = q[1] * (0.3 + 0.7 * come)
					local shake = 0.1 * F.bump(PRESS - 0.2, PRESS, SIGN - 0.1, SIGN, t) * hs(floor(t * 30), i)
					local turning = CF(X.P + V(0, 0.2, 0)) * A(q[2] + 0.25 * sin(t * 0.8 + i), t * q[4] + i, q[3]) * A(shake, 0, shake)
					local cf = turning:Lerp(face * A(0, 0, i * 1.2), k)
					R = R + (0.5 - R) * k
					local c = if i % 2 == 0 then VIO else X.PALE
					local clear = 1 - come * (0.75 + 0.25 * k)
					X.ring(cf * A(pi / 2, 0, 0), R, 0.34 + 0.05 * i, F.mix(c, X.WHITE, 0.4 * k), 0.35 - 0.2 * k, 0.55 * come)
					line.add(cf * CF(0, 0, 0.16), R, c, clear)
					fine.add(cf * CF(0, 0, -0.16), R * 1.03, c, clear)
					if i == 3 then
						marks.add(cf, R * 1.02, c, clear)
					end
				end
			end
		end
		if t > SIGN - 0.04 then
			-- the sign: it stands there, then goes into him, and stays on his chest as a small light; at the end over him, great
			local pop = 1 + 0.7 * F.hit(t - SIGN, 0.09)
			local k = E.io5(F.span(6.72, 7.1, t))
			local size = (4.4 * (1 - k) + 0.8 * k) * pop
			local at = CF(X.P + V(0, 0.4, -1.9)):Lerp(X.root * CF(0, 0.42, -0.56), k)
			sign.add(at, size, F.mix(X.WHITE, VIO, 0.5 * k), 0.25 * k + 0.4 * E.io(F.span(8.4, 9.6, t)))
			if k < 0.9 then
				sign.add(at * CF(0, 0, 0.1), size * (1.12 + 0.9 * F.span(SIGN, 7, t)), VIO, 0.35 + 0.65 * F.span(SIGN, 6.95, t))
			end
			local u = t - SIGN
			if u > 0 and u < 0.9 then
				for i = 0, 2 do
					local w = u - 0.07 * i
					if w > 0 then
						X.ring(CF(X.P + V(0, 0.4, -1.5)) * A(pi / 2 + 0.1 * i, 0, 0), 3 + 30 * E.out3(w / 0.9), 0.3 + 0.35 * w, if i == 1 then VIO else X.PALE, clamp(w / 0.8, 0, 1), 0.55)
					end
				end
			end
		end
	end

	-- ═════ HIS EYES ═════
	local eye = pile({ shape = "ball", n = 4, mat = "Neon", color = X.WHITE, cast = false, fixed = true })
	local glare = { kit:beam({ emission = 1, fade = 0.5 }), kit:beam({ emission = 1, fade = 0.5 }) }
	local function eyes(t: number)
		local k = E.out3(F.span(EYES, EYES + 0.16, t)) * (1 - 0.75 * E.io(F.span(8.2, 9.2, t))) + 0.2 * E.io(F.span(11.9, 12.4, t))
		X.eyes, X.seeing = hunter_ and hunter_.head, F.bump(EYES, EYES + 0.08, 8.0, 8.6, t) + 0.12 * E.io(F.span(11.9, 12.4, t))
		if k <= 0.02 or not hunter_ then
			glare[1]:off()
			glare[2]:off()
			return
		end
		local head = hunter_.head
		local flash = F.hit(t - EYES, 0.3)
		for i, s in { -1, 1 } do
			local cf = head * CF(s * 0.2, 0.07, -0.6)
			-- (opening: a slit, then wide; round it a little of the violet)
			eye.add(cf, V(0.17, 0.3 * (0.25 + 0.75 * k), 0.1), nil, 0.1 + 0.6 * (1 - k))
			eye.add(cf * CF(s * 0.02, 0.01, 0.02), V(0.25, 0.38 * (0.25 + 0.75 * k), 0.08), VIO, 1 - 0.5 * k)
			local p, right = cf.Position, head.RightVector
			glare[i]:set(p - right * (0.4 + 1.6 * flash), p + right * (0.4 + 1.6 * flash), V(0, 0, 0), V(0, 0, 0), 0.06, 0.06, rgb(206, 196, 255), 1 - 0.8 * min(1, 0.3 * k + flash))
		end
	end

	-- ═════ HIS PAGES ═════ what he has known all along stands on both sides of him, goes to pieces, and builds itself up in
	-- another hand: small panes, each of them one piece of a page
	local W = X.Words
	local NX, NY = 5, 6
	local pane = pile({ shape = "block", n = 2 * NX * NY, mat = "Glass", color = rgb(120, 136, 176), clear = 0.72, cast = false, fixed = true })
	local PAGE = { { -5.9, 0.9, 4.2, 5.2 }, { 5.9, 0.9, 4.2, 5.2 } } -- { to the picture's right, up, wide, high }
	local function spot(x: number, y: number, z: number): Vector3
		-- (the picture's right is his left: we look him in the face)
		return V(-x, 3 + y, 3 + z)
	end
	local LEAN = 0.26 -- (how far the new page leans out, studs a stud)
	local BLUE, NIGHT = rgb(112, 132, 180), rgb(64, 40, 118)
	local function pages(t: number)
		if t < 8.0 then
			return
		end
		local come = E.out3(F.span(8.08, 8.4, t))
		local done = E.io(F.span(ANEW + 0.5, ANEW + 1.0, t))
		local goes = E.io(F.span(10.5, 10.85, t)) -- (the three lines are all there is to read then)
		for s, q in PAGE do
			local side = if s == 1 then -1 else 1
			for iy = 0, NY - 1 do
				for ix = 0, NX - 1 do
					local id = s * 100 + iy * 10 + ix
					local fx, fy = (ix + 0.5) / NX - 0.5, 0.5 - (iy + 0.5) / NY
					local home = spot(q[1] + fx * q[3], q[2] + fy * q[4], 1.2)
					-- (the new one: every row moved on from the one below, like feathers, and leaning in toward him)
					local up = fy * q[4] * 1.14
					local new = spot(q[1] + side * (LEAN * up + 0.25) + fx * q[3] * 1.3, q[2] + 0.35 + up, 1.2 - 0.25 * abs(fx) * 2)
					local t0 = BREAK + 0.5 * h(id, 1) + 0.1 * iy / NY
					local t1 = ANEW + 0.45 * h(id, 2)
					local k = F.span(t0, t1, t)
					local e = E.io(k)
					local wide = sin(pi * k)
					local out = (hv(id) + V(-side * 0.2, 0.3, -0.35)).Unit
					-- (round him on the way: they pass before and behind him)
					local p = home:Lerp(new, e) + out * (2.6 + 2.2 * h(id, 3)) * wide
					local turn = CFrame.fromAxisAngle(hv(id + 7), (2 + 4 * h(id, 4)) * pi * (if k <= 0 or k >= 1 then 0 else E.io(k)))
					if k >= 1 then
						turn = CFrame.identity
					end
					local lean = A(0, 0, -side * 0.0 * e)
					local gone = max(1 - come, goes)
					local flash = F.hit(t - t1, 0.14) * (if t > t1 then 1 else 0)
					pane.add(CF(p) * turn * lean, V(q[3] / NX * (1 + 0.2 * e), q[4] / NY * (1 - 0.16 * e), 0.06), F.mix(F.mix(BLUE, NIGHT, e), X.WHITE, 0.6 * flash + 0.25 * F.hit(t - t0, 0.1) * (if t > t0 then 1 else 0)), 1 - (1 - gone) * (0.3 + 0.16 * e + 0.3 * flash))
				end
			end
			-- its frame: four straight lines before; after, an open one: two slanted strokes, a line over it, the sign at its head
			local c0 = 1 - 0.85 * come * (1 - F.span(BREAK + 0.1, BREAK + 0.35, t))
			local x0, x1, y0, y1 = q[1] - q[3] / 2 - 0.12, q[1] + q[3] / 2 + 0.12, q[2] - q[4] / 2 - 0.12, q[2] + q[4] / 2 + 0.12
			local jit = 0.5 * F.span(BREAK, BREAK + 0.35, t)
			local function j(n: number): Vector3
				return hv(n + s * 10 + floor(t * 24)) * jit
			end
			stroke(spot(x0, y0, 1.1) + j(1), spot(x1, y0, 1.1) + j(2), 0.05, rgb(170, 188, 226), c0)
			stroke(spot(x0, y1, 1.1) + j(3), spot(x1, y1, 1.1) + j(4), 0.05, rgb(170, 188, 226), c0)
			stroke(spot(x0, y0, 1.1) + j(5), spot(x0, y1, 1.1) + j(6), 0.05, rgb(170, 188, 226), c0)
			stroke(spot(x1, y0, 1.1) + j(7), spot(x1, y1, 1.1) + j(8), 0.05, rgb(170, 188, 226), c0)
			if done > 0 and goes < 1 then
				local c1 = 1 - 0.9 * done * (1 - goes)
				local high = q[4] * 0.64
				local mid, half = q[2] + 0.35, q[3] * 0.72
				local function edge(s1: number, y: number): Vector3
					return spot(q[1] + side * (LEAN * y + 0.25) + side * s1 * half, mid + y, 1.0)
				end
				stroke(edge(1, -high), edge(1, high * (2 * done - 1)), 0.07, VIO, c1)
				stroke(edge(-1, -high), edge(-1, high * (1.1 * done - 1)), 0.05, X.PALE, c1)
				stroke(edge(1, high), edge(1 - 2.3 * done, high), 0.05, X.PALE, c1)
				local slant, top = side * (LEAN * high + 0.25 - 0.2), mid + high
				sign.add(CF(spot(q[1] + slant, top + 0.75, 1.0)), 1.15 * done, if s == 1 then nil else VIO, c1)
			end
		end
	end

	-- ═════ WHAT STANDS BEHIND HIM THEN ═════ rings of old stone come out of the dark, bow after bow, and lock
	local CROWN = { { 8, 0.24, { 1, 2, 1, 2 } }, { 13.5, -0.15, { 3, 1, 3 } }, { 21, 0.1, { 3, 2, 3, 1 } } }
	local function crown(t: number)
		local n = 0
		for i, q in CROWN do
			local sum = 0
			for _, b in q[3] do
				sum += X.BOWS[b]
			end
			local free = (2 * pi - sum) / #q[3]
			local a = 0
			local turning = q[2] * max(0, t - 9.6) + i
			for k, b in q[3] do
				n += 1
				a += X.BOWS[b] / 2 + free / 2
				local lands = 10.6 + 0.16 * n
				local u = F.span(lands - 1.25, lands, t)
				if u > 0 then
					local e = E.io(u)
					local snap = 1 + 0.05 * F.hit(t - lands, 0.1)
					local mid = CF(0, 6.4, 11 + 3 * i) * A(0.08 * sin(t * 0.3 + i), 0.06 * sin(t * 0.24 + 2 * i), 0) * A(0, 0, turning + a)
					local away = V(cos(turning + a), sin(turning + a), 0) * 26 * (1 - e) + V(0, 0, 34 * (1 - e))
					local cf = CF(away) * mid * CF(q[1], 0, 0) * CFrame.fromAxisAngle(hv(n), 1.6 * (1 - e) ^ 1.5) * CF(-q[1], 0, 0)
					local lit = 0.12 * e + 0.75 * F.hit(t - lands, 0.25) * (if t > lands then 1 else 0) + 0.45 * E.io(F.span(12.0, 12.8, t))
					X.bow(b, cf, V(q[1] * snap, q[1] * snap, q[1] * 0.5), F.mix(rgb(120, 116, 150), rgb(206, 200, 236), e), min(1, lit), nil, F.mix(VIO, X.WHITE, 0.25))
				end
				a += X.BOWS[b] / 2 + free / 2
			end
		end
		-- (and the sign, great and thin, in the middle of them)
		local k = E.io(F.span(12.0, 12.9, t))
		if k > 0 then
			sign.add(CF(-2.9, 8.2, 24), 23 * (1.15 - 0.15 * k), F.mix(VIO, X.PALE, 0.15), 1 - 0.55 * k)
		end
	end

	-- ── the Hunter: his weapon is on his back ──
	local hunter = Hunter.new(kit, POSES, { draw = 99 })
	X.hunter = hunter
	local function body(t: number)
		local p = place(t)
		local k = power(t)
		local more: any = { rz = 0.8 * sin((t + 10) * 0.9), la = 2 * sin((t + 10) * 1.1), ra = 2 * sin(t * 1.2) }
		if t > IN and t < SIGN then
			-- (it goes through all of him)
			more.rx, more.ls, more.rs = 1.6 * k * sin(t * 31), 3 * k * sin(t * 27), 3 * k * sin(t * 29 + 1)
		end
		X.P, X.root = p, CF(p)
		hunter_ = hunter.at(X.root, t, more)
		X.root = hunter_.torso
	end

	-- ── the light ──
	local key, rim, lamp = kit:light(), kit:light(), kit:light()
	local small, chestGlow, far, flash = X.glow(5.4, rgb(206, 212, 255)), X.glow(5.5, rgb(214, 206, 255), 0.8), X.glow(13, rgb(96, 58, 190), 0.55), X.glow(13, rgb(214, 204, 255), 0.8)
	local nearer = X.glow(2.3, rgb(206, 212, 255))
	local sees = { X.glow(1.15, rgb(220, 212, 255)), X.glow(1.15, rgb(220, 212, 255)) }
	local function light(t: number)
		local s = X.light(LOOK, WHEN, t)
		local hit = (F.hit(t - IN, 0.12) + 0.9 * F.hit(t - SIGN, 0.09))
		local k = power(t)
		s.exposure += 0.34 * hit + 0.15 * F.hit(t - EYES, 0.12)
		s.saturation = 0.06
		s.contrast = 0.04
		s.bright = 0.05 * hit
		s.bloom = 0.5 + 0.15 * hit - 0.12 * k
		s.focus = X.P
		s.shadow = 60
		kit:env(s)
		local full = E.io(F.span(IN, 3.4, t))
		X.dome.add(CF(X.eye), V(960, 960, 960), F.mix(rgb(20, 18, 32), rgb(40, 29, 68), full * (1 - 0.15 * F.span(7, 9, t))))
		X.haze(t, 0.07 + 0.07 * full)
		local P = X.P
		local toCam = (X.eye - P) * V(1, 0, 1)
		toCam = if toCam.Magnitude > 0.1 then toCam.Unit else V(0, 0, -1)
		local across = V(toCam.Z, 0, -toCam.X)
		key:set(P + toCam * 6 + across * 3 + V(0, 5, 0), rgb(226, 228, 255), 0.75 - 0.4 * F.span(6.9, 7.0, t), 24)
		rim:set(P - toCam * 5 + across * 2.5 + V(0, 4, 0), rgb(160, 126, 255), 1.0 + 0.6 * full, 18)
		small(X.core, F.bump(-1, 0, 0.9, 1.7, t), 0.8)
		nearer(X.core, F.bump(1.0, 1.7, IN, IN + 0.1, t), 0.5)
		chestGlow(X.heart, F.bump(IN - 0.05, IN + 0.1, SIGN, 7.0, t) * min(1, k + 0.3), 0.7)
		far(P + V(0, 0.5, 0), 0.9 * F.bump(IN, IN + 0.3, PRESS + 0.3, 6.95, t), -1.5)
		flash(P + V(0, 0.4, 0), F.bump(IN - 0.02, IN + 0.04, IN + 0.14, IN + 0.3, t) + 0.8 * F.bump(SIGN - 0.12, SIGN - 0.03, SIGN + 0.02, SIGN + 0.06, t), 2)
		for i, s in { -1, 1 } do
			sees[i](if X.eyes then (X.eyes * CF(s * 0.2, 0.07, -0.66)).Position else nil, 1.2 * (X.seeing or 0), 0.15)
		end
		if X.core then
			lamp:set(X.core, rgb(214, 220, 255), 0.9, 22)
		else
			lamp:set(P + toCam * 2.6 + V(0, 0.6, 0), F.mix(X.WHITE, VIO, 0.35), (0.16 * k + 1.1 * hit) * (if t > 6.5 then 0 else 1), 26)
		end
	end

	-- ── what is written ──
	local facts = kit.facts or {}
	local STATS = { "strength", "agility", "intelligence", "vitality", "willpower", "luck" }
	local was, now = {}, {}
	for i, name in STATS do
		local v = floor(tonumber(facts[name]) or (60 + 340 * h(i, 77)))
		was[i] = { text = (if name == "willpower" then "Mana" else string.upper(string.sub(name, 1, 1)) .. string.sub(name, 2)) .. "   " .. v, from = 8.05, kind = "stat" }
		now[i] = { text = (if name == "willpower" then "MANA" else string.upper(name)) .. "   " .. v, from = 9.42 + 0.04 * i, kind = "stat" }
	end
	local menu, menu2 = {}, {}
	for i, w in { "Status", "Skills", "Bag", "Quests", "Guild" } do
		menu[i] = { text = w, from = 8.05, kind = "stat" }
	end
	for i, w in { "AUTHORITY", "TRIALS", "ABILITIES", "MISSIONS", "NO LIMIT SET" } do
		menu2[i] = { text = w, from = 9.42 + 0.04 * i, kind = "stat" }
	end
	local heir = { { text = W.HEIR[1], from = 10.7, kind = "line" }, { text = W.HEIR[2], from = 11.4, kind = "line" }, { text = W.HEIR[3], from = 12.1, kind = "head" } }
	-- (where a place of the picture is on the screen, as shares of it)
	local function seen(p: Vector3): (number, number)
		local q = X.cam:PointToObjectSpace(p)
		local size = kit:screen()
		local y = tan(rad(X.shot.fov(X.t) / 2)) * max(0.1, -q.Z)
		return 0.5 + q.X / (y * size.X / size.Y) / 2, 0.5 - q.Y / y / 2
	end
	local function page(t: number)
		local list = {}
		if t > 8.05 and t < 11 then
			for s, q in PAGE do
				if t < 9.1 then
					local x, y = seen(spot(q[1], q[2], 1.1))
					table.insert(list, { lines = if s == 1 then was else menu, t = t, leaves = BREAK + 0.42, x = x, y = y, look = "old", plain = true, whole = true, rot = 1.1 * F.span(BREAK - 0.05, BREAK + 0.4, t) })
				else
					local x, y = seen(spot(q[1] + (if s == 1 then -0.25 else 0.25), q[2] + 0.35, 1.0))
					table.insert(list, { lines = if s == 1 then now else menu2, t = t, leaves = 10.5, x = x, y = y, look = "heir", plain = true })
				end
			end
		end
		if t > 10.65 then
			table.insert(list, { lines = heir, t = t, leaves = 16, x = 0.5, y = 0.2, look = "heir", rot = 0.5 * F.hit(t - 12.1, 0.06) })
		end
		kit:panel(list, if t > 10.65 then 2.2 else nil)
	end

	local film: any = { length = Film.LENGTH, beats = Film.beats, cuts = CUTS, X = X }
	function film.at(t: number)
		X.t = t
		body(t)
		X.shoot(SHOTS, SHAKES, t, { from = function(shot: any): Vector3?
			return if shot.near then (if t < 8.08 then X.P else V(0, 3, 3)) else nil
		end })
		left(t)
		dust(t)
		core(t)
		energy(t)
		rings(t)
		eyes(t)
		pages(t)
		crown(t)
		light(t)
		page(t)
		X.was = t
		X.flush()
	end
	function film.trial(): number
		local clock = os.clock()
		film.at(5.2)
		film.at(9.2)
		local cost = (os.clock() - clock) / 2
		X.was = 0
		film.at(0)
		return cost
	end
	return film
end
return Film
