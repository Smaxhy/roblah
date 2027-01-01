--!native
--!optimize 2
--[[
	THE HAND THAT COMES THROUGH (film "bridge"): one hand with its arm, as wide as a street, and eyes in the dark behind it.
	Its shapes: Bridge/BeastForms. When and where: Bridge/Plan (T, HAND). It is a skeleton worked out anew for every moment:
	the palm is led along a line, each finger has three joints that bend one after the other, and a finger that has come
	down holds its place on the road while the palm above it goes on moving (its joints are worked out from there).
		local B = Beast.new(kit, X)       X: kit, low, n, pile; X.eye (where the lens is) if the eyes shall lie deep in the dark
		B.at(t, T)                        t: the picture's own time
		B.wrist(t) -> CFrame              +Y along the hand, -Z out of the palm's side (where the blade goes in)
		B.claws(t) -> { Vector3 x 4 }     the tips of its four claws (index .. little), B.thumb(t) the fifth
		B.hurt(t) -> 0..1                 how badly it is cut
		B.LAND                            when each of them strikes the road: { index, middle, ring, little, thumb }
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local Forms = require(script.Parent:WaitForChild("BeastForms"))
local Tear = require(script.Parent:WaitForChild("Tear"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt, atan2 = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt, math.atan2
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local T, C, H = Plan.T, Plan.C, Forms.HAND

local Beast = {}
local GF = CF(Plan.GATE.at) * A(0, Plan.GATE.yaw, 0)
Beast.LAND = { T.slam - 0.005, T.slam + 0.012, T.slam + 0.034, T.slam + 0.062, T.slam + 0.045 }

-- ═════ WHERE THE PALM IS ═════
-- the wrist leads; `way`: where the fingers point, `up`: where the back of the hand looks
local wristAt = F.at({
	{ 0.9, V(3, 46, -112) }, { T.burst - 0.02, V(3, 47, -104) }, -- (drawn back once more)
	{ 1.13, V(4, 56, -62), V(0, 40, 330) }, { 1.24, V(6, 60, -46), V(20, 0, 60) },
	{ T.slam, V(8, 60, -37.5), V(0, -280, 0) }, { 1.42, V(8, 51, -38.5), V(0, 0, 0) }, { T.crush, V(8, 52.5, -39) },
	{ 1.62, V(9, 54, -41) }, { 1.78, V(8, 53, -42) }, { T.push - 0.05, V(7, 48.5, -47) }, -- (it gathers itself)
	{ 2.07, V(9.5, 57, -32) }, { T.lift - 0.02, V(10, 56, -32) },
	{ 2.34, V(15.5, 38, -50) }, { T.sweep + 0.02, V(17, 35, -51.5) },
	{ 2.66, V(13, 26, -51), V(-50, -55, 0) }, { T.dodge, V(3.5, 20, -51), V(-56, -4, 0) }, { 3.02, V(-5, 22, -51), V(-38, 32, 0) }, { 3.16, V(-8, 26, -53) },
	{ 3.42, V(-1, 27, -53) }, { 3.7, V(4.6, 26, -47.5) }, { T.hit, Plan.HAND.wrist, V(0, -6, 2) },
	{ T.hit + 0.06, V(5, 26.5, -47.5) }, { T.blast, V(5.5, 33, -52) }, { T.thrown, V(5.2, 37, -58), V(-3, 30, -150) }, { 4.5, V(4.4, 40, -86), V(-8, 12, -210) }, { T.gone, V(3, 42, -134), V(0, 0, -220) },
})
local wayAt = F.at({
	{ 0.9, V(0, 0.05, 1) }, { T.burst, V(0, 0.1, 1) }, { 1.13, V(0.02, 0.62, 0.8) }, { 1.24, V(0.04, 0.42, 0.95) }, { T.slam, V(0.08, -0.9, 0.42) }, { 1.43, V(0.08, -0.88, 0.45) },
	{ T.crush, V(0.08, -0.88, 0.45) }, { 1.64, V(0.12, -0.9, 0.42) }, { T.push - 0.05, V(0.08, -0.8, 0.6) }, { 2.07, V(0.05, -0.97, 0.2) }, { T.lift - 0.02, V(0.08, -0.94, 0.28) },
	{ 2.34, V(0.62, -0.1, 0.8) }, { T.sweep + 0.02, V(0.78, 0, 0.66) },
	{ 2.66, V(0.52, -0.16, 0.86) }, { T.dodge, V(-0.08, -0.16, 1) }, { 3.02, V(-0.72, 0, 0.72) }, { 3.16, V(-0.85, 0.12, 0.55) },
	{ 3.42, V(-0.3, 0.72, 0.62) }, { 3.7, V(-0.02, 0.97, 0.3) }, { T.hit, V(0, 0.9, 0.5) },
	{ T.hit + 0.06, V(0.04, 0.97, 0.25) }, { T.blast, V(0.1, 0.9, 0.45) }, { T.thrown, V(0.1, 0.62, 0.8) }, { 4.48, V(0.06, 0.15, 1) }, { T.gone, V(0, 0.05, 1) },
})
local upAt = F.at({
	{ 0.9, V(0, 1, 0) }, { T.burst, V(0, 1, 0) }, { 1.13, V(0, 0.8, -0.6) }, { 1.24, V(0, 0.9, -0.3) }, { T.slam, V(0, 0.45, 0.9) }, { 2.1, V(0, 0.3, 0.95) }, { T.lift, V(0, 0.4, 0.9) },
	{ T.sweep, V(0.45, 0.85, -0.3) }, { 2.66, V(0.62, 0.78, -0.1) }, { T.dodge, V(0.62, 0.8, 0) }, { 3.02, V(0.55, 0.8, 0.3) },
	{ 3.42, V(0.1, 0.6, -0.75) }, { 3.7, V(0, 0.3, -0.95) }, { T.hit, V(0, 0.5, -0.86) }, { T.hit + 0.06, V(0.1, 0.25, -1) }, { T.blast, V(0.1, 0.4, -0.9) }, { T.thrown, V(0.12, 0.8, -0.6) }, { 4.48, V(0.1, 1, -0.1) },
})
-- its elbow, far in the dark: it follows, later and less
local elbowAt = F.at({
	{ 0.9, V(2, 44, -184) }, { T.burst, V(2, 44, -176) }, { 1.16, V(1, 46, -136) }, { 1.3, V(3, 58, -118) }, { 1.46, V(3, 60, -112) }, { T.push - 0.03, V(1, 57, -116) }, { 2.1, V(3, 60, -106) },
	{ 2.3, V(0, 48, -112) }, { 2.5, V(-10, 50, -110) }, { T.dodge, V(2, 54, -112) }, { 3.1, V(10, 46, -112) }, { 3.5, V(4, 42, -112) }, { T.hit, V(1, 36, -112) }, { T.blast, V(1, 40, -116) }, { T.thrown, V(2, 46, -124) }, { 4.5, V(2, 50, -152) }, { T.gone, V(2, 52, -206) },
})

-- ═════ ITS FINGERS ═════
-- how they are held while they are free: { time, first joint, the two after it, how far apart }
local held = {}
do
	local keys = {
		{ 0.9, 0.12, 0.3, -0.9 }, { T.burst, 0.1, 0.35, -0.9 }, { 1.13, -0.18, 0.5, 0.9 }, { 1.22, -0.5, 0.35, 1.9 }, { 1.31, -0.2, 0.75, 1.5 }, { 1.4, 0.3, 0.9, 1.1 }, { 1.7, 0.75, 1.15, 0.8 },
		{ T.lift, 0.55, 1.05, 0.9 }, { 2.34, 0.1, 0.75, 0.9 }, { T.sweep + 0.03, -0.3, 0.55, 1.6 }, { 2.66, 0.2, 0.72, 1.3 }, { T.dodge, 0.42, 0.82, 1.1 }, { 3.02, 0.75, 1.05, 0.7 }, { 3.16, 0.55, 0.95, 0.8 },
		{ 3.42, 0, 0.7, 1.2 }, { 3.7, -0.38, 0.72, 1.7 }, { T.hit, -0.1, 0.85, 1.6 }, { T.hit + 0.035, -0.6, 0.25, 2.2 }, { T.hit + 0.08, -0.5, 0.35, 2.1 }, { T.blast, 0.7, 1.3, 0.7 }, { T.thrown, 0.5, 1, 1.2 }, { 4.5, 0.1, 0.55, 1.8 }, { T.gone, 0.1, 0.45, 1 },
	}
	for n = 2, 4 do
		local k = {}
		for i, q in keys do
			k[i] = { q[1], q[n] }
		end
		held[n - 1] = F.at(k)
	end
end
local LATE = { 0, 0.012, 0.028, 0.045, 0.02 } -- (one after the other)
-- where each holds the road from when it lands: { time, place }; then the hand closes, and what it holds comes along
local G = Plan.HAND.grip
local hold = {
	F.at({ { T.slam, V(-2.5, -1.6, -9) }, { T.crush, V(-2.5, -1.6, -9) }, { 1.68, V(0, -2.4, -16) }, { T.push, V(0, -2.4, -16.5) }, { 2.12, V(0.2, -2.2, -13) }, { 2.3, V(1, 6, -15) } }),
	F.at({ { T.slam, V(6.4, -1.8, -6.5) }, { T.crush + 0.01, V(6.4, -1.8, -6.5) }, { 1.71, V(7, -2.6, -14) }, { T.push, V(7, -2.6, -14.5) }, { 2.12, V(7.4, -2.4, -11) }, { 2.3, V(9, 6, -13) } }),
	F.at({ { T.slam, V(16.4, -1.7, -8) }, { T.crush + 0.03, V(16.4, -1.7, -8) }, { 1.74, V(14.6, -2.5, -15) }, { T.push, V(14.4, -2.5, -15.5) }, { 2.12, V(15, -2.3, -13) }, { 2.3, V(19, 6, -15) } }),
	-- (the outermost lies on the railing, and takes it along)
	F.at({ { T.slam, V(34, 3, -15) }, { T.rail - 0.03, V(34, 2.6, -15.5) }, { T.rail + 0.12, V(23.5, 0.8, -20), V(-26, 0, -14) }, { T.push, V(22, -1.8, -20.5) }, { 2.12, V(22.6, -1.8, -18) }, { 2.3, V(28, 8, -18) } }),
}

local BONE = H.bones
local TIPY, TIPZ = H.claw + H.tip.Y, H.tip.Z
-- its last point seen from its first joint, if that one is straight: along it, and toward its back
local function reach(l1: number, l2: number, c: number, k3: number): (number, number)
	local a = c * (1 + k3)
	return l1 + l2 * cos(c) + TIPY * cos(a) + TIPZ * sin(a), -l2 * sin(c) - TIPY * sin(a) + TIPZ * cos(a)
end
local K3 = 0.62 -- (the last joint bends with the one before it)
local function bendFor(l1: number, l2: number, d: number, size: number): number
	d /= size
	local a, b = 0.02, 1.95
	for _ = 1, 13 do
		local c = (a + b) / 2
		local y, z = reach(l1, l2, c, K3)
		if y * y + z * z > d * d then
			a = c
		else
			b = c
		end
	end
	return (a + b) / 2
end

-- a whole pose. fingers[i] = { base, mid, last (CFrames at their joints), size, tip }, 5 = the thumb
local function pose(t: number): any
	local P: any = { fingers = {} }
	local w, way, up = wristAt(t), wayAt(t).Unit, upAt(t)
	-- it strains: a trembling that grows until it breaks loose
	local strain = F.bump(T.rail, T.push - 0.08, T.push + 0.02, T.push + 0.12, t) + 0.7 * F.bump(T.hit + 0.01, T.hit + 0.03, T.hit + 0.1, T.blast, t)
	if strain > 0 then
		w += V(sin(t * 83), sin(t * 71 + 1), sin(t * 97 + 2)) * 0.22 * strain
	end
	local hand = F.along(w, way, up) * CF(0, H.long / 2 + 3, 0)
	P.hand, P.wrist = hand, w
	-- the arm: straight from its elbow; the hand bends at the wrist, its back turned with it
	local e = elbowAt(t)
	local d = (w - e).Unit
	local axis = way:Cross(d)
	local ref = hand.ZVector
	if axis.Magnitude > 1e-4 then
		ref = CFrame.fromAxisAngle(axis.Unit, atan2(axis.Magnitude, way:Dot(d))):VectorToWorldSpace(ref)
	end
	P.arm = F.along(w, d, ref)
	P.joint = F.along(w, (way + d).Unit, (hand.ZVector + P.arm.ZVector).Unit)
	for i = 1, 5 do
		local thumb = i == 5
		local q: any = if thumb then H.thumb else H.fingers[i]
		local s = q.size
		local l1, l2 = if thumb then H.thumb.root else BONE[1], if thumb then BONE[1] * 0.94 else BONE[2]
		local u = t - LATE[i]
		local first, rest, apart = held[1](u), held[2](u), held[3](u)
		local knuckle = hand * CF(q.at)
		local free
		if thumb then
			free = knuckle * A(0, 0, -0.62 - 0.22 * apart) * A(0, 0.95, 0) * A(-0.1 - first * 0.45, 0, 0)
			rest *= 0.72
		else
			free = knuckle * A(0, 0, q.splay * (0.55 + 0.75 * apart)) * A(-first, 0, 0)
			rest *= 1 + 0.08 * (i - 2)
		end
		-- how much it is bound to its place on the road
		local on = if thumb then 0 else E.io((t - Beast.LAND[i] + 0.09) / 0.09) * (1 - E.io((t - T.lift + 0.03 - LATE[i]) / 0.12))
		local base = free
		if on > 0 then
			local at = hold[i](t)
			local to = at - knuckle.Position
			local far = to.Magnitude
			local c = bendFor(l1, l2, far, s)
			local y, z = reach(l1, l2, c, K3)
			local phi = -atan2(z, y)
			local e1 = to / far
			local back = (if thumb then free.ZVector else hand.ZVector + hand.YVector * 0.25)
			local e2 = (back - e1 * back:Dot(e1)).Unit
			local Y = e1 * cos(phi) + e2 * sin(phi)
			local Z = e2 * cos(phi) - e1 * sin(phi)
			local bound = CFrame.fromMatrix(knuckle.Position, Y:Cross(Z), Y, Z)
			base = free:Lerp(bound, on)
			rest += (c - rest) * on
		end
		local mid = base * CF(0, l1 * s, 0) * A(-rest, 0, 0)
		local last = mid * CF(0, l2 * s, 0) * A(-rest * K3, 0, 0)
		local claw = last * CF(0, H.claw * s, 0)
		P.fingers[i] = { base = base, mid = mid, last = last, claw = claw, size = s, tip = claw * (H.tip * s), on = on }
	end
	return P
end

function Beast.new(kit: any, X: any): any
	local low = X.low
	Forms.shapes(kit.Shapes, low)
	local pile = X.pile
	local B: any = { LAND = Beast.LAND }
	local HIDE, DARK = F.times(C.scale, 1.3), C.hide
	local function hide(mesh: string, n: number): any
		return pile({ mesh = mesh, n = n, mat = "Slate", color = HIDE, fixed = true })
	end
	local function lit(mesh: string, n: number): any
		return pile({ mesh = mesh .. "Lit", n = n, mat = "Neon", color = C.ember, fixed = true, cast = false })
	end
	local palm, palmLit = hide("bhPalm", 1), lit("bhPalm", 1)
	local root, wrist = hide("bhRoot", 1), hide("bhWrist", 1)
	local pro, proLit, mid, midLit, tail = hide("bhPro", 5), lit("bhPro", 5), hide("bhMid", 4), lit("bhMid", 4), hide("bhEnd", 5)
	local claw = pile({ mesh = "bhClaw", n = 5, mat = "Basalt", color = F.times(C.claw, 1.9), fixed = true, shine = 0.12 })
	local arm = { hide("bhArm1", 3), hide("bhArm2", 3) }
	local armLit = { lit("bhArm1", 3), lit("bhArm2", 3) }
	local cut = pile({ mesh = "bhCut", n = 1, mat = "Neon", color = C.ember, fixed = true, cast = false })
	local lips = hide("bhLips", 1)
	local cold, fill = kit:light(), kit:light()
	local plate = pile({ mesh = "bhPlate", n = if low then 12 else 34, mat = "Slate", color = HIDE, fixed = true })

	-- (asked for the same moment several times: worked out once)
	local kept: any, keptAt = nil, nil
	local function at(t: number): any
		if keptAt ~= t then
			kept, keptAt = pose(t), t
		end
		return kept
	end
	function B.pose(t: number): any
		return at(t)
	end
	function B.wrist(t: number): CFrame
		return at(t).joint
	end
	function B.claws(t: number): { Vector3 }
		local P = at(t)
		return { P.fingers[1].tip, P.fingers[2].tip, P.fingers[3].tip, P.fingers[4].tip }
	end
	function B.thumb(t: number): Vector3
		return at(t).fingers[5].tip
	end
	function B.hurt(t: number): number
		return E.out3((t - T.hit) / 0.03)
	end

	-- the plates it loses when it is struck: from the wrist first, then along the arm
	local LOST = {}
	for i = 1, plate.def.n do
		local late = h(i, 1) ^ 1.6 * 0.42
		local when = if i <= plate.def.n * 0.55 then T.hit + 0.012 + 0.03 * h(i, 2) else T.blast + late
		local P = pose(when)
		local a = 2 * pi * h(i, 3)
		local from = if i <= plate.def.n * 0.55 then P.joint * V(sin(a) * 12, hs(i, 4) * 5, -abs(cos(a)) * 9) else P.arm * V(sin(a) * 12, -8 - 22 * h(i, 5), cos(a) * 11)
		local out = (from - P.wrist).Unit
		LOST[i] = { t = when, p = from, v = out * (14 + 30 * h(i, 6)) + V(10 * hs(i, 7), 22 + 26 * h(i, 8), 16 + 34 * h(i, 9)), w = hv(i + 9), r = (4 + 9 * h(i, 10)) * (if h(i, 11) < 0.5 then -1 else 1), s = V(3.4, 4.2, 4.6) * (0.55 + 0.75 * h(i, 12) ^ 1.5) }
	end
	local DROP = 62
	for _, q in LOST do
		-- (when it comes to the road, and lies there)
		local a, b, c = -DROP / 2, q.v.Y, q.p.Y - 0.4
		q.land = (-b - sqrt(max(0, b * b - 4 * a * c))) / (2 * a)
	end
	local function plates(t: number)
		for _, q in LOST do
			local u = t - q.t
			if u <= 0 or t > T.dive + 0.1 then
				continue
			end
			local k = min(u, q.land)
			local p = q.p + q.v * k + V(0, -DROP / 2 * k * k, 0)
			local turn = CFrame.fromAxisAngle(q.w, q.r * k)
			if u > q.land then
				local s = min(u - q.land, 0.25)
				p += V(q.v.X, 0, q.v.Z) * s * (1 - s * 2) * 0.5
				turn = turn:Lerp(A(pi / 2 * (if h(k, 3) < 2 then 1 else 1), 0, q.r), E.out(s / 0.12))
			end
			plate.add(CF(p) * turn, q.s * E.out(u / 0.02))
		end
	end

	function B.at(t: number, _T: number?)
		if t < T.burst - 0.06 or t > T.gone + 0.05 then
			plates(t)
			cold:off()
			fill:off()
			return
		end
		local P = at(t)
		-- what the dark has taken again isn't there
		local function out(p: Vector3, half: number): boolean
			return GF:PointToObjectSpace(p).Z > -half
		end
		-- its cracks breathe; they flare up when it strikes and when it is struck, and go dim after the cut
		local flare = 0.55 * F.hit(t - T.slam, 0.12) + 0.45 * F.bump(1.8, T.push, T.push + 0.1, 2.3, t) + 0.35 * F.bump(3.4, 3.8, T.hit, T.hit + 0.1, t) + F.hit(t - T.hit, 0.1)
		local hurt = B.hurt(t)
		local function ember(i: number, much: number?): Color3
			local k = (0.5 + 0.2 * sin(t * 5.2 - i * 0.9) + 0.08 * sin(t * 13 + i * 2.1)) * (1 - 0.45 * hurt) * (much or 1) + flare * 0.5
			return F.mix(F.times(C.ember, clamp(k, 0.08, 1)), C.pale, clamp(k - 0.8, 0, 0.5))
		end
		-- the tear's cold light on its back, always behind and above it; a weak one from where we stand
		local from = P.hand.Position
		local there = F.io(T.burst - 0.02, 1.14, t) * (1 - F.io(T.thrown + 0.1, T.gone, t))
		cold:set(from + V(-9, 30, -6), F.mix(C.rim, C.pale, 0.2), (4.2 + 3 * flare) * there, 60)
		fill:set(from + V(-14, -6, 40), rgb(236, 210, 196), 1.5 * there, 60)
		if out(P.hand.Position, 12) then
			palm.add(P.hand, 1)
			palmLit.add(P.hand, 1, ember(0))
		end
		if out(P.wrist, 6) then
			wrist.add(P.joint, 1)
			if hurt > 0 then
				local wide = V(1, 0.1 + 0.9 * E.out3((t - T.hit) / 0.1), 1)
				local k = 1 - 0.4 * F.io(T.blast, T.gone, t)
				cut.add(P.joint, wide, F.mix(C.ember, C.pale, 0.75 * F.hit(t - T.hit, 0.25) + 0.15 * sin(t * 31) * k), 0)
				lips.add(P.joint, V(1, wide.Y, 1))
			end
		end
		for i, q in P.fingers do
			if out(q.base.Position, 6) then
				if i == 5 then
					root.add(q.base, q.size)
				else
					pro.add(q.base, q.size)
					proLit.add(q.base, q.size, ember(i))
				end
			end
			if out(q.mid.Position, 4) then
				if i == 5 then
					pro.add(q.mid, q.size * 0.94)
					proLit.add(q.mid, q.size * 0.94, ember(i))
				else
					mid.add(q.mid, q.size)
					midLit.add(q.mid, q.size, ember(i + 0.8))
				end
			end
			if out(q.last.Position, 3) then
				tail.add(q.last, q.size)
			end
			if out(q.claw.Position, 2) then
				claw.add(q.claw, q.size)
			end
		end
		for i = 1, 6 do
			local cf = P.arm * CF(0, -3.5 - i * 11.4, 0)
			if out(cf * V(0, H.band / 2, 0), 5) then
				local s = 0.78 + 0.08 * i
				local k = i % 2 + 1
				arm[k].add(cf, V(s, 1.02, s))
				armLit[k].add(cf, V(s, 1.02, s), ember(-i))
			end
		end
		plates(t)
	end
	local _ = { Tear, rgb, C3, exp, DARK, G }
	return B
end
return Beast
