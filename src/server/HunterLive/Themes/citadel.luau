--[[
	THE FROZEN CITADEL (B-A): a castle built of ice by someone who loved winter. Walls of blue
	ice laid in great blocks, crenellations along their tops, banners frozen stiff on their
	poles, suits of armour standing in frost along the walls, a cold blue fire in iron baskets.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local ICE, BLOCK, BANNER, IRON = rgb(170, 210, 240), rgb(140, 190, 230), rgb(60, 90, 160), rgb(60, 70, 90)
	return {
		names = { halls = { "The Gatehouse", "The Frost Court", "The Hall of Banners", "The Rime Stair" }, boss = "The Throne of Ice", ["break"] = "The Shattered Hall" },
		floor = { rgb(180, 214, 236), M.Ice },
		wall = { rgb(130, 180, 220), M.Ice },
		roof = { rgb(90, 130, 180), M.Glacier },
		trim = { rgb(210, 236, 252), M.Glacier },
		bands = { { 6, 1.6, rgb(200, 230, 250), M.Glacier }, { -4, 2, rgb(200, 230, 250), M.Glacier } },
		light = rgb(160, 210, 255),
		door = "slab",
		doorColor = rgb(170, 210, 240),
		doorMaterial = M.Ice,
		doorTransparency = 0.25,
		arch = "arch_ice",
		hazard = { id = "glyphs", name = "Frost glyphs", shape = "circle", status = "chill", color = rgb(170, 230, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a pillar of laid ice blocks
				local p = b:solid(V3(7, room.H, 7), CFrame.new(at + V3(0, room.H / 2, 0)), BLOCK, M.Ice, { name = "Pillar", role = "pier_stone" })
				b:deco(V3(8.4, 2, 8.4), CFrame.new(at + V3(0, room.H - 3, 0)), pale(ICE, 0.3), M.Glacier, { name = "Pillar", role = "capital_block" })
				return p
			end,
			cover = "icerock",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- buttresses of ice down the walls, a banner frozen stiff between, armour standing guard
			b:sides(room, 20, function(base, i, n, side)
				b:solid(V3(5, room.H, 4), base * CFrame.new(0, room.H / 2, -2), BLOCK, M.Ice, { name = "Buttress", role = "pier_stone" })
				local off = base * CFrame.new(room.D / n / 2, 0, 0)
				local along = room.zNear - off.Position.Z
				if math.abs(along - room.D / 2) < room.D / 2 - 5 and b:freeWall(room, side, along) then
					if (i + room.index) % 2 == 0 then
						b:post((off * CFrame.new(0, 0, -1)).Position, 22, 0.6, IRON, M.Metal, { deco = true, name = "Standard", role = "banner_pole" })
						b:deco(V3(5, 13, 0.4), off * CFrame.new(0, 14, -1.5), BANNER, M.Fabric, { name = "Banner", role = "banner_cloth" })
						b:deco(V3(5.2, 1, 0.5), off * CFrame.new(0, 20.6, -1.6), pale(ICE, 0.4), M.Ice, { name = "Frost" })
					else
						b:solid(V3(3.4, 7, 2.4), off * CFrame.new(0, 3.5, -3), IRON:Lerp(ICE, 0.4), M.Metal, { name = "Armour", role = "statue_guardian" })
						b:deco(V3(2.2, 2.2, 2.2), off * CFrame.new(0, 7.8, -3), pale(IRON, 0.2), M.Metal, { shape = BALL, name = "Helm" })
					end
				end
			end)
			-- crenellations along the walls' tops, blue fire in iron baskets on the end walls
			b:allWalls(room, 11, function(base, i)
				if i % 2 == 0 then
					b:deco(V3(4, 3, 3), base * CFrame.new(0, room.H - 1.5, -1.5), pale(BLOCK, 0.2), M.Ice, { name = "Merlon" })
				end
			end)
			b:ends(room, 24, function(base)
				b:brazier(base, rgb(120, 200, 255), 4, 6)
			end)
			-- the floor: polished ice, a runner of blue, frost glyphs worn faint
			b:flat(room, 0, room.D / 2, 12, room.D - 4, BANNER, M.Fabric)
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(10, 16), pale(ICE, 0.4), M.Neon, 0.75)
			end
			b:deco(V3(room.W, 0.1, room.D), room:cf(0, 0.32, room.D / 2), K.WHITE, M.Neon, { transparency = 0.94, name = "Frost" })
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a chandelier of icicles
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), IRON, M.Metal, { name = "Chain" })
			b:deco(V3(1, 10, 10), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), pale(ICE, 0.2), M.Ice, { shape = CYL, transparency = 0.2, name = "Chandelier", role = "chandelier" })
			return b:deco(V3(1.2, 7, 7), CFrame.new(at + V3(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(room.S.light, 0.3), M.Neon, { shape = CYL, transparency = 0.1, name = "Chandelier", role = "flame_ring" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the throne of ice on its stair, spires of ice behind it, banners either side
			b:solid(V3(36, 1.6, 10), room:cf(0, 0.8, D - 5), pale(BLOCK, 0.1), M.Ice, { name = "Dais", role = "dais_step" })
			b:solid(V3(26, 1.6, 6.4), room:cf(0, 2.4, D - 3.4), pale(BLOCK, 0.2), M.Ice, { name = "Dais", role = "dais_step" })
			b:solid(V3(9, 5, 5), room:cf(0, 5.7, D - 3), pale(ICE, 0.3), M.Ice, { name = "Throne", role = "throne" })
			b:solid(V3(11, 24, 2), room:cf(0, 15, D - 1.2), ICE, M.Ice, { transparency = 0.15, name = "Throne", role = "throne_back" })
			for side = -1, 1, 2 do
				b:solid(V3(3, 32, 3), room:cf(side * 8, 16, D - 1.8), pale(ICE, 0.2), M.Ice, { transparency = 0.15, name = "Throne", role = "throne_spire" })
				b:banner(room:cf(side * 24, 0, D) * CFrame.Angles(0, math.pi, 0), 9, 24, BANNER, room.H - 4, b.accent, 0.6)
			end
			local glass = b:deco(V3(16, room.H - 14, 0.4), room:cf(0, room.H / 2 + 5, D - 0.3), pale(room.S.light, 0.3), M.Neon, { transparency = 0.3, name = "Window" })
			b:light(glass, room.S.light, 60, 2)
			K.bossRing(b, room)
		end,
	}
end
