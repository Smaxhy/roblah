--[[
	THE GUILDS' HALLS (BitLeveling, server): every guild of Seoul has a door in the city, by the
	streets it looks after, and its own people inside.

		doors = GuildDoors.install(S, Map, world, enter)
			enter(player, def) -> error?      server/HunterLive/Residences takes them in
		S.guildHallPlaces                     { ["Ironvale hall"] = Vector3 }: for SHOW ME THE WAY
		GuildDoors.people(plan, level, def, look, hooks)   its people, standing in the hall they belong to:
			hooks.greet(player, member) -> what they say

	The six with towers have their door in front of the tower; the rest a post with their crest on it.
	Nothing here stops anybody walking: no part collides.
]]

local RS = game:GetService("ReplicatedStorage")
local Hunter = RS:WaitForChild("LifeSim"):WaitForChild("Hunter")
local GuildLogo = require(Hunter:WaitForChild("GuildLogo")) :: any

local GuildDoors = {}

local INK = Color3.fromRGB(38, 44, 56)
GuildDoors.TIER_LEVEL = { small = 1, mid = 2, major = 3, top = 4 }

local function hashOf(text: string): number
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + string.byte(text, i)) % 2147483647
	end
	return h
end

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance, material: any?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = material or Enum.Material.Metal
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function prompt(host: Instance, name: string, action: string, object: string, far: number): any
	local v = Instance.new("ProximityPrompt")
	v.Name, v.ActionText, v.ObjectText = name, action, object
	v.HoldDuration, v.MaxActivationDistance, v.RequiresLineOfSight = 0.2, far, false
	v.KeyboardKeyCode, v.GamepadKeyCode = Enum.KeyCode.J, Enum.KeyCode.DPadRight
	v.Parent = host
	return v
end

