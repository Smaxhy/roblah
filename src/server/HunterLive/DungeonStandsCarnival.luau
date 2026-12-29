--[[
	WHAT STANDS OUT ON THE FLOOR OF THE NIGHT CARNIVAL (BitLeveling, server; DungeonStands calls it). Its halls
	are four different rooms (Themes/carnival), so each has its own: a queue split round a rotten booth, racks of
	coats with a brass safe between them, a splintered boat and a wheel in the dry canal, and the wax choir's stall
	and the fire hoop in the chapel. In the last room, nothing: the ring stays clear.

		return function(KIND) -> PLAN        KIND.carnival, KIND.lastshow; PLAN[theme][room.nth] = which of them
]]
local V3, rgb, M, A, F = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles, CFrame.new
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local pi = math.pi
local UP, ACROSS = A(0, 0, pi / 2), A(0, pi / 2, 0)

local PLUM, INK, BONE, BRASS, RED = rgb(82, 52, 108), rgb(38, 32, 54), rgb(206, 180, 140), rgb(186, 128, 58), rgb(166, 46, 54)
local TEAL, WINE, WOOD, IRON, BULB, PALE = rgb(38, 112, 108), rgb(116, 40, 70), rgb(92, 62, 50), rgb(62, 58, 74), rgb(255, 200, 118), rgb(236, 214, 178)
local COATS = { WINE, rgb(58, 74, 96), rgb(150, 112, 66), PLUM, rgb(70, 96, 74), rgb(142, 58, 48) }

local function horse(c: any, at: CFrame, coat: Color3, saddle: Color3)
	c.deco(V3(2, 2.6, 5.4), at, coat, M.SmoothPlastic, "Horse", nil, true)
	c.deco(V3(1.5, 4.4, 1.8), at * F(0, 2.2, -2.7) * A(0.55, 0, 0), coat, M.SmoothPlastic, "Horse")
	c.deco(V3(1.3, 1.4, 3), at * F(0, 4, -4.1) * A(-0.35, 0, 0), coat, M.SmoothPlastic, "Horse")
	c.deco(V3(2.3, 0.9, 2.2), at * F(0, 1.2, 0.2), saddle, M.Fabric, "Saddle")
end

