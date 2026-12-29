--[[
	THE OBSIDIAN LABYRINTH (B-S): a labyrinth of black glass. Walls of volcanic glass polished to
	mirrors and faceted in long blades, seams of red light running in them, horned skulls on the
	corners, a floor of black flags with red lines that all look like the way out.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local GLASS, SEAM, HORN = rgb(24, 20, 28), rgb(255, 50, 60), rgb(210, 196, 170)
	return {
		names = { halls = { "The Black Turn", "The Blade Walk", "The Hall That Repeats", "The Red Seam" }, boss = "The Labyrinth's Heart", ["break"] = "The Cracked Maze" },
		floor = { rgb(30, 26, 34), M.Slate },
		wall = { rgb(26, 22, 30), M.Glass },
		roof = { rgb(14, 12, 16), M.Basalt },
		trim = { rgb(60, 20, 26), M.Glass },
		bands = { { 4, 0.5, SEAM, M.Neon } },
		light = rgb(255, 110, 110),
		door = "slab",
		doorColor = rgb(30, 24, 34),
		doorMaterial = M.Glass,
		arch = "arch_rock",
		hazard = { id = "blades", name = "Blade floors", shape = "line", status = "bleed", color = rgb(255, 60, 70) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a blade of black glass standing on its point
				return b:solid(V3(4, room.H, 9), CFrame.new(at + V3(0, room.H / 2, 0)) * CFrame.Angles(0, 0.6, 0), GLASS, M.Glass, { name = "Blade", role = "basalt_column" })
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 4, 3), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, 0.1), GLASS, M.Glass, { name = "Shard", role = "crystal_shard" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- faceted blades of glass all along the walls, a seam of red in each
			b:allWalls(room, 12, function(base, i)
				local h = r(room.H * 0.5, room.H * 0.95)
				b:solid(V3(r(5, 8), h, 3), base * CFrame.new(r(-1, 1), h / 2, -1.8) * CFrame.Angles(0, r(-0.3, 0.3), r(-0.06, 0.06)), GLASS:Lerp(rgb(50, 40, 60), r(0, 0.4)), M.Glass, { name = "Blade", role = "basalt_column" })
				if i % 2 == 0 then
					b:deco(V3(0.4, h * 0.7, 0.3), base * CFrame.new(r(-1.5, 1.5), h * 0.4, -3.5), SEAM, M.Neon, { name = "Seam" })
				end
			end)
			-- horned skulls on the corners of the turns
			b:sides(room, 46, function(base)
				local at = base * CFrame.new(0, 0, -5)
				b:deco(V3(2.8, 2.8, 2.8), at * CFrame.new(0, 12, 0), HORN, M.SmoothPlastic, { shape = BALL, name = "Skull" })
				for s = -1, 1, 2 do
					b:deco(V3(0.6, 4, 0.6), at * CFrame.new(s * 1.8, 14, 0) * CFrame.Angles(0, 0, -s * 0.6), HORN, M.SmoothPlastic, { name = "Horn", role = "tusk" })
				end
			end)
			-- black flags with red lines that all point somewhere
			for k = 1, math.floor(room.D / 20) do
				b:flat(room, 0, k * 20 - 6, room.W - 30, 0.5, SEAM, M.Neon, 0.5)
			end
			b:flat(room, 0, room.D / 2, 0.5, room.D - 8, SEAM, M.Neon, 0.5)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a shard of glass hanging point-down with a red light caught in it
			local top = room.floorY + room.H
			b:deco(V3(3, top - at.Y, 3), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.5, 0), GLASS, M.Glass, { name = "Shard", role = "stalactite" })
			return b:deco(V3(1.6, 3.6, 1.6), CFrame.new(at) * CFrame.Angles(0, 0.5, 0), pale(room.S.light, 0.2), M.Neon, { name = "Shard", role = false })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the heart: a ring of great blades round the far end, a chain on the floor, a red eye
			for k = -4, 4 do
				local h = room.H * (0.95 - math.abs(k) * 0.08)
				b:solid(V3(3, h, 6), room:cf(k * 6, h / 2, D - 3.5) * CFrame.Angles(0, k * 0.12, 0), GLASS, M.Glass, { name = "Blade", role = "basalt_column" })
			end
			local eye = b:deco(V3(0.6, 10, 10), room:cf(0, room.H * 0.5, D - 7) * CFrame.Angles(0, math.rad(90), 0), SEAM, M.Neon, { shape = CYL, name = "Eye", role = "rose_window" })
			b:light(eye, SEAM, 60, 2.4)
			b:flat(room, 0, D - 16, 1.2, 20, rgb(80, 76, 80), M.Metal)
			K.bossRing(b, room)
		end,
	}
end
