--[[
	SKILL VFX (BitLeveling): one effect per live-city ability (Hunter/Abilities.luau), drawn on
	every client when the server says an ability was used (server/HunterLive: fx "ability", and
	"abilityTick" for constructs and storms).

		SkillFx.init({ root = folder, me = userId, shake = fn(at, amount, radius),
		               sound = fn(id, at, volume, pitch), characterOf = fn(userId) -> Model? })
		SkillFx.play(msg)       -- msg: the server's { ability, element, at, dir, to, targets, ... }
		SkillFx.tick(msg)       -- a construct moving or striking, a storm's bolts
		SkillFx.cast(msg)       -- a cast gathering at the caster's feet (fx "abilityCast")
		SkillFx.has(id)         -- is there an effect for that ability
		SkillFx.SHAPES[shape]   -- the composable shapes every data-only move is drawn with:
		                           projectile, volley, wave, lance, spikes, nova, shockwave, cone,
		                           slash, strike, meteor, pillar, smite, implode, eruption, rain,
		                           field, storm, wall, orbit, chain, dash, leap, blink, dome, ward,
		                           aura, haste, motes, renew, cleanse, taunt, curse, construct
		SkillFx.LANG[element]   -- each element's language: particle texture, solid material,
		                           flourish (embers, mist, arcs, streaks, rocks, droplets, rays,
		                           an inward pull, bubbles, leaves, runes, ripples, sparks)
		SkillFx.palette(el)     -- { core, glow, dark } Color3s for an element
		SkillFx.EFFECTS[id]     -- the effects themselves, (msg, I) -> () (I: what the msg says, worked out)

	Everything is client-side: anchored, non-colliding, never queried or touched, cleaned up
	with Debris, animated with TweenService (and short task loops for things that orbit or walk).
	(v-fx) The primitives are layered (client/CombatFx): flashes are a flare, a core and a ring
	with a pooled light; shockwaves a crisp flat ring over a floor-flash; slashes, crescents,
	lances and lightning are Beams with white-hot cores; projectiles carry glows and tapered
	trails; implosions pull motes in; glyphs are turning rings of runes (the generated magic
	circle once published). Particles use Roblox's own textures (sparkles_main, fire_main,
	smoke_main and friends) until the generated ones (tools/vfx, Hunter/VfxAssets) are in.
	An effect stays under SkillFx.MAX_PARTS parts; when the folder is already crowded every
	effect draws about half as much. Big ones shake the camera (the caller's shake code).

	Constructs are made of mana (an armoured guardian, a stone colossus, a warden of light, a
	hawk): never a soul, never anything raised from the dead. Hits are bright flashes and
	sparks; nothing here is gore.
]]

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Abilities = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
-- (vfx layers) every move's recipe of layers across its phases, and the composer that draws them
local FxRecipes = require(script.Parent:WaitForChild("FxRecipes"))
local FxHands = require(script.Parent:WaitForChild("FxHands"))
local FxLayers = require(script.Parent:WaitForChild("FxLayers"))
-- (move forms) the solid body of every move, built per shape x element: client/MoveForms
local MoveForms = require(script.Parent:WaitForChild("MoveForms"))

local SkillFx = {}
-- how much every move draws: 0 low, 1 medium, 2 high (Settings > Graphics sets it)
SkillFx.QUALITY = 2
SkillFx.MoveForms = MoveForms
SkillFx.MAX_PARTS = 90
SkillFx.made = 0 -- parts made so far (tests read it)

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARKS = "rbxasset://textures/particles/fire_sparks_main.dds"
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds"
local SHOCK = "rbxasset://textures/particles/explosion01_shockwave_main.dds"
local SLASH = "rbxasset://sounds/swordslash.wav"
local LUNGE = "rbxasset://sounds/swordlunge.wav"
local PING = "rbxasset://sounds/electronicpingshort.wav"
local THUD = "rbxasset://sounds/collide.wav"

local ctx: any = {
	root = nil,
	me = nil,
	shake = function(_at: Vector3, _amount: number, _radius: number) end,
	sound = function(_id: string, _at: Vector3, _volume: number, _pitch: number?) end,
	characterOf = function(_userId: number): Model?
		return nil
	end,
}

function SkillFx.init(opts: any)
	for k, v in opts or {} do
		ctx[k] = v
	end
	pcall(FxLayers.init, { root = ctx.root, me = ctx.me, shake = ctx.shake, characterOf = ctx.characterOf })
end

-- ── colours ──
local palettes: { [string]: any } = {}
local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end
-- (awakened: the move's awakened mode, mastery V, in Abilities.AWAKENED's other colours)
function SkillFx.palette(element: string?, awakened: boolean?): any
	local id = if element and Abilities.ELEMENTS[element] then element else "mana"
	local key = if awakened then id .. "#aw" else id
	local p = palettes[key]
	if not p then
		local e = (if awakened then Abilities.AWAKENED[id] else nil) or Abilities.ELEMENTS[id]
		p = { core = rgb(e.core), glow = rgb(e.glow), dark = rgb(e.dark), awakened = awakened == true }
		palettes[key] = p
	end
	return p
end
local WHITE = Color3.new(1, 1, 1)

-- ── primitives ──
-- (v-fx) Each primitive is built from layers: ParticleEmitters with size/transparency curves,
-- Beams with colour and width gradients, a light that flares (client/CombatFx's pooled lights),
-- and parts only where something is solid. Roblox's own textures until the generated ones
-- (tools/vfx, Hunter/VfxAssets) are published; then those (CombatFx.tex). Every part here is
-- anchored, non-colliding and handed to Debris; nothing is left behind.
local function root(): Instance
	return ctx.root
end
local function crowded(): boolean
	local r = ctx.root
	return r ~= nil and #r:GetChildren() > 450
end
-- how many of something to draw: half in a crowded folder, and less on Lite or a phone
local function Q(n: number): number
	local k = if crowded() then 0.5 else 1
	local okQ, q = pcall(CombatFx.quality)
	if okQ and q then
		k *= math.clamp(q.scale * (if q.mobile then 0.8 else 1), 0.35, 1)
	end
	return math.max(1, math.ceil(n * k - 0.001))
end
local function v3(t: any, fallback: Vector3?): Vector3
	if type(t) == "table" and type(t[1]) == "number" then
		return Vector3.new(t[1], t[2] or 0, t[3] or 0)
	end
	return fallback or Vector3.zero
end
local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end
local function tween(inst: Instance, t: number, goals: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, delay: number?)
	TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), goals):Play()
end
local function part(props: any, life: number?): BasePart
	local p = Instance.new("Part")
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	for k, v in props do
		if k ~= "Shape" then
			(p :: any)[k] = v
		end
	end
	p.Parent = root()
	SkillFx.made += 1
	if life then
		Debris:AddItem(p, life)
	end
	return p
end
local function light(p: Instance, color: Color3, range: number, brightness: number, fadeIn: number?): PointLight
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = p
	if fadeIn then
		tween(l, fadeIn, { Brightness = 0 })
	end
	return l
end
-- a flare of light at a point: CombatFx's pooled lights (a few at once, none on Lite); a part's
-- own PointLight where the pool can't be had
local function flare(p: BasePart?, at: Vector3, color: Color3, range: number, brightness: number, life: number)
	local ok = pcall(CombatFx.light, at, color, brightness * 1.6, range * 0.5, range * 1.2, life)
	if not ok and p then
		light(p, color, range, brightness, life)
	end
end
-- the generated texture for one of Roblox's built-ins, once it's published (and its flipbook)
local UPGRADE = { [FIRE] = "fire", [SMOKE] = "smoke", [SPARKS] = "spark", [GLOW] = "glow", [SHOCK] = "ring", [SPARKLE] = "flare" }
local function texOf(t: string?): (string, string?)
	local want = UPGRADE[t or SPARKLE]
	if want and CombatFx.has(want) then
		local id = CombatFx.tex(want)
		local spec = CombatFx.TEX[want]
		return id :: string, if spec and spec.flip then want else nil
	end
	return t or SPARKLE, nil
end
local function emitter(parent: Instance, o: any): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	local tex, flip = texOf(o.tex)
	pe.Texture = tex
	if flip then
		pcall(function()
			pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
			pe.FlipbookMode = if flip == "fire" then Enum.ParticleFlipbookMode.Loop else Enum.ParticleFlipbookMode.OneShot
			pe.FlipbookFramerate = NumberRange.new(if flip == "fire" then 24 else 16)
			pe.FlipbookStartRandom = flip == "fire"
		end)
	end
	pe.Color = o.seq or ColorSequence.new(o.color or WHITE)
	local glowing = (o.light or 1) > 0.4
	pe.LightEmission = o.light or 1
	pe.LightInfluence = if glowing then 0 else 0.6
	pe.Brightness = o.bright or (if glowing then 2 else 1)
	if type(o.size) == "number" then
		-- a pop: swells a little, then shrinks away
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size * 0.7), NumberSequenceKeypoint.new(0.15, o.size), NumberSequenceKeypoint.new(1, 0) })
	else
		pe.Size = o.size or NumberSequence.new(1, 0)
	end
	pe.Transparency = o.transp or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.65, 0.25), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new((o.life or { 0.4, 0.8 })[1], (o.life or { 0.4, 0.8 })[2])
	local speed = o.speed or { 4, 10 }
	pe.Speed = NumberRange.new(speed[1], speed[2])
	pe.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	pe.Rate = o.rate or 0
	pe.Acceleration = o.accel or Vector3.zero
	-- (fast things slow down: sparks shoot out and hang)
	pe.Drag = o.drag or (if speed[2] > 12 then 3 else 0)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-120, 120)
	pe.EmissionDirection = o.dirn or Enum.NormalId.Top
	pe.LockedToPart = o.locked == true
	pe.ZOffset = o.z or 0
	if o.orient then
		pe.Orientation = o.orient
	end
	if o.squash then
		pe.Squash = o.squash
	end
	pe.Parent = parent
	return pe
end
local function emit(pe: ParticleEmitter, n: number)
	pe:Emit(Q(n))
end
-- a one-off burst of particles at a point
local function burst(at: Vector3, o: any, n: number)
	local holder = part({ Size = Vector3.one * (o.box or 1), CFrame = CFrame.new(at), Transparency = 1 }, ((o.life or { 0.4, 0.8 })[2]) + 0.4)
	emit(emitter(holder, o), n)
end
local function ns2(points: { { number } }): NumberSequence
	local kps = {}
	for _, p in points do
		table.insert(kps, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kps)
end
-- (feel) the pictures made on this device (client/FxSprites), when they are: each primitive below
-- then draws a shape with an edge and a direction instead of a soft round one, and the 100-odd
-- moves drawn by hand from them all change with it
local function pics(name: string, kind: string?): any
	local ok, S = pcall(CombatFx._sprites)
	return if ok and S and S.can(name, kind) then S else nil
end
-- a flash: a flare that blinks, a coloured core, a ring that runs out, and the light
local function flash(at: Vector3, color: Color3, size: number, life: number, withLight: boolean?)
	local S = pics("hitstar")
	if S then
		local s = math.min(size, 9) * 0.42
		local rot = math.random() * 360
		S.emit("hitstar", { at = at, life = 0.07, size = { { 0, s * 0.9 }, { 1, s * 1.5 } }, alpha = { { 0, 1 }, { 1, 0.3 } }, color = WHITE:Lerp(color, 0.15), bright = CombatFx.bright(2.2), rot = rot })
		S.emit("hitstar", { at = at, delay = 0.015, life = math.min(0.24, life * 0.6), size = { { 0, s * 1.1 }, { 0.35, s * 1.9 }, { 1, s * 1.9 } }, alpha = { { 0, 1 }, { 0.5, 0.9 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.7), color1 = color, bright = CombatFx.bright(1.9), rot = rot + 6 })
		if withLight ~= false then
			flare(nil, at, color, size * 2.4, 3, life)
		end
		return
	end
	local p = part({ Size = Vector3.one * 0.4, CFrame = CFrame.new(at), Transparency = 1 }, life + 0.5)
	local s = size * 0.55
	emitter(p, { tex = SPARKLE, color = WHITE:Lerp(color, 0.2), light = 1, bright = 6, z = 2, speed = { 0, 0 }, life = { 0.07, 0.1 }, locked = true,
		size = ns2({ { 0, s * 0.5 }, { 0.3, s * 1.6 }, { 1, s * 1.9 } }), transp = ns2({ { 0, 0 }, { 1, 1 } }) }):Emit(1)
	emitter(p, { tex = GLOW, color = color, light = 1, bright = 3.5, z = 1, speed = { 0, 0 }, life = { life * 0.5, life * 0.6 }, locked = true,
		size = ns2({ { 0, s * 0.7 }, { 0.25, s * 1.3 }, { 1, s * 1.4 } }), transp = ns2({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }) }):Emit(1)
	emitter(p, { tex = SHOCK, color = color, light = 1, bright = 2, z = 0.5, speed = { 0, 0 }, life = { life * 0.7, life * 0.8 }, locked = true,
		size = ns2({ { 0, s * 0.4 }, { 0.4, s * 1.6 }, { 1, s * 2 } }), transp = ns2({ { 0, 0.1 }, { 1, 1 } }) }):Emit(1)
	if withLight ~= false then
		flare(p, at, color, size * 3, 4, life)
	end
end
-- a shockwave along the ground: a crisp ring running out over a flash of light on the floor
-- (an ice or glass one leaves a sheet of its material for a moment)
local function disc(at: Vector3, radius: number, color: Color3, life: number, thick: number?, material: Enum.Material?)
	local solid = material ~= nil and material ~= Enum.Material.Neon
	local S = if solid then nil else pics("shockring", "plane")
	if S then
		S.plane("shockring", { at = at + Vector3.new(0, 0.08, 0), normal = Vector3.yAxis, life = life, size = { { 0, radius * 0.4 }, { 0.4, radius * 1.75 }, { 1, radius * 2.1 } }, alpha = { { 0, 0.95 }, { 0.4, 0.65 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.65), bright = CombatFx.bright(1.6), rot = math.random() * 360 })
		return
	end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = if solid then Vector3.new(thick or 0.3, 2, 2) else Vector3.new(0.1, 0.4, 0.4), CFrame = CFrame.new(at + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = if solid then 0.25 else 1, Material = material or Enum.Material.Neon }, life + 0.6)
	if solid then
		tween(p, life, { Size = Vector3.new(thick or 0.3, radius * 2, radius * 2), Transparency = 1 })
	end
	-- (the cylinder lies on its side: its X is up, so the flat particles face its +X, "Right";
	-- they come from an attachment at its centre, not from anywhere in its box)
	local d = radius * 2
	local mid = Instance.new("Attachment")
	mid.Parent = p
	emitter(mid, { tex = SHOCK, color = color, light = 1, bright = 3, z = 0.3, speed = { 0.01, 0.01 }, spread = 0, life = { life, life }, dirn = Enum.NormalId.Right,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, d * 0.12 }, { 0.5, d * 0.85 }, { 1, d } }), transp = ns2({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }) }):Emit(1)
	emitter(mid, { tex = GLOW, color = color, light = 1, bright = 2, speed = { 0.01, 0.01 }, spread = 0, life = { life * 0.7, life * 0.8 }, dirn = Enum.NormalId.Right,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, d * 0.3 }, { 1, d * 0.9 } }), transp = ns2({ { 0, 0.35 }, { 1, 1 } }) }):Emit(1)
end
-- a ring that flies outward (or closes in) along the ground: a crisp flat ring, and for a tall
-- one a second, softer ring standing round it
local function ring(at: Vector3, r0: number, r1: number, color: Color3, life: number, n: number?, height: number?)
	local S = pics("shockring", "plane")
	if S then
		S.plane(if r1 < r0 then "ring" else "shockring", { at = at + Vector3.new(0, 0.1, 0), normal = Vector3.yAxis, life = life, size = { { 0, r0 * 2.1 }, { 0.5, (r0 + (r1 - r0) * 0.8) * 2.1 }, { 1, r1 * 2.1 } }, alpha = { { 0, 0.9 }, { 0.5, 0.65 }, { 1, 0 } }, color = WHITE:Lerp(color, 0.7), bright = CombatFx.bright(1.5), rot = math.random() * 360 })
		return
	end
	local p = part({ Size = Vector3.one * 0.4, CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)), Transparency = 1 }, life + 0.6)
	local a, b = r0 * 2, r1 * 2
	emitter(p, { tex = SHOCK, color = color, light = 1, bright = 3, z = 0.3, speed = { 0.01, 0.01 }, spread = 0, life = { life, life },
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, math.max(0.2, a) }, { 0.6, a + (b - a) * 0.85 }, { 1, math.max(0.2, b) } }), transp = ns2({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }) }):Emit(1)
	if (height or 0.5) >= 0.45 then
		emitter(p, { tex = SHOCK, color = color:Lerp(WHITE, 0.3), light = 1, bright = 1.5, z = 0.2, speed = { 0.01, 0.01 }, spread = 0, life = { life * 0.8, life * 0.8 },
			size = ns2({ { 0, math.max(0.2, a * 0.8) }, { 1, math.max(0.2, b * 0.9) } }), transp = ns2({ { 0, 0.45 }, { 1, 1 } }) }):Emit(1)
	end
	-- sparks thrown off the edge as it goes
	emitter(p, { tex = SPARKS, color = color, light = 1, bright = 3, size = 0.35, life = { 0.25, 0.45 }, speed = { math.abs(r1 - r0) * 2, math.abs(r1 - r0) * 2.6 }, spread = 85, drag = 4 }):Emit(Q(math.clamp(n or 10, 4, 16)))
end
-- an attachment on a holder at a point in the world
local function pin(p: BasePart, world: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = p.CFrame:PointToObjectSpace(world)
	a.Parent = p
	return a
end
-- beams between two attachments on a holder: a glowing outer ribbon and a white-hot core
local function beamPair(p: BasePart, a0: Attachment, a1: Attachment, color: Color3, width: number, curve0: number?, curve1: number?): (Beam, Beam)
	local out = {}
	for i = 1, 2 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.Segments = if curve0 then 18 else 2
		b.CurveSize0, b.CurveSize1 = curve0 or 0, curve1 or 0
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = if i == 1 then 3 else 6
		b.Color = if i == 1 then ColorSequence.new(color) else ColorSequence.new(WHITE)
		b.Width0 = if i == 1 then width else width * 0.3
		b.Width1 = b.Width0
		b.Transparency = if i == 1 then ns2({ { 0, 0.5 }, { 0.2, 0.1 }, { 0.8, 0.1 }, { 1, 0.5 } }) else ns2({ { 0, 0.4 }, { 0.3, 0 }, { 0.7, 0 }, { 1, 0.4 } })
		b.ZOffset = if i == 1 then 0 else 0.1
		b.Parent = p
		out[i] = b
	end
	return out[1], out[2]
end
local function fadeBeam(b: Beam, life: number, delay: number?)
	tween(b, life, { Width0 = 0, Width1 = 0, Brightness = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, delay)
end
-- a cut of light from a to b: a beam with a white-hot core, flaring and thinning away
local function slash(a: Vector3, b: Vector3, color: Color3, width: number, life: number?, tilt: number?)
	local len = (b - a).Magnitude
	if len < 0.1 then
		return
	end
	local l = life or 0.3
	local p = part({ Size = Vector3.one * 0.4, CFrame = CFrame.new((a + b) / 2), Transparency = 1 }, l + 0.15)
	local a0, a1 = pin(p, a), pin(p, b)
	local glow, core = beamPair(p, a0, a1, color, width * 1.6)
	glow.Width0, glow.Width1 = width * 0.5, width * 1.8
	core.Width0, core.Width1 = width * 0.15, width * 0.6
	fadeBeam(glow, l)
	fadeBeam(core, l * 0.7)
	local _ = tilt
end
-- a crescent of light (a blade's swing) centred at cf, facing its look: two curved beams
-- meeting in the middle, widest there, drawn across in a blink and then thinning away
local function crescent(cf: CFrame, radius: number, color: Color3, life: number, pieces: number?, width: number?)
	if pics("crescent", "plane") then
		local okB = pcall(function()
			(require(script.Parent:FindFirstChild("BlowFx") :: any) :: any).crescent(cf, { radius = radius, color = color, light = WHITE:Lerp(color, 0.4), force = 1.2, width = (width or 0.9) * 0.5, sweep = math.min(0.09, life * 0.4), dur = math.max(0.18, life * 0.8), mirror = math.random() < 0.5 })
		end)
		if okB then
			return
		end
	end
	local w = (width or 0.9) * 1.5
	local p = part({ Size = Vector3.one * 0.4, CFrame = cf, Transparency = 1 }, life + 0.2)
	local span = math.rad(140)
	local half = span / 2
	local ctl = 4 / 3 * math.tan(half / 4) * radius
	local atts = {}
	for i, a in { -half, 0, half } do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.fromMatrix(Vector3.new(math.sin(a) * radius, 0, -math.cos(a) * radius), Vector3.new(math.cos(a), 0, math.sin(a)), Vector3.yAxis)
		at.Parent = p
		atts[i] = at
	end
	local beams = {}
	for i = 1, 2 do
		local glow, core = beamPair(p, atts[i], atts[i + 1], color, w, ctl, ctl)
		glow.Width0, glow.Width1 = if i == 1 then w * 0.1 else w, if i == 1 then w else w * 0.1
		core.Width0, core.Width1 = if i == 1 then w * 0.03 else w * 0.3, if i == 1 then w * 0.3 else w * 0.03
		glow.Transparency, core.Transparency = ns2({ { 0, 1 }, { 1, 1 } }), ns2({ { 0, 1 }, { 1, 1 } })
		local tex = CombatFx.tex("slash_trail")
		if tex and CombatFx.has("slash_trail") then
			glow.Texture = tex
			glow.TextureMode = Enum.TextureMode.Stretch
		end
		table.insert(beams, glow)
		table.insert(beams, core)
		fadeBeam(glow, life * 0.8, life * 0.2)
		fadeBeam(core, life * 0.6, life * 0.15)
	end
	-- (the arc draws itself across from one tip to the other)
	local okA = pcall(CombatFx.animate, math.min(0.09, life * 0.4), function(k)
		local head = k * 2
		for i = 1, 2 do
			local hh = math.clamp(head - (i - 1), 0, 1)
			local tr = if hh >= 1 then nil elseif hh <= 0 then ns2({ { 0, 1 }, { 1, 1 } }) else ns2({ { 0, 0.1 }, { math.max(0.002, hh - 0.001), 0.1 }, { math.min(0.999, hh + 0.001), 1 }, { 1, 1 } })
			if tr then
				beams[(i - 1) * 2 + 1].Transparency = tr
				beams[(i - 1) * 2 + 2].Transparency = tr
			else
				beams[(i - 1) * 2 + 1].Transparency = ns2({ { 0, 0.1 }, { 1, 0.1 } })
				beams[(i - 1) * 2 + 2].Transparency = ns2({ { 0, 0 }, { 1, 0 } })
			end
		end
	end)
	if not okA then
		for i, bm in beams do
			bm.Transparency = ns2({ { 0, if i % 2 == 1 then 0.1 else 0 }, { 1, if i % 2 == 1 then 0.1 else 0 } })
		end
	end
	local _ = pieces
end
-- a projectile: a glowing body (a ball, or a shaped part) with a tapered trail and its element's
-- particles, flying a to b, then onLand
local function projectile(a: Vector3, b: Vector3, color: Color3, glow: Color3, size: number, speed: number, onLand: (() -> ())?, o: any?)
	o = o or {}
	local t = math.clamp((b - a).Magnitude / speed, 0.06, 1.6)
	local shape = (o :: any).shape
	local p = part({
		Shape = if shape then Enum.PartType.Block else Enum.PartType.Ball,
		Size = if shape then shape else Vector3.one * size,
		CFrame = CFrame.lookAt(a, b),
		Color = color,
		Material = (o :: any).material or Enum.Material.Neon,
		Transparency = (o :: any).transparency or 0,
	}, t + 0.6)
	light(p, glow, size * 6 + 4, 3)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, size * 0.45, 0)
	a0.Parent = p
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -size * 0.45, 0)
	a1.Parent = p
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(WHITE:Lerp(glow, 0.4), color)
	trail.Transparency = ns2({ { 0, 0 }, { 0.4, 0.3 }, { 1, 1 } })
	trail.WidthScale = ns2({ { 0, 1 }, { 1, 0 } })
	trail.Lifetime = (o :: any).trail or 0.25
	trail.LightEmission = 1
	trail.Brightness = 2.5
	trail.FaceCamera = true
	local ttex = CombatFx.tex("trail")
	if ttex and CombatFx.has("trail") then
		trail.Texture = ttex
	end
	trail.Parent = p
	-- a glow carried round it, and its element's particles shed behind
	emitter(p, { tex = GLOW, color = glow, light = 1, bright = 3, rate = 30, locked = true, speed = { 0, 0 }, life = { 0.08, 0.12 }, size = NumberSequence.new(size * 2.4, size * 2.8), transp = NumberSequence.new(0.4, 1) })
	emitter(p, { tex = (o :: any).tex or SPARKLE, color = glow, rate = (o :: any).rate or 50, size = size * 0.7, life = { 0.2, 0.45 }, speed = { 0, 2 }, locked = false })
	tween(p, t, { CFrame = CFrame.lookAt(b, b + (b - a).Unit) * ((o :: any).spin or CFrame.identity) }, Enum.EasingStyle.Linear)
	-- (v-boost) a textured trail behind it when the effect textures were built on this client:
	-- glows in its colour and streaks lined up with its flight (client/FxSprites)
	if CombatFx.spriteTrail then
		local function posOf(): Vector3?
			return if p.Parent and p.Transparency < 1 then p.Position else nil
		end
		pcall(CombatFx.spriteTrail, posOf, glow, t, { tex = "glow", size = size * 2.6, life = 0.2, every = 0.016, bright = 2.6, color1 = color })
		pcall(CombatFx.spriteTrail, posOf, WHITE:Lerp(glow, 0.4), t, { tex = "streak", size = math.max(1, size * 3), aspect = 0.25, align = true, velScale = 0.03, life = 0.12, every = 0.02, bright = 3 })
	end
	task.delay(t, function()
		p.Transparency = 1
		for _, c in p:GetChildren() do
			if c:IsA("ParticleEmitter") then
				c.Enabled = false
			elseif c:IsA("PointLight") then
				c.Enabled = false
			end
		end
		if onLand then
			onLand()
		end
	end)
	return t
end
-- lightning: a jagged bolt of beams from a to b (glowing ribbon, white-hot core) that flickers
local function zigzag(a: Vector3, b: Vector3, color: Color3, width: number, life: number, segs: number?, jitter: number?)
	segs = segs or math.clamp(math.floor((b - a).Magnitude / 4), 3, 9)
	local dir = b - a
	if dir.Magnitude < 0.05 then
		return
	end
	local side = if math.abs(dir.Unit.Y) > 0.9 then Vector3.xAxis else dir.Unit:Cross(Vector3.yAxis).Unit
	local up = side:Cross(dir.Unit)
	local p = part({ Size = Vector3.one * 0.4, CFrame = CFrame.new(a), Transparency = 1 }, life + 0.15)
	local prev = pin(p, a)
	local beams = {}
	for k = 1, segs :: number do
		local t = k / (segs :: number)
		local pnt = a + dir * t
		if k < (segs :: number) then
			local j = (jitter or 1.6)
			pnt += side * (math.random() - 0.5) * 2 * j + up * (math.random() - 0.5) * 2 * j
		end
		local at = pin(p, pnt)
		local glow, core = beamPair(p, prev, at, color, width * 3)
		glow.Transparency, core.Transparency = ns2({ { 0, 0.3 }, { 1, 0.3 } }), ns2({ { 0, 0 }, { 1, 0 } })
		core.Width0, core.Width1 = width * 0.8, width * 0.8
		fadeBeam(glow, life)
		fadeBeam(core, life * 0.8)
		table.insert(beams, glow)
		table.insert(beams, core)
		prev = at
	end
	-- (it flickers as it strikes)
	pcall(CombatFx.animate, life, function(k)
		local on = k > 0.45 or math.floor(k * 30) % 2 == 0
		for i, bm in beams do
			bm.Transparency = ns2({ { 0, if on then (if i % 2 == 1 then 0.3 else 0) else 0.7 }, { 1, if on then (if i % 2 == 1 then 0.3 else 0) else 0.7 } })
		end
	end)
end
-- a spike that erupts from the ground and sinks again, kicking up dust where it breaks through
local function spike(base: Vector3, height: number, width: number, color: Color3, material: Enum.Material, hold: number, tilt: Vector3?, delay: number?)
	local dir = (tilt or Vector3.zero) + Vector3.yAxis
	local up = dir.Unit
	local cfDown = CFrame.lookAt(base - up * height * 0.5, base - up * height * 0.5 + up) * CFrame.Angles(math.rad(-90), 0, 0)
	local cfUp = CFrame.lookAt(base + up * height * 0.45, base + up * height * 0.45 + up) * CFrame.Angles(math.rad(-90), 0, 0)
	local p = part({ Size = Vector3.new(width, height, width), CFrame = cfDown, Color = color, Material = material, Transparency = 0.05 }, (delay or 0) + hold + 0.9)
	tween(p, 0.12, { CFrame = cfUp }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
	tween(p, 0.5, { CFrame = cfDown, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (delay or 0) + hold)
	local dust = emitter(p, { tex = SMOKE, color = Color3.fromRGB(150, 138, 124), light = 0, size = NumberSequence.new(width * 1.2, width * 2.4), life = { 0.4, 0.7 }, speed = { 3, 6 }, spread = 70, transp = NumberSequence.new(0.45, 1) })
	task.delay(delay or 0, function()
		pcall(function()
			dust:Emit(Q(3))
		end)
	end)
end
-- a vertical column of light (cylinder) that rises and widens, motes climbing inside it
-- (v-flash) a column's skin in the element's own colour: the pale glow drawn towards the core, so
-- a pillar of fire reads orange and one of frost reads blue, round a white-hot heart
local function sheathOf(color: Color3): Color3
	for _, pal in palettes do
		if pal.glow == color then
			return color:Lerp(pal.core, 0.55)
		end
	end
	return color
end
local function pillar(at: Vector3, radius: number, height: number, color: Color3, life: number, delay: number?)
	local upright = CFrame.new(at + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	-- (a column of light is lines of it, each its own height, round a thin heart: never a white post)
	if pics("streak") then
		radius *= 0.42
		task.delay(delay or 0, function()
			for i = 1, Q(6) do
				local a = i * 2.4
				local q = at + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * (1.2 + (i % 3) * 0.7)
				CombatFx.streak(q, q + Vector3.new(0, height * (0.4 + (i % 4) * 0.17), 0), color, 0.3 + radius * 0.1, life * 0.7)
			end
		end)
	end
	local p = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, radius * 0.3, radius * 0.3), CFrame = upright, Color = sheathOf(color), Transparency = 0.3 }, (delay or 0) + life + 0.1)
	tween(p, life * 0.3, { Size = Vector3.new(height, radius * 2, radius * 2) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, delay)
	tween(p, life * 0.7, { Transparency = 1, Size = Vector3.new(height, radius * 0.2, radius * 0.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (delay or 0) + life * 0.3)
	if not crowded() then
		local heart = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(height + 0.2, radius * 0.12, radius * 0.12), CFrame = upright, Color = color:Lerp(WHITE, 0.55), Transparency = 0.02 }, (delay or 0) + life + 0.1)
		tween(heart, life * 0.25, { Size = Vector3.new(height + 0.2, radius * 0.85, radius * 0.85) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, delay)
		tween(heart, life * 0.6, { Transparency = 1, Size = Vector3.new(height + 0.2, radius * 0.08, radius * 0.08) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, (delay or 0) + life * 0.3)
	end
	local motes = emitter(p, { tex = GLOW, color = WHITE:Lerp(color, 0.5), light = 1, bright = 3, size = NumberSequence.new(radius * 0.25, 0), life = { 0.4, 0.7 }, speed = { height * 0.8, height * 1.2 }, spread = 8, dirn = Enum.NormalId.Right })
	task.delay(delay or 0, function()
		pcall(function()
			motes:Emit(Q(10))
		end)
	end)
	return p
end
-- a see-through copy of an R6 body (an afterimage), at a root CFrame
local GHOST = {
	{ Vector3.new(2, 2, 1), CFrame.new(0, 0, 0) },
	{ Vector3.new(1.2, 1.1, 1.1), CFrame.new(0, 1.55, 0) },
	{ Vector3.new(1, 2, 1), CFrame.new(-1.5, 0, 0) },
	{ Vector3.new(1, 2, 1), CFrame.new(1.5, 0, 0) },
	{ Vector3.new(1, 2, 1), CFrame.new(-0.5, -2, 0) },
	{ Vector3.new(1, 2, 1), CFrame.new(0.5, -2, 0) },
}
local function ghost(cf: CFrame, color: Color3, life: number, transparency: number?, material: Enum.Material?)
	for _, g in GHOST do
		local p = part({ Size = g[1], CFrame = cf * g[2], Color = color, Material = material or Enum.Material.ForceField, Transparency = transparency or 0.25 }, life + 0.1)
		tween(p, life, { Transparency = 1, Size = g[1] * 1.08 })
	end
end
-- a bubble (shield, dome) that swells to a size, stays, then fades; a hex flash as it forms
local function bubble(at: Vector3, size: number, color: Color3, stay: number, material: Enum.Material?)
	local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1, CFrame = CFrame.new(at), Color = color, Material = material or Enum.Material.ForceField, Transparency = 0.15 }, stay + 1.2)
	tween(p, 0.35, { Size = Vector3.one * size }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(p, 0.8, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, stay)
	local hexTex = CombatFx.tex("hex")
	local pe = emitter(p, { tex = SHOCK, color = color, light = 1, bright = 2.5, speed = { 0, 0 }, life = { 0.35, 0.4 }, locked = true, z = 1,
		size = NumberSequence.new(size * 0.6, size * 1.1), transp = NumberSequence.new(0.1, 1) })
	if hexTex and CombatFx.has("hex") then
		pe.Texture = hexTex
	end
	pe:Emit(1)
	return p
end
-- chunks of rock (or ice) thrown out from a point
local function chunks(at: Vector3, n: number, color: Color3, material: Enum.Material, spread: number, size: number?)
	n = Q(n)
	for _ = 1, n do
		local a = math.random() * math.pi * 2
		local d = spread * (0.4 + math.random() * 0.6)
		local s = (size or 1) * (0.5 + math.random() * 0.7)
		local p = part({ Size = Vector3.one * s, CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Color = color, Material = material, Transparency = 0 }, 1.3)
		local mid = at + Vector3.new(math.cos(a) * d * 0.5, 3 + math.random() * 4, math.sin(a) * d * 0.5)
		local land = at + Vector3.new(math.cos(a) * d, -0.2, math.sin(a) * d)
		tween(p, 0.3, { CFrame = CFrame.new(mid) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(p, 0.4, { CFrame = CFrame.new(land), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.3)
	end
end
-- a glyph on the ground: the magic circle (once published), or turning rings of runes over a
-- faint disc, that stays for a while
local function rune(at: Vector3, radius: number, color: Color3, stay: number, n: number?)
	local S = pics("glyph_ring", "plane")
	if S then
		S.plane(if radius >= 5 then "magic_circle" else "glyph_ring", { at = at + Vector3.new(0, 0.05, 0), normal = Vector3.yAxis, life = stay + 0.4, size = { { 0, radius * 1.1 }, { math.min(0.4, 0.2 / (stay + 0.4)), radius * 2 }, { 1, radius * 2.05 } }, alpha = { { 0, 0 }, { 0.12, 0.65 }, { 0.8, 0.5 }, { 1, 0 } }, color = color, bright = CombatFx.bright(1.2), rot = math.random() * 360, spin = 22 })
		return part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(at), Transparency = 1 }, stay + 0.8)
	end
	local inner = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, radius * 1.6, radius * 1.6), CFrame = CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 1 }, stay + 0.8)
	tween(inner, 0.3, { Transparency = 0.78 })
	tween(inner, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, stay)
	local d = radius * 2.1
	local mid = Instance.new("Attachment")
	mid.Parent = inner
	local circle = CombatFx.has("magic_circle")
	local tex = if circle then CombatFx.tex("magic_circle") else CombatFx.tex("glyph_ring")
	for i, spec in { { d, 30, 0.05 }, { d * 0.62, -55, 0.25 } } do
		if i == 2 and circle then
			break
		end
		local pe = emitter(mid, { tex = SPARKLE, color = color, light = 1, bright = 3, speed = { 0.01, 0.01 }, spread = 0, life = { stay + 0.4, stay + 0.4 }, dirn = Enum.NormalId.Right, locked = true,
			orient = Enum.ParticleOrientation.VelocityPerpendicular, z = 0.1,
			size = ns2({ { 0, spec[1] * 0.6 }, { 0.08, spec[1] }, { 1, spec[1] } }), transp = ns2({ { 0, 1 }, { 0.06, spec[3] }, { 0.85, spec[3] }, { 1, 1 } }) })
		pe.Texture = tex or GLOW
		pe.RotSpeed = NumberRange.new(spec[2])
		pe.Rotation = NumberRange.new(0, 360)
		pe:Emit(1)
	end
	local _ = n
	return inner
end
-- parts that orbit a (possibly moving) centre for a while: swirls, cyclones, wells (each with a
-- short trail of light)
local function orbit(centerOf: () -> Vector3, n: number, radius: number, height: number, color: Color3, seconds: number, o: any?)
	o = o or {}
	n = Q(n)
	local parts = {}
	for k = 1, n do
		local size = (o :: any).size or Vector3.new(0.4, 0.4, 2.2)
		local p = part({ Size = size, CFrame = CFrame.new(centerOf()), Color = color, Material = (o :: any).material or Enum.Material.Neon, Transparency = (o :: any).transparency or 0.15 }, seconds + 0.6)
		if ((o :: any).material or Enum.Material.Neon) == Enum.Material.Neon then
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, 0, size.Z * 0.5)
			a0.Parent = p
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, 0, -size.Z * 0.5)
			a1.Parent = p
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 0.18
			tr.FaceCamera = true
			tr.LightEmission = 1
			tr.Color = ColorSequence.new(color)
			tr.Transparency = ns2({ { 0, 0.4 }, { 1, 1 } })
			tr.WidthScale = ns2({ { 0, 1 }, { 1, 0.2 } })
			tr.Parent = p
		end
		parts[k] = p
	end
	local steps = math.max(1, math.floor(seconds * 20))
	task.spawn(function()
		for s = 1, steps do
			local c = centerOf()
			local t = s / 20
			for k, p in parts do
				local a = t * ((o :: any).speed or 6) + k / n * math.pi * 2
				local rr = radius * (if (o :: any).inward then (1 - s / steps * 0.85) else 1) * (0.75 + 0.25 * math.sin(k * 1.7))
				local y = ((k % 4) / 4) * height + ((o :: any).rise or 0) * (s / steps)
				local pos = c + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
				p.CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0, math.cos(a)))
			end
			task.wait(0.05)
		end
		for _, p in parts do
			tween(p, 0.4, { Transparency = 1 })
		end
	end)
