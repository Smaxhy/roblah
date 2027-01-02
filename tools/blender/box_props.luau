--!native
--[[
	THE WORLD'S MESHES THAT ARE BOXES AND RODS, READ OFF EXACTLY (BitLeveling). tools/blender/fit_props.py fits any
	mesh with a few shapes; a thin hollow thing (a window's frame, a sign's surround, a door's posts) came out filled
	in, or with a slab across its middle: shop names were covered and every window was half a diagonal. Those meshes
	were built out of plain boxes, each a loose piece of its own. This takes the packed mesh apart and writes each
	piece down as the block or rod it is (Hunter/PropShapes). What is not made of those keeps its fitted shapes.

		lune run tools/blender/box_props            writes src/shared/Hunter/PropShapes.luau
		lune run tools/blender/box_props list       only says what each mesh is made of
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Loader = require("../../tests/loader")
local V3 = roblox.Vector3
for _, k in { "Instance", "Vector3", "Vector2", "CFrame", "Color3", "Enum", "UDim", "UDim2" } do
	Loader.globals[k] = (roblox :: any)[k]
end
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local Data = Loader.require(shared.Hunter.WorldKitMeshes)
local Sizes = Loader.require(shared.Hunter.PropSolids)
local LIST = process.args[1] == "list"
local T: any = {}

-- a mesh's loose pieces, at the size it was fitted at: { { pts, tris, area } }
function T.loose(e: any, size: any): { any }
	local m = KitCodec.load(e)
	local n = m.nv
	local up, pos, seen = {}, {}, {}
	for i = 1, n do
		local x, y, z = KitCodec.position(m, i - 1)
		pos[i] = V3.new(x * size.X, y * size.Y, z * size.Z)
		local k = math.floor(x * 4096 + 0.5) * 73856093 + math.floor(y * 4096 + 0.5) * 19349663 + math.floor(z * 4096 + 0.5) * 83492791
		up[i] = seen[k] or i
		seen[k] = seen[k] or i
	end
	local function find(i)
		while up[i] ~= i do
			up[i] = up[up[i]]
			i = up[i]
		end
		return i
	end
	local tb = KitCodec.triangles(m)
	local tris = {}
	for t = 0, m.nt - 1 do
		local a, b, c = buffer.readu32(tb, t * 12) + 1, buffer.readu32(tb, t * 12 + 4) + 1, buffer.readu32(tb, t * 12 + 8) + 1
		table.insert(tris, { a, b, c })
		up[find(b)] = find(a)
		up[find(c)] = find(a)
	end
	local by, out = {}, {}
	for _, t in tris do
		local r = find(t[1])
		local p = by[r]
		if not p then
			p = { tris = {}, pts = {}, area = 0 }
			by[r] = p
			table.insert(out, p)
		end
		local a, b, c = pos[t[1]], pos[t[2]], pos[t[3]]
		local cross = (b - a):Cross(c - a)
		table.insert(p.tris, { a, b, c, cross })
		p.area += cross.Magnitude / 2
		for _, q in { a, b, c } do
			table.insert(p.pts, q)
		end
	end
	return out
end
-- a loose piece as the block or the rod it is: shape, middle, three axes, size; or nil
function T.read(p: any): any
	local vol = 0
	local o = p.pts[1]
	for _, t in p.tris do
		vol += (t[1] - o):Dot((t[2] - o):Cross(t[3] - o)) / 6
	end
	vol = math.abs(vol)
	-- (its flat sides: where most of it looks)
	local sides = {}
	for _, t in p.tris do
		local a = t[4].Magnitude
		if a > 1e-9 then
			local n = t[4] / a
			local hit = false
			for _, s in sides do
				if math.abs(s.n:Dot(n)) > 0.9995 then
					s.a += a
					hit = true
					break
				end
			end
			if not hit then
				table.insert(sides, { n = n, a = a })
			end
		end
	end
	table.sort(sides, function(a, b)
		return a.a > b.a
	end)
	local best = nil
	local function try(x: any, y: any)
		local z = x:Cross(y)
		if z.Magnitude < 0.99 then
			return
		end
		local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
		for _, q in p.pts do
			for k, ax in { x, y, z } do
				local d = q:Dot(ax)
				lo[k], hi[k] = math.min(lo[k], d), math.max(hi[k], d)
			end
		end
		local s = { hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3] }
		local v = s[1] * s[2] * s[3]
		if v > 1e-9 and (not best or v < best.v) then
			local mid = x * ((lo[1] + hi[1]) / 2) + y * ((lo[2] + hi[2]) / 2) + z * ((lo[3] + hi[3]) / 2)
			best = { v = v, x = x, y = y, z = z, s = s, mid = mid }
		end
	end
	try(V3.new(1, 0, 0), V3.new(0, 1, 0))
	for i = 1, math.min(4, #sides) do
		for j = i + 1, math.min(8, #sides) do
			if math.abs(sides[i].n:Dot(sides[j].n)) < 0.002 then
				try(sides[i].n, sides[j].n)
			end
		end
	end
	if not best then
		return nil
	end
	local r = vol / best.v
	local out = { at = best.mid, x = best.x, y = best.y, z = best.z, s = best.s, r = r, area = p.area }
	if r > 0.86 and r < 1.01 then
		out.shape = "Block"
		return out
	elseif r > 0.5 and r < 0.86 then
		-- (a rod: round about one of its axes; a thin one may be six-sided or narrow a little)
		local thin = { best.s[1], best.s[2], best.s[3] }
		table.sort(thin)
		if (r <= 0.7 or r >= 0.82) and thin[3] < thin[2] * 4 then
			return nil
		end
		for k = 1, 3 do
			local a, b = best.s[k % 3 + 1], best.s[(k + 1) % 3 + 1]
			if math.abs(a - b) < 0.06 * math.max(a, b) and #sides >= 4 then
				local axes = { best.x, best.y, best.z }
				out.shape, out.x, out.y, out.z = "Cylinder", axes[k], axes[k % 3 + 1], axes[(k + 1) % 3 + 1]
				out.s = { best.s[k], a, b }
				return out
			end
		end
	end
	return nil
end
-- a piece with square corners but not one box (a window's frame, a door's three posts): cut along every one of its own
-- planes, and what is inside put together into as few boxes as it takes; nil: it isn't such a one
function T.cut(p: any): { any }?
	local vol = 0
	local o = p.pts[1]
	local lo, hi = o, o
	for _, t in p.tris do
		vol += (t[1] - o):Dot((t[2] - o):Cross(t[3] - o)) / 6
		lo, hi = lo:Min(t[1]):Min(t[2]):Min(t[3]), hi:Max(t[1]):Max(t[2]):Max(t[3])
	end
	vol = math.abs(vol)
	local planes = {}
	for k, ax in { "X", "Y", "Z" } do
		local v = {}
		-- (only where a side of it lies: a rounded edge is no plane)
		for _, t in p.tris do
			local m = t[4].Magnitude
			if m > 1e-9 and math.abs(t[4][ax]) / m > 0.999 then
				table.insert(v, { t[1][ax], m })
			end
		end
		table.sort(v, function(a, b)
			return a[1] < b[1]
		end)
		local near = math.max(0.02, (hi[ax] - lo[ax]) * 0.004)
		local out = {}
		for _, q in v do
			local last = out[#out]
			if last and q[1] - last.at < near then
				last.a += q[2]
			else
				table.insert(out, { at = q[1], a = q[2] })
			end
		end
		planes[k] = out
		if #out < 2 or #out > 14 then
			return nil
		end
	end
	local function inside(q: any): boolean
		local d = V3.new(0.5773, 0.6123, 0.5401)
		local n = 0
		for _, t in p.tris do
			local e1, e2 = t[2] - t[1], t[3] - t[1]
			local h = d:Cross(e2)
			local a = e1:Dot(h)
			if math.abs(a) > 1e-12 then
				local s = q - t[1]
				local u = s:Dot(h) / a
				if u >= 0 and u <= 1 then
					local c = s:Cross(e1)
					local v = d:Dot(c) / a
					if v >= 0 and u + v <= 1 and e2:Dot(c) / a > 0 then
						n += 1
					end
				end
			end
		end
		return n % 2 == 1
	end
	local X, Y, Z = planes[1], planes[2], planes[3]
	local full = {}
	local function id(i, j, k)
		return i * 400 + j * 20 + k
	end
	for i = 1, #X - 1 do
		for j = 1, #Y - 1 do
			for k = 1, #Z - 1 do
				full[id(i, j, k)] = inside(V3.new((X[i].at + X[i + 1].at) / 2 + 1e-4, (Y[j].at + Y[j + 1].at) / 2 - 1e-4, (Z[k].at + Z[k + 1].at) / 2 + 2e-4)) or nil
			end
		end
	end
	local out, sum = {}, 0
	for _ = 1, 24 do
		local best = nil
		for i = 1, #X - 1 do
			for j = 1, #Y - 1 do
				for k = 1, #Z - 1 do
					if not full[id(i, j, k)] then
						continue
					end
					for order = 1, 2 do
						local i1, j1, k1 = i, j, k
						local function free(a, b, c)
							for u = i, a do
								for v = j, b do
									for w = k, c do
										if not full[id(u, v, w)] then
											return false
										end
									end
								end
							end
							return true
						end
						for turn = 1, 3 do
							local which = if order == 1 then turn else 4 - turn
							if which == 1 then
								while i1 < #X - 1 and free(i1 + 1, j1, k1) do
									i1 += 1
								end
							elseif which == 2 then
								while j1 < #Y - 1 and free(i1, j1 + 1, k1) do
									j1 += 1
								end
							else
								while k1 < #Z - 1 and free(i1, j1, k1 + 1) do
									k1 += 1
								end
							end
						end
						local a, b = V3.new(X[i].at, Y[j].at, Z[k].at), V3.new(X[i1 + 1].at, Y[j1 + 1].at, Z[k1 + 1].at)
						local v = (b.X - a.X) * (b.Y - a.Y) * (b.Z - a.Z)
						if not best or v > best.v then
							best = { v = v, a = a, b = b, i = i, j = j, k = k, i1 = i1, j1 = j1, k1 = k1 }
						end
					end
				end
			end
		end
		if not best then
			break
		end
		for u = best.i, best.i1 do
			for v = best.j, best.j1 do
				for w = best.k, best.k1 do
					full[id(u, v, w)] = nil
				end
			end
		end
		sum += best.v
		local z = best.b - best.a
		table.insert(out, { shape = "Block", at = (best.a + best.b) / 2, s = { z.X, z.Y, z.Z }, x = V3.new(1, 0, 0), y = V3.new(0, 1, 0), z = V3.new(0, 0, 1), area = 2 * (z.X * z.Y + z.Y * z.Z + z.X * z.Z) })
	end
	if next(full) or #out == 0 or math.abs(sum - vol) > vol * 0.12 then
		return nil
	end
	return out
end

-- fewer of them: two that lie in one line (or nearly) become one, and what hardly shows is left out
local function square(q: any): boolean
	return q.shape == "Block" and math.max(math.abs(q.x.X), math.abs(q.x.Y), math.abs(q.x.Z)) > 0.9999 and math.max(math.abs(q.y.X), math.abs(q.y.Y), math.abs(q.y.Z)) > 0.9999
end
local function bounds(q: any): (any, any)
	local h = V3.new(0, 0, 0)
	for k, ax in { q.x, q.y, q.z } do
		h += V3.new(math.abs(ax.X), math.abs(ax.Y), math.abs(ax.Z)) * q.s[k] / 2
	end
	return q.at - h, q.at + h
end
local function seen(s: any): number
	return s.X * s.Y + s.Y * s.Z + s.X * s.Z
end
function T.box(lo: any, hi: any): any
	local z = hi - lo
	return { shape = "Block", at = (lo + hi) / 2, s = { z.X, z.Y, z.Z }, x = V3.new(1, 0, 0), y = V3.new(0, 1, 0), z = V3.new(0, 0, 1), lo = lo, hi = hi, sq = true }
end
-- as few as `most`, in whole steps, so a row of windows stays even: either all of one size go, or all that stand in one
-- row become one strip (never across more than it covers already), whichever changes the least of what is seen
local function key(...): string
	local t = {}
	for _, x in { ... } do
		table.insert(t, tostring(math.floor(x / 0.04 + 0.5)))
	end
	return table.concat(t, ":")
end
function T.fewer(list: { any }, most: number): { any }
	local L = {}
	for _, q in list do
		local lo, hi = bounds(q)
		if square(q) then
			table.insert(L, T.box(lo, hi))
		else
			local c = table.clone(q)
			c.lo, c.hi = lo, hi
			table.insert(L, c)
		end
	end
	while #L > most do
		local best, drop, rows = math.huge, nil, nil
		local class = {}
		for i, q in L do
			local z = q.hi - q.lo
			local k = key(z.X, z.Y, z.Z)
			class[k] = class[k] or {}
			table.insert(class[k], i)
		end
		for _, c in class do
			if #c < #L then
				local cost = 0
				for _, i in c do
					cost += seen(L[i].hi - L[i].lo)
				end
				if cost / #c < best then
					best, drop, rows = cost / #c, c, nil
				end
			end
			if #c > 1 and L[c[1]].sq then
				for _, ax in { "X", "Y", "Z" } do
					local by = {}
					for _, i in c do
						local m = L[i].at
						local k = key(if ax == "X" then 0 else m.X, if ax == "Y" then 0 else m.Y, if ax == "Z" then 0 else m.Z)
						by[k] = by[k] or {}
						table.insert(by[k], i)
					end
					local more, less, all = 0, 0, {}
					for _, row in by do
						local lo, hi, was = L[row[1]].lo, L[row[1]].hi, 0
						for _, i in row do
							lo, hi = lo:Min(L[i].lo), hi:Max(L[i].hi)
							was += seen(L[i].hi - L[i].lo)
						end
						more += math.max(0, seen(hi - lo) - was)
						less += #row - 1
						table.insert(all, row)
					end
					if less > 0 and more * 2.2 / less < best then
						best, drop, rows = more * 2.2 / less, nil, all
					end
				end
			end
		end
		local gone, new = {}, {}
		if rows then
			for _, row in rows do
				local lo, hi = L[row[1]].lo, L[row[1]].hi
				for _, i in row do
					gone[i] = true
					lo, hi = lo:Min(L[i].lo), hi:Max(L[i].hi)
				end
				table.insert(new, T.box(lo, hi))
			end
		elseif drop then
			for _, i in drop do
				gone[i] = true
			end
		else
			-- (all of one size, in no row: the last ones go)
			gone[#L] = true
		end
		for i, q in L do
			if not gone[i] then
				table.insert(new, q)
			end
		end
		L = new
	end
	table.sort(L, function(p, q)
		return seen(p.hi - p.lo) > seen(q.hi - q.lo)
	end)
	return L
end

local rolesOf, pieceOf = {}, {}
for role, e in Data.roles do
	for _, pc in e.p or {} do
		rolesOf[pc[1]] = role
		pieceOf[pc[1]] = pc
	end
end
T.meshes = {}
for _, e in KitCodec.entries("world") do
	local name = e[1]
	local row = Sizes[name]
	local size = if row then V3.new(row[4], row[5], row[6]) else nil
	if size then
		local list, all, known = {}, 0, 0
		for _, p in T.loose(e, size) do
			all += p.area
			local q = T.read(p)
			if q then
				known += p.area
				table.insert(list, q)
			else
				local cut = T.cut(p)
				if cut then
					known += p.area
					for _, c in cut do
						table.insert(list, c)
					end
				else
					table.insert(list, { area = p.area })
				end
			end
		end
		T.meshes[name] = { name = name, size = size, list = list, entry = e, known = known / math.max(1e-9, all), role = rolesOf[name] }
	end
end
if LIST and process.args[2] then
	local m = T.meshes[process.args[2]]
	print(m.name, m.size, m.role)
	for _, q in m.list do
		print(q.shape, q.at and string.format("at %.2f %.2f %.2f  size %.2f %.2f %.2f", q.at.X, q.at.Y, q.at.Z, q.s[1], q.s[2], q.s[3]) or q.area, q.x)
	end
elseif LIST then
	local names = {}
	for n in T.meshes do
		table.insert(names, n)
	end
	table.sort(names)
	for _, n in names do
		local m = T.meshes[n]
		print(string.format("%-34s %3d pieces  %3.0f%% blocks and rods", n, #m.list, m.known * 100))
	end
end

-- ── written down ──
local LEVELS = { 24, 12, 6 } -- (near, farther, far: SolidKit.NEAR says from where)
-- a window's frame farther off: one plate a window behind its glass instead of four bars round it, and its middle bar
local function plates(m: any, bars: boolean): { any }?
	local glass = T.meshes[string.match(m.name, "^(windows_.+)__frame$") or ""]
	local a, b = pieceOf[m.name], glass and pieceOf[glass.name]
	if not glass or not a or not b then
		return nil
	end
	local d = m.size.Z / a[8] -- (how deep the part is they are laid on)
	local front = (b[5] - b[8] / 2 - a[5]) * d + 0.05
	local out, used = {}, {}
	for _, g in glass.list do
		local glo, ghi = bounds(g)
		-- (the bars that touch this pane's edge)
		local lo, hi, n = nil, nil, 0
		local shift = V3.new((b[3] - a[3]) * glass.size.X / b[6], (b[4] - a[4]) * glass.size.Y / b[7], 0)
		glo, ghi = glo + shift, ghi + shift
		for i, q in m.list do
			local qlo, qhi = bounds(q)
			if qlo.X < ghi.X + 0.1 and qhi.X > glo.X - 0.1 and qlo.Y < ghi.Y + 0.1 and qhi.Y > glo.Y - 0.1 then
				local mid = q.at
				if mid.X > glo.X + 0.3 and mid.X < ghi.X - 0.3 and mid.Y > glo.Y + 0.3 and mid.Y < ghi.Y - 0.3 then
					if bars then
						table.insert(out, q)
					end
				else
					n += 1
					lo, hi = if lo then lo:Min(qlo) else qlo, if hi then hi:Max(qhi) else qhi
				end
				used[i] = true
			end
		end
		if n ~= 4 then
			return nil
		end
		table.insert(out, T.box(V3.new(lo.X, lo.Y, front), V3.new(hi.X, hi.Y, math.max(hi.Z, front + 0.05))))
	end
	return out
end
local DIGITS = ""
for c = 35, 126 do
	if c ~= 92 then
		DIGITS ..= string.char(c)
	end
end
local function two(x: number): string
	local v = math.clamp(math.floor(x + 0.5), 0, 8280)
	return DIGITS:sub(v // 91 + 1, v // 91 + 1) .. DIGITS:sub(v % 91 + 1, v % 91 + 1)
end
local function row(list: { any }, size: any): string
	local out = {}
	for _, q in list do
		local plain = square(q)
		if plain then
			local lo, hi = bounds(q)
			q = T.box(lo, hi)
		end
		local t = (if plain then "B" elseif q.shape == "Block" then "b" elseif q.shape == "Ball" then "o" else "c")
		for k, ax in { "X", "Y", "Z" } do
			t ..= two((q.at[ax] / size[ax] + 1) * 4140)
		end
		if plain then
			for k, ax in { "X", "Y", "Z" } do
				t ..= two(q.s[k] / size[ax] * 4140)
			end
		else
			-- (a turned one is as long as its own way is, whatever box it lies in: in parts of the longest side)
			for k = 1, 3 do
				t ..= two(q.s[k] / math.max(size.X, size.Y, size.Z) * 4140)
			end
			for _, v in { q.x, q.y } do
				t ..= two((v.X + 1) * 4140) .. two((v.Y + 1) * 4140) .. two((v.Z + 1) * 4140)
			end
		end
		table.insert(out, t)
	end
	return table.concat(out)
end
T.leaf = { foliage = true }
if not LIST then
	local names = {}
	for n, m in T.meshes do
		if m.known > 0.985 or T.leaf[n] then
			table.insert(names, n)
		end
	end
	table.sort(names)
	local lines = {
		"-- MADE BY tools/blender/box_props.luau, never by hand: the world kit's meshes that are boxes and rods, piece by piece as",
		"-- they are (Hunter/SolidKit reads it before PropSolids): { near, farther, far }, each a row of shapes.",
		"return {",
	}
	local count = { 0, 0, 0 }
	for _, n in names do
		local m = T.meshes[n]
		local list = {}
		for _, q in m.list do
			if q.shape then
				table.insert(list, q)
			end
		end
		if T.leaf[n] then
			list = {}
			for _, p in T.loose(m.entry, m.size) do
				local lo, hi = p.pts[1], p.pts[1]
				for _, q in p.pts do
					lo, hi = lo:Min(q), hi:Max(q)
				end
				local b = T.box(lo, hi)
				b.shape, b.sq = "Ball", false
				table.insert(list, b)
			end
		end
		local said, have = {}, {}
		for i, most in LEVELS do
			local l
			if i > 1 or #list > most then
				l = plates(m, i == 1)
				if l and i > 1 and #l <= most / 2 then
					l = plates(m, true)
				end
			end
			if not l or #l > most * 2 then
				l = T.fewer(l or list, most)
			end
			count[i] += #l
			local t = row(l, m.size)
			have[i] = t
			said[i] = if i > 1 and t == have[i - 1] then "0" else string.format("%q", t)
		end
		table.insert(lines, string.format("\t[%q] = { %s },", n, table.concat(said, ", ")))
	end
	table.insert(lines, "}")
	fs.writeFile("src/shared/Hunter/PropShapes.luau", table.concat(lines, "\n") .. "\n")
	print(#names, "meshes", count[1], count[2], count[3], "shapes")
end
return T