function GuildDoors.install(S: any, Map: any, world: Instance, enter: (any, any) -> string?): any
	local ok, Guilds = pcall(function()
		return require(RS:WaitForChild("LifeSim"):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds")) :: any
	end)
	if not ok then
		return nil
	end
	local People = Guilds.people
	local folder = Instance.new("Folder")
	folder.Name = "GuildDoors"
	local places, taken = {}, {}
	for _, def in Guilds.list do
		local turf = People.turf(def)
		local at: Vector3? = nil
		if turf == "guild" then
			for _, g in Map.GUILDS or {} do
				if g.id == def.id then
					local nice = string.gsub(string.lower(g.name), "(%a)(%a*)", function(a: string, b: string)
						return string.upper(a) .. b
					end)
					at = Map.landmarks and Map.landmarks["the " .. nice .. " tower"]
				end
			end
		elseif turf then
			local list = Map.waypointsIn(turf)
			for k = 0, #list - 1 do
				local i = (hashOf(def.id .. ":door") + k * 7) % #list + 1
				local spot = list[i]
				local free = true
				for _, t in taken do
					free = free and (t - spot).Magnitude > 30
				end
				if free then
					at = spot
					break
				end
			end
		end
		if at then
			table.insert(taken, at)
			local color = Color3.fromRGB(def.color[1], def.color[2], def.color[3])
			local base = CFrame.new(at.X, at.Y, at.Z)
			local m = Instance.new("Model")
			m.Name = "Door_" .. def.id
			local post = part("Post", Vector3.new(0.5, 9, 0.5), base * CFrame.new(0, 4.5, 0), INK, m)
			part("Arm", Vector3.new(3.4, 0.35, 0.35), base * CFrame.new(1.7, 8.6, 0), INK, m)
			part("Foot", Vector3.new(1.6, 0.4, 1.6), base * CFrame.new(0, 0.2, 0), INK, m)
			local cloth = part("Banner", Vector3.new(2.8, 4.4, 0.12), base * CFrame.new(1.9, 6.2, 0), color:Lerp(INK, 0.55), m, Enum.Material.Fabric)
			part("Hem", Vector3.new(2.8, 0.22, 0.16), base * CFrame.new(1.9, 4, 0), color, m, Enum.Material.Fabric)
			pcall(function()
				GuildLogo.on(cloth, Enum.NormalId.Front, People.logo(def), 60)
				GuildLogo.on(cloth, Enum.NormalId.Back, People.logo(def), 60)
			end)
			m.PrimaryPart = post
			m.Parent = folder
			prompt(post, "GuildHallDoor", "Go in", def.short .. " hall", 10).Triggered:Connect(function(who: any)
				local err = enter(who, def)
				if err then
					S.pushTo(who, { toast = err })
				end
			end)
			places[def.short .. " hall"] = Vector3.new(at.X, at.Y + 1, at.Z)
		end
	end
	folder.Parent = world
	S.guildHallPlaces = places
	return { places = places, folder = folder }
end

-- where they stand: the one who leads on the step under the crest, the officers before it, the
-- others down both sides of the long table, turned to it
function GuildDoors.spots(level: number, n: number): { CFrame }
	local hd = 18 + level * 2
	local zn = if level >= 4 then -hd - 15 else -hd
	local out = { CFrame.new(3.6, 0.82, zn + (if level >= 4 then 6 else 5)) * CFrame.Angles(0, math.rad(180), 0) }
	local rows = math.max(1, math.ceil((n - 1) / 2))
	local z0, z1 = -hd + 6, hd - 9
	for i = 2, n do
		local side = if i % 2 == 0 then -1 else 1
		local k = (i - 2) // 2
		local z = z0 + (z1 - z0) * (k + 0.5) / rows + side * 1.1
		out[i] = CFrame.new(side * 8.2, 0, z) * CFrame.Angles(0, math.rad(side * 90 + (if i % 3 == 0 then 24 else -10)), 0)
	end
	return out
end

function GuildDoors.people(plan: any, level: number, def: any, list: { any }, look: (any, any) -> any, hooks: any)
	local R6Rig = require(Hunter:WaitForChild("R6Rig")) :: any
	local spots = GuildDoors.spots(level, #list)
	for i, m in list do
		pcall(function()
			local rig = R6Rig.build(look(def, m), { name = m.name, npc = true, weapon = false })
			rig.Name = m.name
			R6Rig.pose(rig, CFrame.new(plan.at) * spots[i] * CFrame.new(0, 3, 0))
			for _, p in rig:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				end
			end
			local root = rig:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = true
			end
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayName = m.name
			end
			rig:SetAttribute("Guild", def.id)
			rig:SetAttribute("Class", m.class)
			rig.Parent = plan.model
			if root then
				prompt(root, "GuildTalk", "Talk", m.name, 7).Triggered:Connect(function(who: any)
					local said = hooks.greet(who, m)
					if not said then
						return
					end
					for _, v in root:GetChildren() do
						if v.Name == "Said" then
							v:Destroy()
						end
					end
					local gui = Instance.new("BillboardGui")
					gui.Name, gui.Size, gui.StudsOffset, gui.MaxDistance = "Said", UDim2.fromOffset(230, 62), Vector3.new(0, 4.2, 0), 60
					local text = Instance.new("TextLabel")
					text.Size, text.TextWrapped, text.TextSize, text.Font = UDim2.fromScale(1, 1), true, 14, Enum.Font.GothamMedium
					text.TextColor3, text.BackgroundColor3, text.BackgroundTransparency, text.Text = Color3.fromRGB(240, 240, 244), Color3.fromRGB(18, 20, 28), 0.12, said
					local round = Instance.new("UICorner")
					round.CornerRadius = UDim.new(0, 10)
					round.Parent = text
					local pad = Instance.new("UIPadding")
					pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
					pad.Parent = text
					text.Parent = gui
					gui.Parent = root
					game:GetService("Debris"):AddItem(gui, 6)
				end)
			end
		end)
	end
end

return GuildDoors
