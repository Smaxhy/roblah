--[[
	WORLD GLOW (BitLeveling, client): the light, fire and water the SERVER builds. A Gate, the red
	forest, an island and a boss's game are put together on the server out of plain parts, and a flame, a
	fall of water, a door of light or a line between two monsters came out as a lit box. The server goes
	on moving, colouring and fading its part; here, on this screen only, that part is hidden and what it
	stands for is drawn on it with Roblox's own particles and Beams (nothing to load that isn't on every
	machine already):

	  fire      a flame: tongues of fire and sparks, out while the part is see-through
	  curtain   a door of light, a waterfall, a fall of fire: columns of light side by side with a
	            slow run through them (KIND's `run`: down for water, up for fire and seals)
	  worn      a line, a strip, a patch, a disc: client/FxShipped.wear
	  gem       a crystal you fight or stand before: a cut stone with a point at both ends, clear, with a dark
	            heart and a light in it (Hunter/ChestLooks "gem1"; points of plain glass till it is made)
	  cut       the small crystals on the walls: one pointed piece each (they are hundreds); where the world
	            kit draws them, the big ones are glass you look into, at a dark heart
	  bulb      a lamp: a round light with a hot middle, or a small flame for a candle

	Looked up by the part's name, so a plain wall or a lamp is never touched. A name with a number after
	it counts as the name.

		WorldGlow.start()                 -- once, on the client: what is there, then what arrives
		WorldGlow.dress(part) -> string?  -- the kind it was dressed as (nil: not one of these)
]]
local Workspace = game:GetService("Workspace")

local WorldGlow = {}
WorldGlow.dressed = 0

local Shipped: any = nil
pcall(function()
	Shipped = require(script.Parent:WaitForChild("FxShipped", 5) :: ModuleScript)
end)
local function low(): boolean
	local ok, t = pcall(function()
		return (require(script.Parent:FindFirstChild("CombatFx") :: any) :: any).tier()
	end)
	return ok and t == "low"
end

local V = Vector3.new
local DIR = "rbxasset://textures/particles/"
local FIRE, SPARKS, GLOW, SMOKE = DIR .. "fire_main.dds", DIR .. "fire_sparks_main.dds", DIR .. "explosion01_implosion_main.dds", DIR .. "smoke_main.dds"

