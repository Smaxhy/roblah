--[[
	THE WINDFALL ORCHARD (E, open sky): rows of old fruit trees in a warm late light, ladders in them,
	crates and baskets of fruit as big as a person, a beehive or two, a low stone wall round it all.
	Bright and easy to read: a place to learn in.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local BARK, LEAF, STONE = rgb(116, 84, 58), rgb(74, 112, 46), rgb(150, 138, 118)
	local FRUIT = { rgb(206, 58, 48), rgb(230, 150, 50), rgb(190, 196, 70) }
	local function fruit(b: any, at: Vector3, s: number, k: number)
		b:deco(V3(s, s, s), CFrame.new(at + V3(0, s * 0.45, 0)), FRUIT[k % 3 + 1], M.SmoothPlastic, { shape = BALL, name = "Windfall", role = false, shadow = true })
		b:deco(V3(0.4, s * 0.4, 0.4), CFrame.new(at + V3(0, s * 1.02, 0)) * CFrame.Angles(0.2, 0, 0.3), BARK, M.Wood, { name = "Stem", role = false })
	end
	local function crown(b: any, at: Vector3, h: number, k: number)
		b:deco(V3(14, 11, 14), CFrame.new(at + V3(0, h + 2, 0)), LEAF:Lerp(rgb(130, 140, 50), (k % 3) * 0.2), M.LeafyGrass, { shape = BALL, name = "Canopy", role = "foliage_mass", shadow = true })
		for j = 1, 2 do
			local a = k * 1.7 + j * 2.6
			b:deco(V3(2.4, 2.4, 2.4), CFrame.new(at + V3(math.cos(a) * 5.6, h - 2, math.sin(a) * 5.6)), FRUIT[(k + j) % 3 + 1], M.SmoothPlastic, { shape = BALL, name = "Fruit", role = false })
		end
	end
	return {
		names = { halls = { "The First Row", "The Ladder Walk", "The Cider Yard", "The Bee Garden" }, boss = "The Oldest Tree", ["break"] = "The Blown Fence" },
		floor = { rgb(104, 122, 62), M.Grass },
		wall = { STONE, M.Cobblestone },
		trim = { rgb(120, 104, 84), M.Cobblestone },
		light = rgb(255, 226, 170),
		bright = 2.6,
		sky = true,
		skybox = function(b: any, rooms: { any })
			K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(120, 132, 168), if b.red then rgb(200, 90, 80) else rgb(236, 176, 120))
		end,
		door = "slab", doorColor = rgb(126, 92, 60), doorMaterial = M.WoodPlanks,
		arch = "arch_timber",
		hazard = { id = "windfall", name = "Windfalls", shape = "drop", status = "stun", color = rgb(230, 110, 70) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				local p = b:post(at, 15, 3, BARK, M.Wood, { name = "Trunk", role = "tree_dead" })
				crown(b, at, 15, math.floor(math.abs(at.X)))
				return p
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				fruit(b, (cf * CFrame.new(1, 3.4, 0)).Position, 2.6, math.floor(math.abs(cf.Position.Z)))
				return b:solid(V3(7, 3.6, 5), cf * CFrame.new(0, 1.8, 0), rgb(150, 112, 70), M.WoodPlanks, { name = "Crate", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 20, function(base, i)
				local at = (base * CFrame.new(r(-2, 2), 0, -7)).Position
				b:post(at, 13, 2.4, BARK, M.Wood, { name = "Trunk", role = "tree_dead" })
				crown(b, at, 13, i + room.index)
				if i % 3 == 0 then
					b:deco(V3(2.6, 13, 0.4), base * CFrame.new(3, 6.2, -9.5) * CFrame.Angles(-0.2, 0, 0), rgb(170, 130, 84), M.Wood, { name = "Ladder", role = "timber_beam" })
				elseif i % 3 == 1 then
					fruit(b, (base * CFrame.new(-5, 0, -10)).Position, r(2.6, 4), i)
				end
			end)
			b:ends(room, 26, function(base, i)
				if i % 2 == 0 then
					for k = 0, 2 do
						b:deco(V3(4 - k * 0.8, 1.6, 4 - k * 0.8), base * CFrame.new(0, 0.8 + k * 1.5, -5), rgb(224, 184, 92), M.Sand, { name = "Hive", role = false, shadow = true })
					end
				else
					b:box(base, 6, 4, 4, rgb(150, 112, 70), M.WoodPlanks, nil, 0.2)
				end
			end)
			for k = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), r(10, 18), if k % 2 == 0 then rgb(150, 132, 66) else dark(rgb(104, 122, 62), 0.12), M.Grass, 0)
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the oldest tree: a trunk as wide as a house, one golden apple in it that is still lit
			b:solid(V3(16, room.H * 0.8, 10), room:cf(0, room.H * 0.4, D - 6), BARK, M.Wood, { name = "Trunk", role = "tree_giant" })
			for k = -1, 1 do
				b:deco(V3(30, 18, 22), room:cf(k * 20, room.H * 0.8 + 2, D - 8), LEAF, M.LeafyGrass, { shape = BALL, name = "Canopy", role = "foliage_mass" })
			end
			b:glow(room:at(0, room.H * 0.56, D - 13), 5, rgb(255, 206, 90), 60, 2.4, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				b:deco(V3(3, 20, 0.5), room:cf(side * 10, 9.6, D - 13) * CFrame.Angles(0.24, 0, 0), rgb(170, 130, 84), M.Wood, { name = "Ladder", role = "timber_beam" })
				b:lamppost(room:at(side * 26, 0, D - 8), 9, rgb(90, 70, 50), rgb(255, 214, 140))
			end
			K.bossRing(b, room)
		end,
	}
end
