--[[
	THE NIGHT SCHOOL (E-C): corridors of lockers, chalkboards with one sum on them, a clock that says ten
	to three. The last bell never rang, so nobody was ever allowed to go home.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local LOCKER, WOOD, GREEN, CHALK, LAMP = rgb(38, 84, 96), rgb(128, 82, 48), rgb(30, 72, 58), rgb(182, 186, 174), rgb(255, 214, 140)
	local function lockers(b: any, base: CFrame, n: number, k: number)
		b:solid(V3(n * 3.4, 12, 3), base * CFrame.new(0, 6.4, -1.8), LOCKER, M.Metal, { name = "Lockers", role = false })
		-- (every second door is a piece of its own; the row's own front is the ones between)
		for j = 1, n, 2 do
			local x = (j - (n + 1) / 2) * 3.4
			b:deco(V3(3, 11, 0.3), base * CFrame.new(x, 6.5, -3.4) * CFrame.Angles(0, if (j + k) % 5 == 0 then 0.6 else 0, 0), dark(LOCKER, if (j + k) % 4 == 0 then 0.3 else 0.16), M.Metal, { name = "LockerDoor", role = false })
		end
		-- (their slots and their handles, one strip each for the row)
		b:deco(V3(n * 3.4 - 1, 0.5, 0.2), base * CFrame.new(0, 10.4, -3.65), dark(LOCKER, 0.5), M.SmoothPlastic, { name = "Slots", role = false })
		b:deco(V3(n * 3.4 - 1, 0.35, 0.2), base * CFrame.new(0, 6.4, -3.65), rgb(214, 214, 220), M.Metal, { name = "Handles", role = false })
	end
	local function board(b: any, cf: CFrame, w: number, r: any)
		b:deco(V3(w, 8, 0.6), cf, GREEN, M.Slate, { name = "Chalkboard", role = false })
		b:deco(V3(w + 1, 0.8, 1), cf * CFrame.new(0, 4.2, 0), WOOD, M.WoodPlanks, { name = "BoardFrame", role = false })
		b:deco(V3(w + 1, 0.8, 1.8), cf * CFrame.new(0, -4.2, -0.3), WOOD, M.WoodPlanks, { name = "BoardLedge", role = false })
		for k = 0, 2 do
			b:deco(V3(r(w * 0.3, w * 0.8), 0.4, 0.1), cf * CFrame.new(r(-1, 1), 2.2 - k * 2, -0.4), CHALK, M.SmoothPlastic, { name = "Chalk", role = false })
		end
	end
	local function clock(b: any, cf: CFrame, s: number)
		b:deco(V3(0.8, s, s), cf * CFrame.Angles(0, math.rad(90), 0), WOOD, M.Wood, { shape = CYL, name = "ClockCase", role = false })
		b:deco(V3(1, s * 0.86, s * 0.86), cf * CFrame.Angles(0, math.rad(90), 0), LAMP, M.Neon, { shape = CYL, name = "ClockFace", role = false, transparency = 0.1 })
		b:deco(V3(0.3, s * 0.36, 0.2), cf * CFrame.Angles(0, 0, math.rad(60)) * CFrame.new(0, s * 0.16, -0.7), rgb(40, 40, 46), M.SmoothPlastic, { name = "Hand", role = false })
		b:deco(V3(0.3, s * 0.26, 0.2), cf * CFrame.Angles(0, 0, math.rad(-85)) * CFrame.new(0, s * 0.11, -0.7), rgb(40, 40, 46), M.SmoothPlastic, { name = "Hand", role = false })
	end
	return {
		names = { halls = { "The Long Corridor", "Room Nought", "The Gymnasium", "Detention" }, boss = "The Assembly Hall", ["break"] = "The Broken Window" },
		floor = { rgb(118, 80, 52), M.WoodPlanks }, -- (old chestnut boards)
		wall = { rgb(92, 104, 88), M.Plaster },
		roof = { rgb(58, 62, 62), M.Concrete },
		trim = { WOOD, M.WoodPlanks },
		bands = { { 5.5, 1, GREEN, M.SmoothPlastic }, { -6, 0.8, WOOD, M.WoodPlanks } },
		light = LAMP,
		bright = 2.2,
		door = "slab", doorColor = GREEN, doorMaterial = M.WoodPlanks,
		arch = "arch_stone",
		hazard = { id = "chalk", name = "Flying chalk", shape = "line", status = "stun", color = rgb(240, 244, 236) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(6, 3, 6), CFrame.new(at + V3(0, 1.5, 0)), GREEN, M.SmoothPlastic, { name = "PillarFoot", role = false })
				b:deco(V3(5, 4, 0.3), CFrame.new(at + V3(0, 8, -2.4)), rgb(236, 206, 120), M.SmoothPlastic, { name = "Notice", role = false })
				return b:solid(V3(4.4, room.H, 4.4), CFrame.new(at + V3(0, room.H / 2, 0)), rgb(116, 126, 104), M.Plaster, { name = "Pillar", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- desks, pushed together, one of them on its side
				b:deco(V3(4.2, 0.6, 3.6), cf * CFrame.new(3, 5.2, 0) * CFrame.Angles(0, 0.2, 1.3), WOOD, M.WoodPlanks, { name = "DeskTop", role = false, shadow = true })
				for k = -1, 1, 2 do
					b:deco(V3(3.4, 3, 0.6), cf * CFrame.new(k * 2.2, 4.4, 2.6), rgb(232, 132, 40), M.SmoothPlastic, { name = "Chair", role = false })
				end
				return b:solid(V3(9, 4, 4), cf * CFrame.new(0, 2, 0), WOOD, M.WoodPlanks, { name = "Desks", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 26 else 19, function(base, i)
				local k = (i + room.index) % 4
				if k == 3 then
					-- a classroom door with the light still on behind it
					b:deco(V3(8, 13, 0.8), base * CFrame.new(0, 6.5, -0.5), rgb(196, 98, 34), M.WoodPlanks, { name = "Door", role = false })
					b:deco(V3(4.6, 5, 0.4), base * CFrame.new(0, 9, -1), LAMP, M.Neon, { name = "DoorWindow", role = false, transparency = 0.15 })
					b:deco(V3(5, 1.6, 0.6), base * CFrame.new(0, 14.6, -0.6), GREEN, M.SmoothPlastic, { name = "DoorSign", role = false })
				elseif k == 1 then
					board(b, base * CFrame.new(0, 10, -0.8), 14, r)
					b:solid(V3(10, 2.6, 3), base * CFrame.new(0, 1.3, -2.4), WOOD, M.WoodPlanks, { name = "Bench", role = false })
				else
					lockers(b, base, 4, i)
				end
			end)
			b:ends(room, 24, function(base, i)
				if i % 2 == 0 then
					clock(b, base * CFrame.new(0, 17, -0.8), 7)
				end
				lockers(b, base, 4, i + 2)
			end)
			-- the lines of a sports floor, worn through
			b:flat(room, 0, room.D / 2, 0.7, room.D - 14, rgb(200, 196, 180), M.SmoothPlastic, 0.35)
			for side = -1, 1, 2 do
				b:flat(room, side * room.W * 0.28, room.D / 2, 0.7, room.D - 20, rgb(232, 132, 40), M.SmoothPlastic, 0.25)
			end
			-- papers, everywhere
			for _ = 1, 10 do
				b:flat(room, r(-room.W / 2 + 8, room.W / 2 - 8), r(10, room.D - 10), 1.8, 2.4, rgb(246, 244, 234), M.SmoothPlastic, 0, r(0, 3))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a school's globe lamp
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(90, 88, 84), M.Metal, { name = "Rod", role = "chain" })
			b:deco(V3(2.4, 1.2, 2.4), CFrame.new(at + V3(0, 2.4, 0)), rgb(90, 88, 84), M.Metal, { name = "Cap", role = false })
			return b:deco(V3(4.4, 4.4, 4.4), CFrame.new(at), LAMP, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.05 })
		end,
		bossGrow = 1.4, -- (it is written big already: grown any more it stands out over the floor)
		boss = function(b: any, room: any)
			local D = room.D
			-- a stage, a desk as big as a lorry on it, books to the roof, and the clock
			b:solid(V3(62, 3, 15), room:cf(0, 1.5, D - 8), WOOD, M.WoodPlanks, { name = "Stage", role = false })
			b:solid(V3(26, 9, 7), room:cf(0, 7.5, D - 6), dark(WOOD, 0.2), M.WoodPlanks, { name = "GreatDesk", role = false })
			b:deco(V3(29, 1.4, 9), room:cf(0, 12.6, D - 6), WOOD, M.WoodPlanks, { name = "DeskTop", role = false, shadow = true })
			for side = -1, 1, 2 do
				b:deco(V3(12, 26, 2), room:cf(side * 27, 16, D - 2), rgb(150, 44, 50), M.Fabric, { name = "Curtain", role = false, shadow = true })
				for k = 0, 5 do
					b:deco(V3(7 - k * 0.4, 1.6, 5), room:cf(side * 9.4 + (k % 2) * 0.8, 14 + k * 1.7, D - 6) * CFrame.Angles(0, k * 0.3, 0), if k % 3 == 0 then rgb(150, 60, 54) elseif k % 3 == 1 then rgb(60, 92, 124) else rgb(212, 176, 96), M.Fabric, { name = "Book", role = false })
				end
			end
			clock(b, room:cf(0, math.min(room.H - 9, 30), D - 2), 14)
			b:glow(room:at(0, 15, D - 11), 3, LAMP, 60, 2.4, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
