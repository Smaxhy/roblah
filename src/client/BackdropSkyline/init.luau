--[[
	THE SKYLINE (BitLeveling, ORIGINAL): the city behind the life sim, the menus and the intro. A
	modern Korean city on a wide river (no real place, no real names): the Hunter Association's
	tower over downtown, the Guild Quarter's six towers crowned in their colours, apartment
	estates, old blocks and rooftops, three bridges with their traffic, the mountains behind,
	Gates hanging in the sky and one cordoned off in a street. It follows the life: the hour and
	the weather of the year, the world's twists, its era (before the Gates it's an ordinary city),
	and what happens nearby (a Dungeon Break, a Red Gate, a world boss, an S-rank Gate).

	The same calls as client/BackdropCity (App.luau and the intro make them):
		Skyline.build(districts?)        -- once (built far from the origin, client-only)
		Skyline.setArea(area)            -- the life: { district, index, side, screen, busy, life }
		Skyline.cinematic(on)            -- the intro starts / ends (it then goes back to the life)
		Skyline.shot(name, cut?)         -- one of Plan.SHOTS (or an older name: Plan.ALIASES)
		Skyline.shake(amount)
	and its own (tools/backdrop/scene and the tests force them):
		Skyline.look(time?, weather?)    -- an hour and a weather, whatever the life's
		Skyline.mood(name?)              -- "break" | "red" | "boss" | "sgate" | nil
		Skyline.calm(on?)                -- the quiet look behind a busy screen (nil: the area's)
		Skyline.stats()                  -- what it built: parts, instances, by folder; the quality
		Skyline.paused                   -- HunterLive sets it while you walk the live city
		Skyline.setPaused(on)            -- the same, and the city is taken down (freed) while you
		                                    walk, then built again when you're back

	Phones get a lighter city (Build.BUDGET.lite) and lighter Gates. While paused (the live city)
	it is taken down altogether (its parts destroyed, built again on return) and gives the light back; under a 3D fight stage
	(UI/World3D, "LifeSimWorldGrade" in Lighting) it leaves the light and the camera alone.
]]

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Plan = require(script:WaitForChild("Plan"))
local Build = require(script:WaitForChild("Build"))
local Sets = require(script:WaitForChild("Sets"))

local Skyline = {}
Skyline.paused = false
Skyline.quality = nil -- "full" | "lite" (nil: by the device)
Skyline.Plan = Plan

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

-- the light the other scenes were made under (client/BackdropCity's), given back when it steps aside
local BASE = {
	ambient = rgb(34, 32, 44),
	outdoor = rgb(70, 64, 92),
	diffuse = 0.35,
	specular = 0.7,
	atmo = { Color = rgb(110, 110, 140), Decay = rgb(70, 56, 90), Glare = 0.2, Haze = 2.4, Offset = 0.1, Density = 0.36 },
	bloom = { 0.26, 18, 1.4 },
	grade = { TintColor = rgb(236, 236, 255), Brightness = 0.04, Contrast = 0.08, Saturation = 0.02 },
}

local S: any = {
	built = false,
	ready = false,
	lite = false,
	t = 0,
	vt = 0, -- the time into this shot's drift
	R = nil, -- Plan.read of the area
	source = "shot", -- what chose the shot: "shot" (a shot call: its own hour) or "area"
	forced = {},
	sets = {}, -- name -> { set, reg, used }
	gates = {}, -- the Gates in the sky: { kind, slot, red, obj }
	shakeAmt = 0,
	flash = 0,
	away = nil,
	jobs = {},
}
Skyline._state = S

local GateVfx: any = nil
local function gateModule(): any
	if GateVfx == nil then
		local ok, mod = pcall(function()
			return require(script.Parent:FindFirstChild("GateVfx") :: any)
		end)
		GateVfx = if ok and mod then mod else false
		if GateVfx then
			pcall(GateVfx.autoStep)
		end
	end
	return GateVfx or nil
end

local function c3(t: { number }): Color3
	return rgb(t[1], t[2], t[3])
end

-- ── the light ───────────────────────────────────────────────────────────────
local FX: any = {}
local function effects()
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmo then
		atmo = Instance.new("Atmosphere")
		atmo.Parent = Lighting
	end
	FX.atmo = atmo
	local function get(class: string, name: string): any
		local e = Lighting:FindFirstChild(name)
		if not e then
			e = Instance.new(class)
			e.Name = name
			e.Parent = Lighting
		end
		return e
	end
	FX.bloom = get("BloomEffect", "LifeSimBloom")
	FX.grade = get("ColorCorrectionEffect", "LifeSimGrade")
	FX.dof = get("DepthOfFieldEffect", "LifeSimSkylineFocus")
	FX.dof.Enabled = false
	FX.dof.NearIntensity = 0
	FX.rays = get("SunRaysEffect", "LifeSimSkylineRays")
	FX.rays.Enabled = false
	pcall(function()
		local terrain = Workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			local clouds = terrain:FindFirstChildOfClass("Clouds")
			if not clouds then
				clouds = Instance.new("Clouds")
				clouds.Name = "LifeSimSkylineClouds"
				clouds.Parent = terrain
				FX.ownClouds = true
			end
			FX.clouds = clouds
		end
	end)
end

-- an hour, a weather, a mood, the twists, the era and the calm, made into the light (o) and what
-- the city shows (d)
local function compose(L: any): (any, any)
	local T = Plan.TIMES[L.time] or Plan.TIMES.dusk
	local o: any = {
		clock = T.clock,
		brightness = T.brightness,
		ambient = c3(T.ambient),
		outdoor = c3(T.outdoor),
		exposure = T.exposure,
		density = T.atmo.density,
		offset = T.atmo.offset,
		acolor = c3(T.atmo.color),
		decay = c3(T.atmo.decay),
		glare = T.atmo.glare,
		haze = T.atmo.haze,
		tint = c3(T.grade.tint),
		gbright = T.grade.brightness,
		contrast = T.grade.contrast,
		saturation = T.grade.saturation,
		bloomI = T.bloom[1],
		bloomS = T.bloom[2],
		bloomT = T.bloom[3],
		cover = T.clouds.cover,
		cdensity = T.clouds.density,
		ccolor = c3(T.clouds.color),
		rays = T.rays or 0,
		dof = 0,
		dofFocus = 80,
		dofRadius = 60,
	}
	local d: any = { lit = T.lit or 0, night = T.lamps == true, time = L.time, weather = L.weather, mood = L.mood, lightning = 0 }
	-- the weather
	local W = Plan.WEATHER[L.weather] or {}
	local function mod(key: string, field: string)
		local m = W[key]
		if type(m) == "table" and m[1] == "*" then
			o[field] *= m[2]
		elseif type(m) == "table" and m[1] == "+" then
			o[field] += m[2]
		end
	end
	mod("brightness", "brightness")
	mod("exposure", "exposure")
	mod("density", "density")
	mod("haze", "haze")
	mod("glare", "glare")
	mod("saturation", "saturation")
	mod("rays", "rays")
	if W.lit then
		d.lit = math.clamp(d.lit + W.lit[2], 0, 1)
	end
	if W.clouds then
		o.cover, o.cdensity, o.ccolor = W.clouds.cover, W.clouds.density, c3(W.clouds.color)
	end
	if W.tint then
		o.tint = c3(W.tint)
	end
	d.wet = W.wet == true
	d.snow = W.snow == true
	-- the mood
	local Md = L.mood and Plan.MOODS[L.mood]
	if Md then
		local a = Md.atmo or {}
		o.acolor = if a.color then c3(a.color) else o.acolor
		o.decay = if a.decay then c3(a.decay) else o.decay
		o.density = a.density or o.density
		o.glare = a.glare or o.glare
		o.haze = a.haze or o.haze
		o.tint = if Md.tint then c3(Md.tint) else o.tint
		o.contrast = Md.contrast or o.contrast
		o.saturation = Md.saturation or o.saturation
		if Md.clouds then
			o.cover, o.cdensity, o.ccolor = Md.clouds.cover, Md.clouds.density, c3(Md.clouds.color)
		end
		o.ambient = if Md.ambient then c3(Md.ambient) else o.ambient
		o.outdoor = if Md.outdoor then c3(Md.outdoor) else o.outdoor
		o.brightness = Md.brightness or o.brightness
		if Md.bloom then
			o.bloomI, o.bloomS, o.bloomT = Md.bloom[1], Md.bloom[2], Md.bloom[3]
		end
		d.lit = Md.lit or d.lit
		d.red = Md.redGates == true
		d.lightning = Md.lightning or 0
		d.stopTraffic = Md.stopTraffic == true
		o.rays *= 0.5
	end
	-- the world's twists
	local tw = L.twists or {}
	if tw.red then
		-- Red Gate Season: the sky leans red all year
		o.acolor = o.acolor:Lerp(rgb(220, 60, 56), 0.55)
		o.decay = o.decay:Lerp(rgb(90, 16, 24), 0.5)
		o.tint = o.tint:Lerp(rgb(255, 204, 198), 0.6)
		o.ccolor = o.ccolor:Lerp(rgb(170, 64, 60), 0.5)
		d.red = true
	end
	if tw.quiet then
		-- a quiet decade: softer, fewer lights in the sky
		o.saturation -= 0.04
		o.bloomI *= 0.85
		d.quiet = true
	end
	if tw.blackouts then
		d.lit *= 0.45
	end
	d.blue = tw.mana_lamps == true
	d.mana = tw.stoneboom == true or tw.wave == true
	d.billboard = if tw.hunter_tv then "HUNTER TV" else nil
	if tw.storm then
		d.lightning = math.max(d.lightning, 0.03)
	end
	-- the era: before the Gates, a warmer, plainer city
	d.era = L.era or "late"
	d.gy = L.gy
	if d.era == "before" then
		o.saturation -= 0.06
		o.tint = o.tint:Lerp(rgb(255, 240, 222), 0.5)
	end
	-- behind a busy screen
	if L.calm then
		local C = Plan.CALM
		o.gbright += C.brightness
		o.contrast += C.contrast
		o.saturation += C.saturation
		o.bloomI *= C.bloom
		o.dof = C.dof.far
		o.dofFocus = C.dof.focus * 4
		o.dofRadius = C.dof.radius * 3
	end
	d.calm = L.calm == true
	return o, d
end

local NUMS = { "brightness", "exposure", "density", "offset", "glare", "haze", "gbright", "contrast", "saturation", "bloomI", "bloomS", "bloomT", "cover", "cdensity", "rays", "dof", "dofFocus", "dofRadius" }
local COLS = { "ambient", "outdoor", "acolor", "decay", "tint", "ccolor" }

-- moves the light toward its target; true when it's there
local function settle(k: number): boolean
	local cur, target = S.cur, S.target
	local far = 0
	local dc = (target.clock - cur.clock + 12) % 24 - 12
	cur.clock = (cur.clock + dc * k) % 24
	far = math.max(far, math.abs(dc) * 0.5)
	for _, key in NUMS do
		local dv = target[key] - cur[key]
		cur[key] += dv * k
		far = math.max(far, math.abs(dv))
	end
	for _, key in COLS do
		local a, b = cur[key], target[key]
		cur[key] = a:Lerp(b, k)
		far = math.max(far, math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B))
	end
	return far < 0.004
