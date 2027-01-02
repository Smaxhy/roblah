--[[
	A PLACE A PLAYER OWNS, FROM THE STREET (BitLeveling). One builder for all of them, plain parts, no
	assets. Every place has the same footprint and the same door (Hunter/PlaceLook.W, D, SOLID): the
	server's block of stone and its prompt are the same for everybody (solid), and each client draws
	what IT should see on that lot (client/PlaceSets), taller and finer with every tier. What stands
	above SOLID high is only a picture: nobody walks into a wall they can't see.

		PlaceLook.outside(parent, at, id, tier, opts) -> { model, moving = { parts }, glow = { parts } }
			at     CFrame: the middle of the lot's floor; the street is on its +Z side
			opts   detail = "full" | "lite" | "far", name (the sign), crest (Color3), works (scaffolding)
		PlaceLook.fence(parent, at, opts) -> model        nobody owns it yet: boards and a sign
		PlaceLook.solid(parent, at, id) -> part, door      the server's side
		PlaceLook.HEIGHT[id][tier], PlaceLook.triangles(model)

	The corner shop is smaller than the rest (sizeOf) and drawn on its own (cornerShop): it stands in the
	court between the flats, not on a lane, and somebody always runs it: until you buy it, its old owner.

	Triangles for one place (docs/DEVICES.md): under 3,000 full, 1,200 lite, 200 far.
]]

local PlaceLook = {}

local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local ForgePlace = require(script.Parent:WaitForChild("ForgePlace")) :: any

PlaceLook.W = 28 -- along the street
PlaceLook.D = 30 -- back from it
PlaceLook.SOLID = 14 -- how high the server's block stands
local W, D = PlaceLook.W, PlaceLook.D
local FRONT = D / 2
local SMALL = { corner_shop = { w = 14, d = 20 } }
function PlaceLook.sizeOf(id: string?): (number, number)
	local s = SMALL[id or ""]
	return if s then s.w else W, if s then s.d else D
