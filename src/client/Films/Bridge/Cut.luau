--!native
--!optimize 2
--[[
	EVERYTHING OF THE BLADE, AND OF HIS FEET (client/Films/Bridge; the director's other half): how it fills with light on the
	way to the wrist, the line it draws, the crescent it lets go, the blow, the torn scales; the road that breaks where he
	sets off and where he comes down; the light that runs together in the tunnel; the few pieces that drift in the dark.
		Cut.new(kit, X) -> C : C.at(t, T)
	Whatever kind of weapon he carries: all of it is told from where its point and its grip have been (X.blade), and with bare
	hands the point is his fist. Nothing here is thrown by chance: a piece's whole way is known from its number and the time.
]]
local Films = script.Parent.Parent
local F = require(Films:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, rad, max, min, abs, sqrt, floor, clamp = math.sin, math.cos, math.pi, math.rad, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local K, C = Plan.T, Plan.C
local PALE, RIM, DEEP = C.pale, C.rim, C.deep
local ROAD = rgb(58, 56, 60)
local G = 120 -- (how hard things fall)

-- ═════ SHAPES ═════ (own designs, all of them; "1" is made to be stretched)
local done: any = setmetatable({}, { __mode = "k" })
local function shapes(Shapes: any)
	if done[Shapes] then
		return
	end
	done[Shapes] = true
	local T = Shapes.tools
	local new, vert, quad, tri, flat, tube = T.new, T.vert, T.quad, T.tri, T.flat, T.tube
	-- a strip between two edges with a ridge on both its faces; row(k) -> outer, inner, thick
	local function strip(m: any, n: number, row: (number) -> (Vector3, Vector3, number), side: Vector3, shade: { number }?)
		local last: any = nil
		local s1, s2, s3 = 1, 1, 1
		if shade then
			s1, s2, s3 = shade[1], shade[2], shade[3]
		end
		for i = 0, n do
			local a, b, w = row(i / n)
			local mid = a:Lerp(b, 0.38)
			local now = { vert(m, a, s1), vert(m, mid + side * w, s2), vert(m, b, s3), vert(m, mid - side * w, s2) }
			if last then
				for j = 1, 4 do
					local k = j % 4 + 1
					quad(m, last[j], last[k], now[k], now[j])
				end
			end
			last = now
		end
	end
	-- the crescent: a bow of a circle of 1 about 0, its back to +Y. The core is a thin blade; what trails it is torn
	local function bowShape(n: number, wide: number, torn: number, thick: number, seed: number, shade: { number }?)
		local m = new()
		strip(m, n, function(k)
			local a = k * 2 - 1
			local w = a * rad(100)
			local full = (1 - a * a) ^ 0.8
			-- (long tongues and short ones between them)
			local i = floor(k * n + 0.5)
			local tear = 1 + torn * (0.55 * hs(i, seed) + 0.45 * (if i % 3 == 0 then 1 else -0.5) * h(i, seed + 2))
			local d = V(sin(w), cos(w), 0)
			return d, d * (1 - 0.003 - wide * full * tear), thick * full + 0.001
		end, V(0, 0, 1), shade)
		return m
	end
	Shapes.add("cutBow", function()
		return bowShape(60, 0.05, 0.25, 0.012, 3)
	end)
	Shapes.add("cutTorn", function()
		return bowShape(96, 0.15, 1.1, 0.008, 8, { 1, 0.5, 0.12 }) -- (bright at its back, and darker the further it tears)
	end)
	-- a splinter of light, 1 long, a little bent
	Shapes.add("cutSliver", function()
		local m = new()
		strip(m, 5, function(k)
			local w = 0.034 * (1 - abs(k * 2 - 0.8) ^ 1.4 / 1.35) + 0.002
			local mid = V(0.06 * sin(k * pi), k - 0.5, 0)
			return mid + V(w, 0, 0), mid - V(w * 0.8, 0, 0), w * 0.5
		end, V(0, 0, 1))
		return m
	end)
	-- lightning, 1 long
	Shapes.add("cutBolt", function()
		local m = new()
		local function line(a: Vector3, b: Vector3, n: number, wide: number, seed: number, jag: number)
			local path = {}
			for i = 0, n do
				local k = i / n
				local off = if i == 0 or i == n then V(0, 0, 0) else V(hs(seed + i, 1), 0.3 * hs(seed + i, 2), hs(seed + i, 3)) * jag
				table.insert(path, { a:Lerp(b, k) + off, wide * (1 - 0.8 * k) })
			end
			tube(m, path, 3, 1)
			return path
		end
		local p = line(V(0, -0.5, 0), V(0, 0.5, 0), 11, 0.011, 3, 0.07)
		line(p[4][1], p[4][1] + V(0.2, 0.22, 0.06), 4, 0.006, 21, 0.03)
		line(p[7][1], p[7][1] + V(-0.16, 0.2, -0.1), 4, 0.005, 33, 0.03)
		return m
	end)
	-- a torn scale: a bent shield with a keel and a broken root
	Shapes.add("cutScale", function()
		local m = new()
		local rows = {}
		for i = 0, 5 do
			local y = i / 5
			local w = 0.42 * sin(pi * (0.16 + 0.8 * y)) + 0.02
			rows[i] = {}
			for j = -2, 2 do
				local x = j / 2
				rows[i][j] = V(x * w, y - 0.5 + (if i == 0 then 0.09 * hs(j, 4) else 0), -0.34 * (x * w) ^ 2 * 2 - 0.22 * (y - 0.4) ^ 2 + (if j == 0 then 0.05 else 0))
			end
		end
		for i = 0, 4 do
			for j = -2, 1 do
				local a, b, c, d = rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]
				flat(m, { a, b, c, d }, 0.72 + 0.28 * i / 5)
				local o = V(0, 0, -0.05)
				flat(m, { d + o, c + o, b + o, a + o }, 0.4)
			end
		end
		return m
	end)
	-- the road, burst open from one point: lines that fork, lying flat; 1 is how far it reaches
	Shapes.add("cutCrack", function()
		local m = new()
		local function arm(p: Vector3, way: number, long: number, wide: number, seed: number, forks: number)
			local n = 5
			local la, lb
			for i = 0, n do
				local k = i / n
				local w = wide * (1 - k) ^ 0.8 * (1 + 0.4 * hs(seed + i, 2)) + 0.0008
				local side = V(cos(way), 0, -sin(way))
				local a, b = vert(m, p + side * w, 1), vert(m, p - side * w, 1)
				if la then
					quad(m, la, a, b, lb)
				end
				la, lb = a, b
				if forks > 0 and (i == 2 or i == 3) then
					arm(p, way + (if h(seed, i) > 0.5 then 1 else -1) * (0.5 + 0.5 * h(seed, i + 9)), long * 0.42, w * 0.7, seed * 3 + i, forks - 1)
				end
				way += 0.55 * hs(seed + i, 5)
				p += V(sin(way), 0, cos(way)) * long / n
			end
		end
		for i = 1, 9 do
			arm(V(0, 0, 0), i / 9 * 2 * pi + 0.3 * hs(i, 3), 0.72 + 0.28 * h(i, 4), 0.03, i * 17, 1)
		end
		return m
	end)
	-- a piece of the road: a plate with a broken edge, 1 wide, its face up
	Shapes.add("cutSlab", function()
		local m = new()
		local up, low = {}, {}
		for i = 1, 7 do
			local a = i / 7 * 2 * pi + 0.25 * hs(i, 6)
			local r = 0.42 + 0.12 * hs(i, 7)
			up[i] = V(cos(a) * r, 0, -sin(a) * r)
			low[i] = V(cos(a + 0.1) * r * 0.86, -0.17 - 0.05 * h(i, 8), -sin(a + 0.1) * r * 0.86)
		end
		flat(m, up, 1)
		local under = {}
		for i = 7, 1, -1 do
			table.insert(under, low[i])
		end
		flat(m, under, 0.5)
		for i = 1, 7 do
			local j = i % 7 + 1
			flat(m, { low[i], low[j], up[j], up[i] }, 0.62 + 0.2 * h(i, 9))
		end
		return m
	end)
end

local Cut = {}
function Cut.new(kit: any, X: any): any
	shapes(kit.Shapes)
	local low = X.low
	local pile = X.pile
	local many = X.n
	local bow = pile({ mesh = "cutBow", only = true, n = 1, mat = "Neon", color = RIM, cast = false, fixed = true })
	local torn = pile({ mesh = "cutTorn", only = true, n = 2, mat = "Neon", color = RIM, cast = false, fixed = true })
	local sliver = pile({ mesh = "cutSliver", n = 84, mat = "Neon", color = PALE, cast = false })
	local bolt = pile({ mesh = "cutBolt", only = true, n = 14, mat = "Neon", color = PALE, cast = false })
	local scale = pile({ mesh = "cutScale", like = "Wedge", n = 26, mat = "Slate", color = C.scale })
	local crack = pile({ mesh = "cutCrack", only = true, n = 9, mat = "Slate", color = rgb(17, 15, 18), cast = false, fixed = true })
	local slab = pile({ mesh = "cutSlab", like = "plate", n = if low then 56 else 76, mat = "Concrete", color = ROAD, fixed = true })

	-- ── where the blade has been ──
	local FROM, STEP = 2.3, 1 / 120
	local grips, tips = {}, {}
	for i = 0, floor((5.7 - FROM) / STEP) do
		grips[i], tips[i] = X.blade(FROM + i * STEP)
	end
	local N = #tips
	local function blade(t: number): (Vector3, Vector3)
		local k = clamp((t - FROM) / STEP, 0, N - 0.001)
		local i = floor(k)
		k -= i
		return grips[i]:Lerp(grips[i + 1], k), tips[i]:Lerp(tips[i + 1], k)
	end

	-- ── the line it draws: a sharp one, and a soft one under it ──
	local ROWS = if low then 16 else 30
	local sheet: any = { v = {}, t = {}, c = {} }
	for i = 0, ROWS do
		for j = 1, 2 do
			table.insert(sheet.v, V(j * 0.01, i * 0.01, 0))
			table.insert(sheet.c, Color3.new(1, 1, 1))
		end
		if i > 0 then
			local a = i * 2
			for _, x in { a - 1, a, a + 2, a - 1, a + 2, a + 1, a, a - 1, a + 1, a, a + 1, a + 2 } do
				table.insert(sheet.t, x)
			end
		end
	end
	local edge = kit:live("cutEdge", sheet, { mat = "Neon", box = V(90, 70, 90), grid = { ROWS + 1, 2 } })
	local soft = {}
	for i = 1, if low then 5 else 9 do
		soft[i] = kit:beam({ emission = 0.75 })
	end
	local corners = table.create(#sheet.v)
	local function trail(t: number, T: number)
		-- (how long a stretch of its way still shines, and how much of the blade's length it is wide)
		local long = 0.13 * F.bump(2.38, 2.44, 2.6, 2.72, t) + 0.1 * F.bump(3.02, 3.3, 3.5, 3.6, t) + 0.1 * F.bump(3.56, 3.72, 4.4, 4.6, t) + 0.035 * F.bump(4.8, 4.95, 5.4, 5.5, t)
		if long < 0.01 then
			edge:off()
			for _, b in soft do
				b:off()
			end
			return
		end
		local much = 0.35 * F.span(2.38, 2.5, t) + 0.65 * F.span(3.05, 3.7, t) - 0.45 * F.span(4.3, 4.7, t)
		local mid = X.P
		for i = 0, ROWS do
			local k = i / ROWS
			local g, p = blade(t - long * k)
			local w = (1 - k) ^ 1.3 * (0.03 + 0.43 * much * much)
			w *= clamp((p - X.eye).Magnitude / 15 - 0.1, 0.06, 1) -- (near the lens it stays a line)
			corners[i * 2 + 1] = p + (p - g) * 0.02 - mid
			corners[i * 2 + 2] = p:Lerp(g, w) - mid
		end
		edge:set(CF(mid), corners, F.mix(RIM, PALE, 0.35 + 0.5 * much), 0.08 + 0.2 * (1 - much))
		local n = #soft
		for i, b in soft do
			local k0, k1 = (i - 1) / n, i / n
			local _, p0 = blade(t - long * 1.25 * k0)
			local _, p1 = blade(t - long * 1.25 * k1)
			local _, a = blade(t - long * 1.25 * (k0 + 0.06 / n))
			local _, c = blade(t - long * 1.25 * (k1 - 0.06 / n))
			local d = (p1 - p0).Magnitude * 0.34
			local u0, u1 = a - p0, p1 - c
			if d > 0.02 and u0.Magnitude > 1e-4 and u1.Magnitude > 1e-4 then
				-- (near the lens it stays narrow too, and it begins as a point at the tip: a wide one would stand there as a pane)
				local function wide(k: number, at: Vector3): number
					return 2.6 * (1 - k) * (0.5 + much) * min(1, 0.05 + 5 * k) * clamp((at - X.eye).Magnitude / 15 - 0.1, 0.06, 1)
				end
				b:set(p0, p1, u0.Unit * d, u1.Unit * d, wide(k0, p0), wide(k1, p1), F.mix(DEEP, RIM, 1 - k0), 1 - 0.62 * much * (1 - 0.6 * k0))
			else
				b:off()
			end
		end
	end

	-- ── it fills: splinters that come out of the air and the road and run into it, lightning about it ──
	local gleam = X.glow(5, RIM, 0.9)
	local lamp = kit:light()
	local function fill(t: number, T: number)
		local k = F.bump(2.7, 3.4, K.blast, 4.5, t)
		local late = 0.5 * F.bump(4.85, 5.1, 5.45, 5.52, t)
		local g, p
		if k > 0 or late > 0 then
			g, p = blade(t)
		end
		gleam(if p then g:Lerp(p, 0.7) else nil, max(k, late) * 0.9, 1)
		if t > 2.66 and t < K.hit then
			for i = 1, floor(40 * many) do
				local life = 0.2 + 0.1 * h(i, 1)
				local born = 2.66 + (K.hit - 0.12 - 2.66) * h(i, 2)
				local a = (t - born) / life
				if a > 0 and a < 1 then
					local g1, p1 = blade(born + life)
					local to = g1:Lerp(p1, 0.35 + 0.6 * h(i, 3))
					local from = to + hv(i) * V(5, 3, 5) + V(0, 1.5, 0)
					local at = from:Lerp(to, E.into(a))
					local way = to - from
					sliver.add(F.along(at, way, V(0, 0, 1)), V(1.6, 1.2 + 2.6 * a, 1.6), F.mix(DEEP, PALE, a), 1 - 0.85 * sin(pi * min(1, a * 1.15 + 0.02)))
				end
			end
		end
		local lit = max(F.bump(2.95, 3.35, K.hit, K.blast, t), late)
		if lit > 0.03 then
			for i = 1, if low then 2 else 4 do
				local tick = floor(T * 26) + i * 31
				if h(tick, 3) < 0.35 + 0.6 * lit then
					local a, b = g:Lerp(p, 0.5 * h(tick, 4)), g:Lerp(p, 0.7 + 0.5 * h(tick, 5))
					local d = b - a
					bolt.add(F.along((a + b) / 2, d, hv(tick)) * A(0, h(tick, 6) * 6.3, 0), V(3.2, d.Magnitude * 1.3, 3.2), F.mix(RIM, PALE, h(tick, 7)), 0.15)
				end
			end
		end
		-- (what it throws on him and on everything near)
		local glow = 1.1 * k + 5 * F.bump(K.hit - 0.01, K.hit + 0.02, K.blast, 4.5, T) + 4 * F.hit(T - K.blast, 0.12)
		if p and glow > 0.05 then
			lamp:set(p:Lerp(Plan.HAND.wrist, F.span(K.hit, K.blast, T)), F.mix(RIM, PALE, 0.5), glow, 26 + 34 * F.span(K.hit - 0.05, K.hit + 0.05, T))
		elseif late > 0.05 and p then
			lamp:set(p, RIM, 1.2 * late, 22)
		else
			lamp:off()
		end
	end

	-- ── the crescent: the blade's own line, grown to the height of a house: it opens where the blade goes in, all but stands, and
	-- goes through arm and air. Seen from his right, where the lens is: from low behind him, under him, up through the wrist ──
	local WRIST = Plan.HAND.wrist
	local from = X.way(K.hit)
	local LENS_AT = V(17, 8, -27) -- (about where we stand then)
	local face = ((LENS_AT - from).Unit * 0.86 + V(0.1, 0.45, 0.35)).Unit -- (not quite flat to us: it has a near end and a far one)
	local right = V(0, 1, 0):Cross(face).Unit
	local FRAME = CFrame.fromMatrix(V(0, 0, 0), right, face:Cross(right), face)
	local LINE = rad(34) -- (the way it runs, as on a page: from the lower left to the upper right; its belly hangs below that)
	local FLAT = 0.66
	local REACH = F.at({ { K.hit, 5 }, { K.hit + 0.05, 13, 70 }, { K.fast, 20, 34 }, { K.blast, 33, 240 }, { 4.5, 84 } })
	local function bowAt(r: number, turn: number): CFrame
		local off = max(0, r - 5) * 0.46
		return CF(from) * FRAME * CF(cos(LINE) * off, sin(LINE) * off, 0) * A(0, 0, LINE - pi + turn)
	end
	local air = {}
	for i = 1, if low then 4 else 7 do
		air[i] = kit:beam({ emission = 0.5 })
	end
	-- (a ring of pressed air that goes out from a place, in `air`: its frame, how wide, how thick, how strong)
	local function ring(o: CFrame, w: number, thick: number, c: Color3, strong: number)
		local n = #air
		for i, b in air do
			local a0, a1 = (i - 1) / n * 2 * pi, i / n * 2 * pi
			local d = w * (a1 - a0) / 3
			b:set(o * V(sin(a0) * w, cos(a0) * w, 0), o * V(sin(a1) * w, cos(a1) * w, 0), o:VectorToWorldSpace(V(cos(a0), -sin(a0), 0)) * d, o:VectorToWorldSpace(V(cos(a1), -sin(a1), 0)) * d, thick, thick, c, 1 - strong * (0.6 + 0.4 * h(i, 111)))
		end
	end

	-- ── the sky rips ── what is behind it bursts out along both its edges: splinters of light, lightning that forks off into
	-- the air, and the blow that goes out from it
	local RIFT = CF(Plan.GATE.at) * A(0, Plan.GATE.yaw, 0)
	local function rim(u: number, side: number, t: number): (Vector3, Vector3)
		local y = Plan.GATE.foot + u * Plan.GATE.high
		local l, q = X.tear.edge(y, t)
		return RIFT * V(if side < 0 then l else q, y - Plan.GATE.at.Y, 1), RIFT:VectorToWorldSpace(V(side, (u - 0.4) * 1.1, 0.5)).Unit
	end
	local function rip(t: number)
		if t < K.tear or t > K.burst + 0.3 then
			return
		end
		for i = 1, floor(46 * many) do
			local born = K.tear + 0.02 + 0.5 * h(i, 121) ^ 1.4
			local a = (t - born) / (0.16 + 0.2 * h(i, 122))
			if a > 0 and a < 1 then
				local p, out = rim(0.08 + 0.84 * h(i, 123), if i % 2 == 0 then 1 else -1, born)
				local way = (out + hv(i + 500) * 0.45).Unit
				local long = (5 + 9 * h(i, 124)) * (1 - 0.6 * a)
				sliver.add(F.along(p + way * (2 + 34 * E.out(a) * (0.5 + 0.5 * h(i, 125))), way, V(0, 0, 1)), V(15, long * 1.5, 15) * (1 - 0.5 * a), F.mix(PALE, if i % 3 == 0 then DEEP else RIM, min(1, a * 2)), a * a)
			end
		end
		local much = F.bump(K.tear, K.tear + 0.06, K.open, K.burst + 0.3, t)
		for i = 1, if low then 3 else 7 do
			local tick = floor(t * 22 + i * 0.4) + i * 41
			if h(tick, 131) < 0.25 + 0.6 * much then
				local p, out = rim(0.1 + 0.8 * h(tick, 132), if h(tick, 133) < 0.5 then 1 else -1, t)
				local long = (14 + 24 * h(tick, 134)) * (0.4 + 0.6 * much)
				local way = (out + hv(tick) * 0.5).Unit
				bolt.add(F.along(p + way * long * 0.45, way, hv(tick + 3)) * A(0, h(tick, 135) * 6, 0), V(long * 2.1, long, long * 2.1), F.mix(RIM, PALE, h(tick, 136)), 0.1 + 0.5 * ((t * 22 + i * 0.4) % 1))
			end
		end
	end

	local function crescent(T: number)
		local k = F.span(K.hit, 4.5, T)
		if k <= 0 or k >= 1 then
			local u = F.span(K.wave, K.wave + 0.3, T)
			if u > 0 and u < 1 then -- (the blow of the tear, over the bridge and over us)
				ring(RIFT * CF(0, -8, 4 + 30 * u), 16 + 96 * u ^ 0.8, 5 + 12 * u, F.mix(PALE, RIM, 0.3 + 0.7 * u), 0.4 * (1 - u) ^ 1.1)
				return
			end
			for _, b in air do
				b:off()
			end
			return
		end
		local burst = F.span(K.blast, 4.48, T)
		local r = REACH(T)
		local clear = E.into(F.span(K.blast - 0.02, 4.46, T))
		local open = E.out(F.span(K.hit, K.hit + 0.07, T))
		local turn = rad(-16 + 22 * F.span(K.hit, K.fast, T))
		-- one hard white core, one colored edge behind it, and what tears off that
		bow.add(bowAt(r, turn), V(r, r * FLAT, r), rgb(250, 251, 255), clear)
		torn.add(bowAt(r * 0.975, turn - 0.03) * CF(0, 0, -0.08), V(r * 0.975, r * 0.96 * FLAT, r), RIM, 1 - 0.62 * (1 - clear))
		torn.add(bowAt(r * 0.93, turn - 0.1) * CF(0, 0, -0.16) * A(0, pi, 0), V(r * 0.93, r * 0.9 * FLAT, r * 1.5), DEEP, 1 - 0.44 * (1 - clear))
		-- and a wide soft arc of pressed air going before it
		local n = #air
		local far = r * 1.13
		local at = bowAt(r, turn)
		if burst > 0 then -- (the blow presses it out from the wrist, all round)
			local w = 10 + 62 * burst ^ 0.75
			ring(CF(WRIST) * FRAME * A(0.2, -0.3, 0), w, 2 + w * 0.12, F.mix(PALE, RIM, 0.3 + 0.7 * burst), 0.42 * (1 - burst) ^ 1.1)
		end
		for i, b in air do
			if burst > 0 then
				break
			end
			local a0, a1 = rad(-88 + 176 * (i - 1) / n), rad(-88 + 176 * i / n)
			local function point(a: number): (Vector3, Vector3, number)
				return at * V(sin(a) * far, cos(a) * far * FLAT, 0), at:VectorToWorldSpace(V(cos(a), -sin(a) * FLAT, 0)), cos(a) ^ 0.7
			end
			local p0, d0, w0 = point(a0)
			local p1, d1, w1 = point(a1)
			local c = far * (a1 - a0) / 3
			b:set(p0, p1, d0 * c, d1 * c, r * 0.34 * w0, r * 0.34 * w1, F.mix(RIM, PALE, 0.4), 1 - 0.13 * open * (1 - clear))
		end
		-- splinters leave its torn edge and stay behind
		for i = 1, floor(34 * many) do
			local born = K.hit + 0.3 * h(i, 21) ^ 1.3
			local a = (T - born) / (0.22 + 0.2 * h(i, 22))
			if a > 0 and a < 1 then
				local w = rad(96 * hs(i, 23))
				local r0 = REACH(born)
				local r1 = r0 * (0.84 - 0.1 * h(i, 24)) - a * 3
				local long = (1 + 2.6 * h(i, 25)) * (r0 / 30 + 0.5)
				sliver.add(bowAt(r0, turn) * CF(sin(w) * r1, cos(w) * r1 * FLAT, 5 * a * hs(i, 26)) * A(0, 0, -w + pi / 2 + a * hs(i, 27)) * A(0, 6 * a, 0), V(long * 1.6, long, long * 1.6) * (1 - 0.7 * a), F.mix(PALE, DEEP, a), 0.1 + 0.9 * a * a)
			end
		end
		for i = 1, if low then 2 else 5 do
			local tick = floor(T * 24) + i * 17
			if h(tick, 31) < 0.8 then
				local w = rad(-70 + 140 * (i - 0.5) / 5 + 20 * hs(tick, 32))
				local p = at * V(sin(w) * r, cos(w) * r * FLAT, 0)
				local q = at * V(sin(w + 0.3) * r * (1.05 + 0.3 * h(tick, 33)), cos(w + 0.3) * r * FLAT * (1.05 + 0.3 * h(tick, 33)), r * 0.3 * hs(tick, 34))
				bolt.add(F.along((p + q) / 2, q - p, hv(tick)), V(0.7, 1, 0.7) * (q - p).Magnitude, PALE, 1 - (1 - clear) * 0.85)
			end
		end
	end

	-- ── the blow ──
	local sparks = kit:emitter({ tex = "star", colors = { PALE, RIM, DEEP }, size = { { 0, 0.9 }, { 0.5, 0.6 }, { 1, 0 } }, life = { 0.3, 0.7 }, speed = { 40, 150 }, ball = true, drag = 1.6, accel = V(0, -80, 0), emission = 1 })
	local dust = kit:emitter({ tex = "smoke", colors = { rgb(214, 176, 146), rgb(150, 130, 126) }, size = { { 0, 1.2 }, { 0.3, 3.6 }, { 1, 6.5 } }, clear = { { 0, 0.5 }, { 0.25, 0.64 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { 12, 34 }, side = true, spread = { 0, 34 }, drag = 3.2, emission = 0, spin = { -40, 40 } })
	local glowAt = X.glow(30, RIM, 0.6)
	local WAS = 0
	local function once(T: number, when: number): boolean
		return WAS < when and T >= when and T - WAS < 0.3
	end
	-- a thing thrown from p with v, turning; on the road it stays, beside it it falls away
	local function thrown(p: Vector3, v: Vector3, s: number, age: number, i: number, rest: number): (CFrame?, boolean)
		local a, b, c = -G / 2, v.Y, p.Y - rest
		local fall = (-b - sqrt(b * b - 4 * a * c)) / (2 * a)
		local u = min(age, fall)
		local at = p + v * u + V(0, a * u * u, 0)
		local lies = age >= fall
		if lies and abs(at.X) < Plan.ROAD.half then
			-- (one more hop, and it slides to rest)
			local more = min(0.35, age - fall)
			local hop = F.span(0, 0.2, age - fall)
			at += V(v.X, 0, v.Z) * (0.3 * more * (1 - more / 0.7)) + V(0, 4 * hop * (1 - hop) * s * 0.5, 0)
			return CF(at.X, max(rest, at.Y), at.Z) * A(0, i * 2.4, 0) * A((1 - hop) * 2 + 0.16 * hs(i, 41), 0, 0.2 * hs(i, 42)) * A(-pi / 2, 0, 0), true
		end
		if lies then
			at = p + v * age + V(0, a * age * age, 0)
			if at.Y < -60 then
				return nil, true
			end
		end
		return CF(at) * A(age * (5 + 9 * h(i, 43)), i, age * 7 * hs(i, 44)), false
	end
	local function blow(t: number, T: number)
		if once(T, K.hit) then
			sparks.at = CF(WRIST)
			sparks:burst(26)
		end
		if once(T, K.blast) then
			sparks.at = CF(WRIST)
			sparks:burst(44)
			dust.at = CF(WRIST.X, 1, WRIST.Z + 12)
			dust:burst(14)
		end
		glowAt(if T > K.hit and T < 4.6 then WRIST else nil, 0.55 * F.bump(K.hit, K.hit + 0.04, K.fast, K.blast, T) + F.hit(T - K.blast, 0.1), 12)
		-- (the blow: streaks that fly from the wrist, each along its own way)
		local age = t - K.blast
		if age > 0 and age < 0.5 then
			for i = 1, floor(40 * many) do
				local last = 0.16 + 0.3 * h(i, 101)
				if age < last then
					local way = (hv(i + 60) + V(0.1, 0.1, 0.5)).Unit
					local v = way * (90 + 130 * h(i, 102))
					local u = (1 - math.exp(-3 * age)) / 3
					local speed = v * math.exp(-3 * age) + V(0, -G * age, 0)
					local long = min(11, speed.Magnitude * 0.05)
					sliver.add(F.along(WRIST + way * 8 + v * u + V(0, -G / 2 * age * age, 0), speed, V(0, 0, 1)), V(2.2, long, 2.2), F.mix(PALE, if i % 3 == 0 then rgb(255, 196, 140) else RIM, age / last), (age / last) ^ 2)
				end
			end
		end
		if t > K.hit and T < K.inside then
			for i = 1, floor(24 * many) do
				-- (a few come off with the touch, the rest with the blow)
				local born = if i % 6 == 0 then K.hit else K.blast - 0.02
				local u = t - born
				if u > 0 then
					local a = h(i, 51) * 2 * pi
					local p = WRIST + (FRAME * V(cos(a) * 11, sin(a) * 9, 4 * hs(i, 52)))
					local v = (p - WRIST).Unit * (16 + 34 * h(i, 53)) + V(-6, 20 + 26 * h(i, 54), 30 + 30 * h(i, 55))
					local s = 1.1 + 2.6 * h(i, 56) ^ 2
					local cf = thrown(p, v, s, u, i, 0.14 * s)
					if cf then
						scale.add(cf, V(s, s * 1.2, s), F.mix(C.scale, C.hide, h(i, 57)))
					end
				end
			end
		end
	end

	-- ── his feet: { when, where, how far it breaks, how many plates } ──
	local STEPS = {
		{ 1.54, V(-4.7, 0, 8.4), 5, 4 }, { K.launch - 0.02, V(-5, 0, 9.9), 10, 9 }, { 3.38, V(-4.4, 0, -28.4), 8, 7 }, { K.land, V(-3.3, 0, -28.8), 12, 11 }, { K.off - 0.01, V(-3.6, 0, -25.2), 9, 8 },
	}
	local function feet(t: number, T: number)
		for n, q in STEPS do
			local u = t - q[1]
			if u >= 0 and T < K.inside then
				local wide, at = q[3], q[2]
				if once(T, q[1]) then
					-- (what he kicks up stays behind him; the first is before the lens: a little, low, and to his side)
					dust.at = CF(at + (if n == 1 then V(5, 0.1, -2) else V(0, 0.5, 3)))
					dust:burst(if n == 1 then 2 else 5 + floor(q[4] * 0.6))
				end
				local k = E.out3(F.span(0, 0.09, u))
				crack.add(CF(at + V(0, 0.05 + 0.006 * n, 0)) * A(0, n * 1.3, 0), V(wide * k, 1, wide * k))
				for i = 1, q[4] do
					-- plates stand up round the place, the near ones more, and stay so; a few pieces fly
					local id = n * 40 + i
					local a = i / q[4] * 2 * pi + 0.5 * hs(id, 61)
					local r = wide * (0.2 + 0.26 * h(id, 62))
					local s = wide * (0.16 + 0.15 * h(id, 63))
					local rise = F.settle(u - 0.012 * i, 5, 9)
					local tip = rad(10 + 26 * h(id, 64)) * rise
					slab.add(CF(at + V(sin(a) * r, 0.05 + s * 0.22 * rise, cos(a) * r)) * A(0, a, 0) * A(-tip, h(id, 65) * 3, 0), V(s, s, s), F.times(ROAD, 0.85 + 0.4 * h(id, 66)))
				end
				for i = 1, floor(q[4] * 0.9 * many) do
					local id = n * 70 + i
					local a = h(id, 71) * 2 * pi
					local back = if n == 2 or n == 3 or n == 5 then V(0, 0, 16) else V(0, 0, 0)
					local s = 0.35 + 0.9 * h(id, 72)
					local cf = thrown(at + V(sin(a), 0.4, cos(a)), V(sin(a) * 16, 22 + 24 * h(id, 73), cos(a) * 16) + back, s, u, id, 0.1 * s)
					if cf then
						slab.add(cf, V(s, s * 1.6, s), F.times(ROAD, 0.8 + 0.4 * h(id, 74)))
					end
				end
			end
		end
		-- (the slide: two furrows from where he came down to where he is, and what his boots and his blade strike from it)
		if t > K.land + 0.02 and T < K.inside then
			local p = X.way(min(t, 5.08))
			local a = X.way(K.land + 0.02)
			local far = (p - a) * V(1, 0, 1)
			if far.Magnitude > 0.2 then
				for i = -1, 1, 2 do
					crack.add(CFrame.lookAt(V(a.X, 0.07, a.Z) + far / 2, V(p.X, 0.07, p.Z)) * CF(i * 0.9 - 0.2, 0, 0) * A(0, i, 0), V(far.Magnitude * 0.62, 1, far.Magnitude * 0.62))
				end
			end
		end
		sparks.rate = if t > 4.78 and t < 5.0 then 60 else 0
		if sparks.rate > 0 then
			local _, p = blade(t)
			sparks.at = CF(p.X, 0.2, p.Z)
		end
		dust.rate = if (t > 4.76 and t < 5.0) or (t > 2.72 and t < 3.0) then 26 else 0
		if dust.rate > 0 then
			dust.at = CF(X.P.X, 0.4, X.P.Z - 0.6)
		end
	end

	-- ── it all runs together; and after the white, a few pieces in the dark ──
	local heart = X.glow(9, PALE, 1)
	local function gather(T: number)
		local k = F.span(K.gather - 0.25, K.white, T)
		heart(if k > 0 and T < K.title then X.P else nil, E.into(k), 1.5)
		if k > 0 and T < K.title then
			for i = 1, floor(64 * many) do
				local born = K.gather - 0.25 + 0.34 * h(i, 81)
				local a = (T - born) / (0.16 + 0.1 * h(i, 82))
				if a > 0 and a < 1 then
					local d = (hv(i + 300) * V(1, 1, 1.4)).Unit
					local r = (16 + 22 * h(i, 83)) * (1 - E.into(a)) + 1
					local long = 2 + 7 * a
					sliver.add(F.along(X.P + d * r, d, V(0, 1, 0)), V(3.4, long, 3.4), F.mix(DEEP, PALE, a), 0.9 - 0.85 * a)
				end
			end
		end
		if T >= K.title then
			local cam = X.cam
			for i = 1, floor(16 * max(0.7, many)) do
				local p = V(26 * hs(i, 91), 13 * hs(i, 92), -18 - 16 * h(i, 93)) + V(hs(i, 94), 0.6 * hs(i, 95), 1.5) * (T - K.title) * 2
				local s = 0.5 + 1.6 * h(i, 96)
				if i % 3 == 0 then
					sliver.add(cam * CF(p) * A(i, i * 2 + T * 0.5, T * 0.4 * hs(i, 97)), V(s * 1.5, s * 1.4, s * 1.5), F.mix(RIM, DEEP, h(i, 98)), 0.35)
				else
					scale.add(cam * CF(p) * A(i + T * 0.6 * hs(i, 97), i * 2, T * 0.5), s, C.hide)
				end
			end
		end
	end

	local Q: any = { blade = blade }
	function Q.at(t: number, T: number)
		if T < WAS then
			WAS = T
		end
		rip(t)
		trail(t, T)
		fill(t, T)
		crescent(T)
		blow(t, T)
		feet(t, T)
		gather(T)
		WAS = T
	end
	return Q
end
return Cut
