--[[
	A PLACE A PLAYER OWNS, FROM THE INSIDE (BitLeveling). One builder for the seventeen kinds of place
	(a home's rooms are server/HunterLive/Homes): plain parts, no assets. Every inside is laid out the
	same way, so nobody has to look for anything twice, and grows with its tier:

		you come in at the +Z wall, looking down the middle aisle at what the place is for
		the desk is on your right by the door; who wants something waits on your left
		the two bits of work the place takes are half way down, one at each wall
		what you own to show stands on set spots along the walls
		behind it all, this kind's own things, a row more with every tier

		PlaceInside.build(parent, at, id, tier, opts) -> plan
			at      Vector3, the middle of the floor
			opts    { accent = Color3, crest = Color3, owner = name }
		plan = { model, w, d, h, spawn, use, desk, door, steps = { Part, Part }, wait = { CFrame },
		         staff = { CFrame }, spots = { CFrame }, trouble = CFrame }
		PlaceInside.standing(parent, cf, item, info)     what stands on a set spot
		PlaceInside.broken(parent, cf, id)               what is wrong, where it can be put right

	Under 3,000 triangles with everything in it (tests/property_check).
]]

local PlaceInside = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local ForgePlace = require(script.Parent:WaitForChild("ForgePlace")) :: any
local PlaceLook = require(script.Parent:WaitForChild("PlaceLook")) :: any

-- how big each tier is inside (studs)
PlaceInside.SIZE = { { w = 42, d = 36, h = 13 }, { w = 54, d = 44, h = 15 }, { w = 66, d = 54, h = 18 }, { w = 78, d = 60, h = 20 } }

local INK, PEARL, STONE, BRASS = C(38, 44, 54), C(230, 226, 216), C(150, 148, 144), C(196, 150, 78)
local IRON, STEEL, WOOD, WOOD_LO, PALE = C(58, 62, 70), C(142, 150, 162), C(138, 98, 66), C(78, 56, 42), C(192, 160, 118)
local WARM, GREEN, LEAF, RED = C(255, 214, 160), C(74, 176, 128), C(74, 116, 74), C(176, 62, 56)
local GLASS = C(120, 156, 176)

-- floor, wall and the light of each kind
local ROOM: { [string]: any } = {
	cafe = { floor = C(150, 112, 80), mat = M.WoodPlanks, wall = C(222, 206, 180), accent = C(206, 122, 74) },
	gear_shop = { floor = C(134, 104, 76), mat = M.WoodPlanks, wall = C(198, 204, 190), accent = C(200, 148, 74) },
	workshop = { floor = C(96, 92, 90), mat = M.Slate, wall = C(128, 104, 92), accent = C(204, 116, 66) },
	crystal_firm = { floor = C(82, 94, 112), mat = M.Marble, wall = C(204, 212, 222), accent = C(110, 172, 212) },
	clinic = { floor = C(196, 204, 202), mat = M.SmoothPlastic, wall = C(234, 238, 236), accent = GREEN },
	studio = { floor = C(70, 66, 80), mat = M.Fabric, wall = C(96, 90, 112), accent = C(206, 92, 104) },
	warehouse = { floor = C(128, 128, 126), mat = M.Concrete, wall = C(150, 154, 156), accent = C(222, 168, 72) },
	refinery = { floor = C(92, 96, 100), mat = M.DiamondPlate, wall = C(126, 134, 140), accent = C(104, 178, 196) },
	private_gate = { floor = C(84, 84, 94), mat = M.Slate, wall = C(112, 114, 128), accent = C(104, 148, 226) },
	aircraft = { floor = C(138, 142, 146), mat = M.Concrete, wall = C(168, 176, 184), accent = C(222, 108, 74) },
	island = { floor = C(168, 136, 98), mat = M.WoodPlanks, wall = C(214, 222, 222), accent = C(76, 128, 168) },
	guards = { floor = C(104, 84, 68), mat = M.WoodPlanks, wall = C(134, 140, 128), accent = C(168, 62, 58) },
	training_hall = { floor = C(176, 136, 92), mat = M.WoodPlanks, wall = C(226, 214, 192), accent = C(178, 66, 54) },
	lab = { floor = C(190, 196, 206), mat = M.Marble, wall = C(222, 226, 234), accent = C(138, 118, 206) },
	academy = { floor = C(152, 118, 84), mat = M.WoodPlanks, wall = C(232, 222, 198), accent = C(64, 98, 132) },
	guild_tower = { floor = C(92, 78, 70), mat = M.Marble, wall = C(150, 154, 166), accent = BRASS },
	holdings = { floor = C(88, 78, 72), mat = M.Marble, wall = C(210, 206, 198), accent = C(206, 176, 104) },
}
PlaceInside.ROOM = ROOM

-- ── a pen, and the furniture every kind is made of ──────────────────────────
type Pen = (string, number, number, number, number, number, number, Color3, any?, boolean?, CFrame?, any?) -> Part
local function penAt(model: Instance, base: CFrame): Pen
	return function(name, x, y, z, w, h, d, color, mat, solid, turn, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanTouch = true, false
		p.CanCollide, p.CanQuery = solid == true, solid == true
		p.CastShadow = false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size = V(w, h, d)
		p.CFrame = base * CFrame.new(x, y, z) * (turn or CFrame.new())
		p.Color, p.Material = color, mat or M.SmoothPlastic
		p.Parent = model
		return p
	end
end
PlaceInside.pen = penAt
local ROD, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = CFrame.Angles(0, 0, rad(90))

local F: { [string]: any } = {}
function F.counter(b: Pen, x: number, z: number, w: number, top: Color3, front: Color3)
	b("Counter", x, 1.6, z, w, 3.2, 2.4, front, M.Wood, true)
	b("CounterTop", x, 3.35, z, w + 0.5, 0.3, 2.9, top, M.Marble)
	b("CounterFoot", x, 0.3, z + 1.25, w, 0.6, 0.2, INK)
end
function F.shelf(b: Pen, x: number, z: number, w: number, goods: { Color3 }, side: number?)
	-- (side: 0 against the back wall, 1 against the right one, -1 against the left)
	local s = side or 0
	local along = s ~= 0
	local function box(n: string, a: number, y: number, out: number, l: number, h: number, t: number, col: Color3, m: any?, solid: boolean?)
		if along then
			b(n, x + out * -s, y, z + a, t, h, l, col, m, solid)
		else
			b(n, x + a, y, z + out, l, h, t, col, m, solid)
		end
	end
	box("ShelfBack", 0, 3.6, 0, w, 7.2, 0.4, WOOD_LO, M.Wood, true)
	for k = 1, 3 do
		box("ShelfBoard", 0, k * 2, 0.9, w, 0.25, 1.6, WOOD, M.Wood)
		-- (goods in runs, not one by one)
		local n = 3
		for g = 1, n do
			local l = w / n - 0.7
			local h = 0.7 + (g * k % 3) * 0.3
			box("Goods", (g - (n + 1) / 2) * (w / n), k * 2 + 0.12 + h / 2, 0.9, l, h, 1, goods[(g + k) % #goods + 1])
		end
	end
end
function F.table(b: Pen, x: number, z: number, top: Color3, seat: Color3, round: boolean?)
	b("Table", x, 2.6, z, if round then 0.3 else 4, if round then 4 else 0.3, if round then 4 else 3, top, M.Wood, true, if round then UP else nil, if round then ROD else nil)
	b("TableLeg", x, 1.25, z, 0.6, 2.5, 0.6, IRON, M.Metal)
	for _, s in { -1, 1 } do
		b("Seat", x + s * 3.1, 1.5, z, 1.7, 0.3, 1.7, seat, M.Fabric)
		b("SeatBack", x + s * 3.9, 2.6, z, 0.25, 2, 1.7, seat, M.Wood)
		b("SeatLeg", x + s * 3.1, 0.7, z, 0.4, 1.4, 0.4, IRON, M.Metal)
	end
end
function F.bed(b: Pen, x: number, z: number, cloth: Color3)
	b("BedFrame", x, 0.9, z, 4, 0.8, 7.4, STEEL, M.Metal, true)
	b("Mattress", x, 1.6, z, 3.7, 0.7, 7.1, PEARL, M.Fabric)
	b("Blanket", x, 1.75, z + 1.2, 3.9, 0.6, 4.6, cloth, M.Fabric)
	b("Pillow", x, 2.1, z - 2.6, 2.6, 0.5, 1.3, C(250, 250, 250), M.Fabric)
end
function F.crates(b: Pen, x: number, z: number, high: number, tone: Color3)
	for k = 0, high - 1 do
		local s = 4 - k * 0.5
		b("Crate", x + (k % 2) * 0.5, 2 + k * 3.8, z, s, 3.8, s, tone:Lerp(WOOD_LO, k * 0.15), M.WoodPlanks, true, CFrame.Angles(0, rad(k * 17), 0))
		b("CrateBand", x + (k % 2) * 0.5, 2 + k * 3.8, z, s + 0.12, 0.5, s + 0.12, IRON, M.Metal, false, CFrame.Angles(0, rad(k * 17), 0))
	end
end
function F.vat(b: Pen, x: number, z: number, r: number, h: number, glow: Color3)
	b("Vat", x, h / 2, z, h, r * 2, r * 2, STEEL, M.Metal, true, UP, ROD)
	b("VatRim", x, h, z, 0.5, r * 2 + 0.7, r * 2 + 0.7, IRON, M.Metal, false, UP, ROD)
	b("VatGlow", x, h + 0.06, z, 0.5, r * 1.7, r * 1.7, glow, M.Neon, false, UP, ROD)
	b("VatPipe", x, h + 2.4, z - r * 0.6, 5, 0.8, 0.8, C(172, 116, 76), M.Metal, false, UP, ROD)
end
function F.board(b: Pen, x: number, y: number, z: number, w: number, h: number, tone: Color3, side: number?)
	local along = (side or 0) ~= 0
	b("BoardFrame", x, y, z, if along then 0.3 else w + 0.7, h + 0.7, if along then w + 0.7 else 0.3, WOOD_LO, M.Wood)
	return b("Board", x - (side or 0) * 0.2, y, z + (if along then 0 else 0.2), if along then 0.2 else w, h, if along then w else 0.2, tone)
end
function F.plant(b: Pen, x: number, z: number)
	b("Pot", x, 0.9, z, 1.8, 1.8, 1.8, C(168, 104, 74), M.Slate)
	b("Leaf", x, 3.4, z, 1.5, 3.6, 1.5, LEAF, M.Grass, false, CFrame.Angles(0, rad(45), 0))
	b("Leaf", x, 3, z, 2.2, 2, 2.2, LEAF:Lerp(C(120, 160, 90), 0.4), M.Grass)
end
function F.dummy(b: Pen, x: number, z: number, tone: Color3)
	b("DummyPost", x, 1.6, z, 0.6, 3.2, 0.6, WOOD_LO, M.Wood)
	b("Dummy", x, 3.8, z, 2, 2.6, 1.3, PALE, M.Fabric, true)
	b("DummyHead", x, 5.8, z, 1.2, 1.2, 1.2, PALE, M.Fabric, false, nil, BALL)
	b("DummyArms", x, 4.3, z, 4, 0.5, 0.5, WOOD, M.Wood)
	b("DummyMark", x, 3.9, z + 0.7, 1, 1, 0.1, tone)
end
function F.rackOf(b: Pen, x: number, z: number, side: number, tone: Color3)
	b("RackFrame", x, 3, z, 0.4, 6, 7, WOOD_LO, M.Wood, true)
	for k = -1, 1 do
		b("RackBlade", x - side * 0.4, 3.3, z + k * 2.1, 0.2, 4.6, 0.5, STEEL, M.Metal, false, CFrame.Angles(rad(k * 6), 0, 0))
		b("RackGrip", x - side * 0.4, 1.2, z + k * 2.1, 0.3, 1.2, 0.35, tone, M.Fabric)
	end
end

-- ── what fills each kind, and what stands in the middle of it ───────────────
-- fill(b, t, hw, hd, tone): this kind's own things; returns the part the main prompt goes on. The
-- aisle (|x| < 4) and the two work places (at |x| > hw - 7, z -2..4) stay clear; t is the tier
local FILL: { [string]: any } = {}
function FILL.cafe(b, t, hw, hd, tone)
	F.counter(b, 0, -hd + 6.5, 16 + t * 3, PEARL, WOOD_LO)
	b("Machine", -4, 4.6, -hd + 6.3, 3.4, 2.3, 1.7, STEEL, M.Metal)
	b("MachineTop", -4, 5.9, -hd + 6.3, 3.6, 0.3, 1.9, tone, M.Metal)
	b("CakeGlass", 5, 4.4, -hd + 6.4, 4, 1.7, 1.8, GLASS, M.Glass).Transparency = 0.4
	b("Cakes", 5, 3.9, -hd + 6.4, 3.4, 0.6, 1.2, C(236, 190, 150))
	F.shelf(b, 0, -hd + 0.5, 14, { C(120, 78, 54), PEARL, tone })
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			F.table(b, s * (hw * 0.44), -hd + 9 + row * 6.2, PALE, tone, true)
		end
	end
	local till = b("Till", 0, 4, -hd + 6.6, 2, 1.1, 1.6, INK, M.Metal)
	b("TillScreen", 0, 5, -hd + 6.3, 1.7, 1.1, 0.2, C(120, 190, 160))
	return till
end
function FILL.gear_shop(b, t, hw, hd, tone)
	F.counter(b, 0, -hd + 6.5, 14, PALE, WOOD_LO)
	F.shelf(b, 0, -hd + 0.5, 18, { RED, tone, C(76, 124, 156) })
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 8 + row * 5.6
			b("Stand", s * hw * 0.42, 1.4, z, 5, 2.8, 2.6, WOOD, M.WoodPlanks, true)
			b("StandGoods", s * hw * 0.42, 3.2, z, 4.4, 0.9, 2, ({ RED, C(76, 124, 156), tone })[row % 3 + 1])
			b("StandCard", s * hw * 0.42, 3.9, z + 1.2, 1.4, 0.8, 0.1, PEARL)
		end
	end
	F.rackOf(b, hw - 0.6, -hd + 7, 1, tone)
	return b("GearRack", 0, 4.3, -hd + 6.5, 4, 0.6, 1.2, STEEL, M.Metal)
end
function FILL.workshop(b, t, hw, hd, tone, model, at)
	-- (the anvil, its hearth and trough: Hunter/ForgePlace; each client that is near draws them)
	local spot = CFrame.new(at + V(0, 0, -hd + 11))
	local bench = b("ForgeBench", 0, 1.3, -hd + 11, 3.2, 1.4, 2.4, IRON, M.Slate, true)
	ForgePlace.solid(model, spot, bench, { room = true, tier = t })
	for _, s in { -1, 1 } do
		F.rackOf(b, s * (hw - 0.6), -hd + 6, s, tone)
		b("Barrel", s * (hw - 3), 1.6, -hd + 12.5, 3.2, 2.6, 2.6, WOOD, M.Wood, true, UP, ROD)
	end
	for k = 1, t do
		b("OrderBench", hw * 0.45 * (if k % 2 == 0 then -1 else 1), 1.5, hd * 0.1 + k * 3, 6, 3, 2.4, WOOD, M.WoodPlanks, true)
		b("Order", hw * 0.45 * (if k % 2 == 0 then -1 else 1), 3.2, hd * 0.1 + k * 3, 4.4, 0.3, 0.6, STEEL, M.Metal, false, CFrame.Angles(0, rad(k * 11), 0))
	end
	F.board(b, 0, 8.4, -hd + 0.3, 10, 3, C(64, 60, 58))
	return bench
end
function FILL.crystal_firm(b, t, hw, hd, tone)
	F.counter(b, 0, -hd + 7, 14, PEARL, INK)
	b("ScaleArm", 0, 5.6, -hd + 7, 5, 0.25, 0.25, BRASS, M.Metal)
	b("ScalePost", 0, 4.5, -hd + 7, 0.3, 2.2, 0.3, BRASS, M.Metal)
	for _, s in { -1, 1 } do
		b("ScalePan", s * 2.3, 4.5, -hd + 7, 0.2, 1.5, 1.5, BRASS, M.Metal, false, UP, ROD)
	end
	local col = { C(120, 196, 226), C(168, 130, 222), C(236, 176, 92), C(116, 206, 150) }
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 8 + row * 6
			b("Case", s * hw * 0.42, 1.4, z, 5, 2.8, 2.6, INK, M.Wood, true)
			b("CaseGlass", s * hw * 0.42, 3.6, z, 4.8, 1.6, 2.4, GLASS, M.Glass).Transparency = 0.55
			for k = -1, 1 do
				b("Crystal", s * hw * 0.42 + k * 1.4, 3.4, z, 0.7, 1.2, 0.7, col[(row + k + s) % #col + 1], M.Glass, false, CFrame.Angles(rad(12), rad(45), rad(k * 10)))
			end
		end
	end
	b("Vault", 0, 4.4, -hd + 1, 1.4, 8, 8, STEEL, M.Metal, true, CFrame.Angles(0, rad(90), 0), ROD)
	b("VaultWheel", 0, 4.4, -hd + 1.9, 0.4, 2.6, 2.6, BRASS, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
	return b("Scales", 0, 3.7, -hd + 7, 2, 0.5, 1.4, BRASS, M.Metal)
end
function FILL.clinic(b, t, hw, hd, tone)
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 2 + row * 6 - (if row == 1 then 2 else 0)
			if z < hd - 14 then
				F.bed(b, s * hw * 0.55, z + 1, tone)
				b("Screen", s * hw * 0.55, 3.2, z + 5.2, 5, 5.4, 0.2, C(206, 226, 220), M.Fabric)
			end
		end
	end
	F.shelf(b, 0, -hd + 0.5, 12, { tone, PEARL, C(210, 120, 110) })
	F.counter(b, 0, -hd + 7, 8, PEARL, tone)
	b("CrossA", 0, 9.6, -hd + 0.4, 3.4, 1.1, 0.3, tone)
	b("CrossB", 0, 9.6, -hd + 0.4, 1.1, 3.4, 0.3, tone)
	return b("HealLamp", 0, 4.6, -hd + 7, 1.4, 2, 1.4, C(150, 240, 200), M.Glass)
end
function FILL.studio(b, t, hw, hd, tone)
	b("Stage", 0, 0.4, -hd + 8, 22 + t * 3, 0.8, 12, INK, M.Wood, true)
	b("Backdrop", 0, 5.4, -hd + 1.6, 22 + t * 3, 9, 0.4, tone:Lerp(INK, 0.35))
	b("Skyline", 0, 3.6, -hd + 1.9, 20, 3, 0.2, C(60, 66, 96))
	b("Sofa", -4.5, 1.8, -hd + 7, 6, 1.6, 2.6, tone, M.Fabric, true)
	b("SofaBack", -4.5, 3.1, -hd + 5.9, 6, 2, 0.7, tone, M.Fabric)
	local desk = b("StageDesk", 4.5, 2.1, -hd + 11, 5.4, 2.6, 2.2, PEARL, M.Marble, true)
	b("Mic", 4, 4, -hd + 11, 0.35, 1.2, 0.35, IRON, M.Metal)
	for k = 1, t + 1 do
		local x = (k - (t + 2) / 2) * 8
		b("CameraBody", x, 4.6, hd * 0.12, 1.6, 1.6, 2.8, INK)
		b("CameraEye", x, 4.6, hd * 0.12 - 1.7, 0.9, 0.9, 0.9, GLASS, M.Glass, false, nil, BALL)
		b("CameraLeg", x, 1.9, hd * 0.12, 0.6, 3.8, 0.6, IRON, M.Metal, true)
	end
	for _, s in { -1, 1 } do
		b("StageLamp", s * 9, 10.6, -hd + 13, 2, 1.2, 2, WARM, M.Neon, false, CFrame.Angles(rad(35), 0, 0))
	end
	return desk
end
function FILL.warehouse(b, t, hw, hd, tone)
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			F.crates(b, s * hw * 0.46, -hd + 3 + row * 6.4, if (row + s) % 2 == 0 then 3 else 2, ({ WOOD, C(96, 118, 128), PALE })[row % 3 + 1])
		end
	end
	F.shelf(b, -hw * 0.45, -hd + 0.5, 12, { tone, C(96, 118, 128), WOOD })
	F.shelf(b, hw * 0.45, -hd + 0.5, 12, { C(96, 118, 128), tone, PALE })
	b("AisleLine", 4.4, 0.04, 0, 0.4, 0.06, hd * 1.7, tone)
	b("AisleLine", -4.4, 0.04, 0, 0.4, 0.06, hd * 1.7, tone)
	F.rackOf(b, 0, -hd + 5, 1, tone)
	return b("GearRack", 0, 2, -hd + 5, 3, 4, 3, WOOD_LO, M.WoodPlanks, true)
end
function FILL.refinery(b, t, hw, hd, tone)
	F.vat(b, 0, -hd + 8, 4.5, 5.6, tone)
	for k = 1, t do
		local s = if k % 2 == 0 then -1 else 1
		F.vat(b, s * hw * 0.52, -hd + 6 + ((k - 1) // 2) * 9, 3, 6 + k, tone:Lerp(C(168, 130, 222), k * 0.2))
	end
	b("Pipe", 0, 9.6, -hd + 5, hw * 1.7, 0.9, 0.9, C(172, 116, 76), M.Metal, false, nil, ROD)
	b("Furnace", 0, 4, -hd + 1.6, 12, 8, 2.6, IRON, M.Metal, true)
	b("FurnaceMouth", 0, 2.4, -hd + 3, 5, 2.4, 0.2, C(255, 150, 80), M.Neon)
	return b("Controls", 5.6, 2.2, -hd + 12, 3, 4.4, 1.4, tone:Lerp(INK, 0.5), M.Metal, true)
end
function FILL.private_gate(b, t, hw, hd, tone)
	b("Dais", 0, 0.5, -hd + 8, 18, 1, 12, C(66, 66, 78), M.Slate, true)
	for _, s in { -1, 1 } do
		b("GatePost", s * 6, 6, -hd + 5, 2.4, 11, 2.4, C(56, 58, 72), M.Slate, true)
		b("GateRune", s * 6, 6, -hd + 6.25, 0.5, 8, 0.1, tone, M.Neon)
	end
	b("GateLintel", 0, 12, -hd + 5, 15.4, 2, 2.8, C(56, 58, 72), M.Slate)
	local veil = b("Veil", 0, 6, -hd + 5, 9.8, 10, 0.3, tone:Lerp(C(30, 40, 90), 0.35), M.Glass)
	veil.Transparency = 0.25
	for k = 1, t + 1 do
		for _, s in { -1, 1 } do
			b("Pillar", s * hw * 0.55, 5, -hd + 6 + k * 7, 10, 2.4, 2.4, STONE, M.Slate, true, UP, ROD)
			b("PillarRune", s * hw * 0.55, 5, -hd + 6 + k * 7, 0.4, 2.7, 2.7, tone, M.Neon, false, UP, ROD)
		end
	end
	local seal = b("Seal", 0, 2.6, -hd + 15.5, 2.4, 3.2, 1.4, C(56, 58, 72), M.Slate, true)
	b("SealRune", 0, 3.3, -hd + 16.25, 1.2, 1.2, 0.1, tone, M.Neon, false, CFrame.Angles(0, 0, rad(45)))
	return seal
end
function FILL.aircraft(b, t, hw, hd, tone)
	b("Pad", 0, 0.05, -hd + 12, 0.1, 20, 20, C(96, 100, 106), M.Concrete, false, UP, ROD)
	if t == 1 then
		b("Cabin", 0, 4.4, -hd + 12, 5.4, 4.6, 8, tone, M.Metal, true)
		b("CabinGlass", 0, 4.8, -hd + 16.2, 4.6, 3, 1.2, GLASS, M.Glass)
		b("Tail", 0, 5.4, -hd + 5, 1.2, 1.4, 8, tone, M.Metal)
		b("TailFin", 0, 7, -hd + 1.8, 0.4, 3, 1.8, PEARL, M.Metal)
		b("Mast", 0, 7.4, -hd + 12, 0.6, 1.6, 0.6, IRON, M.Metal)
		b("Rotor", 0, 8.3, -hd + 12, 20, 0.2, 1, INK, M.Metal, false, CFrame.Angles(0, rad(28), 0))
		b("Rotor", 0, 8.3, -hd + 12, 1, 0.2, 20, INK, M.Metal, false, CFrame.Angles(0, rad(28), 0))
		for _, s in { -1, 1 } do
			b("Skid", s * 2.6, 0.7, -hd + 12, 0.4, 0.4, 10, IRON, M.Metal)
		end
	else
		b("Fuselage", 0, 5, -hd + 13, 22, 5, 5, PEARL, M.Metal, true, CFrame.Angles(0, rad(90), 0), ROD)
		b("Nose", 0, 5, -hd + 24, 5, 5, 5, PEARL, M.Metal, false, nil, BALL)
		b("Stripe", 0, 4.6, -hd + 13, 5.2, 0.7, 20, tone, M.Metal)
		b("Wing", 0, 3.8, -hd + 12, 34, 0.5, 5, STEEL, M.Metal)
		b("Fin", 0, 9, -hd + 3.6, 0.5, 5, 4, tone, M.Metal)
		for _, s in { -1, 1 } do
			b("Engine", s * 7, 2.6, -hd + 12.6, 5, 2.4, 2.4, IRON, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
		end
	end
	F.crates(b, hw - 5, -hd + 5, 2, PALE)
	return b("FlightDesk", -hw * 0.5, 1.7, hd * 0.18, 4.4, 3.4, 2, INK, M.Metal, true)
end
function FILL.island(b, t, hw, hd, tone)
	b("Water", 0, 0.06, -hd + 9, 22, 0.1, 16, C(76, 128, 156), M.Glass)
	b("Hull", 0, 1.2, -hd + 9, 5.6, 1.8, 14, C(214, 88, 74), M.Wood, true)
	b("Bow", 0, 1.4, -hd + 16.4, 4, 2, 4, C(214, 88, 74), M.Wood, false, CFrame.Angles(0, rad(45), 0))
	b("Deck", 0, 2.2, -hd + 9, 4.8, 0.3, 13, PALE, M.WoodPlanks)
	b("Wheelhouse", 0, 4.2, -hd + 7, 3.8, 3.8, 4.4, PEARL, M.Wood)
	b("WheelGlass", 0, 4.8, -hd + 9.3, 3.2, 1.6, 0.2, GLASS, M.Glass)
	b("BoatMast", 0, 7.4, -hd + 10, 0.4, 7, 0.4, WOOD, M.Wood)
	for _, s in { -1, 1 } do
		b("Pier", s * 9, 0.7, -hd + 9, 4, 1.4, 16, WOOD, M.WoodPlanks, true)
		for k = 0, 1 do
			b("Bollard", s * 7.4, 2, -hd + 5 + k * 9, 0.8, 1.4, 0.8, IRON, M.Metal)
		end
	end
	if t >= 2 then
		b("Hammock", hw * 0.62, 2.4, hd * 0.05, 6, 0.4, 2.4, tone, M.Fabric)
		F.plant(b, hw - 4, -hd + 4)
	end
	return b("Kettle", hw * 0.45, 2.2, hd * 0.3, 2.6, 4.4, 2, WOOD, M.WoodPlanks, true)
end
function FILL.guards(b, t, hw, hd, tone)
	for row = 1, t + 1 do
		F.rackOf(b, hw - 0.6, -hd + 1 + row * 7.6, 1, tone)
		b("Bunk", -hw + 4, 1.4, -hd + 0.5 + row * 8, 4, 0.7, 7, WOOD, M.Wood, true)
		b("BunkTop", -hw + 4, 5, -hd + 0.5 + row * 8, 4, 0.7, 7, WOOD, M.Wood, true)
		b("BunkCloth", -hw + 4, 1.9, -hd + 0.5 + row * 8, 3.6, 0.4, 6.4, tone, M.Fabric)
	end
	b("MapTable", 0, 1.6, -hd + 9, 9, 3.2, 5, WOOD_LO, M.WoodPlanks, true)
	local map = b("CityPlan", 0, 3.3, -hd + 9, 8, 0.2, 4.2, C(214, 200, 166), M.Fabric)
	for k = 1, 3 do
		b("Pin", -3 + k * 1.6, 3.7, -hd + 8 + k % 2, 0.35, 0.8, 0.35, tone)
	end
	F.board(b, 0, 6.6, -hd + 0.3, 11, 5, C(94, 104, 96))
	return map
end
function FILL.training_hall(b, t, hw, hd, tone)
	b("Mat", 0, 0.1, -hd + 11, 18 + t * 3, 0.2, 14, C(74, 98, 132), M.Fabric)
	b("MatRing", 0, 0.16, -hd + 11, 0.2, 11, 11, C(214, 204, 176), M.Fabric, false, UP, ROD)
	for k = 1, t + 2 do
		F.dummy(b, (k - (t + 3) / 2) * 6.4, -hd + 3, tone)
	end
	F.rackOf(b, hw - 0.6, -hd + 9, 1, tone)
	F.rackOf(b, -hw + 0.6, -hd + 9, -1, tone)
	for _, s in { -1, 1 } do
		b("HallBanner", s * 9, 8, -hd + 0.4, 3, 7, 0.2, tone, M.Fabric)
	end
	return b("Gong", 0, 5.6, -hd + 0.9, 0.5, 5, 5, BRASS, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
end
function FILL.lab(b, t, hw, hd, tone)
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 5 + row * 6
			b("Bench", s * hw * 0.42, 1.6, z, 8, 3.2, 2.6, PEARL, M.SmoothPlastic, true)
			b("Jar", s * hw * 0.42 - 2, 4.2, z, 2, 1.4, 1.4, tone:Lerp(GREEN, row % 2 * 0.6), M.Glass, false, UP, ROD)
			b("Lens", s * hw * 0.42 + 2, 4.2, z, 1, 2, 1, IRON, M.Metal, false, CFrame.Angles(rad(-20), 0, 0))
		end
	end
	b("Core", 0, 3.4, -hd + 6, 5.4, 4, 4, GLASS, M.Glass, true, UP, ROD).Transparency = 0.5
	b("CoreStone", 0, 3.6, -hd + 6, 1.5, 2.8, 1.5, tone, M.Neon, false, CFrame.Angles(rad(14), rad(45), 0))
	b("CoreFoot", 0, 0.5, -hd + 6, 1, 5.4, 5.4, IRON, M.Metal, false, UP, ROD)
	b("CoreCap", 0, 6.4, -hd + 6, 0.8, 5, 5, IRON, M.Metal, false, UP, ROD)
	F.board(b, 0, 9, -hd + 0.3, 14, 4, C(58, 74, 92))
	return b("Controls", 0, 1.8, -hd + 10.4, 4, 3.6, 1.4, INK, M.Metal, true)
end
function FILL.academy(b, t, hw, hd, tone)
	local boardP = F.board(b, 0, 5.8, -hd + 0.3, 16, 6, C(50, 78, 68))
	b("ChalkLine", -2, 6.6, -hd + 0.65, 9, 0.2, 0.05, PEARL)
	b("ChalkLine", -3.4, 5.4, -hd + 0.65, 6, 0.2, 0.05, PEARL)
	b("Podium", 0, 0.4, -hd + 5, 18, 0.8, 7, WOOD_LO, M.WoodPlanks, true)
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 7 + row * 5
			b("SchoolDesk", s * hw * 0.42, 2.3, z, 8, 0.4, 2.2, PALE, M.Wood, true)
			b("DeskSide", s * hw * 0.42, 1.1, z, 7.2, 2.2, 0.3, WOOD, M.Wood)
			b("Bench", s * hw * 0.42, 1.2, z + 2.1, 8, 0.4, 1.3, WOOD, M.Wood)
			b("Books", s * hw * 0.42 + 2, 2.8, z, 1.4, 0.6, 1, tone)
		end
	end
	F.dummy(b, hw - 4, -hd + 5, tone)
	local _ = boardP
	return b("TeacherDesk", 0, 2.2, -hd + 6, 6, 2.8, 2.4, WOOD, M.Wood, true)
end
function FILL.guild_tower(b, t, hw, hd, tone)
	b("LongTable", 0, 2.7, -hd + 13, 6, 0.6, 12, WOOD_LO, M.Wood, true)
	b("LongFoot", 0, 1.2, -hd + 13, 3, 2.4, 10, WOOD_LO, M.Wood)
	for k = -1, 1 do
		for _, s in { -1, 1 } do
			b("Chair", s * 4.6, 1.5, -hd + 13 + k * 4, 1.8, 0.4, 1.8, tone:Lerp(INK, 0.4), M.Fabric)
			b("ChairBack", s * 5.5, 3, -hd + 13 + k * 4, 0.3, 3.4, 1.8, WOOD, M.Wood)
		end
	end
	b("SeatOfHonour", 0, 1.8, -hd + 3.4, 4, 3.6, 3, tone, M.Fabric, true)
	b("SeatBack", 0, 5, -hd + 2, 4.4, 8, 0.8, WOOD_LO, M.Wood)
	for k = 1, t + 1 do
		for _, s in { -1, 1 } do
			b("Column", s * hw * 0.6, 6, -hd + 3 + k * 8, 12, 2.6, 2.6, STONE, M.Marble, true, UP, ROD)
			b("GuildBanner", s * (hw - 0.5), 8, -hd + 3 + k * 8, 0.2, 8, 3.4, tone:Lerp(RED, 0.35), M.Fabric)
		end
	end
	return b("Ledger", 0, 3.2, -hd + 9, 2.6, 0.4, 1.8, C(214, 200, 166), M.Fabric)
end
function FILL.holdings(b, t, hw, hd, tone)
	b("BigDesk", 0, 1.9, -hd + 8, 13, 3.8, 3.4, WOOD_LO, M.Wood, true)
	b("BigDeskTop", 0, 3.9, -hd + 8, 13.8, 0.3, 4, INK, M.Marble)
	b("DeskChair", 0, 3, -hd + 4.4, 2.8, 5, 0.6, INK, M.Fabric)
	b("CityWindow", 0, 7.4, -hd + 0.2, hw * 1.5, 9, 0.2, C(108, 146, 172), M.Glass)
	for k = 0, 8 do
		b("CityFar", (k - 4) * hw * 0.17, 4.4 + (k * 7 % 5) * 0.5, -hd + 0.35, 3, 2.6 + (k * 7 % 5), 0.1, C(74, 94, 118))
	end
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + 8 + row * 6.4
			b("Office", s * hw * 0.46, 1.5, z, 7, 3, 2.6, WOOD, M.Wood, true)
			b("OfficeScreen", s * hw * 0.46, 4, z, 2.6, 1.8, 0.2, C(96, 150, 176))
			b("OfficeSeat", s * hw * 0.46, 1.6, z - 2.6, 1.8, 0.4, 1.8, tone, M.Fabric)
		end
	end
	return b("Contract", 0, 4.15, -hd + 8, 2.4, 0.2, 1.6, PEARL, M.Fabric)
end
PlaceInside.FILL = FILL

-- the two bits of work: what stands at each (left, right), by kind
local STEP: { [string]: { any } } = {
	cafe = { { "pot" }, { "tray" } }, gear_shop = { { "crate" }, { "table" } }, workshop = { { "fire" }, { "block" } },
	crystal_firm = { { "table" }, { "press" } }, clinic = { { "pot" }, { "tray" } }, studio = { { "panel" }, { "panel" } },
	warehouse = { { "crate" }, { "cart" } }, refinery = { { "cart" }, { "panel" } }, private_gate = { { "panel" }, { "table" } },
	aircraft = { { "panel" }, { "cart" } }, island = { { "crate" }, { "block" } }, guards = { { "table" }, { "panel" } },
	training_hall = { { "crate" }, { "block" } }, lab = { { "panel" }, { "press" } }, academy = { { "table" }, { "table" } },
	guild_tower = { { "table" }, { "press" } }, holdings = { { "table" }, { "press" } },
}
local function station(b: Pen, x: number, z: number, kind: string, tone: Color3, name: string): Part
	local host
	if kind == "crate" then
		host = b(name, x, 1.8, z, 3.6, 3.6, 3.6, WOOD, M.WoodPlanks, true)
		b("StepTop", x, 3.75, z, 3.2, 0.3, 3.2, tone)
	elseif kind == "cart" then
		host = b(name, x, 2, z, 4.4, 1.8, 3.2, STEEL, M.Metal, true)
		b("StepLoad", x, 3.2, z, 3.8, 0.8, 2.6, tone)
		b("StepWheel", x, 0.7, z, 3.6, 1.4, 1.4, IRON, M.Metal, false, nil, ROD)
	elseif kind == "fire" then
		host = b(name, x, 1.5, z, 4.2, 3, 4.2, C(92, 74, 68), M.Brick, true)
		b("StepCoals", x, 3.1, z, 3, 0.4, 3, C(255, 140, 70), M.Neon)
	elseif kind == "block" then
		host = b(name, x, 1.4, z, 2.8, 2.4, 2.4, WOOD_LO, M.Wood, true, UP, ROD)
		b("StepTop", x, 2.9, z, 2.8, 0.6, 1.4, IRON, M.Metal)
	elseif kind == "pot" then
		host = b(name, x, 1.6, z, 4, 3.2, 3, STEEL, M.Metal, true)
		b("StepPot", x, 4, z, 1.6, 1.8, 1.8, tone, M.Metal, false, UP, ROD)
	elseif kind == "panel" then
		host = b(name, x, 2.4, z, 3.6, 4.8, 1.6, INK, M.Metal, true)
		b("StepScreen", x, 3.5, z + 0.85, 2.8, 1.6, 0.1, tone)
	elseif kind == "press" then
		host = b(name, x, 1.6, z, 3.6, 3.2, 2.8, WOOD, M.Wood, true)
		b("StepPress", x, 4.2, z, 0.6, 2, 0.6, IRON, M.Metal)
		b("StepArm", x, 5.1, z, 3, 0.4, 0.4, BRASS, M.Metal)
	else
		host = b(name, x, 1.6, z, 4.4, 3.2, 2.8, WOOD, M.Wood, true)
		b("StepTop", x, 3.4, z, 3, 0.4, 1.8, tone)
	end
	return host
end

function PlaceInside.sizeOf(tier: number): any
	return PlaceInside.SIZE[math.clamp(math.floor(tier), 1, #PlaceInside.SIZE)]
end

function PlaceInside.build(parent: Instance?, at: Vector3, id: string, tier: number, opts: any?): any
	local o = opts or {}
	local t = math.clamp(math.floor(tier or 1), 1, #PlaceInside.SIZE)
	local z = PlaceInside.SIZE[t]
	local w, d, h = z.w, z.d, z.h
	local hw, hd = w / 2, d / 2
	local R = ROOM[id] or ROOM.cafe
	local model = Instance.new("Model")
	model.Name = "PlaceInside"
	model:SetAttribute("Place", id)
	model:SetAttribute("Tier", t)
	local b = penAt(model, CFrame.new(at))
	local trim = if t >= 3 then BRASS elseif t == 2 then PEARL else R.accent:Lerp(INK, 0.4)
	b("Floor", 0, -0.5, 0, w + 2, 1, d + 2, R.floor, R.mat, true)
	b("Ceiling", 0, h + 0.5, 0, w + 2, 1, d + 2, R.wall:Lerp(PEARL, 0.4), nil, true)
	for _, s in { -1, 1 } do
		b("Wall", s * (hw + 0.5), h / 2, 0, 1, h, d, R.wall, nil, true)
		b("Wall", s * (w + 6) / 4 + s * 0.25, h / 2, hd + 0.5, (w - 6) / 2 + 1, h, 1, R.wall, nil, true)
		b("Dado", s * (hw - 0.1), 1.8, 0, 0.3, 3.6, d, R.wall:Lerp(R.accent, 0.45))
		b("Rail", s * (hw - 0.1), 3.7, 0, 0.5, 0.3, d, trim, if t >= 3 then M.Metal else M.Wood)
		b("Cornice", s * (hw - 0.3), h - 0.5, 0, 0.8, 0.9, d, trim)
	end
	b("Wall", 0, h / 2, -hd - 0.5, w + 2, h, 1, R.wall, nil, true)
	b("Wall", 0, 9 + (h - 9) / 2, hd + 0.5, 6, h - 9, 1, R.wall, nil, true)
	b("Cornice", 0, h - 0.5, -hd + 0.3, w, 0.9, 0.8, trim)
	b("Runner", 0, 0.05, hd * 0.3, 6, 0.1, d * 0.62, R.accent:Lerp(INK, 0.25), M.Fabric)
	-- windows on the street side, with the evening in them
	for _, s in { -1, 1 } do
		b("WindowFrame", s * hw * 0.55, 5.6, hd - 0.1, 8.6, 6.6, 0.4, trim)
		b("Window", s * hw * 0.55, 5.6, hd - 0.3, 7.8, 5.8, 0.2, C(168, 196, 214), M.Glass)
	end
	-- the front door
	local door = b("FrontDoor", 0, 4.3, hd + 0.3, 5.6, 8.6, 0.4, R.accent:Lerp(WOOD_LO, 0.5), M.Wood, true)
	b("DoorPane", 0, 6, hd + 0.05, 3.4, 3.4, 0.1, C(168, 196, 214), M.Glass)
	-- the desk, with the day book on it
	local desk = b("PlaceDesk", hw - 5, 1.7, hd - 6, 5, 3.4, 2.6, WOOD_LO, M.Wood, true)
	b("DeskTop", hw - 5, 3.5, hd - 6, 5.4, 0.25, 3, PEARL, M.Marble)
	b("DayBook", hw - 5, 3.75, hd - 6, 2, 0.3, 1.5, R.accent, M.Fabric)
	b("DeskLamp", hw - 3.2, 4.4, hd - 6, 0.8, 1.4, 0.8, WARM, M.Neon)
	local crest = b("Crest", hw - 0.2, 7.6, hd - 6, 0.3, 3, 3, o.crest or R.accent, nil, false, CFrame.Angles(rad(45), 0, 0))
	if o.owner then
		PlaceLook.words(b("OwnerPlate", hw - 0.35, 5.3, hd - 6, 0.2, 1.2, 5, INK), Enum.NormalId.Left, tostring(o.owner), PEARL, 60)
	end
	local _ = crest
	-- lamps: two rows, a light for every other one
	local n = 1 + t
	for k = 1, n do
		for _, s in { -1, 1 } do
			local lz = -hd + d * (k - 0.5) / n
			local lamp = b("Lamp", s * hw * 0.42, h - 0.5, lz, 3.4, 0.4, 3.4, WARM, M.Neon)
			if (k + (if s > 0 then 1 else 0)) % 2 == 0 or n <= 2 then
				local l = Instance.new("PointLight")
				l.Range, l.Brightness, l.Color, l.Shadows = 30, 0.95, C(255, 232, 204), false
				l.Parent = lamp
			end
		end
	end
	-- what it is for, and the two bits of work
	local use = (FILL[id] or FILL.cafe)(b, t, hw, hd, R.accent, model, at)
	local st = STEP[id] or STEP.cafe
	local steps = {
		station(b, -hw + 3.2, hd * 0.28, st[1][1], R.accent, "Work1"),
		station(b, hw - 3.2, hd * 0.12, st[2][1], R.accent, "Work2"),
	}
	F.plant(b, -hw + 2.4, hd - 2.4)
	local function look(x: number, zz: number, tx: number, tz: number): CFrame
		return CFrame.lookAt(at + V(x, 0, zz), at + V(tx, 0, tz))
	end
	local plan: any = {
		model = model, id = id, tier = t, w = w, d = d, h = h, at = at,
		spawn = CFrame.new(at + V(0, 3, hd - 5)), door = door, desk = desk, use = use, steps = steps,
		wait = { look(-hw + 6, hd - 5, 0, hd - 5), look(-hw + 9, hd - 8.5, 0, hd - 6) },
		staff = { look(3.4, -hd + 3.4, 0, hd), look(-hw + 6.4, hd * 0.28, 0, hd * 0.28), look(hw - 6.4, hd * 0.12 + 1, 0, 0) },
		trouble = CFrame.new(at + V(-hw * 0.36, 0, hd * 0.52)),
		spots = {},
	}
	-- (set spots: against the side walls, near the door, where everyone walks past)
	for k = 1, math.min(3, 1 + math.clamp(t, 1, 3) // 2 + 1) do
		local side = if k % 2 == 1 then 1 else -1
		local zz = if k == 1 then hd * 0.45 else if k == 2 then hd * 0.55 else -hd * 0.12
		plan.spots[k] = CFrame.new(at + V(side * (hw - 2), 0, zz)) * CFrame.Angles(0, if side > 0 then rad(90) else rad(-90), 0)
	end
	model.Parent = parent
	return plan
end

-- ── what stands on a set spot (cf: on the floor, its back to the wall, facing -Z) ──
local TROPHY = { C(176, 62, 56), C(92, 132, 176), C(120, 152, 84), C(168, 130, 200), C(206, 156, 84) }
function PlaceInside.standing(parent: Instance, cf: CFrame, item: string, info: any?): Model
	local model = Instance.new("Model")
	model.Name = "SetPiece"
	model:SetAttribute("Item", item)
	local b = penAt(model, cf)
	local head = string.sub(item, 1, 2)
	if head == "w_" then
		-- (a rack: the weapon on it is built by whoever calls, from the real one: info.weapon(model, cf))
		b("WeaponRack", 0, 1, 0, 5, 2, 1.6, WOOD_LO, M.Wood, true)
		b("RackBoard", 0, 4.6, 0.6, 5.4, 4.6, 0.3, INK, M.Wood)
		b("RackRim", 0, 2.1, 0, 5.2, 0.25, 1.8, BRASS, M.Metal)
		for _, s in { -1, 1 } do
			b("RackPeg", s * 1.4, 4.4, 0.2, 0.3, 0.3, 0.9, BRASS, M.Metal)
		end
		if info and info.weapon then
			pcall(info.weapon, model, cf * CFrame.new(0, 4.6, -0.25))
		end
	elseif head == "t_" then
		-- a boss's trophy: its horns on a shield, coloured by whose it was; the plate says the name
		local seed = 0
		for i = 3, #item do
			seed = (seed * 31 + string.byte(item, i)) % 9973
		end
		local tone = TROPHY[seed % #TROPHY + 1]
		b("Plinth", 0, 1.4, 0, 3, 2.8, 2, STONE, M.Marble, true)
		b("TrophyShield", 0, 5.4, 0.3, 3.4, 4, 0.5, WOOD_LO, M.Wood, false, CFrame.Angles(0, 0, rad(45)))
		b("TrophySkull", 0, 5.2, -0.4, 1.6, 2, 1.4, PEARL, M.Marble)
		b("TrophyJaw", 0, 4, -0.5, 1.1, 0.7, 1.2, PEARL, M.Marble)
		for _, s in { -1, 1 } do
			b("TrophyEye", s * 0.4, 5.4, -1.12, 0.35, 0.3, 0.1, tone, M.Neon)
			local bend = 22 + seed % 40
			b("TrophyHorn", s * 1.4, 6.4, -0.3, 0.5, 2, 0.5, tone:Lerp(INK, 0.4), M.Slate, false, CFrame.Angles(0, 0, rad(-s * bend)))
			b("TrophyHorn", s * 2.1, 7.7, -0.3, 0.35, 1.5, 0.35, tone:Lerp(PEARL, 0.3), M.Slate, false, CFrame.Angles(0, 0, rad(s * (bend - 30))))
		end
		PlaceLook.words(b("TrophyPlate", 0, 2, -1.05, 2.6, 0.8, 0.1, BRASS, M.Metal), Enum.NormalId.Front, tostring(info and info.name or "Boss"), INK, 40)
	elseif item == "f_plant" then
		F.plant(b, 0, 0)
	elseif item == "f_lamp" then
		b("LampPost", 0, 2.6, 0, 0.3, 5.2, 0.3, IRON, M.Metal)
		b("LampFoot", 0, 0.2, 0, 1.6, 0.4, 1.6, IRON, M.Metal)
		local l = b("PaperLamp", 0, 5.8, 0, 2.2, 2.4, 2.2, WARM, M.Neon)
		l.Transparency = 0.15
	elseif item == "f_books" then
		b("Bookcase", 0, 3.6, 0.4, 5, 7.2, 1.2, WOOD_LO, M.Wood, true)
		for k = 0, 2 do
			b("Books", -0.8, 1.6 + k * 2.2, -0.2, 2.6, 1.4, 0.6, ({ RED, C(64, 98, 132), LEAF })[k + 1])
			b("Books", 1.4, 1.5 + k * 2.2, -0.2, 1.4, 1.2, 0.6, ({ BRASS, PEARL, C(120, 78, 130) })[k + 1])
		end
	elseif item == "f_tank" then
		b("TankStand", 0, 1.4, 0, 5, 2.8, 2, WOOD_LO, M.Wood, true)
		b("TankWater", 0, 4.2, 0, 4.8, 2.6, 1.8, C(96, 170, 196), M.Glass).Transparency = 0.35
		b("TankSand", 0, 3.1, 0, 4.6, 0.4, 1.6, C(214, 196, 150))
		for k = -1, 1 do
			b("Fish", k * 1.3, 4.2 + k * 0.4, -0.2, 0.8, 0.4, 0.2, ({ C(236, 130, 70), C(240, 210, 90), RED })[k + 2])
		end
	elseif item == "f_clock" then
		b("ClockCase", 0, 3.6, 0, 2.2, 7.2, 1.4, WOOD, M.Wood, true)
		b("ClockFace", 0, 5.9, -0.75, 0.1, 1.6, 1.6, PEARL, nil, false, CFrame.Angles(0, rad(90), 0), ROD)
		b("ClockHand", 0, 6.2, -0.85, 0.12, 0.7, 0.06, INK)
		b("ClockSwing", 0, 2.8, -0.75, 0.8, 0.8, 0.1, BRASS, M.Metal)
	elseif item == "f_armour" then
		b("ArmourFoot", 0, 0.3, 0, 2.6, 0.6, 2, WOOD_LO, M.Wood, true)
		for _, s in { -1, 1 } do
			b("ArmourLeg", s * 0.5, 1.7, 0, 0.8, 2.2, 0.8, STEEL, M.Metal)
			b("ArmourArm", s * 1.45, 3.7, 0, 0.7, 2.2, 0.7, STEEL, M.Metal)
			b("ArmourShoulder", s * 1.4, 4.8, 0, 1.1, 0.8, 1.2, IRON, M.Metal)
		end
		b("ArmourChest", 0, 3.9, 0, 2, 2.2, 1.1, STEEL, M.Metal)
		b("ArmourHelm", 0, 5.7, 0, 1.2, 1.3, 1.2, STEEL, M.Metal)
		b("ArmourSlit", 0, 5.8, -0.62, 0.9, 0.2, 0.05, INK)
		b("ArmourPlume", 0, 6.8, 0.2, 0.3, 1.1, 1.2, RED, M.Fabric)
	elseif item == "f_piano" then
		b("Piano", 0, 2.4, 0.2, 6, 4.8, 1.8, INK, M.Wood, true)
		b("PianoLid", 0, 2.7, -1.2, 5.8, 0.4, 1.4, INK, M.Wood)
		b("PianoKeys", 0, 2.95, -1.3, 5.2, 0.12, 0.9, PEARL)
		b("PianoStool", 0, 1.2, -3, 2.4, 0.5, 1.4, RED, M.Fabric)
	elseif item == "f_globe" then
		b("GlobeStand", 0, 1.2, 0, 1.6, 2.4, 1.6, WOOD_LO, M.Wood, true)
		b("Globe", 0, 4, 0, 3, 3, 3, C(74, 118, 150), nil, false, nil, BALL)
		b("GlobeRing", 0, 4, 0, 0.2, 3.8, 3.8, BRASS, M.Metal, false, CFrame.Angles(0, 0, rad(20)), ROD)
		for k = 1, 3 do
			b("GateLight", math.cos(k * 2) * 1.45, 4 + (k - 2) * 0.7, -math.sin(k * 1.1) * 1.3, 0.25, 0.25, 0.25, C(150, 190, 255), M.Neon)
		end
	elseif item == "f_fountain" then
		b("FountainBowl", 0, 0.7, 0, 1.4, 4.4, 4.4, STONE, M.Marble, true, UP, ROD)
		b("FountainWater", 0, 1.42, 0, 0.1, 3.8, 3.8, C(120, 186, 206), M.Glass, false, UP, ROD)
		b("FountainStem", 0, 2.4, 0, 0.8, 2.6, 0.8, STONE, M.Marble)
		b("FountainTop", 0, 3.8, 0, 0.5, 2, 2, STONE, M.Marble, false, UP, ROD)
	else -- your statue
		b("StatuePlinth", 0, 1.1, 0, 3.4, 2.2, 2.6, STONE, M.Marble, true)
		for _, s in { -1, 1 } do
			b("StatueLeg", s * 0.55, 3.3, 0, 1, 2.2, 1, BRASS, M.Metal)
		end
		b("StatueBody", 0, 5.4, 0, 2.1, 2.1, 1.1, BRASS, M.Metal)
		b("StatueHead", 0, 7.1, 0, 1.2, 1.2, 1.2, BRASS, M.Metal)
		b("StatueArm", -1.6, 5.4, 0, 1, 2.1, 1, BRASS, M.Metal)
		b("StatueArm", 1.5, 7, -0.4, 1, 2.2, 1, BRASS, M.Metal, false, CFrame.Angles(rad(20), 0, 0))
		b("StatueBlade", 1.6, 9.8, -1, 0.4, 4.6, 0.2, STEEL, M.Metal, false, CFrame.Angles(rad(10), 0, 0))
	end
	model.Parent = parent
	return model
end

-- something is wrong here: a mess on the floor and a thin smoke. host is what the prompt goes on
function PlaceInside.broken(parent: Instance, cf: CFrame, tone: Color3?): (Model, Part)
	local model = Instance.new("Model")
	model.Name = "Trouble"
	local b = penAt(model, cf)
	local host = b("TroubleHeap", 0, 0.9, 0, 3.4, 1.8, 2.8, WOOD_LO, M.WoodPlanks, true, CFrame.Angles(0, rad(20), rad(8)))
	b("TroublePlank", 1.4, 1.3, 1, 5, 0.3, 0.9, WOOD, M.Wood, false, CFrame.Angles(rad(10), rad(-30), rad(22)))
	b("TroublePlank", -1.2, 1.7, -0.6, 4.4, 0.3, 0.9, WOOD, M.Wood, false, CFrame.Angles(rad(-14), rad(50), rad(-16)))
	b("TroubleBit", -2, 0.4, 1.6, 1, 0.8, 1, tone or IRON, M.Metal, false, CFrame.Angles(rad(20), rad(30), 0))
	b("TroublePool", 0.4, 0.06, 0.6, 0.1, 6.4, 6.4, C(92, 112, 126), M.Glass, false, UP, ROD)
	b("TroubleSign", 2.6, 1.6, -1.4, 0.3, 3, 2, C(222, 168, 72), nil, false, CFrame.Angles(0, rad(60), rad(12)))
	local smoke = Instance.new("Smoke")
	smoke.Color, smoke.Opacity, smoke.RiseVelocity, smoke.Size = C(120, 120, 126), 0.08, 2, 1.5
	smoke.Parent = host
	model.Parent = parent
	return model, host
end

PlaceInside.triangles = ForgePlace.triangles
return PlaceInside
