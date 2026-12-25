--[[
	THE THORN MAZE (D-B): a hedge maze of briar and red roses, under a dusk sky. Walls of dark
	hedge higher than a house, briar thick with thorns, roses glowing red in it, topiary that
	nobody cut into those shapes, a gravel path, white garden urns.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local HEDGE, ROSE, THORN = rgb(40, 76, 44), rgb(230, 40, 70), rgb(60, 40, 34)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(60, 10, 20) else rgb(62, 42, 96), if b.red then rgb(120, 30, 40) else rgb(204, 112, 128), 70)
		K.skyline(b, mid, size, rooms[1].floorY, { far = rgb(122, 72, 112), near = rgb(66, 44, 76), disc = rgb(255, 226, 214), cloud = rgb(255, 176, 170), red = b.red })
		local r = b.rand
		for _ = 1, 5 do
			b:deco(V3(r(40, 80), 0.4, r(8, 16)), CFrame.new(mid.X + r(-size.X / 3, size.X / 3), mid.Y - r(6, 14), mid.Z + r(-size.Z / 2, size.Z / 2)) * CFrame.Angles(0, r(-0.3, 0.3), 0), rgb(255, 170, 160), M.Neon, { transparency = 0.6, name = "Cloud" })
		end
	end
	return {
		names = { halls = { "The Briar Walk", "The Rose Turn", "The Topiary Court", "The Dead End" }, boss = "The Heart of the Maze", ["break"] = "The Torn Hedge" },
		floor = { rgb(42, 38, 34), M.Pebble },
		wall = { rgb(36, 70, 40), M.LeafyGrass },
		trim = { rgb(60, 44, 36), M.Wood },
		light = rgb(255, 200, 200),
		bright = 3.2,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = THORN,
		doorMaterial = M.Wood,
		arch = "arch_organic",
		hazard = { id = "briar", name = "Briar snares", shape = "circle", status = "bleed", color = rgb(220, 60, 90) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a topiary spire: a column of hedge with a ball on top
				local p = b:solid(V3(7, 22, 7), CFrame.new(at + V3(0, 11, 0)), HEDGE, M.LeafyGrass, { name = "Topiary", role = "foliage_mass" })
				b:deco(V3(7, 7, 7), CFrame.new(at + V3(0, 25, 0)), dark(HEDGE, 0.1), M.LeafyGrass, { shape = BALL, name = "Topiary" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 4, 4), cf * CFrame.new(0, 2, 0), HEDGE, M.LeafyGrass, { name = "Hedge", role = "foliage_mass" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the hedge walls stand proud of the stone, thick with briar and roses
			b:allWalls(room, 15, function(base, i)
				local h = r(room.H * 0.55, room.H * 0.85)
				b:solid(V3(r(11, 14), h, r(4, 6)), base * CFrame.new(r(-1, 1), h / 2, -2.5), HEDGE:Lerp(K.BLACK, r(0, 0.3)), M.LeafyGrass, { name = "Hedge", role = "foliage_mass" })
				for k = 1, 2 do
					b:deco(V3(1.6, 1.6, 1.6), base * CFrame.new(r(-5, 5), r(4, h - 2), -r(5, 5.6)), ROSE, M.Neon, { shape = BALL, name = "Rose" })
				end
				if i % 3 == 0 then
					b:deco(V3(6, 0.5, 0.5), base * CFrame.new(r(-3, 3), r(3, 10), -5.4) * CFrame.Angles(0, 0, r(-0.6, 0.6)), THORN, M.Wood, { name = "Briar", role = "branch_bare" })
				end
			end)
			-- urns at the corners of the path, glowing roses in them
			b:sides(room, 38, function(base)
				local at = base * CFrame.new(0, 0, -7.5)
				b:solid(V3(3.4, 4, 3.4), at * CFrame.new(0, 2, 0), rgb(230, 226, 214), M.Marble, { name = "Urn", role = "plinth" })
				b:glow((at * CFrame.new(0, 5, 0)).Position, 1.6, ROSE, 30, 1.4, BALL, "glow_bloom")
			end)
			-- the gravel path, petals scattered on it
			b:flat(room, 0, room.D / 2, 18, room.D - 4, rgb(66, 58, 50), M.Pebble)
			for _ = 1, 8 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(10, room.D - 10), 1.2, 0.8, ROSE, M.SmoothPlastic, 0, r(0, 3))
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the heart: a great rose bush against the far hedge, a bower of thorns over it
			for k = -3, 3 do
				local h = 12 + (3 - math.abs(k)) * 3
				b:solid(V3(7, h, 8), room:cf(k * 6.5, h / 2, D - 4.5), HEDGE:Lerp(K.BLACK, math.abs(k) * 0.05), M.LeafyGrass, { name = "Hedge", role = "foliage_mass" })
				b:glow(room:at(k * 6.5, h + 1, D - 5), 2.2, ROSE, 36, 1.6, BALL, "glow_bloom")
			end
			b:deco(V3(1.4, 36, 36), room:cf(0, 24, D - 1) * CFrame.Angles(0, math.rad(90), 0), THORN, M.Wood, { shape = CYL, transparency = 0.2, name = "Bower", role = "rose_window" })
			K.bossRing(b, room, 46)
		end,
	}
end
