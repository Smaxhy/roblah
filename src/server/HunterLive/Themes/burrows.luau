--[[
	THE SANDWORM BURROWS (D-B): tunnels bored through packed sand by something enormous. The walls
	ribbed in rings where it pushed through, sand trickling from the roof, old bones half buried,
	shed husks of chitin, lamps of the lost expedition that came before.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local SAND, RIB, BONE = rgb(146, 114, 74), rgb(116, 88, 56), rgb(204, 190, 160)
	return {
		names = { halls = { "The Ribbed Tunnel", "The Shed Skin", "The Bone Drift", "The Sinkhole" }, boss = "The Maw's Chamber", ["break"] = "The Cave-In" },
		floor = { rgb(94, 74, 50), M.Sand },
		wall = { rgb(100, 76, 48), M.Sandstone },
		roof = { rgb(52, 38, 26), M.Sandstone },
		trim = { rgb(178, 142, 94), M.Sandstone },
		light = rgb(255, 214, 150),
		door = "light",
		arch = "arch_rock",
		hazard = { id = "sinking", name = "Sinking sand", shape = "circle", status = "chill", color = rgb(230, 190, 120) },
		pieces = { pillar = "rock", cover = function(b: any, room: any, cf: CFrame): BasePart
			-- a shed husk of chitin, half buried
			return b:solid(V3(10, 4, 5), cf * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, 0, 0.15), rgb(150, 110, 70), M.Slate, { name = "Husk", role = "rubble_chunk" })
		end },
		dress = function(b: any, room: any)
			local r = b.rand
			-- the rings where the worm pushed through: ribs round the tunnel, roof to floor
			b:along(room, "left", 22, function(base)
				local z = room.zNear - base.Position.Z
				for side = -1, 1, 2 do
					if b:freePost(room, side, z, 4) then
						b:solid(V3(3, room.H * 0.7, 4), room:cf(side * (room.W / 2 - 1.5), room.H * 0.35, z), RIB, M.Sandstone, { name = "Rib", role = "vault_rib" })
					end
				end
				b:deco(V3(room.W, 3, 4), room:cf(0, room.H - 1.5, z), dark(RIB, 0.15), M.Sandstone, { name = "Rib", role = "vault_rib" })
			end)
			-- sand drifts against the walls, bones in them; a dead expedition's lamps
			b:sides(room, 15, function(base, i)
				b:mass(base * CFrame.new(r(-2, 2), 0, 0), r(10, 14), r(3, 6), r(5, 8), SAND:Lerp(dark(SAND, 0.2), r()), M.Sand)
				if (i + room.index) % 3 == 0 then
					b:deco(V3(2.4, 2.4, 2.4), base * CFrame.new(r(-3, 3), 1.6, -r(6, 7.5)), BONE, M.SmoothPlastic, { shape = BALL, name = "Skull" })
					b:deco(V3(8, 1.2, 1.2), base * CFrame.new(r(-2, 2), 1, -r(5, 6)) * CFrame.Angles(0, r(-0.5, 0.5), 0.1), BONE, M.SmoothPlastic, { name = "Bones", role = "bone_pile" })
				elseif (i + room.index) % 3 == 1 then
					b:box(base, 4, 3, 3, rgb(120, 90, 60), M.WoodPlanks, 7, r(-0.4, 0.4))
					b:glow((base * CFrame.new(0, 4, -7)).Position, 1.1, room.S.light, 30, 1.4, BALL, "lamp_head")
				end
			end)
			b:ends(room, 18, function(base)
				b:mass(base, r(10, 14), r(6, 14), r(4, 7), SAND:Lerp(RIB, r()), M.Sandstone)
			end)
			-- sand falling from the roof in thin streams, ripples on the floor
			for _ = 1, 4 do
				b:shaft(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), room.H, 1.4, pale(SAND, 0.3), 0)
			end
			for k = 1, 6 do
				b:flat(room, r(-room.W / 4, room.W / 4), room.D * k / 7, r(20, 36), 0.5, dark(SAND, 0.15), M.Sand, 0, r(-0.3, 0.3))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a glowing grub in a nest of hanging roots
			local top = room.floorY + room.H
			b:deco(V3(5, top - at.Y - 2, 5), CFrame.new(at.X, (top + at.Y + 2) / 2, at.Z), rgb(84, 64, 42), M.Sandstone, { name = "RoofRock", role = "stalactite" })
			return b:deco(V3(3, 3, 3), CFrame.new(at + V3(0, 0.4, 0)), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "Grub", role = "larva_pod" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the maw's hole: a ring of teeth round a dark pit in the far wall
			b:deco(V3(1.6, 30, 30), room:cf(0, 15, D - 0.8) * CFrame.Angles(0, math.rad(90), 0), rgb(40, 30, 22), M.Slate, { shape = CYL, name = "Pit" })
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				b:deco(V3(2.6, 6, 2.6), room:cf(math.cos(a) * 14, 15 + math.sin(a) * 14, D - 1.6) * CFrame.Angles(0, 0, a + math.pi / 2), BONE, M.SmoothPlastic, { name = "Tooth", role = "tusk" })
			end
			for side = -1, 1, 2 do
				b:solid(V3(9, 5, 8), room:cf(side * 24, 2.5, D - 4.5), SAND, M.Sand, { name = "Drift", role = "rock_mass" })
				b:glow(room:at(side * 18, 6, D - 3), 1.6, room.S.light, 44, 1.8, BALL, "lamp_head")
			end
			K.bossRing(b, room)
		end,
	}
end
