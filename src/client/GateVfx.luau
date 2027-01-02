--[[
	THE GATE, DRAWN: a whirlpool standing on its edge (BitLeveling).

	Canon: a Gate is a tear in the air with a dungeon behind it; ordinary Gates are drawn blue,
	and only a Red Gate is named for its colour (it turns red once the raid is inside). There is
	no colour per rank. This module draws one as a vertical vortex:

	  rim        two ragged rings of light at the edge, sliding past each other
	  arms       spiral arms winding inward, the inner ones turning faster than the outer
	             (the sense of everything being pulled toward the centre)
	  eye        a dark core with a bright event-horizon ring just around it
	  inflow     sparks drawn in from the rim, spiralling with the arms
	  glow       a soft halo behind, a pulsing light, mist at the base
	Every line of it is a curved Beam (no part, no texture to wait for), hung on a few unseen wheels
	that turn: it was 160 lit blocks, moved one by one every frame.

		local gate = GateVfx.new(parent, CFrame, radius, { red = false, rank = 3 })
		gate:open(1.6)                 -- grow from a pinpoint
		gate:step(dt)                  -- every frame (GateVfx.stepAll does every live one)
		gate:setRed(true)              -- a Red Gate
		gate:surge(1)                  -- flare (a break, someone entering)
		gate:close(1.4)                -- collapse, then destroy itself
	All parts are client-only, anchored, non-colliding; the wheels are moved in one BulkMoveTo.
	(Beams don't draw inside a ViewportFrame: a Gate stands in the world.)
]]

local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local GateVfx = {}
GateVfx.__index = GateVfx

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local GLOW = "rbxasset://textures/particles/explosion01_implosion_main.dds" -- (a soft round light)
local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end

local PALETTES = {
	blue = {
		rim = Color3.fromRGB(120, 190, 255),
		armOuter = Color3.fromRGB(50, 110, 255),
		armInner = Color3.fromRGB(190, 230, 255),
		horizon = Color3.fromRGB(220, 245, 255),
		eye = Color3.fromRGB(4, 8, 26),
		halo = Color3.fromRGB(60, 120, 255),
		light = Color3.fromRGB(90, 160, 255),
	},
	red = {
		rim = Color3.fromRGB(255, 110, 100),
		armOuter = Color3.fromRGB(200, 20, 30),
		armInner = Color3.fromRGB(255, 190, 170),
		horizon = Color3.fromRGB(255, 220, 210),
		eye = Color3.fromRGB(24, 2, 4),
		halo = Color3.fromRGB(220, 30, 40),
		light = Color3.fromRGB(255, 70, 60),
	},
}

-- A Gate of a known kind of place (opts.look, from Games/BitLeveling/DungeonTypes.gateLook): its
-- arms take the place's colour over the blue, and something of the place clings to its rim. Each
-- hint: n pieces round the rim, their size (at a Gate of radius 10), how far out, shape, look. They
-- stand with +Y outward (turn: laid another way). Lit ones are light (client/FxShipped.wear), solid
-- ones are splinters, stones, links: none is a block.
local NEON, GLASS, PLAIN = Enum.Material.Neon, Enum.Material.Glass, Enum.Material.SmoothPlastic
local BALLP, CYLP, WEDGE, POINT = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge, Enum.PartType.CornerWedge
local FLATWAY = CFrame.Angles(0, math.pi / 2, 0) -- (a disc facing out of the Gate)
local SPIN = CFrame.Angles(0, 0, math.pi / 2) -- (a cylinder standing outward)
GateVfx.HINTS = {
	shards = { n = 10, size = Vector3.new(0.6, 2.6, 0.5), out = 1.08, shape = POINT, material = GLASS, alpha = 0.12 },
	snow = { n = 12, size = Vector3.new(0.7, 0.7, 0.7), out = 1.05, shape = BALLP, alpha = 0.1 },
	flames = { n = 9, size = Vector3.new(1.3, 1.3, 1.3), out = 1.06, shape = BALLP },
	sparks = { n = 12, size = Vector3.new(0.18, 1.6, 0.18), out = 1.1, shape = POINT },
	leaves = { n = 9, size = Vector3.new(0.2, 1.4, 0.9), out = 1.05, shape = WEDGE, material = Enum.Material.LeafyGrass },
	bubbles = { n = 10, size = Vector3.new(0.8, 0.8, 0.8), out = 1.08, shape = BALLP, material = GLASS, alpha = 0.3 },
	bones = { n = 8, size = Vector3.new(0.5, 2, 0.45), out = 1.06, shape = POINT, material = PLAIN },
	threads = { n = 10, size = Vector3.new(2.6, 0.12, 0.12), out = 1.12, shape = CYLP, turn = SPIN, material = Enum.Material.Fabric, alpha = 0.2 },
	goo = { n = 9, size = Vector3.new(1, 1, 1), out = 1.03, shape = BALLP, material = GLASS, alpha = 0.2 },
	runes = { n = 8, size = Vector3.new(0.1, 1, 1), out = 1.12, shape = CYLP, turn = FLATWAY },
	feathers = { n = 9, size = Vector3.new(0.12, 1.9, 0.6), out = 1.08, shape = WEDGE, material = Enum.Material.Fabric },
	blocks = { n = 8, size = Vector3.new(1, 1.1, 0.9), out = 1.08, shape = POINT, material = Enum.Material.Slate },
	coins = { n = 9, size = Vector3.new(0.12, 0.8, 0.8), out = 1.07, shape = CYLP, material = Enum.Material.Foil },
	spores = { n = 14, size = Vector3.new(0.55, 0.55, 0.55), out = 1.14, shape = BALLP },
	claws = { n = 6, size = Vector3.new(0.4, 2.2, 0.35), out = 1.1, shape = POINT, material = PLAIN },
	sand = { n = 14, size = Vector3.new(0.4, 0.4, 0.4), out = 1.1, shape = BALLP, material = Enum.Material.Sand },
	gears = { n = 6, size = Vector3.new(0.3, 1.6, 1.6), out = 1.08, shape = CYLP, turn = FLATWAY, material = Enum.Material.Metal },
	thorns = { n = 12, size = Vector3.new(0.35, 1.7, 0.3), out = 1.08, shape = POINT, material = Enum.Material.Wood },
	candles = { n = 8, size = Vector3.new(0.7, 0.7, 0.7), out = 1.08, shape = BALLP },
	pages = { n = 9, size = Vector3.new(0.08, 1.3, 1), out = 1.1, shape = WEDGE, material = PLAIN },
	mirror = { n = 8, size = Vector3.new(0.12, 1.6, 1), out = 1.08, shape = WEDGE, material = GLASS, alpha = 0.2 },
	chains = { n = 10, size = Vector3.new(1.2, 0.5, 0.5), out = 1.05, shape = CYLP, turn = SPIN, material = Enum.Material.Metal },
	stars = { n = 12, size = Vector3.new(0.6, 0.6, 0.6), out = 1.16, shape = BALLP },
}

local live: { any } = {}

local function part(props: any, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Neon
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- opts: { red: boolean?, rank: number?, arms: number?, quality: "full" | "lite", thick: number?, fine: boolean? }
-- (fine: seen from up close, filling the screen, as in the opening: three times the strokes in its
-- arms, so they bend like water, and an eye that is a way down (GateVfx:well). For the one Gate a film
-- is about, never for a city's)
-- (split: each bend of light in that many straight strokes, for a Gate seen from hundreds of studs)
-- (thick: how much thicker the rim, the arms and the horizon are drawn than at a street Gate's
-- size; a Gate hundreds of studs across in the backdrop's sky, client/BackdropSkyline, needs it)
local Watch = require(script.Parent:WaitForChild("FxWatch")) :: any
function GateVfx.new(parent: Instance, center: CFrame, radius: number, opts: any?): any
	opts = opts or {}
	local self = setmetatable({}, GateVfx)
	self.center = center
	self.radius = radius
	self.rank = opts.rank or 3
	self.red = opts.red == true
	self.scale = 0
	self.time = math.random() * 10
	self.surgeAmt = 0
	self.alive = true
	-- (a weak device draws half the lines: asked for, or by client/CombatFx's own measure)
	local lite = opts.quality == "lite"
	if opts.quality == nil then
		local F = optional("CombatFx")
		lite = F ~= nil and F.tier ~= nil and F.tier() == "low"
	end
	local fine = opts.fine == true
	local thick = math.max(1, tonumber(opts.thick) or 1)
	local pal = PALETTES[if self.red then "red" else "blue"]
	-- (a known place's own colours over the blue; a Red Gate is red whatever it opened onto)
	local look = opts.look
	self.look = look
	if look and not self.red then
		pal = table.clone(PALETTES.blue)
		pal.rim, pal.armOuter, pal.armInner, pal.halo, pal.light = look.rim or pal.rim, look.swirl or pal.armOuter, look.inner or pal.armInner, look.glow or pal.halo, look.glow or pal.light
	end
	self.pal = pal
	local model = Instance.new("Model")
	model.Name = "Gate"
	model.Parent = parent
	self.model = model

	-- the basin: the dark water the arms turn on (gaps between the arms read as depth). A dark
	-- colour in Neon gives no glow and takes none: a lamp or the sky lying across it as a pale
	-- patch with a hard edge is what made it look like a board
	self.backHalo = part({ Name = "Basin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, radius * 2.05, radius * 2.05), Color = pal.eye:Lerp(pal.armOuter, 0.16), Material = NEON, Transparency = 0.04 }, model)
	self.eye = part({ Name = "Eye", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, radius * 0.5, radius * 0.5), Color = pal.eye, Material = NEON, Transparency = 0 }, model)

	-- its lines of light hang on wheels, unseen parts that turn at their own speed: { part, speed, a }
	self.wheels, self.lines, self.bits = {}, {}, {}
	self.lift = 0.2 * math.max(1, radius / 20)
	-- (side: 1 stands a little before the dark water, on whichever side it is looked at from; -1 behind it)
	local function wheel(speed: number, side: number?): any
		local w = { part = part({ Name = "Wheel", Size = Vector3.one * 0.2, Transparency = 1 }, model), speed = speed, side = side or 1 }
		table.insert(self.wheels, w)
		return w
	end
	-- one bend of light in the Gate's plane, from p0 (setting off along t0) to p1 (arriving along t1),
	-- `reach` its handles. role: whose colour it takes; u0, u1: how far down its arm it begins and ends
	local split = math.max(1, tonumber(opts.split) or 1)
	local line: any
	function line(w: any, role: string, p0: Vector3, t0: Vector3, p1: Vector3, t1: Vector3, reach: number, w0: number, w1: number, alpha: any, u0: number?, u1: number?, soft: boolean?)
		-- (split: far away Roblox draws a bend as one straight stroke, and the Gate was a pentagon: there
		-- each bend is several short ones, laid along the same curve)
		local n = if soft or reach <= 0 then 1 else split
		if n > 1 then
			local c0, c1 = p0 + t0.Unit * reach, p1 - t1.Unit * reach
			local function on(u: number): (Vector3, Vector3)
				local v = 1 - u
				return p0 * (v * v * v) + c0 * (3 * v * v * u) + c1 * (3 * v * u * u) + p1 * (u * u * u), (c0 - p0) * (3 * v * v) + (c1 - c0) * (6 * v * u) + (p1 - c1) * (3 * u * u)
			end
			local from, to = u0 or 0, u1 or 0
			for i = 0, n - 1 do
				local k0, k1 = i / n, (i + 1) / n
				local q0, d0 = on(k0)
				local q1, d1 = on(k1)
				split = 1
				line(w, role, q0, d0, q1, d1, d0.Magnitude / n / 3, w0 + (w1 - w0) * k0, w0 + (w1 - w0) * k1, alpha, from + (to - from) * k0, from + (to - from) * k1)
				split = n
			end
			return
		end
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		beam.Name = role
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, if soft then 1.4 else 2
		beam.Segments = if lite then 6 else 10
		if soft then
			beam.Texture = GLOW
			beam.TextureMode = Enum.TextureMode.Stretch
			beam.TextureSpeed = 0
		end
		beam.Transparency = if type(alpha) == "number" then NumberSequence.new(alpha) else alpha
		a.CFrame, b.CFrame = CFrame.fromMatrix(p0, t0.Unit, Vector3.zAxis:Cross(t0.Unit)), CFrame.fromMatrix(p1, t1.Unit, Vector3.zAxis:Cross(t1.Unit))
		a.Parent, b.Parent = w.part, w.part
		beam.Parent = w.part
		table.insert(self.lines, { beam = beam, a = a, b = b, p0 = p0, p1 = p1, reach = reach, w0 = w0, w1 = w1, role = role, u0 = u0 or 0, u1 = u1 or 0 })
	end
	local function round(a: number, r: number): (Vector3, Vector3)
		return Vector3.new(math.cos(a), math.sin(a), 0) * r, Vector3.new(-math.sin(a), math.cos(a), 0)
	end
	local fat = math.max(0.6, radius / 10)
	local broadest = math.max(fat, thick) -- (how thick its lines are for its size)
	-- a ring of n bends; ragged: how far each joint strays from the circle, and its lean
	local function ring(w: any, role: string, n: number, r: number, wide: number, ragged: number, alpha: any, soft: boolean?)
		local step = math.pi * 2 / n
		local joints = {}
		for i = 0, n - 1 do
			local p, t = round(i * step, r * (1 + (math.random() - 0.5) * 2 * ragged))
			t = (t + p.Unit * (math.random() - 0.5) * 4 * ragged).Unit
			joints[i] = { p = p, t = t, w = wide * (1 + (math.random() - 0.5) * 8 * ragged) }
		end
		for i = 0, n - 1 do
			local a, b = joints[i], joints[(i + 1) % n]
			line(w, role, a.p, a.t, b.p, b.t, 4 / 3 * math.tan(step / 4) * r, a.w, b.w, alpha, 0, 0, soft)
		end
	end
	local rimWheel, back = wheel(0.22), wheel(-0.13)
	self.rimWheel = rimWheel
	local rimN = if lite then 5 else 8
	ring(rimWheel, "Rim", rimN, radius * 1.0, 0.55 * broadest, 0.022, 0.05)
	ring(back, "Rim", rimN - 1, radius * 0.985, 0.34 * broadest, 0.04, 0.35)
	ring(rimWheel, "Glow", if lite then 4 else 6, radius, 3.4 * broadest, 0, 0.45, true)
	-- what of the place clings to the rim (opts.look.hint: GateVfx.HINTS)
	local hint = look and look.hint and GateVfx.HINTS[look.hint]
	if hint then
		local Shipped = optional("FxShipped")
		for i = 0, (if lite then math.ceil(hint.n * 0.6) else hint.n) - 1 do
			local a = i / hint.n * math.pi * 2 + 0.3
			local at = round(a, radius * (hint.out + (i % 2) * 0.04))
			local p: any = part({ Name = "Hint", Shape = hint.shape, Size = hint.size * fat, Color = look.hintColor or pal.rim, Transparency = hint.alpha or 0, Material = hint.material or NEON }, model)
			if not hint.material and Shipped then
				Shipped.wear(p)
			end
			table.insert(self.bits, { part = p, size = hint.size * fat, at = at, turn = CFrame.Angles(0, 0, a - math.pi / 2) * (hint.turn or CFrame.new()), wob = i * 1.7 })
		end
	end
	-- spiral arms: outer (slow) and inner (fast), winding in to the eye. Each arm is one bending line
	-- that swells in its middle and thins to a point at both ends
	local function arms(count: number, bends: number, r0: number, r1: number, twist: number, speed: number, role: string, broad: number, alpha: number, soft: boolean?, off: number?)
		local w = wheel(speed)
		local function swell(u: number): number
			return 0.62 * broad * broadest * (1 - u * 0.45) * math.max(0, math.sin(math.pi * math.min(1, u * 0.94 + 0.03))) ^ 0.7
		end
		local function along(base: number, u: number): (Vector3, Vector3)
			local r = radius * (r0 + (r1 - r0) * u)
			local p, t = round(base + u * twist, r)
			return p, p.Unit * radius * (r1 - r0) + t * r * twist -- (where it is, and how fast it goes on)
		end
		for a = 0, count - 1 do
			local base = a / count * math.pi * 2 + (off or 0)
			for i = 0, bends - 1 do
				local u0, u1 = i / bends, (i + 1) / bends
				local p0, v0 = along(base, u0)
				local p1, v1 = along(base, u1)
				line(w, role, p0, v0, p1, v1, v0.Magnitude / bends / 3, if soft then 2.6 * broad * broadest else swell(u0), if soft then 1.6 * broad * broadest else swell(u1), alpha + (1 - u0) * 0.1, u0, u1, soft)
			end
		end
	end
	local armN = if lite then 4 else 5
	arms(armN, if lite then 3 else 5, 0.97, 0.38, 3, 0.55, "Arm", if fine then 1.15 else 1, 0.05)
	arms(if lite then 3 else 4, if lite then 2 else 4, 0.62, 0.27, 2.7, 1.35, "Arm", 0.8, 0.02)
	if not lite then
		-- (a broad, dim current under them: the water isn't one flat colour; and thin threads between)
		arms(armN, 2, 1, 0.34, 2.6, 0.55, "Deep", 1.5, 0.45, true, 0.3)
		arms(armN, 4, 0.99, 0.45, 2.7, 0.7, "Arm", 0.32, 0.35, false, 0.62)
	end
	if fine then
		arms(armN, 5, 0.9, 0.5, 2.3, 0.44, "Arm", 0.24, 0.45, false, 0.95)
		arms(armN, 4, 0.8, 0.3, 2.9, 0.9, "Arm", 0.4, 0.3, false, 1.15)
	end
	-- the event horizon: a bright thin ring right around the eye
	ring(wheel(2.4), "Horizon", if lite then 4 else 6, radius * 0.27, 0.34 * broadest, 0.02, 0)
	if fine then
		self:dig(lite, broadest)
	end
	-- the halo: a soft light as wide as the Gate and more, behind all of it (it fades to nothing at both
	-- ends as well: a strip of glow this broad has edges, and stands behind the Gate as a square)
	-- (it turns to the eye: one that fills the screen is looked up at, and its light, leaning forward,
	-- would lie across the dark of it with a straight edge. So it stands well behind)
	local fade = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0.92), NumberSequenceKeypoint.new(0.36, 0.7), NumberSequenceKeypoint.new(0.5, 0.56),
		NumberSequenceKeypoint.new(0.64, 0.7), NumberSequenceKeypoint.new(0.82, 0.92), NumberSequenceKeypoint.new(1, 1),
	})
	line(wheel(0, if fine then -radius * 0.45 / self.lift else -1), "Halo", Vector3.new(-radius * 1.7, 0, 0), Vector3.xAxis, Vector3.new(radius * 1.7, 0, 0), Vector3.xAxis, 0, radius * 3.4, radius * 3.4, fade, 0, 0, true)

	-- the core: a holder for the light and the inflow emitters, turned with the arms
	local core = part({ Name = "Core", Size = Vector3.one * 0.2, Transparency = 1 }, model)
	self.core = core
	self.light = Instance.new("PointLight")
	self.light.Color = pal.light
	self.light.Range = 24 + self.rank * 8
	self.light.Brightness = 3
	self.light.Shadows = false
	self.light.Parent = core
	-- inflow: sparks born on the rim, flying at the eye, swept round with the core
	self.inflow = {}
	local emitN = if lite then 4 else 8
	for i = 0, emitN - 1 do
		local a = i / emitN * math.pi * 2
		local att = Instance.new("Attachment")
		-- +Y of the attachment points from the rim to the eye
		att.CFrame = CFrame.new(math.cos(a) * radius * 0.95, math.sin(a) * radius * 0.95, 0.1) * CFrame.Angles(0, 0, a + math.pi / 2)
		att.Parent = core
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLE
		pe.Color = ColorSequence.new(pal.rim, pal.horizon)
		pe.LightEmission = 1
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Speed = NumberRange.new(radius * 0.7, radius * 1.1)
		pe.Lifetime = NumberRange.new(0.6, 0.9)
		pe.SpreadAngle = Vector2.new(14, 14)
		pe.Rate = (if lite then 8 else 14) + self.rank * 3
		pe.LockedToPart = true
		pe.Drag = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.05) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = att
		table.insert(self.inflow, pe)
	end
	-- mist at the base and a slow cloud of motes around it
	local base = Instance.new("Attachment")
	-- (on the basin, which stands still: on the core it went round with the arms, up over the top)
	base.CFrame = CFrame.new(0, -radius * 1.02, 0)
	base.Parent = self.backHalo
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = SMOKE
	mist.Color = ColorSequence.new(pal.halo:Lerp(Color3.new(1, 1, 1), 0.5))
	mist.LightEmission = 0.3
	mist.Rate = if lite then 3 else 6
	mist.Lifetime = NumberRange.new(3, 5)
	mist.Speed = NumberRange.new(0.5, 1.5)
	mist.SpreadAngle = Vector2.new(180, 15)
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * (if fine then 0.15 else 0.35)), NumberSequenceKeypoint.new(1, radius * (if fine then 0.35 else 0.8)) })
	mist.Transparency = NumberSequence.new(0.78, 1)
	mist.Parent = base
	self.mist = mist
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = SPARKLE
	motes.Color = ColorSequence.new(pal.rim)
	motes.LightEmission = 1
	motes.Rate = 6 + self.rank * 2
	motes.Lifetime = NumberRange.new(2, 3.5)
	motes.Speed = NumberRange.new(0.3, 1)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Size = NumberSequence.new(0.25, 0)
	motes.Shape = Enum.ParticleEmitterShape.Sphere
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	motes.Parent = core
	self.motes = motes
	-- (v-fx) a swirl laid over its face, turning (the core turns with the arms; its Z is the
	-- Gate's facing): Roblox's ring-of-light texture, or the generated vortex once published
	local okFx, CombatFx = pcall(function()
		return require(script.Parent:FindFirstChild("CombatFx") :: any)
	end)
	self.fx = if okFx then CombatFx else nil
	-- (not on a fine one: its own strokes are the water, and a flat picture laid over them would
	-- only cut the scene where it crosses the Gate)
	for _, face in if fine then {} else { Enum.NormalId.Front, Enum.NormalId.Back } do
		local swirl = Instance.new("ParticleEmitter")
		swirl.Texture = (okFx and CombatFx and CombatFx.has("vortex") and CombatFx.tex("vortex")) or "rbxasset://textures/particles/forcefield_vortex_main.dds"
		swirl.Color = ColorSequence.new(pal.armInner, pal.rim)
		swirl.LightEmission = 1
		swirl.Brightness = 2
		swirl.LockedToPart = true
		swirl.EmissionDirection = face
		swirl.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		swirl.Speed = NumberRange.new(0.01)
		swirl.Lifetime = NumberRange.new(2.4, 2.4)
		swirl.Rate = if lite then 0.8 else 1.4
		swirl.Rotation = NumberRange.new(0, 360)
		swirl.RotSpeed = NumberRange.new(-70, -40)
		swirl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 2.3), NumberSequenceKeypoint.new(1, radius * 0.6) })
		swirl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
		swirl.Parent = core
		self.swirls = self.swirls or {}
		table.insert(self.swirls, swirl)
	end
	self.crackleAt = 0

	self.parts = {}
	for _, w in self.wheels do
		table.insert(self.parts, w.part)
	end
	for _, b in self.bits do
		table.insert(self.parts, b.part)
	end
	table.insert(self.parts, self.backHalo)
	table.insert(self.parts, self.eye)
	table.insert(self.parts, core)
	self.cframes = table.create(#self.parts)
	self:paint()
	table.insert(live, self)
	self:step(0)
	return self
end

-- INSIDE THE EYE of a fine one: a well, nearly black, with violet in it. The rim's light falls in, the
-- walls are three rings, and far down another water turns slowly the other way. All of it is drawn on
-- the eye's own disc, where the lens would see it through the hole: the deeper, the smaller and the
-- further aside. Each line: { beam, a, b, at(u) -> x, y, depth (in the Gate's radius), u0, u1, spin, w0, w1 }
local HOLE = 0.25
local VIOLET, PALE_VIOLET, EMBER, PALE_EMBER = Color3.fromRGB(104, 58, 226), Color3.fromRGB(190, 160, 255), Color3.fromRGB(190, 26, 40), Color3.fromRGB(255, 150, 130)
function GateVfx:dig(lite: boolean, broadest: number)
	self.eye.Color = if self.red then Color3.fromRGB(16, 1, 4) else Color3.fromRGB(7, 3, 18)
	local host = part({ Name = "Well", Size = Vector3.one * 0.2, Transparency = 1 }, self.model)
	self.wellHost, self.deep = host, {}
	local deep, bright = if self.red then EMBER else VIOLET, if self.red then PALE_EMBER else PALE_VIOLET
	local function line(at: (number) -> (number, number, number), u0: number, u1: number, spin: number, w0: number, w1: number, c0: Color3, c1: Color3, t0: number, t1: number, soft: boolean?)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		beam.Name = "Deep"
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 1, if soft then 1 else 1.6
		beam.Segments = if soft then 1 elseif lite then 5 else 8
		if soft then
			beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
		end
		beam.Color, beam.Transparency = ColorSequence.new(c0, c1), NumberSequence.new(t0, t1)
		a.Parent, b.Parent, beam.Parent = host, host, host
		table.insert(self.deep, { beam = beam, a = a, b = b, at = at, u0 = u0, u1 = u1, spin = spin, w0 = w0 * broadest, w1 = w1 * broadest })
	end
	local function polar(a: number, r: number, d: number): (number, number, number)
		return math.cos(a) * r, math.sin(a) * r, d
	end
	-- the rim's light, falling in
	local n = if lite then 8 else 16
	for i = 1, n do
		local base, long, turn = i / n * math.pi * 2, 0.55 + (i * 0.618 % 1) * 0.7, 0.9 + (i * 0.37 % 1) * 0.5
		line(function(u)
			return polar(base + turn * u, HOLE * (1.02 - 0.2 * u), long * u)
		end, 0, 1, 1.5, 0.3, 0.05, self.pal.horizon:Lerp(self.pal.rim, 0.5), deep, 0.25, 1)
	end
	-- the walls
	for i, d in if lite then { 0.5, 1.3 } else { 0.34, 0.85, 1.7 } do
		local m = if lite then 3 else 5
		for k = 1, m do
			local base = k / m * math.pi * 2
			line(function(u)
				return polar(base + u * math.pi * 2 / m, HOLE * 0.97, d)
			end, 0, 1, 0.5 - i * 0.25, 0.16, 0.16, deep:Lerp(self.pal.rim, 0.34 / d * 0.5), deep, 0.3 + i * 0.14, 0.3 + i * 0.14)
		end
	end
	-- the second water, far down
	local arms, bends = if lite then 3 else 5, if lite then 2 else 3
	for k = 1, arms do
		local base = k / arms * math.pi * 2
		for i = 0, bends - 1 do
			local u0, u1 = i / bends, (i + 1) / bends
			local function wide(u: number): number
				return 0.06 + 0.34 * math.sin(math.pi * math.min(1, u * 0.9 + 0.05))
			end
			line(function(u)
				return polar(base - u * 3.4, HOLE * (0.95 - 0.86 * u), 2.1)
			end, u0, u1, -0.34, wide(u0), wide(u1), deep:Lerp(bright, u0), deep:Lerp(bright, u1), 0.16, 0.1)
		end
	end
	-- and what it turns round: a light with no edge
	line(function(u)
		return (u * 2 - 1) * HOLE * 1.7, 0, 2.3
	end, 0, 1, 0, 0, 0, deep, deep, 0.5, 0.5, true)
	self.deep[#self.deep].round = HOLE * 3.4 * self.radius
end
function GateVfx:well(phase: number, size: number, lift: number)
	self.wellHost.CFrame = self.center * CFrame.new(0, 0, lift * 1.1)
	local cam = Workspace.CurrentCamera
	local e = if cam then self.center:PointToObjectSpace(cam.CFrame.Position) / self.radius else Vector3.new(0, 0, 3)
	local far = math.max(0.35, math.abs(e.Z))
	-- (looked at from the side, the way down goes aside, as far as the hole lets you see)
	local ex, ey = e.X, e.Y
	local off = math.sqrt(ex * ex + ey * ey)
	if off > HOLE then
		ex, ey = ex / off * HOLE, ey / off * HOLE
	end
	local R = self.radius * size
	local function seen(l: any, u: number): (Vector3, number)
		local x, y, d = l.at(u)
		local a = phase * l.spin
		local c, s = math.cos(a), math.sin(a)
		local t = far / (far + d)
		return Vector3.new((x * c - y * s) * t + ex * (1 - t), (x * s + y * c) * t + ey * (1 - t), 0) * R, t
	end
	for _, l in self.deep do
		local h = (l.u1 - l.u0) * 0.04
		local p0, t0 = seen(l, l.u0)
		local p1, t1 = seen(l, l.u1)
		local v0, v1 = seen(l, l.u0 + h) - p0, p1 - seen(l, l.u1 - h)
		if v0.Magnitude > 1e-4 and v1.Magnitude > 1e-4 then
			l.a.CFrame = CFrame.fromMatrix(p0, v0.Unit, Vector3.zAxis:Cross(v0.Unit))
			l.b.CFrame = CFrame.fromMatrix(p1, v1.Unit, Vector3.zAxis:Cross(v1.Unit))
			if l.round then
				l.beam.Width0, l.beam.Width1 = l.round * t0 * size, l.round * t0 * size
			else
				l.beam.CurveSize0, l.beam.CurveSize1 = v0.Magnitude / 0.04 / 3, v1.Magnitude / 0.04 / 3
				l.beam.Width0, l.beam.Width1 = l.w0 * t0 * size, l.w1 * t1 * size
			end
		end
	end
end

-- its lines in a palette's colours (what clings to the rim keeps its own look)
function GateVfx:paint(pal: any?)
	local c = pal or self.pal
	for _, l in self.lines do
		local role = l.role
		l.beam.Color = if role == "Arm" then ColorSequence.new(c.armOuter:Lerp(c.armInner, l.u0), c.armOuter:Lerp(c.armInner, l.u1))
			elseif role == "Deep" then ColorSequence.new(c.armOuter, c.armOuter:Lerp(c.eye, 0.4))
			elseif role == "Rim" then ColorSequence.new(c.rim)
			elseif role == "Horizon" then ColorSequence.new(c.horizon)
			else ColorSequence.new(c.halo)
	end
end
function GateVfx:setRed(on: boolean)
	if self.red == on then
		return
	end
	self.red = on
	local pal = if on then PALETTES.red else (self.pal or PALETTES.blue)
	self:paint(pal)
	self.backHalo.Color = pal.eye:Lerp(pal.armOuter, 0.22)
	self.eye.Color = pal.eye
	self.light.Color = pal.light
	for _, pe in self.inflow do
		pe.Color = ColorSequence.new(pal.rim, pal.horizon)
	end
	self.motes.Color = ColorSequence.new(pal.rim)
	self.mist.Color = ColorSequence.new(pal.halo:Lerp(Color3.new(1, 1, 1), 0.5))
	for _, sw in self.swirls or {} do
		sw.Color = ColorSequence.new(pal.armInner, pal.rim)
	end
	self:surge(1.2)
end

function GateVfx:surge(amount: number)
	self.surgeAmt = math.max(self.surgeAmt, math.clamp(amount,0,3))
	for _, pe in self.inflow do
		Watch.emit(pe, math.floor(5 * math.clamp(amount,0,3)))
	end
end

function GateVfx:open(seconds: number?)
	self.opening = { t = 0, d = seconds or 1.6 }
end

function GateVfx:close(seconds: number?, after: (() -> ())?)
	self.closing = { t = 0, d = seconds or 1.4, after = after, from = self.scale }
	for _, pe in self.inflow do
		pe.Rate = 0
	end
	self.mist.Rate = 0
	Watch.emit(self.motes, 40)
end

function GateVfx:destroy()
	self.alive = false
	local i = table.find(live, self)
	if i then
		table.remove(live, i)
	end
	self.model:Destroy()
end

local function backOut(t: number): number
	local c1, c3 = 1.70158, 2.70158
	return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end

function GateVfx:step(dt: number)
	if not self.alive then
		return
	end
	self.time += dt
	if self.opening then
		self.opening.t += dt
		local k = math.clamp(self.opening.t / self.opening.d, 0, 1)
		self.scale = backOut(k)
		if k >= 1 then
			self.opening = nil
			self.scale = 1
		end
	elseif self.closing then
		self.closing.t += dt
		local k = math.clamp(self.closing.t / self.closing.d, 0, 1)
		-- it swells a little, then pinches shut
		self.scale = self.closing.from * (if k < 0.25 then 1 + k * 0.6 else (1.15 * (1 - (k - 0.25) / 0.75)))
		if k >= 1 then
			local after = self.closing.after
			self:destroy()
			if after then
				after()
			end
			return
		end
	elseif self.scale == 0 then
		self.scale = 1
	end
	self.surgeAmt = math.max(0, self.surgeAmt - dt * 1.2)
	local t, s, R = self.time, math.max(0.001, self.scale), self.radius
	local surge = 1 + self.surgeAmt * 0.12
	-- Integrate the angular speed. Multiplying elapsed time by a surge
	-- made older portals spin backwards when the burst faded.
	self.phase=(self.phase or (t-dt))+dt*(1+math.min(self.surgeAmt,2)*1.5)
	local phase=self.phase
	if self.world==Workspace and self.scale==1 and not self.opening and not self.closing and self.surgeAmt==0 then
		local camera=Workspace.CurrentCamera
		if camera then
			local dist=(camera.CFrame.Position-self.center.Position).Magnitude
			local interval=if dist>380 then .125 elseif dist>165 then .05 else 0
			if t-(self.lastDraw or -1)<interval then return end
		end
	end
	self.lastDraw=t
	local C = self.center
	-- the plane of the Gate: X right, Y up, Z out of the face
	local i = 0
	local cfs = self.cframes
	local size = s * surge
	-- (the lines lie just before the water, on the side you look from)
	local lift = self.lift
	local eyeAt = Workspace.CurrentCamera
	if eyeAt and (eyeAt.CFrame.Position - C.Position):Dot(C.LookVector) > 0 then
		lift = -lift
	end
	for _, w in self.wheels do
		i += 1
		cfs[i] = C * CFrame.new(0, 0, lift * w.side) * CFrame.Angles(0, 0, phase * w.speed)
	end
	if self.deep then
		self:well(phase, size, lift)
	end
	local turned = CFrame.Angles(0, 0, phase * 0.22)
	for _, b in self.bits do
		i += 1
		cfs[i] = C * turned * CFrame.new(b.at * size * (1 + math.sin(t * 2 + b.wob) * 0.03)) * b.turn
	end
	-- basin and eye face out of the Gate (a cylinder's axis is its X)
	local face = C * CFrame.Angles(0, math.pi / 2, 0)
	local pulse = 1 + math.sin(t * 2.2) * 0.04
	cfs[i + 1] = face
	cfs[i + 2] = face
	cfs[i + 3] = C * CFrame.Angles(0, 0, phase * 1.1)
	-- (as it opens, shuts or surges, everything on the wheels is drawn in or out)
	if math.abs((self.drawSize or -1) - size) > 0.004 then
		self.drawSize = size
		self.backHalo.Size = Vector3.new(0.05, R * 2.05 * s, R * 2.05 * s)
		local e = R * 0.5 * s * (1 - math.min(1, self.surgeAmt) * 0.2)
		self.eye.Size = Vector3.new(0.3, e, e)
		local broad = math.min(1, s * 1.2)
		for _, l in self.lines do
			l.a.Position, l.b.Position = l.p0 * size, l.p1 * size
			l.beam.CurveSize0, l.beam.CurveSize1 = l.reach * size, l.reach * size
			l.beam.Width0, l.beam.Width1 = l.w0 * broad, l.w1 * broad
		end
		for _, b in self.bits do
			b.part.Size = b.size * broad
		end
	end
	-- (a Gate in a ViewportFrame's WorldModel moves in that world)
	local world = self.world or self.model:FindFirstAncestorWhichIsA("WorldRoot") or Workspace
	self.world = world
	world:BulkMoveTo(self.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	-- (v-models: calmer, the play-test's "neon soup") a glow that lights the street, not a floodlight
	self.light.Brightness = (1.5 + self.rank * 0.2) * pulse * (1 + 0.6 * self.surgeAmt) * s * (GateVfx.night or 1) -- (brighter at night: client/CityHud)
	-- (v-fx) a Red Gate, or one surging, crackles: arcs of light jump across its rim
	if self.fx and world == Workspace and (self.red or self.surgeAmt > 0.4) and self.scale > 0.5 and self.time > self.crackleAt then
		self.crackleAt = self.time + (if self.red then 0.5 else 0.25) + math.random() * 0.6
		local a = math.random() * math.pi * 2
		local b = a + (math.random() - 0.5) * 1.6
		local r = self.radius * self.scale
		local pal = PALETTES[if self.red then "red" else "blue"]
		pcall(self.fx.bolt, (C * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0)).Position, (C * CFrame.new(math.cos(b) * r * 0.55, math.sin(b) * r * 0.55, 0)).Position, { color = pal.rim, width = 0.2 + self.rank * 0.04, life = 0.22, jitter = 0.18 })
	end
end

function GateVfx.stepAll(dt: number)
	for _, g in table.clone(live) do
		g:step(dt)
	end
end

-- one shared stepper (anything made here animates without the caller doing anything)
local stepping = false
function GateVfx.autoStep()
	if stepping then
		return
	end
	stepping = true
	RunService.RenderStepped:Connect(GateVfx.stepAll)
end

-- a white-blue flash at a point (someone going in, a Gate opening)
function GateVfx.flash(parent: Instance, at: Vector3, color: Color3, size: number, life: number)
	local p = part({ Name = "Flash", Shape = Enum.PartType.Ball, Size = Vector3.one * size * 0.25, Position = at, Color = color, Transparency = 0.05 }, parent)
	local Shipped = optional("FxShipped")
	if Shipped then
		Shipped.wear(p) -- (a soft light, not a lit ball)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = size * 3
	light.Brightness = 2.5
	light.Parent = p
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * size, Transparency = 1 }):Play()
	TweenService:Create(light, TweenInfo.new(life), { Brightness = 0 }):Play()
	task.delay(life + 0.1, function()
		p:Destroy()
	end)
end

return GateVfx
