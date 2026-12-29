--!nocheck
--[[
	THE CLIMB, FILMED (BitLeveling, client). Act 4 of the Measure (docs/ENDGAME_ARCS.md), on the same kit as
	client/MeasureScenes and client/DebtScenes (its lines are client/MeasureLook's):

		ClimbScenes.stagings(S, help)  S.halves (Long and Short), S.vacant (the Empty Crown), S.builder (the Gatewright)
		ClimbScenes.phases(W, help)   W.trade: Long and Short trade arms.   W.snuff: the Empty Crown looks at the
		                              lamp, and it goes out.   W.gates: three Gates go up behind the Gatewright
		ClimbScenes.falls(D)          D.unbuilt: the Gatewright comes apart stone by stone, and its last arch
		                              stands there with nothing in it but sky
]]
local ClimbScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local CHALK, GOLD, BRASS, OLD, STONE, GREY, LIGHT, NIGHT = rgb(255, 250, 238), rgb(255, 206, 110), rgb(206, 160, 82), rgb(126, 92, 50), rgb(150, 148, 146), rgb(106, 106, 114), rgb(255, 230, 184), rgb(150, 172, 236)
local UPRIGHT = A(0, 0, rad(90))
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
-- something built for a film out of a few shapes, on one place: put(cf, transparency)
local function thing(C: any): any
	local w: any = { parts = {} }
	function w.bit(name: string, size: Vector3, off: CFrame, color: Color3, material: any, shape: any?, clear: number?)
		local p = Instance.new("Part") :: any
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size, p.Color, p.Material, p.Transparency = size, color, material, clear or 0
		p.CFrame = F(0, -900, 0)
		p.Parent = C.S.folder
		if material == M.Neon then
			-- (light, never a lit shape: client/FxShipped lays it where the part is, and it goes with the part)
			pcall(function()
				client("FxShipped").wear(p)
			end)
		end
		local q = { p = p, off = off, clear = clear or 0 }
		table.insert(w.parts, q)
		return q
	end
	function w.put(cf: CFrame, a: number?)
		for _, q in w.parts do
			q.p.CFrame = cf * q.off
			if a then
				q.p.Transparency = q.clear + (1 - q.clear) * a
			end
		end
	end
	table.insert(C.P.cleanup, function()
		for _, q in w.parts do
			q.p:Destroy()
		end
		w.parts = {}
	end)
	return w
end
-- an arch, H studs high: its stones come down onto it one after another. raise(k) 0 to 1; light(k)
local function arch(C: any, base: CFrame, h: number): any
	local w = thing(C)
	local s = h / 16
	local stones = {}
	local tall = if C.low then 1 else 2
	for i = 0, tall do
		for k = -1, 1, 2 do
			table.insert(stones, w.bit("ArchStone", V(2.6, 9.9 / (tall + 1), 3) * s, F(k * 5.4 * s, (0.05 + (i + 0.5) * 10.2 / (tall + 1)) * s, 0), if (i + k) % 2 == 0 then STONE else GREY, M.Slate))
		end
	end
	for i = 0, 4 do
		local a = rad(18 + 36 * i)
		table.insert(stones, w.bit("ArchStone", V(2.8, 3.4, 3) * s, F(cos(a) * 5.4 * s, (10 + sin(a) * 5.4) * s, 0) * A(0, 0, a), if i == 2 then BRASS elseif i % 2 == 0 then GREY else STONE, if i == 2 then M.Metal else M.Slate))
	end
	local glow = w.bit("ArchLight", V(0.3 * s, 9.6 * s, 9.6 * s), F(0, 8 * s, 0) * ry(90), NIGHT, M.Neon, Enum.PartType.Cylinder, 0.3)
	local sky = w.bit("ArchSky", V(0.24 * s, 9.6 * s, 9.6 * s), F(0, 8 * s, 0.3 * s) * ry(90), NIGHT, M.Glass, Enum.PartType.Cylinder, 0.3)
	local self: any = { stones = stones }
	function self.raise(k: number)
		for i, q in stones do
			local at = ease((k * (#stones + 3) - i + 1) / 3)
			q.p.CFrame = base * q.off * F(0, (1 - at) * h * 0.55, 0) * A((1 - at) * 0.7, 0, (1 - at) * (if i % 2 == 0 then 0.5 else -0.5))
			q.p.Transparency = if at <= 0 then 1 else max(0, 0.6 - at * 1.4)
		end
	end
	function self.light(k: number)
		glow.p.CFrame, sky.p.CFrame = base * glow.off, base * sky.off
		glow.p.Transparency, sky.p.Transparency = 1 - 0.45 * k, 1 - 0.6 * k
	end
	self.raise(0)
	self.light(0)
	return self
end
ClimbScenes.arch = arch

-- (the light of their eyes: the lamp's own colour, and little of it, or a white body turns green in it)
local function softEyes(C: any)
	if C.eyeLight then
		C.eyeLight.Brightness *= 0.3
		C.eyeLight.Color = rgb(255, 238, 206)
	end
end
-- how each of the three comes in (client/BossStagings)
function ClimbScenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	local WHITE = rgb(255, 255, 255)
	-- LONG AND SHORT: somebody small on the landing, by himself. Then the pole behind him unfolds
	S.halves = function(C)
		local H, f = C.H, C.foot
		local ink, Actors = chalk(C), client("Actors")
		local RISE = 2.3
		local small = Actors and Actors.monster(C.S.folder, "measure_short", { scale = H / 45 * 1.75 })
		local home = C:p(0.34, 0.4, 0)
		if small then
			table.insert(C.P.cleanup, function()
				pcall(small.destroy, small)
			end)
			small:place(CFrame.lookAt(home, home + C.front))
			if C.low then
				-- (on Low: his own size and shape, no shadows, and without the smallest things on him. His body
				-- is put together a moment after he is, so it is looked at again in the first frames)
				local function trim()
					pcall(function()
						local bits = {}
						for _, d in small.model:GetDescendants() do
							if d:IsA("BasePart") and d.Transparency < 1 and d ~= small.model.PrimaryPart then
								d.CastShadow = false
								table.insert(bits, d)
							end
						end
						table.sort(bits, function(x, y)
							return x.Size.X * x.Size.Y * x.Size.Z < y.Size.X * y.Size.Y * y.Size.Z
						end)
						for i = 1, #bits - 34 do
							bits[i].Transparency = 1
						end
					end)
				end
				trim()
				for k = 0, 3 do
					C:at(k * 0.1, trim)
				end
			end
		end
		local shut = { Torso = rx(-74), Head = rx(-50), ArmR = rx(60) * rz(4), ArmL = rx(60) * rz(-4), LegR = rx(30), LegL = rx(30) }
		C:pose(0, 0.01, shut)
		C:still(0, RISE - 0.3)
		C:pose(RISE, RISE + 0.7, { Torso = rx(6), Head = rx(12), ArmR = rx(20) * rz(96), ArmL = rx(20) * rz(-96) }, "out")
		C:pose(RISE + 0.95, RISE + 1.6, { Torso = rx(-10), Head = rx(-26), ArmR = rx(24) * rz(20), ArmL = rx(24) * rz(-20) }, "smooth")
		C:shot(RISE - 0.2, C:p(1.15, 0.52, 0.12), C:p(0.98, 0.46, 0.14), C:p(0.3, 0.38, 0.2), C:p(0.3, 0.36, 0.2), { ease = "inOut", fov = { 46, 40 } })
		C:shot(1.15, C:p(1.15, 0.3, 0.2), C:p(1.4, 0.2, 0.22), C:p(0.1, 0.1, 0.24), C:p(0, 0.05, 0.6), { ease = "outExpo", fov = { 60, 62 }, roll = { -4, 0 } })
		C:frame(4.45 - RISE - 0.95, { what = "face", yaw = 14, up = -0.2, fill = 0.4 }, { what = "face", yaw = 6, up = -0.14, fill = 0.62 }, { ease = "smooth", fov = { 46, 38 } })
		C:finish(4.45)
		C.each = function(t: number, dt: number)
			ink.step(dt)
			if small and not small.dead then
				pcall(small.step, small, dt)
			end
			C:lights(0.22 + 0.1 * ease((t - RISE) / 0.6)) -- (white rules take little light: any more and they burn)
			C:eyes(if t < RISE + 0.5 then 0 else 1)
			softEyes(C)
		end
		grade(C, { { 0, -0.05, -0.15, 0.14, rgb(226, 232, 255), 0.4 }, { RISE + 0.7, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0.5, function()
			C:sound("metal.clang", home, { rank = 1, volume = 0.35 })
		end)
		C:at(RISE, function()
			C:sound("earth.scrape", f)
			if ink.look then
				ink.say(function()
					ink.look.ruler(home + C.front * (H * 0.1) + UP * 0.3, home + C.front * (H * 0.1) - C.side * (H * 0.8) + UP * 0.3, { life = 1.8, draw = 0.6, every = 3, tall = 1.4, w = 0.3, color = GOLD })
				end)
			end
		end)
		C:at(RISE + 0.62, function()
			C:sound("heavy.hit", f)
			C:shake(0.35)
		end)
		show(C, 4.45, { loud = 1.0, ground = false })
	end
	-- THE EMPTY CROWN: it kneels in the dark with its head down. There is no head. Then the crown looks up
	S.vacant = function(C)
		local H, f = C.H, C.foot
		local UPS, WAKE = 1.9, 3.3
		C:pose(0, 0.01, { Torso = rx(-40), Head = rx(-40), ArmR = rx(-6) * rz(16), ArmL = rx(40) * rz(-12), LegR = rx(48), LegL = rx(-20) })
		C:still(0, UPS - 0.2)
		C:pose(UPS, UPS + 0.9, { Torso = rx(-6), Head = rx(-30), ArmR = rx(30) * rz(12), ArmL = rx(10) * rz(-10) }, "inOut")
		C:pose(WAKE, WAKE + 0.35, { Torso = rx(2), Head = rx(8), ArmR = rx(24) * rz(16), ArmL = rx(12) * rz(-12) }, "out")
		C:shot(1.7, C:p(1.6, 0.85, 0.42), C:p(1.45, 0.7, 0.4), C:p(0.1, 0, 0.5), C:p(0.1, 0, 0.5), { ease = "inOut", fov = { 50, 44 }, roll = { 4, 0 } })
		C:shot(1.3, C:out(1.2, -0.4, 0.12), C:out(1.45, -0.3, 0.16), C:p(0, 0, 0.42), C:p(0, 0, 0.6), { ease = "smooth", fov = { 56, 54 } })
		C:frame(4.45 - 3.0, { what = "face", yaw = 12, up = -0.1, fill = 0.5 }, { what = "face", up = -0.05, fill = 0.8 }, { ease = "smooth", fov = { 42, 34 } })
		C:finish(4.45)
		C.each = function(t: number, _dt: number)
			C:lights(0.14 + 0.12 * ease((t - WAKE) / 0.6))
			C:eyes(if t < WAKE then 0 elseif t < WAKE + 0.1 then 1 elseif t < WAKE + 0.2 then 0.1 else 1)
			softEyes(C)
		end
		grade(C, { { 0, -0.05, -0.2, 0.16, rgb(222, 226, 255), 0.5 }, { WAKE + 0.6, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0, function()
			C:lamp(C:p(0.7, 0.3, 0.9), LIGHT, H * 1.8, 1)
			C:sound("wind.suck", f, { rank = 1, volume = 0.35 })
		end)
		C:at(UPS, function()
			C:sound("earth.scrape", f, { rank = 1, volume = 0.5 })
		end)
		C:at(WAKE, function()
			C:sound("holy.chime", C:p(0, 0, 0.85))
		end)
		show(C, 4.45, { loud = 1.0, ground = false })
	end
	-- THE GATEWRIGHT: an arch builds itself in an empty room. Its lights come on. What built it is behind it
	S.builder = function(C)
		local H, f = C.H, C.foot
		local LIT = 1.95
		local base = C:p(0.4, 0, 0)
		local g = arch(C, CFrame.lookAt(base, base + C.front), H * 0.92)
		C:pose(0, 0.01, { Torso = rx(-16), Head = rx(-26), ArmR = rx(150) * rz(10), ArmL = rx(20) * rz(-20) })
		C:still(0, LIT)
		C:pose(LIT + 0.3, LIT + 0.62, { Torso = rx(-30), Head = rx(-10), ArmR = rx(36) * rz(6), ArmL = rx(-8) * rz(-30) }, "in")
		C:pose(LIT + 1.0, LIT + 1.6, { Torso = rx(2), Head = rx(6), ArmR = rx(24) * rz(18), ArmL = rx(26) * rz(-20) }, "smooth")
		C:shot(1.8, C:p(1.6, 0.62, 0.2), C:p(1.6, 0.46, 0.22), C:p(0.4, 0, 0.32), C:p(0.4, 0, 0.46), { ease = "inOut", fov = { 60, 56 }, roll = { 3, 0 } })
		C:shot(1.2, C:p(1.6, -0.24, 0.24), C:p(1.5, -0.16, 0.28), C:p(0.3, 0, 0.5), C:p(0.2, 0, 0.56), { ease = "outExpo", fov = { 62, 58 } })
		C:frame(4.45 - 3.0, { what = "face", yaw = -14, up = -0.2, fill = 0.42 }, { what = "face", yaw = -6, up = -0.12, fill = 0.66 }, { ease = "smooth", fov = { 46, 38 } })
		C:finish(4.45)
		C.each = function(t: number, _dt: number)
			-- (up it goes; and when the hammer falls it is only stone again)
			g.raise(if t < LIT + 0.62 then clamp01(t / 1.7) else 1 - ease((t - LIT - 0.62) / 0.45))
			g.light(if t < LIT + 0.62 then ease((t - LIT) / 0.2) else 1 - ease((t - LIT - 0.62) / 0.15))
			C:lights(0.2 + 0.1 * ease((t - LIT) / 0.5))
			C:eyes(if t < LIT then 0 else 1)
			softEyes(C)
		end
		grade(C, { { 0, -0.05, -0.15, 0.14, rgb(226, 232, 255), 0.4 }, { LIT + 0.8, 0, 0, 0.12, WHITE, 0.2 } })
		for i = 0, 5 do
			C:at(0.25 + i * 0.27, function()
				C:sound("heavy.hit", C:p(0.5, (i % 2 - 0.5) * 0.5, 0.1 + i * 0.12), { rank = 1, volume = 0.35 })
			end)
		end
		C:at(LIT, function()
			C:sound("holy.chime", C:p(0.5, 0, 0.6))
		end)
		C:at(LIT + 0.62, function()
			C:sound("earth.slam", f)
			C:fx("ground", C:p(0.5, 0, 0), H * 0.5)
			C:shake(0.6)
		end)
		show(C, 4.45, { loud = 1.1, ground = false })
	end
	-- THE MEASURE (act 5): a coat with its head down and its lids shut. The ruler comes to your feet first. Then
	-- the lids go up, and it is looking at you
	S.reading = function(C)
		local H, f = C.H, C.foot
		local ink = chalk(C)
		local LOOK = 2.7
		C:pose(0, 0.01, { Torso = rx(-14), Head = rx(-62), ArmR = rx(24) * rz(6), ArmL = rx(24) * rz(-6) })
		C:still(0, LOOK - 0.2)
		C:pose(LOOK, LOOK + 0.5, { Torso = rx(4), Head = rx(10), ArmR = rx(16) * rz(44), ArmL = rx(16) * rz(-44) }, "out")
		C:pose(LOOK + 0.8, LOOK + 1.6, { Torso = rx(-4), Head = rx(-8), ArmR = rx(22) * rz(18), ArmL = rx(22) * rz(-18) }, "smooth")
		C:shot(1.5, C:p(1.5, 0.1, 0.94), C:p(1.32, 0.06, 0.9), C:p(0, 0, 0.7), C:p(0, 0, 0.66), { ease = "inOut", fov = { 42, 38 } })
		C:shot(LOOK - 1.5, C:p(1.55, 0.36, 0.14), C:p(1.4, 0.26, 0.16), C:p(0.5, 0, 0.1), C:p(0.3, 0, 0.3), { ease = "in", fov = { 54, 50 }, roll = { 4, 0 } })
		C:frame(4.45 - LOOK, { what = "face", yaw = 10, up = -0.12, fill = 0.42 }, { what = "face", up = -0.05, fill = 0.78 }, { ease = "outExpo", fov = { 50, 38 } })
		C:finish(4.45)
		C.each = function(t: number, dt: number)
			ink.step(dt)
			C:lights(0.18 + 0.1 * ease((t - LOOK) / 0.4))
			C:eyes(if t < LOOK then 0 else 1)
			softEyes(C)
		end
		grade(C, { { 0, -0.06, -0.3, 0.16, rgb(232, 232, 250), 0.45 }, { LOOK, -0.02, -0.1, 0.16, rgb(244, 242, 255), 0.35 }, { LOOK + 0.7, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0, function()
			C:sound("wind.suck", f, { rank = 1, volume = 0.35 })
		end)
		C:at(1.45, function()
			C:sound("earth.scrape", f, { rank = 1, volume = 0.5 })
			if ink.look then
				ink.say(function()
					ink.look.ruler(f + C.front * (H * 0.2) + UP * 0.3, f + C.front * (H * 1.3) + UP * 0.3, { life = 2.2, draw = 0.9, every = 3, tall = 1.5, w = 0.32, color = CHALK })
				end)
			end
		end)
		C:at(LOOK, function()
			C:sound("holy.chime", C:p(0, 0, 0.9))
			C:sound("heavy.hit", f)
			C:shake(0.4)
		end)
		show(C, 4.45, { loud = 1.2, ground = false })
	end
end

function ClimbScenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	-- LONG AND SHORT TRADE: the small one takes hold of the long arm, and pulls
	W.trade = function(C)
		local H, T = C.H, 1.5
		local ink, Actors = chalk(C), client("Actors")
		local Look = ink.look
		local small = Actors and Actors.monster(C.S.folder, "measure_short", { scale = H / 45 * 1.75 })
		local home = C:p(0.16, 0.52, 0)
		if small then
			table.insert(C.P.cleanup, function()
				pcall(small.destroy, small)
			end)
			small:place(CFrame.lookAt(home, home + (C.front - C.side * 0.7).Unit))
		end
		C:pose(0, 0.5, { Torso = rx(8) * ry(-16), Head = rx(22) * ry(-34), ArmL = rx(24) * rz(-46), ArmR = rx(10) * rz(12) }, "out")
		C:pose(0.6, T - 0.1, { Torso = rx(14) * ry(-26) * rz(-8), Head = rx(26) * ry(-40), ArmL = rx(20) * rz(-74), ArmR = rx(-14) * rz(20) }, "inOut")
		C:pose(T, T + 0.14, { Torso = rx(-12) * ry(14), Head = rx(-14) * ry(-20), ArmL = rx(10) * rz(-20), ArmR = rx(30) * rz(50) }, "out")
		C:pose(T + 0.3, T + 0.8, { Torso = rx(2) * ry(-6), Head = rx(10) * ry(-18), ArmL = rx(14) * rz(-10), ArmR = rx(14) * rz(10) }, "smooth")
		-- 1. the two of them, one looking down and one looking up
		C:shot(0.8, C:p(1.62, 0.5, 0.16), C:p(1.5, 0.46, 0.18), C:p(0, 0.2, 0.52), C:p(0, 0.22, 0.48), { ease = "smooth", fov = { 58, 54 }, roll = { 3, 0 } })
		-- 2. low, behind the small one: what goes from the one to the other
		C:shot(T - 0.8, C:p(1.05, -0.2, 0.62), C:p(0.96, -0.12, 0.56), C:p(0.06, 0.26, 0.42), C:p(0.08, 0.32, 0.34), { ease = "in", fov = { 58, 52 }, roll = { -5, -2 } })
		-- 3. and now it is the small one that reaches you
		C:shot(3 - T, C:p(1.5, 0.62, 0.12), C:p(1.78, 0.5, 0.2), C:p(0.05, 0.3, 0.36), C:p(0.05, 0.22, 0.48), { ease = "outExpo", fov = { 58, 54 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		heat(C, T, C.hue)
		local prev = C.each
		C.each = function(t: number, dt: number)
			ink.step(dt)
			if small and not small.dead then
				pcall(small.step, small, dt)
				local hop = if t < T then 0 else max(0, sin(min(1, (t - T) / 0.5) * pi)) * H * 0.07
				small:place(CFrame.lookAt(home + UP * hop, home + UP * hop + (C.front - C.side * (0.7 - 0.7 * ease((t - T) / 0.4))).Unit))
				small:hold(if t < T then { ArmR = rx(70) * rz(30), Torso = rx(-14) } else { ArmR = rx(96), ArmL = rx(40) * rz(-30), Torso = rx(-6) }, 10)
			end
			if prev then
				prev(t, dt)
			end
		end
		C:at(0.35, function()
			C:sound("earth.scrape", C:p(0, 0.3, 0.4), { rank = 1, volume = 0.5 })
			if Look then
				-- (the reach of him, measured out along his arm and down into the other's hand)
				ink.say(function()
					Look.ruler(C:p(0.06, 0.12, 0.72), home + UP * (H * 0.3), { life = 1.2, draw = 0.7, every = 3, tall = 1.6, w = 0.4, color = GOLD })
				end)
			end
		end)
		burst(C, T, function()
			C:sound("metal.clang", C:p(0, 0.3, 0.4))
			C:fx("ring", home + UP * 0.3, H * 0.4)
			if Look then
				ink.say(function()
					for k = -1, 1 do
						local way = (C.front + C.side * (0.05 + k * 0.34)).Unit
						Look.ruler(home + way * (H * 0.2) + UP * 0.35, home + way * (H * 1.3) + UP * 0.35, { life = 1.5, draw = 0.3, every = 4, tall = 1.6, w = 0.4, color = if k == 0 then GOLD else CHALK })
					end
				end)
			end
		end)
	end
	-- THE EMPTY CROWN AND THE LAMP: it leans down to it, as you would to a child, and it goes out
	W.snuff = function(C)
		local H, T = C.H, 1.55
		local floor = C:p(0.42, -0.2, 0)
		local lamp = thing(C)
		local s = H / 40
		lamp.bit("LampFoot", V(0.7, 3.4, 3.4) * s, F(0, 0.4 * s, 0) * UPRIGHT, BRASS, M.Metal, Enum.PartType.Cylinder)
		local glass = lamp.bit("LampGlass", V(3, 3.8, 3) * s, F(0, 2.6 * s, 0), rgb(255, 240, 206), M.SmoothPlastic, Enum.PartType.Ball, 0.12)
		local flame = lamp.bit("LampFlame", V(1.5, 2.2, 1.5) * s, F(0, 2.5 * s, 0), rgb(255, 232, 180), M.Neon, Enum.PartType.Ball)
		lamp.bit("LampCap", V(0.7, 2.8, 2.8) * s, F(0, 4.7 * s, 0) * UPRIGHT, BRASS, M.Metal, Enum.PartType.Cylinder)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			lamp.bit("LampRib", V(4.2, 0.3, 0.3) * s, F(cos(a) * 1.5 * s, 2.6 * s, sin(a) * 1.5 * s) * UPRIGHT, OLD, M.Metal, Enum.PartType.Cylinder)
		end
		lamp.bit("LampRing", V(0.35, 1.9, 1.9) * s, F(0, 5.8 * s, 0) * ry(35), BRASS, M.Metal, Enum.PartType.Cylinder)
		lamp.put(F(floor))
		local shine
		C:pose(0, 0.55, { Torso = rx(-14) * ry(10), Head = rx(-22) * ry(14), ArmR = rx(12) * rz(14), ArmL = rx(10) * rz(-14) }, "smooth")
		C:pose(0.7, T - 0.08, { Torso = rx(-44) * ry(12), Head = rx(-26) * ry(10), ArmR = rx(-20) * rz(26), ArmL = rx(64) * rz(-8) }, "inOut")
		C:pose(T + 0.25, T + 0.7, { Torso = rx(4), Head = rx(10), ArmR = rx(24) * rz(20), ArmL = rx(10) * rz(-12) }, "out")
		-- 1. the only light there is, and what comes to stand over it
		C:shot(0.8, C:p(1.02, -0.62, 0.12), C:p(0.94, -0.54, 0.14), C:p(0.2, -0.06, 0.36), C:p(0.2, -0.06, 0.42), { ease = "smooth", fov = { 60, 54 }, roll = { -4, 0 } })
		-- 2. its helm, close, lit from under: there is nobody in it
		C:frame(T + 0.12 - 0.8, { what = "face", yaw = -22, up = -0.2, fill = 0.5 }, { what = "face", yaw = -12, up = -0.16, fill = 0.72 }, { ease = "in", fov = { 44, 38 } })
		-- 3. dark. A crown, and the edge of an armor
		C:frame(3 - T - 0.12, { what = "whole", yaw = 26, up = -0.3, fill = 0.8 }, { what = "whole", yaw = 18, up = -0.26, fill = 0.9 }, { ease = "outExpo", fov = { 50, 46 } })
		C:finish(T + 0.2, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		local prev = C.each
		C.each = function(t: number, dt: number)
			if prev then
				prev(t, dt)
			end
			local on = if t < T - 0.35 then 1 elseif t < T then (if math.floor(t * 22) % 2 == 0 then 0.75 else 0.3) else 0
			C:lights(if t < T then 0.1 else 0.13)
			if shine then
				shine.Brightness = 2.2 * on * (0.94 + 0.06 * sin(t * 13))
			end
			glass.p.Color = rgb(40, 40, 52):Lerp(rgb(255, 238, 200), on)
			flame.p.Transparency = 1 - on
			C:eyes(if t < T + 0.35 then 0 else ease((t - T - 0.35) / 0.3))
		end
		C:at(0, function()
			shine = C:lamp(floor + UP * (3 * s), LIGHT, H * 1.5, 2.2)
			C:sound("wind.suck", floor, { rank = 1, volume = 0.3 })
		end)
		C:at(T, function()
			C:sound("wind.gust", floor)
			C:fx("ring", floor + UP * 0.3, H * 0.3)
		end)
		C:at(T + 0.4, function()
			C:sound("holy.chime", C:p(0, 0, 0.9), { rank = 1, volume = 0.5 })
		end)
	end
	-- THE GATEWRIGHT ROLLS UP ITS SLEEVES: one blow on the floor, and three arches stack themselves up
	W.gates = function(C)
		local H, T = C.H, 1.4
		local up = {}
		for i, q in { { -0.32, -0.92 }, { -0.62, 0 }, { -0.32, 0.92 } } do
			local at = C:p(q[1], q[2], 0)
			local way = (C:p(0.9, 0, 0) - at)
			up[i] = arch(C, CFrame.lookAt(at, at + V(way.X, 0, way.Z)), H * (if i == 2 then 1.24 else 0.8))
		end
		C:pose(0, 0.55, { Torso = rx(12) * ry(-14), Head = rx(8), ArmR = rx(150) * rz(14), ArmL = rx(26) * rz(-26) }, "out")
		C:pose(0.6, T - 0.14, { Torso = rx(20) * ry(-20), Head = rx(14), ArmR = rx(176) * rz(10), ArmL = rx(36) * rz(-34) }, "inOut")
		C:pose(T - 0.12, T, { Torso = rx(-34), Head = rx(-14), ArmR = rx(34) * rz(4), ArmL = rx(-10) * rz(-40) }, "in")
		C:pose(T + 0.55, T + 1.05, { Torso = rx(2), Head = rx(8), ArmR = rx(24) * rz(18), ArmL = rx(30) * rz(-22) }, "smooth")
		C:shot(0.75, C:out(0.95, 0.46, 0.1), C:out(0.88, 0.4, 0.08), C:p(0, 0, 0.72), C:p(0, 0, 0.84), { ease = "smooth", fov = { 58, 54 }, roll = { 5, 2 } })
		C:shot(T - 0.75, C:out(1.05, -0.3, 0.52), C:out(0.98, -0.24, 0.5), C:p(0.2, 0, 0.5), C:p(0.2, 0, 0.2), { ease = "in", fov = { 56, 50 } })
		C:shot(3 - T, C:out(1.75, 0.16, 0.34), C:out(2.0, 0.1, 0.42), C:p(-0.2, 0, 0.5), C:p(-0.2, 0, 0.56), { ease = "outExpo", fov = { 62, 58 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		heat(C, T, NIGHT)
		local prev = C.each
		C.each = function(t: number, dt: number)
			if prev then
				prev(t, dt)
			end
			for i, g in up do
				local k = t - T - 0.05 - (if i == 2 then 0.3 else 0)
				g.raise(clamp01(k / 0.65))
				g.light(ease((k - 0.6) / 0.25))
			end
		end
		burst(C, T, function()
			C:sound("earth.slam", C.foot)
			C:fx("ground", C:p(0.4, 0, 0), H * 0.5)
			C:shake(0.6)
		end)
		for i = 0, 6 do
			C:at(T + 0.12 + i * 0.11, function()
				C:sound("heavy.hit", C:p(-0.4, (i % 3 - 1) * 0.9, 0.3), { rank = 1, volume = 0.35 })
			end)
		end
		C:at(T + 0.95, function()
			C:sound("holy.chime", C:p(-0.5, 0, 0.6))
		end)
	end
end

function ClimbScenes.falls(D: any)
	-- it puts one hand on its own last arch, and then there's nobody building
	D.unbuilt = function(C, _K, t)
		local H = C.H
		local at = C:p(-0.42, 0, 0)
		local last = arch(C, CFrame.lookAt(at, at + C.front), H * 1.18)
		C:pose(t, t + 0.16, { Torso = rx(16) * rz(6), Head = rx(20), ArmR = rx(40) * rz(54), ArmL = rx(30) * rz(-54) }, "out")
		C:pose(t + 0.2, t + 0.62, { Torso = rx(-14) * rz(-5), Head = rx(-18), ArmR = rx(26) * rz(14), ArmL = rx(26) * rz(-14) }, "smooth")
		C:pose(t + 0.62, t + 1.05, { Torso = rx(-46), Head = rx(-36), ArmR = rx(54), ArmL = rx(54), LegR = rx(-28), LegL = rx(-24) }, "in")
		C:move(t + 0.6, t + 1.05, C:feet(V(0, -H * 0.12, 0)), "in")
		C:at(t + 0.05, function()
			C:sound("earth.slam", C:p(0, 0, 0.4))
			C:shake(0.5)
		end)
		C:burn(t + 0.85, t + 1.5)
		-- (what it was built of: blocks of itself, down, each a little later than the one before)
		local fall = {}
		local r = C.rng
		for i = 1, if C.low then 8 else 18 do
			local w = thing(C)
			local s = H * r:NextNumber(0.035, 0.07)
			w.bit("Rubble", V(s * 1.3, s, s * 1.1), F(), if i % 3 == 0 then GREY else STONE, M.Slate)
			w.bit("RubbleEdge", V(s * 1.36, s * 0.2, s * 1.16), F(0, s * 0.3, 0), if i % 4 == 0 then BRASS else GREY, M.Slate)
			w.put(F(0, -900, 0), 1)
			local a = i * 2.39
			table.insert(fall, { w = w, t = t + 0.55 + i * 0.045, from = C:p(0.05 + 0.1 * cos(a), 0.2 * sin(a), 0.3 + 0.5 * ((i * 5) % 9) / 9), v = V(cos(a), 0, sin(a)) * (H * r:NextNumber(0.16, 0.42)), up = H * r:NextNumber(0.1, 0.3), s = s, a = a })
		end
		local g = H * 1.5
		local prev = C.each
		C.each = function(now: number, dt: number)
			for _, q in fall do
				local k = now - q.t
				if k > 0 then
					local y = q.from.Y + q.up * k - g * k * k / 2
					local down = y <= C.floor + q.s * 0.5
					q.land = q.land or (down and k) or nil
					local kk = min(k, q.land or k)
					local p = q.from + q.v * kk
					q.w.put(F(p.X, max(C.floor + q.s * 0.5, y), p.Z) * A(kk * 4, q.a, kk * 3), 0)
				end
			end
			-- (and behind it the arch it never finished goes on standing, with the sky in it)
			local k = now - t - 0.2
			last.raise(0.9 * clamp01(k / 0.9))
			last.light(ease((k - 0.9) / 0.4))
			if prev then
				prev(now, dt)
			end
		end
		C:at(t + 1.45, function()
			C:sound("holy.chime", C:p(-0.4, 0, 0.6))
			C:fx("ring", C.foot + UP * 0.2, H * 0.5)
		end)
	end
end

return ClimbScenes
