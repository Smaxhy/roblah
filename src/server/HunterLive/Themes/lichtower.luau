--[[
	THE LICH'S SPIRE (A-S): a spire of black stone where a lich studies. Black stone floors one on
	another, rings of green fire on them, shelves of skulls and stoppered jars, an orrery of
	bone turning overhead, arcane circles cut into the floor, a stair up the outside over a drop.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, GREEN, BONE, WOOD = rgb(40, 40, 46), rgb(90, 255, 140), rgb(220, 214, 196), rgb(60, 46, 40)
	return {
		names = { halls = { "The Antechamber", "The Specimen Room", "The Circle Floor", "The Observatory" }, boss = "The Study", ["break"] = "The Fallen Floor" },
		floor = { rgb(46, 46, 52), M.Slate },
		wall = { rgb(36, 36, 42), M.Basalt },
		roof = { rgb(20, 20, 24), M.Basalt },
		trim = { rgb(70, 90, 74), M.Slate },
		bands = { { 15, 0.6, GREEN, M.Neon } },
		light = rgb(140, 255, 170),
		door = "slab",
		doorColor = rgb(40, 40, 46),
		doorMaterial = M.Basalt,
		arch = "arch_stone",
		hazard = { id = "soulfire", name = "Soul fire", shape = "circle", status = "weaken", color = rgb(100, 255, 150) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:solid(V3(6, room.H, 6), CFrame.new(at + V3(0, room.H / 2, 0)) * CFrame.Angles(0, 0.78, 0), STONE, M.Basalt, { name = "Pillar", role = "pier_stone" })
				b:deco(V3(0.6, 6, 6), CFrame.new(at + V3(0, 14, 0)) * CFrame.Angles(0, 0, math.rad(90)), GREEN, M.Neon, { shape = CYL, transparency = 0.3, name = "Ring" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a reading lectern with a book of bone
				return b:solid(V3(4, 4.4, 3), cf * CFrame.new(0, 2.2, 0), WOOD, M.Wood, { name = "Lectern", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- shelves of skulls and jars along the walls, green fire in iron rings between
			b:sides(room, 18, function(base, i)
				if (i + room.index) % 3 ~= 0 then
					b:shelf(base, 12, room.H * 0.55, WOOD, { BONE, rgb(70, 110, 80), rgb(90, 80, 110) })
					if i % 2 == 0 then
						b:deco(V3(2.2, 2.2, 2.2), base * CFrame.new(r(-3, 3), room.H * 0.55 + 1.2, -2), BONE, M.SmoothPlastic, { shape = BALL, name = "Skull" })
					end
				else
					b:brazier(base, GREEN, 4, 5)
				end
			end)
			b:ends(room, 22, function(base, i)
				b:solid(V3(6, room.H, 5), base * CFrame.new(0, room.H / 2, -2.5), STONE, M.Basalt, { name = "Pier", role = "pier_stone" })
				if i % 2 == 0 then
					b:glow((base * CFrame.new(5, 12, -1)).Position, 1, GREEN, 30, 1.4, nil, "candle")
				end
			end)
			-- an arcane circle cut into the floor, its runes lit
			local mid = room:at(0, 0, room.D / 2)
			b:disc(mid, math.min(room.W, room.D) * 0.5, GREEN, M.Neon, 0.7)
			b:disc(mid, math.min(room.W, room.D) * 0.46, room.S.floor[1], M.Slate, 0)
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				local rr = math.min(room.W, room.D) * 0.24
				b:flat(room, math.cos(a) * rr, room.D / 2 + math.sin(a) * rr, 4, 4, GREEN, M.Neon, 0.4, a)
			end
			-- an orrery of bone turning overhead
			local o = room:cf(0, room.H - 8, room.D / 2)
			b:deco(V3(0.6, 22, 22), o * CFrame.Angles(0, 0, math.rad(90)), BONE, M.SmoothPlastic, { shape = CYL, transparency = 0.6, name = "Orrery" })
			for k = 0, 3 do
				local a = k / 4 * math.pi * 2 + r(0, 1)
				b:deco(V3(2.4, 2.4, 2.4), o * CFrame.new(math.cos(a) * 11, 0, math.sin(a) * 11), if k == 0 then GREEN else BONE, if k == 0 then M.Neon else M.SmoothPlastic, { shape = BALL, name = "Orb" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a cage on a chain with a green flame in it
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(30, 30, 34), M.Metal, { name = "Chain" })
			b:deco(V3(3.4, 0.6, 3.4), CFrame.new(at + V3(0, 2, 0)), rgb(30, 30, 34), M.Metal, { name = "Lantern", cover = true })
			return b:deco(V3(2.4, 3.4, 2.4), CFrame.new(at), GREEN, M.Neon, { name = "Lantern", role = "lantern_cage" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the study: a desk under a window of stars, the great book on it, a circle of green fire
			b:solid(V3(30, 1.6, 10), room:cf(0, 0.8, D - 5), STONE, M.Slate, { name = "Dais", role = "dais_step" })
			b:solid(V3(14, 4.4, 5), room:cf(0, 3.8, D - 4), WOOD, M.Wood, { name = "Desk", role = "crate" })
			local book = b:deco(V3(6, 0.5, 4), room:cf(0, 6.3, D - 4) * CFrame.Angles(0.2, 0, 0), GREEN, M.Neon, { name = "Book", role = "relief_panel" })
			b:light(book, GREEN, 56, 2)
			local win = b:deco(V3(0.6, 18, 18), room:cf(0, room.H * 0.55, D - 0.4) * CFrame.Angles(0, math.rad(90), 0), rgb(20, 30, 60), M.Neon, { shape = CYL, name = "StarWindow", role = "rose_window" })
			local _ = win
			for side = -1, 1, 2 do
				b:shelf(room:cf(side * 22, 0, D) * CFrame.Angles(0, math.pi, 0), 14, room.H - 6, WOOD, { BONE, rgb(70, 110, 80), rgb(90, 80, 110) })
				b:brazier(room:cf(side * 34, 0, D) * CFrame.Angles(0, math.pi, 0), GREEN, 5, 6)
			end
			K.bossRing(b, room)
		end,
	}
end
