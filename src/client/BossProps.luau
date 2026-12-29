--[[
	WHAT STANDS AND LIES IN A BOSS'S SCENE (BitLeveling, client): the blades, shields and coats of whoever
	came before you, a throne, an open book, a wall's stones, a drift of snow. None of them is one bare
	block: each is put together of rods, wedges and rounded pieces, and moves, fades and flies as one thing.
	(client/BossSet hands these to every scene as C:sword(...), C:book(...) and so on.)

		C:thing(cf, list, name)      any of your own: list = { { kind, size, place, color, material, fine }, ... }
		                             kind: "rod" (its length along X), "ball", "egg", "wedge", "corner", "slab";
		                             fine: left out on Low
		C:put(T, cf)                 the whole of it goes there
		C:see(T, k)                  how much of it is there: 1 all, 0 nothing
		C:throw(T, velocity, ...)    it flies whole (client/BossSet)

		C:sword(cf, L, o)            cf: its guard, the blade up its Y, L from pommel to point
		C:axe(cf, L) C:spear(cf, L)  cf: the foot of the shaft, the head up its Y
		C:shield(cf, r, paint)       cf: its middle, its face up its Y
		C:helm(cf, s) C:coat(cf, s, color)
		C:rock(cf, size, color)      a wall's stone, its face toward +Z: it breaks in two (T.halves)
		C:disc(cf, r, color)         a round stone let into the floor
		C:throne(cf, w, top)         cf: the front of the seat, on the floor, its back toward +Z -> its things
		C:book(cf, w, d)             open, face up cf's Y, its head toward -Z -> { base, write(k), leaf(k) }
		C:page(size, color)          one loose leaf, bent as paper is
]]
local Players = game:GetService("Players")

local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local rgb = Color3.fromRGB
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local ZERO, IDENT = Vector3.zero, CFrame.identity
-- (a rod is as long as its X: up)
local UPRIGHT = A(0, 0, rad(90))
local ALONG = A(0, rad(90), 0)

local WOOD, LEATHER, STEEL, BRASS = rgb(78, 58, 44), rgb(64, 44, 34), rgb(158, 166, 180), rgb(136, 110, 66)

-- a wedge's three ways: its foot along x, its rise along y, its tall side toward z
local function lay(x: Vector3, y: Vector3, z: Vector3): CFrame
	return CFrame.fromMatrix(ZERO, x, y, z)
end

