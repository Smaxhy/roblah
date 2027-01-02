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

	(v-boost) THE TEXTURES AT RUN TIME: the 35 generated textures ship inside the place
	(Hunter/FxTexturePack) and are built at start with EditableImage (client/FxTextures, started
	by CombatFx.init). Particles, beams and trails can't take one (their docs say asset URIs
	only), so the textured layer is our own (client/FxSprites): camera-facing sprites (hit-sparks,
	halos, sparks that fall and skid, smoke and dust, flames from the fire flipbook, shards,
	leaves, bubbles...) and planes (rings and glyphs on the ground or across a blow, a slash's
	crescent, scorch marks and glowing cracks). Where EditableImage isn't allowed or the device
	has no room, nothing changes: the Neon flash layer and Roblox's own particles look as before.

	(v-boost) THE PC TIER (CombatFx.tier() == "high": a PC at a graphics level of 7+ or
	Automatic, with the full "3D fight effects"; a phone, a low level or Lite keep today's caps):
	post-processing (client/PostFx: a bloom tuned for the Neon and the sprites, a colour punch on
	crits and ultimates, the exposure and sun's rays flashing on an S-rank move, depth of field on
	an ultimate and in cutscenes, a red/cyan fringe on an impact frame), 340 pooled parts, 14
	flare lights and 4 spot lights pooling light on the floor, 260 sprites and 36 planes, sparks
	that fall and skid, smoke and dust puffs, scorch and crack planes, debris that bounces, a Glass
	shockwave that bends the picture behind a heavy blow, longer afterimages, a heavier flinch on a
	monster struck. Reduced motion takes the post-processing away (and shake, punch, slow-mo and
	flashes, as before); cleanup() puts every sprite, plane, light and effect back.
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
local Watch = require(script.Parent:WaitForChild("FxWatch"))

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- ── where things go ──────────────────────────────────────────────────────────
local ctx: any = { root = nil, me = nil }
function CombatFx.init(opts: any)
	for k, v in opts or {} do
		ctx[k] = v
	end
	-- (v-boost) the textured layer: where it draws, and the textures built in the background
	CombatFx._initTextures()
end

local function rootFolder(): Instance?
	if ctx.root then
		if Watch.alive(ctx.root) then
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

CombatFx.rootFolder = rootFolder

-- WHOSE IT IS. Everything that draws shares the caps below, so in a crowd your own move used to find no
-- room among six monsters' and two friends'. What somebody else does is drawn inside asTheirs (it stays
-- theirs through its later beats): it stops at SHARE of each cap, and the rest is always yours.
CombatFx.SHARE = 0.55
function CombatFx.asTheirs(f: (...any) -> ...any, ...: any): (boolean, ...any)
	local was = Watch.theirs
	Watch.theirs = true
	local r = table.pack(pcall(f, ...))
	Watch.theirs = was
	if not r[1] then
		Watch.fail("somebody else's effect", r[2])
	end
	return table.unpack(r, 1, r.n)
end
function CombatFx.isTheirs(): boolean
	return Watch.theirs
end

local poolFolder: Instance? = nil
-- (if the folder is ever taken away, what stood in it is gone with it: the pools start again, or every
-- effect after that would quietly move a part that is no longer in the world)
local poolLost: { () -> () } = {}
function CombatFx.onPoolLost(forget: () -> ())
	table.insert(poolLost, forget)
end
local function pool(): Instance?
	if poolFolder then
		if Watch.alive(poolFolder) then
			return poolFolder
		end
		poolFolder = nil
		for _, forget in poolLost do
			forget()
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

local Q = { scale = 1, lights = true, effects = true, mobile = false, reduced = false, device = 1, low = false, tier = "base" }
local qAt = -10
-- (v-flash) the device's own graphics level (Roblox's menu: Automatic, or 1 to 10), read
-- defensively: anything that can't be read counts as full
local function deviceLevel(): number
	local ok, lvl = pcall(function()
		return (UserSettings() :: any).GameSettings.SavedQualityLevel
	end)
	if not ok or typeof(lvl) ~= "EnumItem" then
		return 1
	end
	local v = tonumber((lvl :: any).Value) or 0
	if v <= 0 then
		return 1 -- (Automatic: Roblox scales the world itself; the effects stay as they are)
	end
	return if v <= 3 then 0.5 elseif v <= 6 then 0.78 else 1
