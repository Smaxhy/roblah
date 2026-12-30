--[[
	THE RULES OF KETTLEHORN (BitLeveling, shared): the island of the lava arc is the one place where the ground has
	its own clock. This table says where lava stands, how high it is at any second, and every number of the rules that
	go with it. server/HunterLive/IslandLava lands them, client/LavaWorld draws them, client/LavaGauge tells them: all
	three from here, so what you see is what burns. No Roblox objects: it runs in Lune.

		Rules.breath(t) -> phase, share, left    phase "rest" | "in" (it draws in: the warning) | "high" | "out"
		Rules.swell(t) -> number                 how far lava stands over its rest, -1 (drawn in) .. 0 .. 1 (high)
		Rules.level(f, t) -> number              the height of that field's lava, in the island's own studs
		Rules.field(x, z) -> f?                  the field over that place (the nearest to its middle)
		Rules.within(f, x, z) -> number          how far inside it, in studs (below 0: outside)
		Rules.burns(x, y, z, t, own?) -> f?      do feet there stand in lava now

	A FIELD { id, shape, rest, low, high, bed, always?, plates? }
		shape  { "blob", x, z, rx, rz, turn? } | { "strip", half width, { { x, z, y } } } (a river: y is its own at each
		       bend, rest/low/high are measured from it)
		bed    the ground in it. Lava below the bed isn't there to be stood in; `always`: there's no bed, only lava
		plates thin crust lies on it (Rules.CRUST)
]]
local Rules = {}

-- 1. THE MOUNTAIN BREATHES: seconds of each part of one breath
Rules.BREATH = { rest = 38, ["in"] = 8, rise = 2.2, high = 9, out = 4.8 }
Rules.BREATH.all = Rules.BREATH.rest + Rules.BREATH["in"] + Rules.BREATH.rise + Rules.BREATH.high + Rules.BREATH.out
Rules.QUIET = 0.6 -- (between two arcs it breathes this much slower)
-- the breath's own clock, off the island's model (server/HunterLive/IslandLava writes both)
function Rules.time(root: any, now: number): number
	return (now - (tonumber(root:GetAttribute("LavaT0")) or 0)) * (tonumber(root:GetAttribute("LavaPace")) or 1)
end
-- what lava takes: at once, and again every `every` seconds you stay in it (shares of your Health); and it throws you up
Rules.BURN = { first = 0.1, again = 0.07, every = 0.8, throw = 78, grace = 1.6, foe = 0.02 }

-- 2. BOMBS out of the crater: how long a mark is shown, how wide it hits, how often a volley falls near somebody
Rules.BOMBS = { warn = 2.4, r = 9, every = { 24, 34 }, volley = { 3, 5 }, gap = 0.45, spread = 46, share = 0.16, apart = 14, calm = 90 }

-- 3. CRUST: the first step cracks a plate, so long later (or at the second step) it goes; then lava skins over again
Rules.CRUST = { hold = 1.7, twice = 0.35, back = 9, size = 22, frozen = 26 }

-- 4. COLD: how long lava stays rock where cold has touched it; how wide by what did it
Rules.COLD = { seconds = 20, cask = 11, move = 9, most = 14, warn = 4, patches = 26, back = 40 }

-- 5. JETS: every `every` seconds each: it whistles, then throws whoever stands in the ring up at `up` studs a second
Rules.JET = { every = 9, whistle = 1.5, blow = 1.1, r = 7, share = 0 }

-- 6. ASH CLOUDS: how wide; how near you must be to see who is in it; how long it stays away once it is blown off
Rules.ASH = { r = 34, near = 17, away = 40 }

-- SEA CASKS by the edge of the lava, for whoever has no cold of their own: kicked in, each freezes a way across.
-- { where it stands, where the ice goes: { x, z }, ... }
Rules.CASKS = {
	{ -330, 452, { -330, 432 }, { -334, 414 }, { -330, 396 } }, -- to the south rock of the Skillet
	{ -146, 398, { -160, 384 }, { -176, 370 } }, -- to the east rock
	{ -452, 262, { -440, 274 }, { -424, 286 } }, -- to the west rock
	{ 640, 414, { 632, 398 }, { 622, 382 }, { 612, 366 } }, -- between the pipes
	{ -700, -300, { -700, -278 }, { -700, -260 }, { -700, -242 }, { -700, -224 } }, -- over the Pour, where no bridge is
}

