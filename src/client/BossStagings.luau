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
local IDENT = CFrame.identity

local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
-- (a piece that is meant to be solid says what it is: tests/block_census)
local function called(name: string, b: any): any
	if b then
		b.Name = name
	end
	return b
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
		local top = H * 0.27
		own = C:throne(cf, H * 0.46, top, { gem = C.info.glow })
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
		C.key = C:lamp(q(0.6, 0.4, 1.3), rgb(190, 200, 255), H * 2.2, 2)
		-- (its own colour down the far edge of it)
		C:lamp(q(-0.1, -0.7, 0.8), C.info.glow or C.hue, H * 1.2, 2.4)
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
		-- (its steps stay; the seat, the back, the arms and the posts each go their own way)
		for i, b in own do
			if i > 1 then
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
	-- the drift: soft heaps over it, wide and low, and lumps of it all round its foot
	local heaps = {}
	local n = if C.low then 7 else 13
	for i = 1, n do
		local u = (i - 0.5) / n
		local a = i * 2.4
		local r = math.sqrt(u) * 0.46
		local w = H * (0.62 - 0.3 * u)
		local p = f + C.front * (H * (0.12 + cos(a) * r * 1.25)) + C.side * (H * sin(a) * r)
		local b = called("Snow", C:round(V(w * 1.62, H * (0.6 - u * 0.46), w * 1.24), F(p) * ry(i * 47) * rz(C.rng:NextNumber(-7, 7)), ice:Lerp(rgb(150, 178, 214), C.rng:NextNumber(0, 0.22)), mat))
		if b then
			table.insert(heaps, { b = b, cf = b.CFrame, size = b.Size, u = u })
		end
	end
	for i = 1, if C.low then 5 else 16 do
		local a = i * 2.4 + 0.7
		local r, w = H * C.rng:NextNumber(0.62, 0.82), H * C.rng:NextNumber(0.08, 0.2)
		called("Snow", C:round(V(w * 1.7, w * 0.7, w * 1.2), F(f + C.front * (H * 0.12 + cos(a) * r * 1.1) + C.side * (sin(a) * r)) * ry(i * 61), ice:Lerp(rgb(150, 178, 214), C.rng:NextNumber(0.05, 0.3)), mat))
	end
	-- what the ones before you left standing in it
	for i, o in { { 0.62, 0.3, 14, 1 }, { 0.5, -0.42, -20, 0.8 }, { -0.2, 0.55, 26, 0.9 } } do
		if i == 1 or not C.low then
			local cf = F(f + C.front * (H * o[1]) + C.side * (H * o[2])) * ry(i * 70) * rz(o[3]) * rx(o[3] * 0.4)
			if i == 1 then
				C:axe(cf * F(0, -0.6, 0), 5.4 * o[4])
			elseif i == 2 then
				-- (a blade driven in to half its length: its hilt up)
				C:sword(cf * F(0, 3.4 * o[4], 0) * rx(180), 5.2 * o[4])
			else
				C:spear(cf * F(0, -0.8, 0), 7.4 * o[4])
			end
		end
	end

	-- the hollow it looks out of: where a line from you meets the snow
	local eyes = {}
	local hollow = C:p(0.9, 0, 0.2)
	for k = 0, 40 do
		local p = C:p(1.4 - k * 0.035, 0, 0.2)
		local inside = false
		for _, h in heaps do
			local q = h.cf:PointToObjectSpace(p) / (h.size * 0.5)
			inside = inside or q.Magnitude < 1
		end
		if inside then
			hollow = p
			break
		end
	end
	local dark = called("Hole", C:round(V(H * 0.4, H * 0.13, H * 0.12), F(hollow - UP * (H * 0.3)), rgb(14, 20, 34), M.SmoothPlastic))
	for s = -1, 1, 2 do
		table.insert(eyes, { s = s, b = C:round(V(H * 0.075, H * 0.035, H * 0.03), F(hollow - UP * (H * 0.3)), C.info.glow or rgb(130, 220, 255), M.Neon) })
	end

	-- 1. over the drift to you, small, at the far end: it lifts, and sinks
	C:shot(1.45, C:p(-1.15, 0.42, 0.62), C:p(-1.0, 0.36, 0.6), C:p(0.7, 0, 0.2), C:p(0.8, 0, 0.22), { ease = "linear", fov = { 50, 48 } })
	-- 2. down in the snow in front of it: something opens in there
	C:shot(0.85, hollow + (C.front * 0.62 + C.side * 0.2 + UP * 0.08) * H, hollow + (C.front * 0.5 + C.side * 0.14 + UP * 0.05) * H, hollow, hollow, { ease = "smooth", fov = { 44, 38 } })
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

	-- (the powder that hangs where it broke through)
	local powder = C:bank(V(H * 1.3, H * 0.8, H * 1.3), F(f + UP * (H * 0.36)), ice, { rate = 70, speed = 5 })
	C.each = function(t: number)
		if powder then
			powder.thick(if t < 2.25 then 0 else 0.85 * clamp01((t - 2.25) / 0.12) * clamp01((3.9 - t) / 1.2))
		end
		for _, h in heaps do
			if h.b.Parent then
				if t < 2.3 then
					-- (a breath, slow: up on its back, nothing at the edge)
					local lift = sin(clamp01(t / 1.45) * pi) * 0.09 * (1 - h.u)
					h.b.CFrame = h.cf * F(0, H * lift, 0)
					h.b.Size = h.size * (1 + lift * 0.4)
				else
					-- (it slides off its shoulders to both sides and settles low: it never hangs in the air)
					local k = clamp01((t - 2.3 - h.u * 0.14) / 0.6)
					local out = h.cf.Position - f
					local side = if out.Magnitude > 0.1 then out.Unit else C.side
					h.b.CFrame = h.cf + side * (H * 0.55 * k) + UP * (H * 0.14 * sin(k * pi) * (1 - h.u) - H * 0.12 * k)
					h.b.Size = h.size * V(1 + 0.3 * k, 1 - 0.72 * k, 1 + 0.3 * k)
				end
			end
		end
		-- (the snow falls in; then it opens them, one a little before the other)
		local open = clamp01((t - 1.5) / 0.15)
		local there = if t < 2.32 and t > 1.45 then 0 else -H
		local cf = CFrame.fromMatrix(hollow + UP * there, C.front:Cross(UP), UP, -C.front)
		if dark then
			dark.CFrame = cf
			dark.Size = V(H * 0.4, H * 0.13 * open, H * 0.12)
		end
		for i, e in eyes do
			if e.b then
				local lid = clamp01((t - 1.72 - i * 0.07) / 0.1)
				e.b.CFrame = cf * F(e.s * H * 0.085, 0, -H * 0.055)
				e.b.Size = V(H * 0.075, math.max(0.02, H * 0.035 * lid), H * 0.03)
				e.b.Transparency = if lid <= 0 then 1 else 0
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
		C:shards(f + UP * (H * 0.3), 10, H * 0.1, ice, mat, UP * 26, H * 0.3, { wild = 16 })
		C:clods(f + UP * (H * 0.3), 34, H * 0.06, ice, UP * 24, H * 0.34)
	end)
	C:at(2.85, function()
		C:clods(C:p(0, 0, 0.75), 20, H * 0.05, ice, UP * 4, H * 0.22)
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
	local air = C.info.hover or 0
	local hang = high - H * 0.15 - air
	local flip = rx(180)
	local up = C:feet(V(0, hang, 0), flip)
	local tucked = { WingR = rz(62), WingL = rz(-62), ArmR = rz(24), ArmL = rz(-24), Head = rx(-34), LegR = rx(10), LegL = rx(10), Torso = rx(-6) }
	C:move(0, 0.01, up)
	C:pose(0, 0.01, tucked)
	C:still(0, 1.9)
	C:pose(1.7, 2.2, with(tucked, { Head = rx(24), WingR = rz(40), WingL = rz(-40) }), "out")
	-- it lets go: over in the air, and down
	C:move(2.3, 2.68, C:feet(V(0, H * 0.02 - air, 0), rx(20)), "in")
	C:pose(2.35, 2.66, { WingR = rz(54), WingL = rz(-54), ArmR = rz(80), ArmL = rz(-80), Head = rx(30), LegR = rx(40), LegL = rx(40) }, "out")
	C:pose(2.68, 2.8, { WingR = rz(-30), WingL = rz(30), ArmR = rx(56) * rz(30), ArmL = rx(56) * rz(-30), Torso = rx(-34), Body = rx(-14), Head = rx(14), LegR = rx(30), LegL = rx(-16) }, "out")
	-- (one that hovers still hits the floor when it falls; it takes to the air as it opens up)
	C:move(2.7, 2.78, C:feet(V(0, -H * 0.08 - air, 0), rx(-6)), "out")
	C:move(3.1, 3.7, CFrame.identity, "inOut")
	C:pose(3.1, 3.75, { WingR = rz(64), WingL = rz(-64), ArmR = rz(74), ArmL = rz(-74), Body = rx(12), Torso = rx(12), Head = rx(-18), Jaw = rx(38) }, "inOut")
	C:pose(4.4, 4.8, {}, "smooth")

	-- 1. the floor in front of you: a drop, and one more
	local wet = C:p(0.55, 0.05, 0) + UP * 0.05
	C:shot(1.25, wet + C.front * 5.4 + C.side * 1.6 + UP * 1.5, wet + C.front * 4.7 + C.side * 1.3 + UP * 1.35, wet + UP * 0.35, wet + UP * 0.6, { ease = "linear", fov = { 40, 36 } })
	-- 2. from your own height, up
	local eye = C:out(1.0, 0.12, 0.2)
	local roof = f + UP * (hang - H * 0.55)
	C.P:shot(1.05, C.api.MOVES.whip(eye, C:p(0, 0, 0.3), roof, eye - C.front * 1.5), { ease = "inOut", fov = { 62, 44 }, collide = false })
	C.t += 1.05
	-- 3. it comes down: seen from the side of where it lands, low
	C:shot(0.85, C:out(1.15, 0.62, 0.1), C:out(1.12, 0.58, 0.1), C:p(0, 0, 0.62), C:p(0, 0, 0.34), { ease = "out", fov = { 70, 58 }, roll = { 4, 0 } })
	-- 4. it opens up over you
	local lift = air / H
	C:shot(1.15, C:out(1.3 + lift * 0.5, 0.34, 0.16), C:out(1.16 + lift * 0.5, 0.28, 0.2), C:p(0, 0, 0.3 + lift * 0.6), C:p(0, 0, 0.6 + lift), { ease = "out", fov = { 62, 58 } })
	C:finish(3.6)

	local goo = if C.info.family == "insect" or C.info.theme == "nest" or C.info.theme == "hive" then rgb(150, 190, 110) else rgb(70, 74, 84)
	local shine = goo:Lerp(WHITE, 0.35)
	local function drip(t: number, k: number)
		C:at(t, function()
			local d = C:round(V(0.26, 0.62, 0.26) * k, F(wet + UP * 9), shine, M.Glass)
			C:throw(d, V(0, -18, 0), 0, 1.2, 60)
		end)
		C:at(t + 0.24, function()
			C:sound("water.bubble", wet)
			C:fx("ring", wet, 1.6 * k)
			for i = 1, if C.low then 2 else 5 do
				local a = i * 1.26
				C:throw(C:round(V(0.13, 0.13, 0.13), F(wet + UP * 0.2), shine, M.Glass), V(cos(a) * 5, 8, sin(a) * 5), 0, 1, 50)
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
		-- (it has been dripping there for a while)
		for i, w in { { 0, 0, 2.6 }, { 0.9, 0.5, 1.3 }, { -1.1, 0.35, 0.9 } } do
			C:round(V(w[3], 0.09, w[3] * 0.8), F(wet + C.side * w[1] + C.front * w[2]) * ry(i * 50), goo, M.Glass)
		end
		C.key = C:lamp(wet + UP * 5 - C.front * 4 + C.side * 2, rgb(206, 218, 240), 26, 2.4)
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
		C:fx("blow", f, if C.info.rank >= 5 then 5 else 4, { R = math.min(18, H * 0.62), spikes = "stone", quiet = true, frame = { C.model } })
		C:sound("boss.crash", f)
		C:shake(0.75)
		C:shards(f + UP * hang, 10, H * 0.07, rgb(84, 82, 90), M.Slate, UP * -10, H * 0.7, { wild = 6 })
	end)
	C:at(3.55, function()
		C:roar(1.6)
		C:fx("ring", C:p(0, 0, 0.6 + lift), H * 1.0, { up = true })
		C:shake(0.5)
	end)
end


-- ══ what most of them share ══════════════════════════════════════════════════════════════
-- its roar: whatever body it has (a chief's arms, a beast's jaws, wings), thrown open
local ROAR = require((script.Parent :: any).BossSet).ROAR
-- bent down over something, or made small
local BENT = { Torso = rx(-46), Body = rx(-14), Head = rx(-26), ArmR = rx(62) * rz(8), ArmL = rx(54) * rz(-8), WingR = rz(-34), WingL = rz(34) }
-- a glance over the shoulder: s = 1 to its right
local function turn(d: number): { [string]: CFrame }
	return { Torso = ry(d * 0.35), Head = ry(d * 0.65) }
end
-- the last beat: it is up, it roars, its name lands
local function show(C: any, t: number, o: any?)
	o = o or {}
	C:at(t, function()
		C:roar(o.loud or 1.4)
		C:fx("ring", C.foot, C.H * 1.1)
		if o.ground ~= false then
			C:fx("ground", C.foot, C.H * 0.5)
		end
		C:shake(o.shake or 0.5)
	end)
end
local function cold(C: any, t: number, tint: Color3?)
	local c = tint or rgb(204, 212, 240)
	grade(C, { { 0, -0.04, -0.2, 0.14, c, 0.45 }, { t, -0.06, -0.22, 0.2, c, 0.5 }, { t + 0.7, 0, 0, 0.13, WHITE, 0.2 } })
end
-- blades, shields, helmets and coats of the ones before you: a heap at `at`, w studs wide
local function remains(C: any, at: Vector3, w: number, n: number)
	local cloth = { rgb(110, 38, 44), rgb(44, 58, 96), rgb(74, 78, 70) }
	for i = 1, math.max(4, math.floor(n * C.few + 0.5)) do
		local a, r = i * 2.4, w * 0.5 * math.sqrt(C.rng:NextNumber())
		local cf = F(at + V(cos(a) * r, 0.25 + (1 - r / w) * w * 0.12, sin(a) * r)) * A(C.rng:NextNumber(-0.5, 0.5), a, C.rng:NextNumber(-0.6, 0.6))
		local k, hue = i % 4, cloth[i % 3 + 1]
		if k == 0 then
			-- (every other one an axe; both lie flat)
			if i % 8 == 0 then
				C:axe(cf * rx(-90) * F(0, -2, 0), 4.4)
			else
				C:sword(cf * rx(-90) * F(0, -1.2, 0), 4.9)
			end
		elseif k == 1 then
			C:shield(cf * rx(20), 1.3, hue)
		elseif k == 2 then
			C:helm(cf * F(0, 0.4, 0) * rx(C.rng:NextNumber(-70, 70)), 1, { crest = hue })
		else
			C:coat(cf, 1.05, hue)
		end
	end
end

-- ══ IT EATS WHAT THE LAST PARTY LEFT ═════════════════════════════════════════════════════
-- Its back to you, over a heap of broken swords and coats. It is busy. A blade slides off the
-- heap and rings on the floor; it stops chewing.
S.feast = function(C)
	local H, f = C.H, C.foot
	local away = C:feet(V(0, 0, 0), ry(180))
	C:move(0, 0.01, away)
	C:pose(0, 0.01, BENT)
	for i = 0, 3 do
		C:pose(0.1 + i * 0.4, 0.28 + i * 0.4, with(BENT, { Head = rx(-44), Jaw = rx(30), ArmR = rx(80) * rz(8) }), "in")
		C:pose(0.28 + i * 0.4, 0.46 + i * 0.4, BENT, "out")
	end
	-- (it stops. the head comes round alone)
	C:pose(2.0, 2.05, BENT)
	C:still(2.0, 2.6)
	C:pose(2.35, 2.75, with(BENT, { Head = rx(-6) * ry(100), Torso = rx(-34) * ry(24) }), "out")
	C:move(3.15, 3.6, CFrame.identity, "inOut")
	C:pose(3.15, 3.6, with(BENT, { Torso = rx(-20), Body = rx(-8), Head = rx(8) }), "inOut")
	C:pose(3.75, 4.0, ROAR, "out")
	local heap = C:p(-0.42, 0, 0)
	remains(C, heap, H * 0.7, 18)
	-- what's left of them runs down the floor to you
	C:shot(1.7, C:out(1.5, 0.5, 0.1), C:out(1.25, 0.42, 0.1), C:p(0, 0, 0.3), C:p(0, 0, 0.34), { ease = "linear", fov = { 44, 40 } })
	C:shot(0.55, C:out(0.6, 0.95, 0.05), C:out(0.58, 0.92, 0.05), C:p(0.25, 0.42, 0.02), C:p(0.2, 0.36, 0.03), { ease = "out", fov = { 34, 32 } })
	C:shot(0.9, C:out(0.8, 0.46, 0.52), C:out(0.72, 0.4, 0.54), C:p(0, 0, 0.6), C:p(0, 0, 0.62), { ease = "out", fov = { 40, 36 }, roll = { -2, -3 } })
	C:shot(1.6, C:out(1.12, 0.2, 0.08), C:out(1.0, 0.14, 0.12), C:p(0, 0, 0.45), C:p(0, 0, 0.62), { ease = "out", fov = { 62, 56 } })
	C:finish(3.85)
	local blade = C:sword(F(C:p(0.1, 0.5, 0.2)) * rx(-150), 5.4, { wide = 0.09 })
	C.each = function(t: number)
		C:lights(if t < 3.1 then 0.35 else 0.35 + 0.65 * clamp01((t - 3.1) / 0.6))
		C:eyes(if t < 2.5 then 0.35 else 1)
	end
	cold(C, 3.1)
	for i = 0, 3 do
		C:at(0.28 + i * 0.4, function()
			C:sound("boss.debris", heap, { rank = 1, volume = 0.5 })
			C:shards(heap + UP * (H * 0.2), 3, 0.5, rgb(214, 206, 190), M.SmoothPlastic, UP * 12, 1.2)
		end)
	end
	C:at(1.7, function()
		C:throw(blade, C.side * 5 + C.front * 4 + UP * 3, 3, 3)
		C:sound("metal.clang", heap)
	end)
	C:at(2.55, function()
		C:sound("boss.growl", f)
	end)
	C:at(3.55, function()
		C:sound("heavy.hit", f)
		C:shake(0.3)
	end)
	show(C, 3.85)
end

-- ══ A GUARDIAN ════════════════════════════════════════════════════════════════════════════════════
-- Halfway in, whatever holds the room. No show of its own: one look at what is about to come at you (one
-- of three: its foot coming down; you, from over its shoulder; down on it from the roof), its face, its
-- name. Three seconds, at their own speed.
S.guardian = function(C)
	local H, f = C.H, C.foot
	local T = 1.0
	local look = C.rng:NextInteger(1, 3)
	if look == 1 then
		C:pose(0, 0.3, { LegR = rx(44), Torso = rx(6), ArmR = rx(-14), ArmL = rx(20) }, "out")
		C:pose(0.42, 0.54, { Torso = rx(-12), Head = rx(-6), ArmR = rx(16) * rz(14), ArmL = rx(16) * rz(-14) }, "in")
		C:shot(T, C:out(0.5, 0.42, 0.06), C:out(0.66, 0.36, 0.08), C:p(0.06, 0.02, 0.08), C:p(0, 0, 0.56), { ease = "inOut", fov = { 52, 46 }, roll = { -4, 0 } })
		C:at(0.52, function()
			C:sound("heavy.hit", f)
			C:shake(0.45)
			C:fx("dust", C:p(0.1, 0.1, 0), H * 0.4)
			C:fx("ground", C:p(0.1, 0.1, 0), H * 0.3)
		end)
	elseif look == 2 then
		C:pose(0, 0.01, turn(-26))
		C:pose(0.35, 0.8, turn(8), "inOut")
		local you = C.S.me + UP * 1
		local to = (you - f) * V(1, 0, 1)
		local back = if to.Magnitude > 1 then to.Unit else C.front
		local eye = f - back * (C.R * 0.7 + H * 0.45) + back:Cross(UP) * (C.R * 0.55 + H * 0.12) + UP * (H * 1.02 + (C.info.hover or 0))
		C:shot(T, eye, eye + back * (H * 0.12), you, you, { ease = "inOut", fov = { 54, 44 }, roll = { 3, 0 } })
		C:at(0.35, function()
			C:sound("boss.growl", C:p(0, 0, 0.9))
		end)
	else
		C:pose(0, 0.01, { Torso = rx(-14), Head = rx(-30) })
		C:pose(0.45, 0.8, { Torso = rx(4), Head = rx(26) }, "out")
		C:shot(T, C:out(0.34, 0.3, 2.0), C:out(0.6, 0.3, 1.3), C:p(0, 0, 0.7), C:p(0.05, 0, 0.8), { ease = "inOut", fov = { 50, 42 }, roll = { 10, 2 } })
		C:at(0.4, function()
			C:sound("boss.growl", C:p(0, 0, 0.9))
		end)
	end
	C:finish(T, { face = 0.45, name = 1.05, back = 0.7 })
	C.each = function(t: number)
		C:lights(if t < T then 0.4 else 0.4 + 0.6 * clamp01((t - T) / 0.4))
	end
	cold(C, T)
	show(C, T, { ground = false })
end

-- ══ THROUGH THE WALL ═════════════════════════════════════════════════════════════════════
-- Dust off the far wall. Again, and a crack. Whatever is behind it isn't looking for the door.
S.wall = function(C)
	local H, f, way = C.H, C.foot, -C.front
	local far = math.clamp(C:room(f + UP * (H * 0.5), way, H * 3) - 0.4, H * 0.5, H * 3)
	-- (a little in front of the real one: whatever runs along that, a beam, a rail, is behind it)
	local at = f + way * math.max(far - 1.5, H * 0.5)
	local cf = CFrame.fromMatrix(at, way:Cross(UP), UP, -way)
	local stone = rgb(74, 74, 84)
	-- a skin of blocks over the wall, a dark hole behind them
	local hole = called("Hole", C:block(V(H * 0.72, H * 1.02, 0.2), cf * F(0, H * 0.51, -0.15), rgb(6, 6, 9), M.SmoothPlastic))
	local blocks = {}
	local cols, rows = if C.low then 3 else 5, if C.low then 4 else 7
	local w, h = H * 0.86 / cols, H * 1.12 / rows
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local x = (c - (cols - 1) / 2) * w + (if r % 2 == 0 then w * 0.18 else -w * 0.18)
			local at0 = cf * F(x, (r + 0.5) * h, -H * 0.02)
			local b = C:rock(at0, V(w * 0.98, h * 0.96, H * 0.07), stone:Lerp(rgb(40, 40, 50), C.rng:NextNumber(0, 0.5)))
			table.insert(blocks, { b = b, cf = at0, x = x / H, y = (r + 0.5) * h / H })
		end
	end
	local behind = C:stand(f + way * (far + H * 0.95), C.front)
	C:move(0, 0.01, behind)
	C:pose(0, 0.01, { Torso = rx(-30), Body = rx(-6), Head = rx(-22), ArmR = rx(40) * rz(20), ArmL = rx(40) * rz(-20) })
	C:move(2.0, 2.4, C:stand(f + way * (far * 0.62), C.front), "out")
	C:pose(2.0, 2.2, { Torso = rx(-34), Head = rx(-10), ArmR = rx(20) * rz(40), ArmL = rx(20) * rz(-40) }, "in")
	walk(C, 2.4, 3.3, 3, 26, { Torso = rx(-14), Head = rx(-4) })
	C:move(2.4, 3.3, CFrame.identity, "smooth")
	-- along the wall, close enough to touch it, while something hits the other side
	local up = at + UP * (H * 0.5)
	C:shot(1.05, up + C.side * (H * 0.66) + C.front * (H * 0.2) - UP * (H * 0.2), up + C.side * (H * 0.58) + C.front * (H * 0.3) - UP * (H * 0.16), up - C.side * (H * 0.1), up - C.side * (H * 0.06), { ease = "linear", fov = { 56, 50 }, roll = { -6, -3 } })
	-- the hole it has made, and what looks out of it
	local peep = at + UP * (H * 0.72)
	C:shot(0.95, peep + C.front * (H * 0.72) - UP * (H * 0.2), peep + C.front * (H * 0.56) - UP * (H * 0.14), peep, peep, { ease = "smooth", fov = { 44, 36 }, roll = { 4, 0 } })
	-- and through it, at you
	C:shot(1.55, at + C.front * (H * 1.35) + C.side * (H * 0.34) + UP * 1.3, C:out(1.0, 0.4, 0.07), at + UP * (H * 0.5), C:p(0, 0, 0.6), { ease = "inOut", fov = { 66, 56 }, roll = { 4, 0 } })
	C:finish(3.55)
	local hit = 0
	local eyes: { any } = {}
	C.each = function(t: number)
		C:lights(if t < 2.0 then 0.5 else 0.5 + 0.5 * clamp01((t - 2.05) / 0.6))
		if not C.broke then
			for _, q in blocks do
				if not q.out and q.hit ~= hit then
					q.hit = hit
					local d = math.max(0, 1 - math.abs(q.x) * 1.4 - math.abs(q.y - 0.6) * 0.9)
					C:put(q.b, q.cf * F(0, 0, hit * d * H * 0.05) * A(0, hit * d * q.x * 0.5, 0))
				end
			end
		end
		-- (they open)
		for i, e in eyes do
			local k = clamp01((t - 1.42) / 0.12) * (if t < 2.02 then 1 else 0)
			e.Size = V(H * 0.085, math.max(0.02, H * 0.034 * k), 0.2)
			e.Transparency = if k < 0.05 then 1 else 0
		end
	end
	cold(C, 2.0, rgb(222, 222, 236))
	for i, t in { 0.3, 0.72, 1.12 } do
		C:at(t, function()
			hit = i
			C:shake(0.16 * i)
			C:sound(if i < 3 then "heavy.hit" else "earth.crack", at)
			C:shards(at + UP * (H * 0.6) + C.front * 1.5, 5 + i * 3, H * 0.035, stone, M.Slate, C.front * (4 + i * 4), H * 0.3)
			C:fx("dust", at + C.front * 2, H * 0.3)
			if i < 3 then
				return
			end
			-- (the stones over its eyes are gone)
			for _, q in blocks do
				if math.abs(q.x) < 0.24 and math.abs(q.y - 0.72) < 0.13 then
					q.out = true
					for _, half in q.b.halves do
						C:throw(half, C.front * C.rng:NextNumber(10, 20) + C.side * (q.x * H * 2.6) + UP * C.rng:NextNumber(-4, 8), 7, 3.5)
					end
				end
			end
			for s = -1, 1, 2 do
				local e = C:round(V(H * 0.085, 0.02, 0.2), cf * F(s * H * 0.085, H * 0.72, 0.15) * A(0, 0, s * 0.3), C.info.glow or C.hue, M.Neon)
				if e then
					table.insert(eyes, e)
				end
			end
			C:sound("boss.growl", at)
		end)
	end
	C:at(2.0, function()
		C.broke = true
		for _, q in blocks do
			if not q.out then
				for _, half in q.b.halves do
					C:throw(half, C.front * C.rng:NextNumber(24, 58) + V(0, C.rng:NextNumber(2, 26), 0) + C.side * (q.x * H * 2.4), 7, 3.5)
				end
			end
		end
		C:sound("boss.crash", at)
		C:sound("earth.burst", at)
		C:shake(0.8)
		C:fx("impactFrame", at + UP * (H * 0.5) + C.front * 3, { C.model })
		C:fx("dust", at + C.front * 4, H * 0.7)
		C:fx("sparks", at + UP * (H * 0.4) + C.front * 2, H * 0.6)
	end)
	for i = 1, 3 do
		C:at(2.4 + i * 0.3, function()
			C:shake(0.16)
			C:sound("heavy.hit", f)
		end)
	end
	show(C, 4.1)
	local _ = hole
end

-- ══ THE STATUE ═══════════════════════════════════════════════════════════════════════════
-- You walked past it. Everybody does. Then the stone over one eye falls off, and there is an eye.
S.statue = function(C)
	local H, f = C.H, C.foot
	local ice = C.info.theme == "ice" or C.info.kind == "crystal_golem"
	local grey, mat = if ice then rgb(170, 188, 206) else rgb(116, 114, 118), if ice then M.Ice else M.Slate
	C:stone(grey, mat)
	local pose = { Torso = rx(-10), Head = rx(-26), ArmR = rx(34) * rz(-10), ArmL = rx(34) * rz(10) }
	C:pose(0, 0.01, pose)
	C:still(0, 2.3)
	C:pose(2.35, 2.75, with(pose, { Head = rx(4) }), "out")
	C:pose(2.75, 3.4, { Torso = rx(8), Head = rx(8), ArmR = rx(10) * rz(30), ArmL = rx(10) * rz(-30) }, "inOut")
	C:pose(3.75, 4.0, ROAR, "out")
	-- a plinth it has stood on for longer than the Gate has been open
	local plinth = {}
	for i = 1, 2 do
		table.insert(plinth, called("Plinth", C:block(V(C.R * 2.1 - i * 0.8, 0.5, C.R * 2.1 - i * 0.8), F(f + UP * (0.25 + (i - 1) * 0.12)) * ry(45 * (i - 1)), grey:Lerp(rgb(60, 60, 66), 0.4), mat)))
	end
	C:shot(1.6, C:out(1.2, 0.75, 0.3), C:out(1.12, 0.2, 0.32), C:p(0, 0, 0.55), C:p(0, 0, 0.6), { ease = "linear", fov = { 46, 44 } })
	C:shot(0.95, C:p(0.52, 0.16, 0.8), C:p(0.46, 0.13, 0.8), C:p(0, 0, 0.84), C:p(0, 0, 0.84), { ease = "out", fov = { 40, 34 } })
	C:shot(0.95, C:out(1.0, -0.5, 0.1), C:out(0.95, -0.42, 0.12), C:p(0, 0, 0.66), C:p(0, 0, 0.55), { ease = "smooth", fov = { 58, 54 } })
	C:shot(1.15, C:out(1.1, 0.14, 0.1), C:out(0.98, 0.1, 0.13), C:p(0, 0, 0.58), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 54 } })
	C:finish(3.85)
	local last = 0
	C.each = function(t: number)
		C:lights(if t < 2.4 then 0.45 else 0.45 + 0.55 * clamp01((t - 2.5) / 0.8))
		-- (the head first; the rest of it in one long fall, down to the feet)
		local k = if t < 1.8 then 0 elseif t < 2.5 then 0.24 * clamp01((t - 1.8) / 0.2) else 0.24 + 0.76 * clamp01((t - 2.5) / 0.8)
		C:unstone(k, function(at, size)
			if t - last > (if C.low then 0.14 else 0.035) then
				last = t
				C:shards(at + C.front * (C.R * 0.4), 2, math.clamp(size * 0.35, 0.3, H * 0.09), grey, mat, C.front * 7 + UP * 4, size * 0.3)
			end
		end)
	end
	cold(C, 2.5, rgb(214, 220, 236))
	C:at(0.5, function()
		C:fx("dust", C:p(0.2, 0, 0.5), H * 0.2)
		C:sound("wind.night", f)
	end)
	C:at(1.8, function()
		C:sound("earth.crack", C:p(0, 0, 0.8))
		C:fx("sparks", C:p(0.1, 0.05, 0.84), H * 0.12)
	end)
	C:at(2.5, function()
		C:sound("boss.debris", f)
		C:sound("earth.rumble", f)
		C:shake(0.35)
		C:fx("dust", f, H * 0.5)
	end)
	show(C, 3.85)
