--[[
	THE INSIDE OF A HOME, FURNISHED (BitLeveling, server; Homes.build calls it). Every home had a rug, a
	block for a sofa and a block for a bed. Now each is lived in, by its size: a kitchen along the
	front wall, a sofa and its table, a dining table, the bed made up with its headboard and lamps, a
	study with shelves of books, windows with curtains, pictures, plants, a rail and a cornice round the
	walls. A dearer home has the same rooms in better stuff (PALETTE).

	The things you use (the bench, the rack, the bed, the door) stay exactly where Homes puts them.
	Everything here is against a wall or under a table: the way in and every doorway stay clear, and
	nothing small can be bumped into.

		HomeFurnish(model, at, plan, tier)
]]

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material

local PALETTE = {
	{ wood = C(176, 136, 96), dark = C(96, 72, 54), cloth = C(96, 128, 122), accent = C(222, 142, 84), metal = C(120, 122, 126), top = C(214, 206, 192) },
	{ wood = C(168, 122, 82), dark = C(84, 64, 50), cloth = C(88, 108, 142), accent = C(226, 176, 92), metal = C(110, 114, 122), top = C(226, 222, 212) },
	{ wood = C(146, 104, 70), dark = C(70, 56, 48), cloth = C(134, 88, 80), accent = C(94, 152, 132), metal = C(120, 124, 132), top = C(232, 230, 224) },
	{ wood = C(128, 88, 60), dark = C(60, 48, 42), cloth = C(76, 98, 88), accent = C(206, 156, 84), metal = C(176, 142, 88), top = C(228, 224, 216) },
	{ wood = C(92, 78, 70), dark = C(46, 46, 54), cloth = C(70, 80, 106), accent = C(212, 178, 112), metal = C(204, 176, 116), top = C(238, 238, 240) },
	{ wood = C(110, 74, 50), dark = C(56, 40, 34), cloth = C(116, 44, 52), accent = C(216, 180, 104), metal = C(208, 174, 104), top = C(240, 234, 222) },
}
local BOOKS = { C(152, 62, 54), C(54, 84, 128), C(206, 164, 92), C(74, 112, 84), C(216, 206, 186), C(98, 72, 118) }

