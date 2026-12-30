--[[
	THE SHATTERED SKY'S SHAPES (BitLeveling, shared, pure): every mesh the client lays there, as lists of corners and
	faces. Nothing here touches the game: client/SkyWorld turns them into meshes.

		a shape = { pos = { Vector3 }, col = { Color3 }, tri = { a, b, c, ... }, nrm = { Vector3 }? }   (no nrm: every face flat)

		Look.piece(name, region?, rest?) -> { { n, up, at, body = shape, light = shape? } }
			a piece of the kit (Hunter/SkyKit01...), its joints one by one; an island wears its region's colors
		Look.turf(I, region, rest?)   what grows on an island's flat face: color, and paths where the roads begin
		Look.rim(I)                   what hangs over its edge: grass, roots, loose rocks (or clinker, icicles, vines)
		Look.arrow(c) Look.ring(c, r) a sign flat on the ground; the ring over the stone a leap would take you to
		Look.tufts(region, n)         a patch of grass, shards or petals, for near by
		Look.woods(I)                 what stands on an island, from far away: every tree and wall in its place, a few faces each
		Look.cloud(n)                 the banks of cloud far under it all
]]
local Land = require(script.Parent:WaitForChild("SkyLand")) :: any
local Look = {}

local V = Vector3.new
local floor, abs, min, max, sin, cos, sqrt, pi = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.sqrt, math.pi
local hash = Land.hash
local rgb = Color3.fromRGB

-- art: what each region's islands wear. top: the walking face; accent: the turf over the edge; body, ink: the rock
-- under it; brass: the band in the rock; bone: the points on the rim
Look.PAINT = {
	low = { top = rgb(104, 196, 104), top2 = rgb(150, 220, 112), path = rgb(222, 208, 140), accent = rgb(86, 178, 98), body = rgb(34, 112, 98), ink = rgb(20, 44, 66), brass = rgb(255, 170, 66), bone = rgb(250, 240, 208), mat = "Grass" },
	cinder = { top = rgb(104, 62, 74), top2 = rgb(134, 74, 74), path = rgb(196, 112, 74), accent = rgb(222, 92, 48), body = rgb(84, 42, 58), ink = rgb(34, 26, 46), brass = rgb(255, 150, 54), bone = rgb(244, 196, 152), mat = "Basalt" },
	reef = { top = rgb(60, 204, 212), top2 = rgb(150, 232, 230), path = rgb(240, 248, 250), accent = rgb(70, 190, 208), body = rgb(48, 88, 168), ink = rgb(26, 36, 76), brass = rgb(250, 126, 128), bone = rgb(238, 247, 252), mat = "Sand" },
	fruit = { top = rgb(140, 92, 170), top2 = rgb(214, 104, 164), path = rgb(244, 190, 212), accent = rgb(222, 82, 150), body = rgb(86, 52, 124), ink = rgb(36, 26, 62), brass = rgb(246, 164, 74), bone = rgb(244, 220, 226), mat = "LeafyGrass" },
	frost = { top = rgb(240, 248, 255), top2 = rgb(200, 226, 250), path = rgb(150, 196, 240), accent = rgb(128, 206, 246), body = rgb(52, 108, 184), ink = rgb(24, 46, 94), brass = rgb(196, 220, 246), bone = rgb(250, 253, 255), mat = "Snow" },
	sun = { top = rgb(252, 242, 212), top2 = rgb(240, 222, 178), path = rgb(228, 178, 84), accent = rgb(220, 58, 76), body = rgb(92, 66, 128), ink = rgb(26, 36, 62), brass = rgb(244, 192, 82), bone = rgb(255, 248, 226), mat = "Limestone" },
} :: { [string]: any }
local ISLE = { sod80 = true, basin240 = true, lagoon480 = true, mesa900 = true }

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

