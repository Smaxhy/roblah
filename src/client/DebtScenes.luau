--!nocheck
--[[
	THE DEBT, FILMED (BitLeveling, client). Act 2 of the Measure (docs/ENDGAME_ARCS.md), on the same kit as
	client/MeasureScenes (its lines and words are client/MeasureLook's, its ink client/LedgerLook's):

		DebtScenes.clerk(P, S, d, api)   ten seconds, once: between shelves as high as towers a Clerk walks up to
		                                 you with a book, your moves stand in the air as it reads them, and one of
		                                 them is crossed out
		DebtScenes.stagings(S, help)     THE AUDITOR comes in (S.ledger): it is sitting there shut, like a book. It opens
		DebtScenes.phases(W, help)       W.pens: a second pen. W.reads: it turns back to the first page, for you
		DebtScenes.falls(D)              D.pages: it comes apart into pages, and one is left: four names, crossed
		                                 out, and one of the lines stops half way
]]
local DebtScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min, floor = math.rad, math.sin, math.cos, math.pi, math.max, math.min, math.floor
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, CHALK, GOLD, RED, PAPER, WINE, INK, BRASS = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(232, 92, 84), rgb(236, 228, 208), rgb(116, 40, 46), rgb(34, 32, 48), rgb(206, 160, 82)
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
local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
-- its book, open (1) or shut round it (0); the leaves turn on its back
local function leaves(k: number, more: any?): any
	local o = { LeafR = ry(-(1 - k) * 96), LeafL = ry((1 - k) * 96) }
	for j, v in more or {} do
		o[j] = v
	end
	return o
end
DebtScenes.leaves = leaves
local function chalk(C: any): any
	local Look = client("MeasureLook")
	local s = if Look then Look.scene() else { say = function() end, step = function() end, over = function() end }
	s.look = Look
	if C.P then
		C.P.cleanup = C.P.cleanup or {}
		table.insert(C.P.cleanup, s.over)
	end
	return s
end
-- a loose page: paper with lines on it, thin, turning as it goes
local function pageOf(parent: any, s: number): any
	local w: any = { parts = {} }
	local function bit(size: Vector3, color: Color3, off: CFrame)
		local p = Instance.new("Part") :: any
		p.Name = "LoosePage"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.Color, p.Material = size, color, M.Fabric
		p.Parent = parent
		table.insert(w.parts, { p = p, off = off })
	end
	-- (bent a little down its middle, so it is never a flat card)
	for k = -1, 1, 2 do
		bit(V(0.62 * s, 1.7 * s, 0.03), PAPER, F(k * 0.3 * s, 0, 0) * ry(k * 13))
		for j = 0, 2 do
			bit(V((0.44 - 0.1 * (j % 2)) * s, 0.07 * s, 0.05), INK, F(k * 0.3 * s, (0.5 - j * 0.42) * s, 0) * ry(k * 13))
		end
	end
	function w.put(cf: CFrame, a: number?)
		for _, q in w.parts do
			q.p.CFrame = cf * q.off
			if a then
				q.p.Transparency = a
			end
		end
	end
	function w.gone()
		for _, q in w.parts do
			q.p:Destroy()
		end
		w.parts = {}
	end
	return w
end
DebtScenes.pageOf = pageOf

