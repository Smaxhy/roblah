--[[
	THE FLOOR PLANS OF THE HOMES (BitLeveling): one for the rented room and one for each home of
	Games/BitLeveling/Homes, drawn by hand, none like another. Hunter/RoomShell puts up the walls,
	Hunter/HomeThings the furniture, server/HunterLive/Homes the things you use.

		rented     one room over the street
		rooftop    a room, and the whole flat roof
		officetel  one tall room with a bed loft up a stair, a bathroom, a balcony
		apartment  eight rooms on one floor, a long balcony over the river
		townhouse  two floors round a stair hall, a back garden, a garage
		penthouse  a hall of glass two floors high, a gallery, a roof terrace with a pool, a ride bay
		estate     a great hall with a double gallery, a trophy hall, a training hall, a garage, grounds

	Studs. The front door is in a wall that runs along x, and you come in looking along -Z.
		things = { { kind, room, side, along, ... } }    side N S W E: against that wall, along from its
		         middle; side C: from the middle of the room, dx, dz, turn. o = more for the piece
		need   = 1..3: it is only there once that room is added (Property.ROOMS); before = true: only until
]]

local C, M = Color3.fromRGB, Enum.Material
local TILE, CONCRETE, GRASS, DECK = C(206, 212, 214), C(164, 162, 156), C(98, 144, 84), C(172, 136, 100)

local function room(id: string, x0: number, z0: number, x1: number, z1: number, o: any?): any
	local r: any = { id = id, x0 = x0, z0 = z0, x1 = x1, z1 = z1 }
	for k, v in o or {} do
		r[k] = v
	end
	return r
end
local function hole(kind: string, axis: string, line: number, from: number, to: number, o: any?): any
	local h: any = { kind = kind, axis = axis, line = line, from = from, to = to }
	for k, v in o or {} do
		h[k] = v
	end
	return h
end
local function thing(kind: string, where: string, side: string, along: number, o: any?): any
	local t: any = { kind = kind, room = where, side = side, along = along }
	for k, v in o or {} do
		t[k] = v
	end
	return t
end
local function free(kind: string, where: string, dx: number, dz: number, turn: number?, o: any?): any
	local t = thing(kind, where, "C", dx, o)
	t.dz, t.turn = dz, turn or 0
	return t
end

local tiles = { floor = TILE, mat = M.Slate }
local function up(o: any?): any
	local r: any = { y = 13 }
	for k, v in o or {} do
		r[k] = v
	end
	return r
end

local Plans: { [number]: any } = {}

-- ── the rented room ─────────────────────────────────────────────────────────
Plans[0] = {
	id = "rented", name = "Rented Room",
	rooms = { room("room", -14, -11, 14, 11, { h = 11 }) },
	holes = { hole("front", "x", 11, 4, 10), hole("window", "x", -11, -3, 5, { inside = 1 }) },
	views = { N = "street" },
	spawn = { "room", 7, 5 },
	things = {
		thing("bed", "room", "W", -5.6), thing("wardrobe", "room", "W", 2), thing("forge", "room", "S", -8.2), thing("spot", "room", "S", 0.2),
		thing("kitchenette", "room", "E", -7), thing("board", "room", "E", 0.8), thing("gearrack", "room", "E", 7.7), thing("daybook", "room", "N", 8.9),
		free("table", "room", 2, -5.6, 90),
	},
	family = { { "room", -1, 1, 180 } }, wait = { { "room", 1, 4, -90 } }, trouble = { "room", 5, 0 },
}

-- ── a room, and the whole flat roof ─────────────────────────────────────────
Plans[1] = {
	id = "home_rooftop", name = "Rooftop Room",
	rooms = {
		room("room", -20, 0, 20, 22), room("roof", -24, -30, 24, 0, { out = "parapet", floor = C(122, 156, 128), mat = M.Concrete }),
	},
	holes = {
		hole("front", "x", 22, -3, 3), hole("slide", "x", 0, -9, 9, { h = 9 }), hole("window", "z", 20, 8, 15, { inside = -1 }),
	},
	views = { N = "roofs", E = "roofs", W = "roofs" },
	spawn = { "room", 0, 6 },
	things = {
		thing("bed", "room", "W", -5.6), thing("wardrobe", "room", "W", 3), thing("chest", "room", "W", 8.2), thing("board", "room", "S", -9),
		thing("kitchenette", "room", "S", 8), thing("books", "room", "S", 15, { need = 1 }), thing("plant", "room", "S", 14, { before = 1 }),
		thing("gearrack", "room", "E", 7.8), thing("daybook", "room", "E", -5.9), thing("spot", "room", "N", 12.5), thing("crest", "room", "N", 17.6), free("table", "room", 11.5, 0, 0),
		free("rug", "room", -1, -4.6, 0), free("armchair", "room", -4.6, -1.6, 180),
		thing("forge", "roof", "W", 8), thing("weights", "roof", "W", -0.5), thing("toolbench", "roof", "W", -8.6, { need = 2, low = true }),
		thing("watertank", "roof", "N", -13), thing("bushes", "roof", "N", -4), thing("gardenlamp", "roof", "N", 1.8), thing("bushes", "roof", "N", 7.5),
		thing("vegetables", "roof", "E", -6), thing("gardenlamp", "roof", "E", 0), free("laundry", "roof", 16, 9, 0),
		free("lounger", "roof", 5, -3, 0), free("lounger", "roof", 9.4, -3, 0),
		free("terrace_table", "roof", -7, -3, 0, { before = 3 }), free("ringrune", "roof", -7, -3.4, 0, { need = 3 }),
	},
	family = { { "roof", -1, 4, 180 }, { "room", 2, -3, 90 }, { "roof", 13, 3, 160 } },
	wait = { { "room", -5, 5, -70 } }, trouble = { "roof", 4, 6 },
}

