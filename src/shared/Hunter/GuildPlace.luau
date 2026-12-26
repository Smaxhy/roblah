--[[
	A GUILD'S OWN PLACES FROM THE INSIDE (BitLeveling, shared). Plain parts, no assets, the same kit as
	everything else a player owns (Hunter/RoomShell the walls, Hunter/HomeThings the furniture).

		hall    every guild has one: a long timber hall under its own roof, one table for everybody, the
		        crest at the far end. With the guild's level: a longer table, a kit room, a kitchen, a
		        room for whoever leads
		lodge   bought: stone, two floors, a fire as high as the house, the still, beds, a garden
		tower   built beside it: glass, a war table with the city on it, stairs up to an open deck

		GuildPlace.LEVELS                        how many deeds each level takes
		GuildPlace.levelOf(deeds) -> level, next?
		GuildPlace.build(parent, at, kind, level, { crest, lodge?, tower?, hunts? }) -> plan
			(hunts: what a guild of the world is known for, Guilds.THEMES ids: up on the hall's walls,
			and its people have somewhere to train and to walk: plan.train = CFrame, plan.lanes)
			plan = { model, at, kind, level, spawn, door = Part, side = { { host = Part, to = kind } },
			         refinery?, core?, board? = Part,           what the prompts hang on
			         tinted = { { part, dark } }, flags = { { part, faces } }, plate = { part, face },
			         deeds? = { part, face },                    what the guild's colours and name go on
			         staff = { { name, cf } } }

	Who may go in, the prompts and what they do: server/HunterLive/Residences. At most 7,000 triangles
	each, nothing in the way of the door, the work or the stairs: tests/property_check.
]]

local Hunter = script.Parent
local RoomShell = require(Hunter:WaitForChild("RoomShell")) :: any
local HomeThings = require(Hunter:WaitForChild("HomeThings")) :: any
local PlaceInside = require(Hunter:WaitForChild("PlaceInside")) :: any
local GuildTrophies = require(Hunter:WaitForChild("GuildTrophies")) :: any

local GuildPlace = {}
GuildPlace.KINDS = { "hall", "lodge", "tower" }
GuildPlace.NAME = { hall = "Guild hall", lodge = "Guild lodge", tower = "Watchtower" }
GuildPlace.LEVELS = { 0, 15, 60, 160 }
-- what a level brings, said once when it comes
GuildPlace.GROWS = {
	[2] = "The hall has a longer table and a kit room now.",
	[3] = "The hall has a kitchen now, and there is brass where there was iron.",
	[4] = "The hall has a room for whoever leads. There is nothing higher.",
}
function GuildPlace.levelOf(deeds: number?): (number, number?)
	local n, level = tonumber(deeds) or 0, 1
	for k, need in GuildPlace.LEVELS do
		if n >= need then
			level = k
		end
	end
	return level, GuildPlace.LEVELS[level + 1]
end

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local A, rad = CFrame.Angles, math.rad
local ROD = Enum.PartType.Cylinder
local UP = A(0, 0, rad(90))
local INK, PEARL, IRON, STEEL, BRASS = C(44, 48, 58), C(236, 232, 222), C(66, 70, 78), C(148, 156, 166), C(206, 170, 98)
local WARM, STONE, LEAF, COPPER = C(255, 220, 168), C(150, 146, 140), C(74, 116, 74), C(186, 112, 76)
local FIRE = C(255, 158, 84)

-- what each is made of
local MADE = {
	hall = {
		look = { wall = C(214, 198, 170), trim = C(88, 60, 43), floor = C(146, 106, 72), mat = M.WoodPlanks, frame = C(88, 60, 43), cloth = C(136, 62, 54), door = C(104, 70, 48), metal = IRON, stair = C(146, 106, 72), ceiling = C(120, 86, 60) },
		P = { wood = C(156, 112, 74), dark = C(84, 58, 42), cloth = C(136, 62, 54), accent = C(216, 172, 96), metal = IRON, top = C(226, 216, 196), wall = C(214, 198, 170), floor = C(146, 106, 72) },
	},
	lodge = {
		look = { wall = C(158, 152, 142), wallMat = M.Slate, trim = C(74, 58, 48), floor = C(112, 82, 60), mat = M.WoodPlanks, frame = C(74, 58, 48), cloth = C(70, 96, 82), door = C(70, 86, 74), metal = IRON, stair = C(120, 88, 64), railing = C(104, 78, 58), ceiling = C(98, 74, 58) },
		P = { wood = C(128, 92, 64), dark = C(66, 52, 44), cloth = C(70, 96, 82), accent = C(206, 154, 92), metal = IRON, top = C(200, 196, 188), wall = C(158, 152, 142), floor = C(112, 82, 60) },
	},
	tower = {
		look = { wall = C(82, 92, 108), wallMat = M.Slate, trim = C(46, 52, 64), floor = C(70, 76, 88), mat = M.Slate, frame = C(46, 52, 64), cloth = C(76, 92, 122), door = C(58, 66, 82), metal = BRASS, stair = C(104, 110, 120), ceiling = C(62, 70, 84), fence = C(96, 106, 120) },
		P = { wood = C(110, 92, 82), dark = C(48, 54, 66), cloth = C(76, 92, 122), accent = BRASS, metal = STEEL, top = C(206, 212, 220), wall = C(82, 92, 108), floor = C(70, 76, 88) },
	},
}

