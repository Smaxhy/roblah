--[[
	THE PAPER GARDEN (E-D): a garden folded out of paper. Cream hills with a crease down the middle,
	trees of stacked paper cones, red lanterns, cranes on strings, and one great folded wave.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local CREAM, RED, INK, PINE = rgb(238, 226, 204), rgb(206, 58, 54), rgb(58, 62, 84), rgb(126, 166, 140)
	local function tree(b: any, at: Vector3, h: number, k: number)
		for j = 0, 2 do
			local s = 11 - j * 3
			b:deco(V3(s * 0.86, h * 0.28, s * 0.86), CFrame.new(at + V3(0, h * (0.36 + j * 0.24), 0)) * CFrame.Angles(0, (j + k) * 0.6, 0), PINE:Lerp(CREAM, j * 0.2), M.SmoothPlastic, { name = "PaperTree", role = false, shadow = true })
		end
	end
	local function crane(b: any, at: Vector3, s: number, yaw: number)
		local cf = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
		b:deco(V3(s * 0.4, s * 0.4, s * 1.5), cf, CREAM, M.SmoothPlastic, { name = "Crane", role = false })
		for side = -1, 1, 2 do
			b:deco(V3(s * 1.5, 0.15, s * 0.8), cf * CFrame.new(side * s * 0.7, s * 0.4, 0) * CFrame.Angles(0, 0, side * 0.5), if s > 3 then RED else CREAM, M.SmoothPlastic, { name = "CraneWing", role = false })
		end
	end
	return {
		names = { halls = { "The First Crease", "The Lantern Bed", "The Folded Hills", "The Crane Walk" }, boss = "The Great Wave", ["break"] = "The Torn Sheet" },
		floor = { rgb(150, 140, 122), M.Fabric },
		wall = { rgb(162, 146, 126), M.Cardboard },
		roof = { rgb(150, 160, 184), M.Cardboard },
		trim = { rgb(176, 70, 62), M.Fabric },
		bands = { { 3, 0.6, RED, M.Fabric } },
		light = rgb(255, 226, 180),
		bright = 1.7,
		door = "slab", doorColor = RED, doorMaterial = M.Fabric,
		arch = "arch_shrine",
		hazard = { id = "papercuts", name = "Paper cuts", shape = "line", status = "bleed", color = rgb(255, 130, 120) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				tree(b, at, 20, room.index)
				return b:post(at, 16, 2, rgb(170, 130, 96), M.Cardboard, { name = "PaperTrunk", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a hill with a crease: two leaning sheets
				b:deco(V3(9, 6, 0.4), cf * CFrame.new(0, 2.4, 1.8) * CFrame.Angles(0.6, 0, 0), CREAM, M.SmoothPlastic, { name = "Sheet", role = false, shadow = true })
				return b:solid(V3(9, 6, 0.8), cf * CFrame.new(0, 2.4, -1.6) * CFrame.Angles(-0.6, 0, 0), rgb(224, 208, 180), M.Cardboard, { name = "Sheet", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 17, function(base, i)
				if (i + room.index) % 3 == 0 then
					local at = (base * CFrame.new(0, 0, -5)).Position
					b:post(at, 9, 0.6, INK, M.Wood, { name = "Pole", role = false })
					b:deco(V3(3.4, 4.2, 3.4), CFrame.new(at + V3(0, 9, 0)), RED, M.Neon, { name = "PaperLantern", role = false, transparency = 0.1 })
				elseif i % 3 == 1 then
					tree(b, (base * CFrame.new(0, 0, -6)).Position, r(16, 22), i)
				else
					for k = -1, 1, 2 do
						b:deco(V3(r(12, 15), r(10, 14), 0.5), base * CFrame.new(0, 4, -4 + k * 1.8) * CFrame.Angles(k * 0.5, 0, 0), CREAM:Lerp(rgb(200, 180, 150), if k > 0 then 0.4 else 0), M.SmoothPlastic, { name = "PaperHill", role = false, shadow = true })
					end
				end
			end)
			b:ends(room, 26, function(base, i)
				tree(b, (base * CFrame.new(0, 0, -6)).Position, r(16, 20), i)
			end)
			-- a sheet of writing for a path, and cranes on strings
			b:sheet(room, 0, room.D / 2, 15.6, room.D - 8, 0.05, INK, M.SmoothPlastic)
			b:sheet(room, 0, room.D / 2, 14, room.D - 8, 0.058, rgb(214, 204, 180), M.SmoothPlastic)
			room.runner = true
			for k = 1, math.floor(room.D / 22) do
				b:flat(room, r(-3, 3), k * 20, r(1, 7), 1, INK, M.SmoothPlastic, 0, r(-0.6, 0.6))
			end
			for _ = 1, 3 do
				crane(b, room:at(r(-room.W * 0.34, room.W * 0.34), r(18, math.max(19, room.H - 7)), r(20, room.D - 20)), r(2.4, 4), r(0, 6))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			local top = room.floorY + room.H
			b:deco(V3(0.2, top - at.Y, 0.2), CFrame.new(at.X, (top + at.Y) / 2, at.Z), INK, M.Fabric, { name = "String", role = "rope_strand" })
			return b:deco(V3(4, 5, 4), CFrame.new(at), rgb(255, 170, 120), M.Neon, { transparency = 0.12, name = "PaperLantern", role = false })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the great wave, folded: sheets of blue curling over, white paper foam, a red paper sun behind
			b:deco(V3(1, 30, 30), room:cf(0, 24, D - 0.8) * CFrame.Angles(0, math.rad(90), 0), RED, M.SmoothPlastic, { shape = CYL, name = "PaperSun", role = false })
			for k = 0, 5 do
				local side = if k % 2 == 0 then -1 else 1
				b:solid(V3(16, 14 + k % 3 * 5, 1.4), room:cf((k - 2.5) * 13, 6 + k % 3 * 2, D - 5 - k % 2 * 3) * CFrame.Angles(0.3, side * 0.2, side * 0.12), rgb(70, 110, 160):Lerp(CREAM, k % 3 * 0.2), M.Cardboard, { name = "PaperWave", role = false })
				b:deco(V3(12, 3, 3), room:cf((k - 2.5) * 13, 14 + k % 3 * 5, D - 7 - k % 2 * 3) * CFrame.Angles(0.8, side * 0.2, 0), rgb(250, 246, 236), M.SmoothPlastic, { name = "Foam", role = false })
			end
			for side = -1, 1, 2 do
				b:glow(room:at(side * 34, 9, D - 8), 3, rgb(255, 150, 110), 46, 2, BALL, "glow_bloom")
			end
			K.bossRing(b, room)
		end,
	}
end
