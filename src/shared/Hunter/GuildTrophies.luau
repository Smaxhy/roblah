--[[
	WHAT A GUILD HUNTS, ON ITS WALL (BitLeveling, shared): one piece for each kind of Gate a guild is known
	for (Games/BitLeveling/Guilds.THEMES), hung in its hall (Hunter/GuildPlace: BUILD.hall).

		GuildTrophies.hang(pen, theme, wood, metal) -> board?    pen: PlaceInside.pen of a spot against a
			wall (the wall behind it, the room on its -Z), 6 wide; the middle of it at eye height
		GuildTrophies.NAMES[theme]                               the words on its plate

	Plain parts like the rest of the furniture; nothing collides. A piece is under 420 triangles.
]]

local PlaceLook = require(script.Parent:WaitForChild("PlaceLook")) :: any

local C, M = Color3.fromRGB, Enum.Material
local rad = math.rad
local BALL, ROD = Enum.PartType.Ball, Enum.PartType.Cylinder
local INK, BONE, IRON, STEEL, BRASS = C(34, 36, 44), C(232, 224, 204), C(66, 70, 78), C(168, 176, 188), C(206, 170, 98)
local Y = 6.3 -- the middle of a piece

local GuildTrophies = {}
GuildTrophies.NAMES = {
	strange = "STRANGE PLACES", demons = "DEMONS", undead = "THE UNDEAD", frost = "ICE", fire = "FIRE", fliers = "WINGS", water = "DEEP WATER",
	insects = "INSECTS", mines = "MINES", vermin = "GOBLINS", orcs = "ORCS", beasts = "BEASTS", elves = "OLD FORESTS",
}

local function roll(degrees: number): CFrame
	return CFrame.Angles(0, 0, rad(degrees))
end
-- (a rod lies along its X: this stands it up, leaning by `lean`)
local function up(lean: number?): CFrame
	return CFrame.Angles(0, 0, rad(90 + (lean or 0)))
end

local MAKE: { [string]: (any) -> () } = {}

function MAKE.beasts(b)
	local fur, dark = C(116, 104, 96), C(74, 66, 62)
	b("Ruff", 0, Y, -0.55, 3.5, 3.6, 0.7, dark, M.Fabric, false, roll(45))
	b("Ruff", 0, Y, -0.65, 3.4, 3.4, 0.7, fur, M.Fabric)
	b("WolfHead", 0, Y + 0.25, -1.25, 1.9, 1.8, 1.3, fur, M.Fabric)
	b("WolfSnout", 0, Y - 0.2, -2.3, 1, 0.85, 1.3, C(150, 138, 126), M.Fabric)
	b("WolfJaw", 0, Y - 0.85, -2.05, 0.8, 0.35, 1, dark, M.Fabric)
	b("WolfNose", 0, Y + 0.1, -2.98, 0.45, 0.35, 0.2, INK)
	for _, s in { -1, 1 } do
		b("WolfEar", s * 0.72, Y + 1.45, -1.15, 0.7, 0.95, 0.3, dark, M.Fabric, false, roll(s * -14))
		b("WolfEye", s * 0.52, Y + 0.5, -1.92, 0.36, 0.2, 0.08, C(255, 196, 84), M.Neon, false, roll(s * 16))
		b("WolfFang", s * 0.3, Y - 0.72, -2.75, 0.16, 0.45, 0.16, BONE)
	end
end
function MAKE.orcs(b)
	local iron, skin = C(92, 98, 90), C(74, 84, 66)
	for _, s in { -1, 1 } do
		b("AxeShaft", 0, Y, -0.45, 5.6, 0.32, 0.32, C(92, 64, 44), M.Wood, false, up(s * 42), ROD)
		b("AxeBlade", s * 2.05, Y + 1.75, -0.5, 1.5, 1.25, 0.18, STEEL, M.Metal, false, roll(s * -42))
		b("AxeEdge", s * 2.55, Y + 2.2, -0.5, 0.3, 1.75, 0.12, C(214, 220, 228), M.Metal, false, roll(s * -42))
	end
	b("OrcMask", 0, Y, -1, 2.2, 2.5, 0.8, iron, M.DiamondPlate)
	b("OrcBrow", 0, Y + 0.65, -1.5, 2.5, 0.5, 0.4, skin, M.Metal)
	b("OrcJaw", 0, Y - 1.05, -1.4, 1.8, 0.7, 0.6, skin, M.Metal)
	for _, s in { -1, 1 } do
		b("OrcEye", s * 0.52, Y + 0.25, -1.45, 0.5, 0.26, 0.1, C(255, 120, 60), M.Neon)
		b("OrcTusk", s * 0.72, Y - 0.6, -1.8, 0.32, 0.95, 0.32, BONE, nil, false, roll(s * -14))
		b("OrcTusk", s * 0.86, Y + 0.05, -1.86, 0.2, 0.6, 0.2, BONE, nil, false, roll(s * 8))
	end
