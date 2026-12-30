--[[
	THE STANDING HERD, SEEN (BitLeveling, client): the breath of the one that lives, its heart when you are near, and how it
	runs once it is awake. server/HunterLive/SteppeHerd says when; where it runs is the same sum on both sides
	(Hunter/SteppeLand.herdAt).

		View.fx(d)     { breath = k }  { wake = k, from = studs, start = seconds }  { over = "free" | "stone" }
		View.step(now, dt, eye)   View.away()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter")
local Land = require(Shared:WaitForChild("SteppeLand")) :: any
local R = (require(Shared:WaitForChild("SteppeRules")) :: any).HERD

local View: any = { state = {} }
local V, A = Vector3.new, CFrame.Angles
local BREATH, LIGHT, STONE = Color3.fromRGB(214, 228, 255), Color3.fromRGB(150, 204, 255), Color3.fromRGB(170, 170, 186) -- art: breath in the cold, light, stone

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
local function fx(name: string, ...: any)
	local args = { ... }
	pcall(function()
		client("CombatFx")[name](table.unpack(args))
	end)
end

local breath: any = nil -- { k, t0, puff }
local run: any = nil -- { t0, from, part, mid, over? }
local function thing(k: any): any
	return Land.HERD.things[tonumber(k) or 0]
end
-- its nose: before it and higher
local function nose(t: any): Vector3
	local d = V(-math.sin(t.turn), 0, -math.cos(t.turn))
	return Land.at(t.x, t.z, (if t.n == 1 or t.n == 3 then 14 else 10) * t.s) + d * 11 * t.s
end
local function drop()
	if run then
		if run.part then
			run.part:Destroy()
		end
		run = nil
	end
end
function View.fx(d: any)
	if type(d) ~= "table" then
		return
	end
	local now = os.clock()
	if d.breath then
		local t = thing(d.breath)
		if t then
			breath = { t = t, t0 = now, next = now, beat = 0 }
			-- (what it runs as, once it is awake)
			local W = client("SteppeWorld")
			if W and W.want and not View.state.wanted then
				View.state.wanted = true
				W.want({ "ghost2" })
			end
		end
	elseif d.wake then
		local t = thing(d.wake)
		if not t then
			return
		end
		drop()
		breath = nil
		local W = client("SteppeWorld")
		local from = W and W.ready and W.ready("ghost2")
		run = { t0 = now + (tonumber(d.start) or 1.6), from = tonumber(d.from) or 0, stone = t, born = now, puff = 0, step = 0 }
		if from then
			local p = from:Clone()
			p.CastShadow = false
			p.Transparency = 1
			p.Parent = Workspace
			run.part, run.mid = p, from:GetAttribute("Mid") or Vector3.zero
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = LIGHT, 34, 2
			light.Parent = p
		end
		local at = Land.at(t.x, t.z, 7)
		sound("earth.crack", at, { volume = 1.4 })
		sound("beast.growl", at, { volume = 1.2, pitch = 1.5 })
		fx("shards", at, 18, STONE, 20)
		fx("flash", at, LIGHT, 14)
	elseif d.over and run then
		run.over, run.free = now, d.over == "free"
		if run.free then
			sound("bell.chime", run.at, { volume = 1.5, pitch = 1.1 })
			sound("wind.burst", run.at, { volume = 1 })
		else
			sound("frost.cracks", run.at, { volume = 1.2 })
			fx("dust", run.at, 5, 12, STONE)
			drop()
		end
	end
end
function View.step(now: number, _dt: number, eye: Vector3)
	if breath then
		local t = now - breath.t0
		local at = nose(breath.t)
		if t > 1.1 then
			breath = nil
		elseif now >= breath.next then
			breath.next = now + 0.16
			local d = V(-math.sin(breath.t.turn), 0, -math.cos(breath.t.turn))
			fx("dust", at + d * t * 6 + V(0, t * 1.5, 0), 1.6 + t * 2.4, 3, BREATH)
			-- (its heart, only when you are near enough to have found it)
			local far = (eye - at).Magnitude
			if breath.beat < 2 and far < 120 then
				breath.beat += 1
				sound("cine.whomp", at, { volume = 0.9 * (1 - far / 130), pitch = if breath.beat == 1 then 0.8 else 0.7 })
			end
		end
	end
	local r = run
	if not r then
		return
	end
	local go = math.max(0, now - r.t0)
	local x, z, dx, dz = Land.herdAt(r.from + go * R.speed)
	local to = Land.at(x, z, 0)
	-- (from where it stood it comes over to its way in the first moments)
	local stood = Land.at(r.stone.x, r.stone.z, 0)
	local k = math.clamp((now - r.born) / math.max(0.1, r.t0 - r.born + 0.6), 0, 1)
	local at = stood:Lerp(to, k * k * (3 - 2 * k))
	local dir = if k < 1 and (to - stood).Magnitude > 4 then ((to - stood) * V(1, 0, 1)).Unit else V(dx, 0, dz)
	local gone = 0
	if r.over then
		-- it leaves the ground, higher and higher, and is only light
		gone = math.clamp((now - r.over) / 2.2, 0, 1)
		at += V(0, 46 * gone * gone, 0)
	end
	r.at = at + V(0, 5, 0)
	local phase = now * 10
	local y = math.abs(math.sin(phase)) * 2
	if r.part then
		r.part.CFrame = CFrame.lookAt(at + V(0, y, 0), at + V(0, y, 0) + dir) * A(math.sin(phase * 2) * 0.12 + gone * 0.5, 0, 0) * CFrame.new(r.mid)
		r.part.Transparency = 1 - 0.85 * math.clamp((now - r.born) / 0.5, 0, 1) * (1 - gone)
	end
	if not r.over then
		if now > r.puff then
			r.puff = now + 0.1
			fx("dust", at + V(0, 0.6, 0), 3, 3, Land.C.trail)
			fx("sparks", at + V(0, 6, 0) - dir * 6, LIGHT, 2, -dir)
		end
		if now > r.step and (eye - at).Magnitude < 260 then
			r.step = now + 0.22
			sound("step.grass", at, { volume = 1.3, pitch = 0.8 })
		end
	elseif gone >= 1 then
		drop()
	end
end
function View.away()
	drop()
	View.state.wanted = nil
	breath = nil
end
return View
