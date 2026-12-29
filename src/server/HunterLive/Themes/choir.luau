--[[
	THE SILENT CHOIR (SS+): white stone and gold, organ pipes to the roof, and faces as tall as houses
	along the walls, every one with its mouth open. There is no sound in it at all.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local MARBLE, GOLD, SHADE, WARM = rgb(226, 220, 206), rgb(226, 178, 84), rgb(58, 46, 52), rgb(255, 224, 160)
	-- a stone face: brow, nose, cheeks, and the mouth, open
	local function face(b: any, cf: CFrame, s: number, lit: boolean?)
		b:deco(V3(s * 0.8, s, s * 0.3), cf, MARBLE, M.Marble, { shape = BALL, name = "Face", role = false, shadow = true })
		b:deco(V3(s * 0.62, s * 0.1, s * 0.12), cf * CFrame.new(0, s * 0.2, -s * 0.13), MARBLE, M.Marble, { name = "Brow", role = false })
		b:deco(V3(s * 0.1, s * 0.3, s * 0.14), cf * CFrame.new(0, s * 0.04, -s * 0.16), MARBLE, M.Marble, { name = "Nose", role = false })
		for side = -1, 1, 2 do
			b:deco(V3(s * 0.16, s * 0.05, s * 0.06), cf * CFrame.new(side * s * 0.18, s * 0.1, -s * 0.15), SHADE, M.SmoothPlastic, { name = "Eyelid", role = false })
		end
		b:deco(V3(s * 0.26, s * 0.3, s * 0.1), cf * CFrame.new(0, -s * 0.26, -s * 0.12), if lit then GOLD else SHADE, if lit then M.Neon else M.SmoothPlastic, { shape = BALL, name = "Mouth", role = false })
	end
	local function pipes(b: any, base: CFrame, h: number, n: number)
		for k = 1, n do
			local x = (k - (n + 1) / 2) * 2.7
			local hh = h * (1 - math.abs(x) * 0.026)
			b:deco(V3(hh, 2.3, 2.3), base * CFrame.new(x, hh / 2 + 3, -2) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "OrganPipe", role = "pipe", shadow = true })
			b:deco(V3(1.5, 0.8, 0.4), base * CFrame.new(x, 5.6, -3.2), SHADE, M.SmoothPlastic, { name = "PipeMouth", role = false })
		end
		b:solid(V3(n * 2.7 + 2, 3, 4.4), base * CFrame.new(0, 1.5, -2.2), MARBLE, M.Marble, { name = "PipeBase", role = "plinth" })
	end
	return {
		names = { halls = { "The Held Breath", "The Lower Voices", "The Gallery of Faces", "The Rest" }, boss = "The Conductor's Stand", ["break"] = "The Cracked Bell" },
		floor = { rgb(122, 118, 108), M.Marble },
		wall = { rgb(192, 184, 170), M.Marble },
		roof = { rgb(130, 116, 108), M.Marble },
		trim = { GOLD, M.Metal },
		bands = { { 4, 0.7, GOLD, M.Metal }, { -6, 1.2, GOLD, M.Metal } },
		light = WARM,
		bright = 2.2,
		door = "slab", doorColor = GOLD, doorMaterial = M.Metal,
		arch = "arch_stone",
		hazard = { id = "heldnotes", name = "Held notes", shape = "circle", status = "stun", color = rgb(255, 220, 130) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(0.8, 7, 7), CFrame.new(at + V3(0, 6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, M.Metal, { shape = CYL, name = "GoldRing", role = "ring_seal" })
				return b:column(at, room.H, 5, MARBLE, M.Marble, GOLD)
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				-- a music stand of stone, the page still open
				b:deco(V3(7, 0.4, 5), cf * CFrame.new(0, 5.4, 0) * CFrame.Angles(0.3, 0, 0), rgb(246, 238, 214), M.SmoothPlastic, { name = "Score", role = false })
				return b:solid(V3(6, 5, 4), cf * CFrame.new(0, 2.5, 0), MARBLE, M.Marble, { name = "Stand", role = "plinth" })
			end,
		},
		dress = function(b: any, room: any)
			local r = b.rand
			b:sides(room, if room.kind == "break" then 32 else 26, function(base, i)
				if (i + room.index) % 2 == 0 then
					face(b, base * CFrame.new(0, 13, -2), 20, i % 4 == 0)
					b:solid(V3(17, 3, 5), base * CFrame.new(0, 1.5, -2.5), MARBLE, M.Marble, { name = "Plinth", role = "plinth" })
				else
					pipes(b, base, math.min(room.H - 8, r(20, 30)), 5)
				end
			end)
			b:ends(room, 32, function(base, i)
				if i % 2 == 0 then
					pipes(b, base, math.min(room.H - 8, 26), 5)
				else
					face(b, base * CFrame.new(0, 14, -2), 20)
				end
			end)
			-- five gold lines down the floor, and notes on them
			for k = -2, 2 do
				b:flat(room, k * 5, room.D / 2, 0.5, room.D - 12, GOLD, M.Metal)
			end
			for k = 1, math.floor(room.D / 18) do
				b:flat(room, math.floor(r(-2, 2.99)) * 5, k * 17, 3.4, 2.6, SHADE, M.SmoothPlastic, 0, 0.3)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a bell with no clapper
			local top = room.floorY + room.H
			b:deco(V3(0.5, top - at.Y, 0.5), CFrame.new(at.X, (top + at.Y) / 2, at.Z), GOLD, M.Metal, { name = "Chain", role = "chain" })
			b:deco(V3(6, 7, 6), CFrame.new(at + V3(0, 1, 0)), GOLD, M.Metal, { shape = BALL, name = "Bell", role = false })
			return b:deco(V3(2.4, 2.4, 2.4), CFrame.new(at - V3(0, 2.8, 0)), WARM, M.Neon, { shape = BALL, name = "Light", role = "glow_bloom" })
		end,
		bossGrow = 1,
		boss = function(b: any, room: any)
			local D = room.D
			-- one face the height of the hall, its mouth a doorway of gold light, pipes like a forest either side
			face(b, room:cf(0, room.H * 0.5, D - 1.5) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0), math.min(room.H * 0.8, 34), true)
			b:solid(V3(40, 2.4, 13), room:cf(0, 1.2, D - 7), MARBLE, M.Marble, { name = "Dais", role = "dais_step" })
			b:glow(room:at(0, room.H * 0.24, D - 14), 3, WARM, 64, 2.6, BALL, "glow_bloom")
			for side = -1, 1, 2 do
				pipes(b, room:cf(side * 34, 0, D) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, math.pi, 0) * CFrame.new(0, 0, 0), math.min(room.H - 6, 40), 6)
			end
			K.bossRing(b, room, 50)
		end,
	}
end
