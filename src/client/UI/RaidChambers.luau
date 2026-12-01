--[[
	RAID CHAMBERS (BitLeveling): the places a raid is fought in, built from parts.

	Inside a Gate nothing is the city: every place here is the game's own, by theme
	(Games/BitLeveling/BossScenes.themes). A theme is built three ways:
	  kind "boss"    the boss room: wide, tall, a dais for the boss at the far end
	  kind "halls"   the way to it: a long hall, the boss room's doors closed at its end
	  kind "small"   a corner of the same place, for an ordinary fight or a duel
	and "street" is the city outside: the road, the cordon and the Gate itself (a Dungeon Break
	is fought there, and every raid starts in front of it).

		local chamber = RaidChambers.build(parent, origin, "crypt", {
			kind = "boss", height = 14,        -- how tall the boss stands (the room is sized to it)
			light = Color3, red = false,       -- the Gate's colour (its rank's; a Red Gate's is red)
			seed = "bone_captain", variant = nil, dais = 1.4, lite = false,
		})
		chamber.model            the Model (everything is in it; destroy it to clean up)
		chamber.layout           { kind, halfW, nearZ, farZ, height, bossZ, daisY, partyZ, H }
		chamber.lights           { { light, part, base, order (0 at the doors .. 1 at the far end),
		                             accent (it burns in the Gate's colour), flicker } }
		chamber.accents          the Neon parts lit in the Gate's colour { part, dim }
		chamber.doors            { near = { left, right, hinge... }, far = ... } (RaidChambers.swing)
		chamber.mood             the light the place wants (ambient, fog...) for World3D
		chamber.parts            how many parts it took
		chamber:setLight(color)  a phase change: every accent and accent light turns
		chamber:ignite(k)        0..1: the lights along the walls catch, from the doors inward
		chamber:step(dt, t)      flames flicker, crystals breathe
		chamber:place(v3)        a stage-space point in the world (and :cf(cframe))

	Stage space: the floor is y = 0, the party stands at +Z looking down -Z at the boss. Every
	part is anchored, non-colliding, never queried, and casts no shadow. No images, no meshes:
	blocks, balls, cylinders and wedges, so it draws the same with or without the mesh kit.
]]

local RaidChambers = {}

local V3 = Vector3.new
local M = Enum.Material
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- a stream of its own for every chamber (the same boss, the same room, every time)
local function stream(seedText: any): (number?, number?) -> number
	local text = tostring(seedText or "raid")
	local s = 7
	for i = 1, #text do
		s = (s * 31 + string.byte(text, i)) % 2147483646
	end
	s += 1
	return function(a: number?, b: number?): number
		s = (s * 48271) % 2147483647
		local r = s / 2147483647
		if a == nil then
			return r
		end
		return a + ((b :: number) - a) * r
	end
end

-- ── the builder's hands ─────────────────────────────────────────────────────
local Ctx = {}
Ctx.__index = Ctx

function Ctx:add(p: BasePart, cf: CFrame, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or M.SmoothPlastic
	p.Color = color
	if transparency and transparency > 0 then
		p.Transparency = transparency
	end
	p.CFrame = self.origin * cf
	p.Parent = self.model
	self.count += 1
	return p
end
function Ctx:block(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	local p = Instance.new("Part")
	p.Size = size
	return self:add(p, cf, color, material, transparency)
end
function Ctx:ball(size: any, at: Vector3, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = if typeof(size) == "Vector3" then size else V3(size, size, size)
	return self:add(p, CFrame.new(at), color, material, transparency)
end
-- a cylinder lying along its CFrame's X
function Ctx:cyl(length: number, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(length, diameter, diameter)
	return self:add(p, cf, color, material, transparency)
end
-- a cylinder standing on a point
function Ctx:post(at: Vector3, height: number, diameter: number, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	return self:cyl(height, diameter, CFrame.new(at.X, at.Y + height / 2, at.Z) * CFrame.Angles(0, 0, math.rad(90)), color, material, transparency)
end
-- a flat disc lying on a point
function Ctx:disc(at: Vector3, diameter: number, thick: number, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	return self:cyl(thick, diameter, CFrame.new(at.X, at.Y + thick / 2, at.Z) * CFrame.Angles(0, 0, math.rad(90)), color, material, transparency)
end
function Ctx:wedge(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, transparency: number?): BasePart
	local p = Instance.new("WedgePart")
	p.Size = size
	return self:add(p, cf, color, material, transparency)
end
-- a part lit in the Gate's own colour (it turns with the boss's phases); dim 0..1 darkens it
function Ctx:accent(p: BasePart, dim: number?): BasePart
	p.Material = M.Neon
	p.Color = self.light:Lerp(BLACK, dim or 0)
	table.insert(self.accents, { part = p, dim = dim or 0 })
	return p
end
-- a light. opts: { color?, range, brightness, accent?, flicker?, order? (0..1; from its z otherwise), holder? }
function Ctx:lamp(at: Vector3, opts: any): any
	local holder: BasePart = opts.holder
	if not holder then
		holder = Instance.new("Part")
		holder.Size = V3(0.2, 0.2, 0.2)
		holder.Name = "Lamp"
		self:add(holder, CFrame.new(at), BLACK, M.SmoothPlastic, 1)
		self.count -= 1 -- (an invisible point: not a part anyone sees)
		self.points += 1
	end
	local light = Instance.new("PointLight")
	light.Color = if opts.accent then self.light else (opts.color or rgb(255, 214, 170))
	light.Range = opts.range or 24
	light.Brightness = opts.brightness or 1.5
	light.Shadows = false
	light.Parent = holder
	local L = self.L
	local order = opts.order
	if order == nil then
		order = math.clamp((L.nearZ - at.Z) / math.max(1, L.nearZ - L.farZ), 0, 1)
	end
	local rec = { light = light, part = holder, base = light.Brightness, order = order, accent = opts.accent == true, flicker = opts.flicker == true, phase = self.rand(0, 6.28) }
	table.insert(self.lights, rec)
	return rec
end
-- a flame: two neon tongues, a light that flickers (and, off Lite, a little fire)
function Ctx:flame(at: Vector3, size: number, color: Color3?, range: number?, accent: boolean?): any
	local col = if accent then self.light else (color or rgb(255, 150, 60))
	local core = self:ball(V3(size * 0.7, size * 1.1, size * 0.7), at + V3(0, size * 0.45, 0), col:Lerp(WHITE, 0.45), M.Neon)
	local tip = self:ball(V3(size * 0.42, size * 0.9, size * 0.42), at + V3(0, size * 1.0, 0), col, M.Neon, 0.15)
	if accent then
		table.insert(self.accents, { part = core, dim = 0, pale = 0.45 })
		table.insert(self.accents, { part = tip, dim = 0 })
	end
	if not self.lite then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/fire_main.dds"
		pe.Color = ColorSequence.new(col:Lerp(WHITE, 0.3), col)
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Rate = 9
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Speed = NumberRange.new(1.5, 3)
		pe.SpreadAngle = Vector2.new(12, 12)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.9), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Acceleration = V3(0, 3, 0)
		pe.Parent = core
		if accent then
			table.insert(self.emitters, pe)
		end
	end
	return self:lamp(at + V3(0, size, 0), { color = col, range = range or 26, brightness = 1.7, flicker = true, accent = accent, holder = core })
end
-- a cluster of mana crystals in the Gate's colour, with a light
function Ctx:crystals(at: Vector3, size: number, n: number?, lit: boolean?)
	for i = 1, n or 3 do
		local a = self.rand(0, 6.28)
		local lean = self.rand(0.1, 0.5)
		local h = size * self.rand(0.6, 1.25)
		local w = size * self.rand(0.18, 0.3)
		local cf = CFrame.new(at) * CFrame.Angles(0, a, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, h / 2, 0)
		self:accent(self:block(V3(w, h, w), cf, self.light, M.Neon, 0.08), if i == 1 then 0 else 0.25)
	end
	if lit ~= false then
		self:lamp(at + V3(0, size * 0.7, 0), { accent = true, range = 12 + size * 5, brightness = 1.3 })
	end
end
-- a banner hanging from a point: cloth, and a diamond in the Gate's colour
function Ctx:banner(top: Vector3, width: number, length: number, color: Color3, faceX: boolean?)
	local turn = if faceX then CFrame.Angles(0, math.rad(90), 0) else CFrame.new()
	self:block(V3(width, length, 0.18), CFrame.new(top - V3(0, length / 2, 0)) * turn, color, M.Fabric)
	local d = width * 0.42
	self:accent(self:block(V3(d, d, 0.24), CFrame.new(top - V3(0, length * 0.38, 0)) * turn * CFrame.Angles(0, 0, math.rad(45)), self.light, M.Neon), 0.15)
	self:wedge(V3(0.18, width * 0.5, width), CFrame.new(top - V3(0, length + width * 0.25, 0)) * turn * CFrame.Angles(math.rad(180), math.rad(90), 0), color, M.Fabric)
end
-- a brazier on a stand
function Ctx:brazier(at: Vector3, height: number, accent: boolean?)
	local iron = rgb(40, 38, 42)
	self:post(at, height, 0.5, iron, M.Metal)
	self:block(V3(2.2, 0.7, 2.2), CFrame.new(at + V3(0, height + 0.35, 0)), iron, M.Metal)
	return self:flame(at + V3(0, height + 0.7, 0), 1.6, nil, 28, accent)
end
-- a rough boulder (a block turned every way)
function Ctx:boulder(at: Vector3, size: Vector3, color: Color3, material: Enum.Material?)
	local r = self.rand
	return self:block(size, CFrame.new(at) * CFrame.Angles(r(-0.25, 0.25), r(0, 3.14), r(-0.25, 0.25)), color:Lerp(BLACK, r(0, 0.18)), material or M.Slate)
end

-- ── the layout: how big the place is, and where everyone stands ─────────────
function RaidChambers.layout(kind: string?, bossHeight: number?, dais: number?, bossDeep: number?): any
	local H = math.clamp(bossHeight or 12, 4, 40)
	if kind == "halls" then
		return { kind = "halls", H = H, halfW = 21, nearZ = 46, farZ = -44, height = 24, bossZ = -10, daisY = 0, partyZ = 10 }
	elseif kind == "small" then
		return { kind = "small", H = H, halfW = 20, nearZ = 30, farZ = -30, height = 20, bossZ = -5.5, daisY = 0, partyZ = 5.5 }
	elseif kind == "street" then
		return { kind = "street", H = H, halfW = 24, nearZ = 46, farZ = -70, height = 60, bossZ = -9, daisY = 0, partyZ = 10, gateZ = -30 }
	end
	-- (the boss stands near the party whatever its size: the camera pulls back for a tall one, so it
	-- towers; a long body keeps its front clear of them)
	local gap = math.max(6 + H * 0.3, (bossDeep or 0) * 0.5 + 6.5)
	local bossZ = 10 - gap
	return {
		kind = "boss", H = H, halfW = math.floor(27 + H * 0.5), nearZ = math.floor(46 + math.max(0, H - 15) * 1.8), farZ = math.floor(bossZ - (17 + H * 0.5)),
		height = math.floor(math.max(30, H * 1.35 + 9)), bossZ = bossZ, daisY = dais or 0, partyZ = 10,
	}
end

-- ── pieces most places share ────────────────────────────────────────────────
local function floorSlab(c: any, color: Color3, material: Enum.Material, extra: number?): BasePart
	local L = c.L
	local w, len = L.halfW * 2 + 16 + (extra or 0), (L.nearZ - L.farZ) + 16 + (extra or 0)
	return c:block(V3(w, 3, len), CFrame.new(0, -1.5, (L.nearZ + L.farZ) / 2), color, material)
end
-- four flat walls and a roof behind everything else (what shows through the gaps is rock, not sky)
local function shell(c: any, color: Color3, material: Enum.Material, roof: boolean?)
	local L = c.L
	local h = L.height + 6
	local midZ, len = (L.nearZ + L.farZ) / 2, (L.nearZ - L.farZ) + 12
	c:block(V3(4, h, len), CFrame.new(-(L.halfW + 5), h / 2 - 2, midZ), color, material)
	c:block(V3(4, h, len), CFrame.new(L.halfW + 5, h / 2 - 2, midZ), color, material)
	c:block(V3(L.halfW * 2 + 14, h, 4), CFrame.new(0, h / 2 - 2, L.farZ - 5), color, material)
	c:block(V3(L.halfW * 2 + 14, h, 4), CFrame.new(0, h / 2 - 2, L.nearZ + 5), color, material)
	if roof ~= false then
		c:block(V3(L.halfW * 2 + 14, 4, len), CFrame.new(0, L.height + 3, midZ), color, material)
	end
end
-- rough walls of boulders down both sides and round the far end, a second row leaning in above
local function rockWalls(c: any, color: Color3, material: Enum.Material, step: number?)
	local L, r = c.L, c.rand
	local s = step or 12
	for side = -1, 1, 2 do
		local z = L.nearZ - 2
		while z > L.farZ + 4 do
			local h = L.height * r(0.45, 0.7)
			c:block(V3(r(7, 11), h, s + r(1, 4)), CFrame.new(side * (L.halfW + r(0, 3)), h / 2 - 1, z - s / 2) * CFrame.Angles(r(-0.08, 0.08), r(-0.3, 0.3), side * r(0.02, 0.16)), color:Lerp(BLACK, r(0, 0.2)), material)
			local h2 = L.height * r(0.4, 0.6)
			c:block(V3(r(9, 13), h2, s + r(2, 5)), CFrame.new(side * (L.halfW - r(0, 2)), L.height - h2 / 2 + 2, z - s / 2 - r(0, 3)) * CFrame.Angles(r(-0.1, 0.1), r(-0.3, 0.3), side * r(0.3, 0.55)), color:Lerp(BLACK, r(0.1, 0.3)), material)
			z -= s
		end
	end
	local n = math.max(4, math.floor(L.halfW * 2 / s))
	for i = 0, n do
		local x = -L.halfW + i * (L.halfW * 2 / n)
		local bow = math.cos((x / L.halfW) * 1.3) * 5
		local h = L.height * r(0.6, 0.9)
		c:block(V3(s + r(2, 5), h, r(7, 11)), CFrame.new(x, h / 2 - 1, L.farZ - bow + r(0, 2)) * CFrame.Angles(r(0.02, 0.14), r(-0.3, 0.3), r(-0.08, 0.08)), color:Lerp(BLACK, r(0, 0.22)), material)
	end
end
-- stalactites: a thick root and a thin tip, hanging over the ground between the party and the far wall
local function stalactites(c: any, n: number, color: Color3, material: Enum.Material, longest: number?)
	local L, r = c.L, c.rand
	for _ = 1, n do
		local x, z = r(-L.halfW + 3, L.halfW - 3), r(L.farZ + 3, L.nearZ - 10)
		-- (none right over the middle of the fight: the camera looks up through there)
		if math.abs(x) < 8 and z > L.bossZ - 4 and z < L.partyZ + 16 then
			x = (if x < 0 then -1 else 1) * r(9, L.halfW - 3)
		end
		local len = r(4, longest or 12)
		local w = len * r(0.22, 0.34)
		c:block(V3(w, len * 0.55, w), CFrame.new(x, L.height - len * 0.2, z) * CFrame.Angles(r(-0.06, 0.06), r(0, 3), r(-0.06, 0.06)), color:Lerp(BLACK, r(0, 0.2)), material)
		c:block(V3(w * 0.5, len * 0.6, w * 0.5), CFrame.new(x, L.height - len * 0.72, z) * CFrame.Angles(0, r(0, 3), 0), color, material)
	end
end
local function stalagmites(c: any, n: number, color: Color3, material: Enum.Material)
	local L, r = c.L, c.rand
	for _ = 1, n do
		local side = if r() < 0.5 then -1 else 1
		local x, z = side * r(L.halfW * 0.5, L.halfW - 2), r(L.farZ + 3, L.nearZ - 6)
		local h = r(3, 9)
		local w = h * r(0.3, 0.42)
		c:block(V3(w, h * 0.6, w), CFrame.new(x, h * 0.3 - 0.4, z) * CFrame.Angles(r(-0.08, 0.08), r(0, 3), r(-0.08, 0.08)), color:Lerp(BLACK, r(0, 0.2)), material)
		c:block(V3(w * 0.5, h * 0.55, w * 0.5), CFrame.new(x, h * 0.8 - 0.4, z) * CFrame.Angles(0, r(0, 3), 0), color, material)
	end
end
-- the ring the fight is fought in: a thin band of the Gate's colour set into the floor
local function ring(c: any, at: Vector3, diameter: number, floorColor: Color3, floorMat: Enum.Material, dim: number?)
	c:accent(c:disc(V3(at.X, at.Y + 0.02, at.Z), diameter, 0.06, c.light, M.Neon), dim or 0.2)
	c:disc(V3(at.X, at.Y + 0.03, at.Z), diameter - 0.9, 0.08, floorColor, floorMat)
end
-- a pair of great doors in a frame, closed, with the Gate's light in the seam.
-- at: the middle of the threshold; yaw 0 faces +Z (the far doors, seen from the hall)
local function doors(c: any, at: Vector3, yaw: number, width: number, height: number, frameColor: Color3, leafColor: Color3, material: Enum.Material): any
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local t = 2.2
	c:block(V3(t, height + t, t + 1), base * CFrame.new(-(width / 2 + t / 2), (height + t) / 2, 0), frameColor, material)
	c:block(V3(t, height + t, t + 1), base * CFrame.new(width / 2 + t / 2, (height + t) / 2, 0), frameColor, material)
	c:block(V3(width + t * 2 + 2, t + 0.6, t + 1.4), base * CFrame.new(0, height + t / 2 + 0.3, 0), frameColor, material)
	local keystone = c:block(V3(2.4, 2.4, t + 1.8), base * CFrame.new(0, height + t / 2 + 0.3, 0) * CFrame.Angles(0, 0, math.rad(45)), c.light, M.Neon)
	c:accent(keystone, 0.1)
	-- what's behind them: the light of where they lead
	local glow = c:block(V3(width, height, 0.4), base * CFrame.new(0, height / 2, -1.6), c.light, M.Neon, 0.25)
	c:accent(glow, 0.35)
	local rec: any = { at = at, yaw = yaw, width = width, height = height, open = 0, leaves = {}, glow = glow }
	for side = -1, 1, 2 do
		local hinge = base * CFrame.new(side * width / 2, 0, 0)
		local leafCf = CFrame.new(-side * width / 4, height / 2, 0)
		local leaf = c:block(V3(width / 2, height, 0.9), hinge * leafCf, leafColor, material)
		local band1 = c:block(V3(width / 2 - 0.5, 0.5, 1.1), hinge * leafCf * CFrame.new(0, height * 0.28, 0), frameColor:Lerp(BLACK, 0.3), M.Metal)
		local band2 = c:block(V3(width / 2 - 0.5, 0.5, 1.1), hinge * leafCf * CFrame.new(0, -height * 0.28, 0), frameColor:Lerp(BLACK, 0.3), M.Metal)
		local seam = c:block(V3(0.22, height - 1, 1.0), hinge * CFrame.new(-side * (width / 2 - 0.12), height / 2, 0), c.light, M.Neon)
		c:accent(seam, 0)
		table.insert(rec.leaves, { side = side, hinge = hinge, parts = { { leaf, leafCf }, { band1, leafCf * CFrame.new(0, height * 0.28, 0) }, { band2, leafCf * CFrame.new(0, -height * 0.28, 0) }, { seam, CFrame.new(-side * (width / 2 - 0.12), height / 2, 0) } } })
	end
	c:lamp(at + V3(0, height * 0.6, 0) + (base - base.Position) * V3(0, 0, 3), { accent = true, range = 26, brightness = 1.2 })
	return rec
end
-- the doors swing (k 0 closed .. 1 open, away from whoever is looking)
function RaidChambers.swing(chamber: any, which: string, k: number)
	local rec = chamber.doors and chamber.doors[which]
	if not rec then
		return
	end
	rec.open = k
	for _, leaf in rec.leaves do
		local turn = CFrame.Angles(0, -leaf.side * math.rad(104) * k, 0)
		for _, pc in leaf.parts do
			pc[1].CFrame = chamber.origin * leaf.hinge * turn * pc[2]
		end
	end
end
-- a stepped dais for the boss
local function dais(c: any, color: Color3, material: Enum.Material, round: boolean?)
	local L = c.L
	if L.daisY <= 0 or L.kind ~= "boss" then
		return
	end
	local steps = math.max(1, math.min(4, math.floor(L.daisY / 0.8 + 0.5)))
	local top = math.max(14, L.H * 1.25)
	for i = 1, steps do
		local y = L.daisY * i / steps
		local d = top + (steps - i) * 5
		if round then
			c:disc(V3(0, y - L.daisY / steps, L.bossZ - 2), d, L.daisY / steps, color:Lerp(BLACK, (steps - i) * 0.06), material)
		else
			c:block(V3(d, L.daisY / steps, d * 0.8), CFrame.new(0, y - L.daisY / steps / 2, L.bossZ - 2), color:Lerp(BLACK, (steps - i) * 0.06), material)
		end
	end
end
-- motes of mana adrift in the air (one emitter for the whole room)
local function motes(c: any, color: Color3?, rate: number?)
	if c.lite then
		return
	end
	local L = c.L
	local holder = Instance.new("Part")
	holder.Name = "Motes"
	holder.Size = V3(L.halfW * 1.6, 1, (L.nearZ - L.farZ) * 0.7)
	c:add(holder, CFrame.new(0, 1, (L.nearZ + L.farZ) / 2), BLACK, M.SmoothPlastic, 1)
	c.count -= 1
	c.points += 1
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color or c.light)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = rate or 10
	pe.Lifetime = NumberRange.new(4, 7)
	pe.Speed = NumberRange.new(0.4, 1.4)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.32), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pe.Acceleration = V3(0, 0.4, 0)
	pe.Parent = holder
	if color == nil then
		table.insert(c.emitters, pe)
	end
end
-- the far doors of a hall (the boss room's), and the way in behind the party
local function ends(c: any, frame: Color3, leaf: Color3, material: Enum.Material)
	local L = c.L
	c.doors = {}
	if L.kind == "halls" then
		c.doors.far = doors(c, V3(0, 0, L.farZ + 1.5), 0, 15, 18, frame, leaf, material)
	end
	if L.kind ~= "small" then
		c.doors.near = doors(c, V3(0, 0, L.nearZ - 1.5), math.pi, 13, 15, frame, leaf, material)
	end
end
-- lamps along both walls, in order from the doors to the far end: fn(x, z, side) builds one
local function alongWalls(c: any, inset: number, every: number, fn: (number, number, number) -> ())
	local L = c.L
	local z = L.nearZ - every * 0.7
	while z > L.farZ + 5 do
		fn(-(L.halfW - inset), z, -1)
		fn(L.halfW - inset, z, 1)
		z -= every
	end
end
-- two rows of pillars down the hall: fn(x, z, side)
local function colonnade(c: any, x: number, every: number, fn: (number, number, number) -> ())
	local L = c.L
	local z = L.nearZ - every
	while z > L.farZ + 6 do
		-- (none where the boss stands)
		if not (L.kind == "boss" and math.abs(z - L.bossZ) < L.H * 0.45 and x < L.H * 0.6) then
			fn(-x, z, -1)
			fn(x, z, 1)
		end
		z -= every
	end
end

-- ── the themes ──────────────────────────────────────────────────────────────
local THEMES: { [string]: (any) -> any } = {}

-- a limestone cavern (variant "warren": a goblin camp in it; "roost": a shaft of light, bats' rock)
THEMES.cavern = function(c)
	local L, r = c.L, c.rand
	local stone = rgb(96, 84, 74)
	local dark = rgb(54, 48, 46)
	floorSlab(c, rgb(78, 70, 64), M.Slate)
	shell(c, rgb(30, 27, 28), M.Slate)
	rockWalls(c, stone, M.Slate, if L.kind == "boss" then 13 else 12)
	stalactites(c, if c.variant == "roost" then 20 else 13, dark:Lerp(stone, 0.4), M.Slate, if c.variant == "roost" then 16 else 11)
	stalagmites(c, 9, stone, M.Slate)
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.5, 34), rgb(78, 70, 64), M.Slate, 0.45)
	dais(c, rgb(88, 78, 70), M.Slate, true)
	ends(c, rgb(70, 62, 56), rgb(58, 44, 34), M.Wood)
	alongWalls(c, 4, 14, function(x, z, side)
		c:crystals(V3(x + side * r(0, 2), r(0, 5), z + r(-3, 3)), r(2.2, 4), 3)
	end)
	-- the far wall: a seam of crystal behind the boss
	for i = -2, 2 do
		c:crystals(V3(i * L.halfW * 0.28 + r(-2, 2), r(2, L.height * 0.45), L.farZ + 3), r(3, 6), 2, i % 2 == 0)
	end
	if c.variant == "warren" and L.kind ~= "small" then
		-- a goblin camp: a palisade of stakes, totems, a fire
		for i = -3, 3 do
			if i ~= 0 then
				c:post(V3(i * 5.5, 0, L.farZ + 9 + math.abs(i)), r(7, 11), 1.1, rgb(84, 62, 44), M.Wood)
			end
		end
		for side = -1, 1, 2 do
			local x = side * (L.halfW * 0.55)
			c:post(V3(x, 0, L.bossZ - 2), 10, 1.4, rgb(74, 54, 40), M.Wood)
			c:block(V3(4.6, 1.2, 1.2), CFrame.new(x, 8.2, L.bossZ - 2), rgb(74, 54, 40), M.Wood)
			c:accent(c:block(V3(1.5, 1.5, 0.5), CFrame.new(x, 6, L.bossZ - 1.2) * CFrame.Angles(0, 0, math.rad(45)), c.light, M.Neon), 0.1)
			c:brazier(V3(x * 0.72, 0, L.bossZ + 5), 2.2)
		end
		c:banner(V3(0, L.height * 0.62, L.farZ + 7), 5, 9, rgb(120, 40, 34))
	elseif c.variant == "roost" and L.kind ~= "small" then
		-- a break in the roof: a shaft of the Gate's light, and the rock they hang from
		local shaft = c:cyl(L.height, 9, CFrame.new(r(-4, 4), L.height / 2, L.bossZ - 3) * CFrame.Angles(0, 0, math.rad(90)), c.light, M.Neon, 0.86)
		c:accent(shaft, 0.1)
		c:lamp(V3(0, L.height * 0.6, L.bossZ - 3), { accent = true, range = 40, brightness = 1.6, order = 1 })
		for _ = 1, 9 do
			c:boulder(V3(r(-L.halfW * 0.7, L.halfW * 0.7), r(0.3, 1.2), r(L.farZ + 6, L.bossZ - 6)), V3(r(2, 5), r(1, 2.4), r(2, 5)), rgb(210, 204, 190), M.Limestone)
		end
	end
	for _ = 1, 8 do
		c:boulder(V3(r(-L.halfW + 4, L.halfW - 4), r(0.2, 0.8), r(L.farZ + 5, L.nearZ - 8)), V3(r(1.2, 3), r(0.8, 1.8), r(1.2, 3)), stone, M.Slate)
	end
	motes(c)
	return { ambient = { 74, 66, 70 }, fog = { 20, 16, 18 }, density = 0.34, reverb = "Cave" }
end

-- a crystal mine: timber frames down a tunnel, rails, a cart, seams of crystal
THEMES.mine = function(c)
	local L, r = c.L, c.rand
	local stone, timber = rgb(84, 66, 54), rgb(96, 70, 44)
	floorSlab(c, rgb(70, 56, 46), M.Ground)
	shell(c, rgb(28, 22, 20), M.Slate)
	rockWalls(c, stone, M.Rock, 13)
	-- timber frames across the hall
	local z = L.nearZ - 10
	local n = 0
	while z > L.farZ + 8 do
		n += 1
		local w = L.halfW - 3
		local h = L.height - 3
		c:block(V3(1.8, h, 1.8), CFrame.new(-w, h / 2, z), timber, M.Wood)
		c:block(V3(1.8, h, 1.8), CFrame.new(w, h / 2, z), timber, M.Wood)
		c:block(V3(w * 2 + 4, 2, 2), CFrame.new(0, h + 1, z), timber:Lerp(BLACK, 0.12), M.Wood)
		c:block(V3(1.2, 9, 1.2), CFrame.new(-w + 3, h - 3, z) * CFrame.Angles(0, 0, math.rad(-42)), timber, M.Wood)
		c:block(V3(1.2, 9, 1.2), CFrame.new(w - 3, h - 3, z) * CFrame.Angles(0, 0, math.rad(42)), timber, M.Wood)
		-- a lantern hangs from each
		local side = if n % 2 == 0 then -1 else 1
		c:block(V3(0.15, 3, 0.15), CFrame.new(side * w * 0.55, h - 1.5, z), rgb(30, 28, 28), M.Metal)
		local lamp = c:block(V3(1.1, 1.4, 1.1), CFrame.new(side * w * 0.55, h - 3.6, z), rgb(255, 196, 110), M.Neon)
		c:lamp(V3(side * w * 0.55, h - 3.6, z), { color = rgb(255, 190, 110), range = 30, brightness = 1.5, flicker = true, holder = lamp })
		z -= 15
	end
	-- the rails, off to one side, and a cart of crystal
	local railX = L.halfW * 0.45
	for _, dx in { -1.3, 1.3 } do
		c:block(V3(0.35, 0.35, L.nearZ - L.farZ - 6), CFrame.new(railX + dx, 0.2, (L.nearZ + L.farZ) / 2), rgb(60, 60, 66), M.Metal)
	end
	z = L.nearZ - 6
	while z > L.farZ + 6 do
		c:block(V3(4.2, 0.25, 0.9), CFrame.new(railX, 0.1, z), timber:Lerp(BLACK, 0.3), M.Wood)
		z -= 7
	end
	local cartZ = L.bossZ + 9
	c:block(V3(4, 2.4, 6), CFrame.new(railX, 2.0, cartZ), rgb(76, 60, 50), M.Metal)
	c:block(V3(4.4, 0.4, 6.4), CFrame.new(railX, 3.3, cartZ), rgb(50, 44, 40), M.Metal)
	c:crystals(V3(railX, 3.2, cartZ), 2.6, 4)
	-- seams of crystal in the walls, and the heap at the face
	alongWalls(c, 3, 15, function(x, zz, side)
		local seam = c:block(V3(0.6, r(7, 12), 1.0), CFrame.new(x + side * 1.5, r(5, L.height * 0.5), zz + 7) * CFrame.Angles(r(-0.6, 0.6), 0, 0), c.light, M.Neon)
		c:accent(seam, 0.15)
		c:lamp(V3(x - side * 2, 6, zz + 7), { accent = true, range = 20, brightness = 1.0 })
	end)
	for i = -2, 2 do
		c:crystals(V3(i * L.halfW * 0.3, 0, L.farZ + 5 + math.abs(i) * 2), r(4, 8), 3, i % 2 == 0)
	end
	for _ = 1, 10 do
		c:boulder(V3(r(-L.halfW + 4, L.halfW - 4), r(0.2, 0.8), r(L.farZ + 4, L.nearZ - 8)), V3(r(1.4, 3.2), r(0.8, 2), r(1.4, 3.2)), stone, M.Rock)
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.4, 32), rgb(70, 56, 46), M.Ground, 0.45)
	dais(c, rgb(92, 74, 60), M.Rock)
	ends(c, timber:Lerp(BLACK, 0.2), timber, M.WoodPlanks)
	motes(c)
	return { ambient = { 78, 64, 56 }, fog = { 22, 16, 12 }, density = 0.36, reverb = "Cave" }
end

-- a web nest: a great web behind the brood, egg sacs on threads, cocoons
THEMES.nest = function(c)
	local L, r = c.L, c.rand
	local stone = rgb(58, 56, 66)
	local silk = rgb(226, 228, 236)
	floorSlab(c, rgb(50, 48, 56), M.Slate)
	shell(c, rgb(18, 17, 22), M.Slate)
	rockWalls(c, stone, M.Slate, 13)
	stalactites(c, 8, stone, M.Slate, 9)
	-- the great web at the far end: spokes and three rings
	local hub = V3(0, L.height * 0.5, L.farZ + 6)
	local spokes = 10
	local R = math.min(L.halfW * 0.95, L.height * 0.6)
	for i = 0, spokes / 2 - 1 do
		-- (each one runs right across the hub: two spokes)
		local a = i / spokes * math.pi * 2
		c:block(V3(R * 2.1, 0.16, 0.16), CFrame.new(hub) * CFrame.Angles(0, 0, a), silk, M.SmoothPlastic, 0.25)
	end
	for ringI = 1, 3 do
		local rr = R * ringI / 3.2
		for i = 0, spokes - 1 do
			local a0, a1 = i / spokes * math.pi * 2, (i + 1) / spokes * math.pi * 2
			local p0 = hub + V3(math.cos(a0) * rr, math.sin(a0) * rr, 0)
			local p1 = hub + V3(math.cos(a1) * rr, math.sin(a1) * rr, 0)
			c:block(V3(0.12, 0.12, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), silk, M.SmoothPlastic, 0.3)
		end
	end
	c:lamp(hub + V3(0, 0, 4), { accent = true, range = 44, brightness = 1.5, order = 1 })
	-- threads from the roof to the floor, egg sacs on some
	for i = 1, 14 do
		local x, z = r(-L.halfW + 4, L.halfW - 4), r(L.farZ + 8, L.nearZ - 10)
		if math.abs(x) < 9 and z > L.bossZ - 5 then
			x = (if x < 0 then -1 else 1) * r(10, L.halfW - 4)
		end
		local lean = V3(r(-5, 5), 0, r(-5, 5))
		local top, bottom = V3(x, L.height, z), V3(x, 0, z) + lean
		if i <= 8 then
			local hang = r(L.height * 0.3, L.height * 0.6)
			c:block(V3(0.12, hang, 0.12), CFrame.new(x, L.height - hang / 2, z), silk, M.SmoothPlastic, 0.3)
			local d = r(2.4, 4.2)
			local sac = c:ball(V3(d, d * 1.3, d), V3(x, L.height - hang - d * 0.5, z), rgb(214, 208, 190), M.SmoothPlastic)
			if i % 2 == 0 then
				c:accent(c:ball(d * 0.45, V3(x, L.height - hang - d * 0.5, z + d * 0.32), c.light, M.Neon, 0.2), 0.2)
				c:lamp(V3(x, L.height - hang - d * 0.5, z), { accent = true, range = 16, brightness = 0.9, holder = sac })
			end
		else
			c:block(V3(0.14, 0.14, (bottom - top).Magnitude), CFrame.lookAt((top + bottom) / 2, bottom), silk, M.SmoothPlastic, 0.35)
		end
	end
	-- cocoons against the walls, sheets of web on the floor
	for _ = 1, 6 do
		local side = if r() < 0.5 then -1 else 1
		local at = V3(side * (L.halfW - r(3, 6)), r(2, 5), r(L.farZ + 6, L.nearZ - 10))
		c:ball(V3(2.2, 5, 2.2), at, silk:Lerp(rgb(150, 150, 160), 0.2), M.Fabric)
		c:block(V3(0.14, L.height - at.Y, 0.14), CFrame.new(at.X, (L.height + at.Y) / 2 + 2, at.Z), silk, M.SmoothPlastic, 0.3)
	end
	for _ = 1, 5 do
		c:disc(V3(r(-L.halfW + 6, L.halfW - 6), 0.02, r(L.farZ + 6, L.nearZ - 10)), r(6, 12), 0.05, silk, M.SmoothPlastic, 0.72)
	end
	alongWalls(c, 4, 16, function(x, z, side)
		c:crystals(V3(x + side, r(0, 3), z), r(1.8, 3), 2)
	end)
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.4, 32), rgb(50, 48, 56), M.Slate, 0.5)
	dais(c, rgb(64, 62, 72), M.Slate, true)
	ends(c, rgb(52, 50, 60), rgb(44, 40, 46), M.Wood)
	motes(c, silk, 6)
	return { ambient = { 62, 62, 80 }, fog = { 12, 12, 18 }, density = 0.4, reverb = "Cave" }
end

-- a timber fort hall (variant "warcamp": black stone, war drums)
THEMES.fort = function(c)
	local L, r = c.L, c.rand
	local war = c.variant == "warcamp"
	local log = if war then rgb(58, 44, 38) else rgb(104, 76, 48)
	local stone = if war then rgb(50, 46, 50) else rgb(110, 104, 96)
	local cloth = if war then rgb(120, 26, 26) else rgb(46, 70, 54)
	floorSlab(c, if war then rgb(56, 50, 50) else rgb(120, 92, 62), if war then M.Cobblestone else M.WoodPlanks)
	shell(c, rgb(24, 20, 18), M.Wood)
	-- the palisade: logs down both sides and across the far end, on a stone footing
	local step = 5.2
	for side = -1, 1, 2 do
		c:block(V3(4, 5, L.nearZ - L.farZ + 4), CFrame.new(side * (L.halfW + 1), 2.5, (L.nearZ + L.farZ) / 2), stone, M.Cobblestone)
		local z = L.nearZ - 3
		local k = 0
		while z > L.farZ + 1 do
			k += 1
			local h = L.height * (if k % 2 == 0 then 0.74 else 0.82) + r(-0.6, 0.6)
			c:post(V3(side * (L.halfW + 0.5), 4, z), h, step * 0.96, log:Lerp(BLACK, r(0, 0.18)), M.Wood)
			z -= step
		end
	end
	local x = -L.halfW
	while x <= L.halfW do
		c:post(V3(x, 0, L.farZ + 1), L.height * 0.86 + r(-0.8, 0.8), step * 0.96, log:Lerp(BLACK, r(0, 0.18)), M.Wood)
		x += step
	end
	-- roof trusses
	local z = L.nearZ - 12
	while z > L.farZ + 8 do
		local h = L.height - 2
		c:block(V3(L.halfW * 2 + 2, 1.6, 1.6), CFrame.new(0, h - 5, z), log:Lerp(BLACK, 0.15), M.Wood)
		for side = -1, 1, 2 do
			c:block(V3(L.halfW * 1.12, 1.4, 1.4), CFrame.new(side * L.halfW * 0.5, h - 1.6, z) * CFrame.Angles(0, 0, -side * math.rad(17)), log, M.Wood)
		end
		c:block(V3(1.4, 6.4, 1.4), CFrame.new(0, h - 2, z), log, M.Wood)
		z -= 16
	end
	-- banners down the walls, braziers under them
	alongWalls(c, 3.4, 15, function(bx, bz, side)
		c:banner(V3(bx, L.height * 0.7, bz), 4.4, L.height * 0.34, cloth, true)
		c:brazier(V3(bx - side * 2.6, 0, bz - 7.5), 2.6, false)
	end)
	-- behind the boss: the great banner, shields, a war drum
	c:banner(V3(0, L.height * 0.8, L.farZ + 4.4), 9, L.height * 0.42, cloth)
	for side = -1, 1, 2 do
		for k = 1, 3 do
			local sx = side * (7 + k * 4.4)
			c:cyl(0.5, 3.4, CFrame.new(sx, L.height * 0.36, L.farZ + 4.2) * CFrame.Angles(0, math.rad(90), 0), if k % 2 == 0 then cloth else stone:Lerp(WHITE, 0.2), M.Wood)
			c:accent(c:ball(0.9, V3(sx, L.height * 0.36, L.farZ + 4.6), c.light, M.Neon), 0.2)
		end
		if L.kind ~= "small" then
			c:cyl(3.4, 4.6, CFrame.new(side * L.halfW * 0.62, 2.4, L.bossZ - 4) * CFrame.Angles(0, 0, math.rad(90)), rgb(90, 60, 40), M.Wood)
			c:disc(V3(side * L.halfW * 0.62, 4.1, L.bossZ - 4), 4.4, 0.2, rgb(214, 196, 160), M.Fabric)
			c:brazier(V3(side * L.halfW * 0.42, 0, L.bossZ - 6), 3.4, true)
		end
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.4, 32), if war then rgb(56, 50, 50) else rgb(120, 92, 62), if war then M.Cobblestone else M.WoodPlanks, 0.4)
	dais(c, stone, M.Cobblestone)
	ends(c, log:Lerp(BLACK, 0.25), log, M.WoodPlanks)
	motes(c, rgb(255, 180, 110), 6)
	return { ambient = if war then { 78, 60, 60 } else { 84, 72, 62 }, fog = if war then { 22, 12, 12 } else { 20, 15, 10 }, density = 0.3, reverb = "Hangar" }