end

-- ══ OUT OF THE DARK ══════════════════════════════════════════════════════════════════════
-- No light at all. Two eyes, high up, nearer than they should be. They come closer, and the lamps
-- they pass come on.
S.dark = function(C)
	local H, f, way = C.H, C.foot, -C.front
	local far = math.min(H * 1.5, C:room(f + UP * (H * 0.4), way, H * 2) - C.R - 1)
	far = math.max(far, H * 0.2)
	C:move(0, 0.01, C:stand(f + way * far, C.front))
	C:pose(0, 0.01, { Head = rx(-10) })
	C:still(0, 1.5)
	walk(C, 1.6, 3.4, 5, 18, { Head = rx(-8) })
	C:move(1.6, 3.4, CFrame.identity, "smooth")
	C:pose(3.7, 3.95, ROAR, "out")
	C:shot(1.5, C:out(1.0, 0.1, 0.2), C:out(0.95, 0.08, 0.22), f + way * far + UP * (H * 0.82), f + way * far + UP * (H * 0.82), { ease = "linear", fov = { 44, 40 } })
	C:shot(1.9, C:out(1.05, 0.5, 0.07), C:out(0.95, 0.4, 0.1), f + way * (far * 0.8) + UP * (H * 0.6), C:p(0, 0, 0.6), { ease = "smooth", fov = { 56, 52 } })
	C:shot(1.15, C:out(0.95, -0.12, 0.14), C:out(0.85, -0.08, 0.17), C:p(0, 0, 0.64), C:p(0, 0, 0.66), { ease = "out", fov = { 56, 52 } })
	C:finish(3.8)
	C.each = function(t: number)
		local k = clamp01((t - 1.7) / 1.7)
		C:lights(function(e, i, n)
			-- (the ones by the far wall first)
			local u = i / math.max(1, n)
			return if t < 1.7 then 0.015 else math.max(0.015, clamp01((k - (1 - u) * 0.75) * 5))
		end)
		C:eyes(if t < 0.55 then 0 elseif t < 1.0 then 1 elseif t < 1.12 then 0 else 1)
	end
	grade(C, { { 0, -0.16, -0.25, 0.3, rgb(190, 198, 236), 0.7 }, { 1.6, -0.14, -0.25, 0.28, rgb(196, 204, 238), 0.65 }, { 3.4, 0, -0.05, 0.14, WHITE, 0.25 } })
	C:at(0.55, function()
		C:sound("boss.growl", C:p(-1, 0, 0.8))
	end)
	for i = 1, 5 do
		C:at(1.6 + i * 0.36, function()
			C:shake(0.05 * i)
			C:sound("heavy.hit", f + way * (far * (1 - i / 5)), { rank = C.info.rank, volume = 0.3 + i * 0.1 })
			C:sound("fire.whoosh", f)
		end)
	end
	show(C, 3.8)
