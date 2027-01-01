--[[
	ABILITIES ON THE SCREEN (BitLeveling): what every client draws when the server says an ability was
	used (server/HunterLive: fx "ability", "abilityCast" while it winds up, "abilityTick" for what a
	summon or a storm does later).

		SkillFx.init({ root = folder, me = userId, shake = fn(at, amount, radius),
		               sound = fn(id, at, volume, pitch), characterOf = fn(userId) -> Model? })
		SkillFx.cast(msg)       -- winding up
		SkillFx.play(msg)       -- msg: the server's { ability, element, at, dir, to, targets, ... }
		SkillFx.tick(msg)       -- a summon moving or striking, a storm's bolts
		SkillFx.has(id)         -- is there a drawing for that ability
		SkillFx.palette(el)     -- { core, glow, dark } Color3s for an element
		SkillFx.kit             -- the tools client/PlayFx draws with (client/FxHands puts its own in)

	WHO DRAWS WHAT. The move itself is drawn by its class's hand (client/FxHands, client/FxMoves) out of
	the shared pieces (client/FxPieces). A move with a play of its own (Hunter/MovePlay) is drawn beat by
	beat by client/PlayFx. This file works out where everything is, plays its sound, and builds what a
	summon calls: guardians, wolves, a titan, a hawk (SHAPES.construct and legion, and the few in
	EFFECTS with a body of their own).

	Summons are made of mana: never a soul, never anything raised from the dead. Every part here is
	anchored, non-colliding, never queried or touched, and handed to Debris. A summon stays under
	SkillFx.MAX_PARTS parts; when the folder is already crowded it draws about half as much.
]]

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Abilities = require(ReplicatedStorage:WaitForChild("LifeSim"):WaitForChild("Hunter"):WaitForChild("Abilities"))
local CombatFx = require(script.Parent:WaitForChild("CombatFx"))
local Shipped = require(script.Parent:WaitForChild("FxShipped"))
local FxHands = require(script.Parent:WaitForChild("FxHands"))

local SkillFx = {}
local Watch = require(script.Parent:WaitForChild("FxWatch"))
-- how much every move draws: 0 low, 1 medium, 2 high (Settings > Graphics sets it)
SkillFx.QUALITY = 2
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
	return CombatFx.rootFolder() or ctx.root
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
	Shipped.dress(p) -- (a Neon bar is drawn as a beam of light, a stone is a chip: never a plain block)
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
	pe.Texture = CombatFx.shown(tex)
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
	Watch.emit(pe, Q(n))
