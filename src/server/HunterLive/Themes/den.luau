--[[
	THE BEAST DEN (E-C): a warren of dens dug through packed earth. Raw earth walls clawed in
	long grooves, roots hanging from the roof, beds of trampled straw in the corners, gnawed
	bones in heaps, tufts of fur, a few torches the last Hunters left behind.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL
	local EARTH, STRAW, BONE = rgb(120, 86, 58), rgb(196, 166, 96), rgb(214, 204, 180)
	return {
		names = { halls = { "The Scrape", "The Bone Hollow", "The Long Burrow", "The Sleeping Den" }, boss = "The Mother's Den", ["break"] = "The Torn Den" },
		floor = { rgb(98, 90, 82), M.Ground },
		wall = { rgb(108, 78, 54), M.Mud },
		roof = { rgb(54, 40, 30), M.Ground },
		trim = { rgb(70, 52, 38), M.Wood },
		light = rgb(255, 206, 156),
		door = "bars",
		doorColor = rgb(72, 54, 36),
		doorMaterial = M.Wood,
		arch = "arch_rock",
		hazard = { id = "snares", name = "Snares", shape = "circle", status = "bleed", color = rgb(220, 160, 100) },
		pieces = { pillar = "rock", cover = "rock" },
		dress = function(b: any, room: any)
			local r = b.rand
			-- earth heaped up the walls, clawed: long grooves cut down it
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				b:mass(base, r(10, 14), if tall then r(9, room.H * 0.6) else r(7, 14), r(4, 7), EARTH:Lerp(rgb(70, 50, 36), r()), M.Mud)
				if tall and i % 3 == 0 then
					for k = -1, 1 do
						b:deco(V3(0.5, r(8, 14), 0.4), base * CFrame.new(k * 1.2, r(10, 18), -0.4) * CFrame.Angles(0, 0, 0.12), dark(EARTH, 0.5), M.Mud, { name = "Claw" })
					end
				end
			end)
			-- straw beds and the bones of what was eaten, by the walls
			b:sides(room, 26, function(base, i)
				local at = base * CFrame.new(r(-4, 4), 0, -r(5, 6.5))
				if (i + room.index) % 2 == 0 then
					b:deco(V3(r(9, 12), 0.4, r(6, 8)), at * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, r(-0.3, 0.3), 0), STRAW:Lerp(rgb(120, 104, 76), 0.4), M.Fabric, { name = "Straw", role = "stick_bundle" })
				else
					b:deco(V3(2.6, 2.6, 2.6), at * CFrame.new(0, 1, 0), BONE, M.SmoothPlastic, { shape = BALL, name = "Skull" })
					b:deco(V3(5, 1.6, 3), at * CFrame.new(2.4, 0.6, 0.6) * CFrame.Angles(0, r(0, 3), 0), dark(BONE, 0.1), M.SmoothPlastic, { name = "Bones", role = "bone_pile" })
				end
			end)
			-- roots hanging through the roof, torches left behind
			for _ = 1, 8 do
				local len = r(6, 12)
				b:deco(V3(0.8, len, 0.8), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), room.H - len / 2, r(8, room.D - 8)) * CFrame.Angles(r(-0.2, 0.2), 0, r(-0.2, 0.2)), rgb(80, 60, 44), M.Wood, { name = "Root", role = "rope_strand" })
			end
			b:sides(room, 44, function(base)
				b:torch(base * CFrame.new(0, 0, -0.6), room.S.light, 10)
			end)
			-- paw prints in the dirt down the middle, and trampled hollows
			for k = 1, math.floor(room.D / 14) do
				b:flat(room, (if k % 2 == 0 then -3 else 3) + r(-1, 1), k * 14, 2.4, 3, dark(room.S.floor[1], 0.35), M.Ground, 0, r(-0.3, 0.3))
			end
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(14, 24), dark(room.S.floor[1], 0.15), M.Mud, 0)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a lump of glowing fungus where the roots come through
			local top = room.floorY + room.H
			b:deco(V3(6, top - at.Y - 2, 6), CFrame.new(at.X, (top + at.Y + 2) / 2, at.Z), rgb(64, 46, 34), M.Ground, { name = "RoofRock" })
			return b:deco(V3(3, 3, 3), CFrame.new(at + V3(0, 1, 0)), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "GlowBloom" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the mother's bed: a great nest of straw and branches against the far wall, bones round it
			for k = 0, 4 do
				b:solid(V3(30, 2.4, 2.4), room:cf(0, 1.2 + (k % 3) * 1.1, D - 5) * CFrame.Angles(0, (k - 2) * 0.1, 0), rgb(110, 84, 54):Lerp(K.BLACK, (k % 3) * 0.12), M.Wood, { name = "GreatNest", role = "stick_bundle" })
			end
			b:deco(V3(26, 1.2, 8), room:cf(0, 4.2, D - 5), STRAW, M.Fabric, { name = "Straw" })
			for side = -1, 1, 2 do
				b:solid(V3(6, 2.4, 6), room:cf(side * 24, 1.2, D - 4.5) * CFrame.Angles(0, 0.4, 0), BONE, M.SmoothPlastic, { name = "Bones", role = "bone_pile" })
				b:brazier(room:cf(side * 34, 0, D) * CFrame.Angles(0, math.pi, 0), room.S.light, 5, 5)
			end
			b:glow(room:at(0, 14, D - 4), 2.4, rgb(255, 170, 100), 56, 2, BALL, "ember")
			K.bossRing(b, room)
		end,
	}
end