local LIST: { any } = {
	-- 1. the rotten booth: it leans, its awning has come down on one side
	{ 7, 6, 14, 19, function(c, cf)
		c.solid(V3(10, 11, 8), cf * F(0, 5.4, 0) * A(0, 0, 0.03), WINE, M.WoodPlanks, "Booth")
		c.solid(V3(12, 1.4, 10), cf * F(0, 0.7, 0), WOOD, M.WoodPlanks, "BoothFloor")
		c.deco(V3(6, 3.6, 0.6), cf * F(0, 7, -4), INK, M.SmoothPlastic, "BoothWindow")
		c.deco(V3(11, 0.7, 2.4), cf * F(0, 4.8, -4.6), WOOD, M.WoodPlanks, "Counter")
		for k = -1, 1 do
			c.deco(V3(4.2, 0.6, 11.4), cf * F(k * 4.2, 11.6, -0.6) * A(-0.12, 0, 0.03), if k == 0 then BONE else RED, M.Fabric, "Awning", nil, true)
		end
		c.deco(V3(9, 3, 0.7), cf * F(0, 14, -1) * A(0, 0, 0.03), BRASS, M.WoodPlanks, "BoothSign")
		c.deco(V3(1.2, 4, 1.2), cf * F(0, 12.6, -0.8), WOOD, M.Wood, "SignPost")
		c.lamp(cf * F(0, 16.6, -1), 2, BULB, 34)
		c.deco(V3(5, 5.4, 0.5), cf * F(5.2, 5.2, 0) * A(0, pi / 2, 0.03), PALE, M.Fabric, "Poster")
		c.deco(V3(5, 5.4, 0.5), cf * F(-5.2, 5.2, 0) * A(0, pi / 2, 0.03), TEAL, M.Fabric, "Poster")
	end },
	-- 2. a turnstile in a run of rope: three posts and an arm that gave way
	{ 9, 4, 16, 14, function(c, cf)
		for s = -1, 1, 2 do
			c.solid(V3(4, 7, 5), cf * F(s * 5.4, 3.5, 0), IRON, M.Metal, "Turnstile")
			c.deco(V3(4.6, 0.8, 5.6), cf * F(s * 5.4, 7.2, 0), BRASS, M.Metal, "TurnstileTop")
			c.deco(V3(2.2, 2.2, 2.2), cf * F(s * 3, 5, 0) * ACROSS, BRASS, M.Metal, "TurnstileHub", CYL)
			for k = 0, 2 do
				c.deco(V3(0.5, 4, 0.5), cf * F(s * 2.2, 5, 0) * A(k * 2 * pi / 3 + s * 0.3, 0, s * 0.5) * F(0, 2, 0), IRON, M.Metal, "TurnstileArm")
			end
		end
		c.deco(V3(12.4, 1, 1), cf * F(0, 12, 0), BRASS, M.Metal, "TurnstileArch")
		for s = -1, 1, 2 do
			c.deco(V3(1, 5.6, 1), cf * F(s * 5.4, 9.8, 0), BRASS, M.Metal, "TurnstileArch")
		end
		c.lamp(cf * F(0, 10.6, 0), 1.6, BULB, 28)
	end },
	-- 3. a double rack of coats on a floor of its own, hats along the top
	{ 9, 4, 18, 16, function(c, cf)
		c.solid(V3(16, 1, 6.6), cf * F(0, 0.5, 0), WOOD, M.WoodPlanks, "RackFloor")
		for s = -1, 1, 2 do
			c.solid(V3(1, 12, 6), cf * F(s * 7.6, 6.4, 0), BRASS, M.Metal, "RackEnd")
		end
		c.deco(V3(16.4, 0.8, 4.6), cf * F(0, 12.6, 0), WOOD, M.WoodPlanks, "HatShelf", nil, true)
		c.solid(V3(14, 8, 3.4), cf * F(0, 7.4, 0), COATS[2], M.Fabric, "Coats")
		for k = 0, 5 do
			c.deco(V3(2.1, 8.6 + (k * 2 % 3) * 0.6, 4.6), cf * F(-5.9 + k * 2.36, 7 - (k * 2 % 3) * 0.3, 0) * A(0, 0, (k % 3 - 1) * 0.03), COATS[k % #COATS + 1], M.Fabric, "Coat")
		end
		for k = -1, 1 do
			c.deco(V3(0.4, 3.8, 3.8), cf * F(k * 4.6, 13.2, 0) * UP, INK, M.Fabric, "HatBrim", CYL)
			c.deco(V3(2.4, 2.4, 2.4), cf * F(k * 4.6, 14.4, 0) * UP, if k == 0 then RED else INK, M.Fabric, "Hat", CYL)
		end
	end },
	-- 4. the brass safe on its trolley, a bell on top of it
	{ 6, 5, 13, 15, function(c, cf)
		c.solid(V3(11, 1.6, 9), cf * F(0, 1.4, 0), WOOD, M.WoodPlanks, "Trolley")
		c.solid(V3(9, 9, 7.6), cf * F(0, 6.6, 0), rgb(122, 86, 44), M.Metal, "Safe")
		c.deco(V3(7.4, 7.4, 0.8), cf * F(0, 6.6, -4), BRASS, M.Metal, "SafeDoor")
		c.deco(V3(1, 3.4, 3.4), cf * F(0, 6.8, -4.6) * ACROSS, IRON, M.Metal, "SafeWheel", CYL)
		c.deco(V3(1.4, 1.2, 1.2), cf * F(0, 6.8, -4.8) * ACROSS, BRASS, M.Metal, "SafeHub", CYL)
		c.deco(V3(9.6, 0.8, 8.2), cf * F(0, 11.4, 0), BRASS, M.Metal, "SafeTop")
		c.deco(V3(1, 4.4, 4.4), cf * F(0, 12.2, 0) * UP, BRASS, M.Metal, "Bell", CYL)
		c.deco(V3(2.4, 3.2, 3.2), cf * F(0, 13.6, 0) * UP, BRASS, M.Metal, "Bell", CYL)
		for s = -1, 1, 2 do
			for t = -1, 1, 2 do
				c.deco(V3(0.8, 2, 2), cf * F(s * 5, 1, t * 3.4), IRON, M.Metal, "TrolleyWheel", CYL)
			end
		end
	end },
	-- 5. a boat split down one side, tipped over on the bed
	{ 11, 5, 14, 12, function(c, cf)
		local hull = cf * F(0, 3.2, 0) * A(0.2, 0, 0.05)
		c.solid(V3(17, 1.6, 6.4), hull * F(0, -2, 0), WOOD, M.WoodPlanks, "BoatKeel")
		c.solid(V3(17, 4.6, 1), hull * F(0, 0.4, 3.4) * A(-0.22, 0, 0), TEAL, M.WoodPlanks, "BoatSide")
		c.deco(V3(9, 4.6, 1), hull * F(-4, 0.4, -3.4) * A(0.22, 0, 0), TEAL, M.WoodPlanks, "BoatSide", nil, true)
		c.deco(V3(4.4, 2.6, 0.9), hull * F(4.6, -0.8, -3.2) * A(0.22, 0, 0.12), rgb(28, 84, 82), M.WoodPlanks, "BoatBreak")
		for s = -1, 1, 2 do
			c.deco(V3(5.4, 4.8, 0.9), hull * F(s * 9.6, 0.5, s * 0) * A(0, s * 0.9, 0), TEAL, M.WoodPlanks, "BoatEnd", nil, true)
			c.deco(V3(5.4, 4.8, 0.9), hull * F(s * 9.6, 0.5, 0) * A(0, -s * 0.9, 0), TEAL, M.WoodPlanks, "BoatEnd")
		end
		c.deco(V3(18, 0.7, 1.4), hull * F(0, 2.9, 3.9), BRASS, M.WoodPlanks, "BoatRail")
		for k = -1, 1 do
			c.deco(V3(1.4, 0.7, 6.2), hull * F(k * 4.4, 0.4, 0), BONE, M.WoodPlanks, "BoatSeat")
		end
		c.deco(V3(1, 8.4, 1), hull * F(8.6, 4.4, 0), BRASS, M.Metal, "BoatLamp")
		c.lamp(hull * F(8.6, 9, 0), 1.7, rgb(120, 236, 232), 30)
	end },
	-- 6. the pipe organ on its cart, its pipes blown over to one side
	{ 7, 5, 17, 21, function(c, cf)
		c.solid(V3(12, 8, 7), cf * F(0, 6, 0), WINE, M.WoodPlanks, "OrganCart")
		c.solid(V3(12, 2, 5.4), cf * F(0, 1.4, 0), IRON, M.Metal, "OrganAxle")
		c.deco(V3(12.8, 0.8, 7.8), cf * F(0, 10.2, 0), BRASS, M.WoodPlanks, "OrganTrim", nil, true)
		c.deco(V3(9, 4, 0.6), cf * F(0, 6.8, -3.6), BONE, M.SmoothPlastic, "OrganFront")
		c.deco(V3(8, 0.7, 1.8), cf * F(0, 4.4, -4.2), PALE, M.SmoothPlastic, "OrganKeys")
		for s = -1, 1, 2 do
			c.deco(V3(1, 5, 5), cf * F(s * 4.6, 2.5, -3.6) * ACROSS, WOOD, M.WoodPlanks, "CartWheel", CYL)
			c.deco(V3(1.4, 1.6, 1.6), cf * F(s * 4.6, 2.5, -3.9) * ACROSS, BRASS, M.Metal, "WheelHub", CYL)
		end
		for k = 0, 5 do
			local h = 4.6 + (5 - k) * 1.1
			c.deco(V3(h, 1.7, 1.7), cf * F(-4.6 + k * 1.84, 10.4, 1) * A(0, 0, -0.05 * k) * F(0, h / 2, 0) * UP, BRASS, M.Metal, "OrganPipe", CYL, k % 2 == 0)
		end
	end },
	-- 7. a piece of the wheel, still upright on its stand, bent at the top
	{ 9, 4, 22, 20, function(c, cf)
		c.solid(V3(12, 2.4, 6), cf * F(0, 1.2, 0), WOOD, M.WoodPlanks, "WheelStand")
		local hub = cf * F(0, 10.4, 0) * A(0, 0, 0.2)
		for s = -1, 1, 2 do
			c.solid(V3(1.6, 10.6, 1.6), cf * F(s * 2.6, 6, 0) * A(0, 0, s * 0.28), IRON, M.Metal, "WheelLeg")
		end
		c.deco(V3(3.4, 3, 3), hub * ACROSS, BRASS, M.Metal, "WheelHub", CYL)
		for k = 0, 9 do
			local a = k / 10 * 2 * pi
			local r = if k == 2 then 7 elseif k == 3 then 7.4 else 8.2
			c.deco(V3(1.2, 5.9, 1.8), hub * A(0, 0, a) * F(r, 0, 0), RED, M.Metal, "WheelRim", nil, k % 2 == 0)
			if k % 2 == 0 then
				c.deco(V3(r, 0.6, 0.6), hub * A(0, 0, a) * F(r / 2, 0, 0), BRASS, M.Metal, "Spoke")
			end
		end
		c.lamp(cf * F(0, 3.2, -2.6), 1.6, BULB, 26)
	end },
	-- 8. a corner of the carousel: poles snapped short, one horse left
	{ 8, 7, 16, 17, function(c, cf)
		c.solid(V3(1.4, 14, 14), cf * F(0, 0.7, 0) * UP, TEAL, M.WoodPlanks, "Turntable", CYL)
		c.deco(V3(0.5, 11, 11), cf * F(0, 1.6, 0) * UP, BONE, M.WoodPlanks, "Turntable", CYL)
		c.solid(V3(11, 4, 4), cf * F(0, 6.6, 2) * UP, WINE, M.WoodPlanks, "Drum", CYL)
		c.deco(V3(1, 4.8, 4.8), cf * F(0, 11.6, 2) * UP, BRASS, M.WoodPlanks, "DrumBand", CYL)
		for k = 0, 3 do
			local at = cf * A(0, k * pi / 2 + 0.6, 0) * F(0, 1.4, -5)
			local h = if k == 0 then 14 else 5 + k * 1.3
			c.deco(V3(h, 0.8, 0.8), at * A(0, 0, (k % 2) * 0.12) * F(0, h / 2, 0) * UP, BRASS, M.Metal, "RidePole", CYL)
		end
		horse(c, cf * A(0, 0.6, 0) * F(0, 7, -5) * A(0, pi / 2, 0), PALE, RED)
		c.lamp(cf * F(0, 13.4, 2), 1.9, BULB, 30)
	end },
	-- 9. the choir's stall: three singers of wax on a step, alight
	{ 9, 5, 18, 16, function(c, cf)
		c.solid(V3(16, 3, 8), cf * F(0, 1.5, 0), WOOD, M.WoodPlanks, "ChoirStep")
		c.solid(V3(16, 7, 1.6), cf * F(0, 6, 3.4), rgb(70, 46, 40), M.WoodPlanks, "ChoirBack")
		c.deco(V3(17, 0.9, 2.6), cf * F(0, 9.7, 3.2), BRASS, M.WoodPlanks, "ChoirTop")
		for k = -1, 1 do
			local h = 6.6 - math.abs(k) * 1.2
			local at = cf * F(k * 5, 3, -0.4)
			c.deco(V3(h, 3.2, 3.2), at * F(0, h / 2, 0) * UP, PALE, M.SmoothPlastic, "Singer", CYL, true)
			c.deco(V3(h * 0.4, 4, 4), at * F(0, h * 0.2, 0) * UP, rgb(246, 230, 204), M.SmoothPlastic, "SingerWax", CYL)
			c.deco(V3(2.8, 2.8, 2.8), at * F(0, h + 0.9, 0), PALE, M.SmoothPlastic, "SingerHead", BALL)
			c.deco(V3(0.9, 1.1, 0.5), at * F(0, h + 0.6, -1.3), INK, M.SmoothPlastic, "SingerMouth")
			c.lamp(at * F(0, h + 3, 0), if k == 0 then 1.3 else 1, rgb(255, 178, 92), 24)
		end
	end },
	-- 10. the fire hoop, fallen from its frame and gone cold on one side
	{ 7, 4, 20, 20, function(c, cf)
		c.solid(V3(12, 2, 6), cf * F(0, 1, 0), IRON, M.Metal, "HoopStand")
		for s = -1, 1, 2 do
			c.solid(V3(1.6, 13, 1.6), cf * F(s * 6.2, 7.4, 0) * A(0, 0, s * 0.06), RED, M.Metal, "HoopPost")
		end
		local at = cf * F(0, 9.6, 0) * A(0, 0.2, 0.16)
		for k = 0, 9 do
			local a = k / 10 * 2 * pi
			c.deco(V3(1.2, 4.2, 1.2), at * A(0, 0, a) * F(5.9, 0, 0), if k < 6 then BRASS else rgb(74, 62, 66), M.Metal, "Hoop", nil, k % 2 == 0)
		end
		for k = 0, 3 do
			c.deco(V3(1.5, 2.6, 1.5), at * A(0, 0, 0.3 + k * 0.62) * F(6.4, 0, 0) * A(0, 0, -(0.3 + k * 0.62)), rgb(255, 150, 60), M.Neon, "HoopFlame")
		end
		c.lamp(at * F(0, 6.6, 0), 1.6, rgb(255, 160, 80), 36)
	end },
	-- 11. a little stage: painted flats, and three puppets left on their strings
	{ 9, 5, 22, 18, function(c, cf)
		c.solid(V3(16, 2.6, 9), cf * F(0, 1.3, 0), WOOD, M.WoodPlanks, "Stage")
		c.solid(V3(16, 11, 1), cf * F(0, 8, 3.8), rgb(44, 52, 92), M.WoodPlanks, "Scenery")
		c.deco(V3(0.4, 4.6, 4.6), cf * F(4.4, 10.4, 3.2) * ACROSS, PALE, M.SmoothPlastic, "PaintedMoon", CYL)
		c.deco(V3(15.6, 2.4, 0.6), cf * F(0, 3.8, 3.1), rgb(30, 60, 58), M.SmoothPlastic, "PaintedHill")
		for s = -1, 1, 2 do
			c.deco(V3(1, 13, 1), cf * F(s * 7.6, 9, -3), WOOD, M.Wood, "StagePost")
			c.deco(V3(2.6, 11, 1.2), cf * F(s * 6.2, 9.2, -2.8), WINE, M.Fabric, "StageCurtain", nil, true)
		end
		c.deco(V3(16.4, 1.6, 1.6), cf * F(0, 15.4, -3), BRASS, M.WoodPlanks, "StageBeam")
		for k = -1, 1 do
			local me = cf * F(k * 3.4, 6.8 + (k % 2) * 0.8, -1.6) * A(0, 0, k * 0.14)
			c.deco(V3(3.4, 2, 2), me * UP, COATS[k + 3], M.Fabric, "PuppetBody", CYL)
			c.deco(V3(2.1, 2.1, 2.1), me * F(0, 2.6, 0), PALE, M.SmoothPlastic, "PuppetHead", BALL)
			c.deco(V3(0.22, 15 - (6.8 + (k % 2) * 0.8) - 3, 0.22), cf * F(k * 3.4, (15 + 6.8 + (k % 2) * 0.8 + 3) / 2, -1.6 - 0.7), BONE, M.Fabric, "String")
			c.deco(V3(1.8, 2.6, 0.8), me * F(0, -2.8, 0), INK, M.Wood, "PuppetLegs")
		end
	end },
}

return function(KIND: { [string]: any }): { [string]: any }
	KIND.carnival, KIND.lastshow = LIST, LIST
	local plan = { { 1, 2 }, { 3, 4 }, { 5, 6, 7, 8 }, { 9, 10, 11 }, boss = {} }
	return { carnival = plan, lastshow = plan }
end
