--[[
	THE FOUR FINISHED WORLDS (the Measure's third act: Games/BitLeveling/MeasureKings). What is left of a Monarch's
	world once it has been counted to the end: white, flat, and put away, with one line across it. Every hall still
	has a few of its own things: Corrow's bells, Isaura's glass, Marrowen's harvest, Saverne's sea. They stand in
	rows now, all the same, each on its own round foot; and in one place in every hall one of them was missed, and
	has its color.

	A story's own places, like ExamHall and LedgerHall: DungeonBuilder has them ("kw_corrow", "kw_isaura",
	"kw_marrowen", "kw_saverne") and no Gate of the city opens onto one. The things are the game's own kit pieces.
]]
return function(K, id: string)
	local V3, rgb, M, dark, pale, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.pale, K.BALL, K.CYL
	local WHITE, BONE, ASH, BRASS, OLD = rgb(236, 233, 226), rgb(216, 212, 203), rgb(176, 173, 168), rgb(196, 152, 78), rgb(126, 96, 56)
	local LIGHT = rgb(255, 248, 232)
	local SOFT = 12 -- (at most so many lights without a lamp in its last room)
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
	local WORLD = ({
		corrow = {
			title = "The Silent Belfry", halls = { "The White Square", "The Hanging Street", "Under The Last Bell" }, boss = "Where The Bells Were",
			life = rgb(206, 156, 74), second = rgb(112, 92, 74), floor = { rgb(142, 138, 130), M.Slate }, wall = { rgb(168, 165, 156), M.Limestone },
		},
		isaura = {
			title = "The Still Rain", halls = { "The White Terrace", "The Hanging Garden", "The Last Window" }, boss = "Where The Rain Was",
			life = rgb(110, 184, 232), second = rgb(178, 142, 220), floor = { rgb(143, 146, 149), M.Marble }, wall = { rgb(166, 169, 171), M.Marble },
		},
		marrowen = {
			title = "The Mown Field", halls = { "The White Acre", "The Hanging Row", "The Last Swath" }, boss = "Where The Field Was",
			life = rgb(188, 48, 54), second = rgb(214, 162, 82), floor = { rgb(146, 142, 132), M.Limestone }, wall = { rgb(171, 166, 156), M.Plaster },
		},
		saverne = {
			title = "The Drained Sea", halls = { "The White Shore", "The Hanging Fleet", "The Lowest Tide" }, boss = "Where The Sea Was",
			life = rgb(78, 172, 158), second = rgb(224, 128, 108), floor = { rgb(139, 144, 142), M.Sandstone }, wall = { rgb(164, 168, 166), M.Limestone },
		},
	} :: any)[id]

	-- one of its things, `s` times its size, standing at `cf`. white, or (a, b) its colors
	local function thing(b: any, cf: CFrame, s: number, a: Color3, c: Color3, k: number)
		if id == "corrow" then
			b:deco(V3(5 * s, 6 * s, 6 * s), cf * CFrame.new(0, 3.2 * s, 0) * UPRIGHT, a, M.Metal, { shape = CYL, name = "Bell", role = "bell_great", shadow = true })
			b:deco(V3(3.4 * s, 0.7 * s, 0.7 * s), cf * CFrame.new(0, 6.4 * s, 0), c, M.Wood, { shape = CYL, name = "BellYoke", role = false })
		elseif id == "isaura" then
			if k % 2 == 0 then
				b:deco(V3(5 * s, 8 * s, 0.6 * s), cf * CFrame.new(0, 4.4 * s, 0), a, M.Glass, { name = "Pane", role = "window_lancet", transparency = 0.1, shadow = true })
			else
				b:deco(V3(2.6 * s, 7 * s, 2.6 * s), cf * CFrame.new(0, 3.5 * s, 0) * CFrame.Angles(0.06, k, 0.05), a, M.Glass, { name = "Shard", role = "crystal_shard", transparency = 0.1, shadow = true })
				b:deco(V3(1.6 * s, 4 * s, 1.6 * s), cf * CFrame.new(2 * s, 2 * s, 0.6 * s) * CFrame.Angles(-0.1, k * 2, -0.14), c, M.Glass, { name = "Shard", role = "crystal_shard", transparency = 0.1 })
			end
		elseif id == "marrowen" then
			for j = -1, 1, if s > 0.9 and s < 1.3 then 2 else 1 do -- (two bundles in a row or a bay, three in the greatest)
				b:deco(V3(6 * s, 1.9 * s, 1.9 * s), cf * CFrame.new(j * 1.1 * s, 2.9 * s, math.abs(j) * 0.5 * s) * CFrame.Angles(0, 0, j * -0.16) * UPRIGHT, a, M.Fabric, { name = "Sheaf", role = "stick_bundle", shadow = true })
			end
			b:deco(V3(0.9 * s, 3 * s, 3 * s), cf * CFrame.new(0, 2.6 * s, 0.2 * s) * UPRIGHT, c, M.Fabric, { shape = CYL, name = "SheafBand", role = false })
		elseif k % 3 == 0 then
			b:deco(V3(6 * s, 8.4 * s, 1.7 * s), cf * CFrame.new(0, 4.2 * s, 0) * CFrame.Angles(0.12, 0, 0.1), c, M.CorrodedMetal, { name = "Anchor", role = "anchor", shadow = true })
		elseif k % 3 == 1 then
			b:deco(V3(3.2 * s, 6 * s, 3.2 * s), cf * CFrame.new(0, 3 * s, 0), a, M.Pebble, { name = "Coral", role = "coral_branch", shadow = true })
			b:deco(V3(2.2 * s, 3.6 * s, 2.2 * s), cf * CFrame.new(2.2 * s, 1.8 * s, 0.8 * s) * CFrame.Angles(0, 1, 0.2), c, M.Pebble, { name = "Coral", role = "coral_branch" })
		else
			b:deco(V3(4.6 * s, 2.4 * s, 4.6 * s), cf * CFrame.new(0, 1.2 * s, 0) * CFrame.Angles(0, k, 0), a, M.SmoothPlastic, { name = "Shell", role = "shells", shadow = true })
		end
	end
	-- its round foot, with a brass edge: where a thing was put when it was finished
	local function foot(b: any, cf: CFrame, r: number)
		b:deco(V3(0.8, r * 2 + 0.7, r * 2 + 0.7), cf * CFrame.new(0, 0.25, 0) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "FootEdge", role = false })
		b:deco(V3(1.2, r * 2, r * 2), cf * CFrame.new(0, 0.5, 0) * UPRIGHT, WHITE, M.Marble, { shape = CYL, name = "Foot", role = false })
	end
	-- a line down from the roof with a brass point: it was hung here to see whether everything stands straight
	local function plumb(b: any, room: any, at: Vector3, y: number, s: number, plain: boolean?)
		local top = room.floorY + room.H
		b:deco(V3(top - y, 0.16, 0.16), CFrame.new(at.X, (top + y) / 2, at.Z) * UPRIGHT, WHITE, M.Neon, { shape = CYL, name = "PlumbLine", role = false, transparency = 0.2 })
		b:deco(V3(1.6 * s, 1.6 * s, 1.6 * s), CFrame.new(at.X, y, at.Z), BRASS, M.Metal, { shape = BALL, name = "PlumbBob", role = false })
		if plain then
			return
		end
		b:deco(V3(0.6 * s, 1 * s, 1 * s), CFrame.new(at.X, y + 0.8 * s, at.Z) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "PlumbCap", role = false })
		b:deco(V3(1.3 * s, 0.6 * s, 0.6 * s), CFrame.new(at.X, y - 1 * s, at.Z) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "PlumbTip", role = false })
	end
	-- a bay of the wall: a white arch with one of its things in it, and a brass ruler under it
	local function bay(b: any, base: CFrame, i: number, H: number)
		local h = math.min(H - 4, 25)
		for s = -1, 1, 2 do
			b:deco(V3(h, 2.4, 2.4), base * CFrame.new(s * 9, h / 2, -1.4) * UPRIGHT, BONE, M.Marble, { shape = CYL, name = "BayColumn", role = false, shadow = true })
			b:deco(V3(1, 3.2, 3.2), base * CFrame.new(s * 9, h, -1.4) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "BayCap", role = false })
		end
		-- (the arch: five stones, bent over)
		for k = -2, 2 do
			local a = k * 0.56
			b:deco(V3(5.6, 1.9, 2.2), base * CFrame.new(math.sin(a) * 9, h - 0.4 + math.cos(a) * 3.4 - 1, -1.4) * CFrame.Angles(0, 0, -a * 0.72), WHITE, M.Marble, { name = "ArchStone", role = false })
		end
		b:deco(V3(16, h - 2, 0.5), base * CFrame.new(0, h / 2, -0.35), ASH, WORLD.wall[2], { name = "BayBack", role = false })
		b:deco(V3(1.2, 7.2, 7.2), base * CFrame.new(0, 0.5, -3.4) * UPRIGHT, WHITE, M.Marble, { shape = CYL, name = "Foot", role = false })
		thing(b, base * CFrame.new(0, 1.1, -3.4), 1.25, WHITE, BONE, i)
		plumb(b, { floorY = base.Position.Y, H = H }, (base * CFrame.new(0, 0, -3.4)).Position, base.Position.Y + 14.5, 0.8, true)
	end
	local floorColor = WORLD.floor[1]
	return {
		story = true, noShift = true,
		title = WORLD.title,
		names = { halls = WORLD.halls, boss = WORLD.boss, ["break"] = "The One That Was Missed" },
		floor = WORLD.floor, wall = WORLD.wall,
		roof = { rgb(188, 186, 182), M.Plaster },
		trim = { BRASS, M.Metal },
		bands = { { 2.4, 1.6, WHITE, M.Marble }, { -4, 0.8, BRASS, M.Metal } },
		light = LIGHT,
		bright = 1.15, bossBright = 1.9, -- (white shows itself: it is easily too much)
		door = "slab", doorColor = BONE, doorMaterial = M.Marble,
		arch = "arch_stone",
		hazard = { id = "ruled", name = "A white line", shape = "line", status = "stun", color = rgb(255, 250, 238) },
		pieces = {
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(1.6, 6.6, 6.6), CFrame.new(at + V3(0, 0.8, 0)) * UPRIGHT, WHITE, M.Marble, { shape = CYL, name = "PillarFoot", role = false })
				for k = 0, 2 do
					b:deco(V3(0.6, 5, 5), CFrame.new(at + V3(0, 6 + k * 8, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "PillarBand", role = false })
				end
				return b:solid(V3(room.H, 4.2, 4.2), CFrame.new(at + V3(0, room.H / 2, 0)) * UPRIGHT, BONE, M.Marble, { shape = CYL, name = "Pillar", role = false })
			end,
			-- three of its things, wrapped and roped, waiting to be put away
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(10.4, 0.7, 5.4), cf * CFrame.new(0, 3.2, 0), WHITE, M.Marble, { name = "BlockTop", role = false, shadow = true })
				for k = -1, 1, 2 do
					b:deco(V3(0.5, 3.1, 4.7), cf * CFrame.new(k * 2.6, 1.5, 0), BRASS, M.Metal, { name = "BlockBand", role = false })
				end
				thing(b, cf * CFrame.new(-2.6, 3.4, 0), 0.62, WHITE, BONE, 1)
				thing(b, cf * CFrame.new(2.4, 3.4, 0) * CFrame.Angles(0, 0.6, 0), 0.55, BONE, ASH, 2)
				return b:solid(V3(9.4, 3, 4.4), cf * CFrame.new(0, 1.5, 0), BONE, M.Marble, { name = "Block", role = false })
			end,
		},
		dress = function(b: any, room: any)
			local R, D = room.W, room.D
			b:sides(room, 50, function(base, i)
				bay(b, base, i + room.index, room.H)
			end)
			b:ends(room, 50, function(base, i)
				bay(b, base, i * 2 + room.index, room.H)
			end)
			-- THE LINE: from the way in to the way out, and never a step to either side
			b:flat(room, 0, D / 2, 1.5, D - 6, WHITE, M.Neon, 0.25)
			for s = -1, 1, 2 do
				b:flat(room, s * 1.4, D / 2, 0.35, D - 6, BRASS, M.Metal, 0)
			end
			-- (and marks along it, long and short, like on a ruler)
			for k = 1, math.floor((D - 12) / 8) do
				b:flat(room, 0, 6 + k * 8, if k % 4 == 0 then 13 else 6, 0.4, dark(floorColor, 0.3), M.Slate, 0)
			end
			if room.kind == "boss" then
				return
			end
			-- the rows: all the same, all looking the same way
			for s = -1, 1, 2 do
				for k = 0, 2 do
					local z = D * (0.22 + k * 0.28)
					local x = s * (R / 2 - 15)
					foot(b, room:cf(x, 0, z), 3)
					K.mark(room, b:solid(V3(2.6, 4, 4), room:cf(x, 1.3, z) * UPRIGHT, BONE, M.Marble, { shape = CYL, name = "RowBlock", role = false }))
					thing(b, room:cf(x, 2.6, z), 0.95, WHITE, BONE, k + room.index)
				end
			end
			-- THE ONE THAT WAS MISSED: over on its side, in its own colors, and its world still growing under it
			local side = if room.index % 2 == 0 then -1 else 1
			local lost = room:cf(side * (R / 2 - 13), 0, D * 0.36)
			for k = 0, 2 do
				b:disc((lost * CFrame.new(k * 2.4 - 2, 0.06 + k * 0.03, (k % 2) * 3 - 1)).Position, 11 - k * 2.5, WORLD.life:Lerp(WORLD.second, k / 2), if id == "marrowen" then M.Grass elseif id == "saverne" then M.Sand else M.Slate, 0.1)
			end
			thing(b, lost * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, side * 0.7, 0.22), 1.1, WORLD.life, WORLD.second, room.index)
			for k = 1, 5 do
				local a = k * 1.31
				local at = lost * CFrame.new(math.cos(a) * (4 + k % 2 * 2), 0, math.sin(a) * (4 + k % 2 * 2))
				if id == "marrowen" then
					b:deco(V3(2, 2, 2), at * CFrame.new(0, 0.9, 0), pale(WORLD.life, 0.12), M.Grass, { name = "RedGrass", role = "grass_tuft" })
				elseif id == "saverne" then
					b:deco(V3(1.8, 0.9, 1.8), at * CFrame.new(0, 0.45, 0) * CFrame.Angles(0, a, 0), pale(WORLD.second, 0.3), M.SmoothPlastic, { name = "Shell", role = "shells" })
				else
					thing(b, at * CFrame.Angles(0, a, 0.3), 0.26, WORLD.life, WORLD.second, 1)
				end
			end
			local lamp = b:deco(V3(0.6, 0.6, 0.6), lost * CFrame.new(0, 7, 0), WORLD.life, M.Neon, { shape = BALL, name = "LostGlow", role = "glow_bloom", transparency = 0.4 })
			b:light(lamp, WORLD.life, 26, 1.8)
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a lamp as round and as white as everything else, on its line
			if room.kind == "boss" then
				at = V3(at.X, math.min(at.Y, room.floorY + 40), at.Z)
			end
			local top = room.floorY + room.H
			b:deco(V3(top - at.Y, 0.24, 0.24), CFrame.new(at.X, (top + at.Y) / 2, at.Z) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "Rod", role = false })
			b:deco(V3(0.8, 5.4, 5.4), CFrame.new(at + V3(0, 1.5, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "LampRim", role = false })
			return b:deco(V3(3, 3, 3), CFrame.new(at), LIGHT, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.1 })
		end,
		-- with everything standing: whoever fights there sees their feet. The floor is walked where somebody may
		-- stand, and over the darkest place there's a soft light with no lamp to be seen, till no place is dark
		settle = function(b: any, entry: any, holder: any)
			local spots = table.clone(entry.spawns)
			table.insert(spots, entry.bossSpot)
			local lit = table.create(#spots, 0)
			local function shine(at: Vector3, range: number, brightness: number)
				for i, s in spots do
					local d = (at - (s + V3(0, 3, 0))).Magnitude
					if d < range then
						lit[i] += brightness * (1 - d / range) ^ 2
					end
				end
			end
			for _, l in holder:GetDescendants() do
				if l:IsA("PointLight") and l.Parent and l.Parent:IsA("BasePart") then
					shine(l.Parent.CFrame.Position, l.Range, l.Brightness)
				end
			end
			for _ = 1, SOFT do
				local low = 1
				for i in spots do
					if lit[i] < lit[low] then
						low = i
					end
				end
				if lit[low] >= 0.5 then
					break
				end
				local at = spots[low] + V3(0, 17, 0)
				b:light(b:deco(V3(1, 1, 1), CFrame.new(at), WHITE, M.SmoothPlastic, { transparency = 1, name = "SkyLight", role = false }), LIGHT, 60, 1.2)
				shine(at, 60, 1.2)
			end
		end,
		bossGrow = 1.0,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- the greatest thing it had, white from top to bottom, with a line hung in front of it
			local wall = room:cf(0, 0, D - 9)
			for k = 0, 2 do
				b:deco(V3(2, 34 - k * 5, 15 - k * 3), wall * CFrame.new(0, 1 + k * 2, 0), if k % 2 == 0 then BONE else WHITE, M.Marble, { name = "GreatStep", role = false, shadow = true }).Size = V3(34 - k * 5, 2, 15 - k * 3)
			end
			local at = wall * CFrame.new(0, 6, 0)
			if id == "corrow" then
				b:deco(V3(20, 22, 22), at * CFrame.new(0, 11, 0) * UPRIGHT, WHITE, M.Metal, { shape = CYL, name = "GreatBell", role = "bell_great", shadow = true })
				b:deco(V3(30, 2.6, 2.6), at * CFrame.new(0, 23, 0), BRASS, M.Metal, { shape = CYL, name = "GreatYoke", role = false })
			elseif id == "isaura" then
				b:deco(V3(1, 30, 30), at * CFrame.new(0, 16, 4) * CFrame.Angles(0, math.rad(90), 0), WHITE, M.Glass, { shape = CYL, name = "GreatRose", role = "rose_window", transparency = 0.05 })
				for s = -1, 1, 2 do
					b:deco(V3(8, 24, 1), at * CFrame.new(s * 21, 12, 4), BONE, M.Glass, { name = "GreatPane", role = "window_lancet", transparency = 0.1 })
				end
			elseif id == "marrowen" then
				for k = -1, 1 do
					thing(b, at * CFrame.new(k * 8.4, 0, 1 + math.abs(k)) * CFrame.Angles(0, k * -0.2, 0), 2.7 - math.abs(k) * 0.35, WHITE, BONE, k + 2)
				end
				b:deco(V3(8, 7, 14), at * CFrame.new(-24, -2.4, -2) * CFrame.Angles(0, 0.5, 0), WHITE, M.WoodPlanks, { name = "GreatCart", role = "handcart", shadow = true })
			else
				b:deco(V3(19, 26, 5), at * CFrame.new(0, 13, 2) * CFrame.Angles(0, 0, 0.07), WHITE, M.Metal, { name = "GreatAnchor", role = "anchor", shadow = true })
				for s = -1, 1, 2 do
					b:deco(V3(7, 4, 18), at * CFrame.new(s * 20, -3.6, -3) * CFrame.Angles(0, s * 0.6, s * 0.12), BONE, M.Wood, { name = "Boat", role = "boat_row", shadow = true })
				end
			end
			-- (six round lamps low along the walls: no corner of a white room is dark)
			for s = -1, 1, 2 do
				for z = 0.12, 0.92, 0.39 do
					b:light(b:deco(V3(2.6, 2.6, 2.6), room:cf(s * (room.W / 2 - 13), 15, D * z), LIGHT, M.Neon, { shape = BALL, name = "WallGlobe", role = "glow_bloom", transparency = 0.1 }), LIGHT, 64, 1.7)
				end
			end
			for s = -1, 1, 2 do
				foot(b, room:cf(s * room.W * 0.36, 0, D - 13), 4.6)
				thing(b, room:cf(s * room.W * 0.36, 1.1, D - 13), 1.7, WHITE, BONE, if s < 0 then 1 else 3)
			end
			plumb(b, room, (wall * CFrame.new(0, 0, -7)).Position, room.floorY + 9, 2.4)
			b:glow(room:at(0, math.min(H - 6, 26), D - 14), 1.6, LIGHT, 60, 1.6, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
