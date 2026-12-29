--[[
	THE EDGE OF THE SKY (BitLeveling, client). The city ends in mountains and the islands in the
	sea, and a flyer can go over both: over the ridge, down into the valley behind it, up onto any
	top. Only far behind that, over the last range, does the wind turn you round: out from there
	your outward speed fades to nothing and a breeze carries you home, stronger the
	further you are. There is no wall to hit.

		SkyEdge.turn(pos, velocity, speed) -> velocity     client/Movement, each frame of flight
		SkyEdge.push(pos, regions) -> Vector3?, number     (pure) which way is home, and how hard (0..1)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkyEdge = {}

-- studs past a place's edge where the wind starts, and where it has turned you: round the city it is
-- behind the far range (server/HunterLive/Mountains), round a small place behind its second hills
SkyEdge.FROM, SkyEdge.FULL = 1030, 1300
SkyEdge.SMALL_FROM, SkyEdge.SMALL_FULL = 440, 680
SkyEdge.SEA_FROM, SkyEdge.SEA_FULL = 110, 260 -- (Saltwind, Jeju: out over the open sea)
SkyEdge.TOLD = 12 -- seconds between two words about it

local regions: { any }? = nil
local told = -100

-- the places you can fly over: { center, half } (the city, then each far place)
local function read(): { any }?
	local folder = ReplicatedStorage:FindFirstChild("BitLevelingCity")
	local ds = folder and folder:FindFirstChild("Districts")
	if not folder or not ds then
		return nil
	end
	local half = (tonumber(folder:GetAttribute("Extent")) or 2554) / 2
	local list = { { center = Vector3.zero, half = Vector3.new(half, 0, half), from = SkyEdge.FROM, full = SkyEdge.FULL } }
	for _, c in ds:GetChildren() do
		local center, size = c:GetAttribute("Center"), c:GetAttribute("Size")
		if typeof(center) == "Vector3" and typeof(size) == "Vector3" and center.Magnitude > 3000 then
			-- (an island as big as the city's middle: all of it is flown over freely, and the wind waits just
			-- off its beaches. Past there nothing of the arc would find you)
			local big = size.X > 1200
			table.insert(list, { center = center, half = size / 2, from = if big then SkyEdge.SEA_FROM else nil, full = if big then SkyEdge.SEA_FULL else nil })
		end
	end
	return list
end

function SkyEdge.push(pos: Vector3, list: { any }): (Vector3?, number)
	-- (the place whose own wind you are least out in: between two of them you belong to that one)
	local best, bestU = nil, math.huge
	for _, r in list do
		local dx = math.max(0, math.abs(pos.X - r.center.X) - r.half.X)
		local dz = math.max(0, math.abs(pos.Z - r.center.Z) - r.half.Z)
		local from, full = r.from or SkyEdge.SMALL_FROM, r.full or SkyEdge.SMALL_FULL
		local u = (math.sqrt(dx * dx + dz * dz) - from) / (full - from)
		if u < bestU then
			best, bestU = r, u
		end
	end
	if not best or bestU <= 0 then
		return nil, 0
	end
	local home = Vector3.new(best.center.X - pos.X, 0, best.center.Z - pos.Z)
	return home.Unit, math.clamp(bestU, 0, 1)
end

-- (read again now and then: a place can join the map after the first flight)
local readAt = -100
function SkyEdge.places(): { any }?
	if not regions or os.clock() - readAt > 5 then
		readAt = os.clock()
		regions = read() or regions
	end
	return regions
end

function SkyEdge.turn(pos: Vector3, v: Vector3, speed: number): Vector3
	regions = SkyEdge.places()
	if not regions or pos.Y < -300 then
		return v
	end
	local home, k = SkyEdge.push(pos, regions)
	if not home then
		return v
	end
	local out = -v:Dot(home)
	if out > 0 then
		v += home * out * k
	end
	v += home * speed * 0.7 * k * k
	if k > 0.35 and os.clock() - told > SkyEdge.TOLD then
		told = os.clock()
		pcall(function()
			local city = pos.Magnitude < 3000 -- (over the hills round the city, or out at sea)
			require(script.Parent:FindFirstChild("CityHud") :: any).banner(if city then "The mountain wind" else "The sea wind", "It turns every flyer back toward land")
		end)
	end
	return v
end

return SkyEdge
