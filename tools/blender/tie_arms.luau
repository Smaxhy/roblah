--[[
	WEAPONS THAT STAY IN ONE PIECE. Where no mesh may be built a weapon is drawn with Roblox's own shapes
	(Hunter/SolidKit, fitted by fit_arms.py), and only the ones that count most: a chain lost its links that way,
	and the lantern at its end floated below the hand. This looks at every weapon as a player sees it (your own:
	full; somebody else's: lite), finds the lumps that hang free though the mesh is one piece there, and writes the
	rods that join them (Hunter/WeaponSolids/Ties).
		lune run tools/blender/tie_arms            writes them (a minute)
		lune run tools/blender/tie_arms check      says what still hangs free, with the rods there are
	After every fit_arms.py: the shapes it chose decide where rods are needed.
]]
local process = require("@lune/process")
process.env.LIFESIM_PACK = "BitLeveling"
local Loader = require("../../tests/loader")
local Lib = require("../../tests/pose_lib")
local shared: any = Lib.setup()
local Vector3 = require("@lune/roblox").Vector3
local WK = Loader.require(shared.Hunter.WeaponKit)
local SK = Loader.require(shared.Hunter.SolidKit)
local KC = Loader.require(shared.Hunter.KitCodec)
local check_ = process.args[1] == "check"
SK.ties(if check_ then nil else {}) -- (without the rods of before)
local entry = {}
for _, r in KC.arms() do entry[r[1]] = r end
local ids = {}
for id in WK.lines do table.insert(ids, id) end
table.sort(ids)
local CELL, NEAR = 0.1, 0.13
local function key(x, y, z) return x * 1048576 + y * 1024 + z end
local n, count, ties = 0, 0, {} :: any
for _, id in ids do
	local d = WK.design(id)
	for _, arm in { "R", "L" } do
		local name = if arm == "L" then id .. "@L" else id
		local whole = SK.armOf(name, "full")
		if not whole then continue end
		-- the mesh as cells
		local cells = {}
		local function put(x, y, z) cells[key(math.floor(x / CELL) + 512, math.floor(y / CELL) + 512, math.floor(z / CELL) + 512)] = 0 end
		for _, m in d.meshes do
			local e = entry[m.mesh]
			if m.arm ~= arm or not e then continue end
			local a = KC.arrays(KC.load(e))
			local s = m.size
			local P = {}
			for i, p in a.positions do P[i] = { p[1] * s.X + m.at[1], p[2] * s.Y + m.at[2], p[3] * s.Z + m.at[3] } end
			for _, q in a.triangles do
				local A, B, C = P[q[1]], P[q[2]], P[q[3]]
				local L = math.max(math.abs(A[1] - B[1]) + math.abs(A[2] - B[2]) + math.abs(A[3] - B[3]), math.abs(A[1] - C[1]) + math.abs(A[2] - C[2]) + math.abs(A[3] - C[3]), math.abs(C[1] - B[1]) + math.abs(C[2] - B[2]) + math.abs(C[3] - B[3]))
				local st = math.clamp(math.ceil(L / 0.08), 1, 40)
				for i = 0, st do for j = 0, st - i do
					local u, v = i / st, j / st
					local w = 1 - u - v
					put(A[1] * w + B[1] * u + C[1] * v, A[2] * w + B[2] * u + C[2] * v, A[3] * w + B[3] * u + C[3] * v)
				end end
			end
		end
		local comp = 0
		for c0, v in cells do
			if v ~= 0 then continue end
			comp += 1
			local st = { c0 }
			cells[c0] = comp
			while #st > 0 do
				local c = table.remove(st)
				for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
					local q = c + dx * 1048576 + dy * 1024 + dz
					if cells[q] == 0 then cells[q] = comp; table.insert(st, q) end
				end end end
			end
		end
		for _, lv in { "full", "lite" } do
			n += 1
			local text = ""
			-- (a rod takes the place of what counts least, and that can leave another gap: until it holds)
			for _ = 1, 6 do
				local list = {}
				for g, l in SK.armOf(name, lv) do for _, s in l do table.insert(list, { s = s, g = g }) end end
				for _, e in list do
					local z = e.s.size
					local pts = {}
					local function steps(x) return 2 * math.clamp(math.ceil(x / 0.2), 1, 8) end
					local nx, ny, nz = steps(z.X), steps(z.Y), steps(z.Z)
					for i = 0, nx do for j = 0, ny do for q = 0, nz do
						local sx, sy, sz = i / nx - 0.5, j / ny - 0.5, q / nz - 0.5
						if e.s.shape == "Cylinder" and sy * sy + sz * sz > 0.26 then continue end
						if e.s.shape == "Ball" and sx * sx + sy * sy + sz * sz > 0.26 then continue end
						table.insert(pts, e.s.cframe * Vector3.new(sx * z.X, sy * z.Y, sz * z.Z))
					end end end
					e.pts, e.inv, e.h, e.rad = pts, e.s.cframe:Inverse(), z / 2, z.Magnitude / 2
					e.at = e.s.cframe.Position
					-- which mesh piece it stands for
					local vote = {}
					for _, p in pts do
						local cx, cy, cz = math.floor(p.X / CELL) + 512, math.floor(p.Y / CELL) + 512, math.floor(p.Z / CELL) + 512
						for dx = -1, 1 do for dy = -1, 1 do for dz = -1, 1 do
							local v = cells[key(cx + dx, cy + dy, cz + dz)]
							if v then vote[v] = (vote[v] or 0) + 1 end
						end end end
					end
					local best, most = 0, 0
					for v, c in vote do if c > most then best, most = v, c end end
					e.mesh = best
				end
				local function gap(a, b, near)
					if near and (a.at - b.at).Magnitude - a.rad - b.rad > near then
						return 9
					end
					local g, from, to = 9, nil, nil
					for _, w in { { a, b }, { b, a } } do
						for _, p in w[1].pts do
							local q = w[2].inv * p
							local h = w[2].h
							local x, y, z = math.max(0, math.abs(q.X) - h.X), math.max(0, math.abs(q.Y) - h.Y), math.max(0, math.abs(q.Z) - h.Z)
							local far = math.sqrt(x * x + y * y + z * z)
							if far < g then
								g, from, to = far, p, w[2].s.cframe * Vector3.new(math.clamp(q.X, -h.X, h.X), math.clamp(q.Y, -h.Y, h.Y), math.clamp(q.Z, -h.Z, h.Z))
							end
						end
					end
					return g, from, to
				end
				-- lumps: what touches is one
				local root = {}
				for i in list do root[i] = i end
				local function find(i) while root[i] ~= i do i = root[i] end return i end
				local pairs_ = {}
				for i = 1, #list do for j = i + 1, #list do
					if find(i) ~= find(j) and gap(list[i], list[j], NEAR) <= NEAR then root[find(j)] = find(i) end
				end end
				for i = 1, #list do for j = i + 1, #list do
					local a, b = list[i], list[j]
					if find(i) ~= find(j) and a.mesh ~= 0 and a.mesh == b.mesh then
						local g, p, q = gap(a, b)
						table.insert(pairs_, { g = g, a = i, b = j, p = p, q = q })
					end
				end end
				table.sort(pairs_, function(x, y) return x.g < y.g end)
				local rows = {}
				for _, e in pairs_ do
					local ra, rb = find(e.a), find(e.b)
					if ra == rb then continue end
					root[rb] = ra
					if e.g < 0.16 then continue end
					-- (as thick as the thinner of the two it joins, and painted as the smaller one)
					local function mid(o) local z = { o.s.size.X, o.s.size.Y, o.s.size.Z }; table.sort(z); return z[2] end
					local a, b = list[e.a], list[e.b]
					local of_ = if a.s.size.X * a.s.size.Y * a.s.size.Z < b.s.size.X * b.s.size.Y * b.s.size.Z then a else b
					local w = math.clamp(math.min(mid(a), mid(b)) * 0.6, 0.05, 0.14)
					local function t(x) return tostring(math.floor(x * 1000 + 0.5)) end
					table.insert(rows, table.concat({ of_.g, t(e.p.X), t(e.p.Y), t(e.p.Z), t(e.q.X), t(e.q.Y), t(e.q.Z), t(w), t(of_.s.tone or 1) }, " "))
				end
				if #rows > 0 then
					text ..= (if text == "" then "" else ";") .. table.concat(rows, ";")
				end
				if #rows == 0 or check_ then
					break
				end
				SK.ties({ [name] = { [lv] = text } })
			end
			SK.ties(if check_ then nil else {})
			if text ~= "" then
				ties[name] = ties[name] or {}
				ties[name][lv] = text
				count += 1
			end
		end
	end
end
local names = {}
for name in ties do table.insert(names, name) end
table.sort(names)
local lines = {
	"-- MADE BY tools/blender/tie_arms.luau, never by hand: where a weapon as Roblox's own shapes (Hunter/SolidKit)",
	"-- would hang in the air in two halves, though its mesh is one piece: the rods that hold it together. For each",
	"-- level: piece, from x y z, to x y z, how thick, tone; all in thousandths.",
	"return {",
}
for _, name in names do
	local t = ties[name]
	local has = {}
	for _, lv in { "full", "lite" } do
		if t[lv] then
			table.insert(has, string.format("%s = %q", lv, t[lv]))
		end
	end
	table.insert(lines, string.format("\t[%q] = { %s },", name, table.concat(has, ", ")))
end
table.insert(lines, "}")
print(string.format("%d weapons looked at, %d need rods, on %d looks", n // 2, #names, count))
if not check_ then
	require("@lune/fs").writeFile("src/shared/Hunter/WeaponSolids/Ties.luau", table.concat(lines, "\n") .. "\n")
elseif count > 0 then
	print(table.concat(names, " "))
	process.exit(1)
end