end
-- an emitter left running over an area for a while (snow, smoke, mist, embers)
local function areaEmitter(at: Vector3, size: Vector3, o: any, seconds: number)
	local holder = part({ Size = size, CFrame = CFrame.new(at), Transparency = 1 }, seconds + ((o.life or { 1, 2 })[2]) + 0.5)
	local pe = emitter(holder, o)
	pe.Rate = if crowded() then (o.rate or 20) * 0.5 else (o.rate or 20)
	task.delay(seconds, function()
		pe.Enabled = false
	end)
	return holder
end
-- a long bright line (beams, lances): a wide coloured ribbon, a white-hot core, particles
-- streaming along it, a flare at its mouth
local function lance(a: Vector3, b: Vector3, color: Color3, glow: Color3, width: number, life: number)
	local len = (b - a).Magnitude
	if len < 0.5 then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2, b)
	local holder = part({ Size = Vector3.new(width, width, len), CFrame = cf, Transparency = 1 }, life + 0.9)
	local a0, a1 = pin(holder, a), pin(holder, b)
	local outer, core = beamPair(holder, a0, a1, color, width * 1.4)
	outer.Color = ColorSequence.new(glow, color)
	outer.Transparency = ns2({ { 0, 0.1 }, { 0.85, 0.2 }, { 1, 0.7 } })
	core.Width0, core.Width1 = width * 0.45, width * 0.35
	core.Transparency = ns2({ { 0, 0 }, { 0.9, 0.1 }, { 1, 0.6 } })
	local energy = CombatFx.tex("beam_energy")
	if energy and CombatFx.has("beam_energy") then
		outer.Texture = energy
		outer.TextureMode = Enum.TextureMode.Wrap
		outer.TextureLength = width * 4
		outer.TextureSpeed = 2
	end
	fadeBeam(outer, life * 0.8, life * 0.2)
	fadeBeam(core, life, 0)
	emit(emitter(holder, { color = glow, size = width * 0.5, life = { 0.3, 0.7 }, speed = { 1, 4 } }), math.clamp(math.floor(len / 2), 8, 40))
	local mouth = emitter(a0, { tex = SPARKLE, color = WHITE:Lerp(glow, 0.3), light = 1, bright = 6, speed = { 0, 0 }, life = { 0.1, 0.14 }, size = NumberSequence.new(width * 2.2, width * 3), transp = NumberSequence.new(0, 1) })
	mouth:Emit(1)
	flare(holder, a, color, math.min(60, width * 8), 3, life)
end

-- what a message says, worked out: positions, the ground, the colours
local function info(d: any): any
	local at = v3(d.at)
	local dir = flat(v3(d.dir, Vector3.new(0, 0, -1)))
	local floor = if type(d.floor) == "number" then d.floor else at.Y - 3
	local I: any = {
		at = at,
		dir = dir,
		right = dir:Cross(Vector3.yAxis),
		floor = floor,
		pal = SkillFx.palette(d.element or (Abilities.byId[d.ability] and Abilities.byId[d.ability].element), d.awakened == true),
		awakened = d.awakened == true,
		def = Abilities.byId[d.ability] or {},
		radius = d.radius or 12,
		range = d.range or 30,
		duration = d.duration or 3,
		me = d.player ~= nil and d.player == ctx.me,
		tier = math.clamp(tonumber(d.tier) or (Abilities.byId[d.ability] and Abilities.byId[d.ability].tier) or 1, 1, 6),
	}
	I.to = v3(d.to, at + dir * math.min(I.range, 30))
	-- (v-flash) the move's element, and how many impact beats and marks this one has drawn
	I.el = tostring(d.element or I.def.element or "mana")
	I.slot = d.slot or I.def.slot
	I.class = d.casterClass or I.def.class -- (whose hand draws it: client/FxHands)
	I.model = d.player and ctx.characterOf(d.player)
	I.beats, I.decals, I.cine = 0, 0, false
	-- (vfx layers) its recipe: the layers it's drawn in, phase by phase (client/FxRecipes)
	I.recipe = FxRecipes.resolve(if I.def.id then I.def else { shape = d.shape, element = I.el, tier = I.tier, slot = I.slot }, if I.awakened then "awakened" else nil)
	I.targets = {}
	for _, t in d.targets or {} do
		table.insert(I.targets, v3(t))
	end
	I.healed = {}
	for _, t in d.healed or {} do
		table.insert(I.healed, v3(t))
	end
	I.ground = function(p: Vector3): Vector3
		return Vector3.new(p.X, floor + 0.1, p.Z)
	end
	-- where the caster is now (zones that follow them)
	I.caster = function(): Vector3
		local ch = d.player and ctx.characterOf(d.player)
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		return if hrp and hrp:IsA("BasePart") then hrp.Position else at
	end
	return I
end
-- the move being drawn right now flavours the sounds its effect makes: a cast, an impact, a
-- projectile and a cut each in the move's own element (client/WorldSfx, through HunterLive's
-- sound helper, which takes its names: "magic.<element>.<shape>"). A sound made later (a
-- delayed burst) plays the plain version.
local soundNow: any = nil
local SOUND_AS = { [PING] = "cast", [THUD] = "impact", [LUNGE] = "projectile", [SLASH] = "slash" }
local function sound(id: string, at: Vector3, volume: number, pitch: number?)
	local now = soundNow
	if now then
		now.count += 1
		local as = SOUND_AS[id]
		if as then
			local name = if as == "slash" and now.element == "physical" then "weapon.sword.swing" else "magic." .. now.element .. "." .. as
			-- (a recording takes a narrower pitch range than the old pings did)
			if ctx.sound(name, at, volume, math.clamp(pitch or 1, 0.7, 1.4), { tier = now.tier }) == true then
				return
			end
		end
	end
	ctx.sound(id, at, volume, pitch)
end
local function shake(at: Vector3, amount: number, radius: number)
	ctx.shake(at, amount, radius)
end
-- the points to hit: the server's targets, or a scatter inside the area
local function spots(I: any, center: Vector3, radius: number, n: number): { Vector3 }
	local out = {}
	for _, t in I.targets do
		table.insert(out, I.ground(t))
	end
	while #out < n do
		local a, r = math.random() * math.pi * 2, math.sqrt(math.random()) * radius
		table.insert(out, I.ground(center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)))
	end
	return out
end

-- ── constructs (mana, never souls) ──
local constructs: { [string]: any } = {}
local STYLES = {
	-- the guardian of mana: armoured legs, a breastplate, a helm with a glowing visor, a shield and a sword of light
	knight = {
		scale = 1.25,
		parts = {
			{ "legL", Vector3.new(1, 2.2, 1), CFrame.new(-0.6, -2.1, 0), "glass" },
			{ "legR", Vector3.new(1, 2.2, 1), CFrame.new(0.6, -2.1, 0), "glass" },
			{ "body", Vector3.new(2.4, 2.4, 1.3), CFrame.new(0, 0.2, 0), "glass" },
			{ "plate", Vector3.new(2.6, 1.2, 1.5), CFrame.new(0, 0.9, 0), "core" },
			{ "head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(0, 2.1, 0), "glass" },
			{ "visor", Vector3.new(1, 0.25, 0.2), CFrame.new(0, 2.15, -0.68), "glow" },
			{ "crest", Vector3.new(0.25, 0.9, 1.4), CFrame.new(0, 2.9, 0), "core" },
			{ "armL", Vector3.new(0.9, 2.2, 0.9), CFrame.new(-1.75, 0, 0), "glass" },
			{ "armR", Vector3.new(0.9, 2.2, 0.9), CFrame.new(1.75, 0, 0), "glass" },
			{ "shield", Vector3.new(0.3, 2.6, 1.8), CFrame.new(-2.3, 0, -0.4), "core" },
			{ "sword", Vector3.new(0.3, 0.3, 4.2), CFrame.new(1.8, -0.4, -2.3), "glow", "armR" },
		},
	},
	-- a colossus of stone with glowing seams
	golem = {
		scale = 1.7,
		parts = {
			{ "legL", Vector3.new(1.4, 2.2, 1.4), CFrame.new(-0.9, -2.1, 0), "stone" },
			{ "legR", Vector3.new(1.4, 2.2, 1.4), CFrame.new(0.9, -2.1, 0), "stone" },
			{ "body", Vector3.new(3.2, 2.8, 2), CFrame.new(0, 0.4, 0), "stone" },
			{ "seam", Vector3.new(3.3, 0.25, 2.1), CFrame.new(0, 0.6, 0), "glow" },
			{ "head", Vector3.new(1.5, 1.2, 1.4), CFrame.new(0, 2.4, -0.2), "stone" },
			{ "eyes", Vector3.new(1, 0.22, 0.2), CFrame.new(0, 2.45, -0.95), "glow" },
			{ "armL", Vector3.new(1.3, 2.8, 1.3), CFrame.new(-2.3, 0, 0), "stone" },
			{ "armR", Vector3.new(1.3, 2.8, 1.3), CFrame.new(2.3, 0, 0), "stone" },
			{ "fistL", Vector3.new(1.6, 1.4, 1.6), CFrame.new(-2.3, -1.8, 0), "stone" },
			{ "fistR", Vector3.new(1.6, 1.4, 1.6), CFrame.new(2.3, -1.8, 0), "stone", "armR" },
		},
	},
	-- a warden of light holding a lantern
	warden = {
		scale = 1.2,
		parts = {
			{ "robe", Vector3.new(2.2, 3.2, 1.6), CFrame.new(0, -1.2, 0), "glass" },
			{ "body", Vector3.new(2, 1.8, 1.1), CFrame.new(0, 0.9, 0), "glass" },
			{ "head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 2.3, 0), "glass" },
			{ "halo", Vector3.new(1.8, 0.15, 1.8), CFrame.new(0, 3.2, 0), "glow" },
			{ "armL", Vector3.new(0.8, 2, 0.8), CFrame.new(-1.45, 0.5, 0), "glass" },
			{ "armR", Vector3.new(0.8, 2, 0.8), CFrame.new(1.45, 0.5, -0.3), "glass" },
			{ "staff", Vector3.new(0.25, 5, 0.25), CFrame.new(1.6, 0.6, -0.6), "core", "armR" },
			{ "lantern", Vector3.new(0.8, 0.9, 0.8), CFrame.new(1.6, 3.3, -0.6), "glow", "armR" },
		},
	},
	-- a hawk of mana: a body, two wings, a tail
	hawk = {
		scale = 1,
		fly = 9,
		parts = {
			{ "body", Vector3.new(0.9, 0.8, 2.2), CFrame.new(0, 0, 0), "core" },
			{ "head", Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 0.25, -1.3), "glow" },
			{ "wingL", Vector3.new(3.2, 0.15, 1.3), CFrame.new(-1.9, 0.1, 0.1), "glass", "wingL" },
			{ "wingR", Vector3.new(3.2, 0.15, 1.3), CFrame.new(1.9, 0.1, 0.1), "glass", "wingR" },
			{ "tail", Vector3.new(0.9, 0.12, 1.2), CFrame.new(0, 0, 1.6), "glass" },
		},
	},
}
local function buildConstruct(key: string, style: string, at: Vector3, I: any, seconds: number): any
	local def = STYLES[style] or STYLES.knight
	local pal = I.pal
	local h: any = { parts = {}, style = style, def = def, pos = at, yaw = math.atan2(-I.dir.X, -I.dir.Z), move = 0, swing = 0, alive = true }
	local s = def.scale
	for _, spec in def.parts do
		local look = spec[4]
		-- (a body you can read: only what is marked "glow" is light)
		local props: any = { Size = spec[2] * s, Color = pal.core:Lerp(pal.dark, 0.45), Transparency = 0.12, Material = Enum.Material.SmoothPlastic }
		if look == "glass" then
			props.Color = pal.core
			props.Material = Enum.Material.ForceField
			props.Transparency = 0.05
		elseif look == "glow" then
			props.Color = pal.glow
		elseif look == "stone" then
			props.Color = pal.dark
			props.Material = Enum.Material.Slate
			props.Transparency = 0
		elseif def.looks and def.looks[look] then
			-- a style's own looks (the Monarchs': ice, metal, chitin, wing)
			for k, v in def.looks[look](pal) do
				props[k] = v
			end
		end
		local p = part(props, seconds + 4)
		table.insert(h.parts, { p = p, off = CFrame.new(spec[3].Position * s) * spec[3].Rotation, role = spec[5] })
	end
	local core = h.parts[3] and h.parts[3].p or h.parts[1].p
	light(core, pal.glow, 16, 2.5)
	emitter(core, { color = pal.glow, rate = 14, size = 0.6, life = { 0.5, 1 }, speed = { 0.5, 2 }, locked = false })
	-- how high its root sits over the point it's at: a `ground` style stands with its lowest part
	-- on the floor (+ its own `fly`); the others float at their old height
	local lift = (def.fly or 0) + 3 * s
	if def.ground then
		local low = math.huge
		for _, spec in def.parts do
			low = math.min(low, spec[3].Position.Y - spec[2].Y / 2)
		end
		lift = (I.floor - at.Y) - low * s + (def.fly or 0) + 0.05
	end
	h.lift = lift
	h.root = function(): CFrame
		return CFrame.new(h.pos + Vector3.new(0, h.lift, 0)) * CFrame.Angles(0, h.yaw, 0)
	end
	h.place = function(bob: number)
		local base = h.root() * CFrame.new(0, bob, 0)
		for _, e in h.parts do
			local off = e.off
			if e.role == "armR" and h.swing > 0 then
				off = CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(-h.swing * 1.6, 0, 0) * CFrame.new(0, -0.6 * s, 0) * off
			elseif e.role == "wingL" then
				off = CFrame.Angles(0, 0, math.sin(bob * 6) * 0.6) * off
			elseif e.role == "wingR" then
				off = CFrame.Angles(0, 0, -math.sin(bob * 6) * 0.6) * off
			elseif e.role == "legA" or e.role == "legB" then
				-- (the Monarchs' beasts and warriors: legs that stride as it moves, from the hip)
				local hip = off.Position + Vector3.new(0, e.p.Size.Y / 2, 0)
				local swing = math.sin(bob * 9) * 0.55 * (if e.role == "legA" then 1 else -1)
				off = CFrame.new(hip) * CFrame.Angles(swing, 0, 0) * CFrame.new(-hip) * off
			elseif e.role == "tail" then
				off = CFrame.Angles(0, math.sin(bob * 12) * 0.5, 0) * off
			elseif e.role == "thrust" and h.swing > 0 then
				-- a bite, a spear's thrust, an axe pushed forward: the part lunges ahead
				off = CFrame.new(0, -0.25 * h.swing * s, -1.4 * h.swing * s) * off
			end
			e.p.CFrame = base * off
		end
	end
	h.place(0)
	-- it rises out of a rune
	rune(I.ground(at), 5 * s, pal.glow, 1.2, 10)
	flash(at + Vector3.new(0, 3, 0), pal.glow, 9 * s, 0.6)
	burst(at + Vector3.new(0, 2, 0), { color = pal.glow, size = 1, life = { 0.5, 1 }, speed = { 6, 14 } }, 30)
	constructs[key] = h
	task.delay(seconds + 2.5, function()
		if constructs[key] == h then
			constructs[key] = nil
		end
	end)
	return h
end
local function moveConstruct(h: any, to: Vector3)
	h.move += 1
	local id = h.move
	local from = h.pos
	local d = to - from
	if Vector3.new(d.X, 0, d.Z).Magnitude > 0.3 then
		h.yaw = math.atan2(-d.X, -d.Z)
	end
	task.spawn(function()
		for k = 1, 9 do
			if h.move ~= id or not h.alive then
				return
			end
			h.pos = from:Lerp(to, k / 9)
			h.place(math.sin(k / 9 * math.pi) * 0.35)
			task.wait(0.05)
		end
	end)
end
local function dissolve(h: any, I: any)
	h.alive = false
	for _, e in h.parts do
		tween(e.p, 0.6, { Transparency = 1, Size = e.p.Size * 0.6 })
	end
	local at = h.root().Position
	burst(at, { color = I.pal.glow, size = 1.2, life = { 0.6, 1.2 }, speed = { 3, 9 }, accel = Vector3.new(0, 6, 0) }, 40)
	flash(at, I.pal.glow, 10, 0.5)
end

-- ── the effects, one per ability ──
local E: { [string]: (any, any) -> () } = {}
SkillFx.EFFECTS = E

local STONE = Enum.Material.Slate
local ICE = Enum.Material.Ice

-- FIGHTER
E.cleave = function(_d, I)
	local cf = CFrame.lookAt(I.at, I.at + I.dir) * CFrame.new(0, 0.2, -1.5)
	crescent(cf * CFrame.Angles(0, 0, math.rad(-18)), 8, I.pal.glow, 0.28, 8, 1.1)
	crescent(cf * CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(12)), 6.5, I.pal.core, 0.22, 6, 0.6)
	burst(I.at + I.dir * 6, { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.2, 0.5 }, speed = { 10, 20 }, spread = 60 }, 18)
	sound(SLASH, I.at, 0.7, 0.8)
end
E.rising_cut = function(_d, I)
	local cf = CFrame.lookAt(I.at, I.at + I.dir) * CFrame.new(0, 0, -3) * CFrame.Angles(0, 0, math.rad(90))
	crescent(cf * CFrame.Angles(math.rad(-20), 0, 0), 6, I.pal.glow, 0.35, 8, 1)
	for k = 0, 2 do
		slash(I.ground(I.at + I.dir * (3 + k * 3)), I.at + I.dir * (4 + k * 3) + Vector3.new(0, 7, 0), I.pal.core, 0.6, 0.35, 0)
	end
	chunks(I.ground(I.at + I.dir * 5), 6, Color3.fromRGB(110, 100, 90), STONE, 6, 0.8)
	burst(I.ground(I.at + I.dir * 5), { tex = SMOKE, color = Color3.fromRGB(170, 160, 150), light = 0, size = NumberSequence.new(2, 5), life = { 0.5, 0.9 }, speed = { 4, 8 }, transp = NumberSequence.new(0.4, 1) }, 10)
	sound(SLASH, I.at, 0.7, 1.1)
end
local function dashTrail(I: any, from: Vector3, to: Vector3, color: Color3, n: number)
	local look = flat(to - from)
	for k = 1, n do
		local p = from:Lerp(to, k / (n + 1))
		ghost(CFrame.lookAt(p, p + look), color, 0.35 + k * 0.08)
	end
	for k = -1, 1 do
		local o = look:Cross(Vector3.yAxis) * k * 1.4 + Vector3.new(0, k * 0.6, 0)
		slash(from + o, to + o, color, 0.25, 0.35, 0)
	end
end
E.shoulder_charge = function(d, I)
	local from = v3(d.from, I.at)
	dashTrail(I, from, I.to, I.pal.glow, 3)
	burst(I.ground(from), { tex = SMOKE, color = Color3.fromRGB(180, 170, 160), light = 0, size = NumberSequence.new(2, 6), life = { 0.5, 1 }, speed = { 5, 10 }, transp = NumberSequence.new(0.4, 1) }, 14)
	disc(I.ground(I.to), 8, I.pal.glow, 0.35)
	for _, t in I.targets do
		flash(t, I.pal.glow, 5, 0.3, false)
	end
	shake(I.to, 0.8, 50)
	sound(THUD, I.to, 0.8, 0.8)
end
E.leap_strike = function(d, I)
	local from = v3(d.from, I.at)
	-- the arc through the air
	for k = 1, 6 do
		local t = k / 7
		local p = from:Lerp(I.to, t) + Vector3.new(0, math.sin(t * math.pi) * 12, 0)
		ghost(CFrame.lookAt(p, p + I.dir), I.pal.glow, 0.25 + k * 0.05, 0.5)
	end
	task.delay(0.15, function()
		local g = I.ground(I.to)
		disc(g, (I.radius or 11) + 2, I.pal.core, 0.5, 0.5)
		ring(g, 1, I.radius or 11, I.pal.glow, 0.45, 12)
		chunks(g, 10, I.pal.dark, STONE, 10, 1.1)
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			spike(g + Vector3.new(math.cos(a) * 3, 0, math.sin(a) * 3), 3.5, 1.1, I.pal.dark, STONE, 0.5, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.6, 0.02 * k)
		end
		flash(g + Vector3.new(0, 1, 0), I.pal.glow, 10, 0.35)
		shake(g, 1.6, 70)
		sound(THUD, g, 1, 0.6)
	end)
end
E.slam = function(_d, I)
	local g = I.ground(I.at)
	disc(g, 18, I.pal.core, 0.6, 0.8)
	ring(g, 2, 17, I.pal.glow, 0.5, 16, 0.8)
	chunks(g, 12, I.pal.dark, STONE, 14, 1.2)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * 7, 0, math.sin(a) * 7), 3, 1.2, I.pal.dark, STONE, 0.4, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.5, 0.03 * k)
	end
	burst(g, { tex = SMOKE, color = Color3.fromRGB(170, 160, 150), light = 0, size = NumberSequence.new(3, 7), life = { 0.6, 1.2 }, speed = { 8, 16 }, spread = 80, transp = NumberSequence.new(0.4, 1) }, 18)
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 10, 0.4)
	shake(I.at, 1.6, 80)
	sound(THUD, I.at, 1, 0.5)
end
local function spinZone(I: any, n: number, radius: number, colorA: Color3, colorB: Color3)
	orbit(I.caster, n, radius, 3, colorA, I.duration, { size = Vector3.new(0.25, 0.2, radius * 0.55), speed = 11 })
	orbit(I.caster, math.max(2, math.floor(n / 2)), radius * 0.6, 2, colorB, I.duration, { size = Vector3.new(0.2, 0.15, radius * 0.4), speed = -14 })
	local steps = math.floor(I.duration / 0.5)
	for k = 0, steps - 1 do
		task.delay(k * 0.5, function()
			local c = I.caster()
			disc(I.ground(c), radius, colorB, 0.4, 0.2)
			burst(c, { tex = SPARKS, color = colorA, size = 0.4, life = { 0.2, 0.4 }, speed = { 12, 22 }, spread = 20, dirn = Enum.NormalId.Front }, 8)
			sound(SLASH, c, 0.35, 1 + k * 0.05)
		end)
	end
end
E.whirlwind = function(_d, I)
	spinZone(I, 6, 9, I.pal.glow, I.pal.core)
end
E.iron_resolve = function(_d, I)
	bubble(I.at, 8, I.pal.glow, I.duration * 0.8, Enum.Material.ForceField)
	ghost(CFrame.lookAt(I.at, I.at + I.dir), Color3.fromRGB(200, 205, 215), 0.8, 0.3, Enum.Material.Metal)
	burst(I.at, { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.3, 0.6 }, speed = { 6, 12 } }, 20)
	ring(I.ground(I.at), 1, 7, I.pal.glow, 0.4, 10)
	sound(THUD, I.at, 0.6, 1.2)
end
local function aura(at: Vector3, color: Color3, seconds: number, n: number)
	local holder = part({ Size = Vector3.new(2, 4, 2), CFrame = CFrame.new(at), Transparency = 1 }, seconds + 1.5)
	local pe = emitter(holder, { tex = FIRE, color = color, size = NumberSequence.new(1.2, 0), life = { 0.4, 0.8 }, speed = { 2, 5 }, rate = n, spread = 15, accel = Vector3.new(0, 4, 0) })
	task.delay(seconds, function()
		pe.Enabled = false
	end)
end
E.war_cry = function(d, I)
	local mouth = I.at + Vector3.new(0, 1.5, 0)
	for k = 0, 2 do
		task.delay(k * 0.12, function()
			ring(mouth, 1, 10 + k * 8, I.pal.glow, 0.5, 12, 0.4)
		end)
	end
	disc(I.ground(I.at), I.radius, Color3.fromRGB(255, 120, 60), 0.6)
	for i, a in d.allies or {} do
		if i <= 6 then
			aura(v3(a), Color3.fromRGB(255, 140, 60), math.min(I.duration, 4), 14)
		end
	end
	shake(I.at, 0.8, 40)
	sound(PING, I.at, 0.8, 0.4)
