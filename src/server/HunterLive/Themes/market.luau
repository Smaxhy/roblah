--[[
	THE GOBLIN BAZAAR (E-D): a market of stolen stalls in a cave. Stalls under striped awnings of
	stolen cloth along both walls, piles of junk sorted by shine, crates and sacks, strings of
	mismatched lanterns criss-crossing overhead, a trodden dirt floor with a path of rugs.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL
	local CLOTH = { rgb(200, 60, 60), rgb(60, 120, 200), rgb(220, 170, 50), rgb(80, 160, 90), rgb(170, 80, 170) }
	local LAMPS = { rgb(255, 190, 90), rgb(255, 120, 90), rgb(140, 220, 255), rgb(200, 255, 140) }
	local function stall(b: any, base: CFrame, i: number)
		local r = b.rand
		local cloth = CLOTH[(i % #CLOTH) + 1]
		b:box(base, 11, 3.4, 4.4, rgb(110, 80, 52), M.WoodPlanks, 3, 0, "Stall", "crate")
		-- its awning on two poles, striped
		for s = -1, 1, 2 do
			b:post((base * CFrame.new(s * 5.2, 0, -6.6)).Position, 9, 0.6, rgb(90, 66, 44), M.Wood, { deco = true, name = "Pole", role = "banner_pole" })
		end
		b:deco(V3(12, 0.4, 7.6), base * CFrame.new(0, 9.4, -3.4) * CFrame.Angles(math.rad(-12), 0, 0), cloth, M.Fabric, { name = "Awning", role = "awning" })
		-- what it sells: a heap of shiny junk
		b:deco(V3(r(4, 7), 1.6, 3), base * CFrame.new(r(-2, 2), 4.2, -3), if i % 2 == 0 then rgb(236, 190, 80) else rgb(170, 180, 190), if i % 2 == 0 then M.Foil else M.Metal, { name = "Goods", role = "hoard_pile" })
	end
	return {
		names = { halls = { "The Haggling Row", "The Junk Stalls", "The Lantern Lane", "The Back Market" }, boss = "The Peddler's Counting House", ["break"] = "The Stall Ruins" },
		floor = { rgb(104, 96, 86), M.Ground },
		wall = { rgb(96, 76, 66), M.Cobblestone },
		roof = { rgb(42, 34, 32), M.Rock },
		trim = { rgb(92, 64, 40), M.Wood },
		light = rgb(255, 208, 146),
		door = "bars",
		doorColor = rgb(84, 60, 40),
		doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "snares", name = "Snare traps", shape = "circle", status = "stun", color = rgb(230, 170, 90) },
		pieces = { pillar = "log", cover = "crate" },
		dress = function(b: any, room: any)
			local r = b.rand
			room.rugSpots = {} -- (before a stall is where a rug lies: DungeonBuilder.layRugs)
			-- stalls down both walls, sacks and barrels between
			b:sides(room, 21, function(base, i)
				if (i + room.index) % 3 ~= 0 then
					stall(b, base, i + room.index)
					local at = room:cf(0, 0, 0):PointToObjectSpace((base * CFrame.new(0, 0, -14)).Position)
					table.insert(room.rugSpots, { at.X, -at.Z })
				else
					for k = 0, 1 do
						b:post((base * CFrame.new(-3 + k * 4.4, 0, -3.2)).Position, 4.2, 3.2, rgb(96, 66, 40), M.Wood, { name = "Barrel" })
					end
					b:solid(V3(3.4, 2.6, 2.6), base * CFrame.new(3.4, 1.3, -2) * CFrame.Angles(0, 0.5, 0.1), rgb(170, 150, 110), M.Fabric, { name = "Sack", role = "crate" })
				end
			end)
			b:ends(room, 20, function(base, i)
				b:box(base, r(5, 7), r(4, 6), r(4, 5), rgb(120, 88, 56), M.WoodPlanks, nil, r(-0.3, 0.3))
				if i % 2 == 0 then
					b:box(base * CFrame.new(0, 5, 0), 3.4, 3.4, 3.4, rgb(104, 76, 48), M.WoodPlanks, 2.4, r(-0.5, 0.5))
				end
			end)
			-- strings of lanterns across the cave, high up
			for k = 1, math.max(2, math.floor(room.D / 40)) do
				local z = room.D * (k - 0.5) / math.max(2, math.floor(room.D / 40))
				local y = room.H - r(9, 13)
				b:deco(V3(room.W, 0.25, 0.25), room:cf(0, y, z), rgb(60, 50, 40), M.Fabric, { name = "LanternLine", role = "rope_strand" })
				for j = -2, 2 do
					b:deco(V3(2.1, 1.7, 1.7), room:cf(j * room.W / 6, y - 1.4, z) * CFrame.Angles(0, 0, math.pi / 2), LAMPS[(j + k + 3) % #LAMPS + 1], M.Neon, { shape = K.CYL, name = "PaperLantern" })
				end
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a stolen street lamp's glass, hung on a chain
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(40, 36, 32), M.Metal, { name = "Chain" })
			b:deco(V3(3.6, 0.6, 3.6), CFrame.new(at + V3(0, 2.2, 0)), rgb(60, 50, 40), M.Metal, { name = "Lantern", cover = true })
			return b:deco(V3(2.6, 3.4, 2.6), CFrame.new(at), LAMPS[math.floor(b.rand(1, 4.99))], M.Neon, { name = "Lantern", role = "lantern_cage" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the counting house: a great desk on a heap of coins, ledgers, a sign of a coin over it
			b:solid(V3(30, 2, 9), room:cf(0, 1, D - 5), rgb(236, 190, 80), M.Foil, { name = "Hoard", role = "hoard_pile" })
			b:solid(V3(16, 5, 6), room:cf(0, 4.5, D - 4), rgb(96, 62, 38), M.Wood, { name = "Desk", role = "crate" })
			for k = -1, 1 do
				b:deco(V3(3, 1.2, 2.2), room:cf(k * 5, 7.6, D - 4), rgb(120, 40, 36), M.Fabric, { name = "Ledger" })
			end
			b:deco(V3(0.6, 12, 12), room:cf(0, 20, D - 0.6) * CFrame.Angles(0, math.rad(90), 0), rgb(236, 190, 80), M.Neon, { shape = K.CYL, name = "Sign", role = "rose_window" })
			for side = -1, 1, 2 do
				b:solid(V3(9, 6, 7), room:cf(side * 24, 3, D - 4.5), rgb(236, 190, 80), M.Foil, { name = "Hoard", role = "hoard_pile" })
				b:box(room:cf(side * 34, 0, D) * CFrame.Angles(0, math.pi, 0), 4.6, 3.2, 3, rgb(110, 70, 42), M.Wood, 2.4, 0, "Chest", "treasure_chest")
				b:glow(room:at(side * 15, 12, D - 3), 1.8, LAMPS[side + 2], 44, 1.8, BALL, "ember")
			end
			K.bossRing(b, room)
		end,
	}
end
