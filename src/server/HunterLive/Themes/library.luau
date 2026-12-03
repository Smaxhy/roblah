--[[
	THE ASH LIBRARY (B-A): a library that burned and kept burning. Shelves up to a roof you can't
	see, every book ash-grey and still legible, ladders on rails, reading desks with candles
	that burn grey, pages drifting in the air like leaves, ash heaped in the aisles.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local WOOD, ASH, SPINES, EMBER = rgb(70, 54, 46), rgb(150, 146, 140), { rgb(110, 106, 100), rgb(90, 86, 84), rgb(130, 120, 110) }, rgb(255, 150, 80)
	return {
		names = { halls = { "The Reading Room", "The Stacks", "The Index", "The Scriptorium" }, boss = "The Librarian's Desk", ["break"] = "The Burned Wing" },
		floor = { rgb(90, 80, 74), M.WoodPlanks },
		wall = { rgb(80, 66, 58), M.Wood },
		roof = { rgb(40, 34, 32), M.WoodPlanks },
		trim = { rgb(110, 90, 60), M.Wood },
		bands = { { -10, 1.4, rgb(120, 100, 70), M.Wood } },
		light = rgb(255, 190, 130),
		door = "slab",
		doorColor = rgb(70, 56, 46),
		doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "pages", name = "Burning pages", shape = "circle", status = "burn", color = rgb(255, 140, 70) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a free-standing book stack, floor to roof, four faces of spines
				local p = b:solid(V3(7, room.H, 7), CFrame.new(at + V3(0, room.H / 2, 0)), WOOD, M.Wood, { name = "Stack", role = "bookshelf" })
				b:deco(V3(7.4, room.H * 0.8, 7.4), CFrame.new(at + V3(0, room.H * 0.42, 0)), SPINES[1], M.Fabric, { name = "Books", cover = true })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a reading desk, a candle on it
				b:glow((cf * CFrame.new(1.6, 4.4, 0)).Position, 0.6, rgb(220, 220, 210), 22, 1, nil, "candle")
				return b:solid(V3(8, 3.6, 4), cf * CFrame.new(0, 1.8, 0), WOOD, M.Wood, { name = "Desk", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- shelves up every wall, two cases high, ladders on them here and there
			b:sides(room, 17, function(base, i)
				local h = room.H * r(0.6, 0.85)
				b:shelf(base, math.min(16 * (room.spread or 1), 18), h, WOOD:Lerp(K.BLACK, r(0, 0.2)), SPINES)
				if (i + room.index) % 4 == 0 then
					b:deco(V3(3, h * 0.9, 0.5), base * CFrame.new(r(-3, 3), h * 0.45, -4.4) * CFrame.Angles(-0.12, 0, 0), rgb(110, 84, 56), M.Wood, { name = "Ladder", role = "timber_beam" })
				end
			end)
			b:ends(room, 24, function(base, i)
				b:shelf(base, 12, room.H * 0.6, WOOD, SPINES)
				if i % 3 == 0 then
					b:glow((base * CFrame.new(0, room.H * 0.6 + 2, -2)).Position, 1, rgb(220, 220, 210), 30, 1.3, nil, "candle")
				end
			end)
			-- ash heaped in the aisles, embers in it, a carpet burned through
			b:flat(room, 0, room.D / 2, 14, room.D - 4, rgb(90, 40, 40), M.Fabric)
			for _ = 1, 3 do
				local at = room:at(r(-room.W / 3, room.W / 3), 0, r(14, room.D - 14))
				b:disc(at, r(10, 18), ASH, M.Sand, 0)
				b:disc(at, r(2, 4), EMBER, M.Neon, 0.3)
			end
			-- pages drifting in the air, some still burning at the edges
			for _ = 1, 6 do
				b:deco(V3(1.8, 0.1, 2.4), room:cf(r(-room.W / 2 + 10, room.W / 2 - 10), r(15, room.H - 4), r(10, room.D - 10)) * CFrame.Angles(r(-0.6, 0.6), r(0, 3), r(-0.6, 0.6)), if r() < 0.3 then EMBER else rgb(220, 214, 200), if r() < 0.3 then M.Neon else M.SmoothPlastic, { name = "Page" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a wheel of grey candles on a chain
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(40, 36, 34), M.Metal, { name = "Chain" })
			return b:deco(V3(0.9, 6.4, 6.4), CFrame.new(at + V3(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(230, 225, 215), M.Neon, { shape = CYL, transparency = 0.15, name = "CandleRing", role = "flame_ring" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the librarian's desk on a dais, the great book open on it, the shelves behind going up forever
			b:solid(V3(30, 1.6, 10), room:cf(0, 0.8, D - 5), dark(WOOD, 0.1), M.WoodPlanks, { name = "Dais", role = "dais_step" })
			b:solid(V3(16, 4.6, 6), room:cf(0, 3.9, D - 5), WOOD, M.Wood, { name = "Desk", role = "crate" })
			local book = b:deco(V3(7, 0.6, 5), room:cf(0, 6.6, D - 5) * CFrame.Angles(0.2, 0, 0), rgb(240, 230, 200), M.Neon, { name = "GreatBook", role = "relief_panel" })
			b:light(book, rgb(255, 230, 190), 56, 2)
			for side = -1, 1, 2 do
				b:shelf(room:cf(side * 22, 0, D) * CFrame.Angles(0, math.pi, 0), 14, room.H - 4, WOOD, SPINES)
				b:glow(room:at(side * 10, 8, D - 4), 0.8, rgb(220, 220, 210), 34, 1.4, nil, "candle")
			end
			K.bossRing(b, room)
		end,
	}
end
