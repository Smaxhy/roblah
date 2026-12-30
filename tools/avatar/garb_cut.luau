--[[
	THE CLOTHES CUT INTO FEW PIECES, SEVERAL WAYS (for tools/avatar/garb_wedges.py, which keeps the one that
	looks most like the real piece). For each piece's slot of Hunter/GarbPack: what goes all the way round
	its limb (a sleeve, a gauntlet, a boot, a belt) as one to four Blocks; and what isn't in them, or all of
	it, folded to fewer and fewer triangles (Hunter/MeshWedges) and as plates, one for each loose part of it.
	A haircut comes as it is: its locks are lumps, tools/blender/fit_solids.py's.
		lune run tools/avatar/garb_cut -- <all, or patterns with commas between> <out.json> <its share> <of so many>
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox: any = require("@lune/roblox")
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local V3 = roblox.Vector3.new
local MeshWedges = Loader.require(shared.Hunter.MeshWedges)
local Garb = Loader.require(shared.Hunter.Garb)
local GarbFar = Loader.require(shared.Hunter.GarbFar)
local pack = Loader.require(shared.Hunter.GarbPack)
for _, beside in { "More", "Late", "Carnival", "Sky" } do -- (the packs' beside the first too)
	local at = shared.Hunter.GarbPack:FindFirstChild(beside)
	if not at then continue end
	pack = { pieces = table.clone(pack.pieces), far = table.clone(pack.far) }
	local more = Loader.require(at)
	for name, d in more.pieces do pack.pieces[name] = d end
	for name, d in more.far do pack.far[name] = d end
end
local args = {}
for _, a in process.args do
	if a ~= "--" then table.insert(args, a) end
end

-- (KitCodec's 85 characters)
local CHARS = {}
for c = 35, 90 do table.insert(CHARS, string.char(c)) end
for c = 94, 122 do table.insert(CHARS, string.char(c)) end
local function text85(b: buffer, n: number): string
	local out = {}
	for i = 0, (n + 3) // 4 - 1 do
		local u = 0
		for k = 3, 0, -1 do u = u * 256 + (if i * 4 + k < n then buffer.readu8(b, i * 4 + k) else 0) end
		local d = {}
		for k = 5, 1, -1 do
			d[k] = CHARS[u % 85 + 1]
			u //= 85
		end
		table.insert(out, table.concat(d))
	end
	return table.concat(out)
end
-- a shape in few triangles, or in plates: { pos, tri, shade } or { plates = { { a corner, the next, the one
-- before it, thick, shade } } } -> text. Bytes: nv, nt, plates; two a coordinate (over 1.125 of the
-- part's box: all x, all y, all z); a shade each; three a triangle; a plate's thickness (two hundredths of a stud)
local function pack8(m: any, size: any): string
	local pos, shade, thick = {}, {}, {}
	for i, p in m.pos or {} do
		pos[i] = p
		shade[i] = m.shade[i]
	end
	local nv, nt, np = #pos, #(m.tri or {}) // 3, #(m.plates or {})
	for i, q in m.plates or {} do
		for k = 1, 3 do table.insert(pos, q[k]) end
		thick[i] = q[4]
		table.insert(shade, q[5])
	end
	assert(nv < 256 and nt < 256 and np < 256, "too many")
	local n = 3 + #pos * 6 + #shade + nt * 3 + np
	local b = buffer.create(n)
	buffer.writeu8(b, 0, nv)
	buffer.writeu8(b, 1, nt)
	buffer.writeu8(b, 2, np)
	local function u(at: number, x: number) buffer.writeu16(b, at, math.clamp(math.round((x / 1.125 + 0.5) * 65535), 0, 65535)) end
	local all = #pos
	for i, p in pos do
		local q = p / size
		u(3 + (i - 1) * 2, q.X)
		u(3 + (all + i - 1) * 2, q.Y)
		u(3 + (all * 2 + i - 1) * 2, q.Z)
	end
	local at = 3 + all * 6
	for i, v in shade do buffer.writeu8(b, at + i - 1, math.clamp(math.round(v * 255), 0, 255)) end
	at += #shade
	for i, t in m.tri or {} do buffer.writeu8(b, at + i - 1, t - 1) end
	at += nt * 3
	for i, v in thick do buffer.writeu8(b, at + i - 1, math.clamp(math.round(v * 200), 1, 255)) end
	return text85(b, n)
end

-- (always the same points)
local seed = 7
local function rnd(): number
	seed = seed * 48271 % 2147483647
	return seed / 2147483647
end
-- points spread over a mesh, about one for every `each` square studs -> points, the whole area
local function spread(pos: { any }, tri: { number }, each: number): ({ any }, number)
	local out, whole = {}, 0
	local owed = 0
	for i = 1, #tri, 3 do
		local a, b, c = pos[tri[i]], pos[tri[i + 1]], pos[tri[i + 2]]
		local cross = (b - a):Cross(c - a)
		local v = cross.Magnitude / 2
		if v < 1e-9 then continue end
		whole += v
		owed += v / each
		while owed >= 1 do
			owed -= 1
			local x, y = rnd(), rnd()
			if x + y > 1 then x, y = 1 - x, 1 - y end
			table.insert(out, a + (b - a) * x + (c - a) * y)
		end
	end
	return out, whole
end
-- ── long thin things and little ones: plates ──────────────────────────────────
-- a symmetric 3x3's own axes, the longest first (Jacobi's turns)
local function axes(xx: number, xy: number, xz: number, yy: number, yz: number, zz: number): { any }
	local a = { { xx, xy, xz }, { xy, yy, yz }, { xz, yz, zz } }
	local v = { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }
	for _ = 1, 12 do
		for p = 1, 2 do
			for q = p + 1, 3 do
				if math.abs(a[p][q]) < 1e-14 then continue end
				local th = 0.5 * math.atan2(2 * a[p][q], a[q][q] - a[p][p])
				local c, s2 = math.cos(th), math.sin(th)
				for k = 1, 3 do a[k][p], a[k][q] = c * a[k][p] - s2 * a[k][q], s2 * a[k][p] + c * a[k][q] end
				for k = 1, 3 do a[p][k], a[q][k] = c * a[p][k] - s2 * a[q][k], s2 * a[p][k] + c * a[q][k] end
				for k = 1, 3 do v[k][p], v[k][q] = c * v[k][p] - s2 * v[k][q], s2 * v[k][p] + c * v[k][q] end
			end
		end
	end
	local out = {}
	for k = 1, 3 do out[k] = { a[k][k], V3(v[1][k], v[2][k], v[3][k]).Unit } end
	table.sort(out, function(x, y) return x[1] > y[1] end)
	return { out[1][2], out[2][2], out[3][2] }
end
-- a mesh's loose parts: lists of where in `tri` each of their triangles starts
local function parts(pos: { any }, tri: { number }): { { number } }
	local id, first = {}, {}
	for i, p in pos do
		local k = math.round(p.X * 500) .. "," .. math.round(p.Y * 500) .. "," .. math.round(p.Z * 500)
		first[k] = first[k] or i
		id[i] = first[k]
	end
	local up = {}
	local function root(i: number): number
		while up[i] do i = up[i] end
		return i
	end
	for i = 1, #tri, 3 do
		local a, b, c = root(id[tri[i]]), root(id[tri[i + 1]]), root(id[tri[i + 2]])
		if a ~= b then up[b] = a end
		if a ~= c and root(c) ~= a then up[root(c)] = a end
	end
	local out, list = {}, {}
	for i = 1, #tri, 3 do
		local k = root(id[tri[i]])
		if not out[k] then
			out[k] = {}
			table.insert(list, out[k])
		end
		table.insert(out[k], i)
	end
	return list
end
-- each loose part of the shape in a box turned the way it lies; where a box is mostly empty (a rim that
-- goes round a cape) it is cut in two, and again, until they fit
local function plates(pos: { any }, tri: { number }, shade: { number }, at: any, most: number): any
	local loose = parts(pos, tri)
	local function node(list: { number }): any
		local w, mid = 0, V3(0, 0, 0)
		local area, cen = {}, {}
		local lean = V3(0, 0, 0)
		for n, i in list do
			local a, b, c = pos[tri[i]], pos[tri[i + 1]], pos[tri[i + 2]]
			local v = (b - a):Cross(c - a) / 2
			area[n], cen[n] = v.Magnitude, (a + b + c) / 3
			lean += v
			w += area[n]
			mid += cen[n] * area[n]
		end
		if w < 1e-7 then return nil end
		mid /= w
		local xx, xy, xz, yy, yz, zz = 0, 0, 0, 0, 0, 0
		for n, i in list do
			for k = 0, 2 do
				local d = pos[tri[i + k]] - mid
				local v = area[n] / 3
				xx += d.X * d.X * v; xy += d.X * d.Y * v; xz += d.X * d.Z * v
				yy += d.Y * d.Y * v; yz += d.Y * d.Z * v; zz += d.Z * d.Z * v
			end
		end
		local ax = axes(xx, xy, xz, yy, yz, zz)
		-- (turned in its own plane to where the box is smallest: along its straight edges)
		do
			local least, turn, long = math.huge, 0, true
			local X, Y = {}, {}
			for _, i in list do
				for k = 0, 2 do
					local p = pos[tri[i + k]]
					table.insert(X, p:Dot(ax[1]))
					table.insert(Y, p:Dot(ax[2]))
				end
			end
			for d = 0, 87, 3 do
				local c, s2 = math.cos(math.rad(d)), math.sin(math.rad(d))
				local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
				for k, x in X do
					local u, v = x * c + Y[k] * s2, Y[k] * c - x * s2
					x0, x1, y0, y1 = math.min(x0, u), math.max(x1, u), math.min(y0, v), math.max(y1, v)
				end
				local a = (x1 - x0) * (y1 - y0)
				if a < least * 0.985 then least, turn, long = a, d, x1 - x0 >= y1 - y0 end
			end
			local c, s2 = math.cos(math.rad(turn)), math.sin(math.rad(turn))
			local u, v = ax[1] * c + ax[2] * s2, ax[2] * c - ax[1] * s2
			ax = if long then { u, v, ax[3] } else { v, u, ax[3] }
		end
		local lo, hi = { math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
		local flat, sh = 0, 0
		for n, i in list do
			for k = 0, 2 do
				local p = pos[tri[i + k]]
				sh += shade[tri[i + k]] * area[n] / 3
				for q = 1, 3 do
					local d = p:Dot(ax[q])
					lo[q], hi[q] = math.min(lo[q], d), math.max(hi[q], d)
				end
			end
			local a, b, c = pos[tri[i]], pos[tri[i + 1]], pos[tri[i + 2]]
			flat += math.abs((b - a):Cross(c - a):Dot(ax[3])) / 2
		end
		flat /= 2 - math.min(1, lean.Magnitude / w) -- (both its sides, or a sheet's one)
		local whole = (hi[1] - lo[1]) * (hi[2] - lo[2])
		return { list = list, ax = ax, lo = lo, hi = hi, flat = flat, waste = whole - flat, whole = whole, shade = sh / w, cen = cen, area = area, w = w }
	end
	local function broad(q: any): boolean
		return q.hi[2] - q.lo[2] > 0.4 and q.flat > q.whole * 0.42
	end
	local nodes = {}
	for _, l in loose do
		local q = node(l)
		if q then table.insert(nodes, q) end
	end
	table.sort(nodes, function(a, b)
		if a.w ~= b.w then return a.w > b.w end
		return a.list[1] < b.list[1]
	end)
	for i = #nodes, most + 1, -1 do nodes[i] = nil end
	while #nodes < most do
		local best, which = 0.012, nil
		for i, q in nodes do
			if not q.done and q.waste > best and q.waste > q.whole * 0.3 then best, which = q.waste, i end
		end
		if not which then break end
		local q = nodes[which]
		-- (a broad curved thing, a cape, a shoulder's shell: crumpled in plates, it's folded instead. A hoop
		-- is broad too, but there's little of it)
		if broad(q) then return { plates = {} } end
		-- (in two at the middle of what there is of it, along its longest way)
		local order = {}
		for n in q.list do order[n] = n end
		table.sort(order, function(a, b)
			local x, y = q.cen[a]:Dot(q.ax[1]), q.cen[b]:Dot(q.ax[1])
			if x ~= y then return x < y end
			return a < b
		end)
		local half, one, two = 0, {}, {}
		for _, n in order do
			half += q.area[n]
			table.insert(if half <= q.w / 2 or #one == 0 then one else two, q.list[n])
		end
		local a, b = if #two > 0 then node(one) else nil, if #two > 0 then node(two) else nil
		if a and b then
			nodes[which] = a
			table.insert(nodes, b)
		else
			q.done = true
		end
	end
	-- (still mostly empty: too few for it)
	for _, q in nodes do
		if q.waste > 0.06 and q.waste > q.whole * 0.5 then return { plates = {} } end
	end
	local out = {}
	for _, q in nodes do
		local k = math.sqrt(math.clamp(q.flat / math.max(q.whole, 1e-6) / 0.92, 0.3, 1))
		local n = q.ax[3]
		local c = q.ax[1] * ((q.lo[1] + q.hi[1]) / 2) + q.ax[2] * ((q.lo[2] + q.hi[2]) / 2) + n * ((q.lo[3] + q.hi[3]) / 2)
		if (c + at):Dot(n) < 0 then n = -n end
		local thick = math.clamp((q.hi[3] - q.lo[3]) * 0.9, 0.03, 1.2)
		local x, y = q.ax[1] * math.max((q.hi[1] - q.lo[1]) / 2 * k, 0.015), q.ax[2] * math.max((q.hi[2] - q.lo[2]) / 2 * k, 0.012)
		c += n * thick / 2
		table.insert(out, { c - x - y, c + x - y, c - x + y, thick, q.shade })
	end
	return { plates = out }
end
-- ── round its limb: blocks ────────────────────────────────────────────────────
local LIMB = { torso = V3(1, 1, 0.5), arm = V3(0.5, 1, 0.5), leg = V3(0.5, 1, 0.5) }
local ROUND, DY = 32, 0.05
-- is this point of a shape on (or in) its blocks?
local function ofBlocks(p: any, list: { any }): boolean
	for _, b in list do
		if p.Y >= b[1] - 0.03 and p.Y <= b[2] + 0.03 and p.X > b[3] - 0.13 and p.X < b[4] + 0.13 and p.Z > b[5] - 0.13 and p.Z < b[6] + 0.13 then return true end
	end
	return false
end
local function rings(P: { any }, limb: string): { any }?
	local h = LIMB[limb]
	if not h or #P < 60 then return nil end
	local slabs: { [number]: any } = {}
	local lo, hi = math.huge, -math.huge
	for _, p in P do
		local x, z = p.X / h.X, p.Z / h.Z
		local r = math.max(math.abs(x), math.abs(z))
		local k = p.Y // DY
		lo, hi = math.min(lo, p.Y), math.max(hi, p.Y)
		if r > 0.62 then
			local s = slabs[k] or {}
			slabs[k] = s
			local a = math.floor(math.atan2(x, -z) / (2 * math.pi) * ROUND + 0.5) % ROUND -- (0: the middle of its front)
			if not s[a] or s[a][1] < r then s[a] = { r, p } end
			s.lo, s.hi = math.min(s.lo or p.Y, p.Y), math.max(s.hi or p.Y, p.Y)
		end
	end
	-- a slab with something all the way round, and where its four sides are
	local list = {}
	local inside = 0
	for k = lo // DY, hi // DY do
		local s = slabs[k]
		if not s then continue end
		local n, front, outer = 0, 0, 0
		local at, w = { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
		local open = { math.huge, math.huge } -- (how far in it goes, before and behind)
		for a = 0, ROUND - 1 do
			local q = s[a]
			if q then
				n += 1
				if a <= 2 or a >= ROUND - 2 then front += 1 end
				if a <= ROUND / 2 then outer += 1 end
				local p = q[2]
				local side = if math.abs(p.X / h.X) > math.abs(p.Z / h.Z) then (if p.X > 0 then 1 else 2) else (if p.Z > 0 then 3 else 4)
				at[side] += if side <= 2 then p.X else p.Z
				w[side] += 1
				if side > 2 then open[side - 2] = math.min(open[side - 2], p.X) end
			end
		end
		if math.min(w[1], w[3], w[4]) == 0 then continue end
		if n >= ROUND - 2 and front == 5 and w[2] > 0 then
			table.insert(list, { s.lo, s.hi, at[2] / w[2], at[1] / w[1], at[4] / w[4], at[3] / w[3] })
		elseif limb ~= "torso" and outer >= ROUND / 2 and math.max(open[1], open[2]) < 0.12 then
			-- (an arm's or a leg's outer half, a pauldron, a hip's plate: as far in as it goes; the limb is in it)
			table.insert(list, { s.lo, s.hi, math.clamp((open[1] + open[2]) / 2, -0.5, 0.1), at[1] / w[1], at[4] / w[4], at[3] / w[3] })
		end
	end
	if #list == 0 then return nil end
	-- neighbours that are much the same are one
	local function cost(a: any, b: any): number
		if b[1] - a[2] > DY * 0.8 then return math.huge end
		local d = 0
		for i = 3, 6 do d = math.max(d, math.abs(a[i] - b[i])) end
		return d
	end
	local function join(a: any, b: any): any
		local x, y = a[2] - a[1], b[2] - b[1]
		local out = { a[1], b[2] }
		for i = 3, 6 do out[i] = (a[i] * x + b[i] * y) / (x + y) end
		return out
	end
	while #list > 1 do
		local best, at = math.huge, nil
		for i = 1, #list - 1 do
			local c = cost(list[i], list[i + 1])
			if c < best then best, at = c, i end
		end
		if at == nil or best > (if #list > 3 then 0.35 else 0.09) then break end
		list[at] = join(list[at], list[at + 1])
		table.remove(list, at + 1)
	end
	if #list > 4 then return nil end
	for _, b in list do
		if b[2] - b[1] < 0.04 then b[1], b[2] = (b[1] + b[2]) / 2 - 0.02, (b[1] + b[2]) / 2 + 0.02 end
	end
	-- it has to be closed where it stands out over the limb's end (a collar, a hood's rim: what's in it
	-- is to be seen), and be a good part of the shape
	for _, p in P do
		if ofBlocks(p, list) then inside += 1 end
	end
	if inside / #P < 0.3 then return nil end
	local top = list[#list]
	if top[2] > h.Y + 0.06 then
		local lid = {}
		for _, p in P do
			local x, z = (p.X - top[3]) / (top[4] - top[3]), (p.Z - top[5]) / (top[6] - top[5])
			if p.Y > h.Y - 0.05 and x > 0.15 and x < 0.85 and z > 0.15 and z < 0.85 then lid[(x * 8) // 1 * 10 + (z * 8) // 1] = true end
		end
		local n = 0
		for _ in lid do n += 1 end
		if n < 22 then return nil end -- (of its middle's 36)
	end
	if list[1][1] < -h.Y - 0.7 then return nil end
	return list
end

local names = {}
local function asked(name: string): boolean
	if not args[1] or args[1] == "all" then return true end
	for _, p in string.split(args[1], ",") do
		if string.find(name, p) then return true end
	end
	return false
end
for name in pack.far do
	-- (a face is drawn in its own simple parts, a body is its limb)
	if not string.match(name, "^f%l_") and not string.match(name, "^body_") and not string.match(name, "^low_") and asked(name) then table.insert(names, name) end
end
-- (MK_FINE, garb_wedges.py missing: what is too small to have a shape from far off, beads and rivets and laces.
-- Only as it is: garb_wedges.py makes a part for each bit of it)
local FINE = process.env.MK_FINE ~= nil
if FINE then
	table.clear(names)
	for name, d in pack.pieces do
		for _, e in d do
			if type(e) == "table" and asked(name .. "." .. e[1]) then table.insert(names, name .. "." .. e[1]) end
		end
	end
end
table.sort(names)
local FOLDED, PLATES = { 18, 36, 50, 70, 96, 130 }, { 1, 2, 3, 4, 6, 9, 13, 18 }
local out, done = {}, 0
local shard, of = tonumber(args[3]) or 0, tonumber(args[4]) or 1
for n, name in names do
	if n % of ~= shard or args[5] and fs.isFile(args[5] .. "/" .. name .. ".pickle") then continue end -- (done before)
	local e, real = Garb.row(name), Garb.shape(name)
	local f = if FINE then { nv = 0 } :: any else GarbFar.shape(name, 1) or GarbFar.shape(name, 2)
	if not e or not f or not real then continue end
	local hair = string.sub(name, 1, 5) == "hair_"
	local size, at = V3(e[10], e[11], e[12]), V3(e[7], e[8], e[9])
	local pos, shade = {}, {}
	local mean = 0
	for i = 1, f.nv do
		pos[i] = V3(f.x[i], f.y[i], f.z[i]) * size
		local c = f.col[i]
		shade[i] = if hair then (c // 2048) / 31 else ((c // 2048) / 31 + (c // 32 % 64) / 63 + (c % 32) / 31) / 3
		mean += shade[i] / f.nv
	end
	local limb = pack.pieces[string.match(name, "^(.-)%.") :: string].limb
	local row: any = { limb = limb, mean = mean, cut = {} }
	local function add(m: any, whole: boolean?)
		local k = #(m.plates or {})
		if m.tri and #m.tri > 0 then k += #MeshWedges.pieces(m.pos, m.tri, { most = 1e6, thick = 0.045 }) end
		if k > 0 then table.insert(row.cut, { k, pack8(m, size), if whole then 1 else 0 }) end
	end
	do
		local v, t, tone = {}, {}, {}
		for i, p in real.pos do v[i] = { p.X * size.X + at.X, p.Y * size.Y + at.Y, p.Z * size.Z + at.Z } end
		for i = 0, real.nt - 1 do
			local a, b, c = buffer.readu32(real.tri, i * 12), buffer.readu32(real.tri, i * 12 + 4), buffer.readu32(real.tri, i * 12 + 8)
			t[i + 1] = { a, b, c }
			local k = 0
			for _, q in { a, b, c } do
				local x = real.col[q + 1]
				k += (x.R + x.G + x.B) / 9
			end
			tone[i + 1] = math.round(k * 1000) / 1000
		end
		row.v, row.t, row.tone = v, t, tone
	end
	if not hair and not FINE then
		local P, whole = spread(pos, f.tri, 0.001)
		local L = {}
		for i, p in P do L[i] = p + at end
		local boxes = rings(L, limb)
		local tri = f.tri
		if boxes then
			-- (what of it isn't in them, a high collar on its gorget, is cut by itself)
			row.boxes, tri = {}, {}
			for _, b in boxes do
				for _, x in { b[3], b[1], b[5], b[4], b[2], b[6] } do table.insert(row.boxes, math.round(x * 100)) end
			end
			local more = 0
			for i = 1, #f.tri, 3 do
				local a, b, c = pos[f.tri[i]], pos[f.tri[i + 1]], pos[f.tri[i + 2]]
				if not ofBlocks((a + b + c) / 3 + at, boxes) then
					for k = 0, 2 do table.insert(tri, f.tri[i + k]) end
					more += (b - a):Cross(c - a).Magnitude / 2
				end
			end
			if more < 0.15 or more < whole * 0.12 then tri = {} end
			whole = more
		end
		if #tri > 0 then
			for _, most in FOLDED do
				if most > 18 and most > whole * 40 then break end
				local m = MeshWedges.simplify(pos, tri, { most = most, thick = 0.045, shade = shade })
				local had = row.cut[#row.cut]
				add(m)
				if had and row.cut[#row.cut] ~= had and row.cut[#row.cut][1] == had[1] then table.remove(row.cut) end
			end
			local last = 0
			for _, most in PLATES do
				if most > 9 and most > whole * 40 then break end
				local m = plates(pos, tri, shade, at, most)
				if #m.plates > last then
					last = #m.plates
					add(m)
				end
			end
		end
	end
	if row.boxes and size.X * size.Z > (if limb == "torso" then 2.9 else 1.5) then
		-- (a pauldron, a fur boot, a robe: it stands well off its limb, so folded too, whole)
		for _, most in { 18, 26, 36, 50, 96 } do
			if most > 50 and size.Y < 1.2 then break end
			add(MeshWedges.simplify(pos, f.tri, { most = most, thick = 0.045, shade = shade }), true)
		end
	end
	out[name] = row
	done += 1
end
fs.writeFile(args[2], require("@lune/serde").encode("json", out))
print(done .. " shapes cut -> " .. args[2])