end

-- a crypt: vaults on square pillars, stone coffins, candles (variant "catacomb": lower, closer)
THEMES.crypt = function(c)
	local L, r = c.L, c.rand
	local stone = rgb(104, 106, 112)
	local dark = rgb(58, 60, 68)
	if c.variant == "catacomb" then
		stone, dark = rgb(92, 84, 86), rgb(52, 46, 50)
	end
	floorSlab(c, dark:Lerp(stone, 0.4), M.Cobblestone)
	shell(c, dark:Lerp(BLACK, 0.35), M.Slate)
	-- the walls: plain stone, a deep niche between every pair of pilasters
	for side = -1, 1, 2 do
		c:block(V3(3, L.height, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 2), L.height / 2, (L.nearZ + L.farZ) / 2), stone:Lerp(BLACK, 0.25), M.Brick)
	end
	c:block(V3(L.halfW * 2 + 8, L.height, 3), CFrame.new(0, L.height / 2, L.farZ - 2), stone:Lerp(BLACK, 0.3), M.Brick)
	c:block(V3(L.halfW * 2 + 8, 3, L.nearZ - L.farZ + 8), CFrame.new(0, L.height + 1.5, (L.nearZ + L.farZ) / 2), dark, M.Slate)
	-- pillars and the vault's ribs between them
	local px = L.halfW * 0.56
	colonnade(c, px, 14, function(x, z, side)
		c:block(V3(4.4, 1.6, 4.4), CFrame.new(x, 0.8, z), stone, M.Slate)
		c:block(V3(3.2, L.height - 3.4, 3.2), CFrame.new(x, L.height / 2 - 0.1, z), stone:Lerp(BLACK, 0.1), M.Slate)
		c:block(V3(4.6, 1.8, 4.6), CFrame.new(x, L.height - 0.9, z), stone, M.Slate)
		if side == 1 then
			-- the rib over the nave, a pointed arch of two beams
			local span = px + 1
			for s2 = -1, 1, 2 do
				c:block(V3(span * 1.12, 1.4, 1.6), CFrame.new(s2 * span * 0.5, L.height - 2.4 + span * 0.0, z) * CFrame.Angles(0, 0, -s2 * math.rad(20)), stone:Lerp(BLACK, 0.2), M.Slate)
			end
		end
		-- a candle stand by each pillar, in the Gate's cold light
		local stand = V3(x - side * 3, 0, z + 2.4)
		c:post(stand, 4.4, 0.4, rgb(40, 38, 40), M.Metal)
		c:block(V3(1.8, 0.3, 1.8), CFrame.new(stand + V3(0, 4.5, 0)), rgb(40, 38, 40), M.Metal)
		c:flame(stand + V3(0, 4.7, 0), 0.9, nil, 22, true)
	end)
	-- stone coffins along the walls
	alongWalls(c, 4.4, 14, function(x, z, side)
		c:block(V3(3.6, 2.4, 8), CFrame.new(x, 1.2, z - 7), stone:Lerp(BLACK, 0.15), M.Slate)
		c:block(V3(4, 0.7, 8.6), CFrame.new(x, 2.7, z - 7) * CFrame.Angles(0, r(-0.05, 0.05), 0), stone, M.Slate)
		c:accent(c:block(V3(0.3, 0.2, 6), CFrame.new(x, 3.1, z - 7), c.light, M.Neon), 0.3)
	end)
	-- the far end: a tall arch with a gate of bars, lit from behind
	local ax = math.min(L.halfW * 0.6, L.H * 0.9 + 4)
	local ah = math.min(L.height - 4, L.H * 1.25 + 5)
	c:block(V3(3, ah, 3), CFrame.new(-ax, ah / 2, L.farZ + 2), stone, M.Slate)
	c:block(V3(3, ah, 3), CFrame.new(ax, ah / 2, L.farZ + 2), stone, M.Slate)
	for s2 = -1, 1, 2 do
		c:block(V3(ax * 1.22, 2.6, 3), CFrame.new(s2 * ax * 0.5, ah + ax * 0.24, L.farZ + 2) * CFrame.Angles(0, 0, -s2 * math.rad(28)), stone, M.Slate)
	end
	c:accent(c:block(V3(ax * 2 - 3, ah, 0.4), CFrame.new(0, ah / 2, L.farZ + 0.4), c.light, M.Neon, 0.3), 0.55)
	local bars = math.max(5, math.floor(ax * 2 / 3))
	for i = 1, bars do
		c:block(V3(0.45, ah, 0.45), CFrame.new(-ax + i * (ax * 2 / (bars + 1)), ah / 2, L.farZ + 1.2), rgb(26, 26, 30), M.Metal)
	end
	c:lamp(V3(0, ah * 0.6, L.farZ + 5), { accent = true, range = 50, brightness = 1.8, order = 1 })
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.0, 28), dark:Lerp(stone, 0.4), M.Cobblestone, 0.4)
	dais(c, stone, M.Slate)
	ends(c, stone, rgb(46, 44, 50), M.Metal)
	motes(c)
	return { ambient = { 66, 70, 84 }, fog = { 12, 14, 20 }, density = 0.42, reverb = "StoneCorridor" }
