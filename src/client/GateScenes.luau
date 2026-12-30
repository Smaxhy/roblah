--[[
	WHAT A GATE DOES TO YOU (BitLeveling, client): its end, good or bad, and a door that shuts behind you.
	You act in all three: a double of you (client/Actors), in your own clothes, with your own weapon. You
	yourself are never moved; you are only not drawn until the double is gone.

		GateScenes.cleared(P, S, d, api)   the last of it comes off your weapon, light breaks in over you,
		                                   and the camera goes back behind you
		GateScenes.failed(P, S, d, api)    you go down on a knee (or lie where you fell), and the dark takes
		                                   the floor from far off, until only what you stand on is left
		GateScenes.closes(P, S, d, api)    a Double Dungeon: you run for the way back, and it comes down in
		                                   front of you; its seal lights; then the room shows itself
	Each writes the plan (shots, cues, P.tick) and returns true; false when there is no you to copy (then
	client/Cinematics films it the plain way).
]]
local GateScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min = math.rad, math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE = Color3.new(1, 1, 1)
local GOLD, COLD, DEAD, STONE = rgb(255, 206, 110), rgb(150, 200, 255), rgb(58, 60, 74), rgb(18, 18, 24)

-- (degrees, as client/PlayerAnim has them)
local KNEEL = { root = { 26, 8, 0, 1.12 }, neck = { 26, -6, 0 }, ra = { 58, -2, 0 }, la = { 20, 6, 0 }, rl = { 63, 7 }, ll = { -60, 7 } }
local LIE = { root = { -88, 0, 0, 2.48 }, neck = { 0, 26, 0 }, ra = { 14, 46, 0 }, la = { 26, 62, 0 }, rl = { 4, 12 }, ll = { -2, 9 } }
local PUSH = { root = { 17, 0, 0, 0.2 }, neck = { -24, 0, 0 }, ra = { 98, -7, 0 }, la = { 98, -7, 0 }, rl = { -30, 6 }, ll = { 32, 6 } }
local REACH = { root = { 20, -14, 0, 0.15 }, neck = { -14, 10, 0 }, ra = { 104, -4, 0 }, la = { -24, 18, 0 }, rl = { 38, 5 }, ll = { -36, 5 } }
local RAISED = { root = { -4, -34, 0 }, neck = { 0, 32, 0 }, ra = { 148, 10, 0 }, la = { 18, 22, 0 }, rl = { 14, 8 }, ll = { -14, 8 } }
local FLICKED = { root = { 9, 26, 0, 0.12 }, neck = { -4, -24, 0 }, ra = { -22, 40, 0 }, la = { 26, 12, 0 }, rl = { -20, 9 }, ll = { 20, 9 } }
local HOMEWARD = { root = { -3, 6, 0 }, neck = { -16, -4, 0 }, ra = { -2, 13, 0 }, la = { 2, 12, 0 }, rl = { 2, 7 }, ll = { -3, 6 } }

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function v3(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	return if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) and tonumber(t[3]) then V(t[1], t[2], t[3]) else nil
end
local function level(v: Vector3): Vector3?
	local q = V(v.X, 0, v.Z)
	return if q.Magnitude > 0.05 then q.Unit else nil
end

