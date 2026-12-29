--!nocheck
--[[
	THE LAST FIGHT, FILMED (BitLeveling, client). Act 5 of the Measure (docs/ENDGAME_ARCS.md), on the same kit as
	client/ClimbScenes (its way in, S.reading, is there):

		EndScenes.phases(W, help)   W.takes: it picks a move of yours out of the air, with two points.
		                            W.tips: it leans, and the whole room goes with it.
		                            W.cant: it counts you, and counts you again, and what comes out is a question mark
		EndScenes.falls(D)          D.uncounted: its lids come down. Every number it ever had goes up, and what is left
		                            in the dark is the lamps of everybody who came to watch
]]
local Workspace = game:GetService("Workspace")

local EndScenes = {}
local V, A = Vector3.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local WHITE, CHALK, GOLD, LAMP, COLD = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(255, 214, 150), rgb(206, 216, 255)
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
local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function chalk(C: any): any
	local Look = client("MeasureLook")
	local s = if Look then Look.scene() else { say = function() end, step = function() end, over = function() end }
	s.look = Look
	table.insert(C.P.cleanup, s.over)
	return s
end
-- (a white coat in a white flash: the light goes down again right after it)
local function quiet(C: any, T: number, ink: any, more: ((number, number) -> ())?)
	local prev = C.each
	C.each = function(t: number, dt: number)
		ink.step(dt)
		if prev then
			prev(t, dt)
		end
		if t > T + 0.12 then
			C:lights(0.3)
		end
		if C.eyeLight then
			C.eyeLight.Brightness *= 0.35
			C.eyeLight.Color = rgb(255, 238, 206)
		end
		if more then
			more(t, dt)
		end
	end
end

-- a number that stands in the picture itself, at x and y of it (0, 0 the middle; 1 the edge of the narrowest screen): close
-- to a face this big, a place in the room would be out of the frame before it could be read. `share`: of the frame's height
local function onLens(ink: any, x: number, y: number, text: string, life: number, share: number, color: Color3)
	local Look = ink.look
	if not Look then
		return
	end
	local AWAY = 9
	local function spot(): (Vector3?, number)
		local cam = Workspace.CurrentCamera
		if not cam then
			return nil, 1
		end
		local half = AWAY * math.tan(rad(cam.FieldOfView) / 2)
		local size = 2 * half * share
		return cam.CFrame:PointToWorldSpace(V(x * half * (4 / 3), y * half - size / 2, -AWAY)), size
	end
	local at, size = spot()
	if at then
		ink.say(function()
			Look.number(at, text, { life = life, size = size, color = color, top = true, of = function(): Vector3?
				return (spot())
			end })
		end)
	end
end

function EndScenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	W.takes = function(C)
		local H, T = C.H, 1.45
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.55, { Torso = rx(-16) * ry(-10), Head = rx(-18), ArmR = rx(76) * rz(10), ForeR = rx(16), ArmL = rx(10) * rz(-18) }, "out")
		C:pose(0.6, T - 0.1, { Torso = rx(-26) * ry(-14), Head = rx(-22), ArmR = rx(92) * rz(4), ForeR = rx(8), ArmL = rx(6) * rz(-22) }, "inOut")
		C:pose(T, T + 0.16, { Torso = rx(4) * ry(16), Head = rx(6), ArmR = rx(130) * rz(24), ForeR = rx(40), ArmL = rx(16) * rz(-34) }, "out")
		C:pose(T + 0.35, T + 0.8, { Torso = rx(-4) * ry(6), Head = rx(-6), ArmR = rx(110) * rz(12), ForeR = rx(50), ArmL = rx(18) * rz(-20) }, "smooth")
		local held = C:p(0.62, -0.22, 0.5)
		C:shot(0.75, C:p(1.7, -0.5, 0.4), C:p(1.5, -0.44, 0.42), C:p(0.3, -0.12, 0.58), C:p(0.34, -0.14, 0.56), { ease = "smooth", fov = { 54, 48 }, roll = { -3, 0 } })
		C:shot(T - 0.75, C:p(1.32, 0.02, 0.34), C:p(1.14, -0.06, 0.38), held, held, { ease = "in", fov = { 50, 40 } })
		C:frame(3 - T, { what = "face", yaw = -16, up = -0.14, fill = 0.44 }, { what = "face", yaw = -8, up = -0.08, fill = 0.66 }, { ease = "outExpo", fov = { 48, 42 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		quiet(C, T, ink)
		C:at(0.15, function()
			C:sound("wind.suck", held, { rank = 1, volume = 0.4 })
			if Look then
				-- (what it takes: a move has a name, and a name can be read)
				ink.say(function()
					Look.number(held, "YOURS", { life = T - 0.15, size = H * 0.09, color = GOLD, top = true })
				end)
			end
		end)
		burst(C, T, function()
			C:sound("metal.clang", held)
			onLens(ink, 0.6, -0.42, "MINE", 1.2, 0.16, CHALK)
		end)
	end
	W.tips = function(C)
		local H, T = C.H, 1.45
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.6, { Torso = rz(10), Head = rz(-12), ArmR = rx(10) * rz(84), ArmL = rx(10) * rz(-84) }, "out")
		C:pose(0.65, T - 0.08, { Torso = rz(16), Head = rz(-18), ArmR = rx(10) * rz(112), ArmL = rx(10) * rz(-56) }, "inOut")
		C:pose(T - 0.08, T + 0.12, { Torso = rz(-18), Head = rz(14), ArmR = rx(10) * rz(48), ArmL = rx(10) * rz(-124) }, "in")
		C:pose(T + 0.5, T + 1.0, { Torso = rz(-6), Head = rz(4), ArmR = rx(10) * rz(60), ArmL = rx(10) * rz(-80) }, "smooth")
		-- (the room does not turn. You do)
		C:shot(0.75, C:p(1.5, 0.3, 0.2), C:p(1.42, 0.2, 0.22), C:p(0, 0, 0.6), C:p(0, 0, 0.6), { ease = "smooth", fov = { 58, 54 }, roll = { 0, 6 } })
		C:shot(T - 0.75, C:p(1.42, 0, 0.2), C:p(1.36, -0.1, 0.22), C:p(0, 0, 0.55), C:p(0, 0, 0.55), { ease = "in", fov = { 56, 50 }, roll = { 8, 15 } })
		C:shot(3 - T, C:p(1.42, 0.1, 0.34), C:p(1.55, 0, 0.36), C:p(0, 0, 0.42), C:p(0, 0, 0.5), { ease = "outExpo", fov = { 64, 58 }, roll = { -20, -7 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		quiet(C, T, ink)
		C:at(0.3, function()
			C:sound("earth.scrape", C.foot, { rank = 1, volume = 0.5 })
		end)
		burst(C, T, function()
			C:sound("earth.slam", C.foot)
			C:shake(0.8)
			C:fx("ground", C.foot, H * 0.5)
			if Look then
				-- (the line it tips over: from wall to wall, under its feet)
				ink.say(function()
					Look.ruler(C:p(0.34, -0.95, 0) + UP * 0.35, C:p(0.34, 0.95, 0) + UP * 0.35, { life = 1.5, draw = 0.35, every = 4, tall = 2, w = 0.5, color = GOLD })
				end)
			end
		end)
	end
	W.cant = function(C)
		local H, T = C.H, 1.6
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.4, { Torso = rx(-10), Head = rx(-14), ArmR = rx(40) * rz(8), ArmL = rx(40) * rz(-8) }, "out")
		C:pose(0.45, T - 0.1, { Torso = rx(-20), Head = rx(-20) * rz(8), ArmR = rx(66) * rz(-6), ArmL = rx(66) * rz(6) }, "inOut")
		C:pose(T, T + 0.18, { Torso = rx(6), Head = rx(4), ArmR = rx(-10) * rz(70), ArmL = rx(-10) * rz(-70) }, "out")
		C:pose(T + 0.4, T + 0.95, { Torso = rx(-4) * rz(4), Head = rx(-8) * rz(-12), ArmR = rx(20) * rz(30), ArmL = rx(20) * rz(-26) }, "smooth")
		C:frame(1.0, { what = "face", yaw = 14, up = -0.06, fill = 0.5 }, { what = "face", yaw = 4, up = -0.04, fill = 0.72 }, { ease = "smooth", fov = { 46, 40 } })
		C:frame(T - 1.0, { what = "face", yaw = -10, up = -0.1, fill = 0.7 }, { what = "face", yaw = -4, up = -0.06, fill = 0.9 }, { ease = "in", fov = { 40, 34 }, roll = { 4, 9 } })
		C:shot(3 - T, C:p(1.5, 0.24, 0.1), C:p(1.62, 0.12, 0.14), C:p(0, 0, 0.6), C:p(0, 0, 0.62), { ease = "outExpo", fov = { 62, 58 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		heat(C, T, COLD)
		quiet(C, T, ink)
		-- (it counts you: quicker, and quicker, and never the same)
		if Look then
			for i, q in { { 0.1, "1" }, { 0.45, "2" }, { 0.75, "7" }, { 0.98, "41" }, { 1.16, "3" }, { 1.3, "900" }, { 1.42, "0" } } do
				C:at(q[1], function()
					C:sound("holy.chime", C:p(0, 0, 0.8), { rank = 1, volume = 0.2 })
					onLens(ink, if i % 2 == 0 then 0.68 else -0.68, 0.5 - (i * 5 % 7) * 0.13, q[2], 0.4, 0.13, CHALK)
				end)
			end
		end
		burst(C, T, function()
			C:sound("frost.shatter", C:p(0, 0, 0.8))
			if Look then
				ink.say(function()
					Look.number(C:p(0.3, 0, 1.12), "?", { life = 1.3, size = H * 0.2, color = GOLD, top = true })
				end)
			end
		end)
	end
end

function EndScenes.falls(D: any)
	D.uncounted = function(C, K, t)
		local H = C.H
		local ink = chalk(C)
		local Look = ink.look
		C:pose(t, t + 0.16, { Torso = rx(16) * rz(5), Head = rx(22), ArmR = rx(20) * rz(66), ArmL = rx(20) * rz(-66) }, "out")
		C:pose(t + 0.2, t + 0.65, { Torso = rx(-6) * rz(-3), Head = rx(-10), ArmR = rx(24) * rz(24), ArmL = rx(24) * rz(-24) }, "smooth")
		-- (its hands come together, and its head goes down over them, the way you shut a book)
		C:pose(t + 0.65, t + 1.15, { Torso = rx(-24), Head = rx(-58), ArmR = rx(58) * rz(-10), ArmL = rx(58) * rz(10) }, "smooth")
		C:move(t + 0.7, t + 1.25, C:feet(V(0, -H * 0.1, 0)), "in")
		C:at(t + 0.05, function()
			C:sound("frost.shatter", C:p(0, 0, 0.8))
			C:shake(0.5)
		end)
		-- (its cloth and its brass stay to be seen: the light only runs along its edges, and blinks once)
		C:burn(t + 0.95, t + 1.65, { tone = rgb(255, 222, 160), most = 0.12 })
		-- (from the side of the people who watch: first all of it, with you small in front of it and its head going
		-- down; then, as it goes out, nearer and nearer to you)
		K.after = function(shot: any, g: any)
			local far = g.near + g.dir * (g.T * 0.92) + g.side * (g.T * 0.2) + UP * 2.6
			far = C.api.clearEye(g.near + UP * 6, far, C.P.ignore)
			shot.fov = { 58, 50 }
			shot.move = function(k: number)
				local q = ease((k - 0.42) / 0.58)
				local them = g.near + g.dir * (3.2 * q) + UP * 3.4
				local close = them + g.dir * 10 + g.side * 3.4 - UP * 1.2
				return far:Lerp(close, q), (g.heart - UP * (g.T * 0.06)):Lerp(them, q)
			end
		end
		local n, r = 0, C.rng
		local most = if C.low then 8 else 18
		local lamps = {}
		local prev = C.each
		C.each = function(s: number, dt: number)
			ink.step(dt)
			if Look and n < most and s > t + 0.3 + 1.1 * (n / most) ^ 0.7 then
				n += 1
				local a = n * 2.4
				local p0 = C:p(cos(a) * 0.18, sin(a) * 0.32, 0.15 + 0.75 * ((n * 7 % 11) / 11))
				local v = V(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)) * (H * 0.05) + UP * (H * r:NextNumber(0.25, 0.5))
				ink.say(function()
					Look.number(p0, tostring((n * 7919 + 1234) % (10 ^ (1 + n % 4)) // 1), { life = 1, size = H * (0.05 + 0.02 * (n % 3)), color = if n % 5 == 0 then GOLD else CHALK, top = true, of = function(q: number): Vector3
						return p0 + v * q
					end })
				end)
			end
			-- (and the lamps come on, one by one, on the side you came from: everybody who is watching)
			for _, q in lamps do
				q.l.Brightness = 0.9 * ease((s - q.t) / 0.25) * (0.92 + 0.08 * sin(s * 9 + q.a))
			end
			if prev then
				prev(s, dt)
			end
		end
		for i = 1, if C.low then 2 else 4 do
			local when = t + 1.0 + i * 0.16
			C:at(when, function()
				local a = (i - 2.5) * 0.36
				table.insert(lamps, { l = C:lamp(C:p(0.75, a, 0.06), LAMP, H * 0.7, 0), t = when, a = i })
				C:sound("fire.whoosh", C:p(0.75, a, 0.05), { rank = 1, volume = 0.2 })
			end)
		end
		C:at(t + 1.6, function()
			C:sound("holy.chime", C:p(0, 0, 0.3))
			C:fx("ring", C.foot + UP * 0.2, H * 0.5)
			if Look then
				-- (what it leaves is no number: a line on the floor with nothing written along it)
				ink.say(function()
					Look.round(C.foot + UP * 0.3, H * 0.3, { life = 1.6, color = GOLD })
				end)
			end
		end)
	end
end

return EndScenes