-- ── one tall room and a loft ────────────────────────────────────────────────
Plans[2] = {
	id = "home_officetel", name = "Officetel Studio",
	rooms = {
		room("living", -18, -2, 22, 18, { h = 18 }), room("kitchen", -18, -14, 4, -2, { h = 8.5, floor = TILE, mat = M.Slate }),
		room("bath", 4, -14, 22, -2, { h = 8.5, floor = TILE, mat = M.Slate }), room("loft", -18, -14, 22, -2, { y = 9.5, h = 8.5 }),
		room("balcony", 22, -2, 32, 18, { out = "glass", floor = DECK, mat = M.WoodPlanks }),
	},
	holes = {
		hole("front", "x", 18, 14, 20), hole("open", "x", -2, -11, 3.4, { h = 8.5 }), hole("door", "x", -2, 6, 10, { h = 7.8 }),
		hole("rail", "x", -2, -12.4, 22, { y = 9.5, h = 8.5 }), hole("open", "x", -2, -18, -12.4, { y = 9.5, h = 8.5 }),
		hole("slide", "z", 22, 0, 16, { h = 14 }), hole("window", "x", -14, -16.5, -11.5, { inside = 1, h = 4 }),
		hole("window", "x", -14, -4, 8, { y = 9.5, sill = 2.4, h = 5, inside = 1 }),
	},
	stairs = { { x0 = -17.6, x1 = -12.9, from = 11.6, to = -2, y0 = 0, y1 = 9.5, open = { -12.7 } } },
	views = { N = "high", E = "high" }, tall = 78, seed = 5,
	spawn = { "living", 15, 4 },
	things = {
		thing("gearrack", "living", "S", -16.7), thing("board", "living", "S", -9.6), thing("forge", "living", "S", 0.2), thing("spot", "living", "S", 8.6),
		thing("spot", "living", "N", 12.6), thing("daybook", "living", "N", 17.6), free("sofa", "living", -10.5, -3, -90), free("coffee", "living", -6, -3, -90),
		free("rug", "living", -5.5, -3, -90),
		thing("kitchen", "kitchen", "N", 4.4), free("table", "kitchen", 1, 2.6, 90), thing("spot", "kitchen", "W", 0.6),
		thing("shower", "bath", "N", 6.2), thing("sink", "bath", "N", -2), thing("toilet", "bath", "E", 2.8), thing("washer", "bath", "W", -4),
		thing("bed", "loft", "N", 14.6), thing("crest", "loft", "N", 7.9), thing("wardrobe", "loft", "N", -10.4), thing("desk", "loft", "N", -16.4, { need = 1 }), thing("plant", "loft", "N", -17, { before = 1 }),
		free("chest", "loft", 7, 4.4, 0), free("ringrune", "loft", -1.6, 1.2, 0, { need = 3 }),
		thing("toolbench", "balcony", "S", 0, { need = 2, low = true }), thing("plant", "balcony", "S", 3, { before = 2 }), free("lounger", "balcony", 2, -3.4, 0), thing("gardenlamp", "balcony", "N", -3),
	},
	family = { { "living", 3, -3, 90 }, { "kitchen", 8, 2, 180 }, { "balcony", 0, 3, -90 } },
	wait = { { "living", 10, 1, -90 } }, trouble = { "living", 5, 0 },
}

