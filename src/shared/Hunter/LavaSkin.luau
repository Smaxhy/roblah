--[[
	WHAT LAVA LOOKS LIKE (BitLeveling, shared). The server lays lava as level sheets of cracked, glowing rock
	(server/HunterLive/Kettlehorn, "LavaSheet"): good to find your feet by, and a flat plane from up close. This gives
	the shapes that go on it: slabs of dark crust that drift in it, the plates you walk over, curtains of lava at a
	fall, and the veins that come down the mountain. Only shapes and colors, no Roblox objects: client/LavaWorld builds
	them on each device, tools/blender/island_shots draws the same.

		LavaSkin.crust(field, k, of, plates?) -> b         crust adrift on a field, layer k of `of` (each drifts its own way);
		                                                   y = 0 is the lava's own height; plates: leave their places free
		LavaSkin.plate(n) -> b                             one of LavaSkin.PLATES plates, 1 stud across, its top at y = 0.5
		LavaSkin.fall(w, h, seed) -> { hot, warm, crust }  a curtain w wide, h tall, hanging from y = h/2, facing +Z
		LavaSkin.vein(points) -> { hot, warm, crust }      a run of lava over rock. points: { { Vector3, width } } (on the rock)
		LavaSkin.tree(n) -> { char, glass }                one of LavaSkin.TREES burnt trees, its foot at y = 0, 1 stud tall:
		                                                   what was its crown hangs from it as glass
		LavaSkin.puff(n) -> b                              one of LavaSkin.PUFFS lumps of ash cloud, 1 across: dark above,
		                                                   lit from the fire below it
	b = { pos, col, tri } as Hunter/LandSkin has them. "hot" and "warm" are made of light (Neon, one color each:
	LavaSkin.HOT, LavaSkin.WARM), so they are always thin; "crust" is rock with its edge still red.
]]
local LavaSkin = {}
LavaSkin.PLATES = 6
LavaSkin.HOT, LavaSkin.WARM = Color3.fromRGB(255, 206, 112), Color3.fromRGB(255, 104, 34) -- art: lava as it comes out, and a little later
local ROCK, WORN, EDGE = Color3.fromRGB(50, 44, 50), Color3.fromRGB(92, 78, 76), Color3.fromRGB(172, 52, 26) -- art: crust, its worn top, its rim in the lava

local V = Vector3.new
local pi, sin, cos, floor = math.pi, math.sin, math.cos, math.floor

local function hash(a: number, b: number, c: number?): number
	local x = sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return x - floor(x)
end
local function new(): any
	return { pos = {}, col = {}, tri = {} }
end
local function add(b: any, p: Vector3, c: Color3): number
	local n = #b.pos + 1
	b.pos[n], b.col[n] = p, c
	return n
end
local function tri(b: any, a: number, c: number, d: number)
	local n = #b.tri
	b.tri[n + 1], b.tri[n + 2], b.tri[n + 3] = a, c, d
end

-- one slab: an uneven ring of corners, its top worn and a little domed, its edge going down red into the lava
local function slab(b: any, x: number, y: number, z: number, rx: number, rz: number, turn: number, thick: number, seed: number, tilt: number)
	local n = 6 + floor(hash(seed, 1) * 3)
	local c, s = cos(turn), sin(turn)
	local lean, way = tilt * (hash(seed, 2) - 0.5), hash(seed, 3) * pi * 2
	local tone = ROCK:Lerp(WORN, hash(seed, 4) * 0.55)
	local function at(a: number, k: number, up: number): Vector3
		local px, pz = cos(a) * rx * k, sin(a) * rz * k
		return V(x + px * c - pz * s, y + up + (px * cos(way) + pz * sin(way)) * lean, z + px * s + pz * c)
	end
	local mid = add(b, at(0, 0, thick * (1.05 + 0.25 * hash(seed, 5))), tone:Lerp(WORN, 0.25))
	local top, rim, low = {}, {}, {}
	for q = 1, n do
		local a = (q + (hash(seed, q, 6) - 0.5) * 0.62) / n * pi * 2
		local k = 0.8 + 0.3 * hash(seed, q, 7)
		local dark = tone:Lerp(ROCK, hash(seed, q, 8) * 0.7)
		top[q] = add(b, at(a, k * 0.74, thick * (0.86 + 0.24 * hash(seed, q, 9))), dark)
		rim[q] = add(b, at(a, k * 0.97, thick * 0.4), dark:Lerp(EDGE, 0.35))
		low[q] = add(b, at(a, k * 1.05, -0.5), EDGE)
	end
	for q = 1, n do
		local w = q % n + 1
		tri(b, mid, top[w], top[q])
		tri(b, top[q], top[w], rim[w])
		tri(b, top[q], rim[w], rim[q])
		tri(b, rim[q], rim[w], low[w])
		tri(b, rim[q], low[w], low[q])
	end
