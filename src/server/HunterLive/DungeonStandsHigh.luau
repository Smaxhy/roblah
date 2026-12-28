--[[
	WHAT STANDS OUT ON THE FLOORS OF THE HIGH GATES, B-rank and up (BitLeveling, server; HunterLive/DungeonStands puts
	them up, DungeonStandsRest has the pen they are drawn with and the lower ranks'). Bigger, older, stranger: a
	giant's boot, a cannon left loaded, a door that stands alone, a king's stone head on its side.
]]
local rgb, M = Color3.fromRGB, Enum.Material
local PI = math.pi

local IRON, STEEL, WOOD, PLANK, ROPE, FIRE, GOLD, WHITE = rgb(52, 50, 56), rgb(128, 134, 146), rgb(104, 70, 42), rgb(142, 98, 58), rgb(178, 146, 98), rgb(255, 150, 62), rgb(214, 162, 62), rgb(232, 228, 218)
local MOLTEN, LEAF, BONE, ICE, SNOW = rgb(255, 112, 36), rgb(62, 116, 56), rgb(218, 206, 178), rgb(160, 208, 240), rgb(228, 238, 250)
local DRAW: { [string]: { (any) -> () } } = {}

DRAW.hive = {
	-- a wall of cells broken open, the honey still on its way down
	function(p)
		local WAX = rgb(212, 154, 62)
		for k = 0, 5 do
			local x, y = -5 + (k % 3) * 5, if k < 3 then 2.8 else 7.4
			p.s("WaxCell", M.SmoothPlastic, if k % 2 == 0 then WAX else rgb(190, 132, 48), x + (if k < 3 then 0 else 1.6), y, 0.4, 4.4, 4.4, 4)
			p.d("Honey", M.Neon, if k == 4 then rgb(120, 84, 34) else rgb(255, 184, 60), x + (if k < 3 then 0 else 1.6), y, -1.8, 2.8, 2.8, 0.4, 0, 0, PI / 4)
		end
		p.d("HoneyRun", M.Neon, rgb(255, 196, 80), -1.4, 3, -2.6, 1.2, 5.4, 0.8)
		p.db("HoneyDrop", M.Neon, rgb(255, 196, 80), -1.4, 0.9, -3, 2)
		p.l(0, 5, -3.4, 0.7, rgb(255, 190, 80), 34)
	end,
	-- a paper lantern of a nest that came down, a queen's chair of wax before it
	function(p)
		for k = 0, 3 do
			p.sc("PaperNest", M.Fabric, if k % 2 == 0 then rgb(196, 160, 104) else rgb(166, 128, 78), 2, 1.6 + k * 2.6, 0, 8.4 - math.abs(k - 1.2) * 2, 2.8, 0, 0, 0.08)
		end
		p.d("NestDoor", M.Neon, rgb(255, 176, 70), 1.6, 3.6, -4.2, 2.4, 2, 0.6)
		p.s("WaxSeat", M.SmoothPlastic, rgb(212, 154, 62), -5.6, 1.6, -0.6, 4.4, 3.2, 4)
		p.d("WaxSeatBack", M.SmoothPlastic, rgb(190, 132, 48), -5.6, 5, 1.4, 4.4, 5, 1, -0.1)
		p.l(1.6, 3.8, -5.6, 0.7, rgb(255, 190, 80), 32)
	end,
}
DRAW.throne = {
	-- a king's guard's rack: three spears, a black shield, one place empty
	function(p)
		local DARK = rgb(48, 42, 62)
		p.s("RackBase", M.Marble, DARK, 0, 1, 0, 12, 2, 4)
		p.s("RackBack", M.Marble, rgb(62, 56, 80), 0, 5.4, 1.4, 11, 7, 1)
		p.d("RackTrim", M.Metal, GOLD, 0, 9.2, 1.4, 12, 0.8, 1.6)
		for k = 0, 2 do
			p.d("Spear", M.Metal, STEEL, -4 + k * 2.2, 6.4, 0, 0.5, 10, 0.5, 0.08)
			p.d("SpearHead", M.Neon, rgb(180, 140, 255), -4 + k * 2.2, 12, 0.5, 0.9, 2, 0.4, 0.08)
		end
		p.dc("BlackShield", M.Metal, rgb(34, 30, 44), 3.6, 5.2, 0.4, 5, 0.7, PI / 2)
		p.dc("ShieldBoss", M.Metal, GOLD, 3.6, 5.2, -0.1, 1.6, 0.6, PI / 2)
		p.l(0, 11, -1, 0.7, rgb(190, 150, 255), 30)
	end,
	-- the great candle-ring that fell from the roof, half its lights still going
	function(p)
		for k = 0, 5 do
			local a = k * PI / 3
			p.d("RingArc", M.Metal, GOLD, math.cos(a) * 5.4, 2.4 + math.cos(a) * 1.6, math.sin(a) * 5, 1, 1, 5.8, 0, -a, 0)
			p.dc("RingCandle", M.SmoothPlastic, WHITE, math.cos(a + 0.5) * 5.4, 3.8 + math.cos(a + 0.5) * 1.6, math.sin(a + 0.5) * 5, 0.8, 1.8)
		end
		p.s("RingHub", M.Metal, IRON, 0, 2.2, 0, 3, 4, 3, 0, 0.4, 0.2)
		p.s("RingFoot", M.Marble, rgb(62, 56, 80), 4, 1.2, 0, 4, 2.4, 4, 0, 0.5)
		p.s("RingFoot", M.Marble, rgb(62, 56, 80), -4, 0.7, 1, 3, 1.4, 4, 0, 0.2)
		p.l(5.4, 5.6, 2, 0.9, rgb(255, 206, 130), 32)
		p.l(-4, 3.8, -3.4, 0.7, rgb(255, 206, 130), 26)
	end,
}
DRAW.snowfield = {
	-- a sled snowed in to its rails, the load still tied on
	function(p)
		p.s("Sled", M.WoodPlanks, PLANK, 0, 2, 0, 11, 1.2, 4.6, 0, 0, 0.1)
		for s = -1, 1, 2 do
			p.d("SledRunner", M.Metal, IRON, 0, 0.9, s * 2, 12.6, 0.8, 0.6, 0, 0, 0.1)
		end
		p.s("SledCrate", M.WoodPlanks, WOOD, -1.8, 4.2, 0, 4.6, 3.4, 4)
		p.s("SledCrate", M.WoodPlanks, rgb(126, 88, 54), 2.8, 4.2, 0.2, 3.6, 2.8, 3.6, 0, 0.2)
		p.d("SledTarp", M.Fabric, rgb(170, 60, 44), -1.8, 6.1, 0, 4.9, 0.6, 4.4)
		p.d("SledSnow", M.Snow, SNOW, -1.6, 6.7, 0.4, 4, 0.8, 3.4)
		p.db("Drift", M.Snow, SNOW, -6, 0.6, 1.6, 4.4)
		p.db("Drift", M.Snow, SNOW, 5.6, 0.4, -2, 3.6)
		p.d("SledPole", M.Wood, WOOD, 5.8, 5, 0, 0.6, 7, 0.6, 0, 0, -0.1)
		p.l(6.2, 8.8, 0, 1.3, rgb(255, 206, 130), 34)
	end,
	-- a cairn with a flag: how far the last ones came
	function(p)
		for k = 0, 3 do
			p.s("CairnStone", M.Slate, rgb(92 + k * 8, 104 + k * 8, 128 + k * 8), (k % 2) * 0.8 - 0.4, 1.3 + k * 2.2, (k % 3) * 0.5 - 0.5, 7 - k * 1.5, 2.4, 6 - k * 1.2, 0, k * 0.5)
		end
		p.d("FlagPole", M.Wood, WOOD, 0.4, 13, 0, 0.6, 8, 0.6, 0, 0, 0.08)
		p.d("Flag", M.Fabric, rgb(196, 48, 44), 2.6, 15.2, 0, 4.4, 2.6, 0.3, 0, 0.2, -0.06)
		p.d("StoneSnow", M.Snow, SNOW, 0, 9.4, -0.4, 2.8, 0.7, 2.8)
		p.s("IceShard", M.Ice, ICE, -5.4, 2.6, -1.4, 2, 6, 2, 0.2, 0.4, 0.3)
		p.s("IceShard", M.Ice, ICE, 5.2, 2, 1.4, 1.8, 4.6, 1.8, -0.2, 0.9, -0.25)
	end,
}
DRAW.ridge = {
	-- a nest of whole branches, two eggs as big as barrels in it
	function(p)
		p.sc("NestFloor", M.Wood, rgb(92, 72, 54), 0, 1, 0, 11, 2)
		for k = 0, 7 do
			local a = k * PI / 4
			p.d("NestBranch", M.Wood, if k % 2 == 0 then rgb(116, 92, 68) else rgb(86, 66, 50), math.cos(a) * 4.8, 2.8 + (k % 2) * 0.8, math.sin(a) * 4.8, 1.1, 1.1, 7.4, 0.14, -a, 0)
		end
		p.sb("Egg", M.SmoothPlastic, rgb(226, 206, 180), -1.6, 3.8, 0.4, 4)
		p.sb("Egg", M.SmoothPlastic, rgb(206, 180, 156), 2, 3.4, -0.6, 3.4)
		p.d("GreatFeather", M.Fabric, rgb(196, 84, 56), 4.4, 5.6, 2, 1.6, 6.4, 0.3, 0.2, 0.4, -0.4)
		p.l(0, 6.4, 0, 0.7, rgb(255, 190, 150), 30)
	end,
	-- the perch: a dead tree, bark clawed off, a bell somebody tied there to be warned
	function(p)
		p.sc("PerchTrunk", M.Wood, rgb(116, 98, 82), 0, 7, 0, 3, 14, 0, 0, 0.06)
		p.d("PerchArm", M.Wood, rgb(116, 98, 82), -3.4, 12.6, 0, 8, 1.4, 1.4, 0, 0.2, -0.24)
		p.d("PerchArm", M.Wood, rgb(116, 98, 82), 3, 9.8, 0, 6, 1.2, 1.2, 0, -0.3, 0.4)
		for k = 0, 2 do
			p.d("ClawMark", M.SmoothPlastic, rgb(206, 184, 150), -0.8 + k * 0.8, 6.4, -1.5, 0.3, 4, 0.3, 0, 0, 0.25)
		end
		p.d("BellRope", M.Fabric, ROPE, -5.4, 11.4, 0, 0.3, 4, 0.3)
		p.dc("WarningBell", M.Metal, GOLD, -5.4, 8.6, 0, 2, 2)
		p.s("PerchRock", M.Slate, rgb(86, 74, 74), 2.6, 1.6, 1.4, 5, 3.4, 5, 0.1, 0.6, 0.1)
		p.s("PerchRock", M.Slate, rgb(98, 84, 82), -3, 1, -1, 4, 2.2, 4, 0, 0.3, 0.1)
	end,
}
DRAW.lair = {
	-- its gold: what a hundred kings lost, and the sword one of them came back with
	function(p)
		p.sc("GoldHeap", M.Metal, rgb(206, 152, 48), 0, 1, 0, 12, 2)
		p.sc("GoldHeap", M.Metal, rgb(226, 174, 66), 0.6, 2.8, 0.4, 8, 2)
		p.dc("GoldHeap", M.Metal, rgb(240, 194, 86), 1, 4.4, 0.2, 4.4, 1.6)
		p.d("KingsSword", M.Metal, STEEL, 1, 8, 0, 1, 7, 0.4, 0, 0, 0.12)
		p.d("KingsHilt", M.Metal, GOLD, 0.6, 11.6, 0, 3.4, 0.7, 0.7, 0, 0, 0.12)
		p.d("KingsGrip", M.Fabric, rgb(120, 30, 34), 0.5, 12.8, 0, 0.6, 1.9, 0.6, 0, 0, 0.12)
		p.dc("Goblet", M.Metal, GOLD, -3.8, 3, -2.4, 1.6, 2, 0.6, 0, 0.5)
		p.d("Ruby", M.Neon, rgb(255, 60, 70), 3.4, 3.8, -2.8, 1.2, 1.2, 1.2, 0.6, 0.6)
		p.s("HoardChest", M.WoodPlanks, WOOD, -5.6, 1.8, 1.6, 4.6, 3.4, 3.4, 0, 0.5, 0.1)
		p.l(1, 6, -3, 0.7, rgb(255, 190, 90), 34)
	end,
	-- a horn it shed, longer than a boat, the rock under it still hot
	function(p)
		local HORN = rgb(196, 176, 146)
		p.s("HotRock", M.Basalt, rgb(52, 42, 44), 0, 1.6, 0, 9, 3.2, 6, 0, 0.2)
		for k = 0, 4 do
			p.d("ShedHorn", M.Marble, HORN:Lerp(rgb(70, 54, 50), k * 0.16), -6 + k * 3, 4.2 + math.sin(k * 0.8) * 2.6, 0, 3.8, 3 - k * 0.5, 3 - k * 0.5, 0, 0, 0.8 - k * 0.42)
		end
		p.d("RockSeam", M.Neon, MOLTEN, -1, 2.4, -3, 6, 0.5, 0.4, 0, 0.2, 0.2)
		p.d("RockSeam", M.Neon, MOLTEN, 2.4, 1.2, -3.1, 0.5, 2.4, 0.4, 0, 0.2, 0.4)
		p.l(0, 2.4, -4, 0.7, MOLTEN, 32)
	end,
}
DRAW.library = {
	-- a reading desk: the lamp on, the page kept with a finger-bone of chalk
	function(p)
		p.s("ReadingDesk", M.WoodPlanks, rgb(92, 58, 40), 0, 1.9, 0, 11, 3.8, 5)
		p.d("DeskTop", M.Fabric, rgb(38, 74, 62), 0, 3.9, 0, 9.6, 0.25, 4)
		p.d("OpenPage", M.SmoothPlastic, rgb(238, 226, 198), -1.2, 4.3, -0.4, 2.6, 0.4, 3, 0, 0, 0.12)
		p.d("OpenPage", M.SmoothPlastic, rgb(230, 216, 186), 1.4, 4.3, -0.4, 2.6, 0.4, 3, 0, 0, -0.12)
		p.dc("LampStem", M.Metal, GOLD, 4, 5.4, 0.8, 0.5, 3)
		p.d("LampShade", M.Glass, rgb(70, 170, 120), 4, 7.2, 0.4, 3.4, 1, 1.6)
		local B = { rgb(120, 40, 42), rgb(42, 66, 110), rgb(150, 110, 50) }
		for k = 0, 2 do
			p.d("Book", M.Fabric, B[k + 1], -4, 4.5 + k, 0.6, 2.8, 0.9, 2.2, 0, k * 0.4)
		end
		p.d("Chair", M.Wood, rgb(76, 48, 34), 0, 3.6, -4, 3, 6, 0.6, 0.1)
		p.d("ChairSeat", M.Fabric, rgb(120, 40, 42), 0, 2.2, -3.2, 3, 0.7, 2)
		p.l(4, 6.4, -0.8, 0.8, rgb(255, 214, 140), 34)
	end,
	-- a tower of books with a ladder against it. Somebody was looking for one near the bottom
	function(p)
		local B = { rgb(120, 40, 42), rgb(42, 66, 110), rgb(150, 110, 50), rgb(60, 92, 62), rgb(90, 58, 110) }
		for k = 0, 6 do
			p.s("BookTower", M.Fabric, B[k % 5 + 1], math.sin(k * 1.7) * 0.7, 1 + k * 1.8, math.cos(k * 1.3) * 0.5, 5.4 - k * 0.24, 1.7, 4.2 - k * 0.2, 0, k * 0.5)
		end
		p.d("LadderSide", M.Wood, PLANK, 3, 6.4, -2.4, 0.5, 13.6, 0.5, 0.2, 0, 0.16)
		p.d("LadderSide", M.Wood, PLANK, 5.2, 6.4, -2.4, 0.5, 13.6, 0.5, 0.2, 0, 0.16)
		for k = 0, 3 do
			p.d("Rung", M.Wood, PLANK, 5 - k * 0.5, 2 + k * 3, -3.4 + k * 0.6, 2.6, 0.4, 0.4)
		end
		p.d("PulledBook", M.Fabric, B[2], -3.4, 2.8, -1.8, 2.6, 1.4, 3, 0, 0.7)
		p.l(-1, 13.8, 0, 1, rgb(255, 206, 130), 32)
	end,
}
DRAW.citadel = {
	-- a guard who stood his watch until the ice had all of him
	function(p)
		p.s("GuardIce", M.Ice, ICE, 0, 1.6, 0, 7, 3.2, 6, 0, 0.3)
		p.s("FrozenGuard", M.Metal, rgb(120, 134, 166), 0, 6, 0, 3.6, 6, 2.6)
		p.d("GuardHelm", M.Metal, rgb(140, 154, 186), 0, 10.2, 0, 2.4, 2.6, 2.4)
		p.d("GuardEyes", M.Neon, rgb(150, 190, 255), 0, 10.4, -1.3, 1.5, 0.4, 0.2)
		p.d("GuardGlass", M.Glass, rgb(190, 224, 255), 0, 7, 0, 5.6, 11, 4.6, 0, 0.15, 0.04)
		p.d("Halberd", M.Wood, WOOD, 3.6, 7.6, -0.6, 0.6, 14, 0.6)
		p.d("HalberdBlade", M.Metal, STEEL, 4.4, 13, -0.6, 2.6, 2.8, 0.4)
		p.s("IceShard", M.Ice, ICE, -4, 2.6, 0.6, 1.8, 5.4, 1.8, 0.1, 0.5, 0.3)
		p.l(0, 5.4, -3.4, 0.7, rgb(150, 190, 255), 30)
	end,
	-- the bolt-thrower on the wall, iced to its wheels, its last bolt never sent
	function(p)
		p.s("ThrowerBed", M.WoodPlanks, rgb(90, 84, 96), 0, 3, 0, 4, 2, 10, -0.12)
		p.d("ThrowerBow", M.Wood, WOOD, -3.6, 4.6, -3.6, 7.4, 1, 1, 0, 0.35)
		p.d("ThrowerBow", M.Wood, WOOD, 3.6, 4.6, -3.6, 7.4, 1, 1, 0, -0.35)
		p.d("ThrowerBolt", M.Metal, STEEL, 0, 4.8, -2, 0.6, 0.6, 11, -0.12)
		p.d("BoltTip", M.Neon, rgb(150, 200, 255), 0, 5.5, -7.8, 1.2, 1.2, 1.2, 0.6, 0.6)
		for s = -1, 1, 2 do
			p.sc("ThrowerWheel", M.Wood, rgb(90, 84, 96), s * 2.8, 2.2, 2, 4.4, 0.9, 0, 0, PI / 2)
			p.d("WheelIce", M.Ice, ICE, s * 3, 1, 1.6, 2.4, 2, 5, 0, s * 0.2)
		end
		p.d("ThrowerSnow", M.Snow, SNOW, 0, 4.6, 3, 3.4, 0.8, 4, -0.12)
	end,
}
DRAW.lavatube = {
	-- a bubble the lava blew and let go cold, broken open, still red inside
	function(p)
		local CRUST = rgb(58, 46, 46)
		for k = 0, 5 do
			local a = k * PI / 3 + 0.5
			if k ~= 4 then
				p.s("BubbleCrust", M.Basalt, CRUST, math.cos(a) * 4.6, 3.6, math.sin(a) * 4.2, 1.2, 7.4, 4.6, 0, -a, 0.34)
			end
		end
		p.d("BubbleRoof", M.Basalt, rgb(70, 54, 52), 0, 7.6, 0.8, 6, 1.2, 5.4, 0.2)
		p.dc("BubbleHeart", M.Neon, MOLTEN, 0, 0.5, 0, 6.4, 0.8)
		p.db("LavaBlister", M.Neon, rgb(255, 160, 60), 0.8, 1.2, -0.6, 2)
		p.l(0, 3, -1, 0.8, MOLTEN, 36)
	end,
	-- a heat suit on its frame, and the sled of tanks it breathed from
	function(p)
		p.s("SuitFrame", M.Metal, IRON, -3.6, 5, 1, 4.6, 10, 0.9)
		p.d("HeatSuit", M.Metal, rgb(206, 196, 180), -3.6, 5.2, -0.2, 3.6, 5.6, 1.8)
		p.db("SuitHelm", M.Metal, rgb(216, 206, 190), -3.6, 9.4, -0.2, 3)
		p.d("SuitVisor", M.Neon, rgb(255, 170, 70), -3.6, 9.4, -1.6, 1.9, 1, 0.3)
		p.d("SuitArm", M.Metal, rgb(206, 196, 180), -6.2, 5.6, -0.2, 1.3, 4.6, 1.4, 0, 0, -0.2)
		p.d("SuitArm", M.Metal, rgb(206, 196, 180), -1, 5.6, -0.2, 1.3, 4.6, 1.4, 0, 0, 0.2)
		for k = 0, 1 do
			p.sc("AirTank", M.Metal, if k == 0 then rgb(206, 126, 40) else rgb(60, 118, 150), 3 + k * 3.4, 3.4, 0, 3, 6.4)
			p.db("TankTop", M.Metal, IRON, 3 + k * 3.4, 6.8, 0, 2)
		end
		p.d("AirHose", M.Fabric, rgb(40, 40, 46), 0.4, 7.4, 0, 4.4, 0.6, 0.6, 0, 0, -0.3)
		p.l(-3.6, 9.4, -2.6, 0.6, rgb(255, 170, 70), 28)
	end,
}
DRAW.cathedral = {
	-- a font cut from one crystal, the light in it going slowly round
	function(p)
		p.sc("FontStep", M.Marble, rgb(196, 176, 206), 0, 0.8, 0, 10, 1.6)
		p.sc("FontStem", M.Marble, rgb(214, 196, 224), 0, 3.2, 0, 3.4, 3.4)
		p.sc("FontBowl", M.Glass, rgb(214, 150, 236), 0, 5.4, 0, 7.4, 1.8)
		p.dc("FontLight", M.Neon, rgb(250, 200, 255), 0, 6.3, 0, 5.8, 0.3)
		for k = 0, 3 do
			local a = k * PI / 2 + 0.4
			p.d("FontCrystal", M.Glass, if k % 2 == 0 then rgb(236, 130, 210) else rgb(150, 130, 240), math.cos(a) * 3.8, 3.2, math.sin(a) * 3.8, 1.3, 4.6, 1.3, math.sin(a) * 0.3, 0.5, -math.cos(a) * 0.3)
		end
		p.l(0, 7.6, 0, 1, rgb(246, 176, 240), 36)
	end,
	-- three benches, a candle at the end of each, the front one split down the middle
	function(p)
		for k = 0, 2 do
			local z = -5 + k * 5
			p.s("Pew", M.WoodPlanks, rgb(110, 76, 66), 0, 1.8, z, 11 - k * 0.6, 0.9, 2.4, 0, if k == 0 then 0.14 else 0, if k == 0 then 0.1 else 0)
			p.d("PewBack", M.WoodPlanks, rgb(96, 64, 58), 0, 3.6, z + 1.2, 11 - k * 0.6, 3.4, 0.5, -0.1, if k == 0 then 0.14 else 0, if k == 0 then 0.1 else 0)
			p.d("PewLeg", M.WoodPlanks, rgb(96, 64, 58), -4.6, 0.8, z, 0.7, 1.6, 2.2)
			p.dc("PewCandle", M.SmoothPlastic, WHITE, 6.6, 1.6, z, 1.1, 3.2)
			p.l(6.6, 3.7, z, 0.9, rgb(255, 200, 220), 22)
		end
	end,
}
DRAW.obsidian = {
	-- the thread: a spool as tall as you, red, and it runs off into the dark
	function(p)
		p.sc("SpoolEnd", M.WoodPlanks, rgb(74, 52, 50), 0, 0.7, 0, 8, 1.4)
		p.sc("Thread", M.Fabric, rgb(190, 32, 46), 0, 4, 0, 6, 5.4)
		p.dc("ThreadTurn", M.Fabric, rgb(226, 60, 70), 0, 3.4, 0, 6.3, 0.6)
		p.dc("ThreadTurn", M.Fabric, rgb(226, 60, 70), 0, 5.2, 0, 6.3, 0.6, 0.06)
		p.dc("SpoolEnd", M.WoodPlanks, rgb(74, 52, 50), 0, 7.4, 0, 8, 1.4)
		p.dc("SpoolPin", M.Metal, GOLD, 0, 9, 0, 1.4, 2)
		p.d("LooseThread", M.Neon, rgb(255, 70, 84), 5, 0.4, -2, 8, 0.3, 0.3, 0, 0.4)
		p.l(0, 5, -4, 0.6, rgb(255, 90, 100), 30)
	end,
	-- black glass standing in a ring: from inside it, every way looks like the way out
	function(p)
		for k = 0, 4 do
			local a = k * PI * 2 / 5 + 0.3
			p.s("BlackGlass", M.SmoothPlastic, rgb(30, 26, 38), math.cos(a) * 5, 4.6 + (k % 2) * 1.6, math.sin(a) * 5, 1, 9.2 + (k % 2) * 3.2, 3.2, 0, -a, 0.08)
			p.d("GlassEdge", M.Neon, rgb(170, 80, 255), math.cos(a) * 4.7, 9 + (k % 2) * 3.2, math.sin(a) * 4.7, 0.5, 0.4, 3, 0, -a, 0.08)
		end
		p.d("RingMark", M.Neon, rgb(170, 80, 255), 0, 0.5, 0, 2.4, 0.4, 2.4, 0, PI / 4)
		p.l(0, 4, 0, 0.8, rgb(176, 110, 255), 32)
	end,
}
DRAW.mirror = {
	-- three standing mirrors turned to each other. In the third one you are a step behind
	function(p)
		for k = -1, 1 do
			p.s("StandingMirror", M.Metal, GOLD, k * 5, 6, 1.6 - math.abs(k) * 2, 4.8, 12, 0.9, 0, -k * 0.6)
			p.d("MirrorGlass", M.Glass, rgb(196, 176, 236), k * 4.84, 6.2, 1.1 - math.abs(k) * 1.9, 3.7, 10.4, 0.3, 0, -k * 0.6)
			p.d("MirrorCrown", M.Metal, rgb(234, 190, 96), k * 5, 12.4, 1.6 - math.abs(k) * 2, 3, 1.4, 1.2, 0, -k * 0.6)
		end
		p.s("MirrorFoot", M.Marble, rgb(120, 96, 150), 0, 0.6, 0.6, 14, 1.2, 4)
		p.l(0, 6, -2.4, 0.7, rgb(206, 170, 255), 34)
	end,
	-- a dressing table, every bottle on it twice
	function(p)
		p.s("DressingTable", M.Wood, rgb(110, 66, 96), 0, 1.9, 0, 9.6, 3.8, 4)
		p.d("TableTop", M.Marble, rgb(226, 214, 236), 0, 3.95, 0, 10.2, 0.4, 4.4)
		p.dc("RoundMirror", M.Metal, GOLD, 0, 8.2, 1.4, 7, 0.7, PI / 2)
		p.dc("RoundGlass", M.Glass, rgb(206, 190, 246), 0, 8.2, 1, 5.8, 0.3, PI / 2)
		for s = -1, 1, 2 do
			p.dc("Bottle", M.Glass, rgb(236, 120, 190), s * 2.4, 5, -0.4, 1, 1.8)
			p.dc("Bottle", M.Glass, rgb(120, 170, 240), s * 3.8, 4.8, 0.4, 0.9, 1.4)
			p.l(s * 4.4, 9, 0.8, 0.9, rgb(255, 214, 180), 26)
		end
		p.s("Stool", M.Fabric, rgb(150, 60, 110), 0, 1.4, -4.4, 3.6, 2.8, 2.6)
	end,
}
DRAW.roost = {
	-- a saddle made for something with wings, on the stand it was never fetched from
	function(p)
		for s = -1, 1, 2 do
			p.s("SaddleLeg", M.Wood, WOOD, s * 3.4, 2.8, -1.4, 0.9, 6, 0.9, -0.24, 0, s * 0.1)
			p.s("SaddleLeg", M.Wood, WOOD, s * 3.4, 2.8, 1.4, 0.9, 6, 0.9, 0.24, 0, s * 0.1)
		end
		p.d("SaddleBeam", M.Wood, WOOD, 0, 5.8, 0, 9, 1, 1.2)
		p.s("WyvernSaddle", M.Fabric, rgb(136, 66, 40), 0, 6.8, 0, 5.4, 1.6, 4.6)
		p.d("SaddleHorn", M.Metal, GOLD, -2.8, 8.2, 0, 0.8, 2.2, 0.8, 0, 0, 0.3)
		p.d("SaddleBack", M.Fabric, rgb(116, 54, 34), 2.8, 8, 0, 0.8, 2.4, 4, 0, 0, -0.3)
		p.d("SaddleStrap", M.Fabric, rgb(70, 40, 28), -0.6, 4.4, -2.4, 0.8, 4.6, 0.3)
		p.d("Stirrup", M.Metal, STEEL, -0.6, 2, -2.4, 1.6, 0.9, 0.5)
		p.d("GreatFeather", M.Fabric, rgb(70, 120, 150), 5.4, 3.4, -1, 1.4, 6.6, 0.3, 0.1, 0.5, -0.3)
	end,
	-- its larder: shields bent like tin, a mast it uses for a toothpick
	function(p)
		p.s("BentHull", M.WoodPlanks, WOOD, 0, 2, 0.6, 10, 3.6, 5, 0, 0.1, 0.16)
		p.s("Toothpick", M.Wood, PLANK, 2.4, 7.4, 0, 1.4, 14, 1.4, 0.1, 0, -0.24)
		p.d("TornSail", M.Fabric, rgb(214, 200, 170), 0.8, 9.6, -0.6, 5, 5.4, 0.3, 0.1, 0.1, -0.24)
		p.dc("BentShield", M.Metal, STEEL, -4.4, 3.6, -2.6, 4.6, 0.6, PI / 2 - 0.5, 0.4)
		p.dc("BentShield", M.Metal, rgb(170, 60, 50), 4.6, 2.2, -3, 4, 0.6, PI / 2 - 0.9, -0.3)
		p.dc("GreatBone", M.Marble, BONE, -6.4, 1.2, 0, 1.6, 6, PI / 2)
		p.db("BoneKnob", M.Marble, BONE, -6.4, 1.4, -3, 2.4)
		p.db("BoneKnob", M.Marble, BONE, -6.4, 1.4, 3, 2.4)
	end,
}
DRAW.skyisle = {
	-- a balloon's basket, tied down, the silk still half full above it
	function(p)
		p.s("Basket", M.Fabric, rgb(166, 120, 70), 0, 2.2, 0, 5.6, 4.4, 5.6)
		p.d("BasketRim", M.Wood, WOOD, 0, 4.6, 0, 6.2, 0.7, 6.2)
		for s = -1, 1, 2 do
			p.d("BasketRope", M.Fabric, ROPE, s * 2.7, 7.6, -2.6, 0.3, 6.4, 0.3)
			p.d("BasketRope", M.Fabric, ROPE, s * 2.7, 7.6, 2.6, 0.3, 6.4, 0.3)
			p.sb("Sandbag", M.Fabric, rgb(176, 150, 108), s * 4.6, 1, -1.4, 2)
		end
		p.db("Balloon", M.Fabric, rgb(206, 66, 56), 0, 15, 0, 10)
		p.dc("BalloonBand", M.Fabric, rgb(246, 214, 140), 0, 15, 0, 10.2, 1.8)
		p.l(0, 8.6, 0, 1.2, rgb(255, 180, 90), 34)
	end,
	-- the chain that holds the island, and the post it goes round
	function(p)
		p.sc("Bollard", M.Metal, IRON, 0, 3, 0, 5, 6)
		p.dc("BollardCap", M.Metal, rgb(70, 68, 76), 0, 6.4, 0, 6.4, 1.2)
		for k = 0, 4 do
			p.d("GreatLink", M.Metal, rgb(116, 108, 100), 3.6 + k * 1.9, 3.6 - k * 0.6, 0, 2.6, if k % 2 == 0 then 1.7 else 0.7, if k % 2 == 0 then 0.7 else 1.7, 0, 0, -0.3)
		end
		p.s("ChainRing", M.Slate, rgb(150, 154, 158), 11.4, 0.9, 0, 3, 1.8, 4)
		p.d("WindVane", M.Metal, GOLD, 0, 9.4, 0, 0.5, 5, 0.5)
		p.d("VaneArrow", M.Metal, GOLD, 0, 11.6, 0, 5, 0.7, 0.4, 0, 0.6)
		p.d("VaneTail", M.Metal, rgb(234, 190, 96), 1.8, 11.6, -1.2, 1.4, 1.8, 0.3, 0, 0.6)
	end,
}
DRAW.giant = {
	-- one boot. You could sleep in it
	function(p)
		local LEATHER = rgb(110, 66, 38)
		p.s("GiantSole", M.Wood, rgb(64, 42, 30), 0, 0.8, 0, 13, 1.6, 6)
		p.s("GiantBoot", M.Fabric, LEATHER, 3, 6.4, 0, 6.4, 10, 5.4)
		p.s("BootToe", M.Fabric, rgb(126, 78, 46), -3, 3.2, 0, 7, 3.6, 5.2)
		p.d("BootCuff", M.Fabric, rgb(196, 170, 126), 3, 11.8, 0, 7.4, 2, 6.4)
		for k = 0, 2 do
			p.d("BootLace", M.Fabric, ROPE, -0.6 - k * 0.2, 5 + k * 2, 0, 0.6, 0.6, 5.8, 0, 0, 0.3)
		end
		p.d("BootBuckle", M.Metal, GOLD, 3, 8.6, -2.9, 2.6, 2.4, 0.4)
		p.d("PatchStitch", M.Fabric, rgb(150, 60, 44), -3.6, 4, -2.7, 2.6, 1.8, 0.3, 0, 0, 0.2)
	end,
	-- his dice, and the mug he was drinking from. He was winning
	function(p)
		p.s("GiantDie", M.SmoothPlastic, BONE, -4.4, 3, 0, 6, 6, 6, 0, 0.3)
		for k = -1, 1 do
			p.db("Pip", M.SmoothPlastic, rgb(40, 32, 34), -4.4 + k * 1.5 - 0.9, 3 + k * 1.5, -2.9 + k * 0.4, 1.1)
		end
		p.sc("GiantMug", M.Wood, PLANK, 5, 4.4, 0, 6.4, 8.8)
		p.dc("MugBand", M.Metal, IRON, 5, 2.4, 0, 6.8, 0.9)
		p.dc("MugBand", M.Metal, IRON, 5, 6.8, 0, 6.8, 0.9)
		p.dc("MugFoam", M.Fabric, rgb(246, 236, 214), 5, 8.9, 0, 5.8, 0.9)
		p.d("MugHandle", M.Wood, WOOD, 9, 4.6, 0, 1.2, 5.6, 1.4)
		p.s("SmallDie", M.SmoothPlastic, rgb(176, 48, 44), 0.4, 1.4, -3.4, 2.8, 2.8, 2.8, 0, 0.8)
	end,
}
DRAW.caldera = {
	-- a tree of cinder, every branch still lit at the end
	function(p)
		local COAL = rgb(46, 38, 40)
		p.sc("CinderTrunk", M.Basalt, COAL, 0, 5, 0, 3, 10, 0, 0, 0.08)
		for k = 0, 4 do
			local a, s = k * 1.3, if k % 2 == 0 then 1 else -1
			p.d("CinderBranch", M.Basalt, COAL, s * 2.4, 7 + k * 1.2, math.sin(a) * 1.4, 5.4, 0.9, 0.9, 0, a * 0.3, s * 0.5)
			p.db("CinderEnd", M.Neon, if k % 2 == 0 then MOLTEN else rgb(255, 170, 70), s * 4.8, 8.4 + k * 1.2, math.sin(a) * 1.4 - s * 0.8, 1.2)
		end
		p.sb("CinderRoot", M.Basalt, rgb(62, 50, 50), 1.6, 0.8, -1, 4.6)
		p.d("RootSeam", M.Neon, MOLTEN, 0.2, 2.4, -1.5, 0.5, 3.4, 0.4, 0, 0, 0.3)
		p.l(0, 9, -1.4, 0.7, rgb(255, 150, 70), 34)
	end,
	-- a vent with a grate somebody forged over it, long ago, to cook on
	function(p)
		p.sc("Vent", M.Basalt, rgb(62, 50, 50), 0, 1.6, 0, 9, 3.2)
		p.dc("VentHeart", M.Neon, MOLTEN, 0, 3.2, 0, 6.4, 0.4)
		for k = -2, 2 do
			p.d("VentBar", M.Metal, IRON, k * 1.4, 3.8, 0, 0.5, 0.5, 8)
		end
		p.d("VentBar", M.Metal, IRON, 0, 4, 0, 7.6, 0.5, 0.5)
		p.dc("CookPot", M.Metal, rgb(70, 68, 76), 0.8, 5.4, 0, 3.6, 2.6)
		p.s("StoneSeat", M.Basalt, rgb(76, 62, 60), -7.6, 1.2, -1, 3, 2.4, 4, 0, 0.3)
		p.db("VentSmoke", M.SmoothPlastic, rgb(120, 108, 108), -1.6, 6.8, 1, 2)
		p.db("VentSmoke", M.SmoothPlastic, rgb(140, 128, 126), -2.2, 9, 1.6, 1.4)
		p.l(0, 5, -2.6, 0.7, MOLTEN, 34)
	end,
}
DRAW.stormpeak = {
	-- a rod taller than the peak, coils humming round it
	function(p)
		p.sc("RodBase", M.Metal, IRON, 0, 1.2, 0, 7, 2.4)
		p.sc("StormRod", M.Metal, rgb(176, 120, 70), 0, 9, 0, 1.3, 14)
		for k = 0, 3 do
			p.dc("Coil", M.Metal, if k % 2 == 0 then rgb(196, 134, 76) else rgb(96, 90, 110), 0, 4 + k * 2.2, 0, 5 - k * 0.7, 0.9)
		end
		p.db("RodBall", M.Neon, rgb(170, 190, 255), 0, 16.6, 0, 2.6)
		p.d("Arc", M.Neon, rgb(196, 206, 255), 1.8, 14, 0, 0.3, 4, 0.3, 0, 0, 0.7)
		p.d("Arc", M.Neon, rgb(196, 206, 255), 2.4, 11.4, 0, 0.3, 3, 0.3, 0, 0, -0.4)
		p.s("RodStone", M.Slate, rgb(92, 96, 116), 4.6, 1.4, 1.4, 4, 2.8, 4, 0, 0.4, 0.1)
		p.l(0, 15, -1.6, 0.7, rgb(176, 190, 255), 40)
	end,
	-- the thunder's own drums, one skin burst
	function(p)
		for k = -1, 1 do
			local s = if k == 0 then 8 else 5.6
			p.sc("StormDrum", M.Wood, rgb(150, 44, 46), k * 7, s / 2 + 1, math.abs(k) * -1.4, s, 3.4, PI / 2, k * -0.3)
			p.dc("DrumSkin", M.Fabric, if k == 1 then rgb(60, 48, 60) else rgb(236, 224, 196), k * 6.6, s / 2 + 1, math.abs(k) * -1.4 - 1.8, s * 0.86, 0.3, PI / 2, k * -0.3)
		end
		p.dc("DrumMark", M.Neon, rgb(176, 190, 255), 0, 5, -2.1, 3, 0.2, PI / 2)
		p.s("DrumStand", M.Wood, WOOD, 0, 0.8, 0.6, 16, 1.6, 2.6)
		p.d("DrumStick", M.Wood, PLANK, 3.4, 3, -3.4, 0.7, 6, 0.7, 0.3, 0, 0.5)
		p.db("StickHead", M.Fabric, rgb(236, 224, 196), 1.8, 5.6, -4.2, 1.6)
	end,
}
DRAW.lichtower = {
	-- the book it learned from, on a stand of its own; do not turn the page
	function(p)
		p.sc("LecternFoot", M.Slate, rgb(56, 54, 70), 0, 0.8, 0, 7, 1.6)
		p.s("Lectern", M.Slate, rgb(70, 66, 88), 0, 4, 0, 2.4, 5.4, 2.4)
		p.s("LecternTop", M.Wood, rgb(60, 42, 50), 0, 7, 0, 7.4, 0.8, 5, -0.4)
		p.d("DarkPage", M.SmoothPlastic, rgb(226, 218, 190), -1.7, 7.8, -0.2, 3.2, 0.5, 4, -0.4, 0, 0.12)
		p.d("DarkPage", M.SmoothPlastic, rgb(214, 206, 176), 1.7, 7.8, -0.2, 3.2, 0.5, 4, -0.4, 0, -0.12)
		p.d("DarkWord", M.Neon, rgb(90, 255, 180), -1.7, 8.2, -0.3, 2, 0.2, 0.5, -0.4)
		p.d("DarkWord", M.Neon, rgb(90, 255, 180), 1.7, 8.2, 0.4, 1.6, 0.2, 0.5, -0.4)
		for s = -1, 1, 2 do
			p.dc("TallCandle", M.SmoothPlastic, WHITE, s * 4.8, 2.8, 0.6, 1.3, 5.6)
			p.l(s * 4.8, 6.2, 0.6, 1, rgb(110, 255, 190), 28)
		end
	end,
	-- its shelf of bottles: weather, a voice, somebody's last good year
	function(p)
		p.s("BottleShelf", M.Wood, rgb(60, 42, 50), 0, 5, 1, 11, 10, 1)
		local C = { rgb(90, 255, 180), rgb(170, 110, 255), rgb(255, 190, 90), rgb(110, 190, 255) }
		for row = 0, 2 do
			p.d("Shelf", M.Wood, rgb(80, 58, 66), 0, 1.6 + row * 3, -0.4, 11, 0.5, 2.6)
			for k = 0, 2 do
				p.dc("SoulBottle", if (row + k) % 3 == 0 then M.Neon else M.Glass, C[(row * 2 + k) % 4 + 1], -3.6 + k * 3.6, 2.9 + row * 3, -0.5, 1.5, 2)
			end
		end
		p.s("ShelfFoot", M.Slate, rgb(56, 54, 70), 0, 0.6, 0, 12, 1.2, 3.6)
		p.l(0, 5.6, -2.6, 0.6, rgb(130, 255, 200), 30)
	end,
}
DRAW.bastion = {
	-- a brass gun, loaded, pointing at the door you came in by
	function(p)
		p.s("GunCarriage", M.WoodPlanks, WOOD, 0, 2.6, 1, 4, 2.4, 9, -0.08)
		p.sc("GunBarrel", M.Metal, rgb(196, 144, 62), 0, 5, -0.6, 3.4, 12, PI / 2 - 0.12)
		p.dc("GunRing", M.Metal, rgb(150, 104, 44), 0, 5.7, -5.8, 4.2, 1.2, PI / 2 - 0.12)
		p.dc("GunRing", M.Metal, rgb(150, 104, 44), 0, 4.6, 2.8, 4.2, 1.2, PI / 2 - 0.12)
		for s = -1, 1, 2 do
			p.sc("GunWheel", M.Wood, PLANK, s * 3, 2.6, 0, 5.2, 1, 0, 0, PI / 2)
		end
		p.s("Shot", M.Metal, IRON, 6.4, 0.9, 2, 3.6, 1.8, 3.6)
		p.db("ShotBall", M.Metal, rgb(66, 64, 72), 6.4, 2.8, 2, 2.2)
		p.d("Fuse", M.Neon, FIRE, 0, 6.9, 3.4, 0.5, 1, 0.5)
	end,
	-- a barricade of doors and shields, thrown up in one night
	function(p)
		p.s("BarricadeDoor", M.WoodPlanks, WOOD, -3.6, 3.4, 0, 5.4, 7, 1, -0.24, 0.16)
		p.s("BarricadeDoor", M.WoodPlanks, PLANK, 3, 3, 0.4, 6, 6, 1, -0.24, -0.12, 0.1)
		p.d("BarricadeProp", M.Wood, WOOD, -4, 2.8, 2.6, 0.9, 7, 0.9, -0.7)
		p.d("BarricadeProp", M.Wood, WOOD, 3.4, 2.6, 2.8, 0.9, 6.4, 0.9, -0.7)
		p.dc("PavingShield", M.Metal, rgb(196, 144, 62), -1, 3.4, -1.6, 4.8, 0.7, PI / 2 - 0.24)
		p.dc("ShieldBoss", M.Metal, IRON, -1, 3.6, -2, 1.6, 0.6, PI / 2 - 0.24)
		for k = 0, 2 do
			p.d("Stake", M.Wood, PLANK, -6 + k * 5.4, 3.6, -2.6, 0.7, 7.4, 0.7, 0.7, 0, (k - 1) * 0.1)
		end
		p.d("TornBanner", M.Fabric, rgb(150, 36, 40), 5.4, 8.6, 0.6, 0.3, 4.6, 3, 0, 0.2)
		p.d("BannerPole", M.Wood, WOOD, 5.4, 6, 2.2, 0.6, 11, 0.6)
	end,
}
DRAW.starfall = {
	-- what fell: a black stone with a star still going out inside it
	function(p)
		for k = 0, 4 do
			local a = k * PI * 2 / 5
			p.s("CraterRim", M.Slate, rgb(70, 72, 92), math.cos(a) * 6, 1, math.sin(a) * 5.4, 2.6, 2.4, 5.4, 0, -a, 0.3)
		end
		p.sb("Meteor", M.Basalt, rgb(44, 40, 56), 0, 3.4, 0, 6.6)
		p.d("StarSeam", M.Neon, rgb(120, 255, 214), -0.4, 4.6, -2.7, 4, 0.5, 0.5, 0, 0.2, 0.5)
		p.d("StarSeam", M.Neon, rgb(120, 255, 214), 1, 2.8, -2.9, 0.5, 3.4, 0.5, 0, 0, 0.4)
		p.d("StarShard", M.Glass, rgb(170, 255, 230), 3.6, 4.6, -1.4, 1.2, 4.6, 1.2, 0.2, 0.4, -0.5)
		p.l(0, 4, -4.4, 0.8, rgb(130, 255, 214), 38)
	end,
	-- whoever came to see it land left everything: a spyglass on legs, a stool, notes
	function(p)
		for k = 0, 2 do
			local a = k * PI * 2 / 3
			p.s("GlassLeg", M.Wood, WOOD, math.cos(a) * 2, 3.6, math.sin(a) * 2, 0.7, 7.6, 0.7, math.sin(a) * -0.4, 0, math.cos(a) * 0.4)
		end
		p.dc("Spyglass", M.Metal, GOLD, -0.6, 8.6, 0, 1.8, 8, 0, 0, 1)
		p.dc("SpyglassEnd", M.Metal, rgb(150, 104, 44), -4, 10.8, 0, 2.6, 1.6, 0, 0, 1)
		p.s("NoteCrate", M.WoodPlanks, PLANK, 5.6, 1.5, -0.6, 4, 3, 3.6, 0, 0.3)
		p.d("Notes", M.SmoothPlastic, rgb(236, 226, 200), 5.6, 3.2, -0.6, 3, 0.3, 2.4, 0, 0.6)
		p.d("StarChart", M.SmoothPlastic, rgb(40, 60, 110), 5, 3.5, -0.4, 2, 0.2, 2.6, 0, -0.2)
		p.l(6.8, 4.4, 0.6, 0.9, rgb(255, 214, 140), 30)
	end,
}
DRAW.rift = {
	-- a door, its frame and a mat before it. Nothing else of the house came through
	function(p)
		for s = -1, 1, 2 do
			p.s("DoorFrame", M.Wood, rgb(120, 80, 60), s * 3, 5.4, 0, 1.2, 10.8, 1.6)
		end
		p.d("DoorFrame", M.Wood, rgb(120, 80, 60), 0, 11.2, 0, 7.4, 1.2, 1.8)
		p.d("LoneDoor", M.WoodPlanks, rgb(70, 110, 130), -1.2, 5.2, -1.6, 0.6, 9.8, 4.6, 0, -0.5)
		p.db("DoorKnob", M.Metal, GOLD, -0.2, 5, -3.6, 0.7)
		p.d("BehindIt", M.Neon, rgb(255, 110, 210), 0, 5.2, 0.3, 4.8, 10, 0.3)
		p.s("DoorMat", M.Fabric, rgb(150, 110, 70), 0, 0.4, -4.4, 5, 0.8, 2.8)
		p.d("LetterBox", M.Metal, rgb(190, 50, 46), 5, 4.8, -1, 1.6, 2, 1.2)
		p.d("LetterPost", M.Wood, WOOD, 5, 2, -1, 0.6, 4, 0.6)
		p.l(0, 5.6, -1.8, 0.7, rgb(255, 130, 220), 36)
	end,
	-- a thing that is still deciding on its shape
	function(p)
		p.sc("RiftFoot", M.Slate, rgb(60, 52, 84), 0, 1, 0, 8, 2)
		for k = 0, 6 do
			local a = k * 0.9
			p.d("RiftCube", if k % 3 == 0 then M.Neon else M.SmoothPlastic, if k % 3 == 0 then rgb(255, 110, 210) elseif k % 2 == 0 then rgb(84, 70, 130) else rgb(120, 100, 176), math.cos(a) * (2.6 - k * 0.12), 3.2 + k * 1.7, math.sin(a) * (2.6 - k * 0.12), 2.6 - k * 0.2, 2.6 - k * 0.2, 2.6 - k * 0.2, a, a * 0.7, 0.4)
		end
		p.s("RiftCore", M.SmoothPlastic, rgb(40, 32, 62), 0, 6.4, 0, 2, 9, 2, 0, 0.6)
		p.l(0, 8.6, -2.4, 0.8, rgb(255, 130, 220), 34)
	end,
}
DRAW.celestial = {
	-- a bronze burner on three legs, its smoke gone up straight for a thousand years
	function(p)
		p.sc("BurnerStep", M.Marble, rgb(226, 214, 190), 0, 0.7, 0, 9, 1.4)
		for k = 0, 2 do
			local a = k * PI * 2 / 3 + 0.5
			p.s("BurnerLeg", M.Metal, GOLD, math.cos(a) * 2.6, 2.8, math.sin(a) * 2.6, 1.2, 3.4, 1.2)
		end
		p.sc("Burner", M.Metal, rgb(196, 144, 62), 0, 5.8, 0, 7.4, 3.4)
		p.dc("BurnerRim", M.Metal, GOLD, 0, 7.6, 0, 8, 0.7)
		for s = -1, 1, 2 do
			p.d("BurnerEar", M.Metal, GOLD, s * 3.8, 9, 0, 0.8, 2.6, 2.6)
		end
		p.dc("BurnerAsh", M.Neon, rgb(255, 170, 80), 0, 7.9, 0, 5.4, 0.3)
		for k = 0, 2 do
			p.db("Incense", M.SmoothPlastic, rgb(240, 236, 226), math.sin(k * 2) * 0.6, 9.8 + k * 1.9, 0, 1.8 - k * 0.4)
		end
		p.l(0, 8.8, -1.4, 0.7, rgb(255, 196, 110), 34)
	end,
	-- a gold lion the size of a horse, one paw on the world
	function(p)
		p.s("LionPlinth", M.Marble, rgb(214, 200, 176), 0, 1.2, 0, 10, 2.4, 6)
		p.s("GoldLion", M.Metal, GOLD, 1.4, 5, 0, 6, 4.4, 4)
		p.d("LionChest", M.Metal, rgb(226, 176, 78), -1.8, 6.4, 0, 3, 5.4, 4.2)
		p.db("LionMane", M.Metal, rgb(196, 134, 50), -2.4, 9.6, 0, 5)
		p.d("LionFace", M.Metal, rgb(234, 190, 96), -4.6, 9.4, 0, 1.8, 2.4, 2.4)
		p.db("LionEye", M.Neon, rgb(130, 220, 255), -5.3, 10, -0.8, 0.6)
		p.db("LionEye", M.Neon, rgb(130, 220, 255), -5.3, 10, 0.8, 0.6)
		p.db("LionBall", M.Metal, rgb(110, 170, 210), -4.4, 3.6, -1, 2.6)
		p.d("LionTail", M.Metal, GOLD, 4.8, 8, 0, 1, 5, 1, 0, 0, -0.3)
		p.db("TailCurl", M.Metal, rgb(196, 134, 50), 5.6, 10.6, 0, 2)
	end,
}
DRAW.leviathan = {
	-- a fishing boat it swallowed whole, the nets still wet, the little lamp still on
	function(p)
		p.s("SwallowedBoat", M.WoodPlanks, rgb(60, 110, 130), 0, 2.4, 0, 12, 3.6, 5.6, 0.08, 0, -0.1)
		p.d("BoatRail", M.Wood, WHITE, 0, 4.4, -2.7, 12.6, 0.6, 0.6, 0, 0, -0.1)
		p.d("BoatRail", M.Wood, WHITE, 0, 4.8, 2.7, 12.6, 0.6, 0.6, 0, 0, -0.1)
		p.s("WheelHouse", M.WoodPlanks, WHITE, 2.4, 6.6, 0, 4, 4.8, 4, 0, 0, -0.1)
		p.d("HouseWindow", M.Neon, rgb(255, 214, 140), 2.4, 7.2, -2.1, 2.4, 1.6, 0.3, 0, 0, -0.1)
		p.d("HouseRoof", M.WoodPlanks, rgb(190, 60, 50), 2.6, 9.4, 0, 5, 0.7, 5, 0, 0, -0.1)
		p.d("BoatMast", M.Wood, WOOD, -2.6, 9, 0, 0.7, 10, 0.7, 0, 0, -0.1)
		p.d("WetNet", M.Fabric, rgb(120, 150, 130), -4.2, 6.6, 0, 0.4, 5.4, 4.6, 0, 0, -0.5)
		p.l(2.4, 7.4, -3.2, 0.6, rgb(255, 214, 140), 32)
	end,
	-- the top of a lighthouse, its lamp still turning for nobody
	function(p)
		p.sc("LightStub", M.SmoothPlastic, rgb(226, 220, 210), 0, 2.2, 0, 7, 4.4, 0, 0, 0.12)
		p.dc("LightBand", M.SmoothPlastic, rgb(190, 54, 48), 0, 3.4, 0, 7.3, 1.6, 0, 0, 0.12)
		p.dc("LightWalk", M.Metal, IRON, -0.5, 5, 0, 9, 0.7, 0, 0, 0.12)
		p.dc("LightRoom", M.Glass, rgb(190, 236, 230), -0.8, 7.2, 0, 5, 4, 0, 0, 0.12)
		p.db("GreatLamp", M.Neon, rgb(255, 236, 180), -0.8, 7.2, 0, 2.6)
		p.dc("LightCap", M.Metal, rgb(190, 54, 48), -1.2, 9.8, 0, 6, 1.4, 0, 0, 0.12)
		p.db("LightKnob", M.Metal, IRON, -1.4, 11, 0, 1.6)
		p.s("BarnacleRock", M.Slate, rgb(96, 112, 110), 4.4, 1.2, 1, 4, 2.4, 4.6, 0, 0.4)
		p.l(-0.8, 7.2, -3.2, 0.8, rgb(255, 236, 180), 42)
	end,
}
DRAW.upturned = {
	-- a taxi on its roof, the light on top still says it's free
	function(p)
		local CAB = rgb(240, 184, 46)
		p.s("TaxiBody", M.SmoothPlastic, CAB, 0, 4.4, 0, 12, 2.6, 5.4, 0, 0, 0.06)
		p.s("TaxiCab", M.SmoothPlastic, CAB, 0.6, 2, 0, 6.4, 3.2, 5)
		p.d("TaxiGlass", M.Glass, rgb(150, 190, 210), 0.6, 2, 0, 6.8, 2.2, 5.2)
		for k = 0, 3 do
			p.dc("TaxiWheel", M.SmoothPlastic, rgb(34, 34, 40), if k < 2 then -3.8 else 3.8, 5.8, if k % 2 == 0 then -2.6 else 2.6, 2.8, 1, PI / 2)
		end
		p.d("TaxiCheck", M.SmoothPlastic, rgb(34, 34, 40), 0, 4.4, -2.8, 11, 0.7, 0.2, 0, 0, 0.06)
		p.d("TaxiLamp", M.Neon, rgb(255, 224, 150), 0.6, 0.6, -2.9, 2.6, 0.9, 0.6)
		p.l(-6.4, 4, -1.6, 0.8, rgb(255, 230, 170), 30)
	end,
	-- a bus stop that kept its bench, its timetable and its one street lamp
	function(p)
		p.s("StopBack", M.Metal, rgb(60, 80, 96), 0, 4.6, 2, 11, 9, 0.7)
		p.d("StopGlass", M.Glass, rgb(170, 206, 216), 0, 5, 1.5, 9.6, 6, 0.3)
		p.d("StopRoof", M.Metal, rgb(46, 62, 76), 0, 9.4, 0, 12, 0.7, 5.4, 0.06)
		p.s("StopBench", M.WoodPlanks, PLANK, -1.4, 1.7, 0.4, 7, 0.9, 2.2)
		p.d("BenchLeg", M.Metal, IRON, -1.4, 0.8, 0.4, 5.6, 1.6, 0.6)
		p.d("StopSign", M.Neon, rgb(110, 190, 255), 5.8, 7.6, -1.6, 0.5, 2, 2)
		p.s("StopPole", M.Metal, IRON, 5.8, 4.4, -1.6, 0.6, 8.8, 0.6)
		p.d("LeftBag", M.Fabric, rgb(170, 60, 80), -3.4, 2.9, 0.4, 1.8, 1.6, 1.4, 0, 0.3)
		p.l(0, 8.4, -0.6, 0.8, rgb(226, 236, 255), 32)
	end,
}
DRAW.eclipse = {
	-- a sundial for a sun that went out: its shadow falls the wrong way
	function(p)
		p.sc("DialStep", M.Marble, rgb(92, 80, 100), 0, 0.9, 0, 11, 1.8)
		p.sc("Dial", M.Marble, rgb(120, 104, 124), 0, 2.6, 0, 8, 1.8)
		p.dc("DialFace", M.Metal, GOLD, 0, 3.6, 0, 7, 0.3)
		p.d("DialBlade", M.Metal, rgb(56, 48, 66), 0, 6, 0, 0.6, 5.4, 5, 0.5)
		for k = 0, 3 do
			local a = k * PI / 2
			p.d("DialHour", M.Neon, rgb(255, 150, 60), math.cos(a) * 2.8, 3.9, math.sin(a) * 2.8, 0.6, 0.3, 1.2, 0, PI / 2 - a)
		end
		p.d("DialShadow", M.SmoothPlastic, rgb(24, 20, 32), -1.6, 3.85, -0.6, 3.4, 0.2, 0.9, 0, 0.5)
		p.l(0, 5.4, -2.8, 0.7, rgb(255, 160, 80), 34)
	end,
	-- the black sun they carried before them, on its pole, its rays all gold
	function(p)
		p.s("SunFoot", M.Marble, rgb(92, 80, 100), 0, 1.2, 0, 6, 2.4, 5)
		p.s("SunPole", M.Metal, rgb(70, 60, 80), 0, 5, 0, 1.1, 6, 1.1)
		p.dc("BlackSun", M.SmoothPlastic, rgb(22, 18, 28), 0, 11, 0, 6, 1.2, PI / 2)
		p.dc("SunRim", M.Neon, rgb(255, 170, 70), 0, 11, 0.2, 6.8, 0.5, PI / 2)
		for k = 0, 7 do
			local a = k * PI / 4
			p.d("SunRay", M.Metal, GOLD, math.cos(a) * 4.6, 11 + math.sin(a) * 4.6, 0.2, 2.6, 0.7, 0.5, 0, 0, a)
		end
		p.l(0, 11, -2, 0.7, rgb(255, 170, 80), 38)
	end,
}
DRAW.glasswood = {
	-- a stag of clear glass, one antler grown into a tree
	function(p)
		local PALE = rgb(206, 190, 246)
		p.s("StagStone", M.Slate, rgb(96, 88, 124), 0, 0.9, 0, 9, 1.8, 5)
		for k = 0, 3 do
			p.s("StagLeg", M.SmoothPlastic, PALE, if k < 2 then -2.2 else 2.4, 3.6, if k % 2 == 0 then -1 else 1, 0.8, 4, 0.8)
		end
		p.s("StagBody", M.SmoothPlastic, rgb(220, 206, 250), 0, 6.6, 0, 6.6, 2.8, 3)
		p.d("StagNeck", M.SmoothPlastic, PALE, -3.6, 9, 0, 1.6, 4.6, 1.6, 0, 0, 0.4)
		p.d("StagHead", M.SmoothPlastic, rgb(220, 206, 250), -5, 11.2, 0, 3, 1.5, 1.5, 0, 0, 0.2)
		for s = -1, 1, 2 do
			p.d("Antler", M.Neon, rgb(190, 160, 255), -4, 13.6, s * 1.2, 0.5, 4.4, 0.5, s * 0.35, 0, -0.1)
			p.d("AntlerTine", M.Neon, rgb(190, 160, 255), -4.4, 14.4, s * 2.2, 2.4, 0.4, 0.4, 0, s * 0.6, 0.5)
		end
		p.l(-2, 9, -2.8, 0.7, rgb(200, 170, 255), 34)
	end,
	-- where lightning went into the sand and stayed: glass roots, taller than a house
	function(p)
		for k = 0, 4 do
			local a = k * 1.26
			p.s("GlassRoot", M.SmoothPlastic, if k % 2 == 0 then rgb(176, 156, 230) else rgb(226, 214, 252), math.cos(a) * 2.4, 5 + (k % 3) * 1.4, math.sin(a) * 2.4, 1.6, 10 + (k % 3) * 3, 1.6, math.sin(a) * 0.22, 0.4, -math.cos(a) * 0.22)
		end
		p.d("BoltHeart", M.Neon, rgb(240, 226, 255), 0, 6, 0, 0.7, 12, 0.7, 0, 0.4, 0.06)
		p.sc("GlassPool", M.Glass, rgb(190, 170, 240), 0, 0.5, 0, 9, 1)
		p.l(0, 8, -1.6, 0.8, rgb(210, 184, 255), 38)
	end,
}
DRAW.worldspine = {
	-- one bone of its back, standing as it fell; the path goes round
	function(p)
		p.sc("Vertebra", M.Marble, BONE, 0, 4, 0, 7, 5, PI / 2)
		p.dc("MarrowRing", M.Neon, rgb(255, 110, 80), 0, 4, -2.6, 3, 0.4, PI / 2)
		p.s("SpineSpur", M.Marble, rgb(206, 192, 162), 0, 10.4, 0.6, 2, 7, 2.6, -0.2)
		for s = -1, 1, 2 do
			p.s("SideSpur", M.Marble, rgb(206, 192, 162), s * 5.4, 5, 0.4, 6, 1.8, 2.2, 0, s * 0.2, s * 0.35)
			p.d("SpurTip", M.Marble, rgb(186, 170, 140), s * 8.4, 6.2, 0.8, 2, 1.2, 1.4, 0, s * 0.2, s * 0.5)
		end
		p.db("SpineMoss", M.Grass, rgb(96, 104, 60), 2, 7, -1.4, 2.6)
		p.l(0, 4, -4, 0.6, rgb(255, 120, 90), 30)
	end,
	-- bells the climbers hung, one for each who got this far
	function(p)
		for s = -1, 1, 2 do
			p.s("BellPost", M.Wood, WOOD, s * 5, 5.6, 0, 1.1, 11.2, 1.1, 0, 0, s * 0.06)
		end
		p.d("BellBeam", M.Wood, PLANK, 0, 11, 0, 12, 1, 1.3)
		for k = -1, 1 do
			p.d("BellCord", M.Fabric, rgb(190, 50, 46), k * 3, 9.4 - math.abs(k) * 0.4, 0, 0.3, 2.6, 0.3)
			p.dc("ClimbersBell", M.Metal, if k == 0 then GOLD else rgb(150, 116, 70), k * 3, 7.2 - math.abs(k) * 0.4, 0, 1.9, 2.2)
			p.d("BellCloth", M.Fabric, if k == 0 then rgb(70, 130, 170) else rgb(226, 190, 90), k * 3, 5.2 - math.abs(k) * 0.4, 0, 0.9, 1.8, 0.2, 0, 0.3)
		end
		p.s("BellStone", M.Slate, rgb(110, 96, 92), 0, 1, 0, 5, 2, 3.4, 0, 0.2)
	end,
}
DRAW.glasssea = {
	-- a wave that stopped as it broke. There is a fish in it
	function(p)
		for k = 0, 3 do
			p.s("StillWave", M.Glass, rgb(120, 180, 230), -5.4 + k * 3.6, 3 + (k % 2) * 0.8, 0, 3.8, 6 + (k % 2) * 1.6, 2.6, -0.2)
			p.d("StillCrest", M.SmoothPlastic, rgb(240, 246, 255), -5.4 + k * 3.6, 6.4 + (k % 2) * 1.6, -1.8, 3.8, 1.3, 3, 0.4)
		end
		p.d("StillFish", M.Metal, rgb(255, 160, 70), 0.6, 3.6, -0.4, 2.6, 1.3, 0.6, 0, 0.2)
		p.d("FishTail", M.Metal, rgb(255, 190, 110), 2.2, 3.6, -0.7, 0.9, 1.5, 0.4, 0, 0.2)
		p.dc("StillFoam", M.SmoothPlastic, rgb(226, 238, 250), 0, 0.4, -2.4, 7, 0.7)
		p.l(0, 5, -3.4, 0.7, rgb(180, 214, 255), 34)
	end,
	-- a buoy with a bell in it, waiting for a wave
	function(p)
		p.sc("Buoy", M.Metal, rgb(196, 56, 48), 0, 1.8, 0, 8, 3.6, 0, 0, 0.1)
		p.dc("BuoyBand", M.Metal, WHITE, 0, 2.6, 0, 8.3, 1, 0, 0, 0.1)
		for k = 0, 3 do
			local a = k * PI / 2 + PI / 4
			p.s("BuoyLeg", M.Metal, IRON, math.cos(a) * 1.9 - 0.5, 7, math.sin(a) * 1.9, 0.6, 8, 0.6, math.sin(a) * -0.16, 0, math.cos(a) * 0.16 + 0.1)
		end
		p.dc("BuoyBell", M.Metal, GOLD, -0.6, 8, 0, 2.6, 2.6, 0, 0, 0.1)
		p.dc("BuoyCap", M.Metal, IRON, -1, 11.2, 0, 3, 0.7, 0, 0, 0.1)
		p.l(-1.2, 12.6, 0, 1.4, rgb(255, 120, 100), 34)
	end,
}
DRAW.choir = {
	-- three stands, the same page open on each, nobody to turn it
	function(p)
		for k = -1, 1 do
			local x, z = k * 5, math.abs(k) * -1.6
			p.s("MusicStand", M.Metal, IRON, x, 3, z, 0.9, 6, 0.9)
			p.s("StandFoot", M.Metal, IRON, x, 0.5, z, 3.4, 1, 3.4)
			p.d("StandTop", M.Wood, rgb(86, 58, 48), x, 6.6, z, 4.2, 0.5, 3.2, -0.6, -k * 0.2)
			p.d("Page", M.SmoothPlastic, rgb(244, 236, 214), x, 7, z - 0.1, 3.4, 0.2, 2.6, -0.6, -k * 0.2)
			p.d("Notes", M.SmoothPlastic, rgb(50, 40, 60), x, 7.15, z - 0.1, 2.6, 0.15, 0.3, -0.6, -k * 0.2)
		end
		p.l(0, 8.6, -1.6, 0.9, rgb(255, 226, 150), 34)
	end,
	-- the great bell that came down, cracked from lip to crown
	function(p)
		p.sc("GreatBell", M.Metal, rgb(176, 134, 66), 0, 5, 0, 8, 8, 0.2, 0, 0.24)
		p.dc("BellLip", M.Metal, GOLD, 1, 1.4, -0.8, 9.6, 1.4, 0.2, 0, 0.24)
		p.dc("BellCrown", M.Metal, rgb(150, 110, 52), -1.2, 9.4, 0.9, 5, 1.8, 0.2, 0, 0.24)
		p.d("BellCrack", M.Neon, rgb(255, 226, 150), 0.6, 4.6, -4.3, 0.4, 6.4, 0.5, 0.2, 0, 0.5)
		p.d("BellYoke", M.Wood, WOOD, -1.6, 11.4, 1.2, 6, 1.3, 1.6, 0, 0.3, 0.24)
		p.s("BrokenFloor", M.Marble, rgb(196, 184, 160), 5.6, 0.9, -1, 3, 1.8, 4, 0.1, 0.4, 0.2)
		p.s("BrokenFloor", M.Marble, rgb(206, 194, 170), -5, 0.7, -2, 3, 1.4, 3, 0, 0.7, -0.2)
		p.l(1.6, 5, -5.6, 0.6, rgb(255, 226, 150), 32)
	end,
}
DRAW.dyingstar = {
	-- an ember of it, kept in three rings so that it doesn't go out
	function(p)
		p.sc("EmberFoot", M.Basalt, rgb(54, 46, 56), 0, 1.2, 0, 8, 2.4)
		p.s("EmberStem", M.Metal, GOLD, 0, 3.8, 0, 1.4, 3.4, 1.4)
		p.db("StarEmber", M.Neon, rgb(255, 206, 130), 0, 9, 0, 3.6)
		for k = 0, 2 do
			for q = 0, 3 do
				local a = q * PI / 2 + k * 0.5
				p.d("EmberRing", M.Metal, if k == 1 then rgb(150, 110, 60) else GOLD, math.cos(a) * 3.8, 9 + math.sin(a) * 3.8 * (if k == 1 then 0.2 else 0.9), math.sin(a) * (if k == 1 then 3.6 else 1.2) * (k - 1 + 0.01) * 1, 0.6, 3.6, 0.6, if k == 1 then PI / 2 else 0, 0, a)
			end
		end
		p.l(0, 9, -2.8, 0.8, rgb(255, 206, 130), 42)
	end,
	-- its crust: black plates like a turtle's back, white-hot where they meet
	function(p)
		for k = 0, 4 do
			local a = k * PI * 2 / 5
			p.s("StarPlate", M.Basalt, rgb(50, 42, 50), math.cos(a) * 3.6, 2.2, math.sin(a) * 3.4, 4.6, 2.4, 4.6, math.sin(a) * 0.4, 0.3 - a, -math.cos(a) * 0.4)
		end
		p.s("StarPlate", M.Basalt, rgb(66, 56, 62), 0, 3.8, 0, 5, 2, 5, 0, 0.5)
		p.dc("StarHeat", M.Neon, rgb(255, 226, 170), 0, 2.3, 0, 8.6, 0.5)
		p.d("StarSpit", M.Neon, rgb(255, 180, 90), 0.6, 7.4, 0, 0.8, 5.4, 0.8, 0.1, 0.4, 0.15)
		p.db("SpitEnd", M.Neon, rgb(255, 226, 170), 0.2, 10.4, 0, 1.6)
		p.l(0, 6, -2.4, 0.7, rgb(255, 200, 130), 36)
	end,
}
DRAW.kingsroad = {
	-- a king's stone head on its side, bigger than your house door, crown still on
	function(p)
		local STONE = rgb(150, 140, 156)
		p.s("KingsHead", M.Slate, STONE, 0, 3.8, 0, 9, 7, 7, 0, 0.1, 0.18)
		p.d("KingsBrow", M.Slate, rgb(130, 120, 138), 1.4, 5.6, -3.6, 1.4, 5, 1.2, 0, 0.1, 0.18)
		p.d("KingsNose", M.Slate, rgb(166, 156, 170), -0.6, 4, -4, 3.4, 1.6, 1.8, 0, 0.1, 0.18)
		p.d("KingsEye", M.Neon, rgb(190, 110, 255), 0.2, 6, -3.7, 0.9, 1.5, 0.3, 0, 0.1, 0.18)
		p.d("KingsBeard", M.Slate, rgb(130, 120, 138), -4.8, 3, -1.4, 2.4, 6, 5, 0, 0.1, 0.18)
		for k = -1, 1 do
			p.s("KingsCrown", M.Metal, GOLD, 5.8, 4.8 + k * 0.4, k * 2.6, 3.4, if k == 0 then 3 else 2.2, 1.6, 0, 0.1, 0.18)
		end
		p.d("CrownGem", M.Neon, rgb(255, 80, 110), 5.6, 5.8, -3.6, 1, 1, 0.5, 0, 0, PI / 4)
		p.l(0, 6, -5.4, 0.6, rgb(200, 130, 255), 32)
	end,
	-- the coach that was to take him home, gilt and dust
	function(p)
		p.s("RoyalCoach", M.Wood, rgb(80, 40, 90), 0, 5, 0, 8, 5.4, 5, 0, 0, 0.05)
		p.d("CoachRoof", M.Metal, GOLD, -0.1, 8.1, 0, 9, 0.9, 5.8, 0, 0, 0.05)
		p.d("CoachWindow", M.Neon, rgb(200, 150, 255), 0, 6, -2.6, 2.8, 2.2, 0.3, 0, 0, 0.05)
		p.d("CoachDoor", M.Metal, GOLD, 0, 3.8, -2.6, 3.4, 0.4, 0.3, 0, 0, 0.05)
		for k = 0, 3 do
			p.dc("CoachWheel", M.Wood, GOLD, if k < 2 then -4.2 else 4.2, if k < 2 then 2.6 else 2.2, if k % 2 == 0 then -3.2 else 3.2, if k < 2 then 5.2 else 4.2, 0.8, PI / 2)
		end
		p.s("CoachShaft", M.Wood, WOOD, 7, 2.2, 0, 7, 0.7, 0.9, 0, 0, -0.16)
		p.db("CoachOrb", M.Metal, GOLD, -0.3, 9.6, 0, 2)
		p.l(-4.4, 7, -3, 0.9, rgb(255, 210, 140), 32)
	end,
}
DRAW.firstgate = {
	-- where the first ones slept: a tarp, a stove, eight cups, one of them full
	function(p)
		p.s("FirstTarp", M.Fabric, rgb(96, 110, 84), 0, 4.4, 1.6, 12, 0.5, 8, 0.7)
		p.s("TarpPole", M.Wood, WOOD, -5.6, 3.8, -1.4, 0.7, 7.6, 0.7)
		p.s("TarpPole", M.Wood, WOOD, 5.6, 3.8, -1.4, 0.7, 7.6, 0.7)
		p.sc("CampStove", M.Metal, IRON, 0, 1.3, -3.2, 2.8, 2.6)
		p.dc("StoveFire", M.Neon, rgb(110, 190, 255), 0, 2.7, -3.2, 1.8, 0.4)
		for k = 0, 3 do
			p.dc("TinCup", M.Metal, if k == 2 then rgb(110, 190, 255) else STEEL, -4.4 + k * 1.3, 0.8, -4 + (k % 2) * 0.8, 0.9, 1.3)
		end
		p.d("OldPack", M.Fabric, rgb(130, 90, 56), 4, 1.7, -2.6, 2.6, 3.2, 2, 0.1, 0.4)
		p.l(0, 3.8, -3.2, 0.7, rgb(130, 200, 255), 32)
	end,
	-- five swords planted in a row. The last place is empty, and has your height
	function(p)
		p.s("SwordStone", M.Slate, rgb(84, 92, 116), 0, 1.1, 0, 14, 2.2, 4)
		for k = 0, 4 do
			local x = -5.6 + k * 2.5
			p.d("PlantedSword", M.Metal, STEEL:Lerp(rgb(110, 190, 255), k * 0.12), x, 4.8, 0, 0.9, 6, 0.35, 0, 0, (k % 2) * 0.1 - 0.05)
			p.d("PlantedHilt", M.Metal, if k % 2 == 0 then GOLD else rgb(150, 116, 70), x, 8, 0, 2, 0.5, 0.6, 0, 0, (k % 2) * 0.1 - 0.05)
			p.d("PlantedGrip", M.Fabric, rgb(70, 44, 50), x, 9.1, 0, 0.5, 1.8, 0.5)
		end
		p.d("EmptySlot", M.Neon, rgb(110, 190, 255), 6.6, 2.3, 0, 1.2, 0.2, 0.6)
		p.l(6.4, 4, -0.6, 0.6, rgb(130, 200, 255), 32)
	end,
}
DRAW.colosseum = {
	-- the arms rack: take one, they said, and good luck
	function(p)
		p.s("ArmsFrame", M.Wood, WOOD, -5.6, 4.4, 0, 1.2, 8.8, 2.4)
		p.s("ArmsFrame", M.Wood, WOOD, 5.6, 4.4, 0, 1.2, 8.8, 2.4)
		p.d("ArmsBar", M.Wood, PLANK, 0, 7.6, 0, 12, 0.9, 0.9)
		p.d("ArmsBar", M.Wood, PLANK, 0, 2.2, 0, 12, 0.9, 0.9)
		p.d("Trident", M.Metal, rgb(176, 134, 66), -3.4, 5.8, -0.8, 0.5, 10.4, 0.5, 0, 0, 0.05)
		p.d("TridentHead", M.Metal, rgb(196, 154, 80), -3.6, 11, -0.8, 2.6, 0.6, 0.5)
		for k = -1, 1 do
			p.d("TridentTine", M.Metal, rgb(196, 154, 80), -3.6 + k * 1.1, 12, -0.8, 0.4, 1.9, 0.4)
		end
		p.dc("RoundShield", M.Metal, rgb(170, 50, 44), 0.6, 5, -1, 5, 0.7, PI / 2)
		p.dc("ShieldStar", M.Metal, GOLD, 0.6, 5, -1.4, 2.2, 0.3, PI / 2)
		p.d("ShortSword", M.Metal, STEEL, 3.8, 5, -0.8, 0.8, 5, 0.3)
		p.d("ShortHilt", M.Metal, GOLD, 3.8, 7.8, -0.8, 2, 0.5, 0.6)
	end,
	-- a chariot that lost its wheel at the turn, and its race
	function(p)
		p.s("Chariot", M.Metal, rgb(176, 134, 66), 0, 3, 0, 5.6, 1, 5.4, 0, 0, -0.2)
		p.s("ChariotFront", M.Metal, rgb(170, 50, 44), -2.8, 5.6, 0, 0.9, 5, 5.2, 0, 0, -0.1)
		p.d("ChariotSide", M.Metal, rgb(196, 154, 80), 0, 4.6, -2.6, 5, 2.8, 0.5, 0, 0, -0.2)
		p.d("ChariotSide", M.Metal, rgb(196, 154, 80), 0, 4.6, 2.6, 5, 2.8, 0.5, 0, 0, -0.2)
		p.dc("ChariotWheel", M.Wood, WOOD, 0.4, 2.6, 3.4, 5.2, 0.8, PI / 2)
		p.s("LostWheel", M.Wood, WOOD, 6.6, 0.6, -2.6, 4.4, 1.2, 4.4)
		p.d("ChariotPole", M.Wood, PLANK, -6.6, 2.4, 0, 7.4, 0.8, 0.8, 0, 0, 0.24)
		p.d("LaurelRing", M.Grass, rgb(120, 140, 60), -3.4, 6.6, 0, 0.4, 2, 2)
	end,
}
DRAW.drowned = {
	-- a tram on its last stop, weed for curtains, a light in the driver's window
	function(p)
		p.s("SunkTram", M.Metal, rgb(46, 116, 110), 0, 4, 0, 13, 7, 5.6, 0, 0, 0.05)
		p.d("TramBand", M.SmoothPlastic, rgb(226, 214, 176), 0, 2.6, 0, 13.2, 1.2, 5.8, 0, 0, 0.05)
		for k = -1, 1 do
			p.d("TramWindow", if k == -1 then M.Neon else M.Glass, if k == -1 then rgb(255, 224, 150) else rgb(120, 190, 196), k * 4, 5.2, -2.9, 2.9, 2.4, 0.3, 0, 0, 0.05)
		end
		p.d("TramRoof", M.Metal, rgb(36, 90, 86), -0.2, 7.8, 0, 12, 0.8, 4.6, 0, 0, 0.05)
		p.d("TramWeed", M.Grass, rgb(70, 130, 80), 2, 5.8, -3.2, 1.2, 5, 0.4, 0, 0, 0.1)
		p.d("TramWeed", M.Grass, rgb(70, 130, 80), 5.4, 5.4, -3.2, 0.9, 6, 0.4)
		p.db("TramCoral", M.SmoothPlastic, rgb(240, 120, 110), 5.6, 1.4, -3.4, 2.4)
		p.l(-4, 5.2, -4.2, 0.6, rgb(255, 224, 150), 34)
	end,
	-- a telephone box, water halfway up the glass, the receiver swinging
	function(p)
		local RED = rgb(186, 46, 44)
		p.s("BoxBack", M.Metal, RED, 0, 5, 2, 4.8, 10, 0.7)
		for s = -1, 1, 2 do
			p.s("BoxPost", M.Metal, RED, s * 2.2, 5, -1.8, 0.7, 10, 0.7)
			p.d("BoxGlass", M.Glass, rgb(170, 216, 220), s * 2.2, 5.4, 0, 0.3, 8, 3.4)
		end
		p.d("BoxTop", M.Metal, RED, 0, 10.4, 0, 5.6, 1.2, 5.2)
		p.d("BoxSign", M.Neon, rgb(255, 240, 200), 0, 9.6, -2.3, 3.6, 0.8, 0.3)
		p.d("BoxWater", M.Glass, rgb(70, 170, 190), 0, 2.4, 0, 3.8, 4.6, 3.6)
		p.d("Phone", M.Metal, IRON, 0, 5.8, 1.4, 1.8, 2.4, 0.8)
		p.d("Receiver", M.SmoothPlastic, rgb(30, 30, 36), 0.9, 4, 0.8, 0.5, 1.8, 0.5, 0.2, 0, 0.3)
		p.s("DrownedLamp", M.Metal, IRON, 6, 4.8, 0, 0.8, 9.6, 0.8, 0, 0, 0.3)
		p.l(4.4, 10, 0, 1.3, rgb(150, 236, 236), 34)
	end,
}
DRAW.crevasse = {
	-- a climber's tent, snow to the door, a rope that goes nowhere now
	function(p)
		for s = -1, 1, 2 do
			p.s("ClimbTent", M.Fabric, rgb(226, 120, 44), s * 2.4, 3.2, 0, 0.7, 7.6, 7.4, 0, 0, s * 0.62)
		end
		p.d("TentRidge", M.Metal, IRON, 0, 6.4, 0, 0.6, 0.6, 8.4)
		p.db("TentDrift", M.Snow, SNOW, -4.6, 0.6, 1.4, 4)
		p.db("TentDrift", M.Snow, SNOW, 4.4, 0.4, -1.6, 3.6)
		p.s("RopeAnchor", M.Metal, STEEL, 7.4, 1.8, -2.6, 0.8, 3.6, 0.8, 0.2, 0, -0.3)
		p.d("ClimbRope", M.Fabric, rgb(70, 130, 190), 5, 1.8, -3, 5, 0.4, 0.4, 0, 0.2, 0.3)
		p.d("IceAxe", M.Metal, STEEL, -5.6, 3, -2.6, 0.5, 5, 0.5, 0.1, 0, 0.3)
		p.d("AxeHead", M.Metal, IRON, -6.4, 5.4, -2.8, 3, 0.6, 0.5, 0, 0, 0.3)
		p.l(0, 3, -4, 0.9, rgb(255, 200, 120), 32)
	end,
	-- something with tusks walked in here when the ice was young. It is still walking
	function(p)
		p.s("DeepIce", M.Ice, ICE, 0, 5, 0.6, 11, 10, 6, 0, 0.1)
		p.d("DeepShadow", M.SmoothPlastic, rgb(60, 80, 120), 0.8, 5, -2.5, 7, 5.6, 0.4, 0, 0.1)
		p.db("DeepEye", M.Neon, rgb(150, 210, 255), -2.6, 6.4, -2.9, 0.8)
		for s = -1, 1, 2 do
			p.d("Tusk", M.Marble, BONE, -4 + s * 1.2, 3.6, -3.8 - s * 0.5, 5.4, 1, 1, 0, 0.7, -0.3)
			p.d("TuskTip", M.Marble, BONE, -6 + s * 1.2, 5.4, -5 - s * 0.5, 1, 2.8, 0.9, 0.2, 0.5, 0.3)
		end
		p.d("IceCap", M.Snow, SNOW, 0, 10.2, 0.6, 11.4, 0.9, 6.4, 0, 0.1)
		p.l(-1, 6, -4.4, 0.6, rgb(160, 210, 255), 32)
	end,
}

return function(KIND: { [string]: { any } }, Rest: any)
	for id, list in DRAW do
		KIND[id] = {}
		for k, draw in list do
			KIND[id][k] = Rest.measure(draw)
		end
	end
end
