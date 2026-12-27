--[[
	WHAT STANDS IN A HOME (BitLeveling): every piece of furniture there is, once. Plain parts, no assets.
	A piece is drawn from the middle of its back edge on the floor: its back is at +Z, it looks along -Z
	and reaches SIZE.d forward, so the same piece stands right against any wall (Hunter/RoomShell.place).
	Every part of it rests on the floor, on another part of it, or on the wall behind: tests/homes_check
	follows that chain for every piece in every home.

		HomeThings.SIZE[kind] = { w, d, h, flat = true? }     what it takes up (flat: you walk on it)
		HomeThings.put(kind, b, P, o) -> Part?                 b: a pen at the piece's own CFrame
		HomeThings.STYLE[tier]                                 the stuff a home of that tier is made of
		HomeThings.ride(b, id)                                 the ride in the garage, by its gear id
]]

local WeaponStand = require(script.Parent:WaitForChild("WeaponStand")) :: any

local HomeThings = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad, A = math.rad, CFrame.Angles
local ROD, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP, FWD = A(0, 0, rad(90)), A(0, rad(90), 0)
local INK, PEARL, IRON, STEEL = C(44, 48, 58), C(238, 234, 226), C(70, 74, 82), C(156, 164, 174)
local STONE, WARM, LEAF, WATER = C(164, 160, 152), C(255, 220, 168), C(74, 122, 74), C(98, 172, 196)
local GLASS, RED = C(150, 186, 204), C(178, 66, 58)
local BOOKS = { C(152, 62, 54), C(54, 84, 128), C(206, 164, 92), C(74, 112, 84), C(216, 206, 186), C(98, 72, 118) }

HomeThings.STYLE = {
	-- (the rented room: somebody else painted it)
	[0] = { wood = C(168, 134, 102), dark = C(98, 80, 66), cloth = C(118, 124, 138), accent = C(196, 138, 92), metal = C(120, 122, 126), top = C(210, 206, 198), wall = C(180, 186, 188), floor = C(160, 132, 104) },
	{ wood = C(178, 138, 98), dark = C(104, 78, 58), cloth = C(96, 132, 126), accent = C(222, 142, 84), metal = C(120, 122, 126), top = C(218, 210, 196), wall = C(206, 184, 166), floor = C(174, 138, 102) },
	{ wood = C(196, 160, 120), dark = C(84, 70, 60), cloth = C(88, 112, 146), accent = C(226, 176, 92), metal = C(110, 114, 122), top = C(230, 226, 216), wall = C(198, 204, 208), floor = C(186, 152, 114) },
	{ wood = C(150, 108, 74), dark = C(74, 60, 52), cloth = C(142, 94, 84), accent = C(94, 152, 132), metal = C(120, 124, 132), top = C(234, 232, 226), wall = C(176, 190, 170), floor = C(158, 118, 82) },
	{ wood = C(132, 92, 62), dark = C(64, 52, 46), cloth = C(76, 102, 92), accent = C(206, 156, 84), metal = C(176, 142, 88), top = C(230, 226, 218), wall = C(150, 170, 184), floor = C(138, 100, 68) },
	{ wood = C(96, 82, 74), dark = C(50, 50, 58), cloth = C(74, 86, 114), accent = C(212, 178, 112), metal = C(204, 176, 116), top = C(240, 240, 242), wall = C(164, 168, 178), floor = C(112, 104, 102) },
	{ wood = C(116, 78, 52), dark = C(58, 42, 36), cloth = C(122, 48, 54), accent = C(216, 180, 104), metal = C(208, 174, 104), top = C(242, 236, 224), wall = C(116, 138, 126), floor = C(128, 88, 60) },
}

local SIZE: { [string]: any } = {}
local MAKE: { [string]: any } = {}
HomeThings.SIZE, HomeThings.MAKE = SIZE, MAKE
local function piece(kind: string, w: number, d: number, h: number, make: any, flat: boolean?)
	SIZE[kind] = { w = w, d = d, h = h, flat = flat }
	MAKE[kind] = make
end

