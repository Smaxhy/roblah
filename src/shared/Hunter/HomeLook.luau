--[[
	THE HOMES, FROM THE STREET (BitLeveling): six houses, none like another, plain parts, no assets. The
	same rules as Hunter/PlaceLook: the server puts down what a body bumps into and one door (solid), and
	each client draws the house it should see (client/PlaceSets). What is done inside shows outside:
	with the study a lit bay window, with the workroom a smoking stack, with the rune room a violet
	round window. A new owner's moving van stands in front for a while.

		HomeLook.SIZE[id] = { w, d, door }     along the street, back from it, where along it the door is
		HomeLook.outside(parent, at, id, level, opts) -> { model, moving, glow }
			at     CFrame: the middle of the lot's floor; the street is on its +Z side
			level  1 + how many rooms were added (1 to 4)
			opts   detail = "full" | "lite" | "far", name, owner, crest, works, sale (the sign's words), rent
		HomeLook.solid(parent, at, id) -> mass, door       the server's side
		HomeLook.street(at, id) -> CFrame                  where you stand when you come out

	Triangles for one home (docs/DEVICES.md): under 3,000 full, 1,200 lite, 200 far.
]]

local HomeLook = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local PlaceLook = require(script.Parent:WaitForChild("PlaceLook")) :: any
local words = PlaceLook.words
local UP = CFrame.Angles(0, 0, rad(90))

local INK, PEARL, STONE, BRASS = C(40, 46, 56), C(236, 230, 218), C(160, 156, 148), C(202, 158, 88)
local IRON, STEEL, WOOD, WOOD_LO = C(62, 66, 74), C(150, 158, 168), C(140, 100, 68), C(84, 60, 44)
local GLASS, DARK_GLASS, WARM = C(104, 142, 162), C(58, 78, 98), C(255, 214, 154)
local LEAF, LEAF_HI, VIOLET, WATER = C(74, 116, 72), C(112, 146, 82), C(162, 140, 226), C(104, 178, 200)

HomeLook.ORDER = { "home_rooftop", "home_officetel", "home_apartment", "home_townhouse", "home_penthouse", "home_estate" }
-- w along the street, d back from it, door: where along the street; solid: { x, z, w, h, d }
HomeLook.SIZE = {
	home_rooftop = { w = 28, d = 30, door = 0, h = 42, solid = { { 0, -1, 25, 14, 27 } } },
	home_officetel = { w = 28, d = 30, door = 0, h = 78, solid = { { 0, -1, 22, 14, 24 } } },
	home_apartment = { w = 28, d = 30, door = 0, h = 58, solid = { { 0, -2, 27, 14, 22 } } },
	home_townhouse = { w = 42, d = 30, door = -7, h = 32, solid = { { -7, -3, 25, 14, 22 }, { 13, -3, 15, 11, 22 }, { -19.4, 13.6, 3, 4, 1 }, { 1.4, 13.6, 7, 4, 1 } } },
	home_penthouse = { w = 42, d = 30, door = 0, h = 132, solid = { { 0, -2, 34, 14, 24 } } },
	home_estate = { w = 84, d = 30, door = 0, h = 34, solid = { { 0, -7, 62, 14, 14 }, { -23, 13.6, 36, 6, 1.4 }, { 23, 13.6, 36, 6, 1.4 }, { 36.5, -3, 9, 10, 20 } } },
}
HomeLook.TIER = {}
for i, id in HomeLook.ORDER do
	HomeLook.TIER[id] = i
end

-- a pen as in PlaceLook: b always, fine only in full
local function pen(model: Instance, at: CFrame, detail: string): (any, any)
	local function b(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: any, turn: CFrame?, shape: string?): BasePart
		local p: any
		-- (a ball is two hundred triangles: from across the street a turned block does)
		if shape == "ball" and detail ~= "full" then
			shape, turn = nil, CFrame.Angles(0, rad(45), 0)
			w, h, d = w * 0.8, h * 0.86, d * 0.8
		end
		if shape == "rod" and detail ~= "full" then
			shape = nil
		end
		if shape == "wedge" then
			p = Instance.new("WedgePart")
		else
			p = Instance.new("Part")
			if shape == "ball" then
				p.Shape = Enum.PartType.Ball
			elseif shape == "rod" then
				p.Shape = Enum.PartType.Cylinder
			end
		end
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CastShadow = math.max(w, h, d) > 6
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = V(w, h, d)
		p.CFrame = at * CFrame.new(x, y, z) * (turn or CFrame.new())
		p.Color, p.Material = color, material or M.SmoothPlastic
		p.Parent = model
		return p
	end
	return b, if detail == "full" then b else function() end
end

-- ── what they share ─────────────────────────────────────────────────────────
-- a front door with a step, a lamp each side and a glass pane; z is the wall it is in
local function door(b, fine, out, x: number, z: number, tone: Color3, trim: Color3)
	b("DoorFrame", x, 4.8, z + 0.2, 7.6, 9.6, 0.7, trim)
	b("DoorLeaf", x, 4.3, z + 0.5, 5.6, 8.4, 0.5, tone, M.Wood)
	b("DoorGlass", x, 6, z + 0.8, 3, 3.4, 0.1, WARM:Lerp(GLASS, 0.4), M.Glass)
	b("Doorstep", x, 0.3, z + 1.5, 8.4, 0.6, 2.8, STONE, M.Concrete)
	fine("DoorHandle", x + 2.1, 4, z + 0.9, 0.3, 1.2, 0.3, BRASS, M.Metal)
	for _, s in { -1, 1 } do
		b("LampArm", x + s * 4.4, 7.4, z - 0.1, 0.3, 0.3, 2.6, IRON, M.Metal)
		table.insert(out.glow, b("DoorLamp", x + s * 4.4, 6.7, z + 1.1, 0.8, 1.2, 0.8, WARM, M.Neon))
	end
end
local function window(b, fine, out, x: number, y: number, z: number, w: number, h: number, trim: Color3, lit: boolean)
	b("WindowFrame", x, y, z + 0.1, w + 0.8, h + 0.8, 0.5, trim)
	local pane = b("WindowPane", x, y, z + 0.32, w, h, 0.2, if lit then WARM:Lerp(GLASS, 0.25) else GLASS, M.Glass)
	if lit then
		table.insert(out.glow, pane)
	end
	fine("WindowBar", x, y, z + 0.46, 0.25, h, 0.1, trim)
	fine("WindowSill", x, y - h / 2 - 0.4, z + 0.5, w + 1.2, 0.35, 1, trim)
end
local function tree(b, fine, x: number, y: number, z: number, s: number, plain: boolean?, trunk: any?)
	(trunk or b)("Trunk", x, y + 1.8 * s, z, 0.7 * s, 3.6 * s, 0.7 * s, C(112, 84, 62), M.Wood)
	b("Crown", x, y + 5 * s, z, 4.2 * s, 4.2 * s, 4.2 * s, LEAF, M.Grass, if plain then CFrame.Angles(0, rad(45), 0) else nil, if plain then nil else "ball")
	fine("Crown", x + 0.7 * s, y + 6.9 * s, z - 0.3, 2.5 * s, 2.3 * s, 2.5 * s, LEAF_HI, M.Grass, CFrame.Angles(0, rad(30), rad(8)))
end
-- a pitched roof: two slabs and the wall's gable under them; it runs along x
local function gable(b, x: number, y: number, z: number, w: number, d: number, rise: number, tone: Color3, wall: Color3)
	local slope = math.atan2(rise, d / 2)
	local len = math.sqrt(rise * rise + d * d / 4) + 1.4
	for _, s in { -1, 1 } do
		b("Roof", x, y + rise / 2 + 0.1, z + s * (d / 4 + 0.3), w + 2, 0.8, len, tone, M.Slate, CFrame.Angles(s * slope, 0, 0))
		for _, e in { -1, 1 } do
			b("Gable", x + e * (w / 2 - 0.4), y + rise / 2, z + s * d / 4, 0.7, rise, d / 2, wall, nil, if s > 0 then CFrame.Angles(0, math.pi, 0) else nil, "wedge")
		end
	end
	b("Ridge", x, y + rise + 0.5, z, w + 2.2, 0.6, 1, tone:Lerp(INK, 0.3), M.Slate)
end
-- what the three added rooms show: a bay window, a stack, a round violet window
local function rooms(b, fine, out, level: number, bay: { number }, stack: { number }, rune: { number }, trim: Color3)
	if level >= 2 then
		b("Bay", bay[1], bay[2], bay[3] + 0.9, 6, 6, 1.8, trim)
		table.insert(out.glow, b("BayWindow", bay[1], bay[2] + 0.2, bay[3] + 1.9, 5, 4.4, 0.3, WARM, M.Neon))
		fine("BayBooks", bay[1], bay[2] - 1.2, bay[3] + 2.1, 4.2, 1.3, 0.1, C(152, 62, 54))
		b("BayRoof", bay[1], bay[2] + 3.3, bay[3] + 1, 6.8, 0.6, 2.6, trim:Lerp(INK, 0.35), M.Slate)
	end
	if level >= 3 then
		b("Stack", stack[1], stack[2] + 3, stack[3], 2.6, 8, 2.6, C(146, 92, 74), M.Brick)
		b("StackCap", stack[1], stack[2] + 7.2, stack[3], 3.2, 0.6, 3.2, IRON, M.Slate)
		local glow = b("StackGlow", stack[1], stack[2] + 7.6, stack[3], 1.6, 0.4, 1.6, C(255, 150, 84), M.Neon)
		if not out.lite then
			local smoke = Instance.new("Smoke")
			smoke.Color, smoke.Opacity, smoke.RiseVelocity, smoke.Size = C(190, 186, 182), 0.07, 4, 3
			smoke.Parent = glow
		end
	end
	if level >= 4 then
		b("RuneRim", rune[1], rune[2], rune[3] + 0.3, 0.8, 5.4, 5.4, trim, nil, CFrame.Angles(0, rad(90), 0), "rod")
		b("RuneWindow", rune[1], rune[2], rune[3] + 0.6, 0.6, 4.4, 4.4, VIOLET, M.Neon, CFrame.Angles(0, rad(90), 0), "rod")
		fine("RuneBar", rune[1], rune[2], rune[3] + 0.95, 0.3, 4.4, 0.1, INK)
		fine("RuneBar", rune[1], rune[2], rune[3] + 0.95, 4.4, 0.3, 0.1, INK)
	end
end

-- ── the six ─────────────────────────────────────────────────────────────────
local MAKE: { [string]: any } = {}

-- three old brick floors, and a room on the flat roof with the whole roof to itself
function MAKE.home_rooftop(b, fine, out, lv, o)
	local wall, trim = C(176, 118, 92), C(224, 212, 188)
	b("Body", 0, 15, -1, 25, 30, 27, wall, M.Brick)
	b("GroundBand", 0, 0.8, -1, 25.6, 1.6, 27.6, trim:Lerp(INK, 0.45), M.Slate)
	for k = 1, 2 do
		b("FloorBand", 0, k * 10.4, -1, 25.5, 0.7, 27.5, trim)
	end
	b("RoofEdge", 0, 30.6, -1, 26, 1.6, 28, trim:Lerp(wall, 0.3))
	b("RoofGreen", 0, 31.45, -1, 24, 0.2, 26, C(104, 146, 116), M.Concrete)
	door(b, fine, out, 0, 12.5, C(86, 124, 112), trim)
	for y = 5.6, 26, 10.2 do
		for _, x in { -8.4, 0, 8.4 } do
			if not (x == 0 and y < 8) then
				window(b, fine, out, x, y, 12.5, 4.6, 4.8, trim, o.rent == true and y > 14 and y < 18 and x > 1 or (y > 20 and x < 0))
			end
		end
	end
	-- the iron stair up the side, floor by floor
	-- (a landing on the wall at each floor, the flight up to it ending at its edge, rails all the way)
	local foot = V(0, 0, 6.5)
	for k = 0, 2 do
		local s = if k % 2 == 0 then -1 else 1 -- (which way this flight climbs)
		local y = 10.4 * (k + 1)
		local edge = -2 + s * 4.5
		local mid = edge + s * 2.5
		local top = V(0, y, edge)
		local run = top - foot
		local slope = math.atan2(run.Y, math.abs(run.Z))
		local at, turn = (foot + top) / 2, CFrame.Angles(-s * slope, 0, 0)
		b("StairRun", 13.25, at.Y - 0.15, at.Z, 1.4, 0.3, run.Magnitude + 0.3, IRON, M.Metal, turn)
		b("StairRail", 13.95, at.Y + 2.6, at.Z, 0.14, 0.2, run.Magnitude, IRON, M.Metal, turn)
		for n = 1, 7 do
			local on = foot + run * (n / 8)
			fine("StairTread", 13.25, on.Y + 0.05, on.Z, 1.5, 0.14, 0.8, IRON, M.Metal)
			if n % 2 == 1 then
				fine("StairPost", 13.95, on.Y + 1.25, on.Z, 0.14, 2.7, 0.14, IRON, M.Metal)
			end
		end
		b("StairDeck", 13.3, y - 0.15, mid, 1.6, 0.3, 5, IRON, M.Metal)
		b("StairRail", 13.95, y + 2.7, mid, 0.14, 0.2, 5, IRON, M.Metal)
		b("StairRail", 13.25, y + 2.7, mid + s * 2.43, 1.5, 0.2, 0.14, IRON, M.Metal)
		for _, e in { -2.43, 2.43 } do
			b("StairPost", 13.95, y + 1.35, mid + e, 0.14, 2.7, 0.14, IRON, M.Metal)
			fine("StairBracket", 13.05, y - 0.85, mid + e * 0.85, 1.9, 0.2, 0.2, IRON, M.Metal, CFrame.Angles(0, 0, rad(40)))
		end
		if k < 2 then
			fine("StairDoor", 12.55, y + 3.2, mid, 0.2, 6.2, 2.8, C(64, 74, 78), M.Metal)
		end
		foot = V(0, y, edge)
	end
	-- the room on the roof
	local home = o.rent ~= true
	b("Hut", -3, 35.4, -4, 14, 8, 11, C(226, 208, 176), M.SmoothPlastic)
	b("HutRoof", -3, 39.8, -4, 15.6, 0.9, 12.6, C(82, 118, 142), M.Slate)
	b("HutDoor", 1.6, 34.6, 1.6, 2.6, 6.2, 0.3, C(196, 104, 74), M.Wood)
	window(b, fine, out, -5.4, 35.8, 1.5, 6, 3.8, PEARL, home)
	b("Tank", 8.4, 35.4, -9, 5, 4.4, 4.4, C(74, 134, 178), nil, UP, "rod")
	fine("TankFoot", 8.4, 32.4, -9, 3.4, 1.8, 3.4, IRON, M.Metal)
	for _, x in { 5.4, 11.4 } do
		fine("LinePole", x, 34, 5, 0.3, 5, 0.3, IRON, M.Metal)
	end
	if home then
		fine("Line", 8.4, 36.2, 5, 6, 0.1, 0.1, PEARL)
		for k = -1, 1 do
			fine("Washing", 8.4 + k * 1.8, 35, 5, 1.4, 2.2, 0.1, ({ PEARL, C(110, 150, 178), C(214, 132, 92) })[k + 2], M.Fabric)
		end
		b("Planter", -4, 32.2, 9.6, 12, 1.4, 1.8, WOOD, M.WoodPlanks)
		b("PlanterGreen", -4, 33.5, 9.6, 11.4, 1.6, 1.6, LEAF, M.Grass)
		for k = 0, 4 do
			-- (along the eaves of the room)
			table.insert(out.glow, b("FairyLight", -9 + k * 3, 39.4, 2.5, 0.5, 0.5, 0.5, WARM, M.Neon))
		end
	end
	rooms(b, fine, out, lv, { -8.4, 22.6, 12.5 }, { -9, 34, -11 }, { 8.4, 26.2, 12.6 }, trim)
	return 10.4, 13.2, 14
end

-- a slim pale tower by the station: a grid of small windows and one double-height studio with a balcony
function MAKE.home_officetel(b, fine, out, lv, o)
	local wall, trim, accent = C(214, 212, 204), C(118, 128, 142), C(232, 176, 88)
	b("Body", 0, 37, -1, 22, 74, 24, wall, M.Concrete)
	b("Fin", 11.4, 40, 4, 1.4, 80, 6, accent, M.Metal)
	b("Lobby", 0, 5.6, 10.6, 21, 10.4, 1.4, DARK_GLASS, M.Glass)
	b("LobbyBand", 0, 11.4, 10.4, 23.4, 1.4, 3.4, trim, M.Metal)
	door(b, fine, out, 0, 11.4, trim:Lerp(INK, 0.3), PEARL)
	for y = 17, 70, 6.6 do
		b("FloorGlass", -0.6, y, 11.05, 18, 3.4, 0.4, if math.floor(y) % 4 == 1 then GLASS else DARK_GLASS, M.Glass)
		for k = -2, 2 do
			fine("Pier", -0.6 + k * 3.7, y, 11.3, 0.7, 3.6, 0.4, wall, M.Concrete)
		end
		if math.floor(y) % 3 == 0 then
			table.insert(out.glow, b("LitRoom", 3, y, 11.32, 2.8, 3, 0.2, WARM, M.Neon))
		end
	end
	-- yours: two floors high, with a balcony
	b("StudioFrame", -4, 47, 11.8, 12, 13, 1.4, trim)
	table.insert(out.glow, b("StudioGlass", -4, 47, 12.6, 10.6, 11.6, 0.3, WARM:Lerp(GLASS, 0.15), M.Glass))
	fine("StudioLoft", -4, 47.4, 12.8, 10.6, 0.5, 0.2, WOOD, M.Wood)
	b("StudioBalcony", -4, 40, 13.6, 12.6, 0.7, 4, trim, M.Metal)
	b("StudioRail", -4, 42, 15.4, 12.6, 3, 0.2, GLASS, M.Glass).Transparency = 0.45
	fine("StudioPlant", -8.6, 41.6, 14, 1.6, 2.6, 1.6, LEAF, M.Grass)
	b("RoofRoom", -3, 76, -4, 12, 5, 12, trim, M.Concrete)
	b("Mast", -7, 82, -6, 0.5, 9, 0.5, IRON, M.Metal)
	b("RoofRim", 0, 74.6, -1, 23, 1.4, 25, trim)
	rooms(b, fine, out, lv, { 5.4, 47, 11.2 }, { 5, 74, -5 }, { 5.4, 60.4, 11.2 }, trim)
	return 11.6, 12.4, 17
end

-- a riverside block: long balconies on every floor, a number on its side, an arcade at its foot
function MAKE.home_apartment(b, fine, out, lv, o)
	local wall, trim, accent = C(228, 218, 198), C(120, 98, 82), C(94, 152, 132)
	b("Body", 0, 28, -2, 27, 56, 22, wall, M.Concrete)
	b("Foot", 0, 5.4, -1.8, 27.6, 10.8, 23.2, trim, M.Brick)
	b("Stairwell", 0, 31, 9.6, 6.4, 58, 2, accent:Lerp(PEARL, 0.25), M.Concrete)
	for y = 16, 48.1, 6.4 do
		fine("StairWindow", 0, y, 10.7, 3, 3, 0.2, GLASS, M.Glass)
	end
	for f = 0, 6 do
		local y = 12 + f * 6.4
		for _, s in { -1, 1 } do
			local mine = f == 4 and s < 0
			b("BalconyDoor", s * 8.4, y + 2.4, 9.15, 9, 4.6, 0.3, if mine or (f * 3 + s) % 5 == 0 then WARM:Lerp(GLASS, 0.3) else DARK_GLASS, M.Glass)
			b("Balcony", s * 8.4, y - 0.4, 10.6, 10.2, 0.7, 3.4, wall:Lerp(trim, 0.25), M.Concrete)
			b("BalconyRail", s * 8.4, y + 1.2, 12.1, 10.2, 2.6, 0.4, if mine then accent else wall:Lerp(PEARL, 0.4))
			if mine then
				for k = -1, 1 do
					b("BalconyGreen", s * 8.4 + k * 3, y + 2.9, 11.6, 2.4, 1.2, 1.2, LEAF, M.Grass)
				end
				fine("Parasol", s * 11, y + 3.6, 11.4, 4, 0.3, 3, C(222, 142, 84), M.Fabric)
			end
		end
	end
	door(b, fine, out, 0, 10.8, accent:Lerp(INK, 0.35), PEARL)
	b("Canopy", 0, 10.6, 13, 13, 0.7, 6, trim, M.Metal)
	for _, s in { -1, 1 } do
		b("CanopyPost", s * 5.8, 5.2, 15, 0.6, 10.4, 0.6, trim, M.Metal)
		tree(b, fine, s * 11, 0, 12.6, 1.1)
	end
	b("RoofRim", 0, 56.6, -2, 28, 1.4, 23, trim)
	b("RoofRoom", 0, 59, -2, 9, 4, 10, wall, M.Concrete)
	local plate = b("BlockNumber", 0, 54.4, 10.7, 5.8, 4.6, 0.3, wall:Lerp(PEARL, 0.3))
	if not out.lite then
		words(plate, Enum.NormalId.Back, "103", accent:Lerp(INK, 0.3), 260)
	end
	rooms(b, fine, out, lv, { -8.4, 46.8, 9 }, { 8, 57, -6 }, { 8.4, 53.2, 9.2 }, trim)
	return 10.5, 16.2, 12
end

-- a family house on the hill: a gable, a garage with a terrace on it, a front wall and a tree
function MAKE.home_townhouse(b, fine, out, lv, o)
	local wall, trim, roof = C(236, 226, 204), C(98, 72, 56), C(150, 82, 66)
	b("Body", -7, 11, -3, 25, 22, 22, wall, M.SmoothPlastic)
	b("Foot", -7, 1.4, -3, 25.8, 2.8, 22.8, STONE, M.Slate)
	b("Belt", -7, 11.4, -3, 25.8, 0.7, 22.8, trim, M.Wood)
	gable(b, -7, 22, -3, 25, 23, 9, roof, wall)
	for _, x in { -18.8, -13, -1, 4.8 } do
		b("Beam", x, 16.8, 8.2, 0.8, 10.6, 0.5, trim, M.Wood)
	end
	door(b, fine, out, -7, 8, C(74, 104, 92), trim)
	b("Porch", -7, 10.4, 10.4, 10.4, 0.6, 5, roof, M.Slate, CFrame.Angles(rad(12), 0, 0))
	for _, s in { -1, 1 } do
		b("PorchPost", -7 + s * 4.6, 5, 12.2, 0.6, 9.8, 0.6, trim, M.Wood)
	end
	window(b, fine, out, -15.4, 6, 8, 5.4, 5, trim, true)
	window(b, fine, out, 1.6, 6, 8, 5, 5, trim, false)
	for k, x in { -16, -7, 2 } do
		window(b, fine, out, x, 16.8, 8, 5, 4.8, trim, k == 2)
	end
	-- the garage, a terrace on top
	b("Garage", 13, 5.5, -3, 15, 11, 22, wall:Lerp(trim, 0.14), M.Brick)
	b("GarageGate", 13, 4.4, 8.2, 11, 8.2, 0.5, STEEL, M.DiamondPlate)
	for k = 1, 3 do
		fine("GateLine", 13, 0.8 + k * 2, 8.5, 11, 0.2, 0.1, IRON)
	end
	b("TerraceRim", 13, 11.4, -3, 15.8, 0.8, 22.8, trim, M.Wood)
	b("TerraceRail", 13, 13.2, 7.8, 15, 2.8, 0.4, wall)
	fine("TerraceGreen", 13, 14.8, 7.4, 13, 1.2, 1.4, LEAF, M.Grass)
	b("Drive", 13, 0.08, 12, 12, 0.16, 7, C(178, 172, 160), M.Concrete)
	-- the front garden
	for _, q in { { -19.4, 3 }, { 1.4, 7 } } do
		b("FrontWall", q[1], 1.6, 13.6, q[2], 3.2, 1, STONE, M.Brick)
		b("FrontHedge", q[1], 3.8, 13.4, q[2] - 0.4, 1.4, 1.4, LEAF, M.Grass)
	end
	tree(b, fine, -17.6, 0, 11.4, 1.25)
	b("Post", -1.8, 3, 13.8, 0.9, 6, 0.9, trim, M.Wood)
	table.insert(out.glow, b("PostLamp", -1.8, 6.5, 13.8, 1.1, 1.2, 1.1, WARM, M.Neon))
	fine("PostBoxFoot", -12.4, 0.95, 13.8, 0.3, 1.9, 0.3, IRON, M.Metal)
	fine("PostBox", -12.4, 2.6, 13.8, 1.4, 1.6, 1.2, C(188, 66, 56), M.Metal)
	b("Chimney", 2, 28, -8, 2.4, 8, 2.4, C(150, 92, 74), M.Brick)
	rooms(b, fine, out, lv, { -16, 16.6, 8.2 }, { 17, 11, -9 }, { -7, 25.4, 8.9 }, trim)
	return 0, 0, 0
end

-- a glass tower: dark bands all the way up, and on top two lit floors, a terrace with trees and a pool
function MAKE.home_penthouse(b, fine, out, lv, o)
	local wall, trim = C(92, 118, 138), C(212, 188, 132)
	b("Podium", 0, 7, -2, 38, 14, 26, C(70, 76, 90), M.Granite)
	b("PodiumRim", 0, 14.2, -2, 39, 0.8, 27, trim, M.Metal)
	b("Lobby", 0, 6, 11.2, 26, 11, 0.5, WARM:Lerp(GLASS, 0.35), M.Glass)
	for k = -3, 3 do
		fine("LobbyMullion", k * 4.3, 6, 11.6, 0.35, 11, 0.4, trim, M.Metal)
	end
	door(b, fine, out, 0, 11.6, INK, trim)
	b("Canopy", 0, 11.4, 14, 18, 0.8, 7, INK, M.Metal)
	b("CanopyLine", 0, 11.4, 17.6, 18, 0.5, 0.3, trim, M.Metal)
	b("Shaft", 0, 58, -3, 30, 88, 20, wall, M.Glass)
	for f = 0, 10 do
		b("GlassBand", 0, 19 + f * 7.8, 7.15, 28.6, 4.6, 0.4, if f % 3 == 1 then GLASS else DARK_GLASS, M.Glass)
		fine("BandLine", 0, 22.2 + f * 7.8, 7.3, 30.4, 0.5, 0.7, trim, M.Metal)
	end
	for _, s in { -1, 1 } do
		b("Edge", s * 15.2, 60, 6.6, 1, 92, 1, trim, M.Metal)
	end
	-- the top: yours
	b("Terrace", 0, 102.6, -1, 36, 1.4, 27, PEARL, M.Marble)
	b("TerraceRail", 0, 104.8, 12.2, 36, 3, 0.3, GLASS, M.Glass).Transparency = 0.5
	table.insert(out.glow, b("PoolEdge", 8, 103.6, 9.6, 14, 0.7, 3.6, WATER, M.Neon))
	table.insert(out.glow, b("GrandGlass", 0, 110.6, 4.2, 25, 14, 0.5, WARM:Lerp(GLASS, 0.2), M.Glass))
	b("Grand", 0, 110.8, -5, 26, 15, 18, INK, M.Metal)
	for k = -2, 2 do
		fine("GrandMullion", k * 6.2, 110.6, 4.6, 0.5, 14, 0.5, trim, M.Metal)
	end
	b("GrandFloor", 0, 111, 4.7, 26, 0.6, 0.6, trim, M.Metal)
	b("GrandRoof", 0, 119, -4, 32, 1.2, 24, trim, M.Metal)
	for _, x in { -14.6, -9, 15.6 } do
		tree(b, fine, x, 103.2, 8, 1)
	end
	b("Crown", 0, 124, -8, 10, 9, 8, INK, M.Metal)
	b("CrownLight", 0, 128.8, -8, 10.4, 0.5, 8.4, trim, M.Neon)
	rooms(b, fine, out, lv, { -8, 108, 4.4 }, { 11, 119.4, -10 }, { 8, 114.4, 4.6 }, trim)
	return 11.35, 17.7, 16
end

-- walls, a gate, a forecourt with a fountain, a long house with two wings and a garage
function MAKE.home_estate(b, fine, out, lv, o)
	local wall, trim, roof = C(236, 226, 204), C(112, 80, 58), C(128, 52, 54)
	local crest = o.crest or roof
	b("House", 0, 11, -7, 36, 22, 14, wall, M.Limestone)
	gable(b, 0, 22, -7, 36, 15, 7, roof, wall)
	for _, s in { -1, 1 } do
		b("Wing", s * 24, 9, -7.9, 13, 18, 11.8, wall:Lerp(trim, 0.06), M.Limestone)
		gable(b, s * 24, 18, -8, 13, 13, 6, roof, wall)
		window(b, fine, out, s * 24, 6, -2, 6, 6, trim, s > 0)
		window(b, fine, out, s * 24, 14.2, -2, 5, 4, trim, false)
		b("Banner", s * 7.4, 14.6, 0.4, 2.8, 9, 0.3, crest, M.Fabric)
		fine("BannerRod", s * 7.4, 19.3, 0.5, 3.6, 0.3, 0.3, BRASS, M.Metal)
	end
	for _, x in { -14, 14 } do
		window(b, fine, out, x, 6, 0, 5, 7, trim, true)
		window(b, fine, out, x, 16.4, 0, 5, 5, trim, x < 0)
	end
	b("Belt", 0, 11.4, -7, 36.8, 0.8, 14.8, trim, M.Wood)
	-- the hall's door and its columns, seen through the gate
	b("HallDoor", 0, 5.4, 0.3, 6.4, 10.6, 0.5, trim, M.Wood)
	table.insert(out.glow, b("HallFan", 0, 16, 0.4, 7, 7, 0.3, WARM:Lerp(GLASS, 0.2), M.Glass))
	b("PorticoRoof", 0, 11.8, 2, 15, 1.2, 4.6, PEARL, M.Marble)
	for _, x in { -6, -2.6, 2.6, 6 } do
		b("Column", x, 5.6, 3.4, 11.2, 1.2, 1.2, PEARL, M.Marble, UP, "rod")
	end
	-- the forecourt
	b("Court", 0, 0.06, 7, 78, 0.12, 13, C(200, 190, 168), M.Slate)
	for _, s in { -1, 1 } do
		b("Lawn", s * 25, 0.14, 7, 28, 0.2, 11, C(100, 144, 84), M.Grass)
		tree(b, fine, s * 17, 0.2, 7.4, 1.2)
		-- (its trunk stands behind the street wall: only close by can anybody see it)
		tree(b, fine, s * 31, 0.2, 8, 1.35, true, fine)
		fine("Hedge", s * 24, 1.2, 1, 11, 2.2, 1.8, LEAF, M.Grass)
	end
	b("FountainBowl", 0, 0.8, 8.2, 1.4, 5.4, 5.4, STONE, M.Marble, UP, "rod")
	b("FountainWater", 0, 1.55, 8.2, 0.12, 4.6, 4.6, WATER, M.Glass, UP, "rod")
	fine("FountainStem", 0, 2.6, 8.2, 0.7, 2.4, 0.7, STONE, M.Marble)
	-- the wall to the street, and the gate
	for _, s in { -1, 1 } do
		b("StreetWall", s * 23, 2.8, 13.6, 36, 5.6, 1, wall:Lerp(STONE, 0.4), M.Brick)
		fine("WallCap", s * 23, 5.8, 13.6, 36.4, 0.5, 1.6, trim, M.Slate)
		b("GatePost", s * 4.8, 4.6, 13.8, 2, 9.2, 2, PEARL, M.Marble)
		table.insert(out.glow, b("GateLamp", s * 4.8, 10, 13.8, 1.3, 1.6, 1.3, WARM, M.Neon))
		fine("GateRail", s * 1.95, 7.4, 13.9, 3.6, 0.4, 0.4, INK, M.Metal)
		fine("GateRail", s * 1.95, 1, 13.9, 3.6, 0.4, 0.4, INK, M.Metal)
		for k = 0, 3 do
			(if k % 2 == 0 then b else fine)("GateBar", s * (0.5 + k * 0.95), 4.2, 13.9, 0.25, 7, 0.25, INK, M.Metal)
		end
		for k = 0, 2 do
			fine("WallLamp", s * (12 + k * 11), 4.4, 14.4, 0.8, 1, 0.5, WARM, M.Neon)
		end
	end
	b("GateStep", 0, 0.2, 15, 9, 0.4, 2.4, STONE, M.Concrete)
	-- the garage
	b("Garage", 36.5, 5, -3, 9, 10, 20, wall:Lerp(trim, 0.12), M.Brick)
	b("GarageRoof", 36.5, 10.4, -3, 10, 0.9, 21, roof, M.Slate)
	b("GarageGate", 36.5, 4.2, 7.2, 7, 7.6, 0.5, STEEL, M.DiamondPlate)
	for _, x in { -11, 11 } do
		fine("Chimney", x, 28, -9, 2.4, 6, 2.4, C(150, 92, 74), M.Brick)
	end
	rooms(b, fine, out, lv, { -24, 14, -2 }, { 28, 18, -11 }, { 24, 14.4, -1.9 }, trim)
	return 0, 0, 0
end

-- where the name hangs, for those without a wall over the door: a board on a post
local BOARD = { home_townhouse = { 2.7, 14.6 }, home_estate = { 9.4, 15.4 } }

local FAR: { [string]: any } = {}
function FAR.home_rooftop(b)
	b("Body", 0, 15.6, -1, 25.4, 31, 27.4, C(176, 118, 92))
	b("Roof", 0, 31.4, -1, 24.4, 0.6, 26.4, C(104, 146, 116))
	b("Hut", -3, 35.6, -4, 14, 8, 11, C(226, 208, 176))
	b("HutRoof", -3, 39.8, -4, 15.6, 0.9, 12.6, C(82, 118, 142))
	b("Tank", 8.4, 34.4, -9, 4.6, 5, 4.4, C(74, 134, 178))
	for y = 5.6, 26, 10.2 do
		b("Windows", 0, y, 12.7, 20, 4.4, 0.3, GLASS)
	end
end
function FAR.home_officetel(b)
	b("Body", 0, 37, -1, 22, 74, 24, C(214, 212, 204))
	b("Fin", 11.4, 40, 4, 1.4, 80, 6, C(232, 176, 88))
	b("Studio", -4, 47, 12, 12, 13, 1.6, WARM:Lerp(GLASS, 0.3))
	b("RoofRoom", -3, 76, -4, 12, 5, 12, C(118, 128, 142))
	for y = 17, 70, 6.6 do
		b("FloorGlass", -0.6, y, 11.05, 18, 3.4, 0.4, DARK_GLASS)
	end
end
function FAR.home_apartment(b)
	b("Body", 0, 28, -2, 27, 56, 22, C(228, 218, 198))
	b("Foot", 0, 5.4, -1.8, 27.6, 10.8, 23.2, C(120, 98, 82))
	b("Stairwell", 0, 31, 9.6, 6.4, 58, 2, C(128, 172, 156))
	for f = 0, 6 do
		b("Balconies", 0, 12.6 + f * 6.4, 10.6, 26, 2.8, 3.4, C(240, 234, 222))
	end
end
function FAR.home_townhouse(b)
	b("Body", -7, 11, -3, 25, 22, 22, C(236, 226, 204))
	gable(b, -7, 22, -3, 25, 23, 9, C(150, 82, 66), C(236, 226, 204))
	b("Garage", 13, 5.7, -3, 15, 11.4, 22, C(216, 204, 184))
	b("Windows", -7, 16.8, 8.2, 21, 4.6, 0.3, GLASS)
	b("GarageGate", 13, 4.4, 8.2, 11, 8.2, 0.4, STEEL)
	b("Tree", -17.6, 6, 11.4, 5.4, 6, 5.4, LEAF)
end
function FAR.home_penthouse(b)
	b("Podium", 0, 7, -2, 38, 14, 26, C(70, 76, 90))
	b("Shaft", 0, 58, -3, 30, 88, 20, C(92, 118, 138))
	for f = 0, 4 do
		b("GlassBand", 0, 23 + f * 16, 7.15, 28.6, 8, 0.4, DARK_GLASS)
	end
	b("Terrace", 0, 102.6, -1, 36, 1.4, 27, PEARL)
	b("Grand", 0, 110.8, -4.6, 26, 15, 18.6, WARM:Lerp(GLASS, 0.3))
	b("GrandRoof", 0, 119, -4, 32, 1.2, 24, C(212, 188, 132))
	b("Crown", 0, 124, -8, 10, 9, 8, INK)
end
function FAR.home_estate(b)
	local wall, roof = C(236, 226, 204), C(128, 52, 54)
	b("House", 0, 11, -7, 36, 22, 14, wall)
	b("Roof", 0, 25, -7, 38, 6, 9, roof)
	for _, s in { -1, 1 } do
		b("Wing", s * 24, 9, -8, 13, 18, 12, wall)
		b("Roof", s * 24, 20.4, -8, 14, 4.8, 8, roof)
		b("StreetWall", s * 23, 3, 13.6, 36, 6, 1, wall:Lerp(STONE, 0.4))
		b("GatePost", s * 4.8, 5, 13.8, 2, 10, 2, PEARL)
	end
	b("Windows", 0, 16.4, 0.2, 33, 5, 0.3, GLASS)
	b("Garage", 36.5, 5, -3, 9, 10, 20, wall)
end

local function van(b, fine, x: number, z: number)
	b("VanBox", x, 4.4, z, 9, 7, 5, PEARL, M.Metal)
	b("VanStripe", x, 4, z, 9.1, 1.2, 5.1, C(214, 132, 72))
	b("VanCab", x + 6, 3.4, z, 3.4, 5, 4.8, C(214, 132, 72), M.Metal)
	b("VanGlass", x + 7.75, 4.4, z, 0.1, 2, 4, GLASS, M.Glass)
	for _, q in { -3, 5.6 } do
		b("VanWheel", x + q, 1, z, 5.2, 2, 2, INK, M.Slate, CFrame.Angles(0, rad(90), 0), "rod")
	end
	fine("MovingBox", x - 7, 1, z + 0.6, 2, 2, 2, C(190, 146, 100), M.Wood)
	fine("MovingBox", x - 6.8, 2.8, z + 0.6, 1.6, 1.6, 1.6, C(190, 146, 100), M.Wood)
end

function HomeLook.outside(parent: Instance?, at: CFrame, id: string, level: number?, opts: any?): any
	local o = opts or {}
	local lv = math.clamp(math.floor(tonumber(level) or 1), 1, 4)
	local detail = o.detail or "full"
	local z = HomeLook.SIZE[id]
	local model = Instance.new("Model")
	model.Name = "OwnPlace"
	model:SetAttribute("Place", id)
	model:SetAttribute("Tier", lv)
	local b, fine = pen(model, at, detail)
	local out: any = { model = model, moving = {}, glow = {}, lite = detail ~= "full", height = z.h }
	if detail == "far" then
		FAR[id](b)
		model.Parent = parent
		return out
	end
	local sy, sz, sw = MAKE[id](b, fine, out, lv, o)
	-- the name: over the door, or on a board by the gate
	local board = BOARD[id]
	local name = tostring(o.name or "")
	local sign
	if board then
		b("NamePost", board[1], 2.4, board[2] - 0.3, 0.4, 4.8, 0.4, WOOD_LO, M.Wood)
		sign = b("Sign", board[1], 5, board[2], 6.6, 2, 0.4, INK)
	else
		sign = b("Sign", z.door, sy + 1.4, sz, sw, 1.9, 0.5, INK)
	end
	words(sign, Enum.NormalId.Back, name, PEARL, 150)
	-- whose it is: a plate by the door with their colour, or what it costs
	local px = if board then board[1] else z.door + 7.7
	local pz = if board then board[2] + 0.1 else 14.6
	if o.sale then
		b("SalePost", z.door - 8, 2.6, 15.2, 0.4, 5.2, 0.4, WOOD_LO, M.Wood)
		words(b("ForSale", z.door - 8, 5.4, 15.4, 6.4, 3.6, 0.3, PEARL), Enum.NormalId.Back, tostring(o.sale), INK, 90)
	elseif o.owner then
		if not board then
			b("PlatePost", px, 1.9, pz - 0.2, 0.4, 3.8, 0.4, IRON, M.Metal)
		end
		local plate = b("Plate", px, if board then 3.2 else 4.2, pz + 0.1, 3, 1.3, 0.3, BRASS, M.Metal)
		words(plate, Enum.NormalId.Back, tostring(o.owner), INK, 60)
		b("PlateCrest", px, if board then 6.5 else 5.5, pz + 0.1, 1, 1, 0.3, o.crest or BRASS, nil, CFrame.Angles(0, 0, rad(45)))
	end
	-- how it is done up inside shows at the door: flowers, then lamps, then their banners
	local finish = tonumber(o.finish) or 0
	for _, s in { -1, 1 } do
		if finish >= 1 then
			b("DoorTub", z.door + s * 3.4, 0.7, 14.2, 1.7, 1.4, 1.5, INK, M.Slate)
			b("DoorBush", z.door + s * 3.4, 1.9, 14.2, 1.6, 1.3, 1.4, C(74, 122, 74), M.Grass)
			for k = -1, 1 do
				fine("DoorBloom", z.door + s * 3.4 + k * 0.45, 2.55 + math.abs(k) * -0.12, 14.4 + k * 0.2, 0.5, 0.5, 0.5, if finish >= 3 then C(236, 196, 104) else C(224, 128, 140), M.Grass, CFrame.Angles(0, rad(40), 0))
			end
		end
		if finish >= 2 then
			local high = if finish >= 3 then 8.4 else 5
			b("DoorPost", z.door + s * 5, high / 2, 14.6, 0.3, high, 0.3, IRON, M.Metal)
			b("DoorLamp", z.door + s * 5, high + 0.5, 14.6, 0.9, 1.1, 0.9, C(255, 220, 168), M.Neon)
			fine("DoorLampCap", z.door + s * 5, high + 1.15, 14.6, 1.2, 0.2, 1.2, BRASS, M.Metal)
			if finish >= 3 then
				fine("BannerArm", z.door + s * 5, high - 0.7, 14.75, 2.2, 0.2, 0.2, BRASS, M.Metal)
				b("Banner", z.door + s * 5, high - 2.9, 14.85, 1.9, 4.2, 0.14, o.crest or C(150, 60, 58), M.Fabric)
			end
		end
	end
	if o.works then
		van(b, fine, z.door + 14, 19)
	end
	PlaceLook.hold(model, at, z.solid) -- (what stops your camera)
	model.Parent = parent
	return out
end

-- the server's side: what a body bumps into, and the door
function HomeLook.solid(parent: Instance, at: CFrame, id: string): (Part, Part)
	local z = HomeLook.SIZE[id]
	local first: Part? = nil
	for _, s in z.solid do
		local mass = Instance.new("Part")
		mass.Name = "Mass"
		mass.Anchored, mass.CanTouch, mass.CastShadow = true, false, false
		mass.Transparency = 1
		mass.Size = V(s[3], s[4], s[5])
		mass.CFrame = at * CFrame.new(s[1], s[4] / 2, s[2])
		mass.Color = C(220, 212, 196)
		mass.Parent = parent
		first = first or mass
	end
	local door_ = Instance.new("Part")
	door_.Name = "PlaceDoor"
	door_.Anchored, door_.CanCollide, door_.CanTouch, door_.CanQuery = true, false, false, false
	door_.Transparency = 1
	door_.Size = V(6, 7, 1)
	door_.CFrame = at * CFrame.new(z.door, 3.8, if id == "home_estate" then 14.6 else 13)
	door_.Parent = parent
	return first :: Part, door_
end
function HomeLook.street(at: CFrame, id: string): CFrame
	return at * CFrame.new(HomeLook.SIZE[id].door, 3, HomeLook.SIZE[id].d / 2 + 4.6) * CFrame.Angles(0, math.pi, 0)
end

HomeLook.triangles = PlaceLook.triangles
return HomeLook
