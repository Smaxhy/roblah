--!native
--!optimize 2
--[[
	THE GATE (film "bridge"): it begins as a rip, a hairline up and down through the air that gives way, and what was behind
	it spins it open: a Gate of this world, a blue whirlpool standing on its edge, as tall as a tower. (The owner: "make the
	cutscene gate look more like a dungeon gate".) Arms of light wind in toward a dark eye, and out of the eye comes the
	hand. Where: Plan.GATE, when: Plan.T. The city's own Gates: client/GateVfx.
		local G = Tear.new(kit, X)        X: kit, low, n, pile; X.eye (where the lens is now; without it a place before it)
		G.at(t, T)
		G.inside(p, t?) -> boolean        is this place within its opening
		G.glow(t) -> Color3, number       what it throws on everything: 0..1, now and then a little more
		G.edge(y, t) -> left, right       its two edges at the height y (world), in its own x; G.frame: its own frame
		Tear.through(p, eye) -> Vector3, number    a place behind it, as it is seen in its opening: where on it, and how small
	DEPTH. Every ring of it lies further back than the one outside it. Where the eye is seen in it is worked out from the
	lens for every moment, so its rings shift behind each other as the lens moves, and from the side there is nothing
	behind it. Each ring of corners is also turned against the next: so its arms are drawn by the mesh's own colors, sharp,
	with few corners.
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
local MID, HIGH, BROAD = (TOP + FOOT) / 2, TALL / 2, GATE.wide / 2 -- (its middle, and half its height and breadth)
Tear.frame = FRAME

function Tear.through(p: Vector3, eye: Vector3): (Vector3, number)
	local q, e = FRAME:PointToObjectSpace(p), FRAME:PointToObjectSpace(eye)
	local z = max(3, e.Z - 0.5)
	local k = z / (z - min(-0.1, q.Z)) -- (how near to the lens the opening is, of the whole way)
	return FRAME * (e + (q - e) * k + V(0, 0, if e.Z < 3.5 then 0.5 else 0)), k
end

-- ═════ ITS LINE ═════
-- how wide it is at a height (0 its foot .. 1 its top), of half its widest: round, once it is open
local function WIDE(u: number): number
	local q = clamp(u, 0, 1) * 2 - 1
	return sqrt(max(0, 1 - q * q))
end
local LEAN = F.at({ { 0, -3 }, { 0.25, 1.5 }, { 0.5, -1 }, { 0.75, 3.5 }, { 1, 8 } }) -- (the rip's own line, before it spins open)
-- the rip itself, as it gives way: each side frayed in its own way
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
		u = u, lean = LEAN(u), wide = WIDE(u), far = far, give = T.tear + 0.2 * far + 0.05 * h(floor(u * 9), 41) + 0.02 * hs(floor(u * 31 + 0.5), 42),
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
	-- (it gives, catches once, is flung open and goes a little too far)
	local rip = if k <= 0 then 0 elseif k < 0.35 then 0.2 * E.out3(k / 0.35) elseif k > 3 then 1 else 0.2 + 0.8 * (1 - exp(-(k - 0.35) * 4.2) * cos((k - 0.35) * 5.2))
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
	local w = q.wide * (BROAD * k + jolt(t, u) * live)
	local m, least = q.lean * 0.6 * (1 - live), 0.16 * min(1, k * 90)
	-- (frayed while it rips; the spinning makes it round)
	local fray = live * (1 - 0.93 * E.io((live - 0.25) / 0.6))
	local a = 0.5 * live * min(1, u * 9, (1 - u) * 9)
	return m - max(w + q[-1] * fray + a * sin(t * 6.1 + u * 17 - 2), least), m + max(w + q[1] * fray + a * sin(t * 6.1 + u * 17 + 2), least), k
end

-- ═════ ITS COLORS ═════ (a Gate is blue; a little violet in some of its arms)
local INK, NAVY, DEEP, BLUE, SKY, PALE = rgb(2, 3, 10), rgb(7, 12, 42), rgb(17, 38, 132), rgb(38, 92, 226), rgb(122, 186, 255), rgb(214, 236, 255)
local VIOLET = rgb(104, 72, 232)
Tear.BLUE, Tear.PALE = BLUE, PALE
local function ramp(b: number, violet: number): Color3
	local blue = F.mix(BLUE, VIOLET, violet)
	if b < 0.35 then
		return F.mix(NAVY, F.mix(DEEP, VIOLET, violet * 0.3), b / 0.35)
	elseif b < 0.72 then
		return F.mix(F.mix(DEEP, VIOLET, violet * 0.3), blue, (b - 0.35) / 0.37)
	end
	return F.mix(blue, SKY, clamp((b - 0.72) / 0.28, 0, 1))
end
local ARMS = 6
local ARM = { 0.04, 0.09, 0.34, 0.1, 0.16, 0.34, 0.62, 1, 0.5, 0.2, 0.46, 0.1 } -- (across one arm: it swells to a bright edge and falls off; a finer line on each side of it)
local TWIST = 2.5 -- (how far an arm winds on its way in)
local SPIN = 2.3 -- (how fast it turns)
-- its rings: how far out of the whole way from the eye's rim (0) to its own (1); below 0: in the eye, of the eye's size
local RINGS = { { eye = 0 }, { eye = 0.66 }, { eye = 0.955 }, { s = 0 }, { s = 0.035 }, { s = 0.13 }, { s = 0.23 }, { s = 0.35 }, { s = 0.49 }, { s = 0.64 }, { s = 0.8 }, { s = 1 } }
-- how large its eye is, of the whole: it widens for what comes out of it, and for him
local function eyeOf(t: number): number
	return 0.3 + 0.34 * E.out3((t - T.burst + 0.06) / 0.16) * (1 - E.io((t - T.gone + 0.04) / 0.16)) + 0.42 * E.io((t - T.off) / (T.dive - T.off))
		+ 0.17 * F.bump(T.eyes - 0.2, T.eyes, T.lift, T.lift + 0.3, t) - 0.05 * F.hit(t - T.blast, 0.12) -- (the dark spreads for the eyes in it)
end
local function turned(t: number): number
	local k = max(0, t - T.tear)
	return SPIN * k + 2.6 * (1 - exp(-k * 3.4)) -- (flung round as it opens)
end

function Tear.new(kit: any, X: any): any
	local low = X.low
	local G: any = { frame = FRAME }
	local ROWS = if low then 20 else 32
	local rows = {}
	for i = 1, ROWS do
		rows[i] = place((i - 1) / (ROWS - 1))
	end
	local lefts, rights, opens = table.create(ROWS, 0), table.create(ROWS, 0), table.create(ROWS, 0)
	local mids, broads = table.create(ROWS, 0), table.create(ROWS, 0) -- (the same, said for a circle: where its middle is, how broad a whole turn would be)
	-- (an edge as it is in this frame, at any height)
	local function edge(u: number, s: number): number
		local x = clamp(u, 0, 1) * (ROWS - 1)
		local i = min(floor(x), ROWS - 2)
		local list = if s < 0 then lefts else rights
		return list[i + 1] + (list[i + 2] - list[i + 1]) * (x - i)
	end
	-- a place on it: p, q on a circle of 1, laid into its opening as it is now
	local function onto(p: number, q: number, z: number): Vector3
		local x = clamp((q + 1) / 2, 0, 1) * (ROWS - 1)
		local i = min(floor(x), ROWS - 2)
		local k = x - i
		local m = mids[i + 1] + (mids[i + 2] - mids[i + 1]) * k
		local b = broads[i + 1] + (broads[i + 2] - broads[i + 1]) * k
		return V(m + p * b, MID + q * HIGH, z)
	end

	-- ── what the shapes are like; where their corners are is said in every moment ──
	local function grid(across: number, cols: number, colorOf: (number, number) -> Color3, each: number?): any
		local m = { v = {}, t = {}, c = {} }
		for i = 1, across do
			for j = 1, cols do
				table.insert(m.v, V(j * 0.01, i * 0.01, 0))
				table.insert(m.c, colorOf(i, j))
			end
		end
		for i = 1, across - 1 do
			if each and i % each == 0 then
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
	-- the whirl: round it, and from its eye outward
	local STEP = if low then 2 else 1
	local SEGS = ARMS * #ARM / STEP
	local DEEPLY = #RINGS
	local cosOf, sinOf = {}, {}
	for i = 1, SEGS + 1 do
		local a = (i - 1) / SEGS * 2 * pi
		cosOf[i], sinOf[i] = cos(a), sin(a)
	end
	local whirl = kit:live("tearWhirl", grid(SEGS + 1, DEEPLY, function(i, j)
		local r = RINGS[j]
		local at = ((i - 1) % SEGS) * STEP
		local arm = floor(at / #ARM)
		local b = ARM[at % #ARM + 1]
		if r.eye then
			return if r.eye < 0.5 then INK elseif r.eye < 0.8 then F.mix(INK, NAVY, 0.15 + 0.5 * b) else F.mix(NAVY, DEEP, 0.7 * b)
		elseif r.s == 0 then -- (the rim of the eye: a thin bright line, not the same all round)
			return F.mix(DEEP, PALE, clamp(0.2 + 0.9 * b * (0.6 + 0.6 * h(arm, 62)), 0, 1))
		end
		local share = (0.72 + 0.4 * h(arm, 61)) * (0.8 + 0.5 * math.noise(at * 0.21, r.s * 3.4, arm * 1.7)) * (1 - 0.3 * r.s)
		return ramp(clamp(b * share + 0.1 * (1 - r.s) ^ 2, 0, 1), if arm % 3 == 1 then 0.6 else 0.08)
	end), { box = V(190, 190, 40), grid = { SEGS + 1, DEEPLY }, mat = "Neon" })
	-- its rim: a thin white-hot line, and tongues of it that are dragged round
	local ROUND = if low then 60 else 132
	local LICK = 5
	local rim = kit:live("tearRim", grid(ROUND + 1, LICK, function(i, j)
		local n = h((i - 1) % ROUND, 63)
		return if j == 1 then DEEP elseif j == 2 then F.mix(SKY, PALE, n) elseif j == 3 then F.mix(BLUE, SKY, 0.5 * n) elseif j == 4 then F.mix(DEEP, BLUE, 0.35 * n) else F.mix(NAVY, DEEP, 0.3 * n)
	end), { box = V(230, 230, 60), grid = { ROUND + 1, LICK }, mat = "Neon" })
	-- what it draws in: threads of light that wind from the rim into the eye, one after the other
	local THREADS, LONG = if low then 7 else 15, if low then 12 else 18
	local threads = kit:live("tearThreads", grid(THREADS * LONG, 3, function(i, j)
		local w = ((i - 1) % LONG) / (LONG - 1)
		return if j == 2 then F.mix(PALE, SKY, w) else F.mix(BLUE, DEEP, w)
	end, LONG), { box = V(190, 190, 50), mat = "Neon" }) -- (without meshes: none, the whirl has its arms)

	-- ── pieces of the sky that came off, carried round it ──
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
	local air = X.pile({ mesh = "tearAir", n = if low then 4 else 10, mat = "Neon", color = C.pale, clear = 0.94, fixed = true, cast = false, only = true })
	local LOOSE = {}
	for i = 1, shard[1].def.n * 2 do
		local size = (2.2 + 5.5 * h(i, 2) ^ 2) * (if low then 1.2 else 1)
		LOOSE[i] = {
			a = i * 2.39996, size = V(size * (0.8 + 0.4 * h(i, 3)), size * (1 + 0.7 * h(i, 4)), size * 1.1), far = 4 + 22 * h(i, 5) ^ 1.5, z = 1 + 13 * h(i, 6), w = hv(i + 300), turn = h(i, 7) * 6, spin = 0.35 * hs(i, 8),
			t = T.tear + 0.05 + 0.3 * h(i, 9), fast = 0.45 + 0.5 * h(i, 12),
			color = F.mix(F.mix(C.haze, C.sky, h(i, 11)), DEEP, 0.25 + 0.45 * h(i, 10)), n = i % 2 + 1,
		}
	end

	-- ── its glow on the air, sparks of it, threads of lightning, dust ──
	local halo = {}
	for i = 1, 6 do
		halo[i] = kit:beam({ emission = 1 })
	end
	local arcs = {}
	for i = 1, if low then 2 else 6 do
		arcs[i] = kit:beam({ emission = 0.9 })
	end
	local motes = kit:emitter({ tex = "glow", colors = { PALE, BLUE, DEEP }, size = { { 0, 0.9 }, { 0.3, 0.7 }, { 1, 0 } }, clear = { { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }, life = { 0.35, 0.9 }, speed = { 3, 17 }, spread = { 70, 70 }, drag = 2, accel = V(0, 5, 0), box = V(1, 1, 1), emission = 0.9, squash = 0.5 })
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
		return F.mix(F.mix(DEEP, F.mix(BLUE, SKY, 0.3), clamp(0.4 + k, 0, 1)), PALE, clamp(k - 0.6, 0, 0.5)), k
	end

	local wv, rv, tv = table.create((SEGS + 1) * DEEPLY, V(0, 0, 0)), table.create((ROUND + 1) * LICK, V(0, 0, 0)), table.create(THREADS * LONG * 3, V(0, 0, 0))
	-- where its eye is seen in it, on the circle of 1 (the deeper, the more it goes along with the lens; it leads a little uphill)
	local function gaze(): (number, number)
		local e = FRAME:PointToObjectSpace(X.eye or V(0, 9, 30))
		local x, y = 0.4 * e.X / BROAD, 0.4 * (e.Y - MID) / HIGH + 0.14
		local far = sqrt(x * x + y * y)
		local k = if far > 0.3 then 0.3 / far else 1
		return x * k, y * k
	end
	local sx, sy, eye = 0, 0, 0.3
	local function spot(r: number, a: number, z: number): Vector3
		return onto(r * cos(a) + sx * (1 - r), r * sin(a) + sy * (1 - r), z)
	end
	local function layWhirl(t: number, wound: number)
		local spin = turned(t)
		for j = 1, DEEPLY do
			local ring = RINGS[j]
			local r = if ring.eye then ring.eye * eye else eye + (1 - eye) * ring.s
			local a = spin - TWIST * wound * math.log(max(r, 0.12)) + 0.1 * sin(t * 3.1 - r * 7)
			local ca, sa = r * cos(a), r * sin(a)
			local ox, oy, z = sx * (1 - r), sy * (1 - r), -0.1 * (DEEPLY - j)
			for i = 1, SEGS + 1 do
				local c, s_ = cosOf[i], sinOf[i]
				wv[(i - 1) * DEEPLY + j] = onto(c * ca - s_ * sa + ox, s_ * ca + c * sa + oy, z)
			end
		end
		whirl:set(FRAME, wv)
	end
	local function layRim(t: number, lit: number, k: number)
		local wind = 0.55 + 0.9 * F.hit(t - T.burst, 0.5) + 0.9 * F.hit(t - T.blast, 0.4) + 1.1 * F.hit(t - T.tear - 0.2, 0.4)
		local spin = turned(t) * 0.8
		local b = BROAD * max(0.03, k)
		for i = 0, ROUND do
			local a = i / ROUND * 2 * pi
			local c, s_ = cos(a), sin(a)
			local at = onto(c, s_, 1.4)
			local n = V(c * HIGH, s_ * b, 0).Unit -- (out of it, and back along its turning)
			local back = V(n.Y, -n.X, 0)
			local ca, sa = cos(a - spin), sin(a - spin)
			local big = math.noise(ca * 2.1 + 3, sa * 2.1, t * 1.1)
			local fine = math.noise(ca * 7, sa * 7 + 5, t * 2.7)
			local long = (1.6 + 15 * max(0, big + 0.08) ^ 1.25 + 4.5 * max(0, fine)) * wind * min(1, k * 1.6)
			local w = (0.28 + 0.9 * max(0, 0.35 + fine)) * min(1, 0.3 + k) * (0.7 + 0.5 * lit)
			local row = i * LICK
			rv[row + 1] = at - n * (w * 2.4) - V(0, 0, 0.5)
			rv[row + 2] = at
			rv[row + 3] = at + n * (w + 0.12 * long) + back * (0.1 * long)
			rv[row + 4] = at + n * (w + 0.42 * long) + back * (0.55 * long) + V(0, 0, 0.12 * long)
			rv[row + 5] = at + n * (w + 0.66 * long) + back * (1.5 * long) + V(0, 0, 0.3 * long)
		end
		rim:set(FRAME, rv, F.times(C3(1, 1, 1), clamp(0.6 + 0.7 * lit, 0, 1)))
	end
	local function layThreads(t: number, k: number)
		local spin = turned(t) * 1.15
		for n = 0, THREADS - 1 do
			local life = 0.75 + 0.6 * h(n, 64)
			local c = t / life + h(n, 65)
			local u, turn = c % 1, floor(c)
			local head = exp(math.log(eye) * u ^ 1.15) -- (from its rim to the eye)
			local a0 = h(turn * 31 + n, 66) * 2 * pi
			local thick = (0.5 + 1.1 * h(turn * 31 + n, 67)) * min(1, u * 6, (1 - u) * 5) * clamp(k * 1.5 - 0.5, 0, 1)
			for i = 0, LONG - 1 do
				local w = i / (LONG - 1)
				local r = min(1, head * exp(0.62 * w))
				local a = a0 + spin - TWIST * math.log(r) - 0.5 * w * (1 - r)
				local d = thick * sin(pi * min(1, w * 1.02 + 0.04)) ^ 0.8 * (1 - 0.55 * w) * (0.55 + 0.3 * r) / HIGH
				local o = (n * LONG + i) * 3
				tv[o + 1], tv[o + 2], tv[o + 3] = spot(r - d, a, 0.6), spot(r, a, 1), spot(min(1, r + d), a, 0.6)
			end
		end
		threads:set(FRAME, tv)
	end
	-- a bow of light along it, from one of its angles to another
	local function bow(b: any, r: number, a0: number, a1: number, z: number, w: number, color: Color3, clear: number)
		local k = 4 / 3 * math.tan((a1 - a0) / 4)
		local function way(a: number): Vector3
			return FRAME:VectorToWorldSpace((onto(cos(a + 0.01), sin(a + 0.01), 0) - onto(cos(a - 0.01), sin(a - 0.01), 0)) * (r / 0.02 * k))
		end
		b:set(FRAME * onto(r * cos(a0), r * sin(a0), z), FRAME * onto(r * cos(a1), r * sin(a1), z), way(a0), way(a1), w, w, color, clear)
	end

	function G.at(t: number, clock: number?)
		now = t
		local k = power(t)
		if t < T.crack or (clock or t) > T.inside then
			whirl:off()
			rim:off()
			threads:off()
			for _, b in halo do
				b:off()
			end
			for _, b in arcs do
				b:off()
			end
			motes.rate, smoke.rate, dust.rate = 0, 0, 0
			return
		end
		local wide = 0
		for i = 1, ROWS do
			local a, b, o = edges(t, rows[i])
			lefts[i], rights[i], opens[i] = a, b, o
			wide = max(wide, o)
			mids[i], broads[i] = (a + b) / 2, (b - a) / 2 / max(rows[i].wide, 0.1)
		end
		wide = clamp(wide, 0, 1)
		broads[1], broads[ROWS] = broads[2], broads[ROWS - 1]
		sx, sy = gaze()
		eye = eyeOf(t)
		layWhirl(t, E.io((wide - 0.1) / 0.9))
		layRim(t, k, wide)
		if wide > 0.34 then
			layThreads(t, wide)
		else
			threads:off()
		end
		-- its glow on the air round it
		for i, b in halo do
			local a = (i - 1) / 6 * 2 * pi + 0.5 * turned(t)
			if wide > 0.3 then
				bow(b, 1.05, a, a + 1.25, -2, 26 * wide, BLUE, clamp(0.74 - 0.3 * k, 0.3, 1))
			else
				b:off()
			end
		end

		-- the loose pieces: thrown off where it rips, then it carries them round
		for _, q in LOOSE do
			local u = t - q.t
			if u > 0 then
				local out = E.out3(u / 0.5)
				local a = q.a + q.fast * turned(t) * 0.5
				local n = V(cos(a) * HIGH, sin(a) * BROAD, 0).Unit
				local p = FRAME * (onto(cos(a), sin(a), 1 + q.z * out) + n * (q.far * (0.1 + 0.9 * out + 0.06 * sin(t * 1.3 + q.a))))
				-- (when something goes through, they are drawn along)
				p += (FRAME * V(0, MID, 0) - p) * 0.2 * F.bump(T.thrown, T.gone - 0.06, T.gone + 0.1, T.off, t)
				shard[q.n].add(CF(p) * CFrame.fromAxisAngle(q.w, q.turn + q.spin * t * 2 + 5 * (1 - exp(-u * 3)) * q.spin), q.size * E.out(u / 0.05), q.color, 0.12)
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
				air.add(FRAME * CF(0, MID, 2 + 5 * h(i, 111)) * A(0, 0, a), V(2.3 * BROAD * far, 2.15 * HIGH * far, 30), nil, 1 - 0.07 * sin(pi * u)) -- (light, no glass: the sun stood in that as white blades)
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
		-- lightning that runs along its rim and leaps off it, each thread for a moment
		for i, b in arcs do
			local beat = floor(t * 13 + i * 0.37)
			local id = beat * 7 + i
			if h(id, 120) < 0.35 + 0.6 * k then
				local a0 = h(id, 121) * 2 * pi
				local over = h(id, 124) < 0.2 and wide > 0.6
				local a1 = a0 + (if over then 1.9 + h(id, 122) else (0.35 + 0.5 * h(id, 122)) * (if h(id, 123) < 0.5 then -1 else 1))
				local out = 1.02 + 0.16 * h(id, 128)
				local p0 = FRAME * onto(cos(a0), sin(a0), 1.6)
				local p1 = FRAME * onto(out * cos(a1), sin(a1) * (if over then 0.9 else 1), 2.4)
				local d = (p1 - p0).Magnitude
				local bend = V(hs(id, 125) * d * 0.5, d * 0.4 * hs(id, 126), 0)
				local age = (t * 13 + i * 0.37) % 1
				b:set(p0, p1, bend, V(-bend.X, bend.Y, 0), 0.5 * (1 - age * 0.6), 0.16, F.mix(SKY, PALE, h(id, 127)), 0.1 + 0.6 * age)
			else
				b:off()
			end
		end
		-- embers of it off the rim, the way it turns; dark breath out of it
		local a = h(floor(t * 30), 130) * 2 * pi
		motes.at = FRAME * CF(onto(cos(a), sin(a), 1.5)) * A(0, 0, a - 0.9)
		motes.rate = (40 + 130 * clamp(k - 0.4, 0, 1)) * wide
		smoke.at = FRAME * CF(onto(0.9 * cos(a + 2), 0.9 * sin(a + 2), 0.8)) * A(pi / 2, 0, 0)
		smoke.rate = (6 + 30 * F.hit(t - T.burst, 0.2) + 24 * F.hit(t - T.blast, 0.2)) * F.io(T.tear, T.open, t)
	end
	return G
end
return Tear