-- ══ THE CLERK ═══════════════════════════════════════════════════════════════════════════
DebtScenes.CLERK = 10
function DebtScenes.clerk(P: any, S: any, d: any, api: any): boolean
	local Scenes, Look, Actors = client("GateScenes"), client("MeasureLook"), client("Actors")
	local mid, at = v3(d.hall), v3(d.at)
	if not (Scenes and Scenes.stage and Look and Actors and mid and at) then
		return false
	end
	local W, D = tonumber(d.wide) or 70, tonumber(d.deep) or 90
	local way = V(mid.X - at.X, 0, mid.Z - at.Z)
	way = if math.abs(way.Z) >= math.abs(way.X) then V(0, 0, if way.Z >= 0 then 1 else -1) else V(if way.X >= 0 then 1 else -1, 0, 0)
	local side = way:Cross(UP)
	local K = Scenes.stage(P, S, api, CHALK)
	if not K then
		return false
	end
	local clerk = Actors.monster(S.folder, "measure_clerk", { scale = 1.12 })
	if not clerk then
		K.back()
		return false
	end
	P.followsMe = false
	local ink = Look.scene()
	table.insert(P.cleanup, ink.over)
	table.insert(P.cleanup, function()
		pcall(clerk.destroy, clerk)
	end)
	local a = K.a
	local floorY = mid.Y
	local near = mid - way * (D / 2)
	local function hall(f: number, s: number, u: number): Vector3
		return near + way * (D * f) + side * s + UP * u
	end
	local high = tonumber(d.high) or 40
	local start = V(at.X, floorY, at.Z) + way * max(2, (near - at):Dot(way) - 4)
	start = V(start.X, api.groundY(start + UP * 5, K.ignore), start.Z)
	local stop = hall(0.16, 0, 0)
	local from, meet = hall(0.62, 0, 0), stop + way * 11
	a:place(CFrame.lookAt(start, start + way))
	a:mood("calm")
	clerk:place(CFrame.lookAt(from, from - way))
	-- (its lamp: what you see of it first)
	local lampAt = K.light(from + UP * 6, rgb(255, 214, 150), 0.55, 24)
	local cHead = 5.6
	K.every(function(_: number, dt: number)
		ink.step(dt or 1 / 60)
		if not clerk.dead then
			clerk:step(dt or 1 / 60)
			local g = clerk.ground or CFrame.new(from)
			lampAt.Parent.CFrame = F(g.Position + UP * 7 - way * 2)
			local okH, h = pcall(clerk.head, clerk)
			if okH and h then
				cHead = h.Y - floorY
			end
		end
	end)

	-- 1. the hall: towers of books, and one small light coming down between them
	P:shot(2.4, api.MOVES.dolly(hall(0.2, -W / 2 + 26, 3), hall(0.25, -W / 2 + 34, 4.2), hall(0.4, -W / 2, high * 0.5), hall(0.6, 0, 6)), { ease = "inOut", fov = { 74, 44 }, roll = { 6, 0 }, collide = false })
	P:at(0, function()
		api.sound("wind.suck", mid, { rank = 1, volume = 0.55 })
		clerk:walk(meet, 4.6, {})
	end)
	for i = 0, 8 do
		P:at(0.3 + i * 0.5, function()
			api.sound("heavy.hit", clerk.ground and clerk.ground.Position or from, { rank = 1, volume = 0.18 + i * 0.03, pitch = 0.75 })
			api.call("UiSounds", "play", "tick")
		end)
	end
	-- 2. you, coming in; and you stop
	P:at(2.4, function()
		a:walk(stop, 1.5, { ease = "out" })
		a:look(hall(0.6, 0, 6))
	end)
	local fc = stop + way * 9.5 - side * 4.4
	P:shot(1.8, api.MOVES.dolly(fc + UP * 2.2, fc + way * 1.4 + UP * 2.7, start:Lerp(stop, 0.7) + UP * 3.6, stop + UP * 4.2), { ease = "out", fov = { 52, 42 }, roll = { -2, 0 }, collide = false })
	-- 3. over your shoulder: it has stopped, and it reads. They stand in the air, one under another
	local names = {}
	for i, n in type(d.moves) == "table" and d.moves or {} do
		if i <= 5 and type(n) == "string" then
			table.insert(names, n)
		end
	end
	if #names == 0 then
		names = { "EVERYTHING YOU KNOW" }
	end
	local T3 = 4.2
	local eye = stop - way * 5.4 + side * 3.6 + UP * 5
	local board = meet + UP * (cHead + 4.4) + way * 1.5
	P:shot(2.9, api.MOVES.dolly(eye, eye + way * 2.2 - side * 0.8 - UP * 0.4, meet + UP * 5, meet + UP * 6.6), { ease = "smooth", fov = { 52, 44 }, roll = { 2, 0 }, collide = false })
	P:at(T3 + 0.2, function()
		a:look(meet + UP * 6)
	end)
	local step = min(0.42, 1.9 / #names)
	local gap = 1.36
	local taken = 1
	for i, n in names do
		if n == d.taken then
			taken = i
		end
	end
	local function row(i: number): Vector3
		return board + UP * ((#names - i) * gap - (#names - 1) * gap * 0.35)
	end
	local size = 1.0
	-- (each on a strip of paper torn off its page, out of the book and up into the air)
	local strips = {}
	local wide = 3
	for _, n in names do
		wide = max(wide, #n * size * 0.56 + 1.2)
	end
	for i = 1, #names do
		local s: any = { i = i, t = T3 + 0.4 + (i - 1) * step, tilt = ((i * 37) % 7 - 3) * 0.7 }
		s.p = K.part(V(wide, 1.16, 0.05), F(row(i)), rgb(186, 174, 146), M.Fabric, 1)
		s.q = K.part(V(wide - 0.5, 0.05, 0.07), F(row(i)), rgb(150, 160, 190), M.SmoothPlastic, 1)
		s.p.Name, s.q.Name = "Strip", "StripRule"
		strips[i] = s
	end
	local front = CFrame.lookAt(V(0, 0, 0), -way) -- (their faces: to you)
	local T4 = 7.1
	local cut = K.part(V(0.05, 0.13, 0.13), F(row(taken)), RED, M.SmoothPlastic, 1) :: any
	cut.Shape, cut.Name = Enum.PartType.Cylinder, "Strike"
	K.every(function(t: number)
		local out = clamp01((t - 9.3) / 0.25)
		for _, s in strips do
			local k = 1 - (1 - clamp01((t - s.t) / 0.32)) ^ 3
			local at = row(s.i) + UP * (size * 0.5)
			local fall = if s.i == taken then max(0, t - T4 - 1.0) else 0
			local cf = F((meet + UP * 4.4):Lerp(at, k) - UP * (fall * fall * 5) + way * 0.35) * front * A(0, (1 - k) * 2.4, rad(s.tilt + fall * 24))
			s.p.CFrame, s.q.CFrame = cf, cf * F(0, -0.46, 0)
			s.p.Transparency = if t < s.t then 1 else out
			s.q.Transparency = s.p.Transparency
			s.cf = cf
		end
		local k = clamp01((t - T4 - 0.45) / 0.42)
		local s = strips[taken]
		if k > 0 and s then
			local long = max(0.1, (wide + 0.7) * k)
			cut.Size = V(long, 0.13, 0.13)
			cut.CFrame = s.cf * rz(-2) * F((wide + 0.7) / 2 - long / 2, 0.04, -0.1)
			cut.Transparency = out
		end
	end)
	for i, n in names do
		P:at(T3 + 0.45 + (i - 1) * step, function()
			ink.say(function()
				Look.number(row(i), string.upper(n), { life = 9.3 - (T3 + 0.45 + (i - 1) * step), size = size, color = INK, top = true, of = function(): Vector3?
					local s = strips[i]
					return s.cf and s.cf.Position - UP * (size * 0.5) - way * 0.2
				end })
			end)
			api.sound("arcane.shimmer", board, { rank = 1, volume = 0.35 })
			api.call("UiSounds", "play", "tick")
		end)
	end
	-- 4. close on the one it stopped at; and the line goes through it
	local spot = row(taken) + UP * (size * 0.5)
	local half = max(2.6, wide * 0.55)
	P:shot(1.55, api.MOVES.dolly(spot - way * (half * 2.7) + side * (half * 0.5) - UP * 0.8, spot - way * (half * 2.1) - side * (half * 0.2) - UP * 0.2, spot, spot + side * 0.2), { ease = "out", fov = { 46, 40 }, roll = { -3, 1 }, collide = false })
	P:at(T4 + 0.45, function()
		api.sound("earth.scrape", spot, { rank = 1, volume = 0.5 })
	end)
	P:at(T4 + 0.88, function()
		api.call("CombatFx", "impactFrame", "white")
		api.call("CombatFx", "shake", 0.35)
		api.sound("metal.clang", spot)
		a:look(meet + UP * 3)
	end)
	-- 5. you feel where it was; the Clerk shuts the book and is gone between the shelves
	local T5 = 8.65
	local fc2 = stop + way * 7 - side * 3
	P:shot(0.75, api.MOVES.dolly(fc2 + UP * 3.4, fc2 - way * 1.2 + UP * 3.9, stop + UP * 4, stop + UP * 4.3), { ease = "out", fov = { 44, 36 }, collide = false })
	P:at(T5, function()
		a:mood("fierce")
		clerk:walk(meet + way * 9 + side * 12, 1.1, {})
	end)
	P:shot(0.6, api.MOVES.dolly(stop - way * 6 + side * 2.4 + UP * 4, S.cam.Position, hall(0.6, 0, 6), S.camAhead), { ease = "inOut", fov = { 56, S.camFov }, collide = false })
	P:at(9.5, function()
		K.back()
		api.card({ style = "soft", rank = d.rank, color = CHALK, kicker = d.kicker, title = d.title, sub = d.sub, hold = 2.2 })
	end)
	P.grade = function(t: number)
		local k = clamp01((t - 9.3) / 0.7)
		local b = clamp01((t - T4 - 0.86) / 0.08) * (1 - clamp01((t - T4 - 1) / 0.6))
		return { bri = -0.05 * (1 - k) + 0.05 * b, sat = -0.22 * (1 - k) - 0.4 * b, con = 0.16 * (1 - k), tint = WHITE:Lerp(rgb(246, 232, 214), (1 - k)) }
	end
	P.vignette = function(t: number)
		return 0.4 * (1 - clamp01((t - 9.3) / 0.7))
	end
	P.handBack = { keep = true }
	return true
end

-- ══ IT COMES IN ═════════════════════════════════════════════════════════════════════════
function DebtScenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	S.ledger = function(C)
		local H, f = C.H, C.foot
		local ink = chalk(C)
		local Look = ink.look
		local bow = { Torso = rx(-26), Head = rx(-34), ArmR = rx(18) * rz(8), ArmL = rx(24) * rz(-10) }
		C:pose(0, 0.01, leaves(0, bow))
		C:still(0, 2.5)
		local OPEN, WAKE = 1.75, 3.45
		-- 1. from low, along the runner: something shut, as tall as a gate, with a light in the gap
		C:shot(1.6, C:out(1.5, 0.35, 0.05), C:out(1.12, 0.2, 0.07), C:p(0, 0, 0.5), C:p(0, 0, 0.42), { ease = "inOut", fov = { 48, 44 }, roll = { 3, 0 } })
		-- 2. it opens: both leaves, at you
		C:shot(1.35, C:out(0.82, -0.34, 0.1), C:out(1.18, -0.2, 0.14), C:p(0, 0, 0.52), C:p(0, 0, 0.5), { ease = "outExpo", fov = { 66, 58 }, roll = { -5, 1 } })
		-- 3. and looks up from its writing
		C:frame(1.5, { what = "face", yaw = 16, up = -0.12, fill = 0.5 }, { what = "face", up = -0.06, fill = 0.86 }, { ease = "smooth", fov = { 44, 34 } })
		C:pose(OPEN - 0.25, OPEN, leaves(-0.04, bow), "in")
		C:pose(OPEN, OPEN + 0.42, leaves(1.12, { Torso = rx(-14), Head = rx(-26), ArmR = rx(30) * rz(30), ArmL = rx(20) * rz(-34) }), "out")
		C:pose(OPEN + 0.42, OPEN + 0.9, leaves(1, { Torso = rx(-16), Head = rx(-30), ArmR = rx(46) * rz(10), ArmL = rx(16) * rz(-16) }), "smooth")
		C:pose(WAKE, WAKE + 0.35, leaves(1, { Torso = rx(-4), Head = rx(4), ArmR = rx(30) * rz(12), ArmL = rx(8) * rz(-10) }), "out")
		C:finish(4.45)
		local fly = {}
		for i = 1, if C.low then 5 else 12 do
			local p = pageOf(C.S.folder, H * 0.045)
			p.put(F(f + UP * 500), 1)
			table.insert(C.P.cleanup, p.gone)
			table.insert(fly, { p = p, i = i, a = i * 2.39, u = 0.3 + 0.55 * ((i * 7) % 12) / 12 })
		end
		C.each = function(t: number, dt: number)
			ink.step(dt)
			local s = t - OPEN - 0.06
			for _, q in fly do
				if s > 0 then
					-- (out of the gap with the air, up, and down like leaves)
					local r = H * (0.1 + 0.62 * (1 - math.exp(-s * 2.2)))
					local y = C.floor + H * q.u + H * 0.12 * sin(min(s, 1.4) * 2.2) - H * 0.13 * s
					local c = C.foot + C.side * (cos(q.a) * r) + C.front * (H * 0.12 + math.abs(sin(q.a)) * r * 0.8)
					q.p.put(F(c.X, max(C.floor + 0.3, y), c.Z) * A(s * 2.1 + q.i, s * 1.7 + q.a, sin(s * 3 + q.i) * 0.7), clamp01((t - 3.9) / 0.4))
				end
			end
			C:lights(0.24 + 0.1 * clamp01((t - WAKE) / 0.5)) -- (white paper takes little light: any more and it burns)
			if C.key then
				C.key.Brightness = if t < 2.95 then 0.85 else 0.16
			end
			C:eyes(if t < WAKE then 0 elseif t < WAKE + 0.1 then 1 elseif t < WAKE + 0.2 then 0.1 else 1)
			if C.eyeLight then
				C.eyeLight.Brightness *= 0.3
				C.eyeLight.Color = rgb(255, 238, 206)
			end
		end
		grade(C, { { 0, -0.05, -0.22, 0.18, rgb(248, 232, 212), 0.5 }, { WAKE, -0.04, -0.2, 0.18, rgb(248, 238, 226), 0.45 }, { WAKE + 0.7, 0, 0, 0.12, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(C:p(0.8, 0.25, 0.95), rgb(255, 230, 190), H * 2.2, 1.2)
			C:sound("wind.suck", f, { rank = 1, volume = 0.4 })
		end)
		C:at(OPEN, function()
			C:sound("wind.gust", C:p(0, 0, 0.5))
			C:sound("heavy.hit", f)
			C:shake(0.4)
			C:fx("ring", f + UP * 0.3, H * 0.7)
		end)
		C:at(OPEN + 0.95, function()
			-- (and it goes on writing: a line, to your feet)
			C:sound("earth.scrape", f, { rank = 1, volume = 0.4 })
			if Look then
				ink.say(function()
					Look.ruler(f + C.front * (H * 0.22) + UP * 0.3, f + C.front * (H * 1.1) + UP * 0.3, { life = 1.8, draw = 0.6, every = 3.4, tall = 1.3, w = 0.26, color = RED })
				end)
			end
		end)
		C:at(WAKE, function()
			C:sound("holy.chime", C:p(0, 0, 0.7))
		end)
		show(C, 4.45, { loud = 1.0, ground = false })
	end
end

-- ══ IT CHANGES ══════════════════════════════════════════════════════════════════════════
function DebtScenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	-- AT HALF: A SECOND PEN, out of the spine of the book
	W.pens = function(C)
		local H, T = C.H, 1.45
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.4, leaves(1, { Torso = rx(-20) * ry(-12), Head = rx(-20) * ry(-24), ArmL = rx(150) * rz(-24), ArmR = rx(20) * rz(16) }), "out")
		C:pose(0.5, T - 0.12, leaves(0.72, { Torso = rx(-26) * ry(-18), Head = rx(-26) * ry(-20), ArmL = rx(168) * rz(-14), ArmR = rx(26) * rz(20) }), "inOut")
		C:pose(T, T + 0.12, leaves(1.16, { Torso = rx(8), Head = rx(12), ArmL = rx(60) * rz(-66), ArmR = rx(60) * rz(66) }), "out")
		C:frame(0.75, { what = "face", yaw = -24, up = -0.14, fill = 0.5 }, { what = "face", up = -0.06, fill = 0.72 }, { ease = "smooth", fov = { 44, 40 } })
		C:shot(T - 0.75, C:p(0.42, -0.5, 0.62), C:p(0.5, -0.36, 0.74), C:p(0, -0.16, 0.72), C:p(-0.05, -0.12, 0.86), { ease = "in", fov = { 58, 62 }, roll = { -7, -2 } })
		C:frame(3 - 0.7 - T, { what = "whole", yaw = 22, up = -0.34, fill = 0.92 }, { what = "whole", up = -0.28, fill = 0.78 }, { ease = "outExpo", fov = { 48, 56 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, leaves(1), "inOut")
		C:still(T, 2.6)
		hush(C, T)
		heat(C, T, C.hue)
		local prev = C.each
		C.each = function(t: number, dt: number)
			ink.step(dt)
			if prev then
				prev(t, dt)
			end
		end
		C:at(0.5, function()
			C:sound("earth.scrape", C:p(0, 0, 0.8))
		end)
		burst(C, T, function()
			C:sound("metal.clang", C:p(0, 0.4, 0.6))
			if Look then
				-- (two lines at once, crossed over your way in)
				ink.say(function()
					for s = -1, 1, 2 do
						Look.ruler(C.foot + C.side * (s * H * 0.62) + C.front * (H * 0.2) + UP * 0.35, C.foot - C.side * (s * H * 0.34) + C.front * (H * 1.05) + UP * 0.35, { life = 1.5, draw = 0.2, every = 4, tall = 1.5, w = 0.34, color = RED })
					end
				end)
			end
		end)
	end
	-- THE LAST TENTH: IT READS YOU BACK. It turns to the first page: yours
	W.reads = function(C)
		local H, T = C.H, 1.5
		local ink = chalk(C)
		local Look = ink.look
		local low_ = { Torso = rx(-30), Head = rx(-36), ArmR = rx(64) * rz(-12), ArmL = rx(64) * rz(12) }
		C:pose(0, 0.5, leaves(0.55, low_), "out")
		C:pose(0.6, T - 0.1, leaves(0.05, low_), "in")
		C:pose(T, T + 0.16, leaves(1.1, { Torso = rx(-2), Head = rx(12), ArmR = rx(96) * rz(26), ArmL = rx(40) * rz(-40) }), "out")
		C:pose(T + 0.3, T + 0.6, leaves(1, { Torso = rx(-6), Head = rx(8), ArmR = rx(88) * rz(6), ArmL = rx(30) * rz(-26) }), "smooth")
		C:frame(0.7, { what = "whole", yaw = -16, up = -0.3, fill = 0.82 }, { what = "whole", up = -0.32, fill = 0.94 }, { ease = "smooth", fov = { 52, 46 }, roll = { 0, 3 } })
		C:shot(T - 0.7, C:out(0.62, 0.3, 0.12), C:out(0.5, 0.18, 0.2), C:p(0, 0, 0.55), C:p(0, 0, 0.62), { ease = "in", fov = { 60, 54 }, roll = { 5, 0 } })
		C:frame(3 - 0.7 - T, { what = "face", yaw = 12, up = -0.1, fill = 0.56 }, { what = "face", up = -0.06, fill = 0.84 }, { ease = "outExpo", fov = { 44, 38 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, leaves(1), "inOut")
		hush(C, T)
		local prev = C.each
		C.each = function(t: number, dt: number)
			ink.step(dt)
			if prev then
				prev(t, dt)
			end
			if t > T + 0.12 then
				C:lights(0.34) -- (the flash is over: its paper is read by a small light)
			end
		end
		C.P.grade = function(t: number)
			t /= (C.P.scaled or 1)
			local k = clamp01(t / 0.4) * (1 - clamp01((t - 2.3) / 0.6))
			-- (its pages are white: the close look has to be darker, or they burn)
			return { bri = -(0.07 + 0.05 * clamp01((t - T) / 0.1)) * k, sat = -0.7 * k, con = 0.05 + 0.2 * k, tint = WHITE:Lerp(rgb(250, 236, 216), k) }
		end
		for i = 0, 5 do
			C:at(0.55 + i * 0.13, function()
				C:sound("wind.gust", C:p(0, 0, 0.6), { rank = 1, volume = 0.16 })
			end)
		end
		burst(C, T, function()
			C:sound("heavy.hit", C.foot)
			C:fx("ground", C.foot, H * 0.4)
			if Look then
				ink.say(function()
					Look.number(C:p(0.1, 0, 1.0), "PAGE 1", { life = 1.3, size = H * 0.13, color = WHITE, top = true })
				end)
			end
		end)
	end
end

-- ══ IT FALLS ════════════════════════════════════════════════════════════════════════════
DebtScenes.FOUR = { "CORROW", "ISAURA", "MARROWEN", "SAVERNE" }
function DebtScenes.falls(D: any)
	D.pages = function(C, _K, t)
		local H = C.H
		local ink = chalk(C)
		local Look = ink.look
		C:pose(t, t + 0.14, leaves(1.2, { Torso = rx(14) * rz(5), Head = rx(18), ArmR = rx(20) * rz(60), ArmL = rx(20) * rz(-60) }), "out")
		C:pose(t + 0.14, t + 0.6, leaves(0.8, { Torso = rx(-10) * rz(-4), Head = rx(-16), ArmR = rx(40) * rz(20), ArmL = rx(40) * rz(-20) }), "smooth")
		C:pose(t + 0.6, t + 1.05, leaves(0.25, { Torso = rx(-38), Head = rx(-40), ArmR = rx(50) * rz(-6), ArmL = rx(50) * rz(6) }), "in")
		C:move(t + 0.55, t + 1.05, C:feet(V(0, -H * 0.06, 0)), "in")
		C:at(t + 0.05, function()
			C:sound("wind.gust", C:p(0, 0, 0.6))
			C:sound("heavy.hit", C:p(0, 0, 0.5))
		end)
		C:burn(t + 0.8, t + 1.45)
		-- its pages: all of them, up and out, each to wherever it belongs
		local fly = {}
		local r = C.rng
		for i = 1, if C.low then 8 else 20 do
			local p = pageOf(C.S.folder, H * r:NextNumber(0.03, 0.05))
			p.put(F(C.foot + UP * 500), 1)
			table.insert(C.P.cleanup, p.gone)
			local a = i * 2.39
			table.insert(fly, { p = p, t = t + 0.1 + i * 0.05, from = C:p(0.05, (i % 2 * 2 - 1) * 0.12, 0.35 + 0.4 * ((i * 5) % 9) / 9), v = V(cos(a), 0, sin(a)) * (H * r:NextNumber(0.24, 0.5)), up = H * r:NextNumber(0.3, 0.55), i = i })
		end
		local prev = C.each
		C.each = function(s: number, dt: number)
			ink.step(dt)
			for _, q in fly do
				local k = s - q.t
				if k > 0 then
					local at = q.from + q.v * k + UP * (q.up * k)
					q.p.put(F(at) * A(k * 3 + q.i, k * 2.2, sin(k * 4 + q.i)), clamp01((k - 1.1) / 0.5))
				end
			end
			if prev then
				prev(s, dt)
			end
		end
		-- one stays: four names, and a line through each; the last of the lines stops half way
		C:at(t + 1.4, function()
			C:sound("holy.chime", C:p(0, 0, 0.4))
			C:fx("ring", C.foot + UP * 0.2, H * 0.5)
			if Look then
				local size, gap = H * 0.07, H * 0.088
				for i, n in DebtScenes.FOUR do
					local at = C:p(0, 0, 0.06) + UP * ((4 - i) * gap)
					Look.number(at, n, { life = 6, size = size, color = CHALK })
					local w = #n * size * 0.34 + size * 0.3
					local line = at + UP * (size * 0.5) + C.front * 0.4
					task.delay(0.25 + i * 0.16, function()
						Look.ruler(line + C.side * w, line + C.side * (if i == 4 then w * 0.05 else -w), { life = 5.4 - i * 0.16, draw = 0.22, every = 200, tall = 0.05, w = 0.42, color = RED, side = UP, alpha = 0.95, fade = 0.8 })
					end)
				end
			end
		end)
	end
end

return DebtScenes