-- ── what all three are drawn with ───────────────────────────────────────────
local function start(parent: Instance?, at: Vector3, kind: string, level: number, o: any): any
	local model = Instance.new("Model")
	model.Name = GuildPlace.NAME[kind]
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local base = CFrame.new(at)
	local s: any = {
		model = model, base = base, b = PlaceInside.pen(model, base), crest = o.crest or BRASS, P = table.clone(MADE[kind].P),
		plan = { rooms = {}, holes = {}, stairs = {}, views = {} },
		out = { model = model, at = at, kind = kind, level = level, side = {}, tinted = {}, flags = {}, staff = {} },
	}
	if level >= 3 then
		s.P.metal = BRASS -- (the iron makes way for brass)
	end
	s.P.crest = nil
	function s.room(id: string, x0: number, z0: number, x1: number, z1: number, h: number, more: any?): any
		local r: any = { id = id, x0 = x0, z0 = z0, x1 = x1, z1 = z1, h = h }
		for k, v in more or {} do
			r[k] = v
		end
		table.insert(s.plan.rooms, r)
		return r
	end
	function s.hole(kind_: string, axis: string, line: number, from: number, to: number, more: any?)
		local q: any = { kind = kind_, axis = axis, line = line, from = from, to = to }
		for k, v in more or {} do
			q[k] = v
		end
		table.insert(s.plan.holes, q)
	end
	function s.shell()
		local got = RoomShell.build(s.b, s.plan, MADE[kind].look)
		RoomShell.view(PlaceInside.pen, model, base, s.plan)
		s.out.door = got.door
	end
	-- a piece of furniture against a wall of a room, or in it
	function s.put(kind_: string, r: any, side: string, along: number, dz: number?, turn: number?, more: any?): any
		local cf = RoomShell.place(r, side, along, dz, turn)
		return HomeThings.put(kind_, PlaceInside.pen(model, base * cf), s.P, more or { k = 1, crest = s.crest })
	end
	-- (a part in the guild's colour: dark says how far towards black)
	function s.tint(part: Part, dark: number?): Part
		table.insert(s.out.tinted, { part = part, dark = dark or 0 })
		part.Color = s.crest:Lerp(INK, dark or 0)
		return part
	end
	function s.flag(name: string, x: number, y: number, z: number, w: number, h: number, faces: { any }, across: boolean?): Part
		local p = s.tint(if across then s.b(name, x, y, z, 0.16, h, w, INK, M.Fabric) else s.b(name, x, y, z, w, h, 0.16, INK, M.Fabric), 0.3)
		table.insert(s.out.flags, { part = p, faces = faces })
		return p
	end
	function s.light(part: Part, range: number, bright: number)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color, l.Shadows = range, bright, C(255, 226, 184), false
		l.Parent = part
	end
	-- a second door in a wall that runs along x: a leaf you press
	function s.leaf(to: string, line: number, from: number, till: number, color: Color3, mat: any?): Part
		s.hole("door", "x", line, from, till)
		local mid = (from + till) / 2
		local p = s.b("SideDoor", mid, 4.1, line, till - from - 0.8, 8, 0.5, color, mat or M.Wood, true)
		for _, y in { 2.2, 6 } do
			s.b("DoorBand", mid, y, line, till - from - 0.7, 0.5, 0.66, s.P.metal, M.Metal)
		end
		local v = if line > 0 then -0.45 else 0.45
		s.b("DoorRing", mid + (till - from) * 0.28, 4, line + v, 0.5, 0.7, 0.3, BRASS, M.Metal)
		table.insert(s.out.side, { host = p, to = to })
		return p
	end
	-- a seat with the guild's cloth on it (looks along -Z, turned by turn)
	function s.chair(x: number, z: number, turn: number, tall: number?)
		local cf = CFrame.new(x, 0, z) * A(0, rad(turn), 0)
		local b = PlaceInside.pen(model, base * cf)
		local h = tall or 3.2
		b("ChairLegs", 0, 0.85, 0, 1.5, 1.7, 1.5, s.P.dark, M.Wood, true)
		s.tint(b("ChairSeat", 0, 1.85, 0, 1.9, 0.35, 1.9, INK, M.Fabric), 0.2)
		b("ChairBack", 0, 1.7 + h / 2, 0.85, 1.9, h, 0.3, s.P.wood, M.Wood)
	end
	return s
end
local function done(s: any, parent: Instance?): any
	s.model.Parent = parent
	return s.out
end
-- a round of candles on chains
local function chandelier(s: any, x: number, y: number, z: number, top: number, r: number, light: boolean)
	local b = s.b
	b("LampChain", x, (y + top) / 2, z, 0.2, top - y, 0.2, IRON, M.Metal)
	b("LampBar", x, y, z, r * 2, 0.35, 0.5, s.P.dark, M.Wood)
	b("LampBar", x, y, z, 0.5, 0.35, r * 2, s.P.dark, M.Wood)
	for _, q in { { r - 0.3, 0 }, { 0.3 - r, 0 }, { 0, r - 0.3 }, { 0, 0.3 - r } } do
		b("HouseCandle", x + q[1], y + 0.7, z + q[2], 0.5, 1, 0.5, WARM, M.Neon)
	end
	local cup = b("LampCup", x, y - 0.35, z, 0.9, 0.4, 0.9, s.P.metal, M.Metal)
	if light then
		s.light(cup, 32, 0.95)
	end
end
-- an iron bowl with a low fire
local function brazier(s: any, x: number, y: number, z: number, light: boolean)
	local b = s.b
	b("BowlFoot", x, y + 1.2, z, 0.9, 2.4, 0.9, IRON, M.Metal, true)
	b("Bowl", x, y + 2.8, z, 2.4, 0.9, 2.4, IRON, M.Metal, true)
	b("BowlCoals", x, y + 3.3, z, 1.9, 0.3, 1.9, C(98, 52, 40), M.Slate)
	local f = b("BowlFire", x, y + 4.2, z, 1.3, 1.8, 1.3, FIRE, M.Neon, false, A(0, rad(45), 0)) -- (a flame: client/WorldGlow)
	if light then
		s.light(f, 22, 0.9)
	end
end

-- ── THE HALL ────────────────────────────────────────────────────────────────
local BUILD: { [string]: any } = {}
function BUILD.hall(parent, at, level, o)
	local s = start(parent, at, "hall", level, o)
	local b, P = s.b, s.P
	local hw, hd = 17, 18 + level * 2
	local eave, H = 12, 18 + level
	local bay = (hd * 2 - 4) / 5
	local function frame(k: number): number
		return -hd + 2 + bay * k
	end
	local main = s.room("main", -hw, -hd, hw, hd, H)
	local kit, mess, seat = nil, nil, nil
	s.hole("front", "x", hd, -3, 3)
	s.hole("window", "x", hd, -14.4, -7.6, { inside = -1 })
	s.plan.views.S = "street"
	if o.lodge then
		s.leaf("lodge", hd, 9, 13.4, C(84, 104, 88))
	else
		s.hole("window", "x", hd, 7.6, 14.4, { inside = -1 })
	end
	local w0, w1 = frame(1) + 0.9, frame(2) - 0.9
	if level >= 2 then
		kit = s.room("kit", hw, -hd + 2, hw + 15, -hd + 22, 11)
		s.hole("open", "z", hw, w0, w1, { h = 9 })
		s.hole("window", "z", kit.x1, -hd + 8, -hd + 16)
	else
		s.hole("window", "z", hw, w0, w1, { inside = -1 })
		s.hole("window", "z", hw, frame(3) + 0.9, frame(4) - 0.9, { inside = -1 })
	end
	if level >= 3 then
		mess = s.room("mess", -hw - 17, -hd + 2, -hw, -hd + 22, 11)
		s.hole("open", "z", -hw, w0, w1, { h = 9 })
		s.hole("window", "z", mess.x0, -hd + 8, -hd + 16)
	else
		s.hole("window", "z", -hw, w0, w1, { inside = 1 })
		s.hole("window", "z", -hw, frame(3) + 0.9, frame(4) - 0.9, { inside = 1 })
	end
	s.plan.views.W, s.plan.views.E = "garden", "garden"
	if level >= 4 then
		seat = s.room("seat", -12, -hd - 15, 12, -hd, 15)
		s.hole("open", "x", -hd, -8, 8, { h = 11 })
	end
	s.shell()

	-- the roof: two slopes, and the timber that holds them
	local rise = H - 0.5 - eave
	local a, len = math.atan2(rise, hw), math.sqrt(hw * hw + rise * rise)
	for _, k in { -1, 1 } do
		b("RoofSlope", k * hw / 2, eave + rise / 2 + 0.3, 0, len + 0.6, 0.5, hd * 2, C(128, 92, 62), M.WoodPlanks, false, A(0, 0, -k * a))
	end
	b("RidgeBeam", 0, H - 1.1, 0, 1, 1, hd * 2, P.dark, M.Wood)
	for k = 0, 5 do
		local z = frame(k)
		b("TieBeam", 0, eave, z, hw * 2, 0.9, 0.9, P.dark, M.Wood)
		b("KingPost", 0, (eave + H) / 2 - 0.5, z, 0.8, H - eave - 1, 0.8, P.dark, M.Wood)
		for _, q in { -1, 1 } do
			b("Post", q * (hw - 0.7), eave / 2, z, 0.9, eave, 0.9, P.dark, M.Wood)
			b("Rafter", q * hw / 2, eave + rise / 2 - 0.2, z, len, 0.7, 0.7, P.dark, M.Wood, false, A(0, 0, -q * a))
			b("Brace", q * (hw - 2), eave - 1.6, z, 0.5, 3.8, 0.5, P.wood, M.Wood, false, A(0, 0, rad(-q * 45)))
		end
	end

	-- one table for everybody: longer with every level
	local t0, t1 = -hd + 12, hd - 10
	local long = t1 - t0
	b("CouncilTable", 0, 2.9, (t0 + t1) / 2, 5.4, 0.5, long, P.wood, M.WoodPlanks, true)
	s.tint(b("TableRunner", 0, 3.18, (t0 + t1) / 2, 2, 0.08, long + 0.1, INK, M.Fabric), 0.25)
	for k = 0, 2 do
		b("Trestle", 0, 1.35, t0 + 1.6 + (long - 3.2) * k / 2, 4, 2.7, 0.9, P.dark, M.Wood, true)
		b("HouseCandle", 0, 3.65, t0 + 2.4 + (long - 4.8) * k / 2, 0.45, 0.85, 0.45, WARM, M.Neon)
		b("CandleDish", 0, 3.27, t0 + 2.4 + (long - 4.8) * k / 2, 1.1, 0.12, 1.1, P.metal, M.Metal)
	end
	local seats = math.floor(long / 4.6)
	for k = 1, seats do
		local z = t0 + long * (k - 0.5) / seats
		for _, q in { -1, 1 } do
			s.chair(q * 4.3, z, q * 90)
			-- (round, so only two of them: at the end where the master sits)
			if (k + q) % 3 == 0 and k <= 3 then
				b("Mug", q * 1.8, 3.5, z, 0.7, 0.5, 0.5, STEEL, M.Metal, false, UP, ROD)
			elseif (k + q) % 3 == 1 then
				b("Orders", q * 1.8, 3.2, z, 1.2, 0.08, 1.6, PEARL)
			end
		end
	end

	-- the far end: a step up, the crest, a fire bowl on each side, the seat of whoever leads
	local zn = if seat then seat.z0 else -hd
	local deep = if seat then 9 else 6
	b("Dais", 0, 0.4, zn + deep / 2 + 0.4, if seat then 22 else 21, 0.8, deep, P.dark, M.WoodPlanks, true)
	s.tint(b("DaisCloth", 0, 0.83, zn + deep / 2 + 0.4, 7, 0.08, deep, INK, M.Fabric), 0.35)
	b("CrestFrame", 0, 8.1, zn + 0.6, 10.6, 6.4, 0.5, P.dark, M.Wood)
	s.out.plate = { part = b("Crest", 0, 8.1, zn + 0.92, 9.8, 5.6, 0.2, C(38, 44, 56)), face = Enum.NormalId.Back }
	for _, q in { -1, 1 } do
		brazier(s, q * 8.4, 0.8, zn + 2.8, true)
	end
	do
		local c = PlaceInside.pen(s.model, s.base * CFrame.new(0, 0.8, zn + 2.6) * A(0, rad(180), 0))
		c("LeaderSeat", 0, 0.9, 0, 3, 1.8, 2.4, P.dark, M.Wood, true)
		s.tint(c("LeaderCushion", 0, 1.95, -0.1, 2.6, 0.4, 2.2, INK, M.Fabric), 0.1)
		c("LeaderBack", 0, 2.9, 1.1, 3, 4, 0.4, P.wood, M.Wood)
		for _, q in { -1, 1 } do
			c("LeaderArm", q * 1.6, 2, -0.2, 0.4, 2.2, 2.2, P.wood, M.Wood)
			c("LeaderKnob", q * 1.3, 5.2, 1.1, 0.6, 0.8, 0.6, P.metal, M.Metal)
		end
	end

	-- the long walls: the fire, the books, the deeds by the door, colours between the beams
	s.put("fireplace", main, "E", (frame(2) + frame(3)) / 2)
	s.put("bigshelf", main, "W", (frame(2) + frame(3)) / 2)
	s.put("gearrack", main, "E", (frame(4) + frame(5)) / 2)
	local dz = (frame(4) + frame(5)) / 2
	b("DeedFrame", -hw + 0.55, 6.2, dz, 0.4, 5.8, 6.4, P.dark, M.Wood)
	s.out.deeds = { part = b("DeedBoard", -hw + 0.8, 6.2, dz, 0.2, 5.2, 5.8, C(40, 58, 52)), face = Enum.NormalId.Right }
	b("DeedShelf", -hw + 1.1, 3.1, dz, 0.9, 0.3, 6.4, P.wood, M.Wood)
	if level >= 2 then
		s.put("vase", main, "E", (frame(3) + frame(4)) / 2)
	end
	if level >= 3 then
		s.put("art", main, "W", (frame(3) + frame(4)) / 2)
	end
	for k = 2, math.min(4, 2 + level // 2) do -- (from the third beam on: the end wall stays in sight from the door)
		for _, q in { -1, 1 } do
			b("BannerRod", q * 11.2, eave - 0.6, frame(k), 4.2, 0.25, 0.25, P.metal, M.Metal)
			s.flag("Banner", q * 11.2, eave - 3.3, frame(k), 3.4, 5.2, { Enum.NormalId.Back })
		end
	end
	chandelier(s, 0, 9.6, frame(1) + bay / 2, H - 1.4, 2.6, true)
	chandelier(s, 0, 9.6, frame(3) + bay / 2, H - 1.4, 2.6, true)
	b("DoorMat", 0, 0.06, hd - 3.4, 7, 0.12, 4, P.dark, M.Fabric)

	if kit then
		-- (what goes to the Gate and comes back from it)
		s.put("gearrack", kit, "N", -3.6)
		s.put("chest", kit, "N", 3.4)
		s.put("dummy", kit, "S", -3)
		s.put("weights", kit, "S", 4)
		s.put("rug", kit, "C", 0, -1, 90)
		s.put("mirror", kit, "E", 8)
		local lamp = b("RoomLamp", (kit.x0 + kit.x1) / 2, 10.7, -hd + 12, 2.6, 0.4, 2.6, C(250, 240, 222), M.Neon)
		s.light(lamp, 24, 0.7)
	end
	if mess then
		s.put("kitchen", mess, "N", 0)
		s.put("table", mess, "C", -2.6, 3.4)
		for k = 0, 1 do
			b("Barrel", -hw - 14.4 + (k % 2) * 2.8, 1.5 + (k // 2) * 2.8, -hd + 19.8, 2.6, 2.6, 2.6, P.wood, M.Wood, true, A(0, rad(90), 0), ROD)
			b("BarrelHoop", -hw - 14.4 + (k % 2) * 2.8, 1.5 + (k // 2) * 2.8, -hd + 18.9, 2.7, 2.7, 0.3, IRON, M.Metal, false, A(0, rad(90), 0) * A(0, rad(90), 0))
		end
		local lamp = b("RoomLamp", (mess.x0 + mess.x1) / 2, 10.7, -hd + 12, 2.6, 0.4, 2.6, C(250, 240, 222), M.Neon)
		s.light(lamp, 24, 0.7)
	end
	if o.hunts then
		-- (what they hunt, on the end wall either side of the crest: the first thing you see from the door;
		-- and room for the people of the house)
		for i, q in { 1, -1 } do
			if o.hunts[i] then
				GuildTrophies.hang(PlaceInside.pen(s.model, s.base * RoomShell.place(main, "N", q * 12.8)), o.hunts[i], P.dark, P.metal)
			end
		end
		local room, along = kit or main, if kit then -3 else 11
		if not kit then
			s.put("dummy", main, "S", along)
		end
		s.out.train = s.base * RoomShell.place(room, "S", along) * CFrame.new(0, 0, -4.4) * A(0, rad(180), 0)
		s.out.lanes = {}
		for _, q in { -1, 1 } do
			table.insert(s.out.lanes, { s.base * CFrame.new(q * 11.6, 0, -hd + 9), s.base * CFrame.new(q * 11.6, 0, (frame(3) + frame(4)) / 2), s.base * CFrame.new(q * 11.6, 0, hd - 8) })
		end
		s.out.post = s.base * CFrame.new(6.6, 0, hd - 6.5) * A(0, rad(100), 0)
	end
	if seat then
		for _, q in { -1, 1 } do
			s.put("bigshelf", seat, if q < 0 then "W" else "E", 4)
			b("SeatPillar", q * 8.8, 5.5, -hd - 0.2, 1.6, 11, 1.6, P.dark, M.Wood, true)
		end
	end
	s.out.spawn = CFrame.new(at + V(0, 3.3, hd - 5))
	s.out.staff = { { name = "Orla Venn, hallkeeper", cf = CFrame.new(at + V(-hw + 4, 0, frame(5) - 1.4)) * A(0, rad(-90), 0) } }
	return done(s, parent)
end

-- ── THE LODGE ───────────────────────────────────────────────────────────────
function BUILD.lodge(parent, at, level, o)
	local s = start(parent, at, "lodge", level, o)
	local b, P = s.b, s.P
	local hw, zs, zg, zn = 19, 17, -9, -21
	local big = s.room("big", -hw, zg, hw, zs, 21)
	local under = s.room("under", -hw, zn, hw, zg, 9.6, { floor = C(128, 124, 118), mat = M.Slate })
	local loft = s.room("loft", -hw, zn, hw, zg, 10.4, { y = 10.6 })
	local yard = s.room("yard", hw, zg, hw + 19, zs, 12, { out = "hedge", floor = C(104, 138, 86), mat = M.Grass })
	s.hole("front", "x", zs, -3, 3)
	s.leaf("hall", zs, -11.6, -7.4, C(120, 82, 56))
	s.hole("window", "x", zs, 7.4, 15, { inside = -1 })
	for _, q in { -1, 1 } do
		s.hole("window", "x", zs, q * 10 - 4, q * 10 + 4, { y = 10.6, sill = 1.6, h = 5.4 })
		s.hole("window", "x", zn, q * 9 - 4, q * 9 + 4, { y = 10.6, sill = 2.8, h = 4.4 })
	end
	s.hole("slide", "z", hw, -5, 13, { h = 9 })
	s.hole("window", "z", hw, -4, 4, { y = 10.6, sill = 1.6, h = 5.4 })
	s.hole("window", "z", hw, 6, 14, { y = 10.6, sill = 1.6, h = 5.4 })
	s.hole("open", "x", zg, -hw, hw, { h = 9.6 })
	s.hole("open", "x", zg, -hw, -hw + 5, { y = 10.6, h = 10.4 })
	s.hole("rail", "x", zg, -hw + 5, hw, { y = 10.6, h = 10.4 })
	if o.tower then
		s.leaf("tower", zn, 12.6, 16.8, C(66, 74, 90), M.Metal)
	end
	table.insert(s.plan.stairs, { x0 = -hw + 0.4, x1 = -hw + 4.8, from = 7, to = zg, y0 = 0, y1 = 10.6, open = { -hw + 4.8 }, runner = s.crest:Lerp(INK, 0.4) })
	s.plan.views.S, s.plan.views.N, s.plan.views.E = "street", "garden", "garden"
	s.shell()
	for _, d in s.model:GetChildren() do
		if d.Name == "StairRunner" then
			s.tint(d, 0.4)
		end
	end

	-- posts under the gallery, beams over the room
	for _, x in { -7, 7 } do
		b("Post", x, 4.8, zg, 1.2, 9.6, 1.2, P.dark, M.Wood, true)
		b("PostFoot", x, 0.5, zg, 1.8, 1, 1.8, STONE, M.Slate)
	end
	for k = 0, 2 do
		b("Beam", 0, 20.3, zg + 5 + k * 8, hw * 2, 1.2, 1.2, P.dark, M.Wood)
		b("Beam", 0, 9.1, zn + 2.5 + k * 4, hw * 2, 0.7, 0.8, P.dark, M.Wood)
	end
	-- a chimney through both floors, and what was brought home from a Gate over it
	b("Chimney", -hw + 1.7, 10.5, 12, 2.6, 21, 9, STONE, M.Cobblestone, true)
	b("HearthFront", -hw + 3.2, 5.2, 12, 1, 1.4, 8, C(120, 114, 106), M.Slate)
	for _, q in { -1, 1 } do
		b("HearthSide", -hw + 3.4, 2.4, 12 + q * 3.4, 1.4, 4.8, 1.4, C(120, 114, 106), M.Slate, true)
	end
	b("HearthDark", -hw + 3.05, 2.4, 12, 0.2, 4.4, 5.4, INK)
	b("HearthSlab", -hw + 4.4, 0.2, 12, 3, 0.4, 8.6, C(120, 114, 106), M.Slate)
	for k = -1, 1 do
		b("Log", -hw + 3.7, 0.8 + (k + 1) % 2 * 0.5, 12 + k * 0.9, 0.7, 0.7, 2.6, P.dark, M.Wood, false, A(0, rad(k * 22), 0))
	end
	s.light(b("HearthFire", -hw + 3.6, 1.8, 12, 1.4, 2.2, 1.4, FIRE, M.Neon), 26, 1.1)
	b("Mantel", -hw + 3.5, 6.2, 12, 1.8, 0.5, 9.4, P.dark, M.Wood)
	b("CrestFrame", -hw + 3.15, 11, 12, 0.4, 6.2, 7.8, P.dark, M.Wood)
	s.out.plate = { part = b("Crest", -hw + 3.42, 11, 12, 0.2, 5.4, 7, C(38, 44, 56)), face = Enum.NormalId.Right }
	for _, q in { -1, 1 } do
		b("Horn", -hw + 3.6, 16.2, 12 + q * 1.9, 0.6, 0.7, 3.2, PEARL, M.Slate, false, A(rad(-q * 34), 0, 0))
		b("HornTip", -hw + 3.6, 18, 12 + q * 3.5, 0.45, 2, 0.45, PEARL, M.Slate, false, A(rad(-q * 12), 0, 0))
	end
	b("Skull", -hw + 3.7, 15.4, 12, 1.2, 1.8, 1.7, PEARL, M.Slate)

	-- round the fire
	s.put("rug", big, "C", -8, 7.4, 90)
	s.put("sofa", big, "C", -4.4, 8, 90)
	s.put("armchair", big, "C", -9.6, 0.6, 180)
	s.put("coffee", big, "C", -9.4, 8, 90)
	-- the long side: a table to eat at, and in time a piano
	if level >= 2 then
		s.put("dining", big, "C", 8.6, 5.2)
	else
		s.put("table", big, "C", 9, 4.6)
	end
	if level >= 4 then
		s.put("piano", big, "S", 8.2)
	else
		s.put("plant", big, "S", 16.6)
	end
	for k = 1, if level >= 3 then 2 else 1 do
		for _, q in { -1, 1 } do
			local z = zg + 5 + (k - 1) * 8
			b("BannerRod", q * 9.4 + 1, 19.5, z, 4.6, 0.3, 0.3, P.metal, M.Metal)
			s.flag("Banner", q * 9.4 + 1, 16.2, z, 3.8, 6.2, { Enum.NormalId.Back })
		end
	end
	chandelier(s, 1, 14, 4, 19.8, 3, true)

	-- THE STILL: copper along the back wall, the bench in front, the crystal under its bell
	local vats = math.min(level + 1, 3)
	for k = 1, vats do
		local x = -16.4 + (k - 1) * 4
		b("Vat", x, 2.8, zn + 2.4, 5, 3, 3, COPPER, M.Metal, true, UP, ROD)
		b("VatFoot", x, 0.3, zn + 2.4, 3, 0.6, 3, IRON, M.Metal)
		b("VatBand", x, 5.3, zn + 2.4, 2.2, 0.3, 2.2, BRASS, M.Metal)
		b("VatNeck", x, 6, zn + 2.4, 1.1, 1.6, 1.1, COPPER, M.Metal)
		b("VatGlass", x, 2.6, zn + 3.86, 0.8, 1.6, 0.14, C(126, 196, 188), M.Glass)
	end
	b("StillPipe", -16.4 + (vats - 1) * 2, 7, zn + 2.4, (vats - 1) * 4 + 1, 0.5, 0.5, BRASS, M.Metal)
	b("StillDrop", -16.4 + (vats - 1) * 4 + 0.4, 5.6, zn + 4.6, 0.4, 3.2, 0.4, BRASS, M.Metal)
	b("StillDrop", -16.4 + (vats - 1) * 4 + 0.4, 7, zn + 3.5, 0.4, 0.4, 2.4, BRASS, M.Metal)
	local bench = b("Refinery", -9, 1.6, -13.4, 7, 3.2, 2.6, P.dark, M.Wood, true)
	b("BenchTop", -9, 3.35, -13.4, 7.4, 0.3, 3, P.top, M.Marble)
	s.tint(b("BenchCloth", -9, 1.9, -12.06, 4, 2.4, 0.08, INK, M.Fabric), 0.3)
	b("CoreStand", -9, 3.7, -13.4, 1.8, 0.4, 1.8, BRASS, M.Metal)
	s.out.core = s.tint(b("Core", -9, 4.9, -13.4, 0.8, 1.2, 0.8, INK, M.Neon, false, A(rad(12), rad(35), rad(23))))
	b("CoreBell", -9, 4.9, -13.4, 1.7, 2.2, 1.7, C(190, 214, 222), M.Glass).Transparency = 0.7
	for k = 0, 2 do
		b("Potion", -11.6 + k * 0.8, 4, -13.6 + (k % 2) * 0.6, 0.45, 1, 0.45, ({ C(196, 84, 76), C(92, 156, 190), C(120, 172, 104) })[k + 1], M.Glass)
	end
	b("Mortar", -6.6, 3.8, -13.4, 0.9, 0.7, 0.9, STONE, M.Slate)
	s.out.refinery = bench
	-- the other half under the gallery: books, and the way to the tower
	s.put("books", under, "N", 2.4)
	s.put("chest", under, "E", 2.6)
	if level >= 3 then
		s.put("bigshelf", under, "N", 8)
	end
	for _, x in { -9, 6 } do
		local lamp = b("RoomLamp", x, 8.5, -15.4, 2.4, 0.35, 2.4, C(250, 238, 216), M.Neon)
		s.light(lamp, 20, 0.75)
	end

	-- upstairs: somewhere to sleep, one more bed with a level
	for k = 1, math.min(3, level) do
		s.put("bed", loft, "N", ({ 13.8, 3.8, -6.2 })[k])
	end
	s.put("wardrobe", loft, "E", 3)
	if level == 1 then
		s.put("table", loft, "C", 2, 0)
	end
	s.put("floorlamp", loft, "N", -17)
	if level >= 2 then
		s.put("rug", loft, "C", 6, 2.4)
	end

	-- the garden behind the glass
	s.put("terrace_table", yard, "C", 1.6, 6.6)
	s.put("tree", yard, "E", -8.6)
	s.put("bushes", yard, "S", 1)
	s.put("gardenlamp", yard, "S", -7.4)
	s.put("gardenlamp", yard, "N", -7.4)
	if level >= 3 then
		s.put("pond", yard, "N", 1.6)
	elseif level >= 2 then
		s.put("lounger", yard, "N", 0)
		s.put("lounger", yard, "N", -3.8)
	end
	if level >= 4 then
		s.put("statue", yard, "S", 7)
	end
	s.out.spawn = CFrame.new(at + V(0, 3.3, zs - 4.4))
	s.out.staff = { { name = "Ines Roh, stillkeeper", cf = CFrame.new(at + V(-3.4, 0, -14)) * A(0, rad(180), 0) } }
	return done(s, parent)
end

-- ── THE WATCHTOWER ──────────────────────────────────────────────────────────
function BUILD.tower(parent, at, level, o)
	local s = start(parent, at, "tower", level, o)
	local b, P = s.b, s.P
	local r = ({ 12, 12, 13, 14 })[level]
	local war = s.room("war", -r, -r, r, r, 11.6)
	s.room("well", -r - 5, -r + 5, -r, r, 22)
	s.room("landing", -r - 5, -r, -r, -r + 5, 9.5, { y = 12.5 })
	-- (a step in from the walls below: the parapet stands on the roof)
	s.room("deck", -r, -r + 0.6, r - 0.6, r - 0.6, 9.5, { y = 12.5, out = "parapet", floor = C(112, 116, 122), mat = M.Slate })
	s.hole("front", "x", r, 1.6, 6.8)
	s.leaf("lodge", r, -6.8, -2.4, C(84, 104, 88))
	for _, q in { -1, 1 } do
		s.hole("window", "x", r, q * (r - 2.6) - 1.7, q * (r - 2.6) + 1.7, { h = 6.4, sill = 2.4 })
	end
	s.hole("glass", "x", -r, -r + 1.4, r - 1.4, { h = 9.4 })
	s.hole("glass", "z", r, -r + 1.4, r - 1.4, { h = 9.4 })
	s.hole("door", "z", -r, r - 5, r - 0.8)
	s.hole("door", "z", -r, -r + 1.2, -r + 4.8, { y = 12.5 })
	s.hole("open", "x", -r + 5, -r - 5, -r, { y = 12.5, h = 9.5 })
	table.insert(s.plan.stairs, { x0 = -r - 4.6, x1 = -r - 0.4, from = r - 5.4, to = -r + 5, y0 = 0, y1 = 12.5 })
	s.plan.views.S, s.plan.views.N, s.plan.views.E = "high", "high", "high"
	s.shell()

	-- iron ribs in the corners and under the deck
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b("Rib", x * (r - 0.9), 5.8, z * (r - 0.9), 1.2, 11.6, 1.2, P.dark, M.Metal, true)
		end
	end
	for k = -1, 1 do
		b("RibBeam", 0, 11.2, k * r * 0.6, r * 2 - 0.8, 0.8, 0.8, P.dark, M.Metal)
	end
	for _, k in { 0.32, 0.72 } do
		b("StairLamp", -r - 4.4, 5 + k * 9, r - 5.4 + (10 - 2 * r) * k, 0.4, 1.1, 0.8, WARM, M.Neon)
	end

	-- THE WAR TABLE: the city as it lies, a light for each Gate, a piece for each crew
	b("TableFoot", 0, 1.3, 0, 7, 2.6, 5.4, P.dark, M.Slate, true)
	b("TableEdge", 0, 2.9, 0, 10, 0.6, 8, P.wood, M.Wood, true)
	local board = b("War board", 0, 3.3, 0, 9.2, 0.3, 7.2, C(124, 132, 112), M.Slate, true)
	b("MapRiver", 0.4, 3.47, 0.3, 9.2, 0.06, 1.1, C(92, 146, 172), M.Glass)
	b("MapRoad", -1.2, 3.48, 0, 0.4, 0.06, 7.2, C(214, 206, 184))
	for k = 0, 9 do
		local x, z = -3.9 + (k % 5) * 1.95, if k < 5 then -2.2 else 2.3
		local h = 0.5 + (k * 7 % 4) * 0.3
		b("MapBlock", x, 3.45 + h / 2, z + (k % 2) * 0.5, 1.1, h, 1.1, ({ C(196, 156, 124), C(168, 178, 172), C(206, 192, 164) })[k % 3 + 1])
	end
	for k, q in { { -2.8, 0.9 }, { 2.4, -0.8 }, { 3.6, 1.1 } } do
		b("MapGate", q[1], 3.9, q[2], 0.35, 0.8, 0.35, if k == 1 then C(214, 84, 72) else C(98, 160, 226), M.Neon)
	end
	for k = 1, 2 + level do
		local x, z = -4 + (k * 3 % 7) * 1.25, -0.4 + (k * 5 % 3) * 0.7
		s.tint(b("MapCrew", x, 3.8, z, 0.5, 0.7, 0.5, INK, nil), 0)
		b("MapCrewHead", x, 4.3, z, 0.36, 0.34, 0.36, P.metal, M.Metal)
	end
	s.out.board = board
	s.light(b("TableLamp", 0, 9.6, 0, 3.4, 0.4, 2.4, C(250, 238, 214), M.Neon), 26, 0.9)
	for _, x in { -1.4, 1.4 } do
		b("LampCord", x, 10.5, 0, 0.15, 1.6, 0.15, IRON, M.Metal)
	end

	-- the wall that has no window: whose tower it is
	b("CrestFrame", -r + 0.6, 6.6, -1.4, 0.4, 6.4, 8.8, P.dark, M.Metal)
	s.out.plate = { part = b("Crest", -r + 0.88, 6.6, -1.4, 0.2, 5.6, 8, C(38, 44, 56)), face = Enum.NormalId.Right }
	b("CrestShelf", -r + 1.1, 2.9, -1.4, 1.3, 0.3, 8.8, P.wood, M.Wood)
	for k = 0, 2 do
		b("MapRoll", -r + 1.1, 3.25, -4 + k * 2.2, 0.5, 0.5, 1.8, ({ PEARL, C(214, 190, 150), C(196, 206, 214) })[k + 1], M.Fabric)
	end
	s.put("desk", war, "E", -r + 6)
	if level >= 2 then
		s.put("globe", war, "N", r - 3)
	end
	if level >= 3 then
		s.put("bigshelf", war, "S", r - 3.2)
	end
	s.put("floorlamp", war, "N", -r + 2.6)

	-- THE DECK: colours in the wind, a long glass, and the fire that calls the guild home
	local y = 12.5
	for k = 1, if level >= 2 then 4 else 2 do
		local x, z = ({ 1, -1, 1, -1 })[k] * (r - 1.6), if k <= 2 then -r + 1.6 else r - 1.6
		if k == 2 then
			x = -r + 7.4 -- (clear of the door to the stairs)
		end
		b("FlagPole", x, y + 6, z, 0.5, 12, 0.5, P.dark, M.Metal, true)
		b("FlagTop", x, y + 12.2, z, 0.8, 0.6, 0.8, BRASS, M.Metal)
		s.flag("Standard", x + (if x > 0 then -2.2 else 2.2), y + 9.4, z, 3.8, 4.4, { Enum.NormalId.Back, Enum.NormalId.Front })
	end
	brazier(s, 0, y, -r + 5.4, true)
	b("BeaconRing", 0, y + 0.15, -r + 5.4, 6, 0.3, 6, STONE, M.Slate)
	if level >= 4 then
		-- (the light that is seen from the sea)
		for _, q in { -1, 1 } do
			b("BeaconArm", q * 2.4, y + 4.6, -r + 5.4, 0.6, 9.2, 0.6, P.dark, M.Metal, true)
		end
		b("BeaconArm", 0, y + 9.4, -r + 5.4, 5.4, 0.6, 0.8, P.dark, M.Metal)
		b("BeaconChain", 0, y + 8.8, -r + 5.4, 0.2, 0.9, 0.2, IRON, M.Metal)
		s.tint(b("Beacon", 0, y + 7.2, -r + 5.4, 1.4, 2.6, 1.4, INK, M.Neon, false, A(0, rad(45), 0)), 0)
	end
	-- the long glass, looking east
	b("GlassFoot", r - 3.4, y + 1.7, 0, 0.5, 3.4, 0.5, P.dark, M.Metal, true)
	b("GlassBase", r - 3.4, y + 0.15, 0, 2.2, 0.3, 2.2, P.dark, M.Metal)
	b("GlassTube", r - 3.2, y + 4, 0, 4.4, 0.8, 0.8, BRASS, M.Metal, false, A(0, 0, rad(12)), ROD)
	b("GlassEye", r - 5.5, y + 3.5, 0, 0.8, 0.5, 0.5, IRON, M.Metal, false, A(0, 0, rad(12)), ROD)
	for _, q in { -1, 1 } do
		b("DeckBench", q * 4.6, y + 1, r - 3.4, 6, 0.4, 1.8, P.wood, M.Wood, true)
		b("DeckBenchFoot", q * 4.6, y + 0.4, r - 3.4, 5, 0.8, 1.2, P.dark, M.Metal)
	end
	if level >= 3 then
		-- a roof over the benches
		for _, q in { -1, 1 } do
			b("ShelterPost", q * 8, y + 4, r - 5.6, 0.5, 8, 0.5, P.dark, M.Metal, true)
			b("ShelterPost", q * 8, y + 4, r - 1.4, 0.5, 8, 0.5, P.dark, M.Metal, true)
		end
		s.tint(b("Shelter", 0, y + 8.2, r - 3.6, 17, 0.4, 6, INK, M.Fabric), 0.35)
	end
	s.out.spawn = CFrame.new(at + V(4.2, 3.3, r - 3.4))
	s.out.staff = { { name = "Davi Han, lookout", cf = CFrame.new(at + V(r - 6.8, y, 1.6)) * A(0, rad(-90), 0) } }
	return done(s, parent)
end

function GuildPlace.build(parent: Instance?, at: Vector3, kind: string, level: number?, opts: any?): any
	local lv = math.clamp(math.floor(level or 1), 1, #GuildPlace.LEVELS)
	return (BUILD[kind] or BUILD.hall)(parent, at, lv, opts or {})
end
GuildPlace.triangles = PlaceInside.triangles

return GuildPlace
