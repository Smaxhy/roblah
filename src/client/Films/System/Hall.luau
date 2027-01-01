--!native
--!optimize 2
--[[
	THE CATHEDRAL (film "system", 0 to 16 s): the gate, the nave, hundreds of pillars, the floor that breaks, the shafts
	of light and the dust in them. It stands X.HALL over the plate beneath. The Hunter comes in from +Z and stops over 0.
		Hall.new(X) -> h     h.at(t), h.leaf(side, t) -> where a leaf of the door is, Hall.POSTS (where the watchers stand)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp, math.sqrt
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local Hall = {}
Hall.GATE = 26 -- (z of the doors)
-- the watchers: { x, z, whose body, what it does, when its eyes light, how tall }
Hall.POSTS = {
	{ -43, -27, "vigil", "bar", 5.9, 92 }, { 52, -42, "sentinel", "drive", 5.4, 92 },
	{ -62, -66, "hollow", "stand", 5.55, 92 }, { 70, -116, "judicator", "stand", 5.25, 92 },
	{ -76, -132, "architect", "stand", 5.7, 92 }, { 196, -60, "vigil", "stand", 5.8, 92 },
	{ -196, -60, "sentinel", "guard", 6.0, 92 }, { 200, -140, "hollow", "kneel", 6.1, 92 },
	{ -204, -160, "vigil", "stand", 6.3, 92 }, { 208, -230, "sentinel", "stand", 6.4, 92 }, { -210, -250, "judicator", "hands", 6.5, 92 }, { 84, -206, "architect", "lean", 6.6, 92 },
	{ -88, -214, "hollow", "stand", 6.7, 92 }, { 210, -320, "judicator", "stand", 6.8, 92 },
}

function Hall.new(X: any): any
	local kit, pile, low = X.kit, X.pile, X.low
	local Forms = X.Forms
	local O = X.HALL -- (a point of the hall -> a point of the stage)
	local Q: any = {}
	local STONE, DARK, EDGE = rgb(84, 88, 104), rgb(58, 62, 76), rgb(100, 104, 120)
	local PALE = X.PALE
	local GZ = Hall.GATE
	local BREAK, GONE = X.BREAK, X.LAND

	-- ═════ THE GATE ═════ the place's own doors (Beneath/Stone), many times as large; they draw apart into the wall
	local K = Forms.GATE
	local WIDE, HIGH = 30 * K, 90 * K
	local DOOR = rgb(214, 214, 238)
	local leaf = { pile({ mesh = "leafL", n = 1, mat = "Basalt", color = DOOR, fixed = true }), pile({ mesh = "leafR", n = 1, mat = "Basalt", color = DOOR, fixed = true }) }
	local leafLight = { pile({ mesh = "leafLLight", n = 1, mat = "Neon", color = X.BLUE, fixed = true, cast = false }), pile({ mesh = "leafRLight", n = 1, mat = "Neon", color = X.BLUE, fixed = true, cast = false }) }
	local jamb = pile({ mesh = "jamb", n = 2, mat = "Slate", color = STONE, fixed = true })
	local arch = pile({ mesh = "arch", n = 1, mat = "Basalt", color = DOOR, fixed = true })
	local wall = pile({ mesh = "wall", n = 30, mat = "Slate", color = DARK, fixed = true, cast = false })
	local gear, gearLight = {}, {}
	for i = 1, 4 do
		gear[i] = pile({ mesh = "gear" .. i, n = if i == 4 then 12 else 3, mat = "Basalt", color = rgb(222, 220, 242), fixed = true })
		gearLight[i] = pile({ mesh = "gear" .. i .. "Light", n = if i == 4 then 12 else 3, mat = "Neon", color = X.BLUE, fixed = true, cast = false })
	end
	local bolt = pile({ mesh = "bolt", n = 8, mat = "Basalt", color = rgb(222, 220, 242), fixed = true })
	local glyph = {}
	for g = 1, Forms.GLYPHS do
		glyph[g] = pile({ mesh = "glyph" .. g, n = 12, mat = "Neon", color = X.BLUE, cast = false, fixed = true })
	end
	Q.glyph = glyph
	local OPEN = 0.62 -- (of a leaf's width: a gap of 97 studs)
	local open = F.at({ { 2.5, 0 }, { 2.62, 0.035 }, { 2.9, 0.05 }, { 3.25, 0.14, 0.34 }, { 4.5, 0.9 }, { 4.9, 1 }, { 5.9, 1 }, { 6.25, 0.94 }, { 6.94, 0.05, -0.9 }, { 7.02, 0 } })
	function Q.leaf(s: number, t: number): CFrame
		return O * CF(s * open(t) * OPEN * WIDE, 0.25 * F.hit(t - 2.5, 0.1), GZ)
	end
	local LIT = rgb(150, 190, 255)
	-- its signs, from the floor up: each lights when the climb comes by
	local SIGNS = {}
	do
		local n = 0
		local function sign(s: number, x: number, y: number, size: number, z: number)
			n += 1
			SIGNS[n] = { s = s, x = x, y = y, size = size, z = z, g = (n * 7) % Forms.GLYPHS + 1, on = 0.14 + 2.2 * (y / 360) ^ 0.72 + 0.09 * h(n, 2) }
		end
		for row = 0, 13 do -- up the two sides of the frame
			local y = 7 + row * 17.4
			sign(-2, WIDE + 9, y, 8.6, 20.4)
			sign(2, WIDE + 9, y, 8.6, 20.4)
			if row % 2 == 0 then
				sign(-2, WIDE + 25, y + 9, 6.4, 10)
				sign(2, WIDE + 25, y + 9, 6.4, 10)
			end
		end
		for i = 0, 12 do -- on every stone of the arch over it
			local a = pi * (i + 0.5) / 13
			sign(0, cos(a) * 92, HIGH + sin(a) * 92 * 1.22, 10, 15)
		end
		for row = 0, 3 do -- where the leaves meet, under the great wheels and over them
			for _, y in { 9 + row * 15, 178 + row * 14 } do
				sign(-1, -6.5, y, 5.4, 6.6)
				sign(1, 6.5, y, 5.4, 6.6)
			end
		end
		for i = 0, 5 do -- along the sill
			local s = if i < 3 then -1 else 1
			sign(s, s * (20 + (i % 3) * 20), 5.5, 6, 6.6)
		end
	end
	Q.signs = SIGNS
	-- a lock's wheel doesn't run, it steps: a start, a click, a start
	local function steps(u: number, each: number): number
		local n = floor(u / each)
		return n + E.io5(clamp((u % each) / (each * 0.62), 0, 1))
	end
	local function gate(t: number)
		if (t > 7.0 and t < 11.72) or t > 12.9 then
			return -- (behind the camera, which now stands where it was)
		end
		local glow = F.bump(0.9, 2.1, 7.9, 8.02, t) * (0.42 + 0.1 * sin(t * 2)) + 0.5 * F.bump(2.3, 2.5, 2.6, 3.4, t)
		for i, s in { -1, 1 } do
			leaf[i].add(Q.leaf(s, t), 1)
			if glow > 0.02 then
				leafLight[i].add(Q.leaf(s, t), 1, F.mix(rgb(18, 20, 27), X.BLUE, glow))
			end
			jamb.add(O * CF(s * (WIDE + 1), 0, GZ + 3) * (if s > 0 then CF() else A(0, pi, 0)), V(1, 0.9, if s > 0 then 1 else 1))
		end
		arch.add(O * CF(0, HIGH - 2, GZ + 3), 1)
		-- the great wheels over the crack: three, one in the other. They turn, stop, and the crack runs through them: half of
		-- each goes with its leaf (the wheels draw back into the left one)
		local run = max(0, min(t, 2.5) - 0.12)
		local off = E.io5(F.span(2.3, 2.62, t))
		local lit = glow
		local function wheel(i: number, cf: CFrame, r: number, turn: number, thick: number)
			local q = cf * A(0, 0, turn)
			gear[i].add(q, V(r, r, thick))
			if lit > 0.02 then
				gearLight[i].add(q, V(r, r, thick), F.mix(rgb(18, 20, 27), X.BLUE, lit))
			end
		end
		local base = Q.leaf(-1, t) * CF(-15 * K * off, 45 * K, 0)
		wheel(1, base * CF(0, 0, 1.6 * K), 19 * K, steps(run, 0.5) * 0.5 + 0.4 * off, 19 * K)
		wheel(2, base * CF(0, 0, 2.1 * K), 13.6 * K, -steps(max(0, run - 0.3), 0.37) * 0.6 - 0.6 * off, 13.6 * K)
		wheel(3, base * CF(0, 0, 2.6 * K), 9 * K, steps(max(0, run - 0.55), 0.3) * 0.7 + 0.8 * off, 9 * K)
		for _, s in { -1, 1 } do
			for k, y in { 31, 59 } do
				wheel(4, Q.leaf(s, t) * CF(s * 24 * K, y * K, 1.8 * K), 4.6 * K, s * (if k == 1 then 1 else -1) * steps(max(0, run - 0.16 * k), 0.26) * 0.8, 4.6 * K)
			end
			for k, y in { 11, 22.5, 67.5, 79 } do -- (the bars that hold the leaves together draw out, one after the other)
				local out = E.io5(F.span(0.5 + 0.38 * k, 0.5 + 0.38 * k + 0.3, t)) * (1 - E.io(F.span(7.0, 7.3, t)))
				bolt.add(Q.leaf(s, t) * CF(s * (7.2 + 11 * out) * K, y * K, 2.3 * K) * A(out * 1.2, 0, 0), 1)
			end
			-- and two wheels high up under the arch
			wheel(4, O * CF(s * 34, HIGH + 32, GZ + 1), 21, s * steps(max(0, run - 0.9), 0.3) * 0.7, 21)
		end
		wheel(4, O * CF(0, HIGH + 66, GZ + 1), 26, -steps(max(0, run - 1.1), 0.34) * 0.6, 26)
		-- the wall it is set into, and the one behind its arch
		for _, s in { -1, 1 } do
			for row = 0, 3 do
				wall.add(O * CF(s * (WIDE + 128), row * 130, GZ - 2) * A(0, if row % 2 == 0 then pi else 0, 0), V(1.2, 1.3, 1))
				wall.add(O * CF(s * (WIDE + 272), row * 130, GZ - 2) * A(0, if row % 2 == 0 then 0 else pi, 0), V(1.2, 1.3, 1))
			end
			wall.add(O * CF(s * 65, HIGH - 4, GZ - 12), V(1.09, 1.35, 1))
			wall.add(O * CF(s * 65, HIGH + 131, GZ - 6) * A(0, pi, 0), V(1.09, 1.35, 1))
		end
		-- the signs
		local out = 1 - E.io(F.span(7.9, 8.02, t))
		for _, q in SIGNS do
			local on = E.out(F.span(q.on, q.on + 0.16, t))
			local flash = F.hit(t - q.on, 0.22)
			local base2 = if abs(q.s) == 1 then Q.leaf(q.s, t) else O * CF(0, 0, GZ)
			local x = if q.s == -2 then -q.x else q.x
			local k = on * (0.86 + 0.1 * sin(t * 1.7 + q.y * 0.3)) * out * (if t > 11 then 0 else 1)
			glyph[q.g].add(base2 * CF(x, q.y, q.z), V(q.size, q.size, q.size * 1.6), F.mix(rgb(20, 21, 28), F.mix(LIT, X.WHITE, min(1, flash * 1.4)), k), 0)
		end
	end

	-- ═════ THE PILLARS ═════
	local foot = pile({ mesh = "pillarFoot", n = 14, mat = "Slate", color = STONE, fixed = true })
	local drum = pile({ mesh = "pillarDrum", n = 14 * 2, mat = "Slate", color = STONE, fixed = true })
	local upper = pile({ mesh = "pillarDrum", n = 14 * 3, mat = "Slate", color = STONE, fixed = true, cast = false }) -- (without shadows: the light comes in under the ceiling)
	local headP = pile({ mesh = "pillarHead", n = 14, mat = "Slate", color = STONE, fixed = true, cast = false })
	local far = pile({ mesh = "pillarFar", n = 190, mat = "Slate", color = DARK, cast = false })
	local rib = pile({ mesh = "rib", n = 14, mat = "Slate", color = DARK, cast = false, fixed = true })
	local near = {}
	for i = 0, 6 do
		for _, s in { -1, 1 } do
			table.insert(near, { x = s * 108, z = -32 - i * 70 * (if i > 3 then 1 else 1), s = s, i = i })
		end
	end
	local others = {}
	for i = -1, 11 do
		for c = 1, 8 do
			for _, s in { -1, 1 } do
				table.insert(others, { x = s * (108 + c * 92), z = -32 - i * 74 + 14 * hs(i * 9 + c, s), k = h(i * 13 + c, s + 3), d = 0 })
			end
		end
	end
	for i = 0, 3 do
		for c = 0, 2 do
			for _, s in { -1, 1 } do
				table.insert(others, { x = s * (46 + c * 74), z = 128 + i * 66, k = h(i * 5 + c, s + 7), d = 0 })
			end
		end
	end
	for _, q in others do
		q.d = sqrt(q.x * q.x + (q.z + 60) ^ 2)
	end
	table.sort(others, function(a, b)
		return a.d < b.d
	end)
	local function pillars(t: number)
		local broke = t >= BREAK
		for _, p in near do
			local n = p.i * 2 + (if p.s > 0 then 1 else 0)
			local base = O * CF(p.x, 0, p.z) * A(0, pi / 8 + n, 0)
			local tb = BREAK + 0.22 + 0.16 * h(n, 5) + 0.1 * p.i
			local s = t - tb
			foot.add(if s > 0 then base * CF(0, 3 * s, 0) * A(0.05 * s * hs(n, 1), 0, 0.06 * s * hs(n, 2)) else base, 1)
			for j = 0, 4 do
				local cf = base * CF(0, 40 + j * 90, 0) * A(0, j * 0.1, 0)
				local u = t - tb - 0.13 * ((j * 2 + n) % 5)
				if u > 0 then
					-- each course comes loose by itself: a jerk, then it floats on, turning
					local go = 1 - exp(-u * 3)
					local out = V(-p.s * (12 + 20 * h(n, j)) * go * (if j % 2 == 0 then 1 else -0.6), (10 + 24 * h(j, n + 2)) * u + 3 * go, (h(n + 4, j) - 0.5) * 50 * u)
					cf = cf * CF(0, 45, 0)
					cf = CF(out) * cf * A(0.55 * u * hs(n * 7 + j, 1), 0.3 * u * hs(n * 7 + j, 2), 0.5 * u * hs(n * 7 + j, 3)) * CF(0, -45, 0)
				end
				(if j < 2 then drum else upper).add(cf, 1, F.mix(STONE, rgb(40, 43, 56), j / 4)) -- (up there it gets dark: nobody sees where they end)
			end
			headP.add(base * CF(0, 490 + (if s > 0 then 14 * s * s else 0), 0), 1)
		end
		for i, q in others do
			if i > far.def.n then
				break -- (the nearest first: a weak computer has the fewer aisles)
			end
			local cf = O * CF(q.x, 0, q.z)
			local s = t - (BREAK + 0.3 + 0.5 * q.k)
			if s > 0 then
				-- (the far ones leave their rows: whole aisles slide past each other)
				local way = if floor(q.k * 97) % 2 == 0 then 1 else -1
				cf = cf * CF(0, way * 46 * s * s + 8 * s, 30 * way * s) * A(0.1 * s * hs(i, 1), 0, 0.16 * s * hs(i, 2))
			end
			far.add(cf, V(0.9 + 0.35 * q.k, 1, 0.9 + 0.35 * q.k), F.mix(DARK, rgb(44, 48, 62), q.k))
		end
		for i = 0, 6 do
			for _, s in { -1, 1 } do
				local u = max(0, t - BREAK - 0.5 - 0.07 * i)
				rib.add(O * CF(0, 330 + 24 * u, -32 - i * 70) * A(0, 0, s * 0.5 * u) * CF(s * 32 * u, 0, 0) * A(0, if s > 0 then 0 else pi, 0), if s > 0 then V(1.54, 1.2, 1.3) else V(0.01, 0.01, 0.01))
			end
		end
	end

	-- ═════ THE FLOOR ═════ rings of plates round the place where the Hunter stops, square flags beyond them
	local RATIO, N = kit.Shapes.RATIO, kit.Shapes.PLATES
	local RINGS = if low then 8 else 10
	local R1 = 5.2
	local plates = pile({ mesh = "plate", n = N * (RINGS + 1), mat = "Slate", color = rgb(76, 80, 94), fixed = true, cast = false })
	local split = {}
	for c = 1, Forms.CUTS do
		split[c] = pile({ mesh = "split" .. c, n = N * 8, mat = "Slate", color = rgb(86, 90, 104), fixed = true })
	end
	local flag = pile({ mesh = "flag", n = 90, mat = "Slate", color = rgb(68, 72, 86), fixed = true, cast = false })
	local flagCut = pile({ mesh = "flagCut", n = 62, mat = "Slate", color = rgb(74, 78, 92), fixed = true, cast = false })
	local EDGE_R = R1 * RATIO ^ RINGS
	local flags = {}
	local S = 48
	for ix = -5, 5 do
		for iz = -1, 9 do
			local x, z = ix * S, GZ + S / 2 - iz * S - 2
			table.insert(flags, { x = x, z = z, cut = (ix + iz) % 2 == 0, hole = x * x + z * z < (EDGE_R - S * 0.5) ^ 2, d = sqrt(x * x + z * z), i = #flags + 1 })
		end
	end
	local plate = {}
	for ring = 0, RINGS - 1 do
		local r = R1 * RATIO ^ ring
		for i = 1, N do
			local id = ring * N + i
			plate[id] = { a = (i - 0.5 + (ring % 2) * 0.5) * 2 * pi / N, r = r, ring = ring, go = BREAK + 0.012 * ring * ring ^ 0.4 + 0.05 * h(id, 1), id = id }
		end
	end
	local middle = pile({ shape = "cyl", n = 1, mat = "Slate", color = rgb(86, 90, 104), fixed = true })
	-- what a piece does when nothing weighs anything: a jolt, then it drifts up, turns, slows
	local function drift(u: number, id: number, r: number): (Vector3, CFrame)
		local go = 1 - exp(-u * 2.6)
		local up = (5 + 13 * h(id, 3)) * go + (3 + 9 * h(id, 4)) * u * 1.2
		local out = 0.1 + 0.16 * h(id, 5)
		return V(0, up * min(1.6, 0.6 + r / 40), 0) + V(hs(id, 6), 0, hs(id, 7)) * r * out * go, A(1.1 * u * hs(id, 8) + 0.3 * go * hs(id, 11), 0.5 * u * hs(id, 9), 1.1 * u * hs(id, 10) + 0.3 * go * hs(id, 12))
	end
	Q.drift = drift
	local function floorAt(t: number)
		local gone = E.into(F.span(15.3, 15.95, t))
		for _, q in flags do
			if not (q.hole and t >= BREAK) then
				local cf = O * CF(q.x, -0.12, q.z)
				local u = t - (BREAK + 0.2 + q.d / 330)
				if u > 0 then
					local d, turn = drift(u, q.i + 900, 60)
					cf = O * CF(V(q.x, -0.12, q.z) + d * 0.5) * turn
				end
				(if q.cut then flagCut else flag).add(cf, V(S, if u > 0 then 7 else 2, S))
			end
		end
		if t < BREAK then
			middle.add(O * CF(0, -0.5, 0) * A(0, 0, pi / 2), V(1, R1 * 2.02, R1 * 2.02))
		end
		for _, p in plate do
			local cf = O * A(0, p.a, 0)
			if t < p.go then
				plates.add(cf, V(p.r, min(16, p.r * 0.7), p.r))
			else
				local u = t - p.go
				local thick = min(1, 16 / p.r) * p.r
				for c = 1, Forms.CUTS do
					local m = Forms["cut" .. c]
					local id = p.id * 5 + c
					if p.ring >= 8 then
						-- (the outer ones stay whole: fewer, and larger than a man can see round)
						if c == 1 then
							local d, turn = drift(u, id, p.r)
							plates.add(O * CF(d * 0.7) * A(0, p.a, 0) * CF(0, 0, p.r * 1.18) * turn * CF(0, 0, -p.r * 1.18), V(p.r, thick, p.r), nil, gone)
						end
					else
						local d, turn = drift(u, id, p.r)
						local at = (O * CF(d) * A(0, p.a, 0) * CF(m * p.r)).Position
						split[c].add(CF(X.aside(at, 0.34 * p.r, F.span(0, 0.4, u))) * A(0, p.a, 0) * turn * CF(-m * p.r), V(p.r, thick, p.r), nil, gone)
					end
				end
			end
		end
	end

	-- ═════ THE CRACK ONE OF THEM DRIVES INTO THE FLOOR ═════ from under its blade past the Hunter's feet
	local seam = pile({ mesh = "shardLine", n = 40, mat = "Slate", color = rgb(10, 11, 15), fixed = true, cast = false })
	local wedge = pile({ mesh = "chip2", n = 58, mat = "Basalt", color = rgb(190, 186, 212), cast = false, fixed = true })
	local glow = pile({ mesh = "shardLine", n = 40, mat = "Neon", color = PALE, fixed = true, cast = false })
	local CRACK = {}
	do
		local from, to = V(-7, 0, -61), V(-38, 0, 17)
		local last = from
		for i = 1, 22 do
			local k = i / 22
			local p = from:Lerp(to, k) + V(0.93, 0, 0.37) * 6.5 * hs(i, 3) * (1 - 0.35 * k) + V(22, 0, 4) * sin(k * pi) ^ 1.2
			table.insert(CRACK, { a = last, b = p, on = X.DRIVE + 0.03 + 0.34 * k ^ 0.8, w = 2.6 * (1 - 0.6 * k) })
			last = p
			if i % 5 == 0 and i < 20 then
				local q = p + V(hs(i, 7), 0, hs(i, 8)).Unit * (9 + 8 * h(i, 9))
				table.insert(CRACK, { a = p, b = q, on = X.DRIVE + 0.1 + 0.34 * k ^ 0.8, w = 1.1 })
				table.insert(CRACK, { a = q, b = q + V(hs(i, 5), 0, hs(i, 6)).Unit * 8, on = X.DRIVE + 0.2 + 0.34 * k ^ 0.8, w = 0.7 })
			end
		end
	end
	Q.CRACK = CRACK
	local function crack(t: number)
		if t < X.DRIVE or t > BREAK + 0.1 then
			return
		end
		for i, q in CRACK do
			local s = E.out(F.span(q.on, q.on + 0.06, t))
			if s > 0 then
				local d = q.b - q.a
				local cf = O * CF((q.a + q.b) / 2 + V(0, 0.06, 0)) * CFrame.lookAt(V(0, 0, 0), d)
				seam.add(cf, V(q.w * s, 0.2, d.Magnitude * 1.12))
				local hot = F.hit(t - q.on, 0.3) + 0.25 * F.bump(7.1, 7.2, 7.95, 8.03, t) + 0.5 * X.pulse(t)
				glow.add(cf * CF(0, 0.06, 0), V(q.w * 0.24 * s, 0.16, d.Magnitude * 1.05), F.mix(rgb(14, 16, 22), PALE, hot), 0)
				-- the stone along it is thrown up, turns, falls back and stays
				for c = 1, 2 do
					local id = i * 4 + c
					local u = t - q.on
					local vy = 13 + 15 * h(id, 1)
					local life = 2 * vy / 64
					local x = V(-d.Z, 0, d.X).Unit * (if c == 1 then 1 else -1)
					local go = min(u, life)
					local size = (0.9 + 2.2 * h(id, 2)) * (0.5 + q.w * 0.3)
					local p = q.a:Lerp(q.b, h(id, 3)) + x * (q.w * 0.5 + go * (3 + 8 * h(id, 4))) + V(0, max(0, vy * go - 32 * go * go) + size * 0.2, 0)
					wedge.add(O * CF(p) * A(go * 6 * hs(id, 5), id, go * 7 * hs(id, 6)), size)
				end
			end
		end
	end

	-- ═════ LIGHT AND DUST ═════
	local shafts = {}
	local SHAFT = { { -34, -46, 22 }, { 40, -84, 30 }, { -8, -130, 18 }, { 56, -28, 15 }, { -66, -96, 26 }, { 22, -196, 34 }, { -40, -232, 24 }, { 70, -168, 20 }, { -90, -30, 20 }, { 0, -300, 46 } }
	for i = 1, if low then 6 else #SHAFT do
		shafts[i] = { kit:beam({ emission = 0.7, fade = 0.34 }), kit:beam({ emission = 0.7, fade = 0.34 }) }
	end
	local motes = kit:emitter({ tex = "star", color = rgb(226, 234, 250), size = { { 0, 0 }, { 0.3, 0.22 }, { 0.7, 0.22 }, { 1, 0 } }, clear = { { 0, 1 }, { 0.3, 0.35 }, { 0.7, 0.4 }, { 1, 1 } }, life = { 2.4, 4.5 }, speed = { 0.2, 1 }, spread = { 180, 180 }, accel = V(0.15, -0.18, 0), emission = 0.7, box = V(44, 20, 50) })
	local fog = kit:emitter({ tex = "smoke", color = rgb(150, 160, 182), size = { { 0, 4 }, { 0.4, 9 }, { 1, 14 } }, clear = { { 0, 1 }, { 0.25, 0.9 }, { 0.6, 0.94 }, { 1, 1 } }, life = { 1.4, 2.4 }, speed = { 6, 13 }, spread = { 10, 20 }, drag = 1, accel = V(0, -0.6, 0), spin = { -18, 18 }, emission = 0.12, box = V(30, 2, 4) })
	local sift = kit:emitter({ tex = "smoke", color = rgb(150, 154, 168), size = { { 0, 0.8 }, { 0.5, 3 }, { 1, 5 } }, clear = { { 0, 0.72 }, { 0.4, 0.84 }, { 1, 1 } }, life = { 1.6, 2.6 }, speed = { 2, 5 }, spread = { 6, 6 }, accel = V(0, -20, 0), drag = 0.8, spin = { -40, 40 }, emission = 0.08, box = V(80, 2, 4) })
	local grit = pile({ mesh = "chip1", n = 72, mat = "Basalt", color = rgb(190, 186, 212), cast = false })
	-- what hangs in the air before anything has happened: stones that don't fall
	local hang = {}
	for n = 1, 4 do
		hang[n] = pile({ mesh = "chip" .. n, n = if low then 11 else 24, mat = "Basalt", color = rgb(170, 166, 196), cast = false, fixed = true })
	end
	local HANG = {}
	for i = 1, if low then 44 else 96 do
		local z = 4 - 330 * h(i, 1) ^ 1.1
		local near = z > -40
		HANG[i] = { p = V((if near then 24 else 14) * (if h(i, 2) > 0.5 then 1 else -1) + 62 * hs(i, 3), 11 + 105 * h(i, 4) ^ 1.3, z), s = 1.2 + 5.5 * h(i, 5) ^ 2.5, w = hv(i) }
	end
	local function air(t: number)
		local lit = F.bump(3.2, 4.6, 7.93, 8.0, t)
		for i, b in shafts do
			local q = SHAFT[i]
			local k = lit * (0.8 + 0.2 * sin(t * 0.7 + i * 2))
			if k > 0.01 then
				local top, foot2 = O * V(q[1] + 88, 420, q[2] - 66), O * V(q[1] - 14, -60, q[2] + 10)
				b[1]:set(top, foot2, V(0, 0, 0), V(0, 0, 0), q[3] * 0.35, q[3], rgb(206, 218, 244), 1 - 0.11 * k)
				b[2]:set(top, foot2, V(0, 0, 0), V(0, 0, 0), q[3] * 0.14, q[3] * 0.45, rgb(226, 234, 250), 1 - 0.15 * k)
			else
				b[1]:off()
				b[2]:off()
			end
		end
		local P = X.P
		motes.at = CF(P + V(0, 7, -14))
		motes.rate = if t < 16 then 26 * F.bump(3.6, 4.6, 15, 15.6, t) else 0
		fog.at = O * CF(0, 1.4, GZ - 2) * A(rad(84), 0, 0)
		fog.def.box = V(8 + 84 * open(t), 2, 4)
		fog.rate = 34 * F.bump(2.55, 3.0, 4.5, 5.6, t)
		sift.at = O * CF(0, 120, GZ + 9) * A(pi, 0, 0)
		sift.rate = 16 * F.bump(0, 0.1, 2.2, 3, t) + (if t > 2.5 and t < 3.2 then 20 else 0)
		-- grit that falls from high up while the locks turn
		if t < 4.6 then
			for i = 1, 60 do
				local u = t - (0.1 + 3.4 * h(i, 1))
				if u > 0 and u < 2.4 then
					local y = 150 * (0.35 + 0.65 * h(i, 2)) - 45 * u * u
					if y > 0 then
						grit.add(O * CF(56 * hs(i, 3), y, GZ + 9 + 13 * h(i, 4)) * A(u * 5 * hs(i, 5), i, u * 6 * hs(i, 6)), 0.3 + 0.9 * h(i, 7) ^ 2)
					end
				end
			end
		end
		if t > 2.7 then
			for i, q in HANG do
				local p = q.p + V(0, 0.8 * sin(t * 0.5 + i), 0)
				if t > BREAK then
					p += V(0, (16 + 20 * h(i, 9)) * (t - BREAK), 0)
				end
				hang[(i - 1) % 4 + 1].add(CF(X.aside(O * p, q.s, 1)) * CFrame.fromAxisAngle(q.w, i + t * 0.12 + 0.8 * max(0, t - BREAK)), q.s)
			end
		end
	end

	function Q.at(t: number)
		Q.open = open(t)
		if t < GONE then
			if t < 15.3 then -- (then he is under it, and looks down)
				gate(t)
				pillars(t)
				crack(t)
			end
			floorAt(t)
		end
		air(t)
	end
	return Q
end
return Hall
