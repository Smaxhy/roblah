--!native
--!optimize 2
--[[
	THE SHAPES UNDER THE WORLD (films "system", "systemend", "inherit" and client/Beneath/GateScene): black stone, old
	metal, thin lines. Worked out here, on the player's own device; no ids, nothing uploaded. All of them own designs.
		Forms.shapes(Shapes)      adds them to the films' common ones (once)
		Forms.GLYPHS              how many different signs there are (glyph1 ..)
	Most of the stone is client/Beneath/Stone's: the hall in the film and the hall you walk are one place.
	What stands on a floor stands on y = 0. Sizes are in studs where a thing has one size; "1" means it is made to be
	stretched. Shades: 1 is a lit edge, 0.35 the bottom of a groove; the color comes from whoever places it.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF = Vector3.new, CFrame.new
local sin, cos, pi, max, min, abs, sqrt, floor, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp
local h, hs = F.h, F.hs

local Forms: any = { GLYPHS = 10, GATE = 2.6, BOW = { { 1.1, 0.16 }, { 0.62, 0.13 }, { 1.7, 0.1 } } }
local done: any = setmetatable({}, { __mode = "k" })

function Forms.shapes(Shapes: any)
	if done[Shapes] then
		return
	end
	done[Shapes] = true
	local T = Shapes.tools
	local new, vert, tri, quad, flat, facet, join, tube, boulder = T.new, T.vert, T.tri, T.quad, T.flat, T.facet, T.join, T.tube, T.boulder
	local add = Shapes.add

	-- ── tools of the trade ──
	-- a block with cut edges; `worn`: its corners are not where a mason left them
	local function block(m: any, cf: CFrame, size: Vector3, bevel: number, shade: number?, worn: number?, seed: number?)
		local s, b, w = size / 2, bevel, worn or 0
		b = min(b, s.X * 0.9, s.Y * 0.9, s.Z * 0.9)
		local sh = shade or 1
		-- (the corner x y z, as the face that looks along ix, iy or iz sees it)
		local function p(x: number, y: number, z: number, axis: number): Vector3
			local q = V(x * (s.X - (if axis == 1 then 0 else b)), y * (s.Y - (if axis == 2 then 0 else b)), z * (s.Z - (if axis == 3 then 0 else b)))
			if w > 0 then
				local k = (seed or 1) * 7 + (x + 1) + (y + 1) * 3 + (z + 1) * 9
				q += V(hs(k, 1), hs(k, 2), hs(k, 3)) * w
			end
			return cf:PointToWorldSpace(q)
		end
		local mid = cf.Position
		-- (every face is turned outwards by itself: no order of corners to get wrong)
		local function side(a: any, t: number)
			local n = (a[2] - a[1]):Cross(a[3] - a[1])
			local c = V(0, 0, 0)
			for _, q in a do
				c += q / #a
			end
			if n:Dot(c - mid) < 0 then
				local o = {}
				for i = #a, 1, -1 do
					table.insert(o, a[i])
				end
				a = o
			end
			flat(m, a, sh * t)
		end
		side({ p(-1, -1, 1, 3), p(1, -1, 1, 3), p(1, 1, 1, 3), p(-1, 1, 1, 3) }, 0.9)
		side({ p(1, -1, -1, 3), p(-1, -1, -1, 3), p(-1, 1, -1, 3), p(1, 1, -1, 3) }, 0.88)
		side({ p(1, -1, 1, 1), p(1, -1, -1, 1), p(1, 1, -1, 1), p(1, 1, 1, 1) }, 0.82)
		side({ p(-1, -1, -1, 1), p(-1, -1, 1, 1), p(-1, 1, 1, 1), p(-1, 1, -1, 1) }, 0.84)
		side({ p(-1, 1, 1, 2), p(1, 1, 1, 2), p(1, 1, -1, 2), p(-1, 1, -1, 2) }, 1)
		side({ p(-1, -1, -1, 2), p(1, -1, -1, 2), p(1, -1, 1, 2), p(-1, -1, 1, 2) }, 0.55)
		if b <= 0 then
			return
		end
		-- its twelve cut edges (brighter: they catch what light there is) and eight corners
		for _, a in { -1, 1 } do
			for _, c in { -1, 1 } do
				side({ p(-1, a, c, 3), p(1, a, c, 3), p(1, a, c, 2), p(-1, a, c, 2) }, if a > 0 then 1.16 else 0.7)
				side({ p(a, -1, c, 3), p(a, 1, c, 3), p(a, 1, c, 1), p(a, -1, c, 1) }, 1.04)
				side({ p(a, c, -1, 1), p(a, c, 1, 1), p(a, c, 1, 2), p(a, c, -1, 2) }, if c > 0 then 1.16 else 0.7)
				for _, e in { -1, 1 } do
					side({ p(a, c, e, 1), p(a, c, e, 2), p(a, c, e, 3) }, 1.16)
				end
			end
		end
	end
	-- corners of a flat outline cut into triangles (it may bend inwards)
	local function ears(pts: { Vector2 }): { number }
		local n, idx, out = #pts, {}, {}
		for i = 1, n do
			idx[i] = i
		end
		local function cross(a: Vector2, b: Vector2, c: Vector2): number
			return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
		end
		local guard = 0
		while #idx > 2 and guard < 4000 do
			guard += 1
			local cut = false
			for i = 1, #idx do
				local a, b, c = idx[(i - 2) % #idx + 1], idx[i], idx[i % #idx + 1]
				if cross(pts[a], pts[b], pts[c]) > 1e-10 then
					local clean = true
					for _, k in idx do
						if k ~= a and k ~= b and k ~= c and cross(pts[a], pts[b], pts[k]) >= -1e-10 and cross(pts[b], pts[c], pts[k]) >= -1e-10 and cross(pts[c], pts[a], pts[k]) >= -1e-10 then
							clean = false
							break
						end
					end
					if clean then
						table.insert(out, a)
						table.insert(out, b)
						table.insert(out, c)
						table.remove(idx, i)
						cut = true
						break
					end
				end
			end
			if not cut then
				table.remove(idx, 1)
			end
		end
		return out
	end
	-- an outline (x, y) given thickness along z (z either way), its edge cut by `bevel` toward its middle
	local function slab(m: any, cf: CFrame, list: { any }, z: number, bevel: number, shade: number?, back: boolean?)
		local sh = shade or 1
		local pts, area = {}, 0
		for i, p in list do
			pts[i] = Vector2.new(p[1], p[2])
		end
		for i, p in pts do
			local q = pts[i % #pts + 1]
			area += p.X * q.Y - q.X * p.Y
		end
		if area < 0 then
			local o = {}
			for i = #pts, 1, -1 do
				table.insert(o, pts[i])
			end
			pts = o
		end
		local n = #pts
		local inn = {}
		for i, p in pts do
			local a, b = pts[(i - 2) % n + 1], pts[i % n + 1]
			local d1, d2 = (p - a), (b - p)
			d1, d2 = d1 / max(d1.Magnitude, 1e-6), d2 / max(d2.Magnitude, 1e-6)
			local n1, n2 = Vector2.new(-d1.Y, d1.X), Vector2.new(-d2.Y, d2.X)
			local k = n1 + n2
			local l = k.Magnitude
			k = if l < 0.2 then n1 else k / l
			inn[i] = p + k * (bevel / max(0.35, k.X * n1.X + k.Y * n1.Y))
		end
		local id = ears(inn)
		local function at(p: Vector2, zz: number): Vector3
			return cf:PointToWorldSpace(V(p.X, p.Y, zz))
		end
		for k = 1, #id, 3 do
			flat(m, { at(inn[id[k]], z), at(inn[id[k + 1]], z), at(inn[id[k + 2]], z) }, sh * 0.9)
			if back ~= false then
				flat(m, { at(inn[id[k + 2]], -z), at(inn[id[k + 1]], -z), at(inn[id[k]], -z) }, sh * 0.86)
			end
		end
		local low = max(0, z - bevel * 0.8)
		for i, p in pts do
			local j = i % n + 1
			local q = pts[j]
			flat(m, { at(p, low), at(q, low), at(inn[j], z), at(inn[i], z) }, sh * 1.14)
			flat(m, { at(p, -low), at(q, -low), at(q, low), at(p, low) }, sh * 0.78)
			if back ~= false then
				flat(m, { at(q, -low), at(p, -low), at(inn[i], -z), at(inn[j], -z) }, sh * 1.1)
			end
		end
	end
	-- a round thing turned on a lathe: { { r, y, shade? } }, its outline bent by `wave(a) -> 1`
	local function lathe(m: any, prof: { any }, sides: number, wave: ((number, number) -> number)?, cap: boolean?)
		local function p(i: number, k: number): Vector3
			local a = (k % sides) / sides * 2 * pi
			local r = prof[i][1] * (if wave then wave(a, i) else 1)
			return V(cos(a) * r, prof[i][2], sin(a) * r)
		end
		for i = 1, #prof - 1 do
			local s = prof[i][3] or 0.9
			for k = 0, sides - 1 do
				local a = (k + 0.5) / sides * 2 * pi
				local groove = if wave then clamp(0.45 + (wave(a, i) - 0.9) * 4.5, 0.4, 1.05) else 1
				flat(m, { p(i, k + 1), p(i, k), p(i + 1, k), p(i + 1, k + 1) }, s * groove)
			end
		end
		if cap ~= false then
			for _, e in { { 1, -1 }, { #prof, 1 } } do
				local mid = V(0, prof[e[1]][2], 0)
				for k = 0, sides - 1 do
					if e[2] > 0 then
						flat(m, { p(e[1], k + 1), p(e[1], k), mid }, 0.95)
					else
						flat(m, { p(e[1], k), p(e[1], k + 1), mid }, 0.5)
					end
				end
			end
		end
	end
	-- a bow of a ring: radii a..b, from angle u to v (flat in x y, thick along z)
	local function arc(m: any, cf: CFrame, r0: number, r1: number, u: number, v: number, z: number, steps: number, bevel: number, shade: number?, teeth: any?)
		local sh = shade or 1
		local function P(r: number, a: number, zz: number): Vector3
			return cf:PointToWorldSpace(V(cos(a) * r, sin(a) * r, zz))
		end
		local whole = v - u > 2 * pi - 0.01
		for i = 0, steps - 1 do
			local a, b = u + (v - u) * i / steps, u + (v - u) * (i + 1) / steps
			local o = if teeth then teeth(i) else 0
			local ro = r1 + o
			local ri, rb = r0 + bevel, ro - bevel
			flat(m, { P(ri, a, z), P(rb, a, z), P(rb, b, z), P(ri, b, z) }, sh * 0.9)
			flat(m, { P(ri, b, -z), P(rb, b, -z), P(rb, a, -z), P(ri, a, -z) }, sh * 0.86)
			flat(m, { P(rb, a, z), P(ro, a, z - bevel), P(ro, b, z - bevel), P(rb, b, z) }, sh * 1.15)
			flat(m, { P(rb, b, -z), P(ro, b, bevel - z), P(ro, a, bevel - z), P(rb, a, -z) }, sh * 1.1)
			flat(m, { P(ro, a, z - bevel), P(ro, a, bevel - z), P(ro, b, bevel - z), P(ro, b, z - bevel) }, sh * 0.8)
			flat(m, { P(r0, a, z - bevel), P(ri, a, z), P(ri, b, z), P(r0, b, z - bevel) }, sh * 1.1)
			flat(m, { P(ri, a, -z), P(r0, a, bevel - z), P(r0, b, bevel - z), P(ri, b, -z) }, sh)
			flat(m, { P(r0, b, z - bevel), P(r0, b, bevel - z), P(r0, a, bevel - z), P(r0, a, z - bevel) }, sh * 0.6)
			if teeth then
				local o2 = teeth(i - 1)
				if o2 ~= o and (i > 0 or whole) then
					local lo, hi = r1 + min(o, o2) - bevel, r1 + max(o, o2)
					local q = { P(lo, a, z - bevel), P(hi, a, z - bevel), P(hi, a, bevel - z), P(lo, a, bevel - z) }
					flat(m, if o > o2 then q else { q[4], q[3], q[2], q[1] }, sh * 0.75)
				end
			end
		end
		if not whole then
			for _, e in { { u, 1 }, { v, -1 } } do
				local a = e[1]
				local o = if teeth then teeth(if e[2] > 0 then 0 else steps - 1) else 0
				-- (broken off, not sawn: the end is a ragged wedge)
				local mid = P((r0 + r1 + o) / 2, a - e[2] * 0.18 * (r1 - r0) / r1, z * 0.2)
				local q = { P(r0, a, z - bevel), P(r0, a, bevel - z), P(r1 + o, a, bevel - z), P(r1 + o, a, z - bevel) }
				for k = 1, 4 do
					local x, y = q[k], q[k % 4 + 1]
					flat(m, if e[2] > 0 then { x, y, mid } else { y, x, mid }, sh * (0.7 + 0.1 * k))
				end
			end
		end
	end
	Forms.tools = { block = block, slab = slab, lathe = lathe, arc = arc, ears = ears }

	-- ══ THE CATHEDRAL ═════════════════════════════════════════════════════
	-- a pillar of eight shafts grown into one. Its foot, a drum of it (90 high, whole courses of it make the pillar),
	-- its head; and the whole thing in one piece for those far off
	local function bundle(a: number): number
		return 1 + 0.1 * cos(a * 8) - 0.05 * cos(a * 4)
	end
	add("pillarFoot", function()
		local m = new()
		block(m, CF(0, 5, 0), V(62, 10, 62), 1.6, 0.9)
		block(m, CF(0, 14, 0) * CFrame.Angles(0, pi / 4, 0), V(54, 8, 54), 1.6, 0.95)
		lathe(m, { { 27, 18, 0.8 }, { 30, 21, 1 }, { 30, 25, 0.7 }, { 25, 29, 0.55 }, { 25, 31, 1 }, { 27, 34, 0.9 }, { 21.5, 40, 0.9 } }, 32, nil, false)
		return m
	end)
	add("pillarDrum", function()
		local m = new()
		lathe(m, { { 20.2, 0, 0.5 }, { 20.9, 1.2, 1 }, { 20.9, 43, 0.95 }, { 20.3, 44.2, 0.6 }, { 20.3, 45.4, 0.6 }, { 20.9, 46.6, 1 }, { 20.9, 88.8, 0.95 }, { 20.2, 90, 0.6 } }, 32, function(a)
			return bundle(a)
		end)
		return m
	end)
	add("pillarHead", function()
		local m = new()
		lathe(m, { { 20.5, 0, 0.8 }, { 23.5, 2, 1 }, { 23.5, 6, 0.7 }, { 21, 9, 0.7 }, { 24, 20, 0.85 }, { 33, 38, 0.95 }, { 36, 41, 1 }, { 36, 48, 0.8 } }, 24, nil)
		block(m, CF(0, 53, 0), V(70, 10, 70), 2, 0.95)
		return m
	end)
	add("pillarFar", function()
		local m = new()
		block(m, CF(0, 9, 0), V(60, 18, 60), 3, 0.9)
		lathe(m, { { 28, 18, 0.8 }, { 21, 40, 0.9 }, { 20.6, 620, 0.8 } }, 12, function(a)
			return 1 + 0.06 * cos(a * 4)
		end, false)
		return m
	end)
	-- a pointed rib from pillar to pillar (140 apart), its feet at y = 0
	add("rib", function()
		local m = new()
		for _, s in { -1, 1 } do
			local last: any = nil
			for i = 0, 9 do
				local k = i / 9
				local a = k * 1.12
				local x, y = s * (70 - 108 * (1 - cos(a)) * 1.155), 108 * sin(a) * 1.12
				local w, t = 9 - 3 * k, 8
				local row = { V(x, y, t), V(x - s * w, y - w * 0.55 * k - 1, t * 0.35), V(x - s * w, y - w * 0.55 * k - 1, -t * 0.35), V(x, y, -t), V(x + s * 3, y + 7, 0) }
				if last then
					for q = 1, 5 do
						local n = q % 5 + 1
						local f = { last[q], last[n], row[n], row[q] }
						flat(m, if s > 0 then { f[4], f[3], f[2], f[1] } else f, if q == 2 then 1.1 else 0.72 + 0.06 * q)
					end
				end
				last = row
			end
		end
		block(m, CF(0, 104, 0) * CFrame.Angles(0, 0, pi / 4), V(18, 18, 20), 2.5, 1)
		return m
	end)
	-- a flag of the floor, 1 across (thick 1): plain, or with a border and four small signs cut into it
	add("flag", function()
		local m = new()
		block(m, CF(0, -0.5, 0), V(0.988, 1, 0.988), 0.012, 0.9)
		return m
	end)
	add("flagCut", function()
		local m = new()
		block(m, CF(0, -0.5, 0), V(0.988, 1, 0.988), 0.012, 0.9)
		for k = 0, 3 do
			local cf = CFrame.Angles(0, k * pi / 2, 0)
			local a, b = 0.4, 0.375
			flat(m, { cf * V(-a, 0.0016, a), cf * V(a, 0.0016, a), cf * V(b, 0.0016, b), cf * V(-b, 0.0016, b) }, 0.42)
			flat(m, { cf * V(-0.1, 0.0016, b - 0.06), cf * V(0, 0.0016, b - 0.02), cf * V(0.1, 0.0016, b - 0.06), cf * V(0, 0.0016, b - 0.1) }, 0.48)
		end
		return m
	end)
	-- four ragged pieces of one plate of the ringed floor (Shapes.plate: a part of a ring, 1 = its inner edge): together
	-- they are the plate without a gap
	do
		local R, N = Shapes.RATIO, Shapes.PLATES
		local half = pi / N
		local function P(a: number, r: number): any
			return { sin(a * half) * r, cos(a * half) * r }
		end
		local A = { P(-1, 1), P(1, 1), P(1, R), P(-1, R), P(0.12, 1), P(-0.28, R), P(1, 1.2), P(0.05, 1.19), P(-0.42, 1.13) }
		local cuts = { { 1, 5, 8, 9 }, { 5, 2, 7, 8 }, { 1, 9, 6, 4 }, { 9, 8, 7, 3, 6 } }
		Forms.CUTS = #cuts
		for i, c in cuts do
			local mx, mz = 0, 0
			for _, k in c do
				mx += A[k][1] / #c
				mz += A[k][2] / #c
			end
			Forms["cut" .. i] = V(mx, 0, mz) -- (where its own middle is, for its turn through the air)
			add("split" .. i, function()
				local m = new()
				local list = {}
				for _, k in c do
					table.insert(list, A[k])
				end
				local o = new()
				slab(o, CF(), list, 0.03, 0.006, 0.95)
				for k = 1, #o.v do
					local p = o.v[k]
					local y = p.Z - 0.03
					local out = 1
					if y < -0.03 then -- (a broken foot under it)
						out = 0.84
						y -= 0.03 * h(i * 9 + floor(p.X * 40), floor(p.Y * 40))
					end
					o.v[k] = V(mx + (p.X - mx) * out, y, mz + (p.Y - mz) * out)
				end
				-- (drawn in x y, laid flat in x z: that turns every face over)
				for k = 1, #o.t, 3 do
					o.t[k + 1], o.t[k + 2] = o.t[k + 2], o.t[k + 1]
				end
				join(m, o)
				return m
			end)
		end
	end
	-- a length of a crack (along z), 1 by 1: pointed at both ends, never the same width
	add("shardLine", function()
		local m = new()
		slab(m, CFrame.Angles(-pi / 2, 0, 0), { { 0, 0.5 }, { 0.3, 0.26 }, { 0.5, 0.02 }, { 0.26, -0.3 }, { 0, -0.5 }, { -0.22, -0.24 }, { -0.5, 0.05 }, { -0.34, 0.3 } }, 0.5, 0.06, 1)
		return m
	end)
	-- ══ THE GATE ═══════════════════════════════════════════════════════════
	-- the frame round the door: one side of it, 280 high, the opening toward -x
	add("jamb", function()
		local m = new()
		for i, q in { { 0, 15, 33 }, { 12, 24, 25 }, { 30, 44, 16 } } do
			block(m, CF(q[1] + q[2] / 2, 140, 16 - q[3] / 2 - i * 3), V(q[2], 280, q[3]), 1.6, 1.02 - i * 0.07)
		end
		for i = 0, 6 do
			block(m, CF(30, 12 + i * 42, 0), V(56, 5, 30), 1.4, 1.05)
		end
		return m
	end)
	-- a course of the wall beside it: big blocks, none like the other (120 wide, 100 high, thick 30)
	add("wall", function()
		local m = new()
		for row = 0, 4 do
			local x, n = -60 - (row % 2) * 9, 0
			while x < 60 do
				local w = 22 + 16 * h(row * 7 + n, 3)
				local a, b = max(-60, x), min(60, x + w)
				if b - a > 3 then
					block(m, CF((a + b) / 2, row * 20 + 10, 1.6 * hs(row * 9 + n, 4)), V(b - a - 0.5, 19.5, 30), 1.2, 0.8 + 0.2 * h(row + n * 5, 6))
				end
				x += w
				n += 1
			end
		end
		return m
	end)
	-- ══ WHAT THE STATUES HOLD ═════════════════════════════════════════════
	-- each 1 long, its grip at 0, its point up +Y, flat toward +Z
	add("sBlade", function()
		local m = new()
		slab(m, CF(), { { -0.052, 0.06 }, { -0.062, 0.5 }, { -0.045, 0.78 }, { -0.058, 0.8 }, { 0, 1 }, { 0.058, 0.8 }, { 0.045, 0.78 }, { 0.05, 0.56 }, { 0.036, 0.53 }, { 0.056, 0.49 }, { 0.052, 0.06 } }, 0.015, 0.012, 1)
		slab(m, CF(), { { -0.014, 0.1 }, { -0.008, 0.72 }, { 0, 0.78 }, { 0.008, 0.72 }, { 0.014, 0.1 } }, 0.02, 0.006, 0.6)
		slab(m, CF(), { { -0.15, 0.035 }, { -0.17, 0.075 }, { -0.06, 0.06 }, { 0, 0.085 }, { 0.06, 0.06 }, { 0.17, 0.075 }, { 0.15, 0.035 }, { 0, 0.02 } }, 0.026, 0.008, 0.95)
		tube(m, { { V(0, 0.04, 0), 0.016 }, { V(0, -0.1, 0), 0.018 }, { V(0, -0.2, 0), 0.016 } }, 7, 0.7)
		block(m, CF(0, -0.225, 0) * CFrame.Angles(0, 0, pi / 4), V(0.052, 0.052, 0.04), 0.01, 1)
		return m
	end)
	add("sHalberd", function()
		local m = new()
		tube(m, { { V(0, -0.24, 0), 0.01 }, { V(0, 0.2, 0), 0.0135 }, { V(0, 0.8, 0), 0.0125 } }, 8, 0.75)
		slab(m, CF(), { { 0.005, 0.66 }, { 0.1, 0.62 }, { 0.17, 0.7 }, { 0.185, 0.8 }, { 0.15, 0.88 }, { 0.09, 0.86 }, { 0.07, 0.8 }, { 0.005, 0.79 } }, 0.016, 0.013, 1.05)
		slab(m, CF(), { { -0.005, 0.7 }, { -0.13, 0.8 }, { -0.06, 0.77 }, { -0.005, 0.79 } }, 0.014, 0.01, 1)
		slab(m, CF(), { { -0.028, 0.79 }, { -0.018, 0.9 }, { 0, 1 }, { 0.018, 0.9 }, { 0.028, 0.79 } }, 0.014, 0.01, 1.05)
		for _, y in { 0.64, 0.05, -0.2 } do
			lathe(m, { { 0.012, y - 0.01 }, { 0.021, y }, { 0.012, y + 0.01 } }, 8)
		end
		return m
	end)
	add("sMaul", function()
		local m = new()
		tube(m, { { V(0, -0.2, 0), 0.014 }, { V(0, 0.8, 0), 0.016 } }, 8, 0.75)
		block(m, CF(0, 0.86, 0), V(0.34, 0.2, 0.2), 0.03, 0.95)
		for _, s in { -1, 1 } do
			block(m, CF(0.18 * s, 0.86, 0), V(0.06, 0.24, 0.24), 0.02, 1.08)
			block(m, CF(0.07 * s, 0.86, 0), V(0.035, 0.225, 0.225), 0.01, 0.7)
		end
		block(m, CF(0, 0.975, 0), V(0.07, 0.05, 0.07), 0.015, 1)
		return m
	end)
	add("sSpear", function()
		local m = new()
		tube(m, { { V(0, -0.4, 0), 0.006 }, { V(0, 0.8, 0), 0.009 } }, 7, 0.78)
		slab(m, CF(), { { -0.012, 0.77 }, { -0.045, 0.83 }, { -0.02, 0.9 }, { 0, 1 }, { 0.02, 0.9 }, { 0.045, 0.83 }, { 0.012, 0.77 } }, 0.011, 0.009, 1.05)
		lathe(m, { { 0.01, 0.74 }, { 0.018, 0.76 }, { 0.01, 0.78 } }, 7)
		return m
	end)
	add("sShield", function() -- (about 1 high, its face toward +Z, its grip in the middle)
		local m = new()
		slab(m, CF(), { { -0.3, 0.42 }, { 0, 0.5 }, { 0.3, 0.42 }, { 0.31, 0 }, { 0.2, -0.32 }, { 0, -0.5 }, { -0.2, -0.32 }, { -0.31, 0 } }, 0.04, 0.03, 0.9)
		slab(m, CF(0, 0, 0.03), { { -0.2, 0.32 }, { 0, 0.38 }, { 0.2, 0.32 }, { 0.21, 0.02 }, { 0.13, -0.22 }, { 0, -0.36 }, { -0.13, -0.22 }, { -0.21, 0.02 } }, 0.03, 0.02, 1)
		block(m, CF(0, 0.04, 0.07) * CFrame.Angles(0, 0, pi / 4), V(0.13, 0.13, 0.05), 0.02, 1.1)
		return m
	end)

	-- ══ THE RINGS ═════════════════════════════════════════════════════════
	-- thin lines in the air: whole rings, a six-sided one, a three-sided one, and a measuring ring with marks
	local function wire(n: number, r: number, thick: number, turn: number?): any
		local m = new()
		for k = 0, n - 1 do
			local a, b = (k / n) * 2 * pi + (turn or 0), ((k + 1) / n) * 2 * pi + (turn or 0)
			tube(m, { { V(cos(a) * r, sin(a) * r, 0), thick }, { V(cos(b) * r, sin(b) * r, 0), thick } }, 4, 1)
		end
		return m
	end
	add("lineRing", function()
		return wire(64, 1, 0.004)
	end)
	add("lineRingFine", function()
		return wire(72, 1, 0.0018)
	end)
	add("lineHex", function()
		return wire(6, 1, 0.008, pi / 6)
	end)
	add("lineTri", function()
		return wire(3, 1, 0.009, pi / 2)
	end)
	add("lineMarks", function()
		local m = wire(64, 1, 0.003)
		for k = 0, 47 do
			local a = k / 48 * 2 * pi
			local l = if k % 12 == 0 then 0.13 elseif k % 4 == 0 then 0.07 else 0.03
			tube(m, { { V(cos(a), sin(a), 0), 0.003 }, { V(cos(a), sin(a), 0) * (1 + l), 0.003 } }, 3, 1)
		end
		return m
	end)
	-- THE SIGN OF AN HEIR: an upright line through a cut stone, in a ring that is open at both ends. 1 from end to end, flat
	add("heirSign", function()
		local m = new()
		local function line(list: { Vector3 }, w: number)
			for i = 1, #list - 1 do
				tube(m, { { list[i], w }, { list[i + 1], w } }, 4, 1)
			end
		end
		for s = -1, 1, 2 do
			local bow, thin = {}, {}
			for i = 0, 14 do
				local a = s * (pi / 2) + (i / 14 - 0.5) * 2.1
				table.insert(bow, V(sin(a), cos(a), 0) * 0.34)
			end
			for i = 0, 10 do
				local a = s * (pi / 2) + (i / 10 - 0.5) * 1.1
				table.insert(thin, V(sin(a), cos(a), 0) * 0.42)
			end
			line(bow, 0.024)
			line(thin, 0.01)
			-- (the ends of the ring turn in, toward the line)
			line({ bow[1], bow[1] * 0.72 }, 0.02)
			line({ bow[15], bow[15] * 0.72 }, 0.02)
			line({ V(0, s * 0.2, 0), V(0, s * 0.5, 0) }, 0.022)
			line({ V(s * 0.06, s * 0.4, 0), V(0, s * 0.46, 0) }, 0.012)
			line({ V(-s * 0.06, s * 0.4, 0), V(0, s * 0.46, 0) }, 0.012)
		end
		line({ V(0, 0.2, 0), V(0.13, 0, 0), V(0, -0.2, 0), V(-0.13, 0, 0), V(0, 0.2, 0) }, 0.02)
		slab(m, CF(), { { 0, 0.11 }, { 0.07, 0 }, { 0, -0.11 }, { -0.07, 0 } }, 0.02, 0.012, 1)
		return m
	end)
	-- great frames far off: an eight-sided stone outline, a cube in a cube
	local function beamTo(m: any, a: Vector3, b: Vector3, w: number, shade: number)
		local d = b - a
		block(m, F.along((a + b) / 2, d, V(0.3, 0.2, 1)), V(w, d.Magnitude + w * 0.6, w), w * 0.16, shade)
	end
	add("frameEight", function()
		local m = new()
		local P = { V(0, 1, 0), V(0, -1, 0), V(0.72, 0, 0), V(-0.72, 0, 0), V(0, 0, 0.72), V(0, 0, -0.72) }
		for _, e in { { 1, 3 }, { 1, 4 }, { 1, 5 }, { 1, 6 }, { 2, 3 }, { 2, 4 }, { 2, 5 }, { 2, 6 }, { 3, 5 }, { 5, 4 }, { 4, 6 }, { 6, 3 } } do
			beamTo(m, P[e[1]], P[e[2]], 0.05, 0.95)
		end
		return m
	end)
	add("frameCube", function()
		local m = new()
		for _, s in { 1, 0.52 } do
			for a = 0, 2 do
				for i = -1, 1, 2 do
					for j = -1, 1, 2 do
						local p = if a == 0 then V(1, i, j) elseif a == 1 then V(i, 1, j) else V(i, j, 1)
						local q = if a == 0 then V(-1, i, j) elseif a == 1 then V(i, -1, j) else V(i, j, -1)
						beamTo(m, p * 0.5 * s, q * 0.5 * s, 0.036, if s == 1 then 0.95 else 0.8)
					end
				end
			end
		end
		return m
	end)

	-- ══ WHAT THE PLACE ITSELF IS MADE OF ═════════════════════════════════
	-- (client/Beneath/Stone: the same slabs, doors, chains, ruins and writing you walk on and past. Each in the size a film
	-- wants to place it in; what glows in it is a shape of its own: NAME .. "Light")
	local Stone = Forms.Stone or require(script.Parent.Parent.Parent:WaitForChild("Beneath"):WaitForChild("Stone"))
	Forms.Stone = Stone
	local SPECK = { v = { V(0, 0, 0), V(0.01, 0, 0), V(0, 0.01, 0) }, c = { Color3.new(), Color3.new(), Color3.new() }, t = { 1, 2, 3 } }
	local function of(name: string, make: () -> any, scale: number?, move: Vector3?, dim: number?)
		local kept: any = nil
		local function part(light: boolean): any
			local m = if kept then kept else make()
			kept = if kept then nil else m
			-- (a stone without anything that glows: a speck nobody sees)
			local src = if light then m.light or SPECK else m
			local o = new()
			for i, q in src.v do
				o.v[i] = (q + (move or V(0, 0, 0))) * (scale or 1)
				local c = src.c[i]
				if dim and not light then
					-- (what is cut into the gate is dark until it lights)
					local most = math.max(c.R, c.G, c.B)
					if most > dim then
						local k = (dim + 0.12 * (most - dim)) / most
						c = Color3.new(c.R * k, c.G * k, c.B * k)
					end
				end
				o.c[i] = c
			end
			o.t = src.t
			return o
		end
		add(name, function()
			return part(false)
		end)
		add(name .. "Light", function()
			return part(true)
		end)
	end
	for n = 1, 6 do
		of("hex" .. n, function()
			return Stone.slab(n)
		end)
	end
	for g = 1, Forms.GLYPHS do
		of("glyph" .. g, function() -- (1.5 high)
			return Stone.sign(g, {})
		end, 1 / 11, V(0, 2.5, 0))
	end
	for n = 1, 4 do
		of("ruin" .. n, function() -- (1 across)
			return Stone.ruin(n)
		end, 1 / 110)
		of("chip" .. n, function()
			return Stone.rubble(n * 3)
		end, 0.55)
	end
	of("stair", function()
		return Stone.stair(3, { broken = 0.14 })
	end, 1 / 38, V(0, -12, 18))
	of("link", function() -- (1 long along y)
		return Stone.link(2)
	end, 1 / 51)
	of("splinter", function() -- (1 long along y)
		return Stone.shard(4)
	end, 1 / 6.6)
	of("plinth", function() -- (1 wide, 1 high when it is given as V(w, h, w))
		return Stone.plinth(2, { w = 11, high = 6 })
	end, 1 / 11)
	of("watcher", function() -- (1 high, its back to +z: what stands far off in the aisles)
		return Stone.statue(3, { high = 1 })
	end)
	-- the doors: 60 by 90 as the place has them, GATE times as large here. Their origin is the foot of the crack
	local K = Forms.GATE
	for s = -1, 1, 2 do
		of(if s < 0 then "leafL" else "leafR", function()
			return Stone.leaf(s)
		end, K, nil, 0.3)
	end
	for i, q in { { R = 19, wide = 5, thick = 4.4, teeth = true }, { R = 13.6, wide = 4.2, thick = 5 }, { R = 9, wide = 3.2, thick = 5.8, core = true }, { R = 4.6, wide = 1.7, thick = 3, teeth = true, core = true } } do
		of("gear" .. i, function() -- (1 from its middle)
			return Stone.gear(i, q)
		end, 1 / q.R)
	end
	of("bolt", function()
		return Stone.bolt(1, { long = 15, r = 1.35 })
	end, K)
	of("arch", function()
		return Stone.arch(2, { span = 62 * K, thick = 8 * K, deep = 9 * K, n = 13, point = 1.22 })
	end)
	-- bows of broken rings, 1 from their middle, in the plane x y, the middle of each on +x
	for i, b in Forms.BOW do
		of("bow" .. i, function()
			return Stone.ring(i, { R = 20, wide = b[2] * 20, thick = 1.5, arc = b[1], from = -b[1] / 2, teeth = i == 1, n = 26 })
		end, 1 / 20)
	end

	-- a piece of armor: a bent plate with a raised edge, about 1 (what comes off, what goes on)
	for n = 1, 2 do
		add("plateA" .. n, function()
			local m = new()
			local pts = if n == 1 then { { -0.34, 0.4 }, { 0, 0.5 }, { 0.34, 0.4 }, { 0.42, 0 }, { 0.2, -0.36 }, { 0, -0.5 }, { -0.2, -0.36 }, { -0.42, 0 } } else { { -0.46, 0.2 }, { 0.1, 0.34 }, { 0.5, 0.1 }, { 0.36, -0.2 }, { -0.1, -0.34 }, { -0.5, -0.12 } }
			slab(m, CF(), pts, 0.045, 0.03, 0.9)
			local inner = {}
			for i, p in pts do
				inner[i] = { p[1] * 0.68, p[2] * 0.68 }
			end
			slab(m, CF(0, 0, 0.03), inner, 0.035, 0.022, 1.04)
			for i, p in m.v do
				m.v[i] = V(p.X, p.Y, p.Z - 0.5 * p.X * p.X)
			end
			return m
		end)
	end
	-- the last core: an eight-sided crystal in a cage of its own edges
	local GEM = { V(0, 1, 0), V(0, -1, 0), V(0.6, 0.12, 0), V(0, 0.12, 0.6), V(-0.6, 0.12, 0), V(0, 0.12, -0.6) }
	add("coreGem", function()
		local m = new()
		for k = 0, 3 do
			local a, b = GEM[3 + k], GEM[3 + (k + 1) % 4]
			flat(m, { a, GEM[1], b }, 0.8 + 0.2 * (k % 2))
			flat(m, { b, GEM[2], a }, 0.6 + 0.2 * (k % 2))
		end
		return m
	end)
	add("coreCage", function()
		local m = new()
		for k = 0, 3 do
			for _, e in { { GEM[1], GEM[3 + k] }, { GEM[2], GEM[3 + k] }, { GEM[3 + k], GEM[3 + (k + 1) % 4] } } do
				tube(m, { { e[1] * 1.3, 0.022 }, { e[2] * 1.3, 0.022 } }, 4, 1)
			end
		end
		return m
	end)
	-- a ragged band of a light that isn't steady: 1 high, for pillars of energy
	add("veil", function()
		local m = new()
		local last: any = nil
		for i = 0, 22 do
			local y = i / 22
			local a = y * 6.2
			local w = 0.5 * (0.55 + 0.45 * sin(y * 17 + 1) ^ 2)
			local c = V(cos(a) * 0.5, y, sin(a) * 0.5)
			local d = V(-sin(a), 0.35, cos(a)).Unit * w * 0.42
			local row = { vert(m, c - d, 0.8), vert(m, c + d, 1) }
			if last then
				quad(m, last[1], last[2], row[2], row[1])
				quad(m, row[1], row[2], last[2], last[1])
			end
			last = row
		end
		return m
	end)
	-- A SWARM: what is left of a stone when it lets go: splinters, all of them one mesh, so that thousands hang in the air
	-- for the price of a few dozen pieces. swarm1: over a six-sided slab (1 across, 1 high), swarm2: a loose ball
	for n = 1, 2 do
		add("swarm" .. n, function()
			local m = new()
			for i = 1, if n == 1 then 240 else 160 do
				local p
				if n == 1 then
					local x, z = hs(i, 1) * 0.5, hs(i, 2) * 0.57
					if abs(z) > 0.577 - abs(x) / sqrt(3) then
						z *= 0.5
					end
					p = V(x, hs(i, 3) * 0.5, z)
				else
					p = F.hv(i) * 0.5 * F.h(i, 4) ^ 0.6
				end
				local s = 0.0026 + 0.0085 * F.h(i, 5) ^ 3
				local cf = CF(p) * CFrame.fromAxisAngle(F.hv(i + 300), i)
				local a, b, c, d = cf * V(0, s * 1.5, 0), cf * V(s, -s * 0.5, 0), cf * V(-s * 0.6, -s * 0.5, s * 0.7), cf * V(-s * 0.5, -s * 0.4, -s)
				flat(m, { a, c, b }, 1)
				flat(m, { a, b, d }, 0.75)
				flat(m, { a, d, c }, 0.6)
				flat(m, { b, c, d }, 0.45)
			end
			return m
		end)
	end
	-- an eye: a slit cut with two strokes, 1 wide, its outer end higher
	add("eye", function()
		local m = new()
		slab(m, CF(), { { -0.5, -0.02 }, { -0.16, 0.13 }, { 0.5, 0.2 }, { 0.3, -0.02 }, { -0.1, -0.12 } }, 0.03, 0.02, 1)
		return m
	end)
	-- HALF A PANE OF THE WHITE SKY: a triangle with a right corner, 1 by 1, seen from both sides. Two of them make any triangle
	add("skyHalf", function()
		local m = new()
		flat(m, { V(0, 0, 0), V(1, 0, 0), V(0, 1, 0) }, 1)
		flat(m, { V(0, 1, 0), V(1, 0, 0), V(0, 0, 0) }, 0.8)
		return m
	end)
	-- a break in it, 1 long: dark, it forks, and along its edges there is violet
	add("skyCrack", function()
		local m = new()
		local dark, edge = Color3.new(0.05, 0.04, 0.09), Color3.new(0.46, 0.32, 0.84)
		local function run(pts: { any }, w: number)
			for i = 1, #pts - 1 do
				local a, b = V(pts[i][1], pts[i][2], 0), V(pts[i + 1][1], pts[i + 1][2], 0)
				local d = (b - a).Unit
				local x = V(-d.Y, d.X, 0)
				local w0, w1 = w * (1 - (i - 1) / (#pts - 1)) + 0.0012, w * (1 - i / (#pts - 1)) + 0.0012
				-- (side by side, not one over the other: so far off, two layers would flicker)
				for _, q in { { -1, 1, dark }, { 1, 1.6, edge }, { -1.6, -1, edge } } do
					flat(m, { a + x * w0 * q[1], b + x * w1 * q[1], b + x * w1 * q[2], a + x * w0 * q[2] }, q[3])
					flat(m, { a + x * w0 * q[2], b + x * w1 * q[2], b + x * w1 * q[1], a + x * w0 * q[1] }, q[3])
				end
			end
		end
		run({ { -0.5, 0 }, { -0.37, 0.035 }, { -0.3, -0.01 }, { -0.12, 0.045 }, { -0.02, 0.012 }, { 0.13, 0.06 }, { 0.25, 0.02 }, { 0.5, 0.05 } }, 0.012)
		run({ { -0.12, 0.045 }, { -0.03, 0.11 }, { 0.05, 0.12 }, { 0.16, 0.2 } }, 0.007)
		run({ { 0.13, 0.06 }, { 0.2, -0.03 }, { 0.33, -0.07 }, { 0.38, -0.14 } }, 0.006)
		run({ { -0.3, -0.01 }, { -0.25, -0.08 }, { -0.16, -0.1 } }, 0.005)
		return m
	end)
	-- the inside of a great ball: whatever is beyond it isn't there
	add("dome", function()
		local m = T.ball(3)
		for k = 1, #m.t, 3 do
			m.t[k + 1], m.t[k + 2] = m.t[k + 2], m.t[k + 1]
		end
		-- (pale along the edge of the world, dark over and under it)
		for k, p in m.v do
			local y = p.Y / p.Magnitude
			local g = 0.1 + 0.9 * math.exp(-((y - 0.06) / 0.3) ^ 2)
			m.c[k] = Color3.new(g, g, g)
		end
		return m
	end)
end
return Forms
