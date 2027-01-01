--!native
--!optimize 2
--[[
	WHAT LIES BEHIND THE TEAR (client/Films/Bridge/Beyond): pieces of other worlds, bent round the tunnel one flies through,
	and what lives between them. Worked out here on the player's own device; no ids, nothing uploaded. All own designs.
		beBones      a desert of pale sand with the ribs and the skull of something enormous
		beFrost      a forest under snow (it hangs head down)
		beHold       a citadel, broken
		beVeil       the mist they hang in: dark round the edge, light far ahead
		beArch, beShaft     ruins that come flying past
		beBolt       lightning, 1 long
		beStreak     a line of light, 1 long
		beWhale, beAntler, beStrider     three that are only seen for a blink, dark before the light
	A landscape is a piece of the tunnel's wall: the tunnel runs along Z about 0, the ground is Forms.R from its middle, at
	the foot (-Y), and what stands on it points inward.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, sqrt, floor, clamp, rad = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp, math.rad
local h, hs, mix, fbm = F.h, F.hs, F.mix, F.fbm

local Forms: any = { R = 104, LONG = 250 }
local R, LONG = Forms.R, Forms.LONG
local WHITE = C3(1, 1, 1)
local done: any = setmetatable({}, { __mode = "k" })

function Forms.shapes(Shapes: any)
	if done[Shapes] then
		return
	end
	done[Shapes] = true
	local T = Shapes.tools
	local new, vert, tri, quad, tube, join = T.new, T.vert, T.tri, T.quad, T.tube, T.join
	local add = Shapes.add
	local Y = V(0, 1, 0)
	local function dim(c: Color3, k: number): Color3
		return C3(clamp(c.R * k, 0, 1), clamp(c.G * k, 0, 1), clamp(c.B * k, 0, 1))
	end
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
	-- a place on the wall: u = how far round it (in studs, 0 = the middle), z along it, y over the ground
	local function onWall(u: number, z: number, y: number): CFrame
		local a = u / R
		return A(0, 0, a) * CF(0, -R + y, z)
	end
	-- the ground itself: `high(u, z)`, `tint(u, z, y)`; its edge is torn, its underside hangs in rags of rock
	local function ground(m: any, wide: number, nu: number, nz: number, high: (number, number) -> number, tint: (number, number, number) -> Color3, rock: Color3)
		local top, low = {}, {}
		for i = 0, nu do
			top[i], low[i] = {}, {}
			for j = 0, nz do
				local z = (j / nz - 0.5) * LONG
				local u = (i / nu - 0.5) * wide
				local edge = (i == 0 or i == nu or j == 0 or j == nz)
				if i == 0 or i == nu then
					u += hs(j, i + 3) * 9
				end
				if j == 0 or j == nz then
					z += hs(i, j + 5) * 16
				end
				local y = high(u, z) * (if edge then 0.4 else 1)
				top[i][j] = vert(m, onWall(u, z, y).Position, tint(u, z, y))
				local rim = min(min(i, nu - i) / (nu * 0.3), min(j, nz - j) / (nz * 0.3), 1)
				low[i][j] = onWall(u * 0.94, z * 0.97, -4 - 24 * rim * (0.5 + 0.8 * h(i * 3, j))).Position
			end
		end
		for i = 0, nu - 1 do
			for j = 0, nz - 1 do
				quad(m, top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j])
			end
		end
		-- its broken sides and its belly, coarser
		local function rag(a: Vector3, b: Vector3, c: Vector3, d: Vector3, k: number)
			local mid = (a + b + c + d) / 4
			face(m, { a, b, c, d }, dim(rock, k), V(mid.X, mid.Y, 0))
		end
		for j = 0, nz - 1 do
			for _, i in { 0, nu } do
				rag(m.v[top[i][j]], m.v[top[i][j + 1]], low[i][j + 1], low[i][j], 0.8 + 0.4 * h(j, i))
			end
		end
		for i = 0, nu - 1 do
			for _, j in { 0, nz } do
				local a, b, c, d = m.v[top[i][j]], m.v[top[i + 1][j]], low[i + 1][j], low[i][j]
				face(m, { a, b, c, d }, dim(rock, 0.8 + 0.4 * h(i, j)), V(0, 0, if j == 0 then -1 else 1))
			end
		end
		for i = 0, nu - 2, 2 do
			for j = 0, nz - 2, 2 do
				rag(low[i][j], low[i][j + 2], low[i + 2][j + 2], low[i + 2][j], 0.5 + 0.3 * h(i, j))
			end
		end
	end
	-- a tapering ring of stone: foot, head, how many sides; its head may be broken
	local function drum(m: any, cf: CFrame, r0: number, r1: number, tall: number, n: number, c: Color3, torn: number?, lid: boolean?)
		local head = {}
		for k = 1, n do
			local a, b = (k - 1) / n * 2 * pi, k / n * 2 * pi
			local ta, tb = tall * (1 - (torn or 0) * h(k, n)), tall * (1 - (torn or 0) * h(k % n + 1, n))
			local p = { V(cos(a) * r0, 0, sin(a) * r0), V(cos(b) * r0, 0, sin(b) * r0), V(cos(b) * r1, tb, sin(b) * r1), V(cos(a) * r1, ta, sin(a) * r1) }
			local s = 0.78 + 0.3 * h(k, 3)
			for i, q in p do
				p[i] = cf * q
			end
			head[k] = p[4]
			face(m, p, { dim(c, s * 0.72), dim(c, s * 0.72), dim(c, s * 1.08), dim(c, s * 1.08) }, cf:VectorToWorldSpace(V(cos((a + b) / 2), 0.1, sin((a + b) / 2))))
		end
		if lid then
			face(m, head, dim(c, 0.5), cf.UpVector)
		end
	end
	local function cone(m: any, cf: CFrame, r: number, tall: number, n: number, c: Color3, c2: Color3)
		for k = 1, n do
			local a, b = (k - 1) / n * 2 * pi, k / n * 2 * pi
			local mid = (a + b) / 2
			local ra, rb = r * (0.84 + 0.3 * h(k, n)), r * (0.84 + 0.3 * h(k % n + 1, n))
			local s = 0.84 + 0.24 * h(k, 9)
			face(m, { cf * V(cos(a) * ra, 0, sin(a) * ra), cf * V(cos(b) * rb, 0, sin(b) * rb), cf * V(0, tall, 0) }, { dim(c, s), dim(c, s), c2 }, cf:VectorToWorldSpace(V(cos(mid), 0.4, sin(mid))))
		end
	end
	local function block(m: any, cf: CFrame, s: Vector3, c: Color3)
		local a = s / 2
		for _, q in { { V(1, 0, 0), V(0, 1, 0), V(0, 0, 1), 0.9 }, { V(0, 1, 0), V(1, 0, 0), V(0, 0, 1), 1.12 }, { V(0, 0, 1), V(1, 0, 0), V(0, 1, 0), 0.8 } } do
			for e = -1, 1, 2 do
				if not (q[1].Y == 1 and e < 0) then
					local n, u, w = q[1] * e, q[2], q[3]
					local o = n * a
					local du, dw = u * a, w * a
					face(m, { cf * (o - du - dw), cf * (o + du - dw), cf * (o + du + dw), cf * (o - du + dw) }, dim(c, q[4]), cf:VectorToWorldSpace(n))
				end
			end
		end
	end

	-- ══ THE DESERT OF BONES ════════════════════════════════════════════
	add("beBones", function()
		local m = new()
		local sand, shade, bone = rgb(214, 182, 176), rgb(138, 112, 146), rgb(246, 236, 222)
		local function high(u: number, z: number): number
			local w = u * 0.8 + z * 0.55 + 12 * sin(z * 0.03)
			local d = (w / 46) % 1
			return 5 + 15 * (if d < 0.7 then (d / 0.7) ^ 1.6 else 1 - (d - 0.7) / 0.3) + 7 * fbm(u * 0.012, z * 0.012, 2)
		end
		ground(m, 176, 20, 26, high, function(u, z, y)
			return mix(shade, sand, clamp((y - 3) / 17, 0, 1))
		end, rgb(138, 114, 146))
		-- a spine that runs along it, and the ribs that arch over it
		for i = 0, 7 do
			local z = -84 + i * 21
			local big = sin((i + 1.4) / 9.4 * pi)
			local y = high(4, z)
			for e = -1, 1, 2 do
				local path = {}
				for k = 0, 7 do
					local a = k / 7 * 2.35
					table.insert(path, { onWall(4 + e * (3 + 34 * big * sin(a)), z + 7 * sin(a * 0.8) + 2 * hs(i, e), y - 4 + 31 * big * (1 - cos(a))).Position, 2.9 * big * (1 - 0.72 * (k / 7) ^ 1.5) })
				end
				if not (i == 3 and e > 0) then
					tube(m, path, 5, function(k: number)
						return dim(bone, 0.72 + 0.34 * k)
					end)
				end
			end
			block(m, onWall(4, z, y + 1) * A(0.1, 0.1 * hs(i, 4), 0.1), V(9, 7, 9) * (0.6 + 0.5 * big), bone)
			cone(m, onWall(4, z, y + 3), 2.4, 9 * big + 3, 4, bone, bone)
		end
		-- the skull: a long brow, two hollows, a jaw dropped open, horns swept back
		local o = onWall(2, 106, high(2, 106) + 9) * A(-0.3, 0.35, 0.1)
		local S = { { -17, 9, 8 }, { -8, 15, 13 }, { 3, 15.5, 13.5 }, { 13, 11, 9 }, { 24, 7.4, 6 }, { 33, 4.6, 4 } }
		local last: any = nil
		for _, q in S do
			local ringV = {}
			for k = 0, 7 do
				local a = k / 8 * 2 * pi
				ringV[k + 1] = o * V(cos(a) * q[2], max(-0.35, sin(a)) * q[3] + 3, q[1])
			end
			if last then
				for k = 1, 8 do
					local j = k % 8 + 1
					face(m, { last[k], last[j], ringV[j], ringV[k] }, dim(bone, 0.8 + 0.25 * h(k, floor(q[1]))), (last[k] + last[j]) / 2 - o * V(0, 2, q[1]))
				end
			end
			last = ringV
		end
		face(m, last, dim(bone, 0.7), o:VectorToWorldSpace(V(0, 0, 1)))
		for e = -1, 1, 2 do
			local p = o * CF(e * 11.2, 9.5, 8)
			local eye = {}
			for k = 1, 7 do
				local a = k / 7 * 2 * pi
				eye[k] = p * V(e * (1.6 - 0.5 * cos(a)), sin(a) * 4, cos(a) * 5.4)
			end
			face(m, eye, rgb(34, 22, 44), o:VectorToWorldSpace(V(e, 0.5, 0)))
			tube(m, { { o * V(e * 11, 12, -4), 4 }, { o * V(e * 21, 21, -15), 3.2 }, { o * V(e * 25, 32, -32), 2 }, { o * V(e * 19, 41, -46), 0.5 } }, 5, bone)
			tube(m, { { o * V(e * 9, -3, 4), 2.4 }, { o * V(e * 7, -8, 20), 2 }, { o * V(e * 2, -7, 33), 1.2 } }, 4, dim(bone, 0.85))
			for k = 0, 4 do
				cone(m, o * CF(e * (7.4 - k * 0.8), 0.5, 15 + k * 4) * A(pi, 0, 0), 1.3, 5.4 - k * 0.5, 4, bone, bone)
			end
		end
		for i = 1, 12 do -- (what else lies about)
			local u, z = hs(i, 61) * 78, hs(i, 62) * 112
			cone(m, onWall(u, z, high(u, z) - 2) * A(hs(i, 63) * 0.7, 0, hs(i, 64) * 0.7), 2 + 2 * h(i, 65), 10 + 22 * h(i, 66) ^ 2, 5, dim(bone, 0.8), bone)
		end
		return m
	end)

	-- ══ THE FOREST UNDER SNOW ══════════════════════════════════════════
	add("beFrost", function()
		local m = new()
		local snow, blue, fir, ice = rgb(232, 242, 255), rgb(132, 158, 212), rgb(56, 92, 116), rgb(168, 226, 250)
		local function high(u: number, z: number): number
			local river = 1 - math.exp(-((u - 26 * sin(z * 0.022)) / 15) ^ 2)
			return 2 + river * (9 + 15 * max(-0.3, fbm(u * 0.016, z * 0.014, 8)))
		end
		ground(m, 172, 18, 22, high, function(_, _, y)
			return if y < 4.5 then ice else mix(blue, snow, clamp((y - 4) / 12, 0, 1))
		end, rgb(104, 116, 164))
		local n = 0
		for i = 1, 130 do
			local u, z = hs(i, 41) * 80, hs(i, 42) * 116
			local y = high(u, z)
			if y > 7 and n < 56 then
				n += 1
				local s = 0.7 + 0.95 * h(i, 43) ^ 1.5
				local cf = onWall(u, z, y - 1) * A(0.07 * hs(i, 44), h(i, 45) * 6, 0.07 * hs(i, 46))
				tube(m, { { cf.Position, 1.1 * s }, { cf * V(0, 7 * s, 0), 0.8 * s } }, 3, rgb(70, 60, 76))
				for k = 0, 2 do
					cone(m, cf * CF(0, (4 + k * 7.4) * s, 0) * A(0, k, 0), (8.4 - k * 2.2) * s, (12.5 - k) * s, 6, dim(fir, 0.8 + 0.1 * k), mix(fir, snow, 0.9))
				end
			end
		end
		for i = 1, 13 do -- (spears of ice out of the river's banks)
			local z = -110 + i * 17 + 4 * hs(i, 51)
			local u = 26 * sin(z * 0.022) + (if i % 2 == 0 then 15 else -15)
			for k = 0, 2 do
				cone(m, onWall(u + 3 * hs(i, k), z + 3 * hs(i, k + 5), 2) * A(0.5 * hs(i, k + 8), 0, 0.5 * hs(i, k + 11)), 1.6 + 1.4 * h(i, k), 11 + 20 * h(i, k + 3), 5, blue, rgb(240, 252, 255))
			end
		end
		return m
	end)

	-- ══ THE BROKEN CITADEL ═════════════════════════════════════════════
	add("beHold", function()
		local m = new()
		local stone, dark, roof, lit = rgb(226, 212, 226), rgb(138, 122, 160), rgb(142, 104, 186), rgb(255, 212, 146)
		local function high(u: number, z: number): number
			local d = sqrt((u / 74) ^ 2 + (z / 104) ^ 2)
			return 4 + 24 * (floor(clamp(1.15 - d, 0, 0.99) * 3.2) / 3) + 3 * fbm(u * 0.04, z * 0.04, 4)
		end
		ground(m, 170, 20, 24, high, function(u, z, y)
			-- (streets between what stood there: dark lanes, pale heaps)
			local lane = min(abs((u + 6) % 26 - 13), abs((z + 9) % 34 - 17)) / 6
			return dim(mix(dark, rgb(184, 168, 192), clamp(y / 30, 0, 1)), (0.66 + 0.34 * clamp(lane, 0, 1)) * (0.86 + 0.3 * h(floor(u), floor(z))))
		end, rgb(112, 98, 138))
		local function windows(cf: CFrame, r: number, tall: number, seed: number)
			for k = 1, 5 do
				if h(seed, k) > 0.35 then
					local a = h(seed, k + 8) * 2 * pi
					local o = cf * A(0, -a, 0) * CF(r + 0.25, tall * (0.35 + 0.5 * h(seed, k + 15)), 0)
					face(m, { o * V(0, -1.9, -0.8), o * V(0, -1.9, 0.8), o * V(0, 1.2, 0.8), o * V(0, 2.1, 0), o * V(0, 1.2, -0.8) }, lit, o.RightVector)
				end
			end
		end
		-- towers: { u, z, width, height, broken, roofed } (none as high as the middle of the tunnel: he flies there)
		for i, q in { { 0, 4, 9.5, 36, 0, true }, { -18, -14, 7, 46, 0.35, false }, { 17, -18, 6.4, 34, 0, true }, { 20, 22, 7.6, 38, 0.5, false }, { -21, 25, 6, 38, 0, true }, { -46, -44, 6.4, 34, 0.45, false }, { 44, -50, 6, 38, 0, true }, { 48, 40, 6.8, 30, 0.6, false }, { -48, 52, 6, 36, 0, true }, { -4, -62, 7.4, 32, 0.3, false }, { 6, 74, 7, 36, 0, true } } do
			local y = high(q[1], q[2])
			local cf = onWall(q[1], q[2], y - 3) * A(0.05 * hs(i, 3), h(i, 4) * 3, 0.06 * hs(i, 5))
			drum(m, cf, q[3] * 1.1, q[3] * 0.92, q[4], 8, stone, q[5], true)
			windows(cf, q[3], q[4], i)
			if q[6] then
				drum(m, cf * CF(0, q[4] - 1, 0), q[3] * 1.22, q[3] * 1.22, 4, 8, dim(stone, 1.1), 0, true)
				cone(m, cf * CF(0, q[4] + 3, 0), q[3] * 1.12, q[3] * 2.5, 8, roof, rgb(206, 176, 236))
			end
		end
		-- walls between the outer ones, a gate, steps
		local ring = { { -46, -44 }, { -4, -62 }, { 44, -50 }, { 48, 40 }, { 6, 74 }, { -48, 52 } }
		for i, a in ring do
			local b = ring[i % #ring + 1]
			for k = 0, 3 do
				local u, z = F.lerp(a[1], b[1], (k + 0.5) / 4), F.lerp(a[2], b[2], (k + 0.5) / 4)
				local L = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / 4
				local way = math.atan2(b[1] - a[1], b[2] - a[2])
				local tall = 17 * (if h(i, k) > 0.72 then 0.45 else 1)
				local cf = onWall(u, z, high(u, z) + tall / 2 - 4) * A(0, way, 0)
				block(m, cf, V(4, tall, L * 1.02), stone)
				for e = -1, 1 do
					block(m, cf * CF(0, tall / 2 + 1.3, e * L * 0.33), V(4.4, 2.6, L * 0.17), dim(stone, 1.1))
				end
			end
		end
		-- a bridge that ends in the air
		for k = 0, 4 do
			local z = 84 + k * 11
			local y = 34 - k * 1.5
			block(m, onWall(6, z, y) * A(0.05 * k, 0, 0.03 * k * k), V(11, 3, 10.4), dim(stone, 1.05))
			if k < 4 then
				drum(m, onWall(6, z, 0), 3, 2.6, y - 1, 6, dim(stone, 0.85), 0)
			end
		end
		return m
	end)

	-- ══ THE MIST ═══════════════════════════════════════════════════════
	-- an open funnel, seen from inside: 1 long (-Z is ahead), 1 wide at its mouth
	add("beVeil", function()
		local m = new()
		local n, rows = 30, 15
		local a0, a1, a2 = rgb(26, 18, 56), rgb(104, 86, 184), rgb(206, 212, 252)
		local last: any = nil
		for j = 0, rows do
			local k = j / rows
			local id = {}
			for i = 0, n do
				local w = i % n / n * 2 * pi
				-- (long rags of light, wound like water down a drain)
				local s = fbm(cos(w + k * 2.4) * 1.5, sin(w + k * 2.4) * 1.5, k * 2.2)
				-- (dark further in, so that what stands there by the lightning shows; the light at its end is one small place)
				local dark = 0.4 - 0.34 * clamp(k / 0.3, 0, 1) + clamp((k - 0.82) / 0.18, 0, 1) ^ 2
				local c = F.ramp({ a0, a1, a2 }, clamp(dark + s * 0.5 * (1 - 0.5 * k), 0, 1))
				local r = 1 - 0.9 * k ^ 1.4
				id[i] = vert(m, V(cos(w) * r, sin(w) * r, -k), c)
			end
			if last then
				for i = 0, n - 1 do
					quad(m, last[i], last[i + 1], id[i + 1], id[i])
				end
			end
			last = id
		end
		local hub = vert(m, V(0, 0, -1.02), rgb(238, 240, 255))
		for i = 0, n - 1 do
			tri(m, last[i], last[i + 1], hub)
		end
		return m
	end)

	-- ══ RUINS ══════════════════════════════════════════════════════════
	local PALE = rgb(226, 214, 222)
	local function shaft(m: any, cf: CFrame, r: number, tall: number, torn: number)
		-- (fluted: every second corner lies deeper)
		local n = 14
		for k = 0, n - 1 do
			local a, b = k / n * 2 * pi, (k + 1) / n * 2 * pi
			local ra, rb = r * (if k % 2 == 0 then 1 else 0.86), r * (if k % 2 == 0 then 0.86 else 1)
			local ta, tb = tall - torn * h(k % n, 3), tall - torn * h((k + 1) % n, 3)
			face(m, { cf * V(cos(a) * ra, 0, sin(a) * ra), cf * V(cos(b) * rb, 0, sin(b) * rb), cf * V(cos(b) * rb * 0.9, tb, sin(b) * rb * 0.9), cf * V(cos(a) * ra * 0.9, ta, sin(a) * ra * 0.9) }, dim(PALE, if k % 2 == 0 then 0.84 else 1), cf:VectorToWorldSpace(V(cos((a + b) / 2), 0, sin((a + b) / 2))))
			face(m, { cf * V(cos(a) * ra * 0.9, ta, sin(a) * ra * 0.9), cf * V(cos(b) * rb * 0.9, tb, sin(b) * rb * 0.9), cf * V(0, tall - torn * 0.5, 0) }, dim(PALE, 0.7), cf.UpVector)
		end
		drum(m, cf * CF(0, -0.9, 0), r * 1.35, r * 1.25, 1, 8, PALE, 0, true)
		drum(m, cf * CF(0, -2, 0), r * 1.6, r * 1.6, 1.1, 4, dim(PALE, 0.9), 0, true)
	end
	add("beShaft", function()
		local m = new()
		shaft(m, CF(0, 0, 0), 2, 15, 4)
		return m
	end)
	add("beArch", function()
		local m = new()
		-- what it stands on: a piece of floor torn out with its rock
		block(m, CF(0, -3, 0), V(24, 1.6, 11), dim(PALE, 0.9))
		for i = 1, 9 do
			local x = -10 + (i - 1) * 2.5
			cone(m, CF(x, -3.4, 3 * hs(i, 3)) * A(pi, 0, 0), 2.6 + 1.6 * h(i, 4), 5 + 10 * h(i, 5) * (1 - abs(x) / 16), 5, rgb(120, 104, 132), rgb(70, 58, 88))
		end
		shaft(m, CF(-7.4, 0, 0), 1.5, 13, 0)
		shaft(m, CF(7.4, 0, 0), 1.5, 13, 0)
		-- its stones, two of them already on their way
		for k = 0, 8 do
			local a = (k + 0.5) / 9 * pi
			local p = V(-cos(a) * 7.6, 14 + sin(a) * 7.6, 0)
			if k >= 6 then
				p += V(2.2, 1.6, 1) * (k - 5) * 0.9
			end
			block(m, CF(p) * A(0, 0, pi / 2 - a) * A(if k >= 6 then 0.4 else 0, 0, if k >= 6 then 0.5 else 0), V(2.5, 3.2, 3.6), dim(PALE, 0.86 + 0.14 * (k % 2)))
		end
		return m
	end)

	-- ══ LIGHTNING ══════════════════════════════════════════════════════
	add("beBolt", function()
		local m = new()
		local function line(a: Vector3, b: Vector3, n: number, wide: number, seed: number, jag: number): any
			local path = {}
			for i = 0, n do
				local k = i / n
				local off = if i == 0 or i == n then V(0, 0, 0) else V(hs(seed + i, 1), 0.3 * hs(seed + i, 2), hs(seed + i, 3)) * jag
				table.insert(path, { a:Lerp(b, k) + off, wide * (1 - 0.75 * k) })
			end
			tube(m, path, 3, 1)
			return path
		end
		local p = line(V(0, -0.5, 0), V(0, 0.5, 0), 14, 0.0085, 5, 0.065)
		for i, k in { 3, 6, 8, 11 } do
			local s = if i % 2 == 0 then 1 else -1
			local q = line(p[k][1], p[k][1] + V(s * (0.26 - i * 0.03), 0.2, 0.12 * hs(i, 3)), 6, 0.005, 31 * i, 0.03)
			line(q[4][1], q[4][1] + V(s * 0.05, 0.13, -0.05), 3, 0.003, 47 * i, 0.016)
		end
		return m
	end)

	-- a line of light, 1 long (along Z), 1 wide in its middle
	add("beStreak", function()
		local m = new()
		local P = { V(0.5, 0, 0), V(0, 0.5, 0), V(-0.5, 0, 0), V(0, -0.5, 0) }
		for i = 1, 4 do
			local a, b = P[i], P[i % 4 + 1]
			face(m, { a, b, V(0, 0, 0.5) }, WHITE, a + b)
			face(m, { a, b, V(0, 0, -0.5) }, WHITE, a + b)
		end
		return m
	end)

	-- ══ THREE THAT LIVE HERE ═══════════════════════════════════════════
	-- only their outline counts: dark, a little lighter along the back. About 1 long or high
	local BODY = rgb(255, 255, 255)
	local function limb(m: any, path: { any }, n: number)
		tube(m, path, n, function(_, k)
			return dim(BODY, 0.8 + 0.2 * cos(k * 2 * pi))
		end)
	end
	local function spike(m: any, a: Vector3, b: Vector3, r: number)
		limb(m, { { a, r }, { a:Lerp(b, 0.5) + V(0, 0.06, 0) * (b - a).Magnitude, r * 0.62 }, { b, r * 0.08 } }, 4)
	end
	-- a web between two edges, torn at its end
	local function web(m: any, a: { Vector3 }, b: { Vector3 })
		for i = 1, #a - 1 do
			face(m, { a[i], a[i + 1], b[i + 1], b[i] }, dim(BODY, 0.75), Y)
			face(m, { b[i], b[i + 1], a[i + 1], a[i] }, dim(BODY, 0.75), -Y)
		end
	end
	-- it swims: a long body with its mouth open (-X), two wings of fins, a tail of ribbons
	add("beWhale", function()
		local m = new()
		limb(m, { { V(-0.5, 0.045, 0), 0.02 }, { V(-0.42, 0.05, 0), 0.06 }, { V(-0.28, 0.035, 0), 0.098 }, { V(-0.1, 0.015, 0), 0.105 }, { V(0.1, 0, 0), 0.082 }, { V(0.28, 0.01, 0), 0.05 }, { V(0.44, 0.045, 0), 0.022 }, { V(0.52, 0.075, 0), 0.006 } }, 9)
		limb(m, { { V(-0.24, -0.05, 0), 0.06 }, { V(-0.36, -0.085, 0), 0.045 }, { V(-0.5, -0.115, 0), 0.016 } }, 7) -- (its lower jaw)
		for i = 0, 6 do
			spike(m, V(-0.47 + i * 0.035, 0.005, 0), V(-0.475 + i * 0.035, -0.045, 0), 0.006)
			spike(m, V(-0.26 + i * 0.085, 0.12 - 0.013 * i, 0), V(-0.19 + i * 0.09, 0.2 - 0.018 * i, 0), 0.014)
		end
		for e = -1, 1, 2 do
			local a, b = {}, {}
			for i = 0, 5 do
				local k = i / 5
				a[i + 1] = V(-0.16 + 0.1 * k, -0.02 + 0.07 * sin(k * 2.4), e * (0.08 + 0.42 * k))
				b[i + 1] = V(0.1 + 0.16 * k - (if i % 2 == 0 then 0.06 else 0), -0.03 - 0.02 * k, e * (0.07 + 0.36 * k))
			end
			web(m, a, b)
			limb(m, { { a[1], 0.022 }, { a[3], 0.014 }, { a[6], 0.003 } }, 5)
			-- (its tail fin, and ribbons under its chin)
			web(m, { V(0.42, 0.045, 0), V(0.56, 0.1, e * 0.1), V(0.66, 0.1, e * 0.2) }, { V(0.48, 0.05, 0), V(0.58, 0.075, e * 0.05), V(0.64, 0.07, e * 0.13) })
			limb(m, { { V(-0.34, -0.11, e * 0.03), 0.01 }, { V(-0.3, -0.2, e * 0.05), 0.007 }, { V(-0.18, -0.26, e * 0.06), 0.005 }, { V(-0.06, -0.25, e * 0.05), 0.002 } }, 4)
		end
		return m
	end)
	-- it leans out of the mist: shoulders like a hill, a narrow head under a crown of branches, one long arm reaching (toward -Z)
	add("beAntler", function()
		local m = new()
		limb(m, { { V(0, -0.5, 0.06), 0.15 }, { V(0, -0.3, 0.05), 0.17 }, { V(0, -0.1, 0.02), 0.2 }, { V(0, 0.03, -0.02), 0.15 }, { V(0, 0.1, -0.07), 0.07 } }, 9)
		limb(m, { { V(0, 0.07, -0.05), 0.05 }, { V(0, 0.15, -0.1), 0.056 }, { V(0, 0.19, -0.15), 0.05 }, { V(0, 0.155, -0.22), 0.026 }, { V(0, 0.13, -0.26), 0.008 } }, 8)
		for e = -1, 1, 2 do
			limb(m, { { V(e * 0.12, 0, 0), 0.1 }, { V(e * 0.25, 0.01, 0), 0.085 }, { V(e * 0.33, -0.05, 0), 0.05 } }, 7)
			-- the crown
			local p = { V(e * 0.03, 0.21, -0.12), V(e * 0.1, 0.32, -0.08), V(e * 0.21, 0.4, -0.1), V(e * 0.25, 0.53, -0.06) }
			limb(m, { { p[1], 0.016 }, { p[2], 0.014 }, { p[3], 0.01 }, { p[4], 0.002 } }, 5)
			spike(m, p[2], V(e * 0.05, 0.47, -0.12), 0.01)
			spike(m, p[2]:Lerp(p[3], 0.5), V(e * 0.15, 0.52, -0.04), 0.009)
			spike(m, p[3], V(e * 0.34, 0.45, -0.12), 0.008)
			spike(m, p[1]:Lerp(p[2], 0.5), V(e * 0.16, 0.27, -0.2), 0.008)
			for i = 1, 4 do -- (what hangs from its shoulders)
				spike(m, V(e * (0.1 + 0.06 * i), 0.05 - 0.02 * i, 0.06), V(e * (0.13 + 0.075 * i), -0.2 - 0.05 * h(i, 3), 0.08), 0.02)
			end
		end
		local hand = V(-0.52, 0.14, -0.3)
		limb(m, { { V(-0.3, -0.02, 0), 0.06 }, { V(-0.46, -0.11, -0.08), 0.046 }, { V(-0.5, -0.02, -0.19), 0.036 }, { hand, 0.03 } }, 6)
		for i = -2, 2 do
			local way = V(i * 0.035 - 0.02, 0.085 - 0.012 * i * i, -0.07)
			limb(m, { { hand, 0.016 }, { hand + way, 0.011 }, { hand + way * 1.9 + V(0, -0.03, -0.05), 0.002 } }, 4)
		end
		limb(m, { { V(0.33, -0.05, 0), 0.055 }, { V(0.4, -0.24, -0.03), 0.045 }, { V(0.37, -0.45, -0.1), 0.03 } }, 6)
		return m
	end)
	-- it walks on the wall: a small body, six legs like the piers of a bridge, a long neck that looks down
	add("beStrider", function()
		local m = new()
		limb(m, { { V(0.2, 0.24, 0), 0.02 }, { V(0.12, 0.27, 0), 0.07 }, { V(0, 0.28, 0), 0.092 }, { V(-0.13, 0.26, 0), 0.07 }, { V(-0.2, 0.25, 0), 0.04 } }, 8)
		limb(m, { { V(-0.17, 0.26, 0), 0.045 }, { V(-0.28, 0.33, 0), 0.03 }, { V(-0.37, 0.31, 0), 0.026 }, { V(-0.41, 0.23, 0), 0.034 }, { V(-0.42, 0.15, 0), 0.012 } }, 6)
		for e = -1, 1, 2 do
			spike(m, V(-0.38, 0.3, e * 0.015), V(-0.47, 0.4, e * 0.07), 0.012)
			for i = -1, 1 do
				local x = i * 0.11
				local knee = V(x * 2.3 + 0.03 * e, 0.46 + 0.04 * hs(i, e + 2), e * 0.2)
				local foot = V(x * 3.6 + 0.05 * e, -0.5, e * 0.3)
				limb(m, { { V(x, 0.28, e * 0.05), 0.042 }, { V(x, 0.28, e * 0.05):Lerp(knee, 0.6) + V(0, 0.03, 0), 0.032 }, { knee, 0.029 }, { knee:Lerp(foot, 0.4) + V(0, 0, e * 0.03), 0.021 }, { foot, 0.007 } }, 5)
				spike(m, knee, knee + V(0.02 * i, 0.1, e * 0.04), 0.012)
			end
		end
		for i = 1, 6 do -- (rags that hang from its belly)
			spike(m, V(-0.14 + i * 0.045, 0.21, 0), V(-0.12 + i * 0.045, 0.02 - 0.1 * h(i, 2), 0), 0.015)
		end
		return m
	end)
end
return Forms
