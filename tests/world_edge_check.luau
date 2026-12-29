--[[
	THE CLOSED EDGE, THE SIGNS, THE WAY (server/HunterLive Mountains, CityDetail, Wayfinding;
	client/SkyEdge). The owner: "surround the map with blocky mountains instead of an invisible map
	edge", "signs not properly made", "ways to get around town".
		lune run tests/world_edge_check

	  1. walking out of the city anywhere, at any height you can jump to, ends at something you can see
	  2. no invisible wall stands in open ground, and the mountains close the view all round
	  3. a flyer is turned back gently: never pushed inside the city, always home in the end
	  4. the islands: a reef where wading ends, open sea past it to the horizon
	  5. signs: none in another, none inside a wall, every one with words that fit its board
	  6. the Association's boards: a place each, outside the wall, clear of the door
	  7. the coloured lines: one to each place, along the walks, a post at every corner
	  8. each district has a landmark to steer by, and nothing stands on a walking line
	Exit code 1 on any failure.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3 = roblox.Vector3

local fails = 0
local function check(ok: any, msg: string, detail: any?)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil or tostring(detail) == "" then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end
local function first(t: { string }, n: number?): string
	return table.concat(t, "; ", 1, math.min(#t, n or 6)) .. (if #t > (n or 6) then string.format(" (and %d more)", #t - (n or 6)) else "")
end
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
local published = I.new("Folder")
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = V3, CFrame = require("./cframe"), Color3 = roblox.Color3,
	Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	task = { spawn = function(f, ...)
		f(...)
	end, delay = function() end, defer = function() end, wait = function()
		return 0
	end },
	warn = function(...)
		print("  warn", ...)
	end,
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then
			return { WaitForChild = function()
				return shared
			end, FindFirstChild = function(_, n)
				return published:FindFirstChild(n)
			end }
		end
		return {}
	end },
}
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local client = Loader.preload(Loader.node("src/client", "Client", nil))
local Map = Loader.require(server.HunterLive.Map)
local Mountains = Loader.require(server.HunterLive.Mountains)
local root = I.new("Folder")
local city = Map.build(root)

local function posOf(p)
	return if p.CFrame.Position.Magnitude < 1e-6 and p.Position.Magnitude > 1e-6 then roblox.CFrame.new(p.Position) * (p.CFrame - p.CFrame.Position) else p.CFrame
end
-- the solid parts, filed by where they are
local CELL = 48
local grid: { [string]: { any } } = {}
local unseen = {}
local all = {}
for _, p in city:GetDescendants() do
	if p:IsA("BasePart") then
		local cf = posOf(p)
		local h = p.Size / 2
		local lo, hi = V3.new(math.huge, math.huge, math.huge), V3.new(-math.huge, -math.huge, -math.huge)
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local w = cf * V3.new(sx * h.X, sy * h.Y, sz * h.Z)
					lo, hi = lo:Min(w), hi:Max(w)
				end
			end
		end
		local e = { p = p, cf = cf, half = h, lo = lo, hi = hi }
		table.insert(all, e)
		if p.CanCollide then
			if p.Transparency > 0.95 then
				table.insert(unseen, e)
			end
			for x = math.floor(lo.X / CELL), math.floor(hi.X / CELL) do
				for z = math.floor(lo.Z / CELL), math.floor(hi.Z / CELL) do
					local k = x .. "," .. z
					grid[k] = grid[k] or {}
					table.insert(grid[k], e)
				end
			end
		end
	end
end
local function inside(at, seen: boolean?)
	for _, e in grid[math.floor(at.X / CELL) .. "," .. math.floor(at.Z / CELL)] or {} do
		if not seen or e.p.Transparency < 0.95 then
			local l = e.cf:PointToObjectSpace(at)
			if math.abs(l.X) <= e.half.X and math.abs(l.Y) <= e.half.Y and math.abs(l.Z) <= e.half.Z then
				return e.p
			end
		end
	end
	return nil
end

print("1. the way out")
do
	local open, climb, reach = {}, {}, 0
	local R = Map.RIVER
	for _, s in { V3.new(0, 0, -1), V3.new(0, 0, 1), V3.new(-1, 0, 0), V3.new(1, 0, 0) } do
		local across = if s.X == 0 then V3.new(1, 0, 0) else V3.new(0, 0, 1)
		for t = -Map.WALL - 20, Map.WALL + 20, 11 do
			-- (a body, and the top of the longest leap: 24 studs, about twice a Hunter's)
			local river = s.X ~= 0 and t > R.z0 and t < R.z1
			local heights = if river then { R.bedY + 2, R.bedY + 12, 5, 24 } else { 3, 10, 24 }
			for _, y in heights do
				local hit = nil
				for d = Map.HALF + 10, Map.WALL + 180, 1.5 do
					local at = s * d + across * t + V3.new(0, y, 0)
					local p = inside(at)
					if p and p.CanCollide and p.Name ~= "Boulder" and p.Name ~= "WalkEnd" and p.Name ~= "EdgeWalk" and p.Name ~= "Meadow" then
						hit = p
						reach = math.max(reach, d - Map.WALL)
						break
					end
				end
				if not hit then
					table.insert(open, string.format("%s at %d, %d up", if s.X == 0 then (if s.Z < 0 then "north" else "south") else (if s.X < 0 then "west" else "east"), t, y))
				end
			end
		end
	end
	check(#open == 0, string.format("walking or leaping out of the city ends at rock, a gate or the falls, everywhere (at most %d studs of grass)", reach), first(open))
	for _, e in all do
		if e.p.Name == "Cliff" and math.abs(e.cf.Position.X) < 1700 and math.abs(e.cf.Position.Z) < 1700 and e.hi.Y < Mountains.CLIFF_MIN - 1 then
			table.insert(climb, string.format("%.0f high", e.hi.Y))
		end
	end
	check(#climb == 0 and Mountains.CLIFF_MIN >= 40, string.format("no cliff is lower than %d studs: nothing to climb", Mountains.CLIFF_MIN), first(climb))
end

print("2. nothing unseen in open ground")
do
	local bare = {}
	for _, e in unseen do
		-- (an unseen stop is fine where something you can see stands with it)
		local far = math.max(math.abs(e.cf.Position.X), math.abs(e.cf.Position.Z))
		if e.half.Y > 3 and far < 2300 then
			-- (a place's lot: what stands on it is drawn by each player's own screen, client/PlaceSets)
			local seen = e.p.Parent ~= nil and string.sub(e.p.Parent.Name, 1, 4) == "Lot_"
			for _, o in all do
				if o.p.Transparency < 0.95 and o.half.Y > 1.4 and o ~= e and o.lo.X <= e.hi.X + 3 and o.hi.X >= e.lo.X - 3 and o.lo.Z <= e.hi.Z + 3 and o.hi.Z >= e.lo.Z - 3 then
					seen = true
					break
				end
			end
			if not seen then
				table.insert(bare, e.p.Name .. " at " .. tostring(e.cf.Position))
			end
		end
	end
	check(#bare == 0, "no invisible wall stands by itself in the city", first(bare))
	-- the horizon: from the middle of the plaza and from each end of the city, every way you look meets
	-- mountain (or the pass the river leaves by)
	local peaks = {}
	for _, e in all do
		local n = e.p.Name
		if n == "Cliff" or n == "Hill" or n == "Mountain" or n == "Range" or n == "Rim" or n == "Gorge" or n == "FallsRock" or n == "TunnelRock" then
			table.insert(peaks, e)
		end
	end
	local gaps = {}
	for _, from in { V3.new(0, 6, 0), V3.new(-1100, 6, -1100), V3.new(1100, 6, 1100), V3.new(1100, 6, -900) } do
		for a = 0, 359, 3 do
			local dir = V3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
			local best = 0
			for _, e in peaks do
				local to = V3.new(e.cf.Position.X - from.X, 0, e.cf.Position.Z - from.Z)
				local along = to:Dot(dir)
				if along > 0 and (to - dir * along).Magnitude < math.max(e.half.X, e.half.Z) * 0.9 then
					best = math.max(best, math.deg(math.atan((e.hi.Y - from.Y) / along)))
				end
			end
			if best < 3 then
				table.insert(gaps, string.format("%d degrees from %d,%d", a, from.X, from.Z))
			end
		end
	end
	check(#gaps == 0, "whichever way you look, mountains stand over the streets' ends", first(gaps))
end

print("3. the turn high up")
do
	local SkyEdge = Loader.require(client.SkyEdge)
	local list = { { center = V3.new(0, 0, 0), half = V3.new(Map.HALF, 0, Map.HALF), from = SkyEdge.FROM, full = SkyEdge.FULL } }
	for _, c in Map.routes do
		table.insert(list, { center = c.center, half = c.size / 2 })
	end
	local home, k = SkyEdge.push(V3.new(1000, 200, 0), list)
	check(home == nil and k == 0, "over the city nothing pulls at you")
	local out = {}
	for a = 0, 350, 10 do
		local dir = V3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
		local pos = dir * 1000 + V3.new(0, 460, 0)
		local sharp, was = 0, 120
		for _ = 1, 900 do
			local v = dir * 120
			local h, kk = SkyEdge.push(pos, list)
			if h then
				local o = -v:Dot(h)
				if o > 0 then
					v += h * o * kk
				end
				v += h * 120 * 0.7 * kk * kk
			end
			local speed = v:Dot(dir)
			sharp = math.max(sharp, math.abs(speed - was))
			was = speed
			pos += v / 30
		end
		local far = math.max(math.abs(pos.X), math.abs(pos.Z))
		if far > Map.WALL + Mountains.RIM or sharp > 12 then
			table.insert(out, string.format("%d degrees: %.0f out, a jerk of %.0f", a, far, sharp))
		end
	end
	check(#out == 0, "flying straight out at full speed for half a minute, you are held over the far range, before the rim, with no jolt", first(out))

	-- over the ridge: nothing pulls at you till you are across the valley, and there is ground under you
	-- all the way, rock where you see rock, and something on every side worth the flight
	local pulled = nil
	for d = 0, 900, 20 do
		for a = 0, 350, 10 do
			local dir = V3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
			local at = dir * d + V3.new(math.clamp(dir.X * 9e3, -Map.HALF, Map.HALF), 0, math.clamp(dir.Z * 9e3, -Map.HALF, Map.HALF))
			if SkyEdge.push(at, list) then
				pulled = pulled or string.format("%d studs past the pavement at %d degrees", d, a)
			end
		end
	end
	check(pulled == nil and SkyEdge.FROM >= Mountains.RIDGE + 500, string.format("you can fly over the ridge and across the valley: the wind starts %d studs past the last street", SkyEdge.FROM), pulled)
	local ghosts, tops, low = {}, 0, 0
	for _, e in all do
		local n = e.p.Name
		if n == "Mountain" or n == "Hill" or n == "HillTop" or n == "HillStep" or n == "Snow" or n == "Rim" then
			if not e.p.CanCollide then
				table.insert(ghosts, n .. " at " .. tostring(e.cf.Position))
			end
			if n ~= "Rim" and math.abs(e.cf.Position.X) < 2600 and math.abs(e.cf.Position.Z) < 2600 then
				tops = math.max(tops, e.hi.Y)
			end
		end
	end
	check(#ghosts == 0, "every rock face you can fly at is solid", first(ghosts, 3))
	local holes = {}
	for a = 0, 357, 3 do
		for d = 20, Mountains.RIM - 40, 45 do
			local dir = V3.new(math.cos(math.rad(a)), 0, math.sin(math.rad(a)))
			local at = dir * ((Map.WALL + d) / math.max(math.abs(dir.X), math.abs(dir.Z)))
			local found = false
			for _, e in grid[math.floor(at.X / CELL) .. "," .. math.floor(at.Z / CELL)] or {} do
				if at.X >= e.lo.X - 1 and at.X <= e.hi.X + 1 and at.Z >= e.lo.Z - 1 and at.Z <= e.hi.Z + 1 and e.lo.Y < 4 then
					found = true
					break
				end
			end
			if not found then
				table.insert(holes, string.format("%.0f, %.0f", at.X, at.Z))
			end
		end
	end
	check(#holes == 0, "there is ground under every flight, out to the rim", first(holes))
	local sights = 0
	for _, name in { "OldBlade", "OldStone", "OldGateBeam", "HighLake" } do
		sights += if city:FindFirstChild(name, true) then 1 else 0
	end
	check(sights == 4, "behind the ridge there is something to find")
	local src = require("@lune/fs").readFile("src/client/Movement.luau")
	local ceiling = tonumber(string.match(src, "local CEILING = (%d+)")) or 0
	check(ceiling > tops + 40, string.format("a flyer can rise over the highest top (%d studs of climb, the top at %.0f)", ceiling, tops))
	local _ = low
end

print("4. the islands")
do
	-- (they are arcs: built out at sea only while one runs, tests/island_ground_check)
	check(city:FindFirstChild("Jeju") == nil and city:FindFirstChild("Saltwind") == nil and city:FindFirstChild("OpenSea") == nil, "no island, reef or open sea stands with the city")
end

print("5. the signs")
do
	local signs = {}
	for _, e in all do
		local g = e.p:FindFirstChildOfClass("SurfaceGui")
		if g and e.p.Name ~= "Screen" then
			table.insert(signs, e)
		end
	end
	local clash, buried, empty, tight = {}, {}, {}, {}
	for i, a in signs do
		for j = i + 1, #signs do
			local b = signs[j]
			if (a.cf.Position - b.cf.Position).Magnitude < 40 and a.p.Parent ~= b.p.Parent or a.p.Parent == b.p.Parent and a.p.Name ~= "Blade" and (a.cf.Position - b.cf.Position).Magnitude < 40 then
				if a.lo.X < b.hi.X - 0.1 and a.hi.X > b.lo.X + 0.1 and a.lo.Y < b.hi.Y - 0.1 and a.hi.Y > b.lo.Y + 0.1 and a.lo.Z < b.hi.Z - 0.1 and a.hi.Z > b.lo.Z + 0.1 then
					table.insert(clash, a.p.Name .. " in " .. b.p.Name .. " at " .. tostring(a.cf.Position))
				end
			end
		end
		local shown = 0
		for _, g in a.p:GetChildren() do
			if g:IsA("SurfaceGui") then
				local n = ({ Front = V3.new(0, 0, -1), Back = V3.new(0, 0, 1), Left = V3.new(-1, 0, 0), Right = V3.new(1, 0, 0) })[g.Face.Name]
				if n then
					local at = a.cf * (n * (V3.new(math.abs(n.X), 0, math.abs(n.Z)):Dot(a.half) + 0.5))
					local wall = inside(at, true)
					if not wall or wall == a.p then
						shown += 1
					end
				end
				for _, l in g:GetDescendants() do
					if l:IsA("TextLabel") then
						if #l.Text == 0 then
							table.insert(empty, a.p.Name)
						end
						-- (letters are about 0.62 as wide as they are tall: they come out half a stud or
						-- more, on a canvas of the board's own shape, so nothing is squashed)
						local face = g.CanvasSize
						local wide = if g.Face.Name == "Left" or g.Face.Name == "Right" then a.p.Size.Z else a.p.Size.X
						local tall = a.p.Size.Y
						local letters = math.min(tall * 0.8, wide * 0.87 / math.max(1, #l.Text * 0.62))
						if face.X > 0 and (letters < 0.42 or math.abs(math.log((face.X / face.Y) / (wide / tall))) > 0.36) then
							table.insert(tight, string.format("%s (%.2f high, canvas %dx%d on %.0fx%.0f)", l.Text, letters, face.X, face.Y, wide, tall))
						end
					end
				end
			end
		end
		if shown == 0 then
			table.insert(buried, a.p.Name .. " at " .. tostring(a.cf.Position))
		end
	end
	check(#clash == 0, string.format("no two of the %d signs stand in each other", #signs), first(clash))
	check(#buried == 0, "every sign can be seen: none is inside a wall", first(buried))
	check(#empty == 0 and #tight == 0, "every sign has words, and they fit", first(empty) .. first(tight))
	local names, twice = {}, {}
	for _, e in signs do
		if e.p.Name == "ShopSign" or e.p.Name == "ShopFront" then
			local l = e.p:FindFirstChildWhichIsA("TextLabel", true)
			for _, o in names do
				if o[1] == l.Text and (o[2] - e.cf.Position).Magnitude < 90 then
					table.insert(twice, l.Text)
				end
			end
			table.insert(names, { l.Text, e.cf.Position })
		end
	end
	check(#names > 150 and #twice == 0, string.format("%d shops have a name of their own over the door, never the same twice in one street", #names), first(twice))
end

print("6. the Association")
do
	local spots = Map.boardSpots or {}
	local list, bad = {}, {}
	for _, n in { "ranks", "hunt", "missions", "desk", "bench", "auction" } do
		local at = spots[n]
		if not at then
			table.insert(bad, n .. " has no place")
		else
			table.insert(list, at)
			for _, off in { V3.new(-3, 1.9, 0), V3.new(3, 1.9, 0), V3.new(0, -1.5, 0), V3.new(0, 0, -3) } do
				local hit = inside(at + off, true)
				if hit then
					table.insert(bad, n .. " stands in " .. hit.Name)
				end
			end
			if math.abs(at.X - Map.marks.hq_entrance.X) < 9 then
				table.insert(bad, n .. " is in front of the door")
			end
		end
	end
	for i, a in list do
		for j = i + 1, #list do
			if (a - list[j]).Magnitude < 7.6 then
				table.insert(bad, "two boards touch")
			end
		end
	end
	check(#bad == 0, "six boards in one row, outside the wall, clear of the door and of each other", first(bad))
end

print("7. the coloured lines")
do
	local way = Map.wayfinding
	local W = Loader.require(server.HunterLive.Wayfinding)
	local missing, blocked, float = {}, {}, {}
	for _, P in W.PLACES do
		local r = way and way.routes[P.id]
		if not r then
			table.insert(missing, P.id)
		else
			for i = 1, #r - 1 do
				local steps = math.max(1, math.ceil((r[i + 1] - r[i]).Magnitude / 3))
				for s = 0, steps do
					local hit = inside(r[i]:Lerp(r[i + 1], s / steps) + V3.new(0, 2.4, 0), true)
					if hit then
						table.insert(blocked, P.id .. " through " .. hit.Name)
						break
					end
				end
			end
		end
	end
	local n = 0
	for _, e in all do
		if string.sub(e.p.Name, 1, 6) == "Route " and e.p:GetAttribute("Route") then
			n += 1
			local under = inside(V3.new(e.cf.Position.X, e.lo.Y - 0.25, e.cf.Position.Z), true)
			local buried = inside(V3.new(e.cf.Position.X, e.hi.Y + 0.02, e.cf.Position.Z), true)
			if not under or buried then
				table.insert(float, e.p.Name .. " at " .. tostring(e.cf.Position) .. (if buried then " under " .. buried.Name else ""))
			end
		end
	end
	check(#missing == 0, "a line to the Forge, the shops, the Association, a guild, home and the station", first(missing))
	check(#blocked == 0, "each follows the walks, through nothing solid", first(blocked))
	check(n > 200 and n < 700 and #float == 0, string.format("%d dashes, each on the ground", n), first(float))
	check(way and way.posts >= 4 and #way.turns >= way.posts, string.format("%d finger posts at the corners", way and way.posts or 0))
end

print("8. landmarks and clear walks")
do
	local none = {}
	for id, m in { downtown = "hq", guild = "guild_morning_star", hillside = "hillside_pagoda", market = "market_gate", harbor = "harbor_lighthouse", river = "grand_bridge", southbank = "south_clock", park = "tv_tower", newtown = "new_town_site" } do
		local at = Map.marks[m]
		local d = at and Map.districtAt(at)
		if not d or d.id ~= id then
			table.insert(none, id)
		end
	end
	check(#none == 0, "every district has its landmark", first(none))
	local onLine = {}
	for i, a in Map.waypoints do
		for _, j in Map.links[i] do
			if j > i then
				local b = Map.waypoints[j]
				local steps = math.max(1, math.ceil((b - a).Magnitude / 4))
				for s = 0, steps do
					local at = a:Lerp(b, s / steps)
					for _, e in grid[math.floor(at.X / CELL) .. "," .. math.floor(at.Z / CELL)] or {} do
						local n = e.p.Name
						if n == "Terrace" or n == "ClockBase" or n == "LightBase" or n == "HedgeBed" or n == "CourtBench" then
							if at.X > e.lo.X and at.X < e.hi.X and at.Z > e.lo.Z and at.Z < e.hi.Z then
								table.insert(onLine, n)
							end
						end
					end
				end
			end
		end
	end
	check(#onLine == 0, "nothing new stands where people walk", first(onLine))
end

print(if fails == 0 then "\nall good" else "\n" .. fails .. " FAILED")
if fails > 0 then
	process.exit(1)
end
