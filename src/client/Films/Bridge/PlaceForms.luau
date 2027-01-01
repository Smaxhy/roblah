--!native
--!optimize 2
--[[
	THE BRIDGE'S SHAPES (client/Films/Bridge/Place): a suspension bridge of rust-red steel, what was left standing on it,
	the river under it and a city round it. Worked out here on the player's own device; no ids, nothing uploaded. All own
	designs.
		Forms.shapes(Shapes)        adds them to the films' common ones (once)
		Forms.PLATES[name]          the piece of road that will break: the plates of that shape, { mid, first, last, size }
		Forms.road(x, z)            is that place of the road one of the plates'?
	Everything stands in the bridge's own studs: the road is y = 0, it runs along Z. A vehicle's nose is at -Z, its wheels
	stand on y = 0. Every color is baked in, made for a piece of the color Forms.BASE[name] (white if there is none): a
	device that can't make meshes shows that color alone. Most are made twice: whole, and with an "S" after the name for a
	weak phone, with fewer corners (Forms.LESS; Forms.pick(name, low) is the name to ask for).
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local V, CF, V2, C3, rgb = Vector3.new, CFrame.new, Vector2.new, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, abs, sqrt, floor, clamp, rad = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp, math.rad
local h, hs, mix = F.h, F.hs, F.mix
local ROAD, TOWER = Plan.ROAD, Plan.TOWER

local Forms: any = { BASE = {}, PLATES = {}, LESS = {} }
function Forms.pick(name: string, low: boolean?): string
	return if low and Forms.LESS[name] then name .. "S" else name
end
local done: any = setmetatable({}, { __mode = "k" })

-- where the bays of the bridge begin and end: twenty between the towers, each with its hanger
Forms.BAY = (TOWER.z[2] - TOWER.z[1]) / 20
local BAY = Forms.BAY
Forms.LOW = 21 -- (how far over the road the great cables hang in the middle)
Forms.TOP = TOWER.high - 3
-- the great cable's height over the road, anywhere along the bridge: a parabola between the towers, as it hangs when it
-- carries a road; outside them it runs down to its anchor
function Forms.cable(z: number): number
	local a, b = TOWER.z[1], TOWER.z[2]
	local top = Forms.TOP
	if z >= a and z <= b then
		local k = (z - (a + b) / 2) / ((b - a) / 2)
		return Forms.LOW + (top - Forms.LOW) * k * k
	end
	local k = if z < a then (a - z) / (a - ROAD.far) else (z - b) / (a - ROAD.far)
	return top + (2 - top) * k - 26 * k * (1 - k)
end
-- the piece of the road that will break: from, to
Forms.BREAK = { x0 = -16, x1 = 30, z0 = -62, z1 = 1 }
Forms.CENTRES = { { 8, -12, 13 }, { 4, -46, 7 } } -- (where it breaks small: x, z, how far round: under the claws, under the cut)
Forms.TORN = TOWER.z[1] + BAY * 13 -- (the railing is torn off for a bay each way from here, and the hanger that stood here)
function Forms.road(x: number, z: number): boolean
	local b = Forms.BREAK
	return x > b.x0 and x < b.x1 and z > b.z0 and z < b.z1
end

local function dim(c: Color3, k: number): Color3
	return C3(clamp(c.R * k, 0, 1), clamp(c.G * k, 0, 1), clamp(c.B * k, 0, 1))
end
-- (lighter than they are in the sun: most of what the lens sees of them lies in the shade)
local STEEL, ROADC, LINE = dim(Plan.C.steel, 1.42), dim(Plan.C.road, 1.5), dim(Plan.C.line, 1.1)

function Forms.shapes(Shapes: any)
	if done[Shapes] then
		return
	end
	done[Shapes] = true
	local T = Shapes.tools
	local new, vert, tri = T.new, T.vert, T.tri
	local function add(name: string, base: Color3?, fn: (boolean?) -> any, twice: boolean?)
		Forms.LESS[name] = twice
		for _, less in if twice then { false, true } else { false } do
			local own = if less then name .. "S" else name
			Forms.BASE[own] = base
			Shapes.add(own, function()
				local m = fn(less)
				if base then
					for i, c in m.c do
						m.c[i] = C3(min(1, c.R / base.R), min(1, c.G / base.G), min(1, c.B / base.B))
					end
				end
				return m
			end)
		end
	end

	-- ══ TOOLS ══════════════════════════════════════════════════════════
	-- a flat face of its own corners, turned to look along `out`
	local function face(m: any, p: { Vector3 }, c: any, out: Vector3)
		local n = (p[2] - p[1]):Cross(p[3] - p[1])
		local ids, k = {}, #p
		local turn = n:Dot(out) < 0
		for i = 1, k do
			local j = if turn then k + 1 - i else i
			ids[i] = vert(m, p[j], if type(c) == "table" then c[j] else c)
		end
		for i = 2, k - 1 do
			tri(m, ids[1], ids[i], ids[i + 1])
		end
	end
	local X, Y, Z = V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
	-- a box; `skip`: which of its sides nobody sees ("x-", "y+" ..)
	local function box(m: any, cf: CFrame, s: Vector3, c: Color3, skip: { [string]: boolean }?)
		local a = s / 2
		local r, u, b = cf.RightVector, cf.UpVector, -cf.LookVector
		local o = cf.Position
		local function side(key: string, n: Vector3, d: number, e: Vector3, el: number, f: Vector3, fl: number, k: number)
			if skip and skip[key] then
				return
			end
			local q = o + n * d
			face(m, { q - e * el - f * fl, q + e * el - f * fl, q + e * el + f * fl, q - e * el + f * fl }, dim(c, k), n)
		end
		side("y+", u, a.Y, r, a.X, b, a.Z, 1.08)
		side("y-", -u, a.Y, r, a.X, b, a.Z, 0.6)
		side("x+", r, a.X, u, a.Y, b, a.Z, 0.94)
		side("x-", -r, a.X, u, a.Y, b, a.Z, 0.98)
		side("z+", b, a.Z, r, a.X, u, a.Y, 0.9)
		side("z-", -b, a.Z, r, a.X, u, a.Y, 0.9)
	end
	-- a bar of a square section from a to b
	local function bar(m: any, a: Vector3, b: Vector3, w: number, t: number, c: Color3, ends: boolean?)
		local d = b - a
		local L = d.Magnitude
		local up = if abs(d.Unit.Y) > 0.97 then Z else Y
		local cf = CFrame.lookAt((a + b) / 2, b, up)
		box(m, cf, V(w, t, L), c, if ends then nil else { ["z+"] = true, ["z-"] = true })
	end
	-- a round rod from a to b (no ends)
	local function rod(m: any, a: Vector3, b: Vector3, ra: number, rb: number, n: number, c: Color3, c2: Color3?)
		local d = (b - a).Unit
		local x = d:Cross(if abs(d.Y) > 0.9 then X else Y).Unit
		local y = x:Cross(d)
		local p, q = {}, {}
		for i = 0, n - 1 do
			local w = i / n * 2 * pi
			local e = x * cos(w) + y * sin(w)
			local s = 0.86 + 0.14 * e.Y
			p[i + 1] = vert(m, a + e * ra, dim(c, s))
			q[i + 1] = vert(m, b + e * rb, dim(c2 or c, s))
		end
		for i = 1, n do
			local j = i % n + 1
			tri(m, p[i], p[j], q[j])
			tri(m, p[i], q[j], q[i])
		end
	end
	-- an outline of (z, y) points across from x0 to x1; the points run any way round and it may not bend inwards
	local function plank(m: any, pts: { Vector2 }, x0: number, x1: number, c: Color3)
		local mid = V2(0, 0)
		for _, p in pts do
			mid += p / #pts
		end
		local a, b = {}, {}
		for i, p in pts do
			a[i], b[i] = V(x0, p.Y, p.X), V(x1, p.Y, p.X)
		end
		face(m, a, dim(c, 0.95), V(x0 - x1, 0, 0))
		face(m, b, dim(c, 0.95), V(x1 - x0, 0, 0))
		for i, p in pts do
			local j = i % #pts + 1
			local q = pts[j]
			local out = V(0, (p.Y + q.Y) / 2 - mid.Y, (p.X + q.X) / 2 - mid.X)
			face(m, { a[i], a[j], b[j], b[i] }, dim(c, 0.82 + 0.22 * clamp(out.Y / max(0.01, out.Magnitude), -0.6, 1)), out)
		end
	end
	-- a lattice girder from a to b: two chords `gap` apart (across `side`), laced between
	local function lattice(m: any, a: Vector3, b: Vector3, side: Vector3, gap: number, w: number, n: number, c: Color3)
		local s = side.Unit * gap / 2
		bar(m, a + s, b + s, w, w, c)
		bar(m, a - s, b - s, w, w, c)
		for i = 0, n - 1 do
			local e = if i % 2 == 0 then 1 else -1
			bar(m, a:Lerp(b, i / n) + s * e, a:Lerp(b, (i + 1) / n) - s * e, w * 0.45, w * 0.55, dim(c, 0.9))
		end
	end
	-- flat marks on the road: an uneven blot, a run of a crack
	local function blot(m: any, x: number, z: number, rx: number, rz: number, y: number, c: Color3, seed: number, n: number?)
		local k = n or 9
		local hub = vert(m, V(x, y, z), c)
		local ids = {}
		for i = 1, k do
			local a = (i - 1) / k * 2 * pi
			local r = 0.72 + 0.42 * h(seed, i)
			ids[i] = vert(m, V(x + cos(a) * rx * r, y, z + sin(a) * rz * r), c)
		end
		for i = 1, k do
			tri(m, hub, ids[i % k + 1], ids[i])
		end
	end
	local function crack(m: any, pts: { Vector3 }, wide: number, c: Color3)
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local d = (b - a).Unit
			local s = V(-d.Z, 0, d.X)
			local wa, wb = wide * (1 - (i - 1) / (#pts - 1)) + 0.03, wide * (1 - i / (#pts - 1)) + 0.03
			face(m, { a - s * wa, a + s * wa, b + s * wb, b - s * wb }, c, Y)
		end
	end
	local function wander(x: number, z: number, a: number, n: number, step: number, seed: number, y: number): { Vector3 }
		local out = { V(x, y, z) }
		for i = 1, n do
			a += hs(seed, i) * 0.75
			local s = step * (0.6 + 0.8 * h(seed + 5, i))
			x += cos(a) * s
			z += sin(a) * s
			out[i + 1] = V(x, y, z)
		end
		return out
	end

	-- ══ THE TOWER ══════════════════════════════════════════════════════
	-- two fluted legs that step back as they climb, tied by arched beams and crossed lattices; it stands in the river
	add("brTower", nil, function(less: boolean?)
		local m = new()
		local c, lit, deep = STEEL, dim(STEEL, 1.16), dim(STEEL, 0.72)
		local steps = { { -94, 11.4, 17 }, { -6, 10.6, 15.6 }, { 52, 9.6, 14 }, { 104, 8.6, 12.4 }, { 148, 7.6, 11 }, { TOWER.high - 6, 7.6, 11 } }
		for s = -1, 1, 2 do
			local x = s * TOWER.x
			local function ring(y: number, w: number, d: number): { Vector3 }
				local a, b, n = w / 2, d / 2, w * 0.17
				local out = {}
				for _, q in { { a, b - n * 1.5 }, { a - n, b - n * 1.5 }, { a - n, b }, { n - a, b }, { n - a, b - n * 1.5 }, { -a, b - n * 1.5 }, { -a, n * 1.5 - b }, { n - a, n * 1.5 - b }, { n - a, -b }, { a - n, -b }, { a - n, n * 1.5 - b }, { a, n * 1.5 - b } } do
					table.insert(out, V(x + q[1], y, q[2]))
				end
				return out
			end
			for i = 1, #steps - 1 do
				local p, q = steps[i], steps[i + 1]
				local lo, hi = ring(p[1], p[2], p[3]), ring(q[1], p[2] * 0.985, p[3] * 0.985)
				for k = 1, 12 do
					local j = k % 12 + 1
					local mid = (lo[k] + lo[j]) / 2
					local e = lo[j] - lo[k]
					local out = V(e.Z, 0, -e.X)
					if out:Dot(mid - V(x, mid.Y, 0)) < 0 then
						out = -out
					end
					local sh = if k == 1 or k == 2 or k == 4 or k == 5 or k == 7 or k == 8 or k == 10 or k == 11 then 0.78 else 1
					face(m, { lo[k], lo[j], hi[j], hi[k] }, { dim(c, sh * 0.92), dim(c, sh * 0.92), dim(c, sh * 1.06), dim(c, sh * 1.06) }, out)
				end
				face(m, hi, lit, Y)
				-- the plates it is riveted together with
				local n = if less then 1 else max(2, floor((q[1] - p[1]) / 17))
				for k = 0, n do
					local y = p[1] + (q[1] - p[1]) * k / n
					if y > -92 then
						local hide = if k > 0 and y > 8 then { ["y+"] = true } else nil -- (too high to see its upper side)
						if not less then
							box(m, CF(x, y, 0), V(p[2] * 0.72, if k == 0 then 3.4 else 1.5, p[3] + 0.5), if k == 0 then lit else c, hide)
						end
						box(m, CF(x, y, 0), V(p[2] + 0.5, if k == 0 then 3.4 else 1.5, p[3] * 0.56), if k == 0 then lit else c, hide)
					end
				end
			end
			-- the head: a stepped cap, the saddle the cable lies in, a lantern's foot
			box(m, CF(x, TOWER.high - 5, 0), V(10.4, 2.4, 14), lit)
			box(m, CF(x, TOWER.high - 2.6, 0), V(8.4, 2.6, 11.6), c)
			for e = -1, 1, 2 do
				plank(m, { V2(-5.4, TOWER.high - 1.4), V2(5.4, TOWER.high - 1.4), V2(3.2, TOWER.high + 3.4), V2(-3.2, TOWER.high + 3.4) }, x + e * 2.1 - 0.5, x + e * 2.1 + 0.5, lit)
			end
			rod(m, V(x, TOWER.high - 2, 0), V(x, TOWER.high + 15, 0), 0.42, 0.16, 5, deep)
		end
		local I = TOWER.x - 4
		-- a beam across with its corners arched into the legs
		local function beam(y: number, deepB: number, arch: number, d: number)
			box(m, CF(0, y + deepB / 2, 0), V(I * 2, deepB, d), c)
			box(m, CF(0, y + deepB - 0.5, 0), V(I * 2, 1.4, d + 1.2), lit)
			box(m, CF(0, y + 0.5, 0), V(I * 2 - arch * 1.2, 1, d + 0.8), lit)
			for s = -1, 1, 2 do
				local last = nil
				local bends = if less then 3 else 6
				for k = 0, bends do
					local a = k / bends * pi / 2
					local p = V(s * (I - arch * (1 - sin(a))), y - arch * (1 - cos(a)) * 1.25, 0)
					if last then
						local z = V(0, 0, d * 0.4)
						face(m, { last - z, last + z, p + z, p - z }, deep, V(-s, -0.6, 0))
						for e = -1, 1, 2 do
							face(m, { last + z * e, p + z * e, V(p.X, y, z.Z * e), V(last.X, y, z.Z * e) }, dim(c, 0.95), V(0, 0, e))
						end
					end
					last = p
				end
			end
			-- its face is panelled
			for k = -2, if less then -3 else 2 do
				for e = -1, 1, 2 do
					box(m, CF(k * I * 0.38, y + deepB / 2, e * d / 2), V(0.7, deepB - 2, 0.7), lit, { ["y+"] = true, ["y-"] = true, [if e < 0 then "z+" else "z-"] = true })
				end
			end
		end
		beam(47, 11, 13, 8.5)
		beam(98, 7, 8, 7.5)
		beam(141, 7, 8, 7)
		beam(163, 8, 6, 7.5)
		beam(-20, 8, 6, 9)
		local function cross(y0: number, y1: number, n: number)
			local a = I - 0.5
			lattice(m, V(-a, y0, 0), V(a, y1, 0), V(-(y1 - y0), 2 * a, 0), 3.4, 1.25, n, c)
			lattice(m, V(a, y0, 0), V(-a, y1, 0), V(y1 - y0, 2 * a, 0), 3.4, 1.25, n, c)
			local mid = (y0 + y1) / 2
			for e = -1, 1, 2 do
				face(m, { V(-4.6, mid, e * 1), V(0, mid - 3.6, e * 1), V(4.6, mid, e * 1), V(0, mid + 3.6, e * 1) }, lit, V(0, 0, e))
			end
		end
		cross(58, 98, if less then 4 else 10)
		cross(105, 141, if less then 4 else 10)
		cross(-88, -20, if less then 0 else 10)
		return m
	end, true)
	-- what it stands on: a concrete pier with a sharp nose against the stream
	add("brPier", nil, function()
		local m = new()
		local c = rgb(112, 104, 104)
		local function course(y0: number, y1: number, a: number, b: number, k0: number, k1: number)
			local function ring(y: number, k: number): { Vector3 }
				local p = {}
				for _, q in { { -a, -b }, { a, -b }, { a + b * 0.9, 0 }, { a, b }, { -a, b }, { -a - b * 0.9, 0 } } do
					table.insert(p, V(q[1] * k, y, q[2] * k))
				end
				return p
			end
			local lo, hi = ring(y0, k0), ring(y1, k1)
			for i = 1, 6 do
				local j = i % 6 + 1
				face(m, { lo[i], lo[j], hi[j], hi[i] }, { dim(c, 0.6), dim(c, 0.6), c, c }, V((lo[i].X + lo[j].X) / 2, 0, (lo[i].Z + lo[j].Z) / 2))
			end
			face(m, hi, dim(c, 1.12), Y)
		end
		course(-110, -84, 48, 19, 1, 0.97)
		course(-84, -79, 50, 21, 1, 1)
		course(-79, -72, 44, 14, 1, 0.94)
		return m
	end)

	-- ══ CABLES ═════════════════════════════════════════════════════════
	local CABLE = dim(STEEL, 0.9)
	local function cable(m: any, z0: number, z1: number, n: number, bands: number, round: number?)
		local last = nil
		for i = 0, n do
			local z = z0 + (z1 - z0) * i / n
			local p = V(0, Forms.cable(z), z)
			if last then
				rod(m, last, p, 1.35, 1.35, round or 7, CABLE)
			end
			last = p
		end
		-- the clamps the hangers hang from, and the hand line walked along on top
		for i = 1, bands do
			local z = z0 + (z1 - z0) * (i - 0.0) / bands
			local a, b = V(0, Forms.cable(z - 1.1), z - 1.1), V(0, Forms.cable(z + 1.1), z + 1.1)
			rod(m, a, b, 1.75, 1.75, 7, dim(STEEL, 1.2))
		end
	end
	-- the hangers: pairs of ropes from the cable to the road's edge, all of one side but where bay `gap` begins
	local function hangers(z0: number, n: number, step: number, gap: { [number]: boolean }?, less: boolean?)
		local m = new()
		local c = dim(STEEL, 0.62)
		for i = 1, n do
			if gap and gap[i] then
				continue
			end
			local z = z0 + step * i
			local y = Forms.cable(z)
			if y > 8 then
				if less then
					rod(m, V(0, -2, z), V(0, y, z), 0.3, 0.3, 3, c)
					continue
				end
				for s = -1, 1, 2 do
					rod(m, V(0, -2, z + s * 0.75), V(0, y, z + s * 0.75), 0.2, 0.2, 4, c)
				end
				box(m, CF(0, 4.6, z), V(0.9, 0.7, 2.3), dim(STEEL, 1.1))
			end
		end
		return m
	end
	add("brCable", nil, function(less: boolean?)
		local m = new()
		cable(m, TOWER.z[1], TOWER.z[2], if less then 20 else 40, if less then 0 else 20, if less then 5 else 7)
		return m
	end, true)
	add("brCableEnd", nil, function(less: boolean?) -- (from the far tower to its anchor; the near one is the same, turned round)
		local m = new()
		cable(m, ROAD.far - 4, TOWER.z[1], if less then 8 else 14, if less then 0 else 10, if less then 5 else 7)
		T.join(m, hangers(ROAD.far, 10, BAY, nil, less))
		return m
	end, true)
	Forms.LOOSE = 13 -- (which hanger of the right side is torn off: the one at the hand)
	add("brHangL", nil, function(less: boolean?)
		return hangers(TOWER.z[1], 19, BAY, nil, less)
	end, true)
	add("brHangR", nil, function(less: boolean?)
		return hangers(TOWER.z[1], 19, BAY, { [Forms.LOOSE] = true }, less)
	end, true)
	-- one of them alone, 1 long (it will be stretched): from its foot up
	add("brRope", STEEL, function()
		local m = new()
		for s = -1, 1, 2 do
			local last = V(0, 0, s * 0.75)
			for i = 1, 5 do
				local p = V(0, i / 5, s * 0.75)
				rod(m, last, p, 0.2, 0.2, 4, dim(STEEL, 0.62))
				last = p
			end
		end
		return m
	end)

	-- ══ THE DECK ═══════════════════════════════════════════════════════
	-- two bays (the small one: four) of what carries the road: a stiffening truss on each side, girders across, stringers, a pipe
	add("brDeck", nil, function(less: boolean?)
		local m = new()
		if less then
			local c, L = dim(STEEL, 0.96), BAY * 4
			for s = -1, 1, 2 do
				for _, y in { -3.2, -19 } do
					box(m, CF(s * 34.4, y, 0), V(1.7, 1.9, L), c, { ["z+"] = true, ["z-"] = true })
				end
				for i = 0, 3 do
					local z, d = (i - 1.5) * BAY, if i % 2 == 0 then BAY / 2 else -BAY / 2
					bar(m, V(s * 34.4, -19, z - d), V(s * 34.4, -3.2, z + d), 1.2, 1.3, c)
				end
			end
			for i = 0, 3 do
				box(m, CF(0, -5, (i - 1.5) * BAY), V(68, 3.6, 1.4), dim(c, 0.85), { ["y+"] = true, ["x-"] = true, ["x+"] = true })
			end
			return m
		end
		local c, lo, hi = dim(STEEL, 0.96), -19, -3.2
		local L = BAY * 2
		for s = -1, 1, 2 do
			local x = s * 34.4
			box(m, CF(x, hi, 0), V(1.7, 1.9, L), c, { ["z+"] = true, ["z-"] = true })
			box(m, CF(x, lo, 0), V(1.7, 1.9, L), c, { ["z+"] = true, ["z-"] = true })
			for i = 0, 3 do
				local z = -L / 2 + (i + 0.5) * L / 4
				local d = if i % 2 == 0 then 1 else -1
				bar(m, V(x, lo, z - d * L / 8), V(x, hi, z + d * L / 8), 1, 1.15, c)
				bar(m, V(x, lo, z + L / 8), V(x, hi, z + L / 8), 0.8, 0.8, dim(c, 0.9))
				face(m, { V(x + s * 0.9, if d > 0 then hi - 2.6 else lo + 2.6, z + L / 8), V(x + s * 0.9, if d > 0 then hi else lo, z + L / 8 - 3), V(x + s * 0.9, if d > 0 then hi else lo, z + L / 8 + 3) }, dim(c, 1.15), V(s, 0, 0))
			end
		end
		for i = 0, 1 do
			local z = -L / 2 + (i + 0.5) * BAY
			box(m, CF(0, -5, z), V(68, 3.6, 1.4), dim(c, 0.85))
			box(m, CF(0, lo, z), V(68, 1.2, 1.2), dim(c, 0.8))
			bar(m, V(-34 * (i * 2 - 1), lo, z - BAY / 2), V(34 * (i * 2 - 1), lo, z + BAY / 2), 0.8, 0.8, dim(c, 0.75))
		end
		for _, x in { -20, 0, 20 } do
			box(m, CF(x, -3.6, 0), V(0.9, 1.8, L), dim(c, 0.7), { ["z+"] = true, ["z-"] = true, ["y+"] = true })
		end
		rod(m, V(-27, -7.4, -L / 2), V(-27, -7.4, L / 2), 0.9, 0.9, 6, rgb(92, 92, 96))
		return m
	end, true)

	-- ── the road itself ──
	local DARK, PALE, DUST, TAR = dim(ROADC, 0.42), dim(ROADC, 1.18), rgb(150, 128, 106), dim(ROADC, 0.62)
	local function tone(x: number, z: number): Color3
		local n = F.fbm(x * 0.05, z * 0.032, 3) * 0.16 + F.noise(x * 0.42, z * 0.11, 7) * 0.12
		-- (where the wheels run it is darker and smooth, toward the kerb dust lies)
		local lane = abs((abs(x) + 1) % 14.5 - 7.25) / 7.25
		local k = 1 + n - 0.1 * (1 - lane)
		local d = clamp((abs(x) - 22) / 8, 0, 1) ^ 2 * 0.55 * (0.7 + 0.6 * F.noise(x * 0.1, z * 0.07, 1))
		return mix(dim(ROADC, k), DUST, clamp(d, 0, 0.7))
	end
	-- what is painted on it: { x0, x1, z0, z1 }, worn through here and there
	local function paint(z0: number, z1: number): { any }
		local out = {}
		for _, x in { -0.75, 0.75 } do
			table.insert(out, { x - 0.28, x + 0.28, z0, z1, mix(LINE, rgb(206, 158, 74), 0.6) })
		end
		for _, x in { -28.2, 28.2 } do
			table.insert(out, { x - 0.3, x + 0.3, z0, z1, LINE })
		end
		local a = math.ceil(z0 / 16.6) * 16.6
		while a < z1 do
			for _, x in { -14.5, 14.5 } do
				table.insert(out, { x - 0.3, x + 0.3, a, min(a + 7, z1), LINE })
			end
			a += 16.6
		end
		return out
	end
	local function paintOn(m: any, z0: number, z1: number, y: number, step: number, hole: boolean?)
		for _, p in paint(z0, z1) do
			local z = p[3]
			while z < p[4] - 0.01 do
				local e = min(z + step, p[4])
				local mid = (z + e) / 2
				if h(floor(mid * 3), floor(p[1] * 7)) > 0.13 and not (hole and Forms.road((p[1] + p[2]) / 2, mid)) then
					face(m, { V(p[1], y, z), V(p[2], y, z), V(p[2], y, e), V(p[1], y, e) }, mix(p[5], ROADC, 0.15 + 0.5 * h(floor(mid), 3) ^ 2), Y)
				end
				z = e
			end
		end
	end
	-- a comb of steel where two spans meet
	local function joint(m: any, z: number, less: boolean?)
		box(m, CF(0, 0.02, z), V(61, 0.12, 1.5), rgb(54, 50, 52), { ["y-"] = true })
		if less then
			return
		end
		for i = -30, 29 do
			face(m, { V(i + 0.05, 0.11, z - 0.62), V(i + 0.55, 0.11, z - 0.62), V(i + 0.55, 0.11, z + 0.55), V(i + 0.05, 0.11, z + 0.55) }, rgb(122, 112, 106), Y)
		end
	end
	Forms.NEAR = { -62, 96 } -- (the part of the road made in full: from, to)
	add("brRoad", nil, function(less: boolean?)
		local m = new()
		local B = Forms.BREAK
		local z0, z1 = Forms.NEAR[1], Forms.NEAR[2]
		-- (columns and rows that fall on the edges of the piece that breaks)
		local xs, zs = { -30.4, -27, -23, -19.5, B.x0, -12, -8, -4, 0, 4, 8, 12, 16, 20, 24, 27.5, B.x1, 30.4 }, {}
		if less then
			xs = { -30.4, -24, B.x0, -8, 0, 8, 16, 24, B.x1, 30.4 }
		end
		local z = z0
		while z < z1 - 0.1 do
			table.insert(zs, z)
			z += if less then (if z < B.z1 then 10.5 else 15.8) elseif z < 40 then 5 else 9.33
		end
		table.insert(zs, z1)
		local ids = {}
		for i, x in xs do
			ids[i] = {}
			for j, q in zs do
				ids[i][j] = vert(m, V(x, 0, q), tone(x, q))
			end
		end
		for i = 1, #xs - 1 do
			for j = 1, #zs - 1 do
				if not Forms.road((xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2) then
					tri(m, ids[i][j], ids[i + 1][j + 1], ids[i + 1][j])
					tri(m, ids[i][j], ids[i][j + 1], ids[i + 1][j + 1])
				end
			end
		end
		-- the edge of the slab round the piece that breaks
		for _, q in { { V(B.x0, 0, B.z0), V(B.x0, 0, B.z1), V(1, 0, 0) }, { V(B.x0, 0, B.z1), V(B.x1, 0, B.z1), V(0, 0, -1) } } do
			local a, b = q[1], q[2]
			face(m, { a, b, b - V(0, 1, 0), a - V(0, 1, 0) }, DARK, q[3])
			face(m, { a - V(0, 1, 0), b - V(0, 1, 0), b - V(0, 2.6, 0), a - V(0, 2.6, 0) }, rgb(120, 110, 104), q[3])
		end
		paintOn(m, z0, z1, 0.05, if less then 8.3 else 2.1, true)
		-- mended places, oil, and what the years did
		for i, q in { { -20, 8, 4.4, 7 }, { 17, 30, 5.2, 6 }, { -7, 52, 4.6, 9 }, { 21, 66, 4.4, 5 }, { -22, 40, 4.2, 8 } } do
			face(m, { V(q[1] - q[3], 0.022, q[2] - q[4]), V(q[1] + q[3], 0.022, q[2] - q[4] + 0.4), V(q[1] + q[3] - 0.3, 0.022, q[2] + q[4]), V(q[1] - q[3] + 0.2, 0.022, q[2] + q[4] - 0.3) }, TAR, Y)
			blot(m, q[1] * 0.6 + 9, q[2] + 12, 1.6, 2.6, 0.03, dim(ROADC, 0.5), i, 8)
		end
		for i = 1, if less then 9 else 30 do
			local x, q = hs(i, 41) * 28, z0 + (z1 - z0) * h(i, 42) ^ 1.3
			if not Forms.road(x, q) then
				local a = h(i, 43) * 2 * pi
				crack(m, wander(x, q, a, 5 + floor(h(i, 44) * 5), 2, i * 3, 0.035), 0.14 + 0.1 * h(i, 45), DARK)
				if i % 3 == 0 then
					crack(m, wander(x, q, a + 2.2, 4, 1.6, i * 3 + 1, 0.035), 0.1, DARK)
				end
			end
		end
		-- holes worn through to the stone under it
		for i, q in { { -9, 4, 1.7, 1.3 }, { 6, 22, 1.9, 2.3 }, { -19, 21, 2.2, 1.6 }, { 14, 44, 1.6, 1.3 }, { -3, 70, 2, 2.6 }, { 25, 11, 1.5, 2 } } do
			if not less then
				blot(m, q[1], q[2], q[3] * 1.3, q[4] * 1.3, 0.03, dim(ROADC, 0.74), i + 50, 10)
				blot(m, q[1] + 0.2, q[2] + 0.2, q[3] * 0.62, q[4] * 0.62, 0.05, rgb(98, 88, 82), i + 70, 7)
			end
			blot(m, q[1], q[2], q[3], q[4], 0.04, rgb(46, 42, 42), i + 60, if less then 7 else 9)
		end
		-- dust in drifts along the kerbs
		local heaps = if less then 9 else 26
		for i = 1, heaps do
			local s = if i % 2 == 0 then 1 else -1
			local q = z0 + (z1 - z0) * (i - 0.5) / heaps
			if not Forms.road(s * 27, q) then
				blot(m, s * (28.6 - 1.6 * h(i, 51)), q, 1.6 + 1.8 * h(i, 52), 3.5 + 3 * h(i, 53), 0.06, mix(DUST, ROADC, 0.15 + 0.3 * h(i, 54)), i + 80, 8)
			end
		end
		for _, q in { 13, 62.8 } do
			joint(m, q, less)
		end
		-- four dark lines where somebody braked too late
		for _, q in { { 3.4, 58, 7.5, 24 }, { 6.6, 58, 12.3, 23 }, { -17, 62, -13.6, 34 }, { -20.4, 62, -18.4, 35 } } do
			crack(m, { V(q[1], 0.045, q[2]), V((q[1] * 2 + q[3]) / 3, 0.045, (q[2] * 2 + q[4]) / 3), V(q[3], 0.045, q[4]) }, 0.34, dim(ROADC, 0.5))
		end
		return m
	end, true)
	-- the rest of it, four bays at a time
	add("brRoadFar", nil, function(less: boolean?)
		local m = new()
		local L = BAY * 4
		local xs = if less then { -30.4, -24, 0, 24, 30.4 } else { -30.4, -24, -12, 0, 12, 24, 30.4 }
		for i = 1, #xs - 1 do
			for j = 0, 3 do
				local a, b = -L / 2 + j * BAY, -L / 2 + (j + 1) * BAY
				face(m, { V(xs[i], 0, a), V(xs[i + 1], 0, a), V(xs[i + 1], 0, b), V(xs[i], 0, b) }, { tone(xs[i], a), tone(xs[i + 1], a), tone(xs[i + 1], b), tone(xs[i], b) }, Y)
			end
		end
		paintOn(m, -L / 2, L / 2, 0.06, if less then 33 else 8.3)
		box(m, CF(0, 0.03, -L / 2 + 1), V(61, 0.14, 1.4), rgb(70, 64, 64), { ["y-"] = true })
		for i = 1, if less then 0 else 5 do
			blot(m, hs(i, 61) * 24, hs(i, 62) * L * 0.4, 3, 5, 0.04, TAR, i + 90, 7)
		end
		return m
	end, true)
	-- the plates of the piece that breaks: cells round scattered points, close together where the hand comes down. One mesh
	-- whose corners are moved plate by plate
	add("brPlates", nil, function(less: boolean?)
		return Forms.plates(if less then "brPlatesS" else "brPlates", new, vert, tri, tone, paint, less)
	end, true)

	-- ══ RAILING, LAMPS ═════════════════════════════════════════════════
	-- one bay of it with its kerb and the ledge it stands on; x = 0 is the railing's own line, the road is at -x
	local function rail(m: any, L: number, posts: number, bars: number, kerb: boolean)
		local c = dim(STEEL, 1.05)
		if kerb then
			plank(m, { V2(-L / 2, -1), V2(L / 2, -1), V2(L / 2, 0.62), V2(-L / 2, 0.62) }, -2.9, -1.7, rgb(150, 138, 126))
			box(m, CF(-0.1, -0.35, 0), V(3.4, 1.6, L), rgb(112, 102, 98), { ["y-"] = true })
			box(m, CF(1.7, -1.6, 0), V(0.6, 3.6, L), dim(STEEL, 0.9))
		end
		for i = 0, posts - 1 do
			local z = -L / 2 + (i + 0.5) * L / posts
			box(m, CF(0, 2.5, z), V(0.55, 4.2, 0.7), c, { ["y-"] = true })
			if L < BAY * 2 then
				box(m, CF(0, 4.7, z), V(0.8, 0.3, 0.95), dim(c, 1.15))
			end
		end
		for _, q in { { 4.25, 0.5, 0.32 }, { 3.55, 0.22, 0.2 }, { 1.15, 0.26, 0.22 } } do
			box(m, CF(0, q[1], 0), V(q[2], q[3], L), c, { ["z+"] = true, ["z-"] = true })
		end
		for i = 0, bars - 1 do
			local z = -L / 2 + (i + 0.5) * L / bars
			box(m, CF(0, 2.35, z), V(0.16, 2.3, 0.2), dim(c, 0.86), { ["y-"] = true, ["y+"] = true })
		end
	end
	add("brRail", nil, function(less: boolean?)
		local m = new()
		rail(m, BAY, if less then 2 else 3, if less then 4 else 14, true)
		return m
	end, true)
	add("brRailFar", nil, function(less: boolean?)
		local m = new()
		rail(m, BAY * 4, if less then 8 else 6, if less then 0 else 10, true)
		return m
	end, true)
	-- two bays as the claw leaves them: drawn in toward the road like a bow, twisted, both ends torn. Its x is how far it has
	-- been drawn (made for 1; 0.1 and it still stands nearly straight)
	add("brRailTorn", nil, function(less: boolean?)
		local a = new()
		rail(a, BAY, 3, if less then 5 else 14, false)
		local m = new()
		for e = -1, 1, 2 do
			T.join(m, a, CF(0, 0, e * BAY / 2))
		end
		for i, p in m.v do
			local k = 1 - abs(p.Z) / BAY
			local draw = k * k * (3 - 2 * k)
			local a2 = -1.15 * draw + 0.25 * sin(p.Z * 0.5)
			local y = p.Y - 0.6
			m.v[i] = V(-10.5 * draw + p.X * cos(a2) - y * sin(a2) * 0.9, 0.6 - 0.4 * draw + y * cos(a2) + p.X * sin(a2), p.Z * (1 - 0.14 * draw) + 0.35 * hs(floor(p.Z * 2), 3) * (1 - k))
		end
		return m
	end, true)
	-- and the kerb they stood on, bitten off in the middle
	add("brKerbTorn", nil, function()
		local m = new()
		local pale, face2 = rgb(150, 138, 126), rgb(112, 102, 98)
		for e = -1, 1, 2 do
			for i = 1, 4 do
				local z0, z1 = BAY * (i - 1) / 4 + (if i == 1 then 3.4 else 0.1), BAY * i / 4 - 0.1
				local low = if i < 3 then -0.5 * (3 - i) * h(i, e + 7) else 0
				local cf = CF(0, low, e * (z0 + z1) / 2) * CFrame.Angles(0.05 * hs(i, e), 0.06 * hs(i, e + 3), 0.1 * (if i < 3 then hs(i, e + 5) else 0))
				box(m, cf * CF(-2.3, -0.2, 0), V(1.2, 1.65, z1 - z0), pale)
				box(m, cf * CF(-0.1, -0.35, 0), V(3.4, 1.6, z1 - z0), face2)
				box(m, cf * CF(1.7, -1.6, 0), V(0.6, 3.6, z1 - z0), dim(STEEL, 0.9))
			end
		end
		for i = 1, 5 do -- (bent iron out of the stone)
			local z = -3 + i * 1.1
			bar(m, V(-2, -0.4 - 0.2 * i % 2, z * 1.3), V(-2 + 2.2 * h(i, 4), 0.9 * h(i, 5), z * 0.6), 0.16, 0.16, rgb(104, 62, 48))
		end
		return m
	end)
	-- a piece of the road: dark above, pale where it broke; about 1 across
	add("brChunk", nil, function()
		local m = new()
		local up, low = {}, {}
		for i = 1, 6 do
			local w = i / 6 * 2 * pi + 0.3 * hs(i, 6)
			local r = 0.46 + 0.13 * hs(i, 7)
			up[i] = V(cos(w) * r, 0.2 + 0.05 * hs(i, 8), sin(w) * r * 0.86)
			low[i] = V(cos(w + 0.2) * r * 0.74, -0.24 - 0.14 * h(i, 9), sin(w + 0.2) * r * 0.7)
		end
		for i = 1, 6 do
			local j = i % 6 + 1
			face(m, { V(0.03, 0.24, 0), up[i], up[j] }, dim(ROADC, 0.95), Y)
			face(m, { up[i], up[j], low[j], low[i] }, { dim(ROADC, 0.7), dim(ROADC, 0.7), rgb(158, 142, 130), rgb(158, 142, 130) }, V(up[i].X + up[j].X, 0, up[i].Z + up[j].Z))
		end
		face(m, low, rgb(120, 106, 98), -Y)
		return m
	end)
	-- a lamp: a fluted foot, a mast that bends over the road (to -x), a shade like a boat turned over
	add("brLamp", nil, function(less: boolean?)
		local m = new()
		local c = rgb(66, 58, 58)
		for _, q in { { 0, 1.5, 1.05 }, { 1.5, 0.7, 0.8 } } do
			box(m, CF(0, q[1] + q[2] / 2, 0), V(q[3] * 1.6, q[2], q[3] * 1.6), dim(c, 1.1))
		end
		local last, r = V(0, 2, 0), 0.52
		for _, q in { { 0, 9 }, { 0, 17 }, { -0.1, 22 }, { -1, 25.4 }, { -3, 27.6 }, { -5.8, 28.5 }, { -8.6, 28.6 } } do
			local p = V(q[1], q[2], 0)
			local to = max(0.2, r - 0.05)
			if less and (q[2] == 9 or q[2] == 22) then
				continue
			end
			rod(m, last, p, r, to, if less then 4 else 6, c)
			last, r = p, to
		end
		if not less then
			rod(m, V(0, 20.6, 0), V(0, 21.4, 0), 0.72, 0.72, 6, dim(c, 1.3))
		end
		local a = {}
		for _, s in { -1, 1 } do
			a[s] = { V(-7.4, 28.5, s * 0.35), V(-8.6, 28.1, s * 0.85), V(-11.4, 28, s * 0.75), V(-12.3, 28.3, s * 0.2) }
		end
		local ridge = { V(-7.4, 29, 0), V(-9, 29.3, 0), V(-11.2, 29.1, 0), V(-12.3, 28.6, 0) }
		for i = 1, 3 do
			for _, s in { -1, 1 } do
				face(m, { a[s][i], a[s][i + 1], ridge[i + 1], ridge[i] }, dim(c, 1.25), V(0, 1, s))
			end
			face(m, { a[-1][i], a[-1][i + 1], a[1][i + 1], a[1][i] }, rgb(196, 168, 130), V(0, -1, 0))
		end
		return m
	end, true)

	local K = { face = face, box = box, bar = bar, rod = rod, plank = plank, lattice = lattice, blot = blot, crack = crack, wander = wander, new = new, vert = vert, tri = tri, tube = T.tube, boulder = T.boulder, join = T.join, dim = dim }
	Forms.Cars = (require(script.Parent:WaitForChild("PlaceCars")) :: any)(add, K)
	Forms.City = (require(script.Parent:WaitForChild("PlaceCity")) :: any)(add, K)
	Forms.add, Forms.K = add, K
end

-- ══ THE PLATES ═════════════════════════════════════════════════════════
function Forms.plates(name: string, new: any, vert: any, tri: any, tone: any, paint: any, less: boolean?): any
	local B = Forms.BREAK
	local m = new()
	local sites: { Vector2 } = {}
	local i = 0
	while i < 2600 and #sites < (if less then 27 else 60) do
		i += 1
		local p = V2(B.x0 + (B.x1 - B.x0) * h(i, 1), B.z0 + (B.z1 - B.z0) * h(i, 2))
		local free = if less then 13 else 10.5
		for _, q in Forms.CENTRES do
			free = min(free, (if less then 7 else 4.3) + 6.2 * clamp(((p - V2(q[1], q[2])).Magnitude - q[3]) / 15, 0, 1))
		end
		local ok = true
		for _, q in sites do
			if (q - p).Magnitude < free then
				ok = false
				break
			end
		end
		if ok then
			table.insert(sites, p)
		end
	end
	-- (what of an outline lies on the side where n.p <= d)
	local function cut(poly: { Vector2 }, n: Vector2, d: number): { Vector2 }
		local out = {}
		for k, a in poly do
			local b = poly[k % #poly + 1]
			local da, db = n:Dot(a) - d, n:Dot(b) - d
			if da <= 0 then
				table.insert(out, a)
			end
			if (da < 0 and db > 0) or (da > 0 and db < 0) then
				table.insert(out, a:Lerp(b, da / (da - db)))
			end
		end
		return out
	end
	local function onEdge(a: Vector2, b: Vector2): boolean
		return (abs(a.X - b.X) < 1e-3 and (abs(a.X - B.x0) < 1e-3 or abs(a.X - B.x1) < 1e-3)) or (abs(a.Y - b.Y) < 1e-3 and (abs(a.Y - B.z0) < 1e-3 or abs(a.Y - B.z1) < 1e-3))
	end
	local lines = paint(Forms.NEAR[1], Forms.NEAR[2])
	local out = {}
	Forms.PLATES[name] = out
	for k, s in sites do
		local poly = { V2(B.x0, B.z0), V2(B.x1, B.z0), V2(B.x1, B.z1), V2(B.x0, B.z1) }
		for j, q in sites do
			if j ~= k and (q - s).Magnitude < 34 then
				local n = (q - s).Unit
				poly = cut(poly, n, n:Dot((q + s) / 2))
			end
		end
		-- its rim: every long side broken once more, the same way for both who share it
		local rim = {}
		for j, a in poly do
			local b = poly[j % #poly + 1]
			table.insert(rim, a)
			local L = (b - a).Magnitude
			local near = false
			for _, q in Forms.CENTRES do
				near = near or ((a + b) / 2 - V2(q[1], q[2])).Magnitude < q[3] * 0.8
			end
			if L > 3.4 and near and not less and not onEdge(a, b) then
				local turn = a.X + a.Y * 1.37 > b.X + b.Y * 1.37
				local d = (if turn then a - b else b - a).Unit
				local mid = (a + b) / 2
				local w = hs(floor(mid.X * 10 + 0.5) + floor(mid.Y * 10 + 0.5) * 3.7, 5)
				table.insert(rim, mid + V2(-d.Y, d.X) * w * min(1.1, L * 0.16))
			end
		end
		local first = #m.v + 1
		local n = #rim
		local c = V2(0, 0)
		for _, p in rim do
			c += p / n
		end
		local own = 0.94 + 0.12 * h(k, 17) -- (each a little lighter or darker than its neighbor: old joints show)
		local hub = vert(m, V(c.X, 0, c.Y), dim(tone(c.X, c.Y), own))
		local top, edge, foot = {}, {}, {}
		for j, p in rim do
			top[j] = vert(m, V(p.X, 0, p.Y), dim(tone(p.X, p.Y), own))
			edge[j] = vert(m, V(p.X, 0, p.Y), dim(ROADC, 0.5))
			local q = c + (p - c) * (0.82 + 0.12 * h(k, j))
			foot[j] = vert(m, V(q.X, -2 - 0.9 * h(j, k), q.Y), rgb(126, 114, 106))
		end
		for j = 1, n do
			local o = j % n + 1
			tri(m, hub, top[o], top[j])
			tri(m, edge[j], edge[o], foot[o])
			tri(m, edge[j], foot[o], foot[j])
		end
		-- a crack across it, a dark place where something dripped
		if h(k, 18) > 0.25 then
			local a = c:Lerp(rim[1 + floor(h(k, 19) * (n - 0.01))], 0.97)
			local b = c:Lerp(rim[1 + (floor(h(k, 19) * (n - 0.01)) + floor(n / 2)) % n], 0.9)
			local d = (b - a)
			local side = V2(-d.Y, d.X).Unit
			local last: any = nil
			for j = 0, 4 do
				local p = a:Lerp(b, j / 4) + side * (if j == 0 or j == 4 then 0 else hs(k, j + 20) * 0.9)
				local w = 0.13 * (1 - j / 4) + 0.03
				local now = { vert(m, V(p.X + side.X * w, 0.035, p.Y + side.Y * w), dim(ROADC, 0.38)), vert(m, V(p.X - side.X * w, 0.035, p.Y - side.Y * w), dim(ROADC, 0.38)) }
				if last then
					tri(m, last[1], now[1], now[2])
					tri(m, last[1], now[2], last[2])
				end
				last = now
			end
		end
		if h(k, 25) > 0.72 and not less then
			local r = 1.1 + 1.1 * h(k, 26)
			local o = c + V2(hs(k, 27), hs(k, 28)) * 0.8
			local spot = {}
			for j = 1, 7 do
				local w = j / 7 * 2 * pi
				local r2 = r * (0.7 + 0.5 * h(k, j + 30))
				spot[j] = vert(m, V(o.X + cos(w) * r2, 0.025, o.Y + sin(w) * r2), dim(ROADC, 0.66))
			end
			for j = 2, 6 do
				tri(m, spot[1], spot[j + 1], spot[j])
			end
		end
		-- the lines that were painted across it
		for _, q in lines do
			if q[1] < B.x1 and q[2] > B.x0 and q[3] < B.z1 and q[4] > B.z0 then
				local p = poly
				p = cut(p, V2(1, 0), q[2])
				p = cut(p, V2(-1, 0), -q[1])
				p = cut(p, V2(0, 1), q[4])
				p = cut(p, V2(0, -1), -q[3])
				if #p >= 3 then
					local ids = {}
					local wear = mix(q[5], ROADC, 0.15 + 0.5 * h(k, 9) ^ 2)
					for j, a in p do
						ids[j] = vert(m, V(a.X, 0.05, a.Y), wear)
					end
					for j = 2, #ids - 1 do
						tri(m, ids[1], ids[j + 1], ids[j])
					end
				end
			end
		end
		local size = 0
		for _, p in rim do
			size = max(size, (p - c).Magnitude)
		end
		table.insert(out, { mid = V(c.X, 0, c.Y), first = first, last = #m.v, size = size })
	end
	return m
end
return Forms