end
E.earthsplitter = function(_d, I)
	local from = I.ground(I.at + I.dir * 3)
	local len = (I.to - I.at).Magnitude
	local n = Q(12)
	for k = 0, n - 1 do
		local p = from + I.dir * (len * k / n) + I.right * (math.random() - 0.5) * 2
		spike(p, 4 + math.random() * 3, 1.6 + math.random(), I.pal.dark, STONE, 0.7, I.right * (math.random() - 0.5) * 0.8, k * 0.035)
		if k % 3 == 0 then
			task.delay(k * 0.035, function()
				burst(p, { tex = SMOKE, color = Color3.fromRGB(160, 140, 120), light = 0, size = NumberSequence.new(2, 5), life = { 0.5, 1 }, speed = { 4, 8 }, transp = NumberSequence.new(0.4, 1) }, 6)
			end)
		end
	end
	local crack = part({ Size = Vector3.new(0.8, 0.1, len), CFrame = CFrame.lookAt(from + I.dir * len / 2, from + I.dir * len), Color = I.pal.glow, Transparency = 0.1 }, 1.6)
	tween(crack, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	shake(I.at, 2.2, 90)
	sound(THUD, I.at, 1, 0.45)
end
E.bladestorm = function(_d, I)
	spinZone(I, 10, 13, I.pal.glow, Color3.fromRGB(255, 240, 220))
	local holder = areaEmitter(I.at, Vector3.new(4, 4, 4), { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.3, 0.6 }, speed = { 14, 26 }, rate = 40 }, I.duration)
	task.spawn(function()
		for _ = 1, math.floor(I.duration * 10) do
			holder.CFrame = CFrame.new(I.caster())
			task.wait(0.1)
		end
	end)
	shake(I.at, 1.2, 50)
end

-- MAGE
E.mana_bolt = function(_d, I)
	projectile(I.at + Vector3.new(0, 1.5, 0), I.to + Vector3.new(0, 0.5, 0), I.pal.core, I.pal.glow, 1.2, 140, function()
		flash(I.to, I.pal.glow, 7, 0.35)
		burst(I.to, { color = I.pal.glow, size = 0.7, life = { 0.3, 0.6 }, speed = { 6, 14 } }, 18)
	end)
	sound(PING, I.at, 0.5, 1.4)
end
E.flame_lance = function(_d, I)
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir * 2
	lance(a, I.to + Vector3.new(0, 1.5, 0), I.pal.core, I.pal.glow, 2.2, 0.5)
	local holder = part({ Size = Vector3.new(1.5, 1.5, (I.to - a).Magnitude), CFrame = CFrame.lookAt((a + I.to) / 2, I.to), Transparency = 1 }, 1.4)
	emit(emitter(holder, { tex = FIRE, color = I.pal.core, size = NumberSequence.new(1.6, 0), life = { 0.4, 0.8 }, speed = { 1, 3 }, accel = Vector3.new(0, 5, 0) }), 40)
	for _, t in I.targets do
		flash(t, I.pal.glow, 6, 0.4, false)
	end
	sound(LUNGE, I.at, 0.6, 0.7)
end
local function blinkFx(I: any, from: Vector3, to: Vector3, color: Color3, glow: Color3)
	ghost(CFrame.lookAt(from, from + I.dir), color, 0.5, 0.2)
	flash(from, glow, 6, 0.3, false)
	flash(to, glow, 7, 0.35)
	for _, p in { from, to } do
		local slit = part({ Size = Vector3.new(0.3, 7, 0.3), CFrame = CFrame.new(p), Color = glow, Transparency = 0 }, 0.45)
		tween(slit, 0.35, { Size = Vector3.new(0.05, 10, 0.05), Transparency = 1 })
		burst(p, { color = glow, size = 0.6, life = { 0.3, 0.6 }, speed = { 4, 10 } }, 16)
	end
	slash(from, to, glow, 0.15, 0.25, 0)
	sound(PING, to, 0.5, 1.8)
end
E.arcane_step = function(d, I)
	local from = v3(d.from, I.at)
	blinkFx(I, from, I.to, I.pal.core, I.pal.glow)
	rune(I.ground(I.to), I.radius or 8, I.pal.glow, 0.5, 10)
	ring(I.ground(I.to), 1, I.radius or 8, I.pal.core, 0.35, 10)
end
E.frost_nova = function(_d, I)
	local g = I.ground(I.at)
	disc(g, (I.radius or 19) + 1, I.pal.core, 0.7, 1.1, ICE)
	ring(g, 2, I.radius or 19, I.pal.glow, 0.6, 16, 0.6)
	for k = 0, Q(12) - 1 do
		local a = k / 12 * math.pi * 2
		local r = 5 + (k % 3) * 3
		spike(g + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 3 + (k % 2) * 1.5, 0.8, I.pal.glow, ICE, 0.9, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.45, 0.02 * k)
	end
	burst(I.at, { tex = SMOKE, color = I.pal.glow, light = 0.3, size = NumberSequence.new(2, 6), life = { 0.6, 1.2 }, speed = { 8, 14 }, spread = 90, transp = NumberSequence.new(0.3, 1) }, 18)
	flash(I.at, I.pal.glow, 12, 0.45)
	shake(I.at, 0.7, 50)
	sound(PING, I.at, 0.7, 0.6)
end
local function chainFx(I: any, from: Vector3, list: { Vector3 }, color: Color3, glow: Color3, width: number)
	local prev = from
	for i, t in list do
		local a, b = prev, t
		task.delay((i - 1) * 0.06, function()
			zigzag(a, b, glow, width, 0.25)
			zigzag(a, b, color, width * 0.5, 0.35, nil, 2.4)
			flash(b, glow, 5, 0.25, i <= 3)
			burst(b, { tex = SPARKS, color = glow, size = 0.4, life = { 0.15, 0.35 }, speed = { 10, 20 } }, 8)
		end)
		prev = t
	end
end
E.chain_lightning = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	chainFx(I, I.at + Vector3.new(0, 1.5, 0) + I.dir * 1.5, list, I.pal.core, I.pal.glow, 0.45)
	sound(PING, I.at, 0.6, 2)
end
E.mana_shield = function(d, I)
	-- panes of mana orbit you for the duration
	orbit(I.caster, 4, 3.2, 1.5, I.pal.core, I.duration, { size = Vector3.new(2.4, 3.2, 0.15), material = Enum.Material.ForceField, transparency = 0.1, speed = 2.5 })
	for i, a in d.allies or {} do
		if i <= 6 then
			bubble(v3(a), 7, I.pal.glow, 0.6)
		end
	end
	ring(I.ground(I.at), 1, I.radius or 14, I.pal.glow, 0.5, 12)
	sound(PING, I.at, 0.5, 1.1)
end
E.meteor = function(_d, I)
	local g = I.ground(I.to)
	local def = I.def
	local delay = def.delay or 1.1
	local sky = g + Vector3.new(-30, 90, -18)
	-- the telegraph on the ground
	disc(g, (I.radius or 20) * 0.7, I.pal.core, delay, 0.15)
	rune(g, (I.radius or 20) * 0.55, I.pal.glow, delay, 10)
	local rock = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 7, CFrame = CFrame.new(sky), Color = I.pal.dark, Material = Enum.Material.Basalt }, delay + 0.4)
	local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 9, CFrame = CFrame.new(sky), Color = I.pal.core, Transparency = 0.35 }, delay + 0.4)
	light(shell, I.pal.glow, 40, 5)
	emitter(shell, { tex = FIRE, color = I.pal.core, size = NumberSequence.new(6, 1), life = { 0.4, 0.8 }, speed = { 1, 3 }, rate = 60 })
	emitter(rock, { tex = SMOKE, color = Color3.fromRGB(80, 60, 50), light = 0, size = NumberSequence.new(4, 9), life = { 0.8, 1.4 }, speed = { 0, 1 }, rate = 25, transp = NumberSequence.new(0.3, 1) })
	tween(rock, delay, { CFrame = CFrame.new(g + Vector3.new(0, 2, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(shell, delay, { CFrame = CFrame.new(g + Vector3.new(0, 2, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(delay, function()
		flash(g + Vector3.new(0, 3, 0), I.pal.glow, (I.radius or 20) * 1.4, 0.7)
		disc(g, (I.radius or 20) + 4, I.pal.core, 0.8, 1.2)
		ring(g, 3, (I.radius or 20) + 2, I.pal.glow, 0.7, 18, 1)
		chunks(g, 14, I.pal.dark, Enum.Material.Basalt, (I.radius or 20), 1.5)
		burst(g + Vector3.new(0, 2, 0), { tex = FIRE, color = I.pal.core, size = NumberSequence.new(5, 1), life = { 0.6, 1.2 }, speed = { 18, 32 }, spread = 70 }, 40)
		burst(g, { tex = SMOKE, color = Color3.fromRGB(90, 70, 60), light = 0, size = NumberSequence.new(6, 12), life = { 1.2, 2 }, speed = { 6, 12 }, spread = 80, transp = NumberSequence.new(0.3, 1) }, 18)
		local scorch = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, (I.radius or 20) * 1.3, (I.radius or 20) * 1.3), CFrame = CFrame.new(g) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(30, 22, 18), Material = Enum.Material.Slate, Transparency = 0.2 }, 6)
		tween(scorch, 2.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 3)
		shake(g, 3, 140)
		sound(THUD, g, 1, 0.35)
	end)
end
E.arcane_guardian = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	buildConstruct(key, d.style or "knight", I.to, I, I.duration)
	sound(PING, I.to, 0.7, 0.5)
end
E.cataclysm = function(_d, I)
	local g = I.ground(I.to)
	local def = I.def
	local delay = def.delay or 1.6
	local r = I.radius or 30
	-- runes in the sky over the spot, and on the ground
	local sky = g + Vector3.new(0, 45, 0)
	rune(g, r * 0.8, I.pal.glow, delay + 0.3, 16)
	for k = 0, Q(10) - 1 do
		local a = k / 10 * math.pi * 2
		local p = part({ Size = Vector3.new(r * 0.5, 0.3, 0.6), CFrame = CFrame.new(sky + Vector3.new(math.cos(a) * r * 0.7, 0, math.sin(a) * r * 0.7)) * CFrame.Angles(0, -a, 0), Color = I.pal.glow, Transparency = 1 }, delay + 1)
		tween(p, 0.4, { Transparency = 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, k * 0.05)
		tween(p, 0.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, delay)
	end
	-- beams falling inward
	for k = 0, Q(6) - 1 do
		local a = k / 6 * math.pi * 2
		local top = sky + Vector3.new(math.cos(a) * r * 0.7, 0, math.sin(a) * r * 0.7)
		local bottom = g + Vector3.new(math.cos(a) * r * 0.25, 0, math.sin(a) * r * 0.25)
		task.delay(delay * 0.55 + k * 0.06, function()
			lance(top, bottom, I.pal.core, I.pal.glow, 1.6, 0.4)
		end)
	end
	task.delay(delay, function()
		pillar(g, r * 0.5, 60, I.pal.glow, 0.9)
		flash(g + Vector3.new(0, 4, 0), I.pal.glow, r * 1.5, 0.8)
		disc(g, r + 6, I.pal.core, 0.9, 1.4)
		ring(g, 4, r + 4, I.pal.glow, 0.8, 20, 1.2)
		chunks(g, 12, Color3.fromRGB(70, 70, 90), STONE, r, 1.4)
		burst(g + Vector3.new(0, 3, 0), { color = I.pal.glow, size = 2, life = { 0.8, 1.5 }, speed = { 20, 40 }, spread = 80 }, 50)
		shake(g, 3.5, 180)
		sound(THUD, g, 1, 0.3)
	end)
end

-- ASSASSIN
E.blade_flurry = function(d, I)
	local to = I.to
	for k = 0, (d.hits or 6) - 1 do
		task.delay(k * 0.06, function()
			local o = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 4
			slash(to + o + Vector3.new(0, 1, 0), to - o, if k % 2 == 0 then I.pal.glow else Color3.fromRGB(200, 170, 255), 0.4, 0.22)
			if k % 2 == 0 then
				burst(to, { tex = SPARKS, color = I.pal.glow, size = 0.35, life = { 0.15, 0.3 }, speed = { 8, 16 } }, 6)
			end
		end)
	end
	sound(SLASH, to, 0.6, 1.3)
end
E.fan_of_knives = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	for _, t in list do
		local a = I.at + Vector3.new(0, 1.2, 0)
		projectile(a, t, Color3.fromRGB(220, 225, 235), I.pal.glow, 0.35, 160, function()
			burst(t, { tex = SPARKS, color = I.pal.glow, size = 0.35, life = { 0.15, 0.3 }, speed = { 8, 14 } }, 6)
		end, { shape = Vector3.new(0.25, 0.08, 1.4), material = Enum.Material.Metal, trail = 0.15, rate = 10, spin = CFrame.Angles(0, 0, math.rad(720)) })
	end
	sound(LUNGE, I.at, 0.6, 1.5)
end
E.shadow_step = function(d, I)
	local from = v3(d.from, I.at)
	dashTrail(I, from, I.to, I.pal.core, 4)
	flash(from, I.pal.dark, 5, 0.35, false)
	burst(from, { tex = SMOKE, color = I.pal.core, light = 0.2, size = NumberSequence.new(2, 4), life = { 0.4, 0.8 }, speed = { 2, 5 }, transp = NumberSequence.new(0.3, 1) }, 12)
	local target = v3(d.target, I.to)
	slash(target + Vector3.new(-2, 2, 0), target + Vector3.new(2, -1, 0), I.pal.glow, 0.5, 0.3)
	flash(I.to, I.pal.glow, 6, 0.35)
	sound(LUNGE, I.to, 0.6, 1.2)
end
E.smoke_bomb = function(d, I)
	local from = v3(d.from, I.at)
	local holder = areaEmitter(I.ground(from) + Vector3.new(0, 2, 0), Vector3.new(I.radius or 12, 2, I.radius or 12), { tex = SMOKE, color = Color3.fromRGB(120, 120, 130), light = 0, size = NumberSequence.new(4, 8), life = { 1.5, 2.5 }, speed = { 1, 3 }, rate = 30, transp = NumberSequence.new(0.2, 1) }, 3)
	local _ = holder
	burst(from, { tex = SMOKE, color = Color3.fromRGB(140, 140, 150), light = 0, size = NumberSequence.new(4, 9), life = { 1, 1.8 }, speed = { 6, 12 }, transp = NumberSequence.new(0.2, 1) }, 24)
	flash(from, WHITE, 6, 0.2, false)
	blinkFx(I, from, I.to, Color3.fromRGB(120, 120, 130), Color3.fromRGB(200, 200, 210))
	sound(THUD, from, 0.6, 1.4)
end
E.venom_mist = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius or 12
	areaEmitter(g + Vector3.new(0, 1.5, 0), Vector3.new(r * 1.6, 2, r * 1.6), { tex = SMOKE, color = I.pal.core, light = 0.3, size = NumberSequence.new(3, 7), life = { 1.2, 2 }, speed = { 0.5, 2 }, rate = 26, transp = NumberSequence.new(0.35, 1), accel = Vector3.new(0, 1, 0) }, I.duration)
	areaEmitter(g + Vector3.new(0, 0.5, 0), Vector3.new(r * 1.4, 1, r * 1.4), { tex = SPARKLE, color = I.pal.glow, size = 0.5, life = { 0.6, 1.2 }, speed = { 1, 3 }, rate = 12, accel = Vector3.new(0, 3, 0) }, I.duration)
	rune(g, r, I.pal.core, I.duration, 10)
	sound(PING, g, 0.4, 0.8)
end
E.crippling_strike = function(d, I)
	for k = 0, (d.hits or 2) - 1 do
		task.delay(k * 0.1, function()
			slash(I.to + Vector3.new(-2.5, -1 + k * 0.4, -1), I.to + Vector3.new(2.5, -1.8 + k * 0.4, 1), I.pal.glow, 0.5, 0.3, 0)
		end)
	end
	rune(I.ground(I.to), 3, Color3.fromRGB(170, 120, 255), 1.5, 8)
	burst(I.to, { tex = SPARKS, color = I.pal.glow, size = 0.4, life = { 0.2, 0.4 }, speed = { 8, 14 } }, 10)
	sound(SLASH, I.to, 0.6, 0.9)
end
E.assassinate = function(d, I)
	local from = v3(d.from, I.at)
	blinkFx(I, from, I.to, I.pal.core, I.pal.glow)
	local target = v3(d.target, I.to)
	task.delay(0.12, function()
		local cf = CFrame.lookAt(target, target + I.dir) * CFrame.Angles(0, 0, math.rad(35))
		crescent(cf, 4, WHITE, 0.4, 9, 1.2)
		slash(target + Vector3.new(-4, 3, 0), target + Vector3.new(4, -2, 0), I.pal.glow, 1, 0.45, 20)
		flash(target, I.pal.glow, 9, 0.4)
		burst(target, { tex = SPARKS, color = WHITE, size = 0.6, life = { 0.2, 0.5 }, speed = { 14, 26 } }, 20)
		shake(target, 1, 40)
		sound(SLASH, target, 0.9, 0.7)
	end)
end
E.afterimage = function(_d, I)
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2
		local p = I.at + Vector3.new(math.cos(a) * 3, 0, math.sin(a) * 3)
		ghost(CFrame.lookAt(p, p + I.dir), I.pal.core, 1 + k * 0.2, 0.35)
	end
	orbit(I.caster, 3, 2.6, 2, I.pal.glow, I.duration, { size = Vector3.new(0.2, 0.2, 1.6), speed = 8 })
	burst(I.at, { color = I.pal.glow, size = 0.6, life = { 0.4, 0.8 }, speed = { 3, 7 } }, 16)
	sound(PING, I.at, 0.4, 1.6)
end
E.phantom_dance = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	for i, t in list do
		task.delay((i - 1) * 0.12, function()
			local a = math.random() * math.pi * 2
			local off = Vector3.new(math.cos(a), 0, math.sin(a)) * 3
			ghost(CFrame.lookAt(t + off, t), I.pal.core, 0.6, 0.2)
			slash(t + off + Vector3.new(0, 2, 0), t - off - Vector3.new(0, 1, 0), I.pal.glow, 0.6, 0.3)
			flash(t, I.pal.glow, 5, 0.3, i <= 2)
			sound(SLASH, t, 0.5, 1.1 + i * 0.05)
		end)
	end
	ring(I.ground(I.at), 1, I.range or 30, I.pal.core, 0.6, 14)
	shake(I.at, 1, 50)
end
E.silent_verdict = function(_d, I)
	local delay = I.def.delay or 0.5
	-- the street goes quiet: a dark hush around the target, then one white cut
	local hush = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 30, CFrame = CFrame.new(I.to), Color = Color3.fromRGB(10, 6, 20), Material = Enum.Material.ForceField, Transparency = 1 }, delay + 1)
	tween(hush, delay * 0.8, { Transparency = 0.2, Size = Vector3.one * 16 })
	tween(hush, 0.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, delay)
	task.delay(delay, function()
		local a = I.to - I.right * 9 + Vector3.new(0, 4, 0)
		local b = I.to + I.right * 9 - Vector3.new(0, 2, 0)
		lance(a, b, I.pal.glow, WHITE, 0.9, 0.5)
		crescent(CFrame.lookAt(I.to, I.to + I.dir) * CFrame.Angles(0, 0, math.rad(-25)), 6, WHITE, 0.45, 9, 1.4)
		flash(I.to, WHITE, 14, 0.5)
		burst(I.to, { tex = SPARKS, color = WHITE, size = 0.7, life = { 0.3, 0.6 }, speed = { 20, 34 } }, 26)
		shake(I.to, 2, 70)
		sound(SLASH, I.to, 1, 0.5)
	end)
end

-- TANKER
E.shield_bash = function(_d, I)
	local front = I.at + I.dir * 3.5
	local plate = part({ Size = Vector3.new(4, 4.5, 0.4), CFrame = CFrame.lookAt(front, front + I.dir), Color = I.pal.glow, Material = Enum.Material.ForceField, Transparency = 0.1 }, 0.5)
	tween(plate, 0.4, { CFrame = CFrame.lookAt(front + I.dir * 3, front + I.dir * 4), Transparency = 1 })
	flash(front, WHITE, 7, 0.3)
	ring(I.ground(front), 1, 7, I.pal.glow, 0.35, 10)
	burst(front, { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.2, 0.4 }, speed = { 10, 18 }, spread = 50, dirn = Enum.NormalId.Front }, 14)
	shake(I.at, 1, 40)
	sound(THUD, front, 0.9, 0.9)
end
local function tauntWave(I: any, at: Vector3, radius: number)
	local g = I.ground(at)
	ring(g, 2, radius, Color3.fromRGB(255, 70, 60), 0.8, 18, 0.7)
	disc(g, radius * 0.6, Color3.fromRGB(255, 90, 70), 0.6, 0.2)
	flash(at + Vector3.new(0, 3, 0), Color3.fromRGB(255, 80, 60), 9, 0.5)
	for _, t in I.targets do
		local mark = part({ Size = Vector3.new(0.5, 1.6, 0.5), CFrame = CFrame.new(t + Vector3.new(0, 4, 0)), Color = Color3.fromRGB(255, 60, 50), Transparency = 0.1 }, 1.6)
		tween(mark, 1.4, { Transparency = 1, CFrame = CFrame.new(t + Vector3.new(0, 6, 0)) })
	end
end
E.rampart_slam = function(_d, I)
	local g = I.ground(I.to)
	disc(g, (I.radius or 10) + 1, I.pal.core, 0.5, 0.6)
	chunks(g, 8, I.pal.dark, STONE, 8, 1)
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * 4, 0, math.sin(a) * 4), 2.6, 1.3, I.pal.dark, STONE, 0.5, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.4, 0.02 * k)
	end
	tauntWave(I, I.to, I.radius or 10)
	shake(I.to, 1.4, 60)
	sound(THUD, I.to, 1, 0.6)
end
E.bulwark_charge = function(d, I)
	local from = v3(d.from, I.at)
	local look = flat(I.to - from)
	local plate = part({ Size = Vector3.new(5, 5, 0.4), CFrame = CFrame.lookAt(from + look * 3, from + look * 4), Color = I.pal.glow, Material = Enum.Material.ForceField, Transparency = 0.1 }, 0.9)
	tween(plate, 0.25, { CFrame = CFrame.lookAt(I.to + look * 3, I.to + look * 4) }, Enum.EasingStyle.Linear)
	tween(plate, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.3)
	dashTrail(I, from, I.to, I.pal.core, 2)
	burst(I.ground(from), { tex = SMOKE, color = Color3.fromRGB(170, 165, 160), light = 0, size = NumberSequence.new(2, 6), life = { 0.5, 1 }, speed = { 5, 10 }, transp = NumberSequence.new(0.4, 1) }, 12)
	flash(I.to + look * 3, WHITE, 7, 0.3)
	shake(I.to, 1.2, 50)
	sound(THUD, I.to, 1, 0.7)
end
E.provoke = function(_d, I)
	tauntWave(I, I.at, I.radius or 45)
	shake(I.at, 0.6, 40)
	sound(PING, I.at, 0.7, 0.5)
end
E.hold_the_line = function(_d, I)
	local g = I.ground(I.at)
	disc(g, 14, I.pal.core, 0.5, 0.7)
	chunks(g, 8, I.pal.dark, STONE, 12, 1)
	tauntWave(I, I.at, I.radius or 30)
	bubble(I.at, 7, Color3.fromRGB(255, 160, 120), 1.5)
	shake(I.at, 1.6, 70)
	sound(THUD, I.at, 1, 0.5)
end
E.shield_wall = function(d, I)
	-- a row of shields in front of you
	for k = -2, 2 do
		local p = I.at + I.dir * 4 + I.right * k * 2.6
		local s = part({ Size = Vector3.new(2.6, 5, 0.3), CFrame = CFrame.lookAt(I.ground(p) + Vector3.new(0, -2, 0), I.ground(p) + Vector3.new(0, -2, 0) + I.dir), Color = I.pal.glow, Material = Enum.Material.ForceField, Transparency = 0.1 }, I.duration + 1)
		tween(s, 0.25, { CFrame = CFrame.lookAt(I.ground(p) + Vector3.new(0, 2.6, 0), I.ground(p) + Vector3.new(0, 2.6, 0) + I.dir) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.04 * (k + 2))
		tween(s, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
	end
	for i, a in d.allies or {} do
		if i <= 6 then
			bubble(v3(a), 6.5, I.pal.glow, 0.5)
		end
	end
	sound(THUD, I.at, 0.8, 1)
end
local function tethers(I: any, list: { any }, color: Color3)
	for i, a in list do
		if i <= 6 then
			local p = v3(a)
			if (p - I.at).Magnitude > 1 then
				lance(I.at + Vector3.new(0, 1, 0), p + Vector3.new(0, 1, 0), color, WHITE, 0.4, 0.8)
			end
			bubble(p, 7, color, 1)
		end
	end
end
E.guardian_oath = function(d, I)
	tethers(I, d.allies or {}, I.pal.core)
	pillar(I.ground(I.at), 3, 20, I.pal.glow, 1)
	ring(I.ground(I.at), 1, I.radius or 28, I.pal.glow, 0.6, 14)
	sound(PING, I.at, 0.6, 0.7)
end
E.bastion = function(_d, I)
	local g = I.ground(I.at)
	for k = 0, Q(8) - 1 do
		local a = k / 8 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * 9, 0, math.sin(a) * 9), 7, 2.6, I.pal.dark, STONE, I.duration * 0.6, nil, 0.04 * k)
	end
	disc(g, 24, I.pal.core, 0.7, 0.9)
	chunks(g, 12, I.pal.dark, STONE, 18, 1.4)
	tauntWave(I, I.at, I.radius or 60)
	bubble(I.at, 9, Color3.fromRGB(255, 150, 110), I.duration * 0.6)
	shake(I.at, 2.6, 110)
	sound(THUD, I.at, 1, 0.35)
end
E.aegis = function(d, I)
	local r = I.radius or 26
	local dome = bubble(I.at, r * 2, I.pal.glow, I.duration, Enum.Material.ForceField)
	light(dome, I.pal.glow, r * 1.5, 1.5)
	ring(I.ground(I.at), r * 0.3, r, I.pal.core, 0.7, 20, 1)
	rune(I.ground(I.at), r * 0.92, I.pal.glow, I.duration, 18)
	for i, a in d.allies or {} do
		if i <= 6 then
			burst(v3(a), { color = I.pal.glow, size = 0.7, life = { 0.6, 1.2 }, speed = { 2, 5 }, accel = Vector3.new(0, 4, 0) }, 14)
		end
	end
	shake(I.at, 1, 60)
	sound(PING, I.at, 0.8, 0.45)
end

-- RANGER
local function arrow(a: Vector3, b: Vector3, color: Color3, glow: Color3, speed: number, onLand: (() -> ())?)
	return projectile(a, b, color, glow, 0.3, speed, onLand, { shape = Vector3.new(0.18, 0.18, 3), trail = 0.18, rate = 20 })
end
E.piercing_arrow = function(_d, I)
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir * 1.5
	local b = I.to + Vector3.new(0, 1.5, 0)
	arrow(a, b, I.pal.glow, Color3.fromRGB(190, 255, 190), 260)
	lance(a, b, Color3.fromRGB(170, 255, 170), WHITE, 0.6, 0.45)
	for _, t in I.targets do
		flash(t, Color3.fromRGB(200, 255, 200), 4, 0.25, false)
	end
	sound(LUNGE, I.at, 0.6, 1.6)
end
E.multishot = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	for i, t in list do
		task.delay((i - 1) * 0.04, function()
			arrow(I.at + Vector3.new(0, 1.5, 0), t, I.pal.glow, Color3.fromRGB(190, 255, 190), 180, function()
				flash(t, Color3.fromRGB(200, 255, 200), 3.5, 0.25, false)
			end)
		end)
	end
	sound(LUNGE, I.at, 0.6, 1.4)
end
E.backstep_shot = function(d, I)
	local from = v3(d.from, I.at)
	burst(I.ground(from), { tex = SMOKE, color = Color3.fromRGB(180, 200, 190), light = 0, size = NumberSequence.new(2, 5), life = { 0.4, 0.8 }, speed = { 4, 8 }, transp = NumberSequence.new(0.4, 1) }, 12)
	ghost(CFrame.lookAt(from, from + I.dir), I.pal.core, 0.4)
	for k = -1, 1 do
		slash(from + I.right * k, I.to + I.right * k, I.pal.glow, 0.2, 0.3, 0)
	end
	local target = v3(d.target, I.to + I.dir * 40)
	task.delay(0.1, function()
		arrow(I.to + Vector3.new(0, 1.5, 0), target, I.pal.glow, WHITE, 220, function()
			flash(target, I.pal.glow, 4, 0.3, false)
		end)
	end)
	sound(LUNGE, I.to, 0.6, 1.3)
end
E.arrow_rain = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 15
	rune(c, r, Color3.fromRGB(190, 255, 190), I.duration, 10)
	local n = Q(22)
	for k = 1, n do
		task.delay((k / n) * I.duration, function()
			local a, rr = math.random() * math.pi * 2, math.sqrt(math.random()) * r
			local hit = c + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			local p = part({ Size = Vector3.new(0.15, 0.15, 3), CFrame = CFrame.lookAt(hit + Vector3.new(4, 34, 2), hit), Color = Color3.fromRGB(200, 255, 200) }, 0.5)
			tween(p, 0.22, { CFrame = CFrame.lookAt(hit + Vector3.new(0.3, 1.2, 0.15), hit) }, Enum.EasingStyle.Linear)
			tween(p, 0.2, { Transparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0.24)
			if k % 3 == 0 then
				task.delay(0.22, function()
					flash(hit + Vector3.new(0, 0.4, 0), Color3.fromRGB(200, 255, 200), 2.5, 0.2, false)
				end)
			end
		end)
	end
	sound(LUNGE, c, 0.6, 1.1)
end
E.snare_trap = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 9
	rune(c, r, I.pal.glow, I.duration, 12)
	ring(c, r * 0.3, r, I.pal.core, 0.4, 10)
	local steps = math.floor(I.duration / 1)
	for k = 0, steps - 1 do
		task.delay(k, function()
			disc(c, r, I.pal.core, 0.5, 0.15)
		end)
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		spike(c + Vector3.new(math.cos(a) * r * 0.8, 0, math.sin(a) * r * 0.8), 2.2, 0.35, I.pal.glow, Enum.Material.Neon, I.duration - 0.5, Vector3.new(-math.cos(a), 0, -math.sin(a)) * 0.6, 0.03 * k)
	end
	sound(PING, c, 0.5, 1.2)
end
local function explosion(at: Vector3, pal: any, radius: number, big: boolean?)
	flash(at, pal.glow, radius * 1.2, 0.45)
	disc(Vector3.new(at.X, at.Y - 1.5, at.Z), radius, pal.core, 0.45, 0.4)
	burst(at, { tex = FIRE, color = pal.core, size = NumberSequence.new(3, 0.5), life = { 0.3, 0.7 }, speed = { 10, 22 } }, if big then 36 else 22)
	burst(at, { tex = SMOKE, color = Color3.fromRGB(80, 70, 66), light = 0, size = NumberSequence.new(3, 6), life = { 0.8, 1.4 }, speed = { 4, 9 }, transp = NumberSequence.new(0.3, 1) }, 12)
	burst(at, { tex = SPARKS, color = pal.glow, size = 0.5, life = { 0.4, 0.8 }, speed = { 18, 30 } }, 16)
end
E.explosive_arrow = function(_d, I)
	local t = I.to
	arrow(I.at + Vector3.new(0, 1.5, 0), t, I.pal.core, I.pal.glow, 160, function()
		explosion(t, I.pal, (I.def.splash or 12) * 0.9, false)
		shake(t, 1.2, 60)
		sound(THUD, t, 0.9, 0.7)
	end)
	sound(LUNGE, I.at, 0.6, 1.2)
end
E.eagle_eye = function(_d, I)
	local head = I.at + Vector3.new(0, 1.6, 0)
	for k = 0, 2 do
		task.delay(k * 0.15, function()
			ring(head, 0.5, 3 + k, I.pal.glow, 0.5, 10, 0.2)
		end)
	end
	orbit(I.caster, 3, 2.2, 3, I.pal.core, I.duration, { size = Vector3.new(0.12, 0.12, 2.4), speed = 5, rise = 1 })
	burst(head, { color = I.pal.glow, size = 0.5, life = { 0.4, 0.8 }, speed = { 2, 5 } }, 14)
	sound(PING, I.at, 0.4, 1.9)
end
E.mana_hawk = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	buildConstruct(key, "hawk", I.at, I, I.duration)
	sound(PING, I.at, 0.6, 2.2)
end
E.skypierce = function(_d, I)
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir * 2
	local b = I.to + Vector3.new(0, 1.5, 0)
	flash(a, I.pal.glow, 8, 0.4)
	lance(a, b, I.pal.core, WHITE, 5, 0.9)
	for k = 1, Q(6) do
		local p = a:Lerp(b, k / 7)
		task.delay(k * 0.03, function()
			ring(p, 1, 6, I.pal.glow, 0.4, 10, 0.3)
		end)
	end
	for _, t in I.targets do
		flash(t, WHITE, 6, 0.3, false)
	end
	shake(I.at, 2.4, 100)
	sound(LUNGE, I.at, 1, 0.6)
end
E.starfall_volley = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 24
	rune(c, r, I.pal.glow, I.duration, 16)
	local n = Q(18)
	for k = 1, n do
		task.delay((k / n) * I.duration, function()
			local a, rr = math.random() * math.pi * 2, math.sqrt(math.random()) * r
			local hit = c + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			projectile(hit + Vector3.new(-10, 50, -6), hit, I.pal.core, I.pal.glow, 0.9, 140, if k % 2 == 0 then function()
				flash(hit + Vector3.new(0, 0.5, 0), I.pal.glow, 4, 0.3, false)
			end else nil)
		end)
	end
	shake(c, 1.4, 90)
	sound(PING, c, 0.7, 1.5)
end

-- HEALER
local function motes(at: Vector3, color: Color3, n: number)
	burst(at, { color = color, size = 0.6, life = { 0.8, 1.4 }, speed = { 2, 4 }, spread = 35, accel = Vector3.new(0, 3, 0) }, n)
end
E.mend = function(d, I)
	for i, hp in d.healed or {} do
		if i <= 6 then
			local p = v3(hp)
			flash(p + Vector3.new(0, 1, 0), I.pal.glow, 5, 0.5, i <= 2)
			motes(p, Color3.fromRGB(160, 255, 200), 22)
			ring(I.ground(p), 0.5, 3.5, Color3.fromRGB(160, 255, 200), 0.6, 8, 0.2)
		end
	end
	ring(I.ground(I.at), 1, I.radius or 22, I.pal.glow, 0.6, 12)
	sound(PING, I.at, 0.5, 1.3)
end
E.soothing_light = function(_d, I)
	orbit(I.caster, 6, 3, 3, Color3.fromRGB(190, 255, 220), I.duration, { size = Vector3.new(0.45, 0.45, 0.45), speed = 3, rise = 1.5 })
	local steps = math.floor(I.duration)
	for k = 0, steps - 1 do
		task.delay(k, function()
			motes(I.caster(), Color3.fromRGB(190, 255, 220), 10)
		end)
	end
	sound(PING, I.at, 0.4, 1.5)
end
E.purifying_wave = function(_d, I)
	local g = I.ground(I.at)
	ring(g, 1, I.radius or 16, I.pal.glow, 0.5, 16, 1.4)
	disc(g, I.radius or 16, I.pal.core, 0.5, 0.2)
	burst(I.at, { color = I.pal.glow, size = 0.8, life = { 0.5, 0.9 }, speed = { 14, 22 }, spread = 90 }, 26)
	flash(I.at, I.pal.glow, 9, 0.35)
	sound(PING, I.at, 0.6, 0.9)
end
E.sanctuary = function(_d, I)
	local r = I.radius or 26
	local dome = bubble(I.at, r * 2, Color3.fromRGB(140, 255, 210), I.duration, Enum.Material.ForceField)
	local _ = dome
	ring(I.ground(I.at), 1, r, Color3.fromRGB(140, 255, 210), 1)
	areaEmitter(I.ground(I.at) + Vector3.new(0, 1, 0), Vector3.new(r * 1.4, 1, r * 1.4), { color = Color3.fromRGB(180, 255, 220), size = 0.5, life = { 1, 1.6 }, speed = { 1, 2 }, rate = 18, accel = Vector3.new(0, 3, 0) }, I.duration)
	sound(PING, I.at, 0.6, 0.8)
end
E.regeneration = function(d, I)
	for i, hp in d.healed or {} do
		if i <= 6 then
			local p = v3(hp)
			orbit(function()
				return p
			end, 3, 1.6, 4, Color3.fromRGB(140, 255, 170), math.min(I.duration, 4), { size = Vector3.new(0.3, 0.3, 0.8), speed = 5, rise = 2 })
		end
	end
	ring(I.ground(I.at), 1, I.radius or 24, Color3.fromRGB(140, 255, 170), 0.7, 12)
	sound(PING, I.at, 0.5, 1.1)
end
E.barrier = function(d, I)
	for i, a in d.allies or {} do
		if i <= 6 then
			bubble(v3(a), 7, I.pal.glow, I.duration * 0.8)
		end
	end
	ring(I.ground(I.at), 1, I.radius or 22, I.pal.glow, 0.6, 12)
	burst(I.at, { color = I.pal.glow, size = 0.6, life = { 0.5, 1 }, speed = { 3, 7 } }, 16)
	sound(PING, I.at, 0.6, 1)
end
E.warding_sigil = function(_d, I)
	local g = I.ground(I.at)
	local r = I.radius or 16
	rune(g, r, I.pal.glow, I.duration, 16)
	rune(g, r * 0.55, I.pal.core, I.duration, 8)
	local wall = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, r * 2, r * 2), CFrame = CFrame.new(g + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = I.pal.glow, Material = Enum.Material.ForceField, Transparency = 1 }, I.duration + 1)
	tween(wall, 0.4, { Transparency = 0.4 })
	tween(wall, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
	sound(PING, I.at, 0.5, 0.9)
end
E.light_warden = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	buildConstruct(key, "warden", I.to, I, I.duration)
	pillar(I.ground(I.to), 3, 30, I.pal.glow, 0.9)
	sound(PING, I.to, 0.7, 0.7)
end
E.grace = function(d, I)
	pillar(I.ground(I.at), 5, 50, I.pal.glow, 1.2)
	for i, hp in d.healed or {} do
		if i <= 6 then
			local p = v3(hp)
			pillar(I.ground(p), 2.5, 30, Color3.fromRGB(255, 250, 220), 1, 0.1 * i)
			motes(p, I.pal.glow, 18)
			bubble(p, 7, I.pal.glow, 1.4)
		end
	end
	ring(I.ground(I.at), 2, I.radius or 40, I.pal.glow, 0.9, 18, 0.8)
	shake(I.at, 0.8, 60)
	sound(PING, I.at, 0.8, 0.6)
end
local function rays(at: Vector3, n: number, length: number, color: Color3, life: number)
	n = Q(n)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0.35, math.sin(a)).Unit
		local p = part({ Size = Vector3.new(0.6, 0.6, length), CFrame = CFrame.lookAt(at + dir * length / 2, at + dir * length), Color = color, Transparency = 0.3 }, life + 0.1)
		tween(p, life, { Transparency = 1, Size = Vector3.new(0.1, 0.1, length * 1.3) })
	end
