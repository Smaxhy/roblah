--[[
	THE CITY SEEN FROM A GREAT HEIGHT (BitLeveling, ORIGINAL): what lies outside the windows, the terrace and the
	rail of a home, a hall or an office far above the street (a "high" view of Hunter/RoomShell). No real place.

	Plain parts, no meshes, no pictures, nothing see-through that matters: near towers beside and below you with
	their roofs, your own tower going down to the street, streets with cars, the river and its bridge, a middle
	layer of blocks, the far skyline, hills, and a sky that closes all round. Everything is colored by how far it
	is (the haze is IN the colors) and by the hour: windows come on in groups, one house after the other.

	The server only leaves a mark (HighCity.mark); each client that stands there builds its own (client/HighView),
	so it costs no traffic, needs no streaming and is as fine as that player's graphics level.

		HighCity.mark(model, base, bounds, o)        server: where one is; o { tall, sides, top, seed }
		HighCity.read(mark) -> spec                  what a mark says
		HighCity.raise(parent, spec, o) -> city      the parts; o { quality = "high" | "medium" | "low", rest = fn? }
		HighCity.time(city, hour, weather, from?, n?) -> next    colors it for that hour (n: how many at a time)
		HighCity.step(city, now, move?)              what moves: cars, a helicopter, an airship, clouds, lights
		HighCity.mood(Moods, hour, weather)          the light in a room with such windows
		HighCity.lamps(city) -> times                how much brighter its lamps burn at this hour

	The view's own studs: x and z from the middle of the home, y = 0 its ground floor, north is -z.
]]

local HighCity = {}