-- ── one floor by the river ──────────────────────────────────────────────────
Plans[3] = {
	id = "home_apartment", name = "River Apartment",
	rooms = {
		room("entry", -12, 4, 4, 24), room("kitchen", -32, 4, -12, 24, tiles), room("living", -32, -20, 4, 4), room("corridor", 4, -2, 32, 4),
		room("master", 4, -20, 20, -2), room("family", 20, -20, 32, -2), room("bath", 4, 4, 14, 14, tiles), room("rune", 4, 14, 14, 24),
		room("study", 14, 4, 32, 14), room("work", 14, 14, 32, 24, { floor = CONCRETE, mat = M.Slate }),
		room("balcony", -32, -30, 32, -20, { out = "glass", floor = DECK, mat = M.WoodPlanks }),
	},
	holes = {
		hole("front", "x", 24, -7, -1), hole("open", "x", 4, -11, 3, { h = 9 }), hole("open", "x", 4, -29, -15, { h = 9 }), hole("door", "z", 4, -1.4, 3.4),
		hole("door", "x", -2, 9, 13.5), hole("door", "x", -2, 24, 28.5), hole("door", "x", 4, 7, 11), hole("door", "x", 4, 20, 24.5), hole("door", "x", 14, 19.5, 24),
		hole("door", "z", 4, 16.5, 21), hole("slide", "x", -20, -27, -1, { h = 9 }), hole("window", "x", -20, 8, 16, { inside = 1 }), hole("window", "x", -20, 23, 29.5, { inside = 1 }),
		hole("window", "z", -32, 9, 18, { inside = 1 }), hole("window", "z", 32, 6, 12, { inside = -1 }), hole("window", "z", 32, 17.6, 22, { inside = -1 }),
	},
	views = { N = "high", W = "high", E = "high" }, tall = 58, open = true, seed = 9,
	spawn = { "entry", 0, 4 },
	things = {
		thing("shoes", "entry", "W", 5), thing("daybook", "entry", "W", -3), thing("board", "entry", "E", -4), thing("plant", "entry", "S", 6), thing("crest", "entry", "S", -5.8),
		thing("kitchen", "kitchen", "S", 0), free("dining", "kitchen", 0, -1.6, 0), thing("spot", "kitchen", "E", 2.4), thing("plant", "kitchen", "W", -8.4),
		thing("screen", "living", "W", 0), thing("books", "living", "W", -8.6), thing("spot", "living", "W", 8.6), thing("spot", "living", "E", -8.6), thing("spot", "living", "E", -2.4),
		free("sofa", "living", -5, 0, 90), free("coffee", "living", -10.4, 0, 90), free("rug", "living", -10, 0, 90), free("armchair", "living", -10.4, 7, 0), thing("floorlamp", "living", "S", -1.2),
		thing("bed", "master", "W", -1.6), thing("wardrobe", "master", "E", -4), thing("chest", "master", "E", 2.4),
		thing("kidbed", "family", "N", -3.2, { k = 1 }), thing("kidbed", "family", "N", 3, { k = 2 }), thing("toys", "family", "E", 4),
		thing("bath", "bath", "S", 0), thing("sink", "bath", "W", -2.2), thing("toilet", "bath", "E", -1.1),
		free("ringrune", "rune", 0.3, 0, 0, { need = 3 }), thing("runeshelf", "rune", "E", 0, { need = 3 }), thing("sheets", "rune", "S", 1.4, { before = 3 }), free("sign", "rune", 1.4, -1.6, 90, { before = 3, k = 3 }),
		thing("desk", "study", "E", 0, { need = 1 }), thing("books", "study", "W", 0, { need = 1 }), thing("globe", "study", "S", -5, { need = 1 }),
		thing("sheets", "study", "W", 0, { before = 1 }), free("sign", "study", 4.4, 1, 0, { before = 1, k = 1 }),
		thing("forge", "work", "S", -3.2), thing("gearrack", "work", "S", 5.6), thing("toolbench", "work", "N", 4.8, { need = 2 }),
		thing("picture", "corridor", "S", 10.5, { k = 3 }),
		free("terrace_table", "balcony", -21, 0, 0), free("lounger", "balcony", 8, 0, 0), free("lounger", "balcony", 12, 0, 0), thing("bushes", "balcony", "E", 0), thing("gardenlamp", "balcony", "N", -8), thing("gardenlamp", "balcony", "N", 20),
	},
	family = { { "living", -1, 5, 180 }, { "kitchen", 7.4, -6, 90 }, { "family", 0, 3, 180 } },
	wait = { { "entry", 3.4, 5, 90 } }, trouble = { "living", 7, 3 },
}

