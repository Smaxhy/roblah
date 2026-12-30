--[[
	THE FIRST TIME YOU STAND IN THE SHATTERED SKY (BitLeveling, client), made with the same tools as the islands' films
	(client/SaltwindFilm: the stage, the shots; client/Cinematics plays it as { kind = "islandFilm", story = "sky" }).

		SkyFilm.arrival(P, S, d, api)    a lost work glove lies in the grass, the wind takes it over the edge; you walk out
		                                 on the wharf and the clouds draw apart; Tidehome comes up and lies down along it;
		                                 over its back to the white island at the far end, where something shines; and back
		                                 behind you, with Kessa's lamp ahead
		SkyFilm.show(name)               asks for it, when the land stands (server/HunterLive/Sky says so, once in a life)
	Any key ends it (the cutscenes' own rule); with cutscenes off nobody waits for anything.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Film: any = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local sin, cos, pi, max, min = math.sin, math.cos, math.pi, math.max, math.min
local rgb = Color3.fromRGB
local M = Enum.Material
local LEATHER, CUFF = rgb(196, 138, 82), rgb(96, 178, 255) -- art: a work glove and its blue cuff
local CLOUD, GOLD, BLUE = rgb(236, 244, 255), rgb(255, 214, 132), rgb(150, 206, 255) -- art: cloud, the light in the high court, the air

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function smooth(k: number): number
	return k * k * (3 - 2 * k)
end

-- a glove: a palm, four fingers a little curled, a thumb, a cuff
local function glove(K: any): (CFrame) -> ()
	local list = {}
	local function piece(size: Vector3, at: CFrame, color: Color3)
		table.insert(list, { p = K.egg(size * 1.3, F(0, -900, 0), color), at = F(at.Position * 1.3) * at.Rotation })
	end
	piece(V(0.72, 0.28, 0.86), F(0, 0, 0), LEATHER)
	piece(V(0.6, 0.31, 0.6), F(0, 0, 0.14), LEATHER)
	for i = 0, 3 do
		local x = -0.23 + i * 0.155
		local long = 0.5 - math.abs(i - 1.4) * 0.05
		piece(V(0.18, 0.18, long), F(x, 0.0, -0.46) * A(-0.25, 0, 0), LEATHER)
		piece(V(0.17, 0.17, 0.32), F(x, -0.09, -0.76) * A(-0.75, 0, 0), LEATHER)
	end
	piece(V(0.2, 0.2, 0.52), F(0.36, 0, -0.08) * A(0, -0.75, 0), LEATHER)
	-- (the cuff: a tube, a little wider at its end, with a blue band)
	for i, q in { { 0.46, 0.5, 0.5, LEATHER }, { 0.62, 0.56, 0.12, CUFF }, { 0.74, 0.6, 0.12, LEATHER } } do
		local p = K.part(V(q[3] * 1.3, q[2] * 1.3, q[2] * 1.3), F(0, -900, 0), q[4], M.SmoothPlastic)
		p.Shape = Enum.PartType.Cylinder
		table.insert(list, { p = p, at = F(0, 0, q[1] * 1.3) * A(0, pi / 2, i * 0.4) })
	end
	return function(cf: CFrame)
		for _, q in list do
			q.p.CFrame = cf * q.at
		end
	end
end

Film.SECONDS = 11.9
function Film.arrival(P: any, S: any, _d: any, api: any): boolean
	local shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
	local Land = require(shared:WaitForChild("SkyLand")) :: any
	local Path = require(shared:WaitForChild("SkyPath")) :: any
	local X, Jeju = client("SaltwindFilm"), client("JejuFilm")
	local K = X and X.tools.stage(P, S, api, BLUE)
	if not (K and Jeju and S.char and S.root) then
		return false
	end
	local I = Land.BY.I01
	local W = Land.wharf("I01")
	local out = V(W.out.X, 0, W.out.Z).Unit
	local side = out:Cross(UP).Unit -- (the whale comes from here)
	local base = Land.ORIGIN + V(I.x, I.y, I.z)
	local wharf = base + V(W.x, 0, W.z)
	local boards = 0.35
	-- (from the wharf's middle: so far out, so far aside, so high)
	local function at(o: number, s: number, h: number): Vector3
		return wharf + out * o + side * s + UP * h
	end
	K.look(at(0, 0, 0), at(0, 0, 0).Y)
	local C1, C2, C3, C4 = 2.3, 5.1, 7.5, 10.1

	-- YOU: a double that walks; the real one stands where it came, and is seen again for the last look
	local start = at(-7, 0.4, boards)
	local me = K.double(S.char, CFrame.lookAt(start, start + out))
	if not me then
		return false
	end
	local show = K.unseen({ S.char })
	me:snap("relax")
	me:hide()

	-- the whale: it comes in while this looks at it, whatever the clock says
	local Whale = client("SkyWhaleView")
	local dock = 0
	for n, a in Path.docks() do
		if a.id == "I01" then
			dock = (n - 1) * Path.LEG + Path.LOOP * 50
		end
	end
	if Whale then
		Whale.held = dock - 6
		P.cleanup = P.cleanup or {}
		table.insert(P.cleanup, function()
			Whale.held = nil
		end)
		K.every(function(t: number)
			local k = clamp01((t - C2 + 0.3) / (C3 - C2 + 0.2))
			Whale.held = if t < C4 - 0.05 then dock - 6 * (1 - k) ^ 1.7 + max(0, t - C3) else nil
		end)
	end

	-- 1. in the grass, right at the ground: a glove somebody lost. The wind takes it, over the edge and up
	local L0 = base + V(-101, 0, -17) -- (off the trodden way: there is grass)
	local lie = L0 + out * 4.6 + UP * 0.95
	local put = glove(K)
	K.every(function(t: number)
		if t > C2 then
			put(F(0, -900, 0))
			return
		end
		local k = max(0, t - 0.75)
		local shake = if t > 0.4 and k == 0 then sin(t * 46) * 0.05 else 0
		local go = out * (k ^ 2 * 7.5) + UP * (min(k, 0.6) * 2.1 + k ^ 1.7 * 2.4) + side * (sin(k * 3.1) * 0.7)
		put(F(lie + go) * CFrame.lookAt(V(0, 0, 0), out + side * 0.8).Rotation * A(0.3 + shake - k * 2.6, k * 1.7, k * 3.9 + shake))
	end)
	P:shot(C1, function(k: number)
		local u = smooth(k)
		local eye = L0 + UP * (2.3 + 0.2 * u) + side * (0.5 - 0.3 * u) - out * (0.6 * u)
		return eye, lie:Lerp(lie + out * 26 + UP * 10, u ^ 1.5) + UP * 0.35
	end, { ease = "linear", fov = { 44, 58 }, collide = false })
	P:at(0.1, function()
		api.sound("plant.rustle", lie, { volume = 0.8 })
		api.sound("amb.wind", lie, { volume = 0.7, pitch = 0.85 })
	end)
	P:at(0.72, function()
		api.sound("wind.burst", lie, { volume = 0.7, pitch = 0.9 })
	end)

	-- 2. behind you, out to the front edge; the clouds draw apart
	local puffs = {}
	for i = 1, K.many(11, 6) do
		local s = if i % 2 == 0 then 1 else -1
		local set, host = Jeju.puff(K, CLOUD)
		local b = host:FindFirstChildOfClass("Beam")
		if b then
			b.Brightness, b.LightEmission = 1.8, 0.25 -- (cloud in the morning sun, not smoke)
		end
		puffs[i] = { set = set, s = s, o = 46 + (i * 29 % 60), h = -6 + (i * 13 % 34), w = 52 + (i * 17 % 34), a = i * 1.7 }
	end
	K.every(function(t: number)
		local k = clamp01((t - C1 - 0.35) / 2.1)
		local thick = if t < C1 or t > C3 then 0 else 0.92 * (1 - smooth(clamp01((k - 0.45) / 0.55)))
		for _, q in puffs do
			local wide = 10 + 74 * smooth(k)
			q.set(at(q.o - 10 * k, q.s * (wide * (0.35 + (q.o % 7) / 8)), q.h + 9 * k), q.w, thick, q.a + t * 0.06 * q.s)
		end
	end)
	P:at(C1 - 0.05, function()
		me:show()
		local to = at(Path.WHARF.front * Path.WHARF.s - 3.2, 0.4, boards)
		me:walk(to, 2.3, { ease = "linear" })
	end)
	P:at(C1 + 2.35, function()
		me:pose("wonder", 6)
	end)
	P:shot(C2 - C1, function(k: number)
		local u = smooth(k)
		return at(-15 + 17.5 * u, -2.1 + 0.5 * u, 4.2 + 1.7 * u), at(26 + 60 * u, 1.5, 5.5 + 5 * u)
	end, { ease = "linear", fov = { 58, 66 }, collide = false })
	P:at(C1 + 0.3, function()
		api.sound("plant.creak", at(4, 0, 0), { volume = 0.7 })
	end)
	P:at(C1 + 1.15, function()
		api.sound("wind.big", at(20, 0, 10), { volume = 0.9, pitch = 0.9 })
	end)

	-- 3. from out in the air: you, small, at the end of the boards, and Tidehome comes up out of the white beside you
	P:shot(C3 - C2, function(k: number)
		local u = smooth(k)
		return at(86 - 10 * u, -50 - 6 * u, -9 + 7 * u), at(33 - 4 * u, 18 - 16 * u, -14 + 3 * u)
	end, { ease = "linear", fov = { 56, 60 }, roll = { 3, 0 }, collide = false })
	P:at(C2 + 0.1, function()
		api.sound("aquatic.whale", at(30, 20, 0), { volume = 2, pitch = 0.62, range = 900 })
	end)
	P:at(C3 - 0.35, function()
		api.sound("wood.smack", at(16, 0, 0), { volume = 1.1, pitch = 0.55 })
		api.call("CombatFx", "shake", 0.35)
	end)

	-- 4. up over its back: every region hangs there, and at the far end something shines in the high court
	local far = Land.BY[Land.REGIONS.sun.hub]
	local court = Land.ORIGIN + V(far.x, far.y + 60, far.z)
	local ray = (court - at(30, 0, 40)).Unit
	local shine = court - ray * 60
	local glow = (Jeju.puff(K, GOLD, 40, "glow"))
	K.every(function(t: number)
		local k = clamp01((t - C3 - 1.2) / 1.1)
		glow(shine, 1500 * (0.4 + 0.6 * k), 0.95 * sin(k * pi), 0.2)
	end)
	P:shot(C4 - C3, function(k: number)
		local u = smooth(k)
		return at(-6 - 8 * u, -10 + 6 * u, 13 + 34 * u), at(40, 12, 6):Lerp(court - UP * ((court - at(0, 0, 0)).Magnitude * 0.13), smooth(clamp01(k * 1.35)))
	end, { ease = "linear", fov = { 64, 46 }, collide = false })
	P:at(C3 + 0.35, function()
		api.card(P.words)
		api.sound("cine.gong", at(10, 0, 20), { volume = 0.5, pitch = 0.8 })
	end)
	P:at(C3 + 1.75, function()
		api.sound("bell.ring", at(10, 0, 20), { volume = 0.5, pitch = 1.5 })
	end)

	-- 5. behind you, where you stand: Kessa, her lamp, and the blue light over what comes first
	P:at(C4 - 0.05, show)
	local kessa = base + V(Land.QUAY.kessa[1], 0, Land.QUAY.kessa[2])
	local here = S.me
	local ahead = (kessa - here) * V(1, 0, 1)
	ahead = if ahead.Magnitude > 1 then ahead.Unit else out
	local right = ahead:Cross(UP).Unit
	P:shot(Film.SECONDS - C4, function(k: number)
		local u = smooth(k)
		return here - ahead * (13 - 2.5 * u) + right * 2.6 + UP * (5.4 - 0.6 * u), kessa + UP * 4
	end, { ease = "linear", fov = { 60, 64 }, collide = false })
	P.handBack = { face = kessa }
	P.grade = function(t: number)
		local k = clamp01(t / 0.5) * (1 - clamp01((t - C4) / 0.8))
		return { sat = 0.06 * k, con = 0.06 * k, tint = Color3.new(1, 1, 1):Lerp(rgb(255, 248, 232), k) } -- art: morning
	end
	return true
end

-- when the land stands and the screen is free: the words are the land's own
function Film.show(name: string)
	local Cine = client("Cinematics")
	local Land = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("SkyLand")) :: any
	if not Cine or Film[name] == nil then
		return
	end
	local Whale = client("SkyWhaleView")
	for _ = 1, 30 do
		if Whale and Whale.ready and Whale.ready() then
			break
		end
		task.wait(0.15)
	end
	return Cine.play({ kind = "islandFilm", story = "sky", film = name, rank = 1, kicker = "A LAND IN THE AIR", title = string.upper(Land.NAME), sub = "Six regions. Each rank of yours opens the next." })
end
local _ = cos
return Film
