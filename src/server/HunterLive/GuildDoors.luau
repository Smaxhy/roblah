--[[
	THE GUILDS' HALLS (BitLeveling, server): every guild of Seoul has a door in the city, by the
	streets it looks after, and its own people inside.

		doors = GuildDoors.install(S, Map, world, enter)
			enter(player, def) -> error?      server/HunterLive/Residences takes them in
		S.guildHallPlaces                     { ["Ironvale hall"] = Vector3 }: for SHOW ME THE WAY
		doors.spots[guild id]                 where its door is (its people walk near it: GuildStreet)
		GuildDoors.people(plan, level, def, look, hooks)   its people, in the hall they belong to:
			hooks.greet(player, member, { n, again, guide }) -> what they say, "ask"?
			hooks.folder                      where they stand (LiveNPCs: client/StreetMotion moves them)
		Each has their own weapon. The master is on the step under the crest; one by the door knows
		which Gate the guild holds now; one trains; two walk the long sides; the rest stand at the table
		and turn to whoever talks to them.

	The six with towers have their door in front of the tower; the rest a post with their crest on it.
	Nothing here stops anybody walking: no part collides.
]]

local RS = game:GetService("ReplicatedStorage")
local Hunter = (_G.LifeSimTree or RS:WaitForChild("LifeSim")):WaitForChild("Hunter")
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
		return require((_G.LifeSimTree or RS:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("Guilds")) :: any
	end)
	if not ok then
		return nil
	end
	local People = Guilds.people
	local folder = Instance.new("Folder")
	folder.Name = "GuildDoors"
	local places, taken, spots = {}, {}, {}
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
			spots[def.id] = at
		end
	end
	folder.Parent = world
	S.guildHallPlaces = places
	return { places = places, folder = folder, spots = spots }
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

-- what they said, over their head for a few seconds
local function say(root: any, said: string)
	for _, v in root:GetChildren() do
		if v.Name == "Said" then
			v:Destroy()
		end
	end
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffset, gui.MaxDistance = "Said", UDim2.fromOffset(250, 66), Vector3.new(0, 4.2, 0), 60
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
	game:GetService("Debris"):AddItem(gui, 7)
end

-- who does what in there: { [index in the list] = "train" | "walk" | "post" }, the rest stand.
-- (the master never leaves the step; whoever trains is somebody who fights up close)
function GuildDoors.jobs(list: { any }): { [number]: string }
	local jobs: { [number]: string } = {}
	local function give(job: string, wanted: (any) -> boolean)
		for i = #list, 2, -1 do
			if not jobs[i] and wanted(list[i]) then
				jobs[i] = job
				return
			end
		end
	end
	give("post", function(m)
		return m.part == "officer"
	end)
	give("train", function(m)
		return m.class == "fighter" or m.class == "assassin" or m.class == "tanker"
	end)
	for _ = 1, if #list >= 8 then 2 else 1 do
		give("walk", function()
			return true
		end)
	end
	return jobs
end