end
E.resurgence = function(d, I)
	local r = I.radius or 45
	flash(I.at + Vector3.new(0, 3, 0), I.pal.glow, r, 0.9)
	rays(I.at + Vector3.new(0, 2, 0), 12, r * 0.8, I.pal.glow, 0.9)
	ring(I.ground(I.at), 2, r, I.pal.core, 1, 20, 1.2)
	disc(I.ground(I.at), r, WHITE, 0.9, 0.3)
	for i, hp in d.healed or {} do
		if i <= 6 then
			motes(v3(hp), I.pal.glow, 20)
		end
	end
	for _, t in I.targets do
		flash(t, I.pal.glow, 5, 0.4, false)
	end
	areaEmitter(I.ground(I.at) + Vector3.new(0, 1, 0), Vector3.new(r, 1, r), { color = I.pal.glow, size = 0.7, life = { 1.2, 2 }, speed = { 1, 3 }, rate = 40, accel = Vector3.new(0, 4, 0) }, 2)
	shake(I.at, 2, 120)
	sound(PING, I.at, 1, 0.4)
end

-- HUNTER CRAFT
E.blink = function(d, I)
	blinkFx(I, v3(d.from, I.at), I.to, I.pal.core, I.pal.glow)
end
E.mana_armour = function(_d, I)
	ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.core, I.duration * 0.6, 0.35)
	orbit(I.caster, 4, 1.8, 4, I.pal.glow, I.duration, { size = Vector3.new(0.25, 0.25, 0.25), speed = 4, rise = 1 })
	burst(I.at, { color = I.pal.glow, size = 0.5, life = { 0.4, 0.8 }, speed = { 2, 6 } }, 18)
	sound(PING, I.at, 0.5, 1.2)
end

-- FIRE
E.fireball = function(_d, I)
	local t = I.to
	projectile(I.at + Vector3.new(0, 1.5, 0) + I.dir, t, I.pal.core, I.pal.glow, 1.8, I.def.speed or 110, function()
		explosion(t, I.pal, (I.def.splash or 9), false)
		shake(t, 0.9, 50)
		sound(THUD, t, 0.8, 0.8)
	end, { tex = FIRE, trail = 0.35, rate = 70 })
	sound(LUNGE, I.at, 0.5, 0.8)
end
E.ring_of_fire = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 12
	local n = Q(14)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local holder = part({ Size = Vector3.new(2, 1, 2), CFrame = CFrame.new(p + Vector3.new(0, 0.5, 0)), Color = I.pal.core, Transparency = 0.2 }, I.duration + 1.5)
		local pe = emitter(holder, { tex = FIRE, color = I.pal.core, size = NumberSequence.new(3, 0.4), life = { 0.5, 0.9 }, speed = { 4, 8 }, rate = 12, spread = 12, accel = Vector3.new(0, 4, 0) })
		tween(holder, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
		task.delay(I.duration, function()
			pe.Enabled = false
		end)
		if k % 4 == 0 then
			light(holder, I.pal.core, 14, 2)
		end
	end
	disc(c, r, I.pal.dark, 0.6, 0.15)
	sound(LUNGE, c, 0.6, 0.6)
end
E.inferno = function(_d, I)
	local g = I.ground(I.at)
	local r = I.radius or 28
	flash(I.at, I.pal.glow, r, 0.7)
	ring(g, 2, r, I.pal.core, 0.8, 20, 2)
	disc(g, r + 2, I.pal.core, 0.8, 1)
	burst(I.at, { tex = FIRE, color = I.pal.core, size = NumberSequence.new(6, 1), life = { 0.7, 1.3 }, speed = { 22, 40 }, spread = 90 }, 50)
	burst(I.at, { tex = SPARKS, color = I.pal.glow, size = 0.6, life = { 0.8, 1.4 }, speed = { 20, 36 } }, 30)
	areaEmitter(g + Vector3.new(0, 1, 0), Vector3.new(r * 1.4, 1, r * 1.4), { tex = FIRE, color = I.pal.core, size = NumberSequence.new(3, 0), life = { 0.6, 1.1 }, speed = { 3, 7 }, rate = 50, spread = 15, accel = Vector3.new(0, 6, 0) }, 1.5)
	pillar(g, 6, 40, I.pal.glow, 0.8)
	shake(I.at, 3, 140)
	sound(THUD, I.at, 1, 0.4)
end

-- FROST
E.frost_shard = function(_d, I)
	local t = I.to
	projectile(I.at + Vector3.new(0, 1.5, 0) + I.dir, t, I.pal.glow, I.pal.core, 0.6, I.def.speed or 150, function()
		chunks(t, 6, I.pal.glow, ICE, 4, 0.6)
		flash(t, I.pal.glow, 5, 0.3)
		burst(t, { tex = SMOKE, color = I.pal.glow, light = 0.4, size = NumberSequence.new(1, 3), life = { 0.4, 0.8 }, speed = { 3, 6 }, transp = NumberSequence.new(0.3, 1) }, 8)
	end, { shape = Vector3.new(0.5, 0.5, 2.4), material = ICE, transparency = 0.15, trail = 0.3, spin = CFrame.Angles(0, 0, math.rad(540)) })
	sound(PING, I.at, 0.4, 2)
end
E.ice_spikes = function(_d, I)
	local from = I.ground(I.at + I.dir * 3)
	local len = (I.to - I.at).Magnitude
	local n = Q(12)
	for k = 0, n - 1 do
		local p = from + I.dir * (len * k / n) + I.right * (math.random() - 0.5) * 3
		spike(p, 4 + math.random() * 3, 1.1, I.pal.glow, ICE, 0.9, I.right * (math.random() - 0.5) * 0.7 + I.dir * 0.2, k * 0.04)
		if k % 3 == 0 then
			task.delay(k * 0.04, function()
				burst(p, { tex = SMOKE, color = I.pal.glow, light = 0.3, size = NumberSequence.new(1.5, 4), life = { 0.5, 1 }, speed = { 3, 6 }, transp = NumberSequence.new(0.3, 1) }, 5)
			end)
		end
	end
	sound(PING, I.at, 0.6, 0.7)
end
E.blizzard = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 26
	areaEmitter(c + Vector3.new(0, 26, 0), Vector3.new(r * 1.8, 1, r * 1.8), { tex = SPARKLE, color = I.pal.glow, size = 0.7, life = { 1.4, 2 }, speed = { 14, 20 }, rate = 70, spread = 10, dirn = Enum.NormalId.Bottom, accel = Vector3.new(6, 0, 2) }, I.duration)
	areaEmitter(c + Vector3.new(0, 2, 0), Vector3.new(r * 1.6, 2, r * 1.6), { tex = SMOKE, color = I.pal.core, light = 0.3, size = NumberSequence.new(5, 9), life = { 1.6, 2.4 }, speed = { 1, 3 }, rate = 18, transp = NumberSequence.new(0.5, 1) }, I.duration)
	disc(c, r, I.pal.glow, 0.8, 0.4, ICE)
	local n = Q(12)
	for k = 1, n do
		task.delay((k / n) * I.duration, function()
			local a, rr = math.random() * math.pi * 2, math.sqrt(math.random()) * r
			local hit = c + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			projectile(hit + Vector3.new(6, 36, 3), hit, I.pal.glow, I.pal.core, 0.8, 120, function()
				chunks(hit, 3, I.pal.glow, ICE, 3, 0.5)
			end, { shape = Vector3.new(0.7, 0.7, 2.6), material = ICE, trail = 0.2, rate = 5 })
		end)
	end
	shake(c, 0.8, 80)
	sound(PING, c, 0.6, 0.5)
end

-- LIGHTNING
E.static_spark = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	chainFx(I, I.at + Vector3.new(0, 1.5, 0) + I.dir, list, I.pal.core, I.pal.glow, 0.3)
	sound(PING, I.at, 0.4, 2.4)
end
local function strikeFromSky(I: any, at: Vector3, width: number)
	local g = I.ground(at)
	zigzag(g + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g, I.pal.glow, width, 0.3, 7, 2.2)
	zigzag(g + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g, I.pal.core, width * 0.5, 0.4, 6, 3)
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 6, 0.3, false)
	disc(g, 4, I.pal.glow, 0.3, 0.2)
end
E.thunderclap = function(_d, I)
	local g = I.ground(I.at)
	local r = I.radius or 16
	flash(I.at, I.pal.glow, 12, 0.35)
	ring(g, 1, r, WHITE, 0.4, 16, 0.6)
	disc(g, r, I.pal.core, 0.4, 0.3)
	for k = 0, Q(6) - 1 do
		local a = k / 6 * math.pi * 2
		task.delay(k * 0.03, function()
			strikeFromSky(I, I.at + Vector3.new(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6), 0.5)
		end)
	end
	shake(I.at, 1.8, 80)
	sound(THUD, I.at, 1, 1.4)
end
local function cloud(c: Vector3, r: number, seconds: number, color: Color3)
	-- a few heavy masses, and a churning underside of smoke
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		local p = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(r * 1.1, r * 0.55, r * 1.1), CFrame = CFrame.new(c + Vector3.new(math.cos(a) * r * 0.4, 40 + (k % 2) * 3, math.sin(a) * r * 0.4)), Color = color, Material = Enum.Material.SmoothPlastic, Transparency = 1 }, seconds + 1.6)
		tween(p, 0.6, { Transparency = 0.5 })
		tween(p, 0.8, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, seconds)
	end
	areaEmitter(c + Vector3.new(0, 38, 0), Vector3.new(r * 1.8, 2, r * 1.8), { tex = SMOKE, color = color, light = 0, size = NumberSequence.new(r * 0.35, r * 0.6), life = { 1.6, 2.4 }, speed = { 0.5, 1.5 }, rate = 10, transp = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, seconds)
end
E.thunderstorm = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 26
	cloud(c, r, I.duration, Color3.fromRGB(60, 62, 80))
	rune(c, r, I.pal.core, I.duration, 14)
	sound(THUD, c, 0.8, 0.5)
	-- (the bolts come with each tick from the server; a few fall at once anyway)
	for k = 0, 2 do
		task.delay(0.2 + k * 0.15, function()
			local p = spots(I, c, r, 1)[1]
			strikeFromSky(I, p, 0.7)
		end)
	end
end

-- WIND
E.gale_step = function(d, I)
	local from = v3(d.from, I.at)
	for k = -2, 2 do
		local o = I.right * k * 1.2 + Vector3.new(0, (k % 2) * 0.8, 0)
		slash(from + o, I.to + o, I.pal.glow, 0.2, 0.4, 0)
	end
	orbit(function()
		return I.to
	end, 6, 3, 3, I.pal.core, 0.6, { size = Vector3.new(0.15, 0.15, 2.4), speed = 14, rise = 2 })
	burst(I.ground(from), { tex = SMOKE, color = I.pal.glow, light = 0.3, size = NumberSequence.new(2, 5), life = { 0.4, 0.8 }, speed = { 6, 12 }, transp = NumberSequence.new(0.4, 1) }, 12)
	ghost(CFrame.lookAt(from, from + I.dir), I.pal.core, 0.4, 0.5)
	sound(LUNGE, I.to, 0.6, 1.4)
end
E.wind_blades = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	for i, t in list do
		local a = I.at + Vector3.new(0, 1.5, 0)
		local look = flat(t - a)
		local dur = math.clamp((t - a).Magnitude / (I.def.speed or 120), 0.08, 1)
		-- a crescent of air: three thin pieces flying together
		for k = -1, 1 do
			local off = CFrame.new(k * 1.1, 0, math.abs(k) * 0.5) * CFrame.Angles(0, -k * 0.35, 0)
			local p = part({ Size = Vector3.new(1.3, 0.12, 0.5), CFrame = CFrame.lookAt(a, a + look) * off, Color = I.pal.glow, Transparency = 0.05 }, dur + 0.3)
			tween(p, dur, { CFrame = CFrame.lookAt(t, t + look) * off }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, (i - 1) * 0.05)
			tween(p, 0.2, { Transparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, dur + (i - 1) * 0.05)
		end
		task.delay(dur + (i - 1) * 0.05, function()
			slash(t + Vector3.new(-2, 1, 0), t + Vector3.new(2, -1, 0), I.pal.glow, 0.4, 0.25)
		end)
	end
	sound(LUNGE, I.at, 0.6, 1.7)
end
E.tempest = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 22
	local function center(): Vector3
		return c
	end
	orbit(center, 12, r * 0.7, 14, I.pal.glow, I.duration, { size = Vector3.new(0.3, 0.3, 4), speed = 7, inward = true })
	orbit(center, 8, r * 0.35, 20, I.pal.core, I.duration, { size = Vector3.new(0.25, 0.25, 3), speed = -9 })
	areaEmitter(c + Vector3.new(0, 2, 0), Vector3.new(r, 2, r), { tex = SMOKE, color = Color3.fromRGB(200, 220, 210), light = 0, size = NumberSequence.new(4, 8), life = { 1, 1.6 }, speed = { 4, 8 }, rate = 22, accel = Vector3.new(0, 10, 0), transp = NumberSequence.new(0.5, 1) }, I.duration)
	disc(c, r, I.pal.core, 0.7, 0.2)
	shake(c, 1.2, 90)
	sound(LUNGE, c, 0.7, 0.5)
end

-- EARTH
E.stone_skin = function(_d, I)
	ghost(CFrame.lookAt(I.at, I.at + I.dir), I.pal.dark, I.duration * 0.5, 0.15, STONE)
	chunks(I.at, 6, I.pal.dark, STONE, 3, 0.6)
	burst(I.ground(I.at), { tex = SMOKE, color = Color3.fromRGB(170, 150, 130), light = 0, size = NumberSequence.new(2, 4), life = { 0.5, 0.9 }, speed = { 3, 6 }, transp = NumberSequence.new(0.4, 1) }, 10)
	ring(I.ground(I.at), 1, 6, I.pal.glow, 0.4, 10)
	sound(THUD, I.at, 0.7, 0.8)
end
E.earth_pillars = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 13
	local list = spots(I, c, r, 7)
	for i, p in list do
		if i <= 8 then
			spike(p, 6 + math.random() * 3, 2.4, I.pal.dark, STONE, 0.8, nil, 0.05 * (i - 1))
			task.delay(0.05 * (i - 1), function()
				burst(p, { tex = SMOKE, color = Color3.fromRGB(160, 140, 120), light = 0, size = NumberSequence.new(2, 5), life = { 0.5, 1 }, speed = { 4, 8 }, transp = NumberSequence.new(0.4, 1) }, 6)
			end)
		end
	end
	disc(c, r, I.pal.glow, 0.5, 0.2)
	chunks(c, 8, I.pal.dark, STONE, r, 1)
	shake(c, 1.5, 70)
	sound(THUD, c, 1, 0.6)
end
E.stone_colossus = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	local g = I.ground(I.to)
	chunks(g, 10, I.pal.dark, STONE, 8, 1.2)
	disc(g, 10, I.pal.glow, 0.6, 0.4)
	buildConstruct(key, "golem", I.to, I, I.duration)
	shake(g, 1.8, 80)
	sound(THUD, g, 1, 0.4)
end

-- HOLY
E.smite = function(_d, I)
	local g = I.ground(I.to)
	pillar(g, 2.4, 40, I.pal.glow, 0.6)
	lance(g + Vector3.new(0, 40, 0), g, I.pal.core, WHITE, 1.5, 0.4)
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 7, 0.35)
	ring(g, 0.5, I.radius or 6, I.pal.glow, 0.4, 10)
	sound(PING, g, 0.6, 1.2)
end
E.pillar_of_light = function(d, I)
	local g = I.ground(I.to)
	local r = I.radius or 12
	pillar(g, r * 0.75, 60, I.pal.glow, 1.1)
	disc(g, r, I.pal.core, 0.6, 0.3)
	rune(g, r, I.pal.glow, 0.9, 12)
	burst(g + Vector3.new(0, 2, 0), { color = I.pal.glow, size = 0.8, life = { 0.8, 1.4 }, speed = { 4, 10 }, accel = Vector3.new(0, 8, 0) }, 30)
	for i, hp in d.healed or {} do
		if i <= 6 then
			motes(v3(hp), Color3.fromRGB(190, 255, 210), 14)
		end
	end
	shake(g, 0.9, 60)
	sound(PING, g, 0.7, 0.8)
end
E.dawnbreak = function(d, I)
	local g = I.ground(I.at)
	local r = I.radius or 34
	local sun = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 4, CFrame = CFrame.new(I.at + Vector3.new(0, 18, 0)), Color = I.pal.glow, Transparency = 0.05 }, 2.2)
	light(sun, I.pal.glow, 80, 6, 2)
	tween(sun, 0.6, { Size = Vector3.one * 16 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(sun, 1, { Transparency = 1, Size = Vector3.one * 30 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.9)
	rays(I.at + Vector3.new(0, 18, 0), 14, r, I.pal.glow, 1.2)
	ring(g, 2, r, I.pal.core, 0.9, 20, 1)
	disc(g, r, WHITE, 0.9, 0.3)
	for _, t in I.targets do
		flash(t, I.pal.glow, 5, 0.4, false)
	end
	for i, hp in d.healed or {} do
		if i <= 6 then
			motes(v3(hp), I.pal.glow, 16)
		end
	end
	shake(I.at, 2.4, 130)
	sound(PING, I.at, 1, 0.5)
end

-- VOID
local function implode(at: Vector3, pal: any, radius: number, big: boolean?)
	local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * radius * 2, CFrame = CFrame.new(at), Color = pal.core, Material = Enum.Material.ForceField, Transparency = 0.2 }, 0.9)
	-- motes pulled in from all round (born on the shell, falling to its heart)
	local pull = emitter(shell, { tex = GLOW, color = pal.glow, light = 1, bright = 4, life = { 0.32, 0.36 }, speed = { radius * 2.6, radius * 2.9 }, spread = 0,
		size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) }), transp = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0), NumberSequenceKeypoint.new(1, 0.2) }) })
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	pull.Orientation = Enum.ParticleOrientation.VelocityParallel
	pull.Squash = NumberSequence.new(1.5)
	emit(pull, if big then 40 else 24)
	tween(shell, 0.35, { Size = Vector3.one * 0.5, Transparency = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	pcall(CombatFx.emitAt, "vortex", CFrame.new(at), 1, pal.core, radius * 0.3)
	task.delay(0.36, function()
		flash(at, pal.glow, radius * (if big then 1.5 else 1), 0.4)
		burst(at, { color = pal.glow, size = 0.8, life = { 0.4, 0.8 }, speed = { 14, 26 } }, if big then 40 else 20)
		disc(Vector3.new(at.X, at.Y - 1.5, at.Z), radius, pal.core, 0.4, 0.3)
	end)
end
E.void_orb = function(_d, I)
	local t = I.to
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir
	local travel = projectile(a, t, I.pal.dark, I.pal.glow, 2, I.def.speed or 60, nil, { trail = 0.5, rate = 30 })
	-- a purple rim around the dark core, flying with it
	local rim = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2.8, CFrame = CFrame.new(a), Color = I.pal.core, Material = Enum.Material.ForceField, Transparency = 0.1 }, travel + 0.2)
	tween(rim, travel, { CFrame = CFrame.new(t) }, Enum.EasingStyle.Linear)
	task.delay(travel + (I.def.delay or 0.4) * 0.3, function()
		implode(t, I.pal, I.def.splash or 10, false)
		sound(PING, t, 0.6, 0.4)
	end)