end

-- ══ THE SHADOW OVERHEAD ══════════════════════════════════════════════════════════════════
-- Something passes over the lamps. The wind comes after it, then the thing itself, claws first.
S.swoop = function(C)
	local H, f = C.H, C.foot
	local air = C.info.hover or 0
	local top = math.clamp(C:room(f + UP * 3, UP, 80), H * 1.3, H * 3.4)
	local high = top - H * 0.7 - air
	local spread = { WingR = rz(12), WingL = rz(-12), Head = rx(-14), LegR = rx(-34), LegL = rx(-34), Body = rx(-6) }
	-- over your head from behind you, a turn at the far end, back down at you
	local function at(p: Vector3, way: Vector3, bank: number): CFrame
		return C:stand(p, way, rz(bank))
	end
	local over, turnAt = C:p(2.6, 0.5, 0) + UP * high, C:p(-0.7, -0.8, 0) + UP * (high * 0.95)
	C:move(0, 0.01, at(over, -C.front, 0))
	C:pose(0, 0.01, spread)
	C:move(0.45, 1.5, at(turnAt, -C.front, -30), "linear")
	C:move(1.5, 2.1, at(C:p(-0.9, 0.1, 0) + UP * (high * 0.7), C.side + C.front, -36), "linear")
	C:move(2.1, 2.7, C:feet(V(0, -air + H * 0.04, 0), rx(14)), "in")
	C:pose(2.1, 2.6, { WingR = rz(52), WingL = rz(-52), LegR = rx(48), LegL = rx(48), Body = rx(26), Head = rx(-20), Jaw = rx(10) }, "out")
	C:pose(2.7, 2.85, { WingR = rz(-28), WingL = rz(28), Body = rx(-22), Head = rx(8), LegR = rx(20), LegL = rx(-10) }, "out")
	C:move(3.0, 3.6, CFrame.identity, "inOut")
	C:pose(3.3, 3.6, with(ROAR, { Body = rx(20) }), "out")
	C:pose(4.2, 4.6, {}, "smooth")
	-- 1. you, and the lamps going out and in as it passes
	local you = C.S.me
	local head = you + UP * 2
	C:shot(1.15, head - C.front * 7 - UP * 1.4 + C.side * 2.4, head - C.front * 6.2 - UP * 1.4 + C.side * 2, head + UP * 3, head + UP * 4.5, { ease = "smooth", fov = { 58, 62 } })
	C:shot(1.0, C:out(1.15, 0.4, 0.12), C:out(1.15, 0.4, 0.12), C:p(-0.4, -0.5, 0.2) + UP * high, C:p(-0.8, 0.1, 0.2) + UP * (high * 0.7), { ease = "smooth", fov = { 60, 54 } })
	C:shot(0.95, C:out(1.25, 0.62, 0.07), C:out(1.2, 0.56, 0.09), C:p(-0.4, 0, 0.5) + UP * (high * 0.4), C:p(0, 0, 0.3), { ease = "out", fov = { 70, 60 }, roll = { -4, 0 } })
	local lift = air / H
	C:shot(1.15, C:out(1.3 + lift * 0.4, 0.2, 0.14), C:out(1.16 + lift * 0.4, 0.14, 0.18), C:p(0, 0, 0.4), C:p(0, 0, 0.55 + lift), { ease = "out", fov = { 62, 58 } })
	C:finish(3.4)
	C.each = function(t: number)
		-- (its shadow, sweeping down the room)
		local s = clamp01((t - 0.3) / 1.1)
		C:lights(function(e)
			local u = (e.at - f):Dot(C.front) / 90
			return if math.abs(u - (1 - s * 2)) < 0.32 and t < 1.6 then 0.08 else (if t < 2.7 then 0.65 else 0.65 + 0.35 * clamp01((t - 2.7) / 0.5))
		end)
	end
	cold(C, 2.6, rgb(212, 222, 244))
	C:at(0.4, function()
		C:sound("wind.big", you)
	end)
	C:at(0.75, function()
		C:shake(0.18)
		C:fx("dust", you - UP * 2.5, 9)
	end)
	C:at(2.1, function()
		C:sound("heavy.whoosh", f)
		C:sound("wind.burst", f)
	end)
	C:at(2.7, function()
		C:sound("boss.crash", f)
		C:shake(0.7)
		C:fx("blow", f, 4, { R = math.min(16, H * 0.6), quiet = true, dir = C.front, along = true })
		-- (the ruts its claws leave, running at you)
		for s = -1, 1, 2 do
			for i = 1, if C.low then 1 else 3 do
				C:fx("stroke", C:p(-0.3, s * (0.12 + i * 0.05), 0) + UP * 0.1, C:p(0.42, s * (0.14 + i * 0.05), 0) + UP * 0.1, 0.35, { hold = 1.2, fade = 0.6, color = rgb(30, 28, 32) })
			end
		end
	end)
	show(C, 3.4, { ground = false })
end

