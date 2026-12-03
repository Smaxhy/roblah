--[[
	THE CORAL GROTTO (D-B): a sea cave with air in it, somehow. Reefs of coral in every colour
	up the walls, kelp standing in still water, shells, bubbles rising from vents in the sand,
	and a roof that is the sea itself: deep blue, rippling, with light coming down through it.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local CORAL = { rgb(255, 110, 130), rgb(255, 170, 80), rgb(200, 110, 255), rgb(90, 220, 200), rgb(255, 220, 120) }
	local KELP = rgb(70, 130, 70)
	return {
		names = { halls = { "The Reef Wall", "The Kelp Forest", "The Shell Beds", "The Bubbling Sands" }, boss = "The Pearl Chamber", ["break"] = "The Tide Flat" },
		floor = { rgb(206, 192, 150), M.Sand },
		wall = { rgb(110, 120, 130), M.Limestone },
		roof = { rgb(30, 80, 130), M.Glass },
		trim = { rgb(230, 200, 190), M.Limestone },
		light = rgb(120, 230, 255),
		door = "light",
		arch = "arch_organic",
		void = { rgb(20, 70, 110), M.Glass, 0.15 },
		islandRock = { rgb(180, 140, 150), M.Limestone },
		hazard = { id = "coral", name = "Stinging coral", shape = "circle", status = "poison", color = rgb(255, 120, 160) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a pillar of coral, roof to floor, crusted with polyps
				local p = b:post(at, room.H, 7, rgb(220, 150, 150), M.Limestone, { name = "CoralPillar", role = "column_broken" })
				for k = 1, 3 do
					b:deco(V3(2.4, 2.4, 2.4), CFrame.new(at + V3(math.cos(k * 2) * 3.8, k * room.H / 4, math.sin(k * 2) * 3.8)), CORAL[k + 1], M.Neon, { shape = BALL, name = "Polyp" })
				end
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a giant clam, shut
				return b:solid(V3(8, 3.6, 6), cf * CFrame.new(0, 1.8, 0), rgb(200, 190, 210), M.Limestone, { name = "Clam", role = "egg" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- reef up every wall: rock, coral fans on it, a kelp strand or two
			b:allWalls(room, 19, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				b:mass(base, r(10, 13), if tall then r(8, room.H * 0.5) else r(6, 12), r(4, 6), rgb(130, 120, 130):Lerp(rgb(80, 90, 100), r()), M.Limestone)
				local foot = (base * CFrame.new(r(-4, 4), 0, -r(5, 6.5))).Position
				if (i + room.index) % 3 == 0 then
					b:stalks(foot, 2, r(16, room.H * 0.7), 0.6, KELP, M.Grass, "kelp_strand")
				else
					b:coral(foot, r(4, 8), CORAL[(i % #CORAL) + 1], i % 4 == 0)
				end
			end)
			-- shells and sea stars on the sand, vents that bubble
			b:sides(room, 44, function(base, i)
				b:deco(V3(2.6, 0.4, 2.6), base * CFrame.new(r(-4, 4), 0.12, -r(7, 9)) * CFrame.Angles(0, r(0, 3), 0), CORAL[(i + 2) % #CORAL + 1], M.SmoothPlastic, { name = "SeaStar" })
			end)
			for _ = 1, 2 do
				local at = room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20))
				b:disc(at, r(5, 8), rgb(240, 230, 200), M.Sand, 0)
				for k = 1, 2 do
					b:deco(V3(1.2, 1.2, 1.2), CFrame.new(at + V3(r(-1, 1), 14 + k * 5, r(-1, 1))), rgb(210, 245, 255), M.Glass, { shape = BALL, transparency = 0.4, name = "Bubble" })
				end
			end
			-- the sea for a roof: a sheet of moving blue under the stone, light coming down in shafts
			b:deco(V3(room.W, 0.6, room.D), room:cf(0, room.H - 0.6, room.D / 2), rgb(40, 140, 200), M.Neon, { transparency = 0.55, name = "SeaRoof" })
			for _ = 1, 3 do
				b:shaft(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), room.H, r(8, 14), rgb(160, 230, 255), r(-0.12, 0.12))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a jellyfish of light, drifting, its trails down
			b:deco(V3(2.4, 6, 0.3), CFrame.new(at + V3(0, -3.6, 0)), pale(room.S.light, 0.3), M.Neon, { transparency = 0.45, name = "Trail" })
			return b:deco(V3(4.4, 4.4, 4.4), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { shape = BALL, transparency = 0.2, name = "Jelly", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the pearl chamber: a great clam open against the far wall, a pearl of light in it
			b:solid(V3(26, 3, 10), room:cf(0, 1.5, D - 5.5), rgb(200, 190, 210), M.Limestone, { name = "Clam", role = "egg" })
			b:deco(V3(26, 2, 10), room:cf(0, 12, D - 1.4) * CFrame.Angles(math.rad(-75), 0, 0), rgb(220, 205, 230), M.Limestone, { name = "ClamLid" })
			local pearl = b:solid(V3(7, 7, 7), room:cf(0, 6.5, D - 5.5), rgb(255, 250, 240), M.Neon, { shape = BALL, transparency = 0.05, name = "Pearl", role = "egg" })
			b:light(pearl, rgb(200, 240, 255), 60, 2.4)
			for side = -1, 1, 2 do
				b:coral(room:at(side * 20, 0, D - 5), 14, CORAL[side + 3], true)
				b:stalks(room:at(side * 30, 0, D - 5), 4, room.H * 0.7, 0.8, KELP, M.Grass, "kelp_strand", true)
			end
			K.bossRing(b, room)
		end,
	}
end
