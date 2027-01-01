--!native
--!optimize 2
--[[
	THE CATHEDRAL (film "system", 0 to 16 s): the gate, the nave, hundreds of pillars, the floor that breaks, the shafts
	of light and the dust in them. It stands X.HALL over the plate beneath. The Hunter comes in from +Z and stops over 0.
		Hall.new(X) -> h     h.at(t), h.leaf(side, t) -> CFrame of a door leaf, h.POSTS (where the watchers stand)
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, floor, rad, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.floor, math.rad, math.exp, math.sqrt
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv

local Hall = {}
Hall.GATE = 26 -- (z of the doors)
-- the watchers: { x, z, kind (Cast.STATUES), how it stands, when its eyes light }
Hall.POSTS = {
	{ -64, -2, 1, "halberd", 5.35 }, { 64, -2, 2, "spear", 5.5 },
	{ 62, -62, 3, "blade", 5.75 }, { -62, -62, 4, "maul", 5.9 },
	{ -62, -120, 5, "shield", 6.05 }, { 62, -120, 6, "kneel", 6.2 },
	{ 62, -178, 1, "maul", 6.35 }, { -62, -178, 7, "blade", 6.45 },
	{ -62, -236, 2, "kneel", 6.6 }, { 62, -236, 8, "halberd", 6.7 },
	{ 62, -294, 4, "shield", 6.8 }, { -62, -294, 3, "spear", 6.9 },
	{ -210, -90, 7, "halberd", 7.0 }, { 210, -150, 5, "blade", 7.05 }, { -210, -210, 6, "spear", 7.1 }, { 210, -30, 8, "maul", 7.15 },
}

function Hall.new(X: any): any
	local kit, pile, low = X.kit, X.pile, X.low
	local Forms = X.Forms
	local O = X.HALL -- (a point of the hall -> a point of the stage)
	local Q: any = {}
	local STONE, DARK, EDGE = rgb(58, 62, 74), rgb(38, 41, 50), rgb(92, 97, 112)
	local PALE = X.PALE
	local GZ = Hall.GATE
	local BREAK, GONE = X.BREAK, X.LAND

	-- ═════ THE GATE ═════
	local leaf = { pile({ mesh = "leafL", n = 1, mat = "Slate", color = rgb(74, 79, 94), fixed = true }), pile({ mesh = "leafR", n = 1, mat = "Slate", color = rgb(74, 79, 94), fixed = true }) }
	local jamb = pile({ mesh = "jamb", n = 2, mat = "Slate", color = STONE, fixed = true })
	local lintel = pile({ mesh = "lintel", n = 1, mat = "Slate", color = STONE, fixed = true })
	local wall = pile({ mesh = "wall", n = 34, mat = "Slate", color = DARK, fixed = true, cast = false })
	local wheel = pile({ mesh = "wheel", n = 18, mat = "Slate", color = rgb(96, 101, 116), fixed = true })
	local dial = pile({ mesh = "dial", n = 8, mat = "Slate", color = rgb(104, 109, 124), fixed = true })
	local bossP = pile({ mesh = "boss", n = 12, mat = "Slate", color = rgb(112, 117, 132), fixed = true })
	local glyph = {}
	for g = 1, Forms.GLYPHS do
		glyph[g] = pile({ mesh = "glyph" .. g, n = 20, mat = "Neon", color = PALE, cast = false, fixed = true })
	end
	Q.glyph = glyph
	local open = F.at({ { 2.5, 0 }, { 2.75, 0.02 }, { 3.2, 0.1 }, { 4.6, 0.86 }, { 5.0, 0.93 }, { 5.6, 0.95 }, { 6.1, 0.94 }, { 7.15, 0.06 }, { 7.3, 0 } })
	-- (the leaves turn into the hall about their outer edges; before that they jump apart by a hand's breadth)
	function Q.leaf(s: number, t: number): CFrame
		local k = open(t)
		local jolt = 0.5 * F.bump(2.5, 2.56, 2.9, 3.4, t) + 0.25 * F.hit(t - 7.3, 0.07)
		return O * CF(s * (44 + jolt), 0, GZ) * A(0, s * k * rad(96), 0)
	end
	-- its wheels: { leaf or 0, x, y, radius, from when, how fast }
	local WHEELS = {
		{ -1, 22, 33, 15, 0.1, 1 }, { 1, 22, 33, 15, 0.16, -1 }, { -1, 33, 82, 9, 0.35, -1.7 }, { 1, 33, 82, 9, 0.42, 1.7 }, { -1, 14, 88, 11, 0.5, 1.3 }, { 1, 14, 88, 11, 0.55, -1.3 },
		{ -1, 22, 138, 17, 0.75, -0.9 }, { 1, 22, 138, 17, 0.8, 0.9 }, { -1, 30, 188, 10, 1.05, 1.5 }, { 1, 30, 188, 10, 1.1, -1.5 }, { -1, 15, 236, 12, 1.35, 1.1 }, { 1, 15, 236, 12, 1.4, -1.1 },
	}
	-- its signs, from the floor up: each lights when the climb comes by
	local SIGNS = {}
	do
		local n = 0
		local function sign(s: number, x: number, y: number, size: number, z: number)
			n += 1
			SIGNS[n] = { s = s, x = x, y = y, size = size, z = z, g = (n * 7) % Forms.GLYPHS + 1, on = 0.12 + 2.15 * (y / 350) ^ 0.78 + 0.1 * h(n, 2) }
		end
		for row = 0, 16 do -- up the two sides of the frame
			local y = 9 + row * 16.2
			sign(-2, 54, y, 7.4, 20)
			sign(2, 54, y, 7.4, 20)
			if row % 2 == 0 then
				sign(-2, 72, y + 8, 5.4, 11.6)
				sign(2, 72, y + 8, 5.4, 11.6)
			end
		end
		for i = 0, 10 do -- round the arch over it
			local a = pi * (i / 10)
			local k = 1 + 0.34 * sin(a) ^ 3
			sign(0, cos(a) * 50, 262 + sin(a) * 50 * k, 7.2, 19.2)
		end
		for row = 0, 11 do -- up the edges where the leaves meet
			sign(-1, 39.2, 13 + row * 20.6, 5, 7)
			sign(1, 39.2, 13 + row * 20.6, 5, 7)
		end
		for i = 0, 5 do -- the lowest ones, along the sill
			sign(if i < 3 then -1 else 1, 8 + (i % 3) * 13, 3.6, 4.2, 5.6)
		end
	end
	Q.signs = SIGNS
	local function gate(t: number)
		if t > 8.05 and t < X.BACK then
			return -- (in the dark nobody sees that it isn't there: the camera stands where it was)
		end
		if t > 15.7 then
			return
		end
		local tone = 1
		for i, s in { -1, 1 } do
			leaf[i].add(Q.leaf(s, t) * CF(0, 0, 0), 1)
			jamb.add(O * CF(s * 45, 0, GZ) * (if s > 0 then CF() else A(0, pi, 0) * CF(0, 0, 0)), V(1, 1, 1))
		end
		lintel.add(O * CF(0, 262, GZ), 1)
		-- the round window over the doors: a great wheel in front of blocks
		local w = t * 0.35
		dial.add(O * CF(0, 292, GZ - 1) * A(0, 0, w), V(40, 40, 60))
		wheel.add(O * CF(0, 292, GZ + 1) * A(0, 0, -w * 1.6), V(27, 27, 50))
		bossP.add(O * CF(0, 292, GZ + 3) * A(0, 0, w * 2), V(9, 9, 14))
		for i = 1, #WHEELS do
			local q = WHEELS[i]
			local run = max(0, min(t, 2.75) - q[5])
			-- (each turns in steps, as a lock does: a start, a click, a start)
			local steps = floor(run / 0.34)
			local turn = (steps + E.io5(clamp((run % 0.34) / 0.22, 0, 1))) * 0.42 * q[6]
			local x = if q[1] < 0 then q[2] else -q[2]
			local cf = Q.leaf(q[1], t) * CF(x, q[3], 5.4) * A(0, 0, turn)
			wheel.add(cf, V(q[4], q[4], 26))
			if q[4] > 10 then
				bossP.add(cf * CF(0, 0, 1.4) * A(0, 0, -2 * turn), V(q[4] * 0.34, q[4] * 0.34, 9))
			end
		end
		-- the lock in the middle: two halves of a ring that draw apart
		local pull = E.io5(F.span(2.05, 2.5, t))
		for _, s in { -1, 1 } do
			local x = if s < 0 then 44 else -44
			for k = 0, 1 do
				X.bow(1, Q.leaf(s, t) * CF(x + s * -3.5 * pull * -1, 130, 6.5) * A(0, 0, (if s < 0 then pi else 0) + (k - 0.5) * 1.35 + t * 0.0), V(19, 19, 40), rgb(112, 117, 132), 0.8 * F.bump(1.1, 1.5, 7, 8, t))
			end
		end
		-- the wall it is set into, and the one over it
		for _, s in { -1, 1 } do
			for row = 0, 4 do
				for c = 0, (if row < 4 then 1 else 1) do
					wall.add(O * CF(s * (178 + c * 120), row * 100, GZ - 4) * A(0, if (row + c) % 2 == 0 then pi else 0, 0), V(1, 1, 1))
				end
			end
		end
		for row = 0, 1 do
			for c = -1, 1 do
				wall.add(O * CF(c * 120, 345 + row * 100, GZ - 4) * A(0, if (row + c) % 2 == 0 then pi else 0, 0), V(1, 1, 1))
			end
		end
		-- the signs
		local out = F.bump(-1, 0, 7.9, 8.02, t)
		for _, q in SIGNS do
			local lit = E.out(F.span(q.on, q.on + 0.16, t))
			local flash = F.hit(t - q.on, 0.22)
			local base = if abs(q.s) == 1 then Q.leaf(q.s, t) else O * CF(0, 0, GZ)
			local x = if q.s == -2 then -q.x elseif q.s == 1 then -q.x else q.x
			local calm = 0.5 + 0.12 * sin(t * 1.7 + q.y * 0.3)
			local k = lit * (calm + 0.75 * flash) * out * (if t > 11 then 0 else 1)
			glyph[q.g].add(base * CF(x, q.y, q.z + 0.3), V(q.size, q.size, q.size * 1.6), F.mix(rgb(20, 22, 28), if flash > 0.3 then X.WHITE else X.BLUE, k), 0)
		end
		return tone
	end

	-- ═════ THE PILLARS ═════
	local foot = pile({ mesh = "pillarFoot", n = 14, mat = "Slate", color = STONE, fixed = true })
	local drum = pile({ mesh = "pillarDrum", n = 14 * 5, mat = "Slate", color = STONE, fixed = true })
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
				drum.add(cf, 1)
			end
			headP.add(base * CF(0, 490 + (if s > 0 then 14 * s * s else 0), 0), 1)
		end
		for i, q in others do
			local cf = O * CF(q.x, 0, q.z)
			local s = t - (BREAK + 0.3 + 0.5 * q.k)
			if s > 0 then
				-- (the far ones leave their rows: whole aisles slide past each other)
				local way = if floor(q.k * 97) % 2 == 0 then 1 else -1
				cf = cf * CF(0, way * 46 * s * s + 8 * s, 30 * way * s) * A(0.1 * s * hs(i, 1), 0, 0.16 * s * hs(i, 2))
			end
			far.add(cf, V(0.9 + 0.35 * q.k, 1, 0.9 + 0.35 * q.k), F.mix(DARK, rgb(28, 30, 40), q.k))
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
	local plates = pile({ mesh = "plate", n = N * (RINGS + 1), mat = "Slate", color = rgb(84, 88, 102), fixed = true, cast = false })
	local split = {}
	for c = 1, Forms.CUTS do
		split[c] = pile({ mesh = "split" .. c, n = N * 8, mat = "Slate", color = rgb(92, 96, 110), fixed = true })
	end
	local flag = pile({ mesh = "flag", n = 90, mat = "Slate", color = rgb(70, 74, 86), fixed = true, cast = false })
	local flagCut = pile({ mesh = "flagCut", n = 60, mat = "Slate", color = rgb(78, 82, 95), fixed = true, cast = false })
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
	local middle = pile({ shape = "cyl", n = 1, mat = "Slate", color = rgb(92, 96, 110), fixed = true })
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
						split[c].add(O * CF(d) * A(0, p.a, 0) * CF(m * p.r) * turn * CF(-m * p.r), V(p.r, thick, p.r), nil, gone)
					end
				end
			end
		end
	end

	-- ═════ THE CRACK ONE OF THEM DRIVES INTO THE FLOOR ═════ from under its blade past the Hunter's feet
	local seam = pile({ mesh = "shardLine", n = 40, mat = "Slate", color = rgb(10, 11, 15), fixed = true, cast = false })
	local wedge = pile({ mesh = "chip2", n = 46, mat = "Slate", color = rgb(96, 100, 114), cast = false })
	local glow = pile({ mesh = "shardLine", n = 40, mat = "Neon", color = PALE, fixed = true, cast = false })
	local CRACK = {}
	do
		local from, to = V(30, 0, -56), V(-44, 0, 15)
		local last = from
		for i = 1, 22 do
			local k = i / 22
			local p = from:Lerp(to, k) + V(0.69, 0, 0.72) * 6.5 * hs(i, 3) * (1 - 0.35 * k) + V(7, 0, 0) * sin(k * pi)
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
		shafts[i] = { kit:beam({ emission = 0.75, fade = 0.12 }), kit:beam({ emission = 0.75, fade = 0.12 }) }
	end
	local motes = kit:emitter({ tex = "star", color = rgb(226, 234, 250), size = { { 0, 0 }, { 0.3, 0.22 }, { 0.7, 0.22 }, { 1, 0 } }, clear = { { 0, 1 }, { 0.3, 0.35 }, { 0.7, 0.4 }, { 1, 1 } }, life = { 2.4, 4.5 }, speed = { 0.2, 1 }, spread = { 180, 180 }, accel = V(0.15, -0.18, 0), emission = 0.7, box = V(44, 20, 50) })
	local fog = kit:emitter({ tex = "smoke", color = rgb(150, 160, 182), size = { { 0, 5 }, { 0.4, 13 }, { 1, 20 } }, clear = { { 0, 1 }, { 0.25, 0.82 }, { 0.6, 0.88 }, { 1, 1 } }, life = { 1.6, 2.8 }, speed = { 12, 24 }, spread = { 12, 20 }, drag = 1, accel = V(0, -0.6, 0), spin = { -18, 18 }, emission = 0.12, box = V(30, 2, 4) })
	local sift = kit:emitter({ tex = "smoke", color = rgb(150, 154, 168), size = { { 0, 0.8 }, { 0.5, 3 }, { 1, 5 } }, clear = { { 0, 0.72 }, { 0.4, 0.84 }, { 1, 1 } }, life = { 1.6, 2.6 }, speed = { 2, 5 }, spread = { 6, 6 }, accel = V(0, -20, 0), drag = 0.8, spin = { -40, 40 }, emission = 0.08, box = V(80, 2, 4) })
	local grit = pile({ mesh = "chip1", n = 60, mat = "Slate", color = rgb(110, 114, 128), cast = false })
	-- what hangs in the air before anything has happened: stones that don't fall
	local hang = {}
	for n = 1, 4 do
		hang[n] = pile({ mesh = "chip" .. n, n = 26, mat = "Slate", color = rgb(70, 74, 88), cast = false })
	end
	local HANG = {}
	for i = 1, 96 do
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
				local top, foot2 = O * V(q[1] + 74, 430, q[2] - 40), O * V(q[1], 0, q[2])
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
		fog.def.box = V(14 + 64 * open(t), 2, 4)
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
				hang[(i - 1) % 4 + 1].add(O * CF(p) * CFrame.fromAxisAngle(q.w, i + t * 0.12 + 0.8 * max(0, t - BREAK)), q.s)
			end
		end
	end

	function Q.at(t: number)
		Q.open = open(t)
		if t < GONE then
			gate(t)
			pillars(t)
			floorAt(t)
			crack(t)
		end
		air(t)
	end
	return Q
end
return Hall