end

-- a drowned ruin: black water over the floor, broken columns, a stair to an altar
-- (variant "sanctum": dry, rune stones; "archive": shelves of books standing in the water)
THEMES.ruin = function(c)
	local L, r = c.L, c.rand
	local dry = c.variant == "sanctum"
	local stone = if dry then rgb(150, 132, 104) else rgb(110, 124, 122)
	local dark = if dry then rgb(70, 60, 48) else rgb(34, 46, 50)
	local floorCol = if dry then rgb(138, 120, 94) else rgb(86, 100, 100)
	-- the causeway everyone stands on, and the pool round it
	c:block(V3(L.halfW * 2 + 16, 3, L.nearZ - L.farZ + 16), CFrame.new(0, -3.4, (L.nearZ + L.farZ) / 2), dark, M.Slate)
	local cw = if L.kind == "boss" then math.max(26, L.H * 1.6) else 24
	c:block(V3(cw, 2, L.nearZ - L.bossZ + 14), CFrame.new(0, -1, (L.nearZ + L.bossZ) / 2 - 5), floorCol, if dry then M.Sandstone else M.Cobblestone)
	if dry then
		c:block(V3(L.halfW * 2 + 14, 1.2, L.nearZ - L.farZ + 14), CFrame.new(0, -0.9, (L.nearZ + L.farZ) / 2), rgb(170, 150, 112), M.Sand)
	else
		local water = c:block(V3(L.halfW * 2 + 14, 0.5, L.nearZ - L.farZ + 14), CFrame.new(0, -0.55, (L.nearZ + L.farZ) / 2), rgb(20, 60, 70), M.Glass, 0.35)
		water.Reflectance = 0.25
	end
	shell(c, dark:Lerp(BLACK, 0.4), M.Slate, false)
	for side = -1, 1, 2 do
		c:block(V3(3, L.height, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 2), L.height / 2 - 1, (L.nearZ + L.farZ) / 2), stone:Lerp(BLACK, 0.35), M.Brick)
	end
	-- the roof is half gone: slabs of it, and shafts of the Gate's light through the gaps
	local z = L.nearZ - 4
	local k = 0
	while z > L.farZ do
		k += 1
		local w = L.halfW * r(0.7, 1.15)
		local side = if k % 2 == 0 then -1 else 1
		c:block(V3(w + 6, 3, 15), CFrame.new(side * (L.halfW - w / 2 + 2), L.height + 1.5, z - 8) * CFrame.Angles(0, 0, side * r(0, 0.06)), dark, M.Slate)
		if k % 2 == 1 and L.kind ~= "small" then
			local sx = -side * r(L.halfW * 0.25, L.halfW * 0.6)
			c:accent(c:block(V3(4, L.height * 1.2, 4), CFrame.new(sx, L.height * 0.52, z - 8) * CFrame.Angles(0, 0, side * 0.2), c.light, M.Neon, 0.9), 0.1)
			c:lamp(V3(sx - side * 3, 3, z - 8), { accent = true, range = 26, brightness = 1.1 })
		end
		z -= 16
	end
	-- columns, some broken, some fallen
	local px = math.max(cw / 2 + 3.5, L.halfW * 0.55)
	local n = 0
	colonnade(c, px, 15, function(x, zz, side)
		n += 1
		local broken = (n + (if side > 0 then 1 else 0)) % 3 == 0
		local h = if broken then r(6, L.height * 0.45) else L.height
		c:block(V3(5, 1.6, 5), CFrame.new(x, 0.2, zz), stone, M.Slate)
		c:post(V3(x, 1, zz), h - 1, 3.4, stone:Lerp(BLACK, r(0, 0.14)), if dry then M.Sandstone else M.Slate)
		if broken then
			c:cyl(r(5, 8), 3.4, CFrame.new(x + side * r(3, 6), 0.9, zz + r(-4, 4)) * CFrame.Angles(0, r(0, 3), 0), stone, if dry then M.Sandstone else M.Slate)
		else
			c:block(V3(5.2, 1.6, 5.2), CFrame.new(x, L.height - 0.8, zz), stone, M.Slate)
		end
		if dry then
			c:accent(c:block(V3(0.4, h * 0.5, 0.3), CFrame.new(x - side * 1.75, h * 0.45, zz), c.light, M.Neon), 0.15)
			if n % 2 == 0 then
				c:lamp(V3(x - side * 3, h * 0.45, zz), { accent = true, range = 22, brightness = 1.0 })
			end
		end
	end)
	-- the far end: a stair up to an apse and its altar window
	local stairW = math.max(22, L.H * 1.5)
	for i = 1, 4 do
		c:block(V3(stairW + (4 - i) * 4, 1, 4), CFrame.new(0, i * 1 - 0.5 - 1, L.farZ + 4 + (4 - i) * 4), stone:Lerp(BLACK, i * 0.04), M.Slate)
	end
	c:block(V3(L.halfW * 2 + 8, L.height, 3), CFrame.new(0, L.height / 2 - 1, L.farZ - 2), stone:Lerp(BLACK, 0.4), M.Brick)
	local wh = math.min(L.height * 0.7, L.H * 1.2 + 6)
	for i = -1, 1 do
		c:accent(c:block(V3(if i == 0 then 6 else 3.6, if i == 0 then wh else wh * 0.75, 0.4), CFrame.new(i * 9, 4 + (if i == 0 then wh else wh * 0.75) / 2, L.farZ - 0.2), c.light, M.Neon, 0.15), 0.3)
	end
	c:lamp(V3(0, wh * 0.6, L.farZ + 6), { accent = true, range = 54, brightness = 1.9, order = 1 })
	if c.variant == "archive" then
		-- shelves standing in the water, pages adrift
		alongWalls(c, 4.5, 13, function(x, zz, side)
			local h = L.height * r(0.55, 0.8)
			c:block(V3(3, h, 9), CFrame.new(x, h / 2 - 1, zz - 6) * CFrame.Angles(0, 0, side * r(-0.05, 0.02)), rgb(54, 38, 30), M.Wood)
			for row = 1, 3 do
				c:block(V3(0.5, 1.5, 8), CFrame.new(x - side * 1.4, h * row / 4, zz - 6), ({ rgb(120, 40, 40), rgb(40, 70, 110), rgb(150, 120, 60) })[row], M.Fabric)
			end
		end)
		for _ = 1, 12 do
			c:block(V3(1.1, 0.04, 1.5), CFrame.new(r(-L.halfW + 5, L.halfW - 5), r(-0.25, 9), r(L.farZ + 6, L.nearZ - 10)) * CFrame.Angles(r(-0.5, 0.5), r(0, 3), r(-0.5, 0.5)), rgb(232, 226, 204), M.SmoothPlastic)
		end
	elseif dry then
		-- rune stones round the floor
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2 + 0.4
			local at = V3(math.cos(a) * L.halfW * 0.74, 0, (L.bossZ + L.partyZ) / 2 + math.sin(a) * L.halfW * 0.8)
			c:block(V3(3, r(7, 12), 1.6), CFrame.new(at + V3(0, 4, 0)) * CFrame.Angles(r(-0.1, 0.1), a, r(-0.1, 0.1)), stone:Lerp(BLACK, 0.2), M.Sandstone)
			c:accent(c:block(V3(1.4, 1.4, 0.3), CFrame.new(at + V3(0, 6, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -0.9) * CFrame.Angles(0, 0, math.rad(45)), c.light, M.Neon), 0.1)
		end
	else
		-- weed and coral out of the water
		for _ = 1, 10 do
			local side = if r() < 0.5 then -1 else 1
			local at = V3(side * r(cw / 2 + 2, L.halfW - 2), -0.6, r(L.farZ + 8, L.nearZ - 8))
			c:block(V3(0.5, r(4, 9), 0.5), CFrame.new(at + V3(0, 2.5, 0)) * CFrame.Angles(r(-0.25, 0.25), 0, r(-0.25, 0.25)), rgb(40, 110, 84), M.Grass)
			c:accent(c:ball(0.7, at + V3(r(-1, 1), r(4, 6), r(-1, 1)), c.light, M.Neon, 0.1), 0.2)
		end
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(cw - 3, 30), floorCol, if dry then M.Sandstone else M.Cobblestone, 0.4)
	dais(c, stone, M.Slate, true)
	ends(c, stone, if dry then rgb(96, 80, 60) else rgb(50, 62, 64), M.Slate)
	motes(c)
	return { ambient = if dry then { 92, 82, 66 } else { 58, 78, 86 }, fog = if dry then { 28, 22, 14 } else { 8, 20, 26 }, density = 0.38, reverb = "StoneCorridor" }
