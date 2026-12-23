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
	  3. what stands round it looks right, with the mesh kit and without (the play-test: "the
	     police around the Gates bug out and are just lines"): the client's tape, patrol cars and
	     van (client/GateProps) have no sliver (a piece under 0.15 studs), the tape is plastic not
	     neon, everything stands on the street; the police and the staff (Npcs.responder) are
	     spread out (Npcs.spreadSpot: never on each other, never in the portal), set on the street
	     facing the Gate and held there (Npcs.plant: anchored, no sliding, tipping or piling up);
	     their bodies are whole (no sliver body part, every limb drawn or covered by a fitted
	     piece), and no mesh they ask for is missing (an outfit's shape, a tailored profile, a
	     kit role, a SpecialMesh's file)
		lune run tests/gate_scene_check
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance
local V3, CF = roblox.Vector3, roblox.CFrame

-- (what @lune/roblox lacks for the rigs, done the way Roblox does it)
roblox.implementMethod("Model", "GetPivot", function(self)
	local pp = self.PrimaryPart
	if pp then
		return pp.CFrame
	end
	local one = self:FindFirstChildWhichIsA("BasePart", true)
	return if one then one.CFrame else roblox.CFrame.new()
end)
roblox.implementMethod("Model", "PivotTo", function(self, cf)
	local delta = cf * self:GetPivot():Inverse()
	for _, d in self:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
end)
for _, cls in { "Part", "MeshPart", "WedgePart" } do
	roblox.implementProperty(cls, "Position", function(self)
		return self.CFrame.Position
	end, function(self, v)
		self.CFrame = roblox.CFrame.new(v) * (self.CFrame - self.CFrame.Position)
	end)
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
local players = { GetPlayers = function()
	return {}
end }
local lighting = I.new("Lighting")
Loader.globals = {
	-- (server/HunterLive/Pursuit looks along sight lines: nothing to hit here)
	RaycastParams = { new = function()
		return {}
	end },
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
local propsSrc = require("@lune/fs").readFile("src/client/GateProps.luau")
check(propsSrc:find("sc.posts", 1, true) ~= nil and clientSrc:find("sc.van", 1, true) ~= nil and clientSrc:find("GateProps.cordon(", 1, true) ~= nil and clientSrc:find("GateProps.van(", 1, true) ~= nil, "the client builds the tape, the cars and the van at the server's spots")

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

-- 3. what stands round it looks right, with the kit and without
print("3. the scene round a Gate: no slivers, no missing meshes, nobody on anybody")
local MIN = 0.15
local function minDim(p: any): number
	return math.min(p.Size.X, p.Size.Y, p.Size.Z)
end
-- (3a) the client's props, as client/HunterLive builds them from the server's scene
local clientRoot = Loader.preload(Loader.node("src/client", "Client", nil))
local GateProps = Loader.require(clientRoot.GateProps)
local badProp: { string } = {}
GateProps.make = function(className: string, props: any, parent: any): any
	local inst = I.new(className)
	for k, v in props do
		local ok = pcall(function()
			(inst :: any)[k] = v
		end)
		if not ok and className ~= "SurfaceGui" and className ~= "Beam" then
			table.insert(badProp, className .. "." .. tostring(k))
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end
local thinProps, neonProps, tapeNeon, floating, built = {}, {}, 0, {}, 0
for i, b in bases do
	if i > 30 then
		break
	end
	local ok, sc = pcall(Map.gateScene, b.pos, 24, 14)
	if not ok then
		continue
	end
	local wire = { y = b.pos.Y, posts = {}, cars = {} }
	for _, p in sc.posts do
		table.insert(wire.posts, { math.floor(p.X * 10) / 10, math.floor(p.Z * 10) / 10 })
	end
	for _, c in sc.cars do
		table.insert(wire.cars, { c.pos.X, c.pos.Z, c.yaw })
	end
	local f = I.new("Folder")
	local core = I.new("Part")
	core.CFrame = CF.new(b.pos + V3.new(0, 12, 0))
	core.Parent = f
	local okC, errC = pcall(GateProps.cordon, f, b.pos, wire, 24)
	if sc.van then
		pcall(GateProps.van, f, V3.new(sc.van.pos.X, b.pos.Y, sc.van.pos.Z), sc.van.yaw, core)
	end
	if not okC then
		table.insert(thinProps, b.label .. ": " .. tostring(errC))
		continue
	end
	built += 1
	local neon, cars, lowest = 0, 0, math.huge
	for _, d in f:GetDescendants() do
		if d:IsA("BasePart") and d ~= core then
			if minDim(d) < MIN - 1e-3 then
				table.insert(thinProps, string.format("%s %s %.2f", b.label, d.Name, minDim(d)))
			end
			if d.Material == roblox.Enum.Material.Neon then
				neon += 1
				if d.Name == "Tape" then
					tapeNeon += 1
				end
			end
			if d.Name == "CarBody" then
				cars += 1
			end
			lowest = math.min(lowest, d.CFrame.Position.Y - d.Size.Y / 2)
		end
	end
	-- (the light bars, two to a car, and the device's lens glow; nothing else)
	if neon > cars * 2 + 1 then
		table.insert(neonProps, string.format("%s: %d neon parts for %d cars", b.label, neon, cars))
	end
	-- (the posts, the wheels and the van stand on the street: nothing floats over it or sinks)
	if math.abs(lowest - b.pos.Y) > 0.05 then
		table.insert(floating, string.format("%s: lowest at %.2f over the street", b.label, lowest - b.pos.Y))
	end
end
check(built > 0 and #thinProps == 0, string.format("the tape, the patrol cars and the van have no sliver (nothing under %.2f studs; %d scenes)", MIN, built), first(thinProps))
check(tapeNeon == 0 and #neonProps == 0, "the tape is plastic, not neon; only the light bars and the lens glow", first(neonProps))
check(#floating == 0, "the posts, the cars (on their wheels) and the van stand on the street", first(floating))
check(#badProp == 0, "every property the scene sets exists", first(badProp))
-- (3b) the police and the staff, as the server sends them
local Outfit = Loader.require(shared.Hunter.Outfit)
local MeshLibrary = Loader.require(shared.Hunter.MeshLibrary)
local roleSet = {}
for _, r in MeshLibrary.ROLES do
	roleSet[r] = true
end
-- (the tailored profiles the client builds: Hunter/TailoredMeshes' list)
local profileSet = {}
local tmSrc = require("@lune/fs").readFile("src/shared/Hunter/TailoredMeshes.luau")
local list = tmSrc:match("for%s*_%s*,%s*name%s+in%s*(%b{})")
for name in (list or ""):gmatch('"(%w+)"') do
	profileSet[name] = true
end
check(next(profileSet) ~= nil, "the tailored profiles are listed (Hunter/TailoredMeshes)")
local BODY = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true }
local crowd, onEach, inPortal, notOpen, unplanted, facing, thinBody, bodyGone, missing, spawnBad = 0, {}, {}, {}, {}, {}, {}, {}, {}, {}
local function spotAt(base: Vector3, n: number)
	return function(rad: number, kk: number): Vector3
		return Map.standSpot(base, rad, (kk / n) * math.pi * 2) + V3.new(0, 0.7, 0)
	end
end
local scenes = 0
for i, b in bases do
	if i % 3 ~= 1 then
		continue
	end
	scenes += 1
	local here = {}
	local taken = {}
	for _, who in { { "police", 26, 3, 0 }, { "police", 26, 3, 0 }, { "police", 26, 3, 0 }, { "staff", 18, 4, 0.5 }, { "staff", 18, 4, 0.5 } } do
		local k = #here % who[3] + 1 + who[4]
		local at = Npcs.spreadSpot(b.pos, who[2], who[3], k, taken, spotAt(b.pos, who[3]))
		local ok, r = pcall(Npcs.responder, who[1], at, b.pos)
		if not ok or not r then
			table.insert(spawnBad, who[1] .. ": " .. tostring(r))
			continue
		end
		Npcs.plant(r, b.pos, b.pos.Y)
		local root = r.model.PrimaryPart
		table.insert(taken, root.CFrame.Position)
		table.insert(here, r)
		crowd += 1
		local pos = root.CFrame.Position
		if flat(pos, b.pos) < 10 then
			table.insert(inPortal, string.format("%s %s %.1f from the Gate", b.label, who[1], flat(pos, b.pos)))
		end
		if not Map.openAt(V3.new(pos.X, b.pos.Y, pos.Z), 0.5) then
			table.insert(notOpen, b.label .. " " .. who[1])
		end
		if not root.Anchored or math.abs(pos.Y - (b.pos.Y + Npcs.STAND)) > 0.01 then
			table.insert(unplanted, string.format("%s %s (anchored %s, %.2f over the street)", b.label, who[1], tostring(root.Anchored), pos.Y - b.pos.Y))
		end
		-- (as the engine's own lookAt turns a part toward the Gate)
		local want = CF.lookAt(pos, V3.new(b.pos.X, pos.Y, b.pos.Z)).LookVector
		if flat(pos, b.pos) > 0.1 and root.CFrame.LookVector:Dot(want) < 0.95 then
			table.insert(facing, b.label .. " " .. who[1])
		end
		-- the body, and what it asks the client to draw
		local covered = {}
		for _, d in r.model:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("OutfitBody") then
				local fit = d:FindFirstChild("Fit")
				if fit and fit.Part0 then
					covered[fit.Part0.Name] = true
				end
			end
		end
		for _, d in r.model:GetDescendants() do
			if d:IsA("BasePart") then
				if BODY[d.Name] then
					if minDim(d) < 0.9 then
						table.insert(thinBody, string.format("%s %s %.2f", who[1], d.Name, minDim(d)))
					end
					if d.Transparency >= 0.95 and not covered[d.Name] and not d:GetAttribute("CoveredBy") then
						table.insert(bodyGone, who[1] .. " " .. d.Name)
					end
				end
				local shapeKey = d:GetAttribute("OutfitShape")
				if shapeKey then
					local sh = Outfit.shape(shapeKey)
					if not sh then
						table.insert(missing, "outfit shape " .. tostring(shapeKey))
					elseif d:GetAttribute("OutfitBody") and minDim(d) < MIN - 1e-3 then
						table.insert(thinBody, string.format("%s %s %.2f", who[1], d.Name, minDim(d)))
					else
						-- (its part is its mesh's size: a garment squashed flat reads as a line)
						for _, ax in { "X", "Y", "Z" } do
							if sh.size[ax] >= 0.3 and d.Size[ax] < MIN - 1e-3 then
								table.insert(thinBody, string.format("%s %s squashed on %s", who[1], d.Name, ax))
							end
						end
					end
				end
				local prof = d:GetAttribute("Profile")
				if prof and not profileSet[prof] then
					table.insert(missing, "tailored profile " .. tostring(prof))
				end
				for _, attr in { "MeshRole", "MeshStyle" } do
					local want = d:GetAttribute(attr)
					if type(want) == "string" and not roleSet[want] and not (MeshLibrary.FALLBACK and MeshLibrary.FALLBACK[want]) and attr == "MeshRole" then
						table.insert(missing, d.Name .. " asks for kit role " .. want)
					end
				end
			elseif d:IsA("SpecialMesh") and d.MeshType == roblox.Enum.MeshType.FileMesh and (d.MeshId == nil or d.MeshId == "") then
				table.insert(missing, d.Parent.Name .. "'s SpecialMesh has no file")
			end
		end
	end
	for a = 1, #here do
		for c = a + 1, #here do
			local pa, pc = here[a].model.PrimaryPart.CFrame.Position, here[c].model.PrimaryPart.CFrame.Position
			if flat(pa, pc) < Npcs.SPACING - 0.01 then
				table.insert(onEach, string.format("%s: %s and %s %.1f apart", b.label, here[a].kind, here[c].kind, flat(pa, pc)))
			end
		end
	end
	for _, r in here do
		Npcs.removeResponder(r)
	end
end
check(#spawnBad == 0 and crowd > 0, string.format("the police and the staff turn up (%d at %d Gates)", crowd, scenes), first(spawnBad))
check(#onEach == 0, "nobody stands on anybody: each is apart from the rest", first(onEach))
check(#inPortal == 0, "nobody stands in the portal (where the spot search gives up)", first(inPortal))
check(#notOpen == 0, "they stand on open ground, never in a wall", first(notOpen))
check(#unplanted == 0, "each is set on the street and held there (anchored: no sliding, tipping or piling up)", first(unplanted))
check(#facing == 0, "each faces the Gate", first(facing))
check(#thinBody == 0, "their bodies are whole: no sliver body part, no garment squashed flat", first(thinBody))
check(#bodyGone == 0, "every limb is drawn, or covered by a fitted piece the client lays on it", first(bodyGone))
check(#missing == 0, "no mesh they ask for is missing (an outfit's shape, a tailored profile, a kit role, a mesh file)", first(missing))
-- (3c) the wreck's barrier tape in the street (server/HunterLive/Events): a world-kit ribbon over a part no thinner than MIN
local evSrc = require("@lune/fs").readFile("src/server/HunterLive/Events.luau")
local tx = evSrc:match('WorldRole = "tape_barrier", Size = Vector3%.new%(([%d%.]+),')
check(tx ~= nil and tonumber(tx) >= MIN, "a wreck's barrier tape is no sliver either", tx)

print(string.format("gate_scene_check: finished, %d failed", failures))
if failures > 0 then
	process.exit(1)
end
