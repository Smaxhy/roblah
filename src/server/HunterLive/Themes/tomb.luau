--[[
	THE SAND TOMB (D-A): a tomb under a desert. Sandstone halls on square pillars painted in bands
	of blue and gold, walls cut with pictures of a people nobody has heard of, sand pouring from
	cracks in the roof, sarcophagi in niches, gold glinting in the dark, braziers of blue fire.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, BLUE, GOLD = rgb(214, 182, 128), rgb(50, 90, 160), rgb(230, 186, 80)
	return {
		names = { halls = { "The Hall of Pictures", "The Bearers' Walk", "The Golden Antechamber", "The Sand Stair" }, boss = "The King's Rest", ["break"] = "The Robbed Chamber" },
		floor = { rgb(196, 168, 118), M.Sandstone },
		wall = { rgb(210, 180, 126), M.Sandstone },
		roof = { rgb(150, 124, 84), M.Sandstone },
		trim = { rgb(60, 90, 150), M.Sandstone },
		bands = { { 14, 2, BLUE, M.SmoothPlastic }, { 16.6, 1, GOLD, M.Metal } },
		light = rgb(140, 200, 255),
		door = "slab",
		doorColor = rgb(200, 170, 116),
		doorMaterial = M.Sandstone,
		arch = "arch_stone",
		hazard = { id = "sand", name = "Sand traps", shape = "circle", status = "chill", color = rgb(240, 200, 120) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:solid(V3(7, room.H, 7), CFrame.new(at + V3(0, room.H / 2, 0)), STONE, M.Sandstone, { name = "Pillar", role = "pier_stone" })
				b:deco(V3(7.4, 2.4, 7.4), CFrame.new(at + V3(0, 12, 0)), BLUE, M.SmoothPlastic, { name = "PaintedBand" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(10, 3.6, 4.6), cf * CFrame.new(0, 1.8, 0), STONE, M.Sandstone, { name = "Sarcophagus", role = "sarcophagus" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- square pillars down the walls, pictures cut between them, a niche with a sarcophagus
			b:sides(room, 20, function(base, i, n, side)
				b:solid(V3(6, room.H, 5), base * CFrame.new(0, room.H / 2, -2.5), STONE, M.Sandstone, { name = "Pier", role = "pier_stone" })
				b:deco(V3(6.4, 2, 5.4), base * CFrame.new(0, room.H - 4, -2.6), GOLD, M.Metal, { name = "Pier", role = "capital_block" })
				local off = base * CFrame.new(room.D / n / 2, 0, 0)
				local along = room.zNear - off.Position.Z
				if math.abs(along - room.D / 2) < room.D / 2 - 5 and b:freeWall(room, side, along) then
					if (i + room.index) % 2 == 0 then
						b:deco(V3(10, 8, 0.4), off * CFrame.new(0, 8, -0.3), dark(STONE, 0.18), M.Sandstone, { name = "Relief", role = "relief_panel" })
						b:deco(V3(2.6, 2.6, 0.3), off * CFrame.new(0, 9, -0.55), BLUE, M.Neon, { name = "Eye" })
					else
						b:solid(V3(10, 3.6, 4.6), off * CFrame.new(0, 1.8, -3.4), dark(STONE, 0.08), M.Sandstone, { name = "Sarcophagus", role = "sarcophagus" })
						b:deco(V3(10.4, 0.8, 5), off * CFrame.new(0, 3.9, -3.4), GOLD, M.Metal, { name = "Sarcophagus", role = "coffin_lid" })
					end
				end
			end)
			b:ends(room, 20, function(base, i)
				b:brazier(base, rgb(120, 190, 255), 4, 5)
				if i % 2 == 0 then
					b:solid(V3(5, 2, 4), base * CFrame.new(5, 1, -3), GOLD, M.Foil, { name = "Hoard", role = "hoard_pile" })
				end
			end)
			-- sand poured from the roof in streams and heaped where it lands, the floor's painted runner
			for _ = 1, 3 do
				local at = room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20))
				b:shaft(at, room.H, 1.6, pale(STONE, 0.4), 0)
				b:disc(at, r(8, 12), pale(STONE, 0.15), M.Sand, 0)
			end
			b:flat(room, 0, room.D / 2, 12, room.D - 4, BLUE, M.SmoothPlastic)
			for side = -1, 1, 2 do
				b:flat(room, side * 6.6, room.D / 2, 1, room.D - 4, GOLD, M.Metal)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a bronze lamp on chains, blue fire in it
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(120, 90, 50), M.Metal, { name = "Chain" })
			b:deco(V3(2, 5, 5), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(150, 110, 60), M.Metal, { shape = CYL, name = "Crucible" })
			return b:deco(V3(0.5, 4, 4), CFrame.new(at + V3(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(140, 200, 255), M.Neon, { shape = CYL, name = "Crucible", role = false })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the king's rest: a gold sarcophagus on a stepped dais, two jackal-headed guardians, a sun disc
			b:solid(V3(36, 1.6, 10), room:cf(0, 0.8, D - 5), dark(STONE, 0.12), M.Sandstone, { name = "Dais", role = "dais_step" })
			b:solid(V3(14, 5, 6), room:cf(0, 4.1, D - 4.5), GOLD, M.Foil, { name = "Sarcophagus", role = "sarcophagus" })
			for side = -1, 1, 2 do
				b:statue(room:cf(side * 22, 0, D) * CFrame.Angles(0, math.pi, 0), 16, rgb(40, 40, 46), M.Marble, 4.5)
				b:solid(V3(8, 3, 6), room:cf(side * 32, 1.5, D - 4), GOLD, M.Foil, { name = "Hoard", role = "hoard_pile" })
			end
			local sun = b:deco(V3(0.6, 16, 16), room:cf(0, 22, D - 0.4) * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Neon, { shape = CYL, name = "SunDisc", role = "rose_window" })
			b:light(sun, rgb(255, 220, 150), 60, 2.2)
			K.bossRing(b, room)
		end,
	}
end
