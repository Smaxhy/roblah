--[[
	THE ISLAND ARCS, AS A HUNTER IN THE CITY SEES THEM COMING (BitLeveling, client).
	The server publishes the arc's clock on ReplicatedStorage.BitLevelingCity (IslandArc,
	IslandPhase, IslandT0, UTC seconds: server/HunterLive/IslandArcs); this draws from it:
	  the countdown   a slim card at the head of the events column in the last half hour, and
	                  "boats are leaving" while they take crews and you aren't ashore
	  the patrol      the two patrol boats at the ferry harbour cast off and go down the river
	  the ash         (Jeju) falling ash round the camera while it falls, thin on Low graphics
	Nothing here decides anything: the boats, the island and the ash's harm are the server's.

		ArcCalendar.start()           once
		ArcCalendar.ash(d)            { state = "warn" | "fall" | "clear", left? }
		ArcCalendar.words(attrs, now) -> text?, color?     (pure: tests)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local ArcCalendar = {}

local Data: any = nil
local function data(): any
	if not Data then
		Data = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandArcs"))
	end
	return Data
end

local function clock(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

ArcCalendar.SHOW = 600
function ArcCalendar.decline()
	local folder = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	ArcCalendar.no = folder and folder:GetAttribute("IslandT0") or nil
end

function ArcCalendar.words(a: any, now: number): (string?, Color3?)
	local def = a.arc and data().ARC[a.arc]
	if not def then
		return nil, nil
	end
	local color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
	-- (on the screen only for the last minutes before the boats and the first ones after, and never
	-- again for an arc somebody said no to; the boards in the city have it all along)
	if a.t0 and ArcCalendar.no == a.t0 then
		return nil, nil
	elseif a.phase == "raise" or a.phase == "late" then
		local left = (a.t0 or now) - now
		if left <= 0 then
			return def.name .. "\nThe boats are about to board", color
		end
		return string.format("%s\nRelief boats board in %s", def.name, clock(left)), color
	elseif a.phase == "open" and not a.ashore and now - (a.t0 or now) < ArcCalendar.SHOW then
		return def.name .. "\nBoats are leaving: Taxi, or the Ferry Harbour", color
	end
	return nil, nil
end

-- ── the ash ──
local ashPart: BasePart? = nil
local ashOn = false
local function ashGo(on: boolean)
	ashOn = on
	if not on then
		if ashPart then
			for _, e in ashPart:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
				end
			end
			local p = ashPart
			ashPart = nil
			task.delay(6, function()
				p:Destroy()
			end)
		end
		return
	end
	if ashPart then
		return
	end
	local level = "high"
	pcall(function()
		level = (require(script.Parent:FindFirstChild("Graphics") :: any) :: any).applied or level
	end)
	local p = Instance.new("Part")
	p.Name = "AshCloud"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Transparency = true, false, false, false, 1
	p.Size = Vector3.new(90, 1, 90)
	local function emit(texture: string, color: Color3, size: number, rate: number, light: number, speed: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture = texture
		e.Color = ColorSequence.new(color)
		e.Size = NumberSequence.new(size)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) })
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Speed, e.Lifetime = NumberRange.new(speed * 0.7, speed), NumberRange.new(3, 4.5)
		e.SpreadAngle = Vector2.new(24, 24)
		e.Rate = rate * (if level == "low" then 0.3 elseif level == "medium" then 0.65 else 1)
		e.LightEmission, e.LightInfluence = light, 1 - light
		e.RotSpeed = NumberRange.new(-60, 60)
		e.Parent = p
	end
	emit("rbxasset://textures/particles/smoke_main.dds", Color3.fromRGB(150, 140, 138), 0.7, 90, 0, 12)
	emit("rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 150, 80), 0.28, 26, 0.8, 9)
	p.Parent = Workspace.CurrentCamera or Workspace
	ashPart = p
end
function ArcCalendar.ash(d: any)
	if type(d) == "table" then
		ashGo(d.state == "fall")
	end
end

function ArcCalendar.start()
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("BitLevelingCity", 120)
		if not folder then
			return
		end
		pcall(function()
			data().light(require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldMoods")))
		end)
		local LiveEvents = require(script.Parent:WaitForChild("LiveEvents")) :: any
		local acc, homes = 0, {} :: { [Model]: CFrame }
		local sailing: { Model } = {}
		local look = 0
		RunService.Heartbeat:Connect(function(dt)
			local cam = Workspace.CurrentCamera
			if ashPart and cam then
				ashPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 24, 0))
			end
			-- the patrol boats: a slow turn away from the deck, then down the river
			for i = #sailing, 1, -1 do
				local m = sailing[i]
				local t0 = m.Parent and m:GetAttribute("LeavesAt")
				if type(t0) ~= "number" then
					table.remove(sailing, i)
				else
					local base = homes[m]
					local t = math.max(0, Workspace:GetServerTimeNow() - t0)
					local far = t * t * 0.34
					local way = m:GetAttribute("Course")
					m:PivotTo(base * CFrame.Angles(0, 0, 0.02 * math.sin(t * 1.3)) + (if typeof(way) == "Vector3" then way else Vector3.xAxis) * math.min(far, 900) + Vector3.new(0, 0.25 * math.sin(t * 1.7), 0))
				end
			end
			acc += dt
			if acc < 0.5 then
				return
			end
			acc = 0
			local now = Workspace:GetServerTimeNow()
			local ch = Players.LocalPlayer and Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local out = ch ~= nil and ch:GetAttribute("HunterLive") == true and not ch:GetAttribute("Dungeon")
			local pos = root and (root :: BasePart).Position
			local ashore = pos ~= nil and pos.X < -2750 and pos.Z > 1100
			if not ashore and ashOn then
				ashGo(false)
			end
			local text, color = nil, nil
			if out then
				local ok, a, b = pcall(ArcCalendar.words, { arc = folder:GetAttribute("IslandArc"), phase = folder:GetAttribute("IslandPhase"), t0 = folder:GetAttribute("IslandT0"), ashore = ashore }, now)
				if ok then
					text, color = a, b
				end
			end
			pcall(LiveEvents.countdown, text, color)
			look += 1
			if look % 4 == 0 and folder:GetAttribute("IslandPhase") == "raise" then
				local world = Workspace:FindFirstChild("BitLevelingLive")
				local harbour = world and world:FindFirstChild("FerryHarbour", true)
				local force = harbour and harbour:FindFirstChild("ReliefForce")
				for _, m in force and force:GetChildren() or {} do
					if m:IsA("Model") and m:GetAttribute("Boat") == "patrol" and m:GetAttribute("LeavesAt") and not homes[m] then
						homes[m] = m:GetPivot()
						table.insert(sailing, m)
					end
				end
			end
		end)
	end)
end

return ArcCalendar