end

-- how far inside a field a place is (Games/BitLeveling/LavaRules.within), handed in so that this file needs nothing
function LavaSkin.crust(rules: any, f: any, k: number, of: number, busy: boolean?): any
	local b = new()
	local s = f.shape
	local x0, z0, x1, z1
	if s[1] == "strip" then
		x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
		for _, p in s[3] do
			x0, x1, z0, z1 = math.min(x0, p[1] - s[2]), math.max(x1, p[1] + s[2]), math.min(z0, p[2] - s[2]), math.max(z1, p[2] + s[2])
		end
	elseif s[1] == "room" then
		x0, x1, z0, z1 = s[2] - s[4], s[2] + s[4], s[3] - s[5], s[3] + s[5]
	else
		local r = math.max(s[4], s[5])
		x0, x1, z0, z1 = s[2] - r, s[2] + r, s[3] - r, s[3] + r
	end
	local cell = if s[1] == "strip" then 13 else 17
	local plates = if busy then rules.plates() else {}
	local n = 0
	for i = 0, floor((x1 - x0) / cell) do
		for j = 0, floor((z1 - z0) / cell) do
			n += 1
			local h = hash(i, j, 21)
			if n % of ~= k % of or h < 0.12 then
				continue
			end
			local x, z = x0 + (i + 0.2 + hash(i, j, 22) * 0.6) * cell, z0 + (j + 0.2 + hash(i, j, 23) * 0.6) * cell
			local r = cell * (0.24 + 0.36 * hash(i, j, 24))
			local free = rules.within(f, x, z) > r * 0.55
			if free and busy then
				for _, p in plates do
					if math.abs(p.x - x) < 11 + r * 0.7 and math.abs(p.z - z) < 10 + r * 0.7 then
						free = false
						break
					end
				end
			end
			if free then
				local y = if s[1] == "strip" then rules.level(f, 0, x, z) - f.rest else 0
				slab(b, x, y, z, r, r * (0.62 + 0.3 * hash(i, j, 25)), h * 6, 0.5 + r * 0.09, i * 31 + j, 0.07)
			end
		end
	end
	return b
end

