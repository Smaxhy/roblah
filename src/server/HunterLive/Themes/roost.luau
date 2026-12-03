--[[
	THE WYVERN ROOST (B-A, morning sky): a canyon wall honeycombed with wyvern nests. Red sandstone
	in banded layers, nest holes in rows up the walls, ledges and perches, clutches of eggs as big
	as a person in nests of whole trees, a bright hot morning sky and the beat of wings.
	(Not the Eyrie: that is a dusk ridge above cloud; this is a canyon at sunrise, climbed.)
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local SAND, BAND, WOOD, EGG = rgb(196, 110, 76), rgb(220, 150, 100), rgb(110, 84, 60), rgb(230, 214, 190)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(110, 20, 20) else rgb(140, 190, 230), if b.red then rgb(180, 60, 40) else rgb(255, 200, 150))
		local r = b.rand
		-- the far canyon walls, banded, and wyverns wheeling high up
		for side = -1, 1, 2 do
			b:deco(V3(30, 140, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 30), rooms[1].floorY + 60, mid.Z), SAND, M.Sandstone, { name = "CanyonWall" })
		end
		for _ = 1, 4 do
			b:deco(V3(12, 0.6, 4), CFrame.new(mid.X + r(-size.X / 3, size.X / 3), mid.Y - r(4, 10), mid.Z + r(-size.Z / 2, size.Z / 2)) * CFrame.Angles(0, r(0, 3), r(-0.3, 0.3)), rgb(60, 40, 40), M.SmoothPlastic, { name = "Wyvern" })
		end
	end
	return {
		names = { halls = { "The Canyon Floor", "The Nest Wall", "The Perch Ledges", "The Hatching Shelf" }, boss = "The Matriarch's Nest", ["break"] = "The Fallen Perch" },
		floor = { rgb(186, 120, 84), M.Sandstone },
		wall = { rgb(180, 100, 70), M.Sandstone },
		trim = { rgb(150, 90, 64), M.Sandstone },
		light = rgb(255, 220, 170),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		void = { rgb(120, 70, 50), M.Sandstone, 0 },
		islandRock = { rgb(170, 96, 66), M.Sandstone },
		hazard = { id = "dive", name = "Dive attacks", shape = "drop", status = "stun", color = rgb(230, 170, 120) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a sandstone stack with a perch on top
				local p = b:solid(V3(8, 26, 8), CFrame.new(at + V3(0, 13, 0)) * CFrame.Angles(0, b.rand(0, 1.5), 0), SAND, M.Sandstone, { name = "Stack", role = "rock_spire" })
				b:deco(V3(10, 1.4, 1.4), CFrame.new(at + V3(0, 27, 0)) * CFrame.Angles(0, b.rand(0, 3), 0), WOOD, M.Wood, { name = "Perch", role = "branch_bare" })
				return p
			end,
			cover = "rock",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the canyon wall: banded sandstone stepping back, nest holes in rows up it
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(room.H * 0.6, room.H + 6) else r(12, 22)
				b:solid(V3(r(12, 15), h, r(4, 6)), base * CFrame.new(r(-1, 1), h / 2 - 1, -2.5), SAND:Lerp(BAND, r()), M.Sandstone, { name = "CanyonRock", role = "rock_mass" })
				if tall then
					b:deco(V3(13, 1.2, 0.6), base * CFrame.new(0, h * 0.4, -5.2), BAND, M.Sandstone, { name = "Band" })
					if (i + room.index) % 2 == 0 then
						b:deco(V3(0.4, 4, 5), base * CFrame.new(r(-3, 3), r(12, h - 4), -5.3) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 26, 22), M.SmoothPlastic, { shape = CYL, name = "NestHole" })
					end
				end
			end)
			-- nests at the foot of the wall, with eggs; bones of what was fed to the young
			b:sides(room, 30, function(base, i)
				local at = base * CFrame.new(r(-3, 3), 0, -7)
				if (i + room.index) % 2 == 0 then
					for k = 0, 1 do
						b:solid(V3(8, 1.2, 1.2), at * CFrame.new(0, 0.6 + k * 0.6, 0) * CFrame.Angles(0, k * 1.4, 0), WOOD, M.Wood, { shadow = false, name = "Nest", role = "stick_bundle" })
					end
					b:deco(V3(3.6, 3.6, 3.6), at * CFrame.new(0, 2.6, 0), EGG, M.SmoothPlastic, { shape = BALL, name = "Egg", role = "egg" })
				else
					b:deco(V3(5, 1.2, 2.4), at * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, r(0, 3), 0), rgb(230, 222, 200), M.SmoothPlastic, { name = "Bones", role = "bone_pile" })
				end
			end)
			-- feathers and shadows of wings on the floor
			for _ = 1, 4 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(14, room.D - 14), r(16, 24), r(4, 6), dark(room.S.floor[1], 0.2), M.Sandstone, 0.3, r(0, 3))
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the matriarch's nest: a nest of whole trees on a shelf against the far wall, three great eggs
			b:solid(V3(34, 4, 10), room:cf(0, 2, D - 5), SAND, M.Sandstone, { name = "Shelf", role = "rock_mass" })
			for k = 0, 4 do
				b:solid(V3(30, 2.2, 2.2), room:cf(0, 4.6 + (k % 3) * 1.1, D - 5) * CFrame.Angles(0, (k - 2) * 0.12, 0), WOOD:Lerp(K.BLACK, (k % 3) * 0.12), M.Wood, { name = "GreatNest", role = "stick_bundle" })
			end
			for k = -1, 1 do
				local s = 6 - math.abs(k)
				local egg = b:solid(V3(s, s, s), room:cf(k * 7, 7 + s * 0.3, D - 5), if k == 0 then rgb(255, 214, 170) else EGG, if k == 0 then M.Neon else M.SmoothPlastic, { shape = BALL, name = "Egg", role = "egg" })
				if k == 0 then
					b:light(egg, rgb(255, 200, 160), 56, 2)
				end
			end
			K.bossRing(b, room, 46)
		end,
	}
end
