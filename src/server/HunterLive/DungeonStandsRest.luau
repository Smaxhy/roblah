--[[
	WHAT STANDS OUT ON THE FLOORS OF THE OTHER GATES (BitLeveling, server; HunterLive/DungeonStands puts them up and
	has the rules). What people (or whatever lives there) were busy with when the Gate opened: a blade half made on the
	anvil, a stall with its wares out, a turnstile, a boat gone down to its seats. As high as a Hunter's eyes, near the
	way through. The higher ranks' are in DungeonStandsHigh.

	Each piece is just what is drawn: how big it is and where its middle lies is measured from the drawing (measure).
		p.s(name, material, color, x, y, z, w, h, d, rx, ry, rz)    solid        p.d(...)   only to look at
		p.sc / p.dc(name, material, color, x, y, z, across, high, rx, ry, rz)    a round one, standing up
		p.sb / p.db(name, material, color, x, y, z, across)         a ball       p.l(x, y, z, across, color, range)   a light
]]
local V3, rgb, M, A, F = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles, CFrame.new
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = A(0, 0, math.rad(90)) -- (a cylinder stood on its end)
local PI = math.pi

local Rest = {}
-- (glass is there to be looked through)
local function clear(mat: Enum.Material): number?
	return if mat == M.Glass then 0.45 else nil