end

-- a forest shrine: great trunks, a shrine gate, lanterns in the dark
THEMES.grove = function(c)
	local L, r = c.L, c.rand
	local bark, moss = rgb(66, 48, 36), rgb(52, 84, 50)
	floorSlab(c, rgb(46, 70, 44), M.Grass, 60)
	-- the night behind the trees
	local far = L.halfW + 26
	local skyH = L.height + 50
	c:block(V3(4, skyH, L.nearZ - L.farZ + 90), CFrame.new(-far, skyH / 2 - 4, (L.nearZ + L.farZ) / 2), rgb(8, 14, 16), M.SmoothPlastic)
	c:block(V3(4, skyH, L.nearZ - L.farZ + 90), CFrame.new(far, skyH / 2 - 4, (L.nearZ + L.farZ) / 2), rgb(8, 14, 16), M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, skyH / 2 - 4, L.farZ - 30), rgb(8, 14, 16), M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, skyH / 2 - 4, L.nearZ + 30), rgb(8, 14, 16), M.SmoothPlastic)
	c:block(V3(far * 2 + 8, 4, L.nearZ - L.farZ + 90), CFrame.new(0, skyH - 4, (L.nearZ + L.farZ) / 2), rgb(6, 10, 14), M.SmoothPlastic)
	-- great trunks round the clearing, their roots, the canopy
	local trunks = {}
	local function trunk(x: number, z: number, d: number)
		c:post(V3(x, -1, z), L.height + 30, d, bark:Lerp(BLACK, r(0, 0.25)), M.Wood)
		for _ = 1, 2 do
			local a = r(0, 6.28)
			c:block(V3(d * 0.5, d * 0.5, d * 1.5), CFrame.new(x + math.cos(a) * d * 0.7, d * 0.12, z + math.sin(a) * d * 0.7) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.Angles(math.rad(-24), 0, 0), bark, M.Wood)
		end
		table.insert(trunks, V3(x, 0, z))
	end
	for side = -1, 1, 2 do
		local z = L.nearZ - 4
		while z > L.farZ - 4 do
			trunk(side * (L.halfW + r(0, 7)), z + r(-3, 3), r(5, 9))
			z -= r(11, 15)
		end
	end
	for i = -2, 2 do
		trunk(i * L.halfW * 0.5 + r(-3, 3), L.farZ - 6 - math.abs(i) * 2 + r(-3, 3), r(6, 10))
	end
	for _ = 1, 11 do
		local d = r(20, 34)
		c:ball(V3(d, d * 0.42, d), V3(r(-L.halfW - 6, L.halfW + 6), L.height + r(4, 14), r(L.farZ - 8, L.nearZ)), moss:Lerp(BLACK, r(0.25, 0.55)), M.Grass)
	end
	-- the shrine gate behind the boss, a rope of the Gate's light across it
	local gw = math.min(L.halfW * 0.7, L.H * 0.85 + 5)
	local gh = math.min(L.height - 2, L.H * 1.2 + 4)
	local gz = L.farZ + 6
	local red = rgb(150, 44, 36)
	c:post(V3(-gw, 0, gz), gh, 2, red, M.Wood)
	c:post(V3(gw, 0, gz), gh, 2, red, M.Wood)
	c:block(V3(gw * 2 + 7, 1.6, 2.6), CFrame.new(0, gh + 0.5, gz), red:Lerp(BLACK, 0.15), M.Wood)
	c:block(V3(gw * 2 + 3, 1.2, 1.8), CFrame.new(0, gh - 3, gz), red, M.Wood)
	c:accent(c:block(V3(gw * 2, 0.3, 0.3), CFrame.new(0, gh - 4.2, gz + 0.6), c.light, M.Neon), 0)
	for i = -2, 2 do
		c:accent(c:block(V3(0.6, 1.8, 0.2), CFrame.new(i * gw * 0.4, gh - 5.3, gz + 0.6), c.light, M.Neon, 0.1), 0.15)
	end
	c:lamp(V3(0, gh * 0.6, gz + 4), { accent = true, range = 48, brightness = 1.7, order = 1 })
	-- standing stones and stone lanterns round the ring, paper lanterns between the trunks
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + 0.5
		local at = V3(math.cos(a) * L.halfW * 0.72, 0, (L.bossZ + L.partyZ) / 2 + math.sin(a) * L.halfW * 0.78)
		if i % 2 == 0 then
			c:block(V3(2.6, r(5, 8), 1.6), CFrame.new(at + V3(0, 3, 0)) * CFrame.Angles(r(-0.1, 0.1), a, r(-0.12, 0.12)), rgb(110, 114, 108), M.Slate)
		else
			c:block(V3(1.8, 2.4, 1.8), CFrame.new(at + V3(0, 1.2, 0)), rgb(120, 124, 118), M.Slate)
			local glow = c:block(V3(1.5, 1.4, 1.5), CFrame.new(at + V3(0, 3.1, 0)), rgb(255, 214, 150), M.Neon, 0.1)
			c:block(V3(2.6, 0.6, 2.6), CFrame.new(at + V3(0, 4.1, 0)), rgb(100, 104, 100), M.Slate)
			c:lamp(at + V3(0, 3.1, 0), { color = rgb(255, 206, 140), range = 24, brightness = 1.4, flicker = true, holder = glow })
		end
	end
	for i, t in trunks do
		if i % 2 == 0 and math.abs(t.X) < L.halfW + 5 then
			local at = V3(t.X * 0.82, r(9, 14), t.Z)
			local lamp = c:ball(V3(1.6, 2, 1.6), at, c.light, M.Neon, 0.1)
			c:accent(lamp, 0.1)
			c:lamp(at, { accent = true, range = 20, brightness = 1.0, holder = lamp })
		end
	end
	-- a path of flat stones from the way in
	local z = L.nearZ - 6
	while z > L.bossZ + 8 do
		c:disc(V3(r(-1.5, 1.5), 0.02, z), r(3.4, 5), 0.12, rgb(120, 124, 118), M.Slate)
		z -= 5.5
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.2, 30), rgb(46, 70, 44), M.Grass, 0.45)
	dais(c, rgb(110, 114, 108), M.Slate, true)
	c.doors = {}
	if L.kind == "halls" then
		c.doors.far = doors(c, V3(0, 0, L.farZ + 1.5), 0, 15, 18, red:Lerp(BLACK, 0.2), bark, M.Wood)
	end
	if L.kind ~= "small" then
		c.doors.near = doors(c, V3(0, 0, L.nearZ - 1.5), math.pi, 13, 15, red:Lerp(BLACK, 0.2), bark, M.Wood)
	end
	motes(c, rgb(200, 255, 150), 12)
	return { ambient = { 60, 80, 76 }, fog = { 8, 16, 14 }, density = 0.36, reverb = "Forest", outdoor = true }
end

