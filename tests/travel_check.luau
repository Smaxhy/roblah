--[[
	GETTING ROUND THE WALKED CITY: the taxi (server/HunterLive/Travel.luau) and the home's front
	door (Hunter/HomeLook), on the real city (server/HunterLive/Map.luau, built on
	@lune/roblox instances).
		lune run tests/travel_check
	  1. every taxi stop is in this city, on the ground, inside the city's wall, in the open
	     (nothing solid where you stand); the ones in a square or a park are sidewalk points
	  2. the home's front door is a South Bank street door; out of it you stand in the open on
	     the pavement in front of it, facing the road
	  3. hwTravel: the list (home only once you have one), a ride (where you stand after it), and
	     no ride when you aren't walking, in a Gate or a fight, or again too soon
	  4. a ride makes you faster in the city (Gear citySpeed): every ride is between 1x and 2x, and
	     a dearer ride is never slower than the cheapest
	Exit code 1 on any failure.
]]

local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local RandomStub = {}
RandomStub.__index = RandomStub
function RandomStub.new(seed)
	return setmetatable({ s = (seed or 1) % 2147483647 + 1 }, RandomStub)
end
function RandomStub:NextNumber(a, b)
	self.s = (self.s * 48271) % 2147483647
	local r = self.s / 2147483647
	return (a or 0) + r * ((b or 1) - (a or 0))
end
function RandomStub:NextInteger(a, b)
	return a + math.floor(self:NextNumber() * (b - a + 1))
end

process.env.LIFESIM_PACK = "BitLeveling"
local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local players = { GetPlayers = function()
	return {}
end, PlayerRemoving = { Connect = function() end } }
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = Vector3,
	CFrame = CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end }
		elseif name == "Players" then
			return players
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Map = Loader.require(server.HunterLive.Map)
local Travel = Loader.require(server.HunterLive.Travel)
local HomeLook = Loader.require(shared.Hunter.HomeLook)
local Gear = Loader.require(shared.Games.BitLeveling.Gear)

local failures = 0
local function check(ok: any, msg: string, detail: string?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail and detail ~= "" then ": " .. detail else ""))
	if not ok then
		failures += 1
	end
end

local root = I.new("Folder")
local okMap, city = pcall(Map.build, root)
check(okMap, "the city builds", if okMap then nil else tostring(city))
if not okMap then
	process.exit(1)
end
-- everything solid in the city, for "nothing solid where you stand"
local solids = {}
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") and d.CanCollide and d.Transparency < 1 then
		table.insert(solids, d)
	end
end
local function inTheOpen(p: Vector3): (boolean, string?)
	-- a Hunter is about 5 studs tall: the body's middle and head height must be clear
	for _, h in { 1.5, 3.5 } do
		local q = p + Vector3.new(0, h, 0)
		for _, part in solids do
			local l = part.CFrame:PointToObjectSpace(q)
			local half = part.Size / 2
			if math.abs(l.X) < half.X + 0.5 and math.abs(l.Y) < half.Y and math.abs(l.Z) < half.Z + 0.5 then
				return false, part:GetFullName()
			end
		end
	end
	return true, nil
