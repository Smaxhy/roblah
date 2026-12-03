--[[
	THE MOONLEAF SANCTUM (C-B): an elven sanctum of silver trees and white stone. Slender white
	arches along the walls, silver-barked trees with pale leaves that glow, still pools that hold
	the moon, runes on the floor that light as you pass, everything quiet and beautiful.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local WHITE_STONE, SILVER, LEAF, RUNE = rgb(232, 232, 226), rgb(200, 206, 214), rgb(200, 236, 255), rgb(150, 210, 255)
	return {
		names = { halls = { "The Silver Walk", "The Moon Pools", "The Hall of Leaves", "The Quiet Arches" }, boss = "The Oracle's Glade", ["break"] = "The Broken Arch" },
		floor = { rgb(210, 214, 210), M.Marble },
		wall = { rgb(226, 228, 222), M.Limestone },
		roof = { rgb(40, 50, 80), M.Glass },
		trim = { rgb(190, 196, 206), M.Marble },
		bands = { { 18, 0.8, RUNE, M.Neon } },
		light = rgb(200, 230, 255),
		door = "light",
		arch = "arch_shrine",
		hazard = { id = "moonwell", name = "Moonwells", shape = "circle", status = "weaken", color = rgb(190, 230, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a silver tree, its pale crown overhead
				local p = b:post(at, room.H, 3.4, SILVER, M.Marble, { name = "Trunk", role = "tree_giant" })
				b:deco(V3(14, 14, 14), CFrame.new(at + V3(0, room.H - 4, 0)), LEAF, M.Neon, { shape = BALL, transparency = 0.55, name = "Canopy", role = "foliage_mass" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a white stone bench with a carved back
				return b:solid(V3(8, 3, 3), cf * CFrame.new(0, 1.5, 0), WHITE_STONE, M.Marble, { name = "Bench", role = "bench_park" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- slender arches along the walls, a silver tree in every other bay
			b:sides(room, 18, function(base, i)
				b:post((base * CFrame.new(0, 0, -1.6)).Position, room.H * 0.7, 2, WHITE_STONE, M.Marble, { name = "Column", role = "column_round" })
				b:deco(V3(18 * (room.spread or 1), 2, 2.4), base * CFrame.new(0, room.H * 0.7 + 1, -1.6), WHITE_STONE, M.Marble, { name = "Arcade", role = "capital_block" })
				if (i + room.index) % 2 == 0 then
					local at = (base * CFrame.new(9 * (room.spread or 1), 0, -5)).Position
					b:post(at, r(18, 26), 1.6, SILVER, M.Marble, { name = "Trunk", role = "tree_giant" })
					b:deco(V3(10, 10, 10), CFrame.new(at + V3(0, r(20, 26), 0)), LEAF, M.Neon, { shape = BALL, transparency = 0.5, name = "Canopy", role = "foliage_mass" })
				else
					b:deco(V3(6, 10, 0.4), base * CFrame.new(9 * (room.spread or 1), 10, -0.3), RUNE, M.Neon, { transparency = 0.3, name = "RuneStone", role = "relief_panel" })
				end
			end)
			b:ends(room, 22, function(base)
				b:statue(base, 13, WHITE_STONE, M.Marble, 4)
			end)
			-- moon pools in the floor, rune paths between them
			for k = 1, 2 do
				local at = room:at((k - 1.5) * room.W * 0.36, 0, room.D * (0.3 + (k - 1) * 0.4))
				local pool = b:disc(at, 20, rgb(170, 210, 240), M.Glass, 0.1)
				b:light(pool, LEAF, 30, 1.2)
			end
			b:flat(room, 0, room.D / 2, 1.2, room.D - 6, RUNE, M.Neon, 0.3)
			for k = 1, math.floor(room.D / 24) do
				b:flat(room, 0, k * 24, 8, 1.2, RUNE, M.Neon, 0.4, math.rad(45))
			end
			-- leaves drifting down, glowing
			for _ = 1, 6 do
				b:deco(V3(1.4, 0.2, 1), room:cf(r(-room.W / 2 + 10, room.W / 2 - 10), r(16, room.H - 6), r(10, room.D - 10)) * CFrame.Angles(r(0, 1), r(0, 3), 0), LEAF, M.Neon, { name = "Leaf" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a lantern of white glass, a crescent over it
			local top = room.floorY + room.H
			b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X, (top + at.Y) / 2, at.Z), SILVER, M.Metal, { name = "Chain" })
			b:deco(V3(0.5, 5, 5), CFrame.new(at + V3(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), SILVER, M.Metal, { shape = CYL, name = "Crescent", cover = true })
			return b:deco(V3(2.6, 3.6, 2.6), CFrame.new(at), pale(room.S.light, 0.3), M.Neon, { name = "Lantern", role = "paper_lantern" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the oracle's glade: a great silver tree against the far wall over a still pool
			b:post(room:at(0, 0, D - 5), room.H, 7, SILVER, M.Marble, { name = "Trunk", role = "tree_giant" })
			local crown = b:deco(V3(36, 36, 36), room:cf(0, room.H - 4, D - 6), LEAF, M.Neon, { shape = BALL, transparency = 0.6, name = "Canopy", role = "foliage_mass" })
			b:light(crown, LEAF, 60, 2)
			b:disc(room:at(0, 0, D - 16), 28, rgb(170, 210, 240), M.Glass, 0.1)
			for side = -1, 1, 2 do
				b:statue(room:cf(side * 20, 0, D) * CFrame.Angles(0, math.pi, 0), 14, WHITE_STONE, M.Marble, 4.5)
			end
			K.bossRing(b, room)
		end,
	}
end
