--[[
	WHAT STANDS OUT ON THE FLOOR (BitLeveling, server; DungeonBuilder calls it). A hall with everything against its
	walls is a bare floor to fight on. In the places listed here two or three great things of the place's own stand
	out in the open: a carousel, rows of desks and a tipped bookcase, a broken mast in its rigging, seats and a grand
	piano, a telescope on its mount, an hourglass on its side with the sand run out of it. They are cover: what is
	solid stops you and what hunts you alike, nothing is so wide that a blow can't reach across it or so low and
	broad that somebody could stand on top out of reach.

	THE RULES (tests/dungeon_build_check): the middle of the hall stays clear from door to door (LANE each side of it),
	a boss's room keeps far more; round each one there is a way on every side that isn't a wall. Everything solid is
	marked Terrain, so monsters steer round it and nothing starts inside it.

		Stands.fits(b, room)            does this room get any?
		Stands.build(b, room, mark)     -> parts used (never more than Stands.PARTS)
]]
local Stands = {}
local give = (require(script.Parent:WaitForChild("Breath")) :: any).give -- (a long search goes on in the next frame)

local V3, rgb, M, A, F = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles, CFrame.new
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = A(0, 0, math.rad(90)) -- (a cylinder stood on its end)
local LANE, BAND = 15, 10 -- (the way through; what stands along a wall)

