--[[
	THE UPPER ROAD'S FILMS (BitLeveling, client; beside SkyFilm, which plays them): what the guardians of Rimewake and the
	Noon Works look like the first time in a life.

		windgauge   SNOWQUILL STANDS UP: snow runs low past a fir; behind the fir it is so still that a feather stands on
		            its point; what was a heap of snow opens four wings, two and two; under the low one a pin of white iron
		            rocks in its clip; and from behind you, its needles cross and turn apart
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local High: any = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local UP = V(0, 1, 0)
local sin, cos, pi = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local SNOW, ICE, GOLD, FEATHER = rgb(240, 250, 255), rgb(150, 214, 255), rgb(236, 176, 84), rgb(250, 252, 255) -- art: snow, thin light, brass, a feather

function High.install(Film: any, tool: any)
	local client, clamp01, smooth = tool.client, tool.clamp01, tool.smooth
	local function shared(name: string): any
		return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild(name)) :: any
	end
	-- a breath of wind you can see: gives back what sets it
	local function breaths(K: any, S: any, n: number): any
		local World, Look = client("SkyWorld"), shared("SkyLook")
		local list = {}
		for i = 1, n do
			local p = nil
			pcall(function()
				p = World.sign(Look.gust(SNOW))
			end)
			if p then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.CFrame = F(0, -900, 0)
				p.Parent = S.folder
				list[i] = p
			else
				list[i] = K.egg(V(0.2, 0.1, 6), F(0, -900, 0), SNOW)
			end
		end
		return list
	end

	Film.WINDGAUGE = 12
	function Film.windgauge(P: any, S: any, d: any, api: any): boolean
		local X, Jeju = client("SaltwindFilm"), client("JejuFilm")
		local K = X and X.tools.stage(P, S, api, ICE)
		local body = d.body
		local root = body and body.PrimaryPart
		if not (K and Jeju and S.char and S.root and root) then
			return false
		end
		local Land, Rules = shared("SkyLand"), shared("SkyRules")
		local I = Land.BY.I50
		local mid = Land.world(I.x, I.y, I.z)
		local it = V(root.Position.X, mid.Y, root.Position.Z)
		local here = S.me
		-- (the fir nearest to you: the film is about standing behind it)
		local fir, best = mid + V(64, 0, -40), math.huge
		for _, q in Rules.GUARDS.snowquill.posts do
			local at = V(mid.X + q[1], mid.Y, mid.Z + q[2])
			local far = (at - here).Magnitude
			if far < best then
				fir, best = at, far
			end
		end
		local wind = ((fir - it) * V(1, 0, 1)).Unit -- (from it, over the fir)
		local side = wind:Cross(UP).Unit
		K.look(it, mid.Y)
		local C1, C2, C3, C4 = 2.1, 4.4, 7.6, 9.5
		local function open(k: number)
			pcall(function()
				body:SetAttribute("SkyRise", k)
			end)
		end
		open(0)
		P.cleanup = P.cleanup or {}
		table.insert(P.cleanup, function()
			pcall(function()
				body:SetAttribute("SkyRise", nil)
			end)
		end)
		K.every(function(t: number)
			open(if t < C2 + 0.4 then 0 elseif t < C3 then smooth(clamp01((t - C2 - 0.4) / 2.2)) else 1)
		end)

		-- the wind, all the way through: low over the snow, and never behind the fir
		local streaks = breaths(K, S, K.many(22, 10))
		K.every(function(t: number)
			for i, p in streaks do
				local along = (t * (46 + 14 * ((i * 0.37) % 1)) + i * 31) % 150 - 90
				local off = (((i * 0.618) % 1) - 0.5) * 54
				local lee = along > 0 and along < 30 and math.abs(off) < 7
				local at = fir + wind * along + side * off + UP * (0.7 + 9 * ((i * 0.771) % 1) ^ 2 + 0.4 * sin(t * 3 + i))
				p.CFrame = if lee then F(0, -900, 0) else CFrame.fromMatrix(at, UP:Cross(-wind), UP, -wind)
				pcall(function()
					p.Size = V(1.1, p.Size.Y, 17)
					p.Transparency = 0.35 + 0.3 * ((i * 0.29) % 1)
				end)
			end
		end)

		-- 1. at the height of the snow: it runs past the fir
		P:shot(C1, function(k: number)
			local u = smooth(k)
			return fir - wind * (20 - 7 * u) + side * (13 - 3 * u) + UP * (1.5 + 0.5 * u), fir + wind * 6 + UP * (4 + 2 * u)
		end, { ease = "linear", fov = { 62, 54 }, roll = { 4, 0 }, collide = false })
		P:at(0.05, function()
			api.sound("wind.big", fir, { volume = 1.1, pitch = 1.05 })
		end)

		-- 2. behind the fir: a feather stands on its point
		local still = fir + wind * 11
		local quill, vane, spine = K.egg(V(0.05, 1.5, 0.05), F(0, -900, 0), GOLD), K.egg(V(0.5, 1.5, 0.09), F(0, -900, 0), FEATHER), K.egg(V(0.24, 1.1, 0.12), F(0, -900, 0), ICE)
		K.every(function(t: number)
			local on = t < C2
			local lean = A(0.05 * sin(t * 1.7), t * 0.5, 0.04 * sin(t * 1.3))
			local at = F(still + UP * 0.1) * lean
			quill.CFrame = if on then at * F(0, 0.7, 0) else F(0, -900, 0)
			vane.CFrame = if on then at * F(0, 1.55, 0) else F(0, -900, 0)
			spine.CFrame = if on then at * F(0.05, 1.35, 0) else F(0, -900, 0)
		end)
		P:shot(C2 - C1, function(k: number)
			local u = smooth(k)
			return still + side * (5.6 - 2.2 * u) + wind * (2.4 - 1.4 * u) + UP * (1 + 0.5 * u), still + UP * (1.2 + 0.1 * u)
		end, { ease = "linear", fov = { 44, 36 }, collide = false })
		P:at(C1 + 0.15, function()
			api.sound("holy.ding", still, { volume = 0.5, pitch = 1.5 })
		end)

		-- 3. round it from behind: two wings, and two more
		local tall = 9
		pcall(function()
			local _, size = body:GetBoundingBox()
			tall = size.Y
		end)
		P:shot(C3 - C2, function(k: number)
			local u = smooth(k)
			local a = 2.5 - 1.75 * u
			local out = (wind * cos(a) + side * sin(a)) * (tall * (1.05 + 0.25 * u))
			return it + out + UP * (tall * (0.16 + 0.12 * u)), it + UP * tall * (0.4 + 0.1 * u)
		end, { ease = "linear", fov = { 56, 60 }, roll = { -3, 0 }, collide = false })
		P:at(C2 + 0.4, function()
			api.sound("frost.cracks", it, { volume = 1.3, pitch = 0.7 })
			api.call("CombatFx", "shake", 0.3)
		end)
		P:at(C2 + 1.4, function()
			api.sound("wind.burst", it, { volume = 1.3, pitch = 0.7 })
			api.card(P.words)
		end)
		P:at(C2 + 2.3, function()
			api.sound("frost.shatter", it, { volume = 1.1, pitch = 0.8 })
		end)

		-- 4. under the low wing: the pin rocks in its clip
		local wing = body:FindFirstChild("LowerWingR", true) or body:FindFirstChild("WingR", true)
		local clip = if wing and wing:IsA("BasePart") then wing.Position else it + UP * tall * 0.4
		local pin, head, shine = K.egg(V(0.5, 3.4, 0.5), F(0, -900, 0), FEATHER), K.egg(V(1.2, 1.2, 0.36), F(0, -900, 0), GOLD), K.egg(V(0.5, 0.5, 0.42), F(0, -900, 0), ICE)
		local eye = clip + wind * tall * 0.5 - side * 3
		K.every(function(t: number)
			local on = t >= C3 and t < C4
			local face_ = CFrame.fromMatrix(clip:Lerp(eye, 0.2), side, UP, side:Cross(UP))
			local slip = if t > C3 + 0.9 then 0.3 * math.abs(sin((t - C3) * 9)) * (1 - clamp01((t - C3 - 0.9) / 0.9)) else 0
			local at = face_ * A(0, 0, 0.35 + slip) * F(0, slip * 0.8, 0)
			pin.CFrame = if on then at else F(0, -900, 0)
			head.CFrame = if on then at * F(0, 2, 0) else F(0, -900, 0)
			shine.CFrame = if on then at * F(0, 2, 0) else F(0, -900, 0)
		end)
		P:shot(C4 - C3, function(k: number)
			local u = smooth(k)
			return eye + UP * (0.6 - 0.8 * u) + side * 1.4 * u, clip:Lerp(eye, 0.2) + UP * 0.5
		end, { ease = "linear", fov = { 46, 38 }, collide = false })
		P:at(C3 + 0.9, function()
			api.sound("metal.clang", clip, { volume = 0.7, pitch = 1.7 })
		end)

		-- 5. behind you: the fir, the still place, and it
		local ahead = (it - here) * V(1, 0, 1)
		ahead = if ahead.Magnitude > 1 then ahead.Unit else -wind
		local right = ahead:Cross(UP).Unit
		P:shot(Film.WINDGAUGE - C4, function(k: number)
			local u = smooth(k)
			return here - ahead * (15 - 2 * u) + right * 3.4 + UP * (7 - 0.8 * u), it + UP * tall * (0.55 - 0.15 * u)
		end, { ease = "linear", fov = { 60, 64 }, collide = false })
		P:at(C4 + 0.5, function()
			api.sound("blade.draw", it, { volume = 1.2, pitch = 0.7 })
		end)
		P:at(C4 + 1.2, function()
			api.sound("blade.draw", it, { volume = 1.2, pitch = 0.9 })
		end)
		P.handBack = { face = it }
		P.grade = function(t: number)
			local k = clamp01(t / 0.5) * (1 - clamp01((t - C4) / 0.8))
			return { sat = -0.08 * k, con = 0.12 * k, tint = Color3.new(1, 1, 1):Lerp(rgb(214, 234, 255), k) } -- art: snow light
		end
		return true
	end
end
local _ = pi

return High
