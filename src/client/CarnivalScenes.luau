--!nocheck
--[[
	THE LAST GUEST, FILMED (BitLeveling, client). The host of the Night Carnival's last show, on the same kit as every
	boss (client/BossSet; client/BossStagings, BossPhases and LastBlow ask here):

		CarnivalScenes.stagings(S, help)   S.seat: a brass seat number rolls over the floor and lies down at the only
		                                   empty chair. Red cloth unfolds out of its shadow. A smile snaps shut
		CarnivalScenes.phases(W, help)     W.fans: it bows, two catches lift, and its cloak is two paper wings
		                                   W.split: the smile has a seam; it opens, and there is nobody behind it
		CarnivalScenes.falls(D)            D.encore: down on one knee, the fans fold, the staff goes down, and it bows till
		                                   its crown touches the floor. What is left is a chair with a folded coat on it

	How its fans and its face stand in each act is the model's own `Act` (server/HunterLive/CarnivalGuest, client/CarnivalAnim):
	a scene only moves its limbs over that, and films it.
]]
local Scenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local IDENT = CFrame.identity
local WINE, RED, BRASS, WOOD, PAGE, TEAL, INK = rgb(101, 40, 79), rgb(196, 48, 70), rgb(214, 152, 72), rgb(78, 52, 50), rgb(255, 240, 205), rgb(90, 255, 242), rgb(25, 23, 46)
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
local function ease(k: number): number
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end
local function out(k: number): number
	k = clamp01(k)
	return 1 - (1 - k) ^ 3
end

-- how its fans and its face stand while this is filmed (client/CarnivalAnim; nil: as it really is)
local function act(C: any, n: number?)
	pcall(function()
		C.model:SetAttribute("ActHeld", n)
	end)
end

-- a folding chair with a red seat, `s` studs to the seat. cf: on the floor in its middle, its front toward -Z
local function chair(C: any, cf: CFrame, s: number): any
	local list = {
		{ "egg", V(s * 1.06, s * 0.2, s * 1.02), F(0, s, 0), RED, M.Fabric },
		{ "rod", V(s * 1.04, s * 0.09, s * 0.09), F(0, s * 0.9, -s * 0.42), WOOD, M.Wood },
		{ "rod", V(s * 1.04, s * 0.09, s * 0.09), F(0, s * 0.9, s * 0.4), WOOD, M.Wood },
		{ "egg", V(s * 1.05, s * 0.56, s * 0.16), F(0, s * 1.82, s * 0.56) * rx(8), RED, M.Fabric },
	}
	for k = -1, 1, 2 do
		table.insert(list, { "rod", V(s * 2.22, s * 0.09, s * 0.09), F(k * s * 0.52, s * 1.06, s * 0.16) * rx(-20) * rz(90), WOOD, M.Wood })
		table.insert(list, { "rod", V(s * 1.26, s * 0.08, s * 0.08), F(k * s * 0.46, s * 0.5, 0) * rx(42) * rz(90), WOOD, M.Wood })
		table.insert(list, { "ball", V(1, 1, 1) * s * 0.13, F(k * s * 0.52, s * 2.1, s * 0.54), BRASS, M.Metal, true })
	end
	table.insert(list, { "rod", V(s, s * 0.07, s * 0.07), F(0, s * 0.22, s * 0.36), WOOD, M.Wood, true })
	return C:thing(cf, list, "Chair")
end
-- a coat folded over the seat of it, a pair of gloves on top
local function folded(C: any, cf: CFrame, s: number): any
	return C:thing(cf, {
		{ "egg", V(s * 0.94, s * 0.26, s * 0.84), F(0, s * 1.1, 0), WINE, M.Fabric },
		{ "egg", V(s * 0.86, s * 0.2, s * 0.74), F(s * 0.02, s * 1.22, 0) * ry(4), RED, M.Fabric },
		{ "egg", V(s * 0.3, s * 0.08, s * 0.44), F(-s * 0.12, s * 1.33, -s * 0.06) * ry(14), PAGE, M.Fabric },
		{ "egg", V(s * 0.3, s * 0.08, s * 0.44), F(s * 0.14, s * 1.34, -s * 0.04) * ry(-20), PAGE, M.Fabric },
	}, "FoldedCoat")
