--[[
	THE EDGE OF THE WORLD (BitLeveling, server). The city stands in a bowl of chunky, blocky
	mountains: there is no visible edge and no invisible wall in open ground.

	Round the city, from the pavement of its last road outward:
	  the verge     grass, boulders and pines you can walk among
	  the cliffs    rock faces 46 studs and taller, straight up from the grass: nothing to climb
	  the hills     wooded blocks behind them, a grass top on each
	  the peaks     stacked blocks turned on each other, the tallest with snow
	  the valley    behind the ridge, for whoever flies over it: a floor of meadow, a lake a side with
	                something old standing in it, woods
	  the far range plain pale shapes, no shadows: the haze does the rest
	  the rim       the last wall, huge and pale, where the ground ends
	Two ways out are closed by something you can see: the river comes in over a waterfall in the west
	and goes out through a water gate in the east (the pass: open sky and far blue peaks beyond it);
	the expressway runs into tunnels.

	The hills, the peaks and the far range are one Persistent model (every client always has them, so
	the skyline never pops); the verge and the cliffs stream with the streets. Everything's anchored.
	The same city every time it is built. Everything from the cliffs to the far range is solid: a
	flyer meets the rock, can land on any top and come down in the valley behind. Only past the far
	range does the wind turn them round (client/SkyEdge).

		Mountains.city(root, Map)                 the city's ring
		Mountains.ring(root, origin, half, o)     a small place's (the rail cities): cliffs and hills in
		                                          its own rock, o = { style, north = how far off, open = side? }
		Mountains.sea(root, islands)              open water and far rocks round the islands
		Mountains.reef(root, origin, half, skip)  the rocks that ring an island's shallows
]]

local Mountains = {}

local V, C, A, M = Vector3.new, Color3.fromRGB, CFrame.Angles, Enum.Material

