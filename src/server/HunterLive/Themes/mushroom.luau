--[[
	THE MYCELIUM WOOD (E-C): a forest of mushrooms taller than houses, under a roof of caps. Stems
	like towers along the walls, caps glowing violet and blue overhead, shelf fungus up the
	stems, a floor of soft violet moss threaded with glowing mycelium, spores drifting.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local CAPS = { rgb(170, 90, 230), rgb(80, 170, 255), rgb(230, 110, 190), rgb(110, 230, 210) }
	local STEM = rgb(226, 214, 200)
	return {
		names = { halls = { "The Stem Hall", "The Spore Glade", "The Gill Gallery", "The Ring of Caps" }, boss = "The Mother Ring", ["break"] = "The Fallen Cap" },
		floor = { rgb(78, 58, 96), M.Grass },
		wall = { rgb(58, 44, 70), M.Ground },
		roof = { rgb(34, 24, 48), M.Ground },
		trim = { rgb(200, 186, 170), M.SmoothPlastic },
		light = rgb(190, 150, 255),
		door = "light",
		arch = "arch_organic",
		hazard = { id = "spores", name = "Spore clouds", shape = "circle", status = "poison", color = rgb(210, 140, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:post(at, room.H, 7, STEM, M.SmoothPlastic, { name = "Stem", role = "mushroom_stem" })
				b:deco(V3(3, 18, 18), CFrame.new(at + V3(0, room.H - 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), CAPS[math.floor(math.abs(at.Z)) % #CAPS + 1], M.SmoothPlastic, { shape = CYL, name = "Cap", role = "mushroom_cap" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				local p = b:post(cf.Position, 3.6, 2.4, STEM, M.SmoothPlastic, { name = "Puffball", role = "mushroom_stem" })
				b:deco(V3(2.4, 8, 8), CFrame.new(cf.Position + V3(0, 4.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), CAPS[2], M.SmoothPlastic, { shape = CYL, name = "Cap", role = "mushroom_cap" })
				return p
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- great stems all round, each with its cap spread overhead and fungus up its side
			b:allWalls(room, 17, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local at = (base * CFrame.new(r(-1.5, 1.5), 0, -r(4.5, 6))).Position
				if tall and (i + room.index) % 2 == 0 then
					local h = r(room.H * 0.55, room.H * 0.85)
					b:mushroom(at, h, r(16, 24), STEM:Lerp(rgb(200, 180, 210), r()), CAPS[(i % #CAPS) + 1], i % 4 == 0, { solid = true })
					b:deco(V3(1, 5, 5), CFrame.new(at + V3(0, h * 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(CAPS[(i + 1) % #CAPS + 1], 0.3), M.SmoothPlastic, { shape = CYL, name = "Shelf", role = "mushroom_cap" })
				else
					-- a clump of little glowing ones at the foot of the wall
					for k = 0, 1 do
						b:mushroom(at + V3(k * 3 - 1.5, 0, k * 1.4), r(2, 4.5), r(2.6, 4.4), STEM, CAPS[(i + k) % #CAPS + 1], k == 0)
					end
				end
			end)
			-- mycelium threads glowing across the moss, and the roof's gills
			for _ = 1, 5 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(16, room.D - 16), r(20, 40), 0.5, pale(room.S.light, 0.2), M.Neon, 0.35, r(0, 3))
			end
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(12, 22), rgb(110, 80, 130), M.LeafyGrass, 0)
			end
			for k = 1, 4 do
				local s = r(26, 40)
				b:deco(V3(3, s, s), room:cf(r(-room.W / 4, room.W / 4), room.H - 2, room.D * (k - 0.5) / 4) * CFrame.Angles(0, 0, math.rad(90)), dark(CAPS[(k % #CAPS) + 1], 0.35), M.SmoothPlastic, { shape = CYL, name = "RoofCap", role = "mushroom_cap" })
			end
			-- spores drifting in the shafts of light
			for _ = 1, 2 do
				b:shaft(room:at(r(-room.W / 4, room.W / 4), 0, r(24, room.D - 24)), room.H, r(8, 12), pale(CAPS[1], 0.4), r(-0.1, 0.1))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a glowing cap growing down from the roof
			local top = room.floorY + room.H
			b:deco(V3(1.4, top - at.Y, 1.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), STEM, M.SmoothPlastic, { name = "Stalk", role = "mushroom_stem" })
			return b:deco(V3(2, 7, 7), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), CAPS[math.floor(b.rand(1, 4.99))], M.Neon, { shape = CYL, transparency = 0.05, name = "GlowCap", role = "mushroom_cap" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the mother ring: a ring of great mushrooms round the far end, the tallest in the middle
			for k = -3, 3 do
				local h = (room.H - 8) * (1 - math.abs(k) * 0.12)
				local at = room:at(k * 8, 0, D - 5 - math.abs(k) * 0.6)
				b:post(at, h, 3.4, STEM, M.SmoothPlastic, { name = "Stem", role = "mushroom_stem" })
				b:deco(V3(2.6, 13 - math.abs(k), 13 - math.abs(k)), CFrame.new(at + V3(0, h, 0)) * CFrame.Angles(0, 0, math.rad(90)), CAPS[(k + 4) % #CAPS + 1], M.Neon, { shape = CYL, transparency = 0.05, name = "Cap", role = "mushroom_cap" })
			end
			b:glow(room:at(0, 12, D - 6), 3, rgb(220, 160, 255), 60, 2.2, BALL, "glow_bloom")
			b:disc(room:at(0, 0, D - 14), 34, pale(room.S.light, 0.2), M.Neon, 0.55)
			K.bossRing(b, room)
		end,
	}
end
