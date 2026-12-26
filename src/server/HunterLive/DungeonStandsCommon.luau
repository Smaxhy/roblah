--[[
	WHAT STANDS OUT ON THE FLOORS OF THE COMMONEST GATES (BitLeveling, server; HunterLive/DungeonStands puts them up
	and has the rules). A cavern, a mine, a mushroom wood, a den, a tomb, a nest, a fort, a crypt, a war camp, a ruin,
	an ice hall and a shrine grove are most of what an E- to B-rank Hunter walks into: their halls were a bare floor
	with everything against the walls. Each piece: { half its length, half its depth, parts, how tall, draw(c, cf) }.
]]
local V3, rgb, M, A, F = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.Angles, CFrame.new
local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UP = A(0, 0, math.rad(90)) -- (a cylinder stood on its end)
local PI = math.pi

return function(KIND: { [string]: { any } })
	-- the cavern: goblins got here first, and something grew before them
	do
		local ROCK, BLUE, DEEP, PLANK, RAG, FIRE = rgb(72, 54, 48), rgb(70, 196, 255), rgb(26, 96, 168), rgb(132, 88, 48), rgb(168, 44, 32), rgb(255, 176, 80)
		KIND.cavern = {
			-- crystals as tall as a house, grown out of one rock
			{ 9, 9, 11, 25, function(c, cf)
				c.solid(V3(13, 5, 11), cf * F(0, 1.8, 0) * A(0, 0.3, 0.06), ROCK, M.Slate, "CrystalRock", nil, nil, true)
				for k, q in { { 0, 11, 0, 4.6, 24, 0.05, 0 }, { -4.4, 7.4, 1.4, 3.4, 15, 0.42, 0.2 }, { 4.6, 8, -0.8, 3.6, 17, -0.36, -0.1 }, { 1.4, 6, -4.4, 2.8, 12, -0.1, -0.5 }, { -2, 5.6, 4.4, 2.6, 11, 0.16, 0.46 } } do
					local at = cf * F(q[1], q[2], q[3]) * A(q[7], k * 0.7, q[6])
					c.deco(V3(q[4], q[5], q[4]), at, if k % 2 == 1 then BLUE else DEEP, if k % 2 == 1 then M.Neon else M.Glass, "Crystal", nil, k == 1, nil, if k % 2 == 1 then 0.12 else 0.1)
				end
				c.lamp(cf * F(0, 9, -5), 2, BLUE, 40)
				for k = 0, 2 do
					c.deco(V3(1.6, 3.4, 1.6), cf * F(-7 + k * 6.6, 1.2, -6 + (k % 2) * 1.4) * A(0.3, k, 0.35), BLUE, M.Neon, "Shard")
				end
			end },
			-- a lookout of stolen planks, a lantern on it and nobody up there
			{ 6, 6, 13, 22, function(c, cf)
				for k = 0, 3 do
					local sx, sz = if k % 2 == 0 then -1 else 1, if k < 2 then -1 else 1
					c.solid(V3(1.5, 16, 1.5), cf * F(sx * 4, 8, sz * 4) * A(sz * 0.07, 0, -sx * 0.07), PLANK, M.Wood, "Leg")
				end
				c.deco(V3(10.4, 1, 10.4), cf * F(0, 15, 0) * A(0.05, 0.1, 0.06), PLANK, M.WoodPlanks, "Platform", nil, true)
				c.deco(V3(10.6, 3, 0.8), cf * F(0, 17, -5) * A(0.05, 0.1, 0.06), ROCK, M.WoodPlanks, "Rail")
				c.deco(V3(0.9, 9, 0.9), cf * F(3.8, 19, 3.6), PLANK, M.Wood, "Pole")
				c.deco(V3(5, 4, 0.3), cf * F(1.2, 21, 3.6) * A(0, 0, 0.1), RAG, M.Fabric, "Rag", nil, true)
				c.deco(V3(10, 0.9, 0.9), cf * F(0, 7.4, -4.2) * A(0, 0, 0.62), PLANK, M.Wood, "Brace")
				c.deco(V3(10, 0.9, 0.9), cf * F(0, 7.4, 4.2) * A(0, 0, -0.62), PLANK, M.Wood, "Brace")
				c.deco(V3(1.8, 2.4, 1.8), cf * F(-3.6, 12.6, -4.6), FIRE, M.Neon, "Lantern")
				c.lamp(cf * F(-3.6, 11, -5), 1.2, FIRE, 32)
			end },
			-- two teeth of the cave that met, and the hole between them
			{ 11, 5, 7, 19, function(c, cf)
				cf *= F(-0.1, 0, 1.3) -- (its middle)
				c.solid(V3(5.4, 13, 6.4), cf * F(-6, 6, 0) * A(0, 0.2, -0.2), ROCK, M.Slate, "Tooth", nil, nil, true)
				c.solid(V3(5, 14, 6), cf * F(6, 6.4, 0) * A(0, -0.3, 0.22), ROCK, M.Slate, "Tooth", nil, nil, true)
				c.deco(V3(13, 4.6, 6), cf * F(0, 14, 0) * A(0.05, 0, 0.09), ROCK, M.Slate, "Lintel", nil, true)
				c.deco(V3(3, 5, 3.4), cf * F(1.6, 17, 0.4) * A(0.1, 0.5, 0.2), ROCK, M.Slate, "Lintel")
				c.deco(V3(1.2, 4.4, 1.2), cf * F(-1.4, 10, 0) * A(PI, 0, 0.1), DEEP, M.Glass, "Drip")
				c.deco(V3(3, 2.2, 3), cf * F(-2.4, 1, -5), BLUE, M.Neon, "Glowcap", BALL)
			end },
		}
	end

	-- the mine
	do
		local TIMBER, IRON, RUST, ORE, LAMP = rgb(118, 76, 40), rgb(58, 58, 64), rgb(150, 78, 40), rgb(60, 208, 224), rgb(255, 196, 110)
		KIND.mine = {
			-- an ore cart off its rails, what it carried all over the floor
			{ 10, 5, 14, 12, function(c, cf)
				cf *= F(-1.1, 0, 0) -- (its middle)
				local at = cf * F(-1, 0, 0) * A(0, 0.1, 0.32)
				c.solid(V3(10, 5.6, 6.6), at * F(0, 4.6, 0), RUST, M.CorrodedMetal, "OreCart", nil, true, true)
				c.deco(V3(11, 1.1, 7.6), at * F(0, 7.4, 0), IRON, M.Metal, "CartRim")
				for k = 0, 3 do
					c.deco(V3(1.2, 3.6, 3.6), at * F(if k % 2 == 0 then -3.4 else 3.4, 1.4, if k < 2 then -3.6 else 3.6) * A(0, PI / 2, 0), IRON, M.Metal, "Wheel", CYL)
				end
				for k = 0, 3 do
					c.deco(V3(2.6 - k * 0.3, 2.8, 2.4), at * F(-2.6 + k * 1.9, 8.4 - (k % 2) * 0.6, (k % 2) * 1.6 - 0.8) * A(k, k * 0.8, 0.5), ORE, M.Neon, "Ore")
				end
				c.solid(V3(5, 3.4, 5), cf * F(7.6, 1, 0) * A(0.2, 0.7, 0.1), rgb(70, 56, 50), M.Rock, "SpilledOre")
				c.deco(V3(2.2, 2.6, 2.2), cf * F(7, 3.2, -1) * A(0.4, 0.3, 0.6), ORE, M.Neon, "Ore")
				c.lamp(cf * F(4, 6, -4), 1, ORE, 34)
			end },
			-- the winding gear: a wheel on a frame, a bucket still on its rope
			{ 7, 6, 13, 25, function(c, cf)
				for s = -1, 1, 2 do
					c.solid(V3(1.8, 20, 1.8), cf * F(s * 5, 9.6, -2.6) * A(-0.14, 0, s * 0.1), TIMBER, M.Wood, "Headframe")
					c.solid(V3(1.8, 20, 1.8), cf * F(s * 5, 9.6, 2.6) * A(0.14, 0, s * 0.1), TIMBER, M.Wood, "Headframe")
				end
				c.deco(V3(12, 1.8, 1.8), cf * F(0, 18.6, 0), TIMBER, M.Wood, "Axle", nil, true)
				c.deco(V3(1.3, 12, 12), cf * F(0, 18.6, 0), IRON, M.Metal, "WindingWheel", CYL, true)
				c.deco(V3(1.5, 8.4, 8.4), cf * F(0, 18.6, 0), RUST, M.CorrodedMetal, "WindingWheel", CYL)
				c.deco(V3(12.6, 1.4, 1.4), cf * F(0, 6, -3.4), TIMBER, M.Wood, "Beam")
				c.deco(V3(12.6, 1.4, 1.4), cf * F(0, 6, 3.4), TIMBER, M.Wood, "Beam")
				c.deco(V3(0.4, 10, 0.4), cf * F(0, 11, -4.6), rgb(170, 140, 94), M.Fabric, "Rope")
				c.solid(V3(4.6, 4, 4), cf * F(0, 4.6, -4.4) * UP, RUST, M.CorrodedMetal, "Bucket", CYL)
				c.deco(V3(1.6, 2.2, 1.6), cf * F(4.8, 9, -4.4), LAMP, M.Neon, "MineLamp")
				c.lamp(cf * F(4.6, 8, -5), 1, LAMP, 34)
			end },
			-- crates and powder kegs, stacked by somebody who meant to come back
			{ 8, 6, 12, 13, function(c, cf)
				c.solid(V3(6, 6, 6), cf * F(-3.6, 3, 1) * A(0, 0.1, 0), TIMBER, M.WoodPlanks, "Crate", nil, true)
				c.solid(V3(5.4, 5.4, 5.4), cf * F(-3.4, 8.7, 1.2) * A(0, -0.3, 0), rgb(146, 98, 54), M.WoodPlanks, "Crate")
				c.solid(V3(6.4, 5, 5), cf * F(3.6, 3.2, 1.6) * UP, RUST, M.Wood, "Keg", CYL)
				c.solid(V3(6.4, 5, 5), cf * F(3, 3.2, -3.6) * UP, RUST, M.Wood, "Keg", CYL)
				for k = 0, 1 do
					c.deco(V3(1, 5.3, 5.3), cf * F(3.6 - k * 0.6, 4.6, 1.6 - k * 5.2) * UP, IRON, M.Metal, "Hoop", CYL)
				end
				c.deco(V3(6.3, 1, 6.3), cf * F(-3.6, 5, 1) * A(0, 0.1, 0), IRON, M.Metal, "Band")
				c.deco(V3(0.8, 9, 0.8), cf * F(0.2, 5, -2.6) * A(0.2, 0, 0.5), TIMBER, M.Wood, "Pick")
				c.deco(V3(5, 1, 0.9), cf * F(-1.8, 8.8, -3.4) * A(0.2, 0, 0.5), IRON, M.Metal, "Pick")
				c.deco(V3(1.6, 2.2, 1.6), cf * F(3.4, 7.8, 1.4), LAMP, M.Neon, "MineLamp")
				c.lamp(cf * F(3, 9, -1), 1, LAMP, 32)
			end },
		}
	end

	-- the mushroom wood
	do
		local STEM, CAP, SPOT, GILL, LOG, MOSS = rgb(206, 190, 168), rgb(150, 30, 74), rgb(236, 196, 206), rgb(120, 255, 214), rgb(92, 62, 50), rgb(58, 112, 66)
		KIND.mushroom = {
			-- one you could live under
			{ 10, 10, 13, 26, function(c, cf)
				c.solid(V3(15, 5.4, 5.4), cf * F(0, 7, 0) * A(0, 0, 0.05) * UP, STEM, M.SmoothPlastic, "GreatStem", CYL)
				c.deco(V3(5, 7.4, 7.4), cf * F(0, 2, 0) * UP, STEM, M.SmoothPlastic, "GreatStem", CYL)
				c.deco(V3(1.2, 17, 17), cf * F(0, 14.4, 0) * UP, GILL, M.Neon, "Gills", CYL)
				c.deco(V3(3, 20, 20), cf * F(0, 16.4, 0) * UP, CAP, M.SmoothPlastic, "GreatCap", CYL, true)
				c.deco(V3(3, 15.6, 15.6), cf * F(0, 19.2, 0) * UP, CAP, M.SmoothPlastic, "GreatCap", CYL)
				c.deco(V3(2.6, 9, 9), cf * F(0, 21.8, 0) * UP, CAP, M.SmoothPlastic, "GreatCap", CYL)
				for k = 0, 4 do
					local a = k * PI * 2 / 5
					c.deco(V3(3.6, 1.6, 3.6), cf * F(math.sin(a) * 7.2, 18.6 + (k % 2) * 1.4, math.cos(a) * 7.2) * A(math.cos(a) * 0.5, 0, -math.sin(a) * 0.5), SPOT, M.SmoothPlastic, "Spot", BALL)
				end
				c.lamp(cf * F(0, 12, 0), 1.4, GILL, 40)
			end },
			-- a log with shelves growing out of it
			{ 11, 5, 12, 12, function(c, cf)
				cf *= F(-0.7, 0, 1.2) -- (its middle)
				c.solid(V3(20, 6.4, 6.4), cf * F(0, 3, 0) * A(0, 0, 0.06), LOG, M.Wood, "Log", CYL, true, true)
				c.deco(V3(14, 1.4, 5), cf * F(-1, 6.2, 0) * A(0, 0, 0.06), MOSS, M.Grass, "Moss")
				for k = 0, 3 do
					c.deco(V3(1, 6.4 - k * 0.7, 6.4 - k * 0.7), cf * F(-6.4 + k * 4.2, 4 + (k % 2) * 1.6, -3.2) * UP, if k % 2 == 0 then rgb(214, 126, 44) else CAP, M.SmoothPlastic, "Shelf", CYL, k == 1)
				end
				c.solid(V3(8, 2.2, 2.2), cf * F(6.6, 7.6, 0.6) * A(0, 0, -0.2) * UP, STEM, M.SmoothPlastic, "Stem", CYL)
				c.deco(V3(2.2, 7, 7), cf * F(7.6, 11.4, 0.6) * A(0, 0, -0.2) * UP, CAP, M.SmoothPlastic, "Cap", CYL)
				c.deco(V3(0.8, 5.6, 5.6), cf * F(7.3, 10.2, 0.6) * A(0, 0, -0.2) * UP, GILL, M.Neon, "Gills", CYL)
				c.lamp(cf * F(6, 8, -3), 1, GILL, 32)
			end },
			-- three puffballs, lit from inside
			{ 8, 7, 8, 12, function(c, cf)
				c.solid(V3(10, 10, 10), cf * F(-2.6, 4.6, 1), rgb(150, 122, 190), M.SmoothPlastic, "Puffball", BALL, true)
				c.solid(V3(7, 7, 7), cf * F(4.6, 3, -1.6), rgb(176, 140, 206), M.SmoothPlastic, "Puffball", BALL)
				c.deco(V3(4.4, 4.4, 4.4), cf * F(-3.4, 1.6, -4.8), rgb(150, 122, 190), M.SmoothPlastic, "Puffball", BALL)
				for k = 0, 2 do
					c.deco(V3(2.4, 1.2, 2.4), cf * F(({ -2.6, 4.6, -3.4 })[k + 1], ({ 9.4, 6.4, 3.7 })[k + 1], ({ 1, -1.6, -4.8 })[k + 1]), GILL, M.Neon, "Pore", BALL)
				end
				c.lamp(cf * F(1, 9, -4), 1, GILL, 34)
			end },
		}
	end

	-- the den
	do
		local BONE, OLD, STRAW, EARTH, HIDE = rgb(222, 208, 178), rgb(178, 158, 124), rgb(186, 146, 74), rgb(92, 64, 46), rgb(120, 70, 42)
		KIND.den = {
			-- what it ate before you: ribs you can walk between
			{ 13, 8, 14, 18, function(c, cf)
				cf *= F(-2.7, 0, 0) -- (its middle)
				c.solid(V3(19, 2.2, 2.6), cf * F(-1, 1.2, 0) * A(0, 0, 0.03), OLD, M.SmoothPlastic, "Spine", nil, true, true)
				for k = 0, 3 do
					local x, h = -7 + k * 4.4, 14 - math.abs(k - 1.5) * 2
					for s = -1, 1, 2 do
						c.deco(V3(1.5, h, 1.5), cf * F(x, h * 0.46, s * 5.4) * A(-s * 0.2, 0, 0.08), BONE, M.SmoothPlastic, "Rib", nil, k == 1)
					end
				end
				c.solid(V3(6.4, 5.6, 6.6), cf * F(10, 3, 0) * A(0, 0, 0.16), BONE, M.SmoothPlastic, "Skull", nil, true)
				c.deco(V3(5, 2, 5), cf * F(13, 1.4, 0) * A(0, 0, -0.1), OLD, M.SmoothPlastic, "Jaw")
				for s = -1, 1, 2 do
					c.deco(V3(1.8, 1.8, 1.4), cf * F(12.2, 4.4, s * 2.6), rgb(30, 22, 22), M.SmoothPlastic, "Socket")
				end
			end },
			-- where it sleeps: a trunk it tore down, straw, and hides
			{ 11, 8, 11, 12, function(c, cf)
				c.solid(V3(18, 5.4, 5.4), cf * F(0, 3.4, 3) * A(0, 0.12, 0.12), HIDE, M.Wood, "TornTrunk", CYL, true, true)
				c.deco(V3(1.6, 13, 13), cf * F(-1, 0.7, -2) * UP, STRAW, M.Fabric, "Straw", CYL)
				c.deco(V3(1.8, 8.6, 8.6), cf * F(-1, 1.6, -2) * UP, rgb(204, 168, 92), M.Fabric, "Straw", CYL)
				for k = 0, 2 do
					c.deco(V3(0.6, 5.4, 0.5), cf * F(-2 + k * 1.5, 4.6, 0.2) * A(0.1, 0, 0.4), rgb(224, 190, 140), M.Wood, "Claws")
				end
				c.deco(V3(1.6, 9, 1.6), cf * F(8, 7.4, 4) * A(0.3, 0, -0.5), HIDE, M.Wood, "Branch", nil, true)
				c.deco(V3(1.3, 7, 1.3), cf * F(-7.4, 7, 2.6) * A(-0.3, 0, 0.5), HIDE, M.Wood, "Branch")
				c.deco(V3(3, 2, 2), cf * F(3.4, 1, -5), BONE, M.SmoothPlastic, "Skull")
			end },
			-- a boulder it sharpens itself on
			{ 9, 7, 8, 17, function(c, cf)
				cf *= F(-1.5, 0, 0) -- (its middle)
				c.solid(V3(11, 13, 9), cf * F(0, 5.6, 0) * A(0.08, 0.4, 0.12), EARTH, M.Rock, "ScratchRock", nil, true)
				c.solid(V3(7, 7, 7), cf * F(5.4, 2.4, 1.6) * A(0.3, 0.2, 0.3), rgb(110, 80, 58), M.Rock, "ScratchRock")
				c.deco(V3(5, 6, 5), cf * F(-1, 13, 0.6) * A(0.2, 0.9, 0.3), rgb(110, 80, 58), M.Rock, "ScratchRock")
				for k = 0, 3 do
					c.deco(V3(0.6, 7.6, 0.6), cf * F(-3 + k * 1.5, 6.6 + (k % 2) * 0.7, -5) * A(0.06, 0, 0.24), rgb(216, 172, 124), M.Rock, "Claws")
				end
			end },
		}
	end

	-- the tomb
	do
		local STONE, PALE, BLUE, GOLD = rgb(150, 112, 66), rgb(186, 150, 98), rgb(30, 92, 190), rgb(236, 176, 62)
		local GLOW = rgb(96, 190, 255)
		KIND.tomb = {
			-- a king's box with its lid pushed over from inside
			{ 9, 6, 11, 12, function(c, cf)
				cf *= F(0.5, 0, -0.8) -- (its middle)
				c.solid(V3(17, 2.4, 10), cf * F(0, 1.2, 0), STONE, M.Sandstone, "Dais", nil, nil, true)
				c.solid(V3(13, 5.6, 6), cf * F(0, 5, 0), PALE, M.Sandstone, "Sarcophagus", nil, true, true)
				c.deco(V3(12, 0.8, 4.6), cf * F(0, 7.9, 0), GLOW, M.Neon, "Within")
				c.deco(V3(13.6, 1.8, 6.6), cf * F(0.6, 8.6, 3.6) * A(0.7, 0.05, 0), GOLD, M.Metal, "Lid", nil, true)
				for k = 0, 2 do
					c.deco(V3(1.4, 6, 6.6), cf * F(-4.4 + k * 4.4, 5, 0), if k == 1 then GOLD else BLUE, M.SmoothPlastic, "Band")
				end
				c.deco(V3(3.4, 3.6, 3.6), cf * F(-7.4, 4.2, -3.4) * UP, BLUE, M.SmoothPlastic, "Jar", CYL)
				c.lamp(cf * F(0, 9.4, 0), 1.4, GLOW, 38)
			end },
			-- his face, off a statue forty feet tall
			{ 9, 7, 11, 17, function(c, cf)
				local at = cf * F(0, 6.4, 0) * A(0.12, 0.2, 0.34)
				c.solid(V3(9, 12, 8), at, PALE, M.Sandstone, "FallenHead", nil, true, true)
				c.solid(V3(13, 13, 4), at * F(0, -0.2, 2.8), BLUE, M.SmoothPlastic, "Headcloth", nil, true)
				for s = -1, 1, 2 do
					c.deco(V3(2.4, 1, 0.8), at * F(s * 2.2, 1.6, -4.1), GLOW, M.Neon, "Eye")
					c.deco(V3(1.6, 13, 4.4), at * F(s * 5, -0.4, 2.8), GOLD, M.Metal, "Stripe")
				end
				c.deco(V3(1.6, 3.4, 1.6), at * F(0, -0.6, -4.4), PALE, M.Sandstone, "Nose")
				c.deco(V3(4, 0.9, 0.8), at * F(0, -3.4, -4.1), STONE, M.Sandstone, "Mouth")
				c.deco(V3(9.6, 1.6, 8.6), at * F(0, 5, 0), GOLD, M.Metal, "Crown")
				c.deco(V3(16, 1.8, 11), cf * F(0, 0.4, 0) * A(0.03, 0, -0.03), rgb(196, 152, 88), M.Sand, "Drift")
			end },
			-- a needle with writing up it that still burns
			{ 5, 5, 9, 28, function(c, cf)
				c.solid(V3(9, 2.6, 9), cf * F(0, 1.3, 0), STONE, M.Sandstone, "Plinth")
				c.solid(V3(5, 20, 5), cf * F(0, 12, 0), PALE, M.Sandstone, "Obelisk", nil, true)
				c.deco(V3(3.6, 3.6, 3.6), cf * F(0, 22.4, 0) * A(0.6, PI / 4, 0.6), GOLD, M.Metal, "Tip")
				for k = 0, 3 do
					c.deco(V3(if k % 2 == 0 then 2.6 else 1.4, 1.5, 0.5), cf * F(0, 6 + k * 3.6, -2.6), GLOW, M.Neon, "Writing")
				end
				c.lamp(cf * F(0, 10, -4), 1, GLOW, 36)
			end },
		}
	end

	-- the nest
	do
		local WEB, SILK, EGG, SAC, CHITIN = rgb(214, 206, 222), rgb(170, 158, 184), rgb(150, 214, 92), rgb(190, 255, 120), rgb(48, 34, 58)
		KIND.nest = {
			-- a clutch, bigger than she is
			{ 8, 7, 12, 13, function(c, cf)
				for k, q in { { -3.4, 3.6, 1.6, 8 }, { 3.6, 3.2, 1.8, 7.4 }, { 0, 3, -3.2, 6.8 }, { 0.4, 8, 0.6, 6.4 } } do
					c.solid(V3(q[4], q[4], q[4]), cf * F(q[1], q[2], q[3]), if k % 2 == 0 then EGG else rgb(116, 176, 78), M.SmoothPlastic, "Egg", BALL, k == 4)
				end
				for k = 0, 2 do
					c.deco(V3(2.6, 2.6, 1.4), cf * F(-3.4 + k * 3.5, 4 + (k % 2) * 4, -3.6 - (if k == 1 then 0.8 else -0.6)), SAC, M.Neon, "Yolk", BALL)
				end
				for k = 0, 3 do
					c.deco(V3(14, 0.4, 2.2), cf * F(0, 2.4 + k * 1.6, -0.4) * A(0.3 - k * 0.2, k * PI / 4, 0.36 - k * 0.24), WEB, M.Fabric, "Web", nil, nil, nil, 0.35)
				end
				c.lamp(cf * F(0, 8, -5), 1, SAC, 36)
			end },
			-- a spire wound in silk, with something in it the shape of a man
			{ 8, 7, 12, 24, function(c, cf)
				c.solid(V3(8, 7, 8), cf * F(0, 3, 0) * A(0, 0.4, 0), CHITIN, M.Slate, "Spire")
				c.solid(V3(5.4, 15, 5.4), cf * F(0.4, 12, 0) * A(0.05, 0.8, 0.07), CHITIN, M.Slate, "Spire", nil, true)
				c.deco(V3(2.8, 6, 2.8), cf * F(1, 21, 0) * A(0.1, 0.2, 0.14), CHITIN, M.Slate, "Spire")
				for k = 0, 3 do
					c.deco(V3(1.3, 8.6 - k, 8.6 - k), cf * F(0.2 + k * 0.16, 5 + k * 4.2, 0) * A(0.24, k, 0.2) * UP, WEB, M.Fabric, "Silk", CYL, nil, nil, 0.2)
				end
				c.solid(V3(8.4, 3.6, 3.6), cf * F(-1, 7.4, -4.4) * A(0.12, 0, 0) * UP, SILK, M.Fabric, "Cocoon", CYL, true)
				c.deco(V3(3, 3, 3), cf * F(-1, 12, -3.9), SILK, M.Fabric, "Cocoon", BALL)
				for s = -1, 1, 2 do
					c.deco(V3(0.5, 13, 0.5), cf * F(s * 4.4, 6, -4) * A(-0.3, 0, s * 0.5), WEB, M.Fabric, "Strand")
				end
			end },
			-- one she shed: legs and all
			{ 8, 9, 11, 13, function(c, cf)
				c.solid(V3(8, 5.4, 7), cf * F(2, 5, 0) * A(0, 0, 0.1), CHITIN, M.SmoothPlastic, "Husk", nil, true)
				c.solid(V3(5, 4, 5), cf * F(-4, 4.4, 0) * A(0, 0, -0.1), CHITIN, M.SmoothPlastic, "Husk")
				for k = 0, 5 do
					local s = if k % 2 == 0 then -1 else 1
					c.deco(V3(1.1, 11, 1.1), cf * F(-3.6 + math.floor(k / 2) * 3.8, 6, s * 5.4) * A(-s * 0.62, 0, 0.1), rgb(84, 58, 98), M.SmoothPlastic, "HuskLeg", nil, k < 2)
				end
				for s = -1, 1, 2 do
					c.deco(V3(0.9, 1.3, 1.3), cf * F(-6.6, 5.2, s * 1.2), SAC, M.Neon, "HuskEye")
				end
			end },
		}
	end

	-- the fort
	do
		local LOG, DARK, IRON, RED, FIRE, HIDE = rgb(126, 82, 44), rgb(74, 48, 30), rgb(62, 58, 60), rgb(170, 36, 26), rgb(255, 150, 60), rgb(196, 164, 116)
		KIND.fort = {
			-- a watchtower: four poles, a roof, a banner you can see from the door
			{ 7, 7, 14, 27, function(c, cf)
				for k = 0, 3 do
					c.solid(V3(1.8, 19, 1.8), cf * F(if k % 2 == 0 then -4.6 else 4.6, 9.4, if k < 2 then -4.6 else 4.6), LOG, M.Wood, "TowerPost")
				end
				c.deco(V3(12, 1.2, 12), cf * F(0, 14, 0), DARK, M.WoodPlanks, "TowerFloor", nil, true)
				c.deco(V3(12, 3.4, 0.9), cf * F(0, 16.2, -5.8), LOG, M.WoodPlanks, "Parapet")
				c.deco(V3(0.9, 3.4, 12), cf * F(-5.8, 16.2, 0), LOG, M.WoodPlanks, "Parapet")
				for s = -1, 1, 2 do
					c.deco(V3(14, 1, 8.4), cf * F(0, 21, s * 3.4) * A(s * 0.5, 0, 0), RED, M.Fabric, "TowerRoof", nil, s == 1)
				end
				c.deco(V3(5, 10, 0.4), cf * F(0, 8, -5.6), RED, M.Fabric, "Banner")
				c.deco(V3(2.4, 2.4, 0.6), cf * F(0, 9, -5.7) * A(0, 0, PI / 4), HIDE, M.SmoothPlastic, "Sign")
				c.deco(V3(13, 1, 1), cf * F(0, 7, 4.8) * A(0, 0, 0.8), DARK, M.Wood, "Brace")
				c.deco(V3(2, 2.6, 2), cf * F(3.4, 12, -5.4), FIRE, M.Neon, "Fire")
				c.lamp(cf * F(3.4, 11, -5), 1.2, FIRE, 36)
			end },
			-- a bolt-thrower, loaded, pointed at the way you came in
			{ 10, 9, 12, 13, function(c, cf)
				cf *= F(-2.1, 0, 0) -- (its middle)
				c.solid(V3(15, 2.6, 4.4), cf * F(0, 4, 0) * A(0, 0, 0.14), LOG, M.Wood, "Thrower", nil, true, true)
				c.solid(V3(3, 4, 7), cf * F(-3, 2, 0), DARK, M.Wood, "ThrowerFoot")
				for s = -1, 1, 2 do
					c.deco(V3(1.6, 1.6, 9.4), cf * F(5.6, 5.6, s * 4.6) * A(0, s * 0.36, 0), DARK, M.Wood, "ThrowerArm", nil, true)
					c.deco(V3(0.4, 0.4, 11), cf * F(1.2, 5.8, s * 4) * A(0, -s * 0.9, 0), HIDE, M.Fabric, "Cord")
					c.deco(V3(1.4, 7, 7), cf * F(-3, 3.4, s * 4.2) * A(0, PI / 2, 0), DARK, M.Wood, "Wheel", CYL)
				end
				c.deco(V3(16, 0.9, 0.9), cf * F(2, 6, 0) * A(0, 0, 0.14), IRON, M.Metal, "Bolt")
				c.deco(V3(3, 2, 2), cf * F(10, 7.2, 0) * A(0, 0, 0.14 - PI / 4), IRON, M.Metal, "BoltHead")
				c.deco(V3(2, 5, 5), cf * F(-6.4, 4, 0), RED, M.Metal, "ShieldBoss", CYL)
				c.deco(V3(0.8, 9, 0.8), cf * F(-6.8, 8, 2) * A(0.1, 0, 0.1), DARK, M.Wood, "Pennant")
			end },
			-- the war drum
			{ 8, 5, 10, 17, function(c, cf)
				c.solid(V3(7, 11, 11), cf * F(0, 7.6, 0) * A(0, PI / 2, 0), RED, M.Wood, "WarDrum", CYL, true)
				for s = -1, 1, 2 do
					c.deco(V3(0.8, 11.4, 11.4), cf * F(0, 7.6, s * 3.6) * A(0, PI / 2, 0), HIDE, M.Fabric, "DrumSkin", CYL)
					c.solid(V3(1.8, 15, 1.8), cf * F(s * 6.4, 7.4, 0) * A(0, 0, s * 0.12), LOG, M.Wood, "DrumFrame")
				end
				c.deco(V3(15, 1.6, 1.6), cf * F(0, 14.4, 0), LOG, M.Wood, "DrumFrame", nil, true)
				c.deco(V3(12, 2, 6), cf * F(0, 1, 0), DARK, M.Wood, "DrumFoot")
				for s = -1, 1, 2 do
					c.deco(V3(2.4, 2.4, 2.4), cf * F(s * 5.6, 16, 0), rgb(214, 200, 170), M.SmoothPlastic, "Skull")
				end
				c.deco(V3(4, 4, 0.4), cf * F(0, 7.6, -4.2) * A(0, 0, PI / 4), RED, M.SmoothPlastic, "Sign")
			end },
		}
	end

	-- the crypt
	do
		local STONE, PALE, WOOD, IRON, SOUL = rgb(84, 86, 104), rgb(150, 152, 166), rgb(84, 54, 44), rgb(38, 38, 46), rgb(90, 255, 206)
		KIND.crypt = {
			-- an angel over a grave, one wing gone
			{ 10, 6, 13, 24, function(c, cf)
				cf *= F(-1.1, 0, 2.2) -- (its middle)
				c.solid(V3(10, 4, 8), cf * F(0, 2, 0), STONE, M.Cobblestone, "Plinth", nil, nil, true)
				c.solid(V3(5, 9, 4), cf * F(0, 8.4, 0), PALE, M.Marble, "Angel", nil, true)
				c.deco(V3(3, 3.4, 3), cf * F(0, 14.6, -0.6) * A(0.3, 0, 0), PALE, M.Marble, "AngelHead")
				c.deco(V3(3.4, 13, 1.4), cf * F(4.6, 13.4, 1.6) * A(-0.1, 0.2, -0.5), PALE, M.Marble, "Wing", nil, true)
				c.deco(V3(2.8, 9, 1.2), cf * F(6.6, 11, 1.8) * A(-0.1, 0.2, -0.8), PALE, M.Marble, "Wing")
				c.deco(V3(2.8, 4, 1.4), cf * F(-3.2, 12, 1.6) * A(-0.1, -0.2, 0.6), PALE, M.Marble, "WingStub")
				c.deco(V3(3, 8, 1.2), cf * F(-6.4, 1, -4.4) * A(1.3, 0.6, 0.2), PALE, M.Marble, "FallenWing")
				c.deco(V3(1.4, 1.4, 5), cf * F(0, 10, -3.4), PALE, M.Marble, "Hands")
				c.deco(V3(2.4, 2.8, 2.4), cf * F(0, 11.4, -5.4), SOUL, M.Neon, "GraveLight")
				c.lamp(cf * F(0, 11, -6), 1.2, SOUL, 38)
			end },
			-- coffins, more than there were graves for
			{ 8, 7, 11, 14, function(c, cf)
				cf *= F(-1.4, 0, 0.3) -- (its middle)
				c.solid(V3(13, 4, 5), cf * F(0, 2, -1.6) * A(0, 0.06, 0), WOOD, M.WoodPlanks, "Coffin", nil, nil, true)
				c.solid(V3(12.6, 4, 5), cf * F(0.4, 2, 3.6) * A(0, -0.1, 0), WOOD, M.WoodPlanks, "Coffin", nil, nil, true)
				c.solid(V3(12.6, 4, 5), cf * F(-0.4, 6.1, 1) * A(0, 0.16, 0), rgb(104, 66, 50), M.WoodPlanks, "Coffin", nil, true, true)
				c.deco(V3(4.8, 11, 1.2), cf * F(6.6, 5, -4.6) * A(0.3, 0.2, 0.12), rgb(104, 66, 50), M.WoodPlanks, "CoffinLid", nil, true)
				c.deco(V3(1, 5.6, 0.5), cf * F(6.7, 6.4, -5.4) * A(0.3, 0.2, 0.12), PALE, M.Metal, "Cross")
				c.deco(V3(3, 1, 0.5), cf * F(6.6, 7.4, -5.1) * A(0.3, 0.2, 0.12), PALE, M.Metal, "Cross")
				for k = 0, 2 do
					c.deco(V3(1.2, 2.4 + (k % 2), 1.2), cf * F(-3.4 + k * 2.6, 9.4, 1.4), rgb(226, 214, 184), M.SmoothPlastic, "Candle")
				end
				c.deco(V3(4.6, 0.7, 0.9), cf * F(-0.8, 11.2, 1.4), SOUL, M.Neon, "Flames")
				c.lamp(cf * F(-1, 12, 0), 1, SOUL, 34)
			end },
			-- an iron tree of candles
			{ 5, 5, 12, 22, function(c, cf)
				c.solid(V3(1.4, 8, 8), cf * F(0, 0.7, 0) * UP, IRON, M.Metal, "CandleFoot", CYL)
				c.solid(V3(17, 2, 2), cf * F(0, 9, 0) * UP, IRON, M.Metal, "CandleTree", CYL, true)
				for k = 0, 2 do
					c.deco(V3(10 - k * 2.2, 0.9, 0.9), cf * F(0, 8 + k * 4, 0) * A(0, k * 0.9, 0), IRON, M.Metal, "Branch", nil, k == 0)
					for s = -1, 1, 2 do
						c.deco(V3(1.2, 2.6, 1.2), cf * F(0, 8 + k * 4, 0) * A(0, k * 0.9, 0) * F(s * (4.6 - k * 1.1), 1.8, 0), SOUL, M.Neon, "CandleFlame")
					end
				end
				c.lamp(cf * F(0, 18.6, 0), 1.8, SOUL, 42)
			end },
		}
	end

	-- the war camp
	do
		local HIDE, RED, WOOD, BONE, FIRE, IRON = rgb(176, 124, 74), rgb(160, 30, 22), rgb(104, 68, 40), rgb(222, 208, 178), rgb(255, 146, 52), rgb(62, 58, 58)
		KIND.warcamp = {
			-- the chief's tent
			{ 10, 8, 12, 20, function(c, cf)
				cf *= F(-1.0, 0, 0) -- (its middle)
				for s = -1, 1, 2 do
					c.solid(V3(15, 1.6, 14), cf * F(0, 6.6, s * 4) * A(s * 1.02, 0, 0), if s < 0 then RED else HIDE, M.Fabric, "ChiefTent", nil, true, true)
				end
				for s = -1, 1, 2 do
					c.deco(V3(1.2, 17, 1.2), cf * F(s * 7.6, 8, -1.8) * A(-0.42, 0, 0), WOOD, M.Wood, "TentPole")
					c.deco(V3(1.2, 17, 1.2), cf * F(s * 7.6, 8, 1.8) * A(0.42, 0, 0), WOOD, M.Wood, "TentPole")
				end
				c.deco(V3(18, 1.3, 1.3), cf * F(0, 13.2, 0), WOOD, M.Wood, "Ridge", nil, true)
				c.deco(V3(4, 3.6, 3.6), cf * F(8.6, 14, 0), BONE, M.SmoothPlastic, "Skull")
				for s = -1, 1, 2 do
					c.deco(V3(1.2, 6, 1.2), cf * F(9, 16.6, s * 3) * A(-s * 0.6, 0, 0), BONE, M.SmoothPlastic, "Horn")
				end
				c.deco(V3(15.4, 2, 0.6), cf * F(0, 4.4, -7.2) * A(-0.55, 0, 0), BONE, M.Fabric, "Stripe")
			end },
			-- a fire big enough to cook you on
			{ 8, 7, 14, 17, function(c, cf)
				c.solid(V3(1.8, 12, 12), cf * F(0, 0.9, 0) * UP, IRON, M.Rock, "FireRing", CYL)
				for k = 0, 3 do
					c.deco(V3(1.8, 11, 1.8), cf * A(0, k * PI / 2 + 0.4, 0) * F(0, 5, 2) * A(-0.36, 0, 0), rgb(60, 38, 28), M.Wood, "FireLog", nil, k == 0)
				end
				c.deco(V3(5.4, 7, 5.4), cf * F(0, 5, 0) * A(0, 0.6, 0), FIRE, M.Neon, "Bonfire")
				c.deco(V3(3.4, 6, 3.4), cf * F(0.4, 9.4, 0) * A(0.1, 0.2, 0.1), rgb(255, 206, 96), M.Neon, "Bonfire")
				for s = -1, 1, 2 do
					c.solid(V3(1.6, 14, 1.6), cf * F(s * 7.4, 6.8, 0), WOOD, M.Wood, "SpitPost")
				end
				c.deco(V3(17, 1, 1), cf * F(0, 13.4, 0), IRON, M.Metal, "Spit", nil, true)
				c.deco(V3(5.6, 3.6, 3.6), cf * F(0, 13.4, 0), rgb(140, 70, 40), M.SmoothPlastic, "Roast", CYL)
				c.lamp(cf * F(0, 11, 0), 1.6, FIRE, 46)
			end },
			-- a cage on wheels, the door off it
			{ 10, 6, 14, 15, function(c, cf)
				cf *= F(-2.4, 0, 0) -- (its middle)
				c.solid(V3(13, 2, 8), cf * F(0, 3.4, 0) * A(0, 0, 0.05), WOOD, M.WoodPlanks, "CageCart", nil, nil, true)
				c.deco(V3(13, 1.4, 8), cf * F(0, 13, 0) * A(0, 0, 0.05), WOOD, M.WoodPlanks, "CageRoof", nil, true)
				for k = 0, 5 do
					local s = if k % 2 == 0 then -1 else 1
					c.solid(V3(0.9, 9, 0.9), cf * F(-5.6 + math.floor(k / 2) * 5.6, 8.4, s * 3.4), IRON, M.Metal, "CageBar")
				end
				for k = 0, 3 do
					c.deco(V3(1.2, 6, 6), cf * F(if k % 2 == 0 then -4.4 else 4.4, 2.8, if k < 2 then -4.8 else 4.8) * A(0, PI / 2, 0), RED, M.Wood, "Wheel", CYL)
				end
				c.deco(V3(0.8, 9, 6.6), cf * F(8.4, 4, -1.4) * A(0.1, 0.5, -0.5), IRON, M.Metal, "CageDoor")
				c.deco(V3(2.6, 2, 2.2), cf * F(-2, 5.4, 0), BONE, M.SmoothPlastic, "Skull")
			end },
		}
	end

	-- the ruin
	do
		local STONE, PALE, SEA, VINE, GOLD = rgb(116, 108, 84), rgb(158, 148, 116), rgb(54, 226, 204), rgb(48, 118, 62), rgb(206, 158, 70)
		KIND.ruin = {
			-- half an arch, and the half that came down
			{ 10, 5, 12, 25, function(c, cf)
				cf *= F(0.0, 0, 1.6) -- (its middle)
				c.solid(V3(5, 20, 5), cf * F(-7, 9.8, 0), PALE, M.Limestone, "ArchPier", nil, true, true)
				c.deco(V3(6.6, 2.2, 6.6), cf * F(-7, 20.4, 0), STONE, M.Limestone, "Capital")
				c.deco(V3(9, 3.6, 4.4), cf * F(-3, 22, 0) * A(0, 0, 0.3), PALE, M.Limestone, "Arch", nil, true)
				c.solid(V3(5, 7, 5), cf * F(7, 3.4, 0) * A(0, 0.2, 0.06), PALE, M.Limestone, "ArchPier", nil, nil, true)
				c.solid(V3(6, 4, 4.4), cf * F(2, 1.8, -3) * A(0.1, 0.5, 0.2), STONE, M.Limestone, "Fallen")
				c.deco(V3(5.4, 3.6, 4), cf * F(6.6, 8, 0.2) * A(0.1, 0.4, 0.35), STONE, M.Limestone, "Fallen")
				for k = 0, 2 do
					c.deco(V3(1.2, 12 - k * 3, 0.7), cf * F(-8.4 + k * 1.7, 13.6 + k, -2.8), VINE, M.Grass, "Vine")
				end
				c.deco(V3(5.4, 1.2, 0.5), cf * F(-7, 12, -2.7), SEA, M.Neon, "Glyph")
				c.deco(V3(1.2, 3.4, 0.5), cf * F(-7, 9, -2.7), SEA, M.Neon, "Glyph")
				c.lamp(cf * F(-6, 11, -5), 1, SEA, 34)
			end },
			-- the serpent they prayed to, still pouring
			{ 8, 8, 14, 20, function(c, cf)
				c.solid(V3(3, 15, 15), cf * F(0, 1.4, 0) * UP, STONE, M.Limestone, "Basin", CYL, nil, true)
				c.deco(V3(0.8, 13, 13), cf * F(0, 3, 0) * UP, SEA, M.Glass, "Water", CYL, nil, nil, 0.25)
				c.solid(V3(4.4, 5, 5), cf * F(0, 4.4, 0) * UP, PALE, M.Limestone, "SerpentCoil", CYL)
				for k, q in { { 0, 8, 1, 0, 5 }, { 0, 12, 0.4, -0.3, 4.6 }, { 0, 15.6, -1.4, -0.7, 4.2 } } do
					c.deco(V3(3.6 - k * 0.2, q[5] + 0.6, 3.6 - k * 0.2), cf * F(q[1], q[2], q[3]) * A(q[4], 0, 0), rgb(40, 124, 118), M.Marble, "Serpent", nil, k == 2)
				end
				c.deco(V3(5, 3, 6), cf * F(0, 17.6, -4) * A(0.2, 0, 0), rgb(40, 124, 118), M.Marble, "SerpentHead", nil, true)
				for s = -1, 1, 2 do
					c.deco(V3(0.8, 0.9, 1.2), cf * F(s * 2.4, 18.6, -5.4), GOLD, M.Neon, "SerpentEye")
					c.deco(V3(3, 6, 1), cf * F(s * 3, 14.6, -0.6) * A(0, 0, s * 0.4), GOLD, M.Metal, "Hood")
				end
				c.deco(V3(1.5, 13, 0.9), cf * F(0, 10, -6.6), SEA, M.Glass, "Pour", nil, nil, nil, 0.35)
				c.lamp(cf * F(0, 6, -6), 1, SEA, 38)
			end },
			-- a column down across two others
			{ 11, 5, 9, 14, function(c, cf)
				cf *= F(0.2, 0, 1.6) -- (its middle)
				c.solid(V3(7, 5.6, 5.6), cf * F(-7, 3.4, 0) * UP, PALE, M.Limestone, "ColumnStump", CYL)
				c.solid(V3(5, 5.6, 5.6), cf * F(8, 2.4, 0) * UP, PALE, M.Limestone, "ColumnStump", CYL)
				c.solid(V3(20, 5, 5), cf * F(0.4, 8.4, 0) * A(0, 0.06, -0.13), STONE, M.Limestone, "FallenColumn", CYL, true, true)
				c.deco(V3(2.2, 6.6, 6.6), cf * F(-9.4, 9.8, 0.5) * A(0, 0.06, -0.13), PALE, M.Limestone, "Capital", CYL)
				for k = 0, 2 do
					c.deco(V3(1.1, 5 + k, 5.4), cf * F(-4 + k * 4.6, 8.4 - k * 0.5, 0) * A(0, 0, 0.1), VINE, M.Grass, "Vine")
				end
				c.deco(V3(4, 2.6, 3), cf * F(2, 1, -4.4) * A(0.2, 0.6, 0.1), STONE, M.Limestone, "Fallen")
			end },
		}
	end

	-- the ice hall
	do
		local ICE, DEEP, WHITE, IRON, CLOTH = rgb(120, 210, 255), rgb(30, 92, 176), rgb(226, 240, 252), rgb(74, 80, 96), rgb(150, 40, 48)
		KIND.ice = {
			-- a wave that froze as it broke
			{ 10, 7, 11, 22, function(c, cf)
				c.solid(V3(17, 6, 9), cf * F(0, 2.6, 1) * A(0.1, 0, 0.03), DEEP, M.Glacier, "FrozenWave", nil, nil, true)
				for k, q in { { -6, 9, 1.6, 4.6, 12, 0.1 }, { -1, 12, 1, 5.4, 17, 0.16 }, { 4.6, 10, 1.4, 4.8, 13, 0.2 } } do
					c.deco(V3(q[4], q[5], 4), cf * F(q[1], q[2], q[3]) * A(-q[6] - 0.1, 0, -0.06 * k), if k == 2 then ICE else DEEP, if k == 2 then M.Ice else M.Glacier, "FrozenWave", nil, k == 2)
					c.deco(V3(q[4] - 0.6, 5, 3), cf * F(q[1], q[2] + q[5] * 0.5, q[3] - 3.4) * A(-0.95, 0, -0.06 * k), ICE, M.Ice, "Crest")
				end
				c.deco(V3(13, 1.6, 2), cf * F(0, 6, -3.6) * A(0.2, 0, 0.05), WHITE, M.Snow, "Foam")
				c.deco(V3(9, 1, 0.8), cf * F(-0.6, 9, -1.6) * A(0, 0, 0.12), ICE, M.Neon, "Vein", nil, nil, nil, 0.2)
				c.lamp(cf * F(0, 9, -4), 1, ICE, 38)
			end },
			-- somebody in a block of it, still mid-swing
			{ 8, 7, 11, 18, function(c, cf)
				c.solid(V3(9, 15, 8), cf * F(0, 7.4, 0) * A(0, 0.12, 0.03), ICE, M.Glass, "IceBlock", nil, true, nil, 0.55)
				c.deco(V3(3.4, 5, 2.4), cf * F(0, 7.6, 0), IRON, M.Metal, "Frozen")
				c.deco(V3(2, 2.2, 2), cf * F(0, 11.4, 0), IRON, M.Metal, "FrozenHelm")
				for s = -1, 1, 2 do
					c.deco(V3(1.4, 5, 1.4), cf * F(s * 1, 2.8, s * 0.5) * A(s * 0.2, 0, 0), IRON, M.Metal, "Frozen")
				end
				c.deco(V3(1.2, 5, 1.2), cf * F(2.2, 10.6, -0.4) * A(0, 0, -0.7), IRON, M.Metal, "Frozen")
				c.deco(V3(0.8, 8, 1.4), cf * F(1.4, 14, -0.6) * A(0, 0, 0.9), WHITE, M.Metal, "FrozenSword")
				c.deco(V3(3.6, 6, 0.5), cf * F(0, 6.4, 1.6), CLOTH, M.Fabric, "FrozenCape")
				c.deco(V3(12, 2.4, 11), cf * F(0, 0.8, 0) * A(0.03, 0.4, 0.02), WHITE, M.Snow, "Drift")
				c.lamp(cf * F(0, 8, -5.6), 1, ICE, 34)
			end },
			-- spears of ice, up through the floor
			{ 8, 9, 9, 23, function(c, cf)
				for k, q in { { 0, 10, 0, 5, 22, 0.04, 0 }, { -5, 6, 1.6, 4, 14, 0.34, 0.1 }, { 5, 7, -0.6, 4, 16, -0.3, 0 }, { 1.4, 5, -4.6, 3.2, 11, -0.08, -0.4 }, { -2.4, 4.4, 5, 3, 10, 0.1, 0.4 } } do
					c.solid(V3(q[4], q[5], q[4]), cf * F(q[1], q[2], q[3]) * A(q[7], k * 0.6, q[6]), if k % 2 == 1 then DEEP else ICE, if k % 2 == 1 then M.Glacier else M.Ice, "IceSpear", nil, k == 1)
				end
				c.deco(V3(13, 2, 11), cf * F(0, 0.6, 0) * A(0, 0.3, 0), WHITE, M.Snow, "Drift")
				c.deco(V3(1.2, 9, 0.8), cf * F(0, 11, -2.8) * A(0, 0, 0.04), ICE, M.Neon, "Vein", nil, nil, nil, 0.2)
				c.lamp(cf * F(0, 10, -5), 1, ICE, 38)
			end },
		}
	end

	-- the grove
	do
		local RED, BARK, LEAF, PINK, LAMP, STONE = rgb(190, 40, 30), rgb(76, 52, 42), rgb(44, 104, 56), rgb(236, 120, 158), rgb(255, 196, 104), rgb(112, 114, 112)
		KIND.grove = {
			-- the old tree the shrine was built round: it has a rope on, so nobody cuts it
			{ 12, 10, 12, 27, function(c, cf)
				c.solid(V3(17, 7, 7), cf * F(0, 8, 0) * A(0, 0, 0.05) * UP, BARK, M.Wood, "ShrineTree", CYL, true)
				for k = 0, 2 do
					c.deco(V3(3, 3, 8), cf * A(0, k * PI * 2 / 3 + 0.5, 0) * F(0, 1, -5) * A(-0.2, 0, 0), BARK, M.Wood, "Root")
				end
				c.deco(V3(1.6, 8.4, 8.4), cf * F(0, 8.6, 0) * UP, rgb(222, 198, 142), M.Fabric, "ShrineRope", CYL)
				for k, q in { { 0, 20, 0, 15 }, { -6, 17.6, 2, 10 }, { 6, 18.4, -2, 11 } } do
					c.deco(V3(q[4], q[4] * 0.62, q[4]), cf * F(q[1], q[2], q[3]) * A(0, k, 0), if k == 1 then PINK else rgb(210, 84, 130), M.LeafyGrass, "Blossom", nil, k == 1)
				end
				for k = 0, 2 do
					c.deco(V3(1.5, 3.4, 0.3), cf * F(-2.6 + k * 2.6, 6.4, -4.4), rgb(240, 236, 226), M.Fabric, "PaperCharm")
				end
				c.lamp(cf * F(0, 12, -5.4), 1, LAMP, 36)
			end },
			-- a red gate with nothing behind it
			{ 10, 4, 9, 22, function(c, cf)
				for s = -1, 1, 2 do
					c.solid(V3(18, 2.6, 2.6), cf * F(s * 6, 8.8, 0) * A(0, 0, -s * 0.04) * UP, RED, M.Wood, "ShrineGate", CYL)
					c.deco(V3(3, 3.6, 3.6), cf * F(s * 6.2, 1.4, 0) * UP, STONE, M.Slate, "GateFoot", CYL)
				end
				c.deco(V3(20, 2.2, 3), cf * F(0, 18.6, 0), RED, M.Wood, "ShrineGate", nil, true)
				c.deco(V3(21, 1.2, 3.8), cf * F(0, 20.2, 0), rgb(40, 34, 36), M.Wood, "GateRoof")
				c.deco(V3(15, 1.6, 1.8), cf * F(0, 14.6, 0), RED, M.Wood, "ShrineGate")
				c.deco(V3(2.4, 3, 1), cf * F(0, 16.6, -0.8), rgb(214, 168, 70), M.Metal, "GateSign")
				c.lamp(cf * F(0, 12, -2), 1.4, LAMP, 32)
			end },
			-- stone lanterns round a bell
			{ 9, 6, 12, 16, function(c, cf)
				for s = -1, 1, 2 do
					c.solid(V3(3, 6, 3), cf * F(s * 5, 3, -2), STONE, M.Slate, "StoneLantern")
					c.deco(V3(4, 2.6, 4), cf * F(s * 5, 7.2, -2), LAMP, M.Neon, "LanternFire")
					c.deco(V3(6, 1.4, 6), cf * F(s * 5, 9.2, -2) * A(0, PI / 4, 0), STONE, M.Slate, "LanternRoof")
					c.solid(V3(1.4, 13, 1.4), cf * F(s * 3.4, 6.4, 3), RED, M.Wood, "BellFrame")
				end
				c.deco(V3(10, 1.6, 2), cf * F(0, 13.6, 3), RED, M.Wood, "BellFrame", nil, true)
				c.solid(V3(6, 4.6, 4.6), cf * F(0, 8.4, 3) * UP, rgb(60, 116, 98), M.Metal, "Bell", CYL)
				c.deco(V3(1, 5.4, 5.4), cf * F(0, 5.8, 3) * UP, rgb(60, 116, 98), M.Metal, "Bell", CYL)
				c.lamp(cf * F(0, 9, -3), 1, LAMP, 34)
			end },
		}
	end
end
