--[[
	STAGE EFFECTS (BitLeveling): the few effects a filmed scene needs (client/OpeningCutscene,
	client/TitleStage, client/Cinematics), each a handful of anchored parts that tween and go.
	A core of light is thin and white; its colour is what's round it. Nothing stays on screen.

		StageFx.new(folder, opts?) -> fx          opts: { lite: bool? }
		fx:arrive(ground, color)                  someone comes down in light: a column, a ring, dust
		fx:ring(at, color, radius, life)          a flat ring running out over the ground
		fx:flash(at, color, size, life)           a ball of light and its lamp
		fx:slash(cframe, color, length, life?)    a crescent, drawn along its arc (cframe: its middle, facing -Z)
		fx:sparks(at, color, n, speed, life, dir?)
		fx:shatter(model, color)                  a monster breaks into light
		fx:dust(at, size?)
		fx:charge(at, color, seconds)             light gathering to a point (a staff's tip)
		fx:lamp(color, range, brightness) -> { set(at, brightness?, color?, range?), off(), light }   a light that's moved about
]]

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local StageFx = {}
StageFx.__index = StageFx

local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local NEON = Enum.Material.Neon

local function optional(name: string): any
	local ok, m = pcall(function()
		return require(script.Parent:FindFirstChild(name) :: any)
	end)
	return if ok then m else nil
end
-- (the pieces' pictures take a moment to make: asked for as soon as a scene starts)
function StageFx.warm()
	if optional("FxPieces") then
		task.spawn(function()
			pcall(function()
				optional("CombatFx").init({})
			end)
		end)
	end
end

function StageFx.new(folder: Instance, opts: any?): any
	local self: any = setmetatable({ folder = folder, lite = (opts and opts.lite) == true, rng = Random.new(5) }, StageFx)
	return self
end

function StageFx:part(props: any): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = NEON
	p.Name = "StageFx"
	for k, v in props do
		(p :: any)[k] = v
	end
	local Shipped = optional("FxShipped")
	if Shipped then
		Shipped.dress(p) -- (light is never a lit block)
	end
	p.Parent = self.folder
	return p
end
local function tween(obj: Instance, t: number, goal: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end
StageFx.tween = tween

function StageFx:flash(at: Vector3, color: Color3, size: number, life: number)
	-- (a big one is the game's own burst of light and rays: a ball that size looks like a ball)
	local pieces = if size >= 5 then optional("FxPieces") else nil
	if pieces and pieces.look and pieces.core and optional("FxWatch").try("a scene's flash", function()
		pieces.core(pieces.look({ at = at, hue = color, me = true, floor = at.Y - size, tier = 4 }), at, size, { rays = 0.8 })
	end) then
		return
	end
	local p = self:part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size * 0.25, CFrame = CFrame.new(at), Color = WHITE:Lerp(color, 0.35), Transparency = 0.15 })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, math.min(60, size * 3.4), 5
	l.Parent = p
	tween(p, life, { Size = Vector3.one * size, Transparency = 1 })
	tween(l, life, { Brightness = 0 })
	Debris:AddItem(p, life + 0.05)
end

function StageFx:ring(at: Vector3, color: Color3, radius: number, life: number)
	-- (a BROKEN ring: short uneven strokes with gaps between them, thinning as it runs out)
	local n = if self.lite then 26 else 44
	for i = 1, n do
		if self.rng:NextNumber() < 0.28 then
			continue
		end
		local reach = radius
		radius = reach * self.rng:NextNumber(0.9, 1.08)
		local a = i / n * math.pi * 2
		local function put(r: number): CFrame
			return CFrame.new(at) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, r)
		end
		local r0 = radius * 0.12
		local p = self:part({ Size = V(r0 * 6.4 / n, 0.14, 0.7), CFrame = put(r0), Color = color, Transparency = 0.1 })
		tween(p, life, { Size = V(radius * self.rng:NextNumber(3, 6.6) / n, 0.05, 0.12), CFrame = put(radius), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(p, life + 0.05)
		radius = reach
	end
end

-- THE BLOW: the one hit a scene is about, where it lands. The game's own great effect
-- (client/FxPieces, the one an ultimate uses: the black frame with `models` white in it, the core
-- and its rays, needles, the broken ring, the street's own stone breaking) where it can be had;
-- without it a plain version made here. `ground` is the spot on the floor under it. The street
-- breaks close under it only: at its full size the stone stood up between it and a low camera
function StageFx:blow(at: Vector3, ground: Vector3, color: Color3, dir: Vector3?, size: number, models: { any }?): boolean
	local pieces = optional("FxPieces")
	if pieces and pieces.look and pieces.blow then
		local ok = pcall(function()
			local P = pieces.look({ at = at, dir = dir, hue = color, me = true, floor = ground.Y, ult = true, tier = 5 })
			pieces.blow(P, at, 5, { R = size, dir = dir, frame = models, ground = false })
			pieces.ground(P, ground, size * 0.34)
		end)
		if ok then
			return true
		end
	end
	self:flash(at, color, size * 0.4, 0.3)
	local n = if self.lite then 12 else 24
	for i = 1, n do
		local d = self.rng:NextUnitVector()
		d = V(d.X, math.abs(d.Y) * 0.8, d.Z).Unit
		local long = size * self.rng:NextNumber(0.35, 1.1)
		local life = self.rng:NextNumber(0.12, 0.26)
		local p = self:part({ Size = V(0.16, 0.16, long * 0.4), CFrame = CFrame.lookAt(at + d * long * 0.25, at + d * (long + 1)), Color = WHITE:Lerp(color, (i % 3) * 0.3) })
		tween(p, life, { Size = V(0.02, 0.02, long), CFrame = CFrame.lookAt(at + d * long * 0.7, at + d * (long + 1)), Transparency = 1 })
		Debris:AddItem(p, life + 0.05)
	end
	self:ring(ground + V(0, 0.2, 0), color, size, 0.6)
	self:sparks(at, color, 22, 26, 0.6, dir or V(0, 0.5, 0))
	self:dust(ground, 1.6)
	return false
end

function StageFx:dust(at: Vector3, size: number?)
	local s = size or 1
	local host = self:part({ Size = V(3 * s, 0.4, 3 * s), CFrame = CFrame.new(at), Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(150, 152, 164))
	pe.LightInfluence = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * s), NumberSequenceKeypoint.new(1, 4.5 * s) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(6 * s, 12 * s)
	pe.SpreadAngle = Vector2.new(86, 86)
	pe.Drag = 4
	pe.Rate = 0
	pe.Parent = host
	pcall(function()
		(require(script.Parent:WaitForChild("FxWatch")) :: any).emit(pe, if self.lite then 8 else 16)
	end)
	Debris:AddItem(host, 1.6)
end

function StageFx:sparks(at: Vector3, color: Color3, n: number, speed: number, life: number, dir: Vector3?)
	if self.lite then
		n = math.ceil(n * 0.6)
	end
	for _ = 1, n do
		local d = self.rng:NextUnitVector()
		if dir then
			d = (d * 0.6 + dir).Unit
		end
		local s = self.rng:NextNumber(0.6, 1.8)
		local far = speed * life * self.rng:NextNumber(0.4, 1)
		local p = self:part({ Size = V(0.1, 0.1, s), CFrame = CFrame.lookAt(at, at + d), Color = WHITE:Lerp(color, 0.6), Transparency = 0 })
		tween(p, life, { CFrame = CFrame.lookAt(at + d * far - V(0, far * 0.16, 0), at + d * (far + 1) - V(0, far * 0.3, 0)), Size = V(0.03, 0.03, s * 0.4), Transparency = 1 }, Enum.EasingStyle.Quart)
		Debris:AddItem(p, life + 0.05)
	end
end

function StageFx:arrive(ground: Vector3, color: Color3)
	local h = 90
	local function column(d0: number, d1: number, d2: number, c: Color3, tr: number, life: number)
		local cf = CFrame.new(ground + V(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local p = self:part({ Shape = Enum.PartType.Cylinder, Size = V(h, d0, d0), CFrame = cf, Color = c, Transparency = tr })
		tween(p, 0.09, { Size = V(h, d1, d1) })
		task.delay(0.09, function()
			tween(p, life, { Size = V(h, d2, d2), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(p, life + 0.16)
	end
	column(0.2, 1.1, 0.05, WHITE, 0, 0.42)
	column(0.4, 3.4, 0.4, color, 0.55, 0.6)
	self:ring(ground + V(0, 0.2, 0), color, 9, 0.55)
	self:flash(ground + V(0, 2.5, 0), color, 7, 0.4)
	self:sparks(ground + V(0, 0.6, 0), color, 10, 22, 0.55, V(0, 0.5, 0))
	self:dust(ground + V(0, 0.4, 0), 1.2)
end

-- (its middle, cut along local X: from one side to the other in a moment, bulging toward -Z)
-- (a crescent of light: curved Beams, a hot thin one in a wide faint one, thinning away to nothing)
function StageFx:slash(cf: CFrame, color: Color3, length: number, life: number?)
	local t = life or 0.3
	local r = length * 0.6
	local span = math.rad(62)
	local n = 4
	local host = self:part({ Size = V(0.1, 0.1, 0.1), CFrame = cf, Transparency = 1 })
	local ends = {}
	for i = 0, n do
		local a = (i / n * 2 - 1) * span
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.fromMatrix(V(math.sin(a) * r, 0, -(math.cos(a) - 0.7) * r), V(math.cos(a), 0, math.sin(a)), Vector3.yAxis)
		at.Parent = host
		ends[i] = at
	end
	local reach = 4 / 3 * math.tan(span * 2 / n / 4) * r
	local function wide(i: number, k: number): number
		local u = i / n * 2 - 1
		local fat = math.max(0, 1 - u * u) ^ 0.7
		return if k == 1 then 0.5 * fat + 0.03 else 0.95 * fat + 0.03
	end
	for i = 1, n do
		for k = 1, 2 do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = ends[i - 1], ends[i]
			b.CurveSize0, b.CurveSize1 = reach, reach
			b.FaceCamera = true
			b.LightInfluence, b.LightEmission, b.Brightness = 0, 1, 2
			b.Segments = 8
			b.Color = ColorSequence.new(if k == 1 then WHITE else color)
			b.Transparency = NumberSequence.new(if k == 1 then 0 else 0.45)
			b.Width0, b.Width1 = 0, 0
			b.Parent = host
			task.delay((i - 1) * 0.022, function()
				b.Width0, b.Width1 = wide(i - 1, k), wide(i, k)
				tween(b, t, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end)
		end
	end
	Debris:AddItem(host, t + 0.2)
end

function StageFx:shatter(model: Model, color: Color3)
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.9 then
			table.insert(parts, d)
		end
	end
	local most = if self.lite then 26 else 54
	local every = math.max(1, #parts / most)
	local i = 1
	while i <= #parts do
		local d = parts[math.floor(i)]
		local size = d.Size
		local at = d.CFrame
		local up = V(self.rng:NextNumber(-3, 3), self.rng:NextNumber(3, 11), self.rng:NextNumber(-3, 3))
		local s = math.clamp((size.X + size.Y + size.Z) / 6, 0.2, 0.75)
		local p = self:part({ Shape = Enum.PartType.CornerWedge, Size = V(s * 0.4, s * 1.2, s * 0.4), CFrame = at, Color = WHITE:Lerp(color, 0.7), Transparency = 0.05 })
		local life = self.rng:NextNumber(0.7, 1.5)
		tween(p, life, { CFrame = at * CFrame.Angles(self.rng:NextNumber(-3, 3), self.rng:NextNumber(-3, 3), 0) + up, Size = V(0.04, 0.12, 0.04), Transparency = 1 })
		Debris:AddItem(p, life + 0.05)
		i += every
	end
	model.Parent = nil
end

function StageFx:charge(at: Vector3, color: Color3, seconds: number)
	local n = if self.lite then 8 else 14
	for i = 1, n do
		local d = self.rng:NextUnitVector() * self.rng:NextNumber(2.4, 4.6)
		local p = self:part({ Size = V(0.09, 0.09, 0.9), CFrame = CFrame.lookAt(at + d, at), Color = WHITE:Lerp(color, 0.6), Transparency = 1 })
		task.delay(i / n * seconds * 0.6, function()
			p.Transparency = 0.1
			tween(p, seconds * 0.4, { CFrame = CFrame.lookAt(at + d * 0.05, at), Size = V(0.04, 0.04, 0.2) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		Debris:AddItem(p, seconds + 0.05)
	end
	local core = self:part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.1, CFrame = CFrame.new(at), Color = WHITE:Lerp(color, 0.3) })
	tween(core, seconds, { Size = Vector3.one * 0.9 })
	Debris:AddItem(core, seconds + 0.02)
end

function StageFx:lamp(color: Color3, range: number, brightness: number): any
	local host = self:part({ Size = Vector3.one * 0.2, CFrame = CFrame.new(0, -500, 0), Transparency = 1 })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = host
	return {
		light = l,
		set = function(at: Vector3, b: number?, c: Color3?, r: number?)
			host.CFrame = CFrame.new(at)
			l.Brightness = b or brightness
			l.Color = c or color
			l.Range = r or range
		end,
		off = function()
			l.Brightness = 0
		end,
	}
end

return StageFx