end
function MAKE.undead(b)
	for _, s in { -1, 1 } do
		b("Bone", 0, Y - 1.1, -0.6, 4.6, 0.34, 0.34, BONE, nil, false, roll(s * 30), ROD)
		for _, k in { -1, 1 } do
			b("BoneEnd", k * 2, Y - 1.1 + k * s * 1.15, -0.6, 0.56, 0.56, 0.5, BONE, nil, false, roll(s * 30 + 45))
		end
	end
	b("Skull", 0, Y + 0.4, -1.1, 2.2, 2.2, 2.2, BONE, nil, false, nil, BALL)
	b("SkullJaw", 0, Y - 0.72, -1.4, 1.2, 0.7, 0.9, C(214, 204, 182))
	for _, s in { -1, 1 } do
		b("Socket", s * 0.46, Y + 0.3, -2, 0.5, 0.5, 0.4, INK, nil, false, roll(45 - s * 12))
		b("SocketGlow", s * 0.46, Y + 0.3, -2.2, 0.18, 0.18, 0.1, C(120, 230, 190), M.Neon)
	end
	b("SkullNose", 0, Y - 0.12, -2.16, 0.24, 0.36, 0.14, INK, nil, false, roll(45))
	for k = -1, 1 do
		b("Teeth", k * 0.32, Y - 0.6, -1.9, 0.22, 0.34, 0.1, BONE)
	end
	b("Crown", 0, Y + 1.35, -1.1, 0.4, 2.1, 2.1, C(120, 92, 56), M.CorrodedMetal, false, up(), ROD)
	for k = 0, 4 do
		local a = rad(-60 + k * 30)
		b("CrownTip", math.sin(a) * 0.95, Y + 1.85, -1.1 - math.cos(a) * 0.95, 0.26, 0.8, 0.2, C(136, 104, 62), M.CorrodedMetal)
	end
end
function MAKE.demons(b)
	local horn = C(52, 40, 48)
	b("DemonFace", 0, Y - 0.3, -1, 1.9, 1.9, 0.8, C(70, 40, 46), M.Slate, false, roll(45))
	b("DemonBrow", 0, Y + 0.3, -1.4, 2, 0.4, 0.4, horn, M.Slate)
	b("DemonChin", 0, Y - 1.5, -1.25, 0.6, 0.8, 0.5, horn, M.Slate)
	for _, s in { -1, 1 } do
		b("DemonEye", s * 0.5, Y - 0.1, -1.5, 0.62, 0.2, 0.1, C(255, 82, 64), M.Neon, false, roll(s * 18))
		b("DemonHorn", s * 1.15, Y + 0.75, -1, 1.3, 0.75, 0.7, horn, M.Slate, false, roll(s * 24))
		b("DemonHorn", s * 1.95, Y + 1.45, -1, 1.2, 0.56, 0.54, horn, M.Slate, false, roll(s * 58))
		b("DemonHorn", s * 2.1, Y + 2.35, -1, 1.1, 0.38, 0.38, C(78, 58, 62), M.Slate, false, roll(s * 98))
		b("DemonFang", s * 0.34, Y - 1, -1.5, 0.2, 0.6, 0.2, BONE)
	end
	b("DemonCrack", 0.1, Y + 0.75, -1.44, 0.12, 0.9, 0.08, C(255, 120, 70), M.Neon, false, roll(-12))
