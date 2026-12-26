--[[
	A MESH OUT OF BLOCKS AND WEDGES (Hunter/MeshWedges): a cube, a ball, a haircut and a blade. Each is
	looked at from six sides, as it is and as its pieces: the outline has to be the same, the surface has
	to be where it was, with no hole in it, and there may be no more pieces than were asked for.
		lune run tests/mesh_wedges_check
]]
local process = require("@lune/process")
local Loader = require("./loader")
local roblox: any = require("@lune/roblox")
process.env.LIFESIM_PACK = "BitLeveling"
local Lib = require("./pose_lib")
local shared: any = Lib.setup()
local V3, CFrame = roblox.Vector3.new, roblox.CFrame
local MeshWedges = Loader.require(shared.Hunter.MeshWedges)
local KitCodec = Loader.require(shared.Hunter.KitCodec)
local Garb = Loader.require(shared.Hunter.Garb)

local fails = 0
local function check(ok: any, what: string)
	print((if ok then "  ok    " else "  FAIL  ") .. what)
	if not ok then fails += 1 end
end

-- ── a picture of how deep each pixel is, from one of six sides ────────────────
local N = 72
local VIEWS = { { 1, 2, 3, 1 }, { 1, 2, 3, -1 }, { 3, 2, 1, 1 }, { 3, 2, 1, -1 }, { 1, 3, 2, 1 }, { 1, 3, 2, -1 } }
local function comp(v: any, k: number): number return if k == 1 then v.X elseif k == 2 then v.Y else v.Z end
local function deep(tris: { any }, view: any, mid: any, half: number): { number }
	local D = table.create(N * N, math.huge)
	local function to(v: any): (number, number, number)
		local d = v - mid
		return (comp(d, view[1]) / half * 0.5 + 0.5) * N, (comp(d, view[2]) / half * 0.5 + 0.5) * N, comp(d, view[3]) * view[4]
	end
	for _, t in tris do
		local ax, ay, az = to(t[1]); local bx, by, bz = to(t[2]); local cx, cy, cz = to(t[3])
		local w = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
		if math.abs(w) < 1e-9 then continue end
		for y = math.max(0, math.min(ay, by, cy) // 1), math.min(N - 1, math.max(ay, by, cy) // 1) do
			for x = math.max(0, math.min(ax, bx, cx) // 1), math.min(N - 1, math.max(ax, bx, cx) // 1) do
				local px, py = x + 0.5, y + 0.5
				local v = ((bx - px) * (cy - py) - (by - py) * (cx - px)) / w
				local u = ((cx - px) * (ay - py) - (cy - py) * (ax - px)) / w
				if v >= -1e-6 and u >= -1e-6 and u + v <= 1 + 1e-6 then
					local z = v * az + u * bz + (1 - u - v) * cz
					local i = y * N + x + 1
					if z < D[i] then D[i] = z end
				end
			end
		end
	end
	return D
end
local BOX = { { 1, 2, 4 }, { 1, 4, 3 }, { 5, 7, 8 }, { 5, 8, 6 }, { 1, 5, 6 }, { 1, 6, 2 }, { 3, 4, 8 }, { 3, 8, 7 }, { 1, 3, 7 }, { 1, 7, 5 }, { 2, 6, 8 }, { 2, 8, 4 } }
local RAMP = { { 1, 2, 4 }, { 1, 4, 3 }, { 1, 5, 6 }, { 1, 6, 2 }, { 3, 4, 6 }, { 3, 6, 5 }, { 1, 3, 5 }, { 2, 6, 4 } }
local function solids(pieces: { any }): { any }
	local out = {}
	for _, p in pieces do
		local s, at = p.size / 2, p.cframe
		local c = {}
		if p.shape == "Wedge" then
			for _, v in { V3(-1, -1, -1), V3(1, -1, -1), V3(-1, -1, 1), V3(1, -1, 1), V3(-1, 1, 1), V3(1, 1, 1) } do table.insert(c, at * (v * s)) end
		else
			for i = 0, 7 do table.insert(c, at * (V3(if i % 2 == 0 then -1 else 1, if i // 2 % 2 == 0 then -1 else 1, if i // 4 == 0 then -1 else 1) * s)) end
		end
		for _, t in if p.shape == "Wedge" then RAMP else BOX do table.insert(out, { c[t[1]], c[t[2]], c[t[3]] }) end
	end
	return out
end

-- -> the outline that is right (both of either), holes in what should be whole, the surface's middle error
local function compare(pos: { any }, tri: { number }, pieces: { any }): (number, number, number)
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	local T = {}
	for i = 1, #tri, 3 do
		local a, b, c = pos[tri[i]], pos[tri[i + 1]], pos[tri[i + 2]]
		table.insert(T, { a, b, c })
		lo, hi = lo:Min(a):Min(b):Min(c), hi:Max(a):Max(b):Max(c)
	end
	local mid, half = (lo + hi) / 2, math.max(hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z) * 0.55
	local P = solids(pieces)
	local both, either, holes, inside, err = 0, 0, 0, 0, 0
	for _, view in VIEWS do
		local A, B = deep(T, view, mid, half), deep(P, view, mid, half)
		for y = 0, N - 1 do
			for x = 0, N - 1 do
				local i = y * N + x + 1
				local a, b = A[i] < math.huge, B[i] < math.huge
				if a and b then both += 1 end
				if a or b then either += 1 end
				-- (well inside: what's round it is there too)
				if a and x > 1 and x < N - 2 and y > 1 and y < N - 2 and A[i - 2] < math.huge and A[i + 2] < math.huge and A[i - 2 * N] < math.huge and A[i + 2 * N] < math.huge then
					inside += 1
					if not b then holes += 1 else err += math.abs(A[i] - B[i]) end
				end
			end
		end
	end
	return both / either, holes / math.max(1, inside), err / math.max(1, inside) / (hi - lo).Magnitude
end
local function try(name: string, pos: { any }, tri: { number }, most: number, need: { number }, more: any?): { any }
	local t0 = os.clock()
	local o = more or {}
	o.most = most
	local pieces = MeshWedges.pieces(pos, tri, o)
	local ms = (os.clock() - t0) * 1000
	local n = { Block = 0, Wedge = 0 }
	for _, p in pieces do n[p.shape] += 1 end
	local out, holes, err = compare(pos, tri, pieces)
	check(#pieces <= most and #pieces > 0 and out >= need[1] and holes <= need[2] and err <= need[3],
		string.format("%s: %d triangles in %d pieces of %d (%d blocks, %d wedges), outline %.1f%%, holes %.2f%%, surface off by %.2f%% of its size, %.0f ms", name, #tri // 3, #pieces, most, n.Block, n.Wedge, out * 100, holes * 100, err * 100, ms))
	return pieces
end

-- ── a cube: six thin blocks, to the hair ──────────────────────────────────────
do
	local pos, tri = {}, {}
	for i = 0, 7 do table.insert(pos, V3(if i % 2 == 0 then -1 else 1, if i // 2 % 2 == 0 then -1 else 1, if i // 4 == 0 then -1 else 1) * 1.5) end
	for _, t in BOX do
		-- (turned to face out)
		local a, b, c = pos[t[1]], pos[t[2]], pos[t[3]]
		local out = (b - a):Cross(c - a):Dot(a + b + c) > 0
		for _, k in if out then t else { t[1], t[3], t[2] } do table.insert(tri, k) end
	end
	local got = try("a cube", pos, tri, 40, { 0.999, 0, 0.001 })
	local blocks = 0
	for _, p in got do if p.shape == "Block" and (p.size - V3(p.size.X, 3, 3)).Magnitude < 1e-3 then blocks += 1 end end
	check(#got == 6 and blocks == 6, "  each of its six sides is one block")
	local inside = true
	for _, t in solids(got) do
		for _, v in t do inside = inside and math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) < 1.5 + 1e-3 end
	end
	check(inside, "  and nothing of them stands out past it")
end

-- ── a ball ────────────────────────────────────────────────────────────────────
local function ball(r: number, a: number, b: number): ({ any }, { number }, { number })
	local pos, tri, shade = {}, {}, {}
	for i = 0, b do
		for j = 0, a - 1 do
			local u, v = i / b * math.pi, j / a * math.pi * 2
			table.insert(pos, V3(math.sin(u) * math.cos(v), math.cos(u), math.sin(u) * math.sin(v)) * r)
			table.insert(shade, i / b)
		end
	end
	for i = 0, b - 1 do
		for j = 0, a - 1 do
			local p, q = i * a + j + 1, i * a + (j + 1) % a + 1
			for _, k in { p, q, q + a, p, q + a, p + a } do table.insert(tri, k) end
		end
	end
	return pos, tri, shade
end
do
	local pos, tri, shade = ball(2, 32, 20)
	try("a ball", pos, tri, 300, { 0.97, 0, 0.006 })
	local got = try("a ball, few pieces", pos, tri, 80, { 0.93, 0.003, 0.022 }, { shade = shade })
	local top, low = 0, 1
	for _, p in got do
		if p.cframe.Position.Y > 1.2 then top = math.max(top, p.shade) elseif p.cframe.Position.Y < -1.2 then low = math.min(low, p.shade) end
	end
	check(top < 0.45 and low > 0.55, string.format("  a piece has the shade of its own place (%.2f at the top at most, %.2f at the bottom at least)", top, low))
	local big = {}
	for i, p in pos do big[i] = p * 40 + V3(1000, 50, -300) end
	try("the same ball, eighty studs across and far away", big, tri, 80, { 0.93, 0.004, 0.022 })
end

-- ── a haircut (Hunter/GarbFar's near shape of it), forty locks as one skin over the head ───────────
local GarbFar = Loader.require(shared.Hunter.GarbFar)
for _, e in { { "hair_side_swept", 0.88 }, { "hair_messy", 0.87 }, { "hair_long_wavy", 0.85 }, { "hair_long_layers", 0.80 }, { "hair_twintails", 0.82 } } do
	local name = e[1] .. ".main"
	local s, row = Garb.shape(name), Garb.row(name)
	local at, size = V3(row[7], row[8], row[9]), V3(row[10], row[11], row[12])
	local pos, tri = {}, {}
	for i, p in s.pos do pos[i] = p * size end
	for i = 0, s.nt * 3 - 1 do tri[i + 1] = buffer.readu32(s.tri, i * 4) + 1 end
	local f = GarbFar.shape(name, 1)
	local near = {}
	for i = 1, f.nv do near[i] = V3(f.x[i], f.y[i], f.z[i]) * size end
	for _, most in { 200, 120 } do
		local t0 = os.clock()
		local got = MeshWedges.pieces(near, f.tri, { most = most, thick = 0.05, skin = true, core = { at = V3(0, 0, 0) - at, half = V3(0.6, 0.62, 0.6) } })
		local ms = (os.clock() - t0) * 1000
		local out, holes, err = compare(pos, tri, got)
		-- the face: no more of it covered than the haircut itself covers (Head's space: it looks along -Z)
		local own = {}
		for i = 1, #tri, 3 do table.insert(own, { pos[tri[i]], pos[tri[i + 1]], pos[tri[i + 2]] }) end
		local eyes = V3(0, -0.13, 0) - at
		local function covered(T: { any }): number
			local n = 0
			for i, z in deep(T, VIEWS[1], eyes, 0.33) do
				if z < -0.3 and (i - 1) // N > N * 0.17 and (i - 1) // N < N * 0.83 then n += 1 end
			end
			return n / (N * N * 0.66) * 100
		end
		local face, was = covered(solids(got)), covered(own)
		check(#got <= most and out >= (e[2] :: number) - (if most < 200 then 0.02 else 0) and holes <= 0.02 and err <= 0.065 and face <= was + (if most < 200 then 15 else 6),
			string.format("%s in %d pieces of %d: outline %.1f%%, holes %.2f%%, off by %.2f%%, %.0f%% of the face covered (%.0f%% as it's cut), %.0f ms", e[1], #got, most, out * 100, holes * 100, err * 100, face, was, ms))
	end
end

-- ── a blade, with its own colours ─────────────────────────────────────────────
do
	local rows = KitCodec.arms()
	local names = {}
	for n in rows do table.insert(names, n) end
	table.sort(names)
	local WeaponKit = Loader.require(shared.Hunter.WeaponKit)
	for _, id in { "gatebreaker_claymore", "thousand_cut" } do
		for _, m in WeaponKit.design(id).meshes do
			if m.piece ~= "blade" then continue end
			local mesh = KitCodec.load(rows[m.mesh])
			local pos, tri = {}, {}
			for i = 0, mesh.nv - 1 do
				local x, y, z = KitCodec.position(mesh, i)
				pos[i + 1] = V3(x * m.size.X, y * m.size.Y, z * m.size.Z)
			end
			local b = KitCodec.triangles(mesh)
			for i = 0, mesh.nt * 3 - 1 do tri[i + 1] = buffer.readu32(b, i * 4) + 1 end
			try(id .. "'s blade", pos, tri, 60, { 0.86, 0.02, 0.01 })
		end
	end
	-- colours: a piece has its triangle's
	local pos, tri = ball(1, 16, 10)
	local faces = {}
	for i = 1, #tri // 3 do faces[i] = if pos[tri[i * 3 - 2]].Y + pos[tri[i * 3 - 1]].Y + pos[tri[i * 3]].Y > 0 then 1 else 2 end
	local wrong = 0
	local got = MeshWedges.pieces(pos, tri, { most = 120, faces = faces })
	for _, p in got do
		local y = p.cframe.Position.Y
		if y > 0.35 and p.colour ~= 1 or y < -0.35 and p.colour ~= 2 then wrong += 1 end
	end
	check(#got > 40 and wrong == 0, "a piece keeps the colour of its own triangles")
end

-- ── what may not break it ─────────────────────────────────────────────────────
check(#MeshWedges.pieces({}, {}, {}) == 0, "nothing in, nothing out")
do
	local flat = { V3(0, 0, 0), V3(1, 0, 0), V3(2, 0, 0), V3(0, 0, 0), V3(0, 0, 0) }
	check(#MeshWedges.pieces(flat, { 1, 2, 3, 1, 4, 5 }, { most = 10 }) == 0, "a line and a point have no pieces")
	local pos, tri = ball(1, 24, 16)
	local few = MeshWedges.pieces(pos, tri, { most = 3 })
	check(#few >= 1 and #few <= 3, "three pieces when three are asked for")
	local ok = true
	for _, p in MeshWedges.pieces(pos, tri, { most = 90 }) do
		local s, c = p.size, p.cframe
		ok = ok and s.X > 0 and s.Y > 0 and s.Z > 0 and c.Position.X == c.Position.X and math.abs(c.RightVector:Cross(c.UpVector):Dot(-c.LookVector) - 1) < 1e-3
	end
	check(ok, "every piece has a size, and is turned but never mirrored")
end
print(if fails == 0 then "mesh_wedges_check: all ok" else "mesh_wedges_check: " .. fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
