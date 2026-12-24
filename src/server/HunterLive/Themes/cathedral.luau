--[[
	THE CRYSTAL CATHEDRAL (B-S): a cathedral grown out of crystal. Clustered columns of clear
	crystal up the walls into a ribbed vault of it, tall windows of coloured crystal throwing
	light in every colour across a floor of pale stone, a hum that never stops.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local CRYSTAL, STONE = rgb(140, 160, 215), rgb(110, 108, 122)
	local PANES = { rgb(255, 90, 140), rgb(90, 180, 255), rgb(170, 110, 255), rgb(120, 255, 210), rgb(255, 210, 100) }
	return {
		names = { halls = { "The Nave of Light", "The Prism Aisle", "The Choir", "The Chapter House" }, boss = "The Crystal Altar", ["break"] = "The Shattered Nave" },
		floor = { rgb(46, 44, 56), M.Marble },
		wall = { rgb(60, 62, 80), M.Glass },
		roof = { rgb(40, 36, 66), M.Glass },
		trim = { rgb(230, 236, 250), M.Marble },
		light = rgb(220, 200, 255),
		door = "slab",
		doorColor = rgb(200, 210, 240),
		doorMaterial = M.Glass,
		doorTransparency = 0.3,
		arch = "arch_ice",
		hazard = { id = "prism", name = "Prism beams", shape = "line", status = "burn", color = rgb(255, 200, 255) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				local p = b:solid(V3(5, room.H, 5), CFrame.new(at + V3(0, room.H / 2, 0)) * CFrame.Angles(0, 0.78, 0), CRYSTAL, M.Glass, { transparency = 0.2, name = "CrystalShaft", role = "crystal_shard" })
				b:deco(V3(1.15, room.H * 0.7, 1.15), CFrame.new(at + V3(0, room.H * 0.4, 0)), PANES[math.floor(math.abs(at.Z)) % #PANES + 1], M.SmoothPlastic, { name = "Core" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 3.4, 3), cf * CFrame.new(0, 1.7, 0), STONE, M.Marble, { name = "Pew", role = "bench_park" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- clustered crystal columns up the walls, a tall window of coloured crystal between each pair
			b:sides(room, 20, function(base, i, n, side)
				b:solid(V3(4, room.H, 4), base * CFrame.new(0, room.H / 2, -2.4) * CFrame.Angles(0, 0.78, 0), CRYSTAL, M.Glass, { transparency = 0.15, name = "Column", role = "crystal_shard" })
				b:deco(V3(2, room.H, 2), base * CFrame.new(2.6, room.H / 2, -1.4) * CFrame.Angles(0, 0.78, 0), pale(CRYSTAL, 0.3), M.Glass, { transparency = 0.2, name = "Column", role = "crystal_shard" })
				local off = base * CFrame.new(room.D / n / 2, 0, 0)
				local along = room.zNear - off.Position.Z
				if math.abs(along - room.D / 2) < room.D / 2 - 5 and b:freeWall(room, side, along) then
					local pane = PANES[(i + room.index) % #PANES + 1]
					local glass = b:deco(V3(7, room.H * 0.55, 0.4), off * CFrame.new(0, room.H * 0.52, -0.3), pane, M.Neon, { transparency = 0.35, name = "Window", role = "window_lancet" })
					if i % 2 == 0 then
						b:light(glass, pane, 40, 1.2)
					end
					-- its colour thrown on the floor
					b:flat(room, (if side == "left" then -1 else 1) * (room.W / 2 - 14), along, 8, 10, pane, M.Neon, 0.75)
				end
			end)
			b:ends(room, 22, function(base)
				b:crystals((base * CFrame.new(0, 0, -5)).Position, r(9, 13), CRYSTAL, 40, true)
			end)
			-- the ribbed vault of crystal overhead
			b:along(room, "left", 30, function(base)
				local z = room.zNear - base.Position.Z
				for side = -1, 1, 2 do
					b:deco(V3(room.W * 0.55, 2.4, 2.4), room:cf(side * room.W * 0.24, room.H - 4, z) * CFrame.Angles(0, 0, side * -0.3), pale(CRYSTAL, 0.2), M.Glass, { transparency = 0.2, name = "Rib", role = "vault_rib" })
				end
			end)
			-- the aisle: pale stone, a line of light down it
			b:flat(room, 0, room.D / 2, 2, room.D - 6, room.S.light, M.Neon, 0.5)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a cluster of crystal hanging point-down, lit from within
			local top = room.floorY + room.H
			b:deco(V3(3, top - at.Y, 3), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * CFrame.Angles(0, 0.78, 0) * CFrame.Angles(math.pi, 0, 0), CRYSTAL, M.Glass, { transparency = 0.25, name = "Pendant", role = "crystal_shard" })
			return b:deco(V3(2.4, 6, 2.4), CFrame.new(at + V3(0, 1, 0)) * CFrame.Angles(0, 0.78, 0), pale(room.S.light, 0.2), M.Neon, { name = "Pendant", role = false })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the altar: a fan of great crystals over a stair, a rose window of every colour
			b:solid(V3(30, 1.6, 9), room:cf(0, 0.8, D - 5), STONE, M.Marble, { name = "Stair", role = "dais_step" })
			for k = -4, 4 do
				local h = (room.H - 6) * (1 - math.abs(k) * 0.1)
				b:solid(V3(3, h, 3), room:cf(k * 4, h / 2, D - 3) * CFrame.Angles(0, 0.78, -k * 0.05), PANES[(k + 5) % #PANES + 1]:Lerp(K.WHITE, 0.4), M.Glass, { transparency = 0.15, name = "GreatCrystal", role = "crystal_shard" })
			end
			local y = math.min(room.H - 10, 30)
			local rose = b:deco(V3(0.6, 20, 20), room:cf(0, y, D - 0.4) * CFrame.Angles(0, math.rad(90), 0), PANES[3], M.Neon, { shape = CYL, transparency = 0.2, name = "Window", role = "rose_window" })
			b:light(rose, rgb(230, 200, 255), 60, 2.2)
			K.bossRing(b, room)
		end,
	}
end
