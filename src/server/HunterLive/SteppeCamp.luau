--[[
	WHAT STANDS ON THE HOLLOW STEPPE BY HAND (BitLeveling, server): the Gate Camp at its western edge (the wind gate,
	tents, a fire, banners, the pen with the camp's beasts), the job board, the race's board, chests out in the grass,
	and the sail wagons. Made of the world kit's parts, so near the camera they are real models (client/KitDresser).

		Camp.raise(parent) -> model          the whole camp, its middle at Rules.CAMP
		Camp.chest(parent, x, z, n) -> model, box
		Camp.bag(parent, x, z) -> model      a lost saddlebag with a blue flag on it
		Camp.wagon(parent, cf, n, loose?) -> model   a wagon with a sail; loose: one body that can be pulled along
	Coordinates are the land's own (Hunter/SteppeLand).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
local Land = require(Hunter:WaitForChild("SteppeLand")) :: any
local Rules = require(Hunter:WaitForChild("SteppeRules")) :: any
local Kit = require(script.Parent:WaitForChild("IslandLand")) :: any
local Props = require(script.Parent:WaitForChild("IslandProps")) :: any

local Camp = {}
local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local pi = math.pi
local UP = A(0, 0, pi / 2)
-- art: the riders' own colors
local BLUE, DEEP, PALE = C(58, 138, 255), C(34, 74, 160), C(236, 232, 220)
local WOOD, DARK, BONE, HIDE, FIRE = C(134, 98, 68), C(84, 62, 48), C(226, 216, 194), C(196, 170, 132), C(255, 168, 82)

local function at(x: number, z: number, up: number?): Vector3
	return V(x, (Land.y(x, z)) + (up or 0), z)
end

-- one of Hunter/SteppeCraft's shapes stands here: a client lays it (client/SteppeWorld) and hides the blocks of `stand`
local function host(B: any, kind: string, f: Vector3, turn: number, s: number, stand: () -> ()): any
	local model = B.within("Made_" .. kind, function()
		local p = B.put("SteppeShape", f, V(1, 1, 1), C(255, 255, 255), M.SmoothPlastic, false, A(0, turn, 0), { clear = 1 })
		p:SetAttribute("SteppeShape", kind)
		p:SetAttribute("SteppeScale", s)
		B.within("Stand", stand)
	end)
	return model
end
Camp.host = host
function Camp.builder(parent: Instance): any
	local B = Kit.builder(parent, Land.ORIGIN)
	B.into = parent
	return B
end
-- a round tent of hides on a low wall, a blue band round it
local function round(B: any, x: number, z: number, s: number, turn: number, pale: boolean?)
	local f = at(x, z)
	local tint = if pale then PALE else HIDE
	host(B, if pale then "tentpale" else "tent", f, turn, s, function()
		B.drum("TentWall", f + V(0, 3.4 * s, 0), 18 * s, 7.4 * s, tint, M.Fabric, true, { shadow = true })
		B.drum("TentBand", f + V(0, 6 * s, 0), 18.4 * s, 1.2 * s, BLUE, M.Fabric, false)
		B.drum("TentRoof", f + V(0, 8.2 * s, 0), 17 * s, 2.4 * s, tint, M.Fabric, true)
		B.drum("TentRoof", f + V(0, 10.6 * s, 0), 10 * s, 2.6 * s, PALE, M.Fabric, false)
		B.drum("TentCrown", f + V(0, 12.8 * s, 0), 3.6 * s, 2 * s, DARK, M.Wood, false)
	end)
end
-- a long banner on a pole, the hollow sun on it
local function banner(B: any, x: number, z: number, s: number, turn: number, pale: boolean?)
	local f = at(x, z)
	local rot = A(0, turn, 0)
	host(B, if pale then "bannerpale" else "banner", f, turn, s, function()
		B.put("BannerPole", f + V(0, 13 * s, 0), V(26 * s, 0.7, 0.7), DARK, M.Wood, false, UP, { shape = CYL })
		B.put("Banner", f + rot:VectorToWorldSpace(V(6.8, 20, 0) * s), V(12, 6.2, 0.2) * s, if pale then PALE else BLUE, M.Fabric, false, rot)
	end)
end
-- the way in: two great tusks that lean together, a beam, and the riders' ribbons in the wind
local function gate(B: any)
	local G = Land.GATE
	local f = at(G.x, G.z)
	host(B, "gate", f, 0, 1, function()
		for s = -1, 1, 2 do
			for k = 0, 4 do
				local u = k / 4
				B.put("GateTusk", f + V(0, 5 + k * 10, s * (25 - u * u * 16)), V(7 - u * 4, 13, 7 - u * 4), BONE, M.Limestone, k < 3, A(-s * (0.05 + u * 0.6), 0, 0), { shadow = true })
			end
			B.put("GateStone", f + V(0, 1.4, s * 25), V(15, 5, 15), Land.C.rock, M.Slate, true, A(0, s * 0.3, 0))
		end
		B.put("GateBeam", f + V(0, 42, 0), V(2, 2, 34), DARK, M.Wood, false)
		for k = -5, 5 do
			B.put("GateRibbon", f + V(1.6, 35, k * 2.8), V(0.24, 14, 1.5), if k % 3 == 0 then PALE else BLUE, M.Fabric, false, A(0, 0, 0.2))
		end
	end)
end

-- a second shape in the same place as the last one: what glows in it
local function glows(B: any, kind: string, f: Vector3, turn: number, s: number)
	local p = B.put("SteppeShape", f, V(1, 1, 1), C(255, 255, 255), M.Neon, false, A(0, turn, 0), { clear = 1 })
	p:SetAttribute("SteppeShape", kind)
	p:SetAttribute("SteppeScale", s)
end
local function lantern(B: any, x: number, z: number, light: number?)
	local f = at(x, z)
	local turn = x * 0.7 + z
	host(B, "lantern", f, turn, 1, function()
		Props.lantern(B, f, C(255, 206, 140), light)
	end)
	glows(B, "lanternlight", f, turn, 1)
end
-- a fence between two points, a hewn bay every nine studs
local function fence(B: any, a: Vector3, b: Vector3)
	local d = b - a
	local n = math.max(1, math.floor(d.Magnitude / 9 + 0.5))
	local turn = math.atan2(-d.Z, d.X)
	for k = 1, n do
		local p, q = a:Lerp(b, (k - 1) / n), a:Lerp(b, k / n)
		host(B, "bay", (p + q) / 2, turn, d.Magnitude / n / 9, function()
			Props.fence(B, p, q, WOOD, k == n)
		end)
	end
end

local function fire(B: any, x: number, z: number)
	local f = at(x, z)
	host(B, "campfire", f, 0, 1, function()
		for k = 0, 8 do
			local a = k / 9 * pi * 2
			B.put("FireStone", f + V(math.cos(a) * 4.6, 0.5, math.sin(a) * 4.6), V(2.6, 2, 2.2), Land.C.rock, M.Slate, k % 3 == 0, A(0.1, a, 0), { role = "rock_mass" })
		end
		for k = 0, 4 do
			B.put("FireLog", f + V(0, 1.3, 0), V(6.4, 0.9, 0.9), DARK, M.Wood, false, A(0, k * pi / 5, 0.36), { shape = CYL })
		end
		local core = B.put("FireHeart", f + V(0, 2.6, 0), V(3.4, 3.4, 3.4), FIRE, M.Neon, false, nil, { shape = BALL, role = "flame" })
		B.lamp(core, FIRE, 46, 1.6)
		pcall(function()
			local e = Instance.new("Fire")
			e.Size, e.Heat, e.Color, e.SecondaryColor = 9, 12, FIRE, C(255, 96, 60)
			e.Parent = core
		end)
	end)
	glows(B, "flames", f, 0, 1)
	B.within("Seats", function()
		-- (logs to sit on)
		for k = 0, 3 do
			local a = 0.5 + k / 4 * pi * 2
			B.put("Seat", f + V(math.cos(a) * 10.5, 1, math.sin(a) * 10.5), V(7, 2, 2), WOOD, M.Wood, true, A(0, -a + pi / 2, 0), { shape = CYL })
		end
	end)
end

local function pen(B: any, x: number, z: number, model: Instance)
	local w, d = 27, 19
	B.group("Pen", model)
	local c = { { -w, -d }, { w, -d }, { w, d }, { -w, d } }
	for k = 1, 4 do
		local a, b = c[k], c[k % 4 + 1]
		local pa, pb = at(x + a[1], z + a[2]), at(x + b[1], z + b[2])
		if k == 1 then
			-- (open toward the fire)
			fence(B, pa, pa:Lerp(pb, 0.34))
			fence(B, pa:Lerp(pb, 0.66), pb)
		else
			fence(B, pa, pb)
		end
	end
	host(B, "trough", at(x + 6, z + 14), 0, 1, function()
		B.put("Trough", at(x + 6, z + 14, 1.2), V(12, 2.4, 3.4), WOOD, M.WoodPlanks, true)
		B.put("TroughWater", at(x + 6, z + 14, 2.2), V(11, 0.5, 2.5), C(120, 170, 214), M.SmoothPlastic, false)
	end)
	host(B, "hay", at(x - 15, z + 13), 0.2, 1, function()
		for k = 0, 2 do
			B.put("Hay", at(x - 18 + k * 3.4, z + 13, 1.6 + (k % 2) * 0.2), V(3.6, 3.2, 5), C(214, 184, 104), M.Grass, true, A(0, k * 0.3, 0))
		end
	end)
	-- three of the camp's beasts at rest
	local Rides = require(Hunter:WaitForChild("Rides")) :: any
	local Bodies = require(Hunter:WaitForChild("MonsterKit")) :: any
	for k, q in { { "hart", -11, -2, 0.5 }, { "stag", 1, 3, 2.7 }, { "wolf", 14, -4, -0.7 } } do
		pcall(function()
			local design = Rides.BEASTS[q[1]]
			if Bodies.has(design) then
				local m = Instance.new("Model")
				m.Name = "PenBeast" .. k
				Bodies.body(m, design, 1, CFrame.new(Land.ORIGIN + at(x + q[2], z + q[3], 0.1)) * A(0, q[4], 0))
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.Anchored, p.CanCollide = true, false
					end
				end
				m.Parent = B.into
			end
		end)
	end
end

-- what the job board's notes hang on, and the race's board
local function posts(B: any, x: number, z: number, wide: number)
	for s = -1, 1, 2 do
		B.put("BoardPost", at(x + s * wide / 2, z, 5.4), V(1.2, 12, 1.2), DARK, M.Wood, true, nil, { role = "timber_post" })
	end
	-- (a long one is held up between its notes too)
	if wide > 45 then
		for s = -1, 1, 2 do
			B.put("BoardPost", at(x + s * 12.6, z, 5.4), V(0.9, 12, 0.9), DARK, M.Wood, true, nil, { role = "timber_post" })
		end
	end
	B.put("BoardRoof", at(x, z, 11.4), V(wide + 5, 0.8, 4), DEEP, M.Fabric, false, A(0.12, 0, 0), { role = "stall_canopy", shadow = true })
	B.put("BoardBeam", at(x, z, 10.4), V(wide + 2, 1, 1), DARK, M.Wood, false, nil, { role = "timber_beam" })
end
local function rack(B: any, x: number, z: number, wide: number)
	-- (the shape of the long one is 60 wide: seven notes)
	host(B, if wide > 45 then "racklong" else "rackrace", at(x, z), 0, wide / (if wide > 45 then 60.2 else 12), function()
		posts(B, x, z, wide)
	end)
end

-- two posts for one board out in the open
function Camp.posts(parent: Instance, x: number, z: number, wide: number)
	local B = Kit.builder(parent, Land.ORIGIN)
	B.into = parent
	host(B, "rackhome", at(x, z), 0, wide / 8.4, function()
		for s = -1, 1, 2 do
			B.put("BoardPost", at(x + s * wide / 2, z, 3.8), V(0.9, 9, 0.9), DARK, M.Wood, true, nil, { role = "timber_post" })
		end
		B.put("BoardBeam", at(x, z, 8), V(wide + 1.6, 0.8, 0.8), DARK, M.Wood, false, nil, { role = "timber_beam" })
	end)
end

function Camp.raise(parent: Instance, pace: (() -> ())?): any
	local R = Rules.CAMP
	local model = Instance.new("Model")
	model.Name = "SteppeCamp"
	local B = Kit.builder(model, Land.ORIGIN, pace)
	gate(B)
	B.group("Tents")
	round(B, -2622, -78, 1.35, pi - 0.5)
	round(B, -2584, -112, 1.05, pi - 0.2, true)
	round(B, -2500, -122, 1.2, pi + 0.3)
	round(B, -2628, 74, 1.1, 0.5, true)
	round(B, -2600, 116, 1.3, 0.2)
	round(B, -2452, -84, 0.95, pi + 0.8, true)
	Props.tent(B, at(-2464, 100), pi + 0.5, BLUE)
	host(B, "stall", at(-2606, -40), -pi / 2, 1, function()
		Props.stall(B, at(-2606, -40), pi / 2, BLUE, { C(214, 120, 84), C(226, 196, 120), C(120, 160, 220) })
	end)
	B.group("Yard")
	fire(B, R.fire[1], R.fire[2])
	for k, q in { { -2666, -34, 0.2 }, { -2666, 34, -0.2 }, { -2600, -22, 0.3 }, { -2600, 24, -0.1 }, { -2520, -26, 0.1 }, { -2516, 30, 0.2 }, { -2444, -34, 0.3 }, { -2440, 26, 0 } } do
		banner(B, q[1], q[2], 0.85 + (k % 3) * 0.14, q[3], k % 3 == 0)
	end
	for k, q in { { -2584, -30 }, { -2584, 30 }, { -2490, -34 }, { -2484, 36 }, { -2560, -72 } } do
		lantern(B, q[1], q[2], if k <= 3 then 26 else nil)
	end
	host(B, "crates", at(-2600, -58), 0.4, 1, function()
		Props.crates(B, at(-2600, -58), 0.4, 3)
	end)
	host(B, "cratesfew", at(-2476, -52), -0.6, 1, function()
		Props.crates(B, at(-2476, -52), -0.6, 2)
	end)
	for k, q in { { -2592, -66 }, { -2588, -70 } } do
		host(B, "barrel", at(q[1], q[2]), k * 1.3, 1, function()
			Props.barrel(B, at(q[1], q[2]), if k == 1 then WOOD else DARK)
		end)
	end
	host(B, "handcart", at(-2520, 98), 0.8, 1, function()
		Props.handcart(B, at(-2520, 98), 0.8)
	end)
	host(B, "weaponrack", at(-2540, -84), pi + 0.2, 1, function()
		B.put("WeaponRack", at(-2540, -84, 3.2), V(10, 6, 1.4), WOOD, M.Wood, false, A(0, 0.2, 0), { role = "weapon_rack" })
	end)
	host(B, "wardrum", at(-2576, 40), 0.9, 1, function()
		B.put("WarDrum", at(-2576, 40, 3), V(6, 6, 6), C(150, 64, 52), M.Wood, true, nil, { role = "war_drum" })
	end)
	-- (the skull of something that ran here once, over the way out)
	B.put("CampSkull", at(-2420, -44, 5), V(11, 9, 13), BONE, M.Limestone, true, A(0, pi / 2 + 0.5, 0.06), { role = "skull", shadow = true })
	pen(B, R.beasts[1], R.beasts[2] + 22, model)
	B.group("Boards", model)
	rack(B, R.jobs[1], R.jobs[2], #Rules.JOBS * 8.6)
	rack(B, R.race[1], R.race[2], 12)
	B.group("Wagons", model)
	for k, q in { { -2432, 74, 0.5 }, { -2404, 96, 0.9 } } do
		Camp.wagon(B.into, CFrame.new(Land.ORIGIN + at(q[1], q[2])) * A(0, q[3], 0), k)
	end
	model:SetAttribute("Parts", #model:GetDescendants())
	model.Parent = parent
	return model
end

-- a chest somebody buried out here: old wood, a blue rag on a stick so a rider sees it from far
-- y: where it stands on something that hangs in the canyon
function Camp.chest(parent: Instance, x: number, z: number, n: number, y: number?): (any, BasePart)
	local model = Instance.new("Model")
	model.Name = "SteppeChest" .. n
	local B = Kit.builder(model, Land.ORIGIN)
	B.into = model
	local turn = n * 1.7
	local f, rot = if y then V(x, y, z) else at(x, z), A(0, turn, 0)
	local box = B.put("ChestBody", f + V(0, 1.9, 0), V(6, 4.2, 4), C(124, 88, 58), M.Wood, true, rot * A(0.05, 0, 0.08), { role = "treasure_chest", shadow = true })
	for k = 0, 3 do
		local a = turn + k * 1.6
		B.put("ChestStone", f + V(math.cos(a) * 5.4, 0.6, math.sin(a) * 5.4), V(3.4, 2.6, 3), Land.C.rock, M.Slate, false, A(0.2, a, 0), { role = "rock_mass" })
	end
	local pole = f + rot:VectorToWorldSpace(V(-4, 0, 2))
	B.put("RagPole", pole + V(0, 9, 0), V(18, 0.5, 0.5), DARK, M.Wood, false, UP, { shape = CYL, role = "banner_pole" })
	B.put("Rag", pole + V(0, 14.6, 0) + rot:VectorToWorldSpace(V(1.8, 0, 0)), V(3.4, 6, 0.2), BLUE, M.Fabric, false, rot, { role = "banner_cloth" })
	model.Parent = parent
	return model, box
end

function Camp.bag(parent: Instance, x: number, z: number): any
	local model = Instance.new("Model")
	model.Name = "LostBag"
	local B = Kit.builder(model, Land.ORIGIN)
	B.into = model
	local f = at(x, z)
	for s = -1, 1, 2 do
		B.put("Bag", f + V(s * 1.7, 1.2, 0), V(2.6, 2.4, 1.6), C(150, 96, 60), M.Leather, false, A(0, 0.3, s * 0.2), { shadow = true })
		B.put("BagFlap", f + V(s * 1.7, 2, 0.5), V(2.7, 0.9, 1.7), C(116, 72, 46), M.Leather, false, A(0, 0.3, s * 0.2))
	end
	B.put("BagStrap", f + V(0, 2.4, 0), V(3, 0.4, 1), C(96, 62, 42), M.Leather, false, A(0, 0.3, 0))
	B.put("BagPole", f + V(0, 7, -1.4), V(14, 0.5, 0.5), DARK, M.Wood, false, UP, { shape = CYL, role = "banner_pole" })
	B.put("BagFlag", f + V(2, 11.6, -1.4), V(3.8, 4.4, 0.2), BLUE, M.Fabric, false, nil, { role = "banner_cloth" })
	model.Parent = parent
	return model
end

-- a wind stone: a ring of stone the wind sings through (a client lights it when somebody rings it)
function Camp.stone(parent: Instance, x: number, z: number, n: number): any
	local model = Instance.new("Model")
	model.Name = "WindStone" .. n
	local B = Kit.builder(model, Land.ORIGIN)
	B.into = model
	local f = at(x, z)
	host(B, "windstone", f, n * 1.3, 1, function()
		B.put("StoneFoot", f + V(0, 2.6, 0), V(8, 7, 6), Land.C.rock, M.Slate, true, A(0, n * 1.3, 0))
		for k = 0, 7 do
			local a = k / 8 * pi * 2
			B.put("StoneRing", f + A(0, n * 1.3, 0):VectorToWorldSpace(V(math.cos(a) * 6.4, 13 + math.sin(a) * 6.4, 0)), V(3, 5.6, 3), C(150, 150, 162), M.Slate, k > 4, A(0, n * 1.3, 0) * A(0, 0, a), { shadow = true })
		end
	end)
	model.Parent = parent
	return model
end
-- the blue wind on a trail: only a place and which way it blows (what is seen of it is the client's)
function Camp.gust(parent: Instance, x: number, z: number): any
	local best, dir = 1e9, V(1, 0, 0)
	for _, n in Land.TRAILS do
		for i = 2, #n do
			local a, b = V(n[i - 1][1], 0, n[i - 1][2]), V(n[i][1], 0, n[i][2])
			local d = b - a
			local t = math.clamp((V(x, 0, z) - a):Dot(d) / d:Dot(d), 0, 1)
			local off = (a + d * t - V(x, 0, z)).Magnitude
			if off < best then
				best, dir = off, d.Unit
			end
		end
	end
	local B = Kit.builder(parent, Land.ORIGIN)
	B.into = parent
	local p = B.put("SteppeShape", at(x, z, 11), V(1, 1, 1), C(140, 200, 255), M.SmoothPlastic, false, CFrame.lookAt(Vector3.zero, dir), { clear = 1 })
	p:SetAttribute("SteppeShape", "gust")
	p:SetAttribute("SteppeScale", 1)
	return p
end

-- the wind that goes up out of the canyon: rings of it over one place
function Camp.lift(parent: Instance, x: number, y: number, z: number)
	local B = Kit.builder(parent, Land.ORIGIN)
	B.into = parent
	for k = 0, 2 do
		local p = B.put("SteppeShape", V(x, y + 10 + k * 24, z), V(1, 1, 1), C(140, 200, 255), M.SmoothPlastic, false, A(pi / 2, 0, k * 0.8), { clear = 1 })
		p:SetAttribute("SteppeShape", "gust")
		p:SetAttribute("SteppeScale", 0.95 + k * 0.12)
	end
end
-- the fire of a great lantern, out; its iron and its horn are the land's own (SteppeLand.CANYON)
function Camp.lamp(parent: Instance, q: any): BasePart
	local B = Kit.builder(parent, Land.ORIGIN)
	B.into = parent
	local p = B.put("SteppeShape", V(q.ox, q.oy, q.oz), V(6, 7, 6), Camp.LAMP.out, M.Neon, false, nil, { clear = 0 })
	p:SetAttribute("SteppeShape", "lampfire")
	p:SetAttribute("SteppeScale", 1)
	return p
end
Camp.LAMP = { out = C(52, 58, 78), lit = C(255, 196, 112) } -- art: a lantern that is out, and one that burns

-- a wagon with a sail: four tall wheels, a deck, a mast; its front looks along -Z
function Camp.wagon(parent: Instance, cf: CFrame, n: number, loose: boolean?): any
	local model = Instance.new("Model")
	model.Name = "SailWagon" .. n
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.CanCollide, root.CanQuery, root.CanTouch = "Root", V(9, 2, 18), 1, false, false, false
	root.Anchored = true
	root.CFrame = cf * CFrame.new(0, 5, 0)
	root.Parent = model
	model.PrimaryPart = root
	local function put(name: string, size: Vector3, off: CFrame, color: Color3, mat: Enum.Material, o: any?)
		local p: any = Instance.new(if o and o.wedge then "WedgePart" else "Part")
		p.Name, p.Size, p.Color, p.Material = name, size, color, mat
		p.CFrame = cf * off
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = true, false, false, false, true
		p.CastShadow = o ~= nil and o.shadow == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if o and o.shape then
			p.Shape = o.shape
		end
		if o and o.role and Kit.has(o.role) then
			p:SetAttribute("WorldRole", o.role)
		end
		p.Parent = model
		return p
	end
	local shape = put("SteppeShape", V(1, 1, 1), CFrame.identity, PALE, M.SmoothPlastic)
	shape.Transparency = 1
	shape:SetAttribute("SteppeShape", if n % 2 == 0 then "wagonpale" else "wagon")
	shape:SetAttribute("SteppeScale", 1)
	for s = -1, 1, 2 do
		for e = -1, 1, 2 do
			local w = put("SteppeShape", V(1, 1, 1), CFrame.new(s * 5.4, 4, e * 6.4), DARK, M.Wood)
			w.Transparency = 1
			w:SetAttribute("SteppeShape", "wheel")
			w:SetAttribute("SteppeScale", 0.94)
		end
	end
	local all = model
	model = Instance.new("Model")
	model.Name = "Stand"
	model.Parent = all
	put("Deck", V(8.6, 3, 21), CFrame.new(0, 5.4, 0), WOOD, M.WoodPlanks, { shadow = true })
	put("Prow", V(2.2, 9, 1.8), CFrame.new(0, 10, -12.6) * A(-0.4, 0, 0), BONE, M.Limestone)
	for s = -1, 1, 2 do
		put("SideBand", V(0.8, 0.8, 19), CFrame.new(s * 4.4, 6.4, 0), BLUE, M.Fabric)
		for e = -1, 1, 2 do
			put("Wheel", V(1, 8, 8), CFrame.new(s * 5.4, 4, e * 6.4), DARK, M.Wood, { shape = CYL, shadow = true })
		end
	end
	put("Mast", V(25, 0.9, 0.9), CFrame.new(0, 17.4, -0.8) * UP, DARK, M.Wood, { shape = CYL })
	put("Sail", V(0.3, 17, 12.6), CFrame.new(0.4, 19.8, 6) * A(0, pi, 0), if n % 2 == 0 then PALE else BLUE, M.Fabric, { wedge = true, shadow = true })
	put("Jib", V(0.3, 14, 10), CFrame.new(-0.2, 18, -7), PALE, M.Fabric, { wedge = true })
	model = all
	for _, kind in { "cage", "cagelight" } do
		local p = put("SteppeShape", V(1, 1, 1), CFrame.new(0, 9.2, 11.2), C(255, 206, 140), M.Neon)
		p.Transparency = 1
		p:SetAttribute("SteppeShape", kind)
		p:SetAttribute("SteppeScale", 0.72)
	end
	model = all:FindFirstChild("Stand") :: any
	put("Lamp", V(1.2, 1.5, 1.2), CFrame.new(0, 9.6, 11.2), C(255, 206, 140), M.Neon, { role = "lantern_cage" })
	model = all
	if loose then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p ~= root then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = root, p
				w.Parent = p
				p.Anchored = false
			end
		end
	end
	model.Parent = parent
	return model
end

return Camp
