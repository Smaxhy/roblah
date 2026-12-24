--[[
	THE GIANT'S PANTRY (E): shelves like buildings, jars you could stand in, cheeses like cartwheels,
	a ladle for a bridge. Lit through one warm crack under a door. Everything is something you know,
	twenty times too big.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local WOOD, CHEESE, RIND, STEEL = rgb(160, 116, 74), rgb(244, 196, 84), rgb(206, 132, 50), rgb(190, 194, 202)
	local JAM = { rgb(196, 50, 70), rgb(238, 150, 50), rgb(110, 60, 130), rgb(110, 160, 70) }
	local function jar(b: any, base: CFrame, s: number, k: number, solid: boolean?): BasePart
		local make = if solid then b.solid else b.deco
		local up = CFrame.Angles(0, 0, math.rad(90))
		local p = make(b, V3(s * 1.2, s, s), base * CFrame.new(0, s * 0.6, 0) * up, JAM[k % 4 + 1], M.Glass, { shape = CYL, name = "Jar", role = false, shadow = true, transparency = 0.12 })
		b:deco(V3(s * 0.2, s * 1.06, s * 1.06), base * CFrame.new(0, s * 1.3, 0) * up, rgb(236, 226, 200), M.Fabric, { shape = CYL, name = "JarLid", role = false })
		b:deco(V3(s * 0.6, s * 0.4, 0.2), base * CFrame.new(0, s * 0.6, -s * 0.5), rgb(246, 238, 216), M.SmoothPlastic, { name = "Label", role = false })
		return p
	end
	local function cheese(b: any, base: CFrame, s: number): BasePart
		local p = b:solid(V3(s * 0.4, s, s), base * CFrame.new(0, s * 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), CHEESE, M.SmoothPlastic, { shape = CYL, name = "Cheese", role = false })
		b:deco(V3(s * 0.3, s * 1.03, s * 1.03), base * CFrame.new(0, s * 0.18, 0) * CFrame.Angles(0, 0, math.rad(90)), RIND, M.SmoothPlastic, { shape = CYL, name = "Rind", role = false })
		return p
	end
	return {
		names = { halls = { "The Bottom Shelf", "The Jam Aisle", "The Flour Hills", "The Cheese Store" }, boss = "The Cold Larder", ["break"] = "The Split Sack" },
		floor = { rgb(148, 115, 79), M.WoodPlanks },
		wall = { rgb(206, 176, 134), M.Plaster },
		roof = { rgb(130, 96, 64), M.WoodPlanks },
		trim = { rgb(140, 100, 64), M.Wood },
		bands = { { 14, 1.6, WOOD, M.Wood }, { 27, 1.6, WOOD, M.Wood } },
		light = rgb(255, 218, 156),
		bright = 2.2,
		door = "slab", doorColor = rgb(150, 106, 66), doorMaterial = M.Wood,
		arch = "arch_timber",
		hazard = { id = "cheeses", name = "Rolling cheeses", shape = "line", status = "stun", color = rgb(255, 206, 90) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a table leg: a tower with a turned foot
				b:deco(V3(9, 3, 9), CFrame.new(at + V3(0, 1.5, 0)), dark(WOOD, 0.2), M.Wood, { name = "TableFoot", role = false, shadow = true })
				return b:solid(V3(6, room.H, 6), CFrame.new(at + V3(0, room.H / 2, 0)), WOOD, M.Wood, { name = "TableLeg", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				return cheese(b, cf, 10)
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 13, function(base, i)
				local k = (i + room.index) % 4
				if k == 0 then
					b:mass(base, r(9, 11), r(8, 12), 6, rgb(226, 214, 186), M.Fabric)
				elseif k == 1 then
					cheese(b, base * CFrame.new(0, 0, -5), r(8, 10))
				else
					jar(b, base * CFrame.new(0, 0, -4.6), r(7, 9.5), i, true)
				end
				-- (and more of them on the shelves above)
				if i % 2 == 0 then
					jar(b, base * CFrame.new(r(-2, 2), 14.8, -2.6), r(4, 5.4), i + 1)
				end
			end)
			b:ends(room, 20, function(base, i)
				jar(b, base * CFrame.new(0, 0, -5), r(8, 11), i, true)
			end)
			-- a ladle and a wooden spoon left on the floor; flour, spilled
			b:deco(V3(1.4, 0.6, 20), room:cf(r(-room.W / 4, room.W / 4), 0.05, room.D * 0.5) * CFrame.Angles(0, r(0, 3), 0), STEEL, M.Metal, { name = "Ladle", role = false })
			for _ = 1, 3 do
				b:disc(room:at(r(-room.W / 3, room.W / 3), 0, r(20, room.D - 20)), r(12, 20), rgb(238, 230, 212), M.Sand, 0)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a ham on a hook, and a lamp by it
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), STEEL, M.Metal, { name = "Hook", role = "chain" })
			b:deco(V3(4, 6, 4), CFrame.new(at + V3(2.6, 0.6, 0)), rgb(176, 84, 72), M.SmoothPlastic, { shape = BALL, name = "Ham", role = false })
			return b:deco(V3(2.6, 2.6, 2.6), CFrame.new(at), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "Bulb", role = "glow_bloom" })
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- a wedge of cheese the size of a hill with a throne gnawed out of it
			for k = 0, 3 do
				b:solid(V3(38 - k * 7, 6, 10), room:cf(0, 3 + k * 6, D - 5.5), CHEESE:Lerp(RIND, k * 0.12), M.SmoothPlastic, { name = "GreatCheese", role = false })
			end
			for k = -2, 2 do
				b:deco(V3(1, 4.4, 4.4), room:cf(k * 6, 5 + math.abs(k) * 2, D - 10.7) * CFrame.Angles(0, math.rad(90), 0), RIND, M.SmoothPlastic, { shape = CYL, name = "Hole", role = false })
			end
			for side = -1, 1, 2 do
				jar(b, room:cf(side * 30, 0, D - 7), 13, side + 2, true)
				b:deco(V3(1.4, 26, 1.4), room:cf(side * 22, 13, D - 11), STEEL, M.Metal, { name = "Fork", role = false })
				b:glow(room:at(side * 22, 27, D - 11), 1.8, rgb(255, 214, 140), 46, 2, BALL, "glow_bloom")
			end
			K.bossRing(b, room)
		end,
	}
end
