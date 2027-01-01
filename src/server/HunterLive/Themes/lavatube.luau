--[[
	THE LAVA TUBES (B-A): tunnels left by rivers of lava. Round walls of black glass streaked with
	orange cracks, lava still running in channels down both sides under a crust, a ceiling of
	drips frozen as they fell, steam and heat shimmer, glowing ore in the rock.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local GLASS, CRUST, LAVA = rgb(30, 26, 30), rgb(60, 46, 42), rgb(255, 100, 30)
	return {
		names = { halls = { "The Glass Tube", "The Running Channel", "The Crust", "The Vent Gallery" }, boss = "The Magma Chamber", ["break"] = "The Burst Tube" },
		floor = { rgb(52, 44, 44), M.CrackedLava },
		wall = { rgb(34, 30, 34), M.Basalt },
		roof = { rgb(20, 18, 20), M.Basalt },
		trim = { rgb(60, 44, 40), M.Basalt },
		light = rgb(255, 130, 60),
		door = "light",
		arch = "arch_rock",
		hazard = { id = "lava", name = "Lava cracks", shape = "line", status = "burn", color = rgb(255, 110, 30) },
		pieces = { pillar = "basalt", cover = "rock" },
		dress = function(b: any, room: any)
			local r = b.rand
			-- the tube's walls curve in over you: slabs of glassy rock leaning in from both sides
			b:along(room, "left", 20, function(base)
				local z = room.zNear - base.Position.Z
				for side = -1, 1, 2 do
					if b:freePost(room, side, z, 10 * (room.spread or 1)) then
						b:solid(V3(5, room.H * 0.6, 18 * (room.spread or 1)), room:cf(side * (room.W / 2 - 2.5), room.H * 0.3, z), GLASS:Lerp(CRUST, r(0, 0.4)), M.Glass, { name = "TubeWall", role = "rock_mass" })
					end
					b:deco(V3(room.W * 0.24, 5, 18 * (room.spread or 1)), room:cf(side * (room.W / 2 - room.W * 0.1), room.H - 3, z) * CFrame.Angles(0, 0, side * 0.35), dark(GLASS, 0.2), M.Basalt, { name = "TubeRoof", role = "rock_mass" })
				end
			end)
			-- cracks of fire in the walls, ore glowing in them
			b:sides(room, 14, function(base, i)
				b:deco(V3(r(12, 20), 0.9, 0.5), base * CFrame.new(r(-3, 3), r(4, room.H * 0.5), -5.05) * CFrame.Angles(0, 0, r(-0.6, 0.6)), LAVA:Lerp(rgb(120, 40, 20), 0.35), M.CrackedLava, { name = "Crack" })
				if (i + room.index) % 3 == 0 then
					b:crystals((base * CFrame.new(r(-3, 3), 0, -r(6, 7))).Position, r(4, 6), rgb(255, 160, 60), 30, false)
				end
			end)
			-- the channels of lava down both sides under a glassy crust
			for side = -1, 1, 2 do
				b:flat(room, side * (room.W / 2 - 9), room.D / 2, 3.2, room.D - 4, LAVA, M.CrackedLava)
				b:flat(room, side * (room.W / 2 - 9), room.D / 2, 5, room.D - 2, rgb(40, 30, 30), M.Glass, 0.5)
			end
			-- frozen drips from the roof, heat shimmer in the air
			for _ = 1, 10 do
				local len = r(4, 10)
				b:deco(V3(2.4, len, 2.4), room:cf(r(-room.W / 2 + 10, room.W / 2 - 10), room.H - len / 2, r(6, room.D - 6)) * CFrame.Angles(0, 0.78, 0), GLASS, M.Basalt, { name = "Drip", role = "stalactite" })
			end
			b:deco(V3(room.W, room.H * 0.5, room.D), room:cf(0, room.H * 0.3, room.D / 2), rgb(255, 120, 60), M.Glass, { transparency = 0.95, name = "Heat" })
			for k = 1, 4 do
				b:flat(room, r(-room.W / 4, room.W / 4), room.D * k / 5, r(14, 28), 0.7, LAVA, M.CrackedLava, 0.2, r(-0.6, 0.6))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a bead of lava, swelling at the tip of a drip
			local top = room.floorY + room.H
			b:deco(V3(4, top - at.Y, 4), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.78, 0), GLASS, M.Basalt, { name = "Drip", role = "stalactite" })
			return b:deco(V3(2.6, 2.6, 2.6), CFrame.new(at + V3(0, -0.4, 0)), LAVA, M.Neon, { shape = BALL, name = "Bead", role = "ember" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the magma chamber's mouth: a fall of lava down the far wall into a glowing pool
			local fall = b:deco(V3(18, room.H - 4, 0.5), room:cf(0, room.H / 2, D - 0.4), LAVA, M.Neon, { name = "LavaFall" })
			b:light(fall, LAVA, 60, 2.4)
			b:disc(room:at(0, 0, D - 9), 26, LAVA, M.Neon, 0.3)
			for side = -1, 1, 2 do
				b:post(room:at(side * 16, 0, D - 4), room.H * 0.8, 6, GLASS, M.Basalt, { name = "Basalt" })
				b:post(room:at(side * 26, 0, D - 4), room.H * 0.5, 5, GLASS, M.Basalt, { name = "Basalt" })
			end
			K.bossRing(b, room)
		end,
	}
end