end
-- one made for this alone, and told at once to throw n
local function shoot(n: number, parent: Instance, o: any)
	Watch.emit(emitter(parent, o), n)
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
	shoot(1, p, { tex = SPARKLE, color = WHITE:Lerp(color, 0.2), light = 1, bright = 6, z = 2, speed = { 0, 0 }, life = { 0.07, 0.1 }, locked = true,
		size = ns2({ { 0, s * 0.5 }, { 0.3, s * 1.6 }, { 1, s * 1.9 } }), transp = ns2({ { 0, 0 }, { 1, 1 } }) })
	shoot(1, p, { tex = GLOW, color = color, light = 1, bright = 3.5, z = 1, speed = { 0, 0 }, life = { life * 0.5, life * 0.6 }, locked = true,
		size = ns2({ { 0, s * 0.7 }, { 0.25, s * 1.3 }, { 1, s * 1.4 } }), transp = ns2({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }) })
	shoot(1, p, { tex = SHOCK, color = color, light = 1, bright = 2, z = 0.5, speed = { 0, 0 }, life = { life * 0.7, life * 0.8 }, locked = true,
		size = ns2({ { 0, s * 0.4 }, { 0.4, s * 1.6 }, { 1, s * 2 } }), transp = ns2({ { 0, 0.1 }, { 1, 1 } }) })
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
	shoot(1, mid, { tex = SHOCK, color = color, light = 1, bright = 3, z = 0.3, speed = { 0.01, 0.01 }, spread = 0, life = { life, life }, dirn = Enum.NormalId.Right,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, d * 0.12 }, { 0.5, d * 0.85 }, { 1, d } }), transp = ns2({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }) })
	shoot(1, mid, { tex = GLOW, color = color, light = 1, bright = 2, speed = { 0.01, 0.01 }, spread = 0, life = { life * 0.7, life * 0.8 }, dirn = Enum.NormalId.Right,
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, d * 0.3 }, { 1, d * 0.9 } }), transp = ns2({ { 0, 0.35 }, { 1, 1 } }) })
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
	shoot(1, p, { tex = SHOCK, color = color, light = 1, bright = 3, z = 0.3, speed = { 0.01, 0.01 }, spread = 0, life = { life, life },
		orient = Enum.ParticleOrientation.VelocityPerpendicular, size = ns2({ { 0, math.max(0.2, a) }, { 0.6, a + (b - a) * 0.85 }, { 1, math.max(0.2, b) } }), transp = ns2({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }) })
	if (height or 0.5) >= 0.45 then
		shoot(1, p, { tex = SHOCK, color = color:Lerp(WHITE, 0.3), light = 1, bright = 1.5, z = 0.2, speed = { 0.01, 0.01 }, spread = 0, life = { life * 0.8, life * 0.8 },
			size = ns2({ { 0, math.max(0.2, a * 0.8) }, { 1, math.max(0.2, b * 0.9) } }), transp = ns2({ { 0, 0.45 }, { 1, 1 } }) })
	end
	-- sparks thrown off the edge as it goes
	shoot(Q(math.clamp(n or 10, 4, 16)), p, { tex = SPARKS, color = color, light = 1, bright = 3, size = 0.35, life = { 0.25, 0.45 }, speed = { math.abs(r1 - r0) * 2, math.abs(r1 - r0) * 2.6 }, spread = 85, drag = 4 })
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
	else
		CombatFx.softTrail(trail)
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
		Watch.try("SkillFx: spriteTrail", CombatFx.spriteTrail, posOf, glow, t, { tex = "glow", size = size * 2.6, life = 0.2, every = 0.016, bright = 2.6, color1 = color })
		Watch.try("SkillFx: spriteTrail", CombatFx.spriteTrail, posOf, WHITE:Lerp(glow, 0.4), t, { tex = "streak", size = math.max(1, size * 3), aspect = 0.25, align = true, velScale = 0.03, life = 0.12, every = 0.02, bright = 3 })
	end
	Watch.after(t, function()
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
	Watch.try("SkillFx: animate", CombatFx.animate, life, function(k)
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
	Watch.after(delay or 0, function()
		pcall(function()
			Watch.emit(dust, Q(3))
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
		Watch.after(delay or 0, function()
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
	Watch.after(delay or 0, function()
		pcall(function()
			Watch.emit(motes, Q(10))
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
		local p = part({ Name = "Figure", Size = g[1], CFrame = cf * g[2], Color = color, Material = material or Enum.Material.ForceField, Transparency = transparency or 0.25 }, life + 0.1)
		tween(p, life, { Transparency = 1, Size = g[1] * 1.08 })
	end
end
-- chunks of rock (or ice) thrown out from a point
local function chunks(at: Vector3, n: number, color: Color3, material: Enum.Material, spread: number, size: number?)
	n = Q(n)
	for i = 1, n do
		local a = math.random() * math.pi * 2
		local d = spread * (0.4 + math.random() * 0.6)
		local s = (size or 1) * (0.5 + math.random() * 0.7)
		local p = part({ Shape = if i % 2 == 0 then Enum.PartType.Wedge else Enum.PartType.CornerWedge, Size = Vector3.one * s, CFrame = CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), Color = color, Material = material, Transparency = 0 }, 1.3)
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
		pe.Texture = CombatFx.shown(tex or GLOW)
		pe.RotSpeed = NumberRange.new(spec[2])
		pe.Rotation = NumberRange.new(0, 360)
		Watch.emit(pe, 1)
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
			CombatFx.softTrail(tr)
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
	Watch.after(seconds, function()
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
	Watch.emit(mouth, 1)
	flare(holder, a, color, math.min(60, width * 8), 3, life)
end

-- what a message says, worked out: positions, the ground, the colours
local function info(d: any): any
	local at = v3(d.at)
	local dir = flat(v3(d.dir, Vector3.new(0, 0, -1)))
	local floor = if type(d.floor) == "number" then d.floor else at.Y - 3
	local I: any = {
		id = d.ability,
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
	I.up = d.grade -- (how far its caster's class has come, where it is told; else read off them: client/FxGrade)
	I.class = d.casterClass or I.def.class -- (whose hand draws it: client/FxHands)
	I.model = d.player and ctx.characterOf(d.player)
	I.beats, I.decals, I.cine = 0, 0, false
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
-- (`back`: it stands behind others of a host. It is the same figure in fewer, larger pieces, and
-- the front row's runes and light are enough for all of them)
-- (nth of how many: a host's are different ones of a kind)
local function buildConstruct(key: string, style: string, at: Vector3, I: any, seconds: number, back: boolean?, nth: number?, many: number?): any
	-- a real body: one of the monsters' own, in the move's colours, on its own legs (client/CalledBodies).
	-- The figures below are for a place that has none of them
	local Called = require(script.Parent:WaitForChild("CalledBodies")) :: any
	local okB, own = Watch.try("a called body", Called.new, Called.kindOf(I.id, style), {
		at = Vector3.new(at.X, I.floor, at.Z), dir = I.dir, pal = I.pal, parent = root(), life = seconds + 2, n = nth, pack = many, mine = I.me, from = I.at,
	})
	if okB and own then
		local h: any = { parts = {}, body = own, style = style, def = STYLES[style] or STYLES.knight, pos = at, move = 0, swing = 0, alive = true }
		h.root = function(): CFrame
			return CFrame.new(own:middle())
		end
		h.place = function() end
		if not back then
			light(own.root, I.pal.glow, math.clamp(own.high * 2, 12, 24), 2)
			emitter(own.root, { color = I.pal.glow, rate = 10, size = 0.45, life = { 0.5, 1 }, speed = { 0.5, 2 }, locked = false })
			rune(I.ground(at), math.clamp(own.long * 0.8, 5, 11), I.pal.glow, 1.2, 10)
			flash(own:middle(), I.pal.glow, 9 + own.high * 0.4, 0.6)
		end
		burst(own:middle(), { color = I.pal.glow, size = 1, life = { 0.5, 1 }, speed = { 6, 14 } }, math.max(8, math.floor((if back then 12 else 30) / (1 + (many or 1) * 0.3))))
		constructs[key] = h
		Watch.after(seconds + 2.5, function()
			if constructs[key] == h then
				constructs[key] = nil
			end
		end)
		return h
	end
	local def = STYLES[style] or STYLES.knight
	if back and STYLES[style .. "Back"] then
		def = STYLES[style .. "Back"]
	end
	local pal = I.pal
	local h: any = { parts = {}, style = style, def = def, pos = at, yaw = math.atan2(-I.dir.X, -I.dir.Z), move = 0, swing = 0, alive = true }
	local s = def.scale
	for _, spec in def.parts do
		local look = spec[4]
		-- (a body you can read: only what is marked "glow" is light)
		local props: any = { Name = "Figure", Size = spec[2] * s, Color = pal.core:Lerp(pal.dark, 0.45), Transparency = 0.12, Material = Enum.Material.SmoothPlastic }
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
	if not back then
		rune(I.ground(at), 5 * s, pal.glow, 1.2, 10)
		flash(at + Vector3.new(0, 3, 0), pal.glow, 9 * s, 0.6)
	end
	-- (ten that rise at once share the sparks of a few)
	local others = 0
	for _ in constructs do
		others += 1
	end
	burst(at + Vector3.new(0, 2, 0), { color = pal.glow, size = 1, life = { 0.5, 1 }, speed = { 6, 14 } }, math.max(8, math.floor((if back then 12 else 30) / (1 + others * 0.5))))
	constructs[key] = h
	Watch.after(seconds + 2.5, function()
		if constructs[key] == h then
			constructs[key] = nil
		end
	end)
	return h
end
local function moveConstruct(h: any, to: Vector3)
	if h.body then
		h.pos = to
		h.body:go(to)
		return
	end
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
	if h.body then
		if not h.body.gone and not h.body.leaving then
			local at = h.body:middle()
			h.body:drop(0.8)
			burst(at, { color = I.pal.glow, size = 1.2, life = { 0.6, 1.2 }, speed = { 3, 9 }, accel = Vector3.new(0, 6, 0) }, 24)
			flash(at, I.pal.glow, 10, 0.5)
		end
		return
	end
	-- (it went with the Gate or the street it stood in: nothing to take apart, and the new one still comes)
	if not (h.parts[1] and Watch.alive(h.parts[1].p)) then
		return
	end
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


E.arcane_guardian = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	buildConstruct(key, d.style or "knight", I.to, I, I.duration)
	sound(PING, I.to, 0.7, 0.5)
end

-- ASSASSIN


E.mana_hawk = function(d, I)
	local key = tostring(d.player) .. ":" .. d.ability
	local old = constructs[key]
	if old then
		dissolve(old, I)
	end
	buildConstruct(key, "hawk", I.at, I, I.duration)
	sound(PING, I.at, 0.6, 2.2)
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
local function rays(at: Vector3, n: number, length: number, color: Color3, life: number)
	n = Q(n)
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0.35, math.sin(a)).Unit
		local p = part({ Size = Vector3.new(0.6, 0.6, length), CFrame = CFrame.lookAt(at + dir * length / 2, at + dir * length), Color = color, Transparency = 0.3 }, life + 0.1)
		tween(p, life, { Transparency = 1, Size = Vector3.new(0.1, 0.1, length * 1.3) })
	end
end

-- HUNTER CRAFT

-- FIRE

-- FROST

-- LIGHTNING
local function strikeFromSky(I: any, at: Vector3, width: number)
	local g = I.ground(at)
	zigzag(g + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g, I.pal.glow, width, 0.3, 7, 2.2)
	zigzag(g + Vector3.new((math.random() - 0.5) * 6, 40, (math.random() - 0.5) * 6), g, I.pal.core, width * 0.5, 0.4, 6, 3)
	flash(g + Vector3.new(0, 1, 0), I.pal.glow, 6, 0.3, false)
	disc(g, 4, I.pal.glow, 0.3, 0.2)
end

-- WIND

-- EARTH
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
	grave = { tex = GLOW, solid = Enum.Material.Limestone, flourish = "motes", sound = THUD, pitch = 1.1 },
}
SkillFx.LANG = LANG
local function langOf(I: any): any
	return LANG[I.def.element or "mana"] or LANG.mana
end
-- how much of an effect to draw, by tier (E small, S big)
local function many(I: any, n: number): number
	return math.max(1, math.floor(n * (0.7 + I.tier * 0.12) + 0.5))
end

-- ══ (v-flash) THE THREE BEATS over every move (client/CombatFx's flash layer, pooled Neon) ══
local function beatCap(I: any): number
	return if I.tier >= 5 then 4 else 3
end
local function impactBeat(I: any, at: Vector3, strength: number?)
	if I.beats >= beatCap(I) then
		return
	end
	I.beats += 1
	FxHands.land(I, at, 3 + I.tier * 0.7, (strength or 1) * 0.8)
end
SkillFx.impactBeat = impactBeat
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
		wait = math.clamp((list[1] - I.at).Magnitude / (I.def.speed or 130), 0.05, 1.2) + (tonumber(I.def.delay) or 0)
	elseif type(I.def.delay) == "number" then
		-- (as long as the server waits before it hurts: a Monarch's is 3 seconds)
		wait = math.clamp(I.def.delay, 0.05, 3.5)
	end
	return list, wait
end

-- the element's flourish at a point
local FLOURISH_EXTRA = { grave = "motes", fire = "flame", frost = "flakes", lightning = "streaks", void = "inward", venom = "drips", wind = "swirl", mana = "runes", life = "leaves", holy = "motes", water = "drips", earth = "dust", physical = "sparks" }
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
		Watch.try("SkillFx: puff", CombatFx.puff, extra, CFrame.new(at), if extra == "swirl" or extra == "runes" then 1 else 8, if extra == "dust" then Color3.fromRGB(160, 140, 116) else pal.core, k)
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
	elseif el == "grave" then -- (a splinter of old bone)
		return { shape = Vector3.new(size * 0.34, size * 0.34, size * 1.7), material = Enum.Material.Limestone, color = Color3.fromRGB(226, 214, 184) }
	elseif el == "physical" then
		return { shape = Vector3.new(0.18, 0.18, size * 2.4), material = Enum.Material.Metal, color = Color3.fromRGB(220, 225, 235) }
	end
	return { color = I.pal.core }
end

local SHAPES: { [string]: (any, any) -> () } = {}
SkillFx.SHAPES = SHAPES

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
-- a long, thin, precise beam: a white core inside a narrow ribbon, out of a standing circle
-- layered beams: circles open behind the caster in rows, and each fires a thin beam, a beat
-- apart, at its own target
-- a piercing shot: a quick charge in a circle, then one beam through the whole line, rings
-- strung along it
-- a whole district's blow: the area is marked on the ground for seconds (a wide disc, a turning
-- rune, a ring closing in, a column of light at the middle), then it all lands at once
-- a bind: a circle of runes under the target and chains of light winding up round it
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
        local skin=if style=="horde" then ({"knight","sentinel","wolf","knight"})[(i-1)%4+1]
			elseif style=="wolfpack" then "wolf" -- (five beasts are five, not five packs of three)
			else style
        buildConstruct(key,skin,I.to+I.right*side-I.dir*row*4,I,I.duration,row>0,i,drawn)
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
-- the same three as they stand in a host's back rows
STYLES.wolfBack = { scale = 1.25, ground = true, parts = {
	{ "body", Vector3.new(1.5, 1.3, 3.8), CFrame.new(0, 0.05, -0.2), "glass" },
	{ "spine", Vector3.new(0.3, 0.2, 3.4), CFrame.new(0, 0.75, 0), "glow" },
	{ "head", Vector3.new(0.95, 0.9, 1.8), CFrame.new(0, 0.5, -2.5), "glass", "thrust" },
	{ "legsF", Vector3.new(1.3, 1.3, 0.4), CFrame.new(0, -1.05, -1.2), "glass", "legA" },
	{ "legsB", Vector3.new(1.3, 1.3, 0.4), CFrame.new(0, -1.05, 1.2), "glass", "legB" },
} }
STYLES.knightBack = { scale = 1.25, parts = {
	{ "body", Vector3.new(2.9, 4.6, 1.3), CFrame.new(0, -0.8, 0), "glass" },
	{ "head", Vector3.new(1.3, 1.6, 1.3), CFrame.new(0, 2.25, 0), "core" },
	{ "shield", Vector3.new(0.3, 2.6, 1.8), CFrame.new(-1.9, 0, -0.4), "core" },
	{ "sword", Vector3.new(0.3, 0.3, 4.2), CFrame.new(1.8, -0.4, -2.3), "glow", "armR" },
} }
STYLES.sentinelBack = { scale = 1.4, ground = true, parts = {
	{ "body", Vector3.new(2.9, 5.3, 1.3), CFrame.new(0, -0.9, 0), "ice" },
	{ "head", Vector3.new(1.2, 1.5, 1.2), CFrame.new(0, 2.4, 0), "ice" },
	{ "icicle", Vector3.new(0.5, 1.7, 0.5), CFrame.new(0, 3.8, 0), "glow" },
	{ "spear", Vector3.new(0.28, 0.28, 7.4), CFrame.new(1.7, -0.3, -3), "glow", "armR" },
} }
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
for _, st in { STYLES.wolf, STYLES.wolfBack, STYLES.sentinelBack, STYLES.wolfpack, STYLES.sentinel, STYLES.court, STYLES.hive, STYLES.swarm, STYLES.titan, STYLES.horde } do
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
		Watch.after(k * 0.12, function()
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

-- RAKAN, MONARCH OF FANGS
E.mon_rakan_thousand_fangs = function(_d, I)
	local list = if #I.targets > 0 then I.targets else { I.to }
	local fang = Color3.fromRGB(246, 238, 222)
	monarchMark(I)
	for i, t in list do
		for j = 0, 1 do
			Watch.after((i - 1) * 0.04 + j * 0.09, function()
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

-- SILLAD, THE FROST MONARCH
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

E.mon_tarnak_horde_call = function(d, I)
	local g = I.ground(I.to)
	-- the drum, and iron warriors marching up out of the ground
	for k = 0, 2 do
		Watch.after(k * 0.18, function()
			ring(I.ground(I.at), 1, 10 + k * 5, MONARCH_COLOR.tarnak, 0.5, 14, 0.6)
			sound(THUD, I.at, 0.8, 0.5 + k * 0.05)
		end)
	end
	chunks(g, 8, I.pal.dark, STONE, 8, 1)
	construct(d, I, "horde", I.to)
	shake(g, 1.4, 70)
end
E.mon_tarnak_endless_horde = function(d, I)
	local g = I.ground(I.to)
	monarchCrown(I, 1.8)
	-- (two rings, not four: the horde itself is most of this effect's parts)
	for k = 0, 1 do
		Watch.after(k * 0.22, function()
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

-- a cast gathering: a circle at the caster's feet in the element, rising light, for the cast time
-- your own move, in the frame you press it: its element lights at what you hold. The gathering
-- itself waits for the server's word, a tenth of a second and more on a phone
function SkillFx.press(model: any, id: string?)
	Watch.try("SkillFx: press", function()
		local ab = Abilities.byId[id or ""]
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not root or not ab then
			return
		end
		local at = (require(script.Parent:WaitForChild("WeaponFx")) :: any).muzzleOf(model) or root.Position + root.CFrame.LookVector * 1.6 + Vector3.new(0, 0.4, 0)
		CombatFx.glowAt(at, CombatFx.palette(ab.element).core, 1.3 + (tonumber(ab.tier) or 1) * 0.12, 0.2, { bright = 2 })
		if ctx.root and not ((tonumber(ab.cast) or 0) > 0) then
			local p, look = root.Position, root.CFrame.LookVector
			FxHands.press(info({ ability = ab.id, player = ctx.me, slot = ab.slot, at = { p.X, p.Y, p.Z }, dir = { look.X, 0, look.Z }, range = ab.range, radius = ab.radius }), 0.24)
		end
	end)
end

-- (an ultimate's three beats, round what its class draws: client/UltFx; anything else goes by)
local function ultimate(beat: string, I: any, ...: any)
	CombatFx.safe(function(...)
		(require(script.Parent:WaitForChild("UltFx")) :: any)[beat](I, ...)
	end, ...)
end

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
		-- the gathering, in the move's element
		ctx.sound("magic." .. tostring(d.element or I.def.element or "arcane") .. ".charge", I.at, 0.8, nil, { tier = I.tier })
		-- (a class's own wind-up: client/FxHands)
		FxHands.cast(I, t)
		ultimate("call", I, t)
	end)
	if not ok then
		Watch.fail("the wind-up of " .. tostring(d.ability), err)
	end
end

-- ── playing them ──
-- does a move have an effect (its own, or its shape's)
function SkillFx.has(id: string): boolean
	local ab = Abilities.byId[id]
	return ab ~= nil and FxHands.draws(ab.shape)
end

function SkillFx.play(d: any): boolean
	if type(d) ~= "table" or type(d.ability) ~= "string" or not ctx.root then
		return false
	end
	local ab = Abilities.byId[d.ability]
	if not ab and type(d.shape) ~= "string" then
		return false
	end
	local I = info(d)
	local element, shape = tostring(d.element or I.def.element or "arcane"), tostring(I.def.shape or d.shape or "cast")
	local cue = "magic." .. element .. "." .. shape
	-- (a move with a play of its own: its body is client/PlayFx, beat by beat)
	if type(d.play) == "string" then
		ultimate("play", I)
		local ok, err = pcall(function()
			(require(script.Parent:WaitForChild("PlayFx")) :: any).begin(d)
		end)
		if not ok then
			Watch.fail(d.ability, err)
		end
		ctx.sound(cue, I.at, 1, nil, { tier = I.tier })
		return ok
	end
	-- (a class's own hand draws the whole of it: client/FxHands)
	local list, wait = landing(d, I)
	I.landWait = wait
	ultimate("play", I, list, wait)
	if not FxHands.play(I, list, wait) then
		return false
	end
	local far = shape == "projectile" or shape == "volley" or shape == "lance" or shape == "wave"
	ctx.sound(cue, if far then I.at else I.to, 1, nil, { tier = I.tier })
	-- (what it calls: the body that stands there, walks and strikes)
	if I.def.kind == "construct" then
		local call = (ab and ab.fx and E[ab.fx]) or E[d.ability] or SHAPES[shape] or SHAPES.construct
		local ok, err = pcall(call, d, I)
		if not ok then
			Watch.fail(d.ability, err)
		end
		return ok
	end
	return true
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
            local first=constructs[key] or constructs[key.."#1"]
            local body=first and first.body
            ctx.sound(if d.style=="hawk" then "air.flick" elseif d.style=="wolf" or d.style=="wolfpack" or body and body.K.leave=="run" then "beast.attack" else "bell.hit",at,.45,1.1)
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
			if h.body then
				h.body:strike(target)
			end
			Watch.after(0.25, function()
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
		Watch.fail("a beat of " .. d.ability, err)
	end
end

-- (how moves play: client/PlayFx draws with the same tools)
SkillFx.kit = {
	part = part, tween = tween, light = light, flash = flash, ghost = ghost, body = body, info = info, landSound = landSound,
	Q = Q, v3 = v3, flat = flat, root = root, disc = disc,
	debris = function(p: Instance, t: number)
		Debris:AddItem(p, t)
	end,
	characterOf = function(id: number): Model?
		return ctx.characterOf(id)
	end,
	sound = function(_kind: string, at: Vector3, volume: number, pitch: number?)
		sound(PING, at, volume, pitch)
	end,
}
return SkillFx
