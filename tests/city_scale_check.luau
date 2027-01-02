--[[
	THE BIG CITY (server/HunterLive/Map.luau, Npcs.luau, CityLife.luau; client/CityHud.luau), built
	on @lune/roblox instances: its size and its part budget, every district with its Gate sites,
	the walking graph (connected, every point on the ground, none inside a building), buildings
	that don't overlap each other or the roads, the street grid cars drive (connected), everything
	anchored, the landmarks, the streaming settings in the project files; then the city's life:
	the clock, night lights, the weather, traffic that stops at red lights, and the district banner.
		lune run tests/city_scale_check
		lune run tests/city_scale_check -- census     (the parts by kind, most first)
]]
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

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

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))
local rsReal = I.new("Folder")
rsReal.Name = "ReplicatedStorage"
local playerGui = I.new("PlayerGui")
local localPlayer = I.new("Folder")
playerGui.Parent = localPlayer
local players = { GetPlayers = function()
	return {}
end, LocalPlayer = localPlayer }
local lighting = I.new("Lighting")
Loader.globals = {
	RaycastParams = { new = function()
		return {}
	end },
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = require("./cframe"), Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = print,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function()
				return nil
			end }
		elseif name == "Players" then
			return players
		elseif name == "Lighting" then
			return lighting
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local Map = Loader.require(server.HunterLive.Map)

local failures = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if not ok and detail ~= nil and tostring(detail) ~= "" then ": " .. tostring(detail) else ""))
	if not ok then
		failures += 1
	end
