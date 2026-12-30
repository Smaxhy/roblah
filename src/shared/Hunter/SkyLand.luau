--[[
	THE SHATTERED SKY, WRITTEN DOWN (BitLeveling, shared): sixty islands above a sea that dried up, one region for each
	rank from E to S. The islands and the roads of stones between them are the pack's own (Hunter/SkyMap); this file says
	where all of it hangs in our world, who may go how far, what stands on each island, and what is ground.

	The server builds what feet need from it (server/HunterLive/SkyGround), each client draws what eyes need from it
	(client/SkyWorld), and both see the same land because both read this.

	All places here are the land's own (the middle of the ring is 0, 0, the first quay is at height 0):
	Land.ORIGIN + V(x, y, z) is the world's.
]]
local Map = require(script.Parent:WaitForChild("SkyMap")) :: any
local Land = {}

local V = Vector3.new
local floor, abs, min, max, sin, cos, sqrt, pi = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.sqrt, math.pi

Land.ID = "shattered"
Land.NAME = "The Shattered Sky"
Land.ORIGIN = V(0, 700, -11500) -- (nothing else of the game's is out here: the city ends at 4,600)
Land.HALF = { x = 3900, z = 3700 }
Land.FALL = 130 -- (this far under the lowest thing near you: the wind has you)
Land.THICK = 8

local function hash(a: number, b: number, c: number?): number
	local s = sin(a * 127.1 + b * 311.7 + (c or 0) * 74.7) * 43758.5453
	return s - floor(s)
end
Land.hash = hash

-- ── the regions: each opens with the rank it is named for ─────────────────────
Land.ORDER = { "low", "cinder", "reef", "fruit", "frost", "sun" }
Land.REGIONS = {
	low = { name = "Downnest", rank = 1, hub = "I01", line = "Green roofs, and a net of wind under them" },
	cinder = { name = "Clinker Rise", rank = 2, hub = "I11", line = "Black flues that still breathe heat" },
	reef = { name = "Glasswater Reach", rank = 3, hub = "I21", line = "Coral and salt, and no sea" },
	fruit = { name = "Vesper Groves", rank = 4, hub = "I31", line = "Fruit on threads, bells in the trees" },
	frost = { name = "Rimewake", rank = 5, hub = "I41", line = "Ice, firs, and the first wind" },
	sun = { name = "The Noon Works", rank = 6, hub = "I51", line = "Where the old pump still works" },
} :: { [string]: any }
Land.LETTER = { "E", "D", "C", "B", "A", "S" }
Land.OPEN = { low = true, cinder = true } -- (what is built so far; the others are there to be seen)

-- ── the islands ───────────────────────────────────────────────────────────────
Land.ISLANDS = {} :: { any }
Land.BY = {} :: { [string]: any }
for i, q in Map.islands do
	local t = Map.tops[q.top]
	local rim, r = {}, 0
	for n, p in t.rim do
		rim[n] = { p[1], p[2] }
		r = max(r, sqrt(p[1] ^ 2 + p[2] ^ 2))
	end
	local I = { n = i, id = q.id, name = q.name, region = q.region, rank = Land.REGIONS[q.region].rank, x = q.x, y = q.y, z = q.z, w = q.w, top = q.top, high = t.high, rim = rim, r = r }
	Land.ISLANDS[i] = I
	Land.BY[q.id] = I
end

-- how far inside an island's face a place is (its own middle is 0, 0), below 0: outside
function Land.within(I: any, x: number, z: number): number
	local rim = I.rim
	local a = math.atan2(z, x)
	local n = #rim
	-- (the corners stand round it in order of their angle)
	local k = floor((a + pi) / (2 * pi) * n + 0.5) % n
	local best = -1e9
	for d = -1, 1 do
		local p, q = rim[(k + d - 1) % n + 1], rim[(k + d) % n + 1]
		local pa, qa = math.atan2(p[2], p[1]), math.atan2(q[2], q[1])
		local w = (qa - pa) % (2 * pi)
		if w < pi and (a - pa) % (2 * pi) <= w + 1e-6 then
			local dx, dz = q[1] - p[1], q[2] - p[2]
			best = ((x - p[1]) * -dz + (z - p[2]) * dx) / sqrt(dx * dx + dz * dz)
			break
		end
	end
	return best
end
-- the island over or under a place, if there is one. -> island, how far in from its rim
function Land.at(x: number, z: number): (any, number)
	for _, I in Land.ISLANDS do
		local dx, dz = x - I.x, z - I.z
		if abs(dx) <= I.r and abs(dz) <= I.r then
			local d = Land.within(I, dx, dz)
			if d >= 0 then
				return I, d
			end
		end
	end
	return nil, 0
end
-- the nearest island to a place, measured from its rim
function Land.near(x: number, y: number, z: number): (any, number)
	local best, at = nil, 1e9
	for _, I in Land.ISLANDS do
		local d = sqrt((x - I.x) ^ 2 + (z - I.z) ^ 2 + (y - I.y) ^ 2) - I.r
		if d < at then
			best, at = I, d
		end
	end
	return best, at
end

-- ── the roads: stones in the air, one leap apart ──────────────────────────────
-- (a stone's own shape: how high its face is over its foot, how far it reaches)
Land.STONE = { leapstone = { high = 9.879, r = 9 }, turnstone = { high = 13.831, r = 12 } }
Land.ROADS = {} :: { any }
for i, q in Map.roads do
	local a, b = Land.BY[q.from], Land.BY[q.to]
	local R = { n = i, from = q.from, to = q.to, a = V(q.a[1], q.a[2], q.a[3]), b = V(q.b[1], q.b[2], q.b[3]), rank = max(a.rank, b.rank), region = if a.rank >= b.rank then a.region else b.region, stones = {} }
	local flat = V(R.b.X - R.a.X, 0, R.b.Z - R.a.Z).Unit
	R.dir = flat
	for k = 1, q.n do
		local p = R.a:Lerp(R.b, k / (q.n + 1))
		R.stones[k] = { n = k, road = R, p = p, kind = if k % 4 == 0 then "turnstone" else "leapstone" }
	end
	Land.ROADS[i] = R
end
-- (which way a stone's arrow points: the models' face is -Z)
function Land.turn(d: Vector3): number
	return math.atan2(-d.X, -d.Z)
end

-- ── where is this? ────────────────────────────────────────────────────────────
function Land.over(pos: Vector3): boolean
	local p = pos - Land.ORIGIN
	return abs(p.X) < Land.HALF.x and abs(p.Z) < Land.HALF.z and p.Y > -900 and p.Y < 3200
end
function Land.of(pos: Vector3): (number, number, number)
	local p = pos - Land.ORIGIN
	return p.X, p.Y, p.Z
end
function Land.world(x: number, y: number, z: number): Vector3
	return Land.ORIGIN + V(x, y, z)
end

-- ── what stands on them ───────────────────────────────────────────────────────
--[[
	{ k = a piece of the kit, x, z = from the island's middle, turn, s = how big, y = how much higher }
	The quay and the market are laid by hand; the others by their region's own habit, and never in the way of whoever
	lands or leaps off: the lanes of the roads and the middle stay clear.
]]
local function lanes(I: any): { any }
	local out = {}
	for _, R in Land.ROADS do
		if R.from == I.id then
			table.insert(out, { x = R.a.X - I.x, z = R.a.Z - I.z })
		elseif R.to == I.id then
			table.insert(out, { x = R.b.X - I.x, z = R.b.Z - I.z })
		end
	end
	return out
end
Land.lanes = lanes
-- how far from every lane (a lane runs from the middle out to where the road begins)
function Land.offLane(I: any, x: number, z: number, L: { any }?): number
	local best = 1e9
	for _, p in L or lanes(I) do
		local t = math.clamp((x * p.x + z * p.z) / max(1, p.x * p.x + p.z * p.z), 0, 1.15)
		best = min(best, sqrt((x - p.x * t) ^ 2 + (z - p.z * t) ^ 2))
	end
	return best
end

-- THE FIRST QUAY. You come in on the grass and look west, over the wharf, into the ring: every region hangs there, each a
-- step higher than the last. The whale comes to the wharf. Behind you, to the east, the first road begins
Land.QUAY = {
	entry = { -96, 10 }, look = { -223, 0 },
	yard = { x = -40, z = -74, r = 52 }, -- (the camp's trodden ground)
	wharf = { x = -229, z = 0, turn = pi / 2 },
}
local HAND: { [string]: { any } } = {
	I01 = {
		{ k = "wharf", x = -229, z = 0, y = -5.1, turn = pi / 2, s = 1.35 },
		{ k = "couriercamp", x = -36, z = -86, turn = pi, s = 1.2 }, { k = "chartchest", x = -4, z = -72, turn = 2.6, s = 0.95 },
		{ k = "waylamp", x = -196, z = 24, turn = pi / 2 }, { k = "waylamp", x = -196, z = -24, turn = -pi / 2 }, { k = "waylamp", x = -84, z = -40, turn = 0.5 }, { k = "waylamp", x = 60, z = 32, turn = 2.9 }, { k = "waylamp", x = 150, z = 60, turn = 2.9 },
		{ k = "leanwood", x = -132, z = -96, turn = 0.4, s = 1.75 }, { k = "leanwood", x = -92, z = -138, turn = 2.1, s = 1.35 }, { k = "leanwood", x = 36, z = -132, turn = 1.2, s = 1.6 },
		{ k = "leanwood", x = -128, z = 92, turn = 3.0, s = 1.45 }, { k = "leanwood", x = -26, z = 104, turn = 4.1, s = 1.7 }, { k = "leanwood", x = 140, z = -50, turn = 5.2, s = 1.5 }, { k = "leanwood", x = 92, z = 104, turn = 0.9, s = 1.35 },
		{ k = "leanwood", x = 98, z = -100, turn = 3.6, s = 1.3 },
	},
}
local HABIT: { [string]: any } = {
	low = { many = 9, kinds = { { "leanwood", 5, 1.0, 1.7 }, { "waylamp", 1, 1, 1 } } },
	cinder = { many = 9, kinds = { { "charwall", 4, 0.8, 1.3 }, { "beacon", 3, 0.9, 1.2 } } },
	reef = { many = 6, kinds = { { "saltarch", 2, 0.9, 1.2 }, { "wellruin", 1, 1, 1 } } },
	fruit = { many = 10, kinds = { { "ribbonplum", 6, 1.0, 1.6 }, { "skybell", 1, 0.9, 1 } } },
	frost = { many = 11, kinds = { { "rimepine", 6, 0.9, 1.7 }, { "icewall", 2, 0.8, 1.1 } } },
	sun = { many = 5, kinds = { { "dawnarch", 2, 0.8, 1 }, { "beacon", 2, 1, 1.2 } } },
}
local FEW = { sod80 = 0.34, basin240 = 0.8, lagoon480 = 1.7, mesa900 = 2.4 }
local ROOM = { wharf = 20, couriercamp = 22, chartchest = 5, leanwood = 13, ribbonplum = 13, rimepine = 9, charwall = 17, icewall = 20, saltarch = 15, wellruin = 14, dawnarch = 23, skybell = 13, beacon = 4, waylamp = 6 }
local laid: { [string]: { any } } = {}
function Land.things(id: string): { any }
	if laid[id] then
		return laid[id]
	end
	local I = Land.BY[id]
	local out = {}
	if HAND[id] then
		for _, t in HAND[id] do
			table.insert(out, { k = t.k, x = t.x, z = t.z, y = t.y or 0, turn = t.turn or 0, s = t.s or 1 })
		end
	else
		local H = HABIT[I.region]
		local L = lanes(I)
		local sum = 0
		for _, q in H.kinds do
			sum += q[2]
		end
		local want = max(2, floor(H.many * FEW[I.top] + 0.5))
		for try = 1, want * 14 do
			if #out >= want then
				break
			end
			local a, d = hash(I.n, try, 1) * 2 * pi, sqrt(hash(I.n, try, 2)) * I.r
			local x, z = cos(a) * d, sin(a) * d
			local roll, k = hash(I.n, try, 3) * sum, H.kinds[1]
			for _, q in H.kinds do
				if roll < q[2] then
					k = q
					break
				end
				roll -= q[2]
			end
			local s = k[3] + (k[4] - k[3]) * hash(I.n, try, 4)
			local room = (ROOM[k[1]] or 10) * s
			if d > I.r * 0.3 and Land.within(I, x, z) > room * 0.72 + 1 and Land.offLane(I, x, z, L) > room * 0.7 + 13 then
				local free = true
				for _, t in out do
					if (t.x - x) ^ 2 + (t.z - z) ^ 2 < (room + (ROOM[t.k] or 10) * t.s) ^ 2 * 0.7 then
						free = false
						break
					end
				end
				if free then
					table.insert(out, { k = k[1], x = x, z = z, y = 0, turn = hash(I.n, try, 5) * 2 * pi, s = s })
				end
			end
		end
	end
	laid[id] = out
	return out
end

return Land