end

-- ══ ITS WAY IN ═══════════════════════════════════════════════════════════════════════════
function Scenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	S.seat = function(C)
		local H, f = C.H, C.foot
		local s = 3.1 -- (a chair for people: what comes out of its shadow is not)
		local facing = CFrame.fromMatrix(f, C.front:Cross(UP), UP, -C.front)
		local seat = chair(C, facing, s)
		-- the number: a brass disc, rolling on its edge, right up to the chair's feet, where it lies down
		local r = 1.05
		local to = f + C.front * (s * 1.5)
		local come = (C.front * (H * 1.75) + C.side * (H * 0.34)).Unit
		-- (from as far off as the floor is level: the lens rides right behind it)
		local far = C:room(f + UP * 1.3, come, H * 1.75 + 9) - 9
		local from = f + come * math.max(far, s * 3)
		local coin = C:thing(F(from), {
			{ "rod", V(0.26, r * 2, r * 2), IDENT, BRASS, M.Metal },
			{ "rod", V(0.3, r * 1.56, r * 1.56), IDENT, rgb(120, 78, 40), M.Metal },
			{ "rod", V(r * 0.92, 0.34, r * 0.17), F(0, 0, 0) * rz(90), PAGE, M.Metal },
			{ "rod", V(r * 0.4, 0.34, r * 0.17), F(0, r * 0.32, r * 0.13) * rx(48) * rz(90), PAGE, M.Metal, true },
		}, "SeatNumber")
		local ROLL, LIE = 1.45, 1.95
		-- the cloth: long strips of red and wine, flat under the chair, that stand up round it and hang from its shoulders
		local strips = {}
		local n = if C.low then 6 else 12
		for i = 1, n do
			local a = i / n * 2 * pi
			strips[i] = { a = a, u = (i % 4) * 0.05, b = C:round(V(H * 0.1, H * 0.02, H * 0.3), F(f), if i % 2 == 0 then RED else WINE, M.Fabric) }
		end
		local RISE, UPT, SMILE = 2.3, 3.2, 4.15
		C:hide(function()
			return 0
		end)
		C:pose(0, 0.01, { Torso = rx(-42), Head = rx(-30), LegL = rx(40), LegR = rx(40), ArmR = rx(20), ArmL = rx(40), MaskL = ry(30), MaskR = ry(-30) })
		C:pose(RISE + 0.3, UPT, { Torso = rx(-4), Head = rx(-34), ArmR = rx(8) * rz(10), ArmL = rx(12), MaskL = ry(26), MaskR = ry(-26) }, "inOut")
		C:pose(UPT + 0.1, SMILE - 0.05, { Torso = rx(4), Head = rx(-2), ArmR = rx(10) * rz(12), ArmL = rx(14) * rz(-10), MaskL = ry(22), MaskR = ry(-22) }, "smooth")
		C:pose(SMILE - 0.05, SMILE + 0.06, { Torso = rx(5), Head = rx(3), ArmR = rx(12) * rz(14), ArmL = rx(14) * rz(-12) }, "in")
		C:still(0, SMILE + 0.4)
		-- 1. along the floor, right behind the number
		local back = (from - to).Unit
		C:shot(1.15, from + back * 6.4 + UP * 1.5 + C.side * 1.2, to + back * 7.4 + UP * 1.7 + C.side * 0.8, from + UP * 1.2, to + UP * 2, { ease = "smooth", fov = { 50, 44 }, roll = { -2, 0 } })
		-- 2. from right over it: one chair in a ring, and nobody in it
		C:shot(0.9, f + UP * (H * 0.86) + C.front * (H * 0.06), f + UP * (H * 0.66) + C.front * (H * 0.05), f + C.front * 1.5, f + C.front * 1, { ease = "smooth", fov = { 54, 48 }, roll = { 0, 9 } })
		-- 3. from behind the chair, through its back, at you; the cloth goes up on both sides of the picture
		C:shot(0.85, f - C.front * (s * 3.6) + UP * (s * 1.5), f - C.front * (s * 2.4) + UP * (s * 2), f + C.front * (H * 0.5) + UP * (s * 1.4), f + C.front * (H * 0.6) + UP * (s * 2.2), { ease = "in", fov = { 56, 62 }, keep = true })
		-- 4. boots to crown
		C:shot(1.55, C:out(0.95, 0.2, 0.08), C:out(1.02, 0.12, 0.3), C:p(0, 0, 0.12), C:p(0, 0, 0.8), { ease = "inOut", fov = { 54, 46 } })
		C:finish(4.45)
		C.each = function(t: number)
			-- the number: it rolls, slows, goes round once and lies down
			local k = clamp01(t / ROLL)
			local p = from:Lerp(to, 1 - (1 - k) ^ 1.5)
			local turn = (p - from).Magnitude / r
			local lie = ease((t - ROLL) / (LIE - ROLL))
			local wob = (1 - lie) * clamp01((t - ROLL) * 4) * sin(t * 26) * 0.2
			local dir = (to - from).Unit
			local on = CFrame.fromMatrix(p + UP * (r * cos(lie * 1.5) + 0.14 * lie), dir:Cross(UP), UP, -dir)
			C:put(coin, on * A(0, wob * 3, lie * pi / 2 + wob) * A(-turn, 0, 0))
			-- the cloth
			for _, q in strips do
				if q.b then
					local up = out((t - RISE - q.u) / 0.8)
					local gone = clamp01((t - UPT - 0.1) / 0.45)
					local d = C.front * cos(q.a) + C.side * sin(q.a)
					local len = H * (0.1 + 0.62 * up)
					local tip = f + d * (H * (0.2 - 0.06 * up)) + UP * (H * 0.62 * up)
					local foot = f + d * (H * (0.05 + 0.13 * up)) + UP * 0.12
					local way = tip - foot
					way = if way.Magnitude > 0.05 then way.Unit else d
					q.b.Size = V(H * (0.05 + 0.09 * up), H * 0.022, len)
					q.b.CFrame = CFrame.lookAt((tip + foot) / 2, (tip + foot) / 2 + way, d) * A(0, 0, sin(t * 5 + q.a * 3) * 0.12)
					q.b.Transparency = if t < RISE - 0.35 then 1 else max(1 - clamp01((t - RISE + 0.35) / 0.3), gone)
				end
			end
			-- it comes out of the cloth from the floor up; the chair is gone under it
			if t < UPT + 0.35 then
				local k2 = clamp01((t - RISE - 0.35) / 0.95)
				C:hide(function(part)
					return clamp01(k2 * 1.7 - (part.CFrame.Position.Y - C.floor) / H * 0.7)
				end)
			elseif C.hidden then
				C:hide(nil)
			end
			C:see(seat, 1 - clamp01((t - RISE - 0.5) / 0.35))
			C:see(coin, 1 - clamp01((t - RISE - 0.6) / 0.35))
			C:eyes(if t < SMILE - 0.3 then 0 else clamp01((t - SMILE + 0.3) / 0.1))
			-- (three lamps at the edge of the ring, up at the tap of its staff)
			C:lights(if t < SMILE + 0.35 then 0.16 else 0.16 + 0.84 * clamp01((t - SMILE - 0.35) / 0.2))
			if C.key then
				C.key.Brightness = if t < UPT then 2.4 else 2.4 * (1 - clamp01((t - UPT) / 0.8))
			end
		end
		grade(C, { { 0, -0.05, -0.15, 0.16, rgb(255, 226, 196), 0.5 }, { RISE, -0.05, -0.1, 0.2, rgb(255, 214, 200), 0.55 }, { SMILE + 0.4, 0, 0, 0.13, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(f + UP * (H * 0.55) + C.front * 3, rgb(255, 206, 140), H * 1.6, 2.4)
			C:sound("chain.clink", from, { rank = 1, volume = 0.4 })
		end)
		for i = 1, 6 do
			C:at(i * 0.24, function()
				C:sound("chain.clink", from:Lerp(to, i / 7), { rank = 1, volume = 0.35 })
			end)
		end
		C:at(LIE, function()
			C:sound("bell.ring", to, { rank = 1, volume = 0.5 })
		end)
		C:at(RISE, function()
			C:sound("flier.flap", f)
			C:sound("wind.suck", f, { rank = 2, volume = 0.6 })
		end)
		C:at(SMILE, function()
			C:sound("wood.smack", C:p(0, 0, 0.8))
			C:shake(0.12)
			C:fx("sparks", C:p(0.1, 0, 0.74), H * 0.12)
		end)
		C:at(SMILE + 0.25, function()
			C:sound("bell.ring", f)
		end)
		show(C, 4.45, { loud = 1.1, ground = false })
	end
end

-- ══ IT CHANGES ═══════════════════════════════════════════════════════════════════════════
function Scenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	local LEN, HOME = 3.0, 0.7
	-- ITS CLOAK IS PAPER. It bows; behind it two catches lift, and what hung down its back stands up, rib by rib
	W.fans = function(C)
		local H, T = C.H, 1.2
		C:pose(0, 0.4, { Torso = rx(-34), LegL = rx(34), LegR = rx(34), Head = rx(-18), ArmL = rx(60) * ry(-50), ArmR = rx(8) * rz(24) }, "out")
		C:pose(T - 0.35, T + 0.1, { Torso = rx(9), LegL = rx(-9), LegR = rx(-9), Head = rx(10), ArmL = rx(20) * rz(-64), ArmR = rx(16) * rz(40) }, "out")
		C:pose(T + 0.9, T + 1.25, { Torso = rx(-4), LegL = rx(4), LegR = rx(4), Head = rx(-2), ArmL = rx(14) * rz(-26), ArmR = rx(8) * rz(14) }, "inOut")
		C:pose(LEN - 0.55, LEN - 0.05, {}, "inOut")
		-- round behind the bow; up as they open; and the whole of it, from low
		C:shot(0.85, C:out(-0.5, 0.95, 0.5), C:out(-0.95, 0.42, 0.62), C:p(-0.1, 0, 0.5), C:p(-0.1, 0, 0.56), { ease = "smooth", fov = { 50, 46 }, roll = { -4, 0 } })
		C:shot(0.55, C:out(-1.0, 0.2, 0.42), C:out(-1.15, -0.1, 0.8), C:p(0, 0, 0.55), C:p(0, 0, 0.7), { ease = "out", fov = { 60, 66 }, roll = { 0, 5 } })
		C:frame(LEN - HOME - 1.4, { what = "whole", yaw = -24, up = -0.34, fill = 0.74, off = 0.24 }, { what = "whole", yaw = -16, up = -0.28, fill = 0.66, off = 0.34 }, { ease = "outExpo", fov = { 54, 58 }, roll = { 4, 0 } })
		C:finish(T + 0.35, { plain = true, back = HOME })
		hush(C, T)
		heat(C, T, rgb(255, 200, 130))
		act(C, 1)
		C:at(T - 0.28, function()
			act(C, 2)
		end)
		C:at(LEN - 0.1, function()
			act(C, nil)
		end)
		for i = 0, 1 do
			C:at(0.35 + i * 0.22, function()
				C:sound("metal.clang", C:p(-0.1, 0, 0.56), { rank = 1, volume = 0.55 })
				C:fx("sparks", C:p(-0.12, (i - 0.5) * 0.2, 0.56), H * 0.12)
			end)
		end
		-- (what it sheds: programs, all over the house)
		local leaves = {}
		for i = 1, if C.low then 10 else 30 do
			local a = i * 2.4
			leaves[i] = { a = a, u = i / 30, v = C.rng:NextNumber(0.6, 1.3), b = C:page(V(H * 0.05, 0.05, H * 0.07), if i % 3 == 0 then RED else PAGE) }
			C:see(leaves[i].b, 0)
		end
		local prev = C.each
		C.each = function(t: number, dt: number)
			if prev then
				prev(t, dt)
			end
			for _, q in leaves do
				local k = (t - T + 0.25) / (1.5 * q.v)
				if q.b and k > 0 then
					local far = H * (0.16 + 0.8 * out(k))
					local at = C.foot + (C.front * cos(q.a) + C.side * sin(q.a)) * far + UP * (H * (0.62 + 0.3 * sin(q.a * 3) + 0.25 * k - 0.75 * k * k))
					C:put(q.b, F(at.X, max(C.floor + 0.1, at.Y), at.Z) * A(t * 3 * q.v, q.a + t * 2, t * 2.4))
					C:see(q.b, clamp01(k * 6) * (1 - clamp01((t - LEN + 0.5) / 0.4)))
				end
			end
		end
		burst(C, T, function()
			C:sound("flier.flap", C.foot)
			C:sound("wind.big", C.foot)
		end)
	end
	-- THE SEAM. Close on its smile; it opens like a cupboard. Three small lights look out of the dark behind it
	W.split = function(C)
		local H, T = C.H, 1.25
		C:pose(0, 0.35, { Head = rx(-6), Torso = rx(-6), ArmL = rx(70) * ry(-30), ArmR = rx(10) }, "out")
		C:pose(0.4, T - 0.05, { Head = rx(4) * rz(-9), Torso = rx(-3), ArmL = rx(104) * ry(-30), ArmR = rx(10) }, "inOut")
		C:pose(T - 0.05, T + 0.14, { Head = rx(8) * rz(4), Torso = rx(6), Jaw = rx(16), ArmL = rx(30) * rz(-60), ArmR = rx(20) * rz(46) }, "out")
		C:pose(T + 0.8, T + 1.2, { Head = rx(-4), Torso = rx(-6), Jaw = rx(4), ArmL = rx(20) * rz(-20), ArmR = rx(10) * rz(12) }, "inOut")
		C:pose(LEN - 0.55, LEN - 0.05, {}, "inOut")
		C:frame(T, { what = "face", yaw = 9, up = -0.03, fill = 0.72 }, { what = "face", yaw = 2, up = -0.02, fill = 1.15 }, { ease = "in", fov = { 42, 32 }, roll = { -3, 0 } })
		C:frame(LEN - HOME - T, { what = "face", yaw = -14, up = -0.12, fill = 0.6 }, { what = "whole", yaw = -20, up = -0.34, fill = 0.7, off = 0.3 }, { ease = "outExpo", fov = { 50, 58 }, roll = { 5, 0 } })
		C:finish(T + 0.12, { plain = true, back = HOME })
		act(C, 2)
		C:at(T - 0.12, function()
			act(C, 3)
		end)
		C:at(LEN - 0.1, function()
			act(C, nil)
		end)
		-- (everything goes out but what looks at you)
		C.each = function(t: number)
			C:lights(if t < T then max(0.05, 1 - t / 0.4) else 0.05 + 0.95 * clamp01((t - T - 0.5) / 0.5))
			C:eyes(if t < T - 0.5 then 0.25 else clamp01((t - T + 0.5) / 0.4))
			if C.cold then
				C.cold.Brightness = 5 * clamp01((t - T + 0.4) / 0.35) * (1 - clamp01((t - LEN + 0.7) / 0.5))
			end
		end
		C.P.grade = function(t: number)
			t /= (C.P.scaled or 1)
			local k = clamp01(t / 0.3) * (1 - clamp01((t - T - 0.4) / 0.6))
			return { bri = -0.1 * k, sat = -0.35 * k, con = 0.05 + 0.2 * k, tint = WHITE:Lerp(rgb(190, 246, 244), k) }
		end
		C:at(0, function()
			C.cold = C:lamp(C:p(0.12, 0, 0.72), TEAL, H * 0.9, 0)
			C:sound("wood.smack", C:p(0, 0, 0.75), { rank = 1, volume = 0.4 })
		end)
		for i = 0, 2 do
			C:at(0.35 + i * 0.26, function()
				C:sound("plant.creak", C:p(0, 0, 0.75), { rank = 1, volume = 0.5 })
				C:shake(0.05)
			end)
		end
		burst(C, T, function()
			C:sound("frost.shatter", C:p(0, 0, 0.75))
			C:sound("void.whisper", C.foot)
			C:shards(C:p(0.12, 0, 0.74), 14, H * 0.03, PAGE, M.SmoothPlastic, C.front * (H * 0.5) + UP * (H * 0.2), H * 0.06)
		end)
	end
end

-- ══ IT FALLS ═════════════════════════════════════════════════════════════════════════════
function Scenes.falls(D: any)
	D.encore = function(C, K, t)
		local H, f = C.H, C.foot
		-- its last bow, all the way down
		C:pose(t, t + 0.14, { Torso = rx(8), Head = rx(-8), ArmL = rx(20) * ry(20), ArmR = rx(10) * rz(30) }, "out")
		C:pose(t + 0.2, t + 0.75, { Torso = rx(-14), Head = rx(-8), LegL = rx(74), LegR = rx(-44), ArmL = rx(62) * ry(-50), ArmR = rx(14) * rz(26), Weapon = rx(-20) }, "inOut")
		C:move(t + 0.2, t + 0.75, C:feet(V(0, -H * 0.13, 0)), "inOut")
		C:pose(t + 0.85, t + 1.45, { Torso = rx(-50), Head = rx(-34), LegL = rx(108), LegR = rx(-10), ArmL = rx(70) * ry(-56), ArmR = rx(50) * rz(18), Weapon = rx(-74) }, "inOut")
		C:at(t + 0.1, function()
			act(C, 1)
		end)
		C:at(t + 0.7, function()
			C:sound("heavy.hit", f)
			C:shake(0.3)
			C:fx("dust", f, H * 0.4)
		end)
		C:at(t + 1.05, function()
			C:sound("wood.smack", f, { rank = 2, volume = 0.6 })
		end)
		C:at(t + 1.4, function()
			C:sound("bell.ring", f)
		end)
		-- what is left: one chair, a coat folded on it; and the names it kept go out by the door
		local facing = CFrame.fromMatrix(f, C.front:Cross(UP), UP, -C.front)
		local s = 3.1
		local seat, coat = chair(C, facing, s), folded(C, facing, s)
		C:see(seat, 0)
		C:see(coat, 0)
		local tags = {}
		for i = 1, if C.low then 6 else 16 do
			tags[i] = { a = i * 2.4, u = i / 16, b = C:thing(F(f), {
				{ "egg", V(1, 0.08, 0.56), IDENT, PAGE, M.SmoothPlastic },
				{ "ball", V(0.16, 0.16, 0.16), F(0.34, 0, 0), BRASS, M.Metal, true },
			}, "NameTag") }
			C:see(tags[i].b, 0)
		end
		local prev = C.each
		C.each = function(q: number, dt: number)
			if prev then
				prev(q, dt)
			end
			local k = clamp01((q - t - 1.5) / 0.35)
			C:see(seat, k)
			C:see(coat, k)
			for _, g in tags do
				local u = (q - t - 1.35 - g.u * 0.4) / 1.2
				if g.b then
					local far = H * 0.75 * clamp01(u) ^ 1.4
					local at = f + C.front * far + C.side * (sin(g.a) * (2 + H * 0.12 * clamp01(u))) + UP * (s * 1.3 + 2 * g.u + 2.6 * sin(clamp01(u) * pi) + 0.4 * sin(q * 4 + g.a))
					C:put(g.b, F(at) * A(0.4 * sin(q * 3 + g.a), g.a + q, 0.3 * cos(q * 2.6)))
					C:see(g.b, if u <= 0 then 0 else clamp01(u * 5) * (1 - clamp01((u - 0.8) / 0.2)))
				end
			end
			C:eyes(1 - clamp01((q - t - 1.1) / 0.35))
		end
		C:burn(t + 1.05, t + 1.72, { tone = rgb(255, 206, 140), most = 0.4 })
	end
end

return Scenes