-- ── sleeping and dressing ──
piece("bed", 9.6, 9.4, 5.4, function(b, P, o)
	b("HeadBoard", 0, 2.6, -0.3, 6.4, 5.2, 0.6, P.dark, M.Wood, true)
	local host = b("Bed", 0, 0.9, -4.8, 6, 1, 8.6, P.wood, M.Wood, true)
	b("Mattress", 0, 1.8, -4.8, 5.7, 0.8, 8.4, PEARL, M.Fabric, true)
	b("Blanket", 0, 2.25, -6.1, 5.9, 0.3, 5.9, P.cloth, M.Fabric)
	b("BlanketFold", 0, 2.45, -3.5, 5.9, 0.3, 1, P.accent, M.Fabric)
	for _, s in { -1, 1 } do
		b("Pillow", s * 1.4, 2.5, -1.6, 2.3, 0.6, 1.5, C(250, 250, 250), M.Fabric)
		b("BedFoot", s * 2.6, 0.2, -8.7, 0.5, 0.4, 0.5, P.dark, M.Wood)
		b("BedsideTable", s * 4, 1.1, -1, 1.5, 2.2, 1.7, P.dark, M.Wood, true)
		b("BedsideLamp", s * 4, 2.8, -1, 0.7, 1.2, 0.7, WARM, M.Neon)
	end
	b("BedFoot", 0, 0.2, -0.8, 5, 0.4, 0.5, P.dark, M.Wood)
	return host
end)
piece("kidbed", 4.4, 8, 4, function(b, P, o)
	b("KidHead", 0, 2, -0.2, 4.2, 4, 0.4, P.accent, M.Wood, true)
	b("KidBed", 0, 0.8, -4, 4, 1.6, 7.4, PEARL, M.Wood, true)
	b("KidMattress", 0, 1.8, -4, 3.8, 0.5, 7.2, C(250, 250, 250), M.Fabric)
	b("KidBlanket", 0, 2.1, -5, 3.9, 0.3, 5, if o.k == 2 then C(206, 126, 140) else C(104, 154, 196), M.Fabric)
	b("KidPillow", 0, 2.3, -1.3, 2.4, 0.5, 1.2, PEARL, M.Fabric)
	b("Teddy", 0.8, 2.5, -2.2, 0.8, 0.9, 0.7, C(176, 130, 86), M.Fabric)
end)
piece("wardrobe", 5.4, 2.4, 8.3, function(b, P, o)
	local host = b("Wardrobe", 0, 4, -1.1, 5.2, 8, 2.2, P.wood, M.Wood, true)
	for _, s in { -1, 1 } do
		b("WardrobeDoor", s * 1.28, 4.1, -2.25, 2.4, 7.2, 0.14, P.wood:Lerp(PEARL, 0.18), M.Wood)
		b("WardrobeKnob", s * 0.3, 4.2, -2.36, 0.2, 0.9, 0.16, P.metal, M.Metal)
	end
	b("WardrobeCap", 0, 8.1, -1.15, 5.4, 0.3, 2.4, P.dark, M.Wood)
	return host
end)
piece("mirror", 3, 0.7, 7, function(b, P, o)
	b("MirrorFrame", 0, 3.6, -0.15, 2.8, 7, 0.3, P.metal, M.Metal, true)
	b("Mirror", 0, 3.6, -0.32, 2.3, 6.4, 0.08, C(196, 214, 222), M.Glass)
end)
piece("chest", 4.6, 2.6, 2.6, function(b, P, o)
	local host = b("Chest", 0, 0.95, -1.25, 4.4, 1.9, 2.3, P.wood, M.WoodPlanks, true)
	b("ChestLid", 0, 2.15, -1.25, 4.5, 0.5, 2.4, P.dark, M.Wood)
	for _, s in { -1, 1 } do
		b("ChestBand", s * 1.5, 1.2, -1.25, 0.3, 2.42, 2.46, P.metal, M.Metal)
	end
	b("ChestLock", 0, 1.7, -2.45, 0.6, 0.7, 0.16, P.metal, M.Metal)
	return host
end)
-- ── sitting ──
piece("sofa", 8.4, 3.6, 3.6, function(b, P, o)
	b("SofaBase", 0, 0.9, -1.8, 8.2, 1.4, 3.4, P.cloth, M.Fabric, true)
	b("SofaBack", 0, 2.5, -0.5, 8.2, 2, 0.9, P.cloth, M.Fabric, true)
	for _, s in { -1, 1 } do
		b("SofaArm", s * 3.8, 1.9, -1.9, 0.8, 1, 3, P.cloth, M.Fabric)
		b("SofaSeat", s * 1.75, 1.8, -2.1, 3.3, 0.5, 2.6, P.cloth:Lerp(PEARL, 0.14), M.Fabric)
		b("SofaCushion", s * 2.7, 2.6, -1.5, 1.4, 1.3, 0.7, P.accent, M.Fabric)
		b("SofaFoot", s * 3.6, 0.1, -1.8, 0.4, 0.2, 3, P.dark, M.Wood)
	end
end)
piece("armchair", 3.8, 3.6, 3.8, function(b, P, o)
	b("ArmchairBase", 0, 0.9, -1.8, 3.6, 1.8, 3.2, P.accent, M.Fabric, true)
	b("ArmchairBack", 0, 2.7, -0.5, 3.6, 2, 0.8, P.accent, M.Fabric)
	for _, s in { -1, 1 } do
		b("ArmchairArm", s * 1.5, 2.1, -1.9, 0.6, 0.8, 2.8, P.accent:Lerp(INK, 0.12), M.Fabric)
	end
end)
piece("coffee", 4.4, 2.6, 1.8, function(b, P, o)
	b("CoffeeTable", 0, 1.5, -1.3, 4.2, 0.3, 2.4, P.wood, M.Wood, true)
	for _, s in { -1, 1 } do
		b("CoffeeLeg", s * 1.7, 0.7, -1.3, 0.4, 1.4, 2, P.dark, M.Wood)
	end
	b("Magazine", -0.9, 1.72, -1.2, 1.2, 0.14, 0.9, BOOKS[2])
	b("TeaCup", 0.9, 1.85, -1.4, 0.5, 0.4, 0.5, PEARL)
end)
piece("rug", 11, 7, 0.1, function(b, P, o)
	b("Rug", 0, 0.06, -3.5, 11, 0.12, 7, P.cloth:Lerp(INK, 0.12), M.Fabric)
	b("RugInner", 0, 0.1, -3.5, 9.6, 0.12, 5.6, P.accent:Lerp(PEARL, 0.4), M.Fabric)
end, true)
piece("screen", 7, 1.7, 7, function(b, P, o)
	b("ScreenBench", 0, 0.9, -0.85, 6.8, 1.8, 1.6, P.dark, M.Wood, true)
	b("ScreenFoot", 0, 1.95, -0.6, 2.2, 0.3, 0.8, INK)
	b("Screen", 0, 3.9, -0.5, 6, 3.6, 0.3, INK)
	b("ScreenPicture", 0, 3.9, -0.68, 5.6, 3.2, 0.06, C(96, 150, 184))
end)
piece("fireplace", 7, 2.4, 9, function(b, P, o)
	b("ChimneyBreast", 0, 4.4, -0.6, 6, 8.8, 1.2, P.wall:Lerp(STONE, 0.4), M.Brick, true)
	for _, s in { -1, 1 } do
		b("FireSide", s * 2.6, 1.8, -1.5, 1.2, 3.6, 1, STONE, M.Marble, true)
	end
	b("Mantel", 0, 3.8, -1.4, 7, 0.5, 1.8, STONE, M.Marble)
	b("FireDark", 0, 1.6, -1.25, 4, 3.2, 0.16, INK)
	b("FireLog", 0, 0.4, -1.7, 3, 0.7, 0.7, P.dark, M.Wood, false, nil, ROD)
	local fire = b("FireGlow", 0, 1.2, -1.6, 2, 1.1, 0.4, C(255, 156, 84), M.Neon)
	b("MantelClock", 0, 4.6, -1.4, 1, 1.1, 0.6, P.metal, M.Metal)
	return fire
end)
-- ── eating ──
piece("kitchen", 12, 2.8, 8.4, function(b, P, o)
	-- (fridge on the left, then the counter with sink and stove, cupboards and a hood over it)
	b("Fridge", -4.9, 3.7, -1.3, 2.2, 7.4, 2.5, C(206, 212, 216), M.Metal, true)
	b("FridgeLine", -4.9, 4.7, -2.6, 2.1, 0.12, 0.1, INK)
	b("FridgeHandle", -4.1, 5.6, -2.65, 0.16, 1.2, 0.2, INK, M.Metal)
	b("Counter", 1.1, 1.5, -1.25, 9.6, 3, 2.4, P.wood, M.Wood, true)
	b("CounterTop", 1.1, 3.12, -1.3, 9.8, 0.26, 2.7, P.top, M.Marble)
	for k = -2, 2 do
		b("CounterDoor", 1.1 + k * 1.9, 1.6, -2.49, 1.7, 2.3, 0.1, P.wood:Lerp(PEARL, 0.2), M.Wood)
	end
	b("Sink", -1.6, 3.3, -1.4, 1.8, 0.1, 1.4, STEEL, M.Metal)
	b("Tap", -1.6, 3.8, -0.6, 0.2, 1.1, 0.2, STEEL, M.Metal)
	local stove = b("Stove", 3.2, 3.32, -1.4, 2.4, 0.14, 1.8, INK, M.Metal)
	b("Kettle", 2.7, 3.85, -1.4, 0.9, 0.9, 0.9, P.accent, M.Metal, false, nil, BALL)
	b("Pan", 3.9, 3.5, -1.4, 0.3, 0.9, 0.9, IRON, M.Metal, false, UP, ROD)
	b("Splash", 1.1, 4.6, -0.08, 9.6, 2.8, 0.16, P.top:Lerp(P.accent, 0.25), M.Marble)
	b("Cupboard", -1.3, 7.1, -0.75, 4.6, 2.6, 1.5, P.wood, M.Wood)
	b("Cupboard", 5.1, 7.1, -0.75, 1.6, 2.6, 1.5, P.wood, M.Wood)
	b("Hood", 2.7, 7.1, -0.9, 2.8, 0.7, 1.8, STEEL, M.Metal)
	b("HoodPipe", 2.7, 7.9, -0.5, 1, 1, 0.9, STEEL, M.Metal)
	return stove
end)
piece("kitchenette", 7.4, 2.6, 8, function(b, P, o)
	b("Fridge", -2.8, 1.7, -1.2, 1.7, 3.4, 2.2, C(206, 212, 216), M.Metal, true)
	b("Counter", 0.9, 1.5, -1.2, 5.6, 3, 2.3, P.wood, M.Wood, true)
	b("CounterTop", 0.9, 3.1, -1.25, 5.7, 0.24, 2.5, P.top, M.Marble)
	b("Sink", -0.7, 3.26, -1.3, 1.5, 0.1, 1.3, STEEL, M.Metal)
	b("Tap", -0.7, 3.7, -0.6, 0.2, 0.9, 0.2, STEEL, M.Metal)
	local stove = b("Stove", 2.2, 3.28, -1.3, 1.8, 0.14, 1.6, INK, M.Metal)
	b("Kettle", 2.2, 3.8, -1.3, 0.9, 0.9, 0.9, P.accent, M.Metal, false, nil, BALL)
	b("Cupboard", 0.9, 6.9, -0.7, 5.4, 2.2, 1.4, P.wood, M.Wood)
	return stove
end)
piece("island", 8, 3.4, 4, function(b, P, o)
	b("Island", 0, 1.6, -1.7, 7.6, 3.2, 2.6, P.dark, M.Wood, true)
	b("IslandTop", 0, 3.35, -1.7, 8, 0.3, 3.4, P.top, M.Marble)
	b("FruitBowl", 1.6, 3.7, -1.7, 1.4, 0.4, 1.4, P.accent, M.Wood)
	b("Fruit", 1.6, 4.1, -1.7, 0.9, 0.7, 0.9, C(206, 96, 70), nil, false, nil, BALL)
	b("ChopBoard", -1.8, 3.56, -1.7, 1.8, 0.12, 1.1, P.wood, M.Wood)
end)
local function chair(b, P, x: number, z: number, s: number)
	-- (s: which way its back is, along Z)
	b("ChairSeat", x, 1.6, z, 1.6, 0.3, 1.6, P.wood, M.Wood)
	b("ChairLeg", x, 0.72, z, 1.1, 1.45, 1.1, P.dark, M.Wood)
	b("ChairBack", x, 2.9, z + s * 0.7, 1.6, 2.4, 0.22, P.wood, M.Wood)
