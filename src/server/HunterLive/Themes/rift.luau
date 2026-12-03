--[[
	THE VOID RIFT (S, rare): a place where the world has come apart. Shards of rock and of
	buildings floating at angles in a void full of too-close stars, violet light bleeding out of
	cracks in everything, fragments of a staircase going nowhere, gravity with opinions.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local SHARD, VOID, CRACK = rgb(44, 36, 60), rgb(10, 6, 20), rgb(200, 100, 255)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, VOID, rgb(40, 16, 70))
		local r = b.rand
		-- too-close stars, and fragments of the world drifting all round
		for _ = 1, 24 do
			local s = r(1, 3)
			b:deco(V3(s, s, s), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(2, 40), mid.Z + r(-size.Z / 2, size.Z / 2)), if r() < 0.3 then CRACK else rgb(230, 220, 255), M.Neon, { shape = BALL, name = "Star" })
		end
		for _ = 1, 8 do
			local side = if r() < 0.5 then -1 else 1
			local s = r(12, 30)
			b:deco(V3(s, s * 0.6, s * 0.8), CFrame.new(mid.X + side * (size.X / 2 - r(20, 60)), rooms[1].floorY + r(-40, 60), mid.Z + r(-size.Z / 2, size.Z / 2)) * CFrame.Angles(r(0, 3), r(0, 3), r(0, 3)), SHARD, M.Slate, { name = "Fragment" })
		end
	end
	return {
		names = { halls = { "The First Tear", "The Broken Stair", "The Weightless Field", "The Seam" }, boss = "The Gap Between", ["break"] = "The Tear" },
		floor = { rgb(52, 44, 70), M.Slate },
		wall = { rgb(30, 24, 44), M.Slate },
		trim = { rgb(80, 50, 120), M.Glass },
		light = rgb(200, 140, 255),
		bright = 3.6,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		void = { VOID, M.Neon, 0 },
		islandRock = { SHARD, M.Slate },
		hazard = { id = "tears", name = "Void tears", shape = "circle", status = "weaken", color = rgb(190, 90, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a column of the old world, broken, hanging a little off the floor
				local p = b:solid(V3(6, 24, 6), CFrame.new(at + V3(0, 12, 0)) * CFrame.Angles(0.06, 0.4, -0.05), SHARD, M.Slate, { name = "Fragment", role = "column_broken" })
				b:deco(V3(0.6, 18, 0.4), CFrame.new(at + V3(3.1, 12, 0)), CRACK, M.Neon, { name = "Crack" })
				return p
			end,
			cover = "rock",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- shards of rock and of buildings at angles along the edges, cracks of violet in them
			b:allWalls(room, 16, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(12, room.H * 0.8) else r(10, 18)
				b:solid(V3(r(8, 12), h, r(4, 6)), base * CFrame.new(r(-1, 1), h / 2, -2.5) * CFrame.Angles(r(-0.1, 0.1), r(-0.4, 0.4), r(-0.12, 0.12)), SHARD:Lerp(rgb(70, 60, 90), r()), M.Slate, { name = "Fragment", role = "ruin_block" })
				b:deco(V3(0.5, h * 0.6, 0.4), base * CFrame.new(r(-2, 2), h * 0.5, -5.4), CRACK, M.Neon, { name = "Crack" })
				if tall and (i + room.index) % 3 == 0 then
					-- a piece of a staircase going nowhere, floating high
					for k = 0, 2 do
						b:deco(V3(6, 1.2, 3), base * CFrame.new(k * 3, 18 + k * 2, -4), rgb(120, 110, 120), M.Concrete, { name = "Stair" })
					end
				end
			end)
			-- floating debris overhead, turning slowly; violet light up through the cracks in the floor
			for _ = 1, 6 do
				local s = r(3, 7)
				b:deco(V3(s, s, s), room:cf(r(-room.W / 3, room.W / 3), r(22, room.H - 4), r(14, room.D - 14)) * CFrame.Angles(r(0, 3), r(0, 3), r(0, 3)), SHARD, M.Slate, { name = "Debris", role = "rubble_chunk" })
			end
			if not room.islands then
				for k = 1, 4 do
					b:flat(room, r(-room.W / 4, room.W / 4), room.D * k / 5, r(20, 40), 0.8, CRACK, M.Neon, 0.2, r(-0.8, 0.8))
				end
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the gap between: a tear in the air at the far end, the void showing through it, shards circling
			local tear = b:deco(V3(10, room.H * 0.8, 0.4), room:cf(0, room.H * 0.45, D - 0.8) * CFrame.Angles(0, 0, 0.1), CRACK, M.Neon, { name = "Tear" })
			b:light(tear, CRACK, 60, 2.6)
			b:deco(V3(7, room.H * 0.7, 0.3), room:cf(0, room.H * 0.45, D - 1.2) * CFrame.Angles(0, 0, 0.1), VOID, M.SmoothPlastic, { name = "Void" })
			for k = 0, 5 do
				local a = k / 6 * math.pi * 2
				b:deco(V3(4, 4, 4), room:cf(math.cos(a) * 16, room.H * 0.45 + math.sin(a) * 16, D - 4) * CFrame.Angles(a, a, 0), SHARD, M.Slate, { name = "Shard", role = "rubble_chunk" })
			end
			K.bossRing(b, room, 46)
		end,
	}
end
