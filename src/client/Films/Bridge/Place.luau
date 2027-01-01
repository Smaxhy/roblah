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
	{ "sedan", Plan.CAR.X, Plan.CAR.Z, 0.3, BLUE, 1.15 },
	{ "wagon", -14.5, 27, -0.32, BONE, 0.9 },
	{ "van", -20.5, -18, -0.42, rgb(196, 188, 176) },
	{ "sedan", 20.5, -39, 2.5, RUST, 0, crushed = true },
	{ "wagon", 22.5, 2, -0.16, GREEN, 0 },
	{ "bus", 16, 64, 2.66, C3(1, 1, 1) },
	{ "sedan", -7, 50, 0.9, SAND, 1.2 },
	{ "wagon", -22.5, 76, 0.1, INK, 0.5 },
	{ "sedan", -21, -74, 0.5, WINE, 0.8 },
	{ "wagon", 13, -96, -0.9, TEAL, 0 },
	{ "far", -8, -118, 0.3, BONE }, { "far", 21, -132, -0.15, INK }, { "far", -22, -150, 0.1, BLUE }, { "far", 7, -164, 2.1, SAND },
	{ "far", -12, -196, -0.3, RUST }, { "far", 19, -206, 0.06, GREEN }, { "far", -3, 112, 0.2, INK }, { "far", 20, 128, 0, WINE }, { "far", -19, 132, 2.9, SAND }, { "far", 5, 158, -0.4, BONE },
}
-- how wide and how high each is (for what it rests on when it has turned over), how heavy
local SIZE = { sedan = { 6.3, 5, 1 }, wagon = { 6.3, 5.3, 1.05 }, far = { 6.3, 5, 1 }, van = { 7.2, 8.1, 1.5 }, bus = { 8.8, 10.4, 4.4 } }
local FROM = V(GATE.at.X, 0, GATE.at.Z) -- (where the wave comes from, where the blast)
local HURT = V(HAND.wrist.X, 0, HAND.wrist.Z)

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
	one("brHangEnd", STEEL, nil, ends)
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
	P.torn = {}
	for s = -1, 1, 2 do
		local z, i = zA + BAY / 2, 0
		while z < zB do
			i += 1
			local cf = CF(s * ROAD.rail, 0, z) * (if s < 0 then flip else CF())
			if s == HAND.rail and abs(z - (HAND.grip.Z + 2)) < BAY * 1.6 then
				table.insert(P.torn, { cf = cf, z = z })
			else
				table.insert(near, { cf, 1 })
			end
			z += BAY
		end
		for q = zA - BAY * 2, ROAD.far, -BAY * 4 do
			table.insert(long, { CF(s * ROAD.rail, 0, q) * (if s < 0 then flip else CF()), 1 })
		end
		for q = zB + BAY * 2, 290, BAY * 4 do
			table.insert(long, { CF(s * ROAD.rail, 0, q) * (if s < 0 then flip else CF()), 1 })
		end
	end
	one("brRail", STEEL, nil, near)
	one("brRailFar", STEEL, { cast = false }, long)
	-- the city, the river
	one("brCity1", "SmoothPlastic", { cast = false })
	one("brLit1", "Neon", { cast = false })
	one("brCity2", "SmoothPlastic", { cast = false })
	one("brLit2", "Neon", { cast = false })
	one("brCity3", "SmoothPlastic", { cast = false })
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
	local glint = {}
	for i = 1, 3 do
		glint[i] = pile({ mesh = "brGlint" .. i, n = 1, mat = "Neon", color = Forms.BASE["brGlint" .. i], cast = false, fixed = true })
	end
	local lamp = pile({ mesh = "brLamp", n = 18, mat = STEEL, fixed = true })
	local bulb = pile({ shape = "ball", n = 24, mat = "Neon", color = rgb(255, 206, 140), cast = false, fixed = true })
	local body: any = {
		sedan = { pile({ mesh = "brSedan", n = 4, mat = "SmoothPlastic", shine = 0.3, fixed = true }), pile({ mesh = "brSedanT", n = 4, mat = "SmoothPlastic", shine = 0.25, fixed = true }) },
		wagon = { pile({ mesh = "brWagon", n = 4, mat = "SmoothPlastic", shine = 0.3, fixed = true }), pile({ mesh = "brWagonT", n = 4, mat = "SmoothPlastic", shine = 0.25, fixed = true }) },
		van = { pile({ mesh = "brVan", n = 1, mat = "SmoothPlastic", shine = 0.2, fixed = true }) },
		bus = { pile({ mesh = "brBus", n = 1, mat = "SmoothPlastic", shine = 0.2, fixed = true }) },
		far = { pile({ mesh = "brCarFar", n = 10, mat = "SmoothPlastic", shine = 0.2, fixed = true, cast = false }) },
	}
	local door = pile({ mesh = "brDoor", n = 8, mat = "SmoothPlastic", shine = 0.3, fixed = true })
	local railing = pile({ mesh = "brRail", n = 4, mat = STEEL, fixed = true })
	local rope = pile({ mesh = "brRope", n = 1, mat = STEEL, color = C.steel, fixed = true })
	local shape = kit.Shapes.get("brPlates")
	local plates = kit:live("brPlates", shape, { mat = "Asphalt", box = V(110, 70, 110) })
	local at0 = CF(shape.mid)

	local cars = {}
	for i, c in CARS do
		local s = hs(i, 3)
		local q: any = { c = c, size = SIZE[c[1]] }
		q.kicks = {
			kick(c, FROM, T.wave, 260, 5.5, 2.6, s * 1.4, 0),
			kick(c, HURT, T.blast, 330, 12, 7, hs(i, 4) * 1.6, if c[1] ~= "bus" and c[1] ~= "van" and (i == 5 or i == 9) then (if i == 9 then -pi else pi / 2) else 0),
		}
		cars[i] = q
	end

	-- ── a car, where it is at t ──
	local function carAt(q: any, t: number): (CFrame, number)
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
		return CF(p.X, up - foot, p.Z) * A(rock, turn, 0) * A(0, 0, roll + rock * 0.6), up
	end

	function P.road(x: number, z: number, t: number): number
		return 0
	end

	local shown = false
	function P.at(t: number, _clock: number)
		local on = t <= Place.LAST
		if on ~= shown then
			shown = on
			lights(on)
			if not on then
				plates:off()
			end
		end
		if not on then
			return
		end
		-- the sun on the water: three lots of scales, each bright in its turn
		for i, g in glint do
			local w = 0.5 + 0.5 * sin(t * 5.2 + i * 2.1) * sin(t * 3.1 + i * 4)
			g.add(CF(0, 0, 0), 1, nil, 0.1 + 0.62 * w)
		end
		-- lamps: most of them burn already, until what comes out of the tear takes the current
		for i = 0, 17 do
			local s = if i % 2 == 0 then 1 else -1
			local z = b - 20 - (i - 2) * BAY * 1.5
			local cf = CF(s * 31.2, 0.5, z) * (if s < 0 then flip else CF())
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
			local cf = carAt(q, t)
			local s: any = 1
			for _, x in body[c[1]] do
				x.add(cf, s, if x.def.mesh == "brSedanT" or x.def.mesh == "brWagonT" then nil else c[5])
			end
			if c[1] == "sedan" or c[1] == "wagon" then
				door.add(cf * CF(Forms.Cars.HINGE) * A(0, -(c[6] or 0), 0), s, c[5])
			end
		end
		for _, q in P.torn do
			railing.add(q.cf, 1)
		end
		local z = a + BAY * Forms.LOOSE
		rope.add(CF(TOWER.x, -2, z), V(1, Forms.cable(z) + 2, 1))
		plates:set(at0, shape.v, nil, nil, true)
	end
	return P
end
return Place
