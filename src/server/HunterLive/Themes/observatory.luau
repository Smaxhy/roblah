--[[
	THE NIGHT OBSERVATORY (B-S): domes of blue enamel, brass rings turning round nothing, and a telescope
	as long as a train pointed at something that has begun to look back.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local BLUE, BRASS, PALE, STAR, SKY = rgb(58, 78, 142), rgb(220, 172, 88), rgb(206, 212, 232), rgb(255, 238, 190), rgb(120, 190, 255)
	local WORLDS = { rgb(226, 140, 84), rgb(110, 180, 220), rgb(200, 190, 150), rgb(160, 110, 190), rgb(120, 190, 130) }
	-- a ring of brass, n straight pieces, stood up or laid down by cf
	local function ring(b: any, cf: CFrame, r: number, n: number, t: number)
		for k = 1, n do
			local a = k / n * math.pi * 2
			b:deco(V3(2 * r * math.tan(math.pi / n) * 1.06, t, t), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, r, 0), BRASS, M.Metal, { name = "BrassRing", role = false })
		end
	end
	-- lines between stars on a dark panel
	local function chart(b: any, cf: CFrame, w: number, h: number, r: any)
		b:deco(V3(w, h, 0.6), cf, rgb(30, 38, 84), M.SmoothPlastic, { name = "Chart", role = false })
		b:deco(V3(w + 1.2, 0.9, 1.2), cf * CFrame.new(0, h / 2, 0), BRASS, M.Metal, { name = "ChartFrame", role = false })
		b:deco(V3(w + 1.2, 0.9, 1.2), cf * CFrame.new(0, -h / 2, 0), BRASS, M.Metal, { name = "ChartFrame", role = false })
		local last = nil
		for k = 1, 5 do
			local p = V3(-w * 0.42 + (k - 1) * w * 0.21, r(-h * 0.32, h * 0.32), -0.5)
			b:deco(V3(1, 1, 0.3), cf * CFrame.new(p) * CFrame.Angles(0, 0, 0.78), STAR, M.Neon, { name = "Star", role = false })
			if last then
				local mid, d = (p + last) / 2, p - last
				b:deco(V3(d.Magnitude, 0.22, 0.16), cf * CFrame.new(mid) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), SKY, M.Neon, { name = "StarLine", role = false, transparency = 0.3 })
			end
			last = p
		end
	end
	return {
		names = { halls = { "The Chart Room", "The Meridian", "The Lens Gallery", "The Hall of Lesser Moons" }, boss = "The Great Dome", ["break"] = "The Cracked Lens" },
		floor = { rgb(116, 124, 156), M.Marble },
		wall = { rgb(92, 108, 164), M.SmoothPlastic },
		roof = { rgb(56, 66, 122), M.SmoothPlastic },
		trim = { BRASS, M.Metal },
		bands = { { 4, 0.9, BRASS, M.Metal }, { -6, 1.2, PALE, M.Marble } },
		light = rgb(226, 232, 255),
		bright = 2.3,
		door = "slab", doorColor = BLUE, doorMaterial = M.Metal,
		arch = "arch_steel",
		hazard = { id = "burnlight", name = "Burning lenses", shape = "circle", status = "burn", color = rgb(255, 226, 140) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a column with a ring round it, and a small world going round the ring
				local k = math.floor(math.abs(at.X + at.Z))
				ring(b, CFrame.new(at + V3(0, 10, 0)) * CFrame.Angles(math.rad(80), 0, 0), 5.4, 8, 0.6)
				local a = k * 0.7
				b:deco(V3(2.8, 2.8, 2.8), CFrame.new(at + V3(math.cos(a) * 5.4, 10, math.sin(a) * 5.4)), WORLDS[k % #WORLDS + 1], M.SmoothPlastic, { shape = BALL, name = "SmallWorld", role = false, shadow = true })
				b:deco(V3(1.4, 7, 7), CFrame.new(at + V3(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "ColumnFoot", role = false })
				return b:post(at, room.H, 4, PALE, M.Marble, { name = "Column", role = "column_round" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a brass telescope on a chest of charts
				b:deco(V3(9, 1.8, 1.8), cf * CFrame.new(0.6, 6.4, 0) * CFrame.Angles(0, 0, 0.4), BRASS, M.Metal, { shape = CYL, name = "Telescope", role = false, shadow = true })
				b:deco(V3(0.5, 2.4, 2.4), cf * CFrame.new(4.9, 8.2, 0) * CFrame.Angles(0, 0, 0.4), SKY, M.Neon, { shape = CYL, name = "Lens", role = false })
				return b:solid(V3(8, 4.4, 4.4), cf * CFrame.new(0, 2.2, 0), rgb(110, 76, 60), M.Wood, { name = "ChartChest", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 27 else 22, function(base, i)
				local k = (i + room.index) % 3
				if k == 0 then
					chart(b, base * CFrame.new(0, 13, -0.8), 16, 13, r)
					b:solid(V3(13, 3, 4), base * CFrame.new(0, 1.5, -2.6), rgb(110, 76, 60), M.Wood, { name = "Desk", role = false })
				elseif k == 1 then
					-- an armillary: three rings and the sun in them
					local at = base * CFrame.new(0, 10, -6)
					b:solid(V3(5, 3.4, 5), base * CFrame.new(0, 1.7, -6), PALE, M.Marble, { name = "Plinth", role = "plinth" })
					ring(b, at, 6, 10, 0.7)
					ring(b, at * CFrame.Angles(0, 1.1, 0), 5.2, 8, 0.6)
					ring(b, at * CFrame.Angles(1.3, 0.3, 0), 4.6, 8, 0.6)
					b:deco(V3(2.6, 2.6, 2.6), at, STAR, M.Neon, { shape = BALL, name = "SmallSun", role = false })
				else
					-- a tall window on a sky that is too close
					b:deco(V3(11, 20, 0.6), base * CFrame.new(0, 12, -0.5), SKY, M.Neon, { name = "Window", role = false, transparency = 0.25 })
					for j = -1, 1 do
						b:deco(V3(0.8, 21, 1.4), base * CFrame.new(j * 5.6, 12, -0.8), BRASS, M.Metal, { name = "Mullion", role = false })
					end
					b:deco(V3(12, 0.8, 1.4), base * CFrame.new(0, 14, -0.8), BRASS, M.Metal, { name = "Transom", role = false })
				end
			end)
			b:ends(room, 28, function(base, i)
				chart(b, base * CFrame.new(0, 14, -0.8), 15, 13, r)
				if i % 2 == 0 then
					b:solid(V3(6, 6, 6), base * CFrame.new(0, 3, -5), WORLDS[i % #WORLDS + 1], M.SmoothPlastic, { shape = BALL, name = "Globe", role = false })
				end
			end)
			-- the meridian: a brass line down the middle, with its hours
			b:flat(room, 0, room.D / 2, 0.9, room.D - 10, BRASS, M.Metal)
			for k = 1, math.floor(room.D / 14) do
				b:flat(room, 0, k * 14 - 6, if k % 3 == 0 then 12 else 5, 0.7, BRASS, M.Metal)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a world on a rod, with a lamp for a moon
			local top = room.floorY + room.H
			local k = math.floor(math.abs(at.X * 3 + at.Z))
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), BRASS, M.Metal, { name = "Rod", role = "chain" })
			b:deco(V3(5, 5, 5), CFrame.new(at + V3(0, 1, 0)), WORLDS[k % #WORLDS + 1], M.SmoothPlastic, { shape = BALL, name = "World", role = false })
			b:deco(V3(0.4, 10, 10), CFrame.new(at + V3(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(78)), BRASS, M.Metal, { shape = CYL, name = "WorldRing", role = false, transparency = 0.2 })
			return b:deco(V3(2.4, 2.4, 2.4), CFrame.new(at + V3(4.6, -0.6, 0)), STAR, M.Neon, { shape = BALL, name = "MoonLamp", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- the great telescope, slanting up out of the far wall through its rings
			local h = math.min(H, 44)
			local tube = room:cf(0, h * 0.46, D - 9) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, math.rad(-34))
			b:deco(V3(34, 8, 8), tube, BRASS, M.Metal, { shape = CYL, name = "GreatTube", role = false, shadow = true })
			for k = -1, 1 do
				b:deco(V3(2, 9.4, 9.4), tube * CFrame.new(k * 11, 0, 0), dark(BRASS, 0.3), M.Metal, { shape = CYL, name = "TubeBand", role = false })
			end
			b:deco(V3(1, 7, 7), tube * CFrame.new(-17.2, 0, 0), SKY, M.Neon, { shape = CYL, name = "GreatLens", role = false })
			b:deco(V3(1, 7, 7), tube * CFrame.new(17.2, 0, 0), SKY, M.Neon, { shape = CYL, name = "GreatLens", role = false })
			ring(b, room:cf(0, h * 0.46, D - 3), h * 0.4, 16, 1.6)
			ring(b, room:cf(0, h * 0.46, D - 4) * CFrame.Angles(0, 0.5, 0), h * 0.34, 14, 1.2)
			for side = -1, 1, 2 do
				b:solid(V3(5, h * 0.42, 5), room:cf(side * 9, h * 0.21, D - 7), PALE, M.Marble, { name = "Cradle", role = false })
				b:deco(V3(7, 7, 7), room:cf(side * 33, 9, D - 8), WORLDS[2 + side], M.SmoothPlastic, { shape = BALL, name = "World", role = false, shadow = true })
				b:solid(V3(6, 5, 6), room:cf(side * 33, 2.5, D - 8), PALE, M.Marble, { name = "Plinth", role = "plinth" })
				b:glow(room:at(side * 20, 12, D - 10), 3, STAR, 52, 2.2, BALL, "glow_bloom")
			end
			K.bossRing(b, room)
		end,
	}
end
