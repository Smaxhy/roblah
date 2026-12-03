--[[
	THE SKY ISLANDS (B-S, open sky): islands of rock and grass floating over a sea of cloud.
	Grassy islands with rocky undersides, waterfalls pouring off their edges into nothing,
	chains stretched between them that hold nothing up, wind-bent trees, a blue sky and a
	white sea of cloud far below.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local GRASS, ROCK, CLOUD, WATER = rgb(110, 170, 90), rgb(130, 120, 110), rgb(240, 244, 250), rgb(170, 220, 255)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(100, 160, 240), if b.red then rgb(200, 90, 80) else rgb(200, 230, 255))
		local r = b.rand
		-- the sea of cloud far below, other islands floating far off
		b:deco(V3(size.X, 2, size.Z), CFrame.new(mid.X, rooms[1].floorY - 70, mid.Z), CLOUD, M.Neon, { transparency = 0.15, name = "CloudSea" })
		for _ = 1, 6 do
			local side = if r() < 0.5 then -1 else 1
			local s = r(20, 40)
			b:deco(V3(s, s * 0.5, s), CFrame.new(mid.X + side * (size.X / 2 - r(20, 60)), rooms[1].floorY + r(-30, 40), mid.Z + r(-size.Z / 2, size.Z / 2)), ROCK, M.Slate, { name = "FarIsland" })
		end
	end
	return {
		names = { halls = { "The First Isle", "The Chain Crossing", "The Falling Water", "The Windward Isle" }, boss = "The Roc's Crown", ["break"] = "The Broken Isle" },
		floor = { rgb(120, 176, 96), M.Grass },
		wall = { rgb(140, 130, 120), M.Slate },
		trim = { rgb(110, 100, 92), M.Slate },
		light = rgb(255, 250, 230),
		bright = 3.8,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_rock",
		void = { CLOUD, M.Neon, 0.3 },
		islandRock = { ROCK, M.Slate },
		hazard = { id = "gusts", name = "Gusts", shape = "line", status = "stun", color = rgb(230, 240, 255) },
		-- (its walls are only there to stop a fall off the world: low, broken, the sky above them)
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a wind-bent tree
				local p = b:post(at, 20, 2.6, rgb(90, 70, 54), M.Wood, { name = "Trunk", role = "tree_dead" })
				b:deco(V3(12, 12, 12), CFrame.new(at + V3(3, 21, 0)), GRASS, M.LeafyGrass, { shape = BALL, name = "Canopy", role = "foliage_mass" })
				return p
			end,
			cover = "rock",
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- broken rock at the edges, grass tufts, a tree bent by the wind
			b:allWalls(room, 16, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				b:mass(base, r(10, 14), if tall then r(6, 14) else r(6, 12), r(4, 6), ROCK:Lerp(dark(ROCK, 0.3), r()), M.Slate)
				if tall and (i + room.index) % 3 == 0 then
					local at = (base * CFrame.new(r(-2, 2), 0, -6)).Position
					b:post(at, r(14, 20), 1.6, rgb(90, 70, 54), M.Wood, { name = "Trunk", role = "tree_dead" })
					b:deco(V3(9, 9, 9), CFrame.new(at + V3(0, r(17, 22), 0)), GRASS:Lerp(K.BLACK, r(0, 0.2)), M.LeafyGrass, { shape = BALL, name = "Canopy", role = "foliage_mass" })
				end
			end)
			-- waterfalls pouring off the walls into the void
			b:sides(room, 46, function(base)
				b:deco(V3(5, room.H + 30, 0.6), base * CFrame.new(0, (room.H - 30) / 2, -0.6), WATER, M.Neon, { transparency = 0.5, name = "Waterfall" })
			end)
			-- chains stretched across, high, from wall to wall
			for k = 1, 2 do
				b:deco(V3(room.W, 0.8, 0.8), room:cf(0, room.H - r(8, 14), room.D * k / 3), rgb(60, 60, 66), M.Metal, { name = "Chain", role = "chain" })
			end
			if not room.islands then
				for _ = 1, 4 do
					b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(10, 18), dark(GRASS, 0.15), M.Grass, 0)
				end
			end
			-- wisps of cloud drifting through
			for _ = 1, 3 do
				local s = r(14, 26)
				b:deco(V3(s, s * 0.4, s), room:cf(r(-room.W / 3, room.W / 3), r(18, room.H - 4), r(14, room.D - 14)), CLOUD, M.Neon, { transparency = 0.7, name = "Cloud" })
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the roc's crown: a spire of rock at the far edge, a nest of whole trees on it, lightning-scorched
			b:solid(V3(16, room.H * 0.7, 9), room:cf(0, room.H * 0.35, D - 4.5), ROCK, M.Slate, { name = "Spire", role = "rock_spire" })
			for k = 0, 3 do
				b:deco(V3(26, 2, 2), room:cf(0, room.H * 0.7 + k * 0.9, D - 5) * CFrame.Angles(0, (k - 1.5) * 0.25, 0), rgb(110, 84, 60), M.Wood, { name = "GreatNest", role = "stick_bundle" })
			end
			for side = -1, 1, 2 do
				b:deco(V3(5, room.H + 30, 0.6), room:cf(side * 22, (room.H - 30) / 2, D - 0.6), WATER, M.Neon, { transparency = 0.45, name = "Waterfall" })
				b:glow(room:at(side * 30, 10, D - 4), 1.8, rgb(255, 250, 220), 50, 2, BALL, "glow_bloom")
			end
			K.bossRing(b, room, 46)
		end,
	}
end
