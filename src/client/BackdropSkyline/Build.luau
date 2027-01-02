--[[
	THE SKYLINE, BUILT (BitLeveling, ORIGINAL): the permanent city behind the life sim, out of
	plain parts (it reads as a city with or without the Blender kit). Everything is anchored,
	client-only and untouchable; what changes with the hour (windows, lamps, signs, aviation lights,
	the river's reflections, snow on the peaks) goes in a registry that BackdropSkyline's looks
	flip. Budgets (part counts per tier) are smaller on a phone ("lite").

		local B = Build.new(frame, lite, seed)
		B:city(folder)       -- the ground, the river, the mountains, every building, the landmarks,
		                     -- the bridges, the cars, the subway and what flies
		B.reg                -- windows, glows, blinkers, reflections, snow, crowns, cars, ...
	Its helpers (part, wedge, at...) build the streamed sets too (Sets.luau).
]]

local Plan = require(script.Parent:WaitForChild("Plan"))

local Build = {}
Build.__index = Build

local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
-- (a shaft of light is a Beam, soft at both ends: client/FxShipped)
local function wear(p: BasePart)
	pcall(function()
		(require(script.Parent.Parent:FindFirstChild("FxShipped") :: any) :: any).wear(p)
	end)
end

-- ── palettes ────────────────────────────────────────────────────────────────
local GLASS = { rgb(58, 78, 104), rgb(70, 86, 100), rgb(44, 62, 76), rgb(92, 106, 120), rgb(52, 64, 88), rgb(106, 118, 128), rgb(64, 92, 110) }
local WALLS = { rgb(176, 168, 152), rgb(206, 204, 196), rgb(132, 134, 138), rgb(150, 104, 84), rgb(186, 162, 128), rgb(150, 166, 178), rgb(218, 208, 186), rgb(112, 118, 126), rgb(168, 150, 136) }
local SLABS = { rgb(228, 224, 212), rgb(214, 208, 194), rgb(236, 232, 224), rgb(204, 202, 198) }
local TRIMS = { rgb(60, 140, 150), rgb(84, 150, 92), rgb(70, 110, 180), rgb(220, 130, 60), rgb(150, 70, 70), rgb(90, 90, 160) }
local LIT = { rgb(255, 214, 150), rgb(255, 200, 128), rgb(255, 226, 176), rgb(206, 224, 255), rgb(236, 238, 250), rgb(255, 214, 150), rgb(255, 190, 120) }
local LED = { rgb(90, 200, 255), rgb(255, 110, 190), rgb(140, 255, 210), rgb(255, 255, 255), rgb(160, 140, 255), rgb(255, 196, 90) }
local SIGNS = { rgb(255, 70, 90), rgb(80, 230, 170), rgb(90, 170, 255), rgb(255, 200, 70), rgb(240, 120, 255), rgb(255, 140, 60) }
Build.LIT, Build.LED, Build.SIGNS, Build.WALLS, Build.GLASS = LIT, LED, SIGNS, WALLS, GLASS
local CAR_COLORS = { rgb(236, 236, 236), rgb(200, 204, 208), rgb(30, 32, 36), rgb(40, 60, 110), rgb(150, 30, 34), rgb(230, 140, 40), rgb(236, 236, 236), rgb(120, 124, 130) }
local HEAD, TAIL = rgb(255, 244, 222), rgb(255, 46, 36)
local LAMP = rgb(255, 206, 140)
local AVIATION = rgb(255, 40, 36)
-- (the hills are far away: pale and blue with the air between, the farther the paler. The haze of the
-- Atmosphere isn't enough by itself: in Roblox they stood there as dark blobs)
local ROCK = { rgb(132, 146, 168), rgb(142, 154, 174), rgb(124, 138, 162) }
local FOREST = { rgb(90, 112, 118), rgb(98, 120, 122), rgb(84, 106, 116) }

-- the budgets: how many of each kind of building, the cars, what flies
Build.BUDGET = {
	full = { towers = 70, mids = 250, lows = 380, slabs = 46, cars = 1, lamps = 260, reflections = 90, birds = 12, helis = 3, drones = 6, island = 10, floors = 11 },
	lite = { towers = 31, mids = 68, lows = 56, slabs = 14, cars = 0.45, lamps = 0, reflections = 0, birds = 6, helis = 2, drones = 3, island = 7, floors = 5 },
}

function Build.new(frame: CFrame, lite: boolean, seed: number?): any
	local self = setmetatable({}, Build)
	self.frame = frame
	self.lite = lite
	self.budget = if lite then Build.BUDGET.lite else Build.BUDGET.full
	self.rng = Random.new(seed or 1131)
	self.made = 0
	self.reg = {
		windows = {}, -- { p, r, lit, day, dayMat }: lit by the share of the hour
		glows = {}, -- { p, on, off, offMat, onT, offT }: Neon after dark, plain by day
		blinkers = {}, -- aviation lights (red, blinking after dark)
		reflections = {}, -- the lights' streaks on the river after dark
		snow = {}, -- the peaks' snow (in a snowy year)
		crowns = {}, -- { p, guild, on, off }: a guild's crown (lit once it's founded)
		assoc = {}, -- the Association's own lights and marks (dark before the Gates)
		mana = {}, -- the mana crystals' glow
		lamps = {}, -- street lights (warm, or blue mana lamps)
		cars = {}, -- { p, lane, t, speed, head }
		lanes = {},
		helis = {},
		drones = {},
		birds = {},
		train = {},
		beams = {}, -- searchlights
		billboards = {}, -- the big screens' labels
		ground = {}, -- what gets wet in the rain
	}
	local t = Instance.new("Part")
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.CanTouch = false
	t.CastShadow = false
	t.TopSurface = Enum.SurfaceType.Smooth
	t.BottomSurface = Enum.SurfaceType.Smooth
	t.Material = M.SmoothPlastic
	self.template = t
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = false
	w.CanQuery = false
	w.CanTouch = false
	w.CastShadow = false
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Material = M.SmoothPlastic
	self.wedgeTemplate = w
	return self
end

-- a point / a frame in the skyline's own studs
function Build:at(x: number, y: number, z: number, yaw: number?): CFrame
	if yaw and yaw ~= 0 then
		return self.frame * CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
	end
	return self.frame * CFrame.new(x, y, z)
end
function Build:point(x: number, y: number, z: number): Vector3
	return self.frame:PointToWorldSpace(V(x, y, z))
end

function Build:tick()
	self.made += 1
	if self.made % 400 == 0 then
		task.wait()
	end
end

-- a part: props may set Name, Transparency, Reflectance, Shape
function Build:part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, props: any?): BasePart
	local p = self.template:Clone()
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if mat then
		p.Material = mat
	end
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	self:tick()
	return p
end
function Build:wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, props: any?): BasePart
	local p = self.wedgeTemplate:Clone()
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if mat then
		p.Material = mat
	end
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	self:tick()
	return p
end
function Build:ball(parent: Instance, d: number, cf: CFrame, color: Color3, mat: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, V(d, d, d), cf, color, mat, props)
	p.Shape = Enum.PartType.Ball
	return p
