--[[
	THE STAIR (the Measure's fourth act: Games/BitLeveling/MeasureClimb). It came down out of the sky over the
	plaza. White steps with a brass edge to each, a rail either side, and past the rail there is nothing but
	night: cloud at your feet, and stars that somebody has ruled lines between and numbered.

	A story's own place, like ExamHall and LedgerHall: DungeonBuilder has it (theme "stairhall") and no Gate of
	the city opens onto it.
]]
return function(K)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	pale = pale or function(c: Color3, k: number): Color3
		return c:Lerp(Color3.new(1, 1, 1), k)
	end
	local STONE, WORN, BRASS, OLD = rgb(178, 178, 184), rgb(140, 144, 156), rgb(196, 152, 78), rgb(122, 94, 54)
	local NIGHT, DEEP, STAR, CLOUD, LIGHT = rgb(40, 50, 86), rgb(24, 30, 58), rgb(236, 240, 255), rgb(150, 162, 200), rgb(255, 234, 196)
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

	-- a length of rail: turned posts with a ball on each, and a brass bar through them
	local function rail(b: any, base: CFrame, long: number, out: number)
		local n = math.max(2, math.floor(long / 16))
		for i = 0, n do
			local x = -long / 2 + i * long / n
			b:deco(V3(4.6, 1.5, 1.5), base * CFrame.new(x, 2.7, -out) * UPRIGHT, STONE, M.Marble, { shape = CYL, name = "RailPost", role = false })
			b:deco(V3(1.9, 1.9, 1.9), base * CFrame.new(x, 5.6, -out), BRASS, M.Metal, { shape = BALL, name = "RailKnob", role = false })
		end
		b:deco(V3(long, 1.1, 2.4), base * CFrame.new(0, 0.55, -out), WORN, M.Marble, { name = "RailFoot", role = false })
		b:deco(V3(long, 0.7, 0.7), base * CFrame.new(0, 4.5, -out), BRASS, M.Metal, { shape = CYL, name = "RailBar", role = false })
	end
	-- a bank of cloud lying against the stair
	local function cloud(b: any, base: CFrame, w: number, i: number)
		for k = 0, 2 do
			local s = ({ 13, 17, 11 })[(k + i) % 3 + 1] * (0.9 + ((i * 3 + k) % 4) * 0.08)
			b:deco(V3(s * 1.7, s * 0.72, s * 0.8), base * CFrame.new((k - 1) * w / 3.2, 0.6 + (k + i) % 3, -1.6), if (k + i) % 2 == 0 then CLOUD else pale(CLOUD, 0.22), M.SmoothPlastic, { shape = BALL, name = "Cloud", role = false, transparency = 0.12 })
		end
	end
	-- stars, and the lines somebody has ruled from one to the next, with a tick half way along each
	local SHAPES = {
		{ { -14, 12 }, { -7, 21 }, { 1, 17 }, { 9, 25 }, { 15, 15 } },
		{ { -15, 24 }, { -9, 14 }, { 0, 20 }, { 6, 11 }, { 14, 19 } },
		{ { -12, 10 }, { -12, 22 }, { 0, 26 }, { 11, 20 }, { 8, 11 } },
	}
	local function stars(b: any, base: CFrame, i: number, H: number)
		local S = SHAPES[i % #SHAPES + 1]
		local k0 = math.min(1.25, (H - 6) / 28)
		local last = nil
		for k, q in S do
			local at = V3(q[1] * 1.15, q[2] * k0 + 3, -0.6)
			local s = 1 + (k * 3 + i) % 3 * 0.5
			b:deco(V3(s, s, s), base * CFrame.new(at), STAR, M.Neon, { shape = BALL, name = "Star", role = "glow_soft", transparency = 0.05 })
			if last then
				local a, c = (base * CFrame.new(last)).Position, (base * CFrame.new(at)).Position
				local mid = CFrame.lookAt((a + c) / 2, c)
				b:deco(V3((c - a).Magnitude - 2, 0.16, 0.16), mid * CFrame.Angles(0, math.rad(90), 0), pale(NIGHT, 0.55), M.SmoothPlastic, { shape = CYL, name = "StarLine", role = false })
				if k == 3 and i % 2 == 0 then
					b:deco(V3(1.8, 0.2, 0.2), mid * CFrame.Angles(math.rad(90), 0, 0) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "StarTick", role = false })
				end
			end
			last = at
		end
		for k = 1, 1 + i % 2 do
			local x, y = ((i * 17 + k * 13) % 40) - 20, 8 + (i * 7 + k * 11) % math.max(8, math.floor(H - 14))
			b:deco(V3(0.6, 0.6, 0.6), base * CFrame.new(x, y, -0.4), STAR, M.Neon, { shape = BALL, name = "Star", role = false, transparency = 0.3 })
		end
	end
	-- a lamp-post of the stair: a brass stalk, bent over, a glass in it
	local function post(b: any, room: any, cf: CFrame)
		b:deco(V3(1.2, 3.4, 3.4), cf * CFrame.new(0, 0.6, 0) * UPRIGHT, WORN, M.Marble, { shape = CYL, name = "PostFoot", role = false })
		K.mark(room, b:solid(V3(14, 0.9, 0.9), cf * CFrame.new(0, 7.6, 0) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "Post", role = false }))
		b:deco(V3(3.6, 0.6, 0.6), cf * CFrame.new(0, 14.9, -1.3) * CFrame.Angles(0, math.rad(90), 0.35), BRASS, M.Metal, { shape = CYL, name = "PostArm", role = false })
		b:deco(V3(0.5, 2.8, 2.8), cf * CFrame.new(0, 14.7, -3.1) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "PostCap", role = false })
		b:deco(V3(2.1, 2.5, 2.1), cf * CFrame.new(0, 13.4, -3.1), LIGHT, M.Neon, { shape = BALL, name = "PostLight", role = "glow_bloom", transparency = 0.08 })
	end
	return {
		story = true, noShift = true,
		title = "The Stair",
		names = { halls = { "The Flight" }, boss = "The Landing", ["break"] = "The Top Step" },
		floor = { rgb(112, 118, 138), M.Marble }, -- (moonlit: white stone under these lamps burns)
		wall = { NIGHT, M.SmoothPlastic },
		roof = { DEEP, M.SmoothPlastic },
		trim = { BRASS, M.Metal },
		bands = { { 1.4, 1.2, WORN, M.Marble } },
		light = LIGHT,
		bright = 1.8, bossBright = 2.95,
		door = "slab", doorColor = STONE, doorMaterial = M.Marble,
		arch = "arch_stone",
		hazard = { id = "ruled", name = "A crossed-out step", shape = "line", status = "stun", color = rgb(236, 240, 255) },
		pieces = {
			-- a broken column, a brass band round it, that goes up into the dark
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(1.6, 7, 7), CFrame.new(at + V3(0, 0.8, 0)) * UPRIGHT, WORN, M.Marble, { shape = CYL, name = "PillarFoot", role = false })
				b:deco(V3(1.1, 5.8, 5.8), CFrame.new(at + V3(0, 2.1, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "PillarBand", role = false })
				b:deco(V3(0.8, 5.4, 5.4), CFrame.new(at + V3(0, 14, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "PillarBand", role = false })
				return b:solid(V3(room.H, 4.6, 4.6), CFrame.new(at + V3(0, room.H / 2, 0)) * UPRIGHT, STONE, M.Marble, { shape = CYL, name = "Pillar", role = false })
			end,
			-- a piece of the rail, come away, and a step it took with it
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(10.6, 0.8, 5.4), cf * CFrame.new(0, 4.2, 0), WORN, M.Marble, { name = "StepTop", role = false, shadow = true })
				b:deco(V3(10.8, 0.35, 0.5), cf * CFrame.new(0, 4.3, -2.6), BRASS, M.Metal, { name = "StepEdge", role = false })
				b:deco(V3(5, 1.4, 1.4), cf * CFrame.new(-2, 5.3, 0.6) * CFrame.Angles(0, 0.4, 0), STONE, M.Marble, { shape = CYL, name = "FallenPost", role = false })
				b:deco(V3(1.9, 1.9, 1.9), cf * CFrame.new(2.4, 5.4, -0.6), BRASS, M.Metal, { shape = BALL, name = "FallenKnob", role = false })
				return b:solid(V3(9.6, 4, 4.4), cf * CFrame.new(0, 2, 0), STONE, M.Marble, { name = "Step", role = false })
			end,
		},
		dress = function(b: any, room: any)
			b:sides(room, 52, function(base, i)
				stars(b, base, i + room.index, room.H)
				cloud(b, base, 50, i)
				rail(b, base, 50, 6)
			end)
			b:ends(room, 56, function(base, i)
				stars(b, base, i + 1, room.H)
				cloud(b, base, 42, i + 2)
			end)
			-- the steps: a brass edge across the whole flight, every so often, and a number worn into the stone
			local boss = room.kind == "boss"
			for z = 14, room.D - 10, if boss then 40 else 20 do
				b:flat(room, 0, z, room.W - 18, 0.8, BRASS, M.Metal, 0)
			end
			for s = -1, 1, 2 do
				b:flat(room, s * (room.W / 2 - 9), room.D / 2, 0.5, room.D - 12, BRASS, M.Metal, 0)
			end
			if not boss then
				for k = 0, 1 do
					for s = -1, 1, 2 do
						post(b, room, room:cf(s * 27, 0, 34 + k * math.floor((room.D - 70) / 1.6)) * CFrame.Angles(0, s * math.rad(-90), 0))
					end
				end
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a star on a thread
			local top = room.floorY + room.H
			if room.kind == "boss" then
				at = V3(at.X, math.min(at.Y, room.floorY + 38), at.Z)
			end
			b:deco(V3(0.3, top - at.Y, 0.3), CFrame.new(at.X, (top + at.Y) / 2, at.Z), OLD, M.Metal, { name = "Rod", role = "chain" })
			for k = 0, 1 do
				b:deco(V3(0.4, 6.6, 6.6), CFrame.new(at) * CFrame.Angles(0, k * math.rad(90), 0), BRASS, M.Metal, { name = "StarRing", shape = CYL, role = false, transparency = 0.55 })
			end
			return b:deco(V3(3, 3, 3), CFrame.new(at), LIGHT, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.08 })
		end,
		bossGrow = 1.0,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- THE LID: the sky has come open here. Two lids of dark brass, the light between them, and the stair
			-- going on up into it
			local at = math.min(H - 13, 27)
			local eye = room:cf(0, at, D - 4)
			b:deco(V3(1.2, 21, 21), eye * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, math.rad(90), 0), rgb(222, 230, 255), M.Neon, { shape = CYL, name = "SkyLight", role = "glow_bloom", transparency = 0.15 })
			b:deco(V3(1.6, 8, 8), eye * CFrame.new(0, 0, 1.2) * CFrame.Angles(0, math.rad(90), 0), DEEP, M.SmoothPlastic, { shape = CYL, name = "SkyPupil", role = false })
			for k = -1, 1, 2 do
				for j = 0, 6 do
					local a = math.rad(-66 + j * 22)
					b:deco(V3(6.2, 4.4, 3), eye * CFrame.Angles(0, 0, a) * CFrame.new(0, k * 12.2, 1.6), if j % 2 == 0 then OLD else BRASS, M.Metal, { name = "SkyLid", role = false })
					b:deco(V3(0.5, 5.4, 0.5), eye * CFrame.Angles(0, 0, a) * CFrame.new(0, k * 16.6, 1.6), BRASS, M.Metal, { name = "SkyLash", role = false })
				end
			end
			-- (the steps up to it, each narrower than the last)
			for k = 0, 6 do
				local y = 1.1 + k * 2
				local w = 30 - k * 2.4
				b:deco(V3(w, 2, 3), room:cf(0, y, D - 15 + k * 1.6), if k % 2 == 0 then STONE else WORN, M.Marble, { name = "LastStep", role = false })
				b:deco(V3(w + 0.3, 0.35, 0.5), room:cf(0, y + 0.95, D - 16.5 + k * 1.6), BRASS, M.Metal, { name = "LastEdge", role = false })
			end
			b:solid(V3(29, 12, 10), room:cf(0, 6, D - 7), WORN, M.Marble, { name = "LastStepCore", role = false })
			for s = -1, 1, 2 do
				post(b, room, room:cf(s * 21, 0, D - 17) * CFrame.Angles(0, s * -0.5, 0))
				cloud(b, room:cf(s * room.W * 0.34, 2, D - 8), 34, 3 + s)
			end
			b:glow(room:at(0, at - 14, D - 14), 2.2, LIGHT, 64, 2.2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
