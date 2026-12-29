--[[
	THE RIB ROAD, SEEN (BitLeveling, client): what falls off the ribs before the birds do, the mother's cry out of the
	skull, and the giant's breath running down the road. server/HunterLive/SteppeBones says when.

		View.fx(d)                { dust = { x, z }, up, secs }  { nest = { x, z }, secs }  { breath = seconds until it runs }
		View.step(now, dt, eye)   each picture, while you are on the steppe
		View.away()               all of it gone
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any
local W = (require(Shared:WaitForChild("SteppeRules")) :: any).BONES.breath

local View: any = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BONE, DUST, WIND = rgb(236, 228, 208), rgb(206, 196, 176), rgb(140, 200, 255) -- art: bone, its dust, the blue wind

local function client(name: string): any
	local ok, m = pcall(function()
		return require((script.Parent :: any):FindFirstChild(name))
	end)
	return if ok then m else nil
end
local function sound(name: string, at: any, o: any?)
	pcall(function()
		client("WorldSfx").play(name, at, o or {})
	end)
end
local function fx(f: (any) -> ())
	pcall(function()
		f(client("CombatFx"))
	end)
end

local falls: { any } = {}
local chips: { any } = {}
local breath: any = nil
function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	local secs = math.clamp(tonumber(d.secs) or 2, 0.5, 6)
	if type(d.dust) == "table" then
		local at = Land.at(d.dust[1], d.dust[2], tonumber(d.up) or 150)
		table.insert(falls, { at = at, till = os.clock() + secs, next = 0, wide = 46 })
		sound("golem.crack", at, { volume = 1.1, pitch = 1.2 })
		sound("flier.screech", at, { volume = 1.3 })
	elseif type(d.nest) == "table" then
		local at = Land.at(d.nest[1], d.nest[2], 84)
		table.insert(falls, { at = at, till = os.clock() + secs, next = 0, wide = 30 })
		sound("flier.screech", at, { volume = 1.8, pitch = 0.62 })
		sound("golem.crack", at, { volume = 1.3, pitch = 0.8 })
		fx(function(C)
			C.shakeAt(at - V(0, 80, 0), 0.7, 190)
		end)
	elseif tonumber(d.breath) then
		View.stop()
		breath = { t0 = os.clock() + d.breath, parts = {} }
		local x, z = Land.boneRoad(W.from)
		sound("wind.suck", Land.at(x, z, 20), { volume = 1.8 })
	end
end
function View.stop()
	if breath then
		for _, p in breath.parts do
			p:Destroy()
		end
		breath = nil
	end
end
function View.step(now: number, dt: number, eye: Vector3)
	for i = #falls, 1, -1 do
		local q = falls[i]
		if now > q.till then
			table.remove(falls, i)
		elseif now >= q.next then
			q.next = now + 0.14
			local a = math.random() * 6.28
			local r = q.wide * (0.3 + 0.7 * math.random())
			local at = q.at + V(math.cos(a) * r, -4, math.sin(a) * r)
			fx(function(C)
				C.dust(at, 3.4, 2, DUST)
			end)
			local World = client("SteppeWorld")
			local from = World and World.shape("splinter")
			if from and #chips < 40 then
				local p = from:Clone()
				p.Name, p.CastShadow, p.Color = "Splinter", false, BONE
				p.Size *= 0.6 + math.random() * 0.9
				p.CFrame = F(at)
				p.Parent = Workspace
				local x, z = Land.of(at)
				table.insert(chips, { part = p, at = at, t0 = now, spin = V(math.random() * 5, 0, math.random() * 7), ground = Land.ORIGIN.Y + (Land.y(x, z)) })
			end
		end
	end
	-- (each falls all the way, and is dust where it lands)
	for i = #chips, 1, -1 do
		local c = chips[i]
		local t = now - c.t0
		local y = c.at.Y - 62 * t * t
		if y <= c.ground then
			fx(function(C)
				C.dust(V(c.at.X, c.ground + 0.5, c.at.Z), 1.8, 2, DUST)
			end)
			c.part:Destroy()
			table.remove(chips, i)
		else
			c.part.CFrame = F(c.at.X, y, c.at.Z) * A(c.spin.X * t, 0, c.spin.Z * t)
		end
	end
	if not breath then
		return
	end
	local d = W.from + (now - breath.t0) * W.speed
	if d > W.to + 80 then
		View.stop()
		return
	elseif now < breath.t0 then
		return
	end
	if #breath.parts == 0 and not breath.no then
		local World = client("SteppeWorld")
		local from = World and World.shape("gust")
		if from then
			for k = 1, 4 do
				local p = from:Clone()
				p.Name, p.Color, p.Transparency, p.CastShadow = "Breath", WIND, 0.42 + 0.1 * k, false
				p:SetAttribute("Full", p.Size)
				p.Parent = Workspace
				breath.parts[k] = p
			end
			breath.mid = from:GetAttribute("Mid") or V(0, 0, 0)
		else
			breath.no = true
		end
		local x, z = Land.boneRoad(W.from)
		sound("wind.big", Land.at(x, z, 20), { volume = 1.6 })
	end
	local here = nil
	for k, p in breath.parts do
		local s = d - (k - 1) * 30
		local x, z, t = Land.boneRoad(math.clamp(s, 0, W.to))
		local at = Land.at(x, z, 24)
		here = here or at
		local big = 1.15 + 0.22 * k
		p.Size = p:GetAttribute("Full") * big
		p.CFrame = F(at) * A(0, t + math.pi, 0) * A(0, 0, now * (3.4 - k * 0.4)) * F(breath.mid * big)
	end
	if here and (here - eye).Magnitude < 420 then
		if now >= (breath.puff or 0) then
			breath.puff = now + 0.07
			fx(function(C)
				C.dust(here - V(math.random(-14, 14), 21, math.random(-14, 14)), 3, 2, DUST)
			end)
		end
		if (here - eye).Magnitude < 130 and not breath.heard then
			breath.heard = true
			sound("wind.burst", nil, { volume = 1 })
		end
	end
	local _ = dt
end
function View.away()
	falls = {}
	for _, c in chips do
		c.part:Destroy()
	end
	chips = {}
	View.stop()
end

return View
