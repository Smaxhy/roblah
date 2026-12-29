--[[
	THE LAST ROOM (the Measure's fifth act: Games/BitLeveling/MeasureEndGate). The inside of the eye. The walls are
	ink, and on them stand rulers as high as the roof, with a tally scratched between every two of them: everybody
	it ever counted. The pillars are weights, stacked. The orbs hang from the roof with their lids half shut. At the
	far end is the great eye itself, and below it, behind a rail, the lamps of everybody who came up to watch.

	A story's own place, like StairHall: DungeonBuilder has it (theme "measureroom") and no Gate of the city opens
	onto it.
]]
return function(K)
	local V3, rgb, M, pale, BALL, CYL = K.V3, K.rgb, K.M, K.pale, K.BALL, K.CYL
	pale = pale or function(c: Color3, k: number): Color3
		return c:Lerp(Color3.new(1, 1, 1), k)
	end
	local INK, DEEP, BONE, SHADE = rgb(38, 40, 58), rgb(22, 23, 36), rgb(206, 200, 186), rgb(150, 146, 140)
	local BRASS, OLD, LIGHT, IRIS = rgb(196, 152, 78), rgb(120, 92, 52), rgb(255, 238, 208), rgb(96, 134, 196)
	local UPRIGHT, ACROSS = CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(0, math.rad(90), 0)

	-- a ruler standing against the wall: a bone face, a brass edge, and its ticks (every other one long)
	local function ruler(b: any, base: CFrame, x: number, H: number, i: number)
		local h = H - 7 - (i % 3) * 3
		b:deco(V3(4.6, h, 0.7), base * CFrame.new(x, h / 2, -0.5), BONE, M.SmoothPlastic, { name = "Ruler", role = false })
		b:deco(V3(0.6, h + 0.6, 1), base * CFrame.new(x - 2.5, h / 2, -0.6), BRASS, M.Metal, { name = "RulerEdge", role = false })
		local n = math.floor(h / 7)
		for k = 1, n do
			local w = if k % 2 == 0 then 2.8 else 1.6
			b:deco(V3(w, 0.32, 0.2), base * CFrame.new(x + 2.2 - w / 2, k * 7 - 2.5, -0.92), INK, M.SmoothPlastic, { name = "RulerTick", role = false })
		end
		b:deco(V3(1.2, 5.6, 5.6), base * CFrame.new(x, h + 0.4, -0.7) * ACROSS, BRASS, M.Metal, { shape = CYL, name = "RulerHead", role = false })
	end
	-- a tally: four strokes, and one through them; `n` of those
	local function tally(b: any, base: CFrame, x: number, y: number, n: number)
		for j = 0, n - 1 do
			local at = base * CFrame.new(x + (j % 2) * 7 - 3.5, y + (j // 2) * 6.4, -0.3)
			for k = 0, 3 do
				b:deco(V3(0.3, 4 - (k % 2) * 0.4, 0.2), at * CFrame.new(k * 1.1 - 1.7, 0, 0) * CFrame.Angles(0, 0, (k - 1.5) * 0.05), SHADE, M.SmoothPlastic, { name = "Tally", role = false })
			end
			b:deco(V3(5.4, 0.3, 0.2), at * CFrame.new(0, 0, -0.1) * CFrame.Angles(0, 0, 0.5), SHADE, M.SmoothPlastic, { name = "Tally", role = false })
		end
	end
	return {
		story = true, noShift = true,
		title = "The Last Room",
		names = { halls = { "The Last Step" }, boss = "The Last Room", ["break"] = "The Last Room" },
		floor = { rgb(118, 120, 134), M.Marble },
		wall = { INK, M.SmoothPlastic },
		roof = { DEEP, M.SmoothPlastic },
		trim = { BRASS, M.Metal },
		bands = { { 1.6, 1.2, SHADE, M.Marble } },
		light = LIGHT,
		bright = 2, bossBright = 3.2,
		door = "slab", doorColor = BONE, doorMaterial = M.Marble,
		arch = "arch_stone",
		hazard = { id = "ruled", name = "A crossed-out stretch", shape = "line", status = "stun", color = rgb(255, 250, 238) },
		pieces = {
			-- weights, one on the other, each a little smaller, up to the roof on a brass rod
			pillar = function(b: any, room: any, at: Vector3): BasePart
				for k, q in { { 1.5, 8.4, 0.75, OLD }, { 3.4, 7, 3.2, BRASS }, { 0.5, 7.4, 5.1, OLD }, { 2.6, 5.8, 6.6, BRASS } } do
					b:deco(V3(q[1], q[2], q[2]), CFrame.new(at + V3(0, q[3], 0)) * UPRIGHT, q[4], M.Metal, { shape = CYL, name = "Weight" .. k, role = false })
				end
				return b:solid(V3(room.H, 4.4, 4.4), CFrame.new(at + V3(0, room.H / 2, 0)) * UPRIGHT, SHADE, M.Marble, { shape = CYL, name = "Pillar", role = false })
			end,
			-- a weight lying on its side, and half a ruler across it
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(12, 0.5, 2.6), cf * CFrame.new(0.4, 4.5, 0) * CFrame.Angles(0, 0.18, 0.05), BONE, M.SmoothPlastic, { name = "BrokenRuler", role = false, shadow = true })
				b:deco(V3(12, 0.7, 0.4), cf * CFrame.new(0.4, 4.5, -1.4) * CFrame.Angles(0, 0.18, 0.05), BRASS, M.Metal, { name = "BrokenEdge", role = false })
				for s = -1, 1, 2 do
					b:deco(V3(0.8, 4.6, 4.6), cf * CFrame.new(s * 4.3, 2.3, 0), OLD, M.Metal, { shape = CYL, name = "WeightRim", role = false })
				end
				return b:solid(V3(8.6, 4, 4), cf * CFrame.new(0, 2, 0), BRASS, M.Metal, { shape = CYL, name = "FallenWeight", role = false })
			end,
		},
		dress = function(b: any, room: any)
			b:sides(room, 40, function(base, i)
				ruler(b, base, -8, room.H, i + room.index)
				tally(b, base, 7, 9, if i % 2 == 0 then 2 else 1)
			end)
			b:ends(room, 52, function(base, i)
				ruler(b, base, if i % 2 == 0 then -15 else 15, room.H, i + 1)
			end)
			-- the floor is ruled too: a line down either side, and one across every so often
			for z = 16, room.D - 12, if room.kind == "boss" then 40 else 24 do
				b:flat(room, 0, z, room.W - 20, 0.6, BRASS, M.Metal, 0)
			end
			for s = -1, 1, 2 do
				b:flat(room, s * (room.W / 2 - 10), room.D / 2, 0.5, room.D - 14, BRASS, M.Metal, 0)
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- an orb on a rod, its lids half shut
			local top = room.floorY + room.H
			if room.kind == "boss" then
				at = V3(at.X, math.min(at.Y, room.floorY + 38), at.Z)
			end
			b:deco(V3(0.35, top - at.Y, 0.35), CFrame.new(at.X, (top + at.Y) / 2, at.Z), OLD, M.Metal, { name = "Rod", role = "chain" })
			b:deco(V3(4.6, 2, 4.6), CFrame.new(at + V3(0, 1.5, 0)), BRASS, M.Metal, { shape = BALL, name = "OrbLid", role = false })
			b:deco(V3(4.2, 1.4, 4.2), CFrame.new(at + V3(0, -1.6, 0)), OLD, M.Metal, { shape = BALL, name = "OrbLid", role = false })
			return b:deco(V3(3.6, 3.6, 3.6), CFrame.new(at), LIGHT, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.08 })
		end,
		bossGrow = 1.0,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			local at = math.min(H - 17, 32)
			local eye = room:cf(0, at, D - 4)
			-- THE EYE: white, iris, pupil, each a little further out; a ruled ring round it; the two lids
			b:deco(V3(1, 27, 27), eye * CFrame.new(0, 0, 0.3) * ACROSS, pale(SHADE, 0.35), M.SmoothPlastic, { shape = CYL, name = "EyeWhite", role = false })
			b:deco(V3(1.1, 16, 16), eye * CFrame.new(0, 0, 0.7) * ACROSS, IRIS, M.Neon, { shape = CYL, name = "EyeIris", role = "glow_bloom", transparency = 0.2 })
			b:deco(V3(1.2, 7, 7), eye * CFrame.new(0, 0, 1.1) * ACROSS, DEEP, M.SmoothPlastic, { shape = CYL, name = "EyePupil", role = false })
			b:deco(V3(1.2, 1.8, 1.8), eye * CFrame.new(-2.2, 2.4, 1.5) * ACROSS, LIGHT, M.Neon, { shape = CYL, name = "EyeGlint", role = false, transparency = 0.1 })
			for j = 0, 11 do
				local a = CFrame.Angles(0, 0, math.rad(j * 30))
				b:deco(V3(0.5, if j % 3 == 0 then 3.4 else 2, 0.5), eye * a * CFrame.new(0, 11, 1), INK, M.SmoothPlastic, { name = "EyeTick", role = false })
			end
			for k = -1, 1, 2 do
				for j = 0, 6 do
					local a = math.rad(-72 + j * 24)
					b:deco(V3(7.6, 5, 3), eye * CFrame.Angles(0, 0, a) * CFrame.new(0, k * 15.4, 1.2), if j % 2 == 0 then OLD else BRASS, M.Metal, { name = "EyeLid", role = false })
				end
			end
			-- the rail under it, and behind the rail everybody's lamps, three rows, no two at one height
			b:solid(V3(room.W * 0.62, 3.4, 1.4), room:cf(0, 1.7, D - 15), SHADE, M.Marble, { name = "Rail", role = false })
			b:deco(V3(room.W * 0.62 + 0.6, 0.6, 2), room:cf(0, 3.6, D - 15), BRASS, M.Metal, { name = "RailTop", role = false })
			b:solid(V3(room.W * 0.62, 12, 11), room:cf(0, 6, D - 8), INK, M.SmoothPlastic, { name = "Stand", role = false, transparency = 0 })
			for row = 0, 2 do
				local n = 7 - row
				for j = 0, n - 1 do
					local x = (j - (n - 1) / 2) * room.W * 0.62 / 7.4 + ((j * 5 + row * 3) % 4 - 1.5) * 0.7
					local y = 5 + row * 2.6 + ((j * 3 + row) % 3) * 0.5
					b:deco(V3(1.2, 1.6, 1.2), room:cf(x, y, D - 13.9), LIGHT, M.Neon, { shape = BALL, name = "PeopleLamp", role = "glow_soft", transparency = 0.1 })
					b:deco(V3(0.4, 1.5, 1.5), room:cf(x, y + 1, D - 13.9) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "LampCap", role = false })
				end
			end
			b:glow(room:at(0, at - 12, D - 16), 2.2, LIGHT, 64, 2.2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