end

local function writeLight()
	local o = S.cur
	pcall(function()
		Lighting.ClockTime = o.clock
		Lighting.Brightness = o.brightness
		Lighting.Ambient = o.ambient
		Lighting.OutdoorAmbient = o.outdoor
		Lighting.ExposureCompensation = o.exposure + S.flash * 0.9
		Lighting.EnvironmentDiffuseScale = 0.45
		Lighting.EnvironmentSpecularScale = 0.8
	end)
	pcall(function()
		local a = FX.atmo
		a.Density = o.density
		a.Offset = o.offset
		a.Color = o.acolor
		a.Decay = o.decay
		a.Glare = o.glare
		a.Haze = o.haze
	end)
	pcall(function()
		FX.bloom.Enabled = true
		FX.bloom.Intensity = o.bloomI
		FX.bloom.Size = o.bloomS
		FX.bloom.Threshold = o.bloomT
		FX.grade.Enabled = true
		FX.grade.TintColor = o.tint
		FX.grade.Brightness = o.gbright
		FX.grade.Contrast = o.contrast
		FX.grade.Saturation = o.saturation
	end)
	pcall(function()
		FX.rays.Enabled = o.rays > 0.005
		FX.rays.Intensity = o.rays
		FX.rays.Spread = 0.55
		FX.dof.Enabled = o.dof > 0.02
		FX.dof.FarIntensity = o.dof
		FX.dof.FocusDistance = o.dofFocus
		FX.dof.InFocusRadius = o.dofRadius
	end)
	pcall(function()
		local cl = FX.clouds
		if cl then
			cl.Enabled = true
			cl.Cover = o.cover
			cl.Density = o.cdensity
			cl.Color = o.ccolor:Lerp(rgb(255, 255, 255), S.flash * 0.6)
		end
	end)
end

-- the light the rest of the game expects, back. world: under a 3D stage (UI/World3D owns the
-- clock, the brightness, the ambient light, the exposure and the bloom then); else paused, the live
-- city (HunterLive sets the clock, the brightness and the density itself, and gives them back)
local function giveBack(world: boolean)
	local full = world
	pcall(function()
		FX.dof.Enabled = false
		FX.rays.Enabled = false
		for k, v in BASE.grade do
			FX.grade[k] = v
		end
	end)
	pcall(function()
		if FX.ownClouds and FX.clouds then
			FX.clouds.Enabled = false
		end
	end)
	pcall(function()
		local a = FX.atmo
		for k, v in BASE.atmo do
			if k ~= "Density" or full then
				a[k] = v
			end
		end
	end)
	if not world then
		pcall(function()
			Lighting.Ambient = BASE.ambient
			Lighting.OutdoorAmbient = BASE.outdoor
			Lighting.ExposureCompensation = 0
			Lighting.EnvironmentDiffuseScale = BASE.diffuse
			Lighting.EnvironmentSpecularScale = BASE.specular
			FX.bloom.Intensity, FX.bloom.Size, FX.bloom.Threshold = BASE.bloom[1], BASE.bloom[2], BASE.bloom[3]
		end)
	end
end

-- ── the city's registries: what changes with the hour ───────────────────────
local LAMP_WARM, LAMP_BLUE, LAMP_OFF = rgb(255, 206, 140), rgb(130, 200, 255), rgb(70, 70, 74)
local HEAD, TAIL = rgb(255, 244, 222), rgb(255, 46, 36)