-- where the jets stand: { x, z, and where it throws you to { x, z, y } }
Rules.JETS = {
	{ 812, -196, { 702, -300, 82 } },
	{ 716, -214, { 636, -286, 106 } },
	{ 742, -366, { 640, -300, 106 } },
}
-- the clouds in the Glasswood
Rules.CLOUDS = { { -760, 160 }, { -880, 250 }, { -690, 300 }, { -930, 110 }, { -800, 350 } }

Rules.FIELDS = {
	-- the Skillet: thin crust over lava, and four rocks that stand above every breath
	{ id = "skillet", shape = { "blob", -300, 330, 176, 112, 0.12 }, rest = 15.4, low = 13.6, high = 22.4, bed = 10, always = true, plates = true },
	-- between the pipes of the Organ: its floor is dry between two breaths
	{ id = "organ", shape = { "blob", 590, 430, 178, 122, -0.2 }, rest = 15.6, low = 14, high = 22.6, bed = 18 },
	-- the Long Pour: from the mountain's west flank down to the sea, in four steps
	{ id = "pour", shape = { "strip", 27, { { -430, -214, 74 }, { -560, -238, 74 }, { -574, -242, 42 }, { -760, -262, 42 }, { -776, -264, 26 }, { -960, -290, 26 }, { -976, -294, 6 }, { -1190, -330, 6 } } }, rest = -2.2, low = -4, high = 2.6, bed = -99, always = true },
	-- the crater: a lake of it from wall to wall, and the pillars of its floor stand in it (Rules.HEXES). It lies still
	-- until Old Bellows wakes; then it goes with his breath, over the pillars that are low, and in the end right up to
	-- the broken rim (a swell over 1: Rules.lake)
	{ id = "kettle", shape = { "room", 0, -166, 158, 117 }, rest = 246.4, low = 244.4, high = 254.2, bed = 242, own = true, idle = 0 },
}
Rules.BY = {} :: { [string]: any }
for _, f in Rules.FIELDS do
	Rules.BY[f.id] = f
end

-- ── the breath ──────────────────────────────────────────────────────────────────────────────────
function Rules.breath(t: number): (string, number, number)
	local B = Rules.BREATH
	local q = t % B.all
	for _, name in { "rest", "in", "rise", "high", "out" } do
		if q < B[name] then
			return if name == "rise" then "high" else name, q / B[name], B[name] - q + (if name == "rise" then B.high else 0)
		end
		q -= B[name]
	end
	return "rest", 0, B.rest
end
local function ease(u: number): number
	return u * u * (3 - 2 * u)
end
function Rules.swell(t: number): number
	local B = Rules.BREATH
	local q = t % B.all
	if q < B.rest then
		return 0
	end
	q -= B.rest
	if q < B["in"] then
		return -ease(math.min(1, q / (B["in"] * 0.6)))
	end
	q -= B["in"]
	if q < B.rise then
		return -1 + 2 * ease(q / B.rise)
	end
	q -= B.rise
	if q < B.high then
		return 1
	end
	return 1 - ease((q - B.high) / B.out)
end
-- (o = { swell }: a field that breathes by itself, the crater in the last fight)
function Rules.offset(f: any, t: number, own: number?): number
	local s = own or Rules.swell(t)
	return if s >= 0 then f.rest + (f.high - f.rest) * s else f.rest + (f.rest - f.low) * s
end