end
local GROUND = 11 -- (the street floor's height, on every place)

local INK, PEARL, STONE, BRASS = C(38, 44, 54), C(226, 222, 210), C(150, 148, 144), C(196, 150, 78)
local IRON, STEEL, WOOD, WOOD_LO = C(58, 62, 70), C(142, 150, 162), C(128, 88, 58), C(72, 50, 36)
local GLASS, NIGHT_GLASS = C(92, 128, 146), C(44, 62, 82)
local WARM, GREEN, LEAF = C(255, 206, 140), C(74, 176, 128), C(74, 112, 72)

-- each place's own look: its wall, its trim, its accent, its roof, how high each tier stands
local KINDS: { [string]: any } = {
	cafe = { wall = C(196, 122, 92), mat = M.Brick, trim = PEARL, accent = C(222, 142, 74), roof = "flat", h = { 17, 27 }, awning = true },
	gear_shop = { wall = C(92, 124, 112), mat = M.WoodPlanks, trim = C(224, 208, 172), accent = C(212, 158, 78), roof = "gable", h = { 18, 28 }, awning = true },
	workshop = { wall = C(98, 74, 66), mat = M.Brick, trim = IRON, accent = C(196, 112, 66), roof = "gable", h = { 17, 23, 31 } },
	crystal_firm = { wall = C(70, 88, 112), mat = M.Slate, trim = C(206, 214, 226), accent = C(118, 176, 214), roof = "flat", h = { 22, 36 } },
	clinic = { wall = C(226, 230, 228), mat = M.Concrete, trim = C(150, 176, 172), accent = GREEN, roof = "flat", h = { 18, 28, 40 } },
	studio = { wall = C(64, 60, 78), mat = M.Concrete, trim = C(216, 210, 222), accent = C(206, 92, 104), roof = "flat", h = { 18, 28, 44 } },
	warehouse = { wall = C(116, 122, 124), mat = M.CorrodedMetal, trim = C(70, 78, 88), accent = C(222, 168, 72), roof = "saw", h = { 15, 19, 25 }, gate = true },
	refinery = { wall = C(84, 94, 100), mat = M.Metal, trim = C(172, 116, 76), accent = C(110, 178, 196), roof = "flat", h = { 16, 21, 27, 34 }, gate = true },
	private_gate = { wall = C(78, 80, 92), mat = M.Slate, trim = C(140, 142, 152), accent = C(104, 148, 226), roof = "flat", h = { 20, 28, 38 } },
	aircraft = { wall = C(136, 146, 156), mat = M.Metal, trim = C(62, 72, 86), accent = C(222, 108, 74), roof = "arch", h = { 15, 19 }, gate = true },
	island = { wall = C(206, 214, 214), mat = M.WoodPlanks, trim = C(62, 96, 124), accent = C(214, 88, 74), roof = "gable", h = { 17, 25 } },
	guards = { wall = C(86, 92, 86), mat = M.Slate, trim = C(178, 172, 152), accent = C(168, 58, 58), roof = "crown", h = { 17, 24, 32 } },
	training_hall = { wall = C(212, 200, 178), mat = M.SmoothPlastic, trim = C(104, 58, 46), accent = C(178, 66, 54), roof = "eaves", h = { 16, 24, 33 } },
	lab = { wall = C(204, 210, 220), mat = M.Concrete, trim = C(86, 100, 132), accent = C(138, 118, 206), roof = "dome", h = { 17, 25, 35 } },
	academy = { wall = C(214, 202, 176), mat = M.Limestone, trim = C(238, 232, 218), accent = C(64, 98, 132), roof = "temple", h = { 20, 29 } },
	guild_tower = { wall = C(72, 80, 98), mat = M.Granite, trim = C(202, 178, 122), accent = C(202, 178, 122), roof = "spire", h = { 26, 46, 72 } },
	holdings = { wall = C(74, 100, 120), mat = M.Glass, trim = C(206, 212, 216), accent = C(206, 176, 104), roof = "flat", h = { 40, 66 } },
	corner_shop = { wall = C(66, 108, 104), mat = M.Brick, trim = C(238, 230, 208), accent = C(222, 108, 74), roof = "flat", h = { 15, 21, 27 }, awning = true },
	home_estate = { wall = C(222, 212, 192), mat = M.Limestone, trim = C(106, 78, 58), accent = C(134, 48, 54), roof = "gable", h = { 25 } },
}
PlaceLook.HEIGHT = {}
for id, k in KINDS do
	PlaceLook.HEIGHT[id] = k.h
end
PlaceLook.KINDS = KINDS

local UP = CFrame.Angles(0, 0, rad(90))

-- a pen: b(name, x, y, z, w, h, d, color, material, turn?, shape?). fine(...) is only drawn in full
local function pen(model: Instance, at: CFrame, detail: string)
	local function b(name: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: any, turn: CFrame?, shape: string?): BasePart
		local p: any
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
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.Parent = model
		return p
	end
	local function none(...): BasePart?
		return nil
	end
	return b, if detail == "full" then b else none :: any
end

local function words(part: BasePart, face: Enum.NormalId, text: string, color: Color3, reach: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.MaxDistance = reach or 150
	gui.LightInfluence = 0.25
	-- (a face on the side is as wide as the part is deep; more than one line gets a canvas as high)
	local wide = if face == Enum.NormalId.Left or face == Enum.NormalId.Right then part.Size.Z else part.Size.X
	local _, breaks = string.gsub(text, "\n", "")
	local px = 100 + breaks * 80
	gui.CanvasSize = Vector2.new(math.clamp(math.floor(px * wide / math.max(0.5, part.Size.Y)), 60, 1200), px)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8)
	l.Text, l.TextScaled, l.TextWrapped, l.TextColor3 = text, true, breaks > 0, color
	l.Font = Enum.Font.GothamBold
	l.Parent = gui
	gui.Parent = part
end
PlaceLook.words = words

-- ── the roofs ───────────────────────────────────────────────────────────────
local ROOFS: { [string]: any } = {}
function ROOFS.flat(b, fine, k, w, d, y)
	b("Parapet", 0, y + 0.7, d / 2 - 0.3, w + 0.6, 1.4, 0.8, k.trim)
	b("Parapet", 0, y + 0.7, -d / 2 + 0.3, w + 0.6, 1.4, 0.8, k.trim)
	for _, s in { -1, 1 } do
		b("Parapet", s * (w / 2 - 0.1), y + 0.7, 0, 0.8, 1.4, d, k.trim)
	end
	fine("RoofBox", w * 0.26, y + 1.4, -d * 0.24, 5, 2.8, 4, STEEL, M.Metal)
	fine("RoofBox", -w * 0.28, y + 1, -d * 0.3, 3.4, 2, 3.4, IRON, M.Metal)
	return y + 0.05 -- (what stands up there stands on the roof, behind its rim)
end
function ROOFS.gable(b, fine, k, w, d, y)
	local rise = 5.4
	local slope = math.atan2(rise, d / 2)
	local len = math.sqrt(rise * rise + d * d / 4) + 1.4
	for _, s in { -1, 1 } do
		b("Roof", 0, y + rise / 2 + 0.2, s * (d / 4 + 0.3), w + 2, 0.7, len, k.trim:Lerp(INK, 0.35), M.Slate, CFrame.Angles(s * slope, 0, 0))
		-- the wall under the slope at each end: stepped, as town houses have it
		for i = 0, 2 do
			b("GableWall", s * (w / 2 - 0.5), y + 0.85 + i * 1.65, 0, 1, 1.8, d * (0.82 - i * 0.27), k.wall, k.mat)
		end
	end
	b("Ridge", 0, y + rise + 0.5, 0, w + 2.2, 0.6, 1, k.accent, M.Metal)
	fine("Gutter", 0, y + 0.1, d / 2 + 0.7, w + 2, 0.5, 0.6, IRON, M.Metal)
	return y + rise
end
function ROOFS.saw(b, fine, k, w, d, y)
	for i = 0, 2 do
		local x = -w / 2 + w / 6 + i * w / 3
		b("Saw", x, y + 1.7, 0, w / 3 + 0.3, 0.6, d + 1, k.trim, M.Metal, CFrame.Angles(0, 0, rad(20)))
		b("SawGlass", x + w / 6 - 0.3, y + 1.7, 0, 0.3, 3.2, d - 1, GLASS, M.Glass)
	end
	return y + 3.4
end
function ROOFS.arch(b, fine, k, w, d, y)
	local n = 6
	for i = 0, n - 1 do
		local a = rad(180) * (i + 0.5) / n
		local r = w / 2 + 0.3
		b("Arch", math.cos(a) * r, y + math.sin(a) * r * 0.5, 0, 0.7, w * 0.5 * (0.62 + 0.42 * math.abs(math.sin(a))), d + 1, if i % 2 == 0 then k.wall else k.wall:Lerp(PEARL, 0.12), M.Metal, CFrame.Angles(0, 0, math.atan2(math.sin(a) * 0.5, math.cos(a))))
	end
	b("ArchFace", 0, y + 2.6, d / 2 - 0.4, w * 0.82, 5.2, 0.5, NIGHT_GLASS, M.Glass)
	fine("ArchBar", 0, y + 2.6, d / 2 - 0.1, 0.4, 5.4, 0.4, k.trim, M.Metal)
	return y + w / 4
end
function ROOFS.crown(b, fine, k, w, d, y)
	for i = 0, 4 do
		local x = -w / 2 + 1.6 + i * (w - 3.2) / 4
		b("Merlon", x, y + 1.2, d / 2 - 0.6, 3, 2.4, 1.4, k.trim, M.Slate)
		fine("Merlon", x, y + 1.2, -d / 2 + 0.6, 3, 2.4, 1.4, k.trim, M.Slate)
	end
	b("Rampart", 0, y + 0.1, 0, w + 1.4, 0.8, d + 1.4, k.trim, M.Slate)
	return y + 2.4
end
function ROOFS.eaves(b, fine, k, w, d, y)
	b("Eave", 0, y + 0.4, 0, w + 4, 0.8, d + 4, k.trim, M.Wood)
	b("Roof", 0, y + 1.6, 0, w + 0.6, 1.7, d + 0.6, INK, M.Slate)
	b("Roof", 0, y + 3.1, 0, w * 0.68, 1.4, d * 0.68, INK, M.Slate)
	b("Ridge", 0, y + 4.1, 0, w * 0.72, 0.8, 1.2, k.accent, M.Wood)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			fine("EaveTip", sx * (w / 2 + 1.7), y + 1, sz * (d / 2 + 1.7), 1, 1, 1, k.accent, M.Wood, CFrame.Angles(rad(45), rad(45), 0))
		end
	end
	return y + 4.4
end
function ROOFS.dome(b, fine, k, w, d, y)
	ROOFS.flat(b, fine, k, w, d, y)
	b("DomeRing", 0, y + 1.6, 0, 3, 17, 17, k.trim, M.Concrete, UP, "rod")
	b("Dome", 0, y + 2.6, 0, 15, 15, 15, k.wall:Lerp(GLASS, 0.45), M.Glass, nil, "ball")
	b("DomeSlit", 0, y + 6.8, 5.2, 1.6, 7, 5, NIGHT_GLASS, M.Glass, CFrame.Angles(rad(-32), 0, 0))
	return y + 10
end
function ROOFS.temple(b, fine, k, w, d, y)
	b("Cornice", 0, y + 0.6, 0, w + 2, 1.2, d + 2, k.trim, M.Marble)
	for i = 0, 3 do
		b("Pediment", 0, y + 1.8 + i * 1.3, 0, (w + 1) * (1 - i * 0.26), 1.4, d + 1 - i * 0.4, if i % 2 == 0 then k.wall else k.trim, M.Marble)
	end
	return y + 6.4
end
function ROOFS.spire(b, fine, k, w, d, y)
	b("Cornice", 0, y + 0.6, 0, w + 1.6, 1.2, d + 1.6, k.trim, M.Marble)
	b("Step", 0, y + 3, 0, w * 0.7, 3.8, d * 0.7, k.wall, k.mat)
	b("Step", 0, y + 6.4, 0, w * 0.44, 3.4, d * 0.44, k.wall:Lerp(PEARL, 0.12), k.mat)
	b("Mast", 0, y + 12, 0, 1, 9, 1, k.accent, M.Metal)
	return y + 16
end

-- ── what each kind of place has that no other has ────────────────────────────
-- (b, fine, tier, top of the roof, height of the walls, out = { moving, glow }, parent, at)
local MARK: { [string]: any } = {}
function MARK.cafe(b, fine, t, top, _h, out)
	-- a great cup on the roof, its steam
	b("Cup", 0, top + 2.8, 6, 4.6, 6.4, 6.4, PEARL, M.SmoothPlastic, UP, "rod")
	b("Coffee", 0, top + 5.15, 6, 0.14, 5.4, 5.4, C(96, 60, 40), M.SmoothPlastic, UP, "rod")
	b("Saucer", 0, top + 0.4, 6, 0.6, 9.6, 9.6, C(222, 142, 74), M.SmoothPlastic, UP, "rod")
	for i, y in { 1.6, 3.8 } do
		b("Handle", 4, top + 0.6 + y, 6, 1.9, 0.7, 0.8, PEARL)
	end
	b("Handle", 4.7, top + 3.3, 6, 0.7, 2.9, 0.8, PEARL)
	for i = -1, 1 do
		table.insert(out.moving, b("Steam", i * 1.3, top + 7.4 + (i % 2), 6, 0.5, 2.6, 0.5, C(236, 236, 236), M.SmoothPlastic, CFrame.Angles(0, 0, rad(i * 9))))
	end
	-- a table each side of the door
	for _, s in { -1, 1 } do
		b("Table", s * 8.4, 2.6, FRONT + 3.6, 0.3, 3, 3, WOOD, M.Wood, UP, "rod")
		b("TableLeg", s * 8.4, 1.3, FRONT + 3.6, 0.4, 2.6, 0.4, IRON, M.Metal)
		fine("Stool", s * 8.4 - 2.4, 1.6, FRONT + 3.6, 1.4, 0.4, 1.4, WOOD_LO, M.Wood)
		fine("StoolLeg", s * 8.4 - 2.4, 0.7, FRONT + 3.6, 0.5, 1.4, 0.5, WOOD_LO, M.Wood)
		fine("Stool", s * 8.4 + 2.4, 1.6, FRONT + 3.6, 1.4, 0.4, 1.4, WOOD_LO, M.Wood)
		fine("StoolLeg", s * 8.4 + 2.4, 0.7, FRONT + 3.6, 0.5, 1.4, 0.5, WOOD_LO, M.Wood)
	end
end
function MARK.gear_shop(b, fine, t, top, h)
	-- a potion bottle as tall as a man, over the sign
	local y = h - 1.6
	b("Bottle", 9.4, y, FRONT + 1.6, 4.4, 4, 4, C(196, 72, 78), M.Glass, UP, "rod")
	b("BottleNeck", 9.4, y + 2.9, FRONT + 1.6, 1.6, 1.8, 1.8, C(214, 210, 204), M.Glass, UP, "rod")
	b("Cork", 9.4, y + 4, FRONT + 1.6, 0.8, 1.4, 1.4, WOOD, M.Wood, UP, "rod")
	b("Bracket", 9.4, y - 2.5, FRONT + 0.9, 4.8, 0.5, 3, IRON, M.Metal)
	for i = -1, 1 do
		b("Pack", -9 + i * 3.4, 1.4, FRONT + 1.6, 2.6, 2.8, 1.8, if i == 0 then C(96, 112, 80) else C(142, 98, 62), M.Fabric)
		fine("PackFlap", -9 + i * 3.4, 2.7, FRONT + 1.8, 2.7, 0.7, 2, WOOD_LO, M.Leather)
	end
end
function MARK.workshop(b, fine, t, top, h, out, parent, at)
	-- chimneys, one more with every tier, with fire in their mouths
	for i = 1, t do
		local x = -9 + (i - 1) * 6
		b("Chimney", x, h + 4, -7, 3, 12, 3, C(92, 60, 50), M.Brick)
		b("ChimneyCap", x, h + 10.2, -7, 3.7, 0.8, 3.7, IRON, M.Metal)
		table.insert(out.glow, b("ChimneyFire", x, h + 10.7, -7, 1.9, 0.3, 1.9, C(255, 140, 56), M.Neon))
	end
	-- an anvil for a sign
	local y = GROUND + 4.4
	b("AnvilTop", 0, y + 1.4, FRONT + 1.2, 6, 1.4, 1.6, IRON, M.Metal)
	b("AnvilHorn", -4, y + 1.6, FRONT + 1.2, 2.4, 0.8, 1, IRON, M.Metal)
	b("AnvilWaist", 0, y + 0.3, FRONT + 1.2, 2.6, 1.2, 1.2, IRON, M.Metal)
	b("AnvilFoot", 0, y - 0.6, FRONT + 1.2, 4.4, 0.8, 1.6, IRON, M.Metal)
	b("Coalbox", 9, 1.5, FRONT + 1.6, 5, 3, 2.6, WOOD_LO, M.WoodPlanks)
	fine("Coal", 9, 3.1, FRONT + 1.6, 4.4, 0.8, 2, C(34, 32, 36), M.Slate)
	fine("Barrel", -9.4, 1.7, FRONT + 1.7, 3.4, 2.6, 2.6, WOOD, M.WoodPlanks, UP, "rod")
	if t >= 3 and parent then
		-- (the Standing Fire: only a Grand Foundry has one)
		b("FirePad", 0, h + 3.1, 5, 5, 6.2, 5, C(92, 60, 50), M.Brick)
		local fire = ForgePlace.beacon(parent, at * CFrame.new(0, h + 6.1, 5), { far = out.lite })
		for _, c in fire.coals or {} do
			table.insert(out.glow, c)
		end
	end
end
function MARK.crystal_firm(b, fine, t, top, _h, out)
	b("Plinth", 0, top + 0.6, 2, 9, 2, 9, C(206, 214, 226), M.Marble)
	for i, s in { { 0, 0, 10, 0 }, { 2.6, 1, 6, 16 }, { -2.4, -0.6, 7, -14 }, { 0.6, 2.8, 4.6, 8 } } do
		if i <= t + 2 then
			table.insert(out.glow, b("GreatCrystal", s[1], top + 1.4 + s[3] / 2, 2 + s[2], 2.4 - i * 0.2, s[3], 2.4 - i * 0.2, C(118, 176, 214), M.Glass, CFrame.Angles(0, rad(45), rad(s[4]))))
		end
	end
	-- scales over the door
	b("ScaleBeam", 0, GROUND + 6.4, FRONT + 1, 8, 0.4, 0.4, BRASS, M.Metal)
	b("ScalePost", 0, GROUND + 5, FRONT + 1, 0.5, 3.4, 0.5, BRASS, M.Metal)
	for _, s in { -1, 1 } do
		b("ScalePan", s * 3.6, GROUND + 4.2, FRONT + 1, 0.3, 2.6, 2.6, BRASS, M.Metal, UP, "rod")
		fine("ScaleLine", s * 3.6, GROUND + 5.3, FRONT + 1, 0.12, 2, 0.12, IRON, M.Metal)
	end
end
function MARK.clinic(b, fine, t, top, h, out)
	-- a mint cross, and a balcony garden for whoever is getting better
	local y = h - 3.4
	b("CrossPlate", 0, y, FRONT + 0.5, 7.4, 7.4, 0.5, PEARL)
	table.insert(out.glow, b("Cross", 0, y, FRONT + 0.9, 5.4, 1.8, 0.4, GREEN, M.SmoothPlastic))
	table.insert(out.glow, b("Cross", 0, y, FRONT + 0.92, 1.8, 5.4, 0.4, GREEN, M.SmoothPlastic))
	for i = -2, 2 do
		b("RoofGarden", i * 5, top + 0.6, FRONT - 2.4, 4.2, 1.4 + (i % 2) * 0.8, 2.6, LEAF, M.Grass)
	end
	if t >= 2 then
		b("HeliPad", 0, top + 0.1, -5, 0.4, 14, 14, STONE, M.Concrete, UP, "rod")
		b("HeliMark", 0, top + 0.36, -5, 5, 0.1, 1.2, PEARL)
		fine("HeliMark", -2.4, top + 0.36, -5, 1.2, 0.1, 5, PEARL)
		fine("HeliMark", 2.4, top + 0.36, -5, 1.2, 0.1, 5, PEARL)
	end
end
function MARK.studio(b, fine, t, top, h, out)
	local mast = 8 + t * 6
	for _, s in { -1, 1 } do
		b("Mast", s * 1.4, top + mast / 2, -6, 0.6, mast, 0.6, C(206, 92, 104), M.Metal, CFrame.Angles(0, 0, rad(s * 3)))
	end
	for i = 1, 2 + t do
		b("MastRung", 0, top + i * mast / (3 + t), -6, 2.8 + 0.105 * (mast / 2 - i * mast / (3 + t)), 0.4, 0.4, PEARL, M.Metal)
	end
	b("MastRung", 0, top + mast, -6, 2.8 - 0.05 * mast, 0.4, 0.7, PEARL, M.Metal)
	table.insert(out.glow, b("MastLight", 0, top + mast + 0.6, -6, 0.9, 0.9, 0.9, C(255, 96, 88), M.Neon))
	for i = 1, math.min(2, t) do
		local x = if i == 1 then 8 else -8
		b("Dish", x, top + 3.4, 4, 0.6, 6.4, 6.4, PEARL, M.SmoothPlastic, CFrame.Angles(0, rad(i * 50 - 100), rad(28)), "rod")
		b("DishArm", x, top + 1.2, 4, 0.7, 2.6, 0.7, IRON, M.Metal)
	end
	-- a wall of screens over the door
	b("Screen", 0, GROUND + 5, FRONT + 0.6, 16, 6, 0.6, INK, M.Metal)
	table.insert(out.glow, b("ScreenPicture", 0, GROUND + 5, FRONT + 0.95, 15.2, 5.2, 0.1, C(92, 124, 176), M.SmoothPlastic))
	fine("ScreenPicture", -3, GROUND + 4.2, FRONT + 1.02, 5, 3, 0.1, C(212, 170, 120), M.SmoothPlastic)
end
function MARK.warehouse(b, fine, t, top, h)
	for i = 0, 1 + t do
		local x = 10.4 - (i % 2) * 3.6
		b("Crate", x, 1.6 + (i // 2) * 3.1, FRONT + 2, 3, 3, 3, if i % 2 == 0 then WOOD else C(152, 112, 72), M.WoodPlanks, CFrame.Angles(0, rad(i * 7), 0))
		fine("CrateBand", x, 1.6 + (i // 2) * 3.1, FRONT + 2, 3.1, 0.4, 3.1, WOOD_LO, M.Wood, CFrame.Angles(0, rad(i * 7), 0))
	end
	-- a hoist beam out over the street
	b("HoistBeam", -9, h - 1.4, FRONT + 2.4, 0.8, 0.9, 6, C(222, 168, 72), M.Metal)
	b("HoistRope", -9, h - 4.4, FRONT + 4.6, 0.16, 5, 0.16, IRON, M.Metal)
	b("HoistHook", -9, h - 7.2, FRONT + 4.6, 1, 0.9, 0.5, IRON, M.Metal)
end
function MARK.refinery(b, fine, t, top, h, out)
	-- the vats on the roof, a pipe down the front from each
	for i = 1, math.min(3, t) do
		local x = -9 + (i - 1) * 9
		b("Vat", x, top + 3.4, -4, 7, 7, 7, STEEL, M.Metal, UP, "rod")
		b("VatBand", x, top + 4.6, -4, 0.7, 7.3, 7.3, C(172, 116, 76), M.Metal, UP, "rod")
		b("Pipe", x, top + 0.6, 6, 1.2, 1.2, 18, C(172, 116, 76), M.Metal)
		b("Pipe", x, (h + GROUND) / 2 + 0.8, FRONT + 0.9, 1.2, h - GROUND + 1.6, 1.2, C(172, 116, 76), M.Metal)
		table.insert(out.glow, b("VatGlass", x, top + 2.4, -0.6, 1.6, 3.4, 0.4, C(110, 178, 196), M.Glass))
	end
	if t >= 4 then
		table.insert(out.glow, b("RoyalCrystal", 0, top + 11, -4, 3.4, 9, 3.4, C(110, 178, 196), M.Glass, CFrame.Angles(0, rad(45), 0)))
	end
end
function MARK.private_gate(b, fine, t, top, h, out)
	-- a ring of standing stones on the roof, and the Gate that hangs in it
	local r = 6 + t
	for i = 0, 8 do
		local a = rad(-20 + i * 27.5)
		b("RingStone", math.cos(a) * r, top + 1.4 + r * 0.55 + math.sin(a) * r, 2, 3, 2.4, 2.4, C(120, 122, 134), M.Slate, CFrame.Angles(0, 0, a))
	end
	table.insert(out.moving, b("GateLight", 0, top + 1.4 + r * 0.55, 2, 0.4, r * 1.7, r * 1.7, C(64, 96, 168), M.Glass, CFrame.Angles(0, rad(90), 0), "rod"))
	table.insert(out.glow, b("GateCore", 0, top + 1.4 + r * 0.55, 2.2, 0.4, r * 0.9, r * 0.9, C(150, 190, 250), M.Glass, CFrame.Angles(0, rad(90), 0), "rod"))
	for _, s in { -1, 1 } do
		b("Bollard", s * 7, 2.2, FRONT + 2.4, 1.4, 4.4, 1.4, C(140, 142, 152), M.Slate)
		table.insert(out.glow, b("BollardLight", s * 7, 4.8, FRONT + 2.4, 0.8, 0.8, 0.8, C(150, 190, 250), M.Neon))
	end
end
function MARK.aircraft(b, fine, t, top, h, out)
	-- the machine stands on its pad on the roof: a helicopter, then a jet
	local y = top + 1.4
	b("Pad", 0, y - 0.8, 0, 20, 0.6, 14, C(62, 72, 86), M.Metal)
	if t == 1 then
		b("Body", 0, y + 2.4, 0, 6.6, 3.6, 3.6, C(222, 108, 74), M.SmoothPlastic)
		b("Nose", 4, y + 2.1, 0, 3, 2.6, 3, NIGHT_GLASS, M.Glass)
		b("Tail", -6.6, y + 3.2, 0, 7, 1, 1, C(222, 108, 74))
		b("TailFin", -9.8, y + 4.2, 0, 1.4, 2.8, 0.4, PEARL)
		table.insert(out.moving, b("Rotor", 0, y + 4.8, 0, 15, 0.2, 0.9, IRON, M.Metal))
		table.insert(out.moving, b("Rotor", 0, y + 4.8, 0, 0.9, 0.2, 15, IRON, M.Metal))
		for _, s in { -1, 1 } do
			b("Skid", 0, y, s * 1.6, 7, 0.3, 0.3, IRON, M.Metal)
		end
	else
		b("Body", 0, y + 2.4, 0, 16, 2.8, 2.8, PEARL)
		b("Nose", 9, y + 2.2, 0, 3, 1.8, 1.8, PEARL)
		b("Stripe", 0, y + 2.4, 0, 16.1, 0.5, 2.9, C(222, 108, 74))
		b("Wing", -1, y + 1.8, 0, 3.6, 0.3, 20, C(206, 210, 214), M.Metal, CFrame.Angles(0, rad(0), 0))
		b("TailFin", -7.4, y + 5, 0, 2.6, 4, 0.4, C(222, 108, 74))
		b("Engine", -5, y + 3, 2.4, 3.4, 1.5, 1.5, IRON, M.Metal)
		b("Engine", -5, y + 3, -2.4, 3.4, 1.5, 1.5, IRON, M.Metal)
		b("Cockpit", 7, y + 3.4, 0, 2.4, 1, 1.9, NIGHT_GLASS, M.Glass)
	end
end
function MARK.island(b, fine, t, top, h, out)
	-- a lighthouse on the corner, a boat by the door
	local lh = 12 + t * 7
	b("LightTower", 9, h + lh / 2 - 2, -8, lh, 6, 6, PEARL, M.Concrete, UP, "rod")
	b("LightBand", 9, h + lh * 0.4, -8, 3, 6.3, 6.3, C(214, 88, 74), M.Concrete, UP, "rod")
	table.insert(out.glow, b("LightRoom", 9, h + lh - 0.8, -8, 2.4, 4, 4, C(255, 224, 160), M.Neon, UP, "rod"))
	b("LightRoof", 9, h + lh + 0.8, -8, 0.8, 5.4, 5.4, INK, M.Metal, UP, "rod")
	b("Boat", -9, 1.4, FRONT + 2.6, 8.6, 1.6, 3, C(62, 96, 124), M.WoodPlanks)
	b("BoatRim", -9, 2.3, FRONT + 2.6, 9, 0.3, 3.3, WOOD, M.Wood)
	fine("Oar", -9, 2.9, FRONT + 2.6, 9.4, 0.2, 0.4, WOOD, M.Wood, CFrame.Angles(0, rad(12), 0))
	fine("Ring", 8.4, 6.4, FRONT + 0.5, 0.4, 3, 3, C(214, 88, 74), M.SmoothPlastic, CFrame.Angles(0, rad(90), 0), "rod")
end
function MARK.guards(b, fine, t, top, h, out)
	-- a watch tower, and a great shield over the door
	b("Watch", -9, h + 5, -7, 8, 12, 8, C(86, 92, 86), M.Slate)
	b("WatchTop", -9, h + 11.6, -7, 9.6, 1.4, 9.6, C(178, 172, 152), M.Slate)
	table.insert(out.glow, b("WatchLamp", -9, h + 8, -2.8, 4, 1.8, 0.3, WARM, M.Neon))
	local y = GROUND + 7.4
	b("Shield", 0, y + 0.8, FRONT + 0.8, 5.6, 4.4, 0.7, C(168, 58, 58), M.Metal)
	b("Shield", 0, y - 1.7, FRONT + 0.8, 4, 4, 0.7, C(168, 58, 58), M.Metal, CFrame.Angles(0, 0, rad(45)))
	b("ShieldBar", 0, y - 0.4, FRONT + 1.25, 0.8, 6, 0.3, BRASS, M.Metal)
	b("ShieldBar", 0, y + 0.9, FRONT + 1.25, 4.4, 0.8, 0.3, BRASS, M.Metal)
end
function MARK.training_hall(b, fine, t, top, h, out)
	-- a lower roof over the door, two red pillars, and a great drum under it
	b("PorchRoof", 0, GROUND + 0.6, FRONT + 2.4, 15, 0.9, 6, C(104, 58, 46), M.Wood)
	b("PorchRidge", 0, GROUND + 1.4, FRONT + 2, 12, 0.9, 4, INK, M.Slate)
	for _, s in { -1, 1 } do
		b("Pillar", s * 6.4, GROUND / 2, FRONT + 4.4, GROUND, 1.3, 1.3, C(178, 66, 54), M.Wood, UP, "rod")
		b("Drum", s * 10.4, 3.4, FRONT + 2, 2.4, 4.6, 4.6, C(178, 66, 54), M.Wood, CFrame.Angles(0, rad(90), 0), "rod")
		b("DrumSkin", s * 10.4, 3.4, FRONT + 3.25, 0.12, 4.1, 4.1, PEARL, M.Fabric, CFrame.Angles(0, rad(90), 0), "rod")
		fine("Post", s * 12.4, 2, FRONT + 3, 0.8, 4, 0.8, WOOD, M.Wood)
	end
	if t >= 2 then
		b("MidEave", 0, h * 0.62, 0, W + 3.4, 0.9, D + 3.4, C(104, 58, 46), M.Wood)
	end
end
function MARK.lab(b, fine, t, top, h, out)
	fine("Telescope", 0, top - 1.4, 8.4, 9, 2, 2, C(86, 100, 132), M.Metal, CFrame.Angles(rad(0), rad(90), rad(38)), "rod")
	for _, s in { -1, 1 } do
		b("GlassTube", s * 11.4, h * 0.55, FRONT + 0.8, h * 0.7, 1.8, 1.8, C(138, 118, 206), M.Glass, UP, "rod")
		table.insert(out.moving, b("TubeLight", s * 11.4, h * 0.4, FRONT + 0.8, 1.6, 1.1, 1.1, C(196, 180, 250), M.Neon, UP, "rod"))
		fine("TubeCap", s * 11.4, h * 0.9, FRONT + 0.8, 0.6, 2.2, 2.2, STEEL, M.Metal, UP, "rod")
	end
end
function MARK.academy(b, fine, t, top, h, out)
	for i = 0, 5 do
		local x = -12.4 + i * 4.96
		b("Column", x, h / 2, FRONT + 2, h, 1.8, 1.8, PEARL, M.Marble, UP, "rod")
		fine("ColumnFoot", x, 0.5, FRONT + 2, 2.4, 1, 2.4, PEARL, M.Marble)
	end
	b("Porch", 0, h + 0.46, FRONT + 1.4, W + 2, 1.6, 4, PEARL, M.Marble)
	b("Step", 0, 0.3, FRONT + 4, 12, 0.6, 3, STONE, M.Marble)
	b("Belfry", 0, top + 3, -4, 7, 7, 7, C(214, 202, 176), M.Limestone)
	b("BelfryRoof", 0, top + 7, -4, 8.4, 1.2, 8.4, C(64, 98, 132), M.Slate)
	b("ClockFace", 0, top + 3.4, -0.4, 0.3, 4.6, 4.6, PEARL, M.SmoothPlastic, CFrame.Angles(0, rad(90), 0), "rod")
	b("ClockHand", 0, top + 4.2, -0.2, 0.3, 1.8, 0.1, INK)
	table.insert(out.moving, b("ClockHand", 0.6, top + 3.4, -0.2, 1.4, 0.3, 0.1, INK))
end
function MARK.guild_tower(b, fine, t, top, h, out, parent, at, crest)
	for _, s in { -1, 1 } do
		b("Banner", s * 10, h * 0.6, FRONT + 0.8, 4.4, math.min(24, h * 0.55), 0.3, crest, M.Fabric)
		b("BannerPole", s * 10, h * 0.6 + math.min(24, h * 0.55) / 2 + 0.4, FRONT + 0.9, 5.4, 0.5, 0.5, BRASS, M.Metal)
		b("Buttress", s * (W / 2 - 0.4), h * 0.4, FRONT + 0.5, 2.4, h * 0.8, 2.4, C(94, 102, 122), M.Granite)
		b("Brazier", s * 6.4, 2, FRONT + 2.6, 4, 1.8, 1.8, IRON, M.Metal, UP, "rod")
		table.insert(out.glow, b("BrazierFire", s * 6.4, 4.8, FRONT + 2.6, 1.1, 1.8, 1.1, C(255, 150, 60), M.Neon, CFrame.Angles(0, rad(45), 0)))
	end
	b("Crest", 0, GROUND + 5, FRONT + 0.8, 5, 5, 0.6, BRASS, M.Metal, CFrame.Angles(0, 0, rad(45)))
	b("CrestHeart", 0, GROUND + 6, FRONT + 1.2, 3.6, 3.6, 0.4, crest, M.SmoothPlastic, CFrame.Angles(0, 0, rad(45)))
end
function MARK.holdings(b, fine, t, top, h, out)
	for i = 1, 3 do
		b("Fin", -W / 2 - 0.4 + i * W / 4 + 0.4, (h + GROUND) / 2, FRONT + 0.7, 0.7, h - GROUND, 1.4, C(206, 212, 216), M.Metal)
	end
	b("Canopy", 0, GROUND + 0.4, FRONT + 3, 14, 0.6, 6, C(206, 176, 104), M.Metal)
	for _, s in { -1, 1 } do
		b("CanopyPost", s * 6, GROUND / 2, FRONT + 5.4, 0.6, GROUND, 0.6, C(206, 176, 104), M.Metal)
	end
	-- a coin turning slowly on the roof
	table.insert(out.moving, b("Coin", 0, top + 6, 2, 0.9, 9, 9, C(206, 176, 104), M.Metal, CFrame.Angles(0, rad(90), 0), "rod"))
	b("CoinStand", 0, top + 0.8, 2, 3, 1.6, 3, INK, M.Marble)
end
function MARK.home_estate(b, fine, t, top, h, out, parent, at, crest)
	for _, s in { -1, 1 } do
		b("Column", s * 4.8, GROUND / 2 + 0.4, FRONT + 3.4, GROUND + 0.8, 1.6, 1.6, PEARL, M.Marble, UP, "rod")
		b("Hedge", s * 10.4, 1.8, FRONT + 3, 6.4, 3.6, 2.6, LEAF, M.Grass)
		b("Chimney", s * 9, top + 0.4, -6, 2.4, 7, 2.4, C(150, 92, 74), M.Brick)
		b("Banner", s * 8.4, GROUND + 6.4, FRONT + 0.6, 2.6, 7, 0.3, crest, M.Fabric)
		fine("HedgeBall", s * 13, 4.4, FRONT + 3, 2, 2, 2, LEAF, M.Grass, CFrame.Angles(rad(45), rad(45), 0))
	end
	b("Balcony", 0, GROUND + 1.2, FRONT + 2.4, 13, 1, 5, PEARL, M.Marble)
	b("BalconyRail", 0, GROUND + 3, FRONT + 4.6, 13, 0.5, 0.5, PEARL, M.Marble)
	for i = -3, 3 do
		fine("Baluster", i * 2, GROUND + 2.2, FRONT + 4.6, 0.4, 1.4, 0.4, PEARL, M.Marble)
	end
end

-- ── the same places from far away, and small in a list on a phone ───────────
-- a handful of blocks each: its roof's outline and the one thing nothing else in the street has
local TURN = CFrame.Angles(0, rad(180), 0)
local FAR_ROOF: { [string]: any } = {}
function FAR_ROOF.flat(b, k, h)
	b("Roof", 0, h + 0.7, 0, W + 0.6, 1.4, D + 0.6, k.trim)
	return h + 1.4
end
function FAR_ROOF.gable(b, k, h)
	local tone = k.trim:Lerp(INK, 0.35)
	b("Roof", 0, h + 2.9, -D / 4, W + 2, 5.8, D / 2 + 1, tone, M.Slate, nil, "wedge")
	b("Roof", 0, h + 2.9, D / 4, W + 2, 5.8, D / 2 + 1, tone, M.Slate, TURN, "wedge")
	b("Ridge", 0, h + 5.9, 0, W + 2.2, 0.7, 1.2, k.accent)
	return h + 5.4
end
function FAR_ROOF.saw(b, k, h)
	for i = -1, 1 do
		b("Saw", i * W / 3, h + 1.8, 0, D, 3.6, W / 3, k.trim, M.Metal, CFrame.Angles(0, rad(90), 0), "wedge")
	end
	return h + 3.4
end
function FAR_ROOF.arch(b, k, h)
	for i, wide in { 1, 0.8, 0.46 } do
		b("Arch", 0, h + i * 2.3 - 1.15, 0, W * wide, 2.4, D, k.wall:Lerp(PEARL, i * 0.07), M.Metal)
	end
	return h + 7
end
function FAR_ROOF.crown(b, k, h)
	b("Rampart", 0, h + 0.4, 0, W + 1.4, 1.2, D + 1.4, k.trim, M.Slate)
	for i = -1, 1 do
		b("Merlon", i * (W / 2 - 1.6), h + 2, FRONT - 0.8, 3.4, 2.4, 1.6, k.trim, M.Slate)
	end
	return h + 2.4
end
function FAR_ROOF.eaves(b, k, h)
	b("Eave", 0, h + 0.4, 0, W + 4, 1, D + 4, k.trim)
	b("Roof", 0, h + 1.8, 0, W, 2, D, INK)
	b("Ridge", 0, h + 3.6, 0, W * 0.7, 1.8, D * 0.6, INK)
	return h + 4.4
end
function FAR_ROOF.dome(b, k, h)
	b("Roof", 0, h + 0.7, 0, W + 0.6, 1.4, D + 0.6, k.trim)
	local tone = k.wall:Lerp(GLASS, 0.45)
	b("Dome", 0, h + 4, 0, 13, 6, 13, tone)
	b("Dome", 0, h + 4, 0, 13, 6, 13, tone, nil, CFrame.Angles(0, rad(45), 0))
	b("Dome", 0, h + 8, 0, 9, 3, 9, tone:Lerp(PEARL, 0.2), nil, CFrame.Angles(0, rad(22), 0))
	return h + 9
end
function FAR_ROOF.temple(b, k, h)
	b("Cornice", 0, h + 0.6, 0, W + 2, 1.2, D + 2, k.trim)
	for _, s in { -1, 1 } do
		b("Pediment", s * W / 4, h + 3.8, 0, D + 1, 5.4, W / 2, k.trim, nil, CFrame.Angles(0, rad(s * -90), 0), "wedge")
	end
	return h + 6
end
function FAR_ROOF.spire(b, k, h)
	b("Cornice", 0, h + 0.6, 0, W + 1.6, 1.2, D + 1.6, k.trim)
	b("Step", 0, h + 3, 0, W * 0.7, 3.8, D * 0.7, k.wall)
	b("Step", 0, h + 6.4, 0, W * 0.44, 3.4, D * 0.44, k.wall:Lerp(PEARL, 0.12))
	b("Mast", 0, h + 12, 0, 1.2, 9, 1.2, k.accent)
	return h + 16
end
local FAR_MARK: { [string]: any } = {}
local function awning(b, k)
	b("Awning", 0, 9.4, FRONT + 1.8, W - 1, 0.5, 4, k.accent, nil, CFrame.Angles(rad(20), 0, 0))
	for _, x in { -8.4, 0, 8.4 } do
		b("Awning", x, 9.5, FRONT + 1.8, 3.4, 0.5, 4.1, PEARL, nil, CFrame.Angles(rad(20), 0, 0))
	end
end
function FAR_MARK.cafe(b, k, t, top)
	b("Cup", 0, top + 2.8, 6, 6.4, 4.6, 6.4, PEARL)
	b("Coffee", 0, top + 5.2, 6, 5.2, 0.2, 5.2, C(96, 60, 40))
	b("Handle", 4.2, top + 2.8, 6, 2.2, 2.6, 0.9, PEARL)
	b("Saucer", 0, top + 0.4, 6, 9.4, 0.7, 9.4, k.accent)
	awning(b, k)
end
function FAR_MARK.gear_shop(b, k, t, top, h)
	b("Bottle", 9.4, h - 1.6, FRONT + 1.6, 4, 4.4, 4, C(196, 72, 78))
	b("BottleNeck", 9.4, h + 1.6, FRONT + 1.6, 1.8, 2.2, 1.8, C(214, 210, 204))
	b("Pack", -9, 1.4, FRONT + 1.6, 8, 2.8, 1.8, C(142, 98, 62))
	awning(b, k)
end
function FAR_MARK.workshop(b, k, t, top, h)
	for i = 1, t do
		b("Chimney", -9 + (i - 1) * 6, h + 4, -7, 3.2, 12, 3.2, C(92, 60, 50), M.Brick)
		b("ChimneyFire", -9 + (i - 1) * 6, h + 10.4, -7, 2.2, 0.8, 2.2, C(255, 140, 56), M.Neon)
	end
	b("AnvilTop", -1, GROUND + 5.8, FRONT + 1.2, 8, 1.5, 1.6, IRON)
	b("AnvilFoot", 0, GROUND + 4.4, FRONT + 1.2, 3.6, 2, 1.4, IRON)
end
function FAR_MARK.crystal_firm(b, k, t, top)
	b("Plinth", 0, top + 0.6, 2, 9, 2, 9, C(206, 214, 226))
	for i, q in { { 0, 11, 0 }, { 2.6, 7, -16 }, { -2.4, 8, 14 } } do
		b("GreatCrystal", q[1], top + 1.4 + q[2] / 2, 2, 2.8 - i * 0.2, q[2], 2.8 - i * 0.2, C(118, 176, 214):Lerp(PEARL, i * 0.1), nil, CFrame.Angles(0, 0, rad(q[3])) * CFrame.Angles(0, rad(45), 0))
	end
end
function FAR_MARK.clinic(b, k, t, top, h)
	b("CrossPlate", 0, h - 3.4, FRONT + 0.5, 7.4, 7.4, 0.5, PEARL)
	b("Cross", 0, h - 3.4, FRONT + 0.9, 5.6, 1.9, 0.4, GREEN)
	b("Cross", 0, h - 3.4, FRONT + 0.95, 1.9, 5.6, 0.4, GREEN)
	b("RoofGarden", 0, top + 0.8, FRONT - 2.4, W - 4, 2, 2.6, LEAF)
end
function FAR_MARK.studio(b, k, t, top)
	local mast = 8 + t * 6
	b("Mast", 0, top + mast / 2, -6, 1.6, mast, 1.6, k.accent)
	b("MastRung", 0, top + mast * 0.6, -6, 4, 0.6, 0.6, PEARL)
	b("MastLight", 0, top + mast + 0.6, -6, 1.2, 1.2, 1.2, C(255, 96, 88), M.Neon)
	b("Dish", 8, top + 3.4, 4, 6, 6, 0.7, PEARL, nil, CFrame.Angles(rad(-28), rad(20), rad(45)))
	b("Screen", 0, GROUND + 5, FRONT + 0.6, 16, 6, 0.6, INK)
	b("ScreenPicture", 0, GROUND + 5, FRONT + 0.95, 15.2, 5.2, 0.1, C(92, 124, 176))
end
function FAR_MARK.warehouse(b, k, t, top, h)
	for _, s in { -1, 1 } do
		b("Shutter", s * 8, 4.6, FRONT + 0.5, 9, 8.4, 0.4, STEEL)
	end
	b("Crate", 10.4, 1.8, FRONT + 2.6, 3.4, 3.4, 3.4, WOOD)
	b("Crate", 6.6, 1.8, FRONT + 2.6, 3.4, 3.4, 3.4, C(152, 112, 72))
	b("HoistBeam", -9, h - 1.4, FRONT + 2.4, 1, 1, 6, k.accent)
end
function FAR_MARK.refinery(b, k, t, top, h)
	for i = 1, math.min(3, t) do
		local x = -9 + (i - 1) * 9
		b("Vat", x, top + 3.4, -4, 6.6, 7, 6.6, STEEL, M.Metal)
		b("Pipe", x, (h + GROUND) / 2 + 0.8, FRONT + 0.9, 1.4, h - GROUND + 1.6, 1.4, k.trim)
	end
	if t >= 4 then
		b("RoyalCrystal", 0, top + 11, -4, 3.4, 9, 3.4, k.accent, nil, CFrame.Angles(0, rad(45), 0))
	end
end
function FAR_MARK.private_gate(b, k, t, top)
	local r = 6 + t
	local y = top + 1.4 + r * 0.55
	for i = 0, 4 do
		local a = rad(-10 + i * 50)
		b("RingStone", math.cos(a) * r, y + math.sin(a) * r, 2, 2.6, r * 0.9, 2.6, C(120, 122, 134), M.Slate, CFrame.Angles(0, 0, a))
	end
	b("GateLight", 0, y, 2, r * 1.3, r * 1.3, 0.4, C(64, 96, 168), nil, CFrame.Angles(0, 0, rad(45)))
	b("GateCore", 0, y, 2.2, r * 0.7, r * 0.7, 0.4, C(150, 190, 250), M.Neon, CFrame.Angles(0, 0, rad(45)))
end
function FAR_MARK.aircraft(b, k, t, top)
	local y = top + 1.4
	b("Pad", 0, y - 0.8, 0, 20, 0.6, 14, k.trim)
	if t == 1 then
		b("Body", 0, y + 2.4, 0, 8, 3.8, 3.6, k.accent)
		b("Tail", -6.8, y + 3.2, 0, 7, 1.1, 1, k.accent)
		b("Rotor", 0, y + 5, 0, 15, 0.3, 1.2, IRON)
	else
		b("Body", 1, y + 2.4, 0, 19, 2.8, 2.8, PEARL)
		b("Wing", -1, y + 1.8, 0, 3.8, 0.4, 20, C(206, 210, 214))
		b("TailFin", -7.4, y + 5, 0, 2.8, 4.4, 0.5, k.accent)
	end
end
function FAR_MARK.island(b, k, t, top, h)
	local lh = 12 + t * 7
	b("LightTower", 9, h + lh / 2 - 2, -8, 5.6, lh, 5.6, PEARL)
	b("LightBand", 9, h + lh * 0.4, -8, 6, 3, 6, k.accent)
	b("LightRoom", 9, h + lh - 0.8, -8, 4, 2.6, 4, C(255, 224, 160), M.Neon)
	b("LightRoof", 9, h + lh + 0.9, -8, 5.4, 1, 5.4, INK)
	b("Boat", -9, 1.5, FRONT + 2.6, 9, 1.8, 3.2, k.trim)
end
function FAR_MARK.guards(b, k, t, top, h)
	b("Watch", -9, h + 5, -7, 8, 12, 8, k.wall, M.Slate)
	b("WatchTop", -9, h + 11.6, -7, 9.6, 1.6, 9.6, k.trim, M.Slate)
	b("WatchLamp", -9, h + 8, -2.8, 4.4, 2, 0.3, WARM, M.Neon)
	b("Shield", 0, GROUND + 8.2, FRONT + 0.8, 5.6, 4.4, 0.7, k.accent)
	b("Shield", 0, GROUND + 5.7, FRONT + 0.8, 4, 4, 0.7, k.accent, nil, CFrame.Angles(0, 0, rad(45)))
	b("ShieldBar", 0, GROUND + 7, FRONT + 1.25, 0.9, 6, 0.3, BRASS)
end
function FAR_MARK.training_hall(b, k, t, top, h)
	b("PorchRoof", 0, GROUND + 0.8, FRONT + 2.4, 15, 1.2, 6, k.trim)
	for _, s in { -1, 1 } do
		b("Pillar", s * 6.4, GROUND / 2, FRONT + 4.4, 1.4, GROUND, 1.4, k.accent)
		b("Drum", s * 10.4, 3.4, FRONT + 2, 4.2, 4.2, 2.4, k.accent)
	end
	if t >= 2 then
		b("MidEave", 0, h * 0.62, 0, W + 3.4, 1, D + 3.4, k.trim)
	end
end
function FAR_MARK.lab(b, k, t, top, h)
	b("Telescope", 0, top + 1, 6, 2.4, 2.4, 10, k.trim, nil, CFrame.Angles(rad(38), 0, 0))
	for _, s in { -1, 1 } do
		b("GlassTube", s * 11.4, h * 0.55, FRONT + 0.8, 2, h * 0.7, 2, k.accent)
		b("TubeLight", s * 11.4, h * 0.4, FRONT + 1.2, 1.4, 2, 1.6, C(196, 180, 250), M.Neon)
	end
end
function FAR_MARK.academy(b, k, t, top, h)
	for _, x in { -12, -4.6, 4.6, 12 } do
		b("Column", x, h / 2, FRONT + 2, 1.9, h, 1.9, PEARL)
	end
	b("Porch", 0, h + 0.46, FRONT + 1.4, W + 2, 1.6, 4, PEARL)
	b("Belfry", 0, top + 2, -4, 7, 8, 7, k.wall)
	b("BelfryRoof", 0, top + 6.6, -4, 8.4, 1.4, 8.4, k.accent)
end
function FAR_MARK.guild_tower(b, k, t, top, h, crest)
	for _, s in { -1, 1 } do
		b("Banner", s * 10, h * 0.6, FRONT + 0.8, 4.4, math.min(24, h * 0.55), 0.3, crest)
	end
	b("Crest", 0, GROUND + 5, FRONT + 0.8, 5, 5, 0.6, BRASS, nil, CFrame.Angles(0, 0, rad(45)))
	b("CrestHeart", 0, GROUND + 6, FRONT + 1.2, 3.6, 3.6, 0.4, crest, nil, CFrame.Angles(0, 0, rad(45)))
end
function FAR_MARK.holdings(b, k, t, top, h)
	for i = 1, 3 do
		b("Fin", -W / 2 + i * W / 4, (h + GROUND) / 2, FRONT + 0.7, 0.9, h - GROUND, 1.4, k.trim)
	end
	b("Canopy", 0, GROUND + 0.4, FRONT + 3, 14, 0.8, 6, k.accent)
	b("Coin", 0, top + 6, 2, 8, 8, 0.9, k.accent, nil, CFrame.Angles(0, rad(20), 0))
	b("Coin", 0, top + 6, 2, 8, 8, 0.9, k.accent, nil, CFrame.Angles(0, rad(20), 0) * CFrame.Angles(0, 0, rad(45)))
end
function FAR_MARK.home_estate(b, k, t, top)
	for _, s in { -1, 1 } do
		b("Column", s * 4.8, GROUND / 2 + 0.4, FRONT + 3.4, 1.7, GROUND + 0.8, 1.7, PEARL)
		b("Hedge", s * 10.4, 1.8, FRONT + 3, 6.4, 3.6, 2.6, LEAF)
	end
	b("Balcony", 0, GROUND + 1.2, FRONT + 2.4, 13, 1, 5, PEARL)
end

-- ── scaffolding: a place being built or made bigger ─────────────────────────
local function scaffold(b, fine, h: number, w: number?, d: number?)
	local W, D = w or W, d or D
	local FRONT = D / 2 + (if w then 1.2 else 0) -- (clear of what stands on a small shop's step)
	local top = h + 3
	for i = 0, 4 do
		b("ScaffoldPole", -W / 2 - 1 + i * (W + 2) / 4, top / 2, FRONT + 3.2, 0.4, top, 0.4, C(206, 164, 60), M.Metal)
	end
	for y = 7, top, 8 do
		b("ScaffoldDeck", 0, y, FRONT + 2.2, W + 3, 0.4, 2.6, WOOD, M.WoodPlanks)
		b("ScaffoldRail", 0, y + 2.4, FRONT + 3.3, W + 3, 0.3, 0.3, C(206, 164, 60), M.Metal)
	end
	b("Sheet", -W * 0.24, h * 0.62, FRONT + 3.5, W * 0.46, h * 0.5, 0.14, C(96, 142, 160), M.Fabric)
	b("CraneMast", W / 2 - 3, h + 8, -D / 2 + 4, 1.4, 18, 1.4, C(206, 164, 60), M.Metal)
	b("CraneArm", W / 2 - 9, h + 16.6, -D / 2 + 4, 20, 1.2, 1.2, C(206, 164, 60), M.Metal)
	b("CraneRope", W / 2 - 16, h + 12, -D / 2 + 4, 0.16, 8, 0.16, IRON, M.Metal)
	b("CraneLoad", W / 2 - 16, h + 7.6, -D / 2 + 4, 4, 1, 1.6, WOOD, M.Wood)
end

-- ── the corner shop ─────────────────────────────────────────────────────────
-- narrow and deep, a flat over it: glass from wall to wall with the shelves behind it, three stripes and
-- a lit name, a sign out over the step, crates of fruit. A floor and more on the roof with every tier
local FRUIT = { C(226, 142, 62), C(190, 72, 62), C(120, 158, 78), C(232, 200, 104) }
local function cornerShop(b, fine, k, t: number, h: number, o: any, out: any)
	local w, d = PlaceLook.sizeOf("corner_shop")
	local f, far = d / 2, o.detail == "far"
	local name = tostring(o.name or "")
	b("StreetFloor", 0, 5, 0, w, 10, d, k.wall, k.mat)
	b("Body", 0, (h + 10) / 2, -0.3, w - 0.6, h - 10, d - 0.6, k.wall:Lerp(PEARL, 0.5), M.Concrete)
	b("Shopfront", 0, 4.3, f + 0.1, w - 1.6, 7.4, 0.3, WARM:Lerp(GLASS, 0.35), if far then nil else M.Glass)
	-- the name, lit, over three stripes
	local sign = b("Sign", 0, 10.9, f + 0.7, w + 0.4, 1.9, 1.2, INK)
	for i, tone in { k.accent, k.trim, C(74, 128, 124) } do
		b("SignStripe", 0, 9.9 - i * 0.26, f + 0.75, w + 0.4, 0.26, 1.3, tone)
	end
	-- the sign out over the step: you see it from both ends of the court
	b("BladeSign", w / 2 - 1, 13.6, f + 1.7, 0.5, 3.6, 2.6, k.accent)
	b("Tank", -w / 2 + 3.2, h + 2.6, -f + 4, 3.6, 3.4, 3.6, C(86, 138, 176), nil, if far then nil else UP, if far then nil else "rod")
	b("RoofEdge", 0, h + 0.4, -0.3, w + 0.2, 0.8, d + 0.2, k.trim)
	if far then
		b("Awning", 0, 7.6, f + 2, w, 0.3, 3, k.accent)
		for i = 1, t do
			b("Windows", 0, 7.4 + i * 6, f - 0.5, w - 4, 2.8, 0.3, GLASS)
		end
		return
	end
	table.insert(out.glow, sign)
	words(sign, Enum.NormalId.Back, name, PEARL, 150)
	local blade = b("BladeLight", w / 2 - 1, 13.6, f + 1.7, 0.56, 3, 2, k.trim)
	-- (toward the court: on its other side a wall stands a few studs off)
	words(blade, Enum.NormalId.Left, "24H", C(188, 74, 52), 110)
	b("BladeArm", w / 2 - 1, 15, f + 0.5, 0.3, 0.3, 2.6, IRON, M.Metal)
	-- behind the glass: shelves with goods in runs of colour, and the light over them
	for row = 0, 2 do
		for s = -1, 1, 2 do
			b("Goods", s * 4.5, 2 + row * 1.9, f + 0.28, 3.2, 1, 0.1, ({ C(206, 96, 74), C(84, 140, 168), C(222, 180, 90), C(116, 154, 92) })[(row + (s + 1) // 2 * 2) % 4 + 1])
			fine("GoodsShelf", s * 4.5, 1.35 + row * 1.9, f + 0.3, 3.6, 0.16, 0.14, IRON)
		end
	end
	for _, x in { -w / 2 + 0.7, -2.7, 2.7, w / 2 - 0.7 } do
		b("Mullion", x, 4.4, f + 0.3, 0.4, 7.8, 0.5, k.trim, M.Metal)
	end
	-- the door, in the middle like every other place's
	for _, s in { -1, 1 } do
		b("DoorLeaf", s * 1.25, 4, f + 0.42, 2.2, 7.2, 0.2, C(176, 206, 214), M.Glass)
		fine("DoorBar", s * 1.25, 3.6, f + 0.6, 1.8, 0.3, 0.2, BRASS, M.Metal)
		fine("DoorSticker", s * 1.25, 5.8, f + 0.56, 1, 0.8, 0.06, if s < 0 then k.accent else PEARL)
	end
	b("Doorstep", 0, 0.3, f + 1.4, 7, 0.6, 2.6, STONE, M.Concrete)
	for i = 0, 6 do
		b("Awning", -w / 2 + 1 + i * 2, 7.7, f + 1.9, 2, 0.22, 3.2, if i % 2 == 0 then k.accent else k.trim, M.Fabric, CFrame.Angles(rad(16), 0, 0))
	end
	-- the step: fruit in crates, umbrellas in a tub, later a fridge and a table under a parasol
	for i = 0, 1 do
		b("CrateStand", -5.2, 0.9 + i * 0.9, f + 2.3 - i * 1.1, 3.4, 1.8 + i * 0.4, 1.2, WOOD, M.WoodPlanks)
		for j = -1, 1 do
			b("Fruit", -5.2 + j * 1.05, 2 + i * 1.1, f + 2.3 - i * 1.1, 0.95, 0.5, 1, FRUIT[(i + j + 1) % 4 + 1])
		end
	end
	if t == 1 then
		b("Tub", 5, 0.9, f + 1.8, 1.4, 1.8, 1.4, IRON, M.Metal)
		for i = -1, 1 do
			fine("Umbrella", 5 + i * 0.35, 2.5, f + 1.8, 0.25, 2.6, 0.25, ({ k.accent, C(74, 98, 140), C(222, 180, 90) })[i + 2], M.Fabric, CFrame.Angles(0, 0, rad(i * -8)))
		end
	else
		b("IceChest", 5, 1.3, f + 2, 3.2, 2.6, 1.9, PEARL)
		b("IceChestLid", 5, 2.7, f + 2, 3.2, 0.2, 1.9, C(150, 190, 206), M.Glass)
		b("IceStripe", 5, 1.5, f + 2.98, 3.2, 0.7, 0.06, k.accent)
	end
	-- the flat over the shop, and one more for each tier
	for i = 1, t do
		local y = 6.8 + i * 6
		for s = -1, 1, 2 do
			local lit = (i + (s + 1) // 2) % 2 == 0
			b("UpperFrame", s * 3.6 - 0.6, y, f - 0.5, 3.8, 3.4, 0.4, k.trim)
			local pane = b("UpperWindow", s * 3.6 - 0.6, y, f - 0.3, 3.2, 2.8, 0.2, if lit then WARM:Lerp(GLASS, 0.3) else GLASS, M.Glass)
			if lit then
				table.insert(out.glow, pane)
			end
			fine("UpperBar", s * 3.6 - 0.6, y, f - 0.16, 0.2, 2.8, 0.1, k.trim)
			fine("WindowBox", s * 3.6 - 0.6, y - 2, f + 0.1, 3.4, 0.7, 0.9, LEAF, M.Grass)
		end
		if i > 1 then
			b("Belt", 0, y - 3.2, -0.3, w - 0.2, 0.5, d - 0.2, k.trim)
			-- (a balcony with somebody's washing on it)
			b("Balcony", if i == 2 then -4 else 3, y - 2.6, f + 0.7, 4.8, 0.4, 2, k.trim, M.Concrete)
			b("BalconyRail", if i == 2 then -4 else 3, y - 1.4, f + 1.6, 4.8, 2, 0.2, IRON, M.Metal)
			for j = -1, 1 do
				fine("Washing", (if i == 2 then -4 else 3) + j * 1.3, y + 0.5, f + 1.4, 1, 1.6, 0.1, ({ PEARL, C(84, 140, 168), k.accent })[j + 2], M.Fabric)
			end
		end
	end
	fine("AirCon", -w / 2 + 1.6, h - 2, f + 0.3, 1.9, 1.5, 1.2, STEEL, M.Metal)
	-- the roof: a water tank and a line of pots; then a garden; then a market's own lights
	b("TankFoot", -w / 2 + 3.2, h + 0.9, -f + 4, 3, 0.6, 3, IRON, M.Metal)
	for i = 0, 3 do
		fine("RoofPot", 1 + i * 1.4, h + 1.3, f - 2, 0.9, 1, 0.9, C(168, 104, 74), M.Slate)
		fine("RoofPlant", 1 + i * 1.4, h + 2.1, f - 2, 0.9, 0.9, 0.9, LEAF, M.Grass)
	end
	if t >= 2 then
		b("RoofShade", 2.6, h + 4.6, -2, 7.4, 0.3, 7, k.accent, M.Fabric)
		for _, x in { -0.8, 6 } do
			for _, z in { -5, 1 } do
				b("ShadePost", x, h + 2.6, z, 0.3, 4, 0.3, WOOD, M.Wood)
			end
		end
		b("RoofTable", 2.6, h + 2, -2, 4, 0.3, 2.4, WOOD, M.Wood)
		b("RoofTableFoot", 2.6, h + 1.2, -2, 0.5, 1.6, 0.5, WOOD_LO, M.Wood)
		fine("RoofBench", 2.6, h + 1.5, 0.2, 4, 0.3, 1, WOOD_LO, M.Wood)
		fine("RoofBenchFoot", 2.6, h + 0.9, 0.2, 3, 1, 0.5, WOOD_LO, M.Wood)
	end
	if t >= 3 then
		b("LampLine", 0, h + 5, f - 1, w, 0.12, 0.12, IRON, M.Metal)
		for i = -2, 2 do
			table.insert(out.glow, b("MarketLamp", i * 3, h + 4.4, f - 1, 0.9, 1.1, 0.9, WARM, M.Neon))
		end
		for _, s in { -1, 1 } do
			b("LampPost", s * (w / 2 - 0.4), h + 2.8, f - 1, 0.3, 4.6, 0.3, IRON, M.Metal)
		end
		b("GiltLine", 0, 12, f + 0.8, w + 0.5, 0.25, 1.3, BRASS, M.Metal)
	end
	if o.sale then
		-- (still the old owner's: the card in his window)
		local card = b("ForSale", -4.5, 4.6, f + 0.62, 3.6, 4.2, 0.12, PEARL)
		b("ForSaleFrame", -4.5, 4.6, f + 0.55, 3.9, 4.5, 0.12, WOOD_LO, M.Wood)
		words(card, Enum.NormalId.Back, o.sale, INK, 80)
	else
		b("PlateCrest", -2.7, 6.9, f + 0.62, 0.8, 0.8, 0.14, o.crest or k.accent, nil, CFrame.Angles(0, 0, rad(45)))
		if o.owner then
			words(b("Plate", -2.7, 4.4, f + 0.6, 1.5, 0.9, 0.12, BRASS, M.Metal), Enum.NormalId.Back, tostring(o.owner), INK, 40)
		end
	end
end

-- ── the whole place ─────────────────────────────────────────────────────────
-- WHAT STOPS YOUR CAMERA. The server's block is unseen, and Roblox's camera looks straight through what is unseen: come
-- out of a door and it stood inside the house behind you. So what is drawn upright where that block stands (its walls,
-- its door, no more than a step before it) is solid for the camera; nothing further out is, so there is nothing new
-- to walk into. blocks: { { x, z, w, h, d } }, as the server's
PlaceLook.STEP = 3
function PlaceLook.hold(model: Instance, at: CFrame, blocks: { any })
	for _, p in model:GetDescendants() do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block and p.Transparency < 0.1 and p.Size.Y >= 5 and math.max(p.Size.X, p.Size.Z) >= 3 then
			local cf = at:ToObjectSpace(p.CFrame)
			if cf.UpVector.Y > 0.99 then
				local l, r, s = cf.Position, cf.RightVector, p.Size
				local w, d = (math.abs(r.X) * s.X + math.abs(r.Z) * s.Z) / 2, (math.abs(r.Z) * s.X + math.abs(r.X) * s.Z) / 2
				for _, q in blocks do
					if math.abs(l.X - q[1]) + w <= q[3] / 2 + PlaceLook.STEP and math.abs(l.Z - q[2]) + d <= q[5] / 2 + PlaceLook.STEP then
						p.CanCollide, p.CanQuery = true, true
						break
					end
				end
			end
		end
	end
end

function PlaceLook.outside(parent: Instance?, at: CFrame, id: string, tier: number?, opts: any?): any
	local o = opts or {}
	local k = KINDS[id] or KINDS.cafe
	local t = math.clamp(math.floor(tonumber(tier) or 1), 1, #k.h)
	local h = k.h[t]
	local detail = o.detail or "full"
	local crest = o.crest or k.accent
	local model = Instance.new("Model")
	model.Name = "OwnPlace"
	model:SetAttribute("Place", id)
	model:SetAttribute("Tier", t)
	local b, fine = pen(model, at, detail)
	local out: any = { model = model, moving = {}, glow = {}, lite = detail ~= "full", height = h }
	if id == "corner_shop" then
		cornerShop(b, fine, k, t, h, { detail = detail, name = o.name, owner = o.owner, crest = crest, sale = o.sale }, out)
		if o.works then
			if detail == "far" then
				b("Sheet", 0, h * 0.7, FRONT - 3, 14, h * 0.5, 0.3, C(96, 142, 160))
			else
				scaffold(b, fine, h, PlaceLook.sizeOf(id))
			end
		end
		if detail ~= "far" then
			local w, d = PlaceLook.sizeOf(id)
			PlaceLook.hold(model, at, { { 0, 0, w, PlaceLook.SOLID, d } })
		end
		model.Parent = parent
		return out
	end
	if detail == "far" then
		b("Body", 0, h / 2, 0, W, h, D, k.wall, if k.mat == M.Glass then M.SmoothPlastic else k.mat)
		b("Shopfront", 0, 5, FRONT + 0.2, W - 4, 8, 0.4, if k.gate then k.trim else WARM:Lerp(NIGHT_GLASS, 0.55))
		b("Sign", 0, GROUND + 0.6, FRONT + 0.4, W - 6, 2.2, 0.6, k.accent)
		for i = 1, if h - GROUND > 18 then 2 elseif h - GROUND > 9 then 1 else 0 do
			b("Windows", 0, GROUND + (h - GROUND) * (if i == 1 then 0.42 else 0.74), FRONT + 0.15, W - 5, 3.4, 0.3, GLASS)
		end
		local top = (FAR_ROOF[k.roof] or FAR_ROOF.flat)(b, k, h)
		if FAR_MARK[id] then
			FAR_MARK[id](b, k, t, top, h, crest)
		end
		if o.works then
			b("Sheet", 0, h * 0.6, FRONT + 1.4, W, h * 0.6, 0.3, C(96, 142, 160))
		end
		model.Parent = parent
		return out
	end

	-- the walls: the street floor a little out from the rest, a plinth, corner stones
	b("Plinth", 0, 0.7, 0, W + 0.6, 1.4, D + 0.6, k.trim:Lerp(INK, 0.4), M.Slate)
	b("StreetFloor", 0, GROUND / 2, 0, W, GROUND, D, k.wall, k.mat)
	b("Body", 0, (h + GROUND) / 2, 0, W - 1, h - GROUND, D - 1, if k.mat == M.Glass then k.wall else k.wall:Lerp(PEARL, 0.06), k.mat)
	b("Belt", 0, GROUND, 0, W - 0.1, 0.8, D + 0.8, k.trim)
	for _, s in { -1, 1 } do
		b("Corner", s * (W / 2 - 0.95), h / 2, FRONT - 0.4, 1.8, h, 1.8, k.trim)
		fine("Corner", s * (W / 2 - 0.95), h / 2, -FRONT + 0.4, 1.8, h, 1.8, k.trim)
	end
	-- the door: always in the middle, always the same size
	b("DoorFrame", 0, 4.8, FRONT + 0.2, 8.4, 9.6, 0.8, k.trim)
	b("DoorDark", 0, 4.4, FRONT + 0.5, 6.6, 8.6, 0.4, INK)
	for _, s in { -1, 1 } do
		b("DoorLeaf", s * 1.6, 4.3, FRONT + 0.75, 3, 8.2, 0.3, k.accent:Lerp(WOOD_LO, 0.45), M.Wood)
		b("DoorGlass", s * 1.6, 5.9, FRONT + 0.95, 1.9, 3.4, 0.1, WARM:Lerp(GLASS, 0.35), M.Glass)
		fine("DoorHandle", s * 0.5, 4, FRONT + 1, 0.25, 1.4, 0.25, BRASS, M.Metal)
	end
	b("Doorstep", 0, 0.35, FRONT + 1.4, 9, 0.7, 2.6, STONE, M.Concrete)
	-- the street windows, or roller gates for the places that load
	for _, s in { -1, 1 } do
		local x = s * 8.9
		if k.gate then
			b("Shutter", x, 4.4, FRONT + 0.3, 7, 8, 0.4, STEEL:Lerp(k.trim, 0.3), M.DiamondPlate)
			for i = 1, 4 do
				fine("ShutterLine", x, 0.6 + i * 1.6, FRONT + 0.54, 7, 0.2, 0.1, INK)
			end
			b("ShutterStripe", x, 8.8, FRONT + 0.5, 7.4, 0.7, 0.5, k.accent)
		else
			b("WindowFrame", x, 5.2, FRONT + 0.15, 7.8, 6.8, 0.6, k.trim)
			local pane = b("ShopWindow", x, 5.2, FRONT + 0.4, 7, 6, 0.3, WARM:Lerp(GLASS, 0.5), M.Glass)
			table.insert(out.glow, pane)
			fine("Mullion", x, 5.2, FRONT + 0.6, 0.3, 6, 0.2, k.trim)
			fine("Sill", x, 1.9, FRONT + 0.8, 8, 0.4, 1.4, k.trim)
			fine("WindowBox", x, 2.5, FRONT + 1, 6.6, 0.8, 1, LEAF, M.Grass)
		end
		if k.awning then
			for i = 0, 3 do
				b("Awning", x - 3 + i * 2, 9.2, FRONT + 1.8, 2, 0.3, 3.8, if i % 2 == 0 then k.accent else PEARL, M.Fabric, CFrame.Angles(rad(20), 0, 0))
			end
		end
		-- a lamp each side of the door
		b("LampArm", s * 4.9, 7.6, FRONT + 0.7, 0.3, 0.3, 1.6, IRON, M.Metal)
		table.insert(out.glow, b("DoorLamp", s * 4.9, 6.9, FRONT + 1.4, 0.8, 1.2, 0.8, WARM, M.Neon))
	end
	-- the sign
	-- (in front of whatever stands before the wall there: nobody's name is behind a column)
	local sy, sz, sw = GROUND + 1.9, FRONT + 0.7, W - 5
	if id == "academy" then
		sy, sz = h + 0.4, FRONT + 3.6
	elseif id == "training_hall" then
		sy, sz, sw = GROUND + 2.7, FRONT + 4.8, 14
	elseif id == "home_estate" then
		sy, sz, sw = GROUND + 1.2, FRONT + 5.1, 13
	end
	-- (over the wall it is as deep as what stands on that wall: pipes, fins and a crest used to cross the name)
	local onWall = sz < FRONT + 1
	local sign = b("Sign", 0, sy, sz, sw, 2.6, if onWall then 1.9 else 0.7, k.accent:Lerp(INK, 0.55))
	b("SignRim", 0, sy - 1.4, sz + 0.1, sw + 0.6, 0.35, if onWall then 2.1 else 0.9, k.trim)
	words(sign, Enum.NormalId.Back, tostring(o.name or ""), PEARL, 170)
	-- the floors above
	local y = GROUND + 6.6
	local floor = 0
	while y < h - 2 do
		floor += 1
		if floor > 7 then
			break
		end
		local step = if h - GROUND > 46 then 8 else 6.4
		if k.mat == M.Glass then
			b("WindowBand", 0, y, FRONT - 0.3, W - 2.6, 3.6, 0.5, NIGHT_GLASS:Lerp(GLASS, floor % 2 * 0.5), M.Glass)
			fine("FloorLine", 0, y + 2.6, FRONT - 0.1, W - 1.4, 0.4, 0.8, k.trim, M.Metal)
		else
			for i = -1, 1 do
				local lit = (floor + i + t) % 3 == 0
				local x = i * 8
				b("UpperFrame", x, y, FRONT - 0.35, 5, 4.4, 0.5, k.trim)
				local pane = b("UpperWindow", x, y, FRONT - 0.1, 4.2, 3.6, 0.3, if lit then WARM:Lerp(GLASS, 0.3) else GLASS, M.Glass)
				if lit then
					table.insert(out.glow, pane)
				end
				fine("UpperBar", x, y, FRONT + 0.1, 0.25, 3.6, 0.1, k.trim)
				fine("UpperSill", x, y - 2.3, FRONT + 0.1, 5.4, 0.4, 0.9, k.trim)
			end
		end
		y += step
	end
	-- the roof, and what this kind of place has on it
	local top = (ROOFS[k.roof] or ROOFS.flat)(b, fine, k, W - 1, D - 1, h)
	if MARK[id] then
		MARK[id](b, fine, t, top, h, out, model, at, crest)
	end
	-- finer with every tier: a crest over the door, gilt lines, trees in tubs
	if t >= 2 then
		b("GiltLine", 0, h - 0.5, FRONT - 0.2, W - 2, 0.35, 0.5, if t >= 3 then BRASS else k.trim, M.Metal)
		for _, s in { -1, 1 } do
			fine("Tub", s * 12.6, 1.2, FRONT + 1.6, 2.2, 2.4, 2.2, if t >= 3 then BRASS else STONE, M.Slate)
			fine("TubTree", s * 12.6, 4, FRONT + 1.6, 2, 3.4, 2, LEAF, M.Grass, CFrame.Angles(0, rad(45), 0))
		end
	end
	-- the owner's plate by the door
	-- (on the lintel: beside the door it hung in the air before the window, behind whatever stands on the step)
	local plate = b("Plate", 0, 9.14, FRONT + 0.68, 5.4, 0.86, 0.2, BRASS, M.Metal)
	b("PlateCrest", -3.4, 9.14, FRONT + 0.68, 0.56, 0.56, 0.2, crest, M.SmoothPlastic, CFrame.Angles(0, 0, rad(45)))
	if o.owner then
		words(plate, Enum.NormalId.Back, tostring(o.owner), INK, 40)
	end
	if o.works then
		scaffold(b, fine, h)
	end
	do
		local w, d = PlaceLook.sizeOf(id)
		PlaceLook.hold(model, at, { { 0, 0, w, PlaceLook.SOLID, d } })
	end
	model.Parent = parent
	return out
end

-- nobody has built here yet: painted boards all round, under a cloth, and a sign that says what and how much
function PlaceLook.fence(parent: Instance?, at: CFrame, opts: any?): Model
	local o = opts or {}
	if o.id == "corner_shop" then
		-- (no boards round this one: old Min still runs it)
		return PlaceLook.outside(parent, at, o.id, 1, { detail = o.detail, name = "MIN'S 24H", sale = o.text }).model
	end
	local model = Instance.new("Model")
	model.Name = "OwnPlace"
	model:SetAttribute("Place", o.id)
	local b, fine = pen(model, at, o.detail or "full")
	local S = PlaceLook.SOLID
	b("Hoarding", 0, S / 2, 0, W, S, D, C(74, 92, 98), M.WoodPlanks)
	b("HoardingCap", 0, S + 0.2, 0, W + 0.6, 0.5, D + 0.6, C(190, 160, 88), M.Wood)
	if (o.detail or "full") ~= "far" then
		for i = -3, 3 do
			b("Board", i * 4, S / 2, FRONT + 0.1, 0.3, S, 0.3, C(56, 72, 78), M.Wood)
		end
		b("Stripe", 0, 1.3, FRONT + 0.2, W, 1.2, 0.3, C(190, 160, 88))
		local sign = b("ForSale", 0, 7.4, FRONT + 0.5, 17, 6.6, 0.4, PEARL)
		b("ForSaleFrame", 0, 7.4, FRONT + 0.35, 17.8, 7.4, 0.4, WOOD_LO, M.Wood)
		words(sign, Enum.NormalId.Back, tostring(o.text or "FOR SALE"), INK, 120)
		fine("Lamp", 0, 11.8, FRONT + 0.9, 3, 0.4, 2, IRON, M.Metal)
		for _, s in { -1, 1 } do
			fine("Pile", s * 10.6, 0.9, FRONT + 2, 4.4, 1.8, 2, WOOD, M.WoodPlanks)
		end
	end
	model.Parent = parent
	return model
end

-- the server's side, the same for everyone: a block to walk round, and a door to knock on
function PlaceLook.solid(parent: Instance, at: CFrame, id: string): (Part, Part)
	local mass = Instance.new("Part")
	mass.Name = "Mass"
	mass.Anchored, mass.CanTouch = true, false
	mass.Transparency = 1
	mass.CastShadow = false
	local w, d = PlaceLook.sizeOf(id)
	mass.Size = V(w, PlaceLook.SOLID, d)
	mass.CFrame = at * CFrame.new(0, PlaceLook.SOLID / 2, 0)
	mass.Color = (KINDS[id] or KINDS.cafe).wall
	mass.Parent = parent
	local door = Instance.new("Part")
	door.Name = "PlaceDoor"
	door.Anchored, door.CanCollide, door.CanTouch, door.CanQuery = true, false, false, false
	door.Transparency = 1
	door.Size = V(6, 7, 1)
	door.CFrame = at * CFrame.new(0, 3.8, d / 2 + 0.8)
	door.Parent = parent
	return mass, door
end
-- where you stand when you come out: in front of the door, the street before you
function PlaceLook.street(at: CFrame, id: string?): CFrame
	local _, d = PlaceLook.sizeOf(id)
	return at * CFrame.new(0, 3, d / 2 + 5) * CFrame.Angles(0, math.pi, 0)
end

PlaceLook.triangles = ForgePlace.triangles
return PlaceLook
