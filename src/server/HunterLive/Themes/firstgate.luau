--[[
	THE FIRST GATE (SSS+, open sky over nothing): broken Gates standing in a ring, every one of them
	open, blue light in all of them, pale stone with circuits of old writing, pieces of streets that
	came loose and never landed.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local STONE, BLUE, WHITEBLUE, TAR = rgb(156, 164, 184), rgb(80, 160, 255), rgb(206, 232, 255), rgb(74, 78, 90)
	-- a Gate: a ring of broken stones with the light still in it
	local function gate(b: any, cf: CFrame, s: number, k: number, solid: boolean?)
		b:deco(V3(0.8, s * 1.56, s * 1.56), cf * CFrame.new(0, s * 0.9, 0) * CFrame.Angles(0, math.rad(90), 0), if k % 3 == 0 then WHITEBLUE else BLUE, M.Neon, { shape = CYL, name = "OpenGate", role = false, transparency = 0.32 })
		for j = 0, 6 do
			if (j + k) % 7 ~= 0 then
				local a = j * math.pi * 2 / 7
				local make = if solid and math.sin(a) < -0.2 then b.solid else b.deco
				make(b, V3(s * 0.62, s * 0.3, s * 0.34), cf * CFrame.new(math.cos(a) * s * 0.88, s * 0.9 + math.sin(a) * s * 0.88, 0) * CFrame.Angles(0, 0, a + math.pi / 2), STONE, M.Slate, { name = "GateStone", role = false, shadow = true })
			end
		end
	end
	return {
		names = { halls = { "The Ring of Doors", "Somebody's Street", "The Loose Stones", "The Other Side" }, boss = "The First Gate", ["break"] = "The Closed One" },
		floor = { rgb(103, 111, 129), M.Slate },
		wall = { rgb(110, 122, 150), M.Slate },
		trim = { BLUE, M.Slate },
		light = WHITEBLUE,
		bright = 3.2,
		sky = true,
		skybox = function(b: any, rooms: { any })
			local mid, size = K.skybox(b, rooms, if b.red then rgb(110, 26, 36) else rgb(26, 34, 74), if b.red then rgb(200, 90, 90) else rgb(120, 170, 232))
			for k = 1, 5 do
				local side = if k % 2 == 0 then 1 else -1
				gate(b, CFrame.new(mid.X + side * (size.X / 2 - 50), rooms[1].floorY + 40 + k * 14, mid.Z + (k - 3) * size.Z * 0.18) * CFrame.Angles(0, side * 1.2, k * 0.2), 34, k)
			end
		end,
		door = "light", arch = "arch_stone",
		void = { rgb(120, 180, 255), M.Neon, 0.3 }, islandRock = { STONE, M.Slate },
		hazard = { id = "opening", name = "Gates opening", shape = "circle", status = "sinking", color = rgb(130, 200, 255) },
		pieces = {
			pillar = function(b: any, _room: any, at: Vector3): BasePart
				b:deco(V3(0.5, 16, 0.3), CFrame.new(at + V3(0, 11, -2.9)), BLUE, M.Neon, { name = "Writing", role = false })
				return b:solid(V3(5.4, 24, 5.4), CFrame.new(at + V3(0, 12, 0)), STONE, M.Slate, { name = "Standing", role = "obelisk" })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a piece of a street that came through
				b:deco(V3(1, 0.3, 5), cf * CFrame.new(0, 3.7, 0), rgb(236, 226, 190), M.SmoothPlastic, { name = "RoadLine", role = false })
				return b:solid(V3(10, 3.6, 6), cf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, 0.08), TAR, M.Asphalt, { name = "StreetPiece", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, 27, function(base, i)
				if (i + room.index) % 2 == 0 then
					gate(b, base * CFrame.new(0, 0, -5), r(10, 13), i, true)
				else
					b:mass(base, 13, r(8, 18), 6, rgb(120, 130, 156), M.Slate)
					b:lamppost((base * CFrame.new(4, 0, -9)).Position, 10, rgb(64, 68, 80), rgb(255, 222, 160))
				end
			end)
			b:ends(room, 30, function(base, i)
				b:mass(base, 15, r(9, 15), 6, rgb(120, 130, 156), M.Slate)
				if i % 2 == 0 then
					b:deco(V3(0.6, 9, 0.4), base * CFrame.new(0, 6, -7.4), BLUE, M.Neon, { name = "Writing", role = false })
				end
			end)
			-- circuits of writing in the floor, and pieces of street hanging where they came loose
			if not room.islands then
				for k = 1, 2 do
					local at = room:at((k * 2 - 3) * room.W * 0.2, 0, room.D * (0.2 + k * 0.24))
					b:disc(at, 30, BLUE, M.Neon, 0.35)
					b:disc(at, 28.6, rgb(136, 146, 170), M.Slate, 0)
					b:disc(at, 14, BLUE, M.Neon, 0.35)
					b:disc(at, 12.8, rgb(136, 146, 170), M.Slate, 0)
				end
			end
			for _ = 1, 3 do
				local at = room:cf(r(-room.W * 0.36, room.W * 0.36), r(22, 32), r(20, room.D - 20)) * CFrame.Angles(r(-0.3, 0.3), r(0, 3), r(-0.3, 0.3))
				b:deco(V3(12, 2, 9), at, TAR, M.Asphalt, { name = "LooseStreet", role = false })
				b:deco(V3(1, 0.2, 8), at * CFrame.new(0, 1.1, 0), rgb(236, 226, 190), M.SmoothPlastic, { name = "RoadLine", role = false })
			end
		end,
		bossGrow = 1.6,
		boss = function(b: any, room: any)
			local D = room.D
			-- the First Gate itself, whole, as tall as the sky lets it be
			gate(b, room:cf(0, 1, D - 5), 25, 8, true)
			b:light(b:deco(V3(2, 2, 2), room:cf(0, 24, D - 9), WHITEBLUE, M.Neon, { shape = BALL, name = "GateHeart", role = "glow_bloom" }), WHITEBLUE, 66, 2.8)
			for side = -1, 1, 2 do
				gate(b, room:cf(side * 38, 0, D - 3) * CFrame.Angles(0, -side * 0.16, 0), 12, side + 3, true)
				b:solid(V3(6, 30, 6), room:cf(side * 26, 15, D - 7), STONE, M.Slate, { name = "Standing", role = "obelisk" })
			end
			K.bossRing(b, room, 52)
		end,
	}
end
