--[[
	DUNGEON MOOD (BitLeveling, client): what the inside of a Gate feels like.

	The dungeons are built by the server out of plain parts and their own lamps. This tells which one
	you are in, and gives it its air, on this client only:

	  the light    client/WorldLight puts on the mood of its theme (Hunter/WorldMoods: shadows in the
	               place's own colour and never black, the haze a long hall fades into, the grade);
	               its lamps are trimmed to pools of light, its shiny glass walls become stone
	  the air      slow motes of light drifting round the camera, and a low mist on the floor
	  the lamps    only the nearest few are on, and the boss's and the way out's (client/Lamps)

	It turns on when your character is inside a dungeon and off again when you leave.

		DungeonMood.start()            -- once, on the client
		DungeonMood.force(model?)      -- (tests) treat this dungeon as the one you're in
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DungeonMood = {}

DungeonMood.LAMP = 0.66 -- (how much of a lamp's brightness is kept: Hunter/WorldMoods' lamp)
DungeonMood.MOST = 3.2 -- (the brightest a lamp may burn: its lampMost)
DungeonMood.RANGE = 54 -- (the widest pool of light: its lampRange)

local WorldLight: any = nil
pcall(function()
	WorldLight = require(script.Parent:WaitForChild("WorldLight", 5) :: ModuleScript)
end)

local Lamps: any = nil
pcall(function()
	Lamps = require(script.Parent:WaitForChild("Lamps", 5) :: ModuleScript)
end)

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- dim a lamp, and turn a great glass wall to dark stone (once each)
local function treat(d: Instance, lamp: number?)
	if d:IsA("Light") then
		if d:GetAttribute("KeyLight") then
			return -- (the light on a boss: as it was set)
		end
		if d:GetAttribute("MoodB") == nil then
			d:SetAttribute("MoodB", d.Brightness)
			-- (never a glare: a big hall's lamps were built very bright to reach its floor, and the
			-- ambient light does that now)
			d.Brightness = math.min(d.Brightness * (lamp or DungeonMood.LAMP), DungeonMood.MOST)
			if d:IsA("PointLight") or d:IsA("SpotLight") then
				d.Range = math.min(d.Range * 0.95, DungeonMood.RANGE)
			end
		end
	elseif d:IsA("BasePart") and d.Material == Enum.Material.Glass and d.Transparency < 0.05 and d.Size.Magnitude > 40 then
		d.Material = Enum.Material.Slate
		d.Color = Color3.new(d.Color.R * 0.78, d.Color.G * 0.78, d.Color.B * 0.8)
	elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Size.Magnitude > 8 and not d:GetAttribute("MoodN") then
		-- (a big glowing crystal or beam: deep colour, not a white blaze)
		d:SetAttribute("MoodN", true)
		local h, s, v = d.Color:ToHSV()
		d.Color = Color3.fromHSV(h, math.min(1, s * 1.5 + 0.2), v * 0.5)
	end
end

-- Only cull lamps created by the map builder. Never touch a spell's own light.
local lamps=setmetatable({},{__mode="k"})
local function budget(model, at)
	if lamps[model] and Lamps then
		Lamps.pick(lamps[model], at)
	end
end
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watch(model: Instance)
	if watched[model] then
		return
	end
	watched[model] = true
    local list=setmetatable({},{__mode="k"})
    lamps[model]=list
    local lamp=nil
    pcall(function()
        lamp=require(game:GetService("ReplicatedStorage").LifeSim.Hunter.WorldMoods).dungeon(model:GetAttribute("Theme"),model:GetAttribute("RoomTint")).lamp
    end)
    local function register(d)
        treat(d,lamp)
        if Lamps and (d:IsA("PointLight") or d:IsA("SpotLight")) and d:GetAttribute("DungeonLamp") and d.Parent and d.Parent:IsA("BasePart") then
            Lamps.add(list,d,d.Parent)
        end
    end
	model.DescendantAdded:Connect(function(d)
        if d:IsA("Light") or d:IsA("BasePart") then register(d) end
    end)
    task.defer(function()
        for i,d in model:GetDescendants() do
            if i%128==0 then
                task.wait()
                if not model.Parent then return end
            end
            register(d)
        end
    end)
end

-- the dungeon's own colour: its lamps', averaged
local function accentOf(model: Instance): Color3
	local direct=model:GetAttribute("RoomTint")
    if typeof(direct)=="Color3" then return direct end
    local r, g, b, n = 0, 0, 0, 0
	for _, d in model:GetDescendants() do
		if d:IsA("Light") then
			r += d.Color.R
			g += d.Color.G
			b += d.Color.B
			n += 1
			if n >= 40 then
				break
			end
		end
	end
	if n == 0 then
		return Color3.fromRGB(120, 150, 255)
	end
	local c = Color3.new(r / n, g / n, b / n)
	-- (keep its hue, give it some strength: averaged lamps come out pale)
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, math.clamp(s * 1.6 + 0.15, 0.25, 0.8), math.clamp(v, 0.6, 1))
end

local forced: Instance? = nil
local active: Instance? = nil
local made: { Instance } = {}
local accent = Color3.fromRGB(120, 150, 255)
local air: BasePart? = nil
local mist: BasePart? = nil

local function emitter(parent: Instance, props: any): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local roomTheme: string? = nil -- (roomLight, below)
local function enter(model: Instance)
	active = model
	roomTheme = model:GetAttribute("Theme")
	watch(model)
	accent = accentOf(model)
	if WorldLight then
		-- (the raid on Saltwind's terraces is out under the sky)
		local theme = if model.Name == "SaltwindCaldera" then "coast" else model:GetAttribute("Theme")
		local hollow = false
		for _, room in model:GetChildren() do
			hollow = hollow or room:GetAttribute("Hollow") == true
		end
		local kind = if model:GetAttribute("Red") == true then "red" elseif hollow then "double" else nil
		WorldLight.enter(theme, accent, kind, tonumber(model:GetAttribute("Rank")))
	end
	-- the air: motes of light round the camera
	local a = Instance.new("Part")
	a.Name = "DungeonAirMotes"
	a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch = true, false, false, false
	a.Transparency = 1
	a.Size = Vector3.new(70, 26, 70)
	a.Parent = Workspace.CurrentCamera
	emitter(a, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Rate = 16, Lifetime = NumberRange.new(5, 9), Speed = NumberRange.new(0.3, 1.1), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.26), NumberSequenceKeypoint.new(1, 0.08) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(0.8, 0.5), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(accent:Lerp(WHITE, 0.45)), LightEmission = 0.8, LightInfluence = 0,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), Acceleration = Vector3.new(0, 0.12, 0), Drag = 0.4,
	})
	air = a
	table.insert(made, a)
	-- the mist: low on the floor, drifting
	local m = Instance.new("Part")
	m.Name = "DungeonMist"
	m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch = true, false, false, false
	m.Transparency = 1
	m.Size = Vector3.new(110, 1, 110)
	m.Parent = Workspace.CurrentCamera
	emitter(m, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Rate = 7, Lifetime = NumberRange.new(9, 14), Speed = NumberRange.new(0.4, 1.4), SpreadAngle = Vector2.new(88, 88),
		EmissionDirection = Enum.NormalId.Front,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 9), NumberSequenceKeypoint.new(1, 20) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.9), NumberSequenceKeypoint.new(0.75, 0.92), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(accent:Lerp(BLACK, 0.35)), LightEmission = 0.15, LightInfluence = 0.3,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6), ZOffset = -2,
	})
	mist = m
	table.insert(made, m)
	print(string.format("[BitLeveling] mood: inside %s (its light is %d, %d, %d)", model.Name, accent.R * 255, accent.G * 255, accent.B * 255))
