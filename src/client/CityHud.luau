--[[
	THE CITY, ON YOUR SCREEN (BitLeveling, client). While you walk the live city:
	  - the district you walk into is named across the top of the screen (a banner that fades)
	  - rain falls round you when it rains (the sky, the light and the fog that go with the city's
	    clock and weather are client/WorldLight's)
	  - Gates glow brighter at night (client/GateVfx's night factor)
	It reads ReplicatedStorage.BitLevelingCity (CityLife publishes it). Outside the city (a
	dungeon, the sparring hall, the menus) it does nothing.
		CityHud.start(isWalking)              -- client/HunterLive starts it; isWalking() -> boolean
		CityHud.read(folder) -> { district }  -- the districts it publishes ({ id, name, tagline, center, size, color })
		CityHud.districtAt(list, pos)         -- the district a point is in, or nil
		CityHud.banner(name, tagline, color)  -- show the banner (the city does it as you walk)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("UI"):WaitForChild("Theme"))
local CityHud = {}

-- (the sky and the light are client/WorldLight's, from Hunter/WorldMoods; the rain is drawn here)

-- ── the districts ──────────────────────────────────────────────────────────────
function CityHud.read(folder: Instance): { any }
	local out = {}
	local ds = folder:FindFirstChild("Districts")
	if not ds then
		return out
	end
	for _, c in ds:GetChildren() do
		local center, size = c:GetAttribute("Center"), c:GetAttribute("Size")
		if typeof(center) == "Vector3" and typeof(size) == "Vector3" then
			table.insert(out, {
				id = c.Name,
				name = tostring(c:GetAttribute("Name") or c.Name),
				tagline = tostring(c:GetAttribute("Tagline") or ""),
				center = center,
				size = size,
				color = c:GetAttribute("Color"),
				order = tonumber(c:GetAttribute("Order")) or 0,
			})
		end
	end
	table.sort(out, function(a, b)
		return a.order < b.order
	end)
	return out
end

function CityHud.districtAt(list: { any }, pos: Vector3): any
	for _, d in list do
		local half = d.size / 2
		if math.abs(pos.X - d.center.X) <= half.X and math.abs(pos.Z - d.center.Z) <= half.Z then
			return d
		end
	end
	return nil
end

-- ── the banner ────────────────────────────────────────────────────────────────
local gui: ScreenGui? = nil
local title: TextLabel? = nil
local sub: TextLabel? = nil
local bar: Frame? = nil
local shown = 0

local function make(className: string, props: any, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function ensureGui(): boolean
	if gui and gui.Parent then
		return true
	end
	local ok = pcall(function()
		local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not playerGui then
			error("no PlayerGui yet")
		end
		-- (not "LifeSim...": the walk hides those screens, and this one belongs to the walk)
		local g = make("ScreenGui", { Name = "CityBanner", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 35, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
		local holder = make("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.1, 0), Size = UDim2.fromOffset(640, 96), BackgroundTransparency = 1 }, g)
        local scale=make("UIScale",{Parent=holder})
        local function fit()
            scale.Scale=math.clamp(g.AbsoluteSize.X/1600,.42,.78)
        end
        pcall(function() g:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) end)
        task.defer(fit)
		title = make("TextLabel", {
			Name = "District", Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, FontFace = Theme.fonts.display, TextSize = 46,
			TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.45, TextStrokeColor3 = Color3.fromRGB(8, 10, 18), Text = "",
			TextTransparency = 1, TextScaled = false,
		}, holder)
		bar = make("Frame", { Name = "Rule", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(0, 3), BorderSizePixel = 0, BackgroundColor3 = Theme.colors.accent, BackgroundTransparency = 1 }, holder)
		sub = make("TextLabel", {
			Name = "Tagline", Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, FontFace = Theme.fonts.ui, TextSize = 18,
			TextColor3 = Theme.colors.sub, TextStrokeTransparency = 0.6, Text = "", TextTransparency = 1,
		}, holder)
		g.Parent = playerGui
		gui = g
	end)
	return ok
end

local function fade(inst: Instance?, props: any, seconds: number)
	if not inst then
		return
	end
	local ok = pcall(function()
		TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
	end)
	if not ok then
		for k, v in props do
			pcall(function()
				(inst :: any)[k] = v
			end)
		end
	end
end

-- (one at a time, and not again at once: walking along a border named both districts over
-- and over; the same name isn't shown twice inside a minute, any name not within 10 s)
local lastBanner = { at = -100, name = "", nameAt = -100 }
CityHud.BANNER_GAP = 10
function CityHud.banner(name: string, tagline: string?, color: Color3?)
	local now = os.clock()
	if now - lastBanner.at < CityHud.BANNER_GAP or (name == lastBanner.name and now - lastBanner.nameAt < 60) then
		return
	end
	if not ensureGui() then
		return
	end
	lastBanner.at, lastBanner.name, lastBanner.nameAt = now, name, now
	shown += 1
	local me = shown
	local t, s, b = title :: TextLabel, sub :: TextLabel, bar :: Frame
	t.Text = string.upper(name)
	s.Text = tagline or ""
	b.BackgroundColor3 = color or Theme.colors.accent
	b.Size = UDim2.fromOffset(0, 3)
	t.TextTransparency, s.TextTransparency, b.BackgroundTransparency = 1, 1, 1
	fade(t, { TextTransparency = 0 }, 0.45)
	fade(s, { TextTransparency = 0.1 }, 0.7)
	fade(b, { BackgroundTransparency = 0.1, Size = UDim2.fromOffset(260, 3) }, 0.6)
	task.delay(3.2, function()
		if shown == me then
			fade(t, { TextTransparency = 1 }, 0.8)
			fade(s, { TextTransparency = 1 }, 0.8)
			fade(b, { BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 3) }, 0.8)
		end
	end)
end

-- ── the rain ──────────────────────────────────────────────────────────────────
local rain: BasePart? = nil

local function setRain(on: boolean)
	if on and not rain then
		pcall(function()
			local p = make("Part", { Name = "CityRain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(160, 1, 160) })
			make("ParticleEmitter", {
				Name = "Rain", Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 700, Lifetime = NumberRange.new(0.7, 0.9),
				Speed = NumberRange.new(110, 130), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(4, 4),
				Size = NumberSequence.new(0.18), Squash = NumberSequence.new(-3), Orientation = Enum.ParticleOrientation.VelocityParallel,
				Color = ColorSequence.new(Color3.fromRGB(190, 206, 230)), Transparency = NumberSequence.new(0.35), LightEmission = 0, LightInfluence = 1,
			}, p)
			p.Parent = Workspace.CurrentCamera or Workspace
			rain = p
		end)
	elseif not on and rain then
		local r = rain
		rain = nil
		pcall(function()
			(r :: BasePart):Destroy()
		end)
	end
end

-- the weather round you while you're in the city; -> is it night?
local function weather(folder: Instance): boolean
	setRain(folder:GetAttribute("Weather") == "rain")
	if rain then
		local cam = Workspace.CurrentCamera
		if cam then
			rain.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 60, 0))
		end
	end
	return folder:GetAttribute("Night") == true
end

-- ── the loop ──────────────────────────────────────────────────────────────────
local started = false
function CityHud.start(isWalking: (() -> boolean)?)
	if started then
		return
	end
	started = true
	local walkingNow = isWalking or function()
		return true
	end
	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("BitLevelingCity", 120)
		if not folder then
			return
		end
		local districts = CityHud.read(folder)
		local extent = tonumber(folder:GetAttribute("Extent")) or 2600
		local GateVfx: any = nil
		pcall(function()
			GateVfx = require(script.Parent:WaitForChild("GateVfx", 5) :: ModuleScript)
		end)
		local current: any = nil
		local journal=require(script.Parent.TrailJournal)
        local stamps=journal.found
		local visited=0
		local cities={Busan="Tide Hall",Tokyo="Night Market",Taipei="Orchid House",Reykjavik="North Lights",Singapore="Sky Gallery",Dubai="Sun Court",["New York"]="Central Exchange"}
		local collected=0
        local terraces=0
		local sites={
			{"The cape light",Vector3.new(-1128,37,250),"The last lamp before open sea"},
			{"The fishing village",Vector3.new(0,13,590),"Thatched roofs above the black harbour"},
			{"The orchard grandfather",Vector3.new(452,37,440),"Forty feet of basalt over the tangerines"},
			{"The Dragon's Throat",Vector3.new(-384,33,50),"The mountain's breath comes up through here"},
			{"The falls",Vector3.new(-196,53,-640),"Fresh water dropping straight into the sea"},
			{"The crater lake",Vector3.new(0,237,-150),"Snow on the rim, steam on the water"},
			{"The Dawn Crown",Vector3.new(1076,53,-120),"A ring of cliffs that catches the first light"},
		}
		local function discover(rel: Vector3)
			for i,site in sites do
				local id=journal.island[i]
				if stamps[id] then continue end
				local delta=rel-(site[2] :: Vector3)
				if math.abs(delta.Y)>18 or Vector3.new(delta.X,0,delta.Z).Magnitude>30 then continue end
				stamps[id]=true
				visited+=1
				CityHud.banner(tostring(site[1]),if visited==#sites then "Jeju  ·  All seven landmarks found" else
					string.format("Jeju %d/%d  ·  %s",visited,#sites,tostring(site[3])),Color3.fromRGB(102,232,198))
				pcall(function()
					require(script.Parent.WorldSfx).play("bell.ring",nil,{volume=.32,pitch=.9+visited*.07})
				end)
				break
			end
		end
		local acc = 0
		local inCity = false
		local skyTick=0
		RunService.Heartbeat:Connect(function(dt)
			skyTick+=dt
			if skyTick<1/15 then return end
			dt=skyTick
			skyTick=0
			local walking = walkingNow() == true
			local ch = Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local pos = root and root:IsA("BasePart") and root.Position
			local here = walking and pos ~= nil and pos.Y > -300 and (math.abs(pos.X) < extent / 2 + 80 and math.abs(pos.Z) < extent / 2 + 80 or CityHud.districtAt(districts,pos)~=nil) and not (ch and ch:GetAttribute("Dungeon"))
			if here then
				inCity = true
				local okSky, night = pcall(weather, folder)
				if GateVfx then
					GateVfx.night = if okSky and night then 1.8 else 1
				end
			elseif inCity then
				inCity = false
				setRain(false)
				if GateVfx then
					GateVfx.night = 1
				end
			end
			acc += dt
			if acc < 0.3 then
				return
			end
			acc = 0
			local d = if here and pos then CityHud.districtAt(districts, pos) else nil
			if d and pos and cities[d.id] and not stamps[d.id] and (pos-d.center-Vector3.new(0,3,-175)).Magnitude<20 then
				stamps[d.id]=true
				collected+=1
				CityHud.banner(cities[d.id],if collected==7 then "All seven city stamps found!" else string.format("%s  ·  City stamps %d/7 this session",d.name,collected),d.color)
				pcall(function() require(script.Parent.WorldSfx).play("bell.ring",nil,{volume=.34,pitch=1+.04*collected}) end)
			end
			if d and pos and cities[d.id] and not stamps["Sky"..d.id] and (pos-d.center-Vector3.new(120,14,19)).Magnitude<7 then
                stamps["Sky"..d.id]=true
                terraces+=1
                CityHud.banner(d.name.." overlook",if terraces==7 then "All seven sky stamps found!" else string.format("Sky stamps  %d / 7",terraces),d.color)
                pcall(function() require(script.Parent.WorldSfx).play("bell.ring",nil,{volume=.32,pitch=1.25}) end)
            end
            if d and d.id=="Jeju" and d==current and pos then discover(pos-d.center) end
			if d ~= current then
				current = d
				if d then
					CityHud.banner(d.name, d.tagline, if typeof(d.color) == "Color3" then d.color else nil)
				end
			end
		end)
	end)
end

return CityHud