-- ══ THE CHAINS ═══════════════════════════════════════════════════════════════════════════
-- Somebody took a great deal of trouble to keep it here. Four chains; you count them go.
S.chains = function(C)
	local H, f = C.H, C.foot
	local iron = rgb(72, 74, 84)
	local pull = { Torso = rx(-28), Body = rx(-8), Head = rx(-20), ArmR = rx(16) * rz(64), ArmL = rx(16) * rz(-64), LegR = rx(12), LegL = rx(-12) }
	C:pose(0, 0.01, pull)
	-- each a line of links from a post to its limb, pulled tight; they shake, then fly
	local posts = {}
	for i, o in { { 0.2, 0.95, "ArmR", 0.62 }, { 0.2, -0.95, "ArmL", 0.62 }, { -0.75, 0.6, "Torso", 0.7 }, { -0.75, -0.6, "Torso", 0.7 } } do
		local foot = C:p(o[1], o[2], 0)
		called("Post", C:block(V(H * 0.07, H * 0.34, H * 0.07), F(foot + UP * H * 0.17), iron, M.Metal))
		called("Post", C:block(V(H * 0.12, H * 0.05, H * 0.12), F(foot + UP * H * 0.35), iron:Lerp(WHITE, 0.1), M.Metal))
		local links, n = {}, if C.low then 5 else 10
		for k = 1, n do
			table.insert(links, called("Link", C:block(V(H * 0.022, H * 0.05, H * 0.9 / n), F(foot), iron:Lerp(rgb(40, 38, 40), C.rng:NextNumber(0, 0.5)), M.Metal)))
		end
		table.insert(posts, { from = foot + UP * H * 0.32, limb = o[3], high = o[4], side = o[2], links = links, cut = 1.5 + i * 0.42 })
	end
	local function strain(t0: number, d: number, p: any)
		C:pose(t0, t0 + d * 0.4, p, "out")
		C:pose(t0 + d * 0.4, t0 + d, pull, "inOut")
	end
	strain(0.4, 0.7, with(pull, { Torso = rx(-6) * ry(14), ArmR = rx(40) * rz(40) }))
	C:pose(1.6, 1.92, { Torso = rx(2) * ry(-24), Head = rx(4), ArmR = rx(96) * rz(10), ArmL = rx(16) * rz(-64) }, "out")
	C:pose(2.0, 2.34, { Torso = rx(4) * ry(22), Head = rx(4), ArmR = rx(80) * rz(14), ArmL = rx(96) * rz(-10) }, "out")
	C:pose(2.4, 3.18, { Torso = rx(-38), Body = rx(-10), Head = rx(16), ArmR = rx(-20) * rz(28), ArmL = rx(-20) * rz(-28) }, "inOut")
	C:pose(3.6, 3.85, ROAR, "out")
	C:shot(1.45, C:out(1.3, -0.55, 0.24), C:out(1.15, -0.42, 0.24), C:p(0, 0, 0.48), C:p(0, 0, 0.5), { ease = "linear", fov = { 50, 46 } })
	C:shot(1.05, C:out(0.8, 0.5, 0.5), C:out(0.84, 0.52, 0.48), C:p(0, 0.2, 0.62), C:p(0, 0, 0.62), { ease = "out", fov = { 52, 50 }, roll = { 2, -2 } })
	C:shot(1.05, C:out(1.05, 0.12, 0.06), C:out(1.0, 0.1, 0.08), C:p(0, 0, 0.5), C:p(0, 0, 0.56), { ease = "smooth", fov = { 60, 56 } })
	C:shot(1.05, C:out(1.05, -0.3, 0.1), C:out(0.94, -0.24, 0.13), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 54 } })
	C:finish(3.65)
	C.each = function(t: number)
		C:lights(if t < 3.1 then 0.5 else 0.5 + 0.5 * clamp01((t - 3.1) / 0.5))
		for _, q in posts do
			if t < q.cut then
				local to = C:where(q.limb) + (if q.limb == "Torso" then C.side * (q.side * H * 0.12) else V(0, 0, 0))
				local n = #q.links
				local shiver = if t > q.cut - 0.3 then sin(t * 90) * H * 0.008 else sin(t * 30) * H * 0.003
				for k, l in q.links do
					if l then
						local u = (k - 0.5) / n
						local p = q.from:Lerp(to, u) - UP * (sin(u * pi) * H * 0.03) + UP * shiver
						l.Size = V(l.Size.X, l.Size.Y, (to - q.from).Magnitude / n * 0.92)
						l.CFrame = CFrame.lookAt(p, p + (to - q.from)) * rz(k * 90)
					end
				end
			end
		end
	end
	cold(C, 3.1, rgb(226, 220, 226))
	C:at(0.45, function()
		C:sound("chain.rattle", f)
		C:sound("boss.growl", f)
	end)
	for i, q in posts do
		C:at(q.cut, function()
			local mid = q.links[math.ceil(#q.links / 2)]
			local at = mid and mid.CFrame.Position or f
			for k, l in q.links do
				C:throw(l, V(C.rng:NextNumber(-9, 9), 8 + k * 1.6, C.rng:NextNumber(-9, 9)) + C.front * 7, 12, 3)
			end
			C:fx("sparks", at, H * 0.35)
			C:sound("metal.clang", at)
			C:sound("chain.clink", at)
			C:shake(0.14 + i * 0.06)
		end)
	end
	show(C, 3.65)
end

-- ══ OUT OF THE FIRE ══════════════════════════════════════════════════════════════════════
-- The floor goes red in one place, then soft. A hand comes over the edge of it.
S.molten = function(C)
	local H, f = C.H, C.foot
	local hot, crust = rgb(255, 120, 40), rgb(44, 34, 34)
	local R = math.max(C.R, H * 0.36) * 1.25
	local pool = C:round(V(0.2, 0.3, 0.2), F(f + UP * 0.06), hot, M.Neon, nil, "pool")
	local rim = {}
	local n = if C.low then 8 else 16
	for i = 1, n do
		local a = i / n * 2 * pi
		local d = V(cos(a), 0, sin(a))
		table.insert(rim, { d = d, b = C:block(V(R * 0.42, H * 0.05, R * 0.3), F(f - UP * 2), crust:Lerp(rgb(80, 66, 60), C.rng:NextNumber(0, 0.6)), M.Basalt, if i % 2 == 0 then "WedgePart" else "CornerWedgePart") })
	end
	C:move(0, 0.01, C:feet(V(0, -H * 1.12, 0)))
	C:pose(0, 0.01, { ArmR = rx(168), ArmL = rx(20), Head = rx(-20) })
	C:still(0, 1.4)
	C:move(1.35, 1.75, C:feet(V(0, -H * 0.78, 0)), "out")
	C:pose(1.75, 2.0, { ArmR = rx(112) * rz(24), ArmL = rx(150) * rz(-20), Torso = rx(-8) }, "in")
	C:move(2.1, 3.25, CFrame.identity, "inOut")
	C:pose(2.1, 2.7, { ArmR = rx(60) * rz(40), ArmL = rx(60) * rz(-40), Torso = rx(-30), Head = rx(-16) }, "inOut")
	C:pose(2.7, 3.35, { Torso = rx(-4), Head = rx(-8) }, "smooth")
	C:pose(3.6, 3.85, ROAR, "out")
	C:shot(1.3, C:out(0.95, 0.35, 0.22), C:out(0.85, 0.3, 0.2), C:p(0, 0, 0), C:p(0, 0, 0.02), { ease = "linear", fov = { 50, 46 } })
	C:shot(0.8, C:out(0.62, 0.5, 0.08), C:out(0.6, 0.46, 0.09), C:p(0.1, 0.1, 0.08), C:p(0.05, 0.08, 0.16), { ease = "out", fov = { 46, 42 } })
	C:shot(1.35, C:out(1.12, -0.4, 0.06), C:out(1.06, -0.34, 0.1), C:p(0, 0, 0.18), C:p(0, 0, 0.64), { ease = "inOut", fov = { 60, 58 } })
	C:shot(1.05, C:out(1.02, 0.2, 0.12), C:out(0.94, 0.16, 0.14), C:p(0, 0, 0.62), C:p(0, 0, 0.64), { ease = "out", fov = { 56, 52 } })
	C:finish(3.65)
	C.each = function(t: number, dt: number)
		local k = clamp01((t - 0.15) / 1.1)
		local w = R * 2 * k * (1 - 0.55 * clamp01((t - 3.4) / 1))
		if pool then
			pool.Size = V(w, 0.3 + sin(t * 9) * 0.05, w)
			pool.Color = hot:Lerp(rgb(255, 190, 90), 0.5 + 0.5 * sin(t * 5)):Lerp(rgb(120, 34, 20), clamp01((t - 3.4) / 1.2))
		end
		for i, q in rim do
			if q.b then
				local up = clamp01((t - 0.2 - (i % 3) * 0.1) / 0.5)
				q.b.CFrame = CFrame.lookAt(f + q.d * (R * (0.55 + 0.5 * k)) - UP * (H * 0.05 * (1 - up)) + UP * 0.1, f + UP * (H * 0.12)) * rx(14 * up)
			end
		end
		C:lights(if t < 2.2 then 0.4 else 0.4 + 0.6 * clamp01((t - 2.4) / 0.8))
		if C.glow then
			C.glow.Brightness = 3.4 * k * (0.85 + 0.15 * sin(t * 13))
		end
	end
	grade(C, { { 0, -0.05, -0.1, 0.16, rgb(255, 226, 206), 0.45 }, { 2.2, -0.03, 0, 0.2, rgb(255, 220, 196), 0.45 }, { 3.3, 0, 0, 0.12, WHITE, 0.2 } })
	C:at(0.1, function()
		C.glow = C:lamp(f + UP * (H * 0.2), hot, H * 1.8, 0)
		C:sound("fire.sizzle", f)
		C:sound("earth.rumble", f)
	end)
	C:at(1.35, function()
		C:sound("fire.burst", f)
		C:shards(f + UP, 12, H * 0.03, hot, M.Neon, UP * 30, R * 0.4)
	end)
	C:at(1.98, function()
		C:sound("heavy.hit", f)
		C:shake(0.3)
		C:fx("dust", C:p(0.35, 0.1, 0), H * 0.25)
	end)
	C:at(2.3, function()
		C:sound("fire.explode", f)
		C:shake(0.4)
		C:fx("core", f + UP * (H * 0.2), H * 0.5)
		C:fx("sparks", f, H * 0.8)
		C:shards(f + UP * (H * 0.2), 18, H * 0.05, hot:Lerp(crust, 0.4), M.CrackedLava, UP * 34, R * 0.6)
	end)
	show(C, 3.65, { ground = false })
end

-- ══ OUT OF THE DEEP ══════════════════════════════════════════════════════════════════════
-- The floor is wet, and then it is water. Rings on it, from nothing. Then a fin of it stands up.
S.deep = function(C)
	local H, f = C.H, C.foot
	local sea, foam = if C.info.kind == "bog_toad" then rgb(66, 82, 44) else rgb(28, 74, 92), if C.info.kind == "bog_toad" then rgb(132, 148, 90) else rgb(184, 224, 232)
	local R = math.max(C.R * 1.3, H * 0.75)
	local water = C:round(V(1, 0.3, 1), F(f + UP * 0.05), sea, M.Glass, 0.12, "pool")
	local column = {}
	for i = 1, if C.low then 8 else 18 do
		table.insert(column, { a = i * 2.4, u = i / 18, b = C:round(V(1, 1, 1), F(f - UP * 9), sea:Lerp(foam, (i % 4) * 0.22), M.Glass, 0.25) })
	end
	C:move(0, 0.01, C:feet(V(0, -H * 1.25, 0), ry(160)))
	C:pose(0, 0.01, { Torso = rx(-20), Head = rx(-20), ArmR = rx(150), ArmL = rx(150) })
	C:move(1.75, 2.85, C:feet(V(0, H * 0.18, 0), ry(-20)), "out")
	C:pose(1.9, 2.8, { Torso = rx(16), Head = rx(14), ArmR = rx(40) * rz(66), ArmL = rx(40) * rz(-66) }, "out")
	C:move(2.85, 3.4, CFrame.identity, "in")
	C:pose(3.4, 3.6, { Torso = rx(-20), Head = rx(-4), ArmR = rx(24) * rz(30), ArmL = rx(24) * rz(-30) }, "out")
	C:pose(3.75, 4.0, ROAR, "out")
	C:shot(1.65, C:out(1.0, 0.1, 0.06), C:out(0.9, 0.08, 0.06), C:p(0, 0, 0.04), C:p(0, 0, 0.05), { ease = "linear", fov = { 48, 44 } })
	C:shot(1.25, C:out(1.25, 0.5, 0.1), C:out(1.2, 0.44, 0.14), C:p(0, 0, 0.1), C:p(0, 0, 0.8), { ease = "out", fov = { 62, 58 } })
	C:shot(0.75, C:out(0.95, -0.5, 0.34), C:out(0.95, -0.46, 0.26), C:p(0, 0, 0.8), C:p(0, 0, 0.5), { ease = "in", fov = { 54, 54 } })
	C:shot(1.05, C:out(1.05, 0.16, 0.1), C:out(0.95, 0.12, 0.13), C:p(0, 0, 0.55), C:p(0, 0, 0.62), { ease = "out", fov = { 58, 54 } })
	C:finish(3.8)
	C.each = function(t: number)
		local k = clamp01(t / 0.9)
		if water then
			local gone = clamp01((t - 3.6) / 1.2)
			water.Size = V(R * 2 * k, 0.3 * (1 - gone * 0.8), R * 2 * k)
			water.Transparency = 0.12 + 0.7 * gone
		end
		for _, q in column do
			if q.b then
				local s = clamp01((t - 1.7 - q.u * 0.25) / 0.45)
				local down = clamp01((t - 2.5 - (1 - q.u) * 0.3) / 0.7)
				local high = q.u * H * 1.15 * (1 - (1 - s) ^ 3) * (1 - down * down)
				local r = (0.2 + 0.3 * (1 - q.u) + down * 0.7) * R * s
				local a = q.a + t * 5
				local w = H * (0.3 - q.u * 0.14) * s * (1 - down * 0.7)
				q.b.Size = V(w, w * (1.7 - down), w)
				q.b.CFrame = F(f + V(cos(a) * r, high - H * 0.02, sin(a) * r)) * ry(a * 57)
			end
		end
		C:lights(if t < 2 then 0.45 else 0.45 + 0.55 * clamp01((t - 2) / 1))
	end
	cold(C, 2.0, rgb(196, 224, 232))
	for i = 1, 4 do
		C:at(0.35 + i * 0.28, function()
			C:sound("water.bubble", f)
			C:fx("ring", f + UP * 0.2, R * (0.3 + i * 0.13))
		end)
	end
	C:at(1.7, function()
		C:sound("water.boom", f)
		C:shake(0.45)
		C:shards(f + UP, 16, H * 0.04, foam, M.Glass, UP * 40, R * 0.5)
	end)
	C:at(3.38, function()
		C:sound("water.splash", f)
		C:sound("heavy.hit", f)
		C:shake(0.4)
		C:shards(f + UP, 14, H * 0.035, foam, M.Glass, UP * 16, R * 0.8, { wild = 26 })
	end)
	show(C, 3.8, { ground = false })
end

-- ══ WHAT THE DEAD LEFT ═══════════════════════════════════════════════════════════════════
-- Threads of cold light, one from each corner of the room. They meet, and stand, and have a face.
S.souls = function(C)
	local H, f = C.H, C.foot
	C:hide(function()
		return 0
	end)
	C:move(0, 0.01, C:feet(V(0, H * 0.1, 0)))
	C:pose(0, 0.01, { Torso = rx(-30), Head = rx(-36), ArmR = rx(20) * rz(-16), ArmL = rx(20) * rz(16) })
	C:pose(2.5, 3.1, { Torso = rx(-4), Head = rx(-20), ArmR = rx(8) * rz(20), ArmL = rx(8) * rz(-20) }, "inOut")
	C:move(2.6, 3.4, CFrame.identity, "inOut")
	C:pose(3.7, 3.95, with(ROAR, { ArmR = rx(34) * rz(50), ArmL = rx(34) * rz(-50) }), "out")
	local mid = C:p(0, 0, 0.45)
	C:shot(1.35, C:out(1.5, 0.6, 0.16), C:out(1.3, 0.5, 0.18), mid, mid, { ease = "linear", fov = { 52, 48 } })
	C:shot(1.15, C:out(0.95, -0.35, 0.12), C:out(0.88, -0.28, 0.16), C:p(0, 0, 0.3), C:p(0, 0, 0.62), { ease = "smooth", fov = { 52, 48 } })
	C:shot(0.95, C:p(0.6, 0.12, 0.72), C:p(0.5, 0.08, 0.76), C:p(0, 0, 0.82), C:p(0, 0, 0.84), { ease = "out", fov = { 44, 38 } })
	C:shot(1.1, C:out(1.05, 0.2, 0.12), C:out(0.95, 0.15, 0.15), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 56, 52 } })
	C:finish(3.75)
	-- the threads: pale beads on a curve from a corner to it
	local wisps = {}
	for i = 1, if C.low then 4 else 9 do
		local a = i / 9 * 2 * pi + 0.4
		local from = C:p(cos(a) * 1.9, sin(a) * 1.9, 0.05 + (i % 3) * 0.22)
		wisps[i] = { from = from, a = a, t0 = 0.1 + i * 0.1, b = C:round(V(0.6, 0.6, 0.6), F(from), C.hue:Lerp(WHITE, 0.55), M.Neon, 0.2) }
	end
	local shown = -1
	C.each = function(t: number)
		for _, w in wisps do
			if w.b then
				local k = clamp01((t - w.t0) / 1.25)
				local u = k * k
				local swirl = w.a + u * 4
				local r = (1 - u) * 1.9
				w.b.CFrame = F(C:p(cos(swirl) * r, sin(swirl) * r, 0.1 + u * 0.35 + sin(t * 6 + w.a) * 0.03))
				local s = H * 0.03 * (1 + sin(k * pi) * 1.4)
				w.b.Size = V(s, s, s)
				w.b.Transparency = if k >= 1 then 1 else 0.15
			end
		end
		-- (it stands from the ground up)
		local k = clamp01((t - 1.35) / 1.1)
		if k ~= shown then
			shown = k
			if k >= 1 then
				C:hide(nil)
			else
				local line = C.floor + H * 1.3 * k
				C:hide(function(p)
					return clamp01((line - p.CFrame.Position.Y) / (H * 0.18))
				end)
			end
		end
		C:lights(if t < 2.6 then 0.35 else 0.35 + 0.65 * clamp01((t - 2.8) / 0.7))
		if k > 0.9 then
			C:eyes(if t < 2.62 then 0 else clamp01((t - 2.62) / 0.1))
		end
	end
	cold(C, 2.6, rgb(200, 212, 240))
	C:at(0.1, function()
		C:sound("wind.night", f)
		C:sound("wind.suck", f)
	end)
	C:at(1.35, function()
		C:fx("gather", mid, 1.1, { R = H * 0.6 })
		C:sound("holy.swell", f)
	end)
	C:at(2.62, function()
		C:sound("frost.chill", C:p(0, 0, 0.8))
	end)
	show(C, 3.75, { ground = false })