end
-- the pen a piece is drawn with
function Rest.pen(c: any, cf: CFrame): any
	local function at(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
		return cf * F(x, y, z) * A(0, ry or 0, 0) * A(rx or 0, 0, rz or 0)
	end
	local p = {}
	for key, how in { s = "solid", d = "deco" } do
		p[key] = function(name, mat, color, x, y, z, w, h, d, rx, ry, rz)
			c[how](V3(w, h, d), at(x, y, z, rx, ry, rz), color, mat, name, nil, h > 5, math.max(w, d) > math.min(w, d) * 2.6, clear(mat))
		end
		p[key .. "c"] = function(name, mat, color, x, y, z, across, high, rx, ry, rz)
			c[how](V3(high, across, across), at(x, y, z, rx, ry, rz) * UP, color, mat, name, CYL, high > 5, nil, clear(mat))
		end
		p[key .. "b"] = function(name, mat, color, x, y, z, across)
			c[how](V3(across, across, across), at(x, y, z), color, mat, name, BALL, across > 5, nil, clear(mat))
		end
	end
	p.l = function(x, y, z, across, color, range)
		c.lamp(at(x, y, z), across, color, range or 32)
	end
	return p
end
-- { half its length, half its depth, parts, how tall, draw }, from the drawing itself
function Rest.measure(draw: (any) -> ()): { any }
	local x0, x1, z0, z1, top, n = math.huge, -math.huge, math.huge, -math.huge, 0, 0
	local function see(size: Vector3, cf: CFrame)
		n += 1
		local r, u, l, p = cf.RightVector, cf.UpVector, cf.LookVector, cf.Position
		local function half(k: string): number
			return (math.abs((r :: any)[k]) * size.X + math.abs((u :: any)[k]) * size.Y + math.abs((l :: any)[k]) * size.Z) / 2
		end
		local hx, hy, hz = half("X"), half("Y"), half("Z")
		x0, x1 = math.min(x0, p.X - hx), math.max(x1, p.X + hx)
		z0, z1 = math.min(z0, p.Z - hz), math.max(z1, p.Z + hz)
		top = math.max(top, p.Y + hy)
	end
	draw(Rest.pen({ solid = see, deco = see, lamp = function(cf: CFrame, size: number)
		see(V3(size, size, size), cf)
	end }, F(0, 0, 0)))
	local mid = V3((x0 + x1) / 2, 0, (z0 + z1) / 2)
	return { math.ceil((x1 - x0) / 2), math.ceil((z1 - z0) / 2), n, math.ceil(top), function(c: any, cf: CFrame)
		draw(Rest.pen(c, cf * F(-mid)))
	end }
end

local IRON, STEEL, WOOD, PLANK, ROPE, FIRE, GOLD, WHITE = rgb(52, 50, 56), rgb(128, 134, 146), rgb(104, 70, 42), rgb(142, 98, 58), rgb(178, 146, 98), rgb(255, 150, 62), rgb(214, 162, 62), rgb(232, 228, 218)
local MOLTEN, LEAF, BONE = rgb(255, 112, 36), rgb(62, 116, 56), rgb(218, 206, 178)
local DRAW: { [string]: { (any) -> () } } = {}

DRAW.forge = {
	-- the anvil, a blade half made on it and still hot; the hammer leaning; the trough it hissed in
	function(p)
		p.s("AnvilFoot", M.Wood, WOOD, 0, 1.4, 0, 5, 2.8, 4)
		p.s("Anvil", M.Metal, IRON, 0, 3.6, 0, 7, 1.9, 3)
		p.dc("Horn", M.Metal, IRON, -4.4, 3.8, 0, 1.5, 2.6, 0, 0, PI / 2)
		p.d("HotBlade", M.Neon, MOLTEN, 0.6, 4.75, 0, 8.4, 0.35, 1.2, 0, 0.16, 0)
		p.d("Tang", M.Metal, STEEL, 5.6, 4.7, -0.8, 2.4, 0.5, 0.6, 0, 0.16, 0)
		p.d("Handle", M.Wood, PLANK, 4.4, 2.6, 2.6, 0.7, 7, 0.7, 0, 0, -0.5)
		p.d("HammerHead", M.Metal, STEEL, 6, 5.6, 2.6, 4.4, 2.4, 2.4, 0, 0, -0.5)
		p.s("Trough", M.Wood, WOOD, -1, 1.5, -6, 9, 3, 3.6)
		p.d("Quench", M.Glass, rgb(96, 150, 170), -1, 2.9, -6, 8, 0.4, 2.6)
		p.d("QuenchedBlade", M.Neon, rgb(255, 176, 90), 1.8, 3.8, -6, 0.5, 3.6, 1, 0, 0, 0.4)
		p.l(0.6, 6, 0, 1, MOLTEN, 30)
	end,
	-- the pour: a ladle in its frame, three moulds, the metal still moving in them
	function(p)
		for s = -1, 1, 2 do
			p.s("LadleFrame", M.Metal, rgb(136, 100, 52), s * 4.6, 6, 3, 1.4, 12, 1.6)
		end
		p.d("LadleBeam", M.Metal, IRON, 0, 12, 3, 11.4, 1.4, 1.6)
		p.sc("Ladle", M.Metal, IRON, 0, 7.8, 2.4, 6, 5, -0.35)
		p.dc("LadleLip", M.Neon, MOLTEN, 0, 10.1, 1.5, 4.8, 0.7, -0.35)
		p.dc("Pour", M.Neon, MOLTEN, 0, 5.6, -1.6, 0.9, 6)
		for k = -1, 1 do
			p.s("Mould", M.Basalt, rgb(58, 50, 50), k * 5, 1.2, -4, 4.2, 2.4, 6)
			p.d("MouldMetal", M.Neon, MOLTEN:Lerp(rgb(150, 40, 20), math.abs(k) * 0.4), k * 5, 2.5, -4, 2.8, 0.3, 4.6)
		end
		p.l(0, 5, -4, 1.4, MOLTEN, 36)
	end,
	-- the rack: tongs, hammers, a shield not yet beaten round, and ingots stacked beside it
	function(p)
		p.s("RackEnd", M.Wood, WOOD, -5.4, 4.6, 0, 1.2, 9.2, 3)
		p.s("RackEnd", M.Wood, WOOD, 5.4, 4.6, 0, 1.2, 9.2, 3)
		p.d("RackBar", M.Metal, IRON, 0, 8.2, 0, 12, 0.8, 0.8)
		p.d("RackBar", M.Metal, IRON, 0, 3.4, 0, 12, 0.8, 0.8)
		for k = 0, 2 do
			p.d("Haft", M.Wood, PLANK, -3.6 + k * 2.2, 5.6, -0.9, 0.5, 6, 0.5, 0, 0, 0.05)
			p.d("Head", M.Metal, if k == 1 then rgb(136, 100, 52) else STEEL, -3.6 + k * 2.2, 8.4, -0.9, 1.8, 1.8, 1.4)
		end
		p.dc("RoughShield", M.Metal, rgb(156, 112, 60), 3.4, 5.4, -1.2, 5, 0.6, PI / 2 - 0.2)
		p.s("Ingots", M.Metal, GOLD, 9.4, 1.2, -1, 4.4, 2.4, 6, 0, 0.1)
		p.d("Ingots", M.Metal, rgb(236, 188, 90), 9.4, 3, -1, 3, 1.3, 4.6, 0, -0.2)
	end,
}
DRAW.toybox = {
	-- a castle of blocks, a tin soldier on guard
	function(p)
		local C = { rgb(196, 48, 48), rgb(52, 112, 192), rgb(236, 180, 48), rgb(66, 150, 76) }
		for k = 0, 3 do
			p.s("Block", M.Wood, C[k + 1], -6 + k * 4, 2, (k % 2) * 1.2, 4, 4, 4, 0, (k - 1.5) * 0.12)
		end
		p.s("Block", M.Wood, C[3], -4, 6, 0.6, 4, 4, 4, 0, 0.2)
		p.s("Block", M.Wood, C[2], 4, 6, 0.6, 4, 4, 4, 0, -0.15)
		p.d("Arch", M.Wood, C[1], 0, 9, 0.6, 12, 2, 4)
		p.dc("Turret", M.Wood, C[4], 0, 12, 0.6, 3.4, 4)
		p.dc("Soldier", M.SmoothPlastic, C[1], 0, 3, -4.4, 2.2, 3.6)
		p.db("SoldierHead", M.SmoothPlastic, rgb(240, 206, 170), 0, 5.6, -4.4, 1.9)
		p.dc("Busby", M.SmoothPlastic, rgb(30, 30, 38), 0, 7.1, -4.4, 1.9, 1.9)
	end,
	-- the wind-up duck, its key still turning
	function(p)
		p.s("Duck", M.SmoothPlastic, rgb(250, 200, 56), 0, 3.4, 0, 9, 5, 6)
		p.sb("DuckHead", M.SmoothPlastic, rgb(250, 206, 70), -4.4, 8, 0, 5)
		p.d("Bill", M.SmoothPlastic, rgb(238, 126, 40), -7.4, 7.6, 0, 2.6, 1, 2.6)
		p.d("Tail", M.SmoothPlastic, rgb(238, 184, 46), 5, 5.4, 0, 3, 3, 4, 0, 0, 0.6)
		for s = -1, 1, 2 do
			p.dc("DuckWheel", M.Wood, rgb(196, 48, 48), s * 3, 1.4, -3.6, 2.8, 1, PI / 2)
			p.d("Wing", M.SmoothPlastic, rgb(238, 184, 46), 0.8, 4.2, s * 3.2, 4.6, 2.6, 0.6)
			p.db("DuckEye", M.SmoothPlastic, rgb(28, 28, 36), -6, 9, s * 1.6, 1)
		end
		p.d("KeyStem", M.Metal, GOLD, 1, 7, 0, 0.7, 3.4, 0.7)
		p.d("Key", M.Metal, GOLD, 1, 9.2, 0, 4.6, 2.2, 0.7, 0, 0.5)
	end,
}
DRAW.slime = {
	-- a bubble as big as a room with somebody's gear floating in it
	function(p)
		p.sc("SlimeFoot", M.SmoothPlastic, rgb(58, 146, 78), 0, 0.6, 0, 12, 1.6)
		p.db("Bubble", M.Glass, rgb(120, 236, 140), 0, 6, 0, 10.5)
		p.d("LostSword", M.Metal, STEEL, -1, 6.4, 0, 0.7, 6, 0.4, 0.3, 0.4, 0.7)
		p.d("LostHilt", M.Metal, GOLD, 1, 4.4, 0.6, 2.4, 0.6, 0.6, 0.3, 0.4, 0.7)
		p.d("LostPack", M.Fabric, rgb(150, 84, 46), 1.8, 7.4, -1, 2.6, 2.8, 1.8, 0.4, 0.8, 0.2)
		p.db("Drop", M.SmoothPlastic, rgb(96, 210, 116), -6, 1.4, -4, 3)
		p.db("Drop", M.SmoothPlastic, rgb(96, 210, 116), 6.4, 1, -2.6, 2.2)
		p.l(0, 6, 0, 1.4, rgb(130, 255, 150), 34)
	end,
	-- barrels the slime got into: it stands out of them like dough
	function(p)
		for k = 0, 2 do
			local x, z = -4.6 + k * 4.6, (k % 2) * 3 - 1
			p.sc("Barrel", M.Wood, WOOD, x, 3, z, 4.4, 6, 0, 0, if k == 2 then 0.12 else 0)
			p.dc("Hoop", M.Metal, IRON, x, 4.4, z, 4.7, 0.6, 0, 0, if k == 2 then 0.12 else 0)
			p.db("Dough", M.SmoothPlastic, if k == 1 then rgb(86, 176, 230) else rgb(96, 210, 116), x, 6.6, z, 4.8)
			p.db("Dough", M.SmoothPlastic, if k == 1 then rgb(120, 200, 246) else rgb(130, 232, 146), x + 1, 8.6, z - 0.6, 2.6)
		end
		p.d("SlimeRun", M.SmoothPlastic, rgb(96, 210, 116), -4.4, 3, -3.4, 1.8, 5.6, 0.7)
		p.l(0, 8.6, 1, 0.8, rgb(130, 255, 150), 28)
	end,
}
DRAW.market = {
	-- the well the market grew round: a tiled roof on two posts, the bucket half way up
	function(p)
		local STONE, TILE = rgb(134, 122, 106), rgb(142, 72, 52)
		p.sc("WellStep", M.Cobblestone, rgb(112, 102, 90), 0, 0.4, 0, 12.4, 0.8)
		p.sc("WellRing", M.Cobblestone, STONE, 0, 2.3, 0, 8.4, 3.8)
		p.dc("WellKerb", M.Slate, rgb(164, 152, 134), 0, 4.3, 0, 9, 0.6)
		p.dc("WellWater", M.Glass, rgb(66, 140, 156), 0, 4.55, 0, 6.6, 0.3)
		for s = -1, 1, 2 do
			p.d("WellPost", M.Wood, WOOD, s * 4.1, 7.4, 0, 0.9, 11.4, 0.9)
			p.d("WellRoof", M.Brick, TILE, 0, 13.2, s * 2.2, 11.6, 0.6, 5.6, s * 0.62)
		end
		p.d("WellRidge", M.Wood, WOOD, 0, 14.7, 0, 12.2, 0.8, 0.8)
		p.d("WellBeam", M.Wood, PLANK, 0, 9.6, 0, 9.6, 0.9, 0.9)
		p.d("WellCrank", M.Metal, rgb(120, 120, 126), 5.2, 9, 0, 0.5, 2, 0.5)
		p.d("WellRope", M.Fabric, rgb(196, 170, 120), 0.4, 7.9, 0, 0.3, 2.8, 0.3)
		p.dc("Bucket", M.WoodPlanks, PLANK, 0.4, 5.9, 0, 2, 2)
		p.s("Sack", M.Fabric, rgb(170, 150, 110), -4.9, 1.7, 3.8, 2.8, 2.4, 2.4, 0, 0.5, 0.1)
		p.db("Pot", M.Sandstone, rgb(178, 92, 52), 4.9, 2, -3.4, 2.6)
		p.l(-4.1, 6.6, -1.4, 1.4, FIRE, 34)
	end,
	-- a stall under its awning, the wares still out, the lamp still lit
	function(p)
		p.s("Counter", M.WoodPlanks, PLANK, 0, 1.8, 0, 13, 3.6, 4)
		for s = -1, 1, 2 do
			p.d("StallPost", M.Wood, WOOD, s * 6, 5.6, 2.6, 0.9, 11.2, 0.9)
			p.d("StallPost", M.Wood, WOOD, s * 6, 4.6, -2.4, 0.9, 9.2, 0.9)
		end
		for k = -2, 2 do
			p.d("Awning", M.Fabric, if k % 2 == 0 then rgb(172, 40, 44) else rgb(232, 214, 176), k * 2.8, 10.4, 0, 2.8, 0.5, 7.4, 0.28)
		end
		p.db("Melon", M.SmoothPlastic, rgb(80, 150, 60), -4.4, 4.6, -0.4, 2.2)
		p.db("Melon", M.SmoothPlastic, rgb(214, 120, 44), -2.2, 4.4, 0.4, 1.8)
		p.dc("Jar", M.Glass, rgb(80, 190, 210), 1, 4.8, 0, 1.6, 2.4)
		p.d("Cloth", M.Fabric, rgb(96, 60, 140), 4, 4.1, -0.6, 3.6, 1, 3.4)
		p.l(6, 8, -3, 1.4, FIRE, 32)
	end,
	-- a hand cart, over on one wheel, pots everywhere
	function(p)
		p.s("Cart", M.WoodPlanks, PLANK, 0, 3.4, 0, 9, 3, 5.4, 0, 0, 0.22)
		p.dc("CartWheel", M.Wood, WOOD, 1, 2.6, -3.4, 5.4, 0.9, PI / 2)
		p.dc("CartWheel", M.Wood, WOOD, 1, 2.6, 3.4, 5.4, 0.9, PI / 2)
		p.d("Shaft", M.Wood, WOOD, 7, 4.6, -2, 7, 0.7, 0.7, 0, 0, 0.22)
		p.d("Shaft", M.Wood, WOOD, 7, 4.6, 2, 7, 0.7, 0.7, 0, 0, 0.22)
		local C = { rgb(178, 92, 52), rgb(60, 128, 140), rgb(206, 150, 70) }
		for k = 0, 4 do
			p.db("Pot", M.Sandstone, C[k % 3 + 1], -3 + k * 1.5, 5.8 + (k % 2) * 0.6, (k % 2) * 2 - 1, 2.6)
		end
		p.db("SpiltPot", M.Sandstone, C[1], -7, 1.4, -2, 3)
		p.d("Rug", M.Fabric, rgb(172, 40, 44), -5.4, 2.6, 1.4, 1, 5, 4.4, 0, 0, 0.5)
	end,
}
DRAW.subway = {
	-- the way in: two turnstiles and the box the man sold tickets from
	function(p)
		for k = 0, 1 do
			p.s("Turnstile", M.Metal, STEEL, -7 + k * 5, 2.2, 0, 1.6, 4.4, 5)
			p.d("Arm", M.Metal, rgb(214, 218, 224), -5.2 + k * 5, 3.4, -0.6, 2.4, 0.5, 0.5)
			p.d("Arm", M.Metal, rgb(214, 218, 224), -5.4 + k * 5, 2.4, 0.2, 2.2, 0.5, 0.5, 0, 0, -0.6)
			p.d("Lamp", M.Neon, if k == 0 then rgb(90, 230, 130) else rgb(240, 70, 60), -7 + k * 5, 4.6, -1.8, 1, 0.5, 1)
		end
		p.s("TicketBox", M.SmoothPlastic, rgb(34, 92, 78), 5, 4.6, 0.4, 6, 9.2, 6)
		p.d("Window", M.Glass, rgb(190, 226, 210), 5, 6.2, -2.7, 4.2, 3, 0.4)
		p.d("BoxRoof", M.Metal, rgb(24, 62, 54), 5, 9.6, 0.4, 7, 0.9, 7)
		p.d("BoxSign", M.Neon, rgb(255, 226, 140), 5, 8.4, -2.8, 4.6, 0.9, 0.3)
		p.l(5, 6.4, -3.8, 0.8, rgb(255, 226, 150), 30)
	end,
	-- a bench, a paper stand, and the clock that stopped
	function(p)
		p.s("Bench", M.WoodPlanks, PLANK, -4, 1.8, 0, 9, 0.9, 3)
		p.d("BenchBack", M.WoodPlanks, PLANK, -4, 3.9, 1.5, 9, 2.6, 0.5, -0.12)
		p.d("BenchLeg", M.Metal, IRON, -7.4, 0.8, 0, 0.7, 1.6, 2.6)
		p.d("BenchLeg", M.Metal, IRON, -0.6, 0.8, 0, 0.7, 1.6, 2.6)
		p.d("Coat", M.Fabric, rgb(120, 60, 52), -6, 2.8, 0.2, 2.8, 1.1, 2.4, 0, 0.4)
		p.s("PaperStand", M.Metal, rgb(34, 92, 78), 4, 2.6, 0, 3.4, 5.2, 2.8)
		for k = 0, 2 do
			p.d("Papers", M.SmoothPlastic, rgb(226, 220, 202), 4, 1.6 + k * 1.6, -1.6, 2.8, 1.1, 0.4, 0.2)
		end
		p.d("ClockPost", M.Metal, IRON, 8, 5.4, 0.6, 0.9, 10.8, 0.9)
		p.dc("Clock", M.SmoothPlastic, rgb(240, 236, 220), 8, 11.2, 0.4, 4.2, 1.2, PI / 2)
		p.d("Hand", M.SmoothPlastic, rgb(30, 30, 34), 8, 11.9, -0.4, 0.3, 1.8, 0.3, 0, 0, 0.3)
	end,
}
DRAW.graveyard = {
	-- the gardener's corner: a cart of flowers for the stones, a rake, a lamp on a hook
	function(p)
		p.s("FlowerCart", M.WoodPlanks, WOOD, 0, 2.6, 0, 8, 2.4, 5)
		p.dc("CartWheel", M.Wood, PLANK, -2.4, 1.8, -3, 3.6, 0.7, PI / 2)
		p.dc("CartWheel", M.Wood, PLANK, -2.4, 1.8, 3, 3.6, 0.7, PI / 2)
		for k = 0, 4 do
			p.db("Flowers", M.Grass, if k % 2 == 0 then rgb(186, 170, 240) else rgb(236, 232, 250), -2.8 + k * 1.4, 4.5, (k % 2) * 2 - 1, 2.4)
		end
		p.s("LampPost", M.Metal, IRON, 6.6, 5.6, 1, 0.9, 11.2, 0.9)
		p.d("LampHook", M.Metal, IRON, 5.4, 11, 1, 3.2, 0.6, 0.6)
		p.d("GraveLamp", M.Metal, IRON, 4.2, 9.2, 1, 1.8, 2.4, 1.8)
		p.l(4.2, 9.2, 0, 1.2, rgb(186, 196, 255), 34)
	end,
	-- an angel who has stood there longest, ivy to her knees
	function(p)
		p.s("Plinth", M.Slate, rgb(98, 104, 124), 0, 1.6, 0, 7, 3.2, 7)
		p.s("Angel", M.Marble, rgb(168, 176, 198), 0, 6.8, 0, 3.4, 7.4, 2.8)
		p.db("AngelHead", M.Marble, rgb(180, 188, 208), 0, 11.6, -0.4, 2.4)
		for s = -1, 1, 2 do
			p.d("AngelWing", M.Marble, rgb(150, 158, 184), s * 3, 8.8, 1.4, 2, 9, 0.9, 0.12, s * 0.5, s * -0.3)
			p.d("AngelArm", M.Marble, rgb(168, 176, 198), s * 1.2, 7.4, -1.8, 0.9, 3.2, 1.1, 0.7, 0, s * -0.4)
			p.d("Ivy", M.Grass, rgb(46, 84, 52), s * 1.8, 3.8, -1.2, 1.6, 2.4, 2.4, 0, s, 0)
		end
		p.d("HeldLight", M.Neon, rgb(196, 206, 255), 0, 7.8, -3, 1.2, 1.2, 1.2, 0.6, 0.6)
		p.l(0, 8, -3.6, 0.7, rgb(186, 196, 255), 32)
	end,
}
DRAW.bog = {
	-- a boat gone down to its seats, the lantern in the bow still lit
	function(p)
		p.s("SunkBoat", M.WoodPlanks, WOOD, 0, 1.6, 0, 12, 3, 5.4, 0, 0, 0.12)
		p.d("BoatSide", M.WoodPlanks, PLANK, 0, 3.4, -2.8, 12.6, 1.4, 0.6, 0, 0, 0.12)
		p.d("BoatSide", M.WoodPlanks, PLANK, 0, 3.4, 2.8, 12.6, 1.4, 0.6, 0, 0, 0.12)
		p.d("BoatSeat", M.WoodPlanks, PLANK, -1.6, 3.4, 0, 1.6, 0.5, 5.4, 0, 0, 0.12)
		p.d("Oar", M.Wood, ROPE, -2, 5, 1, 0.5, 9, 0.5, 0.5, 0, 0.8)
		p.d("BowPost", M.Wood, WOOD, 6.6, 5.4, 0, 0.8, 6.4, 0.8, 0, 0, -0.1)
		p.d("BowLamp", M.Metal, IRON, 7, 9, 0, 1.6, 2.2, 1.6)
		p.db("Moss", M.Grass, LEAF, -5.4, 2.2, -1.6, 3)
		p.l(7, 9, -1.2, 1.1, rgb(255, 200, 100), 34)
	end,
	-- somebody's supper: a pot on three legs, and whatever is in it bubbles
	function(p)
		p.sb("Cauldron", M.Metal, rgb(40, 40, 46), 0, 4, 0, 7)
		p.dc("CauldronRim", M.Metal, IRON, 0, 6.8, 0, 6.8, 0.8)
		p.dc("Brew", M.Neon, rgb(150, 230, 90), 0, 7.1, 0, 5.4, 0.4)
		p.db("BrewBubble", M.Neon, rgb(180, 246, 120), 1.2, 7.6, -0.8, 1.4)
		p.db("BrewBubble", M.Neon, rgb(180, 246, 120), -1.4, 7.5, 0.6, 1)
		for k = 0, 2 do
			local a = k * PI * 2 / 3
			p.d("PotLeg", M.Wood, WOOD, math.cos(a) * 3.4, 6, math.sin(a) * 3.4, 0.8, 13, 0.8, math.sin(a) * -0.28, 0, math.cos(a) * 0.28)
			p.d("Ember", M.Neon, FIRE, math.cos(a + 1) * 2.2, 0.5, math.sin(a + 1) * 2.2, 2.6, 0.9, 1, 0, a)
		end
		p.d("Ladle", M.Wood, PLANK, 2.4, 8.4, 1, 0.6, 5, 0.6, 0, 0, -0.5)
		p.s("LogSeat", M.Wood, WOOD, 7, 1.3, -1, 2.6, 2.6, 6)
		p.l(0, 8.6, 0, 0.8, rgb(170, 240, 110), 32)
	end,
}
DRAW.coral = {
	-- a clam as wide as a boat, open, and what it was keeping
	function(p)
		p.sc("ClamBase", M.Marble, rgb(196, 168, 190), 0, 1, 0, 11, 2)
		for k = -2, 2 do
			p.d("ClamLip", M.Marble, rgb(222, 190, 210), k * 2.1, 2.4, -4 + math.abs(k) * 0.7, 2.2, 1.6, 2.4, 0, -k * 0.2)
			p.d("ClamShell", M.Marble, if k % 2 == 0 then rgb(170, 130, 172) else rgb(196, 156, 192), k * 2.1, 6, 4 - math.abs(k) * 0.4, 2.3, 9 - math.abs(k) * 1.3, 1.2, 0.35)
		end
		p.sb("Pearl", M.SmoothPlastic, rgb(244, 238, 250), 0, 3.6, 0, 3.6)
		p.l(0, 6.4, -1.4, 0.7, rgb(150, 236, 240), 36)
	end,
	-- an anchor longer than a man, the reef halfway up it, a chest that came down with it
	function(p)
		p.s("AnchorShank", M.CorrodedMetal, rgb(94, 86, 84), 0, 7, 0, 1.8, 14, 1.8, 0, 0, 0.24)
		p.d("AnchorStock", M.CorrodedMetal, rgb(94, 86, 84), -1.4, 12.4, 0, 8, 1.2, 1.2, 0, 0, 0.24)
		p.d("AnchorArm", M.CorrodedMetal, rgb(94, 86, 84), -1.4, 2.4, 0, 1.6, 7, 1.6, 0, 0, 1.2)
		p.d("AnchorArm", M.CorrodedMetal, rgb(94, 86, 84), 4.4, 3, 0, 1.6, 7, 1.6, 0, 0, -0.8)
		p.sb("Reef", M.Slate, rgb(226, 104, 122), 2, 1.4, 0.6, 5)
		p.dc("ReefArm", M.SmoothPlastic, rgb(255, 150, 90), -1.6, 3.6, 1.4, 1.3, 6, 0.1, 0, 0.3)
		p.dc("ReefArm", M.SmoothPlastic, rgb(255, 150, 90), 3.4, 4, -1.6, 1.1, 5, -0.2, 0, -0.4)
		p.s("SunkChest", M.WoodPlanks, WOOD, -7, 1.6, -1.4, 5, 3, 3.6, 0, 0.3, 0.1)
		p.d("ChestBand", M.Metal, GOLD, -7, 1.7, -1.4, 5.2, 0.7, 3.8, 0, 0.3, 0.1)
		p.l(3.4, 7, -1.8, 0.9, rgb(90, 220, 235), 32)
	end,
}
DRAW.bamboo = {
	-- a stone lantern, a basin, the water still running into it down a cut cane
	function(p)
		p.sc("LanternFoot", M.Slate, rgb(112, 116, 112), -4, 1, 0, 4.6, 2)
		p.sc("LanternStem", M.Slate, rgb(126, 130, 124), -4, 4, 0, 2, 4.4)
		p.d("LanternBox", M.Slate, rgb(112, 116, 112), -4, 7.4, 0, 3.4, 2.6, 3.4)
		p.d("LanternRoof", M.Slate, rgb(92, 98, 94), -4, 9.3, 0, 5.4, 1.2, 5.4)
		p.db("LanternKnob", M.Slate, rgb(92, 98, 94), -4, 10.4, 0, 1.4)
		p.l(-4, 7.4, -1.6, 1.5, rgb(255, 190, 110), 34)
		p.sc("Basin", M.Slate, rgb(104, 110, 106), 4, 1.5, 0, 6, 3)
		p.dc("BasinWater", M.Glass, rgb(120, 190, 196), 4, 3, 0, 4.6, 0.4)
		p.dc("Spout", M.Wood, rgb(150, 170, 84), 4.6, 5.4, 3.4, 1, 6.6, 1.2)
		p.dc("SpoutPost", M.Wood, rgb(132, 152, 72), 4.6, 3.2, 5.4, 1.1, 6.4)
		p.d("Water", M.Glass, rgb(170, 220, 226), 4.4, 4.2, 0.6, 0.5, 2.2, 0.5)
	end,
	-- where somebody trained: three posts of cane, cut clean at three heights
	function(p)
		for k = 0, 2 do
			local h = 4.4 + k * 2.6
			p.sc("CutPost", M.Wood, rgb(150, 170, 84), -5 + k * 5, h / 2, (k % 2) * 3, 2, h)
			p.d("Cut", M.SmoothPlastic, rgb(232, 228, 176), -5 + k * 5, h + 0.1, (k % 2) * 3, 1.9, 0.4, 1.9, 0, 0, 0.4)
			p.d("PostRope", M.Fabric, ROPE, -5 + k * 5, h * 0.55, (k % 2) * 3, 2.3, 1, 2.3)
		end
		p.dc("FallenCane", M.Wood, rgb(132, 152, 72), -2, 0.8, -3, 1.5, 9, 0, 0.3, PI / 2)
		p.d("TrainingBlade", M.Metal, STEEL, 2.6, 3.2, -2.6, 0.5, 6, 0.9, 0.1, 0, 0.2)
		p.d("BladeGuard", M.Metal, GOLD, 2, 5.8, -2.8, 1.7, 0.5, 1.7, 0.1, 0, 0.2)
	end,
}
DRAW.thornmaze = {
	-- a rose as tall as a house, its stem as thick as a door
	function(p)
		local THORN, ROSE = rgb(54, 78, 44), rgb(190, 34, 66)
		p.sc("RoseStem", M.Wood, THORN, 0, 7, 0, 2.6, 14, 0, 0, 0.1)
		for k = 0, 3 do
			p.d("Thorn", M.Wood, rgb(120, 96, 62), math.cos(k * 2) * 1.3 - k * 0.2, 3 + k * 2.6, math.sin(k * 2) * 1.3, 0.8, 3, 0.8, 0.9, -k * 2, 0)
		end
		p.d("RoseLeaf", M.Grass, LEAF, 3, 7, 1, 6, 0.5, 3, 0.2, 0.3, 0.5)
		p.d("RoseLeaf", M.Grass, LEAF, -4, 9.4, -1, 6, 0.5, 3, -0.1, -0.3, -0.5)
		p.db("Rose", M.Fabric, ROSE, -0.8, 15.4, 0, 6)
		p.db("RoseHeart", M.Fabric, rgb(226, 62, 92), -0.8, 17.6, -0.6, 3.6)
		for k = 0, 2 do
			p.s("FallenPetal", M.Fabric, ROSE, math.cos(k * 2.1 + 1) * 5, 0.7, math.sin(k * 2.1 + 1) * 3.4, 3.4, 1.2, 2.4, 0.2, k, 0.2)
		end
		p.l(-0.8, 14, -3.6, 0.8, rgb(255, 120, 150), 32)
	end,
	-- a suit of armor the hedge grew round. It is empty, and has been for a hundred years
	function(p)
		p.s("HedgeRoot", M.Grass, rgb(44, 66, 38), 0, 1.6, 0.6, 8, 3.2, 5)
		p.s("OldArmor", M.Metal, STEEL, 0, 6, 0, 4, 4.6, 2.6, 0, 0.2, 0.14)
		p.d("OldHelm", M.Metal, rgb(150, 156, 168), 0.6, 9.4, -0.2, 2.4, 2.6, 2.4, 0.2, 0.4, 0.1)
		p.d("Plume", M.Fabric, rgb(170, 36, 56), 0.4, 11, 0.8, 0.7, 2.6, 2.6, 0.5, 0.4)
		p.d("OldShield", M.Metal, GOLD, -3.6, 4.6, -2, 0.7, 5, 4, 0, 0.7, 0.2)
		for k = 0, 3 do
			p.dc("Bramble", M.Wood, rgb(54, 78, 44), -3 + k * 2, 5 + (k % 2) * 2, (k % 2) * 2 - 1.6, 0.9, 8, 0.5, k * 0.9, 0.8 - (k % 2) * 1.6)
		end
		p.db("RoseBud", M.Fabric, rgb(190, 34, 66), 2.8, 7.6, -2, 1.6)
		p.db("RoseBud", M.Fabric, rgb(190, 34, 66), -1.6, 8.8, -1.8, 1.4)
	end,
}
DRAW.burrows = {
	-- an old skin the worm left: three rings of it, wide as doors, one inside the other
	function(p)
		for k = 0, 2 do
			local d = 9 - k * 1.4
			for s = -1, 1, 2 do
				p.s("OldSkin", M.Sandstone, rgb(196, 146, 88), s * d / 2, d * 0.42, -4 + k * 4, 1.5, d * 0.9, 2.6, 0, 0, s * -0.2)
			end
			p.d("OldSkinTop", M.Sandstone, rgb(210, 162, 104), 0, d * 0.88, -4 + k * 4, d * 0.86, 1.6, 2.8)
		end
		p.d("SkinGlow", M.Neon, rgb(255, 180, 96), 0, 0.6, 0, 3, 0.5, 9)
		p.l(0, 3.4, -1, 1, rgb(255, 176, 90), 30)
	end,
	-- a drilling rig that found more than sand
	function(p)
		p.s("RigBody", M.Metal, rgb(196, 140, 44), 1.6, 3.6, 0, 8, 4.6, 5.4, 0, 0, 0.12)
		p.d("RigCab", M.Glass, rgb(120, 170, 180), 3.6, 7.2, 0, 3.6, 3, 4.6, 0, 0, 0.12)
		p.d("RigTrack", M.Metal, IRON, 1.6, 1.4, -3, 9.4, 2.6, 1.6)
		p.d("RigTrack", M.Metal, IRON, 1.6, 1.4, 3, 9.4, 2.6, 1.6)
		p.sc("DrillCollar", M.Metal, IRON, -4, 3, 0, 5, 2.4, 0, 0, PI / 2)
		p.dc("Drill", M.Metal, STEEL, -6.4, 2.8, 0, 3.8, 2.6, 0, 0, PI / 2)
		p.dc("DrillTip", M.Metal, STEEL, -8.6, 2.6, 0, 2.2, 2.2, 0, 0, PI / 2)
		for k = 0, 1 do
			p.d("RigStripe", M.SmoothPlastic, rgb(34, 32, 36), 0 + k * 3, 4, -2.8, 1.2, 4.4, 0.3, 0, 0, 0.5)
		end
		p.l(-1.6, 6.2, -2.6, 1.2, rgb(255, 214, 130), 32)
	end,
}
DRAW.quarry = {
	-- a golem nobody finished: a chest and one arm out of the block, the chisel still in it
	function(p)
		local ROCK = rgb(150, 132, 108)
		p.s("GolemBlock", M.Rock, ROCK, 0, 2.6, 0.6, 9, 5.2, 7)
		p.s("GolemChest", M.Sandstone, rgb(176, 156, 126), 0, 7.6, 0, 7, 5.4, 4.4)
		p.d("GolemHead", M.Sandstone, rgb(186, 166, 134), 0, 11.6, -0.4, 3.4, 3, 3.2)
		p.d("GolemEye", M.Neon, rgb(255, 170, 80), -0.7, 11.8, -2.1, 0.7, 0.5, 0.3)
		p.d("GolemArm", M.Sandstone, rgb(176, 156, 126), -5, 6.6, -0.6, 2.8, 7.4, 3, 0.1, 0, -0.16)
		p.d("GolemHand", M.Sandstone, rgb(186, 166, 134), -5.6, 2.4, -1.4, 3.4, 3, 3.4)
		p.d("Chisel", M.Metal, STEEL, 3.4, 9.4, -2.6, 0.5, 3.4, 0.5, 0.8, 0, -0.5)
		p.d("LadderSide", M.Wood, PLANK, 5, 5.6, -2.4, 0.6, 12, 0.6, 0.22)
		p.d("LadderSide", M.Wood, PLANK, 7.4, 5.6, -2.4, 0.6, 12, 0.6, 0.22)
		for k = 0, 2 do
			p.d("Rung", M.Wood, PLANK, 6.2, 2.6 + k * 3, -3 + k * 0.6, 2.6, 0.5, 0.5)
		end
	end,
	-- the hoist: a block as big as a cart, a hand off the ground
	function(p)
		for s = -1, 1, 2 do
			p.s("HoistLeg", M.Wood, WOOD, s * 5.6, 7.4, 0, 1.3, 15.4, 1.3, 0, 0, s * 0.18)
		end
		p.d("HoistBeam", M.Wood, WOOD, 0, 14.8, 0, 11, 1.5, 1.5)
		p.dc("Pulley", M.Metal, IRON, 0, 13.4, 0, 2.6, 1.2, PI / 2)
		p.d("HoistRope", M.Fabric, ROPE, 0, 9.6, 0, 0.5, 6.6, 0.5)
		p.s("CutBlock", M.Sandstone, rgb(186, 164, 130), 0, 3.8, 0, 6, 5, 5.4, 0, 0.3)
		p.d("BlockBand", M.Metal, IRON, 0, 3.8, 0, 6.3, 0.8, 5.7, 0, 0.3)
		p.d("BlockMark", M.Neon, rgb(255, 170, 80), -0.8, 4.6, -2.8, 2, 2, 0.2, 0, 0.3, 0.7)
		p.s("Winch", M.Metal, IRON, 7.6, 1.6, 2.6, 3, 3.2, 3)
	end,
}
DRAW.jungle = {
	-- a stone cat's head as big as a hut, a light behind its teeth
	function(p)
		local STONE = rgb(112, 122, 98)
		p.s("CatHead", M.Slate, STONE, 0, 5, 0.8, 9, 9, 7)
		p.d("CatBrow", M.Slate, rgb(96, 106, 84), 0, 8.4, -2.8, 9.6, 1.8, 2)
		p.d("CatNose", M.Slate, rgb(128, 138, 110), 0, 5.4, -3.4, 3.4, 3, 2.2)
		for s = -1, 1, 2 do
			p.d("CatEye", M.Neon, rgb(110, 255, 150), s * 2.8, 7, -2.8, 1.8, 0.9, 0.5)
			p.d("CatEar", M.Slate, STONE, s * 3.4, 10.4, 1, 2.4, 2.6, 1.6, 0, 0, s * -0.3)
			p.d("CatFang", M.Marble, BONE, s * 1.8, 2.8, -3.2, 0.9, 2.6, 0.9)
			p.d("Vine", M.Grass, LEAF, s * 4.4, 6, -1.8, 0.8, 8, 0.8, 0.1, 0, s * 0.1)
		end
		p.d("CatMaw", M.Neon, rgb(60, 170, 100), 0, 2.4, -2.7, 4.6, 2, 0.4)
		p.l(0, 3, -4.6, 0.8, rgb(110, 255, 150), 32)
	end,
	-- an explorer's camp: a tent, a map on a crate, a lamp left burning
	function(p)
		for s = -1, 1, 2 do
			p.s("Tent", M.Fabric, rgb(150, 132, 84), -3 + s * 2.4, 3.4, 0, 0.8, 8, 8, 0, 0, s * 0.6)
		end
		p.d("TentPole", M.Wood, WOOD, -3, 6.8, 0, 0.6, 0.6, 9)
		p.s("MapCrate", M.WoodPlanks, PLANK, 6, 1.6, -1, 4.4, 3.2, 3.6, 0, 0.3)
		p.d("Map", M.SmoothPlastic, rgb(230, 214, 170), 6, 3.4, -1, 3.8, 0.2, 2.8, 0, 0.5)
		p.d("Pack", M.Fabric, rgb(120, 78, 48), 6.4, 1.6, 3, 3, 3.2, 2.2, 0.2, 0.6)
		p.d("Machete", M.Metal, STEEL, 7.4, 4.4, -1.4, 0.4, 3.4, 0.8, 0, 0, 0.3)
		p.l(4.8, 4.4, -1.4, 1.2, rgb(255, 206, 120), 34)
	end,
}
DRAW.manor = {
	-- the table is laid, the candles are lit, nobody ever sat down
	function(p)
		p.s("LongTable", M.WoodPlanks, rgb(86, 48, 34), 0, 1.8, 0, 15, 3.4, 4.6)
		p.d("TableCloth", M.Fabric, rgb(120, 24, 38), 0, 3.7, 0, 13, 0.3, 5)
		for k = -1, 1 do
			p.dc("Plate", M.Metal, rgb(206, 206, 214), k * 4.4, 3.95, -1.2, 1.8, 0.25)
			p.d("ChairBack", M.Wood, rgb(70, 38, 28), k * 4.4, 4, -4, 2.6, 6, 0.6, 0.06)
			p.d("ChairSeat", M.Fabric, rgb(120, 24, 38), k * 4.4, 2.2, -3.2, 2.6, 0.7, 2)
		end
		p.d("Candelabrum", M.Metal, GOLD, 0, 5.4, 0.6, 0.6, 3.2, 0.6)
		p.d("CandleArm", M.Metal, GOLD, 0, 6.6, 0.6, 4.2, 0.5, 0.5)
		p.l(-1.9, 7.5, 0.6, 0.8, rgb(255, 210, 130), 30)
		p.l(1.9, 7.5, 0.6, 0.8, rgb(255, 210, 130), 30)
	end,
	-- a tall clock that leans on a harp, both under a sheet of dust
	function(p)
		p.s("TallClock", M.Wood, rgb(86, 48, 34), -3.4, 6.4, 0.6, 3.6, 12.8, 3, 0, 0, -0.14)
		p.d("ClockHood", M.Wood, rgb(70, 38, 28), -2.4, 12.6, 0.6, 4.6, 1.4, 3.8, 0, 0, -0.14)
		p.dc("ClockFace", M.SmoothPlastic, rgb(236, 226, 196), -2.8, 10.4, -1, 2.8, 0.3, PI / 2)
		p.d("Pendulum", M.Metal, GOLD, -3.8, 5.6, -1, 0.5, 4.4, 0.3)
		p.s("HarpFoot", M.Wood, rgb(150, 104, 50), 3.4, 1, 0, 5.4, 2, 3)
		p.d("HarpNeck", M.Wood, rgb(170, 120, 58), 5, 6.4, 0, 1.3, 10.4, 1.3, 0, 0, 0.12)
		p.d("HarpCurve", M.Wood, rgb(170, 120, 58), 2, 10.6, 0, 6.4, 1.3, 1.3, 0, 0, 0.35)
		p.d("HarpBack", M.Wood, rgb(150, 104, 50), 1, 5.8, 0, 1.3, 10, 2, 0, 0, -0.32)
		for k = 0, 2 do
			p.d("String", M.Neon, rgb(236, 214, 150), 2.2 + k, 6 + k * 0.4, 0, 0.16, 7, 0.16)
		end
	end,
}
DRAW.clockwork = {
	-- half a tin giant on the bench: a chest with its door open and the works going round
	function(p)
		p.s("Bench", M.WoodPlanks, WOOD, 0, 1.8, 0, 13, 3.6, 6)
		p.s("TinChest", M.Metal, rgb(160, 120, 66), 0.6, 6.6, 0.6, 6, 6, 4.4)
		p.d("TinHead", M.Metal, rgb(176, 136, 78), 0.6, 11, 0.6, 3.2, 2.8, 3.2)
		p.d("TinEye", M.Neon, rgb(110, 230, 240), 0.6, 11.2, -1.1, 1.8, 0.6, 0.3)
		p.dc("Works", M.Neon, rgb(255, 190, 96), 0.6, 6.8, -1.7, 2.6, 0.4, PI / 2)
		p.dc("Works", M.Metal, IRON, 2, 5.4, -1.8, 2.2, 0.5, PI / 2)
		p.d("ChestDoor", M.Metal, rgb(136, 100, 54), -3, 6.6, -3, 0.5, 5, 3.6, 0, 0.5)
		p.d("TinArm", M.Metal, rgb(160, 120, 66), -4.4, 4.6, 0.6, 5, 1.8, 1.8, 0, 0.3)
		p.d("Wrench", M.Metal, STEEL, 5, 4, -1.4, 3.6, 0.5, 0.9, 0, 0.7)
		p.l(0.6, 7, -3.4, 0.8, rgb(255, 190, 96), 32)
	end,
	-- a train of gears on its stand, and the valve that lets the steam off
	function(p)
		p.s("GearStand", M.Metal, IRON, 0, 1.2, 0.6, 13, 2.4, 4.4)
		p.sc("GreatGear", M.Metal, rgb(150, 108, 56), -3, 6.4, 0.6, 9, 1.6, PI / 2)
		p.dc("GearHub", M.Metal, IRON, -3, 6.4, 0.4, 3, 2.4, PI / 2)
		p.sc("Gear", M.Metal, STEEL, 3.4, 5.2, 0.6, 5.4, 1.6, PI / 2)
		p.dc("GearHub", M.Metal, IRON, 3.4, 5.2, 0.4, 1.8, 2.4, PI / 2)
		p.dc("SteamPipe", M.Metal, rgb(136, 100, 54), 7.4, 6, 1.6, 1.8, 12)
		p.dc("ValveWheel", M.Metal, rgb(186, 46, 40), 7.4, 6.6, 0.2, 3.4, 0.6, PI / 2)
		p.db("Steam", M.SmoothPlastic, rgb(226, 226, 230), 7.4, 12.6, 1.6, 2.6)
		p.db("Steam", M.SmoothPlastic, rgb(214, 214, 220), 8.4, 14.2, 1.4, 1.9)
		p.l(-3, 6.4, -1.6, 0.9, rgb(255, 190, 96), 30)
	end,
}
DRAW.roots = {
	-- an acorn as big as a cart, a door cut in it, a light on inside
	function(p)
		p.sb("Acorn", M.Wood, rgb(166, 112, 56), 0, 5, 0, 9.6)
		p.dc("AcornCap", M.Wood, rgb(104, 72, 44), 0, 8.6, 0, 10, 2.6)
		p.dc("AcornCap", M.Wood, rgb(92, 62, 38), 0, 10.6, 0, 6, 1.8)
		p.dc("AcornStem", M.Wood, rgb(92, 62, 38), 0.6, 12.6, 0, 1.3, 3, 0, 0, 0.3)
		p.d("LittleDoor", M.WoodPlanks, rgb(120, 46, 40), 0, 2.6, -4.7, 2.8, 4.4, 0.6)
		p.db("DoorKnob", M.Metal, GOLD, 0.9, 2.6, -5.2, 0.5)
		p.d("LittleWindow", M.Neon, rgb(255, 214, 120), -2.8, 5.8, -3.9, 1.6, 1.6, 0.4, 0, 0.6)
		p.l(0, 6.4, -5.6, 0.8, rgb(255, 206, 116), 34)
	end,
	-- a root that went up and came down again, fruit of light along it
	function(p)
		p.sc("RootLeg", M.Wood, rgb(94, 72, 50), -6.4, 5, 0, 3.2, 11, 0, 0, -0.3)
		p.sc("RootLeg", M.Wood, rgb(94, 72, 50), 6.4, 5, 0, 2.8, 11, 0, 0, 0.3)
		p.dc("RootBow", M.Wood, rgb(108, 82, 56), 0, 11, 0, 3, 11.4, 0, 0, PI / 2)
		for k = -1, 1 do
			p.d("FruitStem", M.Grass, LEAF, k * 3.4, 8.8, 0, 0.3, 2.6, 0.3)
			p.db("LightFruit", M.Neon, if k == 0 then rgb(255, 196, 96) else rgb(140, 236, 170), k * 3.4, 7, 0, 1.8)
		end
		p.db("Moss", M.Grass, LEAF, -6.6, 1, -1.6, 3.2)
		p.db("Moss", M.Grass, LEAF, 6.4, 0.8, 1.4, 2.8)
		p.l(0, 7, -1.2, 0.9, rgb(200, 226, 140), 32)
	end,
}
DRAW.sanctum = {
	-- the moon's own basin: a thin crescent standing in still water
	function(p)
		p.sc("MoonBasin", M.Marble, rgb(150, 164, 190), 0, 1.3, 0, 11, 2.6)
		p.dc("MoonWater", M.Glass, rgb(120, 170, 230), 0, 2.7, 0, 9.4, 0.4)
		for k = -2, 2 do
			local a = k * 0.55
			p.d("Crescent", M.Neon, rgb(214, 226, 255), -math.cos(a) * 4, 8 + math.sin(a) * 4.4, 0.4, 1.8 - math.abs(k) * 0.5, 2.8, 0.8, 0, 0, -a)
		end
		p.s("CrescentFoot", M.Marble, rgb(168, 180, 206), -1.6, 3.4, 0.4, 2.4, 2, 2)
		p.l(-2.6, 8, -1.4, 0.8, rgb(176, 200, 255), 38)
	end,
	-- offerings: a low stone, bowls, a silver tree hung with leaves of paper
	function(p)
		p.s("OfferingStone", M.Marble, rgb(150, 164, 190), 0, 1.3, 0, 10, 2.6, 4.4)
		p.sc("SilverTree", M.Metal, rgb(190, 200, 222), 2.6, 6.4, 0.6, 1.1, 8)
		for k = 0, 3 do
			p.d("SilverBranch", M.Metal, rgb(190, 200, 222), 2.6 + (if k % 2 == 0 then -1.6 else 1.6), 7 + k * 1.3, 0.6, 3.6, 0.5, 0.5, 0, k * 0.8, if k % 2 == 0 then -0.5 else 0.5)
			p.d("PaperLeaf", M.SmoothPlastic, rgb(240, 236, 226), 2.6 + (if k % 2 == 0 then -3 else 3), 6.4 + k * 1.3, 0.2, 1, 1.8, 0.2, 0, k * 0.5)
		end
		p.dc("Bowl", M.Metal, rgb(176, 186, 210), -3, 3.1, 0, 2.6, 1)
		p.l(-3, 4.2, 0, 0.9, rgb(176, 200, 255), 30)
	end,
}
DRAW.orchard = {
	-- the last load of apples, still on the cart
	function(p)
		p.s("AppleCart", M.WoodPlanks, PLANK, 0, 3, 0, 9.6, 2.8, 5.6)
		p.dc("CartWheel", M.Wood, WOOD, 1.6, 2.4, -3.3, 4.8, 0.8, PI / 2)
		p.dc("CartWheel", M.Wood, WOOD, 1.6, 2.4, 3.3, 4.8, 0.8, PI / 2)
		for k = 0, 6 do
			p.db("Apple", M.SmoothPlastic, if k % 3 == 0 then rgb(236, 178, 60) else rgb(206, 44, 40), -3.4 + (k % 4) * 2.2, 5 + (if k > 3 then 1.3 else 0), if k % 2 == 0 then -1.2 else 1.2, 2.5)
		end
		p.d("Shaft", M.Wood, WOOD, -7, 2.2, -1.8, 6, 0.6, 0.6, 0, 0, 0.3)
		p.d("Shaft", M.Wood, WOOD, -7, 2.2, 1.8, 6, 0.6, 0.6, 0, 0, 0.3)
		p.sb("FallenApple", M.SmoothPlastic, rgb(206, 44, 40), 6.8, 1.2, -3, 2.6)
	end,
	-- the cider press: a screw, a tub, and one glass poured
	function(p)
		p.sc("Tub", M.Wood, PLANK, 0, 2.4, 0, 7, 4.8)
		p.dc("TubHoop", M.Metal, IRON, 0, 3.8, 0, 7.3, 0.7)
		p.dc("Cider", M.Glass, rgb(226, 150, 50), 0, 4.9, 0, 6, 0.3)
		for s = -1, 1, 2 do
			p.s("PressPost", M.Wood, WOOD, s * 4.4, 6, 0, 1.2, 12, 1.6)
		end
		p.d("PressBeam", M.Wood, WOOD, 0, 11.4, 0, 10.4, 1.6, 2)
		p.dc("PressScrew", M.Metal, IRON, 0, 9, 0, 1.2, 6)
		p.dc("PressPlate", M.Wood, WOOD, 0, 6.4, 0, 5.4, 0.9)
		p.d("PressBar", M.Wood, ROPE, 0, 9.6, 0, 7, 0.6, 0.6, 0, 0.6)
		p.s("Basket", M.Fabric, ROPE, 7.6, 1.4, -2.4, 3.6, 2.8, 3.6)
		p.db("Apple", M.SmoothPlastic, rgb(206, 44, 40), 7.4, 3.2, -2.4, 2)
	end,
}
DRAW.pantry = {
	-- a jam jar taller than you, the spoon left in it
	function(p)
		p.sc("Jam", M.SmoothPlastic, rgb(170, 24, 52), 0, 4, 0, 8, 8)
		p.dc("JarGlass", M.Glass, rgb(226, 200, 206), 0, 5.4, 0, 8.6, 10.8)
		p.dc("JarRim", M.SmoothPlastic, WHITE, 0, 10.6, 0, 8.8, 0.8)
		p.d("JarLabel", M.SmoothPlastic, rgb(244, 232, 200), 0, 5, -4.3, 5, 4, 0.5)
		p.db("Strawberry", M.SmoothPlastic, rgb(214, 40, 56), 0, 5.2, -4.4, 1.8)
		p.d("SpoonHandle", M.Metal, rgb(206, 210, 218), 2.4, 11.4, 0, 0.9, 9, 0.5, 0, 0, -0.35)
		p.sb("Crumb", M.Sandstone, rgb(206, 156, 90), 7, 1.2, -2, 2.8)
	end,
	-- a wedge of cheese you could live in, and a stack of biscuits
	function(p)
		p.s("Cheese", M.SmoothPlastic, rgb(246, 196, 72), -3, 3, 0, 9, 6, 6, 0, 0.2)
		p.d("CheeseRind", M.SmoothPlastic, rgb(214, 134, 44), 1.6, 3, -0.9, 0.7, 6.2, 6.2, 0, 0.2)
		p.db("CheeseHole", M.SmoothPlastic, rgb(206, 150, 44), -4.6, 4, -3, 2)
		p.db("CheeseHole", M.SmoothPlastic, rgb(206, 150, 44), -1.4, 2, -3.4, 1.5)
		for k = 0, 4 do
			p.sc("Biscuit", M.Sandstone, if k % 2 == 0 then rgb(206, 150, 84) else rgb(186, 126, 66), 6.4 + (k % 2) * 0.5, 0.7 + k * 1.4, (k % 3) * 0.4, 5.6, 1.3)
		end
		p.db("SugarCherry", M.SmoothPlastic, rgb(206, 34, 52), 6.6, 7.9, 0.2, 1.9)
	end,
}
DRAW.luggage = {
	-- suitcases, one on another, till somebody ran out of floor
	function(p)
		local C = { rgb(132, 72, 40), rgb(38, 84, 110), rgb(150, 44, 48), rgb(84, 104, 60), rgb(196, 150, 70) }
		for k = 0, 4 do
			p.s("Suitcase", M.Fabric, C[k + 1], (k % 2) * 1.2 - 0.6, 1.3 + k * 2.6, (k % 3) * 0.6 - 0.6, 7.4 - k * 0.7, 2.5, 5 - k * 0.3, 0, (k - 2) * 0.16)
			p.d("CaseStrap", M.Fabric, rgb(60, 40, 30), (k % 2) * 1.2 - 0.6, 1.3 + k * 2.6, (k % 3) * 0.6 - 0.6, 0.8, 2.7, 5.2 - k * 0.3, 0, (k - 2) * 0.16)
		end
		p.d("Umbrella", M.Fabric, rgb(150, 44, 48), 5, 3.6, -1.4, 1.2, 6.6, 1.2, 0, 0, 0.3)
		p.d("UmbrellaHook", M.Wood, WOOD, 3.6, 7.8, -1.4, 0.4, 2.4, 0.4, 0, 0, 0.3)
	end,
	-- a porter's trolley with a birdcage on top; whatever sang in it has left a feather
	function(p)
		p.s("Trolley", M.Metal, GOLD, 0, 1.4, 0, 10, 0.9, 5.4)
		p.d("TrolleyWheel", M.Metal, IRON, -3.6, 0.7, 0, 1.4, 1.4, 5)
		p.d("TrolleyWheel", M.Metal, IRON, 3.6, 0.7, 0, 1.4, 1.4, 5)
		p.dc("TrolleyBar", M.Metal, GOLD, -4.6, 5.8, 0, 0.6, 9)
		p.dc("TrolleyBar", M.Metal, GOLD, 4.6, 5.8, 0, 0.6, 9)
		p.d("TrolleyTop", M.Metal, GOLD, 0, 10.4, 0, 9.8, 0.6, 0.6)
		p.s("Trunk", M.WoodPlanks, rgb(132, 72, 40), -1.4, 3.8, 0, 5.4, 3.8, 4.4)
		p.s("Case", M.Fabric, rgb(38, 84, 110), 3, 3.4, 0, 2.4, 3.2, 4.4)
		p.dc("Cage", M.Glass, rgb(226, 206, 140), -1.4, 7.4, 0, 3, 3.4)
		p.db("CageTop", M.Metal, GOLD, -1.4, 9.2, 0, 1.6)
		p.d("Feather", M.Neon, rgb(255, 196, 90), -1.4, 6, -0.3, 1.2, 0.2, 0.5, 0, 0.6)
	end,
}
DRAW.lilypond = {
	-- a lotus open to the sky, a light in the middle of it
	function(p)
		p.sc("LilyPad", M.Grass, rgb(64, 128, 70), 0, 0.6, 0, 12.6, 1.2)
		for k = 0, 5 do
			local a = k * PI / 3
			p.d("Petal", M.SmoothPlastic, if k % 2 == 0 then rgb(244, 164, 200) else rgb(252, 204, 224), math.cos(a) * 3.4, 3.4, math.sin(a) * 3.4, 3.4, 5.4, 0.8, 0.45, PI / 2 - a, 0)
		end
		p.sc("LotusHeart", M.SmoothPlastic, rgb(246, 206, 90), 0, 2.2, 0, 3.4, 2.4)
		p.l(0, 4.6, 0, 1.5, rgb(255, 214, 150), 34)
	end,
	-- a stone frog the size of a horse, very pleased about something
	function(p)
		local MOSSY = rgb(100, 136, 92)
		p.s("StoneFrog", M.Slate, MOSSY, 0, 2.8, 0.6, 8.4, 5.4, 7)
		p.d("FrogHead", M.Slate, rgb(116, 152, 104), 0, 6.2, -1.6, 7, 3.4, 4.6)
		p.d("FrogMouth", M.SmoothPlastic, rgb(58, 82, 56), 0, 5.6, -4, 5.4, 0.5, 0.4)
		for s = -1, 1, 2 do
			p.db("FrogEye", M.Slate, rgb(128, 164, 112), s * 2.4, 8.4, -2, 2.2)
			p.d("FrogPupil", M.Neon, rgb(255, 214, 110), s * 2.4, 8.5, -3.1, 1.2, 0.5, 0.3)
			p.d("FrogLeg", M.Slate, MOSSY, s * 4.8, 1.8, 1.4, 2.4, 3.6, 5)
			p.d("FrogToes", M.Slate, rgb(116, 152, 104), s * 3, 0.5, -4, 2.8, 1, 2.6)
		end
		p.d("LilyHat", M.Grass, LEAF, 0.6, 8.2, 0.2, 4.4, 0.4, 3.6, 0.1, 0.4)
		p.db("LilyFlower", M.SmoothPlastic, rgb(252, 204, 224), 1, 9, 0.4, 1.7)
	end,
}
DRAW.papergarden = {
	-- a crane folded out of one sheet, tall as a door
	function(p)
		local PAPER = rgb(244, 238, 224)
		p.s("PaperCrane", M.SmoothPlastic, PAPER, 0, 4, 0, 6, 3.4, 3, 0, 0, 0.1)
		p.d("CraneNeck", M.SmoothPlastic, PAPER, -4.2, 7, 0, 1.4, 7, 1.2, 0, 0, 0.5)
		p.d("CraneHead", M.SmoothPlastic, rgb(206, 50, 54), -6.4, 9.8, 0, 3, 1.1, 1, 0, 0, 0.4)
		p.d("CraneTail", M.SmoothPlastic, PAPER, 4.4, 6.4, 0, 1.4, 6, 1.6, 0, 0, -0.7)
		for s = -1, 1, 2 do
			p.d("CraneWing", M.SmoothPlastic, if s < 0 then rgb(230, 222, 206) else PAPER, 0.4, 7.4, s * 3.4, 5, 0.5, 6.6, s * -0.8, 0, 0)
			p.sc("CraneFoot", M.Wood, rgb(60, 50, 44), s * 1.2, 1.3, 0, 0.9, 2.8)
		end
	end,
	-- the ink stone, a brush as long as a spear, and what somebody had begun to write
	function(p)
		p.s("InkStone", M.Slate, rgb(46, 46, 56), 3.4, 1.2, 0, 6, 2.4, 4.6)
		p.dc("Ink", M.SmoothPlastic, rgb(18, 18, 26), 3.4, 2.5, 0, 3.6, 0.3)
		p.d("BrushStem", M.Wood, rgb(150, 54, 44), 0.6, 6, 0, 0.9, 10, 0.9, 0, 0, 0.5)
		p.db("BrushTip", M.Fabric, rgb(34, 32, 40), 3, 2.9, 0, 1.8)
		p.s("ScrollRod", M.Wood, rgb(110, 70, 40), -5.4, 4.6, 0, 1.4, 9.2, 1.4)
		p.d("Scroll", M.SmoothPlastic, rgb(244, 238, 224), -5.4, 5.4, -0.9, 4.6, 7, 0.3, 0.06)
		for k = 0, 2 do
			p.d("BrushStroke", M.SmoothPlastic, if k == 1 then rgb(206, 50, 54) else rgb(28, 28, 36), -5.4 + (k - 1) * 0.6, 7.2 - k * 1.9, -1.15, 2.6 - k * 0.4, 0.5, 0.2, 0, 0, 0.2 - k * 0.2)
		end
		p.d("ScrollRod", M.Wood, rgb(110, 70, 40), -5.4, 9.1, -0.7, 5.6, 0.7, 0.7)
	end,
}
DRAW.saltflat = {
	-- a wagon the salt has grown over, half of it already crystal
	function(p)
		local SALT = rgb(236, 226, 220)
		p.s("SaltWagon", M.WoodPlanks, rgb(140, 116, 92), 0, 3, 0, 10, 3, 5, 0, 0, 0.14)
		p.dc("SaltWheel", M.Wood, rgb(120, 98, 78), 2.6, 2.4, -3, 5, 0.8, PI / 2)
		p.dc("SaltWheel", M.Wood, rgb(120, 98, 78), 2.6, 2.4, 3, 5, 0.8, PI / 2)
		for k = 0, 2 do
			p.d("WagonHoop", M.Metal, IRON, -3 + k * 3, 7.4, 0, 0.5, 5.8, 5.4)
		end
		p.d("WagonSheet", M.Fabric, rgb(220, 206, 184), -0.4, 8.6, 0, 7.4, 3.8, 5.6, 0, 0, 0.06)
		for k = 0, 3 do
			p.d("SaltSpike", M.Glass, if k % 2 == 0 then SALT else rgb(250, 196, 190), -5 + k * 1.2, 2.6 + k % 2, -2 + (k % 3) * 2, 1.6, 5 + k % 2 * 2, 1.6, 0.2 * k, k, 0.3)
		end
		p.l(-4.6, 6.6, -2.4, 0.7, rgb(255, 190, 150), 30)
	end,
	-- an oasis that is really there: a palm, a pool no wider than a table
	function(p)
		p.sc("PoolStone", M.Sandstone, rgb(214, 190, 158), 0, 0.9, 0, 9, 1.8)
		p.dc("PoolWater", M.Glass, rgb(84, 196, 210), 0, 1.9, 0, 7.4, 0.3)
		p.sc("PalmTrunk", M.Wood, rgb(140, 104, 68), 4.6, 6.6, 1.6, 1.8, 13.4, 0, 0, 0.12)
		for k = 0, 4 do
			local a = k * PI * 0.4
			p.d("PalmLeaf", M.Grass, rgb(88, 146, 70), 3.8 + math.cos(a) * 2.8, 13, 1.6 + math.sin(a) * 2.8, 6.4, 0.5, 2, 0, -a, -0.35)
		end
		p.db("Date", M.SmoothPlastic, rgb(186, 96, 40), 3.2, 12, 0.6, 1.4)
		p.l(0, 3.4, 0, 0.8, rgb(120, 226, 236), 28)
	end,
}

return function(KIND: { [string]: { any } }): any
	for id, list in DRAW do
		KIND[id] = {}
		for k, draw in list do
			KIND[id][k] = Rest.measure(draw)
		end
	end
	return Rest
end