-- an ice hall: pillars of ice, icicles, a frozen fall behind the boss
THEMES.ice = function(c)
	local L, r = c.L, c.rand
	local ice, deep, snow = rgb(170, 214, 240), rgb(60, 104, 150), rgb(232, 240, 248)
	local floor = floorSlab(c, rgb(150, 196, 226), M.Ice)
	floor.Reflectance = 0.18
	shell(c, rgb(26, 44, 66), M.Glacier)
	-- walls of block ice
	local step = 11
	for side = -1, 1, 2 do
		local z = L.nearZ - 2
		while z > L.farZ + 3 do
			local h = L.height * r(0.55, 0.95)
			c:block(V3(r(6, 10), h, step + r(0, 3)), CFrame.new(side * (L.halfW + r(0, 3)), h / 2 - 1, z - step / 2) * CFrame.Angles(r(-0.06, 0.06), r(-0.25, 0.25), side * r(0, 0.14)), deep:Lerp(ice, r(0.1, 0.6)), M.Glacier)
			z -= step
		end
	end
	local n = math.floor(L.halfW * 2 / 11)
	for i = 0, n do
		local h = L.height * r(0.7, 1)
		c:block(V3(13, h, r(6, 9)), CFrame.new(-L.halfW + i * (L.halfW * 2 / n), h / 2 - 1, L.farZ - 1) * CFrame.Angles(r(0, 0.1), r(-0.2, 0.2), r(-0.06, 0.06)), deep:Lerp(ice, r(0, 0.4)), M.Glacier)
	end
	-- the frozen fall: sheets of ice lit from behind in the Gate's colour
	local fw = math.max(16, L.H * 1.1)
	for i = -2, 2 do
		local h = L.height * r(0.75, 0.98)
		c:block(V3(fw / 5 + 0.6, h, r(1.6, 3)), CFrame.new(i * fw / 5, h / 2, L.farZ + 4 + math.abs(i) * 0.8), ice, M.Ice, 0.35)
	end
	c:accent(c:block(V3(fw, L.height * 0.8, 0.5), CFrame.new(0, L.height * 0.42, L.farZ + 2.2), c.light, M.Neon, 0.2), 0.4)
	c:lamp(V3(0, L.height * 0.45, L.farZ + 8), { accent = true, range = 52, brightness = 1.9, order = 1 })
	-- pillars of clear ice with the Gate's light in their hearts
	colonnade(c, L.halfW * 0.6, 15, function(x, z, _side)
		local h = L.height
		c:block(V3(4, h, 4), CFrame.new(x, h / 2, z) * CFrame.Angles(0, r(0, 1.5), 0), ice, M.Ice, 0.4)
		c:accent(c:block(V3(0.9, h * 0.6, 0.9), CFrame.new(x, h * 0.4, z), c.light, M.Neon, 0.1), 0.2)
		c:lamp(V3(x, h * 0.35, z), { accent = true, range = 22, brightness = 1.1 })
		c:ball(V3(8, 2.4, 8), V3(x, 0.2, z), snow, M.Snow)
	end)
	-- icicles, drifts, shards
	for _ = 1, 18 do
		local x, z = r(-L.halfW + 3, L.halfW - 3), r(L.farZ + 3, L.nearZ - 10)
		if math.abs(x) < 8 and z > L.bossZ - 4 then
			x = (if x < 0 then -1 else 1) * r(9, L.halfW - 3)
		end
		local len = r(3, 10)
		c:block(V3(len * 0.16, len, len * 0.16), CFrame.new(x, L.height - len / 2, z) * CFrame.Angles(r(-0.05, 0.05), r(0, 3), r(-0.05, 0.05)), ice, M.Ice, 0.25)
	end
	for _ = 1, 8 do
		local side = if r() < 0.5 then -1 else 1
		c:ball(V3(r(8, 14), r(2, 4), r(8, 14)), V3(side * r(L.halfW * 0.55, L.halfW - 2), 0.2, r(L.farZ + 4, L.nearZ - 6)), snow, M.Snow)
	end
	for _ = 1, 7 do
		local side = if r() < 0.5 then -1 else 1
		local at = V3(side * r(L.halfW * 0.4, L.halfW - 3), 0, r(L.farZ + 6, L.nearZ - 8))
		local h = r(3, 7)
		c:block(V3(h * 0.3, h, h * 0.3), CFrame.new(at + V3(0, h * 0.4, 0)) * CFrame.Angles(r(-0.5, 0.5), r(0, 3), r(-0.5, 0.5)), ice, M.Ice, 0.2)
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.3, 32), rgb(150, 196, 226), M.Ice, 0.25)
	dais(c, rgb(200, 226, 244), M.Glacier, true)
	ends(c, deep, ice:Lerp(deep, 0.5), M.Glacier)
	motes(c, WHITE, 14)
	return { ambient = { 84, 104, 132 }, fog = { 30, 50, 74 }, density = 0.34, reverb = "Cave" }
end

-- a deep forge: rune pillars, channels of molten metal, a furnace mouth
THEMES.forge = function(c)
	local L, r = c.L, c.rand
	local stone, iron, molten = rgb(74, 66, 64), rgb(44, 42, 46), rgb(255, 120, 40)
	floorSlab(c, rgb(58, 52, 52), M.Basalt)
	shell(c, rgb(22, 18, 18), M.Basalt)
	for side = -1, 1, 2 do
		c:block(V3(3, L.height, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 2), L.height / 2, (L.nearZ + L.farZ) / 2), stone:Lerp(BLACK, 0.3), M.Brick)
		-- a channel of molten metal along each wall
		local ch = c:block(V3(3, 0.3, L.nearZ - L.farZ - 4), CFrame.new(side * (L.halfW - 3), 0.06, (L.nearZ + L.farZ) / 2), molten, M.Neon)
		c:block(V3(0.8, 0.9, L.nearZ - L.farZ - 4), CFrame.new(side * (L.halfW - 5), 0.3, (L.nearZ + L.farZ) / 2), iron, M.Metal)
		local _ = ch
	end
	c:block(V3(L.halfW * 2 + 8, L.height, 3), CFrame.new(0, L.height / 2, L.farZ - 2), stone:Lerp(BLACK, 0.35), M.Brick)
	c:block(V3(L.halfW * 2 + 8, 3, L.nearZ - L.farZ + 8), CFrame.new(0, L.height + 1.5, (L.nearZ + L.farZ) / 2), rgb(34, 30, 30), M.Basalt)
	alongWalls(c, 3, 16, function(x, z, _side)
		c:lamp(V3(x, 2.5, z), { color = molten, range = 26, brightness = 1.3, flicker = true })
	end)
	-- heavy pillars banded in iron, a rune of the Gate's light on each
	colonnade(c, L.halfW * 0.6, 15, function(x, z, side)
		c:block(V3(6, 2.4, 6), CFrame.new(x, 1.2, z), stone, M.Basalt)
		c:block(V3(4.6, L.height - 4.4, 4.6), CFrame.new(x, L.height / 2, z), stone:Lerp(BLACK, 0.1), M.Basalt)
		c:block(V3(6.4, 2, 6.4), CFrame.new(x, L.height - 1, z), stone, M.Basalt)
		c:block(V3(5, 0.8, 5), CFrame.new(x, L.height * 0.5, z), iron, M.Metal)
		c:accent(c:block(V3(0.3, 4.4, 1.6), CFrame.new(x - side * 2.4, L.height * 0.3, z), c.light, M.Neon), 0.1)
		c:accent(c:block(V3(0.3, 1.4, 1.4), CFrame.new(x - side * 2.4, L.height * 0.3 + 3.6, z) * CFrame.Angles(math.rad(45), 0, 0), c.light, M.Neon), 0.1)
		c:lamp(V3(x - side * 4, L.height * 0.3, z), { accent = true, range = 20, brightness = 1.0 })
	end)
	-- the furnace mouth behind the boss
	local fw = math.max(14, L.H * 0.9)
	local fh = math.max(12, L.H * 0.9)
	c:block(V3(4, fh + 4, 5), CFrame.new(-fw / 2 - 2, (fh + 4) / 2, L.farZ + 2), iron, M.Metal)
	c:block(V3(4, fh + 4, 5), CFrame.new(fw / 2 + 2, (fh + 4) / 2, L.farZ + 2), iron, M.Metal)
	c:block(V3(fw + 8, 4, 5), CFrame.new(0, fh + 4, L.farZ + 2), iron, M.Metal)
	c:block(V3(fw, fh, 0.6), CFrame.new(0, fh / 2 + 1, L.farZ + 0.6), molten:Lerp(WHITE, 0.25), M.Neon)
	for i = 1, 5 do
		c:block(V3(0.7, fh, 0.7), CFrame.new(-fw / 2 + i * fw / 6, fh / 2 + 1, L.farZ + 2.6), rgb(20, 18, 18), M.Metal)
	end
	c:lamp(V3(0, fh * 0.5, L.farZ + 8), { color = molten, range = 56, brightness = 2.0, flicker = true, order = 1 })
	c:accent(c:block(V3(3, 3, 0.6), CFrame.new(0, fh + 4, L.farZ + 4.7) * CFrame.Angles(0, 0, math.rad(45)), c.light, M.Neon), 0)
	if L.kind ~= "small" then
		-- the great anvil, the crucible on its chains
		local ax = L.halfW * 0.4
		c:block(V3(4, 2.4, 3), CFrame.new(ax, 1.2, L.bossZ - 5), iron, M.Metal)
		c:block(V3(7, 1.8, 3.4), CFrame.new(ax, 3.3, L.bossZ - 5), iron:Lerp(WHITE, 0.08), M.Metal)
		c:block(V3(2.4, 1.2, 1.2), CFrame.new(ax + 4.4, 3.3, L.bossZ - 5), iron, M.Metal)
		local cx = -L.halfW * 0.4
		for _, d in { V3(-1.6, 0, 0), V3(1.6, 0, 0) } do
			c:block(V3(0.3, L.height - 9, 0.3), CFrame.new(cx + d.X, (L.height + 9) / 2, L.bossZ - 5), rgb(26, 26, 28), M.Metal)
		end
		c:cyl(4.4, 5.4, CFrame.new(cx, 7, L.bossZ - 5) * CFrame.Angles(0, 0, math.rad(90)), iron, M.Metal)
		c:disc(V3(cx, 9.1, L.bossZ - 5), 4.6, 0.2, molten, M.Neon)
		c:lamp(V3(cx, 10.5, L.bossZ - 5), { color = molten, range = 24, brightness = 1.3, flicker = true })
	end
	for _ = 1, 9 do
		local x, z = r(-L.halfW + 6, L.halfW - 6), r(L.farZ + 8, L.nearZ - 12)
		if math.abs(x) < 9 then
			x = (if x < 0 then -1 else 1) * r(10, L.halfW - 6)
		end
		c:block(V3(0.3, r(6, 14), 0.3), CFrame.new(x, L.height - r(3, 7), z), rgb(26, 26, 28), M.Metal)
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.0, 30), rgb(58, 52, 52), M.Basalt, 0.2)
	dais(c, stone, M.Basalt)
	ends(c, iron, rgb(60, 50, 46), M.Metal)
	motes(c, rgb(255, 170, 80), 14)
	return { ambient = { 88, 62, 54 }, fog = { 30, 12, 6 }, density = 0.36, reverb = "Hangar" }
end

-- the heart of a hive: walls of amber cells, ribs of resin
THEMES.hive = function(c)
	local L, r = c.L, c.rand
	local resin, amber, pale = rgb(74, 50, 26), rgb(230, 160, 50), rgb(236, 220, 170)
	floorSlab(c, rgb(84, 60, 34), M.Sand)
	shell(c, rgb(26, 16, 8), M.Slate)
	-- the cells: rows of them up both walls and across the far end, a few alive with the Gate's light
	local function cells(fn: (number, number) -> (Vector3, number))
		local k = 0
		for row = 0, 2 do
			local u = (row % 2) * 0.5
			while u < 1 do
				k += 1
				local at, yaw = fn(u, row)
				local d = r(5.4, 6.6)
				local lit = k % 5 == 0
				local cell = c:cyl(2.4, d, CFrame.new(at) * CFrame.Angles(0, yaw, 0), if lit then c.light else amber:Lerp(resin, r(0.35, 0.75)), if lit then M.Neon else M.SmoothPlastic)
				if lit then
					c:accent(cell, 0.3)
					c:lamp(at, { accent = true, range = 22, brightness = 1.1, holder = cell })
				end
				u += 6.4 / math.max(1, c._span)
			end
		end
	end
	local len = L.nearZ - L.farZ - 6
	for side = -1, 1, 2 do
		c._span = len
		cells(function(u, row)
			return V3(side * (L.halfW + 1.2), 4 + row * 5.6, L.nearZ - 3 - u * len), 0
		end)
		c:block(V3(4, L.height, len + 12), CFrame.new(side * (L.halfW + 3.6), L.height / 2, (L.nearZ + L.farZ) / 2), resin, M.Slate)
	end
	c._span = L.halfW * 2
	cells(function(u, row)
		return V3(-L.halfW + u * L.halfW * 2, 4 + row * 5.6, L.farZ - 1.2), math.rad(90)
	end)
	c:block(V3(L.halfW * 2 + 10, L.height, 4), CFrame.new(0, L.height / 2, L.farZ - 3.6), resin, M.Slate)
	c:block(V3(L.halfW * 2 + 10, 4, len + 14), CFrame.new(0, L.height + 2, (L.nearZ + L.farZ) / 2), resin:Lerp(BLACK, 0.3), M.Slate)
	-- ribs of resin arching over the hall
	local z = L.nearZ - 12
	while z > L.farZ + 6 do
		local segs = 7
		for i = 0, segs - 1 do
			local a0 = math.pi * i / segs
			local a1 = math.pi * (i + 1) / segs
			local p0 = V3(math.cos(a0) * (L.halfW + 1), math.sin(a0) * (L.height + 1), z)
			local p1 = V3(math.cos(a1) * (L.halfW + 1), math.sin(a1) * (L.height + 1), z)
			c:block(V3(2.2, 2.6, (p1 - p0).Magnitude + 0.6), CFrame.lookAt((p0 + p1) / 2, p1), resin:Lerp(amber, 0.18), M.Slate)
		end
		z -= 17
	end
	-- drips of resin, clutches of eggs
	for _ = 1, 10 do
		local x, zz = r(-L.halfW + 4, L.halfW - 4), r(L.farZ + 4, L.nearZ - 10)
		if math.abs(x) < 9 and zz > L.bossZ - 4 then
			x = (if x < 0 then -1 else 1) * r(10, L.halfW - 4)
		end
		local len2 = r(4, 11)
		c:block(V3(len2 * 0.2, len2, len2 * 0.2), CFrame.new(x, L.height - len2 / 2, zz), amber:Lerp(resin, 0.4), M.SmoothPlastic, 0.15)
		c:ball(len2 * 0.32, V3(x, L.height - len2, zz), amber, M.SmoothPlastic, 0.1)
	end
	for _ = 1, 7 do
		local side = if r() < 0.5 then -1 else 1
		local at = V3(side * r(L.halfW * 0.45, L.halfW - 4), 0, r(L.farZ + 6, L.nearZ - 8))
		for k = 1, 3 do
			local d = r(1.8, 2.8)
			c:ball(V3(d, d * 1.35, d), at + V3(math.cos(k * 2.1) * 1.6, d * 0.6, math.sin(k * 2.1) * 1.6), pale, M.SmoothPlastic)
		end
	end
	c:lamp(V3(0, L.height * 0.5, L.farZ + 8), { accent = true, range = 50, brightness = 1.7, order = 1 })
	alongWalls(c, 5, 17, function(x, zz, _side)
		c:lamp(V3(x, 6, zz), { color = amber, range = 24, brightness = 1.0 })
	end)
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.3, 32), rgb(84, 60, 34), M.Sand, 0.35)
	dais(c, rgb(150, 110, 54), M.Sand, true)
	ends(c, resin, rgb(110, 76, 34), M.Slate)
	motes(c, amber, 12)
	return { ambient = { 92, 70, 44 }, fog = { 30, 18, 6 }, density = 0.4, reverb = "Cave" }
end

