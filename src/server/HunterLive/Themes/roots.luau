--[[
	THE WORLD-TREE ROOTS (C-A): the roots of a tree too big to see. Roots as wide as roads running
	up the walls and arching across the roof, sap glowing amber in their cracks, shelf fungus lit
	like lamps, rich dark earth, and far above, the sound of something drinking.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local ROOT, SAP, EARTH = rgb(96, 70, 50), rgb(255, 190, 70), rgb(70, 52, 38)
	return {
		names = { halls = { "The Taproot", "The Sap Run", "The Fungus Shelf", "The Root Gate" }, boss = "The Heartwood", ["break"] = "The Torn Root" },
		floor = { rgb(76, 58, 42), M.Ground },
		wall = { rgb(70, 54, 40), M.Ground },
		roof = { rgb(44, 34, 26), M.Ground },
		trim = { rgb(100, 74, 52), M.Wood },
		light = rgb(255, 200, 110),
		door = "light",
		arch = "arch_organic",
		hazard = { id = "sap", name = "Sap pools", shape = "circle", status = "poison", color = rgb(255, 190, 60) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a root dropping from the roof into the floor
				local p = b:post(at, room.H, 8, ROOT, M.Wood, { name = "Root", role = "root_coil" })
				b:deco(V3(0.6, 10, 1.2), CFrame.new(at + V3(4.1, room.H * 0.45, 0)), SAP, M.Neon, { name = "Sap" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a knuckle of root breaking the floor
				return b:solid(V3(11, 3.6, 5), cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, 0.12), ROOT, M.Wood, { name = "Root", role = "root_coil" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- roots up the walls, sap glowing in their splits, fungus shelves on them
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(room.H * 0.6, room.H) else r(10, 20)
				b:solid(V3(r(5, 8), h, r(4, 6)), base * CFrame.new(r(-2, 2), h / 2 - 1, -3) * CFrame.Angles(r(-0.05, 0.05), 0, r(-0.15, 0.15)), ROOT:Lerp(EARTH, r(0, 0.4)), M.Wood, { name = "Root", role = "root_column" })
				if i % 2 == 0 then
					b:deco(V3(0.6, r(6, 12), 1), base * CFrame.new(r(-1, 1), r(6, 14), -5.6), SAP, M.Neon, { name = "Sap" })
				end
				if tall and (i + room.index) % 3 == 0 then
					b:deco(V3(1, 5, 5), base * CFrame.new(r(-2, 2), r(8, 16), -6.2) * CFrame.Angles(0, 0, math.rad(90)), rgb(220, 200, 150), M.SmoothPlastic, { shape = CYL, name = "FungusShelf", role = "mushroom_cap" })
					b:glow((base * CFrame.new(0, 7, -7)).Position, 1, rgb(255, 230, 160), 28, 1.2, BALL, "glow_bloom")
				end
			end)
			-- roots arching across the roof from wall to wall
			b:along(room, "left", 34, function(base)
				local z = room.zNear - base.Position.Z
				-- (the upper end stops at the roof: it came up through the floor of the hall above)
				local y = room.H - 3 - room.W * 0.3 * math.sin(0.17)
				b:deco(V3(room.W * 0.6, 5, 5), room:cf(-room.W * 0.22, y, z) * CFrame.Angles(0, 0, 0.17), ROOT, M.Wood, { name = "RoofRoot", role = "root_coil" })
				b:deco(V3(room.W * 0.6, 5, 5), room:cf(room.W * 0.22, y, z + 6) * CFrame.Angles(0, 0, -0.17), dark(ROOT, 0.1), M.Wood, { name = "RoofRoot", role = "root_coil" })
			end)
			-- the floor: dark earth, sap seeping in runnels, small roots breaking through (flat)
			for _ = 1, 4 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(14, room.D - 14), r(16, 30), 0.7, SAP, M.Neon, 0.3, r(0, 3))
			end
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(18, room.D - 18)), r(12, 22), dark(EARTH, 0.25), M.Ground, 0)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a drop of sap swelling at the tip of a hanging rootlet
			local top = room.floorY + room.H
			b:deco(V3(1.6, top - at.Y, 1.6), CFrame.new(at.X, (top + at.Y) / 2, at.Z), ROOT, M.Wood, { name = "Rootlet", role = "resin_stalk" })
			return b:deco(V3(3.4, 3.4, 3.4), CFrame.new(at), SAP, M.Neon, { shape = BALL, transparency = 0.1, name = "SapDrop", role = "resin_drop" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the heartwood: the main root, wider than a house, splitting open on a core of light
			b:solid(V3(24, room.H, 9), room:cf(0, room.H / 2, D - 4.5), ROOT, M.Wood, { name = "Heartwood", role = "root_column" })
			local core = b:deco(V3(5, room.H * 0.6, 0.6), room:cf(0, room.H * 0.4, D - 9.2), SAP, M.Neon, { name = "Heart" })
			b:light(core, SAP, 60, 2.4)
			for side = -1, 1, 2 do
				b:solid(V3(8, room.H * 0.8, 6), room:cf(side * 18, room.H * 0.4, D - 4) * CFrame.Angles(0, 0, side * 0.2), dark(ROOT, 0.1), M.Wood, { name = "Root", role = "root_column" })
				b:glow(room:at(side * 30, 8, D - 4), 1.6, rgb(255, 230, 160), 44, 1.8, BALL, "glow_bloom")
			end
			K.bossRing(b, room)
		end,
	}
end