-- ── two floors, a garden and a garage ───────────────────────────────────────
Plans[4] = {
	id = "home_townhouse", name = "Hillside Townhouse",
	rooms = {
		room("side", -8, 0, -3, 22), room("hall", -3, 0, 8, 22, { h = 25 }), room("passage", -8, -16, 8, 0), room("living", -30, -2, -8, 22), room("kitchen", -30, -16, -8, -2, tiles),
		room("garage", 8, 2, 30, 22, { floor = CONCRETE, mat = M.Concrete }), room("work", 8, -16, 30, 2, { floor = CONCRETE, mat = M.Slate }),
		room("landing", -8, -16, 8, 0, up()), room("gallery", -8, 0, -3, 22, up()), room("master", -30, -16, -8, 2, up()), room("bath", -30, 2, -8, 12, up(tiles)),
		room("study", -30, 12, -8, 22, up()), room("nook", 8, -16, 14, 0, up()), room("family", 14, -16, 30, 0, up()), room("rune", 8, 0, 30, 22, up()),
		room("garden", -30, -46, 30, -16, { out = "fence", floor = GRASS, mat = M.Grass }),
	},
	holes = {
		hole("front", "x", 22, -3, 3), hole("open", "z", -3, 0, 22), hole("rail", "z", -3, 0, 22, { y = 13 }), hole("open", "x", 0, -8, 8),
		hole("rail", "x", 0, -3, 3.2, { y = 13 }), hole("open", "x", 0, 3.2, 8, { y = 13, h = 12 }), hole("open", "x", 0, -8, -3, { y = 13, h = 12 }),
		hole("open", "z", -8, 8, 13, { h = 9 }), hole("door", "z", -8, -11, -6.5), hole("open", "x", -2, -27, -13, { h = 9 }), hole("door", "z", 8, -10, -5.5), hole("door", "x", 2, 10, 14.5),
		hole("slide", "x", -16, -6, 6, { h = 9 }), hole("gate", "x", 22, 13, 27, { h = 9 }), hole("window", "x", -16, -25, -14, { inside = 1 }), hole("window", "z", -30, 12, 19, { inside = 1 }),
		hole("window", "x", 22, -25, -14, { inside = -1 }), hole("window", "z", 30, -12, -5, { inside = -1 }),
		hole("door", "z", -8, -12, -7.5, { y = 13 }), hole("window", "x", -16, -22, -13, { y = 13, inside = 1 }), hole("door", "z", -8, 4.6, 9.1, { y = 13 }), hole("window", "z", -30, 2.8, 6, { y = 13, sill = 4, h = 4 }),
		hole("door", "z", -8, 15, 19.5, { y = 13 }), hole("window", "x", 22, -24, -14, { y = 13, inside = -1 }), hole("open", "z", 8, -13, -3, { y = 13, h = 9 }), hole("door", "z", 14, -10, -5.5, { y = 13 }),
		hole("window", "z", 30, -12, -4, { y = 13, inside = -1 }), hole("door", "x", 0, 8.8, 13.3, { y = 13 }), hole("window", "x", 22, 14, 24, { y = 13, inside = -1 }), hole("glass", "x", 22, -2, 7, { y = 13, h = 9 }),
	},
	stairs = { { x0 = 3.2, x1 = 7.6, from = 17, to = 0, y0 = 0, y1 = 13, open = { 3 }, runner = C(76, 102, 92) } },
	views = { S = "street", N = "garden", W = "garden", E = "garden" },
	spawn = { "hall", -2.5, 6 },
	things = {
		thing("daybook", "side", "W", -7), thing("shoes", "side", "W", 6.6), thing("crest", "hall", "S", 3.4), free("rug", "hall", -3, 3, 90),
		thing("fireplace", "living", "W", -5), free("sofa", "living", 1.6, -5, 90), free("coffee", "living", -3.6, -5, 90), free("rug", "living", -3.4, -5, 90), free("armchair", "living", -4, 1.6, 0),
		thing("spot", "living", "E", 8), thing("board", "living", "E", -7), thing("plant", "living", "S", -9.2),
		thing("kitchen", "kitchen", "W", 0), free("dining", "kitchen", 3, 0, 0),
		thing("forge", "work", "N", 2), thing("gearrack", "work", "W", -5.9), thing("toolbench", "work", "S", 6.4, { need = 2 }), thing("weights", "work", "E", -4.6),
		free("ride", "garage", 4, 1, 180), thing("watertank", "garage", "W", 5),
		thing("spot", "landing", "N", -4.6), thing("spot", "landing", "N", 4.6), thing("picture", "nook", "N", 0, { k = 2 }),
		thing("bed", "master", "W", 0), thing("wardrobe", "master", "S", -1), thing("chest", "master", "S", 4.2), thing("spot", "master", "E", 5.4), thing("mirror", "master", "S", -6), thing("spot", "master", "N", -7.8),
		thing("bath", "bath", "N", -4), thing("sink", "bath", "N", 4), thing("shower", "bath", "S", -8), thing("toilet", "bath", "S", -2), thing("washer", "bath", "S", 3),
		thing("desk", "study", "W", 0, { need = 1 }), thing("books", "study", "N", -2, { need = 1 }), thing("books", "study", "N", 4, { need = 1 }), thing("globe", "study", "S", 6.5, { need = 1 }),
		thing("sheets", "study", "W", 0, { before = 1 }), free("sign", "study", 4, 0, -90, { before = 1, k = 1 }),
		thing("kidbed", "family", "N", 0.2, { k = 1 }), thing("kidbed", "family", "N", 5.2, { k = 2 }), thing("toys", "family", "S", -3), thing("wardrobe", "family", "S", 4.6),
		free("circle", "rune", 2, 2, 0, { need = 3 }), thing("runeshelf", "rune", "N", 6, { need = 3 }), thing("sheets", "rune", "E", 4, { before = 3 }), free("sign", "rune", -6, -4, 0, { before = 3, k = 3 }),
		free("path", "garden", 0, 8, 0), free("pond", "garden", -17, -3, 0), free("terrace_table", "garden", 14, 8, 0), free("swing", "garden", 18, -4, 0), thing("vegetables", "garden", "E", 9), thing("bushes", "garden", "N", 0), thing("bushes", "garden", "W", 7),
		thing("tree", "garden", "N", -23), thing("tree", "garden", "N", 23), thing("tree", "garden", "N", -9), thing("tree", "garden", "N", 10), free("gardenlamp", "garden", -5, 5, 0), free("gardenlamp", "garden", 5, 5, 0), free("lounger", "garden", -14, 9, 0),
	},
	family = { { "living", 6, 2, 90 }, { "kitchen", 3, 5.6, 180 }, { "garden", 7, 2, 180 }, { "family", 0, 3, 180 } },
	wait = { { "side", 1, 4.4, -90 } }, trouble = { "garden", -4, -4 },
}

