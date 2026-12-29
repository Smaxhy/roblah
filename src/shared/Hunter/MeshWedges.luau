--[[
	A MESH MADE OF ROBLOX'S OWN PARTS. Where a place may not build meshes (Experience Settings >
	Security > Allow Mesh / Image APIs is off), or while one is still being made, its shape stands here
	in thin Blocks and Wedges instead. Plain data in, plain data out: no instances.

		MeshWedges.pieces(pos, tri, opts) -> { { shape = "Block" | "Wedge", size = Vector3, cframe = CFrame,
			colour = number?, shade = number? } }

	pos     { Vector3 }, in studs, in whatever space the pieces are wanted in
	tri     { number }, three a triangle, counted from 1, turned so its outside sees them anticlockwise
	opts    most    no more pieces than this (default 200). It is simplified until they fit: what is small
	                goes first, the outline stays
	        thick   how thick a piece is, inwards from the surface (default: by the mesh's size)
	        paint   a colour's number for every vertex, or  faces  for every triangle -> piece.colour
	        shade   0 to 1 for every vertex -> piece.shade, a piece's own middle value
	        skin    true: many small parts (locks of hair) are drawn as the one surface they make together
	        core    { at = Vector3, half = Vector3 }: with skin, what fills it from inside (the head)
	        breathe called now and then, so a client can stop for the frame

		MeshWedges.simplify(pos, tri, opts) -> { pos, tri, faces?, shade? }: the simplified mesh those
			pieces are cut from, to keep and cut later

	Two triangles that make a rectangle are one Block, a right triangle is one Wedge, any other two. The
	outer faces meet edge to edge, so an outline has no gaps.

	How it is simplified: what can't be seen from outside goes. Vertices closer than a detail are one (the two sides of a cloth become one
	sheet), then edges are folded in, the ones that change the shape least first (Garland and Heckbert's
	sums of squared distances to the planes that met at a vertex).
]]
local MeshWedges = {}

local V3 = Vector3.new
local function nothing() end

MeshWedges.FOLDS = 1600 -- (more triangles than this fall together roughly first: folding them all takes too long)

export type Piece = { shape: string, size: Vector3, cframe: CFrame, colour: number?, shade: number? }

