--[[
	THE LONG WAY HOME (D-B): a ship as long as a street, aground in a cave a hundred miles from any sea.
	Ribs of timber, green water behind the portholes, cannon still on their ropes. She still rolls.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local OAK, TAR, BRASS, SEA, ROPE, LAMP = rgb(112, 74, 46), rgb(50, 38, 34), rgb(206, 148, 62), rgb(48, 196, 176), rgb(166, 134, 86), rgb(255, 190, 104)
	local function porthole(b: any, cf: CFrame, s: number)
		b:deco(V3(1.2, s, s), cf * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { shape = CYL, name = "PortRim", role = false })
		b:deco(V3(1.4, s * 0.76, s * 0.76), cf * CFrame.Angles(0, math.rad(90), 0), SEA, M.Neon, { shape = CYL, name = "PortGlass", role = false, transparency = 0.1 })
		b:deco(V3(0.5, s * 0.8, 0.5), cf * CFrame.new(0, 0, -0.8), BRASS, M.Metal, { name = "PortBar", role = false })
	end
	local function barrel(b: any, cf: CFrame, s: number, solid: boolean?)
		local make = if solid then b.solid else b.deco
		local p = make(b, V3(s * 1.3, s, s), cf * CFrame.Angles(0, 0, math.rad(90)), OAK, M.WoodPlanks, { shape = CYL, name = "Barrel", role = false, shadow = true })
		b:deco(V3(s * 0.16, s * 1.06, s * 1.06), cf * CFrame.new(0, s * 0.34, 0) * CFrame.Angles(0, 0, math.rad(90)), TAR, M.Metal, { shape = CYL, name = "Hoop", role = false })
		b:deco(V3(s * 0.16, s * 1.06, s * 1.06), cf * CFrame.new(0, -s * 0.34, 0) * CFrame.Angles(0, 0, math.rad(90)), TAR, M.Metal, { shape = CYL, name = "Hoop", role = false })
		return p
	end
	return {
		names = { halls = { "The Gun Deck", "The Orlop", "The Hammock Rows", "The Flooded Hold" }, boss = "The Great Cabin", ["break"] = "The Hole in the Hull" },
		floor = { rgb(118, 86, 60), M.WoodPlanks },
		wall = { rgb(48, 78, 82), M.WoodPlanks },
		roof = { rgb(54, 40, 36), M.WoodPlanks },
		trim = { TAR, M.Wood },
		bands = { { 3, 1.4, TAR, M.Wood }, { -5, 1.2, OAK, M.Wood } },
		light = LAMP,
		bright = 2.3,
		door = "slab", doorColor = OAK, doorMaterial = M.WoodPlanks,
		arch = "arch_timber",
		hazard = { id = "cannonballs", name = "Loose shot", shape = "line", status = "stun", color = rgb(255, 180, 110) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				-- a mast, going up through the deck
				for k = 0, 2 do
					b:deco(V3(1, 5.6, 5.6), CFrame.new(at + V3(0, 4 + k * 8, 0)) * CFrame.Angles(0, 0, math.rad(90)), if k == 1 then BRASS else ROPE, if k == 1 then M.Metal else M.Fabric, { shape = CYL, name = "MastBand", role = false })
				end
				barrel(b, CFrame.new(at + V3(3.6, 2.3, 1.4)), 3.6)
				return b:post(at, room.H, 4.4, OAK, M.Wood, { name = "Mast", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a cannon on its carriage
				b:deco(V3(10, 3, 3), cf * CFrame.new(0, 4.4, 0) * CFrame.Angles(0, 0, 0.08), rgb(62, 64, 72), M.Metal, { shape = CYL, name = "Cannon", role = false, shadow = true })
				b:deco(V3(1.2, 3.8, 3.8), cf * CFrame.new(4.8, 4.8, 0), rgb(62, 64, 72), M.Metal, { shape = CYL, name = "Muzzle", role = false })
				for s = -1, 1, 2 do
					b:deco(V3(0.9, 2.6, 2.6), cf * CFrame.new(s * 2.4, 1.3, 2.4) * CFrame.Angles(0, math.rad(90), 0), TAR, M.Wood, { shape = CYL, name = "Wheel", role = false })
					b:deco(V3(0.9, 2.6, 2.6), cf * CFrame.new(s * 2.4, 1.3, -2.4) * CFrame.Angles(0, math.rad(90), 0), TAR, M.Wood, { shape = CYL, name = "Wheel", role = false })
				end
				return b:solid(V3(8, 3, 4), cf * CFrame.new(0, 1.9, 0), OAK, M.WoodPlanks, { name = "Carriage", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			local h = math.min(room.H, 34)
			b:sides(room, 16, function(base, i)
				-- a rib of the hull: up, and in over your head
				b:solid(V3(2.6, h * 0.62, 3), base * CFrame.new(0, h * 0.31, -1.6), TAR, M.Wood, { name = "Rib", role = false })
				b:deco(V3(2.4, h * 0.5, 2.6), base * CFrame.new(0, h * 0.78, -5.4) * CFrame.Angles(-0.72, 0, 0), TAR, M.Wood, { name = "RibTop", role = false, shadow = true })
				local k = (i + room.index) % 4
				if k == 0 then
					porthole(b, base * CFrame.new(8, 11, -0.6), 6.4)
				elseif k == 1 then
					barrel(b, base * CFrame.new(6, 2.5, -4), 4, true)
					barrel(b, base * CFrame.new(10.4, 2.5, -3.6), 4, true)
					barrel(b, base * CFrame.new(8.2, 7.4, -3.8), 3.8)
				elseif k == 2 then
					-- a hammock, still slung
					b:deco(V3(10, 0.5, 4), base * CFrame.new(8, 7, -4) * CFrame.Angles(0, 0, 0.05), rgb(214, 200, 168), M.Fabric, { name = "Hammock", role = false, shadow = true })
					b:deco(V3(8, 0.7, 3), base * CFrame.new(8, 6.5, -4), rgb(150, 70, 60), M.Fabric, { name = "Blanket", role = false })
				else
					b:solid(V3(7, 5, 5), base * CFrame.new(8, 2.5, -3.4), OAK, M.WoodPlanks, { name = "Crate", role = false })
					b:deco(V3(5, 4, 4), base * CFrame.new(8.6, 7, -3.4) * CFrame.Angles(0, 0.4, 0), OAK, M.WoodPlanks, { name = "Crate", role = false, shadow = true })
				end
			end)
			b:ends(room, 24, function(base, i)
				if i % 2 == 0 then
					porthole(b, base * CFrame.new(0, 13, -0.6), 8)
				end
				-- ropes, coiled
				b:deco(V3(1.6, 5, 5), base * CFrame.new(0, 0.9, -4) * CFrame.Angles(0, 0, math.rad(90)), ROPE, M.Fabric, { shape = CYL, name = "Coil", role = false })
			end)
			-- water that came in with her
			for _ = 1, 3 do
				b:flat(room, r(-room.W / 3, room.W / 3), r(20, room.D - 20), r(10, 18), r(8, 14), rgb(30, 128, 122), M.Glass, 0.35, r(0, 3))
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a ship's lantern that hangs a little crooked
			local top = room.floorY + room.H
			b:deco(V3(0.4, top - at.Y, 0.4), CFrame.new(at.X, (top + at.Y) / 2, at.Z), ROPE, M.Fabric, { name = "Rope", role = "chain" })
			b:deco(V3(3.6, 0.8, 3.6), CFrame.new(at + V3(0, 2.2, 0)) * CFrame.Angles(0, 0, 0.12), BRASS, M.Metal, { name = "LanternCap", role = false })
			b:deco(V3(3.6, 0.8, 3.6), CFrame.new(at + V3(0.4, -2, 0)) * CFrame.Angles(0, 0, 0.12), BRASS, M.Metal, { name = "LanternFoot", role = false })
			return b:deco(V3(2.6, 3.4, 2.6), CFrame.new(at) * CFrame.Angles(0, 0, 0.12), LAMP, M.Neon, { name = "LanternGlass", role = false })
		end,
		bossGrow = 1.4, -- (it is written big already: grown any more it stands out over the floor)
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- the stern windows, five of them, the sea behind the glass; and the wheel
			for k = -2, 2 do
				local h = math.min(H - 10, 24) - math.abs(k) * 2.4
				b:deco(V3(10, h, 1), room:cf(k * 12.4, 6 + h / 2, D - 1.4), SEA, M.Neon, { name = "SternGlass", role = false, transparency = 0.15 })
				b:deco(V3(1.4, h + 3, 2.4), room:cf(k * 12.4 - 6.2, 6 + h / 2, D - 2), TAR, M.Wood, { name = "Mullion", role = false, shadow = true })
				b:deco(V3(10.6, 1, 2), room:cf(k * 12.4, 6 + h * 0.5, D - 2), BRASS, M.Metal, { name = "Transom", role = false })
			end
			b:deco(V3(1.4, 24, 2.4), room:cf(31.2, 16, D - 2), TAR, M.Wood, { name = "Mullion", role = false })
			b:solid(V3(56, 4, 9), room:cf(0, 2, D - 6), OAK, M.WoodPlanks, { name = "SternDeck", role = false })
			local hub = room:cf(0, 13, D - 11)
			b:deco(V3(1.4, 14, 14), hub * CFrame.Angles(0, math.rad(90), 0), OAK, M.Wood, { shape = CYL, name = "WheelDisc", role = false, transparency = 0.0, shadow = true })
			b:deco(V3(1.6, 10.6, 10.6), hub * CFrame.Angles(0, math.rad(90), 0), dark(OAK, 0.35), M.Wood, { shape = CYL, name = "WheelInner", role = false })
			for k = 0, 3 do
				b:deco(V3(19, 1, 1), hub * CFrame.new(0, 0, -1) * CFrame.Angles(0, 0, k * math.pi / 4), BRASS, M.Metal, { name = "WheelSpoke", role = false })
			end
			b:deco(V3(3, 9, 3), room:cf(0, 5, D - 9.6), OAK, M.Wood, { name = "WheelPost", role = false })
			for side = -1, 1, 2 do
				b:glow(room:at(side * 24, 9, D - 9), 3, LAMP, 46, 2, BALL, "glow_bloom")
				barrel(b, room:cf(side * 32, 3, D - 13), 5, true)
			end
			K.bossRing(b, room)
		end,
	}
end
