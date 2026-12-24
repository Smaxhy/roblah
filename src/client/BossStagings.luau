--[[
	HOW A BOSS COMES IN (BitLeveling, client): one function for each idea. Each is told by the body
	and the room, is built with client/BossSet, runs 4 to 7 seconds, and ends with the boss up, its
	name on screen and the camera flying home. shared/Games/BitLeveling/BossEntrances says which boss
	comes in which way, and how long the fight waits for it.

	The shape of each: quiet and dark, one thing you notice, the thing it does, its full height, its
	name. A scene is written in its own seconds; Cinematics fits it to the time there is.
]]
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)

local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function ry(d: number): CFrame
	return A(0, rad(d), 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local S: { [string]: (any) -> () } = {}

-- the picture's own light over a scene: list = { { t, brightness, saturation, contrast, tint, vignette } }
local function grade(C: any, list: { any })
	local function at(t: number): any
		local a = list[1]
		for _, b in list do
			if t < b[1] then
				local k = clamp01((t - a[1]) / math.max(1e-3, b[1] - a[1]))
				return { bri = a[2] + (b[2] - a[2]) * k, sat = a[3] + (b[3] - a[3]) * k, con = a[4] + (b[4] - a[4]) * k, tint = a[5]:Lerp(b[5], k), vig = a[6] + (b[6] - a[6]) * k }
			end
			a = b
		end
		return { bri = a[2], sat = a[3], con = a[4], tint = a[5], vig = a[6] }
	end
	C.P.grade = function(t: number)
		return at(t / (C.P.scaled or 1))
	end
	C.P.vignette = function(t: number)
		return at(t / (C.P.scaled or 1)).vig
	end
end
-- limbs that say the same thing whatever the body has: arms down and in, or thrown wide
local function arms(right: CFrame, left: CFrame): { [string]: CFrame }
	return { ArmR = right, ArmL = left }
end
local function with(a: any, b: any): any
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end
-- steps, for a body the server hasn't moved: its legs swing while its place is carried
local function walk(C: any, t0: number, t1: number, steps: number, swing: number, pose: any?)
	local d = (t1 - t0) / steps
	for i = 1, steps do
		local s = if i % 2 == 0 then 1 else -1
		C:pose(t0 + (i - 1) * d, t0 + i * d, with(pose or {}, { LegR = rx(swing * s), LegL = rx(-swing * s), Torso = rx(-4) * rz(3 * s) }))
	end
	C:pose(t1, t1 + 0.25, pose or {})
end

-- ══ THE THRONE ═══════════════════════════════════════════════════════════════════════════
-- The candles go out two by two, toward him. He was sitting there the whole time. His hand closes
-- on the arm of the seat until it breaks; he gets up, and the throne doesn't outlast him.
S.throne = function(C)
	local H = C.H
	local seat, holder = C:spot("Throne")
	local sits = seat and holder and holder:GetAttribute("Seat") == true
	local way = C.front
	local base: Vector3 -- (the front edge of the seat, on its top)
	local own = {}
	if sits and (seat.Position - C.foot).Magnitude > H * 0.4 then
		base = seat.Position
	else
		-- (no seat in this room: one of its own, a step behind it)
		local back = C:room(C.foot + UP * H * 0.4, -way, H * 1.4)
		local off = math.clamp(back - H * 0.3, H * 0.2, H * 0.9)
		local at = C.foot - way * off
		local cf = CFrame.fromMatrix(at, way:Cross(UP), UP, -way)
		local dark, trim = rgb(40, 37, 48), rgb(132, 104, 58)
		local w = H * 0.46
		local top = H * 0.27
		table.insert(own, C:block(V(w * 2.1, H * 0.06, H * 0.7), cf * F(0, H * 0.03, H * 0.05), dark, M.Marble))
		table.insert(own, C:block(V(w, top, H * 0.34), cf * F(0, top / 2, H * 0.17), dark, M.Marble))
		table.insert(own, C:block(V(w * 1.05, H * 1.15, H * 0.09), cf * F(0, H * 0.575, H * 0.38), dark, M.Marble))
		for s = -1, 1, 2 do
			table.insert(own, C:block(V(H * 0.09, H * 0.15, H * 0.34), cf * F(s * w * 0.58, top + H * 0.07, H * 0.16), trim, M.Metal))
			table.insert(own, C:block(V(H * 0.09, H * 1.3, H * 0.1), cf * F(s * w * 0.58, H * 0.65, H * 0.39), trim, M.Metal))
			table.insert(own, C:block(V(H * 0.07, H * 0.2, H * 0.08), cf * F(s * w * 0.58, H * 1.38, H * 0.39) * rz(s * -8), trim, M.Metal, "WedgePart"))
		end
		base = at + UP * top + way * (H * 0.03)
	end
	-- seated: its hips on the seat, its legs out in front, its head down on its chest
	local hips = if C:joint("LegR") then 0.43 else 0.34
	local low = base - UP * (H * hips)
	local sit = C:stand(V(low.X, low.Y, low.Z) - way * (H * 0.05), way)
	local seated = { LegR = rx(78) * rz(4), LegL = rx(78) * rz(-4), Torso = rx(-9), Head = rx(-30), ArmR = rx(46) * rz(10), ArmL = rx(46) * rz(-10) }
	local wakes = with(seated, { Head = rx(4), Torso = rx(-3) })
	C:move(0, 0.01, sit)
	C:pose(0, 0.01, seated)
	C:still(0, 1.7)
	C:pose(1.55, 2.0, wakes, "out")
	C:pose(2.15, 2.35, with(wakes, { ArmR = rx(70) * rz(16) }), "out")
	C:pose(2.35, 2.45, with(wakes, { ArmR = rx(32) * rz(10) }), "in")
	-- up, leaning into it, then down the steps to where it fights
	C:pose(2.75, 3.2, { Torso = rx(-20), Head = rx(16), ArmR = rx(24) * rz(18), ArmL = rx(24) * rz(-18), LegR = rx(24), LegL = rx(24) }, "inOut")
	C:move(2.75, 3.3, C:stand(V(base.X, math.max(C.floor, base.Y - H * 0.27), base.Z) + way * (H * 0.16), way), "inOut")
	C:move(3.3, 4.25, CFrame.identity, "smooth")
	walk(C, 3.3, 4.2, 3, 20, { ArmR = rz(8), ArmL = rz(-8) })
	C:pose(4.45, 4.75, { ArmR = rx(74) * rz(14), Torso = rx(6) * ry(-10), Head = rx(-8), ArmL = rz(-20) }, "out")

	local function q(f: number, s: number, u: number): Vector3
		return V(base.X, C.floor, base.Z) + (way * f + C.side * s + UP * u) * H
	end
	-- 1. down the length of the room, low, small and far away
	C:shot(1.5, q(2.5, 0.3, 0.12), q(2.05, 0.24, 0.12), q(0, 0, 0.62), q(0, 0, 0.62), { ease = "smooth", fov = { 42, 38 } })
	-- 2. its face, from under it: the eyes; the hand
	C:shot(1.15, q(0.95, 0.42, 0.62), q(0.8, 0.34, 0.6), q(0.12, 0.02, 0.84), q(0.14, 0.05, 0.8), { ease = "out", fov = { 40, 36 }, roll = { -3, -1 } })
	-- 3. from the floor as it stands and comes down on you
	C:shot(1.55, C:out(1.15, 0.5, 0.07), C:out(1.0, 0.44, 0.09), q(0.1, 0, 0.7), C:p(0, 0, 0.72), { ease = "smooth", fov = { 62, 56 } })
	-- 4. all of it
	C:shot(0.95, C:out(0.98, 0.42, 0.13), C:out(0.88, 0.36, 0.15), C:p(0, 0, 0.74), C:p(0, 0, 0.73), { ease = "out", fov = { 54, 50 } })
	C:finish(4.3)

	-- the lights go from the door to the throne, then come back in its own colour
	local far = 1
	C.each = function(t: number)
		if t < 2 then
			local k = clamp01(t / 1.35)
			C:lights(function(e)
				far = math.max(far, e.far)
				return if e.far / far > 1.05 - k then 0.04 else 1
			end)
		elseif t < 2.9 then
			C:lights(0.04)
		else
			C:lights(0.04 + 0.96 * clamp01((t - 2.9) / 1.1))
		end
		C:eyes(if t < 1.62 then 0 elseif t < 1.72 then 1 elseif t < 1.8 then 0.2 else 1)
	end
	grade(C, { { 0, -0.02, -0.15, 0.12, rgb(214, 220, 255), 0.35 }, { 1.4, -0.07, -0.3, 0.2, rgb(196, 206, 255), 0.55 }, { 2.7, -0.05, -0.2, 0.2, rgb(206, 210, 255), 0.45 }, { 3.6, 0, 0, 0.12, WHITE, 0.2 } })
	C:at(0, function()
		C.key = C:lamp(q(0.5, 0.35, 1.5), rgb(190, 200, 255), H * 2.2, 1.1)
		C:sound("wind.night", base)
	end)
	for i = 1, 4 do
		C:at(0.15 + i * 0.28, function()
			C:sound("fire.sizzle", base)
		end)
	end
	C:at(1.62, function()
		C:sound("boss.growl", base)
	end)
	C:at(2.43, function()
		-- (the arm of the seat goes in its fist)
		local hand = C:where("ArmR")
		C:shards(hand - UP * (H * 0.06), 12, H * 0.06, rgb(150, 118, 66), M.Metal, way * 16 + UP * 12, H * 0.05)
		C:fx("sparks", hand, H * 0.3)
		C:sound("metal.clang", hand)
		C:shake(0.25)
	end)
	C:at(3.05, function()
		-- (and the rest of it when he stands)
		C:shards(base + UP * (H * 0.5) - way * (H * 0.3), 22, H * 0.15, rgb(52, 48, 62), M.Marble, UP * 14 + way * 10, H * 0.32)
		for i, b in own do
			if i > 1 and b then
				C:throw(b, V(C.rng:NextNumber(-6, 6), C.rng:NextNumber(2, 9), 0) - way * C.rng:NextNumber(2, 8), 2.2, 4)
			end
		end
		C:fx("dust", base, H * 0.6)
		C:sound("boss.debris", base)
		C:shake(0.4)
	end)
	for i = 1, 3 do
		C:at(3.3 + i * 0.3, function()
			C:shake(0.12 + i * 0.06)
			C:sound("heavy.hit", C.foot)
			C:fx("dust", C.foot, H * 0.3)
		end)
	end
	C:at(4.5, function()
		C:roar()
		C:fx("ring", C.foot, H * 1.2)
		C:fx("shafts", C:p(0, 0, 0.6), H * 0.9)
		C:fx("ground", C.foot, H * 0.5)
		C:shake(0.5)
	end)
end

-- ══ UNDER THE SNOW ═══════════════════════════════════════════════════════════════════════
-- A long drift in the middle of the floor with an axe standing in it. The drift breathes. You
-- have been looking at its back.
S.snow = function(C)
	local H, f = C.H, C.foot
	local ice = if C.info.theme == "ice" then rgb(196, 220, 240) else rgb(226, 233, 242)
	local mat = M.Snow
	-- lying on its face under it: bent over at the hip, sunk to its back
	local down = C:feet(V(0, -H * 0.42, H * 0.1), rx(-8))
	local curled = { Torso = rx(-66), Head = rx(-22), ArmR = rx(118) * rz(12), ArmL = rx(118) * rz(-12), LegR = rx(34), LegL = rx(-12), Body = rx(-10) }
	C:move(0, 0.01, down)
	C:pose(0, 0.01, curled)
	C:still(0, 1.9)
	-- the drift: soft heaps over it, wide at the foot
	local heaps = {}
	local n = if C.low then 7 else 13
	for i = 1, n do
		local u = (i - 0.5) / n
		local a = i * 2.4
		local r = math.sqrt(u) * 0.46
		local w = H * (0.62 - 0.3 * u)
		local p = f + C.front * (H * (0.12 + cos(a) * r * 1.25)) + C.side * (H * sin(a) * r)
		local b = C:block(V(w * 1.25, H * (0.62 - u * 0.46), w), F(p) * ry(i * 47), ice:Lerp(rgb(150, 178, 214), C.rng:NextNumber(0, 0.22)), mat)
		if b then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Parent = b
			table.insert(heaps, { b = b, cf = b.CFrame, size = b.Size, u = u })
		end
	end
	-- what the ones before you left standing in it
	local wood, steel = rgb(74, 56, 44), rgb(150, 160, 176)
	for i, o in { { 0.62, 0.3, 14, 1 }, { 0.5, -0.42, -20, 0.8 }, { -0.2, 0.55, 26, 0.9 } } do
		if i == 1 or not C.low then
			local g = f + C.front * (H * o[1]) + C.side * (H * o[2])
			local cf = F(g) * rz(o[3]) * rx(o[3] * 0.4)
			local L = 5.2 * o[4]
			C:block(V(0.22, L, 0.22), cf * F(0, L * 0.4, 0), wood, M.Wood)
			C:block(V(0.9, 0.16, 0.22), cf * F(0, L * 0.72, 0), steel, M.Metal)
			C:block(V(0.3, 1, 0.3), cf * F(0, L * 0.95, 0), wood, M.Leather)
		end
	end

	-- 1. over the drift to you, small, at the far end: it lifts, and sinks
	C:shot(1.45, C:p(-1.15, 0.42, 0.62), C:p(-1.0, 0.36, 0.6), C:p(0.7, 0, 0.2), C:p(0.8, 0, 0.22), { ease = "linear", fov = { 50, 48 } })
	-- 2. down in the snow in front of it: something opens in there
	C:shot(0.85, C:p(1.0, 0.16, 0.1), C:p(0.88, 0.13, 0.12), C:p(0.3, 0, 0.2), C:p(0.3, 0, 0.22), { ease = "smooth", fov = { 40, 34 } })
	-- 3. it gets up, and up
	C:shot(1.65, C:out(1.2, 0.46, 0.05), C:out(1.12, 0.42, 0.1), C:p(0.1, 0, 0.2), C:p(0, 0, 0.72), { ease = "inOut", fov = { 58, 64 }, roll = { 0, 2 } })
	-- 4. at its full height
	C:shot(1.05, C:out(1.02, -0.36, 0.2), C:out(0.94, -0.3, 0.22), C:p(0, 0, 0.72), C:p(0, 0, 0.74), { ease = "out", fov = { 54, 50 } })
	C:finish(4.1)

	C:pose(2.25, 2.75, with(curled, { ArmR = rx(96) * rz(26), ArmL = rx(96) * rz(-26), Torso = rx(-52), Head = rx(12) }), "inOut")
	C:move(2.3, 3.45, C:feet(V(0, 0, 0), rx(0)), "inOut")
	C:pose(2.75, 3.6, { Torso = rx(10), Head = rx(10), ArmR = rx(20) * rz(34), ArmL = rx(20) * rz(-34) }, "inOut")
	C:pose(3.6, 4.05, { Torso = rx(-12), Head = rx(-6), ArmR = rx(-8) * rz(16), ArmL = rx(-8) * rz(-16) }, "smooth")
	C:pose(4.05, 4.3, { Torso = rx(14), Head = rx(18), ArmR = rx(-18) * rz(46), ArmL = rx(-18) * rz(-46) }, "out")

	C.each = function(t: number)
		for _, h in heaps do
			if h.b.Parent then
				if t < 2.3 then
					-- (a breath, slow: up on its back, nothing at the edge)
					local lift = sin(clamp01(t / 1.45) * pi) * 0.09 * (1 - h.u)
					h.b.CFrame = h.cf * F(0, H * lift, 0)
					h.b.Size = h.size * (1 + lift * 0.4)
				else
					-- (it slides off its shoulders to both sides and settles low)
					local k = clamp01((t - 2.3 - h.u * 0.25) / 0.8)
					local out = h.cf.Position - f
					local side = if out.Magnitude > 0.1 then out.Unit else C.side
					h.b.CFrame = h.cf + side * (H * 0.55 * k) + UP * (H * 0.5 * sin(k * pi) * (1 - h.u) - H * 0.12 * k)
					h.b.Size = h.size * V(1 + 0.3 * k, 1 - 0.72 * k, 1 + 0.3 * k)
				end
			end
		end
		C:eyes(if t < 1.75 then 0 else clamp01((t - 1.75) / 0.12))
		C:lights(if t < 2.2 then 0.45 else 0.45 + 0.55 * clamp01((t - 2.4) / 0.8))
	end
	grade(C, { { 0, 0.02, -0.3, 0.05, rgb(210, 226, 255), 0.25 }, { 1.45, -0.04, -0.35, 0.12, rgb(190, 212, 250), 0.45 }, { 2.4, 0, -0.2, 0.15, rgb(212, 226, 255), 0.35 }, { 3.6, 0, -0.05, 0.12, rgb(236, 243, 255), 0.18 } })
	C:at(0, function()
		C.key = C:lamp(C:p(0.3, 0.7, 1.2), rgb(176, 208, 255), H * 2, 0.9)
		C:sound("wind.night", f)
	end)
	C:at(0.75, function()
		C:sound("boss.growl", f, { rank = C.info.rank, volume = 0.5 })
		C:fx("dust", C:p(0.75, 0, 0.15), H * 0.16)
	end)
	C:at(1.75, function()
		C:sound("frost.chill", f)
	end)
	C:at(2.3, function()
		C:sound("frost.cracks", f)
		C:sound("earth.rumble", f)
		C:shake(0.3)
		C:fx("ground", f, H * 0.7)
		C:shards(f + UP * (H * 0.3), 20, H * 0.13, ice, mat, UP * 26, H * 0.3, { wild = 16 })
	end)
	C:at(2.85, function()
		C:shards(C:p(0, 0, 0.75), 14, H * 0.09, ice, mat, UP * 4, H * 0.25, { wild = 9 })
		C:sound("boss.avalanche", f)
	end)
	C:at(3.45, function()
		C:shake(0.35)
		C:sound("heavy.hit", f)
		C:fx("ring", f, H * 1.1)
	end)
	C:at(4.1, function()
		C:roar()
		C:shake(0.55)
		C:fx("spikes", f, H * 0.95, "ice")
		C:fx("shafts", C:p(0, 0, 0.6), H * 0.9)
		C:shards(C:p(0, 0, 0.7), 10, H * 0.06, ice, mat, UP * 5, H * 0.3, { wild = 20 })
	end)
end

-- ══ THE CEILING ══════════════════════════════════════════════════════════════════════════
-- Something wet falls on the floor in front of you, and again. The lens goes up. The whole of the
-- roof is looking back, and lets go.
S.ceiling = function(C)
	local H, f = C.H, C.foot
	local spot, holder = C:spot("Ceiling")
	local high = if spot then spot.Position.Y - C.floor else C:room(f + UP * 2, UP, 90) + 2
	high = math.clamp(high, H * 1.5, H * 4.5)
	-- (where it falls: between you and its own place, so it lands in your face)
	local hang = high - H * 0.15
	local flip = rx(180)
	local up = C:feet(V(0, hang, 0), flip)
	local tucked = { WingR = rz(62), WingL = rz(-62), ArmR = rz(24), ArmL = rz(-24), Head = rx(-34), LegR = rx(10), LegL = rx(10), Torso = rx(-6) }
	C:move(0, 0.01, up)
	C:pose(0, 0.01, tucked)
	C:still(0, 1.9)
	C:pose(1.7, 2.2, with(tucked, { Head = rx(24), WingR = rz(40), WingL = rz(-40) }), "out")
	-- it lets go: over in the air, and down
	C:move(2.3, 2.68, C:feet(V(0, H * 0.02, 0), rx(20)), "in")
	C:pose(2.35, 2.66, { WingR = rz(-54), WingL = rz(54), ArmR = rz(80), ArmL = rz(-80), Head = rx(30), LegR = rx(40), LegL = rx(40) }, "out")
	C:pose(2.68, 2.8, { WingR = rz(30), WingL = rz(-30), ArmR = rx(56) * rz(30), ArmL = rx(56) * rz(-30), Torso = rx(-34), Body = rx(-26), Head = rx(-10), LegR = rx(30), LegL = rx(-16) }, "out")
	C:move(2.7, 2.78, C:feet(V(0, -H * 0.1, 0), rx(0)), "out")
	C:move(3.1, 3.7, CFrame.identity, "inOut")
	C:pose(3.1, 3.75, { WingR = rz(-64), WingL = rz(64), ArmR = rz(74), ArmL = rz(-74), Body = rx(20), Torso = rx(12), Head = rx(16) }, "inOut")
	C:pose(4.4, 4.8, {}, "smooth")

	-- 1. the floor in front of you: a drop, and one more
	local wet = C:p(0.55, 0.05, 0) + UP * 0.05
	C:shot(1.25, wet + C.front * 7 + C.side * 2.4 + UP * 1.5, wet + C.front * 6.2 + C.side * 2 + UP * 1.3, wet + UP * 0.6, wet + UP * 0.9, { ease = "linear", fov = { 42, 38 } })
	-- 2. from your own height, up
	local eye = C:out(1.0, 0.12, 0.2)
	local roof = f + UP * (hang - H * 0.55)
	C.P:shot(1.05, C.api.MOVES.whip(eye, C:p(0, 0, 0.3), roof, eye - C.front * 1.5), { ease = "inOut", fov = { 62, 44 }, collide = false })
	C.t += 1.05
	-- 3. it comes down: seen from the side of where it lands, low
	C:shot(0.85, C:out(1.15, 0.62, 0.1), C:out(1.12, 0.58, 0.1), C:p(0, 0, 0.62), C:p(0, 0, 0.34), { ease = "out", fov = { 70, 58 }, roll = { 4, 0 } })
	-- 4. it opens up over you
	C:shot(1.15, C:out(1.0, 0.1, 0.12), C:out(0.86, 0.06, 0.14), C:p(0, 0, 0.5), C:p(0, 0, 0.62), { ease = "out", fov = { 60, 56 } })
	C:finish(3.6)

	local goo = if C.info.family == "insect" or C.info.theme == "nest" or C.info.theme == "hive" then rgb(150, 190, 110) else rgb(70, 74, 84)
	local function drip(t: number, k: number)
		C:at(t, function()
			local d = C:block(V(0.22, 0.6, 0.22) * k, F(wet + UP * 9), goo, M.Glass, nil, 0.15)
			C:throw(d, V(0, -18, 0), 0, 1.2, 60)
		end)
		C:at(t + 0.24, function()
			C:sound("water.bubble", wet)
			C:fx("ring", wet, 1.6 * k)
			for i = 1, if C.low then 2 else 5 do
				local a = i * 1.26
				C:throw(C:block(V(0.14, 0.14, 0.14), F(wet + UP * 0.2), goo, M.Glass, nil, 0.1), V(cos(a) * 5, 8, sin(a) * 5), 0, 1, 50)
			end
		end)
	end
	drip(0.2, 1)
	drip(0.72, 1.4)
	local eyes = nil
	C.each = function(t: number)
		C:lights(if t < 2.2 then 0.3 else 0.3 + 0.7 * clamp01((t - 2.7) / 0.7))
		C:eyes(if t < 1.72 then 0 else clamp01((t - 1.72) / 0.1))
	end
	grade(C, { { 0, -0.03, -0.2, 0.12, rgb(214, 222, 240), 0.45 }, { 2.2, -0.06, -0.2, 0.2, rgb(204, 214, 240), 0.55 }, { 2.9, 0, 0, 0.14, WHITE, 0.25 } })
	C:at(0, function()
		C.key = C:lamp(wet + UP * 7 + C.side * 3, rgb(200, 212, 235), 24, 1)
	end)
	C:at(1.3, function()
		C:sound("earth.scrape", roof)
	end)
	C:at(1.72, function()
		C.top = C:lamp(roof - UP * (H * 0.5) + C.front * (H * 0.4), C.hue:Lerp(WHITE, 0.4), H * 2, 1.3)
		C:sound("boss.growl", roof)
		-- (the rest of the roof wakes with it: pairs of small eyes, all looking down)
		if not eyes then
			eyes = {}
			for i = 1, if C.low then 6 else 16 do
				local a = C.rng:NextNumber(0, 2 * pi)
				local r = H * C.rng:NextNumber(0.5, 1.5)
				local p = V(f.X + cos(a) * r, C.floor + high - C.rng:NextNumber(0.4, 3), f.Z + sin(a) * r)
				local cf = CFrame.lookAt(p, eye)
				for s = -1, 1, 2 do
					local e = C:block(V(0.32, 0.2, 0.1), cf * F(s * 0.34, 0, 0) * rz(s * -18), C.info.glow or C.hue, M.Neon)
					table.insert(eyes, e)
				end
			end
		end
	end)
	C:at(2.3, function()
		C:sound("heavy.whoosh", f)
		for _, e in eyes or {} do
			if e then
				e:Destroy()
			end
		end
		C:fx("smear", f + UP * hang, C:p(0, 0, 0.3))
	end)
	C:at(2.68, function()
		C:fx("blow", f, if C.info.rank >= 5 then 5 else 4, { R = math.min(22, H * 0.95), spikes = "stone", quiet = true, frame = { C.model } })
		C:sound("boss.crash", f)
		C:shake(0.75)
		C:shards(f + UP * hang, 10, H * 0.07, rgb(84, 82, 90), M.Slate, UP * -10, H * 0.7, { wild = 6 })
	end)
	C:at(3.55, function()
		C:roar(1.6)
		C:fx("ring", C:p(0, 0, 0.7), H * 1.0, { up = true })
		C:shake(0.5)
	end)
end

return S