return function(Stage: any)
	-- ── one thing of many pieces ─────────────────────────────────────────────────────────
	function Stage:thing(cf: CFrame, list: { any }, name: string?): any
		local T: any = { cf = cf, parts = {} }
		for _, e in list do
			if e[6] and self.low then
				continue
			end
			local kind, size, place, color, mat = e[1], e[2], e[3], e[4], e[5]
			local p: any
			if kind == "egg" then
				p = self:round(size, cf * place, color, mat)
			else
				p = self:block(size, cf * place, color, mat, if kind == "wedge" then "WedgePart" elseif kind == "corner" then "CornerWedgePart" else nil)
				if p and (kind == "rod" or kind == "ball") then
					p.Shape = if kind == "rod" then Enum.PartType.Cylinder else Enum.PartType.Ball
				end
			end
			if p then
				if name then
					p.Name = name
				end
				table.insert(T.parts, { p = p, at = place })
			end
		end
		return T
	end
	function Stage:put(T: any, cf: CFrame)
		if not T then
			return
		end
		T.cf = cf
		for _, e in T.parts do
			e.p.CFrame = cf * e.at
		end
	end
	function Stage:see(T: any, k: number)
		if not T or T.shown == k then
			return
		end
		T.shown = k
		for _, e in T.parts do
			e.p.Transparency = 1 - k
		end
	end

	-- ── what the ones before you left ─────────────────────────────────────────────────────
	function Stage:sword(cf: CFrame, L: number, o: any?): any
		o = o or {}
		local steel, trim, grip = o.steel or STEEL, o.trim or BRASS, o.grip or LEATHER
		local w, th = L * (o.wide or 0.08), L * 0.03
		local blade, tip, hold = L * 0.62, L * 0.13, L * 0.2
		local list: { any } = {}
		for s = -1, 1, 2 do
			-- (each half is ground down to an edge on both faces)
			table.insert(list, { "wedge", V(blade, th * 0.5, w * 0.5), F(s * w * 0.25, blade * 0.5, th * 0.25) * lay(V(0, -s, 0), V(0, 0, 1), V(-s, 0, 0)), steel, M.Metal })
			table.insert(list, { "wedge", V(blade, th * 0.5, w * 0.5), F(s * w * 0.25, blade * 0.5, -th * 0.25) * lay(V(0, s, 0), V(0, 0, -1), V(-s, 0, 0)), steel:Lerp(BLACK, 0.16), M.Metal })
			table.insert(list, { "wedge", V(th * 0.6, tip, w * 0.5), F(s * w * 0.25, blade + tip * 0.5, 0) * lay(V(0, 0, s), V(0, 1, 0), V(-s, 0, 0)), steel, M.Metal })
			table.insert(list, { "ball", V(1, 1, 1) * th * 1.7, F(s * w * 1.55, 0, 0), trim, M.Metal, true })
		end
		table.insert(list, { "rod", V(w * 3.1, th * 1.15, th * 1.15), F(0, 0, 0), trim, M.Metal })
		table.insert(list, { "rod", V(hold, th * 1.2, th * 1.2), F(0, -hold * 0.5, 0) * UPRIGHT, grip, M.Leather })
		table.insert(list, { "ball", V(1, 1, 1) * th * 2, F(0, -hold - th * 0.6, 0), trim, M.Metal })
		return self:thing(cf, list)
	end
	function Stage:axe(cf: CFrame, L: number, o: any?): any
		o = o or {}
		local iron = o.steel or rgb(128, 136, 150)
		local d, reach, half, th = L * 0.045, L * 0.2, L * 0.15, L * 0.034
		local y = L * 0.9
		local list: { any } = {
			{ "rod", V(L, d, d), F(0, L * 0.5, 0) * UPRIGHT, WOOD, M.Wood },
			{ "rod", V(half * 1.1, d * 1.9, d * 1.9), F(0, y, 0) * UPRIGHT, iron:Lerp(BLACK, 0.25), M.Metal },
			-- (its edge)
			{ "rod", V(half * 2, th * 0.7, th * 0.7), F(reach + d * 0.3, y, 0) * UPRIGHT, iron:Lerp(WHITE, 0.35), M.Metal },
			{ "egg", V(reach * 0.8, d * 1.3, d * 1.3), F(-reach * 0.4, y, 0), iron, M.Metal, true },
			{ "rod", V(L * 0.16, d * 1.35, d * 1.35), F(0, L * 0.34, 0) * UPRIGHT, LEATHER, M.Leather, true },
		}
		for s = -1, 1, 2 do
			table.insert(list, { "wedge", V(th, half, reach), F(reach * 0.5 + d * 0.3, y + s * half * 0.5, 0) * lay(V(0, 0, -s), V(0, s, 0), V(1, 0, 0)), iron, M.Metal })
		end
		return self:thing(cf, list)
	end
	function Stage:spear(cf: CFrame, L: number, o: any?): any
		o = o or {}
		local steel = o.steel or STEEL
		local d, tall, half, th = L * 0.022, L * 0.12, L * 0.026, L * 0.014
		local list: { any } = {
			{ "rod", V(L, d, d), F(0, L * 0.5, 0) * UPRIGHT, WOOD, M.Wood },
			{ "rod", V(L * 0.05, d * 1.7, d * 1.7), F(0, L, 0) * UPRIGHT, BRASS, M.Metal },
			{ "rod", V(L * 0.1, d * 1.35, d * 1.35), F(0, L * 0.55, 0) * UPRIGHT, LEATHER, M.Leather, true },
		}
		for s = -1, 1, 2 do
			local x, y = s * half * 0.5, L * 1.02
			table.insert(list, { "wedge", V(th, tall * 0.3, half), F(x, y + tall * 0.15, 0) * lay(V(0, 0, -s), V(0, -1, 0), V(-s, 0, 0)), steel:Lerp(BLACK, 0.12), M.Metal })
			table.insert(list, { "wedge", V(th, tall * 0.7, half), F(x, y + tall * 0.65, 0) * lay(V(0, 0, s), V(0, 1, 0), V(-s, 0, 0)), steel, M.Metal })
		end
		return self:thing(cf, list)
	end
	function Stage:shield(cf: CFrame, r: number, paint: Color3, o: any?): any
		o = o or {}
		local steel = o.steel or STEEL
		local list: { any } = {
			{ "rod", V(r * 0.12, r * 2, r * 2), UPRIGHT, steel, M.Metal },
			{ "rod", V(r * 0.18, r * 1.76, r * 1.76), F(0, r * 0.02, 0) * UPRIGHT, paint, M.Wood },
			{ "rod", V(r * 0.2, r * 1.12, r * 1.12), F(0, r * 0.025, 0) * UPRIGHT, steel:Lerp(BLACK, 0.25), M.Metal, true },
			{ "rod", V(r * 0.22, r * 0.98, r * 0.98), F(0, r * 0.03, 0) * UPRIGHT, paint:Lerp(BLACK, 0.3), M.Wood, true },
			{ "egg", V(r * 0.56, r * 0.44, r * 0.56), F(0, r * 0.12, 0), steel, M.Metal },
		}
		for i = 1, 6 do
			local a = i / 6 * 2 * pi
			table.insert(list, { "ball", V(1, 1, 1) * r * 0.13, F(cos(a) * r * 0.94, r * 0.07, sin(a) * r * 0.94), steel:Lerp(WHITE, 0.2), M.Metal, true })
		end
		return self:thing(cf, list)
	end
	function Stage:helm(cf: CFrame, s: number, o: any?): any
		o = o or {}
		local steel = o.steel or STEEL
		return self:thing(cf, {
			{ "egg", V(1.04, 1.12, 1.2) * s, F(0, s * 0.1, 0), steel, M.Metal },
			{ "rod", V(s * 0.09, s * 1.4, s * 1.4), F(0, -s * 0.24, 0) * UPRIGHT, steel:Lerp(BLACK, 0.2), M.Metal },
			-- (the ridge over it, the plate down the nose, the dark it looked out of)
			{ "egg", V(0.13, 0.5, 1.22) * s, F(0, s * 0.46, 0), o.crest or BRASS, M.Metal, true },
			{ "wedge", V(s * 0.16, s * 0.6, s * 0.1), F(0, -s * 0.16, -s * 0.62), steel:Lerp(BLACK, 0.12), M.Metal, true },
			{ "egg", V(0.7, 0.2, 0.24) * s, F(0, -s * 0.04, -s * 0.5), rgb(14, 14, 18), M.Slate },
		})
	end
	-- (a coat thrown down: its back, a fold of it, and the sleeves)
	function Stage:coat(cf: CFrame, s: number, color: Color3): any
		return self:thing(cf, {
			{ "egg", V(2.2, 0.36, 1.6) * s, IDENT, color, M.Fabric },
			{ "egg", V(1.3, 0.5, 0.8) * s, F(s * 0.25, s * 0.1, s * 0.1) * A(0, 0.5, 0), color:Lerp(BLACK, 0.18), M.Fabric },
			{ "egg", V(1.4, 0.3, 0.46) * s, F(-s * 1.05, 0, s * 0.45) * A(0, 0.6, 0), color:Lerp(BLACK, 0.08), M.Fabric },
			{ "egg", V(1.3, 0.3, 0.44) * s, F(s * 1.0, 0, -s * 0.55) * A(0, -0.7, 0), color:Lerp(WHITE, 0.06), M.Fabric, true },
			{ "rod", V(s * 0.7, s * 0.12, s * 0.12), F(s * 0.1, s * 0.3, s * 0.35) * A(0, 0.4, 0), LEATHER, M.Leather, true },
		})
	end

	-- ── stone ────────────────────────────────────────────────────────────────────────
	-- (two wedges that close to one stone: broken loose, each flies its own way)
	function Stage:rock(cf: CFrame, size: Vector3, color: Color3, mat: any?): any
		mat = mat or M.Slate
		if self.low then
			local T = self:thing(cf, { { "slab", size, IDENT, color, mat } }, "Stone")
			T.halves = { T }
			return T
		end
		local front = self:thing(cf, {
			{ "wedge", size, IDENT, color, mat },
			-- (its face stands out a little, cut back all round)
			{ "slab", V(size.X * 0.86, size.Y * 0.74, size.Z * 0.12), F(0, 0, size.Z * 0.53), color:Lerp(WHITE, 0.07), mat },
		}, "Stone")
		local rear = self:thing(cf, { { "wedge", size, A(pi, 0, 0), color:Lerp(BLACK, 0.14), mat } }, "Stone")
		local T: any = { cf = cf, parts = {}, halves = { front, rear } }
		for _, h in T.halves do
			for _, e in h.parts do
				table.insert(T.parts, e)
			end
		end
		return T
	end
	function Stage:disc(cf: CFrame, r: number, color: Color3, mat: any?): any
		mat = mat or M.Slate
		return self:thing(cf, {
			{ "rod", V(0.26, r * 2.16, r * 2.16), F(0, 0.03, 0) * UPRIGHT, color:Lerp(BLACK, 0.3), mat },
			{ "rod", V(0.3, r * 1.96, r * 1.96), F(0, 0.05, 0) * UPRIGHT, color:Lerp(WHITE, 0.08), mat },
			{ "rod", V(0.32, r * 1.6, r * 1.6), F(0, 0.055, 0) * UPRIGHT, color:Lerp(BLACK, 0.16), mat, true },
		})
	end

	-- ── a throne ───────────────────────────────────────────────────────────────────────
	-- w: how wide the seat is; top: how high; H: how tall whoever sits in it. -> { its steps, the seat, the
	-- back, an arm, an arm, a post, a post }: what is left of it when he stands is thrown piece by piece
	function Stage:throne(cf: CFrame, w: number, top: number, o: any?): { any }
		o = o or {}
		local H = self.H
		local dark, trim, silk = o.dark or rgb(44, 40, 54), o.trim or rgb(148, 116, 62), o.silk or rgb(112, 30, 42)
		local pale = trim:Lerp(WHITE, 0.18)
		local out = {}
		local function rod(len: number, d: number, at: Vector3, color: Color3, mat: any, turn: CFrame?, fine: boolean?): any
			return { "rod", V(len, d, d), F(at) * (turn or CFrame.identity), color, mat, fine }
		end
		-- round steps, a line of gold between them
		out[1] = self:thing(cf, {
			rod(H * 0.035, w * 2.55, V(0, H * 0.0175, H * 0.17), dark:Lerp(BLACK, 0.2), M.Marble, UPRIGHT),
			rod(H * 0.012, w * 2.36, V(0, H * 0.036, H * 0.17), trim, M.Metal, UPRIGHT, true),
			rod(H * 0.04, w * 2.2, V(0, H * 0.055, H * 0.17), dark, M.Marble, UPRIGHT),
		}, "Throne")
		-- the seat: a chest of stone, a rounded lip and foot, a cushion worn hollow
		out[2] = self:thing(cf, {
			{ "slab", V(w * 0.94, top * 0.9, H * 0.31), F(0, top * 0.45, H * 0.17), dark, M.Marble },
			rod(w * 1.04, H * 0.05, V(0, top - H * 0.028, H * 0.012), trim, M.Metal),
			rod(w * 1.04, H * 0.045, V(0, H * 0.095, H * 0.012), dark:Lerp(WHITE, 0.08), M.Marble),
			{ "egg", V(w * 0.9, H * 0.075, H * 0.31), F(0, top, H * 0.17), silk, M.Fabric },
			{ "egg", V(H * 0.11, H * 0.11, H * 0.04), F(0, top * 0.6, H * 0.008), pale, M.Metal, true },
			{ "egg", V(H * 0.05, H * 0.05, H * 0.05), F(0, top * 0.6, -H * 0.008), o.gem or self.hue, M.Glass, true },
		}, "Throne")
		-- the back: a tall panel with a pointed head, silk let into it
		local z, foot, head = H * 0.38, top * 0.6, H * 1.08
		local gable = H * 0.27
		local back: { any } = {
			{ "slab", V(w * 0.98, head - foot, H * 0.055), F(0, (head + foot) * 0.5, z), dark, M.Marble },
			{ "slab", V(w * 0.7, head - top - H * 0.12, H * 0.02), F(0, (head + top) * 0.5, z - H * 0.034), silk, M.Fabric },
			{ "ball", V(1, 1, 1) * H * 0.085, F(0, head + H * 0.03, z - H * 0.03), o.gem or self.hue, M.Glass },
			rod(w * 0.98, H * 0.035, V(0, head - H * 0.03, z - H * 0.03), trim, M.Metal),
			rod(w * 0.72, H * 0.024, V(0, top + H * 0.05, z - H * 0.036), trim, M.Metal, nil, true),
			{ "egg", V(H * 0.07, H * 0.2, H * 0.07), F(0, head + gable + H * 0.06, z), pale, M.Metal },
		}
		for s = -1, 1, 2 do
			table.insert(back, { "wedge", V(H * 0.055, gable, w * 0.49), F(s * w * 0.245, head + gable * 0.5, z) * lay(V(0, 0, s), V(0, 1, 0), V(-s, 0, 0)), dark, M.Marble })
			-- (gold down the slope of it and down the silk's edge)
			local run, tilt = math.sqrt((w * 0.49) ^ 2 + gable * gable), math.atan2(gable, w * 0.49)
			table.insert(back, rod(run, H * 0.032, V(s * w * 0.245, head + gable * 0.5, z - H * 0.02), trim, M.Metal, A(0, 0, -s * tilt)))
			table.insert(back, rod(head - top - H * 0.12, H * 0.022, V(s * w * 0.35, (head + top) * 0.5, z - H * 0.036), trim, M.Metal, UPRIGHT, true))
		end
		out[3] = self:thing(cf, back, "Throne")
		for s = -1, 1, 2 do
			local x = s * w * 0.56
			-- an arm: a rail, a scroll where the hand lies, a leg with a clawed foot
			out[if s < 0 then 4 else 5] = self:thing(cf, {
				rod(H * 0.36, H * 0.07, V(x, top + H * 0.125, H * 0.18), trim, M.Metal, ALONG),
				rod(H * 0.085, H * 0.115, V(x, top + H * 0.115, H * 0.0), pale, M.Metal),
				rod(top + H * 0.02, H * 0.06, V(x, top * 0.5 + H * 0.05, H * 0.025), dark:Lerp(WHITE, 0.06), M.Marble, UPRIGHT),
				{ "ball", V(1, 1, 1) * H * 0.095, F(x, H * 0.11, H * 0.015), trim, M.Metal },
				{ "egg", V(H * 0.03, top * 0.62, H * 0.27), F(x, top * 0.72, H * 0.2), dark:Lerp(BLACK, 0.15), M.Marble, true },
			}, "Throne")
			-- a post: rings round it, a flame of gold on top
			local px = s * w * 0.6
			out[if s < 0 then 6 else 7] = self:thing(cf, {
				rod(H * 1.24, H * 0.07, V(px, H * 0.66, H * 0.39), dark:Lerp(WHITE, 0.05), M.Marble, UPRIGHT),
				rod(H * 0.05, H * 0.115, V(px, H * 0.1, H * 0.39), trim, M.Metal, UPRIGHT),
				rod(H * 0.03, H * 0.1, V(px, H * 0.56, H * 0.39), trim, M.Metal, UPRIGHT, true),
				rod(H * 0.045, H * 0.12, V(px, H * 1.27, H * 0.39), trim, M.Metal, UPRIGHT),
				{ "ball", V(1, 1, 1) * H * 0.1, F(px, H * 1.33, H * 0.39), pale, M.Metal },
				{ "egg", V(H * 0.07, H * 0.24, H * 0.07), F(px, H * 1.46, H * 0.39), pale, M.Metal },
			}, "Throne")
		end
		return out
	end

	-- ── a book ────────────────────────────────────────────────────────────────────────
	-- (one leaf: two strips with a bend between them, as a sheet has that somebody has turned)
	function Stage:page(size: Vector3, color: Color3): any
		if self.low then
			return self:thing(CFrame.identity, { { "slab", size, IDENT, color, M.SmoothPlastic } }, "Leaf")
		end
		local half, bend = V(size.X * 0.51, size.Y, size.Z), self.rng:NextNumber(12, 26)
		return self:thing(CFrame.identity, {
			{ "slab", half, A(0, 0, rad(bend)) * F(size.X * 0.25, 0, 0), color, M.SmoothPlastic },
			{ "slab", half, A(0, 0, rad(-bend)) * F(-size.X * 0.25, 0, 0), color:Lerp(BLACK, 0.08), M.SmoothPlastic },
		}, "Leaf")
	end
	local THE_LIST = {
		{ "Ryu Han-gyeol", "Mira Lomax", "Daniel Obasi", "Nam Ga-ram", "Ines Tavares", "Tomas Vik", "Oh Se-bin", "Priya Raman", "Elin Sorby", "Moon Tae-yul" },
		{ "Rafael Duarte", "Gwen Marlow", "Pyo Min-seo", "Anders Ruud" },
	}
	-- words on a sheet: `up` is where the head of the page is
	local function words(self: any, cf: CFrame, w: number, d: number, dots: Vector2): any
		-- (its front looks up out of the page: words on a front stand upright, whatever device draws them)
		local plate = self:block(V(w, d, 0.05), cf * lay(V(-1, 0, 0), V(0, 0, -1), V(0, -1, 0)), WHITE, M.SmoothPlastic, nil, 1)
		if not plate then
			return nil
		end
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.CanvasSize = "Page", Enum.NormalId.Front, dots
		g.LightInfluence = 1
		g.Parent = plate
		return g
	end
	local function line(g: any, y: number, tall: number, text: string, color: Color3): any
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromScale(0.08, y), UDim2.fromScale(0.84, tall)
		t.Font = Enum.Font.Fondamento
		t.TextScaled = true
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextColor3 = color -- art: ink on a page of a book in the world
		t.Text = text
		t.Parent = g
		return t
	end
	function Stage:book(cf: CFrame, w: number, d: number, o: any?): any
		o = o or {}
		local paper, cover, ink = o.paper or rgb(226, 214, 186), o.cover or rgb(66, 34, 42), rgb(70, 50, 40)
		local t = w * 0.085 -- (how thick each half lies)
		local list: { any } = {
			{ "rod", V(d * 1.08, t * 1.1, t * 1.1), F(0, -t * 0.75, 0) * ALONG, cover:Lerp(BLACK, 0.2), M.Leather },
		}
		for s = -1, 1, 2 do
			table.insert(list, { "slab", V(w * 0.52, t * 0.34, d * 1.1), F(s * w * 0.255, -t * 0.72, 0), cover, M.Leather })
			-- the leaves: a stack of them, higher at the back of the book than at its edge
			table.insert(list, { "slab", V(w * 0.475, t * 0.55, d), F(s * w * 0.24, -t * 0.28, 0), paper:Lerp(rgb(150, 128, 96), 0.35), M.SmoothPlastic })
			table.insert(list, { "wedge", V(d, t * 0.55, w * 0.475), F(s * w * 0.24, t * 0.27, 0) * lay(V(0, 0, s), V(0, 1, 0), V(-s, 0, 0)), paper, M.SmoothPlastic })
			for i = -1, 0 do
				table.insert(list, { "slab", V(w * 0.48, t * 0.05, d * 1.006), F(s * w * 0.24, t * (i * 0.2 - 0.12), 0), rgb(150, 130, 100), M.SmoothPlastic, true })
			end
			-- brass on the corners of the boards
			for q = -1, 1, 2 do
				table.insert(list, { "egg", V(w * 0.085, t * 0.62, w * 0.085), F(s * w * 0.485, -t * 0.7, q * d * 0.51), BRASS, M.Metal, true })
			end
		end
		-- a ribbon out of it
		table.insert(list, { "rod", V(d * 0.34, t * 0.16, t * 0.16), F(w * 0.02, t * 0.3, d * 0.58) * ALONG * A(0, 0, -0.5), rgb(150, 40, 48), M.Fabric, true })
		local B: any = { base = self:thing(cf, list, "Book") }
		-- the words: everybody who came before, struck out; the line under them is empty
		local slope = math.atan2(t * 0.55, w * 0.475)
		local rows = 11
		for s = -1, 1, 2 do
			local face = cf * F(s * w * 0.24, t * 0.27 + 0.04, 0) * A(0, 0, -s * slope)
			local g = words(self, face, w * 0.42, d * 0.9, Vector2.new(420, math.floor(420 * (d * 0.9) / (w * 0.42))))
			if g then
				local names = THE_LIST[if s < 0 then 1 else 2]
				for i, name in names do
					local row = line(g, 0.03 + (i - 1) / rows, 0.082, name, ink)
					row.RichText = true
					row.Text = "<s>" .. name .. "</s>"
				end
				if s > 0 then
					local you = "Hunter"
					pcall(function()
						you = (Players.LocalPlayer :: any).DisplayName
					end)
					local mine = line(g, 0.03 + #names / rows, 0.11, you, o.glow or self.hue)
					mine.MaxVisibleGraphemes = 0
					B.mine, B.letters = mine, math.max(1, utf8.len(you) or #you)
					g.LightInfluence = 0.2
				end
			end
		end
		-- nobody's hand writes the last one: k from 0 to 1
		function B.write(k: number)
			if B.mine then
				B.mine.MaxVisibleGraphemes = math.floor(math.clamp(k, 0, 1) * B.letters + 0.5)
			end
		end
		-- the leaf that turns, in strips, so it bends as it goes over: k from 0 (lying left) to 1 (right)
		local strips = if self.low then 2 else 4
		local long = w * 0.47 / strips
		B.strips = {}
		for i = 1, strips do
			B.strips[i] = self:block(V(long * 1.04, 0.04, d * 0.985), cf, paper:Lerp(WHITE, 0.25 - i * 0.03), M.SmoothPlastic)
			if B.strips[i] then
				B.strips[i].Name = "Leaf"
			end
		end
		function B.leaf(k: number?)
			local at = cf * F(0, t * 0.58, 0) * A(0, 0, rad(3 - 186 * (k or 0)))
			-- (its edge hangs behind the hand that turns it)
			local bend = rad(26) * sin(math.clamp(k or 0, 0, 1) * pi) * (4 / strips)
			for _, q in B.strips do
				if q then
					q.Transparency = if k then 0 else 1
					q.CFrame = at * F(-long * 0.5, 0, 0)
					at = at * F(-long, 0, 0) * A(0, 0, bend)
				end
			end
		end
		return B
	end

	-- ── snow ─────────────────────────────────────────────────────────────────────────
	-- (clods of it, thrown: they fall and lie there)
	function Stage:clods(at: Vector3, n: number, size: number, color: Color3, way: Vector3, spread: number)
		local r = self.rng
		for _ = 1, math.max(2, math.floor(n * self.few + 0.5)) do
			local s = size * r:NextNumber(0.5, 1.2)
			local off = V(r:NextNumber(-1, 1), r:NextNumber(-0.4, 0.8), r:NextNumber(-1, 1)) * spread
			local p = self:round(V(s * 1.3, s * 0.8, s), F(at + off) * A(r:NextNumber(0, 6), r:NextNumber(0, 6), 0), color, M.Snow)
			if p then
				p.Name = "Snow"
				self:throw(p, way * r:NextNumber(0.5, 1.1) + off * r:NextNumber(1.5, 4), 4, 3.5)
			end
		end
	end
end
