--!native
--!optimize 2
--[[
	THE BRIDGE (client/Films/Bridge): what the opening stands on and what breaks of it. A suspension bridge over a river at
	sunset, a city round it, the cars people left, the dust. And the blows: the wave out of the tear, the hand on the road,
	the railing it tears off, the blast after the cut. What breaks stays broken.
		local P = Place.new(kit, X)
		P.at(t, T)            every frame; draws nothing once the film is inside the tear
		P.road(x, z, t)       how high the road lies there then (0, or lower where it has broken)
		Place.light(t)        the sky, the sun and the air this place was made for (fields of kit:env)
	The shapes: PlaceForms (the bridge), PlaceCars, PlaceCity. The numbers: Plan.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local Forms = require(script.Parent:WaitForChild("PlaceForms"))
local V, CF, A, C3, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, abs, sqrt, floor, clamp, rad, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.clamp, math.rad, math.exp
local h, hs, mix, E, hit, span = F.h, F.hs, F.mix, F.ease, F.hit, F.span
local T, C, ROAD, TOWER, GATE, HAND = Plan.T, Plan.C, Plan.ROAD, Plan.TOWER, Plan.GATE, Plan.HAND
local BAY = Forms.BAY
local ZERO = V(0, 0, 0)
local STEEL = "SmoothPlastic" -- (painted: bare metal would be black in the shade)

local Place: any = {}
Place.LAST = T.inside + 0.06 -- (after this the lens is through)

function Place.light(t: number): any
	local low = mix(C.haze, rgb(214, 150, 118), 0.35)
	return {
		sun = Plan.SUN.toward, sunColor = rgb(255, 176, 104), sunPower = 3.3, ambient = rgb(150, 138, 158), ambientLow = rgb(104, 88, 92), ambientPower = 1.5,
		top = C.sky, horizon = C.haze, below = low, haze = C.haze, hazeDensity = 0.00052, clouds = 0.5, cloudColor = rgb(255, 206, 176),
		stars = 0, exposure = 0.02, saturation = 0.1, contrast = 0.1, bright = 0, tint = rgb(255, 250, 244), bloom = 0.5, shadow = 130, focus = V(0, 0, -20), clock = 17.5, latitude = 41, landOn = false,
		air = { 0.27, 0.22, 1.9, 0.5 },
	}
end

-- ══ WHAT WAS LEFT HERE ═════════════════════════════════════════════════
-- { kind, x, z, turned by, paint, its door open by }
local RUST, SAND, BLUE, BONE, GREEN, INK, WINE, TEAL = rgb(184, 84, 58), rgb(206, 176, 136), rgb(112, 146, 180), rgb(222, 212, 198), rgb(128, 146, 110), rgb(92, 96, 112), rgb(158, 72, 78), rgb(96, 150, 152)
local CARS = {
	-- (the one the lens goes past: its nose to us, its far door open)
	{ "sedan", Plan.CAR.X, Plan.CAR.Z, pi + 0.3, BLUE, 1.15 },
	{ "wagon", -15.5, 28, -0.32, BONE, 0.9 },
	{ "van", -22, -15, -0.3, rgb(226, 216, 202) },
	{ "sedan", 20.5, -12, 2.5, RUST, 0, crushed = T.slam + 0.03 },
	{ "wagon", 23, 9, -0.16, GREEN, 0 },
	{ "bus", 16, 64, 2.66, C3(1, 1, 1) },
	{ "sedan", -7, 50, 0.9, SAND, 1.2 },
	{ "wagon", -22.5, 76, 0.1, INK, 0.5 },
	{ "sedan", -21, -76, 0.5, WINE, 0.8 },
	{ "wagon", 13, -98, -0.9, TEAL, 0 },
	{ "far", -8, -118, 0.3, BONE }, { "far", 21, -132, -0.15, INK }, { "far", -22, -150, 0.1, BLUE }, { "far", 7, -164, 2.1, SAND },
	{ "far", -12, -196, -0.3, RUST }, { "far", -3, 112, 0.2, INK }, { "far", 20, 128, 0, WINE }, { "far", -19, 132, 2.9, SAND },
}
-- how wide and how high each is (for what it rests on when it has turned over), how heavy
local SIZE = { sedan = { 6.3, 5, 1 }, wagon = { 6.3, 5.3, 1.05 }, far = { 6.3, 5, 1 }, van = { 7.2, 8.1, 1.5 }, bus = { 8.8, 10.4, 4.4 } }
local FROM = V(GATE.at.X, 0, GATE.at.Z) -- (where the wave comes from, where the blast)
local HURT = V(HAND.wrist.X, 0, HAND.wrist.Z)
-- where the claws go into the road, and where the closing hand drags them (Beast has the same places): { from, to, lands }
local CLAWS = {
	{ V(-2.5, 0, -9), V(0, 0, -16), T.slam }, { V(6.4, 0, -6.5), V(7, 0, -14), T.slam + 0.012 }, { V(16.4, 0, -8), V(14.6, 0, -15), T.slam + 0.034 }, { V(24, 0, -15), V(22, 0, -20), T.rail + 0.08 },
}
local FISTS = V(8, 0, -10)

-- a kick: it starts when the blow gets there, throws the thing off and lets it slide out
local function kick(c: any, from: Vector3, t0: number, speed: number, far: number, high: number, turn: number, roll: number): any
	local d = V(c[2], 0, c[3]) - from
	local L = max(6, d.Magnitude)
	local m = SIZE[c[1]][3]
	local k = far * clamp(1.5 - L / 130, 0.05, 1.3) / m
	return { t = t0 + L / speed, move = d / L * k, high = high * clamp(1.4 - L / 90, 0, 1.2) / m, turn = turn * k * 0.1, roll = roll, long = 0.34 + 0.05 * k }
end

function Place.new(kit: any, X: any): any
	Forms.shapes(kit.Shapes)
	local low = X.low
	local P: any = {}
	local pile = X.pile
	local function still(name: string, n: number, mat: string, o: any?): any
		local d: any = { mesh = name, n = n, mat = mat, color = Forms.BASE[name] or C3(1, 1, 1) }
		for a, b in o or {} do
			d[a] = b
		end
		return kit:pool(d)
	end

	-- ══ WHAT STANDS STILL ══ set once; put away once
	local fixed: { any } = {} -- { pool, { { cf, scale, color?, clear? } } }
	local function lay(p: any, list: { any })
		table.insert(fixed, { p, list })
	end
	local function one(name: string, mat: string, o: any?, list: { any }?)
		list = list or { { CF(), 1 } }
		lay(still(name, #(list :: any), mat, o), list :: any)
	end
	local a, b = TOWER.z[1], TOWER.z[2]
	local flip = A(0, pi, 0)
	local mid = CF(0, 0, a + b)
	one("brTower", STEEL, nil, { { CF(0, 0, a), 1 }, { CF(0, 0, b), 1 } })
	one("brPier", "Concrete", { cast = false }, { { CF(0, 0, a), 1 }, { CF(0, 0, b), 1 } })
	local sides, ends = {}, {}
	for s = -1, 1, 2 do
		table.insert(sides, { CF(s * TOWER.x, 0, 0), 1 })
		table.insert(ends, { CF(s * TOWER.x, 0, 0), 1 })
		table.insert(ends, { mid * flip * CF(s * TOWER.x, 0, 0), 1 })
	end
	one("brCable", STEEL, nil, sides)
	one("brCableEnd", STEEL, nil, ends)
	one("brHangL", STEEL, nil, { { CF(-TOWER.x, 0, 0), 1 } })
	one("brHangR", STEEL, nil, { { CF(TOWER.x, 0, 0), 1 } })
	local list = {}
	for i = 0, 20 do
		list[i + 1] = { CF(0, 0, ROAD.far + (i + 0.5) * BAY * 2), 1 }
	end
	one("brDeck", STEEL, { cast = false }, list)
	one("brRoad", "Asphalt", { cast = false }) -- (at so low a sun it would only darken itself)
	local far = {}
	for z = Forms.NEAR[1] - BAY * 2, ROAD.far - BAY, -BAY * 4 do
		table.insert(far, { CF(0, 0, z), 1 })
	end
	for z = Forms.NEAR[2] + BAY * 2, 280, BAY * 4 do
		table.insert(far, { CF(0, 0, z), 1 })
	end
	one("brRoadFar", "Asphalt", { cast = false }, far)
	-- the railing: bay by bay where one stands, in long pieces further off. The bays at the hand are not in this list
	local near, long = {}, {}
	local zA, zB = a + BAY * 8, b - BAY * 1 -- (from where to where it is made in full)
	local torn = {}
	local function side(s: number): CFrame
		return if s < 0 then flip else CF()
	end
	for s = -1, 1, 2 do
		for i = 0, 10 do
			local z = zA + BAY * (i + 0.5)
			local cf = CF(s * ROAD.rail, 0, z) * side(s)
			table.insert(if s == HAND.rail and abs(z - Forms.TORN) < BAY then torn else near, { cf, 1 })
		end
		for q = zA - BAY * 2, ROAD.far, -BAY * 4 do
			table.insert(long, { CF(s * ROAD.rail, 0, q) * side(s), 1 })
		end
		for q = zB + BAY * 2, 290, BAY * 4 do
			table.insert(long, { CF(s * ROAD.rail, 0, q) * side(s), 1 })
		end
	end
	one("brRail", STEEL, nil, near)
	one("brRailFar", STEEL, { cast = false }, long)
	-- the city, the river
	for _, name in { "brShore", "brShoreB", "brTown1", "brTown2", "brTown3", "brTown4" } do
		one(name, "SmoothPlastic", { cast = false })
	end
	one("brLit", "Neon", { cast = false })
	one("brRiver", "SmoothPlastic", { cast = false, shine = 0.2 })
	local function lights(on: boolean)
		for _, q in fixed do
			for i, x in q[2] do
				if on then
					q[1]:set(i, x[1], x[2], x[3], x[4])
				else
					q[1]:off(i)
				end
			end
		end
	end

	-- ══ WHAT MOVES ══
	local function thing(name: string, n: number, mat: string, o: any?): any
		local d: any = { mesh = name, n = n, mat = mat, color = Forms.BASE[name], fixed = true }
		for a2, b2 in o or {} do
			d[a2] = b2
		end
		return pile(d)
	end
	local glint = thing("brGlint", 3, "Neon", { cast = false })
	local LAMPS = 14
	local lamp = thing("brLamp", LAMPS, STEEL)
	local bulb = pile({ shape = "ball", n = LAMPS + 4, mat = "Neon", color = rgb(255, 206, 140), cast = false, fixed = true })
	local PAINT, GLASS = { shine = 0.3 }, { shine = 0.25 }
	local body: any = {
		sedan = { thing("brSedan", 4, STEEL, PAINT), thing("brSedanT", 4, STEEL, GLASS) },
		wagon = { thing("brWagon", 4, STEEL, PAINT), thing("brWagonT", 4, STEEL, GLASS) },
		van = { thing("brVan", 1, STEEL, GLASS) },
		bus = { thing("brBus", 1, STEEL, GLASS) },
		far = { thing("brCarFar", 8, STEEL, { shine = 0.2, cast = false }) },
	}
	local door = thing("brDoor", 8, STEEL, PAINT)
	local railing = thing("brRail", 2, STEEL)
	local bow = thing("brRailTorn", 1, STEEL)
	local kerb = thing("brKerbTorn", 1, "Concrete")
	local rope = thing("brRope", 1, STEEL)
	local under = pile({ shape = "block", n = 1, mat = "Basalt", color = rgb(34, 28, 28), cast = false, fixed = true }) -- (what one sees between the plates)
	local chunk = pile({ mesh = "brChunk", n = if low then 60 else 150, mat = "Concrete", fixed = true, cast = not low })
	local iron = pile({ shape = "cyl", n = if low then 6 else 16, mat = STEEL, color = C.steel, fixed = true })
	local shape = kit.Shapes.get("brPlates")
	local plates = kit:live("brPlates", shape, { mat = "Asphalt", box = V(110, 70, 110) })
	local at0 = CF(shape.mid)

	-- ── the cars: every blow moves them, and they stay where it left them ──
	local cars = {}
	for i, c in CARS do
		local turn = hs(i, 3)
		local over = if i == 5 then pi / 2 elseif i == 9 then -pi else 0
		cars[i] = { c = c, size = SIZE[c[1]], crushed = c.crushed, kicks = {
			kick(c, FROM, T.wave, 300, 5, 2.4, turn * 1.4, 0),
			kick(c, FISTS, T.slam, 420, 1.1, 1.3, turn, 0),
			kick(c, HURT, T.blast, 330, 11, 7, hs(i, 4) * 1.6, over),
		} }
		if i == 1 then -- (the lens stays beside it: it may only go away from it)
			for _, k in cars[1].kicks do
				k.turn, k.move, k.high = 0.06, V(1.4 + 0.3 * abs(k.move.X), 0, k.move.Z * 0.7), k.high * 0.5
			end
		end
	end
	local function carAt(q: any, t: number): (CFrame, any)
		local c = q.c
		local p, turn, roll, up, rock = V(c[2], 0, c[3]), c[4], 0, 0, 0
		for _, k in q.kicks do
			local u = t - k.t
			if u > 0 then
				local e = E.out3(u / k.long)
				p += k.move * e
				turn += k.turn * e
				roll += k.roll * E.io(u / (k.long * 1.15))
				-- (up and down again, a smaller hop after it)
				local w = u / (k.long * 0.8)
				if w < 1 then
					up = max(up, k.high * 4 * w * (1 - w))
				elseif w < 1.5 then
					up = max(up, k.high * 0.7 * (w - 1) * (1.5 - w) * 4)
				end
				rock += k.high * 0.035 * sin(u * 17) * exp(-u * 4.5)
			end
		end
		local s: any = 1
		if q.crushed and t > q.crushed then
			-- (a claw comes down on it: half as high, a little wider, pressed into the road; then it is dragged along)
			local u = E.out3((t - q.crushed) / 0.07)
			s = V(1 + 0.1 * u, 1 - 0.5 * u, 1 + 0.06 * u)
			up = -0.7 * u
			rock += 0.1 * u
			p += V(-1.6, 0, -4.2) * F.io(T.crush, T.rail + 0.06, t) + V(0.4, 0, 3) * F.io(T.push, T.push + 0.14, t)
		end
		-- what of it is lowest lies on the road
		local W, H = q.size[1] / 2, q.size[2]
		local foot = 0
		if roll ~= 0 then
			local cr, sr = cos(roll), sin(roll)
			foot = 1e9
			for _, e in { { -W, 0 }, { W, 0 }, { -W * 0.75, H }, { W * 0.75, H } } do
				foot = min(foot, e[1] * sr + e[2] * cr)
			end
		end
		return CF(p.X, up - foot, p.Z) * A(rock, turn, 0) * A(0, 0, roll + rock * 0.6), s
	end

	local LANDS = V(-3.3, 0, -28) -- (client/Films/Bridge, his path at T.land)
	-- ── the plates of the road ── each goes down toward what struck it, is drawn along when the hand closes, heaves, stays
	local PL = {}
	for i, q in Forms.PLATES do
		local e: any = { mid = q.mid, first = q.first, last = q.last, size = q.size, claws = {}, rough = hs(i, 6) }
		-- (the plates at the edge keep to the road beside them)
		local B = Forms.BREAK
		local rim = min(q.mid.X - B.x0, B.x1 - q.mid.X, q.mid.Z - B.z0, B.z1 - q.mid.Z)
		e.free = clamp((rim - 1.5) / 5, 0.15, 1)
		-- (on the left the lens goes along, a stud over the road: it stays flat there)
		if q.mid.Z > -30 then
			e.free *= clamp((q.mid.X + 13) / 8, 0.06, 1)
		end
		-- (and where he slides after the cut, and between him and the lens: nothing stands up before him)
		local way = V(-5.8, 0, -13) - LANDS
		local off = q.mid - (LANDS + way * clamp((q.mid - LANDS):Dot(way) / way.Magnitude ^ 2, 0, 1))
		e.free *= clamp((off.Magnitude - 3) / 4.5, 0.08, 1)
		for k, c in CLAWS do
			local d = q.mid - c[1]
			local along = q.mid - c[1]:Lerp(c[2], clamp((q.mid - c[1]):Dot(c[2] - c[1]) / (c[2] - c[1]).Magnitude ^ 2, 0, 1))
			e.claws[k] = { w = exp(-(d.Magnitude / 4.6) ^ 2), ring = exp(-((d.Magnitude - 7.5) / 3) ^ 2), to = d, drag = exp(-(along.Magnitude / 4) ^ 2), pull = (c[2] - c[1]).Unit, at = c[3] + d.Magnitude / 500 }
		end
		local d = q.mid - HURT
		e.blast = { k = exp(-(d.Magnitude / 13) ^ 2), ring = exp(-((d.Magnitude - 15) / 4.5) ^ 2), to = d, at = T.blast + d.Magnitude / 420 }
		e.wave = T.wave + max(0, q.mid.Z - GATE.at.Z) / 300
		-- (where the road is pushed together when the hand closes, and the other way when it shoves)
		e.heap = exp(-((q.mid.Z + 21) / 4.5) ^ 2) * clamp(1.3 - abs(q.mid.X - 8) / 15, 0, 1)
		e.shove = exp(-((q.mid.Z + 5) / 4) ^ 2) * clamp(1.3 - abs(q.mid.X - 9) / 16, 0, 1)
		PL[i] = e
	end
	local function snap(u: number, long: number): number
		return if u <= 0 then 0 else E.out3(u / long)
	end
	-- (how far it is moved, how it leans: a turn about X and Z. By the wave and the hand; and then by the blast)
	local function pressed(e: any, t: number): (Vector3, Vector3)
		local move, lean = V(0, 0, 0), V(0, 0, 0)
		local r = e.rough
		-- the wave goes through the road like through a cloth, and what was whole is in pieces
		local u = t - e.wave
		if u > 0 then
			move += V(0, (0.5 * sin(min(1, u / 0.16) * pi) - 0.1 * (0.5 + 0.5 * r) * snap(u, 0.16)) * e.free, 0)
			lean += V(0.012 * r, 0, 0.01 * hs(r * 99)) * snap(u, 0.16)
		end
		for _, c in e.claws do
			local v = t - c.at
			if v > 0 then
				local k = snap(v, 0.06)
				local n = if c.to.Magnitude > 0.1 then c.to.Unit else V(1, 0, 0)
				move += V(0, -2.3 * c.w * k + 0.55 * c.ring * k * (1 + 0.4 * sin(v * 40) * exp(-v * 14)), 0) * e.free
				local a2 = (0.34 * c.w * (1 - c.w) * 2.2 - 0.1 * c.ring) * k * e.free
				lean += V(n.Z, 0, -n.X) * -a2
				local d = F.io(T.crush, 1.72, t) * c.drag
				if d > 0 then
					move += (c.pull * 1.5 + V(0, -0.7, 0)) * d * e.free
					lean += V(0.12 * r, 0, 0.1 * hs(r * 31)) * d * e.free
				end
			end
		end
		local close, shove = F.io(T.crush, 1.72, t), snap(t - T.push, 0.12)
		if close > 0 then
			move += V(0, 1.5 * e.heap * close, -0.9 * e.heap * close) * e.free
			lean += V(0.24 * r, 0, 0.18 * hs(r * 17)) * e.heap * close * e.free
		end
		if shove > 0 then
			move += V(0, 0.9 * e.shove, 1.1 * e.shove) * shove * e.free
			lean += V(-0.18 - 0.1 * r, 0, 0.14 * hs(r * 53)) * e.shove * shove * e.free
		end
		return move, lean
	end
	local LAIN = T.push + 0.16 -- (from here on the hand does nothing more to it)
	local function plateAt(e: any, t: number): (Vector3, Vector3)
		local r = e.rough
		local move: Vector3, lean: Vector3
		if t < LAIN then
			move, lean = pressed(e, t)
		else
			if not e.lain then
				e.lain = { pressed(e, LAIN) }
			end
			move, lean = e.lain[1], e.lain[2]
		end
		local v = t - e.blast.at
		if v > 0 then
			local b2 = e.blast
			local k = snap(v, 0.09)
			local n = if b2.to.Magnitude > 0.1 then b2.to.Unit else V(1, 0, 0)
			move += V(0, -1.9 * b2.k * k + 0.9 * b2.ring * k + 0.8 * b2.ring * sin(min(1, v / 0.2) * pi), 0) * e.free
			lean += (V(n.Z, 0, -n.X) * -(0.2 * b2.k * (1 - b2.k) * 2 - 0.13 * b2.ring) + V(0.07 * r, 0, 0.07 * hs(r * 71)) * (b2.k + b2.ring)) * k * e.free
		end
		return move, lean
	end
	-- when they lie still: from, to (nothing to work out then)
	local STILL = { { -1, T.wave - 0.02 }, { T.wave + 0.45, T.slam - 0.005 }, { 1.78, T.push - 0.005 }, { T.push + 0.16, T.blast - 0.005 }, { T.blast + 0.36, 99 } }
	local laid: number? = nil
	local corners = table.clone(shape.v)
	local mid0 = shape.mid
	local function road(t: number)
		local rest: number? = nil
		for i, q in STILL do
			if t >= q[1] and t <= q[2] then
				rest = i
			end
		end
		if rest and rest == laid then
			plates:set(at0, corners, nil, nil, true)
			return
		end
		laid = rest
		local v = shape.v
		for _, e in PL do
			local move, lean = plateAt(e, t)
			-- (one the blow doesn't reach stays as it lies)
			local d, w = e.move, e.lean
			if d and (d - move).Magnitude < 0.002 and (w - lean).Magnitude < 0.0002 then
				continue
			end
			e.move, e.lean = move, lean
			local hub = e.mid - mid0
			local cf = CF(hub + move) * A(lean.X, 0, lean.Z) * CF(-hub)
			for i = e.first, e.last do
				corners[i] = cf * v[i]
			end
		end
		plates:set(at0, corners)
	end
	function P.road(x: number, z: number, t: number): number
		if not Forms.road(x, z) then
			return 0
		end
		local best, near2: any = 1e9, nil
		for _, e in PL do
			local d = (e.mid.X - x) ^ 2 + (e.mid.Z - z) ^ 2
			if d < best then
				best, near2 = d, e
			end
		end
		local move, lean = plateAt(near2, t)
		return move.Y + (x - near2.mid.X) * lean.Z - (z - near2.mid.Z) * lean.X
	end

	-- ── what flies: pieces of the road, iron of the railing ── their whole way is known from the start
	local G = 78
	local FLY, IRON = {}, {}
	local function throw(into: any, when: number, p: Vector3, v: Vector3, s: Vector3, i: number, floorY: number)
		-- (up and down, once more a third as high, then it slides to rest)
		local q: any = { t = when, p = p, v = v, s = s, axis = F.hv(i + 7), spin = (5 + 12 * h(i, 31)) * (if h(i, 32) > 0.5 then 1 else -1), foot = floorY + s.Y * 0.16 }
		local function long(y: number, up: number): number
			return (up + sqrt(max(0, up * up + 2 * G * max(0, y - q.foot)))) / G
		end
		q.a = long(p.Y, v.Y)
		q.hop = clamp((G * q.a - v.Y) * 0.26, 0, 16)
		q.b = 2 * q.hop / G
		q.turn = A(0, h(i, 33) * 6, 0) * A(0.25 * hs(i, 34), 0, 0.25 * hs(i, 35))
		-- (none of the large ones comes to rest where the lens goes, low over the road)
		if into == FLY then
			local x, z = p.X + v.X * (q.a + 0.06), p.Z + v.Z * (q.a + 0.06)
			if x > -16 and x < 4 and z > (if x < -7 then -28 else 2) and z < 14 then
				q.s = s * min(1, 0.5 / s.X)
				q.foot = floorY + q.s.Y * 0.16
			end
		end
		table.insert(into, q)
	end
	local function flyAt(q: any, t: number): CFrame?
		local u = t - q.t
		if u < 0 then
			return nil
		end
		local along = V(q.v.X, 0, q.v.Z)
		if u < q.a then
			return CF(q.p + along * u + V(0, q.v.Y * u - G / 2 * u * u, 0)) * CFrame.fromAxisAngle(q.axis, q.spin * u)
		end
		local land = q.p + along * q.a
		local w = u - q.a
		local slide = along * 0.3 * (1 - exp(-w * 5)) / 5
		local y = if w < q.b then q.hop * w - G / 2 * w * w else 0
		local turn = CFrame.fromAxisAngle(q.axis, q.spin * (q.a + 0.3 * min(w, q.b)))
		return CF(land.X + slide.X, q.foot + y, land.Z + slide.Z) * turn:Lerp(q.turn, E.out(w / max(0.06, q.b)))
	end
	local function size(i: number, most: number): Vector3
		local k = most * (0.22 + 0.78 * h(i, 21) ^ 2.6)
		return V(k, k * (0.55 + 0.5 * h(i, 22)), k * (0.75 + 0.4 * h(i, 23)))
	end
	local share = chunk.def.n / 150
	local id = 0
	local function burst(n: number, fn: (number, number) -> ())
		n = floor(n * share)
		for k = 1, n do
			id += 1
			fn(id, k / n)
		end
	end
	burst(34, function(i, k) -- (the wave: what lay loose comes flying toward us, low)
		local p = V(hs(i, 1) * 28, 0.3, GATE.at.Z + 12 + 62 * k)
		throw(FLY, T.wave + (p.Z - GATE.at.Z) / 300, p, V(hs(i, 2) * 12 + p.X * 0.2, 7 + 15 * h(i, 3), 22 + 40 * h(i, 4)), size(i, 1.5), i, 0)
	end)
	burst(50, function(i) -- (the hand comes down)
		local c = CLAWS[1 + i % 3]
		local a2 = h(i, 1) * 2 * pi
		local d = V(cos(a2), 0, sin(a2))
		throw(FLY, c[3] + 0.02 * h(i, 5), c[1] + d * 2, d * (9 + 20 * h(i, 2)) + V(0, 20 + 32 * h(i, 3), 5), size(i, 2.9), i, 0)
	end)
	burst(20, function(i) -- (it closes, and it shoves)
		local late = i % 2 == 0
		local p = if late then V(8 + hs(i, 1) * 14, 0.6, -5) else V(8 + hs(i, 1) * 12, 0.8, -20)
		throw(FLY, if late then T.push + 0.03 * h(i, 6) else T.crush + 0.18 * h(i, 6), p, V(hs(i, 2) * 9, 12 + 14 * h(i, 3), if late then 16 + 18 * h(i, 4) else -4 + 8 * h(i, 4)), size(i, 2.2), i, 0.4)
	end)
	burst(46, function(i) -- (the blast under the wrist)
		local a2 = h(i, 1) * 2 * pi
		local d = V(cos(a2), 0, sin(a2))
		local r = 4 + 15 * h(i, 2)
		throw(FLY, T.blast + r / 420, HURT + d * r, d * (16 + 30 * h(i, 3)) + V(0, 16 + 34 * h(i, 4) * (1.2 - r / 24), 0), size(i, 2.5), i, 0)
	end)
	for i = 1, iron.def.n do
		local z = Forms.TORN + hs(i, 51) * BAY * 0.8
		local out = i % 3 ~= 0
		throw(IRON, T.rail - 0.02 + 0.1 * h(i, 52), V(ROAD.rail, 2.5, z), V(if out then 12 + 22 * h(i, 53) else -10 - 14 * h(i, 53), 14 + 22 * h(i, 54), hs(i, 55) * 20), V(1.6 + 1.6 * h(i, 56), 0.22, 0.22), i, if out then -400 else 0.1)
	end

	-- ── dust ── seven emitters, each with one thing to do
	local TAN, SHADE = rgb(206, 158, 118), rgb(132, 108, 98)
	local function smoke(o: any): any
		local d: any = { tex = "smoke", colors = { TAN, SHADE }, spin = { -24, 24 }, rot = { 0, 360 }, emission = 0.06 }
		for a2, b2 in o do
			d[a2] = b2
		end
		return kit:emitter(d)
	end
	local drift = smoke({ at = CF(0, 0.9, -22), box = V(58, 0.6, 130), size = { { 0, 5 }, { 1, 15 } }, clear = { { 0, 1 }, { 0.35, 0.9 }, { 1, 1 } }, life = { 1.6, 2.6 }, speed = { 0, 1.5 }, spread = { 60, 60 }, accel = V(4, 0.5, 5) })
	local motes = kit:emitter({ tex = "glow", at = CF(0, 6, -14), box = V(50, 11, 56), color = rgb(255, 214, 160), size = { { 0, 0 }, { 0.3, 0.15 }, { 1, 0.1 } }, clear = { { 0, 1 }, { 0.3, 0.3 }, { 1, 1 } }, life = { 1, 2 }, speed = { 0.5, 2.5 }, ball = true, accel = V(3, 0.4, 4), emission = 0.7 })
	local front = smoke({ box = V(60, 2, 5), size = { { 0, 4 }, { 0.3, 11 }, { 1, 20 } }, clear = { { 0, 0.78 }, { 0.3, 0.86 }, { 1, 1 } }, life = { 0.5, 0.95 }, speed = { 5, 16 }, spread = { 40, 40 }, accel = V(0, 3, 26), drag = 2 })
	local puff = smoke({ box = V(26, 1, 9), size = { { 0, 3 }, { 0.25, 10 }, { 1, 19 } }, clear = { { 0, 0.55 }, { 0.3, 0.8 }, { 1, 1 } }, life = { 0.5, 1.05 }, speed = { 12, 42 }, spread = { 64, 64 }, drag = 4.5, accel = V(0, 2, 2) })
	local ring = smoke({ side = true, size = { { 0, 4 }, { 0.3, 13 }, { 1, 24 } }, clear = { { 0, 0.55 }, { 0.4, 0.8 }, { 1, 1 } }, life = { 0.5, 1.1 }, speed = { 40, 95 }, spread = { 0, 14 }, drag = 4, accel = V(0, 3, 0) })
	local spark = kit:emitter({ tex = "star", colors = { rgb(255, 226, 170), rgb(255, 140, 60) }, box = V(2, 2, 18), size = { { 0, 0.5 }, { 1, 0.1 } }, clear = { { 0, 0 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.2, 0.5 }, speed = { 18, 50 }, spread = { 70, 70 }, accel = V(0, -70, 0), emission = 1 })
	drift.rate, motes.rate = 0, 0
	local was = -1
	-- (once, when the time goes past it)
	local function now(t: number, when: number): boolean
		return was < when and t >= when and t - was < 0.5
	end
	local function dust(t: number)
		drift.rate, motes.rate = 26, 34
		-- the wave's own front, a wall of dust as high as he is, over the whole road
		local z = GATE.at.Z + (t - T.wave) * 300
		if t >= T.wave and z < 150 then
			front.at = CF(0, 1, min(z, 90))
			front.rate = 150 * (1 - 0.6 * span(0, 150, z))
		else
			front.rate = 0
		end
		if now(t, T.slam) then
			puff.at = CF(7, 0.6, -8)
			puff:burst(26)
		end
		if now(t, T.crush + 0.05) then
			puff.at = CF(8, 0.8, -18)
			puff:burst(12)
		end
		if now(t, T.push) then
			puff.at = CF(8, 0.8, -6)
			puff:burst(14)
		end
		if now(t, T.rail) then
			spark.at = CF(ROAD.rail - 2, 3, Forms.TORN)
			spark:burst(60)
		end
		if now(t, T.blast) then
			ring.at = CF(HURT + V(0, 1, 0))
			ring:burst(40)
			puff.at = CF(HURT + V(0, 1, 0))
			puff:burst(16)
		end
		was = t
	end

	local shown = false
	function P.at(t: number, _clock: number?)
		local on = t <= Place.LAST
		if on ~= shown then
			shown = on
			lights(on)
			if not on then
				plates:off()
				laid = nil
				for _, e in { drift, motes, front } do
					e.rate = 0
				end
			end
		end
		if not on then
			was = t
			return
		end
		-- the sun on the water: three lots of scales, each bright in its turn
		for i = 1, 3 do
			local w = 0.5 + 0.5 * sin(t * 5.2 + i * 2.1) * sin(t * 3.1 + i * 4)
			glint.add(A(0, 0.021 * (i - 2), 0), V(1, 1, 1) * (1 + 0.11 * (i - 2)), nil, 0.05 + 0.6 * w)
		end
		-- lamps: most of them burn already, until what comes out of the tear takes the current; one is struck by the hand
		for i = 0, LAMPS - 1 do
			local s = if i % 2 == 0 then 1 else -1
			local z = b - 20 - (i - 2) * BAY * 1.5
			local cf = CF(s * 31.2, 0.5, z) * side(s)
			local hitWhen = T.wave + abs(z - GATE.at.Z) / 300
			local u = t - hitWhen
			if u > 0 then
				cf *= A(0.07 * sin(u * 15) * exp(-u * 2.6) * clamp(1.5 - abs(z - GATE.at.Z) / 100, 0, 1), 0, 0)
			end
			if s == HAND.rail and abs(z - Forms.TORN) < BAY then
				local w = clamp((t - T.rail - 0.05) / 0.75, 0, 1)
				cf *= CF(0, 0.4, 0) * A(0.22 * E.out(w * 2), 0, -1.86 * w * w - 0.06 * sin(max(0, t - T.rail - 0.8) * 24) * exp(-max(0, t - T.rail - 0.8) * 7) * (if w >= 1 then 1 else 0)) * CF(0, -0.4, 0)
			end
			lamp.add(cf, 1)
			if h(i, 91) > 0.3 then
				local gone = T.tear + 0.1 + abs(z - GATE.at.Z) / 320
				local k = if t < gone then 1 elseif t < gone + 0.25 then (if h(floor(t * 40), i) > 0.5 then 1 else 0) else 0
				bulb.add(cf * CF(-10, 27.95, 0), V(2.6, 0.45, 1), mix(rgb(84, 74, 66), rgb(255, 206, 140), k))
			end
		end
		for _, z in TOWER.z do
			for s = -1, 1, 2 do
				bulb.add(CF(s * TOWER.x, TOWER.high + 15, z), 1.3, mix(rgb(120, 20, 16), rgb(255, 70, 50), 0.5 + 0.5 * sin(t * 4)))
			end
		end
		-- what was left here
		for i, q in cars do
			local c = q.c
			local cf, s = carAt(q, t)
			for k, x in body[c[1]] do
				x.add(cf, s, if k == 2 then nil else c[5])
			end
			if c[1] == "sedan" or c[1] == "wagon" then
				local hinge = Forms.Cars.HINGE
				local swing = 0.16 * sin((t - q.kicks[1].t) * 13) * exp(-max(0, t - q.kicks[1].t) * 3) * (if t > q.kicks[1].t then 1 else 0)
				door.add(cf * CF(if type(s) == "number" then hinge else hinge * s) * A(0, -max(0, (c[6] or 0) + (if (c[6] or 0) > 0 then swing else 0)), 0), s, c[5])
			end
		end
		-- the railing at the hand, and the hanger that stood there
		local pull = t - (T.rail - 0.03)
		if pull < 0 then
			for _, q in torn do
				railing.add(q[1], 1)
			end
		else
			local k = E.out3(pull / 0.15)
			local home = CF(ROAD.rail, 0, Forms.TORN)
			kerb.add(home, 1)
			-- (drawn in, then it comes off the posts and lies over the road)
			local w = F.io(T.push, T.lift + 0.1, t)
			bow.add(home * CF(-1.5 * w, -0.3 * w, 0.8 * w) * A(0, 0.05 * w, 0.42 * w), V(0.1 + 0.9 * k, 1 - 0.1 * w, 1))
		end
		local top = Forms.cable(Forms.TORN)
		local u = t - (T.rail + 0.02)
		local sway = if u > 0 then A(0.16 * sin(u * 6.1) * exp(-u * 0.8), 0, (0.62 * sin(u * 4.6 + 0.2) + 0.1 * sin(u * 19)) * exp(-u * 0.55)) else CF()
		rope.add(CF(TOWER.x, top, Forms.TORN) * sway * CF(0, -(top + 2) * (if u > 0 then 0.9 else 1), 0), V(1, (top + 2) * (if u > 0 then 0.9 else 1), 1))
		-- the road
		local B = Forms.BREAK
		under.add(CF((B.x0 + B.x1) / 2, -3.3, (B.z0 + B.z1) / 2), V(B.x1 - B.x0 + 2, 0.5, B.z1 - B.z0 + 2))
		road(t)
		for _, q in FLY do
			local cf = flyAt(q, t)
			if cf then
				chunk.add(cf, q.s)
			end
		end
		for _, q in IRON do
			local cf = flyAt(q, t)
			if cf and cf.Y > ROAD.water then
				iron.add(cf, q.s)
			end
		end
		dust(t)
	end
	return P
end
return Place
