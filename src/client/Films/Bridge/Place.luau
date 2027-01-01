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
	The shapes: PlaceForms (the bridge), PlaceCars, PlaceCity; what stands there where no mesh can be made: PlaceSpare. The
	numbers: Plan.
]]
local F = require(script.Parent.Parent:WaitForChild("FilmMath"))
local Plan = require(script.Parent:WaitForChild("Plan"))
local Forms = require(script.Parent:WaitForChild("PlaceForms"))
local Spare = require(script.Parent:WaitForChild("PlaceSpare"))
local V, CF, A, C3, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.new, Color3.fromRGB
local sin, cos, pi, max, min, abs, sqrt, floor, ceil, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.sqrt, math.floor, math.ceil, math.clamp, math.exp
local h, hs, mix, E, span = F.h, F.hs, F.mix, F.ease, F.span
local T, C, ROAD, TOWER, GATE, HAND = Plan.T, Plan.C, Plan.ROAD, Plan.TOWER, Plan.GATE, Plan.HAND
local BAY = Forms.BAY
local STEEL = "SmoothPlastic" -- (painted: bare metal would be black in the shade)

local Place: any = {}
Place.LAST = T.inside -- (from then on the lens is through, and nothing of this can be seen)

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
-- { kind, x, z, turned by, paint, its door open by; over = how far the blast rolls it, rare = not on a weak phone }
local RUST, SAND, BLUE, BONE, GREEN, INK, WINE, TEAL = rgb(184, 84, 58), rgb(206, 176, 136), rgb(112, 146, 180), rgb(222, 212, 198), rgb(128, 146, 110), rgb(92, 96, 112), rgb(158, 72, 78), rgb(96, 150, 152)
local CARS = {
	-- (the one the lens goes past: its nose to us, its far door open)
	{ "sedan", Plan.CAR.X, Plan.CAR.Z, pi + 0.3, BLUE, 1.15 },
	{ "wagon", -15.5, 28, -0.32, BONE, 0.9 },
	{ "van", -22, -15, -0.3, rgb(226, 216, 202) },
	{ "sedan", 20.5, -12, 2.5, RUST, 0, crushed = T.slam + 0.03 },
	{ "wagon", 23, 9, -0.16, GREEN, 0, over = pi / 2 },
	{ "bus", 16, 64, 2.66, C3(1, 1, 1), rare = true },
	{ "sedan", -21, -76, 0.5, WINE, 0.8, over = -pi },
	{ "wagon", 13, -98, -0.9, TEAL, 0, rare = true },
	{ "far", -8, -118, 0.3, BONE }, { "far", 21, -132, -0.15, INK, rare = true }, { "far", -22, -150, 0.1, BLUE }, { "far", 7, -164, 2.1, SAND, rare = true },
	{ "far", -12, -196, -0.3, RUST },
}
-- (nothing stands behind the lens: tools/films/bridge DIR seen says what it ever sees)
-- how wide and how high each is (for what it rests on when it has turned over), how heavy
local SIZE = { sedan = { 6.3, 5, 1 }, wagon = { 6.3, 5.3, 1.05 }, far = { 6.3, 5, 1 }, van = { 7.2, 8.1, 1.5 }, bus = { 8.8, 10.4, 4.4 } }
local FROM = V(GATE.at.X, 0, GATE.at.Z) -- (where the wave comes from, where the blast)
local HURT = V(HAND.wrist.X, 0, HAND.wrist.Z)
-- where the claws go into the road, and where the closing hand drags them (Beast has the same places): { from, to, lands }
local CLAWS = {
	{ V(-2.5, 0, -9), V(0, 0, -16), T.slam }, { V(6.4, 0, -6.5), V(7, 0, -14), T.slam + 0.012 }, { V(16.4, 0, -8), V(14.6, 0, -15), T.slam + 0.034 }, { V(24, 0, -15), V(22, 0, -20), T.rail + 0.08 },
}
local FISTS = V(8, 0, -10)
local LANDS = V(-3.3, 0, -28) -- (client/Films/Bridge, his path at T.land)