end

-- ══ THE RANKS OPEN ═══════════════════════════════════════════════════════════════════════
-- Its own stand in two rows with their backs to you, waiting. They kneel, one after another. Not
-- to you.
S.ranks = function(C)
	local H, f, way = C.H, C.foot, -C.front
	local far = math.clamp(C:room(f + UP * (H * 0.4), way, H * 1.8) - C.R - 1, H * 0.3, H * 1.5)
	C:move(0, 0.01, C:stand(f + way * far, C.front))
	C:pose(0, 0.01, {})
	walk(C, 0.9, 3.0, 6, 20, { ArmR = rx(8) * rz(8), ArmL = rx(8) * rz(-8) })
	C:move(0.9, 3.0, CFrame.identity, "smooth")
	C:pose(3.05, 3.3, { ArmR = rx(150) * rz(12), Torso = rx(10), Head = rx(8) }, "out")
	C:pose(3.3, 3.45, { ArmR = rx(56) * rz(8), Torso = rx(-20), Head = rx(-2) }, "in")
	C:pose(3.75, 4.0, ROAR, "out")
	-- the rows: its own people, as they are in the rooms before this one, turned in to the way between them
	local rows = {}
	local h = math.clamp(H * 0.4, 5, 9)
	local per = if C.low then 2 else 4
	for i = 1, per do
		for s = -1, 1, 2 do
			local at = C:p(0.7 - i * 0.42, s * (C.R / H + 0.26), 0)
			-- (three on Low: the far one of one row stays out)
			local a = if C.low and i == per and s < 0 then nil else C:extra(C.info.minion or C.info.kind, at, -C.side * s + C.front * 0.35, h)
			if a then
				table.insert(rows, { a = a, t = 1.05 + (per - i) * 0.4, s = s })
			end
		end
	end
	-- 1. between them, at the height of their knees; he is a shape at the far end
	C:shot(1.3, C:p(1.75, 0.16, 0.12), C:p(1.25, 0.1, 0.13), f + way * far + UP * (H * 0.5), f + way * (far * 0.92) + UP * (H * 0.55), { ease = "smooth", fov = { 44, 40 } })
	-- 2. past them as he comes: each goes down on a knee when he is level with it
	C:shot(1.45, C:p(0.95, C.R / H + 0.56, 0.12), C:p(1.12, C.R / H + 0.16, 0.13), f + way * (far * 0.75) + UP * (H * 0.55), C:p(0.05, 0, 0.6), { ease = "inOut", fov = { 54, 50 }, roll = { 2, 0 } })
	-- 3. the axe goes into the floor
	C:shot(1.1, C:out(1.0, -0.5, 0.08), C:out(0.94, -0.42, 0.1), C:p(0.1, 0, 0.62), C:p(0.1, 0, 0.52), { ease = "out", fov = { 56, 50 }, roll = { -3, 0 } })
	C:finish(3.85)
	local STAND = { ArmR = rx(10) * rz(6), ArmL = rx(4) * rz(-6), Head = rx(4) }
	local KNEEL = { LegR = rx(82), LegL = rx(-14), Torso = rx(-16), Head = rx(-26), ArmR = rx(44) * rz(6), ArmL = rx(20) * rz(-8), Body = rx(-12) }
	for _, r in rows do
		r.a:hold(STAND, 30)
	end
	C.each = function(t: number)
		C:lights(if t < 1.2 then 0.25 elseif t < 2.8 then 0.25 + 0.4 * clamp01((t - 1.2) / 0.6) else 0.65 + 0.35 * clamp01((t - 3) / 0.5))
		for _, r in rows do
			if t >= r.t and not r.down then
				r.down = true
				r.a:hold(KNEEL, 11)
			end
			if r.down then
				local k = clamp01((t - r.t) / 0.28)
				r.a.lift = -r.a.tall * 0.17 * k * k * (3 - 2 * k)
				r.a:_put()
			end
		end
	end
	cold(C, 2.9, rgb(228, 220, 214))
	for i = 1, 6 do
		C:at(0.9 + i * 0.35, function()
			C:shake(0.04 + i * 0.03)
			C:sound("heavy.hit", f + way * (far * (1 - i / 6)), { rank = C.info.rank, volume = 0.25 + i * 0.09 })
		end)
	end
	for i = 1, 4 do
		C:at(1.05 + (4 - i) * 0.4 + 0.2, function()
			C:sound("metal.clang", C:p(0.7 - i * 0.42, 0, 0), { rank = 1, volume = 0.35 })
		end)
	end
	C:at(3.43, function()
		C:fx("blow", C:p(0.35, 0.1, 0), 3, { R = H * 0.35, quiet = true })
		C:sound("earth.crack", f)
		C:shake(0.4)
	end)
	show(C, 3.85, { ground = false })
end

-- ══ THE FIRST SHOT ═══════════════════════════════════════════════════════════════════════
-- It lands a hand's width from your boot. By the time you've looked where it came from, it has
-- drawn again, and it is letting you look.
S.hunter = function(C)
	local H, f = C.H, C.foot
	local you = V(C.S.me.X, C.floor, C.S.me.Z)
	local hit = you + C.toYou * -4.2 + C.side * 1.5
	hit = V(hit.X, C.api.groundY(hit + UP * 5, C.P.ignore), hit.Z) -- (your own floor, when it isn't the boss's)
	local from = C:p(0.1, 0.1, 0.7)
	C:pose(0, 0.01, { Torso = ry(-34), ArmR = rx(84) * rz(-10), ArmL = rx(88), Head = ry(26) })
	C:still(0, 2.4)
	C:pose(2.5, 2.9, { Torso = ry(-10), ArmR = rx(30) * rz(14), ArmL = rx(30) * rz(-10), Head = rx(-10) }, "inOut")
	walk(C, 2.6, 3.3, 2, 16, { Torso = ry(-8), Head = rx(-8) })
	C:pose(3.6, 3.85, with(ROAR, { ArmR = rx(100) * rz(30), Torso = rx(4) * ry(-16) }), "out")
	-- 1. your boots, the floor in front of them, nothing
	C:shot(1.0, hit + C.side * 5 - C.front * 0.6 + UP * 1.3, hit + C.side * 4.6 - C.front * 0.6 + UP * 1.2, hit + UP * 1.2, hit + UP * 1.2, { ease = "linear", fov = { 50, 46 } })
	-- 2. along the shaft, back to who sent it
	local eye = hit + C.toYou * 5 + UP * 2.2 + C.side * 0.6
	C.P:shot(1.35, C.api.MOVES.whip(C:above(hit + C.side * 4.6 + UP * 1.2), hit + UP * 1.2, C:p(0, 0, 0.6), C:above(eye)), { ease = "inOut", fov = { 46, 28 }, collide = false })
	C.t += 1.35
	C:shot(1.05, C:out(0.85, -0.42, 0.5), C:out(0.78, -0.34, 0.52), C:p(0, 0, 0.72), C:p(0, 0, 0.72), { ease = "out", fov = { 48, 44 } })
	C:shot(1.25, C:out(1.08, 0.18, 0.1), C:out(0.96, 0.14, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 58, 53 } })
	C:finish(3.7)
	local way = (hit + UP * 0.2 - from)
	local dir = way.Unit
	local shaft = nil
	C.each = function(t: number)
		C:lights(if t < 2.4 then 0.5 else 0.5 + 0.5 * clamp01((t - 2.5) / 0.7))
		if shaft and t < 1 then
			local ring = sin((t - 0.45) * 70) * math.exp(-(t - 0.45) * 7) * 0.12
			for i, q in shaft do
				if q then
					q.CFrame = C.shaftAt * rx(math.deg(ring)) * F(0, 0, ({ 1.6, -0.1, 3.0 })[i])
				end
			end
		end
	end
	cold(C, 2.4, rgb(214, 226, 222))
	C:at(0.42, function()
		C:fx("smear", from, hit)
		C:sound("heavy.whoosh", hit)
	end)
	C:at(0.45, function()
		C.shaftAt = CFrame.lookAt(hit + UP * 0.2, hit + UP * 0.2 + dir)
		shaft = {
			called("Shaft", C:block(V(0.16, 0.16, 3.6), C.shaftAt, rgb(92, 72, 52), M.Wood)),
			C:block(V(0.34, 0.1, 0.9), C.shaftAt, rgb(180, 188, 200), M.Metal, "WedgePart"),
			C:block(V(0.05, 0.5, 0.8), C.shaftAt, C.hue, M.Fabric, "WedgePart"),
		}
		C:sound("earth.crack", hit)
		C:shake(0.3)
		C:fx("sparks", hit, 3)
		C:shards(hit, 7, 0.5, rgb(90, 90, 96), M.Slate, UP * 14, 0.6)
	end)
	C:at(2.4, function()
		C:sound("boss.growl", f)
	end)
	show(C, 3.7, { shake = 0.35 })
end

