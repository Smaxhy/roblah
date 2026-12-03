--[[
	THE STARFALL CRATER (A-S, under a sky packed with stars): a crater where a star came down. Slopes
	of scorched glass and black earth, pieces of the fallen star glowing violet and white in them,
	an aurora that sings faintly, the night sky so full of stars it is bright.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local GLASS, EARTH, STAR, AURORA = rgb(40, 36, 56), rgb(54, 46, 50), rgb(220, 200, 255), rgb(120, 255, 200)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(50, 10, 20) else rgb(14, 12, 34), if b.red then rgb(100, 30, 40) else rgb(40, 30, 80))
		local r = b.rand
		for _ = 1, 26 do
			local s = r(0.8, 2)
			b:deco(V3(s, s, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(2, 5), mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(240, 240, 255), M.Neon, { shape = BALL, name = "Star" })
		end
		for k = 1, 3 do
			b:deco(V3(size.X * 0.7, 0.4, r(10, 20)), CFrame.new(mid.X, mid.Y - 8 - k * 3, mid.Z + (k - 2) * size.Z * 0.25) * CFrame.Angles(0, r(-0.2, 0.2), r(-0.05, 0.05)), if b.red then rgb(255, 120, 120) else AURORA, M.Neon, { transparency = 0.55, name = "Aurora" })
		end
		-- the crater's rim far off
		for side = -1, 1, 2 do
			b:deco(V3(40, 60, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 30), rooms[1].floorY + 20, mid.Z), EARTH, M.Ground, { name = "Rim" })
		end
	end
	return {
		names = { halls = { "The Glass Slope", "The Shard Field", "The Burn", "The Singing Rim" }, boss = "The Impact", ["break"] = "The Scatter" },
		floor = { rgb(60, 54, 70), M.Glass },
		wall = { rgb(56, 48, 54), M.Ground },
		trim = { rgb(80, 70, 90), M.Slate },
		light = rgb(210, 190, 255),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		hazard = { id = "stars", name = "Falling stars", shape = "drop", status = "burn", color = rgb(220, 200, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a shard of the star, standing in the glass
				local p = b:solid(V3(5, 22, 5), CFrame.new(at + V3(0, 11, 0)) * CFrame.Angles(0.1, 0.78, 0.08), pale(STAR, 0.2), M.Glass, { transparency = 0.1, name = "StarShard", role = "meteorite" })
				b:glow(at + V3(0, 6, 0), 1.6, STAR, 40, 1.8, BALL, "glow_bloom")
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(8, 4, 6), cf * CFrame.new(0, 1.8, 0) * CFrame.Angles(0.2, 0, 0.15), GLASS, M.Glass, { name = "Slag", role = "meteorite" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the crater's slopes: black earth and glass heaped against the walls, pieces of star in them
			b:allWalls(room, 16, function(base, i)
				b:mass(base, r(10, 14), r(5, 12), r(4, 7), EARTH:Lerp(GLASS, r()), M.Ground)
				if (i + room.index) % 3 == 0 then
					local at = (base * CFrame.new(r(-3, 3), 0, -r(6, 7))).Position
					b:solid(V3(3, r(5, 9), 3), CFrame.new(at + V3(0, 3, 0)) * CFrame.Angles(r(-0.3, 0.3), r(0, 3), r(-0.3, 0.3)), pale(STAR, 0.1), M.Neon, { transparency = 0.1, name = "StarShard", role = "meteorite" })
					b:light(b:deco(V3(1, 1, 1), CFrame.new(at + V3(0, 6, 0)), STAR, M.Neon, { transparency = 1, name = "Glow" }), STAR, 34, 1.4)
				end
			end)
			-- the glass floor cracked in rays from where it struck, motes drifting up
			local o = room:at(0, 0, room.D * 0.5)
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2 + r(0, 0.4)
				b:flat(room, math.cos(a) * room.W * 0.2, room.D * 0.5 + math.sin(a) * room.D * 0.2, room.W * 0.36, 0.8, pale(STAR, 0.3), M.Neon, 0.4, -a)
			end
			b:disc(o, 20, dark(GLASS, 0.2), M.Glass, 0)
			for _ = 1, 8 do
				b:deco(V3(0.8, 0.8, 0.8), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), r(15, room.H - 2), r(8, room.D - 8)), STAR, M.Neon, { shape = BALL, name = "Mote" })
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the impact: the heart of the fallen star, half buried in the far slope, too bright to look at
			b:solid(V3(26, 8, 9), room:cf(0, 4, D - 4.5), GLASS, M.Glass, { name = "Slag", role = "meteorite" })
			local heart = b:solid(V3(11, 11, 11), room:cf(0, 9, D - 5.5), rgb(250, 240, 255), M.Neon, { shape = BALL, name = "StarHeart", role = "meteorite" })
			b:light(heart, STAR, 60, 2.8)
			for side = -1, 1, 2 do
				b:solid(V3(4, 18, 4), room:cf(side * 18, 9, D - 4) * CFrame.Angles(0, 0, side * 0.3), pale(STAR, 0.2), M.Glass, { transparency = 0.1, name = "StarShard", role = "meteorite" })
			end
			K.bossRing(b, room, 46)
		end,
	}
end
