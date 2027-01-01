--!native
--!optimize 2
--[[
	THE TEAR (film "bridge"): a rip in the world, across the road. A hairline runs up and down through the air; then it gives
	way, one stretch after the other, like cloth under strain, and its edges peel back. Where: Plan.GATE, when: Plan.T.
		local G = Tear.new(kit, X)        X: kit, low, n, pile; X.eye (where the lens is now; without it a place before it)
		G.at(t, T)
		G.inside(p, t?) -> boolean        is this place within its opening
		G.glow(t) -> Color3, number       what it throws on everything: 0..1, now and then a little more
		G.edge(y, t) -> left, right       its two edges at the height y (world), in its own x; G.frame: its own frame
		Tear.through(p, eye) -> Vector3, number    a place behind it, as it is seen in its opening: where on it, and how small
	DEPTH. It is no picture and no box behind a hole: what lies in it are ragged curtains, each further back than the last,
	with a dim lit hem. Where the line from the lens to each hem goes through the opening is worked out for every moment,
	so they shift behind each other as the lens moves, and from the side there is nothing behind it.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local V, CF, C3, rgb = Vector3.new, CFrame.new, Color3.new, Color3.fromRGB
local A = CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, floor, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.floor, math.sqrt
local E, h, hs, hv = F.ease, F.h, F.hs, F.hv
local T, C, GATE = Plan.T, Plan.C, Plan.GATE

local Tear: any = {}
local FRAME = CF(GATE.at) * A(0, GATE.yaw, 0)
local FOOT, TOP = GATE.foot - GATE.at.Y, GATE.foot - GATE.at.Y + GATE.high -- (in its own frame)
local TALL = TOP - FOOT
Tear.frame = FRAME

function Tear.through(p: Vector3, eye: Vector3): (Vector3, number)
	local q, e = FRAME:PointToObjectSpace(p), FRAME:PointToObjectSpace(eye)
	local z = max(3, e.Z - 0.5)
	local k = z / (z - min(-0.1, q.Z)) -- (how near to the lens the opening is, of the whole way)
	return FRAME * (e + (q - e) * k + V(0, 0, if e.Z < 3.5 then 0.5 else 0)), k
end

-- ═════ ITS LINE ═════
-- how wide it is at a height (0 its foot .. 1 its top), of half its widest
local WIDE = F.at({ { 0, 0.42 }, { 0.1, 0.66 }, { 0.3, 0.97 }, { 0.45, 1 }, { 0.62, 0.78 }, { 0.8, 0.44 }, { 0.93, 0.16 }, { 1, 0 } })
local LEAN = F.at({ { 0, -3 }, { 0.25, 1.5 }, { 0.5, -1 }, { 0.75, 3.5 }, { 1, 8 } })
-- the rip itself, as it stands: each side frayed in its own way
local function torn(u: number, s: number): number
	local i = floor(u * 31 + 0.5)
	local big = math.noise(u * 4.2, s * 3.1, 0.5) * 9
	local small = (if i % 2 == 0 then 1 else -1) * (0.5 + 2.1 * h(i, 20 + s)) + 1.2 * hs(i, 30 + s)
	return (big + small) * min(1, u * 9, (1 - u) * 6)
end
-- the jolts that go through it: when the hand comes, strikes, shoves, and is thrown back in
local JOLTS = { { T.burst, 5.5, 0.16, 5.5 }, { T.slam, 2.4, 0.16, 6 }, { T.push, 2.6, 0.2, 5 }, { T.lift, 1.2, 0.14, 6 }, { T.hit, 2, 0.1, 8 }, { T.blast, 2.5, 0.16, 6 }, { T.gone - 0.1, -8, 0.24, 3.6 } }
local function jolt(t: number, u: number): number
	local s = 0
	for _, j in JOLTS do
		local k = t - j[1] - abs(u - 0.42) * 0.09
		if k > 0 and k < 1.2 then
			s += j[2] * exp(-k / j[3]) * cos(2 * pi * j[4] * k)
		end
	end
	return s
end
-- one height of it: all that stays the same there
local function place(u: number): any
	local far = abs(u - 0.36) * 1.5 -- (the crack runs from there, up and down)
	return {
		u = u, lean = LEAN(u), wide = WIDE(u), far = far, give = T.tear + 0.24 * far + 0.07 * h(floor(u * 9), 41) + 0.02 * hs(floor(u * 31 + 0.5), 42),
		[-1] = torn(u, -1), [1] = torn(u, 1),
	}
end
-- how far it has given way there: nothing, a hair, open
local function open(t: number, q: any): number
	local hair = E.out((t - T.crack - q.far * 0.1) / 0.03)
	if hair <= 0 then
		return 0
	end
	local k = (t - q.give) / (T.open - T.tear - 0.2)
	-- (it gives, catches once, gives on and goes a little too far)
	local rip = if k <= 0 then 0 elseif k < 0.35 then 0.34 * E.out3(k / 0.35) elseif k > 3 then 1 else 0.34 + 0.66 * (1 - exp(-(k - 0.35) * 4.2) * cos((k - 0.35) * 5.2))
	return 0.012 * hair * (1 + 0.6 * sin(q.u * 60 + t * 40)) + rip
end
-- its two edges there, and how open it is
local function edges(t: number, q: any): (number, number, number)
	local k = open(t, q)
	if k <= 0 then
		return q.lean * 0.6, q.lean * 0.6, 0
	end
	local u = q.u
	local live = min(1, k)
	local w = q.wide * (GATE.wide / 2 * k + jolt(t, u) * live)
	local mid, least = q.lean * (0.6 + 0.4 * live), 0.16 * min(1, k * 90)
	local a, b = 0.5 * live, 0.3 * live
	local beat = b * sin(t * 15 + u * 41)
	return mid - max(w + q[-1] * live + a * sin(t * 6.1 + u * 17 - 2) + beat, least), mid + max(w + q[1] * live + a * sin(t * 6.1 + u * 17 + 2) + beat, least), k
end

-- the curtains behind it: how deep, and how dark
local DEEP = {
	{ z = 9, hem = rgb(70, 74, 168), body = rgb(20, 18, 46), wide = 0.94 },
	{ z = 26, hem = rgb(58, 44, 138), body = rgb(15, 12, 35), wide = 0.96 },
	{ z = 58, hem = rgb(44, 32, 102), body = rgb(10, 8, 25), wide = 1.06 },
	{ z = 120, hem = rgb(30, 22, 72), body = rgb(7, 5, 17), wide = 1.3 },
}
local BACK = rgb(3, 2, 7)
local LIFT = 0.34 -- (what is in it goes uphill from us)

function Tear.new(kit: any, X: any): any
	local low = X.low
	local G: any = { frame = FRAME }
	local ROWS = if low then 20 else 32
	local us, rows = {}, {}
	for i = 1, ROWS do
		us[i] = (i - 1) / (ROWS - 1)
		rows[i] = place(us[i])
	end
	local lefts, rights, opens = table.create(ROWS, 0), table.create(ROWS, 0), table.create(ROWS, 0)
	-- (an edge as it is in this frame, at any height)
	local function edge(u: number, s: number): number
		local x = clamp(u, 0, 1) * (ROWS - 1)
		local i = min(floor(x), ROWS - 2)
		local list = if s < 0 then lefts else rights
		return list[i + 1] + (list[i + 2] - list[i + 1]) * (x - i)
	end

	-- ── what the shapes are like; where their corners are is said in every moment ──
	local function grid(rows: number, cols: number, colorOf: (number, number) -> Color3, gap: number?): any
		local m = { v = {}, t = {}, c = {} }
		for i = 1, rows do
			for j = 1, cols do
				table.insert(m.v, V(j * 0.01, i * 0.01, 0))
				table.insert(m.c, colorOf(i, j))
			end
		end
		for i = 1, rows - 1 do
			if i == gap then
				continue
			end
			for j = 1, cols - 1 do
				local a = (i - 1) * cols + j
				for _, k in { a, a + 1, a + cols + 1, a, a + cols + 1, a + cols } do
					table.insert(m.t, k)
				end
			end
		end
		return m
	end
	-- the inside: across it, from its left edge over the hems of the four curtains to the middle, and out again
	local N = #DEEP
	local HALF = N * 3 + 1
	local colors = {}
	for n, d in DEEP do
		colors[(n - 1) * 3 + 1], colors[(n - 1) * 3 + 2], colors[(n - 1) * 3 + 3] = d.body, d.body, d.hem
	end
	colors[HALF] = BACK
	local depth = grid(ROWS, HALF * 2, function(i, j)
		local k = if j <= HALF then j else HALF * 2 + 1 - j
		local c = colors[k]
		if k % 3 == 0 and k < HALF then -- (a hem isn't lit everywhere)
			local n = 0.5 + 0.9 * math.noise(i * 0.37, k * 2.3, if j <= HALF then 1 else 5)
			c = F.mix(colors[k - 1], c, clamp(n, 0, 1))
		end
		return F.times(c, 1)
	end)
	local void = kit:live("tearDepth", depth, { box = V(150, 170, 40), grid = { ROWS, HALF * 2 }, mat = "Neon" })
	-- the peeled edges: each side's own rows; what was sky is their outside
	local LIPS = 5
	local flaps = kit:live("tearLips", grid(ROWS * 2, LIPS, function(i, j)
		local u = us[(i - 1) % ROWS + 1]
		local sky = F.mix(C.haze, C.sky, clamp(u * 1.5 - 0.1, 0, 1))
		local k = (j - 1) / (LIPS - 1)
		local tone = 0.3 + 0.42 * k + 0.22 * hs(i * 3 + j, 50)
		return F.mix(F.mix(C.deep, C.dark, 0.55), F.times(sky, tone), E.io(k * 1.5))
	end, ROWS), { box = V(190, 190, 90), grid = { ROWS * 2, LIPS, ROWS }, mat = "SmoothPlastic" })
	-- what burns along them: thin, and not everywhere
	local hot = kit:live("tearHem", grid(ROWS * 2, 3, function(i, j)
		local k = if j == 2 then 1 else 0.12
		return F.times(F.mix(C.rim, C.pale, if j == 2 then 0.45 * h(i, 60) else 0), k)
	end, ROWS), { box = V(190, 190, 90), grid = { ROWS * 2, 3, ROWS }, mat = "Neon" })

	-- ── pieces of the sky that came off and hang there ──
	local Shapes = kit.Shapes
	if not Shapes.has("tearShard1") then
		local S = Shapes.tools
		for n = 1, 2 do
			Shapes.add("tearShard" .. n, function()
				local m = S.new()
				local out = {}
				local count = 5 + n
				for i = 1, count do
					local a = (i + 0.35 * hs(i, 70 + n)) / count * 2 * pi
					local r = 0.5 * (0.5 + 0.5 * h(i, 72 + n))
					out[i] = V(cos(a) * r * (if n == 1 then 0.62 else 0.8), sin(a) * r, 0.03 * hs(i, 74 + n))
				end
				for i, p in out do
					local q = out[i % count + 1]
					local a, b = p * 0.86 + V(0, 0, 0.035), q * 0.86 + V(0, 0, 0.035)
					local d = V(0, 0, 0.05)
					local sh = 0.6 + 0.3 * h(i, 76 + n)
					S.flat(m, { a, b, V(0.03, 0.02, 0.05) }, { sh * 0.8, sh, 0.62 })
					S.flat(m, { p, q, b, a }, { 1, 1, sh, sh }) -- (its cut edge)
					S.flat(m, { q - d, p - d, V(0.02, 0, -0.07) }, { 0.5, 0.42, 0.4 })
					S.flat(m, { q, p, p - d, q - d }, 0.8)
				end
				return m
			end)
		end
		-- a small rip beside the great one: dark, with a thin lit rim on one side
		Shapes.add("tearSlit", function()
			local m = S.new()
			local last: any = nil
			for i = 0, 12 do
				local u = i / 12
				local w = 0.5 * sin(pi * u) ^ 0.7 * (0.55 + 0.45 * h(i, 80)) + 0.01
				local x = 0.35 * (math.noise(u * 5, 3, 1) + 0.3 * hs(i, 81))
				local ring = {}
				for k, q in { { -1.25, 0.1, 0 }, { -1, 0.95, 0.02 }, { -0.8, 0.06, 0 }, { 1, 0.03, 0 } } do
					ring[k] = S.vert(m, V(x + q[1] * w, u - 0.5, q[3]), F.times(C.rim, q[2] * (0.4 + 0.6 * h(i, 82))))
				end
				if last then
					for k = 1, 3 do
						S.quad(m, last[k], last[k + 1], ring[k + 1], ring[k])
					end
				end
				last = ring
			end
			return m
		end)
		-- air that is bent: a bow of it, thin, with no beginning and no end
		Shapes.add("tearAir", function()
			local m = S.new()
			local last: any = nil
			for i = 0, 20 do
				local u = i / 20
				local a = (u - 0.5) * 2.1
				local w = sin(pi * u) * 0.055 * (0.7 + 0.5 * h(i, 90))
				local r = 0.5 + 0.02 * math.noise(u * 6, 2, 2)
				local ring = {
					S.vert(m, V(cos(a) * (r - w), sin(a) * (r - w), 0), 0.5),
					S.vert(m, V(cos(a) * r, sin(a) * r, w * 0.9), 1),
					S.vert(m, V(cos(a) * (r + w), sin(a) * (r + w), 0), 0.5),
				}
				if last then
					S.quad(m, last[1], last[2], ring[2], ring[1])
					S.quad(m, last[2], last[3], ring[3], ring[2])
				end
				last = ring
			end
			return m
		end)
	end
	local shard = {}
	for n = 1, 2 do
		shard[n] = X.pile({ mesh = "tearShard" .. n, n = if low then 6 else 16, mat = "Glass", color = C.haze, shine = 0.25, fixed = true, cast = false, like = "CornerWedge" })
	end
	local slit = X.pile({ mesh = "tearSlit", n = if low then 4 else 9, mat = "Neon", color = C3(1, 1, 1), fixed = true, cast = false })
	local air = X.pile({ mesh = "tearAir", n = if low then 4 else 10, mat = "Glass", color = C.pale, clear = 0.9, fixed = true, cast = false, only = true })
	local LOOSE = {}
	for i = 1, shard[1].def.n * 2 do
		local s = if i % 2 == 0 then 1 else -1
		local u = 0.1 + 0.86 * ((i - 0.5) / (shard[1].def.n * 2)) + 0.03 * hs(i, 1)
		local size = (3.2 + 8.5 * h(i, 2) ^ 2) * (if low then 1.2 else 1)
		LOOSE[i] = {
			s = s, u = u, size = V(size * (0.8 + 0.4 * h(i, 3)), size * (1 + 0.7 * h(i, 4)), size * 1.1), far = 5 + 21 * h(i, 5) ^ 1.3, z = 1 + 13 * h(i, 6), w = hv(i + 300), a = h(i, 7) * 6, spin = 0.35 * hs(i, 8), t = T.tear + 0.24 * abs(u - 0.36) * 1.5 + 0.05 + 0.06 * h(i, 9),
			color = F.mix(F.mix(C.haze, C.sky, clamp(u * 1.5 - 0.1, 0, 1)), C.pale, 0.25 * h(i, 10)), n = i % 2 + 1,
		}
	end
	local SLITS = {}
	for i = 1, slit.def.n do
		local s = if i % 2 == 0 then 1 else -1
		local u = 0.14 + 0.76 * (i - 0.5) / slit.def.n
		SLITS[i] = { s = s, u = u, long = 9 + 15 * h(i, 11), a = s * (-0.5 - 0.7 * h(i, 12)) * (if u < 0.4 then -1 else 1), t = T.tear + 0.12 + 0.24 * h(i, 13) }
	end

	-- ── sparks of it, threads of lightning, dust ──
	local arcs = {}
	for i = 1, if low then 2 else 5 do
		arcs[i] = kit:beam({ emission = 0.9 })
	end
	local motes = kit:emitter({ tex = "glow", colors = { C.pale, C.rim, C.deep }, size = { { 0, 0.9 }, { 0.3, 0.7 }, { 1, 0 } }, clear = { { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }, life = { 0.35, 0.9 }, speed = { 3, 17 }, spread = { 70, 70 }, drag = 2, accel = V(0, 5, 0), box = V(1, 1, 1), emission = 0.9, squash = 0.5 })
	local smoke = kit:emitter({ tex = "smoke", colors = { F.times(C.deep, 0.55), C.dark }, size = { { 0, 5 }, { 1, 15 } }, clear = { { 0, 1 }, { 0.2, 0.72 }, { 1, 1 } }, life = { 0.7, 1.3 }, speed = { 2, 9 }, spread = { 50, 50 }, drag = 1, spin = { -40, 40 }, box = V(1, 1, 1), emission = 0 })
	local dust = kit:emitter({ tex = "smoke", colors = { F.times(C.haze, 0.82), F.times(C.haze, 0.6) }, size = { { 0, 4 }, { 0.4, 11 }, { 1, 19 } }, clear = { { 0, 1 }, { 0.14, 0.62 }, { 0.5, 0.82 }, { 1, 1 } }, life = { 0.35, 0.8 }, speed = { 18, 52 }, spread = { 24, 24 }, drag = 2.2, accel = V(0, 4, 0), spin = { -60, 60 }, box = V(60, 1, 5), emission = 0 })

	function G.edge(y: number, t: number): (number, number)
		local a, b = edges(t, place(clamp((y - GATE.foot) / GATE.high, 0, 1)))
		return a, b
	end
	local now = 0
	function G.inside(p: Vector3, t: number?): boolean
		local q = FRAME:PointToObjectSpace(p)
		local u = (q.Y - FOOT) / TALL
		if u <= 0 or u >= 1 then
			return false
		end
		local a, b = edges(t or now, place(u))
		return q.X > a and q.X < b
	end
	-- how strongly it burns
	local function power(t: number): number
		if t < T.crack or t > T.inside + 0.1 then
			return 0
		end
		local k = 0.14 * F.io(T.crack, T.tear, t) + 0.34 * F.io(T.tear, T.open, t) + 0.75 * F.hit(t - T.tear, 0.1) + 0.3 * F.hit(t - T.burst, 0.12) + 0.14 * F.hit(t - T.push, 0.15) + 0.3 * F.hit(t - T.blast, 0.14) + 0.4 * F.hit(t - T.gone + 0.12, 0.2) + 0.25 * F.io(T.off, T.dive, t)
		return k * (0.9 + 0.1 * sin(t * 37) * sin(t * 23 + 1))
	end
	function G.glow(t: number): (Color3, number)
		local k = power(t)
		return F.mix(F.mix(C.deep, C.rim, clamp(0.4 + k, 0, 1)), C.pale, clamp(k - 0.6, 0, 0.5)), k
	end

	-- the hems of the curtains, each side, from the foot to the top (in the tear's own frame, as far behind it as they are)
	local FINE = 72
	local hems = {}
	for n, d in DEEP do
		hems[n] = { [-1] = {}, [1] = {} }
		for k = 0, FINE do
			local u = k / FINE
			for _, s in { -1, 1 } do
				local w = WIDE(u) * GATE.wide / 2 * d.wide + (math.noise(u * 5 + n * 3, s * 2, n) * 9 + 3 * math.noise(u * 17, s * 5, n) + 1.6 * sin((u * 23 + n * 5) * 2.6)) * min(1, u * 6, (1 - u) * 5)
				hems[n][s][k + 1] = LEAN(u) + s * max(0, w)
			end
		end
	end
	local function hem(n: number, y: number, t: number): (number, number)
		local u = (y - FOOT) / TALL
		if u <= 0 or u >= 1 then
			local x = LEAN(clamp(u, 0, 1))
			return x, x
		end
		local x = u * FINE
		local i = min(floor(x), FINE - 1)
		local a, b = hems[n][-1], hems[n][1]
		local k = x - i
		local sway = 0.5 * sin(t * 1.7 + n * 2 + u * 9)
		return a[i + 1] + (a[i + 2] - a[i + 1]) * k + sway, b[i + 1] + (b[i + 2] - b[i + 1]) * k + sway
	end
	local pv, lv, hv2 = table.create(ROWS * HALF * 2, V(0, 0, 0)), table.create(ROWS * 2 * LIPS, V(0, 0, 0)), table.create(ROWS * 6, V(0, 0, 0))
	local soft = {} -- (how far the light of a hem reaches)
	for i = 1, ROWS do
		soft[i] = {}
		for n = 1, N * 2 do
			soft[i][n] = 1.1 + 1.8 * h(i, n + 200)
		end
	end
	-- the flaps, each as it is cut
	local cut = {}
	for s = 0, 1 do
		for i = 1, ROWS do
			local id = i * 2 + s
			local q: any = { long = (3 + 5.5 * h(id, 101) + (if h(id, 102) > 0.7 then 7.5 else 0)) * (0.55 + 0.45 * min(1, us[i] * 3.5)) * min(1, (1 - us[i]) * 7), bend = 1.9 + 0.5 * hs(id, 103) }
			for j = 0, LIPS - 1 do
				q[j + 1] = if j > 0 then hs(id * 5 + j, 104) * 1.5 else 0
			end
			cut[s * ROWS + i] = q
		end
	end

	local function inner(t: number)
		local eye = FRAME:PointToObjectSpace(X.eye or V(0, 9, 30))
		local ez = max(4, eye.Z)
		for i = 1, ROWS do
			local y = FOOT + us[i] * TALL
			local a, b = lefts[i], rights[i]
			local row = (i - 1) * HALF * 2
			local flat = 0
			for n = 1, N do
				local z = DEEP[n].z
				local s = (ez + z) / ez
				-- where the line from the lens through this row comes to the curtain
				local yd = eye.Y + (y - eye.Y) * s - LIFT * z
				local l, r = hem(n, yd, t)
				l, r = eye.X + (l - eye.X) / s, eye.X + (r - eye.X) / s
				l, r = clamp(l, a, b), clamp(r, a, b)
				if l > r then
					l = (l + r) / 2
					r = l
				end
				local w = min(soft[i][n] / sqrt(s), l - a)
				local k = (n - 1) * 3
				flat = -0.04 * k
				pv[row + k + 1], pv[row + k + 2], pv[row + k + 3] = V(a, y, flat), V(l - w, y, flat), V(l, y, flat)
				w = min(soft[i][n + N] / sqrt(s), b - r)
				local o = HALF * 2 - k
				pv[row + o], pv[row + o - 1], pv[row + o - 2] = V(b, y, flat), V(r + w, y, flat), V(r, y, flat)
				a, b = l, r
			end
			pv[row + HALF], pv[row + HALF + 1] = V(a, y, flat - 0.1), V(b, y, flat - 0.1)
		end
		void:set(FRAME, pv)
	end
	local function rim(t: number, lit: number)
		local wind = 0.25 + 0.75 * F.hit(t - T.burst, 0.5) + 0.8 * F.hit(t - T.blast, 0.4) + 0.5 * F.hit(t - T.tear, 0.5)
		for s = 0, 1 do
			local side = s * 2 - 1
			local list = if s == 0 then lefts else rights
			for i = 1, ROWS do
				local u, e, k = us[i], list[i], clamp(opens[i], 0, 1)
				local y = FOOT + u * TALL
				-- a flap: long ones between short ones, curled toward us and over; they beat in what comes out of it
				local q = cut[s * ROWS + i]
				local peel = k * k
				local long = q.long * peel
				local wave = (0.5 * sin(t * 9 + i * 0.8 + s * 2) + 0.35 * sin(t * 21 + i * 1.7)) * wind
				local droop = long * (if u > 0.5 then 0.35 else -0.12)
				local row = (s * ROWS + i - 1) * LIPS
				for j = 0, LIPS - 1 do
					local x = j / (LIPS - 1)
					local bend = x * q.bend + wave * x * x
					-- (out from the edge, first toward us, then back over the sky)
					lv[row + j + 1] = V(e + side * (long * (1 - cos(bend)) * 0.75 - 0.25), y - droop * x * x + q[j + 1] * peel, 0.25 + long * sin(bend) * 0.62)
				end
				-- the burning hem: runs along it in short stretches
				local run = math.noise(u * 7 + side * 3, t * 2.3, side * 4) + 0.35 * math.noise(u * 23, t * 7, side) + 0.18
				local w = (0.1 + (if run > 0 then 0.62 * run ^ 1.2 * (0.5 + lit) else 0)) * clamp(k * 6, 0.35, 1) * min(1, 0.25 + (1 - u) * 6)
				local b = (s * ROWS + i - 1) * 3
				hv2[b + 1], hv2[b + 2], hv2[b + 3] = V(e - w, y, 0.34), V(e, y, 0.62), V(e + w, y, 0.34)
			end
		end
		flaps:set(FRAME, lv)
		local c = F.times(C3(1, 1, 1), clamp(0.55 + 0.75 * lit, 0, 1))
		hot:set(FRAME, hv2, c)
	end

	function G.at(t: number, clock: number?)
		now = t
		local k = power(t)
		if t < T.crack or (clock or t) > T.inside then
			void:off()
			flaps:off()
			hot:off()
			for _, b in arcs do
				b:off()
			end
			motes.rate, smoke.rate, dust.rate = 0, 0, 0
			return
		end
		for i = 1, ROWS do
			lefts[i], rights[i], opens[i] = edges(t, rows[i])
		end
		inner(t)
		rim(t, k)

		-- the loose pieces: thrown off where it rips, then they hang and turn
		for _, q in LOOSE do
			local u = t - q.t
			if u > 0 then
				local out = E.out3(u / 0.5)
				local e = edge(q.u, q.s)
				local p = FRAME * V(e + q.s * q.far * (0.15 + 0.85 * out + 0.05 * sin(t * 1.3 + q.a)), FOOT + q.u * TALL + 2.5 * sin(t * 0.9 + q.a) + 5 * out * (q.u - 0.3), 1 + q.z * out)
				-- (when something goes through, they are drawn along)
				p += (FRAME * V(0, 0, 0) - p) * 0.16 * F.bump(T.thrown, T.gone - 0.06, T.gone + 0.1, T.off, t)
				shard[q.n].add(CF(p) * CFrame.fromAxisAngle(q.w, q.a + q.spin * t * 2 + 5 * (1 - exp(-u * 3)) * q.spin), q.size * E.out(u / 0.05), q.color, 0.12)
			end
		end
		for i, q in SLITS do
			local u = E.out3((t - q.t) / 0.12)
			if u > 0 then
				local e = edge(q.u, q.s)
				local flick = 0.75 + 0.25 * sin(t * 11 + i * 2)
				slit.add(FRAME * CF(e + q.s * (q.long * 0.34 + 2), FOOT + q.u * TALL, 0.4) * A(0, 0, q.a), V(q.long * 0.13 * flick * (if q.s > 0 then -1 else 1), q.long * u, 1), F.times(C3(1, 1, 1), 0.45 + 0.5 * k))
			end
		end
		-- the air round it, bent in bows that widen and go
		for i = 1, air.def.n do
			local life = 0.9
			local u = ((t - T.tear) / life + i / air.def.n) % 1
			local born = t - u * life
			if born > T.tear + 0.02 then
				local a = (if i % 2 == 0 then 0 else pi) + 0.5 * hs(i, 110)
				local far = 1 + 0.55 * E.out(u)
				air.add(FRAME * CF(0, 4, 2 + 5 * h(i, 111)) * A(0, 0, a), V(64 * far, 96 * far, 30), nil, 1 - 0.13 * sin(pi * u))
			end
		end
		-- its blow over the road
		local w = t - T.wave
		if w > 0 and w < 0.5 then
			local z = -62 + 250 * w
			dust.at, dust.rate = CF(0, 0.8, z) * A(pi / 2.6, 0, 0), 190 * (1 - w / 0.5)
		else
			dust.rate = 0
		end
		-- threads of lightning that leap from edge to edge, each for a moment
		for i, b in arcs do
			local beat = floor(t * 13 + i * 0.37)
			local id = beat * 7 + i
			if h(id, 120) < 0.3 + 0.6 * k then
				local u0 = 0.06 + 0.82 * h(id, 121)
				local u1 = clamp(u0 + 0.13 * hs(id, 122) + 0.06, 0.03, 0.95)
				local s = if h(id, 123) < 0.5 then -1 else 1
				local over = h(id, 124) < 0.22
				local p0 = FRAME * V(edge(u0, s), FOOT + u0 * TALL, 1)
				local p1 = FRAME * V(edge(u1, if over then -s else s), FOOT + u1 * TALL, 1.6)
				local d = (p1 - p0).Magnitude
				local bend = V(hs(id, 125) * d * 0.5, d * 0.4 * hs(id, 126), 0)
				local age = (t * 13 + i * 0.37) % 1
				b:set(p0, p1, bend, V(-bend.X, bend.Y, 0), 0.34 * (1 - age * 0.6), 0.12, F.mix(C.rim, C.pale, h(id, 127)), 0.15 + 0.6 * age)
			else
				b:off()
			end
		end
		-- embers of it off the edges, dark breath out of it
		local beat = floor(t * 30)
		local u = 0.05 + 0.8 * h(beat, 130)
		local s = if h(beat, 131) < 0.5 then -1 else 1
		motes.at = FRAME * CF(edge(u, s), FOOT + u * TALL, 1.5) * A(0, 0, -s * 1.1)
		motes.rate = 34 + 130 * clamp(k - 0.4, 0, 1)
		smoke.at = FRAME * CF(edge(u, -s) * 0.9, FOOT + u * TALL * 0.8, 0.8) * A(pi / 2, 0, 0)
		smoke.rate = (9 + 30 * F.hit(t - T.burst, 0.2) + 24 * F.hit(t - T.blast, 0.2)) * F.io(T.tear, T.open, t)
	end
	return G
end
return Tear
