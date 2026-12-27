--[[
	HUNTER PROPS (BitLeveling): the pieces the card scenes and the fight sets are built from
	(client/UI/HunterScenes.luau, HunterCuts.luau). Real things, at the live city's scale (an R6
	figure is about 5 studs tall): shopfronts and apartment blocks, houses with pitched roofs,
	parked cars, lamp posts, trees by season, snow drifts, utility poles and their wires, desks,
	chalkboards, a kitchen, hospital beds, shelves, market stalls, a Gate and its cordon,
	dungeon rock, braziers and crystal.

	Everything is Parts (a ViewportFrame draws no lights, particles or SurfaceGuis): colour and
	value do the work. Neon only for small things (a lamp's head, a lit window, a sign's strip,
	crystal), and NeonRule has the last word over all of it (Props.finish). The things the
	Blender world kit has a mesh for carry its role (WorldRole / WorldTurn / WorldCover, the
	live city's convention: Hunter/WorldKit), so client/KitDresser dresses them where the kit is
	here; without it they read as parts.

		local b = Props.new(parent, seed, env)    a builder (env: { time, season, weather, inside })
		b:box(x, y, z, sx, sy, sz, color, material, o)      o = { t, name, yaw, pitch, roll, role, turn, cover, refl }
		b:at(cf, sx, sy, sz, color, material, o)  a box at a CFrame
		b:blob(...)  an ellipsoid (a SpecialMesh sphere) in that box    b:cyl(x, y, z, d, h, ...) upright
		b:rod(a, b, thick, ...)  a bar from one point to another         b:wedge(cf, sx, sy, sz, ...)
		b:push(name) / b:pop()   a Model for one prop (the kit dresses it as one unit)
		Props.finish(b)          the neon rule over every part; -> part count
	and the props themselves (b:car, b:lamp, b:tree, b:facade, b:house, b:desk ... see below).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = {}

local V3 = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local rad = math.rad
local M = Enum.Material

Props.M = M

local NeonRule: any = nil
pcall(function()
	local shared = ReplicatedStorage:FindFirstChild("LifeSim")
	local hunter = shared and shared:FindFirstChild("Hunter")
	local mod = hunter and hunter:FindFirstChild("NeonRule")
	if mod then
		NeonRule = require(mod :: any)
	end
end)

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Props.rgb = rgb
local function col(c: any): Color3
	if typeof(c) == "Color3" then
		return c
	end
	if type(c) == "table" then
		return rgb(c[1] or 128, c[2] or 128, c[3] or 128)
	end
	return rgb(128, 128, 128)
end
Props.col = col
local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end
Props.mix = mix
local function dark(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), t)
end
Props.dark = dark
local function light(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), t)
end
Props.light = light

-- a small repeatable random: the same scene looks the same every time
function Props.rng(seed: number)
	local s = (math.floor(math.abs(seed)) % 2147483646) + 1
	return function(a: number?, b: number?): number
		s = (s * 16807) % 2147483647
		local r = (s - 1) / 2147483646
		if a and b then
			return a + (b - a) * r
		end
		return r
	end
end

-- the colours every scene shares
local P = {
	ink = rgb(26, 28, 34),
	asphalt = rgb(52, 54, 60),
	paving = rgb(150, 146, 140),
	curb = rgb(176, 174, 168),
	white = rgb(236, 236, 232),
	snow = rgb(238, 242, 248),
	snowShade = rgb(206, 216, 232),
	metal = rgb(60, 62, 68),
	steel = rgb(150, 154, 162),
	wood = rgb(124, 88, 58),
	woodLight = rgb(176, 136, 92),
	glassDay = rgb(150, 182, 210),
	glassNight = rgb(30, 38, 58),
	warm = rgb(255, 214, 150),
	tape = rgb(244, 206, 40),
	police = rgb(40, 86, 210),
	siren = rgb(255, 60, 60),
}
Props.P = P

-- what's lit after dark, by the time
local LIT = { rgb(255, 214, 150), rgb(255, 196, 120), rgb(200, 226, 255), rgb(255, 232, 190) }
Props.LIT = LIT

local B = {}
B.__index = B

function Props.new(parent: Instance, seed: number, env: any?)
	local self = setmetatable({}, B)
	self.root = parent
	self.parent = parent
	self.stack = {}
	self.count = 0
	self.r = Props.rng(seed + 11)
	self.env = env or {}
	self.night = self.env.time == "night"
	self.dusk = self.env.time == "dusk"
	self.winter = self.env.season == "winter"
	self.snowing = self.env.weather == "snow"
	self.rain = self.env.weather == "rain"
	self.lit = {} -- things that light up after dark (lamp heads, windows)
	return self
end