-- ══ THE BLOOM ════════════════════════════════════════════════════════════════════════════
-- A bud as tall as a house where no flower should grow. It opens for you, a leaf at a time.
S.bloom = function(C)
	local H, f = C.H, C.foot
	local skin = if C.info.family == "ants" or C.info.theme == "hive" then rgb(176, 142, 84) elseif C.info.theme == "mushroom" then rgb(150, 92, 122) else rgb(62, 92, 52)
	local inner = skin:Lerp(C.hue, 0.45)
	local n = if C.low then 5 else 8
	local R = math.max(C.R * 0.82, H * 0.3)
	local leaves = {}
	for ring = 0, if C.low then 0 else 1 do
		for i = 1, n do
			local a = (i + ring * 0.5) / n * 2 * pi
			local d = V(cos(a), 0, sin(a))
			local tall = H * (1.02 - ring * 0.2)
			local b = C:round(V(R * 1.1, tall, R * 0.34), F(f), if ring == 0 then inner else skin, M.Grass)
			table.insert(leaves, { b = b, d = d, tall = tall, out = R * (0.62 + ring * 0.22), t = 1.7 + ((i * 3) % n) / n * 0.7 + (1 - ring) * 0.3 })
		end
	end
	C:pose(0, 0.01, with(BENT, { ArmR = rx(70) * rz(-24), ArmL = rx(70) * rz(24), WingR = rz(-60), WingL = rz(60), Torso = rx(-50) }))
	C:still(0, 2.4)
	C:pose(2.4, 3.2, { Torso = rx(6), Head = rx(-6), ArmR = rx(20) * rz(30), ArmL = rx(20) * rz(-30), WingR = rz(20), WingL = rz(-20) }, "inOut")
	C:pose(3.7, 3.95, ROAR, "out")
	C:shot(1.55, C:out(1.35, 0.5, 0.1), C:out(1.2, 0.42, 0.12), C:p(0, 0, 0.5), C:p(0, 0, 0.52), { ease = "linear", fov = { 52, 48 } })
	C:shot(1.15, C:out(0.95, -0.12, 0.3), C:out(0.85, -0.08, 0.36), C:p(0, 0, 0.5), C:p(0, 0, 0.6), { ease = "smooth", fov = { 50, 44 } })
	C:shot(0.95, C:out(1.05, 0.42, 0.08), C:out(1.02, 0.38, 0.1), C:p(0, 0, 0.5), C:p(0, 0, 0.62), { ease = "smooth", fov = { 58, 56 } })
	C:shot(1.05, C:out(1.08, -0.2, 0.12), C:out(0.98, -0.16, 0.15), C:p(0, 0, 0.6), C:p(0, 0, 0.64), { ease = "out", fov = { 56, 52 } })
	C:finish(3.75)
	C.each = function(t: number)
		local beat = 0.02 * math.max(0, sin(t * 5.2)) * (if t < 1.7 then 1 else 0)
		for _, l in leaves do
			if l.b then
				local k = clamp01((t - l.t) / 0.75)
				k = k * k * (3 - 2 * k)
				local lean = -9 + 92 * k
				local foot = f + l.d * (l.out * (1 + beat * 3))
				local cf = CFrame.lookAt(foot, foot + l.d)
				l.b.CFrame = cf * rx(-lean) * F(0, l.tall * 0.48 * (1 - k * 0.35), 0)
				l.b.Size = V(l.b.Size.X, l.tall * (1 - k * 0.35), l.b.Size.Z)
			end
		end
		C:lights(if t < 2.2 then 0.5 else 0.5 + 0.5 * clamp01((t - 2.4) / 0.7))
		C:eyes(if t < 2.2 then 0 else clamp01((t - 2.2) / 0.12))
	end
	cold(C, 2.3, rgb(214, 232, 214))
	for i = 0, 2 do
		C:at(0.25 + i * 0.6, function()
			C:sound("boss.boom", f, { rank = 1, volume = 0.35 })
		end)
	end
	C:at(1.7, function()
		C:sound("earth.scrape", f)
		C:fx("petals", C:p(0, 0, 0.6), H * 0.5, 14)
	end)
	C:at(2.5, function()
		C:sound("wind.burst", f)
		C:fx("dust", f, H * 0.5)
	end)
	show(C, 3.75)
end

-- ══ UNDER THE FLOOR ══════════════════════════════════════════════════════════════════════
-- A ridge runs across the floor at you, like something under a rug. It stops. It has found you.
S.burrow = function(C)
	local H, f = C.H, C.foot
	local start = C:p(-1.4, 1.1, 0)
	local mid = C:p(0.9, -0.7, 0)
	local n = if C.low then 9 else 20
	local humps = {}
	local stone = if C.info.theme == "saltflat" then rgb(214, 206, 192) else rgb(86, 78, 72)
	local mat = if C.info.theme == "saltflat" then M.Sand else M.Slate
	for i = 1, n do
		local u = (i - 0.5) / n
		local a, b = start:Lerp(mid, u), mid:Lerp(f, u)
		local p = a:Lerp(b, u)
		local s = H * 0.12 * (0.8 + C.rng:NextNumber() * 0.5)
		table.insert(humps, { p = p, u = u, s = s, b = C:block(V(s * 1.5, s, s * 1.4), F(p - UP * s * 2), stone:Lerp(rgb(40, 36, 36), C.rng:NextNumber(0, 0.4)), mat, if i % 2 == 0 then "WedgePart" else "CornerWedgePart"), r = C.rng:NextNumber(0, 6) })
	end
	C:move(0, 0.01, C:feet(V(0, -H * 1.2, 0), rx(40)))
	C:pose(0, 0.01, { ArmR = rx(150), ArmL = rx(150), Head = rx(20) })
	C:move(2.15, 2.6, C:feet(V(0, H * 0.3, 0), rx(18)), "out")
	C:pose(2.2, 2.55, { ArmR = rx(60) * rz(50), ArmL = rx(60) * rz(-50), Head = rx(20), Jaw = rx(40), Torso = rx(10) }, "out")
	C:move(2.6, 2.95, CFrame.identity, "in")
	C:pose(2.95, 3.1, { Torso = rx(-30), Body = rx(-12), Head = rx(-8), ArmR = rx(40) * rz(24), ArmL = rx(40) * rz(-24) }, "out")
	C:pose(3.5, 3.75, ROAR, "out")
	C:shot(1.5, C:out(1.3, -0.1, 0.42), C:out(1.2, -0.08, 0.36), C:p(-0.5, 0.4, 0), C:p(0.2, -0.1, 0), { ease = "smooth", fov = { 58, 52 } })
	C:shot(0.6, C:out(0.95, 0.2, 0.07), C:out(0.95, 0.2, 0.07), C:p(0, 0, 0.02), C:p(0, 0, 0.03), { ease = "linear", fov = { 44, 42 } })
	C:shot(1.1, C:out(1.2, 0.52, 0.06), C:out(1.15, 0.46, 0.1), C:p(0, 0, 0.35), C:p(0, 0, 0.5), { ease = "out", fov = { 66, 60 }, roll = { 4, 0 } })
	C:shot(1.15, C:out(1.05, -0.2, 0.1), C:out(0.95, -0.15, 0.13), C:p(0, 0, 0.56), C:p(0, 0, 0.6), { ease = "out", fov = { 58, 54 } })
	C:finish(3.55)
	C.each = function(t: number)
		local head = clamp01((t - 0.1) / 1.35) * 1.05
		for _, q in humps do
			if q.b then
				local k = clamp01((head - q.u) * 9)
				local fall = clamp01((head - q.u - 0.35) * 3) * 0.35
				q.b.CFrame = F(q.p + UP * (q.s * (-0.7 + k * 0.95 - fall))) * A(0.5 * k, q.r, 0.3 * k)
			end
		end
		C:lights(if t < 2.2 then 0.6 else 0.6 + 0.4 * clamp01((t - 2.4) / 0.5))
	end
	cold(C, 2.1, rgb(228, 222, 214))
	for i = 0, 4 do
		C:at(0.1 + i * 0.28, function()
			local u = i / 4.6
			local p = start:Lerp(mid, u):Lerp(mid:Lerp(f, u), u)
			C:sound("earth.rumble", p, { rank = 2, volume = 0.4 + i * 0.1 })
			C:fx("dust", p, H * 0.2)
			C:shake(0.06 + i * 0.03)
		end)
	end
	C:at(2.15, function()
		C:sound("earth.burst", f)
		C:shake(0.7)
		C:fx("blow", f, 4, { R = math.min(18, H * 0.7), spikes = "stone", quiet = true })
		C:shards(f + UP * 2, 20, H * 0.08, stone, mat, UP * 38, H * 0.3)
		for _, q in humps do
			if q.u > 0.8 and q.b then
				C:throw(q.b, UP * 24 + (q.p - f) * 1.2, 8, 3)
				q.b = nil
			end
		end
	end)
	C:at(2.95, function()
		C:sound("heavy.hit", f)
		C:shake(0.4)
	end)
	show(C, 3.55, { ground = false })
end

-- ══ THE THIRD STRIKE ═════════════════════════════════════════════════════════════════════
-- Lightning at the far end of the room. Lightning half way. You know where the next one is.
S.storm = function(C)
	local H, f = C.H, C.foot
	local air = C.info.hover or 0
	C:hide(function()
		return 0
	end)
	C:move(0, 0.01, C:feet(V(0, H * 0.3, 0)))
	C:pose(0, 0.01, { WingR = rz(-50), WingL = rz(50), ArmR = rx(60) * rz(-20), ArmL = rx(60) * rz(20), Head = rx(-30), Torso = rx(-24), Body = rx(-10) })
	C:still(0, 2.5)
	C:move(2.7, 3.3, CFrame.identity, "smooth")
	C:pose(2.6, 3.0, { WingR = rz(40), WingL = rz(-40), Head = rx(0), Torso = rx(2), ArmR = rz(50), ArmL = rz(-50) }, "out")
	C:pose(3.5, 3.75, ROAR, "out")
	C:pose(4.3, 4.6, {}, "smooth")
	local hits = { { 0.45, C:p(-1.2, 1.0, 0) }, { 1.15, C:p(-0.6, -0.7, 0) }, { 1.95, f } }
	C:shot(1.55, C:out(1.3, 0.2, 0.16), C:out(1.2, 0.16, 0.17), C:p(-0.6, 0.1, 0.4), C:p(-0.3, 0, 0.45), { ease = "linear", fov = { 62, 56 } })
	C:shot(1.05, C:out(1.12, -0.35, 0.09), C:out(1.06, -0.3, 0.12), C:p(0, 0, 0.4 + air / H), C:p(0, 0, 0.55 + air / H), { ease = "out", fov = { 56, 54 } })
	C:shot(1.6, C:out(1.25 + air / H * 0.4, 0.3, 0.12), C:out(1.1 + air / H * 0.4, 0.22, 0.16), C:p(0, 0, 0.5 + air / H), C:p(0, 0, 0.6 + air / H), { ease = "out", fov = { 60, 55 } })
	C:finish(3.6)
	local flash = 0
	C.each = function(t: number, dt: number)
		flash = math.max(0, flash - dt * 5)
		C:lights((if t < 2.0 then 0.12 else 0.12 + 0.88 * clamp01((t - 2.4) / 0.7)) + flash * 1.5)
	end
	grade(C, { { 0, -0.1, -0.3, 0.24, rgb(186, 200, 240), 0.6 }, { 1.9, -0.1, -0.3, 0.26, rgb(186, 200, 240), 0.6 }, { 2.7, 0, -0.05, 0.14, WHITE, 0.2 } })
	C:at(0, function()
		C:sound("wind.big", f)
	end)
	for i, h in hits do
		C:at(h[1], function()
			flash = 1
			local top = h[2] + UP * (H * 2.4) + C.side * (H * 0.3)
			for _ = 1, if C.low then 1 else i do
				C:fx("bolt", top, h[2], { width = 0.5 + i * 0.25, life = 0.3, color = C.hue })
			end
			C:fx("core", h[2] + UP, H * (0.2 + i * 0.12))
			C:sound(if i == 3 then "boss.crash" else "earth.crack", h[2])
			C:shake(0.16 * i)
			C:shards(h[2], 4 * i, H * 0.04, rgb(80, 82, 92), M.Slate, UP * 22, H * 0.1)
			if i == 3 then
				C:hide(nil)
				C:fx("blow", h[2], 5, { R = math.min(20, H * 0.8), quiet = true, frame = { C.model } })
			end
		end)
	end
	show(C, 3.6, { ground = false })
end

