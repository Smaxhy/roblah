--!native
--!optimize 2
--[[
	THE SHAPES UNDER THE WORLD (films "system", "systemend", "inherit" and client/Beneath/GateScene): black stone, old
	metal, thin lines. Worked out here, on the player's own device; no ids, nothing uploaded. All of them own designs.
		Forms.shapes(Shapes)      adds them to the films' common ones (once)
		Forms.GLYPHS              how many different signs there are (glyph1 ..)
	What stands on a floor stands on y = 0. Sizes are in studs where a thing has one size; "1" means it is made to be
	stretched. Shades: 1 is a lit edge, 0.35 the bottom of a groove; the color comes from whoever places it.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF = Vector3.new, CFrame.new
local sin, cos, pi, max, min, abs, sqrt, floor, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp
local h, hs = F.h, F.hs

local Forms: any = { GLYPHS = 10, CHIPS = 4, RUINS = 4 }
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
	-- a step-sided block a statue stands on: 1 wide, 1 high
	add("plinth", function()
		local m = new()
		block(m, CF(0, 0.1, 0), V(1, 0.2, 1), 0.02, 0.9)
		block(m, CF(0, 0.5, 0), V(0.84, 0.6, 0.84), 0.03, 0.85)
		block(m, CF(0, 0.9, 0), V(0.95, 0.2, 0.95), 0.025, 1)
		for k = 0, 3 do
			local cf = CFrame.Angles(0, k * pi / 2, 0) * CF(0, 0.5, 0.421)
			for i = -1, 1 do
				local w = 0.09
				flat(m, { cf * V(i * 0.24 - w, -0.2, 0), cf * V(i * 0.24 + w, -0.2, 0), cf * V(i * 0.24 + w, 0.2, 0), cf * V(i * 0.24 - w, 0.2, 0) }, 0.4)
			end
		end
		return m
	end)

	-- ══ THE GATE ═══════════════════════════════════════════════════════════
	-- one leaf of the door: 44 wide, 262 high, its hinge at x = 0 (leafL reaches to +x, leafR to -x), its front toward +Z
	local LW, LH = 44, 262
	Forms.LEAF = V(LW, LH, 9)
	for side = -1, 1, 2 do
		add(if side < 0 then "leafL" else "leafR", function()
			local m = new()
			local function X(x: number): number
				return if side < 0 then x else -x
			end
			local function field(x0: number, x1: number, y0: number, y1: number, z: number, sh: number, b: number)
				block(m, CF(X((x0 + x1) / 2), (y0 + y1) / 2, z / 2), V(x1 - x0, y1 - y0, 7 + z), b, sh)
			end
			block(m, CF(X(LW / 2), LH / 2, -0.5), V(LW - 0.3, LH, 7), 0.6, 0.62)
			field(0.3, 5.5, 0, LH, 2, 0.95, 0.9)
			field(LW - 5, LW - 0.3, 0, LH, 2, 0.95, 0.9)
			for _, y in { 0, 52, 104, 158, 210, LH - 7 } do
				field(5, LW - 4.5, y, y + 7, 2.6, 1, 0.9)
			end
			-- what is set into each field: a stepped pane, and a ridge in the form of a spear
			for i, y in { 7, 59, 111, 165, 217 } do
				local top = ({ 52, 104, 158, 210, LH - 7 })[i]
				field(8, LW - 7.5, y + 3, top - 3, 0.9, 0.78, 1.4)
				field(13, LW - 12.5, y + 9, top - 9, 1.7, 0.86, 1.2)
				local cx, cy, hh = LW / 2, (y + top) / 2, (top - y) / 2 - 10
				slab(m, CF(X(cx), cy, 4.4), { { -4.2, -hh * 0.5 }, { 0, -hh }, { 4.2, -hh * 0.5 }, { 2.6, 0 }, { 4.2, hh * 0.5 }, { 0, hh }, { -4.2, hh * 0.5 }, { -2.6, 0 } }, 1.5, 1, 1.05, false)
			end
			for i = 0, 12 do -- (studs of metal along its free edge)
				block(m, CF(X(LW - 2.6), 12 + i * 20, 5.2) * CFrame.Angles(0, 0, pi / 4), V(3.6, 3.6, 2.4), 0.8, 1.1)
			end
			return m
		end)
	end
	-- a wheel of stone with teeth, 1 from its middle (thick 0.12 along z); a ring with marks; what sits in a lock's middle
	add("wheel", function()
		local m = new()
		arc(m, CF(), 0.66, 0.9, 0, 2 * pi, 0.06, 48, 0.018, 1, function(i)
			return if i % 4 < 2 then 0.1 else 0
		end)
		arc(m, CF(0, 0, -0.012), 0.2, 0.36, 0, 2 * pi, 0.05, 20, 0.02, 0.9)
		for k = 0, 5 do
			block(m, CFrame.Angles(0, 0, k / 6 * 2 * pi) * CF(0.51, 0, -0.01), V(0.36, 0.1, 0.07), 0.016, 0.85)
		end
		return m
	end)
	add("dial", function()
		local m = new()
		arc(m, CF(), 0.84, 1, 0, 2 * pi, 0.05, 60, 0.016, 1)
		for k = 0, 23 do
			block(m, CFrame.Angles(0, 0, k / 24 * 2 * pi) * CF(0.92, 0, 0.05), V(if k % 3 == 0 then 0.11 else 0.06, 0.02, 0.02), 0.006, 0.4)
		end
		for k = 0, 2 do
			block(m, CFrame.Angles(0, 0, k / 3 * 2 * pi) * CF(0.77, 0, 0), V(0.18, 0.13, 0.08), 0.02, 1.05)
		end
		return m
	end)
	add("boss", function()
		local m = new()
		local pts = {}
		for k = 0, 15 do
			local a = k / 16 * 2 * pi
			local r = if k % 2 == 0 then 1 else 0.72
			table.insert(pts, { cos(a) * r, sin(a) * r })
		end
		slab(m, CF(), pts, 0.12, 0.06, 0.95)
		slab(m, CF(0, 0, 0.1), { { 0, 0.5 }, { 0.3, 0 }, { 0, -0.5 }, { -0.3, 0 } }, 0.12, 0.08, 1.1)
		return m
	end)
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
	-- its head: a pointed arch over the opening (88 wide), cut from one stone
	add("lintel", function()
		local m = new()
		for q = 0, 2 do
			local r, z = 44 + q * 12, 9 - q * 6
			local pts, inner = {}, {}
			for i = 0, 10 do
				local a = i / 10 * pi
				local k = 1 + 0.34 * sin(a) ^ 3
				table.insert(pts, { cos(a) * (r + 13), sin(a) * (r + 13) * k })
				table.insert(inner, { cos(a) * r, sin(a) * r * k })
			end
			for i = 1, 10 do
				slab(m, CF(0, 0, z), { inner[i], pts[i], pts[i + 1], inner[i + 1] }, 9, 1.1, 0.98 - 0.08 * q)
			end
		end
		block(m, CF(0, 70, 18) * CFrame.Angles(0, 0, pi / 4), V(17, 17, 12), 3, 1.1)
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
	-- a thing of thin strokes, about 1 x 1.4: signs nobody can read, each from a few lines on a little grid
	local SIGNS = {
		{ { 1, 0, 1, 3 }, { 1, 3, 2, 2 }, { 1, 1.5, 0, 0.5 }, { 2, 2, 2, 1 } },
		{ { 0, 0, 0, 3 }, { 0, 3, 2, 3 }, { 2, 3, 2, 1.5 }, { 2, 1.5, 1, 0.5 } },
		{ { 1, 0, 0, 1 }, { 0, 1, 1, 2 }, { 1, 2, 2, 1 }, { 2, 1, 1, 0 }, { 1, 2, 1, 3 } },
		{ { 0, 3, 2, 3 }, { 1, 3, 1, 0 }, { 0, 1, 2, 2 } },
		{ { 0, 0, 1, 3 }, { 1, 3, 2, 0 }, { 0.5, 1.2, 2, 2.2 } },
		{ { 2, 3, 0, 2 }, { 0, 2, 2, 1 }, { 2, 1, 0, 0 } },
		{ { 0, 0, 0, 2 }, { 0, 2, 1, 3 }, { 1, 3, 2, 2 }, { 2, 2, 2, 0 }, { 1, 2, 1, 1 } },
		{ { 1, 3, 1, 0 }, { 0, 2.4, 2, 2.4 }, { 0, 0.8, 2, 0.8 }, { 0, 2.4, 0, 1.6 }, { 2, 0.8, 2, 1.6 } },
		{ { 0, 3, 1, 1.5 }, { 2, 3, 1, 1.5 }, { 1, 1.5, 1, 0 }, { 0, 0, 2, 0 } },
		{ { 0, 1.5, 1, 3 }, { 1, 3, 2, 1.5 }, { 2, 1.5, 1, 0 }, { 1, 0, 0, 1.5 }, { 0, 1.5, 2, 1.5 } },
	}
	Forms.SIGNS = SIGNS
	for g = 1, Forms.GLYPHS do
		add("glyph" .. g, function()
			local m = new()
			for _, q in SIGNS[(g - 1) % #SIGNS + 1] do
				local a, b = Vector2.new((q[1] - 1) * 0.42, (q[2] - 1.5) * 0.42), Vector2.new((q[3] - 1) * 0.42, (q[4] - 1.5) * 0.42)
				local d = b - a
				local x = V(d.X, d.Y, 0).Unit
				block(m, CFrame.fromMatrix(V((a.X + b.X) / 2, (a.Y + b.Y) / 2, 0), x, V(-x.Y, x.X, 0)), V(d.Magnitude + 0.07, 0.085, 0.06), 0.02, 1)
			end
			block(m, CF((h(g, 3) - 0.5) * 0.9, 0.78 * (if g % 2 == 0 then 1 else -1), 0) * CFrame.Angles(0, 0, pi / 4), V(0.11, 0.11, 0.06), 0.02, 1)
			return m
		end)
	end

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
	-- bows of broken rings, 1 from their middle, all in the plane x y: three widths, each with its own work on it
	local BOW = { { 1.1, 0.16 }, { 0.62, 0.13 }, { 1.7, 0.1 } }
	for i, b in BOW do
		local marks = math.ceil(b[1] * 5)
		add("bow" .. i, function()
			local m = new()
			arc(m, CF(), 1 - b[2], 1, -b[1] / 2, b[1] / 2, 0.035, math.ceil(b[1] * 14), 0.014, 0.95, function(k)
				return if i == 1 and k % 5 == 2 then 0.05 elseif i == 3 and k % 6 == 3 then 0.035 else 0
			end)
			for k = 0, marks - 1 do
				local a = -b[1] / 2 + (k + 0.5) / marks * b[1]
				block(m, CFrame.Angles(0, 0, a) * CF(1 - b[2] / 2, 0, 0.034), V(b[2] * 0.36, if k % 2 == 0 then 0.02 else 0.05, 0.014), 0.005, 0.38)
			end
			return m
		end)
		add("bowLine" .. i, function() -- (the light in its groove)
			local m = new()
			local path = {}
			for k = 0, 10 do
				local a = -b[1] / 2 * 0.94 + k / 10 * b[1] * 0.94
				table.insert(path, { V(cos(a), sin(a), 0) * (1 - b[2] * 0.82) + V(0, 0, 0.036), 0.0052 * (1 - abs(k - 5) / 7) })
			end
			tube(m, path, 4, 1)
			return m
		end)
	end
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

	-- ══ THE PLATE BENEATH ═════════════════════════════════════════════════
	-- one slab of it (Beneath/Lay: 40 from flat side to flat side, its corners at Lay.corner): worked stone on top with a
	-- border and a sign cut into it, broken rock under it
	local SIDE = 40 / sqrt(3)
	for n = 1, 3 do
		add("hex" .. n, function()
			local m = new()
			local function C(k: number, r: number, y: number): Vector3
				local a = pi / 6 + k * pi / 3
				return V(cos(a) * SIDE * r, y, sin(a) * SIDE * r)
			end
			local function band(r0: number, y0: number, r1: number, y1: number, s: number)
				for k = 0, 5 do
					flat(m, { C(k + 1, r0, y0), C(k + 1, r1, y1), C(k, r1, y1), C(k, r0, y0) }, s * (0.94 + 0.06 * (k % 2)))
				end
			end
			band(0.975, 0, 0.995, -0.35, 1.15)
			band(0.995, -0.35, 0.995, -6, 0.72)
			band(0.87, 0, 0.975, 0, 0.94)
			band(0.862, -0.28, 0.87, 0, 0.5)
			band(0.83, -0.28, 0.862, -0.28, 0.4)
			band(0.822, 0, 0.83, -0.28, 0.6)
			band(0.36, 0, 0.822, 0, 0.9)
			band(0.352, -0.22, 0.36, 0, 0.5)
			band(0.325, -0.22, 0.352, -0.22, 0.4)
			band(0.317, 0, 0.325, -0.22, 0.6)
			for k = 0, 5 do
				flat(m, { V(0, 0, 0), C(k + 1, 0.317, 0), C(k, 0.317, 0) }, 0.96)
				-- (a worn line from the middle field to each second corner)
				if (k + n) % 2 == 0 then
					local a, b = C(k, 0.36, 0.012), C(k, 0.8, 0.012)
					local w = V(-(b - a).Z, 0, (b - a).X).Unit * 0.3
					flat(m, { a + w, b + w, b - w, a - w }, 0.45)
				end
			end
			-- the rock it was torn out of
			local o = new()
			local rows = { { 0.99, -6, 1 }, { 0.93, -9, 2 }, { 0.72, -14, 3 }, { 0.42, -21, 5 }, { 0.12, -28, 4 } }
			local id = {}
			for i, r in rows do
				id[i] = {}
				for k = 0, 11 do
					local a = pi / 6 + k * pi / 6
					local edge = if k % 2 == 0 then 1 else cos(pi / 6)
					local j = if i == 1 then 0 else 0.2 * hs(k + n * 13, i)
					local rr = SIDE * edge * r[1] * (1 + j)
					id[i][k] = vert(o, V(cos(a) * rr, r[2] - (if i == 1 then 0 else r[3] * 1.5 * h(k * 3 + n, i)), sin(a) * rr), 0.62 - 0.05 * i)
				end
			end
			for i = 1, #rows - 1 do
				for k = 0, 11 do
					local q = (k + 1) % 12
					quad(o, id[i][q], id[i][k], id[i + 1][k], id[i + 1][q])
				end
			end
			local tip = vert(o, V(2 * hs(n, 1), -33 - 5 * h(n, 2), 2 * hs(n, 3)), 0.35)
			for k = 0, 11 do
				tri(o, id[#rows][(k + 1) % 12], id[#rows][k], tip)
			end
			join(m, facet(o, 0.3))
			return m
		end)
	end

	-- ══ WHAT FLOATS IN THE DARK ═══════════════════════════════════════════
	for n = 1, Forms.CHIPS do
		add("chip" .. n, function()
			-- a splinter of worked stone: one of its sides still flat, the others broken
			local m = boulder(n * 13 + 4, 1)
			for i, p in m.v do
				local q = p
				if n % 2 == 0 and q.Y > 0.2 then
					q = V(q.X, 0.2, q.Z)
				end
				m.v[i] = V(q.X * (1.25 - 0.2 * (n % 3)), q.Y * (0.62 + 0.12 * n), q.Z)
			end
			return m
		end)
	end
	add("ruin1", function() -- a corner of a hall: two walls of blocks that end in the air, a window in one (about 1)
		local m = new()
		for row = 0, 5 do
			local w = 0.56 - 0.05 * row + 0.07 * hs(row, 1)
			for i = 0, 3 do
				if not (row >= 2 and row <= 3 and i == 1) and not (row == 5 and i == 2) then
					block(m, CF(-0.4 + (i + 0.5) / 4 * w * 1.4, -0.3 + row * 0.115, -0.36), V(w * 1.4 / 4 - 0.012, 0.108, 0.14), 0.012, 0.75 + 0.25 * h(row, i), 0.008, row * 9 + i)
				end
				if i < 3 - row * 0.4 then
					block(m, CF(-0.4, -0.3 + row * 0.115, -0.22 + (i + 0.5) / 4 * 0.66), V(0.14, 0.108, 0.15), 0.012, 0.72 + 0.25 * h(row, i + 9), 0.008, row * 7 + i)
				end
			end
		end
		block(m, CF(0, -0.4, 0), V(1, 0.09, 0.92), 0.02, 0.9, 0.03, 3)
		join(m, (boulder(31, 1)), CF(0.02, -0.56, 0), V(0.96, 0.42, 0.9))
		return m
	end)
	add("ruin2", function() -- a pillar broken off twice, on the piece of floor it stood on
		local m = new()
		block(m, CF(0, -0.42, 0), V(0.8, 0.1, 0.74), 0.02, 0.9, 0.03, 5)
		join(m, (boulder(47, 1)), CF(0, -0.6, 0), V(0.78, 0.5, 0.7))
		lathe(m, { { 0.2, -0.37 }, { 0.2, -0.3 }, { 0.155, -0.26 }, { 0.15, 0.2 }, { 0.17, 0.24, 1 }, { 0.15, 0.28 }, { 0.14, 0.5 } }, 16, function(a)
			return 1 + 0.08 * cos(a * 8)
		end)
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			block(m, CF(cos(a) * 0.09, 0.5 + 0.05 * h(i, 2), sin(a) * 0.09) * CFrame.Angles(hs(i, 1) * 0.3, a, hs(i, 3) * 0.3), V(0.08, 0.1, 0.08), 0.012, 0.85, 0.01, i)
		end
		return m
	end)
	add("ruin3", function() -- an arch that holds nothing any more
		local m = new()
		for i = 0, 10 do
			local a = i / 10 * pi
			if i ~= 7 then
				block(m, CF(cos(a) * 0.38, sin(a) * 0.42 - 0.02, 0) * CFrame.Angles(0, 0, a), V(0.13, 0.13, 0.19), 0.014, 0.8 + 0.2 * h(i, 3), 0.008, i)
			end
		end
		for _, s in { -1, 1 } do
			for k = 0, 2 do
				block(m, CF(0.38 * s, -0.12 - k * 0.12, 0), V(0.15, 0.112, 0.21), 0.014, 0.78 + 0.2 * h(k, s + 4), 0.01, k * 3 + s)
			end
			join(m, (boulder(60 + s, 1)), CF(0.4 * s, -0.5, 0), V(0.4, 0.3, 0.42))
		end
		return m
	end)
	add("ruin4", function() -- a rock with worked stone still in it
		local m = new()
		join(m, (boulder(77, 2)), CF(), V(1, 0.9, 0.95))
		block(m, CF(0.12, 0.33, 0.05) * CFrame.Angles(0.1, 0.4, 0.12), V(0.5, 0.18, 0.44), 0.025, 1, 0.02, 2)
		block(m, CF(-0.2, 0.3, -0.1) * CFrame.Angles(0.3, 0.1, -0.2), V(0.26, 0.3, 0.24), 0.025, 0.9, 0.02, 4)
		return m
	end)
	add("stair", function() -- a flight of steps from nowhere to nowhere, 1 long
		local m = new()
		for i = 0, 11 do
			if i ~= 8 then
				local k = i / 11
				block(m, CF(0.012 * hs(i, 2), -0.3 + k * 0.6, -0.42 + k * 0.84) * CFrame.Angles(0, 0, 0.03 * hs(i, 5)), V(0.42 - (if i > 8 then 0.09 * (i - 8) else 0), 0.055, 0.1), 0.01, 0.8 + 0.2 * h(i, 3), 0.006, i)
				block(m, CF(0, -0.38 + k * 0.58, -0.4 + k * 0.82), V(0.3, 0.12, 0.09), 0.012, 0.6, 0.012, i + 20)
			end
		end
		return m
	end)
	add("link", function() -- one link of a chain, 1 long along y (the next one is turned a quarter)
		local m = new()
		local path = {}
		for k = 0, 16 do
			local a = k / 16 * 2 * pi
			local x, y = cos(a) * 0.2, sin(a) * 0.2
			table.insert(path, { V(x, y + (if y > 0.001 then 0.24 elseif y < -0.001 then -0.24 else 0), 0), 0.066 })
		end
		tube(m, path, 7, function(_, k)
			return 0.72 + 0.28 * abs(sin(k * 7 + 0.6))
		end)
		return m
	end)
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
	-- an eye: a slit cut with two strokes, 1 wide, its outer end higher
	add("eye", function()
		local m = new()
		slab(m, CF(), { { -0.5, -0.02 }, { -0.16, 0.13 }, { 0.5, 0.2 }, { 0.3, -0.02 }, { -0.1, -0.12 } }, 0.03, 0.02, 1)
		return m
	end)
	-- the inside of a great ball: whatever is beyond it isn't there
	add("dome", function()
		local m = T.ball(2)
		for k = 1, #m.t, 3 do
			m.t[k + 1], m.t[k + 2] = m.t[k + 2], m.t[k + 1]
		end
		return m
	end)
end
return Forms
