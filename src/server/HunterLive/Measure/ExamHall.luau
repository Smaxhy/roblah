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
	return {
		story = true,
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
			b:ends(room, 34, function(base, i)
				if i % 2 == 0 then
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