-- you, copied; the lens' room; blocks, lights and effects that go with the scene
local function stage(P: any, S: any, api: any, hue: Color3?, extra: { Instance }?): any
	local Actors, Pieces = client("Actors"), client("FxPieces")
	local body = S.char
	if not (Actors and body and S.root and S.folder) then
		return nil
	end
	local ok, a = pcall(Actors.double, S.folder, body)
	if not (ok and a and a.root) then
		return nil
	end
	local ignore = table.clone(S.ignore or {})
	for _, x in extra or {} do
		table.insert(ignore, x)
	end
	P.ignore = ignore
	local class = tostring(body:GetAttribute("Class") or "fighter")
	local feet = V(S.me.X, api.groundY(S.me, ignore), S.me.Z)
	local look = nil
	if Pieces then
		local okL, l = pcall(Pieces.look, { at = feet + UP * 3, dir = S.facing, hue = hue, me = true, tier = 4, class = class, floor = feet.Y, element = "physical" })
		look = if okL then l else nil
	end
	local low = look ~= nil and look.low == true
	local K: any = { a = a, low = low, class = class, feet = feet, ignore = ignore, ticks = {} }
	K.fx = function(name: string, ...)
		api.call("SceneSfx", "fx", name, ...)
		if look and Pieces then
			local okF, why = pcall(Pieces[name], look, ...)
			if not okF then
				warn("[GateScenes] " .. name .. ": " .. tostring(why))
			end
		end
	end
	K.room = function(from: Vector3, way: Vector3, most: number): number
		return api.probe(from, way, most, ignore)
	end
	K.part = function(size: Vector3, cf: CFrame, color: Color3, material: any, clear: number?): BasePart
		local p = Instance.new("Part") :: any
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Name = "Set"
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, cf, color, material, clear or 0
		p.Parent = S.folder
		return p
	end
	K.light = function(at: Vector3, color: Color3, bright: number, range: number): (any, BasePart)
		local holder = K.part(V(0.2, 0.2, 0.2), F(at), color, M.SmoothPlastic, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = color, bright, range, false
		l.Parent = holder
		return l, holder
	end
	K.every = function(f)
		table.insert(K.ticks, f)
	end
	K.over = function(t0: number, t1: number, f: (number) -> ())
		local done = false
		K.every(function(t: number)
			if t >= t0 and not done then
				local k = clamp01((t - t0) / max(1e-3, t1 - t0))
				f(k)
				done = k >= 1
			end
		end)
	end
	-- (while the double acts, the one it was copied from isn't drawn)
	local hidden: { [BasePart]: number } = {}
	for _, q in body:GetDescendants() do
		if q:IsA("BasePart") then
			local okH, was = pcall(function()
				return (q :: any).LocalTransparencyModifier
			end)
			hidden[q] = if okH then was or 0 else 0
		end
	end
	local function set(q: any, to: number)
		q.LocalTransparencyModifier = to
	end
	local over = false
	K.back = function()
		if over then
			return
		end
		over = true
		for q, was in hidden do
			pcall(set, q, was)
		end
		pcall(a.destroy, a)
	end
	for q in hidden do
		pcall(set, q, 1)
	end
	P.tick = function(t: number, dt: number)
		if not over then
			for q in hidden do
				pcall(set, q, 1)
			end
			if not a.dead then
				a:step(dt)
			end
		end
		for _, f in K.ticks do
			f(t, dt)
		end
	end
	P.cleanup = P.cleanup or {}
	table.insert(P.cleanup, K.back)
	-- where the lens has room in front of you: as you really face, or turned to where there is some
	K.facing = function(most: number): Vector3
		local best, got = S.facing, -1
		for _, turn in { 0, 40, -40, 80, -80, 125, -125, 180 } do
			local w = A(0, rad(turn), 0):VectorToWorldSpace(S.facing)
			local free = min(K.room(feet + UP * 2.4, w, most), most) - math.abs(turn) * 0.015
			if free > got + 0.6 then
				best, got = w, free
			end
		end
		return best
	end
	return K
end

GateScenes.stage = stage -- (client/MeasureScenes films on it too)

-- ── CLEARED ─────────────────────────────────────────────────────────
GateScenes.CLEARED = 3
function GateScenes.cleared(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, GOLD)
	if not K then
		return false
	end
	local a, feet = K.a, K.feet
	local face = K.facing(12)
	local side = face:Cross(UP).Unit
	local far = min(9, K.room(feet + UP * 1.2, face, 11) - 1)
	a:place(CFrame.lookAt(feet, feet + face))
	local blade = K.class == "fighter" or K.class == "assassin" or K.class == "tanker"
	a:snap(RAISED)
	a:mood("fierce")

	-- 1. close: the weapon comes across and down, and what was on it is gone
	local near = min(7, far)
	P:shot(0.85, api.MOVES.dolly(feet + face * near - side * 2.2 + UP * 2.9, feet + face * (near * 0.84) - side * 1.2 + UP * 3.3, feet + UP * 3.7 + side * 0.4, feet + UP * 4.2), { ease = "out", fov = { 52, 42 }, roll = { -7, -2 }, focus = feet + UP * 4 })
	P:at(0, function()
		api.call("CombatFx", "hitstop", 0.12)
		api.call("CombatFx", "impactFrame", "white")
		api.sound("gate.close", nil, { rank = d.rank })
	end)
	P:at(0.12, function()
		a:pose(FLICKED, 26)
		if blade then
			K.fx("cut", feet + face * 1.6 + side * 1.3 + UP * 3.2, (side * 0.45 + UP * -1).Unit, 3.4, 0.3, 0.24)
			K.fx("sparks", feet + face * 1 + side * 3 + UP * 0.6, 4, { dir = (UP * 0.35 + side + face * 0.4).Unit, n = 9, spread = 30 })
		else
			K.fx("ring", feet + UP * 0.1, 7)
		end
		api.call("UiSounds", "play", "whoosh")
	end)
	P:at(0.5, function()
		a:look(feet + face * 11 + UP * 10)
		a:pose(HOMEWARD, 6)
		a:mood("smile")
	end)

	-- 2. from the floor, up: the light finds you
	local rim = K.light(feet - face * 4 + UP * 9, rgb(255, 226, 176), 0, 22)
	local key = K.light(feet + face * 5 + side * 3 + UP * 7, rgb(255, 240, 214), 0, 20)
	P:shot(0.95, api.MOVES.dolly(feet + face * (far * 0.62) - side * 1.8 + UP * 0.45, feet + face * far - side * 2.6 + UP * 1.2, feet + UP * 2.8, feet + UP * 4.9), { ease = "smooth", fov = { 66, 60 }, roll = { 4, 0 } })
	P:at(0.85, function()
		K.fx("shafts", feet + UP * 7, 15)
		K.fx("ring", feet + UP * 0.1, 15)
		api.call("CombatFx", "emitAt", "motes", F(feet + UP * 0.5), if K.low then 14 else 34, GOLD, 1.8)
		api.call("UiSounds", "play", "unlock")
	end)
	K.over(0.85, 1.5, function(k)
		rim.Brightness, key.Brightness = 2.1 * k, 1.3 * k
	end)

	-- 3. behind you again, and back to where your own camera is
	P:shot(1.2, api.MOVES.dolly(feet - face * 5 + side * 2.4 + UP * 3.4, S.cam.Position, feet + face * 6 + UP * 4.6, S.camAhead), { ease = "inOut", fov = { 58, S.camFov } })
	P:at(1.8, function()
		K.back()
		api.card({ style = "slam", gate = true, rank = d.rank, color = GOLD, kicker = d.kicker, title = "GATE CLEARED", sub = d.title, over = true, hold = 1.4 }) -- (over: the keys are back before it goes)
	end)
	K.over(2.3, 3.05, function(k)
		rim.Brightness, key.Brightness = 2.1 * (1 - k), 1.3 * (1 - k)
	end)
	P.grade = function(t: number)
		local k = clamp01((t - 0.8) / 0.5)
		return { sat = -0.3 * (1 - k) + 0.12 * k, con = 0.2 - 0.1 * k, bri = -0.03 * (1 - k) + 0.02 * k, tint = WHITE:Lerp(rgb(255, 243, 218), 0.6 * k) }
	end
	P.handBack = { keep = true }
	return true
end

-- ── FAILED ─────────────────────────────────────────────────────────────
GateScenes.FAILED = 3
function GateScenes.failed(P: any, S: any, d: any, api: any): boolean
	local K = stage(P, S, api, COLD)
	if not K then
		return false
	end
	P.followsMe = false -- (you may be put back on your feet somewhere while it runs)
	local a, feet = K.a, K.feet
	local down = not S.alive
	local face = K.facing(11)
	local side = face:Cross(UP).Unit
	a:place(CFrame.lookAt(feet, feet + face))
	local far = min(6, K.room(feet + UP * 1.4, face, 8) - 1)
	if down then
		a:snap(LIE)
		a:mood("gone")
		-- (over them: the face first, turning as it leaves)
		P:shot(1.2, api.MOVES.dolly(feet - face * 1.6 + side * 1.2 + UP * 4.4, feet - face * 2.2 + side * 0.6 + UP * 5.6, feet - face * 1.7 + UP * 0.6, feet - face * 1.2 + UP * 0.6), { ease = "smooth", fov = { 46, 52 }, roll = { -16, -8 }, collide = false })
	else
		a:snap("recoil")
		a:mood("sad")
		P:shot(1.2, api.MOVES.dolly(feet + face * far + side * 1.7 + UP * 1.2, feet + face * (far * 0.9) + side * 1 + UP * 1.5, feet + UP * 3.3, feet + UP * 2.5), { ease = "smooth", fov = { 52, 44 }, roll = { 5, 1 } })
		P:at(0.14, function()
			a:pose(KNEEL, 7)
			a:look(nil)
		end)
		P:at(0.42, function()
			K.fx("dust", feet + face * 1.4, 4)
			api.call("CombatFx", "shake", 0.3)
			api.sound("steps.land", feet, { heavy = true })
		end)
	end
	-- (a heart, slower each time; the dark rolling in under it; shut over your name)
	local START, SHUT = 1.05, 2.6
	P.hit, P.rise = 1.25, { sound = "gate.down", volume = 0.7, pitch = 0.7 }
	P:at(0, function()
		api.call("UiSounds", "play", "defeat")
		api.sound("gate.whomp", feet, { volume = 0.6, pitch = 0.6 })
	end)
	for i = 0, 3 do
		P:at(0.3 + i * 0.52 + i * i * 0.05, function()
			api.sound("heart", feet, { volume = 1 - i * 0.2, pitch = 0.94 - i * 0.06 })
		end)
	end
	P:at(START, function()
		api.sound("void.suck", feet + UP * 6, { volume = 0.7, pitch = 0.55 })
	end)
	-- the dark comes in from all sides: walls of it, never quite even
	local over = K.room(feet + UP * 3, UP, 30)
	local tall = max(10, over)
	local n = if K.low then 14 else 24
	local dark = {}
	for i = 1, n do
		table.insert(dark, { t = i / n * 2 * pi, off = sin(i * 2.7) * 1.3 + (i % 3) * 0.5, p = K.part(V(1, tall + 8, 0.6), F(feet - UP * 60), rgb(2, 2, 4), M.SmoothPlastic, 1) })
		dark[i].p.Name = "Dark"
		-- (black smoke rolls off them inward: no straight edge of one is seen)
		if i % 2 == 0 then
			local puff = K.part(V(6, tall * 0.8, 4), F(feet - UP * 60), rgb(6, 6, 10), M.SmoothPlastic, 1)
			K.fx("fog", puff, rgb(6, 6, 10), 10, { thick = 0.85, rate = 6 })
			dark[i].puff = puff
		end
	end
	local cold = K.light(feet + face * 1.5 + UP * 7, rgb(196, 214, 255), 0, 17)
	K.over(0, 0.7, function(k)
		cold.Brightness = 2.4 * k
	end)
	K.over(START, SHUT, function(k)
		local e = k * k * (3 - 2 * k)
		for _, q in dark do
			local r = 44 + (6.5 - 44) * e + q.off * (1.4 - e)
			q.p.Size = V(2 * pi * (r + 2.5) / n * 1.25, tall + 8, 0.6)
			q.p.CFrame = CFrame.lookAt(feet + V(cos(q.t) * r, (tall + 8) / 2 - 2, sin(q.t) * r), feet + V(0, (tall + 8) / 2 - 2, 0))
			q.p.Transparency = max(0, 0.75 - k * 6)
			if q.puff then
				q.puff.CFrame = q.p.CFrame * F(0, -tall * 0.15, -2.6)
			end
		end
	end)
	-- up and away, till you are small in it
	local up = math.clamp(over - 1.5, 7, 21)
	P:shot(1.8, api.MOVES.dolly(feet - face * 3.4 + side * 1 + UP * min(6, up), feet - face * 2.4 + UP * (3 + up), feet + UP * 1.6, feet + UP * 0.6), { ease = "smooth", fov = { 56, 60 }, roll = { -3, 7 }, collide = false })
	P:at(1.25, function()
		api.card({ style = "soft", gate = true, rank = d.rank, color = rgb(170, 174, 190), kicker = d.kicker, title = "RAID FAILED", sub = d.title, hold = 1.3 })
	end)
	P:at(2.45, function()
		api.fadeTo(Color3.new(0, 0, 0), 0.5)
	end)
	P.grade = function(t: number)
		local k = clamp01(t / 0.8)
		k = k * k * (3 - 2 * k)
		return { sat = -0.85 * k, con = 0.08 + 0.14 * k, bri = -0.04 * k, tint = WHITE:Lerp(rgb(205, 215, 238), k) }
	end
	P.vignette = function(t: number)
		return 0.42 * clamp01(t)
	end
	P.handBack = { keep = true }
	return true
end

-- ── THE DOOR CLOSES ──────────────────────────────────────────────────
GateScenes.CLOSES = 3
GateScenes.WIDE, GateScenes.TALL = 22, 17
function GateScenes.closes(P: any, S: any, d: any, api: any): boolean
	local at = v3(d.at) or (S.me - S.facing * 10)
	local look = v3(d.look) or (S.me + S.facing * 30)
	-- (the server's own slab stands there already: it isn't drawn until this one is down)
	local real: BasePart? = nil
	pcall(function()
		for _, q in workspace:GetPartBoundsInRadius(at, 4) do
			if q:GetAttribute("Seal") then
				real = q
			end
		end
	end)
	local K = stage(P, S, api, COLD, if real then { real } else nil)
	if not K then
		return false
	end
	P.followsMe = false
	local a = K.a
	local inward = level(look - at) or S.facing
	local side = inward:Cross(UP).Unit
	local floor = api.groundY(at + inward * 5 + UP * 2, K.ignore)
	local base = V(at.X, floor, at.Z)
	local W, H = GateScenes.WIDE, GateScenes.TALL
	local deep = min(K.room(base + UP * 4, inward, 90), 90)
	if real then
		local r = real :: any
		r.LocalTransparencyModifier = 1
		table.insert(P.cleanup, function()
			pcall(function()
				r.LocalTransparencyModifier = 0
			end)
		end)
	end

	-- the stone, and what is cut into it: a ring for each rule, one great one round them
	local slab = K.part(V(W, H, 2.4), F(base + UP * 60), STONE, M.Basalt)
	slab.Name = "Door"
	local cuts = {}
	local function cut(x: number, y: number, len: number, turn: number, when: number)
		local p = K.part(V(len, 0.24, 0.3), F(base + UP * 60), DEAD, M.Slate)
		p.Name = "Carved"
		table.insert(cuts, { p = p, off = F(x, y, 1.22) * A(0, 0, turn), when = when })
	end
	local function ring(x: number, y: number, r: number, n: number, when: number)
		for i = 1, n do
			local t = i / n * 2 * pi
			cut(x + cos(t) * r, y + sin(t) * r, 2 * pi * r / n * 0.8, t + pi / 2, when + math.abs(sin(t / 2)) * 0.14)
		end
	end
	ring(0, 0.4, 6.6, if K.low then 16 else 30, 0.26)
	for i = 0, 2 do
		local t = rad(90 + i * 120)
		ring(cos(t) * 3.2, 0.4 + sin(t) * 3.2, 1.7, if K.low then 7 else 12, 0.1 * i)
		cut(cos(t) * 0.75, 0.4 + sin(t) * 0.75, 1.3, t, 0.05)
	end
	local facing = CFrame.lookAt(Vector3.zero, -inward) -- (its back to the way out: its cuts to the room)
	local function put(y: number)
		local cf = F(base + UP * (y + H / 2) + inward * 1.6) * facing.Rotation
		slab.CFrame = cf
		for _, c in cuts do
			c.p.CFrame = cf * c.off
		end
	end
	local DOWN = 0.95
	put(H * 0.97)
	local shut = false
	K.over(0.12, DOWN, function(k)
		put(H * 0.97 * (1 - k * k * k))
	end)

	-- you, running for it
	local from = base + inward * math.clamp(deep - 6, 9, 25)
	local to = base + inward * 5.6
	a:place(CFrame.lookAt(from, base))
	a:walk(to, DOWN - 0.04, { run = true, ease = "linear", after = function()
		a:pose(REACH, 16)
	end })
	a:look(base + UP * 4)
	a:mood("afraid")

	-- 1. from outside: your face, until the stone is down between you
	-- (the way out climbs: the lens stands on it, at the height of a face)
	local out = base - inward * 7.5
	local step = api.groundY(out + UP * 9, K.ignore)
	local eye0 = V(out.X, max(floor, step) + 2.7, out.Z) + side * 1.2
	local clear = eye0 - (base + UP * 5)
	if step - floor < 8 and K.room(base + UP * 5 + inward * 1, clear, 12) >= clear.Magnitude then
		P:shot(DOWN, api.MOVES.dolly(eye0, eye0 + inward * 1.2 - UP * 0.4, base + inward * 9 + UP * 4.4, base + inward * 6 + UP * 3.8), { ease = "linear", fov = { 62, 48 }, roll = { -3, 2 }, collide = false })
	else
		local eye = base + inward * 17 + side * 6 + UP * 2.4
		P:shot(DOWN, api.MOVES.dolly(eye, eye - inward * 3, base + inward * 9 + UP * 4, base + inward * 2 + UP * 5), { ease = "linear", fov = { 66, 58 }, roll = { -4, 1 } })
	end
	P:at(0, function()
		api.sound("gate.red", base + UP * 8, { rank = d.rank })
		-- (stone running down in its grooves, all the way: client/SceneSfx has the weight at the bottom)
		api.sound("earth.scrape", base + UP * 9, { volume = 1, pitch = 0.6 })
		api.call("CombatFx", "shake", 0.3)
	end)

	-- 2. inside: it's down. your hands on it, and it wakes
	P:at(DOWN, function()
		shut = true
		put(0)
		api.flash(Color3.new(0, 0, 0), 1, 0.22)
		api.call("CombatFx", "impactFrame", "black")
		api.call("CombatFx", "shake", 1)
		a:place(CFrame.lookAt(base + inward * 5, base))
		a:snap(PUSH)
		K.fx("dust", base + inward * 3.4, 9)
		K.fx("smoke", base + inward * 3.6, 7, 1.1)
	end)
	local open = K.room(base + inward * 5 + UP * 3, side, 14) >= K.room(base + inward * 5 + UP * 3, -side, 14)
	local s = if open then side else -side
	local e1 = base + inward * 17 + s * 5.4 + UP * 1.5
	P:shot(0.95, api.MOVES.dolly(e1, e1 - inward * 2.4 + UP * 0.5, base + UP * 6.4, base + UP * 7), { ease = "out", fov = { 66, 60 }, roll = { 4, 0 } })
	local glow = K.light(base + inward * 6 + UP * 8, COLD, 0, 30)
	K.over(DOWN + 0.16, DOWN + 0.72, function(k)
		for _, c in cuts do
			if not c.on and k * 0.62 >= c.when then
				c.on = true
				c.p.Color, c.p.Material = COLD, M.Neon
				pcall(function()
					-- (a line of light, not a lit bar)
					(require((script.Parent :: any).FxShipped) :: any).wear(c.p)
				end)
			end
		end
		glow.Brightness = 3.4 * k
	end)
	P.hit, P.rise = DOWN, { sound = "gate.down", volume = 0.5, pitch = 0.9 }
	P:at(DOWN + 0.03, function()
		api.sound("boss.crash", base + UP * 2, { volume = 0.9, pitch = 0.75 })
		api.sound("ab.debris", base + inward * 3, { volume = 0.4 })
	end)
	P:at(DOWN + 0.3, function() -- (the signs in it wake)
		api.sound("bell.chime", base + UP * 7, { volume = 0.6, pitch = 0.5 })
	end)
	for i = 0, 2 do -- (and the lights down the room, a pair at a time)
		P:at(DOWN + 1.05 + i * 0.3, function()
			api.sound("ab.zap", base + inward * (14 + i * 10) + UP * 6, { volume = 0.35, pitch = 0.6 - i * 0.05 })
		end)
	end
	P:at(DOWN + 0.12, function()
		api.card({ style = "slam", rank = d.rank, color = COLD, kicker = "DOUBLE DUNGEON", title = d.title or "THE DOOR CLOSES", sub = "There is no way back. Follow the rules.", hold = 1.6 })
	end)

	-- 3. you turn: the room shows itself, a pair of cold lights at a time
	local T3 = DOWN + 0.95
	P:shot(1.1, api.MOVES.dolly(base + inward * 3.2 - s * 2.6 + UP * 5.5, base + inward * 4.6 - s * 2.2 + UP * 5.1, base + inward * 14 - s * 2.6 + UP * 4.2, look - s * 7), { ease = "inOut", fov = { 60, 66 }, roll = { -2, 0 } })
	P:at(T3, function()
		a:place(CFrame.lookAt(base + inward * 8.4, base + inward * 30))
		a:snap("back")
		a:stance(7)
		a:look(look)
	end)
	local half = math.clamp(min(K.room(base + inward * 14 + UP * 5, side, 26), K.room(base + inward * 14 + UP * 5, -side, 26)) - 3.5, 5, 15)
	local pairs_ = math.clamp(math.floor((min(deep, 74) - 12) / 9), 1, if K.low then 3 else 6)
	for i = 1, pairs_ do
		for _, q in { -1, 1 } do
			local p = base + inward * (11 + i * (min(deep, 74) - 16) / pairs_) + side * (half * q) + UP * 6
			local wisp = K.part(V(0.7, 2.7, 0.7), F(p), COLD:Lerp(WHITE, 0.4), M.Neon, 1)
			pcall(function()
				-- (a flame, never a lit block)
				(require((script.Parent :: any).FxShipped) :: any).wear(wisp)
			end)
			local lamp = if i <= 2 or not K.low then K.light(p, COLD, 0, 24) else nil
			local t0 = T3 + (i - 1) * 0.15 + 0.05
			K.every(function(t: number)
				local k = clamp01((t - t0) / 0.16)
				if k > 0 then
					local w = 0.95 + 0.2 * sin(t * 13 + i * 2 + q)
					wisp.Transparency = 1 - k
					wisp.Size = V(w * 0.7, w * 2.6 * k + 0.1, w * 0.7)
					wisp.CFrame = F(p + UP * (0.14 * sin(t * 5 + i))) * A(0, t * 2 + i, 0)
					if lamp then
						lamp.Brightness = 2.6 * k
					end
				end
			end)
		end
	end
	P.grade = function(t: number)
		local k = clamp01((t - DOWN) / 0.3)
		return { sat = -0.08 - 0.2 * k, con = 0.08 + 0.1 * k, tint = WHITE:Lerp(rgb(200, 215, 255), k) }
	end
	P.vignette = function(t: number)
		return 0.22 + 0.2 * clamp01((t - DOWN) / 0.4)
	end
	table.insert(P.cleanup, function()
		if not shut then
			put(0)
		end
	end)
	P.handBack = { face = look }
	return true
end

return GateScenes
