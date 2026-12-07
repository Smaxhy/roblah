--[[
	THE MOONLIT GRAVEYARD (D-B, open sky): a graveyard under a moon three times the size of ours.
	Rows of leaning headstones along walls of mossy stone, wrought-iron railings, bare black
	trees, a mausoleum or two, knee-high mist, and the moon itself, pale and enormous.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local STONE, IRON, BARK = rgb(118, 122, 130), rgb(30, 30, 36), rgb(40, 36, 40)
	local function sky(b: any, rooms: { any })
		local red = b.red
		local mid, size = K.skybox(b, rooms, if red then rgb(50, 10, 16) else rgb(14, 18, 40), if red then rgb(90, 24, 30) else rgb(36, 44, 76))
		local r = b.rand
		-- the moon, low over the far end, and a few stars
		local moon = b:deco(V3(1, 80, 80), CFrame.new(mid.X + size.X * 0.18, mid.Y - 24, mid.Z - size.Z / 2 + 6) * CFrame.Angles(0, math.rad(90), 0), if red then rgb(255, 160, 150) else rgb(236, 240, 255), M.Neon, { shape = CYL, name = "Moon" })
		moon.CastShadow = false
		for _ = 1, 14 do
			b:deco(V3(1.4, 1.4, 1.4), CFrame.new(mid.X + r(-size.X / 2, size.X / 2), mid.Y - r(2, 6), mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(230, 236, 255), M.Neon, { shape = BALL, name = "Star" })
		end
	end
	return {
		names = { halls = { "The Old Rows", "The Railings", "The Yew Walk", "The Gravedigger's Field" }, boss = "The Moon Gate", ["break"] = "The Opened Rows" },
		floor = { rgb(42, 52, 42), M.Grass },
		wall = { rgb(50, 52, 60), M.Cobblestone },
		trim = { rgb(140, 138, 128), M.Slate },
		light = rgb(180, 196, 255),
		bright = 2.6,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = IRON,
		arch = "arch_stone",
		hazard = { id = "mist", name = "Grave mist", shape = "circle", status = "weaken", color = rgb(170, 220, 200) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a yew, black and bare
				local p = b:post(at, 26, 4.4, BARK, M.Wood, { name = "Yew", role = "tree_dead" })
				b:deco(V3(12, 0.9, 0.9), CFrame.new(at + V3(0, 19, 0)) * CFrame.Angles(0, b.rand(0, 3), 0.35), BARK, M.Wood, { name = "Yew", role = "branch_bare" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a fallen slab of a tomb
				return b:solid(V3(9, 2.6, 5), cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, 0.12), STONE, M.Slate, { name = "Tomb", role = "coffin_lid" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- rows of headstones along the walls, a railing behind them
			b:sides(room, 9, function(base, i)
				if (i + room.index) % 5 == 0 then
					return
				end
				b:grave(base * CFrame.new(r(-1, 1), 0, -6.5), STONE:Lerp(rgb(100, 110, 100), r()), M.Slate)
			end)
			b:sides(room, 22, function(base, i, _n, side)
				-- iron railings in front of the wall, a post every few strides
				b:post((base * CFrame.new(0, 0, -1.2)).Position, 9, 0.6, IRON, M.Metal, { name = "Railing", role = "bar_post" })
				b:deco(V3(0.4, 0.5, 20 * (room.spread or 1)), base * CFrame.new(0, 8, -1.2) * CFrame.Angles(0, math.rad(90), 0), IRON, M.Metal, { name = "Railing", role = "bar_rail" })
				if (i + room.index) % 3 == 0 then
					-- a bare black tree leaning over the graves
					local at = base * CFrame.new(5, 0, -3)
					local h = r(16, 24)
					b:post(at.Position, h, 1.8, BARK, M.Wood, { name = "DeadTree", role = "tree_dead" })
					b:deco(V3(9, 0.6, 0.6), at * CFrame.new(-2, h * 0.75, 0) * CFrame.Angles(0, 0.3, 0.4), BARK, M.Wood, { name = "DeadTree", role = "branch_bare" })
				end
			end)
			-- a mausoleum against a wall of some rooms (where no way through is)
			local s = if room.index % 4 == 1 then -1 else 1
			if room.index % 2 == 1 and b:freeWall(room, if s < 0 then "left" else "right", room.D * 0.3, 14) then
				local base = room:cf(s * room.W / 2, 0, room.D * 0.3) * CFrame.Angles(0, s * math.pi / 2, 0)
				b:solid(V3(16, 14, 10), base * CFrame.new(0, 7, -5), STONE, M.Slate, { name = "Mausoleum", role = "ruin_block" })
				b:solid(V3(18, 2, 11), base * CFrame.new(0, 15, -5), dark(STONE, 0.15), M.Slate, { name = "Mausoleum", role = "capital_block" })
				b:deco(V3(5, 8, 0.4), base * CFrame.new(0, 4, -10.2), rgb(20, 24, 28), M.Slate, { name = "Niche" })
				b:glow((base * CFrame.new(0, 9, -10.6)).Position, 1, rgb(170, 255, 210), 30, 1.4, nil, "candle")
			end
			-- the mist, and the path of flags
			b:deco(V3(room.W, 2.4, room.D), room:cf(0, 1.2, room.D / 2), rgb(70, 84, 110), M.SmoothPlastic, { transparency = 0.94, name = "Mist" })
			for k = 1, math.floor(room.D / 10) do
				b:flat(room, r(-1, 1), k * 10 - 4, r(6, 8), r(4, 6), rgb(76, 78, 80), M.Slate, 0, r(-0.15, 0.15))
			end
			-- lanterns on stakes along the path's edge
			b:sides(room, 46, function(base)
				b:lamppost((base * CFrame.new(0, 0, -9)).Position, 7, IRON, rgb(255, 210, 150), "lamp_post")
			end)
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the moon gate: a great round arch of stone at the far end, the moon's light in it
			b:deco(V3(1.6, 34, 34), room:cf(0, 18, D - 2) * CFrame.Angles(0, math.rad(90), 0), STONE, M.Slate, { shape = CYL, name = "MoonGate", role = "rose_window" })
			local glass = b:deco(V3(1.8, 28, 28), room:cf(0, 18, D - 2.2) * CFrame.Angles(0, math.rad(90), 0), pale(b.accent, 0.5), M.Neon, { shape = CYL, transparency = 0.25, name = "MoonGate" })
			b:light(glass, rgb(220, 230, 255), 60, 2.2)
			for side = -1, 1, 2 do
				b:statue(room:cf(side * 22, 0, D) * CFrame.Angles(0, math.pi, 0), 12, STONE, M.Slate, 5)
				b:grave(room:cf(side * 32, 0, D - 5) * CFrame.Angles(0, math.pi, 0), STONE, M.Slate, 0.2)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
