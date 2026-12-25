--[[
	THE LAST NIGHT OF THE FAIR (E-D): striped tents, strings of bulbs, a carousel with nobody on it and
	a big wheel at the end, all of it still lit. The season ended years ago. Nobody told the fair.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local RED, CREAM, TEAL, GOLD, BULB = rgb(206, 62, 58), rgb(248, 232, 204), rgb(60, 150, 156), rgb(238, 184, 80), rgb(255, 224, 150)
	local COATS = { rgb(246, 240, 230), rgb(150, 96, 62), rgb(92, 98, 112), rgb(232, 196, 130) }
	-- a tent's front: stripes up, a scalloped edge, a peak
	local function tent(b: any, base: CFrame, w: number, h: number, a: Color3)
		-- (the sheet is one colour and the other's stripes lie on it: nine pieces a tent, not one for each stripe)
		b:deco(V3(w, h, 1.2), base * CFrame.new(0, h / 2, -1.4), a, M.Fabric, { name = "Stripe", role = false })
		b:deco(V3(w, 2.6, 5), base * CFrame.new(0, h + 0.6, -3.4) * CFrame.Angles(0.42, 0, 0), CREAM, M.Fabric, { name = "Awning", role = false, shadow = true })
		for x = -1, 1, 2 do
			b:deco(V3(w / 5, h, 1.4), base * CFrame.new(x * w / 5, h / 2, -1.4), CREAM, M.Fabric, { name = "Stripe", role = false })
			b:deco(V3(w / 5, 2.7, 5.1), base * CFrame.new(x * w / 5, h + 0.6, -3.4) * CFrame.Angles(0.42, 0, 0), a, M.Fabric, { name = "Awning", role = false })
		end
		for x = -1, 1, 2 do
			b:deco(V3(1.5, 1.5, 1.5), base * CFrame.new(x * w * 0.3, h - 1.1, -6), BULB, M.Neon, { shape = BALL, name = "Bulb", role = false })
		end
		b:solid(V3(w, 3.4, 3), base * CFrame.new(0, 1.7, -3.6), dark(a, 0.25), M.WoodPlanks, { name = "Counter", role = false })
	end
	local function horse(b: any, cf: CFrame, k: number)
		local c = COATS[k % #COATS + 1]
		b:deco(V3(2, 2.4, 5), cf, c, M.SmoothPlastic, { name = "HorseBody", role = false, shadow = true })
		b:deco(V3(1.4, 3.6, 1.6), cf * CFrame.new(0, 2, -2.4) * CFrame.Angles(0.5, 0, 0), c, M.SmoothPlastic, { name = "HorseNeck", role = false })
		b:deco(V3(1.2, 1.3, 2.6), cf * CFrame.new(0, 3.4, -3.8) * CFrame.Angles(0.25, 0, 0), c, M.SmoothPlastic, { name = "HorseHead", role = false })
		b:deco(V3(2.3, 0.7, 2), cf * CFrame.new(0, 1.3, 0.2), if k % 2 == 0 then RED else TEAL, M.Fabric, { name = "Saddle", role = false })
		for s = -1, 1, 2 do
			-- (a pair of legs to a piece: it's going round, nobody counts them)
			b:deco(V3(1.7, 2.4, 0.6), cf * CFrame.new(0, -1.8, s * 1.7) * CFrame.Angles(0.5 * s, 0, 0), c, M.SmoothPlastic, { name = "HorseLeg", role = false })
		end
	end
	return {
		names = { halls = { "The Midway", "Ring Toss Alley", "The Carousel", "The Hall of Prizes" }, boss = "Under the Big Wheel", ["break"] = "The Torn Tent" },
		floor = { rgb(150, 122, 92), M.WoodPlanks },
		wall = { rgb(98, 92, 134), M.Fabric },
		roof = { rgb(70, 66, 104), M.Fabric },
		trim = { GOLD, M.WoodPlanks },
		bands = { { 5, 1, RED, M.Fabric }, { -7, 1.4, CREAM, M.Fabric } },
		light = rgb(255, 226, 172),
		bright = 2.3,
		door = "slab", doorColor = RED, doorMaterial = M.WoodPlanks,
		arch = "arch_stone",
		hazard = { id = "hoops", name = "Falling hoops", shape = "circle", status = "stun", color = rgb(255, 196, 90) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a barber's pole with a horse on it, going nowhere
				local p = b:post(at, room.H, 2.6, CREAM, M.SmoothPlastic, { name = "Pole", role = false })
				for k = 0, math.floor(room.H / 9) - 1 do
					b:deco(V3(1.4, 3, 3), CFrame.new(at + V3(0, 3.5 + k * 9, 0)) * CFrame.Angles(0, 0, math.rad(68)), if k % 2 == 0 then RED else GOLD, M.SmoothPlastic, { shape = CYL, name = "PoleStripe", role = false })
				end
				b:solid(V3(1.2, 10, 10), CFrame.new(at + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), TEAL, M.WoodPlanks, { shape = CYL, name = "Turntable", role = false })
				horse(b, CFrame.new(at + V3(3.4, 5, 0)), math.floor(math.abs(at.Z)))
				horse(b, CFrame.new(at + V3(-3.4, 6.4, 0)) * CFrame.Angles(0, math.pi, 0), math.floor(math.abs(at.X)) + 1)
				return p
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a popcorn cart
				b:deco(V3(6.4, 4, 3.6), cf * CFrame.new(0, 6, 0), rgb(255, 240, 200), M.Glass, { transparency = 0.35, name = "CartGlass", role = false })
				b:deco(V3(5.4, 2, 2.8), cf * CFrame.new(0, 5, 0), rgb(255, 226, 140), M.Neon, { name = "Popcorn", role = false })
				b:deco(V3(8, 1, 5), cf * CFrame.new(0, 8.4, 0), CREAM, M.Fabric, { name = "CartRoof", role = false, shadow = true })
				return b:solid(V3(7, 4, 4.4), cf * CFrame.new(0, 2, 0), RED, M.WoodPlanks, { name = "Cart", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 28 else 20, function(base, i)
				if (i + room.index) % 4 == 3 then
					-- a wall of prizes
					b:solid(V3(13, 2.4, 4), base * CFrame.new(0, 1.2, -2.6), GOLD, M.WoodPlanks, { name = "Shelf", role = false })
					for k = 0, 5 do
						local s = r(2.2, 3.4)
						b:deco(V3(s, s, s), base * CFrame.new(-4.5 + (k % 3) * 4.5, 3.8 + math.floor(k / 3) * 4.4, -2.4), COATS[(k + i) % 4 + 1]:Lerp(if k % 2 == 0 then RED else TEAL, 0.45), M.Fabric, { shape = BALL, name = "Prize", role = false })
					end
				else
					tent(b, base, 15, r(9, 12), if i % 2 == 0 then RED else TEAL)
				end
			end)
			b:ends(room, 22, function(base, i)
				tent(b, base, 14, 10, if i % 2 == 0 then TEAL else RED)
			end)
			-- strings of bulbs from side to side
			local top = room.H - 5
			for k = 1, math.max(2, math.floor(room.D / 34)) do
				local z = k * room.D / (math.max(2, math.floor(room.D / 34)) + 1)
				for j = -2, 2 do
					b:deco(V3(1.1, 1.1, 1.1), room:cf(j * room.W / 5.4, top - (1 - (j / 2.2) ^ 2) * 4, z), if (j + k) % 3 == 0 then rgb(255, 140, 120) else BULB, M.Neon, { shape = BALL, name = "Bulb", role = false })
				end
			end
			b:flat(room, 0, room.D / 2, 12, room.D - 12, rgb(196, 160, 112), M.WoodPlanks)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), rgb(70, 60, 60), M.Metal, { name = "Wire", role = "chain" })
			b:deco(V3(1, 6, 6), CFrame.new(at + V3(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), RED, M.Metal, { shape = CYL, name = "Shade", role = false })
			return b:deco(V3(3.4, 3.4, 3.4), CFrame.new(at), BULB, M.Neon, { shape = BALL, name = "Lamp", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the big wheel, half of it in the ground, its cars lit; a ticket booth either side
			local r, at = math.min(room.H * 0.62, 27), room:cf(0, 5, D - 5)
			for k = 0, 11 do
				local ang = k / 12 * math.pi * 2
				local p = at * CFrame.new(math.cos(ang) * r, math.sin(ang) * r + 8, 0)
				if p.Position.Y > room.floorY + 2 then
					b:deco(V3(r * 0.54, 1, 1.2), at * CFrame.new(math.cos(ang + 0.26) * r * 0.97, math.sin(ang + 0.26) * r * 0.97 + 8, 0) * CFrame.Angles(0, 0, ang + 0.26 + math.rad(90)), CREAM, M.Metal, { name = "WheelRim", role = false })
					b:deco(V3(r, 0.7, 0.7), at * CFrame.new(math.cos(ang) * r / 2, math.sin(ang) * r / 2 + 8, 0) * CFrame.Angles(0, 0, ang), GOLD, M.Metal, { name = "Spoke", role = false })
					b:deco(V3(5, 4, 4), p * CFrame.new(0, -2.6, -1.6), if k % 2 == 0 then RED else TEAL, M.SmoothPlastic, { name = "Car", role = false, shadow = true })
					b:deco(V3(1.6, 1.6, 1.6), p, BULB, M.Neon, { shape = BALL, name = "Bulb", role = false })
				end
			end
			b:glow((at * CFrame.new(0, 8, -2)).Position, 4.6, BULB, 60, 2.4, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				b:solid(V3(9, 12, 7), room:cf(side * 34, 6, D - 5), if side < 0 then RED else TEAL, M.WoodPlanks, { name = "Booth", role = false })
				b:deco(V3(5, 4, 0.6), room:cf(side * 34, 7, D - 8.7), BULB, M.Neon, { name = "BoothWindow", role = false })
				b:deco(V3(11, 2, 9), room:cf(side * 34, 13, D - 5), CREAM, M.Fabric, { name = "BoothRoof", role = false, shadow = true })
			end
			K.bossRing(b, room)
		end,
	}
end
