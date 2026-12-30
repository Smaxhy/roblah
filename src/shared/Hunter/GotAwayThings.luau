--[[
	WHAT HANGS IN YOUR HOME OF THE ONE THAT GOT AWAY (BitLeveling): one thing of each of the twelve
	(Games/BitLeveling/GotAwayTales `trophy`), for a set spot (Hunter/PlaceInside.standing, "t_ga_<id>").

		Things.build(b, kind)    b: PlaceInside's pen (name, x, y, z, w, h, d, color, material, solid, turn, shape);
		                         on the floor, its back to the wall, facing -Z. The plate goes to y 2
		Things.NAMES[kind], Things.DESC[kind]
]]
local C, M, A = Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local ROD, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = A(0, 0, rad(90))
local WOOD, DARK, BRASS, INK, STONE, BONE = C(120, 84, 56), C(74, 54, 42), C(214, 168, 78), C(40, 42, 56), C(150, 148, 144), C(236, 230, 214)
local GLOW = C(255, 214, 130)

local Things: any = { NAMES = {}, DESC = {} }
local function plinth(b: any)
	b("Plinth", 0, 1.4, 0, 3, 2.8, 2, STONE, M.Marble, true)
end
local function board(b: any, w: number, h: number, y: number)
	b("TrophyBoard", 0, y, 0.75, w, h, 0.3, DARK, M.Wood)
	b("TrophyBoardIn", 0, y, 0.58, w - 0.5, h - 0.5, 0.1, C(150, 112, 78), M.Wood)
