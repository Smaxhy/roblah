--[[
	THE GLASS OF HOURS (A-S): the inside of an hourglass as big as a city block. Sand comes down in ropes
	from the roof, brass ribs hold the glass, and there isn't much left at the top.
]]
return function(K)
	local V3, rgb, M, BALL, CYL = K.V3, K.rgb, K.M, K.BALL, K.CYL
	local SAND, GOLDEN, BRASS, GLASS = rgb(178, 120, 58), rgb(255, 196, 96), rgb(150, 98, 40), rgb(40, 170, 174)
	-- sand coming down: a rope of it from h up, and the heap it makes
	local function fall(b: any, cf: CFrame, h: number, s: number, heap: number?)
		local w = heap or s -- (how wide its heap is)
		b:deco(V3(s, h, s), cf * CFrame.new(0, h / 2, 0), GOLDEN, M.Neon, { name = "SandFall", role = false, transparency = 0.25 })
		for k = 0, 2 do
			b:deco(V3(1.6, w * (9 - k * 2.4), w * (9 - k * 2.4)), cf * CFrame.new(0, 0.7 + k * 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), SAND, M.Sand, { shape = CYL, name = "SandHeap", role = false, shadow = k == 2 })
		end
	end
	local function glassPanel(b: any, base: CFrame, w: number, h: number)
		b:deco(V3(w, h, 0.7), base * CFrame.new(0, h / 2 + 2, -0.8), GLASS, M.Glass, { name = "GlassWall", role = false, transparency = 0.45 })
		b:deco(V3(w, h * 0.5, 0.5), base * CFrame.new(0, h * 0.25 + 2, -0.3), SAND, M.Sand, { name = "SandBehind", role = false })
		for s = -1, 1, 2 do
			b:deco(V3(1.6, h + 5, 2.6), base * CFrame.new(s * (w / 2 + 0.6), h / 2 + 2, -1.2), BRASS, M.Metal, { name = "BrassRib", role = false, shadow = true })
		end
		b:deco(V3(w + 3, 1.6, 2.8), base * CFrame.new(0, h + 3, -1.2), BRASS, M.Metal, { name = "BrassBand", role = false })
	end
	return {
		names = { halls = { "The First Hour", "The Slow Half", "The Hall of Minutes", "What's Left" }, boss = "The Neck of the Glass", ["break"] = "The Spilled Hour" },
		floor = { rgb(122, 82, 58), M.Sandstone }, -- (dark terracotta, for the sand and the red marks to show on)
		wall = { rgb(78, 52, 86), M.Sandstone },
		roof = { rgb(48, 36, 64), M.Sandstone },
		trim = { BRASS, M.Metal },
		bands = { { 3, 1.2, BRASS, M.Metal }, { -7, 1.6, BRASS, M.Metal } },
		light = rgb(255, 200, 124),
		bright = 2.3,
		door = "slab", doorColor = BRASS, doorMaterial = M.Metal,
		arch = "arch_stone",
		hazard = { id = "sandfalls", name = "Falling sand", shape = "circle", status = "sinking", color = rgb(255, 214, 130) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- an hourglass from floor to roof: two bells of glass and the sand between them
				local h = room.H
				for s = -1, 1, 2 do
					b:deco(V3(h * 0.4, 7.6, 7.6), CFrame.new(at + V3(0, h / 2 + s * h * 0.24, 0)) * CFrame.Angles(0, 0, math.rad(90)), GLASS, M.Glass, { shape = CYL, name = "Bell", role = false, transparency = 0.5 })
					b:deco(V3(1.8, 10, 10), CFrame.new(at + V3(0, if s < 0 then 0.9 else h - 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "BellCap", role = false })
				end
				b:deco(V3(h * 0.2, 6.4, 6.4), CFrame.new(at + V3(0, h * 0.12 + 1.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), SAND, M.Sand, { shape = CYL, name = "BellSand", role = false })
				b:deco(V3(0.7, h * 0.4, 0.7), CFrame.new(at + V3(0, h * 0.4, 0)), GOLDEN, M.Neon, { name = "Trickle", role = false })
				return b:post(at, h, 3, BRASS, M.Metal, { name = "Spindle", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a fallen numeral, half buried
				b:deco(V3(1.8, 8, 2), cf * CFrame.new(-2.4, 3.4, 0) * CFrame.Angles(0, 0, 0.36), BRASS, M.Metal, { name = "Numeral", role = false, shadow = true })
				b:deco(V3(1.8, 8, 2), cf * CFrame.new(1.4, 3.4, 0) * CFrame.Angles(0, 0, -0.36), BRASS, M.Metal, { name = "Numeral", role = false, shadow = true })
				return b:solid(V3(9, 3, 5), cf * CFrame.new(0, 1.1, 0), SAND, M.Sand, { name = "Drift", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			local h = math.min(room.H - 7, 26)
			b:sides(room, if room.kind == "break" then 28 else 21, function(base, i)
				if (i + room.index) % 3 == 2 then
					fall(b, base * CFrame.new(0, 0, -5), room.H, r(1.4, 2))
					-- the hour, in brass, on the wall behind
					b:deco(V3(1.6, 9, 1), base * CFrame.new(-2.6, 14, -0.8), BRASS, M.Metal, { name = "Hour", role = false })
					b:deco(V3(1.6, 9, 1), base * CFrame.new(2.6, 14, -0.8), BRASS, M.Metal, { name = "Hour", role = false })
					b:deco(V3(8, 1.2, 1), base * CFrame.new(0, 18.6, -0.8), BRASS, M.Metal, { name = "Hour", role = false })
				else
					glassPanel(b, base, 15, h)
				end
			end)
			b:ends(room, 26, function(base, _i)
				glassPanel(b, base, 14, h)
			end)
			-- drifts across the floor, and a dial's lines under them
			for k = 0, 5 do
				local a = k / 6 * math.pi
				b:flat(room, 0, room.D / 2, 0.8, math.min(room.W, room.D) * 0.8, BRASS, M.Metal, 0.1, a)
			end
			for _ = 1, 4 do
				b:pool(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(9, 16), SAND, M.Sand, 0, SAND:Lerp(room.S.floor[1], 0.6))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a small glass on a chain, its sand alight
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), BRASS, M.Metal, { name = "Chain", role = "chain" })
			b:deco(V3(0.9, 4.6, 4.6), CFrame.new(at + V3(0, 3.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "GlassCap", role = false })
			b:deco(V3(4.6, 3.4, 3.4), CFrame.new(at + V3(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GLASS, M.Glass, { shape = CYL, name = "GlassBell", role = false, transparency = 0.5 })
			return b:deco(V3(2, 2, 2), CFrame.new(at - V3(0, 1.4, 0)), GOLDEN, M.Neon, { shape = BALL, name = "LitSand", role = "glow_bloom" })
		end,
		bossGrow = 1.4, -- (it is written big already: grown any more it stands out over the floor)
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			local h = math.min(H - 2, 46)
			-- the glass itself: two great bells, nearly empty and nearly full, and the rope of sand between
			for s = -1, 1, 2 do
				for k = 0, 3 do
					local w = 30 - k * 6.6
					b:deco(V3(h * 0.115, w, w * 0.5), room:cf(0, h / 2 + s * (h * 0.44 - k * h * 0.115), D - 6) * CFrame.Angles(0, 0, math.rad(90)), GLASS, M.Glass, { shape = CYL, name = "GreatBell", role = false, transparency = 0.45 })
				end
				b:deco(V3(3, 36, 16), room:cf(0, h / 2 + s * h * 0.5, D - 7) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { name = "GreatCap", role = false, shadow = true })
				b:solid(V3(4, h, 4), room:cf(s * 19, h / 2, D - 7), BRASS, M.Metal, { name = "GreatPost", role = false })
				fall(b, room:cf(s * 34, 0, D - 3), H, 2.2, 1.1)
			end
			for k = 0, 2 do
				b:deco(V3(h * 0.1, 26 - k * 8, 12 - k * 3), room:cf(0, 4 + k * h * 0.1, D - 6.4) * CFrame.Angles(0, 0, math.rad(90)), SAND, M.Sand, { shape = CYL, name = "GreatSand", role = false })
			end
			b:deco(V3(1.8, h * 0.7, 1.8), room:cf(0, h * 0.42, D - 7), GOLDEN, M.Neon, { name = "SandFall", role = false })
			b:glow(room:at(0, h / 2, D - 11), 3.6, GOLDEN, 64, 2.6, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
