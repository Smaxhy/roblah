--[[
	THE ONE PLACE THAT LIGHTS THE WORLD (BitLeveling, client). While you walk, this module alone
	writes the Lighting service: the clock, the ambient light, the sun, the Atmosphere, the sky, the
	clouds, the exposure, the colour grade and the bloom. What each place looks like is a table
	(Hunter/WorldMoods); this decides which place you are in and eases from one to the next.

	  a dungeon        client/DungeonMood says so (WorldLight.enter / leave), by its theme
	  under the ground homes, the guild halls, the sparring hall: the warm indoor light
	  the city         the server's clock and weather (ReplicatedStorage.BitLevelingCity), leaning the
	                   way of the island or the rail city you are standing in; an event there can hold
	                   a stage of its own light (the folder's LightStage_<place>: Hunter/WorldMoods.stage);
	                   near a street in chaos there is smoke in the air (server/HunterLive/CityOrder)

	Walking out of the world (the life screens) puts back everything as it was. A cutscene, the title
	and the 3D windows on the screens still set their own light, but only when you aren't walking.
	client/PostFx adds its flash on top of the exposure written here (Lighting's PlaceExposure);
	client/LightGuard keeps the ceilings on bloom, rays and exposure.

		WorldLight.begin() / WorldLight.finish()     client/HunterLive, as you start and stop walking
		WorldLight.enter(theme, accent, kind, rank) / WorldLight.leave()
		WorldLight.step(dt)                          its own loop calls it, fifteen times a second
		WorldLight.place() -> string                 "city", "jeju", "dungeon:crypt", "home"... (tests)
		WorldLight.mood() -> the mood on the screen
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WorldLight = {}
-- (a filmed set's own light: WorldLight.scene)
local setHue: Color3? = nil
local setSky: any = nil

local Moods: any = nil
pcall(function()
	Moods = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("WorldMoods"))
end)
local Deep: any = nil -- (the dungeon beneath has its own)
pcall(function()
	Deep = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Mood"))
end)

local PROPS = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "FogStart", "FogEnd", "FogColor" }
local AIR = { "Density", "Haze", "Glare", "Offset", "Color", "Decay" }

local saved: any = nil -- the light as it was before the walk
local made: { Instance } = {}
local grade: any, air: any, sky: any, clouds: any, bloom: any, rays: any = nil, nil, nil, nil, nil, nil
-- (High only: soft light round the sun, out of doors. client/Graphics sets it)
WorldLight.RICH = false
WorldLight.room = nil :: (() -> any)?
local now: any = nil -- the mood on the screen (eased)
local dungeon: any = nil -- { theme, accent, kind }
local where = ""
local regions: any, regionsAt = nil, -100

local function add(class: string, name: string, props: any, parent: Instance): any
	local i = Instance.new(class)
	i.Name = name
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	table.insert(made, i)
	return i
end

function WorldLight.begin()
	if saved or not Moods then
		return
	end
	saved = { props = {}, air = nil }
	for _, k in PROPS do
		pcall(function()
			saved.props[k] = (Lighting :: any)[k]
		end)
	end
	pcall(function()
		air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			saved.air = {}
			for _, k in AIR do
				saved.air[k] = air[k]
			end
		else
			air = add("Atmosphere", "CityAir", { Density = 0.25 }, Lighting)
		end
	end)
	pcall(function()
		if not Lighting:FindFirstChildOfClass("Sky") then
			sky = add("Sky", "CitySky", { SunAngularSize = 11, MoonAngularSize = 9, StarCount = 2400 }, Lighting)
		end
	end)
	pcall(function()
		clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
		if not clouds then
			clouds = add("Clouds", "CityClouds", { Cover = 0.4, Density = 0.4, Color = Color3.fromRGB(255, 248, 238) }, Workspace.Terrain)
		end
	end)
	pcall(function()
		grade = add("ColorCorrectionEffect", "PlaceGrade", {}, Lighting)
		rays = add("SunRaysEffect", "PlaceRays", { Intensity = 0.045, Spread = 0.7, Enabled = false }, Lighting)
	end)
	pcall(function()
		bloom = Lighting:FindFirstChild("LifeSimBloom")
		if bloom then
			saved.bloom = { bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Enabled }
			bloom.Enabled = true
		else
			bloom = add("BloomEffect", "LifeSimBloom", { Intensity = 0.1, Size = 18, Threshold = 1.9 }, Lighting)
		end
	end)
	now = nil
	WorldLight.step(1)
end

-- NO SKY AT ALL (a mood with noSky: under the world). No clouds, sun, moon or stars, and the next place that is not so has
-- them back exactly as they were, whatever ended the last one: a way out, a death, a reset, an error
local bare: any = nil
local function noSky(on: boolean)
	if on == (bare ~= nil) then
		return
	end
	if on then
		local b = {}
		bare = b
		pcall(function()
			local c = Workspace.Terrain:FindFirstChildOfClass("Clouds")
			if c then
				b.clouds, b.cloudy = c, (c :: any).Enabled
				;(c :: any).Enabled = false
			end
		end)
		pcall(function()
			local k = Lighting:FindFirstChildOfClass("Sky")
			if k then
				b.sky, b.bodies = k, (k :: any).CelestialBodiesShown
				;(k :: any).CelestialBodiesShown = false
			end
		end)
		return
	end
	local b = bare
	bare = nil
	pcall(function()
		if b.clouds then
			b.clouds.Enabled = b.cloudy
		end
	end)
	pcall(function()
		if b.sky then
			b.sky.CelestialBodiesShown = b.bodies
		end
	end)
end

function WorldLight.finish()
	if not saved then
		return
	end
	noSky(false)
	local s = saved
	saved, now, dungeon, where, setHue, setSky = nil, nil, nil, "", nil, nil
	pcall(function()
		Lighting:SetAttribute("PlaceExposure", nil)
	end)
	for k, v in s.props do
		pcall(function()
			(Lighting :: any)[k] = v
		end)
	end
	pcall(function()
		if s.air and air then
			for k, v in s.air do
				air[k] = v
			end
		end
		if s.bloom and bloom then
			bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Enabled = s.bloom[1], s.bloom[2], s.bloom[3], s.bloom[4]
		end
	end)
	for _, i in made do
		pcall(function()
			i:Destroy()
		end)
	end
	table.clear(made)
	grade, air, sky, clouds, bloom, rays = nil, nil, nil, nil, nil, nil
end

function WorldLight.active(): boolean
	return saved ~= nil
end

-- (rank: 1 is E. The first two are never black: WorldMoods.easy)
function WorldLight.enter(theme: string?, accent: Color3?, kind: string?, rank: number?)
	dungeon = { theme = theme, accent = accent, kind = kind, easy = rank ~= nil and rank <= 2 }
	-- (a room you have just been put in is never seen in the last place's light)
	now = nil
end
-- (client/DungeonMood: you walked into the boss's room, or out of it)
function WorldLight.bossRoom(on: boolean)
	if dungeon then
		(dungeon :: any).boss = on
	end
end
-- (a place with lights of its own along the way: which of them it is now. client/Beneath/Place)
function WorldLight.stretch(name: string?)
	if dungeon then
		(dungeon :: any).light = name
	end
end
function WorldLight.leave()
	dungeon = nil
	now = nil
end

-- a filmed set that is nowhere on the map (client/RiseScene): its own light, at once, for as long as
-- it is on the screen; nil gives the place you stand in its light back, at once. `sky`: the set is the
-- street itself, under another sky: a mood of Hunter/WorldMoods (client/CityScenes)
function WorldLight.scene(color: Color3?, sky: any?)
	setHue, setSky = color, sky
	now = nil
	WorldLight.step(0)
end
function WorldLight.sceneMood(): any
	return setSky or (if setHue and Moods then Moods.set(setHue) else nil)
end

-- ── which place this is ───────────────────────────────────────────────────────
local function cityFolder(): Instance?
	local ok, f = pcall(function()
		return ReplicatedStorage:FindFirstChild("BitLevelingCity")
	end)
	return if ok then f else nil
end
local function readRegions(folder: Instance): any
	local ds = folder:FindFirstChild("Districts")
	if not ds then
		return nil
	end
	local list = {}
	for _, c in ds:GetChildren() do
		local center, size = c:GetAttribute("Center"), c:GetAttribute("Size")
		-- (the city's own districts share the city's light: only the far places have their own)
		if typeof(center) == "Vector3" and typeof(size) == "Vector3" and center.Magnitude > 3000 then
			table.insert(list, { id = c.Name, center = center, half = size / 2 })
		end
	end
	return list
end

-- the place a point is in (pure: tests)
function WorldLight.placeAt(pos: Vector3?, list: { any }?, extent: number?): string
	if not pos then
		return "city"
	end
	if pos.Y < -1200 then
		return "hall"
	elseif pos.Y < -300 then
		return "home"
	end
	for _, r in list or {} do
		-- (out to sea too: the light is the island's until you are well away)
		if math.abs(pos.X - r.center.X) < r.half.X + 500 and math.abs(pos.Z - r.center.Z) < r.half.Z + 500 then
			return string.lower(r.id)
		end
	end
	local half = (extent or 2600) / 2 + 900
	if math.abs(pos.X) < half and math.abs(pos.Z) < half then
		return "city"
	end
	return "home" -- (the private rooms stand by themselves, far out)
end

-- how much smoke is in the air here: all of it within SMOKE[1] studs of the place, none past SMOKE[2]
WorldLight.SMOKE = { 170, 460 }
function WorldLight.smokeAt(folder: Instance?, pos: Vector3?): number
	local ds = folder and folder:FindFirstChild("Districts")
	local most = 0
	for _, c in (ds and pos and ds:GetChildren()) or {} do
		local at = c:GetAttribute("StreetsAt")
		if (c:GetAttribute("Streets") or 0) >= 2 and typeof(at) == "Vector3" then
			local d = math.sqrt((at.X - pos.X) ^ 2 + (at.Z - pos.Z) ^ 2)
			most = math.max(most, math.clamp((WorldLight.SMOKE[2] - d) / (WorldLight.SMOKE[2] - WorldLight.SMOKE[1]), 0, 1))
		end
	end
	return most
end

-- (your own six wings are out: the light leans to dusk for as long; in a Gate only a breath of it. client/ArchFx)
WorldLight.WINGS = { out = 0.6, inside = 0.25 }
local winged = false
function WorldLight.wings(on: boolean)
	winged = on
end
local place: () -> any
local function wanted(): any
	local m = place()
	if winged and m and not setHue and not setSky then
		return Moods.wings(m, if dungeon or where == "home" or where == "hall" then WorldLight.WINGS.inside else WorldLight.WINGS.out)
	end
	return m
end
function place(): any
	if setHue or setSky then
		where = "dungeon:set"
		return WorldLight.sceneMood()
	end
	if dungeon then
		where = "dungeon:" .. tostring(dungeon.theme)
		if dungeon.theme == "coast" then
			return Moods.coast()
		elseif dungeon.theme == "redforest" then
			return Moods.redForest(dungeon.light)
		elseif dungeon.theme == "beneath" and Deep then
			return Deep.get(dungeon.light)
		end
		local m = Moods.dungeon(dungeon.theme, dungeon.accent, dungeon.kind)
		m = if dungeon.boss then Moods.bossRoom(m) else m
		return if dungeon.easy then Moods.easy(m) else m
	end
	local folder = cityFolder()
	if folder and (regions == nil or #regions == 0 or os.clock() - regionsAt > 5) then
		regions, regionsAt = readRegions(folder), os.clock() -- (again now and then: the islands join the list last)
	end
	local ch = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local pos = root and root:IsA("BasePart") and root.Position or nil
	local extent = folder and tonumber(folder:GetAttribute("Extent")) or nil
	where = WorldLight.placeAt(pos, regions, extent)
	if where == "home" or where == "hall" then
		-- (behind windows high over the city the room follows the hour: client/HighView)
		return WorldLight.room and WorldLight.room() or Moods.interior(where)
	end
	local hour = folder and tonumber(folder:GetAttribute("Clock")) or 16.2
	-- (an event there can hold a light of its own: Hunter/WorldMoods.stage)
	local stage = folder and folder:GetAttribute("LightStage_" .. string.gsub(where, "%W", "_"))
	local held = type(stage) == "string" and stage ~= ""
	local m = Moods.outdoor(where, hour, folder and tostring(folder:GetAttribute("Weather")) or "clear", if held then stage else nil)
	return if where == "city" and not held then Moods.smoke(m, WorldLight.smokeAt(folder, pos)) else m
end

function WorldLight.place(): string
	return where
end
function WorldLight.mood(): any
	return now
end

-- ── on the screen ─────────────────────────────────────────────────────────────
local function put(inst: any, prop: string, value: any)
	if inst == nil or value == nil then
		return
	end
	local was = inst[prop]
	if type(value) == "number" and type(was) == "number" then
		if math.abs(was - value) < 0.0015 then
			return
		end
	elseif typeof(value) == "Color3" and typeof(was) == "Color3" then
		if math.abs(was.R - value.R) + math.abs(was.G - value.G) + math.abs(was.B - value.B) < 0.004 then
			return
		end
	elseif was == value then
		return
	end
	inst[prop] = value
end

-- (Low and Medium burn fewer lamps: the shade is lifted a little to make up for them, the more the
-- darker the place is. client/Graphics sets it)
WorldLight.LIFT = 0
local function lifted(c: Color3): Color3
	local light = math.max(c.R, c.G, c.B)
	local k = WorldLight.LIFT * math.clamp(1.25 - light * 1.4, 0, 1)
	if k <= 0 then
		return c
	end
	local by = 1 + k / math.max(0.08, light)
	return Color3.new(math.min(1, c.R * by), math.min(1, c.G * by), math.min(1, c.B * by))
end
WorldLight.lifted = lifted

-- THE SUN NEVER SWEEPS OVER THE SKY. An event may want another hour than the city's (a Monarch brings midnight, a
-- film the dawn): the hour is never wound there in front of you. The world goes dark for a blink, and when it is
-- light again it is that hour. Less than SLOW hours away, the sun walks there, too slowly to see.
WorldLight.SLOW = 2 -- hours
WorldLight.WALK = 0.08 -- hours of the sky a second
WorldLight.SHUT, WorldLight.OPEN = 0.26, 0.75 -- seconds
WorldLight.DARK = -4.6
local blink: number? = nil
local jumped = false
function WorldLight.blinking(): boolean
	return blink ~= nil
end

local lastPlace = ""
function WorldLight.step(dt: number)
	if not saved or not Moods then
		return
	end
	-- (a 3D window on a screen is up: it lights its own stage, and hands the light back: UI/World3D)
	if Lighting:FindFirstChild("LifeSimWorldImpact") then
		return
	end
	local want = wanted()
	-- (no sky before and none after: nobody sees the sun jump, so nothing has to go dark for it. In a fight that is a life)
	local unseen = now ~= nil and now.noSky == true and want.noSky == true
	noSky(want.noSky == true)
	-- (from one place to another at once: a trip fades to black anyway; within a place, slowly)
	local jump = now == nil or lastPlace ~= where and (string.find(where, "dungeon", 1, true) ~= nil or string.find(lastPlace, "dungeon", 1, true) ~= nil or where == "home" or where == "hall" or lastPlace == "home" or lastPlace == "hall")
	lastPlace = where
	local clock = want.clock
	local dark = 0
	if jump then
		now, blink = want, nil
	else
		-- (round the clock the short way: 23.9 to 0.1 is a few minutes)
		local d = (clock - now.clock + 12) % 24 - 12
		if not blink and math.abs(d) > WorldLight.SLOW then
			if unseen then
				now = table.clone(now) -- (it can be the place's own list)
				now.clock, d = clock, 0
			else
				blink, jumped = 0, false
			end
		end
		if blink then
			blink += dt
			if blink < WorldLight.SHUT then
				dark = blink / WorldLight.SHUT
			else
				if not jumped then
					jumped, now, d = true, want, 0
				end
				local open = math.clamp((blink - WorldLight.SHUT) / WorldLight.OPEN, 0, 1)
				dark = (1 - open) * (1 - open)
				if open >= 1 then
					blink = nil
				end
			end
		end
		if not blink or jumped then
			local at = if math.abs(d) < 0.02 then clock else (now.clock + math.clamp(d, -WorldLight.WALK * dt, WorldLight.WALK * dt)) % 24
			now = Moods.mix(now, want, 1 - math.exp(-dt * 1.4))
			now.clock, now.noSky = at, want.noSky
		end
	end
	local m = now
	local exposure = m.exposure + WorldLight.DARK * dark
	pcall(function()
		put(Lighting, "ClockTime", m.clock)
		put(Lighting, "Brightness", m.brightness)
		put(Lighting, "Ambient", lifted(m.ambient))
		put(Lighting, "OutdoorAmbient", lifted(m.outdoor))
		put(Lighting, "EnvironmentDiffuseScale", m.diffuse)
		put(Lighting, "EnvironmentSpecularScale", m.specular)
		put(Lighting, "FogStart", m.fogStart)
		put(Lighting, "FogEnd", m.fogEnd)
		-- (client/PostFx adds its flash to this, and writes the sum itself while one is on)
		Lighting:SetAttribute("PlaceExposure", exposure)
		if (Lighting:GetAttribute("PunchExposure") or 0) == 0 then
			put(Lighting, "ExposureCompensation", exposure)
		end
	end)
	pcall(function()
		if air then
			put(air, "Density", m.air.density)
			put(air, "Haze", m.air.haze)
			put(air, "Glare", m.air.glare)
			put(air, "Offset", m.air.offset)
			put(air, "Color", m.air.color)
			put(air, "Decay", m.air.decay)
		end
	end)
	pcall(function()
		if grade then
			put(grade, "TintColor", m.grade.tint)
			put(grade, "Brightness", m.grade.brightness)
			put(grade, "Contrast", m.grade.contrast)
			put(grade, "Saturation", m.grade.saturation)
		end
	end)
	pcall(function()
		if clouds and not m.inside then
			local w = cityFolder()
			local weather = w and w:GetAttribute("Weather")
			-- (a stage or a scene may have a sky of its own: an island's storm, Hunter/WorldMoods.stage)
			put(clouds, "Cover", want.cover or (if weather == "rain" then 0.86 elseif weather == "fog" then 0.7 else 0.44))
			put(clouds, "Density", want.cover and math.clamp(want.cover * 0.85, 0.3, 1) or 0.4)
			put(clouds, "Color", want.cloud or Color3.fromRGB(255, 248, 238))
		end
		if rays then
			put(rays, "Enabled", WorldLight.RICH and not m.inside and dungeon == nil)
		end
		-- (the bloom only as the place changes: a fight leans on it in between, client/PostFx)
		if bloom and jump then
			bloom.Intensity, bloom.Size, bloom.Threshold = m.bloom.intensity, m.bloom.size, m.bloom.threshold
		end
	end)
end

local started = false
function WorldLight.start()
	if started then
		return
	end
	started = true
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		since += dt
		-- (every frame while the world goes dark and light again)
		if since < 1 / 15 and not WorldLight.blinking() then
			return
		end
		local d = since
		since = 0
		if saved then
			WorldLight.step(d)
		end
	end)
end

return WorldLight
