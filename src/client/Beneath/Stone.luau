--!native
--!optimize 2
--[[
	THE STONE UNDER THE WORLD (docs/DUNGEON_BENEATH.md): every shape of it, worked out here and made into a mesh on the
	player's own device. Nothing is uploaded, no asset ids, and nothing here knows the game: the place (client/Beneath/Place)
	and the films (client/Films) ask for the same shapes, so the hall you walk and the hall in the film are one stone.

		Stone.NAME(seed, o?) -> m = { v = { Vector3 }, c = { Color3 }, t = { i, j, k, ... }, light = the same kind?, n = { Vector3 }? }
	in studs, at its true size, round its own natural origin (said at each). The colors are greys, 1 is the palest worn edge:
	the part's own color makes it black stone or white (Stone.LOOK). `light` are the cracks in it, a mesh of their own.
	(n: the way its corners look, where that isn't simply out of its faces.)

		slab, slabPieces     one of the plate's slabs (shared/Beneath/Lay); and what it breaks into along its cracks
		stone                one of the Well's stones, round          land     a floor of flags, with broken rock under it
		pillar, arch, wall, plinth, stair, statue, ruin               what the halls are made of
		link, ring, rubble, shard                                     chains, ring segments with writing, what has broken off
		sign, mark, rift     a symbol that stands by itself; the lines of light on the ground; a tear
		leaf, gear, bolt, doorWorks()                                 the doors, and where their workings sit
	Own designs, all of them. The writing is nobody's: strokes on a six-sided lattice (Stone.strokes).
]]
local Lay = require(game:GetService("ReplicatedStorage"):WaitForChild("LifeSim"):WaitForChild("Beneath"):WaitForChild("Lay")) :: any

local Stone: any = {}
local V, V2, CF, A, C3 = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.new
local sin, cos, pi, max, min, abs, sqrt, floor = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor

-- ═════ HOW IT LOOKS ═════
Stone.LOOK = {
	black = Color3.fromRGB(134, 130, 156), -- (the shapes' greys make it dark: their flat faces are about a third of this)
	pillar = Color3.fromRGB(172, 167, 200),
	deep = Color3.fromRGB(128, 108, 192), -- deep violet, for what hangs far off
	pale = Color3.fromRGB(226, 224, 238), -- pale white stone
	white = Color3.fromRGB(250, 249, 255), -- the plate's last state
	violet = Color3.fromRGB(86, 58, 150),
	crack = Color3.fromRGB(150, 196, 230), -- pale blue, and only in cracks
	dim = Color3.fromRGB(70, 92, 122),
	material = Enum.Material.Basalt,
	smooth = Enum.Material.Slate,
	light = Enum.Material.Neon, -- (thin lines only, never a face of anything)
}
-- the shades the shapes are made in
local FACE, SIDE, UNDER, EDGE, CUT = 0.3, 0.24, 0.16, 0.95, 0.06
local FLOOR = 0.44 -- (what you walk on is paler than the walls: shared/Beneath/Mood.FLOOR)
Stone.FLOOR = FLOOR * 0.9 -- (the darkest flag of it)

local function h(i: number, j: number?, k: number?): number
	local s = sin(i * 127.1 + (j or 0) * 311.7 + (k or 0) * 74.7 + 0.137) * 43758.5453
	return s - floor(s)
end
local function hs(i: number, j: number?, k: number?): number
	return h(i, j, k) * 2 - 1
end
Stone.h, Stone.hs = h, hs

-- ═════ TOOLS ═════
local function new(): any
	return { v = {}, c = {}, t = {} }
end
-- (it takes the shade's light only, the same from every side: no lamp and no sun finds it)
local function unlit(m: any): any
	m.n = table.create(#m.v, V(0, -1, 0))
	return m
end
local function grey(s: any): Color3
	if typeof(s) == "Color3" then
		return s
	end
	s = math.clamp(s, 0, 1)
	return C3(s, s, s)
end
-- a flat face of its own corners. `inside`: a point behind it (it is turned to look away from that). Faces that look down
-- are darker than those that look up, and no two are quite alike
local function face(m: any, pts: { Vector3 }, shade: any, inside: Vector3?, n0: Vector3?)
	local n = (pts[2] - pts[1]):Cross(pts[3] - pts[1])
	if n.Magnitude < 1e-7 and #pts > 3 then
		n = (pts[3] - pts[1]):Cross(pts[4] - pts[1])
	end
	if n.Magnitude < 1e-7 then
		return
	end
	n = n.Unit
	local turn = (inside and n:Dot(pts[1] - inside) < 0) or (n0 and n:Dot(n0) < 0)
	local up = if turn then -n.Y else n.Y
	local base = #m.v
	local k = (0.84 + 0.16 * up) * (0.94 + 0.12 * h(base, #pts))
	for i = 1, #pts do
		local j = if turn then #pts + 1 - i else i
		m.v[base + i] = pts[j]
		m.c[base + i] = grey((if type(shade) == "table" then shade[j] else shade) * k)
	end
	local t = m.t
	for i = 2, #pts - 1 do
		t[#t + 1], t[#t + 2], t[#t + 3] = base + 1, base + i, base + i + 1
	end
end
local function join(m: any, o: any, cf: CFrame?, s: number?)
	local n = #m.v
	for i, p in o.v do
		local q = if s then p * s else p
		m.v[n + i] = if cf then cf * q else q
		m.c[n + i] = o.c[i]
	end
	local t = m.t
	for _, i in o.t do
		t[#t + 1] = i + n
	end
	if o.light then
		m.light = m.light or new()
		join(m.light, o.light, cf, s)
	end
	return m
end
Stone.join, Stone.new, Stone.face = join, new, face

-- corners of a flat outline (x, z), all moved `by` studs inward
local function inset(poly: { Vector2 }, by: number): { Vector2 }
	local n, out = #poly, {}
	local area = 0
	for i = 1, n do
		local a, b = poly[i], poly[i % n + 1]
		area += a.X * b.Y - b.X * a.Y
	end
	local side = if area > 0 then 1 else -1
	for i = 1, n do
		local a, b, c = poly[(i - 2) % n + 1], poly[i], poly[i % n + 1]
		local d, e = b - a, c - b
		if d.Magnitude < 1e-5 or e.Magnitude < 1e-5 then
			out[i] = b
			continue
		end
		d, e = d.Unit, e.Unit
		local n1, n2 = V2(-d.Y, d.X) * side, V2(-e.Y, e.X) * side
		local m = n1 + n2
		local k = m:Dot(n1)
		out[i] = if k < 0.25 then b + n1 * by else b + m * (by / k)
	end
	return out
end
local function ring(poly: { Vector2 }, y: number, k: number?, at: Vector2?): { Vector3 }
	local out = {}
	for i, p in poly do
		local q = if k then (if at then at + (p - at) * k else p * k) else p
		out[i] = V(q.X, y, q.Y)
	end
	return out
end
local function band(m: any, a: { Vector3 }, b: { Vector3 }, shade: any, inside: Vector3, but: any?)
	local n = #a
	for i = 1, n do
		if not (but and but[i]) then -- (but: those sides that stand against another stone)
			local j = i % n + 1
			face(m, { a[i], a[j], b[j], b[i] }, shade, inside)
		end
	end
end
local function middle(poly: { Vector2 }): Vector2
	local s = V2(0, 0)
	for _, p in poly do
		s += p
	end
	return s / #poly
end
-- a standing body of any convex outline, from y0 to y1, its edges worn off
--	o: but ({ [side] = true }: not these), ever (nor their worn edges), ch, chb (how much is worn off above, below), shade, edge, open (no bottom), openTop, top (its outline up there, times this)
local function prism(m: any, poly: { Vector2 }, y0: number, y1: number, o_: any?)
	local o = o_ or {}
	local ch, chb = o.ch or 0.35, o.chb or 0
	local mid = middle(poly)
	local inside = V(mid.X, (y0 + y1) / 2, mid.Y)
	local up = o.top or 1
	local shade = o.shade or SIDE
	local lowRing = ring(poly, y0 + chb)
	local highRing = ring(poly, y1 - ch, up, mid)
	band(m, lowRing, highRing, shade, inside, o.but)
	local upper = {}
	for i, p in highRing do
		upper[i] = V2(p.X, p.Z)
	end
	if ch > 0 then
		upper = inset(upper, ch)
		band(m, highRing, ring(upper, y1), o.edge or EDGE, inside, o.ever)
	end
	if not o.openTop then
		face(m, ring(upper, y1), o.face or FACE, inside)
	end
	if chb > 0 then
		local lower = inset(poly, chb)
		band(m, lowRing, ring(lower, y0), o.edgeb or o.edge or EDGE, inside, o.ever)
		if not o.open then
			face(m, ring(lower, y0), o.under or UNDER, inside)
		end
	elseif not o.open then
		face(m, lowRing, o.under or UNDER, inside)
	end
end
local function gon(n: number, r: number, turn: number?): { Vector2 }
	local out = {}
	for i = 1, n do
		local a = (turn or 0) + (i - 1) / n * 2 * pi
		out[i] = V2(cos(a) * r, sin(a) * r)
	end
	return out
end
local function rect(w: number, l: number, cut: number?): { Vector2 }
	local x, z, c = w / 2, l / 2, cut or 0
	if c <= 0 then
		return { V2(-x, -z), V2(x, -z), V2(x, z), V2(-x, z) }
	end
	return { V2(-x + c, -z), V2(x - c, -z), V2(x, -z + c), V2(x, z - c), V2(x - c, z), V2(-x + c, z), V2(-x, z - c), V2(-x, -z + c) }
end
-- a block with worn edges, its middle at cf
local function block(m: any, cf: CFrame, size: Vector3, ch: number?, shade: number?, edge: number?, but: any?)
	local b = new()
	prism(b, rect(size.X, size.Z), -size.Y / 2, size.Y / 2, { but = but, ever = but, ch = ch or 0.3, chb = ch or 0.3, shade = shade, edge = edge, face = shade and shade * 1.15, under = shade and shade * 0.7 })
	join(m, b, cf)
end
Stone.prism, Stone.block, Stone.gon, Stone.rect, Stone.inset = prism, block, gon, rect, inset

-- a line cut into a flat place: a ribbon from dark to pale across its width, so it reads as a groove that catches light.
-- cf: the plane (its Y looks out of it); pts: on it (x, z)
local function stroke(m: any, cf: CFrame, pts: { Vector2 }, w: number, a: number, b: number, lift: number)
	for i = 1, #pts - 1 do
		local p, q = pts[i], pts[i + 1]
		local d = q - p
		local long = d.Magnitude
		if long > 1e-3 then
			d /= long
			local n = V2(-d.Y, d.X) * (w / 2)
			local e = d * (w * 0.18)
			p -= e
			q += e
			local y = lift * (1 + 0.15 * (i % 3))
			local base = #m.v
			for k, x in { p - n, q - n, q + n, p + n } do
				m.v[base + k] = cf * V(x.X, y, x.Y)
				m.c[base + k] = grey(if k < 3 then a else b)
			end
			local t = m.t
			-- (turned to look out of its plane)
			local look = (m.v[base + 2] - m.v[base + 1]):Cross(m.v[base + 3] - m.v[base + 1]):Dot(cf.UpVector) > 0
			for _, k in if look then { 1, 2, 3, 1, 3, 4 } else { 1, 3, 2, 1, 4, 3 } do
				t[#t + 1] = base + k
			end
		end
	end
end
Stone.stroke = stroke
local function groove(m: any, cf: CFrame, pts: { Vector2 }, w: number, lift: number?, pale: number?)
	stroke(m, cf, pts, w, 0.02, EDGE * (pale or 0.85), lift or 0.05)
end
local function glow(m: any, cf: CFrame, pts: { Vector2 }, w: number, lift: number?)
	m.light = m.light or new()
	stroke(m.light, cf, pts, w, 1, 0.8, lift or 0.07)
end
-- a crack: from a to b, never straight
local function jag(a: Vector2, b: Vector2, n: number, seed: number, wild: number?): { Vector2 }
	local out = {}
	local d = b - a
	local side = V2(-d.Y, d.X) * (wild or 0.12)
	for i = 0, n do
		local k = i / n
		out[i + 1] = a + d * k + side * (hs(i, seed, 3) * (if i == 0 or i == n then 0 else 1))
	end
	return out
end
Stone.glow, Stone.jag = glow, jag

-- ═════ THE WRITING ═════ strokes on a six-sided lattice: a spine, a part of the rim, and a mark or two. i: any number
local signs: { [number]: any } = {}
function Stone.strokes(i: number): { { Vector2 } }
	i = i % 48
	if signs[i] then
		return signs[i]
	end
	local function rim(k: number, r: number?): Vector2
		local a = pi / 6 + k * pi / 3
		return V2(cos(a), sin(a)) * (r or 1)
	end
	local a = floor(h(i, 1) * 6)
	local b = a + 2 + floor(h(i, 2) * 3)
	local out = {}
	local kind = floor(h(i, 3) * 3)
	if kind == 0 then
		table.insert(out, { rim(a), V2(0, 0), rim(b) })
	elseif kind == 1 then
		table.insert(out, { rim(a), rim(a, 0.5), rim(b, 0.5), rim(b) })
	else
		table.insert(out, { rim(a), rim(a + 3) })
		table.insert(out, { rim(a + 1, 0.5), rim(a + 2, 0.5) })
	end
	local c = b + 1 + floor(h(i, 4) * 2)
	local part = { rim(c), rim(c + 1) }
	if h(i, 5) < 0.6 then
		table.insert(part, rim(c + 2))
	end
	table.insert(out, part)
	local d = rim(floor(h(i, 6) * 6), 0.62)
	if h(i, 7) < 0.55 then
		table.insert(out, { d + V2(0, 0.17), d + V2(0.17, 0), d + V2(0, -0.17), d + V2(-0.17, 0), d + V2(0, 0.17) })
	else
		local e = V2(-d.Y, d.X).Unit * 0.22
		table.insert(out, { d - e, d + e })
		table.insert(out, { d * 1.35 - e * 0.7, d * 1.35 + e * 0.7 })
	end
	signs[i] = out
	return out
end
-- one of them on a plane: at (x, z), so big
local function write(m: any, cf: CFrame, i: number, at: Vector2, big: number, w: number, bright: boolean?, lift: number?)
	for _, s in Stone.strokes(i) do
		local pts = {}
		for k, p in s do
			pts[k] = at + p * big
		end
		if bright then
			glow(m, cf, pts, w, lift)
		else
			groove(m, cf, pts, w, lift)
		end
	end
end
Stone.write = write

-- ═════ CRACKED FLOORS ═════
-- an outline cut by a line: what lies on the side of `p` (n looks out)
local function clip(poly: { Vector2 }, p: Vector2, n: Vector2): { Vector2 }
	local out = {}
	local c = #poly
	for i = 1, c do
		local a, b = poly[i], poly[i % c + 1]
		local da, db = (a - p):Dot(n), (b - p):Dot(n)
		if da <= 0 then
			table.insert(out, a)
		end
		if (da < 0 and db > 0) or (da > 0 and db < 0) then
			table.insert(out, a + (b - a) * (da / (da - db)))
		end
	end
	return out
end
-- an outline broken round these middles -> the pieces, and the cracks between them { a, b, i, j }
local function shatter(poly: { Vector2 }, seeds: { Vector2 }, far: number?): ({ { Vector2 } }, { any })
	local cells, cracks = {}, {}
	for i, s in seeds do
		local cell = poly
		for j, q in seeds do
			if i ~= j and (not far or (q - s).Magnitude < far) then
				cell = clip(cell, (s + q) / 2, (q - s).Unit)
			end
		end
		-- (corners that lie on one another make faces of nothing)
		local clean = {}
		for k, p in cell do
			if (p - cell[k % #cell + 1]).Magnitude > 0.25 then
				table.insert(clean, p)
			end
		end
		cells[i] = clean
		for k, p in clean do
			local q = clean[k % #clean + 1]
			local mid = (p + q) / 2
			for j = i + 1, #seeds do
				if abs((mid - s).Magnitude - (mid - seeds[j]).Magnitude) < 0.02 and (q - p).Magnitude > 1.5 then
					table.insert(cracks, { p, q, i, j })
					break
				end
			end
		end
	end
	return cells, cracks
end
-- one piece of floor: its top at y 0 (a crack runs round it), and broken rock under it that grows thin
--	deep: how far down it reaches (0: only the floor), at: where it grows toward
local function flag(m: any, cell: { Vector2 }, seed: number, thick: number, deep: number, shade: number?)
	if #cell < 3 then
		return
	end
	local mid = middle(cell)
	local top = inset(cell, 0.24)
	local rim = inset(cell, 0.06)
	local inside = V(mid.X, -thick / 2, mid.Y)
	local s = (shade or FLOOR) * (0.96 + 0.2 * h(seed, 11))
	face(m, ring(top, 0), s, inside)
	band(m, ring(top, 0), ring(rim, -0.3), EDGE * (0.4 + 0.32 * h(seed, 12)), inside)
	if deep <= 0 then
		band(m, ring(rim, -0.3), ring(rim, -1.3), CUT, inside)
		return
	end
	-- down: the cut side, a broken ledge, and then the rock
	local a = ring(rim, -0.3)
	local b = ring(inset(cell, 0.35), -thick * (0.8 + 0.2 * h(seed, 13)))
	band(m, a, b, SIDE, inside)
	local lean = V2(hs(seed, 14), hs(seed, 15)) * (deep * 0.06)
	local last, at = b, mid
	local rows = { { thick + 1.5 + h(seed, 16) * 2, 0.97, 0.5 }, { deep * (0.45 + 0.15 * h(seed, 17)), 0.72 + 0.16 * h(seed, 18), 0.24 }, { deep * (0.74 + 0.1 * h(seed, 19)), 0.42 + 0.14 * h(seed, 20), 0.2 } }
	for r, q in rows do
		at += lean * (r / 2)
		local y = -max(q[1], thick + r)
		local nextRing = {}
		for i, p in cell do
			local k = q[2] * (1 + 0.14 * hs(seed + i, r, 21))
			local g = at + (p - mid) * k
			nextRing[i] = V(g.X, y - h(seed + i, r, 22) * deep * 0.07, g.Y)
		end
		-- (corners that don't lie in one plane: two faces each)
		for i = 1, #cell do
			local j = i % #cell + 1
			local ins = V(mid.X, (last[i].Y + y) / 2, mid.Y)
			face(m, { last[i], last[j], nextRing[j] }, q[3] * (0.9 + 0.3 * h(i, seed, r)), ins)
			face(m, { last[i], nextRing[j], nextRing[i] }, q[3] * (0.9 + 0.3 * h(i, seed, r + 7)), ins)
		end
		last = nextRing
	end
	local tip = V(at.X + lean.X, -deep, at.Y + lean.Y)
	for i = 1, #cell do
		face(m, { last[i], last[i % #cell + 1], tip }, UNDER * (0.8 + 0.4 * h(i, seed, 30)), V(at.X, last[i].Y + 2, at.Y))
	end
end
-- a line over a broken floor: only where there is stone (never across a crack). lines: { { pts, w } }
local function engrave(m: any, cell: { Vector2 }, lines: { any }, lift: number?)
	if #cell < 3 then
		return
	end
	local safe = inset(cell, 0.5)
	local mid = middle(safe)
	for _, l in lines do
		for i = 1, #l[1] - 1 do
			local a, b = l[1][i], l[1][i + 1]
			local t0, t1 = 0, 1
			local d = b - a
			for k = 1, #safe do
				local p, q = safe[k], safe[k % #safe + 1]
				local e = q - p
				local n = V2(e.Y, -e.X)
				if n:Dot(mid - p) > 0 then
					n = -n
				end
				local da, dd = (a - p):Dot(n), d:Dot(n)
				if abs(dd) < 1e-9 then
					if da > 0 then
						t0, t1 = 1, 0
					end
				elseif dd > 0 then
					t1 = min(t1, -da / dd)
				else
					t0 = max(t0, -da / dd)
				end
			end
			if t1 - t0 > 0.02 then
				groove(m, CF(), { a + d * t0, a + d * t1 }, l[2], lift or 0.04, 0.72)
			end
		end
	end
end
local function arcLine(r: number, a0: number, a1: number, n: number, at: Vector2?): { Vector2 }
	local out = {}
	for i = 0, n do
		local a = a0 + (a1 - a0) * i / n
		out[i + 1] = (at or V2(0, 0)) + V2(cos(a), sin(a)) * r
	end
	return out
end
local function signLines(out: { any }, i: number, at: Vector2, big: number, w: number)
	for _, s in Stone.strokes(i) do
		local pts = {}
		for k, p in s do
			pts[k] = at + p * big
		end
		table.insert(out, { pts, w })
	end
end

-- ═════ THE PLATE'S SLABS ═════ origin: the middle of its top. Flat sides left and right, as in Lay
Stone.SLABS = 6
local plans: { [number]: any } = {}
local function slabPlan(seed: number): any
	local v = (seed - 1) % Stone.SLABS + 1
	if plans[v] then
		return plans[v]
	end
	local hex = {}
	for k = 1, 6 do
		local x, z = Lay.corner(k)
		hex[k] = V2(x, z)
	end
	hex = inset(hex, 0.12)
	local seeds = { V2(hs(v, 1), hs(v, 2)) * 4 }
	local round = 6 + v % 3
	for k = 1, round do
		local a = (k + hs(v, k, 4) * 0.22) / round * 2 * pi + v
		local r = 13.5 + hs(v, k, 5) * 2.6
		table.insert(seeds, V2(cos(a) * r, sin(a) * r))
	end
	local cells, cracks = shatter(hex, seeds)
	local lines: { any } = {}
	if v == 1 then
		-- rings, and the writing between them
		for _, r in { 9, 15.5 } do
			table.insert(lines, { arcLine(r, 0, 2 * pi, 30), 0.5 })
		end
		for k = 0, 11 do
			signLines(lines, k * 5 + 1, V2(cos(k / 12 * 2 * pi), sin(k / 12 * 2 * pi)) * 12.2, 1.9, 0.34)
		end
	elseif v == 2 then
		signLines(lines, 7, V2(0, 0), 14, 0.9)
	elseif v == 3 then
		for k = -2, 2 do
			table.insert(lines, { { V2(k * 7, -24), V2(k * 7, 24) }, 0.45 })
		end
		for k = 0, 5 do
			signLines(lines, k * 3 + 2, V2((k % 2) * 14 - 7, k * 6 - 15), 2.2, 0.36)
		end
	elseif v == 4 then
		table.insert(lines, { arcLine(17, 0.4, 3.9, 16), 0.6 })
		table.insert(lines, { arcLine(14.6, 0.4, 3.9, 16), 0.35 })
		table.insert(lines, { { V2(-20, 3), V2(20, -3) }, 0.5 })
	elseif v == 5 then
		for k = 0, 5 do
			local a = k * pi / 3 + pi / 6
			table.insert(lines, { { V2(cos(a), sin(a)) * 6, V2(cos(a), sin(a)) * 21 }, 0.5 })
		end
		table.insert(lines, { arcLine(6, pi / 6, pi / 6 + 2 * pi, 6), 0.6 })
		table.insert(lines, { arcLine(18, pi / 6, pi / 6 + 2 * pi, 6), 0.4 })
	else
		table.insert(lines, { arcLine(12, 2.2, 6.9, 18), 0.5 })
		signLines(lines, 23, V2(9, 9), 4.6, 0.55)
		signLines(lines, 31, V2(-9, -7), 3, 0.42)
	end
	plans[v] = { v = v, cells = cells, cracks = cracks, lines = lines, seeds = seeds }
	return plans[v]
end
local function slabPiece(p: any, i: number): any
	local m = new()
	local r = p.seeds[i].Magnitude
	flag(m, p.cells[i], p.v * 40 + i, 6, 15 + 13 * (1 - min(1, r / 20)) + 7 * h(p.v, i, 6))
	engrave(m, p.cells[i], p.lines)
	return m
end
function Stone.slab(seed: number): any
	local p = slabPlan(seed)
	local m = new()
	for i in p.cells do
		join(m, slabPiece(p, i))
	end
	-- (light in some of the cracks, deep in them)
	for k, q in p.cracks do
		if h(p.v, k, 8) < 0.34 then
			glow(m, CF(), jag(q[1], q[2], 3, k + p.v, 0.02), 0.3, -0.24)
		end
	end
	return m
end
-- every crack of it, as light: what it shows before it goes. Only `light`
function Stone.slabCracks(seed: number): any
	local p = slabPlan(seed)
	local m = new()
	for k, q in p.cracks do
		glow(m, CF(), jag(q[1], q[2], 3, k + p.v, 0.02), 0.5, 0.03)
	end
	for _, cell in p.cells do
		for k, a in cell do
			local b = cell[k % #cell + 1]
			-- (and where it meets its neighbors)
			local out = max(abs(a.X), abs(a.X) / 2 + abs(a.Y) * sqrt(3) / 2)
			local out2 = max(abs(b.X), abs(b.X) / 2 + abs(b.Y) * sqrt(3) / 2)
			if out > Lay.ACROSS / 2 - 0.4 and out2 > Lay.ACROSS / 2 - 0.4 then
				glow(m, CF(), { a * 0.985, b * 0.985 }, 0.34, 0.03)
			end
		end
	end
	return m
end
-- what it breaks into -> { { mesh, at = Vector3 (its own middle, from the slab's) } }; each mesh is told from `at`
function Stone.slabPieces(seed: number): { any }
	local p = slabPlan(seed)
	local out = {}
	for i, cell in p.cells do
		local m = slabPiece(p, i)
		local c = middle(cell)
		local at = V(c.X, -6, c.Y)
		for k, q in m.v do
			m.v[k] = q - at
		end
		table.insert(out, { mesh = m, at = at })
	end
	return out
end

-- ═════ FLOORS ═════
-- a floor of flags, w (x) by l (z). origin: the middle of its top. o: w, l, deep (broken rock under it; 0: none),
-- each (how big a flag is), thick, lines (writing on it: 0 to 1), rim (how ragged its edge is, studs inward)
function Stone.land(seed: number, o: any): any
	local w, l, each = o.w, o.l, o.each or 15
	local m = new()
	local nx, nz = max(1, floor(w / each + 0.5)), max(1, floor(l / each + 0.5))
	local seeds = {}
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			table.insert(seeds, V2(((i + 0.5 + hs(i, j, seed) * 0.27) / nx - 0.5) * w, ((j + 0.5 + hs(j, i, seed + 9) * 0.27 + (i % 2) * 0.25 - 0.12) / nz - 0.5) * l))
		end
	end
	local cells, cracks = shatter(rect(w, l), seeds, each * 3.2)
	local deep = o.deep or 0
	local lines: { any } = {}
	if (o.lines or 0) > 0 then
		for k = 0, floor(w * l / 700 * o.lines) do
			local at = V2(hs(k, seed, 41) * (w / 2 - 6), hs(k, seed, 42) * (l / 2 - 6))
			signLines(lines, k * 7 + seed, at, 2.4 + 2 * h(k, seed, 43), 0.42)
		end
	end
	for i, cell in cells do
		local s = seeds[i]
		local edge = 1 - min(1, min(w / 2 - abs(s.X), l / 2 - abs(s.Y)) / (each * 1.4))
		flag(m, cell, seed * 31 + i, o.thick or 6, if deep > 0 then deep * (0.62 + 0.38 * h(i, seed, 44)) * (1 - 0.45 * edge) else 0)
		if #lines > 0 then
			engrave(m, cell, lines)
		end
	end
	for k, q in cracks do
		if h(k, seed, 45) < (o.light or 0.1) then
			glow(m, CF(), jag(q[1], q[2], 4, k + seed, 0.02), 0.26, -0.22)
		end
	end
	return m
end
-- one of the Well's stones: round enough for the cylinder the server stands there. o: r. origin: the middle of its top
function Stone.stone(seed: number, o: any): any
	local r = o.r
	local n = 11
	local out = {}
	for k = 1, n do
		local a = k / n * 2 * pi
		local q = r * (1.005 + 0.03 * hs(k, seed, 51))
		out[k] = V2(cos(a) * q, sin(a) * q)
	end
	local seeds = {}
	for k = 1, 5 do
		local a = (k + hs(k, seed, 52) * 0.25) / 5 * 2 * pi
		seeds[k] = V2(cos(a), sin(a)) * (r * (0.5 + 0.14 * h(k, seed, 53)))
	end
	local cells, cracks = shatter(out, seeds)
	local lines: { any } = { { arcLine(r * 0.78, 0, 2 * pi, if o.lean then 12 else 24), 0.42 } }
	if not o.lean then
		table.insert(lines, { arcLine(r * 0.7, 0, 2 * pi, 24), 0.24 })
	end
	signLines(lines, seed * 5, V2(0, 0), r * 0.42, 0.5)
	local m = new()
	for i, cell in cells do
		flag(m, cell, seed * 17 + i, 6, r * (1.2 + 0.7 * h(i, seed, 54)))
		engrave(m, cell, lines)
	end
	for k, q in cracks do
		if k % 2 == seed % 2 then
			glow(m, CF(), jag(q[1], q[2], 4, k + seed, 0.02), 0.28, -0.24)
		end
	end
	return m
end

-- ═════ PILLARS ═════ origin: the middle of its foot. o: high, r, broken (its top is gone), bare (no writing), hang (no foot)
local function flute(r: number, n: number, deep: number, turn: number): { Vector2 }
	local out = {}
	for k = 0, n * 2 - 1 do
		local a = turn + k / (n * 2) * 2 * pi
		local q = if k % 2 == 0 then r else r * deep
		out[k + 1] = V2(cos(a) * q, sin(a) * q)
	end
	return out
end
-- a shaft with cut flutes isn't convex: its bands look away from the axis
local function shell(m: any, a: { Vector3 }, b: { Vector3 }, shade: number)
	local n = #a
	for i = 1, n do
		local j = i % n + 1
		local mid = (a[i] + a[j] + b[i] + b[j]) / 4
		face(m, { a[i], a[j], b[j], b[i] }, shade * (if i % 2 == 0 then 1.12 else 0.86), nil, V(mid.X, 0, mid.Z))
	end
end
function Stone.pillar(seed: number, o_: any?): any
	local o = o_ or {}
	local high, r = o.high or 190, o.r or 6
	local m = new()
	local y = 0
	if not o.hang then
		-- layered feet, each turned against the one under it
		for k, q in { { 1.5, 0.4 }, { 1.3, 0.34 }, { 1.16, 0.5 } } do
			local t = r * q[2]
			prism(m, gon(6, r * q[1] * 1.08, k * pi / 6 + seed), y, y + t, { ch = r * 0.07, open = true, shade = SIDE * (1.1 - k * 0.06) })
			y += t
		end
	end
	local cap = r * 1.7
	local top = if o.broken then high * (0.35 + 0.4 * h(seed, 61)) else high - cap
	local drums = max(2, floor((top - y) / (r * (if o.lean then 7.5 else 4.2)) + 0.5))
	local each = (top - y) / drums
	local turn = seed * 0.7
	local at = V2(0, 0)
	local face8 = nil
	for k = 1, drums do
		local y1 = y + each
		turn += hs(seed, k, 62) * 0.1
		at = V2(hs(seed, k, 63), hs(seed, k, 64)) * (r * 0.035)
		local poly = flute(r, if o.lean then 4 else 6, 0.87, turn)
		for i, p in poly do
			poly[i] = p + at
		end
		local small = {}
		for i, p in poly do
			small[i] = p * 0.9
		end
		local g = r * 0.07
		-- (a band cut out between two drums)
		shell(m, ring(small, y), ring(small, y + g), CUT)
		shell(m, ring(small, y + g), ring(poly, y + g * 2), EDGE * 0.8)
		if k == drums and o.broken then
			local jagged, mid = {}, V(at.X, y1 - each * 0.35, at.Y)
			for i, p in poly do
				jagged[i] = V(p.X, y1 - each * (0.1 + 0.55 * h(i, seed, 65)) * (if h(i, seed, 66) < 0.5 then 1 else 0.4), p.Y)
			end
			shell(m, ring(poly, y + g * 2), jagged, SIDE)
			for i = 1, #poly do
				face(m, { jagged[i], jagged[i % #poly + 1], mid }, EDGE * 0.62, nil, V(0, 1, 0))
			end
		else
			shell(m, ring(poly, y + g * 2), ring(poly, y1 - g), SIDE)
			shell(m, ring(poly, y1 - g), ring(small, y1), EDGE * 0.8)
		end
		-- writing round one drum, and a crack up another
		for i = 1, #poly do
			local a, b = poly[i], poly[i % #poly + 1]
			local mid = (a + b) / 2
			local out3 = V(b.Y - a.Y, 0, a.X - b.X)
			if out3:Dot(V(mid.X - at.X, 0, mid.Y - at.Y)) < 0 then
				out3 = -out3
			end
			local wide = (b - a).Magnitude
			local yAxis = out3.Unit
			local xAxis = V(0, 1, 0):Cross(yAxis)
			local plane = CFrame.fromMatrix(V(mid.X, (y + y1) / 2, mid.Y), xAxis, yAxis, xAxis:Cross(yAxis))
			if not o.bare and k == 2 and not (o.lean and i % 2 == 0) then
				write(m, plane, i * 3 + seed, V2(0, 0), wide * 0.3, r * 0.05, false, r * 0.012)
			end
			if k == 1 + seed % max(1, drums - 1) and i == 1 + seed % 12 or (k == 3 and i == 7) then
				face8 = { plane, wide, y1 - y }
			end
		end
		if face8 and not o.bare then
			local z = face8[3] * 0.42
			glow(m, face8[1], jag(V2(-face8[2] * 0.25, -z), V2(face8[2] * 0.2, z), 7, seed + k, 0.09), r * 0.045, r * 0.014)
			face8 = nil
		end
		y = y1
	end
	if not o.broken then
		for k, q in { { 1.12, 0.45 }, { 1.3, 0.5 }, { 1.56, 0.75 } } do
			local t = r * q[2]
			-- (below: it is only ever seen from below, and has nothing on top)
			prism(m, gon(6, r * q[1] * 1.08, k * pi / 6 + seed), y, y + t, { ch = if o.below then 0 else r * 0.05, chb = r * 0.1, openTop = o.below, shade = SIDE * (0.9 + k * 0.08) })
			y += t
		end
	end
	return m
end

-- ═════ ARCHES ═════ standing in the x-y plane, origin: the middle between its two feet. o: span (between its feet, inside),
-- thick, deep, broken (how many of its stones are gone), point (how much higher than a half circle)
function Stone.arch(seed: number, o_: any?): any
	local o = o_ or {}
	local R, thick, deep, n = (o.span or 72) / 2, o.thick or 7, o.deep or 8, o.n or 11
	if o.lean then
		n = max(7, n - 4) -- (an odd number: one of them is the key)
	end
	local point = o.point or 1.15
	local m = new()
	for k = 1, n do
		local gone = o.broken and h(k, seed, 71) < o.broken and k > 2 and k < n - 1
		if not gone then
			local key = k == (n + 1) / 2
			local a0, a1 = pi * (k - 1) / n + 0.012, pi * k / n - 0.012
			local out = thick * (if key then 1.3 else 1 + 0.1 * (k % 2))
			local d = deep * (if key then 1.16 else 0.94 + 0.1 * (k % 2))
			local function p(a: number, q: number): Vector2
				return V2(cos(a) * q, sin(a) * q * point)
			end
			local b = new()
			prism(b, { p(a0, R), p(a0, R + out), p(a1, R + out), p(a1, R) }, -d / 2, d / 2, { ch = 0.5, chb = 0.5, but = if o.lean then { [1] = k > 1, [3] = k < n } else nil })
			-- (lean: only its key is written on. They hang a hundred studs up in the dark)
			if key or k % 3 == 0 and not o.lean then
				local a = (a0 + a1) / 2
				local c = p(a, R + out / 2)
				write(b, CF(0, d / 2, 0), k + seed, c, out * 0.3, 0.3, false, 0.08)
				write(b, CF(0, -d / 2, 0) * A(pi, 0, 0), k + seed, V2(c.X, -c.Y), out * 0.3, 0.3, false, 0.08)
			end
			-- (made lying down: stood up)
			join(m, b, A(-pi / 2, 0, 0))
		end
	end
	return m
end

-- ═════ WALLS ═════ a stretch of wall of big courses, w (x) by high (y), its face looks along +z. origin: the middle of its
-- face's foot line (z = 0 is the server's wall: nothing stands further out than `out`). o: w, high, niche (a deep place behind
-- a statue), lines
function Stone.wall(seed: number, o: any): any
	local w, high, out = o.w, o.high, o.out or 2
	local m = new()
	local function plate(x0: number, x1: number, y0: number, y1: number, z: number, shade: number?)
		if x1 - x0 < 0.5 or y1 - y0 < 0.5 then
			return
		end
		local ch = 0.28
		local b = new()
		-- (only what can be seen of it: its face and its worn edges)
		local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
		local inside = V(cx, cy, z - 3)
		local a = { V(x0, y0, z - ch), V(x1, y0, z - ch), V(x1, y1, z - ch), V(x0, y1, z - ch) }
		local f = { V(x0 + ch, y0 + ch, z), V(x1 - ch, y0 + ch, z), V(x1 - ch, y1 - ch, z), V(x0 + ch, y1 - ch, z) }
		face(b, f, shade or FACE * 0.9, inside)
		band(b, a, f, EDGE * 0.55, inside)
		join(m, b)
	end
	local y, row = 0, 0
	local half = w / 2
	local lean = if o.lean then 1.75 else 1 -- (fewer, greater courses)
	do
		-- (the dark behind the joints: its courses have no sides of their own)
		face(m, { V(-half, 0, -0.4), V(half, 0, -0.4), V(half, high, -0.4), V(-half, high, -0.4) }, CUT, nil, V(0, 0, 1))
	end
	local nw, nh = (o.niche or 0) / 2, if o.niche then o.nicheHigh or high * 0.62 else 0
	while y < high - 1 do
		row += 1
		local t = min(high - y, (7 + 7 * h(row, seed, 81)) * lean)
		if high - y - t < 3 then
			t = high - y
		end
		local x = -half
		local k = 0
		while x < half - 0.5 do
			k += 1
			local long = (11 + 13 * h(row, k, seed + 82)) * lean
			if half - x - long < 5 then
				long = half - x
			end
			local z = out * (0.25 + 0.7 * h(row, k, seed + 83))
			if h(row, k, seed + 86) < 0.06 then
				z = 0.1 -- (one of them has fallen out)
			end
			local x1 = x + long
			if nw > 0 and y < nh then
				plate(x, min(x1, -nw), y, y + t, z)
				plate(max(x, nw), x1, y, y + t, z)
				if y + t > nh and x <= 0 and x1 > 0 then
					plate(-nw, nw, nh, y + t, z) -- (over the niche it is whole again)
				end
			else
				plate(x, x1, y, y + t, z)
			end
			if z > out * 0.5 and long > 12 and t > 8 and h(row, k, seed + 84) < 0.3 and (nw == 0 or y > nh) then
				write(m, CF(x + long / 2, y + t / 2, z) * A(pi / 2, 0, 0), row * 5 + k, V2(0, 0), t * 0.3, 0.42, false, 0.05)
			end
			x = x1
		end
		y += t
	end
	if nw > 0 then
		-- the niche: a frame that stands out (its back is in the wall), and writing at its back
		local BACK = { true }
		for s = -1, 1, 2 do
			block(m, CF(s * (nw + 1), nh / 2, out * 0.5), V(2.6, nh, out + 1), 0.35, SIDE * 1.15, nil, BACK)
		end
		for k, q in { { 3.4, 3 }, { 1.4, 2.4 }, { -0.8, 1.8 } } do
			block(m, CF(0, nh + 1 + (k - 1) * 2.2, out * 0.5), V(nw * 2 + q[1] * 2, 2.1, out + q[2] - 1), 0.3, SIDE * (1 + k * 0.08), nil, BACK)
		end
		face(m, { V(-nw, 0, 0.05), V(nw, 0, 0.05), V(nw, nh, 0.05), V(-nw, nh, 0.05) }, { CUT, CUT, UNDER, UNDER }, nil, V(0, 0, 1))
		for k = 0, 4 do
			for s = -1, 1, 2 do
				write(m, CF(s * nw * 0.52, nh * 0.34 + k * nh * 0.13, 0.05) * A(pi / 2, 0, 0), k * 2 + seed * 3 + s, V2(0, 0), nh * 0.045, 0.3, k == seed % 5 and s > 0, 0.06)
			end
		end
	end
	if o.crack then
		-- (one long crack that forks)
		local x0 = half * 0.3
		local plane = CF(x0, high * 0.45, out) * A(pi / 2, 0, 0)
		local main = jag(V2(0, high * 0.2), V2(-5, -high * 0.17), 11, seed, 0.07)
		glow(m, plane, main, 0.2, 0.04)
		glow(m, plane, jag(main[5], main[5] + V2(7, -high * 0.06), 4, seed + 1, 0.14), 0.12, 0.05)
		glow(m, plane, jag(main[8], main[8] + V2(-8, -high * 0.05), 5, seed + 2, 0.12), 0.1, 0.05)
	end
	return m
end

-- ═════ A PLINTH ═════ origin: the middle of its foot. o: w, high (it fills the server's block, its corners cut)
function Stone.plinth(seed: number, o_: any?): any
	local o = o_ or {}
	local w, high = o.w or 11, o.high or 6
	local m = new()
	prism(m, rect(w, w, w * 0.14), 0, high * 0.2, { ch = 0.25, open = true })
	prism(m, rect(w * 0.9, w * 0.9, w * 0.16), high * 0.2, high * 0.8, { ch = 0.12, open = true, openTop = true, shade = SIDE * 0.9 })
	prism(m, rect(w, w, w * 0.14), high * 0.8, high, { ch = 0.28, chb = 0.3 })
	for k = 0, 3 do
		local cf = A(0, k * pi / 2, 0) * CF(0, high * 0.5, w * 0.45) * A(pi / 2, 0, 0)
		for q = if o.lean then 0 else -1, if o.lean then 0 else 1 do
			write(m, cf, seed * 7 + k * 3 + q, V2(q * w * 0.24, 0), high * 0.17, 0.16, k == seed % 4 and q == 0, 0.03)
		end
	end
	return m
end

-- ═════ STAIRS ═════ going up along -z from the origin (the middle of the first step's front edge). o: wide, n, rise, run
function Stone.stair(seed: number, o_: any?): any
	local o = o_ or {}
	local wide, n, rise, run = o.wide or 16, o.n or 12, o.rise or 2, o.run or 3
	local m = new()
	for k = 0, n - 1 do
		local gone = h(k, seed, 91) < (o.broken or 0.08)
		local w = wide * (if gone then 0.55 + 0.2 * h(k, seed, 92) else 1)
		block(m, CF(if gone then (wide - w) / 2 * (if h(k, seed, 93) < 0.5 then 1 else -1) else 0, (k + 0.5) * rise, -(k + 0.5) * run), V(w, rise, run + 0.5), 0.22)
	end
	-- the two stringers under it, and the rock they were cut from
	for s = -1, 1, 2 do
		local x = s * (wide / 2 + 0.9)
		local inside = V(x, n * rise / 2, -n * run / 2)
		local a = { V(x - 0.9, -rise, 0), V(x - 0.9, rise * 0.9, 0.6), V(x - 0.9, (n + 0.9) * rise, -n * run + 0.6), V(x - 0.9, (n - 1.2) * rise, -n * run) }
		local b = {}
		for i, p in a do
			b[i] = p + V(1.8, 0, 0)
		end
		face(m, a, SIDE, inside)
		face(m, b, SIDE, inside)
		band(m, a, b, EDGE * 0.5, inside)
	end
	face(m, { V(-wide / 2, -rise * 0.6, 0), V(wide / 2, -rise * 0.6, 0), V(wide / 2, (n - 1) * rise, -n * run), V(-wide / 2, (n - 1) * rise, -n * run) }, UNDER, nil, V(0, -1, -1))
	return m
end

-- ═════ CHAINS ═════ a link that stands along y, 44 high and 26 across, 7 thick. o: broken. origin: its middle
function Stone.link(seed: number, o_: any?): any
	local broken = o_ and o_.broken
	local m = new()
	local path = {}
	local n = if o_ and o_.lean then 6 else 9
	for s = -1, 1, 2 do
		for k = 0, n - 1 do
			local a = pi * k / (n - 1)
			table.insert(path, V(cos(a) * 9.5 * s, s * 12.5 + sin(a) * 9.5 * s, 0))
		end
	end
	local count = #path
	local from, to = 1, count
	if broken then
		from, to = 1 + n + 2, count + 2 + 3
	end
	local function at(i: number): Vector3
		return path[(i - 1) % count + 1]
	end
	local rings = {}
	for i = from, if broken then to else count + 1 do
		local d = (at(i + 1) - at(i - 1)).Unit
		local x = V(0, 0, 1)
		local y = x:Cross(d)
		local r = {}
		local big = 3.5 * (1 + 0.05 * hs(i, seed, 101))
		for k = 0, 5 do
			local a = k / 6 * 2 * pi + pi / 6
			r[k + 1] = at(i) + (x * cos(a) + y * sin(a)) * big
			if broken and (i == from or i == to) then
				r[k + 1] += d * hs(k, i, 102) * 3
			end
		end
		table.insert(rings, { r, at(i) })
	end
	if not broken then
		rings[#rings] = rings[1]
	end
	for i = 1, #rings - 1 do
		local a, b = rings[i], rings[i + 1]
		local inside = (a[2] + b[2]) / 2
		for k = 1, 6 do
			local j = k % 6 + 1
			face(m, { a[1][k], a[1][j], b[1][j], b[1][k] }, if k == 3 or k == 6 then EDGE * 0.5 else SIDE * (0.9 + 0.3 * (k % 2)), inside)
		end
	end
	if broken then
		for _, q in { { rings[1], rings[2] }, { rings[#rings], rings[#rings - 1] } } do
			face(m, q[1][1], EDGE * 0.6, q[2][2])
		end
	end
	for s = -1, 1, 2 do
		for f = -1, 1, 2 do
			if not (broken and s > 0) then
				write(m, CF(s * 9.5, 0, f * 3.06) * A(f * pi / 2, 0, 0), seed + s + f * 2, V2(0, 0), 1.6, 0.3, false, 0.06)
			end
		end
	end
	return m
end

-- ═════ RINGS ═════ a part of a great ring with writing on it, in the x-y plane round the origin. o: R (outside), wide, thick,
-- arc (radians), from, teeth (stone teeth on its outside), plain (no writing), front (writing on its +z side only), n (facets all round)
function Stone.ring(seed: number, o_: any?): any
	local o = o_ or {}
	local R, wide, thick, arc, from = o.R or 20, o.wide or 5, o.thick or 3, o.arc or 2 * pi, o.from or 0
	local whole = arc > 6.28
	local m = new()
	local n = max(3, floor(arc / (2 * pi) * (if o.n then o.n else math.clamp(9 + R * 0.75, 10, 24)) + 0.5))
	local z = thick / 2
	local ch = min(wide, thick) * 0.12
	local step = wide * 0.16
	-- its cut: a raised middle between two lower rims
	local cut = { { R - wide, z * 0.55 }, { R - wide + step, z * 0.7 }, { R - wide + step + ch, z }, { R - step - ch, z }, { R - step, z * 0.7 }, { R, z * 0.55 } }
	local shades = { EDGE * 0.6, EDGE * 0.9, FACE, EDGE * 0.9, EDGE * 0.6 }
	local function p(r: number, a: number, zz: number): Vector3
		return V(cos(a) * r, sin(a) * r, zz)
	end
	for i = 0, n - 1 do
		local a0, a1 = from + arc * i / n, from + arc * (i + 1) / n
		local mid = (a0 + a1) / 2
		local inside = p(R - wide / 2, mid, 0)
		for s = -1, 1, 2 do
			for k = 1, 5 do
				local a, b = cut[k], cut[k + 1]
				face(m, { p(a[1], a0, a[2] * s), p(b[1], a0, b[2] * s), p(b[1], a1, b[2] * s), p(a[1], a1, a[2] * s) }, shades[k], inside)
			end
		end
		face(m, { p(R, a0, cut[6][2]), p(R, a1, cut[6][2]), p(R, a1, -cut[6][2]), p(R, a0, -cut[6][2]) }, SIDE, inside)
		face(m, { p(R - wide, a0, cut[1][2]), p(R - wide, a1, cut[1][2]), p(R - wide, a1, -cut[1][2]), p(R - wide, a0, -cut[1][2]) }, SIDE * 0.8, inside)
		if not o.plain then
			for s = if o.front then 1 else -1, 1, 2 do
				local q = p(R - wide / 2, mid, z * s)
				local yy = V(0, 0, s)
				local xx = V(-sin(mid), cos(mid), 0)
				write(m, CFrame.fromMatrix(q, xx, yy, xx:Cross(yy)), i * 5 + seed, V2(0, 0), min(wide * 0.26, R * arc / n * 0.36), max(0.12, wide * 0.045), s > 0 and i % 7 == seed % 7, wide * 0.012)
			end
		end
		if o.teeth and i % 2 == 0 then
			local b = new()
			local t = wide * 0.5
			prism(b, { V2(-t * 0.62, 0), V2(t * 0.62, 0), V2(t * 0.44, t), V2(-t * 0.44, t) }, -z * 0.5, z * 0.5, { ch = ch, chb = ch })
			join(m, b, A(0, 0, mid - pi / 2) * CF(0, R - 0.1, 0) * CFrame.fromMatrix(V(0, 0, 0), V(1, 0, 0), V(0, 0, -1), V(0, 1, 0)))
		end
	end
	if not whole then
		for e = 0, 1 do
			local a = from + arc * e
			local pts = {}
			for k = 1, 6 do
				table.insert(pts, p(cut[k][1], a + hs(k, seed, e) * 0.02, cut[k][2]))
			end
			for k = 6, 1, -1 do
				table.insert(pts, p(cut[k][1], a + hs(k, seed, e + 4) * 0.02, -cut[k][2]))
			end
			face(m, pts, EDGE * 0.5, p(R - wide / 2, from + arc / 2, 0))
		end
	end
	return m
end

-- ═════ WHAT HAS BROKEN OFF ═════ a body cut out of planes { n = Vector3, d = how far from the middle }
local function cutBody(m: any, planes: { any }, shade: number, edge: number, seed: number)
	for i, q in planes do
		local n: Vector3 = q.n
		local x = (if abs(n.Y) < 0.9 then n:Cross(V(0, 1, 0)) else n:Cross(V(1, 0, 0))).Unit
		local y = n:Cross(x)
		local c = n * q.d
		local poly = { c + (x + y) * 90, c + (y - x) * 90, c - (x + y) * 90, c + (x - y) * 90 }
		for j, r in planes do
			if i ~= j then
				local out = {}
				for k = 1, #poly do
					local a, b = poly[k], poly[k % #poly + 1]
					local da, db = a:Dot(r.n) - r.d, b:Dot(r.n) - r.d
					if da <= 0 then
						table.insert(out, a)
					end
					if (da < 0 and db > 0) or (da > 0 and db < 0) then
						table.insert(out, a + (b - a) * (da / (da - db)))
					end
				end
				poly = out
				if #poly < 3 then
					break
				end
			end
		end
		if #poly >= 3 then
			face(m, poly, if h(i, seed, 111) < 0.22 then edge else shade * (0.7 + 0.7 * h(i, seed, 112)), V(0, 0, 0))
		end
	end
end
-- a stone, about 2 across. origin: its middle
function Stone.rubble(seed: number, o_: any?): any
	local o = o_ or {}
	local m = new()
	local planes = {}
	for k = 1, 12 do
		local u = hs(k, seed, 113)
		local a = k * 2.399 + seed
		local r = sqrt(1 - u * u)
		table.insert(planes, { n = V(cos(a) * r, u, sin(a) * r), d = 0.74 + 0.3 * h(k, seed, 114) })
	end
	-- (and one face that was once cut by somebody)
	table.insert(planes, { n = V(0.1, 1, 0.05).Unit, d = 0.55 })
	table.insert(planes, { n = V(-0.97, 0.1, 0.2).Unit, d = 0.66 })
	-- (and never more than that, whatever the others leave open)
	for _, n in { V(1, 0, 0), V(-1, 0, 0), V(0, 1, 0), V(0, -1, 0), V(0, 0, 1), V(0, 0, -1) } do
		table.insert(planes, { n = (n + V(0.06, 0.05, 0.04)).Unit, d = 1.05 })
	end
	cutBody(m, planes, o.shade or FACE, EDGE * 0.7, seed)
	return m
end
-- a long splinter, about 2 across and 7 long, along y. origin: its middle
function Stone.shard(seed: number): any
	local m = new()
	local planes = {}
	local n = 5 + seed % 2
	for k = 1, n do
		local a = (k + hs(k, seed, 115) * 0.2) / n * 2 * pi
		local up = 0.2 + 0.08 * h(k, seed, 116)
		table.insert(planes, { n = V(cos(a), up, sin(a)).Unit, d = 0.86 })
		table.insert(planes, { n = V(cos(a + 0.5), -up * 1.2, sin(a + 0.5)).Unit, d = 0.94 })
	end
	table.insert(planes, { n = V(0.3, 1, 0.2).Unit, d = 3.2 })
	table.insert(planes, { n = V(-0.3, -1, 0.1).Unit, d = 3.4 })
	cutBody(m, planes, FACE, EDGE * 0.7, seed)
	return m
end

-- ═════ A STATUE ═════ a robed watcher with no face, for what stands far off or where no body can be made. o: high. origin:
-- its foot, it looks along -z
function Stone.statue(seed: number, o_: any?): any
	local high = o_ and o_.high or 7.5
	local m = new()
	local function tier(y0: number, y1: number, r0: number, r1: number, flat: number, turn: number, shade: number?)
		local b = new()
		local poly = gon(6, r0, pi / 6 + turn)
		for i, p in poly do
			poly[i] = V2(p.X, p.Y * flat)
		end
		prism(b, poly, y0, y1, { ch = 0.018, top = r1 / r0, shade = shade })
		join(m, b)
	end
	-- the robe in heavy folds, a breast, shoulders like a lintel, a head that is a cut stone with a ring behind it
	for k = 0, 8 do
		local a = k / 9 * 2 * pi
		local b = new()
		prism(b, rect(0.085, 0.07), 0, 0.5, { ch = 0.01, top = 0.62, shade = SIDE * (0.8 + 0.5 * (k % 2)) })
		join(m, b, CF(cos(a) * 0.15, 0, sin(a) * 0.11) * A(0, -a, 0) * A(0, 0, 0.13))
	end
	tier(0, 0.5, 0.17, 0.095, 0.75, 0)
	tier(0.5, 0.74, 0.1, 0.15, 0.62, 0.05)
	tier(0.74, 0.79, 0.2, 0.17, 0.5, 0)
	tier(0.79, 0.83, 0.05, 0.045, 1, 0.3)
	local headTurn = hs(seed, 121) * 0.3
	tier(0.83, 0.96, 0.05, 0.068, 1.1, headTurn)
	tier(0.96, 1, 0.07, 0.03, 1.1, headTurn + 0.5)
	local halo = Stone.ring(seed, { R = 0.17, wide = 0.035, thick = 0.02, arc = 3.6 + h(seed, 122) * 2, from = -0.4 + seed, plain = true })
	join(m, halo, CF(0, 0.9, 0.075))
	-- what it holds: a blade before it, a staff, a bowl; or its arms crossed
	local hold = seed % 4
	local function arm(s: number, to: Vector3)
		local from = V(s * 0.155, 0.74, 0)
		local elbow = (from + to) / 2 + V(s * 0.05, -0.05, 0.02)
		for _, q in { { from, elbow, 0.042 }, { elbow, to, 0.036 } } do
			local d = q[2] - q[1]
			block(m, CFrame.lookAt((q[1] + q[2]) / 2, q[2]), V(q[3] * 1.5, q[3] * 1.5, d.Magnitude + 0.03), 0.008)
		end
	end
	if hold == 0 then
		arm(-1, V(-0.02, 0.56, -0.13))
		arm(1, V(0.02, 0.6, -0.13))
		block(m, CF(0, 0.3, -0.14), V(0.045, 0.58, 0.016), 0.006, FACE)
		block(m, CF(0, 0.6, -0.14), V(0.16, 0.025, 0.03), 0.006, FACE)
	elseif hold == 1 then
		arm(-1, V(-0.17, 0.52, -0.12))
		arm(1, V(0.07, 0.62, -0.12))
		block(m, CF(-0.17, 0.5, -0.125), V(0.022, 1, 0.022), 0.005, FACE)
		join(m, Stone.ring(seed + 2, { R = 0.075, wide = 0.024, thick = 0.018, arc = 4.6, from = 2, plain = true }), CF(-0.17, 1.04, -0.125))
	elseif hold == 2 then
		arm(-1, V(-0.05, 0.58, -0.14))
		arm(1, V(0.05, 0.58, -0.14))
		local b = new()
		prism(b, gon(6, 0.05), 0, 0.055, { ch = 0.008, top = 1.5 })
		join(m, b, CF(0, 0.57, -0.15))
	else
		arm(-1, V(0.08, 0.66, -0.1))
		arm(1, V(-0.08, 0.63, -0.11))
	end
	for i, p in m.v do
		m.v[i] = p * high
	end
	return m
end

-- ═════ RUINS ═════ a broken part of some hall, on the ground it stood on, for far off. o: big (about how wide). origin: the
-- middle of its floor
function Stone.ruin(seed: number, o_: any?): any
	local big = o_ and o_.big or 200
	local m = new()
	local s = big / 100
	local b = new()
	join(b, Stone.land(seed, { w = 62 + 24 * h(seed, 131), l = 44 + 22 * h(seed, 132), each = 21, deep = 44, thick = 8 }))
	local kind = seed % 4
	if kind == 0 then
		for k = 0, 3 do
			for q = -1, 1, 2 do
				if h(k, q, seed) < 0.8 then
					join(b, Stone.pillar(seed + k * 2 + q, { high = 46, r = 2.6, bare = true, broken = h(k, q, seed + 1) < 0.45 }), CF(-24 + k * 16, 0, q * 13))
				end
			end
		end
		join(b, Stone.arch(seed, { span = 20.6, thick = 3.4, deep = 4, n = 9 }), CF(-8, 46, 0) * A(0, pi / 2, 0))
	elseif kind == 1 then
		join(b, Stone.arch(seed, { span = 38, thick = 7, deep = 9, n = 11, broken = 0.22 }), CF(0, 22, 0))
		for q = -1, 1, 2 do
			for k = 0, 2 do
				block(b, CF(q * 22.5, 3.7 + k * 7.4, 0) * A(0, hs(k, q, seed) * 0.06, 0), V(8.4, 7.2, 10), 0.5)
			end
		end
	elseif kind == 2 then
		for k = 0, 4 do
			local r = 15 - k * 2.3
			local b2 = new()
			prism(b2, gon(6, r, k * 0.3), 0, 14 - k, { ch = 0.7, chb = 0.5 })
			write(b2, CF(0, 6, r * 0.87) * A(pi / 2, 0, 0), k + seed, V2(0, 0), 3, 0.5, k == 2, 0.1)
			join(b, b2, CF(hs(k, seed, 134) * 1.5, k * 14, 0) * A(0, 0, k * 0.035))
		end
		join(b, Stone.ring(seed, { R = 24, wide = 4, thick = 3, arc = 4.4, from = seed }), CF(0, 44, 0) * A(1.1, 0, 0.3))
	else
		join(b, Stone.stair(seed, { wide = 15, n = 15, rise = 3, run = 3, broken = 0.25 }), CF(0, 0, 20))
		for q = -1, 1, 2 do
			join(b, Stone.pillar(seed + q, { high = 60, r = 3, bare = true, broken = q > 0 }), CF(q * 14, 0, -16))
		end
	end
	join(m, b, nil, s)
	return m
end

-- ═════ SYMBOLS, LIGHT AND TEARS ═════
-- a symbol that stands by itself, as solid bars, about 2 * big across, in the x-y plane. origin: its middle
function Stone.sign(i: number, o_: any?): any
	local big, w = o_ and o_.big or 10, o_ and o_.w or 0.14
	local m = new()
	for _, s in Stone.strokes(i) do
		for k = 1, #s - 1 do
			local a, b = s[k] * big, s[k + 1] * big
			local d = b - a
			if d.Magnitude > 0.05 then
				local mid = (a + b) / 2
				block(m, CF(mid.X, mid.Y, 0) * A(0, 0, math.atan2(d.Y, d.X)), V(d.Magnitude + w * big * 0.5, w * big, w * big * 0.8), w * big * 0.16)
			end
		end
	end
	return m
end
-- lines of light on a floor: a broken six-sided ring and a point that looks along -z (the way on). Only `light`. o: r
function Stone.mark(seed: number, o_: any?): any
	local r = o_ and o_.r or 4
	local m = new()
	for k = 0, 5 do
		if k ~= 4 then
			local a0, a1 = k * pi / 3 + 0.1, (k + 1) * pi / 3 - 0.1
			glow(m, CF(), { V2(cos(a0), sin(a0)) * r, V2(cos(a1), sin(a1)) * r }, r * 0.045, 0.08)
		end
	end
	glow(m, CF(), { V2(-r * 0.34, -r * 0.5), V2(0, -r * 1.12), V2(r * 0.34, -r * 0.5) }, r * 0.06, 0.09)
	glow(m, CF(), jag(V2(0, r * 0.4), V2(0, -r * 0.7), 4, seed, 0.06), r * 0.035, 0.08)
	return m
end
-- a tear in the air, about 1 wide and 10 high, in the x-y plane: black, and a thin rim (light). origin: its middle
function Stone.rift(seed: number): any
	local m = new()
	local n = 9
	local left, right, outL, outR = {}, {}, {}, {}
	local lean = hs(seed, 141)
	for k = 0, n do
		local y = (k / n - 0.5) * 10
		local w = sin(pi * k / n) ^ 0.8 * (0.34 + 0.3 * h(k, seed, 142))
		local x = lean * sin(k / n * 5 + seed) * 0.5 + hs(k, seed, 143) * 0.22
		left[k + 1], right[k + 1] = V2(x - w, y), V2(x + w, y)
		outL[k + 1], outR[k + 1] = V2(x - w * 1.18 - 0.03, y), V2(x + w * 1.18 + 0.03, y)
	end
	for s = -1, 1, 2 do
		for k = 1, n do
			face(m, { V(left[k].X, left[k].Y, s * 0.03), V(right[k].X, right[k].Y, s * 0.03), V(right[k + 1].X, right[k + 1].Y, s * 0.03), V(left[k + 1].X, left[k + 1].Y, s * 0.03) }, 0.05, nil, V(0, 0, s))
		end
		local cf = A(s * pi / 2, 0, 0)
		for _, l in { outL, outR } do
			local pts = {}
			for k, p in l do
				pts[k] = V2(p.X, -s * p.Y)
			end
			glow(m, cf, pts, 0.07, 0.04)
		end
	end
	return unlit(m)
end

-- the dark round everything: a shell of nothing at all, seen from within, with a breath of violet low over the far edge.
-- about 950 to it. origin: its middle
function Stone.void(seed: number, o_: any?): any
	local R = o_ and o_.R or 950
	local m = new()
	local rows, n = 12, 20
	local id: { { number } } = {}
	for i = 0, rows do
		local a = pi * i / rows
		id[i] = {}
		for k = 0, n - 1 do
			local b = k / n * 2 * pi
			table.insert(m.v, V(sin(a) * cos(b), cos(a), sin(a) * sin(b)) * R)
			-- (the cloud of it: broad, soft, and never the same twice round)
			local low = max(0, 1 - abs(i / rows - 0.54) * 4)
			local q = 0.5 + 0.5 * sin(b * 2 + seed + 1.3 * sin(b * 3 + i * 0.7))
			local r = low * (0.25 + 0.75 * q * q)
			table.insert(m.c, C3(0.26 + 0.6 * r, 0.22 + 0.24 * r, 0.3 + 0.62 * r))
			id[i][k] = #m.v
		end
	end
	for i = 0, rows - 1 do
		for k = 0, n - 1 do
			local j = (k + 1) % n
			for _, x in { id[i][k], id[i + 1][j], id[i][j], id[i][k], id[i + 1][k], id[i + 1][j] } do
				table.insert(m.t, x)
			end
		end
	end
	return unlit(m)
end
-- what stands so far off that it is only a shape: broken towers, gates, a bridge that ends, stairs, figures nobody built,
-- all round, out of the dark below and pale along their tops. One piece. About 560 to 730. origin: the middle of the ring
function Stone.far(seed: number): any
	local m = new()
	-- (from: how high the dark reaches up it)
	local function box(cf: CFrame, size: Vector3, k: number)
		local x, y, z = size.X / 2, size.Y / 2, size.Z / 2
		local P = {}
		for i, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			P[i], P[i + 4] = cf * V(q[1] * x, -y, q[2] * z), cf * V(q[1] * x, y, q[2] * z)
		end
		local c = cf.Position
		local function lit(p: Vector3, s: number): Color3
			local u = math.clamp((p.Y + 190) / 330, 0, 1)
			local g = s * (0.1 + 0.9 * u * u)
			return C3(min(1, g * 0.9), min(1, g * 0.84), min(1, g * 1.14))
		end
		for i, q in { { 1, 2, 6, 5 }, { 2, 3, 7, 6 }, { 3, 4, 8, 7 }, { 4, 1, 5, 8 }, { 5, 6, 7, 8 }, { 4, 3, 2, 1 } } do
			local pts = { P[q[1]], P[q[2]], P[q[3]], P[q[4]] }
			local mid = (pts[1] + pts[2] + pts[3] + pts[4]) / 4
			-- (only the sides that look in at you)
			local out = mid - c
			if out:Dot(-mid) > 0 then
				local cols = {}
				local s = k * (if i == 5 then 1.5 elseif i % 2 == 0 then 1 else 0.72)
				for j, p in pts do
					cols[j] = lit(p, s)
				end
				face(m, pts, cols, c)
			end
		end
	end
	for k = 0, 13 do
		local a = (k + 0.35 * hs(k, seed, 171)) / 14 * 2 * pi
		local r = 560 + 170 * h(k, seed, 172)
		local s = 0.34 - 0.16 * (r - 560) / 170
		local at = CFrame.lookAt(V(cos(a) * r, hs(k, seed, 173) * 90 - 30, sin(a) * r), V(0, -30, 0)) * A(0, hs(k, seed, 174) * 0.5, hs(k, seed, 175) * 0.16)
		local kind = k % 7
		if kind == 0 or kind == 4 then
			-- a tower of turned tiers, its head broken off
			local y = -170
			for i = 0, 5 do
				local w, t = 62 - i * 8, 74 - i * 7
				box(at * CF(hs(i, k, 176) * 5, y + t / 2, 0) * A(0, i * 0.42 + k, if i == 5 then 0.3 else 0), V(w, t - 3, w), s)
				y += t
			end
		elseif kind == 1 then
			-- a gate with nothing behind it
			for q = -1, 1, 2 do
				box(at * CF(q * 62, -20, 0), V(30, if q > 0 then 300 else 230, 30), s)
			end
			box(at * CF(0, 142, 0) * A(0, 0, 0.05), V(190, 26, 34), s)
			box(at * CF(0, 172, 0) * A(0, 0, -0.03), V(120, 18, 26), s)
		elseif kind == 2 or kind == 6 then
			-- a bridge on high feet, that ends in the air
			for q = 0, 5 do
				if q ~= 3 then
					box(at * CF(-150 + q * 56, 32 - q * q * 1.4, 0) * A(0, 0, -0.05 * q), V(53, 12, 26), s)
				end
				if q % 2 == 0 then
					box(at * CF(-150 + q * 56, -90 - q * 6, 0), V(15, 232, 15), s * 0.8)
				end
			end
		elseif kind == 3 then
			-- stairs to nowhere
			for q = 0, 11 do
				box(at * CF(-90 + q * 15, -100 + q * 19, 0), V(18, 19, 64), s)
			end
			box(at * CF(104, 26, 0), V(44, 262, 70), s * 0.8)
		else
			-- a figure: squares one in the other, each turned
			for i = 1, 3 do
				local w = 60 + i * 52
				local cf = at * CF(0, 40, 0) * A(0, i * 0.35, i * 0.3)
				for q = 0, 3 do
					if not (i == 3 and q == 1) then
						box(cf * A(0, 0, q * pi / 2) * CF(0, w / 2, 0), V(w + 9, 9, 12), s * 1.15)
					end
				end
			end
		end
	end
	return unlit(m)
end
-- a broken shell of panes, far round everything, seen from within: what is left of a white sky. About 720 to its panes.
-- origin: its middle. `light`: the edges of some of them
function Stone.shell(seed: number, o_: any?): any
	local R = o_ and o_.R or 720
	local m = new()
	m.light = new()
	local g = (1 + sqrt(5)) / 2
	local P = {}
	for _, p in { { -1, g, 0 }, { 1, g, 0 }, { -1, -g, 0 }, { 1, -g, 0 }, { 0, -1, g }, { 0, 1, g }, { 0, -1, -g }, { 0, 1, -g }, { g, 0, -1 }, { g, 0, 1 }, { -g, 0, -1 }, { -g, 0, 1 } } do
		table.insert(P, V(p[1], p[2], p[3]).Unit)
	end
	local t = { 1, 12, 6, 1, 6, 2, 1, 2, 8, 1, 8, 11, 1, 11, 12, 2, 6, 10, 6, 12, 5, 12, 11, 3, 11, 8, 7, 8, 2, 9, 4, 10, 5, 4, 5, 3, 4, 3, 7, 4, 7, 9, 4, 9, 10, 5, 10, 6, 3, 5, 12, 7, 3, 11, 9, 7, 8, 10, 9, 2 }
	local n = 0
	local function pane(a: Vector3, b: Vector3, c: Vector3, deep: number)
		n += 1
		-- (broken unevenly: some stay big, some split again)
		if deep > 0 and (deep > 1 or h(n, seed, 151) < 0.62) then
			local function mid(p: Vector3, q: Vector3): Vector3
				return p:Lerp(q, 0.5 + 0.13 * hs(floor((p.X + q.X) * 997), floor((p.Y + q.Y) * 991), floor((p.Z + q.Z) * 983))).Unit
			end
			local x, y, z = mid(a, b), mid(b, c), mid(c, a)
			pane(a, x, z, deep - 1)
			pane(b, y, x, deep - 1)
			pane(c, z, y, deep - 1)
			pane(x, y, z, deep - 1)
			return
		end
		if h(n, seed, 152) < 0.06 then
			return -- (this one is gone)
		end
		local r = R * (0.97 + 0.09 * h(n, seed, 153))
		local c0 = (a + b + c) / 3
		local axis = V(hs(n, seed, 154), hs(n, seed, 155), hs(n, seed, 156))
		local turn = CFrame.fromAxisAngle(if axis.Magnitude > 0.1 then axis.Unit else V(0, 1, 0), 0.05 * hs(n, seed, 157))
		local pts = {}
		for i, p in { a, b, c } do
			pts[i] = (c0 * r) + turn * ((p - c0) * r * (0.962 + 0.03 * h(n, i, seed)))
		end
		local s = 0.88 + 0.12 * h(n, seed, 158)
		face(m, pts, { s, s * 0.96, s }, nil, -c0)
		-- (a break that runs in from its edge and forks: dark, thin)
		if h(n, seed, 160) < 0.6 then
			local y = -c0.Unit
			local from, to = pts[1]:Lerp(pts[2], 0.3 + 0.4 * h(n, seed, 161)), pts[3]:Lerp(c0 * r, 0.3 + 0.9 * h(n, seed, 162))
			local x = (to - from).Unit
			local z = x:Cross(y).Unit
			local cf = CFrame.fromMatrix(from, x, z:Cross(x), z)
			local long = (to - from).Magnitude
			local line = jag(V2(0, 0), V2(long, 0), 7, n + seed, 0.07)
			stroke(m, cf, line, 2.3, 0.05, 0.1, 2)
			stroke(m, cf, jag(line[4], line[4] + V2(long * 0.3, long * 0.24 * (if n % 2 == 0 then 1 else -1)), 4, n, 0.09), 1.5, 0.08, 0.14, 2.2)
		end
		if h(n, seed, 159) < 0.24 then
			local p, q = pts[1], pts[2]
			local y = -c0.Unit
			local x = (q - p).Unit
			local z = x:Cross(y).Unit
			stroke(m.light, CFrame.fromMatrix(p, x, z:Cross(x), z), jag(V2(0, 0), V2((q - p).Magnitude, 0), 5, n, 0.02), 3, 1, 0.8, 1.5)
		end
	end
	for i = 1, #t, 3 do
		pane(P[t[i]], P[t[i + 1]], P[t[i + 2]], 2)
	end
	return unlit(m)
end

-- ═════ THE DOORS ═════ 60 wide, 90 high, seen from +z. leaf: origin = the foot of the crack between the two, side -1 or 1
Stone.DOOR = { wide = 60, high = 90, thick = 5 }
function Stone.leaf(side: number): any
	local D = Stone.DOOR
	local W, H = D.wide / 2, D.high
	local m = new()
	local function slab(x0: number, x1: number, y0: number, y1: number, z: number, shade: number?, ch: number?)
		local a, b = min(x0 * side, x1 * side), max(x0 * side, x1 * side)
		block(m, CF((a + b) / 2, (y0 + y1) / 2, z / 2 - 1.4), V(b - a, y1 - y0, D.thick + z), ch or 0.45, shade)
	end
	slab(0.12, W, 0, H, -1.2, SIDE * 0.7, 0.3)
	-- its frame, and the layers inside it, each deeper
	slab(W - 3.4, W, 0, H, 1.6)
	slab(0.12, 2.6, 0, H, 1.2)
	slab(2.8, W - 3.6, 0, 4.6, 1.2)
	slab(2.8, W - 3.6, H - 5, H, 1.2)
	for k, q in { { 5, 17 }, { 18, 27 }, { 63, 72 }, { 73, 84.6 } } do
		slab(4, W - 4.8, q[1], q[2], 0.1 + (k % 2) * 0.5, FACE * 0.86)
		-- lines of writing over it
		for c = 0, 6 do
			local cf = CF(side * (6.6 + c * 2.75), (q[1] + q[2]) / 2, (0.1 + (k % 2) * 0.5) + 1.1) * A(pi / 2, 0, 0)
			write(m, cf, c * 3 + k * 7 + side, V2(0, (q[2] - q[1]) * 0.18), 1.15, 0.2, false, 0.05)
			write(m, cf, c * 5 + k * 3 - side, V2(0, -(q[2] - q[1]) * 0.18), 1.15, 0.2, c == 3 and k % 2 == 0, 0.05)
		end
	end
	-- round the great ring: three steps down into the leaf
	for k, r in { 24, 22, 20.4 } do
		local b = Stone.ring(k, { R = r, wide = 1.5, thick = 5.4 - k * 0.9, arc = pi, from = if side > 0 then -pi / 2 else pi / 2, plain = true })
		join(m, b, CF(side * 0.12, H / 2, 0))
	end
	-- cracks from there to its edge
	for k = 0, 2 do
		local a = (k - 1) * 0.7
		glow(m, CF(side * 15, H / 2, 1.25) * A(pi / 2, 0, 0), jag(V2(side * 9.4, sin(a) * 14), V2(side * (12.5 + k), sin(a) * (26 + k * 3)), 6, k + side, 0.12), 0.2, 0.05)
	end
	return m
end
-- a wheel of the workings, in the x-y plane round its own middle. o: R, wide, thick, teeth, core (a six-sided heart)
function Stone.gear(seed: number, o: any): any
	local m = Stone.ring(seed, { R = o.R, wide = o.wide, thick = o.thick, teeth = o.teeth, front = true })
	if o.core then
		local b = new()
		prism(b, gon(6, o.R - o.wide - 0.3), -o.thick * 0.42, o.thick * 0.42, { ch = 0.35, chb = 0.35 })
		write(b, CF(0, o.thick * 0.42, 0), seed * 3 + 1, V2(0, 0), (o.R - o.wide) * 0.55, o.R * 0.03, true, 0.06)
		join(m, b, A(pi / 2, 0, 0))
	end
	return m
end
-- a bar of stone that holds the leaves together, along x. o: long, r. origin: its middle
function Stone.bolt(seed: number, o_: any?): any
	local long, r = o_ and o_.long or 24, o_ and o_.r or 1.5
	local m = new()
	local b = new()
	prism(b, gon(6, r), -long / 2, long / 2, { ch = 0.3, chb = 0.3 })
	for _, y in { -long * 0.36, 0, long * 0.36 } do
		prism(b, gon(6, r * 1.34), y - r * 0.55, y + r * 0.55, { ch = 0.2, chb = 0.2, shade = SIDE * 1.2 })
	end
	join(m, b, A(0, 0, pi / 2))
	write(m, CF(long * 0.18, 0, r * 0.866) * A(pi / 2, 0, 0), seed, V2(0, 0), r * 0.5, 0.12, false, 0.04)
	return m
end
-- where the workings sit on the doors (from the foot between the leaves), and how they move when they open:
-- { shape, seed, o, at = CFrame, spin? (turns, round their own z), slide? (studs along x), leaf? = -1 or 1 (goes with it) }
function Stone.doorWorks(): { any }
	local H = Stone.DOOR.high
	local out = {
		{ shape = "gear", seed = 1, o = { R = 19, wide = 5, thick = 4.4, teeth = true }, at = CF(0, H / 2, 1.6), spin = 0.5 },
		{ shape = "gear", seed = 2, o = { R = 13.6, wide = 4.2, thick = 5 }, at = CF(0, H / 2, 1.9), spin = -0.75 },
		{ shape = "gear", seed = 3, o = { R = 9, wide = 3.2, thick = 5.8, core = true }, at = CF(0, H / 2, 2.2), spin = 1 },
	}
	for s = -1, 1, 2 do
		for k, y in { 11, 22.5, 67.5, 79 } do
			table.insert(out, { shape = "bolt", seed = k + s, o = { long = 15, r = 1.35 }, at = CF(s * 7.2, y, 2.5), slide = s * 13, leaf = s })
		end
		for k, y in { 31, 59 } do
			table.insert(out, { shape = "gear", seed = 5 + k, o = { R = 4.6, wide = 1.7, thick = 3, teeth = true, core = true }, at = CF(s * 24, y, 1.8), spin = s * (if k == 1 then 2 else -2), leaf = s })
		end
	end
	return out
end

return Stone