HighCity.TAG = "HighView"
HighCity.FAR = 300 -- (where the sky stands: nobody else's home is nearer than that)
HighCity.TALL = 100 -- (how high a high floor is, when its plan doesn't say)

local V, CF, C, M = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material
local rad = math.rad
local UP = CFrame.Angles(0, 0, rad(90))
local BALL, ROD = Enum.PartType.Ball, Enum.PartType.Cylinder

-- how much of everything there is
HighCity.LEVEL = {
	high = { floors = 6.6, panes = 12, fins = true, mid = 88, rowsUp = 5, midPanes = 2, rows = 84, sparks = 110, far = 46, farPanes = 2, cars = 46, stars = 46, clouds = 9, sides = 16, bands = 1, small = true, bits = true },
	medium = { floors = 9, panes = 8, fins = true, mid = 60, rowsUp = 3, midPanes = 1, rows = 46, sparks = 60, far = 34, farPanes = 1, cars = 32, stars = 34, clouds = 6, sides = 12, bands = 2, small = true },
	low = { floors = 11, panes = 4, fins = false, mid = 36, rowsUp = 2, midPanes = 1, rows = 16, sparks = 26, far = 22, farPanes = 1, cars = 12, stars = 14, clouds = 3, sides = 8, bands = 2, small = false },
}

-- ── the hours ───────────────────────────────────────────────────────────────
-- haze: what far things turn into, and the foot of the sky; low, mid, top: up the sky. light: how bright a lit
-- part comes out in this room's light (HighCity.mood), so its color can make up for it. lit: how many windows
local function hour(h, haze, low, mid, top, light, lit, o)
	local t = { h = h, haze = haze, low = low, mid = mid, top = top, light = light, lit = lit, stars = 0, warm = 0, night = 0, cloud = C(240, 240, 240), sun = C(255, 246, 224) }
	for k, v in o do
		t[k] = v
	end
	return t
end
local NIGHT = { stars = 1, night = 1, cloud = C(70, 74, 104) }
local HOURS = {
	hour(0, C(56, 58, 92), C(40, 44, 80), C(22, 28, 60), C(12, 16, 42), 0.5, 0.62, NIGHT),
	hour(4.6, C(58, 60, 94), C(42, 46, 82), C(24, 30, 62), C(14, 18, 44), 0.5, 0.36, NIGHT),
	hour(6.1, C(226, 172, 156), C(196, 156, 168), C(126, 132, 176), C(68, 90, 146), 0.75, 0.3, { warm = 0.8, stars = 0.1, night = 0.35, cloud = C(244, 196, 186), sun = C(255, 196, 140) }),
	hour(7.8, C(206, 216, 224), C(170, 200, 226), C(118, 164, 214), C(80, 130, 194), 0.9, 0.06, { cloud = C(246, 240, 232) }),
	hour(12, C(202, 218, 230), C(162, 198, 230), C(108, 160, 216), C(72, 126, 196), 0.9, 0, { cloud = C(246, 248, 250) }),
	hour(16, C(214, 214, 214), C(176, 198, 218), C(120, 160, 206), C(80, 124, 184), 0.9, 0.03, { cloud = C(250, 240, 226) }),
	hour(17.8, C(240, 180, 134), C(226, 164, 146), C(142, 138, 174), C(76, 92, 148), 0.8, 0.3, { warm = 1, night = 0.2, cloud = C(248, 190, 160), sun = C(255, 178, 104) }),
	hour(18.9, C(150, 108, 132), C(112, 92, 136), C(62, 68, 118), C(32, 42, 88), 0.62, 0.72, { warm = 0.7, stars = 0.35, night = 0.8, cloud = C(142, 104, 134), sun = C(255, 140, 90) }),
	hour(20.2, C(62, 60, 96), C(44, 46, 84), C(24, 30, 64), C(12, 16, 44), 0.5, 0.96, NIGHT),
	hour(23, C(56, 58, 92), C(40, 44, 80), C(22, 28, 60), C(12, 16, 42), 0.5, 0.84, NIGHT),
	hour(24, C(56, 58, 92), C(40, 44, 80), C(22, 28, 60), C(12, 16, 42), 0.5, 0.62, NIGHT),
}
local function mix(a: any, b: any, k: number): any
	local t = {}
	for key, v in a do
		t[key] = if type(v) == "number" then v + (b[key] - v) * k else v:Lerp(b[key], k)
	end
	return t
end
function HighCity.sky(clock: number, weather: string?): any
	local h = clock % 24
	local a, b = HOURS[1], HOURS[#HOURS]
	for i = 2, #HOURS do
		if h <= HOURS[i].h then
			a, b = HOURS[i - 1], HOURS[i]
			break
		end
	end
	local s = mix(a, b, (h - a.h) / math.max(0.01, b.h - a.h))
	s.h, s.thick = h, 0
	if weather == "rain" or weather == "fog" then
		-- (a closed sky: everything leans to one grey, and the far end of the city goes)
		local grey = C(168, 176, 186):Lerp(C(50, 54, 74), s.night)
		for key, k in { haze = 0.75, low = 0.8, mid = 0.8, top = 0.7, cloud = 0.6 } do
			s[key] = s[key]:Lerp(grey, k)
		end
		s.stars, s.warm = 0, s.warm * 0.2
		s.thick = if weather == "fog" then 0.4 else 0.24
	end
	return s
end

-- the light in a room like that: by day the warm light every home has, with the real hour's sun in it; at night
-- the lamps do more of it, and the terrace lies in the dark
function HighCity.mood(Moods: any, clock: number, weather: string?): any
	local s = HighCity.sky(clock, weather)
	local m = Moods.interior("home")
	local n = s.night
	m.clock = clock % 24
	m.brightness = 1.35 - 0.75 * n
	m.ambient = m.ambient:Lerp(C(110, 106, 124), n)
	m.outdoor = m.ambient
	m.exposure = 0.08
	return m
end

-- how much brighter the home's own lamps burn then
function HighCity.lamps(city: any): number
	return 1 + 1.2 * (city.now and city.now.night or 0)
end

-- ── the mark ────────────────────────────────────────────────────────────────
function HighCity.mark(model: Instance, base: CFrame, bounds: { number }, o: any): Instance
	local p = Instance.new("Part")
	p.Name = "HighViewMark"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Transparency = V(1, 1, 1), 1
	p.CFrame = base * CF((bounds[1] + bounds[3]) / 2, 0, (bounds[2] + bounds[4]) / 2)
	p:SetAttribute("Half", V((bounds[3] - bounds[1]) / 2, 0, (bounds[4] - bounds[2]) / 2))
	p:SetAttribute("Tall", o.tall or HighCity.TALL)
	p:SetAttribute("Sides", o.sides or "NEW")
	p:SetAttribute("Roof", o.roof or V(0, 0, 0)) -- (how high the roof is, and where it begins and ends: z, then x)
	p:SetAttribute("RoofX", o.roofX or Vector2.new(0, 0))
	p:SetAttribute("Seed", o.seed or 1)
	p:SetAttribute("Open", o.open == true) -- (nothing between it and the river)
	p:AddTag(HighCity.TAG)
	p.Parent = model
	return p
end
function HighCity.find(root: Instance): Instance?
	return root:FindFirstChild("HighViewMark", true)
end
function HighCity.read(p: any): any
	local half, roof, roofX = p:GetAttribute("Half"), p:GetAttribute("Roof"), p:GetAttribute("RoofX")
	return { cf = p.CFrame, hx = half.X, hz = half.Z, tall = p:GetAttribute("Tall"), sides = p:GetAttribute("Sides"), roof = roof.X, r0 = roof.Y, r1 = roof.Z, rx0 = roofX.X, rx1 = roofX.Y, seed = p:GetAttribute("Seed"), open = p:GetAttribute("Open") == true }
end

local paint: (any, any) -> () = nil :: any -- (below: a part's color at an hour)

-- ── the parts ───────────────────────────────────────────────────────────────
-- what a part is, and so how its color follows the hour (HighCity.time):
--   wall    plain, lit by the room's light         glass   a band of windows: the sky by day, dark or lit at night
--   pane    one lit window                         glow    a lamp, a sign: Neon after dark
--   far     too far to have a shaded side          sky, star, sun, moon, cloud, water, red (it blinks), blue (the Gate)
local function pen(city: any): any
	local frame, h = city.cf, city
	return function(kind: string, x: number, y: number, z: number, w: number, t: number, d: number, color: Color3, o: any?): any
		local p: any = Instance.new(if o and o.wedge then "WedgePart" else "Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Material = M.SmoothPlastic
		p.Name = o and o.name or "City"
		if o and o.shape then
			p.Shape = o.shape
		end
		p.Size = V(math.max(0.05, w), math.max(0.05, t), math.max(0.05, d))
		p.CFrame = frame * CF(x, y, z) * (o and o.turn or CFrame.identity)
		p.Color = color
		p.Transparency = o and o.clear or 0
		if kind ~= "wall" and kind ~= "water" then
			-- (what is Neon at some hour has its brightness held in here: client/LightGuard leaves it alone)
			p:SetAttribute("NeonToned", true)
		end
		if o and o.puff then
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Sphere
			sm.Parent = p
		end
		p.Parent = h.model
		local far = math.sqrt(x * x + z * z)
		local e = { p = p, k = kind, c = color, h = math.clamp((far - 70) / 235, 0, 1) ^ 0.9 * 0.86, on = o and o.on, n = o and o.n or 0.5, e = o and o.e, a = o and o.a, clear = o and o.clear or 0, neon = false, tone = nil }
		table.insert(h.list, e)
		if h.now then
			paint(e, h.now)
		end
		h.count += 1
		if h.rest and h.count % 90 == 0 then
			h.rest()
		end
		return e
	end
end

local WALLS = { C(214, 208, 194), C(176, 188, 200), C(226, 214, 190), C(148, 160, 176), C(204, 168, 142), C(232, 232, 226), C(126, 144, 164), C(212, 188, 170), C(188, 132, 108), C(170, 186, 180) }
local GLASS = { C(92, 124, 150), C(74, 108, 136), C(104, 132, 146), C(66, 92, 124), C(110, 142, 160) }
local LIT = { C(255, 216, 150), C(255, 204, 132), C(255, 228, 184), C(255, 196, 120), C(214, 228, 255), C(255, 222, 164) }
local ROOF, ASPHALT, KERB = C(120, 124, 128), C(74, 78, 86), C(168, 168, 164)
local TILES = { C(150, 92, 74), C(120, 98, 92), C(98, 112, 124), C(168, 120, 86), C(112, 130, 112) }
local LEAF, LAWN = C(78, 118, 76), C(104, 142, 88)
local LAMP = C(255, 206, 140)
local BLUE = C(96, 178, 255)

-- an hour's sky with its sun and moon: the sun comes up in the east and goes down in the north-west, where the
-- bedroom and the terrace look; the moon stands in the north
local function skyOf(clock: number, weather: string?): any
	local s = HighCity.sky(clock, weather)
	local a = (s.h - 6) / 12.6 * math.pi
	s.sunUp = s.h > 5.7 and s.h < 19 and s.thick < 0.1
	s.sunAt = V(math.cos(a), math.max(-0.03, math.sin(a)) * 0.86, -0.42 * (1 - math.sin(a)) - 0.1).Unit
	s.side = V(s.sunAt.X, 0, s.sunAt.Z).Unit
	local m = ((s.h + 6) % 24) / 12 * math.pi
	s.moonUp = (s.h > 18.6 or s.h < 5.6) and s.thick < 0.1
	s.moonAt = V(math.cos(m) * 0.62, 0.24 + 0.22 * math.max(0, math.sin(m)), -0.74).Unit
	return s
end
local function hang(city: any)
	local s = city.now
	for _, q in if s then { { city.sun, s.sunAt, 262 }, { city.halo, s.sunAt, 281 }, { city.moon, s.moonAt, 262 }, { city.moonHalo, s.moonAt, 281 } } else {} do
		local at = q[2] * (q[3] / math.max(0.75, math.sqrt(q[2].X ^ 2 + q[2].Z ^ 2)))
		if at.Y > q[3] * 0.8 then
			at *= q[3] * 0.8 / at.Y
		end
		q[1].e = math.deg(math.atan2(at.Y, math.sqrt(at.X ^ 2 + at.Z ^ 2)))
		q[1].p.CFrame = city.cf * CF(at)
	end
end

function HighCity.raise(parent: Instance, spec: any, o: any?): any
	local Q = HighCity.LEVEL[o and o.quality or "high"] or HighCity.LEVEL.high
	local model = Instance.new("Model")
	model.Name = "HighCity"
	local city: any = { cf = spec.cf, model = model, list = {}, count = 0, cars = {}, movers = {}, blink = {}, puffs = {}, quality = o and o.quality or "high", rest = o and o.rest }
	if o and o.clock then
		city.now = skyOf(o.clock, o.weather)
	end
	if o and o.rest then
		model.Parent = parent -- (it is seen as it goes up: the sky first)
	end
	local b = pen(city)
	local seed = (spec.seed or 1) * 7919 % 65536 + 17
	local function rnd(a: number?, z: number?): number
		seed = (seed * 25173 + 13849) % 65536
		local k = seed / 65536
		return if a then a + ((z or 0) - a) * k else k
	end
	local function pick(list: { any }): any
		return list[1 + math.floor(rnd() * #list) % #list]
	end
	local T, FAR = spec.tall, HighCity.FAR
	local hx, hz = spec.hx, spec.hz
	local lift = (132 - T) * 0.3 -- (lower down, more of the others stand above you)
	local SLOPE = 196
	local ns = 12
	local facet = math.pi * 2 / ns
	-- the ground: flat under you, and beyond the river it climbs a little, for what is small there reads as far
	local function ground(x: number, z: number): number
		-- (it is laid in flat slabs, one to each twelfth of the round)
		local off = (math.atan2(x, z) + facet / 2) % facet - facet / 2
		local r = math.sqrt(x * x + z * z) * math.cos(off)
		return -T + T * 0.62 * math.clamp((r - SLOPE) / (FAR - SLOPE), 0, 1.12)
	end
	local at = { n = -(hz + 20), quay = -(hz + 80), river = -(hz + 110), bank = -(hz + 141), e = hx + 20, w = -(hx + 20), s = hz + 20, ax = 10, wz = -20, ez = 14 }
	city.river, city.air = -at.river + 6, 46 + lift

	-- ── the sky, all the way round ──
	local n = Q.sides
	local EDGE = if Q.bands == 1 then { -13, -3, 0, 1.6, 3.2, 5, 7, 9.2, 11.6, 14.4, 17.6, 21.4, 25.8, 31, 37, 42 } else { -13, 0, 3, 7, 12, 19, 29, 42 }
	local wide = 2 * FAR * math.tan(math.pi / n) + 1.5
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local dx, dz = math.sin(a), math.cos(a)
		for k = 2, #EDGE do
			local y0, y1 = FAR * math.tan(rad(EDGE[k - 1])), FAR * math.tan(rad(EDGE[k]))
			b("sky", dx * FAR, (y0 + y1) / 2, dz * FAR, wide, y1 - y0 + 0.06, 1, C(200, 214, 226), { turn = CFrame.Angles(0, a, 0), name = "Sky", e = (EDGE[k - 1] + EDGE[k]) / 2, a = V(dx, 0, dz) })
		end
	end
	local lid = FAR * math.tan(rad(42))
	for k, r in if Q.bands == 1 then { 312, 262, 214, 164, 112, 58 } else { 330, 190, 90 } do
		b("sky", 0, lid - k * 0.8, 0, 1, r * 2, r * 2, C(120, 160, 210), { turn = UP, shape = ROD, name = "Sky", e = math.deg(math.atan2(lid, r * 0.86)) })
	end
	for i = 1, Q.stars do
		local a, e = rnd(0, math.pi * 2), rad(8 + 32 * rnd() ^ 0.8)
		local s = rnd(0.45, 1.05)
		b("star", math.sin(a) * 292, math.tan(e) * 292, math.cos(a) * 292, s, s, s, C(226, 232, 255), { turn = CFrame.Angles(a, a, 0.7), name = "Star", clear = 1, n = rnd() })
		local _ = i
	end
	city.sun = b("sun", 0, 190, -200, 15, 15, 15, C(255, 246, 224), { shape = BALL, name = "Sun" })
	city.halo = b("sun", 0, 190, -200, 32, 32, 32, C(255, 246, 224), { shape = BALL, name = "SunHalo" })
	city.moon = b("moon", 0, 190, -200, 12, 12, 12, C(236, 238, 250), { shape = BALL, name = "Moon", clear = 1 })
	city.moonHalo = b("moon", 0, 190, -200, 21, 21, 21, C(170, 184, 230), { shape = BALL, name = "MoonHalo", clear = 1 })

	-- ── the hills behind it all ──
	for _, q in { { -96, 100, 26, 1 }, { -74, 84, 44, 1 }, { -58, 96, 58, 0 }, { -44, 76, 40, 1 }, { -28, 88, 27, 0 }, { -12, 70, 18, 1 }, { 6, 84, 14, 0 }, { 26, 76, 22, 1 }, { 44, 90, 34, 0 }, { 62, 78, 26, 1 }, { 82, 96, 18, 0 }, { 104, 90, 30, 1 }, { 130, 110, 22, 0 }, { 160, 110, 30, 1 }, { -168, 120, 24, 0 }, { -140, 110, 34, 1 }, { -118, 96, 40, 0 } } do
		-- (a great wheel standing on its edge behind the houses: only its round top shows)
		local a, r = rad(q[1]), 296 - q[4] * 4
		b("far", math.sin(a) * r, q[3] - q[2], -math.cos(a) * r, 1, q[2] * 2, q[2] * 2, C(96, 122, 118):Lerp(C(120, 134, 160), q[4] * 0.5), { turn = CFrame.Angles(0, math.pi / 2 - a, 0), shape = ROD, name = "Hill", n = 0.68 + q[4] * -0.1 })
	end

	-- ── the ground ──
	b("wall", 0, -T - 1, 0, SLOPE * 2, 2, SLOPE * 2, C(142, 146, 146), { name = "Ground" })
	for i = 1, ns do
		local a = i * facet
		for _, q in { { SLOPE - 6, SLOPE + 44 }, { SLOPE + 44, FAR + 8 } } do
			local y0, y1 = ground(0, q[1]), ground(0, q[2])
			local mid, run = (q[1] + q[2]) / 2, q[2] - q[1]
			b("wall", math.sin(a) * mid, (y0 + y1) / 2 - 1, math.cos(a) * mid, 2 * q[2] * math.tan(math.pi / ns) + 3, 2, math.sqrt(run * run + (y1 - y0) ^ 2) + 1.5, C(128, 138, 128), { turn = CFrame.Angles(0, a, 0) * CFrame.Angles(-math.atan2(y1 - y0, run), 0, 0), name = "Ground" })
		end
	end

	-- ── the river ──
	do
		local flat = 128
		b("water", 0, -T + 0.2, at.river, flat * 2, 1, 44, C(96, 142, 168), { name = "River" })
		for _, s in { -1, 1 } do
			local x1 = 292
			local y0, y1 = -T + 0.2, ground(x1 - 14, at.river) + 0.8
			local run = x1 - flat
			b("water", s * (flat + run / 2), (y0 + y1) / 2, at.river, math.sqrt(run * run + (y1 - y0) ^ 2) + 0.6, 1.4, 44, C(96, 142, 168), { turn = CFrame.Angles(0, 0, s * math.atan2(y1 - y0, run)), name = "River" })
		end
		for _, z in { at.river + 22.6, at.river - 22.6 } do
			b("wall", 0, -T + 0.7, z, flat * 2 + 40, 2, 1.6, KERB, { name = "Quay" })
			b("wall", 0, -T + 0.35, z + (if z > at.river then 5 else -5), flat * 2 + 40, 1, 8, LAWN, { name = "Bankside" })
		end
		-- (the lights of the far bank, long on the water after dark)
		for i = 1, if Q.small then 16 else 6 do
			b("glow", rnd(-126, 126), -T + 0.75, at.river - 8 + rnd(-6, 6), rnd(0.6, 1.4), 0.1, rnd(14, 26), C(108, 152, 176), { on = pick(LIT), n = rnd(0.3, 0.8), name = "Shine", e = 0.55 })
			local _ = i
		end
	end

	-- ── streets: a strip, its kerb lamps, and the cars on it ──
	local routes = {}
	local function road(points: { Vector3 }, w: number, share: number)
		for i = 2, #points do
			local p, q = points[i - 1], points[i]
			local mid, len = (p + q) / 2, (q - p).Magnitude
			local turn = CFrame.lookAt(V(0, 0, 0), q - p)
			b("wall", mid.X, mid.Y + 0.2, mid.Z, w, 0.9, len + 0.4, ASPHALT, { turn = turn, name = "Street" })
			if Q.small then
				b("wall", mid.X, mid.Y + 0.24, mid.Z, 0.5, 0.9, len, C(196, 192, 176), { turn = turn, name = "StreetLine" })
			end
			for _, s in { -1, 1 } do
				local at_ = turn * V(s * (w / 2 + 0.3), 0, 0)
				b("glow", mid.X + at_.X, mid.Y + 0.3, mid.Z + at_.Z, 0.7, 0.9, len, KERB, { turn = turn, on = LAMP, n = 0.1, e = 0.34, name = "Kerb" })
			end
		end
		table.insert(routes, { points = points, w = w, share = share })
	end
	local a0 = at.ax
	road({ V(-190, -T, at.n), V(190, -T, at.n) }, 13, 1.5)
	road({ V(at.w, -T, at.quay), V(at.w, -T, 170) }, 13, 1)
	road({ V(at.e, -T, 170), V(at.e, -T, at.quay) }, 13, 1)
	road({ V(-186, -T, at.quay), V(186, -T, at.quay) }, 9, 1.1)
	road({ V(-150, -T, at.bank), V(150, -T, at.bank) }, 9, 0.8)
	local z1 = -math.max(SLOPE, -at.bank + 8)
	road({ V(a0, -T, at.n), V(a0, -T, at.quay - 3), V(a0, -T + 7, at.river + 21), V(a0, -T + 7, at.river - 21), V(a0, -T, at.bank + 3), V(a0, -T, z1), V(a0, ground(0, -288) + 0.6, -288) }, 11, 2.2)
	road({ V(at.w, -T, at.wz), V(-SLOPE, -T, at.wz), V(-288, ground(288, 0) + 0.6, at.wz) }, 11, 1.4)
	road({ V(288, ground(288, 0) + 0.6, at.ez), V(SLOPE, -T, at.ez), V(at.e, -T, at.ez) }, 11, 1.4)
	for _, q in { { at.w, at.n }, { at.e, at.n }, { a0, at.n }, { at.w, at.quay }, { at.e, at.quay }, { a0, at.quay }, { a0, at.bank }, { at.w, at.wz }, { at.e, at.ez } } do
		b("wall", q[1], -T + 0.36, q[2], 14.2, 0.9, 14.2, ASPHALT, { name = "Crossing" })
	end
	do
		local sum = 0
		for _, r in routes do
			sum += r.share
		end
		for _, r in routes do
			local len, legs = 0, {}
			for i = 2, #r.points do
				local d = (r.points[i] - r.points[i - 1]).Magnitude
				table.insert(legs, { from = len, len = d, a = r.points[i - 1], b = r.points[i] })
				len += d
			end
			for i = 1, math.max(1, math.floor(Q.cars * r.share / sum + 0.5)) do
				local tone = pick({ C(232, 232, 232), C(60, 66, 76), C(176, 62, 54), C(64, 94, 146), C(206, 208, 212), C(222, 178, 74) })
				local far = 0.45 * math.floor(i / 2)
				local e1 = b("glow", r.points[1].X, r.points[1].Y + 1.4, r.points[1].Z, 2, 1.1, 2.3, tone, { on = C(255, 246, 224), n = 0.05, name = "Car" })
				local e2 = b("glow", r.points[1].X, r.points[1].Y + 1.4, r.points[1].Z, 2, 1.1, 2.3, tone, { on = C(255, 74, 58), n = 0.05, name = "Car" })
				local _ = far
				table.insert(city.cars, { a = e1.p, b = e2.p, legs = legs, len = len, at = rnd(0, len), v = rnd(7, 11), back = i % 2 == 0, side = r.w * 0.24 })
			end
		end
	end

	-- ── the bridge ──
	do
		local top = -T + 7
		b("wall", a0, top - 1.2, at.river, 14, 1.6, 46, C(214, 216, 218), { name = "Bridge" })
		for _, z in { at.river + 12, at.river - 12 } do
			for _, s in { -1, 1 } do
				b("wall", a0 + s * 6.6, top + 9, z, 1.5, 32, 1.8, C(226, 228, 230), { name = "BridgeTower" })
				b("glow", a0 + s * 6.6, top + 25.6, z, 1.9, 1.2, 2.2, C(226, 228, 230), { on = C(214, 232, 255), n = 0.1, name = "BridgeLamp" })
				for k = 1, if Q.small then 3 else 1 do
					for _, w in { -1, 1 } do
						local foot, head = V(a0 + s * 6.6, top, z + w * k * 3.9), V(a0 + s * 6.6, top + 14 + k * 3.4, z)
						b("wall", foot:Lerp(head, 0.5).X, foot:Lerp(head, 0.5).Y, foot:Lerp(head, 0.5).Z, 0.25, 0.25, (head - foot).Magnitude, C(236, 238, 240), { turn = CFrame.lookAt(V(0, 0, 0), head - foot), name = "BridgeCable" })
					end
				end
			end
			b("wall", a0, top + 17, z, 13, 1.2, 1.4, C(226, 228, 230), { name = "BridgeTower" })
		end
	end

	-- ── a tower near enough to look into ──
	local taken = {} -- (x, z, half width, half depth: what stands there already)
	local function tower(x: number, z: number, w: number, d: number, top: number, q: any)
		local foot = ground(x, z)
		local h = top - foot
		local round = q.round
		local wall, glass = q.wall or pick(WALLS), q.glass or pick(GLASS)
		local own = rnd(0.12, 0.8)
		-- (those behind the house or a block further on are seen past its corners only: less of everything)
		local plain = q.plain == true
		table.insert(taken, { x, z, w / 2 + 4, d / 2 + 4 })
		local function slab(kind: string, y: number, tall: number, out: number, color: Color3, more: any?): any
			local m: any = more or {}
			if round then
				m.turn, m.shape = UP, ROD
				return b(kind, x, y, z, tall, w + out, w + out, color, m)
			end
			return b(kind, x, y, z, w + out, tall, d + out, color, m)
		end
		-- (steps: the body narrows on its way up)
		local parts = q.steps or 1
		local y0 = foot
		local W0, D0 = w, d
		for s = 1, parts do
			local y1 = foot + h * (if parts == 1 then 1 elseif s == parts then 1 else (0.5 + 0.28 * (s - 1)))
			slab("wall", (y0 + y1) / 2, y1 - y0, 0, wall, { name = "Tower" })
			local step = Q.floors * (if plain then 1.9 else 1)
			local count = math.max(1, math.floor((y1 - y0 - 3) / step))
			local gap = (y1 - y0 - 2) / count
			for k = 1, count do
				slab("glass", y0 + gap * (k - 0.42), gap * (if q.sheer then 0.86 else 0.6), 0.5, glass, { on = pick(LIT), n = if rnd() < 0.27 then own + rnd(-0.1, 0.14) else 2, name = "Windows" })
			end
			if Q.fins and not round and not plain then
				local nx, nd = math.max(2, math.floor(w / 7)), math.max(2, math.floor(d / 7))
				for k = 0, nx do
					b("wall", x + (w - 1.6) * (k / nx - 0.5), (y0 + y1) / 2, z, if k == 0 or k == nx then 1.6 else 0.8, y1 - y0, d + 1.1, wall, { name = "Fin" })
				end
				for k = 0, nd do
					b("wall", x, (y0 + y1) / 2, z + (d - 1.6) * (k / nd - 0.5), w + 1.1, y1 - y0, if k == 0 or k == nd then 1.6 else 0.8, wall, { name = "Fin" })
				end
			end
			-- (lit rooms: mostly on the sides you see from the home)
			for k = 1, math.ceil(Q.panes * (y1 - y0) / (if plain then 200 else 90)) do
				local alongX = rnd() < (if math.abs(z) > math.abs(x) then 0.72 else 0.28)
				local fl = 1 + math.floor(rnd() * count)
				local y = y0 + gap * (fl - 0.42)
				local span = 2 + math.floor(rnd() * 3)
				if round then
					local a = math.atan2(-x, -z) + rnd(-1.3, 1.3)
					b("pane", x + math.sin(a) * (w / 2 + 0.3), y, z + math.cos(a) * (w / 2 + 0.3), 4.2, gap * 0.52, 0.5, glass, { turn = CFrame.Angles(0, a, 0), on = pick(LIT), n = own + rnd(-0.12, 0.2), name = "Window" })
				elseif alongX then
					local c = w / math.max(2, math.floor(w / 7))
					local i = math.floor(rnd() * (w / c - 0.01))
					b("pane", x - w / 2 + c * (i + 0.5), y, z + (if z < 0 then 1 else -1) * (d / 2 + 0.3), c - 1.2, gap * 0.5, 0.3, glass, { on = pick(LIT), n = own + rnd(-0.12, 0.2), name = "Window" })
				else
					local c = d / math.max(2, math.floor(d / 7))
					local i = math.floor(rnd() * (d / c - 0.01))
					b("pane", x + (if x < 0 then 1 else -1) * (w / 2 + 0.3), y, z - d / 2 + c * (i + 0.5), 0.3, gap * 0.5, c - 1.2, glass, { on = pick(LIT), n = own + rnd(-0.12, 0.2), name = "Window" })
				end
				local _ = span
			end
			slab("wall", y1 + 0.5, 1.4, 1.6, wall:Lerp(C(255, 255, 255), 0.2), { name = "Cornice" })
			slab("wall", y1 + 0.62, 1.4, -1.6, q.green and LAWN or ROOF, { name = "Roof" })
			if q.crown and s == parts then
				slab("glow", y1 - 1.4, 1.1, 1.3, wall, { on = q.crown, n = 0.1, e = 0.75, name = "Crown" })
			end
			if s < parts then
				y0, w, d = y1, w * 0.72, d * 0.72
			end
		end
		-- the roof
		local y = top + 1.3
		if q.pad then
			b("wall", x, y + 0.3, z, 0.8, 19, 19, C(96, 104, 114), { turn = UP, shape = ROD, name = "Helipad" })
			b("wall", x, y + 0.42, z, 0.8, 16, 16, C(222, 224, 226), { turn = UP, shape = ROD, name = "Helipad" })
			b("wall", x, y + 0.54, z, 0.8, 14.6, 14.6, C(96, 104, 114), { turn = UP, shape = ROD, name = "Helipad" })
			for _, s in { -1, 1 } do
				b("wall", x + s * 2.4, y + 0.62, z, 1.2, 0.8, 7, C(236, 238, 240), { name = "HelipadH" })
			end
			b("wall", x, y + 0.62, z, 4, 0.8, 1.2, C(236, 238, 240), { name = "HelipadH" })
			for k = 1, if Q.small then 8 else 4 do
				local a = k / (if Q.small then 8 else 4) * math.pi * 2
				b("glow", x + math.sin(a) * 9.6, y + 0.8, z + math.cos(a) * 9.6, 0.7, 0.7, 0.7, C(200, 206, 210), { on = C(140, 255, 190), n = 0.1, name = "PadLamp" })
			end
		elseif q.pool then
			b("glow", x, y, z + d * 0.18, w * 0.56, 0.7, d * 0.3, C(98, 184, 206), { on = C(96, 206, 226), n = 0.1, e = 0.7, name = "RoofPool" })
			b("wall", x, y - 0.1, z + d * 0.18, w * 0.56 + 2, 0.6, d * 0.3 + 2, C(228, 222, 208), { name = "RoofPool" })
			b("wall", x - w * 0.12, y + 2, z - d * 0.24, w * 0.4, 5, d * 0.24, wall, { name = "RoofHouse" })
		else
			b("wall", x - w * 0.14, y + 2, z - d * 0.12, w * 0.34, 5, d * 0.36, wall:Lerp(C(90, 96, 104), 0.3), { name = "RoofHouse" })
			if Q.small and top < 14 then
				for k = 1, if Q.bits then 3 else 1 do
					b("wall", x + w * 0.24, y + 1, z - d * 0.3 + k * d * 0.17, 4.4, 2.6, 2.8, C(196, 200, 204), { name = "AirBox" })
					b("wall", x + w * 0.24, y + 2.36, z - d * 0.3 + k * d * 0.17, 0.4, 2.2, 2.2, C(84, 90, 98), { turn = UP, shape = ROD, name = "AirBox" })
				end
			end
		end
		if q.green and Q.small then
			for k = 1, 5 do
				local tx, tz = x + rnd(-0.38, 0.38) * w, z + rnd(-0.38, 0.38) * d
				b("wall", tx, y + 2.2, tz, 4.4, 4.4, 4.4, LEAF:Lerp(LAWN, rnd(0, 0.6)), { shape = BALL, name = "RoofTree" })
				local _ = k
			end
		end
		if q.mast then
			b("wall", x, y + q.mast / 2, z, 0.8, q.mast, 0.8, C(188, 192, 198), { name = "Mast" })
			b("wall", x, y + q.mast * 0.3, z, 2.2, 0.5, 2.2, C(188, 192, 198), { name = "Mast" })
			local e = b("red", x, y + q.mast, z, 1.6, 1.6, 1.6, C(150, 52, 48), { shape = BALL, on = C(255, 62, 50), n = rnd(), name = "MastLight" })
			table.insert(city.blink, e)
		end
		local _ = { W0, D0 }
	end

	-- ── those round you ──
	local function rise(top: number): number
		return if top >= 0 then top + lift else math.max(top * T / 132 + lift * 0.4, -T + 14)
	end
	local ny = (at.n + at.quay) / 2 - 0.5
	if spec.open then
		for _, q in { { -84, a0 - 6.4 }, { a0 + 6.4, 84 } } do
			b("wall", (q[1] + q[2]) / 2, -T + 0.4, ny, q[2] - q[1], 1, 44, LAWN, { name = "Park" })
			b("wall", (q[1] + q[2]) / 2, -T + 0.6, ny - 8, q[2] - q[1], 1, 3.4, C(206, 192, 164), { name = "ParkPath" })
		end
		for i = 1, if Q.small then 30 else 10 do
			local x, z, k = -80 + 160 * (i - 0.5) / (if Q.small then 30 else 10), ny + rnd(-19, 19), rnd(6, 11)
			if math.abs(x - a0) > 14 and math.abs(z - ny + 8) > 5 then
				b("wall", x, -T + k * 0.42, z, k, k, k, LEAF:Lerp(LAWN, rnd(0, 0.7)), { shape = BALL, name = "ParkTree" })
			end
		end
		for i = 1, if Q.small then 10 else 4 do
			b("glow", -84 + 168 * i / (if Q.small then 11 else 5), -T + 4, ny - 11, 0.9, 0.9, 0.9, C(210, 206, 190), { on = LAMP, n = 0.1, name = "ParkLamp" })
		end
		table.insert(taken, { 0, ny, 86, 24 })
	else
		tower(-54, ny, 36, 38, rise(33), { wall = C(206, 208, 208), glass = GLASS[2], crown = C(214, 232, 255), mast = 17, sheer = true })
		tower(-14, ny + 2, 26, 32, rise(-86), { wall = C(196, 178, 156), green = true })
		tower(40, ny, 34, 38, rise(-27), { wall = C(150, 158, 168), glass = GLASS[4], pad = true })
		tower(97, ny, 38, 38, rise(20), { round = true, wall = C(220, 218, 210), glass = GLASS[1], crown = C(255, 214, 150), mast = 11 })
	end
	tower(-114, ny, 38, 34, rise(-44), { wall = C(212, 202, 184), pool = true })
	tower(-158, ny, 30, 34, rise(-70), { plain = true, green = true })
	tower(146, ny, 34, 34, rise(-52), { plain = true, steps = 2, green = true })
	local ex, wx = at.e + 30, at.w - 30
	tower(ex, -22, 38, 44, rise(-15), { steps = 2, wall = C(186, 176, 164), glass = GLASS[3], green = true })
	tower(ex + 4, 46, 38, 40, rise(42), { wall = C(132, 144, 158), glass = GLASS[2], sheer = true, crown = C(150, 214, 255), mast = 20 })
	tower(ex + 50, -24, 32, 36, rise(-62), { plain = true, pool = true })
	tower(ex + 52, 44, 34, 38, rise(-24), { plain = true, steps = 3, wall = C(214, 210, 200), mast = 8 })
	tower(wx - 2, 96, 36, 36, rise(12), { steps = 2, wall = C(200, 186, 168), crown = C(255, 206, 140), mast = 12 })
	tower(wx - 50, 92, 32, 34, rise(-40), { plain = true, green = true })
	tower(wx - 6, -47, 36, 26, rise(-72), { wall = C(178, 142, 122), green = true })
	-- (across the park, with the sky between them: what the bedroom looks at)
	tower(wx - 100, 12, 25, 27, rise(14), { wall = C(206, 194, 176), glass = GLASS[1], steps = 2, crown = C(255, 214, 150), mast = 10 })
	tower(wx - 92, -56, 27, 27, rise(24), { wall = C(140, 152, 170), glass = GLASS[2], sheer = true, crown = C(190, 222, 255), mast = 9 })
	tower(wx - 104, 52, 24, 26, rise(-6), { wall = C(196, 158, 134), green = true })
	tower(-34, at.s + 34, 40, 38, rise(26), { plain = true, mast = 14 })
	tower(34, at.s + 36, 38, 40, rise(-8), { plain = true, steps = 2 })
	tower(ex, 112, 36, 36, rise(-30), { plain = true, pad = true })

	-- the park under the bedroom's windows
	do
		local px, pz = wx - 34, 26
		b("wall", px, -T + 0.4, pz, 96, 1, 66, LAWN, { name = "Park" })
		b("water", px - 8, -T + 0.8, pz - 6, 1, 34, 34, C(104, 154, 176), { turn = UP, shape = ROD, name = "Pond" })
		b("water", px + 8, -T + 0.7, pz + 4, 1, 24, 24, C(104, 154, 176), { turn = UP, shape = ROD, name = "Pond" })
		b("wall", px + 28, -T + 0.6, pz, 3, 1, 66, C(206, 192, 164), { name = "ParkPath" })
		b("wall", px, -T + 0.6, pz + 24, 96, 1, 3, C(206, 192, 164), { name = "ParkPath" })
		for i = 1, if Q.small then 26 else 9 do
			local tx, tz = px + rnd(-46, 46), pz + rnd(-31, 31)
			if (tx - px + 8) ^ 2 + (tz - pz + 6) ^ 2 > 400 and (tx - px - 8) ^ 2 + (tz - pz - 4) ^ 2 > 200 then
				local s = rnd(6, 11)
				b("wall", tx, -T + s * 0.42, tz, s, s, s, LEAF:Lerp(LAWN, rnd(0, 0.7)), { shape = BALL, name = "ParkTree" })
			end
			local _ = i
		end
		for i = 1, if Q.small then 8 else 3 do
			b("glow", px - 46 + i * 11, -T + 4, pz + 22, 0.9, 0.9, 0.9, C(210, 206, 190), { on = LAMP, n = 0.1, name = "ParkLamp" })
		end
		table.insert(taken, { px, pz, 50, 35 })
	end

	-- ── your own tower, down to its door ──
	do
		local w, d = hx * 2 - 1.2, hz * 2 - 1.2
		local wall, glass = C(196, 196, 192), GLASS[2]
		b("wall", 0, -T / 2 - 0.9, 0, w, T - 1.8, d, wall, { name = "OwnTower" })
		local step = math.max(7, Q.floors)
		for k = 1, math.floor((T - 16) / step) do
			b("glass", 0, -2.4 - (k - 0.5) * step, 0, w + 0.6, step * 0.56, d + 0.6, glass, { on = pick(LIT), n = if rnd() < 0.3 then rnd(0.2, 0.9) else 2, name = "OwnWindows" })
		end
		for k = 0, 8 do
			b("wall", (w - 1.4) * (k / 8 - 0.5), -T / 2 - 1, 0, 1.4, T - 2, d + 1.8, wall, { name = "OwnFin" })
		end
		for k = 0, 6 do
			b("wall", 0, -T / 2 - 1, (d - 1.4) * (k / 6 - 0.5), w + 1.8, T - 2, 1.4, wall, { name = "OwnFin" })
		end
		b("wall", 0, -1.7, 0, w + 2.4, 1.4, d + 2.4, wall:Lerp(C(255, 255, 255), 0.3), { name = "OwnEdge" })
		b("glow", 0, -2.8, 0, w + 1.9, 0.6, d + 1.9, wall, { on = C(255, 220, 164), n = 0.1, e = 0.7, name = "OwnCrown" })
		-- (its foot: two floors of shops with a garden on them)
		b("wall", 0, -T + 6, 0, w + 14, 12, d + 14, C(210, 204, 192), { name = "OwnFoot" })
		b("wall", 0, -T + 6.2, 0, w + 12.6, 12, d + 12.6, LAWN, { name = "OwnGarden" })
		b("glow", 0, -T + 4, 0, w + 14.6, 4.4, d + 14.6, C(120, 146, 160), { on = C(255, 214, 150), n = 0.1, e = 0.8, name = "OwnShops" })
		for k = 1, if Q.small then 12 else 5 do
			local s = rnd(3.4, 5)
			b("wall", -w / 2 + w * (k - 0.5) / (if Q.small then 12 else 5), -T + 12.2 + s * 0.3, -d / 2 - 3.6, s, s, s, LEAF, { shape = BALL, name = "OwnTree" })
		end
		-- (and its roof, seen back from the terrace)
		if (spec.roof or 0) > 0 then
			local y, zz, dd = spec.roof + 0.5, (spec.r0 + spec.r1) / 2, spec.r1 - spec.r0
			local xx, ww = (spec.rx0 + spec.rx1) / 2, spec.rx1 - spec.rx0
			b("wall", xx, y + 0.4, zz, ww + 2, 0.8, dd + 2, C(196, 196, 192), { name = "OwnRoof" })
			b("glow", xx, y - 0.3, spec.r0 - 0.9, ww + 1, 0.4, 0.4, wall, { on = C(255, 224, 170), n = 0.1, e = 0.8, name = "OwnRoofLight" })
			b("wall", xx - ww * 0.2, y + 3, zz + dd * 0.2, ww * 0.2, 5, dd * 0.24, C(172, 176, 180), { name = "OwnRoofHouse" })
			b("wall", xx + ww * 0.23, y + 9, zz + dd * 0.2, 0.9, 18, 0.9, C(188, 192, 198), { name = "Mast" })
			table.insert(city.blink, b("red", xx + ww * 0.23, y + 18.4, zz + dd * 0.2, 1.5, 1.5, 1.5, C(150, 52, 48), { shape = BALL, on = C(255, 62, 50), n = 0.3, name = "MastLight" }))
		end
		table.insert(taken, { 0, 0, hx + 14, hz + 14 })
	end

	-- ── the Association's tower across the river: tapering, with a stone of light held over it ──
	local gx, gz = 104, -math.max(212, -at.bank + 22)
	do
		local x, z = -46, -math.max(222, -at.bank + 30)
		local y = ground(x, z)
		local wall = C(222, 226, 232)
		for k, q in { { 26, -y - 66 }, { 21, -y - 22 }, { 16, -y + 16 }, { 11, -y + 44 } } do
			local top = y + q[2]
			for i = 0, 1 do
				b("wall", x, (y + top) / 2, z, q[1], top - y, q[1], wall, { turn = CFrame.Angles(0, i * rad(45), 0), name = "Association" })
			end
			b("glow", x, top - 0.6, z, q[1] + 1, 0.9, q[1] + 1, wall, { on = C(150, 214, 255), n = 0.1, e = 0.8, name = "AssociationLight" })
			b("glow", x, top - 0.6, z, q[1] + 1, 0.9, q[1] + 1, wall, { turn = CFrame.Angles(0, rad(45), 0), on = C(150, 214, 255), n = 0.1, e = 0.8, name = "AssociationLight" })
			if Q.small then
				for i = 1, 3 do
					b("glass", x, top - i * 9, z, q[1] + 0.5, 3.4, q[1] + 0.5, GLASS[2], { on = pick(LIT), n = 0.2 + k * 0.12, name = "Windows" })
				end
				b("glass", x, (y + top) / 2, z + q[1] / 2 + 0.2, 2, top - y - 4, 0.4, GLASS[1], { on = C(190, 226, 255), n = 0.15, e = 0.6, name = "AssociationLine" })
			end
		end
		for _, a in { 0, 90, 180, 270 } do
			b("wall", x + math.sin(rad(a)) * 4, 52, z + math.cos(rad(a)) * 4, 0.9, 16, 0.9, wall, { turn = CFrame.Angles(math.cos(rad(a)) * 0.16, 0, -math.sin(rad(a)) * 0.16), name = "AssociationProng" })
		end
		b("glow", x, 57, z, 5, 5, 5, C(160, 214, 236), { turn = CFrame.Angles(rad(45), 0, rad(35.3)), on = C(150, 224, 255), n = 0, e = 0.9, name = "AssociationStone" })
		table.insert(taken, { x, z, 20, 20 })
	end
	-- ── and a Gate, far off, over a crossing nobody drives through ──
	do
		local y = -4
		local turn = CFrame.Angles(0, math.atan2(-gx, -gz), 0)
		local function ring(d: number, out: number, color: Color3, clear: number?, n_: number)
			local off = turn * V(0, 0, out)
			table.insert(city.movers, { how = "gate", e = b("blue", gx + off.X, y, gz + off.Z, 0.5, d * 1.3, d, color, { turn = turn * CFrame.Angles(0, rad(90), 0), shape = ROD, clear = clear, n = n_, name = "FarGate" }), d = d })
		end
		ring(25, 0, C(158, 214, 255), 0, 1)
		ring(23.2, 0.3, C(66, 132, 246), 0, 2)
		ring(18.4, 0.6, C(40, 88, 214), 0, 3)
		ring(13, 0.9, C(28, 58, 168), 0, 4)
		ring(7.4, 1.2, C(20, 36, 118), 0, 4.5)
		ring(34, -0.6, C(90, 170, 255), 0.86, 5)
		local g = ground(gx, gz)
		b("blue", gx, g + 0.8, gz, 0.6, 38, 38, C(92, 168, 250), { turn = UP, shape = ROD, clear = 0.35, n = 5, name = "GateLight" })
		for i = 1, if Q.small then 10 else 5 do
			local a = i / (if Q.small then 10 else 5) * math.pi * 2
			b("glow", gx + math.sin(a) * 22, g + 2, gz + math.cos(a) * 22, 1.6, 1.6, 1.6, C(232, 150, 70), { on = C(255, 150, 70), n = 0, name = "Cordon" })
		end
		table.insert(taken, { gx, gz, 24, 24 })
	end

	-- ── the middle layer ──
	local function free(x: number, z: number, r: number): boolean
		for _, t in taken do
			if math.abs(x - t[1]) < t[3] + r and math.abs(z - t[2]) < t[4] + r then
				return false
			end
		end
		if z < at.quay + 7 + r and z > at.bank - 6 - r then
			return false
		end
		if math.abs(x - a0) < 8 + r and z < at.n or math.abs(z - at.n) < 8 + r and math.abs(x) < 196 then
			return false
		end
		if (math.abs(x - at.e) < 8 + r or math.abs(x - at.w) < 8 + r) and z > at.quay and z < 176 then
			return false
		end
		return not (x < at.w and math.abs(z - at.wz) < 7 + r or x > at.e and math.abs(z - at.ez) < 7 + r)
	end
	local put, tries = 0, 0
	while put < Q.mid and tries < Q.mid * 16 do
		tries += 1
		local a = rnd(-math.pi, math.pi)
		-- (most of it where the windows look: north, then the sides)
		if math.abs(a) > 1.9 and rnd() < 0.7 then
			continue
		end
		local r = 118 + 160 * rnd() ^ 0.8
		local x, z = math.sin(a) * r, -math.cos(a) * r
		local s = 1 - 0.6 * math.clamp((r - 110) / 170, 0, 1)
		local w, d = rnd(17, 27) * s, rnd(17, 25) * s
		if not free(x, z, math.max(w, d) / 2 + 1) then
			continue
		end
		put += 1
		table.insert(taken, { x, z, w / 2, d / 2 })
		local g = ground(x, z)
		local down = math.exp(-((math.deg(a) + 6) / 34) ^ 2) -- (the middle of the city lies north, over the river)
		local h = (if r > 190 then rnd(34, 62) + down * rnd(10, 48) else rnd(16, 52)) * (0.62 + 0.38 * s) * (0.5 + 0.5 * T / 132)
		if a < -1 and a > -2.2 then
			h *= 0.6 -- (the west is low: that's where the sun goes down)
		end
		local wall, glass = pick(WALLS), pick(GLASS)
		local own = rnd(0.1, 0.9)
		b("wall", x, g + h / 2 - 1, z, w, h + 2, d, wall, { name = "Block" })
		b("wall", x, g + h + 0.1, z, w - 1.4 * s, 0.5, d - 1.4 * s, if rnd() < 0.22 then LAWN else ROOF, { name = "BlockRoof" })
		if r < (if Q.bits then 226 else 160) and Q.small then
			b("wall", x + w * rnd(-0.2, 0.2), g + h + 1.4 * s, z + d * rnd(-0.2, 0.2), w * 0.36, 3.4 * s, d * 0.34, wall:Lerp(C(90, 96, 104), 0.35), { name = "BlockTop" })
		end
		local step = math.max(Q.floors, 7) * s * 1.15
		local count = math.clamp(math.floor((h - 3) / step), 1, if r > 215 then math.min(3, Q.rowsUp) else Q.rowsUp)
		local gap = (h - 2) / count
		for k = 1, count do
			b("glass", x, g + 1 + gap * (k - 0.45), z, w + 0.3, gap * 0.52, d + 0.3, glass, { on = pick(LIT), n = if rnd() < 0.34 then own + rnd(-0.1, 0.1) else 2, e = 0.7, name = "Windows" })
		end
		for k = 1, Q.midPanes + (if r < 190 then 1 else 0) do
			local y = g + 1 + gap * (1 + math.floor(rnd() * count) - 0.45)
			local len = rnd(0.18, 0.42)
			if rnd() < (if math.abs(z) > math.abs(x) then 0.75 else 0.25) then
				b("pane", x + rnd(-0.28, 0.28) * w, y, z + (if z < 0 then 1 else -1) * (d / 2 + 0.2), w * len, gap * 0.44, 0.3, glass, { on = pick(LIT), n = own + rnd(-0.1, 0.2), name = "Window" })
			else
				b("pane", x + (if x < 0 then 1 else -1) * (w / 2 + 0.2), y, z + rnd(-0.28, 0.28) * d, 0.3, gap * 0.44, d * len, glass, { on = pick(LIT), n = own + rnd(-0.1, 0.2), name = "Window" })
			end
			local _ = k
		end
	end

	-- ── rows of low houses between them, and the lights of the streets out there ──
	put, tries = 0, 0
	while put < Q.rows and tries < Q.rows * 14 do
		tries += 1
		local a = rnd(-2.1, 2.1)
		local r = 126 + 150 * rnd() ^ 0.75
		local x, z = math.sin(a) * r, -math.cos(a) * r
		local s = 1 - 0.55 * math.clamp((r - 110) / 170, 0, 1)
		local w, d = rnd(18, 30) * s, rnd(7, 10) * s
		if rnd() < 0.5 then
			w, d = d, w
		end
		if not free(x, z, math.max(w, d) / 2 + 0.5) then
			continue
		end
		put += 1
		table.insert(taken, { x, z, w / 2, d / 2 })
		local g, h = ground(x, z), rnd(7, 13) * s
		local wall = pick(WALLS)
		if put % 6 == 0 then
			-- (now and then a green square instead)
			b("wall", x, g + 0.4, z, w, 1.2, w, LAWN, { name = "Green" })
			for k = -1, 1 do
				b("wall", x + k * w * 0.3, g + 2 * s, z + (k * k - 0.5) * w * 0.3, 7 * s, 7 * s, 7 * s, LEAF, { shape = BALL, name = "GreenTree" })
			end
			continue
		end
		b("wall", x, g + h / 2 - 2, z, w, h + 4, d, wall, { name = "House" })
		b("wall", x, g + h + 0.3, z, w + 0.8, 0.9, d + 0.8, pick(TILES), { name = "HouseRoof" })
		if Q.small then
			b("glass", x, g + h * 0.55, z, w + 0.2, h * 0.3, d + 0.2, pick(GLASS), { on = pick(LIT), n = rnd(0.1, 0.9), e = 0.6, name = "Windows" })
		end
	end
	for _, q in { { -1, 1 }, { -0.55, 1 }, { 0.42, 1 }, { 0.86, 1 }, { 1.34, 1 }, { -1.9, 1 }, { 1.9, 1 } } do
		local dx, dz = math.sin(q[1]), -math.cos(q[1])
		local p0, p1 = V(dx * (SLOPE + 4), 0, dz * (SLOPE + 4)), V(dx * 290, 0, dz * 290)
		p0, p1 = V(p0.X, ground(p0.X, p0.Z) + 0.5, p0.Z), V(p1.X, ground(p1.X, p1.Z) + 0.7, p1.Z)
		local mid = (p0 + p1) / 2
		b("glow", mid.X, mid.Y, mid.Z, 1.7, 0.6, (p1 - p0).Magnitude, ASPHALT, { turn = CFrame.lookAt(V(0, 0, 0), p1 - p0), on = LAMP, n = 0.1, e = 0.5, name = "FarStreet" })
	end
	for _, r in if Q.small then { 214, 238, 262 } else { 230 } do
		for i = -4, 4 do
			local a = i * facet
			local x, z = math.sin(a) * r, -math.cos(a) * r
			if not (z < at.quay + 6 and z > at.bank - 6) then
				b("glow", x, ground(x, z) + 0.5, z, 2 * r * math.tan(facet / 2), 0.6, 1.5, ASPHALT, { turn = CFrame.Angles(0, -a, 0), on = LAMP, n = 0.1, e = 0.44, name = "FarStreet" })
			end
		end
	end

	-- (and after dark the small lights of everybody else, up to the foot of the hills)
	for i = 1, Q.sparks do
		local a, r = rnd(-2.2, 2.2), 292 - 92 * rnd() ^ 1.4
		local x, z = math.sin(a) * r, -math.cos(a) * r
		if x < 0 or i % 2 == 0 then
			local s = rnd(0.6, 1.2)
			b("pane", x, ground(x, z) + rnd(1, 7) + math.max(0, r - 262) * rnd(0, 1.1), z, s, s * 0.8, s, WALLS[1], { on = pick(LIT), n = rnd(0.05, 0.95), e = 0.95, clear = 1, name = "Spark" })
		end
	end

	-- ── the far skyline ──
	for i = 1, Q.far do
		local a = (i + rnd(-0.4, 0.4)) / Q.far * math.pi * 2 - math.pi
		local r = if i % 2 == 0 then 288 else 281
		local x, z = math.sin(a) * r, -math.cos(a) * r
		local down = math.exp(-((math.deg(a) - 16) / 30) ^ 2) + 0.5 * math.exp(-((math.deg(a) - 88) / 24) ^ 2)
		local top = -24 + rnd(0, 12) + down * rnd(12, 46)
		local w = rnd(7, 15)
		local base = -T * 0.5
		local turn = CFrame.Angles(0, -a, 0)
		local tone = C(108, 128, 152)
		local own = rnd(0.1, 0.85)
		b("far", x, (base + top) / 2, z, w, top - base, 4, tone, { turn = turn, n = if i % 2 == 0 then 0.7 else 0.56, name = "FarTower" })
		if down > 0.3 and rnd() < 0.6 then
			b("far", x, top + 3, z, w * 0.5, 8, 3, tone, { turn = turn, n = if i % 2 == 0 then 0.7 else 0.56, name = "FarTower" })
			if rnd() < 0.4 then
				table.insert(city.blink, b("red", x * 0.99, top + 8, z * 0.99, 1, 1, 1, C(150, 90, 90), { shape = BALL, on = C(230, 70, 66), n = rnd(), name = "MastLight" }))
			end
		end
		for k = 1, Q.farPanes do
			local u, y = rnd(-0.32, 0.32) * w, top - rnd(3, 22)
			local off = turn * V(u, 0, 2.2)
			b("pane", x + off.X, y, z + off.Z, rnd(1, w * 0.4), 1, 0.3, tone, { turn = turn, on = pick(LIT), n = own + rnd(-0.1, 0.15), e = 0.9, name = "FarWindow", clear = 1 })
			local _ = k
		end
	end

	-- ── what flies ──
	-- (a cloud is a heap of round ones on a flat foot; each keeps its own shade)
	local HEAP = { { 0, 0.08, 0.5, 0.34 }, { -0.25, 0.03, 0.42, 0.25 }, { 0.24, 0.04, 0.44, 0.27 }, { 0.06, 0, 0.92, 0.13 }, { -0.44, 0, 0.32, 0.15 }, { 0.45, 0, 0.34, 0.14 } }
	-- (they go round with the wind, all the way: nothing begins or ends in the middle of the sky)
	local function puffs(a: number, y: number, r: number, s: number, clear: number, v: number, name: string)
		local x, z = math.sin(a) * r, -math.cos(a) * r
		local set = {}
		for k, q in HEAP do
			if k > 4 and not Q.small then
				break
			end
			local off = V((q[1] + rnd(-0.05, 0.05)) * s, q[2] * s, rnd(-0.06, 0.06) * s)
			local e = b("cloud", x + off.X, y + off.Y, z + off.Z, q[3] * s, q[4] * s * rnd(0.85, 1.15), q[3] * s * 0.6, C(246, 248, 250), { puff = true, clear = clear, n = if k == 4 then 0.3 else math.min(1, 0.6 + q[2] * 5), name = name })
			table.insert(set, { p = e.p, off = off })
		end
		table.insert(city.puffs, { set = set, a = a, y = y, r = r, v = v / r })
	end
	for i = 1, Q.clouds do
		puffs(-math.pi + math.pi * 2 * (i - 0.4) / Q.clouds + rnd(-0.2, 0.2), 60 + (i * 29 % 52), 236 - (i * 11 % 26), 62 + (i * 17 % 34), 0, 0.9, "HighCloud")
	end
	if Q.small then
		-- (below you: a little of it drifts between the towers now and then)
		puffs(-0.7, -T * 0.36, 192, 74, 0.5, 1.5, "LowCloud")
		puffs(0.4, -T * 0.5, 182, 84, 0.55, 1.2, "LowCloud")
		local body = {}
		local function bit(kind: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, m: any?)
			table.insert(body, { p = b(kind, x, y + 170, z - 200, w, h, d, color, m).p, off = CF(x, y, z) * (m and m.turn or CFrame.identity) })
		end
		-- the helicopter
		bit("wall", 0, 0, 0, 3.4, 3.4, 6.4, C(214, 218, 224), { puff = true, name = "Helicopter" })
		bit("wall", 0, 0.5, 5, 0.8, 0.9, 6.4, C(196, 202, 210), { name = "Helicopter" })
		bit("wall", 0, 1.4, 7.8, 0.4, 2.4, 1.4, C(178, 66, 58), { name = "Helicopter" })
		bit("glass", 0, 0.4, -1.9, 2.8, 2.4, 3.2, C(60, 84, 108), { puff = true, name = "Helicopter" })
		bit("wall", 0, 2, 0, 11, 0.12, 0.6, C(70, 76, 84), { name = "Rotor" })
		bit("wall", 0, 2, 0, 0.6, 0.12, 11, C(70, 76, 84), { name = "Rotor" })
		bit("glow", 0, -1.7, -2, 0.7, 0.5, 0.7, C(220, 220, 220), { on = C(255, 252, 240), n = 0.1, name = "HeliLamp" })
		local e = b("red", 0, 170, -200, 0.8, 0.8, 0.8, C(150, 52, 48), { shape = BALL, on = C(255, 62, 50), n = 0.5, name = "HeliLight" })
		table.insert(body, { p = e.p, off = CF(0, 2.6, 8) })
		table.insert(city.blink, e)
		table.insert(city.movers, { how = "heli", body = body })
	end
	do
		-- an airship: slowly past the windows, from the west to the east
		local body = {}
		local function bit(kind: string, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, m: any?)
			table.insert(body, { p = b(kind, x, y + 170, z - 200, w, h, d, color, m).p, off = CF(x, y, z) * (m and m.turn or CFrame.identity) })
		end
		bit("wall", 0, 0, 0, 34, 10, 10, C(226, 222, 212), { puff = true, name = "Airship" })
		bit("glow", 0, 0, 0, 34.3, 1.6, 10.2, C(186, 82, 66), { puff = true, on = C(226, 116, 84), n = 0.1, e = 0.6, name = "Airship" })
		bit("wall", 1, -5.4, 0, 8, 2.2, 2.6, C(120, 128, 138), { name = "Airship" })
		bit("glow", 1, -5.3, 0, 7, 0.8, 2.8, C(160, 178, 190), { on = LAMP, n = 0.1, name = "Airship" })
		for _, a in { 0, 90 } do
			bit("wall", -14.5, 0, 0, 5.4, 0.5, 13, C(186, 82, 66), { turn = CFrame.Angles(rad(a), 0, 0), name = "Airship" })
		end
		table.insert(city.movers, { how = "airship", body = body })
	end

	hang(city)
	HighCity.step(city, o and o.at or 0)
	model.Parent = parent
	city.rest = nil
	return city
end

-- ── by the hour ─────────────────────────────────────────────────────────────
local BLACK, WHITE = C(0, 0, 0), C(255, 255, 255)
local function skyAt(s: any, e: any): Color3
	local up = math.max(0, e.e or 30)
	local c = if up < 9 then s.haze:Lerp(s.low, up / 9) elseif up < 28 then s.low:Lerp(s.mid, (up - 9) / 19) else s.mid:Lerp(s.top, math.min(1, (up - 28) / 34))
	if s.night > 0.01 and s.thick == 0 then
		-- (all those windows light the air over the roofs)
		c = c:Lerp(C(138, 104, 112), 0.42 * s.night * math.exp(-up / 6))
	end
	if s.warm > 0.01 and e.a then
		-- (the side the sun is on burns, the other side is already evening)
		local side = e.a:Dot(s.side)
		local k = s.warm * math.exp(-up / 17)
		c = if side > 0 then c:Lerp(s.sun, k * 0.5 * side * side) else c:Lerp(C(112, 104, 150), k * 0.42 * side * side)
	end
	return c
end
-- a lit part comes out as bright as the room's light makes it: its color makes up for that
local function lit(c: Color3, light: number): Color3
	return Color3.new(math.min(1, c.R / light), math.min(1, c.G / light), math.min(1, c.B / light))
end
-- Neon burns brighter than its color: what is bright is held in (as client/LightGuard does it), and what is
-- dimmer stays dimmer
local function held(c: Color3): Color3
	local hi = math.max(c.R, c.G, c.B)
	if hi <= 0.35 then
		return c
	end
	local k = (0.35 + (hi - 0.35) * 0.54) / hi
	return Color3.new(c.R * k, c.G * k, c.B * k)
end
local function set(e: any, color: Color3, neon: boolean?, clear: number?)
	local p = e.p
	if neon then
		color = held(color)
	end
	local was = e.tone
	if not was or math.abs(was.R - color.R) + math.abs(was.G - color.G) + math.abs(was.B - color.B) > 0.012 then
		e.tone = color
		p.Color = color
	end
	if (neon or false) ~= e.neon then
		e.neon = neon or false
		p.Material = if neon then M.Neon else M.SmoothPlastic
	end
	if clear and math.abs(clear - (e.seen or -1)) > 0.004 then
		e.seen = clear
		p.Transparency = clear
	end
end

function paint(e: any, s: any)
	local k = e.k
	local night, haze = s.night, s.haze
	if s.warm > 0 and e.k ~= "far" then
		haze = haze:Lerp(C(150, 122, 150), 0.4 * s.warm * (1 - night) * (1 - e.h)) -- (the gold is far off; down here it is already evening)
	end
	-- (clear by day; the evening and the night are softer)
	local h = math.min(0.96, e.h * (0.76 + 0.24 * math.max(night, s.warm)) + s.thick * (0.35 + e.h))
	if k == "wall" then
		-- (after dark a wall keeps a third of its color, and takes the blue of the night)
		local c = e.c:Lerp(C(30, 34, 58), 0.8 * night)
		if s.warm > 0 then
			c = c:Lerp(C(118, 104, 142), 0.34 * s.warm * (1 - night)) -- (in the evening the shade is violet, only the air is gold)
		end
		set(e, lit(c:Lerp(haze, h), s.light))
	elseif k == "glass" or k == "pane" then
		local on = e.n < s.lit
		if on and night + s.warm > 0.15 then
			local c = (e.on or LIT[1]):Lerp(haze, h * 0.45)
			local dim = (if k == "glass" then 0.52 else 0.86) * (e.e or 1)
			set(e, haze:Lerp(BLACK, 0.45):Lerp(c, dim), true, if e.clear == 1 then 0 else nil)
		elseif e.clear == 1 then
			set(e, e.c, false, 1)
		else
			-- (glass has the sky in it)
			local c = e.c:Lerp(s.mid, 0.3 + 0.2 * (1 - night)):Lerp(C(22, 28, 52), 0.72 * night)
			set(e, lit(c:Lerp(haze, h), s.light))
		end
	elseif k == "glow" then
		if e.n < s.lit and night + s.warm > 0.15 then
			set(e, haze:Lerp(BLACK, 0.3):Lerp(e.on:Lerp(haze, h * 0.4), e.e or 0.92), true)
		else
			local c = e.c:Lerp(C(30, 34, 58), 0.8 * night)
			set(e, lit(c:Lerp(haze, h), s.light))
		end
	elseif k == "far" then
		set(e, e.c:Lerp(C(26, 30, 56), 0.9 * night):Lerp(haze, math.min(0.97, e.n + s.thick * 0.5)), true)
	elseif k == "sky" then
		set(e, skyAt(s, e), true)
	elseif k == "star" then
		-- (never half see-through: what is, can't be seen through a pane of glass)
		set(e, s.mid:Lerp(e.c, s.stars * (0.4 + 0.6 * e.n)), true, if s.stars > 0.06 then 0 else 1)
	elseif k == "sun" or k == "moon" then
		-- (a round one before a bigger, fainter one: neither is see-through, so both show behind a pane)
		local up = if k == "sun" then s.sunUp else s.moonUp
		local own = if k == "sun" then s.sun else e.c
		local round = e.p.Name == "SunHalo" or e.p.Name == "MoonHalo"
		set(e, if round then skyAt(s, e):Lerp(own, if k == "sun" then 0.42 else 0.2) else own:Lerp(WHITE, 0.4), true, if up then 0 else 1)
	elseif k == "cloud" then
		set(e, haze:Lerp(s.cloud, 0.35 + 0.6 * e.n), true, math.max(0, e.clear - s.thick * 0.3))
	elseif k == "water" then
		set(e, lit(e.c:Lerp(s.low, 0.5):Lerp(C(26, 34, 66), 0.75 * night):Lerp(haze, h * 0.9), s.light))
	elseif k == "blue" then
		set(e, if e.n >= 5 then e.c else e.c:Lerp(haze, 0.12 * (1 - night)), true, e.clear)
	elseif k == "red" then
		e.lamp = night + s.warm > 0.15
		if not e.lamp then
			set(e, lit(e.c:Lerp(haze, h), s.light))
		end
	end
end

function HighCity.time(city: any, clock: number, weather: string?, from: number?, n: number?): number?
	if not from or from <= 1 or not city.now then
		city.now = skyOf(clock, weather)
		hang(city)
	end
	local s = city.now
	local list = city.list
	local i = math.max(1, from or 1)
	local last = if n then math.min(#list, i + n - 1) else #list
	for k = i, last do
		paint(list[k], s)
	end
	return if last < #list then last + 1 else nil
end

-- ── what moves ──────────────────────────────────────────────────────────────
-- move(parts, frames): how the frames are written (client: Workspace:BulkMoveTo)
local function simple(parts: { any }, frames: { any })
	for i, p in parts do
		p.CFrame = frames[i]
	end
end
function HighCity.step(city: any, now: number, move: any?)
	local parts, frames = {}, {}
	local frame = city.cf
	local function put(p: any, cf: CFrame)
		table.insert(parts, p)
		table.insert(frames, frame * cf)
	end
	for _, c in city.cars do
		local at = (c.at + now * c.v) % c.len
		if c.back then
			at = c.len - at
		end
		for _, l in c.legs do
			if at <= l.from + l.len then
				local a, b_ = if c.back then l.b else l.a, if c.back then l.a else l.b
				local k = (at - l.from) / l.len
				local p = l.a:Lerp(l.b, k)
				local cf = CFrame.lookAt(p, p + (b_ - a)) * CF(c.side, 1.3, 0)
				put(c.a, cf * CF(0, 0, -1.15))
				put(c.b, cf * CF(0, 0, 1.15))
				break
			end
		end
	end
	for _, q in city.puffs do
		local a = q.a + now * q.v
		local at = CF(math.sin(a) * q.r, q.y, -math.cos(a) * q.r) * CFrame.Angles(0, -a, 0)
		for _, e in q.set do
			put(e.p, at * CF(e.off))
		end
	end
	for _, m in city.movers do
		if m.how == "gate" then
			local k = 1 + 0.035 * math.sin(now * 1.3 + m.e.n)
			m.e.p.Size = V(m.e.p.Size.X, m.d * 1.3 * k, m.d * k)
			-- (its rings go round inside each other: it turns)
			local off = if m.e.n > 1 and m.e.n < 5 then (25 - m.d) * 0.16 else 0
			m.home = m.home or m.e.p.CFrame
			m.e.p.CFrame = m.home * CF(0, math.sin(now * 0.7 + m.e.n * 1.4) * off, math.cos(now * 0.7 + m.e.n * 1.4) * off)
		else
			local at
			if m.how == "heli" then
				local a = now * 0.055
				-- (a long loop over the river, nose first)
				local p = V(math.sin(a) * 150, 17 + 7 * math.sin(a * 2.3), -(city.river) - math.cos(a) * 30)
				local to = V(math.cos(a) * 150, 0, math.sin(a) * 30)
				at = CFrame.lookAt(p, p + to) * CFrame.Angles(rad(-6), 0, rad(-7))
			else
				-- (slowly round the whole city, from the west to the east past your windows)
				local a = now * 0.0105 - 0.6
				at = CF(math.sin(a) * 196, city.air + 3 * math.sin(now * 0.11), -math.cos(a) * 196) * CFrame.Angles(0, -a, 0)
			end
			for _, e in m.body do
				local cf = at * e.off
				if e.p.Name == "Rotor" then
					cf *= CFrame.Angles(0, now * 21, 0)
				end
				put(e.p, cf)
			end
		end
	end
	if #parts > 0 then
		(move or simple)(parts, frames)
	end
	for _, e in city.blink do
		if e.lamp then
			local on = (now * 0.5 + e.n) % 1 < 0.32
			if e.lampOn ~= on then
				e.lampOn = on
				set(e, if on then e.on else e.on:Lerp(C(30, 24, 40), 0.72), true)
			end
		else
			e.lampOn = nil
		end
	end
end

return HighCity