end
E.gravity_well = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 14
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 3, CFrame = CFrame.new(c + Vector3.new(0, 2, 0)), Color = I.pal.dark, Material = Enum.Material.SmoothPlastic, Transparency = 0 }, I.duration + 0.8)
	light(core, I.pal.core, r * 1.5, 3)
	tween(core, 0.6, { Transparency = 1, Size = Vector3.one * 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
	rune(c, r, I.pal.core, I.duration, 12)
	orbit(function()
		return c + Vector3.new(0, 0.5, 0)
	end, 10, r * 0.9, 3, I.pal.glow, I.duration, { size = Vector3.new(0.2, 0.2, 1.8), speed = 5, inward = true })
	areaEmitter(c + Vector3.new(0, 0.5, 0), Vector3.new(r * 1.6, 1, r * 1.6), { tex = SMOKE, color = I.pal.core, light = 0.4, size = NumberSequence.new(2, 0.5), life = { 0.8, 1.2 }, speed = { 0.5, 1.5 }, rate = 16, transp = NumberSequence.new(0.4, 1) }, I.duration)
	sound(PING, c, 0.5, 0.35)
end
E.singularity = function(_d, I)
	local c = I.ground(I.to) + Vector3.new(0, 4, 0)
	local delay = I.def.delay or 1.5
	local r = I.radius or 24
	local hole = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, CFrame = CFrame.new(c), Color = Color3.new(0, 0, 0), Material = Enum.Material.SmoothPlastic, Transparency = 0 }, delay + 0.8)
	light(hole, I.pal.core, r * 2, 5)
	tween(hole, delay, { Size = Vector3.one * 7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	orbit(function()
		return c
	end, 14, r, 2, I.pal.glow, delay, { size = Vector3.new(0.3, 0.3, 3), speed = 9, inward = true })
	ring(I.ground(c), r, 1, I.pal.core, delay, 16, 0.4)
	task.delay(delay, function()
		implode(c, I.pal, r, true)
		tween(hole, 0.3, { Size = Vector3.one * 0.1, Transparency = 1 })
		task.delay(0.4, function()
			flash(c, WHITE, r * 1.6, 0.5)
			ring(I.ground(c), 2, r + 6, I.pal.glow, 0.7, 18, 0.8)
			shake(c, 3, 150)
			sound(THUD, c, 1, 0.3)
		end)
	end)
end

-- ── THE SHAPES: every move that is only data is drawn by its shape, in its element, at its tier ──
-- Each element has its own language: the particle texture it throws, the material its solid
-- things are made of, and a flourish where it lands (embers, mist, arcs, streaks, rocks,
-- droplets, rays, an inward pull, bubbles, leaves, runes, ripples, sparks).
local LANG: { [string]: any } = {
	physical = { tex = SPARKS, solid = Enum.Material.Metal, flourish = "sparks", sound = SLASH, pitch = 1 },
	fire = { tex = FIRE, solid = Enum.Material.Basalt, flourish = "embers", sound = LUNGE, pitch = 0.8 },
	frost = { tex = SPARKLE, solid = Enum.Material.Ice, flourish = "mist", sound = PING, pitch = 1.6 },
	lightning = { tex = SPARKS, solid = Enum.Material.Neon, flourish = "arcs", sound = PING, pitch = 2.2 },
	wind = { tex = SMOKE, solid = Enum.Material.Glass, flourish = "streaks", sound = LUNGE, pitch = 1.5 },
	earth = { tex = SMOKE, solid = Enum.Material.Slate, flourish = "rocks", sound = THUD, pitch = 0.6 },
	water = { tex = SPARKLE, solid = Enum.Material.Glass, flourish = "droplets", sound = THUD, pitch = 1.3 },
	holy = { tex = SPARKLE, solid = Enum.Material.Neon, flourish = "rays", sound = PING, pitch = 0.9 },
	void = { tex = GLOW, solid = Enum.Material.SmoothPlastic, flourish = "inward", sound = PING, pitch = 0.4 },
	venom = { tex = SMOKE, solid = Enum.Material.Glass, flourish = "bubbles", sound = PING, pitch = 0.7 },
	life = { tex = SPARKLE, solid = Enum.Material.Grass, flourish = "leaves", sound = PING, pitch = 1.2 },
	mana = { tex = SPARKLE, solid = Enum.Material.Glass, flourish = "runes", sound = PING, pitch = 1.4 },
	sound = { tex = SHOCK, solid = Enum.Material.Glass, flourish = "ripples", sound = THUD, pitch = 1.8 },
}
SkillFx.LANG = LANG
local function langOf(I: any): any
	return LANG[I.def.element or "mana"] or LANG.mana
end
-- the colour of a solid thing in that element (stone is dark, void is near black)
local function solidColor(I: any): Color3
	local el = I.def.element
	if el == "earth" or el == "void" then
		return I.pal.dark
	end
	return I.pal.core
end
-- how much of an effect to draw, by tier (E small, S big)
local function many(I: any, n: number): number
	return math.max(1, math.floor(n * (0.7 + I.tier * 0.12) + 0.5))
end

-- ══ (v-flash) THE THREE BEATS over every move (client/CombatFx's flash layer, pooled Neon) ══
-- the wind-up (SkillFx.cast): a glyph circle turning at the feet (and one standing in front for
-- a big move), the element drawn in to the hands, a charge swelling on the weapon
-- the release (SkillFx.play): a white-hot burst at the hands, a ring off the feet, a quick
-- glyph for a move with no wind-up
-- the impact (wherever it lands): a core flash, the element's own shapes (fire's flames, frost's
-- shards, lightning's forks...), a ring across the ground, a mark left on it (scorch, ice,
-- cracks, a sigil...), needles of light. An S-rank move or an ultimate (G) adds the cinematic:
-- the screen's flash, the camera's punch and a slow-mo beat (CombatFx.cinematic).
-- Bigger and brighter by tier (E 1 .. S 6). Light and shapes only: never gore.
-- (vfx layers) The beats are now each move's recipe (client/FxRecipes: 7 layers for an E-rank
-- move up to 12 for an S-rank, an ultimate or a Monarch's, in four or five phases) drawn by
-- client/FxLayers: the wind-up's (SkillFx.cast), the release's, the travel's (a move that flies
-- or reaches), the impact's, and what lingers after it. The move's own shape is drawn here.
local function big(I: any): boolean
	return I.tier >= 6 or I.slot == "G"
end
local function beatCap(I: any): number
	return if I.tier >= 5 then 4 else 3
end
local function cinematic(I: any, at: Vector3)
	if I.cine or not big(I) then
		return
	end
	I.cine = true
	pcall(CombatFx.cinematic, at, I.pal.core, { mine = I.me, ult = I.slot == "G", floor = I.floor, tier = I.tier })
end
local function impactBeat(I: any, at: Vector3, strength: number?)
	if I.beats >= beatCap(I) then
		return
	end
	I.beats += 1
	local first = I.beats == 1
	-- (vfx layers) its impact layers (client/FxLayers): the hit flash, the element's own impact,
	-- the shockwave rings, debris and the cloud after it, the light and the camera's answer; the
	-- first landing in full and what lingers after it, a later one lighter. A storm's bolt or a
	-- construct's blow (no release seen) lands lighter too.
	if not I.M then
		I.M = FxLayers.begin(I, nil)
		I.M.landed = 1
	end
	pcall(FxLayers.impact, I.M, at, strength)
	if first then
		cinematic(I, at)
	end
end
SkillFx.impactBeat = impactBeat
-- the hands, where a move is loosed (the caster's own, if this client sees them)
local function handsOf(I: any): Vector3
	return I.caster() + Vector3.new(0, 1.2, 0) + I.dir * 1.2
end
local castAt: { [string]: number } = {}
local wound: { [string]: any } = {} -- (vfx layers) the move each caster is winding up
-- (vfx layers) its release layers (client/FxLayers): the muzzle flash at the hands with its ring
-- off the feet, the glow shell round its shape, the magic circle for a move with no wind-up, the
-- family's and the element's own; a move whose wind-up wasn't seen snaps one first
local function releaseBeat(d: any, I: any)
	local key = tostring(d.player) .. ":" .. tostring(d.ability)
	local M = if castAt[key] ~= nil and os.clock() - castAt[key] < 3 then wound[key] else nil
	castAt[key], wound[key] = nil, nil
	if M then
		FxLayers.retarget(M, I)
	else
		M = FxLayers.begin(I, d)
		FxLayers.windup(M, 0)
	end
	I.M = M
    -- Short class cues for the caster. Keep remote players' casts readable in crowds.
    if I.me then
        local class=d.casterClass or I.def.class
        local center=I.at+I.dir*1.6
        local foot=I.ground(I.at)
        local span=if I.slot=="G" then 3.8 else 1.65+I.tier*.12
        local tint=I.pal.glow
        if class=="fighter" then
            slash(center-I.right*span+Vector3.yAxis,center+I.right*span-Vector3.yAxis,tint,.31,.16)
        elseif class=="assassin" then
            for _,side in {-1,1} do
                local p=center+I.right*side
                slash(p-I.dir*2-Vector3.yAxis,p+I.dir*span+Vector3.yAxis,tint,.13,.14)
            end
        elseif class=="mage" then
            rune(foot,span,tint,.46,6)
        elseif class=="tanker" then
            for i=-2,2 do
                local p=center+I.right*i*.8-I.dir*math.abs(i)*.28
                slash(I.ground(p),p+Vector3.yAxis*(2-.35*math.abs(i)),tint,.42,.34)
            end
        elseif class=="ranger" then
            for _,side in {-1,1} do
                slash(center+I.right*side*1.25,center+I.dir*span,tint,.12,.19)
            end
        elseif class=="healer" then
            ring(foot,.65,span*1.35,tint,.48,6)
            for _,at in d.healed or {} do
                if type(at)=="table" and type(at[1])=="number" then flash(v3(at),I.pal.core,1.3,.24,false) end
            end
        end
    end
	pcall(FxLayers.release, M)
end
-- when a move lands, for the impact beat a move draws no flourish of its own for (most signature
-- moves): where (its targets, where it was aimed, or round the caster) and after how long
local SELF_SHAPES = { nova = true, shockwave = true, aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, taunt = true, motes = true, orbit = true, field = true }
local PURE_SELF = { aura = true, haste = true, dome = true, ward = true, renew = true, cleanse = true, motes = true }
local function landing(d: any, I: any): ({ Vector3 }, number)
	local shape = I.def.shape or d.shape
	local list = {}
	for i, t in I.targets do
		if i <= 3 then
			table.insert(list, t)
		end
	end
	if PURE_SELF[shape] and I.def.center ~= "aim" then
		-- (a guard or a mend lands on the one who made it, never at the feet of a foe)
		list = { I.at }
	end
	if #list == 0 then
		table.insert(list, if SELF_SHAPES[shape] or I.def.center == "self" then I.at else I.to)
	end
	local wait = 0.08
	if I.def.kind == "projectile" then
		wait = math.clamp((list[1] - I.at).Magnitude / (I.def.speed or 130), 0.05, 1.2)
	elseif type(I.def.delay) == "number" then
		wait = math.clamp(I.def.delay, 0.05, 1.5)
	end
	return list, wait
end

-- the element's flourish at a point
local FLOURISH_EXTRA = { fire = "flame", frost = "flakes", lightning = "streaks", void = "inward", venom = "drips", wind = "swirl", mana = "runes", life = "leaves", holy = "motes", water = "drips", earth = "dust", physical = "sparks" }
local function flourish(I: any, at: Vector3, strength: number?)
	local L = langOf(I)
	local pal = I.pal
	local k = strength or 1
	local f = L.flourish
	if f == "embers" then
		burst(at, { tex = FIRE, color = pal.core, size = NumberSequence.new(2 * k, 0.2), life = { 0.3, 0.6 }, speed = { 6, 14 } }, 12)
		burst(at, { tex = SPARKS, color = pal.glow, size = 0.4, life = { 0.6, 1.1 }, speed = { 6, 12 }, accel = Vector3.new(0, 8, 0) }, 10)
	elseif f == "mist" then
		burst(at, { tex = SMOKE, color = pal.glow, light = 0.3, size = NumberSequence.new(1.5 * k, 4 * k), life = { 0.5, 1 }, speed = { 3, 6 }, transp = NumberSequence.new(0.3, 1) }, 8)
		chunks(at, 3, pal.glow, ICE, 3 * k, 0.5)
	elseif f == "arcs" then
		for _ = 1, 2 do
			local o = Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 6 * k
			zigzag(at, at + o, pal.glow, 0.2, 0.2, 3, 0.8)
		end
		burst(at, { tex = SPARKS, color = pal.glow, size = 0.35, life = { 0.15, 0.3 }, speed = { 10, 20 } }, 8)
	elseif f == "streaks" then
		for j = -1, 1 do
			local o = Vector3.new(j * 1.2, j * 0.5, 0)
			slash(at + o - I.right * 3 * k, at + o + I.right * 3 * k, pal.glow, 0.15, 0.3, 0)
		end
		burst(at, { tex = SMOKE, color = pal.glow, light = 0.2, size = NumberSequence.new(1, 3), life = { 0.3, 0.6 }, speed = { 6, 10 }, transp = NumberSequence.new(0.5, 1) }, 6)
	elseif f == "rocks" then
		chunks(at, 5, pal.dark, STONE, 5 * k, 0.8)
		burst(at, { tex = SMOKE, color = Color3.fromRGB(170, 150, 130), light = 0, size = NumberSequence.new(2 * k, 4 * k), life = { 0.5, 0.9 }, speed = { 3, 7 }, transp = NumberSequence.new(0.4, 1) }, 8)
	elseif f == "droplets" then
		burst(at, { color = pal.glow, size = 0.5, life = { 0.5, 0.9 }, speed = { 8, 14 }, spread = 60, accel = Vector3.new(0, -30, 0) }, 16)
		disc(Vector3.new(at.X, I.floor + 0.1, at.Z), 4 * k, pal.core, 0.4, 0.15, Enum.Material.Glass)
	elseif f == "rays" then
		rays(at, 6, 6 * k, pal.glow, 0.4)
	elseif f == "inward" then
		local shell = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 6 * k, CFrame = CFrame.new(at), Color = pal.core, Material = Enum.Material.ForceField, Transparency = 0.3 }, 0.5)
		tween(shell, 0.3, { Size = Vector3.one * 0.3, Transparency = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	elseif f == "bubbles" then
		burst(at, { tex = SMOKE, color = pal.core, light = 0.3, size = NumberSequence.new(1.5 * k, 3.5 * k), life = { 0.6, 1.1 }, speed = { 1, 3 }, transp = NumberSequence.new(0.35, 1) }, 8)
		for _ = 1, 3 do
			local b = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * (0.4 + math.random() * 0.4), CFrame = CFrame.new(at + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2), Color = pal.glow, Material = Enum.Material.Glass, Transparency = 0.3 }, 1)
			tween(b, 0.9, { CFrame = b.CFrame + Vector3.new(0, 3 + math.random() * 2, 0), Transparency = 1 })
		end
	elseif f == "leaves" then
		for _ = 1, 5 do
			local a = math.random() * math.pi * 2
			local leaf = part({ Size = Vector3.new(0.5, 0.08, 0.7), CFrame = CFrame.new(at) * CFrame.Angles(0, a, 0.4), Color = if math.random() < 0.5 then pal.core else pal.glow, Transparency = 0.05 }, 1.3)
			tween(leaf, 1.1, { CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 4 * k, 2 + math.random() * 2, math.sin(a) * 4 * k)) * CFrame.Angles(1.5, a + 2, 0.8), Transparency = 1 })
		end
		burst(at, { color = pal.glow, size = 0.4, life = { 0.6, 1 }, speed = { 2, 4 }, accel = Vector3.new(0, 3, 0) }, 8)
	elseif f == "runes" then
		rune(Vector3.new(at.X, I.floor + 0.1, at.Z), 3 * k, pal.glow, 0.5, 6)
		burst(at, { color = pal.glow, size = 0.5, life = { 0.3, 0.6 }, speed = { 4, 9 } }, 10)
	elseif f == "ripples" then
		for j = 0, 2 do
			local d0 = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Color = pal.glow, Material = Enum.Material.ForceField, Transparency = 0.1 }, 0.8)
			tween(d0, 0.5, { Size = Vector3.new(0.1, 7 * k + j * 3, 7 * k + j * 3), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, j * 0.08)
		end
	else
		burst(at, { tex = SPARKS, color = pal.glow, size = 0.4, life = { 0.2, 0.4 }, speed = { 8, 16 } }, 10)
	end
	-- (and the element's pooled layers: fire's licking flames, frost's flakes, lightning's
	-- streaks, the void's pull, venom's drips, wind's swirl, mana's runes, life's leaves)
	local extra = FLOURISH_EXTRA[I.def.element or "mana"]
	if extra then
		pcall(CombatFx.puff, extra, CFrame.new(at), if extra == "swirl" or extra == "runes" then 1 else 8, if extra == "dust" then Color3.fromRGB(160, 140, 116) else pal.core, k)
	end
	-- (v-flash) and the impact beat over it
	impactBeat(I, at, k)
end
local function landSound(I: any, at: Vector3, volume: number?)
	local L = langOf(I)
	sound(L.sound, at, volume or 0.6, L.pitch)
end
-- a solid body in the element (a rock, a shard, a ball of water, an orb)
local function body(I: any, size: number): any
	local el = I.def.element
	if el == "earth" then
		return { shape = Vector3.new(size, size * 0.9, size), material = STONE, color = I.pal.dark }
	elseif el == "frost" then
		return { shape = Vector3.new(size * 0.45, size * 0.45, size * 1.8), material = ICE, color = I.pal.glow }
	elseif el == "water" then
		return { material = Enum.Material.Glass, color = I.pal.core, transparency = 0.25 }
	elseif el == "void" then
		return { material = Enum.Material.SmoothPlastic, color = I.pal.dark }
	elseif el == "physical" then
		return { shape = Vector3.new(0.18, 0.18, size * 2.4), material = Enum.Material.Metal, color = Color3.fromRGB(220, 225, 235) }
	end
	return { color = I.pal.core }
end
local function shoot(I: any, a: Vector3, b: Vector3, size: number, speed: number, onLand: (() -> ())?)
	local B = body(I, size)
	return projectile(a, b, B.color, I.pal.glow, size, speed, onLand, {
		shape = B.shape, material = B.material, transparency = B.transparency, tex = langOf(I).tex,
		trail = 0.2 + I.tier * 0.04, rate = 20 + I.tier * 8,
	})
end
local function hitAll(I: any, list: { Vector3 }, strength: number?)
	for i, t in list do
		if i <= 6 then
			flash(t, I.pal.glow, 3 + I.tier, 0.3, i <= 2)
			if i <= 3 then
				flourish(I, t, strength)
			end
		end
	end
end

local SHAPES: { [string]: (any, any) -> () } = {}
SkillFx.SHAPES = SHAPES

SHAPES.projectile = function(d, I)
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir
	local t = I.to
	local size = 0.7 + I.tier * 0.22
	local splash = I.def.splash
	shoot(I, a, t, size, I.def.speed or 130, function()
		flash(t, I.pal.glow, size * 4 + (splash or 0) * 0.6, 0.35)
		flourish(I, t, 0.6 + I.tier * 0.15)
		if splash then
			disc(Vector3.new(t.X, I.floor + 0.1, t.Z), splash, I.pal.core, 0.4, 0.3)
			burst(t, { tex = langOf(I).tex, color = I.pal.core, size = NumberSequence.new(splash * 0.25, 0.3), life = { 0.3, 0.7 }, speed = { splash, splash * 2 } }, many(I, 16))
		end
		landSound(I, t, 0.6)
	end)
	sound(langOf(I).sound, I.at, 0.4, (langOf(I).pitch or 1) * 1.2)
	local _ = d
end
SHAPES.volley = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	local size = 0.4 + I.tier * 0.12
	for i, t in list do
		task.delay((i - 1) * 0.04, function()
			shoot(I, I.at + Vector3.new(0, 1.4, 0) + I.dir, t, size, I.def.speed or 150, function()
				flash(t, I.pal.glow, 2.5 + I.tier * 0.5, 0.25, false)
				if i <= 2 then
					flourish(I, t, 0.5)
				end
			end)
		end)
	end
	sound(langOf(I).sound, I.at, 0.5, (langOf(I).pitch or 1) * 1.3)
end
SHAPES.wave = function(_d, I)
	local a = I.at + Vector3.new(0, 1.2, 0) + I.dir * 2
	local b = I.to + Vector3.new(0, 1.2, 0)
	local w = (I.def.width or 4) * 0.8
	local dur = math.clamp((b - a).Magnitude / 120, 0.12, 0.6)
	local n = many(I, 5)
	for k = 0, n - 1 do
		local u = n == 1 and 0 or (k / (n - 1)) * 2 - 1
		local off = CFrame.new(u * w, 0, math.abs(u) * w * 0.4)
		local p = part({ Size = Vector3.new(w * 0.55, 0.15, 0.6), CFrame = CFrame.lookAt(a, b) * off * CFrame.Angles(0, -u * 0.5, 0), Color = if k % 2 == 0 then I.pal.glow else I.pal.core, Material = if I.def.element == "sound" or I.def.element == "wind" then Enum.Material.Glass else Enum.Material.Neon, Transparency = if I.def.element == "sound" or I.def.element == "wind" then 0.4 else 0.05 }, dur + 0.3)
		tween(p, dur, { CFrame = CFrame.lookAt(b, b + (b - a).Unit) * off * CFrame.Angles(0, -u * 0.5, 0) }, Enum.EasingStyle.Linear)
		tween(p, 0.2, { Transparency = 1 }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, dur)
	end
	local holder = part({ Size = Vector3.new(w * 2, 1, (b - a).Magnitude), CFrame = CFrame.lookAt((a + b) / 2, b), Transparency = 1 }, 1.2)
	emit(emitter(holder, { tex = langOf(I).tex, color = I.pal.glow, size = NumberSequence.new(0.8, 0), life = { 0.3, 0.6 }, speed = { 1, 3 }, transp = NumberSequence.new(0.3, 1) }), many(I, 16))
	task.delay(dur, function()
		hitAll(I, I.targets, 0.6)
	end)
	sound(langOf(I).sound, I.at, 0.5, langOf(I).pitch)
end
SHAPES.lance = function(_d, I)
	local a = I.at + Vector3.new(0, 1.5, 0) + I.dir * 1.5
	local b = I.to + Vector3.new(0, 1.5, 0)
	local width = (I.def.width or 3.5) * 0.55
	if I.def.element == "lightning" then
		zigzag(a, b, I.pal.glow, width * 0.4, 0.35, 10, 1.2)
	end
	lance(a, b, I.pal.core, I.pal.glow, width, 0.35 + I.tier * 0.06)
	flash(a, I.pal.glow, 3 + I.tier, 0.3)
	hitAll(I, I.targets, 0.7)
	if I.tier >= 5 then
		for k = 1, 4 do
			local p = a:Lerp(b, k / 5)
			task.delay(k * 0.03, function()
				ring(p, 0.5, 3 + I.tier, I.pal.glow, 0.35, 8, 0.25)
			end)
		end
		shake(I.at, 1.4 + I.tier * 0.2, 90)
	end
	sound(langOf(I).sound, I.at, 0.6, langOf(I).pitch)
end
SHAPES.spikes = function(_d, I)
	local L = langOf(I)
	local from = I.ground(I.at + I.dir * 3)
	local len = (I.to - I.at).Magnitude
	local n = many(I, 9)
	local w = (I.def.width or 6) * 0.25
	for k = 0, n - 1 do
		local p = from + I.dir * (len * k / n) + I.right * (math.random() - 0.5) * w * 2
		spike(p, 3 + I.tier * 0.6 + math.random() * 2, w + math.random() * 0.5, solidColor(I), L.solid, 0.6, I.right * (math.random() - 0.5) * 0.7, k * 0.035)
		if k % 3 == 0 then
			task.delay(k * 0.035, function()
				flourish(I, p + Vector3.new(0, 1, 0), 0.5)
			end)
		end
	end
	shake(I.at, 0.6 + I.tier * 0.25, 70)
	landSound(I, I.at, 0.8)
end
SHAPES.nova = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius
	flash(g + Vector3.new(0, 2, 0), I.pal.glow, r * 0.7, 0.45)
	disc(g, r + 1, I.pal.core, 0.55, 0.4 + I.tier * 0.1, if I.def.element == "frost" then ICE else Enum.Material.Neon)
	ring(g, 1, r, I.pal.glow, 0.5, many(I, 14), 0.5)
	local n = many(I, 6)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		flourish(I, g + Vector3.new(math.cos(a) * r * 0.55, 1, math.sin(a) * r * 0.55), 0.5)
	end
	if I.tier >= 4 then
		shake(g, 0.8 + I.tier * 0.3, 90)
	end
	landSound(I, g, 0.8)
end
SHAPES.shockwave = function(_d, I)
	local g = I.ground(I.at)
	local r = I.radius
	for j = 0, math.min(3, 1 + math.floor(I.tier / 2)) do
		task.delay(j * 0.08, function()
			ring(g, 1, r * (1 - j * 0.15), if j % 2 == 0 then I.pal.glow else I.pal.core, 0.45, many(I, 12), 0.7)
		end)
	end
	disc(g, r, I.pal.core, 0.45, 0.3, if I.def.element == "sound" then Enum.Material.ForceField else Enum.Material.Neon)
	flourish(I, I.at, 0.8)
	burst(g, { tex = langOf(I).tex, color = I.pal.glow, size = NumberSequence.new(1.5, 0), life = { 0.3, 0.6 }, speed = { r, r * 1.6 }, spread = 90 }, many(I, 18))
	shake(I.at, 0.6 + I.tier * 0.3, 80)
	landSound(I, I.at, 0.9)
end
SHAPES.cone = function(_d, I)
	local range = I.range
	local cf = CFrame.lookAt(I.at + Vector3.new(0, 0.6, 0), I.at + Vector3.new(0, 0.6, 0) + I.dir)
	local holder = part({ Size = Vector3.one, CFrame = cf, Transparency = 1 }, 1.4)
	local spread = math.deg(math.acos(math.clamp(I.def.arc or 0.55, -1, 1)))
	emit(emitter(holder, { tex = langOf(I).tex, color = I.pal.core, size = NumberSequence.new(1.5 + I.tier * 0.4, 0.2), life = { 0.35, 0.6 }, speed = { range * 1.4, range * 2 }, spread = spread, dirn = Enum.NormalId.Front }), many(I, 30))
	emit(emitter(holder, { tex = SPARKLE, color = I.pal.glow, size = 0.6, life = { 0.3, 0.5 }, speed = { range * 1.2, range * 1.8 }, spread = spread, dirn = Enum.NormalId.Front }), many(I, 12))
	for k = -2, 2 do
		local dir = (CFrame.fromAxisAngle(Vector3.yAxis, math.rad(spread * k / 2.5)) :: any):VectorToWorldSpace(I.dir)
		slash(I.at + dir * 2, I.at + dir * range, if k % 2 == 0 then I.pal.glow else I.pal.core, 0.3, 0.35, 0)
	end
	hitAll(I, I.targets, 0.5)
	landSound(I, I.at, 0.6)
end
SHAPES.slash = function(_d, I)
	local cf = CFrame.lookAt(I.at, I.at + I.dir) * CFrame.new(0, 0.2, -1.5)
	local r = (I.range or 12) * 0.6
	crescent(cf * CFrame.Angles(0, 0, math.rad(math.random(-25, 25))), r, I.pal.glow, 0.28, many(I, 7), 0.8 + I.tier * 0.12)
	if I.tier >= 3 then
		crescent(cf * CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.rad(math.random(-25, 25))), r * 0.8, I.pal.core, 0.24, 6, 0.6)
	end
	burst(I.at + I.dir * r, { tex = SPARKS, color = I.pal.glow, size = 0.45, life = { 0.2, 0.45 }, speed = { 10, 20 }, spread = 60 }, many(I, 12))
	hitAll(I, I.targets, 0.5)
	sound(SLASH, I.at, 0.7, 0.9 + I.tier * 0.05)
end
SHAPES.strike = function(d, I)
	local to = I.to
	local n = math.clamp(d.hits or I.def.hits or 3, 1, 10)
	local delay = I.def.delay or 0
	for k = 0, n - 1 do
		task.delay(delay + k * 0.06, function()
			local o = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (3 + I.tier * 0.4)
			slash(to + o + Vector3.new(0, 1, 0), to - o, if k % 2 == 0 then I.pal.glow else I.pal.core, 0.3 + I.tier * 0.05, 0.22)
			if k == n - 1 then
				flash(to, I.pal.glow, 3 + I.tier, 0.3)
				flourish(I, to, 0.6)
			end
		end)
	end
	sound(SLASH, to, 0.6, 1.2)
end
SHAPES.meteor = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius
	local delay = I.def.delay or 1
	local sky = g + Vector3.new(-24, 70 + I.tier * 6, -14)
	disc(g, r * 0.7, I.pal.core, delay, 0.15)
	rune(g, r * 0.55, I.pal.glow, delay, 10)
	local B = body(I, 3 + I.tier)
	local rock = part({ Shape = if B.shape then Enum.PartType.Block else Enum.PartType.Ball, Size = B.shape or (Vector3.one * (3 + I.tier)), CFrame = CFrame.new(sky), Color = B.color, Material = B.material or Enum.Material.Neon, Transparency = B.transparency or 0 }, delay + 0.3)
	light(rock, I.pal.glow, 30 + I.tier * 4, 4)
	emitter(rock, { tex = langOf(I).tex, color = I.pal.core, size = NumberSequence.new(3 + I.tier * 0.5, 0.5), life = { 0.4, 0.8 }, speed = { 1, 3 }, rate = 30 + I.tier * 10 })
	tween(rock, delay, { CFrame = CFrame.new(g + Vector3.new(0, 1.5, 0)) * CFrame.Angles(2, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(delay, function()
		flash(g + Vector3.new(0, 3, 0), I.pal.glow, r * 1.3, 0.6)
		disc(g, r + 3, I.pal.core, 0.7, 1)
		ring(g, 2, r + 2, I.pal.glow, 0.6, many(I, 14), 0.9)
		chunks(g, many(I, 8), solidColor(I), langOf(I).solid, r, 1.2)
		for k = 0, 3 do
			local a = k / 4 * math.pi * 2
			flourish(I, g + Vector3.new(math.cos(a) * r * 0.4, 1, math.sin(a) * r * 0.4), 0.9)
		end
		shake(g, 1.5 + I.tier * 0.3, 140)
		landSound(I, g, 1)
	end)
end
SHAPES.pillar = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius
	pillar(g, r * 0.7, 30 + I.tier * 6, I.pal.glow, 0.8 + I.tier * 0.06)
	disc(g, r, I.pal.core, 0.6, 0.3)
	rune(g, r, I.pal.glow, 0.7, many(I, 10))
	burst(g + Vector3.new(0, 2, 0), { tex = langOf(I).tex, color = I.pal.glow, size = NumberSequence.new(1.4, 0), life = { 0.6, 1.2 }, speed = { 4, 10 }, accel = Vector3.new(0, 10, 0) }, many(I, 22))
	flourish(I, g + Vector3.new(0, 1, 0), 1)
	if I.tier >= 4 then
		shake(g, 0.6 + I.tier * 0.3, 80)
	end
	landSound(I, g, 0.8)
end
SHAPES.smite = function(_d, I)
	local g = I.ground(I.to)
	if I.def.element == "lightning" then
		zigzag(g + Vector3.new(0, 45, 0), g, I.pal.glow, 0.5 + I.tier * 0.1, 0.35, 8, 2.4)
	end
	lance(g + Vector3.new(0, 45, 0), g, I.pal.core, I.pal.glow, 1 + I.tier * 0.3, 0.4)
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 5 + I.tier, 0.35)
	ring(g, 0.5, I.radius, I.pal.glow, 0.4, 10)
	flourish(I, g + Vector3.new(0, 1, 0), 0.8)
	landSound(I, g, 0.7)
end
SHAPES.implode = function(_d, I)
	local g = I.ground(I.to)
	local c = g + Vector3.new(0, 3, 0)
	local delay = I.def.delay or 0.6
	local r = I.radius
	local core = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, CFrame = CFrame.new(c), Color = if I.def.element == "void" then Color3.new(0, 0, 0) else I.pal.core, Material = if I.def.element == "water" then Enum.Material.Glass else Enum.Material.Neon, Transparency = 0.1 }, delay + 0.8)
	tween(core, delay, { Size = Vector3.one * (2 + I.tier) })
	orbit(function()
		return c
	end, many(I, 8), r, 2, I.pal.glow, delay, { size = Vector3.new(0.25, 0.25, 2.4), speed = 9, inward = true })
	task.delay(delay, function()
		implode(c, I.pal, r, I.tier >= 5)
		tween(core, 0.3, { Size = Vector3.one * 0.1, Transparency = 1 })
		if I.tier >= 4 then
			shake(c, 1 + I.tier * 0.3, 110)
		end
		landSound(I, c, 0.8)
	end)
end
SHAPES.eruption = function(_d, I)
	local L = langOf(I)
	local c = I.ground(I.to)
	local r = I.radius
	local list = spots(I, c, r * 0.8, many(I, 5))
	for i, p in list do
		if i <= 8 then
			spike(p, 4 + I.tier * 0.8, 1.6 + I.tier * 0.2, solidColor(I), L.solid, 0.7, nil, 0.05 * (i - 1))
			task.delay(0.05 * (i - 1), function()
				flourish(I, p + Vector3.new(0, 1, 0), 0.6)
			end)
		end
	end
	disc(c, r, I.pal.glow, 0.5, 0.2)
	shake(c, 0.6 + I.tier * 0.25, 70)
	landSound(I, c, 0.9)
end
SHAPES.rain = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius
	rune(c, r, I.pal.glow, I.duration, many(I, 10))
	local n = Q(many(I, 14))
	local size = 0.5 + I.tier * 0.12
	for k = 1, n do
		task.delay((k / n) * I.duration, function()
			local a, rr = math.random() * math.pi * 2, math.sqrt(math.random()) * r
			local hit = c + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			shoot(I, hit + Vector3.new(-6, 40, -3), hit, size, 150, if k % 2 == 0 then function()
				flash(hit + Vector3.new(0, 0.5, 0), I.pal.glow, 2.5 + I.tier * 0.4, 0.25, false)
				if k % 4 == 0 then
					flourish(I, hit + Vector3.new(0, 0.5, 0), 0.4)
				end
			end else nil)
		end)
	end
	if I.tier >= 5 then
		shake(c, 1.2, 90)
	end
	landSound(I, c, 0.6)
end
local function fieldBase(I: any, c: Vector3, r: number, seconds: number)
	local L = langOf(I)
	rune(c, r, I.pal.core, seconds, many(I, 12))
	areaEmitter(c + Vector3.new(0, 1, 0), Vector3.new(r * 1.5, 1.5, r * 1.5), {
		tex = L.tex, color = I.pal.core, light = if L.tex == SMOKE then 0.3 else 1,
		size = if L.tex == SMOKE then NumberSequence.new(3, 6) else NumberSequence.new(0.8, 0),
		life = { 1, 1.6 }, speed = { 0.5, 2 }, rate = 10 + I.tier * 4,
		transp = NumberSequence.new(0.35, 1), accel = Vector3.new(0, 2, 0),
	}, seconds)
end
SHAPES.field = function(_d, I)
	local c = I.ground(if I.def.center == "self" then I.at else I.to)
	local r = I.radius
	fieldBase(I, c, r, I.duration)
	local glow = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r * 2, r * 2), CFrame = CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90)), Color = I.pal.core, Transparency = 1 }, I.duration + 1)
	light(glow, I.pal.glow, r * 1.4, 1.5)
	tween(glow, 0.3, { Transparency = 0.75 })
	tween(glow, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
	if I.def.pull then
		orbit(function()
			return c + Vector3.new(0, 0.5, 0)
		end, many(I, 8), r * 0.9, 4, I.pal.glow, I.duration, { size = Vector3.new(0.25, 0.25, 2.2), speed = 6, inward = true })
	end
	if I.def.heal or I.def.guard then
		bubble(c, r * 2, I.pal.glow, I.duration, Enum.Material.ForceField)
	end
	landSound(I, c, 0.5)
end
SHAPES.storm = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius
	cloud(c, r, I.duration, I.pal.dark:Lerp(Color3.fromRGB(60, 62, 80), 0.6))
	fieldBase(I, c, r, I.duration)
	for k = 0, 2 do
		task.delay(0.2 + k * 0.15, function()
			SkillFx.stormBolt(I, spots(I, c, r, 1)[1])
		end)
	end
	shake(c, 0.8 + I.tier * 0.2, 110)
	landSound(I, c, 0.8)
end
-- one bolt of a storm, in its element (lightning zig-zags; anything else falls as a shaft)
function SkillFx.stormBolt(I: any, at: Vector3)
	local g = I.ground(at)
	if I.def.element == "lightning" or I.def.element == "sound" then
		zigzag(g + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g, I.pal.glow, 0.5 + I.tier * 0.06, 0.3, 7, 2.2)
	else
		lance(g + Vector3.new(0, 40, 0), g, I.pal.core, I.pal.glow, 0.8 + I.tier * 0.1, 0.3)
	end
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 5, 0.3, false)
	flourish(I, g + Vector3.new(0, 1, 0), 0.6)
