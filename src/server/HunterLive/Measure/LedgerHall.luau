--[[
	THE LEDGER HALLS (the Measure's second act: Games/BitLeveling/MeasureDebt). Everybody it ever read is in
	here, bound in wine red and ink blue, on shelves as high as towers. Ladders on rails, green lamps, the
	desks of the Clerks; and at the end the last desk, under an open book as wide as a house.

	A story's own place, like ExamHall: DungeonBuilder has it (theme "ledgerhall") and no Gate of the city opens
	onto it. Its books are runs of planking: the grain is the spines, a run is never one flat block (boards
	round it, bands over it, single books in front of it).
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local WALNUT, BOARD, BRASS, OLD = rgb(74, 50, 38), rgb(96, 64, 44), rgb(190, 146, 72), rgb(120, 90, 50)
	local WINE, NIGHT, MOSS, TAN = rgb(116, 40, 46), rgb(48, 58, 84), rgb(52, 84, 70), rgb(158, 118, 76)
	local PAPER, INK, LIGHT, SHADE = rgb(232, 224, 204), rgb(40, 38, 48), rgb(255, 232, 190), rgb(42, 104, 78)
	local BOOKS = { WINE, NIGHT, TAN, MOSS, dark(WINE, 0.25), rgb(134, 92, 60) }
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

	-- one book, standing in front of the row or lying: its boards, the paper between, two brass bands
	local function book(b: any, cf: CFrame, s: number, k: number)
		b:deco(V3(1.5 * s, 4 * s, 3 * s), cf, BOOKS[k % #BOOKS + 1], M.Fabric, { name = "Book", role = false })
		b:deco(V3(1.1 * s, 3.7 * s, 0.24 * s), cf * CFrame.new(0, 0, 1.44 * s), PAPER, M.SmoothPlastic, { name = "BookPages", role = false })
		b:deco(V3(1.6 * s, 0.24 * s, 3.04 * s), cf * CFrame.new(0, 1.1 * s, 0), BRASS, M.Metal, { name = "BookBand", role = false })
	end
	-- a tower of shelves: two uprights, a crown, and row over row of spines
	local W = 45
	local function shelf(b: any, base: CFrame, i: number, H: number)
		-- (three rows, each as tall as somebody: every one of these was somebody)
		local rows = 3
		local step = math.clamp((H - 6) / rows, 8.4, 11)
		local h = rows * step + 1.4
		b:deco(V3(W, h, 0.6), base * CFrame.new(0, h / 2, -0.4), dark(WALNUT, 0.4), M.WoodPlanks, { name = "ShelfBack", role = false })
		for s = -1, 1, 2 do
			b:deco(V3(1.5, h + 1.4, 4.2), base * CFrame.new(s * W / 2, (h + 1.4) / 2, -2.2), WALNUT, M.Wood, { name = "ShelfSide", role = false })
		end
		b:deco(V3(W + 1, 1.5, 4.8), base * CFrame.new(0, h + 0.4, -2.3), WALNUT, M.Wood, { name = "ShelfCrown", role = false })
		for r = 0, rows - 1 do
			local y = 0.9 + r * step
			b:deco(V3(W - 1, 0.6, 4), base * CFrame.new(0, y, -2.2), BOARD, M.WoodPlanks, { name = "ShelfBoard", role = false })
			-- (a run of thin ones, whose boards are its spines; then three tomes as wide as a door, no two alike,
			-- and a gap where somebody was taken out)
			local run = 13 + (i + r) % 3 * 2
			local tall = step - 2.8 + ((i + r * 2) % 3) * 0.5
			local flip = if (i + r) % 2 == 0 then 1 else -1
			b:deco(V3(tall, run, 2.8), base * CFrame.new(flip * (-W / 2 + 1 + run / 2), y + 0.3 + tall / 2, -2) * UPRIGHT, BOOKS[(i + r * 2) % #BOOKS + 1], M.WoodPlanks, { name = "Spines", role = false })
			if r == 1 then
				b:deco(V3(run - 0.2, 0.34, 0.2), base * CFrame.new(flip * (-W / 2 + 1 + run / 2), y + 0.3 + tall * 0.76, -3.5), BRASS, M.Metal, { name = "SpineBand", role = false })
			end
			local x = -W / 2 + 2.2 + run
			for k = 0, 2 do
				local w = ({ 5.4, 3.4, 6.6, 4.4 })[(k * 3 + r + i) % 4 + 1]
				local h1 = step - 2.4 - ((i * 3 + r + k * 2) % 5) * 0.55
				local lean = if (k + r + i) % 5 == 0 then 0.13 else 0
				b:deco(V3(w, h1, 3.2 + (k + i) % 2 * 0.5), base * CFrame.new(flip * (x + w / 2), y + 0.35 + h1 / 2, -2.2) * CFrame.Angles(0, 0, flip * lean), BOOKS[(i + r * 2 + k * 2 + 1) % #BOOKS + 1], M.Fabric, { name = "Tome", role = false })
				x += w + (if k == (i + r) % 3 then 4.6 else 0.9)
			end
		end
		if i % 5 == 2 then
			-- (a ladder, on its rail)
			b:deco(V3(W, 0.4, 0.4), base * CFrame.new(0, h - 2.2, -4.9), BRASS, M.Metal, { shape = CYL, name = "LadderRail", role = false })
			local foot, top = base * CFrame.new(5, 0.2, -10.5), base * CFrame.new(5, h - 2, -5)
			for s = -1, 1, 2 do
				local a, c = (foot * CFrame.new(s * 1.5, 0, 0)).Position, (top * CFrame.new(s * 1.5, 0, 0)).Position
				b:deco(V3((c - a).Magnitude, 0.5, 0.5), CFrame.lookAt((a + c) / 2, c) * CFrame.Angles(0, math.rad(90), 0), TAN, M.Wood, { shape = CYL, name = "Ladder", role = false })
			end
			for k = 1, 5 do
				b:deco(V3(3, 0.36, 0.36), CFrame.new(foot.Position:Lerp(top.Position, k / 6)) * base.Rotation, TAN, M.Wood, { shape = CYL, name = "Rung", role = false })
			end
		end
	end
	-- a green lamp on a brass arm
	local function lamp(b: any, cf: CFrame, s: number)
		b:deco(V3(0.4 * s, 1.8 * s, 1.8 * s), cf * CFrame.new(0, 0.2 * s, 0) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "LampFoot", role = false })
		b:deco(V3(3 * s, 0.3 * s, 0.3 * s), cf * CFrame.new(0, 1.6 * s, 0) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "LampPost", role = false })
		b:deco(V3(3.4 * s, 1.3 * s, 1.3 * s), cf * CFrame.new(0, 3.2 * s, 0), SHADE, M.Glass, { shape = CYL, name = "LampShade", role = false })
		b:deco(V3(2.8 * s, 0.6 * s, 0.6 * s), cf * CFrame.new(0, 2.8 * s, 0), LIGHT, M.Neon, { shape = CYL, name = "LampLight", role = "glow_bloom", transparency = 0.1 })
	end
	-- an open book lying: two bent pages, ruled, on a cover
	local function open(b: any, cf: CFrame, s: number)
		b:deco(V3(7 * s, 0.3 * s, 4.6 * s), cf, WINE, M.Fabric, { name = "OpenCover", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(3.2 * s, 0.34 * s, 4.2 * s), cf * CFrame.new(k * 1.62 * s, 0.34 * s, 0) * CFrame.Angles(0, 0, k * 0.12), PAPER, M.SmoothPlastic, { name = "OpenPage", role = false })
			for j = 0, 1 do
				b:deco(V3((2.4 - (j % 2) * 0.7) * s, 0.06, 0.24 * s), cf * CFrame.new(k * 1.6 * s, 0.56 * s, (-1 + j * 1.2) * s) * CFrame.Angles(0, 0, k * 0.12), INK, M.SmoothPlastic, { name = "OpenLine", role = false })
			end
		end
	end
	-- an inkwell with a quill in it
	local function well(b: any, cf: CFrame, s: number, lean: number)
		b:deco(V3(2.4 * s, 3.4 * s, 3.4 * s), cf * CFrame.new(0, 1.2 * s, 0) * UPRIGHT, NIGHT, M.Glass, { shape = CYL, name = "Inkwell", role = false })
		b:deco(V3(0.5 * s, 2.5 * s, 2.5 * s), cf * CFrame.new(0, 2.6 * s, 0) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "InkwellRim", role = false })
		b:deco(V3(0.3 * s, 1.9 * s, 1.9 * s), cf * CFrame.new(0, 2.75 * s, 0) * UPRIGHT, INK, M.SmoothPlastic, { shape = CYL, name = "Ink", role = false })
		local q = cf * CFrame.new(0, 2.6 * s, 0) * CFrame.Angles(0, 0.5, lean)
		b:deco(V3(7.5 * s, 0.24 * s, 0.24 * s), q * CFrame.new(0, 3.4 * s, 0) * UPRIGHT, TAN, M.Wood, { shape = CYL, name = "Quill", role = false })
		for k = 0, 3 do
			local w = ({ 0.7, 1.1, 1, 0.6 })[k + 1]
			b:deco(V3(w * s, 1.25 * s, 0.1), q * CFrame.new((if k % 2 == 0 then 0.18 else -0.1) * s, (3.4 + k * 1.05) * s, 0) * CFrame.Angles(0, 0, 0.16), PAPER, M.Fabric, { name = "QuillFeather", role = false })
		end
	end
	-- a stack of books on the floor, each turned a little further
	local function stack(b: any, room: any, cf: CFrame, n: number, k0: number)
		for k = 0, n - 1 do
			local s = 1 - k * 0.05
			b:deco(V3(5 * s, 1.1, 3.8 * s), cf * CFrame.new(0, 0.6 + k * 1.15, 0) * CFrame.Angles(0, k * 0.5 + k0, 0), BOOKS[(k + k0) % #BOOKS + 1], M.Fabric, { name = "StackBook", role = false })
			b:deco(V3(4.8 * s, 0.7, 0.3), cf * CFrame.new(0, 0.6 + k * 1.15, 0) * CFrame.Angles(0, k * 0.5 + k0, 0) * CFrame.new(0, 0, -1.86 * s), PAPER, M.SmoothPlastic, { name = "BookPages", role = false })
		end
		K.mark(room, b:solid(V3(3, n * 1.1, 3), cf * CFrame.new(0, n * 0.55, 0), dark(WINE, 0.4), M.Fabric, { name = "StackCore", role = false }))
	end
	-- a Clerk's high desk, the stool gone from it
	local function desk(b: any, room: any, cf: CFrame)
		K.mark(room, b:solid(V3(9, 5, 4.4), cf * CFrame.new(0, 2.5, 0), WALNUT, M.WoodPlanks, { name = "HighDesk", role = false, shadow = true }))
		b:deco(V3(10.4, 0.6, 6), cf * CFrame.new(0, 5.3, 0) * CFrame.Angles(math.rad(-9), 0, 0), BOARD, M.Wood, { name = "DeskTop", role = false, shadow = true })
		b:deco(V3(8, 3, 0.3), cf * CFrame.new(0, 2.6, -2.3), WINE, M.Fabric, { name = "DeskPanel", role = false })
		open(b, cf * CFrame.new(-1.2, 5.9, 0.1) * CFrame.Angles(math.rad(-9), 0, 0), 0.9)
		lamp(b, cf * CFrame.new(3.8, 5.7, -1.2), 1)
	end
	return {
		story = true, noShift = true,
		title = "The Ledger Halls",
		names = { halls = { "The Reading Room", "The Interest", "The Fair Copy" }, boss = "The Last Desk", ["break"] = "The Torn Page" },
		floor = { rgb(96, 76, 62), M.WoodPlanks },
		wall = { rgb(84, 68, 60), M.Plaster },
		roof = { rgb(58, 46, 42), M.WoodPlanks },
		trim = { BRASS, M.Metal },
		bands = { { 2.6, 1.4, WALNUT, M.Wood }, { -4, 0.9, BRASS, M.Metal } },
		light = LIGHT,
		bright = 1.7, bossBright = 2.7,
		door = "slab", doorColor = WINE, doorMaterial = M.Fabric,
		arch = "arch_stone",
		hazard = { id = "written", name = "A line of ink", shape = "line", status = "stun", color = rgb(196, 206, 236) },
		pieces = {
			-- a pillar of ledgers: books laid round and round, a brass band every so often
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(1.6, 7, 7), CFrame.new(at + V3(0, 0.8, 0)) * UPRIGHT, WALNUT, M.Wood, { shape = CYL, name = "PillarFoot", role = false })
				for k = 0, 1 do
					b:deco(V3(0.7, 5.4, 5.4), CFrame.new(at + V3(0, 8 + k * 12, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "PillarBand", role = false })
				end
				book(b, CFrame.new(at + V3(0, 3.9, 0)) * CFrame.Angles(0, at.X + at.Z, 0) * CFrame.new(0, 0, -2.2), 0.9, math.floor(math.abs(at.X)))
				return b:solid(V3(room.H, 4.4, 4.4), CFrame.new(at + V3(0, room.H / 2, 0)) * UPRIGHT, BOARD, M.Wood, { shape = CYL, name = "Pillar", role = false })
			end,
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(10, 0.6, 6), cf * CFrame.new(0, 4.5, 0), BOARD, M.Wood, { name = "DeskTop", role = false, shadow = true })
				b:deco(V3(8, 2.6, 0.3), cf * CFrame.new(0, 2.3, -2.2), WINE, M.Fabric, { name = "DeskPanel", role = false })
				open(b, cf * CFrame.new(-1.6, 5, 0), 0.8)
				lamp(b, cf * CFrame.new(3.4, 4.8, -1), 0.9)
				return b:solid(V3(9, 4.2, 4.2), cf * CFrame.new(0, 2.1, 0), WALNUT, M.WoodPlanks, { name = "Desks", role = false })
			end,
		},
		dress = function(b: any, room: any)
			b:sides(room, 68, function(base, i)
				shelf(b, base, i + room.index * 3, room.H)
			end)
			b:ends(room, 66, function(base, i)
				shelf(b, base, i * 2 + room.index + 1, room.H)
			end)
			-- the way down the middle: a wine red runner between two brass lines
			b:flat(room, 0, room.D / 2, 9, room.D - 10, dark(WINE, 0.1), M.Fabric, 0)
			for s = -1, 1, 2 do
				b:flat(room, s * 4.9, room.D / 2, 0.5, room.D - 10, BRASS, M.Metal, 0)
			end
			-- and what they were working on
			local R, D = room.W, room.D
			if room.kind ~= "boss" and room.index == 1 then
				for s = -1, 1, 2 do
					desk(b, room, room:cf(s * 23, 0, 40) * CFrame.Angles(0, s * -0.5, 0))
					stack(b, room, room:cf(s * 31, 0, 74), 4 + s, 1 + s)
				end
				stack(b, room, room:cf(-19, 0, D - 42), 5, 2)
			end
			for k = 1, 5 do
				local x = ((k * 41 + room.index * 13) % math.floor(R - 24)) - (R - 24) / 2
				local z = 12 + (k * 57 + room.index * 29) % math.max(20, math.floor(D - 24))
				b:deco(V3(1.9, 0.06, 2.6), room:cf(x, 0.1 + k * 0.004, z) * CFrame.Angles(0, k * 1.7, 0), PAPER, M.SmoothPlastic, { name = "LoosePage", role = false })
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- three books on a chain, and a green shade under them
			local top = room.floorY + room.H
			if room.kind == "boss" then
				at = V3(at.X, math.min(at.Y, room.floorY + 37), at.Z)
			end
			b:deco(V3(0.35, top - at.Y, 0.35), CFrame.new(at.X, (top + at.Y) / 2, at.Z), OLD, M.Metal, { name = "Rod", role = "chain" })
			b:deco(V3(1.5, 6.4, 6.4), CFrame.new(at + V3(0, 1.9, 0)) * UPRIGHT, SHADE, M.Glass, { shape = CYL, name = "Shade", role = false })
			return b:deco(V3(3.2, 3.2, 3.2), CFrame.new(at), LIGHT, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.08 })
		end,
		bossGrow = 1.0,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- THE BOOK: open on the far wall, a page each side, every line of it a name; one line isn't finished
			local at = math.min(H - 14, 25)
			local mid = room:cf(0, at, D - 4)
			b:deco(V3(3, 25, 3), mid * CFrame.new(0, 0, 0.4), WINE, M.Fabric, { name = "GreatSpine", role = false })
			for s = -1, 1, 2 do
				local page = mid * CFrame.new(s * 15.5, 0, 1.6) * CFrame.Angles(0, s * 0.16, 0)
				b:deco(V3(29, 25, 1), page * CFrame.new(0, 0, -0.9), WINE, M.Fabric, { name = "GreatCover", role = false })
				b:deco(V3(27.4, 23.4, 1), page, PAPER, M.SmoothPlastic, { name = "GreatPage", role = false })
				b:deco(V3(0.3, 23, 0.3), page * CFrame.new(-s * 11, 0, 0.5), rgb(176, 74, 78), M.SmoothPlastic, { name = "GreatMargin", role = false })
				for j = 0, 8 do
					local w = 18 - (j * 7 % 5) * 1.6
					b:deco(V3(w, 0.55, 0.3), page * CFrame.new(-s * 10 + s * w / 2, 9.6 - j * 2.4, 0.5), INK, M.SmoothPlastic, { name = "GreatLine", role = false })
				end
				for y = -1, 1, 2 do
					b:deco(V3(3.4, 3.4, 1.6), page * CFrame.new(s * 13.2, y * 11.2, -0.3), BRASS, M.Metal, { name = "GreatCorner", role = false })
				end
				-- the wells it dips in, as tall as a door
				well(b, room:cf(s * room.W * 0.3, 5, D - 11), 2.2, s * 0.35)
				b:solid(V3(10, 5, 8), room:cf(s * room.W * 0.3, 2.5, D - 11), WALNUT, M.WoodPlanks, { name = "WellBlock", role = false })
				b:deco(V3(10.8, 0.7, 8.8), room:cf(s * room.W * 0.3, 5, D - 11), BRASS, M.Metal, { name = "WellTop", role = false })
			end
			b:glow(room:at(0, at - 13, D - 10), 2.2, LIGHT, 64, 2.2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