end
-- a cylinder standing up (Roblox's run along X)
function Build:column(parent: Instance, d: number, h: number, cf: CFrame, color: Color3, mat: Enum.Material?, props: any?): BasePart
	local p = self:part(parent, V(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end
function Build:folder(name: string, parent: Instance?): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- what changes with the hour
function Build:window(p: BasePart, lit: Color3?, chance: number?)
	-- (a near set's windows glow softer: soft = see-through when lit)
	local c = lit or LIT[self.rng:NextInteger(1, #LIT)]
	table.insert(self.reg.windows, { p = p, r = self.rng:NextNumber() * (chance or 1), lit = if self.softWindows then c:Lerp(rgb(70, 46, 30), 0.45) else c, day = p.Color, dayMat = p.Material, onT = if self.softWindows then 0.62 else 0, offT = p.Transparency })
	return p
end
function Build:glow(p: BasePart, on: Color3, onT: number?, kind: string?)
	table.insert(self.reg.glows, { p = p, on = on, off = p.Color, offMat = p.Material, onT = onT or 0, offT = p.Transparency, kind = kind })
	return p
end
function Build:blinker(p: BasePart)
	table.insert(self.reg.blinkers, { p = p, phase = self.rng:NextNumber() * 2 })
	p.Transparency = 1
	return p
end
function Build:lamp(parent: Instance, x: number, y: number, z: number, size: number?)
	local p = self:part(parent, V(1, 1, 1) * (size or 1.6), self:at(x, y, z), rgb(70, 70, 74), M.SmoothPlastic, { Name = "Lamp" })
	table.insert(self.reg.lamps, p)
	return p
end
-- a light's glints on the river (after dark): short marks lying along the ripples, smaller and
-- fainter away from the bank. (One long bright line each looked like a stray stick in the water:
-- a part can't turn to whoever looks, and a real reflection always does)
function Build:reflection(parent: Instance, x: number, z: number, len: number, width: number, color: Color3)
	local n = if self.lite then 3 else 5
	local toBank = if z < 0 then -1 else 1
	for i = 1, n do
		if #self.reg.reflections >= self.budget.reflections then
			return
		end
		local k = (i - 1) / n
		local at = z + toBank * len * (0.42 - k * 0.8) + self.rng:NextNumber(-4, 4)
		local p = self:part(parent, V(math.clamp(width, 5, 16) * (1.3 - k) * self.rng:NextNumber(0.8, 1.2), 0.2, 1.3), self:at(x + self.rng:NextNumber(-3, 3), -0.4, at), color, M.Neon, { Name = "Reflection", Transparency = 1 })
		table.insert(self.reg.reflections, { p = p, t = 0.36 + k * 0.4 })
	end
end
function Build:text(p: BasePart, face: Enum.NormalId, text: string, color: Color3, bg: Color3?, res: Vector2?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.LightInfluence = 0.2
	g.Brightness = 1.5
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = res or Vector2.new(400, 100)
	g.ResetOnSpawn = false
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = if bg then 0 else 1
	l.BackgroundColor3 = bg or Color3.new(0, 0, 0)
	l.BorderSizePixel = 0
	l.Text = text
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.Parent = g
	g.Parent = p
	return l
end

-- ── the height of the city at a point ──────────────────────────────────────
function Build.height(x: number, z: number): number
	local h = 0
	for _, c in Plan.CORES do
		local d = math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) / c.r
		if d < 1 then
			h = math.max(h, c.h * (1 - d * d) ^ 1.4)
		end
	end
	-- the riverside rows are taller than the blocks behind them; it falls away toward the hills
	local river = math.abs(z)
	local base = 34 + 40 * math.exp(-((river - 380) / 260) ^ 2) - math.clamp((river - 1600) / 40, 0, 22)
	return math.max(h, base)
end

local function inRect(x: number, z: number, r: { number }): boolean
	return x >= r[1] and x <= r[2] and z >= r[3] and z <= r[4]
end
-- where no block goes: the landmarks, the hill, the sets, the sea, the parks, the bridges' ends
function Build.free(x: number, z: number, pad: number?): boolean
	pad = pad or 0
	local a = Plan.ASSOC
	if math.abs(x - a.x) < 120 + pad and z > a.z - 90 - pad and z < a.z + 140 + pad then
		return false
	end
	for _, g in Plan.GUILDS do
		if math.abs(x - g.x) < g.w + 34 + pad and math.abs(z - g.z) < g.w + 34 + pad then
			return false
		end
	end
	local h = Plan.HILL
	if math.sqrt((x - h.x) ^ 2 + (z - h.z) ^ 2) < h.r * 0.78 + pad then
		return false
	end
	local m = Plan.MANA_PLANT
	if math.abs(x - m.x) < 130 + pad and math.abs(z - m.z) < 110 + pad then
		return false
	end
	if x < Plan.SEA_X + 200 and math.abs(z) < 1500 then
		return false
	end
	for name, s in Plan.SETS do
		local r = if name == "street" then { s.x - 70, s.x + 70, s.z - 200, s.z + 170 } elseif name == "rooftop" then { s.x - 60, s.x + 200, s.z - 200, s.z + 70 } elseif name == "harbour" then { s.x - 420, s.x + 420, s.z - 140, s.z + 300 } elseif name == "playground" then { s.x - 60, s.x + 60, s.z - 40, s.z + 90 } else { s.x - 60, s.x + 60, s.z - 60, s.z + 60 }
		if name ~= "window" and name ~= "pad" and name ~= "hill" and inRect(x, z, { r[1] - pad, r[2] + pad, r[3] - pad, r[4] + pad }) then
			return false
		end
	end
	for _, b in Plan.BRIDGES do
		if math.abs(x - b.x) < 50 + pad and math.abs(z) < 420 + pad then
			return false
		end
	end
	return math.abs(z) > 290 + pad
end

-- ── the ground, the river, the sea, the island ─────────────────────────────
function Build:ground(f: Instance)
	local dark = rgb(84, 88, 98) -- (it lies in every building's shade: darker than this is a black hole on the screen)
	-- the banks, in tiles no wider than Roblox allows (2048)
	local tiles = {
		-- x0, x1, z0, z1
		{ Plan.SEA_X, 6200, -5400, -270 },
		{ Plan.SEA_X, 6200, 270, 3800 },
		{ -7800, Plan.SEA_X, -5400, -1500 },
		{ -7800, Plan.SEA_X, 1500, 3800 },
	}
	for _, t in tiles do
		local nx = math.ceil((t[2] - t[1]) / 2000)
		local nz = math.ceil((t[4] - t[3]) / 2000)
		local sx, sz = (t[2] - t[1]) / nx, (t[4] - t[3]) / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local cx, cz = t[1] + sx * (i + 0.5), t[3] + sz * (j + 0.5)
				self:part(f, V(sx + 1, 4, sz + 1), self:at(cx, -2, cz), dark, M.Concrete, { Name = "Ground" })
			end
		end
	end
	-- the river and the sea it opens into
	local water = rgb(52, 84, 116)
	local function waterTile(x0: number, x1: number, z0: number, z1: number)
		local nx = math.ceil((x1 - x0) / 2000)
		local nz = math.ceil((z1 - z0) / 2000)
		local sx, sz = (x1 - x0) / nx, (z1 - z0) / nz
		for i = 0, nx - 1 do
			for j = 0, nz - 1 do
				local p = self:part(f, V(sx + 1, 2, sz + 1), self:at(x0 + sx * (i + 0.5), -1.6, z0 + sz * (j + 0.5)), water, M.SmoothPlastic, { Name = "Water", Reflectance = 0.2 })
				table.insert(self.reg.ground, p)
			end
		end
	end
	waterTile(Plan.SEA_X, 6200, -272, 272)
	waterTile(-7800, Plan.SEA_X, -1500, 1500)
	-- the embankments: a green strip and a riverside road on each side
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			local x0 = Plan.SEA_X + i * (6200 - Plan.SEA_X) / 6
			local len = (6200 - Plan.SEA_X) / 6
			self:part(f, V(len + 1, 1.2, 50), self:at(x0 + len / 2, -0.2, side * 215), rgb(84, 118, 78), M.Grass, { Name = "Park" })
			local road = self:part(f, V(len + 1, 1.2, 22), self:at(x0 + len / 2, 0, side * 252), rgb(34, 36, 40), M.Asphalt, { Name = "Expressway" })
			table.insert(self.reg.ground, road)
			-- its lamps
			local every = if self.lite then 260 else 150
			for k = 0, math.floor(len / every) - 1 do
				self:lamp(f, x0 + k * every + 40, 9, side * 240, 1.4)
			end
		end
		-- the stone edge of the bank
		for i = 0, 5 do
			local x0 = Plan.SEA_X + i * (6200 - Plan.SEA_X) / 6
			local len = (6200 - Plan.SEA_X) / 6
			self:part(f, V(len + 1, 3, 4), self:at(x0 + len / 2, -0.5, side * 191), rgb(120, 120, 116), M.Concrete, { Name = "Embankment" })
		end
	end
	-- the island: a long green bank with trees
	local I = Plan.ISLAND
	self:part(f, V(I.w - I.d, 3, I.d), self:at(I.x, 0, I.z), rgb(88, 124, 80), M.Grass, { Name = "Island" })
	for _, s in { -1, 1 } do
		self:column(f, I.d, 3, self:at(I.x + s * (I.w - I.d) / 2, 0, I.z), rgb(88, 124, 80), M.Grass, { Name = "Island" })
	end
	-- (a grove: crowns close together, sunk in the bank, each a little lower than the one before)
	for k = 1, self.budget.island do
		local d = self.rng:NextNumber(15, 24)
		self:ball(f, d, self:at(I.x - 60 + (k - self.budget.island / 2) * 13, d * 0.24, I.z + self.rng:NextNumber(-16, 16)), rgb(78, 116, 74):Lerp(rgb(104, 138, 84), self.rng:NextNumber()), M.LeafyGrass, { Name = "Tree" })
	end
	for k = -2, 2 do
		self:lamp(f, I.x + k * 76, 6, I.z + I.d * 0.4, 1.8)
	end
end

-- the avenues between the blocks: asphalt, with the evening's traffic as two thin lines of light,
-- white one way and red the other (the lines of cars of a city seen from above)
function Build:streets(f: Instance)
	local folder = self:folder("Streets", f)
	local road = rgb(58, 62, 72)
	local function street(x0: number, z0: number, x1: number, z1: number)
		local along = math.abs(x1 - x0) > math.abs(z1 - z0)
		local len = if along then math.abs(x1 - x0) else math.abs(z1 - z0)
		local cf = self:at((x0 + x1) / 2, 0.15, (z0 + z1) / 2, if along then math.pi / 2 else 0)
		table.insert(self.reg.ground, self:part(folder, V(15, 0.3, len), cf, road, M.Asphalt, { Name = "Road" }))
		self:glow(self:part(folder, V(1.1, 0.3, len), cf * CFrame.new(-3, 0.15, 0), road, M.Asphalt, { Name = "Lights" }), rgb(255, 210, 150), 0.25, "traffic")
		self:glow(self:part(folder, V(0.9, 0.3, len), cf * CFrame.new(3, 0.15, 0), road, M.Asphalt, { Name = "Lights" }), rgb(230, 70, 50), 0.35, "traffic")
	end
	-- (the blocks stand on a grid of 112: Build:blocks)
	for _, k in if self.lite then { -7.5, -4.5, -1.5, 3.5, 6.5, 10.5 } else { -14.5, -11.5, -7.5, -4.5, -1.5, 3.5, 6.5, 10.5, 14.5 } do
		street(k * 112, -272, k * 112, -1500)
		if math.abs(k * 112 + 950) > 420 then
			street(k * 112, 272, k * 112, 1300)
		end
	end
	for _, z in { -336, -560, -896 } do
		street(-1900, z, 1900, z)
	end
	street(-560, 448, 1900, 448)
end

-- ── the mountains: a far range of rounded granite masses, forested hills before it ──
-- (Seoul's mountains are domes of rock and forest, not alpine teeth: big balls sunk in the
-- ground make their round shoulders, overlapping into a ridge; the haze layers them)
-- a dome whose top stands h high (d: the ball's size; the wider, the gentler)
function Build:dome(f: Instance, x: number, z: number, h: number, d: number, color: Color3, mat: Enum.Material, snowy: boolean?): BasePart
	d = math.min(2040, d)
	local p = self:ball(f, d, self:at(x, h - d / 2, z), color, mat, { Name = "Range" })
	if snowy then
		-- a snowy year whitens it (BackdropSkyline flips these)
		table.insert(self.reg.snow, { p = p, color = color, mat = mat })
	end
	return p
end
-- a bare granite crown on a summit: two wedges back to back, the ridge running away from the
-- city so both faces catch the light differently
function Build:crown(f: Instance, x: number, z: number, y: number, h: number, w: number, color: Color3)
	local cf = self:at(x, y, z, math.rad(self.rng:NextNumber(-20, 20)))
	self:wedge(f, V(w * 0.9, h, w / 2), cf * CFrame.new(0, h / 2, -w / 4), color, M.Rock, { Name = "Crag" })
	self:wedge(f, V(w * 0.9, h, w / 2), cf * CFrame.new(0, h / 2, w / 4) * CFrame.Angles(0, math.pi, 0), color, M.Rock, { Name = "Crag" })
end
function Build:mountains(f: Instance)
	local rng = self.rng
	-- the far range behind the city (the skyline view's horizon): the tallest behind downtown
	local n = if self.lite then 14 else 24
	for i = 1, n do
		local x = -6400 + (i - 0.5) * 12800 / n + rng:NextNumber(-160, 160)
		local z = -3700 - rng:NextNumber(0, 900)
		local centre = 1 - math.min(1, math.abs(x - 200) / 5400)
		local h = 330 + centre * 430 + rng:NextNumber(-60, 150)
		local rock = ROCK[rng:NextInteger(1, #ROCK)]
		self:dome(f, x, z, h, rng:NextNumber(1500, 2040), rock, M.SmoothPlastic, true)
		-- a shoulder beside it, lower
		if not self.lite or i % 2 == 0 then
			self:dome(f, x + rng:NextNumber(-420, 420), z + rng:NextNumber(150, 400), h * rng:NextNumber(0.55, 0.8), rng:NextNumber(1100, 1600), rock:Lerp(FOREST[1], 0.35), M.SmoothPlastic, true)
		end
		if not self.lite and h > 640 and rng:NextNumber() < 0.55 then
			self:crown(f, x + rng:NextNumber(-60, 60), z + 80, h - 30, rng:NextNumber(60, 110), rng:NextNumber(120, 200), rock:Lerp(rgb(150, 150, 146), 0.4))
		end
	end
	-- forested hills before them: lower, darker, nearer
	local m = if self.lite then 10 else 18
	for i = 1, m do
		local x = -5600 + (i - 0.5) * 11200 / m + rng:NextNumber(-200, 200)
		local z = -2850 - rng:NextNumber(0, 450)
		self:dome(f, x, z, rng:NextNumber(150, 300), rng:NextNumber(1000, 1700), FOREST[rng:NextInteger(1, #FOREST)], M.SmoothPlastic, false)
	end
	-- the hills round the south and the far banks (seen from the bridges and from above)
	for i = 1, (if self.lite then 6 else 10) do
		local a = (i / 10) * math.pi
		local x = math.cos(a) * 4300
		local z = 3300 + math.sin(a) * 500
		self:dome(f, x, z, rng:NextNumber(260, 420), rng:NextNumber(1500, 2040), FOREST[rng:NextInteger(1, #FOREST)]:Lerp(ROCK[1], 0.4), M.SmoothPlastic, false)
	end
	for _, x in { 5300, -6600 } do
		self:dome(f, x, -900, rng:NextNumber(400, 520), 2040, ROCK[1], M.SmoothPlastic, true)
	end
end

-- ── buildings ───────────────────────────────────────────────────────────────
-- how much wider than its building a ring of windows is (half of it a side). From seven hundred studs off a
-- quarter stud can't be told from the wall behind it, and the wall cut slivers out of every lit floor
local OUT = 2
-- THE WINDOWS. No picture, no mesh: nothing to load. A floor is a dark ring of glass round the whole
-- building; a lit room is a box that goes right through it, so it is seen on both faces; and the piers,
-- thin boxes through the building as well, stand before them all and cut every band into windows. One
-- part draws on two faces or four, so a tower with some hundred windows is about fifteen parts.
-- fine = false (far, or behind others): two plain bands, two rooms.
function Build:floors(f: Instance, base: CFrame, w: number, d: number, h: number, n: number, opts: any?)
	local o = opts or {}
	local rng = self.rng
	local spandrel = o.spandrel or rgb(36, 44, 56)
	local fine = o.fine ~= false
	local high = o.bandH or (if h > 140 then 4.4 else 3.6)
	local rows = math.max(2, math.floor((h - 8) / (high * 2.1)))
	local pitch = (h - 8) / rows
	local cols = if self.lite then 4 else math.clamp(math.floor(w / 8), 3, 7)
	local deep = if self.lite then 2 else math.clamp(math.floor(d / 8), 3, 5)
	-- (which floors: spread up the building, never the same twice)
	local free = {}
	for i = 1, rows do
		free[i] = i
	end
	local function floor(): number?
		if #free == 0 then
			return nil
		end
		return 5 + (table.remove(free, rng:NextInteger(1, #free)) :: number - 0.5) * pitch
	end
	local bands = if fine then math.max(1, math.floor(n * 0.5)) else 1
	for _ = 1, bands do
		local y = floor()
		if y then
			self:window(self:part(f, V(w + OUT, high, d + OUT), base * CFrame.new(0, y, 0), spandrel, M.SmoothPlastic, { Name = "Floor" }), nil, 1)
		end
	end
	-- the rooms: one to three windows wide, each in a light of its own
	local rooms = if fine then n else 1
	for i = 1, rooms do
		local y = floor()
		if not y then
			break
		end
		local front = i % 4 ~= 0
		local m = if front then cols else deep
		local k = rng:NextInteger(1, math.max(1, m - 1))
		local first = rng:NextInteger(0, m - k)
		local cell = (if front then w else d) / m
		local off = (first + k / 2) * cell - (if front then w else d) / 2
		local p = self:part(f, if front then V(k * cell, high, d + OUT) else V(w + OUT, high, k * cell), base * CFrame.new(if front then off else 0, y, if front then 0 else off), spandrel, M.SmoothPlastic, { Name = "Room" })
		self:window(p, LIT[rng:NextInteger(1, #LIT)]:Lerp(rgb(92, 66, 48), rng:NextNumber(0, 0.5)), o.chance or 0.72)
	end
	if fine then
		local pier = o.pier or spandrel
		for i = 1, cols - 1 do
			self:part(f, V(if self.lite then 2.2 else 1.5, h - 1, d + OUT * 1.9), base * CFrame.new((i / cols - 0.5) * w, (h - 1) / 2, 0), pier, M.SmoothPlastic, { Name = "Pier" })
		end
		for i = 1, deep - 1 do
			self:part(f, V(w + OUT * 1.9, h - 1, if self.lite then 2.2 else 1.5), base * CFrame.new(0, (h - 1) / 2, (i / deep - 0.5) * d), pier, M.SmoothPlastic, { Name = "Pier" })
		end
	end
end

-- a tower: glass, floors, and a top of its own (flat, stepped, slanted, a spire or an LED ring)
local TOPS = { "flat", "step", "slant", "spire", "ring", "step", "ring" }
function Build:tower(f: Instance, x: number, z: number, w: number, d: number, h: number, opts: any?): BasePart
	local o = opts or {}
	local rng = self.rng
	local base = self:at(x, 0, z, o.yaw)
	local glass = o.color or GLASS[rng:NextInteger(1, #GLASS)]
	local mass = self:part(f, V(w, h, d), base * CFrame.new(0, h / 2, 0), glass, M.Glass, { Name = "Tower", Reflectance = 0.22 })
	self:floors(f, base, w, d, h, self.budget.floors, { spandrel = glass:Lerp(rgb(16, 20, 30), 0.55), pier = glass:Lerp(rgb(150, 160, 176), 0.12), fine = o.fine })
	local top = o.top or TOPS[rng:NextInteger(1, #TOPS)]
	local frame = rgb(150, 156, 164)
	local led = o.led or LED[rng:NextInteger(1, #LED)]
	local peakY = h
	if top == "flat" then
		self:part(f, V(w + OUT * 2, 3, d + OUT * 2), base * CFrame.new(0, h + 1.5, 0), frame, M.Metal, { Name = "Parapet" })
		if not self.lite then
			self:part(f, V(w * 0.4, 8, d * 0.4), base * CFrame.new(w * 0.15, h + 6, -d * 0.1), rgb(120, 124, 130), M.Metal, { Name = "Plant" })
		end
		peakY = h + 10
	elseif top == "step" then
		local h1, h2 = h * 0.07, h * 0.05
		self:part(f, V(w * 0.76, h1, d * 0.76), base * CFrame.new(0, h + h1 / 2, 0), glass, M.Glass, { Name = "Step", Reflectance = 0.22 })
		self:part(f, V(w * 0.5, h2, d * 0.5), base * CFrame.new(0, h + h1 + h2 / 2, 0), glass, M.Glass, { Name = "Step", Reflectance = 0.22 })
		self:glow(self:part(f, V(w * 0.76 + OUT, 1.6, d * 0.76 + OUT), base * CFrame.new(0, h + h1 - 1, 0), frame, M.Metal, { Name = "Crown" }), led)
		peakY = h + h1 + h2
	elseif top == "slant" then
		self:wedge(f, V(w, h * 0.14, d), base * CFrame.new(0, h + h * 0.07, 0) * CFrame.Angles(0, if rng:NextNumber() < 0.5 then 0 else math.pi, 0), glass, M.Glass, { Name = "Slant", Reflectance = 0.22 })
		self:glow(self:part(f, V(w + OUT, 1.4, d + OUT), base * CFrame.new(0, h + 0.7, 0), frame, M.Metal, { Name = "Crown" }), led)
		peakY = h + h * 0.14
	elseif top == "spire" then
		self:part(f, V(w * 0.6, 6, d * 0.6), base * CFrame.new(0, h + 3, 0), frame, M.Metal, { Name = "Cap" })
		self:column(f, 2.2, h * 0.22, base * CFrame.new(0, h + 6 + h * 0.11, 0), rgb(190, 194, 200), M.Metal, { Name = "Spire" })
		peakY = h + 6 + h * 0.22
	else
		-- an LED ring a little under the roof
		self:glow(self:part(f, V(w + OUT * 2.3, 3.2, d + OUT * 2.3), base * CFrame.new(0, h - 6, 0), frame, M.Metal, { Name = "Crown" }), led)
		self:part(f, V(w + OUT * 2, 2, d + OUT * 2), base * CFrame.new(0, h + 1, 0), frame, M.Metal, { Name = "Parapet" })
		peakY = h + 2
	end
	-- the red light on top (after dark)
	if h > 120 then
		self:blinker(self:part(f, V(2.4, 2.4, 2.4), base * CFrame.new(0, peakY + 1.5, 0), AVIATION, M.Neon, { Name = "Aviation" }))
	end
	-- a vertical LED edge on some (after dark)
	if not self.lite and rng:NextNumber() < 0.3 then
		for _, s in { -1, 1 } do
			self:glow(self:part(f, V(0.8, h * 0.9, 0.8), base * CFrame.new(s * w / 2, h * 0.47, d / 2), frame, M.Metal, { Name = "Edge" }), led, 0.1)
		end
	end
	-- its lights on the river, when it stands on the bank
	if math.abs(z) < 900 then
		self:reflection(f, x, math.sign(z) * 130, 120, w * 0.4, LIT[1])
	end
	mass:SetAttribute("Top", peakY)
	return mass
end

-- a mid-rise block: walls, a few lit floors, a parapet, and on some a rooftop sign or tank
function Build:midrise(f: Instance, x: number, z: number, w: number, d: number, h: number, opts: any?)
	local o = opts or {}
	local rng = self.rng
	local base = self:at(x, 0, z, o.yaw)
	local wall = o.color or WALLS[rng:NextInteger(1, #WALLS)]
	self:part(f, V(w, h, d), base * CFrame.new(0, h / 2, 0), wall, M.Concrete, { Name = "Block" })
	local n = math.clamp(math.floor(h / 16), 2, if self.lite then 4 else 6)
	self:floors(f, base, w, d, h, n, { spandrel = wall:Lerp(rgb(30, 36, 46), 0.72), pier = wall:Lerp(rgb(0, 0, 0), 0.1), fine = o.fine })
	self:part(f, V(w + OUT * 2, 1.6, d + OUT * 2), base * CFrame.new(0, h + 0.4, 0), wall:Lerp(rgb(0, 0, 0), 0.25), M.Concrete, { Name = "Parapet" })
	local roll = rng:NextNumber()
	if roll < 0.22 and not self.lite then
		-- a rooftop sign: a board on two legs, lit after dark (Seoul's skyline is full of them)
		local bw = math.min(w * 0.8, 26)
		local board = self:part(f, V(bw, 6, 0.8), base * CFrame.new(0, h + 7, d * 0.3), rgb(40, 44, 52), M.SmoothPlastic, { Name = "RoofSign" })
		self:glow(board, SIGNS[rng:NextInteger(1, #SIGNS)])
		for _, s in { -1, 1 } do
			self:part(f, V(0.6, 4, 0.6), base * CFrame.new(s * bw * 0.35, h + 2.4, d * 0.3), rgb(60, 62, 66), M.Metal, { Name = "Leg" })
		end
	elseif roll < (if self.lite then 0.3 else 0.42) then
		self:part(f, V(math.min(8, w * 0.3), 6, math.min(8, d * 0.3)), base * CFrame.new(rng:NextNumber(-w / 4, w / 4), h + 3.6, rng:NextNumber(-d / 4, d / 4)), rgb(150, 150, 154), M.Metal, { Name = "Tank" })
	end
	if h > 110 then
		self:blinker(self:part(f, V(2, 2, 2), base * CFrame.new(w * 0.4, h + 2.4, 0), AVIATION, M.Neon, { Name = "Aviation" }))
	end
end

-- a low block: walls and its shops' light at the street
function Build:lowrise(f: Instance, x: number, z: number, w: number, d: number, h: number, opts: any?)
	local o = opts or {}
	local rng = self.rng
	local base = self:at(x, 0, z, o.yaw)
	local wall = WALLS[rng:NextInteger(1, #WALLS)]
	self:part(f, V(w, h, d), base * CFrame.new(0, h / 2, 0), wall, M.Concrete, { Name = "Low" })
	if rng:NextNumber() < 0.65 then
		local p = self:part(f, V(w + OUT, 2.6, d + OUT), base * CFrame.new(0, 3, 0), wall:Lerp(rgb(30, 34, 40), 0.6), M.SmoothPlastic, { Name = "Shops" })
		-- (near the south bank's roofs, where the camera stands: its one floor of homes over them)
		if h > 12 and z > 0 and z < 900 and math.abs(x) < 1250 then
			self:window(self:part(f, V(w * rng:NextNumber(0.4, 0.8), 3.4, d + OUT), base * CFrame.new(rng:NextNumber(-0.08, 0.08) * w, h - 5, 0), wall:Lerp(rgb(30, 36, 46), 0.72), M.SmoothPlastic, { Name = "Room" }), nil, 0.8)
		end
		self:window(p, if rng:NextNumber() < 0.3 then SIGNS[rng:NextInteger(1, #SIGNS)] else LIT[1], 0.9)
	end
end

-- an apartment slab, the way Korean estates stand: long, pale, numbered, balconies lit in rows
function Build:slab(f: Instance, x: number, z: number, w: number, h: number, number: number, opts: any?)
	local o = opts or {}
	local rng = self.rng
	local d = 18
	local base = self:at(x, 0, z, o.yaw)
	local wall = SLABS[rng:NextInteger(1, #SLABS)]
	local trim = o.trim or TRIMS[rng:NextInteger(1, #TRIMS)]
	local mass = self:part(f, V(w, h, d), base * CFrame.new(0, h / 2, 0), wall, M.SmoothPlastic, { Name = "Slab" })
	-- the balconies: a row every two floors, each in two halves lit (or not) on their own
	local rows = math.clamp(math.floor(h / 12), 3, if self.lite then 4 else 8)
	for i = 1, rows do
		local y = 6 + (i - 0.5) * (h - 10) / rows
		-- (a lite city: one piece a row, as wide as the homes that are in)
		local long = if self.lite then rng:NextNumber(0.35, 0.94) else 0.47
		for s = if self.lite then 1 else -1, 1, 2 do
			local p = self:part(f, V(w * long, 2.6, 0.6), base * CFrame.new(if self.lite then rng:NextNumber(-0.5, 0.5) * (0.94 - long) * w else s * w * 0.245, y, d / 2 + OUT * 0.6), rgb(70, 78, 90), M.SmoothPlastic, { Name = "Balcony" })
			self:window(p, LIT[rng:NextInteger(1, 3)])
		end
	end
	-- the roof: the lift's housing and the estate's colour stripe
	self:part(f, V(w * 0.18, 7, d * 0.6), base * CFrame.new(-w * 0.2, h + 3.5, 0), wall:Lerp(rgb(0, 0, 0), 0.15), M.SmoothPlastic, { Name = "Housing" })
	self:part(f, V(w + OUT * 2.3, 3, d + OUT * 2.3), base * CFrame.new(0, h - 2, 0), trim, M.SmoothPlastic, { Name = "Trim" })
	-- its number, big on the end wall
	if o.label then
		local plate = self:part(f, V(0.3, 12, 12), base * CFrame.new(w / 2 + OUT * 1.2, h - 14, 0), wall, M.SmoothPlastic, { Name = "Number", Transparency = 0.99 })
		self:text(plate, Enum.NormalId.Right, tostring(number), trim, nil, Vector2.new(200, 200))
	end
	return mass
end

-- ── the blocks of the city, chosen within the budget ───────────────────────
function Build:blocks(f: Instance)
	local rng = self.rng
	local cands = { towers = {}, mids = {}, lows = {} }
	local STEP = 112
	for gx = -30, 30 do
		for gz = -24, 23 do
			local x = gx * STEP + rng:NextNumber(-10, 10)
			local z = gz * STEP + 56 + rng:NextNumber(-10, 10)
			if not Build.free(x, z, 10) then
				continue
			end
			local h = Build.height(x, z) * rng:NextNumber(0.75, 1.15)
			local far = math.max(math.abs(x) / 3300, if z < 0 then -z / 2700 else z / 2500)
			if far > 1 then
				continue
			end
			-- what's seen most (near the river and the middle) is kept first
			local seen = 1 - far * 0.7 + (if math.abs(z) < 700 then 0.3 else 0) + rng:NextNumber(0, 0.25)
			if h >= 165 then
				table.insert(cands.towers, { x = x, z = z, h = h, score = h / 100 + seen })
			elseif h >= 58 then
				table.insert(cands.mids, { x = x, z = z, h = h, score = seen + h / 300 })
			else
				table.insert(cands.lows, { x = x, z = z, h = h, score = seen })
			end
		end
	end
	local function keep(list: { any }, n: number): { any }
		table.sort(list, function(a, b)
			return a.score > b.score
		end)
		local out = {}
		for i = 1, math.min(n, #list) do
			out[i] = list[i]
		end
		return out
	end
	local towersF, midsF, lowsF = self:folder("Towers", f), self:folder("Mid", f), self:folder("Low", f)
	for _, c in keep(cands.towers, self.budget.towers) do
		local w = rng:NextNumber(30, 52)
		self:tower(towersF, c.x, c.z, w, w * rng:NextNumber(0.7, 1.1), math.min(c.h, 400), { yaw = math.rad(rng:NextInteger(-1, 1) * rng:NextNumber(0, 12)), fine = not self.lite or c.z > -1000 })
	end
	-- (towers that didn't make the cut stand as mid-rises; mid lots make one or two)
	local mids = keep(cands.mids, self.budget.mids)
	local made = 0
	for _, c in mids do
		if made >= self.budget.mids then
			break
		end
		-- (the front rows on both banks have all their windows; those behind them a few)
		local o = { fine = not self.lite or math.abs(c.z) < 780 and math.abs(c.x) < 1250 }
		local two = c.h < 110 and rng:NextNumber() < 0.5
		if two then
			for _, s in { -1, 1 } do
				self:midrise(midsF, c.x + s * 24, c.z + rng:NextNumber(-12, 12), rng:NextNumber(30, 42), rng:NextNumber(30, 60), c.h * rng:NextNumber(0.7, 1.05), o)
				made += 1
			end
		else
			self:midrise(midsF, c.x, c.z, rng:NextNumber(40, 64), rng:NextNumber(36, 64), c.h, o)
			made += 1
		end
	end
	for _, c in keep(cands.lows, self.budget.lows) do
		self:lowrise(lowsF, c.x, c.z, rng:NextNumber(30, 62), rng:NextNumber(30, 60), rng:NextNumber(10, math.max(14, c.h * 0.8)))
	end
	-- the streets' lamps through it all: rows down the avenues (the carpet of lights at night)
	local lampsF = self:folder("Lamps", f)
	local left = self.budget.lamps
	for gz = -22, 21 do
		for gx = -29, 29 do
			if left <= 0 then
				break
			end
			if (gx + gz) % 3 == 0 then
				local x, z = gx * STEP, gz * STEP
				if math.abs(z) > 300 and math.abs(z) < 2600 and math.abs(x) < 3200 and Build.free(x, z, -20) and rng:NextNumber() < 0.42 then
					self:lamp(lampsF, x, 7, z, 1.8)
					left -= 1
				end
			end
		end
	end
end

-- the apartment estates: rows of slabs (the riverside walls of them, and the inland estates)
local ESTATES = {
	-- x0, x1, z0, z1, rows, yaw (degrees), height
	{ -2700, -1750, 330, 640, 3, 0, 82 },
	{ -700, -120, 700, 1120, 4, 0, 70 },
	{ 900, 1560, 900, 1320, 4, 0, 74 },
	{ 1900, 2900, 330, 600, 3, 0, 86 },
	{ -1250, -820, -330, -560, 2, 0, 76 },
	{ 2600, 3200, -330, -620, 2, 0, 70 },
	{ -2400, -1900, 1300, 1750, 3, 12, 64 },
}
function Build:estates(f: Instance)
	local rng = self.rng
	local folder = self:folder("Estates", f)
	local n = 0
	local number = 101
	for ei, e in ESTATES do
		if self.lite and ei > 5 then
			break
		end
		local x0, x1, z0, z1, rows, yaw, h = e[1], e[2], e[3], e[4], e[5], e[6], e[7]
		local trim = TRIMS[(ei % #TRIMS) + 1]
		for r = 0, rows - 1 do
			local z = z0 + (r + 0.5) * (z1 - z0) / rows
			local x = x0 + 50
			while x < x1 - 50 and n < self.budget.slabs do
				local w = rng:NextNumber(78, 100)
				if Build.free(x, z, -30) then
					self:slab(folder, x, z, w, h * rng:NextNumber(0.85, 1.12), number, { yaw = math.rad(yaw), trim = trim, label = not self.lite and (math.abs(z) < 800) })
					n += 1
					number += 1
				end
				x += w + rng:NextNumber(26, 40)
			end
		end
		number = (math.floor(number / 100) + 1) * 100 + 1
	end
end

-- ── the landmarks ───────────────────────────────────────────────────────────
-- the Hunter Association's tower: the tallest in the city, blue light up its corners, a crest,
-- a crystal in its crown, searchlights at night; its plaza faces the river
function Build:association(f: Instance)
	local a = Plan.ASSOC
	local folder = self:folder("Association", f)
	local base = self:at(a.x, 0, a.z)
	local glass = rgb(40, 56, 80)
	local blue = rgb(70, 140, 255)
	local steel = rgb(176, 184, 196)
	-- the podium and the shaft
	self:part(folder, V(a.w * 2.1, 26, a.d * 2.2), base * CFrame.new(0, 13, 0), rgb(196, 200, 206), M.Concrete, { Name = "Podium" })
	self:window(self:part(folder, V(a.w * 2.1 + OUT, 3, a.d * 2.2 + OUT), base * CFrame.new(0, 10, 0), rgb(54, 64, 78), M.SmoothPlastic, { Name = "Floor" }), rgb(220, 236, 255), 0.2)
	local shaft = self:part(folder, V(a.w, a.h, a.d), base * CFrame.new(0, a.h / 2, 0), glass, M.Glass, { Name = "Shaft", Reflectance = 0.26 })
	shaft:SetAttribute("Top", a.h + 120)
	self:floors(folder, base, a.w, a.d, a.h, if self.lite then 11 else 16, { spandrel = rgb(20, 28, 46), pier = rgb(52, 70, 100) })
	-- the mullions on its face (a curtain wall's grid)
	if not self.lite then
		for k = -2, 2 do
			self:part(folder, V(0.9, a.h - 30, 0.9), base * CFrame.new(k * a.w / 6, a.h / 2 + 15, a.d / 2 + OUT), steel, M.Metal, { Name = "Mullion" })
		end
	end
	-- the corners: blue light all the way up (after dark), steel by day
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local p = self:part(folder, V(2.4, a.h - 20, 2.4), base * CFrame.new(sx * a.w / 2, a.h / 2 + 10, sz * a.d / 2), steel, M.Metal, { Name = "Fin" })
			table.insert(self.reg.assoc, { p = p, on = blue, off = steel, offMat = M.Metal })
		end
	end
	-- the crown: two setbacks, a lit band, a cage with the crystal, a mast
	local y = a.h
	self:part(folder, V(a.w * 0.8, 34, a.d * 0.8), base * CFrame.new(0, y + 17, 0), glass, M.Glass, { Name = "Setback", Reflectance = 0.26 })
	local band = self:part(folder, V(a.w * 0.8 + OUT, 4, a.d * 0.8 + OUT), base * CFrame.new(0, y + 30, 0), steel, M.Metal, { Name = "CrownBand" })
	table.insert(self.reg.assoc, { p = band, on = blue, off = steel, offMat = M.Metal })
	self:part(folder, V(a.w * 0.56, 26, a.d * 0.56), base * CFrame.new(0, y + 47, 0), glass, M.Glass, { Name = "Setback", Reflectance = 0.26 })
	-- the cage's four posts and the crystal turning in it (BackdropSkyline turns it)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			self:part(folder, V(1.6, 30, 1.6), base * CFrame.new(sx * a.w * 0.24, y + 75, sz * a.d * 0.24), steel, M.Metal, { Name = "Cage" })
		end
	end
	local crystal = self:part(folder, V(14, 14, 14), base * CFrame.new(0, y + 76, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), rgb(150, 220, 255), M.Glass, { Name = "Crystal", Transparency = 0.15, Reflectance = 0.3 })
	table.insert(self.reg.mana, { p = crystal, on = rgb(120, 220, 255), off = rgb(150, 220, 255), offMat = M.Glass, offT = 0.15 })
	self.reg.crystal = crystal
	self.reg.crystalAt = base * CFrame.new(0, y + 76, 0)
	self:column(folder, 3, 60, base * CFrame.new(0, y + 120, 0), steel, M.Metal, { Name = "Mast" })
	self:blinker(self:part(folder, V(3, 3, 3), base * CFrame.new(0, y + 152, 0), AVIATION, M.Neon, { Name = "Aviation" }))
	-- the crest high on the river face: a ring (a Gate) round a four-pointed star, on navy
	local cy = a.h - 60
	local face = base * CFrame.new(0, cy, a.d / 2 + OUT)
	local navy = rgb(16, 26, 54)
	local plate = self:part(folder, V(34, 34, 0.8), face, navy, M.SmoothPlastic, { Name = "CrestPlate" })
	table.insert(self.reg.assoc, { p = plate, on = navy, off = navy, offMat = M.SmoothPlastic, crest = true })
	local ring = self:column(folder, 28, 0.6, face * CFrame.new(0, 0, 0.5) * CFrame.Angles(math.rad(90), 0, 0), rgb(200, 210, 230), M.Metal, { Name = "CrestRing" })
	table.insert(self.reg.assoc, { p = ring, on = rgb(110, 180, 255), off = rgb(200, 210, 230), offMat = M.Metal, crest = true })
	self:column(folder, 22, 0.7, face * CFrame.new(0, 0, 0.7) * CFrame.Angles(math.rad(90), 0, 0), navy, M.SmoothPlastic, { Name = "CrestInner" })
	for _, r in { 0, 90 } do
		local star = self:part(folder, V(2.2, 18, 0.5), face * CFrame.new(0, 0, 1.1) * CFrame.Angles(0, 0, math.rad(r)), rgb(236, 240, 248), M.SmoothPlastic, { Name = "CrestStar" })
		table.insert(self.reg.assoc, { p = star, on = rgb(230, 244, 255), off = rgb(236, 240, 248), offMat = M.SmoothPlastic, crest = true })
	end
	-- its name over the podium's river face
	local sign = self:part(folder, V(64, 6, 0.6), base * CFrame.new(0, 21, a.d * 1.1 + OUT), rgb(240, 244, 255), M.SmoothPlastic, { Name = "AssocSign" })
	self:text(sign, Enum.NormalId.Back, "HUNTER ASSOCIATION", rgb(28, 70, 160), rgb(240, 244, 255), Vector2.new(640, 60))
	table.insert(self.reg.assoc, { p = sign, on = rgb(240, 244, 255), off = rgb(240, 244, 255), offMat = M.SmoothPlastic, crest = true })
	-- searchlights from the roof, up at the sky (after dark)
	for _, s in { -1, 1 } do
		local beam = self:column(folder, 7, 900, base * CFrame.new(s * 18, y + 500, 0), rgb(180, 210, 255), M.Neon, { Name = "Searchlight", Transparency = 1 })
		wear(beam)
		table.insert(self.reg.beams, { p = beam, root = base * CFrame.new(s * 18, y + 50, 0), side = s, len = 900, phase = if s > 0 then 0 else 2.2 })
	end
	for i = 1, 6 do
		local lx = a.x + (i - 3.5) * 32
		self:reflection(folder, lx, -150, 160, 3, blue)
	end
end

-- the Guild Quarter: six towers, each crowned in its guild's colour (once the guild exists),
-- its crest high on the river face, a light down its front
function Build:guilds(f: Instance)
	local folder = self:folder("Guilds", f)
	for _, g in Plan.GUILDS do
		local gm = self:folder("Guild_" .. g.id, folder)
		local color = rgb(g.color[1], g.color[2], g.color[3])
		local dark = rgb(g.dark[1], g.dark[2], g.dark[3])
		local glass = dark:Lerp(rgb(60, 70, 84), 0.55)
		local base = self:at(g.x, 0, g.z)
		local w, d, h = g.w, g.w * 0.9, g.h
		self:part(gm, V(w, h, d), base * CFrame.new(0, h / 2, 0), glass, M.Glass, { Name = "Tower", Reflectance = 0.24 })
		self:floors(gm, base, w, d, h, if self.lite then 7 else 10, { spandrel = dark, pier = glass:Lerp(rgb(150, 160, 176), 0.1) })
		local function crown(p: BasePart)
			table.insert(self.reg.crowns, { p = p, guild = g.id, founded = g.founded, on = color, off = rgb(150, 156, 164), offMat = M.Metal })
			return p
		end
		-- the crown, by the crest's shape
		local steel = rgb(150, 156, 164)
		if g.crest == "shield" then
			self:part(gm, V(w * 0.8, 24, d * 0.8), base * CFrame.new(0, h + 12, 0), glass, M.Glass, { Name = "Upper", Reflectance = 0.24 })
			crown(self:wedge(gm, V(w * 0.8, 30, d * 0.4), base * CFrame.new(0, h + 39, -d * 0.2), steel, M.Metal, { Name = "Crown" }))
			crown(self:wedge(gm, V(w * 0.8, 30, d * 0.4), base * CFrame.new(0, h + 39, d * 0.2) * CFrame.Angles(0, math.pi, 0), steel, M.Metal, { Name = "Crown" }))
		elseif g.crest == "diamond" then
			crown(self:part(gm, V(w * 0.62, w * 0.62, w * 0.62), base * CFrame.new(0, h + w * 0.3, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), steel, M.Metal, { Name = "Crown" }))
		elseif g.crest == "banner" then
			crown(self:part(gm, V(3, 70, d * 0.5), base * CFrame.new(w * 0.32, h + 35, 0), steel, M.Metal, { Name = "Crown" }))
			crown(self:part(gm, V(w + OUT * 2.3, 3, d + OUT * 2.3), base * CFrame.new(0, h - 4, 0), steel, M.Metal, { Name = "Crown" }))
		else
			-- round and hex: a drum on top with a lit ring
			self:column(gm, w * 0.8, 16, base * CFrame.new(0, h + 8, 0), glass, M.Glass, { Name = "Drum" })
			crown(self:column(gm, w * 0.84, 3, base * CFrame.new(0, h + 15, 0), steel, M.Metal, { Name = "Crown" }))
		end
		crown(self:part(gm, V(w + OUT * 2.3, 4, d + OUT * 2.3), base * CFrame.new(0, h - 14, 0), steel, M.Metal, { Name = "Crown" }))
		-- the light down its river face
		if not self.lite then
			crown(self:part(gm, V(1.6, h * 0.7, 0.6), base * CFrame.new(-w * 0.36, h * 0.48, d / 2 + OUT * 1.1), steel, M.Metal, { Name = "Stripe" }))
		end
		-- the crest: the guild's letter on a dark plate (as on the live city's towers)
		local plate = self:part(gm, V(w * 0.46, w * 0.46, 0.6), base * CFrame.new(0, h - w * 0.55, d / 2 + OUT * 1.3), rgb(12, 14, 20), M.SmoothPlastic, { Name = "Crest" })
		local label = self:text(plate, Enum.NormalId.Back, g.initial, color, nil, Vector2.new(200, 200))
		table.insert(self.reg.crowns, { label = label, guild = g.id, founded = g.founded, on = color, off = rgb(120, 126, 134) })
		self:blinker(self:part(gm, V(2.6, 2.6, 2.6), base * CFrame.new(0, h + 46, 0), AVIATION, M.Neon, { Name = "Aviation" }))
		self:reflection(gm, g.x, -150, 150, 5, color)
	end
end

-- the hill on the south bank and its observation tower (lit after dark)
function Build:hill(f: Instance)
	local H = Plan.HILL
	local folder = self:folder("Hill", f)
	local d = H.r * 2
	self:ball(folder, math.min(2040, d), self:at(H.x, H.top - d / 2, H.z), rgb(44, 70, 46), M.Grass, { Name = "Hill" })
	-- trees on its shoulders
	for k = 1, if self.lite then 10 else 22 do
		local a = self.rng:NextNumber(0, math.pi * 2)
		local r = self.rng:NextNumber(0.15, 0.6) * H.r
		local hx, hz = H.x + math.cos(a) * r, H.z + math.sin(a) * r
		local ground = H.top - d / 2 + math.sqrt(math.max(0, (d / 2) ^ 2 - r * r))
		self:ball(folder, self.rng:NextNumber(26, 44), self:at(hx, ground + 6, hz), FOREST[(k % #FOREST) + 1], M.Grass, { Name = "Tree" })
	end
	local base = self:at(H.x, H.top - 4, H.z)
	local white = rgb(226, 228, 232)
	self:column(folder, 34, 24, base * CFrame.new(0, 12, 0), rgb(180, 182, 186), M.Concrete, { Name = "TowerBase" })
	self:column(folder, 15, H.tower * 0.72, base * CFrame.new(0, 24 + H.tower * 0.36, 0), white, M.Concrete, { Name = "TowerShaft" })
	local deckY = 24 + H.tower * 0.72
	self:column(folder, 44, 16, base * CFrame.new(0, deckY + 8, 0), rgb(70, 78, 92), M.Glass, { Name = "Deck" })
	local ring = self:column(folder, 46, 3, base * CFrame.new(0, deckY + 4, 0), white, M.SmoothPlastic, { Name = "DeckRing" })
	self:glow(ring, rgb(120, 210, 255))
	local ring2 = self:column(folder, 38, 2.4, base * CFrame.new(0, deckY + 17, 0), white, M.SmoothPlastic, { Name = "DeckRing" })
	self:glow(ring2, rgb(255, 120, 200))
	self:column(folder, 4, H.tower * 0.34, base * CFrame.new(0, deckY + 16 + H.tower * 0.17, 0), rgb(200, 60, 60), M.Metal, { Name = "Antenna" })
	self:blinker(self:part(folder, V(3, 3, 3), base * CFrame.new(0, deckY + 18 + H.tower * 0.34, 0), AVIATION, M.Neon, { Name = "Aviation" }))
	self.reg.hillTop = self:point(H.x, H.top, H.z)
end

-- the mana plant on the north bank: a glass dome over a crystal core, cooling towers, glowing pipes
function Build:manaPlant(f: Instance)
	local m = Plan.MANA_PLANT
	local folder = self:folder("ManaPlant", f)
	local base = self:at(m.x, 0, m.z)
	self:part(folder, V(220, 6, 180), base * CFrame.new(0, 3, 0), rgb(120, 124, 130), M.Concrete, { Name = "Yard" })
	local core = self:ball(folder, 34, base * CFrame.new(0, 26, 0), rgb(90, 200, 255), M.Neon, { Name = "Core" })
	table.insert(self.reg.mana, { p = core, on = rgb(110, 230, 255), off = rgb(90, 200, 255), offMat = M.Neon, offT = 0 })
	self:ball(folder, 70, base * CFrame.new(0, 14, 0), rgb(150, 200, 230), M.Glass, { Name = "Dome", Transparency = 0.55, Reflectance = 0.3 })
	for _, s in { -1, 1 } do
		self:column(folder, 30, 46, base * CFrame.new(s * 70, 26, -40), rgb(196, 198, 200), M.Concrete, { Name = "Cooling" })
		local pipe = self:part(folder, V(60, 3, 3), base * CFrame.new(s * 36, 9, -20), rgb(110, 120, 130), M.Metal, { Name = "Pipe" })
		table.insert(self.reg.mana, { p = pipe, on = rgb(90, 220, 255), off = rgb(110, 120, 130), offMat = M.Metal, offT = 0 })
	end
	self:reflection(folder, m.x, -140, 130, 8, rgb(90, 220, 255))
end

-- ── the bridges ─────────────────────────────────────────────────────────────
local DECK_Y = 18
function Build:bridges(f: Instance)
	local folder = self:folder("Bridges", f)
	local grey = rgb(150, 152, 156)
	local lampHead = rgb(80, 80, 84)
	for _, b in Plan.BRIDGES do
		local bf = self:folder("Bridge_" .. b.kind, folder)
		local x = b.x
		local deckW = if b.kind == "girder" then 34 else 38
		self:part(bf, V(deckW, 3, 560), self:at(x, DECK_Y - 1.5, 0), grey, M.Concrete, { Name = "Deck" })
		-- the ramps down to the banks
		for _, s in { -1, 1 } do
			self:wedge(bf, V(deckW, DECK_Y, 90), self:at(x, DECK_Y / 2, s * 325) * CFrame.Angles(0, if s > 0 then 0 else math.pi, 0), grey, M.Concrete, { Name = "Ramp" })
		end
		for _, s in { -1, 1 } do
			self:part(bf, V(1, 2.2, 560), self:at(x + s * (deckW / 2 - 0.5), DECK_Y + 1.1, 0), rgb(196, 198, 204), M.Metal, { Name = "Rail" })
		end
		-- the piers
		for k = -2, 2 do
			if b.kind ~= "cable" or k ~= 0 then
				self:part(bf, V(deckW * 0.6, DECK_Y - 3, 12), self:at(x, (DECK_Y - 3) / 2 - 1, k * 80), rgb(130, 132, 134), M.Concrete, { Name = "Pier" })
			end
		end
		-- the lamps along both edges
		local every = if self.lite then 80 else 46
		for z = -250, 250, every do
			for _, s in { -1, 1 } do
				local p = self:part(bf, V(1.6, 1.2, 2.6), self:at(x + s * (deckW / 2 - 1.5), DECK_Y + 9, z), lampHead, M.SmoothPlastic, { Name = "Lamp" })
				table.insert(self.reg.lamps, p)
				if not self.lite then
					self:part(bf, V(0.5, 8, 0.5), self:at(x + s * (deckW / 2 - 1.5), DECK_Y + 4.5, z), rgb(90, 92, 96), M.Metal, { Name = "Pole" })
				end
			end
		end
		if b.kind == "cable" then
			-- a pylon (an A on the bridge's middle) and its cables fanned out both ways
			local top = DECK_Y + 170
			for _, s in { -1, 1 } do
				local leg = self:part(bf, V(5, 176, 8), self:at(x + s * 12, DECK_Y + 78, 0) * CFrame.Angles(0, 0, math.rad(s * 7)), rgb(220, 222, 226), M.Concrete, { Name = "Pylon" })
				self:glow(leg, rgb(236, 240, 255), 0.05)
			end
			self:part(bf, V(30, 6, 8), self:at(x, DECK_Y + 22, 0), rgb(200, 202, 206), M.Concrete, { Name = "Beam" })
			self:blinker(self:part(bf, V(2.6, 2.6, 2.6), self:at(x, top + 2, 0), AVIATION, M.Neon, { Name = "Aviation" }))
			local cables = if self.lite then { 70, 150, 230 } else { 50, 95, 140, 185, 230 }
			for _, dz in cables do
				for _, s in { -1, 1 } do
					for _, side in { -1, 1 } do
						local a = self:point(x + side * 2, top - 14 - dz * 0.06, 0)
						local bpt = self:point(x + side * (deckW / 2 - 2), DECK_Y + 1, s * dz)
						local len = (bpt - a).Magnitude
						local c = self:part(bf, V(0.6, 0.6, len), CFrame.lookAt((a + bpt) / 2, bpt), rgb(230, 232, 236), M.Metal, { Name = "Cable" })
						self:glow(c, rgb(255, 255, 255), 0.25)
					end
				end
			end
			self:reflection(bf, x, 30, 260, 10, rgb(236, 240, 255))
		elseif b.kind == "arch" then
			-- two arches over the deck, lit after dark, with hangers down to it
			local n = if self.lite then 8 else 12
			local span, rise = 460, 82
			for _, side in { -1, 1 } do
				local prev = nil
				for k = 0, n do
					local t = k / n
					local z = -span / 2 + span * t
					local y = DECK_Y + rise * (1 - (2 * t - 1) ^ 2)
					local p = self:point(x + side * (deckW / 2 + 1), y, z)
					if prev then
						local seg = self:part(bf, V(2.6, 3.4, (p - prev).Magnitude + 0.8), CFrame.lookAt((p + prev) / 2, p), rgb(206, 210, 216), M.Metal, { Name = "Arch" })
						self:glow(seg, rgb(110, 210, 255))
					end
					if k > 0 and k < n and k % 2 == 0 then
						self:part(bf, V(0.4, y - DECK_Y, 0.4), CFrame.new(self:point(x + side * (deckW / 2 + 1), (y + DECK_Y) / 2, z)), rgb(200, 204, 210), M.Metal, { Name = "Hanger" })
					end
					prev = p
				end
			end
			self:reflection(bf, x - 10, 0, 300, 8, rgb(110, 210, 255))
			self:reflection(bf, x + 10, 0, 300, 8, rgb(110, 210, 255))
		else
			-- the girder bridge: steel sides lit blue underneath, the subway on its lower deck
			for _, s in { -1, 1 } do
				self:part(bf, V(2, 7, 560), self:at(x + s * (deckW / 2 + 1), DECK_Y - 3, 0), rgb(50, 70, 110), M.Metal, { Name = "Girder" })
				local strip = self:part(bf, V(0.8, 0.8, 540), self:at(x + s * (deckW / 2 + 1.6), DECK_Y - 6.4, 0), rgb(50, 70, 110), M.Metal, { Name = "Underlight" })
				self:glow(strip, rgb(80, 150, 255))
			end
			self:part(bf, V(16, 1.6, 600), self:at(x, DECK_Y - 10, 0), rgb(110, 112, 116), M.Concrete, { Name = "RailDeck" })
			self:reflection(bf, x, 0, 300, 12, rgb(80, 150, 255))
		end
	end
end

-- ── what moves on the roads: one part a car (a car by day, its lights after dark) ──
function Build:traffic(f: Instance)
	local folder = self:folder("Traffic", f)
	local lanes = {}
	local function lane(a: Vector3, b: Vector3, n: number, speed: number)
		table.insert(lanes, { a = a, b = b, n = math.max(1, math.floor(n * self.budget.cars + 0.5)), speed = speed })
	end
	for _, b in Plan.BRIDGES do
		-- two lanes each way: toward the viewer (headlights) and away (tail lights)
		lane(V(b.x + 5, DECK_Y + 1.3, -330), V(b.x + 5, DECK_Y + 1.3, 330), 6, 46)
		lane(V(b.x - 5, DECK_Y + 1.3, 330), V(b.x - 5, DECK_Y + 1.3, -330), 6, 42)
	end
	for _, side in { -1, 1 } do
		lane(V(Plan.SEA_X + 100, 1.4, side * 248), V(4200, 1.4, side * 248), 16, 58)
		lane(V(4200, 1.4, side * 256), V(Plan.SEA_X + 100, 1.4, side * 256), 16, 54)
	end
	if not self.lite then
		for _, ax in { -820, 1040 } do
			lane(V(ax + 4, 1.4, -300), V(ax + 4, 1.4, -2400), 8, 40)
			lane(V(ax - 4, 1.4, -2400), V(ax - 4, 1.4, -300), 8, 40)
		end
	end
	for li, l in lanes do
		local a, b = self:point(l.a.X, l.a.Y, l.a.Z), self:point(l.b.X, l.b.Y, l.b.Z)
		local dir = (b - a)
		l.wa, l.wb, l.len = a, b, dir.Magnitude
		-- toward the viewer (+Z) or along +X: headlights; the other way: tail lights
		local toward = (l.b.Z - l.a.Z) > 1 or (math.abs(l.b.Z - l.a.Z) <= 1 and l.b.X > l.a.X)
		for k = 1, l.n do
			local c = self:part(folder, V(3.4, 2.4, 7.6), CFrame.new(a), CAR_COLORS[self.rng:NextInteger(1, #CAR_COLORS)], M.SmoothPlastic, { Name = "Car" })
			-- (one speed a lane: a faster car never closes on the one ahead and drives through it)
			table.insert(self.reg.cars, { p = c, lane = li, t = (k - 1) / l.n + self.rng:NextNumber(0, 0.5 / l.n), speed = l.speed, head = toward, day = c.Color })
		end
	end
	self.reg.lanes = lanes
	-- the subway: six cars on the girder bridge's lower deck
	local g = Plan.BRIDGES[3]
	for k = 1, 6 do
		local car = self:part(folder, V(9, 9, 36), self:at(g.x, DECK_Y - 4.6, -900), rgb(210, 214, 220), M.SmoothPlastic, { Name = "Train" })
		local band = self:part(folder, V(9.3, 2.4, 33), self:at(g.x, DECK_Y - 3.6, -900), rgb(60, 140, 90), M.SmoothPlastic, { Name = "TrainWindows" })
		table.insert(self.reg.train, { car = car, band = band, k = k })
		self:glow(band, rgb(255, 236, 200))
	end
	self.reg.trainLine = { x = g.x, y = DECK_Y - 4.6 }
end

-- ── what flies: helicopters (lights blinking, a searchlight after dark), drones, birds ──
function Build:air(f: Instance)
	local folder = self:folder("Air", f)
	for i = 1, self.budget.helis do
		local body = self:part(folder, V(5, 4.6, 10), CFrame.new(), if i == 1 then rgb(236, 238, 242) else rgb(40, 60, 110), M.SmoothPlastic, { Name = "Heli" })
		local tail = self:part(folder, V(1.2, 1.2, 11), CFrame.new(), body.Color, M.SmoothPlastic, { Name = "HeliTail" })
		local rotor = self:part(folder, V(0.3, 15, 15), CFrame.new(), rgb(30, 30, 34), M.SmoothPlastic, { Name = "Rotor", Transparency = 0.55 })
		rotor.Shape = Enum.PartType.Cylinder
		local red = self:part(folder, V(0.9, 0.9, 0.9), CFrame.new(), AVIATION, M.Neon, { Name = "HeliLight" })
		local beam = self:part(folder, V(220, 7, 7), CFrame.new(), rgb(240, 244, 255), M.Neon, { Name = "HeliBeam", Transparency = 1 })
		beam.Shape = Enum.PartType.Cylinder
		wear(beam)
		table.insert(self.reg.helis, { parts = { body, tail, rotor, red, beam }, phase = i * 2.1, r = 260 + i * 90, h = 300 + i * 40, speed = 0.05 + i * 0.012 })
	end
	for i = 1, self.budget.drones do
		local d = self:part(folder, V(2.2, 0.8, 2.2), CFrame.new(), rgb(30, 32, 36), M.SmoothPlastic, { Name = "Drone" })
		local l = self:part(folder, V(0.7, 0.7, 0.7), CFrame.new(), rgb(120, 220, 255), M.Neon, { Name = "DroneLight" })
		table.insert(self.reg.drones, { parts = { d, l }, phase = i * 1.3 })
	end
	for i = 1, self.budget.birds do
		local l = self:part(folder, V(2.4, 0.25, 1), CFrame.new(), rgb(40, 40, 44), M.SmoothPlastic, { Name = "Wing" })
		local r = self:part(folder, V(2.4, 0.25, 1), CFrame.new(), rgb(40, 40, 44), M.SmoothPlastic, { Name = "Wing" })
		table.insert(self.reg.birds, { parts = { l, r }, phase = i * 0.7, off = V(self.rng:NextNumber(-30, 30), self.rng:NextNumber(-8, 8), self.rng:NextNumber(-20, 20)) })
	end
end

-- ── a Gate far up in the sky, drawn cheaply (the near ones are client/GateVfx's own) ──
function Build:skyGate(f: Instance, x: number, y: number, z: number, r: number, red: boolean): any
	-- A deep blue whirlpool standing on its edge, as the opening's (client/Films/Bridge/Tear): dark water,
	-- six arms that wind into a black eye, each a broad band with a bright edge. From this far Roblox draws
	-- a curved Beam with one straight stroke (a ring of four was a square), so every bend here is made of
	-- short straight ones that share their corners
	local folder = self:folder("SkyGate", f)
	local C = if red then { navy = rgb(54, 6, 12), deep = rgb(112, 14, 22), blue = rgb(206, 34, 40), sky = rgb(255, 128, 110), pale = rgb(255, 220, 206), ink = rgb(12, 1, 3) }
		else { navy = rgb(8, 15, 56), deep = rgb(17, 38, 132), blue = rgb(38, 92, 226), sky = rgb(122, 186, 255), pale = rgb(214, 236, 255), ink = rgb(2, 3, 10) }
	local centre = CFrame.lookAt(self:point(x, y, z), self:point(x * 0.3, y, 900))
	local parts, rel = {}, {}
	local function add(p: BasePart, c: CFrame)
		table.insert(parts, p)
		table.insert(rel, c)
	end
	local face = CFrame.Angles(0, math.pi / 2, 0)
	local function disc(name: string, share: number, color: Color3, forward: number)
		add(self:part(folder, V(0.6, r * 2 * share, r * 2 * share), CFrame.new(), color, M.Neon, { Name = name, Shape = Enum.PartType.Cylinder }), CFrame.new(0, 0, -r * forward) * face)
	end
	disc("Basin", 1, C.navy, 0)
	disc("Eye", 0.3, C.ink, 0.045)
	local function wheel(name: string, forward: number): any
		local w = self:part(folder, V(1, 1, 1), CFrame.new(), C.blue, M.SmoothPlastic, { Name = name, Transparency = 1 })
		add(w, CFrame.new(0, 0, -r * forward))
		return w
	end
	-- a line through places (u 0..1 -> angle, how far out, how broad, its colour), in n strokes
	local function line(host: any, n: number, at: (number) -> (number, number, number, Color3), alpha: number)
		local last: any, w0: number, c0: any = nil, 0, nil
		for i = 0, n do
			local a, out, wide, color = at(i / n)
			local point = Instance.new("Attachment")
			point.CFrame = CFrame.new(V(math.cos(a), math.sin(a), 0) * out * r)
			point.Parent = host
			if last then
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = last, point
				beam.CurveSize0, beam.CurveSize1 = 0, 0
				beam.Width0, beam.Width1 = w0 * r, wide * r
				beam.FaceCamera = true
				beam.Segments = 1
				beam.LightInfluence, beam.LightEmission, beam.Brightness = 0, 0.2, 1.2
				beam.Color = ColorSequence.new(c0, color)
				beam.Transparency = NumberSequence.new(alpha)
				beam.Parent = host
			end
			last, w0, c0 = point, wide, color
		end
	end
	local low, edge, rims = wheel("Arm", 0.015), wheel("Arm", 0.03), wheel("Rim", 0.05)
	local fine = not self.lite
	for k = 0, 5 do
		local from = k / 6 * math.pi * 2
		local function swell(u: number): number
			return math.max(0.02, math.sin(math.pi * math.min(1, u * 0.86 + 0.1)))
		end
		line(low, if fine then 9 else 6, function(u)
			return from + u * 2.5, 0.96 - 0.66 * u, 0.21 * swell(u) * (1 - 0.35 * u), C.deep:Lerp(C.blue, 0.15 + 0.7 * u)
		end, 0)
		line(edge, if fine then 9 else 6, function(u)
			return from + 0.13 + u * 2.5, 0.985 - 0.67 * u, 0.045 * swell(u) * (if k % 2 == 0 then 1.3 else 0.8), C.blue:Lerp(C.sky, 0.3 + 0.7 * u)
		end, 0)
	end
	-- the rim, uneven as water is, and the thin bright line round the eye
	line(rims, if fine then 36 else 24, function(u)
		local a = u * math.pi * 2
		return a, 1 + 0.008 * math.sin(a * 5), 0.045 + 0.02 * math.sin(a * 3) + 0.012 * math.sin(a * 7), C.sky:Lerp(C.pale, 0.5 + 0.5 * math.sin(a * 2))
	end, 0)
	line(edge, if fine then 20 else 14, function(u)
		local a = u * math.pi * 2
		return a, 0.3, 0.026 + 0.012 * math.sin(a * 2), C.sky:Lerp(C.pale, 0.5)
	end, 0)
	return { folder = folder, parts = parts, rel = rel, centre = centre, spin = if red then -0.5 else -0.32, r = r, red = red }
end

-- ── the big screens on the north bank's front row (their words change: BackdropSkyline) ──
local BOARDS = {
	{ x = -620, z = -330, y = 104, w = 42 },
	{ x = 980, z = -330, y = 92, w = 40 },
	{ x = -2050, z = -330, y = 84, w = 38 },
}
function Build:billboards(f: Instance)
	local folder = self:folder("Screens", f)
	for i, b in BOARDS do
		if self.lite and i > 2 then
			break
		end
		local h = b.y + b.w * 0.3 + 10
		local base = self:at(b.x, 0, b.z)
		self:part(folder, V(b.w + 8, h, 30), base * CFrame.new(0, h / 2, -16), rgb(70, 74, 82), M.Concrete, { Name = "ScreenTower" })
		self:part(folder, V(b.w + 3, b.w * 0.56 + 3, 1), base * CFrame.new(0, b.y, -0.6), rgb(40, 42, 48), M.Metal, { Name = "ScreenFrame" })
		local screen = self:part(folder, V(b.w, b.w * 0.56, 1.2), base * CFrame.new(0, b.y, 0), rgb(16, 18, 24), M.SmoothPlastic, { Name = "Screen" })
		local label = self:text(screen, Enum.NormalId.Back, "HUNTER NEWS", rgb(255, 255, 255), rgb(18, 40, 96), Vector2.new(640, 360))
		label.Font = Enum.Font.GothamBold
		local gui = label.Parent :: SurfaceGui
		gui.Brightness = 2.2
		gui.LightInfluence = 0
		table.insert(self.reg.billboards, { label = label, part = screen })
		self:reflection(folder, b.x, -150, 120, b.w * 0.5, rgb(90, 150, 255))
	end
end

-- ── everything permanent, in the order it's seen (far first) ───────────────
function Build:city(root: Instance)
	self:ground(self:folder("Ground", root))
	self:mountains(self:folder("Mountains", root))
	local city = self:folder("City", root)
	self:association(city)
	self:guilds(city)
	self:hill(city)
	self:manaPlant(city)
	self:streets(city)
	self:estates(city)
	self:blocks(city)
	self:bridges(self:folder("River", root))
	self:traffic(root)
	self:air(root)
end

return Build