end
local MAKE: { [string]: (any) -> () } = {
	-- a length of door chain and its latch
	ga_latchkey = function(b)
		plinth(b)
		board(b, 3.6, 5, 5.8)
		for k = 0, 8 do
			b("Link", math.sin(k * 0.7) * 0.7, 7.6 - k * 0.42, 0.3, 0.24, 0.62, 0.24, if k % 2 == 0 then BRASS else C(170, 128, 58), M.Metal, false, A(0, rad(if k % 2 == 0 then 0 else 80), rad(math.cos(k * 0.7) * 40)))
		end
		b("Latch", 0, 7.9, 0.4, 1.6, 0.6, 0.3, BRASS, M.Metal)
		for _, s in { -1, 1 } do
			b("Tooth", s * 1, 4.6, 0.3, 0.35, 1.5, 0.35, BONE, M.SmoothPlastic, false, A(0, 0, rad(s * 14)))
		end
	end,
	ga_threecount = function(b)
		plinth(b)
		b("BellTop", 0, 6.6, 0, 1.1, 0.5, 1.1, BRASS, M.Metal)
		b("Bell", 0, 5.4, 0, 2.2, 2.2, 2.2, BRASS, M.Metal, false, UP, ROD)
		b("BellLip", 0, 4.2, 0, 0.5, 2.9, 2.9, C(236, 196, 110), M.Metal, false, UP, ROD)
		b("Clapper", 0, 3.7, 0, 0.6, 0.6, 0.6, INK, M.Metal, false, nil, BALL)
		b("BellBar", 0, 7, 0, 3.4, 0.35, 0.35, DARK, M.Wood)
		for _, s in { -1, 1 } do
			b("BellPost", s * 1.6, 4.9, 0, 0.35, 4.4, 0.35, DARK, M.Wood)
		end
		b("Horn", 0.4, 7.9, 0, 0.5, 1.8, 0.5, BONE, M.SmoothPlastic, false, A(0, 0, rad(-24)))
	end,
	ga_thankyou = function(b)
		plinth(b)
		b("HatBrim", 0, 3.2, 0, 0.35, 3.4, 3.4, INK, M.Fabric, false, UP, ROD)
		b("Hat", 0, 5.8, 0, 5, 2.2, 2.2, INK, M.Fabric, false, UP, ROD)
		b("HatBand", 0, 3.9, 0, 0.7, 2.3, 2.3, C(196, 62, 58), M.Fabric, false, UP, ROD)
		b("HatCard", 0.6, 4.3, -1.15, 1, 0.7, 0.08, BONE, M.SmoothPlastic, false, A(0, 0, rad(14)))
	end,
	-- a coat of flags on a tailor's post
	ga_shears = function(b)
		b("PostFoot", 0, 0.25, 0, 2.8, 0.5, 2.2, DARK, M.Wood, true)
		b("Post", 0, 2, 0, 0.5, 3.4, 0.5, WOOD, M.Wood)
		local tones = { C(178, 74, 58), C(58, 100, 150), C(214, 170, 70), C(88, 134, 82), C(132, 86, 142), C(236, 230, 214) }
		for k = 0, 5 do
			b("Flag", (k % 2 - 0.5) * 1.2, 3.2 + math.floor(k / 2) * 1.3, 0, 1.25, 1.35, 1.2, tones[k + 1], M.Fabric)
		end
		for _, s in { -1, 1 } do
			b("Sleeve", s * 1.55, 4.7, 0, 0.7, 2.8, 0.8, tones[if s < 0 then 2 else 5], M.Fabric, false, A(0, 0, rad(s * 10)))
			b("Button", s * 0.2, 4 + s * 0.6, -0.65, 0.3, 0.3, 0.12, BRASS, M.Metal)
		end
		b("Collar", 0, 7, 0, 1.6, 0.5, 1.3, tones[6], M.Fabric)
		b("PostTop", 0, 7.6, 0, 0.7, 0.8, 0.7, WOOD, M.Wood, false, nil, BALL)
	end,
	ga_sayagain = function(b)
		plinth(b)
		b("InkPot", 0, 3.4, 0, 1.2, 1.4, 1.4, INK, M.Glass, false, UP, ROD)
		b("Quill", 0.2, 6.2, 0, 0.16, 5.4, 0.16, C(214, 160, 62), M.SmoothPlastic, false, A(0, 0, rad(-8)))
		for k = 0, 5 do
			b("Vane", 0.25 + k * 0.1, 4.8 + k * 0.75, 0, 1.5 - k * 0.16, 0.8, 0.12, if k % 2 == 0 then C(58, 56, 88) else C(84, 80, 124), M.Fabric, false, A(0, 0, rad(-8 + (k % 2) * 6)))
		end
	end,
	-- one small window, lit
	ga_doorstep = function(b)
		plinth(b)
		b("TrophyWall", 0, 5.4, 0.3, 3.2, 4.4, 0.9, C(118, 128, 92), M.Slate)
		b("WindowFrame", 0, 5.4, -0.2, 2, 2.5, 0.3, C(236, 230, 214), M.Wood)
		b("WindowGlass", 0, 5.4, -0.3, 1.6, 2.1, 0.2, GLOW, M.Neon)
		b("WindowBar", 0, 5.4, -0.44, 1.7, 0.14, 0.1, C(236, 230, 214), M.Wood)
		b("WindowBarUp", 0, 5.4, -0.44, 0.14, 2.2, 0.1, C(236, 230, 214), M.Wood)
		b("WindowSill", 0, 4.05, -0.45, 2.4, 0.2, 0.6, C(178, 74, 58), M.Wood)
		b("WindowPlant", 0.5, 4.4, -0.5, 0.5, 0.5, 0.4, C(88, 134, 82), M.Grass)
		b("TrophyRoof", 0, 7.8, 0.1, 3.6, 0.5, 1.5, C(178, 74, 58), M.Slate, false, A(rad(-14), 0, 0))
	end,
	ga_sevenlights = function(b)
		plinth(b)
		for k = -3, 3 do
			local h = 2.4 - math.abs(k) * 0.42
			b("Candle", k * 0.52, 2.8 + h / 2 + 0.5, 0, h, 0.34, 0.34, BONE, M.SmoothPlastic, false, UP, ROD)
			b("Flame", k * 0.52, 2.8 + h + 0.85, 0, 0.26, 0.5, 0.26, C(255, 176, 74), M.Neon, false, nil, BALL)
		end
		b("CandleBar", 0, 3.1, 0, 4, 0.4, 0.7, C(52, 48, 74), M.Wood)
	end,
	-- a coat for a house
	ga_raincoat = function(b)
		local YELLOW, SHADE = C(246, 200, 60), C(214, 164, 44)
		b("HangerBar", 0, 8.2, 0.4, 5.4, 0.3, 0.3, DARK, M.Wood)
		b("Coat", 0, 4.4, 0.3, 4.2, 7, 0.9, YELLOW, M.SmoothPlastic, true)
		b("CoatFold", 0, 4.2, -0.2, 0.3, 6.6, 0.2, SHADE, M.SmoothPlastic)
		for _, s in { -1, 1 } do
			b("CoatSleeve", s * 2.7, 5.4, 0.3, 1.1, 4.6, 0.8, YELLOW, M.SmoothPlastic, false, A(0, 0, rad(s * 9)))
			b("CoatPocket", s * 1.1, 3.4, -0.2, 1.2, 1.1, 0.2, SHADE, M.SmoothPlastic)
		end
		for k = 0, 3 do
			b("CoatButton", 0.4, 6.6 - k * 1.3, -0.25, 0.3, 0.3, 0.15, INK, M.SmoothPlastic)
		end
		b("CoatHood", 0, 8.3, 0.2, 2.2, 1.5, 1.2, YELLOW, M.SmoothPlastic, false, nil, BALL)
		b("Puddle", 0, 0.05, -0.8, 0.08, 3.4, 2.4, C(140, 190, 214), M.Glass, false, UP, ROD)
	end,
	-- his armor. Nobody in it
	ga_nobody = function(b)
		local STEEL, CLOTH, CYAN = C(150, 168, 196), C(60, 98, 168), C(92, 214, 232)
		b("StandFoot", 0, 0.3, 0, 3.2, 0.6, 2.4, STONE, M.Marble, true)
		for _, s in { -1, 1 } do
			b("Greave", s * 0.55, 1.7, 0, 0.8, 2.3, 0.9, STEEL, M.Metal)
			b("Pauldron", s * 1.5, 5.6, 0, 1.1, 0.8, 1.3, STEEL, M.Metal, false, A(0, 0, rad(-s * 16)))
			b("Vambrace", s * 1.6, 4.1, -0.1, 0.7, 2.2, 0.8, STEEL, M.Metal)
		end
		b("Tabard", 0, 3.2, -0.1, 1.7, 1.4, 1, CLOTH, M.Fabric)
		b("Cuirass", 0, 4.7, 0, 2.2, 2, 1.2, STEEL, M.Metal)
		b("Badge", 0, 4.9, -0.66, 0.7, 0.7, 0.1, CYAN, M.Neon, false, A(0, 0, rad(45)))
		b("Helm", 0, 6.6, 0, 1.3, 1.5, 1.3, STEEL, M.Metal)
		b("HelmSlit", 0, 6.7, -0.67, 1, 0.16, 0.1, INK, M.SmoothPlastic)
		b("Plume", 0, 7.7, 0.3, 0.3, 0.9, 1.3, CLOTH, M.Fabric)
	end,
	-- a paper crown on a wooden head, and the strings
	ga_tumbledown = function(b)
		plinth(b)
		b("PuppetHead", 0, 4.3, 0, 2, 2.2, 1.9, C(232, 214, 178), M.Wood)
		for _, s in { -1, 1 } do
			b("PuppetEye", s * 0.45, 4.6, -1, 0.35, 0.45, 0.1, C(90, 170, 240), M.SmoothPlastic)
			b("PuppetCheek", s * 0.7, 4, -1, 0.35, 0.35, 0.08, C(206, 62, 62), M.SmoothPlastic)
			b("PuppetLine", s * 0.4, 3.5, -1, 0.08, 0.7, 0.08, DARK, M.Wood)
		end
		b("PaperCrown", 0, 5.7, 0, 2.2, 0.7, 2, C(250, 214, 90), M.SmoothPlastic, false, A(0, 0, rad(7)))
		for k = -1, 1 do
			b("CrownPoint", k * 0.75 - 0.05, 6.35 + k * 0.08, -0.75, 0.55, 0.7, 0.14, C(250, 214, 90), M.SmoothPlastic, false, A(0, 0, rad(7)))
		end
		b("CutString", 0.7, 7.2, 0.2, 0.08, 2, 0.08, BONE, M.Fabric, false, A(0, 0, rad(-12)))
		b("CutString", -0.5, 7, 0.2, 0.08, 1.6, 0.08, BONE, M.Fabric, false, A(0, 0, rad(10)))
	end,
	-- a crown that was a chandelier
	ga_nib = function(b)
		plinth(b)
		b("CrownRing", 0, 3.6, 0, 0.9, 3.4, 3.4, C(236, 190, 84), M.Metal, false, UP, ROD)
		b("CrownIn", 0, 4.02, 0, 0.1, 2.9, 2.9, C(126, 44, 46), M.Fabric, false, UP, ROD)
		for k = 0, 5 do
			local a = k * math.pi / 3 + 0.3
			local x, z = math.sin(a) * 1.55, math.cos(a) * 1.55
			b("CrownArm", x, 4.6, z, 0.3, 1.4, 0.3, C(236, 190, 84), M.Metal)
			b("CrownBulb", x, 5.6, z, 0.55, 0.75, 0.55, if k % 3 == 1 then C(120, 116, 110) else GLOW, if k % 3 == 1 then M.Glass else M.Neon, false, nil, BALL)
		end
		b("CrownDrop", 0, 3.1, -1.75, 0.4, 0.6, 0.2, C(140, 214, 232), M.Glass, false, A(0, 0, rad(45)))
	end,
	-- a quilt over a rail
	ga_sunday = function(b)
		for _, s in { -1, 1 } do
			b("RailPost", s * 2.6, 3, 0.2, 0.4, 6, 0.4, WOOD, M.Wood, true)
			b("RailKnob", s * 2.6, 6.2, 0.2, 0.7, 0.7, 0.7, WOOD, M.Wood, false, nil, BALL)
		end
		b("Rail", 0, 5.8, 0.2, 5.2, 0.35, 0.35, WOOD, M.Wood)
		local tones = { C(86, 122, 190), C(236, 226, 204), C(150, 178, 222), C(214, 168, 78) }
		for i = 0, 3 do
			for k = 0, 3 do
				b("Quilt", -1.65 + i * 1.1, 5.3 - k * 1.1, -0.1, 1.08, 1.08, 0.5, tones[(i + k * 3) % 4 + 1], M.Fabric)
			end
		end
		b("QuiltTop", 0, 6, 0.2, 4.4, 0.4, 0.9, tones[1], M.Fabric)
	end,
}
for kind, w in {
	ga_latchkey = { "Latchkey's chain", "It hangs by your own door now. It only rattles when somebody you like comes up the stairs." },
	ga_threecount = { "The bell that stops at two", "Guests always wait for the third ring. It never comes." },
	ga_thankyou = { "A very tall hat", "Nobody has a head that size. It bows a little when you walk past. That's the draft." },
	ga_shears = { "The coat in your size", "All the flags in one. It stands by itself, and it fits." },
	ga_sayagain = { "A feather that answers", "Say good night to it. It says good night." },
	ga_doorstep = { "A very small lit window", "It goes on when it gets dark. You have never found the switch." },
	ga_sevenlights = { "Seven candles", "Light one when somebody's late. They always turn up." },
	ga_raincoat = { "A yellow raincoat, size nine", "Size nine houses. It takes up one wall. It's never quite dry." },
	ga_nobody = { "An empty suit of armor", "It stands a bit straighter after you've trained." },
	ga_tumbledown = { "Tom's paper crown", "It falls off if you stand still. You've noticed people don't, near it." },
	ga_nib = { "The crown of King Nib", "It used to be a chandelier. Some of the lights still work." },
	ga_sunday = { "A quilt for a very big bed", "You've never slept so well, or so late." },
} :: any do
	Things.NAMES[kind], Things.DESC[kind] = w[1], w[2]
end
function Things.has(kind: string): boolean
	return MAKE[kind] ~= nil
end
function Things.build(b: any, kind: string): boolean
	local make = MAKE[kind]
	if not make then
		return false
	end
	make(b)
	return true
end
return Things