-- a tower's throne room: a long hall of tall pillars, a stair, a throne, banners
-- (variant "obsidian": a dark elf court; "infernal": black iron and fire)
THEMES.throne = function(c)
	local L, r = c.L, c.rand
	local stone, trim, cloth, floorCol = rgb(104, 104, 116), rgb(170, 160, 130), rgb(60, 30, 80), rgb(46, 46, 58)
	if c.variant == "obsidian" then
		stone, trim, cloth, floorCol = rgb(52, 44, 66), rgb(150, 130, 190), rgb(70, 26, 96), rgb(26, 22, 36)
	elseif c.variant == "infernal" then
		stone, trim, cloth, floorCol = rgb(48, 40, 42), rgb(190, 110, 60), rgb(120, 22, 18), rgb(30, 24, 26)
	end
	local floor = floorSlab(c, floorCol, M.Marble)
	floor.Reflectance = 0.12
	shell(c, stone:Lerp(BLACK, 0.7), M.Slate)
	for side = -1, 1, 2 do
		c:block(V3(3, L.height, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 2), L.height / 2, (L.nearZ + L.farZ) / 2), stone:Lerp(BLACK, 0.4), M.Marble)
	end
	c:block(V3(L.halfW * 2 + 8, L.height, 3), CFrame.new(0, L.height / 2, L.farZ - 2), stone:Lerp(BLACK, 0.45), M.Marble)
	c:block(V3(L.halfW * 2 + 8, 3, L.nearZ - L.farZ + 8), CFrame.new(0, L.height + 1.5, (L.nearZ + L.farZ) / 2), stone:Lerp(BLACK, 0.6), M.Slate)
	-- the runner down the hall, in the Gate's colour
	c:accent(c:block(V3(7, 0.1, L.nearZ - L.bossZ - 2), CFrame.new(0, 0.05, (L.nearZ + L.bossZ) / 2), c.light, M.Neon), 0.72)
	for side = -1, 1, 2 do
		c:block(V3(0.6, 0.14, L.nearZ - L.bossZ - 2), CFrame.new(side * 3.8, 0.07, (L.nearZ + L.bossZ) / 2), trim, M.Metal)
	end
	-- tall slender pillars; tall windows of the Gate's light between them
	colonnade(c, L.halfW * 0.62, 14, function(x, z, side)
		c:block(V3(4.4, 2, 4.4), CFrame.new(x, 1, z), stone, M.Marble)
		c:post(V3(x, 2, z), L.height - 4.5, 2.6, stone:Lerp(WHITE, 0.06), M.Marble)
		c:block(V3(4.8, 2.5, 4.8), CFrame.new(x, L.height - 1.25, z), stone, M.Marble)
		c:block(V3(3.2, 0.5, 3.2), CFrame.new(x, 2.3, z), trim, M.Metal)
		local wx = side * (L.halfW + 0.4)
		c:accent(c:block(V3(0.4, L.height * 0.56, 2.6), CFrame.new(wx, L.height * 0.5, z - 7), c.light, M.Neon), 0.2)
		c:lamp(V3(wx - side * 3, L.height * 0.45, z - 7), { accent = true, range = 26, brightness = 1.1 })
		if c.variant == "infernal" then
			c:brazier(V3(x - side * 3.4, 0, z), 3, false)
		else
			c:banner(V3(x - side * 1.5, L.height * 0.78, z), 3.6, L.height * 0.36, cloth)
		end
	end)
	-- the stair and the throne
	if L.kind == "boss" then
		local tz = L.farZ + 7
		local th = math.min(L.height - 3, L.H * 1.05 + 6)
		local tw = math.max(12, L.H * 0.7)
		c:block(V3(tw + 10, 2, 9), CFrame.new(0, L.daisY + 1, tz), stone, M.Marble)
		c:block(V3(tw, th, 3), CFrame.new(0, L.daisY + th / 2, tz - 3), stone:Lerp(BLACK, 0.2), M.Marble)
		c:block(V3(tw * 0.5, th * 0.34, 3.2), CFrame.new(0, L.daisY + th + th * 0.1, tz - 3) * CFrame.Angles(0, 0, math.rad(45)), stone:Lerp(BLACK, 0.2), M.Marble)
		for side = -1, 1, 2 do
			c:block(V3(3, th * 0.62, 5), CFrame.new(side * (tw / 2 + 1.5), L.daisY + th * 0.31, tz - 1.6), stone, M.Marble)
			c:block(V3(1.8, th * 0.4, 1.8), CFrame.new(side * (tw / 2 + 1.5), L.daisY + th * 0.8, tz - 2.6) * CFrame.Angles(0, math.rad(45), 0), trim, M.Metal)
		end
		c:accent(c:block(V3(tw * 0.34, tw * 0.34, 0.5), CFrame.new(0, L.daisY + th * 0.72, tz - 1.3) * CFrame.Angles(0, 0, math.rad(45)), c.light, M.Neon), 0)
		c:lamp(V3(0, L.daisY + th * 0.7, tz + 5), { accent = true, range = 56, brightness = 2.0, order = 1 })
	else
		c:lamp(V3(0, L.height * 0.5, L.farZ + 8), { accent = true, range = 50, brightness = 1.7, order = 1 })
	end
	-- chandeliers
	local z = L.nearZ - 16
	while z > L.bossZ + 6 do
		c:block(V3(0.3, 6, 0.3), CFrame.new(0, L.height - 3, z), rgb(30, 28, 30), M.Metal)
		c:disc(V3(0, L.height - 6.6, z), 8, 0.5, rgb(40, 36, 38), M.Metal)
		for k = 1, 4 do
			local a = k * math.pi / 2
			c:flame(V3(math.cos(a) * 3.4, L.height - 6, z + math.sin(a) * 3.4), 0.8, rgb(255, 200, 130), 30, false)
		end
		z -= 30
	end
	if c.variant == "obsidian" then
		-- silk between the pillars
		for _ = 1, 8 do
			local a, b = V3(r(-L.halfW, L.halfW), L.height, r(L.farZ, L.bossZ + 10)), V3(r(-L.halfW, L.halfW), r(L.height * 0.4, L.height * 0.8), r(L.farZ, L.bossZ + 10))
			c:block(V3(0.14, 0.14, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(220, 220, 234), M.SmoothPlastic, 0.4)
		end
	elseif c.variant ~= "infernal" and L.kind == "boss" then
		-- the court's seats, in rows down both sides
		for side = -1, 1, 2 do
			for k = 0, 3 do
				c:block(V3(3, 4.6, 7), CFrame.new(side * (L.halfW * 0.84), 2.3, L.bossZ + 2 + k * 9), stone:Lerp(BLACK, 0.3), M.Marble)
			end
		end
	end
	dais(c, stone, M.Marble)
	ends(c, stone, rgb(60, 50, 46), M.Metal)
	motes(c)
	return { ambient = if c.variant == "infernal" then { 84, 60, 58 } else { 70, 66, 90 }, fog = if c.variant == "infernal" then { 26, 10, 8 } else { 14, 12, 24 }, density = 0.34, reverb = "Hallway" }
end

-- a snowfield under a strange sky: dead pines, standing ice (variant "glacier": cliffs of it)
THEMES.snowfield = function(c)
	local L, r = c.L, c.rand
	local snow, ice, bark = rgb(226, 234, 244), rgb(150, 200, 236), rgb(52, 44, 44)
	floorSlab(c, snow, M.Snow, 120)
	-- the sky: night, far off, with ribbons of the Gate's light across it
	local far = L.halfW + 70
	local skyH = 150
	local sky = rgb(10, 14, 30)
	local midZ = (L.nearZ + L.farZ) / 2
	c:block(V3(4, skyH, 300), CFrame.new(-far, skyH / 2 - 10, midZ), sky, M.SmoothPlastic)
	c:block(V3(4, skyH, 300), CFrame.new(far, skyH / 2 - 10, midZ), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, skyH / 2 - 10, L.farZ - 110), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, skyH / 2 - 10, L.nearZ + 60), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, 4, 300), CFrame.new(0, skyH - 12, midZ), sky, M.SmoothPlastic)
	for i = 1, 6 do
		local y = r(50, 110)
		local band = c:accent(c:block(V3(r(110, 190), r(1.6, 4), 0.4), CFrame.new(r(-50, 50), y, L.farZ - 100 + i) * CFrame.Angles(0, 0, r(-0.2, 0.2)), c.light, M.Neon, 0.72), 0.1)
		c.accents[#c.accents].pale = 0.45
		band.Color = c.light:Lerp(WHITE, 0.45)
	end
	c:lamp(V3(0, 26, L.farZ + 6), { accent = true, range = 60, brightness = 1.6, order = 1 })
	-- mountains along the far sky
	for i = -3, 3 do
		local h = r(40, 86)
		local w = r(46, 80)
		local x = i * 44 + r(-10, 10)
		local z = L.farZ - 70 - r(0, 24)
		local col = rgb(34, 44, 70):Lerp(snow, r(0.05, 0.2))
		c:wedge(V3(30, h, w / 2), CFrame.new(x - w / 4, h / 2 - 4, z) * CFrame.Angles(0, math.rad(-90), 0), col, M.Slate)
		c:wedge(V3(30, h, w / 2), CFrame.new(x + w / 4, h / 2 - 4, z) * CFrame.Angles(0, math.rad(90), 0), col, M.Slate)
	end
	-- dead pines round the field
	local function pine(x: number, z: number)
		local h = r(18, 30)
		c:post(V3(x, -1, z), h, r(1.4, 2.2), bark, M.Wood)
		for k = 1, 3 do
			local y = h * (0.4 + k * 0.17)
			local len = (4 - k) * r(2.6, 3.6)
			c:block(V3(len * 2, 0.5, 0.5), CFrame.new(x, y, z) * CFrame.Angles(0, k * 1.1, 0) * CFrame.Angles(0, 0, 0.12), bark, M.Wood)
			c:block(V3(len * 1.6, 0.5, 0.5), CFrame.new(x, y + 1, z) * CFrame.Angles(0, k * 1.1 + 1.57, 0) * CFrame.Angles(0, 0, -0.12), bark, M.Wood)
		end
		c:ball(V3(7, 1.8, 7), V3(x, 0.1, z), snow, M.Snow)
	end
	for side = -1, 1, 2 do
		local z = L.nearZ - 2
		while z > L.farZ - 14 do
			pine(side * (L.halfW + r(0, 12)), z + r(-4, 4))
			z -= r(13, 19)
		end
	end
	-- standing ice (a glacier: whole cliffs of it), lit from inside
	local n = if c.variant == "glacier" then 9 else 6
	for i = 1, n do
		local a = i / n * math.pi * 1.2 + math.pi * 0.9
		local at = V3(math.cos(a) * L.halfW * r(0.8, 1.05), 0, L.bossZ - 4 + math.sin(a) * (L.bossZ - L.farZ) * 0.9)
		local h = if c.variant == "glacier" then r(16, L.H * 1.3 + 10) else r(8, 16)
		local w = if c.variant == "glacier" then r(8, 14) else r(3, 5)
		c:block(V3(w, h, w * r(0.7, 1.1)), CFrame.new(at + V3(0, h / 2 - 1, 0)) * CFrame.Angles(r(-0.12, 0.12), r(0, 3), r(-0.12, 0.12)), ice, M.Ice, 0.12)
		if i % 3 == 0 then
			c:accent(c:block(V3(0.5, h * 0.5, 0.5), CFrame.new(at + V3(0, h * 0.4, w * 0.56)) * CFrame.Angles(0, 0, r(-0.2, 0.2)), c.light, M.Neon, 0.1), 0.1)
		end
		if i % 2 == 0 then
			c:lamp(at + V3(0, h * 0.4, 0), { accent = true, range = 28, brightness = 1.2 })
		end
	end
	-- drifts, and the camp's fires down by the way in
	for _ = 1, 10 do
		local side = if r() < 0.5 then -1 else 1
		c:ball(V3(r(10, 18), r(2, 4.4), r(10, 18)), V3(side * r(L.halfW * 0.6, L.halfW + 4), 0, r(L.farZ, L.nearZ)), snow, M.Snow)
	end
	alongWalls(c, 2, 18, function(x, z, _side)
		c:brazier(V3(x, 0, z), 2.2, false)
	end)
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.3, 34), snow, M.Snow, 0.3)
	dais(c, rgb(200, 220, 240), M.Glacier, true)
	c.doors = {}
	if L.kind == "halls" then
		c.doors.far = doors(c, V3(0, 0, L.farZ + 1.5), 0, 15, 18, rgb(70, 90, 120), ice:Lerp(BLACK, 0.3), M.Glacier)
	end
	if not c.lite then
		-- snow falling
		local holder = Instance.new("Part")
		holder.Name = "Snowfall"
		holder.Size = V3(L.halfW * 2.4, 1, L.nearZ - L.farZ)
		c:add(holder, CFrame.new(0, 34, midZ), BLACK, M.SmoothPlastic, 1)
		c.count -= 1
		c.points += 1
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(WHITE)
		pe.LightEmission = 0.6
		pe.Rate = 60
		pe.Lifetime = NumberRange.new(6, 8)
		pe.Speed = NumberRange.new(5, 8)
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.SpreadAngle = Vector2.new(12, 12)
		pe.Size = NumberSequence.new(0.28)
		pe.Transparency = NumberSequence.new(0.2)
		pe.Parent = holder
	end
	return { ambient = { 84, 96, 130 }, fog = { 16, 22, 44 }, density = 0.3, reverb = "Plain", outdoor = true }
end

-- a ledge above the clouds: rock spires, a nest of branches
THEMES.ridge = function(c)
	local L, r = c.L, c.rand
	local rock, cloud = rgb(88, 76, 72), rgb(196, 170, 176)
	-- the ledge
	c:block(V3(L.halfW * 2 + 6, 6, L.nearZ - L.farZ + 4), CFrame.new(0, -3, (L.nearZ + L.farZ) / 2), rock, M.Slate)
	for _ = 1, 12 do
		local side = if r() < 0.5 then -1 else 1
		c:boulder(V3(side * (L.halfW + r(-1, 4)), r(-3, 1), r(L.farZ, L.nearZ)), V3(r(6, 12), r(5, 9), r(6, 12)), rock, M.Slate)
	end
	-- the sky all round it, and the cloud below
	local far = L.halfW + 110
	local sky = rgb(34, 16, 26)
	local midZ = (L.nearZ + L.farZ) / 2
	local skyH = 220
	c:block(V3(4, skyH, 360), CFrame.new(-far, 20, midZ), sky, M.SmoothPlastic)
	c:block(V3(4, skyH, 360), CFrame.new(far, 20, midZ), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, 20, L.farZ - 130), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, skyH, 4), CFrame.new(0, 20, L.nearZ + 80), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, 4, 360), CFrame.new(0, 126, midZ), sky, M.SmoothPlastic)
	c:block(V3(far * 2 + 8, 4, 360), CFrame.new(0, -60, midZ), sky:Lerp(cloud, 0.2), M.SmoothPlastic)
	for _ = 1, 16 do
		local d = r(46, 90)
		local a = r(0, 6.28)
		local dist = r(L.halfW + 30, far - 20)
		c:ball(V3(d, d * 0.3, d * 0.8), V3(math.cos(a) * dist, r(-34, -8), midZ + math.sin(a) * dist), cloud:Lerp(sky, r(0.2, 0.6)), M.SmoothPlastic, 0.15)
	end
	-- the low sun of the Gate behind the boss
	local sun = c:ball(46, V3(0, 34, L.farZ - 120), c.light, M.Neon, 0.1)
	c:accent(sun, 0.1)
	c:lamp(V3(0, 22, L.farZ + 4), { accent = true, range = 60, brightness = 1.9, order = 1 })
	-- spires of rock
	for i = 1, 9 do
		local side = if i % 2 == 0 then -1 else 1
		local at = V3(side * (L.halfW - r(0, 5)), 0, L.nearZ - 6 - i * ((L.nearZ - L.farZ) / 9))
		local h = r(16, 40)
		c:block(V3(r(4, 7), h, r(4, 7)), CFrame.new(at + V3(0, h / 2 - 2, 0)) * CFrame.Angles(r(-0.1, 0.1), r(0, 3), side * r(-0.2, 0.05)), rock:Lerp(BLACK, r(0, 0.25)), M.Slate)
		c:block(V3(r(2, 3.4), h * 0.5, r(2, 3.4)), CFrame.new(at + V3(0, h * 1.05, 0)) * CFrame.Angles(r(-0.1, 0.1), r(0, 3), side * r(-0.25, 0.05)), rock, M.Slate)
		if i % 3 == 0 then
			c:crystals(at + V3(-side * 4, 0, 0), r(2.4, 4), 3)
		end
	end
	-- the nest: a ring of branches, eggs in it
	local nz = L.farZ + 12
	for i = 1, 14 do
		local a = i / 14 * math.pi * 2
		local rr = math.max(10, L.H * 0.6)
		c:block(V3(1, 1, r(8, 12)), CFrame.new(math.cos(a) * rr, r(0.6, 2.4), nz + math.sin(a) * rr) * CFrame.Angles(r(-0.25, 0.25), -a + r(-0.5, 0.5), 0), rgb(84, 62, 44):Lerp(BLACK, r(0, 0.25)), M.Wood)
	end
	for k = 1, 3 do
		c:ball(V3(3.4, 4.6, 3.4), V3(math.cos(k * 2.1) * 3, 2, nz + math.sin(k * 2.1) * 3), rgb(226, 214, 190), M.SmoothPlastic)
	end
	alongWalls(c, 3, 19, function(x, z, _side)
		c:brazier(V3(x, 0, z), 2.4, true)
	end)
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 1.3, 34), rock, M.Slate, 0.3)
	c.doors = {}
	if L.kind == "halls" then
		c.doors.far = doors(c, V3(0, 0, L.farZ + 1.5), 0, 15, 18, rock:Lerp(BLACK, 0.2), rgb(70, 54, 44), M.Slate)
	end
	if not c.lite then
		local holder = Instance.new("Part")
		holder.Name = "Wind"
		holder.Size = V3(2, 30, L.nearZ - L.farZ)
		c:add(holder, CFrame.new(-L.halfW - 10, 12, midZ), BLACK, M.SmoothPlastic, 1)
		c.count -= 1
		c.points += 1
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(cloud)
		pe.LightEmission = 0.5
		pe.Rate = 16
		pe.Lifetime = NumberRange.new(2, 3)
		pe.Speed = NumberRange.new(34, 50)
		pe.EmissionDirection = Enum.NormalId.Right
		pe.SpreadAngle = Vector2.new(4, 4)
		pe.Size = NumberSequence.new(0.3)
		pe.Squash = NumberSequence.new(4)
		pe.Orientation = Enum.ParticleOrientation.VelocityParallel
		pe.Transparency = NumberSequence.new(0.5)
		pe.Parent = holder
	end
	return { ambient = { 104, 80, 88 }, fog = { 40, 20, 28 }, density = 0.28, reverb = "Mountains", outdoor = true }
