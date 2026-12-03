--[[
	THE HOLLOW MANOR (C-B): a manor house where nobody has lived for a long time. Wallpaper in
	faded stripes above dark panelling, portraits whose faces have been painted over, tall
	clocks stopped at different hours, sheeted furniture, a long carpet, candelabra, and a
	cold green light that comes from nowhere in particular.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local PANEL, PAPER, CARPET, SHEET = rgb(70, 46, 36), rgb(110, 96, 120), rgb(110, 30, 40), rgb(210, 206, 196)
	return {
		names = { halls = { "The Long Gallery", "The Drawing Room", "The Portrait Hall", "The Servants' Passage" }, boss = "The Ballroom", ["break"] = "The Burst Doors" },
		floor = { rgb(96, 70, 52), M.WoodPlanks },
		wall = { rgb(104, 90, 116), M.Fabric },
		roof = { rgb(60, 50, 56), M.WoodPlanks },
		trim = { rgb(80, 54, 40), M.Wood },
		bands = { { 8, 0.8, rgb(150, 120, 70), M.Metal } },
		light = rgb(170, 255, 210),
		door = "slab",
		doorColor = rgb(80, 52, 36),
		doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "cold", name = "Cold spots", shape = "circle", status = "weaken", color = rgb(160, 255, 220) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				return b:column(at, room.H, 4.6, rgb(220, 214, 200), M.Marble, rgb(170, 140, 80))
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a sofa under a dust sheet
				return b:solid(V3(9, 4, 4.4), cf * CFrame.new(0, 2, 0), SHEET, M.Fabric, { name = "Sheeted", role = "hide_seat" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- dark panelling to the dado rail all round
			for side = -1, 1, 2 do
				local gaps = room.gaps and room.gaps[if side < 0 then "left" else "right"]
				if not gaps or #gaps == 0 then
					b:deco(V3(0.8, 7, room.D), room:cf(side * (room.W / 2 - 0.4), 3.5, room.D / 2), PANEL, M.WoodPlanks, { name = "Panelling" })
				end
			end
			-- portraits, clocks, sheeted furniture and candelabra down the walls
			b:sides(room, 18, function(base, i)
				local kind = (i + room.index) % 4
				if kind == 0 then
					b:frame(base, 7, 9, 15, rgb(160, 120, 60), rgb(40, 34, 40), { role = "portrait_frame" })
				elseif kind == 1 then
					b:solid(V3(4, 12, 3), base * CFrame.new(0, 6, -2), dark(PANEL, 0.1), M.Wood, { name = "Clock", role = "clock_tall" })
					b:deco(V3(2.6, 2.6, 0.3), base * CFrame.new(0, 9.5, -3.6), rgb(230, 220, 190), M.SmoothPlastic, { shape = CYL, name = "ClockFace" })
				elseif kind == 2 then
					b:solid(V3(8, 4, 4), base * CFrame.new(0, 2, -3), SHEET, M.Fabric, { name = "Sheeted", role = "hide_seat" })
					b:frame(base, 6, 7, 15, rgb(160, 120, 60), rgb(50, 40, 50), { role = "portrait_frame" })
				else
					b:post((base * CFrame.new(0, 0, -2.6)).Position, 7, 0.8, rgb(170, 140, 80), M.Metal, { name = "Candelabra", role = "banner_pole" })
					for k = -1, 1 do
						b:glow((base * CFrame.new(k * 1.2, 7.8, -2.6)).Position, 0.6, rgb(200, 255, 220), 24, 1.1, nil, "candle")
					end
				end
			end)
			b:ends(room, 22, function(base, i)
				if i % 2 == 0 then
					b:shelf(base, 9, 14, dark(PANEL, 0.1), { rgb(90, 40, 40), rgb(50, 60, 80), rgb(100, 90, 50) })
				else
					b:frame(base, 9, 12, 16, rgb(160, 120, 60), rgb(36, 30, 36), { role = "portrait_frame" })
				end
			end)
			-- the carpet, worn; dust on everything
			b:flat(room, 0, room.D / 2, 16, room.D - 4, CARPET, M.Fabric)
			for side = -1, 1, 2 do
				b:flat(room, side * 8.4, room.D / 2, 0.8, room.D - 4, rgb(190, 150, 70), M.Fabric)
			end
			b:deco(V3(room.W, room.H, room.D), room:cf(0, room.H / 2, room.D / 2), rgb(200, 230, 220), M.SmoothPlastic, { transparency = 0.96, name = "Chill" })
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a chandelier under its dust sheet of cobweb
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(150, 120, 70), M.Metal, { name = "Chain" })
			b:deco(V3(1, 10, 10), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), rgb(170, 140, 80), M.Metal, { shape = CYL, name = "Chandelier", role = "chandelier" })
			return b:deco(V3(1.2, 7, 7), CFrame.new(at + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), pale(room.S.light, 0.3), M.Neon, { shape = CYL, transparency = 0.15, name = "Chandelier", role = "flame_ring" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the ballroom's end: a great staircase's foot, a portrait of the Lady, a clock striking thirteen
			b:solid(V3(36, 1.6, 10), room:cf(0, 0.8, D - 5), dark(rgb(96, 70, 52), 0.1), M.WoodPlanks, { name = "Stair", role = "dais_step" })
			b:solid(V3(26, 1.6, 6), room:cf(0, 2.4, D - 3), dark(rgb(96, 70, 52), 0.2), M.WoodPlanks, { name = "Stair", role = "dais_step" })
			b:frame(room:cf(0, 0, D) * CFrame.Angles(0, math.pi, 0), 14, 18, 20, rgb(190, 150, 70), rgb(60, 40, 60), { role = "portrait_frame" })
			for side = -1, 1, 2 do
				b:solid(V3(5, 18, 4), room:cf(side * 22, 9, D - 2.5), dark(PANEL, 0.1), M.Wood, { name = "Clock", role = "clock_tall" })
				b:glow(room:at(side * 22, 14, D - 4.8), 1.6, rgb(200, 255, 220), 40, 1.8, BALL, "candle")
			end
			K.bossRing(b, room)
		end,
	}
end