function GuildDoors.people(plan: any, level: number, def: any, list: { any }, look: (any, any) -> any, hooks: any)
	local R6Rig = require(Hunter:WaitForChild("R6Rig")) :: any
	local spots = GuildDoors.spots(level, #list)
	local jobs = if plan.lanes then GuildDoors.jobs(list) else {}
	local bodies: { any } = {}
	local lane = 0
	for i, m in list do
		local ok, err = pcall(function()
			local job = jobs[i]
			local worn = look(def, m)
			local item = worn.weapon and worn.weapon ~= "none" and { base = worn.weapon, stars = math.clamp(math.ceil((m.rank or 1) / 2), 1, 3) } or false
			local rig = R6Rig.build(worn, { name = m.name, npc = true, weapon = item })
			rig.Name = m.name
			local home = CFrame.new(plan.at) * spots[i]
			local walk = nil
			if job == "train" then
				home = plan.train
			elseif job == "post" then
				home = plan.post
			elseif job == "walk" then
				lane += 1
				walk = plan.lanes[(lane - 1) % #plan.lanes + 1]
				home = walk[lane % #walk + 1]
			end
			R6Rig.pose(rig, home * CFrame.new(0, if walk then 3.2 else 3, 0))
			local root = rig:FindFirstChild("HumanoidRootPart")
			for _, p in rig:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanTouch, p.CanQuery = false, false
					if not walk then
						p.CanCollide = false
					end
				end
			end
			if root then
				root.Anchored = walk == nil
			end
			if walk then
				local Steady = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Steady")) :: any
				Steady.states(rig:FindFirstChildOfClass("Humanoid"))
				local box = Steady.body(rig)
				if box then
					box.CollisionGroup = Steady.PEOPLE
				end
			end
			local hum = rig:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayName = m.name
			end
			rig:SetAttribute("Guild", def.id)
			rig:SetAttribute("Class", m.class)
			rig:SetAttribute("StreetRig", true)
			rig.Parent = hooks.folder or plan.model
			local body = { m = m, rig = rig, root = root, hum = hum, home = home, walk = walk, at = lane, job = job, busy = 0 }
			table.insert(bodies, body)
			if root then
				if walk then
					pcall(function()
						root:SetNetworkOwner(nil)
						hum.WalkSpeed = 6
					end)
				end
				local told: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
				prompt(root, "GuildTalk", "Talk", m.name, 7).Triggered:Connect(function(who: any)
					local t = told[who] or { n = 0, till = 0 }
					told[who] = t
					t.n += 1
					local said, kind = hooks.greet(who, m, { n = t.n, again = os.clock() < t.till, guide = job == "post" })
					if not said then
						return
					end
					t.till = if kind == "ask" then os.clock() + 20 else 0
					say(root, said)
					-- (they turn to you, and somebody walking stops for it)
					local at = who.Character and who.Character:GetPivot().Position
					body.busy = os.clock() + 7
					pcall(function()
						if walk and hum then
							hum:MoveTo(root.Position)
						end
						if at and job ~= "train" then
							rig:PivotTo(CFrame.lookAt(root.Position, Vector3.new(at.X, root.Position.Y, at.Z)))
						end
					end)
				end)
			end
		end)
		if not ok then
			warn("[GuildDoors] " .. m.name .. ": " .. tostring(err))
		end
	end
	-- the room's own life: until the room is gone (it goes into the world after its people)
	local function beat()
		if not plan.model.Parent then
			for _, b in bodies do
				b.rig:Destroy()
			end
			return
		end
		GuildDoors.live(bodies, os.clock())
		task.delay(1, beat)
	end
	task.delay(1, beat)
	return bodies
end

-- once a second: a blow at the dummy now and then, the walkers' next few steps, everybody back to their
-- own spot after a talk
function GuildDoors.live(bodies: { any }, now: number)
	for _, b in bodies do
		local root = b.root
		if not root or not b.rig.Parent or now < b.busy then
			continue
		end
		if b.job == "train" then
			b.busy = now + 1.4 + math.random() * 1.8
			pcall(function()
				b.rig:SetAttribute("ActionPose", if math.random() < 0.2 then "ultimate" else "strike")
				b.rig:SetAttribute("ActionAt", workspace:GetServerTimeNow())
			end)
		elseif b.walk then
			local goal = b.walk[b.at % #b.walk + 1].Position
			local gap = Vector3.new(goal.X - root.Position.X, 0, goal.Z - root.Position.Z).Magnitude
			if gap > 40 or root.Position.Y < goal.Y - 4 then
				-- (shoved out of the room somehow: back on their beat)
				pcall(function()
					b.rig:PivotTo(CFrame.new(goal + Vector3.new(0, 3.2, 0)))
				end)
			elseif gap < 2 then
				-- (a look at what is there, then on)
				b.at += 1
				b.busy = now + 3 + math.random() * 5
				pcall(function()
					b.hum:MoveTo(root.Position)
				end)
			else
				pcall(function()
					b.hum:MoveTo(goal)
				end)
			end
		elseif (root.CFrame.Position - (b.home.Position + Vector3.new(0, 3, 0))).Magnitude < 1 then
			local want = b.home.LookVector
			if root.CFrame.LookVector:Dot(want) < 0.98 then
				pcall(function()
					b.rig:PivotTo(CFrame.new(root.CFrame.Position) * b.home.Rotation)
				end)
			end
		end
	end
end

return GuildDoors