end
SHAPES.wall = function(_d, I)
	local L = langOf(I)
	local c = I.ground(I.to)
	local len = I.radius * 2
	local n = many(I, 7)
	for k = 0, n - 1 do
		local u = (k / math.max(1, n - 1)) * 2 - 1
		local p = c + I.right * u * len / 2
		local h = 5 + I.tier * 0.6
		local seg = part({ Size = Vector3.new(len / n + 0.4, h, 1.4), CFrame = CFrame.lookAt(p - Vector3.new(0, h, 0), p - Vector3.new(0, h, 0) + I.dir), Color = solidColor(I), Material = if L.solid == Enum.Material.Neon then Enum.Material.Glass else L.solid, Transparency = if L.solid == Enum.Material.Glass or L.solid == Enum.Material.Neon then 0.3 else 0.05 }, I.duration + 1)
		tween(seg, 0.25, { CFrame = CFrame.lookAt(p + Vector3.new(0, h / 2, 0), p + Vector3.new(0, h / 2, 0) + I.dir) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.03 * k)
		tween(seg, 0.6, { Transparency = 1, CFrame = CFrame.lookAt(p - Vector3.new(0, h * 0.6, 0), p - Vector3.new(0, h * 0.6, 0) + I.dir) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
		if k % 2 == 0 then
			local pe = emitter(seg, { tex = L.tex, color = I.pal.core, size = NumberSequence.new(1.5, 0), life = { 0.5, 0.9 }, speed = { 2, 4 }, rate = 6, accel = Vector3.new(0, 3, 0) })
			task.delay(I.duration, function()
				pe.Enabled = false
			end)
		end
	end
	flourish(I, c + Vector3.new(0, 1, 0), 0.8)
	landSound(I, c, 0.8)
end
SHAPES.orbit = function(_d, I)
	local L = langOf(I)
	local size = if L.solid == Enum.Material.Slate then Vector3.one * 0.9 elseif I.def.element == "lightning" or I.def.element == "fire" then Vector3.one * (0.6 + I.tier * 0.08) else Vector3.new(0.25, 0.25, 1.8)
	orbit(I.caster, many(I, 4), I.radius * 0.6, 2.5, I.pal.glow, I.duration, { size = size, speed = 5, material = if L.solid == Enum.Material.Slate then STONE else Enum.Material.Neon })
	orbit(I.caster, math.max(2, many(I, 2)), I.radius * 0.4, 1.5, I.pal.core, I.duration, { size = size * 0.7, speed = -7 })
	burst(I.at, { tex = L.tex, color = I.pal.glow, size = 0.6, life = { 0.3, 0.7 }, speed = { 4, 9 } }, many(I, 12))
	landSound(I, I.at, 0.5)
end
SHAPES.chain = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	local from = I.at + Vector3.new(0, 1.5, 0) + I.dir
	if I.def.element == "lightning" then
		chainFx(I, from, list, I.pal.core, I.pal.glow, 0.3 + I.tier * 0.05)
	else
		local prev = from
		for i, t in list do
			local a, b = prev, t
			task.delay((i - 1) * 0.07, function()
				lance(a, b, I.pal.core, I.pal.glow, 0.5 + I.tier * 0.08, 0.3)
				flash(b, I.pal.glow, 4, 0.25, i <= 2)
				if i <= 3 then
					flourish(I, b, 0.5)
				end
			end)
			prev = t
		end
	end
	sound(langOf(I).sound, I.at, 0.6, (langOf(I).pitch or 1) * 1.2)
end
SHAPES.dash = function(d, I)
	local from = v3(d.from, I.at)
	dashTrail(I, from, I.to, I.pal.core, math.clamp(1 + math.floor(I.tier / 2), 2, 4))
	burst(I.ground(from), { tex = langOf(I).tex, color = I.pal.glow, light = 0.4, size = NumberSequence.new(1.5, 3), life = { 0.3, 0.7 }, speed = { 4, 9 }, transp = NumberSequence.new(0.35, 1) }, many(I, 10))
	flourish(I, I.to, 0.7)
	hitAll(I, I.targets, 0.4)
	if d.target then
		flash(v3(d.target), I.pal.glow, 5, 0.3)
	end
	sound(LUNGE, I.to, 0.6, 1.1)
end
SHAPES.leap = function(d, I)
	local from = v3(d.from, I.at)
	for k = 1, 5 do
		local t = k / 6
		local p = from:Lerp(I.to, t) + Vector3.new(0, math.sin(t * math.pi) * (8 + I.tier * 2), 0)
		ghost(CFrame.lookAt(p, p + I.dir), I.pal.glow, 0.25 + k * 0.05, 0.5)
	end
	task.delay(0.15, function()
		local g = I.ground(I.to)
		disc(g, (I.radius or 9) + 2, I.pal.core, 0.5, 0.5)
		ring(g, 1, I.radius or 9, I.pal.glow, 0.45, many(I, 10))
		flourish(I, g + Vector3.new(0, 1, 0), 1)
		flash(g + Vector3.new(0, 1, 0), I.pal.glow, 6 + I.tier, 0.35)
		shake(g, 0.8 + I.tier * 0.3, 70)
		landSound(I, g, 1)
	end)
end
SHAPES.blink = function(d, I)
	local from = v3(d.from, I.at)
	blinkFx(I, from, I.to, I.pal.core, I.pal.glow)
	flourish(I, I.to, 0.6)
	if I.def.radius then
		ring(I.ground(if I.def.back then from else I.to), 1, I.def.radius, I.pal.core, 0.4, 10)
	end
end
SHAPES.dome = function(d, I)
	local r = I.radius
	local dome = bubble(I.at, r * 2, I.pal.glow, I.duration, if I.def.element == "water" then Enum.Material.Glass else Enum.Material.ForceField)
	if I.tier >= 4 then
		light(dome, I.pal.glow, r * 1.2, 1.2)
	end
	ring(I.ground(I.at), r * 0.3, r, I.pal.core, 0.6, many(I, 14), 0.8)
	for i, a in d.allies or {} do
		if i <= 6 then
			burst(v3(a), { tex = langOf(I).tex, color = I.pal.glow, size = 0.6, life = { 0.5, 1 }, speed = { 2, 5 }, accel = Vector3.new(0, 3, 0) }, 10)
		end
	end
	flourish(I, I.at + Vector3.new(0, 2, 0), 0.8)
	landSound(I, I.at, 0.6)
end
SHAPES.ward = function(_d, I)
	local L = langOf(I)
	ghost(CFrame.lookAt(I.at, I.at + I.dir), solidColor(I), math.min(I.duration, 3) * 0.6, 0.3, if L.solid == Enum.Material.Neon then Enum.Material.ForceField else L.solid)
	orbit(I.caster, many(I, 3), 2, 3.5, I.pal.glow, I.duration, { size = Vector3.one * 0.35, speed = 4, rise = 1 })
	flourish(I, I.at, 0.6)
	ring(I.ground(I.at), 1, 5 + I.tier, I.pal.glow, 0.4, 10)
	landSound(I, I.at, 0.6)
end
SHAPES.aura = function(d, I)
	local L = langOf(I)
	local list = if d.allies and #d.allies > 0 then d.allies else { d.at }
	for i, a in list do
		if i <= 6 then
			local p = v3(a)
			local holder = part({ Size = Vector3.new(2, 4, 2), CFrame = CFrame.new(p), Transparency = 1 }, math.min(I.duration, 5) + 1.5)
			local pe = emitter(holder, { tex = L.tex, color = I.pal.core, size = NumberSequence.new(1, 0), life = { 0.4, 0.8 }, speed = { 2, 5 }, rate = 8 + I.tier * 3, spread = 15, accel = Vector3.new(0, 4, 0) })
			task.delay(math.min(I.duration, 5), function()
				pe.Enabled = false
			end)
			ring(I.ground(p), 0.5, 3 + I.tier * 0.4, I.pal.glow, 0.5, 8, 0.2)
		end
	end
	for k = 0, 1 do
		task.delay(k * 0.12, function()
			ring(I.at + Vector3.new(0, 1, 0), 1, 6 + k * 4 + I.tier, I.pal.glow, 0.45, 10, 0.3)
		end)
	end
	sound(PING, I.at, 0.5, 0.6 + I.tier * 0.05)
end
SHAPES.haste = function(d, I)
	local list = if d.allies and #d.allies > 0 then d.allies else { d.at }
	for i, a in list do
		if i <= 6 then
			local p = v3(a)
			for k = -1, 1 do
				slash(p + Vector3.new(k * 0.8, -1.5, 0) - I.dir * 2, p + Vector3.new(k * 0.8, -1.5, 0) + I.dir * 3, I.pal.glow, 0.15, 0.4, 0)
			end
			burst(Vector3.new(p.X, I.floor + 0.3, p.Z), { tex = langOf(I).tex, color = I.pal.glow, light = 0.4, size = NumberSequence.new(1, 2), life = { 0.3, 0.6 }, speed = { 3, 6 }, transp = NumberSequence.new(0.4, 1) }, 8)
		end
	end
	orbit(I.caster, 2, 1.6, 0.5, I.pal.core, math.min(I.duration, 4), { size = Vector3.new(0.12, 0.12, 2), speed = 10 })
	if I.def.guard then
		ghost(CFrame.lookAt(I.at - I.dir * 2, I.at), I.pal.core, 0.8, 0.4)
	end
	sound(LUNGE, I.at, 0.4, 1.6)
end
SHAPES.motes = function(d, I)
	local list = if d.healed and #d.healed > 0 then d.healed else { d.at }
	for i, hp in list do
		if i <= 6 then
			local p = v3(hp)
			flash(p + Vector3.new(0, 1, 0), I.pal.glow, 3 + I.tier, 0.45, i <= 2)
			motes(p, I.pal.glow, many(I, 14))
			ring(I.ground(p), 0.5, 3, I.pal.core, 0.5, 8, 0.2)
			if i <= 2 then
				flourish(I, p, 0.5)
			end
		end
	end
	ring(I.ground(I.at), 1, I.radius, I.pal.glow, 0.6, many(I, 10))
	if (I.def.mult or 0) > 0 then
		hitAll(I, I.targets, 0.5)
	end
	sound(PING, I.at, 0.5, 1.3)
end
SHAPES.renew = function(d, I)
	local list = if d.healed and #d.healed > 0 then d.healed else { d.at }
	for i, hp in list do
		if i <= 6 then
			local p = v3(hp)
			orbit(function()
				return p
			end, many(I, 3), 1.6, 3.5, I.pal.glow, math.min(I.duration, 4), { size = Vector3.one * 0.35, speed = 4, rise = 2 })
		end
	end
	local steps = math.min(6, math.floor(I.duration))
	for k = 0, steps - 1 do
		task.delay(k, function()
			motes(I.caster(), I.pal.glow, many(I, 6))
		end)
	end
	if I.def.element == "water" then
		areaEmitter(I.ground(I.at) + Vector3.new(0, 18, 0), Vector3.new(I.radius * 1.4, 1, I.radius * 1.4), { color = I.pal.glow, size = 0.35, life = { 1, 1.4 }, speed = { 14, 18 }, rate = 30, spread = 5, dirn = Enum.NormalId.Bottom }, I.duration)
	end
	ring(I.ground(I.at), 1, I.radius, I.pal.core, 0.7, many(I, 10))
	sound(PING, I.at, 0.5, 1.1)
end
SHAPES.cleanse = function(d, I)
	local g = I.ground(I.at)
	disc(g, I.radius, WHITE, 0.6, 0.2)
	ring(g, 1, I.radius, I.pal.glow, 0.6, many(I, 12), 0.8)
	for i, hp in d.healed or {} do
		if i <= 6 then
			local p = v3(hp)
			pillar(I.ground(p), 1.4, 10, I.pal.glow, 0.6)
			flourish(I, p, 0.5)
		end
	end
	flash(I.at, WHITE, 6, 0.4)
	sound(PING, I.at, 0.6, 1.7)
end
SHAPES.taunt = function(d, I)
	tauntWave(I, I.at, I.radius)
	disc(I.ground(I.at), I.radius * 0.4, I.pal.core, 0.5, 0.3)
	flourish(I, I.at, 0.8)
	for i, a in d.allies or {} do
		if i <= 6 then
			bubble(v3(a), 6, I.pal.glow, 1)
		end
	end
	shake(I.at, 0.6 + I.tier * 0.25, 60)
	landSound(I, I.at, 0.9)
end
SHAPES.curse = function(_d, I)
	local c = I.ground(if I.def.center == "self" then I.at else I.to)
	local r = I.radius
	local exposed = I.def.expose ~= nil
	local color = if exposed then Color3.fromRGB(255, 90, 70) else I.pal.dark:Lerp(Color3.fromRGB(120, 60, 200), 0.5)
	rune(c, r, color, math.min(I.duration, 4), many(I, 10))
	rune(c, r * 0.5, I.pal.core, math.min(I.duration, 4), 6)
	for i, t in I.targets do
		if i <= 6 then
			local mark = part({ Size = Vector3.new(1.4, 1.4, 0.2), CFrame = CFrame.new(t + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(45)), Color = color, Transparency = 0.1 }, math.min(I.duration, 4) + 0.6)
			tween(mark, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, math.min(I.duration, 4))
			flourish(I, t, 0.4)
		end
	end
	burst(c + Vector3.new(0, 1, 0), { tex = langOf(I).tex, color = color, light = 0.4, size = NumberSequence.new(1.5, 0), life = { 0.6, 1 }, speed = { 2, 5 }, accel = Vector3.new(0, -2, 0) }, many(I, 14))
	sound(PING, c, 0.5, 0.5)
end
SHAPES.construct = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	local style = d.style or (I.def.construct and I.def.construct.style) or "knight"
	flourish(I, I.to + Vector3.new(0, 1, 0), 1)
	buildConstruct(key, style, I.to, I, I.duration)
	if I.tier >= 5 then
		shake(I.to, 1.2, 70)
	end
	landSound(I, I.to, 0.8)
end

-- ── (subclasses, class upgrades) THE NEWER SHAPES: thin beams, layered beams, piercing
-- shots, a whole district's blow, binds, a marching host ──
-- a standing circle of light facing `dir` (where a beam comes out of): a faint disc and one
-- turning ring of runes
local function faceCircle(at: Vector3, dir: Vector3, radius: number, color: Color3, stay: number)
	local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(0, math.rad(90), 0)
	local inner = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, radius * 2, radius * 2), CFrame = cf, Color = color, Material = Enum.Material.ForceField, Transparency = 1 }, stay + 0.6)
	tween(inner, 0.15, { Transparency = 0.55 })
	tween(inner, 0.35, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, stay)
	local mid = Instance.new("Attachment")
	mid.Parent = inner
	local circle = CombatFx.has("magic_circle")
	local pe = emitter(mid, { tex = SPARKLE, color = color, light = 1, bright = 2, speed = { 0.01, 0.01 }, spread = 0, life = { stay + 0.3, stay + 0.3 }, dirn = Enum.NormalId.Right, locked = true,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, z = 0.1,
		size = ns2({ { 0, radius * 1.2 }, { 0.1, radius * 2.1 }, { 1, radius * 2.1 } }), transp = ns2({ { 0, 1 }, { 0.08, 0.15 }, { 0.85, 0.2 }, { 1, 1 } }) })
	pe.Texture = (if circle then CombatFx.tex("magic_circle") else CombatFx.tex("glyph_ring")) or GLOW
	pe.RotSpeed = NumberRange.new(60)
	pe:Emit(1)
	return inner