end

local art: any
local function leave()
	if art then art.clear() end
    if active then
        if Lamps and lamps[active] then Lamps.restore(lamps[active]) end
    end
    active = nil
	for _, i in made do
		i:Destroy()
	end
	table.clear(made)
	air, mist = nil, nil
	floorOf.model, floorOf.params, floorOf.eye = nil, nil, nil
	if WorldLight then
		WorldLight.leave()
	end
	print("[BitLeveling] mood: out of the dungeon")
end

-- (a Gate of two places: each hall says whose it is, and the light changes with the one you stand in)
local function roomLight()
	local model = active
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	if not model or not ch or not WorldLight then
		return
	end
	local at = ch:GetPivot().Position
	for _, room in model:GetChildren() do
		local theme = room:GetAttribute("Theme")
		local c, size = room:GetAttribute("ArtCenter"), room:GetAttribute("ArtSize")
		if type(theme) == "string" and typeof(c) == "Vector3" and typeof(size) == "Vector3" then
			local off = at - c
			if math.abs(off.X) <= size.X / 2 and math.abs(off.Z) <= size.Z / 2 and off.Y > -8 and off.Y < size.Y + 8 then
				if theme ~= roomTheme then
					roomTheme = theme
					WorldLight.enter(theme, accent, if model:GetAttribute("Red") == true then "red" else nil, tonumber(model:GetAttribute("Rank")))
				end
				return
			end
		end
	end
end

