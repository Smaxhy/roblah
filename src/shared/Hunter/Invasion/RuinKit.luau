--[[
	WHAT IS LEFT OF A BUILDING, AND OF A STREET (the Monarch Invasion, shared: only parts, no meshes and no
	pictures, so it looks the same on every device). A ruin is that building's own: its colour, its walls with
	their window holes still standing at the foot, torn off along the top, a floor hanging out of the tall
	corner with its iron sticking out, beams, and the rest of it lying in front.

		RuinKit.building(o) -> Model      o = { at (the middle, at the street), w, d, h, color, brick?, glass?,
		                                        from? (Vector3: where the blow came from), rng, most }
		RuinKit.crater(o) -> Model        o = { at, r, rng }: broken slabs standing up round a hole, cracks going out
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
		put(if k % 4 == 0 then "CornerWedgePart" else "WedgePart", "Rubble", V(s * rng:NextNumber(0.6, 1.1), s * rng:NextNumber(0.35, 0.7), s), F(at + V(x, s * 0.16 + 0.5, z)) * A(rad(rng:NextNumber(-28, 28)), rng:NextNumber(0, 6.28), rad(rng:NextNumber(-28, 28))), tint:Lerp(BLACK, rng:NextNumber(0, 0.28)), if k % 3 == 2 then M.Concrete else mat, false)
		if k > 26 then
			break
		end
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