-- where the lens is while it is low over the road (client/Films/Bridge; tools/films/bridge DIR lens): { when, place }
local LENS = {
	{ 0.6, V(2.6, 1.6, 7.6) }, { 1, V(1.9, 1.2, 8.2) }, { 1.2, V(1.2, 0.7, 10) }, { 1.5, V(-2.2, 0.9, 14.4) }, { 1.8, V(-7.8, 0.7, 13.8) }, { 2.2, V(-10.6, 0.9, 7.3) }, { 2.6, V(-11, 0.9, 3.6) },
	{ 2.8, V(-11.3, 0.7, -1.4) }, { 3, V(-11.5, 0.8, -12) }, { 3.3, V(-12.1, 1.3, -24.8) }, { 3.4, V(-11.4, 1.5, -23.6) }, { 3.54, V(-6, 1.9, -17.2) },
}
local lensAt = F.at(LENS)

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

	-- ══ WHAT STANDS STILL ══ set once; put away once
	local pools: { any } = {} -- (all of them, for putting away)
	local function own(d: any): any
		local p = kit:pool(d)
		table.insert(pools, { p, d.n })
		return p
	end
	local function still(name: string, n: number, mat: string, o: any?): any
		name = Forms.pick(name, low) -- (a weak phone's has fewer corners)
		-- (only: where it can't be made nothing is put in its place. PlaceSpare stands there then)
		local d: any = { mesh = name, n = n, mat = mat, color = Forms.BASE[name] or C3(1, 1, 1), only = true }
		for a, b in o or {} do
			d[a] = b
		end
		return own(d)
	end
	local fixed: { any } = {} -- { pool, { { cf, scale } } }
	local function lay(p: any, list: { any })
		table.insert(fixed, { p, list })
	end
	local function one(name: string, mat: string, o: any?, list: { any }?)
		list = list or { { CF(), 1 } }
		lay(still(name, #(list :: any), mat, o), list :: any)
	end
	local spare = Spare.new(own, function(name: string): string
		return Forms.pick(name, low)
	end)
	spare.still(lay)
	local a, b = TOWER.z[1], TOWER.z[2]
	local flip = A(0, pi, 0)
	local mid = CF(0, 0, a + b)
	one("brTower", STEEL, nil, { { CF(0, 0, a), 1 }, { CF(0, 0, b), 1 } })
	one("brPier", "Concrete", { cast = false, only = false, like = "plate" }, { { CF(0, 0, a), 1 } })
	local sides, ends = {}, {}
	for s = -1, 1, 2 do
		table.insert(sides, { CF(s * TOWER.x, 0, 0), 1 })
		table.insert(ends, { CF(s * TOWER.x, 0, 0), 1 })
	end
	table.insert(ends, { mid * flip * CF(TOWER.x, 0, 0), 1 })
	one("brCable", STEEL, nil, sides)
	one("brCableEnd", STEEL, nil, ends)
	one("brHangL", STEEL, nil, { { CF(-TOWER.x, 0, 0), 1 } })
	one("brHangR", STEEL, nil, { { CF(TOWER.x, 0, 0), 1 } })
	local list = {}
	for i = 0, 8 do
		list[i + 1] = { CF(0, 0, ROAD.far + (i + 0.5) * BAY * 4), 1 }
	end
	one("brDeck", STEEL, { cast = false }, list)
	one("brRoad", "Asphalt", { cast = false }) -- (at so low a sun it would only darken itself)
	local far = {}
	for z = Forms.NEAR[1] - BAY * 2, ROAD.far - BAY, -BAY * 4 do
		table.insert(far, { CF(0, 0, z), 1 })
	end
	table.insert(far, { CF(0, 0, Forms.NEAR[2] + BAY * 2), 1 })
	one("brRoadFar", "Asphalt", { cast = false }, far)
	-- the railing: bay by bay where one stands, in long pieces further off. The bays at the hand are not in this list
	local near, long = {}, {}
	local zA, zB = a + BAY * 8, b - BAY * 1 -- (from where to where it is made in full)
	local torn = {}
	local function side(s: number): CFrame
		return if s < 0 then flip else CF()
	end
	for s = -1, 1, 2 do
		for i = 0, if s < 0 then 7 else 10 do
			local z = zA + BAY * (i + 0.5)
			local cf = CF(s * ROAD.rail, 0, z) * side(s)
			if s == HAND.rail and abs(z - Forms.TORN) < BAY then
				table.insert(torn, { cf, 1 })
			elseif not low then
				table.insert(near, { cf, 1 })
			end
		end
		for q = zA - BAY * 2, ROAD.far, -BAY * 4 do
			table.insert(long, { CF(s * ROAD.rail, 0, q) * side(s), 1 })
		end
	end
	table.insert(long, { CF(ROAD.rail, 0, zB + BAY * 2), 1 })
	if low then -- (long pieces here too, with a gap at the hand)
		for _, z in { zA + BAY * 2, zA + BAY * 6 } do
			table.insert(long, { CF(-ROAD.rail, 0, z) * flip, 1 })
		end
		for _, z in { zA + BAY * 2, zA + BAY * 8, zA + BAY * 9 } do
			table.insert(long, { CF(ROAD.rail, 0, z), 1 })
		end
	else
		one("brRail", STEEL, nil, near)
	end
	one("brRailFar", STEEL, { cast = false }, long)
	-- the city, the river
	for _, name in Forms.City.PARTS do
		one(name, "SmoothPlastic", { cast = false })
	end
	one("brLit", "Neon", { cast = false })
	one("brRiver", "SmoothPlastic", { cast = false, shine = 0.2, only = false, like = "plate" })
	local B = Forms.BREAK
	lay(own({ shape = "block", n = 1, mat = "Basalt", color = rgb(34, 28, 28), cast = false }), { { CF((B.x0 + B.x1) / 2, -3.3, (B.z0 + B.z1) / 2), V(B.x1 - B.x0 + 2, 0.5, B.z1 - B.z0 + 2) } }) -- (what one sees between the plates)

	-- ══ WHAT MOVES ══ everything has its times; before, between and after them it lies where it is and costs nothing
	local MOVES: { any } = {}
	-- when = { from, to, from, to .. }: while the time is in one of them, or has just gone past one, it is worked out
	local function moves(when: { number }, fn: (number) -> ())
		table.insert(MOVES, { when = when, fn = fn, was = nil })
	end
	local function stir(t: number)
		for _, m in MOVES do
			local was = m.was
			if was == t then
				continue
			end
			local go = was == nil
			if not go then
				local lo, hi = min(was, t), max(was, t)
				local w = m.when
				for i = 1, #w, 2 do
					if w[i] < hi and w[i + 1] > lo then
						go = true
						break
					end
				end
			end
			if go then
				m.fn(t)
			end
			m.was = t
		end
	end

	-- ── lamps ── most of them burn already, until what comes out of the tear takes the current; one is struck by the hand
	local LAMPS = if low then { 2, 4, 5, 6, 7, 8, 9 } else { 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13 }
	local lamp = still("brLamp", #LAMPS, STEEL)
	local mast, shade = spare.spare("brLamp", "cyl", #LAMPS * 2, STEEL, { color = rgb(66, 58, 58), cast = true }), spare.spare("brLamp", "block", #LAMPS, STEEL, { color = rgb(78, 68, 66) })
	local pole, poleS = Spare.rod(V(0, 0, 0), V(0, 24.4, 0), 0.9)
	local arm, armS = Spare.rod(V(0, 24, 0), V(-8.4, 28.6, 0), 0.6)
	local lit = {}
	for _, i in LAMPS do
		if h(i, 91) > 0.3 then
			table.insert(lit, i)
		end
	end
	local bulb = own({ shape = "ball", n = #lit + 4, mat = "Neon", color = rgb(255, 206, 140), cast = false })
	local OUT, WARM = rgb(84, 74, 66), rgb(255, 206, 140)
	for n, i in LAMPS do
		local s = if i % 2 == 0 then 1 else -1
		local z = b - 20 - (i - 2) * BAY * 1.5
		local home = CF(s * 31.2, 0.5, z) * side(s)
		local struck = T.wave + abs(z - GATE.at.Z) / 300
		local shake = clamp(1.5 - abs(z - GATE.at.Z) / 100, 0, 1)
		local falls = s == HAND.rail and abs(z - Forms.TORN) < BAY
		local own2 = table.find(lit, i)
		local gone = T.tear + 0.1 + abs(z - GATE.at.Z) / 320
		local when = { struck, struck + 1.8 }
		if falls then
			table.insert(when, T.rail)
			table.insert(when, T.rail + 1.5)
		end
		if own2 then
			table.insert(when, gone)
			table.insert(when, gone + 0.26)
		end
		moves(when, function(t: number)
			local cf = home
			local u = t - struck
			if u > 0 and u < 1.8 and shake > 0 then
				cf *= A(0.07 * sin(u * 15) * exp(-u * 2.6) * shake, 0, 0)
			end
			if falls then
				local w = clamp((t - T.rail - 0.05) / 0.75, 0, 1)
				cf *= CF(0, 0.4, 0) * A(0.22 * E.out(w * 2), 0, -1.86 * w * w - 0.06 * sin(max(0, t - T.rail - 0.8) * 24) * exp(-max(0, t - T.rail - 0.8) * 7) * (if w >= 1 then 1 else 0)) * CF(0, -0.4, 0)
			end
			lamp:set(n, cf, 1)
			if not mast.none then
				mast:set(n * 2 - 1, cf * pole, poleS)
				mast:set(n * 2, cf * arm, armS)
				shade:set(n, cf * CF(-9.9, 28.55, 0), V(4.8, 0.6, 1.5))
			end
			if own2 then
				local k = if t < gone then 1 elseif t < gone + 0.25 then (if h(floor(t * 40), i) > 0.5 then 1 else 0) else 0
				bulb:set(own2, cf * CF(-10, 27.95, 0), V(2.6, 0.45, 1), if k > 0 then WARM else OUT)
			end
		end)
	end
	local BEACON, beacons = V(1.3, 1.3, 1.3), {}
	for i = 0, 3 do
		beacons[i + 1] = CF((i % 2 * 2 - 1) * TOWER.x, TOWER.high + 15, TOWER.z[1 + floor(i / 2)])
	end
	-- the sun on the water: three lots of scales, each bright in its turn
	local glint = still("brGlint", 3, "Neon", { cast = false })
	local function shine(t: number)
		for i = 1, 3 do
			local w = 0.5 + 0.5 * sin(t * 5.2 + i * 2.1) * sin(t * 3.1 + i * 4)
			glint:set(i, A(0, 0.021 * (i - 2), 0), 1 + 0.11 * (i - 2), nil, 0.05 + 0.6 * w)
		end
		local red = mix(rgb(120, 20, 16), rgb(255, 70, 50), 0.5 + 0.5 * sin(t * 4))
		for i, cf in beacons do
			bulb:set(#lit + i, cf, BEACON, red)
		end
	end

	-- ── the cars: every blow moves them, and they stay where it left them ──
	local many: { [string]: number } = {}
	local kinds: { string } = {}
	local cars: { any } = {}
	for _, c in CARS do
		if not (low and c.rare) then
			table.insert(cars, c)
		end
	end
	for i, c in cars do
		-- (on a weak phone only the one beside the lens is made in full)
		local kind = if low and i > 1 and c[1] ~= "van" then "far" else c[1]
		kinds[i] = kind
		many[kind] = (many[kind] or 0) + 1
	end
	local PAINT, GLASS = { shine = 0.3 }, { shine = 0.25 }
	local MADE: any = {
		sedan = { { "brSedan", PAINT }, { "brSedanT", GLASS } }, wagon = { { "brWagon", PAINT }, { "brWagonT", GLASS } },
		van = { { "brVan", GLASS } }, bus = { { "brBus", GLASS } }, far = { { "brCarFar", { shine = 0.2, cast = false } } },
	}
	local body: any = {}
	for kind, n in many do
		body[kind] = {}
		for k, q in MADE[kind] do
			body[kind][k] = still(q[1], n, STEEL, q[2])
		end
	end
	local open = many.sedan + (many.wagon or 0)
	local door, leaves = still("brDoor", open, STEEL, PAINT), spare.spare("brDoor", "block", open, STEEL, PAINT)
	local blocks = spare.cars(kinds)
	local doors, nth = 0, {} :: { [string]: number }
	local function carAt(q: any, t: number): (CFrame, any)
		local c = q.c
		local px, pz, turn, roll, up, rock = c[2], c[3], c[4], 0, 0, 0
		for _, k in q.kicks do
			local u = t - k.t
			if u > 0 then
				local e = E.out3(u / k.long)
				px += k.move.X * e
				pz += k.move.Z * e
				turn += k.turn * e
				if k.roll ~= 0 then
					roll += k.roll * E.io(u / (k.long * 1.15))
				end
				-- (up and down again, a smaller hop after it)
				local w = u / (k.long * 0.8)
				if w < 1 then
					up = max(up, k.high * 4 * w * (1 - w))
				elseif w < 1.5 then
					up = max(up, k.high * 0.7 * (w - 1) * (1.5 - w) * 4)
				end
				if u < 1.1 then
					rock += k.high * 0.035 * sin(u * 17) * exp(-u * 4.5)
				end
			end
		end
		local s: any = 1
		if q.crushed and t > q.crushed then
			-- (a claw comes down on it: half as high, a little wider, pressed into the road; then it is dragged along)
			local u = E.out3((t - q.crushed) / 0.07)
			s = V(1 + 0.1 * u, 1 - 0.5 * u, 1 + 0.06 * u)
			up = -0.7 * u
			rock += 0.1 * u
			local drag, back = F.io(T.crush, T.rail + 0.06, t), F.io(T.push, T.push + 0.14, t)
			px += 0.4 * back - 1.6 * drag
			pz += 3 * back - 4.2 * drag
		end
		-- what of it is lowest lies on the road
		local foot = 0
		if roll ~= 0 then
			local W, H = q.size[1] / 2, q.size[2]
			local cr, sr = cos(roll), sin(roll)
			foot = min(-W * sr, W * sr, -W * 0.75 * sr + H * cr, W * 0.75 * sr + H * cr)
		end
		return CF(px, up - foot, pz) * A(rock, turn, 0) * A(0, 0, roll + rock * 0.6), s
	end
	for i, c in cars do
		local luck = if i > 6 then i + 2 else i
		local turn = hs(luck, 3)
		local q: any = { c = c, size = SIZE[c[1]], crushed = c.crushed, kicks = {
			kick(c, FROM, T.wave, 300, 5, 2.4, turn * 1.4, 0),
			kick(c, FISTS, T.slam, 420, 1.1, 1.3, turn, 0),
			kick(c, HURT, T.blast, 330, 11, 7, hs(luck, 4) * 1.6, c.over or 0),
		} }
		if i == 1 then -- (the lens stays beside it: it may only go away from it)
			for _, k in q.kicks do
				k.turn, k.move, k.high = 0.06, V(1.4 + 0.3 * abs(k.move.X), 0, k.move.Z * 0.7), k.high * 0.5
			end
		end
		local when = {}
		for _, k in q.kicks do
			table.insert(when, k.t)
			table.insert(when, k.t + max(1.1, k.long * 1.25))
		end
		if c.crushed then
			for _, x in { c.crushed, c.crushed + 0.08, T.crush, T.rail + 0.07, T.push, T.push + 0.15 } do
				table.insert(when, x)
			end
		end
		local kind = kinds[i]
		local n = (nth[kind] or 0) + 1
		nth[kind] = n
		local hinge: Vector3? = nil
		if kind == "sedan" or kind == "wagon" then
			doors += 1
			hinge = Forms.Cars.HINGE
		end
		local leaf, wide, first = doors, c[6] or 0, q.kicks[1].t
		moves(when, function(t: number)
			local cf, s = carAt(q, t)
			for k, p in body[kind] do
				p:set(n, cf, s, if k == 2 then nil else c[5])
			end
			blocks(i, cf, s, c[5])
			if hinge then
				local u = t - first
				local swing = if wide > 0 and u > 0 and u < 1.5 then 0.16 * sin(u * 13) * exp(-u * 3) else 0
				local at = cf * CF(if type(s) == "number" then hinge else hinge * s) * A(0, -max(0, wide + swing), 0)
				door:set(leaf, at, s, c[5])
				if wide > 0 and not leaves.none then
					leaves:set(leaf, at * CF(0.1, 2.1, 1.75), V(0.35, 2.3, 3.4), c[5])
				end
			end
		end)
	end

	-- ── the railing at the hand, and the hanger that stood there ──
	local railing = still("brRail", #torn, STEEL)
	local bow = still("brRailTorn", 1, STEEL)
	local kerb = still("brKerbTorn", 1, "Concrete", { only = false, like = "plate" })
	local rope = still("brRope", 1, STEEL)
	local cord = spare.spare("brRope", "cyl", 1, STEEL, { color = Forms.BASE.brRope })
	-- (in blocks: the rails and posts of the two bays as they stand; then the same, drawn in like a bow)
	local RAILC = Forms.BASE.brRope
	local bars = spare.spare("brRail", "block", 9, STEEL, { color = RAILC, cast = true })
	local STANDS, BENT = {}, {}
	for _, y in { 4.25, 2.7, 1.15 } do
		table.insert(STANDS, { V(0, y, -BAY), V(0, y, BAY), if y > 4 then 0.55 else 0.28 })
	end
	for i = 0, 3 do
		table.insert(STANDS, { V(0, 0.4, BAY * (i * 0.5 - 0.75)), V(0, 4.3, BAY * (i * 0.5 - 0.75)), 0.6 })
	end
	for e = -1, 1, 2 do
		for _, q in { { 4.25, 3.5, 1.8, 0.5 }, { 2, 1.5, 0.9, 0.3 } } do
			local one1, two, three = V(0, q[1], e * BAY), V(-3.6, q[2], e * BAY * 0.47), V(-8, q[3], 0)
			table.insert(BENT, { one1, two, q[4] })
			table.insert(BENT, { two, three, q[4] })
		end
	end
	table.insert(BENT, { V(-10.4, 0.5, 0.5), V(-7.6, 1.9, 0), 0.6 })
	moves({ T.rail - 0.05, T.rail + 0.13, T.push, T.lift + 0.12 }, function(t: number)
		local pull = t - (T.rail - 0.03)
		if pull < 0 and not bars.none then
			for i = 1, 9 do
				local q = STANDS[i]
				if q then
					local cf, size2 = Spare.beam(q[1], q[2], q[3], q[3])
					bars:set(i, CF(ROAD.rail, 0, Forms.TORN) * cf, size2)
				else
					bars:off(i)
				end
			end
		end
		for i, q in torn do
			if pull < 0 then
				railing:set(i, q[1], 1)
			else
				railing:off(i)
			end
		end
		if pull < 0 then
			kerb:off(1)
			bow:off(1)
			return
		end
		local k = E.out3(pull / 0.15)
		local home = CF(ROAD.rail, 0, Forms.TORN)
		kerb:set(1, home, 1)
		-- (drawn in, then it comes off the posts and lies over the road)
		local w = F.io(T.push, T.lift + 0.1, t)
		local at, s = home * CF(-1.5 * w, -0.3 * w, 0.8 * w) * A(0, 0.05 * w, 0.42 * w), V(0.1 + 0.9 * k, 1 - 0.1 * w, 1)
		bow:set(1, at, s)
		if not bars.none then
			for i, q in BENT do
				local cf, size2 = Spare.beam(q[1] * s, q[2] * s, q[3], q[3])
				bars:set(i, at * cf, size2)
			end
		end
	end)
	local top = Forms.cable(Forms.TORN)
	moves({ T.rail, 99 }, function(t: number)
		local u = t - (T.rail + 0.02)
		local sway = if u > 0 then A(0.16 * sin(u * 6.1) * exp(-u * 0.8), 0, (0.62 * sin(u * 4.6 + 0.2) + 0.1 * sin(u * 19)) * exp(-u * 0.55)) else CF()
		local L = (top + 2) * (if u > 0 then 0.9 else 1)
		local at = CF(TOWER.x, top, Forms.TORN) * sway
		rope:set(1, at * CF(0, -L, 0), V(1, L, 1))
		if not cord.none then
			cord:set(1, at * CF(0, -L / 2, 0) * A(0, 0, pi / 2), V(L, 0.6, 0.6))
		end
	end)

	-- ── the plates of the road ── each goes down toward what struck it, is drawn along when the hand closes, heaves, stays
	local PLATES = Forms.pick("brPlates", low)
	local shape = kit.Shapes.get(PLATES)
	local plates = kit:live(PLATES, shape, { mat = "Asphalt", box = V(110, 70, 110) })
	local at0 = CF(shape.mid)
	local corners = table.clone(shape.v)
	local stirred = true -- (one of them has moved)
	local function snap(u: number, long: number): number
		return if u <= 0 then 0 else E.out3(u / long)
	end
	local LEAST = 0.004 -- (a blow that moves it by less than this has not reached it)
	local CLOSED = 1.72 -- (the hand is a fist)
	local function plateAt(e: any, t: number): (number, number, number, number, number) -- (how far it is moved, its turn about X and Z)
		local mx, my, mz, lx, lz = 0, 0, 0, 0, 0
		local r = e.rough
		-- the wave goes through the road like through a cloth, and what was whole is in pieces
		local u = t - e.wave
		if u > 0 then
			local k = snap(u, 0.16)
			my += (if u < 0.16 then 0.5 * sin(u / 0.16 * pi) else 0) - 0.1 * (0.5 + 0.5 * r) * k
			lx += 0.012 * r * k
			lz += 0.01 * e.luck[1] * k
		end
		local close = F.io(T.crush, CLOSED, t)
		for _, c in e.claws do
			local v = t - c.at
			if v > 0 then
				local k = snap(v, 0.06)
				my += (-2.3 * c.w + 0.55 * c.ring * (if v < 0.4 then 1 + 0.4 * sin(v * 40) * exp(-v * 14) else 1)) * k
				local a2 = (0.1 * c.ring - 0.748 * c.w * (1 - c.w)) * k
				lx += c.nz * a2
				lz -= c.nx * a2
				local d = close * c.drag
				if d > 0 then
					mx += 1.5 * c.px * d
					my -= 0.7 * d
					mz += 1.5 * c.pz * d
					lx += 0.12 * r * d
					lz += 0.1 * e.luck[2] * d
				end
			end
		end
		if close > 0 and e.heap > 0 then
			local k = e.heap * close
			my += 1.5 * k
			mz -= 0.9 * k
			lx += 0.24 * r * k
			lz += 0.18 * e.luck[3] * k
		end
		if e.shove > 0 and t > T.push then
			local k = e.shove * snap(t - T.push, 0.12)
			my += 0.9 * k
			mz += 1.1 * k
			lx -= (0.18 + 0.1 * r) * k
			lz += 0.14 * e.luck[4] * k
		end
		local b2 = e.blast
		local v = t - b2.at
		if v > 0 then
			local k = snap(v, 0.09)
			my += (0.9 * b2.ring - 1.9 * b2.k) * k + (if v < 0.2 then 0.8 * b2.ring * sin(v / 0.2 * pi) else 0)
			local a2 = (0.13 * b2.ring - 0.4 * b2.k * (1 - b2.k)) * k
			local w = 0.07 * (b2.k + b2.ring) * k
			lx += b2.nz * a2 + r * w
			lz += e.luck[5] * w - b2.nx * a2
		end
		local free = e.free
		return mx * free, my * free, mz * free, lx * free, lz * free
	end
	-- what the blows do to a piece of it whose middle is there; and when (windows, for `moves`)
	local function struckAt(mid0: Vector3, i: number): (any, { number })
		local q = { mid = mid0 }
		local e: any = { mid = mid0, claws = {}, rough = hs(i, 6) }
		e.luck = { hs(e.rough * 99), hs(e.rough * 31), hs(e.rough * 17), hs(e.rough * 53), hs(e.rough * 71) }
		-- (the plates at the edge keep to the road beside them)
		local rim = min(q.mid.X - B.x0, B.x1 - q.mid.X, q.mid.Z - B.z0, B.z1 - q.mid.Z)
		e.free = clamp((rim - 1.5) / 5, 0.15, 1)
		-- (on the left the lens goes along, a stud over the road: it stays flat there)
		if q.mid.Z > -30 then
			e.free *= clamp((q.mid.X + 13) / 8, 0.06, 1)
		end
		-- (and where he slides after the cut, and between him and the lens: nothing stands up before him)
		local way = V(-5.8, 0, -13) - LANDS
		local off2 = q.mid - (LANDS + way * clamp((q.mid - LANDS):Dot(way) / way.Magnitude ^ 2, 0, 1))
		e.free *= clamp((off2.Magnitude - 3) / 4.5, 0.08, 1)
		local when = {}
		local function at(from: number, to: number)
			table.insert(when, from)
			table.insert(when, to)
		end
		e.wave = T.wave + max(0, q.mid.Z - GATE.at.Z) / 300
		at(e.wave, e.wave + 0.17)
		local dragged = false
		for _, c in CLAWS do
			local d = q.mid - c[1]
			local L = d.Magnitude
			local pull = c[2] - c[1]
			local along = q.mid - c[1]:Lerp(c[2], clamp(d:Dot(pull) / pull.Magnitude ^ 2, 0, 1))
			local w, ring, drag = exp(-(L / 4.6) ^ 2), exp(-((L - 7.5) / 3) ^ 2), exp(-(along.Magnitude / 4) ^ 2)
			if w > LEAST or ring > LEAST or drag > LEAST then
				local n = if L > 0.1 then d / L else V(1, 0, 0)
				local when2 = c[3] + L / 500
				table.insert(e.claws, { w = w, ring = ring, drag = if drag > LEAST then drag else 0, nx = n.X, nz = n.Z, px = pull.Unit.X, pz = pull.Unit.Z, at = when2 })
				at(when2, when2 + 0.41)
				dragged = dragged or drag > LEAST
			end
		end
		local d = q.mid - HURT
		local L = d.Magnitude
		local n = if L > 0.1 then d / L else V(1, 0, 0)
		e.blast = { k = exp(-(L / 13) ^ 2), ring = exp(-((L - 15) / 4.5) ^ 2), nx = n.X, nz = n.Z, at = T.blast + L / 420 }
		if e.blast.k > LEAST or e.blast.ring > LEAST then
			at(e.blast.at, e.blast.at + 0.21)
		else
			e.blast.at = 1e9
		end
		-- (where the road is pushed together when the hand closes, and the other way when it shoves)
		e.heap = exp(-((q.mid.Z + 21) / 4.5) ^ 2) * clamp(1.3 - abs(q.mid.X - 8) / 15, 0, 1)
		e.shove = exp(-((q.mid.Z + 5) / 4) ^ 2) * clamp(1.3 - abs(q.mid.X - 9) / 16, 0, 1)
		e.heap, e.shove = if e.heap > LEAST then e.heap else 0, if e.shove > LEAST then e.shove else 0
		if dragged or e.heap > 0 then
			at(T.crush, CLOSED + 0.01)
		end
		if e.shove > 0 then
			at(T.push, T.push + 0.13)
		end
		return e, when
	end
	local PL = {}
	for i, q in Forms.PLATES[PLATES] do
		local e, when = struckAt(q.mid, i)
		-- (its corners, told from its middle)
		local hub = q.mid - shape.mid
		local hx, hy, hz = hub.X, hub.Y, hub.Z
		local off = {}
		for k = q.first, q.last do
			local o = shape.v[k] - hub
			table.insert(off, o.X)
			table.insert(off, o.Y)
			table.insert(off, o.Z)
		end
		local first, last = q.first, q.last
		moves(when, function(t: number)
			local mx, my, mz, lx, lz = plateAt(e, t)
			local cx, sx, cz, sz = cos(lx), sin(lx), cos(lz), sin(lz)
			mx += hx
			my += hy
			mz += hz
			local o = 1
			for k = first, last do
				local x, y, z = off[o], off[o + 1], off[o + 2]
				o += 3
				local y2 = x * sz + y * cz
				corners[k] = V(mx + x * cz - y * sz, my + y2 * cx - z * sx, mz + y2 * sx + z * cx)
			end
			stirred = true
		end)
		PL[i] = e
	end
	-- (and in blocks)
	local flat, flats = spare.plates()
	for i, q in flats do
		local e, when = struckAt(q.mid, i)
		moves(when, function(t: number)
			if not flat.none then
				local mx, my, mz, lx, lz = plateAt(e, t)
				flat:set(i, CF(q.mid.X + mx, my - q.size.Y / 2, q.mid.Z + mz) * A(lx, 0, lz), q.size, q.tone)
			end
		end)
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
		local _, my, _, lx, lz = plateAt(near2, t)
		return my + (x - near2.mid.X) * lz - (z - near2.mid.Z) * lx
	end

	-- ── what flies: pieces of the road, iron of the railing ── their whole way is known from the start
	local G = 78
	local CHUNKS, IRONS = if low then 50 else 150, if low then 5 else 16
	local chunk = still("brChunk", CHUNKS, "Concrete", { cast = not low, only = false, like = "Wedge" })
	local iron = own({ shape = "cyl", n = IRONS, mat = STEEL, color = C.steel })
	local function flyAt(q: any, t: number): CFrame?
		local u = t - q.t
		if u < 0 then
			return nil
		end
		local vx, vz = q.v.X, q.v.Z
		if u < q.a then
			return CF(q.p.X + vx * u, q.p.Y + q.v.Y * u - G / 2 * u * u, q.p.Z + vz * u) * CFrame.fromAxisAngle(q.axis, q.spin * u)
		end
		local w = u - q.a
		local slide = q.a + 0.06 * (1 - exp(-w * 5))
		local y = if w < q.b then q.hop * w - G / 2 * w * w else 0
		local at = CF(q.p.X + vx * slide, q.foot + y, q.p.Z + vz * slide)
		local k = w / max(0.06, q.b)
		return at * (if k >= 1 then q.turn else CFrame.fromAxisAngle(q.axis, q.spin * (q.a + 0.3 * w)):Lerp(q.turn, E.out(k)))
	end
	local flown: { [any]: number } = {}
	local function throw(into: any, when: number, p: Vector3, v: Vector3, s: Vector3, i: number, floorY: number)
		-- (up and down, once more a third as high, then it slides to rest)
		local q: any = { t = when, p = p, v = v, s = s, axis = F.hv(i + 7), spin = (5 + 12 * h(i, 31)) * (if h(i, 32) > 0.5 then 1 else -1), foot = floorY + s.Y * 0.16 }
		q.a = (v.Y + sqrt(max(0, v.Y * v.Y + 2 * G * max(0, p.Y - q.foot)))) / G
		q.hop = clamp((G * q.a - v.Y) * 0.26, 0, 16)
		q.b = 2 * q.hop / G
		q.turn = A(0, h(i, 33) * 6, 0) * A(0.25 * hs(i, 34), 0, 0.25 * hs(i, 35))
		-- (none of the large ones comes to rest where the lens goes, low over the road; and right under it only grit)
		if into == chunk then
			local rest = V(p.X + v.X * (q.a + 0.06), 0, p.Z + v.Z * (q.a + 0.06))
			local most = if rest.X > -16 and rest.X < 4 and rest.Z > (if rest.X < -7 then -28 else 2) and rest.Z < 14 then 0.5 else s.X
			-- (how large it may be, so far from the lens)
			local function near(off: number)
				most = min(most, max(0.14, 0.2 * off - 0.1))
			end
			for k = 1, #LENS - 1 do
				local a2 = V(LENS[k][2].X, 0, LENS[k][2].Z)
				local d = V(LENS[k + 1][2].X, 0, LENS[k + 1][2].Z) - a2
				near((rest - a2 - d * clamp((rest - a2):Dot(d) / d:Dot(d), 0, 1)).Magnitude)
			end
			for k = ceil(max(when, LENS[1][1]) * 30), floor(min(when + q.a + q.b, LENS[#LENS][1]) * 30) do -- (and on its way)
				local cf = flyAt(q, k / 30)
				if cf then
					near((cf.Position - lensAt(k / 30)).Magnitude)
				end
			end
			if most < s.X then
				q.s = s * (most / s.X)
				q.foot = floorY + q.s.Y * 0.16
			end
		end
		local n = (flown[into] or 0) + 1
		flown[into] = n
		moves({ when, when + q.a + max(q.b, 0.06) + 0.9 }, function(t: number)
			local cf = flyAt(q, t)
			if cf and cf.Y > ROAD.water then
				into:set(n, cf, q.s)
			else
				into:off(n)
			end
		end)
	end
	local function size(i: number, most: number): Vector3
		local k = most * (0.22 + 0.78 * h(i, 21) ^ 2.6)
		return V(k, k * (0.55 + 0.5 * h(i, 22)), k * (0.75 + 0.4 * h(i, 23)))
	end
	local share = CHUNKS / 150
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
		throw(chunk, T.wave + (p.Z - GATE.at.Z) / 300, p, V(hs(i, 2) * 12 + p.X * 0.2, 7 + 15 * h(i, 3), 22 + 40 * h(i, 4)), size(i, 1.5), i, 0)
	end)
	burst(50, function(i) -- (the hand comes down)
		local c = CLAWS[1 + i % 3]
		local a2 = h(i, 1) * 2 * pi
		local d = V(cos(a2), 0, sin(a2))
		throw(chunk, c[3] + 0.02 * h(i, 5), c[1] + d * 2, d * (9 + 20 * h(i, 2)) + V(0, 20 + 32 * h(i, 3), 5), size(i, 2.9), i, 0)
	end)
	burst(20, function(i) -- (it closes, and it shoves)
		local late = i % 2 == 0
		local p = if late then V(8 + hs(i, 1) * 14, 0.6, -5) else V(8 + hs(i, 1) * 12, 0.8, -20)
		throw(chunk, if late then T.push + 0.03 * h(i, 6) else T.crush + 0.18 * h(i, 6), p, V(hs(i, 2) * 9, 12 + 14 * h(i, 3), if late then 16 + 18 * h(i, 4) else -4 + 8 * h(i, 4)), size(i, 2.2), i, 0.4)
	end)
	burst(46, function(i) -- (the blast under the wrist)
		local a2 = h(i, 1) * 2 * pi
		local d = V(cos(a2), 0, sin(a2))
		local r = 4 + 15 * h(i, 2)
		throw(chunk, T.blast + r / 420, HURT + d * r, d * (16 + 30 * h(i, 3)) + V(0, 16 + 34 * h(i, 4) * (1.2 - r / 24), 0), size(i, 2.5), i, 0)
	end)
	for i = 1, IRONS do
		local z = Forms.TORN + hs(i, 51) * BAY * 0.8
		local out = i % 3 ~= 0
		throw(iron, T.rail - 0.02 + 0.1 * h(i, 52), V(ROAD.rail, 2.5, z), V(if out then 12 + 22 * h(i, 53) else -10 - 14 * h(i, 53), 14 + 22 * h(i, 54), hs(i, 55) * 20), V(1.6 + 1.6 * h(i, 56), 0.22, 0.22), i, if out then -400 else 0.1)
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
		local on = t < Place.LAST
		if on ~= shown then
			shown = on
			if on then
				for _, q in fixed do
					for i, x in q[2] do
						q[1]:set(i, x[1], x[2], x[3])
					end
				end
				stirred = true
			else
				for _, q in pools do
					for i = 1, q[2] do
						q[1]:off(i)
					end
				end
				for _, m in MOVES do
					m.was = nil
				end
				plates:off()
				for _, e in { drift, motes, front } do
					e.rate = 0
				end
			end
		end
		if on then
			shine(t)
			stir(t)
			plates:set(at0, corners, nil, nil, not stirred)
			stirred = false
			dust(t)
		else
			was = t
		end
	end
	return P
end
return Place
