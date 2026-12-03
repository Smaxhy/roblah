--[[
	THE GOLEM QUARRY (D-B, open sky): a stone quarry where golems are cut. Terraces of pale cut
	stone stepping up the walls, timber cranes with blocks on their chains, blocks half carved
	into shoulders and fists, chisels and wedges, dust in the air, a hazy white sky.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, CUT, WOOD = rgb(186, 180, 168), rgb(214, 208, 196), rgb(120, 90, 60)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(80, 20, 20) else rgb(150, 160, 170), if b.red then rgb(140, 50, 40) else rgb(210, 210, 200))
		local r = b.rand
		-- the quarry's rim, cut cliffs far off
		for side = -1, 1, 2 do
			for k = 1, 3 do
				local h = r(50, 90)
				b:deco(V3(30, h, size.Z * 0.3), CFrame.new(mid.X + side * (size.X / 2 - 24), rooms[1].floorY + h / 2, mid.Z + (k - 2) * size.Z * 0.3), dark(STONE, r(0.05, 0.25)), M.Slate, { name = "Cliff" })
			end
		end
	end
	return {
		names = { halls = { "The Cutting Floor", "The Crane Terrace", "The Unfinished", "The Spoil Heap" }, boss = "The Foreman's Pit", ["break"] = "The Slipped Face" },
		floor = { rgb(170, 164, 150), M.Limestone },
		wall = { rgb(196, 190, 176), M.Limestone },
		trim = { rgb(130, 100, 70), M.Wood },
		light = rgb(255, 236, 200),
		bright = 3.5,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = WOOD,
		doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "rocks", name = "Rockfall", shape = "drop", status = "stun", color = rgb(190, 180, 160) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a stack of cut blocks
				local p = b:solid(V3(8, 24, 8), CFrame.new(at + V3(0, 12, 0)), CUT, M.Limestone, { name = "CutStack", role = "ruin_block" })
				b:deco(V3(8.4, 0.5, 8.4), CFrame.new(at + V3(0, 8, 0)), dark(CUT, 0.2), M.Limestone, { name = "Seam" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(8, 4.4, 5), cf * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, 0.05), CUT, M.Limestone, { name = "Block", role = "ruin_block" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- terraces of cut stone stepping up the walls
			b:sides(room, 16, function(base, i)
				local h = r(6, 12)
				b:solid(V3(16 * (room.spread or 1) + 1, h, 5), base * CFrame.new(0, h / 2, -2.5), STONE:Lerp(CUT, r()), M.Limestone, { name = "Terrace", role = "ruin_block" })
				b:deco(V3(16 * (room.spread or 1) + 1, h * 1.6, 4), base * CFrame.new(0, h + h * 0.8, -1.5), dark(STONE, 0.08), M.Limestone, { name = "Terrace", role = "ruin_block" })
				if (i + room.index) % 4 == 0 then
					-- a block half carved into a fist, on the terrace
					b:deco(V3(5, 5, 5), base * CFrame.new(r(-3, 3), h + 2.5, -3), CUT, M.Limestone, { shape = BALL, name = "Carving", role = "rubble_chunk" })
				elseif (i + room.index) % 4 == 2 then
					b:block(base * CFrame.new(r(-3, 3), 0, 0), r(4, 5), CUT, M.Limestone, "ruin_block", 7)
				end
			end)
			-- timber cranes on the end walls with a block on their chain
			b:ends(room, 40, function(base)
				b:post((base * CFrame.new(0, 0, -3)).Position, room.H * 0.8, 2.2, WOOD, M.Wood, { name = "Crane", role = "timber_post" })
				b:deco(V3(2, 2, 16), base * CFrame.new(0, room.H * 0.78, -9) * CFrame.Angles(0.12, 0, 0), WOOD, M.Wood, { name = "Crane", role = "crane_jib" })
				b:deco(V3(0.4, room.H * 0.2, 0.4), base * CFrame.new(0, room.H * 0.67, -15), rgb(50, 50, 54), M.Metal, { name = "Chain" })
				b:deco(V3(6, 5, 6), base * CFrame.new(0, room.H * 0.5 + 0.5, -15), CUT, M.Limestone, { name = "Block", role = "ruin_block" })
			end, 22)
			-- dust, chips and the marks of the saw on the floor
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 26), pale(STONE, 0.2), M.Sand, 0)
			end
			for k = 1, 5 do
				b:flat(room, r(-room.W / 3, room.W / 3), room.D * k / 6, r(24, 40), 0.6, dark(STONE, 0.3), M.Slate, 0, r(-0.4, 0.4))
			end
			b:deco(V3(room.W, room.H * 0.6, room.D), room:cf(0, room.H * 0.4, room.D / 2), rgb(230, 225, 210), M.SmoothPlastic, { transparency = 0.94, name = "Dust" })
			b:sides(room, 46, function(base)
				b:lamppost((base * CFrame.new(0, 0, -8.5)).Position, 9, WOOD, rgb(255, 220, 160), "lamp_post")
			end)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the foreman's pit: a cliff face of half-cut golems in the far wall
			for k = -2, 2 do
				local h = 18 + (2 - math.abs(k)) * 5
				b:solid(V3(9, h, 7), room:cf(k * 10, h / 2, D - 4), CUT:Lerp(STONE, math.abs(k) * 0.2), M.Limestone, { name = "HalfCarved", role = "colossus_leg" })
				b:deco(V3(5, 5, 5), room:cf(k * 10, h + 2.5, D - 4), CUT, M.Limestone, { shape = BALL, name = "HalfCarved" })
			end
			b:glow(room:at(0, 14, D - 9), 2.4, rgb(255, 180, 80), 56, 2.2, BALL, "ember")
			K.bossRing(b, room)
		end,
	}
end
