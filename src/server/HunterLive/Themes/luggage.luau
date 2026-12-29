--[[
	THE LOST LUGGAGE HALL (E-D): a station hall of blue tile and brass, suitcases stacked to the roof,
	umbrellas by the hundred, trolleys, and a board of departures for places that aren't there.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local BRASS, CASES = rgb(200, 156, 84), { rgb(140, 84, 50), rgb(60, 92, 116), rgb(150, 56, 58), rgb(86, 104, 70), rgb(196, 160, 104) }
	local function case(b: any, cf: CFrame, w: number, h: number, d: number, k: number, solid: boolean?): BasePart
		local make = if solid then b.solid else b.deco
		local p = make(b, V3(w, h, d), cf, CASES[k % #CASES + 1], M.Leather, { name = "Suitcase", role = false, shadow = true })
		b:deco(V3(w * 0.12, h + 0.2, d + 0.2), cf * CFrame.new(w * 0.26, 0, 0), dark(CASES[(k + 1) % #CASES + 1], 0.35), M.Leather, { name = "Strap", role = false })
		return p
	end
	return {
		names = { halls = { "Left Items A to F", "The Umbrella Stand", "Platform Nought", "The Sorting Belt" }, boss = "Unclaimed Goods", ["break"] = "The Split Trunk" },
		floor = { rgb(112, 117, 122), M.Pavement },
		wall = { rgb(84, 124, 140), M.CeramicTiles },
		roof = { rgb(62, 76, 88), M.Metal },
		trim = { BRASS, M.Metal },
		bands = { { 6, 0.8, BRASS, M.Metal }, { -8, 1.2, rgb(222, 214, 194), M.CeramicTiles } },
		light = rgb(255, 228, 178),
		bright = 2.2,
		door = "slab", doorColor = rgb(56, 84, 100), doorMaterial = M.Metal,
		arch = "arch_steel",
		hazard = { id = "trolleys", name = "Runaway trolleys", shape = "line", status = "stun", color = rgb(255, 190, 90) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:post(at, room.H, 3.4, BRASS, M.Metal, { name = "Column", role = "column_round" })
				for k = 0, 2 do
					case(b, CFrame.new(at + V3(0, 1.8 + k * 3.4, 0)) * CFrame.Angles(0, k * 0.5, 0), 8 - k, 3.4, 6 - k * 0.6, k + math.floor(math.abs(at.Z)))
				end
				return p
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a trolley, loaded
				case(b, cf * CFrame.new(-1.4, 3.4, 0), 5, 2.8, 4, math.floor(math.abs(cf.Position.X)))
				return b:solid(V3(9, 2, 5), cf * CFrame.new(0, 1, 0), BRASS, M.Metal, { name = "Trolley", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 21 else 14, function(base, i)
				if (i + room.index) % 4 == 3 then
					-- a stand of umbrellas
					b:solid(V3(6, 3, 3), base * CFrame.new(0, 1.5, -3), BRASS, M.Metal, { name = "Stand", role = false })
					for k = -1, 1 do
						b:deco(V3(0.7, 6, 0.7), base * CFrame.new(k * 1.7, 4.4, -3) * CFrame.Angles(0, 0, k * 0.14), CASES[(i + k) % #CASES + 1], M.Fabric, { name = "Umbrella", role = false })
					end
					return
				end
				local h, y = r(3.4, 4.6), 0
				for k = 0, 3 do
					case(b, base * CFrame.new(r(-1, 1), y + h / 2, -4) * CFrame.Angles(0, r(-0.14, 0.14), 0), r(8, 11) - k, h, 6.4 - k * 0.6, i + k, k == 0)
					y += h
				end
			end)
			b:ends(room, 24, function(base, i)
				if i % 2 == 0 then
					-- the board of departures: lit lines of places nobody has been
					b:deco(V3(16, 8, 0.8), base * CFrame.new(0, 17, -0.8), rgb(26, 30, 36), M.SmoothPlastic, { name = "Board", role = false })
					for k = 0, 2 do
						b:deco(V3(r(8, 13), 0.7, 0.2), base * CFrame.new(-1, 19 - k * 2.2, -1.3), rgb(255, 206, 110), M.Neon, { name = "Line", role = false })
					end
				else
					case(b, base * CFrame.new(0, 3, -4), 11, 6, 6, i, true)
				end
			end)
			-- the sorting belt down one side, and the yellow line you wait behind
			b:flat(room, -room.W * 0.24, room.D / 2, 7, room.D - 14, rgb(48, 50, 56), M.DiamondPlate)
			b:flat(room, -room.W * 0.24 + 5, room.D / 2, 0.8, room.D - 14, rgb(240, 200, 70), M.SmoothPlastic)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a station clock, both faces lit, at the wrong time
			local top = room.floorY + room.H
			b:deco(V3(0.6, top - at.Y, 0.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z), BRASS, M.Metal, { name = "Chain", role = "chain" })
			b:deco(V3(1.2, 6, 6), CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { shape = CYL, name = "Clock", role = false })
			return b:deco(V3(1.4, 5, 5), CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 244, 214), M.Neon, { shape = CYL, transparency = 0.1, name = "ClockFace", role = false })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- a trunk as big as a house, its lid up on its hinges, lit from inside, a mountain of cases round it
			b:solid(V3(30, 14, 10), room:cf(0, 7, D - 5.5), CASES[1], M.Leather, { name = "GreatTrunk", role = false })
			b:deco(V3(31, 1.6, 11), room:cf(0, 21, D - 1.4) * CFrame.Angles(math.rad(-68), 0, 0), dark(CASES[1], 0.15), M.Leather, { name = "TrunkLid", role = false })
			for side = -1, 1, 2 do
				b:deco(V3(1.6, 14.4, 10.6), room:cf(side * 9, 7, D - 5.5), BRASS, M.Metal, { name = "TrunkBand", role = false })
				for k = 0, 3 do
					case(b, room:cf(side * (24 + k * 1.6), 2.4 + k * 4.6, D - 6) * CFrame.Angles(0, side * k * 0.12, 0), 13 - k * 1.6, 4.6, 8 - k * 0.6, k + side + 2, k < 2)
				end
			end
			b:glow(room:at(0, 16, D - 5.5), 4, rgb(255, 214, 130), 60, 2.4, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