Stands.SIZE = { 1.1, 1.7, 118 } -- (least, most, and the hall, by its shorter side, in which one is as big as it is written)
Stands.MIDDLE = { market = true } -- (the first of these stands as near its hall's middle as the way through leaves it: you walk round it)
Stands.PARTS = 56 -- the most one room's take
Stands.APART = 40 -- from one to the next

-- ── the places' own ─────────────────────────────────────────────────────────
-- each: { half its length, half its depth, parts, how tall, draw(c, cf), most }; cf on the floor under its middle. All
-- of it is made bigger with the hall it stands in (Stands.SIZE), `most` times at the most
local KIND: { [string]: { any } } = {}

-- the fair
do
	local RED, CREAM, TEAL, GOLD, BULB = rgb(166, 32, 38), rgb(186, 166, 136), rgb(30, 104, 112), rgb(174, 118, 42), rgb(255, 212, 128)
	KIND.funfair = {
		-- the carousel: a striped drum, a tented roof over it, four horses still going round
		{ 11, 11, 24, 25, function(c, cf)
			c.solid(V3(14, 9, 9), cf * F(0, 7, 0) * UP, CREAM, M.WoodPlanks, "Drum", CYL)
			c.deco(V3(0.9, 21, 21), cf * F(0, 0.45, 0) * UP, TEAL, M.WoodPlanks, "Turntable", CYL)
			for k = 0, 2 do
				c.deco(V3(1.4, 9.6, 9.6), cf * F(0, 3 + k * 4, 0) * UP, if k == 1 then GOLD else RED, M.WoodPlanks, "DrumBand", CYL)
			end
			c.deco(V3(2.4, 23, 23), cf * F(0, 15.4, 0) * UP, RED, M.Fabric, "Canopy", CYL, true)
			c.deco(V3(2.6, 16, 16), cf * F(0, 17.8, 0) * UP, CREAM, M.Fabric, "Canopy", CYL)
			c.deco(V3(2.8, 8, 8), cf * F(0, 20.4, 0) * UP, RED, M.Fabric, "Canopy", CYL)
			c.lamp(cf * F(0, 23, 0), 2.6, BULB, 34)
			for k = 0, 3 do
				local at = cf * A(0, k * math.pi / 2 + 0.4, 0) * F(0, 5 + (k % 2) * 1.2, -7.6) * A(0, math.pi / 2, 0)
				local coat = if k % 2 == 0 then rgb(236, 230, 220) else rgb(120, 72, 46)
				c.deco(V3(2, 2.6, 5.4), at, coat, M.SmoothPlastic, "Horse", nil, true)
				c.deco(V3(1.5, 4.6, 1.8), at * F(0, 2.4, -2.8) * A(0.55, 0, 0), coat, M.SmoothPlastic, "Horse")
				c.deco(V3(2.4, 0.9, 2.2), at * F(0, 1.4, 0.2), if k % 2 == 0 then RED else TEAL, M.Fabric, "Saddle")
			end
		end },
		-- the high striker: a board twice a house high, lamps up it, a bell on top nobody rang
		{ 5, 4, 12, 29, function(c, cf)
			local h = 26
			c.solid(V3(8, 3.4, 6.4), cf * F(0, 1.7, 0), RED, M.WoodPlanks, "StrikerBase")
			c.solid(V3(4, h, 1.8), cf * F(0, h / 2, 1.6), CREAM, M.WoodPlanks, "StrikerBoard")
			c.deco(V3(1.2, h - 5, 0.4), cf * F(0, h / 2 + 1, 0.6), RED, M.SmoothPlastic, "Scale")
			for k = 0, 3 do
				c.deco(V3(1.3, 1.3, 0.7), cf * F(if k % 2 == 0 then -1.3 else 1.3, 7 + k * (h - 10) / 4, 0.5), BULB, M.Neon, "Bulb")
			end
			c.lamp(cf * F(0, h + 1.4, 1.2), 3, GOLD, 30)
			c.deco(V3(3.6, 2.4, 2.4), cf * F(0, 4.6, -1.4) * A(0, 0.4, 0), rgb(96, 70, 52), M.Wood, "Mallet", CYL, true)
			c.deco(V3(0.8, 0.8, 7), cf * F(1.8, 4.2, -4) * A(0.5, 0.5, 0), GOLD, M.Wood, "Handle")
		end },
		-- two bumper cars, run into each other and left
		{ 9, 5, 14, 14, function(c, cf)
			for s = -1, 1, 2 do
				local at = cf * F(s * 4.8, 0, s * 0.8) * A(0, s * 0.35, 0)
				local col = if s < 0 then TEAL else RED
				c.solid(V3(7.4, 3, 5.4), at * F(0, 1.9, 0), col, M.SmoothPlastic, "BumperCar")
				c.deco(V3(8.4, 1, 6.4), at * F(0, 0.9, 0), rgb(36, 34, 44), M.SmoothPlastic, "Bumper")
				c.deco(V3(2, 3.6, 4.4), at * F(s * 2.4, 4.6, 0), CREAM, M.Fabric, "Seat", nil, true)
				c.deco(V3(0.4, 11, 0.4), at * F(s * 3.4, 8, 0), GOLD, M.Metal, "Pole")
				c.deco(V3(1.6, 1.4, 4), at * F(-s * 3, 3.2, 0), BULB, M.Neon, "Headlamp")
			end
		end },
	}
end

-- the school
do
	local WOOD, GREEN, ORANGE, CHALK = rgb(128, 82, 48), rgb(30, 72, 58), rgb(184, 98, 30), rgb(182, 186, 174)
	local NAVY, BLUE, STEEL = rgb(32, 48, 78), rgb(44, 88, 146), rgb(96, 102, 112)
	local GLOBE: { { any } } = {
		{ -24, 40, 7.4 }, { 2, 24, 5 }, { 16, -8, 6.4 }, { 20, -34, 4.6 }, -- (two joined by a narrow neck)
		{ 118, 44, 8 }, { 158, 46, 7.6 }, { 192, 34, 6.4 }, { 104, 8, 7, false, true }, { 114, -18, 5.4 }, { 164, 16, 4.8 }, -- (the great one, its south dry)
		{ 214, -26, 6, false, true }, { 230, 2, 4 },
		{ 0, 90, 6.4, true }, { 0, -90, 7, true }, -- (the ice)
	}
	KIND.nightschool = {
		-- desks in two rows, as they were left, one chair pushed back. (never bigger than a pupil's: as tall as the hall
		-- made them, the backs of their chairs hid you and all you fought)
		{ 10, 7, 25, 6, function(c, cf)
			for k = 0, 3 do
				local at = cf * F(if k % 2 == 0 then -4.8 else 4.8, 0, if k < 2 then -3.4 else 3.8) * A(0, (k - 1.5) * 0.06, 0)
				c.solid(V3(5.8, 3.1, 2.6), at * F(0, 1.55, 0), NAVY, M.SmoothPlastic, "Desk")
				c.deco(V3(7, 0.45, 3.6), at * F(0, 3.3, 0), WOOD, M.WoodPlanks, "DeskTop", nil, true)
				local chair = at * F(0.6, 0, if k == 2 then 4 else 2.9) * A(0, if k == 2 then 0.6 else 0, 0)
				c.deco(V3(3, 0.35, 2.7), chair * F(0, 2.1, 0), BLUE, M.SmoothPlastic, "Chair", nil, true)
				c.deco(V3(3, 1.6, 0.35), chair * F(0, 3.9, 1.4) * A(0.14, 0, 0), BLUE, M.SmoothPlastic, "Chair", nil, true)
				for side = -1, 1, 2 do
					c.deco(V3(0.3, 3.6, 0.3), chair * F(side * 1.3, 1.8, 1.25), STEEL, M.Metal, "ChairLeg")
				end
			end
			c.deco(V3(2.4, 0.5, 1.8), cf * F(-4, 3.75, -3.4) * A(0, 0.5, 0), CHALK, M.SmoothPlastic, "Book")
		end, 1 },
		-- a bookcase gone over against another, what was on it all over the floor
		{ 11, 5, 16, 14, function(c, cf)
			c.solid(V3(20, 13, 3), cf * F(0, 6.4, 2), WOOD, M.WoodPlanks, "Bookcase", nil, nil, true)
			c.deco(V3(20, 12.4, 2.6), cf * F(0, 6.4, -1.4) * A(0.42, 0, 0), WOOD, M.WoodPlanks, "TippedCase", nil, true)
			local BOOKS = { rgb(150, 44, 40), rgb(36, 80, 110), rgb(206, 140, 46), GREEN }
			for k = 0, 2 do
				c.deco(V3(18, 2.7, 0.8), cf * F(0, 2.8 + k * 3.6, -4.1 + k * 1.6) * A(0.42, 0, 0), BOOKS[k + 1], M.Fabric, "Books")
				c.deco(V3(17, 2.8, 0.6), cf * F(0, 3 + k * 4, 3.7), BOOKS[(k + 1) % 4 + 1], M.Fabric, "Books")
			end
			for k = 0, 5 do
				c.deco(V3(2.6, 0.3, 1.9), cf * F(-8 + k * 3.2, 0.1, -6 - (k % 3) * 0.7) * A(0, k * 1.3, 0), BOOKS[k % 4 + 1], M.Fabric, "Book")
			end
		end },
		-- the globe from the geography room, as tall as a door. Its lands are smaller balls that come a hand's breadth out
		-- of the big one, a few to each, so they have coasts; way round and way up in degrees, then how big the ball is
		{ 6, 6, 18, 16, function(c, cf)
			c.solid(V3(2.4, 9, 9), cf * F(0, 1.2, 0) * UP, WOOD, M.Wood, "GlobeFoot", CYL)
			c.solid(V3(10, 10, 10), cf * F(0, 8.6, 0), rgb(28, 86, 116), M.SmoothPlastic, "Globe", BALL)
			c.deco(V3(0.8, 13, 13), cf * F(0, 8.6, 0) * A(0, 0, 0.4), ORANGE, M.Metal, "Meridian", CYL)
			for _, l in GLOBE do
				local size, ice = l[3], l[4]
				c.deco(V3(size, size, size), cf * F(0, 8.6, 0) * A(0, math.rad(l[1]), 0) * A(math.rad(l[2]), 0, 0) * F(0, 0, -5.3 + size / 2), if ice then rgb(206, 220, 226) elseif l[5] then rgb(150, 132, 78) else rgb(66, 116, 62), if ice then M.Snow else M.Grass, "Land", BALL)
			end
			c.deco(V3(1.2, 5, 1.2), cf * F(0, 3, 0), WOOD, M.Wood, "GlobeStem")
		end },
	}
end

-- the ship
do
	local OAK, TAR, BRASS, SEA, ROPE, SAIL = rgb(112, 74, 46), rgb(50, 38, 34), rgb(164, 114, 46), rgb(40, 168, 152), rgb(166, 134, 86), rgb(206, 190, 154)
	KIND.wreck = {
		-- the mast that came through the deck, its yard and its sail with it
		{ 12, 6, 14, 17, function(c, cf)
			c.solid(V3(15, 5, 5), cf * F(-7, 7.4, 1) * UP, OAK, M.Wood, "MastStump", CYL)
			c.solid(V3(20, 4, 4), cf * F(2.4, 5, 1) * A(0, 0.08, -0.3), OAK, M.Wood, "FallenMast", CYL, true, true)
			c.deco(V3(1.4, 9, 9), cf * F(-7, 11.6, 1) * UP, TAR, M.Wood, "CrowsNest", CYL, true)
			c.deco(V3(2.4, 5.6, 5.6), cf * F(-7, 4, 1) * UP, BRASS, M.Metal, "MastBand", CYL)
			c.deco(V3(14, 9, 0.6), cf * F(3, 4.6, -3) * A(0.5, 0.08, -0.3), SAIL, M.Fabric, "Sail", nil, true)
			c.deco(V3(10, 0.6, 7), cf * F(4.6, 0.6, -5.6) * A(0.06, 0.3, 0), SAIL, M.Fabric, "Sail")
			c.deco(V3(1.2, 1.2, 15), cf * F(-1.6, 8, 1) * A(0, 0.2, 0), TAR, M.Wood, "Yard")
			for k = 0, 2 do
				c.deco(V3(0.4, 13 - k * 2, 0.4), cf * F(-3.6 + k * 2.4, 7 - k * 0.6, -1.6 + k * 1.4) * A(0.3, 0, -0.7), ROPE, M.Fabric, "Rigging")
			end
			c.deco(V3(1.6, 5, 5), cf * F(-6, 0.9, -5) * UP, ROPE, M.Fabric, "Coil", CYL)
			c.lamp(cf * F(-7, 13, -3.6), 2, rgb(255, 190, 104), 34)
		end },
		-- a longboat, keel up on its blocks
		{ 10, 5, 11, 9, function(c, cf)
			c.solid(V3(17, 4.4, 6.4), cf * F(0, 3.2, 0), OAK, M.WoodPlanks, "Longboat", nil, true, true)
			c.deco(V3(19, 2.4, 4.4), cf * F(0, 6.2, 0), OAK, M.WoodPlanks, "Hull", nil, true)
			c.deco(V3(21, 1.2, 1.2), cf * F(0, 7.8, 0), TAR, M.Wood, "Keel")
			for s = -1, 1, 2 do
				c.deco(V3(4.6, 3.6, 4.6), cf * F(s * 8.8, 3.6, 0) * A(0, math.pi / 4, 0), OAK, M.WoodPlanks, "Bow")
				c.deco(V3(19, 0.8, 0.6), cf * F(0, 1.6, s * 3.4), SEA, M.SmoothPlastic, "Stripe")
				c.deco(V3(14, 0.3, 1), cf * F(s * 2, 0.1, s * 5.4) * A(0, s * 0.2, 0), ROPE, M.Wood, "Oar")
			end
		end },
		-- her anchor, stood in the planks where it fell
		{ 6, 4, 10, 22, function(c, cf)
			local at = cf * A(0, 0, 0.2)
			c.solid(V3(2.6, 17, 2.6), at * F(0, 8, 0), rgb(48, 50, 58), M.Metal, "AnchorShank")
			c.solid(V3(12, 3, 3), at * F(0, 1.6, 0), rgb(48, 50, 58), M.Metal, "AnchorArms")
			for s = -1, 1, 2 do
				c.deco(V3(3, 6, 2.6), at * F(s * 6, 3.6, 0) * A(0, 0, -s * 0.5), rgb(48, 50, 58), M.Metal, "Fluke", nil, true)
			end
			c.deco(V3(9, 1.4, 1.4), at * F(0, 14, 0), OAK, M.Wood, "Stock")
			c.deco(V3(1, 5, 5), at * F(0, 18, 0) * A(0, math.pi / 2, 0), BRASS, M.Metal, "Ring", CYL)
			for k = 0, 2 do
				c.deco(V3(2.4, 0.3, 1.6), cf * F(-4 - k * 2.2, 0.1, -3 - (k % 2) * 1.2) * A(0, k * 0.9, 0), rgb(70, 70, 78), M.Metal, "Chain")
			end
		end },
	}
end

-- the opera house
do
	local VELVET, GOLD, IVORY, EBONY, LAMP = rgb(138, 18, 30), rgb(172, 118, 44), rgb(180, 166, 142), rgb(34, 26, 30), rgb(255, 206, 128)
	KIND.opera = {
		-- two rows of the stalls, still bolted down
		{ 11, 7, 14, 9, function(c, cf)
			for s = -1, 1, 2 do
				local row = cf * F(0, 0, s * 4.4)
				c.solid(V3(19, 3, 4), row * F(0, 1.7, 0), VELVET, M.Fabric, "Seats", nil, nil, true)
				c.deco(V3(19, 5.4, 1.2), row * F(0, 5.4, 2) * A(-0.14, 0, 0), VELVET, M.Fabric, "SeatBacks", nil, true)
				c.deco(V3(20, 0.9, 1.6), row * F(0, 8.2, 2.4), GOLD, M.Metal, "SeatRail")
				for k = -1, 1 do
					c.deco(V3(1, 3.6, 4.4), row * F(k * 9.6, 3, 0), GOLD, M.Wood, "Arm")
				end
			end
		end },
		-- a grand piano with its lid up
		{ 7, 7, 12, 15, function(c, cf)
			c.solid(V3(12, 3, 9), cf * F(0, 4.8, 0), EBONY, M.Wood, "Piano", nil, true)
			c.deco(V3(8, 3, 5), cf * F(-1.6, 4.8, 5.6) * A(0, 0.3, 0), EBONY, M.Wood, "PianoTail")
			c.deco(V3(12.4, 0.7, 10), cf * F(-3.8, 10, 1) * A(0, 0, -0.85), EBONY, M.Wood, "Lid", nil, true)
			c.deco(V3(11, 0.8, 8), cf * F(0, 6.4, 0.4), GOLD, M.Metal, "Strings")
			c.deco(V3(10.6, 0.6, 2.2), cf * F(0, 5.2, -5.2), IVORY, M.SmoothPlastic, "Keys")
			c.deco(V3(10.2, 0.4, 1), cf * F(0, 5.6, -4.7), EBONY, M.SmoothPlastic, "Keys")
			for k = 0, 2 do
				c.deco(V3(1.4, 3.4, 1.4), cf * F(if k == 2 then 0 else (k * 2 - 1) * 4.8, 1.7, if k == 2 then 5 else -3.4), GOLD, M.Wood, "Leg")
			end
			c.solid(V3(6, 2.6, 2.6), cf * F(0, 1.5, -9.4), VELVET, M.Fabric, "Stool")
			c.lamp(cf * F(4.4, 7.8, -3), 1.4, LAMP, 26)
		end },
		-- the great chandelier, come down
		{ 9, 9, 15, 11, function(c, cf)
			c.solid(V3(5, 7, 7), cf * F(0, 2.6, 0) * UP, GOLD, M.Metal, "ChandelierHeart", CYL)
			c.deco(V3(1.3, 17, 17), cf * F(0, 3, 0) * A(0.16, 0, 0) * UP, GOLD, M.Metal, "Chandelier", CYL, true)
			c.deco(V3(1.4, 11, 11), cf * F(0, 6, 0) * A(0.16, 0, 0) * UP, GOLD, M.Metal, "Chandelier", CYL)
			for k = 0, 5 do
				local a = k * math.pi / 3
				c.deco(V3(1.5, 3, 1.5), cf * A(0.16, 0, 0) * F(math.cos(a) * 7.4, 5, math.sin(a) * 7.4), LAMP, M.Neon, "Candle")
			end
			for k = 0, 2 do
				c.deco(V3(2.6, 0.9, 1.4), cf * F(2 + k * 2.2, 8.2 - k * 2.4, 1 + k * 1.6) * A(0, 0.5, -0.8), GOLD, M.Metal, "Chain")
			end
			c.lamp(cf * F(0, 8.4, 0), 2, LAMP, 38)
		end },
	}
end

-- the observatory
do
	local BLUE, BRASS, PALE, STAR, SKY = rgb(36, 48, 104), rgb(168, 112, 42), rgb(126, 134, 172), rgb(255, 220, 146), rgb(96, 176, 255)
	KIND.observatory = {
		-- a telescope as long as a bus, on its fork
		{ 10, 5, 13, 22, function(c, cf)
			c.solid(V3(4.4, 10, 10), cf * F(0, 2.2, 0) * UP, BLUE, M.Marble, "Mount", CYL)
			c.solid(V3(4, 7, 4), cf * F(0, 7.6, 0), PALE, M.Marble, "Pier")
			for s = -1, 1, 2 do
				c.deco(V3(3, 9, 1.4), cf * F(0, 12, s * 3.6), BRASS, M.Metal, "Fork")
			end
			local tube = cf * F(0, 14.4, 0) * A(0, 0, 0.5)
			c.deco(V3(21, 5.4, 5.4), tube, BRASS, M.Metal, "Telescope", CYL, true)
			for s = -1, 1, 2 do
				c.deco(V3(1.8, 6.6, 6.6), tube * F(s * 7.6, 0, 0), BLUE, M.Metal, "TubeBand", CYL)
			end
			c.deco(V3(0.6, 5, 5), tube * F(10.6, 0, 0), SKY, M.Neon, "Lens", CYL)
			c.deco(V3(4, 2, 2), tube * F(-12, 0, 0), BRASS, M.Metal, "Eyepiece", CYL)
			c.deco(V3(3.6, 3.6, 1), cf * F(0, 9, -2.6), BRASS, M.Metal, "Wheel")
			c.lamp(cf * F(0, 5.6, -4.4), 1.4, STAR, 30)
		end },
		-- the sun and its worlds, on their arms
		{ 9, 9, 14, 16, function(c, cf)
			c.solid(V3(3, 9, 9), cf * F(0, 1.5, 0) * UP, BLUE, M.Marble, "OrreryFoot", CYL)
			c.solid(V3(9, 2, 2), cf * F(0, 7, 0) * UP, BRASS, M.Metal, "OrreryPost", CYL)
			c.deco(V3(1, 16, 16), cf * F(0, 3.4, 0) * UP, BRASS, M.Metal, "OrreryDial", CYL, true)
			c.lamp(cf * F(0, 13, 0), 4.6, STAR, 40)
			for k, w in { { 5, 2.6, rgb(206, 92, 48) }, { 6.6, 3.8, rgb(48, 142, 190) }, { 7.4, 2.6, rgb(150, 82, 186) } } do
				local arm = cf * F(0, 8.4 + k * 0.7, 0) * A(0, k * 2.2, 0)
				c.deco(V3(w[1], 0.7, 0.7), arm * F(w[1] / 2, 0, 0), BRASS, M.Metal, "Arm")
				c.deco(V3(w[2], w[2], w[2]), arm * F(w[1], 1.6, 0), w[3], M.SmoothPlastic, "World", BALL, true)
			end
		end },
		-- the first lens, cracked across, in its ring
		{ 8, 4, 12, 18, function(c, cf)
			c.solid(V3(11, 3.4, 6), cf * F(0, 1.7, 0), BLUE, M.Marble, "LensFoot")
			c.solid(V3(1.6, 13, 13), cf * F(0, 9.4, 0) * A(0, math.pi / 2, 0), SKY, M.Glass, "GreatLens", CYL, nil, nil, 0.25)
			for k = 0, 7 do
				local a = k * math.pi / 4
				c.deco(V3(6, 1.6, 2.4), cf * F(0, 9.4, 0) * A(0, 0, a) * F(0, 7, 0), BRASS, M.Metal, "LensRing")
			end
			c.deco(V3(9, 0.4, 2), cf * F(0.6, 9.6, 0) * A(0, 0, 0.9), PALE, M.Neon, "Crack")
		end },
	}
end

-- the hourglass
do
	local SAND, GOLDEN, BRASS, GLASS = rgb(178, 120, 58), rgb(255, 196, 96), rgb(150, 98, 40), rgb(40, 170, 174)
	KIND.hourglass = {
		-- one as big as a van on its side, one bell gone and the sand run out over the floor
		{ 11, 6, 14, 12, function(c, cf)
			c.solid(V3(2, 11, 11), cf * F(-9, 5.6, 0), BRASS, M.Metal, "GlassCap", CYL)
			c.solid(V3(6, 9, 9), cf * F(-5, 5.4, 0), GLASS, M.Glass, "Bell", CYL, nil, nil, 0.35)
			c.deco(V3(3.4, 6, 6), cf * F(-0.6, 5.4, 0), GLASS, M.Glass, "Bell", CYL, nil, nil, 0.35)
			c.deco(V3(2, 3, 3), cf * F(2, 5.4, 0), BRASS, M.Metal, "Neck", CYL)
			for k = 0, 2 do
				local a = k * math.pi * 2 / 3 + 0.5
				c.deco(V3(18, 1.2, 1.2), cf * F(0, 5.6 + math.sin(a) * 4.8, math.cos(a) * 4.8), BRASS, M.Metal, "Spindle")
			end
			c.deco(V3(5, 7, 7), cf * F(-5.4, 4.2, 0), SAND, M.Sand, "GlassSand", CYL)
			c.solid(V3(3, 9, 9), cf * F(6.4, 0.9, 0) * UP, SAND, M.Sand, "SpilledSand", CYL)
			c.deco(V3(2.4, 5, 5), cf * F(5.8, 3.2, 0.4) * UP, SAND, M.Sand, "SpilledSand", CYL, true)
			c.deco(V3(5.4, 0.9, 0.9), cf * F(4.4, 4.8, 0) * A(0, 0, -0.5), GOLDEN, M.Neon, "Trickle")
			for k = 0, 2 do
				c.deco(V3(4, 0.5, 2.6), cf * F(3 + k * 3, 0.5, -5 + (k % 2) * 1.6) * A(0, k * 1.1, 0.12), GLASS, M.Glass, "Shard", nil, nil, nil, 0.3)
			end
		end },
		-- the face of a clock, half in the sand, five past nothing
		{ 9, 5, 12, 17, function(c, cf)
			local face = cf * F(0, 7, 0) * A(0.22, 0, 0)
			c.solid(V3(2, 17, 17), face * A(0, math.pi / 2, 0), BRASS, M.Metal, "ClockFace", CYL)
			c.deco(V3(2.4, 14, 14), face * A(0, math.pi / 2, 0), rgb(236, 214, 170), M.Marble, "Dial", CYL)
			for k = 0, 5 do
				c.deco(V3(1, 2.6, 0.6), face * A(0, 0, k * math.pi / 3) * F(0, 5.4, -1.4), rgb(62, 40, 40), M.Metal, "Hour")
			end
			c.deco(V3(0.9, 6, 0.6), face * A(0, 0, -0.5) * F(0, 2.6, -1.5), GLASS, M.Metal, "Hand")
			c.deco(V3(0.9, 4.4, 0.6), face * A(0, 0, 0.9) * F(0, 1.8, -1.6), GLASS, M.Metal, "Hand")
			c.solid(V3(15, 3, 7), cf * F(0, 1, 0.6), SAND, M.Sand, "Drift", nil, nil, true)
		end },
		-- a sundial, with no sun
		{ 7, 6, 8, 15, function(c, cf)
			c.solid(V3(2.4, 12, 12), cf * F(0, 1.2, 0) * UP, rgb(130, 82, 58), M.Sandstone, "DialStep", CYL)
			c.solid(V3(3, 8.6, 8.6), cf * F(0, 3.9, 0) * UP, rgb(150, 98, 68), M.Sandstone, "DialStone", CYL)
			c.deco(V3(0.7, 9.6, 9.6), cf * F(0, 5.7, 0) * UP, BRASS, M.Metal, "Dial", CYL, true)
			c.deco(V3(1.2, 9, 1.4), cf * F(0, 9.6, 0) * A(0.62, 0, 0), BRASS, M.Metal, "Gnomon", nil, true)
			c.lamp(cf * F(0, 11.6, 2), 1.8, GOLDEN, 34)
			for s = -1, 1, 2 do
				c.deco(V3(1, 0.7, 3.4), cf * F(s * 3.4, 6.2, 0), GLASS, M.Neon, "Hour")
			end
		end },
	}
end
pcall(function() -- (the commonest places, E to B: a file of their own)
	(require(script.Parent:WaitForChild("DungeonStandsCommon")) :: any)(KIND)
	local Rest = (require(script.Parent:WaitForChild("DungeonStandsRest")) :: any)(KIND);
	(require(script.Parent:WaitForChild("DungeonStandsHigh")) :: any)(KIND, Rest)
end)
-- (a place whose halls come in an order of their own, room.nth: which of its things stand in which, and "boss")
Stands.PLAN = {} :: { [string]: any }
pcall(function()
	Stands.PLAN = (require(script.Parent:WaitForChild("DungeonStandsCarnival")) :: any)(KIND)
end)
Stands.KIND = KIND

-- ── where they stand ────────────────────────────────────────────────────────
-- (what happens in some halls leaves room for them; a run, a trap corridor, a room of rules don't)
local CALM = { hazard = true, ambush = true, surge = true, collapse = true }
function Stands.fits(b: any, room: any): boolean
	return KIND[b.theme] ~= nil and (room.kind == "halls" or room.kind == "boss") and not room.annex and not room.islands and not room.noFloor and not room.grove
		and (room.event == nil or CALM[room.event] == true) and room.W >= 78 and room.D >= 96
end

function Stands.build(b: any, room: any, mark: any): number
	local list = KIND[b.theme]
	if not list or not Stands.fits(b, room) then
		return 0
	end
	local plan = Stands.PLAN[b.theme]
	if plan then
		local mine = if room.kind == "boss" then plan.boss else plan[((room.nth or 1) - 1) % #plan + 1]
		local all = list
		list = {}
		for _, k in mine do
			table.insert(list, all[k])
		end
		if #list == 0 then
			return 0
		end
	end
	local W, D = room.W, room.D
	local boss = room.kind == "boss"
	local start = b.count
	-- (its own rolls, from where the room is: the builder's go on as they would have)
	local s = (math.floor(W * 137 + D * 19 + math.abs(room.zNear) * 11 + (room.index or 1) * 691) % 2147483646) + 1
	local function r(from: number, to: number): number
		s = (s * 48271) % 2147483647
		return from + (to - from) * s / 2147483647
	end
	local own = {} -- (what this one is made of: the next must stand clear of it)
	local size0 = math.clamp(math.min(W, D) / Stands.SIZE[3], Stands.SIZE[1], Stands.SIZE[2])
	local c: any = { room = room, base = F(0, 0, 0), k = 1 }
	local function big(cf: CFrame): CFrame
		local rel = c.base:ToObjectSpace(cf)
		return c.base * F(rel.Position * c.k) * rel.Rotation
	end
	-- (how far a thing is from anything solid: one you could walk through, away from the rest, is made solid itself)
	local function alone(at: Vector3, size: Vector3): boolean
		if at.Y - size.Magnitude / 2 > room.floorY + 14.4 or at.Y + math.min(size.X, size.Y, size.Z) / 2 < room.floorY + 0.5 then
			return false
		end
		for _, box in room.blocks do
			local l = box.cf:PointToObjectSpace(at)
			if V3(math.max(math.abs(l.X) - box.half.X, 0), math.max(math.abs(l.Y) - box.half.Y, 0), math.max(math.abs(l.Z) - box.half.Z, 0)).Magnitude < 6.8 then
				return false
			end
		end
		return true
	end
	c.solid = function(size, cf, color, mat, name, shape, shadow, long, transparency): BasePart
		size, cf = size * c.k, big(cf)
		local p = mark(room, b:solid(size, cf, color, mat, { name = name, shape = shape, role = false, transparency = transparency }))
		if long then
			room.blocks[#room.blocks].long = true
		end
		local _ = shadow
		return p
	end
	c.deco = function(size, cf, color, mat, name, shape, shadow, _long, transparency): BasePart
		if alone(big(cf).Position, size * c.k) then
			return c.solid(size, cf, color, mat, name, shape, shadow, nil, transparency)
		end
		size, cf = size * c.k, big(cf)
		return b:deco(size, cf, color, mat, { name = name, shape = shape, shadow = shadow, role = false, transparency = transparency })
	end
	c.lamp = function(cf, size, color, range)
		local at = big(cf).Position
		if alone(at, V3(size, size, size)) then
			return
		end
		b:glow(at, math.min(size * c.k, 5), color, range + 6, 1.7, BALL, "glow_bloom")
	end

	-- (clear of what stands there already, of every way in or out, and of who holds the room)
	local function clear(x: number, z: number, hx: number, hz: number, gap: number): boolean
		give()
		local lane = if boss then 24 else LANE
		if math.abs(x) - hx < lane - 0.01 or math.abs(x) + hx > W / 2 - BAND - 1 or z - hz < (if room.index == 1 then 58 else 30) or z + hz > D - (if boss then 52 else 28) then
			return false
		end
		local high = room.plan and room.plan.ledge
		if high and x * high.side + hx > W / 2 - (high.inset or 0) - high.depth - (high.run or 0) - 10 and z + hz > high.z0 - 8 and z - hz < high.z1 + 8 then
			return false
		end
		-- (a hole in the floor, and room to walk along its edge)
		for _, q in room.pits or {} do
			if x + hx > q.x0 - 11 and x - hx < q.x1 + 11 and z + hz > q.z0 - 11 and z - hz < q.z1 + 11 then
				return false
			end
		end
		local at = room:at(x, 0, z)
		for spot, far in { [room.midSpot or false] = 34, [room.bossSpot or false] = 40 } :: any do
			if spot and math.abs(at.X - spot.X) < hx + far and math.abs(at.Z - spot.Z) < hz + far then
				return false
			end
		end
		for _, h in { room.landing or false, room.hole or false } do
			if h and math.abs(x - h.x) < hx + 24 and math.abs(z - h.z) < hz + 24 then
				return false
			end
		end
		for key, sx in { left = -1, right = 1 } do
			for _, g in (room.gaps and room.gaps[key]) or {} do
				if math.abs(z - g) < hz + 16 and sx * x + hx > W / 2 - 40 then
					return false
				end
			end
		end
		for key, zEnd in { near = 0, far = D } do
			for _, g in (room.gaps and room.gaps[key]) or {} do
				if math.abs(x - g) < hx + 14 and math.abs(z - zEnd) < hz + 40 then
					return false
				end
			end
		end
		-- (a corner that is cut off, rock that comes out of a wall)
		local o = room.outline
		if o then
			for key, k in { nl = { -1, 0 }, nr = { 1, 0 }, fl = { -1, 1 }, fr = { 1, 1 } } do
				local cut = o.cut[key] or 0
				if cut > 0 and (W / 2 - k[1] * x) + (if k[2] == 1 then D - z else z) < cut + (hx + hz) * 0.75 + 8 then
					return false
				end
			end
			for _, m in o.masses do
				if m.sx * x + hx > W / 2 - m.p - 9 and math.abs(z - m.z) < hz + m.w / 2 + 9 then
					return false
				end
			end
		end
		for _, box in room.blocks do
			local p, h = box.cf.Position, box.half
			local rx, ry, rz = box.cf.RightVector, box.cf.UpVector, box.cf.LookVector
			local ex = math.abs(rx.X) * h.X + math.abs(ry.X) * h.Y + math.abs(rz.X) * h.Z
			local ez = math.abs(rx.Z) * h.X + math.abs(ry.Z) * h.Y + math.abs(rz.Z) * h.Z
			if math.abs(p.X - at.X) < hx + ex + gap and math.abs(p.Z - at.Z) < hz + ez + gap then
				return false
			end
		end
		for _, q in own do
			if (V3(q.x, 0, q.z) - V3(x, 0, z)).Magnitude < (if q.middle then 27 else Stands.APART) then
				return false
			end
		end
		return true
	end

	local most = if boss then 2 elseif W * D > 50000 then 4 elseif W * D > 24000 then 3 else 2
	local first = math.floor(math.abs(room.zNear) / 7 + (room.index or 1)) % #list
	local side = if r(0, 1) < 0.5 then -1 else 1
	if Stands.MIDDLE[b.theme] and r(0, 1) < 0.45 then
		first = 0
	end
	local lane = if boss then 24 else LANE
	local along: { number } = if boss then { 0.44, 0.3, 0.54, 0.38, 0.5, 0.34, 0.26 } else { 0.36, 0.64, 0.5, 0.25, 0.75, 0.43, 0.57, 0.3, 0.7, 0.2, 0.8, 0.395, 0.605, 0.465, 0.535 }
	-- a place for one of them: where it stands, its turn and how big; as big as the hall asks first, smaller where that won't fit
	local function place(kind: any, middle: boolean?): (number?, number?, number?, number?)
		local k = math.min(size0, (room.H - 5) / kind[4], kind[6] or math.huge)
		if kind[1] * k > W * 0.1 + 3 and not boss then
			k = math.max(1, (W * 0.1 + 3) / kind[1])
		end
		for _, try in { { k, 14 }, { k, 10 }, { math.min(k, 1.25), 9 }, { math.min(k, 1), 8 }, if middle then { math.min(k, 0.84), 6 } else nil } do
			for _, turn in { 0.35, math.pi / 2, -0.35 } do
				local hx = (math.abs(math.cos(turn)) * kind[1] + math.abs(math.sin(turn)) * kind[2]) * try[1]
				local hz = (math.abs(math.sin(turn)) * kind[1] + math.abs(math.cos(turn)) * kind[2]) * try[1]
				-- (well out on the floor first; then nearer the wall; then along it)
				for _, f in if middle then { 0.5, 0.54, 0.46, 0.58, 0.42, 0.62, 0.38, 0.66, 0.34, 0.7, 0.3 } else along do
					for _, sx in { side, -side } do
						for _, reach in if middle then { 0, 0.2 } else { 0.2, 0.26, 0.32, 0.38 } do
							local x = sx * math.clamp(W * reach, lane + hx, math.max(lane + hx, W / 2 - BAND - 1 - hx))
							if clear(x, D * f, hx, hz, try[2]) then
								return x, D * f, turn, try[1]
							end
						end
					end
				end
			end
		end
		return nil
	end
	-- (each of the place's own once; a great hall gets one of them again)
	for n = 0, #list do
		if #own >= most then
			break
		end
		local middle = Stands.MIDDLE[b.theme] == true and #own == 0
		local which = (first + n) % #list + 1
		local kind = list[which]
		if b.count - start + kind[3] > Stands.PARTS then
			continue
		end
		local x, z, turn, k = place(kind, middle)
		if x and z and turn and k then
			table.insert(own, { x = x, z = z, middle = middle })
			-- (what it hangs over: nobody drops in under it, DungeonBuilder's spawnsFor)
			local co, si = math.abs(math.cos(turn)), math.abs(math.sin(turn))
			room.shades = room.shades or {}
			table.insert(room.shades, { stand = true, x = x, z = z, hx = (co * kind[1] + si * kind[2]) * k + 1.5, hz = (si * kind[1] + co * kind[2]) * k + 1.5 })
			local sx = if x < 0 then -1 else 1
			c.k = k
			c.base = room:cf(x, 0, z) * A(0, turn * sx + (if math.abs(turn) < 1 then 0 else r(-0.08, 0.08)), 0)
			kind[5](c, c.base)
			room.stands = room.stands or {} -- (which ones, for the tests and the pictures)
			table.insert(room.stands, { which = which, at = c.base.Position, k = k })
			side = -sx
		end
	end
	return b.count - start
end

return Stands