-- a field that is moved by hand (the crater, by Old Bellows): from one height to the next, in so many seconds
-- m = { from, to, at, over } (at: the server's clock)
function Rules.moved(m: any, now: number): number
	return m.from + (m.to - m.from) * ease(math.clamp((now - m.at) / math.max(0.05, m.over), 0, 1))
end
-- the same out of the word it is written in on the island's model: "from to at over"
function Rules.word(s: any): any
	local a, b, at, long = string.match(if type(s) == "string" then s else "", "^(%S+) (%S+) (%S+) (%S+)$")
	return if a then { from = tonumber(a) or 0, to = tonumber(b) or 0, at = tonumber(at) or 0, over = tonumber(long) or 1 } else nil
end
-- which part of its nine seconds a jet is in: "rest" | "whistle" | "blow", and how long until it blows
function Rules.jet(k: number, now: number): (string, number)
	local J = Rules.JET
	local q = (now + k * J.every / 3) % J.every
	if q < J.blow then
		return "blow", 0
	end
	return if q > J.every - J.whistle then "whistle" else "rest", J.every - q
end
-- how to get from here to there on steam: the speed to leave with
function Rules.arc(from: Vector3, to: Vector3, g: number): Vector3
	local rise = math.max(4, to.Y - from.Y + 16)
	local up = math.sqrt(2 * g * rise)
	local long = up / g + math.sqrt(2 * math.max(1, rise - (to.Y - from.Y)) / g)
	return Vector3.new((to.X - from.X) / long, up, (to.Z - from.Z) / long)
end

-- ── where ───────────────────────────────────────────────────────────────────────────────────────
local function strip(f: any, x: number, z: number): (number, number)
	local pts = f.shape[3]
	local best, y = math.huge, 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len2 = dx * dx + dz * dz
		local u = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / len2, 0, 1)
		local d = math.sqrt((x - a[1] - dx * u) ^ 2 + (z - a[2] - dz * u) ^ 2)
		if d < best then
			best, y = d, a[3] + (b[3] - a[3]) * u
		end
	end
	return best, y
end
function Rules.within(f: any, x: number, z: number): number
	local s = f.shape
	if s[1] == "strip" then
		return s[2] - (strip(f, x, z))
	elseif s[1] == "room" then
		return math.min(s[4] - math.abs(x - s[2]), s[5] - math.abs(z - s[3]))
	end
	local dx, dz = x - s[2], z - s[3]
	if s[6] then
		local c, n = math.cos(s[6]), math.sin(s[6])
		dx, dz = dx * c + dz * n, -dx * n + dz * c
	end
	return (1 - math.sqrt((dx / s[4]) ^ 2 + (dz / s[5]) ^ 2)) * math.min(s[4], s[5])
end
function Rules.level(f: any, t: number, x: number?, z: number?, own: number?): number
	local y = Rules.offset(f, t, own)
	if f.shape[1] == "strip" then
		local _, at = strip(f, x or f.shape[3][1][1], z or f.shape[3][1][2])
		return at + y
	end
	return y
end
function Rules.field(x: number, z: number): any
	local best, d = nil, 0
	for _, f in Rules.FIELDS do
		local w = Rules.within(f, x, z)
		if w > d then
			best, d = f, w
		end
	end
	return best
end
-- p: the feet, in the island's own studs. own: { [field id] = its own swell } (a field that doesn't follow the clock)
function Rules.burns(x: number, y: number, z: number, t: number, own: any?): any
	for _, f in Rules.FIELDS do
		if Rules.within(f, x, z) > 1 then
			local o = own and own[f.id] or f.idle
			if f.own and o == nil then
				continue
			end
			local level = Rules.level(f, t, x, z, o)
			if level > f.bed + 0.3 and y < level - 0.4 and y > level - 26 then
				return f
			end
		end
	end
	return nil
end

