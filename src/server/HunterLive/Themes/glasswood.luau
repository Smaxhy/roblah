--[[
	THE GLASS WOOD (S, open sky): a forest that turned to glass in a night. Trunks you can see through,
	leaves like panes, birds stopped in the branches, storm light in all of it, green moss that lived.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local GLASS, EDGE, MOSS, VIOLET = rgb(150, 206, 214), rgb(220, 246, 250), rgb(92, 128, 104), rgb(196, 160, 255)
	local function tree(b: any, at: Vector3, h: number, k: number, solid: boolean?): BasePart
		local make = if solid then b.solid else b.deco
		local p = make(b, V3(2.8, h, 2.8), CFrame.new(at + V3(0, h / 2, 0)) * CFrame.Angles(0, k, 0), GLASS, M.Glass, { name = "GlassTrunk", role = "crystal_shard", transparency = 0.18, shadow = true })
		for j = 0, 3 do
			b:deco(V3(0.4, 8.5, 6), CFrame.new(at + V3(0, h * 0.86, 0)) * CFrame.Angles(0, k + j * math.pi / 2, 0) * CFrame.new(4, j % 2 * 2, 0) * CFrame.Angles(0, 0, 0.9), if j % 2 == 0 then EDGE else GLASS, M.Glass, { name = "GlassLeaf", role = false, transparency = 0.3 })
		end
		return p
	end
	return {
		names = { halls = { "The Ringing Path", "The Stopped Birds", "The Clear Glade", "The Deep Panes" }, boss = "Where It Was Struck", ["break"] = "The Shattered Ride" },
		floor = { rgb(108, 134, 122), M.Grass },
		wall = { rgb(104, 128, 146), M.Slate },
		trim = { GLASS, M.Glass },
		light = rgb(206, 236, 255),
		bright = 3,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, if b.red then rgb(120, 30, 30) else rgb(58, 66, 110), if b.red then rgb(200, 90, 80) else rgb(150, 150, 196))
			-- a bolt that never finished falling
			for k = 0, 3 do
				b:deco(V3(3, 48, 3), CFrame.new(mid.X + (k % 2) * 16 - 8, rooms[1].floorY + 90 + k * 42, mid.Z - size.Z * 0.42) * CFrame.Angles(0, 0, (k % 2 * 2 - 1) * 0.35), rgb(226, 226, 255), M.Neon, { name = "Bolt", role = false })
			end
		end,
		door = "light", arch = "arch_ice",
		void = { rgb(150, 190, 230), M.Neon, 0.45 }, islandRock = { MOSS, M.Grass },
		hazard = { id = "glassrain", name = "Glass rain", shape = "drop", status = "bleed", color = rgb(200, 240, 255) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				return tree(b, at, 22, math.abs(at.X) % 3, true)
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a log of glass, moss on it
				b:deco(V3(8, 0.8, 3), cf * CFrame.new(0, 4.2, 0), MOSS, M.Grass, { name = "Moss", role = false })
				return b:solid(V3(9, 4, 4), cf * CFrame.new(0, 2, 0), GLASS, M.Glass, { name = "GlassLog", role = "ice_mass", transparency = 0.1 })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 21 else 17, function(base, i)
				tree(b, (base * CFrame.new(r(-2, 2), 0, -6)).Position, r(16, 24), i * 1.3, i % 2 == 0)
				if i % 3 == 0 then
					b:mass(base, 12, r(6, 12), 5, rgb(96, 116, 130), M.Slate)
				elseif i % 3 == 1 then
					-- a bird, stopped
					local at = base * CFrame.new(3, r(10, 15), -9)
					b:deco(V3(1, 1, 2.4), at, EDGE, M.Glass, { name = "StoppedBird", role = false })
					b:deco(V3(4.6, 0.2, 1.3), at * CFrame.Angles(0, 0, 0.3), EDGE, M.Glass, { name = "StoppedBird", role = false })
				end
			end)
			b:ends(room, 22, function(base, i)
				tree(b, (base * CFrame.new(0, 0, -6)).Position, r(16, 22), i, true)
				b:crystals((base * CFrame.new(6, 0, -5)).Position, r(3, 5), VIOLET, if i % 2 == 0 then 24 else nil, true)
			end)
			for _ = 1, 5 do
				b:disc(room:at(r(-room.W * 0.36, room.W * 0.36), 0, r(18, room.D - 18)), r(9, 18), if r() < 0.5 then rgb(170, 206, 214) else MOSS, if r() < 0.5 then M.Glass else M.Grass, 0.1)
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the struck tree: split to the root, the light still going down the middle of it
			for side = -1, 1, 2 do
				b:solid(V3(8, room.H * 0.8, 8), room:cf(side * 6.4, room.H * 0.38, D - 6) * CFrame.Angles(0, 0, -side * 0.16), GLASS, M.Glass, { name = "SplitTrunk", role = "crystal_shard", transparency = 0.12 })
				for k = 0, 2 do
					b:deco(V3(0.6, 18, 12), room:cf(side * (18 + k * 6), room.H * 0.66 + k * 3, D - 7) * CFrame.Angles(0, k * 0.5, side * -1), if k % 2 == 0 then EDGE else GLASS, M.Glass, { name = "GreatLeaf", role = false, transparency = 0.25 })
				end
				tree(b, room:at(side * 34, 0, D - 9), 26, side, true)
			end
			b:deco(V3(1.6, room.H * 0.74, 1.2), room:cf(0, room.H * 0.4, D - 7), rgb(236, 230, 255), M.Neon, { name = "Bolt", role = false })
			b:glow(room:at(0, 14, D - 11), 3, VIOLET, 62, 2.6, BALL, "glow_bloom")
			K.bossRing(b, room, 48)
		end,
	}
end