end
local function list(t: { any }, n: number?): string
	local out = {}
	for i, v in t do
		if i > (n or 6) then
			table.insert(out, string.format("(+%d more)", #t - (n or 6)))
			break
		end
		table.insert(out, tostring(v))
	end
	return table.concat(out, "; ")
end

-- (in Roblox, setting Position moves the CFrame; @lune/roblox keeps them apart)
local function settle(root)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			local cf = d.CFrame
			local ok, pos = pcall(function()
				return d.Position
			end)
			if ok and pos.Magnitude > 1e-6 and cf.Position.Magnitude < 1e-6 then
				d.CFrame = CF.new(pos) * (cf - cf.Position)
			end
		end
	end
end

local t0 = os.clock()
local root = I.new("Folder")
local okBuild, city = pcall(Map.build, root)
check(okBuild, "the city builds", city)
if not okBuild then
	process.exit(1)
end
settle(city)
local built = os.clock() - t0
local parts, byName = 0, {}
local allParts = {}
for _, d in city:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
		byName[d.Name] = (byName[d.Name] or 0) + 1
		table.insert(allParts, d)
	end
end
print(string.format("        %d parts (built in %.1fs), %d Gate sites, %d waypoints, %d shelters, %d buildings, %d signals, %d night lights", parts, built, #Map.sites, #Map.waypoints, #Map.shelters, #Map.buildings, #Map.signals, #Map.lights))
if table.find(process.args, "census") then
	local names = {}
	for n, c in byName do
		table.insert(names, { n, c })
	end
	table.sort(names, function(a, b)
		return a[2] > b[2]
	end)
	for _, e in names do
		print(string.format("  %-20s %6d", e[1], e[2]))
	end
end

-- ── size and budget ────────────────────────────────────────────────────────────
print("size")
local area = Map.EXTENT * Map.EXTENT
local oldArea = Map.OLD_EXTENT * Map.OLD_EXTENT
check(Map.EXTENT >= 2000 and Map.EXTENT <= 2800, string.format("the city is %d studs across (2,000 to 2,800)", Map.EXTENT))
check(area >= oldArea * 10, string.format("%.1fx the old city's area", area / oldArea))
-- (the city that streams round you, and each far place on its own: nobody is in two at once)
do
	local far, core = {}, 0
	for _, p in allParts do
		local cf = p.CFrame.Position
		local place = nil
		if math.abs(cf.X) > 2300 or math.abs(cf.Z) > 2300 then
			for _, c in Map.routes do
				if math.abs(cf.X - c.center.X) < 1000 and math.abs(cf.Z - c.center.Z) < 1000 then
					place = c.id
				end
			end
			place = place or "open sea"
		end
		if place then
			far[place] = (far[place] or 0) + 1
		else
			core += 1
		end
	end
	check(core <= 36500, string.format("the part budget: %d parts in the city and its mountains (36,500 at most: 583 of them one block in each building, for the view from far off)", core))
	local over, most, isles = {}, 0, 0
	for place, n in far do
		if place == "Jeju" or place == "Saltwind" or place == "open sea" then
			-- (the islands have a budget of their own)
			isles += n
			continue
		end
		most = math.max(most, n)
		if n > 3200 then
			table.insert(over, place .. " " .. n)
		end
	end
	check(#over == 0, string.format("each far city is 3,200 parts or less (the biggest %d)", most), list(over))
	check(parts - isles <= 46000, string.format("%d parts altogether, the islands aside (46,000 at most: the server holds them all)", parts - isles))
	local always, dear, clearOnes = 0, 0, 0
	-- (plain blocks with no shadow, no mesh and mostly no light: what makes far off look whole. The
	-- mountains and the sea, the ground, and one block a building)
	local most2 = { Mountains = 1500, OpenSea = 120, Ground = 420, RiverGround = 60, FarCity = 900 }
	for name, top in most2 do
		local m = city:FindFirstChild(name, true)
		local n = if m then #m:GetDescendants() elseif name == "OpenSea" then 0 else 9999 -- (the sea is only built while an island is open)
		always += n
		for _, p in if m then m:GetDescendants() else {} do
			if p:IsA("BasePart") then
				dear += if p.CastShadow then 1 else 0
				clearOnes += if p.Transparency > 0 and p.Transparency < 1 then 1 else 0
				dear += if p:FindFirstChildWhichIsA("Light") or p:IsA("MeshPart") then 1 else 0
			end
		end
		if n > top then
			table.insert(over, name .. " " .. n)
		end
	end
	check(#over == 0 and always <= 2900, string.format("what every client always has round the landmarks is %d plain parts (2,900 at most)", always), list(over))
	check(dear <= 20 and clearOnes <= 12, string.format("and they are cheap: %d triangles, %d that cast a shadow, light up or carry a mesh, %d see-through", always * 12, dear, clearOnes))
end
local tooBig = {}
for _, p in allParts do
	if p.Size.X > 2048 or p.Size.Y > 2048 or p.Size.Z > 2048 then
		table.insert(tooBig, p.Name)
	end
end
check(#tooBig == 0, "no part is longer than Roblox allows (2,048 studs)", list(tooBig))
local loose = {}
for _, p in allParts do
	if not p.Anchored then
		table.insert(loose, p:GetFullName())
	end
end
check(#loose == 0, "everything is anchored", list(loose))

-- ── a spatial index of the solid parts (what a body can't walk through, what it stands on) ──
local CELL = 32
local solids: { [string]: { any } } = {}
local function cellKey(x: number, z: number): string
	return math.floor(x / CELL) .. "," .. math.floor(z / CELL)
end
for _, p in allParts do
	if p.CanCollide and p.Transparency < 1 then
		local h = p.Size / 2
		local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local w = p.CFrame * V3.new(sx * h.X, sy * h.Y, sz * h.Z)
					lo, hi = lo:Min(w), hi:Max(w)
				end
			end
		end
		local entry = { part = p, cf = p.CFrame, half = h, lo = lo, hi = hi }
		for cx = math.floor(lo.X / CELL), math.floor(hi.X / CELL) do
			for cz = math.floor(lo.Z / CELL), math.floor(hi.Z / CELL) do
				local k = cx .. "," .. cz
				local b = solids[k]
				if not b then
					b = {}
					solids[k] = b
				end
				table.insert(b, entry)
			end
		end
	end
end
-- the part a point stands on (its top a little below the point), and whether a point is inside one
local function groundUnder(at: V3): any
	for _, e in solids[cellKey(at.X, at.Z)] or {} do
		local l = e.cf:PointToObjectSpace(at)
		if math.abs(l.X) <= e.half.X + 0.05 and math.abs(l.Z) <= e.half.Z + 0.05 then
			local above = l.Y - e.half.Y
			if above >= -0.05 and above <= 1.5 then
				return e.part
			end
		end
	end
	return nil
end
local function insideSolid(at: V3): any
	for _, e in solids[cellKey(at.X, at.Z)] or {} do
		local l = e.cf:PointToObjectSpace(at)
		if math.abs(l.X) < e.half.X - 0.05 and math.abs(l.Y) < e.half.Y - 0.05 and math.abs(l.Z) < e.half.Z - 0.05 then
			return e.part
		end
	end
	return nil
end

-- ── the districts and their Gate sites ─────────────────────────────────────────
print("districts")
local WANT = { "downtown", "guild", "hillside", "market", "harbor", "river", "southbank", "park", "newtown" }
local byId = {}
for _, d in Map.districts do
	byId[d.id] = d
end
local missingD = {}
for _, id in WANT do
	local d = byId[id]
	if not (d and type(d.name) == "string" and typeof(d.center) == "Vector3" and typeof(d.size) == "Vector3" and d.size.X > 100 and d.size.Z > 100) then
		table.insert(missingD, id)
	end
end
check(#missingD == 0, string.format("all %d districts are there, each with a name, a center and a size", #WANT), list(missingD))
-- the districts tile the city: every block is in exactly one
local tiles, gaps = 0, {}
for i = 0, Map.N - 1 do
	for j = 0, Map.N - 1 do
		local c = Map.blockCenter(i, j)
		local n = 0
		for _, d in Map.districts do
			if math.abs(c.X - d.center.X) <= d.size.X / 2 and math.abs(c.Z - d.center.Z) <= d.size.Z / 2 then
				n += 1
			end
		end
		if n == 1 then
			tiles += 1
		else
			table.insert(gaps, i .. "," .. j .. " in " .. n)
		end
	end
end
check(#gaps == 0, string.format("every one of the %d blocks is in exactly one district", tiles), list(gaps))
-- the engine knows every kind of place a site is
local okSpec, Spec = pcall(Loader.require, shared.Games.BitLeveling.Spec)
local places = {}
if okSpec and type(Spec) == "table" then
	local function find(t: any, depth: number)
		if type(t) ~= "table" or depth > 6 then
			return
		end
		if type(t.places) == "table" and t.places.street and type(t.places.street) == "table" and t.places.street.name then
			places = t.places
			return
		end
		for _, v in t do
			find(v, depth + 1)
		end
	end
	find(Spec, 0)
end
local perDistrict, badSite, ids = {}, {}, {}
for _, s in Map.sites do
	perDistrict[s.district] = (perDistrict[s.district] or 0) + 1
	local d = Map.districtAt(s.pos)
	if not (type(s.id) == "string" and typeof(s.pos) == "Vector3" and type(s.label) == "string" and #s.label > 3) then
		table.insert(badSite, tostring(s.id) .. " is missing a field")
	elseif not places[s.kind] then
		table.insert(badSite, s.id .. ": the engine has no place '" .. tostring(s.kind) .. "'")
	elseif not d or d.id ~= s.district then
		table.insert(badSite, s.id .. " says " .. s.district .. " but stands in " .. (d and d.id or "nowhere"))
	elseif ids[s.id] then
		table.insert(badSite, s.id .. " twice")
	end
	ids[s.id] = true
end
check(next(places) ~= nil, "the engine's kinds of place are found (Games/BitLeveling/Spec)")
check(#badSite == 0, string.format("all %d Gate sites have the old shape plus their district, a kind the engine knows, and stand in it", #Map.sites), list(badSite))
local thin = {}
for _, id in WANT do
	if (perDistrict[id] or 0) < 2 then
		table.insert(thin, id .. " " .. tostring(perDistrict[id] or 0))
	end
end
check(#thin == 0, "every district has Gate sites of its own (two or more)", list(thin))
local kinds = {}
for _, s in Map.sites do
	kinds[s.kind] = true
end
check(kinds.plaza and kinds.street and kinds.park and kinds.parking and kinds.industrial and kinds.station and kinds.riverside and kinds.residential and kinds.construction, "Gate sites cover every kind of city place the engine knows")
local inDistrict = Map.sitesIn("market")
check(#inDistrict == perDistrict.market and #Map.waypointsIn("downtown") > 100, "Map.sitesIn and Map.waypointsIn answer by district")
local picked = Map.pickSite(0.99)
check(picked ~= nil and (table.find(Map.sites, picked) ~= nil or (picked.spot ~= nil and typeof(picked.pos) == "Vector3")), "Map.pickSite picks a site, or open ground the map finds (near nobody: anywhere; tests/pacing_check has the rest)")

-- ── landmarks and streaming models ─────────────────────────────────────────────
print("landmarks")
local LANDMARKS = { "tv_tower", "tv_tower_top", "hq", "hq_entrance", "plaza", "news_screen", "grand_bridge", "west_bridge", "east_bridge", "expressway_junction", "market_gate", "harbor_cranes", "school", "new_town_site", "pond" }
local noMark = {}
for _, n in LANDMARKS do
	local p = Map.marks[n]
	if typeof(p) ~= "Vector3" or math.abs(p.X) > Map.WALL or math.abs(p.Z) > Map.WALL then
		table.insert(noMark, n)
	end
end
local guilds, subways = 0, 0
for n in Map.marks do
	if string.sub(n, 1, 6) == "guild_" then
		guilds += 1
	elseif string.sub(n, 1, 7) == "subway_" then
		subways += 1
	end
end
check(#noMark == 0, string.format("the landmarks to point cameras at (Map.marks) are there, inside the city (%d)", #LANDMARKS), list(noMark))
-- Map.landmarks: open ground by each landmark, named to read in a headline (server/HunterLive/
-- Events raises world bosses there and names the place: "rising at the TV tower")
local named, badGround = 0, {}
for name, p in Map.landmarks do
	named += 1
	if type(name) ~= "string" or string.sub(name, 1, 4) ~= "the " or string.find(name, "_", 1, true) then
		table.insert(badGround, tostring(name) .. ": not a name to read")
	elseif typeof(p) ~= "Vector3" or math.abs(p.X) > Map.HALF or math.abs(p.Z) > Map.HALF then
		table.insert(badGround, name .. ": not in the city")
	elseif not groundUnder(p) then
		table.insert(badGround, name .. ": not on the ground " .. tostring(p))
	elseif insideSolid(p + V3.new(0, 2.5, 0)) then
		table.insert(badGround, name .. ": inside " .. insideSolid(p + V3.new(0, 2.5, 0)):GetFullName())
	end
end
if table.find(process.args, "census") then
	local names = {}
	for name, p in Map.landmarks do
		local d = Map.districtAt(p)
		table.insert(names, string.format("    %-34s %-10s %s", name, d and d.id or "?", tostring(p)))
	end
	table.sort(names)
	print(table.concat(names, "\n"))
end
check(named >= 15 and #badGround == 0,string.format("%d landmarks by name, each on open ground a world boss can rise from", named), list(badGround))
local landmarkDistricts = {}
for _, p in Map.landmarks do
	local d = Map.districtAt(p)
	if d then
		landmarkDistricts[d.id] = true
	end
end
local noLandmark = {}
for _, id in WANT do
	if not landmarkDistricts[id] then
		table.insert(noLandmark, id)
	end
end
check(#noLandmark == 0, "every district has a landmark", list(noLandmark))
local noCentre = {}
for _, d in Map.districts do
	if not (typeof(d.centre) == "Vector3" and d.centre == d.center and type(d.name) == "string") then
		table.insert(noCentre, d.id)
	end
end
check(#noCentre == 0, "each district gives its name, its center (center and center) and its size", list(noCentre))
check(guilds == #Map.GUILDS and guilds >= 5 and subways >= 4, string.format("%d guild towers and %d subway entrances are landmarks", guilds, subways))
local guildNames = {}
for _, g in Map.GUILDS do
	table.insert(guildNames, string.lower(g.name))
end
local CANON_GUILDS = { "hunters", "white tiger", "fiend", "ahjin", "knights", "reaper", "scavenger", "fame", "yoo jinho", "choi jong-in" }
local canonHit = {}
for _, n in guildNames do
	for _, c in CANON_GUILDS do
		if string.find(n, c, 1, true) then
			table.insert(canonHit, n)
		end
	end
end
check(#canonHit == 0, "the guilds are the game's own, none from canon: " .. table.concat(guildNames, ", "), list(canonHit))
local persistentWant = { "AssociationHQ", "TVTower", "GrandBridge", "Mountains", "HillsidePagoda", "HarborLighthouse", "SouthClock" }
for _, g in Map.GUILDS do
	table.insert(persistentWant, "GuildTower_" .. g.id)
end
local notKept = {}
for _, name in persistentWant do
	local m = city:FindFirstChild(name, true)
	if not (m and m:IsA("Model") and m.ModelStreamingMode == roblox.Enum.ModelStreamingMode.Persistent) then
		table.insert(notKept, name)
	end
end
check(#notKept == 0, string.format("the landmarks every client always has are Persistent models (%d)", #persistentWant), list(notKept))
check(Map.screen ~= nil and Map.screen:IsA("TextLabel"), "the plaza has its news screen")
check(#Map.spawns >= 2, "players spawn downtown, by the HQ and on the plaza")
local spawnDistrict = Map.districtAt(Map.spawns[1])
check(spawnDistrict and spawnDistrict.id == "downtown", "the first spawn is downtown")

-- ── buildings ───────────────────────────────────────────────────────────────────
print("buildings")
local overlaps, offBlock = {}, {}
local bcell: { [string]: { any } } = {}
for _, b in Map.buildings do
	local lo = V3.new(b.center.X - b.w / 2, 0, b.center.Z - b.d / 2)
	local hi = V3.new(b.center.X + b.w / 2, 0, b.center.Z + b.d / 2)
	b.lo, b.hi = lo, hi
	-- inside its block's sidewalk (never on a road, never in the river)
	local i, j = Map.cellAt(b.center)
	local c = Map.blockCenter(i, j)
	local edge = Map.BLOCK / 2 - 0.5
	if lo.X < c.X - edge or hi.X > c.X + edge or lo.Z < c.Z - edge or hi.Z > c.Z + edge or Map.kindOf(i, j) == "river" then
		table.insert(offBlock, b.model.Name .. " at " .. i .. "," .. j)
	end
	for cx = math.floor(lo.X / CELL), math.floor(hi.X / CELL) do
		for cz = math.floor(lo.Z / CELL), math.floor(hi.Z / CELL) do
			local k = cx .. "," .. cz
			for _, o in bcell[k] or {} do
				if lo.X < o.hi.X - 0.01 and hi.X > o.lo.X + 0.01 and lo.Z < o.hi.Z - 0.01 and hi.Z > o.lo.Z + 0.01 and not table.find(overlaps, o.model.Name) then
					table.insert(overlaps, b.model.Name .. " / " .. o.model.Name)
				end
			end
			bcell[k] = bcell[k] or {}
			table.insert(bcell[k], b)
		end
	end
end
check(#offBlock == 0, string.format("all %d buildings stand inside their block, off the roads and out of the river", #Map.buildings), list(offBlock))
check(#overlaps == 0, "no two buildings overlap", list(overlaps))
local tallest = 0
for _, b in Map.buildings do
	tallest = math.max(tallest, b.h)
end
check(tallest >= 250 and (Map.marks.tv_tower_top.Y >= 290), string.format("a skyline: towers up to %d studs, the TV tower's deck at %d", tallest, Map.marks.tv_tower_top.Y))

-- ── the street grid ────────────────────────────────────────────────────────────
print("roads")
local nodes = Map.roads.nodes
local start, count = nil, 0
for k, n in nodes do
	count += 1
	start = start or k
	for to, dir in n.links do
		local m = nodes[to]
		if not (m and m.links[k] and (m.pos - n.pos).Unit:Dot(dir) > 0.99) then
			check(false, "road link " .. k .. " -> " .. to .. " is two-way and points the right way")
		end
	end
end
local seen, queue = { [start] = true }, { start }
while #queue > 0 do
	local k = table.remove(queue)
	for to in nodes[k].links do
		if not seen[to] then
			seen[to] = true
			table.insert(queue, to)
		end
	end
end
local reached = 0
for _ in seen do
	reached += 1
end
check(reached == count and count > 250, string.format("the street grid is one network: %d of %d crossings reached", reached, count))
local bridges = 0
for _, k in Map.BRIDGES do
	local a, b = nodes[k .. "_" .. Map.RIVER.j0], nodes[k .. "_" .. (Map.RIVER.j1 + 1)]
	if a and b then
		bridges += 1
	end
end
check(bridges == 3 and #Map.BRIDGES == 3, "three bridges carry the streets over the river")
local signalled = 0
for _, n in nodes do
	if n.signal then
		signalled += 1
	end
end
check(signalled > 60 and #Map.signals == signalled * 2, string.format("%d crossings have signals (two each)", signalled))
check(#Map.highways >= 2 and #Map.highways[1].points >= 2, "the expressway has lanes for its cars")

-- ── where people walk ───────────────────────────────────────────────────────────
print("walking")
local W, Lk = Map.waypoints, Map.links
check(#W > 1500 and #Lk == #W and #Map.wpDistrict == #W, string.format("%d waypoints, each with its links and its district", #W))
local wseen, wq = { [1] = true }, { 1 }
while #wq > 0 do
	local a = table.remove(wq)
	for _, b in Lk[a] do
		if not wseen[b] then
			wseen[b] = true
			table.insert(wq, b)
		end
	end
end
local wreached = 0
for _ in wseen do
	wreached += 1
end
check(wreached == #W, string.format("the walking graph is one piece: %d of %d waypoints reached", wreached, #W))
local floating, buried = {}, {}
for i, p in W do
	if not groundUnder(p) then
		table.insert(floating, i .. " " .. tostring(p))
	end
	local hit = insideSolid(p + V3.new(0, 2.5, 0))
	if hit then
		table.insert(buried, i .. " in " .. hit:GetFullName())
	end
end
check(#floating == 0, "every waypoint is on the ground (a sidewalk, a slab, the walk, a bridge, a stair)", list(floating))
check(#buried == 0, "no waypoint is inside something solid", list(buried))
local blocked, links = {}, 0
for a, around in Lk do
	for _, b in around do
		if a < b then
			links += 1
			local pa, pb = W[a], W[b]
			local len = (pb - pa).Magnitude
			local steps = math.max(1, math.ceil(len / 2))
			for s = 1, steps - 1 do
				local at = pa:Lerp(pb, s / steps) + V3.new(0, 2.5, 0)
				local hit = insideSolid(at)
				if hit then
					table.insert(blocked, a .. "-" .. b .. " through " .. hit:GetFullName())
					break
				end
			end
		end
	end
end
check(#blocked == 0, string.format("no walk between waypoints runs through anything solid (%d links)", links), list(blocked))
local districtsWalked = {}
for _, id in Map.wpDistrict do
	districtsWalked[id] = true
end
local unwalked = {}
for _, id in WANT do
	if not districtsWalked[id] then
		table.insert(unwalked, id)
	end
end
check(#unwalked == 0, "the walking graph goes through every district", list(unwalked))

-- ── streaming ──────────────────────────────────────────────────────────────────
print("streaming")
local function streamingOf(path: string): any
	local ok, tree = pcall(function()
		return serde.decode("json", fs.readFile(path)).tree
	end)
	local ws = ok and tree and tree.Workspace
	return ws and ws["$properties"]
end
local props = streamingOf("games/BitLeveling.project.json")
check(props and props.StreamingEnabled == true and type(props.StreamingTargetRadius) == "number" and type(props.StreamingMinRadius) == "number" and props.StreamingMinRadius < props.StreamingTargetRadius, "games/BitLeveling.project.json turns streaming on, with a target and a minimum radius")
local others = {}
for _, file in fs.readDir("games") do
	local okTree, tree = pcall(function()
		return serde.decode("json", fs.readFile("games/" .. file)).tree
	end)
	-- (a game's place, with a world in it: not a kit, the plugin, or Films.project.json, a bare floor to watch two films on)
	if string.find(file, "%.project%.json$") and okTree and tree and tree["$className"] == "DataModel" and string.find(fs.readFile("games/" .. file), "src/shared", 1, true) then
		local p = streamingOf("games/" .. file)
		if not (p and p.StreamingEnabled == true) then
			table.insert(others, file)
		end
	end
end
check(#others == 0, "every game's place file streams", list(others))
local template = fs.readFile("tools/newgame.luau")
check(string.find(template, '"StreamingEnabled": true', 1, true) ~= nil and string.find(template, "StreamingTargetRadius", 1, true) ~= nil, "tools/newgame.luau's place template streams too (build_game.sh writes the project files from it)")
-- where the server moves a character far (into a dungeon, the sparring hall, back), it asks for
-- the world there first
local farMoves = {}
for _, f in { "src/server/HunterLive/Dungeon.luau", "src/server/HunterLive/Arena.luau" } do
	local src = fs.readFile(f)
	local _, n = string.gsub(src, "RequestStreamAroundAsync", "")
	if n < 2 then
		table.insert(farMoves, f .. " (" .. n .. ")")
	end
end
check(#farMoves == 0, "the dungeons and the sparring hall stream the world in before moving a character there and back", list(farMoves))

-- ── the city's life (server/HunterLive/CityLife) ───────────────────────────────
print("city life")
local CityLife = Loader.require(server.HunterLive.CityLife)
local Config = Loader.require(shared.Config)
local live = Config.hunterLive or {}
check(type(live.traffic) == "table" and type(live.cityLife) == "table" and (live.traffic.cars or 0) > 0, "Config.hunterLive has the traffic's budget and the city's day (both can be switched off)")
local rs = I.new("Folder")
local okStart, errStart = pcall(CityLife.start, root, Map, { traffic = { cars = 16, highway = 4, signalSeconds = 10 }, cityLife = { dayMinutes = 2, startClock = 11 } }, { loop = false, replicated = rs })
check(okStart, "the city's life starts", errStart)
local pub = rs:FindFirstChild("BitLevelingCity")
local pubDistricts = pub and pub:FindFirstChild("Districts")
local pubMarks = pub and pub:FindFirstChild("Landmarks")
check(pubDistricts and #pubDistricts:GetChildren() == #Map.districts + #Map.routes and pubMarks and pubMarks:GetAttribute("tv_tower") ~= nil and pub:GetAttribute("Clock") ~= nil, "it publishes the districts, the landmarks and the clock for the clients (ReplicatedStorage.BitLevelingCity)")
local function lit(): number
	local n = 0
	for _, l in Map.lights do
		if l.Enabled then
			n += 1
		end
	end
	return n
end
CityLife.setClock(12)
local noon = lit()
CityLife.setClock(22)
local night = lit()
check(noon == 0 and night == #Map.lights and #Map.lights > 400 and pub and pub:GetAttribute("Night") == true, string.format("the lights come on at night (%d of them) and go off by day", night))
CityLife.setClock(6)
for _ = 1, 30 do
	CityLife.step(1)
end
check(math.abs(CityLife.clock - 12) < 0.05 and noon == 0, string.format("the clock runs (a two-minute day: 30 s is six hours; it's %.2f)", CityLife.clock))
CityLife.setWeather("rain")
check(pub and pub:GetAttribute("Weather") == "rain", "the weather is published")
-- the signals: never green both ways at a crossing; each way turns green
local both, nsGreen, ewGreen = 0, 0, 0
local sample = nil
for _, n in Map.roads.nodes do
	if n.signal then
		sample = sample or n
		for t = 0, 40, 0.5 do
			local a, b = CityLife.green(n, "ns", t), CityLife.green(n, "ew", t)
			if a and b then
				both += 1
			end
			nsGreen += if a then 1 else 0
			ewGreen += if b then 1 else 0
		end
	end
end
check(both == 0 and nsGreen > 0 and ewGreen > 0, "a crossing's lights are never green both ways, and each way gets its turn")
local lensBefore = {}
for i, s in Map.signals do
	lensBefore[i] = s.green
end
-- (somebody stands in the middle of the city: where nobody is, they don't, and have by the time anybody comes)
local nobody = players.GetPlayers
do
	local eye = I.new("Model")
	local root = I.new("Part")
	root.Name, root.CFrame, root.Parent = "HumanoidRootPart", roblox.CFrame.new(0, 3, 0), eye
	players.GetPlayers = function()
		return { { Character = eye } }
	end
end
for _ = 1, 40 do
	CityLife.step(0.25)
end
players.GetPlayers = nobody
local turned = 0
for i, s in Map.signals do
	if s.green ~= lensBefore[i] then
		turned += 1
	end
end
check(turned > 20, string.format("the signals change as the lights do (%d turned in ten seconds)", turned))
-- the traffic
check(#CityLife.cars == 16 and #CityLife.highway == 4, "the traffic is the budget Config asks for (16 cars and 4 on the expressway here)")
local from = {}
for i, c in CityLife.cars do
	from[i] = c.root.CFrame.Position
end
local highFrom = CityLife.highway[1] and CityLife.highway[1].root.CFrame.Position
for _ = 1, 400 do
	CityLife.step(0.25)
end
local moved, crossed, lanes, doubled = 0, 0, {}, 0
for i, c in CityLife.cars do
	if (c.root.CFrame.Position - from[i]).Magnitude > 30 then
		moved += 1
	end
	crossed += c.crossed or 0
	if lanes[c.lane] then
		doubled += 1
	end
	lanes[c.lane] = true
end
check(moved >= 12 and crossed >= 16, string.format("cars drive the streets (%d of 16 moved, %d crossings taken)", moved, crossed))
check(doubled == 0, "never two cars in one lane of a block")
local _ = highFrom
check((CityLife.highway[1].legs or 0) >= 2, string.format("cars run the expressway, end to end and round again (%d legs)", CityLife.highway[1].legs or 0))
local offRoad = {}
for _, c in CityLife.cars do
	local p = c.root.CFrame.Position
	local a, b = Map.roads.nodes[c.from], Map.roads.nodes[c.at]
	if a and b then
		-- (on the segment between its two crossings, in its lane)
		local ab = b.pos - a.pos
		local t = math.clamp((p - a.pos):Dot(ab) / ab:Dot(ab), -0.2, 1.2)
		local off = (p - (a.pos + ab * t))
		if math.abs(off.Magnitude - Map.LANE) > 1.5 or math.abs(p.Y) > 0.5 then
			table.insert(offRoad, c.from .. ">" .. c.at .. " " .. tostring(p))
		end
	end
end
check(#offRoad == 0, "every car is in its lane on its street", list(offRoad))
-- a car at a red light waits; on the green it goes
do
	local car = CityLife.cars[1]
	for _, c in CityLife.cars do
		if c ~= car then
			c.untilT = math.huge
		end
	end
	local node, into = nil, nil
	for _, n in Map.roads.nodes do
		if n.signal and n.degree == 4 then
			for to, dir in n.links do
				local entry = to .. ">" .. n.key
				node, into = n, -dir
				local _ = entry
				break
			end
		end
		if node then
			break
		end
	end
	car.at, car.dir, car.state, car.untilT = node.key, into, "wait", 0
	local axis = if math.abs(into.X) > 0.5 then "ew" else "ns"
	while CityLife.green(node, axis, CityLife.t + 0.05) do
		CityLife.t += 0.5
	end
	local waited = true
	for _ = 1, 3 do
		CityLife.step(0.05)
		if car.state ~= "wait" then
			waited = false
		end
		if CityLife.green(node, axis) then
			break
		end
	end
	local went = false
	for _ = 1, 200 do
		CityLife.step(0.1)
		if car.state ~= "wait" then
			went = CityLife.green(node, axis) or car.state == "drive"
			break
		end
	end
	check(waited and went, "a car waits at a red light and goes on the green")
	-- a civilian on the crossing (not a player): the car waits on the green too, and goes once
	-- they're across
	local corner = node.pos + V3.new(Map.ROAD / 2 + 3, 0, 0)
	CityLife.walkers = function()
		return { corner }
	end
	car.at, car.dir, car.state, car.untilT = node.key, into, "wait", 0
	while not CityLife.green(node, axis, CityLife.t + 0.05) do
		CityLife.t += 0.5
	end
	local held = true
	for _ = 1, 10 do
		CityLife.step(0.05)
		if car.state ~= "wait" then
			held = false
		end
	end
	local walkerOn = CityLife.peopleOn(node)
	CityLife.walkers = function()
		return { node.pos + V3.new(Map.ROAD / 2 + 22, 0, Map.ROAD / 2 + 22) }
	end
	local goes = false
	for _ = 1, 200 do
		CityLife.step(0.1)
		if car.state ~= "wait" then
			goes = true
			break
		end
	end
	check(walkerOn and held and goes, "a car waits on the green for a civilian on the crossing, and goes when they're across")
	CityLife.walkers = nil
end
CityLife.stop()

-- ── the people (server/HunterLive/Npcs) ─────────────────────────────────────────
print("civilians")
local Npcs = Loader.require(server.HunterLive.Npcs)
Npcs.init(root)
-- (no PivotTo offline: a rig is posed part by part)
local R6Rig = Loader.require(shared.Hunter.R6Rig)
R6Rig.pose = function(model, cf)
	local r = model:FindFirstChild("HumanoidRootPart")
	local from = r and r.CFrame or CF.new()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * from:ToObjectSpace(d.CFrame)
		end
	end
end
local wanted = live.civilians or 0
check(wanted >= 48 and wanted <= Npcs.MAX_CIVILIANS, string.format("civilians scale with the city: %d (at most %d)", wanted, Npcs.MAX_CIVILIANS))
local okCiv, errCiv = pcall(Npcs.spawnCivilians, 500, Map.waypoints)
check(okCiv and #Npcs.civilians == Npcs.MAX_CIVILIANS, string.format("however many are asked for, there are never more than %d (%d)", Npcs.MAX_CIVILIANS, #Npcs.civilians), errCiv)
local busy, busyShare = 0, 0
for _, c in Npcs.civilians do
	local id = Map.wpDistrict[c.wp]
	if id == "downtown" or id == "market" then
		busy += 1
	end
end
for _, id in Map.wpDistrict do
	if id == "downtown" or id == "market" then
		busyShare += 1
	end
end
check(busy / #Npcs.civilians > busyShare / #Map.waypoints, string.format("more people start where the city is busy (%d%% downtown and in the market, which hold %d%% of the walks)", math.floor(busy / #Npcs.civilians * 100), math.floor(busyShare / #Map.waypoints * 100)))
local strays = 0
for _, c in Npcs.civilians do
	for _ = 1, 5 do
		local nxt = Npcs.nextWaypoint(c, Map.waypoints, Map.links)
		if not table.find(Map.links[c.wp], nxt) then
			strays += 1
		end
		c.prevWp, c.wp = c.wp, nxt
	end
end
check(strays == 0, "a walking civilian goes on to a neighboring point of the walking graph")
local danger = Map.marks.plaza
local refuge = Npcs.refugeFrom(Map.waypoints, danger + V3.new(20, 0, 0), danger)
check(refuge and (refuge - danger).Magnitude > 110 and (refuge - danger).Magnitude < 400, "people run from a Gate down the streets, well away from it")
local unstreamed = 0
for _, c in Npcs.civilians do
	if c.model.ModelStreamingMode ~= roblox.Enum.ModelStreamingMode.Atomic then
		unstreamed += 1
	end
end
check(unstreamed == 0, "every rig streams to the clients whole (Atomic)")

-- ── the district banner and the sky (client/CityHud) ────────────────────────────
print("district banner")
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local okHud, CityHud = pcall(Loader.require, client.CityHud)
check(okHud, "client/CityHud loads", CityHud)
if okHud then
	local dlist = CityHud.read(pub)
	check(#dlist == #Map.districts + #Map.routes, "it reads the districts the server published")
	local wrong = {}
	for name, want in { plaza = "downtown", tv_tower = "park", grand_bridge = "river", market_gate = "market", school = "southbank", new_town_site = "newtown", guild_skyforge = "guild" } do
		local d = CityHud.districtAt(dlist, Map.marks[name])
		if not d or d.id ~= want then
			table.insert(wrong, name .. " -> " .. (d and d.id or "nothing"))
		end
	end
	check(#wrong == 0, "it knows which district a point is in", list(wrong))
	-- (waits pass at once in here, so the card has come and gone when banner returns: catch it as it's drawn)
	local Notices = Loader.require(client.Notices)
	local last: any = nil
	local draw = Notices.draw
	Notices.draw = function(n: any)
		last = n
		return nil
	end
	local okBanner, errBanner = pcall(CityHud.banner, "Downtown", "The plaza", Map.districts[1].color)
	Notices.draw = draw
	check(okBanner and last ~= nil and last.title == "DOWNTOWN" and last.level == "place", "a district is named in one small card (client/Notices)", errBanner)
	local Moods = Loader.require(shared.Hunter.WorldMoods)
	check(Moods.WEATHER.clear and Moods.WEATHER.rain and Moods.WEATHER.fog, "there is a sky for each weather (Hunter/WorldMoods)")
	local hook = fs.readFile("src/client/HunterLive.luau")
	check(string.find(hook, 'WaitForChild("CityHud")', 1, true) ~= nil, "client/HunterLive starts it")
	local gate = fs.readFile("src/client/GateVfx.luau")
	check(string.find(gate, "GateVfx.night", 1, true) ~= nil, "Gates glow brighter at night (client/GateVfx's night factor)")
end

if failures > 0 then
	print(string.format("\n%d check(s) failed.", failures))
	process.exit(1)
end
print("\nThe city is big, whole and walkable.")
