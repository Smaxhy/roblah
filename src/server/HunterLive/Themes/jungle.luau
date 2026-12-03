--[[
	THE OVERGROWN ZIGGURAT (C-B, under a green sky): a stepped pyramid swallowed by jungle. Carved
	stone walls in mossy steps, vines thick as arms hung over everything, giant leaves, carved
	serpent heads at the corners, a green sky through the canopy, fires in stone bowls.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, MOSS, VINE, LEAF = rgb(128, 132, 106), rgb(70, 110, 56), rgb(54, 90, 40), rgb(60, 130, 60)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(70, 16, 16) else rgb(40, 90, 60), if b.red then rgb(130, 40, 30) else rgb(120, 180, 120))
		local r = b.rand
		for _ = 1, 8 do
			local s = r(40, 70)
			b:deco(V3(s, 8, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(10, 20), mid.Z + r(-size.Z / 2, size.Z / 2)), LEAF:Lerp(K.BLACK, r(0.3, 0.6)), M.LeafyGrass, { transparency = 0.1, name = "Canopy" })
		end
	end
	return {
		names = { halls = { "The First Step", "The Serpent Stair", "The Vine Court", "The Altar Terrace" }, boss = "The Summit Shrine", ["break"] = "The Fallen Step" },
		floor = { rgb(110, 116, 90), M.Cobblestone },
		wall = { rgb(120, 124, 100), M.Slate },
		trim = { rgb(90, 96, 74), M.Slate },
		light = rgb(255, 214, 140),
		bright = 3.2,
		sky = true,
		skybox = sky,
		door = "slab",
		doorColor = rgb(110, 116, 92),
		doorMaterial = M.Slate,
		arch = "arch_stone",
		hazard = { id = "vines", name = "Snare vines", shape = "circle", status = "bleed", color = rgb(110, 200, 80) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:solid(V3(7, 22, 7), CFrame.new(at + V3(0, 11, 0)), STONE, M.Slate, { name = "Stela", role = "pier_stone" })
				b:deco(V3(1.2, 18, 1.2), CFrame.new(at + V3(3.6, 10, 0)) * CFrame.Angles(0, 0, 0.1), VINE, M.Grass, { name = "Vine", role = "moss_hang" })
				return p
			end,
			cover = "block",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- stepped stone walls: two courses of steps, moss on them, vines down them
			b:sides(room, 16, function(base, i)
				local h1 = r(7, 10)
				b:solid(V3(16 * (room.spread or 1) + 1, h1, 6), base * CFrame.new(0, h1 / 2, -3), STONE:Lerp(MOSS, r(0, 0.3)), M.Slate, { name = "Step", role = "dais_step" })
				b:deco(V3(16 * (room.spread or 1) + 1, 1, 6.4), base * CFrame.new(0, h1 + 0.4, -3.1), MOSS, M.Grass, { name = "Moss" })
				if i % 2 == 0 then
					b:deco(V3(1, r(12, 20), 1), base * CFrame.new(r(-5, 5), h1 + 6, -1.2) * CFrame.Angles(0, 0, r(-0.15, 0.15)), VINE, M.Grass, { name = "Vine", role = "moss_hang" })
				end
				if (i + room.index) % 3 == 0 then
					-- a giant leaf fanning out of the steps
					b:deco(V3(10, 0.4, 5), base * CFrame.new(r(-3, 3), h1 + 2, -4) * CFrame.Angles(0.5, r(-0.5, 0.5), 0), LEAF, M.LeafyGrass, { name = "Leaf", role = "foliage_mass" })
				end
			end)
			-- the end walls: carved blocks, a vine over each
			b:ends(room, 18, function(base, i)
				b:mass(base, r(8, 11), r(6, 12), r(4, 6), STONE:Lerp(MOSS, r(0, 0.4)), M.Slate)
				if i % 2 == 0 then
					b:deco(V3(1, r(10, 16), 1), base * CFrame.new(r(-3, 3), r(14, 20), -0.8), VINE, M.Grass, { name = "Vine", role = "moss_hang" })
				end
			end)
			-- serpent heads at the corners of the court, fire in stone bowls
			b:sides(room, 40, function(base)
				b:solid(V3(4, 5, 4), base * CFrame.new(0, 2.5, -8), STONE, M.Slate, { name = "FireBowl", role = "plinth" })
				b:glow((base * CFrame.new(0, 6.4, -8)).Position, 1.8, rgb(255, 160, 70), 40, 1.8, BALL, "flame")
			end)
			-- creepers across the court overhead, leaves on the floor
			for k = 1, 4 do
				b:deco(V3(room.W, 0.8, 0.8), room:cf(0, room.H - r(4, 10), room.D * (k - 0.5) / 4) * CFrame.Angles(0, r(-0.2, 0.2), r(-0.04, 0.04)), VINE, M.Grass, { name = "Creeper", role = "rope_strand" })
			end
			for _ = 1, 5 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(12, room.D - 12), r(3, 5), r(1.6, 2.4), LEAF:Lerp(rgb(140, 120, 50), r()), M.LeafyGrass, 0, r(0, 3))
			end
			b:flat(room, 0, room.D / 2, 14, room.D - 4, dark(STONE, 0.1), M.Slate)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the summit shrine: a stepped platform against the far wall, a doorway of carved stone, two serpent heads
			for k = 0, 2 do
				b:solid(V3(40 - k * 8, 1.6, 10 - k * 2), room:cf(0, 0.8 + k * 1.6, D - 5 + k), dark(STONE, 0.05 * k), M.Slate, { name = "Steps", role = "dais_step" })
			end
			b:solid(V3(14, 18, 3), room:cf(0, 9 + 4.8, D - 1.5), STONE, M.Slate, { name = "ShrineDoor", role = "relief_panel" })
			b:deco(V3(7, 11, 0.4), room:cf(0, 10.6, D - 3.1), rgb(20, 24, 18), M.Slate, { name = "ShrineDark" })
			local eye = b:glow(room:at(0, 22, D - 3.3), 2.2, rgb(255, 200, 80), 56, 2.2, BALL, "ember")
			local _ = eye
			for side = -1, 1, 2 do
				b:solid(V3(6, 6, 9), room:cf(side * 26, 3, D - 4.5), MOSS:Lerp(STONE, 0.5), M.Slate, { name = "SerpentHead", role = "statue_guardian" })
				b:deco(V3(1.4, 1.4, 1.4), room:cf(side * 26 + side * 1.6, 4.6, D - 9.2), rgb(255, 120, 60), M.Neon, { shape = BALL, name = "Eye" })
			end
			K.bossRing(b, room)
		end,
	}
end
