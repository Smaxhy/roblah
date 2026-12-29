--[[
	THE CALDERA (A-S, under an ash-red sky): the crater of a living volcano. Black rock walls
	streaked with sulphur yellow, a lake of lava with islands of rock in it, vents fountaining
	fire, ash falling like snow, and the sky red with the glow from below.
	(Not the Ember Lair: no hoard, no halls of basalt; the open crater itself.)
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local ROCK, SULPHUR, LAVA, ASH = rgb(44, 38, 38), rgb(220, 200, 70), rgb(255, 90, 20), rgb(120, 110, 106)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, rgb(70, 18, 12), rgb(140, 50, 24))
		local r = b.rand
		-- the crater's rim far off, and the plume over it
		for side = -1, 1, 2 do
			b:deco(V3(40, 110, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 30), rooms[1].floorY + 40, mid.Z), ROCK, M.Basalt, { name = "Rim" })
		end
		b:deco(V3(60, 120, 60), CFrame.new(mid.X, mid.Y + 10, mid.Z - size.Z * 0.4), rgb(70, 50, 46), M.SmoothPlastic, { transparency = 0.4, name = "Plume" })
		for _ = 1, 3 do
			b:deco(V3(r(10, 20), 1, r(10, 20)), CFrame.new(mid.X + r(-size.X / 3, size.X / 3), mid.Y - r(4, 8), mid.Z + r(-size.Z / 2, size.Z / 2)), LAVA, M.Neon, { transparency = 0.5, name = "Glow" })
		end
	end
	return {
		names = { halls = { "The Ash Slope", "The Sulphur Vents", "The Lava Shore", "The Rim Path" }, boss = "The Throat", ["break"] = "The Lava Flow" },
		floor = { rgb(56, 48, 46), M.Basalt },
		wall = { rgb(48, 40, 40), M.Rock },
		trim = { rgb(70, 60, 50), M.Basalt },
		light = rgb(255, 130, 60),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		void = { LAVA, M.Neon, 0.1 },
		islandRock = { ROCK, M.Basalt },
		hazard = { id = "geysers", name = "Lava geysers", shape = "circle", status = "burn", color = rgb(255, 120, 30) },
		pieces = { pillar = "basalt", cover = "rock" },
		dress = function(b: any, room: any)
			local r = b.rand
			-- black crags all round, streaked with sulphur, vents smoking between them
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(room.H * 0.5, room.H + 8) else r(10, 20)
				local m = b:mass(base, r(10, 14), h, r(4, 7), ROCK:Lerp(rgb(70, 56, 50), r()), M.Basalt)
				if i % 3 == 0 then
					b:deco(V3(m.Size.X * 0.6, 1.2, 0.5), base * CFrame.new(r(-2, 2), h * r(0.3, 0.7), -5.4), SULPHUR, M.Sand, { name = "Sulphur" })
				end
				if tall and (i + room.index) % 4 == 0 then
					local at = (base * CFrame.new(r(-3, 3), 0, -7)).Position
					b:disc(at, 6, LAVA, M.Neon, 0.1)
					b:shaft(at, room.H, 4, rgb(200, 150, 130), 0)
				end
			end)
			-- lava running in the floor between the rocks (only seen), ash on everything
			if not room.islands then
				for k = 1, 4 do
					b:flat(room, r(-room.W / 4, room.W / 4), room.D * k / 5, r(20, 40), 2.4, LAVA, M.Neon, 0.1, r(-0.6, 0.6))
				end
			end
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 24), ASH, M.Sand, 0)
			end
			-- ash falling
			for _ = 1, 10 do
				b:deco(V3(0.6, 0.6, 0.6), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), r(15, room.H - 2), r(8, room.D - 8)), rgb(200, 190, 186), M.SmoothPlastic, { name = "Ash" })
			end
			b:sides(room, 40, function(base)
				b:glow((base * CFrame.new(0, 3, -6)).Position, 1.6, LAVA, 40, 1.8, BALL, "ember")
			end)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the throat: the volcano's vent in the far wall, fire fountaining out of it
			local fall = b:deco(V3(20, room.H - 2, 0.5), room:cf(0, room.H / 2, D - 0.4), LAVA, M.Neon, { name = "Fire" })
			b:light(fall, LAVA, 60, 2.6)
			for k = -2, 2 do
				local h = 10 + (2 - math.abs(k)) * 6
				b:solid(V3(8, h, 8), room:cf(k * 12 + (if k == 0 then 0 else 0), h / 2, D - 4) * CFrame.Angles(0, k * 0.3, 0), ROCK, M.Basalt, { name = "Crag", role = "horn_rock" })
			end
			b:disc(room:at(0, 0, D - 12), 30, LAVA, M.Neon, 0.25)
			K.bossRing(b, room, 46)
		end,
	}
end
