--[[
	CITY EVENTS (BitLeveling, server): the big shared moments that make the live city feel alive.
	An EVENT DIRECTOR on the live city's clock schedules them by how many Hunters are walking
	and how strong they are, announces them (a toast, the news in every walking life, the plaza
	screen, and the "cine" eventStart for the cinematics), runs them, and pays everyone who took
	part by what they did (server/HunterLive/Progress: XP, mana shards, titles, the bounty
	board; and money in the life, the way a crystal pays).

	  break        DUNGEON BREAK IN THE STREETS. Every Gate that breaks (and the "unstable Gate"
	               the director opens on purpose) becomes one: its monsters pour out in WAVES
	               (the Gate's own family, Npcs.spawnMonster, fought by MonsterAI like every
	               other monster), then its KEEPER (the family's leader, scaled up, a boss) comes
	               out; the break ends when the keeper falls. Nobody answering? It ESCALATES: more
	               waves, bigger ones, and a second street they pour into. EVACUATION runs with
	               it: civilians cowering near the break can be led to a shelter for a bonus.
	  worldBoss    A COLOSSAL MONSTER RISES at a landmark (server/HunterLive/WorldBoss.luau):
	               every 20-30 minutes, for the whole server, with telegraphed stomps, sweeps,
	               quakes and roars, adds, and phases. Its Health is set by who is there to
	               fight it, its blows by the Hunters they land on.
	  gateStorm    3-5 Gates tear open across the city at once. Stand at one to SEAL it (the
	               more of you, the faster); one nobody seals in time breaks.
	  crystalRain  A MANA SURGE: crystals fall over a district for a few minutes (the live city's
	               own crystals: pick them up as usual).
	  redAlarm     A Gate turned RED (a live incident's, or one the director opens): the
	               Association calls every Hunter to it; monsters leak out while it's sealed.
	  patrol       THE HUNTER'S PATROL: a route of checkpoints across the city, walked in order;
	               something waits at one; the first a Hunter finishes each day pays a bonus.

	Installed by server/HunterLive/init.luau (L: the live city's own tools), which calls:
		E.step(now)               every quarter second (the clock)
		E.gateOpened(inc)         a Gate opened (spawnIncident): the "cine" gateOpen nearby
		E.breakBegan(inc)         a Gate broke (tick): the break becomes an event
		E.holdsBreak(inc) -> bool the event decides when that break is over
		E.repair(incId)           the Gate has gone: its broken street's repair crew comes
		E.hurt(m, amount, life)   a Hunter's blow on a monster (contribution)
		E.gameTap(player, now), E.gameHit(player, pos, heavy, now) -> bool   a world boss's
		                          moment (server/HunterLive/BossGames) took a tap or a blow
		E.screenLines(lines)      the plaza screen's lines, with the events'
	and offers:
		E.start(kind, opts?) -> ev?, inc?   start one now (admins, tests; opts: rank, site, at)
		E.list                    the events running
		E.escort(player, civilian), E.picked(player, crystal), E.timers
	Handlers: hwEvents -> { ok, events }; hwEventStart { kind } (admins only).

	To clients (Remotes.HunterLive):
		{ fx = "cine", kind = "gateOpen" | "worldBoss" | "eventStart", at, title, sub?, rank?, red?,
		  hold?, kind2? }                                       (the cinematics play these)
		{ liveEvents = { view } }   every second to each Hunter in the city (client/LiveEvents):
		  view = { id, kind, title, sub, objective, left?, at, rank, red?, marks?, progress?,
		           mine = { points, dealt, escorted, sealed, crystals, place, shelter? },
		           boss? = { name, hp, maxHp, phase, phases }, top? = { { name, dealt } } }
		{ liveEventEnd = { id, kind, title, outcome, text, reward? = { xp, money, shards, place, of } } }
		{ liveFx = { kind = "crystalFall" | "roar", at, points?, radius? } }
	Everything an event makes (monsters, the boss, crystals, prompts) is gone when it ends.
]]

local Players = game:GetService("Players")

local Events = {}

-- every number an event uses; Config.hunterLive.events overrides any of them
Events.DEFAULTS = {
	enabled = true,
	auto = true, -- the director starts events by itself
	quiet = 480, -- seconds of quiet after one is over
	gap = 240, -- seconds between two big things starting by themselves (an event, a world boss, a Big Hunt, an arc)
	first = 420,
	every = { 720, 1140 },
	cineRadius = 250, -- a Gate opening is shown to Hunters this near
	cineGap = 900, -- (and not more often than this, to one Hunter; a break or a red one: a minute)
	minPoints = 0.5, -- what it takes to be paid
	breaks = {
		waves = { 3, 3, 4, 4, 5, 6 }, -- by rank (the first is what pours out when it breaks)
		waveEvery = 28,
		cap = 14, -- monsters of one break alive at once
		escalateAfter = 50, -- seconds with nobody landing a blow
		maxSeconds = 300, -- then the Association contains it
		keeperHp = 22, -- x its kind's Health (x more for every Hunter in the city)
		keeperDmg = 1.4,
		keeperScale = 1.35,
	},
	evacuation = { civilians = 5, radius = 170, shelterReach = 18, xp = 45 },
	worldBoss = { first = 840, every = { 1560, 2280 }, hold = 4.6, hpPerDmg = 700, maxSeconds = 780, minPlayers = 1, leash = 110 },
	storm = { gates = { 3, 5 }, seconds = 170, breakAfter = 100, sealRadius = 30, sealBase = 6, sealPerRank = 2 },
	rain = { seconds = 150, every = 3, per = 2, cap = 24, radius = 75 },
	red = { leakEvery = 14, cap = 8, maxSeconds = 160 },
	patrol = { checkpoints = 4, seconds = 240, reach = 14, bonusXp = 150, bonusMoney = 0.5 },
	weights = { ["break"] = 30, gateStorm = 25, crystalRain = 25, redAlarm = 12, patrol = 15 },
	-- HIGH-DANGER (a High-Danger life walking the city: init's worldMode() is "crisis"): a Dungeon
	-- Break pours out breakWaves more waves and its keeper has keeperHp times the Health and hits
	-- keeperDmg harder (and stands keeperScale bigger); a world boss rises with bossHp times the
	-- Health. Normal is as above.
	danger = { breakWaves = 2, keeperHp = 1.5, keeperDmg = 1.25, keeperScale = 1.1, bossHp = 1.5 },
	-- AFTER A BREAK: the street it leaves broken (parts only): rubble piles, scorch marks, lamp
	-- posts snapped and lying in the road, a wrecked car or two, barrier tape round it all. When
	-- its Gate has gone a repair crew comes (crewAfter seconds) and clears it a piece at a time
	-- (clearEvery seconds a piece): a few minutes. At most `max` streets lie broken at once
	-- (another break clears the oldest), and none stays past `keep` seconds.
	wreck = { piles = { 3, 5 }, scorch = { 3, 4 }, lamps = { 1, 2 }, cars = { 1, 2 }, tape = 34, crew = 2, crewAfter = 12, clearEvery = { 8, 14 }, max = 2, keep = 900 },
}

-- what taking part pays: XP by the event's rank, money (million won) by the Hunter's own rank
-- times the kind's share, mana shards times how much of it was theirs
Events.REWARD = {
	money = { 2, 5, 12, 28, 65, 170 },
	["break"] = { xp = { 150, 210, 300, 420, 600, 860 }, money = 1, shards = 4 },
	worldBoss = { xp = { 400, 560, 800, 1120, 1600, 2300 }, money = 3, shards = 12 },
	gateStorm = { xp = { 100, 140, 200, 280, 400, 560 }, money = 0.8, shards = 3 },
	crystalRain = { xp = { 40, 55, 80, 110, 160, 230 }, money = 0.3, shards = 1 },
	redAlarm = { xp = { 160, 230, 320, 450, 640, 900 }, money = 1.2, shards = 5 },
	patrol = { xp = { 60, 85, 120, 170, 240, 340 }, money = 0.4, shards = 2 },
	outcome = { won = 1, over = 0.35, lost = 0.2 },
}

local RANK_WORD = { "E-rank", "D-rank", "C-rank", "B-rank", "A-rank", "S-rank" }

local function merged(base: any, over: any): any
	local out = table.clone(base)
	if type(over) ~= "table" then
		return out
	end
	for k, v in over do
		if type(v) == "table" and type(base[k]) == "table" and #base[k] == 0 then
			out[k] = merged(base[k], v)
		else
			out[k] = v
		end
	end
	return out
end

local function v3t(v: Vector3): { number }
	return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
end
local function flatDist(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
-- (an instance that's been destroyed, or taken out of the world)
local function gone(inst: any): boolean
	local ok, parent = pcall(function()
		return inst.Parent
	end)
	return not ok or parent == nil
end
Events.gone = gone

function Events.install(L: any): any
	local S, sim, HW, Npcs, Map = L.S, L.sim, L.HW, L.Npcs, L.Map
	-- money in words (Engine/Money): "12 million won", "1.25 billion won"
	local function cash(n: any): string
		local M = S and S.Engine and S.Engine.Money
		if M then
			return M.say(tonumber(n) or 0)
		end
		return tostring(n) .. " million won"
	end
	local event, walking = L.event, L.walking
	local lifeOf, rankOf = L.lifeOf, L.rankOf
	local Prog = L.progress
	local D, Ar = L.dungeons, L.arena
	local RANK_DMG = L.RANK_DMG or { 14, 26, 50, 95, 170, 380 }
	local Monsters = Npcs.Monsters
	-- (the keeper of a break wears a look of its own over its kind: Hunter/BossLooks)
	local BossLooks: any = nil
	pcall(function()
		BossLooks = require((_G.LifeSimTree or game:GetService("ReplicatedStorage"):WaitForChild("LifeSim")):WaitForChild("Hunter"):FindFirstChild("BossLooks"))
	end)
	local liveCfg = (S.Config and S.Config.hunterLive) or {}
	local cfg = merged(Events.DEFAULTS, liveCfg.events)
	-- (the whole city's: everybody of a fitting rank hears of these, wherever they are)
	local BIG = { worldBoss = true, invasion = true, bigHunt = true, streetWar = true }
	local E: any = { BIG = BIG, stagger = { last = -math.huge, ended = nil, what = nil }, cfg = cfg, list = {}, timers = { minor = nil, boss = nil }, KINDS = {}, REWARD = Events.REWARD }
	local KINDS = E.KINDS
	local byId: { [number]: any } = {}
	local byIncident: { [number]: any } = {}
	local serial = 0
	local ownSerial = 0 -- (monsters an event owns outright carry an incident id of 990000+)
	local rng = Random.new(os.time() % 100000 + 17)

	-- ── who is in the city ──
	local function rootOf(player: Player): BasePart?
		local ch = player.Character
		return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	-- walking the city's streets: not inside a Gate, not in the sparring hall
	local function inCity(player: Player): boolean
		if not walking[player] or not player.Parent then
			return false
		end
		if (D and D.of(player)) or (Ar and Ar.of(player)) then
			return false
		end
		local ch = player.Character
		return ch ~= nil and ch:GetAttribute("HunterLive") == true and rootOf(player) ~= nil
	end
	local function cityPlayers(): { Player }
		local out = {}
		for player in walking do
			if inCity(player) then
				table.insert(out, player)
			end
		end
		table.sort(out, function(a, b)
			return a.UserId < b.UserId
		end)
		return out
	end
	local function near(pos: Vector3, radius: number): { Player }
		local out = {}
		for _, p in cityPlayers() do
			local r = rootOf(p)
			if r and flatDist(r.Position, pos) <= radius then
				table.insert(out, p)
			end
		end
		return out
	end
	local function rankOfPlayer(p: Player): number
		local session = S.sessions[p]
		return if session then rankOf(session) else 0
	end
	-- the strength of the crowd: the middle rank of the Hunters walking (awakened ones; 1 at least)
	local function crowdRank(list: { Player }?): number
		local ranks = {}
		for _, p in list or cityPlayers() do
			local r = if E.away and E.away(p) and list == nil then 0 else rankOfPlayer(p)
			if r > 0 then
				table.insert(ranks, r)
			end
		end
		if #ranks == 0 then
			return 1
		end
		table.sort(ranks)
		return math.clamp(ranks[math.floor((#ranks + 1) / 2)], 1, 6)
	end
	local function playerOfLife(life: any): Player?
		if not life then
			return nil
		end
		for player in walking do
			local session = S.sessions[player]
			if session and lifeOf(session) == life then
				return player
			end
		end
		return nil
	end
	E.inCity, E.cityPlayers, E.near, E.rootOf, E.crowdRank, E.rankOfPlayer = inCity, cityPlayers, near, rootOf, crowdRank, rankOfPlayer
	-- the world the city is in (init's worldMode: High-Danger when a High-Danger life is on the
	-- server), and the High-Danger numbers when it is (nil in Normal)
	function E.mode(): string
		if type(L.worldMode) == "function" then
			local ok, m = pcall(L.worldMode)
			if ok and m == "crisis" then
				return "crisis"
			end
		end
		return "normal"
	end
	function E.danger(): any
		return if E.mode() == "crisis" then cfg.danger else nil
	end

	-- ── telling people ──
	local function send(player: Player, data: any)
		pcall(function()
			event:FireClient(player, data)
		end)
	end
	E.send = send
	-- a cutscene for the cinematics (client): { fx = "cine", kind, ... }
	local lastGateCine: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	local function cine(players: { Player }, data: any)
		data.fx = "cine"
		-- (a boss turns to the people it is shown to before it is: a world boss does so itself, WorldBoss)
		if (data.kind == "worldBoss" or data.kind == "bossIntro") and data.kind2 ~= "worldBoss" and data.body then
			local sum, n = Vector3.zero, 0
			for _, p in players do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then
					sum += (r :: any).Position
					n += 1
				end
			end
			if n > 0 and Npcs.face then
				pcall(Npcs.face, data.body, sum / n)
			end
		end
		for _, p in players do
			send(p, data)
		end
	end
	E.cine = cine
	-- a Gate opening (a new one, a break, a red one), to the Hunters near it
	-- (never over somebody's fight, and a scene of a Gate only now and then: CityVoice)
	local function calm(p: Player): boolean
		return L.voice == nil or not L.voice.fighting(p)
	end
	local function gateCine(pos: Vector3, data: any, force: boolean?)
		local now = os.clock()
		local who = {}
		for _, p in near(pos, cfg.cineRadius) do
			local since = now - (lastGateCine[p] or -1e9)
			if calm(p) and (since >= cfg.cineGap or (force or data.red) and since >= 60) then
				lastGateCine[p] = now
				table.insert(who, p)
			end
		end
		data.kind = "gateOpen"
		data.at = v3t(pos)
		cine(who, data)
		return who
	end
	-- into the news, always. On anybody's screen only what fits them (CityVoice): o = { key, title,
	-- rank, at, reach, big } for something that starts; o.inside = { at, radius } for what happens
	-- in a fight, told to the Hunters in it
	local TONE = { danger = "danger", bad = "danger", good = "good", strange = "warning", plain = "info" }
	local function announce(text: string, tone: string?, toast: boolean?, o: any?): { [any]: boolean }
		local told = {}
		local say = L.voice
		if toast ~= false and o and say then
			local t = TONE[tone or "plain"] or "info"
			if o.inside then
				local list = near(o.inside[1], o.inside[2] or 260)
				say.inside(list, text, t, o.title, o.key)
			else
				told = say.tell({ key = o.key, title = o.title, text = text, tone = t, rank = o.rank, at = o.at, reach = o.reach, big = o.big })
			end
		end
		if L.lifeNews then
			pcall(L.lifeNews, nil, "LIVE: " .. text, tone or "plain")
		end
		if L.newsToScreen then
			pcall(L.newsToScreen)
		end
		return told
	end
	E.announce = announce
	function E.screenLines(lines: { string })
		for i = #E.list, 1, -1 do
			local ev = E.list[i]
			if ev.state == "running" then
				table.insert(lines, 1, "• " .. ev.title .. ": " .. (ev.sub or ""))
			end
		end
	end
	local function liveFx(players: { Player }, data: any)
		for _, p in players do
			send(p, { liveFx = data })
		end
	end
	E.liveFx = liveFx

	-- ── what a Hunter did in an event ──
	local function scoreOf(ev: any, player: Player): any
		local c = ev.scores[player]
		if not c then
			c = { pts = 0, dealt = 0, escort = 0, sealed = 0, crystals = 0, here = 0 }
			ev.scores[player] = c
		end
		return c
	end
	E.scoreOf = scoreOf
	-- a blow of a Hunter's, in points: about five plain blows of a typical Hunter of their own rank is one point, so an
	-- E-rank's part counts as much as an S-rank's (the money is by their rank anyway)
	local function blowPoints(player: Player, amount: number): number
		local r = math.max(1, rankOfPlayer(player))
		return amount / (RANK_DMG[math.clamp(r, 1, 6)] * 6)
	end
	function E.hurt(m: any, amount: number, life: any)
		local ev = (m.eventId and byId[m.eventId]) or (m.incident and byIncident[m.incident])
		if not ev or ev.state ~= "running" or amount <= 0 then
			return
		end
		local player = playerOfLife(life)
		if not player then
			return
		end
		local c = scoreOf(ev, player)
		c.dealt += amount
		c.pts += blowPoints(player, amount)
		ev.lastAnswered = os.clock()
		local K = KINDS[ev.kind]
		if K and K.hurt then
			pcall(K.hurt, ev, m, amount, player)
		end
	end

	-- a boss moment (the world boss's, server/HunterLive/BossGames): a Hunter's tap, or a blow
	-- from where they stand; true when a running event's moment took it
	function E.gameTap(player: Player, now: number): boolean
		for _, ev in E.list do
			local K = KINDS[ev.kind]
			if ev.state == "running" and K and K.gameTap then
				local ok, took = pcall(K.gameTap, ev, player, now)
				if ok and took then
					return true
				end
			end
		end
		return false
	end
	function E.gameHit(player: Player, pos: Vector3, heavy: boolean?, now: number): boolean
		for _, ev in E.list do
			local K = KINDS[ev.kind]
			if ev.state == "running" and K and K.gameHit then
				local ok, hit = pcall(K.gameHit, ev, player, pos, heavy, now)
				if ok and hit then
					return true
				end
			end
		end
		return false
	end

	-- ── paying out ──
	local function give(player: Player, session: any, r: any)
		local life = lifeOf(session)
		if life and r.money > 0 and sim.applyResult then
			local report = sim.newReport and sim.newReport() or { entries = {} }
			pcall(function()
				sim:applyResult(life, { money = r.money, log = r.log }, report)
			end)
			local res = if S.lifeResponse then S.lifeResponse(session, report) else {}
			res.toast, res.notice = r.toast, r.notice
			pcall(S.pushTo, player, res)
		elseif (r.toast or r.notice) and S.pushTo then
			pcall(S.pushTo, player, { toast = r.toast, notice = r.notice })
		end
		if Prog and Prog.stateOf then
			local st = Prog.stateOf(session)
			st.shards = math.min(1e7, (st.shards or 0) + (r.shards or 0))
			for k, v in r.stats or {} do
				st.stats[k] = math.min(1e9, (st.stats[k] or 0) + v)
			end
			if Prog.grant then
				Prog.grant(player, session, r.xp or 0, r.why or "event", { event = r.summary })
			end
		end
	end
	E.give = give
	-- everyone with a part in it, by how big a part: { player, c, rel, place }, best first
	local function standings(ev: any): { any }
		local list = {}
		for p, c in ev.scores do
			if c.pts >= cfg.minPoints and p.Parent and S.sessions[p] then
				table.insert(list, { player = p, c = c })
			end
		end
		table.sort(list, function(a, b)
			if a.c.pts ~= b.c.pts then
				return a.c.pts > b.c.pts
			end
			return a.player.UserId < b.player.UserId
		end)
		local total = 0
		for _, e in list do
			total += e.c.pts
		end
		local avg = if #list > 0 then total / #list else 1
		for i, e in list do
			e.place = i
			e.rel = math.clamp(e.c.pts / math.max(1e-6, avg), 0.3, 2.5)
		end
		return list
	end
	E.standings = standings
	local function payout(ev: any, outcome: string): { [Player]: any }
		local R = Events.REWARD[ev.kind]
		local paid = {}
		if not R then
			return paid
		end
		local mult = ev.part or Events.REWARD.outcome[outcome] or 0.35 -- (ev.part: an island pays for what was held)
		local list = standings(ev)
		-- (the top damage: the most dealt, whatever the rank)
		local topDealer, topDealt = nil, 0
		for _, e in list do
			if e.c.dealt > topDealt then
				topDealer, topDealt = e.player, e.c.dealt
			end
		end
		for _, e in list do
			local session = S.sessions[e.player]
			local own = math.clamp(math.max(1, rankOfPlayer(e.player)), 1, 6)
			local mult = mult * (ev.less and ev.less[e.player] or 1) -- (ev.less: an island already paid them today)
			local f = (0.5 + 0.5 * e.rel) * mult
			local r = {
				xp = math.floor(R.xp[math.clamp(ev.rank, 1, 6)] * f + 0.5),
				money = math.max(1, math.floor(Events.REWARD.money[own] * R.money * f + 0.5)),
				shards = math.max(0, math.floor(R.shards * e.rel * mult + 0.5)),
				why = "event",
				stats = { events = 1 },
			}
			if ev.kind == "worldBoss" and outcome == "won" then
				r.stats.worldBosses = 1
				r.stats.bosses = 1 -- (the bounty board's Boss bounty counts it)
				if e.player == topDealer and #list > 1 then
					r.stats.wbossTop = 1
				end
			end
			r.summary = { id = ev.id, kind = ev.kind, title = ev.title, outcome = outcome, money = r.money, shards = r.shards, place = e.place, of = #list }
			r.log = string.format("The Association paid you for your part in the %s (%s): %s.", string.lower(ev.title), ev.sub or "the city", cash(r.money))
			-- (the client says it, from liveEventEnd's reward: one card)
			pcall(give, e.player, session, r)
			paid[e.player] = { xp = r.xp, money = r.money, shards = r.shards, place = e.place, of = #list }
		end
		return paid
	end

	-- ── monsters an event owns (adds, leakers): swept when they fall, all gone when it ends ──
	local function ownIncident(): number
		ownSerial += 1
		return 990000 + ownSerial
	end
	E.ownIncident = ownIncident
	local function trackMonster(ev: any, m: any)
		m.eventId = ev.id
		m.model:SetAttribute("LiveEvent", ev.id)
		table.insert(ev.monsters, m)
	end
	E.trackMonster = trackMonster
	local function sweep(ev: any)
		for i = #ev.monsters, 1, -1 do
			local m = ev.monsters[i]
			if m.hum.Health <= 0 or gone(m.model) then
				table.remove(ev.monsters, i)
				local pos = not gone(m.model) and m.model.PrimaryPart and m.model.PrimaryPart.Position
				if pos and not m.summoned then
					L.fx("kill", { at = { pos.X, pos.Y, pos.Z }, rank = m.rank, kind = m.kind })
					local c = L.dropCrystal(pos, m.rank)
					if c then
						c:SetAttribute("Event", ev.id)
					end
				end
				task.delay(0.6, function()
					Npcs.removeMonster(m)
				end)
			end
		end
	end
	E.sweep = sweep
	local function alive(list: { any }): number
		local n = 0
		for _, m in list do
			if m.hum.Health > 0 and not gone(m.model) then
				n += 1
			end
		end
		return n
	end
	E.alive = alive

	-- ── places ──
	local function siteTaken(site: any): boolean
		for _, inc in L.incidents do
			if inc.site == site then
				return true
			end
		end
		return false
	end
	local function freeSites(): { any }
		local out = {}
		for _, s in Map.sites do
			if not siteTaken(s) then
				table.insert(out, s)
			end
		end
		return out
	end
	E.freeSites = freeSites
	-- (the open Gates' places: a new one stands well away from every one of them, Pacing.spread)
	local function openGates(): { Vector3 }
		local out = {}
		for _, inc in L.incidents do
			table.insert(out, inc.pos)
		end
		return out
	end
	local Pacing = require(script.Parent:WaitForChild("Pacing"))
	function E.spread(places: { any }, want: number): { any }
		return Pacing.spread(places, openGates(), want)
	end
	local function shuffle(list: { any }): { any }
		for i = #list, 2, -1 do
			local j = rng:NextInteger(1, i)
			list[i], list[j] = list[j], list[i]
		end
		return list
	end
	E.shuffle = shuffle
	-- landmarks (Map.landmarks: name -> position, from the city's builder), or the open sites
	local function landmarks(): { any }
		local out = {}
		if type(Map.landmarks) == "table" then
			for name, v in Map.landmarks do
				local pos = if typeof(v) == "Vector3" then v elseif type(v) == "table" then (v.pos or v.position or v.centre or v.center) else nil
				if typeof(pos) == "Vector3" then
					table.insert(out, { label = if type(name) == "string" then name else (type(v) == "table" and v.name) or "the city", pos = pos })
				end
			end
		end
		if #out == 0 then
			for _, s in Map.sites do
				if s.kind == "plaza" or s.kind == "park" or s.kind == "parking" or s.kind == "industrial" or s.kind == "construction" then
					table.insert(out, { label = s.label, pos = s.pos })
				end
			end
		end
		if #out == 0 then
			for _, s in Map.sites do
				table.insert(out, { label = s.label, pos = s.pos })
			end
		end
		table.sort(out, function(a, b)
			return a.label < b.label
		end)
		return out
	end
	E.landmarks = landmarks
	-- districts (Map.districts: { name, centre, size }), or an open site and the streets round it
	local function districts(): { any }
		local out = {}
		if type(Map.districts) == "table" then
			for _, d in Map.districts do
				if type(d) == "table" then
					local c = d.centre or d.center or d.pos
					local size = d.size
					local r = if type(size) == "number" then size / 2 elseif typeof(size) == "Vector3" then math.min(size.X, size.Z) / 2 elseif typeof(size) == "Vector2" then math.min(size.X, size.Y) / 2 else cfg.rain.radius
					if typeof(c) == "Vector3" then
						table.insert(out, { label = tostring(d.name or "the district"), pos = c, radius = math.clamp(r, 40, 140) })
					end
				end
			end
		end
		if #out == 0 then
			for _, l in landmarks() do
				table.insert(out, { label = l.label, pos = l.pos, radius = cfg.rain.radius })
			end
		end
		return out
	end
	E.districts = districts

	-- ── the events themselves ──
	local function view(ev: any, player: Player): any
		local now = os.clock()
		local c = ev.scores[player]
		local v: any = {
			level = "news", -- (its notice, for whom it fits, went out by itself: CityVoice)
			id = ev.id, kind = ev.kind, title = ev.title, sub = ev.sub, rank = ev.rank, red = ev.red or nil,
			at = v3t(ev.at), left = if ev.endsAt then math.max(0, math.floor(ev.endsAt - now)) else nil,
			objective = ev.objective,
			mine = { points = if c then math.floor(c.pts * 10) / 10 else 0, dealt = if c then math.floor(c.dealt) else 0, escorted = c and c.escort or 0, sealed = c and c.sealed or 0, crystals = c and c.crystals or 0 },
		}
		if ev.marks then
			local marks = {}
			for _, m in ev.marks do
				table.insert(marks, v3t(m))
			end
			v.marks = marks
		end
		if c and c.pts > 0 then
			local place, of = 1, 0
			for _, other in ev.scores do
				if other.pts > 0 then
					of += 1
					if other.pts > c.pts then
						place += 1
					end
				end
			end
			v.mine.place, v.mine.of = place, of
		end
		local K = KINDS[ev.kind]
		if K and K.view then
			pcall(K.view, ev, player, v)
		end
		return v
	end
	E.view = view

	local function finish(ev: any, outcome: string, text: string?)
		if ev.state ~= "running" then
			return
		end
		ev.state = outcome
		if ev.director or E.BIG[ev.kind] then
			E.stagger.ended = os.clock() -- (the quiet stretch after it: E.bigWait)
		end
		local K = KINDS[ev.kind]
		if K and K.finish then
			local ok, err = pcall(K.finish, ev, outcome)
			if not ok then
				warn("[Events] " .. ev.kind .. " finish: " .. tostring(err))
			end
		end
		-- (whatever it still owns goes now)
		for _, m in ev.monsters do
			Npcs.removeMonster(m)
		end
		ev.monsters = {}
		for _, inst in ev.parts do
			pcall(function()
				inst:Destroy()
			end)
		end
		ev.parts = {}
		if L.crystals and L.crystals.folder and not gone(L.crystals.folder) then
			for _, c in L.crystals.folder:GetChildren() do
				if c:GetAttribute("LiveEvent") == ev.id then
					c:Destroy()
				end
			end
		end
		byId[ev.id] = nil
		if ev.incident and byIncident[ev.incident] == ev then
			byIncident[ev.incident] = nil
		end
		local i = table.find(E.list, ev)
		if i then
			table.remove(E.list, i)
		end
		if ev.silent then
			return -- (it never really started: nothing to tell, nobody to pay)
		end
		local paid = payout(ev, outcome)
		if ev.kind == "break" and E.order then
			local who = {}
			for p in paid do
				table.insert(who, p)
			end
			pcall(E.order.over, ev.inc, outcome, who)
		end
		local line = text or ev.endText or string.format("%s is over.", ev.title)
		announce(line, if outcome == "won" then "good" else "danger", false)
		for _, p in cityPlayers() do
			send(p, { liveEventEnd = { id = ev.id, kind = ev.kind, title = ev.title, outcome = outcome, text = line, reward = paid[p] } })
		end
		for p, r in paid do
			if not inCity(p) then
				send(p, { liveEventEnd = { id = ev.id, kind = ev.kind, title = ev.title, outcome = outcome, text = line, reward = r } })
			end
		end
		if #E.list == 0 then
			Npcs.calm()
		end
	end
	E.finish = finish

	-- a new event: { kind, title, sub, at, rank, ... }; started and announced
	local function begin(kind: string, ev: any, opts: any?): any
		serial += 1
		ev.id = serial
		ev.kind = kind
		ev.state = "running"
		ev.t0 = os.clock()
		ev.scores = ev.scores or {}
		ev.monsters = ev.monsters or {}
		ev.parts = ev.parts or {}
		ev.lastAnswered = ev.t0
		ev.rank = math.clamp(ev.rank or 1, 1, 6)
		byId[ev.id] = ev
		if ev.incident then
			byIncident[ev.incident] = ev
		end
		table.insert(E.list, ev)
		local K = KINDS[kind]
		if K and K.start then
			local ok, err = pcall(K.start, ev, opts or {})
			if not ok then
				warn("[Events] " .. kind .. " didn't start: " .. tostring(err))
				ev.silent = true
				finish(ev, "over")
				return nil
			end
		end
		if ev.state ~= "running" then
			return nil
		end
		-- (a server-wide world event names the live one it starts: server/WorldEvents)
		if type(opts) == "table" then
			if type(opts.title) == "string" then
				ev.title = opts.title
			end
			if type(opts.sub) == "string" then
				ev.sub = opts.sub
			end
			if type(opts.startText) == "string" then
				ev.startText = opts.startText
			end
		end
		-- the cutscene, and the news
		if not ev.noStartCine then
			-- (its opening is for whoever is standing there; the rest have the notice, or the news)
			local who = {}
			for _, p in near(ev.at, 300) do
				if calm(p) and os.clock() - (lastGateCine[p] or -1e9) > 20 then
					table.insert(who, p)
				end
			end
			cine(who, { kind = "eventStart", kind2 = kind, at = v3t(ev.at), title = ev.title, sub = ev.sub, rank = ev.rank, red = ev.red or nil })
		end
		if ev.startText then
			ev.told = announce(ev.startText, ev.tone or "danger", not ev.quiet, { key = "event:" .. ev.id, title = ev.title, rank = ev.rank, at = ev.at, big = E.BIG[kind] or kind == "patrol" })
		end
		return ev
	end
	E.begin = begin
	-- SOMETHING THAT ISN'T THE CITY'S: it keeps scores and owns monsters like an event, but it is on no list, no big thing
	-- waits for it, and it is told, stepped and paid by whoever made it (server/HunterLive/IslandWild)
	function E.private(ev: any): any
		serial += 1
		ev.id, ev.state, ev.t0 = serial, "running", os.clock()
		ev.scores, ev.monsters, ev.parts = ev.scores or {}, ev.monsters or {}, ev.parts or {}
		ev.lastAnswered = ev.t0
		ev.rank = math.clamp(ev.rank or 1, 1, 6)
		ev.ownInc = ev.ownInc or ownIncident()
		byId[ev.id] = ev
		return ev
	end
	function E.dismiss(ev: any)
		ev.state = "over"
		byId[ev.id] = nil
		for _, m in ev.monsters do
			if not gone(m.model) then
				Npcs.removeMonster(m)
			end
		end
		ev.monsters = {}
	end

	-- ════════════════════════════ DUNGEON BREAK ════════════════════════════
	local B = cfg.breaks
	-- the break's keeper: its family's leader at the Gate's rank (or the rank above), else its
	-- biggest
	local function keeperKind(first: string?, rank: number): string?
		local d0 = first and Monsters.DEFS[first]
		if not d0 then
			return first
		end
		local best, score = nil, -math.huge
		for _, id in Monsters.FAMILIES[d0.family] or {} do
			local d = Monsters.DEFS[id]
			if d.rank >= rank - 1 and d.rank <= math.min(6, rank + 1) then
				local s = d.size + (if d.beh == "leader" then 10 else 0) + (if d.rank == rank then 2 else 0) + (if d.role == "elite" or d.beh == "brute" then 1 else 0)
				if s > score then
					best, score = id, s
				end
			end
		end
		return best or first
	end
	E.keeperKind = keeperKind
	local function nearestShelterOf(pos: Vector3): Vector3?
		local best, bd = nil, math.huge
		for _, s in Map.shelters do
			local d = flatDist(s, pos)
			if d < bd then
				best, bd = s, d
			end
		end
		return best
	end
	local function setCower(c: any, now: number)
		c.state = "cower"
		c.until_ = now + 999
		local r = c.model.PrimaryPart
		if r then
			c.hum:MoveTo(r.Position)
		end
	end
	local function releaseCivilian(c: any, now: number, safe: boolean?)
		local prompt = c.model.PrimaryPart and c.model.PrimaryPart:FindFirstChild("EscortPrompt")
		if prompt then
			prompt:Destroy()
		end
		c.model:SetAttribute("NeedsEscort", nil)
		c.evac = nil
		c.escort = nil
		if not safe and c.state ~= "down" then
			-- (left to their own devices: they run for the nearest shelter)
			local r = c.model.PrimaryPart
			local s = r and nearestShelterOf(r.Position)
			c.state = "shelter"
			c.target = s or (r and r.Position)
			c.until_ = now + 20
			c.hum.WalkSpeed = 16
		end
	end
	local nearestShelter = nearestShelterOf
	E.nearestShelter = nearestShelter
	-- EVACUATION: the civilians cowering near the break, waiting to be led out
	local function startEvacuation(ev: any)
		local now = os.clock()
		local EV = cfg.evacuation
		local cand = {}
		for _, c in Npcs.civilians do
			local r = c.model.PrimaryPart
			if r and c.model.Parent and c.hum.Health > 0 and c.state ~= "down" and c.state ~= "shelter" and not c.evac and flatDist(r.Position, ev.at) <= EV.radius then
				table.insert(cand, { c = c, d = flatDist(r.Position, ev.at) })
			end
		end
		table.sort(cand, function(a, b)
			return a.d < b.d
		end)
		ev.evac = { list = {}, safe = 0, lost = 0 }
		if #Map.shelters == 0 then
			return
		end
		for i = 1, math.min(EV.civilians, #cand) do
			local c = cand[i].c
			c.evac = ev.id
			setCower(c, now)
			pcall(Npcs.animate, c.model, "idle")
			c.model:SetAttribute("NeedsEscort", true)
			local root = c.model.PrimaryPart :: BasePart
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "EscortPrompt"
			prompt.ActionText = "Lead to safety"
			prompt.ObjectText = "Civilian"
			prompt.HoldDuration = 0.3
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt:SetAttribute("LiveEvent", ev.id)
			prompt.Parent = root
			prompt.Triggered:Connect(function(player: Player)
				E.escort(player, c)
			end)
			table.insert(ev.evac.list, c)
		end
	end
	-- a Hunter leads a civilian out: they follow, and are safe at a shelter
	function E.escort(player: Player, c: any): boolean
		local ev = c and c.evac and byId[c.evac]
		local root = rootOf(player)
		local cr = c and c.model and c.model.PrimaryPart
		if not ev or ev.state ~= "running" or not root or not cr or not inCity(player) or c.state == "down" then
			return false
		end
		if flatDist(root.Position, cr.Position) > 14 then
			return false
		end
		c.escort = player
		c.state = "escort"
		c.until_ = os.clock() + 999
		c.hum.WalkSpeed = 18
		pcall(Npcs.animate, c.model, "run")
		send(player, { toast = "They're with you. Lead them to a shelter (the green marker)." })
		return true
	end
	local function stepEvacuation(ev: any, now: number)
		local EV = cfg.evacuation
		for i = #ev.evac.list, 1, -1 do
			local c = ev.evac.list[i]
			local cr = c.model.PrimaryPart
			if not cr or gone(c.model) or c.state == "down" then
				-- (knocked down: paramedics take them; not this Hunter's to bring in)
				table.remove(ev.evac.list, i)
				ev.evac.lost += 1
				releaseCivilian(c, now)
			elseif c.escort then
				local p = c.escort
				local pr = rootOf(p)
				if not pr or not inCity(p) or flatDist(pr.Position, cr.Position) > 70 then
					c.escort = nil
					setCower(c, now)
				else
					c.state = "escort"
					c.until_ = now + 999
					local away = Vector3.new(cr.Position.X - pr.Position.X, 0, cr.Position.Z - pr.Position.Z)
					local behind = if away.Magnitude > 0.5 then away.Unit * 4 else Vector3.new(0, 0, 4)
					c.hum:MoveTo(pr.Position + behind)
					local shelter = nearestShelter(cr.Position)
					if shelter and flatDist(shelter, cr.Position) <= EV.shelterReach then
						table.remove(ev.evac.list, i)
						ev.evac.safe += 1
						releaseCivilian(c, now, true)
						c.state = "shelter"
						c.target = shelter
						c.until_ = now + 25
						local sc = scoreOf(ev, p)
						sc.escort += 1
						sc.pts += 2
						local session = S.sessions[p]
						if session then
							local own = math.clamp(math.max(1, rankOfPlayer(p)), 1, 6)
							local money = math.max(1, math.floor(Events.REWARD.money[own] * 0.15 + 0.5))
							pcall(give, p, session, {
								xp = EV.xp, money = money, shards = 0, why = "escort", stats = { escorted = 1 },
								log = "You led a frightened stranger out of a Dungeon Break to a shelter. The Association sent a thank-you, and a little money.",
								toast = string.format("Safe! You got someone to a shelter. +%s", cash(money)),
								summary = { id = ev.id, kind = "escort", title = ev.title },
							})
						end
					end
				end
			else
				if c.state ~= "cower" then
					setCower(c, now)
				end
				c.until_ = now + 999
			end
		end
	end

	-- the first monsters out are its own; the later ones come out of the Gate (and, once it has
	-- spread, out into the next street over)
	local function spawnWave(ev: any, now: number)
		local inc = ev.inc
		local city = #cityPlayers()
		if city == 0 then
			ev.nextWave = now + 5
			return
		end
		local live = alive(inc.monsters)
		local n = math.clamp(3 + city + math.floor(ev.rank / 2), 3, 8)
		n = math.floor(n * (1 + 0.4 * ev.level) + 0.5)
		n = math.min(n, B.cap - live)
		if n <= 0 then
			ev.nextWave = now + 6
			return
		end
		ev.wave += 1
		-- (each wave a pack of its own, with a leader if there are enough of them; the turns they take are shared)
		local pack = Npcs.streetPack(ev.pack or inc.monsters[1] and inc.monsters[1].formation)
		ev.pack = pack
		for k = 1, n do
			local at = ev.spawnAt[(k - 1) % #ev.spawnAt + 1]
			local m = Npcs.holdLine(Npcs.spawnMonster(ev.rank, at, inc.id, ev.firstKind))
			m.formation = pack
			m.eventId = ev.id
			m.model:SetAttribute("LiveEvent", ev.id)
			table.insert(inc.monsters, m)
		end
		inc.monstersLeft = live + n
		ev.nextWave = now + B.waveEvery
		L.fx("break", { id = inc.id })
		for _, p in near(ev.at, 300) do
			send(p, { notice = { key = "wave", level = "fight", tone = "warning", text = string.format("Wave %d of %d is coming out of the Gate!", ev.wave, ev.waves) } })
		end
	end
	local function spawnKeeper(ev: any, now: number)
		local inc = ev.inc
		local kind = keeperKind(ev.firstKind, ev.rank)
		local m = Npcs.holdLine(Npcs.spawnMonster(ev.rank, inc.pos, inc.id, kind, true))
		m.eventId = ev.id
		m.boss = true
		local city = math.max(1, #cityPlayers())
		-- (High-Danger: a tougher keeper; ev.danger was fixed when the break began)
		local dz = ev.danger
		local keeperScale = B.keeperScale * (if dz then dz.keeperScale or 1 else 1)
		local hp = m.hum.MaxHealth * B.keeperHp * (1 + 0.5 * (city - 1)) * (if dz then dz.keeperHp or 1 else 1)
		m.hum.MaxHealth = hp
		m.hum.Health = hp
		m.def.dmg *= B.keeperDmg * (if dz then dz.keeperDmg or 1 else 1)
		local hip = m.hum.HipHeight
		local scaled = pcall(function()
			m.model:ScaleTo(keeperScale)
		end)
		if scaled and math.abs(m.hum.HipHeight - hip) < 1e-3 then
			m.hum.HipHeight = hip * keeperScale
		end
		m.baseHip = m.hum.HipHeight
		m.def.size *= keeperScale
		m.def.reach = (m.def.reach or 6) * keeperScale
		if BossLooks and (m.kind or kind) then
			pcall(BossLooks.apply, m.model, "keeper_" .. tostring(m.kind or kind), { rank = ev.rank })
		end
		m.model:SetAttribute("Boss", true)
		m.model:SetAttribute("BossName", "Keeper of the Break")
		m.model:SetAttribute("LiveEvent", ev.id)
		m.hum.DisplayName = "Keeper of the Break"
		table.insert(inc.monsters, m)
		ev.keeper = m
		ev.keeperMax = hp
		ev.objective = "Bring down the keeper of the break."
		L.fx("break", { id = inc.id })
		announce(string.format("The keeper of the Dungeon Break at %s has come out.", inc.label), "danger", true, { inside = { inc.pos } })
		local _ = now
	end
	local function escalate(ev: any, now: number)
		ev.level += 1
		ev.waves += 1
		ev.lastAnswered = now
		-- out into the next street: the nearest other site a block or two away
		local best, bd = nil, math.huge
		for _, s in Map.sites do
			local d = flatDist(s.pos, ev.at)
			if d > 60 and d < 260 and d < bd and not siteTaken(s) then
				best, bd = s, d
			end
		end
		local where = ev.inc.label
		if best then
			table.insert(ev.spawnAt, best.pos)
			where = best.label
			Npcs.react(best.pos, 160, Map.shelters, Map.waypoints)
		end
		ev.sub = string.format("%s: spreading toward %s", ev.inc.label, where)
		announce(string.format("Nobody is holding the Dungeon Break at %s. It's spreading toward %s. Hunters needed!", ev.inc.label, where), "danger", true, { inside = { ev.inc.pos, 400 } })
		spawnWave(ev, now)
	end

	KINDS["break"] = {
		start = function(ev: any, _opts: any)
			local inc = ev.inc
			local now = os.clock()
			ev.title = "DUNGEON BREAK"
			ev.sub = inc.label
			ev.at = inc.pos
			ev.wave = 1
			ev.level = 0
			local city = #cityPlayers()
			-- (High-Danger: more waves, and a tougher keeper at the end of them)
			ev.danger = E.danger()
			ev.waves = (B.waves[math.clamp(ev.rank, 1, 6)] or 4) + (if city >= 4 then 1 else 0) + (if ev.danger then ev.danger.breakWaves or 0 else 0)
			if ev.danger then
				ev.title = "DUNGEON BREAK  ·  HIGH-DANGER"
			end
			ev.nextWave = now + B.waveEvery
			ev.endsAt = now + B.maxSeconds
			ev.spawnAt = { inc.pos }
			ev.firstKind = nil
			for _, m in inc.monsters do
				m.eventId = ev.id
				m.model:SetAttribute("LiveEvent", ev.id)
				ev.firstKind = ev.firstKind or m.kind
			end
			ev.objective = "Hold the street: put down what comes out of the Gate."
			ev.presence = 120
			ev.startText = string.format("DUNGEON BREAK at %s: the monsters are coming out in waves. Hunters, hold the street; get the people out.", inc.label)
			ev.director = inc.unstable == true
			ev.quiet = true -- (the street already sounded the alarm: no second toast)
			startEvacuation(ev)
		end,
		step = function(ev: any, now: number)
			local inc = ev.inc
			if not table.find(L.incidents, inc) then
				finish(ev, if ev.keeperDown then "won" else "over", string.format("The Dungeon Break at %s is over.", inc.label))
				return
			end
			local live = alive(inc.monsters)
			if ev.keeper then
				if ev.keeper.hum.Health <= 0 or gone(ev.keeper.model) then
					ev.keeperDown = true
					inc.outcome = "break_contained"
					inc.breakEnd = now - inc.t0 -- (the street's own clock ends it now)
					finish(ev, "won", string.format("The keeper of the Dungeon Break at %s is down. The break is over.", inc.label))
					return
				end
			elseif ev.wave >= ev.waves then
				if live <= 3 or now >= ev.nextWave then
					spawnKeeper(ev, now)
				end
			elseif (live <= 2 or now >= ev.nextWave) and live < B.cap then
				spawnWave(ev, now)
			end
			if not ev.keeper then
				ev.objective = string.format("Wave %d of %d: hold the street.", math.min(ev.wave, ev.waves), ev.waves)
			end
			-- (nobody in the city at all: no more waves can come, so the Association's Hunters
			-- finish it the way they always did)
			if live == 0 and inc.relief and not ev.keeper and #cityPlayers() == 0 then
				finish(ev, "over", string.format("The Association's Hunters have contained the Dungeon Break at %s.", inc.label))
				return
			end
			if ev.level < 2 and now - ev.lastAnswered >= B.escalateAfter and #cityPlayers() > 0 then
				escalate(ev, now)
			end
			if ev.evac then
				stepEvacuation(ev, now)
			end
			if now >= ev.endsAt then
				inc.breakEnd = now - inc.t0
				finish(ev, "over", string.format("The Association's Hunters have contained the Dungeon Break at %s.", inc.label))
			end
		end,
		finish = function(ev: any, _outcome: string)
			local now = os.clock()
			if ev.evac then
				for _, c in ev.evac.list do
					releaseCivilian(c, now)
				end
				ev.evac.list = {}
			end
			-- (the street's own clock clears the rest of its monsters when it ends the break)
			ev.inc.breakEnd = math.min(ev.inc.breakEnd or math.huge, now - ev.inc.t0)
		end,
		view = function(ev: any, player: Player, v: any)
			v.progress = { have = math.min(ev.wave, ev.waves), need = ev.waves, label = "Wave" }
			if ev.evac and (#ev.evac.list > 0 or ev.evac.safe > 0) then
				v.evac = { safe = ev.evac.safe, waiting = #ev.evac.list, lost = ev.evac.lost }
			end
			if ev.keeper and ev.keeper.hum.Health > 0 then
				v.boss = { name = "Keeper of the Break", hp = math.floor(ev.keeper.hum.Health), maxHp = math.floor(ev.keeper.hum.MaxHealth), phase = 1, phases = 1 }
			end
			for _, c in (ev.evac and ev.evac.list) or {} do
				if c.escort == player and c.model.PrimaryPart then
					local s = nearestShelter(c.model.PrimaryPart.Position)
					if s then
						v.mine.shelter = v3t(s)
					end
				end
			end
		end,
	}
	-- a Gate broke in the street: it's an event now
	function E.breakBegan(inc: any)
		if byIncident[inc.id] then
			return
		end
		gateCine(inc.pos, { rank = inc.rank, red = false, title = "DUNGEON BREAK", sub = inc.label }, true)
		Npcs.react(inc.pos, 220, Map.shelters, Map.waypoints)
		-- (the street breaks with it: it stays broken until a crew clears it after)
		local okW, errW = pcall(E.wreck, inc)
		if not okW then
			warn("[Events] the broken street: " .. tostring(errW))
		end
		-- (how that part of the city is after it: server/HunterLive/CityOrder)
		if E.order then
			pcall(E.order.broke, inc)
		end
		begin("break", { inc = inc, incident = inc.id, rank = inc.rank, at = inc.pos })
	end
	function E.holdsBreak(inc: any, _t: number?): boolean
		local ev = byIncident[inc.id]
		return ev ~= nil and ev.kind == "break" and ev.state == "running"
	end
	-- ════════════════════ AFTER A BREAK: the broken street, and the crew who clear it ════════════════════
	E.wrecks = {} :: { any }
	local wreckSerial = 0
	local wreckRoot: Instance? = nil
	local function wreckFolder(): Instance
		if wreckRoot and wreckRoot.Parent then
			return wreckRoot
		end
		local f = Instance.new("Folder")
		f.Name = "Aftermath"
		f.Parent = (Npcs.folder and Npcs.folder.Parent) or workspace
		wreckRoot = f
		return f
	end
	local function wpart(w: any, group: any, props: any): BasePart
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = props.CastShadow == true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		for k, v in props do
			if k == "WorldRole" or k == "WorldCover" then
				-- (what the world kit draws it as: Hunter/WorldKit, on each client that has the kit)
				p:SetAttribute(k, v)
			elseif k ~= "CastShadow" then
				(p :: any)[k] = v
			end
		end
		p:SetAttribute("Wreck", w.id)
		p.Parent = w.model
		table.insert(group.parts, p)
		w.parts += 1
		return p
	end
	local function clearOf(pos: Vector3, pad: number): boolean
		for _, o in Map.obstacles or {} do
			if flatDist(pos, o.pos) < (o.r or 0) + pad then
				return false
			end
		end
		return true
	end
	-- the street a break leaves (its Gate's ground, or the foot of a roof's stair)
	function E.wreck(inc: any): any?
		local W = cfg.wreck or Events.DEFAULTS.wreck
		local at: Vector3 = inc.ground or inc.pos
		if not at then
			return nil
		end
		-- (one street to a Gate; the oldest goes when there are too many)
		for _, w in E.wrecks do
			if w.incident == inc.id then
				return w
			end
		end
		while #E.wrecks >= (W.max or 2) do
			E.clearWreck(E.wrecks[1])
		end
		wreckSerial += 1
		local m = Instance.new("Model")
		m.Name = "Wreck" .. wreckSerial
		m.Parent = wreckFolder()
		local w = { id = wreckSerial, incident = inc.id, at = at, model = m, groups = {}, parts = 0, made = os.clock(), state = "broken", crew = {} }
		local y = at.Y
		local function spot(r0: number, r1: number): Vector3
			for _ = 1, 8 do
				local a = rng:NextNumber(0, math.pi * 2)
				local r = rng:NextNumber(r0, r1)
				local p = Vector3.new(at.X + math.cos(a) * r, y, at.Z + math.sin(a) * r)
				if clearOf(p, 6) then
					return p
				end
			end
			return Vector3.new(at.X + rng:NextNumber(-r1, r1), y, at.Z + rng:NextNumber(-r1, r1))
		end
		local function group(kind: string, pos: Vector3): any
			local g = { kind = kind, at = pos, parts = {} }
			table.insert(w.groups, g)
			return g
		end
		local GREYS = { Color3.fromRGB(120, 118, 112), Color3.fromRGB(98, 96, 92), Color3.fromRGB(140, 134, 124), Color3.fromRGB(84, 82, 80) }
		local STONE = { Enum.Material.Slate, Enum.Material.Concrete, Enum.Material.Cobblestone }
		-- rubble piles: broken slabs heaped up
		for _ = 1, rng:NextInteger(W.piles[1], W.piles[2]) do
			local c = spot(8, 26)
			local g = group("rubble", c)
			for k = 1, 4 do
				local sz = Vector3.new(rng:NextNumber(1.6, 3.6), rng:NextNumber(0.8, 2), rng:NextNumber(1.4, 3.2))
				local off = Vector3.new(rng:NextNumber(-2.4, 2.4), sz.Y * 0.35 + (if k == 4 then 0.9 else 0), rng:NextNumber(-2.4, 2.4))
				wpart(w, g, { Name = "Rubble", WorldRole = "rubble_chunk", Size = sz, CFrame = CFrame.new(c + off) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, math.pi), rng:NextNumber(-0.5, 0.5)), Color = GREYS[rng:NextInteger(1, #GREYS)], Material = STONE[rng:NextInteger(1, #STONE)], CastShadow = true })
			end
		end
		-- scorch marks on the street
		for _ = 1, rng:NextInteger(W.scorch[1], W.scorch[2]) do
			local c = spot(0, 22)
			local g = group("scorch", c)
			local d = rng:NextNumber(7, 13)
			wpart(w, g, { Name = "Scorch", WorldRole = "scorch_mark", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, d, d * rng:NextNumber(0.75, 1)), CFrame = CFrame.new(c + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(90)), Color = Color3.fromRGB(28, 24, 22), Material = Enum.Material.Slate, Transparency = 0.12 })
		end
		-- lamp posts snapped off: the stump, the pole lying across the road, its lamp beside it
		for _ = 1, rng:NextInteger(W.lamps[1], W.lamps[2]) do
			local c = spot(14, 30)
			local g = group("lamp", c)
			local yaw = rng:NextNumber(0, math.pi * 2)
			local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
			wpart(w, g, { Name = "LampStump", WorldRole = "lamp_stump", Size = Vector3.new(0.6, 3.2, 0.6), CFrame = CFrame.new(c + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0.12, 0, 0.1), Color = Color3.fromRGB(40, 42, 46), Material = Enum.Material.Metal })
			local mid = c + dir * 8 + Vector3.new(0, 0.3, 0)
			wpart(w, g, { Name = "LampPole", WorldRole = "lamp_fallen", Size = Vector3.new(0.5, 0.5, 13), CFrame = CFrame.new(mid) * CFrame.Angles(0, -yaw + math.pi / 2, 0) * CFrame.Angles(0.04, 0, 0), Color = Color3.fromRGB(40, 42, 46), Material = Enum.Material.Metal, CastShadow = true })
			-- (its lamp lying on its side: the kit's lamp head, dark)
			wpart(w, g, { Name = "LampHead", WorldRole = "lamp_head", Size = Vector3.new(1.4, 2, 1.4), CFrame = CFrame.new(c + dir * 15.2 + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, yaw, 0.4) * CFrame.Angles(math.rad(90), 0, 0), Color = Color3.fromRGB(70, 70, 66), Material = Enum.Material.Glass })
		end
		-- a wrecked car or two: on its side on the rubble, its glass gone dark, a wheel off
		for _ = 1, rng:NextInteger(W.cars[1], W.cars[2]) do
			local c = spot(10, 28)
			local g = group("car", c)
			local yaw = rng:NextNumber(0, math.pi * 2)
			local base = CFrame.new(c) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(10, 24)))
			-- (the kit's wrecked car draws its body, its cabin and its bonnet: those two are WorldCover)
			local body = wpart(w, g, { Name = "WreckBody", WorldRole = "car_wreck", Size = Vector3.new(6.4, 2.2, 13), CFrame = base * CFrame.new(0, 1.9, 0), Color = Color3.fromHSV(rng:NextNumber(), 0.25, 0.28), Material = Enum.Material.CorrodedMetal, CastShadow = true })
			wpart(w, g, { Name = "WreckCabin", WorldCover = true, Size = Vector3.new(5.6, 1.2, 6.4), CFrame = base * CFrame.new(0, 3.5, 0.8) * CFrame.Angles(0.08, 0, 0), Color = Color3.fromRGB(30, 34, 40), Material = Enum.Material.Glass, Transparency = 0.25 })
			wpart(w, g, { Name = "WreckHood", WorldCover = true, Size = Vector3.new(6, 0.3, 3.6), CFrame = base * CFrame.new(0, 3.2, -5) * CFrame.Angles(math.rad(-24), 0, 0), Color = body.Color, Material = Enum.Material.CorrodedMetal })
			wpart(w, g, { Name = "WreckWheel", WorldRole = "wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), CFrame = CFrame.new(c + Vector3.new(rng:NextNumber(5, 7), 0.5, rng:NextNumber(-3, 3))) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(20, 20, 22), Material = Enum.Material.SmoothPlastic })
			pcall(function()
				local smoke = Instance.new("Smoke")
				smoke.Color = Color3.fromRGB(70, 70, 72)
				smoke.Opacity = 0.18
				smoke.RiseVelocity = 3
				smoke.Size = 3
				smoke.Parent = body
			end)
		end
		-- barrier tape round it all: four posts, four runs of tape
		do
			local g = group("tape", at)
			local R = W.tape or 34
			local corners = {}
			for k = 0, 3 do
				local a = k * math.pi / 2 + math.pi / 4
				local p = at + Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
				table.insert(corners, p)
				wpart(w, g, { Name = "TapePost", WorldRole = "cordon_post", Size = Vector3.new(0.5, 3.4, 0.5), CFrame = CFrame.new(p + Vector3.new(0, 1.7, 0)), Color = Color3.fromRGB(236, 120, 40), Material = Enum.Material.SmoothPlastic })
			end
			for k = 1, 4 do
				local a, b = corners[k], corners[k % 4 + 1]
				local mid = (a + b) / 2 + Vector3.new(0, 3, 0)
				local along = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local yaw = math.atan2(along.X, along.Z)
				wpart(w, g, { Name = "Tape", WorldRole = "tape_barrier", Size = Vector3.new(0.15, 0.5, along.Magnitude), CFrame = CFrame.new(mid) * CFrame.Angles(0, yaw, 0), Color = Color3.fromRGB(246, 204, 40), Material = Enum.Material.SmoothPlastic })
			end
		end
		table.insert(E.wrecks, w)
		return w
	end
	-- a broken street gone at once (the oldest, when another breaks; or when it's been too long)
	function E.clearWreck(w: any)
		local i = table.find(E.wrecks, w)
		if i then
			table.remove(E.wrecks, i)
		end
		for _, r in w.crew or {} do
			pcall(Npcs.removeResponder, r)
		end
		w.crew = {}
		w.state = "clear"
		pcall(function()
			w.model:Destroy()
		end)
	end
	-- the Gate has gone: the repair crew comes
	function E.repair(incId: any): boolean
		for _, w in E.wrecks do
			if w.incident == incId and w.state == "broken" then
				local W = cfg.wreck or Events.DEFAULTS.wreck
				w.state = "waiting"
				w.crewAt = os.clock() + (W.crewAfter or 12)
				return true
			end
		end
		return false
	end
	local function stepWrecks(now: number)
		local W = cfg.wreck or Events.DEFAULTS.wreck
		for _, w in table.clone(E.wrecks) do
			if now - w.made > (W.keep or 900) then
				E.clearWreck(w)
			elseif w.state == "waiting" and now >= (w.crewAt or math.huge) and not (E.order and E.order.hold(w.at)) then
				-- the Association's repair crew, at the tape
				w.state = "repair"
				for k = 1, (W.crew or 2) do
					local a = k * math.pi * 2 / (W.crew or 2)
					local ok, r = pcall(Npcs.responder, "staff", w.at + Vector3.new(math.cos(a) * ((W.tape or 34) + 6), 0.7, math.sin(a) * ((W.tape or 34) + 6)), w.at)
					if ok and r then
						r.crew = w.id
						pcall(function()
							r.model:SetAttribute("Crew", true)
							r.model.Name = "Repair Crew"
						end)
						table.insert(w.crew, r)
					end
				end
				w.nextClear = now + rng:NextNumber(W.clearEvery[1], W.clearEvery[2])
			elseif w.state == "repair" then
				-- each to the next piece; a piece goes when its time comes (the tape last)
				local nxt = nil
				for _, g in w.groups do
					if not g.cleared and g.kind ~= "tape" then
						nxt = g
						break
					end
				end
				nxt = nxt or w.groups[#w.groups]
				for k, r in w.crew do
					if nxt and r.hum and r.hum.Health > 0 then
						pcall(function()
							r.hum:MoveTo(nxt.at + Vector3.new(k * 3 - 4, 0, 3))
						end)
					end
				end
				if now >= (w.nextClear or 0) then
					if nxt and not nxt.cleared then
						nxt.cleared = true
						for _, p in nxt.parts do
							w.parts -= 1
							pcall(function()
								p:Destroy()
							end)
						end
					end
					w.nextClear = now + rng:NextNumber(W.clearEvery[1], W.clearEvery[2])
					local left = false
					for _, g in w.groups do
						if not g.cleared then
							left = true
						end
					end
					if not left then
						E.clearWreck(w)
					end
				end
			end
		end
	end
	function E.wreckParts(): number
		local n = 0
		for _, w in E.wrecks do
			n += w.parts
		end
		return n
	end

	-- the director's own: an unstable Gate that breaks in a few seconds
	local function unstableGate(opts: any): any
		local rank = math.clamp(opts.rank or crowdRank(), 1, 6)
		local site = opts.site
		if not site then
			local free = freeSites()
			-- (near the Hunters, so somebody sees it)
			local city = cityPlayers()
			local anchor = if #city > 0 then rootOf(city[rng:NextInteger(1, #city)]) else nil
			table.sort(free, function(a, b)
				if anchor then
					return flatDist(a.pos, anchor.Position) < flatDist(b.pos, anchor.Position)
				end
				return a.id < b.id
			end)
			site = E.spread(free, 1)[1]
		end
		if not site then
			return nil
		end
		local inc = L.spawnIncident({ rank = rank, site = site })
		if not inc then
			return nil
		end
		inc.at.raid = nil
		inc.at.discovered = math.min(inc.at.discovered or 1, 1)
		inc.at.breakAt = opts.breakIn or 14
		inc.broke = true
		inc.outcome = "break_contained"
		inc.unstable = true
		announce(string.format("An unstable %s Gate at %s is about to break. Hunters, stand by.", RANK_WORD[rank], inc.label), "danger", true, { key = "gate:" .. tostring(inc.id), title = "UNSTABLE GATE", rank = rank, at = inc.pos, reach = 900 })
		return inc
	end

	-- ════════════════════════════ GATE STORM ════════════════════════════
	local ST = cfg.storm
	KINDS.gateStorm = {
		start = function(ev: any, opts: any)
			local now = os.clock()
			local city = #cityPlayers()
			local n = opts.count or math.clamp(ST.gates[1] + math.floor(city / 3), ST.gates[1], ST.gates[2])
			-- spread out: the storm's Gates stand as far from each other as the city's own do
			local picks = E.spread(shuffle(freeSites()), n)
			if #picks < 2 then
				error("not enough free sites for a storm")
			end
			ev.pending = picks
			ev.gates = {}
			ev.sealed = 0
			ev.opened = 0
			ev.director = true
			ev.nextOpen = now
			ev.endsAt = now + ST.seconds
			ev.breakAt = now + ST.breakAfter
			local c = Vector3.zero
			for _, s in picks do
				c += s.pos
			end
			ev.at = c / #picks
			ev.title = "GATE STORM"
			ev.sub = string.format("%d Gates are tearing open across the city", #picks)
			ev.objective = "Stand at a Gate to seal it. The more of you, the faster."
			ev.marks = {}
			ev.startText = string.format("GATE STORM: %d Gates are opening across %s at once. Seal them before they break.", #picks, liveCfg.cityName or "the city")
		end,
		step = function(ev: any, now: number, dt: number)
			-- the Gates open one after another
			if #ev.pending > 0 and now >= ev.nextOpen then
				ev.nextOpen = now + 1.2
				local site = table.remove(ev.pending, 1)
				if not siteTaken(site) then
					local inc = L.spawnIncident({ rank = math.clamp(ev.rank + rng:NextInteger(-1, 0), 1, 6), site = site })
					if inc then
						inc.storm = ev.id
						inc.at.raid = nil
						inc.at.breakAt = nil
						inc.broke = false
						ev.opened += 1
						table.insert(ev.gates, { inc = inc, seal = 0, need = ST.sealBase + ST.sealPerRank * inc.readRank, by = {} })
					end
				end
			end
			-- sealing: Hunters standing at an open Gate
			ev.marks = {}
			local open = 0
			for i = #ev.gates, 1, -1 do
				local g = ev.gates[i]
				local inc = g.inc
				if not table.find(L.incidents, inc) then
					table.remove(ev.gates, i)
				elseif not g.done then
					open += 1
					table.insert(ev.marks, inc.pos)
					for _, p in near(inc.pos, ST.sealRadius) do
						local f = if rankOfPlayer(p) >= inc.readRank then 1.5 else 1
						g.seal += dt * f
						g.by[p] = (g.by[p] or 0) + dt
					end
					if g.seal >= g.need then
						g.done, g.sealed = true, true
						ev.sealed += 1
						for p, t in g.by do
							if t >= 1 and p.Parent then
								local sc = scoreOf(ev, p)
								sc.sealed += 1
								sc.pts += 3 * math.min(1, t / g.need)
								local session = S.sessions[p]
								if session then
									local xp = (Prog and Prog.XP and Prog.XP.watch) and Prog.XP.watch[inc.readRank] or 60
									pcall(give, p, session, { xp = xp, money = 0, shards = 1, why = "seal", stats = { sealed = 1 }, toast = string.format("Sealed! The Gate at %s is closed.", inc.label), summary = { id = ev.id, kind = "seal", title = ev.title } })
								end
							end
						end
						L.endIncident(inc)
						announce(string.format("Hunters sealed the Gate at %s.", inc.label), "good", false)
					end
				end
			end
			-- one nobody seals in time breaks
			if not ev.broken and now >= ev.breakAt then
				ev.broken = true
				local worst = nil
				for _, g in ev.gates do
					if not g.done and (not worst or g.seal < worst.seal) then
						worst = g
					end
				end
				if worst then
					worst.done, worst.broke = true, true
					local inc = worst.inc
					inc.at.breakAt = (now - inc.t0) + 4
					inc.broke = true
					inc.outcome = "break_contained"
					announce(string.format("The storm's Gate at %s is breaking!", inc.label), "danger", true, { inside = { inc.pos } })
				end
			end
			ev.progress = { have = ev.sealed, need = ev.sealed + open + #ev.pending, label = "Sealed" }
			-- over: the time is up, or every Gate is sealed, broken or gone
			if now >= ev.endsAt or (#ev.pending == 0 and open == 0) then
				for _, g in ev.gates do
					if not g.done and table.find(L.incidents, g.inc) then
						g.done = true
						L.endIncident(g.inc)
					end
				end
				local won = ev.sealed > 0 and ev.sealed * 2 >= ev.opened
				finish(ev, if won then "won" else "over", string.format("The Gate storm is over: %d sealed by Hunters; the Association closed the rest.", ev.sealed))
			end
		end,
		finish = function(ev: any)
			-- (the storm's Gates that haven't broken close with it)
			for _, g in ev.gates or {} do
				if not g.done and table.find(L.incidents, g.inc) then
					g.done = true
					L.endIncident(g.inc)
				end
			end
		end,
		view = function(ev: any, _player: Player, v: any)
			v.progress = ev.progress
		end,
	}

	-- ════════════════════════════ CRYSTAL RAIN ════════════════════════════
	local RA = cfg.rain
	local rainOf: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
	KINDS.crystalRain = {
		start = function(ev: any, opts: any)
			local now = os.clock()
			local list = districts()
			if #list == 0 then
				error("no district for the rain")
			end
			local d = opts.district or list[rng:NextInteger(1, #list)]
			ev.at = d.pos
			ev.radius = d.radius or RA.radius
			ev.spots = {}
			for _, w in Map.waypoints do
				if flatDist(w, d.pos) <= ev.radius then
					table.insert(ev.spots, w)
				end
			end
			if #ev.spots < 4 then
				for k = 1, 12 do
					local a = k / 12 * math.pi * 2
					table.insert(ev.spots, d.pos + Vector3.new(math.cos(a) * ev.radius * 0.5, 0, math.sin(a) * ev.radius * 0.5))
				end
			end
			ev.label = d.label
			ev.endsAt = now + RA.seconds
			ev.nextDrop = now + 1
			ev.drops = {}
			ev.title = "MANA SURGE"
			ev.sub = string.format("Crystals are falling over %s", d.label)
			ev.objective = "Gather the crystals before they fade."
			ev.presence = ev.radius + 20
			ev.startText = string.format("MANA SURGE over %s: mana crystals are falling out of the sky. Go and gather them!", d.label)
			ev.tone = "good"
			ev.director = true
		end,
		step = function(ev: any, now: number)
			for i = #ev.drops, 1, -1 do
				if gone(ev.drops[i]) then
					table.remove(ev.drops, i)
				end
			end
			if now >= ev.nextDrop then
				ev.nextDrop = now + RA.every
				local fell = {}
				for _ = 1, RA.per do
					if #ev.drops >= RA.cap then
						break
					end
					local spot = ev.spots[rng:NextInteger(1, #ev.spots)]
					local pos = spot + Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
					local r = math.clamp(ev.rank + (if rng:NextNumber() < 0.15 then 1 else 0), 1, 6)
					local c = L.dropCrystal(pos, r, spot.Y)
					if c then
						c:SetAttribute("LiveEvent", ev.id)
						c:SetAttribute("Expires", math.max(c:GetAttribute("Expires") or 0, ev.endsAt + 5))
						table.insert(ev.drops, c)
						rainOf[c] = ev
						table.insert(fell, v3t(c.Position))
						local pp = c:FindFirstChildOfClass("ProximityPrompt")
						if pp then
							pp.Triggered:Connect(function(player: Player)
								-- (after the live city's own pickup has run)
								task.delay(0, function()
									E.picked(player, c)
								end)
							end)
						end
						-- (a weapon cache that came down with it goes with the rain too)
						for _, o in L.crystals.folder:GetChildren() do
							if o.Name == "WeaponCache" and o:GetAttribute("LiveEvent") == nil and flatDist(o.Position, pos) < 4 then
								o:SetAttribute("LiveEvent", ev.id)
							end
						end
					end
				end
				if #fell > 0 then
					liveFx(near(ev.at, ev.radius + 300), { kind = "crystalFall", points = fell, at = v3t(ev.at) })
				end
			end
			if now >= ev.endsAt then
				finish(ev, "won", string.format("The mana surge over %s has passed.", ev.label))
			end
		end,
		view = function(ev: any, _player: Player, v: any)
			v.radius = ev.radius
		end,
	}
	-- a crystal of the rain was picked up (its prompt; tests call it after pickUp)
	function E.picked(player: Player, c: any)
		local ev = c and rainOf[c]
		if not ev or ev.state ~= "running" or not gone(c) then
			return
		end
		rainOf[c] = nil
		local sc = scoreOf(ev, player)
		sc.crystals += 1
		sc.pts += 0.5
	end

	-- ════════════════════════════ RED GATE ALARM ════════════════════════════
	local RD = cfg.red
	KINDS.redAlarm = {
		start = function(ev: any)
			local inc = ev.inc
			local now = os.clock()
			ev.at = inc.pos
			ev.red = true
			ev.title = "RED GATE ALARM"
			ev.sub = string.format("All Hunters to %s", inc.label)
			ev.objective = "Hold the perimeter until the Gate opens again."
			ev.nextLeak = now + 6
			ev.endsAt = now + RD.maxSeconds
			ev.presence = 80
			ev.director = inc.directorRed == true
			ev.startText = string.format("RED GATE ALARM: the Gate at %s has turned red with a raid sealed inside. The Association calls every Hunter to hold the perimeter.", inc.label)
			gateCine(inc.pos, { rank = inc.readRank, red = true, title = "RED GATE", sub = inc.label }, true)
		end,
		step = function(ev: any, now: number)
			local inc = ev.inc
			sweep(ev)
			if not table.find(L.incidents, inc) or not inc.red then
				finish(ev, "won", string.format("The Red Gate at %s has opened again. The alarm is over.", inc.label))
				return
			end
			if now >= ev.nextLeak and #cityPlayers() > 0 then
				ev.nextLeak = now + RD.leakEvery
				local n = math.min(math.clamp(1 + #cityPlayers(), 2, 4), RD.cap - alive(ev.monsters))
				local pack = Npcs.streetPack(ev.pack)
				ev.pack = pack
				for k = 1, n do
					local a = k / math.max(1, n) * math.pi * 2
					local m = Npcs.holdLine(Npcs.spawnMonster(ev.rank, inc.pos + Vector3.new(math.cos(a) * 8, 0, math.sin(a) * 8), inc.id))
					m.formation = pack
					trackMonster(ev, m)
				end
				if n > 0 then
					for _, p in near(ev.at, 300) do
						send(p, { notice = { key = "wave", level = "fight", tone = "danger", text = "Something is forcing its way out of the Red Gate!" } })
					end
				end
			end
			if now >= ev.endsAt then
				finish(ev, "over", string.format("The Association has taken over at the Red Gate at %s.", inc.label))
			end
		end,
	}
	local function watchReds()
		for _, inc in L.incidents do
			if inc.red and not inc.redAlarmed then
				inc.redAlarmed = true
				local list = cityPlayers()
				begin("redAlarm", { inc = inc, incident = inc.id, rank = math.min(inc.rank, crowdRank(list) + 1), at = inc.pos })
			end
		end
	end
	-- the director's own: a Gate that will turn red with a raid inside, soon
	local function redGate(opts: any): any
		local rank = math.clamp(opts.rank or math.max(1, crowdRank() - 1), 1, 5)
		local site = opts.site
		if not site then
			site = E.spread(shuffle(freeSites()), 1)[1]
		end
		if not site then
			return nil
		end
		local inc = L.spawnIncident({ rank = rank, kind = "red", site = site })
		if not inc then
			return nil
		end
		inc.at.discovered, inc.at.police, inc.at.assoc, inc.at.raid, inc.at.breakAt = 1, 3, 6, opts.raidIn or 9, nil
		inc.broke = false
		inc.directorRed = true
		inc.late, inc.unseen = nil, nil
		if inc.outcome ~= "red_lost" and inc.outcome ~= "red_survivors" then
			inc.outcome = "red_survivors"
		end
		announce(string.format("The Association is watching a strange Gate at %s. A raid team is going in.", inc.label), "strange", false)
		return inc
	end

	-- ════════════════════════════ HUNTER'S PATROL ════════════════════════════
	-- The Association posts a route of checkpoints across the city; each Hunter walks it in
	-- order (the beam shows their next one), and something is waiting at one of them. The first
	-- patrol a Hunter finishes each day (UTC) pays a bonus on top.
	local PA = cfg.patrol
	local function today(): number
		return math.floor(os.time() / 86400)
	end
	KINDS.patrol = {
		start = function(ev: any, opts: any)
			local now = os.clock()
			local picks = {}
			for _, s in shuffle(table.clone(Map.sites)) do
				local ok = true
				for _, o in picks do
					if flatDist(o.pos, s.pos) < 100 then
						ok = false
					end
				end
				if ok then
					table.insert(picks, s)
				end
				if #picks >= (opts.count or PA.checkpoints) then
					break
				end
			end
			if #picks < 2 then
				error("not enough places for a patrol")
			end
			ev.points, ev.labels = {}, {}
			for _, s in picks do
				table.insert(ev.points, s.pos)
				table.insert(ev.labels, s.label)
			end
			ev.at = ev.points[1]
			ev.progress = {}
			ev.finished = {}
			ev.ambushAt = math.min(#ev.points, 3)
			ev.ambushed = false
			ev.endsAt = now + PA.seconds
			ev.title = "HUNTER'S PATROL"
			ev.sub = string.format("The Association wants eyes on %d streets", #ev.points)
			ev.objective = "Walk the patrol: reach each checkpoint in order."
			ev.director = true
			ev.tone = "plain"
			ev.startText = string.format("HUNTER'S PATROL: the Association is posting a %d-stop patrol across the city. The first one you finish today pays a bonus.", #ev.points)
		end,
		step = function(ev: any, now: number)
			sweep(ev)
			local city = cityPlayers()
			local n = #ev.points
			for _, p in city do
				local i = ev.progress[p] or 1
				local r = rootOf(p)
				if i <= n and r and flatDist(r.Position, ev.points[i]) <= PA.reach then
					ev.progress[p] = i + 1
					local sc = scoreOf(ev, p)
					sc.pts += 1
					if i == ev.ambushAt and not ev.ambushed then
						-- (something was waiting there)
						ev.ambushed = true
						local pack = Npcs.streetPack()
						for k = 1, 2 do
							local a = k * math.pi
							local m = Npcs.spawnMonster(crowdRank(city), ev.points[i] + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), ownIncident())
							m.formation = pack
							trackMonster(ev, m)
						end
						send(p, { toast = string.format("Checkpoint %d of %d: something was waiting at %s!", i, n, ev.labels[i]) })
					elseif i < n then
						send(p, { toast = string.format("Checkpoint %d of %d: %s. On to %s.", i, n, ev.labels[i], ev.labels[i + 1]) })
					end
					if i == n then
						ev.finished[p] = true
						local session = S.sessions[p]
						local data = session and session.profile and session.profile.Data
						if data and data.hlPatrolDay ~= today() then
							-- the day's first patrol: the bonus
							data.hlPatrolDay = today()
							local own = math.clamp(math.max(1, rankOfPlayer(p)), 1, 6)
							local money = math.max(1, math.floor(Events.REWARD.money[own] * PA.bonusMoney + 0.5))
							pcall(give, p, session, {
								xp = PA.bonusXp, money = money, shards = 2, why = "patrol", stats = { patrols = 1 },
								log = "You walked the Association's patrol from end to end. The day's first one comes with a bonus.",
								toast = string.format("Patrol done! Today's bonus: +%s", cash(money)),
								summary = { id = ev.id, kind = "patrol", title = ev.title },
							})
						else
							pcall(give, p, session, { xp = 0, money = 0, shards = 0, why = "patrol", stats = { patrols = 1 }, toast = "Patrol done!", summary = { id = ev.id, kind = "patrol", title = ev.title } })
						end
					end
				end
			end
			-- over: the time is up, or everyone walking it has finished
			local all = #city > 0
			for _, p in city do
				if not ev.finished[p] then
					all = false
				end
			end
			if now >= ev.endsAt or all then
				local any = next(ev.finished) ~= nil
				finish(ev, if any then "won" else "over", "The Association's patrol is over. Thanks for walking it.")
			end
		end,
		view = function(ev: any, player: Player, v: any)
			local n = #ev.points
			local i = math.min(ev.progress[player] or 1, n + 1)
			v.progress = { have = i - 1, need = n, label = "Checkpoint" }
			if i <= n then
				v.at = v3t(ev.points[i])
				v.marks = { v3t(ev.points[i]) }
				v.objective = string.format("Next checkpoint: %s.", ev.labels[i])
			else
				v.marks = nil
				v.objective = "Patrol done. Thanks, Hunter."
			end
		end,
	}

	-- ════════════════════════════ WORLD BOSS ════════════════════════════
	local okWB, WB = pcall(function()
		return require(script.Parent:WaitForChild("WorldBoss"))
	end)
	if okWB and WB then
		KINDS.worldBoss = WB.kind(E, L)
	else
		warn("[Events] no world boss: " .. tostring(WB))
	end

	-- ── starting one ──
	function E.start(kind: string, opts: any?): (any?, any?)
		opts = opts or {}
		if kind == "break" then
			local inc = unstableGate(opts)
			return nil, inc
		elseif kind == "redAlarm" then
			if opts.inc then
				opts.inc.redAlarmed = true
				return begin("redAlarm", { inc = opts.inc, incident = opts.inc.id, rank = opts.rank or opts.inc.rank, at = opts.inc.pos }), opts.inc
			end
			return nil, redGate(opts)
		elseif kind == "worldBoss" then
			for _, ev in E.list do
				if ev.kind == "worldBoss" then
					return nil, nil
				end
			end
			if not KINDS.worldBoss then
				return nil, nil
			end
			local list = cityPlayers()
			return begin("worldBoss", { rank = opts.rank or math.min(6, crowdRank(list) + 1), incident = ownIncident(), at = Vector3.zero, noStartCine = true }, opts), nil
		elseif KINDS[kind] then
			return begin(kind, { rank = opts.rank or crowdRank(), at = Vector3.zero }, opts), nil
		end
		return nil, nil
	end

	-- ── the director ──
	local function pickMinor(city: { Player }): string
		local w = table.clone(cfg.weights)
		local rank = crowdRank(city)
		if rank < 2 then
			-- (new Hunters: crystals and a patrol, now and then an unstable Gate)
			w.redAlarm, w.gateStorm = 0, 0
			w["break"] = (w["break"] or 0) * 0.3
		end
		w["break"] = (w["break"] or 0) * (1 + 0.1 * math.max(0, #city - 1))
		local total = 0
		for _, v in w do
			total += v
		end
		local roll = rng:NextNumber() * total
		for _, k in { "break", "gateStorm", "crystalRain", "redAlarm", "patrol" } do
			roll -= w[k] or 0
			if roll <= 0 then
				return k
			end
		end
		return "crystalRain"
	end
	E.pickMinor = pickMinor
	local function bossRunning(): boolean
		for _, ev in E.list do
			if ev.kind == "worldBoss" then
				return true
			end
		end
		return false
	end
	-- (one of the director's own at a time: a storm, a surge, an unstable Gate, a red one)
	local function minorRunning(): boolean
		for _, ev in E.list do
			if ev.director then
				return true
			end
		end
		for _, inc in L.incidents do
			if (inc.unstable and not inc.broken and not inc.closing) or (inc.directorRed and not inc.redAlarmed and not inc.closing) then
				return true
			end
		end
		return false
	end
	-- ONE BIG THING AT A TIME (cfg.gap seconds): the director's events, a world boss, a Big Hunt
	-- and the arcs (the Saltwind raid, the Old Crowns) each ask before they start by themselves,
	-- so no two of them start within a few minutes of each other on a server. Something an admin
	-- or a player starts by hand doesn't ask.
	-- And after each one the city has a quiet stretch (cfg.quiet seconds from its end).
	E.stagger.last = -math.huge
	function E.bigWait(now: number): number
		for _, ev in E.list do
			if ev.state == "running" and (ev.director or E.BIG[ev.kind]) then
				return 45 -- (one is running: ask again)
			end
		end
		return math.max(0, E.stagger.last + (tonumber(cfg.gap) or 240) - now, (E.stagger.ended or -math.huge) + (tonumber(cfg.quiet) or 480) - now)
	end
	-- (one a player calls by hand waits only for what is running and for the last start: they asked)
	function E.handWait(now: number): number
		for _, ev in E.list do
			if ev.state == "running" and E.BIG[ev.kind] then
				return 45
			end
		end
		return math.max(0, E.stagger.last + 145 - now)
	end
	function E.bigFree(now: number): boolean
		return E.bigWait(now) <= 0
	end
	-- (the director's street events: while an island has its arc they go on for whoever stayed,
	-- server/HunterLive/IslandArcs puts its own in place of this)
	function E.streetWait(now: number): number
		return E.bigWait(now)
	end
	function E.bigTake(now: number, what: string?)
		E.stagger.last = now
		E.stagger.what = what
	end
	local function direct(now: number, everyone: { Player })
		local T = E.timers
		-- (E.away: out on an island. The streets' events are for the ones who are here)
		local city = everyone
		if E.away then
			city = {}
			for _, p in everyone do
				if not E.away(p) then
					table.insert(city, p)
				end
			end
		end
		if #city == 0 then
			return
		end
		if T.minor == nil then
			-- (never before the city's own first Gate is due: Config.hunterLive.firstDelay)
			local quiet = tonumber(liveCfg.firstDelay) or 0
			T.minor = now + math.max(cfg.first, quiet)
			T.boss = now + math.max(cfg.worldBoss.first, quiet)
		end
		if cfg.auto == false then
			return
		end
		-- (a street of new Hunters gets no world boss: it would be nobody's fight)
		if T.boss and now >= T.boss and crowdRank(city) < (cfg.worldBoss.minRank or 3) then
			T.boss = now + 300
		elseif T.boss and now >= T.boss and #city >= (cfg.worldBoss.minPlayers or 1) and not bossRunning() then
			if E.bigFree(now) then
				T.boss = now + rng:NextNumber(cfg.worldBoss.every[1], cfg.worldBoss.every[2])
				E.bigTake(now, "worldBoss")
				E.start("worldBoss")
			else
				T.boss = now + E.bigWait(now) + 5
			end
		end
		if now >= T.minor then
			if E.streetWait(now) > 0 then
				-- (something big began a moment ago: this one waits its turn)
				T.minor = now + E.streetWait(now) + rng:NextNumber(10, 40)
			else
				local speed = math.max(0.5, 1 / (1 + 0.12 * (#city - 1)))
				T.minor = now + rng:NextNumber(cfg.every[1], cfg.every[2]) * speed
				if not minorRunning() and not bossRunning() and (T.boss - now) > 60 then
					E.bigTake(now, "event")
					E.start(pickMinor(city))
				end
			end
		end
	end

	local sentTo: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local lastSecond = 0
	local lastStep: number? = nil
	function E.step(now: number)
		local dt = math.clamp(now - (lastStep or now), 0, 1)
		lastStep = now
		watchReds()
		for _, ev in table.clone(E.list) do
			if ev.state == "running" then
				local K = KINDS[ev.kind]
				local ok, err = pcall(K.step, ev, now, dt)
				if not ok then
					warn("[Events] " .. ev.kind .. ": " .. tostring(err))
					finish(ev, "over", tostring(ev.title or ev.kind) .. " was called off.")
				end
			end
		end
		if now - lastSecond < 1 then
			return
		end
		local gap = math.min(5, now - lastSecond)
		lastSecond = now
		local okW, errW = pcall(stepWrecks, now)
		if not okW then
			warn("[Events] the repair crews: " .. tostring(errW))
		end
		local city = cityPlayers()
		-- being there counts for something
		for _, ev in E.list do
			if ev.presence then
				for _, p in city do
					local r = rootOf(p)
					if r and flatDist(r.Position, ev.at) <= ev.presence then
						local c = scoreOf(ev, p)
						c.here += gap
						if c.here <= 60 then
							c.pts += 0.05 * gap
						end
					end
				end
			end
		end
		-- what each Hunter in the city sees of them
		local inSet = {}
		for _, p in city do
			inSet[p] = true
			local list = {}
			for _, ev in E.list do
				if ev.state == "running" then
					table.insert(list, view(ev, p))
				end
			end
			-- (what isn't an event: a quiet day on an island, server/HunterLive/IslandDay)
			local more = E.extra and E.extra(p)
			if more then
				table.insert(list, more)
			end
			if #list > 0 or sentTo[p] then
				send(p, { liveEvents = list })
				sentTo[p] = #list > 0 or nil
			end
		end
		for p in sentTo do
			if not inSet[p] then
				send(p, { liveEvents = {} })
				sentTo[p] = nil
			end
		end
		local okD, errD = pcall(direct, now, city) if not okD then warn("[Events] director: " .. tostring(errD)) end
	end

	-- a Gate opened in the street: the Hunters near it see it open
	function E.gateOpened(inc: any)
		gateCine(inc.pos, { rank = inc.readRank, red = false, title = "A GATE HAS OPENED", sub = inc.label })
	end

	-- ── handlers ──
	local handlers = S.handlers
	if handlers then
		function handlers.hwEvents(player)
			local list = {}
			if inCity(player) then
				for _, ev in E.list do
					table.insert(list, view(ev, player))
				end
			end
			return { ok = true, events = list }
		end
		local okAdmin, Admin = pcall(function()
			return require(script.Parent.Parent:WaitForChild("Admin"))
		end)
		function handlers.hwEventStart(player, _session, payload)
			if not (okAdmin and Admin and Admin.isAdmin and Admin.isAdmin(player)) then
				return { ok = false, error = "Not allowed." }
			end
			local kind = type(payload) == "table" and payload.kind
			if type(kind) ~= "string" or (kind ~= "break" and not KINDS[kind]) then
				return { ok = false, error = "No such event." }
			end
			local ev, inc = E.start(kind, { rank = type(payload) == "table" and tonumber(payload.rank) or nil })
			if not ev and not inc then
				return { ok = false, error = "It couldn't start now." }
			end
			return { ok = true, toast = "Started: " .. kind }
		end
	end
	E.byId = byId
	E.endIncident = L.endIncident
	E.gone = gone
	return E
end

return Events
