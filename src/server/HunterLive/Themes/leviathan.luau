--[[
	THE SWALLOWED SEA (S): the inside of something that swallowed a sea. Ribs like the arches of a
	cathedral, walls of dark flesh with light moving in them, pools the tide comes in by, and ships
	that went down with their lanterns still lit.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local FLESH, RIB, TEAL, WOOD = rgb(142, 72, 84), rgb(222, 206, 180), rgb(90, 226, 210), rgb(104, 82, 62)
	local function hull(b: any, base: CFrame, s: number)
		-- the bow of a ship, standing on its keel
		for side = -1, 1, 2 do
			b:solid(V3(1.4, s, s * 1.5), base * CFrame.new(side * s * 0.3, s * 0.46, 0) * CFrame.Angles(0, side * 0.36, side * 0.26), WOOD, M.WoodPlanks, { name = "Hull", role = false })
		end
		b:deco(V3(1, s * 1.9, 1), base * CFrame.new(0, s * 0.95, s * 0.3) * CFrame.Angles(0.12, 0, 0.1), dark(WOOD, 0.2), M.Wood, { name = "Mast", role = "timber_beam" })
	end
	return {
		names = { halls = { "The Long Throat", "The Tide Room", "The Ship Graveyard", "The Slow Breath" }, boss = "Where the Heart Was", ["break"] = "The Torn Lining" },
		floor = { rgb(124, 78, 82), M.Pebble },
		wall = { FLESH, M.Mud },
		roof = { rgb(74, 34, 48), M.Mud },
		trim = { rgb(176, 104, 108), M.Mud },
		light = rgb(150, 240, 226),
		bright = 2.2,
		door = "web", arch = "arch_organic",
		void = { TEAL, M.Neon, 0.4 }, islandRock = { FLESH, M.Mud },
		hazard = { id = "bile", name = "Rising bile", shape = "circle", status = "burn", color = rgb(190, 240, 90) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a rib come down through the roof
				b:deco(V3(5, room.H * 0.5, 4), CFrame.new(at + V3(1.4, room.H * 0.74, 0)) * CFrame.Angles(0, 0, 0.16), RIB, M.Limestone, { name = "Rib", role = "vault_rib", shadow = true })
				return b:post(at, room.H, 4.6, RIB, M.Limestone, { name = "RibBone", role = "column_round" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				return b:solid(V3(8, 5, 6), cf * CFrame.new(0, 2.3, 0) * CFrame.Angles(0.2, 0, 0.1), WOOD, M.WoodPlanks, { name = "Wreck", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 20, function(base, i)
				-- a rib up the wall, leaning in over the hall; a swelling between it and the next with light in it
				b:solid(V3(4.4, room.H * 0.66, 5), base * CFrame.new(0, room.H * 0.32, -2.4), RIB, M.Limestone, { name = "Rib", role = "vault_rib" })
				b:deco(V3(3.6, room.H * 0.5, 4), base * CFrame.new(0, room.H * 0.78, -8) * CFrame.Angles(-0.7, 0, 0), RIB, M.Limestone, { name = "RibArch", role = "vault_rib" })
				local bay = base * CFrame.new(10 * (room.spread or 1), 0, 0)
				b:deco(V3(12, r(9, 15), 6), bay * CFrame.new(0, r(4, 9), -0.6), FLESH:Lerp(rgb(190, 96, 104), r(0, 0.6)), M.Mud, { shape = BALL, name = "Swell", role = false })
				if i % 2 == 0 then
					b:deco(V3(0.6, room.H * 0.5, 0.4), bay * CFrame.new(r(-2, 2), room.H * 0.4, -3.6) * CFrame.Angles(0, 0, r(-0.3, 0.3)), TEAL, M.Neon, { name = "Vein", role = false, transparency = 0.15 })
				end
			end)
			b:ends(room, 34, function(base, i)
				if i % 2 == 0 then
					hull(b, base * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi / 2, 0), r(9, 11))
				else
					b:mass(base, 14, r(8, 12), 6, FLESH, M.Mud)
				end
			end)
			for _ = 1, 4 do
				b:pool(room:at(r(-room.W / 3, room.W / 3), 0, r(24, room.D - 24)), r(14, 26), rgb(70, 150, 144), M.Glass, 0.25)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a ship's lantern on a line, still lit
			local top = room.floorY + room.H
			b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X, (top + at.Y) / 2, at.Z), RIB, M.Fabric, { name = "Line", role = "rope_strand" })
			b:deco(V3(2.8, 3.6, 2.8), CFrame.new(at), rgb(60, 50, 44), M.Metal, { transparency = 0.4, name = "Lantern", role = "lantern_cage" })
			return b:deco(V3(1.8, 1.8, 1.8), CFrame.new(at), rgb(255, 206, 130), M.Neon, { shape = BALL, name = "Light", role = false })
		end,
		bossGrow = 1,
		boss = function(b: any, room: any)
			local D = room.D
			-- the heart: a great dark mass held up by its own cords, a light beating in it, a wreck either side
			b:deco(V3(32, 38, 20), room:cf(0, room.H * 0.5, D + 1), rgb(150, 44, 66), M.Mud, { shape = BALL, name = "Heart", role = false, shadow = true })
			b:solid(V3(22, 8, 10), room:cf(0, 4, D - 6), FLESH, M.Mud, { name = "HeartBed", role = "rock_mass" })
			for k = -2, 2 do
				b:deco(V3(2.4, room.H * 0.5, 2.4), room:cf(k * 7, room.H * 0.8, D - 8) * CFrame.Angles(0, 0, k * 0.24), rgb(178, 90, 100), M.Mud, { name = "Cord", role = false })
				b:deco(V3(0.8, 16, 0.6), room:cf(k * 4.6, room.H * 0.5, D - 18.2 + math.abs(k) * 1.6) * CFrame.Angles(0, 0, k * 0.3), TEAL, M.Neon, { name = "Vein", role = false })
			end
			b:glow(room:at(0, room.H * 0.5, D - 19), 4, rgb(255, 120, 130), 62, 2.4, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				hull(b, room:cf(side * 38, 0, D - 4) * CFrame.Angles(0, math.pi / 2, 0), 14)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
