--[[
	ROOMS INSIDE THE ROOM (BitLeveling, server; DungeonBuilder builds it into the open halls). The owner: "dungeons
	aren't always just boxes". A hall used to be one great box with pillars in rows. Now it is a run of
	spaces, cut by what the place is made of:

	  screens     one or two walls across the hall, each with a great arch over the way through and an
	              opening down either side (three ways past, always), and the roof brought down low over them
	  side rooms  a wall along each side with gaps in it, a low roof behind it: aisles, cells, cuttings
	  groups      in the side rooms, things that belong together: a tomb and its candles, a cart by its
	              ore, a study among the shelves, a nest and what it caught, a camp, a fallen column
	  a breach    in one place the roof has come down: rubble on the floor, light through the hole

	THE RULES (tests/dungeon_build_check): the middle lane stays clear, end to end. What is solid is marked
	Terrain, so monsters steer round it and nothing starts inside it; no wall is longer than RUN with no
	gap, so the way round is never far; every small thing belongs to a solid within seven studs; what
	hangs is over fifteen studs up. Each place's look is LOOK[theme]: its wall, its roof, its groups.

		Spaces.fits(room)                               can this hall be cut up?
		Spaces.build(b, room, S, mark, arch, spare)     -> parts used
]]

local Spaces = {}

local V3, rgb, M, A = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function dark(c: Color3, k: number): Color3
	return c:Lerp(BLACK, k)
end
local function pale(c: Color3, k: number): Color3
	return c:Lerp(WHITE, k)
end

Spaces.RUN = 30 -- the longest wall with no gap in it
Spaces.GAP = 20 -- a gap a party and a big monster both get through
local OPEN = 19 -- how high an opening down the side is

-- { its wall, its roof ("rock", "slab", "beams", "leaves", "ice", "bone", "none"), its groups }
local LOOK: { [string]: { any } } = {
	cavern = { "rock", "rock", { "camp", "crystals" } }, quarry = { "stone", "rock", { "cart", "blocks" } }, crevasse = { "rock", "ice", { "crystals", "camp" } },
	burrows = { "rock", "rock", { "nest", "camp" } }, ice = { "ice", "ice", { "frozen", "crystals" } }, ridge = { "rock", "rock", { "nest", "camp" } },
	mine = { "timber", "beams", { "cart", "stores" } }, forge = { "stone", "slab", { "smithy", "stores" } }, clockwork = { "stone", "slab", { "gears", "smithy" } },
	nest = { "rock", "rock", { "nest", "nest" } }, roots = { "trunk", "leaves", { "shrooms", "nest" } }, jungle = { "trunk", "leaves", { "idol", "shrooms" } },
	grove = { "trunk", "leaves", { "shrine", "idol" } }, bamboo = { "trunk", "leaves", { "shrine", "idol" } }, thornmaze = { "trunk", "leaves", { "shrooms", "nest" } },
	mushroom = { "trunk", "leaves", { "shrooms", "shrooms" } }, bog = { "trunk", "leaves", { "shrooms", "camp" } },
	den = { "rock", "bone", { "bones", "nest" } }, hive = { "comb", "rock", { "nest", "nest" } }, slime = { "rock", "rock", { "nest", "bones" } }, roost = { "rock", "bone", { "nest", "bones" } },
	giant = { "stone", "bone", { "bones", "stores" } }, warcamp = { "palisade", "none", { "camp", "stores" } }, fort = { "palisade", "beams", { "stores", "camp" } },
	lair = { "basalt", "rock", { "hoard", "bones" } }, lavatube = { "basalt", "rock", { "lava", "crystals" } }, obsidian = { "basalt", "rock", { "crystals", "lava" } },
	caldera = { "basalt", "rock", { "lava", "bones" } }, bastion = { "stone", "slab", { "statue", "stores" } },
	crypt = { "stone", "slab", { "tomb", "tomb" } }, tomb = { "stone", "slab", { "tomb", "hoard" } }, graveyard = { "ruin", "none", { "graves", "tomb" } }, lichtower = { "stone", "slab", { "study", "tomb" } },
	cathedral = { "stone", "slab", { "statue", "tomb" } }, sanctum = { "stone", "slab", { "statue", "study" } }, library = { "shelves", "slab", { "study", "study" } },
	manor = { "stone", "beams", { "study", "statue" } }, throne = { "stone", "slab", { "statue", "hoard" } }, citadel = { "stone", "slab", { "statue", "stores" } },
	mirror = { "stone", "slab", { "statue", "crystals" } }, colosseum = { "ruin", "none", { "statue", "stores" } }, toybox = { "blocks", "none", { "blocks", "blocks" } },
	ruin = { "ruin", "slab", { "column", "hoard" } }, coral = { "coral", "none", { "column", "corals" } }, drowned = { "ruin", "slab", { "corals", "hoard" } },
	snowfield = { "ice", "none", { "frozen", "deadwood" } }, saltflat = { "megalith", "none", { "bones", "deadwood" } }, skyisle = { "megalith", "none", { "column", "crystals" } },
	starfall = { "megalith", "none", { "crystals", "column" } }, stormpeak = { "megalith", "none", { "deadwood", "column" } }, celestial = { "ruin", "none", { "statue", "crystals" } }, rift = { "megalith", "none", { "crystals", "column" } },
	market = { "stone", "beams", { "stores", "stores" } }, subway = { "stone", "slab", { "stores", "blocks" } },
}
LOOK.orchard, LOOK.pantry, LOOK.papergarden = { "timber", "beams", { "stores", "deadwood" } }, { "timber", "beams", { "stores", "stores" } }, { "timber", "slab", { "shrine", "stores" } }
LOOK.luggage, LOOK.leviathan, LOOK.upturned = { "stone", "beams", { "stores", "stores" } }, { "rock", "bone", { "bones", "stores" } }, { "stone", "slab", { "blocks", "stores" } }
LOOK.funfair, LOOK.nightschool, LOOK.wreck = { "timber", "beams", { "stores", "blocks" } }, { "stone", "beams", { "study", "study" } }, { "timber", "beams", { "stores", "hoard" } }
LOOK.carnival, LOOK.lastshow = { "timber", "beams", { "stores", "stores" } }, { "timber", "beams", { "stores", "stores" } }
LOOK.opera, LOOK.observatory, LOOK.hourglass = { "stone", "slab", { "statue", "study" } }, { "stone", "slab", { "study", "gears" } }, { "stone", "slab", { "column", "blocks" } }
LOOK.kingsroad, LOOK.choir, LOOK.dyingstar = { "stone", "slab", { "tomb", "statue" } }, { "stone", "slab", { "statue", "column" } }, { "basalt", "none", { "column", "blocks" } }
require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("PlaceKin")).fill(LOOK)
Spaces.LOOK = LOOK

