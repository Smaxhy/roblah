--[[
	THE DROWNED CITY (C-A, overcast sky): a city half under still green water. Fronts of leaning
	houses with dark windows standing up out of the flood, lamp posts in the water with their
	lamps still lit, rooftops and broken bridges as the only dry ground, fish in the shop windows.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local FRONTS = { rgb(62, 66, 62), rgb(48, 54, 62), rgb(66, 56, 48), rgb(44, 50, 44) }
	local WATER = rgb(16, 46, 44)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(70, 16, 18) else rgb(44, 58, 62), if b.red then rgb(120, 40, 40) else rgb(90, 104, 104))
		local r = b.rand
		-- drowned towers far off, up to their shoulders in the water
		for side = -1, 1, 2 do
			for k = 1, 3 do
				local h = r(40, 80)
				b:deco(V3(r(20, 34), h, r(20, 34)), CFrame.new(mid.X + side * (size.X / 2 - r(20, 50)), rooms[1].floorY + h / 2 - 6, mid.Z + (k - 2) * size.Z * 0.3) * CFrame.Angles(0, 0, side * r(0.02, 0.08)), rgb(70, 84, 84), M.Concrete, { name = "Tower" })
			end
		end
		-- (under the lowest of its rooms: over one a flight down it stood in the hall)
		local low = rooms[1].floorY
		for _, room in rooms do
			low = math.min(low, room.floorY)
		end
		b:deco(V3(size.X, 1, size.Z), CFrame.new(mid.X, low - 3, mid.Z), WATER, M.Glass, { transparency = 0.2, name = "Flood" })
	end
	return {
		names = { halls = { "The Flooded Street", "The Bell Square", "The Drowned Market", "The Leaning Row" }, boss = "The Harbour Gate", ["break"] = "The Broken Quay" },
		floor = { rgb(36, 42, 38), M.Cobblestone },
		wall = { rgb(48, 52, 50), M.Brick },
		trim = { rgb(74, 80, 76), M.Concrete },
		light = rgb(255, 230, 170),
		bright = 3.4,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = rgb(50, 60, 60),
		arch = "arch_stone",
		void = { WATER, M.Glass, 0.15 },
		islandRock = { rgb(76, 80, 72), M.Brick },
		hazard = { id = "undertow", name = "Undertow", shape = "circle", status = "chill", color = rgb(120, 220, 200) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a lamp post standing in the flood, still lit
				local p = b:post(at, 18, 1.4, rgb(40, 46, 46), M.Metal, { name = "Lamp", role = "lamp_post" })
				b:glow(at + V3(0, 19, 0), 1.6, room.S.light, 40, 1.8, nil, "lamp_head")
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a capsized boat
				return b:solid(V3(10, 3.4, 4.6), cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.pi * 0.95), rgb(110, 80, 56), M.WoodPlanks, { name = "Boat", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- house fronts along the sides, leaning, their ground floors under water
			b:sides(room, 22, function(base, i)
				local h = r(24, room.H + 10)
				local face = FRONTS[(i + room.index) % #FRONTS + 1]
				b:solid(V3(20 * (room.spread or 1), h, 4), base * CFrame.new(0, h / 2 - 1, -2) * CFrame.Angles(r(-0.04, 0.04), 0, r(-0.05, 0.05)), face, if i % 2 == 0 then M.Brick else M.Concrete, { name = "HouseFront", role = "ruin_block" })
				for k = 1, 2 do
					b:deco(V3(3.4, 4.4, 0.4), base * CFrame.new((k - 1.5) * 8, 12 + (i % 2) * 6, -4.2), if (i + k) % 3 == 0 then rgb(255, 220, 150) else rgb(30, 50, 56), if (i + k) % 3 == 0 then M.Neon else M.Glass, { name = "Window" })
				end
			end)
			b:ends(room, 22, function(base, i)
				if i % 2 == 0 then
					b:lamppost((base * CFrame.new(0, 0, -5)).Position, 15, rgb(40, 46, 46), room.S.light, "lamp_post")
				else
					b:mass(base, r(8, 12), r(4, 8), r(4, 6), FRONTS[i % #FRONTS + 1], M.Brick)
				end
			end, 22)
			-- the flood over the street (only seen), weed on it, a drowned cart
			if not room.islands then
				b:deco(V3(room.W, 0.14, room.D), room:cf(0, 0.3, room.D / 2), WATER, M.Glass, { transparency = 0.35, name = "Water" })
			end
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(6, 12), rgb(70, 110, 70), M.Grass, 0.3)
			end
			for _ = 1, 3 do
				b:deco(V3(1.2, 0.2, 2.4), room:cf(r(-room.W / 3, room.W / 3), 0.22, r(16, room.D - 16)) * CFrame.Angles(0, r(0, 3), 0), rgb(220, 140, 70), M.SmoothPlastic, { name = "Fish" })
			end
			-- washing lines across the street, high
			for k = 1, 2 do
				b:deco(V3(room.W, 0.2, 0.2), room:cf(0, room.H - r(6, 10), room.D * k / 3), rgb(60, 60, 60), M.Fabric, { name = "Line", role = "rope_strand" })
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the harbour gate: a great arch in the far wall, the sea beyond it, a bell hanging in it
			b:solid(V3(8, 30, 8), room:cf(-16, 15, D - 4), rgb(92, 98, 92), M.Brick, { name = "GatePier", role = "pier_stone" })
			b:solid(V3(8, 30, 8), room:cf(16, 15, D - 4), rgb(92, 98, 92), M.Brick, { name = "GatePier", role = "pier_stone" })
			b:deco(V3(40, 6, 8), room:cf(0, 31, D - 4), rgb(86, 92, 86), M.Brick, { name = "GateArch", role = "capital_block" })
			local sea = b:deco(V3(24, 26, 0.4), room:cf(0, 15, D - 0.4), rgb(80, 170, 170), M.Neon, { transparency = 0.3, name = "Sea" })
			b:light(sea, rgb(140, 230, 220), 60, 2.2)
			b:deco(V3(5, 6, 5), room:cf(0, 24, D - 4), rgb(170, 140, 70), M.Metal, { shape = CYL, name = "Bell", role = "crucible" })
			K.bossRing(b, room)
		end,
	}
end