return function(model: Instance, at: Vector3, p: any, tier: number)
	local P = PALETTE[math.clamp(tier, 1, #PALETTE)]
	local w, d, h = p.w, p.d, p.h
	local hw, hd = w / 2, d / 2
	-- everything is drawn from a spot on the floor and the way it faces (its -Z)
	local function set(x: number, z: number, turn: number)
		local base = CFrame.new(at + V(x, 0, z)) * A(0, turn, 0)
		return function(name: string, px: number, py: number, pz: number, sx: number, sy: number, sz: number, color: Color3, mat: Enum.Material?, solid: boolean?, rot: CFrame?): BasePart
			local q = Instance.new("Part")
			q.Name, q.Anchored, q.CanTouch = name, true, false
			q.CanCollide, q.CanQuery = solid == true, solid == true
			q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			q.Size = V(sx, sy, sz)
			q.CFrame = base * CFrame.new(px, py, pz) * (rot or CFrame.new())
			q.Color, q.Material = color, mat or M.SmoothPlastic
			q.CastShadow = math.max(sx, sy, sz) > 2
			q.Parent = model
			return q
		end
	end
	local function lit(q: BasePart, range: number, power: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = C(255, 214, 160), range, power, false
		l.Parent = q
	end
	local function plant(x: number, z: number, tall: number)
		local b = set(x, z, 0)
		b("Pot", 0, 0.8, 0, 1.7, 1.6, 1.7, P.accent, M.Slate)
		b("PotRim", 0, 1.65, 0, 2, 0.3, 2, P.top, M.Slate)
		for k = 0, 3 do
			local a = k * 1.57 + 0.4
			b("Leaf", math.cos(a) * 0.55, 1.7 + tall / 2, math.sin(a) * 0.55, 0.9, tall, 0.3, C(66, 118 + k * 9, 72), M.LeafyGrass, false, A(math.sin(a) * 0.34, -a, math.cos(a) * -0.34))
		end
	end
	local function picture(x: number, y: number, z: number, turn: number, wide: number, tall: number, k: number)
		local b = set(x, z, turn)
		b("Frame", 0, y, 0, wide + 0.5, tall + 0.5, 0.2, P.dark, M.Wood)
		b("Picture", 0, y, -0.12, wide, tall, 0.1, BOOKS[k % #BOOKS + 1]:Lerp(P.top, 0.4))
		b("Picture", wide * 0.12, y - tall * 0.18, -0.2, wide * 0.6, tall * 0.4, 0.06, BOOKS[(k + 2) % #BOOKS + 1])
	end
	-- (a window that looks out on an evening city, its curtains tied back)
	local function window(x: number, z: number, turn: number, wide: number)
		local tall = math.min(6, h * 0.5)
		local y = 3.2 + tall / 2
		local b = set(x, z, turn)
		b("WindowSky", 0, y, 0, wide, tall, 0.12, C(98, 128, 178), M.SmoothPlastic)
		for k = 0, 3 do
			local bh = tall * (0.24 + ((k * 7) % 4) * 0.1)
			b("WindowCity", (k - 1.5) * wide / 4, y - tall / 2 + bh / 2, -0.08, wide / 4 - 0.1, bh, 0.06, C(58 + k * 6, 72 + k * 5, 108), M.SmoothPlastic)
		end
		b("WindowFrame", 0, y + tall / 2 + 0.2, -0.15, wide + 0.9, 0.45, 0.5, P.top, M.Wood)
		b("WindowSill", 0, y - tall / 2 - 0.2, -0.35, wide + 1.1, 0.4, 1, P.top, M.Wood)
		b("WindowBar", 0, y, -0.18, 0.25, tall, 0.2, P.top, M.Wood)
		b("CurtainRail", 0, y + tall / 2 + 0.7, -0.5, wide + 3.4, 0.2, 0.2, P.metal, M.Metal)
		for s = -1, 1, 2 do
			b("Curtain", s * (wide / 2 + 0.75), y - 0.3, -0.5, 1.6, tall + 1.8, 0.45, P.cloth, M.Fabric)
			b("CurtainTie", s * (wide / 2 + 0.75), y - tall * 0.2, -0.52, 1.7, 0.3, 0.55, P.accent, M.Fabric)
		end
	end
	local function shelves(x: number, z: number, turn: number, wide: number, tall: number)
		local b = set(x, z, turn)
		b("Bookcase", 0, tall / 2, 0, wide, tall, 0.4, P.dark, M.Wood)
		for s = -1, 1, 2 do
			b("BookcaseSide", s * (wide / 2 - 0.15), tall / 2, -0.8, 0.3, tall, 1.6, P.wood, M.Wood, true)
		end
		local rows = math.max(2, math.floor(tall / 2.4))
		for r = 0, rows do
			b("Shelf", 0, 0.2 + r * (tall - 0.4) / rows, -0.8, wide, 0.24, 1.6, P.wood, M.Wood)
			if r < rows then
				-- (a row of books: three broad bands of spines, a gap with something on it)
				for k = 0, 2 do
					local bw = (wide - 1) / 3 - 0.3
					if (r + k) % 4 ~= 3 then
						b("Books", -wide / 2 + 0.65 + bw / 2 + k * (bw + 0.3), 0.2 + r * (tall - 0.4) / rows + 0.95, -0.75, bw, 1.5 - (k % 2) * 0.2, 1, BOOKS[(r * 2 + k) % #BOOKS + 1], M.Fabric)
					else
						b("Keepsake", -wide / 2 + 0.65 + bw / 2 + k * (bw + 0.3), 0.2 + r * (tall - 0.4) / rows + 0.6, -0.75, 0.8, 0.9, 0.8, P.accent, M.Metal)
					end
				end
			end
		end
	end

	-- ── the walls: a dado rail and a cornice all round ──
	for _, y in { { 3.1, 0.35, P.wood }, { h - 0.3, 0.6, P.top } } do
		-- (in pieces, room by room: it stops at the walls between them)
		local cuts = if p.rooms >= 2 then p.cuts else 1
		local runs = if p.rooms >= 2 then { { -hd, p.back - 0.6 }, { p.back + 0.6, hd } } else { { -hd, hd } }
		for s = -1, 1, 2 do
			for _, r in runs do
				set(0, 0, 0)("Rail", s * (hw - 0.12), y[1], (r[1] + r[2]) / 2, 0.25, y[2], r[2] - r[1], y[3], M.Wood)
			end
		end
		for k = 1, cuts do
			set(0, 0, 0)("Rail", -hw + w * (k - 0.5) / cuts, y[1], -hd + 0.12, w / cuts - 1.2, y[2], 0.25, y[3], M.Wood)
		end
		for s = -1, 1, 2 do
			set(0, 0, 0)("Rail", s * (hw + 3.2) / 2, y[1], hd - 0.12, hw - 3.4, y[2], 0.25, y[3], M.Wood)
		end
	end

	-- ── the front room ──
	-- the sofa Homes used to block out, made: a base, two cushions, arms, a throw; its table on the rug
	do
		local z = d * 0.18
		local rw, rd = math.min(16, w * 0.4), math.min(10, d * 0.3)
		local b = set(0, z, 0)
		b("Rug", 0, 0.06, 0, rw, 0.12, rd, P.cloth:Lerp(P.top, 0.25), M.Fabric)
		b("RugEdge", 0, 0.09, 0, rw - 1.6, 0.12, rd - 1.6, P.accent:Lerp(P.top, 0.45), M.Fabric)
		b("RugField", 0, 0.12, 0, rw - 2.4, 0.12, rd - 2.4, P.cloth, M.Fabric)
		b("Sofa", 0, 0.9, -6, 9, 1.2, 3.4, P.cloth:Lerp(Color3.new(0, 0, 0), 0.18), M.Fabric, true)
		b("SofaBack", 0, 2.5, -7.4, 9, 3, 1, P.cloth, M.Fabric, true)
		for s = -1, 1, 2 do
			b("SofaArm", s * 4.4, 1.7, -6, 1.1, 2.2, 3.6, P.cloth, M.Fabric, true)
			b("SofaSeat", s * 1.95, 1.75, -5.8, 3.7, 0.7, 2.9, P.cloth:Lerp(P.top, 0.18), M.Fabric)
			b("SofaPillow", s * 2.8, 2.7, -6.5, 1.7, 1.6, 0.7, if s < 0 then P.accent else P.top, M.Fabric, false, A(-0.25, s * 0.2, 0.08 * s))
			b("SofaFoot", s * 4, 0.2, -4.6, 0.4, 0.4, 0.4, P.dark, M.Wood)
		end
		b("LowTable", 0, 1.15, -1.6, 5, 0.3, 2.4, P.wood, M.WoodPlanks)
		for s = -1, 1, 2 do
			b("TableLeg", s * 2, 0.5, -1.6, 0.35, 1, 2, P.dark, M.Wood)
		end
		b("Book", -1.1, 1.4, -1.5, 1.1, 0.2, 0.8, BOOKS[tier % #BOOKS + 1], M.Fabric, false, A(0, 0.4, 0))
		b("Cup", 1, 1.5, -1.8, 0.4, 0.45, 0.4, P.top)
	end
	-- the kitchen, along the front wall to the left of the door
	do
		local run = math.min(hw - 8, 18)
		local x0 = -4.4 - run
		local b = set(0, hd - 1.4, 0)
		b("Counter", x0 + run / 2, 1.5, 0, run, 3, 2.4, P.wood, M.Wood, true)
		b("CounterTop", x0 + run / 2, 3.12, -0.1, run + 0.3, 0.3, 2.8, P.top, M.Marble)
		b("Splashback", x0 + run / 2, 4.6, 1.25, run, 2.6, 0.15, P.accent:Lerp(P.top, 0.6), M.Marble)
		b("Cabinets", x0 + run / 2, 7.4, 0.6, run, 2.6, 1.5, P.wood:Lerp(P.top, 0.2), M.Wood)
		b("CabinetLight", x0 + run / 2, 6.02, 0.5, run - 1, 0.12, 0.3, C(255, 226, 182), M.Neon)
		local n = math.max(2, math.floor(run / 3))
		for k = 0, n - 1 do
			local x = x0 + run * (k + 0.5) / n
			b("DrawerLine", x, 1.55, -1.24, run / n - 0.4, 2.3, 0.08, P.wood:Lerp(P.top, 0.18), M.Wood)
			b("Handle", x, 2.4, -1.34, 0.9, 0.12, 0.12, P.metal, M.Metal)
			b("Handle", x, 6.5, -0.2, 0.12, 0.7, 0.12, P.metal, M.Metal)
		end
		b("Hob", x0 + run * 0.28, 3.3, -0.1, 2.4, 0.08, 1.8, C(34, 36, 42), M.Glass)
		b("Pan", x0 + run * 0.28 - 0.5, 3.55, 0.2, 1, 0.4, 1, C(58, 60, 66), M.Metal)
		b("Sink", x0 + run * 0.68, 3.28, -0.1, 2, 0.08, 1.5, C(170, 176, 184), M.Metal)
		b("Tap", x0 + run * 0.68, 4, 0.7, 0.2, 1.3, 0.2, P.metal, M.Metal)
		b("Tap", x0 + run * 0.68, 4.6, 0.3, 0.2, 0.2, 1, P.metal, M.Metal)
		b("Fridge", x0 - 1.6, 3.9, 0, 3, 7.8, 2.6, C(204, 208, 214), M.Metal, true)
		b("FridgeSplit", x0 - 1.6, 5.2, -1.33, 2.9, 0.14, 0.1, C(70, 74, 82), M.Metal)
		b("FridgeHandle", x0 - 0.5, 4.4, -1.42, 0.16, 2.6, 0.2, P.metal, M.Metal)
	end
	-- by the door, to the right: hooks and coats, a chest for shoes, a mirror
	do
		local b = set(math.min(hw - 4, 8), hd - 0.4, 0)
		b("ShoeChest", 0, 1, -0.7, 5, 2, 1.6, P.wood, M.Wood, true)
		b("ShoeTop", 0, 2.1, -0.7, 5.3, 0.24, 1.9, P.dark, M.Wood)
		b("HookRail", 0, 6.4, 0, 5, 0.6, 0.3, P.dark, M.Wood)
		for k = -1, 1 do
			b("Coat", k * 1.5, 4.9, -0.4, 1.2, 2.8, 0.6, ({ P.cloth, P.accent, C(74, 78, 88) })[k + 2], M.Fabric)
		end
	end
	plant(hw - 2.2, hd - 2.4, 3.2)
	if w >= 46 then
		-- a table to eat at
		local b = set(-hw * 0.46, d * 0.18 - 3, 0)
		b("DiningTable", 0, 2.7, 0, 5.6, 0.36, 3.6, P.wood, M.WoodPlanks, true)
		for s = -1, 1, 2 do
			b("DiningLeg", s * 2.2, 1.3, 0, 0.6, 2.6, 2.6, P.dark, M.Wood)
			for q = -1, 1, 2 do
				b("Chair", s * 1.4, 1.5, q * 2.9, 1.6, 0.3, 1.6, P.dark, M.Wood)
				b("ChairBack", s * 1.4, 2.8, q * 3.6, 1.6, 2.4, 0.25, P.dark, M.Wood)
				b("ChairLegs", s * 1.4, 0.7, q * 2.9, 1.2, 1.4, 1.2, P.wood, M.Wood)
			end
		end
		b("Bowl", 0, 3.1, 0, 1.5, 0.5, 1.5, P.accent, M.Marble)
		b("TableShade", 0, h - 3.2, 0, 2.6, 1, 2.6, P.accent, M.Metal)
		b("TableCord", 0, h - 1.4, 0, 0.12, 2.8, 0.12, P.dark, M.Metal)
	end
	for s = -1, 1, 2 do
		window(s * (hw - 0.1), hd * 0.62, s * math.pi / 2, math.min(7, d * 0.2))
	end
	if tier >= 2 then
		picture(-hw + 0.2, h * 0.58, p.back + 4, -math.pi / 2, 3.4, 2.6, tier)
	end

	-- ── the back rooms ──
	-- the bed Homes puts there gets its headboard, its covers, a table and a lamp each side
	do
		local b = set(p.bed.X, p.bed.Z, 0)
		b("Headboard", 0, 2.4, -4.8, 7, 4.8, 0.5, P.dark, M.Wood)
		b("HeadPanel", 0, 2.9, -4.5, 6.2, 2.8, 0.2, P.cloth, M.Fabric)
		b("Quilt", 0, 1.75, 1.2, 6.3, 0.5, 6.8, P.cloth, M.Fabric)
		b("QuiltFold", 0, 1.92, -1.8, 6.35, 0.4, 1.3, P.top, M.Fabric)
		b("Throw", 0, 2.05, 3, 6.4, 0.2, 1.6, P.accent, M.Fabric)
		-- (the side away from the wall: one table, one lamp)
		local s = if p.bed.X < 0 then 1 else -1
		b("NightTable", s * 4.4, 1.1, -3.6, 1.8, 2.2, 1.8, P.wood, M.Wood, true)
		b("LampStem", s * 4.4, 2.7, -3.6, 0.25, 1, 0.25, P.metal, M.Metal)
		lit(b("LampShade", s * 4.4, 3.6, -3.6, 1.2, 1, 1.2, C(255, 226, 178), M.Neon), 12, 0.9)
		if p.rooms == 1 then
			picture(p.bed.X, h * 0.66, -hd + 0.2, math.pi, 3.4, 2, 3)
		end
	end
	if p.rooms >= 2 then
		local cw = w / p.cuts
		for k = 1, p.cuts do
			local mid = -hw + cw * (k - 0.5)
			local training = p.training and k == p.cuts
			if #p.windows == 0 and k == 1 then
				window(mid + (if cw > 26 then 4 else 5), -hd + 0.1, math.pi, math.min(6, cw * 0.24))
			end
			if k == 2 and not training then
				-- the study: a desk under the window or the picture, a wall of books
				local b = set(mid, -hd + 2.2, math.pi)
				b("Desk", 0, 2.7, 0, 7, 0.3, 3, P.wood, M.WoodPlanks, true)
				for s = -1, 1, 2 do
					b("DeskDrawers", s * 2.6, 1.3, 0.2, 1.6, 2.6, 2.4, P.dark, M.Wood, true)
				end
				b("Screen", 0, 4.5, 0.6, 3.8, 2.2, 0.2, C(28, 34, 46), M.Glass)
				b("ScreenGlow", 0, 4.5, 0.48, 3.5, 1.9, 0.06, C(96, 150, 196), M.SmoothPlastic)
				b("ScreenFoot", 0, 3.1, 0.7, 1.2, 0.7, 0.6, C(60, 64, 72), M.Metal)
				b("Keyboard", 0, 2.92, -0.6, 2.4, 0.14, 0.8, C(52, 56, 64))
				b("DeskChair", 0, 1.7, -2.4, 2, 0.4, 2, P.cloth, M.Fabric)
				b("DeskChairBack", 0, 3.2, -3.3, 2, 2.6, 0.35, P.cloth, M.Fabric)
				b("DeskChairStem", 0, 0.8, -2.4, 0.4, 1.5, 0.4, P.metal, M.Metal)
				if cw >= 20 then
					shelves(mid + cw / 2 - 5, -hd + 0.4, math.pi, 6, math.min(9, h - 3))
				end
				if #p.windows == 0 then
					picture(mid, h * 0.68, -hd + 0.2, math.pi, 4, 2, 1)
				end
			elseif k >= 3 and not training then
				-- a quiet room: low table, cushions, a cabinet of things brought back
				local b = set(mid, -hd + 7.5, 0)
				b("Mat", 0, 0.07, 0, 11, 0.14, 8, C(196, 184, 138), M.Fabric)
				b("TeaTable", 0, 1.1, 0, 4, 0.3, 2.6, P.dark, M.Wood)
				b("TeaTableFoot", 0, 0.5, 0, 3, 1, 1.6, P.wood, M.Wood)
				b("TeaPot", 0.4, 1.6, 0, 0.8, 0.7, 0.8, P.accent, M.Slate)
				for _, q in { { -3, 0 }, { 3, 0 }, { 0, -2.6 }, { 0, 2.6 } } do
					b("Cushion", q[1], 0.35, q[2], 1.8, 0.45, 1.8, if q[1] == 0 then P.accent else P.cloth, M.Fabric)
				end
				shelves(mid - cw / 2 + 5, -hd + 0.4, math.pi, 6, math.min(8, h - 3))
				plant(mid + cw / 2 - 2.6, -hd + 2.6, 3.6)
			end
		end
	end

	-- a shade round each of the room's lamps
	for _, lp in p.lamps do
		local b = set(lp.X, lp.Z, 0)
		b("LampShade", 0, lp.Y + 0.1, 0, 3.4, 0.3, 3.4, P.metal, M.Metal)
		b("LampRose", 0, h - 0.15, 0, 1.4, 0.3, 1.4, P.top)
	end
end
