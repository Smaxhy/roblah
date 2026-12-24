--[[
	THE EMPTY HOUSE (C-A): an opera house on its opening night. Red velvet, gold boxes one above another,
	every lamp lit, every seat empty, and the curtain about to go up on you.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local VELVET, GOLD, IVORY, NIGHT, LAMP = rgb(168, 36, 48), rgb(230, 180, 84), rgb(236, 224, 200), rgb(44, 50, 96), rgb(255, 222, 156)
	-- a box: a gold front that bellies out, a curtain each side, a lamp, and nobody in it
	local function box(b: any, cf: CFrame, w: number)
		b:deco(V3(w, 9, 0.6), cf * CFrame.new(0, 4, -0.2), dark(VELVET, 0.55), M.Fabric, { name = "BoxDark", role = false })
		b:deco(V3(w + 1, 3.4, 4), cf * CFrame.new(0, 0, -2.2), IVORY, M.Marble, { name = "BoxFront", role = false, shadow = true })
		b:deco(V3(w + 1.6, 0.8, 4.6), cf * CFrame.new(0, 1.9, -2.3), GOLD, M.Metal, { name = "BoxRail", role = false })
		b:deco(V3(w * 0.5, 1.8, 0.5), cf * CFrame.new(0, 0, -4.4), GOLD, M.Metal, { name = "BoxCrest", role = false })
		for s = -1, 1, 2 do
			b:deco(V3(w * 0.22, 8, 1.4), cf * CFrame.new(s * w * 0.4, 5, -1.2) * CFrame.Angles(0, 0, s * 0.1), VELVET, M.Fabric, { name = "BoxCurtain", role = false })
		end
		b:deco(V3(1.5, 1.5, 1.5), cf * CFrame.new(0, 7.2, -1.6), LAMP, M.Neon, { shape = BALL, name = "BoxLamp", role = false })
	end
	return {
		names = { halls = { "The Grand Foyer", "The Stalls", "The Hall of Costumes", "Below the Stage" }, boss = "The Stage", ["break"] = "The Fallen Box" },
		floor = { rgb(136, 60, 58), M.Fabric },
		wall = { rgb(168, 118, 96), M.Plaster },
		roof = { rgb(150, 124, 104), M.Plaster },
		trim = { GOLD, M.Metal },
		bands = { { 4, 1, GOLD, M.Metal }, { -6, 1.6, IVORY, M.Marble } },
		light = LAMP,
		bright = 2.3,
		door = "slab", doorColor = VELVET, doorMaterial = M.Fabric,
		arch = "arch_stone",
		hazard = { id = "limelights", name = "Falling limelights", shape = "circle", status = "stun", color = rgb(255, 230, 150) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(1.6, 8, 8), CFrame.new(at + V3(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "ColumnFoot", role = false })
				b:deco(V3(1.4, 7, 7), CFrame.new(at + V3(0, 14, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "ColumnBand", role = false })
				for s = -1, 1, 2 do
					b:deco(V3(1.5, 1.5, 1.5), CFrame.new(at + V3(s * 3.6, 9, 0)), LAMP, M.Neon, { shape = BALL, name = "Sconce", role = false })
				end
				return b:post(at, room.H, 5, IVORY, M.Marble, { name = "Column", role = "column_round" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- three velvet seats in a row
				for k = -1, 1 do
					b:deco(V3(3, 5, 1), cf * CFrame.new(k * 3.4, 4.6, 1.6) * CFrame.Angles(-0.1, 0, 0), VELVET, M.Fabric, { name = "SeatBack", role = false, shadow = true })
					b:deco(V3(3.2, 0.6, 1.3), cf * CFrame.new(k * 3.4, 7.2, 1.8), GOLD, M.Metal, { name = "SeatTop", role = false })
				end
				return b:solid(V3(11, 3, 4), cf * CFrame.new(0, 1.5, 0), dark(VELVET, 0.2), M.Fabric, { name = "Seats", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			local tiers = if room.H >= 36 then 2 else 1
			b:sides(room, if room.kind == "break" then 26 else 18, function(base, i)
				for t = 1, tiers do
					box(b, base * CFrame.new(0, 2 + t * 11, 0), 13)
				end
				if (i + room.index) % 3 == 0 then
					-- costumes on a rail, waiting for people
					b:solid(V3(12, 0.8, 0.8), base * CFrame.new(0, 8, -3), GOLD, M.Metal, { name = "Rail", role = false })
					for k = -2, 2 do
						b:deco(V3(1.9, 6, 1.4), base * CFrame.new(k * 2.3, 4.7, -3), if k % 2 == 0 then NIGHT elseif k > 0 then VELVET else rgb(214, 190, 130), M.Fabric, { name = "Costume", role = false })
					end
				else
					b:deco(V3(10, 7, 0.6), base * CFrame.new(0, 6, -0.6), if i % 2 == 0 then NIGHT else rgb(70, 110, 100), M.Fabric, { name = "Poster", role = false })
					b:deco(V3(11, 0.7, 0.9), base * CFrame.new(0, 9.8, -0.7), GOLD, M.Metal, { name = "Frame", role = false })
					b:deco(V3(11, 0.7, 0.9), base * CFrame.new(0, 2.2, -0.7), GOLD, M.Metal, { name = "Frame", role = false })
				end
			end)
			b:ends(room, 26, function(base, i)
				box(b, base * CFrame.new(0, 13, 0), 13)
				if i % 2 == 1 then
					b:deco(V3(9, 12, 1.4), base * CFrame.new(0, 6, -1), VELVET, M.Fabric, { name = "Drape", role = false })
				end
			end)
			b:flat(room, 0, room.D / 2, 13, room.D - 8, rgb(186, 44, 54), M.Fabric)
			for side = -1, 1, 2 do
				b:flat(room, side * 7, room.D / 2, 0.8, room.D - 8, GOLD, M.Metal)
			end
			-- programmes, dropped
			for _ = 1, 8 do
				b:flat(room, r(-room.W / 2 + 8, room.W / 2 - 8), r(10, room.D - 10), 1.6, 2.2, IVORY, M.SmoothPlastic, 0, r(0, 3))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a chandelier
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), GOLD, M.Metal, { name = "Chain", role = "chain" })
			b:deco(V3(0.9, 9, 9), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "Chandelier", role = false })
			for k = 1, 6 do
				local a = k / 6 * math.pi * 2
				b:deco(V3(1.1, 2, 1.1), CFrame.new(at + V3(math.cos(a) * 4, 1.4, math.sin(a) * 4)), LAMP, M.Neon, { name = "Candle", role = false })
			end
			return b:deco(V3(3.2, 3.2, 3.2), CFrame.new(at - V3(0, 1.6, 0)), LAMP, M.Neon, { shape = BALL, name = "Drop", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			local h = math.min(H - 4, 34)
			-- the stage: a painted night behind it, a moon on a wire, footlights, and the great curtain drawn back
			b:solid(V3(66, 3.4, 16), room:cf(0, 1.7, D - 8.5), rgb(150, 108, 72), M.WoodPlanks, { name = "Stage", role = false })
			b:deco(V3(56, h - 4, 1), room:cf(0, h / 2 + 2, D - 1.2), NIGHT, M.Fabric, { name = "Backdrop", role = false })
			b:deco(V3(1, 11, 11), room:cf(13, h * 0.66, D - 2.2) * CFrame.Angles(0, math.rad(90), 0), LAMP, M.Neon, { shape = CYL, name = "PaperMoon", role = false, transparency = 0.05 })
			for k = 1, 9 do
				b:deco(V3(1, 1, 0.4), room:cf(-26 + k * 5.4, h * (0.42 + ((k * 7) % 5) * 0.1), D - 1.9) * CFrame.Angles(0, 0, 0.78), LAMP, M.Neon, { name = "PaperStar", role = false })
			end
			for side = -1, 1, 2 do
				for k = 0, 3 do
					b:deco(V3(5, h - k * 3, 2.6), room:cf(side * (33 - k * 4), (h - k * 3) / 2 + 3 + k * 1.5, D - 6 - (k % 2) * 1.4) * CFrame.Angles(0, 0, side * k * 0.05), if k % 2 == 0 then VELVET else dark(VELVET, 0.18), M.Fabric, { name = "GreatCurtain", role = false, shadow = true })
				end
				b:deco(V3(8, 1.4, 3.4), room:cf(side * 25, h * 0.4, D - 7.6) * CFrame.Angles(0, 0, side * 0.3), GOLD, M.Metal, { name = "TieBack", role = false })
			end
			b:deco(V3(70, 5, 3), room:cf(0, h + 0.6, D - 8), VELVET, M.Fabric, { name = "Pelmet", role = false, shadow = true })
			b:deco(V3(70, 1, 3.4), room:cf(0, h - 2.2, D - 8), GOLD, M.Metal, { name = "PelmetFringe", role = false })
			for k = -5, 5 do
				b:deco(V3(2, 1.4, 1.4), room:cf(k * 5.6, 4, D - 16.4), LAMP, M.Neon, { name = "Footlight", role = false })
			end
			b:glow(room:at(0, h * 0.6, D - 12), 3, LAMP, 64, 2.6, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
