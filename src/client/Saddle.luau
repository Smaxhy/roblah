--[[
	ON A BEAST'S BACK (BitLeveling, client). server/HunterLive/Saddle keeps the rules, Hunter/Rides has the numbers,
	client/RideModels draws and moves the beasts. Here:

	  the long gallop   wind past your ears while your own beast (or the one you sit behind on) is all out: thin white
	                    strokes streaming by, a gust as it begins. The wider view is client/PlayerCamera's, the heavier
	                    dust RideModels'
	  the charge        everybody's: the ground burst open along the beast's way, and each foe it met
	  a friend behind   RIDE ALONG on a friend's beast, when you stand by it; a jump gets you off

		Saddle.start({ event, call, toast, list = () -> friends on this server (client/FriendMarks), input? })
		Saddle.charge(d)            one charge drawn (d: the server's rideCharge)
		Saddle.canJoin(me, ch)      may I get on behind this one, as far as this client can tell
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Saddle = {}
local V = Vector3.new
local WIND = Color3.fromRGB(236, 244, 255) -- art: wind
local DUST = Color3.fromRGB(205, 196, 180) -- art: road dust

local mods: { [string]: any } = {}
local function mod(name: string): any
	if mods[name] == nil then
		local ok, m = pcall(function()
			return require((script.Parent :: any):WaitForChild(name)) :: any
		end)
		mods[name] = if ok then m else false
	end
	return mods[name]
end
local function rides(): any
	if mods.Rides == nil then
		local ok, m = pcall(function()
			return require((game:GetService("ReplicatedStorage") :: any).LifeSim.Hunter.Rides) :: any
		end)
		mods.Rides = if ok then m else false
	end
	return mods.Rides
end
function Saddle.use(name: string, m: any) -- (tests)
	mods[name] = m
end

local function rootOf(ch: any): BasePart?
	return ch and ch:FindFirstChild("HumanoidRootPart")
end
-- whose beast carries this one: their own, or the friend's they sit behind
local function carrier(ch: any): any
	if not ch then
		return nil
	end
	local id = ch:GetAttribute("Behind")
	if id == nil then
		return ch
	end
	local p = Players:GetPlayerByUserId(id)
	return p and p.Character
end
Saddle.carrier = carrier

-- ── the wind of a gallop ─────────────────────────────────────────────────────
local wind = { due = 0, on = false }
Saddle.EVERY = 0.055 -- seconds between two strokes
function Saddle.wind(dt: number, ch: any): boolean
	local by = carrier(ch)
	local root = rootOf(ch)
	local out = by ~= nil and root ~= nil and by:GetAttribute("Gallop") == true and (by:GetAttribute("Mounted") ~= nil)
	if not out then
		wind.on = false
		return false
	end
	local Fx = mod("CombatFx")
	local v = (root :: BasePart).AssemblyLinearVelocity
	v = V(v.X, 0, v.Z)
	if not Fx or v.Magnitude < 30 then
		return false
	end
	local dir = v.Unit
	local side = V(-dir.Z, 0, dir.X)
	local at = (root :: BasePart).Position
	if not wind.on then
		wind.on, wind.due = true, 0
		-- (it stretches out: one gust, off both flanks)
		for _, s in { -1, 1 } do
			Fx.streak(at + side * s * 2.6 + dir * 5, at + side * s * 5.5 - dir * 11 + V(0, 1.4, 0), WIND, 0.5, 0.34)
		end
		Fx.dust(at - V(0, 3, 0), 1.3, 8, DUST)
		local Sfx = mod("WorldSfx")
		if Sfx then
			pcall(Sfx.play, "wind.burst", at, { volume = 0.4, pitch = 0.85 })
		end
	end
	wind.due -= dt
	if wind.due <= 0 then
		local calm = Fx.tier and Fx.tier() == "low"
		wind.due = Saddle.EVERY * (if calm then 2.4 else 1)
		local s = if math.random() < 0.5 then -1 else 1
		local far, high = 3.5 + math.random() * 6, -1.5 + math.random() * 6.5
		local from = at + side * s * far + dir * (14 + math.random() * 10) + V(0, high, 0)
		Fx.streak(from, from - dir * (9 + math.random() * 7), WIND, 0.12 + math.random() * 0.1, 0.2)
	end
	return true
end

-- ── the charge ───────────────────────────────────────────────────────────────
function Saddle.charge(d: any)
	local Fx = mod("CombatFx")
	local at, dir = d.at, d.dir
	if not Fx or typeof(at) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.1 then
		return
	end
	local Rides = rides()
	local long = if Rides then Rides.CHARGE.long else 20
	local cam = Workspace.CurrentCamera
	if cam and (cam.CFrame.Position - at).Magnitude > 180 then
		return
	end
	local side = V(-dir.Z, 0, dir.X)
	local low = at - V(0, 3, 0)
	local me = Players.LocalPlayer
	local mine = me ~= nil and me.UserId == d.player
	local Sfx = mod("WorldSfx")
	if Sfx then
		pcall(Sfx.play, "beast.growl", at, { volume = 0.7, pitch = 0.85, far = 110 })
		pcall(Sfx.play, "wind.burst", at, { volume = 0.6, pitch = 0.75 })
	end
	-- (the air it pushes before it, then the ground behind it, one hoof-fall after another)
	Fx.groundRing(low, WIND, 7, { dur = 0.3 })
	for i, s in { -1, 1 } do
		Fx.streak(low + side * s * 1.4 + V(0, 1.2, 0), low + side * s * (4.6 + i * 0.4) + dir * (long * 0.9) + V(0, 2, 0), WIND, 0.55, 0.3)
	end
	for i = 0, 4 do
		local p = low + dir * (long * i / 4)
		Fx.later(i * 0.055, function()
			Fx.dust(p, 1.5, 7, DUST)
			Fx.debris(p + side * (if i % 2 == 0 then 1.8 else -1.8), 3, DUST, 7, 0.7)
		end)
	end
	if (d.n or 0) > 0 then
		-- (it met somebody)
		local hit = at + dir * math.min(long * 0.5, 9)
		Fx.later(0.07, function()
			Fx.impact(hit, { element = "physical", weight = 2, me = mine })
			Fx.groundRing(low + dir * 8, WIND, 13, { dur = 0.4 })
			if Sfx then
				pcall(Sfx.play, "ab.hit.heavy", hit, { volume = 0.8, pitch = 0.8 })
			end
		end)
		if mine then
			Fx.hitstop(0.07)
			Fx.shake(0.55)
			Fx.punch(5)
		else
			Fx.shakeAt(hit, 0.4, 60)
		end
	elseif mine then
		Fx.shake(0.25)
		Fx.punch(3)
	end
end

-- ── a friend behind ──────────────────────────────────────────────────────────
function Saddle.canJoin(me: any, ch: any): boolean
	local Rides = rides()
	local a, b = rootOf(me), rootOf(ch)
	if not (Rides and a and b) or me == ch then
		return false
	end
	local hum = me:FindFirstChildOfClass("Humanoid")
	return Rides.canCarry(Rides.BEASTS[ch:GetAttribute("Mounted") or ""]) and ch:GetAttribute("Carries") == nil
		and me:GetAttribute("Behind") == nil and me:GetAttribute("Mounted") == nil and me:GetAttribute("Dungeon") == nil
		and me:GetAttribute("Downed") == nil and hum ~= nil and hum.Health > 0
		and (a.Position - b.Position).Magnitude < Rides.BEHIND.near
end

local prompt: any = nil
local function drop()
	if prompt then
		pcall(prompt.pp.Destroy, prompt.pp)
		prompt = nil
	end
end
local function offer(o: any, ch: any, name: string, id: number)
	if prompt and prompt.ch == ch and prompt.pp.Parent then
		return
	end
	drop()
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "RideAlong"
	pp.ActionText = "Ride along"
	pp.ObjectText = name
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = 16
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.UIOffset = Vector2.new(0, 40)
	pp.Parent = rootOf(ch)
	pp.Triggered:Connect(function()
		drop()
		local ok, res = pcall(o.call, "hwBehind", { with = id })
		if ok and type(res) == "table" then
			if res.ok then
				o.toast("You ride with " .. name .. ". Jump to get off.")
			elseif res.error then
				o.toast(res.error)
			end
		end
	end)
	prompt = { pp = pp, ch = ch }
end
function Saddle.look(o: any, me: any): any
	if not me or not rootOf(me) then
		drop()
		return nil
	end
	local best: any = nil
	for _, f in o.list() do
		local p = Players:GetPlayerByUserId(f.id)
		local ch = p and p.Character
		if ch and Saddle.canJoin(me, ch) then
			local far = ((rootOf(ch) :: BasePart).Position - (rootOf(me) :: BasePart).Position).Magnitude
			if not best or far < best.far then
				best = { ch = ch, far = far, name = f.name or p.DisplayName, id = f.id }
			end
		end
	end
	if best then
		offer(o, best.ch, best.name, best.id)
	else
		drop()
	end
	return prompt
end

-- (first time out: what a strike does from up here)
local told = false
local function tell()
	if told then
		return
	end
	told = true
	local N = mod("Notices")
	if N and N.fight then
		pcall(N.fight, { title = "Long gallop", sub = "Strike to ride them down", hold = 3 })
	end
end

function Saddle.start(o: any)
	if Saddle.started then
		return
	end
	Saddle.started = true
	local player = Players.LocalPlayer
	o.event.OnClientEvent:Connect(function(d)
		if type(d) == "table" and d.fx == "rideCharge" then
			local ok, why = pcall(Saddle.charge, d)
			if not ok and not Saddle.said then
				Saddle.said = true
				warn("[BitLeveling] a charge could not be shown: " .. tostring(why))
			end
		end
	end)
	local due = 0
	RunService.RenderStepped:Connect(function(dt)
		local ch = player.Character
		if Saddle.wind(dt, ch) and ch:GetAttribute("Behind") == nil then
			tell()
		end
		due -= dt
		if due <= 0 then
			due = 0.3
			pcall(Saddle.look, o, ch)
		end
	end)
	-- off again: a jump (the key, a controller's or the phone's own button)
	local asked = 0
	UserInputService.JumpRequest:Connect(function()
		local ch = player.Character
		if ch and ch:GetAttribute("Behind") ~= nil and os.clock() - asked > 0.5 then
			asked = os.clock()
			task.spawn(function()
				pcall(o.call, "hwBehind", { off = true })
			end)
		end
	end)
end

return Saddle
