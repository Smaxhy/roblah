--[[
	THE IRON WARCAMP (C-A, open red sky): an orc war camp on a plain of red dust. Rows of hide tents,
	war banners on spears, barricades of sharpened stakes, half-built siege engines, iron racks
	of weapons, bonfires, a dusty red sky with smoke on it. Not the timber fort: an army in the open.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local HIDE, WOOD, IRON, CLOTH = rgb(150, 116, 84), rgb(96, 68, 44), rgb(70, 66, 66), rgb(140, 30, 26)
	local function sky(b: any, rooms: { any })
		local mid, size = K.skybox(b, rooms, if b.red then rgb(90, 14, 16) else rgb(120, 60, 40), if b.red then rgb(160, 40, 30) else rgb(210, 130, 80))
		local r = b.rand
		-- smoke from the camp's fires, rising in columns far off
		for _ = 1, 6 do
			local side = if r() < 0.5 then -1 else 1
			b:deco(V3(r(12, 20), 90, r(12, 20)), CFrame.new(mid.X + side * (size.X / 2 - r(20, 60)), rooms[1].floorY + 45, mid.Z + r(-size.Z / 2, size.Z / 2)), rgb(70, 60, 56), M.SmoothPlastic, { transparency = 0.6, name = "Smoke" })
		end
	end
	local function tent(b: any, base: CFrame, w: number, color: Color3)
		-- a ridge tent of hides, end on to the wall, its pole showing
		for s = -1, 1, 2 do
			b:solid(V3(w / 2, 1, 9), base * CFrame.new(s * w / 4, 3.4, -5) * CFrame.Angles(0, 0, -s * 0.75), color, M.Fabric, { name = "Tent", role = "tent_hide" })
		end
		b:deco(V3(0.6, 7.8, 0.6), base * CFrame.new(0, 3.9, -9.4), WOOD, M.Wood, { name = "TentPole" })
	end
	return {
		names = { halls = { "The Tent Lines", "The Muster Ground", "The Siege Yard", "The Banner Row" }, boss = "The Warlord's Ground", ["break"] = "The Burned Camp" },
		floor = { rgb(150, 92, 64), M.Ground },
		wall = { rgb(110, 74, 50), M.Rock },
		trim = { rgb(70, 50, 34), M.Wood },
		light = rgb(255, 160, 90),
		bright = 4.2,
		sky = true,
		skybox = sky,
		door = "bars",
		doorColor = IRON,
		arch = "arch_timber",
		hazard = { id = "firepots", name = "Fire pots", shape = "circle", status = "burn", color = rgb(255, 120, 40) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a war banner on a tall spear
				local p = b:post(at, 28, 1.6, WOOD, M.Wood, { name = "Standard", role = "banner_pole" })
				b:deco(V3(6, 12, 0.3), CFrame.new(at + V3(3.4, 21, 0)), CLOTH, M.Fabric, { name = "Standard", role = "banner_cloth" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				-- a barricade of sharpened stakes
				return b:solid(V3(10, 4.4, 3), cf * CFrame.new(0, 2.2, 0), WOOD, M.Wood, { name = "Barricade", role = "spike_barricade" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- tents and weapon racks down the sides, a stake wall behind them
			b:sides(room, 18, function(base, i)
				local kind = (i + room.index) % 3
				if kind == 0 then
					tent(b, base, 10, HIDE:Lerp(rgb(110, 80, 60), r()))
				elseif kind == 1 then
					b:box(base, 10, 6, 1.4, IRON, M.Metal, 2, 0, "Rack", "weapon_rack")
					b:deco(V3(0.4, 7, 0.4), base * CFrame.new(-3, 4, -2.8) * CFrame.Angles(0, 0, 0.2), rgb(170, 170, 176), M.Metal, { name = "Spear" })
					b:deco(V3(0.4, 7, 0.4), base * CFrame.new(3, 4, -2.8) * CFrame.Angles(0, 0, -0.2), rgb(170, 170, 176), M.Metal, { name = "Spear" })
				else
					b:solid(V3(9, 3.4, 3), base * CFrame.new(0, 1.7, -4) * CFrame.Angles(0, r(-0.2, 0.2), 0), WOOD, M.Wood, { name = "Barricade", role = "spike_barricade" })
				end
			end)
			b:allWalls(room, 12, function(base)
				b:post((base * CFrame.new(0, 0, -0.8)).Position, r(9, 13), 1.4, WOOD:Lerp(K.BLACK, r(0, 0.3)), M.Wood, { name = "Stake", role = "palisade_log", tilt = CFrame.Angles(0, 0, r(-0.12, 0.12)) })
			end)
			-- bonfires down the ends, a siege engine half built in some rooms
			b:ends(room, 30, function(base)
				b:brazier(base, room.S.light, 5, 4)
			end, 24)
			b:sides(room, 42, function(base)
				b:lamppost((base * CFrame.new(0, 0, -9.4)).Position, 9, WOOD, room.S.light, "torch_sconce")
			end)
			if room.index % 2 == 0 then
				local s = if room.index % 4 == 0 then -1 else 1
				local base = room:cf(s * room.W / 2, 0, room.D * 0.55) * CFrame.Angles(0, s * math.pi / 2, 0)
				if b:freeWall(room, if s < 0 then "left" else "right", room.D * 0.55, 16) then
					b:solid(V3(16, 3, 8), base * CFrame.new(0, 1.5, -5), WOOD, M.WoodPlanks, { name = "Siege", role = "plank_deck" })
					b:deco(V3(2, 22, 2), base * CFrame.new(0, 12, -5) * CFrame.Angles(0, 0, 0.5), WOOD, M.Wood, { name = "Siege", role = "crane_jib" })
				end
			end
			-- trampled dust, wheel ruts, the war banners' shadows
			for k = 1, 2 do
				b:flat(room, (k - 1.5) * 16, room.D / 2, 2, room.D - 6, dark(room.S.floor[1], 0.2), M.Ground)
			end
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(16, room.D - 16)), r(14, 26), dark(room.S.floor[1], 0.1), M.Ground, 0)
			end
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the warlord's ground: a platform of iron and timber, a throne of shields, a wall of banners
			b:solid(V3(32, 2.4, 9), room:cf(0, 1.2, D - 5), IRON, M.Metal, { name = "Platform", role = "plank_deck" })
			b:solid(V3(10, 8, 4), room:cf(0, 6.4, D - 3), dark(HIDE, 0.2), M.Fabric, { name = "Throne", role = "hide_seat" })
			for k = -2, 2 do
				b:deco(V3(0.5, 4, 4), room:cf(k * 2.6, 11, D - 1.2) * CFrame.Angles(0, math.rad(90), 0), if k % 2 == 0 then CLOTH else IRON, M.Metal, { shape = CYL, name = "Shield", role = "shield_round" })
			end
			for side = -1, 1, 2 do
				b:post(room:at(side * 20, 0, D - 3), 32, 1.4, WOOD, M.Wood, { name = "Standard", role = "banner_pole" })
				b:deco(V3(8, 16, 0.3), room:cf(side * 20, 22, D - 3.8), CLOTH, M.Fabric, { name = "Standard", role = "banner_cloth" })
				b:brazier(room:cf(side * 32, 0, D) * CFrame.Angles(0, math.pi, 0), room.S.light, 5, 6)
			end
			K.bossRing(b, room, 46)
		end,
	}
end
