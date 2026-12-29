--[[
	THE LAST STEP (BitLeveling, client). Act 5 of the Measure (docs/ENDGAME_ARCS.md), the first time through the door at
	the top of the stair; client/Cinematics DIRECT.measureStep plays it. Nine and a half seconds:

		LastStep.step(P, S, d, api)     the top of the stair, over the clouds. The number over your head goes down with
		                                every step. Behind you, all the way down, the lamps of whoever came along
		                                (d.who: te_all, te_few, te_alone). The door is open by the width of a finger

	Its stone is the world kit's (Hunter/WorldKit roles), its lines are client/MeasureLook's.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LastStep = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local rad, sin, cos, pi, max = math.rad, math.sin, math.cos, math.pi, math.max
local rgb, M = Color3.fromRGB, Enum.Material
local WHITE, CHALK, GOLD, LAMP = Color3.new(1, 1, 1), rgb(255, 250, 238), rgb(255, 206, 110), rgb(255, 208, 138)
local STONE, WORN, BRASS, CLOUD = rgb(196, 194, 196), rgb(150, 152, 164), rgb(206, 164, 84), rgb(150, 162, 200)
local STAND = A(0, 0, pi / 2)
LastStep.LONG = 9.6
LastStep.LEFT = { "3", "2", "1", "0" } -- (what it still has for you, by where you are)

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
	return if typeof(t) == "Vector3" then t elseif type(t) == "table" and #t >= 3 then V(t[1], t[2], t[3]) else nil
end
-- how deep and how high one step is, and how many can be seen
local DEEP, RISE, STEPS = 2.6, 1, 20
local function height(f: number): number
	return if f >= -4 then 0 else -math.ceil((-4 - f) / DEEP - 1e-3) * RISE
end

function LastStep.step(P: any, S: any, d: any, api: any): boolean
	local Scenes, Look, Actors = client("GateScenes"), client("MeasureLook"), client("Actors")
	local mid, at = v3(d.hall), v3(d.at)
	if not (Scenes and Scenes.stage and Look and Actors and mid and at) then
		return false
	end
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
	local kit: any = nil
	pcall(function()
		kit = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldKit"))
	end)
	local a = K.a
	-- (far over the Gate, where nothing of it is seen)
	local top = V(mid.X, mid.Y + 420, mid.Z)
	local function pt(f: number, s: number, u: number): Vector3
		return top + way * f + side * s + UP * u
	end
	local function on(f: number, s: number): Vector3
		return pt(f, s, height(f))
	end
	local face = CFrame.lookAt(V(0, 0, 0), way)
	local function put(size: Vector3, f: number, s: number, u: number, color: Color3, mat: any, turn: CFrame?, role: string?): any
		local p = K.part(size, F(pt(f, s, u)) * face * (turn or F(0, 0, 0)), color, mat)
		if role then
			p:SetAttribute("WorldRole", role)
			if kit then
				pcall(kit.dressOne, p)
			end
		end
		return p
	end
	local function ball(r: number, f: number, s: number, u: number, color: Color3, mat: any): any
		local p = put(V(r, r, r), f, s, u, color, mat)
		p.Shape = Enum.PartType.Ball
		return p
	end

	-- (a bank of cloud: wide and low, which a ball of Roblox's own can't be)
	local function bank(size: Vector3, f: number, s: number, u: number, color: Color3)
		local p = put(size, f, s, u, color, M.SmoothPlastic)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end

	-- ── the stair ──
	put(V(19, 1.4, 9), 0.5, 0, -0.7, STONE, M.Marble, nil, "dais_step")
	for k = 1, STEPS do
		put(V(16, RISE + 0.3, DEEP + 0.5), -4 - (k - 0.5) * DEEP, 0, -k * RISE - RISE / 2, if k % 2 == 0 then STONE else WORN, M.Marble, nil, "stair_tread")
	end
	for i = 0, 6 do
		local f = -5 - i * 7.6
		for s = -1, 1, 2 do
			local post = put(V(3.6, 0.9, 0.9), f, s * 8.6, height(f) + 1.6, STONE, M.Marble, STAND)
			post.Shape = Enum.PartType.Cylinder
			ball(1.3, f, s * 8.6, height(f) + 3.7, BRASS, M.Metal)
		end
	end
	-- the door: no handle, and no name on it
	for s = -1, 1, 2 do
		put(V(2.2, 13, 2.4), 6.6, s * 5, 6.5, STONE, M.Marble, nil, "pier_stone")
	end
	put(V(13.4, 1.8, 3), 6.6, 0, 13.9, STONE, M.Marble, nil, "capital_block")
	local leaf = put(V(7.4, 12.8, 0.8), 6.6, 0.35, 6.4, rgb(96, 98, 116), M.Marble, A(0, rad(5), 0), "door_slab")
	-- cloud at its foot, and stars
	for i = 0, 7 do
		local s = 15 + (i * 7) % 11
		bank(V(s * 1.8, s * 0.6, s), -8 - i * 5.4, (if i % 2 == 0 then -1 else 1) * (20 + (i * 5) % 9), height(-8 - i * 5.4) - 5, CLOUD:Lerp(WHITE, (i % 3) * 0.12))
	end
	-- (and a whole sea of it under everything)
	for i = 0, 11 do
		bank(V(150, 26, 110), 24 - math.floor(i / 3) * 58, (i % 3 - 1) * 84, -42 - (i * 5) % 9, CLOUD:Lerp(rgb(70, 80, 122), 0.3 + (i % 4) * 0.1))
	end
	local low = Look.low()
	for i = 0, if low then 11 else 19 do
		local r = i * 2.4
		ball(0.5 + (i % 3) * 0.25, 42 + (i * 13) % 26, sin(r) * (18 + (i * 11) % 46), 8 + (i * 17) % 44, rgb(236, 240, 255), M.Neon)
		if i % 2 == 0 then
			ball(0.6 + (i % 3) * 0.3, -70 - (i * 9) % 20, cos(r) * (14 + (i * 7) % 50), 6 + (i * 19) % 34, rgb(236, 240, 255), M.Neon)
		end
	end
	K.light(pt(-9, 7, 7), rgb(196, 208, 255), 1.6, 40)
	K.light(pt(-2, -8, 6), rgb(190, 202, 250), 1.3, 34)
	local crack = K.light(pt(4.4, 0, 6), rgb(255, 240, 214), 0.9, 14)

	-- ── whoever came along, each with a lamp ──
	local who = d.who or "te_all"
	local folk: { any } = {}
	local function dress(seed: string): any
		local ok, look = pcall(function()
			local Looks = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Looks")) :: any
			return (Looks.forPerson(seed, nil, { civilian = true, crowd = true, mixed = true }))
		end)
		return if ok then look else nil
	end
	-- (a body is seventy pieces and a lamp is one: two of them near you, and everybody else is a light. The few who
	-- have been in there with you wear their armor; of everybody, most never had any)
	local many = if who == "te_all" then 2 elseif who == "te_few" then 2 else 0
	many = if low then math.ceil(many / 2) else many
	for i = 1, many do
		local f, s = -15.5 - i * 5.2, (if i % 2 == 0 then -1 else 1) * (3.4 + (i % 3))
		local ok, p = pcall(Actors.person, S.folder, if who == "te_few" then { name = "Friend", preset = if i == 1 then "vanguard" else "commander", rank = 4 } else { name = "Friend", civilian = true, look = dress("stair" .. i) })
		if ok and p then
			table.insert(folk, p)
			p:place(CFrame.lookAt(on(f, s), on(f, s) + way))
			p:look(pt(0, 0, 5))
			p:hold({ ArmR = A(rad(74), 0, 0) }, 6)
			table.insert(P.cleanup, function()
				pcall(p.destroy, p)
			end)
		end
	end
	-- (and the rest of them, all the way down: a lamp each)
	local lamps = if who == "te_all" then (if low then 14 else 34) elseif who == "te_few" then 5 else 1
	for i = 1, lamps do
		local f = if who == "te_alone" then -19.5 else -20.5 - i * (32 / lamps)
		local s = if who == "te_alone" then 5 else ((i * 5) % 13) - 6
		ball(0.55, f, s, height(f) + (if who == "te_alone" then 0.5 else 3), LAMP, M.Neon)
		if i % 12 == 1 then
			K.light(pt(f, s, height(f) + 4), LAMP, 1.8, 15)
		end
	end

	-- ── you ──
	local from, stand, last = on(-13.5, 1.2), on(-6.2, 0.6), on(0.6, 0.2)
	a:place(CFrame.lookAt(from, from + way))
	a:mood("calm")
	K.every(function(_: number, dt: number)
		ink.step(dt or 1 / 60)
		for _, p in folk do
			if not p.dead then
				p:step(dt or 1 / 60)
			end
		end
	end)
	local function count(n: number, life: number)
		ink.say(function()
			Look.number(a:head() + UP * 1.35, LastStep.LEFT[n], { life = life, size = 1.4, color = if n == 4 then WHITE else GOLD, top = true, of = function()
				return a:head() + UP * 1.35
			end })
		end)
	end

	-- 1. from the steps behind you: your back, and the door over you
	P:shot(2.4, api.MOVES.dolly(pt(-19.4, -4.6, height(-19.4) + 1.7), pt(-16.4, -3.8, height(-16.4) + 2.1), pt(4, 0.5, 5.5), pt(6, 0, 5.6)), { ease = "inOut", fov = { 62, 54 }, roll = { 4, 0 }, collide = false })
	P:at(0, function()
		api.sound("wind.gust", top, { rank = 1, volume = 0.3 })
		a:walk(stand, 3.2, { ease = "inOut" })
		count(1, 1.5)
	end)
	P:at(1.5, function()
		count(2, 1.6)
		api.sound("bell.chime", a:head(), { rank = 1, volume = 0.22 })
	end)
	-- 2. from over the door, down the whole of it: who is on the stair
	P:shot(2.5, api.MOVES.dolly(pt(5, -7, 13.5), pt(3.5, -5.6, 11.4), pt(-22, 1, -7), pt(-16, 0.6, -4)), { ease = "smooth", fov = { 64, 56 }, roll = { -3, 0 }, collide = false })
	P:at(3.25, function()
		if who ~= "te_alone" then
			-- (somebody lifts a lamp, and then all of them do)
			for i, p in folk do
				p:hold({ ArmR = A(rad(150 - i * 6), 0, 0) }, 3.4)
			end
			api.sound("arcane.shimmer", pt(-20, 0, 0), { rank = 1, volume = 0.24 })
		end
	end)
	-- 3. you
	P:at(3.4, function()
		a:walk(last, 2.6, { ease = "inOut" })
	end)
	P:shot(1.35, api.MOVES.dolly(pt(5.2, 3.8, 4.6), pt(4.8, 3, 4.8), pt(-2.4, 0.4, 4.9), pt(-0.6, 0.2, 5.3)), { ease = "out", fov = { 52, 46 }, collide = false })
	P:at(4.95, function()
		count(3, 2.1)
		api.sound("bell.chime", a:head(), { rank = 1, volume = 0.26 })
	end)
	-- 4. over your shoulder: a hand on it
	P:shot(1.75, api.MOVES.dolly(pt(-5.4, 3.4, 5.6), pt(-4, 2.6, 5.4), pt(6, 0, 5.4), pt(6, 0.2, 5.8)), { ease = "smooth", fov = { 54, 46 }, roll = { 2, 0 }, collide = false })
	P:at(6.35, function()
		a:look(pt(6, 0, 6))
		a:hold({ ArmR = A(rad(84), 0, rad(6)) }, 5)
	end)
	-- (the light in the crack: one tall line, and then a wide one)
	P:at(4.9, function()
		ink.say(function()
			for i = -1, 1 do
				local l = Look.take()
				if l then
					Look.run(3.7, function(_, t)
						local open = clamp01((t - 2.4) / 0.9)
						local w = 0.16 + 0.8 * open
						local x = 3.5 + i * (0.06 + 1.1 * open)
						Look.lay(l, pt(5.9, -x, 0.3), pt(5.9, -x, 12.4), w, CHALK, (0.75 + 0.2 * open) * clamp01(t / 0.3) * clamp01((3.7 - t) / 0.2))
					end, function()
						Look.give(l)
					end)
				end
			end
		end)
	end)
	P:at(7.2, function()
		count(4, 1.4)
		api.sound("earth.scrape", pt(6, 0, 5), { rank = 1, volume = 0.45 })
		api.call("CombatFx", "shake", 0.2)
		leaf.CFrame *= F(1.2, 0, -0.6) * A(0, rad(-14), 0) -- (away from the light)
		crack.Brightness, crack.Range = 2.2, 26
	end)
	-- 5. and in
	local near = mid - way * ((tonumber(d.deep) or 90) / 2)
	local start = V(at.X, mid.Y, at.Z) + way * max(2, (near - at):Dot(way) - 4)
	start = V(start.X, api.groundY(start + UP * 5, K.ignore), start.Z)
	local T5 = 8
	P:shot(1.5, api.MOVES.dolly(start - way * 7 + side * 2.6 + UP * 4.4, S.cam.Position, mid + UP * 6, S.camAhead), { ease = "inOut", fov = { 60, S.camFov }, collide = false })
	P:at(T5, function()
		a:look(nil)
		a:hold({ ArmR = A(0, 0, 0) }, 6)
		a:place(CFrame.lookAt(start, start + way))
		api.call("CombatFx", "impactFrame", "white")
	end)
	P:at(T5 + 0.75, function()
		K.back()
		api.card({ style = "soft", rank = d.rank, color = CHALK, kicker = d.kicker, title = d.title, sub = d.sub, hold = 2.2 })
	end)
	P.grade = function(t: number)
		local out = 1 - clamp01((t - T5 - 0.3) / 0.8)
		local lit = clamp01((t - 7.2) / 0.8) * (if t < T5 then 1 else 0)
		local flash = max(1 - math.abs(t - T5) / 0.16, 0)
		return { bri = -0.02 * out + 0.1 * lit + 0.14 * flash, sat = -0.04 * out, con = 0.12 * out, tint = WHITE:Lerp(rgb(226, 230, 255), out * (1 - lit)) }
	end
	P.vignette = function(t: number)
		return 0.38 * (1 - clamp01((t - T5) / 0.8))
	end
	P.handBack = { keep = true }
	return true
end

return LastStep