-- ══ AT WORK ══════════════════════════════════════════════════════════════════════════════
-- A hammer, slow and even. It has its back to you and a blade on the anvil. The hammer stops. The
-- blade was for you.
S.anvil = function(C)
	local H, f = C.H, C.foot
	C:move(0, 0.01, C:feet(V(0, 0, 0), ry(180)))
	local up, down = { Torso = rx(4), ArmR = rx(170), ArmL = rx(50), Head = rx(-18) }, { Torso = rx(-20), ArmR = rx(72), ArmL = rx(50), Head = rx(-24) }
	C:pose(0, 0.01, down)
	for i = 0, 2 do
		C:pose(0.1 + i * 0.6, 0.42 + i * 0.6, up, "smooth")
		C:pose(0.42 + i * 0.6, 0.55 + i * 0.6, down, "in")
	end
	C:pose(1.9, 2.2, up, "smooth")
	C:still(2.1, 2.7)
	C:pose(2.5, 2.8, with(up, { Head = ry(74), Torso = ry(18) }), "out")
	C:move(3.0, 3.55, CFrame.identity, "inOut")
	C:pose(3.0, 3.55, { Torso = rx(-10), ArmR = rx(40) * rz(20), Head = rx(-4) }, "inOut")
	C:pose(3.8, 4.05, with(ROAR, { ArmR = rx(120) * rz(30) }), "out")
	local iron, hot = rgb(58, 58, 68), rgb(255, 140, 60)
	local at = C:p(-0.42, 0, 0)
	local cf = CFrame.lookAt(at, f)
	-- (an anvil: a wide foot, a narrow waist, a face with a horn on one end)
	for _, q in {
		{ V(H * 0.3, H * 0.07, H * 0.22), F(0, H * 0.035, 0), 0.4 },
		{ V(H * 0.17, H * 0.14, H * 0.13), F(0, H * 0.14, 0), 0.3 },
		{ V(H * 0.34, H * 0.1, H * 0.17), F(-H * 0.02, H * 0.26, 0), 0 },
	} do
		called("Anvil", C:block(q[1], cf * q[2], iron:Lerp(rgb(30, 30, 34), q[3]), M.Metal))
	end
	C:block(V(H * 0.12, H * 0.08, H * 0.2), cf * F(H * 0.25, H * 0.27, 0) * ry(90) * rz(180), iron, M.Metal, "WedgePart")
	local blade = C:block(V(H * 0.62, H * 0.018, H * 0.06), cf * F(H * 0.06, H * 0.34, 0), hot, M.Neon)
	C:shot(1.75, C:out(1.3, 0.55, 0.12), C:out(1.12, 0.46, 0.13), C:p(-0.1, 0, 0.42), C:p(-0.1, 0, 0.42), { ease = "linear", fov = { 48, 44 } })
	C:shot(1.15, C:p(-1.05, 0.5, 0.4), C:p(-0.98, 0.44, 0.42), C:p(-0.1, 0, 0.66), C:p(-0.05, 0, 0.68), { ease = "smooth", fov = { 50, 46 } })
	C:shot(1.9, C:out(1.08, -0.2, 0.09), C:out(0.95, -0.14, 0.14), C:p(0, 0, 0.55), C:p(0, 0, 0.62), { ease = "out", fov = { 60, 53 } })
	C:finish(3.9)
	local heat = 1
	C.each = function(t: number, dt: number)
		heat = math.max(0.4, heat - dt * 0.8)
		if blade then
			blade.Color = rgb(120, 30, 20):Lerp(rgb(255, 196, 110), heat)
		end
		if C.key then
			C.key.Brightness = 1 + heat * 2.4
		end
		C:lights(if t < 2.9 then 0.35 else 0.35 + 0.65 * clamp01((t - 3) / 0.6))
	end
	grade(C, { { 0, -0.05, -0.1, 0.18, rgb(255, 224, 200), 0.5 }, { 2.9, -0.04, -0.1, 0.18, rgb(255, 226, 204), 0.45 }, { 3.6, 0, 0, 0.13, WHITE, 0.2 } })
	C:at(0, function()
		C.key = C:lamp(at + UP * (H * 0.5), hot, H * 1.7, 2)
	end)
	for i = 0, 2 do
		C:at(0.55 + i * 0.6, function()
			heat = 1.3
			C:sound("metal.clang", at)
			C:shake(0.12)
			C:fx("sparks", at + UP * (H * 0.36), H * 0.4)
		end)
	end
	C:at(2.55, function()
		C:sound("boss.growl", f)
	end)
	show(C, 3.9)
end

-- ══ DOWN THE THREAD ══════════════════════════════════════════════════════════════════════
-- One thread, lit along its edge, all the way up into the dark. Something is coming down it, and
-- has eight ways to stop.
S.thread = function(C)
	local H, f = C.H, C.foot
	local spot = C:spot("Ceiling")
	local high = math.clamp((if spot then spot.Position.Y - C.floor else C:room(f + UP * 2, UP, 90) + 2), H * 1.6, H * 4.5)
	local curl = { Body = rx(4), Abdomen = rx(20) }
	local open = { Body = rx(-8), Abdomen = rx(-26) }
	for i = 1, 4 do
		curl["LegR" .. i], curl["LegL" .. i] = rz(-52), rz(52)
		open["LegR" .. i], open["LegL" .. i] = rz(16), rz(-16)
	end
	local function hung(u: number, spin: number): CFrame
		return C:feet(V(0, high * u, 0), ry(spin) * rx(180))
	end
	C:move(0, 0.01, hung(1.05, 0))
	C:pose(0, 0.01, curl)
	C:move(0.3, 2.3, hung(0.42, 200), "smooth")
	C:pose(1.7, 2.3, open, "smooth")
	C:move(2.62, 2.95, IDENT, "in")
	C:pose(2.62, 2.9, { Body = rx(6) }, "out")
	C:pose(2.95, 3.1, with(curl, { Body = rx(-6) }), "out")
	C:pose(3.4, 3.7, with(open, { Body = rx(22) }), "out")
	C:pose(4.2, 4.6, {}, "smooth")
	local silk = C:block(V(0.12, high, 0.12), F(f + UP * (high * 0.5)), rgb(226, 230, 240), M.Neon, nil, 0.35)
	-- the last one it caught, still up there
	local cocoon = C:p(0.1, 0.8, 0) + UP * (high * 0.42)
	C:round(V(H * 0.2, H * 0.44, H * 0.2), F(cocoon), rgb(206, 208, 214), M.Fabric)
	called("Thread", C:block(V(0.1, high * 0.5, 0.1), F(cocoon + UP * (high * 0.25)), rgb(206, 208, 214), M.Fabric))
	-- (a blade still in its hand: it comes to a point)
	C:block(V(0.12, 3.2, 0.34), F(cocoon + V(0, -H * 0.2, 0)) * rz(14) * rx(180), rgb(150, 158, 172), M.Metal, "WedgePart")
	C:shot(1.3, C:out(0.9, 0.3, 0.1), C:out(0.9, 0.26, 0.12), C:p(0, 0, 0.2), f + UP * (high * 0.75), { ease = "inOut", fov = { 56, 48 } })
	C:shot(1.3, C:out(1.0, 0.85, 0.3), C:out(0.95, 0.75, 0.3), f + UP * (high * 0.6), f + UP * (high * 0.42), { ease = "smooth", fov = { 56, 50 } })
	C:shot(0.75, C:out(1.2, 0.3, 0.07), C:out(1.15, 0.28, 0.08), f + UP * (high * 0.4), C:p(0, 0, 0.4), { ease = "in", fov = { 62, 60 } })
	C:shot(1.15, C:out(1.15, -0.16, 0.12), C:out(1.02, -0.12, 0.16), C:p(0, 0, 0.42), C:p(0, 0, 0.5), { ease = "out", fov = { 60, 55 } })
	C:finish(3.5)
	C.each = function(t: number)
		C:lights(if t < 2.7 then 0.3 else 0.3 + 0.7 * clamp01((t - 2.9) / 0.6))
		if silk and t > 2.62 then
			silk.Transparency = math.min(1, 0.35 + (t - 2.62) * 3)
		end
	end
	cold(C, 2.6, rgb(212, 220, 236))
	C:at(0, function()
		C.key = C:lamp(f + UP * (high * 0.45) + C.side * (H * 0.8) + C.front * (H * 0.5), rgb(198, 210, 240), H * 2.2, 1.6)
	end)
	for i = 0, 4 do
		C:at(0.5 + i * 0.4, function()
			C:sound("chain.clink", f + UP * high, { rank = 1, volume = 0.3 })
		end)
	end
	C:at(2.95, function()
		C:sound("boss.crash", f)
		C:shake(0.55)
		C:fx("blow", f, 4, { R = math.min(15, H * 0.6), quiet = true })
	end)
	show(C, 3.5, { ground = false })
end

-- ══ THE GLASS ════════════════════════════════════════════════════════════════════════════
-- Five of it, round you, all moving together. One of them blinks when it shouldn't.
S.mirror = function(C)
	local H, f = C.H, C.foot
	local panes = {}
	local n = if C.low then 3 else 5
	local h = H * 1.12
	for i = 1, n do
		local a = ((i - 1) / (n - 1) - 0.5) * pi * 0.95
		local p = f + (C.front * (1 - cos(a)) * 0.9 + C.side * sin(a)) * (H * 1.05) - C.front * (H * 0.1)
		local cf = CFrame.lookAt(p, C:p(1.1, 0, 0))
		local g = called("Mirror", C:block(V(H * 0.52, h, 0.2), cf * F(0, h / 2, 0), rgb(52, 58, 84), M.Glass, nil, 0.62))
		called("Mirror", C:block(V(H * 0.58, H * 0.05, 0.5), cf * F(0, h, 0), rgb(150, 124, 76), M.Metal))
		called("Mirror", C:block(V(H * 0.05, h, 0.5), cf * F(H * 0.28, h / 2, 0), rgb(150, 124, 76), M.Metal))
		called("Mirror", C:block(V(H * 0.05, h, 0.5), cf * F(-H * 0.28, h / 2, 0), rgb(150, 124, 76), M.Metal))
		-- (dark in each, and two lit eyes, at its height)
		called("Mirror", C:block(V(H * 0.5, h * 0.98, 0.1), cf * F(0, h / 2, 0.2), C.hue:Lerp(rgb(8, 8, 14), 0.88), M.SmoothPlastic))
		local eyes = {}
		for s = -1, 1, 2 do
			table.insert(eyes, C:round(V(H * 0.052, H * 0.022, 0.16), cf * F(s * H * 0.052, H * 0.8, -0.22) * A(0, 0, s * -0.3), C.info.glow or C.hue, M.Neon))
		end
		panes[i] = { g = g, cf = cf, eyes = eyes, real = i == math.ceil(n / 2) }
	end
	C:hide(function()
		return 0
	end)
	local back = -C.front * (H * 0.1)
	C:move(0, 0.01, C:stand(f + back, C.front))
	C:pose(0, 0.01, { ArmR = rx(20), ArmL = rx(20), Head = rx(-8) })
	C:still(0, 2.6)
	C:move(2.7, 3.4, IDENT, "smooth")
	walk(C, 2.7, 3.4, 2, 16)
	C:pose(3.7, 3.95, ROAR, "out")
	C:shot(1.6, C:p(1.1, -0.7, 0.4), C:p(1.15, 0.5, 0.42), C:p(0, 0.3, 0.6), C:p(0, -0.3, 0.6), { ease = "linear", fov = { 60, 58 } })
	C:shot(1.05, C:p(0.75, 0.06, 0.74), C:p(0.62, 0.04, 0.76), C:p(0, 0, 0.8), C:p(0, 0, 0.8), { ease = "out", fov = { 44, 38 } })
	C:shot(1.05, C:out(1.1, 0.45, 0.09), C:out(1.05, 0.4, 0.11), C:p(0, 0, 0.55), C:p(0, 0, 0.6), { ease = "smooth", fov = { 60, 56 } })
	C:shot(1.05, C:out(1.02, -0.18, 0.12), C:out(0.94, -0.14, 0.15), C:p(0, 0, 0.62), C:p(0, 0, 0.64), { ease = "out", fov = { 56, 52 } })
	C:finish(3.75)
	C.each = function(t: number)
		for _, p in panes do
			local shut = if p.real then t > 1.95 and t < 2.12 else t > 0.9 and t < 1.0
			for _, e in p.eyes do
				if e then
					e.Transparency = if shut or C.broke then 1 else 0
				end
			end
		end
		C:lights(if t < 2.6 then 0.35 else 0.35 + 0.65 * clamp01((t - 2.8) / 0.6))
	end
	cold(C, 2.6, rgb(210, 214, 244))
	C:at(0.2, function()
		C:sound("holy.chime", f)
	end)
	C:at(2.0, function()
		C:sound("boss.growl", f, { rank = 2, volume = 0.5 })
	end)
	C:at(2.65, function()
		C.broke = true
		C:hide(nil)
		local mid = panes[math.ceil(n / 2)]
		C:shards(mid.cf * V(0, H * 0.55, 0), 26, H * 0.07, rgb(170, 190, 220), M.Glass, C.front * 24 + UP * 8, H * 0.3, { wild = 14 })
		mid.g.Transparency = 1
		C:sound("frost.shatter", f)
		C:shake(0.45)
		C:fx("impactFrame", C:p(0, 0, 0.6), { C.model })
		C:fx("sparks", C:p(0.1, 0, 0.6), H * 0.6)
	end)
	show(C, 3.75, { ground = false })
end