end

-- a volcanic lair: basalt columns round a lake of fire, a hoard, embers
THEMES.lair = function(c)
	local L, r = c.L, c.rand
	local basalt, lava, gold = rgb(46, 42, 46), rgb(255, 96, 30), rgb(232, 186, 70)
	-- the lake, its crust, the island everyone stands on
	c:block(V3(L.halfW * 2 + 16, 2, L.nearZ - L.farZ + 16), CFrame.new(0, -2.2, (L.nearZ + L.farZ) / 2), lava, M.Neon)
	c:block(V3(math.max(30, L.H * 1.9), 2.4, L.nearZ - L.farZ + 4), CFrame.new(0, -1.2, (L.nearZ + L.farZ) / 2), rgb(58, 52, 54), M.Basalt)
	for _ = 1, 9 do
		local side = if r() < 0.5 then -1 else 1
		c:block(V3(r(6, 14), 0.6, r(6, 14)), CFrame.new(side * r(L.halfW * 0.6, L.halfW), -1.1, r(L.farZ, L.nearZ)) * CFrame.Angles(0, r(0, 3), 0), rgb(40, 30, 30), M.CrackedLava)
	end
	shell(c, rgb(20, 14, 14), M.Basalt)
	-- basalt columns in steps round the walls
	local function columns(x0: number, z0: number, dx: number, dz: number, n: number)
		for i = 0, n - 1 do
			local h = L.height * r(0.3, 1.0)
			local w = r(4.6, 6.4)
			c:block(V3(w, h, w), CFrame.new(x0 + dx * i + r(-1, 1), h / 2 - 2, z0 + dz * i + r(-1, 1)) * CFrame.Angles(0, r(0, 0.5), 0), basalt:Lerp(BLACK, r(0, 0.3)), M.Basalt)
		end
	end
	local nSide = math.floor((L.nearZ - L.farZ) / 6.5)
	columns(-L.halfW - 1, L.nearZ - 3, 0, -6.5, nSide)
	columns(L.halfW + 1, L.nearZ - 3, 0, -6.5, nSide)
	columns(-L.halfW, L.farZ - 1, 6.4, 0, math.floor(L.halfW * 2 / 6.4) + 1)
	-- veins of fire up the far wall, the glow of the lake
	for i = -2, 2 do
		c:block(V3(r(0.8, 1.6), L.height * r(0.4, 0.8), 0.5), CFrame.new(i * L.halfW * 0.34 + r(-3, 3), L.height * 0.4, L.farZ + 2.6) * CFrame.Angles(0, 0, r(-0.3, 0.3)), lava, M.Neon)
	end
	alongWalls(c, -1, 16, function(x, z, _side)
		c:lamp(V3(x * 0.86, 2, z), { color = lava, range = 30, brightness = 1.4, flicker = true })
	end)
	c:lamp(V3(0, L.height * 0.45, L.farZ + 8), { accent = true, range = 56, brightness = 1.8, order = 1 })
	stalactites(c, 10, basalt, M.Basalt, 13)
	-- the hoard behind the boss: heaps of gold, stones of the Gate's light in them
	if L.kind ~= "small" then
		for i = 1, 7 do
			local a = i / 7 * math.pi + math.pi
			local rr = math.max(12, L.H * 0.75)
			local at = V3(math.cos(a) * rr * r(0.7, 1.1), 0, L.bossZ - 5 + math.sin(a) * rr * 0.7)
			local d = r(6, 11)
			c:ball(V3(d, d * 0.5, d), at, gold:Lerp(rgb(150, 110, 30), r(0, 0.4)), M.Foil)
			if i % 2 == 0 then
				c:accent(c:ball(1.3, at + V3(r(-1, 1), d * 0.26, r(-1, 1)), c.light, M.Neon), 0)
			end
		end
	end
	ring(c, V3(0, 0, (L.bossZ + L.partyZ) / 2), math.min(L.halfW * 0.9, 30), rgb(58, 52, 54), M.Basalt, 0.2)
	dais(c, rgb(70, 62, 62), M.Basalt, true)
	ends(c, basalt, rgb(66, 44, 34), M.Basalt)
	motes(c, rgb(255, 150, 60), 22)
	return { ambient = { 100, 62, 50 }, fog = { 40, 12, 4 }, density = 0.36, reverb = "Cave" }
end