end
function MAKE.frost(b)
	local ice = C(176, 220, 244)
	b("IceRing", 0, Y, -0.4, 0.3, 4.6, 4.6, IRON, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
	b("IceRing", 0, Y, -0.5, 0.3, 3.9, 3.9, C(40, 54, 72), M.Slate, false, CFrame.Angles(0, rad(90), 0), ROD)
	for k, q in { { 0, 0.35, 0, 1.1, 4.6 }, { -0.85, 0, 24, 0.8, 3.4 }, { 0.85, -0.1, -26, 0.8, 3.2 }, { -1.3, -0.7, 52, 0.55, 2.3 }, { 1.35, -0.75, -54, 0.55, 2.2 } } do
		local p = b("IceShard", q[1], Y + q[2], -0.95 - (k % 2) * 0.25, q[4], q[5], q[4] * 0.7, if k == 1 then C(206, 236, 252) else ice, M.Glass, false, roll(q[3]) * CFrame.Angles(0, rad(45), 0))
		p.Transparency = 0.12
	end
	b("IceFoot", 0, Y - 1.7, -1, 2.6, 0.7, 1.1, C(214, 230, 240), M.Ice)
end
function MAKE.fire(b)
	local ember = C(255, 140, 62)
	b("CoreHeart", 0, Y, -1.3, 2.5, 2.5, 2.4, ember, M.Neon, false, nil, BALL)
	for _, q in { { 0, 30 }, { 0.5, -36 }, { -0.55, 80 } } do
		b("CoreCrust", q[1], Y - q[1] * 0.6, -1.4, 2.4, 0.7, 2.3, C(62, 46, 44), M.Slate, false, roll(q[2]))
	end
	for _, s in { -1, 1 } do
		b("CageBar", s * 1.5, Y, -1.3, 0.26, 4.2, 0.26, IRON, M.Metal)
		b("CageBar", s * 0.6, Y, -2.6, 0.22, 4.2, 0.22, IRON, M.Metal)
		b("CageCap", 0, Y + s * 2.1, -1.4, 3.6, 0.35, 2.7, IRON, M.Metal)
	end
	b("CageHook", 0, Y + 2.5, -0.5, 0.5, 0.5, 1, IRON, M.Metal)
end
function MAKE.fliers(b)
	for _, s in { -1, 1 } do
		for k = 0, 4 do
			local lean = 18 + k * 19
			local long = 3.1 - k * 0.32
			local a = rad(lean)
			b("Feather", s * (0.45 + math.sin(a) * long / 2), Y - 0.7 + math.cos(a) * long / 2, -0.55 - k * 0.09, 0.62, long, 0.1, if k % 2 == 0 then C(92, 110, 140) else C(140, 158, 184), M.Fabric, false, roll(-s * lean))
		end
		b("WingBone", s * 1.15, Y - 0.05, -1.05, 0.34, 2.4, 0.3, C(70, 80, 100), M.Fabric, false, roll(-s * 52))
		b("Talon", s * 0.42, Y - 1.95, -1.1, 0.2, 1, 0.24, INK, nil, false, roll(s * 14))
		b("BirdEye", s * 0.36, Y + 0.45, -1.86, 0.24, 0.24, 0.1, C(255, 210, 92), M.Neon)
	end
	b("BirdHead", 0, Y + 0.35, -1.25, 1.15, 1.05, 1.2, C(214, 220, 230), M.Fabric)
	b("BirdCrest", 0, Y + 0.95, -1.05, 0.7, 0.5, 0.9, C(186, 194, 208), M.Fabric)
	b("Beak", 0, Y + 0.1, -2.1, 0.5, 0.45, 1, C(226, 172, 70))
	b("BeakTip", 0, Y - 0.2, -2.5, 0.34, 0.5, 0.3, C(196, 140, 50))
	b("BirdBody", 0, Y - 0.85, -0.95, 1.3, 1.7, 0.9, C(112, 130, 158), M.Fabric)
end
function MAKE.water(b)
	local scale = C(64, 142, 150)
	b("TridentShaft", 0, Y - 0.2, -0.4, 5.8, 0.3, 0.3, BRASS, M.Metal, false, up(), ROD)
	b("TridentBar", 0, Y + 1.85, -0.4, 2.4, 0.3, 0.3, BRASS, M.Metal)
	for k = -1, 1 do
		b("TridentTine", k * 1.05, Y + 2.5, -0.4, 0.26, if k == 0 then 1.7 else 1.3, 0.24, C(226, 196, 120), M.Metal)
	end
	b("SeaShield", 0, Y - 0.35, -0.85, 0.5, 3.5, 3.5, C(40, 84, 96), M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
	for r = 0, 2 do
		for k = 0, 2 + r % 2 do
			local n = 2 + r % 2
			b("Scale", (k - n / 2) * 0.86, Y + 0.65 - r * 0.8, -1.2 - r * 0.08, 0.78, 0.78, 0.16, if (r + k) % 2 == 0 then scale else C(96, 178, 180), M.Metal, false, roll(45))
		end
	end
	b("Pearl", 0, Y - 0.35, -1.7, 0.8, 0.8, 0.8, C(236, 240, 244), nil, false, nil, BALL)
	for _, q in { { -1.7, -1.7, 22 }, { -1.3, -1.45, -18 }, { 1.75, -1.6, -20 } } do
		b("SeaCoral", q[1], Y + q[2], -0.8, 0.32, 1.3, 0.32, C(232, 116, 110), M.Slate, false, roll(q[3]))
	end
end
function MAKE.insects(b)
	local shell = C(46, 112, 84)
	for _, s in { -1, 1 } do
		b("Elytron", s * 0.72, Y - 0.4, -1.05, 1.5, 3.2, 1, shell, M.Metal, false, roll(s * -7))
		b("ElytronBand", s * 0.76, Y - 0.1, -1.6, 1.1, 0.34, 0.12, C(214, 180, 74), M.Metal, false, roll(s * -7))
		b("ElytronBand", s * 0.8, Y - 1.1, -1.6, 1, 0.3, 0.12, C(214, 180, 74), M.Metal, false, roll(s * -7))
		for k = 0, 2 do
			b("Leg", s * 2, Y + 0.5 - k * 1.1, -0.7, 1.4, 0.22, 0.22, INK, nil, false, roll(s * (28 - k * 28)))
			b("Leg", s * 2.62, Y + 0.45 - k * 1.45, -0.7, 0.18, 1, 0.18, INK, nil, false, roll(s * (10 - k * 10)))
		end
		b("Mandible", s * 0.62, Y + 2.35, -1.1, 0.3, 1.1, 0.3, INK, nil, false, roll(s * -24))
		b("Mandible", s * 0.62, Y + 3, -1.1, 0.22, 0.7, 0.22, INK, nil, false, roll(s * 34))
		b("BugEye", s * 0.5, Y + 1.75, -1.62, 0.36, 0.36, 0.2, C(255, 104, 72), M.Neon)
	end
	b("BugHead", 0, Y + 1.6, -1.1, 1.5, 0.9, 1, C(34, 74, 60), M.Metal)
end
function MAKE.mines(b)
	local rock = C(118, 116, 122)
	for _, s in { -1, 1 } do
		b("PickShaft", 0, Y, -0.4, 5.4, 0.3, 0.3, C(116, 82, 54), M.Wood, false, up(s * 44))
		b("PickHead", s * 1.85, Y + 1.9, -0.45, 2.3, 0.4, 0.34, STEEL, M.Metal, false, roll(s * -44))
	end
	b("GolemFace", 0, Y - 0.1, -1, 2.3, 2.5, 0.9, rock, M.Slate)
	b("GolemBrow", 0, Y + 0.75, -1.55, 2.5, 0.6, 0.5, C(92, 90, 98), M.Slate)
	b("GolemChin", 0, Y - 1.2, -1.5, 1.7, 0.6, 0.5, C(92, 90, 98), M.Slate)
	b("GolemNose", 0, Y - 0.2, -1.6, 0.5, 0.9, 0.4, rock, M.Slate)
	for _, s in { -1, 1 } do
		b("GolemEye", s * 0.62, Y + 0.25, -1.5, 0.5, 0.3, 0.1, C(96, 214, 236), M.Neon)
		b("Gem", s * 1.85, Y - 1.75, -0.7, 0.7, 1.1, 0.6, if s < 0 then C(108, 204, 232) else C(190, 128, 240), M.Glass, false, roll(s * -16) * CFrame.Angles(0, rad(45), 0))
	end
	b("GolemRune", 0, Y - 1.2, -1.78, 0.7, 0.14, 0.06, C(96, 214, 236), M.Neon)
end
function MAKE.vermin(b)
	local skin = C(110, 140, 76)
	b("GoblinHead", 0, Y + 0.9, -1.1, 1.7, 1.5, 1.2, skin, M.Fabric)
	b("GoblinNose", 0, Y + 0.7, -1.95, 0.4, 0.5, 0.7, C(94, 120, 64), M.Fabric)
	b("GoblinGrin", 0, Y + 0.3, -1.74, 1.1, 0.16, 0.06, INK)
	for _, s in { -1, 1 } do
		b("GoblinEar", s * 1.5, Y + 1.15, -1.05, 1.5, 0.55, 0.24, skin, M.Fabric, false, roll(s * 16))
		b("GoblinEye", s * 0.42, Y + 1.15, -1.72, 0.36, 0.3, 0.08, C(255, 222, 92), M.Neon)
		b("GoblinTooth", s * 0.28, Y + 0.22, -1.8, 0.14, 0.24, 0.08, BONE)
	end
	b("KnifeRail", 0, Y - 0.55, -0.6, 4.8, 0.3, 0.4, C(84, 58, 42), M.Wood)
	for k = -2, 2 do
		b("KnifeGrip", k * 0.95, Y - 0.85, -0.75, 0.26, 0.6, 0.26, C(110, 72, 48), M.Fabric)
		b("KnifeBlade", k * 0.95, Y - 1.75, -0.75, 0.36, 1.3 + (k % 2) * 0.35, 0.1, C(150, 150, 146), M.CorrodedMetal, false, roll((k % 3 - 1) * 4))
	end
end
function MAKE.elves(b)
	b("BowGrip", 0, Y, -1.3, 0.34, 1, 0.34, C(120, 78, 46), M.Wood)
	for _, s in { -1, 1 } do
		b("BowLimb", 0.12, Y + s * 1.2, -1.3, 0.26, 1.6, 0.26, C(150, 104, 62), M.Wood, false, roll(s * -10))
		b("BowLimb", 0.62, Y + s * 2.35, -1.3, 0.2, 1.1, 0.2, C(150, 104, 62), M.Wood, false, roll(s * -38))
	end
	b("BowString", 0.92, Y, -1.3, 0.06, 5.4, 0.06, C(230, 226, 210))
	for k = 0, 9 do
		local a = rad(k * 36)
		b("Leaf", math.cos(a) * 1.9, Y + math.sin(a) * 1.9, -0.6 - (k % 2) * 0.14, 1.05, 0.5, 0.12, if k % 3 == 0 then C(126, 166, 84) else C(74, 122, 74), M.Fabric, false, CFrame.Angles(0, 0, a + rad(70)))
	end
	for _, q in { { -1.3, 1.35 }, { 1.5, -1.2 }, { -1.5, -1.1 } } do
		b("Bloom", q[1], Y + q[2], -0.85, 0.36, 0.36, 0.3, C(244, 226, 150), M.Fabric, false, roll(45 + q[1] * 12))
	end
end
function MAKE.strange(b)
	b("GlassRim", 0, Y, -0.5, 0.4, 4.4, 4.4, BRASS, M.Metal, false, CFrame.Angles(0, rad(90), 0), ROD)
	b("BlackGlass", 0, Y, -0.62, 0.4, 3.8, 3.8, C(18, 16, 30), M.Glass, false, CFrame.Angles(0, rad(90), 0), ROD)
	-- (an eye: three diamonds side by side, a slit in the middle)
	b("Watcher", 0, Y, -0.95, 0.8, 0.8, 0.16, C(206, 190, 246), M.Neon, false, roll(45))
	for _, s in { -1, 1 } do
		b("Watcher", s * 0.62, Y, -0.93, 0.5, 0.5, 0.14, C(178, 156, 236), M.Neon, false, roll(45))
	end
	b("WatcherEye", 0, Y, -1.08, 0.24, 0.8, 0.1, C(22, 14, 40))
	for k = 0, 11 do
		local a = rad(k * 30)
		b("Hour", math.cos(a) * 1.6, Y + math.sin(a) * 1.6, -0.86, if k % 3 == 0 then 0.42 else 0.24, 0.1, 0.06, BRASS, M.Metal, false, CFrame.Angles(0, 0, a))
	end
	for _, q in { { 1.9, 1.95, 20 }, { -2.05, 1.6, 48 }, { 2.05, -1.8, 66 }, { -1.8, -2, 10 } } do
		b("Fragment", q[1], Y + q[2], -1.3, 0.5, 0.5, 0.5, C(96, 78, 142), M.Slate, false, CFrame.Angles(rad(q[3]), rad(q[3] * 2), rad(q[3])))
	end
end

function GuildTrophies.hang(pen: any, theme: string, wood: Color3, metal: Color3): Part?
	local make = MAKE[theme]
	if not make then
		return nil
	end
	local board = pen("TrophyBoard", 0, Y, -0.12, 5.6, 5.6, 0.24, wood, M.WoodPlanks)
	for _, s in { -1, 1 } do
		pen("TrophyRim", s * 2.85, Y, -0.16, 0.26, 5.9, 0.36, metal, M.Metal)
		pen("TrophyRim", 0, Y + s * 2.85, -0.16, 5.9, 0.26, 0.36, metal, M.Metal)
	end
	make(pen)
	local plate = pen("TrophyPlate", 0, Y - 3.5, -0.2, 3.8, 0.8, 0.2, BRASS, M.Metal)
	PlaceLook.words(plate, Enum.NormalId.Front, GuildTrophies.NAMES[theme] or "", INK, 40)
	return board
end

return GuildTrophies
