--[[
	THE BAMBOO GROVE (D-C): bamboo grown so close it makes walls. Pale green stalks in dense
	stands, a path of stepping stones through raked gravel, a still pond with pale fish under
	it, low stone lanterns, mist at knee height, and a green dusk light through the leaves.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STALK, LEAF, STONE = rgb(52, 80, 38), rgb(70, 120, 60), rgb(58, 58, 54)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(60, 14, 18) else rgb(96, 142, 122), if b.red then rgb(110, 40, 40) else rgb(206, 218, 168), 70)
		K.skyline(b, mid, size, rooms[1].floorY, { far = rgb(126, 164, 136), near = rgb(74, 116, 84), disc = rgb(255, 238, 196), cloud = rgb(240, 240, 214), red = b.red })
		local r = b.rand
		-- leaves overhead, so thick the sky is only glimpsed
		for _ = 1, 10 do
			local s = r(40, 70)
			b:deco(V3(s, 6, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(8, 16), mid.Z + r(-size.Z / 2, size.Z / 2)), LEAF:Lerp(K.BLACK, r(0.2, 0.5)), M.LeafyGrass, { transparency = 0.15, name = "Leaves" })
		end
	end
	return {
		names = { halls = { "The Whispering Stand", "The Stone Path", "The Koi Pond", "The Lantern Turn" }, boss = "The Moon-Viewing Clearing", ["break"] = "The Trampled Stand" },
		floor = { rgb(34, 33, 28), M.Pebble },
		wall = { rgb(120, 110, 88), M.Sandstone },
		trim = { rgb(150, 112, 70), M.Wood },
		light = rgb(206, 240, 170),
		bright = 3.1,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_shrine",
		hazard = { id = "spikes", name = "Bamboo spikes", shape = "circle", status = "bleed", color = rgb(170, 220, 110) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:stalks(at, 2, 32, 1.4, STALK, M.Wood, "bamboo_stalk")
				return b:post(at, 34, 3, STALK, M.Wood, { name = "Stalk", role = "bamboo_stalk" })
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a low stone lantern on a plinth
				b:glow((cf * CFrame.new(0, 4.2, 0)).Position, 1.2, rgb(255, 220, 160), 26, 1.2, BALL, "candle")
				return b:solid(V3(4, 3.4, 4), cf * CFrame.new(0, 1.7, 0), STONE, M.Slate, { name = "Lantern", role = "stone_lantern" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- stands of bamboo all round, dense as a wall, some taller than the rest
			b:allWalls(room, 12, function(base, i)
				local foot = (base * CFrame.new(r(-2, 2), 0, -r(1.4, 2.4))).Position
				b:stalks(foot, if i % 2 == 0 then 3 else 2, r(24, room.H * 0.9), r(1, 1.6), STALK:Lerp(rgb(40, 66, 30), r()), M.Wood, "bamboo_stalk", i % 3 == 0)
			end)
			-- leaves overhead in drifts
			for k = 1, 5 do
				local s = r(24, 40)
				b:deco(V3(s, r(3, 6), s * r(0.6, 1)), room:cf(r(-room.W / 2 + 12, room.W / 2 - 12), room.H - r(3, 6), room.D * (k - 0.5) / 5) * CFrame.Angles(0, r(0, 1.5), 0), LEAF:Lerp(K.BLACK, r(0.1, 0.4)), M.LeafyGrass, { name = "Canopy", role = "foliage_mass" })
			end
			-- stepping stones through raked gravel, a still pond to one side
			for k = 1, math.floor(room.D / 13) do
				b:flat(room, r(-1.5, 1.5), k * 13 - 5, r(5, 7), r(4, 6), STONE, M.Slate, 0, r(-0.3, 0.3))
			end
			-- (the gravel raked in long lines either side of the path)
			for _, x in { -12, -16, 12, 16 } do
				b:flat(room, x, room.D / 2, 0.35, room.D - 10, dark(room.S.floor[1], 0.12), M.Pebble)
			end
			local s = if room.index % 2 == 0 then -1 else 1
			local pond = room:at(s * room.W * 0.28, 0, room.D * 0.45)
			b:disc(pond, 26, rgb(40, 80, 80), M.Glass, 0.15)
			for k = 1, 3 do
				b:deco(V3(2.4, 0.3, 1.1), CFrame.new(pond + V3(r(-8, 8), 0.12, r(-8, 8))) * CFrame.Angles(0, r(0, 3), 0), if k % 2 == 0 then rgb(255, 150, 80) else rgb(250, 250, 240), M.SmoothPlastic, { name = "Koi" })
			end
			-- mist at the knee, and green light through the leaves
			b:deco(V3(room.W, 2.6, room.D), room:cf(0, 1.3, room.D / 2), rgb(80, 104, 84), M.SmoothPlastic, { transparency = 0.95, name = "Mist" })
			for _ = 1, 2 do
				b:shaft(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), room.H, r(6, 10), rgb(96, 146, 76), r(-0.1, 0.1))
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the moon-viewing platform: a low deck of wood against the far stand, a round window of light
			b:solid(V3(30, 2, 9), room:cf(0, 1, D - 5), rgb(130, 96, 62), M.WoodPlanks, { name = "Deck", role = "plank_deck" })
			b:deco(V3(1, 22, 22), room:cf(0, 16, D - 0.6) * CFrame.Angles(0, math.rad(90), 0), rgb(120, 92, 60), M.Wood, { shape = CYL, name = "MoonWindow", role = "rose_window" })
			local moon = b:deco(V3(1.2, 18, 18), room:cf(0, 16, D - 0.8) * CFrame.Angles(0, math.rad(90), 0), rgb(240, 245, 220), M.Neon, { shape = CYL, transparency = 0.15, name = "MoonWindow" })
			b:light(moon, rgb(230, 255, 220), 60, 2.2)
			for side = -1, 1, 2 do
				b:stalks(room:at(side * 22, 0, D - 1.4), 3, room.H - 2, 1.6, STALK, M.Wood, "bamboo_stalk", true)
				b:solid(V3(3, 5, 3), room:cf(side * 32, 2.5, D - 5), STONE, M.Slate, { name = "Lantern", role = "stone_lantern" })
				b:glow(room:at(side * 32, 6, D - 5), 1.4, rgb(255, 220, 160), 34, 1.6, BALL, "candle")
			end
			K.bossRing(b, room, 46)
		end,
	}
end
