--!native
--!optimize 2
--[[
	THE MOUNTAIN (film "volcano"): its form as plain sums, the paths water and lava find down its side, and
	the shapes only this film has. The sea lies at y = 0, the Hunter's rock at (0, 0, 0), the mountain at C;
	an angle of 0 on it looks at the Hunter.
		Mount.up(a, r) -> y            how high the side stands above the sea
		Mount.at(a, r) -> Vector3
		Mount.path(a, from, to) -> path     Mount.along(path, s) -> point, direction, out of the rock
		Mount.shapes(Shapes)           adds the film's shapes to the common ones
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local E = F.ease
local V, C3 = Vector3.new, Color3.new
local sin, cos, floor, abs, min, max, pi, clamp, sqrt, noise = math.sin, math.cos, math.floor, math.abs, math.min, math.max, math.pi, math.clamp, math.sqrt, math.noise
local h, hs, hv = F.h, F.hs, F.hv
local Mount: any = { C = V(0, 0, -560), RIM = 58, SHORE = 372, H = 470 }
local C, RIM, SHORE, H = Mount.C, Mount.RIM, Mount.SHORE, Mount.H

local function ridged(x: number, y: number, z: number): number
	return 1 - min(1, abs(noise(x, y, z)) * 2.5)
end
-- the rim is broken: lowest where it looks at the Hunter, that is where the lava comes over first
local function rim(a: number): number
	return H * (1 + 0.085 * noise(a * 1.9, 0.5, 2) + 0.05 * noise(a * 5.3, 0.5, 9)) - 52 * math.exp(-((a - 0.06) / 0.2) ^ 2)
end
function Mount.up(a: number, r: number): number
	if r < RIM then
		return rim(a) - 86 * (1 - (r / RIM) ^ 1.7)
	end
	local u = (r - RIM) / (SHORE - RIM)
	local s = clamp(u, 0, 1)
	local base = if u < 1 then rim(a) * (1 - u) ^ 1.3 else (1 - u) * 230
	-- the ribs wander as they come down
	local w = a + 0.11 * noise(r * 0.011, a * 1.7, 3) + 0.05 * noise(r * 0.031, a * 4, 8)
	local cx, cz = cos(w), sin(w)
	local big = ridged(cx * 2.4, cz * 2.4, 1.7 + r * 0.0012)
	local fine = ridged(cx * 6.3, cz * 6.3, 5.2 + r * 0.003)
	local k = sin(pi * min(1, s * 0.9 + 0.05)) ^ 0.6
	local y = base + (big - 0.42) * 104 * k + (fine - 0.5) * 40 * k
	-- in layers: a ledge, then a wall
	local step = 31
	local off = noise(w * 3.1, 2.2, 1) * 1.1 + noise(w * 9, 7.2, 1) * 0.5
	local q = y / step + off
	local f = q - floor(q)
	y = y + ((floor(q) + E.io((f - 0.34) / 0.62) - off) * step - y) * 0.66 * min(1, s * 8)
	return y + 8 * noise(cx * r * 0.05, y * 0.03, cz * r * 0.05)
end
function Mount.at(a: number, r: number): Vector3
	return C + V(sin(a) * r, Mount.up(a, r), cos(a) * r)
end
-- the way down from angle a: always to the lower side
function Mount.path(a: number, from: number, to: number): any
	local list, len = {}, 0
	local r, step = from, 13
	local last = nil
	while r < to do
		local p = Mount.at(a, r)
		if last then
			len += (p - last).Magnitude
		end
		table.insert(list, { p = p, s = len })
		last = p
		local d = 9 / r
		local tilt = (Mount.up(a + d, r + step) - Mount.up(a - d, r + step)) / 18
		a -= clamp(tilt * 0.16, -0.16, 0.16) * step / r
		r += step * (0.6 + 0.4 * h(#list, floor(from)))
	end
	-- smooth the way a little and find what is out of the rock
	for _ = 1, 2 do
		for i = 2, #list - 1 do
			list[i].q = (list[i - 1].p + list[i].p * 2 + list[i + 1].p) / 4
		end
		for i = 2, #list - 1 do
			list[i].p = Vector3.new(list[i].q.X, max(list[i].q.Y, list[i].p.Y), list[i].q.Z)
		end
	end
	-- (over the ledges, never inside them)
	local lift = {}
	for i, k in list do
		local from2, to2 = list[max(1, i - 1)].p, list[min(#list, i + 1)].p
		local way = to2 - from2
		local flatWay = V(way.X, 0, way.Z)
		local slope = way.Y / max(0.1, flatWay.Magnitude)
		local d = flatWay.Unit
		local side = V(-d.Z, 0, d.X)
		local most = 0
		for s2 = -8, 8, 4 do
			for c = -6, 6, 6 do
				local q = k.p + d * s2 + side * c - C
				local y = Mount.up(math.atan2(q.X, q.Z), sqrt(q.X * q.X + q.Z * q.Z))
				most = max(most, y - (k.p.Y + slope * s2))
			end
		end
		lift[i] = min(26, most)
	end
	for i, k in list do
		local a2 = max(lift[i], ((lift[i - 1] or lift[i]) + lift[i] + (lift[i + 1] or lift[i])) / 3)
		k.p += V(0, a2 * 0.92, 0)
	end
	len = 0
	for i, k in list do
		if i > 1 then
			len += (k.p - list[i - 1].p).Magnitude
		end
		k.s = len
	end
	for i, k in list do
		local d = (list[min(#list, i + 1)].p - list[max(1, i - 1)].p).Unit
		local side = d:Cross(V(0, 1, 0)).Unit
		k.d, k.n = d, side:Cross(d).Unit
	end
	return { list = list, len = len }
end
function Mount.along(path: any, s: number): (Vector3, Vector3, Vector3)
	local list = path.list
	local n = #list
	s = clamp(s, 0, path.len)
	local lo, hi = 1, n
	while hi - lo > 1 do
		local m = (lo + hi) // 2
		if list[m].s <= s then
			lo = m
		else
			hi = m
		end
	end
	local a, b = list[lo], list[hi]
	local k = clamp((s - a.s) / max(1e-3, b.s - a.s), 0, 1)
	return a.p:Lerp(b.p, k), a.d:Lerp(b.d, k).Unit, a.n:Lerp(b.n, k).Unit
end

function Mount.shapes(S: any)
	if Mount.done then
		return
	end
	Mount.done = true
	local T = S.tools
	local new, vert, tri, quad, flat, facet, tube, ball = T.new, T.vert, T.tri, T.quad, T.flat, T.facet, T.tube, T.ball

	-- ══ the side that looks at the Hunter, in three slices ══
	for _, size in { { "Hi", 60, 74 }, { "Mid", 40, 54 }, { "Lo", 20, 34 } } do
		for part = 1, 3 do
			S.add("mount" .. size[1] .. part, function()
				local cols, rows = size[2], size[3]
				local span = 1.36 -- (of one slice, in radians)
				local a0 = -1.5 * span + (part - 1) * span
				local pts, m = {}, new()
				for j = 0, rows do
					pts[j] = {}
					local k = j / rows
					local r = if k < 0.1 then 20 + (RIM - 20) * k / 0.1 else RIM + (474 - RIM) * ((k - 0.1) / 0.9) ^ 1.12
					for i = 0, cols do
						-- (corners out of line, except on the seams)
						local loose = if i == 0 or i == cols then 0 else 1
						local id = part * 10000 + i * 100 + j
						local a = a0 + span * (i + 0.32 * hs(id, 1) * loose) / cols
						local q = r + 3.2 * hs(id, 2) * loose * (if j > 0 then 1 else 0)
						pts[j][i] = Mount.at(a, q) - C
					end
				end
				local function face(a: Vector3, b: Vector3, c: Vector3)
					local n = (b - a):Cross(c - a)
					if n.Magnitude < 1e-3 then
						return
					end
					n = n.Unit
					local mid = (a + b + c) / 3
					local id = floor(mid.X * 7 + mid.Y * 13 + mid.Z * 3)
					-- the ledges hold ash and light, the walls are black and wet, every layer a shade of its own
					local ledge = E.io((n.Y - 0.5) / 0.35)
					local layer = 0.5 + 0.5 * sin(mid.Y * 0.21 + 2 * noise(mid.X * 0.01, mid.Z * 0.01, 4))
					local dark = 0.18 + 0.09 * layer + 0.07 * h(id, 1)
					local c0 = C3(dark * 0.95, dark * 0.97, dark * 1.12)
					local lit = 0.38 + 0.1 * h(id, 2)
					c0 = F.mix(c0, C3(lit * 1.02, lit * 0.95, lit * 0.92), ledge * 0.85)
					if mid.Y < 12 then
						c0 = F.mix(c0, C3(0.05, 0.06, 0.08), 0.6)
					end
					flat(m, { a, b, c }, c0)
				end
				for j = 0, rows - 1 do
					for i = 0, cols - 1 do
						local a, b, c, d = pts[j][i], pts[j + 1][i], pts[j + 1][i + 1], pts[j][i + 1]
						-- (split along the shorter way: sharper ribs)
						if (a - c).Magnitude < (b - d).Magnitude then
							face(a, b, c)
							face(a, c, d)
						else
							face(a, b, d)
							face(b, c, d)
						end
					end
				end
				return m
			end)
		end
	end
	-- ══ needles and shoulders of rock, 1 high ══
	for n = 1, 3 do
		S.add("crag" .. n, function()
			local m = T.boulder(n * 11 + 3, 2)
			for i, p in m.v do
				local y = p.Y + 0.5
				local thin = 1 - 0.72 * clamp(y, 0, 1) ^ 1.3
				m.v[i] = V(p.X * thin * 0.95 + 0.12 * y * hs(n, 4), y * (1.05 + 0.25 * noise(p.X * 5, p.Z * 5, n)), p.Z * thin * 0.7 + 0.1 * y * hs(n, 5))
				local s = m.c[i].R
				m.c[i] = C3(0.25 * s + 0.03, 0.25 * s + 0.032, 0.29 * s + 0.035)
			end
			return m
		end)
	end
	-- ══ the rock in the sea: flat on top, broken all round; 1 = one stud ══
	S.add("perch", function()
		local m = new()
		local n = 18
		local ring = { { 0.55, 0 }, { 0.86, -0.05 }, { 1.0, -0.42 }, { 1.1, -0.75 }, { 1.22, -2.0 }, { 1.12, -7 } }
		local id = {}
		local top = V(0, 0.02, 0)
		for j, q in ring do
			id[j] = {}
			for i = 0, n - 1 do
				local a = (i + 0.3 * hs(i, j)) / n * 2 * pi
				local r = q[1] * (1 + 0.16 * noise(cos(a) * 1.4, sin(a) * 1.4, 3) + 0.07 * hs(i, 9))
				id[j][i] = V(cos(a) * r * 7.2, q[2] * (1 + 0.5 * hs(i, j + 3)) + (if j < 3 then 0.09 * hs(i, 7 + j) else 0), sin(a) * r * 5.6)
			end
		end
		local function c(k: number, wet: number): any
			local s = (0.22 + 0.09 * k) * wet
			return C3(s * 0.96, s, s * 1.1)
		end
		for i = 0, n - 1 do
			flat(m, { top, id[1][(i + 1) % n], id[1][i] }, c(h(i, 1), 1.25))
			for j = 1, #ring - 1 do
				local a, b, d, e = id[j][i], id[j][(i + 1) % n], id[j + 1][(i + 1) % n], id[j + 1][i]
				local wet = if j <= 1 then 1.15 elseif j == 2 then 0.95 else 0.5
				flat(m, { a, b, d }, c(h(i, j), wet))
				flat(m, { a, d, e }, c(h(i, j + 20), wet))
			end
		end
		return m
	end)
	-- ══ lava: a thick lump of it, flowing along +Y, its back towards +Z; hot in the middle, skins of crust on it ══
	S.add("lavaLump", function()
		local m = ball(2)
		for i, d in m.v do
			local bump = 1 + 0.16 * noise(d.X * 2.2, d.Y * 2.2, d.Z * 2.2 + 5)
			m.v[i] = V(d.X * 0.52 * bump, d.Y * 0.66 * bump, d.Z * (if d.Z > 0 then 0.24 else 0.12) * bump)
			local skin = ridged(d.X * 2.6 + 3, d.Y * 2.0, d.Z * 2.6)
			local k = 0.72 + 0.28 * max(0, d.Z) - 0.3 * abs(d.X) ^ 3
			local crust = E.io((skin - 0.72) / 0.2) * 0.8
			m.c[i] = F.mix(C3(k, k * 0.92, k * 0.8), C3(0.2, 0.07, 0.05), crust)
		end
		return m
	end)
	-- the same lump gone cold: ropes and edges, no light
	S.add("coldLump", function()
		local m = ball(2)
		for i, d in m.v do
			local rope = 0.09 * sin(d.Y * 15 + 4 * d.X * d.X + 3 * noise(d.X * 2, d.Y, 1))
			local bump = 1 + 0.2 * noise(d.X * 2.2, d.Y * 2.2, d.Z * 2.2 + 5)
			m.v[i] = V(d.X * 0.52 * bump, d.Y * 0.66 * bump, d.Z * (if d.Z > 0 then 0.25 + rope else 0.12) * bump)
			local s = 0.75 + 2.2 * rope + 0.12 * hs(i, 3)
			m.c[i] = C3(clamp(s, 0.3, 1), clamp(s, 0.3, 1), clamp(s, 0.3, 1))
		end
		return facet(m, 0.35)
	end)
	-- a plate of crust, lying in X and Y, 1 across
	S.add("crust", function()
		local m = new()
		local n = 7
		local up, low = {}, {}
		for i = 1, n do
			local a = i / n * 2 * pi
			local r = 0.4 + 0.18 * h(i, 5)
			up[i] = V(cos(a) * r * 0.86, sin(a) * r * 1.1, 0.06 + 0.03 * hs(i, 6))
			low[i] = V(cos(a) * r, sin(a) * r * 1.2, -0.08)
		end
		for i = 1, n do
			local j = i % n + 1
			flat(m, { V(0.03, 0, 0.12), up[i], up[j] }, 0.75 + 0.25 * h(i, 1))
			flat(m, { up[i], low[i], low[j], up[j] }, 0.5 + 0.2 * h(i, 2))
		end
		return m
	end)
	-- ══ water thrown up: fingers out of one white, broken foot, 1 high; round at their ends ══
	for n = 1, 2 do
		S.add("jet" .. n, function()
			local m = new()
			local WATER = { C3(0.66, 0.84, 0.88), C3(0.8, 0.93, 0.95), C3(0.95, 0.99, 1), C3(1, 1, 1) }
			for i = 1, 17 do
				local id = i + n * 40
				local far = sqrt((i - 0.5) / 17)
				local a = i * 2.39996 + 0.5 * hs(id, 1)
				local dir = V(cos(a), 0, sin(a))
				local len = (0.86 - 0.52 * far) * (0.66 + 0.5 * h(id, 2))
				local lean = far * (0.14 + 0.2 * h(id, 3))
				local wide = (0.06 + 0.045 * h(id, 4)) * (1.2 - 0.4 * far)
				local rows, sides = 7, 6
				local ring = {}
				local function way(k: number): Vector3
					return dir * (0.14 * far + lean * k ^ 1.6) + V(0.03 * sin(k * 5 + id), k * len, 0.03 * cos(k * 4 + id * 2))
				end
				for j = 0, rows - 1 do
					local k = j / (rows - 0.4)
					ring[j] = {}
					-- (thick at the foot, drawn out above it, a heavy drop at the end)
					local r = wide * ((1 - k) ^ 0.7 * 1.25 + 0.5 * k + 0.45 * math.exp(-((k - 0.84) / 0.12) ^ 2)) * (1 + 0.22 * sin(k * 9 + id)) * (if j == rows - 1 then 0.72 else 1)
					local o = way(k)
					for q = 0, sides - 1 do
						local w = q / sides * 2 * pi + id
						local rr = r * (1 + 0.2 * hs(id + q, j))
						ring[j][q] = vert(m, o + V(cos(w) * rr, 0, sin(w) * rr), F.times(F.ramp(WATER, k * 0.8 + 0.2 * h(id, 5)), 0.93 + 0.07 * hs(q, j + id)))
					end
				end
				local tip = vert(m, way(1), C3(1, 1, 1))
				for q = 0, sides - 1 do
					local w = (q + 1) % sides
					for j = 0, rows - 2 do
						quad(m, ring[j][w], ring[j][q], ring[j + 1][q], ring[j + 1][w])
					end
					tri(m, ring[rows - 1][w], ring[rows - 1][q], tip)
				end
			end
			return m
		end)
	end
	-- a long strand of falling water, 1 long along Y
	S.add("strand", function()
		local m = new()
		local rows, cols = 7, 6
		local id = {}
		for j = 0, rows do
			id[j] = {}
			local y = j / rows - 0.5
			for i = 0, cols do
				local x = i / cols - 0.5
				local w = 0.5 * sin(pi * (0.1 + 0.8 * (j / rows))) ^ 0.5 * (1 + 0.24 * hs(j, i + 3))
				id[j][i] = vert(m, V(x * 2 * w, y * (1 + 0.24 * hs(i, 2)), 0.13 * cos(x * pi) + 0.05 * hs(i, j)), F.mix(C3(0.62, 0.84, 0.9), C3(1, 1, 1), if i % 2 == 0 then 0.9 else 0.15 + 0.3 * h(i, j)))
			end
		end
		for j = 0, rows - 1 do
			for i = 0, cols - 1 do
				quad(m, id[j][i], id[j][i + 1], id[j + 1][i + 1], id[j + 1][i])
				quad(m, id[j][i + 1], id[j][i], id[j + 1][i], id[j + 1][i + 1])
			end
		end
		return m
	end)
	-- foam lying on the sea, 1 across: a torn patch with holes in it
	S.add("foam", function()
		local m = new()
		for k = 1, 7 do
			local a0 = k / 7 * 2 * pi + 0.4 * hs(k, 1)
			local o = V(cos(a0) * 0.3 * h(k, 2) ^ 0.5, 0, sin(a0) * 0.3 * h(k, 2) ^ 0.5)
			local r = 0.12 + 0.13 * h(k, 3)
			local n = 9
			local mid = vert(m, o + V(0, 0.03, 0), 1)
			local ids = {}
			for i = 1, n do
				local a = -i / n * 2 * pi
				local q = r * (0.6 + 0.8 * h(i + k * 9, 4))
				ids[i] = vert(m, o + V(cos(a) * q, 0, sin(a) * q), C3(0.86, 0.96, 0.97))
			end
			for i = 1, n do
				tri(m, mid, ids[i], ids[i % n + 1])
			end
		end
		return m
	end)
	-- a crack: a jagged line of light along +Y, 1 long and about 1 wide
	for n = 1, 2 do
		S.add("crack" .. n, function()
			local path = {}
			local k = 7
			for i = 0, k do
				local e = if i == 0 or i == k then 0 else 1
				table.insert(path, { V(0.85 * hs(i + n * 10, 1) * e, i / k, 0), (0.3 + 0.2 * h(i + n * 10, 2)) })
			end
			-- (flat: a ribbon with a ridge, not a pipe)
			local m = new()
			local id = {}
			for i, q in path do
				id[i] = { vert(m, q[1] + V(-q[2], 0, 0), C3(1, 0.62, 0.4)), vert(m, q[1] + V(0, 0, 0.16), C3(1, 1, 1)), vert(m, q[1] + V(q[2], 0, 0), C3(1, 0.62, 0.4)) }
			end
			for i = 1, #path - 1 do
				quad(m, id[i][1], id[i][2], id[i + 1][2], id[i + 1][1])
				quad(m, id[i][2], id[i][3], id[i + 1][3], id[i + 1][2])
				quad(m, id[i][3], id[i][1], id[i + 1][1], id[i + 1][3])
			end
			return m
		end)
	end
	-- a bubble of boiling water: a dome, 1 across
	S.add("bubble", function()
		local m = new()
		local rows, cols = 5, 14
		local id = {}
		for j = 0, rows do
			id[j] = {}
			local e = j / rows * pi / 2
			for i = 0, cols - 1 do
				local a = i / cols * 2 * pi
				local r = 0.5 * cos(e) * (1 + 0.05 * hs(i, j)) * (if j == 0 then 1.22 else 1)
				id[j][i] = vert(m, V(cos(a) * r, 0.42 * sin(e), sin(a) * r), F.mix(C3(0.75, 0.95, 0.98), C3(1, 1, 1), if j == 0 or j >= 4 then 1 else 0.2))
			end
		end
		for j = 0, rows - 1 do
			for i = 0, cols - 1 do
				local k = (i + 1) % cols
				quad(m, id[j][k], id[j][i], id[j + 1][i], id[j + 1][k])
			end
		end
		return m
	end)
end
return Mount