function LavaSkin.plate(n: number): any
	local b = new()
	-- (1 across, its top flat at 0.5 so that who stands on the server's block stands on it; the cracks are its edges)
	local corners = 9
	local top, rim, low = {}, {}, {}
	local tone = ROCK:Lerp(WORN, 0.2 + hash(n, 30) * 0.6)
	local mid = add(b, V((hash(n, 31) - 0.5) * 0.2, 0.52, (hash(n, 32) - 0.5) * 0.2), tone:Lerp(WORN, 0.3))
	for q = 1, corners do
		local a = (q + (hash(n, q, 33) - 0.5) * 0.4) / corners * pi * 2
		-- (between a circle and the block's own square, so that there's always rock under your feet)
		local sq = 0.5 / math.max(math.abs(cos(a)), math.abs(sin(a)))
		local k = math.min(sq, 0.5 + 0.12 * hash(n, q, 34)) * 0.98
		local dark = tone:Lerp(ROCK, hash(n, q, 35))
		top[q] = add(b, V(cos(a) * k * 0.86, 0.5, sin(a) * k * 0.86), dark)
		rim[q] = add(b, V(cos(a) * k, 0.3 - 0.2 * hash(n, q, 36), sin(a) * k), dark:Lerp(EDGE, 0.2))
		low[q] = add(b, V(cos(a) * k * 1.02, -0.6, sin(a) * k * 1.02), EDGE)
	end
	for q = 1, corners do
		local w = q % corners + 1
		tri(b, mid, top[w], top[q])
		tri(b, top[q], top[w], rim[w])
		tri(b, top[q], rim[w], rim[q])
		tri(b, rim[q], rim[w], low[w])
		tri(b, rim[q], low[w], low[q])
	end
	return b
end

-- strips of it, each hanging a little before or behind its neighbor and ending at its own height
function LavaSkin.fall(w: number, h: number, seed: number): any
	local out = { hot = new(), warm = new(), crust = new() }
	local n = math.max(5, floor(w / 4.5))
	local rows = math.max(4, floor(h / 6))
	-- (a whole curtain of thick strands with a skin that cracks as it goes down; on it rags of dark crust, and thin bright
	-- streams that cool on their way. It was a row of flat red ribbons with the wall between them)
	local strands = {}
	for q = 0, n - 1 do
		table.insert(strands, { q, "warm" })
		if (q + seed) % 3 == 1 then
			table.insert(strands, { q, "hot" })
		elseif (q + seed) % 3 == 0 or hash(q, seed, 40) < 0.2 then
			table.insert(strands, { q, "crust" })
		end
	end
	for _, one in strands do
		local q, kind = one[1], one[2]
		local u = (q + 0.5) / n
		local edge = math.abs(u - 0.5) * 2
		local b = out[kind]
		local wide = w / n * (if kind == "hot" then 0.26 elseif kind == "crust" then 0.72 else 1.6) * (1 - edge * 0.2)
		local deep = (1 - edge * edge) * 2.6 + hash(q, seed, 41) * 1.6 + (if kind == "hot" then 1.5 elseif kind == "crust" then 0.9 else 0)
		local bottom = -h / 2 - 2.5 + (if edge > 0.7 then hash(q, seed, 42) * h * 0.2 else 0)
		local top = h / 2 + 0.8 - edge * 1.4
		local prev: any = nil
		for r = 0, rows do
			local v = r / rows
			local y = top + (bottom - top) * v
			local sway = sin(v * 5 + q * 1.9 + seed) * 0.8
			local bulge = deep + sin(v * 9 + q * 2.3) * 0.5 + v * v * 2.4 - (if r == 0 then 3.4 else 0)
			-- (no strand is cut off straight: each runs out in a point, and the crust is torn)
			local wd = wide * (0.8 + 0.3 * hash(q, r, 43)) * (if r == rows and (edge > 0.7 or kind ~= "warm") then 0.16 else 1)
			if kind == "crust" then
				wd *= math.max(0.06, sin(v * 11 + q * 2.1 + seed))
			elseif kind == "hot" then
				wd *= 0.45 + 0.75 * math.abs(sin(v * 6 + q))
			end
			local x = (u - 0.5) * w + sway
			local tone = if kind == "crust" then ROCK:Lerp(EDGE, hash(q, r, 44) * 0.5) elseif kind == "hot" then LavaSkin.HOT:Lerp(LavaSkin.WARM, v * 0.8) else LavaSkin.HOT:Lerp(LavaSkin.WARM, math.min(1, 0.25 + v * 1.4))
			local a, m, c = add(b, V(x - wd / 2, y, bulge - 0.9), tone), add(b, V(x, y, bulge + 0.4), tone), add(b, V(x + wd / 2, y, bulge - 0.9), tone)
			if prev then
				tri(b, prev[1], a, m)
				tri(b, prev[1], m, prev[2])
				tri(b, prev[2], m, c)
				tri(b, prev[2], c, prev[3])
			end
			prev = { a, m, c }
		end
	end
	return out
end

function LavaSkin.vein(points: { any }): any
	local out = { hot = new(), warm = new(), crust = new() }
	local prev: any = nil
	for i, q in points do
		local p, w = q[1], q[2]
		local a, c = points[math.max(1, i - 1)][1], points[math.min(#points, i + 1)][1]
		local go = V(c.X - a.X, 0, c.Z - a.Z)
		go = if go.Magnitude > 1e-3 then go.Unit else V(0, 0, 1)
		local side = V(-go.Z, 0, go.X)
		local j = hash(p.X, p.Z, 50)
		w *= 0.8 + 0.45 * j
		-- (banks of its own crust, the flow between them, and a thin bright line in the middle of it)
		local lift = V(0, 1, 0)
		local wander = (hash(p.Z, p.X, 51) - 0.5) * w * 0.3
		local row = {
			c1 = add(out.crust, p - side * (w * 1.15) - lift * 9, ROCK), c2 = add(out.crust, p - side * (w * 0.72) + lift * (1.7 + j), WORN), c3 = add(out.crust, p - side * (w * 0.42) + lift * 0.5, EDGE),
			d3 = add(out.crust, p + side * (w * 0.42) + lift * 0.5, EDGE), d2 = add(out.crust, p + side * (w * 0.74) + lift * (2.3 - j), WORN), d1 = add(out.crust, p + side * (w * 1.15) - lift * 9, ROCK),
			w1 = add(out.warm, p - side * (w * 0.5) + lift * 0.7, LavaSkin.WARM), w2 = add(out.warm, p + side * (w * 0.5) + lift * 0.7, LavaSkin.WARM),
			h1 = add(out.hot, p + side * (wander - w * 0.13) + lift * 0.95, LavaSkin.HOT), h2 = add(out.hot, p + side * (wander + w * 0.13) + lift * 0.95, LavaSkin.HOT),
		}
		if prev then
			local function quad(b: any, l: string, r: string)
				-- (seen from above, and from in front down a steep face)
				tri(b, prev[l], prev[r], row[r])
				tri(b, prev[l], row[r], row[l])
			end
			quad(out.crust, "c1", "c2")
			quad(out.crust, "c2", "c3")
			quad(out.crust, "d3", "d2")
			quad(out.crust, "d2", "d1")
			quad(out.warm, "w1", "w2")
			if j < 0.82 then
				quad(out.hot, "h1", "h2")
			end
		end
		prev = row
	end
	return out
end

-- ── the Glasswood ──
LavaSkin.TREES, LavaSkin.PUFFS = 5, 4
local CHAR, SOOT, EMBER = Color3.fromRGB(62, 54, 56), Color3.fromRGB(34, 31, 36), Color3.fromRGB(214, 78, 34) -- art: burnt wood, its cracks, what still glows in it
local GLASS = { Color3.fromRGB(150, 204, 206), Color3.fromRGB(232, 164, 108), Color3.fromRGB(116, 168, 158), Color3.fromRGB(206, 222, 228) } -- art: melted sand and leaves
local function limb(b: any, from: Vector3, to: Vector3, r0: number, r1: number, seed: number, ember: boolean?)
	local along = (to - from).Unit
	local side = along:Cross(if math.abs(along.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)).Unit
	local up = side:Cross(along)
	local n = 5
	local a, c = {}, {}
	for q = 0, n - 1 do
		local w = q / n * pi * 2
		local o = side * cos(w) + up * sin(w)
		local dark = (if q % 2 == 0 then CHAR else SOOT):Lerp(SOOT, hash(seed, q, 60) * 0.5)
		a[q] = add(b, from + o * r0 * (0.85 + 0.3 * hash(seed, q, 61)), if ember and q == 1 then dark:Lerp(EMBER, 0.8) else dark)
		c[q] = add(b, to + o * r1 * (0.85 + 0.3 * hash(seed, q, 62)), dark)
	end
	local tip = add(b, to + along * r1, SOOT)
	for q = 0, n - 1 do
		local w = (q + 1) % n
		tri(b, a[q], c[q], c[w])
		tri(b, a[q], c[w], a[w])
		tri(b, c[q], tip, c[w])
	end
end
-- a shard: a thin leaf of glass hanging by its point, one edge pale
local function shard(b: any, at: Vector3, size: number, seed: number)
	local tone = GLASS[1 + floor(hash(seed, 70) * 4) % 4]
	local a = hash(seed, 71) * pi * 2
	local out, side = V(cos(a), 0, sin(a)), V(-sin(a), 0, cos(a))
	local w, h = size * (0.3 + 0.25 * hash(seed, 72)), size
	local lean = out * (hash(seed, 73) - 0.3) * h * 0.5
	local p = { at, at - V(0, h * 0.4, 0) + side * w + lean * 0.4, at - V(0, h, 0) + lean, at - V(0, h * 0.55, 0) - side * w * 0.8 + lean * 0.5 }
	for face = -1, 1, 2 do
		local ids = {}
		for q = 1, 4 do
			ids[q] = add(b, p[q] + out * face * 0.004, if q == 2 then tone:Lerp(Color3.new(1, 1, 1), 0.5) else tone)
		end
		if face == 1 then
			tri(b, ids[1], ids[2], ids[3])
			tri(b, ids[1], ids[3], ids[4])
		else
			tri(b, ids[1], ids[3], ids[2])
			tri(b, ids[1], ids[4], ids[3])
		end
	end
end
function LavaSkin.tree(n: number): any
	local out = { char = new(), glass = new() }
	local b = out.char
	local p, r = V(0, -0.03, 0), 0.052
	local lean = V(hash(n, 80) - 0.5, 0, hash(n, 81) - 0.5) * 0.1
	local spine = { p }
	for k = 1, 4 do
		-- (straight as far up as a Hunter reaches: the server's trunk is)
		local q = p + V(0, 0.2, 0) + (if k == 1 then V(0, 0, 0) else lean + V(hash(n, k, 82) - 0.5, 0, hash(n, k, 83) - 0.5) * 0.07)
		limb(b, p, q, r, r * 0.78, n * 10 + k, k <= 2)
		p, r = q, r * 0.78
		table.insert(spine, p)
	end
	-- (roots)
	for k = 0, 2 do
		local a = k * 2.1 + n
		limb(b, V(cos(a) * 0.1, -0.03, sin(a) * 0.1), V(0, 0.08, 0), 0.02, 0.03, n * 50 + k)
	end
	local seed = n * 100
	for k = 2, 5 do
		for q = 0, 1 do
			seed += 1
			local a = k * 1.9 + q * 2.7 + n * 1.3 + hash(seed, 84)
			local long = (0.3 - (k - 2) * 0.055) * (0.75 + 0.5 * hash(seed, 85))
			local from = spine[k]
			local mid = from + V(cos(a), 0.32, sin(a)) * long * 0.6
			local to = mid + V(cos(a + 0.4), 0.5 - hash(seed, 86) * 0.7, sin(a + 0.4)) * long * 0.5
			limb(b, from, mid, 0.024 - k * 0.002, 0.014, seed)
			limb(b, mid, to, 0.014, 0.006, seed + 40)
			-- (the glass hangs from the outer half of every branch)
			for h = 1, 4 do
				local u = h / 4
				local at = if u < 0.5 then from:Lerp(mid, 0.55 + u) else mid:Lerp(to, u)
				shard(out.glass, at, 0.06 + 0.1 * hash(seed, h, 87), seed * 7 + h)
			end
		end
	end
	return out
end

-- ── the ash over the crater ──
local ASHTOP, ASHMID, ASHLIT, ASHHOT = Color3.fromRGB(74, 70, 86), Color3.fromRGB(44, 40, 52), Color3.fromRGB(112, 54, 46), Color3.fromRGB(255, 142, 62) -- art: ash cloud, from its top down to the fire
function LavaSkin.puff(n: number): any
	local b = new()
	local rows, cols = 7, 10
	local ids: any = {}
	local lumps = {}
	for q = 1, 9 do
		local y = hash(n, q, 90) * 1.7 - 0.75
		local a = hash(n, q, 91) * pi * 2
		local f = math.sqrt(math.max(0, 1 - y * y))
		table.insert(lumps, { V(cos(a) * f, y, sin(a) * f).Unit, 0.55 + 0.4 * hash(n, q, 92) })
	end
	for r = 0, rows do
		ids[r] = {}
		local p = pi * r / rows
		for c = 0, cols - 1 do
			local a = (c + (r % 2) * 0.5) / cols * pi * 2
			local d = V(sin(p) * cos(a), cos(p), sin(p) * sin(a))
			local out = 0
			for _, l in lumps do
				-- (round lumps with creases between them, as smoke has when it boils up)
				out = math.max(out, l[2] - (1 - d:Dot(l[1])) * 1.5)
			end
			local k = 0.72 + 0.34 * math.max(0, out)
			local h = d.Y * 0.5 + 0.5
			local tone = if h > 0.5 then ASHMID:Lerp(ASHTOP, (h - 0.5) * 2) elseif h > 0.16 then ASHLIT:Lerp(ASHMID, (h - 0.16) / 0.34) else ASHHOT:Lerp(ASHLIT, h / 0.16)
			ids[r][c] = add(b, d * k * 0.5, tone:Lerp(ASHMID, math.clamp(0.35 - out * 0.4, 0, 0.4)))
		end
	end
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local w = (c + 1) % cols
			local a, d, e, f = ids[r][c], ids[r][w], ids[r + 1][c], ids[r + 1][w]
			if r % 2 == 0 then
				tri(b, a, f, e)
				tri(b, a, d, f)
			else
				tri(b, a, d, e)
				tri(b, d, f, e)
			end
		end
	end
	return b
end

return LavaSkin
