--[[
	THE UPTURNED CITY (S): you walk on the underside of the sky. Streets hang over you: houses with
	their windows lit, lamp posts growing down, a tram on its rails, trees with their crowns below them.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local BRICK, LAMP, SKY = { rgb(150, 98, 84), rgb(110, 116, 136), rgb(170, 146, 116) }, rgb(255, 214, 140), rgb(92, 104, 158)
	local flip = CFrame.Angles(math.pi, 0, 0)
	-- a house hanging by its own street, windows lit
	local function house(b: any, base: CFrame, top: number, w: number, h: number, d: number, k: number)
		b:deco(V3(w, h, d), base * CFrame.new(0, top - h / 2, -d / 2), BRICK[k % 3 + 1], M.Brick, { name = "HungHouse", role = false, shadow = true })
		b:deco(V3(w + 1.4, 2.4, d + 1.4), base * CFrame.new(0, top - h - 1.2, -d / 2), dark(BRICK[(k + 1) % 3 + 1], 0.35), M.Slate, { name = "HungRoof", role = false })
		for j = -1, 1, 2 do
			b:deco(V3(w * 0.2, h * 0.24, 0.3), base * CFrame.new(j * w * 0.24, top - h * (0.4 + (k + j) % 2 * 0.24), -d - 0.1), LAMP, M.Neon, { name = "LitWindow", role = false, transparency = 0.1 })
		end
	end
	return {
		names = { halls = { "Under the High Street", "The Hanging Square", "The Tram Line", "The Market Ceiling" }, boss = "The Town Hall, Inverted", ["break"] = "Where the Ground Was" },
		floor = { rgb(86, 98, 142), M.Slate },
		wall = { rgb(74, 80, 116), M.Concrete },
		roof = { rgb(88, 90, 98), M.Asphalt },
		trim = { rgb(196, 170, 120), M.Metal },
		bands = { { -3, 1.2, rgb(150, 146, 136), M.Pavement } },
		light = rgb(255, 224, 170),
		bright = 2.4,
		door = "slab", doorColor = rgb(80, 60, 90), doorMaterial = M.Wood,
		arch = "arch_stone",
		hazard = { id = "masonry", name = "Falling masonry", shape = "drop", status = "stun", color = rgb(220, 180, 150) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a chimney stack that grew all the way to the floor
				return b:solid(V3(6, room.H, 6), CFrame.new(at + V3(0, room.H / 2, 0)), BRICK[math.floor(math.abs(at.X)) % 3 + 1], M.Brick, { name = "Chimney", role = "pier_stone" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a piece of somebody's roof, where it landed
				return b:solid(V3(9, 5, 5), cf * CFrame.new(0, 1.8, 0) * CFrame.Angles(0.5, 0, 0.1), BRICK[1], M.Brick, { name = "Masonry", role = "ruin_block" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 19, function(base, i)
				house(b, base, room.H, r(13, 17) * math.min(room.spread or 1, 1.15), room.H * r(0.3, 0.5), r(7, 11), i + room.index)
				if i % 2 == 0 then
					b:solid(V3(9, r(4, 8), 4), base * CFrame.new(0, 2.4, -2), SKY, M.Slate, { name = "Cloudbank", role = "rock_mass" })
				end
			end)
			b:ends(room, 26, function(base, i)
				house(b, base, room.H, 16, room.H * r(0.26, 0.4), 7, i)
			end)
			-- a road overhead with its white line, a tree growing down, stars set in the floor
			b:deco(V3(18, 0.6, room.D - 6), room:cf(0, room.H - 0.4, room.D / 2), rgb(66, 68, 76), M.Asphalt, { name = "HungRoad", role = false })
			for k = 1, math.floor(room.D / 26) do
				b:deco(V3(0.8, 0.3, 9), room:cf(0, room.H - 0.9, k * 24), rgb(236, 230, 214), M.SmoothPlastic, { name = "RoadLine", role = false })
			end
			for _ = 1, 2 do
				local at = room:cf(r(-room.W * 0.3, room.W * 0.3), room.H, r(24, room.D - 24))
				b:deco(V3(1.6, 9, 1.6), at * CFrame.new(0, -4.5, 0), rgb(96, 74, 56), M.Wood, { name = "HungTrunk", role = "tree_dead" })
				b:deco(V3(10, 8, 10), at * CFrame.new(0, -11, 0), rgb(86, 124, 84), M.LeafyGrass, { shape = BALL, name = "HungCrown", role = "foliage_mass" })
			end
			for _ = 1, 7 do
				b:disc(room:at(r(-room.W * 0.42, room.W * 0.42), 0, r(16, room.D - 16)), r(0.8, 2.2), rgb(236, 236, 255), M.Neon, 0.1)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a street lamp, growing down
			local top = room.floorY + room.H
			b:deco(V3(0.8, top - at.Y, 0.8), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(50, 54, 62), M.Metal, { name = "HungLamp", role = "banner_pole" })
			return b:deco(V3(2.6, 3, 2.6), CFrame.new(at) * flip, LAMP, M.Neon, { name = "LampHead", role = "lamp_head" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the town hall, upside down: a clock tower that points at the floor, its face lit, columns either side
			b:solid(V3(26, room.H * 0.3, 10), room:cf(0, room.H * 0.85, D - 5), BRICK[3], M.Limestone, { name = "TownHall", role = false })
			b:solid(V3(13, room.H * 0.5, 9), room:cf(0, room.H * 0.48, D - 5), BRICK[3], M.Limestone, { name = "ClockTower", role = false })
			b:deco(V3(9, 7, 8), room:cf(0, room.H * 0.2, D - 5), dark(BRICK[1], 0.2), M.Slate, { name = "TowerCap", role = false })
			b:deco(V3(0.8, 9, 9), room:cf(0, room.H * 0.44, D - 9.8) * CFrame.Angles(0, math.rad(90), 0), LAMP, M.Neon, { shape = CYL, name = "ClockFace", role = false })
			b:glow(room:at(0, room.H * 0.44, D - 12), 1.6, LAMP, 62, 2.4, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				house(b, room:cf(side * 28, 0, D) * CFrame.Angles(0, math.pi, 0), room.H, 18, room.H * 0.56, 9, side + 2)
				b:solid(V3(4, room.H * 0.7, 4), room:cf(side * 15, room.H * 0.35, D - 6), rgb(206, 196, 176), M.Limestone, { name = "Column", role = "column_round" })
			end
			K.bossRing(b, room, 46)
		end,
	}
end
