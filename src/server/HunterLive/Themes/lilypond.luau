--[[
	THE LILY PONDS (E-D, open sky at dusk): warm shallows, pads as wide as a room, reeds twice your
	height, pink lilies with a light in them, and lights that drift over the water in no hurry.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local PAD, REED, PINK, WATER, MUD = rgb(104, 184, 84), rgb(146, 166, 78), rgb(250, 130, 180), rgb(54, 138, 186), rgb(96, 88, 66)
	local function lily(b: any, at: Vector3, s: number, lit: boolean?)
		for k = 0, 2 do
			b:deco(V3(s, s * 0.5, s * 0.42), CFrame.new(at + V3(0, s * 0.24, 0)) * CFrame.Angles(0, k * math.pi / 3, 0), PINK:Lerp(rgb(255, 240, 246), k * 0.2), M.SmoothPlastic, { shape = BALL, name = "Lily", role = false })
		end
		if lit then
			b:glow(at + V3(0, s * 0.5, 0), s * 0.3, rgb(255, 226, 150), 26, 1.4, BALL, "glow_bloom")
		end
	end
	return {
		names = { halls = { "The Shallows", "The Reed Walk", "The Wide Pads", "Heron's Corner" }, boss = "The Deep End", ["break"] = "The Broken Bank" },
		floor = { rgb(88, 118, 74), M.Ground },
		wall = { rgb(82, 104, 88), M.Slate },
		trim = { MUD, M.Mud },
		light = rgb(255, 226, 190),
		bright = 2.6,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(84, 104, 172), if b.red then rgb(200, 90, 80) else rgb(255, 178, 138), 70)
			K.skyline(b, mid, size, rooms[1].floorY, { far = rgb(150, 122, 158), near = rgb(76, 96, 110), disc = rgb(255, 232, 184), cloud = rgb(255, 206, 178), red = b.red })
			b:deco(V3(size.X, 2, size.Z), CFrame.new(mid.X, rooms[1].floorY - 40, mid.Z), dark(WATER, 0.3), M.SmoothPlastic, { name = "FarWater", role = false })
		end,
		door = "light",
		arch = "arch_organic",
		void = { WATER, M.Neon, 0.45 },
		water = pale(WATER, 0.18),
		islandRock = { PAD, M.Grass },
		hazard = { id = "bubbles", name = "Bursting bubbles", shape = "circle", status = "stun", color = rgb(150, 236, 240) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				-- a lily bud on a stem as thick as a tree
				local p = b:post(at, 16, 2.6, REED, M.Grass, { name = "Stem", role = "mushroom_stem" })
				b:deco(V3(7, 9, 7), CFrame.new(at + V3(0, 18, 0)), PINK, M.SmoothPlastic, { shape = BALL, name = "Bud", role = false, shadow = true })
				return p
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a pad tipped on its edge
				return b:solid(V3(1.6, 9, 9), cf * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0.5), PAD, M.Grass, { shape = CYL, name = "Pad", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:allWalls(room, if room.kind == "break" then 19 else 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				if tall and (i + room.index) % 4 == 1 then
					-- a willow, its leaves hung out over the water
					local at = (base * CFrame.new(0, 0, -4)).Position
					b:post(at, 24, 2.4, rgb(120, 92, 66), M.Wood, { deco = true, name = "Willow", role = "tree_dead" })
					b:deco(V3(15, 9, 15), CFrame.new(at + V3(0, 25, 0)), rgb(150, 190, 96), M.LeafyGrass, { shape = BALL, name = "WillowCrown", role = "foliage_mass" })
				end
				if (i + room.index) % 3 == 0 then
					b:mass(base, r(10, 13), r(4, 8), 5, MUD, M.Mud)
					lily(b, (base * CFrame.new(0, r(4, 8), -4.6)).Position, r(4, 5.5), i % 2 == 0)
				end
				b:stalks((base * CFrame.new(r(-3, 3), 0, -4.5)).Position, if room.kind == "break" then 3 else 4, if tall then r(14, 20) else r(12, 15), 0.9, REED, M.Grass, nil)
			end)
			if not room.islands then
				-- shallow pools with pads in them, a lily on every other one
				for k = 1, 6 do
					local at = room:at((if k % 2 == 0 then 1 else -1) * r(room.W * 0.2, room.W * 0.36), 0, room.D * (k - 0.5) / 6)
					b:pool(at, r(26, 36), WATER, M.SmoothPlastic, 0, rgb(84, 92, 62))
					b:disc(at + V3(r(-5, 5), 0.12, r(-5, 5)), r(9, 13), PAD, M.Grass, 0)
					b:disc(at + V3(r(-9, 9), 0.14, r(-9, 9)), r(5, 8), PAD:Lerp(REED, 0.4), M.Grass, 0)
					b:disc(at + V3(r(-6, 6), 0.2, r(-6, 6)), r(3, 4.4), PINK, M.SmoothPlastic, 0)
				end
			end
		end,
		bossGrow = 1,
		boss = function(b: any, room: any)
			local D = room.D
			-- one enormous lily, open, a light in the middle of it, on a pad that goes up like a stage
			b:solid(V3(2.4, 26, 26), room:cf(0, 0.2, D + 3) * CFrame.Angles(0, 0, math.rad(90)), PAD, M.Grass, { shape = CYL, name = "GreatPad", role = false })
			for k = 0, 4 do
				b:deco(V3(9, 24, 5), room:cf((k - 2) * 7, 11 + (2 - math.abs(k - 2)) * 3, D - 4.5) * CFrame.Angles(0, 0, (2 - k) * 0.42), PINK:Lerp(rgb(255, 240, 246), k % 2 * 0.3), M.SmoothPlastic, { shape = BALL, name = "GreatLily", role = false })
			end
			b:glow(room:at(0, 13, D - 8), 5, rgb(255, 226, 150), 64, 2.6, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				b:stalks(room:at(side * 30, 0, D - 4), 6, 24, 1.2, REED, M.Grass, nil)
			end
			K.bossRing(b, room, 44)
		end,
	}
end
