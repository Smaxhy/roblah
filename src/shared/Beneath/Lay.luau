--[[
	WHERE EVERYTHING STANDS UNDER THE WORLD (docs/DUNGEON_BENEATH.md). Sums only: the server builds on it, every client
	draws on it, the films are shot on it, and so all three are the same place.

	THE ARENA: one great plate of 37 six-sided slabs over nothing. Slab 1 is the middle, 2 to 7 go round it, 8 to 19
	round those, 20 to 37 are the edge. Any of them can break off, hang somewhere else, and be put back.
	Everything is told from the arena's middle on its floor; the way in is at +Z, THE SYSTEM's seat at -Z.

		Lay.TILES[i] = { i, ring, q, r, x, z }          Lay.tileAt(x, z) -> i?      the slab under a place
		Lay.near(i) -> { i }                            the slabs beside it
		Lay.blocks(i) -> { { size, yaw } }              three blocks that are exactly one slab (yaw in radians)
		Lay.corner(k) -> x, z                           a slab's k-th corner (1 to 6) from its middle
]]
local Lay = {}

Lay.ACROSS = 40 -- a slab, from one flat side to the other
Lay.SIDE = Lay.ACROSS / math.sqrt(3)
Lay.THICK = 6 -- what you can stand on
Lay.RINGS = 3
Lay.REACH = Lay.ACROSS * (Lay.RINGS + 0.5) -- 140: from the middle to the edge

Lay.START = { 0, 92 } -- where the Hunters stand when the fight begins (x, z), looking toward -Z
Lay.SEAT = { 0, 52, -196 } -- where THE SYSTEM hangs while its guardians fight (x, up, z)
Lay.STAND = { 0, 30 } -- where the first film leaves it, before everybody (near enough to tower)
Lay.DOWN = { 0, -26 } -- where it comes down once its guardians are gone
Lay.POSTS = { sentinel = { -46, -30 }, judicator = { 60, -62 }, hollow = { 44, 18 }, architect = { -62, -74 } }

-- the sizes of the five, from the floor to the top of the head (studs)
Lay.TALL = { system = 32, sentinel = 19, judicator = 17, hollow = 13, architect = 16 }

Lay.TILES = {} :: { any }
do
	local step = Lay.ACROSS
	local function add(q: number, r: number, ring: number)
		table.insert(Lay.TILES, { i = #Lay.TILES + 1, ring = ring, q = q, r = r, x = step * (q + r / 2), z = step * r * math.sqrt(3) / 2 })
	end
	add(0, 0, 0)
	local DIRS = { { 1, 0 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { 0, -1 }, { 1, -1 } }
	for ring = 1, Lay.RINGS do
		local q, r = DIRS[5][1] * ring, DIRS[5][2] * ring
		for d = 1, 6 do
			for _ = 1, ring do
				add(q, r, ring)
				q += DIRS[d][1]
				r += DIRS[d][2]
			end
		end
	end
end

-- (flat sides left and right, a corner toward +Z and one toward -Z)
function Lay.corner(k: number): (number, number)
	local a = math.pi / 6 + (k - 1) * math.pi / 3
	return math.cos(a) * Lay.SIDE, math.sin(a) * Lay.SIDE
end
local function inside(x: number, z: number): boolean
	x, z = math.abs(x), math.abs(z)
	return x <= Lay.ACROSS / 2 and z <= Lay.SIDE - x / math.sqrt(3)
end
function Lay.tileAt(x: number, z: number): number?
	local r = z / (Lay.ACROSS * math.sqrt(3) / 2)
	local q = x / Lay.ACROSS - r / 2
	local best, far = nil, math.huge
	for _, t in Lay.TILES do
		if math.abs(t.q - q) < 1.01 and math.abs(t.r - r) < 1.01 then
			local d = (t.x - x) ^ 2 + (t.z - z) ^ 2
			if d < far and inside(x - t.x, z - t.z) then
				best, far = t.i, d
			end
		end
	end
	return best
end
function Lay.near(i: number): { number }
	local t, out = Lay.TILES[i], {}
	for _, o in Lay.TILES do
		if o ~= t and (o.x - t.x) ^ 2 + (o.z - t.z) ^ 2 < (Lay.ACROSS * 1.1) ^ 2 then
			table.insert(out, o.i)
		end
	end
	return out
end
-- (three blocks laid over one another are exactly a six-sided slab: each reaches from one flat side to the other)
function Lay.blocks(_i: number?): { any }
	local out = {}
	for k = 0, 2 do
		table.insert(out, { size = { Lay.ACROSS, Lay.THICK, Lay.SIDE }, yaw = k * math.pi / 3 })
	end
	return out
end

return Lay
