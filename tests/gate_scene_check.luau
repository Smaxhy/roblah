--[[
	THE SCENE ROUND A GATE IN THE CITY (server/HunterLive/Map.gateScene, Map.standSpot,
	Npcs' Gate rings), on the real city built on @lune/roblox instances:
	  1. at every kind of Gate (a street, a park path, a roof's stair foot, the fixed sites) the
	     police tape's posts, the two patrol cars, the van, and the police, staff and raid team's
	     spots are on open ground (never in a building, a fountain or the pond), each with a clear
	     line from the Gate (nothing stands behind a wall)
	  2. civilians never start in a Gate's ring, never walk a street into one or past one too
	     close, and run AWAY from it from where they stand: further off than they were, by a
	     straight run that never crosses its ring
		lune run tests/gate_scene_check
]]
local roblox = require("@lune/roblox")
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
local players = { GetPlayers = function()
	return {}
end }
local lighting = I.new("Lighting")
Loader.globals = {
	Instance = I, UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font, Random = RandomStub,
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
local function flat(a: Vector3, b: Vector3): number
	return V3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function lcg(seed: number): () -> number
	local s = seed % 2147483647 + 1
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end

local root = I.new("Folder")
local okBuild, city = pcall(Map.build, root)
check(okBuild, "the city builds", city)
if not okBuild then
	process.exit(1)
end

-- the Gates to test: open-ground spots of every kind, a roof's stair foot, and the fixed sites
local rand = lcg(77)
local bases = {}
for _, kind in { "street", "park", "rooftop" } do
	local n = 0
	for _ = 1, 200 do
		local s = Map.findSpot(kind, { rand = rand })
		if s then
			local base = s.pos
			if s.roof then
				local stair, foot = Map.roofStair(s, root)
				if stair and foot then
					base = foot
					stair:Destroy()
				end
			end
			table.insert(bases, { kind = kind, pos = base, label = s.label })
			n += 1
			if n >= 25 then
				break
			end
		end
	end
end
for i, s in Map.sites do
	if i <= 40 then
		table.insert(bases, { kind = "site", pos = s.pos, label = s.label })
	end
end
print(string.format("%d Gates (street, park, roof foot and fixed sites)", #bases))

-- 1. the scene
local badPost, badCar, badVan, badStand, noCars, noVan, farPost = {}, {}, {}, {}, 0, 0, {}
local function carOpen(at: Vector3, yaw: number): boolean
	local cf = CF.new(at) * CF.Angles(0, yaw, 0)
	for _, o in { V3.new(0, 0, 0), V3.new(3.4, 0, 6.4), V3.new(-3.4, 0, 6.4), V3.new(3.4, 0, -6.4), V3.new(-3.4, 0, -6.4) } do
		if not Map.openAt(cf:PointToWorldSpace(o), 0.5) then
			return false
		end
	end
	return true
end
for _, b in bases do
	local ok, sc = pcall(Map.gateScene, b.pos, 24, 14)
	if not ok then
		table.insert(badPost, b.label .. ": " .. tostring(sc))
		continue
	end
	for _, p in sc.posts do
		if not Map.openAt(p, 0.5) or not Map.lineOpen(b.pos, p, 0.5) then
			table.insert(badPost, string.format("%s (%s) post at %d,%d", b.label, b.kind, p.X, p.Z))
		end
		if flat(p, b.pos) > 24.01 then
			table.insert(farPost, b.label)
		end
	end
	if #sc.cars < 2 then
		noCars += 1
		if process.env.DEBUG_SCENE then
			print("  short of a car:", b.kind, b.label, b.pos, #sc.cars, sc.axis)
		end
	end
	for _, c in sc.cars do
		if not carOpen(c.pos, c.yaw) or not Map.lineOpen(b.pos, c.pos, 0.5) then
			table.insert(badCar, string.format("%s (%s) car at %d,%d", b.label, b.kind, c.pos.X, c.pos.Z))
		end
	end
	if sc.van then
		if not carOpen(sc.van.pos, sc.van.yaw) then
			table.insert(badVan, b.label)
		end
	else
		noVan += 1
	end
	for k = 1, 6 do
		for _, r in { 18, 26, 40, 70 } do
			local at = Map.standSpot(b.pos, r, k / 6 * math.pi * 2)
			if not Map.openAt(at, 0.5) or not Map.lineOpen(b.pos, at, 0.5) then
				table.insert(badStand, string.format("%s (%s) r%d", b.label, b.kind, r))
			end
		end
	end
end
local function first(t: { string }): string
	return table.concat(t, "; ", 1, math.min(#t, 4))
end
check(#badPost == 0, "the police tape's posts stand on open ground, with nothing between them and the Gate", first(badPost))
check(#farPost == 0, "the tape is never further out than its 24 studs (it's pulled in short of a wall)", first(farPost))
check(#badCar == 0, "the patrol cars stand on open ground (all of each car), reached straight from the Gate", first(badCar))
check(noCars <= #bases // 5, string.format("most Gates get both patrol cars (%d of %d short of one)", noCars, #bases))
check(#badVan == 0, "the Association's van stands on open ground", first(badVan))
check(noVan <= #bases // 4, string.format("most Gates get the van (%d of %d without)", noVan, #bases))
check(#badStand == 0, "the police, the staff and the raid team stand on open ground round it, never in a wall or a shop", first(badStand))

-- the server's own Gate scene: an incident carries it, its spots used by the responders
local initSrc = require("@lune/fs").readFile("src/server/HunterLive/init.luau")
check(initSrc:find("Map.gateScene", 1, true) ~= nil and initSrc:find("scene = inc.sceneWire", 1, true) ~= nil, "a Gate's snapshot carries its scene (the clients build the tape, the cars and the van from it)")
check(initSrc:find("Map.standSpot", 1, true) ~= nil, "the responders take their spots from Map.standSpot")
check(initSrc:find("Npcs.addDanger(inc.id", 1, true) ~= nil and initSrc:find("Npcs.removeDanger(inc.id)", 1, true) ~= nil, "a Gate is a ring the walkers keep out of while it stands, and only then")
local clientSrc = require("@lune/fs").readFile("src/client/HunterLive.luau")
check(clientSrc:find("sc.posts", 1, true) ~= nil and clientSrc:find("sc.van", 1, true) ~= nil, "the client builds the tape, the cars and the van at the server's spots")

-- 2. the people
local Npcs = Loader.require(server.HunterLive.Npcs)
Npcs.init(root)
local W = Map.waypoints
local streets = {}
for _, b in bases do
	if b.kind == "street" or b.kind == "park" then
		table.insert(streets, b.pos)
	end
end
local startIn, walkIn, walkAcross, runBad, runNone = 0, 0, 0, {}, 0
local tried = 0
for gi = 1, math.min(10, #streets) do
	local danger = streets[gi]
	Npcs.dangers = {}
	Npcs.addDanger("t", danger, Npcs.CLEAR)
	for _ = 1, 60 do
		local i = Npcs.startPoint(W)
		if flat(W[i], danger) < Npcs.CLEAR + 30 then
			startIn += 1
		end
	end
	-- walkers on the streets near it
	for i, p in W do
		if flat(p, danger) < 160 and flat(p, danger) > Npcs.CLEAR + 4 then
			local c = { wp = i }
			for _ = 1, 4 do
				local nxt = Npcs.nextWaypoint(c, W, Map.links)
				if flat(W[nxt], danger) < Npcs.CLEAR then
					walkIn += 1
				elseif Npcs.segDist(W[c.wp], W[nxt], danger) < Npcs.CLEAR - 0.01 and nxt ~= c.prevWp then
					walkAcross += 1
				end
				c.prevWp, c.wp = c.wp, nxt
			end
		end
	end
	-- people round it, near and far, inside the tape too: they run away from where they are
	for k = 0, 11 do
		for _, r in { 6, 20, 40, 80, 130 } do
			local a = k / 12 * math.pi * 2
			local from = danger + V3.new(math.cos(a) * r, 0, math.sin(a) * r)
			tried += 1
			local to = Npcs.refugeFrom(W, from, danger)
			if to then
				local now, there = flat(from, danger), flat(to, danger)
				local crosses = r >= Npcs.CLEAR and Npcs.segDist(from, to, danger) < Npcs.CLEAR - 0.01
				if there <= now or crosses then
					table.insert(runBad, string.format("from %d away -> %d away%s", now, there, if crosses then " through it" else ""))
				end
			else
				runNone += 1
			end
		end
	end
end
Npcs.dangers = {}
check(startIn == 0, "no civilian starts in a Gate's ring (or just beside it)", startIn)
check(walkIn == 0, "a walking civilian never takes a street into a Gate's ring", walkIn)
check(walkAcross == 0, "nor one that passes too close to it", walkAcross)
check(#runBad == 0, "people run away from a Gate from where they stand: further off than they were, never through it", first(runBad))
check(runNone <= tried // 4, string.format("most find a street to run down (%d of %d go straight away instead)", runNone, tried))

print(string.format("gate_scene_check: finished, %d failed", failures))
if failures > 0 then
	process.exit(1)
end
