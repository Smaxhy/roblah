--[[
	THE BRASS BASTION (A-S): a fortress of brass and black iron in a burning land. Riveted iron
	walls with brass ribs, chains as thick as trees slung between them, fire pits in grates in the
	floor, horned brass gargoyles, war banners of black and red, ash in the air.
	(Not the Black Tower's marble court: a war fortress of metal, and its gate.)
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local IRON, BRASS, FIRE, CLOTH = rgb(40, 36, 40), rgb(190, 140, 60), rgb(255, 90, 30), rgb(120, 16, 20)
	return {
		names = { halls = { "The Outer Gate", "The Chain Yard", "The Barracks of Brass", "The Furnace Walk" }, boss = "The Marquess's Gate", ["break"] = "The Breached Wall" },
		floor = { rgb(50, 44, 46), M.DiamondPlate },
		wall = { rgb(46, 40, 44), M.CorrodedMetal },
		roof = { rgb(24, 20, 22), M.Metal },
		trim = { rgb(180, 130, 56), M.Metal },
		bands = { { 10, 1.6, BRASS, M.Metal }, { -5, 1.6, BRASS, M.Metal } },
		light = rgb(255, 120, 60),
		door = "bars",
		doorColor = BRASS,
		arch = "arch_steel",
		hazard = { id = "brimstone", name = "Brimstone vents", shape = "line", status = "burn", color = rgb(255, 120, 40) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- an iron column banded in brass, spikes at its crown
				local p = b:solid(V3(6, room.H, 6), CFrame.new(at + V3(0, room.H / 2, 0)), IRON, M.Metal, { name = "Column", role = "pillar_dwarf" })
				b:deco(V3(7, 2, 7), CFrame.new(at + V3(0, 10, 0)), BRASS, M.Metal, { name = "Band" })
				return p
			end,
			cover = function(b: any, room: any, cf: CFrame): BasePart
				return b:solid(V3(9, 4, 3), cf * CFrame.new(0, 2, 0), IRON, M.Metal, { name = "Barricade", role = "spike_barricade" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			-- brass ribs up the iron walls, a gargoyle on every other, banners between
			b:sides(room, 18, function(base, i)
				b:solid(V3(3, room.H, 3.4), base * CFrame.new(0, room.H / 2, -1.7), BRASS, M.Metal, { name = "Rib", role = "pillar_dwarf" })
				if (i + room.index) % 2 == 0 then
					b:solid(V3(4, 4, 4), base * CFrame.new(0, room.H * 0.6, -3.4), BRASS, M.Metal, { name = "Gargoyle", role = "statue_guardian" })
					for s = -1, 1, 2 do
						b:deco(V3(0.6, 3.4, 0.6), base * CFrame.new(s * 1.4, room.H * 0.6 + 3, -3.4) * CFrame.Angles(0, 0, -s * 0.5), rgb(220, 210, 190), M.SmoothPlastic, { name = "Horn", role = "tusk" })
					end
				else
					b:banner(base * CFrame.new(7, 0, 0), 6, 18, CLOTH, room.H - 6, FIRE, 0.5)
				end
			end)
			b:ends(room, 24, function(base)
				b:brazier(base, FIRE, 4, 6)
			end)
			-- chains as thick as trees slung between the walls overhead
			for k = 1, 3 do
				b:deco(V3(room.W, 2, 2), room:cf(0, room.H - r(6, 10), room.D * k / 4) * CFrame.Angles(0, 0, r(-0.05, 0.05)), dark(IRON, 0.2), M.Metal, { name = "Chain", role = "chain" })
			end
			-- fire pits under grates down the floor
			for k = 1, math.floor(room.D / 40) do
				for side = -1, 1, 2 do
					local at = room:at(side * room.W * 0.26, 0, k * 40)
					b:disc(at, 11, dark(IRON, 0.1), M.Metal, 0)
					local pit = b:deco(V3(0.1, 8.6, 8.6), CFrame.new(at + V3(0, 0.16, 0)) * CFrame.Angles(0, 0, math.rad(90)), FIRE, M.Neon, { shape = K.CYL, transparency = 0.1, name = "FirePit", role = false })
					b:light(pit, FIRE, 30, 1.4)
					b:flat(room, side * room.W * 0.26, k * 40, 10, 1, IRON, M.Metal)
				end
			end
			b:runner(room, 12, room.D - 4, CLOTH, rgb(150, 118, 70))
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a brass fire-basket on a chain
			local top = room.floorY + room.H
			b:deco(V3(1.6, 5.4, 5.4), CFrame.new(at + V3(0, -0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "FireBasket", role = "fire_basket" })
			local flame = b:deco(V3(3.6, 3.6, 3.6), CFrame.new(at + V3(0, 1.4, 0)), pale(room.S.light, 0.2), M.Neon, { shape = BALL, name = "FireBasket", role = "flame" })
			local chain = Instance.new("Part")
			chain.Name = "Chain"
			chain.Anchored, chain.CanCollide, chain.CanQuery, chain.CanTouch, chain.CastShadow = true, false, false, false, false
			chain.Material = M.Metal
			chain.Color = IRON
			chain.Size = V3(0.6, top - at.Y, 0.6)
			chain.CFrame = CFrame.new(at.X, (top + at.Y) / 2, at.Z)
			chain.Parent = flame
			b.count += 1
			return flame
		end,
		boss = function(b: any, room: any)
			local D = room.D
			-- the gate of the bastion: two brass towers, the gate between them glowing red-hot
			for side = -1, 1, 2 do
				b:solid(V3(10, room.H, 9), room:cf(side * 18, room.H / 2, D - 4.5), BRASS, M.Metal, { name = "Tower", role = "pillar_dwarf" })
				b:solid(V3(4, 4, 4), room:cf(side * 18, room.H * 0.7, D - 10), BRASS, M.Metal, { name = "Gargoyle", role = "statue_guardian" })
			end
			local gate = b:deco(V3(24, room.H * 0.7, 0.6), room:cf(0, room.H * 0.35, D - 0.4), FIRE, M.Neon, { transparency = 0.1, name = "Gate" })
			b:light(gate, FIRE, 60, 2.6)
			for k = -1, 1 do
				b:deco(V3(1.4, room.H * 0.7, 1.4), room:cf(k * 5, room.H * 0.35, D - 1.2), IRON, M.Metal, { name = "Bar", role = "bar_post" })
			end
			K.bossRing(b, room)
		end,
	}
end
