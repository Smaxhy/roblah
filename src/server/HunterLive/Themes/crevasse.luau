--[[
	THE GLACIER CREVASSE (C-A): a crack in a glacier, a long way down. Walls of deep blue ice
	going up out of sight to a thin slit of pale sky, layered in bands of old snow, seracs leaning
	out, snow bridges over the drops, frozen climbers' ropes, and the glacier groaning.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local ICE, DEEP, SNOW = rgb(100, 156, 204), rgb(40, 80, 150), rgb(200, 210, 222)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(40, 8, 14) else rgb(14, 30, 60), if b.red then rgb(90, 20, 30) else rgb(30, 70, 120))
		-- the slit of sky far above, down the middle of everything
		b:deco(V3(14, 1, size.Z), CFrame.new(mid.X, mid.Y - 3, mid.Z), if b.red then rgb(255, 130, 130) else rgb(210, 235, 255), M.Neon, { name = "SkySlit" })
		-- the crevasse walls rising beyond the rooms, all the way up
		for side = -1, 1, 2 do
			b:deco(V3(40, 120, size.Z), CFrame.new(mid.X + side * (size.X / 2 - 40), rooms[1].floorY + 60, mid.Z), DEEP, M.Glacier, { name = "IceWall" })
		end
	end
	return {
		names = { halls = { "The Blue Drop", "The Snow Bridge", "The Serac Hall", "The Bottom of the Crack" }, boss = "The Glacier's Heart", ["break"] = "The Icefall" },
		floor = { rgb(170, 188, 204), M.Snow },
		wall = { rgb(70, 120, 180), M.Glacier },
		trim = { rgb(170, 210, 240), M.Ice },
		light = rgb(170, 220, 255),
		bright = 3.4,
		sky = true,
		skybox = sky,
		door = "slab",
		doorColor = rgb(150, 200, 240),
		doorMaterial = M.Ice,
		doorTransparency = 0.3,
		arch = "arch_ice",
		void = { rgb(10, 30, 70), M.Glacier, 0 },
		islandRock = { rgb(80, 140, 200), M.Glacier },
		hazard = { id = "rocks", name = "Crumbling ice", shape = "drop", status = "stun", color = rgb(190, 230, 255) },
		pieces = { pillar = "ice", cover = "icerock" },
		dress = function(b: any, room: any)
			local r = b.rand
			-- the ice walls: towering slabs in bands of blue, leaning in, snow on their ledges
			b:allWalls(room, 16, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				local h = if tall then r(room.H * 0.8, room.H + 20) else r(14, 26)
				local lean = math.min(1, 40 / h)
				local slab = b:solid(V3(r(12, 16), h, r(4, 6)), base * CFrame.new(r(-1, 1), h / 2 - 1, -2.5) * CFrame.Angles(r(0.02, 0.06) * lean, 0, r(-0.03, 0.03)), ICE:Lerp(DEEP, r(0.1, 0.6)), M.Glacier, { name = "Serac", role = "ice_mass" })
				local _ = slab
				if tall then
					for k = 1, 2 do
						b:deco(V3(r(10, 14), 0.8, 2), base * CFrame.new(r(-2, 2), k * h / 3, -5.6), SNOW, M.Snow, { name = "SnowBand" })
					end
				end
				if (i + room.index) % 4 == 0 then
					b:crystals((base * CFrame.new(r(-3, 3), 0, -r(6, 7))).Position, r(5, 8), pale(room.S.light, 0.3), 32, true)
				end
			end)
			-- a frozen rope down a wall, its pitons
			b:sides(room, 50, function(base)
				b:deco(V3(0.4, room.H * 0.7, 0.4), base * CFrame.new(3, room.H * 0.4, -5.4), rgb(200, 80, 50), M.Fabric, { name = "Rope", role = "rope_strand" })
			end)
			-- snow drifts on the floor, blue light coming down the crack
			for _ = 1, 4 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 26), SNOW, M.Snow, 0)
			end
			for _ = 1, 2 do
				b:shaft(room:at(r(-room.W / 6, room.W / 6), 0, r(20, room.D - 20)), room.H, r(10, 16), rgb(200, 230, 255), 0)
			end
			for _ = 1, 8 do
				local len = r(5, 12)
				b:deco(V3(1.6, len, 1.6), room:cf(r(-room.W / 2 + 8, room.W / 2 - 8), room.H - len / 2, r(6, room.D - 6)) * CFrame.Angles(0, 0.78, 0), pale(ICE, 0.4), M.Ice, { transparency = 0.15, name = "Icicle" })
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the heart of the glacier: a wall of clear ice with a light frozen deep in it
			for k = -3, 3 do
				local h = room.H - math.abs(k) * 3
				b:solid(V3(7, h, 4), room:cf(k * 7, h / 2, D - 2.5) * CFrame.Angles(0, k * 0.05, 0), pale(ICE, 0.2 + math.abs(k) * 0.05), M.Ice, { transparency = 0.3, name = "Fall", role = "ice_fall" })
			end
			local core = b:deco(V3(10, 10, 10), room:cf(0, room.H * 0.4, D - 1), rgb(220, 245, 255), M.Neon, { shape = BALL, transparency = 0.2, name = "Heart" })
			b:light(core, rgb(190, 235, 255), 60, 2.4)
			K.bossRing(b, room)
		end,
	}
end