-- ── the crust of the Skillet ─────────────────────────────────────────────────────────────────────
-- plates in a brick pattern over a field, the same everywhere; the rocks between them carry none
Rules.ROCKS = { -- high ground in the Skillet: x, z, how wide (their tops are at `top`)
	top = 26,
	{ -300, 330, 74 }, { -402, 300, 24 }, { -196, 356, 24 }, { -330, 388, 22 }, { -264, 268, 22 },
}
function Rules.plates(): { any }
	if not Rules.plated then
		local out = {}
		local f = Rules.BY.skillet
		local w = Rules.CRUST.size
		for j = -6, 6 do
			for i = -9, 9 do
				local x = f.shape[2] + (i + (j % 2) * 0.5) * w
				local z = f.shape[3] + j * w * 0.9
				local free = Rules.within(f, x, z) > -6
				for _, r in ipairs(Rules.ROCKS) do
					if math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2) < r[3] / 2 + w * 0.42 then
						free = false
					end
				end
				if free then
					table.insert(out, { x = x, z = z, n = #out + 1 })
				end
			end
		end
		Rules.plated = out
	end
	return Rules.plated
end

-- ── the veins of the mountain ── runs of lava down its gullies: { { x, z, wide } }, laid on the rock by client/LavaWorld
Rules.SHORE = -86 -- (south of this is dry land: the way in, the drum)
Rules.HALL = { 0, -170, 134, 230 } -- (the crater: middle, how far out, from how high up)
-- THE FLOOR OF THE KETTLE: six-sided pillars, `w` from side to side, in rows. Each goes up and down by itself
-- (server/HunterLive/KettleFloor moves them, client/LavaWorld draws them as they go). Eighteen are its floor; two more
-- are the way over from the shore; the rest lie under the rock in the northeast until the lake is up there.
Rules.HEX = { w = 30, row = 26, z = -166, floor = 250, up = 255.6, under = 236, deep = 44, bridge = 254, shore = 258 }
Rules.HEXES = {} :: { any }
do
	local function hex(i: number, k: number, kind: string)
		local x, z = i * 15, Rules.HEX.z + k * Rules.HEX.row
		table.insert(Rules.HEXES, { x = x, z = z, kind = kind })
	end
	for _, q in { { 2, -2, 0, 2 }, { 1, -3, -1, 1, 3 }, { 0, -4, -2, 0, 2, 4 }, { -1, -3, -1, 1, 3 }, { -2, -2, 2 } } do
		for n = 2, #q do
			hex(q[n], q[1], "floor")
		end
	end
	hex(-1, 3, "bridge")
	hex(1, 3, "bridge")
	for _, q in { { 3, -3 }, { 5, -3 }, { 4, -2 }, { 6, -2 }, { 5, -1 }, { 7, -1 }, { 6, 0 }, { 5, 1 } } do
		hex(q[1], q[2], "deep")
	end
end
-- the lake's bed is a deep jump below the floor. While it burns it throws you out of itself; once he sleeps it doesn't, so
-- on six sides a broken piece leans on a stone: half the way up. (under the lava but for his long breath in)
Rules.STEPS = { { 78, -166 }, { -78, -166 }, { 54, -124 }, { -54, -124 }, { 54, -208 }, { -54, -208 } }
Rules.STEP = 245.6
-- how high the top of one is: where it stands when nobody has moved it, or on its way (word: the model's Hex_<k>)
function Rules.hexRest(k: number): number
	local q = Rules.HEXES[k]
	return if q.kind == "bridge" then Rules.HEX.bridge elseif q.kind == "deep" then Rules.HEX.under else Rules.HEX.floor
end
function Rules.hexTop(k: number, word: any, now: number): number
	local m = Rules.word(word)
	return if m then Rules.moved(m, now) else Rules.hexRest(k)
end
-- which of them is at a place (the number in HEXES)
function Rules.hexAt(x: number, z: number): number?
	local best, d = nil, (Rules.HEX.w * 0.578) ^ 2
	for k, q in Rules.HEXES do
		local e = (q.x - x) ^ 2 + (q.z - z) ^ 2
		if e < d then
			best, d = k, e
		end
	end
	return best
end
-- the kettle's swell for a height over the sea
function Rules.lake(y: number): number
	local f = Rules.BY.kettle
	return if y >= f.rest then (y - f.rest) / (f.high - f.rest) else (y - f.rest) / (f.rest - f.low)
end
-- (none of them crosses a way; they only look hot)
Rules.VEINS = {} :: { any }
do
	local px, pz = 0, -170
	for k = 0, 8 do
		local a = 0.66 + k * 0.7
		-- (the south face is left alone: the new way up comes down there)
		if math.cos(a) < 0.8 then
			local line = {}
			local far = 300 + (k * 61) % 110
			for r = 172, far, 14 do
				local b = a + math.sin(r * 0.031 + k * 2.1) * 0.1
				table.insert(line, { px + math.sin(b) * r * 1.28, pz + math.cos(b) * r, 9.5 - (r - 172) / (far - 172) * 6 })
			end
			table.insert(Rules.VEINS, line)
			-- (and an arm that leaves it halfway)
			if k % 2 == 0 then
				local arm = {}
				for q = 0, 8 do
					local r = 200 + q * 15
					local b = a + math.sin(r * 0.031 + k * 2.1) * 0.1 + q * 0.03 * (if k % 4 == 0 then 1 else -1)
					table.insert(arm, { px + math.sin(b) * r * 1.28, pz + math.cos(b) * r, 5.4 - q * 0.45 })
				end
				table.insert(Rules.VEINS, arm)
			end
		end
	end
end

return Rules
