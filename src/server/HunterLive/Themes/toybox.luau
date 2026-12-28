--[[
	THE TOY BOX (E): a playroom built for something very large. Building blocks the size of cars in
	bright paint, tin soldiers in ranks along the skirting, spinning tops, a painted sky of a
	ceiling with paper stars on strings, a runner of checks. Whimsical, never grim.
]]
return function(K)
	local V3, rgb, M, pale, BALL, CYL, WHITE = K.V3, K.rgb, K.M, K.pale, K.BALL, K.CYL, K.WHITE
	local PAINT = { rgb(230, 70, 70), rgb(70, 140, 230), rgb(250, 200, 60), rgb(90, 190, 110), rgb(190, 110, 220), rgb(250, 140, 60) }
	local function soldier(b: any, base: CFrame, i: number)
		local coat = if i % 2 == 0 then rgb(200, 40, 50) else rgb(40, 70, 170)
		b:solid(V3(2.4, 5.6, 2), base * CFrame.new(0, 2.8, -2), coat, M.SmoothPlastic, { name = "Soldier", role = "statue_guardian" })
		b:deco(V3(2, 2, 2), base * CFrame.new(0, 6.6, -2), rgb(250, 220, 190), M.SmoothPlastic, { shape = BALL, name = "Soldier" })
		b:deco(V3(1.8, 2.4, 1.8), base * CFrame.new(0, 8.6, -2), rgb(30, 30, 36), M.SmoothPlastic, { name = "Soldier" })
	end
	return {
		names = { halls = { "The Block Pile", "The Tin Parade", "The Rug Road", "The Shelf Below" }, boss = "The Wind-Up Stage", ["break"] = "The Spilled Box" },
		floor = { rgb(150, 116, 80), M.WoodPlanks },
		wall = { rgb(186, 160, 120), M.SmoothPlastic },
		roof = { rgb(80, 120, 180), M.SmoothPlastic },
		trim = { rgb(230, 80, 90), M.SmoothPlastic },
		bands = { { 9, 2.2, rgb(90, 160, 220), M.SmoothPlastic } },
		light = rgb(255, 236, 190),
		bright = 2.2,
		door = "slab",
		doorColor = rgb(250, 200, 60),
		doorMaterial = M.SmoothPlastic,
		arch = "arch_stone",
		hazard = { id = "marbles", name = "Marble rolls", shape = "line", status = "stun", color = rgb(130, 200, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a stack of three great blocks to the ceiling (drawn), and what stands there (unseen)
				local s = room.H / 3
				for k = 1, 3 do
					b:deco(V3(9, s, 9), CFrame.new(at + V3(0, (k - 0.5) * s, 0)) * CFrame.Angles(0, (k % 2) * 0.35, 0), PAINT[(k + math.floor(math.abs(at.X))) % #PAINT + 1], M.SmoothPlastic, { name = "Block", role = "toy_block", shadow = true })
				end
				return b:solid(V3(9, room.H, 9), CFrame.new(at + V3(0, room.H / 2, 0)), WHITE, M.SmoothPlastic, { transparency = 1, shadow = false, name = "BlockStack", role = false })
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(7, 5, 7), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0.4, 0), PAINT[(math.floor(math.abs(cf.Position.Z)) % #PAINT) + 1], M.SmoothPlastic, { name = "Block", role = "toy_block" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- blocks stacked by the walls, every colour, and the tin soldiers between them
			b:sides(room, 15, function(base, i)
				local s = r(6, 8.5)
				b:block(base, s, PAINT[(i + room.index) % #PAINT + 1], M.SmoothPlastic, "toy_block", s / 2 + 0.6)
				if i % 2 == 0 then
					b:block(base * CFrame.new(r(-1, 1), s, 0), s * 0.7, PAINT[(i + 2) % #PAINT + 1], M.SmoothPlastic, "toy_block", s / 2 + 0.6, false)
				else
					soldier(b, base * CFrame.new(6, 0, 0), i)
				end
			end)
			b:ends(room, 18, function(base, i)
				if i % 2 == 0 then
					-- a spinning top on its point
					b:solid(V3(5, 5, 5), base * CFrame.new(0, 3, -4), PAINT[i % #PAINT + 1], M.SmoothPlastic, { shape = BALL, name = "Top", role = "toy_block" })
					b:deco(V3(0.6, 3, 0.6), base * CFrame.new(0, 6.6, -4), rgb(60, 60, 60), M.Metal, { name = "Top" })
				else
					b:block(base, r(6, 8), PAINT[(i + 3) % #PAINT + 1], M.SmoothPlastic, "toy_block")
				end
			end)
			-- a runner of checks down the middle, crayon scribbles on the boards
			b:runner(room, 20, room.D - 8, rgb(196, 84, 84), rgb(226, 196, 120))
			for k = 1, math.floor((room.D - 20) / 20) do
				b:sheet(room, if k % 2 == 0 then -5 else 5, k * 20, 10, 10, 0.102, rgb(206, 192, 166), M.Fabric)
			end
			for _ = 1, 3 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(20, room.D - 20), r(14, 24), 1.2, PAINT[math.floor(r(1, 6.99))], M.SmoothPlastic, 0, r(0, 3))
			end
			-- paper stars on strings from the painted sky
			for _ = 1, 6 do
				local at = room:at(r(-room.W / 2 + 12, room.W / 2 - 12), room.H - r(6, 10), r(12, room.D - 12))
				local len = room.floorY + room.H - at.Y
				b:deco(V3(0.2, len, 0.2), CFrame.new(at + V3(0, len / 2, 0)), rgb(240, 240, 240), M.Fabric, { name = "String" })
				b:deco(V3(3, 3, 0.4), CFrame.new(at) * CFrame.Angles(0, r(0, 3), math.rad(45)), rgb(255, 230, 120), M.Neon, { name = "Star" })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a mobile: a painted ring with a lamp in it
			local top = room.floorY + room.H
			b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(240, 240, 240), M.Fabric, { name = "String", role = "rope_strand" })
			b:deco(V3(0.6, 8, 8), CFrame.new(at + V3(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), PAINT[math.floor(b.rand(1, 6.99))], M.SmoothPlastic, { shape = CYL, name = "Mobile", role = "candle_ring" })
			return b:deco(V3(3.6, 3.6, 3.6), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "Mobile", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			-- a jack-in-the-box the size of a house against the far wall, its lid thrown back
			local D = room.D
			b:solid(V3(26, 18, 10), room:cf(0, 9, D - 5.5), rgb(230, 70, 70), M.SmoothPlastic, { name = "JackBox", role = "toy_block" })
			b:deco(V3(27, 1, 11), room:cf(0, 18.5, D - 5.5), rgb(250, 200, 60), M.SmoothPlastic, { name = "JackBox" })
			b:deco(V3(27, 1.2, 11), room:cf(0, 24, D - 0.8) * CFrame.Angles(math.rad(-80), 0, 0), rgb(70, 140, 230), M.SmoothPlastic, { name = "JackLid" })
			for side = -1, 1, 2 do
				b:deco(V3(1.2, 10, 10), room:cf(side * 13.7, 9, D - 5.5), rgb(250, 200, 60), M.SmoothPlastic, { shape = CYL, name = "Crank", role = "gear" })
				soldier(b, room:cf(side * 22, 0, D) * CFrame.Angles(0, math.pi, 0), side + 2)
				soldier(b, room:cf(side * 30, 0, D) * CFrame.Angles(0, math.pi, 0), side + 3)
			end
			b:glow(room:at(0, 22, D - 5), 2.6, rgb(255, 220, 120), 56, 2.2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
