--[[
	WHAT IS LEFT OF A BUILDING, AND OF A STREET (the Monarch Invasion, shared: only parts, no meshes and no
	pictures, so it looks the same on every device). A ruin is that building's own: its colour, its walls with
	their window holes still standing at the foot, torn off along the top, a floor hanging out of the tall
	corner with its iron sticking out, beams, and the rest of it lying in front.

		RuinKit.building(o) -> Model      o = { at (the middle, at the street), w, d, h, color, brick?, glass?,
		                                        from? (Vector3: where the blow came from), rng, most }
		RuinKit.crater(o) -> Model        o = { at, r, rng }: broken slabs standing up round a hole, cracks going out
		RuinKit.rift(o) -> Model          o = { at, to, w, rng }: the street torn open along a line
		RuinKit.wound(o) -> Model         o = { at (on the wall), out (away from it), w, h, foot (the street's height), color,
		                                        brick?, rng, corner? }: a hole in a wall that still stands, and what fell out of it
		RuinKit.heap(o) -> Model          o = { at, r, n, color, brick?, rng, big?, tall? }: pieces of a house, where they came to lie
		                                  (a tower's top: `big` times the size, piled `tall` high in the middle)
	Everything is anchored; only the standing walls can be walked into.
]]
local RuinKit = {}
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local BLACK = Color3.new(0, 0, 0)
local rad = math.rad

local function maker(model: Model, most: number)
	local n = 0
	local function put(class: string, name: string, size: Vector3, cf: CFrame, color: Color3, material: any, solid: boolean?): any
		if n >= most then
			return nil
		end
		n += 1
		local p: any = Instance.new(class)
		p.Name = name
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch, p.CanQuery = false, solid == true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
		p.CastShadow = solid == true
		p.Parent = model
		return p
	end
	return put, function()
		return n
	end
end

-- a wedge whose high side looks toward `up` (a flat direction): how a torn edge runs along a wall
local function torn(at: Vector3, up: Vector3): CFrame
	return CFrame.lookAt(at, at - up)
end

function RuinKit.building(o: any): Model
	local rng: Random = o.rng or Random.new()
	local model = Instance.new("Model")
	model.Name = "Ruin"
	local put, count = maker(model, o.most or 70)
	local at: Vector3, w: number, d: number = o.at, o.w, o.d
	local wall: Color3 = o.color
	if o.glass then
		wall = wall:Lerp(Color3.fromRGB(96, 104, 118), 0.55) -- art: a glass tower's bare frame
	end
	local mat = if o.brick then M.Brick else M.Concrete
	local dark = wall:Lerp(BLACK, 0.45)
	local inner = wall:Lerp(Color3.fromRGB(150, 142, 132), 0.5):Lerp(BLACK, 0.18) -- art: plaster of the rooms
	local iron = Color3.fromRGB(74, 58, 52) -- art: rusty iron
	local stone = Color3.fromRGB(116, 118, 122) -- art: broken concrete
	local T, STOREY = 1.7, 9.5
	-- how tall each corner still stands: the side the blow came from is the lowest
	local from = o.from or V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
	local dirX, dirZ = if from.X >= at.X then 1 else -1, if from.Z >= at.Z then 1 else -1
	local function cornerH(sx: number, sz: number): number
		local facing = (if sx == dirX then 1 else 0) + (if sz == dirZ then 1 else 0)
		local storeys = if facing == 0 then rng:NextNumber(2.7, 3.6) elseif facing == 1 then rng:NextNumber(1.35, 2.2) else rng:NextNumber(0.45, 0.8)
		return math.min(storeys * STOREY, o.h * 0.72)
	end
	local H = { [-1] = { [-1] = cornerH(-1, -1), [1] = cornerH(-1, 1) }, [1] = { [-1] = cornerH(1, -1), [1] = cornerH(1, 1) } }
	-- the ground floor lies open: tiles, and the dust of everything above them
	put("Part", "Floor", V(w - 1, 0.5, d - 1), F(at + V(0, 0.45, 0)), Color3.fromRGB(92, 90, 90):Lerp(wall, 0.15), M.Slate, true)
	-- ── the walls ──
	local sides = {
		{ n = V(0, 0, -1), t = V(1, 0, 0), L = w, D = d / 2, a = { -1, -1 }, b = { 1, -1 } },
		{ n = V(0, 0, 1), t = V(1, 0, 0), L = w, D = d / 2, a = { -1, 1 }, b = { 1, 1 } },
		{ n = V(-1, 0, 0), t = V(0, 0, 1), L = d - 2 * T, D = w / 2, a = { -1, -1 }, b = { -1, 1 } },
		{ n = V(1, 0, 0), t = V(0, 0, 1), L = d - 2 * T, D = w / 2, a = { 1, -1 }, b = { 1, 1 } },
	}
	for _, s in sides do
		local h0, h1 = H[s.a[1]][s.a[2]], H[s.b[1]][s.b[2]]
		local bays = math.clamp(math.floor(s.L / 11 + 0.5), 2, 4)
		local step = s.L / bays
		local tops = {}
		for j = 0, bays do
			local f = j / bays
			local edge = math.abs(f - 0.5) * 2 -- (1 at a corner, 0 in the middle: walls stand longest where they meet)
			local tall = (h0 + (h1 - h0) * f) * (0.42 + 0.58 * edge ^ 1.4) * rng:NextNumber(0.86, 1.1)
			tops[j] = math.max(2.4, tall)
		end
		-- (its size along the wall, up, and through it)
		local function block(name: string, along: number, y: number, long: number, tall: number, thick: number, color: Color3, material: any, solid: boolean?)
			local mid = at + s.n * (s.D - T / 2) + s.t * along + V(0, y, 0)
			local size = if s.t.X ~= 0 then V(long, tall, thick) else V(thick, tall, long)
			return put("Part", name, size, F(mid), color, material, solid)
		end
		local function edge(along: number, y: number, long: number, tall: number, toward: number, color: Color3)
			local mid = at + s.n * (s.D - T / 2) + s.t * along + V(0, y, 0)
			return put("WedgePart", "Torn", V(T, tall, long), torn(mid, s.t * toward), color, mat, false)
		end
		for j = 0, bays do
			local x = -s.L / 2 + j * step
			-- (the two long walls carry the corners)
			if s.t.X ~= 0 or (j > 0 and j < bays) then
				local px = math.clamp(x, -s.L / 2 + 1.1, s.L / 2 - 1.1)
				block("Pillar", px, tops[j] / 2 + 0.3, 2.2, tops[j], T + 0.5, wall, mat, true)
				edge(px, tops[j] + 0.3 + 1.1, 2.2, 2.2, if rng:NextNumber() < 0.5 then 1 else -1, dark)
			end
		end
		for j = 1, bays do
			local x = -s.L / 2 + (j - 0.5) * step
			local lo, hi = math.min(tops[j - 1], tops[j]), math.max(tops[j - 1], tops[j])
			local toward = if tops[j] >= tops[j - 1] then 1 else -1
			local long = step - 2
			-- under the window, over it, storey by storey, as far up as both pillars reach
			local low = math.min(3, lo)
			block("Wall", x, low / 2 + 0.3, long, low, T, wall:Lerp(BLACK, 0.06), mat, true)
			local y = low
			local k = 1
			while k * STOREY + 1.5 <= lo and k <= 3 do
				block("Wall", x, k * STOREY - 0.6, long, 3.8, T, wall:Lerp(BLACK, 0.06), mat, false)
				y = k * STOREY + 1.3
				k += 1
			end
			-- the torn edge, leaning up to the taller pillar
			local rise = math.clamp(hi - y, 1.6, STOREY * 0.8)
			edge(x + toward * long * 0.14, y + 0.3 + rise / 2, long * 0.72, rise, toward, if k > 1 then dark else wall:Lerp(BLACK, 0.18))
		end
	end
	-- ── the floors that hang out of the tall corner, and their iron ──
	local cx, cz = -dirX, -dirZ
	local tallest = H[cx][cz]
	for k = 1, if tallest > STOREY * 2.1 then 2 else 1 do
		local fw, fd = w * (if k == 1 then 0.5 else 0.34), d * (if k == 1 then 0.5 else 0.36)
		local mid = at + V(cx * (w / 2 - T - fw / 2), k * STOREY - 0.4, cz * (d / 2 - T - fd / 2))
		local tilt = A(rad(cz * -7 * k), 0, rad(cx * 6 * k))
		put("Part", "Storey", V(fw, 0.9, fd), F(mid) * tilt, inner, M.Concrete, false)
		put("WedgePart", "Torn", V(0.9, fd * 0.3, fw * 0.55), F(mid) * tilt * F(-cx * fw * 0.18, 0, -cz * (fd / 2 + fd * 0.14)) * A(0, 0, rad(90)) * A(rad(if cz > 0 then 0 else 180), 0, 0), inner:Lerp(BLACK, 0.2), M.Concrete, false)
		for r = 1, 3 do
			local rod = put("Part", "Iron", V(3.6, 0.22, 0.22), F(mid) * tilt * F(-cx * (fw / 2 + 1.2), 0, (r - 2) * fd * 0.27) * A(0, rad(rng:NextNumber(-14, 14)), rad(rng:NextNumber(-24, 10) * cx)), iron, M.Metal, false)
			if rod then
				rod.Shape = Enum.PartType.Cylinder
			end
		end
	end
	-- ── the beams that came down with the roof ──
	for k = 1, 3 do
		local a = at + V(rng:NextNumber(-0.36, 0.36) * w, 0.8, rng:NextNumber(-0.36, 0.36) * d)
		local b = at + V(cx * w * rng:NextNumber(0.1, 0.42), math.max(5, tallest * rng:NextNumber(0.35, 0.62)), cz * d * rng:NextNumber(0.1, 0.42))
		if (b - a).Magnitude > 6 then
			local cf = CFrame.lookAt((a + b) / 2, b)
			put("Part", "Beam", V(1.1, 0.24, (b - a).Magnitude), cf * F(0, 0.5, 0), iron, M.Metal, false)
			put("Part", "Beam", V(0.3, 0.9, (b - a).Magnitude), cf, iron:Lerp(BLACK, 0.25), M.Metal, false)
		end
	end
	-- ── the rest of it, in front: broken pieces of its own walls ──
	for k = 1, 60 do
		if count() >= (o.most or 70) then
			break
		end
		local inside = k % 3 ~= 0
		local x = if inside then rng:NextNumber(-0.4, 0.4) * w else dirX * (w / 2 + rng:NextNumber(0, 6)) * (if k % 2 == 0 then 1 else rng:NextNumber(-0.8, 0.8))
		local z = if inside then rng:NextNumber(-0.4, 0.4) * d else dirZ * (d / 2 + rng:NextNumber(0, 6)) * (if k % 2 == 1 then 1 else rng:NextNumber(-0.8, 0.8))
		local s = rng:NextNumber(2.2, if inside then 6.5 else 4)
		local tint = if k % 3 == 1 then wall elseif k % 3 == 2 then inner else stone
		local piece = put(if k % 4 == 0 then "CornerWedgePart" else "WedgePart", "Rubble", V(s * rng:NextNumber(0.6, 1.1), s * rng:NextNumber(0.35, 0.7), s), F(at + V(x, s * 0.16 + 0.5, z)) * A(rad(rng:NextNumber(-28, 28)), rng:NextNumber(0, 6.28), rad(rng:NextNumber(-28, 28))), tint:Lerp(BLACK, rng:NextNumber(0, 0.28)), if k % 3 == 2 then M.Concrete else mat, false)
		if piece then
			piece:SetAttribute("WorldRole", "rubble_chunk")
		end
		if k > 26 then
			break
		end
	end
	return model
end

-- what broke off: the world kit draws it (Hunter/WorldKit: rubble with its iron, blocks of a wall). Where it isn't
-- there yet, or too far off, it is a splinter and not a box
local function chunk(put: any, at: CFrame, s: number, color: Color3, material: any, rng: Random, big: boolean?): any
	local size = if big then V(s * 1.5, s * 1.25, s * 0.62) else V(s * 0.95, s * 0.75, s * 1.15)
	local p = put(if rng:NextNumber() < 0.5 then "CornerWedgePart" else "WedgePart", "Rubble", size, at, color, material, false)
	if p then
		p:SetAttribute("WorldRole", if big then "ruin_block" else "rubble_chunk")
	end
	return p
end
local function tumble(rng: Random): CFrame
	return A(rad(rng:NextNumber(-34, 34)), rng:NextNumber(0, 6.28), rad(rng:NextNumber(-34, 34)))
end

function RuinKit.heap(o: any): Model
	local rng: Random = o.rng or Random.new()
	local model = Instance.new("Model")
	model.Name = "Heap"
	local put = maker(model, 26)
	local mat = if o.brick then M.Brick else M.Concrete
	local n, big = o.n or 8, o.big or 1
	local huge = math.max(2, if big > 1 then n // 4 else 0)
	for i = 1, n do
		local out = math.sqrt((i - 0.6) / n)
		local a, r = i * 2.399, o.r * out
		local s = rng:NextNumber(2.4, 5) * (if i <= huge then 1.7 else 1) * (1 + (big - 1) * (1 - out * 0.6))
		chunk(put, F(o.at + V(math.cos(a) * r, s * 0.26 + (o.tall or 0) * (1 - out) ^ 2, math.sin(a) * r)) * tumble(rng), s, o.color:Lerp(BLACK, rng:NextNumber(0.05, 0.35)), mat, rng, i <= huge)
	end
	return model
end

-- THE STREET, TORN OPEN: a black crack that wanders along the line, the road standing up at both its sides
function RuinKit.rift(o: any): Model
	local rng: Random = o.rng or Random.new()
	local a: Vector3, b: Vector3, w: number = o.at, o.to, o.w or 5
	local model = Instance.new("Model")
	model.Name = "Rift"
	local put = maker(model, 46)
	local flat = V(b.X - a.X, 0, b.Z - a.Z)
	local long = math.max(4, flat.Magnitude)
	local dir = flat / flat.Magnitude
	local side = V(-dir.Z, 0, dir.X)
	local road, deep = Color3.fromRGB(84, 86, 92), Color3.fromRGB(20, 19, 23) -- art: asphalt, and what is under it
	local n = math.clamp(math.floor(long / 9 + 0.5), 3, 12)
	local p, wide = a, w * 0.35
	for i = 1, n do
		local f = i / n
		local q = a + dir * long * f + side * (if i == n then 0 else rng:NextNumber(-0.55, 0.55) * w)
		local next_ = w * (if i == n then 0.12 else (0.55 + 0.5 * math.sin(f * math.pi)) * rng:NextNumber(0.75, 1.15))
		local d = V(q.X - p.X, 0, q.Z - p.Z)
		if d.Magnitude > 0.5 then
			local mid, u = (p + q) / 2, d.Unit
			-- (two splinters, base to base over the bend: no square end shows)
			local thick = math.max(wide, next_)
			for _, s in { -1, 1 } do
				put("WedgePart", "Hole", V(0.07, thick * 0.62, d.Magnitude * 1.16), CFrame.lookAt(mid + V(0, 0.1 + 0.012 * (i % 3), 0), mid + V(0, 0.1 + 0.012 * (i % 3), 0) + u * s) * A(0, 0, rad(90 * s)), deep, M.Slate, false)
			end
			-- the road stands up beside it
			for _, s in { -1, 1 } do
				if rng:NextNumber() < 0.88 then
					local out = V(-u.Z, 0, u.X) * s
					local lift, deepIn, along = rad(rng:NextNumber(20, 46)), w * rng:NextNumber(0.6, 1), d.Magnitude * rng:NextNumber(0.55, 0.92)
					local at = mid + out * (thick * 0.42 + deepIn * 0.36) + V(0, deepIn * math.sin(lift) * 0.42, 0)
					put("WedgePart", "Slab", V(along, rng:NextNumber(1, 1.9), deepIn), CFrame.lookAt(at, at + out) * A(lift, 0, rad(rng:NextNumber(-8, 8))), road:Lerp(BLACK, rng:NextNumber(0, 0.25)), M.Asphalt, false)
				end
			end
			if i % 2 == 0 then
				local s = rng:NextNumber(1.3, 2.6)
				chunk(put, F(mid + side * rng:NextNumber(-1, 1) * w * 1.3 + V(0, s * 0.25, 0)) * tumble(rng), s, road:Lerp(BLACK, 0.12), M.Asphalt, rng)
			end
		end
		p, wide = q, next_
	end
	return model
end

-- A HOLE IN A WALL: dark behind it, the wall's own broken pieces round its edge, iron and a floor sticking out, and
-- what came out of it on the pavement
function RuinKit.wound(o: any): Model
	local rng: Random = o.rng or Random.new()
	local model = Instance.new("Model")
	model.Name = "Wound"
	local put = maker(model, 44)
	local at: Vector3, out: Vector3, w: number, h: number = o.at, o.out, o.w, o.h
	local side = V(-out.Z, 0, out.X)
	local wall: Color3 = o.color
	local mat = if o.brick then M.Brick else M.Concrete
	local dark = Color3.fromRGB(24, 22, 24) -- art: a room with no light on
	local inner = wall:Lerp(Color3.fromRGB(150, 142, 132), 0.5):Lerp(BLACK, 0.35) -- art: plaster of the rooms
	-- (its outline: eight corners, none as far out as the next)
	local ring = {}
	for i = 1, 8 do
		local a = (i + rng:NextNumber(-0.2, 0.2)) / 8 * math.pi * 2
		local r = rng:NextNumber(0.72, 1.08)
		ring[i] = V(math.cos(a) * w / 2 * r, math.sin(a) * h / 2 * r, 0)
	end
	local function on(p: Vector3, lift: number): Vector3
		return at + side * p.X + V(0, p.Y, 0) + out * lift
	end
	for i = 1, 8 do
		local a, b = ring[i], ring[i % 8 + 1]
		-- (a slice of it, from its middle to two of its corners: two right wedges that share the height)
		local e = b - a
		local t = math.clamp(-a:Dot(e) / e:Dot(e), 0.05, 0.95)
		local foot = a + e * t
		local tall = foot.Magnitude
		for _, c in { a, b } do
			local leg = c - foot
			if leg.Magnitude > 0.2 and tall > 0.2 then
				-- (a wedge is full at its back and foot: its right angle lies where the height meets the edge)
				local up, back = -foot.Unit, -leg.Unit
				local mid = foot * 0.5 + leg * 0.5
				local U, B = side * up.X + V(0, up.Y, 0), side * back.X + V(0, back.Y, 0)
				local R = U:Cross(B)
				put("WedgePart", "Hole", V(0.12, tall, leg.Magnitude), CFrame.fromMatrix(on(mid, 0.62 + i * 0.006), R, U, B), if i % 3 == 0 then dark:Lerp(inner, 0.16) else dark, M.Slate, false)
			end
		end
	end
	-- the next floor, seen through it, and its iron
	put("WedgePart", "Storey", V(w * 0.72, 0.7, 2.6), CFrame.lookAt(on(V(0, -h * 0.08, 0), 1.3), on(V(0, -h * 0.08, 0), 0)) * A(rad(-9), 0, rad(rng:NextNumber(-8, 8))), inner, M.Concrete, false)
	for i = 1, 4 do
		local rod = put("Part", "Iron", V(rng:NextNumber(2.4, 4.4), 0.2, 0.2), CFrame.fromMatrix(on(V(rng:NextNumber(-0.34, 0.34) * w, rng:NextNumber(-0.3, 0.3) * h, 0), 1.7), out, V(0, 1, 0)) * A(0, rad(rng:NextNumber(-26, 26)), rad(rng:NextNumber(-30, 12))), Color3.fromRGB(74, 58, 52), M.Metal, false) -- art: rusty iron
		if rod then
			rod.Shape = Enum.PartType.Cylinder
		end
	end
	-- its edge: the wall's own pieces, still hanging on
	for i = 1, 8 do
		local s = rng:NextNumber(0.2, 0.32) * math.min(w, h)
		chunk(put, CFrame.lookAt(on(ring[i] * 1.02, 0.5), on(ring[i] * 1.02, 2)) * A(rad(rng:NextNumber(-24, 24)), rad(rng:NextNumber(-20, 20)), rng:NextNumber(0, 6.28)), math.clamp(s, 1.6, 4.4), wall:Lerp(BLACK, rng:NextNumber(0.06, 0.3)), mat, rng)
	end
	-- and on the pavement
	for i = 1, 7 do
		local s = rng:NextNumber(1.8, 4) * (if i == 1 then 1.5 else 1)
		local p = V(at.X, o.foot, at.Z) + side * rng:NextNumber(-0.7, 0.7) * w + out * rng:NextNumber(2.4, 9)
		chunk(put, F(p + V(0, s * 0.24, 0)) * tumble(rng), s, (if i % 3 == 0 then inner else wall):Lerp(BLACK, rng:NextNumber(0.05, 0.3)), mat, rng, i == 1)
	end
	return model
end

function RuinKit.crater(o: any): Model
	local rng: Random = o.rng or Random.new()
	local at: Vector3, r: number = o.at, o.r
	local model = Instance.new("Model")
	model.Name = "Crater"
	local put = maker(model, 44)
	local road = Color3.fromRGB(84, 86, 92) -- art: asphalt
	local deep = Color3.fromRGB(26, 25, 28) -- art: what is under it
	-- the hole: dark earth, a little deeper in the middle
	for k, s in { 1, 0.68 } do
		local disc = put("Part", "Hole", V(0.12 + k * 0.05, r * 1.62 * s, r * 1.62 * s), F(at + V(0, 0.06 + k * 0.03, 0)) * A(0, 0, rad(90)), if k == 1 then deep:Lerp(road, 0.28) else deep, M.Slate, false)
		if disc then
			disc.Shape = Enum.PartType.Cylinder
		end
	end
	-- slabs of the street, standing up round it
	local n = math.clamp(math.floor(r * 0.72 + 0.5), 7, 14)
	local a0 = rng:NextNumber(0, 6.28)
	for i = 1, n do
		local a = a0 + (i + rng:NextNumber(-0.25, 0.25)) / n * math.pi * 2
		local out = V(math.cos(a), 0, math.sin(a))
		local wide, long, thick = r * rng:NextNumber(0.42, 0.62), r * rng:NextNumber(0.3, 0.48), rng:NextNumber(0.9, 1.6)
		local mid = at + out * (r * rng:NextNumber(0.82, 0.96))
		local lift = rad(rng:NextNumber(20, 46))
		put("WedgePart", "Slab", V(wide, thick, long), CFrame.lookAt(mid + V(0, long * math.sin(lift) * 0.42, 0), mid + V(0, long * math.sin(lift) * 0.42, 0) + out) * A(lift, 0, rad(rng:NextNumber(-9, 9))), road:Lerp(BLACK, rng:NextNumber(0, 0.25)), M.Concrete, false)
	end
	-- cracks running out: each a few long thin splinters of dark, thinner to the end
	for i = 1, 7 do
		local a = a0 + (i + rng:NextNumber(-0.3, 0.3)) / 7 * math.pi * 2
		local p = at + V(math.cos(a), 0, math.sin(a)) * r * 0.8
		local wide = r * rng:NextNumber(0.07, 0.12)
		for k = 1, 3 do
			local long = r * rng:NextNumber(0.34, 0.62)
			local dir = V(math.cos(a), 0, math.sin(a))
			local mid = p + dir * long / 2 + V(0, 0.1 + k * 0.004, 0)
			-- (a wedge lying on its side is a splinter: wide where it starts, nothing where it ends)
			put("WedgePart", "Crack", V(0.05, wide, long * 1.12), CFrame.lookAt(mid, mid + dir) * A(0, 0, rad(90)), deep, M.Slate, false)
			p += dir * long
			a += rng:NextNumber(-0.55, 0.55)
			wide *= 0.62
		end
	end
	return model
end

return RuinKit
