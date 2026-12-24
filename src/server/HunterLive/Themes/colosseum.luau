--[[
	THE ANCIENT COLOSSEUM (C-S, open sky): an arena where something still holds games. A floor of
	raked sand inside a ring wall of stone, tiers of empty seats climbing behind it on arches,
	iron gates in the wall, banners, a blazing sun. In the Great Arena the seats are full.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, TIER, CLOTH = rgb(132, 116, 92), rgb(112, 98, 78), rgb(170, 40, 40)
	-- (the crowd: dusty tunics, a block of the red or the blue side here and there)
	local TUNICS = { rgb(148, 60, 48), rgb(120, 104, 84), rgb(62, 84, 120), rgb(140, 118, 70) }
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(110, 20, 20) else rgb(50, 80, 120), if b.red then rgb(170, 60, 50) else rgb(130, 120, 100))
		-- the sun, high over the far end
		local sun = b:deco(V3(1, 40, 40), CFrame.new(mid.X - size.X * 0.15, mid.Y - 10, mid.Z - size.Z * 0.35) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 250, 220), M.Neon, { shape = CYL, name = "Sun" })
		sun.CastShadow = false
		-- the outer tiers, far off: the bowl's rim all round
		for side = -1, 1, 2 do
			b:deco(V3(30, 70, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 20), rooms[1].floorY + 35, mid.Z), TIER, M.Sandstone, { name = "OuterTier" })
		end
	end
	return {
		names = { halls = { "The Holding Pens", "The Practice Sand", "The Champions' Tunnel", "The Lower Ring" }, boss = "The Great Arena", ["break"] = "The Broken Stands" },
		floor = { rgb(126, 102, 70), M.Sand },
		wall = { rgb(104, 90, 70), M.Sandstone },
		trim = { rgb(140, 120, 90), M.Sandstone },
		light = rgb(255, 240, 210),
		bright = 3.4,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = rgb(60, 56, 54),
		arch = "arch_stone",
		hazard = { id = "spikes", name = "Spike traps", shape = "line", status = "bleed", color = rgb(220, 200, 170) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a turning post of the race track, a pillar with a bronze ball on it
				local p = b:column(at, 22, 4.8, STONE, M.Sandstone, rgb(190, 150, 80))
				b:deco(V3(4, 4, 4), CFrame.new(at + V3(0, 24, 0)), rgb(190, 150, 80), M.Metal, { shape = BALL, name = "Finial" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a fallen chariot
				return b:solid(V3(7, 4, 5), cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, 0.3), rgb(150, 110, 60), M.Wood, { name = "Chariot", role = "crate" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the ring wall: a podium all round with seats climbing behind it on arches
			if room.kind == "boss" then
				-- THE GREAT ARENA: steep stands out from both side walls, full to the top, long banners over
				-- them. Where the high ground runs, the crowd stands along the wall behind it.
				-- the arcade over the seats: dark arches in the wall, all round
				local function arcade(base: CFrame, w: number)
					for s = -1, 1, 2 do
						b:deco(V3(w * 0.3, 15, 0.5), base * CFrame.new(s * w / 4, 31, -0.2), rgb(46, 38, 30), M.Sandstone, { name = "Arcade", role = false })
						b:deco(V3(w * 0.36, 2, 1.6), base * CFrame.new(s * w / 4, 39.4, -0.7), STONE, M.Sandstone, { name = "Arcade", role = false })
					end
				end
				local function stand(base: CFrame, i: number, w: number, tiers: number)
					for k = 1, tiers do
						local high = (if k == 1 then 7 else 6.6 + (k - 1) * 3.6)
						local out = (tiers - k) * 3.6 + 1.8
						local step = b:solid(V3(w, high, 3.8), base * CFrame.new(0, high / 2, -out), if k == 1 then STONE elseif k % 2 == 0 then TIER else dark(TIER, 0.12), M.Sandstone, { name = "Stand", role = if k == 1 then "ruin_block" else false })
						step:SetAttribute("Terrain", true)
						if k == 1 then
							-- (one block for the whole of it: what stands and walks in the room keeps clear)
							local deep = tiers * 3.6
							table.insert(room.blocks, { cf = base * CFrame.new(0, high / 2, -deep / 2), half = V3(w / 2, high / 2, deep / 2), part = step })
						end
						for s = -1, 1, 2 do
							if (k + (if s > 0 then 1 else 0) + i) % 4 ~= 0 then
								local row = b:deco(V3(w / 2 - 1, 3.4, 2.4), base * CFrame.new(s * w / 4, high + 1.7, -out), TUNICS[(i + k + (if s > 0 then 2 else 0)) % 4 + 1], M.Fabric, { name = "Crowd", role = "crowd_row" })
								row:SetAttribute("Terrain", true)
							end
						end
					end
					arcade(base, w)
				end
				-- (either side of the emperor's box too)
				local half = (room.W / 2 - 26 - 40) / 2
				if half > 12 then
					for s = -1, 1, 2 do
						stand(room:cf(s * (40 + half), 0, room.D) * CFrame.Angles(0, math.pi, 0), 2 + s, half * 2, 4)
					end
				end
				b:sides(room, 32, function(base, i)
					-- (fewer steps where the high ground runs: the way behind it stays open)
					local L = room.plan and room.plan.ledge
					local z = room.zNear - base.Position.Z
					local by = L ~= nil and L.inset ~= nil and (base.Position.X - room.cx) * L.side > 0 and z > L.z0 - 26 and z < L.z1 + 26
					stand(base, i, 32 * (room.spread or 1) + 1, if by then 1 elseif base.Position.Y > room.floorY + 1 then 2 else 4)
					b:banner(base * CFrame.new(0, 0, 0), 7, 15, if i % 2 == 0 then CLOTH else rgb(48, 78, 132), math.min(room.H - 6, 40), rgb(236, 196, 96), 0.6)
				end)
			else
				b:sides(room, 16, function(base, i)
					b:solid(V3(16 * (room.spread or 1) + 1, 8, 4), base * CFrame.new(0, 4, -2), STONE, M.Sandstone, { name = "Podium", role = "ruin_block" })
					b:deco(V3(16 * (room.spread or 1) + 1, 3, 6), base * CFrame.new(0, 10, -1), TIER, M.Sandstone, { name = "Seats", role = "seat_tier" })
					b:deco(V3(16 * (room.spread or 1) + 1, 3, 6), base * CFrame.new(0, 15, 1), dark(TIER, 0.08), M.Sandstone, { name = "Seats", role = "seat_tier" })
					if (i + room.index) % 3 == 0 then
						b:banner(base * CFrame.new(0, 0, -4.2), 4, 8, CLOTH, 8, b.accent, 0.4)
					end
				end)
			end
			b:ends(room, 20, function(base, i, _, side)
				if room.kind == "boss" and side == "far" then
					return -- (the emperor's box and the stands)
				end
				-- iron gates in the end walls, a torch by each
				if i % 2 == 0 then
					b:deco(V3(8, 12, 0.6), base * CFrame.new(0, 6, -0.4), rgb(40, 38, 40), M.Metal, { name = "Gate", role = "bar_post" })
					b:torch(base * CFrame.new(6, 0, -0.6), rgb(255, 180, 100), 10)
				else
					b:statue(base, 12, STONE, M.Sandstone, 4)
				end
			end, 22)
			-- raked sand in rings, a ring of the arena painted round the middle
			b:disc(room:at(0, 0, room.D / 2), math.min(room.W, room.D) * 0.7, dark(room.S.floor[1], 0.08), M.Sand, 0)
			b:disc(room:at(0, 0, room.D / 2), math.min(room.W, room.D) * 0.66, room.S.floor[1], M.Sand, 0)
			for _ = 1, 4 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(14, room.D - 14), r(10, 20), 0.5, dark(room.S.floor[1], 0.18), M.Sand, 0, r(0, 3))
			end
			-- awnings stretched overhead on ropes
			for k = 1, 3 do
				b:deco(V3(room.W * 0.3, 0.4, room.D * 0.16), room:cf((k - 2) * room.W * 0.3, room.H - 4, room.D * 0.5) * CFrame.Angles(0, 0, (k - 2) * 0.1), if k % 2 == 0 then CLOTH else rgb(196, 180, 150), M.Fabric, { transparency = 0.2, name = "Velarium", role = "awning" })
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the emperor's box over the far wall, the great gate under it
			b:solid(V3(30, 3, 8), room:cf(0, 12, D - 4), STONE, M.Sandstone, { name = "Box", role = "capital_block" })
			b:deco(V3(30, 1, 8.4), room:cf(0, 13.8, D - 4), CLOTH, M.Fabric, { name = "Box" })
			b:deco(V3(14, 11, 0.6), room:cf(0, 5.5, D - 0.4), rgb(40, 38, 40), M.Metal, { name = "GreatGate", role = "bar_post" })
			for side = -1, 1, 2 do
				b:solid(V3(4, 12, 6), room:cf(side * 13, 6, D - 4), STONE, M.Sandstone, { name = "Box", role = "pier_stone" })
				b:statue(room:cf(side * 26, 0, D) * CFrame.Angles(0, math.pi, 0), 16, STONE, M.Sandstone, 4.5)
				b:brazier(room:cf(side * 36, 0, D) * CFrame.Angles(0, math.pi, 0), rgb(255, 180, 100), 5, 6)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
