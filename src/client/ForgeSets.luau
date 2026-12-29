--[[
	THE FORGES YOU WALK UP TO, drawn by the client that is near one. The server puts down an anvil, its
	prompt and what a body bumps into (Hunter/ForgePlace.solid, tag "ForgeSpot"); this draws the hearth,
	the trough, the weapons on their hooks and the roof over it, and Bex Arroway at the market's:

		near     the whole forge. Its coals breathe, the smith works, and you hear her
		farther  the far version (under 200 triangles)
		past it  nothing

	How near is by the player's own graphics level (attribute "Graphics"). Nothing here can be bumped
	into, and nothing needed for play is here: the anvil and its prompt are the server's.

		ForgeSets.start()
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")

local ForgeSets = {}

-- { whole forge within, far version within, the smith within }
ForgeSets.RANGE = { low = { 60, 170, 45 }, medium = { 90, 260, 70 }, high = { 130, 420, 100 } }

local ForgePlace: any = nil
local spots: { [BasePart]: any } = {}

local function sound(at: Vector3, volume: number)
	pcall(function()
		local W = require(script.Parent:WaitForChild("WorldSfx", 5)) :: any
		W.play("metal.clang", at, { volume = volume, pitch = 0.96 + math.random() * 0.08 })
	end)
end

local SHOULDER = CFrame.new(1.5, 3.5, 0)
local function smithAt(s: any)
	s.asked = true
	task.spawn(function()
		local ok, rig = pcall(function()
			local RigView = require(script.Parent:WaitForChild("UI"):WaitForChild("RigView")) :: any
			return (RigView.model({ r6 = ForgePlace.SMITH.look, age = 30 }, { portrait = true }))
		end)
		if not ok or not rig then
			return
		end
		if s.set == nil or s.kind ~= "near" then
			rig:Destroy()
			s.asked = false
			return
		end
		ForgePlace.hammer(rig)
		local rows = {}
		for _, d in rig:GetDescendants() do
			if d:IsA("WeldConstraint") then
				d.Enabled = false
			end
		end
		for _, d in rig:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				local p = d.CFrame.Position
				local arm = (p.X > 1.02 and p.Y > 1.2) or string.sub(d.Name, 1, 6) == "Hammer"
				if arm then
					table.insert(rows, { d, d.CFrame })
				end
				d.CFrame = s.set.smith * d.CFrame
			end
		end
		rig.Name = "Smith"
		rig.Parent = s.set.model
		s.arm = rows
	end)
end

-- her arm: three strikes, then a while of looking at it (0 rest, up, down)
local REST, UP, DOWN = math.rad(28), math.rad(140), math.rad(60)
local function armAngle(t: number): (number, number)
	local k = t % 9
	if k > 3 then
		return REST, 0
	end
	local beat = math.floor(k)
	local f = k - beat
	if f < 0.5 then
		return DOWN + (UP - DOWN) * math.sin(f / 0.5 * math.pi / 2), 0
	elseif f < 0.62 then
		return UP + (DOWN - UP) * (f - 0.5) / 0.12, 0
	end
	return if beat == 2 then DOWN + (REST - DOWN) * (f - 0.62) / 0.38 else DOWN, beat + 1
end

local function clear(s: any)
	if s.set then
		s.set.model:Destroy()
	end
	s.set, s.kind, s.arm, s.asked, s.angle = nil, nil, nil, false, nil
end

local function draw(part: BasePart, s: any, kind: string?)
	if s.kind == kind then
		return
	end
	clear(s)
	if not kind then
		return
	end
	local spot = part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)
	s.set = ForgePlace.stall(workspace, spot, part:GetAttribute("ForgeTier") or 1, { room = part:GetAttribute("ForgeRoom") == true, far = kind == "far", sign = "FORGE" })
	-- (what this client built itself is dressed as such: client/KitDresser)
	s.set.model:SetAttribute("ClientScene", true)
	s.kind = kind
	if s.set.hooks then
		-- (real weapons on its hooks: the same ones every time you come by)
		pcall(function()
			local Racks = require(script.Parent:WaitForChild("WeaponRacks")) :: any
			local W = Racks.stand()
			local at = spot.Position
			local ids = W.pick(#s.set.hooks, { set = "wall", grade = s.set.tier + 2, seed = math.floor(math.abs(at.X * 3 + at.Z)) })
			Racks.fill(s.set.model, s.set.hooks, ids, { room = s.set.drop })
		end)
	end
end

-- one look at where everything is (four times a second), then the small motions of the near ones
local function look(eye: Vector3)
	local level = Players.LocalPlayer and Players.LocalPlayer:GetAttribute("Graphics")
	local range = ForgeSets.RANGE[level] or ForgeSets.RANGE.medium
	for part, s in spots do
		if not part.Parent then
			clear(s)
			spots[part] = nil
			continue
		end
		local d = (part.Position - eye).Magnitude
		s.d = d
		-- (it lets go a little farther out than it takes hold: no flicker at the line)
		local slack = if s.kind == "near" then 12 else 0
		draw(part, s, if d <= range[1] + slack then "near" elseif d <= range[2] + (if s.kind then 12 else 0) then "far" else nil)
		if s.kind == "near" and part:GetAttribute("ForgeSmith") and d <= range[3] and not s.asked then
			smithAt(s)
		end
	end
end

local function move(now: number)
	for part, s in spots do
		if s.kind ~= "near" or (s.d or 999) > 100 then
			continue
		end
		for i, coal in s.set.coals do
			local k = 0.5 + 0.5 * math.sin(now * (2.1 + i * 0.37) + i * 1.7)
			coal.Color = ForgePlace.EMBER[1]:Lerp(ForgePlace.EMBER[3], 0.15 + k * 0.5)
		end
		if s.arm then
			local angle, beat = armAngle(now)
			if s.angle ~= angle then
				s.angle = angle
				local arm = s.set.smith * SHOULDER * CFrame.Angles(angle, 0, 0) * SHOULDER:Inverse()
				for _, r in s.arm do
					r[1].CFrame = arm * r[2]
				end
			end
			if beat ~= s.beat then
				s.beat = beat
				if beat > 0 and s.d < 70 then
					sound(part.Position + Vector3.new(0, 2, 0), 0.5)
				end
			end
		end
	end
end

function ForgeSets.start()
	local ok = pcall(function()
		ForgePlace = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("ForgePlace")) :: any
	end)
	if not ok then
		return
	end
	local function add(part: Instance)
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) and not spots[part] then
			spots[part] = {}
		end
	end
	for _, p in Tags:GetTagged("ForgeSpot") do
		add(p)
	end
	Tags:GetInstanceAddedSignal("ForgeSpot"):Connect(add)
	local slow, quick = 1, 0
	RunService.Heartbeat:Connect(function(dt: number)
		slow += dt
		quick += dt
		if slow >= 0.25 then
			slow = 0
			local cam = workspace.CurrentCamera
			if cam then
				look(cam.CFrame.Position)
			end
		end
		if quick >= 1 / 24 then
			quick = 0
			move(os.clock())
		end
	end)
end

ForgeSets.spots, ForgeSets.look, ForgeSets.move = spots, look, move
return ForgeSets
