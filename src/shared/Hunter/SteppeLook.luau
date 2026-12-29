--[[
	THE HOLLOW STEPPE'S SHAPES (BitLeveling, shared, pure): every mesh the client lays over the land, as lists of
	corners and faces. Nothing here touches the game: client/SteppeWorld turns them into meshes.

		a shape = { pos = { Vector3 }, col = { Color3 }, tri = { a, b, c, ... }, nrm = { Vector3 }? }   (no nrm: every face flat)

		Look.ground(ti, tj)   one tile's ground, the same faces the server's blocks have, smooth to the eye
		Look.rim(ti, tj)      the broken edge under it: earth, layers of rock, hanging points
		Look.rock(kind, n) Look.marker() Look.ribbon() Look.tree(n) Look.leaves(n) Look.rib() Look.vertebra() Look.carved(name) Look.post() Look.arm() Look.string() Look.ledge(long, wide, n) Look.lights(n) Look.cloud(n) Look.isle(n)
		Look.tuft(kind)       "short", "deep", "far": blades standing in a square; gray, colored by the part they are on
]]
local Land = require(script.Parent:WaitForChild("SteppeLand")) :: any
local Look = {}

local V = Vector3.new
local floor, abs, min, max, sin, cos, sqrt, pi = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.sqrt, math.pi
local hash = Land.hash
local C = Land.C
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local function new(smoothly: boolean?): any
	return { pos = {}, col = {}, tri = {}, nrm = if smoothly then {} else nil }
end
local function add(m: any, p: Vector3, c: Color3, n: Vector3?): number
	local k = #m.pos + 1
	m.pos[k], m.col[k] = p, c
	if m.nrm then
		m.nrm[k] = n
	end
	return k
end
local function face(m: any, a: number, b: number, c: number)
	local t = m.tri
	local n = #t
	t[n + 1], t[n + 2], t[n + 3] = a, b, c
end
local function quad(m: any, a: number, b: number, c: number, d: number)
	face(m, a, b, c)
	face(m, a, c, d)
end

-- turns every face from the n-th on so that it looks out: away from `center`, or the way its corners' own normals look
local function outward(m: any, from: number, center: Vector3?)
	local t, pos = m.tri, m.pos
	for i = from, #t, 3 do
		local a, b, c = t[i], t[i + 1], t[i + 2]
		local across = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
		local out = if center then (pos[a] + pos[b] + pos[c]) / 3 - center else m.nrm[a] + m.nrm[b] + m.nrm[c]
		if across:Dot(out) < 0 then
			t[i + 1], t[i + 2] = c, b
		end
	end
end

-- ── the ground ────────────────────────────────────────────────────────────────
Look.FINE = 4 -- (a half cell a trail or a shore runs over is cut this fine for its color)
-- open: no ground where the lake is (there is only water, and what it shows)
function Look.ground(ti: number, tj: number, rest: (() -> ())?, open: boolean?): any
	local m = new(true)
	local S = Land.SUB
	local n = Land.TILE / S
	local i0, j0 = ti * n, tj * n
	local at: { [number]: number } = {}
	-- (the lean at a place: between the cells that meet there, so the hills are round to the eye)
	local function lean(x: number, z: number): Vector3
		local _, ax, az = Land.y(x - 30, z - 30)
		local _, bx, bz = Land.y(x + 30, z + 30)
		return V(-(ax + bx) / 2, 1, -(az + bz) / 2).Unit
	end
	local function vert(x: number, z: number): number
		local key = floor(x * 4 + 0.5) * 40000 + floor(z * 4 + 0.5)
		local k = at[key]
		if k then
			return k
		end
		local y = Land.y(x, z)
		local c = Land.tint(x, z)
		-- (under high grass the ground is dark: the blades stand out of it)
		local g = Land.grass(x, z)
		c = c:Lerp(C.root, max(0, g - 0.3) * 0.5)
		k = add(m, V(x, y, z), c, lean(x, z))
		at[key] = k
		return k
	end
	for i = i0, i0 + n - 1 do
		for j = j0, j0 + n - 1 do
			local s = Land.sub(i, j)
			if s then
				local x, z = -Land.HALF.x + i * S, -Land.HALF.z + j * S
				if s == "full" then
					local mx, mz = x + S / 2, z + S / 2
					local fine = 1
					if Land.offTrail(mx, mz) < 56 or abs(Land.offLake(mx, mz)) < 70 or (abs(mx - Land.CAMP.x) < 280 and abs(mz) < 280) then
						fine = Look.FINE
					elseif Land.region(mx, mz) == "grass" then
						fine = 2
					end
					local e = S / fine
					for a = 0, fine - 1 do
						for b = 0, fine - 1 do
							if open and Land.offLake(x + (a + 0.5) * e, z + (b + 0.5) * e) < -e * 0.9 then
								continue
							end
							local p, q, r, t = vert(x + a * e, z + b * e), vert(x + a * e, z + b * e + e), vert(x + a * e + e, z + b * e + e), vert(x + a * e + e, z + b * e)
							if (a + b + i + j) % 2 == 0 then
								face(m, p, q, r)
								face(m, p, r, t)
							else
								face(m, p, q, t)
								face(m, q, r, t)
							end
						end
					end
				else
					local p, q, r, t = nil, nil, nil, nil
					p, q, r, t = V(x, 0, z), V(x, 0, z + S), V(x + S, 0, z + S), V(x + S, 0, z)
					local way = if s == 1 then { p, q, t } elseif s == 2 then { p, r, t } elseif s == 3 then { q, r, t } else { p, q, r }
					face(m, vert(way[1].X, way[1].Z), vert(way[2].X, way[2].Z), vert(way[3].X, way[3].Z))
				end
			end
			if rest then
				rest()
			end
		end
	end
	return m
end

