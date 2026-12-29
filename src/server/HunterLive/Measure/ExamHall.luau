--[[
	THE EXAM CENTRE, FOLDED (the Measure's first act: Games/BitLeveling/MeasureArc). The hall where every
	twelve-year-old puts a hand on the orb, seen from the side that looks out of it: pale stone, old brass,
	and the rank cards of everybody who was ever read, row over row. The floor is ruled like paper.

	A place like those in Themes/, but a story's own: DungeonBuilder has it (theme "examhall") and no Gate of
	the city ever opens onto it (`story`: it isn't in DungeonBuilder.themes).
	The cards (RankCard, with their colour as RankBand) turn to face you: client/MeasureLook.
]]
return function(K)
	local V3, rgb, M, dark, BALL, CYL = K.V3, K.rgb, K.M, K.dark, K.BALL, K.CYL
	local STONE, WALL, BRASS, OLD = rgb(104, 102, 104), rgb(112, 108, 106), rgb(190, 146, 72), rgb(120, 90, 50)
	local INK, PAPER, LIGHT = rgb(52, 50, 56), rgb(226, 222, 210), rgb(255, 238, 206)
	-- (the ranks' own colours, E to S, a little faded: they have hung here a long time)
	local RANK = { rgb(142, 150, 158), rgb(96, 158, 108), rgb(84, 136, 196), rgb(148, 106, 190), rgb(206, 146, 62), rgb(196, 74, 78) }

	local function card(b: any, cf: CFrame, k: number, s: number?)
		local z = s or 1
		local c = b:deco(V3(2.7 * z, 3.7 * z, 0.22), cf, PAPER, M.SmoothPlastic, { name = "RankCard", role = false })
		-- (what is printed is on its front only: from behind it is a blank card)
		local band = b:deco(V3(2.1 * z, 1.9 * z, 0.2), cf * CFrame.new(0, 0.6 * z, -0.06), RANK[k % 6 + 1], M.SmoothPlastic, { name = "RankBand", role = false })
		local line = b:deco(V3(1.7 * z, 0.24 * z, 0.2), cf * CFrame.new(0, -0.9 * z, -0.06), INK, M.SmoothPlastic, { name = "RankBand", role = false })
		band.Parent, line.Parent = c, c
		c:SetAttribute("Rank", k % 6 + 1)
		pcall(function()
			game:GetService("CollectionService"):AddTag(c, "RankCard") -- (client/MeasureLook turns it to you)
		end)
		return c
	end
	-- a board of cards in a brass frame, as tall as a door: six of them, two rows; a lamp over it
	local Z = 1.7
	local function board(b: any, base: CFrame, i: number)
		b:deco(V3(13 * Z, 11 * Z, 0.7), base * CFrame.new(0, 13.5, -0.5), dark(WALL, 0.45), M.WoodPlanks, { name = "CardBoard", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(14 * Z, 0.8, 1.3), base * CFrame.new(0, 13.5 + k * 5.7 * Z, -0.6), BRASS, M.Metal, { name = "BoardFrame", role = false })
			b:deco(V3(0.8, 12 * Z, 1.3), base * CFrame.new(k * 6.8 * Z, 13.5, -0.6), BRASS, M.Metal, { name = "BoardFrame", role = false })
			b:deco(V3(1.7, 1.7, 1.7), base * CFrame.new(k * 6.8 * Z, 13.5 + 5.9 * Z, -0.7), BRASS, M.Metal, { shape = BALL, name = "BoardKnob", role = false })
		end
		b:deco(V3(9 * Z, 0.7, 0.7), base * CFrame.new(0, 13.5 + 6.7 * Z, -1.9), OLD, M.Metal, { shape = CYL, name = "BoardLamp", role = false })
		for k = 0, 5 do
			card(b, base * CFrame.new((k % 3 - 1) * 4.1 * Z, 13.5 + (if k < 3 then 2.6 else -2.6) * Z, -1.5), i * 5 + k, Z)
		end
	end
	-- a rule up the wall: a long tick, four short ones, a long one
	local function rule(b: any, base: CFrame, h: number)
		b:deco(V3(2.6, h, 0.5), base * CFrame.new(0, h / 2, -0.4), PAPER, M.SmoothPlastic, { name = "WallRule", role = false })
		for k = 1, math.floor(h / 2.5) do
			local long = k % 5 == 0
			b:deco(V3(if long then 1.9 else 1, 0.2, 0.6), base * CFrame.new(if long then -0.3 else -0.75, k * 2.5 - 1, -0.5), INK, M.SmoothPlastic, { name = "Tick", role = false })
		end
	end
	-- a pair of scales as tall as a man, on a round foot
	local function scales(b: any, at: CFrame, s: number, tip: number)
		b:deco(V3(1.2 * s, 5 * s, 5 * s), at * CFrame.new(0, 0.6 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), OLD, M.Metal, { shape = CYL, name = "ScaleFoot", role = false })
		b:deco(V3(11 * s, 0.8 * s, 0.8 * s), at * CFrame.new(0, 6 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "ScalePost", role = false })
		local beam = at * CFrame.new(0, 11.4 * s, 0) * CFrame.Angles(0, 0, tip)
		b:deco(V3(13 * s, 0.6 * s, 0.9 * s), beam, BRASS, M.Metal, { name = "ScaleBeam", role = false })
		b:deco(V3(1.5 * s, 1.5 * s, 1.5 * s), at * CFrame.new(0, 11.6 * s, 0), BRASS, M.Metal, { shape = BALL, name = "ScaleKnob", role = false })
		for k = -1, 1, 2 do
			local tipAt = (beam * CFrame.new(k * 6.2 * s, 0, 0)).Position
			b:deco(V3(4.6 * s, 0.14 * s, 0.14 * s), CFrame.new(tipAt - V3(0, 2.3 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), OLD, M.Metal, { shape = CYL, name = "ScaleChain", role = false })
			b:deco(V3(0.7 * s, 4.6 * s, 4.6 * s), CFrame.new(tipAt - V3(0, 4.8 * s, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "ScalePan", role = false })
		end
	end
	-- ── what stands about in the hall where they waited (the first one only: `waiting`) ──
	local WOOD, ROPE = rgb(126, 88, 56), rgb(122, 40, 44)
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
	-- a rope between two brass posts, and another: the queue nobody is in
	local function ropes(b: any, room: any, x: number, z0: number, n: number, step: number)
		for k = 0, n do
			local at = room:at(x, 0, z0 + k * step)
			b:deco(V3(0.5, 2.8, 2.8), CFrame.new(at + V3(0, 0.25, 0)) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "RopeFoot", role = false })
			b:deco(V3(4.6, 0.6, 0.6), CFrame.new(at + V3(0, 2.6, 0)) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "RopePost", role = false })
			b:deco(V3(1.15, 1.15, 1.15), CFrame.new(at + V3(0, 5.2, 0)), BRASS, M.Metal, { shape = BALL, name = "RopeKnob", role = false })
			if k < n then
				-- (it hangs: two lengths of it, low in the middle)
				local a, c = at + V3(0, 4.5, 0), at + V3(0, 4.5, -step)
				local low = (a + c) / 2 - V3(0, 1.5, 0)
				for _, q in { { a, low }, { low, c } } do
					local d = q[2] - q[1]
					b:deco(V3(d.Magnitude + 0.2, 0.42, 0.42), CFrame.lookAt((q[1] + q[2]) / 2, q[2]) * CFrame.Angles(0, math.rad(90), 0), ROPE, M.Fabric, { shape = CYL, name = "QueueRope", role = false })
				end
			end
		end
	end
	-- a waiting bench: slats, a back that leans, two iron feet with a rail between
	local function bench(b: any, cf: CFrame, long: number)
		for k = 0, 1 do
			b:deco(V3(long, 0.32, 1.25), cf * CFrame.new(0, 2.3, -0.75 + k * 1.45), WOOD, M.WoodPlanks, { name = "BenchSlat", role = false, shadow = k == 0 })
		end
		b:deco(V3(long, 1.5, 0.3), cf * CFrame.new(0, 4.1, 1.75) * CFrame.Angles(math.rad(12), 0, 0), WOOD, M.WoodPlanks, { name = "BenchBack", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(0.36, 4.6, 4.6), cf * CFrame.new(k * (long / 2 - 1.4), 0.4, 0.5), OLD, M.Metal, { shape = CYL, name = "BenchFoot", role = false })
		end
	end
	-- a clerk's desk: a book open on it, the stamp beside it, a lamp bent over both
	local function clerk(b: any, cf: CFrame)
		b:deco(V3(11, 0.6, 5.4), cf * CFrame.new(0, 4.3, 0), WOOD, M.WoodPlanks, { name = "DeskTop", role = false, shadow = true })
		b:deco(V3(10, 3.4, 0.5), cf * CFrame.new(0, 2.3, -1.9), dark(WOOD, 0.2), M.WoodPlanks, { name = "DeskFront", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(2.4, 4, 4.4), cf * CFrame.new(k * 3.9, 2, 0.2), dark(WOOD, 0.12), M.WoodPlanks, { name = "DeskSide", role = false })
			b:deco(V3(2.5, 0.16, 3.2), cf * CFrame.new(k * 1.22 - 0.6, 4.86, 0.2) * CFrame.Angles(0, 0, k * 0.16), PAPER, M.SmoothPlastic, { name = "LedgerPage", role = false })
		end
		b:deco(V3(5.4, 0.22, 3.5), cf * CFrame.new(-0.6, 4.7, 0.2), rgb(92, 44, 40), M.Leather, { name = "Ledger", role = false })
		b:deco(V3(0.7, 1.3, 1.3), cf * CFrame.new(3.1, 4.95, 0.6) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "Stamp", role = false })
		b:deco(V3(1.3, 0.4, 0.4), cf * CFrame.new(3.1, 5.8, 0.6) * UPRIGHT, WOOD, M.Wood, { shape = CYL, name = "Stamp", role = false })
		b:deco(V3(0.95, 0.95, 0.95), cf * CFrame.new(3.1, 6.6, 0.6), rgb(150, 44, 46), M.SmoothPlastic, { shape = BALL, name = "Stamp", role = false })
		b:deco(V3(3.6, 0.3, 0.3), cf * CFrame.new(-4.4, 6.3, -0.9) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "DeskLamp", role = false })
		b:deco(V3(2.6, 1.3, 1.3), cf * CFrame.new(-3.6, 8, -0.7), rgb(46, 92, 74), M.Glass, { shape = CYL, name = "DeskLamp", role = false })
	end
	-- a wall of drawers: everybody ever read, by their number; three of them are open
	local function drawers(b: any, base: CFrame, cols: number, rows: number)
		local w, h = 4.6, 3
		local W, H = cols * w + 1.4, rows * h + 1.4
		b:solid(V3(W, H + 1.2, 3), base * CFrame.new(0, (H + 1.2) / 2, -1.6), dark(WOOD, 0.35), M.WoodPlanks, { name = "Cabinet", role = false })
		b:deco(V3(W + 1.4, 0.9, 4), base * CFrame.new(0, H + 1.6, -1.8), BRASS, M.Metal, { name = "CabinetTop", role = false })
		b:deco(V3(W + 0.8, 1.2, 3.8), base * CFrame.new(0, 0.6, -1.8), OLD, M.Metal, { name = "CabinetFoot", role = false })
		for j = 0, rows - 1 do
			for i = 0, cols - 1 do
				local out = if (i * 7 + j * 5) % 11 == 3 then 2.1 else 0
				local at = base * CFrame.new((i - (cols - 1) / 2) * w, 2.9 + j * h, -3.25 - out / 2)
				b:deco(V3(w - 0.5, h - 0.5, 0.4 + out), at, if (i + j) % 3 == 0 then WOOD else dark(WOOD, 0.1), M.WoodPlanks, { name = "Drawer", role = false })
				b:deco(V3(0.5, 0.75, 0.75), at * CFrame.new(0, -0.35, -0.35 - out / 2) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { shape = CYL, name = "DrawerKnob", role = false })
				if out > 0 then
					b:deco(V3(w - 1.6, 1.3, 0.12), at * CFrame.new(0.2, h / 2 - 0.1, 0.1) * CFrame.Angles(0.1, 0, 0.05), PAPER, M.SmoothPlastic, { name = "File", role = false })
				end
			end
		end
	end
	-- words on a face of a board
	local function words(p: BasePart, face: Enum.NormalId, text: string, color: Color3)
		pcall(function()
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Number"
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 24
			gui.LightInfluence = 0.2
			gui.Parent = p
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size, t.Position = UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1)
			t.Font = Enum.Font.GothamBlack
			t.TextScaled = true
			t.TextColor3 = color
			t.Text = text
			t.Parent = gui
		end)
	end
	-- a floor scale: a round plate you stand on, its post, and a dial that says a number
	local function plate(b: any, cf: CFrame, s: number, text: string, lean: number)
		b:deco(V3(0.5, 7 * s, 7 * s), cf * CFrame.new(0, 0.25, 0) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "PlateRim", role = false })
		b:deco(V3(0.6, 5.8 * s, 5.8 * s), cf * CFrame.new(0, 0.3, 0) * UPRIGHT, BRASS, M.DiamondPlate, { shape = CYL, name = "Plate", role = false })
		b:deco(V3(6.6 * s, 0.7 * s, 0.7 * s), cf * CFrame.new(0, 3.3 * s, -3.6 * s) * UPRIGHT, BRASS, M.Metal, { shape = CYL, name = "DialPost", role = false })
		b:deco(V3(0.9 * s, 4.8 * s, 4.8 * s), cf * CFrame.new(0, 8 * s, -3.6 * s) * CFrame.Angles(0, math.rad(90), 0), BRASS, M.Metal, { shape = CYL, name = "Dial", role = false })
		local face = b:deco(V3(3.6 * s, 1.5 * s, 0.1), cf * CFrame.new(0, 7.1 * s, -3.6 * s + 0.52 * s), INK, M.SmoothPlastic, { name = "DialNumber", role = false })
		b:deco(V3(1 * s, 4 * s, 4 * s), cf * CFrame.new(0, 8 * s, -3.6 * s) * CFrame.Angles(0, math.rad(90), 0), PAPER, M.SmoothPlastic, { shape = CYL, name = "DialFace", role = false })
		b:deco(V3(0.2 * s, 1.7 * s, 0.12), cf * CFrame.new(0, 8.5 * s, -3.6 * s + 0.56 * s) * CFrame.Angles(0, 0, lean) * CFrame.new(0, 0.6 * s, 0), rgb(150, 44, 46), M.SmoothPlastic, { name = "DialHand", role = false })
		words(face, Enum.NormalId.Back, text, rgb(255, 238, 206))
	end
	-- a board with a number on it, hung from the roof
	local function hung(b: any, room: any, x: number, y: number, z: number, text: string)
		local w, h = 25, 8
		local cf = room:cf(x, y, z)
		local p = b:deco(V3(w, h, 0.8), cf, rgb(44, 42, 48), M.Slate, { name = "NumberBoard", role = false })
		for k = -1, 1, 2 do
			b:deco(V3(w + 1.6, 0.9, 1.4), cf * CFrame.new(0, k * h / 2, 0), BRASS, M.Metal, { name = "BoardFrame", role = false })
			b:deco(V3(0.9, h, 1.4), cf * CFrame.new(k * (w / 2 + 0.3), 0, 0), BRASS, M.Metal, { name = "BoardFrame", role = false })
			local top = room.H - y - h / 2
			b:deco(V3(top, 0.35, 0.35), cf * CFrame.new(k * w * 0.36, h / 2 + top / 2, 0) * UPRIGHT, OLD, M.Metal, { shape = CYL, name = "Rod", role = false })
		end
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			words(p, face, text, rgb(255, 214, 130))
		end
	end
	local function waiting(b: any, room: any)
		local W, D = room.W, room.D
		-- (the queue's two ropes, either side of the ruled line, and open again half way)
		for s = -1, 1, 2 do
			ropes(b, room, s * 13, 60, 3, 12)
			ropes(b, room, s * 13, 118, 2, 12)
			-- the benches, all looking at the line; one of them has been pushed round
			for k = 0, 3 do
				local turn = if s < 0 and k == 1 then 0.5 elseif s > 0 and k == 2 then -0.35 else 0
				bench(b, room:cf(s * (35 + (k % 2) * 2), 0, 34 + k * 21) * CFrame.Angles(0, s * math.rad(90) + turn, 0), 14)
			end
			clerk(b, room:cf(s * 21, 0, D - 34) * CFrame.Angles(0, math.pi + s * 0.3, 0))
		end
		clerk(b, room:cf(-19, 0, 27) * CFrame.Angles(0, math.pi - 0.5, 0))
		plate(b, room:cf(16, 0, 33) * CFrame.Angles(0, -0.5, 0), 0.9, "61.0", 0.5)
		plate(b, room:cf(23, 0, 72) * CFrame.Angles(0, -0.3, 0), 0.9, "0.0", -0.9)
		plate(b, room:cf(-23, 0, 98) * CFrame.Angles(0, 0.3, 0), 0.9, "140.5", 1.2)
		hung(b, room, 0, 25, 92, "NOW: 4,017")
		hung(b, room, 0, 27, math.min(D - 70, 176), "NEXT: YOU")
		-- (and what they dropped)
		for k = 1, 16 do
			local x = ((k * 37) % 58) - 29
			local z = 16 + (k * 53) % 118
			b:deco(V3(1.7, 0.06, 2.3), room:cf(x, 0.09 + k * 0.004, z) * CFrame.Angles(0, k * 1.9, 0), PAPER, M.SmoothPlastic, { name = "Form", role = false })
		end
	end
	return {
		story = true, noShift = true, -- (no blocks that come up out of the floor: its floors have rules of their own)
		title = "The Exam Centre, Folded",
		names = { halls = { "The Waiting Hall", "The Balance", "The Ruled Floor" }, boss = "The Weighing Room", ["break"] = "The Broken Window" },
		floor = { STONE, M.Marble },
		wall = { WALL, M.Plaster },
		roof = { rgb(74, 70, 72), M.Concrete },
		trim = { BRASS, M.Metal },
		bands = { { 3.4, 1.2, OLD, M.WoodPlanks }, { -5, 0.8, BRASS, M.Metal } },
		light = LIGHT,
		bright = 1.5,
		door = "slab", doorColor = PAPER, doorMaterial = M.SmoothPlastic,
		arch = "arch_stone",
		hazard = { id = "ruled", name = "A crossed-out line", shape = "line", status = "stun", color = rgb(255, 250, 238) },
		pieces = {
			-- a plumb line out of the dark: a chain, and the weight at the end of it
			pillar = function(b: any, room: any, at: Vector3): BasePart
				b:deco(V3(5.6, 1.6, 5.6), CFrame.new(at + V3(0, 0.8, 0)), OLD, M.Metal, { name = "PillarFoot", role = false })
				for k = 0, 2 do
					b:deco(V3(0.7, 5, 5), CFrame.new(at + V3(0, 7 + k * 8, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "PillarBand", role = false })
				end
				return b:solid(V3(room.H, 4.2, 4.2), CFrame.new(at + V3(0, room.H / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(168, 162, 150), M.Marble, { shape = CYL, name = "Pillar", role = false })
			end,
			-- the desks where the forms were filled in, one pushed over, and the forms
			cover = function(b: any, _room: any, cf: CFrame): BasePart
				b:deco(V3(10, 0.5, 5), cf * CFrame.new(0, 4.2, 0), rgb(132, 92, 58), M.WoodPlanks, { name = "DeskTop", role = false, shadow = true })
				for k = -1, 1 do
					b:deco(V3(1.6, 0.1, 2.2), cf * CFrame.new(k * 2.8, 4.52, 0.3) * CFrame.Angles(0, k * 0.4, 0), PAPER, M.SmoothPlastic, { name = "Form", role = false })
				end
				scales(b, cf * CFrame.new(3.4, 4.4, -1), 0.24, 0.2)
				return b:solid(V3(9, 4, 4), cf * CFrame.new(0, 2, 0), rgb(110, 76, 48), M.WoodPlanks, { name = "Desks", role = false })
			end,
		},
		dress = function(b: any, room: any)
			b:sides(room, if room.kind == "break" then 34 else 30, function(base, i)
				if (i + room.index) % 4 == 3 then
					rule(b, base, math.min(room.H - 8, 26))
				else
					board(b, base, i + room.index * 3)
				end
			end)
			local first = room.index == 1 and room.kind == "halls"
			if first then
				waiting(b, room)
			end
			b:ends(room, 34, function(base, i, _n, side)
				if first and side == "near" and math.abs((room:cf(0, 0, 0):Inverse() * base).Position.X) < 48 then
					-- (either side of the way in: what they were filed in)
					drawers(b, base, 6, 5)
				elseif i % 2 == 0 then
					board(b, base, i + 7)
				else
					rule(b, base, math.min(room.H - 8, 26))
				end
			end)
			-- the floor is ruled: one long line down the middle of it, and a tick every ten paces
			b:flat(room, 0, room.D / 2, 0.5, room.D - 12, rgb(228, 222, 206), M.SmoothPlastic, 0.15)
			for z = 12, room.D - 8, 13 do
				local long = math.floor(z / 13) % 3 == 0
				for s = -1, 1, 2 do
					b:flat(room, s * (if long then 6 else 3.4), z, if long then 11 else 6, 0.45, rgb(228, 222, 206), M.SmoothPlastic, 0.2)
				end
			end
		end,
		hang = function(b: any, room: any, at: Vector3): BasePart
			-- a lamp on a plumb line, a brass weight under it
			local top = room.floorY + room.H
			b:deco(V3(0.35, top - at.Y, 0.35), CFrame.new(at.X, (top + at.Y) / 2, at.Z), OLD, M.Metal, { name = "Rod", role = "chain" })
			b:deco(V3(1.2, 5.4, 5.4), CFrame.new(at + V3(0, 1.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "Shade", role = false })
			b:deco(V3(2.6, 1.5, 1.5), CFrame.new(at - V3(0, 2.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), BRASS, M.Metal, { shape = CYL, name = "Bob", role = false })
			return b:deco(V3(3.4, 3.4, 3.4), CFrame.new(at), LIGHT, M.Neon, { shape = BALL, name = "Globe", role = "glow_bloom", transparency = 0.08 })
		end,
		bossGrow = 1.0,
		boss = function(b: any, room: any)
			local D, H = room.D, room.H
			-- THE ORB, awake: an eye as wide as a house over the far wall, brass lids round it
			local at = math.min(H - 15, 27)
			local eye = room:cf(0, at, D - 5)
			b:deco(V3(4, 25, 25), eye * CFrame.Angles(0, math.rad(90), 0), OLD, M.Metal, { shape = CYL, name = "OrbSeat", role = false })
			b:deco(V3(19, 19, 19), eye * CFrame.new(0, 0, 3), rgb(214, 220, 230), M.Glass, { shape = BALL, name = "MeasureOrb", role = false })
			b:deco(V3(7, 7, 7), eye * CFrame.new(0, 0, 9.4), rgb(255, 250, 236), M.Neon, { shape = BALL, name = "MeasureIris", role = "glow_bloom" })
			b:deco(V3(2.6, 2.6, 2.6), eye * CFrame.new(0, 0, 12), INK, M.SmoothPlastic, { shape = BALL, name = "MeasurePupil", role = false })
			for k = -1, 1, 2 do
				for j = 0, 4 do
					local a = math.rad(-52 + j * 26)
					b:deco(V3(7, 1.5, 3), eye * CFrame.Angles(0, 0, a) * CFrame.new(0, k * 11.4, 4.5), BRASS, M.Metal, { name = "OrbLid", role = false })
				end
			end
			for side = -1, 1, 2 do
				scales(b, room:cf(side * room.W * 0.3, 0, D - 12), 2.1, side * 0.16)
				b:solid(V3(9, 6, 7), room:cf(side * room.W * 0.3, 3, D - 6), dark(WALL, 0.25), M.Marble, { name = "ScaleBlock", role = false })
			end
			b:glow(room:at(0, at - 14, D - 10), 2.4, LIGHT, 64, 2.2, BALL, "glow_bloom")
			K.bossRing(b, room)
		end,
	}
end