-- ══ TOO BIG TO SEE ═══════════════════════════════════════════════════════════════════════
-- Dust jumps on the floor. Again. What comes down in front of you isn't a pillar; look up.
S.titan = function(C)
	local H, f, way = C.H, C.foot, -C.front
	local far = math.clamp(C:room(f + UP * (H * 0.3), way, H * 1.5) - C.R - 1, H * 0.15, H * 1.1)
	C:move(0, 0.01, C:stand(f + way * far, C.front))
	C:pose(0, 0.01, { LegR = rx(0) })
	-- (long steps, few of them; each is held)
	for i = 0, 2 do
		local s = if i % 2 == 0 then 1 else -1
		local t = 0.5 + i * 0.72
		C:pose(t, t + 0.34, { LegR = rx(34 * s), LegL = rx(-22 * s), Torso = rx(-4) * rz(4 * s), ArmR = rx(-18 * s), ArmL = rx(18 * s) }, "smooth")
		C:pose(t + 0.34, t + 0.5, { LegR = rx(8 * s), LegL = rx(-8 * s), Torso = rx(-7) * rz(2 * s) }, "in")
		C:move(t, t + 0.5, C:stand(f + way * (far * (1 - (i + 1) / 3)), C.front), "inOut")
	end
	C:pose(2.6, 2.9, {}, "smooth")
	C:pose(2.95, 3.35, { Torso = rx(-24), Head = rx(-26) }, "inOut")
	C:pose(3.75, 4.0, ROAR, "out")
	-- 1. the floor by your feet, a cup and a coin on it that jump
	local by = V(C.S.me.X, C.floor, C.S.me.Z) + C.side * 2.4
	local bits = {}
	for i = 1, 5 do
		table.insert(bits, { p = by + C.side * (i * 0.5 - 1.4) + C.front * ((i % 3) * 0.5), b = C:round(V(0.42, 0.26, 0.34) * (0.7 + i * 0.12), F(by), rgb(120, 118, 122), M.Slate) })
	end
	C:shot(1.2, by + C.front * 3.4 + UP * 1.0 + C.side * 1.2, by + C.front * 3 + UP * 0.9 + C.side * 1, by - C.front * 6 + UP * 1.4, by - C.front * 6 + UP * 2, { ease = "linear", fov = { 46, 46 } })
	-- 2. its foot, then all the way up it
	C:shot(1.75, C:out(0.62, 0.3, 0.04), C:out(0.72, 0.26, 0.05), C:p(-0.1, 0, 0.12), C:p(0, 0, 0.86), { ease = "inOut", fov = { 60, 70 } })
	-- 3. it bends down to see what you are
	C:shot(0.75, C:out(0.72, -0.1, 0.36), C:out(0.7, -0.08, 0.36), C:p(0.1, 0, 0.74), C:p(0.14, 0, 0.72), { ease = "out", fov = { 52, 48 } })
	C:shot(1.15, C:out(1.12, 0.3, 0.1), C:out(1.02, 0.24, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.62), { ease = "out", fov = { 60, 55 } })
	C:finish(3.85)
	local jump = 0
	C.each = function(t: number, dt: number)
		jump = math.max(0, jump - dt)
		for i, q in bits do
			if q.b then
				local k = jump / 0.35
				q.b.CFrame = F(q.p + UP * (0.12 + sin(k * pi) * (0.5 + i * 0.12))) * A(k * 3, i, k * 2)
			end
		end
		C:lights(if t < 2.6 then 0.55 else 0.55 + 0.45 * clamp01((t - 2.9) / 0.6))
	end
	cold(C, 2.6, rgb(220, 224, 236))
	for i = 0, 2 do
		C:at(1.0 + i * 0.72, function()
			jump = 0.35
			local at = f + way * (far * (1 - (i + 1) / 3)) + C.side * (H * 0.12 * (if i % 2 == 0 then 1 else -1))
			C:shake(0.3 + i * 0.15)
			C:sound("boss.quake", at)
			C:fx("ground", at, H * 0.28)
			C:fx("dust", at, H * 0.34)
		end)
	end
	C:at(0.35, function()
		jump = 0.3
		C:sound("boss.boom", f, { rank = 2, volume = 0.5 })
	end)
	show(C, 3.85, { shake = 0.65 })
end

-- ══ POURED ═══════════════════════════════════════════════════════════════════════════════
-- It isn't in the room. It's on the walls of the room, and it is coming down.
S.pour = function(C)
	local H, f = C.H, C.foot
	local goo = C.hue:Lerp(rgb(60, 70, 60), 0.35)
	pcall(function()
		local b = C.model:FindFirstChild("Body", true)
		goo = if b and b:IsA("BasePart") then b.Color else goo
	end)
	C:hide(function()
		return 0
	end)
	local drops = {}
	local n = if C.low then 6 else 18
	for i = 1, n do
		local a = i * 2.4
		local from = C:p(cos(a) * 1.35, sin(a) * 1.35, 1.0 + (i % 5) * 0.18)
		drops[i] = { from = from, a = a, t = 0.15 + (i % 6) * 0.17, s = H * (0.1 + (i % 4) * 0.035), b = C:round(V(1, 1, 1), F(from), goo, M.Glass, 0.12) }
	end
	local pool = C:round(V(1, 1, 1), F(f - UP * 4), goo, M.Glass, 0.08, "pool")
	C:move(0, 0.01, C:feet(V(0, -H * 0.5, 0)))
	C:move(2.35, 2.75, C:feet(V(0, H * 0.24, 0)), "out")
	C:move(2.75, 3.0, C:feet(V(0, -H * 0.06, 0)), "in")
	C:move(3.0, 3.3, IDENT, "out")
	C:pose(3.5, 3.8, ROAR, "out")
	C:shot(1.35, C:out(1.3, 0.3, 0.1), C:out(1.2, 0.26, 0.1), C:p(-0.3, 0, 0.8), C:p(-0.1, 0, 0.35), { ease = "smooth", fov = { 62, 56 } })
	C:shot(0.95, C:out(0.95, -0.3, 0.12), C:out(0.88, -0.26, 0.12), C:p(0, 0, 0.12), C:p(0, 0, 0.14), { ease = "linear", fov = { 50, 46 } })
	C:shot(1.0, C:out(1.15, 0.46, 0.06), C:out(1.1, 0.4, 0.1), C:p(0, 0, 0.25), C:p(0, 0, 0.5), { ease = "out", fov = { 62, 58 } })
	C:shot(1.15, C:out(1.15, -0.12, 0.13), C:out(1.03, -0.08, 0.17), C:p(0, 0, 0.45), C:p(0, 0, 0.5), { ease = "out", fov = { 58, 54 } })
	C:finish(3.55)
	C.each = function(t: number)
		local full = 0
		for _, d in drops do
			if d.b then
				local k = clamp01((t - d.t) / 1.1)
				local down = k * k
				local ground = clamp01((t - d.t - 1.1) / 0.45)
				full += ground / n
				local p = d.from:Lerp(V(d.from.X, C.floor + d.s * 0.3, d.from.Z), down):Lerp(f + UP * (d.s * 0.3), ground * ground)
				d.b.CFrame = F(p)
				d.b.Size = V(d.s * (1 - 0.3 * sin(k * pi)), d.s * (1 + 1.4 * sin(k * pi)) * (1 - 0.6 * ground), d.s * (1 - 0.3 * sin(k * pi)))
				d.b.Transparency = if ground >= 1 then 1 else 0.12
			end
		end
		if pool then
			local gone = clamp01((t - 2.4) / 0.4)
			local w = C.R * 2.1 * full
			pool.CFrame = F(f + UP * 0.1)
			pool.Size = V(w * (1 - gone * 0.4), math.max(0.1, H * 0.16 * full * (1 + 0.2 * sin(t * 14)) * (1 - gone)), w * (1 - gone * 0.4))
			pool.Transparency = 0.08 + gone * 0.92
		end
		C:lights(if t < 2.3 then 0.5 else 0.5 + 0.5 * clamp01((t - 2.4) / 0.6))
	end
	cold(C, 2.3, rgb(220, 230, 218))
	for i = 0, 3 do
		C:at(0.9 + i * 0.32, function()
			C:sound("water.splash", f, { rank = 1, volume = 0.4 })
		end)
	end
	C:at(2.35, function()
		C:hide(nil)
		C:sound("water.burst", f)
		C:shards(f + UP, 14, H * 0.05, goo, M.Glass, UP * 24, C.R * 0.6)
		C:fx("ring", f, H * 0.9)
	end)
	C:at(3.0, function()
		C:sound("water.boom", f)
		C:shake(0.4)
	end)
	show(C, 3.55, { ground = false })
end

-- ══ THE WHITEOUT ═════════════════════════════════════════════════════════════════════════
-- Snow, sideways. A shape in it. A gust: nothing. The next gust, and it is much nearer.
S.snowdrift = function(C)
	local H, f, way = C.H, C.foot, -C.front
	local far = math.clamp(C:room(f + UP * (H * 0.4), way, H * 1.8) - C.R - 1, H * 0.3, H * 1.6)
	local stand = { Torso = rx(-14), Head = rx(-14), ArmR = rx(10) * rz(12), ArmL = rx(10) * rz(-12) }
	C:move(0, 0.01, C:stand(f + way * far, C.front, ry(20)))
	C:pose(0, 0.01, stand)
	C:still(0, 1.7)
	C:move(1.72, 1.73, C:stand(f + way * (far * 0.45) + C.side * (H * 0.4), C.front))
	C:pose(1.72, 1.73, with(stand, { LegR = rx(24), LegL = rx(-18), ArmL = rx(34) }))
	C:still(1.74, 2.7)
	C:move(2.72, 2.73, IDENT)
	C:pose(2.72, 2.73, with(stand, { Torso = rx(-26), Body = rx(-8), ArmR = rx(150) * rz(16) }))
	C:pose(3.15, 3.3, { Torso = rx(-32), ArmR = rx(50) * rz(6), Body = rx(-12), Head = rx(6) }, "in")
	C:pose(3.6, 3.85, ROAR, "out")
	-- the drift: streaks across the lens, and sheets of white further back
	local flakes = {}
	for i = 1, if C.low then 14 else 40 do
		table.insert(flakes, { u = C.rng:NextNumber(), y = C.rng:NextNumber(0.02, 1.1), d = C.rng:NextNumber(0.1, 1.25), v = C.rng:NextNumber(0.9, 1.7), b = C:block(V(0.07, 0.07, H * 0.06), F(f), rgb(236, 244, 255), M.Neon, nil, 0.25) })
	end
	local sheets = {}
	for i = 1, if C.low then 2 else 4 do
		sheets[i] = C:bank(V(H * 5, H * 1.9, 2), CFrame.lookAt(C:p(0.75 - i * 0.42, 0, 0.8), C:p(3, 0, 0.8)), rgb(206, 220, 238), { speed = H * 1.4 })
	end
	C:shot(1.72, C:out(1.05, 0.1, 0.12), C:out(0.98, 0.08, 0.13), f + way * far + UP * (H * 0.55), f + way * far + UP * (H * 0.55), { ease = "linear", fov = { 46, 42 } })
	C:shot(1.0, C:out(1.0, 0.22, 0.1), C:out(0.94, 0.18, 0.12), C:p(-0.1, 0, 0.55), C:p(0, 0, 0.58), { ease = "linear", fov = { 56, 52 } })
	C:shot(1.9, C:out(1.5, -0.24, 0.07), C:out(1.36, -0.18, 0.12), C:p(0, 0, 0.6), C:p(0, 0, 0.74), { ease = "out", fov = { 62, 56 } }) -- (it stands up: room over its head)
	C:finish(3.7)
	C.each = function(t: number)
		-- (a gust is thickest at 1.72 and 2.72, when it changes place)
		local gust = math.max(0, 1 - math.abs(t - 1.72) * 3.4, 1 - math.abs(t - 2.72) * 3.4)
		local calm = clamp01((t - 3.0) / 0.5)
		for i, b in sheets do
			if b then
				b.thick((0.2 + 0.72 * gust) * (1 - calm) * (if i == 1 then 0.9 else 0.8))
			end
		end
		for _, q in flakes do
			if q.b then
				local u = (q.u + t * q.v * (0.5 + gust)) % 1
				q.b.CFrame = CFrame.lookAt(C:p(q.d, (0.5 - u) * 2.6, q.y - u * 0.12), C:p(q.d, (0.5 - u) * 2.6 - 1, q.y - u * 0.12 - 0.06))
				q.b.Transparency = 0.25 + 0.75 * calm
			end
		end
		C:lights(if t < 2.8 then 0.6 else 0.6 + 0.4 * clamp01((t - 2.9) / 0.6))
	end
	cold(C, 2.8, rgb(214, 226, 246))
	C:at(0, function()
		C:sound("wind.big", f)
	end)
	for _, t in { 1.62, 2.62 } do
		C:at(t, function()
			C:sound("wind.burst", f)
			C:shake(0.12)
		end)
	end
	C:at(3.28, function()
		C:sound("frost.cracks", f)
		C:sound("heavy.hit", f)
		C:shake(0.45)
		C:fx("blow", C:p(0.32, 0.12, 0), 4, { R = math.min(14, H * 0.5), spikes = "ice", quiet = true })
	end)
	show(C, 3.7, { ground = false })
end

-- the ones that belong to one boss only
do
	local own = script.Parent:FindFirstChild("BossStagingsOwn")
	if own then
		(require(own :: any) :: any)(S, { with = with, walk = walk, grade = grade, cold = cold, show = show, remains = remains, ROAR = ROAR })
	end
	local measure = script.Parent:FindFirstChild("MeasureScenes")
	if measure then
		(require(measure :: any) :: any).stagings(S, { grade = grade, show = show })
	end
	local debt = script.Parent:FindFirstChild("DebtScenes")
	if debt then
		(require(debt :: any) :: any).stagings(S, { grade = grade, show = show })
	end
	local kings = script.Parent:FindFirstChild("KingScenes") -- (and act 3's)
	if kings then
		(require(kings :: any) :: any).stagings(S, { grade = grade, show = show })
	end
	local climb = script.Parent:FindFirstChild("ClimbScenes") -- (and act 4's)
	if climb then
		(require(climb :: any) :: any).stagings(S, { grade = grade, show = show })
	end
	local steppe = script.Parent:FindFirstChild("SteppeScene") -- (and the Hollow Rider's)
	if steppe then
		(require(steppe :: any) :: any)(S, { grade = grade, show = show, with = with, walk = walk, ROAR = ROAR })
	end
	local away = script.Parent:FindFirstChild("GotAwayScenes") -- (and the one that got away's)
	if away then
		(require(away :: any) :: any)(S, { grade = grade, show = show })
	end
	local carnival = script.Parent:FindFirstChild("CarnivalScenes") -- (and the Night Carnival's host's)
	if carnival then
		(require(carnival :: any) :: any).stagings(S, { grade = grade, show = show })
	end
	local edge = script.Parent:FindFirstChild("SteppeEdgeScenes") -- (and the Hollow Steppe's last)
	if edge then
		(require(edge :: any) :: any).stagings(S, { grade = grade, show = show })
	end
end

return S