end
-- (the test itself: where a shipping container stands is not in the open)
local box = city:FindFirstChild("Container", true)
check(#solids > 500 and box and not (inTheOpen(box.CFrame.Position - Vector3.new(0, 2, 0))), string.format("the open-ground test sees the city's %d solid parts", #solids))
local waypointSet = {}
for _, p in Map.waypoints do
	waypointSet[p] = true
end

print("1. the taxi's stops")
local stops = Travel.list(Map, nil)
check(#stops >= 8, string.format("%d stops in the city", #stops))
for _, st in stops do
	check(st.id ~= "home", st.id .. ": not home (no home yet)")
	local spot = Travel.spotFor(Map, Travel.byId[st.id], nil)
	check(spot ~= nil, st.id .. " is somewhere")
	if spot then
		-- (the ferries land on their islands: Map.destination says which)
		local far = Map.destination(spot)
		check((far ~= nil or math.abs(spot.X) < Map.WALL and math.abs(spot.Z) < Map.WALL) and spot.Y > -16 and spot.Y < 60, st.id .. ": in the city or on an island, on the ground", tostring(spot))
		local open, what = inTheOpen(spot)
		check(open, st.id .. ": in the open", what)
		if Travel.byId[st.id].snap or Travel.byId[st.id].district then
			check(waypointSet[spot] == true, st.id .. ": a sidewalk point")
		end
	end
end
local ids = {}
for _, st in stops do
	ids[st.id] = true
end
check(ids.hq and ids.market and ids.plaza, "the HQ, Market Street and the Plaza are stops")

print("2. the home's front door")
local lot = Map.lots and Map.lots.home_rooftop
check(lot ~= nil, "the first home has a lot")
local street = nil
if lot then
	local d = Map.districtAt(lot.at.Position)
	check(d and d.id == "southbank", "on the South Bank", d and d.id)
	for _, id in HomeLook.ORDER do
		local at = Map.lots[id] and Map.lots[id].at
		check(at ~= nil, id .. " has a lot")
		if at then
			local out = HomeLook.street(at, id)
			local open, what = inTheOpen(out.Position - Vector3.new(0, 3, 0))
			check(open, id .. ": out of the door you stand in the open", what)
		end
	end
	street = HomeLook.street(lot.at, "home_rooftop")
	local withHome = Travel.list(Map, street)
	check(withHome[1] and withHome[1].id == "gate" and withHome[2] and withHome[2].id == "home", "the nearest Gate first, then your home")
end

print("3. hwTravel")
local handlers = {}
local walking = {}
local busy = {}
local pivots = {}
local function fakePlayer(name: string): any
	local rootPart = { CFrame = CFrame.new(0, 3, 0), AssemblyLinearVelocity = Vector3.zero }
	local ch = { FindFirstChild = function(_, n)
		return if n == "HumanoidRootPart" then rootPart else nil
	end, PivotTo = function(_, cf)
		pivots[name] = cf
		rootPart.CFrame = cf
	end, SetAttribute = function() end }
	return { Name = name, Character = ch, RequestStreamAroundAsync = function() end }
end
local homeOf = {}
Travel.install({
	handlers = handlers, Map = Map, walking = walking,
	busy = function(p)
		return busy[p]
	end,
	home = function(p)
		return homeOf[p]
	end,
})
local a = fakePlayer("a")
local res = handlers.hwTravel(a, {}, { list = true })
check(res.ok and #res.stops == #stops and res.wait == 0, "the list, with no wait")
res = handlers.hwTravel(a, {}, { to = "plaza" })
check(not res.ok and string.find(res.error, "Walk"), "not walking: no ride", res.error)
walking[a] = {}
busy[a] = "Not in a Gate. Clear it or walk out first."
res = handlers.hwTravel(a, {}, { to = "plaza" })
check(not res.ok and res.error == busy[a], "in a Gate: no ride")
busy[a] = nil
res = handlers.hwTravel(a, {}, { to = "home" })
check(not res.ok and string.find(res.error, "home"), "no home: says where homes are sold", res.error)
res = handlers.hwTravel(a, {}, { to = "plaza" })
local want = Travel.spotFor(Map, Travel.byId.plaza, nil)
check(res.ok and pivots.a and want and (pivots.a.Position - (want + Vector3.new(0, 3.2, 0))).Magnitude < 0.01, "a ride: you stand at the stop", res.error)
res = handlers.hwTravel(a, {}, { to = "market" })
check(not res.ok and string.find(res.error, "seconds"), "and not again too soon", res.error)
local b = fakePlayer("b")
walking[b] = {}
homeOf[b] = street
if street then
	res = handlers.hwTravel(b, {}, { to = "home" })
	check(res.ok and pivots.b and (pivots.b.Position - street.Position).Magnitude < 0.5, "home: the street in front of your door", res.error)
	check(pivots.b and pivots.b.LookVector:Dot(street.LookVector) > 0.99, "facing the road")
end

print("4. rides")
local cheapest, last = nil, nil
local rides = {}
for _, g in Gear do
	if type(g) == "table" and g.slot == "ride" then
		table.insert(rides, g)
	end
end
table.sort(rides, function(x, y)
	return x.price < y.price
end)
check(#rides >= 5, string.format("%d rides in the shop", #rides))
for _, g in rides do
	check(type(g.citySpeed) == "number" and g.citySpeed > 1 and g.citySpeed <= 2, g.id .. ": faster round the city (" .. tostring(g.citySpeed) .. "x)")
	cheapest = cheapest or g
	check(g.citySpeed >= cheapest.citySpeed, g.id .. ": no slower than the cheapest")
	last = g
end
check(last and last.citySpeed >= 1.8, "the top ride is the fastest way round")

if failures > 0 then
	print(string.format("\n%d FAILED", failures))
	process.exit(1)
end
print("\nall held")
