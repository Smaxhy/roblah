--!nocheck
--[[
	THE SCENES OF ACT 3 OF THE MEASURE (BitLeveling, client), on the same stage as client/DebtScenes:

		KingScenes.roof(P, S, d, api)   thirteen seconds, once: a roof over the city at night, somebody with a crown on
		                                it, an open hand; three seconds of what its world is now, white, with a line
		                                through it; and what you said (d.pact), and a line that comes down out of the
		                                sky. Out over your shoulder into that world. Returns true when it is acted
		KingScenes.stagings(S, help)    THE PLUMB LINE comes in (S.plumb): a line hangs into an empty room. It gets taut
		KingScenes.phases(W, help)      W.quarters: its arms come out, dead level. W.swings: it leans, for the first time
		KingScenes.falls(D)             D.point: its line snaps, it tips over, and what stays is a piece of a crown, and
		                                its color, spreading over the white floor
]]
local KingScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max = math.rad, math.sin, math.cos, math.pi, math.max
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, CHALK, GOLD, BRASS, OLD = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(214, 168, 86), rgb(126, 92, 50)
KingScenes.COLOR = {
	corrow = { rgb(214, 164, 78), rgb(112, 92, 74) }, isaura = { rgb(110, 184, 232), rgb(178, 142, 220) },
	marrowen = { rgb(188, 48, 54), rgb(214, 162, 82) }, saverne = { rgb(78, 172, 158), rgb(224, 128, 108) },
}
local function rx(d: number): CFrame
	return A(rad(d), 0, 0)
end
local function rz(d: number): CFrame
	return A(0, 0, rad(d))
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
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
local STAND = rz(90)

