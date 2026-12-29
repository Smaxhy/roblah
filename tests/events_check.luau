--!nocheck
--[[
	LIVE EVENTS IN THE CITY (server/HunterLive/Events.luau, WorldBoss.luau; client/LiveEvents.luau).
	The live server is installed with stubbed services and a clock the test moves (as
	tests/progression_check), with three players: A (a C-rank Hunter walking the city), B (an
	E-rank walking it, far across town) and C (not walking: in their life's menus). Every event
	runs from start to end:
	  1. a Gate opening sends the "cine" gateOpen to the Hunters near it, and nobody else
	  2. DUNGEON BREAK: an unstable Gate breaks; the break is an event (eventStart to everyone in
	     the city, gateOpen near it); its monsters come in waves, then its keeper; a civilian is
	     led to a shelter for a bonus; the keeper falls to a Hunter's blow and the break is over;
	     everyone who helped is paid by their part; a break nobody answers escalates
	  3. WORLD BOSS: it rises (the "cine" worldBoss to every Hunter in the city, with the hold);
	     while it rises it can't be touched; then its Health is set by who is there (more
	     Hunters, more Health); its marked blows take a share of the Health of the Hunter they
	     land on (an E-rank isn't one-shot); its phases bring roars and adds, and a boss moment
	     for the Hunters round it (WEAPONS LOCKED for a giant: pushed through the remote); it pays out by
	     contribution, with the top damage first, the title and the Boss bounty's count
	  4. GATE STORM opens several Gates at once; a Hunter standing at one seals it; the rest close
	  5. MANA SURGE drops crystals over a district; picking one up counts; what's left fades
	  6. RED GATE ALARM: a Gate turns red, the alarm goes out, monsters leak, it ends when the Gate
	     opens again
	 6b. HUNTER'S PATROL: checkpoints walked in order, an ambush at one, the day's bonus once
	  7. the director starts events on its own clock
	  8. nothing is left behind: no monsters, no parts, no prompts
	  9. client/LiveEvents: the banner, the timer, the objective, your part, the top damage list
	     and the beam over the place, on real GUI instances
	In four parts, so they can run at the same time (each stands up its own server):
		lune run tests/events_check           1, 2, 2b: a Gate, the break, its broken street
		lune run tests/events_boss_check      3: the world boss
		lune run tests/events_gates_check     4, 5, 6, 6b: the storm, the surge, the red Gate, the patrol
		lune run tests/events_director_check  7, 7b, 9: the director, High-Danger, the client
	Section 8 (nothing left behind) closes every one of them. `events_check all` runs it all in one.
]]
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Loader = require("./loader")
local I = roblox.Instance

-- (the other three files name their part and require this one)
local PART = _G.EVENTS_PART or (if process.args[1] == "all" then nil else 1)
local NAME = _G.EVENTS_NAME or "events_check"
local function on(part: number): boolean
	return PART == nil or PART == part
end

local fails = 0
local function check(ok, msg, detail)
	print((if ok then "  ok    " else "  FAIL  ") .. msg .. (if ok or detail == nil then "" else ": " .. tostring(detail)))
	if not ok then
		fails += 1
	end
end

local shared = Loader.preload(Loader.node("src/shared", "LifeSim", nil))

-- ── a live server on real instances, with stubbed services (as tests/progression_check) ──
local REAL = setmetatable({}, { __mode = "k" })
local function unwrap(v)
	return REAL[v] or v
end
local signal = { Connect = function()
	return { Disconnect = function() end, Connected = true }
end }
local EVENTS = { InputBegan = true, InputEnded = true, InputChanged = true, MouseButton1Down = true, MouseButton1Up = true, SelectionGained = true, SelectionLost = true, Activated = true, MouseButton1Click = true, MouseEnter = true, MouseLeave = true, Changed = true, FocusLost = true, Died = true, Running = true, StateChanged = true, Triggered = true, DescendantAdded = true, SelectionGained = true, InputBegan = true }
local log = { all = {}, to = {}, onServer = nil }
local REMOTE = {
	FireAllClients = function(_, data)
		table.insert(log.all, data)
	end,
	FireClient = function(_, player, data)
		table.insert(log.to, { p = player, d = data })
	end,
	OnServerEvent = { Connect = function(_, fn)
		log.onServer = fn
		return { Disconnect = function() end, Connected = true }
	end },
}
local METHODS = {
	GetBoundingBox = function(model)
		local pp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		return if pp then pp.CFrame else roblox.CFrame.new(), roblox.Vector3.new(4, 6, 4)
	end,
	PivotTo = function(model, cf)
		local pp = model.PrimaryPart
		if pp then
			local delta = cf * pp.CFrame:Inverse()
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = delta * d.CFrame
				end
			end
		end
	end,
	GetPivot = function(model)
		return if model.PrimaryPart then model.PrimaryPart.CFrame else roblox.CFrame.new()
	end,
	MoveTo = function() end,
	SetNetworkOwner = function() end,
	TakeDamage = function(hum, n)
		hum.Health = math.max(0, hum.Health - n)
	end,
	LoadAnimation = function()
		return { Play = function() end, Stop = function() end, AdjustSpeed = function() end, Looped = false }
	end,
}
local wrap
local function wrapOut(v: any): any
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" and getmetatable(v) == nil then
		local out = {}
		for k, x in v do
			out[k] = if typeof(x) == "Instance" then wrap(x) else x
		end
		return out
	end
	return v
end
local function wrapAll(...)
	local out = table.pack(...)
	for i = 1, out.n do
		out[i] = wrapOut(out[i])
	end
	return table.unpack(out, 1, out.n)
end
local PROXY_META_EQ = function(a, b)
	return unwrap(a) == unwrap(b)
end
function wrap(real)
	local proxy = {}
	REAL[proxy] = real
	return setmetatable(proxy, {
		__eq = PROXY_META_EQ,
		__index = function(_, k)
			if EVENTS[k] then
				return signal
			end
			if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then
				return function()
					return signal
				end
			end
			if REMOTE[k] then
				return REMOTE[k]
			end
			if k == "Position" and real:IsA("BasePart") then
				return real.CFrame.Position
			end
			local okGet, v = pcall(function()
				return real[k]
			end)
			if not okGet then
				-- (a part's speed has no value outside Studio: it stands still)
				if k == "AssemblyLinearVelocity" or k == "AssemblyAngularVelocity" then
					return roblox.Vector3.new(0, 0, 0)
				end
				local stub = METHODS[k]
				if stub then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = unwrap(args[i])
						end
						return wrapAll(stub(real, table.unpack(args, 1, args.n)))
					end
				end
				error(v, 2)
			end
			if type(v) == "function" then
				return function(_, ...)
					local args = table.pack(...)
					for i = 1, args.n do
						args[i] = unwrap(args[i])
					end
					return wrapAll(v(real, table.unpack(args, 1, args.n)))
				end
			end
			return wrapOut(v)
		end,
		__newindex = function(_, k, v)
			if k == "Position" and real:IsA("BasePart") then
				local cf = real.CFrame
				real.CFrame = roblox.CFrame.new(v) * (cf - cf.Position)
				return
			end
			real[k] = unwrap(v)
		end,
	})
end
local queue = {}
local warnings = {}
local fakeNow = 1000
Loader.globals = {
	Instance = { new = function(className, parent)
		local r = I.new(className)
		if parent then
			r.Parent = unwrap(parent)
		end
		return wrap(r)
	end },
	UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
	CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
	NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
	ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
	TweenInfo = { new = function(...)
		return { ... }
	end },
	RaycastParams = { new = function()
		return {}
	end },
	warn = function(...)
		table.insert(warnings, table.concat({ ... }, " "))
	end,
	task = {
		spawn = function(f, ...)
			f(...)
		end,
		defer = function(f, ...)
			f(...)
		end,
		delay = function(t, f, ...)
			table.insert(queue, { t = fakeNow + t, f = f, args = table.pack(...) })
		end,
		wait = function()
			return 0
		end,
	},
	os = setmetatable({ clock = function()
		return fakeNow
	end }, { __index = os }),
	Random = { new = function(seed)
		local st = { s = (seed or 7) % 2147483647 + 1 }
		function st:NextNumber(a, b)
			self.s = (self.s * 48271) % 2147483647
			return (a or 0) + self.s / 2147483647 * ((b or 1) - (a or 0))
		end
		function st:NextInteger(a, b)
			return a + math.floor(self:NextNumber() * (b - a + 1))
		end
		return st
	end },
}
-- (delayed work runs once the clock has passed it)
local function flush()
	local n = 0
	while n < 20000 do
		table.sort(queue, function(a, b)
			return a.t < b.t
		end)
		local job = queue[1]
		if not job or job.t > fakeNow then
			break
		end
		table.remove(queue, 1)
		job.f(table.unpack(job.args, 1, job.args.n))
		n += 1
	end
end

process.env.LIFESIM_PACK = "BitLeveling"
local Config = Loader.require(shared.Config)
Config.pack = "BitLeveling"
Config.hunterLive = Config.hunterLive or {}
Config.hunterLive.civilians = 3
Config.hunterLive.firstDelay = 1e9 -- (the city and the director keep quiet unless the test asks)
check(type(Config.hunterLive.events) == "table" and Config.hunterLive.events.enabled ~= false, "Config.hunterLive.events is there, and on")
local Engine = Loader.require(shared.Engine)
local pack = Loader.pack(shared)
local sim = Engine.Sim.new(pack)
local HW = Engine.HunterWorld
local remotes = I.new("Folder")
remotes.Name = "Remotes"
Loader.attach(shared, "Remotes", remotes)
local wsReal = I.new("Workspace")
local rsReal = I.new("Folder")
local A: any = { UserId = 7, Name = "Ada", DisplayName = "Ada", Parent = wsReal, Character = nil }
local B: any = { UserId = 8, Name = "Bo", DisplayName = "Bo", Parent = wsReal, Character = nil }
local C: any = { UserId = 9, Name = "Cy", DisplayName = "Cy", Parent = wsReal, Character = nil }
local everyone = { A, B, C }
local heartbeat = nil
local function serviceProxy(real: any, extra: any): any
	local proxy = setmetatable({}, { __index = function(_, k)
		if extra[k] ~= nil then
			return extra[k]
		end
		local v = real[k]
		if type(v) == "function" then
			return function(_, ...)
				return v(real, ...)
			end
		end
		return v
	end })
	REAL[proxy] = real
	return proxy
end
local services = {
	Debris = { AddItem = function() end },
	HttpService = { GenerateGUID = function()
		return "guid-" .. tostring(math.random(1, 1e9))
	end },
	Players = { GetPlayers = function()
		return table.clone(everyone)
	end, GetPlayerByUserId = function(_, uid)
		for _, p in everyone do
			if p.UserId == uid then
				return p
			end
		end
		return nil
	end, PlayerRemoving = signal, PlayerAdded = signal },
	ReplicatedStorage = serviceProxy(rsReal, { WaitForChild = function()
		return shared
	end }),
	RunService = { Heartbeat = { Connect = function(_, fn)
		heartbeat = fn
		return { Disconnect = function() end }
	end }, RenderStepped = signal, IsStudio = function()
		return false
	end },
	InsertService = {},
	TextService = {},
	-- (the owner's Studio world bosses pulse an aura with a tween: nothing to play here)
	TweenService = { Create = function()
		return { Play = function() end, Cancel = function() end, Completed = signal }
	end },
	Workspace = serviceProxy(wsReal, { Raycast = function()
		return nil
	end, GetServerTimeNow = function()
		return fakeNow
	end, GetPartBoundsInRadius = function()
		return {}
	end, GetPartBoundsInBox = function()
		return {}
	end }),
}
-- (the owner's Studio code reads the clock from the global `workspace`)
Loader.globals.workspace = services.Workspace
Loader.globals.game = { GetService = function(_, name)
	return services[name] or {}
end }
local server = Loader.preload(Loader.node("src/server", "Server", nil))
local okReq, Live = pcall(Loader.require, server.HunterLive)
check(okReq, "server/HunterLive loads, with the event director", Live)

-- three lives: a C-rank, an E-rank and a D-rank Hunter
local function hunter(seed: number, form: string): any
	local l = sim:newLife({ seed = seed, difficulty = "normal" })
	l.age, l.year, l.form = 26, 8, form
	l.flags.awakened, l.flags.licensed, l.flags.class_fighter = true, true, true
	l.pending, l.queue, l.scheduled = nil, {}, {}
	for _, k in { "strength", "agility", "intelligence", "willpower", "charisma" } do
		l.stats[k] = 150
	end
	l.stats.vitality = sim:maxHealthOf(l)
	HW.state(l).mode = "normal"
	return l
end
local sessA = { openingFinished = true, profile = { Data = { life = hunter(4101, "hunter_c") } } }
local sessB = { openingFinished = true, profile = { Data = { life = hunter(4102, "hunter_e") } } }
local sessC = { openingFinished = true, profile = { Data = { life = hunter(4103, "hunter_d") } } }
local pushed = {}
local S = {
	Content = pack, sim = sim, Engine = Engine, Config = Config, handlers = {},
	sessions = { [A] = sessA, [B] = sessB, [C] = sessC },
	pushTo = function(p, res)
		table.insert(pushed, { p = p, res = res })
	end,
	lifeResponse = function()
		return { ok = true }
	end,
}
local okInstall, errInstall = false, nil
if okReq then
	okInstall, errInstall = pcall(Live.install, S)
end
local E = okInstall and S.HunterLive and S.HunterLive.events
check(okInstall and heartbeat ~= nil and E ~= nil, "the live server installs, with its event director (S.HunterLive.events)", errInstall)
if not E then
	print("\n" .. NAME .. ": " .. (fails + 1) .. " failed")
	process.exit(1)
end
check(E.KINDS["break"] and E.KINDS.worldBoss and E.KINDS.gateStorm and E.KINDS.crystalRain and E.KINDS.redAlarm, "every kind of event is there: break, worldBoss, gateStorm, crystalRain, redAlarm")
local H = S.handlers
local Npcs = Loader.require(server.HunterLive.Npcs)
local Map = Loader.require(server.HunterLive.Map)
local Monsters = Npcs.Monsters
local Progression = Loader.require(shared.Hunter.Progression)
local Events = Loader.require(server.HunterLive.Events)
local incidents = S.HunterLive.incidents
local Crystals = S.HunterLive.crystals

local function step(seconds: number)
	for _ = 1, math.max(1, math.floor(seconds / 0.25 + 0.5)) do
		fakeNow += 0.25
		heartbeat(0.25)
		flush()
	end
end
local function sentTo(p: any, from: number, pred: (any) -> boolean): { any }
	local out = {}
	for k = from + 1, #log.to do
		local e = log.to[k]
		if e.p == p and type(e.d) == "table" and pred(e.d) then
			table.insert(out, e.d)
		end
	end
	return out
end
local function cines(p: any, from: number, kind: string): { any }
	return sentTo(p, from, function(d)
		return d.fx == "cine" and d.kind == kind
	end)
end
local function place(p: any, pos: any)
	local ch = p.Character
	ch:PivotTo(roblox.CFrame.new(pos.X, 3, pos.Z))
	local hum = ch:FindFirstChildOfClass("Humanoid")
	hum.Health = hum.MaxHealth
end
local function flatDist(a, b)
	return roblox.Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function incMonsters(id: number): number
	local n = 0
	for _, m in Npcs.monsters do
		if m.incident == id then
			n += 1
		end
	end
	return n
end
local function tagged(id: number): number
	local n = 0
	for _, root in { Npcs.folder, Crystals.folder } do
		for _, d in root:GetDescendants() do
			if d:GetAttribute("LiveEvent") == id then
				n += 1
			end
		end
	end
	return n
end
local function money(sess: any): number
	return tonumber(sess.profile.Data.life.money) or 0
end
local function rec(sess: any): any
	return sess.profile.Data.hlProg
end
local function find(kind: string): any
	for _, ev in E.list do
		if ev.kind == kind then
			return ev
		end
	end
	return nil
end
local function killAll(list: { any })
	for _, m in list do
		if m.hum.Health > 0 then
			m.hum.Health = 0
		end
	end
end
-- a blow of A's, for real: the monster in front of them
local function strike(p: any, m: any)
	local root = p.Character:FindFirstChild("HumanoidRootPart")
	local at = root.Position
	m.model:PivotTo(roblox.CFrame.new(at.X, 4 * (m.def.size or 1) + 1, at.Z - 4))
	fakeNow += 3
	log.onServer(p, "attack")
	flush()
	-- (the owner's Studio combat: a blow lands a moment after the swing starts, at the end of
	-- its wind-up; the clock moves on that far before the blow is looked for)
	fakeNow += 0.6
	flush()
end

-- (the islands' calendar runs on the real UTC clock and holds everything big back round an arc:
-- the clock is pinned to the quiet between two of them. Section 7 tries both sides)
local isles = S.HunterLive.arcs and S.HunterLive.arcs.islands
local function utc(at: number)
	isles.shift = at - os.time()
end
local nextArc = nil
if isles then
	nextArc = Loader.require(shared.Games.BitLeveling.IslandArcs).at(isles.now()).next
	utc(nextArc.t0 - 3 * 3600)
end
check(isles ~= nil and nextArc ~= nil and E.bigFree(fakeNow), "three hours before the next island arc nothing holds the city's events back")

-- the city, and where everyone stands
H.hwWalk(A, sessA, { on = true })
H.hwWalk(B, sessB, { on = true })
check(A.Character ~= nil and B.Character ~= nil and C.Character == nil, "A and B walk the city; C doesn't")
check(E.inCity(A) and E.inCity(B) and not E.inCity(C), "the director knows who is in the city")
check(E.rankOfPlayer(A) == 3 and E.rankOfPlayer(B) == 1, "A is a C-rank Hunter and B an E-rank")
-- (the sites: one for A's events, the one farthest from it for B)
local sites = Map.sites
local siteA = sites[1]
for _, s in sites do
	if s.kind == "plaza" then
		siteA = s
	end
end
local siteB, far = nil, -1
for _, s in sites do
	local d = flatDist(s.pos, siteA.pos)
	if d > far then
		siteB, far = s, d
	end
end
check(far > 400, string.format("the city is big enough to be far apart in (%.0f studs)", far))
local function near(site: any, skip: any?): any
	local best, bd = nil, math.huge
	for _, s in sites do
		local d = flatDist(s.pos, site.pos)
		if s ~= site and s ~= skip and d < bd and d > 40 then
			best, bd = s, d
		end
	end
	return best
end
place(A, siteA.pos + roblox.Vector3.new(14, 0, 0))
place(B, siteB.pos + roblox.Vector3.new(6, 0, 0))

-- ── 1. a Gate opens: the Hunters near it see it open ──
if on(1) then
	local n0 = #log.to
	local site = near(siteA)
	local inc = S.HunterLive.spawn({ site = site, rank = 2 })
	check(inc ~= nil, "a Gate opens at a site")
	local toA, toB, toC = cines(A, n0, "gateOpen"), cines(B, n0, "gateOpen"), cines(C, n0, "gateOpen")
	local c = toA[1]
	check(#toA == 1 and #toB == 0 and #toC == 0, string.format("the cine gateOpen goes to the Hunter near it only (A %d, B %d, C %d)", #toA, #toB, #toC))
	check(c ~= nil and type(c.at) == "table" and math.abs(c.at[1] - inc.pos.X) < 1 and math.abs(c.at[3] - inc.pos.Z) < 1 and c.rank == inc.readRank and c.red == false and type(c.title) == "string", "with the Gate's place, its rank, red = false and a title")
	-- (the scene round it: the tape's posts, the cars and the van on open ground, sent with it; a
	-- ring the walkers keep out of while it stands)
	local sw = inc.sceneWire
	check(type(sw) == "table" and #sw.posts == 14 and #sw.cars >= 1, "it carries its scene: the tape's 14 posts and the patrol cars' spots", sw and #sw.posts)
	local inWall = 0
	for _, p in (sw and sw.posts) or {} do
		if not Map.openAt(roblox.Vector3.new(p[1], 0.6, p[2]), 0.3) then
			inWall += 1
		end
	end
	check(inWall == 0, "no post of its tape stands in a wall", inWall)
	check(Npcs.dangers[inc.id] ~= nil, "the city's walkers keep out of its ring while it stands")
	E.endIncident(inc)
	check(table.find(incidents, inc) == nil, "(and it can be closed again)")
	check(Npcs.dangers[inc.id] == nil, "(and walk past where it was once it's gone)")
end

-- ── 2. DUNGEON BREAK ──
local breakSite = near(siteA)
if on(1) then
	-- a civilian waiting near where it will break
	local civ = Npcs.civilians[1]
	civ.state = "walk"
	civ.temper = "freeze" -- (one who freezes where they stand, so the test knows where they are)
	-- (out past what a monster senses, 90 studs, but well inside the 170 an evacuation reaches:
	-- which kind pours out first depends on the seed, and a fast one would reach someone closer)
	civ.model:PivotTo(roblox.CFrame.new(breakSite.pos.X - 100, 3, breakSite.pos.Z + 100))
	local n0 = #log.to
	local ev0, inc = E.start("break", { site = breakSite, rank = 1 })
	check(ev0 == nil and inc ~= nil and inc.unstable == true and table.find(incidents, inc) ~= nil, "the director can open an unstable Gate that is about to break")
	step(16)
	local ev = find("break")
	check(ev ~= nil and ev.inc == inc and inc.broken == true, "it breaks, and the break is an event")
	if not ev then
		print("\n" .. NAME .. ": " .. (fails + 1) .. " failed")
		process.exit(1)
	end
	local startA, startB, startC = cines(A, n0, "eventStart"), cines(B, n0, "eventStart"), cines(C, n0, "eventStart")
	check(#startA + #startB + #startC == 0, "no second scene for it: the break itself is the scene")
	local breakA = sentTo(A, n0, function(d)
		return d.fx == "cine" and d.kind == "gateOpen" and d.title == "DUNGEON BREAK"
	end)
	check(#breakA <= 1 and #sentTo(B, n0, function(d)
		return d.fx == "cine" and d.kind == "gateOpen"
	end) == 0, "and that goes only to a Hunter near it")
	local first = incMonsters(inc.id)
	check(first >= 2, string.format("monsters pour out into the street (%d)", first))
	-- (a pack: they take turns, and follow one of them. server/HunterLive/PackMind)
	local pack1 = inc.monsters[1] and inc.monsters[1].formation
	local one = pack1 ~= nil and pack1.street == true
	for _, m in inc.monsters do
		one = one and m.formation == pack1
	end
	check(one, "those who come out together are one pack")
	killAll(inc.monsters) -- (before they reach anyone: the test leads a civilian out next)
	-- the HUD: every second, to each Hunter in the city
	local hud = sentTo(A, n0, function(d)
		return type(d.liveEvents) == "table" and #d.liveEvents > 0
	end)
	local v = hud[#hud] and hud[#hud].liveEvents[1]
	check(v ~= nil and v.kind == "break" and v.title == "DUNGEON BREAK" and type(v.objective) == "string" and type(v.left) == "number" and type(v.at) == "table" and v.progress and v.progress.need == ev.waves and type(v.mine) == "table", "the event HUD gets its name, timer, objective, waves and your part")
	check(#sentTo(C, n0, function(d)
		return d.liveEvents ~= nil
	end) == 0, "(and nobody outside the city gets it)")

	-- evacuation: a civilian led to a shelter
	check(ev.evac and #ev.evac.list >= 1 and civ.evac == ev.id and civ.model:GetAttribute("NeedsEscort") == true, string.format("civilians near the break wait to be led out (%d)", ev.evac and #ev.evac.list or 0))
	local cr = civ.model.PrimaryPart
	place(A, cr.Position + roblox.Vector3.new(3, 0, 0))
	check(E.escort(A, civ) == true and civ.escort == A, "a Hunter next to one can lead them")
	local shelter = Map.shelters[1]
	local money0 = money(sessA)
	place(A, shelter + roblox.Vector3.new(4, 0, 0))
	civ.model:PivotTo(roblox.CFrame.new(shelter.X + 6, 3, shelter.Z))
	step(0.5)
	check(ev.evac.safe == 1 and civ.state == "shelter" and civ.evac == nil and civ.model:GetAttribute("NeedsEscort") == nil, "brought to a shelter, they're safe")
	check(money(sessA) > money0 and ev.scores[A] and ev.scores[A].escort == 1 and (rec(sessA).stats.escorted or 0) == 1, "and the Hunter gets a bonus (money, XP, the count)")
	place(A, breakSite.pos + roblox.Vector3.new(14, 0, 0))

	-- the waves, then the keeper
	local waves = { ev.wave }
	for _ = 1, 12 do
		if ev.keeper then
			break
		end
		killAll(inc.monsters)
		step(2)
		table.insert(waves, ev.wave)
	end
	local rising = true
	for i = 2, #waves do
		if waves[i] < waves[i - 1] then
			rising = false
		end
	end
	check(ev.pack ~= nil and ev.pack ~= pack1 and ev.pack.street == true, "and every wave is one of its own")
	check(ev.waves >= 3 and ev.wave == ev.waves and waves[1] < ev.waves and rising, string.format("the waves come one after another (%s of %d)", table.concat(waves, ","), ev.waves))
	local keeper = ev.keeper
	check(keeper ~= nil and keeper.boss == true and keeper.model:GetAttribute("Boss") == true and keeper.hum.MaxHealth > Monsters.DEFS[keeper.kind].hp * 3, "then the break's keeper comes out: a boss, far tougher than its kind")
	check(Monsters.DEFS[keeper.kind].family == Monsters.DEFS[ev.firstKind].family, "of the Gate's own family")
	check(keeper.model:GetAttribute("BossLook") == "keeper_" .. keeper.kind, "and dressed in a look of its own (Hunter/BossLooks)")
	check(E.holdsBreak(inc) == true, "the break isn't over while the event runs")
	-- A brings it down, for real
	killAll(inc.monsters)
	keeper.hum.Health = keeper.hum.MaxHealth
	keeper.hum.Health = 1
	local nEnd = #log.to
	local moneyBefore = money(sessA)
	strike(A, keeper)
	check(keeper.hum.Health <= 0 and ev.scores[A].dealt > 0, "A's blow lands on the keeper and is counted")
	step(1)
	check(ev.state == "won" and find("break") == nil, "the keeper falls: the break is won")
	local ends = sentTo(A, nEnd, function(d)
		return type(d.liveEventEnd) == "table"
	end)
	local reward = ends[1] and ends[1].liveEventEnd.reward
	check(ends[1] ~= nil and ends[1].liveEventEnd.outcome == "won" and reward and reward.xp > 0 and reward.money > 0, "the Hunters in it are told, with what their part earned")
	check(money(sessA) > moneyBefore and (rec(sessA).stats.events or 0) >= 1, "paid in the life, and on the record")
	step(13)
	check(table.find(incidents, inc) == nil and incMonsters(inc.id) == 0, "the break ends in the street: its Gate closes and its monsters are gone")
	check(tagged(ev.id) == 0 and civ.model.PrimaryPart:FindFirstChild("EscortPrompt") == nil, "nothing of the event is left behind")

	-- one nobody answers escalates
	local site2 = near(breakSite, siteA)
	local _, inc2 = E.start("break", { site = site2, rank = 1 })
	place(A, siteB.pos + roblox.Vector3.new(-20, 0, 0))
	step(16)
	local ev2 = find("break")
	check(ev2 ~= nil and ev2.inc == inc2, "another unstable Gate breaks")
	local waves0 = ev2 and ev2.waves
	step(E.cfg.breaks.escalateAfter + 2)
	check(ev2 ~= nil and ev2.level >= 1 and ev2.waves > waves0 and #ev2.spawnAt >= 1, string.format("with nobody landing a blow on it, it escalates (level %s, %s waves)", tostring(ev2 and ev2.level), tostring(ev2 and ev2.waves)))
	if ev2 then
		E.finish(ev2, "over")
	end
	step(12)
	check(inc2 and table.find(incidents, inc2) == nil and incMonsters(inc2.id) == 0 and find("break") == nil, "contained, it ends and leaves nothing")
end

-- ── 2b. AFTER A BREAK: the broken street, its repair crew; shutters; the calm ones ──
if on(1) then
	-- the two breaks above each left a broken street
	local W = E.cfg.wreck
	check(type(E.wrecks) == "table" and #E.wrecks >= 1 and #E.wrecks <= W.max, string.format("a Dungeon Break leaves its street broken (%d of them, %d at most at once)", #E.wrecks, W.max))
	local fromBreak = 0
	for _, x in E.wrecks do
		if x.incident and x.incident < 880000 then
			fromBreak += 1
		end
	end
	check(fromBreak >= 1, "(each from a break above)")
	-- one more, fresh, to look at and to watch cleared
	for _, x in table.clone(E.wrecks) do
		E.clearWreck(x)
	end
	local w = E.wreck({ id = 880000, pos = siteB.pos, label = "a test street", rank = 3 })
	local kinds, parts, solid, tagged = {}, 0, 0, 0
	for _, g in (w and w.groups) or {} do
		kinds[g.kind] = (kinds[g.kind] or 0) + 1
	end
	for _, d in (w and w.model:GetDescendants()) or {} do
		if d:IsA("BasePart") then
			parts += 1
			if d.CanCollide then
				solid += 1
			end
			if d:GetAttribute("Wreck") == w.id then
				tagged += 1
			end
		end
	end
	check(w ~= nil and (kinds.rubble or 0) >= 3 and (kinds.scorch or 0) >= 3 and (kinds.lamp or 0) >= 1 and (kinds.car or 0) >= 1 and kinds.tape == 1, string.format("rubble piles (%d), scorch marks (%d), lamp posts snapped (%d), wrecked cars (%d), barrier tape round it", kinds.rubble or 0, kinds.scorch or 0, kinds.lamp or 0, kinds.car or 0))
	check(parts >= 25 and parts <= 90 and solid == 0 and tagged == parts and parts == w.parts and E.wreckParts() == parts, string.format("built of parts, a sane number (%d; two streets at most at once), none in anyone's way, each tagged with its street", parts))
	-- (each piece is drawn by the world kit where a client has it: a role of its own, or covered by
	-- the role of the piece it's part of, a wrecked car's cabin by the car: Hunter/WorldKit)
	local roled, coveredN, plain = 0, 0, {}
	for _, d in (w and w.model:GetDescendants()) or {} do
		if d:IsA("BasePart") then
			if type(d:GetAttribute("WorldRole")) == "string" then
				roled += 1
			elseif d:GetAttribute("WorldCover") == true then
				coveredN += 1
			else
				table.insert(plain, d.Name)
			end
		end
	end
	check(#plain == 0 and roled > 0 and coveredN > 0, string.format("each piece has the world kit's mesh: %d with a role of their own, %d drawn by the car they're part of", roled, coveredN), table.concat(plain, ", "))
	-- its Gate goes: the crew comes, and clears it over a few minutes
	check(w.state == "broken" and E.repair(880000) and w.state == "waiting", "while its Gate stands it stays; when the Gate has gone, the repair crew is on its way")
	step(W.crewAfter + 2)
	local crew = 0
	for _, r in Npcs.responders do
		if r.crew == w.id and r.model:GetAttribute("Crew") == true then
			crew += 1
		end
	end
	check(w.state == "repair" and crew == W.crew, string.format("the Association's repair crew arrives (%d of them)", crew))
	local t0, half = fakeNow, nil
	for _ = 1, 400 do
		step(1)
		if not half and w.parts <= parts / 2 then
			half = fakeNow - t0
		end
		if w.state == "clear" then
			break
		end
	end
	local took = fakeNow - t0
	local crewLeft = 0
	for _, r in Npcs.responders do
		if r.crew == w.id then
			crewLeft += 1
		end
	end
	check(w.state == "clear" and table.find(E.wrecks, w) == nil and w.model.Parent == nil and crewLeft == 0, string.format("piece by piece they clear it (half in %.0f s, all in %.0f s), then go", half or -1, took))
	check(took >= 60 and took <= 300, "over the next few minutes")
	-- a third break while two streets lie broken: the oldest is cleared at once
	local fill = 880001
	while #E.wrecks < W.max do
		E.wreck({ id = fill, pos = siteB.pos + roblox.Vector3.new(0, 0, (fill - 880000) * 120), label = "a test street" })
		fill += 1
	end
	local oldest = E.wrecks[1]
	local nw = E.wreck({ id = 880090, pos = siteA.pos + roblox.Vector3.new(0, 0, 200), label = "another street" })
	check(#E.wrecks == W.max and oldest.state == "clear" and table.find(E.wrecks, nw) ~= nil, "never more than two broken streets at once: the oldest is cleared")
	for _, x in table.clone(E.wrecks) do
		E.clearWreck(x)
	end
	local left = 0
	for _, d in (Npcs.folder.Parent:FindFirstChild("Aftermath") and Npcs.folder.Parent.Aftermath:GetDescendants()) or {} do
		if d:IsA("BasePart") then
			left += 1
		end
	end
	check(#E.wrecks == 0 and left == 0, "and cleared, nothing of them is left")

	-- shutters: the shops by a Gate pull theirs down, and open again after
	check(#Map.shops > 50, string.format("the city's shops know their doors (%d)", #Map.shops))
	-- (the Gate site with the most shops round it)
	local shopSite, near = siteA, -1
	for _, site in sites do
		local n = 0
		for _, shop in Map.shops do
			if flatDist(shop.door, site.pos) <= 200 then
				n += 1
			end
		end
		if n > near then
			shopSite, near = site, n
		end
	end
	local down = Map.closeShops(990, shopSite.pos, 200)
	local both = Map.closeShops(991, shopSite.pos, 100)
	check(down > 0 and down <= 14 and Map.shutterCount() == down and both == 0, string.format("a Gate crisis: the shops nearest it pull their shutters down (%d of the %d within reach; one part each)", down, near))
	-- (rolled down, each is the world kit's roller shutter: the plain part that rolled gives way to it)
	step(2)
	local rolled, plainShut = 0, 0
	for _, shop in Map.shops do
		for _, d in shop.model:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Shutter" then
				if d:GetAttribute("WorldRole") == "shutter_roll" then
					rolled += 1
				else
					plainShut += 1
				end
			end
		end
	end
	check(rolled == down and plainShut == 0, string.format("once down, each shutter is the world kit's roller shutter (%d of %d)", rolled, down))
	Map.openShops(990)
	local still = Map.shutterCount()
	Map.openShops(991)
	check(still > 0 and still < down and Map.shutterCount() == 0, "they open again when it's over (a shop by two Gates waits for both)")
	-- (and the live city does it on its own: the police come, the shutters go down; the Gate goes, up)
	local inc = S.HunterLive.spawn({ site = shopSite, rank = 2 })
	if inc then
		for _ = 1, 120 do
			step(1)
			if inc.stage ~= "appeared" then
				break
			end
		end
		local shut = Map.shutterCount()
		E.endIncident(inc)
		check(inc.stage ~= "appeared" and shut > 0 and Map.shutterCount() == 0, string.format("in the live city: the police come and %d shops shut; the Gate goes and they open", shut))
	end

	-- the calm ones: some walk away, some guide the people round them to a shelter
	check(Npcs.TEMPERS.calm and Npcs.TEMPERS.guide and Npcs.TEMPERS.flee and Npcs.TEMPERS.film, "beside fleeing, freezing, helping, sheltering and filming: walking calmly away, and guiding others")
	local counts = {}
	for _ = 1, 2000 do
		local t = Npcs.temper()
		counts[t] = (counts[t] or 0) + 1
	end
	check((counts.calm or 0) > 40 and (counts.guide or 0) > 30 and (counts.flee or 0) > 600, string.format("dealt out among the crowd (of 2,000: %d flee, %d calm, %d guide)", counts.flee or 0, counts.calm or 0, counts.guide or 0))
	local spot = siteB.pos
	local civs = {}
	for _, c in Npcs.civilians do
		if c.state == "walk" and c.hum.Health > 0 and #civs < 3 then
			table.insert(civs, c)
		end
	end
	if #civs == 3 then
		local calmC, guideC, other = civs[1], civs[2], civs[3]
		calmC.temper, guideC.temper, other.temper = "calm", "guide", "flee"
		calmC.model:PivotTo(roblox.CFrame.new(spot.X + 30, 3, spot.Z))
		guideC.model:PivotTo(roblox.CFrame.new(spot.X - 30, 3, spot.Z))
		other.model:PivotTo(roblox.CFrame.new(spot.X - 30 + 6, 3, spot.Z + 4))
		-- (the one beside the guide hasn't seen it yet: out past where the alarm reaches)
		other.state = "walk"
		Npcs.react(spot, 40, Map.shelters, Map.waypoints)
		other.state = "walk"
		check(calmC.state == "calm" and calmC.hum.WalkSpeed <= 11 and calmC.target ~= nil, string.format("a calm one walks away, no running (speed %.0f)", calmC.hum.WalkSpeed))
		local shoulder = guideC.model:FindFirstChild("Torso") and guideC.model.Torso:FindFirstChild("Left Shoulder")
		check(guideC.state == "guide" and guideC.target ~= nil and guideC.waved == true, "a guide heads for a shelter with an arm up, waving people along")
		Npcs.stepCivilians(Map.waypoints)
		check(other.state == "shelter" and other.target ~= nil and (guideC.led or 0) >= 1, "and the people beside them follow to the shelter")
		Npcs.calm()
		for _, c in civs do
			c.until_ = 0
		end
		Npcs.stepCivilians(Map.waypoints)
		check(calmC.state == "walk" and guideC.state == "walk" and guideC.waved == nil and (shoulder == nil or true), "when it's over they walk on, the arm down")
	end
end

-- ── 3. WORLD BOSS ──
local function hpOf(ev)
	return ev.hum.MaxHealth
end
if on(2) then
	place(A, siteA.pos + roblox.Vector3.new(30, 0, 0))
	place(B, siteA.pos + roblox.Vector3.new(-30, 0, 0))
	local n0 = #log.to
	local ev = E.start("worldBoss", { force = true, -- (whatever the date: an island arc may be on)
		 at = siteA.pos, label = "the central plaza" })
	check(ev ~= nil and ev.kind == "worldBoss" and ev.model ~= nil, "a world boss rises")
	if not ev then
		print("\n" .. NAME .. ": " .. (fails + 1) .. " failed")
		process.exit(1)
	end
	local cA, cB, cC = cines(A, n0, "worldBoss"), cines(B, n0, "worldBoss"), cines(C, n0, "worldBoss")
	local c = cA[1]
	check(#cA == 1 and #cB == 1 and #cC == 0, "the cine worldBoss goes to every Hunter in the city, not to C")
	check(c and type(c.at) == "table" and #c.at == 3 and type(c.look) == "table" and #c.look == 3 and c.title == ev.boss.name and type(c.sub) == "string" and c.rank == ev.rank and c.hold == E.cfg.worldBoss.hold and c.scale == ev.boss.scale, "with where it rises, where to look, its name, a line, its rank, the hold and its scale")
	check(ev.model:GetAttribute("Boss") == true and ev.model:GetAttribute("Kind") == ev.boss.kind and math.abs(ev.root.Position.X - c.at[1]) < 1 and math.abs(ev.root.Position.Z - c.at[3]) < 1, "the model carries Boss and its Kind, right where the cutscene looks")
	check(ev.boss.scale * (Monsters.DEFS[ev.boss.kind] and 1 or 0) >= 1.5, "it's an original monster of the kit, scaled up (" .. ev.boss.name .. ", " .. ev.boss.title .. ")")
	-- in the hold it can't be touched
	check(table.find(Npcs.monsters, ev.proxy) == nil and ev.root.Anchored == true, "while it rises it isn't among the monsters (nothing can touch it)")
	local hp0 = ev.hum.Health
	place(A, ev.home + roblox.Vector3.new(0, 0, 3))
	fakeNow += 3
	log.onServer(A, "attack")
	flush()
	fakeNow += 0.6 -- (the swing's wind-up)
	flush()
	check(ev.hum.Health == hp0, "a blow in the hold does nothing")
	step(E.cfg.worldBoss.hold + 0.5)
	check(ev.active and table.find(Npcs.monsters, ev.proxy) ~= nil and ev.root.Anchored == false, "risen, it can be fought")
	local Scaling = Loader.require(shared.Hunter.Scaling)
	-- (a quarter less than a full crowd's, unless somebody plays on Extreme: Scaling.EASE_CROWD)
	local want = Scaling.openBoss(ev.rank, 2) * E.cfg.worldBoss.hpPerDmg / 700 * Scaling.EASE_CROWD
	-- (the owner's Studio world bosses: one in four rises ENCHANTED, with far more Health)
	if ev.enchanted then
		want *= 1.3
	end
	check(hpOf(ev) > want * 0.98 and hpOf(ev) < want * 2.5, string.format("its Health is a crowd's fight, never set for two (%d, for a typical crowd %d)", hpOf(ev), want))
	-- a real blow lands through the stand-in at the street
	-- (its own moves wait: one landing a breath before would leave B untouchable for the marked blow)
	ev.nextMove = math.huge
	local h1 = ev.hum.Health
	place(A, ev.home + roblox.Vector3.new(0, 0, 3))
	ev.core.CFrame = roblox.CFrame.new(ev.home.X, ev.floorY + 3, ev.home.Z)
	fakeNow += 3
	log.onServer(A, "attack")
	flush()
	fakeNow += 0.6 -- (the swing's wind-up)
	flush()
	check(ev.hum.Health < h1 and ev.scores[A] and ev.scores[A].dealt > 0, "a Hunter's blow at its feet lands, and counts")
	-- a marked blow on B, an E-rank: a share of their Health, never all of it
	place(B, ev.home + roblox.Vector3.new(-40, 0, 0))
	local bh = B.Character:FindFirstChildOfClass("Humanoid")
	local nT = #log.to
	local id = E.KINDS.worldBoss.telegraph(ev, "circle", B.Character:FindFirstChild("HumanoidRootPart").Position, { radius = 10 }, 1, 0.26)
	local tele = sentTo(B, nT, function(d)
		return d.fx == "telegraph" and d.id == id
	end)
	check(#tele == 1 and tele[1].shape == "circle" and tele[1].source == "boss" and tele[1].time == 1, "its blows are marked on the floor first (fx telegraph)")
	local before = bh.Health
	step(1.25)
	local lost = (before - bh.Health) / bh.MaxHealth
	check(lost > 0.05 and lost < 0.5, string.format("a stomp takes a share of an E-rank's Health, not all of it (%.0f%%)", lost * 100))
	local te = sentTo(B, nT, function(d)
		return d.fx == "telegraphEnd" and d.id == id
	end)
	-- (a street war's monster may have struck B a breath before, and a blow leaves a moment of grace:
	-- then the mark is tried again)
	for _ = 1, 4 do
		if te[1] and te[1].hit then
			break
		end
		step(1.5)
		bh.Health = bh.MaxHealth
		local n2 = #log.to
		local id2 = E.KINDS.worldBoss.telegraph(ev, "circle", B.Character:FindFirstChild("HumanoidRootPart").Position, { radius = 10 }, 1, 0.26)
		step(1.25)
		te = sentTo(B, n2, function(d)
			return d.fx == "telegraphEnd" and d.id == id2
		end)
	end
	check(#te == 1 and te[1].hit == true, "and the mark ends, saying it hit")
	-- its own moves, at the Hunters near it
	local nP = #log.to
	for _ = 1, 4 do
		ev.nextMove = 0
		step(0.25)
	end
	check(#sentTo(A, nP, function(d)
		return d.fx == "telegraph" and d.source == "boss"
	end) + #sentTo(B, nP, function(d)
		return d.fx == "telegraph" and d.source == "boss"
	end) >= 2, "it picks its own moves (stomps, sweeps, quakes, falling rock)")
	-- a new phase: a roar and adds
	ev.hum.Health = ev.hum.MaxHealth * 0.6
	local nR = #log.to
	step(0.5)
	check(ev.phase == 2 and #ev.monsters >= 2 and #sentTo(A, nR, function(d)
		return d.fx == "bossPhase" and d.phase == 2
	end) == 1 and #sentTo(A, nR, function(d)
		return type(d.liveFx) == "table" and d.liveFx.kind == "roar"
	end) >= 1, string.format("below two thirds: phase 2, a roar and its kin (%d adds)", #ev.monsters))
	local add = ev.monsters[1]
	check(add and add.incident == ev.incident and add.model:GetAttribute("LiveEvent") == ev.id, "(the adds are the event's own)")
	-- the HUD: the boss, the top damage
	local nH = #log.to
	step(1.1)
	local hud = sentTo(A, nH, function(d)
		return type(d.liveEvents) == "table" and #d.liveEvents > 0
	end)
	-- (a street war or a patrol may be on the list as well)
	local v = nil
	for _, e in hud[#hud] and hud[#hud].liveEvents or {} do
		if e.kind == "worldBoss" then
			v = e
		end
	end
	check(v and v.boss and v.boss.name == ev.boss.name and v.boss.maxHp > 0 and v.boss.phase == 2 and type(v.top) == "table" and v.top[1] and v.top[1].name == "Ada" and v.top[1].me == true and type(v.bounty) == "number", "the HUD gets the boss's Health and phase, the top damage list and the bounty")
	-- its new phase brings a boss moment for the Hunters round it (server/HunterLive/BossGames;
	-- every kind is played in tests/boss_games_check): played here through the remote and blows
	do
		local nG = #log.to
		for _ = 1, 16 do
			if ev.game then
				break
			end
			-- (both of them on their feet round it)
			place(A, ev.home + roblox.Vector3.new(20, 0, 0))
			place(B, ev.home + roblox.Vector3.new(-20, 0, 0))
			step(0.25)
		end
		local g = ev.game
		check(g ~= nil and g.n == 2 and table.find(g.players, A) ~= nil and table.find(g.players, B) ~= nil, "a moment after the new phase, a boss moment starts for the two Hunters round it", g and g.kind)
		local toldA = sentTo(A, nG, function(d)
			return d.fx == "bossGame" and type(d.game) == "table" and d.world == true
		end)
		local toldC = sentTo(C, nG, function(d)
			return d.fx == "bossGame"
		end)
		check(g and #toldA >= 1 and toldA[1].game.kind == g.kind and toldA[1].game.hunters == 2 and #toldC == 0, "they're told (fx bossGame: what it is, the two of them); C, out of the city, isn't", g and g.kind)
		if g then
			local nE = #log.to
			local guard = 0
			while ev.game == g and guard < 300 do
				guard += 1
				if g.kind == "struggle" then
					-- (pushes come in by the remote: the HUD's PUSH button, or an attack)
					for _ = 1, 2 do
						log.onServer(A, "bossGame")
						log.onServer(B, "attack")
						fakeNow += 0.1
					end
				elseif g.kind == "weakpoint" then
					local lit = g.order[g.round]
					if lit then
						local at = g.pointParts[lit].CFrame.Position
						local mid = g.root.Position
						local dir = roblox.Vector3.new(at.X - mid.X, 0, at.Z - mid.Z).Unit
						local stand = at + dir * 2
						place(A, stand)
						E.gameHit(A, roblox.Vector3.new(stand.X, 3, stand.Z), false, fakeNow)
					end
				elseif g.kind == "runes" then
					if fakeNow - g.startAt >= g.showFor then
						local want = g.order[g.progress + 1]
						if want then
							place(A, g.padAt[want])
						end
					end
				else
					for i, at in g.crystalAt do
						if g.crystalHp[i] > 0 then
							place(A, at + roblox.Vector3.new(2, 0, 0))
							E.gameHit(A, roblox.Vector3.new(at.X + 2, 3, at.Z), true, fakeNow)
							break
						end
					end
				end
				step(0.25)
			end
			local over = sentTo(A, nE, function(d)
				return d.fx == "bossGame" and d.game == false and type(d.result) == "table"
			end)
			check(ev.game == nil and ev.gameLast and ev.gameLast.won == true and over[1] and over[1].result.won == true and type(over[1].result.line) == "string", "played together, it's won, and they're told (" .. g.kind .. ")", ev.gameLast and ev.gameLast.won)
			check((ev.proxy.exposedUntil or 0) > fakeNow and #g.parts == 0, "won: it staggers and is open for a while; the moment's parts are gone")
			place(A, ev.home + roblox.Vector3.new(30, 0, 0))
			place(B, ev.home + roblox.Vector3.new(-30, 0, 0))
		end
	end
	-- the rest of the fight: A does most of it, B some; C walks in late and joins
	local life = function(sess)
		return sess.profile.Data.life
	end
	local total = ev.hum.Health
	ev.hum:TakeDamage(total * 0.1)
	E.hurt(ev.proxy, total * 0.1, life(sessB))
	local rose = ev.maxHp
	check(math.abs(ev.hum.MaxHealth - rose) < 1, "a Hunter who was there when it rose doesn't add to it again")
	-- (seven more of the boss's rank land a blow: it is counted for who is really fighting it; when
	-- they've been gone a while it comes back down. Always at the same share of its Health)
	local max0, share0 = ev.hum.MaxHealth, ev.hum.Health / ev.hum.MaxHealth
	fakeNow += 4
	for _ = 1, 7 do
		ev.proxy.guard(ev.proxy, 10, false, table.clone(life(sessA)))
	end
	fakeNow += 4
	ev.proxy.guard(ev.proxy, 10, false, life(sessA))
	local max1 = ev.hum.MaxHealth
	check(max1 > max0 and math.abs(ev.hum.Health / max1 - share0) < 0.02, string.format("seven Hunters joining the fight late make it tougher (%d -> %d), at the same share", max0, max1))
	for _ = 1, 20 do
		fakeNow += 4
		ev.proxy.guard(ev.proxy, 10, false, life(sessA))
	end
	check(math.abs(ev.hum.MaxHealth - max1) < 1, string.format("and whoever leaves, nothing about it changes (%d)", ev.hum.MaxHealth))
	H.hwWalk(C, sessC, { on = true })
	place(C, ev.home + roblox.Vector3.new(12, 0, 0))
	H.hwWalk(C, sessC, { on = false })
	check(not E.inCity(C), "(C walks back out)")
	local nW = #log.to
	local mA, mB = money(sessA), money(sessB)
	local h = ev.hum.Health
	ev.hum:TakeDamage(h)
	E.hurt(ev.proxy, h, life(sessA))
	step(0.5)
	check(ev.state == "won" and find("worldBoss") == nil, "it falls: the world boss is beaten")
	local rA = sentTo(A, nW, function(d)
		return type(d.liveEventEnd) == "table"
	end)[1]
	local rB = sentTo(B, nW, function(d)
		return type(d.liveEventEnd) == "table"
	end)[1]
	rA = rA and rA.liveEventEnd.reward
	rB = rB and rB.liveEventEnd.reward
	check(rA and rB and rA.place == 1 and rB.place == 2 and rA.xp > rB.xp and rA.shards >= rB.shards, string.format("everyone who fought is paid by their part (A #%s %s XP, B #%s %s XP)", tostring(rA and rA.place), tostring(rA and rA.xp), tostring(rB and rB.place), tostring(rB and rB.xp)))
	check(money(sessA) > mA and money(sessB) > mB, "both are paid in money too")
	local stA, stB = rec(sessA).stats, rec(sessB).stats
	check(stA.worldBosses == 1 and stB.worldBosses == 1 and stA.wbossTop == 1 and (stB.wbossTop or 0) == 0, "on the record: a world boss for both, the top damage for A")
	check(rec(sessA).titles.wboss_1 ~= nil and rec(sessA).titles.wboss_top ~= nil and rec(sessB).titles.wboss_1 ~= nil, "and the titles: Colossus Breaker for both, the top one for A")
	check((stA.bosses or 0) >= 1, "it counts for the bounty board's Boss bounty")
	step(4)
	check(tagged(ev.id) == 0 and table.find(Npcs.monsters, ev.proxy) == nil and #ev.monsters == 0 and Events.gone(ev.model), "the boss, its stand-in and its adds are all gone")
	-- with one Hunter: never set for fewer than four
	H.hwWalk(B, sessB, { on = false })
	local solo = E.start("worldBoss", { force = true, -- (whatever the date: an island arc may be on)
		 at = siteA.pos, label = "the central plaza" })
	step(E.cfg.worldBoss.hold + 0.5)
	local lone = solo and Scaling.openBoss(solo.rank, 1) * E.cfg.worldBoss.hpPerDmg / 700 * Scaling.EASE_CROWD * (if solo.enchanted then 1.3 else 1)
	check(solo and hpOf(solo) >= lone * 0.98, string.format("alone, it is still a crowd's fight (%d)", solo and hpOf(solo) or -1))
	-- left too long, it sinks back
	if solo then
		solo.endsAt = fakeNow
		step(0.5)
		check(solo.state == "over" and find("worldBoss") == nil, "left too long, it sinks back under the street")
		step(3)
		check(tagged(solo.id) == 0 and Events.gone(solo.model), "and is gone")
	end
	H.hwWalk(B, sessB, { on = true })
end

-- ── 4. GATE STORM ──
if on(3) then
	-- (A and B somewhere no Gate can open on top of them)
	local clear = {}
	for x = -360, 360, 24 do
		for z = -360, 360, 24 do
			local p = roblox.Vector3.new(x, 0, z)
			local ok = true
			for _, s in sites do
				if flatDist(s.pos, p) < 60 then
					ok = false
				end
			end
			if ok then
				table.insert(clear, p)
			end
		end
	end
	check(#clear >= 2, "(somewhere to stand away from every site)")
	place(A, clear[1])
	place(B, clear[#clear])
	local before = #incidents
	local n0 = #log.to
	local ev = E.start("gateStorm", { count = 4 })
	check(ev ~= nil and ev.kind == "gateStorm", "a Gate storm starts")
	step(6)
	local mine = {}
	for _, inc in incidents do
		if inc.storm == ev.id then
			table.insert(mine, inc)
		end
	end
	local distinct = {}
	for _, inc in mine do
		distinct[inc.site] = true
	end
	local nd = 0
	for _ in distinct do
		nd += 1
	end
	check(#mine == 4 and nd == 4 and #incidents == before + 4, string.format("several Gates open across the city at once (%d)", #mine))
	check(#cines(C, n0, "eventStart") == 0 and #sentTo(A, n0, function(d)
		return d.toast ~= nil
	end) == 0, "nobody gets a toast or a scene for what is far away")
	-- A seals one
	local g = mine[1]
	place(A, g.pos + roblox.Vector3.new(6, 0, 0))
	local need = E.cfg.storm.sealBase + E.cfg.storm.sealPerRank * g.readRank
	step(need + 1)
	check(table.find(incidents, g) == nil and ev.sealed >= 1 and ev.scores[A] and ev.scores[A].sealed >= 1, string.format("a Hunter standing at one seals it (%d s)", need))
	-- the rest: one breaks, the others close when it's over
	step(E.cfg.storm.seconds + 2)
	check(ev.state ~= "running" and find("gateStorm") == nil, "the storm ends")
	local left = 0
	for _, inc in incidents do
		if inc.storm == ev.id and not inc.broken and not inc.broke then
			left += 1
		end
	end
	check(left == 0, "its Gates are sealed, broken or closed")
	local br = find("break")
	if br then
		E.finish(br, "over")
	end
	step(12)
	local still = 0
	for _, inc in incidents do
		if inc.storm == ev.id then
			still += 1
		end
	end
	check(still == 0, "and when the one that broke is over, nothing of the storm is left")
end

-- ── 5. MANA SURGE ──
if on(3) then
	local ev = E.start("crystalRain")
	check(ev ~= nil and ev.kind == "crystalRain" and ev.radius > 0, "a mana surge starts over a district")
	place(A, ev.at)
	local n0 = #log.to
	step(10)
	local drops = {}
	for _, c in ev.drops do
		if c.Name == "ManaCrystal" and c:GetAttribute("LiveEvent") == ev.id and c.Parent == Crystals.folder then
			table.insert(drops, c)
		end
	end
	local inside = true
	for _, c in drops do
		if flatDist(c.Position, ev.at) > ev.radius + 8 then
			inside = false
		end
	end
	check(#drops >= 4 and inside, string.format("crystals fall over it (%d)", #drops))
	check(#sentTo(A, n0, function(d)
		return type(d.liveFx) == "table" and d.liveFx.kind == "crystalFall" and #d.liveFx.points >= 1
	end) >= 1, "and the Hunters near it see them fall")
	local c = drops[1]
	place(A, c.Position)
	local m0 = money(sessA)
	Crystals.pickUp(A, c)
	E.picked(A, c)
	check(Events.gone(c) and money(sessA) > m0 and ev.scores[A] and ev.scores[A].crystals == 1, "picking one up pays, and counts as your part")
	step(E.cfg.rain.seconds)
	check(ev.state == "won" and find("crystalRain") == nil and tagged(ev.id) == 0, "when it passes, the crystals left fade with it")
end

-- ── 6. RED GATE ALARM ──
if on(3) then
	local site = near(siteA)
	place(A, site.pos + roblox.Vector3.new(20, 0, 0))
	place(B, siteB.pos)
	local n0 = #log.to
	local ev0, inc = E.start("redAlarm", { site = site, rank = 1 })
	check(ev0 == nil and inc ~= nil and inc.kind == "red", "the director opens a Gate that will turn red")
	step(22)
	-- (the owner's Studio rule: an NPC raid going in does not give the Gate's type away. It
	-- reads as a plain raid until it is found out)
	check(inc.red ~= true and find("redAlarm") == nil, "the raid going in doesn't give it away: no alarm yet")
	-- found out for what it is: the alarm goes out
	inc.red, inc.sealed = true, true
	step(1)
	local ev = find("redAlarm")
	check(inc.red == true and ev ~= nil and ev.inc == inc and ev.red == true, "known to be red with the raid inside: the alarm goes out")
	local red = sentTo(A, n0, function(d)
		return d.fx == "cine" and d.kind == "gateOpen" and d.red == true
	end)
	check(#red <= 1 and #cines(B, n0, "eventStart") == 0 and #sentTo(B, n0, function(d)
		return d.fx == "cine" and d.kind == "gateOpen" and d.red == true
	end) == 0, "its scene is only for whoever stands near it")
	-- (an A-rank team of the Association's is still there from a break next door)
	local team = Npcs.hunters.squad(5, 3, site.pos + roblox.Vector3.new(30, 3, 30), { tag = "RELIEF", name = "Relief" })
	step(8)
	local first = ev and table.clone(ev.monsters) or {}
	check(#first == 3, string.format("monsters force their way out (%d), and the team doesn't drop them on the spot", #first))
	step(10)
	local up = first[1] and first[1].hum.Health > 0 and table.find(ev.monsters, first[1]) and first[1] or nil
	local dealt = 0
	for _, r in team do
		dealt += r.dealt or 0
	end
	check(#team == 3 and up ~= nil and dealt > 0, string.format("a strong team standing by wears them down (%d) and leaves the kill to the Hunters who came", dealt))
	for _, r in team do
		Npcs.removeResponder(r)
	end
	-- a leaker A brings down counts
	local m = ev and ev.monsters[1]
	if m then
		m.hum.Health = 1
		place(A, site.pos + roblox.Vector3.new(20, 0, 0))
		strike(A, m)
		check(m.hum.Health <= 0 and ev.scores[A] and ev.scores[A].dealt > 0, "a Hunter who holds the line is counted")
	end
	step(90)
	check(ev and ev.state == "won" and find("redAlarm") == nil and #ev.monsters == 0, "the Gate opens again: the alarm is over and the leakers are gone")
	step(20)
	check(table.find(incidents, inc) == nil and tagged(ev and ev.id or -1) == 0, "and the Gate closes")
end

-- ── 6b. HUNTER'S PATROL ──
if on(3) then
	local n0 = #log.to
	local ev = E.start("patrol")
	check(ev ~= nil and ev.kind == "patrol" and #ev.points >= 3, string.format("a Hunter's patrol is posted (%d checkpoints)", ev and #ev.points or 0))
	local hud = {}
	local seen = {}
	local monstersMet = 0
	for i, pt in ev.points do
		place(A, pt + roblox.Vector3.new(3, 0, 0))
		step(1.1)
		seen[i] = ev.progress[A]
		monstersMet = math.max(monstersMet, #ev.monsters)
		local h = sentTo(A, n0, function(d)
			return type(d.liveEvents) == "table" and #d.liveEvents > 0
		end)
		-- (the patrol's own entry: another event may still be on the list)
		for _, view in (h[#h] and h[#h].liveEvents) or {} do
			if view.kind == "patrol" then
				hud[i] = view
			end
		end
		killAll(ev.monsters)
	end
	check(seen[1] == 2 and seen[#ev.points] == #ev.points + 1, "each checkpoint reached in order moves the Hunter on (" .. table.concat(seen, ",") .. ")")
	check(monstersMet >= 1 and ev.ambushed, "something was waiting at one of them")
	local v = hud[1]
	check(v and v.progress and v.progress.label == "Checkpoint" and v.marks and #v.marks == 1, "the HUD points each Hunter at their own next checkpoint")
	check(ev.finished[A] and (rec(sessA).stats.patrols or 0) == 1 and sessA.profile.Data.hlPatrolDay ~= nil, "walked to the end: done, with the day's bonus")
	check(ev.state == "running", "it goes on while others are still walking it")
	ev.endsAt = fakeNow
	step(0.5)
	check(ev.state == "won" and find("patrol") == nil and tagged(ev.id) == 0 and #ev.monsters == 0, "when its time is up it ends, and nothing of it is left")
	-- a second one the same day: no second bonus
	local again = E.start("patrol")
	local m0 = money(sessA)
	for _, pt in again.points do
		place(A, pt + roblox.Vector3.new(3, 0, 0))
		step(1.1)
		killAll(again.monsters)
	end
	check(again.finished[A] and money(sessA) == m0 and rec(sessA).stats.patrols == 2, "a second patrol the same day counts, without the bonus")
	again.endsAt = fakeNow
	step(0.5)
end

-- ── 7. the director ──
if on(4) then
	place(A, siteA.pos)
	-- (nothing big has started for a long while)
	E.stagger.last, E.stagger.ended = -math.huge, nil
	for _, ev in E.list do
		ev.director = nil
	end
	E.timers.minor = fakeNow
	E.timers.boss = fakeNow + 1e6
	local before = #E.list
	local beforeInc = #incidents
	step(1.5)
	check(#E.list > before or #incidents > beforeInc, "on its own clock, the director starts an event while Hunters walk the city")
	check(E.timers.minor > fakeNow + 60, "and waits a while before the next")
	-- ONE BIG THING AT A TIME: a world boss whose time comes a moment after waits its turn
	check(not E.bigFree(fakeNow) and E.bigWait(fakeNow) > 30, "the event took the turn: nothing else big starts by itself while it runs")
	E.timers.boss = fakeNow
	step(1.5)
	check(find("worldBoss") == nil and E.timers.boss > fakeNow, "a world boss due a moment later waits (no two big things at once)")
	local hunts = S.HunterLive.hunts
	if hunts and hunts.hunt == nil then
		hunts.nextAt = fakeNow
		step(1.5)
		check(hunts.hunt == nil, "and so does a Big Hunt")
		hunts.nextAt = fakeNow + 1e6
	end
	for _, ev in table.clone(E.list) do
		E.finish(ev, "over")
	end
	E.stagger.last = -math.huge
	E.timers.boss = fakeNow
	step(1.5)
	check(find("worldBoss") == nil, "nor in the quiet stretch after one is over, nor for a street of new Hunters")
	E.stagger.last, E.stagger.ended, E.cfg.worldBoss.minRank = -math.huge, nil, 1
	-- an island arc is about to open (its own work held still here): nothing big starts
	local islesStep = isles.step
	isles.step = function() end
	utc(nextArc.t0 - 600)
	check(not E.bigFree(fakeNow) and E.bigWait(fakeNow) > 600, "ten minutes before an island arc the city holds everything big back", E.bigWait(fakeNow))
	E.timers.boss = fakeNow
	step(1.5)
	check(find("worldBoss") == nil and E.timers.boss > fakeNow, "a world boss whose time comes then waits")
	utc(nextArc.t0 + 1200)
	check(not E.bigFree(fakeNow), "and in the middle of the arc too")
	check(E.streetWait(fakeNow) <= 0, "but the street's own small events go on for whoever stayed", E.streetWait(fakeNow))
	utc(nextArc.t0 - 3 * 3600)
	isles.step = islesStep
	-- no arc: it comes
	E.timers.boss = fakeNow
	step(1.5)
	check(find("worldBoss") ~= nil, "a world boss comes when its time comes")
	-- everything ends
	for _, ev in table.clone(E.list) do
		E.finish(ev, "over")
	end
	for _ = 1, 40 do
		step(1)
		for _, inc in table.clone(incidents) do
			if not inc.broken then
				E.endIncident(inc)
			end
		end
		for _, ev in table.clone(E.list) do
			E.finish(ev, "over")
		end
	end
	step(5)
end

-- ── 7b. HIGH-DANGER: the same events, harder ──
if on(4) then
	-- (a High-Danger life walking the city puts the city in High-Danger: init's worldMode())
	local lifeA = sessA.profile.Data.life
	local gw = HW.state(lifeA)
	local was = gw.mode
	check(E.mode() == "normal" and E.danger() == nil, "a Normal life: the city is Normal, the events as they were")
	local function breakOf(rank: number): any
		local site = near(siteB, siteA)
		E.start("break", { site = site, rank = rank })
		step(16)
		return find("break")
	end
	place(A, siteA.pos + roblox.Vector3.new(14, 0, 0))
	local evN = breakOf(2)
	local wavesN, titleN = evN and evN.waves, evN and evN.title
	if evN then
		E.finish(evN, "over")
	end
	step(12)
	gw.mode = "crisis"
	check(E.mode() == "crisis" and type(E.danger()) == "table", "a High-Danger life walks in: the city is in High-Danger (E.danger)")
	local Z = E.danger() or {}
	local evD = breakOf(2)
	check(evD ~= nil and evD.danger ~= nil and evD.waves == (wavesN or 0) + (Z.breakWaves or 0) and string.find(evD.title, "HIGH%-DANGER") ~= nil and titleN == "DUNGEON BREAK", string.format("a Dungeon Break pours out more waves (%s in Normal, %s in High-Danger) and says so on its banner", tostring(wavesN), tostring(evD and evD.waves)))
	if evD then
		-- its keeper, tougher: the same kind, more Health, harder blows
		local kp = nil
		for _ = 1, 14 do
			killAll(evD.inc.monsters)
			step(2)
			if evD.keeper then
				kp = evD.keeper
				break
			end
		end
		local base = kp and Monsters.DEFS[kp.kind]
		local floorHp = base and base.hp * E.cfg.breaks.keeperHp * (Z.keeperHp or 1)
		check(kp ~= nil and base ~= nil and (Z.keeperHp or 1) > 1 and kp.hum.MaxHealth >= floorHp * 0.98 and kp.def.dmg > base.dmg * E.cfg.breaks.keeperDmg * 1.01, string.format("its keeper is tougher: x%.2f Health, x%.2f damage (%s Health)", Z.keeperHp or 0, Z.keeperDmg or 0, tostring(kp and math.floor(kp.hum.MaxHealth))))
		E.finish(evD, "over")
		step(12)
	end
	-- a world boss: more Health for the same Hunters
	place(A, siteA.pos + roblox.Vector3.new(30, 0, 0))
	place(B, siteA.pos + roblox.Vector3.new(-30, 0, 0))
	local wb = E.start("worldBoss", { force = true, -- (whatever the date: an island arc may be on)
		 at = siteA.pos, label = "the central plaza" })
	step(E.cfg.worldBoss.hold + 0.5)
	-- (by its rank, as any crowd's boss; an enchanted one, one in four, has more to begin with)
	local normalHp = wb and Loader.require(shared.Hunter.Scaling).openBoss(wb.rank, 2) * E.cfg.worldBoss.hpPerDmg / 700 * (if wb.enchanted then 1.3 else 1) * wb.proxy.open.ease or 0
	check(wb ~= nil and math.abs(wb.hum.MaxHealth - normalHp * (Z.bossHp or 1)) < 2 and (Z.bossHp or 1) > 1, string.format("a world boss rises with more Health (%d in Normal, %d in High-Danger)", normalHp, wb and wb.hum.MaxHealth or -1))
	if wb then
		E.finish(wb, "over")
	end
	step(6)
	gw.mode = was
	check(E.mode() == "normal", "(and back to Normal)")
end

-- ── 8. nothing left behind ──
do
	local stray = 0
	for _, root in { Npcs.folder, Crystals.folder } do
		for _, d in root:GetDescendants() do
			if d:GetAttribute("LiveEvent") ~= nil then
				stray += 1
			end
		end
	end
	local prompts = 0
	for _, c in Npcs.civilians do
		if c.model.PrimaryPart and c.model.PrimaryPart:FindFirstChild("EscortPrompt") then
			prompts += 1
		end
		if c.evac or c.escort then
			prompts += 1
		end
	end
	local owned = 0
	for _, m in Npcs.monsters do
		if m.eventId or (m.incident or 0) >= 990000 then
			owned += 1
		end
	end
	check(#E.list == 0 and stray == 0 and prompts == 0 and owned == 0, string.format("when the events are over, nothing of them is left (%d events, %d parts, %d prompts, %d monsters)", #E.list, stray, prompts, owned))
	local errs = {}
	for _, w in warnings do
		if string.find(w, "Events", 1, true) or string.find(w, "city events", 1, true) then
			table.insert(errs, w)
		end
	end
	check(#errs == 0, "and no event failed on the way", table.concat(errs, " | "))
	-- the titles are real data
	local problems = Progression.problems()
	check(#problems == 0 and Progression.titleById.wboss_1 and Progression.titleById.escort_10, "the events' titles are sound Progression data", table.concat(problems, "; "))
	-- the handlers
	local list = H.hwEvents(A, sessA)
	check(list and list.ok and type(list.events) == "table", "hwEvents answers what's running")
	local refused = H.hwEventStart(A, sessA, { kind = "worldBoss" })
	check(refused and refused.ok == false, "hwEventStart is for admins only")
end

-- ── 9. the client: client/LiveEvents ──
if on(4) then
	local GuiREAL = setmetatable({}, { __mode = "k" })
	local function gunwrap(v)
		return GuiREAL[v] or v
	end
	local GEVENTS = { MouseButton1Down = true, MouseButton1Up = true, SelectionGained = true, SelectionLost = true, InputBegan = true, InputEnded = true, InputChanged = true, Activated = true, MouseEnter = true, MouseLeave = true, MouseButton1Click = true, Changed = true, Triggered = true, Died = true, DescendantAdded = true }
	local function gwrap(real)
		local proxy = {}
		GuiREAL[proxy] = real
		return setmetatable(proxy, {
			__eq = function(a, b)
				return gunwrap(a) == gunwrap(b)
			end,
			__index = function(_, k)
				if GEVENTS[k] then
					return signal
				end
				if k == "GetPropertyChangedSignal" then
					return function()
						return signal
					end
				end
				if k == "Position" and real:IsA("BasePart") then
					return real.CFrame.Position
				end
				local v = real[k]
				if type(v) == "function" then
					return function(_, ...)
						local args = table.pack(...)
						for i = 1, args.n do
							args[i] = gunwrap(args[i])
						end
						local out = table.pack(v(real, table.unpack(args, 1, args.n)))
						for i = 1, out.n do
							if typeof(out[i]) == "Instance" then
								out[i] = gwrap(out[i])
							end
						end
						return table.unpack(out, 1, out.n)
					end
				end
				if typeof(v) == "Instance" then
					return gwrap(v)
				end
				return v
			end,
			__newindex = function(_, k, v)
				real[k] = gunwrap(v)
			end,
		})
	end
	local tweens = {}
	local rendered = {}
	Loader.globals = {
		Instance = { new = function(className, parent)
			local r = I.new(className)
			if parent then
				r.Parent = gunwrap(parent)
			end
			return gwrap(r)
		end },
		UDim = roblox.UDim, UDim2 = roblox.UDim2, Vector2 = roblox.Vector2, Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, Font = roblox.Font,
		NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange,
		ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		TweenInfo = { new = function(...)
			return { ... }
		end },
		warn = function(...)
			table.insert(warnings, table.concat({ ... }, " "))
		end,
		task = { spawn = function(f, ...)
			f(...)
		end, delay = function() end, defer = function(f, ...)
			f(...)
		end, wait = function()
			return 0
		end },
		os = setmetatable({ clock = function()
			return fakeNow
		end }, { __index = os }),
		game = { GetService = function(_, name)
			if name == "ReplicatedStorage" then
				return { WaitForChild = function()
					return shared
				end }
			elseif name == "TweenService" then
				return { Create = function(_, inst, _info, goals)
					local real = gunwrap(inst)
					for k, v in goals do
						local ok, err = pcall(function()
							real[k] = v
						end)
						if not ok then
							table.insert(tweens, real.ClassName .. "." .. tostring(k) .. ": " .. tostring(err))
						end
					end
					return { Play = function() end, Cancel = function() end, Completed = signal }
				end }
			elseif name == "RunService" then
				return { RenderStepped = { Connect = function(_, fn)
					table.insert(rendered, fn)
					return { Disconnect = function() end }
				end }, Heartbeat = signal }
			elseif name == "Debris" then
				return { AddItem = function() end }
			end
			return {}
		end },
	}
	local client = Loader.preload(Loader.node("src/client", "Client", nil))
	-- (the notice queue runs its own loop, and this stub's task.wait returns at once: it would never end)
	Loader.require(client.Notices).manual = true
	local okLoad, LiveEvents = pcall(Loader.require, client.LiveEvents)
	check(okLoad, "client/LiveEvents loads", LiveEvents)
	if okLoad then
		local gui = I.new("Folder")
		local world = I.new("Folder")
		local me = I.new("Model")
		local hrp = I.new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.CFrame = roblox.CFrame.new(0, 3, 0)
		hrp.Parent = me
		me.PrimaryPart = hrp
		me:SetAttribute("HunterLive", true)
		local okInit, errInit = pcall(LiveEvents.init, { gui = gwrap(gui), world = gwrap(world), character = function()
			return gwrap(me)
		end, me = 7 })
		check(okInit, "it starts with a place for its HUD and its markers", errInit)
		local boss = { id = 3, kind = "worldBoss", title = "BASTION", sub = "the Rock Colossus, at the central plaza", objective = "Bring it down together.", left = 412, at = { 120, 0.6, -40 }, rank = 4,
			mine = { points = 4.2, dealt = 18200, place = 1, of = 3 }, boss = { name = "Bastion", title = "the Rock Colossus", hp = 60000, maxHp = 90000, phase = 2, phases = 3 },
			top = { { name = "Ada", dealt = 18200, me = true }, { name = "Bo", dealt = 9100 }, { name = "Cy", dealt = 400 } }, bounty = 84 }
		local storm = { id = 4, kind = "gateStorm", title = "GATE STORM", sub = "4 Gates are tearing open across the city", objective = "Stand at a Gate to seal it.", left = 90, at = { -200, 0.6, 100 }, rank = 2,
			marks = { { -250, 0.6, 80 }, { -150, 0.6, 140 } }, progress = { have = 1, need = 4, label = "Sealed" }, mine = { points = 3, dealt = 0, sealed = 1 } }
		local okMsg, errMsg = pcall(function()
			LiveEvents.on({ liveEvents = { boss, storm } })
			for _, fn in rendered do
				fn(1 / 30)
			end
			LiveEvents.on({ liveFx = { kind = "crystalFall", points = { { 4, 1, 4 }, { 8, 1, -2 } }, at = { 6, 0, 0 } } })
			LiveEvents.on({ liveFx = { kind = "roar", at = { 120, 0.6, -40 }, radius = 45 } })
			LiveEvents.on({ fx = "dmg", at = { 0, 0, 0 } }) -- (anything else is not its business)
		end)
		check(okMsg, "it takes the server's messages as they come", errMsg)
		local panel = gui:FindFirstChild("LiveEvents", true)
		local texts = {}
		for _, d in gui:GetDescendants() do
			if d:IsA("TextLabel") then
				table.insert(texts, d.Text)
			end
		end
		local all = table.concat(texts, " | ")
		local function has(s)
			return string.find(all, s, 1, true) ~= nil
		end
		check(panel ~= nil, "its HUD is there")
		check(has("BASTION") and has("GATE STORM"), "a banner with each event's name")
		check(has("6:52") and has("1:30"), "a timer for each (6:52, 1:30)")
		check(has("Bring it down together.") and has("Stand at a Gate to seal it."), "its objective")
		check(has("#1 of 3") or has("#1/3"), "your part in it")
		check(has("Ada") and has("Bo") and has("18,200"), "the world boss's top damage list")
		check(has("60,000") or has("67%"), "the boss's Health")
		local beams = 0
		for _, d in world:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("EventMarker") ~= nil then
				beams += 1
			end
		end
		check(beams >= 3, string.format("a beam over each place to find it by in a big city (%d)", beams))
		LiveEvents.on({ liveEventEnd = { id = 3, kind = "worldBoss", title = "BASTION", outcome = "won", text = "Bastion has fallen!", reward = { xp = 1500, money = 120, shards = 20, place = 1, of = 3 } } })
		LiveEvents.on({ liveEvents = { storm } })
		local left = 0
		for _, d in world:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("EventMarker") == 3 then
				left += 1
			end
		end
		texts = {}
		for _, d in gui:GetDescendants() do
			if d:IsA("TextLabel") then
				table.insert(texts, d.Text)
			end
		end
		all = table.concat(texts, " | ")
		local said = Loader.require(client.Notices).log[1]
		check(left == 0 and said ~= nil and string.find(said.text, "1,500", 1, true) and string.find(said.text, "120", 1, true), "an event that's over: its marker goes, and what you earned is shown")
		LiveEvents.on({ liveEvents = {} })
		local any = 0
		for _, d in world:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("EventMarker") ~= nil then
				any += 1
			end
		end
		check(any == 0, "nothing running: no markers left in the world")
		-- (and what was only a moment, a falling crystal or a roar, goes by itself)
		fakeNow += 5
		for _, fn in rendered do
			fn(1 / 30)
		end
		local fleeting = 0
		for _, d in world:GetDescendants() do
			if d:IsA("BasePart") then
				fleeting += 1
			end
		end
		check(fleeting == 0, "and the moments (a crystal falling, a roar) are gone a moment later")
		check(#tweens == 0, "every tween's goals are real properties", table.concat(tweens, "; "))
	end
end

print(if fails == 0 then "\n" .. NAME .. ": all held" else "\n" .. NAME .. ": " .. fails .. " failed")
if fails > 0 then
	process.exit(1)
end
return true