-- ── the kit ───────────────────────────────────────────────────────────────────
local byte = string.byte
local function num(s: string, i: number): number
	local a, b = byte(s, i * 2 - 1, i * 2)
	return (a - (if a > 92 then 36 else 35)) * 90 + b - (if b > 92 then 36 else 35)
end
local function raw(name: string): any
	for i = 1, 20 do
		local at = script.Parent:FindFirstChild(string.format("SkyKit%02d", i))
		if not at then
			return nil
		end
		local d = (require(at) :: any)[name]
		if d then
			return d
		end
	end
	return nil
end
function Look.has(name: string): boolean
	return raw(name) ~= nil
end
local SLOTS = { "ink", "body", "accent", "brass", "bone", "light" }
function Look.piece(name: string, region: string?, rest: (() -> ())?): { any }
	local d = raw(name)
	local out = {}
	if not d then
		return out
	end
	local isle = ISLE[name] == true
	local own = if isle then Look.PAINT[region or "low"] else nil
	local high = if isle then ({ sod80 = 40, basin240 = 120, lagoon480 = 240, mesa900 = 450 } :: any)[name] else 1e9
	for _, q in ipairs(d) do
		local lo, hi = q.lo, q.hi
		local ex, ey, ez = (hi[1] - lo[1]) / 4095, (hi[2] - lo[2]) / 4095, (hi[3] - lo[3]) / 4095
		local pos = {}
		for i = 1, #q.pos / 6 do
			pos[i] = V(lo[1] + num(q.pos, i * 3 - 2) * ex, lo[2] + num(q.pos, i * 3 - 1) * ey, lo[3] + num(q.pos, i * 3) * ez)
			if rest and i % 300 == 0 then
				rest()
			end
		end
		local body, light = new(), new()
		for _, slot in SLOTS do
			local f = q.f[slot]
			if f then
				local m = if slot == "light" then light else body
				local p = d.paint[slot]
				local c = if own and own[slot] then own[slot] else rgb(p[1], p[2], p[3])
				local seen, top = {}, {}
				for i = 1, #f / 2, 3 do
					local a, b, e = num(f, i) + 1, num(f, i + 1) + 1, num(f, i + 2) + 1
					-- (an island's flat face has a color of its own, whichever of the kit's it came in)
					local flat = isle and abs(pos[a].Y - high) < 0.1 and abs(pos[b].Y - high) < 0.1 and abs(pos[e].Y - high) < 0.1
					local at = if flat then top else seen
					for _, v in { a, b, e } do
						if not at[v] then
							at[v] = add(m, pos[v], if flat and own then own.top else c)
						end
					end
					face(m, at[a], at[b], at[e])
					if rest and i % 900 == 1 then
						rest()
					end
				end
			end
		end
		table.insert(out, { n = q.n, up = q.up, at = V(q.at[1], q.at[2], q.at[3]), body = body, light = if #light.tri > 0 then light else nil })
	end
	return out
end

-- ── what grows on an island ───────────────────────────────────────────────────
local function roll(x: number, z: number, scale: number, s: number): number
	local a, b = x / scale, z / scale
	return (sin(a * 1.7 + s) * cos(b * 1.3 - s * 0.7) + sin(a * 0.9 - b * 1.9 + s * 1.3) * 0.6 + sin(b * 3.1 + a * 0.5 + s * 2.1) * 0.35) / 1.95
end
Look.roll = roll
-- its face, in rings from the middle to the rim, just over the model's own: softly colored, worn where people ride
function Look.turf(I: any, rest: (() -> ())?): any
	local P = Look.PAINT[I.region]
	local m = new(true)
	local up = V(0, 1, 0)
	local around = #I.rim * (if I.w >= 480 then 4 elseif I.w >= 240 then 4 else 3)
	local rings = if I.w >= 900 then 16 elseif I.w >= 480 then 13 elseif I.w >= 240 then 8 else 4
	local L = Land.lanes(I)
	local function rimAt(k: number): (number, number)
		local n = #I.rim
		local q = k / around * n
		local i = floor(q)
		local a, b, t = I.rim[i % n + 1], I.rim[(i + 1) % n + 1], q - i
		return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
	end
	local rubs = min(I.w * 0.05, 13) + 4
	local function tint(x: number, z: number, out: number): Color3
		local k = 0.5 + 0.5 * roll(x, z, 38, I.n) + 0.3 * roll(x, z, 13, I.n + 3)
		local c = P.top:Lerp(P.top2, math.clamp(k, 0, 1) * 0.75)
		local d = Land.offLane(I, x, z, L) + roll(x, z, 17, 5) * 5
		local w = math.clamp(1 - (d - rubs * 0.35) / (rubs * 0.5), 0, 1)
		if I.id == "I01" then -- (the yard of the camp is trodden bare)
			local q = Land.QUAY.yard
			w = max(w, math.clamp(1.5 - sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2) / q.r - roll(x, z, 14, 2) * 0.2, 0, 1))
		end
		c = c:Lerp(P.path, w * 0.6)
		return c:Lerp(P.accent, math.clamp((out - 0.9) / 0.1, 0, 1) * 0.55)
	end
	local mid = add(m, V(0, 0, 0), tint(0, 0, 0), up)
	local rows = {}
	for r = 1, rings do
		rows[r] = {}
		local t = (r / rings) ^ 0.86
		for k = 0, around - 1 do
			local x, z = rimAt(k)
			rows[r][k] = add(m, V(x * t, 0, z * t), tint(x * t, z * t, t), up)
		end
		if rest then
			rest()
		end
	end
	for k = 0, around - 1 do
		local n = (k + 1) % around
		face(m, mid, rows[1][n], rows[1][k])
		for r = 2, rings do
			face(m, rows[r - 1][k], rows[r - 1][n], rows[r][k])
			face(m, rows[r - 1][n], rows[r][n], rows[r][k])
		end
	end
	return m
end

-- a patch of what stands on the ground, 14 studs across: blades of grass, slivers of coal, salt, petals, snow
function Look.tufts(region: string, n: number): any
	local P = Look.PAINT[region]
	local m = new()
	local tall = if region == "low" then 2.6 elseif region == "fruit" then 1.7 elseif region == "sun" then 0.9 else 1.5
	local wide = if region == "low" or region == "fruit" then 0.34 else 0.55
	for q = 1, 26 do
		local a, d = hash(n, q, 1) * 2 * pi, sqrt(hash(n, q, 2)) * 7
		local x, z = cos(a) * d, sin(a) * d
		local h = tall * (0.55 + 0.75 * hash(n, q, 3)) * (1 - d / 16)
		local turn = hash(n, q, 4) * pi
		local sx, sz = cos(turn) * wide, sin(turn) * wide
		local lx, lz = (hash(n, q, 5) - 0.3) * h * 0.5, (hash(n, q, 6) - 0.5) * h * 0.5
		local low_, tip = P.accent:Lerp(P.top, 0.4), P.top2:Lerp(P.bone, 0.15 + 0.3 * hash(n, q, 7))
		local i = add(m, V(x - sx, -0.1, z - sz), low_)
		add(m, V(x + sx, -0.1, z + sz), low_)
		add(m, V(x + lx, h, z + lz), tip)
		face(m, i, i + 1, i + 2)
		face(m, i, i + 2, i + 1)
	end
	-- (and a few flowers, or what this region has in their place)
	for q = 1, if n % 3 == 0 then 5 else 0 do
		local a, d = hash(n, q, 11) * 2 * pi, sqrt(hash(n, q, 12)) * 6.4
		local at, h, r = V(cos(a) * d, 0, sin(a) * d), tall * (0.7 + 0.5 * hash(n, q, 13)), 0.42
		local c = if q % 2 == 0 then P.brass else P.bone
		local i = add(m, at + V(0, h + r * 0.5, 0), c)
		for k = 0, 3 do
			local b = k / 4 * 2 * pi + q
			add(m, at + V(cos(b) * r, h, sin(b) * r), c)
		end
		for k = 1, 4 do
			face(m, i, i + k % 4 + 1, i + k)
			face(m, i, i + k, i + k % 4 + 1)
		end
	end
	return m
end

-- ── what hangs over its edge ──────────────────────────────────────────────────
-- art: what hangs there: grass over the edge, long roots, stones that came loose
local HANGS = { low = { "accent", "path", "body" }, cinder = { "accent", "brass", "ink" }, reef = { "bone", "accent", "body" }, fruit = { "accent", "brass", "body" }, frost = { "bone", "accent", "body" }, sun = { "accent", "brass", "bone" } }
function Look.rim(I: any, rest: (() -> ())?): any
	local P = Look.PAINT[I.region]
	local H = HANGS[I.region]
	local m = new()
	local n = #I.rim
	local big = if I.w >= 480 then 1.5 elseif I.w >= 240 then 1.15 else 0.8
	local at, q = 0, 0
	for k = 1, n do
		local a, b = I.rim[k], I.rim[k % n + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local long = sqrt(dx * dx + dz * dz)
		local ux, uz = dx / long, dz / long
		local ox, oz = uz, -ux
		if ox * a[1] + oz * a[2] < 0 then
			ox, oz = -ox, -oz
		end
		while at < long do
			q += 1
			local r1, r2, r3 = hash(I.n, q, 21), hash(I.n, q, 22), hash(I.n, q, 23)
			local x, z = a[1] + ux * at, a[2] + uz * at
			-- three blades of what grows on top, bent over the edge
			local c1, c2 = P[H[1]], P[H[1]]:Lerp(P.top2, 0.6)
			for j = -1, 1 do
				local w = (1.3 + r1) * big
				local s = j * 1.9 * big
				local out = (1.2 + 1.4 * hash(q, j, I.n)) * big
				local down = -(2.4 + 5.5 * hash(q, j, I.n + 5)) * big
				local i = add(m, V(x + ux * (s - w) - ox * 1.2, 0.35, z + uz * (s - w) - oz * 1.2), c2)
				add(m, V(x + ux * (s + w) - ox * 1.2, 0.35, z + uz * (s + w) - oz * 1.2), c2)
				add(m, V(x + ux * (s + w * 0.7) + ox * out, -0.8 * big, z + uz * (s + w * 0.7) + oz * out), c1)
				add(m, V(x + ux * (s - w * 0.7) + ox * out, -0.8 * big, z + uz * (s - w * 0.7) + oz * out), c1)
				add(m, V(x + ux * s + ox * out * 1.05, down, z + uz * s + oz * out * 1.05), c1:Lerp(P.body, 0.5))
				local up = V(ux, 0, uz):Cross(V(ox, 0, oz)).Y
				if up < 0 then
					face(m, i, i + 1, i + 2)
					face(m, i, i + 2, i + 3)
					face(m, i + 3, i + 2, i + 4)
				else
					face(m, i, i + 2, i + 1)
					face(m, i, i + 3, i + 2)
					face(m, i + 3, i + 4, i + 2)
				end
			end
			-- a long root (a vine, an icicle), in three bends
			if r2 < 0.42 then
				local c = P[H[2]]:Lerp(P.ink, 0.25)
				local len = (9 + 20 * r3) * big
				local wide = (0.55 + 0.5 * r1) * big
				local before: { number }? = nil
				for s = 0, 3 do
					local t = s / 3
					local y = -1.5 - len * t
					local lean = 0.6 + sin(t * 2.6 + r1 * 6) * 1.3 * big
					local rr = wide * (1 - t * 0.92)
					local px, pz = x + ox * lean + ux * sin(t * 3 + r3 * 6) * 1.2, z + oz * lean + uz * sin(t * 3 + r3 * 6) * 1.2
					local ring = {}
					for h = 1, 3 do
						local g_ = h / 3 * 2 * pi
						ring[h] = add(m, V(px + cos(g_) * rr, y, pz + sin(g_) * rr), c:Lerp(P[H[2]], 1 - t))
					end
					if before then
						for h = 1, 3 do
							local e = h % 3 + 1
							face(m, before[h], before[e], ring[h])
							face(m, before[e], ring[e], ring[h])
						end
					end
					before = ring
				end
			elseif r2 > 0.8 then
				-- (a rock half out of the edge)
				local s = (2.2 + 2.8 * r3) * big
				local p = V(x + ox * s * 0.25, -s * 0.9, z + oz * s * 0.25)
				local c, lit = P[H[3]], P[H[3]]:Lerp(P.bone, 0.35)
				local tip, low = add(m, p + V(0, s * 0.8, 0), lit), add(m, p - V(0, s * 1.5, 0), c)
				local ring = {}
				for h = 1, 5 do
					local g_ = h / 5 * 2 * pi + r1
					ring[h] = add(m, p + V(cos(g_) * s, (hash(q, h, 3) - 0.5) * s * 0.5, sin(g_) * s), if h % 2 == 0 then lit else c)
				end
				for h = 1, 5 do
					local e = h % 5 + 1
					face(m, tip, ring[e], ring[h])
					face(m, low, ring[h], ring[e])
				end
			end
			at += (7 + 4 * r1) * big
			if rest and q % 12 == 0 then
				rest()
			end
		end
		at -= long
	end
	return m
end

-- ── signs ─────────────────────────────────────────────────────────────────────
function Look.arrow(c: Color3): any
	local m = new()
	-- (two bars that meet in a point ahead, -Z)
	for s = -1, 1, 2 do
		local i = add(m, V(0, 0, -2.4), c)
		add(m, V(0, 0, -0.9), c)
		add(m, V(s * 2.6, 0, 1.7), c)
		add(m, V(s * 2.6, 0, 0.2), c)
		if s > 0 then
			face(m, i, i + 1, i + 2)
			face(m, i, i + 2, i + 3)
		else
			face(m, i, i + 2, i + 1)
			face(m, i, i + 3, i + 2)
		end
	end
	return m
end
-- a pin that points down: over whatever you are to go to
function Look.pin(c: Color3): any
	local m = new()
	local light = c:Lerp(rgb(255, 255, 255), 0.45) -- art: its lit top
	local tip, top = add(m, V(0, -2.6, 0), c), add(m, V(0, 1.1, 0), light)
	local ring_ = {}
	for k = 1, 4 do
		local a = k / 4 * 2 * pi
		ring_[k] = add(m, V(cos(a) * 1.25, 0.2, sin(a) * 1.25), c)
	end
	for k = 1, 4 do
		local e = k % 4 + 1
		face(m, tip, ring_[k], ring_[e])
		face(m, top, ring_[e], ring_[k])
	end
	return m
end
-- ── what is carried ───────────────────────────────────────────────────────────
-- a ring of corners round X, joined to the one before
local function hoop(m: any, x: number, r: number, n: number, c: Color3, before: { number }?, y0: number?): { number }
	local out = {}
	for k = 1, n do
		local a = k / n * 2 * pi
		out[k] = add(m, V(x, (y0 or 0) + cos(a) * r, sin(a) * r), c)
	end
	if before then
		for k = 1, n do
			local e = k % n + 1
			face(m, before[k], out[k], before[e])
			face(m, before[e], out[k], out[e])
			face(m, before[k], before[e], out[k])
			face(m, before[e], out[e], out[k])
		end
	end
	return out
end
-- (art: a rolled blanket with two straps)
function Look.bundle(): any
	local m = new()
	local P = Look.PAINT.low
	local cloth, stripe, strap, core = rgb(74, 128, 214), rgb(240, 228, 196), rgb(122, 78, 48), P.bone -- art: blue wool, pale stripes, leather
	local row: { number }? = nil
	local last = cloth
	for i = 0, 16 do
		local x = -1.6 + i * 0.2
		local band = i == 4 or i == 5 or i == 11 or i == 12
		local c = if band then strap elseif i % 4 == 2 then stripe else cloth
		if c ~= last then
			row = hoop(m, x, if band then 0.92 else 0.84, 10, c, nil)
		else
			row = hoop(m, x, if band then 0.92 else 0.84 - (if i == 0 or i == 16 then 0.12 else 0), 10, c, row)
		end
		last = c
		if i < 16 then
			-- (the next piece starts where this one ends)
			row = hoop(m, x + 0.2, if band then 0.92 else 0.84 - (if i == 15 then 0.12 else 0), 10, c, row)
		end
	end
	for s = -1, 1, 2 do
		-- (the rolled ends)
		local a = hoop(m, s * 1.6, 0.72, 10, cloth, nil)
		local b = hoop(m, s * 1.52, 0.4, 10, core, a)
		local mid = add(m, V(s * 1.62, 0, 0), stripe)
		for k = 1, 10 do
			local e = k % 10 + 1
			face(m, b[k], b[e], mid)
			face(m, b[e], b[k], mid)
		end
	end
	return m
end
local function slab(m: any, lo: Vector3, hi: Vector3, cut: number, c: Color3)
	-- (a box with its corners taken off, eight-sided from the front)
	local pts = { { lo.X + cut, lo.Y }, { hi.X - cut, lo.Y }, { hi.X, lo.Y + cut }, { hi.X, hi.Y - cut }, { hi.X - cut, hi.Y }, { lo.X + cut, hi.Y }, { lo.X, hi.Y - cut }, { lo.X, lo.Y + cut } }
	local f, b = {}, {}
	for k, p in pts do
		f[k], b[k] = add(m, V(p[1], p[2], lo.Z), c), add(m, V(p[1], p[2], hi.Z), c)
	end
	for k = 1, 8 do
		local e = k % 8 + 1
		face(m, f[k], b[k], f[e])
		face(m, f[e], b[k], b[e])
	end
	for k = 2, 7 do
		face(m, f[1], f[k], f[k + 1])
		face(m, b[1], b[k + 1], b[k])
	end
end
-- (art: a brass case with dark bands and a handle)
function Look.case(): any
	local m = new()
	local brass, dark, pale = rgb(236, 176, 84), rgb(66, 48, 66), rgb(255, 232, 170) -- art: brass, iron, a polished plate
	slab(m, V(-1.3, -0.85, -0.5), V(1.3, 0.85, 0.5), 0.22, brass)
	for s = -1, 1, 2 do
		slab(m, V(s * 0.75 - 0.16, -0.9, -0.56), V(s * 0.75 + 0.16, 0.9, 0.56), 0.05, dark)
	end
	slab(m, V(-0.32, -0.28, -0.6), V(0.32, 0.3, -0.48), 0.1, pale)
	slab(m, V(-0.5, 0.85, -0.12), V(-0.32, 1.25, 0.12), 0.04, dark)
	slab(m, V(0.32, 0.85, -0.12), V(0.5, 1.25, 0.12), 0.04, dark)
	slab(m, V(-0.5, 1.15, -0.12), V(0.5, 1.34, 0.12), 0.06, dark)
	return m
end
-- (art: a square frame with a dial in it)
function Look.frame(): any
	local m = new()
	local brass, cold, dark = rgb(236, 176, 84), rgb(150, 214, 255), rgb(52, 60, 86) -- art: brass, frost on it, iron
	for s = -1, 1, 2 do
		slab(m, V(-1.4, s * 1.2 - 0.17, -0.17), V(1.4, s * 1.2 + 0.17, 0.17), 0.07, brass)
		slab(m, V(s * 1.2 - 0.17, -1.2, -0.15), V(s * 1.2 + 0.17, 1.2, 0.15), 0.07, brass)
	end
	-- the dial: two rings seen from the front
	local n = 16
	for _, z in { -0.12, 0.12 } do
		for k = 0, n - 1 do
			local a, e = k / n * 2 * pi, (k + 1) / n * 2 * pi
			local i = add(m, V(cos(a) * 0.95, sin(a) * 0.95, z), cold)
			add(m, V(cos(e) * 0.95, sin(e) * 0.95, z), cold)
			add(m, V(cos(e) * 0.7, sin(e) * 0.7, z), dark)
			add(m, V(cos(a) * 0.7, sin(a) * 0.7, z), dark)
			face(m, i, i + 1, i + 2)
			face(m, i, i + 2, i + 3)
			face(m, i, i + 2, i + 1)
			face(m, i, i + 3, i + 2)
		end
	end
	slab(m, V(-0.08, -0.1, -0.2), V(0.08, 0.8, -0.14), 0.03, brass)
	return m
end

-- a light that stands over a place: thin at the foot, and it goes up and up
function Look.beam(c: Color3, r: number, high: number): any
	local m = new()
	local n = 6
	for h = 0, 1 do
		for k = 0, n - 1 do
			local a = k / n * 2 * pi
			local q = if h == 0 then r else r * 0.25
			add(m, V(cos(a) * q, h * high, sin(a) * q), c)
		end
	end
	for k = 0, n - 1 do
		local e = (k + 1) % n
		face(m, k + 1, k + n + 1, e + 1)
		face(m, e + 1, k + n + 1, e + n + 1)
	end
	return m
end
function Look.ring(c: Color3, r: number): any
	local m = new()
	local n = 40
	for k = 0, n - 1 do
		local a = k / n * 2 * pi
		-- (cut in four, so you see it turn)
		local d = if k % 10 < 2 then 0.05 else 1
		add(m, V(cos(a) * r, 0, sin(a) * r), c)
		add(m, V(cos(a) * (r - 1.1 * d), 0, sin(a) * (r - 1.1 * d)), c)
	end
	for k = 0, n - 1 do
		local i, e = k * 2 + 1, (k + 1) % n * 2 + 1
		face(m, i, i + 1, e)
		face(m, e, i + 1, e + 1)
		face(m, i, e, i + 1)
		face(m, e, e + 1, i + 1)
	end
	return m
end

-- ── what stands on it, from far away ──────────────────────────────────────────
local function gem(m: any, at: Vector3, r: Vector3, c: Color3, lit: Color3)
	local top = add(m, at + V(0, r.Y, 0), lit)
	local ring = {}
	for k = 1, 4 do
		local a = k / 4 * 2 * pi + at.X
		ring[k] = add(m, at + V(cos(a) * r.X, 0, sin(a) * r.Z), c)
	end
	local low = add(m, at - V(0, r.Y * 0.7, 0), c)
	for k = 1, 4 do
		local e = k % 4 + 1
		face(m, top, ring[e], ring[k])
		face(m, low, ring[k], ring[e])
	end
end
local function block(m: any, at: Vector3, turn: number, size: Vector3, c: Color3, lit: Color3)
	local s, k = sin(turn), cos(turn)
	local function p(x: number, y: number, z: number): Vector3
		x, z = x * size.X / 2, z * size.Z / 2
		return at + V(x * k + z * s, y * size.Y, z * k - x * s)
	end
	local a = { p(-1, 0, -1), p(1, 0, -1), p(1, 0, 1), p(-1, 0, 1) }
	local b = { p(-1, 1, -1), p(1, 1, -1), p(1, 1, 1), p(-1, 1, 1) }
	for i = 1, 4 do
		local e = i % 4 + 1
		local q = { add(m, a[i], c), add(m, a[e], c), add(m, b[e], lit), add(m, b[i], lit) }
		face(m, q[1], q[3], q[2])
		face(m, q[1], q[4], q[3])
	end
	local q = { add(m, b[1], lit), add(m, b[2], lit), add(m, b[3], lit), add(m, b[4], lit) }
	face(m, q[1], q[3], q[2])
	face(m, q[1], q[4], q[3])
end
function Look.woods(I: any): any
	local P = Look.PAINT[I.region]
	local m = new()
	for _, t in Land.things(I.id) do
		local at, s = V(t.x, t.y, t.z), t.s
		if t.k == "leanwood" or t.k == "ribbonplum" then
			block(m, at, t.turn, V(2.4, 13, 2.4) * s, P.ink, P.ink)
			gem(m, at + V(0, 16 * s, 0), V(10, 7, 10) * s, P.accent, P.accent:Lerp(P.top2, 0.5))
		elseif t.k == "rimepine" then
			gem(m, at + V(0, 9 * s, 0), V(7, 15, 7) * s, P.body, P.top)
		elseif t.k == "charwall" or t.k == "icewall" then
			block(m, at, t.turn, V(29, 21, 9) * s, P.body, P.accent)
		elseif t.k == "saltarch" or t.k == "dawnarch" then
			local w = if t.k == "dawnarch" then 15 else 9.4
			local side = V(cos(t.turn), 0, -sin(t.turn)) * w * s
			block(m, at + side, t.turn, V(5, w * 1.9, 5) * s, P.bone, P.top)
			block(m, at - side, t.turn, V(5, w * 1.9, 5) * s, P.bone, P.top)
			block(m, at + V(0, w * 1.7, 0) * s, t.turn, V(w * 2.4, 4, 5) * s, P.brass, P.brass)
		elseif t.k == "beacon" then
			block(m, at, t.turn, V(3, 13, 3) * s, P.ink, P.brass)
		elseif t.k == "skybell" or t.k == "wellruin" then
			block(m, at, t.turn, V(17, 5, 15) * s, P.bone, P.brass)
		end
	end
	return m
end

-- ── far under it ──────────────────────────────────────────────────────────────
local function ball(m: any, at: Vector3, n: number, rows: number, out: (Vector3) -> (Vector3, Color3))
	local ids = {}
	for r = 0, rows do
		ids[r] = {}
		local a = r / rows * pi
		for k = 0, n - 1 do
			local b = k / n * 2 * pi
			local d = V(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			local p, c = out(d)
			ids[r][k] = add(m, at + p, c, d)
		end
	end
	for r = 0, rows - 1 do
		for k = 0, n - 1 do
			local e = (k + 1) % n
			if r > 0 then
				face(m, ids[r][k], ids[r][e], ids[r + 1][k])
			end
			if r < rows - 1 then
				face(m, ids[r][e], ids[r + 1][e], ids[r + 1][k])
			end
		end
	end
end
-- a long bank of cloud, about 300 studs, flat under
function Look.cloud(n: number): any
	local m = new(true)
	local W1, W2 = rgb(255, 255, 255), rgb(158, 190, 238) -- art: cloud, and its blue shade
	for q = 1, 6 do
		local at = V((q - 3.5) * 46 + hash(n, q, 1) * 22, hash(n, q, 2) * 10, (hash(n, q, 3) - 0.5) * 70)
		local r = 40 + hash(n, q, 4) * 34 - abs(q - 3.5) * 7
		ball(m, at, 11, 6, function(d)
			local k = 0.9 + hash(floor(d.X * 3 + 3.5) + n, floor(d.Z * 3 + 3.5), q) * 0.2
			return V(d.X * r * k, (if d.Y < 0 then d.Y * 0.22 else d.Y * 0.55) * r * k, d.Z * r * k), W2:Lerp(W1, math.clamp(d.Y * 0.8 + 0.4, 0, 1))
		end)
	end
	return m
end

return Look