-- THE STREET: the city outside a Gate. The road, the shopfronts, the Association's cordon, and
-- the Gate itself at the end of it (opts.gate: a function that builds the whirlpool there, or
-- a ring of the Gate's light stands in).
THEMES.street = function(c)
	local L, r = c.L, c.rand
	local asphalt, walk = rgb(40, 42, 48), rgb(110, 110, 112)
	c:block(V3(L.halfW * 2 + 60, 2, L.nearZ - L.farZ + 40), CFrame.new(0, -1, (L.nearZ + L.farZ) / 2), asphalt, M.Asphalt)
	for side = -1, 1, 2 do
		c:block(V3(8, 0.5, L.nearZ - L.farZ + 40), CFrame.new(side * (L.halfW - 4), 0.25, (L.nearZ + L.farZ) / 2), walk, M.Concrete)
	end
	local z = L.nearZ
	while z > L.farZ do
		c:block(V3(0.5, 0.05, 5), CFrame.new(0, 0.03, z), rgb(210, 190, 110), M.SmoothPlastic)
		z -= 11
	end
	-- the night over it
	local sky = rgb(8, 10, 22)
	local far = L.halfW + 70
	local midZ = (L.nearZ + L.farZ) / 2
	c:block(V3(far * 2, 4, L.nearZ - L.farZ + 160), CFrame.new(0, 150, midZ), sky, M.SmoothPlastic)
	c:block(V3(far * 2, 160, 4), CFrame.new(0, 70, L.farZ - 70), sky, M.SmoothPlastic)
	c:block(V3(far * 2, 160, 4), CFrame.new(0, 70, L.nearZ + 60), sky, M.SmoothPlastic)
	-- buildings down both sides: dark blocks, rows of lit windows, a sign or two
	local neon = { rgb(255, 80, 120), rgb(80, 200, 255), rgb(255, 190, 70), rgb(160, 120, 255) }
	for side = -1, 1, 2 do
		local bz = L.nearZ + 14
		local k = 0
		while bz > L.farZ - 40 do
			k += 1
			local depth = r(18, 26)
			local h = r(34, 96)
			local w = 26
			local x = side * (L.halfW + w / 2)
			c:block(V3(w, h, depth - 1), CFrame.new(x, h / 2, bz - depth / 2), rgb(r(34, 58), r(38, 60), r(48, 74)), M.Concrete)
			-- the shopfront, and windows above it
			c:block(V3(0.3, 4.4, depth - 5), CFrame.new(x - side * (w / 2 + 0.1), 3.2, bz - depth / 2), rgb(255, 226, 170):Lerp(BLACK, r(0.2, 0.6)), M.Neon)
			for floor = 1, math.min(4, math.floor(h / 10)) do
				if r() < 0.75 then
					c:block(V3(0.3, 2.4, depth * r(0.3, 0.8)), CFrame.new(x - side * (w / 2 + 0.1), 8 + floor * 9, bz - depth / 2 + r(-2, 2)), (if r() < 0.7 then rgb(255, 214, 150) else rgb(150, 200, 255)):Lerp(BLACK, r(0.1, 0.5)), M.Neon)
				end
			end
			if k % 2 == 0 then
				local sign = c:block(V3(0.6, r(8, 14), 2.6), CFrame.new(x - side * (w / 2 + 1.6), r(12, 20), bz - depth / 2), neon[(k + (if side > 0 then 1 else 0)) % 4 + 1], M.Neon)
				c:lamp(V3(x - side * (w / 2 + 3), 12, bz - depth / 2), { color = sign.Color, range = 22, brightness = 1.0, holder = sign })
			end
			bz -= depth
		end
	end
	-- street lamps
	alongWalls(c, 7, 22, function(x, zz, side)
		c:post(V3(x, 0, zz), 15, 0.5, rgb(26, 26, 30), M.Metal)
		c:block(V3(3.6, 0.3, 0.5), CFrame.new(x - side * 1.6, 15, zz), rgb(26, 26, 30), M.Metal)
		local head = c:block(V3(1.6, 0.4, 1.0), CFrame.new(x - side * 3.2, 14.8, zz), rgb(255, 232, 190), M.Neon)
		c:lamp(V3(x - side * 3.2, 14.2, zz), { color = rgb(255, 222, 176), range = 34, brightness = 1.6, holder = head })
	end)
	-- the cordon: barriers, tape, two cars with their lights going, the Association's van
	local cz = L.nearZ - 7
	for i = -3, 3 do
		if i ~= 0 then
			c:block(V3(3.6, 2.2, 0.5), CFrame.new(i * 4.2, 1.5, cz) * CFrame.Angles(0, r(-0.06, 0.06), 0), if i % 2 == 0 then rgb(240, 130, 30) else rgb(236, 236, 236), M.SmoothPlastic)
		end
	end
	for side = -1, 1, 2 do
		c:block(V3(L.halfW - 10, 0.2, 0.06), CFrame.new(side * (L.halfW * 0.5 - 1), 3, cz - 0.2), rgb(250, 220, 40), M.Neon)
		for k = 0, 3 do
			local z = L.partyZ + 8 - k * 9
			c:block(V3(0.5, 2.2, 3.6), CFrame.new(side * (L.halfW - 8.5), 1.5, z) * CFrame.Angles(0, r(-0.08, 0.08), 0), if k % 2 == 0 then rgb(240, 130, 30) else rgb(236, 236, 236), M.SmoothPlastic)
		end
		c:block(V3(0.06, 0.2, 32), CFrame.new(side * (L.halfW - 8.3), 3, L.partyZ - 5.5), rgb(250, 220, 40), M.Neon)
	end
	c.cordon = cz
	for side = -1, 1, 2 do
		local body = CFrame.new(side * (L.halfW - 9.5), 0, L.partyZ - 7 - side * 3) * CFrame.Angles(0, side * math.rad(-32), 0)
		c:block(V3(6.4, 2.4, 13), body * CFrame.new(0, 2, 0), rgb(236, 236, 236), M.SmoothPlastic)
		c:block(V3(6.5, 0.8, 7), body * CFrame.new(0, 2.2, 0), rgb(20, 40, 110), M.SmoothPlastic)
		c:block(V3(5.8, 2, 7), body * CFrame.new(0, 4.1, 0.6), rgb(30, 40, 50), M.Glass, 0.2)
		for j, col in { rgb(255, 40, 40), rgb(40, 90, 255) } do
			local bar = c:block(V3(1.6, 0.5, 0.9), body * CFrame.new(j * 2 - 3, 5.3, 0.6), col, M.Neon)
			local rec = c:lamp(V3(0, 0, 0), { color = col, range = 22, brightness = 2.2, holder = bar })
			rec.strobe = j
		end
	end
	local van = CFrame.new(-L.halfW + 12, 0, cz - 9)
	c:block(V3(7, 7, 16), van * CFrame.new(0, 4, 0), rgb(240, 242, 246), M.SmoothPlastic)
	c:block(V3(7.1, 1.2, 16.1), van * CFrame.new(0, 3.2, 0), rgb(28, 70, 160), M.SmoothPlastic)
	-- the ground the Gate stands on: cracked, lit from under
	local gz = L.gateZ
	for i = 1, 12 do
		local a = r(0, 6.28)
		local len = r(8, 20)
		local mid = V3(math.cos(a) * len * 0.5, 0.05, gz + 2 + math.sin(a) * len * 0.5)
		c:accent(c:block(V3(r(0.3, 0.8), 0.06, len), CFrame.lookAt(mid, V3(0, 0.05, gz + 2)), c.light, M.Neon, 0.15), 0.1)
		local _ = i
	end
	if c.gate then
		c.gateHandle = c.gate(c.model, c.origin * CFrame.new(0, 13.5, gz) * CFrame.Angles(0, math.pi, 0), 11.5)
	else
		-- (no whirlpool module: a ring of the Gate's light stands in for it)
		c:accent(c:cyl(0.6, 25, CFrame.new(0, 13.5, gz) * CFrame.Angles(0, math.rad(90), 0), c.light, M.Neon, 0.1), 0.1)
		c:cyl(0.7, 21.5, CFrame.new(0, 13.5, gz + 0.1) * CFrame.Angles(0, math.rad(90), 0), rgb(4, 8, 22), M.SmoothPlastic)
	end
	c:lamp(V3(0, 13, gz + 5), { accent = true, range = 60, brightness = 2.4, order = 1 })
	c:lamp(V3(0, 4, gz + 16), { accent = true, range = 40, brightness = 1.2, order = 0.8 })
	c.doors = {}
	return { ambient = { 70, 76, 104 }, fog = { 10, 14, 28 }, density = 0.3, reverb = "City", outdoor = true }
end

-- a back alley: brick walls, a fire escape, one lamp
THEMES.alley = function(c)
	local L, r = c.L, c.rand
	local brick = rgb(96, 58, 48)
	floorSlab(c, rgb(44, 44, 50), M.Asphalt, 30)
	local h = 46
	local w = 14
	for side = -1, 1, 2 do
		c:block(V3(6, h, L.nearZ - L.farZ + 20), CFrame.new(side * (w + 3), h / 2, (L.nearZ + L.farZ) / 2), brick:Lerp(BLACK, if side < 0 then 0.1 else 0.3), M.Brick)
		for k = 1, 5 do
			local z = L.nearZ - k * 11
			c:block(V3(0.3, 3, 4), CFrame.new(side * (w - 0.1), r(12, 30), z), (if r() < 0.5 then rgb(255, 214, 150) else rgb(120, 150, 200)):Lerp(BLACK, r(0.2, 0.7)), M.Neon)
		end
	end
	c:block(V3(w * 2 + 8, h, 6), CFrame.new(0, h / 2, L.farZ - 3), brick:Lerp(BLACK, 0.4), M.Brick)
	c:block(V3(w * 2 + 8, 4, L.nearZ - L.farZ + 20), CFrame.new(0, 90, (L.nearZ + L.farZ) / 2), rgb(8, 10, 22), M.SmoothPlastic)
	c:block(V3(w * 2 + 8, 90, 4), CFrame.new(0, 45, L.nearZ + 12), rgb(8, 10, 22), M.SmoothPlastic)
	-- the fire escape, down the left wall
	for k = 0, 2 do
		local y = 10 + k * 9
		c:block(V3(3.4, 0.3, 12), CFrame.new(-w + 1.9, y, -6), rgb(30, 30, 34), M.Metal)
		c:block(V3(0.2, 3, 12), CFrame.new(-w + 3.6, y + 1.5, -6), rgb(30, 30, 34), M.Metal)
		c:block(V3(0.4, 10, 2.4), CFrame.new(-w + 2, y - 4.4, 0.4) * CFrame.Angles(math.rad(34), 0, 0), rgb(30, 30, 34), M.Metal)
	end
	-- bins, crates, a puddle, the one lamp
	c:block(V3(4, 4.4, 7), CFrame.new(w - 3, 2.2, -14), rgb(40, 70, 56), M.Metal)
	c:block(V3(4.2, 0.4, 7.2), CFrame.new(w - 3, 4.5, -14) * CFrame.Angles(0, 0, 0.1), rgb(30, 54, 44), M.Metal)
	for k = 1, 4 do
		c:block(V3(2.6, 2.6, 2.6), CFrame.new(-w + 3 + (k % 2) * 2.8, 1.3 + math.floor((k - 1) / 2) * 2.6, 14 + (k % 2)) * CFrame.Angles(0, r(-0.2, 0.2), 0), rgb(120, 92, 60), M.WoodPlanks)
	end
	local puddle = c:disc(V3(3, 0.02, 2), 9, 0.04, rgb(30, 40, 60), M.Glass, 0.3)
	puddle.Reflectance = 0.35
	c:block(V3(0.4, 1.2, 3), CFrame.new(-w + 0.6, 17, 6), rgb(30, 30, 34), M.Metal)
	local head = c:block(V3(1.8, 0.5, 1.2), CFrame.new(-w + 1.8, 16.4, 6), rgb(255, 226, 180), M.Neon)
	c:lamp(V3(-w + 2, 15.6, 6), { color = rgb(255, 216, 170), range = 40, brightness = 2.0, flicker = true, holder = head })
	c:lamp(V3(0, 10, L.farZ + 6), { accent = true, range = 36, brightness = 1.0, order = 1 })
	c:accent(c:block(V3(8, 2.2, 0.4), CFrame.new(4, 16, L.farZ + 0.2), c.light, M.Neon), 0.2)
	c.doors = {}
	return { ambient = { 70, 72, 96 }, fog = { 10, 12, 22 }, density = 0.3, reverb = "Alley", outdoor = true }
end

-- a training hall: a sparring ring on a wooden floor, racks, banners
THEMES.dojo = function(c)
	local L, r = c.L, c.rand
	local wood, wall = rgb(150, 110, 70), rgb(196, 188, 170)
	floorSlab(c, wood, M.WoodPlanks)
	shell(c, wall:Lerp(BLACK, 0.5), M.Wood)
	for side = -1, 1, 2 do
		c:block(V3(2, L.height, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 1), L.height / 2, (L.nearZ + L.farZ) / 2), wall, M.Plaster)
		c:block(V3(2.4, 5, L.nearZ - L.farZ + 6), CFrame.new(side * (L.halfW + 0.9), 2.5, (L.nearZ + L.farZ) / 2), wood:Lerp(BLACK, 0.35), M.Wood)
	end
	c:block(V3(L.halfW * 2 + 6, L.height, 2), CFrame.new(0, L.height / 2, L.farZ - 1), wall, M.Plaster)
	c:block(V3(L.halfW * 2 + 6, 2, L.nearZ - L.farZ + 6), CFrame.new(0, L.height + 1, (L.nearZ + L.farZ) / 2), wood:Lerp(BLACK, 0.5), M.Wood)
	-- the ring: a mat, its border in the Gate's light, four posts and their ropes
	local R = 13
	c:block(V3(R * 2, 0.5, R * 2), CFrame.new(0, 0.25, 0), rgb(200, 196, 180), M.Fabric)
	for i = 0, 3 do
		local a = i * math.pi / 2
		c:accent(c:block(V3(R * 2, 0.12, 0.5), CFrame.new(math.sin(a) * R, 0.52, math.cos(a) * R) * CFrame.Angles(0, a, 0), c.light, M.Neon), 0.15)
		local corner = V3(if i < 2 then R else -R, 0.5, if i % 2 == 0 then R else -R)
		c:post(corner, 5, 0.8, rgb(40, 40, 46), M.Metal)
		c:accent(c:ball(1.1, corner + V3(0, 5.2, 0), c.light, M.Neon), 0)
	end
	for _, y in { 2.4, 4 } do
		for i = 0, 3 do
			local a = i * math.pi / 2
			-- (no rope on the side the camera watches from)
			if i ~= 1 then
				c:block(V3(R * 2, 0.16, 0.16), CFrame.new(math.sin(a) * R, y + 0.5, math.cos(a) * R) * CFrame.Angles(0, a, 0), rgb(220, 220, 226), M.Fabric)
			end
		end
	end
	-- windows of night down the far wall, banners between them
	for i = -2, 2 do
		c:block(V3(4.4, 9, 0.3), CFrame.new(i * 8, 10, L.farZ + 0.2), rgb(40, 60, 110), M.Neon, 0.3)
		if i < 2 then
			c:banner(V3(i * 8 + 4, 15, L.farZ + 0.6), 2.6, 7, rgb(40, 50, 90))
		end
	end
	-- racks of practice weapons, a bench, lamps
	for side = -1, 1, 2 do
		local x = side * (L.halfW - 1.4)
		c:block(V3(0.6, 5, 9), CFrame.new(x, 4.5, -12), wood:Lerp(BLACK, 0.4), M.Wood)
		for k = -1, 1 do
			c:block(V3(0.3, 6.4, 0.3), CFrame.new(x - side * 0.5, 4.6, -12 + k * 2.6) * CFrame.Angles(math.rad(8), 0, 0), rgb(196, 170, 120), M.Wood)
		end
		c:block(V3(2.2, 0.4, 12), CFrame.new(x - side * 0.6, 1.8, 10), wood, M.Wood)
		c:block(V3(0.4, 1.8, 0.4), CFrame.new(x - side * 0.6, 0.9, 5), wood:Lerp(BLACK, 0.3), M.Wood)
		c:block(V3(0.4, 1.8, 0.4), CFrame.new(x - side * 0.6, 0.9, 15), wood:Lerp(BLACK, 0.3), M.Wood)
	end
	for i = -1, 1 do
		c:block(V3(0.2, 4, 0.2), CFrame.new(i * 12, L.height - 2, 0), rgb(30, 30, 34), M.Metal)
		local lamp = c:cyl(1.4, 4, CFrame.new(i * 12, L.height - 4.4, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 236, 200), M.Neon)
		c:lamp(V3(i * 12, L.height - 5, 0), { color = rgb(255, 232, 196), range = 36, brightness = 1.7, holder = lamp })
	end
	c:lamp(V3(0, 9, L.farZ + 5), { accent = true, range = 34, brightness = 0.9, order = 1 })
	c.doors = {}
	local _ = r
	return { ambient = { 104, 98, 96 }, fog = { 18, 16, 14 }, density = 0.2, reverb = "Room" }
end

-- a rooftop at night: the city below, tanks and vents
THEMES.rooftop = function(c)
	local L, r = c.L, c.rand
	floorSlab(c, rgb(70, 72, 78), M.Concrete, 10)
	local w, d = L.halfW + 8, (L.nearZ - L.farZ) / 2 + 8
	for i = 0, 3 do
		local a = i * math.pi / 2
		local len = if i % 2 == 0 then w * 2 else d * 2
		c:block(V3(len, 3, 1.4), CFrame.new(math.sin(a) * w, 1.5, math.cos(a) * d + (L.nearZ + L.farZ) / 2) * CFrame.Angles(0, a, 0), rgb(96, 98, 104), M.Concrete)
	end
	-- the sky and the city under it
	local sky = rgb(10, 12, 26)
	c:block(V3(520, 4, 520), CFrame.new(0, 150, 0), sky, M.SmoothPlastic)
	c:block(V3(520, 4, 520), CFrame.new(0, -70, 0), rgb(6, 8, 14), M.SmoothPlastic)
	for i = 0, 3 do
		local a = i * math.pi / 2
		c:block(V3(520, 240, 4), CFrame.new(math.sin(a) * 250, 40, math.cos(a) * 250) * CFrame.Angles(0, a, 0), sky, M.SmoothPlastic)
	end
	for _ = 1, 26 do
		local a = r(0, 6.28)
		local dist = r(70, 210)
		local h = r(30, 150)
		local bw = r(20, 40)
		local at = V3(math.cos(a) * dist, h / 2 - 66, math.sin(a) * dist)
		c:block(V3(bw, h, bw), CFrame.new(at), rgb(r(20, 36), r(24, 40), r(34, 56)), M.Concrete)
		c:block(V3(bw + 0.4, r(2, 5), bw * r(0.3, 0.8)), CFrame.new(at + V3(0, h * r(0.1, 0.4), 0)), (if r() < 0.6 then rgb(255, 214, 150) else rgb(130, 190, 255)):Lerp(BLACK, r(0.2, 0.6)), M.Neon)
	end
	-- the roof's own furniture
	c:cyl(9, 8, CFrame.new(-w + 9, 6.4, L.farZ + 12) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 84, 60), M.WoodPlanks)
	for k = 1, 4 do
		local a = k * math.pi / 2 + 0.6
		c:block(V3(0.6, 4, 0.6), CFrame.new(-w + 9 + math.cos(a) * 3, 2, L.farZ + 12 + math.sin(a) * 3), rgb(40, 40, 46), M.Metal)
	end
	for k = 0, 2 do
		c:block(V3(5, 3, 4), CFrame.new(w - 7, 1.5, L.farZ + 8 + k * 9), rgb(120, 124, 130), M.Metal)
		c:cyl(1, 3, CFrame.new(w - 7, 3.4, L.farZ + 8 + k * 9) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 62, 68), M.Metal)
	end
	c:block(V3(0.4, 22, 0.4), CFrame.new(-w + 4, 11, 4), rgb(40, 40, 46), M.Metal)
	local beacon = c:ball(1.2, V3(-w + 4, 22.6, 4), rgb(255, 60, 60), M.Neon)
	c:lamp(V3(-w + 4, 22, 4), { color = rgb(255, 70, 70), range = 30, brightness = 1.4, flicker = true, holder = beacon })
	c:block(V3(12, 9, 8), CFrame.new(0, 4.5, L.nearZ + 1), rgb(84, 86, 92), M.Concrete)
	local door = c:block(V3(4, 7, 0.4), CFrame.new(0, 3.5, L.nearZ - 3.1), rgb(255, 226, 180), M.Neon, 0.2)
	c:lamp(V3(0, 5, L.nearZ - 5), { color = rgb(255, 222, 176), range = 36, brightness = 1.6, holder = door })
	c:accent(c:block(V3(w * 2, 0.3, 0.3), CFrame.new(0, 3.1, (L.nearZ + L.farZ) / 2 - d + 0.8), c.light, M.Neon), 0.1)
	c:lamp(V3(0, 6, L.farZ + 2), { accent = true, range = 44, brightness = 1.2, order = 1 })
	c.doors = {}
	return { ambient = { 78, 84, 116 }, fog = { 12, 16, 32 }, density = 0.26, reverb = "City", outdoor = true }
end

RaidChambers.THEMES = THEMES

-- ── the chamber object ──────────────────────────────────────────────────────
local Chamber = {}
Chamber.__index = Chamber

function Chamber:cf(cf: CFrame): CFrame
	return self.origin * cf
end
function Chamber:place(v: Vector3): Vector3
	return self.origin * v
end
-- back into stage space
function Chamber:local_(v: Vector3): Vector3
	return self.origin:PointToObjectSpace(v)
end

-- a phase change (or a Red Gate turning): everything lit in the Gate's colour turns
function Chamber:setLight(color: Color3)
	self.light = color
	for _, a in self.accents do
		local col = color:Lerp(BLACK, a.dim or 0)
		if a.pale then
			col = col:Lerp(WHITE, a.pale)
		end
		a.part.Color = col
	end
	for _, l in self.lights do
		if l.accent then
			l.light.Color = color
		end
	end
	for _, pe in self.emitters do
		pe.Color = ColorSequence.new(color)
	end
end

-- 0..1: the lights along the walls catch, from the doors inward (1: every one burns)
function Chamber:ignite(k: number)
	self.lit = k
	for _, l in self.lights do
		local on = math.clamp((k * 1.25 - l.order) / 0.25, 0, 1)
		l.on = on
		l.light.Brightness = l.base * on * (self.dim or 1)
	end
end
-- the whole room's light, turned down or up (a boss's dread, the end)
function Chamber:setDim(d: number)
	self.dim = d
	for _, l in self.lights do
		l.light.Brightness = l.base * (l.on or 1) * d
	end
end

function Chamber:step(dt: number, t: number)
	for _, l in self.lights do
		if l.strobe then
			-- (a police car's bar: red and blue by turns)
			local on = (math.floor(t * 3.2) + l.strobe) % 2 == 0
			l.light.Brightness = if on then l.base * (self.dim or 1) else 0
			l.part.Transparency = if on then 0 else 0.6
		elseif l.flicker and (l.on or 1) > 0 then
			local f = 0.86 + 0.14 * math.sin(t * 9 + l.phase) * math.sin(t * 5.3 + l.phase * 2)
			l.light.Brightness = l.base * (l.on or 1) * (self.dim or 1) * f
		end
	end
	if self.gateHandle and self.gateHandle.step and self.stepGate then
		self.gateHandle:step(dt)
	end
end

function Chamber:destroy()
	if self.gateHandle and self.gateHandle.destroy then
		pcall(self.gateHandle.destroy, self.gateHandle)
		self.gateHandle = nil
	end
	if self.model then
		self.model:Destroy()
		self.model = nil
	end
end

-- opts: { kind, height (the boss's), deep (its body's length), dais, light (Color3), red, seed, variant, lite, gate }
function RaidChambers.build(parent: Instance?, origin: CFrame?, themeId: string?, opts: any?): any
	opts = opts or {}
	local id = if themeId and THEMES[themeId] then themeId else "cavern"
	local kind = opts.kind or "boss"
	if id == "street" then
		kind = "street"
	elseif (id == "alley" or id == "dojo" or id == "rooftop") and kind ~= "small" then
		kind = "small"
	end
	local L = RaidChambers.layout(kind, opts.height, opts.dais, opts.deep)
	if id == "street" then
		L.kind = "street"
	end
	local model = Instance.new("Model")
	model.Name = "RaidChamber_" .. id
	local c = setmetatable({
		model = model,
		origin = origin or CFrame.new(),
		L = L,
		rand = stream(tostring(opts.seed or id) .. ":" .. id .. ":" .. kind),
		light = opts.light or rgb(92, 164, 255),
		red = opts.red == true,
		variant = opts.variant,
		lite = opts.lite == true,
		gate = opts.gate,
		lights = {},
		accents = {},
		emitters = {},
		count = 0,
		points = 0,
	}, Ctx)
	local mood = THEMES[id](c) or {}
	-- a soft light on the party's backs, wherever the place's own lights are
	do
		local key = Instance.new("Part")
		key.Name = "PartyKey"
		key.Anchored, key.CanCollide, key.CanQuery, key.CanTouch, key.CastShadow = true, false, false, false, false
		key.Transparency = 1
		key.Size = Vector3.new(0.2, 0.2, 0.2)
		key.CFrame = c.origin * CFrame.new(2, 10, L.partyZ + 13)
		key.Parent = model
		local light = Instance.new("PointLight")
		light.Range = 38
		light.Brightness = if c.lite then 0 else 1.0
		light.Color = Color3.fromRGB(255, 236, 216)
		light.Shadows = false
		light.Parent = key
	end
	local self = setmetatable({
		model = model,
		origin = c.origin,
		theme = id,
		kind = L.kind,
		layout = L,
		lights = c.lights,
		accents = c.accents,
		emitters = c.emitters,
		doors = c.doors or {},
		mood = mood,
		light = c.light,
		parts = c.count,
		points = c.points,
		cordon = c.cordon,
		gateHandle = c.gateHandle,
		lit = 1,
		dim = 1,
	}, Chamber)
	table.sort(self.lights, function(a, b)
		return a.order < b.order
	end)
	if parent then
		model.Parent = parent
	end
	return self
end

return RaidChambers
