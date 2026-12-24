--[[
	THE WORLD'S SPINE (S+, open sky): a road along a backbone. Vertebrae the size of houses underfoot
	and in rows down either side, ribs over it like a ruined nave, red dust, and a sky like old blood.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local BONE, OLD, RED = rgb(226, 212, 184), rgb(186, 164, 134), rgb(255, 96, 70)
	-- a vertebra: a drum of bone and three wings
	local function vertebra(b: any, cf: CFrame, s: number, solid: boolean?): BasePart
		local make = if solid then b.solid else b.deco
		local p = make(b, V3(s * 0.9, s, s), cf * CFrame.new(0, s * 0.5, 0), BONE, M.Limestone, { shape = CYL, name = "Vertebra", role = "column_drum", shadow = true })
		b:deco(V3(s * 0.4, s * 1.1, s * 0.3), cf * CFrame.new(0, s * 1.3, 0) * CFrame.Angles(0.2, 0, 0), OLD, M.Limestone, { name = "BoneWing", role = "tusk" })
		for side = -1, 1, 2 do
			b:deco(V3(s * 0.3, s * 0.9, s * 0.3), cf * CFrame.new(0, s * 0.8, side * s * 0.7) * CFrame.Angles(side * 1, 0, 0), OLD, M.Limestone, { name = "BoneWing", role = "tusk" })
		end
		return p
	end
	return {
		names = { halls = { "The Lowest Bone", "The Marrow Road", "The Broken Rib", "The Long Neck" }, boss = "The Skull", ["break"] = "The Cracked Bone" },
		floor = { rgb(144, 126, 103), M.Limestone },
		wall = { rgb(134, 104, 92), M.Rock },
		trim = { OLD, M.Limestone },
		light = rgb(255, 210, 180),
		bright = 3,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, rgb(88, 26, 34), rgb(206, 96, 66))
			-- the rest of it, far off: ribs against the sky
			for k = 1, 5 do
				local side = if k % 2 == 0 then 1 else -1
				b:deco(V3(14, 190, 16), CFrame.new(mid.X + side * (size.X / 2 - 40), rooms[1].floorY + 50, mid.Z + (k - 3) * size.Z * 0.18) * CFrame.Angles(0, 0, side * 0.42), rgb(150, 104, 92), M.Limestone, { name = "FarRib", role = "tusk" })
			end
		end,
		door = "slab", doorColor = OLD, doorMaterial = M.Limestone,
		arch = "arch_rock",
		void = { rgb(200, 70, 50), M.Neon, 0.4 }, islandRock = { BONE, M.Limestone },
		hazard = { id = "bonespurs", name = "Bone spurs", shape = "circle", status = "bleed", color = rgb(255, 214, 180) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				for k = 0, 2 do
					b:deco(V3(6.6 - k, 5.6, 6.6 - k), CFrame.new(at + V3(0, 3 + k * 7, 0)) * CFrame.Angles(0, k * 0.8, 0), if k % 2 == 0 then BONE else OLD, M.Limestone, { name = "Vertebra", role = "column_drum", shadow = true })
				end
				return b:post(at, 24, 4.4, OLD, M.Limestone, { name = "Bone", role = "column_round" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				return vertebra(b, cf, 5.6, true)
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 21, function(base, i)
				if i % 2 == 0 then
					-- a rib out of the ground, curling in over the road
					for k = 0, 2 do
						b:deco(V3(4.4 - k * 0.9, 17, 4.4 - k * 0.9), base * CFrame.new(0, 8 + k * 13, -3 - k * k * 4) * CFrame.Angles(-0.2 - k * 0.42, 0, 0), BONE:Lerp(OLD, k * 0.3), M.Limestone, { name = "GreatRib", role = "tusk", shadow = true })
					end
				else
					vertebra(b, base * CFrame.new(0, 0, -6) * CFrame.Angles(0, r(-0.5, 0.5), 0), r(7, 10), true)
				end
			end)
			b:ends(room, 24, function(base, i)
				b:mass(base, r(13, 17), r(10, 18), 6, if i % 2 == 0 then rgb(134, 104, 92) else OLD, M.Rock)
			end)
			-- the seams between the bones, and light coming up through a few of them
			for k = 1, math.floor(room.D / 30) do
				b:flat(room, 0, k * 28, room.W * 0.8, 1.6, if k % 3 == 0 then RED else rgb(120, 92, 78), if k % 3 == 0 then M.Neon else M.Rock, if k % 3 == 0 then 0.35 else 0)
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the skull, half sunk: a brow like a cliff, two eyes with something lit in them, a row of teeth
			b:solid(V3(52, 24, 12), room:cf(0, 24, D - 5), BONE, M.Limestone, { name = "Skull", role = "rock_mass" })
			b:solid(V3(60, 7, 15), room:cf(0, 34, D - 7) * CFrame.Angles(0.16, 0, 0), OLD, M.Limestone, { name = "Brow", role = "rock_mass" })
			for side = -1, 1, 2 do
				b:deco(V3(15, 11, 2), room:cf(side * 13, 26, D - 11.4) * CFrame.Angles(0, 0, -side * 0.16), rgb(38, 16, 18), M.Slate, { name = "Eye", role = false })
				b:glow(room:at(side * 13, 26, D - 13), 4, RED, 60, 2.4, BALL, "glow_bloom")
				b:solid(V3(9, 26, 9), room:cf(side * 34, 12, D - 8) * CFrame.Angles(0, 0, side * 0.2), OLD, M.Limestone, { name = "Jaw", role = "tusk" })
			end
			for k = -3, 3 do
				b:solid(V3(5, 11, 4), room:cf(k * 6.4, 8, D - 9), BONE, M.Limestone, { name = "Tooth", role = "tusk" })
			end
			K.bossRing(b, room, 50)
		end,
	}
end