-- (how far past the city's last pavement: the ridge's middle, the valley's, the far range's, the rim's)
Mountains.RIDGE, Mountains.VALLEY, Mountains.FAR, Mountains.RIM = 400, 655, 955, 1185 -- (the far places begin 2,600 studs from the middle)
Mountains.FLOOR = -4 -- the valley's ground
Mountains.CLIFF_MIN = 46 -- the lowest a cliff's face may be (twice what the longest leap reaches)

local ROCK = { C(118, 114, 114), C(138, 130, 122), C(102, 104, 112), C(150, 140, 128) }
local HILL = { C(108, 112, 116), C(118, 120, 122), C(100, 106, 112) }
local PEAK = { C(118, 128, 142), C(128, 138, 152), C(108, 120, 136) }
local FAR = { C(146, 164, 190), C(156, 174, 200), C(138, 156, 184) }
local GRASS = { C(88, 132, 74), C(78, 122, 70), C(98, 140, 80) }
local PINE = { C(44, 92, 66), C(54, 104, 70), C(38, 82, 62) }
local SNOW = C(236, 242, 250)

-- each small place's own rock, top and trees
local STYLES: { [string]: any } = {
	port = { rock = { C(116, 120, 118), C(104, 110, 112) }, top = { C(86, 134, 92) }, tree = { C(48, 100, 76) } },
	rail = { rock = { C(110, 106, 110), C(122, 116, 116) }, top = { C(92, 138, 84) }, tree = { C(224, 158, 176), C(238, 184, 196), C(66, 112, 78) } },
	garden = { rock = { C(100, 112, 104), C(112, 122, 110) }, top = { C(74, 136, 88) }, tree = { C(42, 104, 74), C(58, 122, 84) } },
	brick = { rock = { C(134, 112, 98), C(120, 102, 94) }, top = { C(150, 130, 74), C(168, 112, 62) }, tree = { C(204, 122, 56), C(186, 88, 54), C(222, 164, 74) } },
	ice = { rock = { C(92, 104, 122), C(82, 94, 112) }, top = { C(196, 212, 234) }, tree = { C(70, 108, 104), C(196, 212, 224) }, snow = true, bare = true },
	future = { rock = { C(102, 116, 118), C(90, 108, 110) }, top = { C(70, 144, 96) }, tree = { C(44, 122, 82), C(70, 146, 92) } },
	dune = { rock = { C(206, 164, 112), C(190, 146, 98), C(216, 178, 126) }, top = { C(226, 192, 142) }, tree = { C(104, 134, 72) }, bare = true },
}

local function roll(seed: number): (number, number) -> number
	local s = seed % 2147483646 + 1
	return function(a: number, b: number): number
		s = (s * 48271) % 2147483647
		return a + (b - a) * s / 2147483647
	end
end

local function builder(parent: Instance)
	local count = 0
	local self = { into = parent }
	function self.put(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, solid: boolean?, o: any?): BasePart
		local p = Instance.new(if o and o.wedge then "WedgePart" else "Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = solid == true
		p.CastShadow = o ~= nil and o.shadow == true
		if o and o.transparency then
			p.Transparency = o.transparency
		end
		if o and o.role then
			p:SetAttribute("WorldRole", o.role) -- (Hunter/WorldKit's mesh for it, near the camera)
		end
		if o and o.ball then
			(p :: any).Shape = Enum.PartType.Ball
		end
		p.Parent = self.into
		count += 1
		return p
	end
	function self.count(): number
		return count
	end
	return self
end

local function pick(list: { any }, k: number): any
	return list[math.floor(k) % #list + 1]
end

-- a blocky pine: a trunk and two or three stacked, turned boxes
local function pine(b: any, at: Vector3, h: number, tint: Color3, turn: number, far: boolean?)
	if not far then
		b.put("Trunk", V(h * 0.08, h * 0.34, h * 0.08), CFrame.new(at + V(0, h * 0.15, 0)), C(92, 68, 50), M.Wood)
	end
	-- (a far one has no trunk: its lower tier stands on the ground, the upper one in the lower's top)
	local tiers = if far then 2 else 3
	for k = 1, tiers do
		local w = h * (0.52 - k * 0.12)
		local y = if far then h * (k * 0.42 - 0.2) else h * (0.22 + k * 0.23)
		b.put("Pine", V(w, h * (if far then 0.52 else 0.32), w), CFrame.new(at + V(0, y, 0)) * A(0, turn + k * 0.7, 0), tint:Lerp(C(150, 190, 120), (k - 1) * 0.09), M.LeafyGrass, false, { shadow = k == 1 and not far, role = "pine_tier" })
	end
end
Mountains.pine = pine

-- the point `t` along side `s` of a square `d` out from the middle, which way is out, and the turn that
-- points a part's -Z out (so its +Z face looks at the city)
local function side(s: number, t: number, d: number): (Vector3, Vector3, number)
	if s == 1 then
		return V(t, 0, -d), V(0, 0, -1), 0
	elseif s == 2 then
		return V(t, 0, d), V(0, 0, 1), math.pi
	elseif s == 3 then
		return V(-d, 0, t), V(-1, 0, 0), math.pi / 2
	end
	return V(d, 0, t), V(1, 0, 0), -math.pi / 2
end

-- one mountain, up in steps to a small summit: a foot wide enough to run into its neighbours', every
-- terrace narrower than the one below, snow only on the very top. `along`: which way its row runs; a
-- ridge block there, `reach` studs off, ties it to the next one, so no sky shows between their feet
local STEPS = {
	five = { wide = { 1, 0.77, 0.56, 0.37, 0.19 }, top = { 0.25, 0.47, 0.67, 0.85, 1 } },
	four = { wide = { 1, 0.72, 0.46, 0.22 }, top = { 0.31, 0.58, 0.81, 1 } },
}
local function peak(b: any, at: Vector3, w: number, h: number, rock: { Color3 }, r: any, snow: boolean?, far: boolean?, along: Vector3?, reach: number?)
	local k = math.floor(r(0, 99))
	local mat = if far then M.SmoothPlastic else M.Rock
	local S = if far then STEPS.four else STEPS.five
	local n = #S.wide
	local deepness, turn = r(0.86, 1.05), r(-0.12, 0.12)
	local x, z, y = 0, 0, -30
	for c = 1, n do
		local wide = w * S.wide[c] * r(0.95, 1.05)
		local top = h * S.top[c] * (if c == n then 1 else r(0.96, 1.04))
		local tone = pick(rock, k + c)
		-- (every step a little darker or lighter than the one it stands on, so the slope reads from afar)
		local col = if snow and c == n then SNOW else tone:Lerp(C(66, 72, 88), if c % 2 == 0 then 0.2 else 0.04)
		b.put(if snow and c == n then "Snow" else "Mountain", V(wide, top - y, wide * deepness), CFrame.new(at + V(x, (top + y) / 2, z)) * A(0, turn, 0), col, mat, true)
		if snow and c == n - 1 then
			-- (the last ledge below it holds snow too, narrower than its rock)
			b.put("Snow", V(wide * 0.94, h * 0.03, wide * deepness * 0.94), CFrame.new(at + V(x, top + h * 0.008, z)) * A(0, turn, 0), SNOW, mat, true)
		end
		y = top - h * 0.06
		x += r(-0.05, 0.05) * w
		z += r(-0.04, 0.04) * w
		turn += r(-0.16, 0.16)
	end
	if along and reach then
		local mid = at + along * (reach / 2)
		local high = h * r(0.4, 0.52)
		local long, deep = reach * 0.9, w * r(0.44, 0.56)
		b.put("Mountain", if math.abs(along.X) > 0.5 then V(long, high + 30, deep) else V(deep, high + 30, long), CFrame.new(mid + V(0, high / 2 - 15, 0)) * A(0, r(-0.1, 0.1), 0), pick(rock, k + 2):Lerp(C(66, 72, 88), 0.12), mat, true)
	end
end

-- (some stretches of the range stand well over the rest: a skyline with great peaks and low saddles)
local function massif(at: Vector3): number
	return 1 + 0.34 * math.max(0, math.sin(at.X * 0.0037 + at.Z * 0.0029 + 0.8)) ^ 2
end

-- ── the city's ring ───────────────────────────────────────────────────────────
function Mountains.city(root: Instance, Map: any): Model
	local r = roll(90417)
	local WALL, R, XW = Map.WALL, Map.RIVER, Map.EXPRESSWAY
	local near = Instance.new("Model")
	near.Name = "Foothills"
	near.Parent = root
	local far = Instance.new("Model")
	far.Name = "Mountains"
	far.Parent = root
	pcall(function()
		far.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	local n, f = builder(near), builder(far)
	local roadZ, roadX = Map.line(XW.row), Map.line(XW.spur)
	local zMid = (R.z0 + R.z1) / 2
	local function riverHere(s: number, t: number, w: number): boolean
		return s >= 3 and t + w / 2 > R.z0 - 4 and t - w / 2 < R.z1 + 4
	end
	-- (what stands across each side already: north, south, west, east)
	local closed = {
		{ { roadX - 54, roadX + 54 } }, {},
		{ { roadZ - 54, roadZ + 54 }, { R.z0 - 2, R.z1 + 2 } }, { { roadZ - 54, roadZ + 54 }, { R.z0 - 2, R.z1 + 2 } },
	}
	local function tunnelHere(s: number, t: number, w: number): boolean
		if s >= 3 then
			return math.abs(t - roadZ) < w / 2 + 34
		end
		return s == 1 and math.abs(t - roadX) < w / 2 + 34
	end

	-- the ground: grass from the pavement to under the hills, in pieces no longer than 2,048
	local band = 330
	for s = 1, 4 do
		local long = WALL + band
		local spans = { { -long, 0 }, { 0, long } }
		if s >= 3 then
			spans = { { -WALL, R.z0 }, { R.z1, WALL } }
		end
		for k, sp in spans do
			local at = side(s, (sp[1] + sp[2]) / 2, WALL + band / 2)
			local len = sp[2] - sp[1]
			f.put("Meadow", if s <= 2 then V(len, 2, band) else V(band, 2, len), CFrame.new(at + V(0, -1, 0)), GRASS[(s + k) % 2 + 1], M.Grass, true)
		end
	end

	-- the cliffs, shoulder to shoulder (each a little into the next), with grass on their heads
	for s = 1, 4 do
		local t = -(WALL + 110)
		local i = 0
		while t < WALL + 110 do
			i += 1
			local w = r(58, 92)
			local mid = t + w / 2
			t += w
			local deep = r(70, 96)
			-- (up to the river's own rock and the tunnels', never across them: cut short there)
			local lo, hi = t - w, t
			for _, gap in closed[s] do
				if lo < gap[2] and hi > gap[1] then
					if mid < (gap[1] + gap[2]) / 2 then
						hi = gap[1]
					else
						lo = gap[2]
					end
				end
			end
			if hi - lo < 6 then
				continue
			end
			mid, w = (lo + hi) / 2, hi - lo
			local out = WALL + 58 + r(-13, 15) + deep / 2
			local falls = i % 13 == 6 and w > 50
			local h = Mountains.CLIFF_MIN + r(0, 34) + (if i % 5 == 0 then 18 else 0)
			local at, dir, yaw = side(s, mid, out)
			local cf = CFrame.new(at) * A(0, yaw + r(-0.06, 0.06), 0)
			n.put("Cliff", V(w + 16, h + 20, deep), cf * CFrame.new(0, h / 2 - 10, 0), pick(ROCK, i + s), M.Rock, true, { shadow = true, role = "cliff_face" })
			n.put("CliffTop", V(w + 18, 3.4, deep + 3), cf * CFrame.new(0, h + 1.2, 0), pick(GRASS, i), M.Grass, true)
			-- a second storey of rock set back from the first, so the face goes up in steps, not one slab
			if i % 3 ~= 1 and not falls then
				local up = r(20, 46)
				n.put("CliffStep", V(w * r(0.56, 0.86), up + 6, deep * 0.52), cf * CFrame.new(r(-0.14, 0.14) * w, h + up / 2, -deep * 0.2) * A(0, r(-0.12, 0.12), 0), pick(ROCK, i + 2):Lerp(C(84, 84, 92), 0.3), M.Rock, true, { role = "cliff_face" })
			end
			-- a stream over some of them, in a cleft of its own, and the pool it has worn
			if falls then
				n.put("CliffFall", V(13, h + 2, 11), cf * CFrame.new(0, h / 2 + 0.6, deep / 2 + 2), C(134, 168, 182), M.SmoothPlastic, false, { role = "waterfall" })
				n.put("CliffPool", V(30, 0.7, 20), cf * CFrame.new(0, 0.32, deep / 2 + 14), C(84, 160, 188), M.Glass, false, { role = "fall_pool" })
			end
			if i % 3 == 0 and not falls then
				local bh = h * r(0.74, 0.9)
				n.put("Buttress", V(w * 0.42, bh + 12, 22), cf * CFrame.new(r(-0.2, 0.2) * w, bh / 2 - 6, deep / 2 + 6) * A(0, r(-0.2, 0.2), 0), pick(ROCK, i + 1), M.Rock, true, { shadow = true, role = "cliff_face" })
			end
			-- rock that has come down at its foot, grassed over: something to hop up on, never a way up
			if i % 2 == 1 and not falls then
				local ow, oh, od = w * r(0.3, 0.52), r(8, 19), r(12, 20)
				local at2 = cf * CFrame.new(r(-0.26, 0.26) * w, 0, deep / 2 + od * 0.3) * A(0, r(-0.3, 0.3), 0)
				n.put("Outcrop", V(ow, oh + 6, od), at2 * CFrame.new(0, oh / 2 - 3, 0), pick(ROCK, i + 3), M.Rock, true, { shadow = true, role = "cliff_face" })
				n.put("OutcropTop", V(ow + 1, 1.6, od + 1), at2 * CFrame.new(0, oh + 0.4, 0), pick(GRASS, i + 1), M.Grass, true)
				if i % 4 == 1 then
					pine(n, (at2 * CFrame.new(0, oh + 1, 0)).Position, r(15, 24), pick(PINE, i), r(0, 3), true)
				end
			end
			-- pines along the head of the cliff
			for k = 1, if i % 4 == 0 then 2 elseif i % 4 == 1 then 0 else 1 do
				pine(n, (cf * CFrame.new(r(-0.38, 0.38) * w, h + 2, r(0.16, 0.38) * deep)).Position, r(20, 34), pick(PINE, i + k), r(0, 3), true)
			end
			local _ = dir
		end
	end

	-- the verge: boulders, bushes and pines at the cliffs' foot
	for s = 1, 4 do
		for k = 1, 30 do
			local t = -WALL + 40 + (k - 0.5) * (2 * WALL - 80) / 30 + r(-24, 24)
			if riverHere(s, t, 60) then
				continue
			end
			local at = side(s, t, WALL + r(14, 40))
			local kind = k % 3
			if kind == 0 then
				local w = r(5, 10)
				n.put("Boulder", V(w, w * 0.62, w * 0.8), CFrame.new(at + V(0, w * 0.18, 0)) * A(r(-0.2, 0.2), r(0, 3), r(-0.2, 0.2)), pick(ROCK, k), M.Rock, true, { shadow = true })
				n.put("Bush", V(4.6, 3, 4), CFrame.new(at + V(w * 0.7, 1.2, 1)) * A(0, r(0, 3), 0), pick(GRASS, k), M.LeafyGrass)
			else
				pine(n, at, r(17, 27), pick(PINE, k), r(0, 3))
			end
		end
	end

	-- the hills behind, then the peaks, then the far range
	for s = 1, 4 do
		local t = -(WALL + 190)
		local i = 0
		while t < WALL + 190 do
			i += 1
			local w = r(118, 168)
			local mid = t + w / 2
			t += w * 0.94
			if riverHere(s, mid, w * 0.8) or tunnelHere(s, mid, 4) then
				continue
			end
			local h = r(104, 176)
			local at, _, yaw = side(s, mid, WALL + 214 + r(-14, 22))
			local cf = CFrame.new(at) * A(0, yaw + r(-0.16, 0.16), 0)
			f.put("Hill", V(w * 1.12, h + 20, 124), cf * CFrame.new(0, h / 2 - 10, 0), pick(HILL, i + s), M.Rock, true)
			f.put("HillTop", V(w * 1.12 + 2, 5, 125), cf * CFrame.new(0, h + 2, 0), pick(GRASS, i):Lerp(C(120, 140, 130), 0.2), M.Grass, true)
			f.put("HillStep", V(w * 0.66, h * 0.74 + 10, 34), cf * CFrame.new(r(-0.2, 0.2) * w, h * 0.37 - 5, 74), pick(HILL, i + 1), M.Rock, true)
			for k = 1, i % 2 do
				pine(f, (cf * CFrame.new((k - 1.5) * w * 0.44 + r(-10, 10), h + 4, r(-8, 46))).Position, r(30, 46), pick(PINE, i + k):Lerp(C(96, 128, 128), 0.16), r(0, 3), true)
			end
		end
		t = -(WALL + 330)
		i = 0
		while t < WALL + 330 do
			i += 1
			local w = r(214, 286)
			local mid = t + w / 2
			t += w * 0.74
			if s == 4 and riverHere(s, mid, w * 0.3) then
				continue
			end
			local at = side(s, mid, WALL + 400 + r(-30, 44))
			local h = if i % 3 == 1 then r(310, 400) else r(196, 280)
			h *= massif(at)
			peak(f, at, w, h, PEAK, r, h > 300, false, if s <= 2 then V(1, 0, 0) else V(0, 0, 1), w * 0.74)
		end
		t = -(WALL + 840)
		i = 0
		while t < WALL + 840 do
			i += 1
			local w = r(340, 470)
			local mid = t + w / 2
			t += w * 0.68
			local h = r(330, 500) * (if s == 4 and math.abs(mid - zMid) < 260 then 0.6 else 1)
			local at = side(s, mid, WALL + Mountains.FAR + r(-40, 60))
			if s == 4 and riverHere(s, mid, w * 0.5) then
				continue
			end
			h *= massif(at)
			peak(f, at, w, h, FAR, r, h > 400, true)
		end
	end

	-- (the four corners: a great peak and a far one each, where two sides' rows part)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			peak(f, V(sx * (WALL + 330), 0, sz * (WALL + 330)), 330, r(330, 400), PEAK, r, true)
			peak(f, V(sx * (WALL + Mountains.FAR - 40), 0, sz * (WALL + Mountains.FAR - 40)), 560, r(440, 540), FAR, r, sx ~= sz, true)
		end
	end

	-- THE VALLEY behind the ridge, and the rim round everything
	do
		local y = Mountains.FLOOR
		local inner, outer = WALL + 330, WALL + Mountains.RIM + 65
		local mid, deep = (inner + outer) / 2, outer - inner
		local passLo, passHi = zMid - 320, zMid + 320
		for sgn = -1, 1, 2 do
			for k = 0, 3 do
				local w = 2 * outer / 4
				f.put("ValleyFloor", V(w, 14, deep), CFrame.new(-outer + (k + 0.5) * w, y - 7, sgn * mid), GRASS[k % 3 + 1]:Lerp(C(104, 130, 110), 0.25), M.Grass, true)
			end
			-- (the east leaves the pass's lake its bed)
			local spans = if sgn < 0 then { { -inner, 0 }, { 0, inner } } else { { -inner, passLo }, { passHi, inner } }
			for k, sp in spans do
				f.put("ValleyFloor", V(deep, 14, sp[2] - sp[1]), CFrame.new(sgn * mid, y - 7, (sp[1] + sp[2]) / 2), GRASS[k]:Lerp(C(104, 130, 110), 0.25), M.Grass, true)
			end
		end
		-- the rim: the last range, the palest, foot into foot
		for s = 1, 4 do
			local t = -outer
			local i = 0
			while t < outer do
				i += 1
				local w = r(520, 700)
				local at = side(s, t + w / 2, WALL + Mountains.RIM + r(-14, 6))
				t += w * 0.62
				local h = if i % 2 == 0 then r(470, 620) else r(340, 450)
				local col = pick(FAR, i + s):Lerp(C(120, 138, 168), 0.3)
				local x = 0
				for c, wide in { 1, 0.7, 0.42, 0.18 } do
					local top = h * ({ 0.36, 0.63, 0.84, 1 })[c]
					local flat = V(w * wide, top + 40, 150 - c * 22)
					f.put("Rim", if s <= 2 then flat else V(flat.Z, flat.Y, flat.X), CFrame.new(at + side(s, x, 0) + V(0, top / 2 - 20, 0)), if c == 4 and i % 2 == 0 then SNOW:Lerp(col, 0.4) else col:Lerp(C(176, 192, 216), c * 0.05), M.SmoothPlastic, true)
					x += r(-0.06, 0.06) * w
				end
			end
		end
		-- a lake a side (the river's own in the east), and what stands in it
		local water, old = C(64, 140, 172), C(150, 146, 136)
		local at = V(-260, y, -(WALL + Mountains.VALLEY))
		-- NORTH: a giant's sword, driven into an island
		f.put("Lake", V(560, 1, 178), CFrame.new(at + V(0, 0.2, 0)), water, M.Glass, false, { transparency = 0.12 })
		f.put("LakeIsle", V(96, 14, 72), CFrame.new(at + V(0, 3, 0)) * A(0, 0.3, 0), ROCK[1], M.Rock, true)
		f.put("LakeIsleTop", V(90, 3, 66), CFrame.new(at + V(0, 10.6, 0)) * A(0, 0.3, 0), GRASS[1], M.Grass, true)
		local lean = CFrame.new(at + V(0, 8, 0)) * A(0.07, 0.4, -0.1)
		f.put("OldBlade", V(24, 150, 5), lean * CFrame.new(0, 66, 0), C(140, 152, 166), M.Metal, true)
		f.put("OldBladeSpine", V(6, 146, 7), lean * CFrame.new(0, 66, 0), C(96, 106, 122), M.Metal, false)
		f.put("OldGuard", V(66, 9, 13), lean * CFrame.new(0, 145, 0), C(122, 104, 74), M.Metal, true)
		f.put("OldGrip", V(9, 44, 9), lean * CFrame.new(0, 170, 0), C(74, 58, 48), M.Wood, true)
		f.put("OldPommel", V(17, 15, 17), lean * CFrame.new(0, 197, 0), C(122, 104, 74), M.Metal, true)
		-- SOUTH: a ring of standing stones on its shore
		at = V(240, y, WALL + Mountains.VALLEY)
		f.put("Lake", V(500, 1, 176), CFrame.new(at + V(0, 0.2, 0)), water, M.Glass, false, { transparency = 0.12 })
		f.put("LakeIsle", V(150, 9, 130), CFrame.new(at + V(-60, 1.5, 0)), GRASS[2], M.Grass, true)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local tall = 34 + (k * 5) % 13
			local foot = CFrame.new(at + V(-60 + math.cos(a) * 46, 5, math.sin(a) * 40)) * A(0, -a, 0)
			f.put("OldStone", V(8, tall, 14), foot * CFrame.new(0, tall / 2 - 1, 0), pick(ROCK, k), M.Slate, true)
			if k % 2 == 0 then
				-- (a lintel to the next one)
				local b2 = (k + 1) / 8 * math.pi * 2
				local p, q = V(math.cos(a) * 46, 0, math.sin(a) * 40), V(math.cos(b2) * 46, 0, math.sin(b2) * 40)
				local m2 = (p + q) / 2
				local turn = math.atan2(-(q - p).Z, (q - p).X)
				f.put("OldLintel", V((q - p).Magnitude + 12, 7, 11), CFrame.new(at + V(-60, 0, 0) + m2 + V(0, 5 + 34 + 1.5, 0)) * A(0, turn, 0), pick(ROCK, k + 1), M.Slate, true)
			end
		end
		-- WEST: the high lake that feeds the falls, and a gate that opens on nothing
		f.put("HighLakeRock", V(250, 150, 330), CFrame.new(-(WALL + 280), 53, zMid), ROCK[3], M.Rock, true)
		f.put("HighLake", V(238, 2, 230), CFrame.new(-(WALL + 270), 129.4, zMid), water, M.Glass, false, { transparency = 0.12 })
		for sgn = -1, 1, 2 do
			f.put("HighLakeBank", V(250, 12, 46), CFrame.new(-(WALL + 280), 132, zMid + sgn * 140), GRASS[1], M.Grass, true)
		end
		at = V(-(WALL + Mountains.VALLEY), y, -380)
		f.put("Lake", V(176, 1, 520), CFrame.new(at + V(0, 0.2, 0)), water, M.Glass, false, { transparency = 0.12 })
		for sgn = -1, 1, 2 do
			f.put("OldGateFoot", V(30, 14, 30), CFrame.new(at + V(0, 4, sgn * 48)), ROCK[4], M.Slate, true)
			f.put("OldGatePost", V(16, 116, 16), CFrame.new(at + V(0, 66, sgn * 48)), old, M.Slate, true)
		end
		f.put("OldGateBeam", V(20, 13, 144), CFrame.new(at + V(0, 128, 0)), old, M.Slate, true)
		f.put("OldGateCap", V(28, 8, 164), CFrame.new(at + V(0, 138, 0)), C(96, 72, 60), M.Slate, true)
		f.put("OldGateTie", V(11, 9, 100), CFrame.new(at + V(0, 100, 0)), old, M.Slate, true)
		-- the woods between (these stream like the streets do)
		local wood = Instance.new("Model")
		wood.Name = "ValleyWoods"
		wood.Parent = root
		local g = builder(wood)
		for s = 1, 4 do
			for k = 1, 24 do
				local t = r(-WALL - 400, WALL + 400)
				local where = side(s, t, WALL + r(545, 770))
				if s == 4 and where.Z > passLo - 20 and where.Z < passHi + 20 then
					continue
				end
				-- (never in a lake)
				if s <= 2 and math.abs(math.abs(where.Z) - WALL - Mountains.VALLEY) < 100 and math.abs(where.X - (if s == 1 then -260 else 240)) < 300 then
					continue
				end
				if s == 3 and math.abs(where.X + WALL + Mountains.VALLEY) < 100 and math.abs(where.Z + 380) < 280 then
					continue
				end
				if k % 5 == 0 then
					local w = r(12, 26)
					g.put("Boulder", V(w, w * 0.8, w * 0.9), CFrame.new(where + V(0, y + w * 0.26, 0)) * A(0, r(0, 3), 0), pick(ROCK, k), M.Rock, true)
				else
					pine(g, where + V(0, y, 0), r(26, 52), pick(PINE, k), r(0, 3), true)
				end
			end
		end
		Mountains.woods = g.count()
	end

	-- THE WATERFALL: the river's head, in the west
	do
		local x = -(WALL + 96)
		local span = R.z1 - R.z0
		n.put("FallsRock", V(80, 150, span + 60), CFrame.new(x - 60, 55, zMid), ROCK[3], M.Rock, true, { shadow = true, role = "cliff_face" })
		n.put("FallsTop", V(84, 4, span + 60), CFrame.new(x - 60, 132, zMid), GRASS[1], M.Grass, true)
		for sgn = -1, 1, 2 do
			for k = 0, 2 do
				local h = 92 + k * 26
				n.put("FallsShoulder", V(74, h + 40, 46), CFrame.new(x + 26 - k * 20, h / 2 - 20, zMid + sgn * (span / 2 + 16 - k * 34)) * A(0, sgn * 0.12 * k, 0), pick(ROCK, k + 1), M.Rock, true, { shadow = true, role = "cliff_face" })
				n.put("CliffTop", V(76, 4, 48), CFrame.new(x + 26 - k * 20, h + 1, zMid + sgn * (span / 2 + 16 - k * 34)) * A(0, sgn * 0.12 * k, 0), pick(GRASS, k), M.Grass, true)
			end
		end
		-- the water, in three broad falls at different depths, white where it breaks
		local foam = nil
		for k = -1, 1 do
			local w = if k == 0 then 76 else 44
			local z = zMid + k * 62
			local lead = if k == 0 then 6 else 0
			local top = if k == 0 then 124 else 104
			n.put("Falls", V(5, top - R.waterY, w), CFrame.new(x - 18 + lead, (top + R.waterY) / 2, z), C(120, 196, 218), M.Glass, false, { transparency = 0.18 })
			for j = -2, 2 do
				n.put("FallsStreak", V(1.2, (top - R.waterY) * r(0.7, 0.98), w * r(0.05, 0.12)), CFrame.new(x - 15 + lead, (top + R.waterY) / 2 + r(-4, 4), z + j * w * 0.19), C(228, 244, 250), M.SmoothPlastic, false, { transparency = 0.24 })
			end
			foam = n.put("Foam", V(26, 7, w + 14), CFrame.new(x - 8 + lead, R.waterY + 1, z), C(232, 244, 250), M.SmoothPlastic, false, { transparency = 0.12 })
			local e = Instance.new("ParticleEmitter")
			e.Name = "Spray"
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(C(232, 242, 250))
			e.Transparency = NumberSequence.new(0.7, 1)
			e.Size = NumberSequence.new(9, 26)
			e.Speed, e.Lifetime, e.Rate = NumberRange.new(5, 10), NumberRange.new(2.4, 4), 4
			e.Acceleration = V(3, 1, 0)
			e.Parent = foam
		end
		-- rocks across the pool: as far as anyone wades
		for k = 0, 9 do
			local z = R.z0 + 14 + k * (span - 28) / 9
			local h = 22 + (k * 7) % 11
			n.put("FallsBoulder", V(26, h, 32), CFrame.new(x + 34 + (k % 2) * 9, R.bedY + h / 2 - 1, z) * A(0, k * 0.8, 0), pick(ROCK, k), M.Rock, true)
		end
	end

	-- THE WATER GATE: the river's way out, in the east, and the pass beyond
	do
		local x = WALL + 44
		local span = R.z1 - R.z0
		local stone = C(168, 164, 154)
		for sgn = -1, 1, 2 do
			-- the gorge's walls run on past the gate
			for k = 0, 3 do
				local h = 78 + (k * 37) % 40
				n.put("Gorge", V(92, h + 30, 60), CFrame.new(x + 50 + k * 84, h / 2 - 15, zMid + sgn * (span / 2 + 26 + (k % 2) * 8)) * A(0, sgn * 0.08 * k, 0), pick(ROCK, k + 2), M.Rock, true, { shadow = true, role = "cliff_face" })
				n.put("CliffTop", V(94, 4, 62), CFrame.new(x + 50 + k * 84, h + 1, zMid + sgn * (span / 2 + 26 + (k % 2) * 8)) * A(0, sgn * 0.08 * k, 0), pick(GRASS, k), M.Grass, true)
			end
			n.put("GateTower", V(22, 62, 26), CFrame.new(x, 16, zMid + sgn * (span / 2 - 6)), stone, M.Brick, true, { shadow = true })
			n.put("GateCap", V(26, 5, 30), CFrame.new(x, 48, zMid + sgn * (span / 2 - 6)), C(74, 92, 110), M.Slate, true)
		end
		local bays = 5
		local bay = (span - 40) / bays
		for k = 0, bays do
			local z = R.z0 + 20 + k * bay
			n.put("GatePier", V(13, 46, 7), CFrame.new(x, R.bedY + 22, z), stone, M.Brick, true, { shadow = true })
		end
		n.put("GateDeck", V(15, 5, span - 20), CFrame.new(x, 30, zMid), stone, M.Brick, true, { shadow = true })
		n.put("GateRail", V(1, 3, span - 20), CFrame.new(x - 7, 34, zMid), C(70, 76, 86), M.Metal, true)
		for k = 0, bays - 1 do
			local z = R.z0 + 20 + (k + 0.5) * bay
			-- (the grille: bars you see the pass through, one unseen sheet behind them that stops you)
			for j = -3, 3 do
				n.put("GateBar", V(1.1, 42, 1.1), CFrame.new(x, R.bedY + 21, z + j * bay / 8), C(52, 58, 66), M.Metal)
			end
			n.put("GateBeam", V(1.6, 1.6, bay), CFrame.new(x, 6, z), C(52, 58, 66), M.Metal)
			n.put("Grille", V(1, 44, bay), CFrame.new(x, R.bedY + 22, z), C(52, 58, 66), M.Metal, true, { transparency = 1 })
		end
		-- the lake beyond the pass
		f.put("PassBed", V(1080, 4, 660), CFrame.new(WALL + 170 + 540, R.waterY - 6, zMid), C(70, 84, 86), M.Slate, true)
		f.put("PassWater", V(1060, 1, 640), CFrame.new(WALL + 170 + 530, R.waterY - 0.8, zMid), C(52, 118, 148), M.Glass, false, { transparency = 0.1 })
	end

	-- THE TUNNELS: where the expressway goes
	local function tunnel(s: number, t: number)
		local at, _, yaw = side(s, t, WALL + 104)
		local cf = CFrame.new(at) * A(0, yaw, 0)
		local top = XW.y + 34
		local wide = XW.width + 4
		-- (rock round the bore: below, both sides, above)
		n.put("TunnelRock", V(86, XW.y + 16, 96), cf * CFrame.new(0, (XW.y - 4) / 2 - 10, 0), ROCK[1], M.Rock, true, { shadow = true, role = "cliff_face" })
		for sgn = -1, 1, 2 do
			n.put("TunnelRock", V(40, top + 24, 100), cf * CFrame.new(sgn * (wide / 2 + 20), top / 2 - 2, 0), pick(ROCK, 2 + sgn), M.Rock, true, { shadow = true, role = "cliff_face" })
			n.put("Portal", V(3, 24, 6), cf * CFrame.new(sgn * (wide / 2 - 0.5), XW.y + 11, 49), C(178, 176, 170), M.Concrete, true)
		end
		n.put("TunnelRock", V(wide + 80.6, 34, 101), cf * CFrame.new(0, XW.y + 22 + 17, 0), ROCK[4], M.Rock, true, { shadow = true, role = "cliff_face" })
		n.put("CliffTop", V(wide + 82, 4, 102), cf * CFrame.new(0, XW.y + 57, 0), GRASS[2], M.Grass, true)
		n.put("Portal", V(wide + 5, 5, 6), cf * CFrame.new(0, XW.y + 22.5, 49), C(178, 176, 170), M.Concrete, true)
		n.put("TunnelDark", V(wide, 24, 2), cf * CFrame.new(0, XW.y + 10, 14), C(20, 22, 28), M.SmoothPlastic, true)
		for _, x in { -9, 9 } do
			n.put("TunnelLight", V(0.5, 0.4, 30), cf * CFrame.new(x, XW.y + 21.9, 31), C(255, 214, 150), M.Neon)
		end
	end
	tunnel(3, roadZ)
	tunnel(4, roadZ)
	tunnel(1, roadX)

	Mountains.counts = { near = n.count(), far = f.count() }
	return far
end

-- ── a small place's ring ──────────────────────────────────────────────────────
function Mountains.ring(root: Instance, origin: Vector3, half: number, o: any): Model
	local S = STYLES[o.style] or STYLES.garden
	local r = roll(math.floor(math.abs(origin.X * 7 + origin.Z * 13)) + 401)
	local m = Instance.new("Model")
	m.Name = "Hills"
	m.Parent = root
	local b = builder(m)
	local north = o.north or half
	-- (a square, its north side further off: what stands at the end of the avenue is beyond the street)
	local function where(s: number, t: number, d: number): (Vector3, number)
		if s == 1 then
			return V(t, 0, -(north + d)), 0
		elseif s == 2 then
			return V(t, 0, half + d), math.pi
		end
		return V(if s == 3 then -(half + d) else half + d, 0, t), if s == 3 then math.pi / 2 else -math.pi / 2
	end
	local ground = pick(S.top, 0)
	local reach = 780
	local z0, z1 = -(north + reach), half + reach
	for k = 0, 1 do
		local len = (z1 - z0) / 2
		b.put("Meadow", V(2 * half + 2 * reach, 2, len), CFrame.new(origin + V(0, -2.2, z0 + (k + 0.5) * len)), if o.water then C(38, 110, 142) else ground, if o.water then M.SmoothPlastic elseif S.snow then M.Snow else M.Grass, true)
	end
	-- snow isn't a sheet: the wind has heaped it, and people have trodden paths through it
	if S.snow then
		local trodden = C(158, 170, 188)
		b.put("SnowPath", V(13, 0.3, north - half - 14), CFrame.new(origin + V(60, -1.14, -(half + (north - half - 14) / 2 + 1))), trodden, M.Snow, false)
		b.put("SnowPath", V(2 * half - 40, 0.3, 11), CFrame.new(origin + V(0, -1.12, -(half + 62))), trodden, M.Snow, false)
		b.put("SnowPath", V(11, 0.3, 74), CFrame.new(origin + V(-74, -1.1, -(half + 96))) * A(0, 0.5, 0), trodden, M.Snow, false)
		for k = 1, 30 do
			local x = -half + 14 + (k - 0.5) * (2 * half - 28) / 30
			local z = -(half + 12 + ((k * 47) % 100) / 100 * (north - half - 30))
			-- (clear of the paths and of the spires)
			if math.abs(x - 60) < 22 or (math.abs(x) < 60 and z < -(half + 2)) or math.abs(z + half + 62) < 13 then
				continue
			end
			local s = r(0.8, 1.7)
			b.put("SnowDrift", V(26 * s, 4.4 * s, 13 * s), CFrame.new(origin + V(x, -1.2 + 0.9 * s, z)) * A(0, r(-0.6, 0.6), 0), S.top[1]:Lerp(C(226, 236, 250), r(0, 0.8)), M.Snow, true, { role = "snow_drift" })
		end
	end
	-- a second range behind the hills, across a valley: somewhere to fly to
	do
		local pale = {}
		for _, c in S.rock do
			table.insert(pale, c:Lerp(C(150, 168, 194), 0.42))
		end
		for s = 1, 4 do
			if s == o.open then
				continue
			end
			local t = if s <= 2 then -(half + 560) else -(north + 460)
			local stop = if s <= 2 then half + 560 else half + 460
			while t < stop do
				local w = r(230, 330)
				local at = where(s, t + w / 2, 560 + r(-20, 30))
				t += w * 0.92
				peak(b, origin + at, w, r(190, 300), pale, r, S.snow, true)
			end
		end
	end
	for s = 1, 4 do
		if s == o.open then
			continue
		end
		local from = if s <= 2 then -(half + 60) else -(north + 40)
		local to = if s <= 2 then half + 60 else half + 40
		local i = 0
		local t = from
		while t < to do
			i += 1
			local w = r(58, 88)
			local mid = t + w / 2
			t += w
			local deep = r(56, 80)
			local h = Mountains.CLIFF_MIN + r(4, 40)
			local at, yaw = where(s, mid, 5 + r(0, 9) + deep / 2)
			local cf = CFrame.new(origin + at) * A(0, yaw + r(-0.07, 0.07), 0)
			b.put("Cliff", V(w + 14, h + 14, deep), cf * CFrame.new(0, h / 2 - 7, 0), pick(S.rock, i + s), if o.style == "dune" then M.Sandstone else M.Rock, true, { role = if S.bare then "cliff_bare" else "cliff_face" })
			b.put("CliffTop", V(w + 15, 3.4, deep + 2), cf * CFrame.new(0, h + 1.2, 0), pick(S.top, i), if S.snow then M.Snow elseif o.style == "dune" then M.Sand else M.Grass, true)
			if i % (if o.style == "dune" then 4 else 2) == 0 then
				pine(b, (cf * CFrame.new(r(-0.3, 0.3) * w, h + 2, r(-0.1, 0.3) * deep)).Position, r(18, 30), pick(S.tree, i), r(0, 3), true)
			end
			-- the taller hills behind
			if i % 2 == 1 then
				local h2 = r(120, 190)
				local w2 = w * 1.9
				local at2, yaw2 = where(s, mid, 128 + r(0, 30))
				local c2 = CFrame.new(origin + at2) * A(0, yaw2 + r(-0.3, 0.3), 0)
				b.put("Hill", V(w2, h2 + 14, 92), c2 * CFrame.new(0, h2 / 2 - 7, 0), pick(S.rock, i + 1):Lerp(C(150, 168, 194), 0.22), if o.style == "dune" then M.Sandstone else M.Rock, true)
				b.put("HillTop", V(w2 * 0.62, h2 * 0.36, 62), c2 * CFrame.new(r(-0.1, 0.1) * w2, h2 * 1.1, 0) * A(0, 0.5, 0), pick(S.rock, i):Lerp(C(150, 168, 194), 0.3), if o.style == "dune" then M.Sandstone else M.Rock, true)
				if S.snow or (h2 > 165 and o.style ~= "dune") then
					b.put("Snow", V(w2 * 0.54, 5, 53), c2 * CFrame.new(r(-0.05, 0.05) * w2, h2 * 1.29, 0) * A(0, 0.5, 0), SNOW, M.Snow, true)
				end
			end
		end
	end
	return m
end

-- ── the islands: reefs, then the open sea ───────────────────────────────────────
-- the rocks that ring an island's shallows (`half` out: where wading ends). gap(side, t): leave this open
function Mountains.reef(root: Instance, origin: Vector3, half: number, tint: { Color3 }?, gap: ((number, number) -> boolean)?): Model
	local r = roll(math.floor(math.abs(origin.X)) + 77)
	local rock = tint or { C(66, 70, 78), C(80, 84, 90), C(56, 62, 72) }
	local m = Instance.new("Model")
	m.Name = "Reef"
	m.Parent = root
	local b = builder(m)
	for s = 1, 4 do
		local t = -half - 10
		local i = 0
		while t < half + 10 do
			i += 1
			local w = r(30, 58)
			local mid = t + w / 2
			t += w * 0.93
			local at = side(s, mid, half + r(-7, 5))
			local h = 9 + r(0, 12) + (if i % 6 == 0 then 22 elseif i % 4 == 0 then 9 else 0)
			if gap and gap(s, mid) then
				h = 4.6
			end
			local yaw = (if s >= 3 then math.pi / 2 else 0) + r(-0.18, 0.18)
			b.put("Reef", V(w + 6, h + 8, r(15, 26)), CFrame.new(origin + at + V(0, h / 2 - 4, 0)) * A(r(-0.06, 0.06), yaw, r(-0.08, 0.08)), pick(rock, i + s), M.Basalt, true)
			if i % 4 == 0 then
				b.put("Surf", V(w + 46, 0.5, 34), CFrame.new(origin + at + V(0, -0.6, 0)) * A(0, yaw, 0), C(214, 236, 240), M.SmoothPlastic, false, { transparency = 0.45 })
			end
			if h > 26 then
				b.put("ReefTop", V(w * 0.7, 2.4, 14), CFrame.new(origin + at + V(0, h - 0.4, 0)) * A(0, yaw, 0), GRASS[1], M.Grass)
			end
		end
	end
	return m
end

-- one sea round all the islands, always there, with far stacks and headlands on its horizon
function Mountains.sea(root: Instance, islands: { Vector3 }, y: number): Model
	local r = roll(5531)
	local m = Instance.new("Model")
	m.Name = "OpenSea"
	pcall(function()
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end)
	m.Parent = root
	local b = builder(m)
	local lo, hi = V(math.huge, 0, math.huge), V(-math.huge, 0, -math.huge)
	for _, p in islands do
		lo = V(math.min(lo.X, p.X), 0, math.min(lo.Z, p.Z))
		hi = V(math.max(hi.X, p.X), 0, math.max(hi.Z, p.Z))
	end
	local reach = 2300
	lo, hi = lo - V(reach, 0, reach), hi + V(reach, 0, reach)
	-- (the way back toward the mainland stops short of it)
	hi = V(math.min(hi.X, -2500), 0, hi.Z)
	local nx, nz = math.ceil((hi.X - lo.X) / 2000), math.ceil((hi.Z - lo.Z) / 2000)
	local sx, sz = (hi.X - lo.X) / nx, (hi.Z - lo.Z) / nz
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			b.put("Sea", V(sx, 2, sz), CFrame.new(lo.X + (i + 0.5) * sx, y - 1, lo.Z + (j + 0.5) * sz), C(28, 92, 120), M.SmoothPlastic)
		end
	end
	for _, p in islands do
		for k = 1, 22 do
			local a = k / 22 * math.pi * 2 + r(-0.1, 0.1)
			local d = r(1100, 1950)
			local at = p + V(math.cos(a) * d, y, math.sin(a) * d)
			local close = false
			for _, q in islands do
				close = close or (V(at.X, 0, at.Z) - V(q.X, 0, q.Z)).Magnitude < 1040
			end
			if close or at.X > hi.X - 80 then
				continue
			end
			local big = k % 4 == 0
			local w = if big then r(150, 260) else r(26, 64)
			local h = if big then r(90, 190) else r(22, 74)
			local col = pick(FAR, k):Lerp(C(82, 104, 124), if big then 0.35 else 0.7)
			b.put("SeaStack", V(w, h + 20, w * r(0.6, 1)), CFrame.new(at + V(0, h / 2 - 10, 0)) * A(0, r(0, 3), 0), col, M.SmoothPlastic)
			b.put("SeaStack", V(w * 0.6, h * 0.5, w * 0.5), CFrame.new(at + V(0, h * 1.1, 0)) * A(0, r(0, 3), 0), col:Lerp(C(150, 176, 150), 0.35), M.SmoothPlastic)
		end
	end
	return m
end

return Mountains
