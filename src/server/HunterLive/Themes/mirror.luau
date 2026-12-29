--[[
	THE MIRROR HALLS (B-A): halls of mirrors that don't reflect you right. Mirrors in heavy silver
	frames from floor to ceiling down every wall, a black and white checkered floor that goes on
	in every reflection, velvet ropes, candelabra, and in some of the mirrors a figure a step behind.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local SILVER, GLASS, VELVET = rgb(130, 132, 142), rgb(84, 94, 110), rgb(110, 20, 40)
	return {
		names = { halls = { "The Long Reflection", "The Second Room", "The Hall of Faces", "The Wrong Way" }, boss = "The Duchess's Glass", ["break"] = "The Broken Glass" },
		floor = { rgb(56, 54, 62), M.Marble },
		wall = { rgb(44, 40, 54), M.Fabric },
		roof = { rgb(40, 36, 48), M.Marble },
		trim = { rgb(200, 204, 214), M.Metal },
		bands = { { -6, 1.2, SILVER, M.Metal } },
		light = rgb(230, 230, 255),
		door = "slab",
		doorColor = rgb(180, 190, 204),
		doorMaterial = M.Glass,
		arch = "arch_stone",
		hazard = { id = "beams", name = "Reflected beams", shape = "line", status = "weaken", color = rgb(220, 220, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a column clad in mirror
				return b:solid(V3(5, room.H, 5), CFrame.new(at + V3(0, room.H / 2, 0)) * CFrame.Angles(0, 0.78, 0), GLASS, M.Glass, { name = "MirrorColumn", role = "pillar_marble" })
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a free-standing dressing mirror
				return b:solid(V3(6, 8, 1.2), cf * CFrame.new(0, 4, 0), GLASS, M.Glass, { name = "Mirror", role = "mirror_frame" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- mirrors from floor to ceiling down the walls, each in its frame, a figure in some
			b:sides(room, 14, function(base, i)
				local h = room.H * 0.62
				b:frame(base, 10, h, h / 2 + 2, SILVER, GLASS, { glass = true, role = "mirror_frame" })
				if (i + room.index) % 5 == 0 then
					b:deco(V3(2.4, 7, 0.2), base * CFrame.new(r(-2, 2), 5.6, -1.2), rgb(30, 26, 40), M.SmoothPlastic, { transparency = 0.4, name = "Figure" })
				end
			end)
			b:ends(room, 18, function(base, i)
				if i % 2 == 0 then
					b:frame(base, 9, 14, 10, SILVER, GLASS, { glass = true, role = "mirror_frame" })
				else
					b:post((base * CFrame.new(0, 0, -2.6)).Position, 7, 0.8, SILVER, M.Metal, { name = "Candelabra", role = "banner_pole" })
					for k = -1, 1 do
						b:glow((base * CFrame.new(k * 1.2, 7.8, -2.6)).Position, 0.6, rgb(255, 240, 210), 24, 1.1, nil, "candle")
					end
				end
			end)
			-- velvet ropes on posts along the walls, keeping you off the glass
			b:sides(room, 28, function(base)
				b:post((base * CFrame.new(0, 0, -7)).Position, 3.4, 0.6, SILVER, M.Metal, { deco = true, name = "RopePost", role = "cordon_post" })
				b:deco(V3(0.4, 0.4, 28 * (room.spread or 1) * 0.9), base * CFrame.new(0, 3, -7) * CFrame.Angles(0, math.rad(90), 0), VELVET, M.Fabric, { name = "Rope", role = "cordon_belt" })
			end)
			-- the checkered floor (wide squares), and a gleam of reflection over all of it
			local s = 16
			for k = 0, math.floor((room.D - 8) / s) - 1 do
				for j = -2, 1 do
					if (k + j) % 2 == 0 then
						b:flat(room, (j + 0.5) * s, 4 + (k + 0.5) * s, s, s, rgb(22, 20, 28), M.Marble)
					end
				end
			end
			b:deco(V3(room.W, 0.1, room.D), room:cf(0, 0.32, room.D / 2), rgb(40, 40, 56), M.Glass, { transparency = 0.75, name = "Gleam" })
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a crystal chandelier
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), SILVER, M.Metal, { name = "Chain" })
			return b:deco(V3(1.4, 8, 8), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), pale(room.S.light, 0.2), M.Neon, { shape = CYL, transparency = 0.1, name = "Chandelier", role = "chandelier" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the duchess's glass: a great mirror in a frame of silver leaves, two more angled either side
			b:frame(room:cf(0, 0, D) * CFrame.Angles(0, math.pi, 0), 20, 28, 16, SILVER, GLASS, { glass = true, role = "mirror_frame" })
			local glow = b:deco(V3(16, 24, 0.2), room:cf(0, 16, D - 1.2), rgb(220, 220, 255), M.Neon, { transparency = 0.7, name = "Shimmer" })
			b:light(glow, rgb(220, 220, 255), 60, 2)
			for side = -1, 1, 2 do
				b:solid(V3(12, 20, 1.4), room:cf(side * 22, 10, D - 4) * CFrame.Angles(0, side * 0.5, 0), GLASS, M.Glass, { name = "Mirror", role = "mirror_frame" })
				b:glow(room:at(side * 34, 8, D - 3), 1.4, rgb(255, 240, 210), 40, 1.6, BALL, "candle")
			end
			K.bossRing(b, room)
		end,
	}
end
