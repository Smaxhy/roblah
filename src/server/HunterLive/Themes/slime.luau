--[[
	THE SLIME CAVERNS (E-D): a cave that is mostly slime. Glossy green walls that bulge, blobs of
	goo stuck to everything and lit from inside, drips from the roof, wobbling pools on the floor.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL
	local GOO = { rgb(110, 230, 120), rgb(80, 210, 200), rgb(180, 240, 90) }
	return {
		names = { halls = { "The Wet Gallery", "The Drip", "The Gloop Pools", "The Green Throat" }, boss = "The Jelly Throne", ["break"] = "The Spill" },
		floor = { rgb(60, 96, 70), M.Slate },
		wall = { rgb(70, 120, 84), M.Glass },
		roof = { rgb(36, 66, 48), M.Slate },
		trim = { rgb(46, 84, 58), M.Slate },
		light = rgb(150, 255, 160),
		door = "light",
		-- (its boss is as wide as a house: the great pillars of its room are no thicker than the halls')
		greatPillar = 1,
		arch = "arch_organic",
		hazard = { id = "acid", name = "Acid puddles", shape = "circle", status = "poison", color = rgb(190, 255, 90) },
		pieces = { pillar = "rock", cover = function(b: any, room: any, cf: CFrame): BasePart
			return b:solid(V3(6.4, 6.4, 6.4), cf * CFrame.new(0, 1.8, 0), rgb(90, 200, 120), M.Glass, { shape = BALL, transparency = 0.25, name = "Goo", role = "wax_swell" })
		end },
		dress = function(b: any, room: any)
			local r = b.rand
			local glow = room.S.light
			-- bulging walls of slick rock, goo blobs stuck to them, some lit from within
			b:allWalls(room, 14, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				b:mass(base, r(9, 13), if tall then r(10, room.H * 0.7) else r(8, 16), r(4, 7), rgb(64, 110, 78):Lerp(rgb(30, 60, 44), r()), M.Glass)
				if (i + room.index) % 2 == 0 then
					local s = r(4, 7)
					local blob = b:deco(V3(s, s, s), base * CFrame.new(r(-4, 4), r(2, 12), -r(3.5, 5)), GOO[(i % #GOO) + 1], M.Neon, { shape = BALL, transparency = 0.35, name = "Goo", role = "egg_sac" })
					if i % 4 == 0 then
						b:light(blob, GOO[(i % #GOO) + 1], 30, 1.3)
					end
				end
			end)
			-- slime hanging off the roof in long drips
			for _ = 1, 9 do
				local len = r(5, 13)
				b:deco(V3(1.4, len, 1.4), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), room.H - len / 2, r(8, room.D - 8)), pale(GOO[1], 0.2), M.Glass, { transparency = 0.3, name = "Drip", role = "resin_drop" })
			end
			-- wobbling pools, and the glossy sheen over the whole floor
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(14, 26), GOO[math.floor(r(1, 3.99))], M.Glass, 0.35)
			end
			b:deco(V3(room.W, 0.1, room.D), room:cf(0, 0.3, room.D / 2), glow, M.Neon, { transparency = 0.94, name = "Sheen" })
			-- bubbles rising from the pools along the walls
			b:sides(room, 40, function(base)
				for k = 1, 2 do
					local s = r(1.2, 2.4)
					b:deco(V3(s, s, s), base * CFrame.new(r(-4, 4), r(3, 9) * k, -r(5, 7)), pale(glow, 0.4), M.Glass, { shape = BALL, transparency = 0.5, name = "Bubble" })
				end
			end)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a hanging bulb of glowing goo on a strand of slime
			local top = room.floorY + room.H
			b:deco(V3(1, top - at.Y, 1), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(90, 180, 110), M.Glass, { transparency = 0.3, name = "Strand", role = "resin_stalk" })
			return b:deco(V3(5, 5, 5), CFrame.new(at), pale(room.S.light, 0.1), M.Neon, { shape = BALL, transparency = 0.15, name = "GooBulb", role = "resin_drop" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- a throne of slime: a heap of great blobs against the far wall, lit from inside
			for k = -2, 2 do
				local s = 10 - math.abs(k) * 1.4
				local p = b:solid(V3(s, s, s), room:cf(k * 9, s * 0.4, D - s / 2 - 1), GOO[(k + 3) % #GOO + 1], M.Glass, { shape = BALL, transparency = 0.25, name = "Goo", role = "wax_swell" })
				if k == 0 then
					b:light(p, GOO[1], 56, 2.2)
				end
			end
			b:glow(room:at(0, 18, D - 4), 3, room.S.light, 56, 2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
