--[[
	THE STORM PEAK (A-S, inside a storm): a mountain top inside a thunderstorm that never ends.
	Black rock scoured smooth, iron rods hammered into it by someone and crackling, rain going
	sideways, cairns of stones, purple-black cloud close overhead lit by lightning every few
	seconds, and the climb going on above the clouds.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local ROCK, IRON, BOLT = rgb(28, 28, 38), rgb(70, 70, 80), rgb(200, 210, 255)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(60, 10, 20) else rgb(30, 26, 50), if b.red then rgb(120, 30, 40) else rgb(70, 64, 110))
		local r = b.rand
		-- the storm: low cloud, and forks of lightning frozen in it
		for _ = 1, 6 do
			local s = r(40, 80)
			b:deco(V3(s, 10, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(8, 18), mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(50, 44, 70), M.SmoothPlastic, { transparency = 0.25, name = "StormCloud" })
		end
		for _ = 1, 4 do
			local side = if r() < 0.5 then -1 else 1
			local x = mid.X + side * (size.X / 2 - r(10, 50))
			b:deco(V3(1.2, 60, 1.2), CFrame.new(x, mid.Y - 34, mid.Z + r(-size.Z / 2, size.Z / 2)) * CFrame.Angles(0, 0, r(-0.3, 0.3)), BOLT, M.Neon, { name = "Lightning" })
		end
	end
	return {
		names = { halls = { "The Scoured Ledge", "The Iron Rods", "The Cairn Path", "The Last Shelf" }, boss = "The Summit", ["break"] = "The Struck Ledge" },
		floor = { rgb(26, 26, 36), M.Slate },
		wall = { rgb(34, 34, 44), M.Basalt },
		trim = { rgb(96, 96, 124), M.Slate },
		light = rgb(190, 200, 255),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		void = { rgb(40, 36, 60), M.SmoothPlastic, 0 },
		islandRock = { ROCK, M.Basalt },
		hazard = { id = "lightning", name = "Lightning strikes", shape = "drop", status = "stun", color = rgb(210, 220, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a lightning rod: an iron spike on a cairn, crackling at its tip
				local p = b:post(at, 26, 1.6, IRON, M.Metal, { name = "Rod", role = "lightning_rod" })
				b:deco(V3(6, 4, 6), CFrame.new(at + V3(0, 2, 0)), ROCK, M.Slate, { name = "Cairn", role = "rubble_chunk", shadow = true })
				b:glow(at + V3(0, 27, 0), 1.2, BOLT, 36, 1.6, BALL, "ember")
				return p
			end,
			cover = "rock",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- scoured black rock all round, leaning with the wind; rods hammered into it
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(room.H * 0.5, room.H + 4) else r(10, 18)
				b:solid(V3(r(10, 14), h, r(4, 6)), base * CFrame.new(r(-1, 1), h / 2 - 1, -2.5) * CFrame.Angles(0, r(-0.2, 0.2), r(-0.08, 0.08)), ROCK:Lerp(rgb(22, 22, 30), r()), M.Basalt, { name = "Crag", role = "rock_spire" })
				if tall and (i + room.index) % 3 == 0 then
					local at = (base * CFrame.new(r(-3, 3), 0, -6.5)).Position
					b:post(at, r(18, 26), 0.8, IRON, M.Metal, { name = "Rod", role = "lightning_rod" })
					b:glow(at + V3(0, 27, 0), 1, BOLT, 34, 1.5, BALL, "ember")
				elseif i % 4 == 1 then
					-- a cairn
					for k = 0, 2 do
						b:solid(V3(3 - k * 0.6, 1.4, 3 - k * 0.6), base * CFrame.new(r(-2, 2), 0.7 + k * 1.4, -6.5) * CFrame.Angles(0, r(0, 3), 0), ROCK, M.Slate, { name = "Cairn", role = "rubble_chunk" })
					end
				end
			end)
			-- rain going sideways, puddles that the lightning lights up
			for _ = 1, 4 do
				b:deco(V3(room.W * 0.8, 0.3, 0.3), room:cf(r(-6, 6), r(16, room.H - 4), r(14, room.D - 14)) * CFrame.Angles(0, r(-0.3, 0.3), 0.3), pale(BOLT, 0.3), M.Glass, { transparency = 0.6, name = "Rain" })
			end
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(8, 14), rgb(44, 50, 72), M.Glass, 0.2)
			end
			-- a scorch mark where it struck last
			b:disc(room:at(r(-room.W / 4, room.W / 4), 0, room.D * 0.5), 18, rgb(24, 22, 26), M.Basalt, 0)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the summit: a cairn the size of a tower with a great rod in it, lightning striking it
			b:solid(V3(18, 12, 9), room:cf(0, 6, D - 4.5), ROCK, M.Slate, { name = "Cairn", role = "rubble_chunk" })
			b:post(room:at(0, 0, D - 4.5), room.H, 2, IRON, M.Metal, { name = "Rod", role = "lightning_rod" })
			local bolt = b:deco(V3(1.6, room.H, 1.6), room:cf(2, room.H / 2, D - 2) * CFrame.Angles(0, 0, 0.08), BOLT, M.Neon, { name = "Lightning" })
			b:light(bolt, BOLT, 60, 2.6)
			for side = -1, 1, 2 do
				b:solid(V3(9, 20, 7), room:cf(side * 24, 10, D - 4) * CFrame.Angles(0, 0, side * 0.1), ROCK, M.Basalt, { name = "Crag", role = "rock_spire" })
			end
			K.bossRing(b, room, 46)
		end,
	}
end