local function dungeonNow(): Instance?
	if forced then
		return if forced.Parent then forced else nil
	end
	local cam = Workspace.CurrentCamera
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local inside = ch ~= nil and ch.Parent ~= nil and ((ch:GetAttribute("Dungeon") ~= nil and ch:GetAttribute("Dungeon") ~= false) or (cam ~= nil and cam.CFrame.Position.Y < -800 and ch:GetPivot().Position.Y < -800))
	if not inside or not cam then
		return nil
	end
	local folder = Workspace:FindFirstChild("Dungeons")
	local best, bestD = nil, math.huge
    local location=ch:GetPivot().Position
    -- Reuse the stream watcher instead of polling every dungeon's descendants.
    for m in watched do
		if m.Parent ~= nil and folder and m:IsDescendantOf(folder) then
			local ok, at = pcall(function()
				return m:GetPivot().Position
			end)
			local d = if ok then (at-location).Magnitude else math.huge
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	-- (only a dungeon you are really standing in: never the city, the menus or a cutscene)
	if bestD > 1450 then
		return nil
	end
	return best
end

-- the motes and the mist go with the camera (the floor under it is looked for five times a second, and neither is
-- moved for less than a hand's width: they are clouds seventy studs wide)
local floorOf = { at = -1, y = nil :: number?, params = nil :: any, model = nil :: any, eye = nil :: Vector3? }
local function hold()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local eye = cam.CFrame.Position
	local now = os.clock()
	local looks = floorOf.model ~= active or now - floorOf.at > 0.2 or now < floorOf.at
	if floorOf.eye and not looks and (floorOf.eye - eye).Magnitude < 0.4 then
		return
	end
	floorOf.eye = eye
	if air then
		air.CFrame = CFrame.new(eye + Vector3.new(0, 4, 0))
	end
	if mist then
		-- (on the floor under the camera)
		if floorOf.model ~= active then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { active :: Instance }
			floorOf.model, floorOf.params = active, params
		end
		if looks then
			local hit = Workspace:Raycast(eye, Vector3.new(0, -80, 0), floorOf.params)
			floorOf.at, floorOf.y = now, if hit then hit.Position.Y + 1.2 else nil
		end
		local y = floorOf.y or eye.Y - 8
		mist.CFrame = CFrame.new(eye.X, y, eye.Z) * CFrame.Angles(math.rad(-90), 0, 0)
	end
end

function DungeonMood.force(model: Instance?)
	forced = model
end

function DungeonMood.start()
	if DungeonMood.started then
		return
	end
	DungeonMood.started = true
	-- (every dungeon this client sees has its lamps dimmed as it streams in)
	local function folderWatch(folder: Instance)
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("Theme") ~= nil then
				watch(m)
			end
		end
		folder.ChildAdded:Connect(function(m)
			if m:IsA("Model") then
				task.defer(function()
					if m:GetAttribute("Theme") ~= nil then
						watch(m)
					end
				end)
			end
		end)
	end
	local folder = Workspace:FindFirstChild("Dungeons")
	if folder then
		folderWatch(folder)
	else
		Workspace.ChildAdded:Connect(function(c)
			if c.Name == "Dungeons" then
				folderWatch(c)
			end
		end)
	end
	local since = 0
	RunService.RenderStepped:Connect(function(dt)
		since += dt
		if since > (if active then .24 else .08) then
			since = 0
			local now = dungeonNow()
			if now ~= active then
				if active then
					leave()
				end
				if now then
					enter(now)
                    hold()
				end
			end
			if now and WorldLight and WorldLight.bossRoom then
				-- (its boss's room: DungeonLandmarks puts the unseen part BossStage in it)
				local ch = Players.LocalPlayer and Players.LocalPlayer.Character
				local at = ch and ch:GetPivot().Position
				local on = false
				for _, room in now:GetChildren() do
					local c, s = room:GetAttribute("ArtCenter"), room:GetAttribute("ArtSize")
					if at and typeof(c) == "Vector3" and typeof(s) == "Vector3" and math.abs(at.X - c.X) < s.X / 2 and math.abs(at.Z - c.Z) < s.Z / 2 and room:FindFirstChild("BossStage") then
						on = true
						break
					end
				end
				WorldLight.bossRoom(on)
				roomLight()
			end
			if now and Workspace.CurrentCamera then budget(now,Workspace.CurrentCamera.CFrame.Position) end
            if now and art ~= false then
				local ok, err = pcall(function()
					art = art or require(script.Parent.ChamberArt)
					art.step(now)
				end)
				if not ok then
					if art then art.clear() end
					art = false
					warn("[ChamberArt] " .. tostring(err))
				end
			end
		end
		if active then
			hold()
		end
	end)
end

return DungeonMood
