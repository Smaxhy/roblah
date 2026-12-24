--[[
	THE ROAD OF DEAD KINGS (SSS+): one long black road, and either side of it every king there ever
	was, seated, crowned, a sword across the knees. Violet fire in iron bowls, gold gone dark.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local STONE, GOLD, FIRE, CLOTH = rgb(98, 92, 112), rgb(196, 158, 84), rgb(190, 110, 255), rgb(92, 34, 62)
	-- a king on his throne: back, seat, body, head, crown, sword (h: the whole height)
	local function king(b: any, base: CFrame, h: number, k: number, solid: boolean?): BasePart
		local s = h / 20
		local make = if solid then b.solid else b.deco
		local p = make(b, V3(9 * s, h, 2.6 * s), base * CFrame.new(0, h / 2, -1.4 * s), dark(STONE, 0.12), M.Basalt, { name = "ThroneBack", role = "relief_panel", shadow = true })
		make(b, V3(8 * s, 5 * s, 6 * s), base * CFrame.new(0, 2.5 * s, -4.6 * s), STONE, M.Basalt, { name = "ThroneSeat", role = "plinth", shadow = true })
		b:deco(V3(5.4 * s, 7 * s, 3.4 * s), base * CFrame.new(0, 8.4 * s, -4 * s), if k % 3 == 0 then CLOTH else rgb(128, 122, 140), M.Slate, { name = "King", role = false, shadow = true })
		b:deco(V3(2.6 * s, 3 * s, 2.6 * s), base * CFrame.new(0, 13.4 * s, -4.2 * s), rgb(206, 196, 176), M.Limestone, { name = "KingHead", role = "skull" })
		b:deco(V3(1.2 * s, 3.4 * s, 3.4 * s), base * CFrame.new(0, 15.4 * s, -4.2 * s) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "Crown", role = false })
		b:deco(V3(0.7 * s, 11 * s, 0.4 * s), base * CFrame.new(1.6 * s, 6 * s, -7.8 * s) * CFrame.Angles(0.1, 0, 0), rgb(190, 192, 206), M.Metal, { name = "KingSword", role = false })
		return p
	end
	return {
		names = { halls = { "The Kings of Rivers", "The Kings of Ash", "The Child Kings", "The Kings Nobody Buried" }, boss = "The First Throne", ["break"] = "The Usurper's Gap" },
		floor = { rgb(94, 88, 108), M.Basalt },
		wall = { rgb(84, 76, 100), M.Basalt },
		roof = { rgb(42, 36, 56), M.Basalt },
		trim = { GOLD, M.Metal },
		bands = { { 3, 0.6, GOLD, M.Metal }, { -10, 1.6, dark(STONE, 0.2), M.Basalt } },
		light = rgb(216, 180, 255),
		bright = 2.6,
		door = "slab", doorColor = rgb(66, 50, 82), doorMaterial = M.Metal,
		arch = "arch_stone",
		hazard = { id = "graves", name = "Royal graves", shape = "circle", status = "sinking", color = rgb(190, 120, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a sword as tall as the hall, point down in the road
				b:deco(V3(9, 1.6, 2.4), CFrame.new(at + V3(0, room.H * 0.72, 0)), GOLD, M.Metal, { name = "SwordGuard", role = false })
				return b:solid(V3(4.4, room.H, 1.8), CFrame.new(at + V3(0, room.H / 2, 0)), rgb(142, 142, 164), M.Metal, { name = "GreatSword", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a sarcophagus
				b:deco(V3(8, 0.8, 4.6), cf * CFrame.new(0, 4.2, 0), GOLD, M.Metal, { name = "Lid", role = false })
				return b:solid(V3(9, 3.8, 5), cf * CFrame.new(0, 1.9, 0), STONE, M.Basalt, { name = "Sarcophagus", role = "sarcophagus" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 22, function(base, i)
				if (i + room.index) % 4 == 3 then
					b:brazier(base, FIRE, nil, 7, 2)
					b:banner(base, 8, room.H * 0.5, CLOTH, room.H * 0.8, GOLD)
				else
					king(b, base, math.min(room.H - 6, r(17, 25)), i, true)
				end
			end)
			b:ends(room, 30, function(base, i)
				if i % 2 == 0 then
					king(b, base, math.min(room.H - 6, 22), i + 1, true)
				else
					b:brazier(base, FIRE, nil, 6, 1.8)
				end
			end)
			-- the road: a strip of worn red with a gold edge, and gold trodden flat into it
			b:flat(room, 0, room.D / 2, 18, room.D - 6, CLOTH, M.Fabric)
			for side = -1, 1, 2 do
				b:flat(room, side * 9.6, room.D / 2, 0.8, room.D - 6, GOLD, M.Metal)
			end
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W * 0.3, room.W * 0.3), 0, r(20, room.D - 20)), 2.6, GOLD, M.Metal, 0)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a crown on chains, burning
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), dark(GOLD, 0.3), M.Metal, { name = "Chain", role = "chain" })
			b:deco(V3(1.2, 8, 8), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "CrownLamp", role = "candle_ring" })
			return b:deco(V3(3, 3, 3), CFrame.new(at + V3(0, 1.4, 0)), FIRE, M.Neon, { shape = BALL, name = "Light", role = "flame" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the first throne, empty; a stair of crowns up to it; two kings standing guard who never sat again
			local h = math.min(room.H - 2, 46)
			b:solid(V3(26, h, 5), room:cf(0, h / 2, D - 2.6), dark(STONE, 0.1), M.Basalt, { name = "FirstThrone", role = "relief_panel" })
			b:solid(V3(22, 8, 10), room:cf(0, 4, D - 9), STONE, M.Basalt, { name = "FirstSeat", role = "plinth" })
			for side = -1, 1, 2 do
				b:solid(V3(4, 15, 11), room:cf(side * 12, 7.5, D - 9), dark(STONE, 0.05), M.Basalt, { name = "ThroneArm", role = "pier_stone" })
				king(b, room:cf(side * 32, 0, D) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), math.min(room.H - 4, 34), side + 2, true)
				b:brazier(room:cf(side * 20, 0, D - 12) * CFrame.Angles(0, math.pi, 0), FIRE, 0, 9, 2.4)
			end
			b:deco(V3(3, 15, 15), room:cf(0, h * 0.8, D - 6) * CFrame.Angles(0, math.rad(90), 0), GOLD, M.Metal, { shape = CYL, name = "GreatCrown", role = "ring_seal" })
			b:glow(room:at(0, h * 0.8, D - 8), 4, FIRE, 64, 2.6, BALL, "glow_bloom")
			K.bossRing(b, room, 50)
		end,
	}
end
