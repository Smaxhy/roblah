--!nocheck
--[[
	THE MEASURE, FILMED (BitLeveling, client). Four scenes of act 1 of its story (docs/ENDGAME_ARCS.md):

		MeasureScenes.centre(P, S, d, api)   the exam centre: twelve seconds, once. The hall is empty; the rank
		                                     cards on the wall turn round, one after another, to face you; the
		                                     orb opens like an eyelid, and tries to write your number
		MeasureScenes.stagings(S, help)      THE WEIGHER comes in (S.balance): a line is ruled to your feet, two
		                                     weights are put down, and then what is between the pans looks up
		MeasureScenes.phases(W, help)        W.pan: he empties a pan, for somebody. W.nought: he takes them off
		MeasureScenes.falls(D)               D.numbers: he goes out as numbers, and one is left standing: a day,
		                                     a month, a year from now

	The first is called by client/Cinematics (as client/GateScenes' are); the others are added to the lists of
	client/BossStagings, client/BossPhases and client/LastBlow, on the same kit (client/BossSet).
]]
local MeasureScenes = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max, min, floor = math.rad, math.sin, math.cos, math.pi, math.max, math.min, math.floor
local rgb = Color3.fromRGB
local M = Enum.Material
local WHITE, CHALK, GOLD, BRASS, OLD, INK = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(206, 160, 82), rgb(126, 92, 50), rgb(40, 38, 46)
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
local function with(a: any, b: any): any
	local o = table.clone(a)
	for k, v in b do
		o[k] = v
	end
	return o
end
-- his beam, leaning: 1 is all the way to his right (the pans hang straight whatever it does)
local function tip(k: number, more: any?): any
	return with({ Beam = rz(-k * 17), PanR = rz(k * 17), PanL = rz(k * 17) }, more or {})
end
MeasureScenes.tip = tip
-- the lines and numbers of a scene are the scene's: they run on its clock and go with it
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

-- ══ THE EXAM CENTRE ═══════════════════════════════════════════════════════════════════
MeasureScenes.CENTRE = 12
function MeasureScenes.centre(P: any, S: any, d: any, api: any): boolean
	local Scenes, Look = client("GateScenes"), client("MeasureLook")
	local mid, at = v3(d.hall), v3(d.at)
	if not (Scenes and Scenes.stage and Look and mid and at) then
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
	P.followsMe = false
	local ink = Look.scene()
	table.insert(P.cleanup, ink.over)
	K.every(function(_: number, dt: number)
		ink.step(dt or 1 / 60)
	end)
	local a = K.a
	local floorY = mid.Y
	local near, far = mid - way * (D / 2), mid + way * (D / 2)
	local function hall(f: number, s: number, u: number): Vector3 -- (0..1 down its length, studs to the right, studs up)
		return near + way * (D * f) + side * s + UP * u
	end

	-- the cards of this hall, the nearest first; each hangs with its face to the wall
	local cards: { any } = {}
	local all: { any } = {}
	for p, c in Look.cards do
		table.insert(all, { p, c })
	end
	table.sort(all, function(x, y)
		return x[2].n < y[2].n
	end)
	for _, e in all do
		local p, c = e[1], e[2]
		local q = p.Parent and c.cf.Position - mid
		if q and math.abs(q:Dot(way)) < D / 2 + 3 and math.abs(q:Dot(side)) < W / 2 + 4 then
			local face = c.cf.LookVector
			table.insert(cards, { p = p, c = c, f = (q:Dot(way) + D / 2) / D, s = q:Dot(side), wall = math.abs(face:Dot(side)) > 0.7, i = c.n - 1 })
		end
	end
	table.sort(cards, function(x, y)
		return if x.f == y.f then x.i < y.i else x.f < y.f
	end)
	-- (the board the lens goes to: on a side wall, about a third of the way in)
	local star, best = nil, math.huge
	for _, q in cards do
		if q.wall then
			local k = math.abs(q.f - 0.36) + (if q.c.cf.Position.Y - floorY > 11 then 0 else 0.02)
			if k < best then
				star, best = q, k
			end
		end
	end
	-- (the middle of its board: that one and the five that hang nearest to it)
	local spot = hall(0.36, W / 2 - 1, 13)
	if star then
		local six = table.clone(cards)
		local p0 = star.c.cf.Position
		table.sort(six, function(x, y)
			local a, b = (x.c.cf.Position - p0).Magnitude, (y.c.cf.Position - p0).Magnitude
			return if math.abs(a - b) < 0.01 then x.i < y.i else a < b
		end)
		-- (a board's cards are made one after another)
		local own, sum, n = floor(star.i / 6), V(0, 0, 0), 0
		for _, q in six do
			if floor(q.i / 6) == own then
				sum += q.c.cf.Position
				n += 1
			end
		end
		spot = if n > 0 then sum / n else p0
	end
	local out = if star then star.c.cf.LookVector else -side
	local ORBT, CARDT = 7.7, 4.95
	for _, q in cards do
		q.c.film = true
		q.d = (q.c.cf.Position - spot).Magnitude
		Look.turnCard(q.p, q.c.cf * A(0, pi, 0))
	end
	table.insert(P.cleanup, function()
		for _, q in cards do
			q.c.film = nil
			Look.turnCard(q.p, q.c.cf * A(0, q.c.yaw or 0, 0))
		end
	end)
	-- (the ones before the lens one at a time, in the order they hang; the rest of the hall in a wave after them)
	local close = table.clone(cards)
	table.sort(close, function(x, y)
		return if x.d == y.d then x.i < y.i else x.d < y.d
	end)
	for i, q in close do
		q.t = if i <= 9 then CARDT + 0.3 + 0.2 * (i - 1) else CARDT + 2.0 + q.d * 0.008
		q.first = i <= 9
	end
	K.every(function(t: number)
		for _, q in cards do
			if not q.done and t >= q.t then
				local k = clamp01((t - q.t) / 0.34)
				local e = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2 -- (past it a little, and back)
				Look.turnCard(q.p, q.c.cf * A(0, pi * (1 - e), 0))
				if not q.said then
					q.said = true
					if q.first then
						api.call("UiSounds", "play", "tick")
						api.sound("metal.clang", q.p.CFrame.Position, { rank = 1, volume = 0.32 })
					end
				end
				q.done = k >= 1
			end
		end
	end)

	-- THE ORB, at the end of the hall: an eye behind brass lids. The scene's own, and gone with it
	local high = tonumber(d.high) or 44
	local R = math.clamp(high * 0.22, 7, 12)
	local seat = hall(1, 0, 0) - way * (R * 0.6) + UP * (high - R * 1.55)
	local eyeAt = CFrame.lookAt(seat, seat - way) -- (its front: back down the hall, to you)
	local function turned(size: Vector3, cf: CFrame, color: Color3, mat: any, ball: boolean?): any
		local p = K.part(size, cf, color, mat) :: any
		p.Shape = if ball then Enum.PartType.Ball else Enum.PartType.Cylinder
		p.Name = "Orb"
		return p
	end
	turned(V(2.2, R * 2.9, R * 2.9), eyeAt * F(0, 0, 3.4) * ry(90), OLD, M.Metal)
	turned(V(1.2, R * 2.5, R * 2.5), eyeAt * F(0, 0, 2.0) * ry(90), BRASS, M.Metal)
	turned(V(R * 2, R * 2, R * 2), eyeAt, rgb(222, 226, 234), M.Glass, true)
	local iris = turned(V(R * 0.86, R * 0.86, R * 0.86), eyeAt * F(0, 0, -R * 0.62), rgb(196, 142, 62), M.Glass, true)
	local pupil = turned(V(R * 0.36, R * 0.36, R * 0.36), eyeAt * F(0, 0, -R * 0.9), INK, M.SmoothPlastic, true)
	-- (each lid: four plates that slide one behind another, each plate bent round the eye)
	local plates = {}
	local seg = if K.low then 5 else 9
	for half = -1, 1, 2 do
		for row = 0, 3 do
			for i = 1, seg do
				local th = rad(-78 + 156 * (i - 0.5) / seg)
				local long = R * 1.1 * rad(156) / seg * 1.12
				local p = K.part(V(long, R * 0.44, 0.5), eyeAt, if row % 2 == 0 then BRASS else BRASS:Lerp(OLD, 0.35), M.Metal)
				p.Name = "OrbLid"
				table.insert(plates, { p = p, half = half, row = row, th = th, r = R * (1.1 + row * 0.018) })
			end
		end
	end
	local function lids(k: number)
		for _, q in plates do
			-- (shut, the plates cover from the middle to the brow; open, they lie together up there)
			local shut = (q.row + 0.5) * 21
			local phi = rad(shut + (88 + q.row * 3 - shut) * k) * q.half
			q.p.CFrame = eyeAt * A(phi, 0, 0) * A(0, q.th, 0) * F(0, 0, -q.r)
		end
	end
	lids(0)
	local glow = K.light(seat - way * (R + 6), rgb(255, 240, 210), 0, 60)
	local open = 0
	K.every(function(t: number)
		-- (a crack; it blinks at the light; and then all of it)
		local k = 0.2 * ease((t - ORBT - 0.35) / 0.4) - 0.16 * ease((t - ORBT - 0.95) / 0.12) + 0.96 * ease((t - ORBT - 1.2) / 0.6)
		if math.abs(k - open) > 0.003 then
			open = k
			lids(k)
		end
		glow.Brightness = 1.1 * open
	end)

	-- you: in from the street, five steps, and the sound of them
	local start = V(at.X, floorY, at.Z) + way * max(2, (near - at):Dot(way) - 5)
	start = V(start.X, api.groundY(start + UP * 5, K.ignore), start.Z)
	local stop = hall(0.17, 0, 0)
	a:place(CFrame.lookAt(start, start + way))
	a:mood("calm")

	-- 1. the hall, and nobody in it
	P:shot(2.7, api.MOVES.dolly(hall(0.03, -W * 0.2, 13), hall(0.16, -W * 0.07, 9), hall(0.75, 0, 8), hall(1, 0, 11)), { ease = "inOut", fov = { 72, 62 }, roll = { 2, 0 }, collide = false })
	P:at(0, function()
		api.sound("wind.suck", mid, { rank = 1, volume = 0.6 })
	end)
	ink.say(function()
		Look.ruler(hall(0.02, 0, 0.3), hall(0.98, 0, 0.3), { life = 4.6, draw = 2.4, every = 5, tall = 3, w = 0.34, alpha = 0.9 })
	end)
	-- 2. you
	P:at(2.7, function()
		a:walk(stop, 1.7, { ease = "out" })
		a:look(hall(1, 0, 18))
	end)
	for i = 0, 3 do
		P:at(2.85 + i * 0.4, function()
			api.sound("heavy.hit", stop, { rank = 1, volume = 0.3, pitch = 0.75 })
		end)
	end
	local fc = stop + way * 11 + side * 4.6
	P:shot(2.25, api.MOVES.dolly(fc + UP * 2.2, fc + way * 1.6 + UP * 2.6, start:Lerp(stop, 0.6) + UP * 3.6, stop + UP * 4.3), { ease = "out", fov = { 54, 44 }, roll = { -2, 0 }, collide = false })
	P:at(4.45, function()
		-- (something clicks, over there)
		a:look(spot)
		api.call("UiSounds", "play", "tick")
	end)
	-- 3. the wall: they turn round
	local along = way * (if star then 1 else 1)
	local e0 = spot + out * 21 - along * 17 - UP * 6.5
	local e1 = spot + out * 20 - along * 4 - UP * 2.5
	P:shot(2.75, api.MOVES.dolly(e0, e1, spot - UP * 0.6, spot + along * 1.2), { ease = "inOut", fov = { 58, 50 }, roll = { 3, -1 }, collide = false })
	-- 4. the orb
	P:shot(2.5, api.MOVES.dolly(seat - way * 74 + side * 7 - UP * (seat.Y - floorY - 3.4), seat - way * 46 + side * 3 - UP * (seat.Y - floorY - 9), seat - UP * 3, seat), { ease = "inOut", fov = { 50, 42 }, roll = { -3, 0 }, collide = false })
	P:at(ORBT + 0.3, function()
		api.sound("earth.scrape", seat)
		a:look(seat)
	end)
	P:at(ORBT + 1.2, function()
		api.sound("holy.swell", seat)
		api.call("CombatFx", "shake", 0.25)
	end)
	K.every(function(t: number)
		-- (the eye itself: it looks round, and then it has you)
		if t > ORBT then
			-- (then it is you: whoever is looking)
			local k = ease((t - ORBT - 1.75) / 0.22)
			local ok, lens = pcall(function()
				return S.cam.CFrame.Position
			end)
			local you = eyeAt:PointToObjectSpace(if ok and lens then lens else stop + UP * 4).Unit
			local look = (V(sin(t * 5) * 0.4, 0.22 + 0.1 * cos(t * 3), -1).Unit):Lerp(you, k).Unit
			iris.CFrame = eyeAt * F(look * (R * 0.62))
			pupil.CFrame = eyeAt * F(look * (R * 0.9))
		end
	end)
	-- 5. what it sees: you, and it tries to write you down
	local over = seat - way * (R + 5) + UP * 2
	P:shot(1.5, api.MOVES.dolly(over, stop + way * 24 + UP * 9, stop + UP * 5, stop + UP * 5.4), { ease = "outExpo", fov = { 46, 38 }, collide = false })
	local T5 = 10.2
	P:at(T5, function()
		ink.say(function()
			Look.number(stop + UP * 6.6, "0", { life = 1.25, size = 4.6, color = WHITE, top = true, say = function(t: number): string
				-- (it runs through every number there is, and ends at a line)
				return if t > 0.95 then "—" else tostring(floor(7 * 1.9 ^ (t * 26)) % 90000 + 7)
			end })
		end)
		api.call("UiSounds", "play", "unlock")
	end)
	P:at(T5 + 0.95, function()
		api.call("CombatFx", "impactFrame", "white")
		api.call("CombatFx", "shake", 0.4)
		api.sound("metal.clang", stop)
	end)
	-- 6. behind you, and it's yours
	P:shot(0.8, api.MOVES.dolly(stop - way * 6 + side * 2.4 + UP * 4, S.cam.Position, seat, S.camAhead), { ease = "inOut", fov = { 56, S.camFov }, collide = false })
	P:at(11.25, function()
		K.back()
		api.card({ style = "soft", rank = d.rank, color = CHALK, kicker = d.kicker, title = d.title, sub = d.sub, hold = 2.2 })
	end)
	P.grade = function(t: number)
		local k = clamp01((t - 11) / 0.8)
		local b = clamp01((t - ORBT - 1.2) / 0.5) * (1 - k)
		return { bri = -0.04 * (1 - k) + 0.03 * b, sat = -0.28 * (1 - k), con = 0.16 * (1 - k), tint = WHITE:Lerp(rgb(226, 230, 246), (1 - k) * (1 - b)) }
	end
	P.vignette = function(t: number)
		return 0.35 * (1 - clamp01((t - 11) / 0.8))
	end
	P.handBack = { keep = true }
	return true
end

-- the bottom of one of his pans, wherever the beam has it: its own joint says (its pivot is where the pan
-- hangs from, and the dish is 4.4 of the design's units under that; the beam is 5.1 of them long)
local function dish(C: any, side: number): (CFrame?, number)
	local j, b = C:joint(if side > 0 then "PanR" else "PanL"), C:joint("Beam")
	if not (j and j.Part1 and b) then
		return nil, C.H / 9.5
	end
	local u = (b.C1:Inverse() * j.C0).Position.Magnitude / 5.1
	return j.Part1.CFrame * j.C1 * F(0, -4.46 * u, 0), u
end

-- (and where they hang while he is level)
local function pans(C: any): (Vector3, Vector3)
	local _, u = dish(C, 1)
	local up = UP * (3.05 * u)
	return C.foot + C.side * (5.1 * u) + up, C.foot - C.side * (5.1 * u) + up
end

-- ══ HE COMES IN ══════════════════════════════════════════════════════════════════════
function MeasureScenes.stagings(S: any, help: any)
	local grade, show = help.grade, help.show
	S.balance = function(C)
		local H, f = C.H, C.foot
		local ink = chalk(C)
		local Look = ink.look
		-- (asleep: bent over his own folded arms, the lid down)
		local bent = { Torso = rx(-16), Head = rx(-30) }
		C:pose(0, 0.01, tip(-0.35, bent))
		C:still(0, 3.3)
		local LINE, ONE, TWO, WAKE = 0.1, 1.95, 3.0, 3.75
		-- 1. from the floor: a line is ruled to where you are
		local reach = math.min(C:room(f + UP * 3 + C.front * (C.R * 0.4), C.front, H * 2.2) - 3, H * 1.7)
		local tipAt = f + C.front * reach
		C:shot(1.6, tipAt + UP * 1.5 + C.side * 1.6, tipAt + C.front * 1.4 + UP * 2.6 + C.side * 2.2, f + C.front * (H * 0.3) + UP * (H * 0.3), f + UP * (H * 0.42), { ease = "inOut", fov = { 58, 50 }, roll = { 3, 0 } })
		-- 2. a pan, from the side of it: something is put in
		local panR, panL = pans(C)
		C:shot(1.05, panR + C.front * (H * 0.5) + C.side * (H * 0.3) + UP * (H * 0.2), panR + C.front * (H * 0.47) + C.side * (H * 0.24) + UP * (H * 0.06), panR + UP * (H * 0.12), panR - UP * (H * 0.05), { ease = "out", fov = { 56, 50 }, roll = { -3, 1 } })
		-- 3. the other one, across him, from below: and it swings back
		C:shot(1.05, C:out(0.62, -0.3, 0.06), C:out(0.7, -0.2, 0.1), C:p(0, -0.2, 0.5), C:p(0, 0, 0.62), { ease = "smooth", fov = { 66, 60 }, roll = { 6, 0 } })
		-- 4. and what is between them
		C:frame(0.75, { what = "face", yaw = 14, up = -0.1, fill = 0.55 }, { what = "face", up = -0.05, fill = 0.95 }, { ease = "smooth", fov = { 42, 34 } })
		C:pose(ONE, ONE + 0.14, tip(1.15, bent), "in")
		C:pose(ONE + 0.14, ONE + 0.5, tip(0.85, bent), "smooth")
		C:pose(TWO, TWO + 0.14, tip(-0.5, bent), "in")
		C:pose(TWO + 0.14, TWO + 0.4, tip(0.25, bent), "smooth")
		C:pose(TWO + 0.4, TWO + 0.62, tip(-0.08, bent), "smooth")
		C:pose(TWO + 0.62, TWO + 0.8, tip(0, bent), "smooth")
		C:pose(WAKE, WAKE + 0.4, tip(0, { Torso = rx(-3), Head = rx(3) }), "out")
		C:finish(4.45)
		if Look then
			ink.say(function()
				Look.ruler(f + C.front * (H * 0.2) + UP * 0.3, tipAt + UP * 0.3, { life = 4.2, draw = 1.25, every = 3.2, tall = 1.5, w = 0.26 })
			end)
		end
		for i = 1, 3 do
			C:at(LINE + i * 0.32, function()
				C:sound("chain.clink", tipAt, { rank = 1, volume = 0.3 })
				if Look then
					ink.say(function()
						Look.number(f + C.front * (H * 0.2 + (reach - H * 0.2) * (i / 3)) - C.side * 2 + UP * 0.3, tostring(i * 10), { life = 1.0, size = 1.7 })
					end)
				end
			end)
		end
		-- the two weights: they come down out of the dark, and they stay in the pans till he moves
		local weights = {}
		if Look then
			for i, q in { { panR, ONE, 0.088, 1 }, { panL, TWO, 0.1, -1 } } do
				local w = Look.weight(H * q[3], C.S.folder)
				w.put(F(q[1] + UP * H), 1)
				table.insert(weights, { w = w, at = q[1], t = q[2], s = q[4], i = i })
				table.insert(C.P.cleanup, w.gone)
			end
		end
		C.each = function(t: number, dt: number)
			ink.step(dt)
			for _, q in weights do
				local k = clamp01((t - q.t + 0.28) / 0.28)
				-- (into the pan, wherever the pan is; and from there on it goes where the pan goes)
				local pan = dish(C, q.s) or F(q.at + UP * (H * 0.015))
				local at = if k >= 1 then pan else F(pan.Position + UP * (H * 0.62 * (1 - k * k)))
				q.w.put(at, if k <= 0 then 1 else clamp01((t - 4.35) / 0.12))
			end
			C:lights(if t < ONE then 0.22 else 0.22 + 0.5 * clamp01((t - WAKE) / 0.5))
			-- (he is paper and brass: his own light goes down as the room's comes up, or his face burns out)
			if C.key then
				C.key.Brightness = 1.1 - 0.8 * clamp01((t - WAKE + 0.35) / 0.4)
			end
			C:eyes(if t < WAKE then 0 elseif t < WAKE + 0.1 then 1 elseif t < WAKE + 0.2 then 0.1 else 1)
		end
		grade(C, { { 0, -0.05, -0.3, 0.18, rgb(228, 230, 244), 0.5 }, { WAKE, -0.05, -0.25, 0.2, rgb(236, 234, 240), 0.5 }, { WAKE + 0.7, 0, -0.02, 0.13, WHITE, 0.2 } })
		C:at(0, function()
			C.key = C:lamp(C:p(0.7, 0.2, 0.9), rgb(255, 236, 206), H * 2.2, 1.2)
			C:sound("wind.suck", f, { rank = 1, volume = 0.4 })
		end)
		for i, q in { { panR, ONE }, { panL, TWO } } do
			C:at(q[2], function()
				C:sound("metal.clang", q[1])
				C:sound("heavy.hit", q[1])
				C:shake(0.22 + i * 0.08)
				C:fx("sparks", q[1], H * 0.12)
			end)
		end
		C:at(WAKE, function()
			C:sound("holy.chime", C:p(0, 0, 0.65))
			C:fx("ring", C:p(0.1, 0, 0.65), H * 0.4, { up = true })
		end)
		show(C, 4.45, { loud = 1.1, ground = false })
	end
end

-- ══ HE CHANGES ═══════════════════════════════════════════════════════════════════════
function MeasureScenes.phases(W: any, help: any)
	local film, hush, heat, burst = help.film, help.hush, help.heat, help.burst
	-- AT 60%: HE EMPTIES A PAN. The weights go over the edge; there is room for somebody
	W.pan = function(C)
		local H, T = C.H, 1.45
		local ink = chalk(C)
		local Look = ink.look
		local _, panL = pans(C)
		C:pose(0, 0.35, tip(-0.3, { Torso = rx(-8) * ry(10), Head = rx(-14) * ry(34) }), "out")
		C:pose(0.45, 0.85, tip(-1.5, { Torso = rx(-10) * ry(14) * rz(4), Head = rx(-18) * ry(38), PanL = rz(-52) }), "in")
		C:pose(0.95, T - 0.05, tip(1.1, { Torso = rx(-6), Head = rx(-4) }), "inOut")
		C:pose(T, T + 0.12, tip(1.1, { Torso = rx(4), Head = rx(8), ArmL = rx(30) * rz(-64), ArmR = rx(20) * rz(30) }), "out")
		C:frame(0.62, { what = "face", yaw = -26, up = -0.12, fill = 0.6 }, { what = "face", up = -0.1, fill = 0.75 }, { ease = "smooth", fov = { 44, 40 } })
		C:shot(T - 0.62, panL + C.front * (H * 0.42) - C.side * (H * 0.22) + UP * (H * 0.02), panL + C.front * (H * 0.46) - C.side * (H * 0.16) - UP * (H * 0.12), panL, panL - C.side * (H * 0.2) - UP * (H * 0.27), { ease = "out", fov = { 56, 60 }, roll = { -6, 2 } })
		C:frame(3 - 0.7 - T, { what = "whole", yaw = 30, up = -0.34, fill = 1.0, off = 0.36 }, { what = "whole", up = -0.28, fill = 0.82, off = 0.42 }, { ease = "outExpo", fov = { 46, 54 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, tip(0), "inOut")
		C:still(T, 2.6)
		hush(C, T)
		heat(C, T, C.hue)
		local fell = {}
		if Look then
			for i = 1, 3 do
				local r = H * (0.05 - i * 0.008)
				local w = Look.weight(r, C.S.folder)
				w.put(F(panL + UP * H), 1)
				table.insert(C.P.cleanup, w.gone)
				table.insert(fell, { w = w, t = 0.72 + i * 0.09, r = r, x = (i - 2) * H * 0.05, i = i })
			end
		end
		local prev = C.each
		C.each = function(t: number, dt: number)
			ink.step(dt)
			for _, q in fell do
				local s = t - q.t
				if s > 0 then
					-- (over the edge, down, once off the floor, and on its side)
					q.from = q.from or (dish(C, -1) or F(panL)).Position
					local p0 = q.from - C.side * (H * 0.12) + C.front * q.x
					local drop = p0.Y - C.floor
					local fall = math.sqrt(2 * drop / 160)
					local y = if s < fall then drop - 80 * s * s else max(0, sin(clamp01((s - fall) / 0.3) * pi) * H * 0.05)
					local far = min(s, fall + 0.3) * H * 0.34
					local roll = min(s / fall, 1) * rad(90)
					q.w.put(CFrame.fromMatrix(V(p0.X, C.floor + y + q.r * 0.9 * min(1, s / fall), p0.Z) - C.side * far, C.side, UP) * A(0, 0, roll), if t > 2.5 then clamp01((t - 2.5) / 0.3) else 0)
					if s >= fall and not q.hit then
						q.hit = true
						C:sound("metal.clang", p0)
						C:sound("heavy.hit", p0)
						C:shake(0.2)
						C:fx("dust", V(p0.X, C.floor, p0.Z) - C.side * far, H * 0.12)
					end
				end
			end
			if prev then
				prev(t, dt)
			end
		end
		C:at(0.45, function()
			C:sound("earth.scrape", panL)
		end)
		burst(C, T, function()
			C:sound("metal.clang", C:p(0, 0.5, 0.35))
			if Look then
				ink.say(function()
					Look.number(C:p(0, 0.54, 0.4), "?", { life = 1.3, size = H * 0.13, color = WHITE, top = true })
				end)
			end
		end)
	end
	-- THE LAST TENTH: HE TAKES HIS PANS OFF. Nothing to weigh with; only the count
	W.nought = function(C)
		local H, T = C.H, 1.5
		local ink = chalk(C)
		local Look = ink.look
		local grab = { Torso = rx(-6), Head = rx(10), ArmR = rx(20) * rz(118), ArmL = rx(20) * rz(-118) }
		C:pose(0, 0.45, tip(0, grab), "out")
		C:pose(0.62, 0.72, tip(0.5, with(grab, { Torso = rx(-10) * rz(-5) })), "in")
		C:pose(0.72, 0.95, tip(-0.4, with(grab, { Torso = rx(-10) * rz(5) })), "smooth")
		C:pose(T - 0.2, T, with(tip(0, { Torso = rx(-30), Head = rx(-14), ArmR = rx(66) * rz(20), ArmL = rx(66) * rz(-20) }), {}), "in")
		C:pose(T + 0.3, T + 0.6, tip(0, { Torso = rx(6), Head = rx(14), ArmR = rx(150) * rz(18), ArmL = rx(150) * rz(-18) }), "out")
		C:frame(0.6, { what = "whole", yaw = -12, up = -0.3, fill = 0.84 }, { what = "whole", up = -0.32, fill = 0.98 }, { ease = "smooth", fov = { 52, 46 }, roll = { 0, 3 } })
		C:shot(T - 0.6, C:out(0.5, 0.5, 0.05), C:out(0.6, 0.42, 0.08), C:p(0, 0.44, 0.7), C:p(0, 0.5, 0.3), { ease = "in", fov = { 62, 66 }, roll = { 7, -2 } })
		C:frame(3 - 0.7 - T, { what = "face", yaw = 12, up = -0.1, fill = 0.6 }, { what = "face", up = -0.06, fill = 0.9 }, { ease = "outExpo", fov = { 44, 38 } })
		C:finish(T + 0.1, { plain = true, back = 0.7 })
		C:pose(2.45, 2.95, tip(0), "inOut")
		hush(C, T)
		-- the pans, let go of: from here on they lie where they fell (client/MeasureLook)
		local down = {}
		if Look then
			for s = -1, 1, 2 do
				local p = Look.pan(H * 0.155, C.S.folder)
				p.put(C:p(0, s * 0.54, 0.335), C:p(0, s * 0.54, 0.77), 1)
				table.insert(C.P.cleanup, p.gone)
				table.insert(down, { p = p, s = s })
			end
		end
		local prev = C.each
		C.each = function(t: number, dt: number)
			ink.step(dt)
			local s = t - T
			if s > 0 then
				if Look and not C.bare then
					C.bare = true
					Look.bare(C.model, true)
				end
				local k = clamp01(s / 0.3)
				for _, q in down do
					local at = C:p(0, q.s * 0.54, 0.335)
					local y = (at.Y - C.floor) * (1 - k * k) + H * 0.05
					local up = C:p(0, q.s * 0.54, 0.77)
					q.p.put(V(at.X, C.floor + y, at.Z), up:Lerp(V(at.X, C.floor + y + 1, at.Z), k), clamp01((t - 2.6) / 0.3))
				end
			end
			if prev then
				prev(t, dt)
			end
		end
		C.P.grade = function(t: number)
			t /= (C.P.scaled or 1)
			local k = clamp01(t / 0.4) * (1 - clamp01((t - 2.3) / 0.6))
			return { bri = -0.07 * k, sat = -0.75 * k, con = 0.05 + 0.2 * k, tint = WHITE:Lerp(rgb(232, 236, 255), k) }
		end
		for i = 0, 1 do
			C:at(0.62 + i * 0.12, function()
				C:sound("chain.clink", C:p(0, 0.5, 0.7))
				C:sound("metal.clang", C:p(0, 0.5, 0.7), { rank = 2, volume = 0.5 })
			end)
		end
		burst(C, T + 0.28, function()
			C:sound("metal.clang", C.foot)
			C:sound("boss.quake", C.foot)
			C:fx("ground", C:p(0, 0.54, 0), H * 0.3)
			C:fx("ground", C:p(0, -0.54, 0), H * 0.3)
			if Look then
				ink.say(function()
					Look.number(C:p(0.1, 0, 0.98), "5", { life = 1.2, size = H * 0.2, color = WHITE, top = true })
				end)
			end
		end)
	end
end

-- ══ HE FALLS ═════════════════════════════════════════════════════════════════════════
-- what he wrote last: a day, a month, and the year after this one
function MeasureScenes.date(): string
	local ok, n = pcall(os.date, "*t")
	local t: any = if ok and type(n) == "table" then n else { day = 29, month = 12, year = 2026 }
	return string.format("%d . %d . %d", t.day, t.month, t.year + 1)
end
function MeasureScenes.falls(D: any)
	D.numbers = function(C, _K, t)
		local H = C.H
		local ink = chalk(C)
		local Look = ink.look
		-- the beam swings once each way with nothing in it, and hangs level; he bows to it
		C:pose(t, t + 0.12, tip(-1.3, { Torso = rx(12) * rz(6), Head = rx(16), ArmR = rx(10) * rz(50), ArmL = rx(10) * rz(-50) }), "out")
		C:pose(t + 0.12, t + 0.42, tip(0.9, { Torso = rx(-4) * rz(-4), Head = rx(-6) }), "smooth")
		C:pose(t + 0.42, t + 0.66, tip(-0.35, { Torso = rx(-14), Head = rx(-18) }), "smooth")
		C:pose(t + 0.66, t + 0.9, tip(0, { Torso = rx(-34), Head = rx(-34), ArmR = rx(40) * rz(10), ArmL = rx(40) * rz(-10) }), "smooth")
		C:move(t + 0.5, t + 1.0, C:feet(V(0, -H * 0.05, 0)), "in")
		C:at(t + 0.05, function()
			C:sound("metal.clang", C:p(0, 0, 0.8))
			C:sound("chain.clink", C:p(0, 0.5, 0.5))
		end)
		C:burn(t + 0.75, t + 1.45)
		local n, r = 0, C.rng
		local most = if C.low then 7 else 15
		local prev = C.each
		C.each = function(s: number, dt: number)
			ink.step(dt)
			-- (numbers come off him, more and more of them, and climb)
			if Look and n < most and s > t + 0.35 + 1.0 * (n / most) ^ 0.7 then
				n += 1
				local a = n * 2.4
				local p0 = C:p(cos(a) * 0.16, sin(a) * 0.3, 0.2 + 0.6 * ((n * 7 % 11) / 11))
				local text = tostring((n * 7919 + 1234) % (10 ^ (2 + n % 4)) // 1)
				local v = V(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)) * (H * 0.06) + UP * (H * r:NextNumber(0.22, 0.42))
				ink.say(function()
					Look.number(p0, text, { life = 0.95, size = H * (0.05 + 0.02 * (n % 3)), color = if n % 4 == 0 then GOLD else CHALK, top = true, of = function(q: number): Vector3
						return p0 + v * q
					end })
				end)
			end
			if prev then
				prev(s, dt)
			end
		end
		-- one is left, where he stood, as long as the scene and a while after it
		C:at(t + 1.42, function()
			C:sound("holy.chime", C:p(0, 0, 0.4))
			C:fx("ring", C.foot + UP * 0.2, H * 0.5)
			if Look then
				Look.ruler(C:p(0, -0.42, 0.012), C:p(0, 0.42, 0.012), { life = 6, draw = 0.35, every = H * 0.84 / 12, tall = H * 0.03, w = 0.3, side = C.front, fade = 1 })
				Look.number(C:p(0, 0, 0.05), MeasureScenes.date(), { life = 6, size = H * 0.12, color = WHITE })
			end
		end)
	end
end

return MeasureScenes