end
piece("dining", 9, 8.6, 5, function(b, P, o)
	local host = b("DiningTable", 0, 2.6, -4.3, 8.6, 0.35, 3.8, P.wood, M.Wood, true)
	for _, s in { -1, 1 } do
		b("DiningLeg", s * 3.5, 1.2, -4.3, 0.6, 2.45, 2.6, P.dark, M.Wood, true)
		for k = -1, 1 do
			chair(b, P, k * 2.6, -4.3 + s * 3, s)
			b("Plate", k * 2.6, 2.83, -4.3 + s * 1.2, 1.1, 0.12, 1.1, PEARL)
		end
	end
	b("Vase", 0, 3.3, -4.3, 0.6, 1.1, 0.6, P.accent, M.Slate)
	b("Flowers", 0, 4.3, -4.3, 1.3, 1.2, 1.3, C(226, 142, 130), M.Grass, false, nil, BALL)
	return host
end)
piece("table", 4.4, 7.2, 4, function(b, P, o)
	local host = b("DiningTable", 0, 2.5, -3.6, 4, 0.3, 3, P.wood, M.Wood, true)
	b("DiningLeg", 0, 1.18, -3.6, 0.7, 2.35, 0.7, P.dark, M.Wood)
	for _, s in { -1, 1 } do
		chair(b, P, 0, -3.6 + s * 2.6, s)
		b("Plate", 0, 2.71, -3.6 + s * 0.8, 1, 0.12, 1, PEARL)
	end
	return host
end)
-- ── the walls ──
piece("books", 5.4, 1.6, 8, function(b, P, o)
	b("BookcaseBack", 0, 4, -0.15, 5.4, 8, 0.3, P.dark, M.Wood, true)
	for _, s in { -1, 1 } do
		b("BookcaseSide", s * 2.55, 4, -0.8, 0.3, 8, 1.5, P.wood, M.Wood)
	end
	for k = 0, 4 do
		b("BookcaseBoard", 0, 0.2 + k * 1.9, -0.8, 5.1, 0.24, 1.5, P.wood, M.Wood)
		if k < 4 then
			b("Books", -1, 0.32 + k * 1.9 + 0.65, -0.75, 2.8, 1.3, 0.9, BOOKS[k % #BOOKS + 1])
			b("Books", 1.5, 0.32 + k * 1.9 + 0.5, -0.75, 1.6, 1, 0.9, BOOKS[(k + 3) % #BOOKS + 1])
		end
	end
end)
piece("picture", 4, 0.4, 7.6, function(b, P, o)
	local k = o.k or 1
	b("PictureFrame", 0, 6, -0.12, 3.8, 3, 0.24, P.dark, M.Wood)
	b("Picture", 0, 6, -0.26, 3.3, 2.5, 0.06, ({ C(154, 186, 206), C(214, 176, 132), C(120, 148, 118) })[k % 3 + 1])
	b("PictureHill", 0, 5.25, -0.3, 3.3, 1, 0.05, ({ C(86, 126, 104), C(150, 92, 74), C(70, 92, 112) })[k % 3 + 1])
	b("PictureSun", 0.8, 6.5, -0.3, 0.6, 0.6, 0.05, C(246, 224, 170))
end)
piece("crest", 3.4, 0.5, 8, function(b, P, o)
	-- (the crest and name of whoever lives here: the same colour as on their plate outside)
	b("CrestShield", 0, 6.4, -0.15, 2.8, 3.2, 0.3, P.dark, M.Wood)
	b("CrestColour", 0, 6.5, -0.34, 1.7, 1.7, 0.1, o.crest or P.accent, nil, false, A(0, 0, rad(45)))
	return b("NamePlate", 0, 4.4, -0.2, 3.4, 0.8, 0.24, P.metal, M.Metal)
end)
piece("board", 8, 0.7, 8.4, function(b, P, o)
	-- the UPGRADE board: what this home could be next, with a model of it on a shelf
	b("PlanBoard", 0, 5.4, -0.15, 7.6, 5.6, 0.3, P.dark, M.Wood)
	local face = b("PlanPaper", 1.9, 5.4, -0.34, 3.5, 5, 0.08, PEARL)
	b("PlanSky", -1.95, 5.4, -0.34, 3.5, 5, 0.08, C(176, 204, 220))
	b("PlanShelf", -1.95, 3, -1.25, 3.5, 0.2, 2.2, P.wood, M.Wood)
	return face
end)
piece("shoes", 4.2, 1.6, 7, function(b, P, o)
	b("ShoeBench", 0, 0.8, -0.75, 4, 1.6, 1.5, P.wood, M.Wood, true)
	b("CoatBoard", 0, 5.8, -0.12, 4, 0.9, 0.24, P.dark, M.Wood)
	for k = -1, 1 do
		b("Coat", k * 1.2, 4.3, -0.45, 1, 2.9, 0.5, ({ C(92, 112, 140), RED, C(112, 122, 92) })[k + 2], M.Fabric)
	end
	b("Boots", 1.1, 1.95, -0.8, 1, 0.7, 0.9, INK, M.Fabric)
end)
piece("daybook", 3.8, 1.8, 5, function(b, P, o)
	local host = b("HallTable", 0, 1.5, -0.85, 3.6, 3, 1.6, P.wood, M.Wood, true)
	b("DayBook", -0.5, 3.14, -0.9, 1.5, 0.28, 1.1, RED, M.Fabric)
	b("HallLampFoot", 1.2, 3.4, -0.8, 0.4, 0.8, 0.4, P.metal, M.Metal)
	b("HallLamp", 1.2, 4.2, -0.8, 1, 0.9, 1, WARM, M.Neon)
	return host
end)
piece("gearrack", 5.6, 1.6, 7, function(b, P, o)
	-- (real weapons, your own first (o.arms): each client near it draws them, Hunter/WeaponStand)
	local host = b("GearRack", 0, 3.4, -0.2, 5.4, 6.8, 0.4, P.dark, M.Wood, true)
	b("RackFoot", 0, 0.5, -0.8, 5.4, 1, 1.4, P.wood, M.Wood, true)
	b("RackBar", 0, 6.4, -0.5, 5.2, 0.3, 0.24, P.wood, M.Wood)
	local hooks = {}
	for k = -1, 1 do
		b("RackHook", k * 1.7, 6.25, -0.7, 0.34, 0.1, 0.3, P.metal, M.Metal)
		hooks[k + 2] = CFrame.new(k * 1.7, 2.82, -0.56)
	end
	if host then
		WeaponStand.fit(host, hooks, { ids = o.arms, set = "wall", grade = o.grade or 2, seed = o.k or 5 }, { room = 5.1 })
	end
	return host
end)
piece("plant", 2.4, 2.4, 6, function(b, P, o)
	b("Pot", 0, 0.8, -1.2, 1.7, 1.6, 1.7, P.accent, M.Slate, true)
	b("Stem", 0, 2.4, -1.2, 0.3, 2, 0.3, C(96, 84, 58), M.Wood)
	b("Leaf", 0, 3.6, -1.2, 2, 2, 2, LEAF, M.Grass, false, A(0, rad(45), 0))
	b("Leaf", 0, 4.8, -1.2, 1.4, 1.8, 1.4, LEAF:Lerp(C(140, 172, 96), 0.35), M.Grass)
end)
piece("floorlamp", 1.8, 1.8, 7, function(b, P, o)
	b("LampFoot", 0, 0.15, -0.9, 1.5, 0.3, 1.5, P.metal, M.Metal)
	b("LampPole", 0, 3, -0.9, 0.24, 5.6, 0.24, P.metal, M.Metal)
	return b("LampShade", 0, 6.2, -0.9, 1.7, 1.3, 1.7, WARM, M.Neon)
end)
-- ── the study ──
piece("desk", 6, 5.4, 4.4, function(b, P, o)
	b("StudyDesk", 0, 2.7, -1.5, 5.8, 0.3, 2.8, P.wood, M.Wood, true)
	for _, s in { -1, 1 } do
		b("DeskSide", s * 2.4, 1.28, -1.5, 0.9, 2.56, 2.5, P.dark, M.Wood, true)
	end
	b("DeskScreenFoot", 0, 3, -0.9, 1, 0.4, 0.6, INK)
	b("DeskScreen", 0, 3.8, -0.9, 2.6, 1.3, 0.16, C(104, 156, 184))
	b("OpenBook", 1.8, 2.94, -1.8, 1.3, 0.14, 1, PEARL)
	b("DeskLamp", -2.2, 3.3, -1.1, 0.6, 0.9, 0.6, WARM, M.Neon)
	chair(b, P, 0, -4.1, -1)
end)
piece("globe", 2.6, 2.6, 5, function(b, P, o)
	b("GlobeStand", 0, 1.1, -1.3, 1.2, 2.2, 1.2, P.dark, M.Wood, true)
	b("Globe", 0, 3.3, -1.3, 2.4, 2.4, 2.4, C(82, 128, 158), nil, false, nil, BALL)
	b("GlobeRing", 0, 3.3, -1.3, 0.16, 2.6, 2.6, P.metal, M.Metal, false, nil, ROD)
end)
-- ── washing ──
piece("bath", 8.4, 4.4, 3, function(b, P, o)
	b("BathTub", 0, 1.2, -2.2, 8, 2.4, 4, PEARL, M.Marble, true)
	b("BathWater", 0, 2.42, -2.2, 7, 0.1, 3, WATER, M.Glass)
	b("BathTap", 3.6, 2.9, -2.2, 0.4, 1, 0.4, P.metal, M.Metal)
end)
piece("shower", 4.4, 4.4, 8, function(b, P, o)
	b("ShowerTray", 0, 0.2, -2.2, 4.2, 0.4, 4.2, PEARL, M.Marble)
	b("ShowerGlass", 0, 3.8, -4.25, 4.2, 7, 0.16, GLASS, M.Glass, true).Transparency = 0.6
	b("ShowerPipe", 0, 4.2, -0.15, 0.24, 6.6, 0.3, STEEL, M.Metal)
	b("ShowerHead", 0, 7.4, -0.8, 1, 0.3, 1.4, STEEL, M.Metal)
end)
piece("sink", 4.2, 2.2, 7.6, function(b, P, o)
	b("SinkStand", 0, 1.5, -1, 4, 3, 2, P.wood, M.Wood, true)
	b("SinkBowl", 0, 3.15, -1, 4.1, 0.3, 2.1, PEARL, M.Marble)
	b("SinkTap", 0, 3.7, -0.4, 0.3, 0.9, 0.3, P.metal, M.Metal)
	b("SinkMirror", 0, 6, -0.12, 3.4, 3, 0.24, C(198, 216, 224), M.Glass)
end)
piece("toilet", 2.4, 3.4, 4, function(b, P, o)
	b("ToiletTank", 0, 2.4, -0.5, 2.1, 1.7, 0.9, PEARL, nil, true)
	b("ToiletBowl", 0, 0.9, -1.8, 1.7, 1.8, 2.6, PEARL, nil, true)
	b("ToiletLid", 0, 1.9, -2, 1.8, 0.2, 2.2, C(250, 250, 250))
end)
piece("washer", 2.8, 2.6, 3.4, function(b, P, o)
	b("Washer", 0, 1.6, -1.2, 2.6, 3.2, 2.4, PEARL, M.Metal, true)
	b("WasherDoor", 0, 1.6, -2.45, 0.14, 1.7, 1.7, C(94, 122, 140), M.Glass, false, FWD, ROD)
end)
-- ── training and work ──
piece("dummy", 4.4, 1.8, 6.4, function(b, P, o)
	b("DummyFoot", 0, 0.2, -0.9, 2, 0.4, 1.6, P.dark, M.Wood, true)
	b("DummyPost", 0, 1.4, -0.9, 0.6, 2.4, 0.6, P.dark, M.Wood)
	b("Dummy", 0, 3.8, -0.9, 1.9, 2.4, 1.3, C(206, 176, 130), M.Fabric, true)
	b("DummyArms", 0, 4.3, -0.9, 4, 0.5, 0.5, P.wood, M.Wood)
	b("DummyHead", 0, 5.6, -0.9, 1.2, 1.2, 1.2, C(206, 176, 130), M.Fabric, false, nil, BALL)
	b("DummyMark", 0, 3.9, -1.58, 0.9, 0.9, 0.1, RED)
end)
piece("mat", 16, 14, 0.2, function(b, P, o)
	b("Mat", 0, 0.1, -7, 16, 0.2, 14, C(74, 100, 134), M.Fabric)
	b("MatRing", 0, 0.16, -7, 0.2, 10, 10, C(220, 210, 184), M.Fabric, false, UP, ROD)
end, true)
piece("weights", 6, 2, 4, function(b, P, o)
	b("WeightRack", 0, 1.4, -0.9, 5.6, 0.4, 1.6, IRON, M.Metal, true)
	for _, s in { -1, 1 } do
		b("WeightLeg", s * 2.4, 0.6, -0.9, 0.4, 1.2, 1.6, IRON, M.Metal)
	end
	for k = -1, 1 do
		b("Weight", k * 1.7, 2.1, -0.9, 1.3, 1, 1, INK, M.Metal, false, nil, ROD)
	end
end)
piece("ringrune", 9, 9, 0.2, function(b, P, o)
	b("RuneDais", 0, 0.08, -4.5, 0.16, 9, 9, C(58, 54, 74), M.Slate, false, UP, ROD)
	b("RuneRing", 0, 0.11, -4.5, 0.16, 8, 8, C(158, 138, 220), M.Neon, false, UP, ROD)
	b("RuneInner", 0, 0.14, -4.5, 0.16, 7.6, 7.6, C(50, 46, 66), M.Slate, false, UP, ROD)
	for k = 0, 2 do
		b("RuneBar", 0, 0.24, -4.5, 6.4, 0.06, 0.24, C(158, 138, 220), M.Neon, false, A(0, rad(k * 60), 0))
	end
end, true)
piece("circle", 15.2, 15.2, 5, function(b, P, o) end, true)
piece("runeshelf", 5, 1.6, 6, function(b, P, o)
	b("RuneShelf", 0, 1.6, -0.75, 4.8, 3.2, 1.5, P.dark, M.Wood, true)
	b("RuneCloth", 0, 3.24, -0.75, 4.9, 0.1, 1.6, C(86, 70, 128), M.Fabric)
	for k = -1, 1 do
		b("RuneStone", k * 1.4, 3.9, -0.75, 0.7, 1.3, 0.7, ({ C(120, 196, 226), C(168, 130, 222), C(236, 176, 92) })[k + 2], M.Glass, false, A(0, rad(45), 0))
	end
end)
piece("toolbench", 7.4, 2.6, 7, function(b, P, o)
	b("ToolBench", 0, 2.6, -1.25, 7.2, 0.5, 2.5, P.wood, M.WoodPlanks, true)
	for _, s in { -1, 1 } do
		b("ToolLeg", s * 3.1, 1.18, -1.25, 0.8, 2.36, 2.2, P.dark, M.Wood, true)
	end
	if not o.low then
		b("ToolBoard", 0, 5.2, -0.12, 7, 3, 0.24, P.dark:Lerp(STONE, 0.3), M.Wood)
	end
	for k = -2, if o.low then -3 else 2 do
		b("Tool", k * 1.3, 5.2, -0.32, 0.35, 1.9 - math.abs(k) * 0.2, 0.18, STEEL, M.Metal)
	end
	b("Vice", 2.4, 3.2, -1.6, 1, 0.8, 1.2, IRON, M.Metal)
end)
-- ── a room that isn't yours yet ──
piece("sheets", 6, 4.4, 5, function(b, P, o)
	b("SheetBox", 0, 1.5, -2, 5.4, 3, 3.6, C(222, 218, 208), M.Fabric, true)
	b("SheetTop", -0.9, 3.7, -1.6, 2.8, 1.4, 2.2, C(214, 210, 200), M.Fabric)
	b("SheetHem", 0, 0.12, -2.1, 5.9, 0.24, 4.2, C(206, 202, 192), M.Fabric)
end)
piece("sign", 3.6, 1.2, 5, function(b, P, o)
	b("SignFoot", 0, 0.15, -0.6, 2, 0.3, 1.2, P.dark, M.Wood, true)
	b("SignPost", 0, 1.6, -0.6, 0.3, 2.8, 0.3, P.dark, M.Wood)
	return b("RoomSign", 0, 3.8, -0.6, 3.6, 2, 0.24, INK)
end)
-- ── out of doors ──
piece("tree", 6, 6, 13, function(b, P, o)
	b("TreeTrunk", 0, 2.9, -3, 1.1, 5.8, 1.1, C(118, 88, 66), M.Wood, true)
	b("TreeCrown", 0, 8, -3, 6, 6, 6, LEAF, M.Grass, false, nil, BALL)
	b("TreeCrown", 0.8, 10.8, -3.4, 4, 4, 4, LEAF:Lerp(C(150, 176, 96), 0.35), M.Grass, false, nil, BALL)
end)
piece("bushes", 8, 2.4, 3, function(b, P, o)
	b("BedEdge", 0, 0.35, -1.2, 8, 0.7, 2.4, STONE, M.Slate, true)
	for k = -1, 1 do
		b("Bush", k * 2.6, 1.6, -1.2, 2.3, 2, 2, LEAF, M.Grass, false, A(0, rad(20 + k * 30), 0))
		b("Bloom", k * 2.6, 2.7, -1.2, 1.2, 0.5, 1.2, ({ C(224, 128, 132), C(240, 206, 120), C(196, 150, 208) })[k + 2], M.Grass)
	end
end)
piece("lounger", 3, 7, 3, function(b, P, o)
	b("LoungerBase", 0, 0.9, -3.8, 2.6, 0.3, 6, P.wood, M.Wood, true)
	for _, z in { -1.4, -6.2 } do
		b("LoungerLeg", 0, 0.38, z, 2.2, 0.76, 0.4, P.dark, M.Wood)
	end
	b("LoungerPad", 0, 1.2, -4.3, 2.4, 0.4, 4.9, PEARL, M.Fabric)
	b("LoungerBack", 0, 2, -1.1, 2.4, 2, 0.4, PEARL, M.Fabric)
end)
piece("terrace_table", 7, 7, 9, function(b, P, o)
	b("ParasolFoot", 0, 0.2, -3.5, 2, 0.4, 2, STONE, M.Slate)
	b("ParasolPole", 0, 4.3, -3.5, 0.3, 8.2, 0.3, P.wood, M.Wood)
	b("GardenTable", 0, 2.5, -3.5, 0.3, 4, 4, P.wood, M.Wood, true, UP, ROD)
	b("Parasol", 0, 8.4, -3.5, 7, 0.5, 7, P.accent, M.Fabric)
	b("ParasolTop", 0, 8.9, -3.5, 4, 0.5, 4, PEARL, M.Fabric)
	for _, s in { -1, 1 } do
		chair(b, P, 0, -3.5 + s * 2.6, s)
	end
end)
piece("laundry", 9, 1.4, 6.4, function(b, P, o)
	for _, s in { -1, 1 } do
		b("LaundryFoot", s * 4, 0.15, -0.7, 0.8, 0.3, 1.4, STONE, M.Concrete)
		b("LaundryPole", s * 4, 3.2, -0.7, 0.3, 6, 0.3, IRON, M.Metal)
	end
	b("LaundryLine", 0, 6, -0.7, 8, 0.1, 0.1, PEARL)
	for k = -1, 1 do
		b("Laundry", k * 2.3, 4.8, -0.7, 1.8, 2.3, 0.12, ({ PEARL, P.cloth, P.accent })[k + 2], M.Fabric)
	end
end)
piece("watertank", 5, 5, 8, function(b, P, o)
	for _, s in { -1, 1 } do
		b("TankFoot", s * 1.5, 1, -2.5, 0.5, 2, 4, IRON, M.Metal, true)
	end
	b("WaterTank", 0, 4.4, -2.5, 4.8, 4.6, 4.6, C(74, 130, 172), nil, true, UP, ROD)
	b("TankCap", 0, 6.9, -2.5, 0.4, 2, 2, PEARL, nil, false, UP, ROD)
end)
piece("pool", 26, 11, 0.8, function(b, P, o)
	b("PoolEdge", 0, 0.25, -5.5, 26, 0.5, 11, PEARL, M.Marble, true)
	b("PoolWater", 0, 0.52, -5.5, 23.6, 0.1, 8.6, C(92, 180, 206), M.Glass)
	for k = -1, 1 do
		b("PoolLight", k * 7, 0.56, -5.5, 3.4, 0.06, 0.3, C(206, 240, 244), M.Neon)
	end
end)
piece("pond", 14, 9, 1, function(b, P, o)
	b("PondEdge", 0, 0.3, -4.5, 14, 0.6, 9, STONE, M.Slate, true)
	b("PondWater", 0, 0.62, -4.5, 12.4, 0.1, 7.4, WATER, M.Glass)
	b("LilyPad", -3, 0.72, -4, 1.4, 0.1, 1.4, LEAF, M.Grass)
	b("LilyPad", 2.6, 0.72, -5.4, 1.2, 0.1, 1.2, LEAF, M.Grass)
end)
piece("fountain", 9, 9, 7, function(b, P, o)
	b("FountainBowl", 0, 0.8, -4.5, 1.6, 9, 9, STONE, M.Marble, true, UP, ROD)
	b("FountainWater", 0, 1.62, -4.5, 0.12, 8, 8, WATER, M.Glass, false, UP, ROD)
	b("FountainStem", 0, 3, -4.5, 1.1, 2.8, 1.1, STONE, M.Marble)
	b("FountainDish", 0, 4.6, -4.5, 0.5, 3.8, 3.8, STONE, M.Marble, false, UP, ROD)
	b("FountainJet", 0, 5.6, -4.5, 0.4, 1.6, 0.4, C(196, 226, 234), M.Glass)
end)
piece("vegetables", 8, 3.4, 2.4, function(b, P, o)
	b("VegBox", 0, 0.6, -1.7, 8, 1.2, 3.2, P.wood, M.WoodPlanks, true)
	b("VegSoil", 0, 1.22, -1.7, 7.4, 0.1, 2.6, C(92, 68, 52), M.Slate)
	for k = -1, 1 do
		b("Vegetable", k * 2.3, 1.7, -1.7, 1.3, 1, 1.9, ({ LEAF, C(150, 176, 92), C(196, 92, 66) })[k + 2], M.Grass)
	end
end)
piece("path", 6, 14, 0.1, function(b, P, o)
	b("Path", 0, 0.05, -7, 6, 0.1, 14, C(196, 186, 166), M.Slate)
end, true)
piece("swing", 7, 4, 8, function(b, P, o)
	for _, s in { -1, 1 } do
		b("SwingPost", s * 3.1, 3.8, -2, 0.4, 7.6, 0.4, P.wood, M.Wood, true)
		b("SwingFoot", s * 3.1, 0.15, -2, 0.6, 0.3, 3.6, P.dark, M.Wood)
		b("SwingRope", s * 0.9, 4.6, -2, 0.12, 5.6, 0.12, IRON)
	end
	b("SwingBar", 0, 7.5, -2, 6.8, 0.4, 0.5, P.wood, M.Wood)
	b("SwingSeat", 0, 1.8, -2, 2.4, 0.2, 1, P.accent, M.Wood)
end)
piece("gardenlamp", 1.4, 1.4, 6, function(b, P, o)
	b("GardenLampFoot", 0, 0.2, -0.7, 1, 0.4, 1, IRON, M.Metal)
	b("GardenLampPole", 0, 2.6, -0.7, 0.3, 4.6, 0.3, IRON, M.Metal)
	return b("GardenLamp", 0, 5.2, -0.7, 0.9, 1, 0.9, WARM, M.Neon)
end)
piece("statue", 4, 4, 11, function(b, P, o)
	b("StatuePlinth", 0, 1.2, -2, 3.6, 2.4, 3, STONE, M.Marble, true)
	for _, s in { -1, 1 } do
		b("StatueLeg", s * 0.55, 3.5, -2, 1, 2.2, 1, P.metal, M.Metal)
	end
	b("StatueBody", 0, 5.6, -2, 2.1, 2.1, 1.1, P.metal, M.Metal)
	b("StatueHead", 0, 7.25, -2, 1.2, 1.2, 1.2, P.metal, M.Metal)
	b("StatueArm", -1.5, 5.6, -2, 1, 2.1, 1, P.metal, M.Metal)
	b("StatueArm", 1.5, 7.2, -2, 1, 2.2, 1, P.metal, M.Metal)
	b("StatueBlade", 1.5, 9.8, -2, 0.4, 3.4, 0.2, STEEL, M.Metal)
end)
-- ── grand rooms ──
piece("piano", 6.6, 5, 5, function(b, P, o)
	b("Piano", 0, 2.4, -1.1, 6.2, 4.8, 1.8, INK, M.Wood, true)
	b("PianoShelf", 0, 2.6, -2.4, 6, 0.5, 1.2, INK, M.Wood)
	b("PianoKeys", 0, 2.9, -2.4, 5.4, 0.12, 0.9, PEARL)
	b("PianoLeg", 0, 1.18, -2.8, 5.6, 2.36, 0.3, INK, M.Wood)
	b("PianoStoolLeg", 0, 0.6, -4.2, 1.6, 1.2, 0.9, P.dark, M.Wood)
	b("PianoStool", 0, 1.35, -4.2, 2.4, 0.3, 1.4, RED, M.Fabric)
end)
piece("pillar", 3, 3, 25, function(b, P, o)
	local h = o.h or 25
	b("Pillar", 0, h / 2, -1.5, h, 2.2, 2.2, P.top, M.Marble, true, UP, ROD)
	b("PillarFoot", 0, 0.4, -1.5, 3, 0.8, 3, P.dark, M.Marble, true)
	b("PillarHead", 0, h - 0.4, -1.5, 3, 0.8, 3, P.metal, M.Metal)
end)
piece("toys", 5, 3, 3, function(b, P, o)
	b("ToyBox", -1, 0.8, -1.2, 2.8, 1.6, 2, C(206, 126, 86), M.Wood, true)
	b("ToyBall", 1.6, 0.6, -1.6, 1.2, 1.2, 1.2, RED, nil, false, nil, BALL)
	b("ToyBlock", -1, 2.05, -1.2, 0.9, 0.9, 0.9, C(96, 150, 190))
end)
-- ── what comes with doing it up (Hunter/HomeTouches puts them in the gaps) ──
piece("art", 3, 0.5, 7.4, function(b, P, o)
	local k = o.k or 1
	b("ArtFrame", 0, 5.6, -0.12, 2.8, 3.4, 0.24, if k % 2 == 0 then P.metal else P.dark, M.Wood)
	b("Art", 0, 5.6, -0.26, 2.3, 2.9, 0.06, ({ C(222, 206, 172), C(70, 96, 130), C(188, 108, 84), C(114, 146, 126) })[k])
	b("ArtShape", (k - 2.5) * 0.2, 5.1, -0.3, 1.3, 1.3, 0.05, P.accent, nil, false, A(0, 0, rad(if k % 2 == 0 then 0 else 90)))
end)
piece("sidetable", 2.6, 1.5, 4.4, function(b, P, o)
	b("SideTable", 0, 1.3, -0.75, 2.4, 2.6, 1.3, P.wood, M.Wood, true)
	b("SideTableTop", 0, 2.7, -0.75, 2.6, 0.2, 1.5, P.dark, M.Wood)
	b("LampFoot", -0.5, 3.1, -0.75, 0.3, 0.6, 0.3, P.metal, M.Metal)
	b("LampShade", -0.5, 3.8, -0.75, 1, 0.9, 1, WARM, M.Neon)
	b("Books", 0.7, 2.95, -0.75, 0.8, 0.3, 0.7, BOOKS[(o.k or 1) % #BOOKS + 1])
end)
piece("vase", 1.6, 1.6, 4.3, function(b, P, o)
	b("VaseFoot", 0, 0.15, -0.8, 1, 0.3, 1, P.accent:Lerp(P.dark, 0.4), M.Slate, true)
	b("Vase", 0, 1, -0.8, 1.3, 1.4, 1.3, P.accent, M.Slate, true)
	b("VaseBelly", 0, 1, -0.8, 1.25, 1, 1.25, P.accent, M.Slate, false, A(0, rad(45), 0))
	b("VaseNeck", 0, 1.9, -0.8, 0.5, 0.7, 0.5, P.accent, M.Slate)
	b("Twigs", 0, 2.8, -0.8, 0.36, 1.5, 0.36, C(96, 112, 68), M.Grass)
	local bloom = if (o.k or 1) % 2 == 0 then C(226, 152, 160) else LEAF:Lerp(C(160, 186, 110), 0.4)
	for k, q in { { -0.16, 3.1 }, { 0.05, 3.7 }, { 0.2, 3.3 } } do
		b("Bloom", q[1] * 2.2, q[2] + 0.1, -0.8 + (k - 2) * 0.3, 0.66, 0.6, 0.66, bloom, M.Grass, false, A(0, rad(20 + k * 25), 0))
	end
end)
piece("bigshelf", 4.4, 1.2, 7.4, function(b, P, o)
	for k = 0, 1 do
		local y = 4.4 + k * 1.7
		b("Shelf", 0, y, -0.55, 4.4, 0.2, 1.1, P.wood, M.Wood)
		b("Books", if k == 0 then -1.2 else 1.2, y + 0.6, -0.5, 1.5, 1, 0.7, BOOKS[((o.k or 1) + k) % #BOOKS + 1])
		b("ShelfJar", if k == 0 then 1.1 else -1.1, y + 0.5, -0.5, 0.7, 0.8, 0.7, if k == 0 then P.accent else P.metal, M.Slate)
	end
end)
piece("walllamp", 0.9, 1, 7, function(b, P, o)
	b("WallLampArm", 0, 5.8, -0.35, 0.4, 0.3, 0.7, P.metal, M.Metal)
	b("WallLamp", 0, 6.3, -0.6, 0.6, 0.9, 0.6, WARM, M.Neon)
end)
piece("bust", 2, 2, 6.6, function(b, P, o)
	b("Plinth", 0, 1.7, -1, 1.7, 3.4, 1.7, P.top, M.Marble, true)
	b("PlinthTop", 0, 3.5, -1, 2, 0.24, 2, P.metal, M.Metal)
	b("BustChest", 0, 4.2, -1, 1.7, 1.2, 0.9, STONE, M.Marble)
	b("BustNeck", 0, 4.9, -1, 0.5, 0.4, 0.5, STONE, M.Marble)
	b("BustHead", 0, 5.6, -1, 1, 1.1, 1, STONE, M.Marble)
end)
piece("tapestry", 3, 0.5, 8.6, function(b, P, o)
	b("BannerRod", 0, 8.2, -0.17, 3, 0.24, 0.34, P.metal, M.Metal)
	b("HomeBanner", 0, 5.6, -0.2, 2.5, 5, 0.14, (o.crest or P.cloth):Lerp(P.dark, 0.25), M.Fabric)
	b("BannerHem", 0, 3.2, -0.21, 2.5, 0.3, 0.18, P.metal, M.Metal)
	if o.logo then
		b("BannerMark", 0, 5.9, -0.3, 2.1, 2.1, 0.06, P.accent, M.Fabric) -- (their guild's logo goes on it: server/HunterLive/Homes)
	else
		b("BannerMark", 0, 5.9, -0.3, 1.3, 1.3, 0.06, P.accent, M.Fabric)
		b("BannerHeart", 0, 5.9, -0.34, 0.7, 0.7, 0.06, P.dark, M.Fabric)
	end
end)
-- (kept clear on purpose: where a trophy, a weapon or a piece of your own stands)
piece("spot", 5.4, 3, 8.4, function() end)
piece("forge", 10.6, 5.6, 11, function() end)
piece("ride", 9, 17, 6, function() end)

function HomeThings.put(kind: string, b: any, P: any, o: any?): any
	return MAKE[kind](b, P, o or {})
end

-- ── the ride in the garage ──
local RIDE = {
	gw_ride_bike = { "bike", C(96, 146, 126) }, gw_ride_scooter = { "bike", C(222, 160, 82), true }, gw_ride_raid_bike = { "bike", C(52, 56, 66), true },
	gw_ride_hatchback = { "car", C(142, 168, 186), 4, 2.6 }, gw_ride_van = { "car", C(84, 92, 84), 6, 4 }, gw_ride_sports = { "car", RED, 5, 1.4 },
	gw_ride_limo = { "car", INK, 7, 2 }, gw_ride_heli = { "car", INK, 7, 2 },
}
function HomeThings.ride(b: any, id: string?)
	local r = RIDE[id or ""]
	if not r then
		-- (nothing to ride yet: an oil stain and a cover on a hook)
		b("OilStain", 0, 0.05, -8, 0.1, 4, 4, C(96, 96, 100), M.Slate, false, UP, ROD)
		return
	end
	local tone = r[2]
	local function wheel(x: number, z: number, d: number, t: number)
		b("RideWheel", x, d / 2, z, t, d, d, C(40, 42, 48), M.Slate, true, nil, ROD)
		b("RideHub", x, d / 2, z, t + 0.1, d * 0.45, d * 0.45, STEEL, M.Metal, false, nil, ROD)
	end
	if r[1] == "bike" then
		local big = r[3] == true
		wheel(0, -5.6, 2.4, if big then 0.7 else 0.3)
		wheel(0, -10.4, 2.4, if big then 0.7 else 0.3)
		b("RideFrame", 0, 2, -8, if big then 1 else 0.3, if big then 1.4 else 0.4, 4.4, tone, M.Metal, true)
		b("RideSeat", 0, 3, -9, 0.9, 0.6, 1.9, INK, M.Fabric)
		b("RideFork", 0, 2.6, -5.8, 0.35, 2.6, 0.4, STEEL, M.Metal)
		b("RideBars", 0, 3.9, -5.9, 2.4, 0.25, 0.3, INK, M.Metal)
		b("RideLamp", 0, 3.4, -5.4, 0.6, 0.6, 0.5, WARM, M.Neon)
		b("RideStand", 0.5, 0.6, -8, 0.2, 1.2, 0.2, STEEL, M.Metal)
		return
	end
	local len, cab = 9 + r[3], r[4]
	local z = -8.5
	for _, x in { -2.5, 2.5 } do
		wheel(x, z + len * 0.32, 2, 0.8)
		wheel(x, z - len * 0.32, 2, 0.8)
	end
	b("RideBody", 0, 2, z, 5.6, 1.9, len, tone, M.Metal, true)
	b("RideCabin", 0, 2.95 + cab / 2, z + len * 0.06, 5, cab, len * (if cab > 3 then 0.8 else 0.52), tone:Lerp(INK, 0.1), M.Metal, true)
	b("RideGlass", 0, 3 + cab * 0.55, z + len * 0.06, 5.14, cab * 0.5, len * (if cab > 3 then 0.7 else 0.42), C(92, 122, 142), M.Glass)
	for _, s in { -1, 1 } do
		b("RideLamp", s * 2, 2.2, z - len / 2 - 0.05, 0.9, 0.5, 0.2, WARM, M.Neon)
		b("RideTail", s * 2, 2.2, z + len / 2 + 0.05, 0.9, 0.4, 0.2, C(206, 62, 56), M.Neon)
	end
	b("RideBumper", 0, 1.3, z - len / 2 - 0.1, 5.4, 0.5, 0.4, STEEL, M.Metal)
end
HomeThings.RIDE = RIDE

return HomeThings
