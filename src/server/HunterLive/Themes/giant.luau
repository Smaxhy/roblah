--[[
	THE GIANT'S HALL (A-S): a hall built for giants. Everything is huge: timber posts like towers,
	a bench you could live under, a table leg as thick as a house, a bowl you could swim in, a
	hearth like a cave mouth with a fire the size of a bonfire, a door you can't see the top of.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local WOOD, STONE, FIRE = rgb(110, 78, 52), rgb(120, 112, 104), rgb(255, 150, 60)
	return {
		names = { halls = { "The Boot Room", "The Under-Table", "The Long Bench", "The Larder" }, boss = "The Thane's Hearth", ["break"] = "The Kicked-In Door" },
		floor = { rgb(120, 92, 66), M.WoodPlanks },
		wall = { rgb(126, 116, 106), M.Cobblestone },
		roof = { rgb(60, 46, 36), M.Wood },
		trim = { rgb(90, 64, 42), M.Wood },
		light = rgb(255, 180, 110),
		bright = 3,
		door = "bars",
		doorColor = rgb(80, 58, 38),
		doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "rocks", name = "Tremors", shape = "drop", status = "stun", color = rgb(180, 150, 120) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a table leg, a giant's: as thick as a house
				local p = b:solid(V3(10, room.H, 10), CFrame.new(at + V3(0, room.H / 2, 0)), WOOD, M.Wood, { name = "TableLeg", role = "timber_post" })
				b:deco(V3(11, 3, 11), CFrame.new(at + V3(0, 6, 0)), dark(WOOD, 0.2), M.Wood, { name = "TableLeg", cover = true })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a dropped crust of bread the size of a car
				return b:solid(V3(9, 4.4, 6), cf * CFrame.new(0, 2.2, 0), rgb(196, 150, 90), M.SmoothPlastic, { name = "Crust", role = "rubble_chunk" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- giant timber posts down the walls, so far apart, with huge things between them
			b:sides(room, 26, function(base, i)
				b:solid(V3(8, room.H, 7), base * CFrame.new(0, room.H / 2, -3.5), WOOD:Lerp(K.BLACK, r(0, 0.2)), M.Wood, { name = "Post", role = "timber_post" })
				local kind = (i + room.index) % 3
				if kind == 0 then
					-- the leg and seat of a bench: the seat high over your head
					b:solid(V3(4, 16, 4), base * CFrame.new(12, 8, -4), dark(WOOD, 0.1), M.Wood, { name = "BenchLeg", role = "timber_post" })
					b:deco(V3(30, 3, 9), base * CFrame.new(12, 17.5, -4.6), WOOD, M.WoodPlanks, { name = "BenchSeat", role = "plank_deck" })
				elseif kind == 1 then
					-- a bowl you could swim in, a spoon leaning on it
					b:post((base * CFrame.new(12, 0, -5)).Position, 6, 10, rgb(150, 120, 90), M.Wood, { name = "Bowl", role = "crucible" })
					b:deco(V3(1.6, 22, 3), base * CFrame.new(16, 11, -3) * CFrame.Angles(0, 0, -0.3), rgb(170, 170, 176), M.Metal, { name = "Spoon" })
				else
					-- a boot, toppled
					b:solid(V3(14, 8, 7), base * CFrame.new(12, 4, -4), rgb(90, 62, 44), M.Fabric, { name = "Boot", role = "hide_seat" })
				end
			end)
			b:ends(room, 26, function(base)
				b:mass(base, r(10, 13), r(10, 18), r(4, 6), STONE, M.Cobblestone)
			end)
			-- the floorboards (each as wide as a road), a crumb the size of a stone, a coin
			for k = 1, math.floor(room.W / 26) do
				b:flat(room, -room.W / 2 + k * 26, room.D / 2, 0.6, room.D - 2, dark(room.S.floor[1], 0.3), M.Wood)
			end
			local coin = room:at(room.W * 0.2, 0, room.D * 0.4)
			for k, across in { 16, 13.6, 7 } do
				b:deco(V3(0.1, across, across), CFrame.new(coin + V3(0, 0.05 + k * 0.016, 0)) * CFrame.Angles(0, 0, math.rad(90)), if k == 2 then rgb(150, 120, 62) else rgb(188, 152, 74), M.Foil, { shape = K.CYL, name = "FloorMark" })
			end
			-- the underside of a giant table overhead in some rooms
			if room.index % 2 == 1 then
				b:deco(V3(room.W * 0.7, 4, room.D * 0.5), room:cf(0, room.H - 4, room.D / 2), dark(WOOD, 0.15), M.WoodPlanks, { name = "TableTop", role = "plank_deck" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a rushlight in a holder as big as a lamp post
			local top = room.floorY + room.H
			b:deco(V3(0.8, top - at.Y, 0.8), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(50, 44, 40), M.Metal, { name = "Chain" })
			b:deco(V3(2, 7, 7), CFrame.new(at + V3(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(50, 44, 40), M.Metal, { shape = CYL, name = "FireBasket", role = "fire_basket" })
			return b:deco(V3(4.6, 4.6, 4.6), CFrame.new(at + V3(0, 1.4, 0)), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "FireBasket", role = "flame" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the hearth: a fireplace like a cave mouth in the far wall, a fire in it like a bonfire
			b:solid(V3(8, 34, 9), room:cf(-20, 17, D - 4.5), STONE, M.Cobblestone, { name = "Hearth", role = "pier_stone" })
			b:solid(V3(8, 34, 9), room:cf(20, 17, D - 4.5), STONE, M.Cobblestone, { name = "Hearth", role = "pier_stone" })
			b:deco(V3(48, 6, 9), room:cf(0, 34, D - 4.5), dark(STONE, 0.1), M.Cobblestone, { name = "Mantel", role = "furnace_lintel" })
			local fire = b:deco(V3(30, 22, 0.5), room:cf(0, 11, D - 0.5), FIRE, M.Neon, { name = "Fire" })
			b:light(fire, FIRE, 60, 2.6)
			for k = -2, 2 do
				b:post(room:at(k * 6, 0, D - 4), 3, 3, rgb(60, 40, 30), M.Wood, { name = "Log", role = "palisade_log" })
			end
			K.bossRing(b, room, 50)
		end,
	}
end
