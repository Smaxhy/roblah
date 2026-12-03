--[[
	THE SALT MIRAGE (C-A, open pale sky): a salt flat that mirrors the sky. White salt crust cracked
	into hexagons, a skin of water on it that mirrors the sky, crystal mounds of salt, bleached
	bones of something huge, heat shimmer, distances that lie, a white sun.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local SALT, CRUST, BONE = rgb(240, 238, 232), rgb(214, 210, 200), rgb(236, 230, 214)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(190, 210, 230), if b.red then rgb(200, 80, 70) else rgb(240, 236, 226))
		local sun = b:deco(V3(1, 30, 30), CFrame.new(mid.X + size.X * 0.2, mid.Y - 6, mid.Z + size.Z * 0.1) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 255, 250), M.Neon, { shape = CYL, name = "Sun" })
		sun.CastShadow = false
		-- mirages on the horizon: floating bands of a lake that isn't there
		for side = -1, 1, 2 do
			b:deco(V3(6, 10, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 30), rooms[1].floorY + 8, mid.Z), rgb(170, 200, 230), M.Neon, { transparency = 0.5, name = "Mirage" })
		end
	end
	return {
		names = { halls = { "The White Crust", "The Mirror Pan", "The Bone Field", "The Shimmer" }, boss = "The Basilisk's Pan", ["break"] = "The Cracked Pan" },
		floor = { rgb(236, 234, 226), M.Salt },
		wall = { rgb(220, 214, 200), M.Salt },
		trim = { rgb(180, 176, 166), M.Limestone },
		light = rgb(255, 252, 240),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		hazard = { id = "brine", name = "Brine pits", shape = "circle", status = "poison", color = rgb(170, 230, 220) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a spire of salt crystal
				return b:solid(V3(6, 24, 6), CFrame.new(at + V3(0, 12, 0)) * CFrame.Angles(0, 0.78, 0), SALT, M.Salt, { name = "SaltSpire", role = "ice_monolith" })
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a bleached rib arching out of the crust
				return b:solid(V3(10, 4, 2.4), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, 0.3), BONE, M.SmoothPlastic, { name = "Rib", role = "tusk" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- mounds of salt crystal against the edges, cubes of it heaped
			b:allWalls(room, 16, function(base, i)
				b:mass(base, r(10, 14), r(4, 10), r(4, 7), SALT:Lerp(CRUST, r()), M.Salt)
				if (i + room.index) % 3 == 0 then
					b:block(base * CFrame.new(r(-3, 3), 0, 0), r(3, 5), pale(SALT, 0.1), M.Glass, "crystal_shard", 7)
				end
			end)
			-- the bones of something huge, ribs arching up out of the salt along one side
			b:sides(room, 34, function(base, i)
				if (i + room.index) % 2 == 0 then
					b:deco(V3(1.6, 22, 1.6), base * CFrame.new(0, 9, -4) * CFrame.Angles(0.45, 0, 0), BONE, M.SmoothPlastic, { name = "Rib", role = "tusk" })
				end
			end)
			-- the mirror: a skin of water over the whole pan, hexagon cracks under it
			b:deco(V3(room.W, 0.12, room.D), room:cf(0, 0.3, room.D / 2), rgb(200, 220, 240), M.Glass, { transparency = 0.55, name = "Mirror" })
			for _ = 1, 7 do
				local at = room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16))
				b:deco(V3(0.1, r(10, 16), r(10, 16)), CFrame.new(at + V3(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), dark(CRUST, 0.15), M.Salt, { shape = CYL, transparency = 0.4, name = "Crack" })
			end
			-- heat shimmer over everything
			b:deco(V3(room.W, 6, room.D), room:cf(0, 3, room.D / 2), rgb(255, 250, 240), M.Glass, { transparency = 0.9, name = "Shimmer" })
			b:sides(room, 44, function(base)
				b:crystals((base * CFrame.new(0, 0, -6)).Position, r(5, 7), rgb(200, 240, 255), 36, false)
			end)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the pan's heart: a skull as big as a house half sunk in the salt against the far edge
			b:solid(V3(26, 12, 9), room:cf(0, 5, D - 4.5), BONE, M.SmoothPlastic, { name = "Skull", role = "skull" })
			b:deco(V3(5, 5, 0.4), room:cf(-6, 7, D - 9.2), rgb(30, 30, 30), M.SmoothPlastic, { name = "Eye" })
			b:deco(V3(5, 5, 0.4), room:cf(6, 7, D - 9.2), rgb(30, 30, 30), M.SmoothPlastic, { name = "Eye" })
			for side = -1, 1, 2 do
				b:deco(V3(2, 30, 2), room:cf(side * 20, 13, D - 4) * CFrame.Angles(0.35, 0, side * 0.2), BONE, M.SmoothPlastic, { name = "Horn", role = "tusk" })
				b:crystals(room:at(side * 32, 0, D - 5), 10, rgb(200, 240, 255), 50, true)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
