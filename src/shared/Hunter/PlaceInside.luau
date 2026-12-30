--[[
	A PLACE A PLAYER OWNS, FROM THE INSIDE (BitLeveling). One builder for the eighteen kinds of place
	(a home's rooms are Hunter/HomePlans): plain parts, no assets. Four kinds of building (SHAPE): a
	hall with a gallery, two rooms through an arch, a high hangar, the top floor of a tower. In all of
	them the same things are where you look for them, and it grows with its tier:

		you come in at the +Z wall, looking down the middle aisle at what the place is for, your
		name in letters over it
		the desk is on your right by the door; who wants something waits on your left
		the two bits of work the place takes are half way down, one at each wall
		what you own to show stands on set spots: up in your lounge, in the second room, by the door
		behind it all, this kind's own things, a row more with every tier

		PlaceInside.build(parent, at, id, tier, opts) -> plan
			at      Vector3, the middle of the floor
			opts    { crest = Color3, owner = name, title = the words on its sign }
		plan = { model, w, d, h, shape, spawn, use, desk, door, steps = { Part, Part }, wait = { CFrame },
		         staff = { CFrame }, spots = { CFrame }, trouble = CFrame }
		PlaceInside.standing(parent, cf, item, info)     what stands on a set spot
		PlaceInside.broken(parent, cf, id) -> model, host   what is wrong, where it can be put right

	Under 7,000 triangles with everything in it (tests/property_check).
]]

local PlaceInside = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local ForgePlace = require(script.Parent:WaitForChild("ForgePlace")) :: any
local PlaceLook = require(script.Parent:WaitForChild("PlaceLook")) :: any
local RoomShell = require(script.Parent:WaitForChild("RoomShell")) :: any
local HomeThings = require(script.Parent:WaitForChild("HomeThings")) :: any
local GotAwayThings = require(script.Parent:WaitForChild("GotAwayThings")) :: any
local WeaponStand = require(script.Parent:WaitForChild("WeaponStand")) :: any

-- how big each tier is inside (studs)
PlaceInside.SIZE = { { w = 40, d = 35 }, { w = 46, d = 41 }, { w = 56, d = 50 }, { w = 64, d = 56 } }
-- (the corner shop is narrow whatever it becomes)
local OWN_SIZE = { corner_shop = { { w = 34, d = 35 }, { w = 38, d = 41 }, { w = 44, d = 47 } } }

local INK, PEARL, STONE, BRASS = C(38, 44, 54), C(230, 226, 216), C(150, 148, 144), C(196, 150, 78)
local IRON, STEEL, WOOD, WOOD_LO, PALE = C(58, 62, 70), C(142, 150, 162), C(138, 98, 66), C(78, 56, 42), C(192, 160, 118)
local WARM, GREEN, LEAF, RED = C(255, 214, 160), C(74, 176, 128), C(74, 116, 74), C(176, 62, 56)
local GLASS = C(120, 156, 176)

-- floor, wall and the light of each kind
local ROOM: { [string]: any } = {
	corner_shop = { floor = C(196, 198, 192), mat = M.SmoothPlastic, wall = C(214, 218, 206), accent = C(222, 108, 74) },
	cafe = { floor = C(150, 112, 80), mat = M.WoodPlanks, wall = C(204, 190, 176), accent = C(206, 122, 74) },
	gear_shop = { floor = C(134, 104, 76), mat = M.WoodPlanks, wall = C(198, 204, 190), accent = C(200, 148, 74) },
	workshop = { floor = C(96, 92, 90), mat = M.Slate, wall = C(128, 104, 92), accent = C(204, 116, 66) },
	crystal_firm = { floor = C(82, 94, 112), mat = M.Marble, wall = C(204, 212, 222), accent = C(110, 172, 212) },
	clinic = { floor = C(196, 204, 202), mat = M.SmoothPlastic, wall = C(200, 216, 214), accent = GREEN },
	studio = { floor = C(70, 66, 80), mat = M.Fabric, wall = C(96, 90, 112), accent = C(206, 92, 104) },
	warehouse = { floor = C(128, 128, 126), mat = M.Concrete, wall = C(150, 154, 156), accent = C(222, 168, 72) },
	refinery = { floor = C(92, 96, 100), mat = M.DiamondPlate, wall = C(126, 134, 140), accent = C(104, 178, 196) },
	private_gate = { floor = C(84, 84, 94), mat = M.Slate, wall = C(112, 114, 128), accent = C(104, 148, 226) },
	aircraft = { floor = C(138, 142, 146), mat = M.Concrete, wall = C(168, 176, 184), accent = C(222, 108, 74) },
	island = { floor = C(168, 136, 98), mat = M.WoodPlanks, wall = C(214, 222, 222), accent = C(76, 128, 168) },
	guards = { floor = C(104, 84, 68), mat = M.WoodPlanks, wall = C(134, 140, 128), accent = C(168, 62, 58) },
	training_hall = { floor = C(176, 136, 92), mat = M.WoodPlanks, wall = C(186, 192, 184), accent = C(178, 66, 54) },
	lab = { floor = C(190, 196, 206), mat = M.Marble, wall = C(200, 204, 218), accent = C(138, 118, 206) },
	academy = { floor = C(152, 118, 84), mat = M.WoodPlanks, wall = C(168, 184, 178), accent = C(64, 98, 132) },
	guild_tower = { floor = C(92, 78, 70), mat = M.Marble, wall = C(150, 154, 166), accent = BRASS },
	holdings = { floor = C(88, 78, 72), mat = M.Marble, wall = C(150, 156, 170), accent = C(206, 176, 104) },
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
function F.vat(b: Pen, x: number, z: number, r: number, h: number, glow: Color3, plain: boolean?)
	b("Vat", x, h / 2, z, h, r * 2, r * 2, STEEL, M.Metal, true, UP, ROD)
	if not plain then
		b("VatRim", x, h, z, 0.5, r * 2 + 0.7, r * 2 + 0.7, IRON, M.Metal, false, UP, ROD)
	end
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
-- a rack of real weapons along a side wall (side 1: its back to +X): each client near it draws them
-- (Hunter/WeaponStand). grade: how good the best of them is
function F.rackOf(b: Pen, x: number, z: number, side: number, tone: Color3, grade: number?)
	local frame = b("RackFrame", x, 3.1, z, 0.4, 6.2, 7, WOOD_LO, M.Wood, true)
	b("RackBar", x - side * 0.32, 5.9, z, 0.24, 0.3, 6.8, tone, M.Wood)
	b("RackFoot", x - side * 0.4, 0.25, z, 0.7, 0.5, 6.8, WOOD_LO, M.Wood)
	local hooks = {}
	for k = -1, 1 do
		b("RackHook", x - side * 0.5, 5.75, z + k * 2.1, 0.3, 0.1, 0.34, BRASS, M.Metal)
		hooks[k + 2] = CFrame.new(-side * 0.58, 2.62, k * 2.1) * CFrame.Angles(0, side * rad(90), 0)
	end
	WeaponStand.fit(frame, hooks, { set = "wall", grade = grade or 3, seed = math.floor(math.abs(x * 3 + z * 7)) + 3 }, { room = 5.2 })
end

-- ── what fills each kind, and what stands in the middle of it ───────────────
-- fill(b, t, hw, hd, tone): this kind's own things; returns the part the main prompt goes on. The
-- aisle (|x| < 4) and the two work places (at |x| > hw - 7, z -2..4) stay clear; t is the tier
local FILL: { [string]: any } = {}
-- goods on a shelf you walk round: both sides, in runs of colour
local GOODS = { C(206, 84, 70), C(236, 188, 84), C(84, 142, 176), C(126, 164, 92), C(214, 142, 96), C(150, 116, 168) }
local function gondola(b: Pen, x: number, z: number, len: number, k: number)
	b("GondolaCore", x, 2.3, z, 0.5, 4.6, len, C(206, 210, 208), M.Metal, true)
	b("GondolaFoot", x, 0.3, z, 2.8, 0.6, len, INK, nil, true)
	b("GondolaTop", x, 4.75, z, 0.9, 0.3, len + 0.2, C(222, 108, 74))
	for row = 0, 2 do
		b("GondolaBoard", x, 0.75 + row * 1.35, z, 2.6, 0.14, len, C(222, 224, 220), M.Metal)
		for _, s in { -1, 1 } do
			for g = 0, 2 do
				local h = 0.7 + (g + row + k) % 3 * 0.14
				b("Goods", x + s * 0.8, 0.82 + row * 1.35 + h / 2, z + (g - 1) * len / 3, 0.8, h, len / 3 - 0.3, GOODS[(g + row * 2 + k + (if s > 0 then 3 else 0)) % #GOODS + 1])
			end
		end
	end
end
function FILL.corner_shop(b, t, hw, hd, tone)
	-- fridges along the back wall, cold light in each
	local n = 3 + t
	for k = 1, n do
		local x = (k - (n + 1) / 2) * 4.8
		b("Fridge", x, 4, -hd + 1.3, 4.6, 8, 2.4, C(70, 78, 86), M.Metal, true)
		b("FridgeInside", x, 4, -hd + 2.52, 4, 6.4, 0.06, C(206, 226, 232))
		b("FridgeLight", x, 7.4, -hd + 2.58, 4, 0.2, 0.1, C(214, 240, 248), M.Neon)
		for row = 0, 3 do
			b("Bottles", x, 1.55 + row * 1.5, -hd + 2.6, 3.7, 0.95, 0.12, GOODS[(k * 2 + row) % #GOODS + 1])
		end
		b("FridgeGlass", x, 4, -hd + 2.75, 4.2, 6.8, 0.08, C(176, 206, 216), M.Glass).Transparency = 0.7
		b("FridgeHandle", x + 1.8, 4, -hd + 2.9, 0.16, 2, 0.2, STEEL, M.Metal)
	end
	-- the till, with something hot beside it
	F.counter(b, 0, -hd + 8, 11 + t, C(222, 216, 202), tone:Lerp(INK, 0.25))
	b("HotCase", 3.8, 4.5, -hd + 8, 3.4, 2, 1.7, C(230, 196, 140), M.Glass).Transparency = 0.25
	b("HotLight", 3.8, 5.6, -hd + 8, 3.6, 0.3, 1.9, C(255, 190, 110), M.Neon)
	for j = -1, 1 do
		b("Buns", 3.8 + j * 1, 3.85, -hd + 8, 0.8, 0.6, 1, C(236, 214, 178), M.Fabric)
	end
	b("Gum", -3.8, 4, -hd + 8.6, 2.6, 1, 0.8, GOODS[2])
	b("Gum", -3.8, 4.7, -hd + 8.2, 2.6, 0.8, 0.6, GOODS[4])
	-- shelves to walk between, a row more with every tier
	for row = 1, if t >= 3 then 2 else 1 do
		for _, s in { -1, 1 } do
			gondola(b, s * hw * 0.44, -hd + 8.6 + row * 6.6, if t >= 3 then 5.4 else 5.4 + t, row + s)
		end
	end
	F.shelf(b, -hw + 0.3, -hd + 9, 8, { GOODS[1], GOODS[3], GOODS[2] }, -1)
	F.shelf(b, hw - 0.3, -hd + 9, 8, { GOODS[4], GOODS[5], GOODS[1] }, 1)
	local till = b("Till", 0, 4, -hd + 8, 2, 1.1, 1.6, INK, M.Metal)
	b("TillScreen", 0, 5, -hd + 7.7, 1.7, 1.1, 0.2, C(120, 190, 160))
	return till
end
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
	F.rackOf(b, hw - 0.6, -hd + 7, 1, tone, t + 1)
	return b("GearRack", 0, 4.3, -hd + 6.5, 4, 0.6, 1.2, STEEL, M.Metal)
end
function FILL.workshop(b, t, hw, hd, tone, model, at)
	-- (the anvil, its hearth and trough: Hunter/ForgePlace; each client that is near draws them)
	local spot = CFrame.new(at + V(0, 0, -hd + 11))
	local bench = b("ForgeBench", 0, 1.3, -hd + 11, 3.2, 1.4, 2.4, IRON, M.Slate, true)
	ForgePlace.solid(model, spot, bench, { room = true, tier = t })
	for _, s in { -1, 1 } do
		F.rackOf(b, s * (hw - 0.6), -hd + 6, s, tone, t + 2)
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
	b("BackCloth", 0, 5.4, -hd + 1.6, 22 + t * 3, 9, 0.4, tone:Lerp(INK, 0.35))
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
	F.rackOf(b, 0, -hd + 5, 1, tone, t + 1)
	return b("GearRack", 0, 2, -hd + 5, 3, 4, 3, WOOD_LO, M.WoodPlanks, true)
end
function FILL.refinery(b, t, hw, hd, tone)
	F.vat(b, 0, -hd + 8, 4.5, 5.6, tone)
	for k = 1, t do
		local s = if k % 2 == 0 then -1 else 1
		F.vat(b, s * hw * 0.52, -hd + 6 + ((k - 1) // 2) * 9, 3, 6 + k, tone:Lerp(C(168, 130, 222), k * 0.2), k >= 3)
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
		F.rackOf(b, hw - 0.6, -hd + 1 + row * 7.6, 1, tone, t + 1)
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
	F.rackOf(b, hw - 0.6, -hd + 9, 1, tone, t + 1)
	F.rackOf(b, -hw + 0.6, -hd + 9, -1, tone, t + 1)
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
			b("GuildBanner", s * (hw - 0.3), 13.4, -hd + 3 + k * 8, 0.2, 8, 3.4, tone:Lerp(RED, 0.35), M.Fabric)
		end
	end
	return b("Ledger", 0, 3.2, -hd + 9, 2.6, 0.4, 1.8, C(214, 200, 166), M.Fabric)
end
function FILL.holdings(b, t, hw, hd, tone)
	b("BigDesk", 0, 1.9, -hd + 8, 13, 3.8, 3.4, WOOD_LO, M.Wood, true)
	b("BigDeskTop", 0, 3.9, -hd + 8, 13.8, 0.3, 4, INK, M.Marble)
	b("DeskChair", 0, 3, -hd + 4.4, 2.8, 5, 0.6, INK, M.Fabric)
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
PlaceInside.FILL, PlaceInside.F = FILL, F

-- ── what stands between the door and the work: each kind's own, more with every tier ────────────
-- at |x| about 0.42 of the half width, clear of the aisle, the two work places and the line
local function armour(b: Pen, x: number, z: number, tone: Color3)
	b("ArmourFoot", x, 0.2, z, 2.2, 0.4, 2.2, WOOD_LO, M.Wood)
	b("ArmourPost", x, 2, z, 0.4, 3.6, 0.4, WOOD_LO, M.Wood)
	b("ArmourChest", x, 4.1, z, 2, 2.2, 1.2, STEEL, M.Metal, true)
	b("ArmourSash", x, 3.7, z, 2.06, 0.6, 1.26, tone, M.Fabric)
	for _, s in { -1, 1 } do
		b("ArmourShoulder", x + s * 1.3, 4.9, z, 1, 0.8, 1.4, STEEL:Lerp(INK, 0.25), M.Metal, false, CFrame.Angles(0, 0, rad(s * -16)))
	end
	b("ArmourHelm", x, 5.9, z, 1.1, 1.3, 1.2, STEEL:Lerp(INK, 0.15), M.Metal)
	b("ArmourVisor", x, 5.95, z + 0.6, 0.8, 0.2, 0.06, INK)
	b("ArmourPlume", x, 6.7, z - 0.1, 0.25, 0.5, 1.1, tone, M.Fabric)
end
local function drums(b: Pen, x: number, z: number, n: number, tone: Color3)
	for k = 1, math.min(n, 3) do
		local a = k * 2.4
		b("Drum", x + math.cos(a) * 1.7, 1.5, z + math.sin(a) * 1.5, 3, 2.2, 2.2, if k % 2 == 0 then tone else IRON, M.Metal, true, UP, ROD)
		if k == 1 then
			b("DrumBand", x + math.cos(a) * 1.7, 1.9, z + math.sin(a) * 1.5, 0.3, 2.35, 2.35, STEEL, M.Metal, false, UP, ROD)
		end
	end
end
local function seats(b: Pen, x: number, z: number, n: number, tone: Color3)
	b("SeatBeam", x, 1, z, n * 2.2, 0.3, 0.4, IRON, M.Metal, true)
	for k = 1, n do
		local sx = x + (k - (n + 1) / 2) * 2.2
		b("WaitSeat", sx, 1.5, z, 1.9, 0.3, 1.8, tone, M.Fabric)
		b("WaitBack", sx, 2.6, z + 0.9, 1.9, 1.9, 0.25, tone, M.Fabric)
	end
	for _, s in { -1, 1 } do
		b("SeatLeg", x + s * (n * 1.1 - 0.4), 0.5, z, 0.3, 1, 1.4, IRON, M.Metal)
	end
end
local MID: { [string]: any } = {}
function MID.corner_shop(b, t, hw, hd, tone)
	-- baskets by the way in, the papers, fruit under a little roof of its own, and from the third tier a
	-- grill with its lamp: the market has moved indoors
	for k = 0, 2 do
		b("Basket", hw - 10.6, 0.4 + k * 0.5, hd - 3, 2, 0.5, 1.5, if k % 2 == 0 then tone else C(74, 128, 124))
	end
	b("PaperStand", -hw * 0.42 + 0.4, 1.5, -hd * 0.02 + 3.6, 3, 3, 1.4, WOOD, M.Wood, true)
	for k = -1, 1 do
		b("Papers", -hw * 0.42 + 0.4 + k, 3.1 + k * 0.05, -hd * 0.02 + 3.6, 0.85, 0.25, 1.2, ({ PEARL, C(206, 212, 220), C(236, 206, 150) })[k + 2], M.Fabric)
	end
	b("FruitStand", hw * 0.42, 1.2, hd * 0.02 + 3.6, 5, 2.4, 2.4, WOOD, M.WoodPlanks, true)
	for k = -1, 1 do
		b("Fruit", hw * 0.42 + k * 1.55, 2.65, hd * 0.02 + 3.6, 1.4, 0.6, 2, ({ C(226, 142, 62), C(190, 72, 62), C(120, 158, 78) })[k + 2])
	end
	if t >= 2 then
		for _, s in { -1, 1 } do
			b("StandPost", hw * 0.42 + s * 2.4, 3.4, hd * 0.02 + 3.6, 0.25, 6.8, 0.25, WOOD_LO, M.Wood)
		end
		for k = -2, 2 do
			b("StandRoof", hw * 0.42 + k * 1.1, 6.9, hd * 0.02 + 3.6, 1.1, 0.2, 3.4, if k % 2 == 0 then tone else PEARL, M.Fabric, false, CFrame.Angles(rad(12), 0, 0))
		end
	end
	if t >= 3 then
		b("Grill", -hw * 0.42, 1.5, hd * 0.24 + 1.4, 4.4, 3, 2.2, IRON, M.Metal, true)
		b("GrillCoals", -hw * 0.42, 3.05, hd * 0.24 + 1.4, 3.6, 0.12, 1.5, C(255, 140, 70), M.Neon)
		for k = -1, 1 do
			b("Skewer", -hw * 0.42 + k * 1.1, 3.3, hd * 0.24 + 1.4, 0.5, 0.35, 1.9, C(166, 104, 66), M.Fabric)
		end
		b("GrillHood", -hw * 0.42, 7.4, hd * 0.24 + 1.4, 4.6, 0.8, 2.6, STEEL, M.Metal)
		b("GrillPipe", -hw * 0.42, 11.8, hd * 0.24 + 1.4, 1, 8, 1, STEEL, M.Metal)
	end
end
function MID.workshop(b, t, hw, hd, tone)
	armour(b, -hw * 0.42, -hd * 0.12, tone)
	if t >= 2 then
		armour(b, -hw * 0.42 - 3.6, -hd * 0.12, C(74, 98, 132))
	end
	-- (a grindstone, and a cart of ore)
	b("GrindFrame", hw * 0.42, 1.3, -hd * 0.12, 2.6, 2.6, 1, WOOD_LO, M.Wood, true)
	b("Grindstone", hw * 0.42, 2.9, -hd * 0.12, 0.7, 2.8, 2.8, STONE, M.Slate, false, nil, ROD)
	b("CartBox", -hw * 0.4, 1.9, hd * 0.02 + 3.4, 4, 1.8, 2.8, WOOD, M.WoodPlanks, true)
	b("CartOre", -hw * 0.4, 3, hd * 0.02 + 3.4, 3.4, 0.9, 2.2, C(92, 108, 128), M.Slate, false, CFrame.Angles(0, rad(8), rad(4)))
	for _, s in { -1, 1 } do
		b("CartWheel", -hw * 0.4 + s * 1.3, 0.7, hd * 0.02 + 3.4, 3, 1.4, 1.4, IRON, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
	end
	for k = 1, t do
		b("Chain", (k - (t + 1) / 2) * 7, 9.6, -hd * 0.3, 0.2, 5, 0.2, IRON, M.Metal)
		b("ChainHook", (k - (t + 1) / 2) * 7, 6.9, -hd * 0.3, 0.9, 0.7, 0.4, BRASS, M.Metal)
	end
end
function MID.clinic(b, t, hw, hd, tone)
	seats(b, hw * 0.36, hd * 0.56, 2 + t, tone)
	b("WaitRug", hw * 0.36, 0.06, hd * 0.46, 5 + t * 2.2, 0.1, 4.4, tone:Lerp(PEARL, 0.5), M.Fabric)
	for row = 1, t + 1 do
		for _, s in { -1, 1 } do
			local z = -hd + row * 6 - (if row == 1 then 1 else -1)
			if z < hd - 15 then
				b("DripPole", s * hw * 0.55 - s * 2.8, 3, z, 0.2, 6, 0.2, STEEL, M.Metal)
				b("DripBag", s * hw * 0.55 - s * 2.8, 5.4, z + 0.3, 0.9, 1.3, 0.3, C(176, 226, 214), M.Glass)
			end
		end
	end
	if t >= 2 then
		b("Trolley", -hw * 0.36, 1.7, hd * 0.14, 3.4, 0.3, 2, STEEL, M.Metal, true)
		b("TrolleyLow", -hw * 0.36, 0.7, hd * 0.14, 3.2, 0.3, 1.8, STEEL, M.Metal)
		b("TrolleyJar", -hw * 0.36 - 0.8, 2.3, hd * 0.14, 0.7, 0.9, 0.7, tone, M.Glass)
		b("TrolleyBox", -hw * 0.36 + 0.7, 2.1, hd * 0.14, 1.3, 0.6, 1.1, PEARL)
	end
end
function MID.studio(b, t, hw, hd, tone)
	for _, s in { -1, 1 } do
		b("SoftboxLeg", s * hw * 0.52, 3.2, -hd * 0.1, 0.3, 6.4, 0.3, IRON, M.Metal)
		b("SoftboxFoot", s * hw * 0.52, 0.2, -hd * 0.1, 2.4, 0.3, 2.4, IRON, M.Metal)
		b("Softbox", s * hw * 0.52, 7, -hd * 0.1, 3.2, 2.6, 0.8, INK, M.Fabric, false, CFrame.Angles(rad(-20), rad(s * 30), 0))
		b("SoftboxLight", s * hw * 0.52 - s * 0.24, 6.9, -hd * 0.1 - 0.42, 2.8, 2.2, 0.2, C(240, 238, 232), M.Neon, false, CFrame.Angles(rad(-20), rad(s * 30), 0))
	end
	-- (a rail of costumes, and the mirror with its bulbs)
	b("RailBar", hw * 0.4, 5.2, hd * 0.44, 6.4, 0.2, 0.2, STEEL, M.Metal)
	for _, s in { -1, 1 } do
		b("RailPost", hw * 0.4 + s * 3.1, 2.6, hd * 0.44, 0.25, 5.2, 0.25, STEEL, M.Metal, true)
	end
	for k = 1, 4 + t do
		b("Costume", hw * 0.4 - 2.8 + (k - 0.5) * 5.6 / (4 + t), 3.6, hd * 0.44, 0.5, 2.8, 1.6, ({ tone, C(64, 92, 140), BRASS, C(92, 142, 122), PEARL })[k % 5 + 1], M.Fabric)
	end
	b("MirrorDesk", -hw * 0.38, 1.6, hd * 0.12, 5, 3.2, 1.8, PEARL, M.Wood, true)
	b("Mirror", -hw * 0.38, 5, hd * 0.12 - 0.6, 4, 3.4, 0.2, C(186, 206, 218), M.Glass)
	for k = -2, 2 do
		b("MirrorBulb", -hw * 0.38 + k * 0.9, 6.95, hd * 0.12 - 0.5, 0.4, 0.4, 0.4, WARM, M.Neon)
	end
end
function MID.guards(b, t, hw, hd, tone)
	for k = 1, t + 1 do
		armour(b, hw * 0.44, -hd * 0.42 + k * 4.4, tone)
	end
	b("DrillTable", hw * 0.36, 2.6, hd * 0.52, 7, 0.4, 2.8, WOOD, M.Wood, true)
	for _, s in { -1, 1 } do
		b("DrillLeg", hw * 0.36 + s * 2.8, 1.2, hd * 0.52, 0.5, 2.4, 2, WOOD_LO, M.Wood)
		b("DrillBench", hw * 0.36, 1.3, hd * 0.52 + s * 2.3, 6.4, 0.3, 1.1, WOOD_LO, M.Wood)
	end
	b("Helmet", hw * 0.36 - 1.8, 3.4, hd * 0.52, 1.2, 1.2, 1.2, STEEL, M.Metal, false, nil, BALL)
	b("Rations", hw * 0.36 + 1.4, 3.1, hd * 0.52, 2, 0.6, 1.4, tone, M.Fabric)
end
function MID.training_hall(b, t, hw, hd, tone)
	for k = 1, t do
		for _, s in { -1, 1 } do
			local z = hd * (if s > 0 then 0.44 else 0.06) - (k - 1) * 5.4
			b("BagRope", s * hw * 0.4, 10.4, z, 0.2, 7, 0.2, IRON, M.Metal)
			b("PunchBag", s * hw * 0.4, 4.8, z, 4.4, 1.9, 1.9, if k % 2 == 1 then tone else INK, M.Fabric, true, UP, ROD)
			if k == 1 then
				b("BagBand", s * hw * 0.4, 5.6, z, 0.4, 2, 2, PEARL, M.Fabric, false, UP, ROD)
			end
		end
	end
	b("StaffTub", hw * 0.4, 1.2, -hd * 0.06, 2.4, 2, 2, WOOD, M.Wood, true, UP, ROD)
	for k = -1, 1 do
		b("Staff", hw * 0.4 + k * 0.5, 3.8, -hd * 0.06, 0.25, 5.4, 0.25, PALE, M.Wood, false, CFrame.Angles(rad(k * 5), 0, rad(k * -7)))
	end
end
function MID.warehouse(b, t, hw, hd, tone)
	-- (a fork lift with something on it)
	local x, z = hw * 0.42, hd * 0.5
	b("LiftBody", x, 1.9, z, 3, 2, 4, tone, M.Metal, true)
	b("LiftCage", x, 5.6, z + 0.2, 3, 0.25, 3, INK, M.Metal)
	for _, s in { -1, 1 } do
		b("LiftPost", x + s * 1.35, 4.2, z + 1.4, 0.25, 2.8, 0.25, INK, M.Metal)
		b("LiftMast", x + s * 1, 3.4, z - 2.2, 0.3, 6, 0.4, IRON, M.Metal)
		b("LiftFork", x + s * 0.8, 1, z - 3.8, 0.4, 0.2, 3, STEEL, M.Metal)
	end
	b("LiftWheels", x, 0.7, z + 1.2, 3.3, 1.4, 1.4, INK, M.SmoothPlastic, false, nil, ROD)
	b("LiftWheels", x, 0.7, z - 1.2, 3.3, 1.4, 1.4, INK, M.SmoothPlastic, false, nil, ROD)
	b("LiftSeat", x, 3.1, z + 0.6, 1.6, 0.5, 1.4, INK, M.Fabric)
	b("LiftLoad", x, 2.3, z - 3.9, 3, 2.4, 2.8, WOOD, M.WoodPlanks, true)
	for k = 1, t do
		b("Pallet", -hw * 0.42, 0.3 + (k - 1) * 0.7, hd * 0.06, 4.6, 0.5, 4.2, WOOD:Lerp(PALE, k * 0.2), M.WoodPlanks, true)
	end
	b("PalletSacks", -hw * 0.42, 0.4 + t * 0.7 + 0.6, hd * 0.06, 3.8, 1.6, 3.4, C(196, 178, 142), M.Fabric)
end
function MID.refinery(b, t, hw, hd, tone)
	-- (a belt of raw crystals on its way to the vats)
	local x, z, l = -hw * 0.42, -hd * 0.14, 8 + t * 2
	b("Belt", x, 2.4, z, 3, 0.4, l, INK, M.Fabric, true)
	for _, s in { -1, 1 } do
		b("BeltSide", x + s * 1.6, 2.5, z, 0.3, 0.8, l, STEEL, M.Metal)
		b("BeltLeg", x, 1.1, z + s * (l / 2 - 1.2), 2.8, 2.2, 0.4, IRON, M.Metal)
	end
	for k = 1, 3 + t do
		b("RawCrystal", x + (k % 3 - 1) * 0.8, 3, z - l / 2 + (k - 0.5) * l / (3 + t), 0.9, 1.1, 0.9, ({ tone, C(168, 130, 222), C(236, 176, 92) })[k % 3 + 1], M.Glass, false, CFrame.Angles(rad(k * 21), rad(45), rad(k * 13)))
	end
	drums(b, hw * 0.42, hd * 0.5, if t >= 4 then 1 else 1 + t, tone)
	b("FloorGrate", 0, 0.12, hd * 0.02, 5.4, 0.06, 9, STEEL:Lerp(INK, 0.4), M.DiamondPlate)
end
function MID.aircraft(b, t, hw, hd, tone)
	drums(b, hw * 0.46, hd * 0.52, 1 + t, tone)
	b("FuelPump", hw * 0.62, 2.4, hd * 0.52 - 4.4, 1.8, 4.8, 1.6, tone, M.Metal, true)
	b("PumpFace", hw * 0.62 - 0.95, 3.3, hd * 0.52 - 4.4, 0.1, 1.3, 1.1, C(190, 222, 214))
	-- (steps up to a wing)
	for k = 1, 3 do
		b("Step", -hw * 0.46, k * 0.9 - 0.45, -hd * 0.02 + 2 - k * 1.3, 2.8, k * 0.9 + 0.5 - 0.5, 1.3, STEEL, M.DiamondPlate, true)
	end
	for _, s in { -1, 1 } do
		b("GuideLine", s * 5, 0.04, hd * 0.2, 0.4, 0.06, hd * 1.2, C(230, 196, 92))
	end
end
function MID.private_gate(b, t, hw, hd, tone)
	for _, s in { -1, 1 } do
		b("BrazierFoot", s * hw * 0.34, 1.4, hd * 0.02, 0.6, 2.8, 0.6, IRON, M.Metal, true)
		b("Brazier", s * hw * 0.34, 3, hd * 0.02, 0.9, 2.4, 2.4, IRON, M.Metal, false, UP, ROD)
		b("BrazierFire", s * hw * 0.34, 3.8, hd * 0.02, 1.1, 1.3, 1.1, tone, M.Neon, false, CFrame.Angles(rad(20), rad(45), 0))
	end
	seats(b, hw * 0.38, hd * 0.56, 2 + t, tone:Lerp(INK, 0.4))
	for k = 1, t do
		armour(b, -hw * 0.3 - k * 3.4, hd * 0.02 + 3.6, tone)
	end
end
function MID.island(b, t, hw, hd, tone)
	for k = 1, t do
		local z = hd * 0.06 + (k - 1) * 4.6
		b("DeckChair", -hw * 0.4, 1.2, z, 5, 0.3, 2.2, ({ tone, C(214, 88, 74), BRASS })[(k - 1) % 3 + 1], M.Fabric, true)
		b("DeckChairBack", -hw * 0.4 - 2.6, 2.3, z, 2.6, 0.3, 2.2, PEARL, M.Fabric, false, CFrame.Angles(0, 0, rad(-52)))
	end
	for k = -1, 1 do
		b("Board" .. k, hw - 0.9, 3.8, hd * 0.02 + k * 2.2, 0.35, 7, 1.7, ({ C(214, 88, 74), tone, BRASS })[k + 2], M.SmoothPlastic)
	end
end
function MID.lab(b, t, hw, hd, tone)
	for k = 1, t + 1 do
		local s = if k % 2 == 0 then -1 else 1
		local z = hd * 0.3 - (k - 1) // 2 * 5
		b("TubeFoot", s * hw * 0.4, 0.5, z, 1, 3.2, 3.2, IRON, M.Metal, true, UP, ROD)
		b("Tube", s * hw * 0.4, 3.8, z, 5.6, 2.6, 2.6, GLASS, M.Glass, true, UP, ROD).Transparency = 0.5
		b("TubeGrowth", s * hw * 0.4, 3.4, z, 1, 2.6, 1, if k % 2 == 0 then GREEN else tone, M.Neon, false, CFrame.Angles(rad(12), rad(45), 0))
		b("TubeCap", s * hw * 0.4, 6.8, z, 0.6, 3, 3, IRON, M.Metal, false, UP, ROD)
	end
end
PlaceInside.MID = MID

-- the two bits of work: what stands at each (left, right), by kind
local STEP: { [string]: { any } } = {
	corner_shop = { { "crate" }, { "table" } }, cafe = { { "pot" }, { "tray" } }, gear_shop = { { "crate" }, { "table" } }, workshop = { { "fire" }, { "block" } },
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

function PlaceInside.sizeOf(tier: number, id: string?): any
	local list = OWN_SIZE[id or ""] or PlaceInside.SIZE
	return list[math.clamp(math.floor(tier), 1, #list)]
end

-- three kinds of building, and a fourth for who has made it:
--   hall     two storeys: a gallery over the way in, up a stair at the side, with your lounge on it
--   wing     a big room and a second one through an arch
--   hangar   high under steel trusses, light from up on the walls, a truck gate
--   tower    a hall on the top floor, a wall of glass, the city under it
PlaceInside.SHAPE = {
	cafe = "hall", gear_shop = "hall", crystal_firm = "hall", academy = "hall", lab = "hall",
	corner_shop = "wing", workshop = "wing", clinic = "wing", studio = "wing", guards = "wing", training_hall = "wing",
	warehouse = "hangar", refinery = "hangar", private_gate = "hangar", aircraft = "hangar", island = "hangar",
	guild_tower = "tower", holdings = "tower",
}
-- what the second room of a wing is for. put(kind, side, along, dz?, turn?, opts?): a piece of Hunter/HomeThings
local WING: { [string]: any } = {}
function WING.corner_shop(put, t, b, x0, x1, z0, tone, z1)
	-- where the noodles are eaten: a bar with hot water on the wall, stools, later round tables, and at
	-- last a machine that never lets go of the bear
	local w = x1 - x0
	b("NoodleBar", x0 + w / 2 - 1.4, 1.7, z0 + 1.8, w - 6, 3.4, 2.4, WOOD, M.Wood, true)
	b("NoodleTop", x0 + w / 2 - 1.4, 3.5, z0 + 1.9, w - 5.6, 0.25, 2.8, C(230, 224, 210), M.Marble)
	b("HotWater", x0 + 4, 4.7, z0 + 1.5, 1.4, 2.2, 1.4, STEEL, M.Metal)
	b("HotWaterLight", x0 + 4, 5, z0 + 2.24, 0.5, 0.3, 0.06, C(214, 92, 58))
	b("Microwave", x0 + 7, 4.4, z0 + 1.5, 2.4, 1.6, 1.6, INK, M.Metal)
	b("MicrowaveGlass", x0 + 6.7, 4.4, z0 + 2.34, 1.5, 1, 0.06, C(150, 170, 176), M.Glass)
	b("NoodleShelf", x0 + w / 2 - 1.4, 7.4, z0 + 0.7, w - 7, 0.25, 1.4, WOOD, M.Wood)
	for k = 0, 4 do
		b("Cups", x0 + 4 + k * (w - 10) / 4, 8, z0 + 0.7, 1.3, 1, 1, GOODS[k % #GOODS + 1])
	end
	for k = 0, 1 + t do
		b("StoolLeg", x0 + 4.4 + k * (w - 10) / (1 + t), 1, z0 + 5, 0.35, 2, 0.35, IRON, M.Metal)
		b("Stool", x0 + 4.4 + k * (w - 10) / (1 + t), 2.1, z0 + 5, 1.5, 0.3, 1.5, tone, M.Fabric)
	end
	put("table", "C", -2.4, 2.6, 90)
	if t >= 2 then
		b("ClawBox", x1 - 7, 1.6, z1 - 2, 3.4, 3.2, 2.8, C(74, 128, 124), nil, true)
		b("ClawGlass", x1 - 7, 4.7, z1 - 2, 3.2, 3, 2.6, C(190, 214, 222), M.Glass).Transparency = 0.6
		b("ClawTop", x1 - 7, 6.6, z1 - 2, 3.5, 0.9, 2.9, tone)
		b("ClawBear", x1 - 7.6, 3.8, z1 - 2, 1, 1.1, 0.9, C(176, 130, 86), M.Fabric)
		b("ClawBear", x1 - 6.4, 3.7, z1 - 2.4, 0.9, 0.9, 0.9, C(222, 168, 180), M.Fabric)
		b("ClawArm", x1 - 7, 5.6, z1 - 2, 0.3, 1.2, 0.3, STEEL, M.Metal)
	end
end
function WING.workshop(put, t)
	put("gearrack", "N", -4.4)
	put("toolbench", "N", 3.2)
	put("armchair", "C", 1.6, 2.2, 90)
	put("coffee", "C", -2.6, 2.2, 90)
end
function WING.clinic(put, t, b, x0, x1, z0, tone)
	for k = 0, if t >= 2 then 1 else 0 do
		F.bed(b, x0 + 4.4 + k * 6.4, z0 + 4.4, tone)
	end
	put("sink", "N", (x1 - x0) / 2 - 3)
	put("plant", "S", 0)
	put("armchair", "C", 1.4, 3.4, 90)
end
function WING.studio(put, t)
	put("desk", "N", -3.6)
	put("screen", "N", 4)
	put("sofa", "C", -0.4, 3.4, 0)
end
function WING.guards(put, t)
	put("dining", "C", -1.2, 1.6, 0)
	put("weights", "N", -3)
	put("gearrack", "N", 4)
end
function WING.training_hall(put, t)
	put("weights", "N", -4)
	put("mirror", "N", 1.6)
	put("bath", "N", if t == 1 then 40 else 9)
	put("rug", "C", 0, 1.6, 0)
	put("coffee", "C", 0, 1.6, 0)
end

function PlaceInside.build(parent: Instance?, at: Vector3, id: string, tier: number, opts: any?): any
	local o = opts or {}
	local t = math.clamp(math.floor(tier or 1), 1, #PlaceInside.SIZE)
	local z = PlaceInside.sizeOf(t, id)
	local w, d = z.w, z.d
	local hw, hd = w / 2, d / 2
	local shape = PlaceInside.SHAPE[id] or "hall"
	local R = ROOM[id] or ROOM.cafe
	local model = Instance.new("Model")
	model.Name = "PlaceInside"
	model:SetAttribute("Place", id)
	model:SetAttribute("Tier", t)
	local base = CFrame.new(at)
	local b = penAt(model, base)
	local trim = if t >= 3 then BRASS elseif t == 2 then PEARL else R.accent:Lerp(INK, 0.4)
	local P = HomeThings.STYLE[math.clamp(t + 2, 1, 6)]
	-- the plan: the lines of the walls, a hair outside the floor everything stands on
	local L, F0, B0 = hw + 0.4, hd + 0.4, -hd - 0.4
	local high = shape == "hall" or shape == "tower"
	local h = if shape == "tower" then 22 + t elseif high then 19 + t elseif shape == "hangar" then 19 + 2 * t else 14 + t
	local rooms, holes, stairs, views = {}, {}, {}, { S = "street" }
	local function room(name: string, x0: number, z0: number, x1: number, z1: number, more: any?)
		local r: any = { id = name, x0 = x0, z0 = z0, x1 = x1, z1 = z1, h = h }
		for k, v in more or {} do
			r[k] = v
		end
		table.insert(rooms, r)
		return r
	end
	local function hole(kind: string, axis: string, line: number, from: number, to: number, more: any?)
		local q: any = { kind = kind, axis = axis, line = line, from = from, to = to }
		for k, v in more or {} do
			q[k] = v
		end
		table.insert(holes, q)
	end
	hole("front", "x", F0, -3, 3)
	local wx = hw * 0.55
	hole("window", "x", F0, wx - 3.8, wx + 3.8)
	local gz = F0 - 9 -- (where the gallery begins)
	local loft: any, wing: any = nil, nil
	if high then
		room("main", -L, B0, L, gz)
		room("bay", -L, gz, L, F0, { h = 8.5 })
		loft = room("loft", -L, gz, L, F0, { y = 9.5, h = h - 9.5, floor = P.floor, mat = M.WoodPlanks })
		room("well", -L - 5.4, gz - 16, -L, gz)
		room("landing", -L - 5.4, gz, -L, F0, { y = 9.5, h = h - 9.5, floor = P.floor, mat = M.WoodPlanks })
		hole("window", "x", F0, -wx - 3.8, -wx + 3.8)
		hole("open", "x", gz, -L, L, { h = 8.5 })
		hole("rail", "x", gz, -L, L, { y = 9.5, h = h })
		hole("open", "x", gz, -L - 5.4, -L, { y = 9.5, h = h })
		hole("open", "z", -L, gz, F0, { y = 9.5, h = h })
		hole("open", "z", -L, gz - 16, gz - 12.6, { h = 8.5 })
		for _, s in { -1, 1 } do
			hole("window", "x", F0, s * wx - 4.5, s * wx + 4.5, { y = 9.5, sill = 2.6, h = 4.6 })
		end
		table.insert(stairs, { x0 = -L - 5, x1 = -L - 0.4, from = gz - 12.6, to = gz, y0 = 0, y1 = 9.5 })
		if shape == "tower" then
			-- (up here the street is a long way down)
			views.S, views.N = "high", "high"
			hole("glass", "x", B0, -L + 1.6, L - 1.6, { h = h - 2.4 })
		else
			views.N = "roofs"
			for _, s in { -1, 1 } do
				hole("window", "x", B0, s * wx - 4.5, s * wx + 4.5, { sill = 12.6, h = 4.4 })
			end
		end
	elseif shape == "wing" then
		room("main", -L, B0, L, F0)
		wing = room("wing", L, F0 - 17 - 2 * t, L + 15 + 3 * t, F0, { h = h - 2, floor = P.floor, mat = M.WoodPlanks })
		hole("window", "x", F0, -wx - 3.8, -wx + 3.8)
		hole("open", "z", L, hd * 0.12 + 3.4, hd - 8.2, { h = 9.4 })
		local mid = (wing.x0 + wing.x1) / 2
		hole("window", "x", F0, mid - 4, mid + 4, { inside = -1 })
		views.N = "roofs"
		for _, s in { -1, 1 } do
			hole("window", "x", B0, s * wx - 4, s * wx + 4, { sill = h - 5, h = 3.4 })
		end
	else
		room("main", -L, B0, L, F0)
		hole("gate", "x", F0, -wx - 5, -wx + 5, { h = 11.4 })
		views.W, views.E = "roofs", "roofs"
		for _, s in { -1, 1 } do
			for _, k in { -1, 1 } do
				hole("window", "z", s * L, k * hd * 0.5 - hd * 0.36, k * hd * 0.5 + hd * 0.36, { sill = h - 6.6, h = 4 })
			end
		end
		if id == "aircraft" or id == "island" then
			views.N = if id == "island" then "sea" else "field"
			hole("open", "x", B0, -hw * 0.62, hw * 0.62, { h = 13 })
		end
	end
	local plan0 = { rooms = rooms, holes = holes, stairs = stairs, views = views }
	local shell = RoomShell.build(b, plan0, {
		wall = R.wall, trim = trim, floor = R.floor, mat = R.mat, frame = trim, cloth = R.accent, metal = if t >= 3 then BRASS else IRON,
		stair = P.wood, railing = C(164, 196, 212), railGlass = true, door = R.accent:Lerp(WOOD_LO, 0.5), ceiling = R.wall:Lerp(PEARL, 0.5),
	})
	RoomShell.view(penAt, model, base, plan0)
	if views.N == "sea" or views.N == "field" then
		-- (the big door stands open; nobody walks out of it)
		local stop = b("OpenDoor", 0, 7, B0 - 0.6, hw * 1.24, 14, 0.4, PEARL, nil, true)
		stop.Transparency = 1
		for _, s in { -1, 1 } do
			b("DoorTrack", s * hw * 0.62, 6.5, B0 + 0.6, 0.9, 13, 0.6, IRON, M.Metal)
		end
		b("DoorTrack", 0, 13.3, B0 + 0.6, hw * 1.3, 0.8, 0.6, R.accent, M.Metal)
	end
	b("Runner", 0, 0.05, hd * 0.3, 6, 0.1, d * 0.62, R.accent:Lerp(INK, 0.25), M.Fabric)
	-- steel across a hangar, beams across a hall
	local beams = 1 + t
	for k = 1, beams do
		local bz = B0 + ((if high then gz else F0) - B0) * (k - 0.5) / beams
		if shape == "hangar" then
			b("Truss", 0, h - 0.5, bz, w, 0.6, 0.8, IRON, M.Metal)
			b("Truss", 0, h - 3, bz, w, 0.5, 0.6, IRON, M.Metal)
			for q = -2, 2 do
				b("TrussWeb", q * hw * 0.38, h - 1.75, bz, 0.4, hw * 0.21, 0.4, IRON, M.Metal, false, CFrame.Angles(0, 0, rad(if q % 2 == 0 then 52 else -52)))
			end
		else
			b("Beam", 0, h - 0.5, bz, w, 1, 1.2, trim:Lerp(WOOD_LO, 0.5), M.Wood)
		end
	end
	-- the side walls: a band of panelling as high as your chest, and what the place has been given,
	-- framed: more of them with every tier
	local arch = hd * 0.12 + 3.4
	for _, s in { -1, 1 } do
		local runs = if high and s < 0 then { { -hd, gz - 16 }, { gz - 12.6, hd } } elseif wing and s > 0 then { { -hd, arch }, { hd - 8.2, hd } } else { { -hd, hd } }
		for _, q in runs do
			local len = q[2] - q[1]
			if len > 1 then
				b("Panelling", s * (hw + 0.02), 2, (q[1] + q[2]) / 2, 0.24, 2.7, len, R.wall:Lerp(R.accent, 0.5), if shape == "hangar" then M.Metal else M.Wood)
				b("PanelRail", s * (hw - 0.02), 3.45, (q[1] + q[2]) / 2, 0.36, 0.25, len, trim, M.Wood)
			end
		end
		for k = 1, t + 1 do
			local fz = -hd * 0.62 + (k - 1) * 6.4
			if not (high and s < 0 and fz > gz - 18.5 and fz < gz - 10) and fz < (if high then gz - 2 else arch - 1) then
				b("FrameEdge", s * (hw + 0.02), 9.4, fz, 0.24, 2.7, 3.7, trim, M.Wood)
				b("FramePaper", s * (hw - 0.12), 9.4, fz, 0.1, 2.1, 3.1, ({ PEARL, R.accent:Lerp(PEARL, 0.55), C(206, 214, 220) })[(k + (if s > 0 then 1 else 0)) % 3 + 1])
				b("FrameSeal", s * (hw - 0.18), 8.9, fz + 0.9, 0.08, 0.6, 0.6, ({ RED, BRASS, C(74, 118, 150) })[k % 3 + 1])
			end
		end
	end
	-- the desk, with the day book on it
	local desk = b("PlaceDesk", hw - 5, 1.7, hd - 6, 5, 3.4, 2.6, WOOD_LO, M.Wood, true)
	b("DeskTop", hw - 5, 3.5, hd - 6, 5.4, 0.25, 3, PEARL, M.Marble)
	b("DayBook", hw - 5, 3.75, hd - 6, 2, 0.3, 1.5, R.accent, M.Fabric)
	b("DeskLamp", hw - 3.2, 4.4, hd - 6, 0.8, 1.4, 0.8, WARM, M.Neon)
	b("Crest", hw - 0.15, 7, hd - 5.8, 0.3, 1.9, 1.9, o.crest or R.accent, nil, false, CFrame.Angles(rad(45), 0, 0))
	if o.owner then
		PlaceLook.words(b("OwnerPlate", hw - 0.15, 5, hd - 5.8, 0.3, 1.1, 4.2, INK), Enum.NormalId.Left, tostring(o.owner), PEARL, 60)
	end
	-- whose it is, in letters over everything, the first thing you see when you come in
	local title = o.title or (if o.owner then string.upper(tostring(o.owner)) .. "'S PLACE" else nil)
	if title then
		local sy, sz = h - 3, if shape == "tower" then B0 + 3 else B0 + 1.1
		PlaceLook.words(b("HouseSign", 0, sy, sz, math.min(w * 0.5, 26), 2.4, 0.4, INK, M.Metal), Enum.NormalId.Back, title, PEARL, 120)
		b("SignLine", 0, sy - 1.4, sz, math.min(w * 0.5, 26), 0.3, 0.5, o.crest or R.accent, M.Neon)
		for _, s in { -1, 1 } do
			b("SignRod", s * math.min(w * 0.22, 11), sy + 2.1, sz, 0.2, 1.8, 0.2, IRON, M.Metal)
		end
	end
	-- lamps: two rows, hung where the roof is high, a light for every other one
	local function lamp(x: number, y: number, lz: number, top: number, lit: boolean, size: number?)
		if top - y > 0.8 then
			b("LampCord", x, (y + top) / 2, lz, 0.2, top - y, 0.2, IRON, M.Metal)
		end
		local q = b("Lamp", x, y, lz, size or 3, 0.4, size or 3, C(250, 244, 234), M.Neon)
		if lit then
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color, l.Shadows = 30, 0.7, C(255, 243, 228), false
			l.Parent = q
		end
	end
	local n = 1 + t
	local back = if high then gz else F0
	for k = 1, n do
		for _, s in { -1, 1 } do
			local lz = B0 + (back - B0) * (k - 0.5) / n
			lamp(s * hw * 0.42, math.min(h - 0.4, 12.6), lz, h, (k + (if s > 0 then 1 else 0)) % 2 == 0 or n <= 2)
		end
	end
	-- what it is for, and the two bits of work
	local use = (FILL[id] or FILL.cafe)(b, t, hw, hd, R.accent, model, at)
	if MID[id] then
		MID[id](b, t, hw, hd, R.accent)
	end
	local st = STEP[id] or STEP.cafe
	local steps = {
		station(b, -hw + 3.2, hd * 0.28, st[1][1], R.accent, "Work1"),
		station(b, hw - 3.2, hd * 0.12, st[2][1], R.accent, "Work2"),
	}
	F.plant(b, -hw + 2.4, hd - 2.4)
	-- the lounge on the gallery, the second room: yours, a little more in it with every tier
	local function putter(r: any): any
		return function(kind: string, side: string, along: number, dz: number?, turn: number?, more: any?): any
			local size = HomeThings.SIZE[kind]
			local wide = (if side == "E" or side == "W" then r.z1 - r.z0 else r.x1 - r.x0) / 2
			if side ~= "C" and math.abs(along) + size.w / 2 > wide - 0.4 then
				return nil -- (no room for it yet)
			end
			local cf = RoomShell.place(r, side, along, dz, turn)
			if side == "C" then
				cf *= CFrame.new(0, 0, size.d / 2)
			end
			return HomeThings.put(kind, penAt(model, base * cf), P, more or { k = 1, crest = o.crest })
		end
	end
	local spots: { CFrame } = {}
	local function spotIn(r: any, side: string, along: number)
		table.insert(spots, base * RoomShell.place(r, side, along) * CFrame.new(0, 0, -1.5))
	end
	if loft then
		local put = putter(loft)
		put("sofa", "E", 0)
		put("rug", "C", hw - 6.6, 0, 90)
		put("coffee", "C", hw - 7, 0, 90)
		if t >= 2 then
			put("table", "C", -hw + 5, 0.4, 90)
			put("plant", "S", -hw + 2)
		end
		if t >= 3 then
			put("globe", "S", 10)
			put("floorlamp", "S", hw - 1.4)
		end
		lamp(-hw * 0.5, 8.2, gz + 4.5, 8.5, false, 2.2)
		lamp(hw * 0.5, 8.2, gz + 4.5, 8.5, true, 2.2)
		lamp(0, math.min(h - 0.4, 18.6), gz + 4.5, h, true, 2.2)
		lamp(-L - 2.7, math.min(h - 0.4, 18.6), gz + 3, h, true, 1.8)
		table.insert(spots, CFrame.new(at + V(hw - 2, 0, hd * 0.45 - 1)) * CFrame.Angles(0, rad(90), 0))
		spotIn(loft, "S", -3.4)
		spotIn(loft, "S", 3.4)
	elseif wing then
		local put = putter(wing)
		WING[id](put, t, b, wing.x0, wing.x1, wing.z0, R.accent, wing.z1)
		put("crest", "E", -(wing.z1 - wing.z0) / 2 + 9.4)
		local lx = (wing.x0 + wing.x1) / 2
		lamp(lx, math.min(h - 2.4, 12), (wing.z0 + wing.z1) / 2, h - 2, true)
		local half = (wing.z1 - wing.z0) / 2
		spotIn(wing, "E", half - 6)
		spotIn(wing, "E", -half + 4)
		spotIn(wing, "S", -(wing.x1 - wing.x0) / 2 + 3.4)
	else
		for k = 1, 3 do
			local side = if k % 2 == 1 then 1 else -1
			local zz = if k == 1 then hd * 0.45 else if k == 2 then hd * 0.6 else -hd * 0.12
			table.insert(spots, CFrame.new(at + V(side * (hw - 2), 0, zz)) * CFrame.Angles(0, if side > 0 then rad(90) else rad(-90), 0))
		end
	end
	for k = #spots, math.min(3, 2 + math.clamp(t, 1, 3) // 2) + 1, -1 do
		spots[k] = nil
	end
	local function look(x: number, zz: number, tx: number, tz: number, y: number?): CFrame
		return CFrame.lookAt(at + V(x, y or 0, zz), at + V(tx, y or 0, tz))
	end
	-- (whoever works there: beside what stands there, never in it)
	local solids = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.CanCollide and d.Name ~= "Floor" and d.Name ~= "Ceiling" and d.Name ~= "Wall" then
			table.insert(solids, d)
		end
	end
	local function beside(cf: CFrame): CFrame
		for _, off in { { 0, 0 }, { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 }, { 3.5, 0 }, { -3.5, 0 }, { 0, 3.5 }, { 0, -3.5 }, { 3.5, 3.5 }, { -3.5, 3.5 }, { 5, 0 }, { -5, 0 }, { 0, 5 }, { 0, -5 } } do
			local q = cf + V(off[1], 0, off[2])
			local clear = true
			for _, d in solids do
				local l, e = d.CFrame:PointToObjectSpace(q.Position + V(0, 2.2, 0)), d.Size / 2
				if math.abs(l.X) < e.X + 1 and math.abs(l.Y) < e.Y + 1.5 and math.abs(l.Z) < e.Z + 1 then
					clear = false
					break
				end
			end
			if clear then
				return q
			end
		end
		return cf
	end
	local plan: any = {
		model = model, id = id, tier = t, w = w, d = d, h = h, at = at, shape = shape, loft = loft, wing = wing, stairs = stairs,
		spawn = CFrame.new(at + V(0, 3, hd - 5)), door = shell.door, desk = desk, use = use, steps = steps,
		wait = { look(-hw + 6, hd - 5, 0, hd - 5), look(-hw + 9, hd - 8.5, 0, hd - 6) },
		staff = {
			look(3.4, -hd + 3.4, 0, hd), look(-hw + 6.4, hd * 0.28, 0, hd * 0.28), look(hw - 6.4, hd * 0.12 + 1, 0, 0),
			if loft then look(hw - 11, gz + 3, 0, -hd, 9.5) elseif wing then look(wing.x0 + 3.4, wing.z1 - 4, wing.x1, wing.z0) else look(-hw * 0.3, hd * 0.1, 0, hd),
		},
		trouble = CFrame.new(at + V(-hw * 0.36, 0, hd * 0.52)),
		spots = spots,
	}
	for k = 2, 4 do
		plan.staff[k] = beside(plan.staff[k])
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
		-- (your own weapon lies on the two pegs: each client near it draws it, Hunter/WeaponStand)
		b("WeaponRack", 0, 1, 0, 5, 2, 1.6, WOOD_LO, M.Wood, true)
		local board = b("RackBoard", 0, 4.6, 0.6, 5.4, 4.6, 0.3, INK, M.Wood)
		b("RackRim", 0, 2.1, 0, 5.2, 0.25, 1.8, BRASS, M.Metal)
		for _, s in { -1, 1 } do
			b("RackPeg", s * 1.4, 4.4, 0.2, 0.3, 0.3, 0.9, BRASS, M.Metal)
		end
		WeaponStand.rack(board, { { item, CFrame.new(0, 0.2, -0.78) * CFrame.Angles(0, 0, rad(90)) } }, { lying = true })
	elseif head == "t_" and GotAwayThings.build(b, string.sub(item, 3)) then
		-- (the one that got away: what it left you, not a skull on a shield)
		model:SetAttribute("Keepsake", true)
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
		-- a stand like a tailor's: a post with a breastplate, a helmet and a cloak on it. No arms, no
		-- legs: nobody takes it for a person
		b("ArmourFoot", 0, 0.25, 0, 2.8, 0.5, 2.2, WOOD_LO, M.Wood, true)
		b("ArmourPost", 0, 2, 0, 0.5, 3.2, 0.5, WOOD, M.Wood)
		b("ArmourBar", 0, 5, 0.1, 2.9, 0.4, 0.5, WOOD, M.Wood)
		b("ArmourCloak", 0, 3.2, 0.75, 2.6, 4.6, 0.25, RED, M.Fabric, false, CFrame.Angles(rad(-5), 0, 0))
		b("ArmourSkirt", 0, 2.3, 0, 1.9, 0.9, 1.2, IRON, M.Metal)
		b("ArmourWaist", 0, 3.1, 0, 1.5, 0.8, 1, STEEL, M.Metal)
		b("ArmourChest", 0, 4.2, -0.05, 2, 1.5, 1.3, STEEL, M.Metal)
		b("ArmourRidge", 0, 4.1, -0.66, 0.9, 1.5, 0.9, STEEL:Lerp(PEARL, 0.3), M.Metal, false, CFrame.Angles(0, rad(45), 0))
		b("ArmourGorget", 0, 5.1, 0, 1.1, 0.4, 1, BRASS, M.Metal)
		for _, s in { -1, 1 } do
			b("ArmourShoulder", s * 1.3, 4.95, 0, 1, 1.2, 1.2, STEEL, M.Metal, false, nil, ROD)
			b("ArmourShoulderRim", s * 1.5, 4.95, 0, 0.2, 1.4, 1.4, BRASS, M.Metal, false, nil, ROD)
		end
		b("ArmourHelm", 0, 6.1, 0, 1.3, 1.3, 1.3, STEEL, M.Metal, false, UP, ROD)
		b("ArmourCrown", 0, 6.75, 0, 1.25, 1.25, 1.25, STEEL, M.Metal, false, nil, BALL)
		b("ArmourVisor", 0, 6.1, -0.6, 1, 0.22, 0.2, INK)
		b("ArmourCrest", 0, 7.4, 0.1, 0.2, 0.7, 1.5, BRASS, M.Metal)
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
	elseif item == "f_records" then
		b("RecordStand", 0, 1.3, 0, 4, 2.6, 1.9, WOOD, M.Wood, true)
		b("RecordPlayer", -0.7, 2.8, 0, 2, 0.4, 1.7, WOOD_LO, M.Wood)
		b("Record", -0.8, 3.04, 0, 0.1, 1.4, 1.4, INK, nil, false, UP, ROD)
		b("RecordLabel", -0.8, 3.1, 0, 0.1, 0.5, 0.5, RED, nil, false, UP, ROD)
		b("RecordArm", 0.05, 3.15, -0.1, 0.1, 0.1, 1.1, STEEL, M.Metal, false, CFrame.Angles(0, rad(20), 0))
		b("RecordSleeve", 1.3, 3.5, 0.3, 1.5, 1.5, 0.12, C(222, 164, 84), nil, false, CFrame.Angles(rad(-12), 0, 0))
		b("RecordSleeve", 1.1, 3.4, 0, 1.4, 1.4, 0.12, C(70, 116, 150), nil, false, CFrame.Angles(rad(-12), 0, 0))
		for k = -1, 1 do
			b("Records", k * 1.2, 1.4, -0.92, 1, 1.4, 0.14, ({ RED, PEARL, LEAF })[k + 2])
		end
	elseif item == "f_cat" then
		local fur, light = C(206, 138, 78), C(240, 222, 196)
		b("Cushion", 0, 0.45, 0, 3.4, 0.9, 2.8, C(92, 108, 150), M.Fabric, true)
		b("CushionTop", 0, 0.95, 0, 2.9, 0.2, 2.3, C(128, 146, 186), M.Fabric)
		b("CatBack", 0.2, 1.6, 0.1, 1.9, 1.1, 1.2, fur, M.Fabric)
		b("CatChest", -0.7, 1.7, -0.1, 0.7, 1.2, 1, light, M.Fabric)
		b("CatHead", -1, 2.5, -0.2, 1, 0.9, 0.9, fur, M.Fabric)
		b("CatNose", -1, 2.35, -0.68, 0.5, 0.35, 0.12, light, M.Fabric)
		for _, s in { -1, 1 } do
			b("CatEar", -1 + s * 0.32, 3.05, -0.15, 0.28, 0.4, 0.2, fur, M.Fabric, false, CFrame.Angles(0, 0, rad(-s * 12)))
			b("CatEye", -1 + s * 0.24, 2.6, -0.68, 0.14, 0.16, 0.08, INK)
			b("CatPaw", -0.75 + s * 0.3, 1.18, -0.65, 0.35, 0.3, 0.6, light, M.Fabric)
		end
		b("CatTail", 1.2, 1.35, -0.45, 0.35, 0.35, 1.3, fur, M.Fabric, false, CFrame.Angles(0, rad(35), 0))
	elseif item == "f_telescope" then
		for k = 0, 2 do
			local a = CFrame.Angles(0, rad(k * 120), 0)
			b("TelescopeLeg", (a * Vector3.new(0, 0, 0.75)).X, 1.9, (a * Vector3.new(0, 0, 0.75)).Z, 0.22, 4, 0.22, WOOD, M.Wood, k == 0, a * CFrame.Angles(rad(-21), 0, 0))
		end
		b("TelescopeHub", 0, 3.9, 0, 0.7, 0.6, 0.7, BRASS, M.Metal)
		local tilt = CFrame.Angles(0, rad(90), 0) * CFrame.Angles(0, 0, rad(25))
		b("TelescopeTube", 0, 4.8, -0.2, 3.6, 0.8, 0.8, C(64, 86, 118), M.Metal, false, tilt, ROD)
		b("TelescopeRim", 0, 4.8 + 1.7 * math.sin(rad(25)), -0.2 - 1.7 * math.cos(rad(25)), 0.4, 1.05, 1.05, BRASS, M.Metal, false, tilt, ROD)
		b("TelescopeEye", 0, 4.8 - 2 * math.sin(rad(25)), -0.2 + 2 * math.cos(rad(25)), 0.7, 0.4, 0.4, BRASS, M.Metal, false, tilt, ROD)
	elseif item == "f_arcade" then
		local side = C(74, 62, 124)
		b("Arcade", 0, 1.9, 0, 3, 3.8, 2.4, side, nil, true)
		b("ArcadeTop", 0, 5.4, 0.5, 3, 3.4, 1.4, side)
		b("ArcadeScreen", 0, 5, -0.25, 2.4, 1.9, 0.12, C(110, 190, 206), M.Neon, false, CFrame.Angles(rad(12), 0, 0))
		b("ArcadeShip", 0, 4.6, -0.42, 0.5, 0.3, 0.06, PEARL, nil, false, CFrame.Angles(rad(12), 0, 0))
		for k = -1, 1 do
			b("ArcadeBug", k * 0.7, 5.4 + math.abs(k) * 0.15, -0.26, 0.4, 0.3, 0.06, RED, nil, false, CFrame.Angles(rad(12), 0, 0))
			b("ArcadeButton", 0.3 + k * 0.4, 4, -0.8, 0.28, 0.16, 0.28, ({ RED, C(240, 210, 90), LEAF })[k + 2])
		end
		b("ArcadeDeck", 0, 3.86, -0.7, 3.1, 0.16, 1.2, INK)
		b("ArcadeStick", -0.9, 4.2, -0.8, 0.14, 0.6, 0.14, STEEL, M.Metal)
		b("ArcadeKnob", -0.9, 4.55, -0.8, 0.36, 0.36, 0.36, RED, nil, false, nil, BALL)
		b("ArcadeSign", 0, 6.7, -0.28, 2.8, 0.8, 0.2, C(238, 176, 84), M.Neon)
		b("ArcadeSlot", 0, 2, -1.24, 0.9, 1.1, 0.08, INK, M.Metal)
	elseif item == "f_drinks" then
		b("Drinks", 0, 3.5, 0, 3.6, 7, 2.2, C(184, 66, 62), nil, true)
		b("DrinksWindow", -0.3, 4.6, -1.12, 2.7, 3.6, 0.1, C(226, 238, 242), M.Neon)
		for row = 0, 2 do
			b("DrinksShelf", -0.3, 3.05 + row * 1.15, -1.2, 2.7, 0.1, 0.16, STEEL, M.Metal)
			for k = 0, 3 do
				b("Can", -1.25 + k * 0.63, 3.5 + row * 1.15, -1.22, 0.4, 0.75, 0.16, ({ RED, C(70, 130, 190), LEAF, C(240, 200, 90) })[(k + row) % 4 + 1])
			end
		end
		b("DrinksSlot", 1.4, 4.4, -1.14, 0.45, 1.2, 0.1, INK, M.Metal)
		b("DrinksDoor", 0, 1.2, -1.12, 2.6, 0.9, 0.1, INK, M.Metal)
	elseif item == "f_crystal" then
		local tone = C(126, 170, 232)
		b("CrystalStand", 0, 0.6, 0, 3.2, 1.2, 2.6, INK, M.Slate, true)
		b("CrystalRim", 0, 1.25, 0, 3.4, 0.2, 2.8, BRASS, M.Metal)
		for k, q in { { 0, 3.6, 0, 1.3, 4.8, 4 }, { -0.9, 2.5, -0.2, 0.8, 2.8, 20 }, { 0.95, 2.7, 0.1, 0.9, 3.2, -18 }, { 0.3, 2, -0.8, 0.6, 1.8, -8 } } do
			b("Crystal", q[1], q[2], q[3], q[4], q[5], q[4], tone:Lerp(PEARL, k * 0.1), M.Glass, false, CFrame.Angles(0, 0, rad(q[6])) * CFrame.Angles(0, rad(45), 0)).Transparency = 0.12
		end
		b("CrystalHeart", 0, 3.2, 0, 0.5, 3, 0.5, C(206, 226, 255), M.Neon, false, CFrame.Angles(0, 0, rad(4)))
	elseif item == "f_throne" then
		b("ThroneStep", 0, 0.3, -0.2, 4.6, 0.6, 3.4, STONE, M.Marble, true)
		b("ThroneSeat", 0, 1.7, -0.2, 3, 2.2, 2.4, INK, M.Slate, true)
		b("ThroneCushion", 0, 2.95, -0.3, 2.4, 0.4, 2, RED, M.Fabric)
		b("ThroneBack", 0, 5, 0.9, 3.2, 6, 0.6, INK, M.Slate)
		b("ThroneCloth", 0, 5, 0.56, 1.9, 3.8, 0.12, RED, M.Fabric)
		b("ThroneCrown", 0, 8.1, 0.9, 1.4, 1.4, 0.5, BRASS, M.Metal, false, CFrame.Angles(0, 0, rad(45)))
		for _, s in { -1, 1 } do
			b("ThroneArm", s * 1.6, 3.6, -0.3, 0.6, 0.5, 2.4, BRASS, M.Metal)
			b("ThronePost", s * 1.6, 3.1, -1.3, 0.5, 0.9, 0.5, INK, M.Slate)
			b("ThroneSpire", s * 1.7, 8.2, 0.9, 0.5, 1.8, 0.5, BRASS, M.Metal)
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

-- ── something is wrong here ─────────────────────────────────────────────────
-- four things that go wrong, each by what it is: water on the floor, a sparking box, a load that came
-- down, a crack in the floor. A striped barrier stands before every one of them: that is what the
-- prompt goes on, and what tells it from furniture. (Only drawn while there is trouble.)
local TROUBLE = {
	cafe = "water", clinic = "water", academy = "water", refinery = "water", home = "water", island = "water",
	studio = "power", lab = "power", crystal_firm = "power", private_gate = "power", aircraft = "power",
	corner_shop = "load", warehouse = "load", gear_shop = "load", workshop = "load",
	training_hall = "crack", guards = "crack", guild_tower = "crack", holdings = "crack",
}
function PlaceInside.broken(parent: Instance, cf: CFrame, id: string?): (Model, Part)
	local model = Instance.new("Model")
	model.Name = "Trouble"
	local kind = TROUBLE[id or "home"] or "water"
	model:SetAttribute("Kind", kind)
	local b = penAt(model, cf)
	-- the barrier: two feet, two boards with stripes, a lamp on it
	for _, s in { -1, 1 } do
		b("BarrierFoot", s * 2, 0.12, 2, 0.5, 0.24, 1.8, IRON, M.Metal)
		b("BarrierPost", s * 2, 1.6, 2, 0.35, 3, 0.35, IRON, M.Metal)
	end
	local host = b("Barrier", 0, 2.6, 2.25, 4.8, 0.9, 0.2, PEARL, nil, true)
	for k = -2, 2 do
		b("BarrierStripe", k * 1, 2.6, 2.37, 0.45, 0.9, 0.06, C(214, 92, 58))
	end
	b("BarrierRail", 0, 1.3, 2.25, 4.8, 0.4, 0.2, C(214, 92, 58))
	local lamp = b("BarrierLamp", 2, 3.4, 2, 0.6, 0.6, 0.6, C(255, 186, 84), M.Neon)
	local function rain(on: Part, tone: Color3, size: number, rate: number, down: number, glow: number)
		local e = Instance.new("ParticleEmitter")
		e.Color = ColorSequence.new(tone)
		e.Size = NumberSequence.new(size)
		e.Lifetime = NumberRange.new(0.5, 0.9)
		e.Rate, e.Speed = rate, NumberRange.new(1, 4)
		e.Acceleration = V(0, -down, 0)
		e.SpreadAngle = Vector2.new(50, 50)
		e.LightEmission = glow
		e.Parent = on
	end
	if kind == "water" then
		b("Puddle", 0, 0.05, -0.4, 0.08, 6, 6, C(104, 150, 172), M.Glass, false, UP, ROD).Transparency = 0.2
		b("Puddle", 2.2, 0.04, -1.6, 0.06, 3.4, 3.4, C(104, 150, 172), M.Glass, false, UP, ROD).Transparency = 0.2
		b("Bucket", -0.6, 0.8, -0.6, 1.5, 1.6, 1.6, STEEL, M.Metal, false, UP, ROD)
		b("BucketWater", -0.6, 1.52, -0.6, 0.12, 1.4, 1.4, C(140, 190, 210), M.Glass, false, UP, ROD)
		b("PipeDown", 1.8, 3, -2.6, 0.5, 6, 0.5, C(172, 116, 76), M.Metal)
		b("PipeFoot", 1.8, 0.15, -2.6, 1.2, 0.3, 1.2, IRON, M.Metal)
		rain(b("PipeBurst", 1.8, 3.4, -2.3, 0.8, 0.5, 0.8, IRON, M.Metal), C(190, 224, 240), 0.2, 30, 26, 0.1)
	elseif kind == "power" then
		b("PowerBox", 0, 2.6, -1.4, 2.6, 5.2, 1.2, C(120, 128, 136), M.Metal, true)
		b("PowerInside", 0, 3.2, -0.78, 2, 3, 0.1, INK)
		b("PowerDoor", -1.9, 3.2, -0.5, 0.15, 3.2, 1.3, C(150, 158, 166), M.Metal)
		for k = 0, 2 do
			b("PowerFuse", -0.6 + k * 0.6, 3.6, -0.7, 0.35, 0.9, 0.2, ({ RED, C(120, 128, 136), BRASS })[k + 1])
		end
		b("Cable", 0.5, 1.6, -0.6, 0.18, 1.8, 0.18, C(214, 92, 58))
		rain(b("CableEnd", 0.5, 0.75, -0.6, 0.25, 0.25, 0.25, C(255, 226, 150), M.Neon), C(255, 220, 130), 0.16, 26, 18, 1)
	elseif kind == "load" then
		-- (a pallet with a split crate on it, and what was inside lying round it)
		b("Pallet", 0, 0.2, -1, 4.6, 0.4, 3.6, PALE, M.WoodPlanks)
		b("SplitCrate", -0.9, 1.6, -1, 2.4, 2.4, 2.6, WOOD, M.WoodPlanks, true)
		b("CrateSide", 1.3, 0.55, -1, 1.8, 0.2, 2.6, WOOD, M.WoodPlanks)
		for k = 0, 4 do
			b("Spilled", 1 + (k * 7 % 4) * 0.7, (if k < 3 then 0.95 else 0.3), -1.9 + k * 0.55, 0.6, 0.6, 0.6, ({ C(110, 172, 212), BRASS, C(168, 130, 222) })[k % 3 + 1], M.Glass, false, CFrame.Angles(0, rad(k * 31), 0))
		end
	else
		-- (the floor has come up: slabs a hand high, a dark crack between them)
		b("Crack", 0, 0.04, -0.6, 5.6, 0.06, 0.7, INK, M.Slate, false, CFrame.Angles(0, rad(16), 0))
		b("Crack", 1.4, 0.05, -1.4, 0.5, 0.06, 3, INK, M.Slate, false, CFrame.Angles(0, rad(-22), 0))
		for k = 0, 3 do
			b("LooseSlab", -2 + k * 1.3, 0.25, -0.6 + (if k % 2 == 0 then 1 else -1) * 1.1, 1.3, 0.5, 1.1, STONE:Lerp(IRON, k * 0.12), M.Slate, false, CFrame.Angles(0, rad(k * 23), 0))
		end
	end
	local _ = lamp
	model.Parent = parent
	return model, host
end

PlaceInside.triangles = ForgePlace.triangles
return PlaceInside
