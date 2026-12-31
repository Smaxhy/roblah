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
Land.OPEN = { low = true, cinder = true, reef = true, fruit = true, frost = true, sun = true }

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
-- a road's places, one leap after another: onto the island it comes from, every stone, onto the island it goes to
Land.IN = 13 -- (how far from the edge a leap sets you down)
function Land.steps(R: any): { Vector3 }
	if not R.steps then
		local list = {}
		local function shore(I: any, p: Vector3): Vector3
			local x, z = p.X - I.x, p.Z - I.z
			for _ = 1, 40 do
				if Land.within(I, x, z) >= Land.IN then
					break
				end
				local r = sqrt(x * x + z * z)
				x, z = x * (r - 2) / r, z * (r - 2) / r
			end
			return V(I.x + x, I.y, I.z + z)
		end
		table.insert(list, shore(Land.BY[R.from], R.a))
		for _, s in R.stones do
			table.insert(list, s.p)
		end
		table.insert(list, shore(Land.BY[R.to], R.b))
		R.steps = list
	end
	return R.steps
end
-- the stone somebody stands on. -> { p = its top (the land's own place), rank = its road's }
function Land.stone(x: number, y: number, z: number): any
	for _, R in Land.ROADS do
		local mx, mz = (R.a.X + R.b.X) / 2, (R.a.Z + R.b.Z) / 2
		local half = (R.b - R.a).Magnitude / 2 + 20
		if (x - mx) ^ 2 + (z - mz) ^ 2 < half * half then
			for _, s in R.stones do
				local r = Land.STONE[s.kind].r
				if (x - s.p.X) ^ 2 + (z - s.p.Z) ^ 2 < r * r and y - s.p.Y > -3 and y - s.p.Y < 12 then
					return { p = s.p, rank = R.rank }
				end
			end
		end
	end
	return nil
end
-- THE LEAP: where it goes from here. foot: where the beast stands (the land's own place); dir: which way somebody pushes,
-- or looks. o: Hunter/SkyRules.LEAP. -> { at, road, k, isle? }
function Land.hop(foot: Vector3, dir: Vector3, o: any): any
	local best, score = nil, o.turn
	local flat = V(dir.X, 0, dir.Z)
	if flat.Magnitude < 1e-3 then
		return nil
	end
	flat = flat.Unit
	for _, R in Land.ROADS do
		local n = #R.stones + 2
		local mx, mz = (R.a.X + R.b.X) / 2, (R.a.Z + R.b.Z) / 2
		local half = (R.b - R.a).Magnitude / 2 + 60
		if (foot.X - mx) ^ 2 + (foot.Z - mz) ^ 2 < half * half then
			local list = Land.steps(R)
			for k = 1, n do
				local p = if k == 1 then R.a elseif k == n then R.b else list[k]
				local reach = if k == 1 or k == n then o.edge else o.reach
				if (foot.X - p.X) ^ 2 + (foot.Z - p.Z) ^ 2 < reach * reach and abs(foot.Y - p.Y) < 16 then
					for _, to in { k - 1, k + 1 } do
						local q = list[to]
						if q then
							local d = V(q.X - foot.X, 0, q.Z - foot.Z)
							local dot = if d.Magnitude > 1 then d.Unit:Dot(flat) else -1
							if dot > score then
								best, score = { at = q, road = R, k = to, isle = if to == 1 then R.from elseif to == n then R.to else nil }, dot
							end
						end
					end
				end
			end
		end
	end
	return best
end
-- the shortest way over the roads: which road to take from this island, and which end of it is ours. -> road, its stones in order?
function Land.way(from: string, to: string): (any, boolean)
	if from == to then
		return nil, false
	end
	-- (from the end backwards, so that every island knows its first step)
	local far: { [string]: number } = { [to] = 0 }
	local by: { [string]: any } = {}
	local open = { to }
	while #open > 0 do
		local at = 1
		for i = 2, #open do
			if far[open[i]] < far[open[at]] then
				at = i
			end
		end
		local id = table.remove(open, at) :: string
		if id == from then
			break
		end
		for _, R in Land.ROADS do
			local other = if R.from == id then R.to elseif R.to == id then R.from else nil
			if other then
				local d = far[id] + #R.stones + 1.5
				if not far[other] or d < far[other] - 1e-6 then
					if not far[other] then
						table.insert(open, other)
					end
					far[other], by[other] = d, R
				end
			end
		end
	end
	local R = by[from]
	return R, R ~= nil and R.from == from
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

-- where the whale comes to an island: its wharf, on the side that looks into the ring. -> { x, z (from the island's middle),
-- out = which way is off the island, turn }
local wharves: { [string]: any } = {}
function Land.wharf(id: string): any
	local W = wharves[id]
	if W then
		return W
	end
	local I = Land.BY[id]
	local L = lanes(I)
	local best = 1e9
	for step = -10, 10 do
		-- (a ship lies along it: no corner of the island may stand further out than the wharf, and no road begin there)
		local a = math.atan2(-I.z, -I.x) + step * 0.06
		local ox, oz = cos(a), sin(a)
		local d = 0
		while Land.within(I, ox * d, oz * d) > 0 and d < 600 do
			d += 1
		end
		local reach = d
		for k, p in I.rim do
			local q = I.rim[k % #I.rim + 1]
			for t = 0, 1, 0.1 do
				local x, z = p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t
				if abs(x * -oz + z * ox) < 58 then
					reach = max(reach, x * ox + z * oz)
				end
			end
		end
		local lane = Land.offLane(I, ox * d, oz * d, L)
		local score = (reach - d) * 2 + abs(step) * 0.7 + max(0, 30 - lane) * 3
		if score < best then
			best = score
			W = { x = ox * (d - 4), z = oz * (d - 4), out = V(ox, 0, oz), turn = math.atan2(-ox, -oz), over = reach - d, lane = lane }
		end
	end
	wharves[id] = W
	return W
end

-- THE FIRST QUAY. You come in on the grass and look west, over the wharf, into the ring: every region hangs there, each a
-- step higher than the last. The whale comes to the wharf. Behind you, to the east, the first road begins
Land.QUAY = {
	entry = { -96, 10 }, look = { -223, 0 },
	yard = { x = -40, z = -74, r = 52 }, -- (the camp's trodden ground)
	kessa = { -113, 3 }, varo = { -190, 13 }, -- (who waits for you here)
}
local HAND: { [string]: { any } } = {
	I01 = {
		{ k = "couriercamp", x = -36, z = -86, turn = pi, s = 1.2 }, { k = "chartchest", x = -4, z = -72, turn = 2.6, s = 0.95 },
		{ k = "waylamp", x = -196, z = 24, turn = pi / 2 }, { k = "waylamp", x = -196, z = -24, turn = -pi / 2 }, { k = "waylamp", x = -84, z = -40, turn = 0.5 }, { k = "waylamp", x = 60, z = 32, turn = 2.9 }, { k = "waylamp", x = 150, z = 60, turn = 2.9 },
		{ k = "leanwood", x = -132, z = -96, turn = 0.4, s = 1.75 }, { k = "leanwood", x = -92, z = -138, turn = 2.1, s = 1.35 }, { k = "leanwood", x = 2, z = -140, turn = 1.2, s = 1.6 },
		{ k = "leanwood", x = -124, z = 62, turn = 3.0, s = 1.45 }, { k = "leanwood", x = -26, z = 104, turn = 4.1, s = 1.7 }, { k = "leanwood", x = 140, z = -50, turn = 5.2, s = 1.5 }, { k = "leanwood", x = 78, z = 140, turn = 0.9, s = 1.35 },
		{ k = "leanwood", x = 134, z = -92, turn = 3.6, s = 1.3 }, { k = "waylamp", x = -120, z = -5, turn = 0.2 },
	},
	-- the market round the hot flues: eight roads and the whale's wharf all begin here, so the middle is clear
	I11 = {
		{ k = "couriercamp", x = 48, z = 41, turn = 0.86, s = 0.8 }, { k = "chartchest", x = -76, z = 26, turn = -1.2, s = 0.95 },
		{ k = "beacon", x = 14, z = 90, turn = 0, s = 1.1 }, { k = "beacon", x = -31, z = 54, turn = 1, s = 1 }, { k = "beacon", x = 34, z = -28, turn = 2, s = 1 }, { k = "beacon", x = 9, z = -76, turn = 3, s = 1.1 },
		{ k = "beacon", x = -84, z = -28, turn = 4, s = 1.1 }, { k = "charwall", x = 90, z = 3, turn = pi / 2, s = 0.8 },
		{ k = "waylamp", x = -25, z = -76, turn = -0.5 }, { k = "waylamp", x = -53, z = -60, turn = 2.6 },
	},
}
-- (the reef's quay: a camp under salt arches, dry wells between the roads)
HAND.I21 = {
	{ k = "couriercamp", x = -38, z = -132, turn = pi, s = 1.15 }, { k = "chartchest", x = -8, z = -104, turn = 2.7, s = 0.95 },
	{ k = "saltarch", x = 152, z = -8, turn = 1.3, s = 1.2 }, { k = "saltarch", x = 76, z = 124, turn = 0.8, s = 1.25 }, { k = "saltarch", x = -104, z = 62, turn = 2.6, s = 1.05 }, { k = "saltarch", x = -66, z = -164, turn = 0.3, s = 1.1 },
	{ k = "wellruin", x = 5, z = 158, turn = 0.4, s = 1.2 }, { k = "wellruin", x = -154, z = 0, turn = 2.2, s = 1.3 }, { k = "wellruin", x = -138, z = -80, turn = 4, s = 0.9 },
	{ k = "waylamp", x = 131, z = -86, turn = 0.5 }, { k = "waylamp", x = 172, z = -57, turn = 3.6 }, { k = "waylamp", x = 92, z = -44, turn = 2.6 },
}
-- (Reef Door: a lintel of coral over the road, and three mirrors: Hunter/SkyRules, Q04)
HAND.I28 = {
	{ k = "saltarch", x = 0, z = 0, turn = pi / 2, s = 1.7, over = true }, { k = "saltarch", x = 26, z = 74, turn = 0.5, s = 0.9 }, { k = "chartchest", x = -14, z = 86, turn = 3, s = 0.95 },
}
-- (the Sluice: the dry well in the middle, columns far round it, and room for something big)
HAND.I30 = {
	{ k = "wellruin", x = 0, z = 0, turn = 0.8, s = 1.6, over = true },
	{ k = "saltarch", x = 148, z = -62, turn = 1.2, s = 1.3 }, { k = "saltarch", x = -146, z = -46, turn = 1.9, s = 1.3 }, { k = "saltarch", x = 138, z = 78, turn = 2.2, s = 1.2 },
	{ k = "saltarch", x = 0, z = 172, turn = 0.1, s = 1.4 }, { k = "saltarch", x = 70, z = -164, turn = 0.5, s = 1.2 }, { k = "chartchest", x = 32, z = 168, turn = 3, s = 0.95 },
}
-- (the groves' quay: the orchard begins right behind the wharf)
HAND.I31 = {
	{ k = "couriercamp", x = 98, z = -112, turn = pi - 0.6, s = 1.1 }, { k = "chartchest", x = -4, z = -94, turn = 2.7, s = 0.95 },
	{ k = "ribbonplum", x = -4, z = -160, turn = 0.4, s = 1.55 }, { k = "ribbonplum", x = -90, z = -156, turn = 1.7, s = 1.35 }, { k = "ribbonplum", x = -152, z = -84, turn = 2.6, s = 1.4 },
	{ k = "ribbonplum", x = -160, z = 2, turn = 3.9, s = 1.65 }, { k = "ribbonplum", x = -104, z = 26, turn = 5.1, s = 1.2 }, { k = "ribbonplum", x = 34, z = 146, turn = 0.8, s = 1.6 }, { k = "ribbonplum", x = 134, z = 82, turn = 2.2, s = 1.15 },
	{ k = "skybell", x = 62, z = -62, turn = 0.8, s = 1 }, { k = "skybell", x = 76, z = 130, turn = 2.4, s = 0.95 },
	{ k = "waylamp", x = 194, z = 24, turn = -pi / 2 }, { k = "waylamp", x = 194, z = -24, turn = pi / 2 }, { k = "waylamp", x = 120, z = 0, turn = 0.6 },
}
-- (the Hanging Rows: two rows of trees with a cart's way between them, and a bell on each side: Q07)
HAND.I40 = {
	{ k = "ribbonplum", x = 104, z = 94, turn = 0.3, s = 1.3 }, { k = "ribbonplum", x = 16, z = 100, turn = 1.2, s = 1.45 }, { k = "ribbonplum", x = -78, z = 90, turn = 2.1, s = 1.1 },
	{ k = "ribbonplum", x = 100, z = 16, turn = 3.0, s = 1.35 }, { k = "ribbonplum", x = -88, z = 20, turn = 3.9, s = 1.3 }, { k = "ribbonplum", x = -168, z = 12, turn = 4.8, s = 1.3 }, { k = "ribbonplum", x = 168, z = 20, turn = 5.2, s = 1.2 },
	{ k = "ribbonplum", x = -64, z = -84, turn = 0.9, s = 1.6 }, { k = "ribbonplum", x = -132, z = -66, turn = 1.8, s = 1.4 }, { k = "ribbonplum", x = 14, z = -128, turn = 2.7, s = 1.5 }, { k = "ribbonplum", x = 150, z = -52, turn = 3.6, s = 1.4 },
	{ k = "skybell", x = 60, z = 136, turn = 0.5, s = 1 }, { k = "skybell", x = -44, z = -34, turn = 2.2, s = 1 }, { k = "chartchest", x = 0, z = 178, turn = 3, s = 0.95 },
}
-- (the snow's quay: rows of firs, walls of ice where the wind comes from)
HAND.I41 = {
	{ k = "couriercamp", x = 138, z = -40, turn = 1.85, s = 1.15 }, { k = "chartchest", x = 122, z = -74, turn = 1.7, s = 0.95 },
	{ k = "icewall", x = -146, z = -92, turn = 0.75, s = 1.35 }, { k = "icewall", x = -112, z = 78, turn = 2.6, s = 1.25 }, { k = "icewall", x = 4, z = 194, turn = 0.2, s = 1.1 },
	{ k = "rimepine", x = -20, z = -186, turn = 0.4, s = 1.6 }, { k = "rimepine", x = -48, z = -158, turn = 1.4, s = 1.8 }, { k = "rimepine", x = -12, z = -134, turn = 2.4, s = 1.3 }, { k = "rimepine", x = -74, z = -178, turn = 3.1, s = 1.4 },
	{ k = "rimepine", x = 84, z = -148, turn = 3.4, s = 1.7 }, { k = "rimepine", x = 174, z = -12, turn = 4.4, s = 1.5 }, { k = "rimepine", x = 164, z = -84, turn = 5.4, s = 1.7 },
	{ k = "rimepine", x = -196, z = 0, turn = 0.9, s = 1.5 }, { k = "rimepine", x = -166, z = -6, turn = 1.9, s = 1.2 }, { k = "rimepine", x = -62, z = 60, turn = 2.9, s = 1.6 }, { k = "rimepine", x = -70, z = 98, turn = 3.9, s = 1.3 },
	{ k = "rimepine", x = -14, z = 156, turn = 4.9, s = 1.4 }, { k = "rimepine", x = 152, z = 76, turn = 5.9, s = 1.6 },
	{ k = "waylamp", x = 88, z = 142, turn = 2.4 }, { k = "waylamp", x = 66, z = 172, turn = -0.6 }, { k = "waylamp", x = 88, z = -30, turn = 0.6 },
}
-- (Split Needle: firs and walls to stand behind when it blows: Hunter/SkyRules, Q08)
HAND.I48 = {
	{ k = "rimepine", x = -66, z = 5, turn = 0.4, s = 1.6 }, { k = "rimepine", x = -34, z = -71, turn = 1.4, s = 1.6 }, { k = "rimepine", x = 57, z = -25, turn = 2.4, s = 1.6 }, { k = "rimepine", x = 27, z = 49, turn = 3.4, s = 1.6 },
	{ k = "icewall", x = -82, z = -32, turn = 0.95, s = 0.85 }, { k = "rimepine", x = -10, z = 84, turn = 5.4, s = 1.2 }, { k = "rimepine", x = 86, z = 18, turn = 0.8, s = 1.25 },
	{ k = "chartchest", x = 74, z = 32, turn = 2.2, s = 0.95 },
}
-- (Quill Pass: five firs round a round of clean snow, and the needle sticks in each of them once: SkyRules.GUARDS)
HAND.I50 = {
	{ k = "rimepine", x = 0, z = -72, turn = 0.3, s = 2 }, { k = "rimepine", x = 64, z = -40, turn = 1.3, s = 2 }, { k = "rimepine", x = 40, z = 68, turn = 2.3, s = 2 }, { k = "rimepine", x = -48, z = 60, turn = 3.3, s = 2 }, { k = "rimepine", x = -70, z = -26, turn = 4.3, s = 2 },
	{ k = "icewall", x = -92, z = -134, turn = 0.6, s = 1.5 }, { k = "icewall", x = -174, z = 12, turn = 1.5, s = 1.5 }, { k = "icewall", x = 40, z = -166, turn = -0.2, s = 1.4 }, { k = "icewall", x = 8, z = 176, turn = 0.1, s = 1.4 },
	{ k = "icewall", x = 150, z = -70, turn = -1.1, s = 1.3 }, { k = "rimepine", x = -142, z = -86, turn = 5.3, s = 1.4 }, { k = "rimepine", x = -128, z = 66, turn = 0.6, s = 1.5 }, { k = "rimepine", x = 86, z = 136, turn = 1.6, s = 1.5 },
	{ k = "rimepine", x = 126, z = -112, turn = 2.6, s = 1.6 }, { k = "chartchest", x = -30, z = 154, turn = 3, s = 0.95 },
}
-- (the works' quay: arches, lamps, a clerk's camp. The stamp stands by the wharf, the slips by the camp: Q10)
HAND.I51 = {
	{ k = "couriercamp", x = 34, z = -168, turn = 2.95, s = 1.1 }, { k = "chartchest", x = 80, z = -132, turn = 2.4, s = 0.95 },
	{ k = "dawnarch", x = -122, z = -4, turn = 1.55, s = 1 }, { k = "dawnarch", x = 150, z = -2, turn = 1.55, s = 1 }, { k = "dawnarch", x = -94, z = -150, turn = 0.6, s = 0.9 }, { k = "dawnarch", x = 98, z = 122, turn = 2.4, s = 0.95 },
	{ k = "beacon", x = -24, z = 186, turn = 0, s = 1.2 }, { k = "beacon", x = 28, z = 188, turn = 1, s = 1.2 }, { k = "beacon", x = -168, z = 22, turn = 2, s = 1.1 }, { k = "beacon", x = 176, z = 12, turn = 3, s = 1.1 },
	{ k = "waylamp", x = -16, z = -110, turn = 0.5 }, { k = "waylamp", x = 76, z = -106, turn = 2.6 },
}
-- (Upper Draft: old gates in two rows, and what was forgotten there)
HAND.I56 = {
	{ k = "dawnarch", x = -40, z = -92, turn = 0.45, s = 0.95 }, { k = "dawnarch", x = -76, z = -10, turn = 0.45, s = 0.95 }, { k = "dawnarch", x = -112, z = 72, turn = 0.45, s = 0.85 },
	{ k = "dawnarch", x = 102, z = 14, turn = 0.45, s = 1 }, { k = "dawnarch", x = 60, z = 104, turn = 0.45, s = 1 }, { k = "beacon", x = -110, z = 48, turn = 1, s = 1.2 }, { k = "beacon", x = -74, z = 74, turn = 2, s = 1.2 },
	{ k = "beacon", x = 130, z = -96, turn = 3, s = 1.1 }, { k = "beacon", x = -156, z = -40, turn = 4, s = 1.1 }, { k = "chartchest", x = 24, z = 156, turn = 3, s = 0.95 },
}
-- (the High Vent: the Court of Loads lies in the ground, its floor as high as the grass. What holds the pump stands in it)
HAND.I60 = {
	{ k = "loadcourt", x = 0, z = 0, y = -28.1, turn = 0, s = 1, over = true },
	{ k = "dawnarch", x = 54, z = 268, turn = 0.2, s = 1.7, over = true }, { k = "dawnarch", x = -262, z = 96, turn = 1.9, s = 1.4 }, { k = "dawnarch", x = 248, z = -60, turn = 1.3, s = 1.4 }, { k = "dawnarch", x = -60, z = -282, turn = 0.2, s = 1.6 },
	{ k = "beacon", x = 6, z = 232, turn = 0, s = 1.5 }, { k = "beacon", x = 92, z = 214, turn = 1, s = 1.5 }, { k = "beacon", x = -210, z = -170, turn = 2, s = 1.4 }, { k = "beacon", x = 216, z = 168, turn = 3, s = 1.4 }, { k = "beacon", x = -190, z = 200, turn = 4, s = 1.4 },
	{ k = "chartchest", x = 170, z = 252, turn = 2.5, s = 1 },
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
local ROOM = { wharf = 20, couriercamp = 22, chartchest = 5, leanwood = 13, ribbonplum = 13, rimepine = 9, charwall = 17, icewall = 20, saltarch = 15, wellruin = 14, dawnarch = 23, skybell = 13, beacon = 4, waylamp = 6, loadcourt = 156 }
local laid: { [string]: { any } } = {}
function Land.things(id: string): { any }
	if laid[id] then
		return laid[id]
	end
	local I = Land.BY[id]
	local out = {}
	if HAND[id] then
		for _, t in HAND[id] do
			table.insert(out, { k = t.k, x = t.x, z = t.z, y = t.y or 0, turn = t.turn or 0, s = t.s or 1, over = t.over })
		end
	end
	-- (every hub has a wharf for the whale)
	if Land.REGIONS[I.region].hub == id then
		local w = Land.wharf(id)
		table.insert(out, 1, { k = "wharf", x = w.x, z = w.z, y = 0.35 - 5.245 * 1.2, turn = w.turn, s = 1.2 })
	end
	if not HAND[id] then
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
	-- (and every island has its chest, where nobody lands on it)
	local has = false
	for _, t in out do
		has = has or t.k == "chartchest"
	end
	if not has then
		laid[id] = out
		local x, z = Land.spot(id, 90, 8)
		table.insert(out, { k = "chartchest", x = x, z = z, y = 0, turn = hash(I.n, 77, 5) * 2 * pi, s = 0.95 })
	end
	laid[id] = out
	return out
end

-- a free place on an island, away from its roads and from what stands there. n: which one; edge: how far from the rim
local spots: { [string]: any } = {}
function Land.spot(id: string, n: number, edge: number?): (number, number)
	local key = id .. "/" .. n .. "/" .. (edge or 0)
	if not spots[key] then
		local I = Land.BY[id]
		local L = lanes(I)
		local list = Land.things(id)
		local best, bx, bz = -1e9, 0, 0
		for try = 1, 60 do
			local a, d = hash(I.n + n * 17, try, 31) * 2 * pi, sqrt(hash(I.n + n * 17, try, 32)) * I.r * 0.92
			local x, z = cos(a) * d, sin(a) * d
			local room = Land.within(I, x, z) - (edge or 12)
			local score = min(room, 14) + min(Land.offLane(I, x, z, L) - 14, 10)
			for _, t in list do
				score = min(score, sqrt((t.x - x) ^ 2 + (t.z - z) ^ 2) - (ROOM[t.k] or 10) * t.s * 0.6)
			end
			-- (and not two of them on one spot)
			for m = 1, n - 1 do
				local q = spots[id .. "/" .. m .. "/" .. (edge or 0)]
				if q then
					score = min(score, sqrt((q[1] - x) ^ 2 + (q[2] - z) ^ 2) - 16)
				end
			end
			if score > best then
				best, bx, bz = score, x, z
			end
			if score > 9 then
				break
			end
		end
		spots[key] = { bx, bz }
	end
	return spots[key][1], spots[key][2]
end
-- every island has its chest, away from where you land
function Land.chest(id: string): any
	for _, t in Land.things(id) do
		if t.k == "chartchest" then
			return t
		end
	end
	return nil
end

return Land
