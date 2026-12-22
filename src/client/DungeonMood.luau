--[[
	DUNGEON MOOD (BitLeveling, client): what the inside of a Gate feels like.

	The dungeons are built by the server out of plain parts and their own lamps, but they were
	seen under the city's daytime lighting, with every lamp at full strength: pale, flat and
	washed out. This gives each one a mood of its own, on this client only:

	  the dark     the world's ambient light drops away; the dungeon's lamps are dimmed to pools
	               of light with darkness between them, and its shiny glass walls become stone
	  the colour   the dungeon's own light colour (read from its lamps) tints the air, the haze
	               and the grade: a crypt is cold blue, a lava tube ember red
	  the depth    a haze that thickens with distance, so a long hall fades into the dark
	  the air      slow motes of light drifting round the camera, and a low mist on the floor

	It turns on when your character is inside a dungeon and off again when you leave; the city's
	lighting is put back exactly as it was.

		DungeonMood.start()            -- once, on the client
		DungeonMood.force(model?)      -- (tests) treat this dungeon as the one you're in
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DungeonMood = {}

DungeonMood.LAMP = 0.64 -- (how much of a lamp's brightness is kept)
DungeonMood.RANGE = 48 -- (the widest pool of light)

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

-- dim a lamp, and turn a great glass wall to dark stone (once each)
local function treat(d: Instance)
	if d:IsA("Light") then
		if d:GetAttribute("MoodB") == nil then
			d:SetAttribute("MoodB", d.Brightness)
			d.Brightness *= DungeonMood.LAMP
			if d:IsA("PointLight") or d:IsA("SpotLight") then
				d.Range = math.min(d.Range * 0.9, DungeonMood.RANGE)
			end
		end
	elseif d:IsA("BasePart") and d.Material == Enum.Material.Glass and d.Transparency < 0.05 and d.Size.Magnitude > 40 then
		d.Material = Enum.Material.Slate
		d.Color = Color3.new(d.Color.R * 0.62, d.Color.G * 0.62, d.Color.B * 0.64)
	elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Size.Magnitude > 8 and not d:GetAttribute("MoodN") then
		-- (a big glowing crystal or beam: deep colour, not a white blaze)
		d:SetAttribute("MoodN", true)
		local h, s, v = d.Color:ToHSV()
		d.Color = Color3.fromHSV(h, math.min(1, s * 1.5 + 0.2), v * 0.5)
	end
end

-- Only cull lamps created by the map builder. Never touch a spell's own light.
local lamps=setmetatable({},{__mode="k"})
local function budget(model,at)
    local list=lamps[model]
    if not list then return end
    for light,holder in list do
        if not light.Parent or not holder.Parent then
            list[light]=nil
        else
            local distance=(holder.Position-at).Magnitude
            local on=distance<(if light.Enabled then 182 else 158)
            if light.Enabled~=on then light.Enabled=on end
        end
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
    local function register(d)
        treat(d)
        if d:IsA("PointLight") and d:GetAttribute("DungeonLamp") and d.Parent and d.Parent:IsA("BasePart") then
            list[d]=d.Parent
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
local saved: any = nil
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

local function enter(model: Instance)
	active = model
	watch(model)
	accent = accentOf(model)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	saved = {
		Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation, EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
		atmo = atmo and { Density = atmo.Density, Color = atmo.Color, Decay = atmo.Decay, Haze = atmo.Haze, Glare = atmo.Glare, Offset = atmo.Offset },
	}
	if not atmo then
		atmo = Instance.new("Atmosphere")
		atmo.Name = "DungeonAir"
		atmo.Density = 0
		atmo.Parent = Lighting
		table.insert(made, atmo)
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DungeonGrade"
	cc.Parent = Lighting
	table.insert(made, cc)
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
        for light in lamps[active] or {} do
            if light.Parent then light.Enabled=true end
        end
    end
    active = nil
	for _, i in made do
		i:Destroy()
	end
	table.clear(made)
	air, mist = nil, nil
	if saved then
		for _, k in { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" } do
			(Lighting :: any)[k] = saved[k]
		end
		local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
		if atmo and saved.atmo then
			for k, v in saved.atmo do
				(atmo :: any)[k] = v
			end
		end
		saved = nil
	end
	print("[BitLeveling] mood: out of the dungeon")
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

local function approach(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local function hold(dt: number)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local k = 1-math.exp(-dt*12)
	local coast = active and active.Name == "SaltwindCaldera"
	Lighting.Ambient = Lighting.Ambient:Lerp(accent:Lerp(BLACK, 0.88):Lerp(Color3.fromRGB(37, 40, 58), 0.5), k)
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(if coast then Color3.fromRGB(104, 119, 142) else Color3.fromRGB(14, 14, 22), k)
	Lighting.Brightness = approach(Lighting.Brightness, if coast then 1.65 else 0.53, k)
	Lighting.ExposureCompensation = approach(Lighting.ExposureCompensation, -.04, k)
	Lighting.EnvironmentDiffuseScale = approach(Lighting.EnvironmentDiffuseScale, 0.12, k)
	Lighting.EnvironmentSpecularScale = approach(Lighting.EnvironmentSpecularScale, 0.35, k)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density = approach(atmo.Density, if coast then 0.19 else 0.26, k)
		atmo.Haze = approach(atmo.Haze, 2.2, k)
		atmo.Glare = approach(atmo.Glare, 0, k)
		atmo.Offset = approach(atmo.Offset, 0, k)
		atmo.Color = atmo.Color:Lerp(if coast then Color3.fromRGB(170,204,217) else accent:Lerp(BLACK, 0.6), k)
		atmo.Decay = atmo.Decay:Lerp(accent:Lerp(BLACK, 0.86), k)
	end
	local cc = Lighting:FindFirstChild("DungeonGrade")
	if cc and cc:IsA("ColorCorrectionEffect") then
		cc.Contrast = approach(cc.Contrast, 0.14, k)
		cc.Saturation = approach(cc.Saturation, 0.1, k)
		cc.TintColor = cc.TintColor:Lerp(WHITE:Lerp(accent, 0.12), k)
	end
	local eye = cam.CFrame.Position
	if air then
		air.CFrame = CFrame.new(eye + Vector3.new(0, 4, 0))
	end
	if mist then
		-- (on the floor under the camera)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { active :: Instance }
		local hit = Workspace:Raycast(eye, Vector3.new(0, -80, 0), params)
		local y = if hit then hit.Position.Y + 1.2 else eye.Y - 8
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
                    hold(.35)
				end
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
			hold(dt)
		end
	end)
end

return DungeonMood
