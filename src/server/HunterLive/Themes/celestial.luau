--[[
	THE CELESTIAL PALACE (S, rare): a palace of white marble and gold above the clouds. Colonnades
	open to a sky of stars at noon, gold leaf on everything, statues of no one in particular,
	braziers of white fire, and below the floor's edges, cloud.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local MARBLE, GOLD, CLOUD, WHITEFIRE = rgb(112, 108, 122), rgb(210, 170, 80), rgb(110, 106, 122), rgb(255, 236, 196)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 40, 30) else rgb(24, 30, 72), if b.red then rgb(220, 120, 90) else rgb(100, 76, 60))
		local r = b.rand
		-- stars at noon, a golden ring of light, cloud below
		for _ = 1, 16 do
			local s = r(1, 2.4)
			b:deco(V3(s, s, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(2, 5), mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(255, 250, 230), M.Neon, { shape = BALL, name = "Star" })
		end
		local ring = b:deco(V3(1, 70, 70), CFrame.new(mid.X, mid.Y - 20, mid.Z - size.Z * 0.35) * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Neon, { shape = CYL, transparency = 0.6, name = "Halo" })
		ring.CastShadow = false
		b:deco(V3(size.X, 2, size.Z), CFrame.new(mid.X, rooms[1].floorY - 60, mid.Z), CLOUD, M.Neon, { transparency = 0.1, name = "CloudSea" })
	end
	return {
		names = { halls = { "The Colonnade", "The Hall of Statues", "The Golden Bridge", "The Starlit Court" }, boss = "The Throne of Light", ["break"] = "The Fallen Colonnade" },
		floor = { rgb(50, 48, 64), M.Marble },
		wall = { rgb(66, 62, 80), M.Marble },
		trim = { rgb(220, 180, 90), M.Metal },
		bands = { { 2, 1.2, GOLD, M.Metal } },
		light = rgb(255, 226, 176),
		bright = 2.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_stone",
		void = { CLOUD, M.Neon, 0.2 },
		islandRock = { rgb(126, 122, 136), M.Marble },
		hazard = { id = "sunlance", name = "Sunlances", shape = "circle", status = "stun", color = rgb(255, 240, 180) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				return b:column(at, room.H, 5, MARBLE, M.Marble, GOLD)
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a fallen gilded capital
				return b:solid(V3(8, 4, 8), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0.3, 0.2), MARBLE, M.Marble, { name = "Capital", role = "capital_block" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- a colonnade down each side, open to the sky between the columns
			b:sides(room, 17, function(base, i)
				b:column((base * CFrame.new(0, 0, -3)).Position, room.H * 0.8, 4, MARBLE, M.Marble, GOLD)
				b:deco(V3(17 * (room.spread or 1), 2.4, 5), base * CFrame.new(0, room.H * 0.8 + 1.2, -3), MARBLE, M.Marble, { name = "Architrave", role = "capital_block" })
				if (i + room.index) % 3 == 0 then
					b:statue(base * CFrame.new(8.5 * (room.spread or 1), 0, 0), 10, MARBLE, M.Marble, 4.5)
				elseif (i + room.index) % 3 == 1 then
					b:brazier(base * CFrame.new(8.5 * (room.spread or 1), 0, 0), WHITEFIRE, 5, 5)
				end
			end)
			b:ends(room, 22, function(base)
				b:statue(base, 14, MARBLE, M.Marble, 4)
			end)
			-- gold inlay in the floor: a long runner and a star at the middle
			b:flat(room, 0, room.D / 2, 10, room.D - 4, GOLD, M.Metal)
			b:flat(room, 0, room.D / 2, 6, room.D - 4, dark(MARBLE, 0.4), M.Marble)
			b:disc(room:at(0, 0, room.D / 2), 26, GOLD, M.Neon, 0.6)
			-- light coming down in columns between the colonnades
			for _ = 1, 2 do
				b:shaft(room:at(r(-room.W / 4, room.W / 4), 0, r(20, room.D - 20)), room.H, r(8, 12), rgb(255, 222, 150), 0)
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the throne of light: a stair of white marble to a seat of gold, a halo of light behind it
			b:solid(V3(40, 1.6, 10), room:cf(0, 0.8, D - 5), MARBLE, M.Marble, { name = "Dais", role = "dais_step" })
			b:solid(V3(28, 1.6, 6.4), room:cf(0, 2.4, D - 3.4), MARBLE, M.Marble, { name = "Dais", role = "dais_step" })
			b:solid(V3(9, 5, 5), room:cf(0, 5.7, D - 3), GOLD, M.Metal, { name = "Throne", role = "throne" })
			b:solid(V3(11, 22, 2), room:cf(0, 14, D - 1.2), GOLD, M.Metal, { name = "Throne", role = "throne_back" })
			local halo = b:deco(V3(0.6, 30, 30), room:cf(0, 20, D - 0.4) * CFrame.Angles(0, math.rad(90), 0), WHITEFIRE, M.Neon, { shape = CYL, transparency = 0.3, name = "Halo", role = "rose_window" })
			b:light(halo, WHITEFIRE, 60, 2.4)
			for side = -1, 1, 2 do
				b:statue(room:cf(side * 24, 0, D) * CFrame.Angles(0, math.pi, 0), 18, MARBLE, M.Marble, 4.5)
				b:brazier(room:cf(side * 34, 0, D) * CFrame.Angles(0, math.pi, 0), WHITEFIRE, 5, 6)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