-- (what happens in some halls leaves room for walls; a run, a trap corridor, a hoard don't)
local CALM = { hazard = true, ambush = true, surge = true }
function Spaces.fits(room: any): boolean
	return room.kind == "halls" and room.shape ~= "court" and room.shape ~= "hub" and (not room.event or CALM[room.event] == true) and not room.annex and not room.islands and not room.grove and room.W >= 118 and room.D >= 128
end

-- ── walls ──────────────────────────────────────────────────────────────────────
-- WALL[kind](c, cf, w, h, d): a run of wall w long (its X), h high, d deep; `cf` on the floor under its middle
local WALL: { [string]: (any, CFrame, number, number, number) -> () } = {}

function WALL.stone(c, cf, w, h, d)
	c.solid(V3(w, h, d), cf * CFrame.new(0, h / 2, 0), c.wall, c.mat, "SpaceWall")
	c.deco(V3(w + 1.6, 2.6, d + 1.8), cf * CFrame.new(0, 1.3, 0), c.trim, c.trimMat, "Course")
	c.deco(V3(w + 1.2, 1.8, d + 1.6), cf * CFrame.new(0, h - 0.9, 0), c.trim, c.trimMat, "Course")
	for s = -1, 1, 2 do
		c.deco(V3(3.4, h - 4, d + 2.4), cf * CFrame.new(s * (w / 2 - 1.7), h / 2, 0), pale(c.wall, 0.08), c.mat, "Pilaster")
		c.deco(V3(w * 0.36, h * 0.46, 0.7), cf * CFrame.new(0, h * 0.5, s * (d / 2 + 0.1)), dark(c.wall, 0.42), c.mat, "Recess")
	end
end
function WALL.ruin(c, cf, w, h, d)
	-- (broken off, higher at one end, blocks of it at its foot)
	local s = if c.r() < 0.5 then -1 else 1
	c.solid(V3(w, h * 0.5, d), cf * CFrame.new(0, h * 0.25, 0), c.wall, c.mat, "SpaceWall")
	c.deco(V3(w * 0.56, h * 0.36, d * 0.94), cf * CFrame.new(s * w * 0.2, h * 0.66, 0), pale(c.wall, 0.05), c.mat, "BrokenWall", true)
	c.deco(V3(w * 0.26, h * 0.24, d * 0.86), cf * CFrame.new(s * w * 0.33, h * 0.93, 0), pale(c.wall, 0.09), c.mat, "BrokenWall", true)
	c.deco(V3(w + 1.6, 2.4, d + 1.8), cf * CFrame.new(0, 1.2, 0), c.trim, c.trimMat, "Course")
	c.deco(V3(w * 0.42, 1.4, d + 1.2), cf * CFrame.new(-s * w * 0.27, h * 0.5 + 0.4, 0) * A(0, 0, s * 0.05), c.trim, c.trimMat, "Course")
	for k = 1, 2 do
		c.deco(V3(5, 4.2, 4.4), cf * CFrame.new(-s * w * (0.1 + k * 0.16), 1.7, (d / 2 + 2.4) * (if k == 1 then 1 else -1)) * A(0.1, k * 1.3, 0.22), c.wall, c.mat, "RoofBlock")
	end
end
function WALL.rock(c, cf, w, h, d)
	c.solid(V3(w, h, d), cf * CFrame.new(0, h / 2, 0) * A(0, c.r(-0.08, 0.08), 0), c.wall, c.mat, "Rock")
	for s = -1, 1, 2 do
		c.deco(V3(w * 0.42, h * c.r(0.36, 0.6), d + 5), cf * CFrame.new(s * w * 0.3, h * 0.2, 0) * A(0, s * 0.3, s * 0.06), dark(c.wall, 0.1), c.mat, "Rock", true)
	end
end
function WALL.ice(c, cf, w, h, d)
	c.solid(V3(w, h * 0.8, d), cf * CFrame.new(0, h * 0.4, 0), rgb(150, 196, 226), M.Glacier, "Rock")
	for k = -1, 1 do
		c.deco(V3(5, h * (1 - math.abs(k) * 0.16), 5), cf * CFrame.new(k * w * 0.36, h * (0.5 - math.abs(k) * 0.08), (k % 2 - 0.5) * d * 0.5) * A(k * 0.05, k, k * -0.05), rgb(196, 228, 244), M.Ice, "IcePillar")
	end
end
function WALL.basalt(c, cf, w, h, d)
	c.solid(V3(w * 0.92, h * 0.62, d * 0.8), cf * CFrame.new(0, h * 0.31, 0), c.wall, M.Basalt, "SpaceWall")
	for k = -2, 2 do
		local tall = h * (1 - ((k * 7 + 14) % 5) * 0.1)
		c.deco(V3(tall, w / 4.6, d + 1), cf * CFrame.new(k * w / 5, tall / 2, ((k + 2) % 2 - 0.5) * 2.4) * A(0, k * 0.4, math.pi / 2), pale(c.wall, 0.04 + (k % 2) * 0.06), M.Basalt, "Basalt", true, CYL)
	end
end
function WALL.timber(c, cf, w, h, d)
	local wood = rgb(112, 82, 56)
	c.solid(V3(w, h * 0.72, 2.4), cf * CFrame.new(0, h * 0.36, 0), dark(wood, 0.18), M.WoodPlanks, "SpaceWall")
	for k = -1, 1 do
		c.deco(V3(2.8, h, 3.6), cf * CFrame.new(k * (w / 2 - 1.4), h / 2, 0), wood, M.Wood, "TimberPost", true)
	end
	c.deco(V3(w + 2, 2.4, 3.4), cf * CFrame.new(0, h * 0.74, 0), pale(wood, 0.06), M.Wood, "Timber")
	for s = -1, 1, 2 do
		c.deco(V3(math.sqrt(w * w / 4 + h * h * 0.36), 1.6, 1.2), cf * CFrame.new(s * w * 0.25, h * 0.36, 1.8) * A(0, 0, s * math.atan2(h * 0.6, w / 2)), pale(wood, 0.1), M.Wood, "Timber")
	end
end
function WALL.palisade(c, cf, w, h, d)
	local wood = rgb(108, 78, 52)
	local tall = math.min(h, 25)
	c.solid(V3(w, tall * 0.8, 2.4), cf * CFrame.new(0, tall * 0.4, 0), dark(wood, 0.2), M.Wood, "SpaceWall", nil, { cover = true })
	for s = -1, 1, 2 do
		c.deco(V3(w / 2, tall, 2.6), cf * CFrame.new(s * w / 4, tall / 2, 0), wood, M.WoodPlanks, "LogWall", true, nil, "log_wall")
	end
	c.deco(V3(3.6, 3.6, 0.6), cf * CFrame.new(0, tall * 0.6, -2.4), c.glow:Lerp(wood, 0.5), M.Wood, "Shield")
end
function WALL.trunk(c, cf, w, h, d)
	-- (two great trunks and the roots grown together between them)
	local bark = rgb(96, 72, 54)
	c.solid(V3(w * 0.86, h * 0.3, d), cf * CFrame.new(0, h * 0.15, 0), dark(bark, 0.16), M.Wood, "RootBank", nil, { role = false })
	for s = -1, 1, 2 do
		local tilt = A(0, 0, math.pi / 2 + s * 0.05)
		c.deco(V3(h + 6, 9, 9), cf * CFrame.new(s * w * 0.33, h / 2, 0) * tilt, bark, M.Wood, "Trunk", true, CYL, "tree_giant")
		c.deco(V3(w * 0.62, 3.4, 3.4), cf * CFrame.new(s * w * 0.1, h * 0.36, s * 2.2) * A(0, s * 0.2, s * 0.42), pale(bark, 0.06), M.Wood, "Root", false, CYL)
	end
	c.deco(V3(w * 0.8, 1.6, d + 1), cf * CFrame.new(0, h * 0.3 + 0.4, 0), rgb(92, 138, 76), M.Grass, "Moss")
end
function WALL.comb(c, cf, w, h, d)
	c.solid(V3(w, h, d * 0.7), cf * CFrame.new(0, h / 2, 0), rgb(150, 98, 44), M.Sandstone, "SpaceWall")
	for s = -1, 1, 2 do
		for k = 0, 2 do
			c.deco(V3(1.6, 10, 10), cf * CFrame.new((k - 1) * 9.4, h * 0.3 + (k % 2) * 6, s * d * 0.38) * A(0, math.pi / 2, 0), rgb(222, 158, 62), M.SmoothPlastic, "Comb", false, nil, "hive_cell")
		end
	end
end
function WALL.shelves(c, cf, w, h, d)
	local tall = math.min(h, 24)
	c.solid(V3(w, tall, 2.4), cf * CFrame.new(0, tall / 2, 0), rgb(70, 48, 36), M.Wood, "SpaceWall")
	for s = -1, 1, 2 do
		for k = -1, 1, 2 do
			c.deco(V3(w / 2 - 0.6, tall, 3.2), cf * CFrame.new(k * w / 4, tall / 2, s * 2.6) * A(0, if s > 0 then math.pi else 0, 0), rgb(112, 78, 52), M.Wood, "Shelf", true, nil, "bookshelf")
		end
	end
end
function WALL.coral(c, cf, w, h, d)
	c.solid(V3(w, h * 0.5, d), cf * CFrame.new(0, h * 0.25, 0), dark(c.wall, 0.05), c.mat, "Rock")
	local tints = { rgb(236, 120, 136), rgb(244, 176, 92), rgb(150, 120, 214), rgb(92, 200, 190) }
	for k = 1, 5 do
		local tall = h * c.r(0.34, 0.6)
		c.deco(V3(tall * 0.42, tall, tall * 0.42), cf * CFrame.new((k - 3) * w * 0.2, h * 0.4 + tall * 0.42, c.r(-2, 2)) * A(c.r(-0.2, 0.2), k * 1.7, c.r(-0.3, 0.3)), tints[k % 4 + 1], M.Slate, "Coral", false, nil, "coral_branch")
	end
end
function WALL.megalith(c, cf, w, h, d)
	local tall = math.min(h, 26)
	c.solid(V3(w * 0.8, 3.4, d), cf * CFrame.new(0, 1.7, 0), dark(c.trim, 0.1), c.mat, "SpaceWall")
	for s = -1, 1, 2 do
		c.deco(V3(w * 0.26, tall * (if s < 0 then 1 else 0.86), d * 0.8), cf * CFrame.new(s * w * 0.3, tall * 0.48, 0) * A(s * 0.03, s * 0.08, s * 0.04), pale(c.trim, 0.12), c.trimMat, "Megalith", true)
	end
	c.deco(V3(w * 0.96, tall * 0.2, d * 0.94), cf * CFrame.new(0, tall * 1.02, 0) * A(0, 0.05, -0.07), pale(c.trim, 0.2), c.trimMat, "Megalith", true)
end
function WALL.blocks(c, cf, w, h, d)
	local tints = { rgb(222, 84, 78), rgb(82, 144, 220), rgb(242, 194, 74), rgb(98, 188, 118) }
	c.solid(V3(w, 9, 9), cf * CFrame.new(0, 4.5, 0), tints[1], M.SmoothPlastic, "SpaceWall", nil, { cover = true })
	for k = 0, 5 do
		local row = if k < 3 then 0 elseif k < 5 then 1 else 2
		local x = if row == 0 then (k - 1) * 10 elseif row == 1 then (k - 3.5) * 10 else 0
		c.deco(V3(9, 9, 9), cf * CFrame.new(x, 4.5 + row * 9, 0) * A(0, c.r(-0.16, 0.16), 0), tints[k % 4 + 1], M.SmoothPlastic, "Toy", true, nil, "toy_block")
	end
end

-- ── groups ─────────────────────────────────────────────────────────────────────
-- GROUP[kind](c, cf): about sixteen studs square; cf on the floor, its -Z toward the hall
local GROUP: { [string]: (any, CFrame) -> () } = {}
local GOLD, IRON, WOOD, BONE = rgb(224, 180, 84), rgb(74, 78, 88), rgb(118, 86, 58), rgb(214, 204, 178)

function GROUP.tomb(c, cf)
	c.solid(V3(15, 4.4, 7), cf * CFrame.new(0, 2.2, 0), pale(c.trim, 0.1), c.trimMat, "Sarcophagus", nil, { role = "sarcophagus" })
	for s = -1, 1, 2 do
		c.deco(V3(1.2, 4.4, 1.2), cf * CFrame.new(s * 9.6, 2.2, -2.6), IRON, M.Metal, "CandleStand")
		c.deco(V3(2, 1, 2), cf * CFrame.new(s * 9.6, 4.8, -2.6), BONE, M.SmoothPlastic, "Candle", false, nil, "candle")
	end
	c.lamp(cf * CFrame.new(9.6, 6, -2.6), 0.8, c.warm, 34)
	c.deco(V3(5, 11, 2.6), cf * CFrame.new(-5, 5.2, 5.4) * A(0.12, 0, 0.05) * A(0, 0, 0), dark(WOOD, 0.3), M.Wood, "LeaningCoffin", true)
	c.deco(V3(4.4, 0.4, 6), cf * CFrame.new(5.4, 0.3, 5) * A(0, 0.5, 0), dark(WOOD, 0.4), M.Wood, "CoffinLid")
end
function GROUP.graves(c, cf)
	for k = 0, 3 do
		local at = cf * CFrame.new((k % 2 - 0.5) * 11, 0, (k // 2 - 0.5) * 9) * A(0, (k - 1.5) * 0.1, (k % 3 - 1) * 0.06)
		c.solid(V3(4.4, 6.4, 1.6), at * CFrame.new(0, 3.1, 0), pale(c.trim, 0.16), M.Slate, "Gravestone", nil, { role = "gravestone" })
		c.deco(V3(4.6, 0.7, 6.6), at * CFrame.new(0, 0.3, -3.6), rgb(88, 74, 60), M.Ground, "Mound")
	end
	c.deco(V3(2, 2, 2), cf * CFrame.new(3, 1, -7), c.warm, M.Neon, "GraveLight", false, nil, "candle")
	c.lamp(cf * CFrame.new(3, 3, -7), 0.7, c.warm, 32)
end
function GROUP.cart(c, cf)
	c.solid(V3(6.4, 5, 9), cf * CFrame.new(0, 3.2, 0) * A(0, math.pi / 2 + 0.1, 0), IRON, M.CorrodedMetal, "MineCart", nil, { role = "mine_cart" })
	c.deco(V3(7.4, 2.4, 4.4), cf * CFrame.new(0, 6, 0) * A(0, 0.1, 0), c.glow:Lerp(rgb(120, 110, 100), 0.55), M.Slate, "Ore")
	for s = -1, 1, 2 do
		c.deco(V3(24, 0.35, 0.5), cf * CFrame.new(0, 0.2, s * 2.3) * A(0, 0.1, 0), IRON, M.Metal, "Rail")
	end
	c.solid(V3(5, 5, 5), cf * CFrame.new(9, 2.5, 5) * A(0, 0.4, 0), WOOD, M.WoodPlanks, "Crate")
	c.deco(V3(3.6, 3.6, 3.6), cf * CFrame.new(8.4, 6.8, 5.4) * A(0, 0.9, 0), pale(WOOD, 0.08), M.WoodPlanks, "Crate")
	c.deco(V3(6, 2.4, 5), cf * CFrame.new(-8, 0.9, 4) * A(0, 0.4, 0), c.wall, M.Slate, "OreHeap", false, nil, "ore_heap")
	c.deco(V3(1, 9, 1), cf * CFrame.new(-6, 4.5, 5.4), WOOD, M.Wood, "LampPost")
	c.lamp(cf * CFrame.new(-6, 9.4, 4.6), 1.6, c.warm, 40, "lantern_cage")
end
function GROUP.stores(c, cf)
	c.solid(V3(6, 6, 6), cf * CFrame.new(-4, 3, 1) * A(0, 0.12, 0), WOOD, M.WoodPlanks, "Crate")
	c.solid(V3(4.6, 4.6, 4.6), cf * CFrame.new(3.4, 2.3, 2) * A(0, -0.3, 0), pale(WOOD, 0.08), M.WoodPlanks, "Crate")
	c.deco(V3(4.4, 4.4, 4.4), cf * CFrame.new(-3.4, 8.2, 1.4) * A(0, 0.6, 0), pale(WOOD, 0.05), M.WoodPlanks, "Crate")
	for k = 0, 2 do
		c.deco(V3(4.8, 3.6, 3.6), cf * CFrame.new(8.2 - k * 2.2, 2.4, -3.6 + k * 0.7 + (k % 2) * 3.8) * A(0, 0, math.pi / 2), dark(WOOD, 0.1), M.Wood, "Barrel", false, CYL)
	end
	c.deco(V3(10, 6, 1.4), cf * CFrame.new(-2, 3.4, 7), WOOD, M.Wood, "WeaponRack", false, nil, "weapon_rack")
	c.lamp(cf * CFrame.new(3.4, 5.6, 2), 1.3, c.warm, 34, "lantern_cage")
end
function GROUP.camp(c, cf)
	-- (whoever came before: a fire, a tent, a bedroll, a pack)
	c.solid(V3(8, 7, 9), cf * CFrame.new(-6, 3.3, 3), rgb(134, 116, 84), M.Fabric, "Tent", nil, { transparency = 1, shadow = false, role = false })
	for s = -1, 1, 2 do
		c.deco(V3(7.8, 0.5, 9.6), cf * CFrame.new(-6 + s * 2.2, 3.4, 3) * A(0, 0, -s * 1.02), rgb(148, 124, 86), M.Fabric, "Tent", true)
	end
	c.deco(V3(0.7, 0.7, 11), cf * CFrame.new(-6, 6.9, 3), WOOD, M.Wood, "TentPole")
	c.solid(V3(4, 0.9, 4), cf * CFrame.new(3.4, 0.4, -1), rgb(58, 54, 54), M.Slate, "FirePit", nil, { role = false })
	for k = 0, 4 do
		local a = k * 1.257
		c.deco(V3(1.7, 1.2, 1.5), cf * CFrame.new(3.4 + math.cos(a) * 2.4, 0.5, -1 + math.sin(a) * 2.4) * A(0, -a, 0), dark(c.trim, 0.1), M.Slate, "FireStone")
	end
	c.deco(V3(3.6, 0.8, 0.8), cf * CFrame.new(3.4, 0.7, -1) * A(0, 0.6, 0.1), dark(WOOD, 0.4), M.Wood, "FireLog")
	c.lamp(cf * CFrame.new(3.4, 2.2, -1), 2, c.warm, 42, "flame")
	c.deco(V3(3, 0.7, 6.4), cf * CFrame.new(-0.6, 0.4, -5.6) * A(0, 1.3, 0), rgb(92, 116, 128), M.Fabric, "Bedroll")
	c.deco(V3(2.4, 2.8, 1.8), cf * CFrame.new(-1.4, 1.4, 4.6) * A(0.1, 0.4, 0), rgb(110, 84, 58), M.Fabric, "Pack")
end
function GROUP.crystals(c, cf)
	c.solid(V3(7, 5, 6), cf * CFrame.new(0, 2, 0) * A(0, 0.4, 0), c.wall, c.mat, "Rock")
	for k = 0, 4 do
		local tall = 15 - math.abs(k - 2) * 3.4
		c.deco(V3(tall * 0.24, tall, tall * 0.24), cf * CFrame.new((k - 2) * 2.5, tall * 0.42, (k % 2) * 2 - 1) * A((k % 2 - 0.5) * 0.2, k, (2 - k) * 0.24), pale(c.glow, 0.1 + (k % 3) * 0.12), M.Glass, "Crystal", false, nil, "crystal_shard")
	end
	c.lamp(cf * CFrame.new(0, 7, -3), 0.9, c.glow, 46)
end
function GROUP.frozen(c, cf)
	-- (somebody the cold kept)
	c.solid(V3(9, 14, 7), cf * CFrame.new(0, 6.8, 0) * A(0, 0.3, 0), rgb(176, 216, 238), M.Ice, "IceBlock", nil, { transparency = 0.35, role = false })
	c.deco(V3(2.6, 5, 1.6), cf * CFrame.new(0, 5.4, 0), rgb(54, 66, 88), M.Slate, "Frozen")
	c.deco(V3(1.7, 1.7, 1.7), cf * CFrame.new(0, 9, 0), rgb(54, 66, 88), M.Slate, "Frozen")
	c.deco(V3(1, 6, 0.5), cf * CFrame.new(2.4, 7.4, -0.6) * A(0, 0, -0.5), rgb(70, 84, 108), M.Metal, "Frozen")
	for k = -1, 1, 2 do
		c.deco(V3(4, 9, 4), cf * CFrame.new(k * 6, 3.6, 1.5) * A(0.1, k, k * -0.24), rgb(202, 232, 246), M.Ice, "IcePillar")
	end
	c.deco(V3(15, 1.4, 11), cf * CFrame.new(0, 0.4, 0), rgb(232, 240, 248), M.Snow, "Drift")
	c.lamp(cf * CFrame.new(0, 7, -5.4), 0.7, c.glow, 38)
end
function GROUP.smithy(c, cf)
	c.solid(V3(10, 13, 6), cf * CFrame.new(-3, 6.5, 5), dark(c.trim, 0.1), M.Brick, "Furnace")
	c.deco(V3(5.4, 5, 0.6), cf * CFrame.new(-3, 4, 1.8), rgb(255, 132, 50), M.CrackedLava, "FurnaceMouth")
	c.deco(V3(6, 12, 5), cf * CFrame.new(-3, 19, 5), dark(c.trim, 0.25), M.Brick, "Chimney", true)
	c.deco(V3(8, 1.4, 1.4), cf * CFrame.new(-3, 7.4, 1.4), IRON, M.Metal, "Lintel")
	c.solid(V3(5, 3, 3.6), cf * CFrame.new(5.4, 1.5, -1.4), IRON, M.Metal, "Anvil", nil, { role = "anvil" })
	c.deco(V3(5.6, 1.2, 3.4), cf * CFrame.new(6, 0.7, 5), rgb(196, 150, 84), M.Metal, "Ingots", false, nil, "ingot_stack")
	c.lamp(cf * CFrame.new(-3, 4.4, -1), 0.8, rgb(255, 146, 66), 46)
end
function GROUP.gears(c, cf)
	c.solid(V3(12, 6, 5), cf * CFrame.new(0, 3, 4), dark(c.trim, 0.2), M.Metal, "Engine")
	for k, g in { { -5, 11, 13 }, { 5.4, 9, 9 }, { 2, 17, 7 } } do
		c.deco(V3(1.6, g[3], g[3]), cf * CFrame.new(g[1], g[2], 2.4 - k * 0.6) * A(0, math.pi / 2, 0), if k == 2 then GOLD else rgb(150, 116, 74), M.Metal, "Gear", true, CYL, "gear")
	end
	c.deco(V3(14, 1.6, 1.6), cf * CFrame.new(0, 5.6, -1.4), GOLD, M.Metal, "Pipe")
	c.lamp(cf * CFrame.new(0, 7.4, -2), 1, c.warm, 40)
end
function GROUP.nest(c, cf)
	c.solid(V3(11, 3, 10), cf * CFrame.new(0, 1, 0), dark(c.wall, 0.12), c.mat, "NestBank", nil, { role = false })
	for k = 0, 5 do
		local a, tall = k * 1.05, 4 + (k % 3) * 1.8
		c.deco(V3(tall * 0.84, tall, tall * 0.84), cf * CFrame.new(math.cos(a) * 4, 2 + tall / 2, math.sin(a) * 3.6) * A(math.sin(a) * 0.16, a, math.cos(a) * -0.16), if k % 3 == 0 then pale(c.glow, 0.5) else rgb(216, 210, 184), M.SmoothPlastic, "EggSac", false, BALL)
	end
	c.deco(V3(9, 4, 4), cf * CFrame.new(-5, 16.6, 3) * A(0, 0.3, math.pi / 2), rgb(204, 198, 182), M.Fabric, "Cocoon", true, nil, "cocoon")
	c.deco(V3(0.4, 12, 0.4), cf * CFrame.new(-5, 27, 3), rgb(216, 212, 200), M.Fabric, "Strand", false, nil, false)
	c.lamp(cf * CFrame.new(1, 6, -5), 0.8, c.glow, 38)
end
function GROUP.bones(c, cf)
	-- (a skull as big as a cart, and what is left behind it)
	c.solid(V3(9, 8, 10), cf * CFrame.new(0, 4, -1) * A(0.05, 0.3, 0.08), BONE, M.Limestone, "GreatSkull", nil, { role = "skull" })
	for k = 0, 2 do
		for s = -1, 1, 2 do
			c.deco(V3(1.3, 11 - k * 2, 1.7), cf * CFrame.new(s * (5.6 - k * 0.7), 4.6 - k, 6 + k * 2.6 - 2) * A(0, 0, s * 0.34), dark(BONE, 0.06), M.Limestone, "RibBone", true)
		end
	end
	c.deco(V3(4, 2, 4), cf * CFrame.new(6.6, 0.8, -4), BONE, M.Limestone, "BonePile", false, nil, "bone_pile")
	c.lamp(cf * CFrame.new(0, 7, -7), 0.7, c.glow, 34)
end
function GROUP.shrooms(c, cf)
	for k, q in { { 0, 0, 15 }, { -7, 3, 10 }, { 6, 4, 8 } } do
		local at = cf * CFrame.new(q[1], 0, q[2])
		local h = q[3]
		if k == 1 then
			c.solid(V3(h, 3.6, 3.6), at * CFrame.new(0, h / 2, 0) * A(0, 0, math.pi / 2 + 0.06), rgb(222, 208, 182), M.SmoothPlastic, "MushroomStem", CYL, { role = "mushroom_stem" })
		else
			c.deco(V3(h, 2.4, 2.4), at * CFrame.new(0, h / 2, 0) * A(0, 0, math.pi / 2 - 0.08), rgb(222, 208, 182), M.SmoothPlastic, "MushroomStem", false, CYL, "mushroom_stem")
		end
		c.deco(V3(h * 0.86, h * 0.44, h * 0.86), at * CFrame.new(0, h + 0.4, 0), if k == 2 then rgb(94, 146, 190) else rgb(196, 86, 78), M.SmoothPlastic, "MushroomCap", true, BALL, "mushroom_cap")
	end
	c.deco(V3(13, 0.5, 10), cf * CFrame.new(0, 0.2, 1), rgb(84, 122, 74), M.Grass, "MossBed")
	c.lamp(cf * CFrame.new(0, 11, -3), 0.8, c.glow, 44)
end
function GROUP.shrine(c, cf)
	c.solid(V3(12, 8, 6), cf * CFrame.new(0, 4.4, 3), rgb(150, 56, 46), M.Wood, "Shrine", nil, { role = "shrine" })
	for s = -1, 1, 2 do
		c.deco(V3(2.2, 4.4, 2.2), cf * CFrame.new(s * 6.4, 2.2, -4.4), pale(c.trim, 0.24), M.Slate, "Lantern", false, nil, "stone_lantern")
	end
	c.lamp(cf * CFrame.new(6.4, 5.6, -4.4), 1.4, c.warm, 38)
	c.deco(V3(8, 1, 3), cf * CFrame.new(0, 0.5, -2), pale(c.trim, 0.16), M.Slate, "Step")
end
function GROUP.idol(c, cf)
	-- (a head of stone somebody carved, half sunk)
	local stone = rgb(128, 136, 116)
	c.solid(V3(10, 13, 9), cf * CFrame.new(0, 5.6, 1) * A(-0.12, 0.14, 0.06), stone, M.Slate, "Idol", nil, { role = false })
	local f = cf * A(-0.12, 0.14, 0.06)
	c.deco(V3(11.6, 3, 10), f * CFrame.new(0, 11.4, 1), dark(stone, 0.1), M.Slate, "Idol", true)
	c.deco(V3(2.6, 5, 2.4), f * CFrame.new(0, 6.4, -4.2), pale(stone, 0.06), M.Slate, "Idol")
	c.deco(V3(9, 1.7, 1.8), f * CFrame.new(0, 9.2, -3.8), dark(stone, 0.06), M.Slate, "Idol")
	for s = -1, 1, 2 do
		c.deco(V3(2.4, 1.3, 0.5), f * CFrame.new(s * 2.7, 7.6, -3.7), c.glow:Lerp(BLACK, 0.1), M.Neon, "IdolEye")
	end
	c.deco(V3(5.4, 1.2, 0.6), f * CFrame.new(0, 2.6, -3.8), dark(stone, 0.5), M.Slate, "Idol")
	c.deco(V3(10, 1.4, 8), f * CFrame.new(1, 13.2, 1), rgb(88, 132, 70), M.Grass, "Moss")
	c.lamp(cf * CFrame.new(0, 7, -8), 0.6, c.glow, 34)
end
function GROUP.statue(c, cf)
	c.solid(V3(9, 3, 8), cf * CFrame.new(0, 1.5, 1), dark(c.trim, 0.1), c.trimMat, "Plinth")
	c.deco(V3(6.6, 20, 6), cf * CFrame.new(0, 13, 1), pale(c.trim, 0.28), M.Slate, "Statue", true, nil, "statue_guardian")
	for s = -1, 1, 2 do
		c.deco(V3(6, 1.6, 1.6), cf * CFrame.new(s * 7, 3, -2.4) * A(0, 0, math.pi / 2), IRON, M.Metal, "Brazier", false, CYL, "brazier")
	end
	c.lamp(cf * CFrame.new(7, 7.2, -2.4), 1.7, c.warm, 44, "flame")
	c.lamp(cf * CFrame.new(-7, 7.2, -2.4), 1.7, c.warm, 0, "flame")
end
function GROUP.study(c, cf)
	c.solid(V3(12, 15, 3.2), cf * CFrame.new(-1, 7.5, 6), rgb(104, 72, 48), M.Wood, "Shelf", nil, { role = "bookshelf" })
	c.solid(V3(9, 3.6, 4.4), cf * CFrame.new(0, 1.8, -2.4), WOOD, M.WoodPlanks, "Desk", nil, { role = false })
	c.deco(V3(10, 0.5, 5.2), cf * CFrame.new(0, 3.8, -2.4), dark(WOOD, 0.25), M.Wood, "DeskTop")
	c.deco(V3(3.4, 0.5, 2.4), cf * CFrame.new(-1.4, 4.3, -2.6) * A(0, 0.2, 0), rgb(236, 226, 200), M.SmoothPlastic, "OpenBook")
	for k = 0, 2 do
		c.deco(V3(2, 0.8, 2.8), cf * CFrame.new(6.6, 0.5 + k * 0.8, 1.6) * A(0, k * 0.4, 0), ({ rgb(150, 60, 52), rgb(56, 86, 130), rgb(200, 158, 88) })[k + 1], M.Fabric, "Books")
	end
	c.deco(V3(2.8, 3.4, 2.8), cf * CFrame.new(-0.6, 1.7, 2), rgb(120, 48, 48), M.Fabric, "Stool")
	c.lamp(cf * CFrame.new(3.2, 5, -2.4), 1, c.warm, 36, "candle")
end
function GROUP.hoard(c, cf)
	c.solid(V3(6, 4.4, 4.2), cf * CFrame.new(0, 2.2, 1) * A(0, 0.2, 0), WOOD, M.Wood, "Chest", nil, { role = "treasure_chest" })
	c.deco(V3(13, 2.4, 10), cf * CFrame.new(1, 0.6, 1), GOLD, M.Metal, "Gold", false, BALL)
	c.deco(V3(6, 2.6, 5), cf * CFrame.new(-6, 0.8, -1), pale(GOLD, 0.1), M.Metal, "Gold", false, BALL)
	c.deco(V3(2, 3.4, 2), cf * CFrame.new(5.4, 2.6, -2) * A(0.2, 0, 0.24), rgb(196, 204, 214), M.Metal, "Urn")
	c.deco(V3(0.7, 9, 0.5), cf * CFrame.new(4.4, 5, 3) * A(0.1, 0.3, -0.16), rgb(206, 214, 224), M.Metal, "HoardBlade")
	c.lamp(cf * CFrame.new(0, 6.4, -3), 0.7, GOLD, 34)
end
function GROUP.lava(c, cf)
	c.solid(V3(6, 9, 5), cf * CFrame.new(-5, 4, 3) * A(0.06, 0.5, 0.1), c.wall, M.Basalt, "Rock")
	c.deco(V3(0.3, 13, 13), cf * CFrame.new(1, 0.16, 0) * A(0, 0, math.pi / 2), rgb(214, 78, 30), M.CrackedLava, "LavaPool", false, CYL)
	for k = 0, 5 do
		local a = k * 1.05 + 0.3
		c.deco(V3(4.6, 2.4 + k % 3, 3.4), cf * CFrame.new(1 + math.cos(a) * 6.6, 0.9, math.sin(a) * 6.6) * A(0.1, -a, 0.1), dark(c.wall, 0.1 * (k % 2)), M.Basalt, "LavaRim")
	end
	c.lamp(cf * CFrame.new(1, 3, 0), 0.6, rgb(255, 130, 54), 48)
end
function GROUP.column(c, cf)
	c.solid(V3(16, 6.4, 6.4), cf * CFrame.new(-4, 7.6, 3) * A(0, 0, math.pi / 2), pale(c.trim, 0.2), c.trimMat, "BrokenColumn", CYL, { role = "column_broken" })
	c.solid(V3(12, 5.8, 5.8), cf * CFrame.new(5, 2.8, -1) * A(0, 0.5, 0), pale(c.trim, 0.14), c.trimMat, "ColumnDrum", CYL, { role = "column_drum" })
	c.deco(V3(7, 3, 7), cf * CFrame.new(-4, 1.4, -4.6) * A(0.2, 0.5, 0.1), pale(c.trim, 0.2), c.trimMat, "Capital", false, nil, "capital_block")
	c.lamp(cf * CFrame.new(2, 6, -5), 0.7, c.glow, 38)
end
function GROUP.corals(c, cf)
	c.solid(V3(9, 4, 8), cf * CFrame.new(0, 1.6, 0), c.wall, c.mat, "Rock")
	local tints = { rgb(238, 126, 140), rgb(246, 182, 96), rgb(150, 124, 220), rgb(96, 206, 196) }
	for k = 0, 5 do
		local a, tall = k * 1.05, 6 + (k % 3) * 3
		c.deco(V3(tall * 0.4, tall, tall * 0.4), cf * CFrame.new(math.cos(a) * 4, 2 + tall * 0.44, math.sin(a) * 3.4) * A(math.sin(a) * 0.3, a, math.cos(a) * -0.3), tints[k % 4 + 1], M.Slate, "Coral", false, nil, "coral_branch")
	end
	c.lamp(cf * CFrame.new(0, 8, -4), 0.8, c.glow, 42)
end
function GROUP.deadwood(c, cf)
	c.solid(V3(2.6, 20, 2.6), cf * CFrame.new(-2, 9.8, 1) * A(0, 0.4, 0.05), rgb(104, 90, 80), M.Wood, "DeadTree", nil, { role = "tree_dead" })
	c.deco(V3(12, 2.2, 2.2), cf * CFrame.new(3, 1, -3) * A(0, 0.4, 0), rgb(112, 96, 84), M.Wood, "FallenTrunk", false, CYL)
	for k = 0, 2 do
		c.deco(V3(5 - k, 2, 4.4 - k), cf * CFrame.new(5, 1 + k * 1.8, 4) * A(0, k, 0), pale(c.trim, 0.14 + k * 0.05), M.Slate, "Cairn")
	end
	c.lamp(cf * CFrame.new(5, 7.6, 4), 1, c.warm, 34)
end
function GROUP.blocks(c, cf)
	if c.look[1] == "blocks" then
		WALL.blocks(c, cf * CFrame.new(0, 0, 2), 26, 20, 9)
		return
	end
	for k, q in { { -4, 0, 7 }, { 4.4, 1, 5.6 } } do
		c.solid(V3(q[3], q[3] * 0.8, q[3]), cf * CFrame.new(q[1], q[3] * 0.4, q[2]) * A(0, k * 0.4, 0), pale(c.wall, 0.1 * k), c.mat, "CutStone")
	end
	c.deco(V3(5.4, 4.4, 5.4), cf * CFrame.new(-3.4, 7.8, 0.4) * A(0, 0.8, 0), pale(c.wall, 0.16), c.mat, "CutStone")
	c.lamp(cf * CFrame.new(4.4, 6, 1), 1.2, c.warm, 34, "lantern_cage")
end
Spaces.WALL, Spaces.GROUP = WALL, GROUP

-- ── the hall ─────────────────────────────────────────────────────────────────────
function Spaces.build(b: any, room: any, S: any, mark: any, arch: string, spare: number): number
	local look = LOOK[b.theme]
	if not look or spare < 60 then
		return 0
	end
	local W, D, H = room.W, room.D, room.H
	local r = b.rand
	local start = b.count
	local own = S.trim
	local c: any = {
		look = look, glow = S.light, wall = pale(S.wall[1], 0.05), mat = S.wall[2],
		trim = if own then own[1] else dark(S.wall[1], 0.2), trimMat = if own then own[2] else S.wall[2],
		warm = if S.light.R > S.light.B then S.light:Lerp(rgb(255, 196, 120), 0.5) else rgb(255, 184, 104),
	}
	c.r = function(a: number?, z: number?): number
		return r(a or 0, z or 1)
	end
	c.solid = function(size, cf, color, mat, name, shape, o): BasePart
		local opts = if o then table.clone(o) else {}
		opts.name, opts.shape = name, shape
		return mark(room, b:solid(size, cf, color, mat, opts))
	end
	c.deco = function(size, cf, color, mat, name, shadow, shape, role): BasePart
		-- (a thing you could walk through, further from anything solid than a stride or two, is made solid itself)
		local reach = (size / 2).Magnitude
		local at = cf.Position
		if at.Y - reach < room.floorY + 14.5 and at.Y + size.Y / 2 > room.floorY + 0.7 then
			local near = math.huge
			for _, box in room.blocks do
				local l = box.cf:PointToObjectSpace(at)
				near = math.min(near, V3(math.max(math.abs(l.X) - box.half.X, 0), math.max(math.abs(l.Y) - box.half.Y, 0), math.max(math.abs(l.Z) - box.half.Z, 0)).Magnitude)
			end
			if near > 6.8 then
				return mark(room, b:solid(size, cf, color, mat, { name = name, shape = shape, role = role }))
			end
		end
		return b:deco(size, cf, color, mat, { name = name, shadow = shadow, shape = shape, role = role })
	end
	c.lamp = function(cf, size, color, range, role)
		if range > 0 then
			b:glow(cf.Position, size, color, range, 1.5, BALL, role or "flame")
		else
			b:deco(V3(size, size, size), cf, color, M.Neon, { shape = BALL, name = "Light", role = role })
		end
	end
	local sky = S.sky ~= nil and S.sky ~= false
	local roof = if sky then "none" else look[2]
	local ceiling = S.roof or S.wall

	-- (clear of what stands there already, and of every way in or out)
	local function clear(x: number, z: number, hx: number, hz: number): boolean
		if math.abs(x) - hx < 8 or math.abs(x) + hx > W / 2 - 1 or z - hz < 22 or z + hz > D - 18 then
			return false
		end
		if room.index == 1 and z - hz < 40 and math.abs(x) - hx < 26 then
			return false
		end
		-- (a hall with a high ground keeps that side, and the back way behind it, to itself)
		local high = room.plan and room.plan.ledge
		if high and x * high.side + hx > 8 then
			return false
		end
		if room.midSpot then
			local at = room:at(x, 0, z)
			if math.abs(at.X - room.midSpot.X) < hx + 34 and math.abs(at.Z - room.midSpot.Z) < hz + 32 then
				return false
			end
		end
		for key, sx in { left = -1, right = 1 } do
			for _, g in (room.gaps and room.gaps[key]) or {} do
				if math.abs(z - g) < hz + 20 and sx * x + hx > W / 2 - 44 then
					return false
				end
			end
		end
		local at = room:at(x, 0, z)
		for _, box in room.blocks do
			local p, h = box.cf.Position, box.half
			local rx, ry, rz = box.cf.RightVector, box.cf.UpVector, box.cf.LookVector
			local ex = math.abs(rx.X) * h.X + math.abs(ry.X) * h.Y + math.abs(rz.X) * h.Z
			local ez = math.abs(rx.Z) * h.X + math.abs(ry.Z) * h.Y + math.abs(rz.Z) * h.Z
			if math.abs(p.X - at.X) < hx + ex + 9 and math.abs(p.Z - at.Z) < hz + ez + 9 then
				return false
			end
		end
		return true
	end

	-- where the screens stand, and the spaces between them
	local n = if D >= 190 then 2 else 1
	local cuts = {}
	for k = 1, n do
		table.insert(cuts, D * (if n == 1 then 0.5 else 0.12 + 0.27 * k) + r(-4, 4))
	end
	local edges = { 0 }
	for _, z in cuts do
		table.insert(edges, z)
	end
	table.insert(edges, D)
	local low = math.clamp(H * 0.56, OPEN + 2, 30) -- (the roof over the side rooms)
	local sideAt = if W >= 168 then W * 0.3 else nil

	for k, z in cuts do
		-- the great arch over the way through
		local wide = math.clamp(W * 0.22, 36, 58)
		local high = math.clamp(H - 7, 26, 34)
		local p = high / 6.333
		local deep = 9
		local jw, jx = wide * 0.17, wide * 0.465
		if #room.blocks == 0 or (clear(jx, z, jw / 2, deep / 2) and clear(-jx, z, jw / 2, deep / 2)) then
			for s = -1, 1, 2 do
				mark(room, b:solid(V3(jw, high - p, deep - 1.4), room:cf(s * jx, (high - p) / 2, z), c.trim, c.trimMat, { name = "SpaceJamb", cover = true, role = false }))
			end
			b:deco(V3(wide, p, deep), room:cf(0, high - p / 2, z), c.trim, c.trimMat, { name = "SpaceArch", shadow = true, role = arch })
		end
		-- the wall either side of it, in runs, a gap between each and one by the outer wall
		for s = -1, 1, 2 do
			local x = wide * 0.56
			local last = W / 2 - 27
			while last - x > 13 do
				local run = math.min(Spaces.RUN - 2, last - x)
				if last - x - run < 13 + Spaces.GAP and last - x - run > 0 then
					run = math.min(Spaces.RUN, last - x)
				end
				local mid = s * (x + run / 2)
				if clear(mid + s * 9, z, run / 2 - 9, 3) then
					WALL[look[1]](c, room:cf(mid, 0, z + r(-1.5, 1.5)), run, if sky then math.min(H, 24) else low + 1, 7)
				end
				x += run + Spaces.GAP
			end
		end
		-- the roof brought down over it: from wall to wall, higher over the arch
		if roof ~= "none" then
			for s = -1, 1, 2 do
				local x0 = wide * 0.44
				local w2 = W / 2 - x0
				local y = low + 0.5
				local mid = s * (x0 + w2 / 2)
				if roof == "beams" then
					b:deco(V3(w2, 3, 3.4), room:cf(mid, y + 1.5, z), WOOD, M.Wood, { name = "Timber", shadow = true })
					b:deco(V3(w2, H - y - 6, 1.6), room:cf(mid, (H + y) / 2 + 2, z), dark(WOOD, 0.2), M.WoodPlanks, { name = "RoofFill", shadow = true, role = false })
				elseif roof == "leaves" then
					for j = 0, 2 do
						b:deco(V3(w2 * 0.46, 11, 30), room:cf(s * (x0 + w2 * (0.16 + j * 0.34)), y + 7 + (j % 2) * 3, z + (j - 1) * 5) * A(0, j * 0.5, s * 0.1), rgb(66, 108 + j * 8, 64), M.LeafyGrass, { name = "Canopy", shape = BALL, shadow = true, role = "foliage_mass" })
					end
				else
					local tone, mat = ceiling[1], ceiling[2]
					if roof == "ice" then
						tone, mat = rgb(136, 180, 214), M.Glacier
					end
					local tilt = if roof == "slab" then 0 else s * 0.05
					b:deco(V3(w2 + 2, H - y + 4, if roof == "slab" then 6 else 13), room:cf(mid, (H + y) / 2 + 2, z) * A(0, tilt, 0), pale(tone, 0.06), mat, { name = "RoofFall", shadow = true, role = false })
					if roof == "slab" then
						b:deco(V3(w2, 1.8, 7.6), room:cf(mid, y + 0.9, z), c.trim, c.trimMat, { name = "Course" })
					else
						for j = 0, 2 do
							local long = c.r(6, 11)
							b:deco(V3(6, long, 6), room:cf(s * (x0 + w2 * (0.2 + j * 0.3)), math.max(15.4 + long / 2, y + 2 - long * 0.2), z + (j - 1) * 3) * A(0, j, 0), if roof == "bone" then BONE else dark(tone, 0.06), if roof == "bone" then M.Limestone else mat, { name = if roof == "bone" then "RoofBone" else "RoofTooth", role = if roof == "ice" then "icicle" elseif roof == "bone" then false else "stalactite" })
						end
					end
				end
			end
			b:deco(V3(wide + 4, math.max(2, H - high + 3), if roof == "slab" or roof == "beams" then 5 else 11), room:cf(0, (H + high) / 2 + 1, z), pale(ceiling[1], 0.06), ceiling[2], { name = "RoofFall", shadow = true, role = false })
		end
		local _ = k
	end

	-- the side rooms: a wall along each, a low roof over some, and what is in them
	local groups = look[3]
	local g = room.index
	for k = 1, #edges - 1 do
		local z0, z1 = edges[k], edges[k + 1]
		local mid, len = (z0 + z1) / 2, z1 - z0
		for s = -1, 1, 2 do
			if b.count - start > spare - 26 then
				return b.count - start
			end
			if sideAt and len > 60 and (k + (if s > 0 then 1 else 0) + room.index) % 2 == 0 then
				local run = math.clamp(len - 2 * Spaces.GAP - 10, 16, Spaces.RUN)
				if clear(s * sideAt, mid, 3.5, run / 2) then
					WALL[look[1]](c, room:cf(s * sideAt, 0, mid) * A(0, math.pi / 2, 0), run, if sky then 20 else low, 7)
				end
				if roof ~= "none" and roof ~= "leaves" then
					local deepSide = W / 2 - sideAt + 4
					local tone, mat = ceiling[1], ceiling[2]
					b:deco(V3(deepSide, 3.4, len - 16), room:cf(s * (W / 2 - deepSide / 2), low + 2, mid) * A(0, 0, if roof == "slab" or roof == "beams" then 0 else s * 0.07), pale(tone, 0.08), if roof == "beams" then M.WoodPlanks else mat, { name = "LowRoof", shadow = true, role = false })
					for j = -1, 1, 2 do
						b:deco(V3(deepSide, 2.4, 3), room:cf(s * (W / 2 - deepSide / 2), low - 0.4, mid + j * len * 0.24), c.trim, c.trimMat, { name = "LowBeam", role = false })
					end
				end
			end
			-- what is in it: against the outer wall, clear of the wall along it
			for _, f in { 0.3, 0.7, 0.5 } do
				local z = z0 + len * f
				local x = s * (W / 2 - 16)
				if clear(x, z, 8, 7) then
					g += 1
					GROUP[groups[g % #groups + 1]](c, room:cf(x, 0, z) * A(0, s * math.pi / 2, 0))
					break
				end
			end
		end
	end

	-- the breach: where the roof came down
	if roof ~= "none" and spare - (b.count - start) > 16 then
		for _, q in { { 0.24, 0.62 }, { -0.24, 0.34 }, { 0.24, 0.3 }, { -0.24, 0.72 } } do
			local x, z = W * q[1], D * q[2]
			if clear(x, z, 8, 7) then
				c.solid(V3(13, 5, 11), room:cf(x, 1.6, z) * A(0.06, 0.4, 0.08), pale(ceiling[1], 0.12), ceiling[2], "Rubble", nil, { role = false })
				for j = 0, 3 do
					local a = j * 1.57 + 0.5
					b:deco(V3(6, 5 - j * 0.6, 5), room:cf(x + math.cos(a) * 7, 1.6, z + math.sin(a) * 6) * A(0.3, a, 0.2), pale(ceiling[1], 0.06 * j), ceiling[2], { name = "Rubble", role = "ruin_block" })
				end
				b:deco(V3(17, 1.6, 2), room:cf(x + 2, 6.4, z) * A(0, 0.5, 0.5), WOOD, M.Wood, { name = "FallenBeam", shadow = true, role = false })
				b:deco(V3(16, 0.6, 14), room:cf(x, H - 0.5, z) * A(0, 0.4, 0), pale(S.light, 0.72), M.SmoothPlastic, { name = "Breach", role = false })
				b:shaft(room:at(x, 0, z), H - 1, 13, pale(S.light, 0.6), 0)
				b:light(b:deco(V3(1, 1, 1), room:cf(x, math.min(H - 6, 26), z), WHITE, M.SmoothPlastic, { transparency = 1, name = "BreachLight" }), pale(S.light, 0.5), 54, 1.8)
				break
			end
		end
	end
	return b.count - start
end

return Spaces
