--[[
	THE DYING STAR (SS+, open sky): black plates floating on white fire. Cooled crust underfoot with
	the light coming through the cracks, prominences frozen in arches, slag, and the core still burning.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local CRUST, FIRE, WHITEHOT, ASH = rgb(92, 72, 74), rgb(255, 150, 54), rgb(255, 240, 200), rgb(136, 112, 106)
	-- an arch of fire that never fell back
	local function arch(b: any, cf: CFrame, s: number)
		for k = 0, 4 do
			local a = math.pi * (k + 0.5) / 5
			b:deco(V3(s * 0.66, 1.7, 1.7), cf * CFrame.new(-math.cos(a) * s, math.sin(a) * s, 0) * CFrame.Angles(0, 0, math.pi / 2 - a), if k % 2 == 0 then FIRE else WHITEHOT, M.Neon, { name = "Prominence", role = false, transparency = 0.08 })
		end
	end
	return {
		names = { halls = { "The Outer Crust", "The Arch of Fire", "The Last Hour", "The Thin Plates" }, boss = "The Core", ["break"] = "The Flare Scar" },
		floor = { rgb(112, 92, 90), M.Basalt },
		wall = { CRUST, M.CrackedLava },
		trim = { rgb(170, 110, 74), M.Basalt },
		light = rgb(255, 214, 150),
		bright = 3.2,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, rgb(46, 26, 40), rgb(226, 118, 56))
			b:deco(V3(size.X, 2, size.Z), CFrame.new(mid.X, rooms[1].floorY - 60, mid.Z), rgb(255, 176, 84), M.Neon, { transparency = 0.1, name = "WhiteFire", role = false })
		end,
		door = "light", arch = "arch_rock",
		void = { rgb(255, 190, 100), M.Neon, 0.1 }, islandRock = { CRUST, M.Basalt },
		hazard = { id = "flares", name = "Flares", shape = "line", status = "burn", color = rgb(255, 190, 100) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				b:deco(V3(0.5, 18, 0.5), CFrame.new(at + V3(0.6, 11, -3)) * CFrame.Angles(0, 0, 0.12), WHITEHOT, M.Neon, { name = "Crack", role = false })
				return b:solid(V3(6.4, 25, 6.4), CFrame.new(at + V3(0, 12.5, 0)) * CFrame.Angles(0, 0.5, 0), CRUST, M.Basalt, { name = "Slag", role = "rock_spire" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(6, 0.4, 0.5), cf * CFrame.new(0, 5.1, 0) * CFrame.Angles(0, 0.4, 0), FIRE, M.Neon, { name = "Crack", role = false })
				return b:solid(V3(9, 5, 6), cf * CFrame.new(0, 2.4, 0), CRUST, M.Basalt, { name = "Plate", role = "rock_mass" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:allWalls(room, 18, function(base, i, _n, side)
				local tall = side == "left" or side == "right"
				if tall and (i + room.index) % 4 == 1 then
					arch(b, base * CFrame.new(0, 0, -5), r(9, 12))
				else
					b:mass(base, r(11, 15), if tall then r(9, 20) else r(8, 13), r(5, 7), CRUST:Lerp(ASH, r(0, 0.5)), M.Basalt)
					if i % 2 == 0 then
						b:deco(V3(r(5, 8), 0.5, 0.4), base * CFrame.new(0, r(3, 6), -7.2) * CFrame.Angles(0, 0, r(-0.7, 0.7)), FIRE, M.Neon, { name = "Crack", role = false })
					end
				end
			end)
			if not room.islands then
				-- the light coming up between the plates
				for _ = 1, 7 do
					b:flat(room, r(-room.W * 0.36, room.W * 0.36), r(16, room.D - 16), r(14, 26), r(0.7, 1.5), if r() < 0.4 then WHITEHOT else FIRE, M.Neon, 0.05, r(0, 3))
				end
				for _ = 1, 3 do
					b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), r(12, 20), ASH, M.Basalt, 0)
				end
			end
		end,
		bossGrow = 1.3,
		boss = function(b: any, room: any)
			local D = room.D
			-- the core: a ball of white light in a cage of black plates, arches of fire off either side
			b:glow(room:at(0, room.H * 0.44, D + 3), 22, WHITEHOT, 66, 2.6, BALL, "glow_bloom")
			for k = 0, 5 do
				local a = k * math.pi / 3 + 0.3
				b:deco(V3(13, 11, 3), room:cf(math.cos(a) * 16, room.H * 0.44 + math.sin(a) * 15, D - 4.5) * CFrame.Angles(0, 0, a + math.pi / 2), CRUST, M.Basalt, { name = "Plate", role = "rock_mass", shadow = true })
			end
			for side = -1, 1, 2 do
				arch(b, room:cf(side * 34, 0, D - 5), 13)
				b:solid(V3(12, 12, 8), room:cf(side * 18, 5, D - 5), CRUST, M.Basalt, { name = "Slag", role = "rock_mass" })
			end
			K.bossRing(b, room, 50)
		end,
	}
end
