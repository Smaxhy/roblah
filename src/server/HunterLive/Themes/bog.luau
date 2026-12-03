--[[
	THE MIRE (D-C): a bog of black water and dead wood, at night. Islands of moss over water the
	colour of tea, drowned trees hung with grey beards, reeds in clumps, rotten boardwalk planks,
	and will-o'-wisps out over the water that move when you do. Between the islands, the mud.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local BARK, MOSS, REED = rgb(56, 50, 40), rgb(86, 104, 60), rgb(120, 120, 70)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(46, 12, 14) else rgb(16, 22, 20), if b.red then rgb(80, 30, 26) else rgb(40, 52, 44))
		local r = b.rand
		-- a low fog bank all round, and wisps of light far off
		for side = -1, 1, 2 do
			b:deco(V3(8, 30, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 30), rooms[1].floorY + 14, mid.Z), rgb(120, 140, 120), M.SmoothPlastic, { transparency = 0.7, name = "Fog" })
		end
		for _ = 1, 8 do
			local side = if r() < 0.5 then -1 else 1
			b:deco(V3(1.6, 1.6, 1.6), CFrame.new(mid.X + side * (size.X / 2 - r(10, 60)), rooms[1].floorY + r(6, 30), mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(190, 255, 170), M.Neon, { shape = BALL, name = "Wisp" })
		end
	end
	return {
		names = { halls = { "The Black Water", "The Drowned Trees", "The Reed Beds", "The Wisp Lights" }, boss = "The Hag's Pool", ["break"] = "The Flooded Field" },
		floor = { rgb(70, 78, 48), M.Grass },
		wall = { rgb(48, 46, 36), M.Mud },
		trim = { rgb(64, 54, 40), M.Wood },
		light = rgb(200, 255, 170),
		bright = 3,
		sky = true,
		skybox = sky,
		door = "light",
		arch = "arch_timber",
		void = { rgb(40, 34, 22), M.Mud, 0 },
		islandRock = { rgb(58, 48, 34), M.Mud },
		hazard = { id = "mud", name = "Sucking mud", shape = "circle", status = "chill", color = rgb(130, 110, 60) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a drowned tree, its beard of moss hanging
				local p = b:post(at, 24, 5, BARK, M.Wood, { name = "DeadTree", role = "tree_dead" })
				b:deco(V3(3, 9, 3), CFrame.new(at + V3(2.6, 14, 0)), rgb(150, 156, 130), M.Fabric, { transparency = 0.2, name = "Moss", role = "moss_hang" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a rotten stump
				return b:post(cf.Position, 3.4, 6, BARK, M.Wood, { name = "Stump", role = "palisade_log" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- the water between everything (only seen), dead trees and reeds by the banks
			if not room.islands then
				b:deco(V3(room.W, 0.12, room.D), room:cf(0, 0.25, room.D / 2), rgb(40, 50, 30), M.Glass, { transparency = 0.4, name = "Water" })
			end
			b:allWalls(room, 15, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				b:mass(base, r(10, 13), r(4, 8), r(4, 6), MOSS:Lerp(rgb(50, 46, 34), r()), M.Grass)
				if tall and (i + room.index) % 3 == 0 then
					local at = base * CFrame.new(r(-2, 2), 0, -5)
					local h = r(18, 28)
					b:post(at.Position, h, 2.6, BARK, M.Wood, { name = "DeadTree", role = "tree_dead" })
					b:deco(V3(10, 0.8, 0.8), at * CFrame.new(-3, h * 0.7, 0) * CFrame.Angles(0, r(0, 3), 0.3), BARK, M.Wood, { name = "DeadTree", role = "branch_bare" })
					b:deco(V3(2.4, 8, 2.4), at * CFrame.new(-2, h * 0.7 - 4, 0), rgb(150, 156, 130), M.Fabric, { transparency = 0.25, name = "Moss", role = "moss_hang" })
				elseif i % 2 == 0 then
					b:stalks((base * CFrame.new(r(-3, 3), 0, -5)).Position, 4, r(6, 10), 0.4, REED, M.Grass, "bamboo_stalk")
				end
			end)
			-- a rotten boardwalk along one side, half sunk
			for k = 1, math.floor(room.D / 18) do
				b:solid(V3(8, 0.8, 7), room:cf(-(room.W / 2 - 5), 0.4, k * 18 - 6) * CFrame.Angles(r(-0.06, 0.06), r(-0.15, 0.15), 0), rgb(92, 74, 52), M.WoodPlanks, { shadow = false, name = "Boardwalk", role = "plank_deck" })
			end
			-- the wisps out over the water
			for _ = 1, 4 do
				b:glow(room:at(r(-room.W / 3, room.W / 3), r(15, 22), r(16, room.D - 16)), 1.4, rgb(190, 255, 170), 32, 1.3, BALL, "glow_bloom")
			end
			-- lily pads, and the mist on the water
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0.2, r(18, room.D - 18)), r(5, 9), rgb(70, 110, 60), M.Grass, 0)
			end
			b:deco(V3(room.W, 2, room.D), room:cf(0, 1, room.D / 2), rgb(180, 200, 180), M.SmoothPlastic, { transparency = 0.88, name = "Mist" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the hag's pool: a ring of drowned trees round black water at the far end, wisps in them
			b:disc(room:at(0, 0, D - 16), 40, rgb(22, 30, 18), M.Glass, 0.1)
			for k = -3, 3 do
				if k ~= 0 then
					local h = 22 + (3 - math.abs(k)) * 3
					local at = room:at(k * 9, 0, D - 4)
					b:post(at, h, 3, BARK, M.Wood, { name = "DeadTree", role = "tree_dead" })
					b:deco(V3(2.4, 8, 2.4), CFrame.new(at + V3(1.6, h - 6, 0)), rgb(150, 156, 130), M.Fabric, { transparency = 0.25, name = "Moss", role = "moss_hang" })
					b:glow(at + V3(0, h + 1.5, 0), 1.2, rgb(190, 255, 170), 34, 1.4, BALL, "glow_bloom")
				end
			end
			K.bossRing(b, room, 46)
		end,
	}
end