-- name -> how. fire = a curtain of fire has flames at its foot; mist = and one of water
-- has mist; sheet = plain light behind the run, for one that hangs in a doorway
local WORN, GEM, CUT, BULB = { kind = "worn" }, { kind = "gem" }, { kind = "cut" }, { kind = "bulb" }
WorldGlow.KIND = {
	-- (the red forest, the halls, the goals inside a Gate)
	Flame = { kind = "fire" }, TorchFlame = { kind = "fire" }, ColdFlame = { kind = "fire" }, GoalFlame = { kind = "fire" }, FireBasket = { kind = "fire" },
	-- (a guild's hall and lodge, the inside of a place: the fire bowls, the hearth, the candles)
	BowlFire = { kind = "fire" }, HearthFire = { kind = "fire" }, BrazierFire = { kind = "fire" }, FireGlow = { kind = "fire", broad = true }, HouseCandle = BULB,
	Door = { kind = "curtain", run = 0.35, sheet = true }, Seal = { kind = "curtain", run = 0.35, sheet = true }, Tear = { kind = "curtain", run = 0.6 }, Shimmer = { kind = "curtain", run = 0.25 },
	Gate = { kind = "curtain", run = 0.7, fire = true }, Fire = { kind = "curtain", run = 0.9, fire = true }, Furnace = { kind = "curtain", run = 0.9, fire = true },
	FireFall = { kind = "curtain", run = -0.7, fire = true }, LavaFall = { kind = "curtain", run = -0.3, fire = true }, Lavafall = { kind = "curtain", run = -0.3 }, MoltenFall = { kind = "curtain", run = -0.3 },
	Waterfall = { kind = "curtain", run = -1.1, mist = true }, Fall = { kind = "curtain", run = -0.8, mist = true },
	GoalPit = WORN, GoalWard = WORN, GoalRing = WORN, GoalHeart = WORN, Bond = WORN, Glow = WORN, OddChest = WORN, HelpUp = WORN, Runaway = WORN, ManaKeg = WORN,
	Lightning = WORN, Bolt = WORN, Crack = WORN, Prominence = WORN, Cloud = WORN, LavaCrack = WORN,
	-- (a boss's game, a hard island, a hunt)
	WeakPoint = WORN, RunePad = WORN, SplitCore = WORN, GatherMark = WORN, SpreadMark = WORN, ExitGate = WORN, WayOut = WORN, ["Rogue challenge"] = WORN,
	Duty_ = WORN, ["Field recording "] = WORN,
	-- (an island's stages and the houses that burn on it, a trial's hall, a guild war's points, the signal bells of
	-- the night crossing, the northern lights over the ice town)
	ArcSwitch = GEM, Heartstone = GEM, FrontRunner = BULB, HouseFire = { kind = "fire", broad = true },
	TrialRing = WORN, TrialBar = WORN, TrialSweep = WORN, TrialLamp = BULB, WarPoint = WORN,
	Control = WORN, NestHeart = GEM, Mirage = WORN,
	SignalBell = BULB, ["Receiver lamp"] = WORN, Aurora = { kind = "curtain", run = 0.12, sheet = true }, Opal = BULB, Beacon = BULB, PartyLantern = BULB, StallLamp = BULB,
	PowerCrystal = GEM, DenCrystal = GEM, CrownStone = GEM, AmberLamp = GEM, QueenHeart = GEM, GreatCrystal = GEM,
	Crystal = CUT, RoofCrystal = CUT, StarShard = CUT, Shard = CUT, Coral = CUT, Icicle = CUT, StandingIce = CUT,
	Light = BULB, Lamp = BULB, LampHead = BULB, Lantern = BULB, PaperLantern = BULB, MastLamp = BULB, GraveLight = BULB, GateLantern = BULB, WayLamp = BULB, Spray = WORN, Pendant = WORN, ["Undercroft light"] = BULB,
} :: { [string]: any }
-- (what light and water are built of; big ones are made plain by Hunter/NeonRule before they get here)
local LIT = { Neon = true, Glass = true, SmoothPlastic = true }

-- (Neon, or it was: the Neon rule makes a big lamp or crystal plain, and says so)
local function light(p: any): boolean
	return p.Material == Enum.Material.Neon or p:GetAttribute("WasNeon") == true
end

local function on(p: any, prop: string, f: () -> ())
	pcall(function()
		p:GetPropertyChangedSignal(prop):Connect(f)
	end)
end
local function hide(p: any)
	Shipped.ghost(p)
	p:SetAttribute("Worn", true)
	p.CastShadow = false
	if p.Material == Enum.Material.Neon then
		p.Material = Enum.Material.SmoothPlastic -- (client/LightGuard dims Neon: this one isn't seen)
	end
end
local function ns(list: { { number } }): NumberSequence
	local keys = {}
	for _, k in list do
		table.insert(keys, NumberSequenceKeypoint.new(k[1], k[2], k[3] or 0))
	end
	return NumberSequence.new(keys)
end
-- (the axis of the part that stands up, the one across it, and the thin one)
local AXES = { { "X", Vector3.xAxis }, { "Y", Vector3.yAxis }, { "Z", Vector3.zAxis } }
local function stand(p: any): (any, any)
	local list = table.clone(AXES)
	local s = p.Size
	table.sort(list, function(a, b)
		return s[a[1]] > s[b[1]]
	end)
	local a, b = list[1], list[2]
	if math.abs(p.CFrame:VectorToWorldSpace(b[2]).Y) > math.abs(p.CFrame:VectorToWorldSpace(a[2]).Y) + 0.05 then
		a, b = b, a
	end
	return a, b
end

local function flames(p: any, host: any, wide: number, high: number)
	local fire = Instance.new("ParticleEmitter")
	fire.Name = "WorldFire"
	fire.Texture = FIRE
	fire.LightEmission, fire.LightInfluence, fire.Brightness = 0.9, 0, 2
	fire.EmissionDirection = Enum.NormalId.Top
	fire.Lifetime = NumberRange.new(0.45, 0.8)
	fire.Speed = NumberRange.new(high * 0.9, high * 1.5)
	fire.SpreadAngle = Vector2.new(9, 9)
	fire.Rotation, fire.RotSpeed = NumberRange.new(-20, 20), NumberRange.new(-60, 60)
	fire.Size = ns({ { 0, wide * 0.55, wide * 0.1 }, { 0.3, wide * 0.95, wide * 0.15 }, { 1, wide * 0.12 } })
	fire.Transparency = ns({ { 0, 1 }, { 0.12, 0.15 }, { 0.6, 0.35 }, { 1, 1 } })
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "WorldSparks"
	sparks.Texture = SPARKS
	sparks.LightEmission, sparks.LightInfluence, sparks.Brightness = 1, 0, 2
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Lifetime = NumberRange.new(0.7, 1.4)
	sparks.Speed = NumberRange.new(high * 0.8, high * 1.8)
	sparks.SpreadAngle = Vector2.new(24, 24)
	sparks.Size = ns({ { 0, math.clamp(wide * 0.18, 0.12, 0.6) }, { 1, 0 } })
	sparks.Transparency = ns({ { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } })
	local few = low()
	fire.Rate, sparks.Rate = if few then 10 else 18, if few then 2 else 5
	local function tint()
		local c = Shipped.hue(p)
		local hot = c:Lerp(Color3.new(1, 1, 0.9), 0.5) -- art: the hot heart of a flame
		fire.Color = ColorSequence.new(hot, c)
		sparks.Color = ColorSequence.new(hot)
	end
	local function lit()
		local yes = p.Transparency < 0.95
		fire.Enabled, sparks.Enabled = yes, yes
	end
	tint()
	lit()
	on(p, "Color", tint)
	on(p, "Transparency", lit)
	fire.Parent, sparks.Parent = host, host
	return fire, sparks
end

-- the middle of a flame or a lamp: a soft light, there whatever loads
local function heart(p: any, wide: number, high: number, clear: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = V(0, -high * 0.6, 0), V(0, high * 0.55, 0)
	a.Parent, b.Parent = p, p
	local beam = Instance.new("Beam")
	beam.Name = "Worn"
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
	beam.FaceCamera, beam.Segments = true, 1
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 1.6
	beam.Width0, beam.Width1 = wide * 1.7, wide * 0.7
	beam.Transparency = NumberSequence.new(clear)
	local function look()
		beam.Enabled = p.Transparency < 0.95
		beam.Color = ColorSequence.new(Shipped.hue(p))
	end
	look()
	on(p, "Color", look)
	on(p, "Transparency", look)
	beam.Parent = p
	return beam
end

local MAKE: { [string]: (any, any) -> boolean } = {}
function MAKE.worn(p: any, _k: any): boolean
	return Shipped.wear(p, true, nil, true)
end
function MAKE.fire(p: any, k: any): boolean
	-- (from its foot, up the way of its own up axis: a crooked torch burns crooked)
	local s = p.Size
	-- (broad: a fire in a hearth, a flat part with the fire over most of its length)
	local wide, high = math.max(0.3, if k.broad then math.max(s.X, s.Z) * 0.6 else math.min(s.X, s.Z)), math.max(0.3, s.Y)
	local foot = Instance.new("Attachment")
	foot.Name = "WorldFoot"
	foot.Position = V(0, -s.Y * 0.42, 0)
	foot.Parent = p
	flames(p, foot, wide, high)
	-- (its heart is there whatever loads)
	heart(p, wide, high, 0.35)
	hide(p)
	return true
end
function MAKE.curtain(p: any, k: any): boolean
	local up, across = stand(p)
	local s = p.Size
	local wide, high = s[across[1]], s[up[1]]
	if wide < 1.4 or high < 2 or math.min(s.X, s.Y, s.Z) > 1.7 then
		return Shipped.wear(p, true, nil, true) -- (a strip of light round a door)
	end
	local n = math.clamp(math.ceil(wide / (if low() then 7 else 4.4)), 1, if low() then 4 else 7)
	local sign = if p.CFrame:VectorToWorldSpace(up[2]).Y < 0 then -1 else 1
	local columns = {}
	for i = 1, n do
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Name, b.Name = "Worn", "Worn"
		a.Parent, b.Parent = p, p
		local sheet, run = Instance.new("Beam"), Instance.new("Beam")
		for _, beam in { sheet, run } do
			beam.Name = "Worn"
			beam.Attachment0, beam.Attachment1 = a, b
			beam.FaceCamera = true
			beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.8, 0, 1.4
			beam.Segments = 4
		end
		run.Texture, run.TextureMode = GLOW, Enum.TextureMode.Wrap
		-- (each column at its own pace, or the whole curtain steps like a blind)
		run.TextureSpeed = k.run * (0.8 + (i * 0.37) % 0.5)
		run.Brightness = 2.2
		if not k.sheet then
			-- (in the open a hard edge is a ribbon: a second run of the soft one instead)
			sheet.Texture, sheet.TextureMode = GLOW, Enum.TextureMode.Wrap
			sheet.TextureSpeed = k.run * (0.55 + (i * 0.23) % 0.4)
		end
		columns[i] = { a, b, sheet, run }
	end
	local function fit()
		local size = p.Size
		local w, h = size[across[1]], size[up[1]]
		for i, c in columns do
			local x = across[2] * ((i - 0.5) / n - 0.5) * w
			c[1].Position, c[2].Position = x - up[2] * sign * h / 2, x + up[2] * sign * h / 2
			local whole = if k.sheet then 1 else 2.3
			c[3].Width0, c[3].Width1 = w / n * whole, w / n * whole
			c[3].TextureLength = math.max(2, h * (0.7 + (i * 0.41) % 0.4))
			c[4].Width0, c[4].Width1 = w / n * 1.9, w / n * 1.9
			c[4].TextureLength = math.max(2, h * (0.45 + (i * 0.29) % 0.35))
		end
	end
	local function fade()
		local t = math.clamp(p.Transparency, 0, 1)
		local open = t >= 0.97
		for _, c in columns do
			c[3].Enabled, c[4].Enabled = not open, not open
			c[3].Transparency = NumberSequence.new(1 - (1 - t) * 0.6)
			c[4].Transparency = NumberSequence.new(1 - (1 - t) * 0.9)
		end
	end
	local function tint()
		for _, c in columns do
			c[3].Color = ColorSequence.new(Shipped.hue(p))
			c[4].Color = ColorSequence.new(Shipped.hue(p):Lerp(Color3.new(1, 1, 1), 0.3))
		end
	end
	fit()
	fade()
	tint()
	on(p, "Size", fit)
	on(p, "Transparency", fade)
	on(p, "Color", tint)
	for _, c in columns do
		c[3].Parent, c[4].Parent = p, p
	end
	if k.fire then
		for i = 1, math.min(n, 3) do
			local foot = Instance.new("Attachment")
			foot.Name = "WorldFoot"
			foot.Position = across[2] * ((i - 0.5) / math.min(n, 3) - 0.5) * wide - up[2] * sign * high * 0.47
			foot.Parent = p
			flames(p, foot, math.clamp(wide / 3, 1, 6), math.clamp(high * 0.4, 2, 9))
		end
	elseif k.mist then
		local foot = Instance.new("Attachment")
		foot.Name = "WorldFoot"
		foot.Position = -up[2] * sign * high * 0.48
		foot.Parent = p
		local mist = Instance.new("ParticleEmitter")
		mist.Name = "WorldMist"
		mist.Texture = SMOKE
		mist.Color = ColorSequence.new(Shipped.hue(p):Lerp(Color3.new(1, 1, 1), 0.6))
		mist.LightEmission, mist.LightInfluence = 0.2, 0.6
		mist.Lifetime, mist.Speed, mist.SpreadAngle = NumberRange.new(1, 1.8), NumberRange.new(2, 5), Vector2.new(80, 80)
		mist.Size = ns({ { 0, wide * 0.3 }, { 1, wide * 0.8 } })
		mist.Transparency = ns({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } })
		mist.Rate = if low() then 3 else 7
		mist.Parent = foot
	end
	hide(p)
	return true
end
-- our own stone, fitted to a part (its long way up): { shell, heart, spark } or only its heart
local Looks: any = nil
pcall(function()
	Looks = require((game:GetService("ReplicatedStorage") :: any):WaitForChild("LifeSim").Hunter.ChestLooks)
end)
local STONE = "gem1"
local waits: { [any]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
local function stoneIn(p: any, only: string?): boolean
	local made = Looks and Looks.pieces(STONE)
	if not made then
		return false
	end
	local d = Looks.design(STONE)
	local whole, middle = d.hi - d.lo, (d.hi + d.lo) / 2
	local bits = {}
	for _, e in made do
		if not only or e.slot == only then
			local c = e.part:Clone()
			c.Name = "Facet"
			c.CastShadow = false
			table.insert(bits, { part = c, e = e, size = e.part.Size, clear = e.part.Transparency })
		end
	end
	local function fit()
		local s = p.Size
		local long = if s.X > s.Y and s.X > s.Z then CFrame.Angles(0, 0, -math.pi / 2) elseif s.Z > s.Y then CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity
		local h = math.max(s.X, s.Y, s.Z)
		local w = (s.X + s.Y + s.Z - h) / 2 * (if only then 0.8 else 1.15)
		local k = V(w / whole.X, h / whole.Y, w / whole.Z)
		for _, b in bits do
			b.part.Size = b.size * k
			b.part.CFrame = p.CFrame * long * CFrame.new((b.e.cf.Position - middle) * k)
		end
	end
	local function look()
		local o = { gem = Shipped.hue(p) }
		for _, b in bits do
			b.part.Color = Looks.slotColor(b.e, o) or o.gem
			b.part.Transparency = if p.Transparency >= 0.9 then 1 else b.clear
		end
	end
	fit()
	look()
	on(p, "Size", fit)
	on(p, "CFrame", fit)
	on(p, "Color", look)
	on(p, "Transparency", look)
	for _, b in bits do
		b.part.Parent = p
	end
	return true
end
-- (now, or when it is made)
local function stoneSoon(p: any, only: string?, first: (() -> ())?)
	if stoneIn(p, only) then
		return
	end
	if first then
		first()
	end
	if not Looks then
		return
	end
	waits[p] = function()
		if p.Parent then
			for _, c in p:GetChildren() do
				if c.Name == "Facet" then
					c:Destroy()
				end
			end
			stoneIn(p, only)
		end
	end
	Looks.arm(STONE)
end
if Looks then
	Looks.onReady(function(id: string)
		if id == STONE then
			for _, f in waits do
				pcall(f)
			end
			table.clear(waits)
		end
	end)
end
-- (four corner wedges back to back make a point: four up, four down)
local function points(p: any)
	local bits: { any } = {}
	for half = 1, 2 do
		for i = 1, 4 do
			local c = Instance.new("Part")
			c.Name = "Facet"
			c.Shape = Enum.PartType.CornerWedge
			c.Anchored = true
			c.CanCollide, c.CanTouch, c.CanQuery, c.CastShadow = false, false, false, false
			c.Material = if (i + half) % 2 == 0 then Enum.Material.Ice else Enum.Material.Glass
			table.insert(bits, { c, half, i })
		end
	end
	local function fit()
		local s = p.Size
		local long = if s.X > s.Y and s.X > s.Z then CFrame.Angles(0, 0, -math.pi / 2) elseif s.Z > s.Y then CFrame.Angles(math.pi / 2, 0, 0) else CFrame.identity
		local h = math.max(s.X, s.Y, s.Z)
		local w = (s.X + s.Y + s.Z - h) / 2 * 1.15
		for _, bit in bits do
			local tall = h * (if bit[2] == 1 then 0.72 else 0.36)
			-- (the point of a corner wedge is over its +X, -Z corner: that corner on the middle line)
			local turn = p.CFrame * long * CFrame.new(0, -h * 0.18, 0) * (if bit[2] == 1 then CFrame.identity else CFrame.Angles(math.pi, 0, 0)) * CFrame.Angles(0, bit[3] * math.pi / 2, 0)
			bit[1].Size = V(w / 2, tall, w / 2)
			bit[1].CFrame = turn * CFrame.new(-w / 4, tall / 2, w / 4)
		end
	end
	local function look()
		for _, bit in bits do
			bit[1].Color = Shipped.hue(p):Lerp(Color3.new(1, 1, 1), (bit[3] % 3) * 0.16)
			bit[1].Transparency = math.clamp(p.Transparency + (if bit[3] % 2 == 0 then 0.12 else 0), 0, 1)
		end
	end
	fit()
	look()
	on(p, "Size", fit)
	on(p, "CFrame", fit)
	on(p, "Color", look)
	on(p, "Transparency", look)
	for _, bit in bits do
		bit[1].Parent = p
	end
end
function MAKE.gem(p: any, _k: any): boolean
	stoneSoon(p, nil, function()
		points(p)
	end)
	-- (and its light, a soft one round it)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	local tall = math.max(p.Size.X, p.Size.Y, p.Size.Z)
	a.Position, b.Position = V(0, -tall * 0.6, 0), V(0, tall * 0.7, 0)
	a.Parent, b.Parent = p, p
	local beam = Instance.new("Beam")
	beam.Name = "Worn"
	beam.Attachment0, beam.Attachment1 = a, b
	beam.Texture, beam.TextureMode, beam.TextureSpeed = GLOW, Enum.TextureMode.Stretch, 0
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 1.2
	beam.Width0, beam.Width1 = tall * 0.7, tall * 0.7
	beam.Transparency = NumberSequence.new(0.6)
	local function glow()
		beam.Color = ColorSequence.new(Shipped.hue(p))
		beam.Enabled = p.Transparency < 0.9
	end
	glow()
	on(p, "Color", glow)
	on(p, "Transparency", glow)
	beam.Parent = p
	hide(p)
	return true
end

-- (this one changes the part's own shape, on this screen: nothing is added, nothing hidden)
function MAKE.cut(p: any, _k: any): boolean
	if p.Shape ~= Enum.PartType.Block or not light(p) then
		return false
	end
	p.Shape = Enum.PartType.CornerWedge
	p.Material = Enum.Material.Glass
	local s = p.Size
	if p.Transparency >= 0.2 and p:GetAttribute("WorldRole") == "crystal_shard" and math.min(s.X, s.Y, s.Z) >= 1.5 and not low() then
		stoneSoon(p, "heart") -- (one you can look into; the world kit draws the glass, client/KitDresser)
	end
	return true
end
-- (a lamp is a round light with a hot middle, a candle a small flame; it stays Neon under it, for the
-- mesh client/KitDresser may lay there takes its look from it)
function MAKE.bulb(p: any, _k: any): boolean
	local s = p.Size
	if math.min(s.X, s.Y, s.Z) < 0.5 * math.max(s.X, s.Y, s.Z) or not light(p) then
		return false -- (a strip light is a strip)
	end
	local wide, high = math.max(s.X, s.Z), s.Y
	if p:GetAttribute("WorldRole") == "flame" and not low() then
		local foot = Instance.new("Attachment")
		foot.Name = "WorldFoot"
		foot.Position = V(0, -high * 0.42, 0)
		foot.Parent = p
		local fire, sparks = flames(p, foot, wide * 0.8, high)
		fire.Rate = 8
		sparks:Destroy()
		heart(p, wide, high, 0.35)
	else
		heart(p, wide * 1.3, high * 1.5, 0.3).Width1 = wide * 2.2
		local core = heart(p, wide * 0.5, high * 0.8, 0)
		core.Width1, core.Brightness = wide * 0.85, 2.6
	end
	Shipped.ghost(p)
	p:SetAttribute("Worn", true)
	return true
end

function WorldGlow.kindOf(p: any): any
	local name = p.Name
	local k = WorldGlow.KIND[name] or WorldGlow.KIND[(string.gsub(name, "%d+$", ""))]
	if not k and string.sub(name, 1, 5) == "Duty_" then
		k = WorldGlow.KIND.Duty_
	end
	return k
end
function WorldGlow.dress(p: any): string?
	if not Shipped or p.ClassName ~= "Part" then
		return nil
	end
	local k = WorldGlow.kindOf(p)
	if not k or not LIT[p.Material.Name] or p:GetAttribute("Worn") then
		return nil
	end
	-- (the pieces of a monster or a weapon are welded: these stand where they were built)
	if not p.Anchored or (p.Name == "Door" and not p:GetAttribute("Door")) then
		return nil
	end
	-- (made plain by the Neon rule: see-through, or a fall of fire. A solid thing of the same name isn't)
	if not light(p) and (p.Transparency >= 0.97 or (p.Transparency <= 0.02 and not k.fire)) then
		return nil
	end
	local ok, done = pcall(MAKE[k.kind], p, k)
	if ok and done then
		WorldGlow.dressed += 1
		return k.kind
	end
	return nil
end

function WorldGlow.start()
	if WorldGlow.started then
		return
	end
	WorldGlow.started = true
	-- (by its name first: nothing else is looked at for the thousands of parts that aren't one)
	local function arrived(d: Instance)
		if WorldGlow.kindOf(d) and d.ClassName == "Part" then
			if not WorldGlow.dress(d) and d.Name == "Door" then
				-- (its mark can come a moment after it does)
				task.delay(0.3, WorldGlow.dress, d)
			end
		end
	end
	;(require(script.Parent:WaitForChild("Arrivals")) :: any).on({ "Part" }, arrived)
	task.spawn(function()
		for i, d in Workspace:GetDescendants() do
			if i % 600 == 0 then
				task.wait()
			end
			if d.Parent then
				arrived(d)
			end
		end
	end)
end

return WorldGlow
