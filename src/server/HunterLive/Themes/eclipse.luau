--[[
	THE ECLIPSE COURT (S, open sky): a court laid out as a sundial under a black sun with a ring of
	fire round it. Red-gold stone, twelve hour-stones, tall dials, and the shadow of the great hand.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local STONE, GOLD, FIRE = rgb(168, 118, 92), rgb(224, 170, 80), rgb(255, 196, 96)
	local function dial(b: any, cf: CFrame, s: number)
		b:deco(V3(1, s, s), cf * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Metal, { shape = CYL, name = "Dial", role = "ring_seal", shadow = true })
		b:deco(V3(1.2, s * 0.8, s * 0.8), cf * CFrame.Angles(0, math.rad(90), 0), rgb(34, 26, 34), M.Basalt, { shape = CYL, name = "DialFace", role = false })
		b:deco(V3(0.7, s * 0.44, 0.4), cf * CFrame.Angles(0, 0, -0.5) * CFrame.new(0, s * 0.18, -0.9), FIRE, M.Neon, { name = "Hand", role = false })
	end
	return {
		names = { halls = { "The First Hour", "The Court of Shadows", "The Long Morning", "The Eleventh Hour" }, boss = "Noon", ["break"] = "The Broken Dial" },
		floor = { rgb(167, 128, 95), M.Sandstone },
		wall = { STONE, M.Sandstone },
		trim = { GOLD, M.Metal },
		bands = { { 5, 0.8, GOLD, M.Metal } },
		light = rgb(255, 214, 150),
		bright = 3,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(70, 40, 66), if b.red then rgb(200, 90, 80) else rgb(214, 110, 70))
			-- the black sun and its ring of fire
			local at = CFrame.new(mid.X, rooms[1].floorY + 210, mid.Z - size.Z * 0.36) * CFrame.Angles(0.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
			b:deco(V3(1, 128, 128), at, FIRE, M.Neon, { shape = CYL, name = "Corona", role = false })
			b:deco(V3(3, 108, 108), at, rgb(16, 10, 18), M.SmoothPlastic, { shape = CYL, name = "BlackSun", role = false })
		end,
		door = "slab", doorColor = GOLD, doorMaterial = M.Metal,
		arch = "arch_stone",
		hazard = { id = "shadowbands", name = "Bands of shadow", shape = "line", status = "sinking", color = rgb(150, 90, 190) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- an hour-stone: an obelisk with its hour lit on it
				b:deco(V3(1.2, 5, 0.3), CFrame.new(at + V3(0, 13, -3.2)), FIRE, M.Neon, { name = "Hour", role = false })
				return b:solid(V3(6, math.min(room.H - 2, 28), 6), CFrame.new(at + V3(0, math.min(room.H - 2, 28) / 2, 0)), STONE, M.Sandstone, { name = "HourStone", role = "obelisk" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 5, 4), cf * CFrame.new(0, 2.5, 0), STONE, M.Sandstone, { name = "Block", role = "ruin_block" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 23, function(base, i)
				b:solid(V3(6, room.H * 0.8, 4.4), base * CFrame.new(0, room.H * 0.4, -2.2), dark(STONE, 0.08), M.Sandstone, { name = "Pier", role = "pier_stone" })
				b:deco(V3(6.6, 1.2, 5), base * CFrame.new(0, room.H * 0.8, -2.3), GOLD, M.Metal, { name = "PierCap", role = false })
				if (i + room.index) % 2 == 0 then
					dial(b, base * CFrame.new(11.5 * (room.spread or 1), 13, -1.4), 11)
				else
					b:brazier(base * CFrame.new(11.5 * (room.spread or 1), 0, 0), FIRE, nil, nil, 1.6)
				end
			end)
			b:ends(room, 30, function(base)
				dial(b, base * CFrame.new(0, 14, -1.4), 13)
			end)
			-- the hours, set in the floor in gold, and the shadow of the hand across them
			for k = 0, 11 do
				local a = k * math.pi / 6
				b:flat(room, math.cos(a) * room.W * 0.32, room.D / 2 + math.sin(a) * room.D * 0.34, 1.2, 9, GOLD, M.Metal, 0, a + math.pi / 2)
			end
			b:flat(room, 0, room.D / 2, 9, room.D * 0.86, rgb(112, 76, 88), M.Sandstone, 0.25, r(-0.7, 0.7))
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the great dial, as tall as the court, and its hand one hour short of noon
			dial(b, room:cf(0, room.H * 0.52, D - 3) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), math.min(44, room.H * 0.96))
			b:solid(V3(44, 2, 12), room:cf(0, 1, D - 6), STONE, M.Sandstone, { name = "Dais", role = "dais_step" })
			for side = -1, 1, 2 do
				b:solid(V3(7, 34, 7), room:cf(side * 31, 17, D - 7), STONE, M.Sandstone, { name = "Obelisk", role = "obelisk" })
				b:glow(room:at(side * 31, 36, D - 7), 3, FIRE, 56, 2.4, BALL, "flame")
			end
			K.bossRing(b, room, 50)
		end,
	}
end
