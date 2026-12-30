--[[
	THE WAY OF THE SKY WHALE (BitLeveling, shared, pure): six wharves, once round in five minutes, for ever. Where it is
	comes from the server's clock alone, so the server and every client have it in the same place without a word between
	them; only its horn (Varo blows it) can bring it early: that is one number, `early`, which the server writes down.

		Path.at(t) -> CFrame, phase       t: seconds on the whale's own clock. The place is its foot, in the land's own
		                                  coordinates (Hunter/SkyLand); its face is -Z
		phase = { leg = 1..6, dock = "I01"?, left = seconds until it goes, or until it is at the next one, next = "I11" }
		Path.clock(now, early) -> t       the server's time and the horn's number
		Path.till(t, id) -> seconds       till it lies at that wharf (0: it does now)
		Path.SEATS                        where riders stand on its deck { x, y, z } (y: the deck itself)
]]
local Land = require(script.Parent:WaitForChild("SkyLand")) :: any
local Path = {}

local V = Vector3.new
local max, min, sin, sqrt, pi = math.max, math.min, math.sin, math.sqrt, math.pi

Path.LEG = 50 -- seconds from one wharf to the next, its stay included
Path.STAY = 17 -- seconds it lies there
Path.LOOP = Path.LEG * 6
Path.DECK = 24.37 -- (the deck over its foot)
Path.HALF = 12.5 -- (and how far the deck reaches to each side)
Path.WHARF = { s = 1.2, face = 5.245, front = 15 } -- (the kit's wharf: how big it is built, its boards over its foot, its front edge)
Path.SEATS = {}
for row = 1, 4 do
	for col = -1, 1 do
		table.insert(Path.SEATS, { col * 7.2, Path.DECK, -12 + (row - 1) * 7.6 })
	end
end

-- each leg: how high it climbs in the middle, how deep it sinks as it leaves and as it comes (away from the stones on both
-- sides of a wharf), how wide it swings. Found by trying: it never comes near an island or a road (tests/sky_check)
Path.WAYS = { { 460, 20, 50, 1.2 }, { 40, 50, 0, 1 }, { 40, 50, 20, 0.6 }, { 400, 34, 20, 0.6 }, { 160, 20, 70, 0.6 }, { 40, 0, 34, 0.6 } }
local docks: { any }? = nil
local function all(): { any }
	if docks then
		return docks
	end
	local list = {}
	for n, id in Land.ORDER do
		local I = Land.BY[Land.REGIONS[id].hub]
		local w = Land.wharf(I.id)
		local W = Path.WHARF
		local off = W.front * W.s + 1.5 + Path.HALF
		list[n] = {
			id = I.id, region = id, p = V(I.x + w.x + w.out.X * off, I.y + 0.35 - Path.DECK, I.z + w.z + w.out.Z * off),
			-- (it goes round the way the ranks go)
			dir = V(w.out.Z, 0, -w.out.X),
		}
	end
	docks = list
	for n, a in list do
		a.to = list[n % #list + 1]
		a.long = (a.to.p - a.p).Magnitude
		a.way = Path.WAYS[n]
	end
	return list
end
Path.docks = all

-- a place on a leg, s = 0..1
local function on(a: any, s: number): Vector3
	local b = a.to
	local W = a.way
	local k = a.long * W[4]
	local s2, s3 = s * s, s * s * s
	local p = a.p * (2 * s3 - 3 * s2 + 1) + a.dir * (k * (s3 - 2 * s2 + s)) + b.p * (3 * s2 - 2 * s3) + b.dir * (k * (s3 - s2))
	local e = max(0, sin(pi * max(0, min(1, (s - 0.05) / 0.9))))
	local dip = if s < 0.18 then sin(pi * s / 0.18) ^ 2 * W[2] elseif s > 0.82 then sin(pi * (1 - s) / 0.18) ^ 2 * W[3] else 0
	return V(p.X, a.p.Y + (b.p.Y - a.p.Y) * (s2 * (3 - 2 * s)) + W[1] * e ^ 1.3 - dip, p.Z)
end
Path.on = on
-- what of the land comes near it on this leg, or nil
function Path.clear(a: any): string?
	for i = 0, 100 do
		local p = on(a, i / 100)
		for _, I in Land.ISLANDS do
			local x, z = p.X - I.x, p.Z - I.z
			if sqrt(x * x + z * z) < I.r + 60 and p.Y < I.y + 45 and p.Y + 40 > I.y - I.high then
				-- (its own wharf it lies close to: there it has its fins folded)
				local own = (I.id == a.id and i < 16) or (I.id == a.to.id and i > 84)
				if -Land.within(I, x, z) < (if own then 21 else 50) then
					return I.id .. " " .. i
				end
			end
		end
		for _, R in Land.ROADS do
			for _, s in R.stones do
				if (s.p.X - p.X) ^ 2 + (s.p.Z - p.Z) ^ 2 < 46 ^ 2 and p.Y < s.p.Y + 14 and p.Y + 31 > s.p.Y - 12 then
					return "road " .. R.from .. R.to .. " " .. s.n .. " " .. i
				end
			end
		end
	end
	return nil
end

function Path.clock(now: number, early: number?): number
	return now + (tonumber(early) or 0)
end
local function ease(u: number): number
	return u * u * (3 - 2 * u)
end
local function facing(at: Vector3, look: Vector3): CFrame
	local back = -look.Unit
	local right = V(0, 1, 0):Cross(back).Unit
	return CFrame.fromMatrix(at, right, back:Cross(right), back)
end
function Path.at(t: number): (CFrame, any)
	local list = all()
	local q = t % Path.LOOP
	local n = min(6, math.floor(q / Path.LEG) + 1)
	local a = list[n]
	local u = q - (n - 1) * Path.LEG
	local bob = sin(t * 0.8) * 0.25
	if u < Path.STAY then
		return facing(a.p + V(0, bob * 0.6, 0), a.dir), { leg = n, dock = a.id, left = Path.STAY - u, next = a.to.id, s = 0, go = 0 }
	end
	local w = (u - Path.STAY) / (Path.LEG - Path.STAY)
	local s = ease(w)
	local p = on(a, s)
	local e = 0.004
	local f = on(a, min(1, s + e)) - on(a, max(0, s - e))
	local flat = V(f.X, 0, f.Z)
	-- (its nose goes up and down only half as steep as its way)
	local look = V(f.X, f.Y * 0.5, f.Z)
	local go = min(1, w * 6, (1 - w) * 6)
	look = a.dir:Lerp(look.Unit, min(1, w * 8)):Lerp(a.to.dir, max(0, 1 - (1 - w) * 8))
	-- (and it leans into its turns)
	local g0, g1 = on(a, max(0, s - 0.03)), on(a, min(1, s + 0.03))
	local v0, v1 = p - g0, g1 - p
	local turn = 0
	if v0.Magnitude > 0.1 and v1.Magnitude > 0.1 and flat.Magnitude > 0 then
		turn = v0.Unit:Cross(v1.Unit).Y
	end
	local at = p + V(0, bob * (1 + go), 0)
	return facing(at, look) * CFrame.Angles(0, 0, math.clamp(turn * 1.6, -0.2, 0.2) * go), { leg = n, left = Path.LEG - u, next = a.to.id, s = s, go = go }
end
function Path.till(t: number, id: string): number
	for n, a in all() do
		if a.id == id then
			local u = (t - (n - 1) * Path.LEG) % Path.LOOP
			return if u < Path.STAY then 0 else Path.LOOP - u
		end
	end
	return 1e9
end

return Path
