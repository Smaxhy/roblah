--[[
	THE OPEN-WORLD ARCS OF THE WALKED CITY (BitLeveling, server), and what a world boss does to
	the city. All original: Saltwind Island and its Glasswing swarm, the Old Crowns. (Canon's
	island raid and its war are only ever on the news.) Each runs as a city event
	(server/HunterLive/Events kinds "saltwind" and "invasion"), so the live-events HUD, the
	scores and the end card are the ones players know; the numbers are HunterWork's.

	HOW YOU JOIN (never forced): the call is a card with TAKE THE BOAT and NOT NOW (hwArcJoin);
	nobody is moved who didn't say yes, and the travel desks still sell the same boat. You land
	on the jetty, safe for a few seconds, and nothing of the swarm is ever put on the jetty or
	on top of a Hunter. The stages run in order, one at a time (A.STAGE_ORDER); the boss (the
	queen, a front's general) only ever comes at the end of its stages.

	SALTWIND ISLAND (A.saltwind): a server-wide raid on an island of its own.
	  call      the news, a toast, and "Saltwind Island" opens at every travel desk (WorldTravel);
	            the island (SaltwindCoast.luau's landing, four terraces) is built far out to sea
	  beach     HOLD THE BEACH: three waves of workers, soldiers and fliers on the black sand
	  eggs      BURN THE EGG CHAMBERS: four egg clusters on the next terrace (hold to burn);
	            each wakes its guards
	  tunnels   CLEAR THE TUNNELS: diggers and soldiers until the count is done
	  queen     THE GLASSWING QUEEN with her elite guards: far too strong alone, adds at each third
	  A door of the landing opens as each stage ends. Relief squads (NPC Hunters) land with the
	  players. Points for blows, waves, chambers and stages; the ranking; top loot; the news at
	  every stage; everyone is sailed home when it's over.

	THE OLD CROWNS' INVASION (A.invasion): the city itself, three districts at once.
	  warn      a herald in the plaza; civilians run for the shelters
	  fronts    each district has a DEFEND POINT (a beacon with Health: monsters standing on it
	            wear it down), three waves of one Crown's army, then that Crown's GENERAL; NPC
	            Hunters and a guild's strike team fight at every front; people hiding near each
	            front can be sent to the shelters (hold the prompt)
	  end       a front is HELD (its general fell) or LOST (its point broke: the street is left
	            wrecked). Two of three held is a win. A marker stays where each front stood.

	WORLD BOSSES (A.worldBoss, wrapped round Events' kind): while one walks, the shops near it
	shut, civilians run, and every so often it wrecks a street; when it's over the Association
	pays relief to every Hunter in the city if it fell, the wrecked streets get their repair
	crews, the district stays marked "damaged" on the plaza screen, and a MARKER stays where it
	fell (or walked) for as long as the server lives.

		A.saltwind.call(opts?) -> ev?    A.invasion.start(opts?) -> ev?
		A.islandOpen(), A.islandEntry(), A.onIsland(pos)      (WorldTravel asks)
		A.marks                          the lasting marks: { { kind, label, text, part } }
		A.step(now)
]]

local Arcs = {}

function Arcs.install(L: any): any
	local Kit = require(script.Parent:WaitForChild("WorkKit"))
	local W = Kit.data()
	local S, sim, Map, Npcs = L.S, L.sim, L.Map, L.Npcs
	local E = L.events
	local Monsters = Npcs.Monsters
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	local arcCfg = (type(liveCfg.arcs) == "table" and liveCfg.arcs) or {}
	local rng = Random.new(os.time() % 100000 + 7717)
	local A: any = { marks = {}, damaged = {} }

	local function lifeOfPlayer(player: any): any
		local session = S.sessions[player]
		return session and L.lifeOf(session) or nil
	end
	local function tell(player: any, data: any)
		pcall(function()
			L.event:FireClient(player, data)
		end)
	end
	local function news(text: string, tone: string?)
		if L.lifeNews then
			pcall(L.lifeNews, nil, "LIVE: " .. text, tone or "plain")
		end
		if L.newsToScreen then
			pcall(L.newsToScreen)
		end
	end
	-- a monster of the swarm (or an army) brought to the event's rank
	-- (by what an ordinary monster of each rank has: Hunter/Monsters, on Hunter/Scaling's numbers)
	local function scaleTo(m: any, rank: number)
		local own = math.clamp(m.rank or 1, 1, 6)
		local want = math.clamp(rank, 1, 6)
		if want == own then
			return
		end
		local hp = m.hum.MaxHealth * Monsters.RANK_HP[want] / Monsters.RANK_HP[own]
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		local RD = Monsters.RANK_DMG
		m.def.dmg = (m.def.dmg or RD[own]) * RD[want] / RD[own]
		m.rank = want
	end
	local function spawn(ev: any, kind: string?, rank: number, at: Vector3, home: Vector3?): any?
		local ok, m = pcall(Npcs.spawnMonster, rank, at, ev.ownInc, kind, kind ~= nil)
		if not ok or not m then
			return nil
		end
		E.trackMonster(ev, m)
		scaleTo(m, rank)
		if home then
			m.home = home
		end
		return m
	end
	-- a marker that stays (the oldest goes when there are too many)
	local function mark(kind: string, label: string, text: string, at: Vector3, color: Color3?): any
		while #A.marks >= W.WORLDBOSS.scarsMax do
			local old = table.remove(A.marks, 1)
			pcall(function()
				old.part:Destroy()
			end)
		end
		local part = nil
		if L.world then
			-- (a memorial stone: ONE title line, "HERE FELL VIGIL", with the place under it; its
			-- prompt names it; it stands clear of the boards and of other markers, Kit.board)
			local title = string.gsub(text, "\n", " ")
			local said = string.format("%s  (%s)", title, label)
			part = Kit.board(L.world, { name = "CityMark", at = at + Vector3.new(0, 2.2, 0), size = Vector3.new(7, 3, 0.6), text = title .. "\n" .. label, color = color or Color3.fromRGB(255, 214, 120), action = "Read the memorial", object = "Memorial stone: " .. label, onUse = function(player: any)
				pcall(S.pushTo, player, { toast = said })
			end })
			pcall(function()
				part.Material = Enum.Material.Slate
				part:SetAttribute("MarkKind", kind)
			end)
		end
		local m = { kind = kind, label = label, text = text, part = part, at = at, made = os.time() }
		table.insert(A.marks, m)
		return m
	end
	A.mark = mark
	local function damage(label: string, seconds: number?)
		A.damaged[label] = os.clock() + (seconds or W.WORLDBOSS.scarSeconds)
	end
	local function districtName(pos: Vector3): string
		local ok, d = pcall(Map.districtAt, pos)
		return (ok and type(d) == "table" and tostring(d.name or d.id)) or "the city"
	end
	local wreckSerial = 0
	local function wreckAt(pos: Vector3, label: string): any
		wreckSerial += 1
		local id = "arc" .. wreckSerial
		local ok, w = pcall(E.wreck, { id = id, pos = pos, ground = pos, label = label })
		return if ok and w then id else nil
	end
	-- the plaza screen: what's damaged
	do
		local inner = E.screenLines
		E.screenLines = function(lines: { string })
			inner(lines)
			for label, untilT in A.damaged do
				if os.clock() < untilT then
					table.insert(lines, "• DAMAGED: " .. label .. " (repairs under way)")
				else
					A.damaged[label] = nil
				end
			end
		end
	end

	-- ════════════════════════════ SALTWIND ISLAND ════════════════════════════
	local SW = table.clone(W.SALTWIND)
	for k, v in (type(arcCfg.saltwind) == "table" and arcCfg.saltwind) or {} do
		SW[k] = v
	end
	local ISLAND_ORIGIN = Vector3.new(-3700, 20, 4400)
	local sw: any = { cfg = SW, island = nil, ev = nil, nextAt = nil }
	A.saltwind = sw

	function A.onIsland(pos: Vector3): boolean
		return math.abs(pos.X - ISLAND_ORIGIN.X) < 560 and pos.Z < ISLAND_ORIGIN.Z + 200 and pos.Z > ISLAND_ORIGIN.Z - 1500 and pos.Y > ISLAND_ORIGIN.Y - 60
	end
	function A.islandOpen(): boolean
		return sw.ev ~= nil and sw.island ~= nil
	end
	function A.islandEntry(): Vector3?
		local isl = sw.island
		if not isl then
			return nil
		end
		return isl.entry.Position
	end
	local function onIslandPlayers(): { any }
		local out = {}
		for _, p in E.cityPlayers() do
			local r = Kit.rootOf(p)
			if r and A.onIsland(r.Position) then
				table.insert(out, p)
			end
		end
		return out
	end
	sw.players = onIslandPlayers

	local function homeSpot(): Vector3
		local T = L.travel
		local c = T and T.byId and T.byId[string.lower(liveCfg.cityName or "seoul")]
		local at = c and T.spotOf and T.spotOf(c)
		return at or (Map.stops and Map.stops.Association and Map.stops.Association.pos) or (Map.marks and Map.marks.plaza) or Vector3.new(0, 4, 0)
	end
	local function sailHome(player: any)
		local ch = player.Character
		local root = Kit.rootOf(player)
		if ch and root and A.onIsland(root.Position) then
			local at = homeSpot()
			pcall(function()
				player:RequestStreamAroundAsync(at, 3)
			end)
			ch:PivotTo(CFrame.new(at + Vector3.new(0, 1.5, 0)))
			pcall(S.pushTo, player, { toast = "The relief boat brings you back to the city." })
		end
	end
	sw.sailHome = sailHome

	local function buildIsland(rank: number): any?
		local coast = script.Parent:FindFirstChild("SaltwindCoast")
		if not coast then
			return nil
		end
		local stages = {}
		for i, st in SW.stages do
			table.insert(stages, { kind = if i == #SW.stages then "boss" else "halls", name = st.name })
		end
		local ok, isl = pcall(function()
			return require(coast)({ origin = ISLAND_ORIGIN, parent = L.world, stages = stages, rank = rank, seed = os.time() % 100000, theme = "coral" })
		end)
		if not ok or type(isl) ~= "table" or not isl.rooms or #isl.rooms < #SW.stages then
			warn("[Arcs] Saltwind couldn't be built: " .. tostring(isl))
			return nil
		end
		pcall(function()
			isl.model.Name = "SaltwindIsland"
			for i, st in SW.stages do
				local terrace = isl.model:FindFirstChild("Terrace" .. i)
				if terrace then
					terrace:SetAttribute("RoomName", st.name)
				end
			end
		end)
		-- the boat home, by the jetty
		isl.boat = Kit.board(isl.model, {
			name = "ReliefBoat", at = isl.entry.Position + Vector3.new(-10, 2, 10), size = Vector3.new(4, 3, 0.4), text = "RELIEF BOAT\nback to the city", color = Color3.fromRGB(129, 233, 225),
			action = "Sail back", object = "Relief boat", hold = 0.6,
			onUse = sailHome,
		})
		return isl
	end

	local function swStageDef(ev: any): any
		return SW.stages[ev.stage]
	end
	local function swCount(ev: any): number
		return math.max(1, #onIslandPlayers())
	end
	local function swKind(role: string): string?
		local k = SW.swarm[role]
		return if k and Monsters.DEFS[k] then k else nil
	end
	-- SAFE GROUND: nothing of the swarm is put on the jetty (where the boats land) or right on
	-- top of a Hunter. The spawn points of a terrace that are clear of both.
	local SAFE = { jetty = 46, hunter = 22 }
	A.SAFE = SAFE
	local function clearSpawns(room: any): { Vector3 }
		local isl = sw.island
		local jetty = isl and isl.entry.Position
		local people = {}
		for _, p in onIslandPlayers() do
			local r = Kit.rootOf(p)
			if r then
				table.insert(people, r.Position)
			end
		end
		local out = {}
		for _, sp in room.spawns do
			local ok = not jetty or Kit.flat(sp, jetty) >= SAFE.jetty
			for _, pos in people do
				if Kit.flat(sp, pos) < SAFE.hunter then
					ok = false
				end
			end
			if ok then
				table.insert(out, sp)
			end
		end
		-- (a crowd on every point: the ones furthest from the jetty)
		if #out == 0 then
			for _, sp in room.spawns do
				if not jetty or Kit.flat(sp, jetty) >= SAFE.jetty then
					table.insert(out, sp)
				end
			end
		end
		return if #out > 0 then out else room.spawns
	end
	local function swWave(ev: any, room: any, mix: { string }, n: number): number
		local made = 0
		local room0 = math.max(0, SW.cap - E.alive(ev.monsters))
		local spots = clearSpawns(room)
		for k = 1, math.min(n, room0) do
			local at = spots[(ev.spawnSeq + k - 1) % #spots + 1]
			local m = spawn(ev, swKind(mix[(k - 1) % #mix + 1]), ev.rank, at, room.center)
			if m then
				m.stage = ev.stage
				made += 1
			end
		end
		ev.spawnSeq += n
		return made
	end
	local function moveSquads(ev: any, room: any)
		for k, sq in ev.squads do
			for _, r in sq.members do
				pcall(Npcs.removeResponder, r)
			end
			sq.members = {}
			if Npcs.hunters and Npcs.hunters.squad then
				local at = room.near + Vector3.new((k * 2 - 3) * 14, 3, -18)
				local ok, list = pcall(Npcs.hunters.squad, math.clamp(ev.rank, 1, 6), 3, at, { tag = sq.name, name = sq.name })
				if ok and type(list) == "table" then
					sq.members = list
				end
			end
		end
	end
	local function swObjective(ev: any)
		local st = swStageDef(ev)
		local s = st.objective
		local d = ev.data
		s = string.gsub(s, "{n}", tostring(d.n or 0))
		s = string.gsub(s, "{done}", tostring(d.done or 0))
		s = string.gsub(s, "{left}", tostring(d.left or 0))
		ev.objective = s
		ev.sub = string.format("Stage %d of %d: %s", ev.stage, #SW.stages, st.name)
	end
	-- (the stages come in order, one at a time: the beach, the egg chambers, the tunnels, the
	-- queen. Asked for out of order, the next one in line is what begins.)
	A.STAGE_ORDER = {}
	for i, st in SW.stages do
		A.STAGE_ORDER[i] = st.id
	end
	local function swBegin(ev: any, stage: number)
		stage = math.clamp((ev.stage or 0) + 1, 1, #SW.stages)
		local isl = sw.island
		local room = isl.rooms[stage]
		local st = SW.stages[stage]
		ev.stageLog = ev.stageLog or {}
		table.insert(ev.stageLog, st.id)
		ev.stage = stage
		ev.room = room
		ev.at = room.center
		ev.data = {}
		ev.stageAt = os.clock()
		local n = swCount(ev)
		moveSquads(ev, room)
		if st.id == "beach" then
			ev.data = { n = st.waves, wave = 0, per = st.per + 2 * (n - 1) }
		elseif st.id == "eggs" then
			ev.data = { n = st.chambers, done = 0, eggs = {} }
			for k = 1, st.chambers do
				local a = k / st.chambers * math.pi * 2 + 0.4
				local at = room.center + Vector3.new(math.cos(a) * room.size.X * 0.24, 2.2, math.sin(a) * room.size.Y * 0.2)
				local egg = Instance.new("Part")
				egg.Name = "EggChamber"
				egg.Shape = Enum.PartType.Ball
				egg.Anchored = true
				egg.CanCollide = false
				egg.Size = Vector3.new(7, 7, 7)
				egg.Material = Enum.Material.Glass
				egg.Color = Color3.fromRGB(214, 228, 150)
				egg.CFrame = CFrame.new(at)
				egg.Parent = isl.model
				table.insert(ev.parts, egg)
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Burn"
				prompt.ObjectText = "Egg chamber"
				prompt.HoldDuration = st.hold
				prompt.MaxActivationDistance = 12
				prompt.RequiresLineOfSight = false
				prompt.Parent = egg
				local entry = { part = egg, burned = false, at = at }
				table.insert(ev.data.eggs, entry)
				pcall(function()
					prompt.Triggered:Connect(function(who)
						sw.burn(who, entry)
					end)
				end)
			end
		elseif st.id == "tunnels" then
			local total = st.total + 4 * (n - 1)
			ev.data = { n = total, toSpawn = total, left = total, per = st.per + n }
		elseif st.id == "queen" then
			local people = n + #ev.squads * 0.5
			local q = Kit.boss(L, E, ev, swKind("queen"), (room.bossSpot or room.center) + Vector3.new(0, 4, 0), {
				rank = ev.rank, incident = ev.ownInc, hp = SW.queen.hp * (1 + SW.queen.perHunter * math.max(0, people - 1)), dmg = SW.queen.dmg, scale = SW.queen.scale,
				name = SW.queen.name, title = "RAID BOSS · she can't be fought alone",
				take = function(_m: any, _life: any): number
					local squads = 0
					for _, sq in ev.squads do
						if #sq.members > 0 then
							squads += 0.5
						end
					end
					return W.raidTake(math.max(1, math.floor(#onIslandPlayers() + squads + 0.001)))
				end,
			})
			if not q then
				error("the queen didn't come")
			end
			scaleTo(q, ev.rank)
			Kit.fit(L, q, { rank = ev.rank, near = onIslandPlayers(), part = SW.queen.part, extra = function()
				local squads = 0
				for _, sq in ev.squads do
					squads += if #sq.members > 0 then 0.5 else 0
				end
				return squads
			end })
			q.stage = stage
			ev.queen, ev.queenMax = q, q.hum.MaxHealth
			ev.data = { n = 1, phase = 1 }
			ev.spawnSeq = 0
			swWave(ev, room, { "guard" }, st.guards)
			local profile=require(script.Parent.EncounterScore).bind(q.model,"ws_isle_queen_"..string.sub("edcbas",ev.rank,ev.rank),"hive",ev.rank)
            q.busyUntil=math.max(q.busyUntil or 0,os.clock()+3.4)
            E.cine(onIslandPlayers(), { kind = "worldBoss", kind2 = "saltwind",body=q.model,score=profile, at = Kit.v3t(q.model.PrimaryPart.Position), title = string.upper(SW.queen.name), sub = "SALTWIND ISLAND", rank = ev.rank, hold = 3 })
			q.cool = math.max(q.cool or 0, os.clock() + 3.8)
		end
		swObjective(ev)
		for _, p in onIslandPlayers() do
			pcall(S.pushTo, p, { toast = string.format("SALTWIND  •  %s: %s", st.name, ev.objective) })
		end
	end
	local function swStageDone(ev: any)
		local st = swStageDef(ev)
		for _, p in onIslandPlayers() do
			E.scoreOf(ev, p).pts += SW.points.stage
		end
		-- the way on opens
		local door = ev.room and ev.room.door
		if door then
			pcall(function()
				door:Destroy()
			end)
			ev.room.door = nil
		end
		if SW.news[st.id] then
			news(SW.news[st.id], "good")
			E.announce(SW.news[st.id], "good", true)
		end
		if ev.stage >= #SW.stages then
			E.finish(ev, "won", SW.news.won)
		else
			swBegin(ev, ev.stage + 1)
		end
	end
	function sw.burn(player: any, entry: any): boolean
		local ev = sw.ev
		if not ev or ev.phase ~= "raid" or swStageDef(ev).id ~= "eggs" or entry.burned then
			return false
		end
		local root = Kit.rootOf(player)
		if not root or (root.Position - entry.at).Magnitude > 16 then
			return false
		end
		entry.burned = true
		pcall(function()
			entry.part.Material = Enum.Material.Neon
			entry.part.Color = Color3.fromRGB(255, 120, 40)
			entry.part.Transparency = 0.5
			local p = entry.part:FindFirstChildOfClass("ProximityPrompt")
			if p then
				p:Destroy()
			end
		end)
		local c = E.scoreOf(ev, player)
		c.pts += SW.points.chamber
		c.sealed += 1
		ev.data.done += 1
		ev.spawnSeq = ev.spawnSeq + 3
		local st = swStageDef(ev)
		swWave(ev, ev.room, st.mix, st.per + (swCount(ev) - 1))
		swObjective(ev)
		pcall(S.pushTo, player, { toast = string.format("An egg chamber burns (%d of %d). The guards are awake!", ev.data.done, ev.data.n) })
		return true
	end

	E.REWARD.saltwind = SW.reward
	E.KINDS.saltwind = {
		start = function(ev: any, opts: any)
			ev.title = "SALTWIND ISLAND"
			ev.sub = "The relief boats are leaving"
			ev.objective = "Say yes to the call, or pick Saltwind Island at any travel desk."
			-- (the island is far out at sea: no camera is flown over empty water)
			ev.noStartCine = true
			ev.phase = "call"
			ev.callUntil = os.clock() + (opts.call or SW.call)
			ev.endsAt = os.clock() + (opts.call or SW.call) + SW.maxSeconds
			ev.ownInc = E.ownIncident()
			ev.spawnSeq = 0
			ev.squads = { { name = "Relief Squad One", members = {}, score = 0 }, { name = "Relief Squad Two", members = {}, score = 0 } }
			ev.emptyFor = 0
			ev.startText = SW.news.call
			ev.tone = "danger"
			sw.ev = ev
			news(SW.news.call, "bad")
		end,
		step = function(ev: any, now: number, dt: number)
			E.sweep(ev)
			local here = onIslandPlayers()
			if ev.phase == "call" then
				ev.sub = string.format("The landing starts in %d s (%d Hunters on the island)", math.max(0, math.ceil(ev.callUntil - now)), #here)
				if now >= ev.callUntil then
					if #here == 0 then
						if not ev.waited then
							-- (nobody came yet: the boats wait once more)
							ev.waited = true
							ev.callUntil = now + SW.call
							E.announce("The relief boats for Saltwind Island are still waiting for Hunters. Take one at any travel desk.", "danger", true)
						else
							E.finish(ev, "over", "No Hunters came to the boats. Saltwind Island is still cut off.")
						end
						return
					end
					ev.phase = "raid"
					swBegin(ev, 1)
				end
				return
			end
			-- nobody left on the island: the swarm takes it back
			if #here == 0 then
				ev.emptyFor += dt
				if ev.emptyFor > 60 then
					E.finish(ev, "lost", SW.news.lost)
					return
				end
			else
				ev.emptyFor = 0
			end
			local st = swStageDef(ev)
			local d = ev.data
			local alive = E.alive(ev.monsters)
			if st.id == "beach" then
				if alive == 0 then
					if d.wave >= d.n then
						swStageDone(ev)
						return
					end
					if d.wave > 0 then
						for _, p in here do
							E.scoreOf(ev, p).pts += SW.points.wave
						end
					end
					d.wave += 1
					swWave(ev, ev.room, st.mix, d.per)
					d.done = d.wave
					ev.objective = string.format("Hold the landing. Wave %d of %d.", d.wave, d.n)
				end
			elseif st.id == "eggs" then
				if d.done >= d.n and alive == 0 then
					swStageDone(ev)
					return
				end
			elseif st.id == "tunnels" then
				if d.toSpawn > 0 and alive <= math.floor(d.per / 2) then
					local made = swWave(ev, ev.room, st.mix, math.min(d.per, d.toSpawn))
					d.toSpawn -= math.max(1, made)
				end
				d.left = math.max(0, d.toSpawn) + E.alive(ev.monsters)
				swObjective(ev)
				if d.toSpawn <= 0 and E.alive(ev.monsters) == 0 then
					swStageDone(ev)
					return
				end
			elseif st.id == "queen" then
				local q = ev.queen
				if not q or q.hum.Health <= 0 or Kit.gone(q.model) then
					swStageDone(ev)
					return
				end
				local share = q.hum.Health / math.max(1, q.hum.MaxHealth)
				local want = math.clamp(1 + math.floor((1 - share) * SW.queen.phases), 1, SW.queen.phases)
				if want > d.phase then
					d.phase = want
                    q.model:SetAttribute("Overture",workspace:GetServerTimeNow())
					swWave(ev, ev.room, { "soldier", "flier", "guard" }, SW.queen.adds + (swCount(ev) - 1))
					for _, p in here do
						tell(p, { fx = "bossPhase", phase = want, name = SW.queen.name, line = "She calls the swarm to her." })
					end
				end
			end
			if now >= ev.endsAt then
				E.finish(ev, "lost", SW.news.lost)
			end
		end,
		view = function(ev: any, player: any, v: any)
			v.arc = "saltwind"
			v.stage, v.stages = ev.stage or 0, #SW.stages
			local root = Kit.rootOf(player)
			v.onIsland = (root ~= nil and A.onIsland(root.Position)) or nil
			-- (in the city: how to join, and how far along the raid is; nobody is taken there)
			if not v.onIsland then
				v.canJoin = true
				v.objective = if ev.phase == "raid" then string.format("The raid is at stage %d of %d. Take a relief boat at any travel desk to join it.", ev.stage or 1, #SW.stages) else "Say yes to the call, or pick Saltwind Island at any travel desk."
			elseif ev.phase == "call" then
				v.objective = "You're on the jetty. The landing starts when the boats are in."
			end
			if ev.phase == "raid" then
				local st = swStageDef(ev)
				local d = ev.data
				if st.id == "beach" then
					v.progress = { have = math.max(0, (d.wave or 1) - 1), need = d.n, label = "Waves broken" }
				elseif st.id == "eggs" then
					v.progress = { have = d.done, need = d.n, label = "Egg chambers burned" }
					local marks = {}
					for _, e in d.eggs do
						if not e.burned then
							table.insert(marks, Kit.v3t(e.at))
						end
					end
					v.marks = marks
				elseif st.id == "tunnels" then
					v.progress = { have = d.n - (d.left or d.n), need = d.n, label = "Swarm put down" }
				elseif ev.queen then
					v.boss = { name = SW.queen.name, hp = math.max(0, math.floor(ev.queen.hum.Health)), maxHp = math.floor(math.max(1, ev.queen.hum.MaxHealth)), phase = d.phase or 1, phases = SW.queen.phases }
				end
			end
			local top = {}
			for i, e in E.standings(ev) do
				if i <= 5 then
					table.insert(top, { name = e.player.DisplayName or e.player.Name, dealt = math.floor(e.c.pts * 10) / 10 })
				end
			end
			v.top = top
		end,
		finish = function(ev: any, outcome: string)
			for _, sq in ev.squads or {} do
				for _, r in sq.members do
					pcall(Npcs.removeResponder, r)
				end
				sq.members = {}
			end
			local ranked = {}
			for _, e in E.standings(ev) do
				if e.c.pts >= 1 then
					table.insert(ranked, e.player)
				end
			end
			local loot = {}
			if outcome == "won" then
				loot = Kit.topLoot(L, ranked, SW.topLoot, ev.rank, "the Saltwind raid")
				for _, p in ranked do
					local life = lifeOfPlayer(p)
					if life then
						life.flags.saltwind_won = true
					end
				end
				mark("saltwind", "Saltwind Island", "SALTWIND ISLAND\nfreed by the city's Hunters", homeSpot() + Vector3.new(-8, 0, 6), Color3.fromRGB(129, 233, 225))
			end
			local rows = {}
			for i, p in ranked do
				if i <= 8 then
					local c = ev.scores[p]
					table.insert(rows, { place = i, name = p.DisplayName or p.Name, pts = math.floor(c.pts * 10) / 10, userId = p.UserId })
				end
			end
			sw.last = { outcome = outcome, ranking = rows, at = os.time(), stage = ev.stage }
			for player in L.walking do
				if player.Parent then
					tell(player, { arcEnd = { arc = "saltwind", title = "SALTWIND ISLAND", outcome = outcome, ranking = rows, loot = loot[player] } })
				end
			end
			news(if outcome == "won" then SW.news.won else SW.news.lost, if outcome == "won" then "good" else "bad")
			-- everyone is sailed home, then the island goes back under the fog
			sw.ev = nil
			local isl = sw.island
			sw.closeAt = os.clock() + (arcCfg.islandLinger or 25)
			sw.closing = isl
			sw.nextAt = Kit.schedule(os.clock(), SW.every, rng)
		end,
	}

	function sw.call(opts: any?): any?
		if sw.ev or sw.closing then
			return nil
		end
		local o = opts or {}
		local rank = math.clamp(o.rank or math.max(SW.rankFloor, E.crowdRank()), 1, 6)
		sw.island = buildIsland(rank)
		if not sw.island then
			return nil
		end
		local ev = E.begin("saltwind", { at = sw.island.entry.Position, rank = rank }, { call = o.call })
		if not ev then
			pcall(function()
				sw.island.model:Destroy()
			end)
			sw.island, sw.ev = nil, nil
			return nil
		end
		for player in L.walking do
			tell(player, { arcCall = { arc = "saltwind", title = "SALTWIND ISLAND", line = SW.news.call, how = "Four stages: hold the beach, burn the egg chambers, clear the tunnels, then the queen. Nobody is taken there: say yes here, or open Taxi and choose Saltwind rescue.", join = "saltwind", yes = "TAKE THE BOAT", no = "NOT NOW" } })
		end
		return ev
	end

	-- ════════════════════════════ THE OLD CROWNS ════════════════════════════
	local IV = table.clone(W.INVASION)
	for k, v in (type(arcCfg.invasion) == "table" and arcCfg.invasion) or {} do
		IV[k] = v
	end
	local inv: any = { cfg = IV, ev = nil, nextAt = nil }
	A.invasion = inv
    local siege=require(script.Parent.CrownSiege)(L,inv,IV,Kit,scaleTo)
    local operation=require(script.Parent.StreetWar)(L,Kit,spawn,siege.street)
    local operationAt=os.clock()+125

	local function huntersAt(ev: any, f: any): number
		local n = #E.near(f.pos, 120)
		for _, sq in f.squads do
			if #sq.members > 0 then
				n += 0.5
			end
		end
		return n
	end
	local function frontView(f: any): any
		return { label = f.label, state = f.state, hp = math.max(0, math.floor(f.hp)), maxHp = IV.pointHp, wave = f.wave, waves = IV.waves, general = f.general and f.def.name or nil, people = f.people, at = Kit.v3t(f.pos) }
	end
	local function frontBeacon(ev: any, f: any)
		local p = Instance.new("Part")
		p.Name = "DefendPoint"
		p.Anchored = true
		p.CanCollide = false
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(0.6, IV.pointRadius * 2, IV.pointRadius * 2)
		p.CFrame = CFrame.new(f.pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		p.Material = Enum.Material.ForceField
		p.Color = Color3.fromRGB(110, 200, 255)
		p.Transparency = 0.55
		p:SetAttribute("Front", f.label)
		p:SetAttribute("Hp", f.hp)
		p.Parent = L.world
		table.insert(ev.parts, p)
		f.beacon = p
		-- the people hiding near it
		local hide = Instance.new("Part")
		hide.Name = "Evacuees"
		hide.Anchored = true
		hide.CanCollide = false
		hide.Transparency = 1
		hide.Size = Vector3.new(4, 4, 4)
		hide.CFrame = CFrame.new(Map.standSpot(f.pos,IV.pointRadius+10,0,3)+Vector3.new(0,2,0))
		hide.Parent = L.world
		table.insert(ev.parts, hide)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Send them to the shelter"
		prompt.ObjectText = "People hiding"
		prompt.HoldDuration = 1.2
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = hide
		f.hide = hide
		pcall(function()
			prompt.Triggered:Connect(function(who)
				inv.evacuate(who, f)
			end)
		end)
	end
	function inv.evacuate(player: any, f: any): boolean
		local ev = inv.ev
		if not ev or ev.fronts[f.k]~=f or not E.inCity(player) or f.people <= 0 or f.state == "lost" then
			return false
		end
		local root = Kit.rootOf(player)
		if not root or not f.hide or (root.Position-f.hide.Position).Magnitude>16 then
			return false
		end
		f.people -= 1
		f.saved += 1
        local saver=lifeOfPlayer(player)
        f.hp=math.min(IV.pointHp,f.hp+(if saver and saver.flags.channelChoice=="shelter" then 22 else 14))
        f.beacon:SetAttribute("Hp",math.floor(f.hp))
		local c = E.scoreOf(ev, player)
		c.pts += IV.points.evac
		c.escort += 1
		pcall(S.pushTo, player, { toast = string.format("You sent someone to the shelter (%d still hiding at %s).", f.people, f.label) })
		if f.people <= 0 and f.hide then
			pcall(function()
				f.hide:Destroy()
			end)
			f.hide = nil
		end
		return true
	end
	local function frontEnd(ev: any, f: any, state: string)
		if f.state == "held" or f.state == "lost" then
			return
		end
		f.state = state
		for _, sq in f.squads do
			for _, r in sq.members do
				pcall(Npcs.removeResponder, r)
			end
			sq.members = {}
		end
		for _, m in f.monsters do
			if m.hum.Health > 0 then
				pcall(function()
					m.hum.Health = 0
				end)
				m.summoned = true -- (the army pulling back leaves no crystals)
			end
		end
		pcall(function()
			f.beacon.Color = if state == "held" then Color3.fromRGB(120, 230, 150) else Color3.fromRGB(230, 80, 80)
		end)
		if state == "held" then
			for _, p in E.near(f.pos, 140) do
				E.scoreOf(ev, p).pts += IV.points.held
			end
			E.announce(string.format("THE OLD CROWNS: %s has fallen. %s is HELD.", f.def.name, f.label), "good", true)
		else
			siege.wreck(f)
            f.wreck = wreckAt(f.pos, f.label)
			damage(f.label)
			E.announce(string.format("THE OLD CROWNS: the defend point at %s broke. %s is LOST for now%s.", f.label, f.label, if f.people > 0 then string.format(", with %d people still hiding there", f.people) else ""), "danger", true)
		end
	end

	E.REWARD.invasion = IV.reward
	E.KINDS.invasion = {
		start = function(ev: any, opts: any)
			ev.title = "THE OLD CROWNS"
			ev.sub = "Channel 30 • City emergency"
			ev.objective = "Three fronts are about to open. Get to one and hold its defend point."
			ev.phase = "warn"
			ev.warnUntil = os.clock() + (opts.warn or IV.warn)
			ev.endsAt = ev.warnUntil + IV.maxSeconds
			ev.ownInc = E.ownIncident()
			ev.fronts = {}
			-- three districts, apart from each other
			local picks = {}
			for _, d in E.shuffle(E.districts()) do
				local ok = true
				for _, o in picks do
					if Kit.flat(o.pos, d.pos) < 220 then
						ok = false
					end
				end
				if ok then
					table.insert(picks, d)
				end
				if #picks >= (opts.fronts or IV.fronts) then
					break
				end
			end
			if #picks == 0 then
				error("no districts to invade")
			end
			local guilds = {}
			for _, g in Map.GUILDS or {} do
				table.insert(guilds, g.name)
			end
			for k, d in picks do
				local def = IV.generals[(k - 1) % #IV.generals + 1]
				-- (on open ground near the district's middle)
				local pos = siege.street(d.pos)
				local okS, spot = pcall(Map.standSpot, pos, 10, 0, 7)
				if okS and typeof(spot) == "Vector3" then
					pos = spot
				end
				local f = { k = k, label = d.label, pos = pos, def = def, hp = IV.pointHp, wave = 0, state = "waiting", monsters = {}, people = IV.evacuate, saved = 0, squads = {
					{ name = "Association squad", members = {} },
					{ name = (if #guilds > 0 then guilds[(k - 1) % #guilds + 1] else "Guild") .. " strike team", members = {}, guild = true },
				} }
				table.insert(ev.fronts, f)
				frontBeacon(ev, f)
				pcall(Npcs.react, pos, 180, Map.shelters, Map.waypoints)
				pcall(Map.closeShops, "inv" .. k, pos, 120)
			end
			ev.at = ev.fronts[1].pos
			ev.marks = {}
			for _, f in ev.fronts do
				table.insert(ev.marks, f.pos)
			end
			ev.startText = IV.news.warn
			ev.tone = "danger"
			inv.ev = ev
            ev.noStartCine=true
            siege.open(ev)
			news(IV.news.warn, "bad")
		end,
		step = function(ev: any, now: number, dt: number)
			E.sweep(ev)
            siege.pulse(ev,now)
            if ev.phase=="throne" then siege.last(ev,now) return end
			if ev.phase == "warn" then
				ev.sub = string.format("The fronts open in %d s", math.max(0, math.ceil(ev.warnUntil - now)))
				if now < ev.warnUntil then
					return
				end
				ev.phase = "fronts"
				ev.sub = "Three districts under attack"
				ev.objective = "Hold the defend points. Break three waves at a front and its general comes."
				for _, f in ev.fronts do
					f.state = "waves"
					f.nextWave = f.arrival + 2
					local rank = ev.rank
					for k, sq in f.squads do
						if Npcs.hunters and Npcs.hunters.squad then
							local at = Map.standSpot(f.pos,17,k*math.pi/2,3)+Vector3.new(0,3,0)
							local ok, list = pcall(Npcs.hunters.squad, rank, if sq.guild then IV.guildSquad else IV.squads, at, { tag = sq.name, name = sq.name })
							if ok and type(list) == "table" then
								sq.members = list
							end
						end
					end
				end
				news(IV.news.start, "bad")
				E.announce(IV.news.start, "danger", true)
			end
			local open = 0
			for _, f in ev.fronts do
				for i = #f.monsters, 1, -1 do
					local m = f.monsters[i]
					if m.hum.Health <= 0 or Kit.gone(m.model) then
						table.remove(f.monsters, i)
					end
				end
				if f.state == "waves" or f.state == "general" then
					open += 1
                    if now<f.arrival then
                        if f.k>1 and ev.fronts[f.k-1].state=="held" then f.arrival=now f.nextWave=now+4 else continue end
                    end
                    if not f.breached then
                        f.breached=true
                        siege.wreck(f)
                    end
					-- the point wears down under what stands on it
					local on = 0
					for _, m in f.monsters do
						local r = m.model.PrimaryPart
						if r and Kit.flat(r.Position, f.pos) <= IV.pointRadius then
							on += 1
						end
					end
					if on > 0 then
						f.hp -= math.min(4,on) * IV.pointLoss * dt * (if f.state=="general" then .07 elseif #E.near(f.pos,145)==0 then .22 else .68)
						pcall(function()
							f.beacon:SetAttribute("Hp", math.max(0, math.floor(f.hp)))
						end)
					end
					if f.hp <= 0 then
						frontEnd(ev, f, "lost")
					elseif f.state == "waves" then
						if f.wave < IV.waves and now >= f.nextWave and E.alive(ev.monsters) < IV.cap then
							f.wave += 1
							f.stageLog = f.stageLog or {}
							table.insert(f.stageLog, "wave" .. f.wave)
							f.nextWave = now + IV.waveEvery
							local kinds = Kit.kindsOf(Monsters, f.def.family, ev.rank)
							local n = math.min(IV.per[f.wave] + #E.near(f.pos, 140), IV.cap - E.alive(ev.monsters))
							for k = 1, n do
								local a = k / math.max(1, n) * math.pi * 2 + f.wave
								-- (never right on top of a Hunter: it comes in from further out)
								local out = 34
								if #E.near(f.pos + Vector3.new(math.cos(a) * 34, 0, math.sin(a) * 34), SAFE.hunter) > 0 then
									out = 58
								end
								local m = spawn(ev, kinds[(k - 1) % #kinds + 1], ev.rank, Map.standSpot(f.pos, out, a, 3), f.pos)
								if m then
                                    L.tuneMob(m,E.near(f.pos,145),ev.rank)
									table.insert(f.monsters, m)
								end
							end
							for _, p in E.near(f.pos, 200) do
								pcall(S.pushTo, p, { toast = string.format("%s: wave %d of %d", f.label, f.wave, IV.waves) })
							end
						elseif f.wave >= IV.waves and #f.monsters == 0 then
							-- the general
							local people = huntersAt(ev, f)
							f.stageLog = f.stageLog or {}
							table.insert(f.stageLog, "general")
							local gAt = Map.standSpot(f.pos, 30, -math.pi / 2, 8) + Vector3.new(0, 4, 0)
							if #E.near(gAt, SAFE.hunter) > 0 then
								gAt = Map.standSpot(f.pos, 56, -math.pi / 2, 8) + Vector3.new(0, 4, 0)
							end
							local g = Kit.boss(L, E, ev, f.def.kind, gAt, {
								rank = ev.rank, incident = ev.ownInc, hp = IV.general.hp * (1 + IV.general.perHunter * math.max(0, people - 1)), dmg = IV.general.dmg, scale = IV.general.scale,
								name = f.def.name, title = f.def.line,
								take = function(_m: any, _life: any): number
									return W.raidTake(math.max(1, math.floor(huntersAt(ev, f) + 0.001)))
								end,
							})
							if g then
								scaleTo(g, ev.rank)
                                L.tuneMob(g,E.near(f.pos,145),ev.rank)
								Kit.fit(L, g, { rank = ev.rank, near = E.near(f.pos, 145), part = IV.general.part, floor = IV.general.floor, extra = function()
									return huntersAt(ev, f) - #E.near(f.pos, 120)
								end })
                                siege.intro(ev,f,g,now)
								g.home = f.pos
								f.general = g
								f.state = "general"
								table.insert(f.monsters, g)
								for _, p in E.near(f.pos, 200) do
									E.scoreOf(ev, p).pts += IV.points.wave
								end
								E.announce(string.format("THE OLD CROWNS: %s has come to %s. Rally here!", f.def.name, f.label), "danger", true)
							else
                                frontEnd(ev,f,"lost")
							end
						end
					elseif f.state == "general" then
						local g = f.general
						if not g or (g.hum.Health>0 and Kit.gone(g.model)) then
                            frontEnd(ev,f,"lost")
                        elseif g.hum.Health>0 then
                            siege.attack(ev,f,now)
                        else
							for _, p in E.near(f.pos, 160) do
								E.scoreOf(ev, p).pts += IV.points.general
							end
							frontEnd(ev, f, "held")
						end
					end
				end
			end
			if open == 0 or now >= ev.endsAt then
				for _, f in ev.fronts do
					frontEnd(ev, f, "lost")
				end
				local held = 0
				for _, f in ev.fronts do
					if f.state == "held" then
						held += 1
					end
				end
				ev.held = held
				local won = held * 2 > #ev.fronts
				if won then siege.finale(ev,now) else E.finish(ev,"lost",IV.news.lost) end
			end
		end,
		view = function(ev: any, player: any, v: any)
			v.arc = "invasion"
			local fronts, held = {}, 0
			for _, f in ev.fronts do
				table.insert(fronts, frontView(f))
				if f.state == "held" then
					held += 1
				end
			end
			v.fronts = fronts
			v.progress = { have = held, need = math.floor(#ev.fronts/2)+1, label = "Districts held" }
            if ev.phase=="throne" then v.progress={have=math.ceil(ev.throne.general.hum.Health),need=math.ceil(ev.throne.general.hum.MaxHealth),label="Borrowed Voice HP"} end
			local top = {}
			for i, e in E.standings(ev) do
				if i <= 5 then
					table.insert(top, { name = e.player.DisplayName or e.player.Name, dealt = math.floor(e.c.pts * 10) / 10 })
				end
			end
			v.top = top
			local _ = player
		end,
		finish = function(ev: any, outcome: string)
			local ranked = {}
			for _, e in E.standings(ev) do
				if e.c.pts >= 1 then
					table.insert(ranked, e.player)
				end
			end
			local loot = {}
			if outcome == "won" then
				loot = Kit.topLoot(L, ranked, IV.topLoot, ev.rank, "the defence of the city")
				for _, p in ranked do
					local life = lifeOfPlayer(p)
					if life then
						life.flags.invasion_won = true
                        if life.flags.ws_crown_end and not life.flags.channelChoice then
                            local savedCount=0
                            for _,district in ev.fronts do savedCount+=district.saved end
                            life.flags.channelSaved=savedCount
                            task.delay(5,function()
                                if p.Parent and L.walking[p] and lifeOfPlayer(p)==life then
                                    E.send(p,{siege={incoming=true}})
                                end
                            end)
                        end
					end
				end
			end
			local saved, hiding = 0, 0
			for k, f in ev.fronts do
				for _, sq in f.squads do
					for _, r in sq.members do
						pcall(Npcs.removeResponder, r)
					end
					sq.members = {}
				end
				saved += f.saved
				hiding += f.people
				pcall(Map.openShops, "inv" .. k)
				if f.state == "held" then
					mark("held", f.label, string.format("HELD HERE\n%s stood against the Old Crowns", f.label), f.pos + Vector3.new(6, 0, 6), Color3.fromRGB(150, 230, 170))
				elseif f.wreck then
					pcall(E.repair, f.wreck)
				end
			end
			local rows = {}
			for i, p in ranked do
				if i <= 8 then
					table.insert(rows, { place = i, name = p.DisplayName or p.Name, pts = math.floor(ev.scores[p].pts * 10) / 10, userId = p.UserId })
				end
			end
			inv.last = { outcome = outcome, held = ev.held or 0, of = #ev.fronts, saved = saved, hiding = hiding, ranking = rows, at = os.time() }
			for player in L.walking do
				if player.Parent then
					E.send(player,{siege={closed=true}})
                    tell(player, { arcEnd = { arc = "invasion", title = "THE OLD CROWNS", outcome = outcome, held = ev.held or 0, of = #ev.fronts, saved = saved, ranking = rows, loot = loot[player] } })
				end
			end
			news(string.format("%s %d of %d districts held, %d people sent to the shelters.", if outcome == "won" then IV.news.won else IV.news.lost, ev.held or 0, #ev.fronts, saved), if outcome == "won" then "good" else "bad")
			inv.ev = nil
			inv.nextAt = Kit.schedule(os.clock(), IV.every, rng)
		end,
	}
	function inv.start(opts: any?): any?
		if inv.ev then
			return nil
		end
		local o = opts or {}
		local rank = math.clamp(o.rank or math.max(2, E.crowdRank()), 1, 6)
		local ev = E.begin("invasion", { at = (Map.marks and Map.marks.plaza) or Vector3.new(0, 4, 0), rank = rank }, { warn = o.warn, fronts = o.fronts })
		if ev then
			for player in L.walking do
				tell(player, { arcCall = { arc = "invasion", title = "THE OLD CROWNS", line = IV.news.warn, how = "Open DEFEND CITY. Hold two districts, then fight together in the plaza.", no = "GOT IT" } })
			end
		end
		return ev
	end

	-- ════════════════════════════ WORLD BOSSES AND THE CITY ════════════════════════════
	local WB = W.WORLDBOSS
	local wb: any = { last = nil }
	A.worldBoss = wb
	do
		local K = E.KINDS.worldBoss
		if K then
			local start0, step0, finish0 = K.start, K.step, K.finish
			K.start = function(ev: any, opts: any)
				start0(ev, opts)
				if ev.home then
					ev.cityFx = { nextDamage = os.clock() + WB.damageEvery, wrecks = {}, shops = "wb" .. tostring(ev.id), district = districtName(ev.home) }
					pcall(Map.closeShops, ev.cityFx.shops, ev.home, WB.shopsRadius)
					pcall(Npcs.react, ev.home, WB.evacRadius, Map.shelters, Map.waypoints)
					for _, p in E.cityPlayers() do
						pcall(S.pushTo, p, { toast = string.format("EVACUATION: %s. The shops near %s have shut. Get people to the shelters, or get to the fight.", ev.cityFx.district, tostring(ev.label)), toastLevel = "danger" })
					end
				end
			end
			K.step = function(ev: any, now: number, dt: number)
				step0(ev, now, dt)
				local fx = ev.cityFx
				if fx and ev.state == "running" and now >= fx.nextDamage and #fx.wrecks < WB.maxDamage then
					fx.nextDamage = now + WB.damageEvery
					local here = ev.home
					pcall(function()
						local r = ev.model and ev.model.PrimaryPart
						if r then
							here = Vector3.new(r.Position.X, ev.floorY or ev.home.Y, r.Position.Z)
						end
					end)
					local a = #fx.wrecks * 2.1
					local at = here + Vector3.new(math.cos(a) * 46, 0, math.sin(a) * 46)
					local id = wreckAt(at, tostring(ev.label))
					if id then
						table.insert(fx.wrecks, id)
						damage(fx.district)
						local name = (ev.boss and ev.boss.name) or "The world boss"
						E.announce(string.format("%s has wrecked a street in %s. Bring it down before it wrecks more.", name, fx.district), "danger", true)
						pcall(Npcs.react, at, 160, Map.shelters, Map.waypoints)
					end
				end
			end
			K.finish = function(ev: any, outcome: string)
				if finish0 then
					finish0(ev, outcome)
				end
				local fx = ev.cityFx
				if not fx then
					return
				end
				local name = (ev.boss and ev.boss.name) or "The world boss"
				local won = outcome == "won"
				-- the wrecked streets get their repair crews; the shops open again (later if it won)
				for _, id in fx.wrecks do
					pcall(E.repair, id)
				end
				task.delay(if won then 60 else 240, function()
					pcall(Map.openShops, fx.shops)
				end)
				damage(fx.district, if won then WB.scarSeconds / 3 else WB.scarSeconds)
				-- relief for every Hunter in the city, fighting or not, if it fell
				local relief = 0
				if won then
					relief = WB.relief[math.clamp(ev.rank or 1, 1, 6)]
					for _, p in E.cityPlayers() do
						Kit.grant(L, p, { money = relief, log = string.format("%s fell at %s. The Association paid relief to every Hunter in the city: %s.", name, tostring(ev.label), Kit.cash(S, relief)) }, string.format("CITY RELIEF  •  %s fell. +%s for every Hunter in the city.", name, Kit.cash(S, relief)))
					end
				end
				-- those who fought it carry the mark; the place keeps one too
				for p, c in ev.scores or {} do
					local life = c.pts >= 1 and lifeOfPlayer(p)
					if life then
						life.flags.wb_scar = true
					end
				end
				local m = mark("worldBoss", tostring(ev.label), if won then string.format("HERE FELL\n%s", string.upper(name)) else string.format("%s\nWALKED HERE", string.upper(name)), ev.home + Vector3.new(8, 0, 8), if won then Color3.fromRGB(255, 214, 120) else Color3.fromRGB(230, 110, 110))
				wb.last = { name = name, outcome = outcome, district = fx.district, wrecks = #fx.wrecks, relief = relief, mark = m }
				news(string.format("%s %s at %s. %d street%s wrecked in %s; repair crews are out.%s", name, if won then "was brought down" else "left by itself", tostring(ev.label), #fx.wrecks, if #fx.wrecks == 1 then "" else "s", fx.district, if won then " A marker stands where it fell." else ""), if won then "good" else "bad")
				for _, p in E.cityPlayers() do
					tell(p, { cityMark = { kind = "worldBoss", label = tostring(ev.label), text = m.text, at = Kit.v3t(m.at), won = won, district = fx.district, wrecks = #fx.wrecks } })
				end
			end
		end
	end

	-- ── JOINING (the call's own button): only ever by the Hunter's own yes ──
	function S.handlers.hwArcJoin(player: any, session: any, payload: any)
		local arc = type(payload) == "table" and payload.arc
		if arc ~= "saltwind" then
			return { ok = false, error = "Follow a beam to a defend point to join the fight." }
		end
		if not A.islandOpen() then
			return { ok = false, error = "The relief boats aren't sailing right now." }
		end
		if not L.walking[player] then
			return { ok = false, error = "Walk out into the city first, then take the boat." }
		end
		local root = Kit.rootOf(player)
		if root and A.onIsland(root.Position) then
			return { ok = false, error = "You're already on Saltwind Island." }
		end
		local go = S.handlers.hwWorldTravel
		if not go then
			return { ok = false, error = "The boats leave from a travel desk." }
		end
		local res = go(player, session, { to = "saltwind" })
		if type(res) == "table" and res.ok then
			-- (safe on the jetty for a moment, whatever stage the raid is at)
			local w = L.walking[player]
			if w then
				w.invulnUntil = math.max(w.invulnUntil or 0, os.clock() + 8)
			end
			local ev = sw.ev
			if ev then
				local line = if ev.phase == "raid" then string.format("The raid is at stage %d of %d: %s. Go up from the jetty when you're ready.", ev.stage or 1, #SW.stages, tostring(swStageDef(ev).name)) else "You're on the jetty. The landing starts when the boats are in."
				pcall(S.pushTo, player, { toast = "SALTWIND  •  " .. line })
			end
		end
		return res
	end

	-- ── the clock: the island closing, the arcs' calendar ──
	local lastSecond = 0
	function A.step(now: number)
		if now - lastSecond < 1 then
			return
		end
		lastSecond = now
		if sw.closing and now >= (sw.closeAt or 0) then
			local isl = sw.closing
			sw.closing = nil
			for player in L.walking do
				pcall(sailHome, player)
			end
			pcall(function()
				isl.model:Destroy()
			end)
			if sw.island == isl then
				sw.island = nil
			end
		end
		if arcCfg.auto == false then
			return
		end
		local city = E.cityPlayers()
		if #city == 0 then
			return
		end
		local busy = false
		for _, ev in E.list do
			if ev.kind == "streetWar" or ev.kind == "worldBoss" or ev.kind == "saltwind" or ev.kind == "invasion" or ev.kind == "bigHunt" then
				busy = true
			end
		end
		sw.nextAt = sw.nextAt or (now + SW.first)
		inv.nextAt = inv.nextAt or (now + IV.first)
		if busy or (E.bigFree and not E.bigFree(now)) then
			return
		end
		if now>=operationAt then
            operationAt=now+840
            if operation(now) then return end
        end
        if now >= sw.nextAt then
			sw.nextAt = now + 600
			if E.bigTake then
				E.bigTake(now, "saltwind")
			end
			sw.call()
		elseif now >= inv.nextAt then
			inv.nextAt = now + 600
			if E.bigTake then
				E.bigTake(now, "invasion")
			end
			inv.start()
		end
	end

	-- (admins and the Studio plugin start them like any city event: E.start("saltwind" | "invasion"))
	do
		local start0 = E.start
		E.start = function(kind: string, opts: any?): (any?, any?)
			if kind == "saltwind" then
				return sw.call(opts), nil
			elseif kind == "invasion" then
				return inv.start(opts), nil
			elseif kind == "bigHunt" and L.hunts then
				local h = L.hunts.post(opts)
				return h and { id = 0, kind = "bigHunt" } or nil, nil
			end
			return start0(kind, opts)
		end
	end
	return A
end

return Arcs
