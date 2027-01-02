--[[
	THE OPEN-WORLD ARCS OF THE WALKED CITY (BitLeveling, server), and what a world boss does to
	the city. All original: the two island arcs, the Old Crowns. (Canon's island raid and its war
	are only ever on the news.) Each runs as a city event (server/HunterLive/Events kinds
	"saltwind", "jeju" and "invasion"), so the live-events HUD, the
	scores and the end card are the ones players know; the numbers are HunterWork's.

	HOW YOU JOIN (never forced): the call is a card with TAKE THE BOAT and NOT NOW (hwArcJoin);
	nobody is moved who didn't say yes. The stages run in order, one at a time; the boss (an
	island's, a front's general) only ever comes at the end of them.

	THE ISLANDS (A.islands: server/HunterLive/IslandArcs, IslandOps): Saltwind and Jeju exist only
	during their arc, one every six hours or so, the two in turn, on one UTC calendar for every server. Here they
	are only asked about (A.onIsland, A.islandOpen, A.islandWhy, A.board, A.fell) and started by hand.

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

		A.invasion.start(opts?) -> ev?
		A.islandOpen(id), A.islandWhy(id), A.board(player, id), A.onIsland(pos), A.fell(player, hum)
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

	-- ════════════════════════════ THE ISLANDS ════════════════════════════
	-- Saltwind and Jeju exist only while their arc runs, on one clock for every server
	-- (server/HunterLive/IslandArcs: when, the ground, the boats; IslandOps: what happens there).
	local function homeSpot(): Vector3
		local T = L.travel
		local h = Map.harbour
		if h then
			return h.pos + Vector3.new(0, 3, 12)
		end
		local c = T and T.byId and T.byId[string.lower(liveCfg.cityName or "seoul")]
		local at = c and T.spotOf and T.spotOf(c)
		return at or (Map.stops and Map.stops.Association and Map.stops.Association.pos) or (Map.marks and Map.marks.plaza) or Vector3.new(0, 4, 0)
	end
	-- (nothing of an army is ever put right on top of a Hunter)
	local SAFE = { jetty = 46, hunter = 22 }
	A.SAFE = SAFE
	local isles = nil
	do
		local ok, res = pcall(function()
			return require(script.Parent:WaitForChild("IslandArcs")).install(L, { Kit = Kit, E = E, A = A, scaleTo = scaleTo, mark = mark, news = news, tell = tell, homeSpot = homeSpot })
		end)
		if ok then
			isles = res
		else
			warn("[Arcs] the islands: " .. tostring(res))
		end
	end
	A.islands = isles
	-- which island a point is on; is a boat sailing there; why not (WorldTravel, Travel, the city line)
	function A.onIsland(pos: Vector3): boolean
		return isles ~= nil and isles.on(pos) ~= nil
	end
	function A.islandAt(pos: Vector3): string?
		return isles and isles.on(pos) or nil
	end
	function A.islandOpen(id: string?): boolean
		return isles ~= nil and (isles.can(id or (isles.run and isles.run.arc) or "")) == true
	end
	function A.islandWhy(id: string): string?
		if not isles then
			return "No boats sail there."
		end
		local _, why = isles.can(id)
		return why
	end
	-- (what a list says of an island whose boats sail now: a relief boat, or the day boat)
	function A.islandLine(id: string, player: any?): string
		return if isles and not isles.run and isles.day then isles.day.line(id, player) else "Boats are taking crews now. Tap to go."
	end
	function A.board(player: any, id: string): any
		return if isles then isles.board(player, id) else { ok = false, error = "No boats sail there." }
	end
	-- (a killing blow, or a fall, out there: brought back alive)
	function A.fell(player: any, hum: any?): boolean
		return isles ~= nil and isles.fell(player, hum)
	end
	-- (the Hollow Steppe stands behind the same doors: server/HunterLive/Steppe)
	do
		local ok, res = pcall(function()
			return require(script.Parent:WaitForChild("Steppe")).install(L, { Kit = Kit, E = E, A = A, homeSpot = homeSpot })
		end)
		if ok then
			A.steppe = res
		else
			warn("[Arcs] the Hollow Steppe: " .. tostring(res))
		end
	end
	-- (and the Shattered Sky: server/HunterLive/Sky)
	do
		local ok, res = pcall(function()
			return require(script.Parent:WaitForChild("Sky")).install(L, { Kit = Kit, E = E, A = A, homeSpot = homeSpot })
		end)
		if ok then
			A.sky = res
		else
			warn("[Arcs] the Shattered Sky: " .. tostring(res))
		end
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
    local operationAt=0 -- (StreetWar keeps its own timetable)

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
			E.announce(string.format("THE OLD CROWNS: %s has fallen. %s is HELD.", f.def.name, f.label), "good", true, { inside = { f.pos } })
		else
			siege.wreck(f)
            f.wreck = wreckAt(f.pos, f.label)
			damage(f.label)
			E.announce(string.format("THE OLD CROWNS: the defend point at %s broke. %s is LOST for now%s.", f.label, f.label, if f.people > 0 then string.format(", with %d people still hiding there", f.people) else ""), "danger", true, { inside = { f.pos } })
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
				E.announce(IV.news.start, "danger", false)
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
                                    L.tuneMob(m,ev.rank)
									table.insert(f.monsters, m)
								end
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
                                L.tuneMob(g,ev.rank)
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
								E.announce(string.format("THE OLD CROWNS: %s has come to %s. Rally here!", f.def.name, f.label), "danger", true, { inside = { f.pos } })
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
				loot = Kit.topLoot(L, ranked, IV.topLoot, ev.rank, "the defense of the city")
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
            siege.sky(false)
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
						E.announce(string.format("%s has wrecked a street in %s. Bring it down before it wrecks more.", name, fx.district), "danger", false)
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
	function S.handlers.hwArcJoin(player: any, _session: any, payload: any)
		local arc = type(payload) == "table" and payload.arc
		if type(arc) ~= "string" or not (isles and (isles.data.ARC[arc] or arc == "harbour")) then
			return { ok = false, error = "Follow a beam to a defend point to join the fight." }
		end
		return A.board(player, arc)
	end
	-- (aboard: where to land, from the card on the screen)
	function S.handlers.hwArcPick(player: any, _session: any, payload: any)
		local id = type(payload) == "table" and payload.id
		local ops = isles and isles.run and isles.run.ops
		if type(id) ~= "string" or not (ops and ops.acts and ops.acts.pick and ops.acts.pick(player, id)) then
			return { ok = false, error = "The boat is landing already." }
		end
		return { ok = true }
	end
	-- (an island's long film is over on this player's screen: server/HunterLive/IslandActs)
	function S.handlers.hwArcSeen(player: any, _session: any, payload: any)
		local film = type(payload) == "table" and payload.film
		if isles and isles.seen and type(film) == "string" then
			isles.seen(player, film)
		end
		return { ok = true }
	end
	-- (the calendar: a client that wants the whole of it, in words)
	function S.handlers.hwIslands(_player: any)
		return { ok = true, islands = isles and isles.view() or nil }
	end

	-- ── the clock: the islands' calendar, and the invasion's ──
	local lastSecond = 0
	function A.step(now: number)
		if now - lastSecond < 1 then
			return
		end
		lastSecond = now
		if isles then
			isles.step(now)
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
			if ev.kind == "streetWar" or ev.kind == "worldBoss" or ev.kind == "saltwind" or ev.kind == "jeju" or ev.kind == "kettlehorn" or ev.kind == "invasion" or ev.kind == "bigHunt" then
				busy = true
			end
		end
		inv.nextAt = inv.nextAt or (now + IV.first)
		if busy or (E.bigFree and not E.bigFree(now)) then
			return
		end
		if E.crowdRank() < 3 then
			return -- (an army is nobody's fight in a street of new Hunters)
		end
		if now>=operationAt then
            operationAt=now+30
            if operation(now) then return end
        end
		if now >= inv.nextAt then
			inv.nextAt = now + 600
			if E.bigTake then
				E.bigTake(now, "invasion")
			end
			inv.start()
		end
	end

	-- (admins and the Studio plugin start them like any city event: E.start("saltwind" | "jeju" |
	-- "invasion"); "islandNext" goes on to an island arc's next part, "islandEnd" ends it.
	-- While an island has its arc nothing else that is big starts, by hand either)
	local BIG = { worldBoss = true, invasion = true, bigHunt = true, streetWar = true }
	do
		local start0 = E.start
		E.start = function(kind: string, opts: any?): (any?, any?)
			if isles and isles.data.ARC[kind] then
				local run = isles.force(kind, opts)
				return run and { id = 0, kind = kind, title = run.def.title, run = run } or nil, nil
			elseif kind == "islandNext" or kind == "islandEnd" then
				if not isles or not isles.run then
					return nil, nil
				end
				if kind == "islandEnd" then
					isles.stop()
					return { id = 0, kind = kind, title = "The island arc is over" }, nil
				end
				local _, words = isles.skip()
				return { id = 0, kind = kind, title = words }, nil
			elseif BIG[kind] and isles and isles.run and not (opts and opts.force) then
				return nil, nil
			elseif kind == "invasion" then
				return inv.start(opts), nil
			elseif kind == "bigHunt" and L.hunts then
				local h = L.hunts.post(opts)
				return h and { id = 0, kind = "bigHunt" } or nil, nil
			end
			return start0(kind, opts)
		end
	end
	A.noRest = isles and isles.noRest
	return A
end

return Arcs
