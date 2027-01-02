--[[
	LIVE NPCs in the walkable city (server-side, so everyone sees the same people react):
		civilians   R6 people walking the sidewalks. Each has a temperament that decides what
		            they do when a Gate opens near them (ORIGINAL): most flee, some freeze, some
		            help others, some shelter in a doorway, a few stand and film it; and some
		            keep their heads: they walk calmly away, or guide the people round them to
		            a shelter, waving them along.
		responders  police at the cordon, the Association's measurement team, Hunters going in
		monsters    what comes out in a Dungeon Break: one family a Gate, in a pack fit for its
		            rank (a leader, a shaman or an archer, fighters, weaker kin), each fighting
		            its own way (server/HunterLive/MonsterAI: specials with wind-ups the
		            client draws, ranged kinds that keep their distance, healers, summoners)
	Adults only: no child NPC is ever put in danger.
	What the civilians do while nothing is wrong (benches, queues, a look at you as you pass, who is
	near whom) is server/HunterLive/StreetLife: it sets itself here as Npcs.life.

	The city is big (server/HunterLive/Map): civilians walk its walking graph (Map.links: along a
	block's sidewalk, over the crosswalks, the river walk, the bridges) from one point to the next,
	more of them start where the city is busy (downtown, the market), there are never more than
	Npcs.MAX_CIVILIANS, and one nobody is near (Npcs.AWAKE studs) stands still until someone is.
	Every rig streams to the clients whole (ModelStreamingMode Atomic).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Npcs = {}

local R6Rig: any
local Looks: any
local folder: Folder
local rng = Random.new()

Npcs.civilians = {} :: { any }
Npcs.monsters = {} :: { any }
Npcs.responders = {} :: { any }
Npcs.provoked = nil :: any -- [monster] = { player | responder, untilT }: who it must chase (a Tanker's Provoke, an NPC Tanker's taunt)
Npcs.CARRIED_AGGRO = 1.6 -- a carried Hunter counts as this much further off (Engine/Carry.AGGRO)
Npcs.MAX_CIVILIANS = 120 -- however many Config.hunterLive.civilians asks for
Npcs.AWAKE = 340 -- a civilian further than this from every player stands still (StreetLife brings them near)
Npcs.life = nil :: any -- server/HunterLive/StreetLife
Npcs.RUN_FROM = 46 -- this close to a new Gate everybody runs first (eight seconds or so), whatever they do after

-- the city's walking graph, when the waypoints are the city's (server/HunterLive/Map)
local mapModule: any = nil
local function cityMap(): any
	if mapModule == nil then
		local ok, m = pcall(function()
			return require(script.Parent:FindFirstChild("Map") :: ModuleScript)
		end)
		mapModule = if ok and type(m) == "table" then m else false
	end
	return mapModule or nil
end
local function linksFor(waypoints: { Vector3 }): { { number } }?
	local Map = cityMap()
	if Map and Map.waypoints == waypoints and type(Map.links) == "table" and #Map.links == #waypoints then
		return Map.links
	end
	return nil
end
-- the nearest waypoint (its index)
local function nearestWaypoint(waypoints: { Vector3 }, at: Vector3): number
	local best, bd = 1, math.huge
	for i, p in waypoints do
		local d = (p - at).Magnitude
		if d < bd then
			best, bd = i, d
		end
	end
	return best
end
-- (streaming: a rig reaches a client whole, never an arm without its body)
local function streamWhole(model: Model)
	pcall(function()
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end)
end

-- THE GATES IN THE STREET (server/HunterLive keeps them here, by incident id): nobody starts in
-- one, wanders into one, or runs through one. A civilian's MoveTo is a straight line, so a way
-- out is only taken if that line stays CLEAR studs off every Gate (the police tape is at 24).
Npcs.CLEAR = 32
Npcs.dangers = {} :: { [any]: { pos: Vector3, r: number } }
function Npcs.addDanger(id: any, pos: Vector3, r: number?)
	Npcs.dangers[id] = { pos = pos, r = r or Npcs.CLEAR }
end
function Npcs.removeDanger(id: any)
	Npcs.dangers[id] = nil
end
local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
-- how near the straight line a..b comes to c (on the ground)
local function segDist(a: Vector3, b: Vector3, c: Vector3): number
	local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local ac = Vector3.new(c.X - a.X, 0, c.Z - a.Z)
	local len2 = ab:Dot(ab)
	local t = if len2 > 0 then math.clamp(ac:Dot(ab) / len2, 0, 1) else 0
	return (ac - ab * t).Magnitude
end
Npcs.segDist = segDist
-- a straight walk from a to b that keeps clear of every Gate (one that starts inside a Gate's
-- ring only has to lead out of it, further from it all the way)
local function pathClear(a: Vector3, b: Vector3): boolean
	for _, d in Npcs.dangers do
		local here = flatDist(a, d.pos)
		if here < d.r then
			local there = flatDist(b, d.pos)
			local out = Vector3.new(a.X - d.pos.X, 0, a.Z - d.pos.Z)
			local go = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			if there < here + 10 or (out.Magnitude > 0.1 and go.Magnitude > 0.1 and out.Unit:Dot(go.Unit) < 0.2) then
				return false
			end
		elseif segDist(a, b, d.pos) < d.r then
			return false
		end
	end
	return true
end
Npcs.pathClear = pathClear
-- a spot to stand on, clear of every Gate by `margin` more than its ring
local function spotClear(p: Vector3, margin: number?): boolean
	for _, d in Npcs.dangers do
		if flatDist(p, d.pos) < d.r + (margin or 0) then
			return false
		end
	end
	return true
end
Npcs.spotClear = spotClear

-- (calm: walks away at a steady pace; guide: walks to a shelter waving everyone near along)
local TEMPERS = { flee = 46, freeze = 8, help = 9, shelter = 14, film = 9, calm = 8, guide = 6 }
local TEMPER_ORDER = { "flee", "freeze", "help", "shelter", "film", "calm", "guide" }
Npcs.TEMPERS = TEMPERS
local function temper(): string
	local total = 0
	for _, id in TEMPER_ORDER do
		total += TEMPERS[id] or 0
	end
	local r = rng:NextNumber() * total
	for _, id in TEMPER_ORDER do
		r -= TEMPERS[id] or 0
		if r <= 0 then
			return id
		end
	end
	return "flee"
end
Npcs.temper = temper

function Npcs.init(parent: Instance)
	local shared = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim"))
	local hunter = shared:WaitForChild("Hunter")
	R6Rig = require(hunter:WaitForChild("R6Rig"))
	Looks = require(hunter:WaitForChild("Looks"))
	folder = Instance.new("Folder")
	folder.Name = "LiveNPCs"
	folder.Parent = parent
	Npcs.folder = folder
end

local trackCache: { [Model]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any

local function animate(model: Model, which: string): AnimationTrack?
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local cache = trackCache[model]
	if not cache then
		cache = {}
		trackCache[model] = cache
        if hum then
            -- (the offline tests' instances have no events)
            pcall(function()
            hum.Running:Connect(function(speed)
                for _,id in {"walk","run"} do
                    local track=cache[id]
                    if track and track.IsPlaying then
                        track:AdjustSpeed(if speed<.45 then 0 else math.clamp(speed/13,.38,1.85))
                        track:AdjustWeight(if speed<.45 then .001 else 1,.14)
                    end
                end
            end)
            end)
        end
	end
	if not cache[which] then
		local anim = Instance.new("Animation")
		anim.AnimationId = R6Rig.ANIMS[which]
		local ok, track = pcall(function()
			return animator:LoadAnimation(anim)
		end)
		if ok and track then
			track.Looped = which ~= "jump"
			cache[which] = track
		end
	end
	for id, t in cache do
		if id ~= which and t.IsPlaying then
			t:Stop(0.2)
		end
	end
	local t = cache[which]
	if t and not t.IsPlaying then
		t:Play(0.16,1,if hum and (which=="walk" or which=="run") then math.clamp(hum.WalkSpeed/13,.38,1.85) else 1)
	end
	return t
end
Npcs.animate = animate

-- ON THEIR FEET (the owner: "npcs also often trip and bug"). A Hunter's own body has had this for long
-- (Hunter/Steady), the people never did: a kerb or a shoulder put them in Roblox's FallingDown, and the torso
-- their walk leans and turns was what they bumped into things with. Now an upright box is.
-- (Roblox gives a loose body to the nearest player's computer, which knows nothing of all this and trips it
-- again. The server keeps them, also after a scene held them still: anchored, a body can't be given to anybody)
function Npcs.keep(root: any)
	local function mine()
		if not root.Anchored then
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		end
	end
	pcall(function()
		root:GetPropertyChangedSignal("Anchored"):Connect(mine)
	end)
	mine()
end
function Npcs.steady(model: any)
	pcall(function()
		local Steady = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Steady")) :: any
		Steady.states(model:FindFirstChildOfClass("Humanoid"))
		Steady.plain(model:FindFirstChildOfClass("Humanoid"))
		local box = Steady.body(model)
		if box then
			box:SetAttribute("BaseT", 1) -- (never seen, also after they fade and come back)
			box.CollisionGroup = Steady.PEOPLE -- (two who meet on a pavement go past each other: they pushed and jammed)
		end
	end)
end

local function spawnRig(look: any, at: Vector3, name: string, civilian: boolean, weapon: any?): Model
	local model = R6Rig.build(look, { name = name, npc = true, civilian = civilian, weapon = weapon })
	-- (the rig's pivot is its root, three studs above its feet)
	R6Rig.pose(model, CFrame.new(at + Vector3.new(0, 3.2, 0)))
	Npcs.steady(model)
    model:SetAttribute("StreetRig",true)
	streamWhole(model)
	model.Parent = folder
	Npcs.keep(model:FindFirstChild("HumanoidRootPart"))
	return model
end

-- ── civilians ─────────────────────────────────────────────────────────────
-- where a civilian starts: anywhere, but more often where the city is busy
local function startPoint(waypoints: { Vector3 }): number
	local Map = cityMap()
	if Map and Map.waypoints == waypoints and Map.wpDistrict and #Map.wpDistrict == #waypoints then
		for _ = 1, 8 do
			local i = rng:NextInteger(1, #waypoints)
			local d = Map.district and Map.district(Map.wpDistrict[i])
			local busy = d and d.busy or 1
			if rng:NextNumber() < busy / 3 and spotClear(waypoints[i], 30) then
				return i
			end
		end
	end
	-- (never in a Gate's ring)
	for _ = 1, 12 do
		local i = rng:NextInteger(1, #waypoints)
		if spotClear(waypoints[i], 30) then
			return i
		end
	end
	return rng:NextInteger(1, #waypoints)
end
Npcs.startPoint = startPoint

-- (the crowd: each one their own person, seeded per server, and no two alike while they're
-- about: Hunter/Looks.forPerson with the signatures already in the street; dressed in the named
-- people's clothes, mixed, by Hunter/Wardrobe: a civilian in what civilians wear, a Hunter in
-- their class's pieces at their rank, a student or the Association's staff in a whole uniform)
local crowdSeed = rng:NextInteger(1, 999999)
local crowdSerial = 0
local crowdTaken: { [string]: boolean } = {}
local function crowdLook(kind: string, base: any?, opts: any): (any, string?)
	crowdSerial += 1
	opts.taken = crowdTaken
	if Looks.forPerson then
		return Looks.forPerson(string.format("%s:%d:%d", kind, crowdSeed, crowdSerial), base, opts)
	end
	return base or Looks.random(function(a, b)
		return rng:NextInteger(a, b)
	end, opts), nil
end

function Npcs.spawnCivilians(n: number, waypoints: { Vector3 })
	if #waypoints == 0 then
		return
	end
	for i = 1, math.clamp(n, 0, Npcs.MAX_CIVILIANS - #Npcs.civilians) do
		-- (now and then a student, in a school's uniform)
		local look = crowdLook("civ", nil, { civilian = true, crowd = true, mixed = true, student = rng:NextInteger(1, 7) == 1 })
		local wp = startPoint(waypoints)
		local at = waypoints[wp]
		local model = spawnRig(look, at, "Citizen", true)
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		hum.WalkSpeed = if rng:NextNumber() < .18 then rng:NextNumber(9, 11) else rng:NextNumber(5, 8)
		hum.MaxHealth = 100
		hum.Health = 100
		local c = { model = model, hum = hum, temper = temper(), state = "walk", target = nil, until_ = 0, home = at, wp = wp }
		table.insert(Npcs.civilians, c)
		animate(model, "walk")
		local _ = i
	end
end

-- somebody with a name who walks near one place (a guild's people round their hall's door:
-- server/HunterLive/GuildStreet). One of the street's people in everything else, and of its number
function Npcs.resident(look: any, at: Vector3, name: string, near: Vector3, reach: number): any?
	if #Npcs.civilians >= Npcs.MAX_CIVILIANS then
		return nil
	end
	local model = spawnRig(look, at, name, false, false)
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.WalkSpeed = rng:NextNumber(6, 8)
	hum.MaxHealth, hum.Health = 100, 100
	-- (they are Hunters: when a Gate breaks they wave the others to a shelter, and nobody leads them out)
	local c = { model = model, hum = hum, temper = "guide", state = "walk", target = nil, until_ = 0, home = at, wp = nil, near = near, reach = reach, evac = "hunter", name = name }
	table.insert(Npcs.civilians, c)
	animate(model, "walk")
	return c
end
-- one of the street's people goes (never while anybody is near enough to see it: the caller's part)
function Npcs.dismiss(c: any)
	local i = table.find(Npcs.civilians, c)
	if i then
		table.remove(Npcs.civilians, i)
	end
	c.model:Destroy()
end

-- the next point a walking civilian heads for: a neighbour on the walking graph (not straight
-- back where it came from, unless that's the only way), or anywhere when there's no graph
local function nextWaypoint(c: any, waypoints: { Vector3 }, links: { { number } }?): number
	if links and c.wp and links[c.wp] and #links[c.wp] > 0 then
		local around = links[c.wp]
		-- (somebody who keeps to one place turns back at the end of it)
		if c.near then
			local close, best, gap = {}, nil, math.huge
			for _, i in around do
				local d = if waypoints[i] then flatDist(waypoints[i], c.near) else math.huge
				if d <= c.reach then
					table.insert(close, i)
				end
				if d < gap then
					best, gap = i, d
				end
			end
			around = if #close > 0 then close else { best or around[1] }
		end
		-- (a street that leads into a Gate, or past one too close, isn't taken while it stands)
		if next(Npcs.dangers) ~= nil then
			local from = waypoints[c.wp]
			local safe = {}
			for _, i in around do
				if waypoints[i] and spotClear(waypoints[i], 8) and (not from or pathClear(from, waypoints[i])) then
					table.insert(safe, i)
				end
			end
			if #safe > 0 then
				around = safe
			elseif c.prevWp and waypoints[c.prevWp] then
				return c.prevWp -- (a dead end at the tape: back the way it came)
			end
		end
		-- (the way leads past somebody, or away from what they just saw: server/HunterLive/StreetLife)
		local now = os.clock()
		local toward = if c.toward and now < (c.towardTill or 0) then c.toward.at else nil
		local away = if c.away and now < (c.awayTill or 0) then c.away else nil
		if (toward or away) and #around > 1 then
			local best, score = nil, math.huge
			for _, i in around do
				local s = if away then -flatDist(waypoints[i], away) else flatDist(waypoints[i], toward :: any)
				if i ~= c.prevWp and s < score then
					best, score = i, s
				end
			end
			if toward and score < 24 then
				c.toward = nil -- (they came by: on with their own walk)
			end
			if best then
				return best
			end
		end
		local start = rng:NextInteger(1, #around)
		for offset = 0, #around - 1 do
			local pick = around[(start - 1 + offset) % #around + 1]
			if pick ~= c.prevWp then return pick end
		end
		return around[start]
	end
	for _ = 1, 8 do
		local i = rng:NextInteger(1, #waypoints)
		if spotClear(waypoints[i], 8) then
			return i
		end
	end
	return rng:NextInteger(1, #waypoints)
end
Npcs.nextWaypoint = nextWaypoint

-- somewhere to run to, away from `danger`: a point of the walking graph 110-240 studs from it
local function refugeFrom(waypoints: { Vector3 }, from: Vector3, danger: Vector3, reserved: any?): Vector3?
	-- (away from it from where they stand: further from the Gate than now, and by a straight run
	-- that never crosses its ring, nor any other Gate's)
	local now = flatDist(from, danger)
	local best, score = nil, -math.huge
	for _, p in waypoints do
		local d = flatDist(p, danger)
		local me = (p - from).Magnitude
		if d > 110 and me < 320 and d > now and pathClear(from, p) then
			local inside = now < Npcs.CLEAR
			local outward=(from.X-danger.X)*(p.X-from.X)+(from.Z-danger.Z)*(p.Z-from.Z)
            local clear = (inside and outward>=0) or segDist(from, p, danger) >= Npcs.CLEAR
			if clear then
				local s = math.min(d, 240) - me * 0.4 - 24*((reserved and reserved[p]) or 0)
				if s > score then
					best, score = p, s
				end
			end
		end
	end
	if best and reserved then reserved[best]=(reserved[best] or 0)+1 end
    return best
end
Npcs.refugeFrom = refugeFrom

-- a phone in the hand of someone filming (their arm comes up; raisedArm keeps where it was)
local raisedArm: { [Model]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local function phone(model: Model)
	if model:FindFirstChild("Phone") then
		return
	end
	local arm = model:FindFirstChild("Right Arm") :: BasePart
	if not arm then
		return
	end
	local ph = R6Rig.shell(model, arm, "Phone", Vector3.new(0.5, 0.9, 0.12), CFrame.new(0, -1.1, -0.4) * CFrame.Angles(math.rad(-70), 0, 0), Color3.fromRGB(20, 20, 24), Enum.Material.Glass)
	-- (held at the bottom of the arm, as a Roblox tool is: R6 has no hands; the kit draws it)
	if ph then
		pcall(function()
			local hunter = (_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter")
			require(hunter:WaitForChild("MeshLibrary")).dress(model)
		end)
	end
	local torsoPart = model:FindFirstChild("Torso")
	local shoulder = torsoPart and torsoPart:FindFirstChild("Right Shoulder") :: Motor6D?
	if shoulder and not raisedArm[model] then
		raisedArm[model] = shoulder.C0
		shoulder.C0 = shoulder.C0 * CFrame.Angles(0, 0, math.rad(80))
	end
end

-- an arm up, waving people along (raisedArm keeps where it was: it comes down with the rest)
local function wave(model: Model)
	local torsoPart = model:FindFirstChild("Torso")
	local shoulder = torsoPart and torsoPart:FindFirstChild("Left Shoulder") :: Motor6D?
	if shoulder and not raisedArm[model] then
		raisedArm[model] = shoulder.C0
		shoulder.C0 = shoulder.C0 * CFrame.Angles(0, 0, math.rad(-150))
	end
end

-- somebody worth stopping for (server/HunterLive/CrownStreet): out of their way first if they are in
-- it, then a look, sometimes with a phone up, and on with their walk
function Npcs.regard(c: any, at: Vector3, aside: Vector3?, seconds: number, film: boolean?)
	local root = c.model.PrimaryPart
	if not root or c.state ~= "walk" or c.hum.Health <= 0 then
		return
	end
	Npcs.wake(c)
	-- (who sits or stands at something stays there, and turns their head)
	if c.plan and Npcs.life then
		Npcs.life.gaze(c, at, seconds, nil)
		return
	end
	c.state, c.danger, c.until_ = "film", at, os.clock() + seconds
	c.target = root.Position + (aside or Vector3.zero)
	c.hum.WalkSpeed = 9
	if film then
		phone(c.model)
	end
	if aside then
		animate(c.model, "walk")
	end
end

-- THE WAY DOWN THE STREETS for whoever runs: corner to corner along the walking graph (Map.links), so never
-- against a house and never through a Gate's ring. One search from a corner serves everybody who sets
-- off from it (`shared`: one table an incident).
--   to: a shelter to make for; nil: as far from `danger` as a run of FAR studs gets them
--   gives the points in order, or nil (no graph here, or no corner they can get to)
local FAR = 330
local function clearOf(a: Vector3, b: Vector3, danger: Vector3): boolean
	if not pathClear(a, b) then
		return false
	elseif flatDist(a, danger) < Npcs.CLEAR then
		return (a.X - danger.X) * (b.X - a.X) + (a.Z - danger.Z) * (b.Z - a.Z) >= 0 -- (in it: only outward)
	end
	return segDist(a, b, danger) >= Npcs.CLEAR
end
local function reach(waypoints: { Vector3 }, links: { { number } }, start: number, danger: Vector3): any
	local dist, prev, done = { [start] = 0 } :: any, {} :: any, {} :: any
	while true do
		local i, d = nil :: number?, FAR
		for k, v in dist do
			if not done[k] and v < d then
				i, d = k, v
			end
		end
		if not i then
			return { dist = dist, prev = prev, done = done }
		end
		done[i] = true
		for _, j in links[i] or {} do
			if waypoints[j] and not done[j] then
				local to = d + flatDist(waypoints[i], waypoints[j])
				if to < (dist[j] or FAR) and clearOf(waypoints[i], waypoints[j], danger) then
					dist[j], prev[j] = to, i
				end
			end
		end
	end
end
local function streetWay(waypoints: { Vector3 }, links: { { number } }, from: Vector3, danger: Vector3, to: Vector3?, shared: any): { Vector3 }?
	local Map = cityMap()
	local function open(a: Vector3, b: Vector3, margin: number): boolean
		if not (Map and type(Map.lineOpen) == "function") then
			return true
		end
		local ok, is = pcall(Map.lineOpen, a, b, margin)
		return not ok or is == true
	end
	local now = flatDist(from, danger)
	local near = {}
	for i, p in waypoints do
		local d = flatDist(from, p)
		if d < 100 then
			table.insert(near, { i = i, s = d - (flatDist(p, danger) - now) * 0.7 })
		end
	end
	table.sort(near, function(a, b)
		return a.s < b.s
	end)
	for k = 1, math.min(#near, 8) do
		local start = near[k].i
		if clearOf(from, waypoints[start], danger) and open(from, waypoints[start], 0.8) then
			local r = shared.from[start]
			if not r then
				r = reach(waypoints, links, start, danger)
				shared.from[start] = r
			end
			local best, score = nil :: number?, -math.huge
			for j in r.done do
				local v = -math.huge
				if to then
					local g = flatDist(waypoints[j], to)
					if g < 70 and -(r.dist[j] + g) > score and clearOf(waypoints[j], to, danger) and open(waypoints[j], to, 0.8) then
						v = -(r.dist[j] + g)
					end
				else
					local d = flatDist(waypoints[j], danger)
					if d > 110 and d > now + 20 then
						v = math.min(d, 240) - r.dist[j] * 0.3 - 24 * (shared.reserved[j] or 0)
					end
				end
				if v > score then
					best, score = j, v
				end
			end
			if best then
				if not to then
					shared.reserved[best] = (shared.reserved[best] or 0) + 1
				end
				local way, j = {}, best :: number?
				while j do
					-- (each a step to one side of the next, so that nobody runs in single file)
					table.insert(way, 1, waypoints[j] + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)))
					j = r.prev[j]
				end
				if to then
					table.insert(way, to)
				end
				-- (a corner they can see past isn't run to first)
				while #way > 1 and flatDist(from, way[2]) < 120 and clearOf(from, way[2], danger) and open(from, way[2], 1) do
					table.remove(way, 1)
				end
				return way
			end
		end
	end
	return nil
end
Npcs.streetWay = streetWay

-- a civilian reacts to an incident at `pos` (radius r)
-- (each one stops and looks up at it first, the nearest soonest, and only then runs: startT)
function Npcs.react(pos: Vector3, radius: number, shelters: { Vector3 }, waypoints: { Vector3 })
    local reserved={}
	local life = Npcs.life
	local links = linksFor(waypoints)
	local shared = { reserved = {}, from = {} }
	-- (off they go: down the streets, to a shelter or just away. false: no way there)
	local function off(c: any, at: Vector3, to: Vector3?): boolean
		c.way = if links then streetWay(waypoints, links, at, pos, to, shared) else nil
		if c.way then
			c.target = table.remove(c.way, 1)
		end
		return c.way ~= nil
	end
	-- (the nearest shelters that aren't at the Gate, one after the other)
	local function toShelter(c: any, at: Vector3, apart: number): boolean
		local list = {}
		for _, s in shelters do
			if (s - pos).Magnitude > apart and flatDist(s, at) < 260 then
				table.insert(list, s)
			end
		end
		table.sort(list, function(a, b)
			return flatDist(a, at) < flatDist(b, at)
		end)
		for k = 1, math.min(3, #list) do
			if off(c, at, list[k]) then
				return true
			end
		end
		return off(c, at)
	end
	for _, c in Npcs.civilians do
		local root = c.model.PrimaryPart
		if root and c.hum.Health > 0 and (root.Position - pos).Magnitude < radius and c.state == "walk" then
			local d = (root.Position - pos).Magnitude
			Npcs.wake(c)
			local first = life ~= nil and d < Npcs.RUN_FROM and c.temper == "film"
			c.thenAs, c.ranTill = nil, nil
			if life then
				life.drop(c)
				local wait = 0.25 + d / 130 + rng:NextNumber(0, 0.7)
				-- (one who guides people doesn't stand and stare: the arm is up at once)
				c.startT = if c.temper == "guide" then nil else os.clock() + wait
				c.aside, c.goTo = nil, nil
				life.lookAt(c, pos + Vector3.new(0, 8, 0), os.clock() + wait + (if (c.temper == "film" and not first) or c.temper == "freeze" then 9 else 0.3))
				if d < 80 or rng:NextNumber() < 0.4 then
					life.once(c, if d > 40 and rng:NextNumber() < 0.4 then "point" else "start")
				end
				c.hum:MoveTo(root.Position)
			end
			c.danger = pos
			if c.temper == "flee" or c.temper == "help" or first then
				-- away from it, as far as the city goes
				if first then
					c.thenAs, c.ranTill = c.temper, os.clock() + 8 + rng:NextNumber(0, 1.5)
				end
				local away = (root.Position - pos)
				away = Vector3.new(away.X, 0, away.Z)
				if away.Magnitude < 1 then
					away = Vector3.new(1, 0, 0)
				end
				c.state = if first then "flee" else c.temper
				-- (down the streets: a point of the city's walking graph well away from it, or
				-- straight away where there's no graph)
				if not off(c, root.Position) then
					local refuge = if links then refugeFrom(waypoints, root.Position, pos, reserved) else nil
					c.target = refuge or root.Position + away.Unit * rng:NextNumber(120, 200)
				end
				c.hum.WalkSpeed = rng:NextNumber(16, 21)
				animate(c.model, "run")
			elseif c.temper == "freeze" then
				c.state = "freeze"
				c.hum:MoveTo(root.Position)
				animate(c.model, "idle")
			elseif c.temper == "shelter" then
				local best, bd = nil, math.huge
				for _, s in shelters do
					local d = (s - root.Position).Magnitude
					if d < bd and (s - pos).Magnitude > 30 and pathClear(root.Position, s) and segDist(root.Position, s, pos) >= Npcs.CLEAR then
						best, bd = s, d
					end
				end
				if not best then
					best = if linksFor(waypoints) then refugeFrom(waypoints, root.Position, pos, reserved) else nil
				end
				c.state = "shelter"
				local away = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
				if not toShelter(c, root.Position, 30) then
					c.target = best or root.Position + (if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)) * 140
				end
				c.hum.WalkSpeed = rng:NextNumber(14, 18)
				animate(c.model, "run")
			elseif c.temper == "calm" then
				-- no running: a steady walk away, down the streets
				c.state = "calm"
				local refuge = if linksFor(waypoints) then refugeFrom(waypoints, root.Position, pos, reserved) else nil
				local away = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
				if not off(c, root.Position) then
					c.target = refuge or root.Position + (if away.Magnitude > 0 then away.Unit else Vector3.new(1, 0, 0)) * 140
				end
				c.hum.WalkSpeed = rng:NextNumber(9, 11)
				animate(c.model, "walk")
			elseif c.temper == "guide" then
				-- to the nearest shelter away from it, an arm up, calling the people near along
				local best, bd = nil, math.huge
				for _, s in shelters do
					local d = (s - root.Position).Magnitude
					if d < bd and (s - pos).Magnitude > 40 and pathClear(root.Position, s) and segDist(root.Position, s, pos) >= Npcs.CLEAR then
						best, bd = s, d
					end
				end
				c.state = "guide"
				local away = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z)
				if not toShelter(c, root.Position, 40) then
					c.target = best or (if linksFor(waypoints) then refugeFrom(waypoints, root.Position, pos, reserved) else nil) or root.Position + (if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, 1)) * 120
				end
				c.hum.WalkSpeed = rng:NextNumber(11, 13)
				c.led = 0
				c.waved = true
				wave(c.model)
				animate(c.model, "walk")
			elseif c.temper == "film" then
				c.state = "film"
				local dir = (root.Position - pos)
				dir = Vector3.new(dir.X, 0, dir.Z)
				c.target = pos + (if dir.Magnitude > 0 then dir.Unit else Vector3.new(1, 0, 0)) * rng:NextNumber(Npcs.CLEAR + 6, Npcs.CLEAR + 20)
				-- (from their own side of it, on open ground: one with a wall between films from where they are)
				local Map = cityMap()
				if Map and type(Map.lineOpen) == "function" then
					local okL, open = pcall(Map.lineOpen, root.Position, c.target, 1)
					if okL and not open then
						c.target = if (root.Position - pos).Magnitude >= Npcs.CLEAR + 4 then root.Position else root.Position + (if dir.Magnitude > 0 then dir.Unit else Vector3.new(1, 0, 0)) * 30
					end
				end
				c.hum.WalkSpeed = 8
				phone(c.model)
				animate(c.model, "walk")
			end
			c.until_ = os.clock() + rng:NextNumber(40, 80)
			if c.startT then
				c.startAs = if c.hum.WalkSpeed > 13.5 then "run" else "walk"
				animate(c.model, "idle")
			end
		end
	end
	if life then
		life.opened(pos, radius)
	end
end

-- far enough, and out of breath: they stop and turn round to it, and some get a phone out
local function halt(c: any, root: any)
	local as = c.thenAs
	c.thenAs, c.ranTill, c.way = nil, nil, nil
	c.target = root.Position
	c.hum:MoveTo(root.Position)
	animate(c.model, "idle")
	local d = c.danger
	if d and (Vector3.new(d.X, root.Position.Y, d.Z) - root.Position).Magnitude > 1 then
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(d.X, root.Position.Y, d.Z))
	end
	if as == "film" then
		c.state = "film"
		phone(c.model)
	elseif Npcs.life and not c.act then
		c.act = "puff" -- (hands on their knees)
		c.model:SetAttribute("Doing", "puff")
	end
end

-- a frozen civilian snapped out of it (a player helped them): they run now
function Npcs.unfreeze(c: any)
	if c.state ~= "freeze" or not c.danger then
		return false
	end
	local root = c.model.PrimaryPart
	if not root then
		return false
	end
	local away = (root.Position - c.danger)
	away = Vector3.new(away.X, 0, away.Z)
	c.state = "flee"
	local Map = cityMap()
	local links = if Map then linksFor(Map.waypoints) else nil
	c.way = if links then streetWay(Map.waypoints, links, root.Position, c.danger, nil, { reserved = {}, from = {} }) else nil
	local refuge = if c.way then table.remove(c.way, 1) elseif Map and #Map.waypoints > 0 then refugeFrom(Map.waypoints, root.Position, c.danger) else nil
	c.target = refuge or root.Position + (if away.Magnitude > 0 then away.Unit else Vector3.new(1, 0, 0)) * 160
	c.hum.WalkSpeed = 18
	animate(c.model, "run")
	return true
end

function Npcs.calm()
	for _, c in Npcs.civilians do
		if c.state ~= "walk" and c.state ~= "down" then
			c.until_ = math.min(c.until_, os.clock() + rng:NextNumber(3, 12))
		end
	end
end

-- where the players are (a civilian nobody is near stands still: the city is big)
local function playersAt(): { Vector3 }
	local out = {}
	pcall(function()
		for _, player in Players:GetPlayers() do
			local ch = player.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") then
				table.insert(out, hrp.Position)
			end
		end
	end)
	return out
end
local function awake(at: Vector3, people: { Vector3 }): boolean
	for _, p in people do
		if (p - at).Magnitude < Npcs.AWAKE then
			return true
		end
	end
	return false
end

-- ASLEEP: nobody is near enough to see them. A Humanoid that only stands there is still moved, balanced and felt
-- for the floor by the server every step, and most of the city's people are far from everybody (all of them, while
-- you are in a Gate). So one nobody is near is held still, with no steps and no animation of its own, and is
-- let go again within a quarter of a second of somebody coming, or of anything happening to them.
local function rest(c: any, root: any)
	if c.slept or c.held or root.Anchored then
		return
	end
	c.slept = true
	for _, t in trackCache[c.model] or {} do
		pcall(function()
			t:Stop(0)
		end)
	end
	root.Anchored = true
	pcall(function()
		c.hum.EvaluateStateMachine = false
	end)
end
function Npcs.wake(c: any)
	if not c.slept then
		return
	end
	c.slept = nil
	c.goTo = nil -- (whatever way they were told before: told again)
	pcall(function()
		c.hum.EvaluateStateMachine = true
	end)
	local root = c.model.PrimaryPart
	if root then
		root.Anchored = false -- (and it stays the server's: Npcs.keep)
	end
end

-- whatever it was is over: they put the phone away and walk on
local Downed_: any = nil
local function downed(): any
	Downed_ = Downed_ or require(script.Parent:WaitForChild("Downed"))
	return Downed_
end
function Npcs.settleDown(c: any)
	c.state = "walk"
	c.thenAs, c.ranTill, c.way = nil, nil, nil
	if c.act == "puff" then
		c.act = nil
		c.model:SetAttribute("Doing", nil)
	end
	c.target, c.startT = nil, nil
	c.hum.WalkSpeed = rng:NextNumber(6, 9)
	local ph = c.model:FindFirstChild("Phone")
	if ph then
		ph:Destroy()
	end
	local pm = c.model:FindFirstChild("PhoneMesh")
	if pm then
		pm:Destroy()
	end
	-- the arm comes back down (the right one held a phone; the left one waved)
	local was = raisedArm[c.model]
	local torsoPart = c.model:FindFirstChild("Torso")
	local shoulder = torsoPart and torsoPart:FindFirstChild(if c.waved then "Left Shoulder" else "Right Shoulder") :: Motor6D?
	if was and shoulder then
		shoulder.C0 = was
	end
	raisedArm[c.model] = nil
	c.waved = nil
	c.led = nil
	animate(c.model, "walk")
end

-- one step of every civilian (called ~4 times a second)
function Npcs.stepCivilians(waypoints: { Vector3 })
	if #waypoints == 0 then
		return
	end
	local now = os.clock()
	local links = linksFor(waypoints)
	local people = playersAt()
	local life = Npcs.life
	for _, c in Npcs.civilians do
		local root = c.model.PrimaryPart
		if not root or not c.model.Parent then
			continue
		end
		if life and c.state ~= "walk" and (c.plan or c.aside or c.hands) then
			life.drop(c) -- (somebody told them to do something else)
			life.hands(c, nil)
			c.aside = nil
		end
		if c.slept and (c.state ~= "walk" or awake(root.Position, people)) then
			Npcs.wake(c)
		end
		if c.state == "down" then
			-- knocked down in a break: carried off by paramedics (they come back later)
			if now > c.until_ - 2 and not c.faded then
				Npcs.fade(c) -- (nobody helped them up: the paramedics are there)
			end
			if now > c.until_ then
				downed().drop(c)
				downed().clear(c.model)
				c.faded = nil
				c.hum.Health = c.hum.MaxHealth
				c.state = "walk"
				-- (no PivotTo offline: the tests' models are moved part by part)
				c.wp = if c.near then nearestWaypoint(waypoints, c.near) else startPoint(waypoints)
				c.target = nil
				local to = CFrame.new(waypoints[c.wp] + Vector3.new(0, 3, 0))
				if not pcall(function()
					c.model:PivotTo(to)
				end) then
					local from = root.CFrame
					for _, d in c.model:GetDescendants() do
						if d:IsA("BasePart") then
							d.CFrame = to * from:ToObjectSpace(d.CFrame)
						end
					end
				end
				for _, p in c.model:GetDescendants() do
					if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
						-- back to what it was (a lens stays see-through; a part under a mesh stays hidden)
						local base = p:GetAttribute("BaseT")
						p.Transparency = if type(base) == "number" then base else 0
					end
				end
				c.hum.PlatformStand = false
				animate(c.model, "walk")
			end
			continue
		end
		if c.state ~= "walk" and now > c.until_ then
			Npcs.settleDown(c)
		end
		if c.state == "walk" then
			-- (nobody near: stand still, and save the server the walking)
			if not awake(root.Position, people) then
				if life and c.plan then
					life.drop(c)
				end
				if c.target and not c.resting then
					c.resting = true
                    animate(c.model,"idle")
					c.hum:MoveTo(root.Position)
				end
				rest(c, root)
				continue
			end
			if c.resting then animate(c.model,"walk") end
            c.resting = false
			if life and life.turn(c, now) then
				continue
			end
			-- (a walker in a Gate's ring, or about to cross one, steps back out of it first, the
			-- shortest way out, and picks its streets again from there)
			local inRing = nil
			for _, d in Npcs.dangers do
				if flatDist(root.Position, d.pos) < d.r + 4 then
					inRing = d
					break
				end
			end
			if inRing then
				local out = Vector3.new(root.Position.X - inRing.pos.X, 0, root.Position.Z - inRing.pos.Z)
				out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(1, 0, 0)
				local to = inRing.pos + out * (inRing.r + 24)
				c.target = Vector3.new(to.X, root.Position.Y, to.Z)
				c.wp = nil
				c.hum:MoveTo(c.target)
				continue
			end
			if c.target and next(Npcs.dangers) ~= nil and not pathClear(root.Position, c.target) then
				c.target = nil
				c.wp = nil
			end
			if not c.target then
				-- (back to the graph: from the point nearest where it stands, by a way clear of the Gates)
				if links and not (c.wp and (waypoints[c.wp] - root.Position).Magnitude < 40) then
					c.wp = nearestWaypoint(waypoints, root.Position)
					if next(Npcs.dangers) ~= nil and not pathClear(root.Position, waypoints[c.wp]) then
						local best, bd = nil, math.huge
						for i, p in waypoints do
							local d = (p - root.Position).Magnitude
							if d < bd and d < 200 and spotClear(p, 8) and pathClear(root.Position, p) then
								best, bd = i, d
							end
						end
						if not best then
							-- (no clear street from here: a walk on, away from the nearest Gate)
							local near, nd = nil, math.huge
							for _, d in Npcs.dangers do
								local dd = flatDist(root.Position, d.pos)
								if dd < nd then
									near, nd = d, dd
								end
							end
							local out = if near then Vector3.new(root.Position.X - near.pos.X, 0, root.Position.Z - near.pos.Z) else Vector3.new(1, 0, 0)
							out = if out.Magnitude > 0.1 then out.Unit else Vector3.new(1, 0, 0)
							c.wp = nil
							c.target = root.Position + out * 60
							c.hum:MoveTo(c.target)
							continue
						end
						c.wp = best
					end
				end
				c.target = waypoints[c.wp or rng:NextInteger(1, #waypoints)]
			elseif (Vector3.new(root.Position.X - c.target.X, 0, root.Position.Z - c.target.Z)).Magnitude < 4 then
				local nxt = nextWaypoint(c, waypoints, links)
				c.prevWp = c.wp
				c.wp = nxt
				c.target = waypoints[nxt]
			end
			if not life then
				c.hum:MoveTo(c.target)
				continue
			end
			life.go(c, c.target, now)
			-- (two seconds on the spot: something is in the way. The other way round, then)
			if now - (c.pacedT or 0) > 2 then
				if c.paced and now - (c.pacedT or 0) < 3 and flatDist(root.Position, c.paced) < 1.2 then
					c.stuck = (c.stuck or 0) + 1
					local side = root.CFrame.RightVector * (if c.stuck % 2 == 0 then 6 else -6) - root.CFrame.LookVector * 3
					c.aside = { to = root.Position + Vector3.new(side.X, 0, side.Z), till = now + 1.1, speed = c.hum.WalkSpeed }
					if c.stuck >= 2 then
						c.wp, c.prevWp, c.target, c.stuck = c.prevWp, nil, nil, 0
					end
				end
				c.paced, c.pacedT = root.Position, now
			end
		elseif c.state == "flee" or c.state == "help" or c.state == "shelter" or c.state == "film" or c.state == "calm" or c.state == "guide" then
			if c.startT then
				if now < c.startT then
					continue -- (still looking up at it)
				end
				c.startT = nil
				animate(c.model, c.startAs or "run")
			end
			if c.thenAs and now > (c.ranTill or 0) then
				halt(c, root)
			end
			if c.target then
				-- (round the next corner before they've stopped at this one, as soon as the way is open)
				local ahead = c.way and c.way[1]
				if ahead then
					local left = flatDist(root.Position, c.target)
					local Map = cityMap()
					if left < 3 or (left < c.hum.WalkSpeed * 0.6 and (not (Map and Map.lineOpen) or Map.lineOpen(root.Position, ahead, 0.8))) then
						c.target = table.remove(c.way, 1)
					end
				end
				-- (a second on the spot: something's in the way. Round it)
				if now - (c.pacedT or 0) > 1 then
					if c.paced and now - (c.pacedT or 0) < 2 and flatDist(root.Position, c.paced) < 1 and flatDist(root.Position, c.target) > 5 then
						c.stuck = (c.stuck or 0) + 1
						local side = root.CFrame.RightVector * (if c.stuck % 2 == 0 then 8 else -8) - root.CFrame.LookVector * 2
						c.round, c.roundT = root.Position + Vector3.new(side.X, 0, side.Z), now + 0.7
					end
					c.paced, c.pacedT = root.Position, now
				end
				c.hum:MoveTo(if c.round and now < (c.roundT or 0) then c.round else c.target)
				if (root.Position - c.target).Magnitude < 4 and not (c.way and c.way[1]) then
					if c.state == "film" and c.danger then
						root.CFrame = CFrame.lookAt(root.Position, Vector3.new(c.danger.X, root.Position.Y, c.danger.Z))
						animate(c.model, "idle")
					elseif c.state == "shelter" or c.state == "calm" or c.state == "guide" then
						animate(c.model, "idle")
					elseif not c.act then
						halt(c, root) -- (they got there: nobody runs on the spot)
					end
				end
			end
			-- a guide waves the people near along to the shelter it's making for (a few at most)
			if c.state == "guide" and c.target and (c.led or 0) < 6 then
				for _, o in Npcs.civilians do
					local orr = o.model.PrimaryPart
					if o ~= c and orr and (o.state == "walk" or o.state == "freeze" or o.state == "film") and (orr.Position - root.Position).Magnitude < 16 then
						o.state = "shelter"
						o.danger = c.danger
						o.target = c.target + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
						o.way = if c.way then table.clone(c.way) else nil
						o.until_ = c.until_
						o.hum.WalkSpeed = rng:NextNumber(10, 13)
						animate(o.model, "walk")
						c.led = (c.led or 0) + 1
						if c.led >= 6 then
							break
						end
					end
				end
			end
			-- helpers pull frozen people along with them
			if c.state == "help" then
				for _, o in Npcs.civilians do
					if o.state == "freeze" and o.model.PrimaryPart and (o.model.PrimaryPart.Position - root.Position).Magnitude < 14 then
						Npcs.unfreeze(o)
					end
				end
			end
		end
	end
end

-- a civilian knocked down by a monster (no gore: they fall limp, and anybody can help them up for a while:
-- server/HunterLive/Downed. Nobody does: they fade, and paramedics take them)
Npcs.CIVIL_FOR = 25
function Npcs.knockDown(c: any)
	if c.state == "down" or downed().rising(c.model) then
		return
	end
	Npcs.wake(c)
	c.state = "down"
	c.hum.PlatformStand = true
	c.until_ = os.clock() + Npcs.CIVIL_FOR
	animate(c.model, "idle")
	local D = downed()
	local lies = D.lay(c.model)
	if lies then
		D.offer({
			key = c, model = c.model, name = c.name or "Passer-by", folk = true, parent = c.model.Parent,
			at = lies.Position - Vector3.new(0, 2.8, 0), total = Npcs.CIVIL_FOR, hold = 2,
			can = function(): boolean
				return c.state == "down" and not c.faded
			end,
			done = function(helper: any)
				D.drop(c)
				D.raise(c.model)
				c.hum.PlatformStand = false
				-- (up, a word of thanks, and on their way)
				c.state, c.until_ = "helped", os.clock() + 3.2
				c.model:SetAttribute("Doing", nil)
				if D.onHelped then
					pcall(D.onHelped, helper, c, nil)
				end
			end,
		})
	end
end
function Npcs.fade(c: any)
	c.faded = true
	for _, p in c.model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			if p:GetAttribute("BaseT") == nil then
				p:SetAttribute("BaseT", p.Transparency)
			end
			p.Transparency = math.max(p.Transparency, 0.5)
		end
	end
end

-- ── responders: police, the Association's team, Hunters ──────────────────
local POLICE_LOOK = { skin = "light", face = "stern", top = "uniform", topColor = "navy", trim = "white", bottom = "slacks", bottomColor = "navy", shoes = "boots", extra = "cap", hair = 0, hairDye = "jet", armor = "vest", armorColor = "navy", weapon = "none" }
local STAFF_LOOK = { skin = "fair", face = "focused", top = "suit", topColor = "white", trim = "royal", bottom = "slacks", bottomColor = "charcoal", shoes = "dress", extra = "earpiece", hair = 0, hairDye = "dark_brown", armor = "none", weapon = "none" }

-- a weapon somebody of that class would carry, at any rarity (the Journal's legendary arms are one of
-- a kind: a passing Hunter never carries one)
local arms: { [string]: { any } } = {}
local function armFor(class: string?): any
	local key = class or "any"
	if arms[key] == nil then
		local Weapons = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Weapons")) :: any
		local list = {}
		for _, w in Weapons.list do
			if not w.unique and (class == nil or w.class == class) then
				table.insert(list, w)
			end
		end
		arms[key] = if #list > 0 or class == nil then list else (armFor(nil) and arms.any)
	end
	local list = arms[key]
	return { base = list[rng:NextInteger(1, #list)].id, stars = rng:NextInteger(1, 3), shiny = rng:NextNumber() < 0.05 }
end

-- `look`: who this is (else somebody of the crowd). They carry the weapon they are known with; anybody
-- else one of their class's. `class`: what a Hunter with no look of their own is.
function Npcs.responder(kind: string, at: Vector3, face: Vector3, look: any?, class: string?): any
	local l, sig = look, nil
	local item = nil
	if kind == "hunter" and not (l and l.weapon and l.weapon ~= "none") then
		class = class or Looks.CLASSES[rng:NextInteger(1, #Looks.CLASSES)].id
		item = armFor(class)
	end
	if not l then
		if kind == "police" then
			l, sig = crowdLook("police", POLICE_LOOK, { civilian = true, uniform = true })
		elseif kind == "staff" then
			l, sig = crowdLook("staff", STAFF_LOOK, { civilian = true, uniform = true, mixed = true, staff = true })
		elseif kind == "civilian" then
			l, sig = crowdLook("civ", nil, { civilian = true, crowd = true, mixed = true }) -- (people an island arc brings home)
		else
			l, sig = crowdLook("hunter", nil, { class = class, crowd = true, mixed = true })
		end
	end
	local model = spawnRig(l, at, if kind == "hunter" then "Hunter" elseif kind == "police" then "Police Officer" elseif kind == "civilian" then "Citizen" else "Association Staff", kind ~= "hunter", item)
	local root = model.PrimaryPart :: BasePart
	local here = root.CFrame.Position
	root.CFrame = CFrame.lookAt(here, Vector3.new(face.X, here.Y, face.Z))
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.WalkSpeed = if kind == "hunter" then 20 else 12
	if kind == "hunter" and Npcs.solid then
		-- (those a Gravecaller raised walk through them, as through a player: Hunter/Steady, Risen)
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") and d.CanCollide and d.CollisionGroup == "Default" then
				d.CollisionGroup = Npcs.solid
			end
		end
	end
	hum.MaxHealth = if kind == "hunter" then 600 else 100
	hum.Health = hum.MaxHealth
	animate(model, "idle")
	local r = { kind = kind, model = model, hum = hum, target = nil, cool = 0, sig = sig }
	table.insert(Npcs.responders, r)
	return r
end

-- where a responder stands round a Gate at `base`: `spotAt(radius, k)` gives the open spot for the
-- k-th of n round it (server/HunterLive's ring, by Map.standSpot); tried a little further round,
-- nearer and further out until it is SPACING clear of everyone in `taken` and not in the portal
-- (standSpot's last resort is the Gate's own centre)
Npcs.SPACING = 4.5
function Npcs.spreadSpot(base: Vector3, radius: number, n: number, k: number, taken: { Vector3 }, spotAt: (number, number) -> Vector3): Vector3
	local first = nil
	for _, shift in { 0, 0.5, 0.25, 0.75, 0.125, 0.375, 0.625, 0.875 } do
		for _, f in { 1, 0.8, 1.2, 0.6 } do
			local at = spotAt(radius * f, k + shift)
			if Vector3.new(at.X - base.X, 0, at.Z - base.Z).Magnitude >= math.min(10, radius * 0.5) then
				first = first or at
				local clear = true
				for _, q in taken do
					if Vector3.new(q.X - at.X, 0, q.Z - at.Z).Magnitude < Npcs.SPACING then
						clear = false
						break
					end
				end
				if clear then
					return at
				end
			end
		end
	end
	-- (nowhere open and clear: out along its own angle, beside the others rather than on them)
	local a = (k / n) * math.pi * 2 + #taken * 0.4
	return first or (base + Vector3.new(math.cos(a) * radius, 0.7, math.sin(a) * radius))
end

-- a police officer or one of the Association's staff at a Gate: set down on the street where the
-- scene puts them (their feet on the ground, not floating or sunk), facing `face`, and held there
-- (the root anchored: nobody shoves them into a pile, they never slide, tip over or jitter; the
-- idle still plays). `groundY` is the street's height when there is nothing to look down at.
Npcs.STAND = 3 -- a rig's root stands this far above its feet
function Npcs.plant(r: any, face: Vector3?, groundY: number?): boolean
	local model = r and r.model
	local root = model and model.PrimaryPart
	if not root then
		return false
	end
	local at = root.CFrame.Position
	local y = groundY
	pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { folder }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(skip, p.Character)
			end
		end
		params.FilterDescendantsInstances = skip
		local from = Vector3.new(at.X, math.max(at.Y, groundY or at.Y) + 4, at.Z)
		local hit = workspace:Raycast(from, Vector3.new(0, -24, 0), params)
		if hit then
			y = hit.Position.Y
		end
	end)
	local pos = Vector3.new(at.X, (y or (at.Y - Npcs.STAND)) + Npcs.STAND, at.Z)
	local look = face and Vector3.new(face.X, pos.Y, face.Z)
	local cf = if look and (look - pos).Magnitude > 0.1 then CFrame.lookAt(pos, look) else CFrame.new(pos) * (root.CFrame - root.CFrame.Position)
	root.Anchored = false
	root.CFrame = cf
	root.Anchored = true
	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
	end)
	r.planted = true
	return true
end

function Npcs.removeResponder(r: any)
	local i = table.find(Npcs.responders, r)
	if i then
		table.remove(Npcs.responders, i)
	end
	if r.sig then
		crowdTaken[r.sig] = nil -- (gone: someone may look like them again)
	end
	if r.model then
		r.model:Destroy()
	end
end

-- ── monsters ──
-- About 180 kinds in 40 families (Hunter/Monsters, through server/HunterLive/Monsters), each with
-- its own body and joints; how they fight is server/HunterLive/MonsterAI.
local Monsters = require(script.Parent:WaitForChild("Monsters"))
local MonsterAI = require(script.Parent:WaitForChild("MonsterAI"))
Npcs.Monsters = Monsters
Npcs.MonsterAI = MonsterAI
-- (the old one-a-rank table, kept for anything that reads it: the first kind of each rank)
Npcs.MONSTER = {}
for r = 1, 6 do
	Npcs.MONSTER[r] = Monsters.DEFS[Monsters.KINDS[r][1]]
end
function Npcs.monsterModel(rank: number, kind: string?): (Model, Humanoid)
	return Monsters.build(kind or Monsters.KINDS[math.clamp(rank, 1, 6)][1])
end

-- A Gate lets out one family: the first kind out of it names the family, and the rest follow
-- that family's pack for the Gate's rank (Monsters.packFor: fighters, a shaman or an archer,
-- the leader if it has one, weaker kin), whatever kinds the caller asks for after.
Npcs.packs = {} :: { [number]: { seq: { string }, i: number } }
local PACK_LEN = 16
local summonsLive = 0

local function putAt(model: Model, cf: CFrame)
	local ok = pcall(function()
		model:PivotTo(cf)
	end)
	if not ok and model.PrimaryPart then
		-- (no PivotTo offline: move the root, and every part with it)
		local from = model.PrimaryPart.CFrame
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CFrame = cf * from:ToObjectSpace(d.CFrame)
			end
		end
	end
end
local function place(model: Model, at: Vector3, size: number)
	-- (its pivot is its root: lift it so it starts above the street, never under it)
	putAt(model, CFrame.new(at + Vector3.new(rng:NextNumber(-3, 3), 4 * size + 1, rng:NextNumber(-3, 3))))
end
-- IT LOOKS AT YOU AS YOU COME IN. Everything is made looking down -Z, and a Gate is walked down -Z: every pack, every
-- guardian and every boss stood with its back to the door, and a boss's whole arrival was filmed from behind it
function Npcs.face(model: any, to: Vector3): boolean
	local root = model and model.PrimaryPart
	if not root then
		return false
	end
	local at = root.Position
	local way = Vector3.new(to.X - at.X, 0, to.Z - at.Z)
	if way.Magnitude < 1 then
		return false
	end
	putAt(model, CFrame.lookAt(at, at + way))
	return true
end

-- spawn one monster of a break. `kind` is what the caller would like; for an incident it is
-- only honoured for the first one out (or always, with exact = true: tests, admin tools).
function Npcs.spawnMonster(rank: number, at: Vector3, incidentId: number, kind: string?, exact: boolean?): any
	local r = math.clamp(rank, 1, 6)
	local list = Monsters.KINDS[r]
	if not exact and incidentId then
		local pack = Npcs.packs[incidentId]
		if not pack then
			local first = if kind and Monsters.DEFS[kind] and Monsters.DEFS[kind].rank == r then kind else list[rng:NextInteger(1, #list)]
			pack = {
				seq = Monsters.packFor(first, r, PACK_LEN, function(a, b)
					return rng:NextInteger(a, b)
				end),
				i = 0,
			}
			Npcs.packs[incidentId] = pack
		end
		pack.i += 1
		kind = pack.seq[(pack.i - 1) % #pack.seq + 1]
	end
	kind = if kind and Monsters.DEFS[kind] then kind else list[rng:NextInteger(1, #list)]
	local def = Monsters.DEFS[kind :: string]
	local model, hum = Monsters.copy(kind :: string)
	place(model, at, def.size)
	streamWhole(model)
	model:SetAttribute("Incident", incidentId)
	model.Parent = folder
	Npcs.keep(model.PrimaryPart)
	pcall(function()
		(require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Steady")) :: any).plain(hum)
	end)
	-- (its own copy of the numbers: a special scales its blow through def.dmg for a moment)
	local m = { model = model, hum = hum, rank = def.rank, kind = kind, def = table.clone(def), incident = incidentId, cool = 0, target = nil, home = at }
	MonsterAI.prepare(m, os.clock())
	Npcs.footing.fit(m) -- (a wide or a long one: what it bumps into walls with, HunterLive/Footing)
	table.insert(Npcs.monsters, m)
	return m
end

-- something that came out of a Gate into the street: for this long the NPC Hunters leave the kill
-- to the players near it (Allies)
Npcs.LINE = 50
function Npcs.holdLine(m: any): any
	m.line = os.clock() + Npcs.LINE
	return m
end

-- a whole pack at once (what a break could call instead of choosing kinds itself)
function Npcs.spawnPack(rank: number, at: Vector3, incidentId: number, count: number): { any }
	local out = {}
	local pack = Npcs.streetPack()
	for _ = 1, count do
		local m = Npcs.spawnMonster(rank, at, incidentId)
		m.formation = pack
		table.insert(out, m)
	end
	return out
end
-- (one mind for those who come out into the street together: `m.formation`, server/HunterLive/PackMind)
function Npcs.streetPack(before: any?, guards: boolean?): any
	return MonsterAI.street(os.clock(), before, guards)
end

-- something a monster called up (or split into): it leaves no crystal, fades when its master's
-- Gate is done, and doesn't outlast a minute
function Npcs.spawnSummon(kind: string, at: Vector3, master: any): any?
	if summonsLive >= 24 or not Monsters.DEFS[kind] then
		return nil
	end
	if master.doubleRaid and Monsters.DEFS[kind].rank~=6 then kind="dragonkin" end
    local m = Npcs.spawnMonster(Monsters.DEFS[kind].rank, at - Vector3.new(0, 4 * Monsters.DEFS[kind].size + 1, 0) + Vector3.new(0, 2, 0), master.incident, kind, true)
	m.summoned = true
	m.master = master
	-- (it fights as one of those who called it: their turns, their eyes, the walls and pillars of their hall)
	local pack = master.formation
	if pack and not pack.plain and MonsterAI.Pack and not master.npcHunter then
		m.formation, m.leash, m.obstacles, m.ledge = pack, master.leash, master.obstacles, master.ledge
	end
    m.doubleRaid=master.doubleRaid
	m.expires = os.clock() + 60
	m.model:SetAttribute("Summoned", true)
	summonsLive += 1
	return m
end

function Npcs.removeMonster(m: any)
	local i = table.find(Npcs.monsters, m)
	if i then
		table.remove(Npcs.monsters, i)
		if m.summoned and not m.endless then
			summonsLive = math.max(0, summonsLive - 1)
		end
	end
	m.removed = true -- (a blow still on its way asks where it is: nowhere, H.monsterPos)
	if m.model then
		m.model:Destroy()
	end
	-- (the incident's last monster gone: forget its pack)
	if m.incident and Npcs.packs[m.incident] then
		local any = false
		for _, o in Npcs.monsters do
			if o.incident == m.incident then
				any = true
				break
			end
		end
		if not any then
			Npcs.packs[m.incident] = nil
		end
	end
end

-- whoever fights beside the Hunters in a Gate: its NPC party, and those a Gravecaller raised (`leads`: only
-- the one of each that a boss would turn to)
function Npcs.beside(inst: any, leads: boolean?): { any }
	local more = if Npcs.risen then Npcs.risen.inside(inst.id, leads) else nil
	if not more or #more == 0 then
		return inst.allies or {}
	end
	for _, r in inst.allies or {} do
		table.insert(more, r)
	end
	return more
end

-- the live FX channel (Remotes.HunterLive, created by the director before the city is built)
local fxEvent: RemoteEvent? = nil
local function fireFx(data: any)
	if not fxEvent then
		local shared = ReplicatedStorage:FindFirstChild("LifeSim")
		local remotes = shared and shared:FindFirstChild("Remotes")
		local ev = remotes and remotes:FindFirstChild("HunterLive")
		if ev and ev:IsA("RemoteEvent") then
			fxEvent = ev
		end
	end
	if fxEvent then
		fxEvent:FireAllClients(data)
	end
end
Npcs.fireFx = fireFx

local function rootOf(kind: string?, victim: any): BasePart?
	if kind == "player" then
		local ch = victim.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	return victim and victim.model and victim.model.PrimaryPart
end

-- everyone a monster's blow can reach in a circle: players walking the city, Hunters, civilians
function Npcs.targetsNear(pos: Vector3, radius: number): { any }
	local out = {}
	for _, player in Players:GetPlayers() do
		local ch = player.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = ch and ch:FindFirstChildOfClass("Humanoid")
		if hrp and h and h.Health > 0 and ch:GetAttribute("HunterLive") and (hrp.CFrame.Position - pos).Magnitude <= radius then
			table.insert(out, { kind = "player", victim = player, pos = hrp.CFrame.Position })
		end
	end
	for _, r in Npcs.responders do
		local rr = r.model and r.model.PrimaryPart
		if rr and r.hum.Health > 0 and r.kind == "hunter" and not r.knocked and (rr.CFrame.Position - pos).Magnitude <= radius then
			table.insert(out, { kind = "responder", victim = r, pos = rr.CFrame.Position })
		end
	end
	for _, c in Npcs.civilians do
		local cr = c.model and c.model.PrimaryPart
		if cr and c.state ~= "down" and c.state ~= "shelter" and (cr.CFrame.Position - pos).Magnitude <= radius then
			table.insert(out, { kind = "civilian", victim = c, pos = cr.CFrame.Position })
		end
	end
	-- (and whoever a Gravecaller raised: server/HunterLive/Risen)
	if Npcs.risen then
		for _, v in Npcs.risen.near(pos, radius) do
			table.insert(out, v)
		end
	end
	return out
end

-- the one context MonsterAI works with (one object: what's in flight reads its clock)
local Nav=require(script.Parent.Pursuit)
local Footing = require(script.Parent:WaitForChild("Footing"))
Npcs.footing = Footing
Npcs.nav=Nav
local aiCtx: any = {
    navigation=Nav,
	now = 0,
	onHit = function() end,
	targets = Npcs.targetsNear,
	-- (whoever a sleeping hall could notice: asked once a beat, for all of them. server/HunterLive/PackMind)
	hunters = function(): { any }
		local out = {}
		for _, player in Players:GetPlayers() do
			local ch = player.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local h = ch and ch:FindFirstChildOfClass("Humanoid")
			if hrp and h and h.Health > 0 and ch:GetAttribute("HunterLive") then
				table.insert(out, { kind = "player", victim = player, pos = hrp.CFrame.Position })
			end
		end
		for _, r in Npcs.responders do
			local rr = r.model and r.model.PrimaryPart
			if rr and r.hum.Health > 0 and r.kind == "hunter" and not r.knocked then
				table.insert(out, { kind = "responder", victim = r, pos = rr.CFrame.Position })
			end
		end
		return out
	end,
	allies = function(m: any, radius: number): { any }
		local out = {}
		local root = m.model.PrimaryPart
		if not root then
			return out
		end
		for _, o in Npcs.monsters do
			local orr = o.model.PrimaryPart
			if o ~= m and o.incident == m.incident and orr and o.hum.Health > 0 and (orr.CFrame.Position - root.CFrame.Position).Magnitude <= radius then
				table.insert(out, o)
			end
		end
		return out
	end,
	spawn = function(kind: string, at: Vector3, master: any): any?
		return Npcs.spawnSummon(kind, at, master)
	end,
	fx = fireFx,
	move = function(m: any, pos: Vector3)
		-- (a scene has it, HunterLive/Dungeon hold: it stays where it is filmed, whatever it had begun)
		if (m.filmUntil or 0) > os.clock() and m.model.PrimaryPart then
			pos = m.model.PrimaryPart.CFrame.Position
		end
		m.hum:MoveTo(if m.footing then Footing.keep(m, pos) else pos)
	end,
	-- (round the pillars of a hall: for those who only stroll about in it)
	steer = function(m: any, from: Vector3, goal: Vector3): Vector3
		return if m.obstacles or m.ledge then MonsterAI.steer(m, from, goal) else goal
	end,
	-- (the one a pack follows is a head taller than its kind)
	grow = function(m: any, by: number)
		m.model:ScaleTo(by)
		m.baseHip = m.hum.HipHeight
		Footing.fit(m)
	end,
	whereIs = function(kind: string?, victim: any): Vector3?
		local r = rootOf(kind, victim)
		return r and r.CFrame.Position
	end,
	rand = function(): number
		return rng:NextNumber()
	end,
}
Npcs.aiCtx = aiCtx

-- one monster's turn
local Watch = require(script.Parent:WaitForChild("MonsterWatch")) :: any
Npcs.watch = Watch
local watchTools: any = {
	keep = function(root: any)
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end,
	pace = MonsterAI.pace,
	fx = fireFx,
	-- (nothing between there and whoever it is after, and a floor to stand on)
	clear = function(at: Vector3, to: Vector3): boolean
		local ok, free = pcall(function()
			return Nav.visible(at + Vector3.new(0, 1, 0), to) and not Nav.visible(at, at - Vector3.new(0, 14, 0))
		end)
		return not ok or free
	end,
}
local function turn(m: any, now: number, onHit: (any, string, any) -> (), focusCount: { [any]: number })
	local root = m.model.PrimaryPart
	-- (nothing of the pack's stays on one that has fallen; one that gets up again can fall again)
	if m.unaware ~= nil then
		local down = m.hum.Health <= 0
		if down and not m.unminded then
			pcall(MonsterAI.unmind, m)
		end
		m.unminded = down
	end
	-- (what was called up goes when it's dead, when its time is up, or when its Gate is done;
	-- `endless`: a class trial's foes, who have no master and stay till they're put down)
	if m.summoned and not m.endless then
		local orphan = true
		for _, o in Npcs.monsters do
			if o.incident == m.incident and not o.summoned and o.hum.Health > 0 then
				orphan = false
				break
			end
		end
		if m.hum.Health <= 0 or now > (m.expires or math.huge) or orphan then
			if not m.goneAt then
				m.goneAt = now + 1.2
				if m.hum.Health > 0 then
					m.hum.Health = 0
				end
				local p = root and root.CFrame.Position
				if p then
					fireFx({ fx = "kill", at = { p.X, p.Y, p.Z }, rank = m.rank })
				end
			elseif now >= m.goneAt then
				Npcs.removeMonster(m)
			end
			return
		end
	end
	if not root or m.hum.Health <= 0 then
		return
	end
	-- (a decoy has it: it goes for that, and strikes at nothing. server/HunterLive/Plays)
	if (m.lureUntil or 0) > now and m.lureAt then
		m.hum:MoveTo(m.lureAt)
		return
	end
	-- (a hall's pack sleeps, eats and keeps watch till one of them notices somebody: PackMind)
	if m.formation and MonsterAI.unaware(m, now, aiCtx) then
		m.target = nil
		return
	end
	-- the nearest living thing it can sense: a player character, a Hunter, a civilian (or
	-- whoever provoked it, for a few seconds)
	local best, bd, bk = nil, m.def.aggro or 90, nil
	if m.formation and m.formation.awake and not m.formation.plain and not m.formation.street then
		bd = math.max(bd, 260) -- (a hall that has been woken comes, all of it: nobody stands about at the far end)
	end
	local pv = Npcs.provoked and Npcs.provoked[m]
	local forced = pv and pv.untilT > now and pv.player and pv.player.Character and pv.player.Character:FindFirstChild("HumanoidRootPart")
	-- (an NPC Tanker's taunt: server/HunterLive/Allies)
	local pr = pv and pv.untilT > now and pv.responder
	local prRoot = pr and not pr.knocked and pr.model and pr.model.Parent and pr.hum.Health > 0 and pr.model.PrimaryPart
	if forced then
		best, bd, bk = pv.player, ((pv.player.Character.HumanoidRootPart :: BasePart).CFrame.Position - root.CFrame.Position).Magnitude, "player"
	elseif prRoot then
		best, bd, bk = pr, (prRoot.CFrame.Position - root.CFrame.Position).Magnitude, "responder"
	else
		-- (a Hunter carried through a Gate over their rank counts as further off than they are:
		-- Npcs.CARRIED_AGGRO, Engine/Carry.AGGRO; server/HunterLive/Dungeon's GOING IN TOGETHER)
		local bs = if m.formation then math.huge else bd
		for _, v in Npcs.targetsNear(root.CFrame.Position, bd) do
			-- (a hostile NPC Hunter goes only after those it was sent against)
			if m.only and not m.only(v.kind, v.victim) then
				continue
			end
			local d = (v.pos - root.CFrame.Position).Magnitude
			local s = d
			if v.kind == "player" then
				local ch = v.victim.Character
				if ch and ch:GetAttribute("Carried") then
					s = d * Npcs.CARRIED_AGGRO
                end
            end
            if m.formation and not m.boss then
                if m.occluded==v.victim then s+=32 end
                -- (a hall's spread over all of you; in the street whoever is nearest, as ever: nobody is
                -- left standing there for somebody who only runs away)
                if not m.formation.street then s+=math.min(38,(focusCount[v.victim] or 0)*9) end
                if m.target==v.victim then s-=7 end
                if m.npcHunter and v.kind=="responder" and v.victim.class=="healer" then
                    s-=if m.model:GetAttribute("Class")=="assassin" then 18 else 3
                end
			end
			if s < bs then
				best, bd, bs, bk = v.victim, d, s, v.kind
			end
		end
	end
	if m.formation or m.only then m.target=best end
    if best and m.formation then focusCount[best]=(focusCount[best] or 0)+1 end
    local bodyOf = if best then rootOf(bk, best) else nil
	local pos = if bodyOf then bodyOf.CFrame.Position else nil
	if best and not pos then
		best, bk, bd = nil, nil, math.huge -- (it went in just this moment)
		m.target = nil
	end
	local ok, err = pcall(MonsterAI.step, m, best, bk, pos, bd, aiCtx)
	if not ok then
		-- (if its own way of fighting fails, it still chases and strikes)
		if not m.warned then
			m.warned = true
			warn("[Npcs] " .. tostring(m.kind) .. ": " .. tostring(err))
		end
		if best and pos then
			m.hum:MoveTo(pos)
			if bd < m.def.reach and now > m.cool then
				m.cool = now + 1.1
				onHit(m, bk :: string, best)
			end
		else
			m.hum:MoveTo(m.home)
		end
	end
	Watch.look(m, if best then pos else nil, bd, now, watchTools)
end

-- hits: a callback the director gives, (attacker, victimKind, victim) -> ()
function Npcs.stepMonsters(onHit: (any, string, any) -> ())
	local now = os.clock()
	Nav.begin(folder)
	aiCtx.now = now
	aiCtx.onHit = onHit
	pcall(MonsterAI.update, Npcs.monsters, aiCtx)
	pcall(Footing.slip, Npcs.monsters)
    local focusCount={}
	for _, m in table.clone(Npcs.monsters) do
		-- (each by itself: one that couldn't take its turn used to end everybody's, and all who came after it in the list
		-- stood still, beat after beat)
		local ok, err = pcall(turn, m, now, onHit, focusCount)
		if not ok and not m.warnedTurn then
			m.warnedTurn = true
			warn("[Npcs] " .. tostring(m.kind) .. " lost its turn: " .. tostring(err))
		end
	end
end

return Npcs