end
CombatFx.deviceLevel = deviceLevel
CombatFx.forceDevice = nil :: number? -- (tests: pretend the device's level)
local function quality(): any
	local now = os.clock()
	if now - qAt < 0.5 then
		return Q
	end
	qAt = now
	local Kit = ui("Kit")
	local Fx3D = ui("Fx3D")
	local Motion = ui("Motion")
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
	-- (v-flash) the Reduced motion setting (UI/Motion): no shake, punch, slow-mo or screen flash
	Q.reduced = Motion ~= nil and (Motion.level == "reduced")
	Q.device = CombatFx.forceDevice or deviceLevel()
	Q.scale *= Q.device
	if Q.device < 0.6 and Q.mobile then
		Q.lights = false
	end
	Q.low = Q.mobile or Q.device < 0.6 or Q.scale < 0.6
	-- (v-boost) the tier: "high" a PC at a high graphics level with the full effects, "low" a
	-- phone or a low level (today's caps), "base" anything between
	local forced = CombatFx.forceTier
	if forced == "high" or forced == "base" or forced == "low" then
		Q.tier = forced
		if forced == "low" then
			Q.low = true
		elseif forced == "high" then
			Q.low = false
		end
	else
		Q.tier = if Q.low then "low" elseif not Q.mobile and Q.device >= 0.95 and Q.scale >= 0.9 and Q.lights then "high" else "base"
	end
	local S = sibling("FxSprites")
	if S and S.tune then
		pcall(S.tune, Q.tier)
	end
	local P = sibling("PostFx")
	if P and P.tune then
		pcall(P.tune, Q.tier, Q.reduced, Q.effects)
	end
	return Q
end
CombatFx.quality = quality
CombatFx.forceTier = nil :: string? -- (tests and the contact sheets: "high" | "base" | "low")
-- (v-boost) which tier this client draws at, and whether it's the PC's high one
function CombatFx.tier(): string
	return quality().tier
end
function CombatFx.high(): boolean
	return quality().tier == "high"
end
-- (read the settings again now: they changed)
function CombatFx.refresh()
	qAt = -10
end

-- (v-boost) the textured layer (client/FxSprites) and the textures it draws with
-- (client/FxTextures): started once, in the background, never an error
function CombatFx._initTextures()
	pcall(function()
		local S = sibling("FxSprites")
		if S and S.init then
			S.init({ root = ctx.root })
		end
		local Sh = sibling("FxShipped")
		if Sh then
			Sh.wake = CombatFx._clock
			Sh.tune(quality().tier)
			Sh.warm()
		end
		if S and S.ours and ctx.textures ~= false then
			CombatFx.pictures(true)
		end
	end)
end
-- what the effects are drawn with: Roblox's own particles and beams (false, how the game runs), or the
-- pictures and shapes made on this device (true: the mod menu's "Effect pictures", to compare)
function CombatFx.pictures(ours: boolean?): boolean
	local S, T, G = sibling("FxSprites"), sibling("FxTextures"), sibling("GemMesh")
	if ours ~= nil and S and T then
		S.ours = ours
		if G then
			G.on = ours
		end
		if ours then
			T.start({ tier = if quality().tier == "high" then "high" else "base" })
			if G then
				G.start()
			end
		end
	end
	return S ~= nil and S.ours == true
end
CombatFx._clock = nil :: any -- (the animation clock's starter, set below)
-- the sprite layer: our own pictures where this client could build them, what ships with Roblox
-- where it couldn't (client/FxShipped). It never waits for the pictures
local function SP(): any
	local S = sibling("FxSprites")
	if S and CombatFx._clock then
		CombatFx._clock()
	end
	return S
end
CombatFx._sprites = SP
local function POST(): any
	local P = sibling("PostFx")
	return if P and P.enabled then P else nil
end

-- ── the budget: particles in the last moment, distance from the camera ─────────────
local spent = { n = 0, t = os.clock() }
CombatFx._post = POST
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
	local k = q.scale * (if q.mobile then (if Watch.theirs then 0.58 else 0.75) else 1)
	local rate = spent.n * 2 -- (a half-second's worth, per second)
	if rate > cap * 0.6 then
		k *= math.clamp(1.6 - rate / cap, if Watch.theirs then 0.3 else 0.7, 1)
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
-- (v-boost) the PC tier, and how many textured sprites to draw for `count` at share k (more on
-- the PC tier, fewer on a phone)
local function hiTier(): boolean
	return quality().tier == "high"
end
-- how many sprites for `count` at share k: more on the PC tier, fewer on a phone
local function sn(count: number, k: number): number
	local q = quality()
	return n(count * (if q.tier == "high" then 1.5 elseif q.low then 0.5 else 1), k)
end
local function bright(b: number): number
	-- (over 1 is light: the PC tier's bloom catches it; elsewhere a little hotter than flat)
	return if hiTier() then b else 1 + (b - 1) * 0.35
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
CombatFx.bright = bright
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
-- (one of Roblox's own pictures by its address, or what stands in for it if this device won't give it)
function CombatFx.shown(address: string): string
	local Sh = sibling("FxShipped")
	return if Sh then Sh.shown(address) else address
end
-- a trail that a thing leaves: one wider than a stud with no picture on it is a flat sheet, so it gets the
-- soft light every glow is made of, drawn out along it (its sides and its end fade out)
function CombatFx.softTrail(t: Trail)
	pcall(function()
		local a, b = t.Attachment0 :: Attachment, t.Attachment1 :: Attachment
		if t.Texture == "" and (b.Position - a.Position).Magnitude > 0.95 then
			t.Texture = CombatFx.shown(BUILTIN.glow)
			t.TextureMode = Enum.TextureMode.Stretch
		end
	end)
end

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
	grave = { core = Color3.fromRGB(62, 222, 176), glow = Color3.fromRGB(226, 255, 240), dark = Color3.fromRGB(14, 58, 58) },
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
-- draw this, and say so if it fails: CombatFx.safe("slam", at, ...) one of these, or a function of the caller's
function CombatFx.safe(what: any, ...: any): (boolean, ...any)
	if type(what) == "string" then
		return Watch.try(what, CombatFx[what], ...)
	end
	return Watch.try(string.format("%s:%d", string.match(debug.info(2, "s"), "([%w_]+)[%.\"%]]*$") or "?", debug.info(2, "l")), what, ...)
end

-- ── one clock for every animation ─────────────────────────────────────────────────
local jobs: { any } = {}
local clocking = false
CombatFx.testScale = 1 -- (the mod menu's slow motion, on a tester's own screen: UI/AdminLocal)
CombatFx.timeScale = 1 -- (v-flash) under 1 while a slow-mo beat holds: every pooled animation slows
local function stepJobs(dt: number)
	-- (v-boost) the picture's own clock runs in real time; the sprites slow with everything else
	local P = sibling("PostFx")
	if P then
		pcall(P.stepDim, dt)
	end
	if P and P.enabled then
		pcall(P.step, dt)
	end
	dt *= CombatFx.timeScale * CombatFx.testScale
	local S = sibling("FxSprites")
	if S then
		pcall(S.step, dt)
	end
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		j.t += dt
		local k = math.clamp(j.t / j.d, 0, 1)
		Watch.theirs = j.theirs
		local ok = Watch.try("an animation", j.f, k, dt)
		if k >= 1 or not ok then
			table.remove(jobs, i)
			if j.done then
				pcall(j.done)
			end
		end
		Watch.theirs = false
	end
end
local function startClock()
	if not clocking then
		clocking = true
		pcall(function()
			RunService.Heartbeat:Connect(stepJobs)
		end)
	end
end
CombatFx._clock = startClock
-- run f(k, dt) for k from 0 to 1 over `d` seconds, then done()
local function animate(d: number, f: (number, number) -> (), done: (() -> ())?)
	startClock()
	if #jobs >= 700 then
		-- (never more than this at once: the oldest finishes now)
		local old = table.remove(jobs, 1)
		if old and old.done then
			pcall(old.done)
		end
	end
	table.insert(jobs, { t = 0, d = math.max(1e-3, d), f = f, done = done, theirs = Watch.theirs })
end
CombatFx.animate = animate
CombatFx.jobs = jobs
CombatFx.stepJobs = stepJobs -- (tests drive the clock)

local later
function CombatFx.later(t: number, f: () -> ())
	later(t, f)
end
function later(t: number, f: () -> ())
	local whose = Watch.theirs
	task.delay(t, function()
		Watch.theirs = whose
		Watch.try("a later beat", f)
		Watch.theirs = false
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
	pe.Texture = CombatFx.shown(texture or BUILTIN.sparkle)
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
table.insert(poolLost, function()
	table.clear(banks)
	bankCount = 0
end)
local MAX_BANKS = 64
local function ckey(c: Color3): string
	return string.format("%x%x%x", math.floor(c.R * 15 + 0.5), math.floor(c.G * 15 + 0.5), math.floor(c.B * 15 + 0.5))
end
local function sq(s: number): number
	-- sizes in half-octave steps, so a bank is shared by every effect of about that size
	return 2 ^ (math.floor(math.log(math.max(0.05, s), 2) * 2 + 0.5) / 2)
end
local BANK_WARM, BANK_HOLD, BANK_TWINS = 0.07, 0.034, 5
-- (a bank moved again in the frame it emitted takes that frame's particles along with it: two places at
-- once need two banks, so each may have a few twins)
local function bankFor(name: string, color: Color3, s: number): any?
	local pf = pool()
	local qs = sq(s)
	local base = name .. "|" .. ckey(color) .. "|" .. qs
	local now = os.clock()
	local key, soonest = nil, nil
	for i = 1, BANK_TWINS do
		local k = if i == 1 then base else base .. "|" .. i
		local b = banks[k]
		if not b then
			key = k
			break
		elseif b.free <= now or b.free > now + 1 then
			b.free = now
			b.used = now
			return b
		elseif not soonest or b.free < soonest.free then
			soonest = b
		end
	end
	if not key then
		if soonest then
			soonest.used = now
		end
		return soonest
	end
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
	local ok, built = Watch.try("the preset " .. name, function()
		local o = make(color, qs)
		-- (a preset that emits from a volume says how big: the bank's part is that size)
		local part = newPart({ Name = "Bank_" .. name, Transparency = 1, Size = if typeof(o.box) == "Vector3" then o.box else Vector3.one * (o.box or 0.4) }, pf)
		local att = Instance.new("Attachment")
		att.Parent = part
		local pe = makeEmitter(if o.shape then part else att, o)
		-- (one made only now shows nothing if told to Emit this very frame: `free` is when it first may)
		return { part = part, pe = pe, used = os.clock(), free = os.clock() + BANK_WARM }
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
	local now = os.clock()
	local wait = math.max(0, b.free - now)
	b.free = now + wait + BANK_HOLD
	local function go()
		Watch.try("the preset " .. name, function()
			b.part.CFrame = cf
			b.pe:Emit(count)
		end)
	end
	if wait > 0 then
		later(wait, go)
	else
		go()
	end
	spent.n += count
end
CombatFx.emitAt = emitAt
-- the same, as many as the budget allows at that place
local function puff(name: string, at: any, count: number, color: Color3?, s: number?, k: number?)
	local pos = if typeof(at) == "CFrame" then (at :: CFrame).Position else at
	emitAt(name, at, n(count, k or share(pos)), color, s)
end
CombatFx.puff = puff
CombatFx.poolFolder = pool
-- (client/FxPieces and client/PurposeFx add presets of their own)
CombatFx.PRESET = PRESET

-- ── lights: a pool that flares and dies ───────────────────────────────────────────
local lights: { any } = {}
CombatFx.LIGHT_CAP = 14 -- (v-boost) the PC tier's; any other PC 8, a phone 3
local function lightCap(): number
	local q = quality()
	if not q.lights then
		return 0
	end
	return if q.mobile then 3 elseif q.tier == "high" then CombatFx.LIGHT_CAP else 8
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
	-- a free one, or the one nearest its end (only the first `cap` of the pool: a tier that
	-- dropped since keeps to its own number)
	local pick, best = nil, math.huge
	for i = 1, math.min(#lights, cap) do
		local l = lights[i]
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

-- (v-boost) THE PC TIER'S SPOT LIGHTS: a pool of 4 SpotLights hung over a big blow, pointing
-- down, so the floor under it lights up in its colour for a moment (only on the high tier)
local spots: { any } = {}
CombatFx.SPOT_CAP = 4
function CombatFx.spotBurst(pos: Vector3, color: Color3, brightness: number, range: number, dur: number?): boolean
	local q = quality()
	if q.tier ~= "high" or not q.lights or share(pos) <= 0 then
		return false
	end
	local pf = pool()
	if not pf then
		return false
	end
	local pick, best = nil, math.huge
	for _, l in spots do
		local left = l.ends - os.clock()
		if left < best then
			pick, best = l, left
		end
	end
	if (not pick or best > 0) and #spots < CombatFx.SPOT_CAP then
		local ok, made = pcall(function()
			local p = newPart({ Name = "FlareSpot", Transparency = 1 }, pf)
			local sl = Instance.new("SpotLight")
			sl.Shadows = false
			sl.Brightness = 0
			sl.Angle = 70
			sl.Face = Enum.NormalId.Bottom
			sl.Parent = p
			return { part = p, light = sl, ends = 0, gen = 0 }
		end)
		if ok then
			table.insert(spots, made)
			pick = made
		end
	end
	if not pick then
		return false
	end
	local d = dur or 0.4
	pick.gen += 1
	local gen = pick.gen
	pick.ends = os.clock() + d
	pcall(function()
		pick.part.CFrame = CFrame.new(pos + Vector3.new(0, math.min(range * 0.45, 12), 0))
		pick.light.Color = color
		pick.light.Range = range
		pick.light.Brightness = brightness
	end)
	animate(d, function(k)
		if pick.gen == gen then
			pick.light.Brightness = brightness * (1 - k) * (1 - k)
		end
	end, function()
		if pick.gen == gen then
			pick.light.Brightness = 0
		end
	end)
	return true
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
	-- (v-boost) the crescent as one picture under the beams (the texture's arc: a circle of 0.9
	-- of its half-width round a point a quarter below its middle, sweeping over the top)
	local S = SP()
	if S and o.plane ~= false then
		local L = 2 * radius / 0.9
		S.plane("slash", { at = cf.Position, normal = cf.UpVector, up = cf.LookVector, offset = 0.125, faceCamera = true, life = dur * 1.1,
			size = { { 0, L * 0.92 }, { 0.3, L }, { 1, L * 1.04 } }, aspect = 1, alpha = { { 0, 0 }, { math.clamp((o.sweep or 0.07) / dur, 0.05, 0.4), 1 }, { 0.55, 0.75 }, { 1, 0 } },
			color = WHITE:Lerp(color, 0.55), bright = bright(2.6) })
		if hiTier() then
			S.plane("slash", { at = cf.Position, normal = cf.UpVector, up = cf.LookVector, offset = 0.125, faceCamera = true, life = dur * 1.5, lift = 0.02,
				size = { { 0, L * 1.02 }, { 1, L * 1.16 } }, aspect = 1, alpha = { { 0, 0 }, { 0.15, 0.55 }, { 1, 0 } }, color = color, bright = bright(1.8) })
		end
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
    local follow=o.follow
    local startPos=follow and follow.CFrame.Position
	animate(dur, function(t)
		if r.gen ~= gen then
			return
		end
        if follow and follow.Parent and startPos then
            local delta=follow.CFrame.Position-startPos
            if delta.Magnitude<18 then r.part.CFrame=cf+delta end
        end
		local head = math.clamp(if o.headAt then o.headAt(t * dur) else t * dur / sweep, 0, 1) * 2 -- (0..2 across the two beams)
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
	local w = math.min(width or 0.5, 0.95, (b - a).Magnitude / 6.2) -- (a line of light, never a band, nor a block where it is short)
	local d = dur or 0.25
	local dir = (b - a).Unit
	r.part.CFrame = CFrame.new(a)
	for i, t in { 0, 0.5, 1 } do
		r.atts[i].CFrame = CFrame.fromMatrix(dir * (b - a).Magnitude * t, dir, if math.abs(dir.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis)
	end
	for i = 1, 2 do
		local g, c = r.glows[i], r.cores[i]
		g.CurveSize0, g.CurveSize1, c.CurveSize0, c.CurveSize1 = 0, 0, 0, 0
		g.Color, c.Color = cs(color:Lerp(WHITE, 0.3), color), cs(WHITE:Lerp(color, 0.3))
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
		-- (its white heart is bare light: a short piece of a thick bolt was a white block)
		for i = 1, BOLT_POINTS - 1 do
			local thin = math.min(w * 0.5, (r.atts[i].Position - r.atts[i + 1].Position).Magnitude / 6.4)
			r.cores[i].Width0, r.cores[i].Width1 = thin, thin
		end
	end
	r.part.CFrame = CFrame.new(a)
	strike()
	local lt = tex("lightning")
	-- (its glow is soft at its sides: a bare Beam this wide is a flat band)
	local Sh = if lt then nil else sibling("FxShipped")
	local soft = if Sh then Sh.shown(Sh.TEX.glow) else nil
	local wide = w * (if soft then 4 else 2.4)
	for i = 1, BOLT_POINTS - 1 do
		local g, c = r.glows[i], r.cores[i]
		g.CurveSize0, g.CurveSize1, c.CurveSize0, c.CurveSize1 = 0, 0, 0, 0
		g.Color, c.Color = cs(color), cs(WHITE:Lerp(color, 0.15))
		g.Texture = lt or soft or ""
		g.TextureMode = Enum.TextureMode.Stretch
		g.Brightness, c.Brightness = 4, 8
		g.Width0, g.Width1 = wide, wide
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
-- (v-flash) THE BUDGET: every Neon shape the flash layer draws comes out of this pool, so the
-- live count is capped however much plays at once: PART_CAP on a PC, less on a phone or a low
-- graphics level, and every part goes back (or is destroyed) when its moment ends.
local partPool: { any } = {}
-- (v-boost) the PC tier's budget; any other PC keeps PART_CAP_BASE (scaled by its settings as
-- before) and a phone or a low level 45% of that
local PART_CAP = 340
CombatFx.PART_CAP = PART_CAP
CombatFx.PART_CAP_BASE = 220
local partsOut = 0
-- (a move's own body, client/FxPieces, is counted apart, with a budget of its own, so the
-- flashes never starve it and it never starves them)
local formsOut = 0
local formOf: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
-- (each pooled part's lending: a part handed out again is a new lending, so an old animation's
-- clock can't touch it; kept here, not on the part, so a part destroyed is simply let be)
local genOf: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
local function genNow(p: BasePart): number?
	return genOf[p]
end
local lent: { [BasePart]: boolean } = {} -- (the parts out now: a fight's end takes them all back)
local tweening: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any -- (each one's engine tween)
local function partCap(): number
	local q = quality()
	if q.tier == "high" then
		return CombatFx.PART_CAP
	end
	return math.floor(CombatFx.PART_CAP_BASE * (if q.low then 0.45 else math.clamp(q.scale, 0.45, 1)))
end
CombatFx.partCap = partCap
-- (how much of the budget is left, 0..1: the flash layer draws its extras only while there's room)
local function room(): number
	return math.clamp(1 - partsOut / math.max(1, partCap()), 0, 1)
end
CombatFx.room = room
-- (props.Gem: one of client/GemMesh's faceted shapes in place of the plain one, where they're built)
function CombatFx.gems(): boolean
	local G = sibling("GemMesh")
	return G ~= nil and G.ready()
end
local chip = 0
local unboxed: { [BasePart]: () -> () } = setmetatable({}, { __mode = "k" }) :: any -- (drawn as light for now)
local GEM_SHAPE = { spire = Enum.PartType.CornerWedge, cluster = Enum.PartType.CornerWedge, icicle = Enum.PartType.CornerWedge, double = Enum.PartType.CornerWedge, crystal = Enum.PartType.CornerWedge, boulder = Enum.PartType.CornerWedge, slabA = Enum.PartType.CornerWedge, slabB = Enum.PartType.CornerWedge, petal = Enum.PartType.Wedge }
local gemOf: { [BasePart]: string } = setmetatable({}, { __mode = "k" }) :: any
-- (props.Round: longer one way than the other and still round: a petal, a leaf, a fish's body. A Ball goes by its
-- shortest side, so it can't be that. The engine's own sphere in a plain part: every device has it)
local roundOne: Part? = nil
local function roundPart(): Part
	local p = roundOne
	if not p then
		p = newPart({ Name = "FxRound", Shape = Enum.PartType.Block }, nil)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		roundOne = p
	end
	return p :: Part
end
local function takePart(shape: Enum.PartType?, props: any, reserve: number?): BasePart?
	local gem: BasePart? = nil
	local kind = if props.Round then "round" else props.Gem
	if props.Round then
		gem = roundPart()
	elseif props.Gem then
		local G = sibling("GemMesh")
		gem = G and G.template(props.Gem)
		if not gem and shape == nil then
			-- (no faceted shapes on this device: a chip or a splinter, never a plain cube)
			shape = GEM_SHAPE[props.Gem] or Enum.PartType.Wedge
		end
	elseif not props.Keep and (shape == nil or shape == Enum.PartType.Block) then
		-- (a chip, a splinter, a stone: broken things are never cubes; and a big one always comes to a
		-- point: a wedge that size is a ramp, or a plank)
		chip += 1
		local s = props.Size
		local big = typeof(s) == "Vector3" and math.max(s.X, s.Y, s.Z) >= 2.4
		shape = if chip % 2 == 0 and not big then Enum.PartType.Wedge else Enum.PartType.CornerWedge
	end
	local pf = pool()
	if not pf then
		return nil
	end
	local most = (reserve or partCap()) * (if Watch.theirs then CombatFx.SHARE else 1)
	if (if reserve then formsOut else partsOut) >= most then
		Watch.lost((if Watch.theirs then "somebody else's " else "your own ") .. (if reserve then "shape" else "flash"))
		return nil
	end
	local found = nil
	for i = #partPool, 1, -1 do
		local p = partPool[i]
		if p.Parent ~= pf then
			table.remove(partPool, i) -- (swept away while it lay here)
			continue
		end
		local is = gemOf[p]
		if (gem and is == kind) or (not gem and not is and (p :: Part).Shape == (shape or Enum.PartType.Block)) then
			found = table.remove(partPool, i)
			break
		end
	end
	if not found then
		local ok, p = pcall(function(): BasePart
			if gem then
				local c = gem:Clone()
				gemOf[c] = kind
				c.Parent = pf
				return c
			end
			return newPart({ Name = "FxPart", Shape = shape or Enum.PartType.Block }, pf)
		end)
		if not ok then
			return nil
		end
		found = p
	end
	if reserve then
		formsOut += 1
		formOf[found] = true
	else
		partsOut += 1
	end
	genOf[found] = (genOf[found] or 0) + 1
	lent[found] = true
	pcall(function()
		found.Name = props.Name or "FxPart"
		found.Material = props.Material or Enum.Material.Neon
		found.Color = props.Color or WHITE
		found.Size = props.Size or Vector3.one
		found.CFrame = props.CFrame or CFrame.new()
		found.Transparency = props.Transparency or 0
		found.Reflectance = 0
	end)
	-- (never a wide box you see through: strokes of light where it stands, client/FxFigure. Orb: nor a plain
	-- ball, whatever it grows to: a bubble, a drop)
	if not gem and not props.Keep and (props.Orb or (shape ~= Enum.PartType.Ball and shape ~= Enum.PartType.Cylinder)) and props.Size then
		local F = sibling("FxFigure")
		if F and (props.Orb or F.wide(props.Size, props.Transparency, props.Material)) then
			local ok, undo = Watch.try("a box as light", F.unbox, found, quality().tier == "low")
			unboxed[found] = if ok then undo else nil
		end
	end
	return found
end
local function givePart(p: BasePart, gen: number)
	if genOf[p] ~= gen then
		return
	end
	genOf[p] = gen + 1
	lent[p] = nil
	local undo = unboxed[p]
	if undo then
		unboxed[p] = nil
		undo()
	end
	if formOf[p] then
		formOf[p] = nil
		formsOut -= 1
	else
		partsOut -= 1
	end
	-- (its tween stopped first, or it would carry on drawing it after it's back)
	local tw = tweening[p]
	if tw then
		tweening[p] = nil
		pcall(tw.Cancel, tw)
	end
	local ok = pcall(function()
		p.Transparency = 1
	end)
	if ok and p.Parent and #partPool < PART_CAP then
		table.insert(partPool, p)
	else
		genOf[p] = nil
		pcall(p.Destroy, p)
	end
end
-- a pooled part that does f(k) over `dur` seconds and goes back to the pool
-- LIGHT IS NEVER A BLOCK: a Neon shape is drawn as a Beam or a soft light instead (client/FxShipped),
-- but for sparks too small to have a shape and the faceted meshes where they could be built
local function lightOf(shape: Enum.PartType?, props: any): any
	if props.Keep or (props.Material ~= nil and props.Material ~= Enum.Material.Neon) then
		return nil
	end
	if props.Gem and CombatFx.gems() then
		return nil
	end
	local s = props.Size
	if shape == Enum.PartType.Ball and s and s.X <= 0.4 then
		return nil
	end
	return sibling("FxShipped")
end
-- for the other drawers with parts of their own (client/PlayerFx): a Neon shape as light, or nil where
-- it stays a part
function CombatFx.asLight(shape: Enum.PartType?, props: any, dur: number, f: ((any, number) -> ())?): any?
	local L = lightOf(shape, props)
	if not L then
		return nil
	end
	startClock()
	return L.bar(props, dur, f)
end
local function livePart(shape: Enum.PartType?, props: any, dur: number, f: ((BasePart, number) -> ())?, reserve: number?): BasePart?
	local L = lightOf(shape, props)
	if L then
		startClock()
		return L.bar(props, dur, f)
	end
	local p = takePart(shape, props, reserve)
	if not p then
		return nil
	end
	local gen = genNow(p) :: number
	animate(dur, function(k)
		if f and genOf[p] == gen then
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

-- ── (v-boost) THE TEXTURED LAYER ─────────────────────────────────────────────────────
-- the textures built on this client (client/FxTextures) drawn as sprites and planes
-- (client/FxSprites) over the Neon: a soft glow round every white-hot core, real sparks that
-- fly, fall and skid, smoke and dust, rings and circles as flat pictures, scorch and cracks on
-- the floor. Each one is simply skipped (the Neon carries the look alone) when no texture could
-- be built; the PC tier draws more of them and brighter (its bloom makes them glow).
-- a soft glow round a point (o: { delay, bright, tex })
local function glowAt(pos: Vector3, color: Color3, size: number, life: number, o: any?): boolean
	local S = SP()
	if not S then
		return false
	end
	return S.emit((o and o.tex) or "glow", { at = pos, life = life, delay = o and o.delay, size = { { 0, size * 0.55 }, { 0.2, size }, { 1, size * 1.2 } }, alpha = { { 0, 0.7 }, { 1, 0 } }, color = color, bright = bright((o and o.bright) or 1.8), rot = math.random() * 360 })
end
CombatFx.glowAt = glowAt
-- sparks of light thrown out (streaks lined up with their motion; they fall and skid on the
-- floor). o: { dir, spread, speed, len, floor, gravity, drag, life }
local function sparkSpray(pos: Vector3, color: Color3, count: number, o: any?): number
	local S = SP()
	if not S or count <= 0 then
		return 0
	end
	o = o or {}
	local sp = (o :: any).speed or 12
	local len = (o :: any).len or 0.9
	local life = (o :: any).life or 1
	return S.burst("streak", pos, count, {
		speed = { sp * 0.55, sp * 1.3 }, dir = (o :: any).dir, spread = (o :: any).spread or 1, down = 0.25,
		size = { { 0, len }, { 1, len * 0.35 } }, sizeRange = { 0.6, 1.25 }, aspect = 0.2, align = true,
		accel = Vector3.new(0, -((o :: any).gravity or 34), 0), drag = (o :: any).drag or 2.4, floor = (o :: any).floor,
		lifeRange = { 0.25 * life, 0.55 * life }, color = WHITE:Lerp(color, 0.25), color1 = color,
		alpha = { { 0, 1 }, { 0.65, 0.85 }, { 1, 0 } }, bright = bright(3),
	})
end
CombatFx.sparkSpray = sparkSpray
-- smoke rolling up (a flipbook, lit by the world). o: { size, rise, life }
local function smokePuff(pos: Vector3, color: Color3, count: number, o: any?): number
	local S = SP()
	if not S or count <= 0 then
		return 0
	end
	local s = (o and o.size) or 1.6
	local life = (o and o.life) or 1
	return S.burst("smoke", pos, count, {
		speed = { 0.6, 2.2 }, down = 0.1, offset = 0.3, drag = 1.6, accel = Vector3.new(0, (o and o.rise) or 1.4, 0),
		size = { { 0, s * 0.55 }, { 1, s * 1.5 } }, sizeRange = { 0.7, 1.2 }, lifeRange = { 0.7 * life, 1.2 * life },
		alpha = { { 0, 0 }, { 0.12, 0.6 }, { 1, 0 } }, color = color, frames = true, rot = "random", spin = { -40, 40 }, dark = true,
	})
end
CombatFx.smokePuff = smokePuff
-- dust kicked across the floor at `feet` (Y the floor)
local function dustKick(feet: Vector3, count: number, size: number?, color: Color3?): number
	local S = SP()
	if not S or count <= 0 then
		return 0
	end
	local s = size or 1.4
	return S.burst("dust", feet + Vector3.new(0, 0.35 * s, 0), count, {
		speed = { 2.5, 6 }, down = 0.45, drag = 2.8, accel = Vector3.new(0, 0.6, 0), floor = feet.Y + 0.25 * s,
		size = { { 0, s * 0.5 }, { 1, s * 1.6 } }, sizeRange = { 0.7, 1.3 }, lifeRange = { 0.5, 0.9 },
		alpha = { { 0, 0 }, { 0.1, 0.55 }, { 1, 0 } }, color = color or Color3.fromRGB(170, 158, 140), rot = "random", spin = { -30, 30 }, dark = true,
	})
end
CombatFx.dustKick = dustKick
-- a ring of light as one flat picture, running out from r0 to r1 (normal: it lies across it)
local function ringPlane(pos: Vector3, color: Color3, r0: number, r1: number, dur: number, normal: Vector3?, o: any?): boolean
	local S = SP()
	if not S then
		return false
	end
	local a, b = 2 * r0 / 0.82, 2 * r1 / 0.82 -- (the texture's ring peaks at 0.82 of its half-width)
	-- (the wider it is, the thicker its band: a big one is fainter, so what is marked on the floor and
	-- who stands on it still show)
	local thin = math.clamp(1.25 - math.max(a, b) / 40, 0.45, 1)
	return S.plane((o and o.tex) or "ring", {
		at = pos, normal = normal or Vector3.yAxis, faceCamera = true, life = dur * 1.15, delay = o and o.delay, lift = 0.03,
		size = { { 0, a }, { 0.25, a + (b - a) * 0.62 }, { 1, b } }, alpha = { { 0, thin }, { 0.45, 0.8 * thin }, { 1, 0 } },
		color = color, bright = bright(1 + (((o and o.bright) or 2.2) - 1) * thin), rot = math.random() * 360,
	})
end
CombatFx.ringPlane = ringPlane
-- a textured trail behind something moving (a projectile, a blade's tip): sprites dropped along
-- it for `dur` seconds (posOf() nil ends it sooner). Fewer drops on a phone.
-- o: { tex, size, shrink, aspect, align, velScale, life, every, alpha, bright, fall, spin, color1 }
function CombatFx.spriteTrail(posOf: () -> Vector3?, color: Color3, dur: number, o: any?): boolean
	local S = SP()
	if not S then
		return false
	end
	o = o or {}
	local q = quality()
	local every = ((o :: any).every or 0.02) * (if q.tier == "high" then 1 elseif q.low then 2.5 else 1.5)
	local size = (o :: any).size or 0.8
	return S.trail(posOf, { tex = (o :: any).tex or "glow", dur = dur, every = every, line = if q.tier == "high" then 7 elseif q.low then nil else 4, sprite = {
		life = (o :: any).life or 0.22, size = { { 0, size }, { 1, size * ((o :: any).shrink or 0.25) } }, aspect = (o :: any).aspect,
		align = (o :: any).align, velScale = (o :: any).velScale, alpha = { { 0, (o :: any).alpha or 0.9 }, { 1, 0 } },
		color = WHITE:Lerp(color, 0.3), color1 = (o :: any).color1 or color, bright = bright((o :: any).bright or 2.6),
		accel = if (o :: any).fall then Vector3.new(0, -14, 0) else nil, rot = if (o :: any).spin then math.random() * 360 else nil, spin = (o :: any).spin,
	} })
end

-- (v-boost) a shockwave you see through: a bubble of Glass swelling out of a big blow (the PC
-- tier only: Roblox draws Glass bending what's behind it at a high graphics level)
function CombatFx.distortion(pos: Vector3, radius: number, dur: number?): boolean
	if not hiTier() or share(pos) <= 0 or room() < 0.3 then
		return false
	end
	local d = dur or 0.32
	return livePart(Enum.PartType.Ball, { Size = Vector3.one * radius * 0.3, CFrame = CFrame.new(pos), Color = Color3.fromRGB(235, 245, 255), Material = Enum.Material.Glass, Transparency = 0.7 }, d, function(p, t)
		local e = 1 - (1 - t) ^ 3
		p.Size = Vector3.one * radius * (0.3 + 1.7 * e)
		p.Transparency = 0.7 + 0.3 * t
	end) ~= nil
end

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
		-- (the glow inside it is for the middle: as wide as a big ring, it was a white floor from edge to edge of the
		-- screen, over the keys and GATE CLEARED)
		emitAt("groundGlow", at, 1, color, math.min(radius * 0.6, 5))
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
		-- (v-boost) on the PC tier a rock lands, bounces once and skids on
		local hi = hiTier()
		local to2 = to + Vector3.new(math.cos(a), 0, math.sin(a)) * d * 0.35
		livePart(Enum.PartType.Block, { Size = Vector3.new(s, s * 0.8, s * 1.1), Color = color or Color3.fromRGB(110, 98, 86), Material = Enum.Material.Slate, CFrame = CFrame.new(from) }, if hi then 1.05 else 0.75, function(p, t)
			local here
			if hi and t >= 0.66 then
				local u = (t - 0.66) / 0.34
				here = to:Lerp(to2, u) + Vector3.new(0, math.sin(u * math.pi) * up * 0.28, 0)
			else
				local u = if hi then t / 0.66 else t
				here = from:Lerp(to, u) + Vector3.new(0, math.sin(u * math.pi) * up, 0)
			end
			p.CFrame = CFrame.new(here) * CFrame.Angles(spinA * t * 3, spinB * t * 3, 0)
			p.Transparency = if t > 0.8 then (t - 0.8) * 5 else 0
		end)
	end
end

-- small bits of whatever was struck, thrown the way the blow went and dropping (client/BlowFx).
-- o: { dir, material, long (a splinter: how many times its width), size, drop (a wet round one) }
function CombatFx.chips(pos: Vector3, count: number, color: Color3, o: any?)
	o = o or {}
	local a = o :: any
	local dir = if typeof(a.dir) == "Vector3" and a.dir.Magnitude > 0.05 then a.dir.Unit else Vector3.new(0, 1, 0)
	for _ = 1, n(count, share(pos)) do
		local v = (dir * 0.8 + Vector3.new(math.random() - 0.5, 0.25 + math.random() * 0.6, math.random() - 0.5) * 1.3).Unit * (7 + math.random() * 8)
		local s = (a.size or 0.2) * (0.6 + math.random() * 0.8)
		local size = Vector3.new(s, if a.drop then s else s * 0.6, s * (a.long or 1.2))
		local turn, spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0), 8 + math.random() * 14
		livePart(if a.drop then Enum.PartType.Ball else Enum.PartType.Block, { Size = size, Color = color:Lerp(Color3.new(0, 0, 0), math.random() * 0.25), Material = a.material or Enum.Material.SmoothPlastic, CFrame = CFrame.new(pos) * turn, Transparency = 0 }, 0.6, function(p, t)
			local x = t * 0.6
			p.CFrame = CFrame.new(pos + v * x + Vector3.new(0, -30 * x * x, 0)) * turn * CFrame.Angles(spin * x, 0, spin * x * 0.7)
			p.Transparency = if t > 0.7 then (t - 0.7) / 0.3 else 0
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
	elseif el == "grave" then
		puff("mist", pos, 3, pal.dark:Lerp(c, 0.35), s, k)
		puff("motes", pos, 9, c, s, k)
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
--         noFlourish, kind, line, scale, floor }
-- (the shape of it is client/BlowFx.struck: a jagged star over its own dark, sparks the way the
-- blow went, a broken ring and the floor for a heavy one)
local crowded = false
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
	-- (what it is about to draw counts now, not when it gets drawn: a crowd of blows in one frame
	-- thins itself)
	spent.n += 12 * k
	local B = sibling("BlowFx")
	if k < 0.55 and not opts.me then
		-- (so many blows at once that they'd only cover each other: every other one is a spark)
		crowded = not crowded
		if crowded then
			CombatFx.sparkSpray(pos, color, 2, { dir = opts.dir, spread = 0.5, speed = 14, len = 0.8 })
			return
		end
	end
	if B then
		pcall(B.struck, pos, { dir = opts.dir, line = opts.line, color = color, element = if opts.noFlourish then "physical" else el, force = w, kind = opts.kind, crit = opts.crit, mine = opts.me, floor = opts.floor, size = opts.scale })
	end
	-- (a big blow of an element: that element's own body over it)
	if not opts.noFlourish and el ~= "physical" and el ~= "none" and w >= 1.6 and k > 0.5 then
		local dir = if typeof(opts.dir) == "Vector3" and (opts.dir :: Vector3).Magnitude > 0.1 then opts.dir else nil
		later(0.03, function()
			CombatFx.elementBurst(pos, el, (0.35 + w * 0.26) * (opts.scale or 1) * k, { dir = dir, floor = opts.floor })
		end)
	end
	CombatFx.noteHit(pos, el)
	CombatFx.light(pos, color, 4 + w * 2.5, 5, 11 + w * 5, 0.22 + w * 0.06)
	if hiTier() then
		if w >= 2 or opts.crit then
			CombatFx.spotBurst(pos, color, 4 + w * 2, 14 + w * 5, 0.3 + w * 0.06)
			CombatFx.distortion(pos, (0.8 + w * 0.45) * 1.6, 0.24 + w * 0.04)
		end
		local P = POST()
		if P then
			P.activity()
			if opts.me then
				P.kick(if w >= 3 then (if opts.crit then "execute" else "heavy") elseif opts.crit then "crit" elseif w >= 2 then "heavy" else "hit", color)
			end
		end
	end
	if opts.me then
		CombatFx.shake(0.05 + w * 0.15 + (if opts.crit then 0.12 else 0))
		CombatFx.punch(0.6 + w * 1.6)
		if typeof(opts.dir) == "Vector3" then
			CombatFx.nudge(opts.dir, 0.25 + w * 0.4)
		end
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
	local feet = Vector3.new(pos.X, (floorY or CombatFx.floorAt(pos, 2.9)) + 0.12, pos.Z)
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
-- how a body stands at this moment: what afterimage draws later, when it is no longer there (a dodge)
function CombatFx.poseOf(model: Instance?): { any }
	local out = {}
	for _, name in GHOST_NAMES do
		local p = model and model:FindFirstChild(name)
		if p and p:IsA("BasePart") and p.Transparency < 0.9 then
			table.insert(out, { p.CFrame, p.Size })
		end
	end
	return out
end
function CombatFx.afterimage(model: Instance?, color: Color3, life: number?, fallbackAt: Vector3?, pose: { any }?)
	local l = (life or 0.35) * (if hiTier() then 1.7 else 1) -- (v-boost) the PC tier's linger longer
	local made = 0
	if pose then
		-- (narrower than the limb was, and dim from the start: a shape left behind, not a light going on)
		if share(fallbackAt) > 0 then
			for _, e in pose do
				livePart(nil, { Size = e[2] * 0.8, Color = color, CFrame = e[1], Transparency = 0.55 }, life or 0.3, function(p, t)
					p.Transparency = 0.55 + 0.45 * t
				end)
			end
		end
		return
	end
	if model and share(fallbackAt) > 0 then
		for _, name in GHOST_NAMES do
			local src = model:FindFirstChild(name)
			if src and src:IsA("BasePart") and src.Transparency < 0.9 then
				made += 1
				local cf, size = src.CFrame, src.Size
				-- (a limb of light where each limb was: copies of the plain limbs were a man of boxes)
				livePart(nil, { Size = size * 1.04, Color = color, CFrame = cf, Transparency = 0.35 }, l, function(p, t)
					p.Transparency = 0.35 + 0.65 * t
					p.Size = size * (1.04 + 0.1 * t)
				end)
			end
		end
	end
	if made == 0 and fallbackAt then
		livePart(nil, { Size = Vector3.new(2, 5, 1), Color = color, CFrame = CFrame.new(fallbackAt), Transparency = 0.1 }, l, function(p, t)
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
function CombatFx.guard(pos: Vector3, toward: Vector3?, color: Color3?, mine: boolean?)
	local c = color or Color3.fromRGB(150, 205, 255)
	if share(pos) <= 0 then
		return
	end
	-- (plates of light on the side it came from, sparks off to both sides: client/BlowFx.guard)
	local B = sibling("BlowFx")
	if B then
		pcall(B.guard, pos, toward, c, mine)
	end
	CombatFx.light(pos, c, 4, 4, 10, 0.2)
	if mine then
		-- (it is heavy to hold: a short knock back through the arms)
		CombatFx.hitstop(0.05)
		CombatFx.nudge(-(toward or Vector3.new(0, 0, -1)), 0.8)
		CombatFx.shake(0.12)
	end
end
-- a guard raised just in time: everything a guard does, in gold, and the moment holds
function CombatFx.parry(pos: Vector3, toward: Vector3?, mine: boolean?)
	local gold = Color3.fromRGB(255, 214, 110)
	if share(pos) <= 0 then
		return
	end
	local B = sibling("BlowFx")
	if B then
		pcall(B.parry, pos, toward, mine)
	end
	CombatFx.light(pos, gold, 9, 6, 18, 0.35)
	if mine then
		CombatFx.impactFrame("white")
		CombatFx.hitstop(0.14)
		CombatFx.nudge(toward or Vector3.new(0, 0, -1), 1.4)
		CombatFx.shake(0.22)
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
			h.FillTransparency = 0.55
			h.OutlineTransparency = 0.35
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = model
			animate(0.9, function(t)
				h.FillTransparency = 0.55 + 0.45 * t
				h.OutlineTransparency = 0.35 + 0.65 * t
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
	-- (v-flash) it breaks into crystal shards and mana motes that rise: light, never gore
	local size = if parts[1] then math.clamp(parts[1].Size.Magnitude * 0.4, 0.8, 4) else 1
	CombatFx.crystals(at, c, 7, size)
	CombatFx.shockRing(Vector3.new(at.X, feet.Y + 0.15, at.Z), c, 3 + size * 1.4, { dur = 0.5, width = 0.3, thick = 0.06 })
	for i = 1, math.min(#parts, CombatFx.lod(5)) do
		local pp = parts[i].CFrame.Position
		CombatFx.motes(pp, Color3.fromRGB(150, 205, 255), 3, 0.6 + i * 0.1)
	end
end

-- the last blow on a monster: a burst, and the crystal's blue motes
function CombatFx.kill(pos: Vector3, rank: number?, dir: Vector3?)
	local r = math.clamp(tonumber(rank) or 1, 1, 6)
	local blue = Color3.fromRGB(110, 180, 255)
	local k = share(pos)
	if k <= 0 then
		return
	end
	-- (one long line through it, its dark, then the crystal coming off it as shards: client/BlowFx)
	local B = sibling("BlowFx")
	if B then
		pcall(B.felled, pos, { rank = r, color = blue, dir = dir })
	end
	CombatFx.light(pos, blue, 5, 6, 14 + r * 2, 0.45)
	CombatFx.crystals(pos, blue, 3 + math.floor(r * 0.7), 1 + r * 0.12)
	local S = SP()
	if S then
		S.burst("shard", pos, sn(4 + r, k), { dir = dir, spread = if dir then 0.7 else 1, speed = { 7, 15 }, drag = 2.6, accel = Vector3.new(0, -8, 0), size = 0.8, sizeRange = { 0.6, 1.2 }, aspect = 0.55, align = true, lifeRange = { 0.4, 0.7 }, alpha = { { 0, 1 }, { 0.8, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(blue, 0.35), bright = bright(2.2) })
	end
	local W = sibling("WorldSfx")
	if W and W.play then
		pcall(W.play, "frost.shatter", pos, { volume = 0.3, pitch = 1.35 })
		pcall(W.play, "arcane.shimmer", pos, { volume = 0.35, pitch = 1.1, delay = 0.05 })
	end
end

-- a boss turns: the screen goes dark for a frame, a red burst, a pillar, a wave across the floor
function CombatFx.bossPhase(pos: Vector3, color: Color3?, floorY: number?, size: number?)
	local c = color or Color3.fromRGB(230, 40, 56)
	if share(pos) > 0 then
		local Mb = sibling("MoveBeats")
		if Mb then
			pcall(Mb.turn, pos, floorY or CombatFx.floorAt(pos, 3), c, size)
		end
		if not (Mb and Mb.ready()) then
			local feet = Vector3.new(pos.X, (floorY or CombatFx.floorAt(pos, 3)) + 0.15, pos.Z)
			puff("flame", pos, 14, c, 2.2, 1)
			CombatFx.groundRing(feet, c, 18, { dust = true })
			later(0.12, function()
				CombatFx.groundRing(feet, WHITE:Lerp(c, 0.5), 26)
			end)
			CombatFx.light(pos, c, 12, 10, 40, 1.1)
		end
	end
	later(0.2, function()
		CombatFx.impactFrame("black")
		CombatFx.tint(c, 0.7)
		CombatFx.shake(0.8)
		CombatFx.punch(7)
		CombatFx.nudge(Vector3.new(0, -1, 0), 2)
	end)
end
-- a boss's last breath (client/MonsterAnim, as it falls): time drags, one line through it, then it goes
function CombatFx.bossFall(pos: Vector3, color: Color3?, floorY: number?, size: number?)
	local c = color or Color3.fromRGB(120, 190, 255)
	if share(pos) <= 0 then
		return
	end
	local Mb = sibling("MoveBeats")
	if Mb then
		pcall(Mb.fall, pos, floorY or CombatFx.floorAt(pos, 3), c, size)
	end
	local near = camPos()
	if near and (near - pos).Magnitude < 110 then
		CombatFx.impactFrame("black")
		CombatFx.slowmo(0.5, 0.22)
		CombatFx.punch(8)
		later(0.86, function()
			-- (somebody films how it ends: no white frame in the middle of it)
			local Cin = sibling("Cinematics")
			if Cin and Cin.active and Cin.active() then
				return
			end
			CombatFx.shake(0.6)
			CombatFx.impactFrame("white")
		end)
	end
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
		-- (light is added to the floor: a white ring this wide around your own feet was a white lower half of the screen)
		CombatFx.groundRing(feet, Color3.fromRGB(92, 78, 44), 16, { glow = false })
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
-- (share: the part of your whole Health a blow took. 0.2 to 1: a scratch and an eighth of it)
function CombatFx.hurtK(share: any): number
	return if type(share) == "number" then math.clamp(0.2 + share * 6.4, 0.2, 1) else 1
end
function CombatFx.playerHit(pos: Vector3, rank: number?, mine: boolean?, color: Color3?, from: Vector3?, share: number?)
	local much = CombatFx.hurtK(share)
	local r = math.clamp(tonumber(rank) or 1, 1, 6)
	local c = color or Color3.fromRGB(255, 70, 58)
	-- (on the side it came from, thrown the way it went: its sound is client/HunterLive's)
	local way: Vector3? = nil
	if from then
		local off = Vector3.new(pos.X - from.X, 0, pos.Z - from.Z)
		way = if off.Magnitude > 0.2 then off.Unit else nil
	end
	CombatFx.impact(if way then pos - way * 0.9 else pos, { color = c, weight = 0.6 + r * 0.3, dir = way, kind = "blunt", noFlourish = true, floor = pos.Y - 4.4 })
	if mine then
		CombatFx.hitstop(0.035 + r * 0.008)
		CombatFx.nudge(way or Vector3.new(0, -1, 0), 0.8 + r * 0.22)
		local P = POST()
		if P then
			P.kick(if r >= 4 and much > 0.6 then "heavy" else "hit", c)
		end
		CombatFx.shake((0.12 + r * 0.07) * (0.4 + 0.6 * much))
		CombatFx.punch(-(1.2 + r * 0.4) * (0.4 + 0.6 * much))
		CombatFx.vignette(Color3.fromRGB(255, 40, 40), (0.42 + r * 0.06) * much)
		-- (your own body flinches: client/PlayerAnim's recoil, and a red flash over you)
		pcall(function()
			local ch = Players.LocalPlayer.Character
			if ch then
				CombatFx.flashModel(ch, Color3.fromRGB(255, 70, 60), 0.16, 0.74) -- (a tint: painted red all over, you lost sight of what you were doing)
			end
		end)
	end
end

-- ── THE CAMERA (this client's own) ─────────────────────────────────────────────────
-- THE FLOOR UNDER A PLACE: nearly everything is told from the middle of a body, and that is 3 studs up for a person and
-- 11 for a big boss: its warnings hung in the air at its belly. (a body is no floor: PlayerCamera.cast goes past them)
function CombatFx.floorAt(at: Vector3, less: number?): number
	local P = sibling("PlayerCamera")
	local ok, down = pcall(function()
		return P.cast(at + Vector3.new(0, 1, 0), Vector3.new(0, -46, 0), {})
	end)
	return if ok and type(down) == "number" then at.Y + 1 - down else at.Y - (less or 2.6)
end
local cam = { trauma = 0, punch = 0, punchShown = 0, px = 0, py = 0, vx = 0, vy = 0, cf = nil :: CFrame?, from = nil :: CFrame?, wrote = nil :: CFrame?, fov = 0, fovWrote = nil :: number?, bound = false, seed = math.random() * 100 }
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
		cam.trauma, cam.punch, cam.punchShown = 0, 0, 0
		cam.px, cam.py, cam.vx, cam.vy = 0, 0, 0, 0
		return
	end
	local q = quality()
	if not q.effects or q.reduced then
		-- (and Reduced motion turned on mid-shake stops it there)
		cam.trauma, cam.punch, cam.punchShown = 0, 0, 0
		cam.px, cam.py, cam.vx, cam.vy = 0, 0, 0, 0
	end
	-- the knock (CombatFx.nudge): a spring, out along the blow and back past the middle once
	local KNOCK_W, KNOCK_Z = 26, 0.5
	local h = math.min(dt, 1 / 30)
	cam.vx += (-KNOCK_W * KNOCK_W * cam.px - 2 * KNOCK_Z * KNOCK_W * cam.vx) * h
	cam.vy += (-KNOCK_W * KNOCK_W * cam.py - 2 * KNOCK_Z * KNOCK_W * cam.vy) * h
	cam.px += cam.vx * h
	cam.py += cam.vy * h
	local knock: CFrame? = nil
	if math.abs(cam.px) + math.abs(cam.py) > 0.004 then
		knock = CFrame.Angles(math.rad(cam.py), math.rad(-cam.px), math.rad(-cam.px * 0.35))
	elseif math.abs(cam.vx) + math.abs(cam.vy) < 0.05 then
		cam.px, cam.py, cam.vx, cam.vy = 0, 0, 0, 0
	end
	cam.trauma = math.max(0, cam.trauma - dt * 1.7)
	cam.punch *= math.exp(-dt * 13)
	if math.abs(cam.punch) < 0.02 then
		cam.punch = 0
	end
	-- (there in three frames, not in one: a picture that is suddenly wider or nearer reads as a flash)
	cam.punchShown += (cam.punch - cam.punchShown) * (1 - math.exp(-dt * 45))
	if cam.punch == 0 and math.abs(cam.punchShown) < 0.02 then
		cam.punchShown = 0
	end
	local tr = math.min(1.2, cam.trauma)
	local s = tr * tr
	if s > 1e-4 or knock then
		local t = os.clock()
		local f = 19
		local off = (knock or CFrame.new()) * CFrame.new(math.noise(t * f, cam.seed, 1) * s * 0.22, math.noise(cam.seed, t * f, 2) * s * 0.22, 0)
			* CFrame.Angles(math.noise(t * f, 3, cam.seed) * s * 0.045, math.noise(4, t * f, cam.seed) * s * 0.045, math.noise(t * f * 0.8, 5, cam.seed) * s * 0.06)
		local was = c.CFrame
		local new = was * off
		c.CFrame = new
		cam.cf, cam.from, cam.wrote = off, was, new
	end
	if cam.punchShown ~= 0 then
		local fov = math.clamp(c.FieldOfView - cam.punchShown, 20, 110)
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
	if cam.cf and wrote and (now.Position - wrote.Position).Magnitude < 0.04 and now.LookVector:Dot(wrote.LookVector) > 0.9999 and now.UpVector:Dot(wrote.UpVector) > 0.9999 then
		c.CFrame = cam.from :: CFrame -- (exactly the one it was: worked back out of the shaken one it would be off by a hair)
	end
	cam.cf, cam.from, cam.wrote = nil, nil, nil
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
	local g = (Kit and tonumber(Kit.gfxShake)) or 1 -- (client/Graphics: Low turns the shake off)
	return (if s then math.clamp(s, 0, 1.5) else 1) * g
end
CombatFx.shakeScale = shakeScale
-- one blow asks for the shake several times over (its floor, its hit, its crit), and a string is a
-- blow every half second: the strongest counts whole and the rest a third, or the picture never stands
local function stacked(was: number, more: number): number
	return math.max(was, more) + math.min(was, more) * 0.32
end
CombatFx.stacked = stacked
-- (while client/FightCam shows an ultimate the picture is its: a big blow is still felt, but ten of them never add up
-- to a picture that jumps, and nothing zooms)
CombatFx.SHOT = { shake = 0.5, punch = 1.5, nudge = 0.35 }
local function inShot(): boolean
	local C = sibling("FightCam")
	return C ~= nil and C.shot ~= nil and C.shot() == true
end
function CombatFx.shake(amount: number)
	local q = quality()
	if not q.effects or q.reduced or worldStageUp() then
		return
	end
	local k = shakeScale()
	if k <= 0 then
		return
	end
	bindCamera()
	cam.trauma = math.min(if inShot() then math.max(cam.trauma, CombatFx.SHOT.shake) else 1.3, stacked(math.max(cam.trauma, 0), amount * k))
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
-- THE CAMERA KNOCKED ALONG A BLOW: `deg` degrees at its furthest, the way `dir` goes on screen,
-- out in a twentieth of a second and back; never adds up past a few degrees
function CombatFx.nudge(dir: Vector3?, deg: number)
	local q = quality()
	if not q.effects or q.reduced or worldStageUp() or not dir or dir.Magnitude < 1e-3 then
		return
	end
	local k = math.min(1, shakeScale())
	local c = Workspace.CurrentCamera
	if k <= 0 or not c then
		return
	end
	bindCamera()
	local d = dir.Unit
	local x, y = d:Dot(c.CFrame.RightVector), d:Dot(c.CFrame.UpVector)
	-- (a blow going straight away from you dips the view instead)
	local z = d:Dot(c.CFrame.LookVector)
	y -= math.max(0, z) * 0.8
	local v = math.clamp(deg, 0, 3) * k * 26 / 0.55 * (if inShot() then CombatFx.SHOT.nudge else 1)
	cam.vx = math.clamp(cam.vx + x * v, -150, 150)
	cam.vy = math.clamp(cam.vy + y * v, -150, 150)
end
-- positive narrows the view (a hit), negative widens it (a blow taken, a dash)
function CombatFx.punch(deg: number)
	local q = quality()
	if not q.effects or q.reduced or worldStageUp() then
		return
	end
	bindCamera()
	if inShot() then
		deg = math.clamp(deg, -CombatFx.SHOT.punch, CombatFx.SHOT.punch)
	end
	cam.punch = math.clamp(if cam.punch * deg > 0 then (if deg > 0 then 1 else -1) * stacked(math.abs(cam.punch), math.abs(deg)) else cam.punch + deg, -12, 12)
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
CombatFx.FRAME_REST = 0.6
local frameAt = -9
-- one or two frames of an anime impact frame: black-on-white, or blown out white
function CombatFx.impactFrame(kind: string?)
	local q = quality()
	if not q.effects or q.reduced then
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
	-- (in a fight the picture is never wiped out: blown out white, every good last blow was a white sheet with only the
	-- buttons left on it. The light part of it jumps and the dark part goes darker: a blow you feel and still see. A
	-- film, which knows what it shows next, has the white one. And never two within FRAME_REST)
	local Cin = sibling("Cinematics")
	local filmed = Cin ~= nil and Cin.active ~= nil and Cin.active() == true
	if not filmed then
		if os.clock() - frameAt < CombatFx.FRAME_REST then
			return
		end
		frameAt = os.clock()
	end
	impactGen += 1
	local gen = impactGen
	if kind == "white" then
		if filmed then
			g.Brightness, g.Contrast, g.Saturation = 0.55, 0.5, -0.6
		else
			g.Brightness, g.Contrast, g.Saturation = 0.03, 0.6, -0.35
		end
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
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	local q = quality()
	if not q.effects then
		return
	end
	local s = math.clamp(seconds, 0.02, if q.reduced then 0.04 else 0.2)
	-- (never one on top of another: a hold that ends sooner than the one already running is nothing)
	-- (v-flash) the layered poses hold too (client/PlayerAnim), not only the Animator's tracks
	pcall(function()
		local PlayerAnim = sibling("PlayerAnim")
		local ch = Players.LocalPlayer.Character
		if PlayerAnim and PlayerAnim.hold and ch then
			PlayerAnim.hold(ch, s)
		end
	end)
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
	stun = Color3.fromRGB(255, 220, 110), weaken = Color3.fromRGB(150, 80, 220), hush = Color3.fromRGB(206, 190, 236),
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
					Watch.emit(pulse, 1)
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
	elseif kind == "hush" then
		-- (a slow ring round the mouth, and nothing that comes out of it: motes that fall straight down)
		local mouth = attach(ch:FindFirstChild("Head") or torso, Vector3.new(0, -0.1, 0))
		table.insert(made, mouth)
		em(mouth, { tex = "ring", color = c, light = 0.7, life = { 0.9, 1.1 }, orient = "vperp", size = { { 0, 2.6 }, { 1, 1.3 } }, transp = { { 0, 1 }, { 0.3, 0.35 }, { 1, 1 } } }, 1.6)
		em(mouth, { tex = "dot", color = cs(WHITE:Lerp(c, 0.4), c), life = { 0.6, 0.9 }, speed = { 0.4, 0.9 }, spread = 20, dirn = Enum.NormalId.Bottom, size = { { 0, 0.22 }, { 1, 0 } } }, 6)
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
	for _, kind in { "stun", "burn", "chill", "poison", "bleed", "weaken", "hush", "root", "blind" } do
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
	elseif kind == "weaken" or kind == "blind" or kind == "hush" then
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
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
		-- (three lines of wind off the body: one trail as tall as the monster was a sheet behind it)
		for i, y in { 0.33, 0.02, -0.3 } do
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = att(Vector3.new(0, size.Y * y + 0.28, 0)), att(Vector3.new(0, size.Y * y - 0.28, 0))
			tr.Lifetime = 0.3 - i * 0.04
			tr.MinLength = 0.2
			tr.LightEmission = 1
			tr.Brightness = 2
			tr.FaceCamera = true
			tr.Color = cs(WHITE, c)
			tr.Transparency = ns({ { 0, 0.3 }, { 1, 1 } })
			tr.WidthScale = ns({ { 0, 1 }, { 1, 0 } })
			tr.Parent = root
			table.insert(made, tr)
		end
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
						Watch.emit(crackle, 1)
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
-- (v-boost) a monster struck, on top of its flash and flinch (client/MonsterAnim.struck): sparks
-- off its body thrown along the blow, a glow where it landed and dust kicked up at its feet. A
-- PC at the high tier gets all of it; any other PC the sparks; a phone none (its flash is enough).
function CombatFx.monsterHit(model: Instance?, dir: Vector3?, weight: number?, color: Color3?): boolean
	if not model then
		return false
	end
	local q = quality()
	if q.low then
		return false
	end
	local root, size = bodyOf(model)
	if not root then
		return false
	end
	local center = (root :: BasePart).Position
	if share(center) <= 0 then
		return false
	end
	local S = SP()
	if not S then
		return false
	end
	local w = math.clamp(weight or 1, 0, 3)
	local c = color or Color3.fromRGB(255, 226, 170)
	local d = if dir and dir.Magnitude > 1e-3 then dir.Unit else nil
	local reach = math.clamp(math.max(size.X, size.Z) * 0.35, 0.8, 6)
	local at = center - (if d then d * reach * 0.6 else Vector3.zero) + Vector3.new(0, size.Y * 0.1, 0)
	local feetY = center.Y - size.Y * 0.5
	sparkSpray(at, c, sn(4 + w * 3, 1), { dir = d, spread = if d then 0.5 else 1, speed = 10 + w * 3, len = 0.8 + w * 0.15, floor = feetY + 0.1 })
	if q.tier == "high" then
		glowAt(at, c, 2 + w * 0.8, 0.22)
		if w >= 1.5 then
			dustKick(Vector3.new(center.X, feetY, center.Z), sn(2 + w, 1), math.clamp(size.Y * 0.25, 1, 3))
		end
	end
	return true
end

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
-- (inner: it came down as a ring round a middle where nothing landed)
function CombatFx.slam(center: Vector3, radius: number, color: Color3?, hit: boolean?, inner: number?)
	local c = color or Color3.fromRGB(255, 80, 70)
	local k = share(center)
	if k <= 0 then
		return
	end
	if inner and inner > 2 and inner < radius then
		-- IT BREAKS WHERE IT LANDS: out in the band, all round. A flash and cracks in the safe middle told whoever had
		-- run in there that it was the wrong place
		local mid, band = (inner + radius) / 2, (radius - inner) / 2
		CombatFx.shockRing(center + Vector3.new(0, 0.12, 0), c, radius * 1.03, { r0 = inner, dur = 0.42, width = math.clamp(band * 0.12, 0.3, 1), thick = 0.08 })
		local many = math.clamp(math.floor(mid / 4), 5, 9)
		for i = 1, many do
			local a = (i + (i % 2) * 0.3) / many * math.pi * 2
			local at = center + Vector3.new(math.sin(a), 0, -math.cos(a)) * (mid + (i % 3 - 1) * band * 0.3)
			local near = share(at)
			if near > 0 then
				CombatFx.needles(at + Vector3.new(0, 0.5, 0), c, 5, { dir = Vector3.yAxis, spread = 0.5, len = 1.8, speed = 6, width = 0.12, dur = 0.28 })
				puff("dust", at, 4, Color3.fromRGB(150, 140, 128), math.clamp(band * 0.3, 1, 3), near)
				if i % 2 == 1 then
					CombatFx.coreFlash(at + Vector3.new(0, 0.6, 0), c, math.clamp(band * 0.3, 1, 2.6), 0.2)
					CombatFx.decal(at, CombatFx.elementOfColor(c), math.clamp(band * 0.55, 2, 7), 1.6)
				end
				if i % 3 == 1 then
					CombatFx.debris(at, 2, nil, 3, 0.7)
					CombatFx.light(at + Vector3.new(0, 2, 0), c, 4, 6, 18, 0.4)
				end
			end
		end
		if hit then
			CombatFx.shakeAt(center, 0.5, radius + 30)
		end
		return
	end
	CombatFx.groundRing(center, c, radius, { dust = true })
	emitAt("flare", center + Vector3.new(0, 1, 0), 1, c, math.min(4, radius * 0.3))
	puff("dust", center, 8, Color3.fromRGB(150, 140, 128), math.min(3, radius * 0.25), k)
	if radius > 6 then
		CombatFx.debris(center, 4, nil, radius * 0.5, 0.7)
	end
	CombatFx.light(center + Vector3.new(0, 2, 0), c, 5, radius * 0.6, radius * 1.6, 0.45)
	-- (v-flash) a crisp ring running out across the floor, a second inside it, a white-hot burst
	-- where it came down and cracks left in the ground
	CombatFx.shockRing(center + Vector3.new(0, 0.12, 0), c, radius * 1.05, { dur = 0.42, width = math.clamp(radius * 0.08, 0.3, 1), thick = 0.08 })
	CombatFx.shockRing(center + Vector3.new(0, 0.14, 0), WHITE:Lerp(c, 0.4), radius * 0.6, { dur = 0.3, width = 0.3, thick = 0.06, delay = 0.05 })
	CombatFx.coreFlash(center + Vector3.new(0, 0.8, 0), c, math.min(3, radius * 0.22), 0.2)
	CombatFx.needles(center + Vector3.new(0, 0.6, 0), c, 8, { dir = Vector3.yAxis, spread = 0.75, len = 1.6, speed = radius * 0.6, width = 0.1, dur = 0.26 })
	CombatFx.decal(center, CombatFx.elementOfColor(c), radius * 0.45, 1.6)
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
-- a boss nothing reaches for `time` seconds: a pale light all round it, there from the first moment to
-- the last and gone at once (client/HunterLive's bossGuard)
function CombatFx.bossGuard(model: Instance, time: number)
	local h = Instance.new("Highlight")
	h.Name = "CombatFxGuard"
	h.FillColor = Color3.fromRGB(196, 220, 255)
	h.OutlineColor = Color3.fromRGB(196, 220, 255)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillTransparency = 0.8 -- (it stands there for seconds: a boss painted over white was a paper cut-out)
	h.OutlineTransparency = 0.3
	h.Parent = model
	Debris:AddItem(h, time)
end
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
			h.OutlineColor = gold
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.FillTransparency = 0.8
			h.OutlineTransparency = 0.3
			h.Parent = model
			animate(t, function(a)
				local pulse = 0.5 + 0.5 * math.sin(a * t * 14)
				h.FillTransparency = 0.74 + 0.22 * pulse
				h.OutlineTransparency = 0.3 + a * 0.6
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
local function nearestModel(pos: Vector3, attr: string?, within: number?): Instance?
	local best, bd = nil, within or 30
	pcall(function()
		local world = Workspace:FindFirstChild("BitLevelingLive")
		local folder = world and world:FindFirstChild("LiveNPCs")
		if not folder then
			return
		end
		for _, m in folder:GetChildren() do
			local root = (m :: any).PrimaryPart
			if root and (not attr or m:GetAttribute(attr)) and not m:GetAttribute("RisenBy") then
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
	-- (yours opens on its own hinge: client/ChestShow)
	local Show = sibling("ChestShow")
	if at and not (d.player == ctx.me and Show and Show.at(at)) then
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
		-- (the words are STRIKE NOW!, under its bar: client/HunterLive)
		CombatFx.bossOpen(at, d.time, nearestModel(at, "Boss"))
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

-- ══ THE FLASH LAYER (v-flash): the anime beats under every blow, move, proc and death ═════════
-- Built of Neon parts out of the pool above (the budget), moved by the engine's tweens where
-- nothing has to be worked out each frame, so it reads in Roblox before a single generated
-- texture is published: a white-hot core in a coloured shell, crisp flat shock rings, needles
-- of light, each element's own shapes, marks left on the ground, glyph circles, the screen's
-- flash and the slow-mo beat. Light, sparks and shards only: nothing here is ever gore.
local UP = Vector3.yAxis
local function tweenTo(inst: Instance, d: number, goals: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	pcall(function()
		local tw = TweenService:Create(inst, TweenInfo.new(math.max(0.01, d), style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goals)
		tw:Play()
		tweening[inst] = tw
	end)
end
CombatFx.tweenTo = tweenTo
local TWEENED = { "Size", "CFrame", "Color", "Transparency" }
local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function blend(a: any, b: any, k: number): any
	return if type(a) == "number" then a + (b - a) * k else a:Lerp(b, k)
end
-- (the engine's easing curves this layer uses, for the lights that are moved from here)
local function eased(k: number, style: any, dir: any): number
	local into = dir == Enum.EasingDirection.In
	local u = if into then k else 1 - k
	local v
	if style == Enum.EasingStyle.Quart then
		v = u ^ 4
	elseif style == Enum.EasingStyle.Sine then
		v = 1 - math.cos(u * math.pi / 2)
	elseif style == Enum.EasingStyle.Back then
		v = u * u * (2.70158 * u - 1.70158)
	else
		v = u * u
	end
	return if into then v else 1 - v
end
-- a pooled part moved by the engine: `props` now, `goals` over d seconds, then (o.after) a
-- second tween, and back to the pool. o: { delay, style, dir, after = { d, goals, style, dir } }
local function tweenPart(shape: Enum.PartType?, props: any, d: number, goals: any, o: any?): BasePart?
	o = o or {}
	local delay = (o :: any).delay or 0
	if delay > 0 then
		later(delay, function()
			tweenPart(shape, props, d, goals, { style = (o :: any).style, dir = (o :: any).dir, after = (o :: any).after })
		end)
		return nil
	end
	local L = lightOf(shape, props)
	if L then
		startClock()
		local two = (o :: any).after
		local whole = d + (if two then two[1] else 0)
		return L.bar(props, whole, function(p: any, k: number)
			local t = k * whole
			local e = eased(clamp01(t / math.max(0.01, d)), (o :: any).style, (o :: any).dir)
			local function mix(name: string)
				local v = props[name]
				local g = goals[name]
				if g ~= nil and v ~= nil then
					v = blend(v, g, e)
				end
				if two and t > d and two[2][name] ~= nil then
					v = blend(v, two[2][name], eased(clamp01((t - d) / math.max(0.01, two[1])), two[3], two[4]))
				end
				if v ~= nil then
					p[name] = v
				end
			end
			for _, name in TWEENED do
				mix(name)
			end
		end)
	end
	local p = takePart(shape, props)
	if not p then
		return nil
	end
	local gen = genNow(p) :: number
	tweenTo(p, d, goals, (o :: any).style, (o :: any).dir)
	local after = (o :: any).after
	local total = d
	if after then
		total += after[1]
		later(d, function()
			if genOf[p] == gen then
				tweenTo(p, after[1], after[2], after[3], after[4])
			end
		end)
	end
	later(total + 0.05, function()
		givePart(p, gen)
	end)
	return p
end
CombatFx.tweenPart = tweenPart
-- a basis whose Y is `normal` (a ring or a glyph lies across it)
local function basis(pos: Vector3, normal: Vector3?): CFrame
	local nrm = if normal and normal.Magnitude > 1e-3 then normal.Unit else UP
	local ref = if math.abs(nrm.Y) > 0.95 then Vector3.zAxis else UP
	local x = ref:Cross(nrm).Unit
	local z = x:Cross(nrm).Unit
	return CFrame.fromMatrix(pos, x, nrm, z)
end
CombatFx.basis = basis
local function lod(count: number): number
	-- (how many pieces to build: fewer on a phone, a low graphics level or a crowded pool)
	local q = quality()
	local k = (if q.low then 0.55 elseif q.tier == "high" then 1.25 else 1) * math.clamp(0.35 + room(), 0.35, 1)
	return math.max(1, math.floor(count * k + 0.5))
end
CombatFx.lod = lod

-- (v-flash) crystal shards: splinters bursting out of a point, falling, hopping once and gone (a monster's
-- death, a mana crystal breaking): client/Shards. Where that can't be had: little diamonds of light, pooled.
function CombatFx.crystals(pos: Vector3, color: Color3, count: number, k: number?)
	local kk = k or 1
	if share(pos) <= 0 then
		return
	end
	local Sh = sibling("Shards")
	if Sh and pcall(Sh.burst, pos, color, lod(count), kk) then
		return
	end
	local pale = WHITE:Lerp(color, 0.5)
	for i = 1, lod(count) do
		local v = Vector3.new(math.random() - 0.5, 0.2 + math.random() * 0.9, math.random() - 0.5).Unit
		local out = pos + v * (1.2 + math.random() * 1.8) * kk
		local rise = out + Vector3.new((math.random() - 0.5) * 0.6, (2.5 + math.random() * 2.5) * kk, (math.random() - 0.5) * 0.6)
		local s = (0.28 + math.random() * 0.3) * math.sqrt(kk)
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		tweenPart(nil, { Size = Vector3.new(s, s * 1.8, s), CFrame = CFrame.new(pos) * spin, Color = if i % 3 == 0 then WHITE else (if i % 2 == 0 then pale else color), Material = if i % 2 == 0 then Enum.Material.Glass else Enum.Material.Neon, Transparency = 0.05 }, 0.18,
			{ CFrame = CFrame.new(out) * spin * CFrame.Angles(0.8, 1.2, 0) }, { style = Enum.EasingStyle.Quart, after = { 0.7 + math.random() * 0.3, { CFrame = CFrame.new(rise) * spin * CFrame.Angles(2, 3, 0), Size = Vector3.new(s * 0.2, s * 0.4, s * 0.2), Transparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In } })
	end
end
-- (v-flash) the element gathering: needles of light drawn in from all round to a point over
-- `dur` (a cast winding up, a charge), the last arriving as it's loosed
function CombatFx.gather(pos: Vector3, color: Color3, count: number, radius: number, dur: number)
	if share(pos) <= 0 then
		return
	end
	local m = lod(count)
	local d = math.clamp(dur, 0.15, 2)
	for i = 1, m do
		local v = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)
		v = if v.Magnitude > 1e-3 then v.Unit else UP
		local from = pos + v * radius * (0.7 + math.random() * 0.5)
		local L = 0.6 + math.random() * 0.8
		local start = (i - 1) / m * d * 0.7
		local travel = math.max(0.12, d * 0.45)
		tweenPart(nil, { Size = Vector3.new(0.09, 0.09, L), CFrame = CFrame.lookAt(from, pos), Color = if i % 3 == 0 then WHITE else color, Transparency = 0.15 }, travel,
			{ Size = Vector3.new(0.05, 0.05, L * 0.3), CFrame = CFrame.lookAt(pos + v * 0.25, pos), Transparency = 0.6 }, { delay = start, style = Enum.EasingStyle.Quart, dir = Enum.EasingDirection.In })
	end
end
-- (v-flash) a charge: a ball of the colour swelling at a point for `dur` in a soft shell, that
-- pops in a white-hot flash when it's loosed
function CombatFx.charge(pos: Vector3, color: Color3, dur: number, size: number?)
	if share(pos) <= 0 then
		return
	end
	local s = size or 1
	local d = math.clamp(dur, 0.1, 2)
	local S = SP()
	if S and S.can("star4") then
		-- (a point of light that grows an edge as it fills, then goes in one beat)
		S.emit("glow", { at = pos, life = d, size = { { 0, 0.5 * s }, { 1, 2.6 * s } }, alpha = { { 0, 0.3 }, { 1, 0.85 } }, color = color, bright = bright(1.7) })
		S.emit("star4", { at = pos, life = d, size = { { 0, 0.3 * s }, { 0.7, 1.5 * s }, { 1, 2.4 * s } }, aspect = 0.8, alpha = { { 0, 0.6 }, { 1, 1 } }, color = WHITE:Lerp(color, 0.35), bright = bright(2.2), spin = 150 })
		S.emit("hitstar", { at = pos, delay = d, life = 0.08, size = { { 0, 1.4 * s }, { 1, 2.8 * s } }, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.25), bright = bright(2.2), rot = math.random() * 360 })
		return
	end
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.15 * s, CFrame = CFrame.new(pos), Color = WHITE:Lerp(color, 0.25), Transparency = 0.05 }, d,
		{ Size = Vector3.one * 0.9 * s }, { style = Enum.EasingStyle.Quad, dir = Enum.EasingDirection.In, after = { 0.06, { Size = Vector3.one * 0.1, Transparency = 1 } } })
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.4 * s, CFrame = CFrame.new(pos), Color = color, Material = Enum.Material.ForceField, Transparency = 0.4 }, d,
		{ Size = Vector3.one * 2 * s, Transparency = 0.15 }, { style = Enum.EasingStyle.Sine, after = { 0.08, { Size = Vector3.one * 0.3, Transparency = 1 } } })
	later(d, function()
		CombatFx.coreFlash(pos, color, 0.9 * s, 0.16)
	end)
end
-- (v-flash) mana motes: small balls of light that drift up and wink out
function CombatFx.motes(pos: Vector3, color: Color3, count: number, k: number?)
	local kk = k or 1
	if share(pos) <= 0 then
		return
	end
	for _ = 1, lod(count) do
		local s = (0.18 + math.random() * 0.16) * kk
		local from = pos + Vector3.new((math.random() - 0.5) * 1.5, (math.random() - 0.5), (math.random() - 0.5) * 1.5) * kk
		local to = from + Vector3.new((math.random() - 0.5) * 1.2, (3 + math.random() * 3) * kk, (math.random() - 0.5) * 1.2)
		tweenPart(Enum.PartType.Ball, { Size = Vector3.one * s, CFrame = CFrame.new(from), Color = color, Transparency = 0.05 }, 0.9 + math.random() * 0.5,
			{ Size = Vector3.one * s * 0.25, CFrame = CFrame.new(to), Transparency = 1 }, { style = Enum.EasingStyle.Sine, dir = Enum.EasingDirection.In })
	end
end

-- a burst of light: a white-hot ball in a coloured shell, both blooming and gone in a blink
function CombatFx.coreFlash(pos: Vector3, color: Color3, size: number?, dur: number?)
	if share(pos) <= 0 then
		return
	end
	local s = size or 1
	local d = dur or 0.2
	-- (v-boost) the textured layer: a soft glow round it, and a star of light turning in it
	local S = SP()
	if S then
		glowAt(pos, color, s * 2.6, d * 1.9)
		S.emit("dot", { at = pos, life = d * 0.8, size = { { 0, s * 0.8 }, { 0.3, s * 1.9 }, { 1, s * 0.9 } }, alpha = { { 0, 1 }, { 0.5, 1 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.15), color1 = color, bright = bright(3) })
		S.emit("flare", { at = pos, life = d * 1.3, size = { { 0, s * 3.2 }, { 1, s * 1 } }, alpha = { { 0, 1 }, { 1, 0 } }, color = color:Lerp(WHITE, 0.45), bright = bright(2.6), rot = math.random() * 360, spin = 70 })
	end
end
-- a crisp ring of light: segments round a circle that run out from r0 to r1 and thin away.
-- o: { r0, dur, thick, width, segs, normal (the ring lies across it: up = flat on the floor),
--      delay, material, transparency }
function CombatFx.shockRing(pos: Vector3, color: Color3, radius: number, o: any?)
	o = o or {}
	if share(pos) <= 0 or radius <= 0 then
		return
	end
	local delay = (o :: any).delay or 0
	if delay > 0 then
		local copy = table.clone(o :: any)
		copy.delay = 0
		later(delay, function()
			CombatFx.shockRing(pos, color, radius, copy)
		end)
		return
	end
	local r0 = math.max(0.2, (o :: any).r0 or radius * 0.18)
	local d = (o :: any).dur or 0.32
	local n = lod((o :: any).segs or math.clamp(math.floor(radius * 1.6 + 8), 10, 22))
	-- (v-boost) the soft ring as one picture under the crisp segments: the PC tier keeps them
	-- all, any other PC fewer, a phone's picture carries the ring alone
	if (o :: any).plane ~= false and ringPlane(pos, color, r0, radius, d, if (o :: any).normal then (o :: any).normal else Vector3.yAxis, { bright = 2 }) then
		return -- (one ring, never one laid over another)
	end
	n = math.max(n, 6)
	local w = (o :: any).width or math.clamp(radius * 0.09, 0.25, 1.4)
	local th = (o :: any).thick or 0.12
	local b = basis(pos, (o :: any).normal)
	local mat = (o :: any).material or Enum.Material.Neon
	local t0 = (o :: any).transparency or 0.02
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local turn = b * CFrame.Angles(0, a, 0)
		local chord0 = 2 * math.pi * r0 / n * 1.12
		local chord1 = 2 * math.pi * radius / n * 1.12
		tweenPart(nil, { Size = Vector3.new(chord0, th, w), CFrame = turn * CFrame.new(0, 0, -r0), Color = color, Material = mat, Transparency = t0 }, d,
			{ Size = Vector3.new(chord1, th * 0.6, w * 0.25), CFrame = turn * CFrame.new(0, 0, -radius), Transparency = 1 }, { style = Enum.EasingStyle.Quart })
	end
end
-- needles of light thrown out from a point (sparks that read without a texture)
-- o: { dir (a cone round it), spread (0..1: 1 all round), len, speed, width, dur, gravity }
function CombatFx.needles(pos: Vector3, color: Color3, count: number, o: any?)
	o = o or {}
	local k = share(pos)
	if k <= 0 then
		return
	end
	if SP() then
		sparkSpray(pos, color, sn(math.ceil(count * 1.2), k), { dir = (o :: any).dir, spread = (o :: any).spread or 1, speed = ((o :: any).speed or 5) * 3.4, len = ((o :: any).len or 1.6) * 0.75, floor = (o :: any).floor, gravity = 22 + ((o :: any).gravity or 0) * 14, life = math.clamp(((o :: any).dur or 0.24) * 3, 0.5, 1.2) })
		return
	end
	local m = lod(n(count, k))
	local dir = (o :: any).dir
	local spread = (o :: any).spread or 1
	local len = (o :: any).len or 1.6
	local reach = (o :: any).speed or 5
	local w = (o :: any).width or 0.12
	local d = (o :: any).dur or 0.24
	for _ = 1, m do
		local v = Vector3.new(math.random() - 0.5, math.random() - 0.35, math.random() - 0.5)
		if v.Magnitude < 1e-3 then
			v = UP
		end
		v = v.Unit
		if dir and typeof(dir) == "Vector3" and (dir :: Vector3).Magnitude > 1e-3 then
			v = ((dir :: Vector3).Unit * (1 - spread) * 1.6 + v * spread)
			v = if v.Magnitude > 1e-3 then v.Unit else (dir :: Vector3).Unit
		end
		local L = len * (0.6 + math.random() * 0.7)
		local go = reach * (0.6 + math.random() * 0.8)
		local start = pos + v * 0.3
		local fin = pos + v * go + Vector3.new(0, -((o :: any).gravity or 0) * go * 0.15, 0)
		tweenPart(nil, { Size = Vector3.new(w, w, L), CFrame = CFrame.lookAt(start, start + v), Color = if math.random() < 0.35 then WHITE else color, Transparency = 0 }, d,
			{ Size = Vector3.new(w * 0.4, w * 0.4, L * 0.2), CFrame = CFrame.lookAt(fin, fin + v), Transparency = 1 }, { style = Enum.EasingStyle.Quart })
	end
	-- (v-boost) real sparks with them: they fly on, fall and skid on the floor
	if (o :: any).sparks ~= false then
		sparkSpray(pos, color, sn(count * 0.8, k), { dir = dir, spread = spread, speed = reach * 3.2, len = len * 0.55, floor = (o :: any).floor, gravity = 22 + ((o :: any).gravity or 0) * 14 })
	end
end
-- a glyph circle: an outer ring and an inner one turning the other way, runes between them and a
-- faint disc, that opens, turns for `dur` and fades. o: { normal, spin (turns a second), delay }
function CombatFx.glyph(pos: Vector3, color: Color3, radius: number, dur: number, o: any?)
	o = o or {}
	if share(pos) <= 0 then
		return
	end
	local delay = (o :: any).delay or 0
	if delay > 0 then
		local copy = table.clone(o :: any)
		copy.delay = 0
		later(delay, function()
			CombatFx.glyph(pos, color, radius, dur, copy)
		end)
		return
	end
	local b = basis(pos, (o :: any).normal)
	local spin = (o :: any).spin or 0.35
	local open = math.min(0.18, dur * 0.3)
	-- (v-boost) the circle itself as a picture (runes, a star, rings in rings) turning, and a
	-- rune ring inside turning the other way; the Neon draws fewer pieces over them
	local pictured = false
	local S = SP()
	if S then
		local ok = (o :: any).plane ~= false and S.plane("magic_circle", { at = pos, normal = b.UpVector, faceCamera = true, life = dur, lift = 0.04,
			size = { { 0, radius * 0.7 / 0.97 }, { math.clamp(open / dur, 0.05, 0.5), 2 * radius / 0.97 }, { 1, 2 * radius / 0.97 } },
			alpha = { { 0, 0 }, { math.clamp(open / dur, 0.05, 0.5), 0.68 }, { 0.8, 0.55 }, { 1, 0 } }, color = color, bright = bright(1.4), rot = math.random() * 360, spin = spin * 160 })
		if ok then
			pictured = true
			S.plane("glyph_ring", { at = pos, normal = b.UpVector, faceCamera = true, life = dur, lift = 0.07,
				size = { { 0, radius * 0.4 }, { math.clamp(open / dur, 0.05, 0.5) * 1.3, 2 * radius * 0.6 / 0.94 }, { 1, 2 * radius * 0.6 / 0.94 } },
				alpha = { { 0, 0 }, { math.clamp(open / dur, 0.05, 0.5) * 1.3, 0.6 }, { 0.8, 0.5 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.5), bright = bright(1.5), rot = math.random() * 360, spin = -spin * 220 })
			-- (the picture is the circle: no blocks of light laid over it, so what stands in it shows)
			CombatFx.light(pos, color, 1.6, radius, radius * 1.7, dur)
			return
		end
	end
	local bright = WHITE:Lerp(color, 0.35)
	local rings = { { r = radius, n = lod(if pictured then 9 else 14), w = 0.16 + radius * 0.025, dirn = 1, c = color }, { r = radius * 0.66, n = lod(if pictured then 5 else 9), w = 0.12 + radius * 0.02, dirn = -1.6, c = bright } }
	for _, ring in rings do
		for i = 0, ring.n - 1 do
			local a0 = i / ring.n * math.pi * 2
			local chord = 2 * math.pi * ring.r / ring.n * (if ring.dirn > 0 then 0.78 else 0.55)
			livePart(nil, { Size = Vector3.new(0.05, 0.08, ring.w), CFrame = b, Color = ring.c, Transparency = 1 }, dur, function(p, t)
				local grow = math.clamp(t * dur / open, 0, 1)
				local a = a0 + t * dur * spin * ring.dirn * math.pi * 2
				local rr = ring.r * (0.35 + 0.65 * (1 - (1 - grow) * (1 - grow)))
				p.CFrame = b * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -rr)
				p.Size = Vector3.new(chord * grow + 0.05, 0.08, ring.w)
				p.Transparency = if t > 0.8 then 0.1 + (t - 0.8) * 4.5 else 0.1
			end)
		end
	end
	-- runes: small diamonds standing between the rings (the picture has its own)
	local runes = if pictured then 0 else lod(6)
	for i = 0, runes - 1 do
		local a0 = (i + 0.5) / runes * math.pi * 2
		livePart(nil, { Size = Vector3.new(0.34, 0.06, 0.34), CFrame = b, Color = bright, Transparency = 1 }, dur, function(p, t)
			local a = a0 - t * dur * spin * 0.6 * math.pi * 2
			local rr = radius * 0.83
			local pop = math.clamp((t * dur - open * 0.6) / 0.12, 0, 1)
			p.CFrame = b * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -rr) * CFrame.Angles(0, math.rad(45), 0)
			p.Size = Vector3.new(0.34 + radius * 0.05, 0.06, 0.34 + radius * 0.05) * (0.3 + 0.7 * pop)
			p.Transparency = if pop <= 0 then 1 elseif t > 0.8 then (t - 0.8) * 5 else 0.05
		end)
	end
	-- the disc under it, and a light
	tweenPart(Enum.PartType.Cylinder, { Size = Vector3.new(0.04, radius * 0.6, radius * 0.6), CFrame = b * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 0.9 }, open,
		{ Size = Vector3.new(0.04, radius * 2, radius * 2), Transparency = 0.82 }, { after = { math.max(0.05, dur - open), { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	CombatFx.light(pos, color, 2.5, radius * 1.2, radius * 2.2, dur)
end

-- ── each element, at a glance ─────────────────────────────────────────────────────
-- the element's own shapes where something lands (k: how big, 1 an ordinary blow)
-- o: { floor (Y of the ground), dir (the way the blow went) }
local BURST: { [string]: (Vector3, any, number, any) -> () } = {}
BURST.fire = function(pos, pal, k, o)
	-- tongues of flame licking up, embers drifting, a shimmer of heat
	for i = 1, lod(5) do
		local a = i / 5 * math.pi * 2 + math.random() * 0.6
		local off = Vector3.new(math.cos(a), 0, math.sin(a)) * k * (0.4 + math.random() * 0.8)
		local base = pos + off - Vector3.new(0, 0.4 * k, 0)
		local h = (1.8 + math.random() * 1.6) * k
		tweenPart(Enum.PartType.Ball, { Size = Vector3.new(0.7 * k, 0.6 * k, 0.7 * k), CFrame = CFrame.new(base), Color = if i % 2 == 0 then pal.glow else pal.core, Transparency = 0.05 }, 0.16,
			{ Size = Vector3.new(0.55 * k, h, 0.55 * k), CFrame = CFrame.new(base + Vector3.new(0, h * 0.5, 0)) }, { style = Enum.EasingStyle.Back, after = { 0.3, { Size = Vector3.new(0.1, h * 1.3, 0.1), CFrame = CFrame.new(base + Vector3.new(0, h * 1.1, 0)), Transparency = 1 } } })
	end
	for _ = 1, lod(7) do
		local s = (0.18 + math.random() * 0.2) * math.sqrt(k)
		local drift = Vector3.new((math.random() - 0.5) * 4, 3 + math.random() * 4, (math.random() - 0.5) * 4) * k
		tweenPart(Enum.PartType.Ball, { Size = Vector3.one * s, CFrame = CFrame.new(pos), Color = Color3.fromRGB(255, 200, 90), Transparency = 0 }, 0.7 + math.random() * 0.5,
			{ Size = Vector3.one * s * 0.3, CFrame = CFrame.new(pos + drift), Transparency = 1 }, { style = Enum.EasingStyle.Sine })
	end
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * k, CFrame = CFrame.new(pos), Color = pal.core, Material = Enum.Material.ForceField, Transparency = 0.2 }, 0.4, { Size = Vector3.one * k * 5, Transparency = 1 })
	puff("flame", pos, 5, pal.core, k, 1)
	puff("embers", pos, 8, pal.core, k, 1)
end
BURST.frost = function(pos, pal, k, o)
	-- ice shards bursting out and hanging a moment, mist
	for _ = 1, lod(6) do
		local v = Vector3.new(math.random() - 0.5, 0.25 + math.random() * 0.8, math.random() - 0.5).Unit
		local L = (1 + math.random() * 1.2) * k
		local fin = pos + v * (1.4 + math.random() * 1.6) * k
		tweenPart(nil, { Size = Vector3.new(0.12, 0.12, L * 0.3), CFrame = CFrame.lookAt(pos, pos + v), Color = pal.glow, Material = Enum.Material.Ice, Transparency = 0 }, 0.1,
			{ Size = Vector3.new(0.3 * k, 0.3 * k, L), CFrame = CFrame.lookAt(fin, fin + v) }, { style = Enum.EasingStyle.Quart, after = { 0.5, { Size = Vector3.new(0.05, 0.05, L * 0.6), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
	puff("mist", pos, 4, pal.glow, k, 1)
	puff("flakes", pos, 8, pal.glow, k, 1)
end
BURST.lightning = function(pos, pal, k, o)
	-- forked arcs out of it, a flicker, and the afterimage of a second strike
	for i = 1, math.max(2, lod(3)) do
		local v = Vector3.new(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5)
		v = if v.Magnitude > 1e-3 then v.Unit else UP
		local fin = pos + v * (2.5 + math.random() * 2.5) * k
		CombatFx.bolt(pos, fin, { color = if i % 2 == 0 then pal.glow else pal.core, width = 0.14 + 0.06 * k, life = 0.24, jitter = 0.22 })
	end
	later(0.07, function()
		local v = Vector3.new(math.random() - 0.5, 0.4, math.random() - 0.5).Unit
		CombatFx.bolt(pos + Vector3.new(0, 4 * k, 0), pos - v * 0.5, { color = pal.glow, width = 0.1 + 0.05 * k, life = 0.16, jitter = 0.18 })
	end)
	CombatFx.needles(pos, pal.glow, 6, { len = 1.2 * k, speed = 4 * k, width = 0.08, dur = 0.14 })
	CombatFx.light(pos, pal.glow, 8, 8 * k, 16 * k, 0.12)
	later(0.08, function()
		CombatFx.light(pos, pal.core, 6, 6 * k, 12 * k, 0.1)
	end)
	puff("streaks", pos, 8, pal.glow, k * 0.8, 1)
end
BURST.wind = function(pos, pal, k, o)
	-- a swirl of cutting wind turning round it as it rises, cut lines across it
	local n = lod(6)
	for i = 0, n - 1 do
		local a0 = i / n * math.pi * 2
		livePart(nil, { Size = Vector3.new(0.08, 0.08, 1.4 * k), CFrame = CFrame.new(pos), Color = if i % 2 == 0 then pal.glow else pal.core, Transparency = 0.1 }, 0.42, function(p, t)
			local a = a0 + t * 9
			local r = k * (0.6 + 1.6 * t)
			local here = pos + Vector3.new(math.cos(a) * r, (t - 0.3) * 2.4 * k, math.sin(a) * r)
			p.CFrame = CFrame.lookAt(here, here + Vector3.new(-math.sin(a), 0.15, math.cos(a)))
			p.Transparency = 0.1 + 0.9 * t * t
		end)
	end
	local d = (o and o.dir) or Vector3.new(1, 0, 0)
	local side = if typeof(d) == "Vector3" and (d :: Vector3).Magnitude > 1e-3 then (d :: Vector3):Cross(UP) else Vector3.xAxis
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	for j = -1, 1, 2 do
		local tilt = side + Vector3.new(0, j * 0.6, 0)
		CombatFx.streak(pos - tilt * 2.2 * k, pos + tilt * 2.2 * k, pal.glow, 0.22 * k, 0.2)
	end
	puff("swirl", pos, 1, pal.core, k, 1)
end
BURST.earth = function(pos, pal, k, o)
	-- rock spikes break up through the ground, dust, stones thrown
	local floorY = (o and o.floor) or CombatFx.floorAt(pos)
	for i = 1, lod(4) do
		local a = i / 4 * math.pi * 2 + math.random() * 0.8
		local at = Vector3.new(pos.X + math.cos(a) * k * 1.1, floorY, pos.Z + math.sin(a) * k * 1.1)
		local h = (1.6 + math.random() * 1.4) * k
		local lean = CFrame.Angles(math.cos(a) * 0.35, 0, -math.sin(a) * 0.35)
		tweenPart(nil, { Size = Vector3.new(0.7 * k, 0.2, 0.7 * k), CFrame = CFrame.new(at) * lean, Color = pal.dark, Material = Enum.Material.Slate, Transparency = 0 }, 0.1,
			{ Size = Vector3.new(0.75 * k, h, 0.75 * k), CFrame = CFrame.new(at) * lean * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, a, 0) }, { style = Enum.EasingStyle.Back, after = { 0.6, { Size = Vector3.new(0.5 * k, 0.2, 0.5 * k), CFrame = CFrame.new(at - Vector3.new(0, 0.4, 0)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
	CombatFx.debris(pos, 3, pal.dark, 3 * k, 0.6 * k)
	puff("dust", pos, 6, Color3.fromRGB(160, 140, 116), k * 1.2, 1)
end
BURST.water = function(pos, pal, k, o)
	-- a splash thrown up in arcs, ripples running out on the ground
	local floorY = (o and o.floor) or CombatFx.floorAt(pos)
	for _ = 1, lod(7) do
		local a = math.random() * math.pi * 2
		local reach = (1.5 + math.random() * 2) * k
		local hgt = (1.5 + math.random() * 2) * k
		local s = (0.22 + math.random() * 0.2) * math.sqrt(k)
		local from = pos
		livePart(Enum.PartType.Ball, { Size = Vector3.one * s, CFrame = CFrame.new(from), Color = if math.random() < 0.5 then pal.glow else pal.core, Material = Enum.Material.Glass, Transparency = 0.15 }, 0.55, function(p, t)
			local here = from + Vector3.new(math.cos(a) * reach * t, math.sin(t * math.pi) * hgt - t * 1.5, math.sin(a) * reach * t)
			p.CFrame = CFrame.new(here)
			p.Transparency = 0.15 + 0.85 * math.max(0, t - 0.6) * 2.5
		end)
	end
	for j = 0, 1 do
		CombatFx.shockRing(Vector3.new(pos.X, floorY + 0.12, pos.Z), pal.glow, (2 + j * 1.4) * k, { dur = 0.6, delay = j * 0.12, width = 0.16, thick = 0.06, transparency = 0.25 })
	end
	puff("drips", pos, 10, pal.glow, k, 1)
end
BURST.holy = function(pos, pal, k, o)
	-- rays standing up round it, a halo closing over it
	for i = 1, lod(5) do
		local a = i / 5 * math.pi * 2 + math.random() * 0.5
		local at = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * k * (0.6 + math.random() * 0.8)
		local h = (5 + math.random() * 3) * k
		tweenPart(nil, { Size = Vector3.new(0.25 * k, 0.4, 0.25 * k), CFrame = CFrame.new(at), Color = if i % 2 == 0 then WHITE else pal.glow, Transparency = 0.05 }, 0.12,
			{ Size = Vector3.new(0.3 * k, h, 0.3 * k), CFrame = CFrame.new(at + Vector3.new(0, h * 0.5, 0)) }, { style = Enum.EasingStyle.Quart, after = { 0.35, { Size = Vector3.new(0.02, h * 1.2, 0.02), Transparency = 1 } } })
	end
	CombatFx.shockRing(pos + Vector3.new(0, 1.6 * k, 0), pal.core, 0.9 * k, { r0 = 2.2 * k, dur = 0.45, width = 0.18, thick = 0.1, segs = 12 })
	puff("rays", pos, 1, pal.core, k, 1)
	puff("motes", pos, 8, pal.glow, k, 1)
end
BURST.void = function(pos, pal, k, o)
	-- a dark orb with a violet rim that swells and caves in on itself, motes pulled in
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.4 * k, CFrame = CFrame.new(pos), Color = BLACK, Material = Enum.Material.SmoothPlastic, Transparency = 0 }, 0.14,
		{ Size = Vector3.one * 2.2 * k }, { style = Enum.EasingStyle.Back, after = { 0.2, { Size = Vector3.one * 0.05, Transparency = 0.6 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In } })
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.6 * k, CFrame = CFrame.new(pos), Color = pal.core, Transparency = 0.45 }, 0.14,
		{ Size = Vector3.one * 2.8 * k }, { style = Enum.EasingStyle.Back, after = { 0.2, { Size = Vector3.one * 0.1, Transparency = 0.9 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In } })
	later(0.33, function()
		CombatFx.coreFlash(pos, pal.glow, 0.6 * k, 0.16)
		CombatFx.shockRing(pos, pal.core, 2.4 * k, { dur = 0.22, width = 0.14, normal = (o and o.dir) or UP, segs = 12 })
	end)
	puff("inward", CFrame.new(pos), 14, pal.glow, k * 1.1, 1)
end
-- splinters of old bone, thrown out and falling, and the light of a lantern between them
local BONE = Color3.fromRGB(226, 214, 184)
BURST.grave = function(pos, pal, k, o)
	for _ = 1, lod(6) do
		local d = Vector3.new(math.random() - 0.5, 0.15 + math.random() * 0.6, math.random() - 0.5).Unit
		local far, spin = (1.8 + math.random() * 1.6) * k, math.random() * 6
		livePart(nil, { Size = Vector3.new(0.16, 0.16, (0.7 + math.random() * 0.6) * k), CFrame = CFrame.lookAt(pos, pos + d), Color = BONE, Material = Enum.Material.Limestone, Transparency = 0 }, 0.6, function(p, t)
			p.CFrame = CFrame.lookAt(pos, pos + d) * CFrame.new(0, 0, -far * (1 - (1 - t) ^ 2)) * CFrame.Angles(spin * t, spin * t * 0.6, 0) + Vector3.new(0, -4.5 * t * t * k, 0)
			p.Transparency = if t < 0.7 then 0 else (t - 0.7) / 0.3
		end)
	end
	puff("motes", pos, 8, pal.core, k, 1)
	CombatFx.shockRing(pos, pal.core, 2.2 * k, { dur = 0.25, width = 0.14, normal = (o and o.dir) or UP, segs = 12 })
end
BURST.venom = function(pos, pal, k, o)
	-- green bubbles swelling and popping, drips
	for _ = 1, lod(6) do
		local s = (0.3 + math.random() * 0.45) * k
		local at = pos + Vector3.new((math.random() - 0.5) * 2, (math.random() - 0.5), (math.random() - 0.5) * 2) * k
		local rise = at + Vector3.new(0, (0.8 + math.random() * 1.4) * k, 0)
		tweenPart(Enum.PartType.Ball, { Size = Vector3.one * s * 0.3, CFrame = CFrame.new(at), Color = if math.random() < 0.5 then pal.core else pal.glow, Material = Enum.Material.Glass, Transparency = 0.2 }, 0.35 + math.random() * 0.25,
			{ Size = Vector3.one * s, CFrame = CFrame.new(rise) }, { style = Enum.EasingStyle.Sine, after = { 0.08, { Size = Vector3.one * s * 1.5, Transparency = 1 } } })
	end
	puff("bubbles", pos, 6, pal.core, k, 1)
	puff("drips", pos, 6, pal.core, k, 1)
end
BURST.life = function(pos, pal, k, o)
	-- leaves and petals spiralling out and drifting down
	local pink = Color3.fromRGB(255, 170, 205)
	for i = 1, lod(8) do
		local a0 = math.random() * math.pi * 2
		local r1 = (1.5 + math.random() * 2) * k
		local c = if i % 3 == 0 then pink elseif i % 2 == 0 then pal.glow else pal.core
		livePart(nil, { Size = Vector3.new(0.34 * k, 0.05, 0.52 * k), CFrame = CFrame.new(pos), Color = c, Material = if c == pink then Enum.Material.Neon else Enum.Material.Grass, Transparency = 0 }, 0.95, function(p, t)
			local a = a0 + t * 3
			local here = pos + Vector3.new(math.cos(a) * r1 * t, math.sin(t * math.pi) * 1.6 * k - t * 0.8, math.sin(a) * r1 * t)
			p.CFrame = CFrame.new(here) * CFrame.Angles(math.sin(t * 14 + a0) * 0.9, a * 2, math.cos(t * 11) * 0.6)
			p.Transparency = math.max(0, t - 0.65) * 2.8
		end)
	end
	puff("leaves", pos, 6, pal.core, k, 1)
	puff("motes", pos, 6, pal.glow, k, 1)
end
BURST.mana = function(pos, pal, k, o)
	-- a glyph flashing open where it struck
	local dir = (o and o.dir)
	CombatFx.glyph(pos, pal.core, 1.4 * k, 0.34, { normal = if typeof(dir) == "Vector3" and (dir :: Vector3).Magnitude > 1e-3 then dir else UP, spin = 0.8 })
	puff("motes", pos, 8, pal.glow, k, 1)
end
BURST.sound = function(pos, pal, k, o)
	-- rings, one after another, standing across the blow and lying on the ground
	local dir = (o and o.dir)
	local nrm = if typeof(dir) == "Vector3" and (dir :: Vector3).Magnitude > 1e-3 then dir else Vector3.new(0, 0, 1)
	for j = 0, 2 do
		CombatFx.shockRing(pos, if j % 2 == 0 then pal.glow else pal.core, (1.6 + j * 1.1) * k, { dur = 0.3, delay = j * 0.07, width = 0.12, thick = 0.06, normal = nrm, segs = 14 })
	end
	local floorY = (o and o.floor) or CombatFx.floorAt(pos)
	CombatFx.shockRing(Vector3.new(pos.X, floorY + 0.12, pos.Z), pal.core, 3.5 * k, { dur = 0.4, width = 0.14, thick = 0.06 })
end
BURST.physical = function(pos, pal, k, o)
	-- a cross of light and sparks
	local dir = (o and o.dir)
	CombatFx.needles(pos, pal.glow, 8, { dir = dir, spread = if dir then 0.6 else 1, len = 1.4 * k, speed = 4.5 * k, width = 0.1, gravity = 1 })
end
BURST.ice, BURST.poison, BURST.shadow, BURST.arcane, BURST.none = BURST.frost, BURST.venom, BURST.void, BURST.mana, BURST.physical
CombatFx.BURST = BURST
-- (what is a solid thing, or bolts: the rest is its light alone, below)
local SOLID_BURST = { lightning = true, earth = true, mana = true, frost = true, ice = true, arcane = true }
-- (v-boost) each element's textured sprites over its Neon shapes: flames and embers, ice shards
-- and flakes, arcs, bubbles and drips, a vortex, rays, a swirl, dust, leaves, runes, rings
local TEXBURST: { [string]: (any, Vector3, any, number, any) -> () } = {}
TEXBURST.fire = function(S, pos, pal, k, o)
	S.burst("fire", pos, sn(3, 1), { speed = { 0.8, 2.6 }, offset = 0.3 * k, accel = Vector3.new(0, 5, 0), drag = 1.2, size = { { 0, 1.1 * k }, { 1, 2.4 * k } }, lifeRange = { 0.4, 0.6 }, alpha = { { 0, 0.95 }, { 0.7, 0.75 }, { 1, 0 } }, color = WHITE:Lerp(pal.core, 0.35), color1 = pal.core, frames = true, rot = "random", bright = bright(2.4) })
	S.burst("ember", pos, sn(10, 1), { speed = { 3, 8 * math.sqrt(k) }, down = 0.1, accel = Vector3.new(0, 3, 0), drag = 1.4, size = 0.3 * math.sqrt(k), sizeRange = { 0.6, 1.3 }, lifeRange = { 0.5, 1 }, alpha = { { 0, 1 }, { 0.7, 0.9 }, { 1, 0 } }, color = pal.glow, color1 = pal.core, bright = bright(3.2) })
	smokePuff(pos + Vector3.new(0, 0.6 * k, 0), Color3.fromRGB(58, 48, 46), sn(2, 1), { size = 1.8 * k })
end
TEXBURST.frost = function(S, pos, pal, k, o)
	S.burst("shard", pos, sn(6, 1), { speed = { 5, 9 * math.sqrt(k) }, dir = o.dir, spread = if o.dir then 0.7 else 1, drag = 3, accel = Vector3.new(0, -10, 0), size = 0.9 * math.sqrt(k), sizeRange = { 0.6, 1.2 }, aspect = 0.55, align = true, lifeRange = { 0.35, 0.6 }, alpha = { { 0, 1 }, { 0.75, 0.9 }, { 1, 0 } }, color = pal.glow, bright = bright(1.8) })
	S.burst("flake", pos, sn(8, 1), { speed = { 1, 3.5 }, drag = 1, accel = Vector3.new(0, -1.2, 0), size = 0.4 * math.sqrt(k), sizeRange = { 0.6, 1.3 }, lifeRange = { 0.7, 1.2 }, rot = "random", spin = { -200, 200 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2) })
end
TEXBURST.lightning = function(S, pos, pal, k, o)
	S.burst("arc", pos, sn(3, 1), { speed = { 0, 0.6 }, size = 1.9 * k, sizeRange = { 0.7, 1.2 }, lifeRange = { 0.08, 0.16 }, rot = "random", alpha = { { 0, 1 }, { 1, 0 } }, color = pal.core, bright = bright(2.6) })
	sparkSpray(pos, pal.glow, sn(8, 1), { speed = 14, len = 0.8, floor = o.floor, gravity = 18 })
	S.emit("spark", { at = pos, life = 0.14, size = { { 0, 1.7 * k }, { 1, 0.7 * k } }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2.4), rot = math.random() * 90 })
end
TEXBURST.venom = function(S, pos, pal, k, o)
	S.burst("bubble", pos, sn(6, 1), { speed = { 0.6, 2 }, offset = 0.4 * k, accel = Vector3.new(0, 1.5, 0), drag = 1, size = { { 0, 0.2 * k }, { 0.8, 0.6 * k }, { 1, 0.85 * k } }, sizeRange = { 0.6, 1.3 }, lifeRange = { 0.45, 0.8 }, alpha = { { 0, 0.9 }, { 0.85, 0.8 }, { 1, 0 } }, color = pal.glow, bright = bright(1.6) })
	S.burst("drip", pos, sn(7, 1), { speed = { 3, 6 }, down = 0.1, accel = Vector3.new(0, -26, 0), drag = 0.6, floor = o.floor, size = 0.45 * math.sqrt(k), aspect = 0.6, align = true, lifeRange = { 0.4, 0.7 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.core, bright = bright(1.6) })
end
TEXBURST.void = function(S, pos, pal, k, o)
	S.emit("vortex", { at = pos, life = 0.5, size = { { 0, 3.6 * k }, { 0.7, 2.2 * k }, { 1, 0.4 * k } }, alpha = { { 0, 0 }, { 0.15, 0.95 }, { 1, 0 } }, color = pal.core, color1 = pal.glow, bright = bright(1.6), rot = math.random() * 360, spin = -420 })
	S.burst("dot", pos, sn(10, 1), { speed = { 3, 5 }, offset = 2.2 * k, size = 0.22, lifeRange = { 0.3, 0.45 }, alpha = { { 0, 0 }, { 0.3, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2.6) })
end
TEXBURST.grave = function(S, pos, pal, k, o)
	S.burst("shard", pos, sn(5, 1), { speed = { 5, 9 }, down = 0.05, accel = Vector3.new(0, -26, 0), floor = o.floor, size = 0.55 * math.sqrt(k), sizeRange = { 0.6, 1.2 }, aspect = 0.4, rot = "random", spin = { -300, 300 }, lifeRange = { 0.5, 0.8 }, alpha = { { 0, 1 }, { 0.7, 1 }, { 1, 0 } }, color = BONE, bright = 1 })
	S.burst("dot", pos, sn(9, 1), { speed = { 1, 2.6 }, accel = Vector3.new(0, 3, 0), drag = 1, size = 0.26, lifeRange = { 0.6, 1 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2.4) })
end
TEXBURST.holy = function(S, pos, pal, k, o)
	S.emit("rays", { at = pos, life = 0.55, size = { { 0, 2 * k }, { 1, 5.5 * k } }, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(pal.glow, 0.4), bright = bright(2.8), rot = math.random() * 360, spin = 25 })
	S.burst("star", pos, sn(4, 1), { speed = { 1, 3 }, size = { { 0, 0.9 }, { 1, 0.2 } }, lifeRange = { 0.4, 0.7 }, rot = "random", spin = { 90, 240 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(3) })
end
TEXBURST.wind = function(S, pos, pal, k, o)
	S.emit("swirl", { at = pos, life = 0.45, size = { { 0, 1.5 * k }, { 1, 4.2 * k } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = pal.glow, bright = bright(2), rot = math.random() * 360, spin = 600 })
	sparkSpray(pos, pal.glow, sn(6, 1), { speed = 10, len = 1.2, gravity = 2, drag = 3.5 })
end
TEXBURST.earth = function(S, pos, pal, k, o)
	local floorY = o.floor or CombatFx.floorAt(pos)
	dustKick(Vector3.new(pos.X, floorY, pos.Z), sn(6, 1), 1.6 * k, Color3.fromRGB(160, 140, 116))
	S.burst("shard", pos, sn(4, 1), { speed = { 5, 9 }, down = 0.05, accel = Vector3.new(0, -30, 0), floor = floorY + 0.2, size = 0.7 * math.sqrt(k), sizeRange = { 0.6, 1.2 }, aspect = 0.7, rot = "random", spin = { -300, 300 }, lifeRange = { 0.5, 0.8 }, alpha = { { 0, 1 }, { 0.8, 1 }, { 1, 0 } }, color = pal.dark:Lerp(pal.core, 0.4), dark = true })
end
TEXBURST.water = function(S, pos, pal, k, o)
	S.burst("drip", pos, sn(10, 1), { speed = { 4, 8 }, down = 0.05, accel = Vector3.new(0, -30, 0), drag = 0.5, floor = o.floor, size = 0.5 * math.sqrt(k), aspect = 0.6, align = true, lifeRange = { 0.45, 0.75 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(1.8) })
	S.emit("ring_soft", { at = pos, life = 0.4, size = { { 0, 1.2 * k }, { 1, 4.5 * k } }, alpha = { { 0, 0.8 }, { 1, 0 } }, color = pal.glow, bright = bright(1.6), rot = math.random() * 360 })
end
TEXBURST.life = function(S, pos, pal, k, o)
	S.burst("leaf", pos, sn(8, 1), { speed = { 2, 5 }, drag = 1.6, accel = Vector3.new(0, -2.5, 0), size = 0.6 * math.sqrt(k), sizeRange = { 0.7, 1.2 }, lifeRange = { 0.8, 1.2 }, rot = "random", spin = { -260, 260 }, alpha = { { 0, 1 }, { 0.8, 1 }, { 1, 0 } }, color = pal.core, color1 = pal.glow, bright = bright(1.4) })
	S.burst("dot", pos, sn(6, 1), { speed = { 1, 2.5 }, accel = Vector3.new(0, 2, 0), size = 0.25, lifeRange = { 0.6, 1 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2.6) })
end
TEXBURST.mana = function(S, pos, pal, k, o)
	S.burst("plus", pos, sn(6, 1), { speed = { 1.5, 4 }, drag = 2, accel = Vector3.new(0, 1.5, 0), size = { { 0, 0.5 }, { 1, 0.15 } }, lifeRange = { 0.45, 0.8 }, rot = "random", spin = { -120, 120 }, alpha = { { 0, 1 }, { 1, 0 } }, color = pal.glow, bright = bright(2.6) })
end
TEXBURST.sound = function(S, pos, pal, k, o)
	for j = 0, 2 do
		S.emit("ring", { at = pos, delay = j * 0.07, life = 0.3, size = { { 0, 1 * k }, { 1, (3.4 + j * 1.6) * k } }, alpha = { { 0, 0.95 }, { 1, 0 } }, color = if j % 2 == 0 then pal.glow else pal.core, bright = bright(2.2) })
	end
end
TEXBURST.physical = function(S, pos, pal, k, o)
	S.emit("star", { at = pos, life = 0.22, size = { { 0, 2.4 * k }, { 1, 0.6 * k } }, alpha = { { 0, 1 }, { 1, 0 } }, color = WHITE:Lerp(pal.glow, 0.3), bright = bright(3), rot = math.random() * 90, spin = 180 })
end
TEXBURST.ice, TEXBURST.poison, TEXBURST.shadow, TEXBURST.arcane, TEXBURST.none = TEXBURST.frost, TEXBURST.venom, TEXBURST.void, TEXBURST.mana, TEXBURST.physical
CombatFx.TEXBURST = TEXBURST
-- an element's own burst at a point, in its colours (o: { floor, dir, color })
function CombatFx.elementBurst(pos: Vector3, element: string?, k: number?, o: any?)
	if share(pos) <= 0 then
		return
	end
	local el = if element and BURST[element] then element else "physical"
	local pal = PAL[el] or PAL.physical
	if o and typeof(o.color) == "Color3" then
		pal = { core = o.color, glow = (o.color :: Color3):Lerp(WHITE, 0.55), dark = (o.color :: Color3):Lerp(BLACK, 0.6) }
	end
	local S = SP()
	if not S or SOLID_BURST[el] then
		pcall(BURST[el], pos, pal, math.clamp(k or 1, 0.3, 4), o or {})
	end
	if S and TEXBURST[el] then
		pcall(TEXBURST[el], S, pos, pal, math.clamp(k or 1, 0.3, 4), o or {})
	end
end

-- ── marks left on the ground ───────────────────────────────────────────────────────
-- scorch (fire), an ice sheet (frost), burn lines (lightning), cracks (earth, a heavy blow), a
-- puddle (water, venom), a sigil (holy), a rift (void), grass and petals (life), a glyph (arcane),
-- rings (sound), cut lines (wind). They stay a moment and fade; only so many at once.
local decalsLive = 0
CombatFx.DECAL_CAP = 16 -- (v-boost) the PC tier's; any other PC 10, a phone or a low level 3
CombatFx.DECAL_CAP_BASE = 10
local function seams(at: Vector3, radius: number, count: number, dark: Color3, glow: Color3?, life: number, width: number?)
	for i = 1, count do
		local a = i / count * math.pi * 2 + math.random() * 0.7
		local len = radius * (0.55 + math.random() * 0.55)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = at + dir * len * 0.5
		local cf = CFrame.lookAt(mid, mid + dir)
		local w = (width or 0.22) * (0.7 + math.random() * 0.6)
		tweenPart(nil, { Size = Vector3.new(w, 0.06, len * 0.3), CFrame = cf, Color = dark, Material = Enum.Material.Slate, Transparency = 0.05 }, 0.12,
			{ Size = Vector3.new(w, 0.06, len) }, { style = Enum.EasingStyle.Quart, after = { life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
		if glow then
			tweenPart(nil, { Size = Vector3.new(w * 0.4, 0.08, len * 0.3), CFrame = cf + Vector3.new(0, 0.02, 0), Color = glow, Transparency = 0 }, 0.12,
				{ Size = Vector3.new(w * 0.4, 0.08, len * 0.95) }, { style = Enum.EasingStyle.Quart, after = { life * 0.7, { Transparency = 1 } } })
		end
	end
end
local function disc(at: Vector3, radius: number, color: Color3, material: Enum.Material, t0: number, life: number)
	local p = tweenPart(Enum.PartType.Cylinder, { Size = Vector3.new(0.05, radius * 0.4, radius * 0.4), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Material = material, Transparency = t0 }, 0.14,
		{ Size = Vector3.new(0.05, radius * 2, radius * 2) }, { style = Enum.EasingStyle.Quart, after = { life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	-- (scorched ground is dark, and may be a round; a pale one, water or ice or venom, is strokes)
	local F = sibling("FxFigure")
	if p and F and F.sheet(Vector3.new(0.05, radius * 2, radius * 2), t0, color) then
		local ok, undo = Watch.try("a round as light", F.unbox, p, quality().tier == "low")
		unboxed[p] = if ok then undo else nil
	end
end
local DECAL: { [string]: (Vector3, any, number, number) -> () } = {}
DECAL.fire = function(at, pal, r, life)
	disc(at, r, Color3.fromRGB(34, 22, 18), Enum.Material.Slate, 0.15, life)
	disc(at + Vector3.new(0, 0.02, 0), r * 0.55, pal.core, Enum.Material.Neon, 0.55, life * 0.5)
	seams(at + Vector3.new(0, 0.03, 0), r, lod(5), Color3.fromRGB(40, 24, 18), pal.glow, life * 0.8, 0.2)
	-- embers glowing in the scorch
	for _ = 1, lod(4) do
		local a, d = math.random() * math.pi * 2, math.random() * r * 0.8
		tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.25, CFrame = CFrame.new(at + Vector3.new(math.cos(a) * d, 0.1, math.sin(a) * d)), Color = Color3.fromRGB(255, 170, 70), Transparency = 0 }, life * 0.8, { Transparency = 1, Size = Vector3.one * 0.08 })
	end
end
DECAL.frost = function(at, pal, r, life)
	disc(at, r, pal.glow, Enum.Material.Ice, 0.3, life)
	for i = 1, lod(5) do
		local a = i / 5 * math.pi * 2 + math.random() * 0.8
		local p = at + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.55 + math.random() * 0.4)
		local h = 0.8 + math.random() * 1.4
		local lean = CFrame.Angles(math.cos(a) * 0.5, 0, -math.sin(a) * 0.5)
		tweenPart(nil, { Size = Vector3.new(0.3, 0.1, 0.3), CFrame = CFrame.new(p) * lean, Color = pal.glow, Material = Enum.Material.Ice, Transparency = 0.1 }, 0.1,
			{ Size = Vector3.new(0.32, h, 0.32), CFrame = CFrame.new(p) * lean * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, a, 0) }, { style = Enum.EasingStyle.Back, after = { life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
end
DECAL.lightning = function(at, pal, r, life)
	disc(at, r * 0.5, Color3.fromRGB(22, 22, 34), Enum.Material.Slate, 0.2, life * 0.7)
	seams(at + Vector3.new(0, 0.02, 0), r * 1.1, lod(6), Color3.fromRGB(24, 26, 40), pal.glow, life * 0.6, 0.14)
end
DECAL.earth = function(at, pal, r, life)
	seams(at, r * 1.1, lod(7), Color3.fromRGB(46, 38, 32), pal.core:Lerp(Color3.fromRGB(255, 170, 80), 0.5), life, 0.3)
	disc(at, r * 0.45, Color3.fromRGB(60, 50, 42), Enum.Material.Slate, 0.2, life)
	for _ = 1, lod(3) do
		local a, d = math.random() * math.pi * 2, r * (0.3 + math.random() * 0.5)
		local s = 0.5 + math.random() * 0.6
		tweenPart(nil, { Size = Vector3.new(s, s * 0.6, s), CFrame = CFrame.new(at + Vector3.new(math.cos(a) * d, -0.2, math.sin(a) * d)) * CFrame.Angles(math.random(), math.random() * 6, 0), Color = pal.dark, Material = Enum.Material.Slate, Transparency = 0 }, 0.12,
			{ CFrame = CFrame.new(at + Vector3.new(math.cos(a) * d, s * 0.25, math.sin(a) * d)) * CFrame.Angles(math.random(), math.random() * 6, 0.3) }, { style = Enum.EasingStyle.Back, after = { life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
end
DECAL.physical = function(at, pal, r, life)
	seams(at, r, lod(5), Color3.fromRGB(56, 52, 50), pal.glow, life * 0.8, 0.22)
end
DECAL.water = function(at, pal, r, life)
	disc(at, r, pal.core, Enum.Material.Glass, 0.45, life)
	for j = 0, 2 do
		CombatFx.shockRing(at + Vector3.new(0, 0.04, 0), pal.glow, r * (0.7 + j * 0.35), { dur = 0.7, delay = j * 0.18, width = 0.1, thick = 0.04, transparency = 0.3, segs = 14 })
	end
end
DECAL.venom = function(at, pal, r, life)
	disc(at, r, pal.dark:Lerp(pal.core, 0.5), Enum.Material.Glass, 0.35, life)
	for _ = 1, lod(4) do
		local a, d = math.random() * math.pi * 2, math.random() * r * 0.7
		local s = 0.3 + math.random() * 0.35
		tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 0.05, CFrame = CFrame.new(at + Vector3.new(math.cos(a) * d, 0.1, math.sin(a) * d)), Color = pal.core, Material = Enum.Material.Glass, Transparency = 0.2 }, 0.4 + math.random() * 0.6,
			{ Size = Vector3.one * s }, { after = { 0.06, { Transparency = 1, Size = Vector3.one * s * 1.4 } } })
	end
end
DECAL.holy = function(at, pal, r, life)
	CombatFx.shockRing(at + Vector3.new(0, 0.05, 0), pal.core, r, { r0 = r * 0.95, dur = life, width = 0.22, thick = 0.05, transparency = 0.05, segs = 18 })
	for i = 0, 3 do
		local a = i / 4 * math.pi
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		tweenPart(nil, { Size = Vector3.new(0.18, 0.06, 0.2), CFrame = CFrame.lookAt(at + Vector3.new(0, 0.05, 0), at + Vector3.new(0, 0.05, 0) + dir), Color = pal.glow, Transparency = 0 }, 0.18,
			{ Size = Vector3.new(0.18, 0.06, r * 1.8) }, { style = Enum.EasingStyle.Quart, after = { life, { Transparency = 1 } } })
	end
end
DECAL.void = function(at, pal, r, life)
	disc(at, r * 0.8, Color3.fromRGB(8, 2, 16), Enum.Material.SmoothPlastic, 0.05, life)
	CombatFx.shockRing(at + Vector3.new(0, 0.04, 0), pal.core, r * 0.85, { r0 = r * 0.8, dur = life, width = 0.2, thick = 0.05, segs = 16 })
	seams(at + Vector3.new(0, 0.03, 0), r, lod(4), Color3.fromRGB(10, 4, 20), pal.glow, life * 0.6, 0.12)
end
-- (earth turned over: a dark patch, a few seams with the light in them)
DECAL.grave = function(at, pal, r, life)
	disc(at, r * 0.75, Color3.fromRGB(20, 26, 26), Enum.Material.Ground, 0.12, life)
	seams(at + Vector3.new(0, 0.03, 0), r * 0.95, lod(5), Color3.fromRGB(14, 22, 22), pal.core, life * 0.7, 0.14)
end
DECAL.life = function(at, pal, r, life)
	local pink = Color3.fromRGB(255, 160, 200)
	for i = 1, lod(8) do
		local a, d = math.random() * math.pi * 2, math.random() * r
		local p = at + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local flower = i % 3 == 0
		local h = if flower then 0.25 else 0.6 + math.random() * 0.6
		tweenPart(if flower then Enum.PartType.Ball else nil, { Size = if flower then Vector3.one * 0.05 else Vector3.new(0.1, 0.05, 0.1), CFrame = CFrame.new(p) * CFrame.Angles(math.random() * 0.4, a, math.random() * 0.4), Color = if flower then pink else pal.core, Material = if flower then Enum.Material.Neon else Enum.Material.Grass, Transparency = 0 }, 0.25,
			{ Size = if flower then Vector3.one * 0.42 else Vector3.new(0.12, h, 0.12), CFrame = CFrame.new(p + Vector3.new(0, h * 0.5, 0)) * CFrame.Angles(math.random() * 0.4, a, math.random() * 0.4) }, { style = Enum.EasingStyle.Back, after = { life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In } })
	end
end
DECAL.mana = function(at, pal, r, life)
	CombatFx.glyph(at + Vector3.new(0, 0.05, 0), pal.core, r, life, { spin = 0.25 })
end
DECAL.sound = function(at, pal, r, life)
	for j = 0, 2 do
		CombatFx.shockRing(at + Vector3.new(0, 0.05, 0), pal.core, r * (0.5 + j * 0.3), { r0 = r * (0.45 + j * 0.3), dur = life * 0.6, width = 0.12, thick = 0.04, segs = 14, delay = j * 0.05 })
	end
end
DECAL.wind = function(at, pal, r, life)
	for i = 1, lod(4) do
		local a = i / 4 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local tan = Vector3.new(-dir.Z, 0, dir.X)
		local mid = at + dir * r * 0.6
		tweenPart(nil, { Size = Vector3.new(0.1, 0.05, 0.3), CFrame = CFrame.lookAt(mid, mid + tan + dir * 0.4), Color = pal.glow, Transparency = 0.1 }, 0.15,
			{ Size = Vector3.new(0.1, 0.05, r * 1.1) }, { style = Enum.EasingStyle.Quart, after = { life * 0.6, { Transparency = 1 } } })
	end
end
DECAL.ice, DECAL.poison, DECAL.shadow, DECAL.arcane, DECAL.none = DECAL.frost, DECAL.venom, DECAL.void, DECAL.mana, DECAL.physical
CombatFx.DECAL = DECAL
-- (v-boost) which pictures each mark lays under its Neon
local TEXDECAL: { [string]: any } = {
	fire = { scorch = Color3.fromRGB(40, 26, 20), crack = Color3.fromRGB(30, 20, 16), glow = Color3.fromRGB(255, 140, 50) },
	lightning = { scorch = Color3.fromRGB(26, 26, 36), crack = Color3.fromRGB(24, 26, 40), glow = true },
	earth = { scorch = Color3.fromRGB(70, 58, 46), crack = Color3.fromRGB(36, 30, 26), glow = Color3.fromRGB(255, 160, 80) },
	physical = { crack = Color3.fromRGB(44, 42, 40) },
	void = { scorch = Color3.fromRGB(12, 4, 22), crack = Color3.fromRGB(10, 4, 20), glow = true },
	grave = { scorch = Color3.fromRGB(18, 26, 26), crack = Color3.fromRGB(14, 22, 22), glow = Color3.fromRGB(62, 222, 176) },
	frost = { ring = "ring_soft" },
	water = { ring = "ring_soft" },
	venom = { scorch = Color3.fromRGB(40, 70, 30) },
	holy = { ring = "magic_circle" },
}
TEXDECAL.ice, TEXDECAL.poison, TEXDECAL.shadow, TEXDECAL.none = TEXDECAL.frost, TEXDECAL.venom, TEXDECAL.void, TEXDECAL.physical
CombatFx.TEXDECAL = TEXDECAL
local SOLID_DECAL = { frost = true, ice = true, water = true, venom = true, poison = true } -- (ice, a puddle)
-- a mark on the ground at `at` (its Y the floor) for an element, `radius` wide, for `life`
function CombatFx.decal(at: Vector3, element: string?, radius: number, life: number?): boolean
	local q = quality()
	if share(at) <= 0 or decalsLive >= (if q.low then 3 elseif q.tier == "high" then CombatFx.DECAL_CAP else CombatFx.DECAL_CAP_BASE) or room() < 0.25 then
		return false
	end
	local el = if element and DECAL[element] then element else "physical"
	local l = math.clamp(life or 1.6, 0.4, 4)
	decalsLive += 1
	later(l + 0.4, function()
		decalsLive -= 1
	end)
	local S = SP()
	local look = TEXDECAL[el]
	if not S or not look or SOLID_DECAL[el] then
		pcall(DECAL[el], at + Vector3.new(0, 0.06, 0), PAL[el] or PAL.physical, math.max(0.6, radius), l)
	end
	-- (v-boost) the mark as a picture under the Neon: a scorch (lit by the world), cracks, and
	-- the element's glow running in them for a moment
	if S and look then
		local r = math.max(0.6, radius)
		local pal = PAL[el] or PAL.physical
		local spot = at + Vector3.new(0, 0.05, 0)
		if look.scorch then
			S.plane("scorch", { at = spot, normal = Vector3.yAxis, life = l + 0.3, lift = 0.01, rot = math.random() * 360, dark = true,
				size = { { 0, r * 1.3 }, { 0.08, r * 2.5 }, { 1, r * 2.7 } }, alpha = { { 0, 0 }, { 0.06, 0.9 }, { 0.7, 0.8 }, { 1, 0 } }, color = look.scorch })
		end
		if look.crack then
			local rot = math.random() * 360
			S.plane("crack", { at = spot, normal = Vector3.yAxis, life = l + 0.3, lift = 0.02, rot = rot, dark = true,
				size = { { 0, r * 1.4 }, { 0.06, r * 2.6 }, { 1, r * 2.6 } }, alpha = { { 0, 0 }, { 0.05, 1 }, { 0.75, 0.9 }, { 1, 0 } }, color = look.crack })
			if look.glow then
				S.plane("crack", { at = spot, normal = Vector3.yAxis, life = l * 0.7, lift = 0.03, rot = rot,
					size = { { 0, r * 1.4 }, { 0.08, r * 2.6 }, { 1, r * 2.6 } }, alpha = { { 0, 0 }, { 0.06, 0.95 }, { 1, 0 } }, color = if look.glow == true then pal.glow else look.glow, bright = bright(2.6) })
			end
		end
		if look.ring then
			S.plane(look.ring, { at = spot, normal = Vector3.yAxis, life = l, lift = 0.03, rot = math.random() * 360, spin = 12,
				size = { { 0, r * 0.8 }, { 0.12, r * 2.1 }, { 1, r * 2.2 } }, alpha = { { 0, 0 }, { 0.1, 0.85 }, { 0.75, 0.7 }, { 1, 0 } }, color = pal.core, bright = bright(1.8) })
		end
	end
	return true
end

-- ── the screen and time ────────────────────────────────────────────────────────────
local flashGui: any = nil
-- the whole screen flashes a colour for a blink (yours: an ultimate, an execute). Honours "Screen
-- shake and flashes" and Reduced motion.
function CombatFx.screenFlash(color: Color3, strength: number?, dur: number?)
	local q = quality()
	if not q.effects or q.reduced then
		return
	end
	local ok = pcall(function()
		if not flashGui or not flashGui.gui.Parent then
			local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			local gui = Instance.new("ScreenGui")
			gui.Name = "CombatFxFlash"
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			gui.IgnoreGuiInset = true
			gui.ResetOnSpawn = false
			gui.DisplayOrder = 38
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.Size = UDim2.fromScale(1, 1)
			f.BackgroundTransparency = 1
			f.Parent = gui
			gui.Parent = pg
			flashGui = { gui = gui, frame = f, gen = 0 }
		end
	end)
	if not ok or not flashGui then
		return
	end
	flashGui.gen += 1
	local gen = flashGui.gen
	local s = math.clamp(strength or 0.5, 0, 0.85)
	local f = flashGui.frame
	f.BackgroundColor3 = color
	f.BackgroundTransparency = 1 - s
	animate(dur or 0.22, function(k)
		if flashGui.gen == gen then
			f.BackgroundTransparency = 1 - s * (1 - k) * (1 - k)
		end
	end, function()
		if flashGui.gen == gen then
			f.BackgroundTransparency = 1
		end
	end)
end
-- THE SLOW-MO BEAT: for a moment everything this client draws runs at `scale` speed: the
-- particles already out, every pooled animation, your character's moves and what you hit; the
-- picture's contrast lifts. Honours the settings (and Reduced motion: none of it).
local slow: any = { gen = 0, emitters = {} }
function CombatFx.slowmo(seconds: number, scale: number?): boolean
	local q = quality()
	if not q.effects or q.reduced or worldStageUp() then
		return false
	end
	local s = math.clamp(scale or 0.3, 0.05, 1)
	local d = math.clamp(seconds, 0.05, 0.6)
	slow.gen += 1
	local gen = slow.gen
	CombatFx.timeScale = s
	pcall(function()
		local r = rootFolder()
		if r then
			for _, e in r:GetDescendants() do
				if e:IsA("ParticleEmitter") and slow.emitters[e] == nil then
					slow.emitters[e] = e.TimeScale
					e.TimeScale = e.TimeScale * s
				end
			end
		end
	end)
	local g = gradeFx()
	if g then
		g.Contrast, g.Saturation = 0.18, 0.25
	end
	CombatFx.hitstop(math.min(0.2, d * 0.7))
	later(d, function()
		if slow.gen ~= gen then
			return
		end
		CombatFx.timeScale = 1
		for e, ts in slow.emitters do
			pcall(function()
				e.TimeScale = ts
			end)
		end
		table.clear(slow.emitters)
		local g2 = gradeFx()
		if g2 then
			g2.Contrast, g2.Saturation = 0, 0
		end
	end)
	return true
end
-- the hit-stop a blow earns by its weight (0 light .. 3 a finisher), a crit holding longer
function CombatFx.hitstopFor(weight: number, crit: boolean?): number
	return math.clamp(0.022 + math.clamp(weight, 0, 3) * 0.028 + (if crit then 0.03 else 0), 0.02, 0.14)
end
-- an S-rank move or an ultimate: the screen flashes its colour, the camera punches in, time
-- slows for a beat, and the world answers with a pillar of light and a ring across the floor.
-- o: { mine, ult, floor, tier }
function CombatFx.cinematic(pos: Vector3, color: Color3, o: any?)
	o = o or {}
	local floorY = (o :: any).floor or CombatFx.floorAt(pos, 2.8)
	local feet = Vector3.new(pos.X, floorY + 0.12, pos.Z)
	if share(pos) > 0 then
		-- (what it looks like is the move's own: client/FxMoves. Here the
		-- world round it answers: light on the floor, dust jumping off it, one wide ring)
		local ult = (o :: any).ult == true
		CombatFx.light(pos + Vector3.new(0, 4, 0), color, 9, 18, if ult then 50 else 38, 0.5)
		if not ringPlane(feet, WHITE:Lerp(color, 0.45), 3, if ult then 26 else 17, 0.5, Vector3.yAxis, { bright = 1.5, tex = "shockring" }) then
			CombatFx.shockRing(feet, color, if ult then 22 else 15, { dur = 0.5, width = 0.6, thick = 0.1 })
		end
		dustKick(feet, sn(if ult then 10 else 6, 1), 2.4)
		if hiTier() then
			CombatFx.spotBurst(pos, color, if ult then 9 else 6, 40, 0.6)
			CombatFx.distortion(pos + Vector3.new(0, 1, 0), 6, 0.4)
		end
	end
	-- (v-boost) the picture answers (the PC tier): punch, the sun's rays, exposure, a focus on it
	local P = POST()
	if P then
		if (o :: any).mine then
			P.ultimate(pos, color, { ult = (o :: any).ult })
		elseif share(pos) > 0 then
			P.kick("heavy", color)
		end
	end
	if (o :: any).mine then
		CombatFx.screenFlash(WHITE:Lerp(color, 0.75), if (o :: any).ult then 0.12 else 0.08, 0.16) -- (a breath of its colour: never a white screen)
		CombatFx.punch(if (o :: any).ult then 7 else 5)
		CombatFx.shake(if (o :: any).ult then 0.9 else 0.6)
		CombatFx.slowmo(if (o :: any).ult then 0.3 else 0.2, 0.25)
	else
		CombatFx.shakeAt(pos, 0.5, 120)
	end
end

-- ── a model struck: a pale flash over it, its own shape and colors still in it (a Highlight, a few at once) ──────────────────────
local flashing = 0
-- (thin: how much of the body still shows through it, 0 to 1)
function CombatFx.flashModel(model: Instance?, color: Color3?, dur: number?, thin: number?): boolean
	if not model or flashing >= 10 then
		return false
	end
	local ok = pcall(function()
		-- (struck again before the last flash is gone: that one goes on. Fresh ones one after another kept
		-- whoever was hit fast enough white for as long as it lived)
		if model:FindFirstChild("FxHitFlash") then
			return
		end
		local h = Instance.new("Highlight")
		h.Name = "FxHitFlash"
		h.FillColor = color or WHITE
		h.OutlineColor = (color or WHITE):Lerp(WHITE, 0.4)
		local seen = math.max(thin or 0.66, 0.5)
		h.FillTransparency = seen
		h.OutlineTransparency = 0.3
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		flashing += 1
		local d = dur or 0.14
		animate(d, function(k)
			h.FillTransparency = seen + (1 - seen) * k * k
			h.OutlineTransparency = 0.3 + 0.7 * k
		end, function()
			h:Destroy()
			flashing = math.max(0, flashing - 1)
		end)
		Debris:AddItem(h, d + 0.5)
	end)
	return ok
end

-- ── what a blow sounds like: layered by its weight and element (client/WorldSfx's own
-- library of Roblox and PSE sounds) ──
-- o: { element, weight (0..3), crit, family (a weapon family), taken (a blow on you), delay }
function CombatFx.hitSound(pos: Vector3, o: any?): number
	-- (what a blow is heard as: client/HitSfx)
	local H = sibling("HitSfx")
	return if H then H.blow(pos, o) else 0
end

-- ── where the last blows landed, and in what (the damage numbers wear the element) ──────────
local recent: { any } = {}
function CombatFx.noteHit(pos: Vector3, element: string?)
	if type(element) ~= "string" or element == "none" or element == "physical" then
		return
	end
	table.insert(recent, { at = pos, el = element, t = os.clock() })
	if #recent > 24 then
		table.remove(recent, 1)
	end
end
function CombatFx.elementNear(pos: Vector3, within: number?): string?
	local now = os.clock()
	local best, bd = nil, within or 9
	for i = #recent, 1, -1 do
		local r = recent[i]
		if now - r.t > 0.8 then
			break
		end
		local d = (r.at - pos).Magnitude
		if d < bd then
			best, bd = r.el, d
		end
	end
	return best
end

-- ── the combo's juice: every tenth hit in a row bursts gold round you, a word over the blow ─────
local combo = { n = 0, t = -10 }
function CombatFx.comboHit(hits: number?, at: Vector3?): number
	local now = os.clock()
	if now - combo.t > 2.2 then
		combo.n = 0
	end
	combo.t = now
	local before = combo.n
	combo.n += math.max(1, tonumber(hits) or 1)
	local gold = Color3.fromRGB(255, 214, 110)
	if at and combo.n >= 5 then
		-- (a long chain glows hotter with each blow)
		local heat = math.clamp((combo.n - 5) / 30, 0, 1)
		CombatFx.needles(at, gold:Lerp(Color3.fromRGB(255, 120, 60), heat), 3 + math.floor(heat * 4), { len = 0.9, speed = 3, width = 0.08, dur = 0.18 })
	end
	if math.floor(combo.n / 10) > math.floor(before / 10) then
		local who = nil
		pcall(function()
			who = (Players.LocalPlayer.Character :: any).HumanoidRootPart.Position
		end)
		local center = who or at
		if center then
			local feet = center - Vector3.new(0, 2.8, 0)
			CombatFx.shockRing(feet, gold, 9 + math.min(combo.n, 50) * 0.12, { dur = 0.45, width = 0.5 })
			CombatFx.coreFlash(center + Vector3.new(0, 1, 0), gold, 1.2, 0.2)
			puff("motes", feet + Vector3.new(0, 0.5, 0), 14, gold, 1.3)
			local P = POST()
			if P then
				P.kick("crit", gold)
			end
			local CW = sibling("CombatWorld")
			if CW and CW.word and at then
				pcall(CW.word, at + Vector3.new(0, 3, 0), string.format("%d HITS!", math.floor(combo.n / 10) * 10), gold)
			end
			CombatFx.punch(1.5)
		end
	end
	return combo.n
end

-- ══ WEAPON BUFF PROCS: { fx = "proc", kind, element?, at | from/to, rank 1..6, player? } ══════
-- burst (a nova round a point), chain (an arc from one point to another), slash (an extra
-- crescent), gone (an Assassin was here), ground (a Mage's charged ground: { radius, hold }), mark (a sigil on a target that pops), heal (a pulse on the wielder), shield (a
-- barrier flash), execute (a heavy finisher flash), echo (an afterimage repeats the blow)
CombatFx.PROC_KINDS = { "burst", "chain", "slash", "mark", "heal", "shield", "execute", "echo", "ground", "gone" }
local PROC: { [string]: (any) -> () } = {}
CombatFx.PROC = PROC
PROC.burst = function(P)
	local k = P.k
	CombatFx.coreFlash(P.at, P.pal.core, 1.2 * k, 0.22)
	CombatFx.shockRing(P.feet, P.pal.core, 5 * k, { dur = 0.4, width = 0.45 })
	CombatFx.shockRing(P.at, P.pal.glow, 3.2 * k, { dur = 0.26, width = 0.22, normal = P.face, delay = 0.03 })
	CombatFx.elementBurst(P.at, P.el, k, { floor = P.feet.Y, dir = P.face })
	CombatFx.needles(P.at, P.pal.glow, 8, { len = 1.4 * k, speed = 5 * k })
	CombatFx.light(P.at, P.pal.core, 6, 8 * k, 16 * k, 0.35)
	CombatFx.hitSound(P.at, { element = P.el, weight = 1.5 })
end
PROC.chain = function(P)
	local a, b = P.from + Vector3.new(0, 0.5, 0), P.to
	local w = 0.14 + 0.03 * P.rank
	if P.el == "lightning" or P.el == "physical" or P.el == "mana" or P.el == "sound" then
		CombatFx.bolt(a, b, { color = P.pal.core, width = w, life = 0.3, jitter = 0.14 })
		later(0.05, function()
			CombatFx.bolt(a, b, { color = P.pal.glow, width = w * 0.6, life = 0.2, jitter = 0.2 })
		end)
	else
		-- (any other element: a lash of its colour, smoother, and its burst where it lands)
		CombatFx.bolt(a, b, { color = P.pal.core, width = w * 1.2, life = 0.34, jitter = 0.06 })
		CombatFx.streak(a, b, P.pal.glow, w * 1.6, 0.3)
	end
	-- (a fork off the middle)
	local mid = a:Lerp(b, 0.5)
	local side = (b - a):Cross(UP)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	CombatFx.bolt(mid, mid + side * (1.5 + math.random() * 2) + Vector3.new(0, -1, 0), { color = P.pal.glow, width = w * 0.5, life = 0.2, jitter = 0.25 })
	CombatFx.coreFlash(a, P.pal.glow, 0.5 * P.k, 0.14)
	CombatFx.coreFlash(b, P.pal.core, 0.8 * P.k, 0.18)
	CombatFx.elementBurst(b, P.el, 0.7 * P.k, { dir = (b - a) })
	CombatFx.hitSound(b, { element = if P.el == "physical" then "lightning" else P.el, weight = 1 })
end
PROC.slash = function(P)
	local way = P.to - P.from
	way = Vector3.new(way.X, 0, way.Z)
	way = if way.Magnitude > 0.1 then way.Unit else Vector3.new(0, 0, -1)
	local tilt = math.rad(math.random(-50, 50))
	local cf = CFrame.lookAt(P.at - way * 2.5, P.at) * CFrame.Angles(0, 0, tilt)
	CombatFx.slashArc(cf, { radius = 3.2 + P.rank * 0.35, span = 170, width = 1 + P.rank * 0.15, color = P.pal.core, core = WHITE, dur = 0.3, sweep = 0.05 })
	later(0.04, function()
		CombatFx.slashArc(cf * CFrame.Angles(0, 0, math.rad(if tilt > 0 then -20 else 20)) * CFrame.new(0, 0, 0.5), { radius = 2.6 + P.rank * 0.3, span = 150, width = 0.5, color = P.pal.glow, core = WHITE, dur = 0.24, sweep = 0.05 })
	end)
	CombatFx.needles(P.at, P.pal.glow, 6, { dir = way, spread = 0.5, len = 1.2, speed = 4 })
	CombatFx.coreFlash(P.at, P.pal.core, 0.7 * P.k, 0.15)
	CombatFx.hitSound(P.at, { element = P.el, weight = 1, family = "sword" })
end
PROC.mark = function(P)
	-- the sigil hangs over it, tightening, then pops
	local over = P.at + Vector3.new(0, 2.6, 0)
	local hold = math.clamp(tonumber(P.d.delay) or 0.9, 0.3, 3)
	CombatFx.glyph(over, P.pal.core, 1.6 + P.rank * 0.12, hold, { normal = UP, spin = 0.6 })
	CombatFx.glyph(P.feet, P.pal.glow, 2.4 + P.rank * 0.15, hold, { spin = -0.3 })
	later(hold, function()
		CombatFx.coreFlash(P.at, P.pal.glow, 1.3 * P.k, 0.22)
		CombatFx.shockRing(P.at, P.pal.core, 4 * P.k, { dur = 0.3, width = 0.4, normal = P.face })
		CombatFx.shockRing(P.feet, P.pal.core, 5 * P.k, { dur = 0.4, width = 0.4 })
		CombatFx.elementBurst(P.at, P.el, P.k, { floor = P.feet.Y, dir = P.face })
		CombatFx.decal(P.feet, P.el, 2 + P.rank * 0.3, 1.2)
		CombatFx.hitSound(P.at, { element = P.el, weight = 2 })
		if P.mine then
			CombatFx.punch(2)
		end
	end)
end
-- (a circle written into the ground, and what is in it keeps rising until it is spent)
PROC.ground = function(P)
	local r, hold = math.clamp(tonumber(P.d.radius) or 10, 4, 24), math.clamp(tonumber(P.d.hold) or 3, 0.5, 10)
	CombatFx.glyph(P.feet, P.pal.core, r, hold, { spin = 0.12 })
	CombatFx.shockRing(P.feet, P.pal.glow, r, { dur = 0.5, width = 0.5 })
	if share(P.at) >= 0.5 then
		CombatFx.glyph(P.feet + Vector3.new(0, 0.03, 0), P.pal.glow, r * 0.6, hold, { spin = -0.2 })
	end
	puff("motes", P.feet + Vector3.new(0, 0.6, 0), 8 + P.rank, P.pal.glow, 1.4)
	for i = 1, math.floor(hold) do
		later(i - 0.5, function()
			-- (each second's bite: a low ring running out, and a little of the element where it runs)
			local a = math.random() * math.pi * 2
			CombatFx.shockRing(P.feet, P.pal.core, r * 0.92, { r0 = r * 0.25, dur = 0.55, width = 0.3 })
			CombatFx.elementBurst(P.feet + Vector3.new(math.cos(a), 0.05, math.sin(a)) * r * 0.55, P.el, 0.55 * P.k, { floor = P.feet.Y, dir = UP })
			puff("motes", P.feet + Vector3.new(-math.cos(a) * r * 0.5, 0.5, -math.sin(a) * r * 0.5), 5, P.pal.glow, 1.2)
		end)
	end
	CombatFx.hitSound(P.at, { element = P.el, weight = 1.5 })
end
-- (nobody there: the dark closes on the place they stood, and a shape of them stays a moment too long)
PROC.gone = function(P)
	local dark = P.pal.core:Lerp(BLACK, 0.55)
	CombatFx.afterimage(P.model, dark, 0.7, P.selfAt or P.at)
	CombatFx.shockRing(P.feet, P.pal.core, 1.2, { r0 = 6, dur = 0.3, width = 0.35 })
	CombatFx.shockRing(P.at, dark, 0.8, { r0 = 4.5, dur = 0.24, width = 0.25, normal = P.face })
	CombatFx.smokePuff(P.at, Color3.fromRGB(34, 30, 46), 7, { size = 2.4, life = 0.8, rise = 2 })
	puff("motes", P.at, 8, P.pal.glow, 1)
	CombatFx.needles(P.at, P.pal.core, 6, { len = 1.6, speed = 7 })
end
PROC.heal = function(P)
	local green = Color3.fromRGB(110, 240, 150)
	local c = if P.el == "physical" or P.el == "life" or P.el == "holy" then (if P.el == "holy" then P.pal.core else green) else P.pal.core:Lerp(green, 0.5)
	local center = P.selfAt or P.at
	local feet = Vector3.new(center.X, (P.selfFeet or P.feet).Y, center.Z)
	CombatFx.shockRing(feet, c, 4.5 + P.rank * 0.4, { dur = 0.5, width = 0.35 })
	CombatFx.shockRing(feet, WHITE:Lerp(c, 0.4), 2.5, { r0 = 4.5, dur = 0.45, width = 0.25, delay = 0.08 })
	tweenPart(Enum.PartType.Cylinder, { Size = Vector3.new(8, 2.6, 2.6), CFrame = CFrame.new(feet + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = c, Transparency = 0.7 }, 0.12,
		{ Size = Vector3.new(9, 3.6, 3.6) }, { after = { 0.45, { Size = Vector3.new(10, 0.3, 0.3), Transparency = 1 } } })
	puff("plus", center, 6 + P.rank, c, 1)
	puff("motes", feet + Vector3.new(0, 0.5, 0), 10 + P.rank * 2, c, 1.2)
	CombatFx.flashModel(P.model, c, 0.3)
	CombatFx.light(center, c, 3, 8, 14, 0.6)
	local W = sibling("WorldSfx")
	if W and W.play then
		pcall(W.play, "heal.sparkle", center, { volume = 0.6 })
	end
end
PROC.shield = function(P)
	local c = if P.el == "physical" then Color3.fromRGB(150, 205, 255) else P.pal.core
	local center = P.selfAt or P.at
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 3, CFrame = CFrame.new(center), Color = c, Material = Enum.Material.ForceField, Transparency = 0 }, 0.14,
		{ Size = Vector3.one * (6.5 + P.rank * 0.3) }, { style = Enum.EasingStyle.Back, after = { 0.4, { Transparency = 1, Size = Vector3.one * (7.5 + P.rank * 0.3) } } })
	tweenPart(Enum.PartType.Ball, { Size = Vector3.one * 2.5, CFrame = CFrame.new(center), Color = WHITE:Lerp(c, 0.5), Transparency = 0.55 }, 0.2, { Size = Vector3.one * 6.8, Transparency = 1 })
	CombatFx.shockRing(center, c, 4, { dur = 0.3, width = 0.3, normal = P.face })
	emitAt("hex", center, 1, c, 1.6)
	CombatFx.flashModel(P.model, c, 0.25)
	CombatFx.light(center, c, 4, 6, 12, 0.35)
	local W = sibling("WorldSfx")
	if W and W.play then
		pcall(W.play, "weapon.shield.hit", center, { volume = 0.6, pitch = 1.2 })
	end
end
PROC.execute = function(P)
	local k = P.k
	-- a cut of light right through it, white on black, rings and shards
	emitAt("backing", P.at, 1, BLACK, 2.5 * k)
	local tilt = math.rad(math.random(-35, 35))
	local cut = CFrame.new(P.at) * CFrame.lookAt(Vector3.zero, P.face) * CFrame.Angles(0, 0, tilt)
	tweenPart(nil, { Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cut, Color = WHITE, Transparency = 0 }, 0.06,
		{ Size = Vector3.new(0.5 * k, 12 * k, 0.5) }, { style = Enum.EasingStyle.Quart, after = { 0.3, { Size = Vector3.new(0.02, 14 * k, 0.1), Transparency = 1 } } })
	tweenPart(nil, { Size = Vector3.new(0.2, 0.2, 0.2), CFrame = cut, Color = P.pal.core, Transparency = 0.2 }, 0.06,
		{ Size = Vector3.new(1.4 * k, 11 * k, 0.4) }, { style = Enum.EasingStyle.Quart, after = { 0.36, { Size = Vector3.new(0.05, 13 * k, 0.1), Transparency = 1 } } })
	CombatFx.coreFlash(P.at, P.pal.core, 2 * k, 0.3)
	CombatFx.shockRing(P.at, WHITE, 6 * k, { dur = 0.3, width = 0.5, normal = P.face })
	CombatFx.shockRing(P.feet, P.pal.core, 8 * k, { dur = 0.5, width = 0.7, delay = 0.04 })
	CombatFx.needles(P.at, P.pal.glow, 14, { len = 2.2 * k, speed = 7 * k, width = 0.14 })
	CombatFx.shards(P.at, 8, P.pal.glow, 4 * k)
	CombatFx.elementBurst(P.at, P.el, 1.3 * k, { floor = P.feet.Y, dir = P.face })
	CombatFx.decal(P.feet, P.el, 3 * k, 2)
	CombatFx.light(P.at, P.pal.core, 12, 14, 30, 0.45)
	CombatFx.flashModel(P.target, WHITE, 0.25)
	CombatFx.hitSound(P.at, { element = P.el, weight = 3, crit = true })
	if P.mine then
		CombatFx.impactFrame("black")
		CombatFx.hitstop(0.12)
		CombatFx.shake(0.7)
		CombatFx.punch(5)
	end
end
PROC.echo = function(P)
	-- a ghost of the wielder repeats the blow a beat later, and again, fainter
	local c = P.pal.core:Lerp(WHITE, 0.3)
	CombatFx.afterimage(P.model, c, 0.45, P.selfAt)
	local way = P.to - P.from
	way = Vector3.new(way.X, 0, way.Z)
	way = if way.Magnitude > 0.1 then way.Unit else Vector3.new(0, 0, -1)
	for j = 1, 2 do
		later(0.1 * j, function()
			local cf = CFrame.lookAt(P.at - way * 2.5, P.at) * CFrame.Angles(0, 0, math.rad(if j == 1 then 35 else -35))
			CombatFx.slashArc(cf, { radius = 3 + P.rank * 0.2, span = 160, width = 0.9 - j * 0.2, color = c, core = WHITE, dur = 0.26, sweep = 0.05 })
			CombatFx.impact(P.at, { element = P.el, color = P.pal.core, weight = 0.8 - j * 0.2, dir = way, noFlourish = j > 1, scale = 0.9 })
			CombatFx.flashModel(P.target, WHITE, 0.1)
		end)
	end
	CombatFx.hitSound(P.at, { element = P.el, weight = 1, delay = 0.1 })
end
-- draw one (true if it was a proc it knows and it drew without an error)
function CombatFx.proc(d: any): boolean
	if type(d) ~= "table" then
		return false
	end
	local f = PROC[d.kind]
	if not f then
		return false
	end
	local el = if type(d.element) == "string" and PAL[d.element] and BURST[d.element] then d.element else "physical"
	local rank = math.clamp(math.floor(tonumber(d.rank) or 1), 1, 6)
	local at, from, to = v3t(d.at), v3t(d.from), v3t(d.to)
	-- (the wielder, if it's someone this client can see)
	local model, selfAt = nil, nil
	pcall(function()
		if type(d.player) == "number" then
			local who = Players:GetPlayerByUserId(d.player)
			model = who and who.Character
			local hrp = model and model:FindFirstChild("HumanoidRootPart")
			selfAt = hrp and hrp.Position
		end
	end)
	at = at or to or selfAt or from
	if not at then
		return false
	end
	from = from or selfAt or at
	to = to or at
	local floorY = if type(d.floor) == "number" then d.floor else CombatFx.floorAt(at)
	local face = to - from
	face = Vector3.new(face.X, 0, face.Z)
	local P = {
		d = d, kind = d.kind, el = el, pal = PAL[el], rank = rank, k = 0.75 + rank * 0.13,
		at = at, from = from, to = to, feet = Vector3.new(at.X, floorY + 0.12, at.Z),
		face = if face.Magnitude > 0.1 then face.Unit else Vector3.new(0, 0, -1),
		mine = d.player ~= nil and d.player == ctx.me, model = model, selfAt = selfAt,
		selfFeet = if selfAt then selfAt - Vector3.new(0, 2.8, 0) else nil,
		target = nearestModel(to, nil, 8),
	}
	if share(at) <= 0 then
		return true -- (too far off to draw: nothing to do, and nothing wrong)
	end
	local ok, err = pcall(f, P)
	if not ok then
		warn("[CombatFx] proc " .. tostring(d.kind) .. ": " .. tostring(err))
	end
	return ok
end
-- (procs come through client/HunterLive's own fx dispatch, not CombatFx.combat: once only)

-- ── after a fight: everything this client drew is put back ──────────────────────────────
function CombatFx.cleanup()
	-- every animation runs to its end now (their parts go back to the pool)
	local list = table.clone(jobs)
	table.clear(jobs)
	for _, j in list do
		pcall(j.f, 1, 0)
		if j.done then
			pcall(j.done)
		end
	end
	-- time, the picture and the camera as they were
	slow.gen += 1
	CombatFx.timeScale = 1
	for e, ts in slow.emitters do
		pcall(function()
			e.TimeScale = ts
		end)
	end
	table.clear(slow.emitters)
	pcall(function()
		local g = gradeFx()
		if g then
			g.Brightness, g.Contrast, g.Saturation, g.TintColor = 0, 0, 0, WHITE
		end
	end)
	if flashGui then
		flashGui.gen += 1
		pcall(function()
			flashGui.frame.BackgroundTransparency = 1
		end)
	end
	cam.trauma, cam.punch, cam.punchShown = 0, 0, 0
	-- every pooled part back now (a clock still running for one finds it handed back, and lets be)
	local out = {}
	for p in lent do
		table.insert(out, p)
	end
	for _, p in out do
		givePart(p, genOf[p] or -1)
	end
	table.clear(recent)
	combo.n = 0
	-- (v-boost) the textured sprites and planes back in their pool, the spot lights out, the
	-- picture's post-processing as it was
	local S = sibling("FxSprites")
	if S and S.cleanup then
		pcall(S.cleanup)
	end
	for _, list in { spots, lights } do
		for _, l in list do
			l.gen += 1
			l.ends = 0
			pcall(function()
				l.light.Brightness = 0
			end)
		end
	end
	local P = sibling("PostFx")
	if P and P.cleanup then
		pcall(P.cleanup)
	end
end

-- (tests, and the contact sheets)
-- (vfx layers) the pooled pieces out right now: parts, busy beam rigs, sprites and planes
-- (client/FxPieces spends its budget by them)
function CombatFx.piecesOut(): number
	local busy = 0
	for _, list in rigs do
		for _, r in list do
			if r.busy then
				busy += 1
			end
		end
	end
	local S = sibling("FxSprites")
	local sc = if S and S.counts then S.counts() else nil
	return partsOut + busy + (if sc then (sc.sprites or 0) + (sc.planes or 0) else 0)
end
function CombatFx.counts(): any
	local busy = 0
	for _, list in rigs do
		for _, r in list do
			if r.busy then
				busy += 1
			end
		end
	end
	local S = sibling("FxSprites")
	local sc = if S and S.counts then S.counts() else { sprites = 0, planes = 0 }
	local spotsOn = 0
	for _, l in spots do
		if l.ends > os.clock() then
			spotsOn += 1
		end
	end
	local lightsOn = 0
	for _, l in lights do
		if l.ends and l.ends > os.clock() then
			lightsOn += 1
		end
	end
	return { banks = bankCount, lights = #lights, lightsOn = lightsOn, spots = #spots, spotsOn = spotsOn, parts = partsOut, forms = formsOut, pooledParts = #partPool, rigsBusy = busy, jobs = #jobs, sprites = sc.sprites, planes = sc.planes, tier = quality().tier, carriers = (function()
		local c = 0
		for _ in carried do
			c += 1
		end
		return c
	end)() }
end

local _ = TweenService
return CombatFx