-- (the play-test: "the neon is too bright and messy". Neon stays where it is small or a thin
-- band (a lit floor, a lamp, a rim), in a toned colour (its brightest channel at most NEON_TOP, as
-- client/LightGuard tones it; the hour repaints these, so it's done here too). A big surface lit
-- after dark (Hunter/NeonRule) is a pale SmoothPlastic face instead)
local NeonRule: any = nil
pcall(function()
	NeonRule = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim", 5):WaitForChild("Hunter", 5):WaitForChild("NeonRule", 5) :: any)
end)
local NEON_TOP = 0.7
local function toned(c: Color3): Color3
	local hi = math.max(c.R, c.G, c.B)
	if hi <= NEON_TOP then
		return c
	end
	local k = NEON_TOP / hi
	return Color3.new(c.R * k, c.G * k, c.B * k)
end
local function glow(p: BasePart, color: Color3, band: boolean?)
	local big = false
	if NeonRule and not band then
		local ok, res = pcall(NeonRule.big, p.Size, color, p.Transparency, (p :: any).Shape)
		big = ok and res == true
	end
	if big then
		p.Material = M.SmoothPlastic
		p.Color = color:Lerp(rgb(255, 255, 255), 0.15)
	else
		p.Material = M.Neon
		p.Color = toned(color)
	end
end
Skyline._glow = glow

local FNS: any = {}
function FNS.windows(e: any, d: any)
	local p = e.p
	if e.r < d.lit then
		p.Transparency = e.onT or 0
		glow(p, e.lit, true)
	else
		p.Color = e.day
		p.Material = e.dayMat
		p.Transparency = e.offT or 0
	end
end
function FNS.glows(e: any, d: any)
	local p = e.p
	if d.night then
		p.Transparency = e.onT
		glow(p, e.on)
	else
		p.Color = e.off
		p.Material = e.offMat
		p.Transparency = e.offT
	end
end
function FNS.lamps(p: any, d: any)
	if d.night then
		p.Color = if d.blue then LAMP_BLUE else LAMP_WARM
		p.Material = M.Neon
	else
		p.Color = LAMP_OFF
		p.Material = M.SmoothPlastic
	end
end
function FNS.reflections(e: any, d: any)
	e.p.Transparency = if d.night then math.max(0.3, e.t - (if d.wet then 0.18 else 0)) else 1
end
local SNOW = rgb(226, 232, 242)
function FNS.snow(e: any, d: any)
	-- a mountain whitened in a snowy year
	e.p.Color = if d.snow then e.color:Lerp(SNOW, 0.8) else e.color
	e.p.Material = if d.snow then M.Snow else e.mat
end
local function founded(e: any, d: any): boolean
	return d.era ~= "before" and (d.gy == nil or d.gy >= (e.founded or 0))
end
function FNS.crowns(e: any, d: any)
	local up = founded(e, d)
	if e.label then
		e.label.Visible = up
		e.label.TextColor3 = e.on
		return
	end
	local p = e.p
	if up and d.night then
		glow(p, e.on)
	elseif up then
		p.Color = e.on
		p.Material = M.SmoothPlastic
	else
		p.Color = e.off
		p.Material = e.offMat
	end
end
function FNS.assoc(e: any, d: any)
	local p = e.p
	local before = d.era == "before"
	if e.crest then
		p.Transparency = if before then 1 else 0
		if e.gui == nil then
			e.gui = p:FindFirstChildOfClass("SurfaceGui") or false
		end
		if e.gui then
			e.gui.Enabled = not before
		end
		if not before then
			p.Color = if d.night then e.on else e.off
		end
		return
	end
	if d.night and not before then
		glow(p, e.on)
	else
		p.Color = e.off
		p.Material = e.offMat
	end
end
function FNS.mana(e: any, d: any)
	local p = e.p
	if d.era == "before" then
		p.Transparency = 1
		return
	end
	p.Transparency = e.offT or 0
	glow(p, if d.mana then e.on:Lerp(rgb(255, 255, 255), 0.25) else e.on)
end
function FNS.cars(e: any, d: any)
	local p = e.p
	if d.night then
		p.Color = if e.head then HEAD else TAIL
		p.Material = M.Neon
	else
		p.Color = e.day
		p.Material = M.SmoothPlastic
	end
end
local ORDER = { "windows", "glows", "lamps", "crowns", "assoc", "mana", "reflections", "cars", "snow" }

local function registries(): { any }
	local out = { S.B.reg }
	for _, s in S.sets do
		if s.reg then
			table.insert(out, s.reg)
		end
	end
	return out
end

local function queue(d: any, now: boolean)
	S.d = d
	local jobs = {}
	for _, reg in registries() do
		for _, kind in ORDER do
			if reg[kind] and #reg[kind] > 0 then
				table.insert(jobs, { list = reg[kind], fn = FNS[kind], i = 1 })
			end
		end
	end
	S.jobs = jobs
	-- the things that are whole folders: the mana plant before the Gates
	pcall(function()
		local plant = S.root:FindFirstChild("City") and S.root.City:FindFirstChild("ManaPlant")
		if plant then
			for _, p in plant:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "Yard" then
					if d.era == "before" then
						p:SetAttribute("SkyT", p:GetAttribute("SkyT") or p.Transparency)
						p.Transparency = 1
					elseif p:GetAttribute("SkyT") ~= nil then
						p.Transparency = p:GetAttribute("SkyT")
					end
				end
			end
		end
	end)
	if now then
		S.runJobs(math.huge)
	end
end

function S.runJobs(budget: number)
	local d = S.d
	while budget > 0 and #S.jobs > 0 do
		local j = S.jobs[1]
		local list, fn = j.list, j.fn
		local n = #list
		while j.i <= n and budget > 0 do
			local e = list[j.i]
			pcall(fn, e, d)
			j.i += 1
			budget -= 1
		end
		if j.i > n then
			table.remove(S.jobs, 1)
		end
	end
end

-- a fresh registry for a streamed set (dropped with it)
local function freshReg(): any
	return { windows = {}, glows = {}, blinkers = {}, reflections = {}, snow = {}, crowns = {}, assoc = {}, mana = {}, lamps = {}, cars = {}, lanes = {}, helis = {}, drones = {}, birds = {}, train = {}, beams = {}, billboards = {}, ground = {} }
end

-- ── the camera's shots ──────────────────────────────────────────────────────
local function W(t: { number }): Vector3
	return S.B:point(t[1], t[2], t[3])
end
local function wv(t: { number }?): Vector3
	if not t then
		return Vector3.zero
	end
	return S.frame:VectorToWorldSpace(V(t[1], t[2], t[3]))
end

local function resolve(name: string?): string
	name = name or "skyline"
	if Plan.SHOTS[name] then
		return name
	end
	return Plan.ALIASES[name] or "skyline"
end

local function viewOf(name: string): any
	local s = Plan.SHOTS[name]
	local v: any = { name = name, fov = s.fov or 50, period = s.period or 80, set = s.set }
	if s.orbit then
		local o = s.orbit
		v.orbit = { c = W({ o[1], 0, o[2] }), r = o[3], h = o[4], speed = o[5] }
		v.look = W(s.look)
	else
		v.eye = W(s.eye)
		v.look = W(s.look)
		v.drift = wv(s.drift)
		v.lookDrift = wv(s.lookDrift)
	end
	v.focus = if s.focus then W(s.focus) else v.look
	return v
end

local function pose(v: any, t: number): (Vector3, Vector3, number)
	if v.orbit then
		local o = v.orbit
		local a = t * o.speed + 2.2
		local fwd = S.frame.LookVector
		local right = S.frame.RightVector
		local eye = o.c + (right * math.cos(a) + fwd * math.sin(a)) * o.r + V(0, o.h, 0)
		return eye, v.look, v.fov
	end
	local u = (1 - math.cos(2 * math.pi * t / v.period)) / 2
	return v.eye + v.drift * u, v.look + v.lookDrift * u, v.fov
end

local function viewport(): Vector2
	local cam = Workspace.CurrentCamera
	return if cam then cam.ViewportSize else Vector2.new(1440, 900)
end

-- the shot the camera goes to (a glide, or a cut)
local function goTo(name: string, cut: boolean)
	name = resolve(name)
	local v = viewOf(name)
	local was = S.view
	S.shotName = name
	S.view = v
	S.vt = 0
	if cut or not was or not S.cam then
		S.glide = nil
		S.cutNow = true
		return
	end
	local te = pose(v, 0)
	local dist = (te - S.cam.eye).Magnitude
	if dist > 2600 then
		S.glide = nil
		S.cutNow = true
		return
	end
	S.glide = {
		eye = S.cam.eye,
		at = S.cam.at,
		fov = S.cam.fov,
		t = 0,
		d = math.clamp(dist / 280, 2.2, 5),
		lift = math.min(220, dist * 0.18),
	}
end

-- ── the sky's Gates ─────────────────────────────────────────────────────────
-- slot 1 is the hero (client/GateVfx, over downtown); the rest far off (cheap impostors)
local SKY_SLOTS = {
	{ x = -460, y = 480, z = -1300, r = 104 },
	{ x = 1050, y = 430, z = -1500, r = 66 },
	{ x = -1500, y = 380, z = -1700, r = 60 },
	{ x = 2000, y = 540, z = -2000, r = 80 },
	{ x = -2500, y = 470, z = -1400, r = 58 },
}

local function dropGate(g: any)
	pcall(function()
		if g.kind == "vfx" then
			g.obj:destroy()
		else
			g.obj.folder:Destroy()
		end
	end)
end

local function syncGates(L: any, d: any)
	local want = {}
	if S.away == nil and d.era ~= "before" then
		if L.hero and not d.quiet then
			want[1] = true
		end
		local extra = math.min(#SKY_SLOTS - 1, L.gates or 0)
		for i = 1, extra do
			want[i + 1] = true
		end
	end
	local red = d.red == true
	local keep = {}
	for _, g in S.gates do
		if want[g.slot] and g.red == red then
			keep[g.slot] = g
		else
			dropGate(g)
		end
	end
	S.gates = {}
	local folder = S.root:FindFirstChild("SkyGates") or S.B:folder("SkyGates", S.root)
	for slot in want do
		local g = keep[slot]
		if not g then
			local sp = SKY_SLOTS[slot]
			local G = if slot == 1 then gateModule() else nil
			if G then
				local cf = CFrame.lookAt(S.B:point(sp.x, sp.y, sp.z), S.B:point(sp.x * 0.3, sp.y * 0.2, 900))
				local ok, obj = pcall(G.new, folder, cf, sp.r, { rank = 5, red = red, quality = if S.lite then "lite" else "full", thick = sp.r / 9 })
				if ok and obj then
					obj:open(2.2)
					g = { kind = "vfx", slot = slot, red = red, obj = obj }
				end
			end
			if not g then
				local obj = S.B:skyGate(folder, sp.x, sp.y, sp.z, sp.r, red)
				obj.speeds = {}
				obj.angle = 0
				for i, p in obj.parts do
					obj.speeds[i] = if p.Name == "Rim" then 0.25 elseif p.Name == "Arm" then 1 else 0
				end
				g = { kind = "imp", slot = slot, red = red, obj = obj }
			end
		end
		table.insert(S.gates, g)
	end
end

-- ── the streamed sets ───────────────────────────────────────────────────────
local function wantedSets(L: any, d: any): { [string]: boolean }
	local want = {}
	if S.view and S.view.set then
		want[S.view.set] = true
	end
	local Md = L.mood and Plan.MOODS[L.mood]
	if Md and Md.set then
		want[Md.set] = true
	end
	local tw = L.twists or {}
	if tw.festival then
		want.festival = true
	end
	if tw.boom_home and d.era ~= "before" then
		want.cranes = true
	end
	if d.mana then
		want.motes = true
	end
	return want
end

local function focusPoints()
	-- the drones hover over the shot's own Gate; the helicopters circle a mood's
	S.dronesAt, S.heliFocus = nil, nil
	for name, s in S.sets do
		if s.set and s.set.dronesAt and S.view and S.view.set == name then
			S.dronesAt = s.set.dronesAt
		end
		if s.set and s.set.helisAt then
			S.heliFocus = s.set.helisAt
		end
	end
end

local function nearFull(): boolean
	local ok, yes = pcall(function()
		local UIS = game:GetService("UserInputService")
		if UIS.TouchEnabled and not UIS.KeyboardEnabled then
			return false
		end
		local level = (game:GetService("Players").LocalPlayer :: Player):GetAttribute("Graphics")
		return level ~= "Low"
	end)
	return ok and yes == true
end

-- a set goes up in its own thread (the caller, the intro or a screen, never waits on it)
local function makeSet(name: string, d: any)
	local entry: any = { pending = true, used = S.t, era = d.era }
	S.sets[name] = entry
	task.spawn(function()
		local sub = setmetatable({ reg = freshReg(), made = 0, softWindows = true }, { __index = S.B })
		-- (`near`: what a film stands right in front of may have more in it than the rest of this
		-- light city, on a machine that isn't a phone and isn't turned down)
		local ctx = { GateVfx = gateModule(), lite = S.lite, near = nearFull(), noGate = d.era == "before" }
		local set = Sets.make(name, sub, S.root, ctx)
		if S.sets[name] ~= entry or S.away == "paused" then
			Sets.drop(set)
			return
		end
		if not set then
			S.sets[name] = nil
			return
		end
		entry.set, entry.reg, entry.pending = set, sub.reg, nil
		-- its lights as the hour has them, at once
		local now = S.d or d
		for _, kind in ORDER do
			for _, e in sub.reg[kind] do
				pcall(FNS[kind], e, now)
			end
		end
		focusPoints()
	end)
end

local function syncSets(L: any, d: any)
	local want = wantedSets(L, d)
	for name, s in S.sets do
		if want[name] then
			s.used = S.t
			if (s.era == "before") ~= (d.era == "before") then
				Sets.drop(s.set)
				S.sets[name] = nil
			end
		end
	end
	for _, group in Plan.SHARED_GROUND do
		-- (the same ground can't hold two: the one that's wanted first in the list stays)
		local keep = nil
		for _, name in group do
			if want[name] then
				if keep and not (keep == "street" and name == "break") then
					want[name] = nil
				else
					keep = keep or name
				end
			end
		end
		if keep then
			for _, name in group do
				if not want[name] and S.sets[name] then
					Sets.drop(S.sets[name].set)
					S.sets[name] = nil
				end
			end
		end
	end
	for name in want do
		if not S.sets[name] then
			makeSet(name, d)
		end
	end
	-- the ones not wanted: dropped a little after the camera leaves (two kept at most on a phone)
	local keepN = if S.lite then 2 else 3
	local idle = {}
	for name, s in S.sets do
		if not want[name] then
			table.insert(idle, { name = name, used = s.used })
		end
	end
	table.sort(idle, function(a, b)
		return a.used > b.used
	end)
	local n = 0
	for _ in want do
		n += 1
	end
	for i, e in idle do
		if n + i > keepN or S.t - e.used > 30 then
			Sets.drop(S.sets[e.name].set)
			S.sets[e.name] = nil
		end
	end
end

-- ── the weather you see falling ─────────────────────────────────────────────
local function weatherParts()
	if S.rain then
		return
	end
	local B = S.B
	local host = B:part(S.root, V(220, 1, 220), CFrame.new(), rgb(0, 0, 0), M.SmoothPlastic, { Name = "Weather", Transparency = 1 })
	local rain = Instance.new("ParticleEmitter")
	rain.Name = "Rain"
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Rate = 0
	rain.Lifetime = NumberRange.new(0.8, 1)
	rain.Speed = NumberRange.new(120, 140)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.SpreadAngle = Vector2.new(5, 5)
	rain.Size = NumberSequence.new(0.2)
	rain.Squash = NumberSequence.new(-3)
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Color = ColorSequence.new(rgb(190, 206, 230))
	rain.Transparency = NumberSequence.new(0.35)
	rain.LightInfluence = 1
	rain.Parent = host
	local snow = Instance.new("ParticleEmitter")
	snow.Name = "Snow"
	snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	snow.Rate = 0
	snow.Lifetime = NumberRange.new(5, 7)
	snow.Speed = NumberRange.new(8, 14)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(30, 30)
	snow.Size = NumberSequence.new(0.5)
	snow.Color = ColorSequence.new(rgb(240, 244, 255))
	snow.Transparency = NumberSequence.new(0.15)
	snow.RotSpeed = NumberRange.new(-60, 60)
	snow.LightInfluence = 1
	snow.Parent = host
	S.weatherHost, S.rain, S.snow = host, rain, snow
end

local function syncWeather(d: any)
	weatherParts()
	local on = S.away == nil
	S.rain.Rate = if on and d.wet then (if S.lite then 260 else 650) else 0
	S.snow.Rate = if on and d.snow then (if S.lite then 70 else 180) else 0
	-- wet streets shine
	for _, p in S.B.reg.ground do
		pcall(function()
			p.Reflectance = if d.wet then 0.34 else (if p.Name == "Water" then 0.2 else 0)
		end)
	end
end

-- ── what's shown: the life's, the shot's, or what a tool forced ─────────────
local MENU_R = { spot = "skyline", time = "dusk", weather = "clear", calm = false, twists = {}, gates = 1, hero = true, era = "late" }
-- (a menu full of words: the same view, calmer)
local MENU_CALM = table.clone(MENU_R)
MENU_CALM.calm = true
MENU_CALM.key = "menu-calm"

local function lookNow(): any
	local R = S.R or MENU_R
	local spec = Plan.SHOTS[S.shotName or "skyline"] or {}
	local own = S.source == "shot" -- a shot of the intro or a tool's: its own hour
	local f = S.forced
	local time = f.time or (if own then spec.time else nil) or R.time or "dusk"
	local weather = f.weather or (if own then "clear" else R.weather) or "clear"
	local mood = f.mood
	if mood == nil and not own then
		mood = R.mood
	end
	if mood == "none" or mood == false then
		mood = nil
	end
	local Md = mood and Plan.MOODS[mood]
	if Md and Md.time and not f.time then
		time = Md.time
	end
	local calm = f.calm
	if calm == nil then
		calm = (not S.cine) and R.calm == true
	end
	return {
		time = time,
		weather = weather,
		mood = mood,
		calm = calm,
		twists = if own then {} else (R.twists or {}),
		era = if own then "late" else (R.era or "late"),
		gy = if own then nil else R.gateYear,
		gates = if own then 1 else (R.gates or 0),
		hero = if own then true else (R.hero ~= false),
	}
end

-- everything to what it should be now (cut: at once, else by a glide and a fade)
local function apply(cut: boolean)
	if not S.ready then
		return
	end
	local L = lookNow()
	local o, d = compose(L)
	S.L = L
	S.target = o
	if cut or not S.cur then
		S.cur = table.clone(o)
	end
	S.lightDirty = true
	queue(d, cut)
	syncGates(L, d)
	syncSets(L, d)
	syncWeather(d)
	S.calmNow = L.calm
	focusPoints()
	-- the billboards (their words again at once: the era may have changed)
	for _, b in S.B.reg.billboards do
		b.override = d.billboard
	end
	S.boardTick = nil
end

-- ── stepping aside (the live city; a 3D stage) and coming back ──────────────
local function goAway(kind: string)
	S.away = kind
	S.jobs = {}
	giveBack(kind == "world")
	if S.rain then
		S.rain.Rate = 0
		S.snow.Rate = 0
	end
	if kind == "film" then
		-- (somebody else's place fills the screen: out of the picture as it is, whole, till that's over)
		pcall(function()
			S.root.Parent = nil
		end)
	elseif kind == "paused" then
		-- out of Workspace altogether (the live city's frames are its own), the Gates and sets dropped
		for _, g in S.gates do
			dropGate(g)
		end
		S.gates = {}
		for name, s in S.sets do
			Sets.drop(s.set)
			S.sets[name] = nil
		end
		pcall(function()
			S.root.Parent = nil
		end)
	end
end

-- ── taken down while you walk the live city (its 2,200-6,100 parts and their meshes freed: the
-- play-test's "walk the city crashes"), built again when you're back ──────────────────────
local function tearDown(): number
	local n = 0
	pcall(function()
		RunService:UnbindFromRenderStep("LifeSimSkyline")
	end)
	if S.root then
		pcall(function()
			for _, d in S.root:GetDescendants() do
				if d:IsA("BasePart") then
					n += 1
				end
			end
			S.root:Destroy()
		end)
	end
	S.root, S.B = nil, nil
	S.built, S.ready = false, false
	S.sets, S.gates, S.jobs = {}, {}, {}
	S.rain, S.snow, S.weatherHost = nil, nil, nil
	S.carParts, S.carCfs, S.gParts, S.gCfs = nil, nil, nil, nil
	S.away, S.areaKey = nil, nil
	S.torn = true
	return n
end

local function rebuild()
	if not S.torn or Skyline.paused then
		return
	end
	S.torn = false
	task.spawn(function()
		local t0 = os.clock()
		local ok, err = pcall(Skyline.build)
		if ok then
			print(string.format("[BitLeveling] backdrop: the menu's city is built again (%.1f s)", os.clock() - t0))
		else
			warn("[BitLeveling] backdrop: the menu's city couldn't be built again: " .. tostring(err))
		end
	end)
end

-- HunterLive: on while you walk the live city (the menu's city is taken down), off when you're back
function Skyline.setPaused(on: boolean)
	Skyline.paused = on == true
	if Skyline.paused then
		if S.ready and not S.torn then
			if S.away and S.away ~= "paused" then
				-- (under a 3D stage: its light given back first)
				S.away = nil
			end
			if S.away ~= "paused" then
				goAway("paused")
			end
			local n = tearDown()
			print(string.format("[BitLeveling] backdrop: the menu's city is taken down while you walk (%d parts freed)", n))
		end
	else
		rebuild()
	end
end

local function comeBack()
	local was = S.away
	S.away = nil
	if was == "paused" or was == "film" then
		pcall(function()
			S.root.Parent = Workspace
		end)
	end
	S.cutNow = true
	apply(true)
end

-- ── every frame ─────────────────────────────────────────────────────────────
local function move(parts: { BasePart }, cfs: { CFrame })
	if #parts == 0 then
		return
	end
	local ok = pcall(function()
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
	if not ok then
		for i, p in parts do
			p.CFrame = cfs[i]
		end
	end
end

-- the big screens' words (generic: no shop or brand names), and before the Gates, an ordinary city's
local BILLBOARD_TEXT = { "게이트 예보  오늘 맑음", "HUNTER NEWS", "마석 시세  ▲ 2.4%", "헌터 협회 안내", "GUILD QUARTER", "오늘도 안전하게", "GATE FORECAST: CLEAR" }
local BILLBOARD_BEFORE = { "오늘의 날씨  맑음", "CITY NEWS", "한강 불꽃 축제", "오늘도 안전하게", "WEATHER: CLEAR", "지하철 2호선 안내" }

local function animate(dt: number)
	local B, reg, d = S.B, S.B.reg, S.d or {}
	local t = S.t
	local night = d.night == true
	-- the traffic (a phone moves it every other frame)
	S.frameN = (S.frameN or 0) + 1
	if not S.lite or S.frameN % 2 == 0 then
		local step = if S.lite then dt * 2 else dt
		S.carParts = S.carParts or {}
		S.carCfs = S.carCfs or {}
		local parts, cfs = S.carParts, S.carCfs
		local n = 0
		for _, c in reg.cars do
			local l = reg.lanes[c.lane]
			if l then
				local speed = if d.stopTraffic then c.speed * 0.04 else c.speed
				c.t = (c.t + speed * step / l.len) % 1
				local pos = l.wa:Lerp(l.wb, c.t)
				l.dir = l.dir or (l.wb - l.wa).Unit
				n += 1
				parts[n] = c.p
				cfs[n] = CFrame.lookAt(pos, pos + l.dir)
			end
		end
		for i = #parts, n + 1, -1 do
			parts[i] = nil
			cfs[i] = nil
		end
		move(parts, cfs)
	end
	-- the subway over the girder bridge (in a tunnel either side of the river)
	local tl = reg.trainLine
	if tl and #reg.train > 0 then
		S.trainT = ((S.trainT or 0) + dt / 46) % 1
		local head = -1500 + S.trainT * 3000
		for _, e in reg.train do
			local z = head - (e.k - 1) * 37
			local y = if math.abs(z) < 340 then tl.y else -40
			e.car.CFrame = B:at(tl.x, y, z)
			e.band.CFrame = B:at(tl.x, y + 1, z)
		end
	end
	-- what flies
	local hub = Plan.ASSOC
	for i, h in reg.helis do
		local body, tail, rotor, red, beam = h.parts[1], h.parts[2], h.parts[3], h.parts[4], h.parts[5]
		local a = t * h.speed + h.phase
		local cx, cz, cy = hub.x, hub.z + 200, h.h
		local focus = S.heliFocus
		if focus and i <= 2 then
			local lf = S.frame:PointToObjectSpace(focus)
			cx, cz, cy = lf.X, lf.Z + 260, lf.Y + 40 * i
		end
		local pos = B:point(cx + math.cos(a) * h.r, cy + math.sin(t * 0.3 + i) * 12, cz + math.sin(a) * h.r * 0.6)
		local ahead = B:point(cx + math.cos(a + 0.05) * h.r, cy, cz + math.sin(a + 0.05) * h.r * 0.6)
		local cf = CFrame.lookAt(pos, V(ahead.X, pos.Y, ahead.Z)) * CFrame.Angles(math.rad(-6), 0, math.rad(8))
		local hidden = d.quiet == true
		body.CFrame = cf
		tail.CFrame = cf * CFrame.new(0, 0.7, 9.5)
		rotor.CFrame = cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, t * 30, math.rad(90))
		red.CFrame = cf * CFrame.new(0, -2.6, 1)
		local blink = (t * 1.2 + h.phase) % 1 < 0.25
		for _, p in { body, tail, rotor } do
			p.Transparency = if hidden then 1 elseif p == rotor then 0.55 else 0
		end
		red.Transparency = if hidden or not blink then 1 else 0
		if night and not hidden and (i == 1 or d.mood ~= nil) then
			local target = if S.view and S.view.focus then S.view.focus else B:point(hub.x, 0, hub.z + 300)
			local dir = (V(target.X, 0, target.Z) - V(pos.X, 0, pos.Z))
			dir = if dir.Magnitude > 1 then dir.Unit else V(0, 0, 1)
			local down = (dir * 0.5 + V(0, -1, 0)).Unit
			local mid = pos + down * 110
			beam.CFrame = CFrame.lookAt(mid, mid + down) * CFrame.Angles(0, math.rad(90), 0)
			beam.Transparency = 0.88
		else
			beam.Transparency = 1
		end
	end
	local droneAt = S.dronesAt or B:point(hub.x, hub.h + 40, hub.z + 60)
	for i, dr in reg.drones do
		local p = droneAt + V(math.cos(t * 0.45 + dr.phase) * 26, math.sin(t * 0.8 + dr.phase) * 5 + i * 1.5, math.sin(t * 0.45 + dr.phase) * 26)
		dr.parts[1].CFrame = CFrame.new(p)
		dr.parts[2].CFrame = CFrame.new(p - V(0, 0.6, 0))
		local hide = d.quiet == true or d.era == "before"
		dr.parts[1].Transparency = if hide then 1 else 0
		dr.parts[2].Transparency = if hide or (t * 2 + dr.phase) % 1 > 0.5 then 1 else 0
	end
	-- birds by day: a flock crossing the shot
	if S.cam then
		local cam = S.cam
		local look = (cam.at - cam.eye)
		local fwd = if look.Magnitude > 1 then look.Unit else V(0, 0, -1)
		local right = fwd:Cross(V(0, 1, 0))
		right = if right.Magnitude > 0.01 then right.Unit else V(1, 0, 0)
		local centre = cam.eye + fwd * 140 + V(0, 34, 0) + right * (((t * 9) % 360) - 180)
		local show = not night or d.time == "dawn"
		for _, b in reg.birds do
			local at = centre + right * b.off.X + V(0, b.off.Y, 0) + fwd * b.off.Z
			local flap = math.sin(t * 9 + b.phase * 5) * 0.7
			local base = CFrame.lookAt(at, at + right)
			b.parts[1].CFrame = base * CFrame.Angles(0, 0, flap) * CFrame.new(-1.1, 0, 0)
			b.parts[2].CFrame = base * CFrame.Angles(0, 0, -flap) * CFrame.new(1.1, 0, 0)
			b.parts[1].Transparency = if show then 0 else 1
			b.parts[2].Transparency = if show then 0 else 1
		end
	end
	-- aviation lights blinking after dark
	for _, e in reg.blinkers do
		local on = night and (t + e.phase) % 1.6 < 0.55
		if on ~= e.on then
			e.on = on
			e.p.Transparency = if on then 0 else 1
		end
	end
	-- the Association's searchlights sweeping the sky
	local beamsOn = night and d.era ~= "before" and not d.quiet
	for _, b in reg.beams do
		if beamsOn then
			local sway = math.sin(t * 0.22 + b.phase) * 0.42
			local tilt = 0.28 + math.sin(t * 0.31 + b.phase) * 0.1
			b.p.CFrame = b.root * CFrame.Angles(tilt, 0, sway * b.side) * CFrame.new(0, b.len / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
			b.p.Transparency = 0.86
		else
			b.p.Transparency = 1
		end
	end
	if reg.crystal and reg.crystalAt then
		reg.crystal.CFrame = reg.crystalAt * CFrame.Angles(0, t * 0.5, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45))
	end
	-- the impostor Gates turning
	for _, g in S.gates do
		if g.kind == "imp" then
			local o = g.obj
			o.angle += dt * o.spin
			S.gParts = S.gParts or {}
			S.gCfs = S.gCfs or {}
			table.clear(S.gParts)
			table.clear(S.gCfs)
			for i, p in o.parts do
				S.gParts[i] = p
				S.gCfs[i] = o.centre * CFrame.Angles(0, 0, o.angle * o.speeds[i]) * o.rel[i]
			end
			move(S.gParts, S.gCfs)
		end
	end
	-- the billboards change every few seconds
	if #reg.billboards > 0 and math.floor(t / 7) ~= S.boardTick then
		S.boardTick = math.floor(t / 7)
		local list = if d.era == "before" then BILLBOARD_BEFORE else BILLBOARD_TEXT
		for i, b in reg.billboards do
			b.label.Text = (d.era ~= "before" and b.override) or list[((S.boardTick + i * 3) % #list) + 1]
		end
	end
	-- the sets: sirens, fires, fireworks
	for _, s in S.sets do
		local set = s.set or {}
		for _, l in set.lights or {} do
			local want = if night then 0.9 else 0
			if l.Brightness ~= want then
				l.Brightness = want
			end
		end
		for _, e in set.sirens or {} do
			local on = math.floor(t * 2.8 + e.phase * 2) % 2 == 0
			e.p.Color = if on then e.a else e.b
		end
		for _, f in set.fires or {} do
			f.light.Brightness = 2.4 + math.sin(t * 13) * 0.6 + math.sin(t * 31) * 0.4
		end
		local fw = set.fireworks
		if fw and night and t >= (S.nextFirework or 0) then
			S.nextFirework = t + 0.9 + math.random() * 1.2
			local cols = { rgb(255, 220, 120), rgb(120, 200, 255), rgb(255, 130, 190), rgb(170, 255, 170) }
			fw.emitter.Color = ColorSequence.new(cols[math.random(1, #cols)], rgb(255, 255, 255))
			fw.host.CFrame = B:at(math.random(-700, 700), math.random(250, 380), math.random(-150, 40))
			fw.emitter:Emit(if S.lite then 30 else 70)
		end
	end
	-- lightning (a break, a boss, a Gate storm)
	if (d.lightning or 0) > 0 and math.random() < d.lightning * dt * 3 then
		S.flash = 1
		S.flashAgain = t + 0.12
	end
	if S.flashAgain and t >= S.flashAgain then
		S.flashAgain = nil
		S.flash = 0.8
	end
	if S.flash > 0.01 then
		S.flash *= math.exp(-dt * 14)
		S.lightDirty = true
	elseif S.flash > 0 then
		S.flash = 0
		S.lightDirty = true
	end
	-- the rain and the snow fall round the camera
	if S.weatherHost and S.cam then
		local fwd = (S.cam.at - S.cam.eye)
		fwd = if fwd.Magnitude > 1 then fwd.Unit else V(0, 0, -1)
		S.weatherHost.CFrame = CFrame.new(S.cam.eye + fwd * 60 + V(0, 70, 0))
	end
end

local function stepCamera(dt: number)
	local cam = Workspace.CurrentCamera
	local v = S.view
	if not cam or not v then
		return
	end
	S.vt += dt * (if S.calmNow then Plan.CALM.drift else 1)
	local eye, at, fov = pose(v, S.vt)
	local g = S.glide
	if g then
		g.t += dt
		local k = math.clamp(g.t / g.d, 0, 1)
		local s = k * k * (3 - 2 * k)
		eye = g.eye:Lerp(eye, s) + V(0, math.sin(math.pi * s) * g.lift, 0)
		at = g.at:Lerp(at, s)
		fov = g.fov + (fov - g.fov) * s
		if k >= 1 then
			S.glide = nil
		end
	end
	-- a tall narrow screen (a phone held up) keeps the shot's subject in the middle, wider
	local vp = viewport()
	local aspect = vp.X / math.max(1, vp.Y)
	if aspect < 1 then
		local k = math.clamp((1 - aspect) / 0.5, 0, 1)
		at = at:Lerp(v.focus, 0.75 * k)
		fov += 16 * k
	end
	S.cam = { eye = eye, at = at, fov = fov }
	-- a breath of handheld sway, and a shake when asked
	local sway = CFrame.Angles(math.sin(S.t * 0.37) * 0.0018, math.sin(S.t * 0.29) * 0.0024, 0)
	if S.shakeAmt > 0.01 then
		local m = S.shakeAmt * 0.012
		sway *= CFrame.Angles((math.random() - 0.5) * m, (math.random() - 0.5) * m, (math.random() - 0.5) * m * 0.5)
		S.shakeAmt *= math.exp(-dt * 5)
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(eye, at) * sway
	S.cutNow = false
end

local sinceUpdate=0
local function step(dt: number)
 sinceUpdate+=dt
 if not S.cine and not S.hold and sinceUpdate<1/24 then return end
 dt=math.min(sinceUpdate,.1)
 sinceUpdate=0
	local away = if Skyline.paused == true then "paused" elseif S.filming then "film" elseif Lighting:FindFirstChild("LifeSimWorldGrade") then "world" else nil
	if away == "paused" then
		-- (paused by the plain field, or while it was being built: taken down all the same.) The
		-- camera is never touched while paused: a rebuild still going when you walked back into
		-- the live city used to fall through to stepCamera here and hold the camera Scriptable on
		-- the menu's shot every frame, so the second walk showed the menu city, not your Hunter.
		if S.ready and not S.torn then
			task.defer(Skyline.setPaused, true)
		end
		return
	end
	if away ~= S.away and S.ready then
		if away then
			if S.away then
				comeBack()
			end
			goAway(away)
		else
			comeBack()
		end
	end
	if S.away then
		return
	end
	S.t += dt
	if S.hold then
		-- (a scene holds the camera: client/OpeningCutscene, client/TitleStage. The city, its light and
		-- its weather go on; only the shot is theirs)
		local ok, err = pcall(S.hold, dt)
		if not ok then
			S.hold = nil
			warn("[BitLeveling] a scene over the skyline broke: " .. tostring(err))
		end
	else
		stepCamera(dt)
	end
	if not S.ready then
		return
	end
	if S.lightDirty and S.cur and S.target then
		local done = settle(1 - math.exp(-dt * 1.4))
		writeLight()
		if done and S.flash == 0 then
			S.lightDirty = false
		end
	end
	S.runJobs(if S.lite then 190 else 600)
	animate(dt)
end

-- ── the API ─────────────────────────────────────────────────────────────────
local function isPhone(): boolean
	if Skyline.quality then
		return Skyline.quality == "lite"
	end
	local ok, phone = pcall(function()
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end)
	return ok and phone == true
end

-- the city turns to face the sunset: the skyline view looks a little right of where the sun goes
-- down (so the evening, and the morning, glow where the camera looks)
local function frameNow(): CFrame
	local dir = nil
	pcall(function()
		local saved = Lighting.ClockTime
		Lighting.ClockTime = Plan.TIMES.dusk.clock
		dir = Lighting:GetSunDirection()
		Lighting.ClockTime = saved
	end)
	local h = if dir then V(dir.X, 0, dir.Z) else V(-1, 0, 0)
	if h.Magnitude < 0.05 then
		h = V(-1, 0, 0)
	end
	local ahead = CFrame.Angles(0, -Plan.TURN, 0):VectorToWorldSpace(h.Unit)
	return CFrame.lookAt(Plan.ORIGIN, Plan.ORIGIN + ahead)
end

function Skyline.build(_districts: any?)
	if S.built then
		return
	end
	S.built = true
	local cam = Workspace.CurrentCamera
	while not cam do
		task.wait()
		cam = Workspace.CurrentCamera
	end
	S.lite = isPhone() or Skyline.quality~="full"
	S.frame = frameNow()
	S.B = Build.new(S.frame, S.lite, 1131)
	effects()
	local root = Instance.new("Folder")
	root.Name = "LifeSimSkyline"
	S.root = root
	-- the camera is on its first shot while the city goes up (out of sight until it's done)
	goTo(S.shotName or "skyline", true)
	RunService:BindToRenderStep("LifeSimSkyline", Enum.RenderPriority.Camera.Value + 1, step)
	S.B:city(root)
	S.B:billboards(root:FindFirstChild("City") or root)
	weatherParts()
	S.ready = true
	-- (walked back into the live city while this was going up: no light or camera of ours, and
	-- it comes straight down again)
	if Skyline.paused then
		task.defer(Skyline.setPaused, true)
		return
	end
	if S.filming then
		-- (a film is on in a place of its own: its light stays, and this waits for its end)
		S.away = "film"
		return
	end
	root.Parent = Workspace
	-- a life that was already waiting: straight to its view
	if S.area and not S.cine and S.source == "area" then
		S.areaKey = nil
		Skyline.setArea(S.area, true)
	else
		goTo(S.shotName or "skyline", true)
		apply(true)
	end
end

-- the view and the key of what a reading shows (a forced mood takes its own view)
local function spotOf(R: any): (string, string)
	local key = (R.key or "menu") .. "|" .. tostring(S.forced.mood) .. "|" .. tostring(S.forced.time) .. "|" .. tostring(S.forced.weather)
	local spot = R.spot
	if S.forced.mood and Plan.MOODS[S.forced.mood] then
		spot = Plan.MOODS[S.forced.mood].shot or spot
	end
	return spot, key
end

function Skyline.setArea(area: any, cut: boolean?)
	rebuild()
	area = area or {}
	S.area = area
	if area.life == nil and area.district == nil then
		S.R = if area.busy == true then MENU_CALM else nil
	else
		S.R = Plan.read(area)
	end
	if S.cine then
		return
	end
	S.source = "area"
	if not S.ready then
		return
	end
	local spot, key = spotOf(S.R or MENU_R)
	if key == S.areaKey then
		return
	end
	S.areaKey = key
	if spot ~= S.shotName then
		goTo(spot, cut == true)
	end
	apply(cut == true)
end

function Skyline.cinematic(on: boolean)
	rebuild()
	S.cine = on == true
	if not S.ready then
		return
	end
	if on then
		S.source = "shot"
		goTo("skyline", true)
		apply(true)
	else
		S.areaKey = nil
		if S.area then
			Skyline.setArea(S.area)
		else
			S.source = "area"
			goTo("skyline", false)
			apply(false)
		end
	end
end

function Skyline.shot(name: string, cut: boolean?)
	rebuild()
	S.source = "shot"
	S.areaKey = nil
	if not S.ready then
		S.shotName = resolve(name)
		return
	end
	goTo(name, cut == true)
	apply(cut == true)
end

function Skyline.shake(amount: number)
	S.shakeAmt = math.max(S.shakeAmt, tonumber(amount) or 0)
end

-- (tools, tests) an hour and a weather, whatever the life's (nil: the life's own again)
function Skyline.look(time: string?, weather: string?)
	S.forced.time = time
	S.forced.weather = weather
	S.areaKey = nil
	apply(false)
end

function Skyline.mood(name: string?)
	S.forced.mood = name
	S.areaKey = nil
	local Md = name and Plan.MOODS[name]
	if Md and Md.shot then
		goTo(Md.shot, true)
	end
	apply(true)
end

function Skyline.calm(on: boolean?)
	S.forced.calm = on
	apply(false)
end

-- a scene of our own over the city takes the camera (fn(dt), every frame; nil gives it back)
function Skyline.hold(fn: ((number) -> ())?)
	if fn then
		rebuild()
	end
	S.hold = fn
	if not fn then
		S.cutNow = true
	end
end
function Skyline.held(): boolean
	return S.hold ~= nil
end
-- a film in a place of its own (client/OpeningCutscene, on client/OpeningSet): the city steps out of the
-- picture, and neither its light nor its camera is touched here until it's told the film is over
function Skyline.film(on: boolean)
	if (S.filming == true) == on then
		return
	end
	S.filming = on
	if not S.ready or S.torn or Skyline.paused then
		return
	end
	if on and S.away ~= "film" then
		S.away = nil
		goAway("film")
	elseif not on and S.away == "film" then
		comeBack()
	end
end
-- a set that's up (nil while it's built), and places in the skyline's own studs
function Skyline.stage(name: string): any?
	local e = S.sets[name]
	return e and e.set
end
function Skyline.at(x: number, y: number, z: number, yaw: number?): CFrame
	return S.B:at(x, y, z, yaw)
end
function Skyline.point(x: number, y: number, z: number): Vector3
	return S.B:point(x, y, z)
end
function Skyline.isReady(): boolean
	return S.ready == true and S.away == nil and not S.torn
end
function Skyline.isLite(): boolean
	return S.lite == true
end

-- what it built, and what's live (tools/backdrop/scene --stats; the docs' budgets)
function Skyline.stats(): any
	local out: any = { quality = if S.lite then "lite" else "full", parts = 0, instances = 0, byFolder = {}, sets = {}, gates = {}, registry = {} }
	if S.root then
		for _, d in S.root:GetDescendants() do
			out.instances += 1
			if d:IsA("BasePart") then
				out.parts += 1
				local top = d
				while top.Parent and top.Parent ~= S.root do
					top = top.Parent
				end
				out.byFolder[top.Name] = (out.byFolder[top.Name] or 0) + 1
			end
		end
	end
	for name in S.sets do
		table.insert(out.sets, name)
	end
	table.sort(out.sets)
	for _, g in S.gates do
		table.insert(out.gates, g.kind .. ":" .. g.slot)
	end
	if S.B then
		for k, list in S.B.reg do
			if type(list) == "table" and #list > 0 then
				out.registry[k] = #list
			end
		end
	end
	out.shot = S.shotName
	out.look = S.L and { time = S.L.time, weather = S.L.weather, mood = S.L.mood, calm = S.L.calm, era = S.L.era } or nil
	return out
end

return Skyline
