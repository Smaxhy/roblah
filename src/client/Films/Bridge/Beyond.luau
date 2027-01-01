--!native
--!optimize 2
--[[
	BEHIND THE TEAR (client/Films/Bridge): three quarters of a second in a tunnel between worlds. Its walls are pieces of
	them, bent round: a desert with the bones of something enormous, a forest under snow that hangs head down, a citadel
	that broke. Ruins and rocks come flying, and a few things of the bridge that were drawn in with him. Lightning lights it
	in beats; in its flashes stand three who live here, dark before the light. Then it all runs together to one point.
		local Y = Beyond.new(kit, X)      Y.at(t, T, k)
		Y.flash(t) -> 0..1                how bright the lightning is then (for whoever does the light)
		Beyond.light(t)                   the sky and the air it was made for (fields of kit:env)
	Everything is a function of the time. The mouth is at Plan.BEYOND, it runs along -Z and bends up and to the right. A
	channel of Beyond.FREE studs round the line he flies stays empty.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local Forms = require(script.Parent:WaitForChild("BeyondForms"))
local Spare = require(script.Parent:WaitForChild("BeyondSpare"))
local PlaceForms = require(script.Parent:WaitForChild("PlaceForms"))
local V, CF, A, C3, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, clamp, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.clamp, math.rad, math.exp
local h, hs, mix, E = F.h, F.hs, F.mix, F.ease
local T = Plan.T
local O = Plan.BEYOND
local WHITE = C3(1, 1, 1)

local Beyond: any = {}
Beyond.FROM, Beyond.TO, Beyond.FREE = T.inside, T.title + 0.02, 14
local WARMS = T.inside - 0.5 -- (its dust is there when the lens comes in)
-- the strokes: { when, how bright }
local BEATS = { { T.inside + 0.03, 0.55 }, { T.bolts, 1 }, { T.bolts + 0.05, 0.6 }, { 5.79, 0.9 }, { 5.9, 1 }, { 5.94, 0.55 }, { T.gather + 0.02, 0.9 }, { 6.11, 1 } }

local function flash(t: number): number
	local k = 0
	for _, b in BEATS do
		if t >= b[1] then
			k += b[2] * exp(-(t - b[1]) / 0.045)
		end
	end
	return min(1, k)
end
Beyond.flash = flash

function Beyond.light(t: number): any
	-- (the light stands behind the lens and over it, whatever the sky looks like: what faces us has its shape, and those who
	-- live there, dark by themselves, stand before the mist)
	local k = flash(t)
	local haze = mix(rgb(50, 74, 150), rgb(136, 162, 224), 0.55 * k)
	return {
		aim = true, sun = V(-0.42, 0.58, 0.7).Unit, sunColor = mix(rgb(194, 206, 255), rgb(232, 238, 255), k), sunPower = 2.5 + 1.3 * k, ambient = mix(rgb(148, 170, 238), rgb(222, 232, 255), k), ambientLow = rgb(132, 110, 190), ambientPower = 1.55 + 0.5 * k,
		top = rgb(12, 26, 80), horizon = haze, below = rgb(12, 20, 66), haze = haze, hazeDensity = 0.0019, clouds = 0, stars = 0, exposure = 0.12, saturation = 0.06, contrast = 0.08, bright = 0, tint = WHITE, bloom = 0.45, shadow = 60,
		air = { 0.46, 0, 2.2, 0 },
	}
end

-- ══ THE WAY ═════ d: how far ahead of the mouth
local BX, BY = 0.00017, 0.0001
local function axis(d: number): Vector3
	local e = max(0, d)
	return O + V(BX * e * e, BY * e * e, -d)
end
-- a place beside it: x to the right, y up (the way bends so little that its own right and up are nearly the world's)
local function beside(d: number, x: number, y: number): Vector3
	local e = max(0, d)
	return O + V(BX * e * e + x, BY * e * e + y, 2 * e * (BX * x + BY * y) - d)
end
local function along(d: number): CFrame
	local p = axis(d)
	local e = max(0, d)
	return CFrame.lookAt(p, p + V(2 * BX * e, 2 * BY * e, -1))
end
-- how far everything has come towards us
local function flow(t: number): number
	local u = t - T.inside
	return if u <= 0 then 270 * u else 270 * u + 330 * u * u
end

-- { shape, turned to (0 = under us, 90 = on the right, 180 = over us), where at the start, how it turns on }
-- (they leave a window for each of the three who live here: above at first, then on the left, then higher on the left)
local LANDS = {
	{ "beBones", -42, 92, 10 }, { "beHold", 82, 190, -8 }, { "beFrost", 12, 312, 10 },
	{ "beFrost", 152, 410, 10 }, { "beHold", -88, 520, 8 }, { "beBones", 104, 590, -10 }, { "beBones", 196, 690, 10 },
}

function Beyond.new(kit: any, X: any): any
	Forms.shapes(kit.Shapes)
	PlaceForms.shapes(kit.Shapes)
	local low = X.low
	local pile = X.pile
	local Y: any = { flash = flash }
	local function thing(name: string, n: number, mat: string, o: any?): any
		-- (only: where it can't be made BeyondSpare stands there)
		local d: any = { mesh = name, n = n, mat = mat, fixed = true, cast = false, only = true }
		for a, b in o or {} do
			d[a] = b
		end
		return pile(d)
	end
	local lands = { beBones = thing("beBones", if low then 1 else 3, "Sandstone"), beFrost = thing("beFrost", if low then 1 else 2, "SmoothPlastic"), beHold = thing("beHold", if low then 1 else 2, "Concrete") }
	local veil = thing("beVeil", 1, "Neon")
	local bolts = thing("beBolt", 4, "Neon", { color = rgb(226, 230, 255) })
	local DARK = rgb(20, 14, 36)
	local beasts = { beWhale = thing("beWhale", 1, "SmoothPlastic", { color = DARK }), beAntler = thing("beAntler", 1, "SmoothPlastic", { color = DARK }), beStrider = thing("beStrider", 1, "SmoothPlastic", { color = DARK }) }
	local eyes = pile({ mesh = "beStreak", n = 3, mat = "Neon", color = rgb(236, 226, 255), cast = false, fixed = true })
	local ruins = { thing("beShaft", if low then 5 else 11, "Limestone"), thing("beArch", if low then 2 else 5, "Limestone"), thing("rock1", if low then 7 else 26, "Slate", { color = rgb(168, 152, 190), only = false, like = "CornerWedge" }), thing("rock2", if low then 5 else 22, "Slate", { color = rgb(146, 132, 178), only = false, like = "Wedge" }), thing("brCarFar", 3, "SmoothPlastic"), thing("brLamp", 2, "SmoothPlastic", { color = rgb(255, 255, 255) }) }
	local streak = pile({ mesh = "beStreak", like = "plate", n = 44, mat = "Neon", color = rgb(190, 200, 255), clear = 0.35, cast = false })
	local KIND = { "beShaft", "beArch", false, false, "brCarFar", "brLamp" } :: { any }
	local spare = Spare.new(kit, {
		beBones = if low then 1 else 2, beFrost = if low then 1 else 2, beHold = if low then 1 else 2, beBolt = 4, beWhale = 1, beAntler = 1, beStrider = 1,
		beShaft = ruins[1].def.n, beArch = ruins[2].def.n, brCarFar = 3, brLamp = 2,
	})
	local GLOW = { emission = 0.8, fade = 0.5 } -- (soft all round: a light in the mist, no window)
	local back, core = { kit:beam(GLOW), kit:beam(GLOW) }, kit:beam(GLOW)
	-- (told where it bends though it is straight: so its picture lies evenly along it, and both its ends are soft)
	local function glow(b: any, mid: Vector3, half: number, wide: number, c: Color3, clear: number)
		local up = V(0, half, 0)
		b:set(mid - up, mid + up, up * 0.667, up * 0.667, wide, wide, c, clear)
	end
	local lamp = kit:light()
	local mist = kit:emitter({ tex = "smoke", at = along(190) * A(pi / 2, 0, 0), box = V(170, 30, 170), colors = { rgb(136, 164, 232), rgb(56, 84, 172) }, size = { { 0, 20 }, { 1, 46 } }, clear = { { 0, 1 }, { 0.3, 0.86 }, { 1, 1 } }, life = { 0.5, 0.8 }, speed = { 190, 300 }, spread = { 4, 4 }, spin = { -20, 20 }, rot = { 0, 360 }, emission = 0.25 })
	local motes = kit:emitter({ tex = "glow", at = along(170) * A(pi / 2, 0, 0), box = V(110, 20, 110), color = rgb(214, 222, 255), size = { { 0, 0.1 }, { 0.3, 0.8 }, { 1, 0.5 } }, clear = { { 0, 1 }, { 0.2, 0.1 }, { 1, 0.4 } }, life = { 0.35, 0.6 }, speed = { 280, 420 }, spread = { 3, 3 }, emission = 0.9 })
	mist.rate, motes.rate = 0, 0

	-- what comes flying: each on its own line round the middle; most of the large ones on the left and on the right
	local FLY = {}
	local id = 0
	for kind, p in ruins do
		for i = 1, p.def.n do
			id += 1
			local rock = kind == 3 or kind == 4
			local w = (i * 0.382 + kind * 0.21 + 0.1 * hs(id, 1)) * 2 * pi
			if not rock then
				w = (if i % 2 == 0 then 0 else pi) + 0.75 * hs(id, 1)
			end
			local size = if kind == 1 then 0.9 + 0.7 * h(id, 10) elseif kind == 2 then 0.9 + 0.5 * h(id, 10) elseif rock then 4 + 13 * h(id, 10) ^ 2 else 1
			local half = if kind == 1 then 9 * size elseif kind == 2 then 14 * size elseif rock then size * 0.6 elseif kind == 5 then 8 else 15
			FLY[id] = {
				p = p, kind = KIND[kind], w = w, r = Beyond.FREE + half + (if rock then 62 else 26) * h(id, 2) ^ 1.2, d = 40 + 540 * ((i - 0.5 + 0.4 * hs(id, 3)) / p.def.n), fast = 0.9 + 0.5 * h(id, 4),
				turn = A(h(id, 5) * 6, h(id, 6) * 6, h(id, 7) * 6), axis = F.hv(id + 3), spin = (0.8 + 2.2 * h(id, 8)) * (if h(id, 9) > 0.5 then 1 else -1), late = 0.35 * h(id, 11), size = size,
				color = if kind == 5 then ({ rgb(214, 104, 74), rgb(132, 168, 204), rgb(222, 196, 156) })[i] else p.def.color or WHITE,
			}
		end
	end

	local LINES = {}
	for i = 1, streak.def.n do
		local w, r = i * 2.39996, 15 + 72 * h(i, 71)
		LINES[i] = { x = cos(w) * r, y = sin(w) * r, d = h(i, 72) * 420, late = 0.35 + 0.6 * h(i, 73), long = 16 + 34 * h(i, 74) }
	end

	-- the three, each for as long as its flash lasts: { shape, from, to, place at the start, place at the end, size, turned, eyes }
	local SEEN = {
		{ "beWhale", 5.56, 5.76, V(66, 64, -170), V(-26, 54, -150), 150, A(0.16, 0.25, -0.1), { V(-0.4, 0.07, 0.055) } },
		{ "beAntler", 5.73, 5.94, V(-104, -26, -186), V(-86, -16, -164), 146, A(0.05, pi - 0.45, 0.04), { V(-0.022, 0.18, -0.2), V(0.022, 0.18, -0.2) } },
		{ "beStrider", 5.9, 6.14, V(-122, 20, -214), V(-96, 14, -190), 168, A(0, pi - 0.35, 0.06), {} },
	}
	local STROKES = {}
	for i, b in BEATS do
		for k = 1, 2 do
			local a = h(i, k + 1) * 2 * pi
			local c = along(95 + 190 * h(i, k + 4))
			local a2 = a + 2.1 + 0.7 * h(i, k)
			table.insert(STROKES, { t = b[1] + 0.008 * k, p = c * V(cos(a) * 92, sin(a) * 92, 0), q = c * V(cos(a2) * 90, sin(a2) * 90, -60 * hs(i, k + 7)), k = b[2], roll = h(i, k + 9) * 6 })
		end
	end

	-- (the colors of a kind: as they are, and as they are in a flash)
	local DIM, BRIGHT = {}, {}
	for i, q in FLY do
		DIM[i], BRIGHT[i] = F.times(q.color, 0.86), mix(q.color, WHITE, 0.45)
	end
	local on = false
	function Y.at(t: number, _clock: number?, _k: number?)
		if t < Beyond.FROM or t > Beyond.TO then
			if t >= WARMS and t < Beyond.FROM then
				on = true
				mist.rate, motes.rate = 46, 90
			elseif on then
				on = false
				spare.flush()
				mist.rate, motes.rate = 0, 0
				back[1]:off()
				back[2]:off()
				core:off()
				lamp:off()
			end
			return
		end
		on = true
		local bare = spare.wanted()
		local u0 = t - T.inside
		local s, f = flow(t), flash(t)
		-- it runs together: toward a place a little before him
		local g = E.into(F.span(T.gather, T.white, t))
		local goal = O + V(0.4, -0.4, -56 - 50 * max(0, t - T.gather))
		mist.rate, motes.rate = 46 * (1 - g), 90 * (1 - 0.5 * g)
		-- the walls
		local tone = mix(rgb(182, 174, 212), WHITE, max(f, g))
		for i, q in LANDS do
			if low and i > 3 then
				break
			end
			local d = q[3] - s
			if d > -150 then
				local squeeze = 1 - 0.42 * g * g
				local cf = along(d) * A(0, 0, rad(q[2] + q[4] * u0 * 3 + 50 * g * g))
				if g > 0 then
					cf = CF((goal - cf.Position) * 0.25 * g * g) * cf
				end
				lands[q[1]].add(cf, V(squeeze, squeeze, 1), tone)
				if bare and i < 7 then
					spare.put(q[1], cf, V(squeeze, squeeze, 1), tone)
				end
			end
		end
		veil.add(CF(axis(-70)) * CFrame.lookAt(V(0, 0, 0), axis(900) - axis(-70)) * A(0, 0, 0.9 * u0 + g), V(330 * (1 - 0.3 * g), 330 * (1 - 0.3 * g), 1150), mix(rgb(206, 200, 232), WHITE, max(0.7 * f, g)))
		-- what flies
		local pale = max(f, g)
		local swing, whirl = 0.35 * u0, u0 * (1 + 3 * g)
		for i, q in FLY do
			local d = q.d - s * q.fast
			if d < -30 then
				continue
			end
			local w = q.w + swing
			local p = beside(d, cos(w) * q.r, sin(w) * q.r)
			local size = q.size
			if g > 0 then
				local k = E.into(clamp((g - q.late * 0.5) / (1 - q.late * 0.5), 0, 1))
				p = p:Lerp(goal, k)
				size *= 1 - 0.85 * k
			end
			local cf, c = CF(p) * CFrame.fromAxisAngle(q.axis, q.spin * whirl) * q.turn, DIM[i]:Lerp(BRIGHT[i], pale)
			q.p.add(cf, size, c)
			if bare and q.kind then
				spare.put(q.kind, cf, size, c)
			end
		end
		-- lines of light: they show how fast it goes
		for _, q in LINES do
			local d = (q.d - s * 1.9) % 420 - 20
			local p = beside(d, q.x, q.y)
			local cf
			if g > 0 then
				p = p:Lerp(goal, g * q.late)
				cf = CFrame.lookAt(p, goal)
			else
				cf = CF(p) * A(2 * BY * max(0, d), -2 * BX * max(0, d), 0)
			end
			streak.add(cf, V(0.2, 0.2, q.long * (1 - 0.4 * g)), nil, 0.5 - 0.3 * pale + 0.5 * clamp((40 - d) / 60, 0, 0.6))
		end
		-- those who live here; the light stands behind them
		local n = 0
		for _, q in SEEN do
			local u = (t - q[2]) / (q[3] - q[2])
			if u > 0 and u < 1 then
				local p = O + q[4]:Lerp(q[5], u)
				local cf = CF(p) * q[7] * A(0.03 * sin(t * 9), 0, 0.03 * sin(t * 7))
				beasts[q[1]].add(cf, q[6])
				if bare then
					spare.put(q[1], cf, q[6], DARK)
				end
				for _, e in q[8] do
					eyes.add(cf * CF(e * q[6]), q[6] * 0.016)
				end
				local k = F.bump(0, 0.15, 0.75, 1, u) * (0.5 + 0.5 * f)
				if n < 2 and k > 0.03 then
					n += 1
					local mid = p + (p - O).Unit * 60 + V(0, 0.06 * q[6], 0)
					glow(back[n], mid, 1.05 * q[6], q[6] * 1.9, rgb(150, 156, 255), 1 - 0.9 * k)
				end
			end
		end
		for i = n + 1, 2 do
			back[i]:off()
		end
		-- (and a light a long way off, where it all runs to: he is never dark before the dark)
		local far = axis(430 - 240 * g)
		glow(core, far, 170, 300, mix(rgb(150, 140, 232), rgb(214, 220, 255), max(f, g)), 0.5 - 0.3 * max(f, g))
		-- lightning
		local best, where = 0, nil
		for _, q in STROKES do
			local u = t - q.t
			if u >= 0 and u < 0.085 then
				local d = q.q - q.p
				local L = d.Magnitude
				local up = d.Unit
				local side = up:Cross(V(0, 0, 1)).Unit
				local cf = CFrame.fromMatrix((q.p + q.q) / 2, side, up, side:Cross(up)) * A(0, q.roll, 0)
				bolts.add(cf, L, nil, (u / 0.085) ^ 2 * 0.9)
				if bare then
					spare.put("beBolt", cf, L, rgb(226, 230, 255))
				end
				if q.k > best then
					best, where = q.k, (q.p + q.q) / 2
				end
			end
		end
		if where and f > 0.05 then
			local from = O + V(0, 0, 2 - 62 * u0)
			lamp:set(from + (where - from).Unit * 30, rgb(206, 214, 255), 5 * f, 60)
		else
			lamp:off()
		end
		spare.flush()
	end
	return Y
end
return Beyond