-- vertices nearer than `r` become one; triangles that fell together or flat go
local function weld(P: { Vector3 }, S: { number }?, T: { any }, r: number, breathe: () -> ()): ({ Vector3 }, { number }?, { any })
	local cells: { [string]: { number } } = {}
	local to, at, n, shade, weight = table.create(#P), {}, 0, S and {} or nil, {}
	local used: { [number]: boolean } = {}
	for _, t in T do used[t[1]], used[t[2]], used[t[3]] = true, true, true end
	local r2 = r * r
	for i, p in P do
		if not used[i] then continue end
		local cx, cy, cz = math.floor(p.X / r), math.floor(p.Y / r), math.floor(p.Z / r)
		local best, near = nil, r2
		for dx = -1, 1 do
			for dy = -1, 1 do
				for dz = -1, 1 do
					for _, k in cells[(cx + dx) .. "," .. (cy + dy) .. "," .. (cz + dz)] or {} do
						local d = at[k] - p
						local d2 = d:Dot(d)
						if d2 <= near then best, near = k, d2 end
					end
				end
			end
		end
		if best == nil then
			n += 1
			best = n
			at[n], weight[n] = p, 1
			if shade then shade[n] = (S :: any)[i] end
			local key = cx .. "," .. cy .. "," .. cz
			cells[key] = cells[key] or {}
			table.insert(cells[key], n)
		else
			weight[best] += 1
			if shade then shade[best] += ((S :: any)[i] - shade[best]) / weight[best] end
		end
		to[i] = best
		if i % 200 == 0 then breathe() end
	end
	local out, seen = {}, {}
	for _, t in T do
		local a, b, c = to[t[1]], to[t[2]], to[t[3]]
		if a ~= b and b ~= c and a ~= c then
			local lo, hi = math.min(a, b, c), math.max(a, b, c)
			local key = lo .. "," .. (a + b + c - lo - hi) .. "," .. hi
			if not seen[key] then
				seen[key] = true
				table.insert(out, { a, b, c, t[4] })
			end
		end
	end
	return at, shade, out
end

-- what nobody can see goes: a lock under other locks, a limb's end inside a body. Looked at from fourteen
-- sides, each a small picture of how near everything is
local LOOKS: { Vector3 } = {}
for x = -1, 1 do
	for y = -1, 1 do
		for z = -1, 1 do
			local n = math.abs(x) + math.abs(y) + math.abs(z)
			if n == 1 or n == 3 then table.insert(LOOKS, V3(x, y, z).Unit) end
		end
	end
end
local GRID = 52
local function seen(P: { Vector3 }, T: { any }, mid: Vector3, far: number, breathe: () -> ()): { any }
	local G, eps = GRID, far * 0.012
	local k = G / (far * 1.02)
	local shown: { [any]: boolean } = {}
	local px, py, pz = {}, {}, {}
	for _, way in LOOKS do
		local right = way:Cross(if math.abs(way.Y) > 0.9 then V3(1, 0, 0) else V3(0, 1, 0)).Unit
		local up = right:Cross(way)
		for i, p in P do
			local d = p - mid
			px[i], py[i], pz[i] = d:Dot(right) * k + G / 2, d:Dot(up) * k + G / 2, d:Dot(way)
		end
		local depth = table.create(G * G, math.huge)
		local cover = {}
		for t, q in T do
			local a, b, c = q[1], q[2], q[3]
			local ax, ay, bx, by, cx, cy = px[a], py[a], px[b], py[b], px[c], py[c]
			local az, bz, cz = pz[a], pz[b], pz[c]
			local w = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
			local mine = {}
			if math.abs(w) > 1e-6 then
				for y = math.max(0, math.floor(math.min(ay, by, cy))), math.min(G - 1, math.floor(math.max(ay, by, cy))) do
					for x = math.max(0, math.floor(math.min(ax, bx, cx))), math.min(G - 1, math.floor(math.max(ax, bx, cx))) do
						local X, Y = x + 0.5, y + 0.5
						local v = ((bx - X) * (cy - Y) - (by - Y) * (cx - X)) / w
						local u = ((cx - X) * (ay - Y) - (cy - Y) * (ax - X)) / w
						if v >= 0 and u >= 0 and u + v <= 1 then
							local z = v * az + u * bz + (1 - u - v) * cz
							local i = y * G + x + 1
							table.insert(mine, i)
							table.insert(mine, z)
							if z < depth[i] then depth[i] = z end
						end
					end
				end
				-- (smaller than a pixel, or on edge: by its middle)
				if #mine == 0 then
					local X, Y = math.clamp(math.floor((ax + bx + cx) / 3), 0, G - 1), math.clamp(math.floor((ay + by + cy) / 3), 0, G - 1)
					mine[1], mine[2] = Y * G + X + 1, (az + bz + cz) / 3
				end
			end
			cover[t] = mine
		end
		breathe()
		for t, q in T do
			if shown[q] then continue end
			local mine = cover[t]
			for i = 1, #mine, 2 do
				if mine[i + 1] <= depth[mine[i]] + eps then
					shown[q] = true
					break
				end
			end
		end
		breathe()
	end
	local out = {}
	for _, q in T do
		if shown[q] then table.insert(out, q) end
	end
	return out
end

-- ONE SKIN over all of it (opts.skin): a haircut is forty locks, and forty locks in a hundred pieces are
-- shreds. The space is cut in cells of `h`; what can be reached from outside without crossing a surface is
-- outside, and a skin is laid where the two meet, its corners on the surface that was there. What only
-- the core (opts.core: a head under its hair) closes stays open: a face
local function skin(P: { Vector3 }, S: { number }?, T: { any }, lo: Vector3, hi: Vector3, h: number, core: any, breathe: () -> ()): ({ Vector3 }, { number }?, { any })
	local o = lo - V3(h, h, h) * 1.5
	local size = hi - lo
	local nx, ny, nz = math.ceil(size.X / h) + 3, math.ceil(size.Y / h) + 3, math.ceil(size.Z / h) + 3
	local function id(x: number, y: number, z: number): number return (z * ny + y) * nx + x + 1 end
	local held: { [number]: { any } } = {} -- (a cell's points of the surface)
	for i, t in T do
		local a, b, c = P[t[1]], P[t[2]], P[t[3]]
		local u, v = b - a, c - a
		local k = math.clamp(math.ceil(math.max(u.Magnitude, v.Magnitude, (c - b).Magnitude) / (h * 0.45)), 1, 40)
		local sa, sb, sc = 0, 0, 0
		if S then sa, sb, sc = S[t[1]], S[t[2]], S[t[3]] end
		for x = 0, k do
			for y = 0, k - x do
				local q = a + u * (x / k) + v * (y / k)
				local d = (q - o) / h
				local at = id(math.floor(d.X), math.floor(d.Y), math.floor(d.Z))
				local l = held[at]
				if not l then
					l = {}
					held[at] = l
				end
				if #l < 90 then
					l[#l + 1], l[#l + 2], l[#l + 3] = q, sa + (sb - sa) * x / k + (sc - sa) * y / k, t[4] or 0
				end
			end
		end
		if i % 40 == 0 then breathe() end
	end
	-- outside: from the corner, through every empty cell
	local out: { [number]: boolean } = { [1] = true }
	local function shut(x: number, y: number, z: number): boolean
		if held[id(x, y, z)] then return true end
		if core then
			local d = (o + V3(x + 0.5, y + 0.5, z + 0.5) * h - core.at) / core.half
			return d.X ^ 4 + d.Y ^ 4 + d.Z ^ 4 < 1
		end
		return false
	end
	local line = { 0, 0, 0 }
	local n = 3
	while n > 0 do
		local x, y, z = line[n - 2], line[n - 1], line[n]
		n -= 3
		for k = 1, 6 do
			local a, b, c = x, y, z
			if k == 1 then a += 1 elseif k == 2 then a -= 1 elseif k == 3 then b += 1 elseif k == 4 then b -= 1 elseif k == 5 then c += 1 else c -= 1 end
			if a >= 0 and b >= 0 and c >= 0 and a < nx and b < ny and c < nz then
				local i = id(a, b, c)
				if not out[i] and not shut(a, b, c) then
					out[i] = true
					line[n + 1], line[n + 2], line[n + 3] = a, b, c
					n += 3
				end
			end
		end
	end
	breathe()
	-- a corner of the skin for the eight cells round a crossing: in the middle of the surface there
	local P2, S2, ids, paint = {}, S and {} or nil, {}, {}
	local function corner(x: number, y: number, z: number): number?
		local i = id(x, y, z)
		if ids[i] ~= nil then return ids[i] or nil end
		local mid = o + V3(x, y, z) * h
		local sum, k, shade, near, best = Vector3.zero, 0, 0, nil, math.huge
		for dx = -1, 0 do
			for dy = -1, 0 do
				for dz = -1, 0 do
					local l = held[id(x + dx, y + dy, z + dz)]
					for j = 1, if l then #l else 0, 3 do
						local d = l[j] - mid
						if math.abs(d.X) <= h / 2 and math.abs(d.Y) <= h / 2 and math.abs(d.Z) <= h / 2 then
							sum += l[j]
							shade += l[j + 1]
							k += 1
						end
						local m = d:Dot(d)
						if m < best then near, best = l, m; paint[i] = j end
					end
				end
			end
		end
		if near == nil then
			ids[i] = false
			return nil
		end
		local j = paint[i]
		table.insert(P2, if k > 0 then sum / k else near[j])
		if S2 then S2[#P2] = if k > 0 then shade / k else near[j + 1] end
		paint[#P2 + 1e7] = near[j + 2]
		ids[i] = #P2
		return #P2
	end
	local T2 = {}
	local function quad(a: number?, b: number?, c: number?, d: number?, turned: boolean)
		if not (a and b and c and d) then return end
		local colour = paint[a + 1e7]
		if colour == 0 then colour = nil end
		if turned then b, d = d, b end
		-- (across its shorter way)
		if (P2[a :: number] - P2[c :: number]).Magnitude <= (P2[b :: number] - P2[d :: number]).Magnitude then
			table.insert(T2, { a, b, c, colour })
			table.insert(T2, { a, c, d, colour })
		else
			table.insert(T2, { b, c, d, colour })
			table.insert(T2, { b, d, a, colour })
		end
	end
	-- (a crossing out of the core alone is no surface: a bare face)
	local function met(a: number, b: number): boolean
		return (out[a] == true) ~= (out[b] == true) and (held[a] ~= nil or held[b] ~= nil)
	end
	for z = 1, nz - 2 do
		for y = 1, ny - 2 do
			for x = 1, nx - 2 do
				local here = out[id(x, y, z)] == true
				if met(id(x, y, z), id(x + 1, y, z)) then
					quad(corner(x + 1, y, z), corner(x + 1, y + 1, z), corner(x + 1, y + 1, z + 1), corner(x + 1, y, z + 1), here)
				end
				if met(id(x, y, z), id(x, y + 1, z)) then
					quad(corner(x, y + 1, z), corner(x, y + 1, z + 1), corner(x + 1, y + 1, z + 1), corner(x + 1, y + 1, z), here)
				end
				if met(id(x, y, z), id(x, y, z + 1)) then
					quad(corner(x, y, z + 1), corner(x + 1, y, z + 1), corner(x + 1, y + 1, z + 1), corner(x, y + 1, z + 1), here)
				end
			end
		end
		breathe()
	end
	return P2, S2, T2
end

-- edges folded in, the cheapest first, until `want` triangles are left (or no edge may go)
local function fold(P: { Vector3 }, S: { number }?, T: { any }, want: number, breathe: () -> ()): { any }
	local Q: { { number } } = {}
	local function plane(i: number, n: Vector3, d: number, w: number)
		local q = Q[i]
		if not q then
			q = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
			Q[i] = q
		end
		local a, b, c = n.X, n.Y, n.Z
		q[1] += w * a * a; q[2] += w * a * b; q[3] += w * a * c; q[4] += w * a * d
		q[5] += w * b * b; q[6] += w * b * c; q[7] += w * b * d
		q[8] += w * c * c; q[9] += w * c * d; q[10] += w * d * d
	end
	local function cost(a: number, b: number, p: Vector3): number
		local x, y, z, u, v = p.X, p.Y, p.Z, Q[a], Q[b]
		return (u[1] + v[1]) * x * x + 2 * (u[2] + v[2]) * x * y + 2 * (u[3] + v[3]) * x * z + 2 * (u[4] + v[4]) * x + (u[5] + v[5]) * y * y
			+ 2 * (u[6] + v[6]) * y * z + 2 * (u[7] + v[7]) * y + (u[8] + v[8]) * z * z + 2 * (u[9] + v[9]) * z + u[10] + v[10]
	end
	-- where the planes of both meet, if that is near the edge (nil: they're nearly one plane, or a line)
	local function meet(a: number, b: number, A: Vector3, B: Vector3): Vector3?
		local u, v = Q[a], Q[b]
		local xx, xy, xz, yy, yz, zz = u[1] + v[1], u[2] + v[2], u[3] + v[3], u[5] + v[5], u[6] + v[6], u[8] + v[8]
		local dx, dy, dz = -(u[4] + v[4]), -(u[7] + v[7]), -(u[9] + v[9])
		local c1, c2, c3 = yy * zz - yz * yz, xz * yz - xy * zz, xy * yz - xz * yy
		local det = xx * c1 + xy * c2 + xz * c3
		local size = xx + yy + zz
		if math.abs(det) < 1e-4 * size * size * size then return nil end
		local p = V3(dx * c1 + dy * c2 + dz * c3, dx * c2 + dy * (xx * zz - xz * xz) + dz * (xz * xy - xx * yz), dx * c3 + dy * (xy * xz - xx * yz) + dz * (xx * yy - xy * xy)) / det
		return if (p - (A + B) / 2).Magnitude <= (A - B).Magnitude then p else nil
	end
	local round: { { any } } = {}
	local count: { [string]: number } = {}
	local function edges(t: any, fn: (number, number, number) -> ())
		fn(t[1], t[2], t[3])
		fn(t[2], t[3], t[1])
		fn(t[3], t[1], t[2])
	end
	local function key(a: number, b: number): string
		return if a < b then a .. "," .. b else b .. "," .. a
	end
	for _, t in T do
		local a, b, c = P[t[1]], P[t[2]], P[t[3]]
		local n = (b - a):Cross(c - a)
		local area = n.Magnitude
		if area > 1e-12 then
			n /= area
			for k = 1, 3 do plane(t[k], n, -n:Dot(a), area) end
		end
		for k = 1, 3 do
			Q[t[k]] = Q[t[k]] or { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
			round[t[k]] = round[t[k]] or {}
			table.insert(round[t[k]], t)
		end
		edges(t, function(i, j)
			local e = key(i, j)
			count[e] = (count[e] or 0) + 1
		end)
	end
	-- (a free edge, a hem: a wall stands on it, so it isn't pulled in)
	for _, t in T do
		local n = (P[t[2]] - P[t[1]]):Cross(P[t[3]] - P[t[1]])
		edges(t, function(i, j)
			if count[key(i, j)] == 1 then
				local e = P[j] - P[i]
				local w = e:Cross(n)
				if w.Magnitude > 1e-9 then
					w = w.Unit
					local k = e:Dot(e) * 2
					plane(i, w, -w:Dot(P[i]), k)
					plane(j, w, -w:Dot(P[i]), k)
				end
			end
		end)
	end
	breathe()
	local left = #T
	local dead: { [any]: boolean } = {}
	local function turns(v: number, other: number, p: Vector3): boolean
		-- (would a triangle round v be turned over, or squashed to a line, with v at p?)
		for _, t in round[v] do
			if dead[t] or t[1] == other or t[2] == other or t[3] == other then continue end
			local a, b, c = P[t[1]], P[t[2]], P[t[3]]
			local was = (b - a):Cross(c - a)
			if t[1] == v then a = p elseif t[2] == v then b = p else c = p end
			local now = (b - a):Cross(c - a)
			if was.Magnitude > 1e-9 and now:Dot(was) < 0.25 * now.Magnitude * was.Magnitude then return true end
		end
		return false
	end
	for _ = 1, 40 do
		if left <= want then break end
		local list, had = {}, {}
		for _, t in T do
			if dead[t] then continue end
			edges(t, function(i, j)
				local e = key(i, j)
				if had[e] then return end
				had[e] = true
				local a, b = P[i], P[j]
				local m = (a + b) / 2
				local ca, cb, cm = cost(i, j, a), cost(i, j, b), cost(i, j, m)
				local at, c = m, cm
				if ca < c then at, c = a, ca end
				if cb < c then at, c = b, cb end
				local o = meet(i, j, a, b)
				if o then
					local co = cost(i, j, o)
					if co < c then at, c = o, co end
				end
				-- (of two that cost the same, the shorter)
				table.insert(list, { math.max(c, 0) + (a - b):Dot(a - b) * 1e-6, i, j, at })
			end)
		end
		breathe()
		table.sort(list, function(a, b)
			if a[1] ~= b[1] then return a[1] < b[1] end
			if a[2] ~= b[2] then return a[2] < b[2] end
			return a[3] < b[3]
		end)
		local touched: { [number]: boolean } = {}
		local went = 0
		-- (a third of them a pass at most: what a fold changes is counted again before the dearer ones)
		for e = 1, math.max(1, #list // 3) do
			if left <= want then break end
			local i, j, p = list[e][2], list[e][3], list[e][4]
			if touched[i] or touched[j] or turns(i, j, p) or turns(j, i, p) then continue end
			P[i] = p
			if S then S[i] = (S[i] + S[j]) / 2 end
			for k = 1, 10 do Q[i][k] += Q[j][k] end
			touched[i], touched[j] = true, true
			for _, t in round[j] do
				if dead[t] then continue end
				if t[1] == i or t[2] == i or t[3] == i then
					dead[t] = true
					left -= 1
				else
					for k = 1, 3 do
						if t[k] == j then t[k] = i end
						touched[t[k]] = true
					end
					table.insert(round[i], t)
				end
			end
			went += 1
			if went % 24 == 0 then breathe() end
		end
		if went == 0 then break end
	end
	local out, seen = {}, {}
	for _, t in T do
		if dead[t] then continue end
		local a, b, c = t[1], t[2], t[3]
		local lo, hi = math.min(a, b, c), math.max(a, b, c)
		local k = lo .. "," .. (a + b + c - lo - hi) .. "," .. hi
		if not seen[k] then
			seen[k] = true
			table.insert(out, t)
		end
	end
	return out
end

-- the pieces of a set of triangles
local function cut(P: { Vector3 }, S: { number }?, T: { any }, thick: number, tol: number): { Piece }
	local out: { Piece } = {}
	-- up: the way of the piece's height, back: of its length; `mid` on the outer face
	local function add(shape: string, mid: Vector3, up: Vector3, back: Vector3, n: Vector3, h: number, l: number, t: any, shade: number?)
		local right = up:Cross(back)
		table.insert(out, {
			shape = shape, size = V3(thick, h, l), cframe = CFrame.fromMatrix(mid - n * (thick / 2), right, up, back), colour = t[4], shade = shade,
		})
	end
	local function shadeOf(...: number): number?
		if not S then return nil end
		local s, k = 0, 0
		for _, i in { ... } do s += S[i]; k += 1 end
		return s / k
	end
	-- a right triangle, its square corner at r
	local function wedge(r: Vector3, p: Vector3, q: Vector3, n: Vector3, t: any, s: number?)
		local up, back = q - r, r - p
		add("Wedge", (p + q) / 2, up.Unit, back.Unit, n, up.Magnitude, back.Magnitude, t, s)
	end
	-- pairs that make a rectangle: across the edge both share, each other corner square
	local byEdge: { [string]: { any } } = {}
	local normal: { [any]: Vector3 } = {}
	for _, t in T do
		local n = (P[t[2]] - P[t[1]]):Cross(P[t[3]] - P[t[1]])
		if n.Magnitude < tol * tol * 0.5 then
			normal[t] = Vector3.zero
			continue
		end
		normal[t] = n.Unit
		for k = 1, 3 do
			local a, b = t[k], t[k % 3 + 1]
			local e = if a < b then a .. "," .. b else b .. "," .. a
			byEdge[e] = byEdge[e] or {}
			table.insert(byEdge[e], { t, t[(k + 1) % 3 + 1] })
		end
	end
	local done: { [any]: boolean } = {}
	for _, t in T do
		local n = normal[t]
		if done[t] or n == Vector3.zero then continue end
		for k = 1, 3 do
			local a, b, c = t[k], t[k % 3 + 1], t[(k + 1) % 3 + 1]
			-- (the square corner at c, across from the edge a b)
			local A, B, C = P[a], P[b], P[c]
			local u, v = A - C, B - C
			if math.abs(u:Dot(v)) > tol * math.min(u.Magnitude, v.Magnitude) then continue end
			local e = if a < b then a .. "," .. b else b .. "," .. a
			for _, o in byEdge[e] do
				local t2, d = o[1], o[2]
				if t2 == t or done[t2] or t2[4] ~= t[4] or normal[t2]:Dot(n) < 0.99 then continue end
				if (P[d] - (A + B - C)).Magnitude < tol then
					done[t], done[t2] = true, true
					add("Block", (A + B) / 2, u.Unit, (n:Cross(u)).Unit, n, u.Magnitude, v.Magnitude, t, shadeOf(a, b, c, d))
					break
				end
			end
			if done[t] then break end
		end
	end
	for _, t in T do
		local n = normal[t]
		if done[t] or n == Vector3.zero then continue end
		-- (its longest side underneath: the corner over it is the widest)
		local k, long = 1, -1
		for i = 1, 3 do
			local l = (P[t[i % 3 + 1]] - P[t[i]]).Magnitude
			if l > long then k, long = i, l end
		end
		local A, B, C = P[t[k]], P[t[k % 3 + 1]], P[t[(k + 1) % 3 + 1]]
		local s = shadeOf(t[1], t[2], t[3])
		local along = (B - A) / long
		local foot = A + along * (C - A):Dot(along)
		local h = (C - foot).Magnitude
		if h < tol * 0.25 then
			continue -- (a sliver: the pieces beside it are thicker than it is wide)
		end
		local u, v = A - C, B - C
		if math.abs(u:Dot(v)) <= tol * math.min(u.Magnitude, v.Magnitude) then
			-- (square enough: turned true about the corner)
			local q = C + (v - u.Unit * v:Dot(u.Unit))
			wedge(C, A, q, n, t, s)
		else
			if (foot - A).Magnitude > 1e-4 then wedge(foot, A, C, n, t, s) end
			if (foot - B).Magnitude > 1e-4 then wedge(foot, B, C, n, t, s) end
		end
	end
	return out
end

local function fit(pos: { Vector3 }, tri: { number }, o: any): ({ Piece }, { Vector3 }, { number }?, { any })
	local most = o.most or 200
	local breathe = o.breathe or nothing
	local T: { any } = table.create(#tri // 3)
	local lo, hi = V3(math.huge, math.huge, math.huge), V3(-math.huge, -math.huge, -math.huge)
	for i = 1, #tri - 2, 3 do
		local a, b, c = tri[i], tri[i + 1], tri[i + 2]
		local colour = if o.faces then o.faces[(i + 2) // 3] else nil
		if o.paint then
			-- (the colour two of its corners have, or the first's)
			local x, y, z = o.paint[a], o.paint[b], o.paint[c]
			colour = if y == z then y else x
		end
		T[#T + 1] = { a, b, c, colour }
		lo, hi = lo:Min(pos[a]):Min(pos[b]):Min(pos[c]), hi:Max(pos[a]):Max(pos[b]):Max(pos[c])
	end
	if #T == 0 or most < 1 then
		return {}, {}, nil, {}
	end
	local far = (hi - lo).Magnitude
	local thick = o.thick or math.clamp(far * 0.02, 0.02, 0.25)
	local tol = math.max(far * 0.005, 1e-4)
	local P, S: { number }? = pos, o.shade
	-- (far more than will ever fit: whatever is small falls together first)
	local r = far * 1e-4
	P, S, T = weld(P, S, T, r, breathe)
	breathe()
	r = math.max(far * 0.006, thick * 0.9)
	local rough = 0
	while #T * 2 > most and rough < 8 do
		if rough > 0 and #T <= math.max(MeshWedges.FOLDS, most * 4) then break end
		local p2, s2, t2 = weld(P, S, T, r, breathe)
		if #t2 < 4 and #T >= 4 then break end -- (all of it is smaller than that)
		P, S, T = p2, s2, t2
		r *= 1.6
		rough += 1
		breathe()
	end
	if #T * 2 > most then
		T = seen(P, T, (lo + hi) / 2, far, breathe)
	end
	if o.skin and #T * 2 > most then
		local area = 0
		for _, t in T do area += (P[t[2]] - P[t[1]]):Cross(P[t[3]] - P[t[1]]).Magnitude / 2 end
		-- (cells for about three times what will stay)
		local h = math.clamp(math.sqrt(area / most) * (o.fine or 0.6), far / 40, far / 8)
		P, S, T = skin(P, S, T, lo, hi, h, o.core, breathe)
		P, S, T = weld(P, S, T, h * 0.3, breathe)
	end
	local got = cut(P, S, T, thick, tol)
	for _ = 1, 24 do
		if #got <= most then break end
		breathe()
		-- (nearer and nearer: what is folded in doesn't come out again)
		local want = math.max(1, #T * math.clamp((most / #got) ^ 0.75, 0.3, 0.985) // 1)
		local before = #T
		T = fold(P, S, T, want, breathe)
		local now = cut(P, S, T, thick, tol)
		if #now == 0 then break end
		got = now
		if #T == before then break end
	end
	if #got > most then
		-- (no edge may go any more: the biggest stay)
		table.sort(got, function(a, b) return a.size.Y * a.size.Z * (if a.shape == "Block" then 2 else 1) > b.size.Y * b.size.Z * (if b.shape == "Block" then 2 else 1) end)
		for i = #got, most + 1, -1 do got[i] = nil end
	end
	return got, P, S, T
end

function MeshWedges.pieces(pos: { Vector3 }, tri: { number }, opts: any?): { Piece }
	return (fit(pos, tri, opts or {}))
end

-- the simplified mesh itself, the one whose pieces would fit: to be kept, and cut (pieces) later at
-- whatever size it's worn -> { pos, tri, faces?, shade? }, as pieces takes them
function MeshWedges.simplify(pos: { Vector3 }, tri: { number }, opts: any?): any
	local _, P, S, T = fit(pos, tri, opts or {})
	local to, out = {}, { pos = {}, tri = {}, faces = {}, shade = S and {} or nil }
	for i, t in T do
		for k = 1, 3 do
			local v = t[k]
			if not to[v] then
				table.insert(out.pos, P[v])
				to[v] = #out.pos
				if S then (out.shade :: any)[to[v]] = S[v] end
			end
			table.insert(out.tri, to[v])
		end
		out.faces[i] = t[4]
	end
	return out
end

return MeshWedges