end
-- the points a many-beam spell aims at: the server's targets, then a spread round the aim
local function aimsOf(I: any, n: number): { Vector3 }
	local out = {}
	for i = 1, n do
		local t = I.targets[((i - 1) % math.max(1, #I.targets)) + 1]
		if t == nil then
			local a = (i / n - 0.5) * 1.4
			local side = I.right * math.sin(a) * (6 + I.tier)
			t = I.to + side + Vector3.new(0, (i % 3) * 0.6, 0)
		end
		out[i] = t
	end
	return out
end
-- a long, thin, precise beam: a white core inside a narrow ribbon, out of a standing circle
SHAPES.needle = function(_d, I)
	local a = I.at + Vector3.new(0, 1.6, 0) + I.dir * 1.6
	local b = I.to + Vector3.new(0, 1.6, 0)
	if #I.targets > 0 then
		b = I.targets[1] + I.dir * 30
	end
	local w = math.max(0.3, (I.def.width or 1.6) * 0.3)
	faceCircle(a, I.dir, 1.4 + I.tier * 0.15, I.pal.glow, 0.3)
	lance(a, b, I.pal.core, I.pal.glow, w, 0.26 + I.tier * 0.04)
	hitAll(I, I.targets, 0.5)
	sound(PING, I.at, 0.55, 1.6)
end
-- layered beams: circles open behind the caster in rows, and each fires a thin beam, a beat
-- apart, at its own target
SHAPES.barrage = function(_d, I)
	local n = math.clamp(I.def.count or 8, 1, 24)
	local drawn = math.min(n, if crowded() then 6 else 12)
	local aims = aimsOf(I, drawn)
	local back = CFrame.lookAt(I.at, I.at + I.dir)
	for i = 1, drawn do
		local row = (i - 1) % 3
		local col = math.floor((i - 1) / 3)
		local side = (col - (math.ceil(drawn / 3) - 1) / 2) * 2.6 * (if i % 2 == 0 then 1 else -1)
		local from = (back * CFrame.new(side, 2.2 + row * 2, 1.5 + row * 0.6)).Position
		task.delay((i - 1) * 0.05, function()
			faceCircle(from, (aims[i] - from).Unit, 0.9, I.pal.glow, 0.22)
			lance(from, aims[i], I.pal.core, I.pal.glow, 0.32 + I.tier * 0.03, 0.22)
			if i <= 4 then
				flash(aims[i], I.pal.glow, 2 + I.tier * 0.4, 0.2, false)
			end
		end)
	end
	task.delay(drawn * 0.05, function()
		hitAll(I, I.targets, 0.5)
	end)
	sound(PING, I.at, 0.6, 1.3)
end
-- a piercing shot: a quick charge in a circle, then one beam through the whole line, rings
-- strung along it
SHAPES.piercer = function(_d, I)
	local a = I.at + Vector3.new(0, 1.6, 0) + I.dir * 1.8
	local b = a + I.dir * math.max(I.range, (I.to - I.at).Magnitude)
	faceCircle(a, I.dir, 2 + I.tier * 0.3, I.pal.glow, 0.45)
	burst(a, { tex = SPARKLE, color = I.pal.glow, size = NumberSequence.new(0.6, 0), life = { 0.2, 0.3 }, speed = { -8, -4 } }, many(I, 10))
	task.delay(0.2, function()
		lance(a, b, I.pal.core, I.pal.glow, math.max(0.5, (I.def.width or 2.2) * 0.4), 0.4 + I.tier * 0.05)
		for k = 1, 4 do
			ring(a:Lerp(b, k / 5), 0.5, 2 + I.tier * 0.4, I.pal.glow, 0.3, 8, 0.2)
		end
		hitAll(I, I.targets, 0.8)
		if I.tier >= 4 then
			shake(I.at, 1 + I.tier * 0.2, 90)
		end
	end)
	sound(PING, I.at, 0.7, 0.9)
end
-- a whole district's blow: the area is marked on the ground for seconds (a wide disc, a turning
-- rune, a ring closing in, a column of light at the middle), then it all lands at once
SHAPES.cataclysm = function(_d, I)
	local g = I.ground(I.to)
	local r = math.max(12, I.radius)
	local delay = I.def.delay or 3
	disc(g, r, I.pal.dark, delay + 0.2, 0.12)
	rune(g, math.min(r * 0.5, 40), I.pal.glow, delay, 12)
	-- the ring at the edge, and one closing in on the middle (how long until it lands)
	ring(g, r, r, I.pal.glow, delay, many(I, 18), 0.4)
	ring(g, r, 2, I.pal.core, delay, many(I, 14), 0.25)
	pillar(g, 3 + I.tier * 0.4, 80 + I.tier * 10, I.pal.glow, delay, 0)
	sound(PING, g, 0.8, 0.5)
	task.delay(delay, function()
		flash(g + Vector3.new(0, 6, 0), I.pal.glow, math.min(r, 60), 0.8)
		ring(g, 4, r + 6, I.pal.glow, 0.8, many(I, 18), 1.2)
		disc(g, r + 4, I.pal.core, 0.8, 1)
		chunks(g, many(I, 10), solidColor(I), langOf(I).solid, r * 0.6, 1.6)
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			flourish(I, g + Vector3.new(math.cos(a) * r * 0.45, 1, math.sin(a) * r * 0.45), 1)
		end
		shake(g, 3 + I.tier * 0.4, r * 3)
		landSound(I, g, 1)
	end)
end
-- a bind: a circle of runes under the target and chains of light winding up round it
SHAPES.bind = function(_d, I)
	local t = I.targets[1] or I.to
	local g = I.ground(t)
	local hold = math.clamp(I.def.stun or 1.6, 0.6, 4)
	rune(g, 4 + I.tier * 0.4, I.pal.glow, hold, 10)
	local links = if crowded() then 10 else 18
	for k = 1, links do
		local a = k / links * math.pi * 4
		local y = k / links * 6
		local rr = 2.4 - k / links * 0.8
		local pos = g + Vector3.new(math.cos(a) * rr, y, math.sin(a) * rr)
		local link = part({ Size = Vector3.new(0.25, 0.5, 0.9), CFrame = CFrame.lookAt(pos, pos + Vector3.new(-math.sin(a), 0.3, math.cos(a))), Color = if k % 2 == 0 then I.pal.glow else I.pal.core, Material = Enum.Material.Glass, Transparency = 1 }, hold + 0.8)
		tween(link, 0.12, { Transparency = 0.15 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, k * 0.02)
		tween(link, 0.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	end
	flash(t, I.pal.glow, 3 + I.tier * 0.5, 0.3)
	sound(PING, t, 0.6, 0.7)
end
-- a host: several constructs at once, in a line in front of the caster (the server moves each
-- one by its unit number)
SHAPES.legion = function(d, I)
	local base = tostring(d.player) .. ":" .. d.ability
	local style = d.style or (I.def.construct and I.def.construct.style) or "knight"
	local army = math.clamp(tonumber(d.army) or I.def.army or 3, 1, 12)
	local drawn = math.min(army, if crowded() then 2 elseif I.me and SkillFx.QUALITY>=2 then 10 else 4)
	for i = 1, drawn do
		local key = base .. "#" .. i
		local old = constructs[key]
		if old then
			dissolve(old, I)
		end
		local row=math.floor((i-1)/4)
        local side=((i-1)%4-(math.min(army-row*4,4)-1)/2)*4
        local skin=if style=="horde" then ({"knight","sentinel","wolf","knight"})[(i-1)%4+1] else style
        buildConstruct(key,skin,I.to+I.right*side-I.dir*row*4,I,I.duration)
	end
	flourish(I, I.to + Vector3.new(0, 1, 0), 1)
	shake(I.to, 0.8 + I.tier * 0.2, 70)
	landSound(I, I.to, 0.8)
end

-- ── THE MONARCHS (non-canon: Hunter/MonarchMoves.luau) ──
-- Their constructs are mana given a shape (wolves, a sentinel and a court of ice, a hive and a
-- swarm, a titan of stone, a horde of iron warriors): never the dead, never a soul. Their
-- ultimates carry a crown of light over the caster, in the Monarch's own colour, on top of
-- the element's.
local MONARCH_COLOR = {
	rakan = Color3.fromRGB(255, 196, 96),
	sillad = Color3.fromRGB(190, 236, 255),
	querehsha = Color3.fromRGB(170, 255, 110),
	legia = Color3.fromRGB(255, 186, 110),
	tarnak = Color3.fromRGB(210, 218, 236),
}
FxLayers.MONARCH = MONARCH_COLOR -- (vfx layers: a Monarch's crown layer in its own colour)
local METAL = Enum.Material.Metal
-- a wolf's parts, offset (a pack is three of them)
local function wolfParts(o: Vector3, scale: number, out: { any }, alpha: boolean?)
	local function v(x, y, z)
		return Vector3.new(x, y, z) * scale
	end
	local function at(x, y, z, rot: CFrame?)
		return CFrame.new(o + v(x, y, z)) * (rot or CFrame.identity)
	end
	table.insert(out, { "body", v(1.4, 1.15, 3), at(0, 0, 0.2), "glass" })
	table.insert(out, { "chest", v(1.6, 1.4, 1.3), at(0, 0.15, -1.1), "glass" })
	table.insert(out, { "spine", v(0.3, 0.2, 3.2), at(0, 0.7, 0), "glow" })
	table.insert(out, { "head", v(1, 0.95, 1.1), at(0, 0.55, -2.1), "glass", "thrust" })
	table.insert(out, { "snout", v(0.6, 0.5, 0.9), at(0, 0.32, -2.95), "core", "thrust" })
	table.insert(out, { "eyes", v(0.85, 0.16, 0.1), at(0, 0.78, -2.67), "glow", "thrust" })
	table.insert(out, { "ears", v(0.9, 0.5, 0.25), at(0, 1.15, -1.85), "core", "thrust" })
	table.insert(out, { "legFL", v(0.36, 1.3, 0.36), at(-0.5, -1.05, -1.2), "glass", "legA" })
	table.insert(out, { "legFR", v(0.36, 1.3, 0.36), at(0.5, -1.05, -1.2), "glass", "legB" })
	table.insert(out, { "legBL", v(0.36, 1.3, 0.36), at(-0.5, -1.05, 1.2), "glass", "legB" })
	table.insert(out, { "legBR", v(0.36, 1.3, 0.36), at(0.5, -1.05, 1.2), "glass", "legA" })
	table.insert(out, { "tail", v(0.28, 0.28, 1.5), at(0, 0.55, 2.3, CFrame.Angles(math.rad(25), 0, 0)), "glow", "tail" })
	if alpha then
		table.insert(out, { "mane", v(1.8, 0.5, 1), at(0, 0.95, -1.2), "glow" })
	end
end
local function wolfPack(): { any }
	local out = {}
	wolfParts(Vector3.new(0, 0, -1.5), 1, out, true)
	wolfParts(Vector3.new(-3.2, 0, 2.2), 0.85, out)
	wolfParts(Vector3.new(3.2, 0, 2.2), 0.85, out)
	return out
end
-- an armoured warrior's parts (the iron horde), offset
local function warriorParts(o: Vector3, out: { any })
	local function at(x, y, z)
		return CFrame.new(o + Vector3.new(x, y, z))
	end
	table.insert(out, { "legL", Vector3.new(0.9, 2, 0.9), at(-0.55, -2, 0), "metal", "legA" })
	table.insert(out, { "legR", Vector3.new(0.9, 2, 0.9), at(0.55, -2, 0), "metal", "legB" })
	table.insert(out, { "body", Vector3.new(2.6, 2.2, 1.4), at(0, 0.1, 0), "metal" })
	table.insert(out, { "belt", Vector3.new(2.7, 0.35, 1.5), at(0, -0.9, 0), "glow" })
	table.insert(out, { "head", Vector3.new(1.3, 1.2, 1.2), at(0, 1.9, 0), "metal" })
	table.insert(out, { "eyes", Vector3.new(0.9, 0.2, 0.15), at(0, 2, -0.62), "glow" })
	table.insert(out, { "shield", Vector3.new(0.35, 2.6, 1.9), at(-1.75, 0, -0.4), "core" })
	table.insert(out, { "axe", Vector3.new(0.35, 0.35, 3.6), at(1.7, -0.3, -1.8), "glow", "thrust" })
end
local function horde(): { any }
	local out = {}
	warriorParts(Vector3.new(0, 0, -1.5), out)
	warriorParts(Vector3.new(-3.4, 0, 1.4), out)
	warriorParts(Vector3.new(3.4, 0, 1.4), out)
	return out
end
-- a knight of ice (the frozen court), offset
local function iceKnightParts(o: Vector3, out: { any }, crowned: boolean?)
	local function at(x, y, z)
		return CFrame.new(o + Vector3.new(x, y, z))
	end
	table.insert(out, { "legL", Vector3.new(0.8, 2.1, 0.8), at(-0.5, -2.1, 0), "ice", "legA" })
	table.insert(out, { "legR", Vector3.new(0.8, 2.1, 0.8), at(0.5, -2.1, 0), "ice", "legB" })
	table.insert(out, { "body", Vector3.new(2, 2.4, 1.1), at(0, 0.2, 0), "ice" })
	table.insert(out, { "cape", Vector3.new(2.2, 3.4, 0.2), at(0, -0.4, 0.7), "glass" })
	table.insert(out, { "head", Vector3.new(1.1, 1.2, 1.1), at(0, 2, 0), "ice" })
	table.insert(out, { "visor", Vector3.new(0.8, 0.2, 0.15), at(0, 2.05, -0.58), "glow" })
	table.insert(out, { "spear", Vector3.new(0.25, 0.25, 5.4), at(1.4, -0.2, -2), "glow", "thrust" })
	if crowned then
		table.insert(out, { "crown", Vector3.new(1.4, 0.5, 1.4), at(0, 2.85, 0), "glow" })
	end
end
local function court(): { any }
	local out = {}
	iceKnightParts(Vector3.new(0, 0, -1.6), out, true)
	iceKnightParts(Vector3.new(-3, 0, 1.2), out)
	iceKnightParts(Vector3.new(3, 0, 1.2), out)
	return out
end
-- a cloud of small insects of mana around a queen's shape
local function swarm(): { any }
	local out = {
		{ "shell", Vector3.new(7, 5, 7), CFrame.new(0, 0, 0), "glass" },
		{ "thorax", Vector3.new(1.3, 1.1, 1.6), CFrame.new(0, 0.2, -0.6), "core" },
		{ "abdomen", Vector3.new(1.5, 1.3, 2.4), CFrame.new(0, 0, 1.2), "chitin" },
		{ "head", Vector3.new(0.9, 0.8, 0.8), CFrame.new(0, 0.4, -1.7), "core", "thrust" },
		{ "eyes", Vector3.new(1, 0.25, 0.2), CFrame.new(0, 0.5, -2.1), "glow", "thrust" },
		{ "wingL", Vector3.new(3.4, 0.1, 1.5), CFrame.new(-2, 0.7, -0.2), "wing", "wingL" },
		{ "wingR", Vector3.new(3.4, 0.1, 1.5), CFrame.new(2, 0.7, -0.2), "wing", "wingR" },
	}
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2
		local y = ((k % 3) - 1) * 1.2
		table.insert(out, { "bug" .. k, Vector3.new(0.35, 0.25, 0.5), CFrame.new(math.cos(a) * 2.8, y, math.sin(a) * 2.8) * CFrame.Angles(0, -a, 0), if k % 2 == 0 then "glow" else "chitin", if k % 2 == 0 then "wingL" else "wingR" })
	end
	return out
end
STYLES.wolf = { scale = 1.25, ground = true, parts = (function()
	local out = {}
	wolfParts(Vector3.zero, 1, out, true)
	return out
end)() }
STYLES.wolfpack = { scale = 1.1, ground = true, parts = wolfPack() }
-- a sentinel of ice: tall, a spear, a crown of icicles
STYLES.sentinel = {
	scale = 1.4,
	ground = true,
	parts = {
		{ "legL", Vector3.new(0.9, 2.4, 0.9), CFrame.new(-0.6, -2.3, 0), "ice", "legA" },
		{ "legR", Vector3.new(0.9, 2.4, 0.9), CFrame.new(0.6, -2.3, 0), "ice", "legB" },
		{ "body", Vector3.new(2.3, 2.8, 1.3), CFrame.new(0, 0.3, 0), "ice" },
		{ "robe", Vector3.new(2.5, 2, 1.5), CFrame.new(0, -1.2, 0), "glass" },
		{ "head", Vector3.new(1.2, 1.3, 1.2), CFrame.new(0, 2.4, 0), "ice" },
		{ "eyes", Vector3.new(0.9, 0.2, 0.15), CFrame.new(0, 2.45, -0.63), "glow" },
		{ "iciclesL", Vector3.new(0.3, 1.2, 0.3), CFrame.new(-0.45, 3.5, 0) * CFrame.Angles(0, 0, math.rad(15)), "glow" },
		{ "icicleC", Vector3.new(0.3, 1.6, 0.3), CFrame.new(0, 3.7, 0), "glow" },
		{ "iciclesR", Vector3.new(0.3, 1.2, 0.3), CFrame.new(0.45, 3.5, 0) * CFrame.Angles(0, 0, math.rad(-15)), "glow" },
		{ "armL", Vector3.new(0.8, 2.4, 0.8), CFrame.new(-1.6, 0.2, 0), "ice" },
		{ "armR", Vector3.new(0.8, 2.4, 0.8), CFrame.new(1.6, 0.2, 0), "ice", "armR" },
		{ "spear", Vector3.new(0.28, 0.28, 6.5), CFrame.new(1.7, -0.3, -2.6), "glow", "armR" },
		{ "tip", Vector3.new(0.6, 0.6, 1.2), CFrame.new(1.7, -0.3, -6), "ice", "armR" },
	},
}
STYLES.court = { scale = 1.2, ground = true, parts = court() }
-- a hive of mana: a mound, a dome and glowing cells, drones circling it
STYLES.hive = {
	scale = 1.5,
	ground = true,
	parts = {
		{ "base", Vector3.new(4.2, 1.2, 4.2), CFrame.new(0, -1.6, 0), "chitin" },
		{ "mound", Vector3.new(3.6, 2.2, 3.6), CFrame.new(0, -0.1, 0), "chitin" },
		{ "cells", Vector3.new(3.7, 0.3, 3.7), CFrame.new(0, 0.4, 0), "glow" },
		{ "dome", Vector3.new(2.6, 1.8, 2.6), CFrame.new(0, 1.6, 0), "core" },
		{ "cells2", Vector3.new(2.7, 0.25, 2.7), CFrame.new(0, 1.9, 0), "glow" },
		{ "crown", Vector3.new(1.2, 1.4, 1.2), CFrame.new(0, 3, 0), "chitin", "thrust" },
		{ "mouth", Vector3.new(1.1, 0.8, 0.3), CFrame.new(0, -0.4, -1.85), "glow" },
	},
}
STYLES.swarm = { scale = 1.25, fly = 6, parts = swarm() }
-- a titan of stone: bigger than a golem, glowing seams, a crown of boulders
STYLES.titan = {
	scale = 2.3,
	ground = true,
	parts = {
		{ "legL", Vector3.new(1.5, 2.4, 1.5), CFrame.new(-0.95, -2.4, 0), "stone", "legA" },
		{ "legR", Vector3.new(1.5, 2.4, 1.5), CFrame.new(0.95, -2.4, 0), "stone", "legB" },
		{ "body", Vector3.new(3.4, 3, 2.2), CFrame.new(0, 0.3, 0), "stone" },
		{ "seam", Vector3.new(3.5, 0.25, 2.3), CFrame.new(0, 0.5, 0), "glow" },
		{ "hips", Vector3.new(3, 0.9, 2), CFrame.new(0, -1.4, 0), "stone" },
		{ "head", Vector3.new(1.4, 1.2, 1.4), CFrame.new(0, 2.5, -0.3), "stone" },
		{ "eyes", Vector3.new(1, 0.22, 0.2), CFrame.new(0, 2.55, -1.02), "glow" },
		{ "shoulderL", Vector3.new(1.6, 1.3, 1.6), CFrame.new(-2.2, 1.6, 0), "stone" },
		{ "shoulderR", Vector3.new(1.6, 1.3, 1.6), CFrame.new(2.2, 1.6, 0), "stone" },
		{ "armL", Vector3.new(1.3, 2.8, 1.3), CFrame.new(-2.4, -0.2, 0), "stone" },
		{ "armR", Vector3.new(1.3, 2.8, 1.3), CFrame.new(2.4, -0.2, 0), "stone", "armR" },
		{ "fistL", Vector3.new(1.8, 1.6, 1.8), CFrame.new(-2.4, -2.1, 0), "stone" },
		{ "fistR", Vector3.new(1.8, 1.6, 1.8), CFrame.new(2.4, -2.1, 0), "stone", "armR" },
		{ "crown", Vector3.new(1.8, 0.6, 1.8), CFrame.new(0, 3.35, -0.3), "glow" },
	},
}
STYLES.horde = { scale = 1.15, ground = true, parts = horde() }
-- (the looks these use: ice, metal, chitin and wing, beside glass, glow, core and stone)
local LOOKS = {
	ice = function(pal: any)
		return { Color = pal.glow, Material = ICE, Transparency = 0.18 }
	end,
	metal = function(pal: any)
		return { Color = pal.dark:Lerp(Color3.fromRGB(150, 156, 170), 0.6), Material = METAL, Transparency = 0 }
	end,
	chitin = function(pal: any)
		return { Color = pal.dark, Material = Enum.Material.Glass, Transparency = 0.1 }
	end,
	wing = function(pal: any)
		return { Color = pal.glow, Material = Enum.Material.ForceField, Transparency = 0.25 }
	end,
}
for _, st in { STYLES.wolf, STYLES.wolfpack, STYLES.sentinel, STYLES.court, STYLES.hive, STYLES.swarm, STYLES.titan, STYLES.horde } do
	st.looks = LOOKS
end

-- the crown of light over a Monarch's ultimate, and its colour at the feet of every move
local function monarchCrown(I: any, seconds: number?)
	local key = I.def.monarch
	local color = MONARCH_COLOR[key] or I.pal.glow
	local t = seconds or 1.4
	local n = Q(7)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = part({ Size = Vector3.new(0.35, 1.3, 0.35), CFrame = CFrame.new(I.at + Vector3.new(math.cos(a) * 1.1, 4.4, math.sin(a) * 1.1)), Color = color, Transparency = 1 }, t + 0.8)
		tween(p, 0.25, { Transparency = 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, k * 0.03)
		tween(p, 0.5, { Transparency = 1, CFrame = p.CFrame + Vector3.new(0, 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t)
	end
	local band = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 2.6, 2.6), CFrame = CFrame.new(I.at + Vector3.new(0, 3.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = color, Transparency = 1 }, t + 0.8)
	light(band, color, 18, 3)
	tween(band, 0.25, { Transparency = 0.35 })
	tween(band, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, t)
	ring(I.ground(I.at), 1, 9 + I.tier, color, 0.7, 14, 0.5)
end
local function monarchMark(I: any)
	local color = MONARCH_COLOR[I.def.monarch] or I.pal.glow
	disc(I.ground(I.at), 3 + I.tier * 0.5, color, 0.5, 0.12)
	burst(I.at + Vector3.new(0, 1, 0), { color = color, size = 0.5, life = { 0.4, 0.8 }, speed = { 2, 5 }, accel = Vector3.new(0, 4, 0) }, 8)
end
local function construct(d: any, I: any, style: string, at: Vector3): any
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	return buildConstruct(key, d.style or style, at, I, I.duration)
end
-- a howl or a roar: rings of sound going out, dust lifting
local function roar(I: any, at: Vector3, radius: number, color: Color3)
	local g = I.ground(at)
	for k = 0, 2 do
		task.delay(k * 0.12, function()
			ring(at + Vector3.new(0, 1.5, 0), 1, radius * (0.6 + k * 0.25), color, 0.5, 16, 0.4)
		end)
	end
	disc(g, radius, color, 0.5, 0.15, Enum.Material.ForceField)
	burst(g, { tex = SMOKE, color = Color3.fromRGB(176, 166, 150), light = 0, size = NumberSequence.new(2, 6), life = { 0.6, 1.1 }, speed = { 8, 16 }, spread = 80, transp = NumberSequence.new(0.4, 1) }, many(I, 14))
end
-- three claw marks raked across a point
local function clawMarks(I: any, at: Vector3, size: number, color: Color3)
	local look = flat(at - I.at)
	local side = look:Cross(Vector3.yAxis)
	for k = -1, 1 do
		local o = side * k * size * 0.32
		slash(at + o + Vector3.new(0, size * 0.6, 0) - look * 0.3, at + o - Vector3.new(0, size * 0.5, 0) + look * 0.3, color, 0.35, 0.3, 0)
	end
end
-- a block of ice closing over a point (frozen in place)
local function encase(I: any, at: Vector3, size: number, stay: number)
	local p = part({ Size = Vector3.one * 0.5, CFrame = CFrame.new(at) * CFrame.Angles(0, math.random() * 3, 0), Color = I.pal.glow, Material = ICE, Transparency = 0.35 }, stay + 0.8)
	tween(p, 0.18, { Size = Vector3.new(size, size * 1.3, size) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(p, 0.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, stay)
	task.delay(stay, function()
		chunks(at, 4, I.pal.glow, ICE, size, 0.6)
	end)
end

-- RAKAN, MONARCH OF FANGS
E.mon_rakan_thousand_fangs = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	local fang = Color3.fromRGB(246, 238, 222)
	monarchMark(I)
	for i, t in list do
		for j = 0, 1 do
			task.delay((i - 1) * 0.04 + j * 0.09, function()
				local from = I.at + Vector3.new((math.random() - 0.5) * 8, 9 + math.random() * 4, 0) - I.dir * 3
				projectile(from, t, fang, I.pal.glow, 0.5, 170, function()
					if j == 1 then
						flash(t, I.pal.glow, 4, 0.25, i <= 2)
						clawMarks(I, t, 2.4, fang)
					end
				end, { shape = Vector3.new(0.35, 0.35, 2.4), material = Enum.Material.Neon, trail = 0.22, rate = 12 })
			end)
		end
	end
	burst(I.at + Vector3.new(0, 6, 0) - I.dir * 2, { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.3, 0.6 }, speed = { 8, 16 } }, 16)
	shake(I.at, 1.4, 70)
	sound(SLASH, I.at, 0.9, 0.7)
end
E.mon_rakan_great_pack = function(d, I)
	local g = I.ground(I.to)
	roar(I, I.at, 18, MONARCH_COLOR.rakan)
	burst(g, { tex = SMOKE, color = Color3.fromRGB(150, 140, 120), light = 0, size = NumberSequence.new(3, 7), life = { 0.6, 1.2 }, speed = { 6, 12 }, transp = NumberSequence.new(0.4, 1) }, 14)
	construct(d, I, "wolfpack", I.to)
	monarchCrown(I)
	shake(I.at, 1.6, 80)
	sound(PING, I.at, 0.8, 0.5)
end
E.mon_rakan_fang_of_the_king = function(_d, I)
	local a = I.ground(I.at + I.dir * 2)
	local b = I.ground(I.to)
	local len = (b - a).Magnitude
	local fang = Color3.fromRGB(250, 244, 230)
	monarchCrown(I)
	-- the fang: five blocks tapering to a point, as tall as a bus, sweeping down the street
	local pieces = {}
	for k = 0, 4 do
		local h = 12 - k * 2.2
		local w = 3.4 - k * 0.6
		local p = part({ Size = Vector3.new(w, h, w * 0.7), CFrame = CFrame.lookAt(a, b) * CFrame.new(0, h / 2 + k * 0.4, k * 1.1) * CFrame.Angles(math.rad(-12 - k * 6), 0, 0), Color = if k == 0 then I.pal.glow else fang, Material = Enum.Material.Neon, Transparency = 0.05 + k * 0.08 }, 1.4)
		table.insert(pieces, p)
		light(p, I.pal.glow, 20, 2)
	end
	local travel = math.clamp(len / 120, 0.2, 0.6)
	for _, p in pieces do
		tween(p, travel, { CFrame = p.CFrame + (b - a) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(p, 0.35, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, travel)
	end
	-- the furrow it leaves: three claw lines torn down the street
	for k = -1, 1 do
		local off = I.right * k * 2.4
		local crack = part({ Size = Vector3.new(0.7, 0.12, len), CFrame = CFrame.lookAt((a + b) / 2 + off, b + off), Color = I.pal.glow, Transparency = 1 }, 2.2)
		tween(crack, 0.2, { Transparency = 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, travel * 0.5)
		tween(crack, 1.2, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, travel + 0.6)
	end
	local holder = part({ Size = Vector3.new(6, 2, len), CFrame = CFrame.lookAt((a + b) / 2, b), Transparency = 1 }, 1.8)
	emit(emitter(holder, { tex = SMOKE, color = Color3.fromRGB(176, 166, 150), light = 0, size = NumberSequence.new(2, 6), life = { 0.6, 1.1 }, speed = { 3, 7 }, transp = NumberSequence.new(0.4, 1) }), 30)
	emit(emitter(holder, { tex = SPARKS, color = I.pal.glow, size = 0.5, life = { 0.3, 0.6 }, speed = { 8, 18 } }), 30)
	task.delay(travel, function()
		for i, t in I.targets do
			if i <= 6 then
				flash(t, I.pal.glow, 6, 0.3, i <= 2)
			end
		end
		flash(b + Vector3.new(0, 3, 0), I.pal.glow, 14, 0.5)
		shake(b, 3, 140)
		sound(THUD, b, 1, 0.5)
	end)
	sound(SLASH, I.at, 1, 0.45)
end
E.mon_rakan_king_of_beasts = function(_d, I)
	local r = I.radius or 26
	local color = MONARCH_COLOR.rakan
	monarchCrown(I, 1.8)
	-- a beast's head of mana as tall as a building, rising behind you, jaws opening
	local base = CFrame.lookAt(I.at - I.dir * 6 + Vector3.new(0, 10, 0), I.at + I.dir * 20 + Vector3.new(0, 8, 0))
	local head = {
		{ Vector3.new(9, 7, 9), CFrame.new(0, 0, 0), I.pal.glow, Enum.Material.ForceField, 0.15 },
		{ Vector3.new(5, 3.4, 6), CFrame.new(0, -1.2, -6.5), I.pal.glow, Enum.Material.ForceField, 0.15 },
		{ Vector3.new(4.6, 1.4, 6), CFrame.new(0, -4.2, -6), color, Enum.Material.ForceField, 0.2 },
		{ Vector3.new(6, 0.8, 0.4), CFrame.new(0, 1.4, -4.6), color, Enum.Material.Neon, 0 },
		{ Vector3.new(1.6, 4, 1.2), CFrame.new(-3.2, 5, 1), I.pal.glow, Enum.Material.ForceField, 0.2 },
		{ Vector3.new(1.6, 4, 1.2), CFrame.new(3.2, 5, 1), I.pal.glow, Enum.Material.ForceField, 0.2 },
	}
	for i, h in head do
		local p = part({ Size = h[1], CFrame = base * CFrame.new(0, -8, 0) * h[2], Color = h[3], Material = h[4], Transparency = 1 }, 2.4)
		tween(p, 0.35, { CFrame = base * h[2], Transparency = h[5] }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		if i == 3 then
			-- the jaw drops open as it roars
			tween(p, 0.25, { CFrame = base * CFrame.new(0, -6.4, -5) * CFrame.Angles(math.rad(25), 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.35)
		end
		tween(p, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.6)
		if i == 4 then
			light(p, color, 40, 5)
		end
	end
	task.delay(0.4, function()
		roar(I, I.at, r, color)
		flash(I.at + Vector3.new(0, 4, 0), color, r * 0.9, 0.6)
		for i, t in I.targets do
			if i <= 6 then
				flash(t, I.pal.glow, 5, 0.3, false)
				clawMarks(I, t, 3, color)
			end
		end
		shake(I.at, 3.2, 160)
		sound(THUD, I.at, 1, 0.35)
	end)
	sound(PING, I.at, 0.9, 0.4)
end

-- SILLAD, THE FROST MONARCH
E.mon_sillad_glacier_lance = function(_d, I)
	local a = I.at + Vector3.new(0, 1.6, 0) + I.dir * 2
	local b = I.to + Vector3.new(0, 1.6, 0)
	local len = (b - a).Magnitude
	local w = (I.def.width or 6) * 0.55
	monarchMark(I)
	local spear = part({ Size = Vector3.new(w * 0.6, w * 0.6, 4), CFrame = CFrame.lookAt(a, b), Color = I.pal.glow, Material = ICE, Transparency = 0.1 }, 1.2)
	light(spear, I.pal.glow, 30, 4)
	tween(spear, 0.18, { Size = Vector3.new(w * 0.6, w * 0.6, len), CFrame = CFrame.lookAt((a + b) / 2, b) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tween(spear, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.5)
	lance(a, b, I.pal.core, WHITE, w, 0.5)
	-- it leaves a ridge of ice behind it
	local n = Q(9)
	for k = 1, n do
		local p = I.ground(a:Lerp(b, k / (n + 1)))
		spike(p + I.right * (math.random() - 0.5) * 2, 2.5 + math.random() * 2.5, 0.9, I.pal.glow, ICE, 1.1, I.right * (math.random() - 0.5) * 0.6, 0.02 * k)
	end
	for i, t in I.targets do
		if i <= 4 then
			encase(I, t, 3.6, 1)
		end
	end
	burst(b, { tex = SMOKE, color = I.pal.glow, light = 0.4, size = NumberSequence.new(2, 6), life = { 0.6, 1.1 }, speed = { 4, 9 }, transp = NumberSequence.new(0.3, 1) }, 14)
	shake(I.at, 1.8, 100)
	sound(PING, I.at, 0.9, 0.6)
end
E.mon_sillad_hall_of_winter = function(d, I)
	local r = I.radius or 22
	local g = I.ground(I.at)
	-- pillars of ice rise in a ring, and a hall of ice closes over them
	local n = Q(8)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85), 9, 1.6, I.pal.glow, ICE, I.duration, nil, 0.04 * k)
	end
	local dome = bubble(I.at, r * 2, I.pal.glow, I.duration, Enum.Material.Glass)
	dome.Transparency = 0.6
	light(dome, I.pal.glow, r * 1.2, 1.4)
	rune(g, r * 0.9, I.pal.glow, I.duration, 16)
	areaEmitter(I.at + Vector3.new(0, 12, 0), Vector3.new(r * 1.4, 1, r * 1.4), { tex = SPARKLE, color = WHITE, size = 0.45, life = { 1.6, 2.2 }, speed = { 4, 7 }, rate = 30, spread = 15, dirn = Enum.NormalId.Bottom }, I.duration)
	for i, a in d.allies or {} do
		if i <= 6 then
			burst(v3(a), { color = I.pal.glow, size = 0.6, life = { 0.6, 1.1 }, speed = { 2, 4 }, accel = Vector3.new(0, 3, 0) }, 10)
		end
	end
	shake(I.at, 1.2, 60)
	sound(PING, I.at, 0.8, 0.5)
end
E.mon_sillad_endless_blizzard = function(_d, I)
	local c = I.ground(I.to)
	local r = I.radius or 30
	monarchCrown(I)
	cloud(c, r, I.duration, Color3.fromRGB(196, 214, 232))
	areaEmitter(c + Vector3.new(0, 28, 0), Vector3.new(r * 1.9, 1, r * 1.9), { tex = SPARKLE, color = WHITE, size = 0.8, life = { 1.4, 2 }, speed = { 16, 24 }, rate = 90, spread = 12, dirn = Enum.NormalId.Bottom, accel = Vector3.new(10, 0, 4) }, I.duration)
	areaEmitter(c + Vector3.new(0, 2, 0), Vector3.new(r * 1.7, 2, r * 1.7), { tex = SMOKE, color = I.pal.core, light = 0.3, size = NumberSequence.new(6, 11), life = { 1.6, 2.4 }, speed = { 2, 5 }, rate = 22, transp = NumberSequence.new(0.5, 1) }, I.duration)
	-- the wind turning round the storm's eye
	orbit(function()
		return c + Vector3.new(0, 1, 0)
	end, many(I, 10), r * 0.7, 8, WHITE, I.duration, { size = Vector3.new(0.18, 0.18, 4), speed = 3, transparency = 0.35 })
	disc(c, r, I.pal.glow, 0.9, 0.4, ICE)
	local n = Q(14)
	for k = 1, n do
		task.delay((k / n) * I.duration * 0.8, function()
			local a, rr = math.random() * math.pi * 2, math.sqrt(math.random()) * r
			local hit = c + Vector3.new(math.cos(a) * rr, 0, math.sin(a) * rr)
			projectile(hit + Vector3.new(8, 40, 4), hit, I.pal.glow, I.pal.core, 0.9, 130, function()
				chunks(hit, 2, I.pal.glow, ICE, 3, 0.6)
			end, { shape = Vector3.new(0.8, 0.8, 3.2), material = ICE, trail = 0.2, rate = 5 })
		end)
	end
	shake(c, 1.4, 110)
	sound(PING, c, 0.8, 0.4)
end
E.mon_sillad_frozen_court = function(d, I)
	local g = I.ground(I.to)
	monarchCrown(I, 1.8)
	-- the court comes up out of a field of snow, between pillars of ice
	disc(g, 14, WHITE, 1, 0.3, ICE)
	for k = 0, Q(6) - 1 do
		local a = k / 6 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * 11, 0, math.sin(a) * 11), 7, 1.3, I.pal.glow, ICE, 2.4, nil, 0.05 * k)
	end
	areaEmitter(g + Vector3.new(0, 1, 0), Vector3.new(18, 1, 18), { tex = SPARKLE, color = WHITE, size = 0.5, life = { 1, 1.6 }, speed = { 2, 5 }, rate = 30, accel = Vector3.new(0, 4, 0) }, 2)
	construct(d, I, "court", I.to)
	shake(g, 1.8, 90)
	sound(PING, g, 0.9, 0.45)
end
E.mon_sillad_absolute_zero = function(_d, I)
	local r = I.radius or 24
	local g = I.ground(I.at)
	monarchCrown(I)
	-- a sphere of perfect cold swells out of you...
	local sphere = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = CFrame.new(I.at), Color = I.pal.glow, Material = ICE, Transparency = 0.3 }, 1.6)
	light(sphere, I.pal.glow, r * 2, 6)
	tween(sphere, 0.45, { Size = Vector3.one * r * 2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tween(sphere, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.9)
	flash(I.at, WHITE, r * 0.8, 0.5)
	-- ...frost runs out along the ground in a star...
	local n = Q(12)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		for j = 1, 3 do
			spike(g + dir * (r * 0.25 * j), 2 + j * 1.2, 0.9, I.pal.glow, ICE, 1.2, dir * 0.5, 0.05 * j)
		end
	end
	disc(g, r, WHITE, 1, 0.3, ICE)
	-- ...everything in it stops, encased, and then the cold lets go
	for i, t in I.targets do
		if i <= 6 then
			encase(I, t, 4, 1.4)
		end
	end
	task.delay(1.2, function()
		ring(g + Vector3.new(0, 1, 0), 2, r + 4, WHITE, 0.6, 18, 0.8)
		burst(I.at + Vector3.new(0, 2, 0), { tex = SPARKLE, color = WHITE, size = 0.8, life = { 0.8, 1.4 }, speed = { 14, 26 } }, 40)
		sound(PING, I.at, 1, 1.8)
	end)
	shake(I.at, 3, 150)
	sound(PING, I.at, 1, 0.3)
end

-- QUEREHSHA, MONARCH OF PLAGUES
local function swarmCloud(I: any, c: Vector3, r: number, seconds: number, n: number)
	orbit(function()
		return c
	end, many(I, n), r, 5, I.pal.dark, seconds, { size = Vector3.new(0.3, 0.2, 0.5), speed = 7, transparency = 0 })
	orbit(function()
		return c + Vector3.new(0, 1, 0)
	end, many(I, math.ceil(n / 2)), r * 0.6, 4, I.pal.glow, seconds, { size = Vector3.new(0.25, 0.15, 0.4), speed = -9 })
	areaEmitter(c, Vector3.new(r * 1.6, 4, r * 1.6), { tex = SPARKS, color = I.pal.dark, light = 0.2, size = 0.35, life = { 0.6, 1.1 }, speed = { 4, 9 }, rate = 50 }, seconds)
end
E.mon_querehsha_living_hive = function(d, I)
	local g = I.ground(I.to)
	chunks(g, 8, I.pal.dark, Enum.Material.Glass, 7, 0.9)
	disc(g, 9, I.pal.core, 0.6, 0.3)
	local h = construct(d, I, "hive", I.to)
	-- drones circling the hive for as long as it stands
	orbit(function()
		return if h and h.alive then h.root().Position + Vector3.new(0, 1, 0) else g
	end, many(I, 6), 5, 3, I.pal.glow, I.duration, { size = Vector3.new(0.35, 0.25, 0.6), speed = 6 })
	monarchCrown(I)
	shake(g, 1.2, 70)
	sound(PING, g, 0.8, 0.6)
end
E.mon_querehsha_swarm_without_end = function(_d, I)
	local c = I.ground(I.to) + Vector3.new(0, 3, 0)
	local r = I.radius or 30
	monarchCrown(I)
	cloud(I.ground(I.to), r, I.duration, Color3.fromRGB(40, 56, 30))
	swarmCloud(I, c, r * 0.8, I.duration, 14)
	fieldBase(I, I.ground(I.to), r, I.duration)
	shake(c, 1.2, 100)
	sound(PING, c, 0.8, 0.6)
end
E.mon_querehsha_queens_plague = function(_d, I)
	local c = I.ground(I.to) + Vector3.new(0, 2, 0)
	local r = I.radius or 20
	monarchCrown(I)
	-- a pale breath pulled tight over the spot...
	implode(c, I.pal, r, true)
	-- ...and then the blight blooms: pale flowers opening under everything in it
	task.delay(0.4, function()
		local pale = I.pal.glow:Lerp(Color3.fromRGB(230, 230, 200), 0.5)
		for i, p in spots(I, I.ground(I.to), r * 0.8, 8) do
			if i <= 8 then
				for k = 0, 3 do
					local a = k / 4 * math.pi * 2 + i
					local petal = part({ Size = Vector3.new(0.9, 0.12, 1.8), CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.2, -0.4), Color = if k % 2 == 0 then pale else I.pal.core, Transparency = 0.1 }, 2.2)
					tween(petal, 0.4, { CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.6, -1.2) * CFrame.Angles(math.rad(-50), 0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.03 * i)
					tween(petal, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.4)
				end
			end
		end
		areaEmitter(I.ground(I.to) + Vector3.new(0, 1, 0), Vector3.new(r * 1.6, 2, r * 1.6), { tex = SMOKE, color = I.pal.glow:Lerp(Color3.fromRGB(200, 200, 170), 0.4), light = 0.3, size = NumberSequence.new(4, 8), life = { 1.2, 2 }, speed = { 1, 3 }, rate = 26, transp = NumberSequence.new(0.5, 1) }, 2)
		ring(I.ground(I.to), 2, r, I.pal.core, 0.8, 16, 0.4)
		shake(c, 2.4, 120)
	end)
	sound(PING, c, 0.9, 0.35)
end
E.mon_querehsha_queen_of_insects = function(d, I)
	local at = I.to
	monarchCrown(I, 1.8)
	-- the swarm pours in from every side and takes its queen's shape
	orbit(function()
		return at + Vector3.new(0, 4, 0)
	end, many(I, 12), 16, 6, I.pal.dark, 1, { size = Vector3.new(0.3, 0.2, 0.5), speed = 8, inward = true })
	burst(at + Vector3.new(0, 5, 0), { tex = SPARKS, color = I.pal.glow, size = 0.4, life = { 0.5, 1 }, speed = { 6, 12 } }, 24)
	construct(d, I, "swarm", at)
	shake(at, 1.4, 80)
	sound(PING, at, 0.8, 0.7)
end

-- LEGIA, MONARCH OF THE BEGINNING
-- a fist of stone the size of a car, punching up out of the ground
local function stoneFist(I: any, g: Vector3, scale: number, hold: number)
	local look = flat(g - I.at)
	local base = CFrame.lookAt(g, g + look)
	local dark, glow = I.pal.dark, I.pal.glow
	local pieces = {
		{ Vector3.new(2.6, 4, 2.6), CFrame.new(0, 1.6, 0) }, -- the wrist
		{ Vector3.new(3.4, 2.4, 2.8), CFrame.new(0, 4.6, 0) }, -- the back of the hand
		{ Vector3.new(0.85, 1.2, 1.1), CFrame.new(-1.25, 6.2, -0.4) }, -- knuckles
		{ Vector3.new(0.85, 1.2, 1.1), CFrame.new(-0.42, 6.35, -0.4) },
		{ Vector3.new(0.85, 1.2, 1.1), CFrame.new(0.42, 6.35, -0.4) },
		{ Vector3.new(0.85, 1.2, 1.1), CFrame.new(1.25, 6.2, -0.4) },
		{ Vector3.new(1, 1.8, 1), CFrame.new(1.9, 4.4, -0.6) * CFrame.Angles(0, 0, math.rad(-25)) }, -- the thumb
	}
	for _, pc in pieces do
		local down = base * CFrame.new(0, -9 * scale, 0) * CFrame.new(pc[2].Position * scale) * pc[2].Rotation
		local up = base * CFrame.new(pc[2].Position * scale) * pc[2].Rotation
		local p = part({ Size = pc[1] * scale, CFrame = down, Color = dark, Material = STONE, Transparency = 0 }, hold + 1.2)
		tween(p, 0.16, { CFrame = up }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		tween(p, 0.45, { CFrame = down, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	end
	local seam = part({ Size = Vector3.new(3.5, 0.25, 2.9) * scale, CFrame = base * CFrame.new(0, -9 * scale, 0) * CFrame.new(0, 4.1 * scale, 0), Color = glow, Transparency = 0.05 }, hold + 1.2)
	tween(seam, 0.16, { CFrame = base * CFrame.new(0, 4.1 * scale, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(seam, 0.45, { CFrame = base * CFrame.new(0, -9 * scale, 0), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	light(seam, glow, 20 * scale, 3)
	chunks(g, 8, dark, STONE, 6 * scale, 1)
	burst(g, { tex = SMOKE, color = Color3.fromRGB(170, 150, 130), light = 0, size = NumberSequence.new(2 * scale, 6 * scale), life = { 0.6, 1.1 }, speed = { 5, 10 }, transp = NumberSequence.new(0.4, 1) }, 12)
	disc(g, 5 * scale, glow, 0.4, 0.3)
end
E.mon_legia_earthen_fist = function(_d, I)
	local g = I.ground(if #I.targets > 0 then I.targets[1] else I.to)
	monarchMark(I)
	stoneFist(I, g, 1, 0.7)
	flash(g + Vector3.new(0, 5, 0), I.pal.glow, 7, 0.35)
	shake(g, 1.8, 80)
	sound(THUD, g, 1, 0.55)
end
E.mon_legia_stone_titan = function(d, I)
	local g = I.ground(I.to)
	monarchCrown(I)
	-- the ground splits, and a titan climbs out of it
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * 7, 0, math.sin(a) * 7), 4, 2, I.pal.dark, STONE, 0.9, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.5, 0.03 * k)
	end
	chunks(g, 12, I.pal.dark, STONE, 12, 1.4)
	disc(g, 12, I.pal.glow, 0.7, 0.5)
	construct(d, I, "titan", I.to)
	shake(g, 2.6, 120)
	sound(THUD, g, 1, 0.3)
end
E.mon_legia_mountain_rising = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius or 18
	local hold = 1.6
	monarchCrown(I)
	-- a mountain: tiers of rock rising into a peak, out of the street, and back down again
	local tiers = {
		{ r * 1.5, 3.4, 0 },
		{ r * 1.1, 4.4, 3.2 },
		{ r * 0.75, 5.6, 7.2 },
		{ r * 0.45, 6.2, 12.4 },
		{ r * 0.2, 5, 17.6 },
	}
	for i, tr in tiers do
		local down = CFrame.new(g + Vector3.new(0, tr[3] - 24, 0)) * CFrame.Angles(0, i * 0.6, 0)
		local up = CFrame.new(g + Vector3.new(0, tr[3] + tr[2] / 2, 0)) * CFrame.Angles(0, i * 0.6, 0)
		local p = part({ Size = Vector3.new(tr[1], tr[2], tr[1] * 0.9), CFrame = down, Color = if i == #tiers then Color3.fromRGB(236, 240, 246) else I.pal.dark:Lerp(I.pal.core, i * 0.08), Material = if i == #tiers then Enum.Material.Snow else STONE, Transparency = 0 }, hold + 1.6)
		tween(p, 0.3, { CFrame = up }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.04 * i)
		tween(p, 0.6, { CFrame = down, Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	end
	local glowSeam = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, r * 2.4, r * 2.4), CFrame = CFrame.new(g + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = I.pal.glow, Transparency = 0.2 }, hold + 1)
	light(glowSeam, I.pal.glow, r * 2, 4)
	tween(glowSeam, 0.8, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
	chunks(g, 14, I.pal.dark, STONE, r * 1.2, 1.6)
	burst(g, { tex = SMOKE, color = Color3.fromRGB(176, 156, 136), light = 0, size = NumberSequence.new(6, 12), life = { 1.2, 2 }, speed = { 8, 16 }, spread = 80, transp = NumberSequence.new(0.4, 1) }, 18)
	ring(g, 3, r + 6, I.pal.glow, 0.8, 18, 1)
	shake(g, 3.6, 180)
	sound(THUD, g, 1, 0.25)
end
E.mon_legia_footfall = function(_d, I)
	local g = I.ground(I.to)
	local r = I.radius or 18
	local delay = I.def.delay or 1
	monarchCrown(I)
	-- the shadow of a foot first, then the foot
	disc(g, r * 0.9, Color3.fromRGB(30, 26, 22), delay, 0.15)
	rune(g, r * 0.7, I.pal.glow, delay, 10)
	local look = flat(I.to - I.at)
	local sky = CFrame.lookAt(g + Vector3.new(0, 70, 0), g + Vector3.new(0, 70, 0) + look)
	local foot = {
		{ Vector3.new(r * 0.9, 4, r * 1.5), CFrame.new(0, 2, 0) }, -- the sole
		{ Vector3.new(r * 0.75, 6, r * 0.9), CFrame.new(0, 6.5, r * 0.25) }, -- the heel and ankle
		{ Vector3.new(r * 0.18, 2.6, r * 0.3), CFrame.new(-r * 0.3, 1.6, -r * 0.82) }, -- toes
		{ Vector3.new(r * 0.18, 2.6, r * 0.3), CFrame.new(-r * 0.1, 1.6, -r * 0.86) },
		{ Vector3.new(r * 0.18, 2.6, r * 0.3), CFrame.new(r * 0.1, 1.6, -r * 0.84) },
		{ Vector3.new(r * 0.18, 2.6, r * 0.3), CFrame.new(r * 0.3, 1.6, -r * 0.78) },
	}
	for _, f in foot do
		local p = part({ Size = f[1], CFrame = sky * f[2], Color = I.pal.dark, Material = STONE, Transparency = 0 }, delay + 1.4)
		tween(p, delay, { CFrame = CFrame.lookAt(g, g + look) * f[2] }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(p, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, delay + 0.6)
	end
	task.delay(delay, function()
		flash(g + Vector3.new(0, 3, 0), I.pal.glow, r * 1.3, 0.6)
		disc(g, r + 6, I.pal.core, 0.8, 1.2)
		ring(g, 3, r + 8, I.pal.glow, 0.8, 18, 1.2)
		chunks(g, 14, I.pal.dark, STONE, r * 1.3, 1.5)
		burst(g, { tex = SMOKE, color = Color3.fromRGB(176, 156, 136), light = 0, size = NumberSequence.new(6, 12), life = { 1.2, 2 }, speed = { 10, 18 }, spread = 80, transp = NumberSequence.new(0.4, 1) }, 18)
		shake(g, 3.8, 180)
		sound(THUD, g, 1, 0.22)
	end)
end
E.mon_legia_the_beginning = function(d, I)
	local g = I.ground(I.at)
	local r = I.radius or 26
	local dawn = Color3.fromRGB(255, 214, 150)
	monarchCrown(I, 1.8)
	-- the street's first morning: warm light out of the ground, stone growing like trees,
	-- green where there was asphalt
	flash(I.at + Vector3.new(0, 2, 0), dawn, r, 0.9)
	pillar(g, 5, 50, dawn, 1.2)
	rays(I.at + Vector3.new(0, 3, 0), 12, r * 0.8, dawn, 1)
	disc(g, r, Color3.fromRGB(110, 200, 100), 1.4, 0.2, Enum.Material.Grass)
	for k = 0, Q(8) - 1 do
		local a = k / 8 * math.pi * 2
		spike(g + Vector3.new(math.cos(a) * r * 0.6, 0, math.sin(a) * r * 0.6), 6 + (k % 3) * 2, 1.4, I.pal.dark, STONE, 1.2, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.25, 0.05 * k)
	end
	burst(I.at + Vector3.new(0, 1, 0), { color = Color3.fromRGB(190, 255, 170), size = 0.6, life = { 0.8, 1.4 }, speed = { 6, 12 }, accel = Vector3.new(0, 4, 0) }, 30)
	ring(g, 2, r + 4, dawn, 0.9, 18, 0.8)
	for i, hp in d.healed or {} do
		if i <= 6 then
			motes(v3(hp), Color3.fromRGB(200, 255, 180), 14)
		end
	end
	for i, t in I.targets do
		if i <= 6 then
			flash(t, dawn, 5, 0.35, false)
		end
	end
	shake(I.at, 2.8, 150)
	sound(PING, I.at, 1, 0.5)
end

-- TARNAK, MONARCH OF IRON BODY
local function ironGhost(I: any, cf: CFrame, life: number)
	ghost(cf, I.pal.dark:Lerp(Color3.fromRGB(160, 166, 180), 0.6), life, 0.1, METAL)
end
E.mon_tarnak_iron_rampage = function(d, I)
	local from = v3(d.from, I.at)
	local look = flat(I.to - from)
	monarchMark(I)
	for k = 1, 3 do
		local p = from:Lerp(I.to, k / 4)
		ironGhost(I, CFrame.lookAt(p, p + look), 0.3 + k * 0.1)
	end
	-- the furrows where it ran, and sparks off the iron
	for k = -1, 1, 2 do
		local off = look:Cross(Vector3.yAxis) * k * 0.8
		local len = (I.to - from).Magnitude
		local f = part({ Size = Vector3.new(0.5, 0.1, len), CFrame = CFrame.lookAt(I.ground((from + I.to) / 2) + off, I.ground(I.to) + off), Color = I.pal.glow, Transparency = 0.1 }, 1.4)
		tween(f, 1.2, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	burst(I.ground(from), { tex = SPARKS, color = Color3.fromRGB(255, 220, 160), size = 0.45, life = { 0.3, 0.6 }, speed = { 10, 22 }, spread = 60 }, 20)
	flash(I.to + look * 2, WHITE, 8, 0.3)
	hitAll(I, I.targets, 0.6)
	shake(I.to, 1.8, 70)
	sound(THUD, I.to, 1, 0.55)
end
E.mon_tarnak_horde_call = function(d, I)
	local g = I.ground(I.to)
	-- the drum, and iron warriors marching up out of the ground
	for k = 0, 2 do
		task.delay(k * 0.18, function()
			ring(I.ground(I.at), 1, 10 + k * 5, MONARCH_COLOR.tarnak, 0.5, 14, 0.6)
			sound(THUD, I.at, 0.8, 0.5 + k * 0.05)
		end)
	end
	chunks(g, 8, I.pal.dark, STONE, 8, 1)
	construct(d, I, "horde", I.to)
	shake(g, 1.4, 70)
end
E.mon_tarnak_unbroken = function(d, I)
	local r = I.radius or 20
	local g = I.ground(I.at)
	local steel = I.pal.dark:Lerp(Color3.fromRGB(170, 176, 190), 0.7)
	monarchMark(I)
	-- a ring of iron shields rises round everyone, and a dome of iron-hard mana over them
	local n = Q(12)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local p = g + Vector3.new(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85)
		local out = p + Vector3.new(math.cos(a), 0, math.sin(a))
		local s = part({ Size = Vector3.new(r * 0.45, 6, 0.5), CFrame = CFrame.lookAt(p - Vector3.new(0, 4, 0), out - Vector3.new(0, 4, 0)), Color = steel, Material = METAL, Transparency = 0 }, I.duration + 1)
		tween(s, 0.25, { CFrame = CFrame.lookAt(p + Vector3.new(0, 3, 0), out + Vector3.new(0, 3, 0)) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.02 * k)
		tween(s, 0.6, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, I.duration)
	end
	local dome = bubble(I.at, r * 2, MONARCH_COLOR.tarnak, I.duration, Enum.Material.ForceField)
	light(dome, MONARCH_COLOR.tarnak, r, 1.2)
	burst(I.at + Vector3.new(0, 3, 0), { tex = SPARKS, color = Color3.fromRGB(255, 220, 160), size = 0.45, life = { 0.3, 0.6 }, speed = { 8, 18 } }, 18)
	for i, a in d.allies or {} do
		if i <= 6 then
			bubble(v3(a), 6.5, MONARCH_COLOR.tarnak, 0.6)
		end
	end
	shake(I.at, 1.2, 60)
	sound(THUD, I.at, 1, 0.7)
end
E.mon_tarnak_endless_horde = function(d, I)
	local g = I.ground(I.to)
	monarchCrown(I, 1.8)
	-- (two rings, not four: the horde itself is most of this effect's parts)
	for k = 0, 1 do
		task.delay(k * 0.22, function()
			ring(I.ground(I.at), 1, 14 + k * 12, MONARCH_COLOR.tarnak, 0.55, 12, 0.7)
		end)
	end
	-- iron banners stand up behind the horde
	for k = -2, 2 do
		local p = g + I.right * k * 4 + I.dir * 6
		spike(p, 9, 0.6, MONARCH_COLOR.tarnak, METAL, I.duration * 0.5, nil, 0.05 * (k + 2))
	end
	rune(g, 10, I.pal.glow, 1.4, 12)
	chunks(g, 10, I.pal.dark, STONE, 10, 1.2)
	construct(d, I, "horde", I.to)
	shake(g, 2.4, 110)
	sound(THUD, g, 1, 0.4)
end
E.mon_tarnak_body_of_iron = function(_d, I)
	local r = I.radius or 24
	local g = I.ground(I.at)
	monarchCrown(I)
	-- you ring like a struck bell: iron over your body, and rings of iron going out
	ironGhost(I, CFrame.lookAt(I.at, I.at + I.dir), 1.4)
	for k = 0, 2 do
		task.delay(k * 0.1, function()
			ring(I.at + Vector3.new(0, 1 + k, 0), 1, r * (0.55 + k * 0.25), MONARCH_COLOR.tarnak, 0.55, 18, 0.8)
		end)
	end
	disc(g, r, MONARCH_COLOR.tarnak, 0.6, 0.4)
	local n = Q(8)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local crack = part({ Size = Vector3.new(0.5, 0.1, r * 0.8), CFrame = CFrame.lookAt(g + dir * r * 0.45, g + dir * r), Color = I.pal.glow, Transparency = 0.1 }, 1.4)
		tween(crack, 1.1, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	burst(I.at + Vector3.new(0, 2, 0), { tex = SPARKS, color = Color3.fromRGB(255, 226, 170), size = 0.6, life = { 0.4, 0.8 }, speed = { 18, 32 } }, 30)
	for i, t in I.targets do
		if i <= 6 then
			flash(t, WHITE, 5, 0.3, false)
		end
	end
	shake(I.at, 3.2, 150)
	sound(THUD, I.at, 1, 0.3)
end

-- a cast gathering: a circle at the caster's feet in the element, rising light, for the cast time
function SkillFx.cast(d: any)
	if type(d) ~= "table" or not ctx.root then
		return
	end
	local ok, err = pcall(function()
		-- (the cast's message says who and where, not which way: they are facing it)
		if d.dir == nil then
			local model = d.player and ctx.characterOf(d.player)
			local hrp = model and model:FindFirstChild("HumanoidRootPart")
			if hrp then
				local look = hrp.CFrame.LookVector
				d = table.clone(d)
				d.dir = { look.X, 0, look.Z }
			end
		end
		local I = info(d)
		local t = math.clamp(tonumber(d.cast) or 0.3, 0.05, 2)
		local g = I.ground(I.at)
		-- the gathering, in the move's element
		ctx.sound("magic." .. tostring(d.element or I.def.element or "arcane") .. ".charge", I.at, 0.8, nil, { tier = I.tier })
		-- (a class's own wind-up: client/FxHands, and nothing under it)
		if FxHands.cast(I, t) then
			return
		end
		-- (a circle of signs is a caster's; the others brace: client/FxLayers draws that)
		local class = d.casterClass or I.def.class
		if not pics("glyph_ring", "plane") or class == "mage" or class == "healer" then
			rune(g, 1.8 + I.tier * 0.35, I.pal.glow, t, many(I, 8))
		end
		local holder = part({ Size = Vector3.new(3, 0.5, 3), CFrame = CFrame.new(g + Vector3.new(0, 0.3, 0)), Transparency = 1 }, t + 1)
		local pe = emitter(holder, { tex = langOf(I).tex, color = I.pal.glow, size = NumberSequence.new(0.6, 0), life = { 0.4, 0.7 }, speed = { 3, 6 }, rate = 30 + I.tier * 8, spread = 15, accel = Vector3.new(0, 4, 0) })
		light(holder, I.pal.glow, 10 + I.tier * 2, 2)
		-- (mana drawn in to the hands as it gathers)
		local hands = I.at + Vector3.new(0, 1, 0)
		-- (vfx layers) its wind-up layers (client/FxLayers): the element drawn in to the hands and a
		-- charge swelling on the weapon, the glyph turning at the feet (and one standing in front of
		-- a big move, a ring closing in on an S-rank's), a sky move's mark where it'll fall, the
		-- caster's body glowing
		local key = tostring(d.player) .. ":" .. tostring(d.ability)
		castAt[key] = os.clock()
		local M = FxLayers.begin(I, d)
		wound[key] = M
		pcall(FxLayers.windup, M, t)
		task.delay(t, function()
			pe.Enabled = false
			pcall(CombatFx.emitAt, "flare", CFrame.new(hands), 1, I.pal.glow, 0.8 + I.tier * 0.15)
		end)
	end)
	if not ok then
		warn("[SkillFx] cast " .. tostring(d.ability) .. ": " .. tostring(err))
	end
end

-- ── signatures with no drawing of their own yet (the owner's Studio moves in Hunter/Abilities:
-- Solar Thread, Winter Fan, Relay Flare, Glass Comet, Tidal Lock, Sunken Spire, Static Fault,
-- Cinder Orbit, Astral Drill, Glacial Reign, Thunder Vault, Solar Collapse and the rest) ──
-- A PLACEHOLDER signature for each: its own shape in its own element (the recipe's layers come
-- on top, as for every move), with a flash and a burst of its colour where it lands. The look
-- is ChatGPT's to make better (write E.<id> above and this steps aside); the move's numbers
-- and timing are not touched here.
SkillFx.PLACEHOLDER = {} :: { [string]: boolean }
for _, ab in Abilities.list do
	local id = ab.fx
	if ab.sig and type(id) == "string" and E[id] == nil and SHAPES[ab.shape] ~= nil then
		local shape = ab.shape
		SkillFx.PLACEHOLDER[id] = true
		E[id] = function(d, I)
			SHAPES[shape](d, I)
			local at = I.to or I.at
			if at then
				flash(at, I.pal.glow, 8, 0.4)
				burst(at, { color = I.pal.core, size = 0.8, life = { 0.3, 0.7 }, speed = { 5, 12 } }, 16)
			end
		end
	end
end

-- ── playing them ──
local formOnly: (any, any, boolean) -> boolean
-- does a move have an effect (its own, or its shape's)
function SkillFx.has(id: string): boolean
	local ab = Abilities.byId[id]
	return E[id] ~= nil or (ab ~= nil and ((ab.fx ~= nil and E[ab.fx] ~= nil) or SHAPES[ab.shape] ~= nil))
end
-- Keep the shape's sound and impact timing, then draw the playable part of the move.
-- Discipline cues use the same endpoints and radius as the server hit tests.
do
    local up=Vector3.new(0,1,0)
    local function mark(I,a,b,w,t)
        CombatFx.streak(a,b,I.pal.glow,w,t)
    end
    E.keel_rise=function(d,I)
        SHAPES.slash(d,I)
        for j=-3,3 do
            local p=I.ground(I.at+I.dir*(11-math.abs(j)*2)+I.right*j*3)
            mark(I,p,p+up*(9-math.abs(j))+I.dir*2,.48,.31)
        end
    end
    E.anvil_run=function(d,I)
        SHAPES.dash(d,I)
        for j=1,5 do
            local p=I.ground(I.at:Lerp(I.to,j/5))
            task.delay(.028*j,function()
                for s=-1,1,2 do mark(I,p+I.right*s*5+up*7,p,.6,.22) end
            end)
        end
    end
    E.winter_dial=function(d,I)
        SHAPES.nova(d,I)
        local p=I.ground(I.to)
        for j=1,12 do
            local a=math.pi*j/6
            local r=Vector3.new(math.sin(a),0,math.cos(a))
            mark(I,p+r*(if j%3==0 then 8 else 13),p+r*16+up*2,.32,.68)
        end
    end
    E.split_skies=function(d,I)
        SHAPES.nova(d,I)
        local fork=I.to+up*18
        for j,v in d.targets or {} do
            if j>5 then break end
            CombatFx.bolt(fork,v3(v),{width=.43,color=I.pal.core,life=.32})
        end
    end
    E.needle_exit=function(d,I)
        SHAPES.dash(d,I)
        for s=-1,1,2 do mark(I,I.at+I.right*s*3,I.to-I.right*s*2,.18,.52) end
    end
    E.silk_noose=function(d,I)
        SHAPES.nova(d,I)
        local last=I.at+I.right*13
        for j=1,14 do
            local a=math.pi*j/7
            local p=I.at+(I.right*math.cos(a)+I.dir*math.sin(a))*(13-j*.56)+up*(j*.26-2)
            mark(I,last,p,.19,.39) last=p
        end
    end
    E.iron_muster=function(d,I)
        SHAPES.nova(d,I)
        for _,t in d.targets or {} do mark(I,v3(t),I.at,.35,.35) end
    end
    E.citadel_turn=function(d,I)
        SHAPES.shockwave(d,I)
        for j=1,(d.payoff or 0) do
            local p=I.at+CFrame.Angles(0,j*math.pi/3,0):VectorToWorldSpace(I.dir)*4
            mark(I,p-up*3,p+up*4,1.4,.8)
        end
    end
    E.kite_wire=function(d,I)
        SHAPES.dash(d,I)
        if d.target then
            local p=v3(d.target)
            mark(I,I.to,p,.16,.48)
            for s=-1,1,2 do mark(I,p,I.ground(p+I.right*s*5),.26,.6) end
        end
    end
    E.far_quarry=function(d,I)
        SHAPES.nova(d,I)
        for j=1,11 do
            local p=I.ground(I.to+(I.right*math.sin(j*2.4)+I.dir*math.cos(j*2.4))*math.sqrt(j)*3.6)
            mark(I,p+up*18-I.dir*9,p,.22,.21+.015*j)
        end
    end
    E.mercy_seal=function(d,I)
        SHAPES.nova(d,I)
        local p=I.ground(I.to)
        for _,axis in {I.right,I.dir} do mark(I,p-axis*9,p+axis*9,1.35,.55) end
    end
    E.haven_lights=function(d,I)
        SHAPES.nova(d,I)
        for j,t in d.healed or {} do
            if j>6 then break end
            local p=v3(t)
            for s=-1,1,2 do mark(I,p+I.right*s*3-up*2,p+up*5,.42,.65) end
        end
    end
end
E.gull_wing=function(d,I)
	SHAPES.lance(d,I)
	for s=-1,1,2 do
		local wing=CFrame.Angles(0,s*.23,0):VectorToWorldSpace(I.dir)
		local tip=I.at+wing*I.range
		lance(I.at,tip,I.pal.core,I.pal.glow,1,.36)
	end
end
E.breakers_edge=function(d,I)
	SHAPES.wave(d,I)
	local p=I.ground(I.at)
	for s=-1,1,2 do
		local a=p+I.right*s*6
		CombatFx.streak(a+I.dir*18,a+I.dir*32,I.pal.glow,.65,.46)
	end
end
E.undertow_bell=function(d,I)
	SHAPES.meteor(d,I)
	local p=I.ground(I.to)
	for j=1,8 do
		local a=j*math.pi/4
		local ray=Vector3.new(math.cos(a),0,math.sin(a))
		CombatFx.streak(p+ray*I.radius,p+ray*3,I.pal.glow,.29,.52)
	end
	task.delay(1,function()
		CombatFx.bolt(p+Vector3.new(0,24,0),p,{width=.7,color=I.pal.core,life=.28})
	end)
end
E.last_passenger=function(d,I)
	SHAPES.strike(d,I)
	for s=-1,1,2 do
		local p=I.to+I.right*s*4
		CombatFx.streak(I.at,p,I.pal.core,.18,.24)
		CombatFx.streak(p,I.to-I.dir*3,I.pal.glow,.32,.3)
	end
end
E.harbour_oath=function(d,I)
	SHAPES.dome(d,I)
	for i=1,12 do
		local a=i*math.pi/6
		local p=I.ground(I.at)+Vector3.new(math.sin(a),0,math.cos(a))*I.radius
		CombatFx.streak(p,p+Vector3.new(0,5,0),I.pal.glow,.38,.6)
	end
end
E.lantern_fleet=function(d,I)
	SHAPES.nova(d,I)
	for i,t in d.healed or {} do
		if i>6 then break end
		local p=v3(t)
		CombatFx.shockRing(I.ground(p),I.pal.glow,3,{dur=.5,width=.16})
		CombatFx.streak(p,p+Vector3.new(0,6,0),I.pal.core,.23,.57)
	end
end

-- a move whose whole look is its form and its beats: any plain shape, when the pictures are here
-- (one that stands something up, or keeps something turning, still needs its own)
local KEEPS = { construct = true, legion = true, storm = true, field = true, taunt = true }
function formOnly(ab: any, d: any, own: boolean): boolean
	if own or not ab or KEEPS[ab.shape or d.shape or ""] then
		return false
	end
	local ok, yes = pcall(function()
		return (require(script.Parent:FindFirstChild("MoveBeats") :: any) :: any).ready()
	end)
	return ok and yes == true
end
SkillFx.formOnly = formOnly

function SkillFx.play(d: any): boolean
	if type(d) ~= "table" or type(d.ability) ~= "string" or not ctx.root then
		return false
	end
	local ab = Abilities.byId[d.ability]
	-- a signature move's own effect, or its shape drawn in its element
	local draw = (ab and ab.fx and E[ab.fx]) or E[d.ability] or (ab and SHAPES[ab.shape]) or (type(d.shape) == "string" and SHAPES[d.shape])
	local I = info(d)
    if not draw and I.slot~="G" then return false end
	local now = { element = tostring(d.element or I.def.element or "arcane"), tier = I.tier, count = 0 }
	-- (a move with a play of its own: its body is client/PlayFx, beat by beat)
	local play = type(d.play) == "string"
	-- (a class's own hand draws the whole of it: client/FxHands. A summon still calls its bodies.)
	do
		local list, wait = landing(d, I)
		I.landWait = wait
		if not play and FxHands.play(I, list, wait) then
			I.whole = true
			if I.def.kind ~= "construct" then
				local shape = I.def.shape or d.shape or "cast"
				local from = shape == "projectile" or shape == "volley" or shape == "lance" or shape == "wave"
				ctx.sound("magic." .. now.element .. "." .. tostring(shape), if from then I.at else I.to, 1, nil, { tier = I.tier })
				return true
			end
			return pcall(draw, d, I)
		end
	end
	-- (a release beat that fails must not take the move's whole drawing with it)
	local okBeat, beatErr = pcall(releaseBeat, d, I)
	if not okBeat then
		warn("[SkillFx] release " .. d.ability .. ": " .. tostring(beatErr))
	end
	if play then
		local okP, errP = pcall(function()
			(require(script.Parent:WaitForChild("PlayFx")) :: any).begin(d)
		end)
		if not okP then
			warn("[SkillFx] " .. d.ability .. ": " .. tostring(errP))
		end
		ctx.sound("magic." .. now.element .. "." .. tostring(I.def.shape or "cast"), I.at, 1, nil, { tier = I.tier })
		-- (an ultimate, or an S-rank's: its moment, and the camera's)
		pcall(cinematic, I, I.to)
		if I.me and I.tier >= 4 then
			pcall(CombatFx.punch, 1.2 + (I.tier - 3) * 1.1)
		end
		return okP
	end
	soundNow = now
	local own = ab ~= nil and ((ab.fx ~= nil and E[ab.fx] ~= nil and not SkillFx.PLACEHOLDER[ab.fx]) or E[d.ability] ~= nil)
	local ultimate=I.slot=="G"
    local ok,err
    if ultimate then
        local targets,delay=landing(d,I)
        ok,err=pcall(function() require(script.Parent.UltimateStage)(I,d,targets,delay,part,if Q(12)<10 then 1 else SkillFx.QUALITY) end)
        if not ok and draw then warn(err) ultimate=false ok,err=pcall(draw,d,I)
        elseif ok and ab and ab.kind=="construct" and draw then
            -- The cinematic release does not create persistent combat units.
            ok,err=pcall(draw,d,I)
        end
    elseif formOnly(ab, d, own) then
        -- (feel) its body is client/MoveForms and client/MoveBeats: the older sketch of the same
        -- shape under it was only haze
        ok = true
    else
        ok,err=pcall(draw,d,I)
    end
	soundNow = nil
	-- (move forms) its body in real parts, by its shape and element: drawn whatever the rest did.
	-- A move with a hand-made effect of its own gets a lighter one under it.
	local okForm, formed = pcall(function(...) if ultimate then return 0 end return MoveForms.play(...) end, d, I, { root = ctx.root, quality = SkillFx.QUALITY, share = if own then 0.55 else 1 })
	I.forms = if okForm then formed else 0
	if ok then
		-- (v-flash) a move that drew no flourish where it landed still lands: its impact beat
		-- there when it gets there (and an S-rank or ultimate's cinematic with it)
		local list, wait = landing(d, I)
		-- (vfx layers) one that flies or reaches: its travel layers on the way (a ribbon of light,
		-- sparks shed, the element's own trail)
		if not ultimate and I.M and I.M.recipe.travels then
			pcall(FxLayers.travel, I.M, handsOf(I), list[1], wait)
		end
		task.delay(wait, function()
			if I.beats == 0 then
				for i, at in list do
					impactBeat(I, at, if i == 1 then 1.1 else 0.8)
				end
			end
			cinematic(I, list[1])
			if d.surge and list[1] then CombatFx.shockRing(I.ground(list[1]),I.pal.glow,18,{dur=.6,width=.4,r0=1}) end
		end)
	end
	if ok and I.me then
		-- (your own big moves: the camera answers; an S-rank or ultimate gets the cinematic)
		pcall(function()
			if I.tier >= 4 then
				CombatFx.punch(1.2 + (I.tier - 3) * 1.1)
			end
		end)
	end
	if not ok then
		warn("[SkillFx] " .. d.ability .. ": " .. tostring(err))
	elseif now.count == 0 then
		-- an effect that made no sound of its own: its shape's, in its element
		local shape = I.def.shape or d.shape or "cast"
		local from = shape == "projectile" or shape == "volley" or shape == "lance" or shape == "wave"
		ctx.sound("magic." .. now.element .. "." .. tostring(shape), if from then I.at else I.to, 1, nil, { tier = I.tier })
	end
	return ok
end
-- a construct moved or struck, or a storm's bolts fell
function SkillFx.tick(d: any)
	if type(d) ~= "table" or type(d.ability) ~= "string" or not ctx.root then
		return
	end
	local ok, err = pcall(function()
		local I = info(d)
		soundNow = { element = tostring(d.element or I.def.element or "arcane"), tier = I.tier, count = 0 }
		if I.def.shape == "storm" then
			for i, t in I.targets do
				if i <= 3 then
					if d.ability == "thunderstorm" then
						strikeFromSky(I, t, 0.7)
					else
						SkillFx.stormBolt(I, t)
					end
				end
			end
			if #I.targets > 0 then
				sound(THUD, I.at, 0.5, 1.2)
			end
			return
		end
		local key = tostring(d.player) .. ":" .. d.ability
        if d.hit and d.to and d.unit==1 then
            local at=v3(d.to)
            ctx.sound(if d.style=="hawk" then "air.flick" elseif d.style=="wolf" or d.style=="wolfpack" then "beast.attack" else "bell.hit",at,.45,1.1)
            CombatFx.shockRing(at,I.pal.glow,5,{dur=.32,width=.3,r0=.5})
        end
		if type(d.unit) == "number" then
			-- (a host: one of several units; the ones past those drawn show only their blows)
			key ..= "#" .. tostring(d.unit)
		end
		local h = constructs[key]
		if not h then
			if d.hit and d.to and type(d.unit) == "number" then
				slash(v3(d.at) + Vector3.new(0, 2, 0), v3(d.to), I.pal.glow, 0.5, 0.25, 30)
			end
			return
		end
		if d.done then
			constructs[key] = nil
			dissolve(h, I)
			return
		end
		if d.at then
			moveConstruct(h, v3(d.at))
		end
		if d.hit and d.to then
			local target = v3(d.to)
			h.swing = 1
			task.delay(0.25, function()
				h.swing = 0
			end)
			if h.style == "hawk" then
				-- the hawk dives
				local sky = h.root().Position
				zigzag(sky, target, I.pal.glow, 0.25, 0.25, 4, 0.4)
				slash(target + Vector3.new(-1.5, 1.5, 0), target + Vector3.new(1.5, -1, 0), I.pal.glow, 0.4, 0.25)
			else
				local from = h.root().Position + Vector3.new(0, 1, 0)
				slash(from + I.dir * 2, target, I.pal.glow, 0.7, 0.25, 30)
				if h.style == "golem" then
					disc(I.ground(target), 6, I.pal.glow, 0.35, 0.3)
					chunks(I.ground(target), 4, I.pal.dark, STONE, 5, 0.8)
				end
			end
			flash(target, I.pal.glow, 5, 0.3, false)
			burst(target, { tex = SPARKS, color = I.pal.glow, size = 0.4, life = { 0.2, 0.4 }, speed = { 8, 16 } }, 8)
			sound(SLASH, target, 0.5, if h.style == "golem" then 0.6 else 1.1)
		end
	end)
	soundNow = nil
	if not ok then
		warn("[SkillFx] tick " .. d.ability .. ": " .. tostring(err))
	end
end

-- (how moves play: client/PlayFx draws with the same tools)
SkillFx.kit = {
	part = part, tween = tween, light = light, flash = flash, disc = disc, ring = ring, burst = burst, zigzag = zigzag, slash = slash, crescent = crescent,
	spike = spike, pillar = pillar, ghost = ghost, rune = rune, shoot = shoot, body = body, info = info, impactBeat = impactBeat, landSound = landSound,
	Q = Q, v3 = v3, flat = flat,
	debris = function(p: Instance, t: number)
		Debris:AddItem(p, t)
	end,
	characterOf = function(id: number): Model?
		return ctx.characterOf(id)
	end,
	sound = function(_kind: string, at: Vector3, volume: number, pitch: number?)
		sound(PING, at, volume, pitch)
	end,
	debrisAt = function(I: any, at: Vector3, n: number)
		pcall(CombatFx.debris, I.ground(at), Q(n), nil, 6, 0.7)
	end,
	puff = function(I: any, at: Vector3)
		burst(at, { tex = SMOKE, color = I.pal.dark, light = 0, size = NumberSequence.new(3, 6), life = { 0.5, 1 }, speed = { 3, 9 }, transp = NumberSequence.new(0.3, 1) }, 14)
	end,
}
return SkillFx