-- ══ THE ROOF ════════════════════════════════════════════════════════════════════════════
KingScenes.ROOF = 13.4
-- the roof itself, and the city round it: `put` and `round` make a piece of it (f toward the edge, s to the side, u up)
local function city(K: any, put: any, round: any, roof: any)
	local TAR, WALL, CAP, STEEL = rgb(58, 58, 66), rgb(98, 82, 78), rgb(138, 134, 134), rgb(92, 98, 108)
	put(V(46, 2, 40), 0, 0, -1, TAR, M.Asphalt)
	for i = -2, 2 do
		put(V(46, 0.12, 0.35), i * 8, 0, 0.04, rgb(44, 44, 50), M.Slate)
	end
	-- its wall all round, with a cap of stone
	for k = -1, 1, 2 do
		put(V(46, 2.6, 1.4), k * 19.4, 0, 1.3, WALL, M.Brick)
		put(V(47, 0.5, 2.1), k * 19.4, 0, 2.8, CAP, M.Concrete)
		put(V(1.4, 2.6, 40), 0, k * 22.4, 1.3, WALL, M.Brick)
		put(V(2.1, 0.5, 40), 0, k * 22.4, 2.8, CAP, M.Concrete)
	end
	-- the door you come out of, a tank on legs, two vents, an aerial
	put(V(9, 9, 7), -15, 9, 4.5, WALL, M.Brick)
	put(V(10, 0.8, 8), -15, 9, 9.3, CAP, M.Concrete)
	put(V(3.6, 6.4, 0.3), -11.4, 9, 3.3, rgb(255, 214, 150), M.Neon)
	put(V(4.4, 0.5, 1), -11.3, 9, 6.8, CAP, M.Concrete)
	for k = 0, 3 do
		round(V(6, 0.5, 0.5), 4 + (k // 2) * 5, -15 - (k % 2) * 5, 3, STEEL, M.Metal)
	end
	round(V(7, 8, 8), 6.5, -17.5, 9.4, rgb(112, 84, 66), M.WoodPlanks)
	round(V(0.5, 8.5, 8.5), 6.5, -17.5, 8, STEEL, M.Metal)
	round(V(0.5, 8.5, 8.5), 6.5, -17.5, 11, STEEL, M.Metal)
	round(V(2.2, 6.6, 6.6), 6.5, -17.5, 13.6, rgb(84, 66, 58), M.WoodPlanks)
	for k = 0, 1 do
		round(V(3.4, 2.4, 2.4), -4 - k * 5, 15, 1.7, STEEL, M.Metal)
		round(V(0.6, 3.4, 3.4), -4 - k * 5, 15, 3.6, STEEL, M.Metal)
	end
	round(V(13, 0.3, 0.3), 16, 18, 6.5, STEEL, M.Metal)
	for k = 0, 2 do
		round(V(4 - k, 0.18, 0.18), 16, 18, 9 + k * 1.4, STEEL, M.Metal, F(0, 0, 0))
	end
	-- the city: what is left of the lights in it at that hour
	local r = Random.new(11)
	for i = 1, if K.low then 14 else 30 do
		local ang = i * 2.39
		local far = 62 + (i * 37) % 90
		local f, s = cos(ang) * far, sin(ang) * far
		local w, h, dep = r:NextNumber(16, 26), r:NextNumber(70, 118), r:NextNumber(16, 26)
		local y = -92 + h / 2 + (i % 5) * 5
		local tone = rgb(44, 48, 66):Lerp(rgb(72, 66, 78), r:NextNumber())
		put(V(w, h, dep), f, s, y, tone, M.Concrete)
		put(V(w * 0.5, 4, dep * 0.5), f, s, y + h / 2 + 2, tone:Lerp(rgb(20, 22, 30), 0.3), M.Concrete)
		for k = 0, 3 do
			-- (rows of windows: some of the row is dark)
			local long = w * r:NextNumber(0.3, 0.8)
			local lit = if (i + k) % 4 == 0 then rgb(170, 200, 236) else rgb(255, 208, 138)
			put(V(long, 1.5, dep + 0.4), f, s, y + h / 2 - 6 - k * 6.5, lit, M.Neon, F((w - long) * r:NextNumber(-0.45, 0.45), 0, 0), 0.25)
		end
	end
	local moon = put(V(26, 26, 26), 190, 46, 74, rgb(236, 232, 214), M.Neon, nil, 0.1)
	moon.Shape = Enum.PartType.Ball
	K.light(roof(-8, 8, 7), rgb(255, 200, 140), 2.6, 34)
	K.light(roof(24, 7, 13), rgb(196, 210, 255), 3, 46)
	K.light(roof(5, 11, 11), rgb(190, 204, 250), 2.4, 40)
end
function KingScenes.roof(P: any, S: any, d: any, api: any): boolean
	local Scenes, Look, Actors = client("GateScenes"), client("MeasureLook"), client("Actors")
	local mid, at = v3(d.hall), v3(d.at)
	if not (Scenes and Scenes.stage and Look and Actors and mid and at and KingScenes.COLOR[d.king]) then
		return false
	end
	local D = tonumber(d.deep) or 90
	local way = V(mid.X - at.X, 0, mid.Z - at.Z)
	way = if math.abs(way.Z) >= math.abs(way.X) then V(0, 0, if way.Z >= 0 then 1 else -1) else V(if way.X >= 0 then 1 else -1, 0, 0)
	local side = way:Cross(UP)
	local K = Scenes.stage(P, S, api, CHALK)
	if not K then
		return false
	end
	local okL, BossLooks = pcall(function()
		return require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("BossLooks"))
	end)
	local king = Actors.monster(S.folder, "demon_noble", { scale = 0.68, dress = function(m: any)
		if okL then
			BossLooks.apply(m, "inv_" .. d.king, { rank = 6 })
		end
	end })
	if not king then
		K.back()
		return false
	end
	P.followsMe = false
	local ink = Look.scene()
	table.insert(P.cleanup, ink.over)
	table.insert(P.cleanup, function()
		pcall(king.destroy, king)
	end)
	local a = K.a
	local floorY = mid.Y
	local near = mid - way * (D / 2)
	local function hall(f: number, s: number, u: number): Vector3
		return near + way * (D * f) + side * s + UP * u
	end
	-- the roof stands far over the Gate, where nothing of it is seen
	local top = V(mid.X, mid.Y + 420, mid.Z)
	local function roof(f: number, s: number, u: number): Vector3
		return top + way * f + side * s + UP * u
	end
	local face = CFrame.lookAt(V(0, 0, 0), way)
	local function put(size: Vector3, f: number, s: number, u: number, color: Color3, mat: any, turn: CFrame?, clear: number?): any
		return K.part(size, F(roof(f, s, u)) * face * (turn or F(0, 0, 0)), color, mat, clear)
	end
	local function round(size: Vector3, f: number, s: number, u: number, color: Color3, mat: any, turn: CFrame?): any
		local p = put(size, f, s, u, color, mat, turn or STAND)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	city(K, put, round, roof)
	local you, edge = roof(-1.5, 1.5, 0), roof(13.5, -1.5, 0)
	a:place(CFrame.lookAt(roof(-11, 7, 0), roof(-6, 3, 0)))
	a:mood("calm")
	king:place(CFrame.lookAt(edge, edge + way))
	K.every(function(_: number, dt: number)
		ink.step(dt or 1 / 60)
		if not king.dead then
			king:step(dt or 1 / 60)
		end
	end)

	-- 1. the roof, the city, and somebody at the edge who wasn't there last night
	P:shot(2.7, api.MOVES.dolly(roof(-19, -7, 13), roof(-13, -4, 7.5), roof(12, 0, 2), roof(13, 0, 5.5)), { ease = "inOut", fov = { 66, 52 }, roll = { 4, 0 }, collide = false })
	P:at(0, function()
		api.sound("wind.gust", top, { rank = 1, volume = 0.35 })
		a:walk(you, 2.5, { ease = "out" })
		a:look(roof(13, 0, 6))
	end)
	-- 2. from out over the street: its face, and you small behind it. It turns round
	P:shot(2.0, api.MOVES.dolly(roof(28, 5, 6), roof(25.5, 5.6, 8.6), edge + UP * 6.4 + side * 1.5, edge + UP * 7.6 + side), { ease = "smooth", fov = { 54, 46 }, roll = { -3, 0 }, collide = false })
	P:at(3.7, function()
		api.sound("arcane.shimmer", edge, { rank = 1, volume = 0.25 })
		king:face(you, 3.4)
	end)
	-- 3. you
	P:shot(1.2, api.MOVES.dolly(you + way * 6.4 + side * 2.6 + UP * 4.1, you + way * 5.2 + side * 2 + UP * 4.6, you + UP * 4.3, you + UP * 4.5), { ease = "out", fov = { 44, 36 }, collide = false })
	-- 4. over your shoulder: a hand, open, with nothing in it
	local eye = you - way * 5.6 + side * 3.4 + UP * 5.2
	P:shot(1.7, api.MOVES.dolly(eye, eye + way * 2 - side * 0.7, edge + UP * 5.6, edge + UP * 6.6), { ease = "smooth", fov = { 52, 46 }, roll = { 2, 0 }, collide = false })
	P:at(6.0, function()
		king:hold({ ArmR = rx(64) * rz(12), Head = rx(-8) }, 5)
		api.sound("void.whisper", edge, { rank = 1, volume = 0.3 })
	end)
	-- 5. THREE SECONDS OF WHAT ITS WORLD IS NOW: white, in rows, and one line drawn through it
	local T5, T6 = 7.6, 10.7
	P:shot(1.55, api.MOVES.dolly(hall(0.1, 0, 13), hall(0.24, 0, 7), hall(0.62, 0, 3), hall(0.9, 0, 4)), { ease = "inOut", fov = { 78, 62 }, collide = false })
	P:shot(1.55, api.MOVES.dolly(hall(0.36, -7, 2.2), hall(0.5, -4.5, 3), hall(0.74, 3, 5), hall(0.86, 2, 7)), { ease = "out", fov = { 58, 46 }, roll = { -4, 0 }, collide = false })
	P:at(T5 - 0.1, function()
		api.sound("bell.chime", hall(0.5, 0, 6), { rank = 1, volume = 0.45 })
		-- (it stands in it and looks round at you: the only thing in there that has a color)
		local own = hall(0.6, 5.5, 0)
		king:place(CFrame.lookAt(own, own + way))
		king:face(hall(0.3, 0, 0), 2.4)
		king:hold({ Head = rx(-14), ArmR = rx(0) }, 6)
		api.call("CombatFx", "impactFrame", "white")
	end)
	P:at(T5 + 0.1, function()
		ink.say(function()
			Look.ruler(hall(0.06, 0, 0.5), hall(0.97, 0, 0.5), { life = 2.9, draw = 1.5, every = 6, tall = 3.4, w = 0.5, color = GOLD })
		end)
		api.sound("earth.scrape", hall(0.4, 0, 1), { rank = 1, volume = 0.3 })
	end)
	P:at(T5 + 1.7, function()
		ink.say(function()
			Look.number(hall(0.8, 1.5, 7.2), "FINISHED", { life = 1.35, size = 3.6, color = GOLD, top = true })
		end)
		api.sound("metal.clang", hall(0.8, 0, 4), { rank = 1, volume = 0.3 })
	end)
	-- 6. the roof again, and what you say to it
	P:shot(1.6, api.MOVES.dolly(roof(5, 15, 3.6), roof(6.6, 13, 4.8), roof(6, 0, 4.6), roof(6.4, 0, 5.2)), { ease = "smooth", fov = { 54, 46 }, roll = { 2, 0 }, collide = false })
	P:at(T6 - 0.05, function()
		king:place(CFrame.lookAt(edge, edge - way))
		a:look(edge + UP * 6)
		if d.pact == "tk_away" then
			-- (you didn't take it)
			a:mood("fierce")
			king:hold({ Head = rx(-18), ArmR = rx(0) }, 6)
			king:face(edge + way * 20, 3)
		elseif d.pact == "tk_pay" then
			-- (it pays: to bow costs a king more than money)
			a:mood("fierce")
			king:hold({ Torso = rx(-26), Head = rx(-24), ArmR = rx(30) }, 5)
		else
			a:walk(edge - way * 6.5 + side * 2, 1.1, { ease = "out" })
			king:hold({ ArmR = rx(20), Head = rx(2) }, 5)
		end
	end)
	-- 7. and a line comes down out of the sky between you. It is the way in
	P:at(T6 + 0.75, function()
		local door = roof(7, 5, 0)
		ink.say(function()
			-- (one line, and then it is two, with the way in between them)
			for i = -1, 1, 2 do
				local l = Look.take()
				if l then
					Look.run(1.6, function(_, t)
						local k = clamp01(t / 0.3)
						local w = clamp01((t - 0.4) / 0.4)
						local off = side * (i * 2.6 * (1 - (1 - w) ^ 2))
						Look.lay(l, door + off + UP * (90 * (1 - k * k)), door + off + UP * 90, 0.5 + 0.3 * w, CHALK, 0.95 * clamp01((1.6 - t) / 0.3))
					end, function()
						Look.give(l)
					end)
				end
			end
			Look.round(door + UP * 0.2, 5, { life = 1.2, draw = 0.3 })
		end)
		api.sound("metal.clang", door)
		api.call("CombatFx", "shake", 0.3)
	end)
	local start = V(at.X, floorY, at.Z) + way * max(2, (near - at):Dot(way) - 4)
	start = V(start.X, api.groundY(start + UP * 5, K.ignore), start.Z)
	P:shot(0.95, api.MOVES.dolly(start - way * 7 + side * 2.6 + UP * 4.4, S.cam.Position, hall(0.6, 0, 6), S.camAhead), { ease = "inOut", fov = { 60, S.camFov }, collide = false })
	P:at(12.25, function()
		a:look(nil)
		a:place(CFrame.lookAt(start, start + way))
		api.call("CombatFx", "impactFrame", "white")
	end)
	P:at(12.9, function()
		K.back()
		api.card({ style = "soft", rank = d.rank, color = CHALK, kicker = d.kicker, title = d.title, sub = d.sub, hold = 2.2 })
	end)
	P.grade = function(t: number)
		local out = 1 - clamp01((t - 12.4) / 0.8)
		local far = if t >= T5 and t < T6 then 1 else 0
		local flash = max(1 - math.abs(t - T5) / 0.12, 1 - math.abs(t - T6) / 0.12, 1 - math.abs(t - 12.3) / 0.12, 0)
		return {
			bri = (-0.04 * far - 0.02 * (1 - far)) * out + 0.12 * flash, sat = (-0.55 * far + 0.02 * (1 - far)) * out, con = (0.14 + 0.02 * (1 - far)) * out,
			tint = WHITE:Lerp(if far == 1 then rgb(255, 252, 246) else rgb(222, 228, 255), out),
		}
	end
	P.vignette = function(t: number)
		return (if t >= T5 and t < T6 then 0.1 else 0.42) * (1 - clamp01((t - 12.4) / 0.8))
	end
	P.handBack = { keep = true }
	return true
end

-- ── what the boss's scenes are made of ──
local WARM = rgb(255, 232, 190)
local function chalk(C: any): any
	local Look = client("MeasureLook")
	local s = if Look then Look.scene() else { say = function() end, step = function() end, over = function() end }
	s.look = Look
	C.hue = WARM -- (white and brass: no light of its rank's color on it)
	if C.info then
		C.info.glow = WARM
	end
	if C.P then
		C.P.cleanup = C.P.cleanup or {}
		table.insert(C.P.cleanup, s.over)
	end
	return s
end
-- the line it hangs on: `from(t)` where it begins and ends, and how bright it is
local function rope(ink: any, life: number, from: (number) -> (Vector3, Vector3, number))
	local Look = ink.look
	if not Look then
		return
	end
	ink.say(function()
		local l = Look.take()
		if l then
			Look.run(life, function(_, t)
				local p, q, alpha = from(t)
				Look.lay(l, p, q, 0.42, CHALK, alpha)
			end, function()
				Look.give(l)
			end)
		end
	end)
end
-- (a white room gives every light back: a scene in it is graded down, so that its stone and its brass can be read)
local function dimmed(C: any, by: number)
	local prev = C.P.grade
	C.P.grade = function(t: number)
		local g = table.clone(if prev then prev(t) else {})
		g.bri = math.min((g.bri or 0) - by, 0.02)
		return g
	end
end
local function also(C: any, f: (number, number) -> ())
	local prev = C.each
	C.each = function(t: number, dt: number)
		f(t, dt)
		if prev then
			prev(t, dt)
		end
	end
end

-- ══ IT COMES IN ═════════════════════════════════════════════════════════════════════════
function KingScenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	S.plumb = function(C)
		local H, f = C.H, C.foot
		local ink = chalk(C)
		local Look = ink.look
		local FALL, WAKE, high = 1.75, 3.1, H * 2.6
		C:move(0, 0.01, C:feet(V(0, high, 0)))
		C:move(FALL - 0.3, FALL, C:feet(V(0, 0, 0)), "in")
		C:pose(0, 0.01, { Head = rx(-30), Torso = rx(0) })
		C:still(0, 3)
		-- 1. nobody: a white room, and a line hanging into the middle of it
		C:shot(1.35, C:out(1.6, 0.4, 0.2), C:out(1.3, 0.26, 0.2), C:p(0, 0, 0.55), C:p(0, 0, 0.34), { ease = "inOut", fov = { 52, 46 }, roll = { 3, 0 } })
		-- 2. it gets taut. Straight down
		C:shot(1.15, C:out(0.9, -0.3, 0.14), C:out(1.1, -0.22, 0.18), C:p(0, 0, 0.5), C:p(0, 0, 0.5), { ease = "outExpo", fov = { 70, 60 }, roll = { -6, 0 } })
		-- 3. one eye
		C:frame(1.9, { what = "face", yaw = 14, up = -0.14, fill = 0.42 }, { what = "face", up = -0.05, fill = 0.84 }, { ease = "smooth", fov = { 46, 34 } })
		C:pose(FALL, FALL + 0.12, { Torso = rx(-9), Head = rx(-26), ArmR = rx(-10) * rz(26), ArmL = rx(-10) * rz(-26) }, "out")
		C:pose(FALL + 0.12, FALL + 0.7, { Torso = rx(0), Head = rx(-22), ArmR = rz(4), ArmL = rz(-4) }, "smooth")
		C:pose(WAKE, WAKE + 0.3, { Head = rx(2) }, "out")
		C:pose(WAKE + 0.45, WAKE + 0.95, { Head = rx(4), ArmR = rz(46), ArmL = rz(-46) }, "smooth")
		C:finish(4.4)
		rope(ink, 4.6, function(t)
			if t < FALL - 0.3 then
				-- (it hangs loose, a little off, and then it isn't loose any more)
				local k = clamp01((t - 0.7) / 0.6)
				return f + UP * (H * (0.5 - 0.42 * k)) + C.side * (sin(t * 5) * H * 0.05 * (1 - k)), f + UP * H * 3.4, clamp01(t / 0.3) * 0.95
			end
			local k = clamp01((t - FALL + 0.3) / 0.3)
			return f + UP * (H * 0.98 + high * (1 - k * k)), f + UP * H * 3.6, 0.95
		end)
		C.each = function(t: number, dt: number)
			ink.step(dt)
			C:lights(0.12 + 0.12 * clamp01((t - FALL) / 0.4)) -- (it is white, and so is the room)
			C:eyes(if t < WAKE then 0 elseif t < WAKE + 0.08 then 1 elseif t < WAKE + 0.18 then 0.1 else 1)
		end
		grade(C, { { 0, -0.12, -0.3, 0.2, rgb(236, 236, 248), 0.5 }, { FALL, -0.12, -0.2, 0.22, rgb(248, 242, 232), 0.45 }, { WAKE + 0.7, -0.05, 0, 0.14, WHITE, 0.25 } })
		C:at(0, function()
			C:sound("wind.suck", f, { rank = 1, volume = 0.35 })
			if Look then
				ink.say(function()
					Look.round(f + UP * 0.3, H * 0.34, { life = FALL + 0.05, draw = 0.9, w = 0.34 })
				end)
			end
		end)
		C:at(1.3, function()
			C:sound("earth.scrape", C:p(0, 0, 1), { rank = 1, volume = 0.4 })
		end)
		C:at(FALL, function()
			C:sound("heavy.hit", f)
			C:sound("metal.clang", f)
			C:shake(0.9)
			C:fx("ground", f, H * 0.5)
			C:fx("ring", f + UP * 0.3, H * 0.9)
			if Look then
				ink.say(function()
					-- (and the floor is in four)
					for k = 0, 3 do
						local u = CFrame.fromAxisAngle(UP, k * pi / 2 + pi / 4):VectorToWorldSpace(C.front)
						Look.ruler(f + u * (H * 0.14) + UP * 0.3, f + u * (H * 1.15) + UP * 0.3, { life = 2.2, draw = 0.25, every = 4, tall = 1.4, w = 0.34 })
					end
				end)
			end
		end)
		C:at(WAKE, function()
			C:sound("holy.chime", C:p(0, 0, 0.8))
		end)
		show(C, 4.4, { loud = 1.0, ground = true })
	end
end

-- ══ IT CHANGES ══════════════════════════════════════════════════════════════════════════
function KingScenes.phases(W: any, help: any)
	local hush, heat, burst = help.hush, help.heat, help.burst
	-- AT SIX TENTHS: its arms come up, dead level. From here on it is quarters
	W.quarters = function(C)
		local H, T = C.H, 1.45
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.4, { Torso = rx(-10), Head = rx(-24), ArmR = rx(10), ArmL = rx(10) }, "out")
		C:pose(0.5, T - 0.1, { Torso = rx(-14), Head = rx(-30), ArmR = rx(16) * rz(-6), ArmL = rx(16) * rz(6) }, "inOut")
		C:pose(T, T + 0.14, { Torso = rx(4), Head = rx(8), ArmR = rz(88), ArmL = rz(-88) }, "out")
		C:frame(0.75, { what = "face", yaw = -20, up = -0.12, fill = 0.5 }, { what = "face", up = -0.06, fill = 0.74 }, { ease = "smooth", fov = { 44, 40 } })
		C:shot(T - 0.75, C:p(0.5, -0.4, 0.5), C:p(0.62, -0.3, 0.62), C:p(0, -0.1, 0.72), C:p(0, -0.1, 0.8), { ease = "in", fov = { 58, 62 }, roll = { -6, 0 } })
		C:frame(3 - 0.7 - T, { what = "whole", yaw = 6, up = -0.3, fill = 0.92 }, { what = "whole", up = -0.26, fill = 0.76 }, { ease = "outExpo", fov = { 48, 56 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		C:still(T, 2.6)
		hush(C, T)
		heat(C, T, C.hue)
		also(C, function(_, dt)
			ink.step(dt)
		end)
		burst(C, T, function()
			C:sound("metal.clang", C:p(0, 0.4, 0.6))
			if Look then
				ink.say(function()
					for k = 0, 3 do
						local u = CFrame.fromAxisAngle(UP, k * pi / 2):VectorToWorldSpace(C.front)
						Look.ruler(C.foot + u * (H * 0.16) + UP * 0.35, C.foot + u * (H * 1.2) + UP * 0.35, { life = 1.5, draw = 0.2, every = 4, tall = 1.6, w = 0.4 })
					end
				end)
			end
		end)
		dimmed(C, 0.1)
	end
	-- THE LAST TENTH: something in it gives. It has never leaned before
	W.swings = function(C)
		local H, T = C.H, 1.5
		local ink = chalk(C)
		local Look = ink.look
		C:pose(0, 0.5, { Torso = rz(9), Head = rz(-14) * rx(-10), ArmR = rz(20), ArmL = rz(-2) }, "inOut")
		C:pose(0.5, T - 0.05, { Torso = rz(-15), Head = rz(18) * rx(-14), ArmR = rz(4), ArmL = rz(-34) }, "inOut")
		C:pose(T, T + 0.3, { Torso = rz(22), Head = rz(-10) * rx(6), ArmR = rz(70), ArmL = rz(-16) }, "out")
		C:pose(T + 0.3, T + 0.8, { Torso = rz(-22), Head = rz(10) * rx(6), ArmR = rz(16), ArmL = rz(-70) }, "inOut")
		C:frame(0.7, { what = "whole", yaw = -14, up = -0.28, fill = 0.8 }, { what = "whole", up = -0.3, fill = 0.92 }, { ease = "smooth", fov = { 52, 46 }, roll = { 0, 5 } })
		C:shot(T - 0.7, C:out(0.7, 0.3, 0.06), C:out(0.56, 0.2, 0.1), C:p(0, 0, 0.8), C:p(0, 0, 0.9), { ease = "in", fov = { 62, 56 }, roll = { 7, -4 } })
		C:frame(3 - 0.7 - T, { what = "whole", yaw = 10, up = -0.34, fill = 0.84 }, { what = "whole", up = -0.28, fill = 0.72 }, { ease = "outExpo", fov = { 50, 58 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, {}, "inOut")
		hush(C, T)
		also(C, function(_, dt)
			ink.step(dt)
		end)
		C.P.grade = function(t: number)
			t /= (C.P.scaled or 1)
			local k = clamp01(t / 0.4) * (1 - clamp01((t - 2.3) / 0.6))
			return { bri = -0.05 * k, sat = -0.6 * k, con = 0.05 + 0.2 * k, tint = WHITE:Lerp(rgb(244, 240, 252), k) }
		end
		for i = 0, 3 do
			C:at(0.2 + i * 0.35, function()
				C:sound("earth.scrape", C:p(0, 0, 1), { rank = 1, volume = 0.14 + i * 0.06 })
			end)
		end
		burst(C, T, function()
			C:sound("wind.gust", C.foot)
			if Look then
				ink.say(function()
					for k = 0, 3 do
						local z = C.front * (H * (0.3 + k * 0.28))
						Look.ruler(C.foot + z - C.side * (H * 0.9) + UP * 0.35, C.foot + z + C.side * (H * 0.9) + UP * 0.35, { life = 1.4 - k * 0.1, draw = 0.16 + k * 0.1, every = 5, tall = 1.5, w = 0.4 })
					end
				end)
			end
		end)
	end
end

-- ══ IT FALLS, AND WHAT STAYS ════════════════════════════════════════════════════════════
-- a piece of a crown: a bent band with two points still on it and one broken off, a stone in the middle
local function shard(parent: any, s: number, hue: any): any
	local w: any = { parts = {} }
	local function bit(size: Vector3, off: CFrame, color: Color3, mat: any, ball: boolean?)
		local p = Instance.new("Part") :: any
		p.Name, p.Shape = "CrownPiece", if ball then Enum.PartType.Ball else Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.Color, p.Material, p.Reflectance = size * s, color, mat, 0.12
		p.Parent = parent
		table.insert(w.parts, { p = p, off = F(off.Position * s) * off.Rotation })
	end
	for k = -3, 3 do
		local a = k * 0.27
		local at = V(sin(a) * 2, 0, -cos(a) * 2 + 2)
		bit(V(0.66, 0.34, 0.34), F(at) * A(0, -a, 0), BRASS, M.Metal)
		bit(V(0.62, 0.2, 0.2), F(at + UP * 0.42) * A(0, -a, 0), OLD, M.Metal)
	end
	for k = -1, 1 do
		local a = k * 0.62
		local at = V(sin(a) * 2, 0, -cos(a) * 2 + 2)
		local h = if k == 1 then 0.5 elseif k == 0 then 1.7 else 1.2
		for j = 0, 2 do
			local w0 = 0.44 - j * 0.13
			bit(V(h / 3 + 0.05, w0, w0), F(at + UP * (0.5 + (j + 0.5) * h / 3)) * STAND, BRASS, M.Metal)
		end
		if k ~= 1 then
			bit(V(0.36, 0.36, 0.36), F(at + UP * (0.62 + h)), BRASS, M.Metal, true)
		end
	end
	bit(V(0.3, 0.74, 0.74), F(0, 0.2, -0.12) * A(0, pi / 2, 0), OLD, M.Metal)
	bit(V(0.34, 0.54, 0.54), F(0, 0.2, -0.2) * A(0, pi / 2, 0), hue[1], M.Glass)
	function w.put(cf: CFrame, a: number?)
		for _, q in w.parts do
			q.p.CFrame = cf * q.off
			q.p.Transparency = a or 0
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
KingScenes.shard = shard
function KingScenes.falls(D: any)
	D.point = function(C, _K, t)
		local H = C.H
		local ink = chalk(C)
		local Look = ink.look
		local id = C.model and C.model:GetAttribute("PlumbKing")
		local hue = KingScenes.COLOR[id] or KingScenes.COLOR.marrowen
		-- the line goes first: up, like a whip. Then it leans, and there is nothing to hold it
		C:pose(t, t + 0.12, { Torso = rx(8), Head = rx(16), ArmR = rz(58), ArmL = rz(-58) }, "out")
		C:pose(t + 0.12, t + 0.4, { Torso = rz(10), Head = rz(14) * rx(-10), ArmR = rz(24), ArmL = rz(-8) }, "smooth")
		C:pose(t + 0.4, t + 0.8, { Torso = rz(20), Head = rz(22) * rx(-16), ArmR = rz(8), ArmL = rz(-60) }, "in")
		C:move(t + 0.25, t + 0.8, C:feet(V(H * 0.06, -H * 0.05, 0), rz(-34)), "in")
		C:burn(t + 0.6, t + 1.05)
		rope(ink, t + 1.2, function(s)
			local k = clamp01((s - t - 0.02) / 0.3)
			local top = C.foot + UP * H * 0.98
			return top + UP * (H * 1.6 * k * k) + C.side * (sin(s * 22) * H * 0.12 * k), top + UP * H * 3, 0.95 * (1 - clamp01((s - t - 0.2) / 0.2))
		end)
		C:at(t + 0.02, function()
			C:sound("metal.clang", C:p(0, 0, 1))
			C:sound("wind.gust", C:p(0, 0, 0.8))
		end)
		C:at(t + 0.78, function()
			C:sound("heavy.hit", C.foot)
			C:shake(0.7)
			C:fx("ground", C.foot, H * 0.5)
		end)
		-- the piece: it comes up out of where the point stood, turns once, and its color runs over the floor
		local piece = shard(C.S.folder, H * 0.055, hue)
		piece.put(F(C.foot + UP * 900), 1)
		table.insert(C.P.cleanup, piece.gone)
		local pools = {}
		for k = 0, 4 do
			local p = Instance.new("Part") :: any
			p.Name, p.Shape = "ColorBack", Enum.PartType.Cylinder
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Color, p.Material, p.Transparency = hue[1]:Lerp(hue[2], (k % 3) / 2.4), M.Slate, 1
			p.Size = V(0.1, 0.2, 0.2)
			p.Parent = C.S.folder
			table.insert(pools, { p = p, at = C.foot + (C.side * cos(k * 2.4) + C.front * sin(k * 2.4)) * (H * 0.05 * k) + UP * (0.12 + k * 0.03), r = H * (0.34 - k * 0.045), t = k * 0.06 })
			table.insert(C.P.cleanup, function()
				p:Destroy()
			end)
		end
		local T2 = t + 0.92
		local down = false
		also(C, function(now: number, dt: number)
			ink.step(dt)
			if not down then
				down = true
				dimmed(C, 0.06) -- (the scene has its own grade by now)
			end
			local q = now - T2
			if q > 0 then
				local k = 1 - (1 - clamp01(q / 0.45)) ^ 3
				piece.put(F(C.foot + UP * (H * 0.03 + H * 0.2 * k + sin(q * 2) * H * 0.006)) * CFrame.lookAt(V(0, 0, 0), C.front) * A(rad(-8), q * 1.1 - 0.7, rad(9)), 1 - clamp01(q / 0.18))
				for _, w in pools do
					local g = 1 - (1 - clamp01((q - w.t) / 0.7)) ^ 2
					if g > 0 then
						w.p.Size = V(0.1, w.r * 2 * g, w.r * 2 * g)
						w.p.CFrame = F(w.at) * STAND
						w.p.Transparency = 0.12
					end
				end
			end
		end)
		C:at(T2, function()
			C:sound("holy.chime", C:p(0, 0, 0.2))
			C:lamp(C.foot + UP * (H * 0.3) + C.front * (H * 0.12), hue[1]:Lerp(WHITE, 0.3), H * 0.7, 0.4)
			C:fx("ring", C.foot + UP * 0.2, H * 0.5)
			if Look then
				ink.say(function()
					Look.round(C.foot + UP * 0.4, H * 0.36, { life = 1.4, draw = 0.02, grow = true, w = 0.4, color = hue[1]:Lerp(WHITE, 0.3) })
				end)
			end
		end)
	end
end

return KingScenes