function B:push(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = self.parent
	table.insert(self.stack, self.parent)
	self.parent = m
	return m
end
function B:pop()
	self.parent = table.remove(self.stack) or self.root
end

local function finishPart(self, p: BasePart, color: any, material: any, o: any?)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = col(color)
	p.Material = material or M.SmoothPlastic
	if o then
		if o.t then
			p.Transparency = o.t
		end
		if o.refl then
			p.Reflectance = o.refl
		end
		if o.name then
			p.Name = o.name
		end
		if o.role then
			p:SetAttribute("WorldRole", o.role)
			if o.turn and o.turn ~= 0 then
				p:SetAttribute("WorldTurn", o.turn)
			end
		end
		if o.cover then
			p:SetAttribute("WorldCover", true)
		end
	end
	p.Parent = (o and o.parent) or self.parent
	self.count += 1
	return p
end

local function orient(x: number, y: number, z: number, o: any?): CFrame
	local cf = CF(x, y, z)
	if o then
		if o.yaw then
			cf *= ANG(0, rad(o.yaw), 0)
		end
		if o.pitch or o.roll then
			cf *= ANG(rad(o.pitch or 0), 0, rad(o.roll or 0))
		end
	end
	return cf
end

-- a box at (x, y, z), its size sx sy sz
function B:box(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Part"
	p.Size = V3(math.max(0.05, sx), math.max(0.05, sy), math.max(0.05, sz))
	p.CFrame = orient(x, y, z, o)
	return finishPart(self, p, color, material, o)
end
-- a box at a CFrame
function B:at(cf: CFrame, sx: number, sy: number, sz: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Part"
	p.Size = V3(math.max(0.05, sx), math.max(0.05, sy), math.max(0.05, sz))
	p.CFrame = cf
	return finishPart(self, p, color, material, o)
end
-- an ellipsoid filling the box (a stretched sphere)
function B:blob(x: number, y: number, z: number, sx: number, sy: number, sz: number, color: any, material: any?, o: any?): Part
	local p = self:box(x, y, z, sx, sy, sz, color, material, o)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end
function B:ball(x: number, y: number, z: number, d: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Ball"
	p.Shape = Enum.PartType.Ball
	p.Size = V3(d, d, d)
	p.CFrame = CF(x, y, z)
	return finishPart(self, p, color, material, o)
end
-- an upright cylinder (Roblox's run along X: turned up)
function B:cyl(x: number, y: number, z: number, d: number, h: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Cylinder"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(h, d, d)
	p.CFrame = orient(x, y, z, o) * ANG(0, 0, rad(90))
	return finishPart(self, p, color, material, o)
end
-- a cylinder lying along X (a pipe, a log, a wheel seen from the side)
function B:cylX(x: number, y: number, z: number, d: number, len: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Cylinder"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(len, d, d)
	p.CFrame = orient(x, y, z, o)
	return finishPart(self, p, color, material, o)
end
-- a disc facing the camera (+Z): a cylinder along Z
function B:disc(x: number, y: number, z: number, d: number, thick: number, color: any, material: any?, o: any?): Part
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Disc"
	p.Shape = Enum.PartType.Cylinder
	p.Size = V3(thick, d, d)
	p.CFrame = orient(x, y, z, o) * ANG(0, rad(90), 0)
	return finishPart(self, p, color, material, o)
end
-- a bar from a to b
function B:rod(a: Vector3, b: Vector3, thick: number, color: any, material: any?, o: any?): Part
	local len = (b - a).Magnitude
	local p = Instance.new("Part")
	p.Name = (o and o.name) or "Rod"
	p.Size = V3(thick, thick, math.max(0.05, len))
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	return finishPart(self, p, color, material, o)
end
-- a wedge: full height at its back (+Z), sloping down to its front (-Z)
function B:wedge(cf: CFrame, sx: number, sy: number, sz: number, color: any, material: any?, o: any?): WedgePart
	local p = Instance.new("WedgePart")
	p.Name = (o and o.name) or "Wedge"
	p.Size = V3(math.max(0.05, sx), math.max(0.05, sy), math.max(0.05, sz))
	p.CFrame = cf
	return finishPart(self, p, color, material, o) :: any
end

-- LIGHT IN A PICTURE. A ViewportFrame draws neither particles nor Beams, so fire and a Gate are cut out of
-- wedges that come to a point (a lit box is a lit box).
-- one tongue of fire facing the camera: its foot at (x, y), its tip `lean` of its width aside; its hot heart in it
function B:flame(x: number, y: number, z: number, w: number, h: number, color: any, hot: any?, lean: number?)
	local c = col(color)
	local tones = { { c, 1, 0 }, { if hot then col(hot) else light(c, 0.6), 0.55, 0.09 } }
	for _, q in tones do
		local W, H = w * q[2], h * q[2]
		local tip = x + (lean or 0) * W
		for _, s in { -1, 1 } do
			local half = s * (x + s * W / 2 - tip)
			-- (a wedge is tall at its back, +Z: the backs of the two meet under the tip; below, two short ones close it)
			self:wedge(CF(tip + s * half / 2, y + H * 0.61, z + q[3]) * ANG(0, -s * math.pi / 2, 0), 0.1, H * 0.78, half, q[1], M.Neon, { name = "Flame" })
			self:wedge(CF(tip + s * half / 2, y + H * 0.11, z + q[3]) * ANG(0, -s * math.pi / 2, 0) * ANG(0, 0, math.pi), 0.1, H * 0.22, half, q[1], M.Neon, { name = "Flame" })
		end
	end
end
-- a fire: a tall tongue and lower ones beside it, no two alike
function B:fire(x: number, y: number, z: number, w: number, h: number, color: any, hot: any?)
	for i, q in { { 0.02, 0.62, 1, 0.18 }, { -0.29, 0.46, 0.66, -0.26 }, { 0.31, 0.42, 0.74, 0.3 } } do
		self:flame(x + q[1] * w, y, z + (if i == 1 then 0 else 0.2), q[2] * w, q[3] * h, if i == 1 then color else dark(col(color), 0.1), hot, q[4])
	end
end
-- a stroke in the plane of the picture: broad at a, a point at b
function B:stroke(a: Vector3, b: Vector3, wide: number, side: number, color: any, o: any?)
	local way = b - a
	local len = way.Magnitude
	if len < 0.02 then
		return
	end
	local t = way / len
	local up = V3(-t.Y, t.X, 0) * side
	self:wedge(CFrame.fromMatrix((a + b) / 2, up:Cross(-t), up, -t), 0.08, wide, len, color, M.Neon, o)
end

-- ── the ground and the sky's stand-ins ──────────────────────────────────────

-- the floor: a slab whose top is y = 0
function B:ground(x: number, z: number, w: number, d: number, color: any, material: any?, o: any?): Part
	return self:box(x, -0.5, z, w, 1, d, color, material or M.Concrete, o)
end

-- snow lying over a box-shaped top: a thin white slab a little bigger, with a soft edge
function B:snowCap(x: number, y: number, z: number, w: number, d: number, o: any?): Part?
	if not self.winter then
		return nil
	end
	return self:blob(x, y + 0.12, z, w * 1.04, 0.5, d * 1.06, P.snow, M.Snow, o)
end

-- falling snow or rain (a ViewportFrame has no particles: still flakes and streaks in the air)
function B:weatherIn(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, n: number)
	local r = self.r
	if self.snowing then
		for _ = 1, n do
			local d = r(0.14, 0.3)
			self:ball(r(x0, x1), r(y0, y1), r(z0, z1), d, rgb(250, 252, 255), M.SmoothPlastic, { name = "Flake" })
		end
	elseif self.rain then
		for _ = 1, n do
			local x, y, z = r(x0, x1), r(y0, y1), r(z0, z1)
			self:box(x, y, z, 0.05, r(1.2, 2), 0.05, rgb(190, 210, 236), M.SmoothPlastic, { name = "Rain", t = 0.45, roll = 12 })
		end
	end
end

-- ── the street ──────────────────────────────────────────────────────────────

-- a parked car, as the live city's (Body 6.4 x 2.4 x 13 with its role, a Cabin it covers, four
-- wheels): yaw 90 runs it along X, across the frame
function B:car(x: number, z: number, yaw: number, color: any, kind: string?, o: any?): Model
	local m = self:push("Car")
	local base = CF(x, 0, z) * ANG(0, rad(yaw), 0)
	local body = col(color)
	self:at(base * CF(0, 2, 0), 6.4, 2.4, 13, body, M.SmoothPlastic, { role = kind or "car_sedan", name = "Body" })
	local glass = if self.night then rgb(20, 26, 40) else rgb(58, 72, 92)
	self:at(base * CF(0, 4.1, 0.6), 5.6, 1.9, 7, glass, M.Glass, { cover = true, name = "Cabin" })
	self:at(base * CF(0, 5.08, 0.6), 5.4, 0.16, 6.2, body, M.SmoothPlastic, { cover = true, name = "Roof" })
	-- the bumpers, the lights
	self:at(base * CF(0, 1.1, -6.55), 6.5, 0.7, 0.3, rgb(40, 40, 44), M.SmoothPlastic, { cover = true, name = "Bumper" })
	self:at(base * CF(0, 1.1, 6.55), 6.5, 0.7, 0.3, rgb(40, 40, 44), M.SmoothPlastic, { cover = true, name = "Bumper" })
	for _, s in { -2.3, 2.3 } do
		self:at(base * CF(s, 2.4, -6.52), 1.3, 0.5, 0.12, rgb(255, 246, 220), if self.night then M.Neon else M.SmoothPlastic, { cover = true, name = "Headlight" })
		self:at(base * CF(s, 2.4, 6.52), 1.3, 0.5, 0.12, rgb(200, 30, 36), if self.night then M.Neon else M.SmoothPlastic, { cover = true, name = "Taillight" })
	end
	for _, sx in { -2.9, 2.9 } do
		for _, sz in { -4.2, 4.2 } do
			local wh = self:at(base * CF(sx, 1.2, sz), 1, 2.4, 2.4, rgb(20, 20, 22), M.SmoothPlastic, { role = "wheel", name = "Wheel" })
			wh.Shape = Enum.PartType.Cylinder
		end
	end
	if self.winter and not (o and o.noSnow) then
		self:at(base * CF(0, 5.4, 0.6), 5.6, 0.7, 6.6, P.snow, M.Snow, { name = "SnowRoof" })
		self:at(base * CF(0, 3.35, -4.6), 6.2, 0.3, 3.4, P.snow, M.Snow, { name = "SnowHood" })
	end
	self:pop()
	return m
end

-- a police car: the car, its stripe and its light bar
function B:policeCar(x: number, z: number, yaw: number): Model
	local m = self:car(x, z, yaw, rgb(236, 238, 242), "car_police", { noSnow = true })
	local base = CF(x, 0, z) * ANG(0, rad(yaw), 0)
	local old = self.parent
	self.parent = m
	self:at(base * CF(0, 2.2, 0), 6.5, 0.7, 13.1, P.police, M.SmoothPlastic, { cover = true, name = "Stripe" })
	self:at(base * CF(-1.1, 5.4, 0.6), 2, 0.55, 1, P.siren, M.Neon, { name = "LightBar" })
	self:at(base * CF(1.1, 5.4, 0.6), 2, 0.55, 1, rgb(60, 110, 255), M.Neon, { name = "LightBar" })
	self.parent = old
	return m
end

-- a city bus along X (its front toward +X), in the city's green or blue
function B:bus(x: number, z: number, color: any, facing: number?): Model
	local m = self:push("Bus")
	local f = facing or 1
	local c = col(color)
	self:box(x, 4.6, z, 30, 7.6, 8.4, c, M.SmoothPlastic, { role = "bus", turn = 90 * f, name = "Body" })
	self:box(x, 0.9, z, 30.2, 0.9, 8.5, rgb(44, 46, 50), M.SmoothPlastic, { cover = true })
	local glass = if self.night then rgb(255, 232, 180) else rgb(52, 66, 84)
	self:box(x - f * 1.5, 6.1, z + 4.22, 24, 2.6, 0.1, glass, if self.night then M.Neon else M.Glass, { cover = true, name = "Windows" })
	self:box(x + f * 14.2, 5.2, z + 4.22, 1.4, 5, 0.1, rgb(52, 66, 84), M.Glass, { cover = true, name = "Windscreen" })
	self:box(x + f * 8, 3.9, z + 4.24, 3.2, 5.4, 0.1, rgb(70, 84, 100), M.Glass, { cover = true, name = "Door" })
	self:box(x, 3.4, z + 4.22, 30, 0.5, 0.1, light(c, 0.55), M.SmoothPlastic, { cover = true, name = "Stripe" })
	self:box(x + f * 12.5, 8.0, z + 4.24, 4, 0.7, 0.1, rgb(255, 176, 60), M.Neon, { cover = true, name = "Destination" })
	for _, dx in { -10, 9.5 } do
		local wh = self:box(x + dx, 1.4, z + 3.6, 1.3, 2.8, 2.8, rgb(20, 20, 22), M.SmoothPlastic, { role = "wheel", yaw = 90 })
		wh.Shape = Enum.PartType.Cylinder
	end
	if self.winter then
		self:box(x, 8.6, z, 29, 0.5, 8, P.snow, M.Snow, { name = "SnowRoof" })
	end
	self:pop()
	return m
end

-- a street lamp (the live city's: a 14-stud pole), its arm out toward `facing` (degrees: 0 is -Z)
function B:lamp(x: number, z: number, facing: number?, color: any?)
	local m = self:push("Lamp")
	local f = rad(facing or 0)
	local dx, dz = -math.sin(f), -math.cos(f)
	self:box(x, 7, z, 0.5, 14, 0.5, rgb(52, 54, 60), M.Metal, { role = "lamp_street", turn = facing or 0, name = "Pole" })
	self:box(x + dx * 1.2, 13.9, z + dz * 1.2, 0.3 + math.abs(dx) * 2.2, 0.3, 0.3 + math.abs(dz) * 2.2, rgb(52, 54, 60), M.Metal, { cover = true, name = "Arm" })
	local on = self.night or self.dusk
	local c = col(color or rgb(255, 222, 160))
	self:box(x + dx * 2.3, 13.6, z + dz * 2.3, 1.4, 0.5, 1.4, if on then c else rgb(210, 212, 214), if on then M.Neon else M.SmoothPlastic, { name = "Head" })
	if self.night then
		-- its pool of light on the ground
		self:cyl(x + dx * 2.3, 0.06, z + dz * 2.3 + 0.6, 7, 0.04, c, M.Neon, { t = 0.88, name = "Pool" })
	end
	self:pop()
	return m
end

-- a tree by the season: a trunk, a few limbs and layered crowns (not a ball on a stick); in
-- winter bare limbs with snow on them; blossom in spring, gold and red in autumn
local LEAVES = {
	spring = { rgb(246, 186, 206), rgb(238, 160, 190), rgb(250, 214, 226) },
	summer = { rgb(58, 112, 58), rgb(76, 132, 64), rgb(44, 92, 50) },
	autumn = { rgb(214, 120, 46), rgb(196, 76, 40), rgb(226, 170, 60) },
}
function B:tree(x: number, z: number, h: number?, o: any?)
	local m = self:push("Tree")
	local r = self.r
	local hh = h or r(10, 13)
	local bark = rgb(84, 64, 50)
	self:cyl(x, hh * 0.32, z, 0.7, hh * 0.64, bark, M.Wood, { role = "tree_trunk" })
	local limbs = {}
	for i = 1, 3 do
		local a = rad(i * 120 + r(-30, 30))
		local from = V3(x, hh * r(0.42, 0.58), z)
		local to = from + V3(math.cos(a) * hh * 0.24, hh * 0.26, math.sin(a) * hh * 0.18)
		self:rod(from, to, 0.32, bark, M.Wood)
		table.insert(limbs, to)
	end
	local season = (o and o.season) or self.env.season or "summer"
	if season == "winter" then
		-- bare: thin twigs, and snow along the limbs
		for _, tip in limbs do
			self:rod(tip, tip + V3(r(-1.2, 1.2), r(1, 2), r(-0.6, 0.6)), 0.16, bark, M.Wood)
			self:blob(tip.X, tip.Y + 0.1, tip.Z, 1.4, 0.35, 1.0, P.snow, M.Snow)
		end
		self:blob(x, 0.15, z, 3.4, 0.7, 2.6, P.snow, M.Snow)
	else
		local tones = LEAVES[season] or LEAVES.summer
		local top = V3(x, hh * 0.84, z)
		self:blob(top.X, top.Y, top.Z, hh * 0.62, hh * 0.42, hh * 0.5, tones[1], M.Grass, { role = "foliage" })
		for i, tip in limbs do
			local s = hh * r(0.34, 0.44)
			self:blob(tip.X, tip.Y + 0.4, tip.Z, s * 1.2, s * 0.8, s, tones[(i % #tones) + 1], M.Grass, { role = "foliage" })
		end
		if season == "autumn" then
			-- leaves fallen round the foot of it
			self:cyl(x + 0.6, 0.05, z + 0.5, 4.6, 0.06, rgb(196, 110, 50), M.Grass)
		end
	end
	self:pop()
	return m
end

-- a low hedge or shrub
function B:bush(x: number, z: number, w: number, h: number?, color: any?)
	local c = col(color or rgb(62, 110, 60))
	if self.winter then
		c = mix(c, rgb(90, 100, 96), 0.4)
	end
	local hh = h or 2.2
	self:blob(x, hh * 0.45, z, w, hh, w * 0.7, c, M.Grass, { role = "shrub" })
	if self.winter then
		self:blob(x, hh * 0.85, z, w * 0.9, hh * 0.35, w * 0.6, P.snow, M.Snow)
	end
end

-- a snow drift (a bank pushed up by the kerb, a heap by a door)
function B:drift(x: number, z: number, w: number, d: number, h: number?)
	local hh = h or 1.6
	self:blob(x, hh * 0.3, z, w, hh, d, P.snow, M.Snow, { name = "Drift" })
	self:blob(x + w * 0.2, hh * 0.18, z + d * 0.18, w * 0.6, hh * 0.7, d * 0.7, P.snowShade, M.Snow, { name = "Drift" })
end

-- a concrete utility pole, its crossarm, a transformer, and wires running off along X
function B:utilityPole(x: number, z: number, wires: boolean?)
	local m = self:push("UtilityPole")
	self:cyl(x, 9, z, 0.9, 18, rgb(170, 168, 160), M.Concrete)
	self:box(x, 16.6, z, 5, 0.35, 0.35, rgb(64, 64, 68), M.Metal)
	self:cyl(x + 0.9, 13.4, z + 0.5, 1.2, 1.8, rgb(120, 124, 128), M.Metal)
	if wires ~= false then
		for _, dx in { -2, 0, 2 } do
			self:rod(V3(x + dx, 16.8, z), V3(x + dx - 40, 15.6, z - 4), 0.08, rgb(24, 24, 26), M.SmoothPlastic, { name = "Wire" })
			self:rod(V3(x + dx, 16.8, z), V3(x + dx + 40, 15.2, z + 2), 0.08, rgb(24, 24, 26), M.SmoothPlastic, { name = "Wire" })
		end
	end
	self:pop()
	return m
end

function B:bench(x: number, z: number, yaw: number?)
	local m = self:push("Bench")
	local base = CF(x, 0, z) * ANG(0, rad(yaw or 0), 0)
	self:at(base * CF(0, 1.5, 0), 5, 0.3, 1.5, P.woodLight, M.Wood, { role = "bench_park", name = "Seat" })
	self:at(base * CF(0, 2.6, 0.7), 5, 1.2, 0.2, P.woodLight, M.Wood, { cover = true })
	for _, s in { -2.1, 2.1 } do
		self:at(base * CF(s, 0.75, 0), 0.25, 1.5, 1.4, rgb(40, 42, 46), M.Metal, { cover = true })
	end
	if self.winter then
		self:at(base * CF(0, 1.75, 0), 4.8, 0.25, 1.3, P.snow, M.Snow)
	end
	self:pop()
	return m
end

function B:busStop(x: number, z: number)
	local m = self:push("BusStop")
	self:box(x, 7.2, z, 12, 0.4, 4.4, rgb(70, 76, 86), M.Metal, { role = "bus_shelter", name = "Shelter" })
	self:box(x, 3.6, z - 2, 11.6, 6.8, 0.15, rgb(170, 200, 220), M.Glass, { t = 0.55, cover = true })
	for _, dx in { -5.8, 5.8 } do
		self:box(x + dx, 3.6, z - 2, 0.3, 7.2, 0.3, rgb(60, 64, 70), M.Metal, { cover = true })
	end
	-- the lit ad at its end, the bench in it, the stop's sign
	self:box(x + 5.8, 3.6, z - 0.2, 0.3, 5, 3.4, if self.night then rgb(250, 236, 210) else rgb(232, 228, 214), if self.night then M.Neon else M.SmoothPlastic, { name = "Ad" })
	self:box(x - 1, 1.6, z - 1.3, 7, 0.3, 1.2, rgb(150, 156, 164), M.Metal)
	self:cyl(x - 7, 4, z + 1.5, 0.25, 8, rgb(60, 64, 70), M.Metal)
	self:box(x - 7, 7.7, z + 1.5, 1.8, 1.8, 0.2, rgb(40, 110, 210), M.SmoothPlastic, { name = "Sign" })
	if self.winter then
		self:box(x, 7.6, z, 11.8, 0.4, 4.2, P.snow, M.Snow)
	end
	self:pop()
	return m
end

function B:vending(x: number, z: number, color: any?)
	local m = self:push("Vending")
	local c = col(color or rgb(200, 40, 50))
	self:box(x, 3.1, z, 3.2, 6.2, 2.4, c, M.SmoothPlastic, { role = "vending_machine" })
	self:box(x - 0.3, 3.9, z + 1.22, 2.2, 3.2, 0.06, if self.night then rgb(240, 246, 255) else rgb(214, 226, 236), if self.night then M.Neon else M.SmoothPlastic, { cover = true, name = "Front" })
	for i = 0, 2 do
		self:box(x - 0.3, 2.9 + i * 1.05, z + 1.27, 2, 0.5, 0.05, ({ rgb(240, 90, 70), rgb(60, 170, 230), rgb(250, 200, 60) })[i + 1], M.SmoothPlastic, { cover = true })
	end
	self:pop()
	return m
end

function B:bin(x: number, z: number, color: any?)
	self:cyl(x, 1.25, z, 1.6, 2.5, col(color or rgb(46, 84, 64)), M.Metal, { role = "trash_bin" })
end
function B:hydrant(x: number, z: number)
	self:cyl(x, 1.1, z, 0.9, 2.2, rgb(200, 40, 34), M.SmoothPlastic, { role = "hydrant" })
	self:ball(x, 2.25, z, 0.95, rgb(200, 40, 34))
end
function B:cone(x: number, z: number)
	self:box(x, 0.08, z, 1.5, 0.16, 1.5, rgb(30, 30, 32), M.SmoothPlastic)
	self:cyl(x, 1.1, z, 0.9, 2, rgb(255, 110, 30), M.SmoothPlastic, { role = "traffic_cone" })
	self:cyl(x, 1.3, z, 0.95, 0.4, rgb(240, 240, 240), M.SmoothPlastic)
end
function B:planter(x: number, z: number, w: number)
	self:box(x, 0.9, z, w, 1.8, 2.4, rgb(120, 116, 110), M.Concrete, { role = "planter" })
	self:bush(x, z, w * 0.9, 1.6)
end

-- a building's front toward the camera, its face at z: a mass, a window band a floor, a shopfront
-- on the street: style "shop" (glass, an awning, a sign), "apartment" (balconies), "office"
-- (glass bands), "brick", "plain"
function B:facade(x: number, z: number, w: number, h: number, o: any?)
	local m = self:push("Building")
	local r = self.r
	o = o or {}
	local style = o.style or "shop"
	local wall = col(o.wall or rgb(196, 188, 176))
	local depth = o.depth or 10
	local look = if style == "office" then "facade_office" elseif style == "brick" then "facade_brick" elseif style == "apartment" then "facade_apartment" else "facade_shops"
	local mass = self:box(x, h / 2, z - depth / 2, w, h, depth, wall, if style == "brick" then M.Brick elseif style == "office" then M.Glass else M.Concrete, { role = look, name = "Mass" })
	mass:SetAttribute("WorldHost", true)
	local storey = o.storey or 4.6
	local first = if o.shop == false then 0.6 else 5.4
	-- the floors above: a band of glass each, and some lit after dark
	local floorY = first
	local f = 0
	-- (floors above what the banner sees are the bare mass: o.seen, the height the camera's top
	-- edge reaches at this depth)
	local seen = o.seen or self.seenTop or 14
	while floorY + storey <= h - 0.6 and f < 8 and floorY < seen do
		f += 1
		local gy = floorY + storey * 0.52
		if style == "office" then
			self:box(x, gy, z + 0.06, w - 0.6, storey * 0.62, 0.12, if self.night then rgb(36, 46, 66) else rgb(110, 140, 168), M.Glass, { cover = true })
		else
			local glassC = if self.night then rgb(34, 38, 52) else rgb(84, 100, 120)
			local n = math.max(1, math.floor((w - 1) / 3.2))
			local span = (w - 1.6) / n
			for i = 1, n do
				local wx = x - w / 2 + 0.8 + span * (i - 0.5)
				self:box(wx, gy, z + 0.06, span - 0.9, storey * 0.5, 0.1, glassC, M.Glass, { cover = true })
			end
			if style == "apartment" then
				-- a balcony slab and its rail along each floor
				self:box(x, floorY + 0.2, z + 0.7, w - 0.4, 0.35, 1.4, light(wall, 0.15), M.Concrete, { cover = true })
				self:box(x, floorY + 1.3, z + 1.35, w - 0.4, 0.12, 0.12, rgb(70, 74, 80), M.Metal, { cover = true })
			else
				self:box(x, floorY + storey * 0.2, z + 0.25, w - 0.4, 0.25, 0.5, light(wall, 0.2), M.Concrete, { cover = true })
			end
		end
		-- (lit rooms after dark: a few warm panes over the band)
		if self.night or self.dusk then
			local lit = if self.night then 0.55 else 0.25
			local n = math.max(1, math.floor(w / 3.4))
			for i = 1, n do
				if r() < lit then
					local wx = x - w / 2 + (i - 0.5) * (w / n)
					self:box(wx, gy, z + 0.14, math.min(2.2, w / n - 0.8), storey * 0.42, 0.06, LIT[math.floor(r() * #LIT) + 1], M.Neon, { name = "Window" })
				end
			end
		end
		floorY += storey
	end
	-- the roof line
	self:box(x, h + 0.3, z - depth / 2, w + 0.4, 0.6, depth + 0.4, dark(wall, 0.25), M.Concrete, { cover = true, name = "Cornice" })
	if self.winter then
		self:box(x, h + 0.75, z - depth / 2, w + 0.3, 0.35, depth + 0.3, P.snow, M.Snow)
	end
	-- the shopfront on the street
	if o.shop ~= false then
		local shopC = col(o.awning or ({ rgb(196, 64, 60), rgb(46, 120, 96), rgb(40, 96, 170), rgb(226, 160, 40), rgb(120, 70, 150) })[math.floor(r() * 5) + 1])
		local glow = self.night or self.dusk or o.open
		self:box(x, 2.3, z + 0.08, w - 1.6, 3.8, 0.12, if glow then rgb(255, 226, 170) else rgb(120, 140, 156), if glow then M.SmoothPlastic else M.Glass, { name = "ShopGlass" })
		if glow then
			-- the warm room behind the glass, and its edge lit
			self:box(x, 4.15, z + 0.16, w - 1.6, 0.14, 0.08, rgb(255, 240, 210), M.Neon, { name = "ShopLight" })
		end
		self:box(x + (w / 2 - 2.2), 2.1, z + 0.14, 1.8, 3.6, 0.1, rgb(48, 52, 58), M.Glass, { name = "Door" })
		-- the awning (a slope out over the pavement) and the sign board over it
		self:wedge(CF(x, 4.9, z + 1.2) * ANG(0, rad(180), 0), w - 1.2, 0.9, 2.4, shopC, M.Fabric, { role = "awning", turn = 0, name = "Awning" })
		if self.winter then
			self:wedge(CF(x, 5.45, z + 1.15) * ANG(0, rad(180), 0), w - 1.3, 0.5, 2.3, P.snow, M.Snow)
		end
		local signC = col(o.sign or dark(shopC, 0.35))
		self:box(x, 6.4, z + 0.3, w - 2, 1.3, 0.3, signC, M.SmoothPlastic, { name = "SignBoard" })
		-- the sign's words, as strokes of light (no text: a ViewportFrame draws none)
		local ink = if self.night then light(shopC, 0.6) else rgb(250, 248, 240)
		local n = math.max(2, math.floor((w - 3) / 2.4))
		for i = 1, n do
			if r() < 0.8 then
				self:box(x - (w - 3) / 2 + (i - 0.5) * ((w - 3) / n), 6.4, z + 0.48, 1.4, 0.7, 0.05, ink, if self.night then M.Neon else M.SmoothPlastic, { name = "Letter" })
			end
		end
	end
	self:pop()
	return m
end

-- a house: walls, a pitched roof (two slopes), a door, windows, and snow on the roof in winter
function B:house(x: number, z: number, w: number, h: number, o: any?)
	local m = self:push("House")
	o = o or {}
	local wall = col(o.wall or rgb(226, 216, 196))
	local roof = col(o.roof or rgb(64, 84, 110))
	local d = o.depth or 9
	self:box(x, h / 2, z - d / 2, w, h, d, wall, M.Concrete, { name = "Walls" })
	-- the roof: two slopes meeting at the ridge (wedges, back to back)
	local rh = o.roofH or w * 0.28
	local half = w / 2 + 0.6
	self:wedge(CF(x - half / 2, h + rh / 2, z - d / 2) * ANG(0, rad(90), 0), d + 1.2, rh, half, roof, M.Slate, { name = "Roof" })
	self:wedge(CF(x + half / 2, h + rh / 2, z - d / 2) * ANG(0, rad(-90), 0), d + 1.2, rh, half, roof, M.Slate, { name = "Roof" })
	if self.winter then
		self:wedge(CF(x - half / 2, h + rh / 2 + 0.35, z - d / 2) * ANG(0, rad(90), 0), d + 1.0, rh, half * 0.98, P.snow, M.Snow)
		self:wedge(CF(x + half / 2, h + rh / 2 + 0.35, z - d / 2) * ANG(0, rad(-90), 0), d + 1.0, rh, half * 0.98, P.snow, M.Snow)
	end
	-- the door, the windows (warm after dark), a step
	self:box(x + (o.doorX or 0), 2.1, z + 0.06, 2, 4.2, 0.12, col(o.door or rgb(110, 70, 48)), M.Wood, { name = "Door" })
	self:box(x + (o.doorX or 0), 0.15, z + 0.7, 3, 0.3, 1.4, rgb(150, 146, 140), M.Concrete)
	local glassC = if self.night or self.dusk then rgb(255, 210, 140) else rgb(100, 124, 146)
	for _, s in { -1, 1 } do
		local wx = x + s * w * 0.3
		if math.abs(wx - (x + (o.doorX or 0))) > 2 then
			self:box(wx, 3, z + 0.06, 2.4, 2, 0.12, glassC, if self.night then M.Neon else M.Glass, { name = "Window" })
			self:box(wx, 1.9, z + 0.2, 2.8, 0.2, 0.4, light(wall, 0.3), M.Concrete)
		end
	end
	if o.fence then
		for i = -3, 3 do
			self:box(x + i * (w / 6.5), 0.9, z + 3.5, 0.3, 1.8, 0.3, rgb(240, 238, 230), M.Wood)
		end
		self:box(x, 1.4, z + 3.5, w, 0.25, 0.2, rgb(240, 238, 230), M.Wood)
	end
	self:pop()
	return m
end

-- a block of far city: plain masses with a few lit windows, to close the view
function B:skyline(z: number, x0: number, x1: number, hMin: number, hMax: number, color: any?, base: number?)
	local y0 = base or 0
	local r = self.r
	local c = col(color or (if self.night then rgb(30, 32, 46) elseif self.dusk then rgb(86, 70, 92) else rgb(150, 162, 178)))
	local x = x0
	while x < x1 do
		local w = r(5, 10)
		local h = r(hMin, hMax)
		self:box(x + w / 2, y0 + h / 2, z, w, h, 4, mix(c, rgb(0, 0, 0), r(0, 0.15)), M.SmoothPlastic, { name = "Far" })
		if self.night then
			for _ = 1, 2 do
				local lo = math.max(2, 4.5 - y0)
				if r() < 0.7 and lo < h - 1 then
					self:box(x + r(1, w - 1), y0 + r(lo, h - 1), z + 2.05, 0.6, 0.6, 0.05, LIT[math.floor(r() * #LIT) + 1], M.Neon, { name = "FarWindow" })
				end
			end
		end
		x += w + r(0.2, 1.5)
	end
end

-- ── a Gate and its cordon ───────────────────────────────────────────────────

-- the Gate standing open: a ring of light round a dark heart, layered sheets of its colour, the
-- ground cracked round its foot, crystal spilled out of it
function B:gate(x: number, y: number, z: number, radius: number, look: any?)
	local m = self:push("Gate")
	local r = self.r
	look = look or {}
	local rim = col(look.rim or rgb(110, 170, 255))
	local swirl = col(look.swirl or rgb(40, 80, 200))
	-- the dark heart (dark: it doesn't glow)
	self:disc(x, y, z - 0.4, radius * 2, 0.3, dark(swirl, 0.82), M.Neon, { name = "GateHeart" })
	local function on(a: number, k: number, d: number): Vector3
		return V3(x + math.cos(a) * radius * k, y + math.sin(a) * radius * k, z + d)
	end
	-- its arms: strokes that run round and in to the middle, thinner and lighter as they go
	for i = 1, 5 do
		local a0 = i / 5 * math.pi * 2 + 0.4
		for j = 0, 4 do
			local u, v = j / 5, math.min(1, j / 5 + 0.26)
			self:stroke(on(a0 + u * 2.5, 0.93 - 0.78 * u, 0.02 + j * 0.03), on(a0 + v * 2.5, 0.93 - 0.78 * v, 0.02 + j * 0.03), radius * 0.17 * (1 - u * 0.7), 1, mix(swirl, light(rim, 0.35), u), { name = "GateArm" })
		end
	end
	-- its edge: a wheel of strokes with points that fly off it, and a thin bright one inside
	local n = 18
	for i = 1, n do
		local a = i / n * math.pi * 2
		local far = (i % 3 == 0 and 1.2) or (i % 3 == 1 and 1.09) or 1.02
		self:stroke(on(a, 0.98, 0.16), on(a + 0.62, far, 0.16), radius * 0.12, -1, rim, { name = "GateRim" })
		self:stroke(on(a + 0.1, 0.94, 0.22), on(a + 0.52, 0.93, 0.22), radius * 0.045, 1, light(rim, 0.7), { name = "GateRim" })
	end
	-- (and one small star where it all goes)
	for i = 1, 4 do
		local a = i / 4 * math.pi * 2 + 0.35
		local d = V3(math.cos(a), math.sin(a), 0) * radius * (if i % 2 == 0 then 0.24 else 0.4)
		for _, s in { -1, 1 } do
			self:stroke(V3(x, y, z + 0.3), V3(x, y, z + 0.3) + d, radius * 0.05, s, light(rim, 0.85), { name = "GateHeartStar" })
		end
	end
	self:pop()
	-- the road broken where it opened
	local foot = math.max(0.2, y - radius)
	if foot < 2.5 then
		for i = 1, 6 do
			local a = rad(r(0, 360))
			local d = r(radius * 0.5, radius * 1.3)
			self:box(x + math.cos(a) * d, 0.2, z + 2 + math.sin(a) * 2, r(1, 2.6), r(0.3, 0.8), r(0.8, 1.8), rgb(70, 70, 74), M.Concrete, { yaw = r(0, 90), roll = r(-12, 12), name = "Rubble" })
			local _ = i
		end
		self:box(x, 0.02, z + 2, radius * 1.8, 0.04, 2.6, rgb(24, 24, 28), M.Slate, { name = "Crack" })
	end
	return m
end

-- crystal: shards of mana in a cluster (Neon, each one small)
function B:crystals(x: number, z: number, n: number, color: any?, size: number?, y: number?)
	local r = self.r
	local s = size or 1
	local c = col(color or rgb(110, 210, 255))
	for _ = 1, n do
		local h = r(1, 2.6) * s
		-- (it comes to a point: two wedges, their tall backs together, one side of it lighter; the point is seen from
		-- the front, where a picture is looked at from)
		local cf = CF(x + r(-1.4, 1.4) * s, (y or 0) + h * 0.4, z + r(-1, 1) * s) * ANG(r(-0.45, 0.45), 1.57 + r(-0.6, 0.6), 0) * ANG(r(-0.4, 0.4), 0, 0)
		self:wedge(cf * CF(0, 0, -h * 0.1), h * 0.26, h, h * 0.2, c, M.Neon, { t = 0.08, name = "Crystal" })
		self:wedge(cf * CF(0, 0, h * 0.1) * ANG(0, math.pi, 0), h * 0.26, h, h * 0.2, light(c, 0.4), M.Neon, { t = 0.08, name = "Crystal" })
	end
	self:blob(x, (y or 0) + 0.15, z, 3.6 * s, 0.4, 2.6 * s, dark(c, 0.55), M.Slate)
end

-- a cordon: posts and the yellow tape between them
function B:cordon(points: { Vector3 })
	local m = self:push("Cordon")
	local prev = nil
	for _, at in points do
		self:box(at.X, 1.6, at.Z, 0.4, 3.2, 0.4, rgb(226, 228, 232), M.Metal, { role = "cordon_post" })
		self:box(at.X, 0.12, at.Z, 1.2, 0.24, 1.2, rgb(40, 40, 44), M.Metal, { cover = true })
		if prev then
			local a, b = V3(prev.X, 2.8, prev.Z), V3(at.X, 2.8, at.Z)
			local mid = (a + b) / 2 - V3(0, 0.25, 0)
			self:rod(a, mid, 0.22, P.tape, M.SmoothPlastic, { role = "cordon_belt" })
			self:rod(mid, b, 0.22, P.tape, M.SmoothPlastic, { role = "cordon_belt" })
		end
		prev = at
	end
	self:pop()
	return m
end

-- a striped barrier on its feet (white and red)
function B:barrier(x: number, z: number, w: number, yaw: number?)
	local m = self:push("Barrier")
	local base = CF(x, 0, z) * ANG(0, rad(yaw or 0), 0)
	self:at(base * CF(0, 2.4, 0), w, 0.9, 0.3, rgb(240, 240, 236), M.SmoothPlastic, { role = "barrier_panel" })
	local n = math.floor(w / 1.6)
	for i = 1, n, 2 do
		self:at(base * CF(-w / 2 + (i - 0.5) * (w / n), 2.4, 0.17), w / n, 0.9, 0.05, rgb(214, 44, 44), M.SmoothPlastic, { cover = true })
	end
	for _, s in { -1, 1 } do
		self:at(base * CF(s * (w / 2 - 0.4), 1.2, 0), 0.3, 2.4, 1.6, rgb(60, 62, 66), M.Metal, { cover = true })
	end
	self:pop()
	return m
end

-- a jersey barrier (a concrete block along X)
function B:jersey(x: number, z: number, w: number)
	self:box(x, 1.1, z, w, 2.2, 1.6, rgb(196, 194, 186), M.Concrete, { role = "barrier_jersey" })
	self:box(x, 0.35, z, w, 0.7, 2.2, rgb(186, 184, 176), M.Concrete, { cover = true })
end

-- a floodlight on a tripod, its head turned toward `at`
function B:floodlight(x: number, z: number, at: Vector3)
	local m = self:push("Floodlight")
	local top = V3(x, 8, z)
	for i = 0, 2 do
		local a = rad(i * 120 + 30)
		self:rod(top, V3(x + math.cos(a) * 1.6, 0, z + math.sin(a) * 1.6), 0.2, rgb(50, 52, 56), M.Metal)
	end
	local cf = CFrame.lookAt(top + V3(0, 0.6, 0), at)
	self:at(cf, 2.4, 1.6, 1, rgb(40, 42, 46), M.Metal)
	self:at(cf * CF(0, 0, -0.52), 2.1, 1.3, 0.08, rgb(255, 250, 230), M.Neon, { name = "Lens" })
	self:pop()
	return m
end

-- a portable sign on legs, its panel in a colour (the warning board, the queue's board)
function B:board(x: number, z: number, w: number, h: number, color: any, stripe: any?)
	local m = self:push("Board")
	self:box(x, 2.4 + h / 2, z, w, h, 0.25, col(color), M.SmoothPlastic, { role = "sign_frame" })
	if stripe then
		self:box(x, 2.4 + h * 0.75, z + 0.15, w * 0.8, h * 0.12, 0.05, col(stripe), M.SmoothPlastic)
		self:box(x, 2.4 + h * 0.45, z + 0.15, w * 0.6, h * 0.1, 0.05, col(stripe), M.SmoothPlastic)
	end
	for _, s in { -1, 1 } do
		self:box(x + s * (w / 2 - 0.3), 1.2 + h / 4, z, 0.2, 2.4 + h / 2, 0.2, rgb(60, 62, 66), M.Metal)
	end
	self:pop()
	return m
end

-- ── inside ──────────────────────────────────────────────────────────────────

-- a room: a floor, the back wall at z = back, the side walls angled in at the edges of the frame
function B:room(w: number, back: number, h: number, wall: any, floor: any, o: any?)
	o = o or {}
	local wc, fc = col(wall), col(floor)
	self:box(0, -0.5, back / 2 + 6, w, 1, -back + 14, fc, o.floorMat or M.WoodPlanks, { name = "Floor" })
	self:box(0, h / 2, back - 0.5, w, h, 1, wc, o.wallMat or M.SmoothPlastic, { name = "Wall" })
	-- skirting and a rail along the wall
	self:box(0, 0.35, back + 0.05, w, 0.7, 0.12, dark(wc, 0.35), M.Wood, { name = "Skirting" })
	if o.rail ~= false then
		self:box(0, h * 0.42, back + 0.05, w, 0.18, 0.1, dark(wc, 0.18), M.Wood, { name = "Rail" })
	end
	for _, s in { -1, 1 } do
		self:box(s * (w / 2), h / 2, back / 2 + 4, 1, h, -back + 8, dark(wc, 0.12), o.wallMat or M.SmoothPlastic, { name = "SideWall" })
	end
	if o.ceiling then
		self:box(0, h + 0.5, back / 2 + 4, w, 1, -back + 8, light(wc, 0.1), M.SmoothPlastic, { name = "Ceiling" })
	end
end

-- a window in the back wall, the sky of the hour behind it (a few city lights after dark)
function B:window(x: number, y: number, z: number, w: number, h: number, o: any?)
	local m = self:push("Window")
	local r = self.r
	local time = self.env.time or "day"
	local sky = if time == "night" then rgb(18, 22, 44) elseif time == "dusk" then rgb(226, 140, 110) elseif time == "dawn" then rgb(240, 200, 180) else rgb(170, 206, 236)
	if self.env.weather == "snow" and time ~= "night" then
		sky = rgb(214, 222, 232)
	elseif self.env.weather == "rain" and time ~= "night" then
		sky = rgb(130, 140, 154)
	end
	self:box(x, y, z + 0.02, w, h, 0.06, sky, M.SmoothPlastic, { name = "View" })
	-- the far city in the glass
	local cityC = if time == "night" then rgb(30, 32, 48) elseif time == "dusk" then rgb(110, 80, 96) else rgb(140, 156, 176)
	local x0 = x - w / 2 + 0.3
	while x0 < x + w / 2 - 0.6 do
		local bw = math.min(r(0.8, 1.8), x + w / 2 - 0.3 - x0)
		local bh = r(h * 0.15, h * 0.5)
		self:box(x0 + bw / 2, y - h / 2 + bh / 2, z + 0.05, bw, bh, 0.04, cityC, M.SmoothPlastic, { name = "ViewCity" })
		if time == "night" and r() < 0.7 then
			self:box(x0 + bw / 2, y - h / 2 + bh * 0.6, z + 0.08, 0.2, 0.2, 0.02, LIT[1], M.Neon, { name = "ViewLight" })
		end
		x0 += bw + 0.05
	end
	if self.snowing then
		for _ = 1, 6 do
			self:ball(r(x - w / 2, x + w / 2), r(y - h / 2, y + h / 2), z + 0.1, 0.14, rgb(250, 252, 255))
		end
	end
	-- the frame and its cross bars
	local fc = col((o and o.frame) or rgb(232, 230, 224))
	self:box(x, y + h / 2, z + 0.12, w + 0.4, 0.3, 0.2, fc)
	self:box(x, y - h / 2, z + 0.2, w + 0.6, 0.3, 0.5, fc)
	self:box(x - w / 2, y, z + 0.12, 0.3, h, 0.2, fc)
	self:box(x + w / 2, y, z + 0.12, 0.3, h, 0.2, fc)
	self:box(x, y, z + 0.12, 0.2, h, 0.16, fc)
	if not (o and o.noBar) then
		self:box(x, y + h * 0.1, z + 0.12, w, 0.16, 0.16, fc)
	end
	self:pop()
	return m
end

-- a desk with a chair: "school" (a small desk and its chair), "office" (a wide desk, a monitor,
-- an office chair); the chair on the +Z side unless o.chairBack
function B:desk(x: number, z: number, kind: string?, o: any?)
	local m = self:push("Desk")
	o = o or {}
	local top = col(o.top or (if kind == "office" then rgb(220, 214, 204) else rgb(196, 160, 112)))
	local frame = rgb(70, 74, 82)
	if kind == "office" then
		self:box(x, 2.6, z, 6.4, 0.25, 3.2, top, M.SmoothPlastic)
		for _, s in { -3, 3 } do
			self:box(x + s, 1.25, z, 0.25, 2.5, 3, frame, M.Metal)
		end
		self:box(x, 1.6, z - 1.4, 6, 1.8, 0.15, dark(top, 0.2), M.SmoothPlastic)
		-- the monitor, the keyboard, a mug
		local scr = if o.screen then col(o.screen) else rgb(70, 120, 180)
		self:box(x + (o.monX or 0), 4.0, z - 0.8, 2.8, 1.7, 0.15, rgb(30, 30, 34), M.SmoothPlastic)
		self:box(x + (o.monX or 0), 4.0, z - 0.72, 2.5, 1.45, 0.05, scr, M.Neon, { name = "Screen" })
		self:box(x + (o.monX or 0), 3.0, z - 0.8, 0.3, 0.8, 0.3, rgb(30, 30, 34))
		self:box(x + (o.monX or 0), 2.78, z + 0.3, 2.2, 0.1, 0.8, rgb(46, 48, 54))
		self:cyl(x + 2.2, 3.05, z + 0.4, 0.5, 0.65, o.mug or rgb(236, 236, 230))
		if not o.noChair then
			self:box(x, 1.7, z + 2.6, 2.4, 0.4, 2.2, rgb(40, 42, 48), M.Fabric)
			self:box(x, 3.3, z + 3.6, 2.4, 2.8, 0.35, rgb(40, 42, 48), M.Fabric)
			self:cyl(x, 0.85, z + 2.6, 0.3, 1.5, frame, M.Metal)
			self:box(x, 0.12, z + 2.6, 2.4, 0.2, 0.3, frame, M.Metal)
		end
	else
		self:box(x, 2.5, z, 3.4, 0.22, 2.4, top, M.Wood)
		self:box(x, 2.1, z, 3.2, 0.5, 2.2, rgb(150, 154, 160), M.Metal)
		for _, s in { -1.5, 1.5 } do
			self:box(x + s, 1.1, z, 0.2, 2.2, 0.2, frame, M.Metal)
		end
		if not o.noChair then
			local cz = if o.chairBack then z - 2.1 else z + 2.1
			self:box(x, 1.6, cz, 2.4, 0.2, 2, top, M.Wood)
			self:box(x, 2.9, cz + (if o.chairBack then -0.95 else 0.95), 2.4, 1.6, 0.18, top, M.Wood)
			for _, s in { -1, 1 } do
				self:box(x + s, 0.8, cz, 0.18, 1.6, 0.18, frame, M.Metal)
			end
		end
		if o.books then
			self:box(x - 0.6, 2.72, z + 0.2, 1.4, 0.22, 1, col(o.books), M.SmoothPlastic)
		end
	end
	self:pop()
	return m
end

-- a chair (facing yaw: 0 faces -Z, toward the wall)
function B:chair(x: number, z: number, yaw: number?, color: any?)
	local m = self:push("Chair")
	local c = col(color or rgb(150, 112, 74))
	local base = CF(x, 0, z) * ANG(0, rad(yaw or 0), 0)
	self:at(base * CF(0, 1.6, 0), 2.2, 0.22, 2.1, c, M.Wood)
	self:at(base * CF(0, 3.0, 1), 2.2, 2.6, 0.2, c, M.Wood)
	for _, s in { -0.95, 0.95 } do
		for _, t in { -0.9, 0.9 } do
			self:at(base * CF(s, 0.8, t), 0.18, 1.6, 0.18, dark(c, 0.3), M.Wood)
		end
	end
	self:pop()
	return m
end

-- a table: top and legs
function B:table(x: number, z: number, w: number, d: number, color: any?, h: number?)
	local m = self:push("Table")
	local c = col(color or rgb(176, 136, 96))
	local hh = h or 2.6
	self:box(x, hh, z, w, 0.25, d, c, M.Wood)
	for _, s in { -1, 1 } do
		for _, t in { -1, 1 } do
			self:box(x + s * (w / 2 - 0.3), hh / 2, z + t * (d / 2 - 0.3), 0.25, hh, 0.25, dark(c, 0.35), M.Wood)
		end
	end
	self:pop()
	return m
end

-- a plant in a pot
function B:plant(x: number, z: number, h: number?)
	local hh = h or 4
	self:cyl(x, 0.7, z, 1.6, 1.4, rgb(200, 190, 176), M.SmoothPlastic)
	self:blob(x, 1.4 + hh * 0.35, z, hh * 0.55, hh * 0.8, hh * 0.5, rgb(62, 120, 66), M.Grass)
	self:blob(x + 0.5, 1.4 + hh * 0.55, z + 0.2, hh * 0.4, hh * 0.5, hh * 0.35, rgb(82, 142, 76), M.Grass)
end

-- a shelf of books (or of jars, of boxes: o.goods colours)
function B:shelf(x: number, z: number, w: number, h: number, o: any?)
	local m = self:push("Shelf")
	local r = self.r
	o = o or {}
	local wood = col(o.wood or rgb(120, 86, 58))
	local d = o.depth or 1.6
	self:box(x, h / 2, z - d / 2 + 0.1, w, h, 0.2, dark(wood, 0.35), M.Wood)
	for _, s in { -1, 1 } do
		self:box(x + s * w / 2, h / 2, z, 0.3, h, d, wood, M.Wood)
	end
	local rows = o.rows or math.floor(h / 2)
	local goods = o.goods or { rgb(150, 50, 46), rgb(46, 84, 140), rgb(60, 120, 76), rgb(196, 160, 70), rgb(110, 70, 120), rgb(220, 210, 190) }
	for i = 0, rows - 1 do
		local y = 0.3 + i * (h / rows)
		self:box(x, y, z, w, 0.2, d, wood, M.Wood)
		-- three runs of books, of different heights and colours
		local x0 = x - w / 2 + 0.3
		for k = 1, 3 do
			local bw = (w - 0.6) / 3 - r(0, 0.5)
			local bh = (h / rows) * r(0.55, 0.8)
			self:box(x0 + bw / 2, y + 0.1 + bh / 2, z + 0.05, bw, bh, d * 0.75, goods[math.floor(r() * #goods) + 1], M.SmoothPlastic, { name = "Books" })
			x0 += (w - 0.6) / 3
			local _ = k
		end
	end
	self:box(x, h, z, w + 0.2, 0.25, d + 0.1, wood, M.Wood)
	self:pop()
	return m
end

-- a big display on the wall: its frame, its glow (dimmed: a sky-sized screen is a backdrop), and
-- what it shows as bars and blocks of colour
function B:screenWall(x: number, y: number, z: number, w: number, h: number, base: any, marks: { any }?)
	local m = self:push("Display")
	self:box(x, y, z, w + 0.5, h + 0.5, 0.3, rgb(20, 20, 24), M.SmoothPlastic)
	self:box(x, y, z + 0.17, w, h, 0.05, col(base), M.SmoothPlastic, { name = "Screen" })
	for _, mk in marks or {} do
		self:box(x + mk[1] * w, y + mk[2] * h, z + 0.22, mk[3] * w, mk[4] * h, 0.04, col(mk[5]), if mk[6] then M.Neon else M.SmoothPlastic)
	end
	self:pop()
	return m
end

-- the Hunter Association's mark: a ring, a shield-diamond in it, a star of light
function B:crest(x: number, y: number, z: number, size: number, color: any?, back: any?)
	local m = self:push("Crest")
	local c = col(color or rgb(214, 176, 92))
	self:disc(x, y, z, size, 0.2, col(back or rgb(24, 34, 70)), M.SmoothPlastic)
	self:disc(x, y, z + 0.06, size * 0.86, 0.2, c, M.Metal, { t = 0 })
	self:disc(x, y, z + 0.12, size * 0.74, 0.2, col(back or rgb(24, 34, 70)), M.SmoothPlastic)
	self:at(CF(x, y, z + 0.2) * ANG(0, 0, rad(45)), size * 0.38, size * 0.38, 0.2, c, M.Metal)
	self:at(CF(x, y, z + 0.28) * ANG(0, 0, rad(45)), size * 0.16, size * 0.16, 0.1, rgb(140, 210, 255), M.Neon)
	self:pop()
	return m
end

-- a hanging banner (cloth, a rod, a trim, a mark on it)
function B:banner(x: number, y: number, z: number, w: number, h: number, color: any, trim: any?, mark: any?)
	local m = self:push("Banner")
	local c = col(color)
	self:box(x, y + h / 2 + 0.2, z, w + 0.8, 0.25, 0.25, rgb(70, 60, 50), M.Wood, { role = "banner_pole" })
	self:box(x, y, z, w, h, 0.12, c, M.Fabric, { role = "banner_cloth" })
	if trim then
		self:box(x, y - h / 2 + 0.3, z + 0.08, w, 0.25, 0.05, col(trim), M.Fabric)
		self:box(x, y + h / 2 - 0.3, z + 0.08, w, 0.18, 0.05, col(trim), M.Fabric)
	end
	if mark then
		self:at(CF(x, y + h * 0.08, z + 0.1) * ANG(0, 0, rad(45)), w * 0.32, w * 0.32, 0.05, col(mark), M.Fabric)
	end
	self:pop()
	return m
end

-- a market stall: a counter, posts, a striped canopy, goods in crates, a lamp under it
function B:stall(x: number, z: number, w: number, canopy: any, goods: { any }?)
	local m = self:push("Stall")
	local r = self.r
	local c = col(canopy)
	self:box(x, 1.5, z, w, 3, 2.6, rgb(120, 92, 66), M.WoodPlanks, { role = "crate" })
	for _, s in { -1, 1 } do
		self:box(x + s * (w / 2 - 0.2), 3.8, z - 1.2, 0.3, 7.6, 0.3, rgb(70, 60, 52), M.Metal)
	end
	-- the canopy: stripes in two colours, sloping toward the front
	local n = math.max(2, math.floor(w / 1.8))
	for i = 1, n do
		local sx = x - w / 2 + (i - 0.5) * (w / n)
		self:wedge(CF(sx, 7.6, z + 0.3) * ANG(0, rad(180), 0), w / n + 0.02, 1.2, 4, if i % 2 == 0 then c else rgb(244, 240, 230), M.Fabric)
	end
	if self.winter then
		self:wedge(CF(x, 8.25, z + 0.25) * ANG(0, rad(180), 0), w, 0.5, 3.9, P.snow, M.Snow)
	end
	-- the goods: rows of fruit (balls) and crates of greens
	local list = goods or { rgb(240, 120, 40), rgb(220, 50, 50), rgb(250, 210, 60), rgb(110, 180, 70) }
	local k = math.floor(w / 2.2)
	for i = 1, k do
		local gx = x - w / 2 + (i - 0.5) * (w / k)
		self:box(gx, 3.25, z + 0.6, w / k - 0.3, 0.5, 1.3, rgb(170, 130, 84), M.WoodPlanks)
		self:blob(gx, 3.65, z + 0.6, w / k - 0.5, 0.6, 1.1, list[(i - 1) % #list + 1], M.SmoothPlastic, { name = "Goods" })
	end
	self:box(x, 6.3, z - 0.2, 0.6, 0.6, 0.6, if self.night or self.dusk then rgb(255, 220, 150) else rgb(240, 236, 220), if self.night or self.dusk then M.Neon else M.SmoothPlastic, { name = "Bulb" })
	local _ = r
	self:pop()
	return m
end

-- a railing along X between x0 and x1 at z
function B:railing(x0: number, x1: number, z: number, h: number?, color: any?)
	local m = self:push("Railing")
	local hh = h or 3.4
	local c = col(color or rgb(90, 96, 104))
	self:box((x0 + x1) / 2, hh, z, x1 - x0, 0.25, 0.25, c, M.Metal)
	self:box((x0 + x1) / 2, hh * 0.5, z, x1 - x0, 0.15, 0.15, c, M.Metal)
	local x = x0
	while x <= x1 + 0.01 do
		self:box(x, hh / 2, z, 0.18, hh, 0.18, c, M.Metal)
		x += 3.2
	end
	self:pop()
	return m
end

-- dungeon rock: a mass of it, slabs of stone leaning together (angular, as the walked dungeons'
-- rock is: DungeonBuilder's masses), a lighter face where the light catches it
function B:rock(x: number, z: number, w: number, h: number, color: any, o: any?)
	local r = self.r
	local c = col(color)
	local mat = (o and o.mat) or M.Slate
	self:at(CF(x, h * 0.45, z) * ANG(r(-0.12, 0.12), r(-0.5, 0.5), r(-0.18, 0.18)), w, h, w * 0.8, c, mat, { role = if o and o.role == false then nil else "rock_mass" })
	self:at(CF(x + w * r(-0.3, 0.3), h * 0.28, z + w * 0.3) * ANG(r(-0.2, 0.2), r(0, 1.5), r(-0.3, 0.3)), w * 0.6, h * 0.55, w * 0.5, light(c, 0.12), mat)
	if h > 9 then
		self:at(CF(x + w * r(-0.2, 0.2), h * 0.85, z + w * 0.15) * ANG(r(-0.2, 0.2), r(0, 1.5), r(-0.4, 0.4)), w * 0.55, h * 0.4, w * 0.45, dark(c, 0.12), mat)
	end
end
-- a spire of rock (a stalagmite: two wedges back to back, a point at the top), or from above (a
-- stalactite) with o.hang
function B:spire(x: number, z: number, h: number, color: any, o: any?)
	local c = col(color)
	local hang = o and o.hang
	local w = h * 0.36
	local base = if hang then (o.top or 16) else 0
	local cy = if hang then base - h / 2 else h / 2
	local flip = if hang then ANG(math.pi, 0, 0) else CFrame.identity
	-- (its ridge runs toward the camera: the point shows as a point)
	local spin = ANG(0, math.pi / 2 + self.r(-0.3, 0.3), 0)
	-- (a wedge is tall at its back, +Z: the two tall backs meet in the middle)
	self:wedge(CF(x, cy, z) * spin * flip * CF(0, 0, -w / 4), w, h, w / 2, c, M.Slate, { role = if hang then "stalactite" else "rock_spire" })
	self:wedge(CF(x, cy, z) * spin * flip * CF(0, 0, w / 4) * ANG(0, math.pi, 0), w, h, w / 2, dark(c, 0.15), M.Slate)
end

-- a brazier: a stand, a bowl and its fire (small Neon flames)
function B:brazier(x: number, z: number, color: any?, h: number?)
	local m = self:push("Brazier")
	local hh = h or 3.4
	local c = col(color or rgb(255, 150, 60))
	self:cyl(x, hh / 2, z, 0.5, hh, rgb(54, 50, 48), M.Metal, { role = "brazier" })
	self:cyl(x, hh + 0.3, z, 2, 0.6, rgb(64, 58, 54), M.Metal, { cover = true })
	self:fire(x, hh + 0.5, z, 1.9, 2.3, c, light(c, 0.6))
	self:pop()
	return m
end

-- motes of mana hanging in the air (small, faint)
function B:motes(n: number, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: any?)
	local r = self.r
	local c = col(color or rgb(140, 200, 255))
	local out = {}
	for _ = 1, n do
		local d = r(0.12, 0.32)
		table.insert(out, self:ball(r(x0, x1), r(y0, y1), r(z0, z1), d, c, M.Neon, { t = r(0.1, 0.45), name = "Mote" }))
	end
	return out
end

-- a rack of weapons on a wall (a sword, a spear, a bow, an axe as shapes)
function B:weaponRack(x: number, z: number, w: number)
	local m = self:push("WeaponRack")
	self:box(x, 3.4, z, w, 0.3, 0.6, rgb(96, 70, 48), M.Wood, { role = "weapon_rack" })
	self:box(x, 0.6, z, w, 0.3, 0.6, rgb(96, 70, 48), M.Wood, { cover = true })
	for _, s in { -1, 1 } do
		self:box(x + s * w / 2, 2.1, z, 0.3, 4.2, 0.6, rgb(96, 70, 48), M.Wood, { cover = true })
	end
	local steel = rgb(190, 196, 206)
	local n = math.floor(w / 1.4)
	for i = 1, n do
		local wx = x - w / 2 + (i - 0.5) * (w / n)
		local kind = i % 3
		if kind == 0 then
			self:box(wx, 2.6, z + 0.35, 0.25, 4.2, 0.1, steel, M.Metal)
			self:box(wx, 1.0, z + 0.35, 0.8, 0.2, 0.12, rgb(120, 90, 50), M.Metal)
		elseif kind == 1 then
			self:box(wx, 2.6, z + 0.35, 0.15, 5, 0.15, rgb(110, 80, 54), M.Wood)
			self:box(wx, 5.3, z + 0.35, 0.35, 0.9, 0.08, steel, M.Metal)
		else
			self:box(wx, 2.4, z + 0.35, 0.16, 4, 0.16, rgb(110, 80, 54), M.Wood)
			self:box(wx + 0.4, 3.9, z + 0.35, 0.9, 1, 0.1, steel, M.Metal)
		end
	end
	self:pop()
	return m
end

-- ── the end of every build: the neon rule over all of it ────────────────────
function Props.finish(b: any): number
	local n = 0
	for _, d in b.root:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			if NeonRule and d.Material == M.Neon then
				pcall(NeonRule.fit, d)
			end
		end
	end
	return n
end

return Props