-- the edges of the ground of a tile, each once: { x1, z1, x2, z2, nx, nz } with n pointing out over nothing
local function edges(i0: number, j0: number, n: number): { any }
	local S, out = Land.SUB, {}
	local function put(x1, z1, x2, z2, nx, nz)
		table.insert(out, { x1, z1, x2, z2, nx, nz })
	end
	-- (which sides of a half cell its ground reaches along: W, N(-z), E, S(+z))
	local function has(s: any, side: number): boolean
		if s == nil then
			return false
		elseif s == "full" then
			return true
		end
		if side == 1 then
			return s == 1 or s == 4
		elseif side == 2 then
			return s == 1 or s == 2
		elseif side == 3 then
			return s == 2 or s == 3
		end
		return s == 3 or s == 4
	end
	local R = math.sqrt(0.5)
	for i = i0, i0 + n - 1 do
		for j = j0, j0 + n - 1 do
			local s = Land.sub(i, j)
			if s then
				local x, z = -Land.HALF.x + i * S, -Land.HALF.z + j * S
				if has(s, 1) and not has(Land.sub(i - 1, j), 3) then
					put(x, z, x, z + S, -1, 0)
				end
				if has(s, 3) and not has(Land.sub(i + 1, j), 1) then
					put(x + S, z + S, x + S, z, 1, 0)
				end
				if has(s, 2) and not has(Land.sub(i, j - 1), 4) then
					put(x + S, z, x, z, 0, -1)
				end
				if has(s, 4) and not has(Land.sub(i, j + 1), 2) then
					put(x, z + S, x + S, z + S, 0, 1)
				end
				if s == 1 then
					put(x, z + S, x + S, z, R, R)
				elseif s == 2 then
					put(x, z, x + S, z + S, -R, R)
					out[#out] = { x, z, x + S, z + S, -R, R }
				elseif s == 3 then
					put(x + S, z, x, z + S, -R, -R)
				elseif s == 4 then
					put(x + S, z + S, x, z, R, -R)
				end
			end
		end
	end
	return out
end
Look.edges = edges

-- the broken edge: out, down, how far each row's points stray
local ROWS = {
	{ 0, 0, 0 }, { 3.2, -2.6, 1.6 }, { 0.5, -9, 2.5 }, { 4, -13, 3.5 }, { -3, -31, 4 }, { 1.5, -37, 4 }, { -9, -66, 6 }, { -26, -112, 10 },
}
Look.ROWS = ROWS
function Look.rim(ti: number, tj: number, rest: (() -> ())?): any
	local m = new()
	local n = Land.TILE / Land.SUB
	local i0, j0 = ti * n, tj * n
	local list = edges(i0, j0, n)
	if #list == 0 then
		return m
	end
	-- each corner leans out as the edges that meet there do (the neighbor tiles' too)
	local wide = edges(i0 - 1, j0 - 1, n + 2)
	local out: { [number]: any } = {}
	local function key(x: number, z: number): number
		return floor(x + 0.5) * 20000 + floor(z + 0.5)
	end
	for _, e in wide do
		for a = 1, 3, 2 do
			local k = key(e[a], e[a + 1])
			local o = out[k] or { 0, 0 }
			o[1] += e[5]
			o[2] += e[6]
			out[k] = o
		end
	end
	local DIRT, R1, R2, DEEP = Color3.fromRGB(118, 88, 66), C.rock, Color3.fromRGB(134, 122, 118), C.deepRock
	local TONE = { nil, C.field:Lerp(DIRT, 0.45), DIRT, R2, R1, Color3.fromRGB(150, 132, 120), R1:Lerp(DEEP, 0.55), DEEP:Lerp(C.glow, 0.22) } :: { any }
	local CLIFF = { nil, nil, nil, Color3.fromRGB(116, 116, 140), Color3.fromRGB(84, 88, 118), Color3.fromRGB(122, 116, 142), Color3.fromRGB(62, 68, 104), Color3.fromRGB(74, 70, 98) } :: { any } -- art: the canyon's cliffs, their foot warm from the lights
	local made: { [number]: { number } } = {}
	local function column(x: number, z: number, mid: boolean?, ox: number?, oz: number?): { number }
		local k = key(x, z)
		if made[k] then
			return made[k]
		end
		local o = out[k] or { ox or 1, oz or 0 }
		local l = math.sqrt(o[1] * o[1] + o[2] * o[2])
		local nx, nz = if l > 0.05 then o[1] / l else 1, if l > 0.05 then o[2] / l else 0
		local y = Land.y(x, z)
		local col = {}
		local long = 0.72 + hash(x, z, 3) ^ 2 * 1.5
		local canyon = Land.offCrack(x, z) < 30 -- (the canyon's walls go down a long way)
		if canyon then
			long = 1.75 + hash(x, z, 3) * 0.9
		end
		for r, row in ROWS do
			local a = (hash(x, z, r) - 0.5) * 2
			local b = (hash(z, x, r + 9) - 0.5) * 2
			local go = row[1] + a * row[3]
			local down = row[2] * (if r > 4 then long else 1) + (if r > 2 then b * row[3] else 0)
			local side = if r > 2 then b * row[3] * 0.8 else 0
			local c = if r == 1 then Land.tint(x, z) else (if canyon and r > 3 then CLIFF[r] else TONE[r]):Lerp(BLACK, 0.12 * hash(x, z, r + 20))
			col[r] = add(m, V(x + nx * go - nz * side, y + down, z + nz * go + nx * side), c)
		end
		made[k] = col
		return col
	end
	for _, e in list do
		-- (each edge in two halves: twice as broken for the same ground)
		local mx, mz = (e[1] + e[3]) / 2, (e[2] + e[4]) / 2
		local a, b, c = column(e[1], e[2]), column(mx, mz, true, e[5], e[6]), column(e[3], e[4])
		for _, p in { { a, b }, { b, c } } do
			for r = 1, #ROWS - 1 do
				local q, w, u, v = p[1][r], p[2][r], p[2][r + 1], p[1][r + 1]
				-- (which way round: the face looks out)
				local cross = (m.pos[w] - m.pos[q]):Cross(m.pos[v] - m.pos[q])
				local fine = cross.X * e[5] + cross.Z * e[6]
				if r == 1 then
					fine = cross.Y
				end
				if fine >= 0 then
					quad(m, q, w, u, v)
				else
					quad(m, q, v, u, w)
				end
			end
		end
		if rest then
			rest()
		end
	end
	return m
end

-- ── round things ──────────────────────────────────────────────────────────────
-- a ball of rings: shape(u, v, dir) says how far out it is there and its color
local function ball(m: any, at: Vector3, seg: number, rings: number, shape: (Vector3) -> (Vector3, Color3))
	local first, faces = #m.pos, #m.tri + 1
	for r = 0, rings do
		local v = r / rings * pi
		for s = 0, seg - 1 do
			local u = s / seg * pi * 2
			local d = V(sin(v) * cos(u), cos(v), sin(v) * sin(u))
			local p, c = shape(d)
			add(m, at + p, c, d)
		end
	end
	for r = 0, rings - 1 do
		for s = 0, seg - 1 do
			local a, b = first + r * seg + s + 1, first + r * seg + (s + 1) % seg + 1
			local c, d = b + seg, a + seg
			if r > 0 then
				face(m, a, b, c)
			end
			if r < rings - 1 then
				face(m, a, c, d)
			end
		end
	end
	outward(m, faces, at)
end
-- a tube along points: { { Vector3, across, Color3 } }
local function tube(m: any, pts: { any }, sides: number, squash: number?)
	local first, faces = #m.pos, #m.tri + 1
	local n = #pts
	for i, p in pts do
		local d = (pts[min(n, i + 1)][1] - pts[max(1, i - 1)][1]).Unit
		local x = d:Cross(if abs(d.Z) < 0.9 then V(0, 0, 1) else V(1, 0, 0)).Unit
		local y = d:Cross(x)
		for s = 0, sides - 1 do
			local t = s / sides * pi * 2
			local o = x * cos(t) * p[2] + y * sin(t) * p[2] * (squash or 1)
			add(m, p[1] + o, p[3], o.Unit)
		end
	end
	for i = 0, n - 2 do
		for s = 0, sides - 1 do
			local a, b = first + i * sides + s + 1, first + i * sides + (s + 1) % sides + 1
			quad(m, a, a + sides, b + sides, b)
		end
	end
	local a, z = add(m, pts[1][1], pts[1][3], (pts[1][1] - pts[2][1]).Unit), add(m, pts[n][1], pts[n][3], (pts[n][1] - pts[n - 1][1]).Unit)
	for s = 0, sides - 1 do
		face(m, a, first + s + 1, first + (s + 1) % sides + 1)
		face(m, z, first + (n - 1) * sides + (s + 1) % sides + 1, first + (n - 1) * sides + s + 1)
	end
	outward(m, faces)
end

-- rocks: 1 stud across their foot is 1 here; each stands on 0
Look.ROCK = { stone = V(13, 8, 11), slab = V(15, 5, 10), spire = V(9, 24, 8) }
function Look.rock(kind: string, n: number): any
	local m = new()
	local size = (Look.ROCK :: any)[kind]
	local moss = C.field:Lerp(C.crest, 0.4)
	ball(m, V(0, size.Y * (if kind == "spire" then 0.42 else 0.3), 0), if kind == "spire" then 7 else 8, if kind == "spire" then 6 else 5, function(d)
		local a = hash(floor(d.X * 5 + 5.5) + n * 7, floor(d.Z * 5 + 5.5), floor(d.Y * 3 + 9.5))
		local k = 0.78 + a * 0.4
		local y = d.Y
		if kind == "spire" then
			local thin = 1 - max(0, y) * 0.72
			return V(d.X * size.X * 0.62 * k * thin + max(0, y) * size.X * 0.3, y * size.Y * (0.52 + a * 0.14), d.Z * size.Z * 0.62 * k * thin), C.rock:Lerp(C.deepRock, max(0, -y) * 0.5 + a * 0.14):Lerp(WHITE, 0.08 + max(0, y) * 0.14)
		end
		-- (its top is flat: broken off, moss on it)
		y = min(y, 0.55 + a * 0.12)
		local lean = if kind == "slab" then d.X * 0.35 else d.X * 0.12
		local c = C.rock:Lerp(C.deepRock, max(0, -d.Y) * 0.5 + a * 0.25)
		return V(d.X * size.X * 0.6 * k, (y + lean) * size.Y * 0.85, d.Z * size.Z * 0.6 * k), if d.Y > 0.6 then c:Lerp(moss, 0.55) else c
	end)
	return m
end

-- a leaning stone with a notch, taller than a rider
function Look.marker(): any
	local m = new()
	local H = 19
	local function ring(y: number, w: number, d: number, lean: number, c: Color3): { number }
		local o = {}
		for i, q in { { -1, -1 }, { 1, -1 }, { 1.12, 0.9 }, { -0.94, 1 } } do
			o[i] = add(m, V(q[1] * w / 2 + lean, y, q[2] * d / 2), c)
		end
		return o
	end
	local S1, S2 = Color3.fromRGB(148, 146, 156), Color3.fromRGB(96, 98, 118)
	local rows = { ring(-2, 5.4, 4, 0, S2), ring(4, 4.8, 3.3, 0.4, S1), ring(10.5, 4.2, 2.8, 1.1, S1), ring(12.2, 2.9, 2.2, 1.35, S2), ring(14, 4.3, 2.9, 1.6, S1), ring(H, 3.3, 2.2, 2.4, S1:Lerp(WHITE, 0.2)) }
	for i = 1, #rows - 1 do
		for k = 1, 4 do
			local n = k % 4 + 1
			quad(m, rows[i][k], rows[i + 1][k], rows[i + 1][n], rows[i][n])
		end
	end
	local t = rows[#rows]
	quad(m, t[4], t[3], t[2], t[1])
	-- (each layer round its own middle)
	for i = 1, #m.tri, 3 do
		local a, b, c = m.pos[m.tri[i]], m.pos[m.tri[i + 1]], m.pos[m.tri[i + 2]]
		local y = (a.Y + b.Y + c.Y) / 3
		local out = V((a.X + b.X + c.X) / 3 - (y / H) ^ 1.4 * 2.4, if y > H - 0.1 then 9 else 0, (a.Z + b.Z + c.Z) / 3)
		if (b - a):Cross(c - a):Dot(out) < 0 then
			m.tri[i + 1], m.tri[i + 2] = m.tri[i + 2], m.tri[i + 1]
		end
	end
	return m
end
-- the ribbons tied in its notch, flying with the wind (+x), seen from both sides
function Look.ribbon(n: number?): any
	local m = new(true)
	local k0 = n or 0
	for r = 1, 3 do
		local long, drop = 9 + r * 2.4, r * 0.7
		local last = nil
		for i = 0, 6 do
			local u = i / 6
			local w = 0.95 * (1 - u * 0.55)
			local y = -drop * u * 2 + sin(u * 6 + r * 1.9 + k0) * 0.9 * u
			local z = (r - 2) * 0.7 + cos(u * 5 + r + k0) * 1.1 * u
			local c = WHITE:Lerp(BLACK, 0.18 * (1 - u) + 0.1 * (r - 1))
			local a, b = add(m, V(u * long, y + w / 2, z), c, V(0, 0.6, 0.8)), add(m, V(u * long, y - w / 2, z + 0.2), c, V(0, 0.6, 0.8))
			if last then
				quad(m, last[1], last[2], b, a)
				quad(m, last[1], a, b, last[2])
			end
			last = { a, b }
		end
	end
	return m
end

-- a tree the wind has bent for a hundred years: the wood, and apart from it the leaves (their own color)
Look.TREE = 34
local function bough(n: number): { Vector3 }
	local pts = {}
	for i = 0, 6 do
		local u = i / 6
		pts[i + 1] = V(u * u * 15 + sin(u * 5 + n) * 0.8, u * (26 - u * 4), sin(u * 4 + n * 2) * 1.6)
	end
	return pts
end
function Look.tree(n: number): any
	local m = new(true)
	local W1, W2 = Color3.fromRGB(96, 74, 66), Color3.fromRGB(140, 112, 92)
	local b = bough(n)
	local pts = {}
	for i, p in b do
		pts[i] = { p - V(0, if i == 1 then 1.5 else 0, 0), 1.9 - (i - 1) * 0.24, W1:Lerp(W2, i / #b) }
	end
	tube(m, pts, 6)
	for k = 1, 3 do
		local from = b[2 + k]
		local side = if k % 2 == 0 then 1 else -1
		tube(m, { { from, 0.8, W1 }, { from + V(3.6, 2.4, side * 3.2), 0.55, W2 }, { from + V(9 + k, 3.6, side * (5 + k)), 0.2, W2 } }, 4)
	end
	return m
end
function Look.leaves(n: number): any
	local m = new(true)
	local b = bough(n)
	local pads = { { b[7] + V(3, 1.5, 0), 11, 3.6, 7 }, { b[4] + V(9, 5, -7), 8, 2.8, 5 }, { b[5] + V(9.5, 5.2, 7.5), 8.5, 2.8, 5.4 }, { b[6] + V(13, 5.4, -1), 9, 2.6, 5.6 }, { b[6] + V(-3, 4.8, 2), 6, 2.4, 4.6 } }
	for q, p in pads do
		ball(m, p[1], 9, 4, function(d)
			local a = hash(floor(d.X * 4 + 4.5) + n * 3, floor(d.Z * 4 + 4.5), q)
			local k = 0.8 + a * 0.42
			-- (combed: long to the lee side, blunt to the wind)
			local x = d.X * p[2] * k * (if d.X > 0 then 1.35 else 0.8)
			local y = (if d.Y < 0 then d.Y * 0.45 else d.Y) * p[3] * k - max(0, x) * 0.12
			return V(x, y, d.Z * p[4] * k), Color3.new(1, 1, 1):Lerp(BLACK, 0.42 - 0.42 * (d.Y * 0.5 + 0.5) + a * 0.1)
		end)
	end
	return m
end

-- one rib of the dead giant: it stands at 0 and bends over the road to -x; about 170 high
function Look.rib(): any
	local m = new(true)
	local pts = {}
	for i = 0, 14 do
		local u = i / 14
		local t = u * 1.95
		local w = 7.5 * (1 - u * 0.72) + 2.2 * math.exp(-((u - 0.02) / 0.09) ^ 2)
		pts[i + 1] = { V(26 * sin(t * 1.35) - 74 * u ^ 2.4, -14 + 178 * sin(u * 1.72) / sin(1.72), 5 * sin(u * 7)), w, C.bone:Lerp(Color3.fromRGB(138, 132, 122), max(0, 0.75 - u * 2.6) + 0.12 * (i % 2)) }
	end
	tube(m, pts, 7, 0.72)
	return m
end

-- one joint of its back: it lies along Z at 0, a blade of bone standing up out of it, leaning back
function Look.vertebra(): any
	local m = new(true)
	local W, G = C.bone, Color3.fromRGB(150, 144, 132)
	tube(m, { { V(0, 0, -17), 8, G }, { V(0, 0.6, -13), 13.5, W }, { V(0, 0, 0), 10.5, W }, { V(0, 0.6, 13), 13.5, W }, { V(0, 0, 17), 8, G } }, 9, 0.86)
	tube(m, { { V(0, 6, -2), 7.5, W }, { V(0, 20, 4), 5.4, W }, { V(0, 34, 12), 3.6, W }, { V(0, 43, 20), 0.6, G } }, 6, 0.42)
	for s = -1, 1, 2 do
		tube(m, { { V(s * 8, 0, 0), 5, W }, { V(s * 19, -3, 3), 3.6, W }, { V(s * 26, -9, 8), 1, G } }, 5, 0.7)
	end
	return m
end
-- the big things carved beforehand (Hunter/SteppeCarved, tools/blender/mk_steppe_land.py): "skull", "horse1" to
-- "horse4". Each stands on 0 and looks along -Z. rest: called now and then while it is read
function Look.carved(name: string, rest: (() -> ())?): any
	local at = script.Parent:FindFirstChild("SteppeCarved")
	local d = at and (require(at) :: any)[name]
	if not d then
		return new(true)
	end
	local byte = string.byte
	local function number_(s: string, i: number): number
		local a, b = byte(s, i * 2 - 1, i * 2)
		return (a - (if a > 92 then 36 else 35)) * 90 + b - (if b > 92 then 36 else 35)
	end
	local m = new(true)
	local lo, hi = d.lo, d.hi
	local ex, ey, ez = (hi[1] - lo[1]) / 4095, (hi[2] - lo[2]) / 4095, (hi[3] - lo[3]) / 4095
	local pal = {}
	for i = 1, #d.pal / 6 do
		pal[i] = Color3.fromRGB(number_(d.pal, i * 3 - 2), number_(d.pal, i * 3 - 1), number_(d.pal, i * 3))
	end
	for i = 1, #d.col / 2 do
		local n = number_(d.nrm, i)
		local nx, nz = floor(n / 81) / 40 - 1, (n % 81) / 40 - 1
		local ny = sqrt(max(0, 1 - nx * nx - nz * nz)) * (if byte(d.up, i) == 49 then 1 else -1)
		add(m, V(lo[1] + number_(d.pos, i * 3 - 2) * ex, lo[2] + number_(d.pos, i * 3 - 1) * ey, lo[3] + number_(d.pos, i * 3) * ez), pal[number_(d.col, i) + 1], V(nx, ny, nz).Unit)
		if rest and i % 400 == 0 then
			rest()
		end
	end
	for i = 1, #d.tri / 2, 3 do
		face(m, number_(d.tri, i) + 1, number_(d.tri, i + 1) + 1, number_(d.tri, i + 2) + 1)
		if rest and i % 1200 == 1 then
			rest()
		end
	end
	return m
end
function Look.skull(rest: (() -> ())?): any
	return Look.carved("skull", rest)
end

-- ── LANTERN CANYON ────────────────────────────────────────────────────────────
local IRON, PAPER = Color3.fromRGB(46, 50, 66), Color3.fromRGB(255, 255, 255) -- art: the lanterns' iron; their light takes the part's own color
-- a ring of six corners
local function six(m: any, at: Vector3, r: number, c: Color3, up: number, turn: number?): { number }
	local out = {}
	for k = 0, 5 do
		local a = k / 6 * pi * 2 + (turn or 0)
		local d = V(cos(a), 0, sin(a))
		out[k + 1] = add(m, at + d * r, c, (d + V(0, up, 0)).Unit)
	end
	return out
end
local function skin(m: any, a: { number }, b: { number })
	for k = 1, 6 do
		local j = k % 6 + 1
		quad(m, a[k], a[j], b[j], b[k])
	end
end
-- a lantern: roof, foot, six bars and a ring to hang it by. `at`: its middle; s: 1 is 2 studs across
local function lantern(m: any, at: Vector3, s: number)
	local from = #m.tri + 1
	local function row(y: number, r: number, up: number): { number }
		return six(m, at + V(0, y, 0) * s, r * s, IRON, up)
	end
	local a, b0, c, d = row(1.95, 0.22, 1), row(1.5, 0.62, 1), row(1.12, 1.32, 0.6), row(0.95, 1.1, -1)
	skin(m, a, b0)
	skin(m, b0, c)
	skin(m, c, d)
	local e, f, g = row(-1.0, 0.84, 0.4), row(-1.24, 0.9, -0.2), row(-1.6, 0.2, -1)
	skin(m, e, f)
	skin(m, f, g)
	outward(m, from, at)
	for k = 0, 5 do
		local t = k / 6 * pi * 2
		local o = V(cos(t), 0, sin(t))
		tube(m, { { at + (V(0, 1.0, 0) + o * 1.08) * s, 0.085 * s, IRON }, { at + (V(0, -1.05, 0) + o * 0.8) * s, 0.085 * s, IRON } }, 4)
	end
	tube(m, { { at + V(0, 1.9, 0) * s, 0.1 * s, IRON }, { at + V(0, 2.7, 0) * s, 0.1 * s, IRON } }, 4)
end
-- what burns in it
local function fire(m: any, at: Vector3, s: number)
	local from = #m.tri + 1
	local rows = { { 0.98, 0.5 }, { 0.8, 0.96 }, { -0.8, 0.74 }, { -1.0, 0.4 } }
	local last = nil
	for i, q in rows do
		local r = six(m, at + V(0, q[1], 0) * s, q[2] * s, PAPER:Lerp(Color3.fromRGB(255, 214, 150), if i == 1 or i == 4 then 0.4 else 0), 0.2)
		if last then
			skin(m, last, r)
		else
			local top = add(m, at + V(0, q[1], 0) * s, PAPER, V(0, 1, 0))
			for k = 1, 6 do
				face(m, top, r[k], r[k % 6 + 1])
			end
		end
		last = r
	end
	local foot = add(m, at + V(0, -1.0, 0) * s, PAPER, V(0, -1, 0))
	for k = 1, 6 do
		face(m, foot, (last :: any)[k], (last :: any)[k % 6 + 1])
	end
	outward(m, from, at)
end
Look.POST = V(0, 8.1, -2.9) -- (where its lantern hangs)
function Look.post(): any
	local m = new(true)
	local S1, S2, W = Color3.fromRGB(120, 122, 142), Color3.fromRGB(78, 82, 106), Color3.fromRGB(72, 58, 56)
	tube(m, { { V(0, -2, 0), 1.7, S2 }, { V(0, 0.9, 0), 1.45, S1 }, { V(0, 1.5, 0), 0.8, S1 } }, 6)
	tube(m, { { V(0, 1, 0), 0.36, W }, { V(0.1, 5, 0.25), 0.3, W }, { V(0, 9, 0), 0.27, W }, { V(0, 11.2, -0.9), 0.24, W }, { V(0, 11.9, -2.1), 0.19, W }, { V(0, 11.5, -3.1), 0.12, W } }, 5)
	tube(m, { { V(0, 11.7, -2.9), 0.06, IRON }, { V(0, 10.4, -2.9), 0.06, IRON } }, 4)
	lantern(m, Look.POST, 0.95)
	return m
end
function Look.postlight(): any
	local m = new(true)
	fire(m, Look.POST, 0.95)
	return m
end
-- the horn of stone a great lantern hangs on
Look.ARM = V(0, 15, -27)
function Look.arm(): any
	local m = new(true)
	local S1, S2, SIGN = Color3.fromRGB(128, 128, 150), Color3.fromRGB(70, 74, 102), Color3.fromRGB(110, 180, 255)
	local pts = {}
	local way = { { V(0, -5, 4), 5.2 }, { V(0, 3, 3.2), 4.2 }, { V(0, 12, 2.6), 3.3 }, { V(0, 21, 0.4), 2.8 }, { V(0, 28.5, -5.5), 2.3 }, { V(0, 32.4, -14), 1.8 }, { V(0, 32.6, -22), 1.3 }, { V(0, 30.4, -28), 0.8 }, { V(0, 27.6, -31), 0.25 } }
	for i, q in way do
		pts[i] = { q[1], q[2], if i == 4 then SIGN:Lerp(S1, 0.35) else S2:Lerp(S1, i / 9 * 0.8 + 0.2 * hash(i, 3)) }
	end
	tube(m, pts, 7)
	for k = 0, 4 do
		local a = k / 5 * pi * 2
		ball(m, V(cos(a) * 5.4, -0.4, 3.4 + sin(a) * 5), 6, 4, function(d)
			return d * (2 + 1.3 * hash(k, floor(d.X * 3), floor(d.Z * 3))), S2:Lerp(S1, 0.4 * hash(k, 7))
		end)
	end
	-- (its chain)
	for k = 0, 3 do
		local y = 31 - k * 1.5
		tube(m, { { V(if k % 2 == 0 then 0.3 else 0, y, -27 - (if k % 2 == 0 then 0 else 0.3)), 0.26, IRON }, { V(if k % 2 == 0 then -0.3 else 0, y - 1.6, -27 + (if k % 2 == 0 then 0 else 0.3)), 0.26, IRON } }, 5)
	end
	lantern(m, Look.ARM, 4.4)
	return m
end
-- a rope of small ones from rim to rim: 120 long along Z, it hangs through
local function sag(z: number): number
	return -11 * (1 - (z / 60) ^ 2)
end
function Look.string(): any
	local m = new(true)
	local pts = {}
	for i = 0, 14 do
		local z = -60 + i / 14 * 120
		pts[i + 1] = { V(sin(i * 1.3) * 0.4, sag(z), z), 0.16, IRON }
	end
	tube(m, pts, 4)
	for i = 1, 9 do
		local z = -60 + i * 12
		lantern(m, V(0, sag(z) - 2.9 - hash(i, 2) * 1.6, z), 0.85)
		tube(m, { { V(0, sag(z), z), 0.06, IRON }, { V(0, sag(z) - 2.2, z), 0.06, IRON } }, 3)
	end
	return m
end
function Look.stringlight(): any
	local m = new(true)
	for i = 1, 9 do
		local z = -60 + i * 12
		fire(m, V(0, sag(z) - 2.9 - hash(i, 2) * 1.6, z), 0.85)
	end
	return m
end
-- a piece of rock with a flat top, `long` along Z and `wide` along X; its top is at 0
function Look.ledge(long: number, wide: number, n: number): any
	local m = new()
	local SEG = if long > 100 then 22 elseif long > 38 then 14 else 10
	local TOP, SIDE, DEEP = C.field:Lerp(C.rock, 0.45), C.rock, C.deepRock
	local thick = 5 + math.min(long, wide) * 0.42
	local ROW = { { 0.97, 0, 0 }, { 1.05, -1.2, 0.03 }, { 1.0, -4, 0.06 }, { 0.82, -0.36, 0.1 }, { 0.5, -0.72, 0.16 }, { 0.16, -1, 0.1 } }
	local rows = {}
	for r, q in ROW do
		rows[r] = {}
		for k = 0, SEG - 1 do
			local a = k / SEG * pi * 2
			-- (a square with its corners off: what you stand on is as wide as it looks)
			local cx, cz = cos(a), sin(a)
			local e = 1 / (abs(cx) ^ 3.2 + abs(cz) ^ 3.2) ^ (1 / 3.2)
			local out = q[1] * e * (1 + (hash(k, n, 3) - 0.5) * 0.09 + (hash(k, r, n) - 0.5) * q[3] * 2)
			local y = if r <= 3 then q[2] + (if r == 3 then (hash(k, n, 9) - 0.5) * 2 else 0) else q[2] * thick * (0.8 + 0.5 * hash(floor(k / 2), n, r))
			local c = if r == 1 then TOP:Lerp(C.crest, 0.25 * hash(k, n)) elseif r == 2 then TOP:Lerp(SIDE, 0.5) else SIDE:Lerp(DEEP, (r - 3) / 3):Lerp(BLACK, 0.12 * hash(k, r, n + 4))
			rows[r][k] = add(m, V(cx * out * wide / 2, y, cz * out * long / 2), c)
		end
	end
	local mid = add(m, V(0, 0, 0), TOP:Lerp(C.crest, 0.15))
	local foot = add(m, V(0, -thick * 1.12, 0), DEEP)
	for k = 0, SEG - 1 do
		local j = (k + 1) % SEG
		face(m, mid, rows[1][j], rows[1][k])
		for r = 1, #ROW - 1 do
			quad(m, rows[r][k], rows[r][j], rows[r + 1][j], rows[r + 1][k])
		end
		face(m, foot, rows[#ROW][k], rows[#ROW][j])
	end
	return m
end
-- the lights far down under it: hundreds of small ones, `n` which third of them. Round the crack's own middle
function Look.lights(n: number): any
	local m = new(true)
	local count = 0
	for i = 1, 900 do
		if i % 3 ~= n % 3 then
			continue
		end
		local x = -1150 + hash(i, 1) * 2150
		local z, w = Land.crackAt(x)
		local deep = hash(i, 2) ^ 0.7
		local down = 105 + deep * 420
		local side = (hash(i, 3) - 0.5) * 2 * (max(w, 20) * 0.8 + deep * 210)
		local s = (0.55 + hash(i, 4) ^ 2 * 1.5) * (1 + deep * 0.8)
		local at = V(x, -down, z + side)
		local c = if hash(i, 5) < 0.62 then Color3.fromRGB(255, 206, 128) elseif hash(i, 5) < 0.86 then Color3.fromRGB(150, 206, 255) else Color3.fromRGB(255, 160, 110)
		local top, foot = add(m, at + V(0, s * 1.5, 0), WHITE:Lerp(c, 0.5), V(0, 1, 0)), add(m, at - V(0, s * 1.2, 0), c, V(0, -1, 0))
		local ring = {}
		for k = 0, 3 do
			local a = k / 4 * pi * 2 + i
			ring[k + 1] = add(m, at + V(cos(a), 0, sin(a)) * s * 0.8, c, V(cos(a), 0, sin(a)))
		end
		local from = #m.tri + 1
		for k = 1, 4 do
			face(m, top, ring[k], ring[k % 4 + 1])
			face(m, foot, ring[k % 4 + 1], ring[k])
		end
		outward(m, from, at)
		count += 1
	end
	return m
end
-- the ones that have come up out of it: small paper lanterns in the air over the crack, `n` which half of them
function Look.risen(n: number): any
	local m = new(true)
	for i = n, 260, 2 do
		local x = -1090 + (i + hash(i, 21)) / 261 * 2070
		local z, w = Land.crackAt(x)
		local up = -26 + hash(i, 22) ^ 1.4 * 150
		local at = V(x, max(-20, (Land.y(x, z))) + up, z + (hash(i, 23) - 0.5) * 2 * (max(w, 24) + max(0, up) * 0.35))
		fire(m, at, 0.95 + hash(i, 24) * 1.25)
	end
	return m
end

-- ── the sky under the land ────────────────────────────────────────────────────
function Look.cloud(n: number): any
	local m = new(true)
	local W1, W2 = Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 178, 226)
	for q = 1, 5 do
		local a = hash(n, q, 1)
		local at = V((q - 3) * 30 + a * 14, hash(n, q, 2) * 6, (hash(n, q, 3) - 0.5) * 42)
		local r = 26 + hash(n, q, 4) * 22 - abs(q - 3) * 5
		ball(m, at, 10, 6, function(d)
			local k = 0.9 + hash(floor(d.X * 3 + 3.5) + n, floor(d.Z * 3 + 3.5), q) * 0.2
			return V(d.X * r * k, (if d.Y < 0 then d.Y * 0.3 else d.Y * 0.62) * r * k, d.Z * r * k), W2:Lerp(W1, math.clamp(d.Y * 0.8 + 0.45, 0, 1))
		end)
	end
	return m
end
-- a piece of the steppe that broke off and still hangs there: a hill on top with a stone or a dead giant's rib on it,
-- cliffs, and long teeth of rock hanging down
function Look.isle(n: number): any
	local m = new(true)
	local N = 16
	local function rim(t: number): number
		return 0.74 + 0.2 * sin(t * 2 + n * 2.1) + 0.12 * sin(t * 3 + n) + 0.16 * hash(floor(t * 2.55), n, 1)
	end
	-- the rings from the crown down: { how far out, how high, color }
	local crown = 20 + hash(n, 1, 3) * 16
	local rows = {}
	local function ring(q: number, out: (number, number) -> (number, number, Color3))
		rows[q] = {}
		for i = 0, N - 1 do
			local t = i / N * pi * 2
			local r, y, c = out(t, i)
			local x, z = cos(t) * r * 104, sin(t) * r * 76
			rows[q][i] = add(m, V(x, y, z), c, if q <= 3 then V(x * 0.004, 1, z * 0.004).Unit else V(cos(t), 0.12 - q * 0.05, sin(t)).Unit)
		end
	end
	local top = add(m, V(0, crown, 0), C.crest, V(0, 1, 0))
	ring(1, function(t)
		return rim(t) * 0.4, crown * 0.72 + sin(t * 2 + n) * 4, C.field:Lerp(C.crest, 0.6)
	end)
	ring(2, function(t)
		return rim(t) * 0.78, crown * 0.24 + sin(t * 3 + n * 2) * 3, C.field
	end)
	ring(3, function(t)
		return rim(t), -2 + sin(t * 4 + n) * 2, C.field:Lerp(C.hollow, 0.5)
	end)
	ring(4, function(t, i)
		return rim(t) * (0.97 + 0.05 * hash(i, n, 2)), -15 - 9 * hash(i, n, 3), C.rust
	end)
	ring(5, function(t, i)
		return rim(t) * (0.74 + 0.16 * hash(i, n, 4)), -42 - 26 * hash(i, n, 5), C.rock
	end)
	ring(6, function(t, i)
		return rim(t) * (0.42 + 0.2 * hash(i, n, 6)), -72 - 74 * hash(i, n, 7) ^ 2, C.rock:Lerp(C.deepRock, 0.6)
	end)
	ring(7, function(t, i)
		return rim(t) * 0.17, -96 - 84 * hash(floor(i / 2), n, 8), C.deepRock
	end)
	local foot = add(m, V(6, -196 - 30 * hash(n, 2, 9), 4), C.deepRock, V(0, -1, 0))
	for i = 0, N - 1 do
		local j = (i + 1) % N
		face(m, top, rows[1][j], rows[1][i])
		for q = 1, 6 do
			face(m, rows[q][i], rows[q][j], rows[q + 1][j])
			face(m, rows[q][i], rows[q + 1][j], rows[q + 1][i])
		end
		face(m, foot, rows[7][i], rows[7][j])
	end
	if n % 2 == 1 then
		-- (three ribs of something, and the wind has left them standing)
		for k = 0, 2 do
			local x = -34 + k * 26
			tube(m, { { V(x, 6, -16), 5, C.bone }, { V(x + 5, 48, -26), 4.2, C.bone }, { V(x + 8, 84 - k * 9, -8), 2.8, C.bone }, { V(x + 9, 100 - k * 10, 20), 0.6, C.bone } }, 5)
		end
	else
		tube(m, { { V(-20, 8, 6), 8, C.slate }, { V(-17, 52, 4), 6.4, C.slate }, { V(-12, 72, 4), 1.6, C.slate } }, 5)
		tube(m, { { V(22, 6, -8), 6, C.slate }, { V(24, 34, -8), 4.6, C.slate }, { V(28, 44, -8), 1.4, C.slate } }, 5)
	end
	return m
end

-- ── the grass ─────────────────────────────────────────────────────────────────
--[[ Blades in a square, each three faces, looking every way. Their colors are gray (dark at the foot, light at the
	tip): the part they are on gives the place's color. Their normals look up, so the grass is lit like the hill
	it stands on. Look.TUFT: how wide the square, how high at height 1. ]]
Look.TUFT = {
	short = { w = 13, h = 3.2, n = 96, wide = 0.36 },
	deep = { w = 13, h = 8.6, n = 104, wide = 0.46, head = true },
	far = { w = 44, h = 4.4, n = 144, wide = 1.35 },
}
function Look.tuft(kind: string): any
	local m = new(true)
	local T = (Look.TUFT :: any)[kind]
	local side = math.ceil(math.sqrt(T.n))
	local e = T.w / side
	local LOW, TIP = Color3.new(0.42, 0.47, 0.5), Color3.new(1, 1, 0.94)
	for i = 0, side - 1 do
		for j = 0, side - 1 do
			if i * side + j < T.n then
				local x, z = (i + hash(i, j, 1)) * e - T.w / 2, (j + hash(i, j, 2)) * e - T.w / 2
				local t = hash(i, j, 3) * pi * 2
				local tall = T.h * (0.55 + 0.45 * hash(i, j, 4))
				local w = T.wide * (0.75 + 0.5 * hash(i, j, 5))
				local wx, wz = cos(t) * w / 2, sin(t) * w / 2
				-- (all of it leans a little with the wind, +x)
				local bend = tall * (0.16 + 0.24 * hash(i, j, 6))
				local bx, bz = bend + sin(t) * bend * 0.4, cos(t) * bend * 0.5
				local up = V(sin(t) * -0.25, 1, cos(t) * 0.25).Unit
				local mid = LOW:Lerp(TIP, 0.52)
				local a, b = add(m, V(x - wx, -0.4, z - wz), LOW, up), add(m, V(x + wx, -0.4, z + wz), LOW, up)
				local c, d = add(m, V(x + wx * 0.8 + bx * 0.35, tall * 0.55, z + wz * 0.8 + bz * 0.35), mid, up), add(m, V(x - wx * 0.8 + bx * 0.35, tall * 0.55, z - wz * 0.8 + bz * 0.35), mid, up)
				local tip = add(m, V(x + bx, tall, z + bz), TIP, up)
				face(m, a, b, c)
				face(m, a, c, d)
				face(m, d, c, tip)
				if T.head and hash(i, j, 7) < 0.4 then
					-- (a plume of seed at its tip)
					local p, q = V(x + bx, tall, z + bz), V(bx, tall * 0.4, bz).Unit
					local f = add(m, p - q * 0.8 + V(wx, 0, wz) * 0.9, TIP, up)
					local g = add(m, p - q * 0.8 - V(wx, 0, wz) * 0.9, TIP, up)
					local h = add(m, p + q * 1.7 + V(0.5, -0.3, 0), WHITE, up)
					face(m, f, h, g)
					face(m, f, g, h)
				end
			end
		end
	end
	return m
end

-- ── the lake ──────────────────────────────────────────────────────────────────
-- where the lake ends in this direction (the shore the ground is painted to)
local function shore(t: number): number
	local L = Land.LAKE
	local r = 300
	while Land.offLake(L.x + cos(t) * r, L.z + sin(t) * r) < 4 and r < 600 do
		r += 6
	end
	return r
end
-- the water: a flat sheet, a finger over the salt
function Look.water(): any
	local m = new(true)
	local up = V(0, 1, 0)
	local W = Color3.new(1, 1, 1)
	local mid = add(m, V(0, 0, 0), W, up)
	local rows = {}
	for q = 1, 3 do
		rows[q] = {}
		for i = 0, 71 do
			local t = i / 72 * pi * 2
			local r = shore(t) * q / 3
			rows[q][i] = add(m, V(cos(t) * r, 0, sin(t) * r), W, up)
		end
	end
	for i = 0, 71 do
		local n = (i + 1) % 72
		face(m, mid, rows[1][n], rows[1][i])
		for q = 1, 2 do
			quad(m, rows[q][i], rows[q][n], rows[q + 1][n], rows[q + 1][i])
		end
	end
	return m
end
-- the ridges the salt dries in: six-sided, thick at the shore, gone toward the middle
function Look.salt(): any
	local m = new(true)
	local R = 17
	local up = V(0, 1, 0)
	local seen = {}
	local L = Land.LAKE
	for a = -30, 30 do
		for b = -30, 30 do
			local x, z = a * R * 1.5, (b + (a % 2) * 0.5) * R * math.sqrt(3)
			local function corner(k: number): Vector3
				local t = k / 6 * pi * 2
				local px, pz = x + cos(t) * R, z + sin(t) * R
				return V(px + (hash(floor(px + 0.5), floor(pz + 0.5), 1) - 0.5) * 7, 0, pz + (hash(floor(px + 0.5), floor(pz + 0.5), 2) - 0.5) * 7)
			end
			for k = 0, 2 do
				local p, q = corner(k), corner(k + 1)
				local mid = (p + q) / 2
				local off = -Land.offLake(L.x + mid.X, L.z + mid.Z)
				local w = 1.5 * (1 - Land.smooth(off, 40, 190)) * (0.6 + 0.8 * hash(mid.X, mid.Z))
				local key = floor(mid.X + 0.5) * 4000 + floor(mid.Z + 0.5)
				if off > 6 and w > 0.25 and not seen[key] then
					seen[key] = true
					local side = (q - p):Cross(up).Unit * w / 2
					quad(m, add(m, p - side, WHITE, up), add(m, p + side, WHITE, up), add(m, q + side, WHITE, up), add(m, q - side, WHITE, up))
				end
			end
		end
	end
	outward(m, 1)
	return m
end
-- the hills round the lake, upside down: what you see in it
function Look.mirror(): any
	local m = new(true)
	local L = Land.LAKE
	local e, at = 64, {}
	local function vert(i: number, j: number): number
		local k = i * 100 + j
		if not at[k] then
			local x, z = L.x + (i - 15) * e, L.z + (j - 15) * e
			local y, sx, sz = Land.y(x, z)
			at[k] = add(m, V(x, 2 * L.y - y - 0.6, z), Land.tint(x, z):Lerp(Color3.fromRGB(196, 222, 250), 0.22), V(-sx, -1, -sz).Unit)
		end
		return at[k]
	end
	for i = 0, 29 do
		for j = 0, 29 do
			local x, z = L.x + (i - 14.5) * e, L.z + (j - 14.5) * e
			if Land.offLake(x, z) > -30 and Land.inside(x, z) > 40 then
				quad(m, vert(i, j), vert(i + 1, j), vert(i + 1, j + 1), vert(i, j + 1))
			end
		end
	end
	outward(m, 1)
	return m
end
-- a shape turned over (its foot stays at 0): the picture of it in the water
function Look.flip(s: any): any
	local m: any = { pos = {}, col = {}, tri = {}, nrm = if s.nrm then {} else nil }
	for i, p in s.pos do
		m.pos[i], m.col[i] = V(p.X, -p.Y, p.Z), s.col[i]
		if s.nrm then
			m.nrm[i] = V(s.nrm[i].X, -s.nrm[i].Y, s.nrm[i].Z)
		end
	end
	for i = 1, #s.tri, 3 do
		m.tri[i], m.tri[i + 1], m.tri[i + 2] = s.tri[i], s.tri[i + 2], s.tri[i + 1]
	end
	return m
end
-- the floor of the sky: soft banks of cloud far under everything
function Look.deep(): any
	local m = new(true)
	local up = V(0, 1, 0)
	local A1, A2 = Color3.fromRGB(150, 190, 240), Color3.fromRGB(236, 244, 255)
	local rows, SEG = {}, 40
	for q = 0, 9 do
		rows[q] = {}
		for i = 0, SEG - 1 do
			local t = i / SEG * pi * 2
			local r = (q / 9) ^ 1.3 * 9000
			local x, z = cos(t) * r, sin(t) * r
			local c = A1:Lerp(A2, math.clamp(0.5 + Land.roll(x, z, 900, 3) * 0.7, 0, 1))
			rows[q][i] = add(m, V(x, Land.roll(x, z, 1400, 1) * 60, z), c, up)
		end
	end
	for q = 0, 8 do
		for i = 0, SEG - 1 do
			local n = (i + 1) % SEG
			quad(m, rows[q][i], rows[q][n], rows[q + 1][n], rows[q + 1][i])
		end
	end
	outward(m, 1)
	return m
end

function Look.count(m: any): number
	return #m.tri / 3
end
-- (what Hunter/SteppeCraft makes its tents and wagons with)
Look.tools = { new = new, add = add, face = face, quad = quad, outward = outward, ball = ball, tube = tube }
return Look
