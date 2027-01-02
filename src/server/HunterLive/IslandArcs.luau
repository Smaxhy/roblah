--[[
	WHEN THE ISLANDS EXIST (BitLeveling, server). Saltwind and Jeju are out at sea and closed: no
	ferry, taxi, train, travel desk, flight or friend gets anyone there. Every six hours or so, at
	the same UTC minute on every server (Games/BitLeveling/IslandArcs), one of them has its arc:

	  build    half an hour before: the news, the ferry harbour fills (IslandHarbor), a countdown
	           runs. From then on the island goes up out at sea, a millisecond at a time (the
	           only time its parts exist); six minutes before, the patrol boats leave
	  open     the relief boats sail for whoever says yes; the operation runs (IslandOps)
	  after    the fight is over: a few quiet minutes, then every Hunter still there is brought
	           home, and the island is taken away again, a few parts a frame

	Nobody is taken there without saying yes. Whoever falls there is brought back alive (to the
	camp if the doctor stayed, else to the city) and may sail again. A Hunter found out there
	while it is closed is brought back by the patrol. Nothing else that is big starts by itself
	or by hand from twelve minutes before until it is over (E.bigWait); the city's own
	small events, its Gates and its streets go on for whoever stays (E.streetWait, E.away).
	The city hears of an arc twice: the news half an hour before, and one offer when the boats leave.

		R = IslandArcs.install(L, tools)      tools = { Kit, E, A, scaleTo, mark, news, tell, homeSpot }
			R.now(), R.shift               the UTC clock, and how far a test or the menu moved it
			R.view()                       { phase, arc, name, t0, left, next, nextName, open, line } for a board
			R.on(pos) -> arc id?           which island a point belongs to (built or not)
			R.can(id) -> bool, why         is a boat sailing there now
			R.board(player, id) -> res     take one (the player's own yes)
			R.home(player, why?)           bring one back to the city
			R.fell(player, hum?) -> bool   a killing blow out there: saved, and brought back
			R.force(id, opts?), R.skip(), R.stop()     the mod menu: start one now, on to the next part, end it
			R.step(now)
			R.day                          Jeju on a quiet day, between two arcs (IslandDay: the day boats, the races)
		R.run   the arc now: { arc, def, t0, origin, land, module, root, B, built, ev, over, overAt }
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local IslandArcs = {}

-- where each island stands when it stands (never both at once)
IslandArcs.SITE = { saltwind = Vector3.new(-4800, 0, 2560), jeju = Vector3.new(-4300, 0, 4900), kettlehorn = Vector3.new(-4300, 0, 7740) }
-- (where the open water has to stop, short of the mainland and the rail cities: Island.east, .north)

function IslandArcs.install(L: any, tools: any): any
	local Kit, E, A = tools.Kit, tools.E, tools.A
	local S, Map = L.S, L.Map
	local Data = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Games"):WaitForChild("BitLeveling"):WaitForChild("IslandArcs"))
	local Land = require(script.Parent:WaitForChild("IslandLand"))
	local HARD = (require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("Scaling")) :: any).ISLAND
	local Moods: any = nil
	pcall(function()
		Moods = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("WorldMoods"))
	end)
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	local arcCfg = (type(liveCfg.arcs) == "table" and liveCfg.arcs) or {}
	local clock = Data.mergedClock(arcCfg.clock)
	local R: any = { data = Data, clock = clock, shift = 0, run = nil, forced = nil, done = {}, told = {}, last = {}, auto = arcCfg.islands ~= false and arcCfg.auto ~= false }
	local news, tell, mark = tools.news, tools.tell, tools.mark

	function R.now(): number
		return os.time() + R.shift
	end
	local Ops = require(script.Parent:WaitForChild("IslandOps"))
	R.best = require(script.Parent:WaitForChild("IslandBest")).new(Data.ALL)
	R.best.load()
	local harbor: any = nil
	do
		local ok, h = pcall(function()
			return require(script.Parent:WaitForChild("IslandHarbor")).install(L, tools, R)
		end)
		if ok then
			harbor = h
		else
			warn("[IslandArcs] the ferry harbor: " .. tostring(h))
		end
	end
	R.harbor = harbor
	if harbor then
		local okD, d = pcall(function()
			return require(script.Parent:WaitForChild("IslandDuty")).install(L, tools, R, harbor)
		end)
		if okD then
			R.duty = d
		else
			warn("[IslandArcs] the harbor's work: " .. tostring(d))
		end
	end

	-- ── where ──
	local modules: { [string]: any } = {}
	local function moduleOf(id: string): any
		local def = Data.ARC[id]
		if not modules[id] then
			modules[id] = require(script.Parent:WaitForChild(def.module))
		end
		return modules[id]
	end
	local HALF = {}
	for _, id in Data.ALL do
		local half = moduleOf(id).half
		HALF[id] = Vector3.new(half[1] + 260, 0, half[2] + 260)
	end
	-- (the island whose arc it is comes first, and its waters reach further out: its boats sail in from
	-- the south, over what is the other island's while that one stands)
	local FAIRWAY = 320
	local function within(pos: Vector3, id: string, more: number): boolean
		local at = IslandArcs.SITE[id]
		return math.abs(pos.X - at.X) < HALF[id].X and pos.Z - at.Z > -HALF[id].Z and pos.Z - at.Z < HALF[id].Z + more and pos.Y > -300
	end
	function R.on(pos: Vector3): string?
		local live = R.run and R.run.arc
		if live and within(pos, live, FAIRWAY) then
			return live
		end
		for id in IslandArcs.SITE do
			if id ~= live and within(pos, id, 0) then
				return id
			end
		end
		return nil
	end
	-- is this still the island as it stands now: an arc's, or a quiet day's
	function R.live(run: any): boolean
		return R.run == run or R.day ~= nil and R.day.visits[run.arc] == run
	end
	function R.players(id: string?): { any }
		local out = {}
		for _, p in E.cityPlayers() do
			local r = Kit.rootOf(p)
			local on = r and R.on(r.Position)
			if on and (id == nil or on == id) then
				table.insert(out, p)
			end
		end
		return out
	end

	-- the place in the game's list of far places (the map, the light and the sky's edge know it);
	-- what is on it is only filled in while it stands
	for i, id in Data.ALL do
		local def = Data.ARC[id]
		local half = moduleOf(id).half
		local at = IslandArcs.SITE[id]
		for k = #(Map.routes or {}), 1, -1 do
			if Map.routes[k].id == def.route then
				table.remove(Map.routes, k)
			end
		end
		local spot = moduleOf(id).spots.land
		table.insert(Map.routes, {
			id = def.route, name = def.name, arc = id, center = at, size = Vector3.new(half[1] * 2 + 120, 700, half[2] * 2 + 120),
			tagline = def.tagline,
			color = Color3.fromRGB(def.color[1], def.color[2], def.color[3]), order = 28 + i, course = {}, places = { Station = at + Vector3.new(spot[1], 8, spot[2]) },
		})
	end
	pcall(function() -- (and every player's computer)
		require(script.Parent:WaitForChild("CityLife")).addPlaces(Map.routes)
	end)
	local function routeOf(id: string): any
		for _, c in Map.routes do
			if c.arc == id then
				return c
			end
		end
		return nil
	end

	-- ── the boats ──
	function R.whenLine(id: string): string
		local t0 = Data.nextOf(id, R.now(), clock)
		return if t0 then "Next crossing: " .. Data.whenWords(t0, R.now()) .. "." else "No crossing is planned."
	end
	function R.can(id: any): (boolean, string?)
		local def = Data.ARC[tostring(id)]
		if not def then
			return false, "No boat goes there."
		end
		local run = R.run
		if run and run.arc == id then
			if run.ev and not run.over then
				if run.t0 + clock.open - R.now() < 45 then
					return false, "The last boat for " .. def.name .. " has left. " .. R.whenLine(id)
				end
				return true, nil
			elseif run.over then
				return false, def.name .. " is being cleared: the boats only bring people back now. " .. R.whenLine(id)
			end
			return false, string.format("The boats for %s board in %s, from the ferry harbor, any travel desk or the taxi.", def.name, Data.leftWords(math.max(0, run.t0 - R.now())))
		end
		if R.day and R.day.open(id) then
			return true, nil
		end
		return false, def.closed .. " " .. R.whenLine(id)
	end
	local function place(player: any, at: Vector3, look: Vector3?): boolean
		local ch = player.Character
		local root = Kit.rootOf(player)
		if not (ch and root) then
			return false
		end
		pcall(function()
			player:RequestStreamAroundAsync(at, 4)
		end)
		if player.Character ~= ch or not L.walking[player] then
			return false
		end
		-- (on the ground that is there, not on a number somebody wrote down: never in it, never over it)
		pcall(function()
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			p.RespectCanCollide = true
			local bodies = {}
			for _, q in game:GetService("Players"):GetPlayers() do
				if q.Character then
					table.insert(bodies, q.Character)
				end
			end
			p.FilterDescendantsInstances = bodies
			local o = OverlapParams.new()
			o.FilterType, o.FilterDescendantsInstances, o.RespectCanCollide = Enum.RaycastFilterType.Exclude, bodies, true
			for _, up in { 2.5, 8, 16 } do
				local hit = workspace:Raycast(at + Vector3.new(0, up, 0), Vector3.new(0, -up - 11, 0), p)
				local free = hit and hit.Position + Vector3.new(0, 3.1, 0)
				if free and hit.Normal.Y > 0.5 and #workspace:GetPartBoundsInBox(CFrame.new(free + Vector3.new(0, 0.3, 0)), Vector3.new(2, 4.6, 2), o) == 0 then
					at = free
					break
				end
			end
		end)
		ch:PivotTo(if look and (look - at).Magnitude > 1 then CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)) else CFrame.new(at))
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
		end)
		return true
	end
	local function safeFor(player: any, seconds: number)
		local w = L.walking[player]
		if w then
			w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + seconds)
		end
	end
	-- who may sail: S-ranks (Data.NEEDS says it to the rest). A run from the mod menu takes anybody,
	-- so it can be tried out
	function R.sails(player: any): (boolean, string?)
		local run = R.run
		if not run or run.any or E.rankOfPlayer(player) >= math.min(HARD.rank, run.rank or HARD.rank) then
			return true, nil
		end
		return false, Data.NEEDS
	end
	-- falls: how many a Hunter still comes back from (their own, the doctor's, and the harbour's,
	-- which are the whole crew's)
	function R.returnsLeft(player: any): number
		local run = R.run
		if not run then
			return 0
		end
		local own = HARD.returns + (if run.ops and run.ops.doctorIn then 1 else 0)
		return math.max(0, own - (run.falls[player.UserId] or 0)) + run.supplied
	end
	function R.board(player: any, id: any): any
		if id == "harbour" then
			return R.toHarbour(player)
		end
		if not L.walking[player] then
			return { ok = false, error = "Walk out into the city first, then take the boat." }
		end
		local open, why = R.can(id)
		if not open then
			return { ok = false, error = why, closed = true }
		end
		local run = R.run
		if not run then
			return R.day.board(player, id)
		end
		local may, need = R.sails(player)
		if not may then
			return { ok = false, error = need, duty = true }
		elseif run.out[player.UserId] then
			return { ok = false, error = "You went down out there, and the medics won't send you again. The harbor still needs hands: every load helps the crew.", duty = true }
		end
		local root = Kit.rootOf(player)
		if root and R.on(root.Position) == id then
			return { ok = false, error = "You're already on " .. run.def.name .. "." }
		end
		local busy = L.busy and L.busy(player)
		if busy then
			return { ok = false, error = busy }
		end
		if L.leaveHome then
			pcall(L.leaveHome, player)
		end
		-- (the ground and the mountain are always there for whoever is ashore; the rest streams)
		pcall(function()
			for _, m in run.always do
				m:AddPersistentPlayer(player)
			end
		end)
		-- (on the deck of the relief boat while the crossing is played, else on the pier: IslandActs)
		local spot, look = run.ops.acts.berth(player, run.entry + Vector3.new((player.UserId % 5 - 2) * 3, 0, (player.UserId % 3) * 3), run.camp)
		if not place(player, spot, look) then
			return { ok = false, error = "The boat couldn't take you. Try again." }
		end
		if R.run ~= run or run.over then
			R.home(player)
			return { ok = false, error = "The last boat has left." }
		end
		safeFor(player, 8)
		run.ashore[player] = true
		local line = run.ops.arrived(player)
		return { ok = true, moved = true, city = run.def.name, toast = line }
	end
	-- to the ferry harbour, to lend a hand (their own press on the call)
	function R.toHarbour(player: any): any
		if not L.walking[player] then
			return { ok = false, error = "Walk out into the city first." }
		elseif not R.run or not harbor then
			return { ok = false, error = "The harbor is quiet today." }
		end
		local root = Kit.rootOf(player)
		local busy = L.busy and L.busy(player)
		if busy or root and R.on(root.Position) then
			return { ok = false, error = busy or "You're out on the island." }
		end
		if not place(player, harbor.places.Ferry + Vector3.new((player.UserId % 5 - 2) * 3, 1, 0)) then
			return { ok = false, error = "Try that again." }
		end
		return { ok = true, moved = true, toast = "The harbor: carry the wounded to the ambulance and the stores to the boats." }
	end
	-- to another part of the island they are on (the relief runner; the player's own press)
	-- (after: also when it is over; the story brings the crew to the pier for its end)
	function R.lead(player: any, pos: Vector3, look: Vector3?, after: boolean?): boolean
		local root, run = Kit.rootOf(player), R.run or R.day and R.day.visits[R.on(pos) or ""]
		if not root or not run or run.over and not after or R.on(root.Position) ~= run.arc or R.on(pos) ~= run.arc then
			return false
		end
		local ok = place(player, pos, look)
		if ok then
			safeFor(player, 4)
		end
		return ok
	end
	function R.home(player: any, why: string?): boolean
		local root = Kit.rootOf(player)
		local on = root and R.on(root.Position)
		if not on then
			return false
		end
		local at = tools.homeSpot()
		local ok = place(player, at + Vector3.new((player.UserId % 5 - 2) * 2.4, 1.5, 0))
		if ok then
			safeFor(player, 5)
			pcall(S.pushTo, player, { toast = why or "The relief boat brings you back to the city." })
		end
		local run = R.run or R.day and R.day.visits[on]
		if run then
			run.ashore[player] = nil
			pcall(function()
				for _, m in run.always do
					m:RemovePersistentPlayer(player)
				end
			end)
		end
		return ok
	end
	-- a killing blow on an island: the doctor's camp if she stayed, else home. Never the end of a life
	function R.fell(player: any, hum: any?): boolean
		local root = Kit.rootOf(player)
		local on = root and R.on(root.Position)
		local run = R.run
		local day = if run or not on then nil else R.day and R.day.visits[on]
		if day and day.built and day.wild and day.wild.fell(player, hum) then
			return true -- (an island with something on it even then: IslandWild)
		elseif day and day.built then
			-- (a fall from a cliff on a quiet day: a sore back, and the village laughs)
			if hum then
				hum.Health = math.max(1, hum.MaxHealth * 0.6)
			end
			place(player, day.camp + Vector3.new(0, 4, 0), day.entry)
			safeFor(player, 5)
			pcall(S.pushTo, player, { toast = "The villagers carried you back. Nothing is broken." })
			return true
		end
		if not on or not run or run.arc ~= on then
			return false
		end
		if hum then
			hum.Health = math.max(1, hum.MaxHealth * 0.35)
		end
		local own = HARD.returns + (if run.ops and run.ops.doctorIn then 1 else 0)
		local falls = (run.falls[player.UserId] or 0) + 1
		run.falls[player.UserId] = falls
		local back = falls <= own
		if not back and run.supplied > 0 and not run.over then
			run.supplied -= 1
			back = true
		end
		local ops = run.ops
		if ops and ops.dropped then
			ops.dropped(player)
		end
		if back and not run.over then
			-- (in the camp while it stands; on the pier when it has fallen)
			local lost = ops and ops.camp and ops.camp.lost
			place(player, if lost then run.entry else run.camp + Vector3.new(0, 4, 0), if lost then run.camp else run.entry)
			safeFor(player, 8)
			local left = R.returnsLeft(player)
			Kit.notice(L, player, { key = "island:fell", level = "fight", title = "YOU WENT DOWN", text = if left > 0 then string.format("The medics brought you round. You can fall %d more time%s.", left, if left == 1 then "" else "s") else "The medics brought you round. Fall again and you're out of it.", tone = "danger" })
		else
			run.out[player.UserId] = true
			R.home(player, if run.over then nil else "You went down, and this time the medics took you home. The crew fights on without you. The harbor still needs hands.")
		end
		return true
	end

	-- ── raising and lowering the ground ──
	-- (a slice of work, then a rest: with half an hour to do it in, a millisecond at a time and a
	-- few times a second, so nobody in the city feels it. Late or from the menu: more, every frame)
	local function pacer(rest: () -> (number, number)): () -> ()
		local from = os.clock()
		return function()
			local slice, s = rest()
			if os.clock() - from >= slice then
				if s > 0 then
					task.wait(s)
				else
					task.wait()
				end
				from = os.clock()
			end
		end
	end
	-- (what is there for whoever is on the island, however far off: its outline and its sea. The paths,
	-- the shallows and everything that stands on the ground come and go with streaming)
	local ALWAYS = { Land = true, Cliffs = true, Sea = true, Offing = true, Horizon = true, Reef = true, Peak = true, Crater = true, Tide = true, Banks = true }
	-- (and what the acts are filmed in: a boat's or a gate's film gave up where its place wasn't there yet)
	local FILMED = { Drowned = true, GlassGate = true, Harbour = true, Village = true, Lowharbor = true, Landing = true }
	local function raise(run: any)
		if run.raising then
			return
		end
		run.raising = true
		task.spawn(function()
			local ok, err = pcall(function()
				local I = moduleOf(run.arc)
				local breathe = pacer(function()
					if not run.quiet and run.t0 - R.now() > 240 then
						return 0.001, 0.12
					end
					return 0.004, 0
				end)
				local land = I.land(breathe)
				run.land = land
				run.rock = Data.DAY[run.arc] and Data.DAY[run.arc].film and I.rock or nil -- (where its great film ends)
				local root = Instance.new("Model")
				root.Name = "Island_" .. run.arc
				root:SetAttribute("Origin", run.origin) -- (which of two is the one you're on: client/IslandSkin)
				run.root = root
				root.Parent = L.world
				local B = Land.builder(root, run.origin, breathe)
				run.B = B
				I.build(B, Map.signText)
				run.always = {}
				-- (sent whole to whoever is ashore, however far off it is; and how much of it there is, so that a film shot
				-- in it can tell when it has arrived: client/FilmPlace)
				function run.keep(m: any)
					table.insert(run.always, m)
					local n = 0
					for _, p in m:GetDescendants() do
						n += if p:IsA("BasePart") then 1 else 0
					end
					m:SetAttribute("FilmParts", n)
					pcall(function()
						m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
						for p in run.ashore or {} do
							m:AddPersistentPlayer(p)
						end
					end)
				end
				for _, m in root:GetChildren() do
					if m:IsA("Model") and (ALWAYS[m.Name] or FILMED[m.Name]) then
						run.keep(m)
					end
				end
				-- (client/IslandSkin shapes the ground on each device: how many of its groups to wait for, and
				-- what grows out in the wild, for whoever is still too far off to have been sent it)
				pcall(function()
					local Skin = require((_G.LifeSimTree or ReplicatedStorage:WaitForChild("LifeSim")):WaitForChild("Hunter"):WaitForChild("LandSkin")) :: any
					local ground, count = nil, 0
					for _, m in run.always do
						ground = if m.Name == "Land" then m else ground
						local n = 0
						for _, p in m:GetDescendants() do
							if Skin.GROUND[p.Name] and p:IsA("BasePart") then
								n += 1
							end
						end
						if n > 0 then
							m:SetAttribute("SkinParts", n)
							count += 1
						end
					end
					local wild = Instance.new("StringValue")
					wild.Name = "SkinWild"
					wild.Value = Skin.pack(root, run.origin)
					wild.Parent = ground
					root:SetAttribute("SkinCount", count)
				end)
				local s = I.spots
				-- (y: a spot that says its own height, where the ground has two)
				local function at(x: number, z: number, up: number?, y: number?): Vector3
					return run.origin + Vector3.new(x, (y or land.floor(x, z)) + (up or 0), z)
				end
				run.at = at
				run.entry = run.origin + Vector3.new(s.land[1], 8.4, s.land[2])
				run.camp = at(s.camp[1], s.camp[2])
				local places = { Station = run.entry }
				for _, p in I.places do
					local spot = s[p[2]]
					if p[3] then
						spot = spot[p[3]]
					end
					if spot and p[1] ~= "Station" then
						places[p[1]] = at(spot[1], spot[2], 3, spot.y)
					end
				end
				run.places = places
			end)
			if if run.quiet then run.gone else R.run ~= run then
				-- (called off while it was going up)
				if run.root then
					R.lower(run.root)
				end
				return
			end
			if not ok then
				warn("[IslandArcs] " .. run.arc .. " couldn't be built: " .. tostring(err))
				run.failed = true
				return
			end
			run.built = true
			local c = routeOf(run.arc)
			if c then
				c.places = run.places
			end
		end)
	end
	-- take it away a piece at a time (the prompts and lights first, so nothing can be used)
	function R.lower(root: Instance)
		task.spawn(function()
			local breathe = pacer(function()
				return 0.001, 0
			end)
			for _, m in root:GetChildren() do
				for _, p in m:GetChildren() do
					p:Destroy()
					breathe()
				end
				m:Destroy()
			end
			root:Destroy()
		end)
	end

	-- ── the light ──
	local function light(id: string, stage: string?)
		pcall(function()
			local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
			if f then
				f:SetAttribute("LightStage_" .. id, stage)
			end
		end)
	end
	R.light = light

	-- ── telling the clients: the countdown's own numbers (client/ArcCalendar) ──
	local function publish(at: any)
		pcall(function()
			local f = ReplicatedStorage:FindFirstChild("BitLevelingCity")
			if not f then
				return
			end
			local run = R.run
			f:SetAttribute("IslandArc", run and run.arc or nil)
			f:SetAttribute("IslandPhase", if run then (if run.over then "after" elseif run.ev then "open" elseif R.now() >= run.t0 then "late" else at.phase) else "quiet")
			f:SetAttribute("IslandT0", run and (run.t0 - R.shift) or nil)
			local nx = at.next
			if run and nx and nx.t0 == run.t0 and R.now() < run.t0 then
				nx = nil
			end
			f:SetAttribute("IslandNext", at.next and at.next.arc or nil)
			f:SetAttribute("IslandNextAt", at.next and (at.next.t0 - R.shift) or nil)
		end)
	end

	-- ── one arc's life ──
	local function begin(run: any)
		local def = run.def
		run.ops = Ops.new(L, tools, R, run)
		local ev = run.ops.start()
		if not ev then
			run.failed = true
			return
		end
		run.ev = ev
		news(def.news.call, "bad")
		if R.duty then
			R.duty.open(run)
		end
		R.offer()
	end
	-- THE OFFER, one card for each arc: when the boats leave, or as soon after as the Hunter is out of
	-- a fight or a Gate and nothing else has just spoken to them (CityVoice); not in its last stretch.
	-- A no is a no: nothing about this arc is sent to them again
	function R.offer()
		local run = R.run
		if not run or not run.ev or run.over then
			return
		end
		run.asked = run.asked or {}
		local def = run.def
		local voice = S.HunterLive.voice
		if not run.forced and R.now() > run.t0 + clock.open / 2 then
			return
		end
		for player in L.walking do
			if run.asked[player.UserId] or R.on((Kit.rootOf(player) or { Position = Vector3.zero }).Position) or not (run.forced or voice == nil or voice.may(player)) then
				continue
			end
			run.asked[player.UserId] = true
			if voice then
				voice.took(player)
			end
			if not R.sails(player) then
				tell(player, { arcCall = { arc = run.arc, title = string.upper(def.name), line = def.news.call, how = Data.NEEDS .. " The crew comes back from more falls for every six loads, and you're paid for it.", join = "harbour", yes = "GO TO THE HARBOR", no = "NOT NOW" } })
				continue
			end
			tell(player, { arcCall = { arc = run.arc, title = string.upper(def.name), line = def.news.call, how = def.how .. (if R.best.words(run.arc) then " " .. R.best.words(run.arc) .. "." else "") .. (if S.FriendServers and S.FriendServers.own then " It takes about eight Hunters: with fewer, go to a public server first (Friends)." else "") .. " Nobody is taken there: say yes here, or take the boat later from the ferry harbor, a travel desk or the taxi.", join = run.arc, yes = "TAKE THE BOAT", no = "NOT NOW" } })
		end
	end
	-- the operation is over (IslandOps says so): the quiet, then the boats home
	function R.finished(run: any, outcome: string)
		if run.over then
			return
		end
		run.over, run.overAt = outcome, R.now()
		run.closeAt = run.overAt + (if outcome == "won" then clock.after else math.min(clock.after, 60))
		if not run.forced then
			run.closeAt = math.min(run.closeAt, run.t0 + clock.open + clock.grace + clock.after)
		end
		run.closeAt = math.max(run.closeAt, run.overAt + 30)
		light(run.arc, if outcome == "won" then "dawn" elseif outcome == "lost" then "away" else nil)
		R.last[run.arc] = { outcome = outcome, at = R.now() }
		if R.duty then
			R.duty.close(run, outcome)
		end
		if harbor then
			harbor.after(run.arc, outcome, run.ops and run.ops.acts and run.ops.acts.home())
		end
	end
	local function close(run: any)
		R.done[run.arc .. run.t0] = true
		if run.ev and not run.over then
			run.over = "over"
			E.finish(run.ev, "over", "The arc was called off.")
		end
		if R.duty then
			R.duty.close(run, nil)
		end
		if run.ops then
			run.ops.clear()
		end
		for _, p in R.players() do
			R.home(p, "The last boat brings you back to the city. " .. run.def.name .. " is behind the line again.")
		end
		R.run = nil
		R.forced = nil
		light(run.arc, nil)
		local c = routeOf(run.arc)
		if c then
			c.places = { Station = c.places.Station }
		end
		if run.root and run.built or run.failed and run.root then
			R.lower(run.root)
		end
		if harbor then
			harbor.empty()
		end
	end
	local function newRun(arc: string, t0: number, forced: boolean?): any
		if R.day then
			R.day.close("The coastguard has closed the sea. The day boat brings you back.")
		end
		local run = { arc = arc, def = Data.ARC[arc], t0 = t0, origin = IslandArcs.SITE[arc], forced = forced, ashore = {}, out = {}, supplied = 0, falls = {}, always = {}, countdown = {} }
		R.run = run
		return run
	end

	-- a big thing waits for the arc: Events, Hunts, StreetWar and the sieges all ask bigWait
	do
		local wait0, free0, hand0 = E.bigWait, E.bigFree, E.handWait
		function R.hush(): number
			if R.run then
				return math.max(60, R.run.t0 + clock.open + (if R.run.grace then clock.grace else 0) + clock.after - R.now())
			end
			if not R.auto then
				return 0
			end
			local at = Data.at(R.now(), clock)
			if at.t0 and at.phase ~= "quiet" and at.t0 - R.now() < clock.hush and not R.done[at.arc .. at.t0] then
				return at.t0 + clock.open + clock.after - R.now()
			end
			return 0
		end
		function E.bigWait(now: number): number
			return math.max(wait0 and wait0(now) or 0, R.hush())
		end
		function E.handWait(now: number): number
			return math.max(hand0 and hand0(now) or 0, R.hush())
		end
		-- (the streets' small events only wait for each other: a city whose crew is at sea still has
		-- its breaks, storms and patrols, and they are meant for the ones who stayed)
		function E.streetWait(now: number): number
			return wait0 and wait0(now) or 0
		end
		function E.away(p: any): boolean
			local root = Kit.rootOf(p)
			return root ~= nil and R.on(root.Position) ~= nil
		end
		function E.bigFree(now: number): boolean
			return R.hush() <= 0 and (free0 == nil or free0(now))
		end
	end

	-- ── the mod menu ──
	function R.force(id: string, opts: any?): any
		local def = Data.ARC[id]
		if not def or R.run then
			return nil
		end
		local o = opts or {}
		local run = newRun(id, R.now() + (o.wait or 20), true)
		run.rank = o.rank
		run.any = o.any ~= false
		run.call = o.call
		R.forced = run
		if harbor then
			harbor.fill(id)
			harbor.sail()
		end
		raise(run)
		return run
	end
	function R.skip(): (boolean, string)
		local run = R.run
		if not run then
			return false, "No island arc is running."
		end
		if run.over then
			run.closeAt = R.now()
			return true, "The last boats leave now."
		elseif run.ev then
			return true, "On to: " .. run.ops.skip()
		end
		if not run.built then
			run.t0 = R.now() + 2
			return true, "The island is still being built. The boats sail as soon as it stands."
		end
		run.t0 = R.now()
		return true, "The boats board now."
	end
	-- (a player's own screen is done with a long film: when everybody's is, the ride goes on)
	function R.seen(player: any, film: string)
		if R.day and R.day.seen(player, film) then
			return
		end
		local acts = R.run and R.run.ops and R.run.ops.acts
		if acts and acts.seen then
			acts.seen(player, film)
		end
	end
	function R.stop(): boolean
		local run = R.run
		if not run then
			return false
		end
		if run.ev and not run.over then
			E.finish(run.ev, "over", "The arc on " .. run.def.name .. " was called off.")
		end
		close(run)
		return true
	end

	-- ── the signs in the city ──
	function R.signs(arc: string?, t0: number?)
		-- (the boards are found once; the countdown changes them every minute)
		if not R.desks or #R.desks == 0 then
			R.desks = {}
			for _, d in L.world:GetDescendants() do
				if d.Name == "TravelDesk" and d:IsA("BasePart") then
					table.insert(R.desks, d)
				end
			end
		end
		for _, d in R.desks do
			pcall(function()
				local t = d:FindFirstChildWhichIsA("TextLabel", true)
				if not t then
					return
				end
				local plain = d:GetAttribute("Plain") or t.Text
				d:SetAttribute("Plain", plain)
				if arc then
					t.Text = string.upper(Data.ARC[arc].name) .. "\n" .. (if t0 then "THE BOATS LEAVE IN " .. string.upper(Data.leftWords(math.ceil(math.max(1, t0 - R.now()) / 60) * 60)) else "THE BOATS ARE AT THE HARBOR") .. "\nS-RANK RELIEF FORCE"
					t.TextColor3 = Color3.fromRGB(255, 206, 120)
				else
					t.Text = plain
					t.TextColor3 = Color3.new(1, 1, 1)
				end
			end)
		end
		if harbor and not R.run then
			if arc and R.gathered ~= arc then
				harbor.gather(arc)
			elseif not arc then
				harbor.empty()
			end
			R.gathered = arc
		end
	end
	-- no rest out there but in the camp (init.luau's healing out of a fight asks)
	function R.noRest(player: any): boolean
		local run = R.run
		for _, v in R.day and R.day.visits or {} do
			if v.wild and v.wild.state == "fight" and v.wild.crew[player] then
				return true -- (Old Bellows is awake: only his own breath gives any back, IslandBellows)
			end
		end
		local root = run and run.ev and not run.over and Kit.rootOf(player)
		if not root or R.on(root.Position) ~= run.arc then
			return false
		end
		local camp = run.ops and run.ops.camp
		return (camp and camp.lost) or Kit.flat(root.Position, run.camp) > 60
	end

	-- ── the clock ──
	local lastSecond = -math.huge
	function R.step(now: number)
		if now - lastSecond < 1 then
			return
		end
		lastSecond = now
		local t = R.now()
		local at = Data.at(t, clock)
		local run = R.run
		-- a new one from the calendar
		if not run and R.auto and at.arc and at.phase ~= "quiet" and at.phase ~= "after" and not R.done[at.arc .. at.t0] then
			if at.phase == "open" and at.left < clock.least then
				R.done[at.arc .. at.t0] = true -- (this server came up too late for it)
			else
				run = newRun(at.arc, at.t0)
				if harbor then
					harbor.fill(run.arc)
				end
				news(run.def.news.build, "bad")
				local n = { players = E.cityPlayers(), big = true, key = "arc:" .. run.arc, level = "important", title = string.upper(run.def.name), text = run.def.news.build, tone = "warning", ends = workspace:GetServerTimeNow() + 120 }
				if S.HunterLive.voice then
					S.HunterLive.voice.tell(n)
				else
					Kit.notice(L, n.players, n)
				end
			end
		end
		-- AN HOUR AHEAD: the city's own signs count it down (every travel desk's board, the harbour's), and
		-- the relief force's stores start to pile up on the harbour's deck. One line of news when they do
		local sign = R.auto and not run and at.next and at.next.t0 - t < clock.signs and at.next or nil
		local key = if run then run.arc .. (if run.ev then "!" else math.ceil((run.t0 - t) / 60)) elseif sign then sign.arc .. math.ceil((sign.t0 - t) / 60) else nil
		if key ~= R.signed then
			R.signed = key
			R.signs(if run then run.arc elseif sign then sign.arc else nil, if run then (if run.ev then nil else run.t0) elseif sign then sign.t0 else nil)
			if sign and not R.told["signs" .. sign.t0] then
				R.told["signs" .. sign.t0] = true
				news(string.format("%s The relief force sails in %s, and it wants S-rank Hunters.", Data.ARC[sign.arc].news.week, Data.leftWords(math.ceil((sign.t0 - t) / 60) * 60)), "bad")
			end
		end
		if run then
			local left = run.t0 - t
			if run.failed then
				close(run)
				run = nil
			elseif not run.ev and not run.over then
				if not run.raising then
					raise(run) -- (out at sea, all through the build-up)
				end
				if left <= clock.raise and not run.sailed then
					run.sailed = true
					if harbor then
						harbor.sail()
					end
					if not run.forced then
						news(run.def.news.raise, "bad")
					end
				end
				if left <= 0 and run.built then
					begin(run)
				end
			elseif run.over and t >= run.closeAt then
				close(run)
				run = nil
			elseif run.ev and not run.over then
				R.offer()
				local limit = run.t0 + clock.open + (if run.forced then 600 else 0)
				if t >= limit and run.ops.bossUp() and t < limit + clock.grace then
					if not run.grace then
						run.grace = true
						run.ops.say("The boats are waiting for you. Finish it: " .. Data.leftWords(clock.grace) .. ".")
					end
				elseif t >= limit then
					run.ops.timeUp()
				end
			end
		end
		-- whoever is out there and shouldn't be: the patrol brings them back; whoever waded past
		-- the reef is fished out
		for _, p in E.cityPlayers() do
			local root = Kit.rootOf(p)
			local pos = root and root.Position
			local on = pos and R.on(pos)
			local day = if run then nil else R.day and R.day.of(p, on)
			if on and day and day.arc == on and day.built then
				continue -- (a visitor: IslandDay looks after them)
			elseif on then
				if not run or run.arc ~= on or not run.built or not (run.ev or run.over) then
					R.home(p, "The coastguard turned you back at the line. " .. (Data.ARC[on].name) .. " is closed. " .. R.whenLine(on))
				elseif pos.Y < -40 then
					place(p, run.deck or run.entry, run.camp)
				end
			elseif day and day.ashore[p] then
				day.ashore[p] = nil
				if pos and pos.X < -2700 and day.built then
					place(p, day.entry, day.camp)
					day.ashore[p] = true
					pcall(S.pushTo, p, { toast = "The current had you. A fishing boat put you back on the pier." })
				end
			elseif run and run.ashore[p] then
				run.ashore[p] = nil
				if pos and pos.X < -2700 and run.built then
					-- (out past the reef and off the island's own ground)
					place(p, run.deck or run.entry, run.camp)
					run.ashore[p] = true
					pcall(S.pushTo, p, { toast = if run.deck then "The current had you. They pulled you back aboard." else "The current had you. A patrol boat put you back on the pier." })
				end
			end
		end
		if R.day then
			R.day.step(t, at)
		end
		publish(at)
		if harbor then
			harbor.step(t, at)
		end
		if R.duty then
			R.duty.step(os.clock())
		end
	end
	function R.view(): any
		local t = R.now()
		local at = Data.at(t, clock)
		local run = R.run
		local v: any = { now = t - R.shift, open = false }
		if run then
			v.arc, v.name, v.t0 = run.arc, run.def.name, run.t0 - R.shift
			v.phase = if run.over then "after" elseif run.ev then "open" else at.phase
			v.open = (R.can(run.arc))
			v.stage = run.ops and run.ops.stageName() or nil
		end
		v.list = {}
		for _, id in Data.ORDER do
			local t0 = Data.nextOf(id, t, clock)
			local open, why = R.can(id)
			table.insert(v.list, { id = id, name = Data.ARC[id].name, open = open, line = if open and not run then R.day.line(id) elseif open then "The relief boats are sailing now. Say yes and one takes you." else why, at = t0 and (t0 - R.shift) or nil, day = t0 and Data.dayWords(t0) or nil })
		end
		return v
	end
	pcall(Data.light, Moods)
	do
		local ok, d = pcall(function()
			return require(script.Parent:WaitForChild("IslandDay")).install(L, tools, R, {
				raise = raise, lower = R.lower, place = place, safeFor = safeFor, site = IslandArcs.SITE,
				spots = function(id: string): any
					return moduleOf(id).spots
				end,
				rock = function(id: string): any
					return moduleOf(id).rock
				end,
				quiet = function(id: string)
					local c = routeOf(id)
					if c then
						c.places = { Station = c.places.Station }
					end
				end,
			})
		end)
		if ok then
			R.day = d
		else
			warn("[IslandArcs] the quiet days: " .. tostring(d))
		end
	end
	return R
end

return IslandArcs
