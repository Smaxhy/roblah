--[[
	THE STILL SEA (S+, open sky at night): black water you can walk on, the stars above it and the same
	stars below, ships that stopped where they stood, and a pale light rising underneath.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local SEA, PALE, WOOD, SAIL = rgb(58, 74, 122), rgb(206, 224, 255), rgb(96, 84, 86), rgb(188, 192, 214)
	local function ship(b: any, base: CFrame, s: number, solid: boolean?)
		local make = if solid then b.solid else b.deco
		for side = -1, 1, 2 do
			make(b, V3(s * 0.12, s * 0.5, s * 1.4), base * CFrame.new(side * s * 0.24, s * 0.22, 0) * CFrame.Angles(0, 0, side * 0.3), WOOD, M.WoodPlanks, { name = "ShipSide", role = false, shadow = true })
		end
		b:deco(V3(s * 0.4, s * 0.1, s * 1.2), base * CFrame.new(0, s * 0.34, 0), dark(WOOD, 0.2), M.WoodPlanks, { name = "Deck", role = false })
		b:deco(V3(s * 0.07, s * 1.6, s * 0.07), base * CFrame.new(0, s * 1.1, 0) * CFrame.Angles(0, 0, 0.06), WOOD, M.Wood, { name = "Mast", role = "timber_beam" })
		b:deco(V3(s * 0.9, s * 0.9, 0.3), base * CFrame.new(s * 0.05, s * 1.2, 0.4), SAIL, M.Fabric, { name = "Sail", role = false, transparency = 0.08 })
	end
	return {
		names = { halls = { "The Black Shallows", "The Fleet That Stopped", "Between the Stars", "The Long Reflection" }, boss = "The Moon's Grave", ["break"] = "The First Ripple" },
		floor = { SEA, M.SmoothPlastic },
		wall = { rgb(66, 74, 104), M.Basalt },
		trim = { rgb(120, 134, 176), M.Basalt },
		light = PALE,
		bright = 3.2,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, if b.red then rgb(110, 26, 36) else rgb(20, 26, 58), if b.red then rgb(190, 80, 80) else rgb(66, 82, 140))
			local r = b.rand
			for _ = 1, 12 do
				local s = r(1.4, 3.4)
				b:deco(V3(s, s, s), CFrame.new(mid.X + r(-0.46, 0.46) * size.X, rooms[1].floorY + r(130, 210), mid.Z + r(-0.46, 0.46) * size.Z), rgb(240, 244, 255), M.Neon, { shape = BALL, name = "Star", role = false })
			end
		end,
		door = "light", arch = "arch_stone",
		void = { rgb(40, 60, 130), M.Neon, 0.3 }, islandRock = { rgb(74, 90, 140), M.Basalt },
		hazard = { id = "underneath", name = "Something under the water", shape = "circle", status = "sinking", color = rgb(190, 216, 255) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				-- a mast standing straight up out of the water
				b:deco(V3(10, 0.9, 0.9), CFrame.new(at + V3(0, 18, 0)), WOOD, M.Wood, { name = "Yard", role = "timber_beam" })
				b:deco(V3(9, 9, 0.3), CFrame.new(at + V3(0, 13, 0.5)), SAIL, M.Fabric, { name = "Sail", role = false })
				return b:post(at, 24, 2, WOOD, M.Wood, { name = "Mast", role = "timber_beam" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- an upturned boat
				return b:solid(V3(10, 5, 5), cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(0.5, 0, 0), WOOD, M.WoodPlanks, { name = "Boat", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:allWalls(room, 24, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				if tall and (i + room.index) % 3 == 0 then
					ship(b, base * CFrame.new(0, 0, -4.5) * CFrame.Angles(0, math.pi / 2 + r(-0.12, 0.12), 0), r(13, 16), true)
				else
					b:mass(base, if tall then r(13, 18) else r(9, 11), r(5, 14), 6, rgb(72, 80, 112), M.Basalt)
				end
			end)
			if not room.islands then
				-- the stars below, and rings on the water that never got any wider
				for k = 1, 12 do
					b:disc(room:at(r(-room.W * 0.44, room.W * 0.44), 0, r(12, room.D - 12)), if k % 4 == 0 then 2.4 else r(0.7, 1.5), PALE, M.Neon, 0)
				end
				for _ = 1, 3 do
					local at = room:at(r(-room.W * 0.32, room.W * 0.32), 0, r(24, room.D - 24))
					local s = r(16, 26)
					b:disc(at, s, rgb(120, 142, 200), M.Glass, 0.45)
					b:disc(at, s * 0.8, SEA, M.SmoothPlastic, 0)
				end
			end
		end,
		bossGrow = 1,
		boss = function(b: any, room: any)
			local D = room.D
			-- the moon, half out of the water, cracked, with the fleet turned toward it
			b:deco(V3(44, 44, 20), room:cf(0, 11, D), PALE, M.Limestone, { shape = BALL, name = "SunkMoon", role = false, shadow = true })
			for k = -2, 2 do
				b:deco(V3(9, 7, 1.4), room:cf(k * 8, 16 + (k * k) % 3 * 5, D - 9.4 + math.abs(k) * 1.4) * CFrame.Angles(0, -k * 0.34, 0), rgb(160, 180, 224), M.Limestone, { shape = BALL, name = "Crater", role = false })
			end
			b:glow(room:at(0, 34, D - 12), 4, PALE, 64, 2.8, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				ship(b, room:cf(side * 42, 0, D - 5) * CFrame.Angles(0, math.pi / 2, 0), 18, true)
				b:solid(V3(16, 9, 9), room:cf(side * 22, 3, D - 6), rgb(72, 80, 112), M.Basalt, { name = "Rock", role = "rock_mass" })
			end
			K.bossRing(b, room, 50)
		end,
	}
end
