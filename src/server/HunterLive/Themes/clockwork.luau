--[[
	THE CLOCKWORK FOUNDRY (C-A): a foundry of brass gears that is still running. Gears the size of
	houses turning in the walls, pistons in rows, copper pipes hissing steam, conveyor belts on
	the floor carrying half-built soldiers, pressure gauges, riveted iron plate everywhere.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local BRASS, IRON, COPPER = rgb(196, 150, 70), rgb(70, 70, 78), rgb(190, 110, 70)
	return {
		names = { halls = { "The Gear Hall", "The Piston Row", "The Assembly Line", "The Boiler Room" }, boss = "The Mainspring", ["break"] = "The Stripped Works" },
		floor = { rgb(80, 78, 84), M.DiamondPlate },
		wall = { rgb(96, 84, 70), M.CorrodedMetal },
		roof = { rgb(44, 42, 46), M.Metal },
		trim = { rgb(180, 136, 64), M.Metal },
		bands = { { 12, 1.4, BRASS, M.Metal }, { -6, 1.2, COPPER, M.Metal } },
		light = rgb(255, 210, 140),
		door = "bars",
		doorColor = BRASS,
		arch = "arch_steel",
		hazard = { id = "steam", name = "Steam vents", shape = "line", status = "burn", color = rgb(230, 240, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a piston in its cylinder, floor to roof
				local p = b:post(at, room.H, 6, IRON, M.Metal, { name = "Piston", role = "piston" })
				b:deco(V3(7.4, 3, 7.4), CFrame.new(at + V3(0, room.H * 0.4, 0)), BRASS, M.Metal, { name = "Piston", cover = true })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a crate of springs and cogs
				return b:solid(V3(7, 4, 4.4), cf * CFrame.new(0, 2, 0), dark(BRASS, 0.3), M.Metal, { name = "Crate", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- great gears in the walls, half sunk, and pistons between them
			b:sides(room, 18, function(base, i)
				if (i + room.index) % 2 == 0 then
					local d = r(14, 22)
					b:gear(base * CFrame.new(0, d / 2 + r(2, 8), -0.7), d, BRASS:Lerp(COPPER, r()), M.Metal)
				else
					b:post((base * CFrame.new(0, 0, -3)).Position, room.H, 3.4, IRON, M.Metal, { name = "Piston", role = "piston" })
					b:deco(V3(4.6, 2, 4.6), base * CFrame.new(0, r(6, room.H - 8), -3), BRASS, M.Metal, { name = "PistonHead" })
				end
				-- a gauge with its glowing face
				if i % 3 == 0 then
					b:deco(V3(0.4, 3, 3), base * CFrame.new(5, 6, -0.6) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 230, 170), M.Neon, { shape = CYL, name = "Gauge" })
				end
			end)
			-- copper pipes along the walls, a valve and a jet of steam here and there
			for side = -1, 1, 2 do
				b:deco(V3(room.D, 2.2, 2.2), room:cf(side * (room.W / 2 - 1.6), room.H - 10, room.D / 2) * CFrame.Angles(0, math.rad(90), 0), COPPER, M.Metal, { shape = CYL, name = "Pipe", role = "pipe" })
				b:deco(V3(room.D, 1.6, 1.6), room:cf(side * (room.W / 2 - 1.4), 3, room.D / 2) * CFrame.Angles(0, math.rad(90), 0), dark(COPPER, 0.2), M.Metal, { shape = CYL, name = "Pipe", role = "pipe" })
			end
			b:ends(room, 20, function(base, i)
				b:box(base, 6, 8, 5, IRON, M.Metal, 3, 0, "Boiler", "crucible")
				if i % 2 == 0 then
					b:shaft((base * CFrame.new(0, 8, -3)).Position, room.H - 8, 3, rgb(235, 240, 245), 0)
				end
			end)
			-- conveyor belts down the floor with half-built soldiers on them (flat), rivets, warning stripes
			for side = -1, 1, 2 do
				b:flat(room, side * 14, room.D / 2, 7, room.D - 8, rgb(40, 40, 44), M.Rubber)
				for k = 1, math.floor(room.D / 22) do
					b:flat(room, side * 14, k * 22 - 6, 6, 0.6, BRASS, M.Metal)
				end
			end
			b:flat(room, 0, room.D / 2, 3, room.D - 4, rgb(240, 190, 40), M.SmoothPlastic)
			-- gears turning overhead
			for k = 1, 3 do
				local d = r(20, 30)
				b:deco(V3(1.4, d, d), room:cf(r(-room.W / 4, room.W / 4), room.H - 3, room.D * k / 4) * CFrame.Angles(0, 0, math.rad(90)), dark(BRASS, 0.25), M.Metal, { shape = CYL, name = "Gear", role = "gear" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a caged bulb on a brass arm
			local top = room.floorY + room.H
			b:deco(V3(0.6, top - at.Y, 0.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z), BRASS, M.Metal, { name = "Rod" })
			b:deco(V3(3.4, 0.6, 3.4), CFrame.new(at + V3(0, 2, 0)), IRON, M.Metal, { name = "Lantern", cover = true })
			return b:deco(V3(2.4, 3.2, 2.4), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { name = "Lantern", role = "lantern_cage" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the mainspring: a great gear in the far wall, its spring coiled round a brass drum
			b:gear(room:cf(0, 20, D - 0.8) * CFrame.Angles(0, math.pi, 0), 34, BRASS, M.Metal)
			b:post(room:at(0, 0, D - 5), 14, 9, COPPER, M.Metal, { name = "Drum", role = "war_drum" })
			for side = -1, 1, 2 do
				b:post(room:at(side * 24, 0, D - 4), room.H, 5, IRON, M.Metal, { name = "Piston", role = "piston" })
				b:gear(room:cf(side * 34, 12, D - 0.8) * CFrame.Angles(0, math.pi, 0), 18, COPPER, M.Metal)
			end
			b:glow(room:at(0, 16, D - 5), 2.6, rgb(255, 200, 120), 56, 2.2, BALL, "ember")
			K.bossRing(b, room)
		end,
	}
end