-- ── the top of a glass tower ────────────────────────────────────────────────
Plans[5] = {
	id = "home_penthouse", name = "Sky Penthouse",
	rooms = {
		room("lobby", -8, 16, 8, 30), room("grand", -30, -20, 30, 8, { h = 25 }), room("under", -30, 8, 30, 16), room("kitchen", -50, -20, -30, 2, tiles), room("dining", -50, 2, -30, 16),
		room("work", 30, -20, 50, -2, { floor = CONCRETE, mat = M.Slate }), room("bay", 30, -2, 50, 16, { floor = CONCRETE, mat = M.Concrete }), room("study", -30, 16, -8, 30), room("rune", 8, 16, 30, 30),
		room("gallery", -30, 8, 30, 16, up()), room("master", -50, -6, -30, 16, up()), room("bath", -50, -20, -30, -6, up(tiles)), room("family", 30, -20, 50, 16, up()),
		room("terrace", -50, -52, 50, -20, { out = "glass", floor = DECK, mat = M.WoodPlanks }),
	},
	holes = {
		hole("front", "x", 30, -3, 3), hole("open", "x", 16, -6, 6, { h = 10 }), hole("open", "x", 8, -30, 30), hole("rail", "x", 8, -30, 23.4, { y = 13 }), hole("open", "x", 8, 23.4, 30, { y = 13, h = 12 }),
		hole("slide", "x", -20, -28, 28, { h = 22 }), hole("open", "z", -30, -18, -4, { h = 10 }), hole("open", "z", -30, 9, 15, { h = 9 }), hole("open", "x", 2, -47, -33, { h = 10 }),
		hole("door", "z", 30, -17, -12.5), hole("door", "z", 30, 10, 14.5), hole("door", "x", 16, -21, -16.5), hole("door", "x", 16, 17, 21.5),
		hole("glass", "z", -50, -16, -2, { h = 9 }), hole("glass", "z", -50, 5, 13, { h = 9 }), hole("glass", "z", 50, 1, 13, { h = 9 }), hole("glass", "z", 50, -16, -6, { h = 9 }), hole("glass", "z", -30, 19, 27, { h = 9 }), hole("glass", "z", 30, 19, 27, { h = 9 }),
		hole("door", "z", -30, 9.6, 14.1, { y = 13 }), hole("glass", "z", -50, -3, 13, { y = 13, h = 9 }), hole("door", "x", -6, -42, -37.5, { y = 13 }), hole("glass", "x", -20, -46, -34, { y = 13, h = 9 }),
		hole("door", "z", 30, 9.6, 14.1, { y = 13 }), hole("glass", "z", 50, -14, 6, { y = 13, h = 9 }), hole("glass", "x", -20, 34, 46, { y = 13, h = 9 }),
	},
	stairs = { { x0 = 23.8, x1 = 29.4, from = -9, to = 8, y0 = 0, y1 = 13, open = { 23.6 }, runner = C(74, 86, 114) } },
	views = { N = "high", E = "high", W = "high" }, tall = 132, seed = 1,
	spawn = { "lobby", 0, 2 },
	things = {
		thing("board", "lobby", "W", 0), thing("daybook", "lobby", "E", -3), thing("crest", "lobby", "E", 2.4), thing("plant", "lobby", "S", -6), thing("plant", "lobby", "S", 6),
		free("pillar", "grand", -16, -8, 0), free("pillar", "grand", 16, -8, 0), free("pillar", "grand", -16, 8, 0), free("pillar", "grand", 16, 8, 0),
		free("rug", "grand", 0, 0, 0), free("sofa", "grand", 0, 5.4, 0), free("coffee", "grand", 0, 0.6, 0), free("armchair", "grand", -7.4, 0.4, -90), free("armchair", "grand", 7.4, 0.4, 90), free("piano", "grand", -22, 9.6, 0), free("floorlamp", "grand", 6, 5.4, 0),
		thing("spot", "under", "S", -11.6), thing("spot", "under", "S", 11.6), thing("picture", "under", "S", -25, { k = 1 }), thing("plant", "under", "S", 26),
		thing("kitchen", "kitchen", "N", 0), free("island", "kitchen", 0, -1, 0), thing("plant", "kitchen", "S", 8), free("dining", "dining", -1, 0, 0),
		thing("forge", "work", "N", 0), thing("gearrack", "work", "S", -5), thing("toolbench", "work", "S", 3.4, { need = 2 }),
		free("ride", "bay", 0.6, -3.4, -90), thing("weights", "bay", "S", 4),
		thing("desk", "study", "E", 0, { need = 1 }), thing("books", "study", "S", -6, { need = 1 }), thing("books", "study", "S", 0, { need = 1 }), thing("globe", "study", "S", 5, { need = 1 }), thing("sheets", "study", "E", 0, { before = 1 }), free("sign", "study", 0, 0, 0, { before = 1, k = 1 }),
		free("ringrune", "rune", 1, 1.4, 0, { need = 3 }), thing("runeshelf", "rune", "W", 1, { need = 3 }), thing("sheets", "rune", "W", 1, { before = 3 }), free("sign", "rune", 1, 0, 0, { before = 3, k = 3 }),
		thing("spot", "gallery", "S", -14), thing("spot", "gallery", "S", 0), thing("spot", "gallery", "S", 14), thing("books", "gallery", "S", -22), thing("picture", "gallery", "S", 7, { k = 2 }), thing("picture", "gallery", "S", -7, { k = 3 }),
		thing("bed", "master", "S", -3.6), thing("wardrobe", "master", "N", 6.4), thing("wardrobe", "master", "N", -6.4), thing("chest", "master", "S", 4), thing("spot", "master", "E", -2), free("rug", "master", 0, -4, 0),
		thing("bath", "bath", "N", 0), thing("sink", "bath", "E", 0), thing("shower", "bath", "W", -2.6), thing("toilet", "bath", "W", 2), thing("plant", "bath", "E", 5),
		thing("kidbed", "family", "S", 1.6, { k = 1 }), thing("kidbed", "family", "S", 6.8, { k = 2 }), thing("toys", "family", "S", -4.4), thing("bed", "family", "W", -8), thing("wardrobe", "family", "W", 2.6), free("rug", "family", 1, 0, 90),
		free("pool", "terrace", 0, -3, 0), free("lounger", "terrace", -18, -3, 0), free("lounger", "terrace", -22, -3, 0), free("lounger", "terrace", 18, -3, 0), free("lounger", "terrace", 22, -3, 0), free("terrace_table", "terrace", -36, 0, 0), free("terrace_table", "terrace", 36, 0, 0),
		thing("tree", "terrace", "N", -42), thing("tree", "terrace", "N", 42), thing("bushes", "terrace", "N", -28), thing("bushes", "terrace", "N", 28), thing("bushes", "terrace", "W", 6), thing("bushes", "terrace", "E", 6), free("gardenlamp", "terrace", -14, 6, 0), free("gardenlamp", "terrace", 14, 6, 0), free("gardenlamp", "terrace", -14, -12, 0), free("gardenlamp", "terrace", 14, -12, 0),
	},
	family = { { "grand", 10, 4, 60 }, { "kitchen", 6, 2, 90 }, { "terrace", -8, 8, 180 }, { "gallery", 5, 0, 0 } },
	wait = { { "lobby", 4, -3, 90 } }, trouble = { "grand", -10, 5 },
}

