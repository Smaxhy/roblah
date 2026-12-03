--[[
	COMBAT EFFECTS, THE CORE (BitLeveling): the layers every blow, skill and monster is drawn
	with in the live city and its dungeons, the camera's answer to them, and the statuses a
	Hunter carries. client/WeaponFx, client/SkillFx, client/CombatWorld, client/MonsterAnim and
	client/HunterLive draw through it.

	TEXTURES. Every effect is built from Roblox's own built-in particle textures, Beams and parts,
	and looks finished that way. The textures tools/vfx/make_textures.py draws (hit-sparks, crisp
	rings, slash trails, smoke/fire/explosion flipbooks, lightning, runes...) are used instead as
	soon as their image ids are in Hunter/VfxAssets.luau (0 = not yet): CombatFx.tex(name).

	THE LAYERS OF A BLOW (impact): a one-frame flare, a coloured core over a dark backing (so it
	reads on a bright street), a hit-spark, streaks that shoot out and stop, sparks that fall, a
	ring, smoke on a heavy one, the element's own flourish (embers, shards, arcs, a pull inward,
	bubbles, rays, rocks, droplets, leaves, runes, ripples) and a light that flares and dies.

	THE CAMERA (yours only; the 3D stage of client/UI/World3D keeps its own while it's up):
		CombatFx.shake(amount)  CombatFx.shakeAt(pos, amount, radius)   trauma-based noise shake
		CombatFx.punch(deg)     a field-of-view punch that springs back
		CombatFx.hitstop(sec)   your character's animations (and what you hit) hold for a few frames
		CombatFx.impactFrame("black"|"white")   CombatFx.tint(color, sec)   CombatFx.vignette(color, k)
	Applied after Roblox's camera and taken off again before its next update, so it never drifts.
	All of them, and every screen flash, follow the "Screen shake and flashes" setting (Kit.effects).

	THE FIGHT'S OWN MOMENTS (CombatFx.combat(d) draws the server's fx it knows): an elite's
	arrival and its aura by affix while it lives (armored glints, swift speed lines, vampiric red
	mist, volatile flicker: CombatFx.watchElites), chests bursting with coins and crystals, a
	boss calling its adds and lying open after a big move, a sealed Gate's red barrier, statuses
	taking hold (and worn: CombatFx.watchStatuses), a party member down, the duel's count-in.
	Traps' spikes, a volatile elite's burst and a boss's slam land where their marks were
	(CombatFx.trapSpikes, volatileBurst, slam: client/CombatWorld calls them).

	BUDGETS (phones first): the "3D fight effects" setting (Fx3D.scale / Fx3D.lights: Lite draws
	fewer particles and no flashing lights); particles emitted in the last half second are counted
	and every count shrinks as that climbs past ~1800 a second (700 on a phone); effects past 250
	studs from the camera aren't drawn, past 140 they're halved. One-shot particles come from
	pooled emitter banks (at most 64, least recently used goes); flare lights from a pool of 8 (3
	on a phone, none on Lite); slash arcs, bolts and parts from pools; one Heartbeat drives every
	animation. Nothing collides, is queried or touched, and everything is reused or destroyed.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local CombatFx = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- ── where things go ──────────────────────────────────────────────────────────
local ctx: any = { root = nil, me = nil }
function CombatFx.init(opts: any)
	for k, v in opts or {} do
		ctx[k] = v
	end
end

local function rootFolder(): Instance?
	if ctx.root then
		local ok, alive = pcall(function()
			return ctx.root.Parent ~= nil
		end)
		if ok and alive then
			return ctx.root
		end
	end
	local ok, f = pcall(function()
		local found = Workspace:FindFirstChild("CombatFx")
		if not found then
			found = Instance.new("Folder")
			found.Name = "CombatFx"
			found.Parent = Workspace
		end
		return found
	end)
	return if ok then f else nil
end

local poolFolder: Instance? = nil
local function pool(): Instance?
	if poolFolder then
		local ok, alive = pcall(function()
			return poolFolder.Parent ~= nil
		end)
		if ok and alive then
			return poolFolder
		end
	end
	local parent = rootFolder()
	if not parent then
		return nil
	end
	local ok, f = pcall(function()
		local p = Instance.new("Folder")
		p.Name = "CombatFxPool"
		p.Parent = parent
		return p
	end)
	poolFolder = if ok then f else nil
	return poolFolder
end

-- ── the settings: Kit.effects (shake and flashes), Fx3D (the 3D effects' quality) ──────
local mods: { [string]: any } = {}
local function ui(name: string): any
	local m = mods[name]
	if m == nil then
		local ok, got = pcall(function()
			local folder = script.Parent:FindFirstChild("UI")
			local mod = folder and folder:FindFirstChild(name)
			return if mod then require(mod) else nil
		end)
		m = if ok and got then got else false
		mods[name] = m
	end
	return if m then m else nil
end
local function sibling(name: string): any
	local key = "_" .. name
	local m = mods[key]
	if m == nil then
		local ok, got = pcall(function()
			local mod = script.Parent:FindFirstChild(name)
			return if mod then require(mod) else nil
		end)
		m = if ok and got then got else false
		mods[key] = m
	end
	return if m then m else nil
end

local Q = { scale = 1, lights = true, effects = true, mobile = false }
local qAt = -10
local function quality(): any
	local now = os.clock()
	if now - qAt < 0.5 then
		return Q
	end
	qAt = now
	local Kit = ui("Kit")
	local Fx3D = ui("Fx3D")
	Q.effects = not (Kit and Kit.effects == false)
	Q.scale = (Fx3D and tonumber(Fx3D.scale)) or 1
	Q.lights = not (Fx3D and Fx3D.lights == false)
	if Fx3D and Fx3D.quality == "flat" then
		Q.scale, Q.lights = math.min(Q.scale, 0.45), false
	end
	local okM, mobile = pcall(function()
		return UserInputService.TouchEnabled == true and UserInputService.KeyboardEnabled ~= true
	end)
	Q.mobile = okM and mobile == true
	return Q
end
CombatFx.quality = quality
-- (read the settings again now: they changed)
function CombatFx.refresh()
	qAt = -10
end

-- ── the budget: particles in the last moment, distance from the camera ─────────────
local spent = { n = 0, t = os.clock() }
local function decay()
	local now = os.clock()
	local dt = now - spent.t
	if dt > 0 then
		spent.n *= 0.5 ^ (dt / 0.5)
		spent.t = now
	end
end
local function camPos(): Vector3?
	local ok, p = pcall(function()
		return Workspace.CurrentCamera.CFrame.Position
	end)
	return if ok and typeof(p) == "Vector3" then p else nil
end
-- how much of an effect at `pos` to draw (0 = none)
local function share(pos: Vector3?): number
	local q = quality()
	decay()
	local cap = if q.mobile then 700 else 1800
	local k = q.scale * (if q.mobile then 0.75 else 1)
	local rate = spent.n * 2 -- (a half-second's worth, per second)
	if rate > cap * 0.6 then
		k *= math.clamp(1.6 - rate / cap, 0.3, 1)
	end
	local eye = pos and camPos()
	if eye then
		local d = (eye - (pos :: Vector3)).Magnitude
		if d > 250 then
			return 0
		elseif d > 140 then
			k *= 0.5
		end
	end
	return k
end
CombatFx.share = share
local function n(count: number, k: number): number
	if count <= 0 or k <= 0 then
		return 0
	end
	return math.max(1, math.floor(count * k + 0.5))
end

-- ── textures ────────────────────────────────────────────────────────────────
local okAssets, Assets = pcall(function()
	return require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("VfxAssets"))
end)
local IDS: { [string]: number } = if okAssets and type(Assets) == "table" and type(Assets.textures) == "table" then Assets.textures else {}
local P = "rbxasset://textures/particles/"
-- Roblox's own particle textures (the ones the game already relies on)
local BUILTIN = {
	glow = P .. "explosion01_implosion_main.dds", -- a soft round glow
	ring = P .. "explosion01_shockwave_main.dds", -- a soft ring
	core = P .. "explosion01_core_main.dds", -- a fiery puff
	smoke = P .. "smoke_main.dds",
	sparkle = P .. "sparkles_main.dds", -- a four-point star
	fire = P .. "fire_main.dds",
	sparks = P .. "fire_sparks_main.dds",
	vortex = P .. "forcefield_vortex_main.dds", -- a thin ring of dots
}
CombatFx.BUILTIN = BUILTIN
-- each generated texture: its built-in stand-in (fb), and how it plays (flipbooks)
local TEX: { [string]: any } = {
	glow = { fb = "glow" }, dot = { fb = "glow" }, flare = { fb = "sparkle" }, burst = { fb = "sparkle" },
	ring = { fb = "ring" }, ring_soft = { fb = "ring" }, slash = {}, slash_trail = {}, trail = {},
	streak = { fb = "glow" }, spark = { fb = "sparks" }, ember = { fb = "sparks" },
	smoke = { fb = "smoke", flip = "Grid4x4" }, dust = { fb = "smoke" },
	fire = { fb = "fire", flip = "Grid4x4", loop = true }, explosion = { fb = "core", flip = "Grid4x4" },
	lightning = {}, arc = {}, shard = { fb = "sparkle" }, flake = { fb = "sparkle" },
	magic_circle = {}, glyph_ring = { fb = "vortex" }, crack = {}, scorch = {}, swirl = { fb = "vortex" },
	vortex = { fb = "vortex" }, rays = { fb = "sparkle" }, bubble = { fb = "ring" }, drip = { fb = "glow" },
	leaf = {}, plus = { fb = "sparkle" }, hex = { fb = "vortex" }, web = {}, star = { fb = "sparkle" },
	beam_energy = {},
}
CombatFx.TEX = TEX
-- the texture to use for a name: the published one, else its built-in stand-in (nil: none,
-- draw it another way). Also says whether it is the generated one.
function CombatFx.tex(name: string): (string?, boolean)
	local id = tonumber(IDS[name])
	if id and id > 0 then
		return "rbxassetid://" .. math.floor(id), true
	end
	local t = TEX[name]
	if t and t.fb then
		return BUILTIN[t.fb], false
	end
	return BUILTIN[name], false
end
function CombatFx.has(name: string): boolean
	local id = tonumber(IDS[name])
	return id ~= nil and id > 0
end
local tex, has = CombatFx.tex, CombatFx.has

-- ── element colours (Hunter/Abilities' elements, and the weapons' "none") ─────────────
local PAL: { [string]: any } = {
	physical = { core = Color3.fromRGB(235, 240, 255), glow = Color3.fromRGB(255, 236, 200), dark = Color3.fromRGB(90, 96, 110) },
	fire = { core = Color3.fromRGB(255, 120, 40), glow = Color3.fromRGB(255, 214, 120), dark = Color3.fromRGB(120, 30, 10) },
	frost = { core = Color3.fromRGB(140, 210, 255), glow = Color3.fromRGB(225, 248, 255), dark = Color3.fromRGB(40, 90, 160) },
	lightning = { core = Color3.fromRGB(140, 180, 255), glow = Color3.fromRGB(240, 246, 255), dark = Color3.fromRGB(50, 60, 160) },
	wind = { core = Color3.fromRGB(150, 255, 210), glow = Color3.fromRGB(230, 255, 245), dark = Color3.fromRGB(50, 140, 110) },
	earth = { core = Color3.fromRGB(214, 160, 90), glow = Color3.fromRGB(255, 220, 160), dark = Color3.fromRGB(96, 70, 44) },
	water = { core = Color3.fromRGB(70, 170, 255), glow = Color3.fromRGB(200, 236, 255), dark = Color3.fromRGB(20, 60, 140) },
	holy = { core = Color3.fromRGB(255, 226, 140), glow = Color3.fromRGB(255, 252, 230), dark = Color3.fromRGB(200, 140, 50) },
	void = { core = Color3.fromRGB(150, 80, 240), glow = Color3.fromRGB(220, 190, 255), dark = Color3.fromRGB(24, 8, 44) },
	venom = { core = Color3.fromRGB(130, 230, 70), glow = Color3.fromRGB(214, 255, 170), dark = Color3.fromRGB(40, 90, 30) },
	life = { core = Color3.fromRGB(110, 230, 120), glow = Color3.fromRGB(220, 255, 200), dark = Color3.fromRGB(40, 110, 50) },
	mana = { core = Color3.fromRGB(90, 160, 255), glow = Color3.fromRGB(210, 230, 255), dark = Color3.fromRGB(30, 50, 140) },
	sound = { core = Color3.fromRGB(230, 200, 255), glow = Color3.fromRGB(250, 240, 255), dark = Color3.fromRGB(90, 70, 130) },
}
PAL.none = PAL.physical
PAL.shadow = PAL.void
PAL.poison = PAL.venom
PAL.ice = PAL.frost
CombatFx.PAL = PAL
function CombatFx.palette(element: string?): any
	return PAL[element or "physical"] or PAL.physical
end
-- the element a colour most likely is (the monsters' specials send only a colour)
function CombatFx.elementOfColor(c: Color3?): string
	if typeof(c) ~= "Color3" then
		return "physical"
	end
	local h, s, v = (c :: Color3):ToHSV()
	if v < 0.3 then
		return "void"
	elseif s < 0.18 then
		return "physical"
	end
	local deg = h * 360
	if deg < 42 or deg >= 345 then
		return if s < 0.5 and v < 0.75 then "earth" else "fire"
	elseif deg < 75 then
		return if s > 0.45 and v > 0.8 then "venom" else "earth"
	elseif deg < 150 then
		return "venom"
	elseif deg < 205 then
		return "frost"
	elseif deg < 250 then
		return "mana"
	elseif deg < 300 then
		return "void"
	end
	return "sound"
end

-- ── small helpers ─────────────────────────────────────────────────────────────
local function ns(points: any): NumberSequence
	if type(points) == "number" then
		return NumberSequence.new(points)
	end
	if typeof(points) == "NumberSequence" then
		return points
	end
	local kps = {}
	for _, p in points do
		table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kps)
end
local function cs(a: any, b: Color3?): ColorSequence
	if typeof(a) == "ColorSequence" then
		return a
	end
	return if b then ColorSequence.new(a, b) else ColorSequence.new(a)
end
local function nr(a: number, b: number?): NumberRange
	return NumberRange.new(math.min(a, b or a), math.max(a, b or a))
end
CombatFx.ns, CombatFx.cs, CombatFx.nr = ns, cs, nr

local function newPart(props: any, parent: Instance?): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	if props.Shape then
		p.Shape = props.Shape
	end
	for k, v in props do
		if k ~= "Shape" then
			(p :: any)[k] = v
		end
	end
	if parent then
		p.Parent = parent
	end
	return p
end
CombatFx.newPart = newPart

-- ── one clock for every animation ─────────────────────────────────────────────────
local jobs: { any } = {}
local clocking = false
local function stepJobs(dt: number)
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		j.t += dt
		local k = math.clamp(j.t / j.d, 0, 1)
		local ok = pcall(j.f, k, dt)
		if k >= 1 or not ok then
			table.remove(jobs, i)
			if j.done then
				pcall(j.done)
			end
		end
	end
end
-- run f(k, dt) for k from 0 to 1 over `d` seconds, then done()
local function animate(d: number, f: (number, number) -> (), done: (() -> ())?)
	if not clocking then
		clocking = true
		pcall(function()
			RunService.Heartbeat:Connect(stepJobs)
		end)
	end
	if #jobs >= 500 then
		-- (never more than this at once: the oldest finishes now)
		local old = table.remove(jobs, 1)
		if old and old.done then
			pcall(old.done)
		end
	end
	table.insert(jobs, { t = 0, d = math.max(1e-3, d), f = f, done = done })
end
CombatFx.animate = animate
CombatFx.jobs = jobs
CombatFx.stepJobs = stepJobs -- (tests drive the clock)

local function later(t: number, f: () -> ())
	task.delay(t, function()
		pcall(f)
	end)
end

-- ── emitters ────────────────────────────────────────────────────────────────
-- o: { tex, color, size, transp, life, speed, spread, accel, drag, rot, spin, light, bright, z,
--      orient = "vpar" | "vperp" | "up", dirn, locked, lit, timeScale, squash, shape, rate, flip }
local function makeEmitter(parent: Instance, o: any): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Enabled = o.rate ~= nil and o.rate > 0
	pe.Rate = o.rate or 0
	local texture, generated = tex(o.tex or "glow")
	pe.Texture = texture or BUILTIN.sparkle
	local t = TEX[o.tex or ""]
	if generated and t and t.flip then
		pcall(function()
			pe.FlipbookLayout = Enum.ParticleFlipbookLayout[t.flip]
			pe.FlipbookMode = if t.loop then Enum.ParticleFlipbookMode.Loop else Enum.ParticleFlipbookMode.OneShot
			pe.FlipbookFramerate = nr(t.loop and 24 or 16)
			pe.FlipbookStartRandom = t.loop == true
		end)
	end
	pe.Color = cs(o.color or WHITE)
	pe.LightEmission = o.light or 1
	pe.LightInfluence = o.lit or 0
	pe.Size = ns(o.size or 1)
	pe.Transparency = ns(o.transp or { { 0, 0 }, { 1, 1 } })
	local life = o.life or { 0.3, 0.6 }
	pe.Lifetime = nr(life[1], life[2])
	local speed = o.speed or { 0.001, 0.001 }
	pe.Speed = nr(speed[1], speed[2])
	pe.SpreadAngle = Vector2.new(o.spread or 0, o.spread or 0)
	pe.Acceleration = o.accel or Vector3.zero
	pe.Drag = o.drag or 0
	local rot = o.rot or { 0, 360 }
	pe.Rotation = nr(rot[1], rot[2])
	local spin = o.spin or { 0, 0 }
	pe.RotSpeed = nr(spin[1], spin[2])
	pe.EmissionDirection = o.dirn or Enum.NormalId.Top
	pe.LockedToPart = o.locked == true
	pe.ZOffset = o.z or 0
	pe.Brightness = o.bright or 1
	if o.timeScale then
		pe.TimeScale = o.timeScale
	end
	if o.squash then
		pe.Squash = ns(o.squash)
	end
	if o.orient == "vpar" then
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
	elseif o.orient == "vperp" then
		pe.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif o.orient == "up" then
		pe.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	end
	if o.shape then
		pe.Shape = o.shape
		pe.ShapeStyle = o.shapeStyle or Enum.ParticleEmitterShapeStyle.Volume
		if o.inward then
			pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		end
	end
	pe.Parent = parent
	return pe
end
CombatFx.makeEmitter = makeEmitter

-- PRESETS: one-shot particles, by name: fn(color, s) -> emitter options. `s` is the effect's
-- size (1 = an ordinary blow). Built-in textures by default, the generated ones when published.
local PRESET: { [string]: (Color3, number) -> any } = {}
PRESET.flare = function(c, s)
	return { tex = "flare", color = WHITE:Lerp(c, 0.15), life = { 0.07, 0.11 }, light = 1, bright = 7, z = 3,
		size = { { 0, s * 0.8 }, { 0.3, s * 2.6 }, { 1, s * 3 } }, transp = { { 0, 0 }, { 1, 1 } } }
end
PRESET.core = function(c, s)
	return { tex = "glow", color = c, life = { 0.12, 0.18 }, bright = 4, z = 1,
		size = { { 0, s * 1.1 }, { 0.25, s * 2 }, { 1, s * 2.2 } }, transp = { { 0, 0 }, { 0.6, 0.15 }, { 1, 1 } } }
end
PRESET.hot = function(_c, s)
	return { tex = "glow", color = WHITE, life = { 0.06, 0.1 }, bright = 10, z = 2,
		size = { { 0, s * 0.6 }, { 1, s * 1.1 } }, transp = { { 0, 0 }, { 1, 1 } } }
end
PRESET.backing = function(_c, s)
	return { tex = "glow", color = BLACK, life = { 0.28, 0.28 }, light = 0, z = -1,
		size = { { 0, s * 2.4 }, { 1, s * 3.4 } }, transp = { { 0, 0.5 }, { 1, 1 } } }
end
PRESET.burst = function(c, s)
	if has("burst") then
		return { tex = "burst", color = cs(WHITE, c), life = { 0.12, 0.16 }, bright = 5, z = 2,
			size = { { 0, s * 1.2 }, { 0.35, s * 3.4 }, { 1, s * 3.8 } }, transp = { { 0, 0 }, { 0.5, 0.1 }, { 1, 1 } } }
	end
	-- (the built-in: a big four-point star, turned, over a fiery puff)
	return { tex = "core", color = cs(WHITE, c), life = { 0.12, 0.18 }, bright = 5, z = 1.5,
		size = { { 0, s * 1 }, { 0.3, s * 2.6 }, { 1, s * 2.9 } }, transp = { { 0, 0 }, { 0.5, 0.2 }, { 1, 1 } } }
end
PRESET.star = function(c, s)
	return { tex = "flare", color = cs(WHITE, c), life = { 0.16, 0.22 }, bright = 6, z = 2.5, spin = { -90, 90 },
		size = { { 0, s * 1.5 }, { 0.2, s * 4.2 }, { 1, 0 } }, transp = { { 0, 0 }, { 1, 0.3 } } }
end
PRESET.ring = function(c, s)
	return { tex = "ring", color = c, life = { 0.3, 0.34 }, bright = 2.5, z = 0.5,
		size = { { 0, s * 0.6 }, { 0.4, s * 2.8 }, { 1, s * 3.5 } }, transp = { { 0, 0 }, { 1, 1 } } }
end
PRESET.streaks = function(c, s)
	local gen = has("streak")
	return { tex = "streak", color = cs(c:Lerp(WHITE, 0.4), c), life = { 0.16, 0.3 }, speed = { 45 * s, 110 * s }, spread = 180, drag = 11,
		orient = "vpar", bright = 6, z = 2, squash = if gen then nil else { { 0, 3.2 }, { 1, 1.4 } },
		size = if gen then { { 0, s * 1.6 }, { 1, 0 } } else { { 0, s * 0.42 }, { 1, 0 } } }
end
PRESET.jet = function(c, s) -- streaks thrown one way (the attachment's front), a blow's follow-through
	local o = PRESET.streaks(c, s)
	o.spread = 38
	o.dirn = Enum.NormalId.Front
	return o
end
PRESET.sparks = function(c, s)
	return { tex = "spark", color = cs(c:Lerp(Color3.fromRGB(255, 244, 214), 0.5), c), life = { 0.4, 0.85 }, speed = { 12 * s, 38 * s }, spread = 180, drag = 4,
		accel = Vector3.new(0, -30, 0), bright = 3.5, z = 1, size = { { 0, 0.32 * math.sqrt(s) }, { 1, 0 } } }
end
PRESET.metal = function(c, s) -- a guard's sparks: fast, bright, falling
	return { tex = "spark", color = cs(WHITE, c), life = { 0.25, 0.55 }, speed = { 30 * s, 60 * s }, spread = 50, drag = 5, dirn = Enum.NormalId.Front,
		accel = Vector3.new(0, -50, 0), orient = "vpar", squash = { { 0, 2.5 }, { 1, 1 } }, bright = 6, z = 2, size = { { 0, 0.36 }, { 1, 0 } } }
end
PRESET.smoke = function(c, s)
	return { tex = "smoke", color = c, light = 0, lit = 1, life = { 0.9, 1.4 }, speed = { 6 * s, 14 * s }, spread = 180, drag = 5,
		accel = Vector3.new(0, 2, 0), spin = { -30, 30 }, timeScale = 0.85, size = { { 0, s * 1.2 }, { 1, s * 2.6 } }, transp = { { 0, 0.45 }, { 1, 1 } } }
end
PRESET.dust = function(c, s)
	return { tex = "dust", color = c, light = 0, lit = 1, life = { 0.6, 1.1 }, speed = { 5 * s, 12 * s }, spread = 80, drag = 5,
		accel = Vector3.new(0, -2, 0), spin = { -20, 20 }, size = { { 0, s * 1 }, { 1, s * 2.8 } }, transp = { { 0, 0.4 }, { 1, 1 } } }
end
PRESET.groundRing = function(c, s)
	return { tex = "ring", color = c, life = { 0.42, 0.46 }, orient = "vperp", bright = 3, z = 0.2,
		size = { { 0, s * 0.3 }, { 0.5, s * 1.7 }, { 1, s * 2 } }, transp = { { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } } }
end
PRESET.groundGlow = function(c, s)
	return { tex = "glow", color = c, life = { 0.35, 0.4 }, orient = "vperp", bright = 2,
		size = { { 0, s * 0.8 }, { 1, s * 2 } }, transp = { { 0, 0.25 }, { 1, 1 } } }
end
PRESET.dustRing = function(c, s)
	if has("ring_soft") then
		return { tex = "ring_soft", color = c, light = 0, lit = 1, life = { 0.7, 0.8 }, orient = "vperp",
			size = { { 0, s * 0.5 }, { 0.4, s * 2.2 }, { 1, s * 2.8 } }, transp = { { 0, 0.15 }, { 1, 1 } } }
	end
	return { tex = "smoke", color = c, light = 0, lit = 1, life = { 0.6, 1 }, speed = { 14 * s, 22 * s }, spread = 88, drag = 7,
		accel = Vector3.new(0, -6, 0), spin = { -30, 30 }, size = { { 0, s * 0.8 }, { 1, s * 2.2 } }, transp = { { 0, 0.35 }, { 1, 1 } } }
end
PRESET.embers = function(c, s)
	return { tex = "ember", color = cs(Color3.fromRGB(255, 230, 160), c), life = { 0.7, 1.4 }, speed = { 3 * s, 9 * s }, spread = 70, drag = 1.5,
		accel = Vector3.new(0, 9, 0), bright = 3, size = { { 0, 0.3 }, { 1, 0 } } }
end
PRESET.flame = function(c, s)
	return { tex = "fire", color = cs(Color3.fromRGB(255, 220, 150), c), life = { 0.35, 0.65 }, speed = { 3 * s, 7 * s }, spread = 50,
		accel = Vector3.new(0, 10, 0), bright = 2.5, spin = { -60, 60 }, size = { { 0, s * 1.2 }, { 0.5, s * 1.6 }, { 1, s * 0.4 } }, transp = { { 0, 0.15 }, { 1, 1 } } }
end
PRESET.fireball = function(c, s)
	return { tex = "explosion", color = cs(Color3.fromRGB(255, 240, 200), c), life = { 0.45, 0.6 }, speed = { 2 * s, 5 * s }, spread = 180, drag = 3,
		bright = 3, spin = { -40, 40 }, size = { { 0, s * 1.4 }, { 0.4, s * 2.6 }, { 1, s * 3 } }, transp = { { 0, 0 }, { 0.7, 0.3 }, { 1, 1 } } }
end
PRESET.mist = function(c, s)
	return { tex = "smoke", color = c, light = 0.35, lit = 0.4, life = { 0.8, 1.3 }, speed = { 2 * s, 5 * s }, spread = 180, drag = 3,
		spin = { -20, 20 }, size = { { 0, s * 1.2 }, { 1, s * 3.2 } }, transp = { { 0, 0.55 }, { 1, 1 } } }
end
PRESET.shards = function(c, s)
	return { tex = "shard", color = cs(WHITE, c), life = { 0.4, 0.75 }, speed = { 14 * s, 26 * s }, spread = 75, drag = 2,
		accel = Vector3.new(0, -34, 0), bright = 3, spin = { -300, 300 }, size = { { 0, 0.7 * s }, { 1, 0.2 } } }
end
PRESET.flakes = function(c, s)
	return { tex = "flake", color = cs(WHITE, c), life = { 0.8, 1.4 }, speed = { 2 * s, 6 * s }, spread = 180, drag = 2,
		accel = Vector3.new(0, -3, 0), bright = 2, spin = { -90, 90 }, size = { { 0, 0.45 }, { 1, 0 } } }
end
PRESET.inward = function(c, s) -- motes drawn into a point (void, a heavy blow winding up)
	return { tex = "glow", color = cs(c, WHITE), life = { 0.3, 0.36 }, speed = { 8 * s, 10 * s }, spread = 0, bright = 4, z = 1, box = 6 * s,
		shape = Enum.ParticleEmitterShape.Sphere, shapeStyle = Enum.ParticleEmitterShapeStyle.Surface, inward = true,
		size = { { 0, 0.5 * s }, { 1, 0.05 } }, transp = { { 0, 0.4 }, { 0.3, 0 }, { 1, 0 } } }
end
PRESET.motes = function(c, s)
	return { tex = "dot", color = cs(WHITE, c), life = { 0.8, 1.4 }, speed = { 2 * s, 5 * s }, spread = 60, drag = 1,
		accel = Vector3.new(0, 4, 0), bright = 3, size = { { 0, 0.1 }, { 0.3, 0.42 * s }, { 1, 0 } } }
end
PRESET.bubbles = function(c, s)
	return { tex = "bubble", color = cs(WHITE, c), life = { 0.6, 1.1 }, speed = { 2 * s, 5 * s }, spread = 60, drag = 2,
		accel = Vector3.new(0, 5, 0), bright = 1.5, light = 0.6, size = { { 0, 0.2 }, { 0.3, 0.55 * s }, { 0.9, 0.6 * s }, { 1, 0.8 * s } }, transp = { { 0, 0.2 }, { 0.85, 0.3 }, { 1, 1 } } }
end
PRESET.drips = function(c, s)
	return { tex = "drip", color = c, life = { 0.45, 0.8 }, speed = { 1, 4 }, spread = 40, accel = Vector3.new(0, -34, 0),
		orient = "up", bright = 2, light = 0.6, squash = if has("drip") then nil else { { 0, 0.6 }, { 1, 0.4 } },
		size = { { 0, 0.32 * s }, { 1, 0.18 * s } }, transp = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } } }
end
PRESET.rays = function(c, s)
	return { tex = "rays", color = cs(WHITE, c), life = { 0.3, 0.4 }, bright = 4, z = 1, spin = { -30, 30 },
		size = { { 0, s * 1 }, { 0.3, s * 4 }, { 1, s * 4.6 } }, transp = { { 0, 0.1 }, { 1, 1 } } }
end
PRESET.swirl = function(c, s)
	return { tex = "swirl", color = c, life = { 0.4, 0.5 }, bright = 2.5, spin = { 300, 420 },
		size = { { 0, s * 1 }, { 1, s * 3.6 } }, transp = { { 0, 0.1 }, { 1, 1 } } }
end
PRESET.vortex = function(c, s)
	return { tex = "vortex", color = c, life = { 0.45, 0.5 }, bright = 2, spin = { -360, -260 }, light = if has("vortex") then 0.6 else 1,
		size = { { 0, s * 3.4 }, { 1, s * 0.4 } }, transp = { { 0, 0.4 }, { 0.3, 0 }, { 1, 0.3 } } }
end
PRESET.runes = function(c, s)
	return { tex = "glyph_ring", color = c, life = { 0.6, 0.7 }, orient = "vperp", bright = 3, spin = { 40, 70 },
		size = { { 0, s * 1.8 }, { 0.2, s * 3 }, { 1, s * 3.2 } }, transp = { { 0, 0.6 }, { 0.2, 0 }, { 1, 1 } } }
end
PRESET.leaves = function(c, s)
	return { tex = if has("leaf") then "leaf" else "flare", color = cs(c, WHITE:Lerp(c, 0.6)), life = { 0.8, 1.3 }, speed = { 4 * s, 9 * s }, spread = 70, drag = 2.5,
		accel = Vector3.new(0, -2, 0), bright = 1.6, light = 0.5, spin = { -200, 200 }, size = { { 0, 0.5 }, { 1, 0.3 } } }
end
PRESET.plus = function(c, s)
	return { tex = "plus", color = cs(WHITE, c), life = { 0.8, 1.2 }, speed = { 2 * s, 4 * s }, spread = 50, accel = Vector3.new(0, 3, 0),
		orient = "up", bright = 3, size = { { 0, 0.1 }, { 0.25, 0.6 * s }, { 1, 0 } } }
end
PRESET.hex = function(c, s)
	return { tex = "hex", color = c, life = { 0.3, 0.34 }, bright = 3, z = 1,
		size = { { 0, s * 1.8 }, { 0.35, s * 3.3 }, { 1, s * 3.6 } }, transp = { { 0, 0.05 }, { 1, 1 } } }
end
PRESET.ash = function(c, s) -- a dying monster coming apart: flecks rising and drifting
	return { tex = "ember", color = cs(WHITE:Lerp(c, 0.4), c), life = { 0.9, 1.6 }, speed = { 1, 4 }, spread = 180, drag = 1.2,
		accel = Vector3.new(0, 6, 0), bright = 2.5, light = 0.8, spin = { -90, 90 }, box = 1.5 * s,
		shape = Enum.ParticleEmitterShape.Sphere, size = { { 0, 0.35 * s }, { 1, 0 } } }
end
CombatFx.PRESET = PRESET

-- ── banks: pooled emitters, one per (preset, colour, size) ────────────────────────────
local banks: { [string]: any } = {}
local bankCount = 0
local MAX_BANKS = 64
local function ckey(c: Color3): string
	return string.format("%x%x%x", math.floor(c.R * 15 + 0.5), math.floor(c.G * 15 + 0.5), math.floor(c.B * 15 + 0.5))
end
local function sq(s: number): number
	-- sizes in half-octave steps, so a bank is shared by every effect of about that size
	return 2 ^ (math.floor(math.log(math.max(0.05, s), 2) * 2 + 0.5) / 2)
end
local function bankFor(name: string, color: Color3, s: number): any?
	local qs = sq(s)
	local key = name .. "|" .. ckey(color) .. "|" .. qs
	local b = banks[key]
	if b then
		b.used = os.clock()
		return b
	end
	local pf = pool()
	local make = PRESET[name]
	if not pf or not make then
		return nil
	end
	if bankCount >= MAX_BANKS then
		local oldKey, oldUsed = nil, math.huge
		for k, v in banks do
			if v.used < oldUsed then
				oldKey, oldUsed = k, v.used
			end
		end
		if oldKey then
			local old = banks[oldKey]
			banks[oldKey] = nil
			bankCount -= 1
			-- (its particles finish first)
			later(3, function()
				old.part:Destroy()
			end)
		end
	end
	local ok, built = pcall(function()
		local o = make(color, qs)
		-- (a preset that emits from a volume says how big: the bank's part is that size)
		local part = newPart({ Name = "Bank_" .. name, Transparency = 1, Size = Vector3.one * (o.box or 0.4) }, pf)
		local att = Instance.new("Attachment")
		att.Parent = part
		local pe = makeEmitter(if o.shape then part else att, o)
		return { part = part, pe = pe, used = os.clock() }
	end)
	if not ok then
		return nil
	end
	banks[key] = built
	bankCount += 1
	return built
end
-- emit `count` particles of a preset at a CFrame (its -Z is "front" for jets), coloured, sized
local function emitAt(name: string, at: any, count: number, color: Color3?, s: number?)
	if count <= 0 then
		return
	end
	local cf = if typeof(at) == "CFrame" then at else CFrame.new(at :: Vector3)
	local b = bankFor(name, color or WHITE, s or 1)
	if not b then
		return
	end
	pcall(function()
		b.part.CFrame = cf
		b.pe:Emit(count)
	end)
	spent.n += count
end
CombatFx.emitAt = emitAt
-- the same, as many as the budget allows at that place
local function puff(name: string, at: any, count: number, color: Color3?, s: number?, k: number?)
	local pos = if typeof(at) == "CFrame" then (at :: CFrame).Position else at
	emitAt(name, at, n(count, k or share(pos)), color, s)
end
CombatFx.puff = puff

-- ── lights: a pool that flares and dies ───────────────────────────────────────────
local lights: { any } = {}
local function lightCap(): number
	local q = quality()
	if not q.lights then
		return 0
	end
	return if q.mobile then 3 else 8
end
function CombatFx.light(pos: Vector3, color: Color3, brightness: number, range0: number, range1: number?, dur: number?)
	local cap = lightCap()
	if cap <= 0 or share(pos) <= 0 then
		return
	end
	local pf = pool()
	if not pf then
		return
	end
	-- a free one, or the one nearest its end
	local pick, best = nil, math.huge
	for _, l in lights do
		local left = l.ends - os.clock()
		if left < best then
			pick, best = l, left
		end
	end
	if (not pick or best > 0) and #lights < cap then
		local ok, made = pcall(function()
			local p = newPart({ Name = "FlareLight", Transparency = 1 }, pf)
			local pl = Instance.new("PointLight")
			pl.Shadows = false
			pl.Brightness = 0
			pl.Parent = p
			return { part = p, light = pl, ends = 0, gen = 0 }
		end)
		if ok then
			table.insert(lights, made)
			pick = made
		end
	end
	if not pick then
		return
	end
	local d = dur or 0.4
	pick.gen += 1
	local gen = pick.gen
	pick.ends = os.clock() + d
	pcall(function()
		pick.part.CFrame = CFrame.new(pos)
		pick.light.Color = color
		pick.light.Range = range0
		pick.light.Brightness = brightness
	end)
	local r1 = range1 or range0 * 2
	animate(d, function(k)
		if pick.gen == gen then
			pick.light.Brightness = brightness * (1 - k) * (1 - k)
			pick.light.Range = range0 + (r1 - range0) * k
		end
	end, function()
		if pick.gen == gen then
			pick.light.Brightness = 0
		end
	end)
end

-- ── pooled rigs: beams for slashes, streaks and bolts ─────────────────────────────────
local rigs: { [string]: { any } } = { arc = {}, bolt = {} }
local RIG_CAP = { arc = 14, bolt = 10 }
local function beam(a0: Attachment, a1: Attachment, parent: Instance): Beam
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera = true
	b.LightEmission = 1
	b.LightInfluence = 0
	b.Segments = 20
	b.Transparency = ns(1)
	b.Enabled = true
	b.Parent = parent
	return b
end
-- a rig: a part, `points` attachments, and two layers of beams between neighbours (glow, core)
local function rig(kind: string, points: number, parent: Instance?): any?
	local list = rigs[kind]
	for _, r in list do
		if not r.busy and r.points == points then
			r.busy = true
			r.gen += 1
			return r
		end
	end
	local pf = parent or pool()
	if not pf or #list >= RIG_CAP[kind] then
		return nil
	end
	local ok, r = pcall(function()
		local p = newPart({ Name = "Rig_" .. kind, Transparency = 1 }, pf)
		local atts, glows, cores = {}, {}, {}
		for i = 1, points do
			local a = Instance.new("Attachment")
			a.Parent = p
			atts[i] = a
		end
		for i = 1, points - 1 do
			glows[i] = beam(atts[i], atts[i + 1], p)
			cores[i] = beam(atts[i], atts[i + 1], p)
			cores[i].ZOffset = 0.2
			if kind == "bolt" then
				-- (a bolt's pieces are straight)
				glows[i].Segments, cores[i].Segments = 1, 1
			end
		end
		return { part = p, atts = atts, glows = glows, cores = cores, points = points, busy = true, gen = 1 }
	end)
	if not ok then
		return nil
	end
	table.insert(list, r)
	return r
end
local function freeRig(r: any, gen: number)
	if r.gen ~= gen then
		return
	end
	for _, b in r.glows do
		b.Transparency = ns(1)
	end
	for _, b in r.cores do
		b.Transparency = ns(1)
	end
	r.busy = false
end

-- a crescent of light: an arc of `span` degrees and `radius` studs in the plane of cf (cf's
-- -Z is the middle of the arc, its X the way the blade sweeps). Draws itself across in a blink,
-- then thins and fades.  o: { radius, span, width, color, core, dur, sweep }
function CombatFx.slashArc(cf: CFrame, o: any?)
	o = o or {}
	local k = share(cf.Position)
	if k <= 0 then
		return
	end
	local r = rig("arc", 3)
	if not r then
		return
	end
	local gen = r.gen
	local radius = o.radius or 4
	local span = math.rad(math.clamp(o.span or 150, 20, 300))
	local width = o.width or 1.2
	local color = o.color or WHITE
	local core = o.core or WHITE
	local dur = o.dur or 0.32
	-- three points along the arc; each beam bends with a cubic control (4/3 tan(t/4) r)
	local half = span / 2
	local ctl = 4 / 3 * math.tan(half / 4) * radius
	r.part.CFrame = cf
	for i, a in { -half, 0, half } do
		local pos = Vector3.new(math.sin(a) * radius, 0, -math.cos(a) * radius)
		local tangent = Vector3.new(math.cos(a), 0, math.sin(a))
		r.atts[i].CFrame = CFrame.fromMatrix(pos, tangent, Vector3.yAxis)
	end
	local tex1 = tex("slash_trail")
	for i = 1, 2 do
		local g, c = r.glows[i], r.cores[i]
		g.CurveSize0, g.CurveSize1, c.CurveSize0, c.CurveSize1 = ctl, ctl, ctl, ctl
		-- (a saturated glow round a white-hot core: the anime cut)
		g.Color = cs(color)
		c.Color = cs(core)
		g.Texture = tex1 or ""
		g.TextureMode = Enum.TextureMode.Stretch
		g.Brightness, c.Brightness = 3, 5
		-- a crescent: thin at both tips, widest in the middle
		g.Width0, g.Width1 = if i == 1 then width * 0.12 else width, if i == 1 then width else width * 0.12
		c.Width0, c.Width1 = if i == 1 then width * 0.04 else width * 0.32, if i == 1 then width * 0.32 else width * 0.04
		g.Transparency, c.Transparency = ns(1), ns(1)
	end
	local sweep = o.sweep or 0.07
	local function seq(head: number, fade: number, base: number): NumberSequence
		-- visible behind the head (0..head of the whole arc), fading as `fade` rises
		local h = math.clamp(head, 0.02, 0.98)
		return ns({ { 0, math.min(1, base + fade) }, { math.max(0.001, h - 0.02), math.min(1, base * 0.3 + fade) }, { math.min(0.999, h + 0.001), 1 }, { 1, 1 } })
	end
	animate(dur, function(t)
		if r.gen ~= gen then
			return
		end
		local head = math.clamp(t * dur / sweep, 0, 1) * 2 -- (0..2 across the two beams)
		local fade = math.clamp((t * dur - sweep) / math.max(0.01, dur - sweep), 0, 1)
		for i = 1, 2 do
			local hh = head - (i - 1)
			local g, c = r.glows[i], r.cores[i]
			if hh <= 0 then
				g.Transparency, c.Transparency = ns(1), ns(1)
			elseif hh >= 1 then
				g.Transparency = ns({ { 0, math.min(1, 0.15 + fade) }, { 1, math.min(1, 0.05 + fade) } })
				c.Transparency = ns({ { 0, math.min(1, 0.1 + fade * 1.2) }, { 1, math.min(1, fade * 1.2) } })
			else
				g.Transparency = seq(hh, fade, 0.15)
				c.Transparency = seq(hh, fade * 1.2, 0.1)
			end
			local thin = 1 - fade * 0.7
			g.Width0, g.Width1 = (if i == 1 then width * 0.12 else width) * thin, (if i == 1 then width else width * 0.12) * thin
		end
	end, function()
		freeRig(r, gen)
	end)
	later(dur + 0.2, function()
		freeRig(r, gen)
	end)
end

-- a straight streak of light from a to b (a thrust, a dash, an arrow's line)
function CombatFx.streak(a: Vector3, b: Vector3, color: Color3, width: number?, dur: number?)
	if share(a) <= 0 or (b - a).Magnitude < 0.1 then
		return
	end
	local r = rig("arc", 3)
	if not r then
		return
	end
	local gen = r.gen
	local w = width or 0.5
	local d = dur or 0.25
	local dir = (b - a).Unit
	r.part.CFrame = CFrame.new(a)
	for i, t in { 0, 0.5, 1 } do
		r.atts[i].CFrame = CFrame.fromMatrix(dir * (b - a).Magnitude * t, dir, if math.abs(dir.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
	end
	for i = 1, 2 do
		local g, c = r.glows[i], r.cores[i]
		g.CurveSize0, g.CurveSize1, c.CurveSize0, c.CurveSize1 = 0, 0, 0, 0
		g.Color, c.Color = cs(color:Lerp(WHITE, 0.3), color), cs(WHITE)
		g.Texture = ""
		g.Brightness, c.Brightness = 3, 5
		g.Width0, g.Width1 = if i == 1 then w * 0.2 else w, if i == 1 then w else w * 0.5
		c.Width0, c.Width1 = g.Width0 * 0.3, g.Width1 * 0.3
	end
	animate(d, function(t)
		if r.gen ~= gen then
			return
		end
		local tr = ns({ { 0, math.min(1, 0.5 + t) }, { 1, math.min(1, t * 1.1) } })
		for i = 1, 2 do
			r.glows[i].Transparency = tr
			r.cores[i].Transparency = tr
			r.glows[i].Width1 = (if i == 1 then w else w * 0.5) * (1 - t * 0.8)
		end
	end, function()
		freeRig(r, gen)
	end)
	later(d + 0.2, function()
		freeRig(r, gen)
	end)
end

-- lightning: a jagged bolt from a to b that flickers, re-strikes once, and is gone
-- o: { color, width, life, jitter, glow }
local BOLT_POINTS = 8
function CombatFx.bolt(a: Vector3, b: Vector3, o: any?)
	o = o or {}
	if share(b) <= 0 or (b - a).Magnitude < 0.2 then
		return
	end
	local r = rig("bolt", BOLT_POINTS)
	if not r then
		return
	end
	local gen = r.gen
	local color = o.color or PAL.lightning.core
	local w = o.width or 0.35
	local life = o.life or 0.32
	local jitter = (o.jitter or 0.13) * (b - a).Magnitude
	local dir = b - a
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local up = side:Cross(dir.Unit)
	local function strike()
		for i = 1, BOLT_POINTS do
			local t = (i - 1) / (BOLT_POINTS - 1)
			local p = a + dir * t
			if i > 1 and i < BOLT_POINTS then
				p += side * (math.random() - 0.5) * 2 * jitter + up * (math.random() - 0.5) * 2 * jitter
			end
			r.atts[i].Position = r.part.CFrame:PointToObjectSpace(p)
		end
	end
	r.part.CFrame = CFrame.new(a)
	strike()
	local lt = tex("lightning")
	for i = 1, BOLT_POINTS - 1 do
		local g, c = r.glows[i], r.cores[i]
		g.CurveSize0, g.CurveSize1, c.CurveSize0, c.CurveSize1 = 0, 0, 0, 0
		g.Color, c.Color = cs(color), cs(WHITE:Lerp(color, 0.15))
		g.Texture = lt or ""
		g.TextureMode = Enum.TextureMode.Stretch
		g.Brightness, c.Brightness = 4, 8
		g.Width0, g.Width1, c.Width0, c.Width1 = w * 2.4, w * 2.4, w * 0.5, w * 0.5
		g.Transparency, c.Transparency = ns(0.35), ns(0)
	end
	local restruck = false
	animate(life, function(t)
		if r.gen ~= gen then
			return
		end
		if t > 0.35 and not restruck then
			restruck = true
			strike()
		end
		local flick = if t < 0.5 then (if math.floor(t * 24) % 2 == 0 then 0 else 0.55) else (t - 0.5) * 2
		for i = 1, BOLT_POINTS - 1 do
			r.glows[i].Transparency = ns(math.clamp(0.35 + flick, 0, 1))
			r.cores[i].Transparency = ns(math.clamp(flick, 0, 1))
		end
	end, function()
		freeRig(r, gen)
	end)
	later(life + 0.2, function()
		freeRig(r, gen)
	end)
end

-- ── pooled parts (shards, rocks, ghosts, spheres) ─────────────────────────────────
local partPool: { any } = {}
local PART_CAP = 140
local partsOut = 0
local function takePart(shape: Enum.PartType?, props: any): BasePart?
	local pf = pool()
	if not pf then
		return nil
	end
	if partsOut >= PART_CAP then
		return nil
	end
	local found = nil
	for i = #partPool, 1, -1 do
		local p = partPool[i]
		if p.Shape == (shape or Enum.PartType.Block) then
			found = table.remove(partPool, i)
			break
		end
	end
	if not found then
		local ok, p = pcall(newPart, { Name = "FxPart", Shape = shape or Enum.PartType.Block }, pf)
		if not ok then
			return nil
		end
		found = p
	end
	partsOut += 1
	found:SetAttribute("FxGen", (found:GetAttribute("FxGen") or 0) + 1)
	pcall(function()
		found.Material = props.Material or Enum.Material.Neon
		found.Color = props.Color or WHITE
		found.Size = props.Size or Vector3.one
		found.CFrame = props.CFrame or CFrame.new()
		found.Transparency = props.Transparency or 0
		found.Reflectance = 0
	end)
	return found
end
local function givePart(p: BasePart, gen: number)
	if p:GetAttribute("FxGen") ~= gen or not p.Parent then
		return
	end
	p:SetAttribute("FxGen", gen + 1)
	p.Transparency = 1
	partsOut -= 1
	if #partPool < PART_CAP then
		table.insert(partPool, p)
	else
		p:Destroy()
	end
end
-- a pooled part that does f(k) over `dur` seconds and goes back to the pool
local function livePart(shape: Enum.PartType?, props: any, dur: number, f: ((BasePart, number) -> ())?): BasePart?
	local p = takePart(shape, props)
	if not p then
		return nil
	end
	local gen = p:GetAttribute("FxGen") :: number
	animate(dur, function(k)
		if f and p:GetAttribute("FxGen") == gen then
			f(p, k)
		end
	end, function()
		givePart(p, gen)
	end)
	later(dur + 0.3, function()
		givePart(p, gen)
	end)
	return p
end
CombatFx.livePart = livePart

-- ── the pieces ──────────────────────────────────────────────────────────────
local function easeOut(k: number): number
	return 1 - (1 - k) * (1 - k)
end

-- a quick layered flash: flare, core, a little light (no camera)
function CombatFx.flash(pos: Vector3, color: Color3, size: number?)
	local s = size or 1
	local k = share(pos)
	if k <= 0 then
		return
	end
	emitAt("flare", pos, 1, color, s * 0.8)
	emitAt("core", pos, 1, color, s)
	CombatFx.light(pos, color, 4, 4 * s, 10 * s, 0.3)
end

-- a ring on the ground (flat), and a dusty one behind it on a heavy landing
function CombatFx.groundRing(pos: Vector3, color: Color3, radius: number, o: any?)
	o = o or {}
	local k = share(pos)
	if k <= 0 then
		return
	end
	local at = CFrame.new(pos + Vector3.new(0, 0.15, 0))
	emitAt("groundRing", at, 1, color, radius)
	if o.glow ~= false then
		emitAt("groundGlow", at, 1, color, radius * 0.6)
	end
	if o.dust then
		puff("dustRing", at, if has("ring_soft") then 1 else 10, o.dustColor or Color3.fromRGB(150, 140, 128), radius * 0.45, k)
	end
end

-- dust kicked up at the feet
function CombatFx.dust(pos: Vector3, size: number?, count: number?, color: Color3?)
	puff("dust", pos + Vector3.new(0, 0.3, 0), count or 6, color or Color3.fromRGB(150, 140, 128), size or 1)
end

-- rocks thrown up and falling back (earth; a heavy landing)
function CombatFx.debris(pos: Vector3, count: number, color: Color3?, spread: number?, size: number?)
	local k = share(pos)
	local m = n(count, k)
	for _ = 1, m do
		local a = math.random() * math.pi * 2
		local d = (spread or 4) * (0.4 + math.random() * 0.6)
		local s = (size or 0.7) * (0.5 + math.random() * 0.8)
		local up = 3 + math.random() * 4
		local spinA, spinB = math.random() * 6, math.random() * 6
		local from = pos
		local to = pos + Vector3.new(math.cos(a) * d, -0.3, math.sin(a) * d)
		livePart(Enum.PartType.Block, { Size = Vector3.new(s, s * 0.8, s * 1.1), Color = color or Color3.fromRGB(110, 98, 86), Material = Enum.Material.Slate, CFrame = CFrame.new(from) }, 0.75, function(p, t)
			local here = from:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * up, 0)
			p.CFrame = CFrame.new(here) * CFrame.Angles(spinA * t * 3, spinB * t * 3, 0)
			p.Transparency = if t > 0.8 then (t - 0.8) * 5 else 0
		end)
	end
end

-- ice shards bursting out of a point
function CombatFx.shards(pos: Vector3, count: number, color: Color3?, spread: number?)
	local k = share(pos)
	local c = color or PAL.frost.glow
	puff("shards", pos, count + 4, c, 1, k)
	for _ = 1, n(math.min(count, 5), k) do
		local d = Vector3.new(math.random() - 0.5, 0.3 + math.random() * 0.7, math.random() - 0.5).Unit
		local L = (spread or 2.5) * (0.6 + math.random() * 0.5)
		local len = 0.9 + math.random() * 0.8
		livePart(nil, { Size = Vector3.new(0.22, 0.22, len), Color = c, Material = Enum.Material.Ice, CFrame = CFrame.lookAt(pos, pos + d), Transparency = 0.05 }, 0.55, function(p, t)
			local here = pos + d * L * easeOut(t)
			p.CFrame = CFrame.lookAt(here, here + d)
			p.Size = Vector3.new(0.22 * (1 - t * 0.6), 0.22 * (1 - t * 0.6), len)
			p.Transparency = if t > 0.6 then (t - 0.6) * 2.5 else 0.05
		end)
	end
end

-- a sphere of light (or force-field) that swells and fades: a shockwave in the air
function CombatFx.sphere(pos: Vector3, color: Color3, r0: number, r1: number, dur: number, material: Enum.Material?, from: number?)
	if share(pos) <= 0 then
		return
	end
	livePart(Enum.PartType.Ball, { Size = Vector3.one * r0 * 2, Color = color, Material = material or Enum.Material.ForceField, CFrame = CFrame.new(pos), Transparency = from or 0.1 }, dur, function(p, t)
		local e = easeOut(t)
		p.Size = Vector3.one * (r0 + (r1 - r0) * e) * 2
		p.Transparency = (from or 0.1) + (1 - (from or 0.1)) * t
	end)
end

-- ── an element's own flourish where something lands ─────────────────────────────────
function CombatFx.flourish(pos: Vector3, element: string?, strength: number?, color: Color3?)
	local el = element or "physical"
	local pal = PAL[el] or PAL.physical
	local c = color or pal.core
	local s = strength or 1
	local k = share(pos)
	if k <= 0 then
		return
	end
	if el == "fire" then
		puff("flame", pos, 5, c, s, k)
		puff("embers", pos, 10, c, s, k)
		if has("explosion") then
			puff("fireball", pos, 2, c, s * 0.7, k)
		end
		puff("smoke", pos + Vector3.new(0, 1, 0), 2, Color3.fromRGB(60, 50, 48), s * 0.7, k)
	elseif el == "frost" or el == "ice" then
		CombatFx.shards(pos, math.floor(4 + 3 * s), pal.glow)
		puff("mist", pos, 4, pal.glow, s, k)
		puff("flakes", pos, 8, pal.glow, s, k)
	elseif el == "lightning" then
		for _ = 1, math.max(1, math.floor(1 + s * 1.5)) do
			local o = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit * (2.5 + 2.5 * s)
			CombatFx.bolt(pos, pos + o, { color = c, width = 0.16 + 0.08 * s, life = 0.22, jitter = 0.2 })
		end
		puff("streaks", pos, 10, pal.glow, s * 0.8, k)
	elseif el == "venom" or el == "poison" then
		puff("bubbles", pos, 8, c, s, k)
		puff("drips", pos, 8, c, s, k)
		puff("mist", pos, 3, pal.dark:Lerp(c, 0.5), s, k)
	elseif el == "void" or el == "shadow" then
		puff("inward", CFrame.new(pos), 16, c, s * 1.2, k)
		puff("vortex", pos, 1, c, s, k)
		puff("backing", pos, 1, BLACK, s * 1.3, k)
	elseif el == "holy" then
		puff("rays", pos, 1, c, s, k)
		puff("motes", pos, 10, pal.glow, s, k)
		livePart(Enum.PartType.Cylinder, { Size = Vector3.new(16 * s, 0.4, 0.4), Color = pal.glow, CFrame = CFrame.new(pos + Vector3.new(0, 6 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.2 }, 0.45, function(p, t)
			p.Size = Vector3.new(16 * s, (0.4 + 1.6 * s) * (1 - t) + 0.05, (0.4 + 1.6 * s) * (1 - t) + 0.05)
			p.Transparency = 0.2 + 0.8 * t
		end)
	elseif el == "wind" then
		puff("swirl", pos, 1, c, s, k)
		puff("jet", CFrame.lookAt(pos, pos + Vector3.new(math.random() - 0.5, 0.2, math.random() - 0.5)), 8, pal.glow, s * 0.6, k)
		puff("dust", pos, 3, Color3.fromRGB(200, 214, 208), s, k)
	elseif el == "earth" then
		CombatFx.debris(pos, math.floor(3 + 3 * s), pal.dark, 3 + 2 * s, 0.6 + 0.2 * s)
		puff("dust", pos, 6, Color3.fromRGB(160, 140, 116), s * 1.2, k)
	elseif el == "water" then
		puff("drips", pos, 12, pal.glow, s, k)
		CombatFx.groundRing(pos - Vector3.new(0, 2.6, 0), c, 2.5 * s, { glow = false })
		puff("mist", pos, 2, pal.glow, s, k)
	elseif el == "life" then
		puff("leaves", pos, 8, c, s, k)
		puff("motes", pos, 8, pal.glow, s, k)
	elseif el == "mana" then
		puff("runes", CFrame.new(pos), 1, c, s, k)
		puff("motes", pos, 8, pal.glow, s, k)
	elseif el == "sound" then
		for i = 0, 2 do
			later(i * 0.07, function()
				emitAt("ring", pos, 1, c, s * (0.8 + i * 0.4))
			end)
		end
	else
		puff("sparks", pos, 8, pal.glow, s, k)
	end
end

-- ── THE BLOW ─────────────────────────────────────────────────────────────────
-- opts: { color, element, weight (0 light, 1 a blow, 2 heavy, 3 a finisher), crit, dir, me,
--         noFlourish }
function CombatFx.impact(pos: Vector3, opts: any?)
	opts = opts or {}
	local k = share(pos)
	if k <= 0 then
		return
	end
	local el = opts.element or "physical"
	local pal = PAL[el] or PAL.physical
	local color = opts.color or pal.core
	local w = math.clamp(opts.weight or 1, 0, 3)
	if opts.crit then
		w = math.max(w, 2)
	end
	local R = (0.8 + w * 0.45) * (opts.scale or 1)
	emitAt("flare", pos, 1, color, R)
	emitAt("core", pos, if w >= 2 then 2 else 1, color, R)
	emitAt("hot", pos, 1, WHITE, R)
	if w >= 1 then
		emitAt("backing", pos, 1, BLACK, R)
		emitAt("burst", pos, 1, color, R * 0.9)
	end
	-- streaks (thrown along the blow, if it has a way), sparks that fall, the ring
	if opts.dir and typeof(opts.dir) == "Vector3" and (opts.dir :: Vector3).Magnitude > 0.1 then
		puff("jet", CFrame.lookAt(pos, pos + opts.dir), 6 + w * 4, color, R * 0.8, k)
		puff("streaks", pos, 3 + w * 2, color, R * 0.7, k)
	else
		puff("streaks", pos, 7 + w * 4, color, R * 0.8, k)
	end
	puff("sparks", pos, 8 + w * 6, color, 0.8 + w * 0.25, k)
	later(0.02, function()
		emitAt("ring", pos, 1, color, R)
	end)
	if w >= 2 then
		puff("smoke", pos, 3 + w, Color3.fromRGB(72, 66, 64), R * 0.8, k)
		later(0.04, function()
			emitAt("ring", pos, 1, WHITE:Lerp(color, 0.5), R * 1.5)
		end)
	end
	if opts.crit then
		-- a crit: a second, golden star turning, and its own ring
		emitAt("star", pos, 1, Color3.fromRGB(255, 214, 110), R * 0.9)
		later(0.05, function()
			emitAt("ring", pos, 1, Color3.fromRGB(255, 214, 110), R * 1.8)
		end)
	end
	if not opts.noFlourish and el ~= "physical" and el ~= "none" then
		CombatFx.flourish(pos, el, 0.6 + w * 0.25, color)
	end
	CombatFx.light(pos, color, 5 + w * 2.5, 6, 12 + w * 6, 0.32 + w * 0.08)
	if opts.me then
		CombatFx.shake(0.18 + w * 0.16 + (if opts.crit then 0.15 else 0))
		CombatFx.punch(1 + w * 1.6)
		if w >= 3 or (opts.crit and w >= 2) then
			CombatFx.impactFrame(if opts.crit then "white" else "black")
		end
	end
end

-- sparks and a flash where something struck (no ring, no light: cheap, for many at once)
function CombatFx.sparks(pos: Vector3, color: Color3, count: number?, dir: Vector3?)
	local k = share(pos)
	if dir and dir.Magnitude > 0.1 then
		puff("jet", CFrame.lookAt(pos, pos + dir), count or 8, color, 0.8, k)
	else
		puff("sparks", pos, count or 8, color, 1, k)
	end
	emitAt("flare", pos, 1, color, 0.6)
end

-- ── a Hunter's moves around the blow ─────────────────────────────────────────────────
-- a heavy blow winding up: motes drawn in, a ring tightening on the floor, a light growing
function CombatFx.windup(pos: Vector3, color: Color3, time: number, floorY: number?)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local t = math.max(0.15, time)
	local feet = Vector3.new(pos.X, (floorY or (pos.Y - 2.9)) + 0.12, pos.Z)
	local ticks = math.max(2, math.floor(t / 0.09))
	for i = 0, ticks - 1 do
		later(i * t / ticks, function()
			emitAt("inward", CFrame.new(pos), n(5, k), color, 1.3)
		end)
	end
	-- a ring on the floor closing in, two thin ones turning
	for _, ph in { 0, 0.5 } do
		livePart(Enum.PartType.Cylinder, { Size = Vector3.new(0.08, 9, 9), Color = color, CFrame = CFrame.new(feet) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.6 }, t, function(p, a)
			local e = a * a
			local d = 9 * (1 - e) + 1.5
			p.Size = Vector3.new(0.08 + ph * 0.02, d * (1 - ph * 0.2), d * (1 - ph * 0.2))
			p.Transparency = 0.75 - 0.5 * a
		end)
	end
	-- (the light grows toward the swing)
	if lightCap() > 0 then
		CombatFx.light(pos, color, 1.5, 4, 9, t)
	end
	later(t, function()
		emitAt("flare", pos, 1, color, 1.4)
	end)
end

-- where a dodge went from: an afterimage of the body, a streak, dust at the feet
local GHOST_NAMES = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "UpperTorso", "LowerTorso" }
function CombatFx.afterimage(model: Instance?, color: Color3, life: number?, fallbackAt: Vector3?)
	local l = life or 0.35
	local made = 0
	if model and share(fallbackAt) > 0 then
		for _, name in GHOST_NAMES do
			local src = model:FindFirstChild(name)
			if src and src:IsA("BasePart") and src.Transparency < 0.9 then
				made += 1
				local cf, size = src.CFrame, src.Size
				livePart(nil, { Size = size * 1.04, Color = color, Material = Enum.Material.ForceField, CFrame = cf, Transparency = 0.05 }, l, function(p, t)
					p.Transparency = 0.05 + 0.95 * t
					p.Size = size * (1.04 + 0.1 * t)
				end)
			end
		end
	end
	if made == 0 and fallbackAt then
		livePart(nil, { Size = Vector3.new(2, 5, 1), Color = color, Material = Enum.Material.ForceField, CFrame = CFrame.new(fallbackAt), Transparency = 0.1 }, l, function(p, t)
			p.Transparency = 0.1 + 0.9 * t
		end)
	end
end
function CombatFx.dash(from: Vector3, to: Vector3, color: Color3, model: Instance?)
	if share(from) <= 0 then
		return
	end
	CombatFx.afterimage(model, color, 0.4, from)
	local up = Vector3.new(0, 1.2, 0)
	local side = (to - from):Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	CombatFx.streak(from + up, to + up, color, 0.5, 0.25)
	CombatFx.streak(from + up * 0.2 + side * 0.7, to + up * 0.2 + side * 0.7, color:Lerp(WHITE, 0.4), 0.22, 0.2)
	CombatFx.dust(Vector3.new(from.X, from.Y - 2.7, from.Z), 1, 6)
end

-- a blow taken on a guard: sparks spray back at the one who swung, a shield flares
function CombatFx.guard(pos: Vector3, toward: Vector3?, color: Color3?)
	local c = color or Color3.fromRGB(150, 205, 255)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local d = toward or Vector3.new(0, 0, -1)
	puff("metal", CFrame.lookAt(pos, pos + d + Vector3.new(0, 0.4, 0)), 14, Color3.fromRGB(255, 220, 150), 1, k)
	emitAt("hex", pos, 1, c, 1)
	emitAt("flare", pos, 1, c, 0.9)
	emitAt("ring", pos, 1, c, 1)
	CombatFx.sphere(pos, c, 1.8, 3.2, 0.3, Enum.Material.ForceField, 0.35)
	CombatFx.light(pos, c, 4, 4, 10, 0.25)
end
-- a guard raised just in time: everything a guard does, in gold, and the moment holds
function CombatFx.parry(pos: Vector3, toward: Vector3?, mine: boolean?)
	local gold = Color3.fromRGB(255, 214, 110)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local d = toward or Vector3.new(0, 0, -1)
	puff("metal", CFrame.lookAt(pos, pos + d + Vector3.new(0, 0.5, 0)), 24, gold, 1.2, k)
	puff("streaks", pos, 14, gold, 1.2, k)
	emitAt("star", pos, 1, gold, 1.6)
	emitAt("flare", pos, 1, WHITE, 1.8)
	emitAt("hex", pos, 1, gold, 1.3)
	emitAt("ring", pos, 1, gold, 1.6)
	later(0.06, function()
		emitAt("ring", pos, 1, WHITE, 2.4)
	end)
	CombatFx.sphere(pos, gold, 1.5, 5, 0.35, Enum.Material.ForceField, 0.2)
	CombatFx.light(pos, gold, 9, 6, 18, 0.45)
	if mine then
		CombatFx.impactFrame("white")
		CombatFx.hitstop(0.12)
		CombatFx.shake(0.45)
		CombatFx.punch(5)
	end
end

-- STAGGERED: stars turning over its head for a moment, a crack of light at its feet
function CombatFx.stagger(pos: Vector3, model: Instance?, dur: number?)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local d = dur or 1.1
	local head = pos + Vector3.new(0, 3.2, 0)
	local radius = 1.2
	if model then
		local ok, cf, size = pcall(function()
			return (model :: Model):GetBoundingBox()
		end)
		if ok and typeof(cf) == "CFrame" then
			head = Vector3.new(pos.X, cf.Position.Y + size.Y / 2 + 0.6, pos.Z)
			radius = math.clamp(size.X * 0.35, 1, 3.5)
		end
	end
	local gold = Color3.fromRGB(255, 220, 110)
	for i = 0, 2 do
		local ph = i / 3 * math.pi * 2
		livePart(Enum.PartType.Ball, { Size = Vector3.one * 0.38, Color = gold, CFrame = CFrame.new(head), Transparency = 0 }, d, function(p, t)
			local a = ph + t * d * 7
			local live = model and model.Parent ~= nil
			local base = head
			if live then
				local okP, pp = pcall(function()
					return ((model :: Model).PrimaryPart :: BasePart).Position
				end)
				if okP and pp then
					base = Vector3.new(pp.X, head.Y + (pp.Y - pos.Y), pp.Z)
				end
			end
			p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * radius, math.sin(t * 20 + ph) * 0.15, math.sin(a) * radius))
			p.Transparency = if t > 0.8 then (t - 0.8) * 5 else 0
		end)
	end
	emitAt("star", head, 1, gold, 0.6)
	puff("sparks", head, 6, gold, 0.6, k)
end

-- a potion drunk: a green swirl rising round you, a ring at your feet, motes, a soft light
function CombatFx.potion(pos: Vector3, model: Instance?)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local green = Color3.fromRGB(110, 240, 150)
	local feet = pos - Vector3.new(0, 2.8, 0)
	CombatFx.groundRing(feet, green, 3.2)
	puff("plus", pos, 8, green, 1, k)
	puff("motes", feet + Vector3.new(0, 0.5, 0), 14, green, 1.1, k)
	for i = 0, 1 do
		local ph = i * math.pi
		livePart(Enum.PartType.Ball, { Size = Vector3.one * 0.45, Color = WHITE:Lerp(green, 0.5), CFrame = CFrame.new(feet) }, 0.9, function(p, t)
			local base = feet
			if model and model.Parent then
				local okP, pp = pcall(function()
					return ((model :: Model).PrimaryPart :: BasePart).Position
				end)
				if okP and pp then
					base = pp - Vector3.new(0, 2.8, 0)
				end
			end
			local a = ph + t * 12
			local r = 1.6 * (1 - t * 0.4)
			p.CFrame = CFrame.new(base + Vector3.new(math.cos(a) * r, t * 5.5, math.sin(a) * r))
			p.Transparency = if t > 0.7 then (t - 0.7) * 3.3 else 0
			if t < 0.95 and math.floor(t * 30) % 2 == 0 then
				emitAt("motes", p.CFrame, 1, green, 0.7)
			end
		end)
	end
	CombatFx.light(pos, green, 3, 6, 12, 0.9)
end

-- a monster falls: it glows, comes apart in flecks that rise, a ring at its feet, its crystal
-- motes go up (no gore: light and ash)
function CombatFx.dissolve(model: Instance?, color: Color3?, pos: Vector3?)
	local c = color or Color3.fromRGB(120, 180, 255)
	local at = pos
	local parts = {}
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.95 then
				table.insert(parts, d)
			end
		end
		table.sort(parts, function(a, b)
			return a.Size.Magnitude > b.Size.Magnitude
		end)
		if not at and parts[1] then
			at = parts[1].CFrame.Position
		end
	end
	if not at then
		return
	end
	local k = share(at)
	if k <= 0 then
		return
	end
	for i = 1, math.min(#parts, if quality().mobile then 5 else 9) do
		local p = parts[i]
		local s = math.clamp(p.Size.Magnitude * 0.35, 0.5, 3)
		puff("ash", p.CFrame.Position, math.floor(4 + s * 3), c, s, k)
	end
	-- (a glow over it while it goes)
	if model and model.Parent then
		pcall(function()
			local h = Instance.new("Highlight")
			h.FillColor = c
			h.OutlineColor = WHITE:Lerp(c, 0.4)
			h.FillTransparency = 0.35
			h.OutlineTransparency = 0.1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = model
			animate(0.9, function(t)
				h.FillTransparency = 0.35 + 0.65 * t
				h.OutlineTransparency = 0.1 + 0.9 * t
			end, function()
				h:Destroy()
			end)
			Debris:AddItem(h, 1.5)
		end)
	end
	local feet = at - Vector3.new(0, 2, 0)
	CombatFx.groundRing(feet, c, 4)
	puff("motes", at, 10, Color3.fromRGB(150, 200, 255), 1.2, k)
	CombatFx.light(at, c, 3, 6, 14, 0.7)
end

-- the last blow on a monster: a burst, and the crystal's blue motes
function CombatFx.kill(pos: Vector3, rank: number?)
	local r = math.clamp(tonumber(rank) or 1, 1, 6)
	local blue = Color3.fromRGB(110, 180, 255)
	local k = share(pos)
	if k <= 0 then
		return
	end
	emitAt("flare", pos, 1, blue, 1 + r * 0.2)
	emitAt("ring", pos, 1, blue, 1 + r * 0.25)
	puff("motes", pos, 8 + r * 2, blue, 1.2, k)
	puff("streaks", pos, 6 + r, blue, 0.9, k)
	CombatFx.light(pos, blue, 5, 6, 14 + r * 2, 0.5)
end

-- a boss turns: the screen goes dark for a frame, a red burst, a pillar, a wave across the floor
function CombatFx.bossPhase(pos: Vector3, color: Color3?, floorY: number?)
	local c = color or Color3.fromRGB(230, 40, 56)
	local k = share(pos)
	if k > 0 then
		local feet = Vector3.new(pos.X, (floorY or pos.Y - 3) + 0.15, pos.Z)
		emitAt("backing", pos, 1, BLACK, 4)
		emitAt("burst", pos, 1, c, 3)
		emitAt("flare", pos, 1, c, 3)
		puff("flame", pos, 14, c, 2.2, k)
		puff("streaks", pos, 20, c, 2.2, k)
		CombatFx.groundRing(feet, c, 18, { dust = true })
		later(0.12, function()
			CombatFx.groundRing(feet, WHITE:Lerp(c, 0.5), 26)
		end)
		livePart(Enum.PartType.Cylinder, { Size = Vector3.new(60, 2, 2), Color = c, CFrame = CFrame.new(feet + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.15 }, 0.9, function(p, t)
			local w = 2 + 10 * math.sin(math.min(1, t * 2) * math.pi / 2)
			p.Size = Vector3.new(60, w * (1 - t) + 0.1, w * (1 - t) + 0.1)
			p.Transparency = 0.15 + 0.85 * t
		end)
		CombatFx.light(pos, c, 12, 10, 40, 1.1)
	end
	CombatFx.impactFrame("black")
	CombatFx.tint(c, 0.7)
	CombatFx.shake(1)
	CombatFx.punch(7)
end

-- a room cleared: a golden wave out from you, light rising
function CombatFx.roomClear(pos: Vector3)
	local gold = Color3.fromRGB(255, 214, 120)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local feet = pos - Vector3.new(0, 2.8, 0)
	CombatFx.groundRing(feet, gold, 10)
	later(0.15, function()
		CombatFx.groundRing(feet, WHITE, 16)
	end)
	puff("motes", feet + Vector3.new(0, 0.5, 0), 26, gold, 1.6, k)
	puff("rays", pos, 1, gold, 1.6, k)
	CombatFx.light(pos, gold, 4, 8, 22, 1.2)
end

-- a door opening: light pouring through it, a swirl, dust off the frame
function CombatFx.door(pos: Vector3)
	local blue = Color3.fromRGB(110, 180, 255)
	local k = share(pos)
	if k <= 0 then
		return
	end
	emitAt("vortex", pos, 1, blue, 2.5)
	emitAt("flare", pos, 1, blue, 3)
	emitAt("ring", pos, 1, blue, 3)
	puff("motes", pos, 20, blue, 1.6, k)
	puff("dust", pos - Vector3.new(0, 3.5, 0), 10, Color3.fromRGB(140, 130, 120), 1.6, k)
	CombatFx.light(pos, blue, 6, 10, 28, 1.2)
end

-- a Hunter of the party goes down: a pale column, a ring
function CombatFx.allyDown(pos: Vector3)
	local pale = Color3.fromRGB(170, 190, 220)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local feet = pos - Vector3.new(0, 2.8, 0)
	CombatFx.groundRing(feet, pale, 5, { dust = true })
	livePart(Enum.PartType.Cylinder, { Size = Vector3.new(24, 2.4, 2.4), Color = pale, CFrame = CFrame.new(feet + Vector3.new(0, 12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.4 }, 1.2, function(p, t)
		p.Size = Vector3.new(24, 2.4 * (1 - t) + 0.1, 2.4 * (1 - t) + 0.1)
		p.Transparency = 0.4 + 0.6 * t
	end)
	puff("motes", pos, 10, pale, 1, k)
end

-- a monster's blow lands on someone: a red-hot hit, and if it's you, the screen knows
function CombatFx.playerHit(pos: Vector3, rank: number?, mine: boolean?, color: Color3?)
	local r = math.clamp(tonumber(rank) or 1, 1, 6)
	local c = color or Color3.fromRGB(255, 90, 70)
	CombatFx.impact(pos, { color = c, weight = if r >= 4 then 2 else 1, noFlourish = true })
	if mine then
		CombatFx.shake(0.3 + r * 0.08)
		CombatFx.punch(-(1.5 + r * 0.4))
		CombatFx.vignette(Color3.fromRGB(255, 40, 40), 0.35 + r * 0.05)
	end
end

-- ── THE CAMERA (this client's own) ─────────────────────────────────────────────────
local cam = { trauma = 0, punch = 0, cf = nil :: CFrame?, wrote = nil :: CFrame?, fov = 0, fovWrote = nil :: number?, bound = false, seed = math.random() * 100 }
local function worldStageUp(): boolean
	local World3D = ui("World3D")
	return World3D ~= nil and World3D.current and World3D.current() ~= nil
end
function CombatFx._camStep(dt: number)
	local c = Workspace.CurrentCamera
	if not c then
		return
	end
	if worldStageUp() then
		cam.trauma, cam.punch = 0, 0
		return
	end
	local q = quality()
	if not q.effects then
		cam.trauma, cam.punch = 0, 0
	end
	cam.trauma = math.max(0, cam.trauma - dt * 1.7)
	cam.punch *= math.exp(-dt * 13)
	if math.abs(cam.punch) < 0.02 then
		cam.punch = 0
	end
	local tr = math.min(1.2, cam.trauma)
	local s = tr * tr
	if s > 1e-4 then
		local t = os.clock()
		local f = 19
		local off = CFrame.new(math.noise(t * f, cam.seed, 1) * s * 0.22, math.noise(cam.seed, t * f, 2) * s * 0.22, 0)
			* CFrame.Angles(math.noise(t * f, 3, cam.seed) * s * 0.045, math.noise(4, t * f, cam.seed) * s * 0.045, math.noise(t * f * 0.8, 5, cam.seed) * s * 0.06)
		local new = c.CFrame * off
		c.CFrame = new
		cam.cf, cam.wrote = off, new
	end
	if cam.punch ~= 0 then
		local fov = math.clamp(c.FieldOfView - cam.punch, 20, 110)
		cam.fov = c.FieldOfView - fov
		c.FieldOfView = fov
		cam.fovWrote = fov
	end
end
local function camUndo()
	local c = Workspace.CurrentCamera
	if not c then
		return
	end
	-- (only what we put on, and only if nobody has moved the camera since)
	local now = c.CFrame
	local wrote = cam.wrote
	if cam.cf and wrote and (now.Position - wrote.Position).Magnitude < 1e-3 and now.LookVector:Dot(wrote.LookVector) > 0.99999 and now.UpVector:Dot(wrote.UpVector) > 0.99999 then
		c.CFrame = cam.wrote * cam.cf:Inverse()
	end
	cam.cf, cam.wrote = nil, nil
	if cam.fovWrote and math.abs(c.FieldOfView - cam.fovWrote) < 1e-3 then
		c.FieldOfView = cam.fovWrote + cam.fov
	end
	cam.fovWrote, cam.fov = nil, 0
end
local function bindCamera()
	if cam.bound then
		return
	end
	cam.bound = true
	pcall(function()
		-- (last on, first off: client/PlayerCamera's framing and client/Cinematics' shots go on
		-- between Roblox's camera and this, and come off after it)
		local base = Enum.RenderPriority.Camera.Value
		RunService:BindToRenderStep("CombatFxCameraUndo", base - 3, function()
			pcall(camUndo)
		end)
		RunService:BindToRenderStep("CombatFxCamera", base + 3, function(dt)
			pcall(CombatFx._camStep, dt)
		end)
	end)
end
-- the "Camera shake" choice (client/UI/Settings: Kit.shakeScale, 1 full, 0.45 gentle, 0 off)
local function shakeScale(): number
	local Kit = ui("Kit")
	local s = Kit and tonumber(Kit.shakeScale)
	return if s then math.clamp(s, 0, 1.5) else 1
end
CombatFx.shakeScale = shakeScale
function CombatFx.shake(amount: number)
	if not quality().effects or worldStageUp() then
		return
	end
	local k = shakeScale()
	if k <= 0 then
		return
	end
	bindCamera()
	cam.trauma = math.min(1.3, math.max(cam.trauma, 0) + amount * k)
end
function CombatFx.shakeAt(pos: Vector3, amount: number, radius: number)
	local ok, hrp = pcall(function()
		local p = Players.LocalPlayer
		return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	end)
	local from = if ok and hrp then hrp.Position else camPos()
	if from and (from - pos).Magnitude < radius then
		CombatFx.shake(amount * (1 - (from - pos).Magnitude / radius * 0.6))
	end
end
-- positive narrows the view (a hit), negative widens it (a blow taken, a dash)
function CombatFx.punch(deg: number)
	if not quality().effects or worldStageUp() then
		return
	end
	bindCamera()
	cam.punch = math.clamp(cam.punch + deg, -12, 12)
end

-- the screen: impact frames, tints, a vignette
local grade: ColorCorrectionEffect? = nil
local function gradeFx(): ColorCorrectionEffect?
	if grade and grade.Parent then
		return grade
	end
	local ok, g = pcall(function()
		local e = Instance.new("ColorCorrectionEffect")
		e.Name = "CombatFxImpact"
		e.Parent = Lighting
		return e
	end)
	grade = if ok then g else nil
	return grade
end
local impactGen = 0
-- one or two frames of an anime impact frame: black-on-white, or blown out white
function CombatFx.impactFrame(kind: string?)
	if not quality().effects then
		return
	end
	if worldStageUp() then
		local World3D = ui("World3D")
		local w = World3D and World3D.current()
		if w then
			pcall(w.impactFrame, w, kind)
		end
		return
	end
	local g = gradeFx()
	if not g then
		return
	end
	impactGen += 1
	local gen = impactGen
	if kind == "white" then
		g.Brightness, g.Contrast, g.Saturation = 0.55, 0.5, -0.6
	else
		g.Brightness, g.Contrast, g.Saturation = -0.1, 1.9, -1
	end
	later(0.07, function()
		if impactGen == gen then
			g.Brightness, g.Contrast, g.Saturation = 0, 0, 0
		end
	end)
end
function CombatFx.tint(color: Color3, seconds: number?)
	if not quality().effects then
		return
	end
	local g = gradeFx()
	if not g then
		return
	end
	local d = seconds or 0.4
	g.TintColor = color
	animate(d, function(k)
		g.TintColor = color:Lerp(WHITE, k)
	end, function()
		g.TintColor = WHITE
	end)
end
-- the screen's edges flush with a colour (a blow taken)
local edges: any = nil
function CombatFx.vignette(color: Color3, strength: number?)
	if not quality().effects then
		return
	end
	local ok = pcall(function()
		if not edges or not edges.gui.Parent then
			local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local gui = Instance.new("ScreenGui")
			gui.Name = "CombatFxScreen"
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 37
			gui.Parent = pg
			local list = {}
			for _, side in { { 0, 0, 1, 0.22, 90 }, { 0, 0.78, 1, 0.22, -90 }, { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 } } do
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundTransparency = 1
				f.Position = UDim2.fromScale(side[1], side[2])
				f.Size = UDim2.fromScale(side[3], side[4])
				local g = Instance.new("UIGradient")
				g.Rotation = side[5]
				g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
				g.Parent = f
				f.Parent = gui
				table.insert(list, f)
			end
			edges = { gui = gui, frames = list, gen = 0 }
		end
	end)
	if not ok or not edges then
		return
	end
	edges.gen += 1
	local gen = edges.gen
	local s = math.clamp(strength or 0.4, 0, 0.9)
	for _, f in edges.frames do
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - s
	end
	animate(0.45, function(k)
		if edges.gen == gen then
			for _, f in edges.frames do
				f.BackgroundTransparency = 1 - s * (1 - k) * (1 - k)
			end
		end
	end, function()
		if edges.gen == gen then
			for _, f in edges.frames do
				f.BackgroundTransparency = 1
			end
		end
	end)
end

-- HIT-STOP: your character's animations hold for a few frames on a heavy blow (and what you
-- hit holds too: client/MonsterAnim.hold), then carry on at the speed they had
local held: { [any]: number } = {}
local holdGen = 0
function CombatFx.hitstop(seconds: number, target: Instance?)
	if not quality().effects then
		return
	end
	local s = math.clamp(seconds, 0.02, 0.2)
	pcall(function()
		local ch = Players.LocalPlayer.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local animator = hum and hum:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				if held[track] == nil then
					held[track] = track.Speed
					track:AdjustSpeed(0)
				end
			end
		end
	end)
	if target then
		local MonsterAnim = sibling("MonsterAnim")
		if MonsterAnim and MonsterAnim.hold then
			pcall(MonsterAnim.hold, target, s)
		end
	end
	holdGen += 1
	local gen = holdGen
	task.delay(s, function()
		-- (the last hit-stop to start lets everything go)
		if holdGen == gen then
			for track, speed in held do
				pcall(function()
					track:AdjustSpeed(if speed > 0 then speed else 1)
				end)
			end
			table.clear(held)
		end
	end)
end

-- ── STATUSES ON A CHARACTER (the "Status" attribute the server keeps: "burn,poison") ──────
-- burning (flames and embers, a flickering light), poisoned (bubbles, green drips, a sick
-- haze), bleeding (a dark red pulse and drips of light: no blood), chilled (frost mist, ice
-- glints, a pale edge), webbed (strands round the legs), blinded (a dark cloud at the head),
-- stunned (stars turning over the head), weakened (purple motes sinking, a dim aura)
local STATUS_COLOR = {
	burn = Color3.fromRGB(255, 120, 40), poison = Color3.fromRGB(130, 230, 70), bleed = Color3.fromRGB(170, 20, 36),
	chill = Color3.fromRGB(150, 215, 255), root = Color3.fromRGB(235, 235, 228), blind = Color3.fromRGB(40, 30, 50),
	stun = Color3.fromRGB(255, 220, 110), weaken = Color3.fromRGB(150, 80, 220),
}
CombatFx.STATUS_COLOR = STATUS_COLOR
local carried: { [Instance]: any } = {}
local MAX_CARRIERS = 12

local function attach(parent: Instance, pos: Vector3?): Attachment
	local a = Instance.new("Attachment")
	a.Name = "CombatFxStatus"
	if pos then
		a.Position = pos
	end
	a.Parent = parent
	return a
end
local function statusRig(ch: Model, kind: string): any?
	local torso = ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("HumanoidRootPart")
	local head = ch:FindFirstChild("Head") or torso
	if not torso or not torso:IsA("BasePart") then
		return nil
	end
	local c = STATUS_COLOR[kind]
	local q = quality()
	local rate = q.scale * (if q.mobile then 0.6 else 1)
	local made: { Instance } = {}
	local function em(parent: Instance, o: any, r: number)
		o.rate = math.max(1, r * rate)
		-- (a shaped emitter fills the torso's volume; the rest come from their point)
		local pe = makeEmitter(if o.shape then torso :: Instance else parent, o)
		table.insert(made, pe)
		return pe
	end
	local mid = attach(torso, Vector3.new(0, 0, 0))
	table.insert(made, mid)
	local spin: any = nil
	if kind == "burn" then
		em(mid, { tex = "fire", color = cs(Color3.fromRGB(255, 220, 140), c), life = { 0.4, 0.7 }, speed = { 2, 4 }, spread = 25, accel = Vector3.new(0, 9, 0),
			bright = 2.5, spin = { -60, 60 }, size = { { 0, 1.4 }, { 1, 0.3 } }, transp = { { 0, 0.2 }, { 1, 1 } }, shape = Enum.ParticleEmitterShape.Box }, 14)
		em(mid, { tex = "ember", color = cs(Color3.fromRGB(255, 230, 160), c), life = { 0.8, 1.4 }, speed = { 2, 5 }, spread = 40, accel = Vector3.new(0, 7, 0), bright = 3, size = { { 0, 0.25 }, { 1, 0 } } }, 8)
		if q.lights then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = c, 10, 1.6, false
			l.Parent = mid
			table.insert(made, l)
			spin = function(t)
				l.Brightness = 1.3 + math.noise(t * 8, 1.7) * 0.9
			end
		end
	elseif kind == "poison" then
		em(mid, { tex = "bubble", color = cs(WHITE:Lerp(c, 0.5), c), life = { 0.8, 1.2 }, speed = { 1, 3 }, spread = 60, accel = Vector3.new(0, 3, 0), bright = 1.5, light = 0.6,
			size = { { 0, 0.1 }, { 0.3, 0.4 }, { 1, 0.5 } }, transp = { { 0, 0.2 }, { 0.85, 0.3 }, { 1, 1 } }, shape = Enum.ParticleEmitterShape.Box }, 6)
		em(mid, { tex = "drip", color = c, life = { 0.5, 0.8 }, speed = { 0.5, 1.5 }, spread = 30, accel = Vector3.new(0, -26, 0), orient = "up", bright = 2, light = 0.6,
			squash = if has("drip") then nil else { { 0, 0.6 }, { 1, 0.4 } }, size = { { 0, 0.26 }, { 1, 0.14 } }, shape = Enum.ParticleEmitterShape.Box }, 5)
		em(mid, { tex = "smoke", color = c:Lerp(BLACK, 0.3), light = 0.3, lit = 0.5, life = { 1, 1.5 }, speed = { 0.5, 1.5 }, spread = 180, size = { { 0, 1.5 }, { 1, 3 } }, transp = { { 0, 0.82 }, { 1, 1 } } }, 3)
	elseif kind == "bleed" then
		-- a dark red pulse of light, and drips of it (never blood)
		local pulse = em(mid, { tex = "glow", color = c, life = { 0.5, 0.5 }, bright = 2, light = 0.8, size = { { 0, 2.6 }, { 1, 3.6 } }, transp = { { 0, 0.55 }, { 1, 1 } }, locked = true }, 0)
		pulse.Enabled, pulse.Rate = false, 0
		em(mid, { tex = "drip", color = c:Lerp(Color3.fromRGB(255, 60, 70), 0.4), life = { 0.4, 0.7 }, speed = { 0.5, 1 }, spread = 25, accel = Vector3.new(0, -30, 0), orient = "up", bright = 2.5, light = 0.9,
			squash = if has("drip") then nil else { { 0, 0.6 }, { 1, 0.4 } }, size = { { 0, 0.22 }, { 1, 0.1 } }, shape = Enum.ParticleEmitterShape.Box }, 4)
		local last = 0
		spin = function(t)
			if t - last > 0.85 then
				last = t
				pcall(function()
					pulse:Emit(1)
				end)
			end
		end
	elseif kind == "chill" then
		em(mid, { tex = "smoke", color = c, light = 0.4, lit = 0.3, life = { 0.9, 1.4 }, speed = { 0.5, 1.5 }, spread = 180, accel = Vector3.new(0, -1.5, 0),
			size = { { 0, 1.2 }, { 1, 2.6 } }, transp = { { 0, 0.72 }, { 1, 1 } }, shape = Enum.ParticleEmitterShape.Box }, 6)
		em(mid, { tex = "flake", color = cs(WHITE, c), life = { 0.6, 1.1 }, speed = { 0.5, 2 }, spread = 180, bright = 3, spin = { -90, 90 }, size = { { 0, 0.35 }, { 1, 0 } }, shape = Enum.ParticleEmitterShape.Box }, 7)
	elseif kind == "root" then
		-- strands from the legs to the floor, and a web under the feet
		local hrp = ch:FindFirstChild("HumanoidRootPart") or torso
		local feet = attach(hrp, Vector3.new(0, -2.9, 0))
		table.insert(made, feet)
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local top = attach(hrp, Vector3.new(math.cos(a) * 0.6, -1.2 + (i % 2) * 0.6, math.sin(a) * 0.5))
			local bottom = attach(hrp, Vector3.new(math.cos(a + 0.5) * 1.8, -2.95, math.sin(a + 0.5) * 1.8))
			local b = beam(top, bottom, hrp)
			b.Color = cs(c)
			b.Transparency = ns(0.15)
			b.Width0, b.Width1 = 0.06, 0.12
			b.CurveSize0, b.CurveSize1 = 0.3, -0.3
			b.LightEmission, b.LightInfluence = 0.3, 0.6
			table.insert(made, top)
			table.insert(made, bottom)
			table.insert(made, b)
		end
		if has("web") then
			em(feet, { tex = "web", color = c, life = { 1.2, 1.2 }, orient = "vperp", light = 0.4, lit = 0.6, size = 4.5, transp = { { 0, 0.2 }, { 0.8, 0.3 }, { 1, 1 } }, locked = true }, 1)
		end
	elseif kind == "blind" then
		local h = attach(head :: Instance, Vector3.new(0, 0.2, 0))
		table.insert(made, h)
		em(h, { tex = "smoke", color = c, light = 0, lit = 0.2, life = { 0.8, 1.2 }, speed = { 0.3, 1 }, spread = 180, size = { { 0, 1 }, { 1, 2.2 } }, transp = { { 0, 0.35 }, { 1, 1 } } }, 8)
	elseif kind == "stun" then
		local h = attach(head :: Instance, Vector3.new(0, 1.2, 0))
		table.insert(made, h)
		local stars = {}
		for i = 0, 2 do
			local a = attach(head :: Instance, Vector3.new(0, 1.2, 0))
			table.insert(made, a)
			local pe = em(a, { tex = "star", color = cs(WHITE, c), life = { 0.25, 0.3 }, bright = 4, size = { { 0, 0.55 }, { 1, 0.2 } }, transp = { { 0, 0 }, { 1, 1 } }, locked = true }, 18)
			table.insert(stars, { a = a, ph = i / 3 * math.pi * 2, pe = pe })
		end
		spin = function(t)
			for _, s in stars do
				local ang = s.ph + t * 6
				s.a.Position = Vector3.new(math.cos(ang) * 1.1, 1.3 + math.sin(t * 9 + s.ph) * 0.12, math.sin(ang) * 1.1)
			end
		end
	elseif kind == "weaken" then
		em(mid, { tex = "dot", color = cs(WHITE:Lerp(c, 0.5), c), life = { 0.8, 1.2 }, speed = { 1, 2 }, spread = 30, dirn = Enum.NormalId.Bottom, accel = Vector3.new(0, -3, 0), bright = 2.5,
			size = { { 0, 0.3 }, { 1, 0 } }, shape = Enum.ParticleEmitterShape.Box }, 8)
		local hrp = ch:FindFirstChild("HumanoidRootPart") or torso
		local feet = attach(hrp, Vector3.new(0, -2.8, 0))
		table.insert(made, feet)
		em(feet, { tex = "glow", color = c:Lerp(BLACK, 0.4), light = 0.6, life = { 1, 1.3 }, orient = "vperp", size = { { 0, 3 }, { 1, 4.4 } }, transp = { { 0, 0.6 }, { 1, 1 } } }, 2)
	end
	return { made = made, spin = spin, kind = kind }
end

CombatFx._statusRig = function(...)
	return statusRig(...)
end
local function dropRig(r: any)
	for _, inst in r.made do
		pcall(function()
			if inst:IsA("ParticleEmitter") then
				inst.Enabled = false
				Debris:AddItem(inst, 1.5)
			else
				inst:Destroy()
			end
		end)
	end
end
CombatFx._dropRig = function(r)
	dropRig(r)
end
local function clearCarrier(ch: Instance)
	local c = carried[ch]
	if not c then
		return
	end
	for _, r in c.rigs do
		dropRig(r)
	end
	if c.highlight then
		pcall(function()
			c.highlight:Destroy()
		end)
	end
	carried[ch] = nil
end
local function refreshCarrier(ch: Model, list: { string })
	local c = carried[ch] or { rigs = {}, highlight = nil }
	carried[ch] = c
	local want = {}
	for _, kind in list do
		want[kind] = true
		if STATUS_COLOR[kind] and not c.rigs[kind] then
			local ok, r = pcall(statusRig, ch, kind)
			if ok and r then
				c.rigs[kind] = r
			end
		end
	end
	for kind, r in c.rigs do
		if not want[kind] then
			dropRig(r)
			c.rigs[kind] = nil
		end
	end
	-- the strongest status tints the body's edge (Roblox draws only so many Highlights: the
	-- nearest few get one)
	local top = list[1]
	for _, kind in { "stun", "burn", "chill", "poison", "bleed", "weaken", "root", "blind" } do
		if want[kind] then
			top = kind
			break
		end
	end
	if top and STATUS_COLOR[top] then
		if not c.highlight or not c.highlight.Parent then
			pcall(function()
				local h = Instance.new("Highlight")
				h.Name = "CombatFxStatus"
				h.DepthMode = Enum.HighlightDepthMode.Occluded
				h.FillTransparency = 0.82
				h.OutlineTransparency = 0.45
				h.Parent = ch
				c.highlight = h
			end)
		end
		if c.highlight then
			c.highlight.FillColor = STATUS_COLOR[top]
			c.highlight.OutlineColor = STATUS_COLOR[top]:Lerp(WHITE, 0.3)
		end
	elseif c.highlight then
		pcall(function()
			c.highlight:Destroy()
		end)
		c.highlight = nil
	end
end
local function parseStatus(v: any): { string }
	local out = {}
	if type(v) == "string" then
		for kind in string.gmatch(v, "[^,]+") do
			table.insert(out, kind)
		end
	end
	return out
end
-- look over every character near the camera, every quarter second
local watching = false
function CombatFx.watchStatuses()
	if watching then
		return
	end
	watching = true
	local acc = 0
	local t = 0
	pcall(function()
		RunService.Heartbeat:Connect(function(dt)
			t += dt
			for _, c in carried do
				for _, r in c.rigs do
					if r.spin then
						pcall(r.spin, t)
					end
				end
			end
			acc += dt
			if acc < 0.25 then
				return
			end
			acc = 0
			local eye = camPos()
			local seen = {}
			local list = {}
			for _, p in Players:GetPlayers() do
				local ch = p.Character
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
				local st = ch and ch:GetAttribute("Status")
				if hrp and type(st) == "string" and st ~= "" then
					local d = if eye then (hrp.Position - eye).Magnitude else 0
					if d < 160 then
						table.insert(list, { ch = ch, d = d, st = st })
					end
				end
			end
			table.sort(list, function(a, b)
				return a.d < b.d
			end)
			for i, e in list do
				if i > MAX_CARRIERS then
					break
				end
				seen[e.ch] = true
				refreshCarrier(e.ch, parseStatus(e.st))
			end
			for ch in carried do
				if not seen[ch] or not ch.Parent then
					clearCarrier(ch)
				end
			end
		end)
	end)
end
-- the moment a status takes hold (fx "status"): a burst in its colour where it landed
function CombatFx.statusHit(pos: Vector3, kind: string?)
	local c = STATUS_COLOR[kind or ""]
	if not c then
		return
	end
	local k = share(pos)
	if k <= 0 then
		return
	end
	emitAt("flare", pos, 1, c, 1)
	emitAt("ring", pos, 1, c, 1.1)
	if kind == "burn" then
		puff("flame", pos, 6, c, 1, k)
	elseif kind == "poison" then
		puff("bubbles", pos, 8, c, 1, k)
	elseif kind == "chill" then
		CombatFx.shards(pos, 4, c)
	elseif kind == "stun" then
		emitAt("star", pos + Vector3.new(0, 2, 0), 1, c, 1)
	elseif kind == "root" then
		puff("dust", pos - Vector3.new(0, 2.6, 0), 5, Color3.fromRGB(220, 220, 210), 1, k)
	elseif kind == "weaken" or kind == "blind" then
		puff("inward", CFrame.new(pos), 10, c, 1, k)
	elseif kind == "bleed" then
		puff("drips", pos, 8, c, 1, k)
	end
end

-- ── the duel's count-in: the number punches onto the screen, the floor answers ──────────────
local count: any = nil
local function countLabel(): any
	if count and count.label.Parent then
		return count
	end
	local ok = pcall(function()
		local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local gui = Instance.new("ScreenGui")
		gui.Name = "CombatFxCount"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 41
		gui.Parent = pg
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.4)
		label.Size = UDim2.fromScale(0.6, 0.25)
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = WHITE
		label.TextStrokeTransparency = 0.2
		label.TextTransparency = 1
		label.Text = ""
		label.Parent = gui
		local scale = Instance.new("UIScale")
		scale.Parent = label
		count = { gui = gui, label = label, scale = scale, gen = 0 }
	end)
	return if ok then count else nil
end
local function punchText(text: string, color: Color3, hold: number)
	local c = countLabel()
	if not c then
		return
	end
	c.gen += 1
	local gen = c.gen
	c.label.Text = text
	c.label.TextColor3 = color
	c.label.TextStrokeColor3 = color:Lerp(BLACK, 0.75)
	animate(hold, function(k)
		if c.gen ~= gen then
			return
		end
		local inK = math.clamp(k / 0.18, 0, 1)
		c.scale.Scale = 2.4 - 1.4 * (1 - (1 - inK) ^ 3) + (if k > 0.7 then (k - 0.7) * 0.6 else 0)
		c.label.TextTransparency = if k < 0.7 then 0 else (k - 0.7) / 0.3
		c.label.TextStrokeTransparency = 0.2 + 0.8 * (if k < 0.7 then 0 else (k - 0.7) / 0.3)
	end, function()
		if c.gen == gen then
			c.label.TextTransparency = 1
			c.label.TextStrokeTransparency = 1
		end
	end)
end
local function myFeet(): Vector3?
	local ok, p = pcall(function()
		return Players.LocalPlayer.Character.HumanoidRootPart.Position
	end)
	return if ok and typeof(p) == "Vector3" then p - Vector3.new(0, 2.85, 0) else nil
end
function CombatFx.duelCount(num: number?)
	local v = tonumber(num) or 3
	punchText(tostring(v), Color3.fromRGB(255, 236, 200), 0.9)
	local feet = myFeet()
	if feet then
		CombatFx.groundRing(feet, Color3.fromRGB(255, 214, 120), 2 + v * 1.4, { glow = false })
	end
	CombatFx.shake(0.12)
end
function CombatFx.duelGo()
	punchText("FIGHT", Color3.fromRGB(255, 90, 80), 1.1)
	local feet = myFeet()
	if feet then
		CombatFx.groundRing(feet, WHITE, 9, { dust = true })
		emitAt("flare", feet + Vector3.new(0, 3, 0), 1, WHITE, 2.4)
	end
	CombatFx.impactFrame("white")
	CombatFx.shake(0.4)
	CombatFx.punch(4)
end
function CombatFx.duelEnd(won: boolean)
	punchText(if won then "VICTORY" else "DEFEAT", if won then Color3.fromRGB(255, 214, 110) else Color3.fromRGB(170, 180, 200), 2.2)
	local feet = myFeet()
	if won and feet then
		local at = feet + Vector3.new(0, 3, 0)
		puff("motes", feet + Vector3.new(0, 0.5, 0), 30, Color3.fromRGB(255, 214, 110), 1.6, share(at))
		puff("rays", at, 1, Color3.fromRGB(255, 214, 110), 2)
		CombatFx.light(at, Color3.fromRGB(255, 214, 110), 5, 8, 20, 1.4)
	elseif not won then
		CombatFx.tint(Color3.fromRGB(150, 160, 190), 1.2)
	end
end

-- ── ELITES: an aura by affix while it lives (the server marks the model: Elite = affix) ─────
-- armored: a metallic sheen (glints running over it); swift: speed lines (a trail behind it,
-- streaks); vampiric: a red mist and motes drawn into it; volatile: an unstable orange flicker
-- (its light stutters, embers crackle off it)
local AFFIX_COLOR = {
	armored = Color3.fromRGB(205, 212, 224), swift = Color3.fromRGB(120, 230, 255),
	vampiric = Color3.fromRGB(220, 50, 80), volatile = Color3.fromRGB(255, 150, 40),
	shielded = Color3.fromRGB(150, 200, 255), berserk = Color3.fromRGB(255, 70, 40),
	regenerating = Color3.fromRGB(110, 230, 130), summoner = Color3.fromRGB(180, 110, 255),
}
CombatFx.AFFIX_COLOR = AFFIX_COLOR
local elites: { [Instance]: any } = {}
local function bodyOf(model: Instance): (BasePart?, Vector3)
	local root = (model :: any).PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	local size = Vector3.new(3, 5, 3)
	pcall(function()
		local _, s = (model :: Model):GetBoundingBox()
		size = s
	end)
	return if root and root:IsA("BasePart") then root else nil, size
end
local function eliteRig(model: Instance, affix: string): any?
	local root, size = bodyOf(model)
	if not root then
		return nil
	end
	local c = AFFIX_COLOR[affix] or WHITE
	local q = quality()
	local rate = q.scale * (if q.mobile then 0.6 else 1)
	local made: { Instance } = {}
	local function att(pos: Vector3): Attachment
		local a = Instance.new("Attachment")
		a.Name = "CombatFxElite"
		a.Position = pos
		a.Parent = root
		table.insert(made, a)
		return a
	end
	-- (a box the size of the body, carried with it, for particles all over it)
	local shell = newPart({ Name = "EliteShell", Transparency = 1, Size = Vector3.new(size.X * 0.7, size.Y * 0.8, size.Z * 0.7), CFrame = (root :: BasePart).CFrame, Massless = true }, nil)
	shell.Anchored = false
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = root, shell
	weld.Parent = shell
	shell.Parent = model
	table.insert(made, shell)
	local function em(parent: Instance, o: any, r: number): ParticleEmitter
		o.rate = math.max(1, r * rate)
		local pe = makeEmitter(parent, o)
		table.insert(made, pe)
		return pe
	end
	local box = { shape = Enum.ParticleEmitterShape.Box, shapeStyle = Enum.ParticleEmitterShapeStyle.Surface }
	local function boxed(o: any): any
		for k, v in box do
			o[k] = v
		end
		return o
	end
	local step: any = nil
	if affix == "armored" then
		em(shell, boxed({ tex = "flare", color = cs(WHITE, c), life = { 0.25, 0.4 }, bright = 5, spin = { -60, 60 }, size = { { 0, 0 }, { 0.4, 0.9 }, { 1, 0 } } }), 5)
		em(shell, boxed({ tex = "spark", color = cs(WHITE, c), life = { 0.3, 0.6 }, speed = { 1, 3 }, spread = 180, accel = Vector3.new(0, -12, 0), bright = 3, size = { { 0, 0.2 }, { 1, 0 } } }), 3)
	elseif affix == "swift" then
		local top = att(Vector3.new(0, size.Y * 0.35, 0))
		local bottom = att(Vector3.new(0, -size.Y * 0.35, 0))
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = top, bottom
		tr.Lifetime = 0.28
		tr.MinLength = 0.2
		tr.LightEmission = 1
		tr.Brightness = 2
		tr.FaceCamera = false
		tr.Color = cs(WHITE, c)
		tr.Transparency = ns({ { 0, 0.45 }, { 1, 1 } })
		tr.WidthScale = ns({ { 0, 1 }, { 1, 0.3 } })
		tr.Parent = root
		table.insert(made, tr)
		em(shell, boxed({ tex = "streak", color = cs(WHITE, c), life = { 0.15, 0.25 }, speed = { 0.5, 1 }, orient = "up", bright = 3, size = { { 0, size.Y * 0.35 }, { 1, 0 } }, transp = { { 0, 0.3 }, { 1, 1 } } }), 10)
	elseif affix == "vampiric" then
		em(shell, boxed({ tex = "smoke", color = c:Lerp(BLACK, 0.35), light = 0.3, lit = 0.4, life = { 1, 1.6 }, speed = { 0.5, 1.5 }, spread = 180, spin = { -30, 30 }, size = { { 0, 1.5 }, { 1, 3.5 } }, transp = { { 0, 0.7 }, { 1, 1 } } }), 6)
		local pull = em(shell, { tex = "dot", color = cs(WHITE:Lerp(c, 0.5), c), life = { 0.5, 0.7 }, speed = { 4, 6 }, bright = 3, size = { { 0, 0.35 }, { 1, 0.05 } },
			shape = Enum.ParticleEmitterShape.Sphere, shapeStyle = Enum.ParticleEmitterShapeStyle.Surface, inward = true }, 8)
		local _ = pull
	elseif affix == "volatile" then
		em(shell, boxed({ tex = "ember", color = cs(Color3.fromRGB(255, 230, 160), c), life = { 0.4, 0.8 }, speed = { 3, 7 }, spread = 180, drag = 2, accel = Vector3.new(0, 5, 0), bright = 4, size = { { 0, 0.35 }, { 1, 0 } } }), 12)
		local crackle = em(shell, boxed({ tex = "flare", color = cs(WHITE, c), life = { 0.06, 0.1 }, bright = 6, size = { { 0, 0.6 }, { 1, 1.6 } } }), 0)
		crackle.Enabled = false
		if q.lights then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = c, 12 + size.Y, 2, false
			l.Parent = root
			table.insert(made, l)
			local last = 0
			step = function(t)
				local n1 = math.noise(t * 9, 3.3)
				l.Brightness = math.max(0, 1.8 + n1 * 3)
				if t - last > 0.35 and n1 > 0.2 then
					last = t
					pcall(function()
						crackle:Emit(1)
					end)
				end
			end
		end
	end
	return { made = made, step = step, affix = affix }
end
CombatFx._eliteRig = eliteRig -- (tests)
local function dropElite(model: Instance)
	local e = elites[model]
	if not e then
		return
	end
	elites[model] = nil
	for _, inst in e.made do
		pcall(function()
			if inst:IsA("ParticleEmitter") then
				inst.Enabled = false
				inst.Parent = nil
			else
				inst:Destroy()
			end
		end)
	end
end
local watchingElites = false
-- every half second, the elites near the camera get their aura; the dead and the far lose it
function CombatFx.watchElites(folderOf: (() -> Instance?)?)
	if watchingElites then
		return
	end
	watchingElites = true
	local acc, t = 0, 0
	local find = folderOf or function(): Instance?
		local world = Workspace:FindFirstChild("BitLevelingLive")
		return world and world:FindFirstChild("LiveNPCs")
	end
	pcall(function()
		RunService.Heartbeat:Connect(function(dt)
			t += dt
			for _, e in elites do
				if e.step then
					pcall(e.step, t)
				end
			end
			acc += dt
			if acc < 0.5 then
				return
			end
			acc = 0
			local ok, folder = pcall(find)
			local eye = camPos()
			local seen = {}
			if ok and folder then
				for _, m in folder:GetChildren() do
					local affix = m:GetAttribute("Elite")
					if type(affix) == "string" and AFFIX_COLOR[affix] then
						local hum = m:FindFirstChildOfClass("Humanoid")
						local root = (m :: any).PrimaryPart
						local alive = hum == nil or hum.Health > 0
						local close = not (eye and root) or (root.Position - eye).Magnitude < 200
						if alive and close then
							seen[m] = true
							if not elites[m] then
								local okR, r = pcall(eliteRig, m, affix)
								if okR and r then
									elites[m] = r
								end
							end
						end
					end
				end
			end
			for m in elites do
				if not seen[m] or not m.Parent then
					dropElite(m)
				end
			end
		end)
	end)
end
-- an elite steps out: a pillar in its colour, a ring, a flare, its name over it
function CombatFx.elite(pos: Vector3, affix: string?)
	local c = AFFIX_COLOR[affix or ""] or Color3.fromRGB(255, 200, 120)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local feet = pos - Vector3.new(0, 2.8, 0)
	CombatFx.groundRing(feet, c, 7, { dust = true })
	emitAt("flare", pos, 1, c, 2.4)
	emitAt("burst", pos, 1, c, 1.8)
	puff("streaks", pos, 14, c, 1.4, k)
	livePart(Enum.PartType.Cylinder, { Size = Vector3.new(30, 4, 4), Color = c, CFrame = CFrame.new(feet + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.2 }, 0.8, function(p, t)
		p.Size = Vector3.new(30, 4 * (1 - t) + 0.1, 4 * (1 - t) + 0.1)
		p.Transparency = 0.2 + 0.8 * t
	end)
	CombatFx.light(pos, c, 7, 8, 24, 0.9)
	CombatFx.shakeAt(pos, 0.35, 60)
end

-- ── TRAPS, BURSTS, SLAMS: what lands when a marked blow comes down ──────────────────────
-- a spike plate: spikes burst up through the floor across the circle, dust, and they sink
function CombatFx.trapSpikes(center: Vector3, radius: number, hit: boolean?)
	local k = share(center)
	if k <= 0 then
		return
	end
	local r = math.max(2, radius)
	local count = n(math.clamp(math.floor(r * 1.4), 6, 16), k)
	local steel = Color3.fromRGB(150, 150, 160)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + math.random() * 0.5
		local d = math.sqrt(math.random()) * r * 0.9
		local base = center + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local h = 2.4 + math.random() * 1.8
		local w = 0.35 + math.random() * 0.25
		local tilt = CFrame.Angles((math.random() - 0.5) * 0.4, math.random() * 6, (math.random() - 0.5) * 0.4)
		livePart(Enum.PartType.Block, { Size = Vector3.new(w, h, w), Color = steel, Material = Enum.Material.Metal, CFrame = CFrame.new(base - Vector3.new(0, h / 2, 0)) * tilt }, 0.9, function(p, t)
			-- up fast, hold, back down
			local up = if t < 0.12 then t / 0.12 elseif t < 0.6 then 1 else 1 - (t - 0.6) / 0.4
			local e = 1 - (1 - up) * (1 - up)
			p.CFrame = CFrame.new(base + Vector3.new(0, -h / 2 + h * 0.95 * e, 0)) * tilt
			p.Transparency = if t > 0.85 then (t - 0.85) * 6.6 else 0
		end)
	end
	CombatFx.dust(center, r * 0.25, 10, Color3.fromRGB(140, 128, 116))
	puff("sparks", center + Vector3.new(0, 0.5, 0), 10, Color3.fromRGB(255, 220, 170), 1, k)
	if hit then
		emitAt("flare", center + Vector3.new(0, 1.5, 0), 1, Color3.fromRGB(255, 120, 90), 1.4)
	end
end
-- a volatile elite bursts: a fireball, a ring as wide as the mark, smoke, rocks
function CombatFx.volatileBurst(center: Vector3, radius: number)
	local c = AFFIX_COLOR.volatile
	local k = share(center)
	if k <= 0 then
		return
	end
	local at = center + Vector3.new(0, 1.5, 0)
	CombatFx.impact(at, { color = c, element = "fire", weight = 3, scale = 1.4 })
	CombatFx.groundRing(center, c, radius, { dust = true })
	puff("fireball", at, 4, c, 2.2, k)
	puff("smoke", at, 6, Color3.fromRGB(60, 50, 46), 2.2, k)
	CombatFx.debris(center, 6, Color3.fromRGB(80, 60, 50), radius * 0.6, 0.7)
	CombatFx.shakeAt(center, 0.7, 70)
end
-- a boss's marked blow comes down: a slam across the mark, dust off its edge, a crack of light
function CombatFx.slam(center: Vector3, radius: number, color: Color3?, hit: boolean?)
	local c = color or Color3.fromRGB(255, 80, 70)
	local k = share(center)
	if k <= 0 then
		return
	end
	CombatFx.groundRing(center, c, radius, { dust = true })
	emitAt("flare", center + Vector3.new(0, 1, 0), 1, c, math.min(4, radius * 0.3))
	puff("dust", center, 8, Color3.fromRGB(150, 140, 128), math.min(3, radius * 0.25), k)
	if radius > 6 then
		CombatFx.debris(center, 4, nil, radius * 0.5, 0.7)
	end
	CombatFx.light(center + Vector3.new(0, 2, 0), c, 5, radius * 0.6, radius * 1.6, 0.45)
	if hit then
		CombatFx.shakeAt(center, 0.5, radius + 30)
	end
end

-- ── CHESTS, BOSS MOVES, SEALS ─────────────────────────────────────────────────────────
-- a chest opened: a burst of light from inside, coins and crystals arcing out (a boss's hoard:
-- gold, more of it)
function CombatFx.chest(pos: Vector3, big: boolean?, weapon: boolean?, potion: boolean?, mine: boolean?)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local gold = Color3.fromRGB(255, 206, 90)
	local blue = Color3.fromRGB(110, 190, 255)
	local at = pos + Vector3.new(0, 1, 0)
	emitAt("flare", at, 1, if big then gold else WHITE:Lerp(gold, 0.5), if big then 3 else 2)
	emitAt("rays", at, 1, gold, if big then 2.2 else 1.4)
	puff("motes", at, if big then 30 else 14, gold, 1.2, k)
	puff("streaks", at, 10, gold, 0.9, k)
	local coins = n(if big then 16 else 8, k)
	for i = 1, coins do
		local crystal = i % 3 == 0
		local a = math.random() * math.pi * 2
		local d = 2 + math.random() * (if big then 6 else 4)
		local up = 4 + math.random() * 4
		local to = pos + Vector3.new(math.cos(a) * d, -0.8, math.sin(a) * d)
		local spin = math.random() * 10
		livePart(if crystal then Enum.PartType.Block else Enum.PartType.Cylinder, {
			Size = if crystal then Vector3.new(0.35, 0.6, 0.35) else Vector3.new(0.08, 0.45, 0.45),
			Color = if crystal then blue else gold,
			Material = if crystal then Enum.Material.Neon else Enum.Material.Metal,
			CFrame = CFrame.new(at),
		}, 0.9 + math.random() * 0.3, function(p, t)
			local here = at:Lerp(to, t) + Vector3.new(0, math.sin(t * math.pi) * up, 0)
			p.CFrame = CFrame.new(here) * CFrame.Angles(spin * t, spin * t * 1.3, 0)
			p.Transparency = if t > 0.8 then (t - 0.8) * 5 else 0
		end)
	end
	if weapon then
		emitAt("star", at + Vector3.new(0, 1.5, 0), 1, Color3.fromRGB(255, 240, 200), 1.4)
	end
	if potion then
		puff("plus", at, 5, Color3.fromRGB(110, 240, 150), 0.9, k)
	end
	CombatFx.light(at, gold, if big then 8 else 5, 6, if big then 26 else 16, 1)
	if mine then
		CombatFx.shake(if big then 0.3 else 0.12)
	end
end
-- the boss calls its own: a summoning circle under it, a pillar, a flare where each comes
function CombatFx.bossSummon(pos: Vector3, count: number?)
	local purple = Color3.fromRGB(170, 90, 255)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local feet = pos - Vector3.new(0, 3, 0)
	emitAt("runes", CFrame.new(feet + Vector3.new(0, 0.2, 0)), 1, purple, 3)
	CombatFx.groundRing(feet, purple, 10)
	puff("inward", CFrame.new(pos), 20, purple, 2, k)
	livePart(Enum.PartType.Cylinder, { Size = Vector3.new(40, 3, 3), Color = purple, CFrame = CFrame.new(feet + Vector3.new(0, 20, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.3 }, 1, function(p, t)
		p.Size = Vector3.new(40, 3 + 4 * math.sin(t * math.pi), 3 + 4 * math.sin(t * math.pi))
		p.Transparency = 0.3 + 0.7 * t
	end)
	for i = 1, math.clamp(tonumber(count) or 2, 1, 4) do
		later(0.1 * i, function()
			local a = math.random() * math.pi * 2
			emitAt("flare", pos + Vector3.new(math.cos(a) * 6, 1, math.sin(a) * 6), 1, purple, 1.6)
		end)
	end
	CombatFx.light(pos, purple, 6, 10, 28, 1)
	CombatFx.shakeAt(pos, 0.4, 90)
end
-- the boss is open to blows for a moment: its armour's cracks glow, a ring pulses at its feet
function CombatFx.bossOpen(pos: Vector3, time: number?, model: Instance?)
	local gold = Color3.fromRGB(255, 214, 110)
	local t = math.clamp(tonumber(time) or 2, 0.5, 5)
	local k = share(pos)
	if k <= 0 then
		return
	end
	local feet = pos - Vector3.new(0, 3, 0)
	if model then
		local _, size = bodyOf(model)
		feet = Vector3.new(pos.X, pos.Y - size.Y * 0.45, pos.Z)
		pcall(function()
			local h = Instance.new("Highlight")
			h.Name = "CombatFxOpen"
			h.FillColor = gold
			h.OutlineColor = WHITE
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.FillTransparency = 0.6
			h.OutlineTransparency = 0
			h.Parent = model
			animate(t, function(a)
				local pulse = 0.5 + 0.5 * math.sin(a * t * 14)
				h.FillTransparency = 0.55 + 0.35 * pulse
				h.OutlineTransparency = a * 0.8
			end, function()
				h:Destroy()
			end)
			Debris:AddItem(h, t + 0.5)
		end)
	end
	for i = 0, math.floor(t / 0.5) - 1 do
		later(i * 0.5, function()
			CombatFx.groundRing(feet, gold, 6 + i, { glow = i == 0 })
			emitAt("star", pos + Vector3.new((math.random() - 0.5) * 3, math.random() * 3, (math.random() - 0.5) * 3), 1, gold, 0.9)
			puff("sparks", pos, 6, gold, 1, k)
		end)
	end
	CombatFx.light(pos, gold, 5, 8, 18, t)
end
-- a sealed Gate turns you back: a red barrier flares where you stand
function CombatFx.sealed(pos: Vector3, mine: boolean?)
	local red = Color3.fromRGB(255, 50, 60)
	local k = share(pos)
	if k > 0 then
		CombatFx.sphere(pos, red, 3, 5.5, 0.6, Enum.Material.ForceField, 0.05)
		emitAt("hex", pos, 1, red, 2)
		emitAt("flare", pos, 1, red, 1.6)
		CombatFx.groundRing(pos - Vector3.new(0, 2.8, 0), red, 5)
		CombatFx.light(pos, red, 6, 6, 16, 0.6)
	end
	if mine then
		CombatFx.vignette(red, 0.45)
		CombatFx.shake(0.25)
	end
end

-- ── the fight's messages CombatFx draws on its own (client/HunterLive hands it every one) ────
local function v3t(t: any): Vector3?
	if typeof(t) == "Vector3" then
		return t
	end
	if type(t) == "table" and type(t[1]) == "number" then
		return Vector3.new(t[1], t[2] or 0, t[3] or 0)
	end
	return nil
end
local function nearestModel(pos: Vector3, attr: string?): Instance?
	local best, bd = nil, 30
	pcall(function()
		local world = Workspace:FindFirstChild("BitLevelingLive")
		local folder = world and world:FindFirstChild("LiveNPCs")
		if not folder then
			return
		end
		for _, m in folder:GetChildren() do
			local root = (m :: any).PrimaryPart
			if root and (not attr or m:GetAttribute(attr)) then
				local d = (root.Position - pos).Magnitude
				if d < bd then
					best, bd = m, d
				end
			end
		end
	end)
	return best
end
CombatFx.nearestModel = nearestModel
-- the first monster carrying an attribute (the boss: "Boss")
function CombatFx.findModel(attr: string): Instance?
	local found = nil
	pcall(function()
		local world = Workspace:FindFirstChild("BitLevelingLive")
		local folder = world and world:FindFirstChild("LiveNPCs")
		for _, m in (if folder then folder:GetChildren() else {}) do
			if m:GetAttribute(attr) then
				local hum = m:FindFirstChildOfClass("Humanoid")
				if not hum or hum.Health > 0 then
					found = m
					break
				end
			end
		end
	end)
	return found
end
local ON: { [string]: (any) -> () } = {}
function ON.elite(d)
	local at = v3t(d.at)
	if at then
		CombatFx.elite(at, d.affix)
		local CW = sibling("CombatWorld")
		if CW and CW.word then
			pcall(CW.word, at + Vector3.new(0, 4, 0), string.upper(tostring(d.name or d.affix or "ELITE")), AFFIX_COLOR[d.affix or ""])
		end
	end
end
function ON.chest(d)
	local at = v3t(d.at)
	if at then
		CombatFx.chest(at, d.big == true, d.weapon == true, d.potion == true, d.player ~= nil and d.player == ctx.me)
	end
end
function ON.bossSummon(d)
	local at = v3t(d.at)
	if at then
		CombatFx.bossSummon(at, d.n)
	end
end
function ON.bossOpen(d)
	local at = v3t(d.at)
	if at then
		CombatFx.bossOpen(at, d.time, nearestModel(at, "Boss"))
		local CW = sibling("CombatWorld")
		if CW and CW.word then
			pcall(CW.word, at + Vector3.new(0, 6, 0), "OPEN!", Color3.fromRGB(255, 214, 110))
		end
	end
end
function ON.sealed(d)
	local at = v3t(d.at)
	if at then
		CombatFx.sealed(at, true)
	end
end
function ON.status(d)
	local at = v3t(d.at)
	if at then
		CombatFx.statusHit(at + Vector3.new(0, 0.5, 0), d.kind)
		if d.player == ctx.me then
			CombatFx.vignette(STATUS_COLOR[d.kind or ""] or WHITE, 0.25)
		end
	end
end
function ON.allyDown(d)
	local at = v3t(d.at)
	if at then
		CombatFx.allyDown(at)
	end
end
function ON.duelCount(d)
	CombatFx.duelCount(d.n)
end
function ON.duelGo(_d)
	CombatFx.duelGo()
end
function ON.duelEnd(d)
	CombatFx.duelEnd(d.winner ~= nil and d.winner == ctx.me)
end
CombatFx.ON = ON
-- draw a fight message, if it's one of these (true if it was)
function CombatFx.combat(d: any): boolean
	if type(d) ~= "table" or type(d.fx) ~= "string" then
		return false
	end
	local f = ON[d.fx]
	if not f then
		return false
	end
	local ok = pcall(f, d)
	return ok
end

-- (tests, and the contact sheets)
function CombatFx.counts(): any
	local busy = 0
	for _, list in rigs do
		for _, r in list do
			if r.busy then
				busy += 1
			end
		end
	end
	return { banks = bankCount, lights = #lights, parts = partsOut, pooledParts = #partPool, rigsBusy = busy, jobs = #jobs, carriers = (function()
		local c = 0
		for _ in carried do
			c += 1
		end
		return c
	end)() }
end

local _ = TweenService
return CombatFx