-- ── a house with grounds ────────────────────────────────────────────────────
Plans[6] = {
	id = "home_estate", name = "Hunter's Estate",
	rooms = {
		room("hall", -12, -6, 12, 30, { h = 25 }), room("west", -18, -6, -12, 30), room("east", 12, -6, 18, 30), room("back", -18, -22, 18, -6), room("living", -50, 6, -18, 30), room("kitchen", -50, -22, -18, 6, tiles),
		room("trophies", 18, 6, 50, 30), room("work", 18, -22, 32, 6, { floor = CONCRETE, mat = M.Slate }), room("rune", 32, -22, 50, 6), room("training", 50, -22, 80, 30, { h = 16 }), room("garage", -80, 0, -50, 30, { floor = CONCRETE, mat = M.Concrete }),
		room("landing", -18, -22, 18, -6, up()), room("gallery_w", -18, -6, -12, 30, up()), room("gallery_e", 12, -6, 18, 30, up()), room("master", -50, -22, -18, 6, up()), room("bath", -50, 6, -18, 30, up(tiles)), room("family", 18, -22, 50, 6, up()), room("study", 18, 6, 50, 30, up()),
		room("yard", -80, -22, -50, 0, { out = "fence", floor = GRASS, mat = M.Grass }), room("garden", -80, -72, 80, -22, { out = "fence", floor = GRASS, mat = M.Grass }),
	},
	holes = {
		hole("front", "x", 30, -3, 3), hole("open", "z", -12, -6, 30), hole("open", "z", 12, -6, 30), hole("rail", "z", -12, -6, 30, { y = 13 }), hole("rail", "z", 12, -6, 30, { y = 13 }),
		hole("open", "x", -6, -18, 18), hole("rail", "x", -6, -12, -4.4, { y = 13 }), hole("rail", "x", -6, 4.4, 12, { y = 13 }), hole("open", "x", -6, -4.4, 4.4, { y = 13, h = 12 }), hole("open", "x", -6, -18, -12, { y = 13, h = 12 }), hole("open", "x", -6, 12, 18, { y = 13, h = 12 }),
		hole("open", "z", -18, 15, 21, { h = 9 }), hole("open", "z", -18, -16, -10, { h = 9 }), hole("open", "x", 6, -40, -28, { h = 9 }), hole("open", "z", 18, 15, 21, { h = 9 }), hole("door", "z", 18, -16, -11.5), hole("door", "z", 32, -10, -5.5), hole("door", "z", 50, 15.5, 20), hole("door", "z", -50, 21, 25.5),
		hole("slide", "x", -22, -12, 12, { h = 10 }), hole("gate", "x", 30, -77, -67, { h = 9 }), hole("gate", "x", 30, -63, -53, { h = 9 }), hole("window", "x", 30, -42, -31, { inside = -1 }), hole("window", "x", 30, 26, 42, { inside = -1 }), hole("window", "x", -22, -42, -30, { inside = 1 }),
		hole("glass", "z", 80, -4, 20, { h = 12 }), hole("window", "x", -22, 55, 61, { h = 8 }), hole("window", "x", -22, 69, 75, { h = 8 }), hole("open", "x", -22, -79, -51),
		hole("door", "z", -18, -16, -11.5, { y = 13 }), hole("window", "x", -22, -42, -28, { y = 13, inside = 1 }), hole("door", "z", -18, 15, 19.5, { y = 13 }), hole("window", "x", 30, -42, -30, { y = 13, inside = -1 }), hole("door", "z", 18, -16, -11.5, { y = 13 }), hole("window", "x", -22, 26, 40, { y = 13, inside = 1 }),
		hole("door", "z", 18, 15, 19.5, { y = 13 }), hole("window", "x", 30, 27, 41, { y = 13, inside = -1 }), hole("glass", "x", 30, -10, 10, { y = 13, h = 9 }), hole("glass", "x", -22, -10, 10, { y = 13, h = 9 }),
	},
	stairs = { { x0 = -4, x1 = 4, from = 11, to = -6, y0 = 0, y1 = 13, open = { -4.2, 4.2 }, runner = C(122, 48, 54) } },
	views = { S = "street", N = "garden", W = "garden", E = "garden" },
	spawn = { "hall", 0, 13 },
	things = {
		free("rug", "hall", 0, 7, 90), free("pillar", "hall", -12, -8, 0, { h = 12 }), free("pillar", "hall", 12, -8, 0, { h = 12 }), free("pillar", "hall", -12, 10, 0, { h = 12 }), free("pillar", "hall", 12, 10, 0, { h = 12 }),
		thing("board", "west", "W", 13.4), thing("spot", "west", "W", -2), thing("spot", "east", "E", -2), thing("daybook", "east", "E", 12), thing("crest", "hall", "S", 7), thing("shoes", "hall", "S", -7), thing("plant", "back", "N", -15.4), thing("plant", "back", "N", 15.4),
		thing("fireplace", "living", "W", -5), free("sofa", "living", -4.6, -5, 90), free("coffee", "living", -9.8, -5, 90), free("rug", "living", -9.6, -5, 90), free("armchair", "living", -9.8, 1.4, 0), thing("books", "living", "S", -12.8), free("piano", "living", 8, 6, 0), thing("picture", "living", "E", 8, { k = 1 }), thing("floorlamp", "living", "S", 5),
		thing("kitchen", "kitchen", "W", 0), free("island", "kitchen", -7, 0, 90), free("dining", "kitchen", 5, 0, 0), thing("plant", "kitchen", "S", 13),
		thing("spot", "trophies", "N", -10), thing("spot", "trophies", "N", -3), thing("spot", "trophies", "N", 4), thing("spot", "trophies", "E", -7), thing("spot", "trophies", "E", 8), free("statue", "trophies", 0, 2, 90), free("sofa", "trophies", 0, 9, 0),
		thing("forge", "work", "N", 0), thing("gearrack", "work", "W", 6), thing("toolbench", "work", "S", 0, { need = 2 }),
		free("circle", "rune", 0.4, 3, 0, { need = 3 }), thing("runeshelf", "rune", "N", 0, { need = 3 }), thing("sheets", "rune", "E", 3, { before = 3 }), free("sign", "rune", -3, 0, 90, { before = 3, k = 3 }),
		free("mat", "training", 0, 2, 0), thing("dummy", "training", "N", -9), thing("dummy", "training", "N", -3), thing("dummy", "training", "N", 3), thing("dummy", "training", "N", 9), thing("weights", "training", "S", -6), thing("weights", "training", "S", 4),
		free("ride", "garage", 7, 4, 180), thing("toolbench", "garage", "N", -4), thing("watertank", "garage", "W", 0),
		thing("bed", "master", "W", 0), thing("wardrobe", "master", "S", -9), thing("wardrobe", "master", "S", -3), thing("chest", "master", "S", 4), thing("mirror", "master", "S", 9), free("rug", "master", 0, 0, 0), thing("picture", "master", "E", 4, { k = 2 }),
		thing("bath", "bath", "W", -4), thing("shower", "bath", "W", 6), thing("sink", "bath", "N", -5), thing("sink", "bath", "N", 0), thing("toilet", "bath", "N", 6), thing("plant", "bath", "S", 12), thing("washer", "bath", "N", 11),
		thing("bed", "family", "E", 2), thing("kidbed", "family", "W", 3, { k = 1 }), thing("kidbed", "family", "W", 8.8, { k = 2 }), thing("toys", "family", "S", 4), thing("wardrobe", "family", "N", 12),
		thing("desk", "study", "E", 0, { need = 1 }), thing("books", "study", "N", -9, { need = 1 }), thing("books", "study", "N", -3, { need = 1 }), thing("books", "study", "N", 3, { need = 1 }), thing("globe", "study", "S", 12, { need = 1 }), free("armchair", "study", 0, 5, 0, { need = 1 }), thing("sheets", "study", "E", 0, { before = 1 }), free("sign", "study", -9, 0, 90, { before = 1, k = 1 }),
		thing("vegetables", "yard", "W", -4), thing("vegetables", "yard", "W", 6), thing("gardenlamp", "yard", "E", -2), thing("tree", "yard", "E", -7.2),
		free("path", "garden", 0, 18, 0), free("fountain", "garden", 0, 4, 0), free("path", "garden", 0, -9, 0), thing("statue", "garden", "N", 0), free("pond", "garden", -40, 0, 0), free("terrace_table", "garden", 24, 14, 0), free("terrace_table", "garden", 34, 14, 0), free("lounger", "garden", 44, 14, 0), free("lounger", "garden", 48, 14, 0), free("swing", "garden", -24, 12, 0),
		thing("bushes", "garden", "N", -14), thing("bushes", "garden", "N", 14), thing("bushes", "garden", "E", 0), thing("bushes", "garden", "W", 6), thing("tree", "garden", "N", -28), thing("tree", "garden", "N", 28), thing("tree", "garden", "N", -54), thing("tree", "garden", "N", 54), free("tree", "garden", 60, 4, 0), free("tree", "garden", -62, 6, 0),
		free("gardenlamp", "garden", -6, 12, 0), free("gardenlamp", "garden", 6, 12, 0), free("gardenlamp", "garden", -6, -10, 0), free("gardenlamp", "garden", 6, -10, 0),
	},
	family = { { "hall", 7, 4, 40 }, { "living", 2, -3, 90 }, { "garden", 9, 6, 180 }, { "kitchen", 5, 6, 0 }, { "family", 0, 4, 90 } },
	wait = { { "hall", -7, 9, -60 }, { "hall", -8, 4, -80 } }, trouble = { "garden", -12, 8 },
}

return Plans
